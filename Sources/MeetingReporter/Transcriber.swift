import Foundation
import RecorderCore

/// Post-processing queue: transcript (whisper.cpp) and then summary (local LLM), one session at a time.
@MainActor
final class Transcriber {
    let runID = UUID().uuidString
    /// Live statuses of sessions handled by this app launch (the files on disk lag behind by up to a second).
    private(set) var live: [String: TranscriptionStatus] = [:]
    var onChange: (() -> Void)?
    var onFinished: ((URL, Bool) -> Void)?
    var settings: () -> RecorderSettings = { RecorderSettings() }

    private var queue: [URL] = []
    private var running = false

    func isBusy(_ name: String) -> Bool { live[name]?.isActive == true }
    var isProcessing: Bool { live.values.contains { $0.isActive } }

    func enqueue(_ folder: URL) {
        let name = folder.lastPathComponent
        guard !isBusy(name) else { return }
        set(folder, TranscriptionStatus(state: .queued, runID: runID))
        queue.append(folder)
        pump()
    }

    private func pump() {
        guard !running, !queue.isEmpty else { return }
        running = true
        let folder = queue.removeFirst()
        Task {
            await process(folder)
            running = false
            pump()
        }
    }

    private func set(_ folder: URL, _ status: TranscriptionStatus) {
        live[folder.lastPathComponent] = status
        SessionStore.write(status, in: folder)
        onChange?()
    }

    private func update(_ folder: URL, _ state: TranscriptionState, _ progress: Int, error: String? = nil) {
        var status = live[folder.lastPathComponent] ?? TranscriptionStatus(state: state, runID: runID)
        guard status.state != state || status.progress != progress || error != nil else { return }
        status.state = state
        status.progress = min(100, max(0, progress))
        status.updatedAt = Date()
        status.error = error
        set(folder, status)
    }

    // MARK: pipeline

    private func process(_ folder: URL) async {
        let fm = FileManager.default
        do {
            let manifest = SessionStore.manifest(in: folder)
            let transcriptURL = folder.appendingPathComponent(SessionStore.transcriptFile)
            var lines: [String] = []

            if fm.fileExists(atPath: transcriptURL.path) {
                lines = (try? String(contentsOf: transcriptURL))?.components(separatedBy: "\n")
                    .filter { $0.hasPrefix("[") } ?? []
            } else {
                lines = try await transcribe(folder, manifest: manifest)
            }

            let summaryURL = folder.appendingPathComponent(SessionStore.summaryFile)
            if settings().summarize, !lines.isEmpty, !fm.fileExists(atPath: summaryURL.path) {
                try await summarize(folder, lines: lines, manifest: manifest)
            }
            update(folder, .done, 100)
            onFinished?(folder, true)
        } catch {
            update(folder, .failed, live[folder.lastPathComponent]?.progress ?? 0, error: error.localizedDescription)
            onFinished?(folder, false)
        }
    }

    private func transcribe(_ folder: URL, manifest: RecordingManifest?) async throws -> [String] {
        guard WhisperEngine.isAvailable else { throw WhisperEngine.EngineError.unavailable }
        update(folder, .downloadingModel, 0)
        let modelURL = try await ModelDownloader().ensure(ModelCatalog.whisper) { [weak self] percent in
            Task { @MainActor in self?.update(folder, .downloadingModel, percent) }
        }
        update(folder, .transcribing, 0)

        let tracks: [(file: String, speaker: Speaker)] = [(SessionNaming.micTrack, .me), (SessionNaming.systemTrack, .others)]
            .filter { track in
                let size = (try? FileManager.default.attributesOfItem(atPath: folder.appendingPathComponent(track.file).path)[.size] as? Int64) ?? nil
                return (size ?? 0) >= SessionScanner.minTrackBytes
            }
        guard !tracks.isEmpty else { throw TranscriberError.noAudio }

        let owner = self
        let (segments, language) = try await Task.detached(priority: .utility) { () -> ([TranscriptSegment], String?) in
            var all: [TranscriptSegment] = []
            var language: String?
            for (index, track) in tracks.enumerated() {
                let samples = try AudioLoader.load16kMono(url: folder.appendingPathComponent(track.file))
                var last = -1
                let result = try WhisperEngine.transcribe(samples: samples, modelPath: modelURL.path) { percent in
                    let overall = (index * 100 + percent) / tracks.count
                    guard overall != last else { return }
                    last = overall
                    Task { @MainActor in owner.update(folder, .transcribing, overall) }
                }
                language = language ?? result.language
                all += result.segments.map { TranscriptSegment(start: $0.start, end: $0.end, text: $0.text, speaker: track.speaker) }
            }
            return (all, language)
        }.value

        let merged = TranscriptMerger.merge(segments)
        let header = Self.header(for: manifest, folder: folder, language: language)
        let markdown = merged.isEmpty
            ? TranscriptMerger.markdown([], header: header) + "\n\(L10n.noSpeech)\n"
            : TranscriptMerger.markdown(merged, header: header)
        try markdown.write(to: folder.appendingPathComponent(SessionStore.transcriptFile), atomically: true, encoding: .utf8)
        return TranscriptMerger.lines(merged, header: header)
    }

    private func summarize(_ folder: URL, lines: [String], manifest: RecordingManifest?) async throws {
        guard LlamaServer.isAvailable else { throw LlamaServer.ServerError.binaryMissing }
        update(folder, .downloadingModel, 0)
        let modelURL = try await ModelDownloader().ensure(ModelCatalog.summarizer) { [weak self] percent in
            Task { @MainActor in self?.update(folder, .downloadingModel, percent) }
        }
        update(folder, .summarizing, 0)

        let server = LlamaServer()
        try await server.start(modelPath: modelURL.path)
        defer { server.stop() }

        let text = lines.joined(separator: "\n")
        let body: String
        if text.count <= 24_000 {
            body = try await server.complete(system: SummaryPrompt.system, user: SummaryPrompt.single(transcript: text))
        } else {
            let chunks = TranscriptChunker.chunk(lines)
            var notes: [String] = []
            for (index, chunk) in chunks.enumerated() {
                notes.append(try await server.complete(system: SummaryPrompt.system,
                                                       user: SummaryPrompt.chunk(chunk, index: index + 1, total: chunks.count),
                                                       maxTokens: 1_200))
                update(folder, .summarizing, TranscriptChunker.summaryProgress(done: index + 1, total: chunks.count + 1))
            }
            body = try await server.complete(system: SummaryPrompt.system, user: SummaryPrompt.merge(notes: notes))
        }
        let header = Self.header(for: manifest, folder: folder, language: nil)
        let title = "# \(L10n.summaryTitle) \(SessionNaming.folderName(for: header.startedAt))\n\n"
        let footer = "\n\n---\n*\(L10n.summaryFooter) \(ModelCatalog.summarizer.id)*\n"
        try (title + body + footer).write(to: folder.appendingPathComponent(SessionStore.summaryFile),
                                          atomically: true, encoding: .utf8)
    }

    private static func header(for manifest: RecordingManifest?, folder: URL, language: String?) -> TranscriptHeader {
        TranscriptHeader(title: L10n.transcriptTitle, startedAt: manifest?.startedAt ?? Date(),
                         duration: manifest?.duration, language: language, model: ModelCatalog.whisper.id,
                         meLabel: L10n.me, othersLabel: L10n.others)
    }

    enum TranscriberError: LocalizedError {
        case noAudio
        var errorDescription: String? { L10n.noAudio }
    }
}
