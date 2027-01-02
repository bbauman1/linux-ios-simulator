// Work on many threads at once, much of it for the first time. Each part checks its results, and most faults here crash instead.
import Foundation
import Dispatch
// Everything here is used first by many threads at once.
class A0: NSObject { @objc dynamic var n = 0; weak var other: A0? }
class A1: A0 { @objc dynamic var text = "a"; @objc func hello() -> String { "A1" } }
class A2: A1 { override func hello() -> String { "A2" } }
class G<T>: NSObject { var v: T; init(_ v: T) { self.v = v } }
final class P { var a = [Int](); weak var w: A0?; unowned let u: A0; init(_ u: A0) { self.u = u; w = u } }
@objc protocol Speaks { @objc optional func hello() -> String }
extension A1: Speaks {}
func run(_ name: String, _ rounds: Int, _ body: @escaping @Sendable (Int) -> Bool) {
  let bad = NSLock(); nonisolated(unsafe) var failures = 0
  DispatchQueue.concurrentPerform(iterations: rounds) { i in if !body(i) { bad.withLock { failures += 1 } } }
  print(failures == 0 ? "ok  " : "FAIL", name, failures)
}
let key = malloc(1)!
run("first use of classes", 64) { i in
  let a = A2(); let g = G([i]), h = G("x\(i)"), k = G(a)
  return a.hello() == "A2" && g.v == [i] && h.v.hasPrefix("x") && k.v === a && NSStringFromClass(type(of: g)).isEmpty == false && (a as AnyObject) is Speaks
}
run("objects and weak references", 40000) { i in
  let a = A2(), b = A1(); a.other = b; b.other = a
  let p = P(a); a.n = i; return p.w === a && p.u.n == i && a.other === b
}
let shared = A2()
run("weak references to one object that goes away", 3000) { i in
  weak var w: A0?; let q = DispatchQueue.global()
  do { let o = A0(); w = o; let g = DispatchGroup(); for _ in 0..<3 { q.async(group: g) { [weak o] in _ = o?.n } }; if i % 100 == 0 { g.wait() } }
  _ = w?.n; return true
}
run("associated objects", 20000) { i in
  let o = NSObject(); objc_setAssociatedObject(o, key, NSNumber(value: i), .OBJC_ASSOCIATION_RETAIN)
  objc_setAssociatedObject(shared, key, NSNumber(value: i), .OBJC_ASSOCIATION_RETAIN)
  return (objc_getAssociatedObject(o, key) as? Int) == i && objc_getAssociatedObject(shared, key) is Int
}
run("observing", 5000) { i in
  let a = A1(); nonisolated(unsafe) var seen = 0
  let t = a.observe(\.n, options: .new) { _, c in seen += c.newValue ?? 0 }
  a.n = 3; a.n = 4; t.invalidate(); a.n = 5; return seen == 7
}
run("bridging", 20000) { i in
  let d = ["a": i, "b": i + 1] as NSDictionary, s = NSMutableArray(array: ["x\(i)", i, 2.5])
  return (d as? [String: Int])?["b"] == i + 1 && (s[0] as? String) == "x\(i)" && (s.copy() as! NSArray).count == 3 && "é\(i)".uppercased() as NSString == "É\(i)" as NSString
}
run("notifications", 5000) { i in
  let c = NotificationCenter.default, o = NSObject(); nonisolated(unsafe) var n = 0
  let t = c.addObserver(forName: .init("n"), object: o, queue: nil) { _ in n += 1 }
  c.post(name: .init("n"), object: o); c.removeObserver(t); c.post(name: .init("n"), object: o); return n == 1
}
run("formatters, dates and expressions", 1500) { i in
  let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.timeZone = TimeZone(identifier: "UTC"); f.locale = Locale(identifier: "en_US_POSIX")
  let r = try! NSRegularExpression(pattern: "[0-9]+"); let s = "a\(i)b"
  return f.string(from: Date(timeIntervalSince1970: Double(i) * 86400)).count == 10 && r.firstMatch(in: s, range: NSRange(location: 0, length: s.utf16.count))?.range.length == "\(i)".count
}
run("json", 3000) { i in
  let d = try! JSONSerialization.data(withJSONObject: ["a": [i, "b", NSNull()]]); return ((try! JSONSerialization.jsonObject(with: d) as! [String: Any])["a"] as! [Any])[0] as? Int == i
}
run("user defaults", 2000) { i in let u = UserDefaults.standard; u.set(i, forKey: "k\(i % 20)"); return u.object(forKey: "k\(i % 20)") is Int }
run("selectors and methods made at run time", 3000) { i in
  let s = NSSelectorFromString("made\(i):"); let c: AnyClass = A0.self
  let imp = imp_implementationWithBlock({ (_: AnyObject, v: Int) -> Int in v + i } as @convention(block) (AnyObject, Int) -> Int)
  class_addMethod(c, s, imp, "q@:q"); return shared.responds(to: s)
}
run("classes made at run time", 1500) { i in
  let name = "Made\(i)"; guard let c = objc_allocateClassPair(A1.self, name, 0) else { return false }
  let imp = imp_implementationWithBlock({ (_: AnyObject) -> NSString in name as NSString } as @convention(block) (AnyObject) -> NSString)
  class_addMethod(c, #selector(A1.hello), imp, "@@:"); objc_registerClassPair(c)
  let o = (c as! NSObject.Type).init(); return (o as AnyObject).hello?() == name && NSClassFromString(name) === c && o is A1
}
class S0: NSObject { @objc dynamic func one() -> Int { 1 }; @objc dynamic func two() -> Int { 2 } }
run("methods exchanged while others call them", 20000) { i in
  let o = S0()
  if i % 50 == 0 { method_exchangeImplementations(class_getInstanceMethod(S0.self, #selector(S0.one))!, class_getInstanceMethod(S0.self, #selector(S0.two))!) }
  return (1...2).contains(o.one()) && (1...2).contains(o.two())
}
class K0: NSObject { @objc dynamic var a = 0; @objc dynamic var b = 0; @objc dynamic var sum: Int { a + b }; @objc class func keyPathsForValuesAffectingSum() -> Set<String> { ["a", "b"] } }
let watched = K0()
run("observing one object, and dependent keys", 2000) { i in
  let t = watched.observe(\.sum) { _, _ in }; watched.a = i; t.invalidate()
  let k = K0(); nonisolated(unsafe) var n = 0; let u = k.observe(\.sum, options: .new) { _, _ in n += 1 }; k.a = 1; k.b = 2; u.invalidate(); return n == 2
}
let numbers = NumberFormatter(); numbers.numberStyle = .decimal; numbers.locale = Locale(identifier: "en_US")
let dates = DateFormatter(); dates.dateFormat = "yyyy"; dates.timeZone = TimeZone(identifier: "UTC"); dates.locale = Locale(identifier: "en_US_POSIX")
run("formatters that threads share", 5000) { i in
  numbers.string(from: NSNumber(value: 1_000_000 + i))?.hasPrefix("1,0") == true && dates.string(from: Date(timeIntervalSince1970: 86400 * 400)) == "1971" && dates.date(from: "1999") != nil
}
let cache = NSCache<NSString, NSNumber>(); cache.countLimit = 50
run("caches", 10000) { i in cache.setObject(NSNumber(value: i), forKey: "k\(i % 90)" as NSString); _ = cache.object(forKey: "k\((i * 7) % 90)" as NSString); if i % 500 == 0 { cache.removeAllObjects() }; return true }
run("attributed texts", 3000) { i in
  let k = NSAttributedString.Key("k\(i % 30)"); let a = NSMutableAttributedString(string: "hello \(i)", attributes: [k: i])
  a.addAttribute(.init("z"), value: "v\(i % 9)", range: NSRange(location: 0, length: 3)); a.append(NSAttributedString(string: "!"))
  return a.attribute(k, at: 4, effectiveRange: nil) as? Int == i && a.string.hasSuffix("!")
}
let stamps = DateFormatter(); stamps.locale = Locale(identifier: "en_US_POSIX"); stamps.timeZone = dates.timeZone; stamps.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
var oneCalendar = Calendar(identifier: .gregorian); oneCalendar.timeZone = dates.timeZone!
let iso = ISO8601DateFormatter()
run("one ISO 8601 formatter", 3000) { i in
  let text = String(format: "2026-%02d-%02dT%02d:10:20Z", 1 + i % 12, 1 + i % 28, i % 24)
  return iso.date(from: text).map(iso.string(from:)) == text
}
run("reading dates with one formatter and one calendar", 3000) { [oneCalendar] i in
  let text = String(format: "2026-%02d-%02dT%02d:10:20.000Z", 1 + i % 12, 1 + i % 28, i % 24)
  guard let date = stamps.date(from: text), stamps.string(from: date) == text else { return false }
  let parts = oneCalendar.dateComponents([.month, .day, .hour], from: date)
  return parts.month == 1 + i % 12 && parts.day == 1 + i % 28 && parts.hour == i % 24 && numbers.number(from: numbers.string(from: NSNumber(value: 1000 + i))!) == NSNumber(value: 1000 + i)
}
run("files", 1500) { i in
  let u = FileManager.default.temporaryDirectory.appendingPathComponent("threads-\(getpid())-\(i)"); defer { try? FileManager.default.removeItem(at: u) }
  try! Data("x\(i)".utf8).write(to: u, options: .atomic); return (try? String(contentsOf: u, encoding: .utf8)) == "x\(i)" && FileManager.default.fileExists(atPath: u.path)
}
run("predicates, sorting and archives", 1500) { i in
  let all = NSArray(array: (0..<20).map { ["n": $0] }); let p = NSPredicate(format: "n > %d", i % 20)
  let d = try! NSKeyedArchiver.archivedData(withRootObject: ["a", i] as NSArray, requiringSecureCoding: false)
  let back = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSString.self, NSNumber.self], from: d) as? NSArray
  return all.filtered(using: p).count == 19 - i % 20 && back?[1] as? Int == i
}
let work = OperationQueue(); work.maxConcurrentOperationCount = 8
nonisolated(unsafe) var finished = 0; let finishedLock = NSLock()
for i in 0..<3000 { let o = BlockOperation { finishedLock.withLock { finished += 1 } }; if i % 10 == 0 { let p = BlockOperation {}; o.addDependency(p); work.addOperation(p) }; work.addOperation(o) }
work.waitUntilAllOperationsAreFinished(); print(finished == 3000 ? "ok  " : "FAIL", "operations", finished)
actor Counter { var n = 0; func add() { n += 1 } }
func many() async -> Int { await withTaskGroup(of: Int.self) { g in for i in 0..<5000 { g.addTask { let a = A2(); a.n = i; await Task.yield(); return a.n } }; return await g.reduce(0, +) } }
let sum = await many(); print(sum == 12497500 ? "ok  " : "FAIL", "tasks", sum)
let counter = Counter(); await withTaskGroup(of: Void.self) { g in for _ in 0..<5000 { g.addTask { await counter.add() } } }
let counted = await counter.n; print(counted == 5000 ? "ok  " : "FAIL", "an actor", counted)
