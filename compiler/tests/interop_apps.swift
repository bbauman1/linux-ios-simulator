// The parts of Foundation that apps lean on, one check each.
import Foundation

nonisolated(unsafe) var failures = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if ok { print("ok \(what)") } else { failures += 1; print("FAIL \(what) (line \(line))") } }
func equal<T: Equatable>(_ a: T, _ b: T, _ what: String, line: Int = #line) { check(a == b, "\(what)\(a == b ? "" : ": \(a), expected \(b)")", line: line) }

// Strings
equal("a-b-c".replacingOccurrences(of: "-", with: "+"), "a+b+c", "replacingOccurrences")
equal("a1b22".replacingOccurrences(of: "[0-9]+", with: "#", options: .regularExpression), "a#b#", "replace by pattern")
equal("Héllo".range(of: "hello", options: [.caseInsensitive, .diacriticInsensitive])?.lowerBound, "Héllo".startIndex, "range with options")
equal("one, two".components(separatedBy: ", "), ["one", "two"], "components by string")
equal("a b\tc".components(separatedBy: .whitespaces), ["a", "b", "c"], "components by set")
equal("  x \n".trimmingCharacters(in: .whitespacesAndNewlines), "x", "trimming")
equal("a b&c".addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed), "a%20b&c", "percent encoding")
equal("a%20b".removingPercentEncoding, "a b", "percent decoding")
equal(String(format: "%d %@ %.2f %05d", 3, "x", 1.5, 42), "3 x 1.50 00042", "String(format:)")
equal(String(format: "%@", NSNumber(value: 7)), "7", "an object in a format")
equal("hello world".capitalized, "Hello World", "capitalized")
equal("abc".padding(toLength: 5, withPad: ".", startingAt: 0), "abc..", "padding")
var lines: [String] = []; "x\ny\nz".enumerateLines { l, stop in lines.append(l); stop = l == "y" }
equal(lines, ["x", "y"], "enumerateLines stops")
check("Straße".localizedCaseInsensitiveContains("STRASSE") || "straße".localizedCaseInsensitiveContains("STRAß"), "localized contains")
equal("10".compare("9", options: .numeric), .orderedDescending, "numeric compare")
equal(NSLocalizedString("missing key", comment: ""), "missing key", "NSLocalizedString")
equal(String(localized: "plain \(3)"), "plain 3", "String(localized:)")
equal(("path/to/file.txt" as NSString).lastPathComponent, "file.txt", "NSString path")
equal(("file.txt" as NSString).pathExtension, "txt", "path extension")

// Character sets
var set = CharacterSet(charactersIn: "abc"); set.insert("d"); set.formUnion(.decimalDigits)
check(set.contains("d") && set.contains("7") && !set.contains("z"), "CharacterSet")
check(set.inverted.contains("z"), "inverted set")
check(CharacterSet.letters.isSuperset(of: CharacterSet(charactersIn: "xyz")), "superset")

// Index sets, against a plain set
var indexes = IndexSet(), plain = Set<Int>(), seed = UInt64(7)
func random(_ n: Int) -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int(seed >> 33) % n }
var same = true
for _ in 0..<4000 {
  let i = random(60), r = i..<(i + 1 + random(6))
  switch random(5) {
  case 0: indexes.insert(i); plain.insert(i)
  case 1: indexes.remove(i); plain.remove(i)
  case 2: indexes.insert(integersIn: r); plain.formUnion(r)
  case 3: indexes.remove(integersIn: r); plain.subtract(r)
  default: same = same && indexes.contains(i) == plain.contains(i)
  }
  same = same && indexes.count == plain.count && Array(indexes) == plain.sorted()
}
check(same, "IndexSet agrees with Set after 4,000 random changes")
equal((indexes as NSIndexSet as IndexSet), indexes, "IndexSet to NSIndexSet and back")
equal(IndexSet([1, 2, 5]).rangeView.map { $0 }, [1..<3, 5..<6], "rangeView")

