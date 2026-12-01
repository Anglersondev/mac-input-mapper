import CoreGraphics
import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class KeyRemapperTests: XCTestCase {
    func testReleaseUsesOriginalOutputAfterModifierAndProfileChange() throws {
        let directory = try TemporaryDirectory()
        defer { withExtendedLifetime(directory) {} }
        let store = ConfigStore(url: directory.url.appendingPathComponent("keys.json"))
        let source = Trigger.key(code: 101, modifiers: CGEventFlags.maskControl.rawValue)
        let destination = KeyCombo(keyCode: 46, modifiers: CGEventFlags.maskCommand.rawValue, display: "⌘M")
        var front = "test.front"
        store.config.profiles = [AppProfile(bundleID: front, name: "Test", path: "")]
        store.setAction(.shortcut(destination), source, .click, profile: front)
        var output: [String] = []
        let remapper = KeyRemapper(store: store, frontApplication: { front }, sendKey: { code, flags, down, repeated in
            output.append("\(code):\(flags.rawValue):\(down):\(repeated)")
        })

        let press = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 101, keyDown: true))
        press.flags = .maskControl
        let release = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 101, keyDown: false))
        release.flags = []
        XCTAssertTrue(remapper.handle(.keyDown, press))
        front = "test.changed"
        press.setIntegerValueField(.keyboardEventAutorepeat, value: 1)
        XCTAssertTrue(remapper.handle(.keyDown, press))
        XCTAssertTrue(remapper.handle(.keyUp, release))
        XCTAssertFalse(remapper.hasCapturedKeys)
        XCTAssertEqual(output, [
            "46:\(destination.modifiers):true:false",
            "46:\(destination.modifiers):true:true",
            "46:\(destination.modifiers):false:false"
        ])
        press.setIntegerValueField(.keyboardEventAutorepeat, value: 0)
        XCTAssertFalse(remapper.handle(.keyDown, press))
    }

    func testTwoSourceKeysShareOneOutputUntilLastRelease() throws {
        let directory = try TemporaryDirectory()
        let store = ConfigStore(url: directory.file("keys.json"))
        let output = KeyCombo(keyCode: 46, modifiers: 0, display: "M")
        for code: UInt16 in [101, 109] {
            store.setAction(.shortcut(output), .key(code: code, modifiers: 0), .click)
        }
        var sent: [Bool] = []
        let remapper = KeyRemapper(store: store, frontApplication: { "test.front" },
                                   sendKey: { _, _, down, _ in sent.append(down) })
        for (code, down): (UInt16, Bool) in [(101, true), (109, true), (101, false), (109, false)] {
            let event = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down))
            event.flags = []
            XCTAssertTrue(remapper.handle(down ? .keyDown : .keyUp, event))
            if code == 101 && !down { XCTAssertEqual(sent, [true]) }
        }
        XCTAssertEqual(sent, [true, false])
    }

    func testConflictingModifierMasksPassThroughAndPauseReleasesSyntheticKey() throws {
        let directory = try TemporaryDirectory()
        let store = ConfigStore(url: directory.file("keys.json"))
        let command = CGEventFlags.maskCommand.rawValue
        store.setAction(.shortcut(.init(keyCode: 46, modifiers: command, display: "⌘M")),
                        .key(code: 101, modifiers: CGEventFlags.maskControl.rawValue), .click)
        store.setAction(.shortcut(.init(keyCode: 46, modifiers: 0, display: "M")),
                        .key(code: 109, modifiers: 0), .click)
        var flagsSent: [CGEventFlags] = []
        var edges: [Bool] = []
        let remapper = KeyRemapper(store: store, frontApplication: { "test.front" }, sendKey: { _, flags, down, _ in
            flagsSent.append(flags)
            edges.append(down)
        })
        let first = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 101, keyDown: true))
        first.flags = .maskControl
        let second = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 109, keyDown: true))
        second.flags = []
        XCTAssertTrue(remapper.handle(.keyDown, first))
        XCTAssertFalse(remapper.handle(.keyDown, second))
        let emergency = try XCTUnwrap(CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: true))
        emergency.flags = Trigger.keyModifiers
        XCTAssertTrue(remapper.handle(.keyDown, emergency))
        XCTAssertFalse(store.config.enabled)
        XCTAssertEqual(edges, [true, false])
        XCTAssertEqual(flagsSent, [.maskCommand, .maskCommand])
        remapper.reset(keepPhysicalReleases: false)
        XCTAssertEqual(edges, [true, false])
    }

    func testKeyboardRulesDoNotEnableMouseButtonTap() throws {
        var config = Config()
        let trigger = Trigger.key(code: 101, modifiers: 0)
        config.mappings = [
            Mapping(trigger: trigger, kind: .click, action: .screenshotRegion),
            Mapping(trigger: trigger, kind: .dragDown, action: .back)
        ]
        let decoded = try ConfigFile.decode(ConfigFile.encode(config))
        let index = ActionIndex(decoded)
        XCTAssertTrue(index.hasKeyboardMappings)
        XCTAssertFalse(index.hasButtonMappings)
        XCTAssertEqual(index.action(trigger, .click), .screenshotRegion)
        XCTAssertNil(index.action(trigger, .dragDown))
    }
}
