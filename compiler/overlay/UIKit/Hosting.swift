// What more than one of our modules needs from UIKit: SwiftUI's host and WebKit. With stock Swift, they get the same from
// uikit-bridge/Sources/UIKit/Hosting.swift.
import Foundation
import ObjectiveC

/// A view that stands for an element of the accessibility tree and that nobody sees.
public protocol _SIMAccessibilityRole: UIView {
  var _role: String { get }
  /// Where a tap works, in the view's coordinates, if that isn't its middle
  var _activation: CGPoint? { get }
  /// More fields for UI tests, as JSON
  var _testDetails: String? { get }
}
@MainActor private var withRoles: Set<ObjectIdentifier> = []
@MainActor public func _simUseRole(_ v: any _SIMAccessibilityRole) {
  guard withRoles.insert(ObjectIdentifier(type(of: v))).inserted else { return }
  func add(_ name: String, _ value: @escaping @MainActor (any _SIMAccessibilityRole) -> String?) {
    let get: @convention(block) (AnyObject) -> NSString? = { o in
      MainActor.assumeIsolated { (o as? any _SIMAccessibilityRole).flatMap(value).map { $0 as NSString } }
    }
    // UIView has them as well, so what counts is whether this class itself got them.
    _ = class_addMethod(type(of: v), Selector(name), imp_implementationWithBlock(get), "@@:")
  }
  add("simAccessibilityRole") { $0._role }
  add("simActivation") { $0._activation.map { "{\($0.x), \($0.y)}" } }
  add("simTestDetails") { $0._testDetails }
}
