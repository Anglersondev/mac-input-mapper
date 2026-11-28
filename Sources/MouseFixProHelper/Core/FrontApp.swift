import AppKit

/// App da frente, mantido em cache por notificação para não consultar o sistema a cada clique.
enum FrontApp {
    private(set) static var bundleID: String? = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    private static var observer: NSObjectProtocol?

    static func startObserving(_ onChange: @escaping () -> Void) {
        guard observer == nil else { return }
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard bundleID != app?.bundleIdentifier else { return }
            bundleID = app?.bundleIdentifier
            onChange()
        }
    }
}
