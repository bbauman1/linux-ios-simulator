// Lifetimes across the two languages, and what the Objective-C runtime knows about Swift's classes.
import Foundation

nonisolated(unsafe) var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failures += 1 } }

final class Plain { let n: Int; nonisolated(unsafe) static var alive = 0; init(_ n: Int) { self.n = n; Self.alive += 1 }; deinit { Self.alive -= 1 } }
final class Object: NSObject { nonisolated(unsafe) static var alive = 0; override init() { super.init(); Self.alive += 1 }; deinit { Self.alive -= 1 }
  override var description: String { "object" } }
final class Bytes: NSData, @unchecked Sendable {
  let values: [UInt8]
  init(values: [UInt8]) { self.values = values; super.init() }
  required init?(coder: NSCoder) { fatalError() }
  override var length: Int { values.count }
  override var bytes: UnsafeRawPointer { values.withUnsafeBytes { $0.baseAddress! } }
}
class Properties: NSObject { @objc(isOn) var on = true; @objc var name: String?; @objc let fixed = 1.5; @objc weak var other: NSObject?; var swiftOnly = 1; class Inner: NSObject {} }
extension Properties { @objc var fromExtension: Int { 7 } }

func attributes(_ name: String) -> String? { class_getProperty(Properties.self, name).flatMap { property_getAttributes($0) }.map { String(cString: $0) } }
nonisolated(unsafe) var key = 0

@inline(never) func words(_ s: String) -> [String] { [s + " with a tail that is too long to be stored in place"] }

final class Watched: NSObject { @objc dynamic var level = 0 }
final class Watcher: NSObject {
  var seen = 0
  override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { seen += 1 }
}

@main struct Main {
  static func main() {
    // Objects as variable arguments stay owned by the caller.
    autoreleasepool {
      let object = Object(), text = NSString(string: "a longer text that is not stored in the pointer")
      for _ in 0..<2000 { autoreleasepool { _ = String(format: "%@ %@", object, text) } }
      check(Object.alive == 1 && String(format: "%@ %@", object, text).hasPrefix("object a longer"), "objects as %@")
    }
    check(Object.alive == 0, "objects as %@ are freed afterwards")

    // Weak references that Objective-C keeps to Swift objects.
    let table = NSMapTable<NSObject, Plain>(keyOptions: [], valueOptions: .weakMemory), one = NSNumber(value: 1)
    var plain: Plain? = Plain(5)
    table.setObject(plain!, forKey: one)
    check(autoreleasepool { table.object(forKey: one)?.n } == 5, "weak table finds a Swift object")
    plain = nil
    check(Plain.alive == 0, "weak table doesn't keep it")
    check(autoreleasepool { table.object(forKey: one) } == nil, "weak table forgets it")
    for i in 0..<2000 { let p = Plain(i); table.setObject(p, forKey: one); if i % 3 == 0 { _ = Plain(1) } }
    check(autoreleasepool { table.object(forKey: one) } == nil && Plain.alive == 0, "weak table, many times")

    // Objects attached to a Swift object.
    var host: Plain? = Plain(1)
    autoreleasepool { objc_setAssociatedObject(host!, &key, Object(), .OBJC_ASSOCIATION_RETAIN) }
    check(Object.alive == 1 && host?.n == 1, "attached object lives")
    host = nil
    check(Object.alive == 0 && Plain.alive == 0, "attached object goes with its host")

    // A class cluster's subclass that keeps its own bytes.
    let bytes = Bytes(values: [1, 2, 3])
    check(bytes.length == 3 && Data(referencing: bytes) == Data([1, 2, 3]), "subclass of NSData")
    check(NSData().length == 0 && NSMutableData().length == 0, "empty NSData")

    // A session keeps the queue that it was given.
    weak var given: OperationQueue?
    let session = { () -> URLSession in let queue = OperationQueue(); given = queue; return URLSession(configuration: .default, delegate: nil, delegateQueue: queue) }()
    check(given != nil && session.delegateQueue === given, "queue of a session")

    // An object that goes away while it is observed.
    let observer = Watcher()
    weak var watched: Watched?
    autoreleasepool { let w = Watched(); watched = w; w.addObserver(observer, forKeyPath: "level", options: .new, context: nil); w.level = 3 }
    check(observer.seen == 1 && watched == nil, "observed object goes away")

    // The storage of such arrays is a class that the compiler specialized in advance.
    var total = 0
    for i in 0..<100 { var all = [words("\(i)")]; all += [words("x"), words("y")]; all.append(words("z")); total += all.count }
    check(total == 400, "arrays in a growing array")
    DispatchQueue.concurrentPerform(iterations: 64) { i in var a = [[i]]; a += [[i], [i]]; var b = [Set([i])]; b += [[i]]; precondition(a.count + b.count == 5) }

    // The properties the runtime lists.
    var count: UInt32 = 0
    let list = class_copyPropertyList(Properties.self, &count)!
    let names = Set((0..<Int(count)).map { String(cString: property_getName(list[$0])) }); free(list)
    check(names == ["isOn", "name", "fixed", "other", "fromExtension"], "property names \(names.sorted())")
    check(attributes("name")?.hasPrefix("T@\"NSString\",N,C") == true, "text property \(attributes("name") ?? "")")
    check(attributes("fixed")?.hasPrefix("Td,N,R") == true, "constant property \(attributes("fixed") ?? "")")
    check(attributes("other")?.contains(",W") == true, "weak property \(attributes("other") ?? "")")
    check(property_copyAttributeValue(class_getProperty(Properties.self, "name")!, "T").map { String(cString: $0) } == "@\"NSString\"", "property type")

    // Names of Swift classes.
    let module = String(reflecting: Properties.self).split(separator: ".")[0]
    check(NSStringFromClass(Properties.self) == "\(module).Properties", "class name \(NSStringFromClass(Properties.self))")
    check(NSClassFromString("\(module).Properties") === Properties.self && NSClassFromString("\(module).Nothing") == nil, "class by name")
    check(NSStringFromClass(NSData.self) == "NSData" && NSClassFromString("NSData") === NSData.self, "Objective-C class name")
    check(NSStringFromClass(Properties.Inner.self).hasPrefix("_TtCC") && NSClassFromString(NSStringFromClass(Properties.Inner.self)) === Properties.Inner.self, "class inside a class")
    check(Properties().description.hasPrefix("<\(module).Properties: 0x"), "description \(Properties().description)")
    print(failures == 0 ? "all ok" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
  }
}
