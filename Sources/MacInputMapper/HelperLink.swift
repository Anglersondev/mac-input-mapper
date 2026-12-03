import AppKit
import MacInputMapperShared
import ServiceManagement

/// O lado do app de ajustes na conversa com o Mac Input Mapper Helper.
final class HelperLink: ObservableObject {
    struct Device: Identifiable, Hashable {
        let name: String
        let transport: String
        let ids: String
        var id: String { "\(name)|\(ids)" }
    }

    struct LogLine: Identifiable {
        let id = UUID()
        let text: String
    }

    @Published private(set) var status = IPC.Status()
    /// O Helper respondeu desde a última inicialização.
    @Published private(set) var connected = false
    @Published private(set) var restarting = false
    @Published private(set) var helperError = false
    /// O Helper parou com a janela aberta (saiu pelo menu ou caiu). A janela oferece religar.
    @Published private(set) var helperStopped = false
    @Published private(set) var log: [LogLine] = []
    @Published private(set) var loginItemStatus: SMAppService.Status = .notRegistered
    @Published private(set) var loginItemUpdateError: String?
    @Published private(set) var preparingPermission = false
    @Published private(set) var permissionProblem: String?

    var running: Bool { status.running }
    var learning: Bool { status.learning }
    var devices: [Device] {
        status.devices.map {
            let p = $0.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            return Device(name: p.first ?? "?", transport: p.count > 1 ? p[1] : "?", ids: p.count > 2 ? p[2] : "")
        }
    }

    var diagnosticsOn = false {
        didSet { channel.send(diagnosticsOn ? .diagnosticsOn : .diagnosticsOff) }
    }

    private var learnDone: ((Trigger) -> Void)?
    private let channel = IPCChannel(role: .settings)
    var onConfigChanged: (() -> Void)?
    private var helperExitObserver: NSObjectProtocol?
    private var launching = false
    private var permissionRefresh: Timer?
    private var permissionVisit: PermissionSettings.Pane?
    private var leftForPermissions = false
    private var permissionResets = Set<PermissionSettings.Pane>()
    private var restartTimeout: DispatchWorkItem?
    private var relaunching = false
    private var relaunchTimeout: DispatchWorkItem?
    private let expectedBuild = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""

