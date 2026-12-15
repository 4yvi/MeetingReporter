import Foundation

/// Bundle identifiers of apps that usually host video calls.
/// Browsers are included because Google Meet and similar run in a tab.
public enum CallApps {
    public static let bundleIDs: Set<String> = [
        "us.zoom.xos",
        "com.microsoft.teams",
        "com.microsoft.teams2",
        "com.tinyspeck.slackmacgap",
        "ru.keepcoder.Telegram",
        "org.telegram.desktop",
        "com.apple.FaceTime",
        "com.cisco.webexmeetingsapp",
        "com.cisco.webex.meetings",
        "com.hnc.Discord",
        "com.skype.skype",
        "com.google.Chrome",
        "com.apple.Safari",
        "org.mozilla.firefox",
        "company.thebrowser.Browser",
        "com.microsoft.edgemac",
        "com.yandex.desktop.yandex-browser"
    ]

    public static func isCallApp(bundleID: String?) -> Bool {
        guard let bundleID = bundleID else { return false }
        return bundleIDs.contains(bundleID)
    }
}
