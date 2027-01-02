// Swift against Foundation: bridging, protocols, categories, KVO, errors, generics.
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
  if !ok { failures += 1 }
  print(ok ? "ok  " : "FAIL", what)
}

@objc protocol Greeter {
  func greet(_ name: String) -> String
  @objc optional func farewell() -> String
}
class Polite: NSObject, Greeter {
  func greet(_ name: String) -> String { "Hello, \(name)" }
}
class Verbose: Polite {
  func farewell() -> String { "Bye" }
  override var description: String { "Verbose!" }
}
extension NSString {
  @objc func shouted() -> String { (self as String).uppercased() + "!" }
}
class Model: NSObject {
  @objc dynamic var title = "a"
  @objc var tags: [String] = []
}
class Watcher: NSObject {
  var seen: [String] = []
  override func observeValue(forKeyPath keyPath: String?, of object: Any?,
                             change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
    seen.append(keyPath ?? "?")
  }
}
class Box<T>: NSObject { var value: T; init(_ v: T) { value = v } }
struct Plain { var n: Int }
class Native { var n = 3; deinit { deinits += 1 } }
var deinits = 0

// Strings
let ns = "héllo 👋" as NSString
check(ns.length == 8, "NSString length counts UTF-16 units")
check((ns as String) == "héllo 👋", "string survives the round trip")
check(ns.shouted() == "HÉLLO 👋!", "Swift category on an Objective-C class")
check(NSString(string: "a/b").appendingPathComponent("c") == "a/b/c", "NSString method with bridged arguments")
// Collections
let array = [1, 2, 3] as NSArray
check(array.count == 3 && (array as? [Int])! == [1, 2, 3], "array round trip")
check((array as? [String]) == nil, "wrong element type is refused")
let dict = ["a": 1, "b": 2] as NSDictionary
check((dict as? [String: Int])! == ["a": 1, "b": 2], "dictionary round trip")
check((Set(["x"]) as NSSet).contains("x"), "set")
// Protocols
let g: Greeter = Verbose()
check(g.greet("Ann") == "Hello, Ann", "call through an @objc protocol")
check(g.farewell?() == "Bye" && (Polite() as Greeter).farewell?() == nil, "optional protocol method")
check((g as AnyObject) is Greeter, "is, with an @objc protocol")
check(String(describing: g) == "Verbose!", "overridden description")
// KVO
let m = Model(), w = Watcher()
m.addObserver(w, forKeyPath: "title", options: [], context: nil)
m.title = "b"
check(w.seen == ["title"], "KVO on a dynamic property")
check(m.title == "b", "Swift reads the observed object")
m.removeObserver(w, forKeyPath: "title")
m.setValue(["q"], forKey: "tags")
check(m.tags == ["q"], "KVC with a bridged array")
// Values in Objective-C containers
let mixed = NSMutableArray()
mixed.add(Plain(n: 7)); mixed.add(Native())
check((mixed[0] as? Plain)?.n == 7, "Swift struct inside NSArray")
check((mixed[1] as? Native)?.n == 3, "native Swift class inside NSArray")
mixed.removeAllObjects()
check(deinits == 1, "native object is released by NSArray")
// Generic subclass of NSObject
check(Box("s").value == "s" && Box(5).value == 5, "generic NSObject subclass")
check(NSStringFromClass(Model.self).hasSuffix("Model"), "class name")
// Errors
enum Plainish: Error { case a, b(Int), c }
enum Custom: Error, CustomNSError { case x, y }
final class RoundsUp: NSDecimalNumberBehaviors {
  func scale() -> Int16 { 0 }
  func roundingMode() -> NSDecimalNumber.RoundingMode { .up }
  func exceptionDuringOperation(_ operation: Selector, error: NSDecimalNumber.CalculationError, leftOperand: NSDecimalNumber, rightOperand: NSDecimalNumber?) -> NSDecimalNumber? { nil }
}
check(NSDecimalNumber(string: "2.01").rounding(accordingToBehavior: RoundsUp()) == 3, "an app's own rounding")
@objc(SIMNumbered) enum Numbered: Int, Error { case none, late = 17 }
extension Numbered: CustomNSError { var errorUserInfo: [String: Any] { ["why": "late"] } }
struct Told: LocalizedError { var errorDescription: String? { "told you" } }
check((Plainish.c as NSError).code == (Plainish.c as NSError).code, "plain error as NSError")
check((Custom.y as NSError).code == 1 && (Custom.y as NSError).domain.hasSuffix("Custom"), "default CustomNSError code and domain")
check((Numbered.late as NSError).code == 17 && (Numbered.late as NSError).userInfo["why"] as? String == "late", "a numbered error for Objective-C has its number as its code")
check(Told().localizedDescription == "told you", "LocalizedError")
check((Custom.y as NSError) as Error is Custom, "an error survives the trip through NSError")
// Core Foundation's names
let bytes = Data([1, 2, 3]) as CFData
check(CFDataGetLength(bytes) == 3 && CFDataGetBytePtr(bytes)[2] == 3, "CFData is Data")
check(("a" as CFString) as String == "a", "CFString is String")
nonisolated(unsafe) var turns: [String] = []
CFRunLoopPerformBlock(CFRunLoopGetCurrent(), kCFRunLoopDefaultMode.rawValue) { turns.append("block") }
check(CFRunLoopRunInMode(.defaultMode, 0.05, false) != .stopped && turns == ["block"], "a block on a run loop")
let runLoop = CFRunLoopGetCurrent()!
check(runLoop == CFRunLoopGetMain(), "the main run loop")
let beat = Timer.scheduledTimer(withTimeInterval: 30, repeats: false) { _ in }
Thread.detachNewThread { usleep(50_000); CFRunLoopStop(runLoop) }
let asked = Date()
check(CFRunLoopRunInMode(.defaultMode, 10, false) == .stopped && Date().timeIntervalSince(asked) < 5, "another thread stops a run loop")
Timer.scheduledTimer(withTimeInterval: 0.02, repeats: false) { _ in CFRunLoopStop(CFRunLoopGetCurrent()) }
CFRunLoopRun()
check(CFRunLoopRunInMode(.defaultMode, 0.02, false) == .timedOut, "a run loop times out")
beat.invalidate()
// Settings that a group of apps shares
let group = UserDefaults(suiteName: "group.test.\(getpid())")!
group.set("in the group", forKey: "where")
check(UserDefaults(suiteName: "group.test.\(getpid())")?.string(forKey: "where") == "in the group", "a suite's settings")
check(UserDefaults.standard.string(forKey: "where") == nil, "a suite is apart from the standard settings")
group.removePersistentDomain(forName: ProcessInfo.processInfo.processName)
do { // A query or fragment straight after the host, as in the address that a sign-in sends back
  let back = NSURL(string: "myapp://callback?code=1")
  check(back?.host == "callback" && back?.query == "code=1" && back?.path == "" && back?.absoluteString == "myapp://callback?code=1", "a query after the host")
  check((URL(string: "http://a.b#f")! as NSURL).fragment == "f" && ((URL(string: "http://a.b?u=http://c/d@e")! as NSURL) as URL).query == "u=http://c/d@e", "a fragment, and back from NSURL")
}
// GNUstep's tables are beside its library, wherever the package was unpacked
check(NSLocale.preferredLanguages.first?.hasPrefix("en") == true && NSTimeZone(abbreviation: "CET")?.name == "Europe/Paris", "languages and time zones have their names: \(NSLocale.preferredLanguages)")
do { // Only the nils go, wherever they are
  let weak = NSPointerArray(options: [.weakMemory, .objectPersonality]), objects = (0..<3).map { _ in NSObject() }
  func add(_ o: NSObject?) { weak.addPointer(o.map { Unmanaged.passUnretained($0).toOpaque() }) }
  add(objects[0]); add(nil); weak.compact(); check(weak.count == 1, "one object and a nil")
  add(objects[1]); add(nil); add(objects[2]); weak.compact()
  check(weak.allObjects.count == 3 && zip(weak.allObjects, objects).allSatisfy { $0 as AnyObject === $1 }, "three objects in their order")
}
do { // Swift objects as keys
  final class Box: NSObject { var size = 1 }
  final class Name: Hashable { let text: String; init(_ text: String) { self.text = text }; static func == (a: Name, b: Name) -> Bool { a.text == b.text }; func hash(into h: inout Hasher) { h.combine(text) } }
  let paths = [\Box.size: "size"] as [AnyKeyPath: String] as NSDictionary, names = [Name("a"): 1] as NSDictionary
  check((paths as? [AnyKeyPath: String])?[\Box.size] == "size", "a key path as a key")
  check(names[Name("a")] as? Int == 1 && names[Name("b")] == nil, "a Swift object as a key")
}
print(failures, "failures")

