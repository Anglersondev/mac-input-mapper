import AppKit
import MacInputMapperShared

/// O Mac Input Mapper Helper: faz todo o trabalho, sem janela e sem SwiftUI.
/// Só tem o ícone opcional na barra de menus.
final class HelperDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    /// Criado só depois de confirmar que esta é a única cópia: uma cópia que vai sair não lê a config.
    private lazy var core = MouseCore.shared
    private var statusItem: NSStatusItem?
    private var showingIcon: Bool?
    private var started = false
    private var terminationSignal: DispatchSourceSignal?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Só uma cópia do Helper por vez (ex.: login + abrir pelo app de ajustes). Se duas abrirem
        // juntas, cada uma via a outra e as duas saíam; agora só a mais nova sai.
        let me = NSRunningApplication.current
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: IPC.helperBundleID)
            .filter { $0.processIdentifier != me.processIdentifier && !$0.isTerminated }
        if others.contains(where: { Self.launched($0, before: me) }) {
            NSApp.terminate(nil)
            return
        }

        // `pkill`, o encerramento da sessão e atualizações mandam SIGTERM, que normalmente mata o
        // processo na hora. Tratado como "Sair", o ponteiro volta aos ajustes do macOS antes.
        signal(SIGTERM, SIG_IGN)
        let termination = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        termination.setEventHandler { NSApp.terminate(nil) }
        termination.resume()
        terminationSignal = termination

        started = true
        core.start()
        updateStatusItem()
        let previous = core.store.onChange
        core.store.onChange = { [weak self] in
            previous?()
            self?.updateStatusItem()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard started else { return }
        core.stop()
    }

    /// Ordem de abertura, com o PID como desempate.
    private static func launched(_ a: NSRunningApplication, before b: NSRunningApplication) -> Bool {
        if let x = a.launchDate, let y = b.launchDate, x != y { return x < y }
        return a.processIdentifier < b.processIdentifier
    }

    // MARK: Barra de menus

    private func updateStatusItem() {
        let show = core.store.config.showMenuBarIcon
        guard show != showingIcon else { return }
        showingIcon = show
        if !show {
            if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
            statusItem = nil
            return
        }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let image = NSImage(systemSymbolName: "command", accessibilityDescription: "Mac Input Mapper")
        image?.isTemplate = true
        item.button?.image = image
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if core.permissionsNeedAttention {
            let warn = NSMenuItem(title: L("⚠︎ Falta liberar permissões…", "⚠︎ Permissions needed…"), action: #selector(openSettings), keyEquivalent: "")
            warn.target = self
            menu.addItem(warn)
            menu.addItem(.separator())
        }
        let enabled = NSMenuItem(title: L("Ativado", "Enabled"), action: #selector(toggleEnabled), keyEquivalent: "")
        enabled.target = self
        enabled.state = core.store.config.enabled ? .on : .off
        menu.addItem(enabled)
        if core.store.config.enabled && core.store.config.pointer.custom {
            let reapply = NSMenuItem(title: L("Reaplicar velocidade do ponteiro", "Reapply pointer speed"), action: #selector(reapplyPointer), keyEquivalent: "")
            reapply.target = self
            menu.addItem(reapply)
        }
        menu.addItem(.separator())
        let settings = NSMenuItem(title: L("Ajustes…", "Settings…"), action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L("Sair do Mac Input Mapper", "Quit Mac Input Mapper"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func toggleEnabled() {
        core.store.config.enabled.toggle()
    }

    /// Atalho para quando o mouse voltou devagar: o mesmo caminho do botão Reaplicar dos ajustes.
    @objc private func reapplyPointer() {
        core.pointer.sessionDidResume()
    }

    @objc private func openSettings() {
        let app = IPC.appURL(fromHelper: Bundle.main.bundleURL)
        NSWorkspace.shared.openApplication(at: app, configuration: .init())
    }
}
