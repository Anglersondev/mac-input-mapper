import Foundation

public struct Mapping: Codable, Hashable {
    public var trigger: Trigger
    public var kind: ClickKind
    public var action: Action

    public init(trigger: Trigger, kind: ClickKind, action: Action) {
        self.trigger = trigger
        self.kind = kind
        self.action = action
    }
}

public struct AppProfile: Codable, Hashable, Identifiable {
    public var bundleID: String
    public var name: String
    public var path: String
    public var mappings: [Mapping] = []
    public var id: String { bundleID }

    public init(bundleID: String, name: String, path: String) {
        self.bundleID = bundleID
        self.name = name
        self.path = path
    }

    private enum CodingKeys: String, CodingKey {
        case bundleID, name, path, mappings
    }

    // Tolerante como o resto da configuração: um atalho inválido não derruba o perfil inteiro.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        bundleID = try c.decode(String.self, forKey: .bundleID)
        name = (try? c.decodeIfPresent(String.self, forKey: .name)) ?? bundleID
        path = (try? c.decodeIfPresent(String.self, forKey: .path)) ?? ""
        mappings = c.lossyArray(Mapping.self, forKey: .mappings) ?? []
    }
}

public struct ScrollSettings: Codable, Hashable {
    public static let speedRange: ClosedRange<Double> = 0.5 ... 3

    public var smooth = true
    public var reverse = false
    public var speed = 1.0
    /// Tecla + rodinha aproxima a página nos navegadores.
    public var pageZoom = false
    public var pageZoomModifier = PageZoomModifier.control
    /// Ligado, rodinha para cima diminui e para baixo aumenta.
    public var pageZoomReverse = false
    /// A página volta ao tamanho normal ao recarregar, fechar ou trocar de aba.
    public var pageZoomReset = true

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        smooth = (try? c.decodeIfPresent(Bool.self, forKey: .smooth)) ?? smooth
        reverse = (try? c.decodeIfPresent(Bool.self, forKey: .reverse)) ?? reverse
        speed = clamp((try? c.decodeIfPresent(Double.self, forKey: .speed)) ?? speed, Self.speedRange, fallback: 1)
        pageZoom = (try? c.decodeIfPresent(Bool.self, forKey: .pageZoom)) ?? pageZoom
        pageZoomModifier = (try? c.decodeIfPresent(PageZoomModifier.self, forKey: .pageZoomModifier)) ?? pageZoomModifier
        pageZoomReverse = (try? c.decodeIfPresent(Bool.self, forKey: .pageZoomReverse)) ?? pageZoomReverse
        pageZoomReset = (try? c.decodeIfPresent(Bool.self, forKey: .pageZoomReset)) ?? pageZoomReset
    }
}

/// Tecla segurada junto com a rodinha para o zoom de página.
public enum PageZoomModifier: String, Codable, CaseIterable, Hashable {
    case control, option, command

    /// Máscara de `CGEventFlags`.
    public var flags: UInt64 {
        switch self {
        case .control: return 0x40000
        case .option: return 0x80000
        case .command: return 0x100000
        }
    }

    public var symbol: String {
        switch self {
        case .control: return "⌃"
        case .option: return "⌥"
        case .command: return "⌘"
        }
    }
}

public struct PointerSettings: Codable, Hashable {
    public static let referenceDPIRange = 50 ... 50_000
    /// Desligado, o Mac Input Mapper não mexe no ponteiro e vale o que está nos Ajustes do Sistema.
    public var custom = false
    public var acceleration = true
    /// 0...1, com 0.5 no meio. Com aceleração vira a "velocidade de rastreamento" do macOS;
    /// sem aceleração vira um multiplicador fixo de 0.25× a 4×.
    public var speed = 0.5
    /// DPI selected on the mouse, supplied by the user to label software sensitivity.
    public var referenceDPI: Int?

    public static func multiplier(forSpeed speed: Double) -> Double {
        let position = speed.isFinite ? min(1, max(0, speed)) : 0.5
        return pow(4, position * 2 - 1)
    }

    public var equivalentDPI: Int? {
        guard !acceleration, let referenceDPI, Self.referenceDPIRange.contains(referenceDPI) else { return nil }
        return Int((Double(referenceDPI) * Self.multiplier(forSpeed: speed)).rounded())
    }

