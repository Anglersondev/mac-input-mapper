import CoreGraphics
import Foundation
import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class ScrollPhysicsTests: XCTestCase {
    /// Roda a animação até o fim e devolve o total enviado em cada eixo e o número de quadros.
    private func drain(_ p: inout ScrollPhysics, maxFrames: Int = 1_000) -> (y: Int, x: Int, frames: Int) {
        var y = 0, x = 0, frames = 0
        while frames < maxFrames {
            let step = p.nextFrame()
            y += Int(step.dy)
            x += Int(step.dx)
            frames += 1
            if step.finished { break }
        }
        return (y, x, frames)
    }

    func testOneNotchScrollsExactlyFortyPixels() {
        var p = ScrollPhysics()
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 100)
        let r = drain(&p)
        XCTAssertEqual(r.y, 40)
        XCTAssertEqual(r.x, 0)
        XCTAssertLessThan(r.frames, 30, "a animação termina sozinha (o timer para)")
        XCTAssertTrue(p.isIdle)
    }

    /// As frações eram descartadas no fim: três cliques davam 119 px.
    func testNoPixelsAreLostToRounding() {
        for lines in [1.0, 2, 3, 5, 7] {
            var p = ScrollPhysics()
            p.add(lineY: lines, lineX: 0, speed: 1, reverse: false, now: 100)
            XCTAssertEqual(drain(&p).y, Int(lines * 40), "\(lines) linhas")
        }
    }

    func testReverseFlipsDirection() {
        var p = ScrollPhysics()
        p.add(lineY: 1, lineX: -1, speed: 1, reverse: true, now: 100)
        let r = drain(&p)
        XCTAssertEqual(r.y, -40)
        XCTAssertEqual(r.x, 40)
    }

    func testSpeedScalesDistance() {
        var fast = ScrollPhysics()
        fast.add(lineY: 1, lineX: 0, speed: 2, reverse: false, now: 100)
        XCTAssertEqual(drain(&fast).y, 80)
        var slow = ScrollPhysics()
        slow.add(lineY: 1, lineX: 0, speed: 0.5, reverse: false, now: 100)
        XCTAssertEqual(drain(&slow).y, 20)
    }

    func testFractionalLinesFromHighResolutionWheels() {
        var p = ScrollPhysics()
        p.add(lineY: 0.25, lineX: 0, speed: 1, reverse: false, now: 100)
        XCTAssertEqual(p.remainingY, 10, accuracy: 1e-9)
        XCTAssertEqual(drain(&p).y, 10)
    }

    func testFastSpinAccelerates() {
        var p = ScrollPhysics()
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 100)
        XCTAssertEqual(p.streak, 1)
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 100.05)
        XCTAssertEqual(p.streak, 1.4, accuracy: 1e-9)
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 100.10)
        XCTAssertEqual(p.streak, 1.8, accuracy: 1e-9)
        for i in 0 ..< 20 { p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 100.15 + Double(i) * 0.05) }
        XCTAssertEqual(p.streak, 5, "a aceleração tem teto")
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 200)
        XCTAssertEqual(p.streak, 1, "uma pausa volta ao normal")
    }

    /// Antes, o primeiro giro depois de um reset podia contar como giro rápido.
    func testFirstNotchNeverAccelerates() {
        var p = ScrollPhysics()
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 0.01)
        XCTAssertEqual(p.streak, 1)
        p.reset()
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 0.02)
        XCTAssertEqual(p.streak, 1)
    }

    /// Uma rodinha de alta resolução manda vários pedaços por clique: não pode chegar a 5× num giro lento.
    func testHighResolutionPiecesAccelerateProportionally() {
        var p = ScrollPhysics()
        for i in 0 ..< 8 { p.add(lineY: 0.125, lineX: 0, speed: 1, reverse: false, now: 100 + Double(i) * 0.01) }
        XCTAssertEqual(p.streak, 1 + 0.4 * 0.125 * 7, accuracy: 1e-9)
    }

    func testDirectionChangeDropsWhatWasLeft() {
        var p = ScrollPhysics()
        p.add(lineY: 3, lineX: 0, speed: 1, reverse: false, now: 100)
        _ = p.nextFrame()
        p.add(lineY: -1, lineX: 0, speed: 1, reverse: false, now: 101)
        XCTAssertEqual(p.remainingY, -40, accuracy: 1e-9)
        XCTAssertEqual(drain(&p).y, -40)
    }

    func testSameDirectionAccumulates() {
        var p = ScrollPhysics()
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 100)
        p.add(lineY: 1, lineX: 0, speed: 1, reverse: false, now: 101)
        XCTAssertEqual(drain(&p).y, 80)
    }

    func testResetStopsAnimation() {
        var p = ScrollPhysics()
        p.add(lineY: 5, lineX: 2, speed: 1, reverse: false, now: 100)
        XCTAssertFalse(p.isIdle)
        p.reset()
        XCTAssertTrue(p.isIdle)
        let step = p.nextFrame()
        XCTAssertEqual(step.dy, 0)
        XCTAssertEqual(step.dx, 0)
        XCTAssertTrue(step.finished)
    }

    func testAbsurdValuesDoNotCrash() {
        var p = ScrollPhysics()
        p.add(lineY: 1e15, lineX: -1e15, speed: 3, reverse: false, now: 100)
        let step = p.nextFrame()
        XCTAssertEqual(step.dy, Int32.max)
        XCTAssertEqual(step.dx, Int32.min)
    }

    func testFramesShrink() {
        var p = ScrollPhysics()
        p.add(lineY: 3, lineX: 0, speed: 1, reverse: false, now: 100)
        var last = Int32.max
        for _ in 0 ..< 5 {
            let dy = p.nextFrame().dy
            XCTAssertLessThanOrEqual(dy, last, "desacelera")
            last = dy
        }
    }
}

