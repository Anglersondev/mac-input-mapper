import MacInputMapperShared
import AppKit

/// Executa ações. Todo evento sintético leva `marker`, para o nosso próprio event tap ignorá-lo:
/// uma ação nunca é lida de volta como entrada física (sem loops nem cliques repetidos).
enum ActionRunner {
    static let marker: Int64 = 0x4D46_4C49 // "MFLI"

    static func perform(_ action: Action) {
        switch action {
        case .window(let layout): WindowActions.schedule(layout)
        case .none: break
        case .screenshotRegion: key(21, [.maskCommand, .maskShift])
        case .screenshotFull: key(20, [.maskCommand, .maskShift])
        case .missionControl: missionControl()
        case .appExpose: key(125, [.maskControl, .maskSecondaryFn, .maskNumericPad])
        case .showDesktop: key(103, [])
        case .launchpad: openFirstApp(["/System/Applications/Apps.app", "/System/Applications/Launchpad.app"])
        case .spaceLeft: key(123, [.maskControl, .maskSecondaryFn, .maskNumericPad])
        case .spaceRight: key(124, [.maskControl, .maskSecondaryFn, .maskNumericPad])
        case .back: mouseClick(button: 3)
        case .forward: mouseClick(button: 4)
        case .middleClick: mouseClick(button: 2)
        case .playPause: mediaKey(16)
        case .nextTrack: mediaKey(17)
        case .previousTrack: mediaKey(18)
        case .volumeUp: mediaKey(0)
        case .volumeDown: mediaKey(1)
        case .mute: mediaKey(7)
        // Atalhos globais do sistema (Consultar, Captura de Tela) são definidos pela posição da tecla.
        case .lookUp: key(2, [.maskControl, .maskCommand])
        case .screenshot: key(23, [.maskCommand, .maskShift])
        // Itens de menu são reconhecidos pelo caractere: procuramos a tecla no layout atual.
        case .lockScreen: key(KeyboardLayout.keyCode(typing: ["q"], fallback: 12), [.maskControl, .maskCommand])
        case .closeTab: key(KeyboardLayout.keyCode(typing: ["w"], fallback: 13), .maskCommand)
        case .newTab: key(KeyboardLayout.keyCode(typing: ["t"], fallback: 17), .maskCommand)
        case .reopenTab: key(KeyboardLayout.keyCode(typing: ["t"], fallback: 17), [.maskCommand, .maskShift])
        case .zoomIn: key(KeyboardLayout.keyCode(typing: ["=", "+"], fallback: 24), .maskCommand)
        case .zoomOut: key(KeyboardLayout.keyCode(typing: ["-"], fallback: 27), .maskCommand)
        // Gravado no próprio teclado e layout do usuário: a posição já é a certa.
        case .shortcut(let combo):
            key(CGKeyCode(combo.keyCode), CGEventFlags(rawValue: combo.modifiers).intersection(KeyNames.shortcutModifiers))
        case .openApp(let path): openApp(path)
        case .openURL(let raw):
            if let url = Action.webURL(raw) {
                DispatchQueue.main.async { NSWorkspace.shared.open(url) }
            }
        case .insertText(let text):
            DispatchQueue.main.async { typeText(text) }
        }
    }

    enum ZoomCommand { case zoomIn, zoomOut, reset }

    /// Atalhos de zoom do navegador (⌘+, ⌘-, ⌘0), pelo caractere do layout atual.
    static func zoom(_ command: ZoomCommand) {
        switch command {
        case .zoomIn: perform(.zoomIn)
        case .zoomOut: perform(.zoomOut)
        case .reset: key(KeyboardLayout.keyCode(typing: ["0"], fallback: 29), .maskCommand)
        }
    }

    /// Reproduz o comportamento original de um gatilho que foi interceptado mas não tem ação para esse uso.
    static func passthrough(_ trigger: Trigger, modifiers: CGEventFlags) {
        switch trigger {
        case .button(let n): mouseClick(button: n)
        case .key(let code, let flags): key(code, CGEventFlags(rawValue: flags))
        case .media(let code): mediaKey(code)
        case .keyboardHID(Trigger.consumerPage, let usage):
            if let type = KeyNames.mediaKeyType(forConsumerUsage: usage) { mediaKey(type) }
            else {
                switch usage {
                case 0x65: perform(.screenshotRegion)
                case 0x221: key(49, .maskCommand)
                case 0x224: perform(.back)
                case 0x225: perform(.forward)
                case 0x29D: key(49, [.maskControl, .maskCommand])
                case 0x29F: perform(.missionControl)
                case 0x2A0: perform(.showDesktop)
                case 0x2A2: perform(.launchpad)
                default: break
                }
            }
        case .keyboardHID: break
        case .hid(Trigger.consumerPage, 0x224): perform(.back)
        case .hid(Trigger.consumerPage, 0x225): perform(.forward)
        case .hid(Trigger.consumerPage, let usage):
            // Tecla de mídia vinda do mouse (tocar/pausar, volume...): antes ela simplesmente sumia.
            if let type = KeyNames.mediaKeyType(forConsumerUsage: usage) { mediaKey(type) }
        case .hid(Trigger.keyboardPage, let usage):
            if let code = KeyNames.keyCode(forUsage: usage) { key(code, modifiers) }
        case .hid: break
        }
    }

