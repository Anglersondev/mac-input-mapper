import Combine
import Foundation

/// Guarda a configuração em ~/Library/Application Support/MouseFixPro/config.json e mantém
/// índices prontos para o caminho quente (cada clique consulta só dicionários).
///
/// O app de ajustes e o Helper usam o mesmo arquivo: quem salva avisa o outro, que relê.
/// Regras para os dois nunca ficarem com configurações diferentes:
/// - toda gravação é atômica e é seguida do aviso `configChanged`;
/// - ao receber o aviso, quem tem mudança pendente grava primeiro e depois relê o arquivo,
///   então os dois terminam sempre com o conteúdo do disco;
/// - um arquivo inválido é copiado e trocado pelo padrão logo na abertura, avisando o outro.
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
    private let notifies: Bool
    private var reloading = false
    private var pendingSave: DispatchWorkItem?
    /// O arquivo lido tinha algo que não sobrevive a uma regravação; ele é copiado antes.
    private var backupBeforeSave = false
    private var observer: NSObjectProtocol?

    /// - Parameters:
    ///   - saveDelay: 0 grava na hora; acima disso agrupa as mudanças desse intervalo.
    ///   - notifies: avisa e escuta o outro processo. Desligado só nos testes.
    public init(url: URL = ConfigStore.fileURL, saveDelay: TimeInterval = 0, notifies: Bool = true) {
        self.url = url
        self.saveDelay = saveDelay
        self.notifies = notifies
        var recover = false
        switch ConfigFile.load(from: url) {
        case .missing:
            config = Config()
        case .loaded(let loaded, exact: let exact):
            config = loaded
            backupBeforeSave = !exact
        case .invalid:
            config = Config()
            recover = true
        }
        index = ActionIndex(config)
        if notifies {
            observer = IPC.observe(.configChanged) { [weak self] _ in self?.reload() }
        }
        if recover { recoverInvalidFile() }
    }

    deinit {
        if let observer { DistributedNotificationCenter.default().removeObserver(observer) }
    }

    /// O caminho das versões anteriores mantém os perfis e os ajustes acessíveis após a troca de nome.
    public static let fileURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("MouseFixPro/config.json")

    // MARK: Disco

    public func reload() {
        // Mudança local ainda não gravada vai primeiro; depois vale o que estiver no disco.
        flush()
        guard case .loaded(let fresh, exact: _) = ConfigFile.load(from: url), fresh != config else { return }
        reloading = true
        config = fresh
        reloading = false
    }

    /// Grava agora o que estiver pendente (ao sair, antes de reabrir o app...).
    public func flush() {
        if pendingSave != nil { saveNow() }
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

    private func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        if backupBeforeSave {
            backupBeforeSave = false
            ConfigFile.backup(url)
        }
        do {
            try ConfigFile.write(config, to: url)
            if saveFailed { saveFailed = false }
            if notifies { IPC.post(.configChanged) }
        } catch {
            saveFailed = true
            NSLog("Mouse Mapper Mac could not save settings: %@", error.localizedDescription)
        }
    }

    private func recoverInvalidFile() {
        let copy = ConfigFile.backup(url)
        NSLog("Mouse Mapper Mac: the settings file was invalid and was reset. Backup: %@", copy?.lastPathComponent ?? "none")
        saveNow()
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

    public func removeTrigger(_ trigger: Trigger) {
        var c = config
        c.triggers.removeAll { $0 == trigger }
        c.mappings.removeAll { $0.trigger == trigger }
        for i in c.profiles.indices { c.profiles[i].mappings.removeAll { $0.trigger == trigger } }
        config = c
    }
}