final class ScrollEngineTests: XCTestCase {
    private func lineEvent(_ lines: Int32) throws -> CGEvent {
        guard let e = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: lines, wheel2: 0, wheel3: 0) else {
            throw XCTSkip("CGEvent indisponível nesta máquina")
        }
        return e
    }

    func testOffByDefaultLeavesEventsUntouched() throws {
        let engine = ScrollEngine()
        var s = ScrollSettings()
        s.smooth = false
        engine.update(s)
        let e = try lineEvent(3)
        let out = engine.handle(e)
        XCTAssertTrue(out === e)
        XCTAssertEqual(out?.getIntegerValueField(.scrollWheelEventDeltaAxis1), 3)
    }

    func testReverseWithoutSmoothing() throws {
        let engine = ScrollEngine()
        var s = ScrollSettings()
        s.smooth = false
        s.reverse = true
        engine.update(s)
        let out = engine.handle(try lineEvent(2))
        XCTAssertEqual(out?.getIntegerValueField(.scrollWheelEventDeltaAxis1), -2)
    }

    func testSlowSpeedWithoutSmoothingNeverDropsANotch() throws {
        let engine = ScrollEngine()
        var s = ScrollSettings()
        s.smooth = false
        s.speed = 0.5
        engine.update(s)
        let e = try lineEvent(1)
        let fixed = e.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
        let out = engine.handle(e)
        XCTAssertEqual(out?.getIntegerValueField(.scrollWheelEventDeltaAxis1), 1, "um clique nunca vira zero")
        XCTAssertEqual(out?.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1) ?? .nan, fixed * 0.5, accuracy: 1e-6,
                       "o valor preciso, que os apps usam, segue a velocidade")
    }

    func testContinuousScrollingPassesThrough() throws {
        let engine = ScrollEngine()
        var s = ScrollSettings()
        s.smooth = true
        s.reverse = true
        engine.update(s)
        guard let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 10, wheel2: 0, wheel3: 0) else {
            throw XCTSkip("CGEvent indisponível nesta máquina")
        }
        e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        let out = engine.handle(e)
        XCTAssertTrue(out === e, "trackpad e Magic Mouse não passam pelo Mouse Mapper Mac")
        XCTAssertEqual(out?.getIntegerValueField(.scrollWheelEventPointDeltaAxis1), e.getIntegerValueField(.scrollWheelEventPointDeltaAxis1))
    }
}

final class ScrollZoomTests: XCTestCase {
    private func wheel(_ lines: Int32, flags: CGEventFlags) -> CGEvent {
        let e = CGEvent(scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: lines, wheel2: 0, wheel3: 0)!
        e.flags = flags
        return e
    }

    private func make(app: String? = "com.apple.Safari", settings: ScrollSettings? = nil)
        -> (engine: ScrollEngine, scheduler: FakeScheduler, sent: () -> [ActionRunner.ZoomCommand]) {
        var sent: [ActionRunner.ZoomCommand] = []
        let scheduler = FakeScheduler()
        let engine = ScrollEngine(scheduler: scheduler, frontApp: { app }, sendZoom: { sent.append($0) },
                                  keyCode: { chars, _ in chars == ["0"] ? 29 : 15 })
        var s = settings ?? ScrollSettings()
        if settings == nil { s.zoom = true }
        engine.update(s)
        return (engine, scheduler, { sent })
    }

