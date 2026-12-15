import Foundation

/// Names of session folders and track files.
public enum SessionNaming {
    public static let micTrack = "me.m4a"
    public static let systemTrack = "others.m4a"
    public static let manifest = "manifest.json"

    /// `YYYY-MM-DD_HH-mm-ss` in the given time zone.
    public static func folderName(for date: Date, timeZone: TimeZone = .current) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return String(format: "%04d-%02d-%02d_%02d-%02d-%02d",
                      c.year ?? 0, c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0, c.second ?? 0)
    }

    /// Returns `name` or `name-2`, `name-3`, ... so an existing recording is never overwritten.
    public static func uniqueName(_ name: String, existing: Set<String>) -> String {
        guard existing.contains(name) else { return name }
        var n = 2
        while existing.contains("\(name)-\(n)") { n += 1 }
        return "\(name)-\(n)"
    }
}
