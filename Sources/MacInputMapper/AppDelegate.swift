import AppKit
import Combine
import MacInputMapperShared
import ServiceManagement
import SwiftUI

/// O app de ajustes. Só existe enquanto a janela está aberta: fechou, ele sai da memória
/// e o Mac Input Mapper Helper continua fazendo o trabalho.
final class AppDelegate: NSObject, NSApplicationDelegate {
    // Agrupa as gravações de controles deslizantes: no máximo uma a cada 0,15 s.
    private let store = ConfigStore(saveDelay: 0.15)
    private let link = HelperLink()
    private var window: NSWindow?
    private var cancellables: Set<AnyCancellable> = []
    private var launchedAtLogin = false
    private var terminationSignal: DispatchSourceSignal?

    func applicationWillFinishLaunching(_ notification: Notification) {
        // O evento de abertura só existe durante o lançamento; diz se foi o macOS abrindo no login.
        let event = NSAppleEventManager.shared().currentAppleEvent
        launchedAtLogin = event?.eventID == AEEventID(kAEOpenApplication)
            && event?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == OSType(keyAELaunchedAsLogInItem)
        // Não reabrir a janela sozinha depois de reiniciar o Mac.
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Encerrado por sinal (pkill, atualização): sai pelo caminho normal para gravar o pendente.
        signal(SIGTERM, SIG_IGN)
        let termination = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        termination.setEventHandler { NSApp.terminate(nil) }
        termination.resume()
        terminationSignal = termination

        store.onSaved = { [weak self] in self?.link.configChanged() }
        link.onConfigChanged = { [weak self] in self?.store.reload() }
        migrateLoginItem()
        link.updateRegisteredLoginItem()
        if store.config.enabled || !launchedAtLogin { link.launchHelper() }

        // Ao ligar o Mac só o Helper deve rodar, escondido. A janela fica para quando você abrir o app.
        if launchedAtLogin {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { NSApp.terminate(nil) }
            return
        }

        store.$config.map(\.showDockIcon).removeDuplicates().receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.updateDockIcon() }
            .store(in: &cancellables)
        store.$config.map(\.enabled).removeDuplicates().dropFirst().receive(on: RunLoop.main)
            .sink { [weak self] on in if on { self?.link.launchHelper() } }
            .store(in: &cancellables)
        showSettings()
        link.refreshStatus()
    }

    /// Versões de teste antigas registravam a janela de ajustes para abrir no login.
    /// Agora quem abre no login é só o Helper, sem janela.
    private func migrateLoginItem() {
        guard SMAppService.mainApp.status == .enabled else { return }
        do {
            try link.setLaunchAtLogin(true)
            if link.loginItemStatus == .enabled { try SMAppService.mainApp.unregister() }
        } catch {
            NSLog("Mac Input Mapper could not migrate the old login item: %@", error.localizedDescription)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return true
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        guard !launchedAtLogin else { return }
        link.refreshLoginItemStatus()
        link.refreshStatus()
    }

    func applicationDidResignActive(_ notification: Notification) {
        link.pausePermissionRefresh()
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.flush()
        link.cancelLearning()
        link.diagnosticsOn = false
    }

    private func updateDockIcon() {
        let policy: NSApplication.ActivationPolicy = store.config.showDockIcon ? .regular : .accessory
        guard NSApp.activationPolicy() != policy else { return }
        NSApp.setActivationPolicy(policy)
        // Trocar a política pode esconder a janela; traz de volta.
        DispatchQueue.main.async { [weak self] in
            NSApp.activate(ignoringOtherApps: true)
            self?.window?.makeKeyAndOrderFront(nil)
        }
    }

    private func showSettings() {
        if window == nil {
            let root = SettingsView().environmentObject(link).environmentObject(store)
            let w = NSWindow(contentViewController: NSHostingController(rootView: root))
            w.title = "Mac Input Mapper"
            w.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            w.titleVisibility = .hidden
            w.isRestorable = false
            w.setContentSize(NSSize(width: 930, height: 637))
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
