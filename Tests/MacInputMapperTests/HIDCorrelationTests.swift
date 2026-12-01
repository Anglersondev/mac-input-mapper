import Foundation
import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class HIDCorrelationTests: XCTestCase {
    private let ms: UInt64 = 1_000_000
    private let keyW = Trigger.hid(page: Trigger.keyboardPage, usage: 0x1A) // keycode 13
    private let playPause = Trigger.hid(page: Trigger.consumerPage, usage: 0xCD) // NX_KEYTYPE_PLAY 16
    private let hidBack = Trigger.hid(page: Trigger.consumerPage, usage: 0x224)

    func testSignalsForKnownTriggers() {
        XCTAssertEqual(HIDCorrelation.signal(for: keyW, pressed: true), .key(13))
        XCTAssertEqual(HIDCorrelation.signal(for: playPause, pressed: false), .media(16))
        XCTAssertEqual(HIDCorrelation.signal(for: hidBack, pressed: true), .swipe)
        XCTAssertNil(HIDCorrelation.signal(for: hidBack, pressed: false), "swipe não tem soltura")
        XCTAssertNil(HIDCorrelation.signal(for: .button(3), pressed: true))
        XCTAssertNil(HIDCorrelation.signal(for: .hid(page: 0xFF00, usage: 1), pressed: true))
        XCTAssertNil(HIDCorrelation.signal(for: .hid(page: Trigger.keyboardPage, usage: 0xFFF0), pressed: true))
    }

    /// O requisito mais importante: um teclado comum nunca é bloqueado.
    func testKeyboardEventWithoutMouseReportPassesThrough() {
        var c = HIDCorrelation()
        XCTAssertFalse(c.consume(.key(13), pressed: true, time: 1_000 * ms))
        XCTAssertFalse(c.consume(.key(13), pressed: false, time: 1_010 * ms))
        XCTAssertFalse(c.consume(.media(16), pressed: true, time: 1_020 * ms))
        XCTAssertFalse(c.consume(.swipe, pressed: true, time: 1_030 * ms))
    }

    func testMatchingEventWithinToleranceIsBlockedOnce() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        XCTAssertTrue(c.consume(.key(13), pressed: true, time: 1_005 * ms))
        XCTAssertFalse(c.consume(.key(13), pressed: true, time: 1_006 * ms), "cada relatório bloqueia um evento só")
    }

    func testQuartzEventMayArriveBeforeTheHIDReport() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        XCTAssertTrue(c.consume(.key(13), pressed: true, time: 990 * ms))
    }

    func testEventOutsideToleranceIsNotBlocked() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        XCTAssertFalse(c.consume(.key(13), pressed: true, time: 1_013 * ms))
        XCTAssertFalse(c.consume(.key(13), pressed: true, time: 987 * ms))
    }

    func testPhaseAndCodeMustMatch() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        XCTAssertFalse(c.consume(.key(13), pressed: false, time: 1_000 * ms), "soltura não casa com aperto")
        XCTAssertFalse(c.consume(.key(12), pressed: true, time: 1_000 * ms), "outra tecla passa")
        XCTAssertFalse(c.consume(.media(16), pressed: true, time: 1_000 * ms))
        XCTAssertTrue(c.consume(.key(13), pressed: true, time: 1_000 * ms))
    }

    func testAutorepeatIsBlockedOnlyWhileMouseHoldsTheKey() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        XCTAssertTrue(c.consume(.key(13), pressed: true, time: 1_001 * ms))
        XCTAssertTrue(c.consume(.key(13), pressed: true, isRepeat: true, time: 1_500 * ms), "repetição automática do botão do mouse")
        XCTAssertFalse(c.consume(.key(13), pressed: true, isRepeat: false, time: 1_500 * ms), "aperto novo de um teclado de verdade")
        c.record(keyW, pressed: false, time: 1_600 * ms)
        XCTAssertTrue(c.consume(.key(13), pressed: false, time: 1_601 * ms))
        XCTAssertFalse(c.consume(.key(13), pressed: true, isRepeat: true, time: 1_700 * ms), "depois de soltar, a repetição é do teclado")
    }

    func testHeldCountSupportsTwoDevices() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        c.record(keyW, pressed: true, time: 1_001 * ms)
        c.record(keyW, pressed: false, time: 1_100 * ms)
        XCTAssertTrue(c.consume(.key(13), pressed: true, isRepeat: true, time: 2_000 * ms), "o outro mouse ainda segura")
        c.record(keyW, pressed: false, time: 2_100 * ms)
        XCTAssertFalse(c.consume(.key(13), pressed: true, isRepeat: true, time: 3_000 * ms))
    }

    func testForgetReleasesKeyOfRemovedDevice() {
        var c = HIDCorrelation()
        c.record(playPause, pressed: true, time: 1_000 * ms)
        c.forget(playPause)
        XCTAssertFalse(c.consume(.media(16), pressed: true, isRepeat: true, time: 2_000 * ms))
    }

    func testOldReportsExpire() {
        var c = HIDCorrelation()
        c.record(keyW, pressed: true, time: 1_000 * ms)
        c.record(playPause, pressed: true, time: 2_000 * ms) // limpa o que já passou da janela
        XCTAssertFalse(c.consume(.key(13), pressed: true, time: 1_000 * ms))
        XCTAssertTrue(c.consume(.media(16), pressed: true, time: 2_000 * ms))
    }

    func testPendingListIsBounded() {
        var c = HIDCorrelation()
        for i in 0 ..< 100 { c.record(keyW, pressed: i % 2 == 0, time: 1_000 * ms) }
        var blocked = 0
        while c.consume(.key(13), pressed: true, time: 1_000 * ms) || c.consume(.key(13), pressed: false, time: 1_000 * ms) {
            blocked += 1
        }
        XCTAssertLessThanOrEqual(blocked, 32, "uma rajada de relatórios não cresce sem limite")
        XCTAssertGreaterThan(blocked, 0)
    }

    func testSwipeHasNoHeldState() {
        var c = HIDCorrelation()
        c.record(hidBack, pressed: true, time: 1_000 * ms)
        c.record(hidBack, pressed: false, time: 1_050 * ms) // sem sinal na soltura
        XCTAssertTrue(c.consume(.swipe, pressed: true, time: 1_002 * ms))
        XCTAssertFalse(c.consume(.swipe, pressed: true, isRepeat: true, time: 1_100 * ms))
    }
}

