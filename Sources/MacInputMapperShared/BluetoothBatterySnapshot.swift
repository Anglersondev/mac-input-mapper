import CoreFoundation
import Foundation

/// Reads the connected-device battery values reported by macOS System Information.
public enum BluetoothBatterySnapshot {
    public static func percentages(from data: Data) -> [String: Int] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let controllers = root["SPBluetoothDataType"] as? [[String: Any]] else { return [:] }
        var result: [String: Int] = [:]
        var seen = Set<String>()
        for controller in controllers {
            let connected = controller["device_connected"] as? [[String: Any]] ?? []
            for device in connected {
                for (name, raw) in device {
                    guard seen.insert(name).inserted else {
                        result.removeValue(forKey: name)
                        continue
                    }
                    guard let properties = raw as? [String: Any],
                          let value = percentage(properties["device_batteryLevelMain"]) else { continue }
                    result[name] = value
                }
            }
        }
        return result
    }

    private static func percentage(_ raw: Any?) -> Int? {
        let value: Int?
        if let string = raw as? String {
            var text = string.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.hasSuffix("%") { text.removeLast() }
            value = Int(text.trimmingCharacters(in: .whitespacesAndNewlines))
        } else if let number = raw as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            let double = number.doubleValue
            value = double.isFinite && (0 ... 100).contains(double) && double.rounded() == double ? Int(double) : nil
        } else {
            value = nil
        }
        guard let value, (0 ... 100).contains(value) else { return nil }
        return value
    }
}
