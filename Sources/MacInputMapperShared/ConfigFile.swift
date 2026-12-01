import Darwin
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
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return .missing
        } catch {
            return .invalid
        }
        guard let config = try? decode(data) else { return .invalid }
        let exact = (try? encode(config)) == data
        return .loaded(config, exact: exact)
    }

    public static func write(_ config: Config, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try encode(config)
        var template = Array(url.deletingLastPathComponent().appendingPathComponent(".mim-config.XXXXXX").path.utf8CString)
        let descriptor = mkstemp(&template)
        guard descriptor >= 0 else { throw POSIXError(.EIO) }
        let temporaryPath = String(cString: template)
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { unlink(temporaryPath) }
        try handle.write(contentsOf: data)
        try handle.synchronize()
        try handle.close()
        guard rename(temporaryPath, url.path) == 0 else { throw POSIXError(.EIO) }
    }

    static func withLock<T>(for url: URL, _ operation: () throws -> T) throws -> T {
        let parent = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        let lockPath = parent.appendingPathComponent(url.lastPathComponent + ".lock").path
        let descriptor = open(lockPath, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, S_IRUSR | S_IWUSR)
        guard descriptor >= 0 else { throw POSIXError(.EACCES) }
        defer { close(descriptor) }
        while flock(descriptor, LOCK_EX) != 0 {
            if errno != EINTR { throw POSIXError(.EIO) }
        }
        defer { flock(descriptor, LOCK_UN) }
        return try operation()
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
        let base = backupURL(for: url, date: date)
        let fm = FileManager.default
        let target = fm.fileExists(atPath: base.path)
            ? base.deletingPathExtension().appendingPathExtension(UUID().uuidString + ".json") : base
        do {
            try fm.copyItem(at: url, to: target)
            guard chmod(target.path, S_IRUSR | S_IWUSR) == 0 else { return nil }
            return target
        } catch {
            NSLog("Mac Input Mapper could not back up settings: %@", error.localizedDescription)
            return nil
        }
    }
}
