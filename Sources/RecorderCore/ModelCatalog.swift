import Foundation

/// A model file the app downloads on first use.
public struct ModelSpec: Equatable {
    public let id: String
    public let fileName: String
    public let url: URL
    /// Approximate size, used for a sanity check and for progress when the server sends no length.
    public let approxBytes: Int64

    public init(id: String, fileName: String, url: URL, approxBytes: Int64) {
        self.id = id
        self.fileName = fileName
        self.url = url
        self.approxBytes = approxBytes
    }
}

public enum ModelCatalog {
    public static let whisper = ModelSpec(
        id: "whisper-large-v3-turbo-q5_0",
        fileName: "ggml-large-v3-turbo-q5_0.bin",
        url: URL(string: "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3-turbo-q5_0.bin")!,
        approxBytes: 574_000_000)

    public static let summarizer = ModelSpec(
        id: "qwen3-4b-instruct-2507-q4_k_m",
        fileName: "Qwen3-4B-Instruct-2507-Q4_K_M.gguf",
        url: URL(string: "https://huggingface.co/unsloth/Qwen3-4B-Instruct-2507-GGUF/resolve/main/Qwen3-4B-Instruct-2507-Q4_K_M.gguf")!,
        approxBytes: 2_500_000_000)

    /// A finished download must be at least this share of the expected size.
    public static func looksComplete(actualBytes: Int64, spec: ModelSpec) -> Bool {
        actualBytes >= spec.approxBytes * 9 / 10
    }
}
