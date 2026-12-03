import CoreGraphics
import Foundation

/// Algo que o mouse faz e que pode ser remapeado.
///
/// Mouses mandam os botões laterais de jeitos diferentes. Os "bem comportados" mandam
/// Botão 4/5, que o macOS entrega como clique de mouse. Muitos mouses Bluetooth baratos
/// mandam uma tecla de mídia (Voltar/Avançar) ou um atalho de teclado no lugar. Esses
/// chegam como `.hid`, lidos direto do relatório HID do mouse.
public enum Trigger: Hashable, Codable {
    /// Número do botão como o macOS conta: 2 = meio, 3 = Botão 4, 4 = Botão 5...
    case button(Int)
    /// Uso HID cru vindo de um mouse (tecla de mídia, tecla de teclado, página do fabricante).
    case hid(page: UInt32, usage: UInt32)

    case key(code: UInt16, modifiers: UInt64)
    case media(code: Int)
    /// Tecla de ação de um teclado, independente dos botões HID do mouse.
    case keyboardHID(page: UInt32, usage: UInt32)

    public static let consumerPage: UInt32 = 0x0C
    public static let keyboardPage: UInt32 = 0x07
    /// Página Consumer proprietária anunciada pelo Pebble K380s.
    public static let vendorConsumerPage: UInt32 = 0xFF0C

    /// Mídia padrão tem uma identidade global única, independente da ordem dos
    /// callbacks HID/Quartz. Sinais sem equivalente conhecido mantêm o uso HID real.
    public var canonical: Trigger {
        if case .keyboardHID(Self.consumerPage, let usage) = self,
           let code = KeyNames.mediaKeyType(forConsumerUsage: usage) { return .media(code: code) }
        return self
    }

    public var title: String {
        switch self {
        case .key(let code, let modifiers):
            return KeyNames.symbols(for: CGEventFlags(rawValue: modifiers)) + KeyNames.physicalName(code)
        case .media(let code): return KeyNames.mediaName(code)
        case .keyboardHID(let page, let usage): return KeyNames.consumerName(page: page, usage: usage)
        case .button(2): return L("Botão do meio", "Middle button")
        case .button(let n): return L("Botão \(n + 1)", "Button \(n + 1)")
        case .hid(Self.consumerPage, 0x224): return L("Botão lateral (Voltar)", "Side button (Back)")
        case .hid(Self.consumerPage, 0x225): return L("Botão lateral (Avançar)", "Side button (Forward)")
        case .hid(Self.consumerPage, let u): return L("Botão especial 0x\(String(u, radix: 16, uppercase: true))", "Special button 0x\(String(u, radix: 16, uppercase: true))")
        case .hid(Self.keyboardPage, let u): return L("Botão que envia “\(KeyNames.name(forUsage: u))”", "Button that sends “\(KeyNames.name(forUsage: u))”")
        case .hid(let p, let u): return L("Sinal 0x\(String(p, radix: 16)):0x\(String(u, radix: 16))", "Signal 0x\(String(p, radix: 16)):0x\(String(u, radix: 16))")
        }
    }

    public var subtitle: String {
        switch self {
        case .key: return L("Tecla física ou combinação", "Physical key or shortcut")
        case .media: return L("Tecla de mídia", "Media key")
        case .keyboardHID: return L("Tecla especial do teclado", "Special keyboard key")
        case .button(2): return L("Clique na rodinha", "Scroll wheel click")
        case .button(3): return L("Normalmente o lateral de trás (Voltar)", "Usually the rear side button (Back)")
        case .button(4): return L("Normalmente o lateral da frente (Avançar)", "Usually the front side button (Forward)")
        case .button: return L("Botão extra do mouse", "Extra mouse button")
        case .hid(Self.consumerPage, _): return L("Seu mouse envia este botão como tecla de mídia", "Your mouse sends this button as a media key")
        case .hid(Self.keyboardPage, _): return L("Seu mouse envia este botão como atalho de teclado", "Your mouse sends this button as a keyboard shortcut")
        case .hid: return L("Sinal próprio do fabricante", "Manufacturer-specific signal")
        }
    }

