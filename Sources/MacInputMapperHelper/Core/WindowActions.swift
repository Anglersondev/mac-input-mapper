import AppKit
import MacInputMapperShared

enum WindowActions {
    private static let worker = DispatchQueue(label: "com.anglersondev.pulso.windows", qos: .userInitiated)

    static func schedule(_ layout: WindowLayoutAction) {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              let primary = NSScreen.screens.first else { return }
        let displays = NSScreen.screens.map {
            WindowDisplay.fromCocoa(frame: $0.frame, visibleFrame: $0.visibleFrame, primaryTop: primary.frame.maxY)
        }
        worker.async { perform(layout, pid: pid, displays: displays) }
    }

    private static func perform(_ layout: WindowLayoutAction, pid: pid_t, displays: [WindowDisplay]) {
        guard AXIsProcessTrusted() else { return }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        guard let window = focusedWindow(app) else { return }
        AXUIElementSetMessagingTimeout(window, 0.25)
        guard value(window, kAXSubroleAttribute) as? String == kAXStandardWindowSubrole,
              value(window, kAXMinimizedAttribute) as? Bool == false,
              value(window, "AXFullScreen") as? Bool != true,
              let frame = frame(window),
              let target = WindowLayoutGeometry.target(layout, window: frame, displays: displays),
              !WindowLayoutGeometry.approximatelyEqual(frame, target),
              isSettable(window, kAXPositionAttribute),
              layout == .center || isSettable(window, kAXSizeAttribute) else { return }

        func stillFocused() -> Bool {
            guard AXIsProcessTrusted(),
                  let focusedApp = value(AXUIElementCreateSystemWide(), kAXFocusedApplicationAttribute),
                  CFGetTypeID(focusedApp) == AXUIElementGetTypeID(),
                  CFEqual(focusedApp, app),
                  let current = focusedWindow(app) else { return false }
            return CFEqual(window, current)
        }

        guard stillFocused() else { return }
        var size = target.size
        var origin = target.origin
        let position = AXValueCreate(.cgPoint, &origin)
        let dimensions = AXValueCreate(.cgSize, &size)
        if layout != .center {
            guard let dimensions, AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, dimensions) == .success,
                  stillFocused() else { return }
        }
        guard let position, AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position) == .success
        else { return }
        if layout != .center, let dimensions, stillFocused() {
            // AppKit may constrain the first resize if the former position is near an edge.
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, dimensions)
        }
    }

    private static func isSettable(_ window: AXUIElement, _ key: String) -> Bool {
        var writable = DarwinBoolean(false)
        return AXUIElementIsAttributeSettable(window, key as CFString, &writable) == .success && writable.boolValue
    }

    private static func value(_ element: AXUIElement, _ key: String) -> CFTypeRef? {
        var data: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, key as CFString, &data) == .success else { return nil }
        return data
    }

    private static func focusedWindow(_ app: AXUIElement) -> AXUIElement? {
        guard let window = value(app, kAXFocusedWindowAttribute), CFGetTypeID(window) == AXUIElementGetTypeID()
        else { return nil }
        return window as! AXUIElement?
    }

    private static func frame(_ window: AXUIElement) -> CGRect? {
        guard let position = value(window, kAXPositionAttribute), CFGetTypeID(position) == AXValueGetTypeID(),
              let size = value(window, kAXSizeAttribute), CFGetTypeID(size) == AXValueGetTypeID()
        else { return nil }
        var origin = CGPoint.zero
        var dimensions = CGSize.zero
        guard AXValueGetValue(position as! AXValue, .cgPoint, &origin),
              AXValueGetValue(size as! AXValue, .cgSize, &dimensions) else { return nil }
        return CGRect(origin: origin, size: dimensions)
    }
}
