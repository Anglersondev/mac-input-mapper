import CoreGraphics
import Foundation
import MacInputMapperShared

/// Tecla (⌃ por padrão) + rodinha vira ⌘+ / ⌘− nos navegadores. É zoom para ler: a página volta ao tamanho normal
/// (⌘0) antes de recarregar, fechar a aba, trocar de aba ou voltar/avançar, para o navegador não
/// guardar o zoom daquele site.
///
/// Só a rodinha do mouse: o trackpad já tem o gesto de pinça. Fora dos navegadores ⌃ + rodinha
/// passa intacto. O teclado só é observado enquanto há zoom aplicado (`isZoomed`).
final class PageZoom {
    static let browsers: Set<String> = [
        "com.apple.Safari", "com.apple.SafariTechnologyPreview",
        "com.google.Chrome", "com.google.Chrome.beta", "com.google.Chrome.canary",
        "com.microsoft.edgemac", "org.mozilla.firefox", "company.thebrowser.Browser",
        "com.brave.Browser", "com.operasoftware.Opera", "com.vivaldi.Vivaldi", "app.zen-browser.zen",
    ]

    enum Key: CaseIterable { case zoomIn, zoomOut, actualSize, reload, closeTab, backTab, forwardTab }

    struct Environment {
        var frontApp: () -> String?
        /// "Rolagem natural" dos Ajustes: com ela ligada, girar para cima chega com valor negativo.
        var naturalScrolling: () -> Bool
        /// Tecla do layout atual para cada atalho (⌘R é reconhecido pelo caractere, não pela posição).
        var keyCode: (Key) -> CGKeyCode
        /// Aperta e solta a tecla com os modificadores.
        var press: (CGKeyCode, CGEventFlags) -> Void
        /// Reenvia o aperto original depois do ⌘0, na ordem certa.
        var repost: (CGEvent) -> Void
    }

    private static let modifierMask: CGEventFlags = [.maskShift, .maskControl, .maskAlternate, .maskCommand]

    var enabled = false {
        didSet { if !enabled { forget() } }
    }
    var modifier: CGEventFlags = .maskControl
    var reverse = false
    /// Desligado, o zoom fica até o usuário mudar e o teclado nunca é observado.
    var autoReset = true {
        didSet { if !autoReset { forget() } }
    }

    func apply(_ settings: ScrollSettings, active: Bool) {
        modifier = CGEventFlags(rawValue: settings.pageZoomModifier.flags)
        reverse = settings.pageZoomReverse
        autoReset = settings.pageZoomReset
        enabled = active && settings.pageZoom
    }
    /// Avisado quando `isZoomed` muda, para ligar ou desligar o tap de teclado.
    var onZoomedChange: (() -> Void)?

    private let env: Environment
    /// Passos líquidos enviados ao navegador da frente (+ aumenta, − diminui).
    private(set) var steps = 0
    private var zoomedApp: String?
    private var pendingLines = 0.0

    var isZoomed: Bool { steps != 0 }

    init(environment: Environment) {
        env = environment
    }

    /// Linhas de diagnóstico (só montadas e mostradas com o Diagnóstico aberto).
    var diagnose: ((() -> String) -> Void)?

    /// true engole a rolagem (virou zoom).
    func handleScroll(_ event: CGEvent) -> Bool {
        let held = event.flags.intersection(Self.modifierMask)
        guard held.contains(modifier) else {
            pendingLines = 0
            return false
        }
        // Daqui em diante a tecla do zoom está apertada: cada motivo de não agir fica no Diagnóstico.
        guard enabled else {
            diagnose?({ "zoom: tecla apertada, mas o Zoom de página está desligado (ou o app está desativado)" })
            return false
        }
        guard held == modifier else {
            diagnose?({ "zoom: ignorado, há outra tecla apertada junto" })
            return false
        }
        guard event.getIntegerValueField(.scrollWheelEventIsContinuous) == 0 else {
            diagnose?({ "zoom: ignorado, a rolagem é contínua (trackpad, Magic Mouse ou mouse com rolagem suave)" })
            return false
        }
        guard let app = env.frontApp(), Self.browsers.contains(app) else {
            let name = env.frontApp() ?? "?"
            diagnose?({ "zoom: ignorado, \(name) não está na lista de navegadores" })
            pendingLines = 0
            return false
        }
        if zoomedApp != app {
            setSteps(0)
            zoomedApp = app
            pendingLines = 0
        }
        let whole = event.getIntegerValueField(.scrollWheelEventDeltaAxis1)
        let raw = whole != 0 ? Double(whole) : event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
        // Positivo = rodinha girada para cima, seja qual for a direção de rolagem do sistema.
        let lines = env.naturalScrolling() != reverse ? -raw : raw
        // Rodinhas de alta resolução mandam frações: um passo de zoom por linha inteira.
        // Um giro na direção contrária descarta a sobra da direção anterior.
        if lines * pendingLines < 0 { pendingLines = 0 }
        pendingLines += lines
        while abs(pendingLines) >= 1 {
            // Rodinha para cima aumenta, para baixo diminui.
            let zoomIn = pendingLines > 0
            env.press(env.keyCode(zoomIn ? .zoomIn : .zoomOut), .maskCommand)
            pendingLines -= zoomIn ? 1 : -1
            diagnose?({ zoomIn ? "zoom: aumentou (⌘+)" : "zoom: diminuiu (⌘−)" })
            if autoReset { setSteps(steps + (zoomIn ? 1 : -1)) }
        }
        return true
    }