    // MARK: Eventos sintéticos

    private static func mark(_ e: CGEvent) -> CGEvent {
        e.setIntegerValueField(.eventSourceUserData, value: marker)
        return e
    }

    static func key(_ code: CGKeyCode, _ flags: CGEventFlags) {
        for down in [true, false] { keyEvent(code, flags, down: down) }
    }

    static func keyEvent(_ code: CGKeyCode, _ flags: CGEventFlags, down: Bool, repeated: Bool = false) {
        let source = CGEventSource(stateID: .privateState)
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down) else { return }
        event.flags = flags
        event.setIntegerValueField(.keyboardEventAutorepeat, value: repeated ? 1 : 0)
        mark(event).post(tap: .cghidEventTap)
    }

    private static func typeText(_ text: String) {
        guard let source = CGEventSource(stateID: .privateState) else { return }
        for character in text {
            let units = Array(String(character).utf16)
            if character == "\n" || character == "\t" {
                key(character == "\n" ? 36 : 48, [])
                continue
            }
            for down in [true, false] {
                guard let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down) else { return }
                event.flags = []
                units.withUnsafeBufferPointer {
                    event.keyboardSetUnicodeString(stringLength: $0.count, unicodeString: $0.baseAddress)
                }
                mark(event).post(tap: .cghidEventTap)
            }
        }
    }

    static func mouseClick(button: Int) {
        let location = CGEvent(source: nil)?.location ?? .zero
        let src = CGEventSource(stateID: .hidSystemState)
        let mb = CGMouseButton(rawValue: UInt32(button)) ?? .center
        for type in [CGEventType.otherMouseDown, .otherMouseUp] {
            guard let e = CGEvent(mouseEventSource: src, mouseType: type, mouseCursorPosition: location, mouseButton: mb) else { continue }
            e.setIntegerValueField(.mouseEventButtonNumber, value: Int64(button))
            // Alguns apps (abrir link em nova aba, por exemplo) ignoram cliques sem contagem.
            e.setIntegerValueField(.mouseEventClickState, value: 1)
            mark(e).post(tap: .cghidEventTap)
        }
    }

    /// Entrega ao sistema um aperto que tinha sido engolido, no ponto onde ele aconteceu.
    /// O arraste e a soltura reais vêm em seguida, então o app vê um arraste comum.
    static func mouseDown(button: Int, at location: CGPoint) {
        let src = CGEventSource(stateID: .hidSystemState)
        let mb = CGMouseButton(rawValue: UInt32(button)) ?? .center
        guard let e = CGEvent(mouseEventSource: src, mouseType: .otherMouseDown, mouseCursorPosition: location, mouseButton: mb) else { return }
        e.setIntegerValueField(.mouseEventButtonNumber, value: Int64(button))
        e.setIntegerValueField(.mouseEventClickState, value: 1)
        mark(e).post(tap: .cghidEventTap)
    }

    /// Teclas de mídia (NX_KEYTYPE_*), enviadas como o teclado da Apple faz.
    static func mediaKey(_ keyType: Int) {
        for down in [true, false] {
            let state = down ? 0xA00 : 0xB00
            let event = NSEvent.otherEvent(
                with: .systemDefined, location: .zero,
                modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state)),
                timestamp: 0, windowNumber: 0, context: nil,
                subtype: 8, data1: (keyType << 16) | state, data2: -1)
            if let cg = event?.cgEvent { mark(cg).post(tap: .cghidEventTap) }
        }
    }

    // MARK: Apps

    /// Só abre pacotes de aplicativo de verdade. O caminho vem de um arquivo que outro processo
    /// do usuário poderia editar; sem essa conferência, um script ou documento seria "aberto".
    static func openApp(_ path: String) {
        guard let url = validApplicationURL(path) else {
            NSLog("Mac Input Mapper: the configured app could not be opened (not an application bundle).")
            return
        }
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
    }

    static func validApplicationURL(_ path: String) -> URL? {
        guard path.hasPrefix("/") else { return nil }
        let url = URL(fileURLWithPath: path).standardizedFileURL
        var isDirectory: ObjCBool = false
        guard url.pathExtension.lowercased() == "app",
              FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory), isDirectory.boolValue,
              let bundle = Bundle(url: url), bundle.bundleIdentifier != nil,
              (bundle.object(forInfoDictionaryKey: "CFBundlePackageType") as? String ?? "APPL") == "APPL"
        else { return nil }
        return url
    }

    // MARK: Dock / Mission Control

    private static func missionControl() {
        let app = "/System/Applications/Mission Control.app"
        if FileManager.default.fileExists(atPath: app) {
            openFirstApp([app])
        } else {
            key(126, [.maskControl, .maskSecondaryFn, .maskNumericPad])
        }
    }

    private static func openFirstApp(_ paths: [String]) {
        guard let path = paths.first(where: { FileManager.default.fileExists(atPath: $0) }) else { return }
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: .init())
    }
}
