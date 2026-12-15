import Foundation

/// Runs the bundled `llama-server` (llama.cpp) on a local port while a summary is being written.
/// It is a separate process because whisper.cpp and llama.cpp cannot live in one binary (both embed ggml).
final class LlamaServer {
    enum ServerError: LocalizedError {
        case binaryMissing
        case notReady
        case badResponse
        var errorDescription: String? {
            switch self {
            case .binaryMissing: return L10n.engineUnavailable
            case .notReady: return "The language model did not start"
            case .badResponse: return "Unexpected response from the language model"
            }
        }
    }

    private var process: Process?
    private var port = 0
    private static var pidFile: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MeetingReporter/llama.pid")
    }

    static func binaryURL() -> URL? {
        if let bundled = Bundle.main.url(forResource: "llama-server", withExtension: nil, subdirectory: "bin") {
            return bundled
        }
        // Development run from the package folder.
        let dev = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Vendor/bin/llama-server")
        return FileManager.default.isExecutableFile(atPath: dev.path) ? dev : nil
    }

    static var isAvailable: Bool { binaryURL() != nil }

    /// Kills a server left over by a crashed app launch.
    static func killStale() {
        guard let text = try? String(contentsOf: pidFile), let pid = Int32(text.trimmingCharacters(in: .whitespacesAndNewlines)),
              pid > 1 else { return }
        let check = Process()
        check.executableURL = URL(fileURLWithPath: "/bin/ps")
        check.arguments = ["-p", String(pid), "-o", "comm="]
        let pipe = Pipe()
        check.standardOutput = pipe
        try? check.run()
        check.waitUntilExit()
        let name = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        if name.contains("llama-server") { kill(pid, SIGTERM) }
        try? FileManager.default.removeItem(at: pidFile)
    }

    func start(modelPath: String) async throws {
        guard let binary = Self.binaryURL() else { throw ServerError.binaryMissing }
        Self.killStale()
        port = Int.random(in: 20_000...60_000)
        let process = Process()
        process.executableURL = binary
        process.arguments = ["-m", modelPath, "--host", "127.0.0.1", "--port", String(port),
                             "-c", "16384", "-ngl", "99", "--parallel", "1"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        self.process = process
        try? FileManager.default.createDirectory(at: Self.pidFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? String(process.processIdentifier).write(to: Self.pidFile, atomically: true, encoding: .utf8)

        let health = URL(string: "http://127.0.0.1:\(port)/health")!
        for _ in 0..<150 {   // up to ~5 minutes for a cold model load
            guard process.isRunning else { throw ServerError.notReady }
            if let (_, response) = try? await URLSession.shared.data(from: health),
               (response as? HTTPURLResponse)?.statusCode == 200 { return }
            try await Task.sleep(nanoseconds: 2_000_000_000)
        }
        stop()
        throw ServerError.notReady
    }

    func complete(system: String, user: String, maxTokens: Int = 2_000) async throws -> String {
        var request = URLRequest(url: URL(string: "http://127.0.0.1:\(port)/v1/chat/completions")!)
        request.httpMethod = "POST"
        request.timeoutInterval = 900
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "messages": [["role": "system", "content": system], ["role": "user", "content": user]],
            "temperature": 0.1,
            "max_tokens": maxTokens
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else { throw ServerError.badResponse }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func stop() {
        if let process = process, process.isRunning {
            process.terminate()
            process.waitUntilExit()
        }
        process = nil
        try? FileManager.default.removeItem(at: Self.pidFile)
    }

    deinit { stop() }
}
