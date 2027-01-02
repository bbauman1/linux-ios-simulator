// Many requests at once, and requests that stop before they are done. The port of server.py is the argument.
import Foundation
let port = CommandLine.arguments[1]
func at(_ p: String) -> URL { URL(string: "http://127.0.0.1:\(port)/\(p)")! }
nonisolated(unsafe) var failed = false
func check(_ ok: Bool, _ what: String) { print(ok ? "ok" : "FAIL", what); if !ok { failed = true } }
func wasCancelled(_ e: any Error) -> Bool { (e as? URLError)?.code == .cancelled || e is CancellationError }

let wrong = await withTaskGroup(of: String?.self) { g -> Set<String> in
  for i in 0..<300 {
    g.addTask {
      do {
        switch i % 6 {
        case 0: return try await URLSession.shared.data(from: at("big?\(i)")).0.count == 200_000 ? nil : "data"
        case 1: let (d, r) = try await URLSession.shared.data(from: at("redirect")); return d.count == 7 && r.url?.path == "/small" ? nil : "redirection"
        case 2:
          var q = URLRequest(url: at("echo")); q.httpMethod = "POST"; let b = Data(repeating: UInt8(i % 250), count: 5000 + i)
          return try await URLSession.shared.upload(for: q, from: b).0 == b ? nil : "upload"
        case 3: return try Data(contentsOf: await URLSession.shared.download(from: at("big?\(i)")).0).count == 200_000 ? nil : "download"
        default:
          let t = Task { try await URLSession.shared.data(from: at(i % 6 == 4 ? "never" : "big?c\(i)")) }
          if i % 12 == 4 { try await Task.sleep(for: .milliseconds(i % 40)) }
          t.cancel()
          do { _ = try await t.value; return i % 6 == 4 ? "cancelling" : nil } catch { return wasCancelled(error) ? nil : "cancelled: \(error)" }
        }
      } catch { return "\(i % 6): \(error)" }
    }
  }
  return await g.reduce(into: []) { if let m = $1 { $0.insert(m) } }
}
check(wrong.isEmpty, "300 requests at once, a third of them cancelled \(wrong.sorted().prefix(5))")

