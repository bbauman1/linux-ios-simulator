@_exported import Foundation

extension NSNotification.Name {
  public static let GCControllerDidConnect = Self("GCControllerDidConnectNotification"), GCControllerDidDisconnect = Self("GCControllerDidDisconnectNotification")
  public static let GCControllerDidBecomeCurrent = Self("GCControllerDidBecomeCurrentNotification"), GCControllerDidStopBeingCurrent = Self("GCControllerDidStopBeingCurrentNotification")
  public static let GCKeyboardDidConnect = Self("GCKeyboardDidConnectNotification"), GCKeyboardDidDisconnect = Self("GCKeyboardDidDisconnectNotification")
  public static let GCMouseDidConnect = Self("GCMouseDidConnectNotification"), GCMouseDidDisconnect = Self("GCMouseDidDisconnectNotification")
}
public protocol GCDevice: NSObjectProtocol {
  var vendorName: String? { get }
  var productCategory: String { get }
  var handlerQueue: DispatchQueue { get set }
}
public typealias GCControllerButtonValueChangedHandler = (GCControllerButtonInput, Float, Bool) -> Void
public typealias GCControllerAxisValueChangedHandler = (GCControllerAxisInput, Float) -> Void
public typealias GCControllerDirectionPadValueChangedHandler = (GCControllerDirectionPad, Float, Float) -> Void

