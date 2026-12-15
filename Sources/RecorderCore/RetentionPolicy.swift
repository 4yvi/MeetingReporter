import Foundation

public struct RetentionSession: Equatable {
    public var name: String
    public var endedAt: Date?
    public var status: TranscriptionState?
    public var hasManifest: Bool
    public var audioDeleted: Bool

    public init(name: String, endedAt: Date?, status: TranscriptionState?, hasManifest: Bool, audioDeleted: Bool = false) {
        self.name = name
        self.endedAt = endedAt
        self.status = status
        self.hasManifest = hasManifest
        self.audioDeleted = audioDeleted
    }
}

/// Decides which recordings' audio may be deleted. Text results are never deleted.
public enum RetentionPolicy {
    public static let defaultDays = 30
    public static let choices = [7, 14, 30, 60, 90, 0]   // 0 = keep forever
    public static let audioFiles = [SessionNaming.micTrack, SessionNaming.systemTrack]

    /// `YYYY-MM-DD_HH-mm-ss` optionally followed by `-N`.
    public static func isSessionFolderName(_ name: String) -> Bool {
        name.range(of: #"^\d{4}-\d{2}-\d{2}_\d{2}-\d{2}-\d{2}(-\d+)?$"#, options: .regularExpression) != nil
    }

    /// Sessions whose audio should be deleted: older than the retention period AND fully processed.
    /// Anything unprocessed (failed, queued, no transcript yet) is kept whatever the period.
    public static func sessionsToClean(_ sessions: [RetentionSession], retentionDays: Int, now: Date) -> [String] {
        guard retentionDays > 0 else { return [] }
        let limit = TimeInterval(retentionDays) * 86_400
        return sessions.filter { s in
            guard isSessionFolderName(s.name), s.hasManifest, !s.audioDeleted,
                  s.status == .done, let ended = s.endedAt else { return false }
            return now.timeIntervalSince(ended) > limit
        }.map(\.name)
    }
}