    /// true engole a tecla: ela é reenviada depois do ⌘0.
    func handleKey(_ type: CGEventType, _ event: CGEvent) -> Bool {
        guard isZoomed, type == .keyDown,
              event.getIntegerValueField(.keyboardEventAutorepeat) == 0,
              let app = env.frontApp(), app == zoomedApp,
              let raw = UInt16(exactly: event.getIntegerValueField(.keyboardEventKeycode)),
              leavesPage(CGKeyCode(raw), event.flags.intersection(Self.modifierMask))
        else { return false }
        env.press(env.keyCode(.actualSize), .maskCommand)
        setSteps(0)
        env.repost(event)
        return true
    }

    /// Esquece o zoom sem mexer na página (desligado, repouso, Helper parando).
    func forget() {
        pendingLines = 0
        setSteps(0)
        zoomedApp = nil
    }

    /// Atalhos que recarregam a página ou mudam de página/aba, nos navegadores suportados.
    private func leavesPage(_ code: CGKeyCode, _ mods: CGEventFlags) -> Bool {
        // ⌃Tab / ⌃⇧Tab: próxima ou anterior aba.
        if code == 48 { return mods == .maskControl || mods == [.maskControl, .maskShift] }
        guard mods.contains(.maskCommand), !mods.contains(.maskControl) else { return false }
        // ⌘R, ⇧⌘R, ⌥⌘R: recarregar. ⌘W, ⌥⌘W: fechar.
        if code == env.keyCode(.reload) || code == env.keyCode(.closeTab) { return true }
        // ⌘[ ⌘] voltar/avançar; ⇧⌘[ ⇧⌘] trocar de aba.
        if code == env.keyCode(.backTab) || code == env.keyCode(.forwardTab) { return !mods.contains(.maskAlternate) }
        // ⌥⌘← ⌥⌘→: trocar de aba (Chrome, Safari).
        if code == 123 || code == 124 { return mods == [.maskCommand, .maskAlternate] || mods == .maskCommand }
        return false
    }

    private func setSteps(_ value: Int) {
        let was = isZoomed
        steps = value
        if was != isZoomed { onZoomedChange?() }
    }
}

extension PageZoom.Environment {
    static let live = PageZoom.Environment(
        frontApp: { FrontApp.bundleID },
        naturalScrolling: { UserDefaults.standard.object(forKey: "com.apple.swipescrolldirection") as? Bool ?? true },
        keyCode: { key in
            switch key {
            case .zoomIn: return KeyboardLayout.keyCode(typing: ["=", "+"], fallback: 24)
            case .zoomOut: return KeyboardLayout.keyCode(typing: ["-"], fallback: 27)
            case .actualSize: return KeyboardLayout.keyCode(typing: ["0"], fallback: 29)
            case .reload: return KeyboardLayout.keyCode(typing: ["r"], fallback: 15)
            case .closeTab: return KeyboardLayout.keyCode(typing: ["w"], fallback: 13)
            case .backTab: return KeyboardLayout.keyCode(typing: ["["], fallback: 33)
            case .forwardTab: return KeyboardLayout.keyCode(typing: ["]"], fallback: 30)
            }
        },
        press: { ActionRunner.key($0, $1) },
        repost: { ActionRunner.repost($0) })
}