open class GCControllerElement: NSObject {
  open internal(set) weak var collection: GCControllerElement?
  open var isAnalog: Bool { true }
  open var localizedName: String?, sfSymbolsName: String?
}
open class GCControllerButtonInput: GCControllerElement {
  open private(set) var value: Float = 0
  open var isPressed: Bool { value > 0 }
  open var isTouched: Bool { value > 0 }
  open var valueChangedHandler: GCControllerButtonValueChangedHandler?, pressedChangedHandler: GCControllerButtonValueChangedHandler?
  open func setValue(_ new: Float) {
    let was = isPressed, changed = new != value; value = min(max(new, 0), 1)
    if changed { valueChangedHandler?(self, value, isPressed) }
    if was != isPressed { pressedChangedHandler?(self, value, isPressed) }
  }
}
open class GCControllerAxisInput: GCControllerElement {
  open private(set) var value: Float = 0
  open var valueChangedHandler: GCControllerAxisValueChangedHandler?
  open func setValue(_ new: Float) { guard new != value else { return }; value = min(max(new, -1), 1); valueChangedHandler?(self, value) }
}
open class GCControllerDirectionPad: GCControllerElement {
  public let xAxis = GCControllerAxisInput(), yAxis = GCControllerAxisInput()
  public let up = GCControllerButtonInput(), down = GCControllerButtonInput(), left = GCControllerButtonInput(), right = GCControllerButtonInput()
  open var valueChangedHandler: GCControllerDirectionPadValueChangedHandler?
  open func setValueForXAxis(_ x: Float, yAxis y: Float) {
    guard x != xAxis.value || y != yAxis.value else { return }
    xAxis.setValue(x); yAxis.setValue(y)
    right.setValue(max(x, 0)); left.setValue(max(-x, 0)); up.setValue(max(y, 0)); down.setValue(max(-y, 0))
    valueChangedHandler?(self, xAxis.value, yAxis.value)
  }
}
open class GCPhysicalInputProfile: NSObject {
  open internal(set) weak var device: (any GCDevice)?
}
open class GCMicroGamepad: GCPhysicalInputProfile {
  public let dpad = GCControllerDirectionPad(), buttonA = GCControllerButtonInput(), buttonX = GCControllerButtonInput(), buttonMenu = GCControllerButtonInput()
  open var reportsAbsoluteDpadValues = false, allowsRotation = false
}
open class GCExtendedGamepad: GCPhysicalInputProfile {
  open internal(set) weak var controller: GCController?
  public let dpad = GCControllerDirectionPad(), leftThumbstick = GCControllerDirectionPad(), rightThumbstick = GCControllerDirectionPad()
  public let buttonA = GCControllerButtonInput(), buttonB = GCControllerButtonInput(), buttonX = GCControllerButtonInput(), buttonY = GCControllerButtonInput()
  public let leftShoulder = GCControllerButtonInput(), rightShoulder = GCControllerButtonInput(), leftTrigger = GCControllerButtonInput(), rightTrigger = GCControllerButtonInput()
  public let buttonMenu = GCControllerButtonInput()
  public let buttonOptions: GCControllerButtonInput? = GCControllerButtonInput(), buttonHome: GCControllerButtonInput? = nil
  public let leftThumbstickButton: GCControllerButtonInput? = GCControllerButtonInput(), rightThumbstickButton: GCControllerButtonInput? = GCControllerButtonInput()
  open var valueChangedHandler: ((GCExtendedGamepad, GCControllerElement) -> Void)?
}
public enum GCControllerPlayerIndex: Int, Sendable { case indexUnset = -1, index1, index2, index3, index4 }
/// No controller is ever connected. An app can make one of its own with `withExtendedGamepad()`.
open class GCController: NSObject, GCDevice {
  open var vendorName: String? { nil }
  open var productCategory: String { "MFi" }
  open var handlerQueue = DispatchQueue.main
  open var playerIndex = GCControllerPlayerIndex.indexUnset
  open var isAttachedToDevice: Bool { false }
  open var isSnapshot: Bool { true }
  open var controllerPausedHandler: ((GCController) -> Void)?
  open private(set) var extendedGamepad: GCExtendedGamepad?, microGamepad: GCMicroGamepad?
  open class func controllers() -> [GCController] { [] }
  open class var current: GCController? { nil }
  nonisolated(unsafe) public static var shouldMonitorBackgroundEvents = false
  open class func withExtendedGamepad() -> GCController { let c = GCController(), pad = GCExtendedGamepad(); pad.controller = c; pad.device = c; c.extendedGamepad = pad; return c }
  open class func withMicroGamepad() -> GCController { let c = GCController(), pad = GCMicroGamepad(); pad.device = c; c.microGamepad = pad; return c }
  open class func startWirelessControllerDiscovery(completionHandler: (@Sendable () -> Void)? = nil) { if let completionHandler { DispatchQueue.main.async(execute: completionHandler) } }
  open class func stopWirelessControllerDiscovery() {}
}
public struct GCKeyCode: RawRepresentable, Hashable, Sendable {
  public var rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
  // The numbers of the USB keyboard page.
  public static let keyA = Self(rawValue: 4), keyD = Self(rawValue: 7), keyS = Self(rawValue: 22), keyW = Self(rawValue: 26)
  public static let returnOrEnter = Self(rawValue: 40), escape = Self(rawValue: 41), deleteOrBackspace = Self(rawValue: 42), tab = Self(rawValue: 43), spacebar = Self(rawValue: 44)
  public static let rightArrow = Self(rawValue: 79), leftArrow = Self(rawValue: 80), downArrow = Self(rawValue: 81), upArrow = Self(rawValue: 82)
  public static let leftControl = Self(rawValue: 224), leftShift = Self(rawValue: 225), leftAlt = Self(rawValue: 226), leftGUI = Self(rawValue: 227)
  public static let rightControl = Self(rawValue: 228), rightShift = Self(rawValue: 229), rightAlt = Self(rawValue: 230), rightGUI = Self(rawValue: 231)
}
open class GCKeyboardInput: GCPhysicalInputProfile {
  open var keyChangedHandler: ((GCKeyboardInput, GCControllerButtonInput, GCKeyCode, Bool) -> Void)?
  open var isAnyKeyPressed: Bool { false }
  open func button(forKeyCode code: GCKeyCode) -> GCControllerButtonInput? { nil }
}
/// There is no hardware keyboard, as on a phone: `coalesced` is nil.
open class GCKeyboard: NSObject, GCDevice {
  open var vendorName: String? { nil }
  open var productCategory: String { "Keyboard" }
  open var handlerQueue = DispatchQueue.main
  open var keyboardInput: GCKeyboardInput? { nil }
  open class var coalesced: GCKeyboard? { nil }
}
open class GCMouse: NSObject, GCDevice {
  open var vendorName: String? { nil }
  open var productCategory: String { "Mouse" }
  open var handlerQueue = DispatchQueue.main
  open class var current: GCMouse? { nil }
  open class func mice() -> [GCMouse] { [] }
}
