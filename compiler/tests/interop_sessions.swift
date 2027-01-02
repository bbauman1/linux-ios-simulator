// What network sessions have on Apple's systems besides requests: tasks that go on from earlier data, bare connections, and where an answer came from.
import Foundation

protocol Sessions {
  func uploadTask(withResumeData resumeData: Data) -> URLSessionUploadTask
  func uploadTask(withResumeData resumeData: Data, completionHandler: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionUploadTask
  func uploadTask(with request: URLRequest, from bodyData: Data?, completionHandler: @escaping @Sendable (Data?, URLResponse?, (any Error)?) -> Void) -> URLSessionUploadTask
  func downloadTask(withResumeData resumeData: Data) -> URLSessionDownloadTask
  func streamTask(withHostName hostname: String, port: Int) -> URLSessionStreamTask
  func download(resumeFrom resumeData: Data, delegate: (any URLSessionTaskDelegate)?) async throws -> (URL, URLResponse)
}
extension URLSession: Sessions {}

final class Listener: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
  let ended = DispatchSemaphore(value: 0)
  var error: (any Error)?
  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) { self.error = error; ended.signal() }
}

@main struct Main {
  static func main() async {
    var failures = 0
    func check(_ name: String, _ value: @autoclosure () -> Bool) { if !value() { failures += 1; print("FAIL \(name)") } }
    func code(_ error: (any Error)?) -> Int? { (error as NSError?)?.code }

    check("raw values", URLSessionTaskMetrics.ResourceFetchType(rawValue: 1) == .networkLoad && URLSessionTaskMetrics.ResourceFetchType.localCache.rawValue == 3)
    do { _ = try await URLSession.shared.download(resumeFrom: Data([1]), delegate: nil); check("a download from nothing fails", false) }
    catch { check("resumed download: \(error)", code(error) == NSURLErrorUnsupportedURL) }
    let upload: (any Error)? = await withCheckedContinuation { done in URLSession.shared.uploadTask(withResumeData: Data()) { done.resume(returning: $2) }.resume() }
    check("resumed upload: \(String(describing: upload))", code(upload) == NSURLErrorUnsupportedURL)
    let download: (any Error)? = await withCheckedContinuation { done in URLSession.shared.downloadTask(withResumeData: Data()) { done.resume(returning: $2) }.resume() }
    check("resumed download task: \(String(describing: download))", code(download) == NSURLErrorUnsupportedURL)
    let listener = Listener(), session = URLSession(configuration: .ephemeral, delegate: listener, delegateQueue: nil)
    let stream: URLSessionTask = session.streamTask(withHostName: "localhost", port: 9)
    check("kind of task", stream is URLSessionStreamTask)
    stream.resume()
    check("stream ends", listener.ended.wait(timeout: .now() + 10) == .success)
    check("stream error: \(String(describing: listener.error))", code(listener.error) == NSURLErrorUnsupportedURL)
    print(failures == 0 ? "ok sessions" : "\(failures) failures")
    exit(failures == 0 ? 0 : 1)
  }
}
