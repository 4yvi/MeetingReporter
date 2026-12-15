import Foundation

/// User settings, stored as JSON in UserDefaults by the app.
public struct RecorderSettings: Codable, Equatable {
    /// Where recordings are stored. `nil` means the default folder.
    public var recordingsFolder: URL?
    /// Offer to record when a call is detected.
    public var suggestOnCall: Bool

    public init(recordingsFolder: URL? = nil, suggestOnCall: Bool = true) {
        self.recordingsFolder = recordingsFolder
        self.suggestOnCall = suggestOnCall
    }

    public static func defaultFolder(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL {
        home.appendingPathComponent("Movies/MeetingReporter", isDirectory: true)
    }

    public var effectiveFolder: URL {
        recordingsFolder ?? Self.defaultFolder()
    }
}
