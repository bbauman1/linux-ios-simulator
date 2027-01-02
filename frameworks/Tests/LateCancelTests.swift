// A request that is cancelled at the moment it ends must not stop the program.
import Foundation
import FoundationAdditions
import FoundationNetworking

@main struct Tests {
  static func main() {
    let done = DispatchSemaphore(value: 0)
    let task = URLSession.shared.dataTask(with: URL(string: "http://127.0.0.1:9/")!) { _, _, _ in done.signal() }
    for kind in URLSessionConfiguration.default.protocolClasses ?? [] {
      guard let kind = kind as? URLProtocol.Type else { continue }
      check(kind.init(task: task, cachedResponse: nil, client: nil).client != nil, "\(kind) has nobody to report to before its request starts")
    }
    task.resume(); done.wait()
    for _ in 0..<100 where task.state != .completed { usleep(10_000) }
    usleep(100_000)  // Now the session has forgotten it.
    for kind in URLSessionConfiguration.default.protocolClasses ?? [] {
      guard let kind = kind as? URLProtocol.Type else { continue }
      let late = kind.init(task: task, cachedResponse: nil, client: nil)
      late.client?.urlProtocol(late, didFailWithError: URLError(.cancelled))  // what cancel() does then
      check(late.client == nil, "\(kind) still reports after the end")
    }
    print(failures == 0 ? "late cancel: fine" : "late cancel: \(failures) WRONG"); exit(failures == 0 ? 0 : 1)
  }
  nonisolated(unsafe) static var failures = 0
  static func check(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("WRONG: \(what)") } }
}
