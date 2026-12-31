// Classes of the app that answer requests themselves: mock servers, network loggers, own schemes.
import Foundation
final class Mock: URLProtocol {
  override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "mock.test" }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    let r = HTTPURLResponse(url: request.url!, statusCode: 201, httpVersion: "HTTP/1.1", headerFields: ["X-A": "b"])!
    client?.urlProtocol(self, didReceive: r, cacheStoragePolicy: .notAllowed); client?.urlProtocol(self, didLoad: Data("mock \(request.url!.path) \(request.httpMethod ?? "") \(request.value(forHTTPHeaderField: "K") ?? "-")".utf8)); client?.urlProtocolDidFinishLoading(self) }
  override func stopLoading() {}
}
final class Failing: URLProtocol {
  override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "fail.test" }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() { client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet)) }
  override func stopLoading() {}
}
func check(_ ok: Bool, _ w: String) { print(ok ? "ok  " : "FAIL", w) }
let c = URLSessionConfiguration.ephemeral; c.protocolClasses = [Mock.self, Failing.self]; let s = URLSession(configuration: c)
do { var q = URLRequest(url: URL(string: "https://mock.test/x")!); q.httpMethod = "POST"; q.setValue("v", forHTTPHeaderField: "K")
  let (d, r) = try await s.data(for: q); let t = String(decoding: d, as: UTF8.self); check(t == "mock /x POST v" && (r as? HTTPURLResponse)?.statusCode == 201, "configuration's class: \(t)") } catch { check(false, "configuration \(error)") }
do { _ = try await s.data(from: URL(string: "https://fail.test/")!); check(false, "fails") } catch { check((error as? URLError)?.code == .notConnectedToInternet, "its error \(error)") }
check(URLProtocol.registerClass(Mock.self), "register")
do { let (d, _) = try await URLSession.shared.data(from: URL(string: "https://mock.test/y")!); check(String(decoding: d, as: UTF8.self).hasPrefix("mock /y"), "registered, shared session") } catch { check(false, "registered \(error)") }
let e = DispatchSemaphore(value: 0); s.dataTask(with: URL(string: "https://mock.test/z")!) { d, r, x in check(d.map { String(decoding: $0, as: UTF8.self) } == "mock /z GET -" && x == nil, "with a handler"); e.signal() }.resume(); check(e.wait(timeout: .now() + 5) == .success, "handler called")

/// Logs requests and loads them itself, as network inspectors do.
final class Logger: URLProtocol {
  nonisolated(unsafe) static var seen: [String] = []
  var inner: URLSessionDataTask?
  override class func canInit(with request: URLRequest) -> Bool { URLProtocol.property(forKey: "logged", in: request) == nil && request.url?.port != nil }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    let q = (request as NSURLRequest).mutableCopy() as! NSMutableURLRequest; URLProtocol.setProperty(true, forKey: "logged", in: q); Logger.seen.append(request.url!.path)
    inner = URLSession(configuration: .default).dataTask(with: q as URLRequest) { [self] d, r, e in
      if let e { client?.urlProtocol(self, didFailWithError: e); return }
      client?.urlProtocol(self, didReceive: r!, cacheStoragePolicy: .notAllowed); client?.urlProtocol(self, didLoad: d!); client?.urlProtocolDidFinishLoading(self) }
    inner?.resume() }
  override func stopLoading() { inner?.cancel() }
}
final class Parts: URLProtocol, @unchecked Sendable {
  nonisolated(unsafe) static var stopped = 0; var timer: Timer?, n = 0
  override class func canInit(with request: URLRequest) -> Bool { request.url?.scheme == "parts" }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    if request.url!.host == "moved" { client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: URL(string: "parts://here")!), redirectResponse: HTTPURLResponse(url: request.url!, statusCode: 302, httpVersion: nil, headerFields: nil)!); return }
    client?.urlProtocol(self, didReceive: URLResponse(url: request.url!, mimeType: "text/plain", expectedContentLength: 5, textEncodingName: nil), cacheStoragePolicy: .notAllowed)
    var body = [UInt8](repeating: 0, count: 99); if let s = request.httpBodyStream { s.open(); let k = s.read(&body, maxLength: 99); client?.urlProtocol(self, didLoad: Data(body[..<max(k, 0)])) }
    timer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { [self] _ in n += 1; client?.urlProtocol(self, didLoad: Data("\(n)".utf8)); if n == 5, request.url!.host != "endless" { timer?.invalidate(); client?.urlProtocolDidFinishLoading(self) } } }
  override func stopLoading() { timer?.invalidate(); Parts.stopped += 1 }
}
final class Del: NSObject, URLSessionDataDelegate, @unchecked Sendable { var log: [String] = [], data = Data(); let done = DispatchSemaphore(value: 0); var follow = true
  func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive r: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) { log.append("response \(r.expectedContentLength)"); DispatchQueue.global().asyncAfter(deadline: .now() + 0.03) { self.log.append("allowed"); completionHandler(.allow) } }
  func urlSession(_ s: URLSession, dataTask: URLSessionDataTask, didReceive d: Data) { if data.isEmpty { log.append("data") }; data += d }
  func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { log.append("moved"); completionHandler(follow ? newRequest : nil) }
  func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: Error?) { log.append("end \((e as? URLError)?.code.rawValue ?? 0) \((task.error as? URLError)?.code.rawValue ?? 0)"); done.signal() } }
