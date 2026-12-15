import Foundation
import RecorderCore

/// One recording shown in the menu.
struct SessionRow: Identifiable, Equatable {
    var id: String { name }
    let name: String
    let folder: URL
    let startedAt: Date?
    let duration: TimeInterval?
    var status: TranscriptionStatus?
    let hasTranscript: Bool
    let hasSummary: Bool
    let audioDeleted: Bool

    var transcriptURL: URL { folder.appendingPathComponent("transcript.md") }
    var summaryURL: URL { folder.appendingPathComponent("summary.md") }
}

/// Reads and writes the per-session files. All methods are safe to call from any thread.
enum SessionStore {
    static let transcriptFile = "transcript.md"
    static let summaryFile = "summary.md"

    static func sessionFolders(in root: URL) -> [URL] {
        let items = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        return items.filter { RetentionPolicy.isSessionFolderName($0.lastPathComponent) }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    static func manifest(in folder: URL) -> RecordingManifest? {
        (try? Data(contentsOf: folder.appendingPathComponent(SessionNaming.manifest))).flatMap { try? RecordingManifest.decode($0) }
    }

    static func status(in folder: URL) -> TranscriptionStatus? {
        (try? Data(contentsOf: folder.appendingPathComponent(TranscriptionStatus.fileName))).flatMap { try? TranscriptionStatus.decode($0) }
    }

    static func write(_ status: TranscriptionStatus, in folder: URL) {
        if let data = try? status.encoded() {
            try? data.write(to: folder.appendingPathComponent(TranscriptionStatus.fileName), options: .atomic)
        }
    }

    static func trackSizes(in folder: URL) -> [Int64] {
        RetentionPolicy.audioFiles.compactMap { name in
            let path = folder.appendingPathComponent(name).path
            return (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? Int64) ?? nil
        }
    }

    static func info(for folder: URL) -> SessionInfo {
        let manifest = manifest(in: folder)
        return SessionInfo(name: folder.lastPathComponent, endedAt: manifest?.endedAt, trackSizes: trackSizes(in: folder),
                           audioDeleted: manifest?.audioDeletedAt != nil, status: status(in: folder))
    }

    static func rows(in root: URL, limit: Int = 5) -> [SessionRow] {
        sessionFolders(in: root).compactMap { folder -> SessionRow? in
            guard let manifest = manifest(in: folder), manifest.endedAt != nil else { return nil }
            let fm = FileManager.default
            return SessionRow(name: folder.lastPathComponent, folder: folder, startedAt: manifest.startedAt,
                              duration: manifest.duration, status: status(in: folder),
                              hasTranscript: fm.fileExists(atPath: folder.appendingPathComponent(transcriptFile).path),
                              hasSummary: fm.fileExists(atPath: folder.appendingPathComponent(summaryFile).path),
                              audioDeleted: manifest.audioDeletedAt != nil)
        }.prefix(limit).map { $0 }
    }
}
