import Foundation

/// Stages of post-processing one recording.
public enum TranscriptionState: String, Codable {
    case queued
    case downloadingModel
    case transcribing
    case summarizing
    case done
    case failed
}

/// Stored as `transcription.json` in the session folder.
public struct TranscriptionStatus: Codable, Equatable {
    public var state: TranscriptionState
    /// Progress of the current stage, 0...100.
    public var progress: Int
    public var updatedAt: Date
    public var error: String?
    /// Identifies the app launch that works on this session. A different value means the work was interrupted.
    public var runID: String?

    public init(state: TranscriptionState, progress: Int = 0, updatedAt: Date = Date(),
                error: String? = nil, runID: String? = nil) {
        self.state = state
        self.progress = min(100, max(0, progress))
        self.updatedAt = updatedAt
        self.error = error
        self.runID = runID
    }

    public static let fileName = "transcription.json"

    /// Overall progress for a tooltip: transcription is 0...80, summary 80...100.
    public var overallPercent: Int {
        switch state {
        case .queued, .downloadingModel: return 0
        case .transcribing: return progress * 80 / 100
        case .summarizing: return 80 + progress * 20 / 100
        case .done: return 100
        case .failed: return progress
        }
    }

    public var isActive: Bool {
        switch state {
        case .queued, .downloadingModel, .transcribing, .summarizing: return true
        case .done, .failed: return false
        }
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }

    public static func decode(_ data: Data) throws -> TranscriptionStatus {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(TranscriptionStatus.self, from: data)
    }
}
