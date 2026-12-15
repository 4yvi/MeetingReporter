import XCTest
@testable import RecorderCore

final class MeetingDetectorTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_000)

    func testCallStartsOnlyAfterDebounce() {
        var d = MeetingDetector(startDelay: 3, endDelay: 10)
        XCTAssertNil(d.update(micActive: true, callAppRunning: true, now: t0))
        XCTAssertNil(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(2)))
        XCTAssertEqual(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(3)), .callStarted)
        XCTAssertTrue(d.inCall)
    }

    func testStartEventFiresOnce() {
        var d = MeetingDetector(startDelay: 0, endDelay: 10)
        XCTAssertEqual(d.update(micActive: true, callAppRunning: true, now: t0), .callStarted)
        XCTAssertNil(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(1)))
    }

    func testNeedsBothSignals() {
        var d = MeetingDetector(startDelay: 0, endDelay: 10)
        XCTAssertNil(d.update(micActive: true, callAppRunning: false, now: t0))
        XCTAssertNil(d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(5)))
        XCTAssertFalse(d.inCall)
    }

    func testShortBlipResetsCandidate() {
        var d = MeetingDetector(startDelay: 3, endDelay: 10)
        _ = d.update(micActive: true, callAppRunning: true, now: t0)
        _ = d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(2))
        XCTAssertNil(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(4)))
        XCTAssertNil(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(6)))
        XCTAssertEqual(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(7)), .callStarted)
    }

    func testCallEndsAfterIdleDelay() {
        var d = MeetingDetector(startDelay: 0, endDelay: 10)
        _ = d.update(micActive: true, callAppRunning: true, now: t0)
        XCTAssertNil(d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(1)))
        XCTAssertNil(d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(10)))
        XCTAssertEqual(d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(11)), .callEnded)
        XCTAssertFalse(d.inCall)
    }

    func testShortPauseDoesNotEndCall() {
        var d = MeetingDetector(startDelay: 0, endDelay: 10)
        _ = d.update(micActive: true, callAppRunning: true, now: t0)
        _ = d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(1))
        XCTAssertNil(d.update(micActive: true, callAppRunning: true, now: t0.addingTimeInterval(5)))
        XCTAssertNil(d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(8)))
        XCTAssertNil(d.update(micActive: false, callAppRunning: true, now: t0.addingTimeInterval(15)))
        XCTAssertTrue(d.inCall)
    }

    func testCallAppRecognition() {
        XCTAssertTrue(CallApps.isCallApp(bundleID: "us.zoom.xos"))
        XCTAssertFalse(CallApps.isCallApp(bundleID: "com.apple.finder"))
        XCTAssertFalse(CallApps.isCallApp(bundleID: nil))
    }
}
