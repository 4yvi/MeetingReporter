import XCTest
@testable import RecorderCore

final class PipelineTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_797_345_005)

    // MARK: status

    func testStatusRoundTripAndPercent() throws {
        let s = TranscriptionStatus(state: .summarizing, progress: 50, updatedAt: t0, runID: "r1")
        XCTAssertEqual(try TranscriptionStatus.decode(s.encoded()), s)
        XCTAssertEqual(s.overallPercent, 90)
        XCTAssertEqual(TranscriptionStatus(state: .transcribing, progress: 50).overallPercent, 40)
        XCTAssertEqual(TranscriptionStatus(state: .done).overallPercent, 100)
        XCTAssertEqual(TranscriptionStatus(state: .transcribing, progress: 500).progress, 100)
    }

    // MARK: scanner

    private func session(_ name: String, ended: Bool = true, sizes: [Int64] = [5000, 5000], deleted: Bool = false,
                         status: TranscriptionStatus? = nil) -> SessionInfo {
        SessionInfo(name: name, endedAt: ended ? t0 : nil, trackSizes: sizes, audioDeleted: deleted, status: status)
    }

    func testScannerPicksNewFinishedSessions() {
        let all = [session("a"), session("b", ended: false), session("c", sizes: [557]),
                   session("d", deleted: true), session("e", status: TranscriptionStatus(state: .done)),
                   session("f", status: TranscriptionStatus(state: .failed))]
        XCTAssertEqual(SessionScanner.pending(all, currentRunID: "now"), ["a"])
    }

    func testScannerResumesInterruptedWork() {
        let old = TranscriptionStatus(state: .transcribing, progress: 40, runID: "previous")
        let mine = TranscriptionStatus(state: .transcribing, progress: 40, runID: "now")
        let all = [session("old", status: old), session("mine", status: mine)]
        XCTAssertEqual(SessionScanner.pending(all, currentRunID: "now"), ["old"])
    }

    func testScannerKeepsOneGoodTrack() {
        XCTAssertEqual(SessionScanner.pending([session("a", sizes: [100, 9000])], currentRunID: "x"), ["a"])
    }

    // MARK: merger

    func testMergeOrdersAndJoins() {
        let segs = [
            TranscriptSegment(start: 10, end: 12, text: "Привет", speaker: .others),
            TranscriptSegment(start: 1, end: 3, text: "Здравствуйте", speaker: .me),
            TranscriptSegment(start: 12.5, end: 14, text: "как дела", speaker: .others),
            TranscriptSegment(start: 20, end: 21, text: "[BLANK_AUDIO]", speaker: .me),
            TranscriptSegment(start: 22, end: 23, text: "  ", speaker: .me)
        ]
        let merged = TranscriptMerger.merge(segs)
        XCTAssertEqual(merged.map(\.text), ["Здравствуйте", "Привет как дела"])
        XCTAssertEqual(merged[1].end, 14)
    }

    func testMergeDoesNotJoinAcrossSpeakersOrLongGaps() {
        let segs = [
            TranscriptSegment(start: 0, end: 1, text: "a", speaker: .me),
            TranscriptSegment(start: 2, end: 3, text: "b", speaker: .others),
            TranscriptSegment(start: 3.5, end: 4, text: "c", speaker: .me),
            TranscriptSegment(start: 30, end: 31, text: "d", speaker: .me)
        ]
        XCTAssertEqual(TranscriptMerger.merge(segs).count, 4)
    }

    func testTimestampsAndLines() {
        XCTAssertEqual(TranscriptMerger.timestamp(75), "01:15")
        XCTAssertEqual(TranscriptMerger.timestamp(3725), "1:02:05")
        let header = TranscriptHeader(title: "Встреча", startedAt: t0, duration: 90, language: "ru", model: "m")
        let lines = TranscriptMerger.lines([TranscriptSegment(start: 12, end: 14, text: "Текст", speaker: .me),
                                            TranscriptSegment(start: 15, end: 16, text: "Ответ", speaker: .others)],
                                           header: header)
        XCTAssertEqual(lines, ["[00:12] Я: Текст", "[00:15] Собеседники: Ответ"])
        XCTAssertTrue(TranscriptMerger.markdown([], header: header).hasPrefix("# Встреча"))
    }

    func testHallucinationsAreDropped() {
        let segs = [TranscriptSegment(start: 0, end: 1, text: " Thank you.", speaker: .others),
                    TranscriptSegment(start: 2, end: 3, text: "Спасибо за просмотр!", speaker: .others),
                    TranscriptSegment(start: 4, end: 6, text: "Спасибо, всё понятно", speaker: .me)]
        XCTAssertEqual(TranscriptMerger.merge(segs).map(\.text), ["Спасибо, всё понятно"])
    }

    // MARK: chunker

    func testChunkerRespectsLimitAndKeepsLines() {
        let lines = ["aaaa", "bbbb", "cccc", "dddd"]
        XCTAssertEqual(TranscriptChunker.chunk(lines, maxChars: 9), ["aaaa\nbbbb", "cccc\ndddd"])
        XCTAssertEqual(TranscriptChunker.chunk(lines, maxChars: 100), ["aaaa\nbbbb\ncccc\ndddd"])
        XCTAssertEqual(TranscriptChunker.chunk([], maxChars: 10), [])
    }

    func testChunkerSplitsOversizedLine() {
        XCTAssertEqual(TranscriptChunker.chunk(["abcdefghij"], maxChars: 4), ["abcd", "efgh", "ij"])
    }

    func testSummaryProgress() {
        XCTAssertEqual(TranscriptChunker.summaryProgress(done: 3, total: 6), 50)
        XCTAssertEqual(TranscriptChunker.summaryProgress(done: 0, total: 0), 0)
    }

    // MARK: prompts and models

    func testPromptsContainSectionsAndText() {
        let p = SummaryPrompt.single(transcript: "[00:01] Я: тест")
        for section in SummaryPrompt.sections { XCTAssertTrue(p.contains("## \(section)"), section) }
        XCTAssertTrue(p.contains("[00:01] Я: тест"))
        XCTAssertTrue(SummaryPrompt.merge(notes: ["x", "y"]).contains("Заметки по части 2"))
    }

    func testModelCatalog() {
        XCTAssertTrue(ModelCatalog.looksComplete(actualBytes: 600_000_000, spec: ModelCatalog.whisper))
        XCTAssertFalse(ModelCatalog.looksComplete(actualBytes: 100_000_000, spec: ModelCatalog.whisper))
        XCTAssertEqual(ModelCatalog.whisper.url.host, "huggingface.co")
    }

    // MARK: retention

    func testRetentionDeletesOnlyOldFinishedSessions() {
        let day: TimeInterval = 86_400
        let now = t0.addingTimeInterval(100 * day)
        func s(_ name: String, ageDays: Double, status: TranscriptionState? = .done, manifest: Bool = true,
               deleted: Bool = false) -> RetentionSession {
            RetentionSession(name: name, endedAt: now.addingTimeInterval(-ageDays * day), status: status,
                             hasManifest: manifest, audioDeleted: deleted)
        }
        let sessions = [
            s("2026-01-01_10-00-00", ageDays: 40),
            s("2026-01-02_10-00-00", ageDays: 5),
            s("2026-01-03_10-00-00", ageDays: 40, status: .failed),
            s("2026-01-04_10-00-00", ageDays: 40, status: nil),
            s("2026-01-05_10-00-00", ageDays: 40, manifest: false),
            s("2026-01-06_10-00-00", ageDays: 40, deleted: true),
            s("2026-01-07_10-00-00-2", ageDays: 31),
            s("random-folder", ageDays: 400)
        ]
        XCTAssertEqual(RetentionPolicy.sessionsToClean(sessions, retentionDays: 30, now: now),
                       ["2026-01-01_10-00-00", "2026-01-07_10-00-00-2"])
        XCTAssertEqual(RetentionPolicy.sessionsToClean(sessions, retentionDays: 0, now: now), [])
        XCTAssertEqual(RetentionPolicy.sessionsToClean(sessions, retentionDays: 7, now: now).count, 2)
    }

    func testSessionFolderNames() {
        XCTAssertTrue(RetentionPolicy.isSessionFolderName("2026-12-15_14-30-05"))
        XCTAssertTrue(RetentionPolicy.isSessionFolderName("2026-12-15_14-30-05-3"))
        XCTAssertFalse(RetentionPolicy.isSessionFolderName("Documents"))
        XCTAssertFalse(RetentionPolicy.isSessionFolderName("2026-12-15_14-30-05/../x"))
    }

    func testOldSettingsDecodeWithDefaults() throws {
        let old = #"{"recordingsFolder":"file:\/\/\/tmp\/x\/","suggestOnCall":false}"#.data(using: .utf8)!
        let s = try JSONDecoder().decode(RecorderSettings.self, from: old)
        XCTAssertFalse(s.suggestOnCall)
        XCTAssertEqual(s.retentionDays, 30)
        XCTAssertTrue(s.summarize)
    }

    func testOldManifestDecodes() throws {
        let json = #"{"formatVersion":1,"startedAt":"2026-12-15T12:15:20Z","tracks":["me.m4a"],"trigger":"manual"}"#
        let m = try RecordingManifest.decode(json.data(using: .utf8)!)
        XCTAssertNil(m.audioDeletedAt)
    }
}