    public var symbol: String {
        switch self {
        case .button(2): return "computermouse"
        case .hid(Self.consumerPage, 0x224), .button(3): return "arrow.left.circle"
        case .hid(Self.consumerPage, 0x225), .button(4): return "arrow.right.circle"
        case .key, .hid(Self.keyboardPage, _): return "keyboard"
        case .media: return "playpause"
        case .keyboardHID(let page, let usage): return KeyNames.consumerSymbol(page: page, usage: usage)
        default: return "circle.grid.cross"
        }
    }

    public var isHID: Bool {
        switch self {
        case .hid, .keyboardHID: return true
        default: return false
        }
    }

    public var isKeyboard: Bool {
        switch self {
        case .key, .media, .keyboardHID: return true
        default: return false
        }
    }

    /// Gatilhos que o Helper consegue produzir. Qualquer outra coisa vinda do arquivo é descartada:
    /// os botões 0 e 1 (esquerdo e direito) nunca passam pelo motor, e só as páginas de teclado
    /// e Consumer viram gatilho HID.
    public var isValid: Bool {
        switch self {
        case .key(let code, let modifiers):
            // CGKeyCode é UInt16. Teclas especiais de versões novas do macOS não
            // precisam estar na tabela ANSI (0...127) para poderem ser gravadas.
            return code != UInt16.max && !KeyNames.isStandaloneModifier(code) && modifiers & ~Self.keyModifiers.rawValue == 0 && !Self.isEmergencyKey(code, modifiers)
        case .media(let code): return (0 ... 255).contains(code)
        case .keyboardHID(let page, let usage):
            return (page == Self.consumerPage || page == Self.vendorConsumerPage)
                && (1 ... 0xFFFF).contains(usage) && usage != 0x238
                && (page != Self.vendorConsumerPage || usage <= 0x2FF)
        case .button(let n):
            return (2 ... 31).contains(n)
        case .hid(Self.keyboardPage, let usage):
            return (0x04 ... 0xFFFF).contains(usage) && !(0xE0 ... 0xE7).contains(usage)
        case .hid(Self.consumerPage, let usage):
            return usage != 0 && usage != 0x238 && usage <= 0xFFFF
        case .hid:
            return false
        }
    }
    public static let keyModifiers: CGEventFlags = [.maskControl, .maskAlternate, .maskShift, .maskCommand]

    public static func isEmergencyKey(_ code: UInt16, _ modifiers: UInt64) -> Bool {
        code == 53 && modifiers == keyModifiers.rawValue
    }
}

/// Como o botão foi usado.
public enum ClickKind: String, Codable, CaseIterable, Identifiable {
    case click, doubleClick, hold, dragUp, dragDown, dragLeft, dragRight

    public var id: String { rawValue }

    public static let basic: [ClickKind] = [.click, .doubleClick, .hold]
    public static let drags: [ClickKind] = [.dragUp, .dragDown, .dragLeft, .dragRight]

    public var title: String {
        switch self {
        case .click: return L("Clique", "Click")
        case .doubleClick: return L("Clique duplo", "Double click")
        case .hold: return L("Segurar", "Hold")
        case .dragUp: return L("Segurar e arrastar para cima", "Hold and drag up")
        case .dragDown: return L("Segurar e arrastar para baixo", "Hold and drag down")
        case .dragLeft: return L("Segurar e arrastar para a esquerda", "Hold and drag left")
        case .dragRight: return L("Segurar e arrastar para a direita", "Hold and drag right")
        }
    }

    public var symbol: String {
        switch self {
        case .click: return "cursorarrow.click"
        case .doubleClick: return "cursorarrow.click.2"
        case .hold: return "hand.tap"
        case .dragUp: return "arrow.up"
        case .dragDown: return "arrow.down"
        case .dragLeft: return "arrow.left"
        case .dragRight: return "arrow.right"
        }
    }
}
