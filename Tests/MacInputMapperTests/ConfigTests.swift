import CoreGraphics
import Foundation
import XCTest
@testable import MacInputMapperShared

final class ConfigDecodingTests: XCTestCase {
    private func decode(_ json: String) throws -> Config {
        try ConfigFile.decode(Data(json.utf8))
    }

    func testDefaultsRoundTrip() throws {
        let data = try ConfigFile.encode(Config())
        XCTAssertEqual(try ConfigFile.decode(data), Config())
    }

    func testEverythingRoundTrips() throws {
        var c = Config()
        c.enabled = false
        c.language = "en"
        c.showDockIcon = true
        c.scroll.speed = 2.25
        c.scroll.reverse = true
        c.pointer = PointerSettings()
        c.pointer.custom = true
        c.pointer.acceleration = false
        c.pointer.speed = 0.8
        let back = Trigger.hid(page: Trigger.consumerPage, usage: 0x224)
        c.triggers = [.button(2), .button(3), back]
        c.mappings = [
            .map(.button(3), .click, .back),
            .map(.button(2), .hold, .shortcut(KeyCombo(keyCode: 13, modifiers: CGEventFlags.maskCommand.rawValue, display: "⌘W"))),
            .map(back, .doubleClick, .openApp(path: "/System/Applications/Calculator.app")),
        ]
        c.profiles = [.app("com.apple.Safari", [.map(.button(3), .click, .closeTab)])]
        let data = try ConfigFile.encode(c)
        XCTAssertEqual(try ConfigFile.decode(data), c.sanitized())
        XCTAssertEqual(c.sanitized(), c, "uma configuração válida não muda ao ser saneada")
    }

    /// Formato gravado pela versão 1.2. Quem atualiza não pode perder os ajustes.
    func testReadsVersion12File() throws {
        let json = """
        {
          "enabled" : true,
          "language" : "pt",
          "mappings" : [
            { "action" : { "back" : {} }, "kind" : "click", "trigger" : { "button" : { "_0" : 3 } } },
            { "action" : { "shortcut" : { "_0" : { "display" : "⌘W", "keyCode" : 13, "modifiers" : 1048576 } } },
              "kind" : "hold", "trigger" : { "hid" : { "page" : 12, "usage" : 548 } } },
            { "action" : { "openApp" : { "path" : "/Applications/Safari.app" } }, "kind" : "doubleClick",
              "trigger" : { "button" : { "_0" : 2 } } },
            { "action" : { "none" : {} }, "kind" : "click", "trigger" : { "button" : { "_0" : 4 } } }
          ],
          "pointer" : { "acceleration" : false, "custom" : true, "speed" : 0.75 },
          "profiles" : [
            { "bundleID" : "com.apple.Safari", "mappings" : [
                { "action" : { "missionControl" : {} }, "kind" : "click", "trigger" : { "button" : { "_0" : 3 } } } ],
              "name" : "Safari", "path" : "/Applications/Safari.app" }
          ],
          "scroll" : { "reverse" : true, "smooth" : false, "speed" : 1.5 },
          "showDockIcon" : false,
          "showMenuBarIcon" : true,
          "triggers" : [ { "button" : { "_0" : 2 } }, { "button" : { "_0" : 3 } }, { "button" : { "_0" : 4 } },
                         { "hid" : { "page" : 12, "usage" : 548 } } ]
        }
        """
        let c = try decode(json)
        XCTAssertEqual(c.language, "pt")
        XCTAssertEqual(c.mappings.count, 4)
        XCTAssertEqual(c.mappings[0], .map(.button(3), .click, .back))
        XCTAssertEqual(c.mappings[1].action, .shortcut(KeyCombo(keyCode: 13, modifiers: 1_048_576, display: "⌘W")))
        XCTAssertEqual(c.mappings[1].trigger, .hid(page: 12, usage: 548))
        XCTAssertEqual(c.mappings[2].action, .openApp(path: "/Applications/Safari.app"))
        XCTAssertEqual(c.mappings[3].action, Action.none)
        XCTAssertEqual(c.profiles.first?.mappings, [.map(.button(3), .click, .missionControl)])
        XCTAssertEqual(c.scroll.speed, 1.5)
        XCTAssertFalse(c.scroll.smooth)
        XCTAssertTrue(c.pointer.custom)
        XCTAssertEqual(c.pointer.speed, 0.75)
        XCTAssertEqual(c.triggers.count, 4)
    }

