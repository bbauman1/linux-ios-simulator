// A framework with a stable interface. V2 is a later version that apps built against the first one must still run with.
import Foundation
@objc public protocol KitDelegate { @objc optional func kitDidChange(_ kit: Gadget) }
open class Gadget: NSObject {
  #if V2
  var added = [1, 2, 3]; public var extra: String = "extra"
  #endif
  @objc public dynamic var title: String
  public var url: URL?
  @objc public weak var delegate: KitDelegate?
  public init(title: String) { self.title = title; super.init() }
  @objc open func describe() -> String { "Kit \(title)" }
  open var level: Int { 1 }
  public func change() { title += "!"; delegate?.kitDidChange?(self) }
}
public struct Size: Codable, Hashable { public var w = 1.0
  #if V2
  var hidden = "x"
  #endif
  public var h = 2.0; public init() {} }
public enum Mode: String, CaseIterable { case a, b
  #if V2
  case c
  #endif
}
open class Box<T>: NSObject { public var value: T; public init(_ v: T) { value = v }; open func get() -> T { value } }
extension NSString { @objc public func kitShout() -> String { (self as String).uppercased() + "!" } }
open class Plain { public init() {}; open func name() -> String { "plain" }
  #if V2
  var more = "more"; open func later() -> Int { 2 }
  #endif
}
