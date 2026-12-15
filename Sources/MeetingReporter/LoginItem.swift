import Foundation
import ServiceManagement

/// Launch at login via SMAppService (macOS 13+). Works for the app bundle, not for `swift run`.
enum LoginItem {
    private static let configuredKey = "loginItemConfigured.v1"

    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    @discardableResult
    static func set(_ enabled: Bool) -> Bool {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return true
        } catch {
            NSLog("MeetingReporter: login item change failed: \(error)")
            return false
        }
    }

    /// Enables launch at login once, on the very first run. After that the user's choice wins.
    static func enableOnFirstRun() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: configuredKey) else { return }
        defaults.set(true, forKey: configuredKey)
        set(true)
    }
}