    /// Antes, uma única ação desconhecida (de uma versão mais nova, por exemplo) zerava tudo.
    func testUnknownActionDropsOnlyThatMapping() throws {
        let c = try decode("""
        { "enabled": false, "mappings": [
            { "action": { "teleport": {} }, "kind": "click", "trigger": { "button": { "_0": 3 } } },
            { "action": { "back": {} }, "kind": "hold", "trigger": { "button": { "_0": 3 } } },
            { "action": { "back": {} }, "kind": "tripleClick", "trigger": { "button": { "_0": 3 } } },
            "garbage"
        ] }
        """)
        XCTAssertFalse(c.enabled, "o resto da configuração continua valendo")
        XCTAssertEqual(c.mappings, [.map(.button(3), .hold, .back)])
    }

    func testWrongTypesFallBackToDefaults() throws {
        let c = try decode("""
        { "enabled": "yes", "showDockIcon": "no", "language": 7, "triggers": "all",
          "scroll": { "smooth": false, "speed": "fast" }, "pointer": [] }
        """)
        XCTAssertTrue(c.enabled)
        XCTAssertFalse(c.showDockIcon)
        XCTAssertEqual(c.language, "en")
        XCTAssertEqual(c.triggers, Config().triggers)
        XCTAssertFalse(c.scroll.smooth, "um campo errado não leva os vizinhos junto")
        XCTAssertEqual(c.scroll.speed, 1)
        XCTAssertEqual(c.pointer, PointerSettings())
    }

