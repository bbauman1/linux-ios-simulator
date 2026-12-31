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
  /// The names that apps look an element up by, such as `GCInputButtonA`
  open internal(set) var aliases: Set<String> = []
  open var unmappedLocalizedName: String? { localizedName }
  open var unmappedSfSymbolsName: String? { sfSymbolsName }
  open var preferredSystemGestureState = SystemGestureState.enabled
  open var isBoundToSystemGesture: Bool { false }
  /// Tells the profile that this one has a new value.
  var changed: ((GCControllerElement) -> Void)?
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
    if changed { self.changed?(self) }
  }
}
open class GCControllerAxisInput: GCControllerElement {
  open private(set) var value: Float = 0
  open var valueChangedHandler: GCControllerAxisValueChangedHandler?
  open func setValue(_ new: Float) { guard new != value else { return }; value = min(max(new, -1), 1); valueChangedHandler?(self, value); changed?(self) }
}
open class GCControllerDirectionPad: GCControllerElement {
  public let xAxis = GCControllerAxisInput(), yAxis = GCControllerAxisInput()
  public let up = GCControllerButtonInput(), down = GCControllerButtonInput(), left = GCControllerButtonInput(), right = GCControllerButtonInput()
  open var valueChangedHandler: GCControllerDirectionPadValueChangedHandler?
  public override init() { super.init(); for part in [xAxis, yAxis, up, down, left, right] as [GCControllerElement] { part.collection = self } }
  open func setValueForXAxis(_ x: Float, yAxis y: Float) {
    guard x != xAxis.value || y != yAxis.value else { return }
    xAxis.setValue(x); yAxis.setValue(y)
    right.setValue(max(x, 0)); left.setValue(max(-x, 0)); up.setValue(max(y, 0)); down.setValue(max(-y, 0))
    valueChangedHandler?(self, xAxis.value, yAxis.value); changed?(self)
  }
}
/// Everything that can be pressed or moved on a device, by name
open class GCPhysicalInputProfile: NSObject {
  open internal(set) weak var device: (any GCDevice)?
  open private(set) var elements: [String: GCControllerElement] = [:]
  open private(set) var lastEventTimestamp: TimeInterval = 0
  open var valueDidChangeHandler: ((GCPhysicalInputProfile, GCControllerElement) -> Void)?
  open var hasRemappedElements: Bool { false }
  public required override init() { super.init() }
  open var buttons: [String: GCControllerButtonInput] { elements.compactMapValues { $0 as? GCControllerButtonInput } }
  open var axes: [String: GCControllerAxisInput] { elements.compactMapValues { $0 as? GCControllerAxisInput } }
  open var dpads: [String: GCControllerDirectionPad] { elements.compactMapValues { $0 as? GCControllerDirectionPad } }
  open var touchpads: [String: GCControllerTouchpad] { [:] }
  open var allElements: Set<GCControllerElement> { Set(elements.values) }
  open var allButtons: Set<GCControllerButtonInput> { Set(buttons.values) }
  open var allAxes: Set<GCControllerAxisInput> { Set(axes.values) }
  open var allDpads: Set<GCControllerDirectionPad> { Set(dpads.values) }
  open var allTouchpads: Set<GCControllerTouchpad> { [] }
  open subscript(key: String) -> GCControllerElement? { elements[key] }
  func add(_ element: GCControllerElement?, _ name: String, _ symbol: String) {
    guard let element else { return }
    element.localizedName = name; element.sfSymbolsName = symbol; element.aliases = [name]; elements[name] = element
    element.changed = { [weak self] element in guard let self else { return }; lastEventTimestamp = ProcessInfo.processInfo.systemUptime; valueDidChangeHandler?(self, element); told(element) }
  }
  func told(_ element: GCControllerElement) {}
  /// Takes over what another one of the same kind says.
  open func setStateFromPhysicalInput(_ other: GCPhysicalInputProfile) {
    for (name, element) in elements {
      if let pad = element as? GCControllerDirectionPad, let from = other.elements[name] as? GCControllerDirectionPad { pad.setValueForXAxis(from.xAxis.value, yAxis: from.yAxis.value) }
      if let button = element as? GCControllerButtonInput, let from = other.elements[name] as? GCControllerButtonInput { button.setValue(from.value) }
    }
  }
  /// A copy that doesn't change any more
  open func capture() -> Self { let copy = Self(); copy.setStateFromPhysicalInput(self); return copy }
  open func mappedElementAlias(forPhysicalInputName name: String) -> String { name }
  open func mappedPhysicalInputNames(forElementAlias name: String) -> Set<String> { [name] }
}
open class GCMicroGamepad: GCPhysicalInputProfile {
  public let dpad = GCControllerDirectionPad(), buttonA = GCControllerButtonInput(), buttonX = GCControllerButtonInput(), buttonMenu = GCControllerButtonInput()
  open var reportsAbsoluteDpadValues = false, allowsRotation = false
  open var valueChangedHandler: ((GCMicroGamepad, GCControllerElement) -> Void)?
  public required init() {
    super.init()
    add(dpad, GCInputMicroGamepadDpad, "dpad"); add(buttonA, GCInputMicroGamepadButtonA, "a.circle"); add(buttonX, GCInputMicroGamepadButtonX, "x.circle"); add(buttonMenu, GCInputMicroGamepadButtonMenu, "line.horizontal.3.circle")
  }
  override func told(_ element: GCControllerElement) { valueChangedHandler?(self, element) }
}
open class GCExtendedGamepad: GCPhysicalInputProfile {
  open internal(set) weak var controller: GCController?
  public let dpad = GCControllerDirectionPad(), leftThumbstick = GCControllerDirectionPad(), rightThumbstick = GCControllerDirectionPad()
  public let buttonA = GCControllerButtonInput(), buttonB = GCControllerButtonInput(), buttonX = GCControllerButtonInput(), buttonY = GCControllerButtonInput()
  public let leftShoulder = GCControllerButtonInput(), rightShoulder = GCControllerButtonInput()
  public let buttonMenu = GCControllerButtonInput()
  public let buttonOptions: GCControllerButtonInput? = GCControllerButtonInput(), buttonHome: GCControllerButtonInput? = nil
  public let leftThumbstickButton: GCControllerButtonInput? = GCControllerButtonInput(), rightThumbstickButton: GCControllerButtonInput? = GCControllerButtonInput()
  // A DualSense has triggers of its own.
  let triggers: (GCControllerButtonInput, GCControllerButtonInput)
  class func makeTrigger() -> GCControllerButtonInput { GCControllerButtonInput() }
  open var leftTrigger: GCControllerButtonInput { triggers.0 }
  open var rightTrigger: GCControllerButtonInput { triggers.1 }
  open var valueChangedHandler: ((GCExtendedGamepad, GCControllerElement) -> Void)?
  public required init() {
    triggers = (Self.makeTrigger(), Self.makeTrigger()); super.init()
    add(dpad, GCInputDirectionPad, "dpad"); add(leftThumbstick, GCInputLeftThumbstick, "l.joystick"); add(rightThumbstick, GCInputRightThumbstick, "r.joystick")
    add(buttonA, GCInputButtonA, "a.circle"); add(buttonB, GCInputButtonB, "b.circle"); add(buttonX, GCInputButtonX, "x.circle"); add(buttonY, GCInputButtonY, "y.circle")
    add(leftShoulder, GCInputLeftShoulder, "l1.rectangle.roundedbottom"); add(rightShoulder, GCInputRightShoulder, "r1.rectangle.roundedbottom")
    add(leftTrigger, GCInputLeftTrigger, "l2.rectangle.roundedtop"); add(rightTrigger, GCInputRightTrigger, "r2.rectangle.roundedtop")
    add(buttonMenu, GCInputButtonMenu, "line.horizontal.3.circle"); add(buttonOptions, GCInputButtonOptions, "ellipsis.circle")
    add(leftThumbstickButton, GCInputLeftThumbstickButton, "l.joystick.press.down"); add(rightThumbstickButton, GCInputRightThumbstickButton, "r.joystick.press.down")
  }
  override func told(_ element: GCControllerElement) { valueChangedHandler?(self, element) }
  open func setStateFrom(_ other: GCExtendedGamepad) { setStateFromPhysicalInput(other) }
}
public enum GCControllerPlayerIndex: Int, Sendable { case indexUnset = -1, index1, index2, index3, index4 }
/// No hardware is ever connected. An app can make a controller of its own with `withExtendedGamepad()`, or put one on the screen (VirtualController.swift).
open class GCController: NSObject, GCDevice {
  open var vendorName: String? { nil }
  open var productCategory: String { "MFi" }
  open var handlerQueue = DispatchQueue.main
  open var playerIndex = GCControllerPlayerIndex.indexUnset
  open var isAttachedToDevice: Bool { false }
  open var isSnapshot: Bool { !Self.connected.contains(self) }
  open var controllerPausedHandler: ((GCController) -> Void)?
  open private(set) var extendedGamepad: GCExtendedGamepad?, microGamepad: GCMicroGamepad?
  nonisolated(unsafe) static var connected: [GCController] = []
  open class func controllers() -> [GCController] { connected }
  /// The one that was used or connected last
  open class var current: GCController? { connected.last }
  open var physicalInputProfile: GCPhysicalInputProfile { extendedGamepad ?? microGamepad ?? none }
  private lazy var none = GCPhysicalInputProfile()
  open func capture() -> GCController {
    let copy = extendedGamepad != nil ? GCController.withExtendedGamepad() : microGamepad != nil ? GCController.withMicroGamepad() : GCController()
    copy.physicalInputProfile.setStateFromPhysicalInput(physicalInputProfile); return copy
  }
  func connect() {
    let last = Self.current; Self.connected.append(self); NotificationCenter.default.post(name: .GCControllerDidConnect, object: self)
    if let last { NotificationCenter.default.post(name: .GCControllerDidStopBeingCurrent, object: last) }
    NotificationCenter.default.post(name: .GCControllerDidBecomeCurrent, object: self)
  }
  func disconnect() {
    guard let index = Self.connected.firstIndex(of: self) else { return }
    Self.connected.remove(at: index); NotificationCenter.default.post(name: .GCControllerDidStopBeingCurrent, object: self); NotificationCenter.default.post(name: .GCControllerDidDisconnect, object: self)
  }
  nonisolated(unsafe) public static var shouldMonitorBackgroundEvents = false
  open class func withExtendedGamepad() -> GCController { withExtendedGamepad(as: GCController()) }
  static func withExtendedGamepad(as c: GCController) -> GCController { let pad = GCExtendedGamepad(); pad.controller = c; pad.device = c; c.extendedGamepad = pad; return c }
  open class func withMicroGamepad() -> GCController { let c = GCController(), pad = GCMicroGamepad(); pad.device = c; c.microGamepad = pad; return c }
  @preconcurrency open class func startWirelessControllerDiscovery(completionHandler: (@Sendable () -> Void)? = nil) { if let completionHandler { DispatchQueue.main.async(execute: completionHandler) } }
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
