import CoreGraphics
import Foundation

/// A fileira do Pebble Keys 2 K380s. Cada botão grava o sinal real: o firmware pode
/// enviar Consumer HID, mídia ou um atalho diferente conforme o SO e o Fn Lock.
public enum SpecialKey: String, CaseIterable, Identifiable, Codable {
    case desktop, search, back, dictation, emoji, screenshot, playPause, mute, volumeDown, volumeUp

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .desktop: return L("Mostrar mesa", "Show desktop")
        case .search: return L("Buscar", "Search")
        case .back: return L("Voltar", "Back")
        case .dictation: return L("Ditado", "Dictation")
        case .emoji: return "Emoji"
        case .screenshot: return L("Câmera / captura", "Camera / screenshot")
        case .playPause: return L("Reproduzir / pausar", "Play / pause")
        case .mute: return L("Silenciar", "Mute")
        case .volumeDown: return L("Volume −", "Volume down")
        case .volumeUp: return L("Volume +", "Volume up")
        }
    }
    public var symbol: String {
        switch self {
        case .desktop: return "macwindow"
        case .search: return "magnifyingglass"
        case .back: return "arrow.left"
        case .dictation: return "mic"
        case .emoji: return "face.smiling"
        case .screenshot: return "camera.viewfinder"
        case .playPause: return "playpause"
        case .mute: return "speaker.slash"
        case .volumeDown: return "speaker.wave.1"
        case .volumeUp: return "speaker.wave.3"
        }
    }
}

/// Nome escolhido na fileira visual, associado ao sinal efetivamente gravado.
public struct SpecialKeyLabel: Codable, Hashable {
    public var trigger: Trigger
    public var key: SpecialKey
    public init(trigger: Trigger, key: SpecialKey) { self.trigger = trigger; self.key = key }
}

extension KeyNames {
    public static func consumerName(page: UInt32, usage: UInt32) -> String {
        if page == Trigger.consumerPage {
            if let code = mediaKeyType(forConsumerUsage: usage) { return mediaName(code) }
            switch usage {
            case 0x65: return SpecialKey.screenshot.title
            case 0xCF: return SpecialKey.dictation.title
            case 0x221: return SpecialKey.search.title
            case 0x224: return SpecialKey.back.title
            case 0x225: return L("Avançar", "Forward")
            case 0x29D: return L("Emoji / idioma", "Emoji / language")
            case 0x29F: return L("Mission Control", "Mission Control")
            case 0x2A0: return SpecialKey.desktop.title
            case 0x2A2: return L("Apps", "Apps")
            default: break
            }
        }
        return L("Tecla especial", "Special key") + String(format: " %04X:%04X", page, usage)
    }

    public static func consumerSymbol(page: UInt32, usage: UInt32) -> String {
        guard page == Trigger.consumerPage else { return "keyboard" }
        switch usage {
        case 0x65: return SpecialKey.screenshot.symbol
        case 0xCF: return SpecialKey.dictation.symbol
        case 0x221: return SpecialKey.search.symbol
        case 0x224: return SpecialKey.back.symbol
        case 0x29D: return SpecialKey.emoji.symbol
        case 0x29F, 0x2A0, 0x2A2: return "macwindow"
        case 0xE2: return SpecialKey.mute.symbol
        case 0xEA: return SpecialKey.volumeDown.symbol
        case 0xE9: return SpecialKey.volumeUp.symbol
        default: return "playpause"
        }
    }
}
