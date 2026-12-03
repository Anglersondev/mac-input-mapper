import ApplicationServices
import IOKit.hid
import MacInputMapperShared

enum Permissions {
    /// Necessária para interceptar cliques e gerar eventos.
    static var remapping: Bool {
        if CGPreflightPostEventAccess() { return true }
        // No macOS 27.3, Acessibilidade e PostEvent estão em painéis diferentes.
        return PermissionSettings.remappingPanel != .protectionOverride && windowAccess
    }

    static var windowAccess: Bool { AXIsProcessTrusted() }

    /// Necessária para ler os sinais especiais de mouses e teclados.
    static var inputMonitoring: Bool {
        IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted
            || CGPreflightListenEventAccess()
    }

    static func requestRemapping() {
        guard !remapping else { return }
        if PermissionSettings.remappingPanel == .accessibility {
            let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
        } else {
            _ = CGRequestPostEventAccess()
        }
    }

    static func requestInputMonitoring() {
        guard !inputMonitoring else { return }
        _ = CGRequestListenEventAccess()
    }
}