    func testOutOfRangeNumbersAreClamped() throws {
        let c = try decode(#"{ "scroll": { "speed": 100 }, "pointer": { "speed": -4 } }"#)
        XCTAssertEqual(c.scroll.speed, 3)
        XCTAssertEqual(c.pointer.speed, 0)
    }

    func testUnknownKeysAreIgnored() throws {
        let c = try decode(#"{ "enabled": false, "futureFeature": { "x": 1 } }"#)
        XCTAssertFalse(c.enabled)
    }

    func testEmptyObjectIsDefaults() throws {
        XCTAssertEqual(try decode("{}"), Config())
    }

    func testNonObjectIsRejected() {
        XCTAssertThrowsError(try decode("[]"))
        XCTAssertThrowsError(try decode("\"config\""))
        XCTAssertThrowsError(try decode("{ broken"))
        XCTAssertThrowsError(try decode(""))
    }

    func testProfileWithoutBundleIDIsDropped() throws {
        let c = try decode(#"{ "profiles": [ { "name": "?" }, { "bundleID": "com.example.ok" } ] }"#)
        XCTAssertEqual(c.profiles.map(\.bundleID), ["com.example.ok"])
        XCTAssertEqual(c.profiles.first?.name, "com.example.ok", "nome ausente vira o identificador")
    }
}

final class ConfigSanitizeTests: XCTestCase {
    func testUnsupportedLanguagesDefaultToEnglish() throws {
        for language in ["auto", "fr"] {
            let json = Data("{\"language\":\"\(language)\"}".utf8)
            XCTAssertEqual(try ConfigFile.decode(json).language, "en")
        }
        XCTAssertEqual(try ConfigFile.decode(Data(#"{"language":"pt"}"#.utf8)).language, "pt")
        XCTAssertEqual(Config().language, "en")
    }

    func testNonFiniteNumbersBecomeDefaults() {
        var c = Config()
        c.scroll.speed = .nan
        c.pointer.speed = .infinity
        let s = c.sanitized()
        XCTAssertEqual(s.scroll.speed, 1)
        XCTAssertEqual(s.pointer.speed, 0.5)
    }

    func testLeftAndRightButtonsAreNeverMapped() {
        var c = Config()
        c.triggers = [.button(0), .button(1), .button(2), .button(40), .hid(page: 0xFF00, usage: 3)]
        c.mappings = [.map(.button(0), .click, .back), .map(.button(1), .click, .back), .map(.button(2), .click, .back)]
        let s = c.sanitized()
        XCTAssertEqual(s.triggers, [.button(2)])
        XCTAssertEqual(s.mappings, [.map(.button(2), .click, .back)])
    }

    func testDuplicateMappingsKeepTheLastOne() {
        var c = Config()
        c.mappings = [.map(.button(3), .click, .back), .map(.button(3), .hold, .launchpad), .map(.button(3), .click, .forward)]
        XCTAssertEqual(c.sanitized().mappings, [.map(.button(3), .hold, .launchpad), .map(.button(3), .click, .forward)])
    }

    func testDuplicateProfilesKeepTheFirstOne() {
        var c = Config()
        c.profiles = [
            .app("com.example.app", [.map(.button(3), .click, .back)]),
            .app("  com.example.app\n", [.map(.button(3), .click, .forward)]),
            .app("   ", []),
        ]
        let s = c.sanitized()
        XCTAssertEqual(s.profiles.count, 1)
        XCTAssertEqual(s.profiles.first?.mappings, [.map(.button(3), .click, .back)])
    }

    /// Um botão com ação que não aparece na tela não teria como ser visto nem removido.
    func testMappedTriggersAlwaysAppearOnScreen() {
        var c = Config()
        c.triggers = [.button(2)]
        c.mappings = [.map(.button(7), .click, .back)]
        c.profiles = [.app("com.example.app", [.map(.hid(page: 7, usage: 0x1A), .click, .back)])]
        XCTAssertEqual(c.sanitized().triggers, [.button(2), .button(7), .hid(page: 7, usage: 0x1A)])
    }

    func testUnsafeActionsAreDropped() {
        var c = Config()
        c.mappings = [
            .map(.button(2), .click, .shortcut(KeyCombo(keyCode: 300, modifiers: 0, display: "?"))),
            .map(.button(3), .click, .openApp(path: "Applications/Relative.app")),
            .map(.button(4), .click, .openApp(path: "/Applications/Ok.app")),
        ]
        XCTAssertEqual(c.sanitized().mappings, [.map(.button(4), .click, .openApp(path: "/Applications/Ok.app"))])
    }

    func testShortcutLosesUnknownModifierBits() {
        let combo = KeyCombo(keyCode: 13, modifiers: CGEventFlags.maskCommand.rawValue | CGEventFlags.maskAlphaShift.rawValue | (1 << 40), display: "⌘W")
        guard case .shortcut(let clean)? = Action.shortcut(combo).sanitized() else { return XCTFail("atalho válido") }
        XCTAssertEqual(clean.modifiers, CGEventFlags.maskCommand.rawValue)
        XCTAssertEqual(clean.keyCode, 13)
    }

    func testSanitizeIsIdempotent() throws {
        var c = Config()
        c.language = "xx"
        c.triggers = [.button(1), .button(3)]
        c.mappings = [.map(.button(3), .click, .back), .map(.button(3), .click, .forward), .map(.button(9), .hold, .mute)]
        c.profiles = [.app("a", []), .app("a", [])]
        let once = c.sanitized()
        XCTAssertEqual(once.sanitized(), once)
    }
}

final class ActionIndexTests: XCTestCase {
    private let hidBack = Trigger.hid(page: Trigger.consumerPage, usage: 0x224)

    func testProfileOverridesPerKind() {
        let c = Config.with([.map(.button(3), .click, .back), .map(.button(3), .hold, .launchpad)],
                            profiles: [.app("com.example.app", [.map(.button(3), .click, .closeTab)])])
        let index = ActionIndex(c)
        XCTAssertEqual(index.actions(for: .button(3), app: "com.example.app"), [.click: .closeTab, .hold: .launchpad])
        XCTAssertEqual(index.actions(for: .button(3), app: "com.example.other"), [.click: .back, .hold: .launchpad])
        XCTAssertEqual(index.actions(for: .button(3), app: nil), [.click: .back, .hold: .launchpad])
        XCTAssertEqual(index.actions(for: .button(4), app: "com.example.app"), [:])
    }

    func testActionLookupForTheEditor() {
        let c = Config.with([.map(.button(3), .click, .back)],
                            profiles: [.app("com.example.app", [.map(.button(3), .hold, .mute)])])
        let index = ActionIndex(c)
        XCTAssertEqual(index.action(.button(3), .click), .back)
        XCTAssertNil(index.action(.button(3), .click, profile: "com.example.app"), "o editor do perfil mostra só o que é do perfil")
        XCTAssertEqual(index.action(.button(3), .hold, profile: "com.example.app"), .mute)
    }

    func testButtonTapIsOnlyNeededForButtonMappings() {
        XCTAssertFalse(ActionIndex(Config()).hasButtonMappings)
        XCTAssertFalse(ActionIndex(Config.with([.map(hidBack, .click, .back)])).hasButtonMappings)
        XCTAssertTrue(ActionIndex(Config.with([.map(.button(2), .click, .back)])).hasButtonMappings)
        XCTAssertTrue(ActionIndex(Config.with([], profiles: [.app("a", [.map(.button(2), .click, .back)])])).hasButtonMappings)
    }

    func testHIDTriggersForFrontApp() {
        let key = Trigger.hid(page: Trigger.keyboardPage, usage: 0x3A)
        let c = Config.with([.map(hidBack, .click, .back), .map(.button(3), .click, .back)],
                            profiles: [.app("com.example.app", [.map(key, .click, .mute)])])
        let index = ActionIndex(c)
        XCTAssertEqual(index.hidTriggers(for: nil), [hidBack])
        XCTAssertEqual(index.hidTriggers(for: "com.example.app"), [hidBack, key])
        XCTAssertEqual(index.hidTriggers(for: "com.example.other"), [hidBack])
    }
}

final class TriggerAndActionTests: XCTestCase {
    func testTriggerValidity() {
        XCTAssertFalse(Trigger.button(0).isValid)
        XCTAssertFalse(Trigger.button(1).isValid)
        XCTAssertTrue(Trigger.button(2).isValid)
        XCTAssertTrue(Trigger.button(31).isValid)
        XCTAssertFalse(Trigger.button(32).isValid)
        XCTAssertFalse(Trigger.button(-1).isValid)
        XCTAssertTrue(Trigger.hid(page: 7, usage: 0x04).isValid)
        XCTAssertFalse(Trigger.hid(page: 7, usage: 0x03).isValid, "códigos de erro do teclado")
        XCTAssertFalse(Trigger.hid(page: 7, usage: 0xE3).isValid, "modificador sozinho")
        XCTAssertTrue(Trigger.hid(page: 12, usage: 0x224).isValid)
        XCTAssertFalse(Trigger.hid(page: 12, usage: 0x238).isValid, "roda horizontal")
        XCTAssertFalse(Trigger.hid(page: 12, usage: 0).isValid)
        XCTAssertFalse(Trigger.hid(page: 0xFF00, usage: 1).isValid)
    }

    func testTriggerCodableFormatIsStable() throws {
        let data = try JSONEncoder().encode(Trigger.button(3))
        XCTAssertEqual(String(decoding: data, as: UTF8.self), #"{"button":{"_0":3}}"#)
        XCTAssertEqual(try JSONDecoder().decode(Trigger.self, from: Data(#"{"hid":{"page":12,"usage":548}}"#.utf8)),
                       .hid(page: 12, usage: 548))
    }

    func testOpenAppTitleDropsExtension() {
        XCTAssertTrue(Action.openApp(path: "/nonexistent/Mouse Fix Test.app").title.hasSuffix(" Mouse Fix Test"))
    }
}
