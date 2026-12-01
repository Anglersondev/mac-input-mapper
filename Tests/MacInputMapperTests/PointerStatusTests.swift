import Foundation
import XCTest
@testable import MacInputMapperShared

final class PointerStatusTests: XCTestCase {
    func testVerifiedMultiplierSurvivesTheIPCStatusRoundTrip() throws {
        var status = IPC.Status()
        status.running = true
        status.pointerAppliedMultiplier = 2
        let encoded = try JSONSerialization.data(withJSONObject: status.userInfo)
        let info = try JSONSerialization.jsonObject(with: encoded) as! [String: Any]
        XCTAssertEqual(IPC.Status(info)?.pointerAppliedMultiplier, 2)
    }

    func testOlderAndInvalidStatusCannotClaimAnAppliedMultiplier() {
        XCTAssertNil(IPC.Status(["running": true])?.pointerAppliedMultiplier)
        for value in [-1.0, 0, 4.1, Double.nan, Double.infinity] {
            XCTAssertNil(IPC.Status(["running": true, "pointerMultiplier": value])?.pointerAppliedMultiplier)
        }
    }
}
