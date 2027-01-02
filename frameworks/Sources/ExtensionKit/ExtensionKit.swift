// The names of Apple's ExtensionKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("ExtensionKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol AppExtensionScene {
  var body: Self.Body { get }
  associatedtype Body
}
public struct PrimitiveAppExtensionScene: @unchecked Sendable {
  private var _body: Never?; public var body: Never { get { _body ?? _missing() } set { _body = newValue } }
  init() {}
}
public struct AppExtensionSceneBuilder: @unchecked Sendable {
  init() {}
}
public struct AppExtensionSceneConfiguration: @unchecked Sendable {
  public init<Content>(_ a: @escaping @autoclosure () -> Content) {  }
  public init<Content, Configuration>(_ a: @escaping @autoclosure () -> Content, configuration: Configuration? = nil) {  }
  init() {}
}
@preconcurrency @MainActor open class EXHostViewController: UIViewController, @unchecked Sendable {
  open var configuration: EXHostViewController.Configuration? = nil
  private var _placeholderView: UIView?; open var placeholderView: UIView { get { if let it = _placeholderView { return it }; let it = UIView(); _placeholderView = it; return it } set { _placeholderView = newValue } }
  open weak var delegate: (any EXHostViewControllerDelegate)? = nil
}
extension EXHostViewController { public struct Configuration: @unchecked Sendable {
  public var sceneID: String = ""
  init() {}
} }
public protocol EXHostViewControllerDelegate: NSObjectProtocol {
  func hostViewControllerDidActivate(_ a: EXHostViewController)
  func hostViewControllerWillDeactivate(_ a: EXHostViewController, error: (any Error)?)
}
extension EXHostViewControllerDelegate {
  public func hostViewControllerDidActivate(_ a: EXHostViewController) {  }
  public func hostViewControllerWillDeactivate(_ a: EXHostViewController, error: (any Error)?) {  }
}
@preconcurrency @MainActor open class EXAppExtensionBrowserViewController: UIViewController, @unchecked Sendable {
}
