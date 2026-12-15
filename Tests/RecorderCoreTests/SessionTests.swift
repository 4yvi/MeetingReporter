import XCTest
@testable import RecorderCore

final class SessionTests: XCTestCase {
    func testFolderNameFormat() {
        let utc = TimeZone(identifier: "UTC")!
        // 2026-12-15 14:30:05 UTC
        let date = Date(timeIntervalSince1970: 1_797_345_005)
        XCTAssertEqual(SessionNaming.folderName(for: date, timeZone: utc), "2026-12-15_14-30-05")
    }

    func testFolderNameRespectsTimeZone() {
        let msk = TimeZone(secondsFromGMT: 3 * 3600)!
        let date = Date(timeIntervalSince1970: 1_797_345_005)
        XCTAssertEqual(SessionNaming.folderName(for: date, timeZone: msk), "2026-12-15_17-30-05")
    }

    func testUniqueNameNeverOverwrites() {
        XCTAssertEqual(SessionNaming.uniqueName("a", existing: []), "a")
        XCTAssertEqual(SessionNaming.uniqueName("a", existing: ["a"]), "a-2")
        XCTAssertEqual(SessionNaming.uniqueName("a", existing: ["a", "a-2"]), "a-3")
    }

    func testManifestRoundTrip() throws {
        let start = Date(timeIntervalSince1970: 1_797_345_005)
        let manifest = RecordingManifest(startedAt: start, endedAt: start.addingTimeInterval(90),
                                         trigger: .callDetected, tracks: [SessionNaming.micTrack, SessionNaming.systemTrack])
        let decoded = try RecordingManifest.decode(manifest.encoded())
        XCTAssertEqual(decoded, manifest)
        XCTAssertEqual(decoded.duration, 90)
    }

    func testSettingsDefaultsAndCodable() throws {
        let s = RecorderSettings()
        XCTAssertTrue(s.suggestOnCall)
        XCTAssertTrue(s.effectiveFolder.path.hasSuffix("Movies/MeetingReporter"))
        let custom = RecorderSettings(recordingsFolder: URL(fileURLWithPath: "/tmp/rec"), suggestOnCall: false)
        let back = try JSONDecoder().decode(RecorderSettings.self, from: JSONEncoder().encode(custom))
        XCTAssertEqual(back, custom)
        XCTAssertEqual(back.effectiveFolder.path, "/tmp/rec")
    }
}
