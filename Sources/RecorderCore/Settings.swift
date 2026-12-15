import Foundation

/// User settings, stored as JSON in UserDefaults by the app.
public struct RecorderSettings: Codable, Equatable {
    /// Where recordings are stored. `nil` means the default folder.
    public var recordingsFolder: URL?
    /// Offer to record when a call is detected.
    public var suggestOnCall: Bool
    /// Audio is deleted this many days after the call (0 = keep forever). Transcripts and summaries stay.
    public var retentionDays: Int
    /// Write `summary.md` with a local language model after transcription.
    public var summarize: Bool

    public init(recordingsFolder: URL? = nil, suggestOnCall: Bool = true,
                retentionDays: Int = RetentionPolicy.defaultDays, summarize: Bool = true) {
        self.recordingsFolder = recordingsFolder
        self.suggestOnCall = suggestOnCall
        self.retentionDays = retentionDays
        self.summarize = summarize
    }

    // Older stored settings lack the newer keys, so decode with defaults instead of failing.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        recordingsFolder = try c.decodeIfPresent(URL.self, forKey: .recordingsFolder)
        suggestOnCall = try c.decodeIfPresent(Bool.self, forKey: .suggestOnCall) ?? true
        retentionDays = try c.decodeIfPresent(Int.self, forKey: .retentionDays) ?? RetentionPolicy.defaultDays
        summarize = try c.decodeIfPresent(Bool.self, forKey: .summarize) ?? true
    }

    public static func defaultFolder(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL {
        home.appendingPathComponent("Movies/MeetingReporter", isDirectory: true)
    }

    public var effectiveFolder: URL {
        recordingsFolder ?? Self.defaultFolder()
    }
}