    func testWheelUpZoomsInAndDownZoomsOut() {
        let (engine, _, sent) = make()
        XCTAssertNil(engine.handle(wheel(1, flags: .maskControl)))
        XCTAssertNil(engine.handle(wheel(-2, flags: .maskControl)))
        XCTAssertEqual(sent(), [.zoomIn, .zoomOut, .zoomOut])
    }

    func testInvertedSettingFlipsDirection() {
        var s = ScrollSettings(); s.zoom = true; s.zoomInverted = true
        let (engine, _, sent) = make(settings: s)
        _ = engine.handle(wheel(1, flags: .maskControl))
        XCTAssertEqual(sent(), [.zoomOut])
    }

    func testOptionModifierIsHonoredAndControlIsIgnoredThen() {
        var s = ScrollSettings(); s.zoom = true; s.zoomModifier = .option; s.smooth = false
        let (engine, _, sent) = make(settings: s)
        XCTAssertNil(engine.handle(wheel(1, flags: .maskAlternate)))
        XCTAssertNotNil(engine.handle(wheel(1, flags: .maskControl)))
        XCTAssertEqual(sent(), [.zoomIn])
    }

    func testOtherAppsAndOtherModifiersPassThrough() {
        var s = ScrollSettings(); s.zoom = true; s.smooth = false
        let (chrome, _, chromeSent) = make(app: "com.google.Chrome", settings: s)
        XCTAssertNotNil(chrome.handle(wheel(1, flags: .maskControl)))
        let (safari, _, safariSent) = make(settings: s)
        XCTAssertNotNil(safari.handle(wheel(1, flags: [.maskControl, .maskShift])))
        XCTAssertNotNil(safari.handle(wheel(1, flags: [])))
        XCTAssertTrue(chromeSent().isEmpty && safariSent().isEmpty)
    }

    func testReloadResetsZoomOnceAfterAShortDelay() {
        let (engine, scheduler, sent) = make()
        _ = engine.handle(wheel(1, flags: .maskControl))
        XCTAssertTrue(engine.zoomActive)
        engine.noteKey(code: 15, flags: .maskCommand)
        XCTAssertFalse(engine.zoomActive)
        XCTAssertEqual(sent(), [.zoomIn])
        scheduler.advance(by: 0.3)
        XCTAssertEqual(sent(), [.zoomIn, .reset])
        engine.noteKey(code: 15, flags: .maskCommand)
        scheduler.advance(by: 1)
        XCTAssertEqual(sent(), [.zoomIn, .reset], "sem zoom ativo, recarregar não manda nada")
    }

    func testReloadDoesNothingWhenResetIsOffAndManualResetClearsState() {
        var s = ScrollSettings(); s.zoom = true; s.zoomResetOnReload = false
        let (off, offScheduler, offSent) = make(settings: s)
        _ = off.handle(wheel(1, flags: .maskControl))
        off.noteKey(code: 15, flags: .maskCommand)
        offScheduler.advance(by: 1)
        XCTAssertEqual(offSent(), [.zoomIn])

        let (engine, scheduler, sent) = make()
        _ = engine.handle(wheel(1, flags: .maskControl))
        engine.noteKey(code: 29, flags: .maskCommand)
        XCTAssertFalse(engine.zoomActive)
        scheduler.advance(by: 1)
        XCTAssertEqual(sent(), [.zoomIn])
    }

    func testFractionalWheelStepsAccumulateAndAreCapped() {
        var z = ScrollZoom()
        XCTAssertEqual(z.steps(forLines: 0.4, inverted: false), 0)
        XCTAssertEqual(z.steps(forLines: 0.4, inverted: false), 0)
        XCTAssertEqual(z.steps(forLines: 0.4, inverted: false), 1)
        XCTAssertEqual(z.steps(forLines: 50, inverted: false), ScrollZoom.maxStepsPerEvent)
        XCTAssertEqual(z.steps(forLines: -50, inverted: false), -ScrollZoom.maxStepsPerEvent)
    }

    func testOlderConfigWithoutZoomKeysKeepsDefaults() throws {
        let s = try JSONDecoder().decode(ScrollSettings.self, from: Data(#"{"smooth":false,"speed":2}"#.utf8))
        XCTAssertFalse(s.zoom)
        XCTAssertEqual(s.zoomModifier, .control)
        XCTAssertTrue(s.zoomResetOnReload)
        var changed = s; changed.zoom = true; changed.zoomModifier = .option
        let back = try JSONDecoder().decode(ScrollSettings.self, from: JSONEncoder().encode(changed))
        XCTAssertEqual(back, changed)
    }
}
