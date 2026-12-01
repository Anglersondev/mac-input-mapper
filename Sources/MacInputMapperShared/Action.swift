import CoreGraphics
import Foundation

public struct KeyCombo: Codable, Hashable {
    public var keyCode: UInt16
    public var modifiers: UInt64
    public var display: String

    public init(keyCode: UInt16, modifiers: UInt64, display: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.display = display
    }
}

// Layout cases adapted from Rebind, © 2026 Sergey V. See REBIND-LICENSE.txt.
public enum WindowLayoutAction: String, Codable, CaseIterable, Hashable, Sendable {
    case leftHalf, rightHalf, fill, center, fillWithStageManager, fillCentered
    case topHalf, bottomHalf, topLeft, topRight, bottomLeft, bottomRight, nextDisplay

    public var title: String {
        switch self {
        case .leftHalf: return L("Metade esquerda", "Left half")
        case .rightHalf: return L("Metade direita", "Right half")
        case .fill: return L("Preencher a tela", "Fill screen")
        case .center: return L("Centralizar janela", "Center window")
        case .fillWithStageManager: return L("Preencher com margem à esquerda", "Fill with left margin")
        case .fillCentered: return L("Preencher com margens iguais", "Fill with equal margins")
        case .topHalf: return L("Metade superior", "Top half")
        case .bottomHalf: return L("Metade inferior", "Bottom half")
        case .topLeft: return L("Canto superior esquerdo", "Top left")
        case .topRight: return L("Canto superior direito", "Top right")
        case .bottomLeft: return L("Canto inferior esquerdo", "Bottom left")
        case .bottomRight: return L("Canto inferior direito", "Bottom right")
        case .nextDisplay: return L("Mover para a próxima tela", "Move to next display")
        }
    }
}

public enum Action: Codable, Hashable {
    case none
    case missionControl, appExpose, showDesktop, launchpad
    case spaceLeft, spaceRight
    case back, forward, middleClick
    case playPause, nextTrack, previousTrack, volumeUp, volumeDown, mute
    case lookUp, screenshot, screenshotRegion, screenshotFull, lockScreen
    case closeTab, newTab, reopenTab, zoomIn, zoomOut
    case shortcut(KeyCombo)
    case window(WindowLayoutAction)
    case openApp(path: String)
    case openURL(String)
    case insertText(String)

    public var title: String {
        switch self {
        case .window(let layout): return layout.title
        case .none: return L("Não fazer nada", "Do nothing")
        case .missionControl: return "Mission Control"
        case .appExpose: return L("Janelas do app", "App windows")
        case .showDesktop: return L("Mostrar a mesa", "Show desktop")
        case .launchpad: return "Launchpad / Apps"
        case .spaceLeft: return L("Mesa à esquerda", "Desktop to the left")
        case .spaceRight: return L("Mesa à direita", "Desktop to the right")
        case .back: return L("Voltar", "Back")
        case .forward: return L("Avançar", "Forward")
        case .middleClick: return L("Clique do meio", "Middle click")
        case .playPause: return L("Tocar / pausar", "Play / pause")
        case .nextTrack: return L("Próxima faixa", "Next track")
        case .previousTrack: return L("Faixa anterior", "Previous track")
        case .volumeUp: return L("Aumentar volume", "Volume up")
        case .volumeDown: return L("Diminuir volume", "Volume down")
        case .mute: return L("Silenciar", "Mute")
        case .lookUp: return L("Pesquisar palavra", "Look up word")
        case .screenshot: return L("Opções de captura de tela", "Screenshot options")
        case .screenshotRegion: return L("Capturar uma região", "Capture a region")
        case .screenshotFull: return L("Capturar a tela inteira", "Capture full screen")
        case .lockScreen: return L("Bloquear tela", "Lock screen")
        case .closeTab: return L("Fechar aba (⌘W)", "Close tab (⌘W)")
        case .newTab: return L("Nova aba (⌘T)", "New tab (⌘T)")
        case .reopenTab: return L("Reabrir aba (⌘⇧T)", "Reopen tab (⌘⇧T)")
        case .zoomIn: return L("Aumentar zoom", "Zoom in")
        case .zoomOut: return L("Diminuir zoom", "Zoom out")
        case .shortcut(let k): return L("Atalho \(k.display)", "Shortcut \(k.display)")
        case .openURL(let raw): return L("Abrir", "Open") + " " + (Self.webURL(raw)?.host ?? raw)
        case .insertText: return L("Inserir texto", "Insert text")
        case .openApp(let path): return L("Abrir", "Open") + " \(FileManager.default.displayName(atPath: path).replacingOccurrences(of: ".app", with: ""))"
        }
    }

