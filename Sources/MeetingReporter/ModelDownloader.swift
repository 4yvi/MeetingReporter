import Foundation
import RecorderCore

/// Downloads model files on first use into Application Support. Resumable, atomic.
final class ModelDownloader: NSObject, URLSessionDownloadDelegate {
    static let directory: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("MeetingReporter/models", isDirectory: true)
    }()

    static func localURL(for spec: ModelSpec) -> URL { directory.appendingPathComponent(spec.fileName) }

    static func isInstalled(_ spec: ModelSpec) -> Bool {
        let size = (try? FileManager.default.attributesOfItem(atPath: localURL(for: spec).path)[.size] as? Int64) ?? nil
        return size.map { ModelCatalog.looksComplete(actualBytes: $0, spec: spec) } ?? false
    }

    private var progress: ((Int) -> Void)?
    private var continuation: CheckedContinuation<URL, Error>?
    private var session: URLSession?

    /// Returns the local path, downloading the file first if needed. `progress` receives 0...100.
    func ensure(_ spec: ModelSpec, progress: @escaping (Int) -> Void) async throws -> URL {
        let target = Self.localURL(for: spec)
        if Self.isInstalled(spec) { return target }
        try FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
        // Leftovers of an interrupted download.
        for file in (try? FileManager.default.contentsOfDirectory(at: Self.directory, includingPropertiesForKeys: nil)) ?? []
        where file.pathExtension == "part" { try? FileManager.default.removeItem(at: file) }
        self.progress = progress
        let tmp = try await download(spec.url)
        defer { session?.invalidateAndCancel() }
        let size = (try FileManager.default.attributesOfItem(atPath: tmp.path)[.size] as? Int64) ?? 0
        guard ModelCatalog.looksComplete(actualBytes: size, spec: spec) else { throw DownloadError.incomplete }
        try? FileManager.default.removeItem(at: target)
        try FileManager.default.moveItem(at: tmp, to: target)
        return target
    }

    enum DownloadError: LocalizedError {
        case incomplete
        case http(Int)
        var errorDescription: String? {
            switch self {
            case .incomplete: return "Downloaded model file is incomplete"
            case .http(let code): return "Model download failed (HTTP \(code))"
            }
        }
    }

    private func download(_ url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { cont in
            continuation = cont
            let session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
            self.session = session
            session.downloadTask(with: url).resume()
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        progress?(Int(totalBytesWritten * 100 / totalBytesExpectedToWrite))
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        if let http = downloadTask.response as? HTTPURLResponse, http.statusCode != 200 {
            continuation?.resume(throwing: DownloadError.http(http.statusCode))
            continuation = nil
            return
        }
        // The system deletes `location` after this call, so move the file first.
        let kept = Self.directory.appendingPathComponent(UUID().uuidString + ".part")
        do {
            try FileManager.default.moveItem(at: location, to: kept)
            continuation?.resume(returning: kept)
        } catch {
            continuation?.resume(throwing: error)
        }
        continuation = nil
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error, let cont = continuation {
            cont.resume(throwing: error)
            continuation = nil
        }
    }
}
