import Foundation
/// A class of a framework that is written in Swift here, and in Objective-C at Apple. What a subclass in Objective-C overrides has to be dynamic:
/// that one has no table of Swift methods. The rest is final. A Swift class below it isn't possible.
@objc(Elder) open class Elder: NSObject {
  @objc public final let years: Int
  final var log = ["elder"]
  @objc public init(years: Int) { self.years = years; super.init(); greet() }
  @objc public required dynamic convenience init(born year: Int) { self.init(years: 2026 - year) }
  @objc open dynamic func greet() { log.append("hello") }
  @objc open dynamic class func kind() -> String { "elder" }
  @objc public final var story: String { "\(type(of: self).kind()) \(years) \(log.joined(separator: ","))" }
  @objc open dynamic class func origin() -> String { "from " + NSStringFromClass(self) }
  deinit { print("ok   gone \(years)") }
}
/// Without a name for Objective-C: the header gives it the mangled one, and clang still links to the short one.
open class Cousin: NSObject { @objc open dynamic class func word() -> String { "cousin" } }