    public var symbol: String {
        switch self {
        case .window: return "macwindow"
        case .none: return "nosign"
        case .missionControl: return "rectangle.3.group"
        case .appExpose: return "rectangle.stack"
        case .showDesktop: return "menubar.dock.rectangle"
        case .launchpad: return "square.grid.3x3"
        case .spaceLeft: return "arrow.left.square"
        case .spaceRight: return "arrow.right.square"
        case .back: return "chevron.backward"
        case .forward: return "chevron.forward"
        case .middleClick: return "computermouse"
        case .playPause: return "playpause"
        case .nextTrack: return "forward"
        case .previousTrack: return "backward"
        case .volumeUp: return "speaker.plus"
        case .volumeDown: return "speaker.minus"
        case .mute: return "speaker.slash"
        case .lookUp: return "character.book.closed"
        case .screenshot, .screenshotRegion, .screenshotFull: return "camera.viewfinder"
        case .lockScreen: return "lock"
        case .closeTab: return "xmark.square"
        case .newTab: return "plus.square"
        case .reopenTab: return "arrow.uturn.backward.square"
        case .zoomIn: return "plus.magnifyingglass"
        case .zoomOut: return "minus.magnifyingglass"
        case .shortcut: return "command"
        case .openApp: return "app"
        case .openURL: return "link"
        case .insertText: return "text.cursor"
        }
    }

    /// Versão segura de uma ação lida do arquivo, ou nil se ela não puder ser executada.
    public func sanitized() -> Action? {
        switch self {
        case .shortcut(var combo):
            // Keycodes virtuais do macOS ficam abaixo de 128.
            guard combo.keyCode < 128, !KeyNames.isStandaloneModifier(combo.keyCode) else { return nil }
            combo.modifiers &= KeyNames.shortcutModifiers.rawValue
            return .shortcut(combo)
        case .openURL(let raw):
            return Self.webURL(raw).map { .openURL($0.absoluteString) }
        case .insertText(let text):
            return !text.isEmpty && text.utf16.count <= 4096 ? self : nil
        case .openApp(let path):
            // Só caminhos absolutos; na hora de abrir o Helper ainda confere se é um app de verdade.
            guard path.hasPrefix("/"), !path.contains("\0") else { return nil }
            return self
        default:
            return self
        }
    }

    public static func webURL(_ raw: String) -> URL? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.utf8.count <= 4096,
              let url = URL(string: text), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http", let host = url.host, !host.isEmpty
        else { return nil }
        return url
    }

    public static let groups: [(String, [Action])] = [
        (L("Janelas e mesas", "Windows and desktops"), [.missionControl, .appExpose, .showDesktop, .launchpad, .spaceLeft, .spaceRight]),
        (L("Navegação", "Navigation"), [.back, .forward, .middleClick, .closeTab, .newTab, .reopenTab, .zoomIn, .zoomOut]),
        (L("Mídia", "Media"), [.playPause, .nextTrack, .previousTrack, .volumeUp, .volumeDown, .mute]),
        (L("Sistema", "System"), [.screenshotRegion, .screenshotFull, .screenshot, .lockScreen, .lookUp, .none]),
    ]
}