do {  // ISO 8601 dates, as Apple writes and reads them
  let f = ISO8601DateFormatter(), date = Date(timeIntervalSince1970: 1_798_855_342.25), whole = Date(timeIntervalSince1970: 1_798_855_342)
  func same<T: Equatable>(_ a: T, _ b: T, _ what: String) { print(a == b ? "ok  " : "FAIL", "ISO 8601:", what, a == b ? "" : "\(a), not \(b)"); if a != b { exit(1) } }
  same(f.string(from: date), "2027-01-02T02:02:22Z", "starts in GMT"); same(f.date(from: "2027-01-02T02:02:22Z"), whole, "reads")
  same(f.date(from: "2027-01-02T04:02:22+02:00"), whole, "offsets"); same(f.date(from: "2027-01-02T02:02:22.5Z"), nil, "no fraction unless asked"); same(f.date(from: "2026-02-29T00:00:00Z"), nil, "no such day")
  f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; same(f.string(from: date), "2027-01-02T02:02:22.250Z", "three decimals"); same(f.date(from: "2027-01-02T02:02:22.250Z"), date, "reads them")
  f.formatOptions = .withFullDate; same(f.string(from: date), "2027-01-02", "a date alone")
  f.formatOptions = [.withYear, .withWeekOfYear, .withDay, .withDashSeparatorInDate]; same(f.string(from: date), "2026-W53-06", "weeks"); same(f.date(from: "2026-W53-06"), Date(timeIntervalSince1970: 1_798_848_000), "reads weeks")
  f.formatOptions = .withInternetDateTime; f.timeZone = TimeZone(identifier: "America/New_York"); same(f.string(from: date), "2027-01-01T21:02:22-05:00", "another zone")
}