/// Writes down what a session tells its delegate.
final class Log: NSObject, URLSessionDataDelegate, @unchecked Sendable {
  let lock = NSLock(), done = DispatchSemaphore(value: 0), invalid = DispatchSemaphore(value: 0), first = DispatchSemaphore(value: 0)
  var metrics: URLSessionTaskMetrics?, bytes = 0, ends = 0, error: (any Error)?, follow = true, disposition = URLSession.ResponseDisposition.allow
  var received: Int { lock.withLock { bytes } }
  func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) { lock.withLock { bytes += data.count }; first.signal() }
  func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse, completionHandler h: @escaping (URLSession.ResponseDisposition) -> Void) { h(disposition) }
  func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest q: URLRequest, completionHandler h: @escaping (URLRequest?) -> Void) { h(follow ? q : nil) }
  func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: (any Error)?) { lock.withLock { ends += 1; error = e }; done.signal() }
  func urlSession(_ s: URLSession, task: URLSessionTask, didFinishCollecting m: URLSessionTaskMetrics) { lock.withLock { if ends == 0 { metrics = m } } }
  func urlSession(_ s: URLSession, didBecomeInvalidWithError e: (any Error)?) { invalid.signal() }
}
func session() -> (Log, URLSession) { let l = Log(); return (l, URLSession(configuration: .ephemeral, delegate: l, delegateQueue: nil)) }
func soon(_ s: DispatchSemaphore) -> Bool { s.wait(timeout: .now() + 10) == .success }
func parts() {
  do {
    let (l, s) = session(), t = s.dataTask(with: at("slow")); check(t.state == .suspended, "a new task is suspended")
    t.resume(); check(t.state == .running && soon(l.first), "a task runs"); t.suspend(); check(t.state == .suspended, "a task is suspended")
    usleep(100_000); let before = l.received; usleep(300_000); let after = l.received
    check(before == after && after < 400_000 && l.ends == 0, "a suspended task gets nothing")
    t.resume(); check(soon(l.done) && l.error == nil && l.received == 400_000, "it goes on where it was")
    check(l.metrics.map { $0.taskInterval.duration > 0.4 && $0.transactionMetrics.first?.request.url == t.currentRequest?.url && $0.transactionMetrics.first?.response != nil } == true, "its metrics come before its end")
    check(t.state == .completed, "it is completed")
    t.cancel(); usleep(50_000); check(l.ends == 1 && t.state == .completed, "cancelling it then does nothing"); s.finishTasksAndInvalidate(); check(soon(l.invalid), "a session without tasks becomes invalid")
  }
  do { let (l, s) = session(), t = s.dataTask(with: at("small")); t.cancel(); check(soon(l.done) && l.error.map(wasCancelled) == true, "cancelling a task that never ran") ; _ = s }
  do { let (l, s) = session(); for _ in 0..<20 { s.dataTask(with: at("never")).resume() }; s.invalidateAndCancel(); check(soon(l.invalid) && l.ends == 20, "invalidating a session ends its tasks") }
  do { let (l, s) = session(); l.follow = false; let t = s.dataTask(with: at("redirect")); t.resume()
    let ended = soon(l.done), status = (t.response as? HTTPURLResponse)?.statusCode
    check(ended && l.error == nil && status == 302, "a redirection that isn't followed is the answer" + (status == 302 && l.error == nil ? "" : ": \(ended) \(status ?? 0) \(l.error.map { "\($0)" } ?? "")")); _ = s }
  do { let (l, s) = session(), t = s.dataTask(with: at("same")); t.resume()
    check(soon(l.done) && l.error == nil && (t.response as? HTTPURLResponse)?.statusCode == 304, "not modified, which has no other place"); _ = s }
  do { let (l, s) = session(); l.disposition = .cancel; s.dataTask(with: at("big")).resume(); check(soon(l.done) && l.error.map(wasCancelled) == true && l.received == 0, "a response that isn't wanted") }
}
/// Downloads that stop and go on.
final class Downloader: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
  var file: Data?, error: Error?, from: Int64 = 0, total: Int64 = 0, written: Int64 = 0, expected: Int64 = 0, stopAt: Int64 = .max, rest: Data?, asked = false
  let done = DispatchSemaphore(value: 0), stopped = DispatchSemaphore(value: 0)
  func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didFinishDownloadingTo url: URL) { file = try? Data(contentsOf: url) }
  func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didResumeAtOffset o: Int64, expectedTotalBytes n: Int64) { from = o; total = n }
  func urlSession(_ s: URLSession, downloadTask t: URLSessionDownloadTask, didWriteData: Int64, totalBytesWritten w: Int64, totalBytesExpectedToWrite e: Int64) {
    written = w; expected = e
    if w >= stopAt && !asked { asked = true; t.cancel { self.rest = $0; self.stopped.signal() } }
  }
  func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: Error?) { error = e; done.signal() }
}
func downloads() {
  let whole = Data((0..<400_000).map { UInt8($0 * 7 % 251) })
  func run(_ d: Downloader, _ task: (URLSession) -> URLSessionDownloadTask) -> Bool {
    let s = URLSession(configuration: .ephemeral, delegate: d, delegateQueue: nil); task(s).resume(); defer { s.finishTasksAndInvalidate() }
    return soon(d.done) && (d.stopAt == .max || soon(d.stopped))
  }
  let first = Downloader(); first.stopAt = 60_000; let stopped = run(first) { $0.downloadTask(with: at("part")) }
  check(stopped && first.rest != nil && first.file == nil && first.error.map(wasCancelled) == true, "a download that is stopped leaves data to go on, and no file")
  let second = Downloader(), ended = run(second) { $0.downloadTask(withResumeData: first.rest ?? Data()) }
  check(ended && second.file == whole && second.from >= 60_000 && second.total == 400_000 && second.written == 400_000 && second.expected == 400_000, "and goes on where it was: \(second.from) of \(second.total), \(second.written) of \(second.expected)")
  let again = Downloader(); _ = run(again) { $0.downloadTask(withResumeData: first.rest ?? Data()) }
  check(again.file == whole && again.from == 0, "the same data once more starts over")
  let other = Downloader(); other.stopAt = 60_000; _ = run(other) { $0.downloadTask(with: at("other")) }
  let changed = Downloader(); _ = run(changed) { $0.downloadTask(withResumeData: other.rest ?? Data()) }
  check(other.rest != nil && changed.file == whole && changed.from == 0 && changed.written == 400_000, "a file that has changed is loaded from the beginning")
  let slow = Downloader(); slow.stopAt = 60_000; _ = run(slow) { $0.downloadTask(with: at("slow")) }
  check(slow.asked && slow.rest == nil, "without a tag or date there is nothing to go on from")
  let cut = Downloader(); _ = run(cut) { $0.downloadTask(with: at("cut")) }
  let lost = cut.error as? URLError, kept = lost?.downloadTaskResumeData
  check(lost?.code == .networkConnectionLost && kept != nil && cut.file == nil, "a lost connection tells where to go on")
  let rest = Downloader(); _ = run(rest) { $0.downloadTask(withResumeData: kept ?? Data()) }
  check(rest.file == whole && rest.from == 100_000, "and the rest comes: \(rest.from)")
  let bad = Downloader(); _ = run(bad) { $0.downloadTask(withResumeData: Data("x".utf8)) }
  check((bad.error as? URLError)?.code == .unsupportedURL, "data that isn't any")
}
parts()
downloads()
exit(failed ? 1 : 0)
