import Foundation

/// English is the default. A saved Brazilian Portuguese preference applies to
/// the settings app and the helper when they launch.
public enum Lang {
    public static let isPortuguese: Bool = {
        let current = ConfigStore.fileURL
        let source = FileManager.default.fileExists(atPath: current.path)
            ? current : ConfigStore.previousFileURL
        guard let data = try? Data(contentsOf: source),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return false }
        return json["language"] as? String == "pt"
    }()
}

/// Texto traduzido: `L("Botões", "Buttons")`.
@inline(__always)
public func L(_ pt: String, _ en: String) -> String {
    Lang.isPortuguese ? pt : en
}
