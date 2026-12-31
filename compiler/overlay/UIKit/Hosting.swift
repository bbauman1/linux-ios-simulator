// What SwiftUI and WebKit both need from UIKit to show their contents in the accessibility tree. With stock Swift, they get
// the same from uikit-bridge/Sources/UIKit/Hosting.swift.
import ObjectiveC

/// A view that stands for an element of the accessibility tree and that nobody sees.
public protocol _SIMAccessibilityRole: UIView {
  var _role: String { get }
  /// Where a tap works, in the view's coordinates, if that isn't its middle
  var _activation: CGPoint? { get }
  /// More fields for UI tests, as JSON
  var _testDetails: String? { get }
}
@MainActor public func _simUseRole(_ v: any _SIMAccessibilityRole) {
  func add(_ name: String, _ get: @escaping @MainActor (any _SIMAccessibilityRole) -> String?) {
    let block: @convention(block) (AnyObject) -> NSString? = { o in MainActor.assumeIsolated { (o as? any _SIMAccessibilityRole).flatMap(get).map { $0 as NSString } } }
    _ = class_addMethod(type(of: v), Selector(name), imp_implementationWithBlock(block), "@@:")
  }
  add("simAccessibilityRole") { $0._role }
  add("simActivation") { $0._activation.map { "{\($0.x), \($0.y)}" } }
  add("simTestDetails") { $0._testDetails }
}
