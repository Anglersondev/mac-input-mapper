import AppKit
import MacInputMapperShared

enum HelperPermissions {
    static func openSettings(for pane: PermissionSettings.Pane) -> Bool {
        let base = "x-apple.systempreferences:"
        let anchor = pane.settingsAnchor
        let destinations = [
            "com.apple.settings.PrivacySecurity.extension?\(anchor)",
            "com.apple.preference.security?\(anchor)",
            "com.apple.settings.PrivacySecurity.extension",
        ]
        for destination in destinations {
            if let url = URL(string: base + destination), NSWorkspace.shared.open(url) { return true }
        }
        return false
    }

    /// tccutil só recebe o identificador do Helper, nunca um reset global.
    static func clearOldDecisions(_ services: [String]) -> Bool {
        var cleared = true
        for service in services {
            let command = Process()
            command.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
            command.arguments = ["reset", service, IPC.helperBundleID]
            command.standardOutput = FileHandle.nullDevice
            command.standardError = FileHandle.nullDevice
            do {
                try command.run()
                command.waitUntilExit()
                if command.terminationStatus != 0 { cleared = false }
            } catch {
                cleared = false
            }
        }
        return cleared
    }
}
