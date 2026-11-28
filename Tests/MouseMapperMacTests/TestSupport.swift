import CoreGraphics
import Foundation
import XCTest
@testable import MouseMapperMacHelper
@testable import MouseMapperMacShared

/// Relógio falso: os trabalhos agendados só rodam quando o teste avança o tempo.
final class FakeScheduler: Scheduler {
    final class Work: ScheduledWork {
        let fireAt: TimeInterval
        let block: () -> Void
        private(set) var done = false

        init(fireAt: TimeInterval, block: @escaping () -> Void) {
            self.fireAt = fireAt
            self.block = block
        }

        func cancel() { done = true }

        func run() {
            guard !done else { return }
            done = true
            block()
        }
    }

    private(set) var now: TimeInterval = 0
    private var items: [Work] = []

    func schedule(after delay: TimeInterval, _ work: @escaping () -> Void) -> ScheduledWork {
        let item = Work(fireAt: now + max(0, delay), block: work)
        items.append(item)
        return item
    }

    /// Avança o relógio, rodando em ordem tudo o que vencer no caminho.
    func advance(by delta: TimeInterval) {
        let target = now + delta
        while let next = items.filter({ !$0.done && $0.fireAt <= target }).min(by: { $0.fireAt < $1.fireAt }) {
            now = next.fireAt
            next.run()
        }
        now = target
        items.removeAll { $0.done }
    }

    var pendingCount: Int { items.filter { !$0.done }.count }
}

/// Pasta temporária própria de cada teste, apagada no final.
final class TemporaryDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("MouseMapperMacTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    func file(_ name: String) -> URL { url.appendingPathComponent(name) }

    deinit { try? FileManager.default.removeItem(at: url) }
}

extension Config {
    /// Config com mapeamentos montados no próprio teste.
    static func with(_ mappings: [Mapping], profiles: [AppProfile] = []) -> Config {
        var c = Config()
        c.mappings = mappings
        c.profiles = profiles
        return c.sanitized()
    }
}

extension Mapping {
    static func map(_ trigger: Trigger, _ kind: ClickKind, _ action: Action) -> Mapping {
        Mapping(trigger: trigger, kind: kind, action: action)
    }
}

extension AppProfile {
    static func app(_ bundleID: String, _ mappings: [Mapping]) -> AppProfile {
        var p = AppProfile(bundleID: bundleID, name: bundleID, path: "/Applications/\(bundleID).app")
        p.mappings = mappings
        return p
    }
}
