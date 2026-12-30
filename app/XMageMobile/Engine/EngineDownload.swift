import Foundation

nonisolated final class EngineDownload: NSObject, URLSessionDownloadDelegate, Sendable {
    private let progress: @Sendable (Double) -> Void
    private let expected: Int
    private let destination: URL
    private let completion: CheckedContinuation<URL, any Error>

    private init(expected: Int, destination: URL, progress: @escaping @Sendable (Double) -> Void, completion: CheckedContinuation<URL, any Error>) {
        self.expected = expected
        self.destination = destination
        self.progress = progress
        self.completion = completion
    }

    static func file(from url: URL, expected: Int, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        let destination = URL.temporaryDirectory.appending(path: "engine-\(UUID().uuidString).jar")
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = EngineDownload(expected: expected, destination: destination, progress: progress, completion: continuation)
            let session = URLSession(configuration: .ephemeral, delegate: delegate, delegateQueue: nil)
            session.downloadTask(with: url).resume()
            session.finishTasksAndInvalidate()
        }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesWritten <= Int64(expected) else {
            downloadTask.cancel()
            return
        }
        progress(Double(totalBytesWritten) / Double(max(expected, 1)))
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let status = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { return }
        try? FileManager.default.moveItem(at: location, to: destination)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        if let error {
            completion.resume(throwing: (error as? URLError)?.code == .cancelled ? EngineError.badSize : error)
        } else if FileManager.default.fileExists(atPath: destination.path(percentEncoded: false)) {
            completion.resume(returning: destination)
        } else {
            completion.resume(throwing: EngineError.badResponse((task.response as? HTTPURLResponse)?.statusCode ?? 0))
        }
    }
}
