import Foundation
import MacInputMapperShared

/// A cached, on-demand UI query. The Helper never starts a battery polling process.
actor DeviceBatteryReader {
    static let shared = DeviceBatteryReader()
    private var cached: [String: Int] = [:]
    private var updated: Date?
    private var pending: Task<[String: Int], Never>?

    func read(refresh: Bool = false) async -> [String: Int] {
        if let pending { return await pending.value }
        if !refresh, let updated, Date().timeIntervalSince(updated) < 300 { return cached }
        let job = Task.detached(priority: .utility) { Self.query() }
        pending = job
        let values = await job.value
        cached = values
        updated = Date()
        pending = nil
        return values
    }

    private nonisolated static func query() -> [String: Int] {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPBluetoothDataType", "-json", "-timeout", "5"]
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return [:]
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return [:] }
        return BluetoothBatterySnapshot.percentages(from: data)
    }
}
