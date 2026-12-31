import Family
import Foundation
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { exit(1) } }
do {
  let kid = Kid(years: 7)
  check(kid.greetings == 1 && kid.toy == "ball 1", "an initializer in Swift calls Objective-C's method")
  check(kid.story == "elder's kid 7 elder,hello", "Swift's fields next to Objective-C's: \(kid.story)")
  check(Kid(born: 2000).years == 26, "an inherited initializer")
  let type: Elder.Type = Kid.self
  check(NSStringFromClass(type) == "Kid" && (kid as Elder) is Kid, "its class")
}
check(Kid.origin() == "from Kid", "a class method of the superclass knows the subclass: \(Kid.origin())")
check(Kid.cousins() == "cousinFamily.Cousin" && Nephew.word() == "cousin", "a Swift class without a name for Objective-C: \(Kid.cousins())")
check(NSClassFromString("Kid") as? Elder.Type != nil, "found by name")
