import Foundation

public enum TranscriptChunker {
    /// Russian text is about 2.5 characters per token; 15 000 characters is roughly 6 000 tokens.
    public static let defaultMaxChars = 15_000

    /// Groups transcript lines into chunks of at most `maxChars`. A line is never split unless it is longer
    /// than the limit by itself.
    public static func chunk(_ lines: [String], maxChars: Int = defaultMaxChars) -> [String] {
        var chunks: [String] = []
        var current = ""
        func flush() {
            if !current.isEmpty { chunks.append(current); current = "" }
        }
        for line in lines {
            var rest = Substring(line)
            while rest.count > maxChars {
                flush()
                chunks.append(String(rest.prefix(maxChars)))
                rest = rest.dropFirst(maxChars)
            }
            let piece = String(rest)
            if current.isEmpty {
                current = piece
            } else if current.count + 1 + piece.count <= maxChars {
                current += "\n" + piece
            } else {
                flush()
                current = piece
            }
        }
        flush()
        return chunks
    }

    /// Progress of the summary stage after `done` of `total` model calls (the final merge counts as one call).
    public static func summaryProgress(done: Int, total: Int) -> Int {
        guard total > 0 else { return 0 }
        return min(100, done * 100 / total)
    }
}
