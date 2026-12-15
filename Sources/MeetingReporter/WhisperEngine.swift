import Foundation
import RecorderCore
#if canImport(CWhisper)
import CWhisper
#endif

struct RawSegment {
    var start: TimeInterval
    var end: TimeInterval
    var text: String
}

/// Thin wrapper over the whisper.cpp C API. Heavy: call from a background thread.
enum WhisperEngine {
    enum EngineError: LocalizedError {
        case unavailable
        case loadFailed
        case failed(Int32)

        var errorDescription: String? {
            switch self {
            case .unavailable: return L10n.engineUnavailable
            case .loadFailed: return "Whisper model could not be loaded"
            case .failed(let code): return "Whisper failed (\(code))"
            }
        }
    }

    static var isAvailable: Bool {
        #if canImport(CWhisper)
        return true
        #else
        return false
        #endif
    }

    #if canImport(CWhisper)
    private final class ProgressBox {
        let handler: (Int) -> Void
        init(_ handler: @escaping (Int) -> Void) { self.handler = handler }
    }

    /// Transcribes 16 kHz mono samples. `progress` receives 0...100.
    static func transcribe(samples: [Float], modelPath: String,
                           progress: @escaping (Int) -> Void) throws -> (segments: [RawSegment], language: String?) {
        var cparams = whisper_context_default_params()
        cparams.use_gpu = true
        guard let ctx = whisper_init_from_file_with_params(modelPath, cparams) else { throw EngineError.loadFailed }
        defer { whisper_free(ctx) }

        var params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY)
        params.n_threads = Int32(max(2, ProcessInfo.processInfo.activeProcessorCount - 2))
        params.print_progress = false
        params.print_realtime = false
        params.print_timestamps = false
        params.print_special = false
        params.translate = false
        let box = Unmanaged.passRetained(ProgressBox(progress))
        defer { box.release() }
        params.progress_callback = { _, _, percent, userData in
            guard let userData = userData else { return }
            Unmanaged<ProgressBox>.fromOpaque(userData).takeUnretainedValue().handler(Int(percent))
        }
        params.progress_callback_user_data = box.toOpaque()

        let code: Int32 = "auto".withCString { language in
            params.language = language
            return samples.withUnsafeBufferPointer { buffer in
                whisper_full(ctx, params, buffer.baseAddress, Int32(buffer.count))
            }
        }
        guard code == 0 else { throw EngineError.failed(code) }

        var segments: [RawSegment] = []
        for i in 0..<whisper_full_n_segments(ctx) {
            guard let cText = whisper_full_get_segment_text(ctx, i) else { continue }
            segments.append(RawSegment(start: Double(whisper_full_get_segment_t0(ctx, i)) / 100,
                                       end: Double(whisper_full_get_segment_t1(ctx, i)) / 100,
                                       text: String(cString: cText)))
        }
        var language: String?
        if let cLang = whisper_lang_str(whisper_full_lang_id(ctx)) { language = String(cString: cLang) }
        return (segments, language)
    }
    #else
    static func transcribe(samples: [Float], modelPath: String,
                           progress: @escaping (Int) -> Void) throws -> (segments: [RawSegment], language: String?) {
        throw EngineError.unavailable
    }
    #endif
}
