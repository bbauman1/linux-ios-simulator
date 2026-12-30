// Extensions with Objective-C methods, of classes that Swift sets up only at their first use because their parent is generic
import Foundation
nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failed += 1 } }

@objc protocol Source: NSObjectProtocol { func count(in list: NSObject) -> Int; @objc optional func title(_ section: Int) -> String? }
class Proxy<Parent: AnyObject, Delegate>: NSObject { weak var parent: Parent?; var delegates: [Delegate] = []; init(_ parent: Parent) { self.parent = parent } }
class ListProxy: Proxy<NSObject, Source> {}
extension ListProxy: Source { func count(in list: NSObject) -> Int { list === parent ? 7 : 0 } }
extension ListProxy { @objc func more() -> String { "more" }; @objc class func made() -> String { "by the class" }; @objc var size: Int { 3 } }
final class Quiet: Proxy<NSString, Int> {}
extension Quiet: Source { func count(in list: NSObject) -> Int { 1 }; func title(_ section: Int) -> String? { "section \(section)" } }

let list = NSObject(), proxy = ListProxy(list), object: AnyObject = proxy
check(proxy.responds(to: #selector(Source.count(in:))) && !proxy.responds(to: #selector(Source.title(_:))), "responds to the extension's methods")
check((object as? Source)?.count(in: list) == 7, "called through the protocol")
check(proxy.conforms(to: Source.self), "conforms to the protocol")
check(proxy.perform(#selector(ListProxy.more))?.takeUnretainedValue() as? String == "more", "a second extension")
check((ListProxy.self as AnyObject).perform(#selector(ListProxy.made))?.takeUnretainedValue() as? String == "by the class", "a class method")
check(proxy.value(forKey: "size") as? Int == 3, "a property")
let quiet: Source = Quiet("x" as NSString)
check(quiet.title?(2) == "section 2" && quiet.count(in: list) == 1, "another class")
exit(failed == 0 ? 0 : 1)
