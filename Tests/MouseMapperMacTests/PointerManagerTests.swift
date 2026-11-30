import XCTest
@testable import MouseMapperMacHelper
@testable import MouseMapperMacShared

final class PointerManagerTests: XCTestCase {
    private final class TestDriver: PointerDriver {
        var applications: [PointerSettings] = []
        var mouseArrived: (() -> Void)?

        func apply(_ settings: PointerSettings) -> String? {
            applications.append(settings)
            return nil
        }

        func watchArrivals(_ onArrival: (() -> Void)?) {
            mouseArrived = onArrival
        }
    }

    func testLoginReappliesSavedSettingsWithoutADeviceNotification() {
        let driver = TestDriver()
        let scheduler = FakeScheduler()
        let pointer = PointerManager(driver: driver, scheduler: scheduler)
        var saved = PointerSettings()
        saved.custom = true
        saved.acceleration = false
        saved.speed = 0.67

        pointer.update(saved)
        XCTAssertEqual(driver.applications, [saved])
        scheduler.advance(by: 11)
        XCTAssertEqual(driver.applications, Array(repeating: saved, count: 4))
        scheduler.advance(by: 60)
        XCTAssertEqual(driver.applications, Array(repeating: saved, count: 5))
        XCTAssertEqual(scheduler.pendingCount, 0)
    }

    func testReconnectKeepsTheLateLoginApplyAndUsesTheCurrentSettings() {
        let driver = TestDriver()
        let scheduler = FakeScheduler()
        let pointer = PointerManager(driver: driver, scheduler: scheduler)
        var saved = PointerSettings()
        saved.custom = true

        pointer.update(saved)
        scheduler.advance(by: 4)
        saved.speed = 0.8
        pointer.update(saved)
        scheduler.advance(by: 7.9)
        driver.mouseArrived?()
        let beforeLoginRetry = driver.applications.count
        scheduler.advance(by: 0.2)
        XCTAssertEqual(driver.applications.count, beforeLoginRetry + 1)
        XCTAssertEqual(driver.applications.last, saved)
    }

    func testDisablingPointerControlCancelsPendingApplications() {
        let driver = TestDriver()
        let scheduler = FakeScheduler()
        let pointer = PointerManager(driver: driver, scheduler: scheduler)
        var saved = PointerSettings()
        saved.custom = true
        pointer.update(saved)
        pointer.restore()

        XCTAssertNil(driver.mouseArrived)
        XCTAssertEqual(driver.applications.map(\.custom), [true, false])
        scheduler.advance(by: 60)
        XCTAssertEqual(driver.applications.map(\.custom), [true, false])
        XCTAssertEqual(scheduler.pendingCount, 0)
    }
}