// Numbers and ranges
let number: NSNumber = 3; equal(number.intValue, 3, "NSNumber literal")
equal((true as NSNumber).boolValue, true, "Bool as NSNumber")
equal((CGFloat(1.5) as NSNumber).doubleValue, 1.5, "CGFloat as NSNumber")
let r = NSRange(location: 2, length: 3)
check(r == NSRange(2..<5) && r.lowerBound == 2 && r.upperBound == 5 && r.contains(4) && !r.contains(5), "NSRange")
equal(NSRange("héllo".range(of: "llo")!, in: "héllo"), NSRange(location: 2, length: 3), "NSRange of a string range")
let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "en_US")
equal(f.string(from: 1234567), "1,234,567", "NumberFormatter")

// Regular expressions, attributed strings
let regex = try! NSRegularExpression(pattern: "(\\w)(\\d+)")
let found = regex.matches(in: "a1 b22", range: NSRange(location: 0, length: 6))
equal(found.map { ("a1 b22" as NSString).substring(with: $0.range(at: 2)) }, ["1", "22"], "regular expression groups")
let text = NSMutableAttributedString(string: "hello"); let key = NSAttributedString.Key("mark")
text.addAttribute(key, value: 1, range: NSRange(location: 1, length: 2))
var runs: [NSRange] = []; text.enumerateAttribute(key, in: NSRange(location: 0, length: 5)) { v, r, _ in if v != nil { runs.append(r) } }
equal(runs, [NSRange(location: 1, length: 2)], "enumerateAttribute")

// Predicates, property lists, files
let names = ["Ann", "Bob", "Al"] as NSArray
equal(names.filtered(using: NSPredicate(format: "SELF BEGINSWITH %@", "A")) as? [String], ["Ann", "Al"], "NSPredicate(format:)")
let plist = try! PropertyListSerialization.data(fromPropertyList: ["a": 1], format: .xml, options: 0)
equal((try! PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Int]), ["a": 1], "property list")
let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
try! Data("hi".utf8).write(to: folder.appendingPathComponent("f"))
equal(try! FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).map(\.lastPathComponent), ["f"], "contents of a folder")
equal(try! FileManager.default.contentsOfDirectory(atPath: folder.path), ["f"], "contents by path")
do { _ = try Data(contentsOf: folder.appendingPathComponent("none")); check(false, "missing file") } catch let e as CocoaError { equal(e.code, .fileReadNoSuchFile, "a missing file is a CocoaError") } catch { check(false, "missing file: \(error)") }
equal((CocoaError(.fileNoSuchFile) as NSError).domain, NSCocoaErrorDomain, "CocoaError's domain")
equal((NSError(domain: NSURLErrorDomain, code: -1001) as Error as? URLError)?.code, .timedOut, "NSError as URLError")
check(ProcessInfo.processInfo.environment["PATH"] != nil && ProcessInfo.processInfo.systemUptime > 0, "ProcessInfo")
equal(NSHomeDirectory(), ProcessInfo.processInfo.environment["HOME"], "home folder")
let lock = NSLock(); equal(lock.withLock { 5 }, 5, "withLock")

// Requests and networking, with a server in this process
var request = URLRequest(url: URL(string: "http://127.0.0.1/")!); let old = request
request.httpMethod = "POST"; request.setValue("x", forHTTPHeaderField: "A"); request.httpBody = Data([1])
check(old.httpMethod == "GET" && old.value(forHTTPHeaderField: "A") == nil && request.value(forHTTPHeaderField: "a") == "x", "URLRequest is a value")
equal((request as NSURLRequest).httpMethod, "POST", "URLRequest to NSURLRequest")

