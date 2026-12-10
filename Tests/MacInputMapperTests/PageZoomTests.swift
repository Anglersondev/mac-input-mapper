import CoreGraphics
import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class PageZoomTests: XCTestCase {
    private var front: String? = "com.apple.Safari"
    private var natural = false
    private var pressed: [(CGKeyCode, CGEventFlags)] = []
    private var reposted: [CGEvent] = []

    private func makeZoom() -> PageZoom {
        let codes: [PageZoom.Key: CGKeyCode] = [
            .zoomIn: 24, .zoomOut: 27, .actualSize: 29, .reload: 15, .closeTab: 13, .backTab: 33, .forwardTab: 30,
        ]
        let zoom = PageZoom(environment: .init(
            frontApp: { [unowned self] in self.front },
            naturalScrolling: { [unowned self] in self.natural },
            keyCode: { codes[$0]! },
            press: { [unowned self] in self.pressed.append(($0, $1)) },
            repost: { [unowned self] in self.reposted.append($0) }))
        zoom.enabled = true
        return zoom
    }

    private func wheel(_ lines: Int32, _ flags: CGEventFlags = .maskControl) throws -> CGEvent {
        guard let e = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: lines, wheel2: 0, wheel3: 0) else {
            throw XCTSkip("CGEvent indisponível nesta máquina")
        }
        e.flags = flags
        return e
    }

    private func keyDown(_ code: CGKeyCode, _ flags: CGEventFlags) throws -> CGEvent {
        guard let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true) else {
            throw XCTSkip("CGEvent indisponível nesta máquina")
        }
        e.flags = flags
        return e
    }

    func testControlWheelZoomsInAndOut() throws {
        let zoom = makeZoom()
        XCTAssertTrue(zoom.handleScroll(try wheel(2)))
        XCTAssertEqual(pressed.map(\.0), [24, 24])
        XCTAssertTrue(pressed.allSatisfy { $0.1 == .maskCommand })
        XCTAssertTrue(zoom.handleScroll(try wheel(-1)))
        XCTAssertEqual(pressed.last?.0, 27)
        XCTAssertEqual(zoom.steps, 1)
    }

    /// Com a rolagem natural ligada (padrão do macOS), girar para cima chega negativo e ainda aumenta.
    func testWheelUpZoomsInWithNaturalScrolling() throws {
        natural = true
        let zoom = makeZoom()
        _ = zoom.handleScroll(try wheel(-1))
        XCTAssertEqual(pressed.map(\.0), [24])
        _ = zoom.handleScroll(try wheel(1))
        XCTAssertEqual(pressed.last?.0, 27)
    }

    func testConfigurableKeyDirectionAndReset() throws {
        let zoom = makeZoom()
        var s = ScrollSettings()
        s.pageZoom = true
        s.pageZoomModifier = .option
        s.pageZoomReverse = true
        s.pageZoomReset = false
        zoom.apply(s, active: true)
        XCTAssertFalse(zoom.handleScroll(try wheel(1)), "⌃ não vale mais")
        XCTAssertTrue(zoom.handleScroll(try wheel(1, .maskAlternate)))
        XCTAssertEqual(pressed.map(\.0), [27], "invertido: para cima diminui")
        XCTAssertFalse(zoom.isZoomed, "sem voltar sozinho, o teclado não é observado")
        XCTAssertFalse(zoom.handleKey(.keyDown, try keyDown(15, .maskCommand)))
        zoom.apply(s, active: false)
        XCTAssertFalse(zoom.handleScroll(try wheel(1, .maskAlternate)))
    }

    func testPassesThroughWithoutControlOutsideBrowsersOrWhenOff() throws {
        let zoom = makeZoom()
        XCTAssertFalse(zoom.handleScroll(try wheel(1, [])))
        XCTAssertFalse(zoom.handleScroll(try wheel(1, [.maskControl, .maskShift])))
        front = "com.apple.finder"
        XCTAssertFalse(zoom.handleScroll(try wheel(1)))
        front = "com.apple.Safari"
        zoom.enabled = false
        XCTAssertFalse(zoom.handleScroll(try wheel(1)))
        XCTAssertTrue(pressed.isEmpty)
    }

    func testTrackpadIsLeftAlone() throws {
        let zoom = makeZoom()
        let e = try wheel(1)
        e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        XCTAssertFalse(zoom.handleScroll(e))
    }

    func testReloadResetsZoomBeforeReloading() throws {
        let zoom = makeZoom()
        var changes = 0
        zoom.onZoomedChange = { changes += 1 }
        _ = zoom.handleScroll(try wheel(3))
        XCTAssertTrue(zoom.isZoomed)
        pressed.removeAll()
        let reload = try keyDown(15, .maskCommand)
        XCTAssertTrue(zoom.handleKey(.keyDown, reload))
        XCTAssertEqual(pressed.map(\.0), [29], "⌘0 primeiro")
        XCTAssertTrue(reposted.first === reload, "depois o ⌘R original")
        XCTAssertFalse(zoom.isZoomed)
        XCTAssertEqual(changes, 2)
        XCTAssertFalse(zoom.handleKey(.keyDown, try keyDown(15, .maskCommand)), "sem zoom, ⌘R passa direto")
    }

    func testTabAndNavigationShortcutsReset() throws {
        for (code, flags) in [(CGKeyCode(13), CGEventFlags.maskCommand), (48, .maskControl), (30, [.maskCommand, .maskShift]),
                              (33, .maskCommand), (124, [.maskCommand, .maskAlternate])] {
            let zoom = makeZoom()
            _ = zoom.handleScroll(try wheel(1))
            XCTAssertTrue(zoom.handleKey(.keyDown, try keyDown(code, flags)), "tecla \(code)")
            XCTAssertFalse(zoom.isZoomed)
        }
    }

    func testTypingWhileZoomedIsUntouched() throws {
        let zoom = makeZoom()
        _ = zoom.handleScroll(try wheel(1))
        XCTAssertFalse(zoom.handleKey(.keyDown, try keyDown(15, [])), "digitar r")
        XCTAssertFalse(zoom.handleKey(.keyDown, try keyDown(8, .maskCommand)), "⌘C")
        XCTAssertFalse(zoom.handleKey(.keyUp, try keyDown(15, .maskCommand)))
        front = "com.apple.TextEdit"
        XCTAssertFalse(zoom.handleKey(.keyDown, try keyDown(15, .maskCommand)), "outro app")
        XCTAssertTrue(zoom.isZoomed)
    }

    func testSettingDecodesAndDefaultsOff() throws {
        XCTAssertFalse(ScrollSettings().pageZoom)
        let old = try JSONDecoder().decode(ScrollSettings.self, from: Data(#"{"smooth":true}"#.utf8))
        XCTAssertFalse(old.pageZoom)
        let on = try JSONDecoder().decode(ScrollSettings.self, from: Data(#"{"pageZoom":true}"#.utf8))
        XCTAssertTrue(on.pageZoom)
        XCTAssertEqual(on.pageZoomModifier, .control)
        XCTAssertTrue(on.pageZoomReset)
        let bad = try JSONDecoder().decode(ScrollSettings.self, from: Data(#"{"pageZoomModifier":"hyper"}"#.utf8))
        XCTAssertEqual(bad.pageZoomModifier, .control, "valor desconhecido volta ao padrão")
    }

    func testDiagnosticsExplainWhyTheWheelWasLeftAlone() throws {
        var lines: [String] = []
        let zoom = makeZoom()
        zoom.diagnose = { lines.append($0()) }

        front = "com.example.Editor"
        XCTAssertFalse(zoom.handleScroll(try wheel(1)))
        XCTAssertTrue(lines.last?.contains("com.example.Editor") == true)

        front = "com.apple.Safari"
        XCTAssertFalse(zoom.handleScroll(try wheel(1, [.maskControl, .maskShift])))
        XCTAssertTrue(lines.last?.contains("outra tecla") == true)

        zoom.enabled = false
        XCTAssertFalse(zoom.handleScroll(try wheel(1)))
        XCTAssertTrue(lines.last?.contains("desligado") == true)

        let before = lines.count
        XCTAssertFalse(zoom.handleScroll(try wheel(1, [])))
        XCTAssertEqual(lines.count, before, "sem a tecla do zoom nada é registrado")
    }
}
