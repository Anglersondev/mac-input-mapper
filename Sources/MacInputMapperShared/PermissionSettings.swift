import Foundation

public enum PermissionSettings {
    public enum RemappingPanel {
        case accessibility, deviceControl, protectionOverride

        public init(version: OperatingSystemVersion) {
            switch (version.majorVersion, version.minorVersion) {
            case (..<27, _): self = .accessibility
            case (27, ..<3): self = .deviceControl
            default: self = .protectionOverride
            }
        }

        public var title: String {
            switch self {
            case .accessibility: return L("Acessibilidade", "Accessibility")
            case .deviceControl: return L("Controle do Dispositivo e Acesso a Dados", "Device Control and Data Access")
            case .protectionOverride: return L("Ignorar Proteção do Sistema e dos Apps", "System & App Protection Override")
            }
        }
    }

    public static let remappingPanel = RemappingPanel(version: ProcessInfo.processInfo.operatingSystemVersion)

    public enum Pane: Hashable {
        case remapping, inputMonitoring

        public var title: String {
            switch self {
            case .remapping: return remappingPanel.title
            case .inputMonitoring: return L("Monitoração de Entrada", "Input Monitoring")
            }
        }

        public var settingsAnchor: String {
            switch self {
            // Em 27.3, a URL antiga abre o painel de controle para apps comuns.
            case .remapping: return "Privacy_Accessibility"
            case .inputMonitoring: return "Privacy_ListenEvent"
            }
        }

        public func isAuthorized(_ status: IPC.Status) -> Bool {
            switch self {
            case .remapping: return status.accessibility
            case .inputMonitoring: return status.inputMonitoring
            }
        }

        public func isReady(_ status: IPC.Status) -> Bool {
            switch self {
            case .remapping: return status.running
            case .inputMonitoring: return status.hidReady && status.specialKeysReady
            }
        }

        /// A limpeza é uma ação do usuário e só faz sentido quando o Helper atual respondeu que
        /// o acesso falta. Uma autorização que funciona ou um estado desconhecido fica intacto.
        public func servicesToReset(status: IPC.Status?, panel: RemappingPanel = remappingPanel) -> [String] {
            guard let status, !isAuthorized(status), !isReady(status) else { return [] }
            switch self {
            case .inputMonitoring: return ["ListenEvent"]
            case .remapping:
                // Builds antigos podem deixar uma autorização de Acessibilidade com outra
                // assinatura. Preserve o acesso a janelas se ele ainda funciona.
                if panel == .protectionOverride && status.windowAccess { return ["PostEvent"] }
                return ["Accessibility", "PostEvent"]
            }
        }
    }
}
