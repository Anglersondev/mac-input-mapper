import Foundation

/// Leitura e gravação do config.json, sem estado. Os dois processos passam por aqui.
///
/// - A gravação é atômica (arquivo temporário + rename): quem lê nunca vê um arquivo pela metade.
/// - A leitura é tolerante (ver `Config.init(from:)`) e sempre devolve uma configuração saneada.
/// - Um arquivo que não dá para ler nunca é sobrescrito sem antes ganhar uma cópia de segurança.
public enum ConfigFile {
    public enum LoadResult: Equatable {
        /// Ainda não existe arquivo: vale o padrão, e nada é gravado até a primeira mudança.
        case missing
        /// Lido. `exact` é false quando algo foi descartado ou corrigido, ou quando o arquivo
        /// tem chaves de outra versão: nesses casos a próxima gravação faz uma cópia antes.
        case loaded(Config, exact: Bool)
        /// O arquivo existe, mas não é uma configuração válida (JSON quebrado ou ilegível).
        case invalid
    }

    public static func encode(_ config: Config) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(config)
    }

    /// Decodifica e saneia. Só falha se o conteúdo não for um objeto JSON.
    public static func decode(_ data: Data) throws -> Config {
        try JSONDecoder().decode(Config.self, from: data).sanitized()
    }

    public static func load(from url: URL) -> LoadResult {
        guard FileManager.default.fileExists(atPath: url.path) else { return .missing }
        guard let data = try? Data(contentsOf: url), let config = try? decode(data) else { return .invalid }
        let exact = (try? encode(config)) == data
        return .loaded(config, exact: exact)
    }

    public static func write(_ config: Config, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encode(config).write(to: url, options: .atomic)
    }

    /// Nome da cópia de segurança: config.backup-AAAAMMDD-HHMMSS.json, na mesma pasta.
    public static func backupURL(for url: URL, date: Date = Date()) -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name = url.deletingPathExtension().lastPathComponent + ".backup-" + formatter.string(from: date) + ".json"
        return url.deletingLastPathComponent().appendingPathComponent(name)
    }

    /// Copia o arquivo atual antes de ele ser sobrescrito. Devolve onde a cópia ficou.
    @discardableResult
    public static func backup(_ url: URL, date: Date = Date()) -> URL? {
        let target = backupURL(for: url, date: date)
        let fm = FileManager.default
        guard fm.fileExists(atPath: url.path) else { return nil }
        if fm.fileExists(atPath: target.path) { return target } // o outro processo já copiou neste segundo
        do {
            try fm.copyItem(at: url, to: target)
            return target
        } catch {
            NSLog("Mouse Mapper Mac could not back up settings: %@", error.localizedDescription)
            return nil
        }
    }
}
