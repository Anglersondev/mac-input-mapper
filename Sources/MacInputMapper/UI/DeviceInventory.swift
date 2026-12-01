import Foundation
import IOKit.hid

struct DetectedDevice: Hashable {
    let name: String
    let transport: String
    let vendor: Int
    let product: Int

    static func read(usage: Int) -> [DetectedDevice] {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(kIOHIDDeviceKey),
                                           &iterator) == KERN_SUCCESS else { return [] }
        defer { IOObjectRelease(iterator) }

        var result = Set<DetectedDevice>()
        while true {
            let device = IOIteratorNext(iterator)
            guard device != 0 else { break }
            defer { IOObjectRelease(device) }
            func property(_ key: String) -> Any? {
                IORegistryEntryCreateCFProperty(device, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
            }
            guard property(kIOHIDPrimaryUsagePageKey) as? Int == 1,
                  property(kIOHIDPrimaryUsageKey) as? Int == usage,
                  let name = property(kIOHIDProductKey) as? String, !name.isEmpty,
                  property("Built-In") as? Bool != true,
                  let transport = property(kIOHIDTransportKey) as? String,
                  transport.localizedCaseInsensitiveContains("bluetooth") || transport.localizedCaseInsensitiveContains("usb")
            else { continue }
            result.insert(DetectedDevice(name: name, transport: transport,
                                         vendor: property(kIOHIDVendorIDKey) as? Int ?? 0,
                                         product: property(kIOHIDProductIDKey) as? Int ?? 0))
        }
        return result.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
