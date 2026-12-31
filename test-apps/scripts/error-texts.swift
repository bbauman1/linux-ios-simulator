// Prints the texts of common errors. No network: only localhost, port 1, where nothing listens.
// Best in an iOS simulator:  xcrun -sdk iphonesimulator swiftc -target arm64-apple-ios18.0-simulator probe.swift -o probe && xcrun simctl spawn <booted device> $PWD/probe
import Foundation
func show(_ name: String, _ e: any Error) {
  let n = e as NSError
  print("== \(name) | \(n.domain) \(n.code)\n  text: \(e.localizedDescription)\n  reason: \(n.localizedFailureReason ?? "nil")\n  suggestion: \(n.localizedRecoverySuggestion ?? "nil")\n  description: \(n)\n  keys: \(n.userInfo.keys.sorted())")
}
func attempt(_ name: String, _ body: () throws -> Void) { do { try body(); print("== \(name): no error") } catch { show(name, error) } }
enum Plain: Error { case a, b(Int) }
enum Told: LocalizedError { case all, reason; var errorDescription: String? { self == .all ? "All told" : nil }; var failureReason: String? { "A reason." }; var recoverySuggestion: String? { "Try it." } }
let fm = FileManager.default, dir = fm.temporaryDirectory.appendingPathComponent("probe-\(UUID().uuidString)")
try! fm.createDirectory(at: dir, withIntermediateDirectories: true)
let a = dir.appendingPathComponent("a.txt"), b = dir.appendingPathComponent("b.txt"), none = dir.appendingPathComponent("none.txt"), bytes = dir.appendingPathComponent("bytes.txt")
try! Data("a".utf8).write(to: a); try! Data("b".utf8).write(to: b); try! Data([0xff, 0xfe, 0xfd, 0x80]).write(to: bytes)
attempt("Data(contentsOf:) none") { _ = try Data(contentsOf: none) }
attempt("String(contentsOf:) none") { _ = try String(contentsOf: none, encoding: .utf8) }
attempt("String(contentsOf:) wrong encoding") { _ = try String(contentsOf: bytes, encoding: .utf8) }
attempt("removeItem none") { try fm.removeItem(at: none) }
attempt("copyItem none") { try fm.copyItem(at: none, to: dir.appendingPathComponent("c.txt")) }
attempt("copyItem onto existing") { try fm.copyItem(at: a, to: b) }
attempt("moveItem onto existing") { try fm.moveItem(at: a, to: b) }
attempt("moveItem none") { try fm.moveItem(at: none, to: b) }
attempt("createDirectory existing") { try fm.createDirectory(at: dir, withIntermediateDirectories: false) }
attempt("contentsOfDirectory none") { _ = try fm.contentsOfDirectory(at: none, includingPropertiesForKeys: nil) }
attempt("attributesOfItem none") { _ = try fm.attributesOfItem(atPath: none.path) }
attempt("write into missing folder") { try Data().write(to: none.appendingPathComponent("x.txt")) }
attempt("write without overwriting") { try Data().write(to: a, options: .withoutOverwriting) }
attempt("write without permission") { try Data().write(to: URL(fileURLWithPath: "/System/x.txt")) }
struct P: Codable { var n: Int }
for (name, text) in [("corrupt", "{"), ("missing key", "{}"), ("wrong type", #"{"n":"x"}"#), ("null", #"{"n":null}"#)] { attempt("JSONDecoder \(name)") { _ = try JSONDecoder().decode(P.self, from: Data(text.utf8)) } }
attempt("JSONSerialization") { _ = try JSONSerialization.jsonObject(with: Data("{".utf8)) }
attempt("JSONEncoder nan") { _ = try JSONEncoder().encode([Double.nan]) }
attempt("PropertyListSerialization") { _ = try PropertyListSerialization.propertyList(from: Data("{".utf8), format: nil) }
for code in [4, 255, 256, 257, 258, 259, 260, 261, 262, 263, 264, 512, 513, 514, 516, 517, 518, 640, 642, 1024, 2048, 3072, 3328, 3840, 3841, 3842, 3851, 4097, 4099, 4101, 4353, 4354, 4355, 4608, 4864, 4865, 4866] {
  show("Cocoa \(code)", NSError(domain: NSCocoaErrorDomain, code: code)); show("Cocoa \(code) with a path", NSError(domain: NSCocoaErrorDomain, code: code, userInfo: [NSFilePathErrorKey: "/folder/name.txt"]))
}
for code in [1, 2, 13, 17, 28, 61] { show("POSIX \(code)", NSError(domain: NSPOSIXErrorDomain, code: code)) }
for code in [-999, -1000, -1001, -1003, -1009] { show("URL \(code) made by code", NSError(domain: NSURLErrorDomain, code: code)) }
show("URLError", URLError(.notConnectedToInternet)); show("own domain", NSError(domain: "a.b", code: 3)); show("enum a", Plain.a); show("enum b", Plain.b(1)); show("LocalizedError", Told.all); show("LocalizedError, reason only", Told.reason)
show("description only", NSError(domain: "a.b", code: 3, userInfo: [NSLocalizedDescriptionKey: "Own text"])); show("reason only", NSError(domain: "a.b", code: 3, userInfo: [NSLocalizedFailureReasonErrorKey: "Own reason."]))
show("failure only", NSError(domain: "a.b", code: 3, userInfo: [NSLocalizedFailureErrorKey: "It failed."])); show("failure and reason", NSError(domain: "a.b", code: 3, userInfo: [NSLocalizedFailureErrorKey: "It failed.", NSLocalizedFailureReasonErrorKey: "Own reason."]))
show("Cocoa with failure", NSError(domain: NSCocoaErrorDomain, code: 260, userInfo: [NSLocalizedFailureErrorKey: "It failed.", NSFilePathErrorKey: "/folder/name.txt"])); show("Cancellation", CancellationError())
print("interpolated: \(Plain.a) \(URLError(.timedOut)) \(CocoaError(.fileNoSuchFile))")
func load(_ name: String, _ url: String, cancel: Bool = false, timeout: Double = 5) {
  let done = DispatchSemaphore(value: 0); var r = URLRequest(url: URL(string: url)!); r.timeoutInterval = timeout
  let t = URLSession.shared.dataTask(with: r) { _, _, e in if let e { show(name, e); print("  interpolated: \(e)") } else { print("== \(name): no error") }; done.signal() }
  t.resume(); if cancel { t.cancel() }; done.wait()
}
load("nothing listens", "http://localhost:1/x"); load("cancelled", "http://localhost:1/x", cancel: true); load("unsupported", "abc://localhost/x"); load("no such host", "http://none.invalid/x"); load("https to nothing", "https://localhost:1/")
try? fm.removeItem(at: dir)
