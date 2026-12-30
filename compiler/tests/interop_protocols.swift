// Protocols written in Swift, handed to Objective-C code as `SomeProtocol.self`.
import Foundation
nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failed += 1 } }

@objc(SIMWalker) protocol Walker: NSObjectProtocol { func walk(_ steps: Int) -> Int; @objc optional func rest(); var name: String { get } }
@objc protocol Runner: Walker { static func fastest() -> Runner; func run(_ block: @escaping @convention(block) (NSString, Int) -> Bool, then: ((Error?) -> Void)?) }
@objc protocol Unused { func never(_ value: [String: Any]?, _ size: CGSize) async throws -> String }
final class Dog: NSObject, Runner {
  func walk(_ steps: Int) -> Int { steps * 4 }
  let name = "Rex"
  static func fastest() -> Runner { Dog() }
  func run(_ block: @escaping @convention(block) (NSString, Int) -> Bool, then: ((Error?) -> Void)?) {}
}
let dog: AnyObject = Dog()
check(NSStringFromProtocol(Walker.self) == "SIMWalker", "name of a protocol: \(NSStringFromProtocol(Walker.self))")
check(NSStringFromProtocol(Unused.self).contains("Unused"), "a protocol that no class has: \(NSStringFromProtocol(Unused.self))")
check(objc_getProtocol("SIMWalker") === (Walker.self as Protocol), "the runtime's own protocol")
check(dog.conforms(to: Walker.self) && dog.conforms(to: Runner.self) && !dog.conforms(to: Unused.self), "conforms(to:)")
check(protocol_conformsToProtocol(Runner.self, Walker.self) && !protocol_conformsToProtocol(Walker.self, Runner.self), "one protocol in another")
check(protocol_getMethodDescription(Walker.self, #selector(Walker.walk(_:)), true, true).name != nil, "a required method's description")
check(protocol_getMethodDescription(Walker.self, #selector(Walker.rest), false, true).name != nil, "an optional method's description")
check(protocol_getMethodDescription(Walker.self, #selector(Walker.rest), true, true).name == nil, "an optional method isn't a required one")
var count: UInt32 = 0
let list = protocol_copyMethodDescriptionList(Runner.self, true, true, &count)
check(count >= 1, "list of methods: \(count)"); free(list)
check((dog as? Walker)?.walk(2) == 8 && dog is Runner && !(dog is Unused), "casts")
check((Walker.self as AnyObject) === (Walker.self as Protocol), "as an object")
var byProtocol: [ObjectIdentifier: String] = [:]
byProtocol[ObjectIdentifier(Walker.self as Protocol)] = "walker"
check(byProtocol[ObjectIdentifier(objc_getProtocol("SIMWalker")!)] == "walker", "as a key")
exit(failed == 0 ? 0 : 1)