final class HostTimeTests: XCTestCase {
    func testIntelTimebaseIsIdentity() {
        XCTAssertEqual(HostTime.nanoseconds(fromTicks: 123_456_789, numer: 1, denom: 1), 123_456_789)
    }

    func testAppleSiliconTimebase() {
        // 24 MHz: 125/3 ns por tick.
        XCTAssertEqual(HostTime.nanoseconds(fromTicks: 24_000_000, numer: 125, denom: 3), 1_000_000_000)
        XCTAssertEqual(HostTime.nanoseconds(fromTicks: 3, numer: 125, denom: 3), 125)
    }

    func testConversionDoesNotOverflow() {
        // ticks × 125 passa de 64 bits; a conta em 128 bits dá o valor exato.
        XCTAssertEqual(HostTime.nanoseconds(fromTicks: 1 << 58, numer: 125, denom: 3), 12_009_599_006_321_322_666)
        // Resultado que não cabe em 64 bits satura em vez de travar o Helper.
        XCTAssertEqual(HostTime.nanoseconds(fromTicks: 1 << 62, numer: 125, denom: 3), UInt64.max)
        XCTAssertEqual(HostTime.nanoseconds(fromTicks: .max, numer: 125, denom: 3), UInt64.max)
    }

    func testEventTimestampInNanosecondsIsKept() {
        let nowTicks: UInt64 = 24_000_000 * 3_600 // 1 h de uptime
        let nowNanos = HostTime.nanoseconds(fromTicks: nowTicks, numer: 125, denom: 3)
        let event = nowNanos - 5_000_000
        XCTAssertEqual(HostTime.eventNanoseconds(event, nowTicks: nowTicks, numer: 125, denom: 3), event)
    }

    func testEventTimestampInTicksIsConverted() {
        let nowTicks: UInt64 = 24_000_000 * 3_600
        let eventTicks = nowTicks - 120_000 // 5 ms antes
        let expected = HostTime.nanoseconds(fromTicks: eventTicks, numer: 125, denom: 3)
        XCTAssertEqual(HostTime.eventNanoseconds(eventTicks, nowTicks: nowTicks, numer: 125, denom: 3), expected)
    }

    func testMissingTimestampUsesNow() {
        let nowTicks: UInt64 = 24_000_000 * 60
        XCTAssertEqual(HostTime.eventNanoseconds(0, nowTicks: nowTicks, numer: 125, denom: 3),
                       HostTime.nanoseconds(fromTicks: nowTicks, numer: 125, denom: 3))
    }

    func testRealClockIsConsistent() {
        let a = HostTime.nanoseconds(fromTicks: mach_absolute_time())
        let b = HostTime.nanoseconds(fromTicks: mach_absolute_time())
        XCTAssertGreaterThanOrEqual(b, a)
    }
}
