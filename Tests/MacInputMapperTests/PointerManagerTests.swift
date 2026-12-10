import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class PointerManagerTests: XCTestCase {
    private final class TestDriver: PointerDriver {
        var applied: Bool?
        var applications: [PointerSettings] = []
        var mouseArrived: (() -> Void)?
        var reconnects = 0

        func refreshConnection() { reconnects += 1 }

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
        XCTAssertEqual(driver.applications, Array(repeating: saved, count: 5))
        scheduler.advance(by: 60)
        XCTAssertEqual(driver.applications, Array(repeating: saved, count: 8))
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

    func testReconnectedMouseIsReappliedUntilTheLateSystemDefault() {
        let driver = TestDriver()
        let scheduler = FakeScheduler()
        let pointer = PointerManager(driver: driver, scheduler: scheduler)
        var saved = PointerSettings()
        saved.custom = true
        saved.acceleration = false
        pointer.update(saved)
        scheduler.advance(by: 60)

        let before = driver.applications.count
        driver.mouseArrived?()
        scheduler.advance(by: 14.9)
        XCTAssertEqual(driver.applications.count, before + 4)
        scheduler.advance(by: 0.2)
        XCTAssertEqual(driver.applications.count, before + 5)
        XCTAssertEqual(driver.applications.last, saved)
        XCTAssertEqual(scheduler.pendingCount, 0)
    }

    func testResumingSessionImmediatelyReopensDriverAndRestartsBoundedRetries() {
        let driver = TestDriver()
        let scheduler = FakeScheduler()
        let pointer = PointerManager(driver: driver, scheduler: scheduler)
        var saved = PointerSettings()
        saved.custom = true
        saved.acceleration = false
        pointer.update(saved)

        scheduler.advance(by: 8)
        let before = driver.applications.count
        pointer.sessionDidResume()
        XCTAssertEqual(driver.reconnects, 1)
        XCTAssertEqual(driver.applications.count, before + 1)
        scheduler.advance(by: 26)
        XCTAssertEqual(driver.reconnects, 3)
        XCTAssertEqual(driver.applications.last, saved)
        XCTAssertEqual(scheduler.pendingCount, 0)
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

    func testAppliedMultiplierRequiresDriverConfirmation() {
        let driver = TestDriver()
        let pointer = PointerManager(driver: driver, scheduler: FakeScheduler())
        var settings = PointerSettings()
        settings.custom = true
        settings.acceleration = false
        settings.speed = 0.75
        pointer.update(settings)
        XCTAssertNil(pointer.appliedMultiplier)
        driver.applied = true
        pointer.sessionDidResume()
        XCTAssertEqual(pointer.appliedMultiplier, 2)
        driver.applied = false
        pointer.sessionDidResume()
        XCTAssertNil(pointer.appliedMultiplier)
        pointer.restore()
        XCTAssertNil(pointer.appliedMultiplier)
    }

    func testAcceleratedTrackingDoesNotClaimAConstantMultiplier() {
        let driver = TestDriver()
        driver.applied = true
        let pointer = PointerManager(driver: driver, scheduler: FakeScheduler())
        var settings = PointerSettings()
        settings.custom = true
        pointer.update(settings)
        XCTAssertNil(pointer.appliedMultiplier)
    }
}
