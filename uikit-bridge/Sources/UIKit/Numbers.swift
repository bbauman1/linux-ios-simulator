import CoreGraphics
import Foundation

// Apple's module lets apps count with these, as in `.required - 1`
extension UILayoutPriority {
  nonisolated public static func + (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue + b) }
  nonisolated public static func - (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue - b) }
  nonisolated public static func += (a: inout Self, b: Float) { a = a + b }
  nonisolated public static func -= (a: inout Self, b: Float) { a = a - b }
}
public struct UIAccessibilityPriority: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let low = Self(rawValue: "UIAccessibilityPriorityLow"), `default` = Self(rawValue: "UIAccessibilityPriorityDefault"), high = Self(rawValue: "UIAccessibilityPriorityHigh")
}
extension NSAttributedString.Key { public static let accessibilitySpeechAnnouncementPriority = NSAttributedString.Key("UIAccessibilitySpeechAttributeAnnouncementPriority") }
extension UIViewControllerTransitionCoordinator {
  @discardableResult public func animate(alongsideTransition animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: animation, completion: nil) }
}
