// Swift subclasses of Foundation's class families, which bring only the few methods that Apple asks for.
import Foundation
class A: NSAttributedString, @unchecked Sendable { let t: String; init(t: String) { self.t = t; super.init() }; required init?(coder: NSCoder) { fatalError() }; override var string: String { t }
  override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [NSAttributedString.Key: Any] { r?.pointee = NSRange(location: 0, length: t.utf16.count); return [:] } }
class M: NSMutableAttributedString, @unchecked Sendable { let s = NSMutableAttributedString(string: "m"); override init() { super.init() }; required init?(coder: NSCoder) { fatalError() }; override var string: String { s.string }
  override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [NSAttributedString.Key: Any] { s.attributes(at: i, effectiveRange: r) } 
  override func replaceCharacters(in r: NSRange, with t: String) { s.replaceCharacters(in: r, with: t) }; override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range: NSRange) { s.setAttributes(a, range: range) } }
class D: NSDate, @unchecked Sendable { let v: Double; init(v: Double) { self.v = v; super.init() }; required init?(coder: NSCoder) { fatalError() }; override var timeIntervalSinceReferenceDate: Double { v } }
class S: NSString, @unchecked Sendable { var t: [UInt16] = []; override var length: Int { t.count }; override func character(at i: Int) -> unichar { t[i] } }
class R: NSArray, @unchecked Sendable { var n = 0; override var count: Int { n }; override func object(at i: Int) -> Any { i * i } }
class K: NSDictionary, @unchecked Sendable { var d: [String: Int] = [:]; override var count: Int { d.count }; override func object(forKey k: Any) -> Any? { d[k as! String] }; override func keyEnumerator() -> NSEnumerator { (Array(d.keys) as NSArray).objectEnumerator() } }
class Q: NSMutableURLRequest, @unchecked Sendable { override init(url: URL, cachePolicy: NSURLRequest.CachePolicy, timeoutInterval: TimeInterval) { super.init(url: url, cachePolicy: cachePolicy, timeoutInterval: timeoutInterval); setValue("1", forHTTPHeaderField: "Mine") }
  required init?(coder: NSCoder) { fatalError() } }
func mk(_ t: String) -> S { let s = S(); s.t = Array(t.utf16); return s }
func mr(_ n: Int) -> R { let r = R(); r.n = n; return r }
func mk1() -> K { let k = K(); k.d = ["a": 1]; return k }
var bad = 0
func check(_ ok: Bool, _ what: String) { if !ok { bad += 1 }; print(ok ? "ok  " : "FAIL", what) }
let m = M(); m.append(NSAttributedString(string: "xyz"))
check(A(t: "abc").length == 3 && m.string == "mxyz" && m.length == 4, "attributed strings")
check(D(v: 5).timeIntervalSinceReferenceDate == 5 && D(v: 5).compare(Date(timeIntervalSinceReferenceDate: 6)) == .orderedAscending, "a date")
let s = mk("abc")
check(mk("héllo").uppercased == "HÉLLO" && s.substring(from: 1) == "bc" && s.range(of: "c").location == 2 && s.isEqual("abc") && ("abc" as NSString).isEqual(s), "a string")
check((mr(4) as! [Int]) == [0, 1, 4, 9] && mr(3).contains(4) && mr(3).map { $0 as! Int } == [0, 1, 4], "an array")
check((mk1() as! [String: Int]) == ["a": 1], "a dictionary")
check((Q(url: URL(string: "https://a.example/")!) as URLRequest).value(forHTTPHeaderField: "Mine") == "1", "a request that inherits the short initializer")
let f = NumberFormatter(); f.numberStyle = .decimal; f.locale = Locale(identifier: "de_DE")
let c = NumberFormatter(); c.numberStyle = .currency; c.locale = Locale(identifier: "en_US")
check(f.string(from: 1234567.891) == "1.234.567,891" && f.number(from: "3,5") == 3.5 && f.number(from: "12abc") == nil, "numbers in German")
check(c.string(from: 1234.5) == "$1,234.50" && { c.currencyCode = "EUR"; return c.string(from: 3) == "€3.00" }(), "money")
check(String(cString: NSNumber(value: true).objCType) == "c", "a Bool's type")
// Fields whose size is only known at run time: the object has room for them.
final class Waits: NSObject { let a = 1; var b: AsyncThrowingStream<Data, any Error>.Continuation?; var c: CheckedContinuation<Data, any Error>?; var d = 7 }
do {
  let w = Waits(); w.d = 9; var n: UInt32 = 0; let v = class_copyIvarList(Waits.self, &n)!, last = v[Int(n) - 1]
  if let methods: UnsafeMutablePointer<Method> = class_copyMethodList(NSString.self, nil) { free(methods) }  // as Apple declares it
  check(n == 4 && ivar_getOffset(last) + 8 <= class_getInstanceSize(Waits.self), "room for every field: \(ivar_getOffset(last)), \(class_getInstanceSize(Waits.self))")
}
// An extension's class method reaches the one of the class above
check(NSCountedSet.description() == "own NSCountedSet" && Counted.description().hasPrefix("my own "), "super in a class method of an extension")
print(bad, "failures"); exit(bad == 0 ? 0 : 1)
extension NSCountedSet { open override class func description() -> String { "own " + super.description() } }
final class Counted: NSCountedSet { override class func description() -> String { "my " + super.description() } }