    init() {
        channel.onMessage = { [weak self] type, info in self?.receive(type, info) }
        channel.onConnection = { [weak self] available in
            guard let self else { return }
            if available {
                self.onConfigChanged?()
                self.channel.send(.status)
                if self.diagnosticsOn { self.channel.send(.diagnosticsOn) }
            } else if !self.restarting, !self.relaunching {
                self.resetConnection()
                self.helperError = self.helperIsRunning
            }
        }
        helperExitObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let self, let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.bundleIdentifier == IPC.helperBundleID
            else { return }
            if self.relaunching {
                if self.helpers.isEmpty { self.reopenSettings() }
            } else if self.restarting {
                self.finishRestartIfStopped()
            } else if self.isCurrentHelper(app), !self.helperIsRunning {
                self.resetConnection()
                if self.permissionVisit != nil && NSApp.isActive {
                    self.launchHelper()
                } else {
                    self.helperStopped = true
                }
            }
        }
    }

    private func receive(_ type: IPC.Message, _ info: [String: Any]) {
        switch type {
        case .status:
            guard !restarting, let value = IPC.Status(info) else { return }
            guard value.helperBuild == expectedBuild else { helperError = true; return }
            helperError = false
            connected = true
            if value != status { status = value }
            updatePermissionRefresh()
        case .learned:
            guard let json = info["trigger"] as? String,
                  let trigger = try? JSONDecoder().decode(Trigger.self, from: Data(json.utf8)),
                  trigger.isValid else { return }
            let completion = learnDone
            learnDone = nil
            completion?(trigger)
        case .log:
            guard diagnosticsOn, let lines = info["lines"] as? [String] else { return }
            log = Array((log + lines.suffix(80).map { LogLine(text: $0) }).suffix(80))
        case .configChanged:
            onConfigChanged?()
        case .command:
            break
        }
    }

    func configChanged() {
        channel.send(.configChanged)
    }

    deinit {
        channel.stop()
        if let helperExitObserver { NSWorkspace.shared.notificationCenter.removeObserver(helperExitObserver) }
        permissionRefresh?.invalidate()
        restartTimeout?.cancel()
        relaunchTimeout?.cancel()
    }

    // MARK: Helper

    static var helperURL: URL { IPC.helperURL(fromApp: Bundle.main.bundleURL) }

    private var helpers: [NSRunningApplication] {
        NSRunningApplication.runningApplications(withBundleIdentifier: IPC.helperBundleID).filter { !$0.isTerminated }
    }

    private func isCurrentHelper(_ application: NSRunningApplication) -> Bool {
        application.bundleURL?.resolvingSymlinksInPath().path == Self.helperURL.resolvingSymlinksInPath().path
    }

    private var helperIsRunning: Bool { helpers.contains(where: isCurrentHelper) }

    func launchHelper() {
        guard !launching, !restarting, !relaunching else { return }
        helperStopped = false
        let runningHelpers = helpers
        if runningHelpers.contains(where: { !isCurrentHelper($0) }) {
            restartHelper()
            return
        }
        guard runningHelpers.isEmpty else { channel.start(); return }
        helperError = false
        launching = true
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.activates = false
        NSWorkspace.shared.openApplication(at: Self.helperURL, configuration: cfg) { [weak self] app, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.launching = false
                if let app, error == nil, self.isCurrentHelper(app) {
                    self.channel.start()
                } else {
                    self.helperError = true
                }
            }
        }
    }

    func restartHelper() {
        guard !restarting, !launching, !relaunching else { return }
        helperStopped = false
        permissionVisit = nil
        leftForPermissions = false
        let runningHelpers = helpers
        resetConnection()
        guard !runningHelpers.isEmpty else {
            launchHelper()
            return
        }

        restarting = true
        helperError = false
        for helper in runningHelpers { _ = helper.terminate() }
        let timeout = DispatchWorkItem { [weak self] in
            guard let self, self.restarting else { return }
            if self.helpers.isEmpty {
                self.finishRestartIfStopped()
            } else {
                self.restarting = false
                self.helperError = true
                self.restartTimeout = nil
            }
        }
        restartTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: timeout)
    }

    private func finishRestartIfStopped() {
        guard helpers.isEmpty else { return }
        restartTimeout?.cancel()
        restartTimeout = nil
        restarting = false
        launchHelper()
    }

    private func resetConnection() {
        connected = false
        status = IPC.Status()
        learnDone = nil
        updatePermissionRefresh()
    }

    func refreshStatus() {
        if leftForPermissions {
            let needsRestart = permissionVisit.map { !$0.isReady(status) } ?? false
            permissionVisit = nil
            leftForPermissions = false
            if needsRestart {
                restartHelper()
                return
            }
        }
        channel.start()
        channel.send(.status)
        updatePermissionRefresh()
    }

    private func updatePermissionRefresh() {
        let needsPermission = !PermissionSettings.Pane.remapping.isReady(status)
            || !PermissionSettings.Pane.inputMonitoring.isReady(status)
        guard connected, NSApp.isActive, needsPermission else {
            permissionRefresh?.invalidate()
            permissionRefresh = nil
            return
        }
        guard permissionRefresh == nil else { return }
        permissionRefresh = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.channel.send(.status) }
        permissionRefresh?.tolerance = 0.5
    }

    func pausePermissionRefresh() {
        if permissionVisit != nil { leftForPermissions = true }
        permissionRefresh?.invalidate()
        permissionRefresh = nil
    }

    func quitHelper() {
        channel.send(.quit)
    }

    /// Reabre o Helper e esta janela (ex.: depois de trocar o idioma).
    ///
    /// Espera o Helper sair de verdade antes de abrir a nova janela. Antes havia um atraso fixo:
    /// se o Helper demorasse mais, a janela nova o encontrava ainda aberto, não abria outro, e
    /// ficava sem Helper nenhum quando ele terminava de sair.
    func relaunchEverything() {
        guard !relaunching else { return }
        relaunching = true
        permissionRefresh?.invalidate()
        permissionRefresh = nil
        let running = helpers
        guard !running.isEmpty else {
            reopenSettings()
            return
        }
        for helper in running { _ = helper.terminate() }
        let timeout = DispatchWorkItem { [weak self] in self?.reopenSettings() }
        relaunchTimeout = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: timeout)
    }

    private var reopening = false

    private func reopenSettings() {
        guard !reopening else { return }
        reopening = true
        relaunchTimeout?.cancel()
        relaunchTimeout = nil
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: cfg) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    // MARK: Ações

    func startLearning(keyboard: Bool = false, _ done: @escaping (Trigger) -> Void) {
        learnDone = done
        status.learning = true
        channel.send(keyboard ? .learnKeyboard : .learnStart)
    }

    func cancelLearning() {
        learnDone = nil
        status.learning = false
        channel.send(.learnStop)
    }

    func clearLog() { log.removeAll() }

    func reapplyPointer() {
        channel.send(.reapplyPointer)
    }

    func openPermissionSettings(_ pane: PermissionSettings.Pane) {
        guard !preparingPermission else { return }
        permissionProblem = nil

        let services = pane.servicesToReset(status: connected ? status : nil)
        if hasEmbeddedHelper, !services.isEmpty, permissionResets.insert(pane).inserted {
            preparingPermission = true
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                let cleared = HelperPermissions.clearOldDecisions(services)
                DispatchQueue.main.async { self?.showPermissionSettings(pane, failedToReset: !cleared) }
            }
        } else {
            showPermissionSettings(pane, failedToReset: false)
        }
    }

    private func showPermissionSettings(_ pane: PermissionSettings.Pane, failedToReset: Bool) {
        preparingPermission = false
        let ready = connected && pane.isReady(status)
        let needsAuthorization = !connected || !pane.isAuthorized(status)
        permissionVisit = ready ? nil : pane
        leftForPermissions = permissionVisit != nil && !NSApp.isActive

        if needsAuthorization && hasEmbeddedHelper { revealHelper() }
        guard HelperPermissions.openSettings(for: pane) else {
            permissionVisit = nil
            permissionProblem = L("Abra Privacidade e Segurança e selecione \(pane.title).",
                                  "Open Privacy & Security and select \(pane.title).")
            return
        }
        if !hasEmbeddedHelper {
            permissionProblem = L("O Helper desta cópia não está disponível. Reinstale o app completo.",
                                  "This copy’s helper is unavailable. Reinstall the complete app.")
            return
        }
        if failedToReset {
            permissionProblem = L("Se ainda aparecer uma entrada antiga do Helper, remova-a pelo botão − e adicione a cópia atual.",
                                  "If an old helper entry still appears, remove it with the − button and add the current copy.")
        }
        if needsAuthorization {
            if connected {
                channel.send(pane == .remapping ? .requestRemapping : .requestInputMonitoring)
            } else {
                launchHelper()
            }
        }
    }

    var hasEmbeddedHelper: Bool {
        guard let helper = Bundle(url: Self.helperURL), helper.bundleIdentifier == IPC.helperBundleID,
              let executable = helper.executableURL else { return false }
        return FileManager.default.isExecutableFile(atPath: executable.path)
    }

    func revealHelper() {
        NSWorkspace.shared.activateFileViewerSelecting([Self.helperURL])
    }

    func copyHelperPath() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Self.helperURL.path, forType: .string)
    }

    // MARK: Abrir ao ligar o Mac (registra o Helper, não a janela)

    private let loginItem = SMAppService.loginItem(identifier: IPC.helperBundleID)
    private let registeredBuildKey = "LoginItemRegisteredBuild"

    var launchAtLoginRequested: Bool {
        loginItemStatus == .enabled || loginItemStatus == .requiresApproval
    }

    func refreshLoginItemStatus() {
        let actual = loginItem.status
        if actual != loginItemStatus { loginItemStatus = actual }
    }

    // O macOS pode manter a versão anterior no registro do Helper quando o pacote é substituído.
    // Atualiza só o item já autorizado e registra o build para rodar uma vez por atualização.
    func updateRegisteredLoginItem() {
        defer { refreshLoginItemStatus() }
        guard !expectedBuild.isEmpty, loginItem.status == .enabled,
              UserDefaults.standard.string(forKey: registeredBuildKey) != expectedBuild else { return }
        do {
            try loginItem.unregister()
            try registerLoginItem()
        } catch {
            loginItemUpdateError = L("Não foi possível atualizar o início automático. \(error.localizedDescription)",
                                     "Could not refresh the login item. \(error.localizedDescription)")
        }
    }

    private func registerLoginItem() throws {
        try loginItem.register()
        UserDefaults.standard.set(expectedBuild, forKey: registeredBuildKey)
        loginItemUpdateError = nil
    }

    func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    func setLaunchAtLogin(_ on: Bool) throws {
        defer { refreshLoginItemStatus() }
        let actual = loginItem.status
        guard on != (actual == .enabled || actual == .requiresApproval) else { return }
        if on {
            try registerLoginItem()
        } else {
            try loginItem.unregister()
            UserDefaults.standard.removeObject(forKey: registeredBuildKey)
            loginItemUpdateError = nil
        }
    }
}
