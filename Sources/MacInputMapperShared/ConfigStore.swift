import Combine
import Foundation

/// Main-thread store with atomic, locked cross-process commits.
public final class ConfigStore: ObservableObject {
    @Published public var config: Config {
        didSet { configDidChange() }
    }

    /// A última gravação falhou (disco cheio, sem permissão...). A interface mostra um aviso.
    @Published public private(set) var saveFailed = false

    /// Chamado depois de qualquer mudança, inclusive vinda do outro processo.
    public var onChange: (() -> Void)?

    public private(set) var index = ActionIndex()
    public var global: ActionTable { index.global }
    public var perApp: [String: ActionTable] { index.perApp }
    public var hasButtonMappings: Bool { index.hasButtonMappings }

    public let url: URL
    /// Intervalo mínimo entre gravações. O app de ajustes usa um valor pequeno para que arrastar
    /// um controle deslizante não grave o arquivo e acorde o Helper dezenas de vezes por segundo.
    private let saveDelay: TimeInterval
    public var onSaved: (() -> Void)?
    private var committed = Config()
    private var reloading = false
    private var pendingSave: DispatchWorkItem?
    private let backup: (URL) -> URL?

    public init(url: URL = ConfigStore.fileURL, saveDelay: TimeInterval = 0,
                backup: @escaping (URL) -> URL? = { ConfigFile.backup($0) }) {
        self.url = url
        self.saveDelay = saveDelay
        self.backup = backup
        let loaded = ConfigFile.load(from: url)
        switch loaded {
        case .missing:
            if url == Self.fileURL, case .loaded(var previous, exact: _) = ConfigFile.load(from: Self.previousFileURL) {
                // Import mouse settings without activating another remapper.
                previous.enabled = false
                config = previous
            } else if url == Self.fileURL {
                var fresh = Config()
                fresh.enabled = false
                fresh.scroll.smooth = false
                config = fresh
            } else {
                config = Config()
            }
        case .loaded(let value, exact: _):
            config = value
        case .invalid:
            var safe = Config()
            safe.enabled = false
            safe.scroll.smooth = false
            config = safe
        }
        committed = config
        index = ActionIndex(config)
        if loaded == .invalid { saveNow(recover: true) }
    }

    private static let supportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    public static let fileURL = supportURL.appendingPathComponent("Pulso/config.json")
    static let previousFileURL = supportURL.appendingPathComponent("MouseFixPro/config.json")

    // MARK: Disco

    public func reload() {
        // Mudança local ainda não gravada vai primeiro; depois vale o que estiver no disco.
        guard config == committed else {
            flush()
            return
        }
        guard case .loaded(let fresh, exact: _) = ConfigFile.load(from: url) else { return }
        accept(fresh)
    }

    /// Grava agora o que estiver pendente (ao sair, antes de reabrir o app...).
    public func flush() {
        if config != committed || pendingSave != nil { saveNow() }
    }

    private func configDidChange() {
        index = ActionIndex(config)
        if !reloading { scheduleSave() }
        onChange?()
    }

    private func scheduleSave() {
        guard saveDelay > 0 else {
            saveNow()
            return
        }
        // Já há uma gravação marcada: ela vai levar o valor mais recente.
        guard pendingSave == nil else { return }
        let item = DispatchWorkItem { [weak self] in self?.saveNow() }
        pendingSave = item
        DispatchQueue.main.asyncAfter(deadline: .now() + saveDelay, execute: item)
    }

    private func accept(_ updated: Config) {
        committed = updated
        guard config != updated else { return }
        reloading = true
        config = updated
        reloading = false
    }

    private func saveNow(recover: Bool = false) {
        pendingSave?.cancel()
        pendingSave = nil
        do {
            let (result, didWrite) = try ConfigFile.withLock(for: url) { () -> (Config, Bool) in
                let loaded = ConfigFile.load(from: url)
                let current: Config
                switch loaded {
                case .loaded(let disk, exact: let exact):
                    if recover { return (disk, false) }
                    current = disk
                    if !exact, backup(url) == nil { throw POSIXError(.EIO) }
                case .invalid:
                    guard backup(url) != nil else { throw POSIXError(.EIO) }
                    current = committed
                case .missing:
                    if recover { return (committed, false) }
                    current = committed
                }
                let merged = ConfigMerge.apply(base: committed, local: config, disk: current)
                try ConfigFile.write(merged, to: url)
                return (merged, true)
            }
            accept(result)
            if saveFailed { saveFailed = false }
            if didWrite { onSaved?() }
        } catch {
            saveFailed = true
            NSLog("Mac Input Mapper could not save settings: %@", error.localizedDescription)
        }
    }

    // MARK: Consultas

    public func hidTriggers(for app: String?) -> Set<Trigger> {
        index.hidTriggers(for: app)
    }

    /// Ações efetivas de um gatilho no app da frente: o perfil do app sobrescreve o geral.
    public func actions(for trigger: Trigger, app: String?) -> [ClickKind: Action] {
        index.actions(for: trigger, app: app)
    }

    // MARK: Edição (usado pela interface)

    public func action(_ trigger: Trigger, _ kind: ClickKind, profile: String? = nil) -> Action? {
        index.action(trigger, kind, profile: profile)
    }

    public func setAction(_ action: Action?, _ trigger: Trigger, _ kind: ClickKind, profile: String? = nil) {
        func apply(_ list: inout [Mapping]) {
            list.removeAll { $0.trigger == trigger && $0.kind == kind }
            if let action { list.append(Mapping(trigger: trigger, kind: kind, action: action)) }
        }
        if let profile, let i = config.profiles.firstIndex(where: { $0.bundleID == profile }) {
            apply(&config.profiles[i].mappings)
        } else if profile == nil {
            apply(&config.mappings)
        }
    }

    public func addTrigger(_ trigger: Trigger) {
        if !config.triggers.contains(trigger) { config.triggers.append(trigger) }
    }

    public func label(_ key: SpecialKey, for trigger: Trigger) {
        var updated = config
        updated.specialKeyLabels.removeAll { $0.trigger == trigger }
        updated.specialKeyLabels.append(.init(trigger: trigger, key: key))
        config = updated
    }

    public func specialKey(for trigger: Trigger) -> SpecialKey? {
        config.specialKeyLabels.first { $0.trigger == trigger }?.key
    }

    public func removeTrigger(_ trigger: Trigger) {
        var c = config
        c.triggers.removeAll { $0 == trigger }
        c.specialKeyLabels.removeAll { $0.trigger == trigger }
        c.mappings.removeAll { $0.trigger == trigger }
        for i in c.profiles.indices { c.profiles[i].mappings.removeAll { $0.trigger == trigger } }
        config = c
    }
}