    public mutating func setEquivalentDPI(_ dpi: Int) -> Bool {
        guard !acceleration, let referenceDPI, Self.referenceDPIRange.contains(referenceDPI) else { return false }
        let multiplier = Double(dpi) / Double(referenceDPI)
        guard (0.25 ... 4).contains(multiplier) else { return false }
        speed = (log(multiplier) / log(4) + 1) / 2
        return true
    }

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        custom = (try? c.decodeIfPresent(Bool.self, forKey: .custom)) ?? custom
        acceleration = (try? c.decodeIfPresent(Bool.self, forKey: .acceleration)) ?? acceleration
        speed = clamp((try? c.decodeIfPresent(Double.self, forKey: .speed)) ?? speed, 0 ... 1, fallback: 0.5)
        if let dpi = try? c.decodeIfPresent(Int.self, forKey: .referenceDPI), Self.referenceDPIRange.contains(dpi) {
            referenceDPI = dpi
        }
    }
}

public struct Config: Codable, Equatable {
    public static let defaultLanguage = "en"
    public static let languages = [defaultLanguage, "pt"]

    public var enabled = true
    public var showMenuBarIcon = true
    public var showDockIcon = false
    /// "auto" segue o idioma do Mac; "pt" ou "en" fixam o idioma.
    public var language = Self.defaultLanguage
    /// Botões que aparecem na tela de configuração, na ordem em que foram adicionados.
    public var triggers: [Trigger] = [.button(2), .button(3), .button(4)]
    public var mappings: [Mapping] = []
    public var profiles: [AppProfile] = []
    public var specialKeyLabels: [SpecialKeyLabel] = []
    public var scroll = ScrollSettings()
    public var pointer = PointerSettings()

    public init() {}

    // Decodificação tolerante: chaves novas em versões futuras não quebram a config antiga,
    // um campo com tipo errado volta ao padrão e um item inválido de uma lista é descartado
    // sem levar os outros junto (antes, uma única ação desconhecida zerava tudo).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? enabled
        showMenuBarIcon = (try? c.decodeIfPresent(Bool.self, forKey: .showMenuBarIcon)) ?? showMenuBarIcon
        showDockIcon = (try? c.decodeIfPresent(Bool.self, forKey: .showDockIcon)) ?? showDockIcon
        language = (try? c.decodeIfPresent(String.self, forKey: .language)) ?? language
        triggers = c.lossyArray(Trigger.self, forKey: .triggers) ?? triggers
        mappings = c.lossyArray(Mapping.self, forKey: .mappings) ?? mappings
        profiles = c.lossyArray(AppProfile.self, forKey: .profiles) ?? profiles
        specialKeyLabels = c.lossyArray(SpecialKeyLabel.self, forKey: .specialKeyLabels) ?? []
        scroll = (try? c.decodeIfPresent(ScrollSettings.self, forKey: .scroll)) ?? scroll
        pointer = (try? c.decodeIfPresent(PointerSettings.self, forKey: .pointer)) ?? pointer
    }

    /// Versão consistente da configuração, aplicada a tudo que vem do disco:
    /// - descarta gatilhos e ações que o Helper não consegue executar;
    /// - remove atalhos repetidos para o mesmo uso (vale o último, como no índice);
    /// - remove perfis repetidos do mesmo app (vale o primeiro, como no índice);
    /// - garante que todo botão com ação apareça na tela, para poder ser visto e removido.
    public func sanitized() -> Config {
        var c = self
        if !Self.languages.contains(c.language) { c.language = Self.defaultLanguage }
        c.scroll.speed = clamp(c.scroll.speed, ScrollSettings.speedRange, fallback: 1)
        c.pointer.speed = clamp(c.pointer.speed, 0 ... 1, fallback: 0.5)
        if let dpi = c.pointer.referenceDPI, !PointerSettings.referenceDPIRange.contains(dpi) {
            c.pointer.referenceDPI = nil
        }
        c.mappings = Self.clean(c.mappings)

        var seenProfiles = Set<String>()
        c.profiles = c.profiles.compactMap { (profile: AppProfile) -> AppProfile? in
            var p = profile
            p.bundleID = p.bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !p.bundleID.isEmpty, seenProfiles.insert(p.bundleID).inserted else { return nil }
            if p.name.isEmpty { p.name = p.bundleID }
            p.mappings = Self.clean(p.mappings)
            return p
        }

        var triggers: [Trigger] = []
        var seenTriggers = Set<Trigger>()
        let mapped = c.mappings.map(\.trigger) + c.profiles.flatMap { $0.mappings.map(\.trigger) }
        for trigger in (c.triggers + mapped).map(\.canonical) where trigger.isValid && seenTriggers.insert(trigger).inserted {
            triggers.append(trigger)
        }
        c.triggers = triggers
        var seenLabels = Set<Trigger>()
        c.specialKeyLabels = c.specialKeyLabels.map { SpecialKeyLabel(trigger: $0.trigger.canonical, key: $0.key) }.filter {
            $0.trigger.isKeyboard && seenTriggers.contains($0.trigger) && seenLabels.insert($0.trigger).inserted
        }
        return c
    }

    private struct MappingKey: Hashable {
        let trigger: Trigger
        let kind: ClickKind
    }

    private static func clean(_ mappings: [Mapping]) -> [Mapping] {
        var seen = Set<MappingKey>()
        var kept: [Mapping] = []
        for mapping in mappings.reversed() where mapping.trigger.isValid {
            let trigger = mapping.trigger.canonical
            guard !trigger.isKeyboard || ClickKind.basic.contains(mapping.kind),
                  let action = mapping.action.sanitized(),
                  seen.insert(MappingKey(trigger: trigger, kind: mapping.kind)).inserted else { continue }
            kept.append(Mapping(trigger: trigger, kind: mapping.kind, action: action))
        }
        return Array(kept.reversed())
    }
}

