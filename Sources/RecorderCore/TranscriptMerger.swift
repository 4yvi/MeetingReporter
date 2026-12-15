import Foundation

public enum Speaker: String, Codable {
    case me
    case others
}

public struct TranscriptSegment: Codable, Equatable {
    public var start: TimeInterval
    public var end: TimeInterval
    public var text: String
    public var speaker: Speaker

    public init(start: TimeInterval, end: TimeInterval, text: String, speaker: Speaker) {
        self.start = start
        self.end = end
        self.text = text
        self.speaker = speaker
    }
}

public struct TranscriptHeader {
    public var title: String
    public var startedAt: Date
    public var duration: TimeInterval?
    public var language: String?
    public var model: String
    public var meLabel: String
    public var othersLabel: String

    public init(title: String, startedAt: Date, duration: TimeInterval?, language: String?, model: String,
                meLabel: String = "Я", othersLabel: String = "Собеседники") {
        self.title = title
        self.startedAt = startedAt
        self.duration = duration
        self.language = language
        self.model = model
        self.meLabel = meLabel
        self.othersLabel = othersLabel
    }
}

public enum TranscriptMerger {
    /// Phrases Whisper is known to invent on silence or noise (compared after trimming punctuation, lowercased).
    static let hallucinations: Set<String> = [
        "thank you", "thanks for watching", "thank you for watching", "you",
        "спасибо за просмотр", "продолжение следует", "субтитры сделал dimatorzok",
        "редактор субтитров а.семкин корректор а.егорова", "подписывайтесь на канал"
    ]

    static func isHallucination(_ text: String) -> Bool {
        let trimmed = text.lowercased().trimmingCharacters(in: CharacterSet.punctuationCharacters.union(.whitespacesAndNewlines))
        return hallucinations.contains(trimmed)
    }

    /// Drops empty results, non-speech markers Whisper emits on silence (`[BLANK_AUDIO]`, `(music)`)
    /// and its well-known hallucinated phrases.
    public static func clean(_ segments: [TranscriptSegment]) -> [TranscriptSegment] {
        segments.compactMap { seg in
            let text = seg.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, !isHallucination(text) else { return nil }
            if (text.hasPrefix("[") && text.hasSuffix("]")) || (text.hasPrefix("(") && text.hasSuffix(")")) { return nil }
            var copy = seg
            copy.text = text
            return copy
        }
    }

    /// Sorts both tracks by time and joins neighbouring phrases of the same speaker (gap below `joinGap`).
    public static func merge(_ segments: [TranscriptSegment], joinGap: TimeInterval = 3) -> [TranscriptSegment] {
        let sorted = clean(segments).sorted { $0.start < $1.start }
        var result: [TranscriptSegment] = []
        for seg in sorted {
            if var last = result.last, last.speaker == seg.speaker, seg.start - last.end <= joinGap {
                last.text += " " + seg.text
                last.end = max(last.end, seg.end)
                result[result.count - 1] = last
            } else {
                result.append(seg)
            }
        }
        return result
    }

    public static func timestamp(_ seconds: TimeInterval) -> String {
        let s = Int(max(0, seconds))
        if s >= 3600 { return String(format: "%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60) }
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    /// One line per phrase: `[00:12] Я: text`.
    public static func lines(_ merged: [TranscriptSegment], header: TranscriptHeader) -> [String] {
        merged.map { seg in
            let label = seg.speaker == .me ? header.meLabel : header.othersLabel
            return "[\(timestamp(seg.start))] \(label): \(seg.text)"
        }
    }

    public static func markdown(_ merged: [TranscriptSegment], header: TranscriptHeader,
                                timeZone: TimeZone = .current) -> String {
        var out = "# \(header.title)\n\n"
        out += "- \(SessionNaming.folderName(for: header.startedAt, timeZone: timeZone))\n"
        if let d = header.duration { out += "- \(timestamp(d))\n" }
        if let l = header.language { out += "- \(l)\n" }
        out += "- \(header.model)\n\n"
        out += lines(merged, header: header).joined(separator: "\n")
        return out + "\n"
    }
}
