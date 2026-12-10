import Foundation

/// Apply only local changes to the newest committed file. Conflicts on the
/// same field retain the local edit; unrelated fields and rules are preserved.
enum ConfigMerge {
    static func apply(base: Config, local: Config, disk: Config) -> Config {
        func value<T: Equatable>(_ original: T, _ changed: T, _ current: T) -> T {
            original == changed ? current : changed
        }

        var result = disk
        result.enabled = value(base.enabled, local.enabled, disk.enabled)
        result.showDockIcon = value(base.showDockIcon, local.showDockIcon, disk.showDockIcon)
        result.showMenuBarIcon = value(base.showMenuBarIcon, local.showMenuBarIcon, disk.showMenuBarIcon)
        result.language = value(base.language, local.language, disk.language)
        result.scroll.speed = value(base.scroll.speed, local.scroll.speed, disk.scroll.speed)
        result.scroll.smooth = value(base.scroll.smooth, local.scroll.smooth, disk.scroll.smooth)
        result.scroll.reverse = value(base.scroll.reverse, local.scroll.reverse, disk.scroll.reverse)
        // Every ScrollSettings field must be listed: a missing one is silently reverted on save.
        result.scroll.pageZoom = value(base.scroll.pageZoom, local.scroll.pageZoom, disk.scroll.pageZoom)
        result.scroll.pageZoomModifier = value(base.scroll.pageZoomModifier, local.scroll.pageZoomModifier, disk.scroll.pageZoomModifier)
        result.scroll.pageZoomReverse = value(base.scroll.pageZoomReverse, local.scroll.pageZoomReverse, disk.scroll.pageZoomReverse)
        result.scroll.pageZoomReset = value(base.scroll.pageZoomReset, local.scroll.pageZoomReset, disk.scroll.pageZoomReset)
        result.pointer.custom = value(base.pointer.custom, local.pointer.custom, disk.pointer.custom)
        result.pointer.acceleration = value(base.pointer.acceleration, local.pointer.acceleration, disk.pointer.acceleration)
        result.pointer.speed = value(base.pointer.speed, local.pointer.speed, disk.pointer.speed)
        result.pointer.referenceDPI = value(base.pointer.referenceDPI, local.pointer.referenceDPI, disk.pointer.referenceDPI)
        result.triggers = reconcile(base.triggers, local.triggers, disk.triggers, key: { $0 }) { _, modified, _ in modified }
        result.specialKeyLabels = reconcile(base.specialKeyLabels, local.specialKeyLabels, disk.specialKeyLabels, key: \.trigger) { _, modified, _ in modified }
        result.mappings = mappings(base.mappings, local.mappings, disk.mappings)
        result.profiles = reconcile(base.profiles, local.profiles, disk.profiles, key: \.bundleID) { old, edit, latest in
            guard let latest else { return edit }
            let old = old ?? AppProfile(bundleID: edit.bundleID, name: "", path: "")
            var result = latest
            result.name = value(old.name, edit.name, latest.name)
            result.path = value(old.path, edit.path, latest.path)
            result.mappings = mappings(old.mappings, edit.mappings, latest.mappings)
            return result
        }
        // Removing a trigger explicitly also removes per-app mappings added by another writer.
        let removed = Set(base.triggers).subtracting(local.triggers)
        result.mappings.removeAll { removed.contains($0.trigger) }
        for index in result.profiles.indices {
            result.profiles[index].mappings.removeAll { removed.contains($0.trigger) }
        }
        return result.sanitized()
    }

    private struct MappingID: Hashable {
        let trigger: Trigger
        let kind: ClickKind
    }

    private static func mappings(_ base: [Mapping], _ local: [Mapping], _ disk: [Mapping]) -> [Mapping] {
        reconcile(base, local, disk, key: { MappingID(trigger: $0.trigger, kind: $0.kind) }) { _, modified, _ in modified }
    }

    private static func reconcile<T: Equatable, ID: Hashable>(
        _ base: [T], _ local: [T], _ disk: [T], key: (T) -> ID,
        merge: (T?, T, T?) -> T
    ) -> [T] {
        let before = Dictionary(base.map { (key($0), $0) }, uniquingKeysWith: { _, last in last })
        let after = Dictionary(local.map { (key($0), $0) }, uniquingKeysWith: { _, last in last })
        let current = Dictionary(disk.map { (key($0), $0) }, uniquingKeysWith: { _, last in last })
        var seen = Set<ID>()
        return (disk.map(key) + local.map(key)).compactMap { id in
            guard seen.insert(id).inserted else { return nil }
            if before[id] == after[id] { return current[id] }
            return after[id].map { merge(before[id], $0, current[id]) }
        }
    }
}
