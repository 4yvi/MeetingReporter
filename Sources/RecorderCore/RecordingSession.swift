import Foundation

/// What started a recording.
public enum RecordingTrigger: String, Codable {
    case manual
    case callDetected
}

/// `manifest.json` stored next to the tracks of one recording.
public struct RecordingManifest: Codable, Equatable {
    public var formatVersion: Int
    public var startedAt: Date
    public var endedAt: Date?
    public var trigger: RecordingTrigger
    /// File names inside the session folder, e.g. `me.m4a`.
    public var tracks: [String]
    /// Set when the retention policy removed the audio files.
    public var audioDeletedAt: Date?

    public init(startedAt: Date, endedAt: Date? = nil, trigger: RecordingTrigger, tracks: [String],
                audioDeletedAt: Date? = nil) {
        self.audioDeletedAt = audioDeletedAt
        self.formatVersion = 1
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.trigger = trigger
        self.tracks = tracks
    }

    public var duration: TimeInterval? {
        endedAt.map { $0.timeIntervalSince(startedAt) }
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> RecordingManifest {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(RecordingManifest.self, from: data)
    }
}
