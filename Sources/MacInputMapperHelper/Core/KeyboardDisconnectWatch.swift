import Foundation
import IOKit.hid

/// Watches registry removals. No HID reports or text are read here.
final class KeyboardDisconnectWatch {
    private var port: IONotificationPortRef?
    private var iterator: io_iterator_t = 0
    private var changed: (() -> Void)?

    func start(_ changed: @escaping () -> Void) {
        guard port == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        let matching = NSMutableDictionary(dictionary: IOServiceMatching(kIOHIDDeviceKey))
        matching[kIOPropertyMatchKey] = [kIOHIDPrimaryUsagePageKey: 1, kIOHIDPrimaryUsageKey: 6]
        self.changed = changed
        self.port = port
        if let source = IONotificationPortGetRunLoopSource(port)?.takeUnretainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        }
        let result = IOServiceAddMatchingNotification(port, kIOTerminatedNotification,
            matching, { context, iterator in
                guard KeyboardDisconnectWatch.drain(iterator), let context else { return }
                Unmanaged<KeyboardDisconnectWatch>.fromOpaque(context).takeUnretainedValue().changed?()
            }, Unmanaged.passUnretained(self).toOpaque(), &iterator)
        if result == KERN_SUCCESS { _ = Self.drain(iterator) } else { stop() }
    }

    func stop() {
        if iterator != 0 { IOObjectRelease(iterator); iterator = 0 }
        if let port { IONotificationPortDestroy(port) }
        port = nil
        changed = nil
    }

    private static func drain(_ iterator: io_iterator_t) -> Bool {
        var result = false
        var removed = IOIteratorNext(iterator)
        while removed != 0 {
            result = true
            IOObjectRelease(removed)
            removed = IOIteratorNext(iterator)
        }
        return result
    }
}
