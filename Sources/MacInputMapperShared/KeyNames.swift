import CoreGraphics

/// Tradução entre usos HID de teclado e keycodes do macOS.
/// Os dois descrevem a posição física da tecla, então a tabela vale para qualquer layout (ABNT2 incluso).
public enum KeyNames {
    private static let table: [UInt32: (CGKeyCode, String)] = [
        0x04: (0, "A"), 0x05: (11, "B"), 0x06: (8, "C"), 0x07: (2, "D"), 0x08: (14, "E"),
        0x09: (3, "F"), 0x0A: (5, "G"), 0x0B: (4, "H"), 0x0C: (34, "I"), 0x0D: (38, "J"),
        0x0E: (40, "K"), 0x0F: (37, "L"), 0x10: (46, "M"), 0x11: (45, "N"), 0x12: (31, "O"),
        0x13: (35, "P"), 0x14: (12, "Q"), 0x15: (15, "R"), 0x16: (1, "S"), 0x17: (17, "T"),
        0x18: (32, "U"), 0x19: (9, "V"), 0x1A: (13, "W"), 0x1B: (7, "X"), 0x1C: (16, "Y"),
        0x1D: (6, "Z"),
        0x1E: (18, "1"), 0x1F: (19, "2"), 0x20: (20, "3"), 0x21: (21, "4"), 0x22: (23, "5"),
        0x23: (22, "6"), 0x24: (26, "7"), 0x25: (28, "8"), 0x26: (25, "9"), 0x27: (29, "0"),
        0x28: (36, "↩"), 0x29: (53, "esc"), 0x2A: (51, "⌫"), 0x2B: (48, "⇥"), 0x2C: (49, L("espaço", "space")),
        0x2D: (27, "-"), 0x2E: (24, "="), 0x2F: (33, "["), 0x30: (30, "]"), 0x31: (42, "\\"),
        0x32: (42, "#"), 0x33: (41, ";"), 0x34: (39, "'"), 0x35: (50, "`"), 0x36: (43, ","), 0x37: (47, "."),
        0x38: (44, "/"),
        0x3A: (122, "F1"), 0x3B: (120, "F2"), 0x3C: (99, "F3"), 0x3D: (118, "F4"),
        0x3E: (96, "F5"), 0x3F: (97, "F6"), 0x40: (98, "F7"), 0x41: (100, "F8"),
        0x42: (101, "F9"), 0x43: (109, "F10"), 0x44: (103, "F11"), 0x45: (111, "F12"),
        // Print Screen, Scroll Lock e Pause chegam ao Mac como F13, F14 e F15; Insert vira Help.
        0x46: (105, "F13"), 0x47: (107, "F14"), 0x48: (113, "F15"), 0x49: (114, "Insert"),
        0x4A: (115, "Home"), 0x4B: (116, "Page Up"), 0x4C: (117, "⌦"), 0x4D: (119, "End"),
        0x4E: (121, "Page Down"), 0x4F: (124, "→"), 0x50: (123, "←"), 0x51: (125, "↓"), 0x52: (126, "↑"),
        // Teclado numérico. Muitos mouses de jogo e de escritório usam essas teclas nos botões extras.
        0x53: (71, "Clear"), 0x54: (75, "Num /"), 0x55: (67, "Num *"), 0x56: (78, "Num -"),
        0x57: (69, "Num +"), 0x58: (76, "Num ⌤"), 0x59: (83, "Num 1"), 0x5A: (84, "Num 2"),
        0x5B: (85, "Num 3"), 0x5C: (86, "Num 4"), 0x5D: (87, "Num 5"), 0x5E: (88, "Num 6"),
        0x5F: (89, "Num 7"), 0x60: (91, "Num 8"), 0x61: (92, "Num 9"), 0x62: (82, "Num 0"),
        0x63: (65, "Num ."), 0x64: (10, "§"), 0x65: (110, "Menu"), 0x67: (81, "Num ="),
        0x68: (105, "F13"), 0x69: (107, "F14"), 0x6A: (113, "F15"), 0x6B: (106, "F16"),
        0x6C: (64, "F17"), 0x6D: (79, "F18"), 0x6E: (80, "F19"), 0x6F: (90, "F20"),
        // International1 é a tecla "/ ?" do ABNT2; International3 é o ¥ do JIS.
        0x87: (94, "/?"), 0x89: (93, "¥"), 0x90: (104, "かな"), 0x91: (102, "英数"),
    ]

    public static func keyCode(forUsage usage: UInt32) -> CGKeyCode? { table[usage]?.0 }

    public static func name(forUsage usage: UInt32) -> String {
        table[usage]?.1 ?? L("tecla 0x", "key 0x") + String(usage, radix: 16, uppercase: true)
    }

