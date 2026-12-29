// The Swift half of UIKit. Everything else comes from the Objective-C headers in uikit/.
@_exported import UIKit
@_exported import Foundation
import Glibc

extension UIApplicationDelegate {
  /// What `@main` calls on an app delegate.
  public static func main() {
    let name = NSStringFromClass(self as! AnyClass)
    if getenv("SIM_FLOW") != nil { exit(playFlow(name as NSString)) }
    exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, name))
  }
}
extension UIAction {
  public convenience init(title: String = "", image: UIImage? = nil, identifier: String? = nil,
                          attributes: UIMenuElement.Attributes = [], state: UIMenuElement.State = .off,
                          handler: @escaping UIAction.Handler) {
    self.init(title: title, image: image, identifier: identifier, handler: handler)
    if !attributes.isEmpty { self.attributes = attributes }
    if state != .off { self.state = state }
  }
}
extension CAFrameRateRange: @retroactive Equatable {
  public static func == (a: Self, b: Self) -> Bool { (a.minimum, a.maximum, a.preferred) == (b.minimum, b.maximum, b.preferred) }
}
extension UIControl.State {
  /// C's zero flag is hidden from Swift, so UIKit adds it back.
  public static var normal: UIControl.State { [] }
}

/// Plays a test app's flow.json. See uikit-bridge/Sources/SimObjC/Flow.m.
@_silgen_name("SOPlayFlow") func playFlow(_ delegate: NSString) -> Int32