let k = URLSessionConfiguration.default; k.protocolClasses = [Logger.self, Parts.self]
do { let port = CommandLine.arguments[1]; let (d, r) = try await URLSession(configuration: k).data(from: URL(string: "http://127.0.0.1:\(port)/same")!); check((r as? HTTPURLResponse)?.statusCode == 304 && Logger.seen == ["/same"], "a logger loads by itself: \(Logger.seen) \(d.count)") } catch { check(false, "logger \(error)") }
func run(_ q: URLRequest, _ d: Del = Del(), after: ((URLSessionTask) -> Void)? = nil) -> Del { let t = URLSession(configuration: k, delegate: d, delegateQueue: nil).dataTask(with: q); t.resume(); after?(t); check(d.done.wait(timeout: .now() + 5) == .success, "ends"); return d }
do { let d = run(URLRequest(url: URL(string: "parts://here")!)); check(d.log == ["response 5", "allowed", "data", "end 0 0"] && d.data == Data("12345".utf8), "parts in order: \(d.log)") }
do { var q = URLRequest(url: URL(string: "parts://here")!); q.httpMethod = "PUT"; q.httpBody = Data("body".utf8); let d = run(q); check(d.data == Data("body12345".utf8), "the body as a stream: \(String(decoding: d.data, as: UTF8.self))") }
do { let d = run(URLRequest(url: URL(string: "parts://moved")!)); check(d.log.first == "moved" && d.data == Data("12345".utf8), "redirected: \(d.log)"); let e = Del(); e.follow = false; _ = run(URLRequest(url: URL(string: "parts://moved")!), e); check(e.log == ["moved", "end 0 0"], "not followed: \(e.log)") }
do { let before = Parts.stopped; let d = run(URLRequest(url: URL(string: "parts://endless")!)) { t in usleep(80_000); t.cancel() }; usleep(50_000); check(d.log.last == "end -999 -999" && Parts.stopped == before + 1, "cancelled and stopped once: \(d.log) \(Parts.stopped - before)") }
do { let (u, _) = try await URLSession(configuration: k).download(from: URL(string: "parts://here")!); check((try? String(contentsOf: u, encoding: .utf8)) == "12345", "a download") } catch { check(false, "download \(error)") }
do { let (d, _) = try await URLSession(configuration: k).upload(for: { var q = URLRequest(url: URL(string: "parts://here")!); q.httpMethod = "POST"; return q }(), from: Data("up".utf8)); check(d == Data("up12345".utf8), "an upload: \(String(decoding: d, as: UTF8.self))") } catch { check(false, "upload \(error)") }
do { let shared = URLSession(configuration: c), failed = await withTaskGroup(of: Int.self) { g in for i in 0..<400 { g.addTask { do { let (d, _) = try await shared.data(from: URL(string: "https://mock.test/\(i)")!); return String(decoding: d, as: UTF8.self) == "mock /\(i) GET -" ? 0 : 1 } catch { return 1 } } }; return await g.reduce(0, +) }; check(failed == 0, "400 at once: \(failed)") }
do {  // a task outlives the session it came from
  var tasks: [URLSessionDataTask] = []; let done = DispatchSemaphore(value: 0); nonisolated(unsafe) var good = 0; let lock = NSLock()
  for _ in 0..<50 { autoreleasepool { tasks.append(URLSession(configuration: k).dataTask(with: URL(string: "parts://here")!) { d, _, _ in lock.withLock { good += d == Data("12345".utf8) ? 1 : 0 }; done.signal() }) } }
  tasks.forEach { $0.resume() }; for _ in tasks { _ = done.wait(timeout: .now() + 10) }; usleep(50_000)
  tasks.forEach { $0.cancel(); $0.suspend() }; usleep(50_000); check(good == 50 && tasks.allSatisfy { $0.state == .completed }, "tasks started and cancelled without their session: \(good)")
}
