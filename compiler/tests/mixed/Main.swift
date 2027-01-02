import Foundation

@objc enum Mode: Int { case slow, fast }

@objc protocol CounterDelegate: NSObjectProtocol {
  @objc(counter:didChangeTo:) func counter(_ counter: Counter, didChangeTo value: Int)
}
struct Oops: Error, CustomNSError { var errorCode: Int; static var errorDomain = "Mixed" }

@objc(Counter) class Counter: NSObject {
  @objc private(set) var value: Int
  @objc weak var delegate: CounterDelegate?
  @objc var onChange: ((Int) -> Void)?
  @objc var labels: [String] { ["one", "two"] }
  @objc init(start: Int) { value = start }
  @objc func increment() { value += 1; delegate?.counter(self, didChangeTo: value); onChange?(value) }
  @objc class func makeDefault() -> Counter { Counter(start: 100) }
  @objc(failWithCode:error:) func fail(code: Int) throws { throw Oops(errorCode: code) }
}

@objc(Fancy) class Fancy: LegacyStore {
  var extra = [1, 2, 3]
  override var name: String { get { "fancy" } set {} }
}

var bad = 0
func check(_ ok: Bool, _ what: String) { if !ok { bad += 1 }; print(ok ? "ok  " : "FAIL", what) }

@main struct Main {
  static func main() {
    let s = LegacyStore(name: "db")
    check(s.name == "db" && s.items() == ["a", "b"], "Swift uses an ObjC class")
    do { try s.saveValue("x"); check(s.saves == 1, "ObjC BOOL+NSError method succeeds") } catch { check(false, "unexpected throw") }
    do { try s.saveValue(""); check(false, "should throw") } catch let e as NSError {
      check(e.code == 42 && e.localizedDescription == "empty value", "NSError becomes a Swift throw")
    }
    var got = ""
    s.fetch { name, count in got = "\(name)\(count)" }
    check(got == "db7", "Swift closure as an ObjC block")
    let q = DispatchQueue(label: "app"), g = DispatchGroup()
    s.queue = q; s.makeQueue = { DispatchQueue(label: "made \($0)") }
    check(s.queue === q && s.same(q) === q && s.makeQueue?(3).label == "made 3", "queues as ObjC properties, arguments and block results")
    let before = s.saves; s.save(in: g); g.wait()
    check(s.saves == before + 1, "ObjC code uses a queue and group from Swift")
    let f = Fancy(name: "z")
    check(f.describe() == "<fancy>" && f.extra.count == 3, "Swift subclass of an app's ObjC class")
    check(hashOf(Matrix()) == 77 && hashOf(NSObject()) != 77, "ObjC code finds an override whose types Swift writes differently")
    check((0..<9).allSatisfy { _ in Int(bitPattern: Unmanaged.passUnretained(Matrix()).toOpaque()) % 16 == 0 } && Matrix().v.w == 4, "an object can hold vectors")
    let deep = Third(); deep.name = "third"
    check(deep.first == [1] && deep.action?() == 5 && deep.last == "end" && deep.name == "third" && deep.saves == 0, "fields two levels below an ObjC class")
    let deeper = Fourth(); deeper.name = "fourth"; deeper.more.append(3)
    check(deeper.first == [1] && deeper.last == "end" && deeper.more == [2, 3] && deeper.name == "fourth", "and three")
    let text: NSString = "abc", kept = sameText(text); let name: String = sameName("x")
    check(lengthOf(text) == 3 && lengthOf("abcd" as CFString) == 4 && (kept as Any) is NSString && countOf([1, 2] as CFArray, nil) == 2 && name == "x", "C functions take Core Foundation's types as objects, and other names as Swift's values")
    let objc = Int(runObjCSide())
    print(bad + objc, "failures")
  }
}

class Matrix: NSObject { var v = SIMD4<Float>(1, 2, 3, 4), n = 1, w = SIMD4<Double>(repeating: 2); override var hash: Int { 77 } }
/// Without a name for Objective-C: the header gives it the mangled one, and clang still links to the short one.
class Unnamed: NSObject { @objc class func word() -> String { "unnamed" } }
class Second: LegacyStore { var first = [1] }
class Third: Second { var action: (() -> Int)? = { 5 }, start = ContinuousClock.now, last = "end" }
class Fourth: Third { var more = [2] }
