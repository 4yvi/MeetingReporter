import AppKit
import RecorderCore

/// Persists settings and the recordings folder (with a security-scoped bookmark for sandbox-safe access).
final class FolderStore {
    private let defaults = UserDefaults.standard
    private let settingsKey = "settings.v1"
    private let bookmarkKey = "folderBookmark.v1"

    func loadSettings() -> RecorderSettings {
        guard let data = defaults.data(forKey: settingsKey),
              let settings = try? JSONDecoder().decode(RecorderSettings.self, from: data) else {
            return RecorderSettings()
        }
        return settings
    }

    func save(_ settings: RecorderSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: settingsKey)
        }
    }

    /// Shows a folder picker; returns the chosen folder or nil.
    @MainActor
    func chooseFolder(current: URL) -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = current
        panel.prompt = L10n.choose
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        if let bookmark = try? url.bookmarkData(options: .withSecurityScope) {
            defaults.set(bookmark, forKey: bookmarkKey)
        }
        return url
    }
}