/// Valor dentro do intervalo; NaN e infinito viram o padrão.
func clamp(_ value: Double, _ range: ClosedRange<Double>, fallback: Double) -> Double {
    guard value.isFinite else { return fallback }
    return min(range.upperBound, max(range.lowerBound, value))
}

// MARK: Decodificação tolerante de listas

private struct LossyElement<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}

extension KeyedDecodingContainer {
    /// Lista em que itens inválidos são pulados. nil se a chave não existir ou não for uma lista.
    func lossyArray<Value: Decodable>(_ type: Value.Type, forKey key: Key) -> [Value]? {
        guard let items = try? decodeIfPresent([LossyElement<Value>].self, forKey: key) else { return nil }
        return items.compactMap(\.value)
    }
}

// MARK: Índice do caminho quente

public typealias ActionTable = [Trigger: [ClickKind: Action]]

/// Índices prontos para o caminho quente: cada clique consulta só dicionários.
public struct ActionIndex {
    public private(set) var global: ActionTable = [:]
    public private(set) var perApp: [String: ActionTable] = [:]
    /// Há alguma ação em botão de mouse (geral ou em algum perfil)? Sem isso o tap de botões fica desligado.
    public private(set) var hasButtonMappings = false

    public private(set) var hasKeyboardMappings = false

    public init(_ config: Config = Config()) {
        global = Self.table(config.mappings)
        for profile in config.profiles where perApp[profile.bundleID] == nil {
            perApp[profile.bundleID] = Self.table(profile.mappings)
        }
        hasButtonMappings = global.keys.contains { !$0.isHID && !$0.isKeyboard }
            || perApp.values.contains { $0.keys.contains { !$0.isHID && !$0.isKeyboard } }
        hasKeyboardMappings = global.keys.contains(where: \.isKeyboard)
            || perApp.values.contains { $0.keys.contains(where: \.isKeyboard) }
    }

    private static func table(_ mappings: [Mapping]) -> ActionTable {
        var t: ActionTable = [:]
        for m in mappings { t[m.trigger, default: [:]][m.kind] = m.action }
        return t
    }

    public func hidTriggers(for app: String?) -> Set<Trigger> {
        var triggers = Set(global.keys.filter(\.isHID))
        if let app, let overrides = perApp[app] {
            triggers.formUnion(overrides.keys.filter(\.isHID))
        }
        return triggers
    }

    /// Ações efetivas de um gatilho no app da frente: o perfil do app sobrescreve o geral.
    public func actions(for trigger: Trigger, app: String?) -> [ClickKind: Action] {
        var result = global[trigger] ?? [:]
        if let app, let overrides = perApp[app]?[trigger] {
            result.merge(overrides) { _, new in new }
        }
        return result
    }

    public func action(_ trigger: Trigger, _ kind: ClickKind, profile: String? = nil) -> Action? {
        if let profile { return perApp[profile]?[trigger]?[kind] }
        return global[trigger]?[kind]
    }
}
