import Foundation

/// What the scanner needs to know about one session folder.
public struct SessionInfo: Equatable {
    public var name: String
    public var endedAt: Date?
    /// Size in bytes of each audio track that still exists.
    public var trackSizes: [Int64]
    public var audioDeleted: Bool
    public var status: TranscriptionStatus?

    public init(name: String, endedAt: Date?, trackSizes: [Int64], audioDeleted: Bool = false,
                status: TranscriptionStatus? = nil) {
        self.name = name
        self.endedAt = endedAt
        self.trackSizes = trackSizes
        self.audioDeleted = audioDeleted
        self.status = status
    }
}

public enum SessionScanner {
    /// A track smaller than this holds no usable audio (a failed start leaves ~500 bytes).
    public static let minTrackBytes: Int64 = 1024

    /// Names of sessions that must be (re)started: finished, with audio, not done, and not currently
    /// being processed by this app launch. `failed` sessions are retried only manually.
    public static func pending(_ sessions: [SessionInfo], currentRunID: String) -> [String] {
        sessions.filter { needsWork($0, currentRunID: currentRunID) }
            .sorted { ($0.endedAt ?? .distantPast) < ($1.endedAt ?? .distantPast) }
            .map(\.name)
    }

    public static func hasUsableAudio(_ session: SessionInfo) -> Bool {
        !session.audioDeleted && session.trackSizes.contains { $0 >= minTrackBytes }
    }

    static func needsWork(_ session: SessionInfo, currentRunID: String) -> Bool {
        guard session.endedAt != nil, hasUsableAudio(session) else { return false }
        guard let status = session.status else { return true }
        switch status.state {
        case .done, .failed: return false
        case .queued, .downloadingModel, .transcribing, .summarizing:
            return status.runID != currentRunID
        }
    }
}
