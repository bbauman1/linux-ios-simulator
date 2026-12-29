// Swift's Notification value and the closure-friendly parts of NotificationCenter.
import FoundationEssentials

public struct Notification: _FoundationValue, Equatable, Hashable, CustomStringConvertible {
  public typealias Name = NSNotification.Name
  public typealias _ObjectiveCType = NSNotification
  public var name: Name
  public var object: Any?
  public var userInfo: [AnyHashable: Any]?
  public init(name: Name, object: Any? = nil, userInfo: [AnyHashable: Any]? = nil) {
    self.name = name; self.object = object; self.userInfo = userInfo
  }
  public func _bridgeToObjectiveC() -> NSNotification { NSNotification(name: name, object: object, userInfo: userInfo) }
  public init?(_bridging source: NSNotification) {
    self.init(name: source.name, object: source.object, userInfo: source.userInfo)
  }
  /// As on Apple's systems, equality is the Objective-C object's.
  public static func == (a: Notification, b: Notification) -> Bool { a._bridgeToObjectiveC().isEqual(b._bridgeToObjectiveC()) }
  public func hash(into h: inout Hasher) { h.combine(name) }
  public var description: String {
    "name = \(name.rawValue)" + (object.map { ", object = \($0)" } ?? "") + (userInfo.map { ", userInfo = \($0)" } ?? "")
  }
}
