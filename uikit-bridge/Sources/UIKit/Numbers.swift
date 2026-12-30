import CoreGraphics
import Foundation

// Apple's module lets apps count with these, as in `.required - 1`
extension UILayoutPriority {
  nonisolated public static func + (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue + b) }
  nonisolated public static func - (a: Self, b: Float) -> Self { Self(rawValue: a.rawValue - b) }
  nonisolated public static func += (a: inout Self, b: Float) { a = a + b }
  nonisolated public static func -= (a: inout Self, b: Float) { a = a - b }
}
extension UIViewControllerTransitionCoordinator {
  @discardableResult public func animate(alongsideTransition animation: ((any UIViewControllerTransitionCoordinatorContext) -> Void)?) -> Bool { animate(alongsideTransition: animation, completion: nil) }
}
