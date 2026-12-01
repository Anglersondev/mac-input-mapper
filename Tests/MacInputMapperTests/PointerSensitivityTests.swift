import Foundation
import XCTest
@testable import MacInputMapperShared

final class PointerSensitivityTests: XCTestCase {
    func testEquivalentDPIRequiresAnExplicitReferenceAndLinearTracking() {
        var pointer = PointerSettings()
        pointer.acceleration = false
        XCTAssertNil(pointer.equivalentDPI)
        XCTAssertFalse(pointer.setEquivalentDPI(800))
        pointer.referenceDPI = 1600
        XCTAssertEqual(pointer.equivalentDPI, 1600)
        pointer.acceleration = true
        XCTAssertNil(pointer.equivalentDPI)
        XCTAssertFalse(pointer.setEquivalentDPI(800))
    }

    func testPresetAndCustomDPIUseTheExistingSpeedScale() {
        var pointer = PointerSettings()
        pointer.acceleration = false
        pointer.referenceDPI = 1600
        for target in [400, 800, 1200, 1600, 2400, 3200, 6400, 1375] {
            XCTAssertTrue(pointer.setEquivalentDPI(target))
            XCTAssertEqual(pointer.equivalentDPI, target)
            XCTAssertEqual(PointerSettings.multiplier(forSpeed: pointer.speed),
                           Double(target) / 1600, accuracy: 1e-12)
        }
    }

    func testRejectedTargetsPreserveTheCurrentSpeed() {
        var pointer = PointerSettings()
        pointer.acceleration = false
        pointer.referenceDPI = 1600
        for target in [-1, 0, 399, 6401, Int.max] {
            XCTAssertFalse(pointer.setEquivalentDPI(target))
            XCTAssertEqual(pointer.speed, 0.5)
        }
    }

    func testReferenceDPIIsOptionalForExistingConfigurations() throws {
        let old = try ConfigFile.decode(Data(#"{"pointer":{"custom":true,"acceleration":false,"speed":0.75}}"#.utf8))
        XCTAssertNil(old.pointer.referenceDPI)
        XCTAssertEqual(old.pointer.speed, 0.75)
        var updated = old
        updated.pointer.referenceDPI = 1600
        let decoded = try ConfigFile.decode(ConfigFile.encode(updated))
        XCTAssertEqual(decoded, updated)
        XCTAssertEqual(decoded.pointer.equivalentDPI, 3200)
    }

    func testInvalidReferencesAreDiscardedWithoutLosingPointerSettings() throws {
        for value in ["0", "-1", "50001", #""invalid""#] {
            let data = Data("{\"pointer\":{\"referenceDPI\":\(value),\"custom\":true,\"acceleration\":false,\"speed\":0.8}}".utf8)
            let config = try ConfigFile.decode(data)
            XCTAssertNil(config.pointer.referenceDPI)
            XCTAssertTrue(config.pointer.custom)
            XCTAssertFalse(config.pointer.acceleration)
            XCTAssertEqual(config.pointer.speed, 0.8)
        }
        var config = Config()
        config.pointer.referenceDPI = Int.max
        XCTAssertNil(config.sanitized().pointer.referenceDPI)
    }

    func testInvalidSpeedHasANeutralDisplayMultiplier() {
        XCTAssertEqual(PointerSettings.multiplier(forSpeed: .nan), 1)
        XCTAssertEqual(PointerSettings.multiplier(forSpeed: .infinity), 1)
    }
}
