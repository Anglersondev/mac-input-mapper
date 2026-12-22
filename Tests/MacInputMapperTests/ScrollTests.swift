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

    /// Mudar o campo de linhas faz o macOS recalcular os outros dois: os três precisam sair coerentes.
    func testEveryDeltaFieldFollowsDirectionAndSpeedWithoutSmoothing() throws {
        let cases: [(reverse: Bool, speed: Double, lines: Int32)] = [
            (true, 1, 1), (true, 1, 3), (false, 2, 1), (false, 2, 3), (true, 2, 3), (false, 0.5, 2),
        ]
        for c in cases {
            let engine = ScrollEngine()
            var s = ScrollSettings()
            s.smooth = false
            s.reverse = c.reverse
            s.speed = c.speed
            engine.update(s)
            let e = try lineEvent(c.lines)
            let factor = (c.reverse ? -1.0 : 1.0) * c.speed
            let line = Double(e.getIntegerValueField(.scrollWheelEventDeltaAxis1))
            let point = Double(e.getIntegerValueField(.scrollWheelEventPointDeltaAxis1))
            let fixed = e.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)
            let out = try XCTUnwrap(engine.handle(e))
            XCTAssertEqual(Double(out.getIntegerValueField(.scrollWheelEventDeltaAxis1)), line * factor, "linhas \(c)")
            XCTAssertEqual(Double(out.getIntegerValueField(.scrollWheelEventPointDeltaAxis1)), point * factor, "pixels \(c)")
            XCTAssertEqual(out.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1), fixed * factor, accuracy: 1e-6, "valor preciso \(c)")
        }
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
