// The Swift half of UIKit. Everything else comes from the Objective-C headers in uikit/, fitted by uikit-names.py.
@_exported import UIKit
@_exported import Foundation
@_exported import CoreGraphics
@_exported import UniformTypeIdentifiers
#if canImport(CoreText)
@_exported import CoreText
@_exported import CoreImage
@_exported import UserNotifications
#endif
import Glibc

extension UIApplicationDelegate {
  /// What `@main` calls on an app delegate.
  public static func main() {
    let name = NSStringFromClass(self as! AnyClass)
    if getenv("SIM_FLOW") != nil { exit(playFlow(name as NSString)) }
    exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, name))
  }
}
/// Plays a test app's flow.json. See uikit-bridge/Sources/SimObjC/Flow.m.
@_silgen_name("SOPlayFlow") func playFlow(_ delegate: NSString) -> Int32

extension UIDevice { public typealias BatteryState = UIDeviceBatteryState }
extension UIInterfaceOrientation {
  public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
  public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
}
extension UIDeviceOrientation {
  public var isPortrait: Bool { self == .portrait || self == .portraitUpsideDown }
  public var isLandscape: Bool { self == .landscapeLeft || self == .landscapeRight }
  public var isFlat: Bool { self == .faceUp || self == .faceDown }
  public var isValidInterfaceOrientation: Bool { isPortrait || isLandscape }
}
