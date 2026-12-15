import Foundation
import RecorderCore

/// Deletes the audio of old, fully processed recordings. Text results and the manifest stay.
enum RetentionCleaner {
    /// Returns the number of bytes freed.
    @discardableResult
    static func run(root: URL, retentionDays: Int, now: Date = Date()) -> Int64 {
        let folders = SessionStore.sessionFolders(in: root)
        let sessions = folders.map { folder -> RetentionSession in
            let manifest = SessionStore.manifest(in: folder)
            return RetentionSession(name: folder.lastPathComponent, endedAt: manifest?.endedAt,
                                    status: SessionStore.status(in: folder)?.state, hasManifest: manifest != nil,
                                    audioDeleted: manifest?.audioDeletedAt != nil)
        }
        var freed: Int64 = 0
        for name in RetentionPolicy.sessionsToClean(sessions, retentionDays: retentionDays, now: now) {
            let folder = root.appendingPathComponent(name, isDirectory: true)
            for file in RetentionPolicy.audioFiles {
                let url = folder.appendingPathComponent(file)
                let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? nil
                if (try? FileManager.default.removeItem(at: url)) != nil { freed += size ?? 0 }
            }
            if var manifest = SessionStore.manifest(in: folder), let data = try? { () -> Data in
                manifest.audioDeletedAt = now
                return try manifest.encoded()
            }() {
                try? data.write(to: folder.appendingPathComponent(SessionNaming.manifest), options: .atomic)
            }
        }
        return freed
    }
}
