import Foundation
import XCTest
@testable import MacInputMapperShared

final class BluetoothBatteryTests: XCTestCase {
    func testConnectedBatteryValuesIncludeZeroAndSkipMissingValues() throws {
        let json = #"{"SPBluetoothDataType":[{"device_connected":[{"Keyboard":{"device_batteryLevelMain":"100%"}},{"Mouse":{"device_batteryLevelMain":"0%"}},{"Other":{}}],"device_not_connected":[{"Old":{"device_batteryLevelMain":"75%"}}]}]}"#
        XCTAssertEqual(BluetoothBatterySnapshot.percentages(from: Data(json.utf8)), ["Keyboard": 100, "Mouse": 0])
    }

    func testMalformedAndOutOfRangeValuesRemainUnavailable() {
        for value in ["true", "-1", "101", "0.5", #""unknown""#, "null"] {
            let json = "{\"SPBluetoothDataType\":[{\"device_connected\":[{\"Mouse\":{\"device_batteryLevelMain\":\(value)}}]}]}"
            XCTAssertTrue(BluetoothBatterySnapshot.percentages(from: Data(json.utf8)).isEmpty)
        }
        XCTAssertTrue(BluetoothBatterySnapshot.percentages(from: Data("invalid".utf8)).isEmpty)
        XCTAssertTrue(BluetoothBatterySnapshot.percentages(from: Data("{}".utf8)).isEmpty)
    }

    func testAmbiguousDeviceNamesAreNotAssignedAnotherDevicesBattery() {
        let json = #"{"SPBluetoothDataType":[{"device_connected":[{"Mouse":{"device_batteryLevelMain":"25%"}},{"Mouse":{"device_batteryLevelMain":"80%"}}]}]}"#
        XCTAssertTrue(BluetoothBatterySnapshot.percentages(from: Data(json.utf8)).isEmpty)
    }
}