    /// Bit de modificador do CGEvent para os usos 0xE0...0xE7.
    public static func modifierFlag(forUsage usage: UInt32) -> CGEventFlags? {
        switch usage {
        case 0xE0, 0xE4: return .maskControl
        case 0xE1, 0xE5: return .maskShift
        case 0xE2, 0xE6: return .maskAlternate
        case 0xE3, 0xE7: return .maskCommand
        default: return nil
        }
    }

    /// Modificadores que um atalho pode carregar. Bits desconhecidos vindos do arquivo são descartados.
    public static let shortcutModifiers: CGEventFlags = [.maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn]

    public static func isStandaloneModifier(_ code: UInt16) -> Bool {
        (54 ... 63).contains(code)
    }

    public static func symbols(for flags: CGEventFlags) -> String {
        var s = ""
        if flags.contains(.maskControl) { s += "⌃" }
        if flags.contains(.maskAlternate) { s += "⌥" }
        if flags.contains(.maskShift) { s += "⇧" }
        if flags.contains(.maskCommand) { s += "⌘" }
        return s
    }

    public static func physicalName(_ code: UInt16) -> String {
        if let named = specialName(forKeyCode: code) { return named }
        for usage in UInt32(0x04)...UInt32(0x63) {
            if let (match, name) = table[usage], match == code { return name }
        }
        return L("Tecla \(code)", "Key \(code)")
    }

    public static func mediaName(_ code: Int) -> String {
        switch code {
        case 0: return L("Volume +", "Volume up")
        case 1: return L("Volume −", "Volume down")
        case 2: return L("Brilho +", "Brightness up")
        case 3: return L("Brilho −", "Brightness down")
        case 7: return L("Silenciar", "Mute")
        case 16: return L("Reproduzir / pausar", "Play / pause")
        case 17: return L("Próxima faixa", "Next track")
        case 18: return L("Faixa anterior", "Previous track")
        case 14: return L("Ejetar", "Eject")
        case 19: return L("Avançar rápido", "Fast forward")
        case 20: return L("Retroceder", "Rewind")
        case 21: return L("Iluminação +", "Keyboard illumination up")
        case 22: return L("Iluminação −", "Keyboard illumination down")
        case 23: return L("Alternar iluminação", "Toggle keyboard illumination")
        default: return L("Mídia \(code)", "Media \(code)")
        }
    }

    /// Teclas que produzem texto (letras, números, pontuação, espaço e teclado numérico).
    /// O diagnóstico esconde essas teclas quando chegam sem ⌘, ⌃ ou ⌥, porque podem ser
    /// digitação de um teclado combinado com o mouse no mesmo receptor.
    public static func isTextUsage(_ usage: UInt32) -> Bool {
        switch usage {
        case 0x04 ... 0x27, 0x2C ... 0x38, 0x54 ... 0x57, 0x59 ... 0x64, 0x67, 0x87, 0x89: return true
        default: return false
        }
    }

    /// Nome legível de teclas que não viram um caractere visível (setas, F1, Esc...).
    /// Usado pelo gravador de atalhos, que de outro modo mostraria um caractere privado do Unicode.
    public static func specialName(forKeyCode code: UInt16) -> String? {
        switch code {
        case 36: return "↩"
        case 48: return "⇥"
        case 49: return L("espaço", "space")
        case 51: return "⌫"
        case 53: return "esc"
        case 71: return "Clear"
        case 76: return "⌤"
        case 114: return "Help"
        case 115: return "Home"
        case 116: return "Page Up"
        case 117: return "⌦"
        case 119: return "End"
        case 121: return "Page Down"
        case 123: return "←"
        case 124: return "→"
        case 125: return "↓"
        case 126: return "↑"
        default: break
        }
        return functionKeys[code]
    }

    private static let functionKeys: [UInt16: String] = [
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
        101: "F9", 109: "F10", 103: "F11", 111: "F12", 105: "F13", 107: "F14", 113: "F15",
        106: "F16", 64: "F17", 79: "F18", 80: "F19", 90: "F20",
    ]

    /// Usos HID Consumer → NX_KEYTYPE_* das teclas de mídia que o macOS conhece.
    public static func mediaKeyType(forConsumerUsage usage: UInt32) -> Int? {
        mediaKeyTypes[usage]
    }

    private static let mediaKeyTypes: [UInt32: Int] = [
        0x6F: 2, 0x70: 3, // brilho
        0xB0: 16, 0xB3: 19, 0xB4: 20, 0xB5: 17, 0xB6: 18, 0xCD: 16,
        0xE2: 7, 0xE9: 0, 0xEA: 1,
    ]
}
