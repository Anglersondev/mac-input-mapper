import Foundation
import XCTest
@testable import MouseMapperMacHelper

final class PointerMathTests: XCTestCase {
    private let dpi = 65_536

    func testMultiplierRangeIsQuarterToFourTimes() {
        XCTAssertEqual(PointerMath.multiplier(forSpeed: 0), 0.25, accuracy: 1e-12)
        XCTAssertEqual(PointerMath.multiplier(forSpeed: 0.5), 1, accuracy: 1e-12)
        XCTAssertEqual(PointerMath.multiplier(forSpeed: 1), 4, accuracy: 1e-12)
    }

    func testMultiplierClampsOutOfRangeSpeeds() {
        XCTAssertEqual(PointerMath.multiplier(forSpeed: -3), 0.25, accuracy: 1e-12)
        XCTAssertEqual(PointerMath.multiplier(forSpeed: 9), 4, accuracy: 1e-12)
    }

    func testLinearResolutionFollowsMultiplier() {
        XCTAssertEqual(PointerMath.linearResolution(forSpeed: 0.5), 400 * dpi, "1× = resolução padrão")
        XCTAssertEqual(PointerMath.linearResolution(forSpeed: 1), 100 * dpi, "4× = resolução 4× menor")
        XCTAssertEqual(PointerMath.linearResolution(forSpeed: 0), 1_600 * dpi, "0,25× = resolução 4× maior")
    }

    func testLinearResolutionIsMonotonicAndInDriverRange() {
        var previous = Int.max
        for step in 0 ... 100 {
            let value = PointerMath.linearResolution(forSpeed: Double(step) / 100)
            XCTAssertTrue(PointerMath.resolutionRange.contains(value))
            XCTAssertLessThanOrEqual(value, previous, "mais velocidade, menos resolução")
            previous = value
        }
    }

    func testTrackingAccelerationMatchesSystemScale() {
        XCTAssertEqual(PointerMath.trackingAcceleration(forSpeed: 0), 0)
        XCTAssertEqual(PointerMath.trackingAcceleration(forSpeed: 0.5), 1.5)
        XCTAssertEqual(PointerMath.trackingAcceleration(forSpeed: 1), 3)
        XCTAssertEqual(PointerMath.trackingAcceleration(forSpeed: 2), 3)
    }

    func testFixedPoint() {
        XCTAssertEqual(PointerMath.fixed(1), 65_536)
        XCTAssertEqual(PointerMath.fixed(0.6875), 45_056)
        XCTAssertEqual(PointerMath.fixed(0), 0)
    }

    func testSystemAccelerationReadsWhatSystemSettingsWrites() {
        XCTAssertEqual(PointerMath.systemAcceleration(from: NSNumber(value: 1.5)), 1.5)
        XCTAssertEqual(PointerMath.systemAcceleration(from: NSNumber(value: 0)), 0)
    }

    func testSystemAccelerationReadsUntypedDefaultsWrite() {
        XCTAssertEqual(PointerMath.systemAcceleration(from: "2.5"), 2.5)
        XCTAssertEqual(PointerMath.systemAcceleration(from: " 1 "), 1)
    }

    func testSystemAccelerationFallsBackToMacOSDefault() {
        XCTAssertEqual(PointerMath.systemAcceleration(from: nil), PointerMath.defaultSystemAcceleration)
        XCTAssertEqual(PointerMath.systemAcceleration(from: "rápido"), PointerMath.defaultSystemAcceleration)
        XCTAssertEqual(PointerMath.systemAcceleration(from: NSNumber(value: Double.nan)), PointerMath.defaultSystemAcceleration)
        XCTAssertEqual(PointerMath.systemAcceleration(from: "inf"), PointerMath.defaultSystemAcceleration)
        XCTAssertEqual(PointerMath.systemAcceleration(from: [1, 2]), PointerMath.defaultSystemAcceleration)
    }
}
