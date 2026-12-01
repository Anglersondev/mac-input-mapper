import CoreGraphics
import Foundation
import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class KeyNamesTests: XCTestCase {
    func testKeyboardUsagesMapToMacKeyCodes() {
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x04), 0) // A
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x1A), 13) // W
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x28), 36) // Return
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x3A), 122) // F1
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x50), 123) // ←
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x59), 83) // Num 1
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x68), 105) // F13
        XCTAssertEqual(KeyNames.keyCode(forUsage: 0x87), 94) // "/?" do ABNT2
        XCTAssertNil(KeyNames.keyCode(forUsage: 0xE0), "modificadores não são teclas")
        XCTAssertNil(KeyNames.keyCode(forUsage: 0x1234))
    }

    /// Todo keycode da tabela precisa passar pela validação de atalho (keycode < 128).
    func testEveryKnownUsageProducesAValidShortcut() {
        for usage in UInt32(0) ... 0xFF {
            guard let code = KeyNames.keyCode(forUsage: usage) else { continue }
            let combo = KeyCombo(keyCode: UInt16(code), modifiers: 0, display: "")
            XCTAssertNotNil(Action.shortcut(combo).sanitized(), "uso 0x\(String(usage, radix: 16))")
        }
    }

    func testUnknownUsageHasReadableName() {
        XCTAssertEqual(KeyNames.name(forUsage: 0xABC), L("tecla 0x", "key 0x") + "ABC")
        XCTAssertEqual(KeyNames.name(forUsage: 0x04), "A")
    }

    func testModifierUsages() {
        XCTAssertEqual(KeyNames.modifierFlag(forUsage: 0xE0), .maskControl)
        XCTAssertEqual(KeyNames.modifierFlag(forUsage: 0xE5), .maskShift)
        XCTAssertEqual(KeyNames.modifierFlag(forUsage: 0xE6), .maskAlternate)
        XCTAssertEqual(KeyNames.modifierFlag(forUsage: 0xE7), .maskCommand)
        XCTAssertNil(KeyNames.modifierFlag(forUsage: 0x04))
    }

    func testSymbolsFollowMacOrder() {
        XCTAssertEqual(KeyNames.symbols(for: [.maskCommand, .maskShift, .maskAlternate, .maskControl]), "⌃⌥⇧⌘")
        XCTAssertEqual(KeyNames.symbols(for: []), "")
    }

    func testTextKeysAreRecognizedForPrivacy() {
        XCTAssertTrue(KeyNames.isTextUsage(0x04)) // A
        XCTAssertTrue(KeyNames.isTextUsage(0x27)) // 0
        XCTAssertTrue(KeyNames.isTextUsage(0x2C)) // espaço
        XCTAssertTrue(KeyNames.isTextUsage(0x5A)) // Num 2
        XCTAssertTrue(KeyNames.isTextUsage(0x87)) // "/?" do ABNT2
        XCTAssertFalse(KeyNames.isTextUsage(0x28)) // Return
        XCTAssertFalse(KeyNames.isTextUsage(0x3A)) // F1
        XCTAssertFalse(KeyNames.isTextUsage(0x4F)) // →
        XCTAssertFalse(KeyNames.isTextUsage(0x68)) // F13
    }

    func testSpecialKeyNamesForTheShortcutRecorder() {
        XCTAssertEqual(KeyNames.specialName(forKeyCode: 122), "F1")
        XCTAssertEqual(KeyNames.specialName(forKeyCode: 90), "F20")
        XCTAssertEqual(KeyNames.specialName(forKeyCode: 123), "←")
        XCTAssertEqual(KeyNames.specialName(forKeyCode: 53), "esc")
        XCTAssertNil(KeyNames.specialName(forKeyCode: 0), "letras usam o caractere digitado")
    }

    func testMediaKeyTypes() {
        XCTAssertEqual(KeyNames.mediaKeyType(forConsumerUsage: 0xCD), 16) // tocar/pausar
        XCTAssertEqual(KeyNames.mediaKeyType(forConsumerUsage: 0xB5), 17) // próxima
        XCTAssertEqual(KeyNames.mediaKeyType(forConsumerUsage: 0xB6), 18) // anterior
        XCTAssertEqual(KeyNames.mediaKeyType(forConsumerUsage: 0xE9), 0) // volume +
        XCTAssertEqual(KeyNames.mediaKeyType(forConsumerUsage: 0xEA), 1) // volume -
        XCTAssertEqual(KeyNames.mediaKeyType(forConsumerUsage: 0xE2), 7) // mudo
        XCTAssertNil(KeyNames.mediaKeyType(forConsumerUsage: 0x224), "Voltar não é tecla de mídia")
    }
}

final class ActionRunnerTests: XCTestCase {
    private var dir: TemporaryDirectory!

    override func setUpWithError() throws {
        dir = try TemporaryDirectory()
    }

    override func tearDown() {
        dir = nil
        super.tearDown()
    }

    /// Monta um pacote .app mínimo, só com o Info.plist.
    private func makeBundle(_ name: String, info: [String: Any]) throws -> URL {
        let app = dir.url.appendingPathComponent(name, isDirectory: true)
        let contents = app.appendingPathComponent("Contents", isDirectory: true)
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try data.write(to: contents.appendingPathComponent("Info.plist"))
        return app
    }

    func testRealApplicationBundleIsAccepted() throws {
        let app = try makeBundle("Good.app", info: ["CFBundleIdentifier": "com.example.good", "CFBundlePackageType": "APPL"])
        XCTAssertEqual(ActionRunner.validApplicationURL(app.path)?.standardizedFileURL.path, app.standardizedFileURL.path)
    }

    func testRelativePathIsRejected() {
        XCTAssertNil(ActionRunner.validApplicationURL("Applications/Safari.app"))
    }

    func testDocumentsAndScriptsAreRejected() throws {
        let script = dir.file("run.command")
        try Data("#!/bin/sh\n".utf8).write(to: script)
        XCTAssertNil(ActionRunner.validApplicationURL(script.path))
        let fakeApp = dir.file("Fake.app")
        try Data("not a bundle".utf8).write(to: fakeApp)
        XCTAssertNil(ActionRunner.validApplicationURL(fakeApp.path), "um arquivo com nome .app não é um app")
    }

    func testBundleThatIsNotAnApplicationIsRejected() throws {
        let plugin = try makeBundle("Plugin.app", info: ["CFBundleIdentifier": "com.example.plugin", "CFBundlePackageType": "BNDL"])
        XCTAssertNil(ActionRunner.validApplicationURL(plugin.path))
        let anonymous = try makeBundle("Anonymous.app", info: ["CFBundleName": "Anonymous"])
        XCTAssertNil(ActionRunner.validApplicationURL(anonymous.path))
    }

    func testMissingApplicationIsRejected() {
        XCTAssertNil(ActionRunner.validApplicationURL(dir.file("Missing.app").path))
    }
}

final class KeyboardLayoutTests: XCTestCase {
    func testUnknownCharacterFallsBack() {
        XCTAssertEqual(KeyboardLayout.keyCode(typing: ["☃"], fallback: 99), 99)
        XCTAssertEqual(KeyboardLayout.keyCode(typing: [], fallback: 7), 7)
    }

    func testResultIsAlwaysAValidKeyCode() {
        for character in ["q", "w", "t", "=", "-"] {
            XCTAssertLessThan(KeyboardLayout.keyCode(typing: [character], fallback: 0), 128, character)
        }
    }
}