func serve(_ status: String, _ body: String) -> UInt16 {
  let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0); var a = sockaddr_in(); a.sin_family = sa_family_t(AF_INET); a.sin_addr.s_addr = UInt32(0x7f000001).bigEndian
  var n = socklen_t(MemoryLayout<sockaddr_in>.size)
  withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(s, $0, n); _ = getsockname(s, $0, &n) } }
  listen(s, 8)
  Thread.detachNewThread {
    while true {
      let c = accept(s, nil, nil); if c < 0 { return }
      var buffer = [UInt8](repeating: 0, count: 4096); let got = read(c, &buffer, 4096)
      let method = String(decoding: buffer[..<max(0, got)], as: UTF8.self).prefix { $0 != " " }
      let reply = "HTTP/1.1 \(status)\r\nContent-Length: \(body.utf8.count + method.utf8.count)\r\nX-Test: yes\r\nConnection: close\r\n\r\n\(method)\(body)"
      _ = reply.withCString { write(c, $0, strlen($0)) }; close(c)
    }
  }
  return UInt16(bigEndian: a.sin_port)
}
let port = serve("200 OK", " body"), base = URL(string: "http://127.0.0.1:\(port)/x")!
let config = URLSessionConfiguration.ephemeral; config.timeoutIntervalForRequest = 5
let session = URLSession(configuration: config)
do {
  let (data, response) = try await session.data(from: base)
  equal(String(decoding: data, as: UTF8.self), "GET body", "async data(from:)")
  equal((response as? HTTPURLResponse)?.statusCode, 200, "status code")
  equal((response as? HTTPURLResponse)?.value(forHTTPHeaderField: "x-test"), "yes", "response header")
  var post = URLRequest(url: base); post.httpMethod = "POST"; post.httpBody = Data("q".utf8)
  equal(String(decoding: try await session.data(for: post).0, as: UTF8.self), "POST body", "async data(for:) with a body")
  let (file, _) = try await session.download(from: base)
  equal(try String(contentsOf: file, encoding: .utf8), "GET body", "async download")
} catch { check(false, "URLSession: \(error)") }
do { _ = try await session.data(from: URL(string: "http://127.0.0.1:1/")!); check(false, "refused connection") } catch let e as URLError { equal(e.code, .cannotConnectToHost, "a refused connection is a URLError") } catch { check(false, "refused: \(error)") }
let done: String = await withCheckedContinuation { c in session.dataTask(with: base) { d, _, e in c.resume(returning: d.map { String(decoding: $0, as: UTF8.self) } ?? "\(e!)") }.resume() }
equal(done, "GET body", "completion handler")
// What comes before the server's own answer is not the response.
final class Responses: NSObject, URLSessionDataDelegate, @unchecked Sendable {
  var codes: [Int] = [], end: CheckedContinuation<Void, Never>?
  func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
    codes.append((response as? HTTPURLResponse)?.statusCode ?? -1); completionHandler(.allow)
  }
  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) { end?.resume(); end = nil }
}
func codes(_ url: String) async -> [Int] {
  let told = Responses(), session = URLSession(configuration: config, delegate: told, delegateQueue: nil)
  await withCheckedContinuation { told.end = $0; session.dataTask(with: URL(string: url)!).resume() }
  return told.codes
}
equal(await codes("http://127.0.0.1:\(serve("103 Early Hints\r\nX-Early: 1\r\n\r\nHTTP/1.1 200 OK", " late"))/"), [200], "an interim answer")
let saved = ProcessInfo.processInfo.environment["https_proxy"]
setenv("https_proxy", "http://127.0.0.1:\(serve("200 Connection established", ""))", 1)
equal(await codes("https://example.org/"), [], "a proxy's answer")
if let saved { setenv("https_proxy", saved, 1) } else { unsetenv("https_proxy") }

// Key-value observing with key paths
final class Model: NSObject { @objc dynamic var name = "a"; @objc dynamic var nick: String? = nil }
let model = Model(); var changes: [String] = []
var watch: NSKeyValueObservation? = model.observe(\.name, options: [.old, .new]) { m, c in changes.append("\(c.oldValue!)>\(c.newValue!)") }
model.name = "b"; model.name = "c"; watch?.invalidate(); model.name = "d"
equal(changes, ["a>b", "b>c"], "observe(_:options:)")
watch = model.observe(\.nick, options: .new) { _, c in changes.append("\(String(describing: c.newValue))") }
model.nick = "n"; model.nick = nil; watch = nil; model.nick = "gone"
equal(Array(changes.dropFirst(2)), ["Optional(Optional(\"n\"))", "Optional(nil)"], "observing an optional, until released")

equal(Measurement(value: 1, unit: UnitLength.kilometers).converted(to: .meters).value, 1000, "Measurement")
var fired = false; let timer = Timer(timeInterval: 0.01, repeats: false) { _ in fired = true }; timer.tolerance = 0.5
RunLoop.main.add(timer, forMode: .common); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)); check(fired && timer.tolerance == 0.5, "timer in the common modes")
print("\(failures) failures"); exit(failures == 0 ? 0 : 1)
