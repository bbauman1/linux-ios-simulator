// Names of GameController that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("GameController: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("GameController: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension GCDevice {
  public var vendorName: String? { nil }
  public var productCategory: String { "" }
  public var handlerQueue: DispatchQueue { .main }
}
extension GCController {
  public func capture() -> GCController { _idle(); return GCController() }
}
open class GCControllerLiveInput: NSObject, @unchecked Sendable {
  open var unmapped: GCControllerLiveInput? = nil
  open func nextInputState() -> (any GCControllerInputState & GCDevicePhysicalInputStateDiff)? { _idle(); return nil }
  open func capture() -> GCControllerInputState { _idle(); return GCControllerInputState() }
}
open class GCControllerInputState: NSObject, @unchecked Sendable {
}
extension GCPhysicalInputProfile {
  public func capture() -> Self { _missing("capture") }
  public func setStateFromPhysicalInput(_ a: GCPhysicalInputProfile) { _idle() }
  public func mappedElementAlias(forPhysicalInputName: String) -> String { _idle(); return "" }
  public func mappedPhysicalInputNames(forElementAlias: String) -> Set<String> { _idle(); return [] }
}
extension GCKeyboardInput {
}
extension GCKeyCode {
}
open class GCMouseInput: NSObject, @unchecked Sendable {
  private var _leftButton: GCControllerButtonInput?; open var leftButton: GCControllerButtonInput { get { if let it = _leftButton { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _leftButton = it; return it } set { _leftButton = newValue } }
  open var rightButton: GCControllerButtonInput? = nil
  open var middleButton: GCControllerButtonInput? = nil
  open var auxiliaryButtons: [GCControllerButtonInput]? = nil
  private var _scroll: GCDeviceCursor?; open var scroll: GCDeviceCursor { get { if let it = _scroll { return it }; let it: GCDeviceCursor = GCDeviceCursor(); _scroll = it; return it } set { _scroll = newValue } }
}
extension GCExtendedGamepad {
  public func setStateFrom(_ a: GCExtendedGamepad) { _idle() }
  public func saveSnapshot() -> GCExtendedGamepadSnapshot { _idle(); return GCExtendedGamepadSnapshot() }
}
open class GCDualShockGamepad: NSObject, @unchecked Sendable {
  open var touchpadButton: GCControllerButtonInput! = nil
  open var touchpadPrimary: GCControllerDirectionPad! = nil
  open var touchpadSecondary: GCControllerDirectionPad! = nil
}
open class GCXboxGamepad: NSObject, @unchecked Sendable {
  open var paddleButton1: GCControllerButtonInput? = nil
  open var paddleButton2: GCControllerButtonInput? = nil
  open var paddleButton3: GCControllerButtonInput? = nil
  open var paddleButton4: GCControllerButtonInput? = nil
  open var buttonShare: GCControllerButtonInput? = nil
}
open class GCDualSenseGamepad: NSObject, @unchecked Sendable {
  private var _touchpadButton: GCControllerButtonInput?; open var touchpadButton: GCControllerButtonInput { get { if let it = _touchpadButton { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _touchpadButton = it; return it } set { _touchpadButton = newValue } }
  private var _touchpadPrimary: GCControllerDirectionPad?; open var touchpadPrimary: GCControllerDirectionPad { get { if let it = _touchpadPrimary { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _touchpadPrimary = it; return it } set { _touchpadPrimary = newValue } }
  private var _touchpadSecondary: GCControllerDirectionPad?; open var touchpadSecondary: GCControllerDirectionPad { get { if let it = _touchpadSecondary { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _touchpadSecondary = it; return it } set { _touchpadSecondary = newValue } }
  private var _leftTrigger: GCDualSenseAdaptiveTrigger?; open var leftTrigger: GCDualSenseAdaptiveTrigger { get { if let it = _leftTrigger { return it }; let it: GCDualSenseAdaptiveTrigger = GCDualSenseAdaptiveTrigger(); _leftTrigger = it; return it } set { _leftTrigger = newValue } }
  private var _rightTrigger: GCDualSenseAdaptiveTrigger?; open var rightTrigger: GCDualSenseAdaptiveTrigger { get { if let it = _rightTrigger { return it }; let it: GCDualSenseAdaptiveTrigger = GCDualSenseAdaptiveTrigger(); _rightTrigger = it; return it } set { _rightTrigger = newValue } }
}
extension GCMicroGamepad {
  public func setStateFrom(_ a: GCMicroGamepad) { _idle() }
  public func saveSnapshot() -> GCMicroGamepadSnapshot { _idle(); return GCMicroGamepadSnapshot() }
}
open class GCDirectionalGamepad: NSObject, @unchecked Sendable {
}
extension GCControllerElement { public enum SystemGestureState: Int, Sendable {
  case enabled
  case alwaysReceive
  case disabled
} }
extension GCControllerAxisInput {
}
extension GCControllerButtonInput {
}
open class GCControllerTouchpad: NSObject, @unchecked Sendable {
  private var _touchSurface: GCControllerDirectionPad?; open var touchSurface: GCControllerDirectionPad { get { if let it = _touchSurface { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _touchSurface = it; return it } set { _touchSurface = newValue } }
  private var _button: GCControllerButtonInput?; open var button: GCControllerButtonInput { get { if let it = _button { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _button = it; return it } set { _button = newValue } }
  open var touchState: GCControllerTouchpad.TouchState = .up
  open var reportsAbsoluteTouchSurfaceValues: Bool = false
  open func setValueForXAxis(_ a: Float, yAxis: Float, touchDown: Bool, buttonValue: Float) { _idle() }
}
extension GCControllerTouchpad { public enum TouchState: Int, Sendable {
  case up
  case down
  case moving
} }
extension GCControllerDirectionPad {
}
open class GCDeviceCursor: NSObject, @unchecked Sendable {
}
open class GCDualSenseAdaptiveTrigger: NSObject, @unchecked Sendable {
  open var mode: GCDualSenseAdaptiveTrigger.Mode = .off
  open var armPosition: Float = 0
  public static var discretePositionCount: Int { 0 }
  open var status: GCDualSenseAdaptiveTrigger.Status = .unknown
  open func setModeOff() { _idle() }
  open func setModeFeedbackWithStartPosition(_ a: Float, resistiveStrength: Float) { _idle() }
  open func setModeFeedback(resistiveStrengths: GCDualSenseAdaptiveTrigger.PositionalResistiveStrengths) { _idle() }
  open func setModeWeaponWithStartPosition(_ a: Float, endPosition: Float, resistiveStrength: Float) { _idle() }
  open func setModeVibrationWithStartPosition(_ a: Float, amplitude: Float, frequency: Float) { _idle() }
  open func setModeVibration(amplitudes: GCDualSenseAdaptiveTrigger.PositionalAmplitudes, frequency: Float) { _idle() }
  open func setModeSlopeFeedback(startPosition: Float, endPosition: Float, startStrength: Float, endStrength: Float) { _idle() }
}
extension GCDualSenseAdaptiveTrigger { public enum Mode: Int, Sendable {
  case off
  case feedback
  case weapon
  case vibration
  case slopeFeedback
} }
extension GCDualSenseAdaptiveTrigger { public struct PositionalResistiveStrengths: @unchecked Sendable {
  private var _values: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float)?; public var values: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float) { get { _values ?? _missing() } set { _values = newValue } }
  public init(values: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float)) { self.values = values }
  public init() {  }
} }
extension GCDualSenseAdaptiveTrigger { public struct PositionalAmplitudes: @unchecked Sendable {
  private var _values: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float)?; public var values: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float) { get { _values ?? _missing() } set { _values = newValue } }
  public init(values: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float)) { self.values = values }
  public init() {  }
} }
extension GCDualSenseAdaptiveTrigger { public enum Status: Int, Sendable {
  case unknown
  case feedbackNoLoad
  case feedbackLoadApplied
  case weaponReady
  case weaponFiring
  case weaponFired
  case vibrationNotVibrating
  case vibrationIsVibrating
  case slopeFeedbackReady
  case slopeFeedbackApplyingLoad
  case slopeFeedbackFinished
} }
public protocol GCGameControllerSceneDelegate: NSObjectProtocol {
}
extension GCGameControllerSceneDelegate {
}
open class GCEventInteraction: NSObject, @unchecked Sendable {
  open var receivesEventsInView: Bool = false
  open var handledEventTypes: GCUIEventTypes = []
}
public struct GameControllerEventHandlingOptions: @unchecked Sendable {
  public init() {  }
  public static func receivesEventsInView(_ a: Bool) -> GameControllerEventHandlingOptions { _idle(); return GameControllerEventHandlingOptions() }
}
public struct GCUIEventTypes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let gamepad = GCUIEventTypes(rawValue: 1 << 0)
  public static let stylus = GCUIEventTypes(rawValue: 1 << 1)
}
open class GCGameControllerActivationContext: NSObject, @unchecked Sendable {
  open var previousApplicationBundleID: String? = nil
}
extension GCController { public struct DidBecomeCurrentMessage: @unchecked Sendable {
  private var _controller: GCController?; public var controller: GCController { get { _controller ?? GCController() } set { _controller = newValue } }
  public init(controller: GCController) { self.controller = controller }
  init() {}
} }
extension GCController { public struct DidConnectMessage: @unchecked Sendable {
  private var _controller: GCController?; public var controller: GCController { get { _controller ?? GCController() } set { _controller = newValue } }
  public init(controller: GCController) { self.controller = controller }
  init() {}
} }
extension GCController { public struct DidDisconnectMessage: @unchecked Sendable {
  private var _controller: GCController?; public var controller: GCController { get { _controller ?? GCController() } set { _controller = newValue } }
  public init(controller: GCController) { self.controller = controller }
  init() {}
} }
extension GCController { public struct DidStopBeingCurrentMessage: @unchecked Sendable {
  private var _controller: GCController?; public var controller: GCController { get { _controller ?? GCController() } set { _controller = newValue } }
  public init(controller: GCController) { self.controller = controller }
  init() {}
} }
open class GCRacingWheel: NSObject, @unchecked Sendable {
  public static var connectedRacingWheels: Set<GCRacingWheel> { [] }
  open var isAcquired: Bool = false
  private var _wheelInput: GCRacingWheelInput?; open var wheelInput: GCRacingWheelInput { get { if let it = _wheelInput { return it }; let it: GCRacingWheelInput = GCRacingWheelInput(); _wheelInput = it; return it } set { _wheelInput = newValue } }
  open var isSnapshot: Bool = false
  open func acquireDevice() throws { throw _unavailable() }
  open func relinquishDevice() { _idle() }
  open func capture() -> GCRacingWheel { _idle(); return GCRacingWheel() }
}
extension GCRacingWheel { public struct DidConnectMessage: @unchecked Sendable {
  private var _racingWheel: GCRacingWheel?; public var racingWheel: GCRacingWheel { get { _racingWheel ?? GCRacingWheel() } set { _racingWheel = newValue } }
  public init(racingWheel: GCRacingWheel) { self.racingWheel = racingWheel }
  init() {}
} }
extension GCRacingWheel { public struct DidDisconnectMessage: @unchecked Sendable {
  private var _racingWheel: GCRacingWheel?; public var racingWheel: GCRacingWheel { get { _racingWheel ?? GCRacingWheel() } set { _racingWheel = newValue } }
  public init(racingWheel: GCRacingWheel) { self.racingWheel = racingWheel }
  init() {}
} }
extension GCKeyboard {
}
extension GCKeyboard { public struct DidConnectMessage: @unchecked Sendable {
  private var _keyboard: GCKeyboard?; public var keyboard: GCKeyboard { get { _keyboard ?? GCKeyboard() } set { _keyboard = newValue } }
  public init(keyboard: GCKeyboard) { self.keyboard = keyboard }
  init() {}
} }
extension GCKeyboard { public struct DidDisconnectMessage: @unchecked Sendable {
  private var _keyboard: GCKeyboard?; public var keyboard: GCKeyboard { get { _keyboard ?? GCKeyboard() } set { _keyboard = newValue } }
  public init(keyboard: GCKeyboard) { self.keyboard = keyboard }
  init() {}
} }
extension GCMouse {
}
extension GCMouse { public struct DidBecomeCurrentMessage: @unchecked Sendable {
  private var _mouse: GCMouse?; public var mouse: GCMouse { get { _mouse ?? GCMouse() } set { _mouse = newValue } }
  public init(mouse: GCMouse) { self.mouse = mouse }
  init() {}
} }
extension GCMouse { public struct DidConnectMessage: @unchecked Sendable {
  private var _mouse: GCMouse?; public var mouse: GCMouse { get { _mouse ?? GCMouse() } set { _mouse = newValue } }
  public init(mouse: GCMouse) { self.mouse = mouse }
  init() {}
} }
extension GCMouse { public struct DidDisconnectMessage: @unchecked Sendable {
  private var _mouse: GCMouse?; public var mouse: GCMouse { get { _mouse ?? GCMouse() } set { _mouse = newValue } }
  public init(mouse: GCMouse) { self.mouse = mouse }
  init() {}
} }
extension GCMouse { public struct DidStopBeingCurrentMessage: @unchecked Sendable {
  private var _mouse: GCMouse?; public var mouse: GCMouse { get { _mouse ?? GCMouse() } set { _mouse = newValue } }
  public init(mouse: GCMouse) { self.mouse = mouse }
  init() {}
} }
open class GCStylus: NSObject, @unchecked Sendable {
  public static var styli: [GCStylus] { [] }
  open var input: (any GCDevicePhysicalInput)? = nil
  open var haptics: GCDeviceHaptics? = nil
}
extension GCStylus { public struct DidConnectMessage: @unchecked Sendable {
  private var _stylus: GCStylus?; public var stylus: GCStylus { get { _stylus ?? GCStylus() } set { _stylus = newValue } }
  public init(stylus: GCStylus) { self.stylus = stylus }
  init() {}
} }
extension GCStylus { public struct DidDisconnectMessage: @unchecked Sendable {
  private var _stylus: GCStylus?; public var stylus: GCStylus { get { _stylus ?? GCStylus() } set { _stylus = newValue } }
  public init(stylus: GCStylus) { self.stylus = stylus }
  init() {}
} }
public protocol GCDevicePhysicalInput {
  var device: (any GCDevice)? { get }
  func nextInputState() -> (any GCDevicePhysicalInputState & GCDevicePhysicalInputStateDiff)?
  var inputStateAvailableHandler: ((any GCDevicePhysicalInput) -> Void)? { get }
  var inputStateQueueDepth: Int { get }
  func capture() -> any GCDevicePhysicalInputState
  var elementValueDidChangeHandler: ((any GCDevicePhysicalInput, any GCPhysicalInputElement) -> Void)? { get }
  var queue: DispatchQueue? { get }
  func inputState(forSpatialAccessoryAnchorTimestamp: TimeInterval) -> (any GCDevicePhysicalInputState)?
}
extension GCDevicePhysicalInput {
  public var device: (any GCDevice)? { nil }
  public func nextInputState() -> (any GCDevicePhysicalInputState & GCDevicePhysicalInputStateDiff)? { nil }
  public var inputStateAvailableHandler: ((any GCDevicePhysicalInput) -> Void)? { nil }
  public var inputStateQueueDepth: Int { 0 }
  public var elementValueDidChangeHandler: ((any GCDevicePhysicalInput, any GCPhysicalInputElement) -> Void)? { nil }
  public var queue: DispatchQueue? { nil }
  public func inputState(forSpatialAccessoryAnchorTimestamp: TimeInterval) -> (any GCDevicePhysicalInputState)? { nil }
}
public protocol GCDevicePhysicalInputState {
  var device: (any GCDevice)? { get }
  var lastEventTimestamp: TimeInterval { get }
  var lastEventLatency: TimeInterval { get }
}
extension GCDevicePhysicalInputState {
  public var device: (any GCDevice)? { nil }
  public var lastEventTimestamp: TimeInterval { 0 }
  public var lastEventLatency: TimeInterval { 0 }
}
public protocol GCDevicePhysicalInputStateDiff {
  func change(for a: any GCPhysicalInputElement) -> GCDevicePhysicalInputElementChange
  func changedElements() -> NSEnumerator?
}
extension GCDevicePhysicalInputStateDiff {
  public func change(for a: any GCPhysicalInputElement) -> GCDevicePhysicalInputElementChange { .unknownChange }
  public func changedElements() -> NSEnumerator? { nil }
}
public enum GCDevicePhysicalInputElementChange: Int, Sendable {
  case unknownChange
  case noChange
  case changed
}
public struct GCPhysicalInputElementCollection: @unchecked Sendable {
  init() {}
}
public protocol GCPhysicalInputElement {
  var localizedName: String? { get }
  var sfSymbolsName: String? { get }
  var aliases: Set<String> { get }
}
extension GCPhysicalInputElement {
  public var localizedName: String? { nil }
  public var sfSymbolsName: String? { nil }
  public var aliases: Set<String> { [] }
}
public protocol GCButtonElement {
  var touchedInput: (any GCTouchedStateInput)? { get }
  var pressedInput: any GCLinearInput & GCPressedStateInput { get }
  var forceInput: (any GCLinearInput)? { get }
}
extension GCButtonElement {
  public var touchedInput: (any GCTouchedStateInput)? { nil }
  public var forceInput: (any GCLinearInput)? { nil }
}
public protocol GCAxisElement {
  var absoluteInput: (any GCAxisInput)? { get }
  var relativeInput: any GCRelativeInput { get }
}
extension GCAxisElement {
  public var absoluteInput: (any GCAxisInput)? { nil }
}
public protocol GCSwitchElement {
  var positionInput: any GCSwitchPositionInput { get }
}
public protocol GCDirectionPadElement {
  var left: any GCLinearInput & GCPressedStateInput { get }
  var right: any GCLinearInput & GCPressedStateInput { get }
  var up: any GCLinearInput & GCPressedStateInput { get }
  var down: any GCLinearInput & GCPressedStateInput { get }
  var xAxis: any GCAxisInput { get }
  var yAxis: any GCAxisInput { get }
  var xyAxes: any GCAxis2DInput { get }
}
public protocol GCAxis2DInput {
  var canWrap: Bool { get }
  var isAnalog: Bool { get }
  var value: GCPoint2 { get }
  var valueDidChangeHandler: ((any GCPhysicalInputElement, any GCAxis2DInput, GCPoint2) -> Void)? { get }
  var lastValueTimestamp: TimeInterval { get }
  var lastValueLatency: TimeInterval { get }
  var sources: Set<AnyHashable> { get }
}
extension GCAxis2DInput {
  public var canWrap: Bool { false }
  public var isAnalog: Bool { false }
  public var valueDidChangeHandler: ((any GCPhysicalInputElement, any GCAxis2DInput, GCPoint2) -> Void)? { nil }
  public var lastValueTimestamp: TimeInterval { 0 }
  public var lastValueLatency: TimeInterval { 0 }
  public var sources: Set<AnyHashable> { [] }
}
public struct GCPoint2: @unchecked Sendable {
  public var x: Float = 0
  public var y: Float = 0
  public init() {  }
  public init(x: Float, y: Float) { self.x = x; self.y = y }
}
public protocol GCPhysicalInputSource {
  var elementLocalizedName: String? { get }
  var sfSymbolsName: String? { get }
  var elementAliases: Set<String> { get }
  var direction: GCPhysicalInputSourceDirection { get }
}
extension GCPhysicalInputSource {
  public var elementLocalizedName: String? { nil }
  public var sfSymbolsName: String? { nil }
  public var elementAliases: Set<String> { [] }
  public var direction: GCPhysicalInputSourceDirection { [] }
}
public struct GCPhysicalInputSourceDirection: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let up = GCPhysicalInputSourceDirection(rawValue: 1 << 0)
  public static let right = GCPhysicalInputSourceDirection(rawValue: 1 << 1)
  public static let down = GCPhysicalInputSourceDirection(rawValue: 1 << 2)
  public static let left = GCPhysicalInputSourceDirection(rawValue: 1 << 3)
}
public struct GCPhysicalInputElementName: @unchecked Sendable {
  private var _which = ""
  public static var shifter: GCPhysicalInputElementName { var it = GCPhysicalInputElementName(); it._which = "shifter"; return it }
  init() {}
}
public protocol GCPhysicalInputElementTypedName {
  associatedtype PhysicalInputElement
}
public struct GCButtonElementName: @unchecked Sendable {
  private var _which = ""
  public static var leftShoulder: GCButtonElementName { var it = GCButtonElementName(); it._which = "leftShoulder"; return it }
  public static var rightShoulder: GCButtonElementName { var it = GCButtonElementName(); it._which = "rightShoulder"; return it }
  public static var leftBumper: GCButtonElementName { var it = GCButtonElementName(); it._which = "leftBumper"; return it }
  public static var rightBumper: GCButtonElementName { var it = GCButtonElementName(); it._which = "rightBumper"; return it }
  public static var leftTrigger: GCButtonElementName { var it = GCButtonElementName(); it._which = "leftTrigger"; return it }
  public static var rightTrigger: GCButtonElementName { var it = GCButtonElementName(); it._which = "rightTrigger"; return it }
  public static var menu: GCButtonElementName { var it = GCButtonElementName(); it._which = "menu"; return it }
  public static var options: GCButtonElementName { var it = GCButtonElementName(); it._which = "options"; return it }
  public static var home: GCButtonElementName { var it = GCButtonElementName(); it._which = "home"; return it }
  public static var a: GCButtonElementName { var it = GCButtonElementName(); it._which = "a"; return it }
  public static var b: GCButtonElementName { var it = GCButtonElementName(); it._which = "b"; return it }
  public static var x: GCButtonElementName { var it = GCButtonElementName(); it._which = "x"; return it }
  public static var y: GCButtonElementName { var it = GCButtonElementName(); it._which = "y"; return it }
  public static var leftThumbstickButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "leftThumbstickButton"; return it }
  public static var rightThumbstickButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "rightThumbstickButton"; return it }
  public static var pedalClutch: GCButtonElementName { var it = GCButtonElementName(); it._which = "pedalClutch"; return it }
  public static var pedalBrake: GCButtonElementName { var it = GCButtonElementName(); it._which = "pedalBrake"; return it }
  public static var pedalAccelerator: GCButtonElementName { var it = GCButtonElementName(); it._which = "pedalAccelerator"; return it }
  public static var leftPaddle: GCButtonElementName { var it = GCButtonElementName(); it._which = "leftPaddle"; return it }
  public static var rightPaddle: GCButtonElementName { var it = GCButtonElementName(); it._which = "rightPaddle"; return it }
  public static var share: GCButtonElementName { var it = GCButtonElementName(); it._which = "share"; return it }
  public static var grip: GCButtonElementName { var it = GCButtonElementName(); it._which = "grip"; return it }
  public static var leftSideButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "leftSideButton"; return it }
  public static var rightSideButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "rightSideButton"; return it }
  public static var stylusPrimaryButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "stylusPrimaryButton"; return it }
  public static var stylusSecondaryButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "stylusSecondaryButton"; return it }
  public static var stylusTip: GCButtonElementName { var it = GCButtonElementName(); it._which = "stylusTip"; return it }
  public static var thumbstickButton: GCButtonElementName { var it = GCButtonElementName(); it._which = "thumbstickButton"; return it }
  public static var trigger: GCButtonElementName { var it = GCButtonElementName(); it._which = "trigger"; return it }
  init() {}
  public static func backLeftButton(position: Int) -> GCButtonElementName { _idle(); return GCButtonElementName() }
  public static func backRightButton(position: Int) -> GCButtonElementName { _idle(); return GCButtonElementName() }
  public static func arcadeButton(row: Int, column: Int) -> GCButtonElementName { _idle(); return GCButtonElementName() }
}
public struct GCAxisElementName: @unchecked Sendable {
  private var _which = ""
  public static var steeringWheel: GCAxisElementName { var it = GCAxisElementName(); it._which = "steeringWheel"; return it }
  init() {}
}
public struct GCSwitchElementName: @unchecked Sendable {
  init() {}
}
public struct GCDirectionPadElementName: @unchecked Sendable {
  private var _which = ""
  public static var directionPad: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "directionPad"; return it }
  public static var leftThumbstick: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "leftThumbstick"; return it }
  public static var rightThumbstick: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "rightThumbstick"; return it }
  public static var thumbstick: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "thumbstick"; return it }
  init() {}
}
open class GCMotion: NSObject, @unchecked Sendable {
  open var controller: GCController? = nil
  open var hasAttitude: Bool = false
  open var hasRotationRate: Bool = false
  open var hasGravityAndUserAcceleration: Bool = false
  open var hasAttitudeAndRotationRate: Bool = false
  private var _attitude: GCQuaternion?; open var attitude: GCQuaternion { get { if let it = _attitude { return it }; let it: GCQuaternion = GCQuaternion(); _attitude = it; return it } set { _attitude = newValue } }
  private var _rotationRate: GCRotationRate?; open var rotationRate: GCRotationRate { get { if let it = _rotationRate { return it }; let it: GCRotationRate = GCRotationRate(); _rotationRate = it; return it } set { _rotationRate = newValue } }
  private var _acceleration: GCAcceleration?; open var acceleration: GCAcceleration { get { if let it = _acceleration { return it }; let it: GCAcceleration = GCAcceleration(); _acceleration = it; return it } set { _acceleration = newValue } }
  private var _gravity: GCAcceleration?; open var gravity: GCAcceleration { get { if let it = _gravity { return it }; let it: GCAcceleration = GCAcceleration(); _gravity = it; return it } set { _gravity = newValue } }
  private var _userAcceleration: GCAcceleration?; open var userAcceleration: GCAcceleration { get { if let it = _userAcceleration { return it }; let it: GCAcceleration = GCAcceleration(); _userAcceleration = it; return it } set { _userAcceleration = newValue } }
  open var sensorsRequireManualActivation: Bool = false
  open var sensorsActive: Bool = false
  open func setStateFrom(_ a: GCMotion) { _idle() }
  open func setAttitude(_ a: GCQuaternion) { _idle() }
  open func setRotationRate(_ a: GCRotationRate) { _idle() }
  open func setAcceleration(_ a: GCAcceleration) { _idle() }
  open func setGravity(_ a: GCAcceleration) { _idle() }
  open func setUserAcceleration(_ a: GCAcceleration) { _idle() }
}
public struct GCQuaternion: @unchecked Sendable {
  public var x: Double = 0
  public var y: Double = 0
  public var z: Double = 0
  public var w: Double = 0
  public init() {  }
  public init(x: Double, y: Double, z: Double, w: Double) { self.x = x; self.y = y; self.z = z; self.w = w }
}
public struct GCRotationRate: @unchecked Sendable {
  public var x: Double = 0
  public var y: Double = 0
  public var z: Double = 0
  public init() {  }
  public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z }
}
public struct GCEulerAngles: @unchecked Sendable {
  public var pitch: Double = 0
  public var yaw: Double = 0
  public var roll: Double = 0
  public init() {  }
  public init(pitch: Double, yaw: Double, roll: Double) { self.pitch = pitch; self.yaw = yaw; self.roll = roll }
}
public struct GCAcceleration: @unchecked Sendable {
  public var x: Double = 0
  public var y: Double = 0
  public var z: Double = 0
  public init() {  }
  public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z }
}
open class GCDeviceBattery: NSObject, @unchecked Sendable {
  open var batteryLevel: Float = 0
  open var batteryState: GCDeviceBattery.State = .unknown
}
extension GCDeviceBattery { public enum State: Int, Sendable {
  case unknown
  case discharging
  case charging
  case full
} }
open class GCDeviceHaptics: NSObject, @unchecked Sendable {
  open var supportedLocalities: Set<GCHapticsLocality> = []
}
public struct GCHapticsLocality: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let `default` = GCHapticsLocality(rawValue: "default")
  public static let all = GCHapticsLocality(rawValue: "all")
  public static let handles = GCHapticsLocality(rawValue: "handles")
  public static let leftHandle = GCHapticsLocality(rawValue: "leftHandle")
  public static let rightHandle = GCHapticsLocality(rawValue: "rightHandle")
  public static let triggers = GCHapticsLocality(rawValue: "triggers")
  public static let leftTrigger = GCHapticsLocality(rawValue: "leftTrigger")
  public static let rightTrigger = GCHapticsLocality(rawValue: "rightTrigger")
}
open class GCDeviceLight: NSObject, @unchecked Sendable {
  private var _color: GCColor?; open var color: GCColor { get { if let it = _color { return it }; let it: GCColor = GCColor(); _color = it; return it } set { _color = newValue } }
}
open class GCColor: NSObject, @unchecked Sendable {
  open var red: Float = 0
  open var green: Float = 0
  open var blue: Float = 0
  public convenience init(red: Float, green: Float, blue: Float) { self.init(); self.red = red; self.green = green; self.blue = blue }
}
open class GCVirtualController: NSObject, @unchecked Sendable {
  open var controller: GCController? = nil
  public convenience init(configuration: GCVirtualController.Configuration) { self.init() }
  open func updateConfiguration(forElement: String, configuration: @escaping (GCVirtualController.ElementConfiguration) -> GCVirtualController.ElementConfiguration) { _idle() }
  open func disconnect() { _idle() }
  open func setPosition(_ a: CGPoint, forDirectionPadElement: String) { _idle() }
  open func setValue(_ a: CGFloat, forButtonElement: String) { _idle() }
}
extension GCVirtualController { open class Configuration: NSObject, @unchecked Sendable {
  open var elements: Set<String> = []
  open var isHidden: Bool = false
} }
extension GCVirtualController { open class ElementConfiguration: NSObject, @unchecked Sendable {
  open var isHidden: Bool = false
  open var actsAsTouchpad: Bool = false
} }
public protocol GCTouchedStateInput {
  var isTouched: Bool { get }
  var lastTouchedStateTimestamp: TimeInterval { get }
  var lastTouchedStateLatency: TimeInterval { get }
  var touchedDidChangeHandler: ((any GCPhysicalInputElement, any GCTouchedStateInput, Bool) -> Void)? { get }
  var sources: Set<AnyHashable> { get }
}
extension GCTouchedStateInput {
  public var isTouched: Bool { false }
  public var lastTouchedStateTimestamp: TimeInterval { 0 }
  public var lastTouchedStateLatency: TimeInterval { 0 }
  public var touchedDidChangeHandler: ((any GCPhysicalInputElement, any GCTouchedStateInput, Bool) -> Void)? { nil }
  public var sources: Set<AnyHashable> { [] }
}
public protocol GCPressedStateInput {
  var isPressed: Bool { get }
  var lastPressedStateTimestamp: TimeInterval { get }
  var lastPressedStateLatency: TimeInterval { get }
  var pressedDidChangeHandler: ((any GCPhysicalInputElement, any GCPressedStateInput, Bool) -> Void)? { get }
  var sources: Set<AnyHashable> { get }
}
extension GCPressedStateInput {
  public var isPressed: Bool { false }
  public var lastPressedStateTimestamp: TimeInterval { 0 }
  public var lastPressedStateLatency: TimeInterval { 0 }
  public var pressedDidChangeHandler: ((any GCPhysicalInputElement, any GCPressedStateInput, Bool) -> Void)? { nil }
  public var sources: Set<AnyHashable> { [] }
}
open class GCRacingWheelInput: NSObject, @unchecked Sendable {
  open func capture() -> GCRacingWheelInputState { _idle(); return GCRacingWheelInputState() }
  open func nextInputState() -> (any GCRacingWheelInputState & GCDevicePhysicalInputStateDiff)? { _idle(); return nil }
}
open class GCRacingWheelInputState: NSObject, @unchecked Sendable {
  private var _wheel: GCSteeringWheelElement?; open var wheel: GCSteeringWheelElement { get { if let it = _wheel { return it }; let it: GCSteeringWheelElement = GCSteeringWheelElement(); _wheel = it; return it } set { _wheel = newValue } }
  open var acceleratorPedal: (any GCButtonElement)? = nil
  open var brakePedal: (any GCButtonElement)? = nil
  open var clutchPedal: (any GCButtonElement)? = nil
  open var shifter: GCGearShifterElement? = nil
}
public protocol GCAxisInput {
  var canWrap: Bool { get }
  var isAnalog: Bool { get }
  var value: Float { get }
  var valueDidChangeHandler: ((any GCPhysicalInputElement, any GCAxisInput, Float) -> Void)? { get }
  var lastValueTimestamp: TimeInterval { get }
  var lastValueLatency: TimeInterval { get }
  var sources: Set<AnyHashable> { get }
}
extension GCAxisInput {
  public var canWrap: Bool { false }
  public var isAnalog: Bool { false }
  public var value: Float { 0 }
  public var valueDidChangeHandler: ((any GCPhysicalInputElement, any GCAxisInput, Float) -> Void)? { nil }
  public var lastValueTimestamp: TimeInterval { 0 }
  public var lastValueLatency: TimeInterval { 0 }
  public var sources: Set<AnyHashable> { [] }
}
open class GCGearShifterElement: NSObject, @unchecked Sendable {
  open var patternInput: (any GCSwitchPositionInput)? = nil
  open var sequentialInput: (any GCRelativeInput)? = nil
}
public protocol GCRelativeInput {
  var isAnalog: Bool { get }
  var delta: Float { get }
  var deltaDidChangeHandler: ((any GCPhysicalInputElement, any GCRelativeInput, Float) -> Void)? { get }
  var lastDeltaTimestamp: TimeInterval { get }
  var lastDeltaLatency: TimeInterval { get }
  var sources: Set<AnyHashable> { get }
}
extension GCRelativeInput {
  public var isAnalog: Bool { false }
  public var delta: Float { 0 }
  public var deltaDidChangeHandler: ((any GCPhysicalInputElement, any GCRelativeInput, Float) -> Void)? { nil }
  public var lastDeltaTimestamp: TimeInterval { 0 }
  public var lastDeltaLatency: TimeInterval { 0 }
  public var sources: Set<AnyHashable> { [] }
}
open class GCSteeringWheelElement: NSObject, @unchecked Sendable {
  open var maximumDegreesOfRotation: Float = 0
}
public protocol GCSwitchPositionInput {
  var positionRange: NSRange { get }
  var isSequential: Bool { get }
  var canWrap: Bool { get }
  var position: Int { get }
  var positionDidChangeHandler: ((any GCPhysicalInputElement, any GCSwitchPositionInput, Int) -> Void)? { get }
  var lastPositionTimestamp: TimeInterval { get }
  var lastPositionLatency: TimeInterval { get }
  var sources: Set<AnyHashable> { get }
}
extension GCSwitchPositionInput {
  public var positionRange: NSRange { NSRange() }
  public var isSequential: Bool { false }
  public var canWrap: Bool { false }
  public var position: Int { 0 }
  public var positionDidChangeHandler: ((any GCPhysicalInputElement, any GCSwitchPositionInput, Int) -> Void)? { nil }
  public var lastPositionTimestamp: TimeInterval { 0 }
  public var lastPositionLatency: TimeInterval { 0 }
  public var sources: Set<AnyHashable> { [] }
}
public protocol GCLinearInput {
  var canWrap: Bool { get }
  var isAnalog: Bool { get }
  var value: Float { get }
  var valueDidChangeHandler: ((any GCPhysicalInputElement, any GCLinearInput, Float) -> Void)? { get }
  var lastValueTimestamp: TimeInterval { get }
  var lastValueLatency: TimeInterval { get }
  var sources: Set<AnyHashable> { get }
  var physicalExtents: (any GCPhysicalInputExtents)? { get }
}
extension GCLinearInput {
  public var canWrap: Bool { false }
  public var isAnalog: Bool { false }
  public var value: Float { 0 }
  public var valueDidChangeHandler: ((any GCPhysicalInputElement, any GCLinearInput, Float) -> Void)? { nil }
  public var lastValueTimestamp: TimeInterval { 0 }
  public var lastValueLatency: TimeInterval { 0 }
  public var sources: Set<AnyHashable> { [] }
  public var physicalExtents: (any GCPhysicalInputExtents)? { nil }
}
open class GCGamepad: NSObject, @unchecked Sendable {
  open var controller: GCController? = nil
  private var _leftShoulder: GCControllerButtonInput?; open var leftShoulder: GCControllerButtonInput { get { if let it = _leftShoulder { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _leftShoulder = it; return it } set { _leftShoulder = newValue } }
  private var _rightShoulder: GCControllerButtonInput?; open var rightShoulder: GCControllerButtonInput { get { if let it = _rightShoulder { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _rightShoulder = it; return it } set { _rightShoulder = newValue } }
  private var _dpad: GCControllerDirectionPad?; open var dpad: GCControllerDirectionPad { get { if let it = _dpad { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _dpad = it; return it } set { _dpad = newValue } }
  private var _buttonA: GCControllerButtonInput?; open var buttonA: GCControllerButtonInput { get { if let it = _buttonA { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _buttonA = it; return it } set { _buttonA = newValue } }
  private var _buttonB: GCControllerButtonInput?; open var buttonB: GCControllerButtonInput { get { if let it = _buttonB { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _buttonB = it; return it } set { _buttonB = newValue } }
  private var _buttonX: GCControllerButtonInput?; open var buttonX: GCControllerButtonInput { get { if let it = _buttonX { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _buttonX = it; return it } set { _buttonX = newValue } }
  private var _buttonY: GCControllerButtonInput?; open var buttonY: GCControllerButtonInput { get { if let it = _buttonY { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _buttonY = it; return it } set { _buttonY = newValue } }
  open func saveSnapshot() -> GCGamepadSnapshot { _idle(); return GCGamepadSnapshot() }
}
open class GCExtendedGamepadSnapshot: NSObject, @unchecked Sendable {
  open var snapshotData: Data = Data()
  public convenience init(snapshotData: Data) { self.init(); self.snapshotData = snapshotData }
  public convenience init(controller: GCController, snapshotData: Data) { self.init(); self.snapshotData = snapshotData }
}
public struct GCExtendedGamepadSnapShotDataV100: @unchecked Sendable {
  public var buttonA: Float = 0
  public var buttonB: Float = 0
  public var buttonX: Float = 0
  public var buttonY: Float = 0
  public var dpadX: Float = 0
  public var dpadY: Float = 0
  public var leftShoulder: Float = 0
  public var leftThumbstickX: Float = 0
  public var leftThumbstickY: Float = 0
  public var leftTrigger: Float = 0
  public var rightShoulder: Float = 0
  public var rightThumbstickX: Float = 0
  public var rightThumbstickY: Float = 0
  public var rightTrigger: Float = 0
  public var size: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, size: UInt16, dpadX: Float, dpadY: Float, buttonA: Float, buttonB: Float, buttonX: Float, buttonY: Float, leftShoulder: Float, rightShoulder: Float, leftThumbstickX: Float, leftThumbstickY: Float, rightThumbstickX: Float, rightThumbstickY: Float, leftTrigger: Float, rightTrigger: Float) { self.version = version; self.size = size; self.dpadX = dpadX; self.dpadY = dpadY; self.buttonA = buttonA; self.buttonB = buttonB; self.buttonX = buttonX; self.buttonY = buttonY; self.leftShoulder = leftShoulder; self.rightShoulder = rightShoulder; self.leftThumbstickX = leftThumbstickX; self.leftThumbstickY = leftThumbstickY; self.rightThumbstickX = rightThumbstickX; self.rightThumbstickY = rightThumbstickY; self.leftTrigger = leftTrigger; self.rightTrigger = rightTrigger }
}
open class GCGamepadSnapshot: NSObject, @unchecked Sendable {
  open var snapshotData: Data = Data()
  public convenience init(snapshotData: Data) { self.init(); self.snapshotData = snapshotData }
  public convenience init(controller: GCController, snapshotData: Data) { self.init(); self.snapshotData = snapshotData }
}
public struct GCGamepadSnapShotDataV100: @unchecked Sendable {
  public var buttonA: Float = 0
  public var buttonB: Float = 0
  public var buttonX: Float = 0
  public var buttonY: Float = 0
  public var dpadX: Float = 0
  public var dpadY: Float = 0
  public var leftShoulder: Float = 0
  public var rightShoulder: Float = 0
  public var size: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, size: UInt16, dpadX: Float, dpadY: Float, buttonA: Float, buttonB: Float, buttonX: Float, buttonY: Float, leftShoulder: Float, rightShoulder: Float) { self.version = version; self.size = size; self.dpadX = dpadX; self.dpadY = dpadY; self.buttonA = buttonA; self.buttonB = buttonB; self.buttonX = buttonX; self.buttonY = buttonY; self.leftShoulder = leftShoulder; self.rightShoulder = rightShoulder }
}
open class GCMicroGamepadSnapshot: NSObject, @unchecked Sendable {
  open var snapshotData: Data = Data()
  public convenience init(snapshotData: Data) { self.init(); self.snapshotData = snapshotData }
  public convenience init(controller: GCController, snapshotData: Data) { self.init(); self.snapshotData = snapshotData }
}
public struct GCMicroGamepadSnapShotDataV100: @unchecked Sendable {
  public var buttonA: Float = 0
  public var buttonX: Float = 0
  public var dpadX: Float = 0
  public var dpadY: Float = 0
  public var size: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, size: UInt16, dpadX: Float, dpadY: Float, buttonA: Float, buttonX: Float) { self.version = version; self.size = size; self.dpadX = dpadX; self.dpadY = dpadY; self.buttonA = buttonA; self.buttonX = buttonX }
}
public struct GCExtendedGamepadSnapshotData: @unchecked Sendable {
  public var buttonA: Float = 0
  public var buttonB: Float = 0
  public var buttonX: Float = 0
  public var buttonY: Float = 0
  public var dpadX: Float = 0
  public var dpadY: Float = 0
  public var leftShoulder: Float = 0
  private var _leftThumbstickButton: ObjCBool?; public var leftThumbstickButton: ObjCBool { get { _leftThumbstickButton ?? _missing() } set { _leftThumbstickButton = newValue } }
  public var leftThumbstickX: Float = 0
  public var leftThumbstickY: Float = 0
  public var leftTrigger: Float = 0
  public var rightShoulder: Float = 0
  private var _rightThumbstickButton: ObjCBool?; public var rightThumbstickButton: ObjCBool { get { _rightThumbstickButton ?? _missing() } set { _rightThumbstickButton = newValue } }
  public var rightThumbstickX: Float = 0
  public var rightThumbstickY: Float = 0
  public var rightTrigger: Float = 0
  public var size: UInt16 = 0
  private var _supportsClickableThumbsticks: ObjCBool?; public var supportsClickableThumbsticks: ObjCBool { get { _supportsClickableThumbsticks ?? _missing() } set { _supportsClickableThumbsticks = newValue } }
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, size: UInt16, dpadX: Float, dpadY: Float, buttonA: Float, buttonB: Float, buttonX: Float, buttonY: Float, leftShoulder: Float, rightShoulder: Float, leftThumbstickX: Float, leftThumbstickY: Float, rightThumbstickX: Float, rightThumbstickY: Float, leftTrigger: Float, rightTrigger: Float, supportsClickableThumbsticks: ObjCBool, leftThumbstickButton: ObjCBool, rightThumbstickButton: ObjCBool) { self.version = version; self.size = size; self.dpadX = dpadX; self.dpadY = dpadY; self.buttonA = buttonA; self.buttonB = buttonB; self.buttonX = buttonX; self.buttonY = buttonY; self.leftShoulder = leftShoulder; self.rightShoulder = rightShoulder; self.leftThumbstickX = leftThumbstickX; self.leftThumbstickY = leftThumbstickY; self.rightThumbstickX = rightThumbstickX; self.rightThumbstickY = rightThumbstickY; self.leftTrigger = leftTrigger; self.rightTrigger = rightTrigger; self.supportsClickableThumbsticks = supportsClickableThumbsticks; self.leftThumbstickButton = leftThumbstickButton; self.rightThumbstickButton = rightThumbstickButton }
}
public struct GCMicroGamepadSnapshotData: @unchecked Sendable {
  public var buttonA: Float = 0
  public var buttonX: Float = 0
  public var dpadX: Float = 0
  public var dpadY: Float = 0
  public var size: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, size: UInt16, dpadX: Float, dpadY: Float, buttonA: Float, buttonX: Float) { self.version = version; self.size = size; self.dpadX = dpadX; self.dpadY = dpadY; self.buttonA = buttonA; self.buttonX = buttonX }
}
public enum GCExtendedGamepadSnapshotDataVersion: Int, Sendable {
  case version1
  case version2
}
public enum GCMicroGamepadSnapshotDataVersion: Int, Sendable {
  case version1
}
open class GCControllerHomeButtonSettingsManager: NSObject, @unchecked Sendable {
  public var settingsUpdates: some AsyncSequence<(), Never> { AsyncStream<()> { $0.finish() } }
  public convenience init(_ a: isolated any Actor) { self.init() }
}
open class GCDeviceType: NSObject, @unchecked Sendable {
  open var localizedDescription: String? = nil
  public static let spatialAccessory: GCDeviceType = GCDeviceType()
  public convenience init?(identifier: String) { self.init() }
}
open class GCSpatialAccessory: NSObject, @unchecked Sendable {
  open var haptics: GCDeviceHaptics? = nil
  open var input: (any GCDevicePhysicalInput)? = nil
  public static var spatialAccessories: [GCSpatialAccessory] { [] }
  open func conforms(to: GCDeviceType) -> Bool { _idle(); return false }
}
extension GCSpatialAccessory { public struct DidConnectMessage: @unchecked Sendable {
  private var _spatialAccessory: GCSpatialAccessory?; public var spatialAccessory: GCSpatialAccessory { get { _spatialAccessory ?? GCSpatialAccessory() } set { _spatialAccessory = newValue } }
  public init(spatialAccessory: GCSpatialAccessory) { self.spatialAccessory = spatialAccessory }
  init() {}
} }
extension GCSpatialAccessory { public struct DidDisconnectMessage: @unchecked Sendable {
  private var _spatialAccessory: GCSpatialAccessory?; public var spatialAccessory: GCSpatialAccessory { get { _spatialAccessory ?? GCSpatialAccessory() } set { _spatialAccessory = newValue } }
  public init(spatialAccessory: GCSpatialAccessory) { self.spatialAccessory = spatialAccessory }
  init() {}
} }
public protocol GCPhysicalInputExtents {
  var maximumValue: Double { get }
  var minimumValue: Double { get }
  var scaledValue: Double { get }
}
extension GCPhysicalInputExtents {
  public var maximumValue: Double { 0 }
  public var minimumValue: Double { 0 }
  public var scaledValue: Double { 0 }
}
public enum GCControllerHomeButtonSettingCustomizationStatus: Int, Sendable {
  case systemDefault
  case user
}
public enum GCControllerHomeButtonSettingInAppAction: Int, Sendable {
  case `defer`
  case disabled
  case systemDefault
  case unavailable
}
public enum GCControllerHomeButtonSettingSystemAction: Int, Sendable {
  case disabled
  case openCurrentApplication
  case other
  case unavailable
}
public enum GCControllerHomeButtonSettingsCustomizationActivity: Int, Sendable {
  case customizeInAppAction
  case customizeSystemAction
}
public let GCProductCategoryDualSense: String = "GCProductCategoryDualSense"
public let GCProductCategoryDualShock4: String = "GCProductCategoryDualShock4"
public let GCProductCategoryMFi: String = "GCProductCategoryMFi"
public let GCProductCategoryXboxOne: String = "GCProductCategoryXboxOne"
public let GCProductCategoryArcadeStick: String = "GCProductCategoryArcadeStick"
public let GCProductCategoryHID: String = "GCProductCategoryHID"
public let GCProductCategorySiriRemote1stGen: String = "GCProductCategorySiriRemote1stGen"
public let GCProductCategorySiriRemote2ndGen: String = "GCProductCategorySiriRemote2ndGen"
public let GCProductCategoryControlCenterRemote: String = "GCProductCategoryControlCenterRemote"
public let GCProductCategoryUniversalElectronicsRemote: String = "GCProductCategoryUniversalElectronicsRemote"
public let GCProductCategoryCoalescedRemote: String = "GCProductCategoryCoalescedRemote"
public let GCProductCategoryMouse: String = "GCProductCategoryMouse"
public let GCProductCategoryKeyboard: String = "GCProductCategoryKeyboard"
public let GCProductCategorySpatialStylus: String = "GCProductCategorySpatialStylus"
public let GCProductCategorySpatialController: String = "GCProductCategorySpatialController"
public let GCKeyA: String = "GCKeyA"
public let GCKeyB: String = "GCKeyB"
public let GCKeyC: String = "GCKeyC"
public let GCKeyD: String = "GCKeyD"
public let GCKeyE: String = "GCKeyE"
public let GCKeyF: String = "GCKeyF"
public let GCKeyG: String = "GCKeyG"
public let GCKeyH: String = "GCKeyH"
public let GCKeyI: String = "GCKeyI"
public let GCKeyJ: String = "GCKeyJ"
public let GCKeyK: String = "GCKeyK"
public let GCKeyL: String = "GCKeyL"
public let GCKeyM: String = "GCKeyM"
public let GCKeyN: String = "GCKeyN"
public let GCKeyO: String = "GCKeyO"
public let GCKeyP: String = "GCKeyP"
public let GCKeyQ: String = "GCKeyQ"
public let GCKeyR: String = "GCKeyR"
public let GCKeyS: String = "GCKeyS"
public let GCKeyT: String = "GCKeyT"
public let GCKeyU: String = "GCKeyU"
public let GCKeyV: String = "GCKeyV"
public let GCKeyW: String = "GCKeyW"
public let GCKeyX: String = "GCKeyX"
public let GCKeyY: String = "GCKeyY"
public let GCKeyZ: String = "GCKeyZ"
public let GCKeyOne: String = "GCKeyOne"
public let GCKeyTwo: String = "GCKeyTwo"
public let GCKeyThree: String = "GCKeyThree"
public let GCKeyFour: String = "GCKeyFour"
public let GCKeyFive: String = "GCKeyFive"
public let GCKeySix: String = "GCKeySix"
public let GCKeySeven: String = "GCKeySeven"
public let GCKeyEight: String = "GCKeyEight"
public let GCKeyNine: String = "GCKeyNine"
public let GCKeyZero: String = "GCKeyZero"
public let GCKeyTab: String = "GCKeyTab"
public let GCKeySpacebar: String = "GCKeySpacebar"
public let GCKeyHyphen: String = "GCKeyHyphen"
public let GCKeyEqualSign: String = "GCKeyEqualSign"
public let GCKeyOpenBracket: String = "GCKeyOpenBracket"
public let GCKeyCloseBracket: String = "GCKeyCloseBracket"
public let GCKeyBackslash: String = "GCKeyBackslash"
public let GCKeyNonUSPound: String = "GCKeyNonUSPound"
public let GCKeySemicolon: String = "GCKeySemicolon"
public let GCKeyQuote: String = "GCKeyQuote"
public let GCKeyGraveAccentAndTilde: String = "GCKeyGraveAccentAndTilde"
public let GCKeyComma: String = "GCKeyComma"
public let GCKeyPeriod: String = "GCKeyPeriod"
public let GCKeySlash: String = "GCKeySlash"
public let GCKeyCapsLock: String = "GCKeyCapsLock"
public let GCKeyDeleteOrBackspace: String = "GCKeyDeleteOrBackspace"
public let GCKeyEscape: String = "GCKeyEscape"
public let GCKeyReturnOrEnter: String = "GCKeyReturnOrEnter"
public let GCKeyNonUSBackslash: String = "GCKeyNonUSBackslash"
public let GCKeyApplication: String = "GCKeyApplication"
public let GCKeyPower: String = "GCKeyPower"
public let GCKeyF1: String = "GCKeyF1"
public let GCKeyF2: String = "GCKeyF2"
public let GCKeyF3: String = "GCKeyF3"
public let GCKeyF4: String = "GCKeyF4"
public let GCKeyF5: String = "GCKeyF5"
public let GCKeyF6: String = "GCKeyF6"
public let GCKeyF7: String = "GCKeyF7"
public let GCKeyF8: String = "GCKeyF8"
public let GCKeyF9: String = "GCKeyF9"
public let GCKeyF10: String = "GCKeyF10"
public let GCKeyF11: String = "GCKeyF11"
public let GCKeyF12: String = "GCKeyF12"
public let GCKeyF13: String = "GCKeyF13"
public let GCKeyF14: String = "GCKeyF14"
public let GCKeyF15: String = "GCKeyF15"
public let GCKeyF16: String = "GCKeyF16"
public let GCKeyF17: String = "GCKeyF17"
public let GCKeyF18: String = "GCKeyF18"
public let GCKeyF19: String = "GCKeyF19"
public let GCKeyF20: String = "GCKeyF20"
public let GCKeyPrintScreen: String = "GCKeyPrintScreen"
public let GCKeyScrollLock: String = "GCKeyScrollLock"
public let GCKeyPause: String = "GCKeyPause"
public let GCKeyInsert: String = "GCKeyInsert"
public let GCKeyHome: String = "GCKeyHome"
public let GCKeyPageUp: String = "GCKeyPageUp"
public let GCKeyDeleteForward: String = "GCKeyDeleteForward"
public let GCKeyEnd: String = "GCKeyEnd"
public let GCKeyPageDown: String = "GCKeyPageDown"
public let GCKeyRightArrow: String = "GCKeyRightArrow"
public let GCKeyLeftArrow: String = "GCKeyLeftArrow"
public let GCKeyDownArrow: String = "GCKeyDownArrow"
public let GCKeyUpArrow: String = "GCKeyUpArrow"
public let GCKeyKeypadNumLock: String = "GCKeyKeypadNumLock"
public let GCKeyKeypadSlash: String = "GCKeyKeypadSlash"
public let GCKeyKeypadAsterisk: String = "GCKeyKeypadAsterisk"
public let GCKeyKeypadHyphen: String = "GCKeyKeypadHyphen"
public let GCKeyKeypadPlus: String = "GCKeyKeypadPlus"
public let GCKeyKeypadEnter: String = "GCKeyKeypadEnter"
public let GCKeyKeypad1: String = "GCKeyKeypad1"
public let GCKeyKeypad2: String = "GCKeyKeypad2"
public let GCKeyKeypad3: String = "GCKeyKeypad3"
public let GCKeyKeypad4: String = "GCKeyKeypad4"
public let GCKeyKeypad5: String = "GCKeyKeypad5"
public let GCKeyKeypad6: String = "GCKeyKeypad6"
public let GCKeyKeypad7: String = "GCKeyKeypad7"
public let GCKeyKeypad8: String = "GCKeyKeypad8"
public let GCKeyKeypad9: String = "GCKeyKeypad9"
public let GCKeyKeypad0: String = "GCKeyKeypad0"
public let GCKeyKeypadPeriod: String = "GCKeyKeypadPeriod"
public let GCKeyKeypadEqualSign: String = "GCKeyKeypadEqualSign"
public let GCKeyInternational1: String = "GCKeyInternational1"
public let GCKeyInternational2: String = "GCKeyInternational2"
public let GCKeyInternational3: String = "GCKeyInternational3"
public let GCKeyInternational4: String = "GCKeyInternational4"
public let GCKeyInternational5: String = "GCKeyInternational5"
public let GCKeyInternational6: String = "GCKeyInternational6"
public let GCKeyInternational7: String = "GCKeyInternational7"
public let GCKeyInternational8: String = "GCKeyInternational8"
public let GCKeyInternational9: String = "GCKeyInternational9"
public let GCKeyLANG1: String = "GCKeyLANG1"
public let GCKeyLANG2: String = "GCKeyLANG2"
public let GCKeyLANG3: String = "GCKeyLANG3"
public let GCKeyLANG4: String = "GCKeyLANG4"
public let GCKeyLANG5: String = "GCKeyLANG5"
public let GCKeyLANG6: String = "GCKeyLANG6"
public let GCKeyLANG7: String = "GCKeyLANG7"
public let GCKeyLANG8: String = "GCKeyLANG8"
public let GCKeyLANG9: String = "GCKeyLANG9"
public let GCKeyLeftControl: String = "GCKeyLeftControl"
public let GCKeyLeftShift: String = "GCKeyLeftShift"
public let GCKeyLeftAlt: String = "GCKeyLeftAlt"
public let GCKeyLeftGUI: String = "GCKeyLeftGUI"
public let GCKeyRightControl: String = "GCKeyRightControl"
public let GCKeyRightShift: String = "GCKeyRightShift"
public let GCKeyRightAlt: String = "GCKeyRightAlt"
public let GCKeyRightGUI: String = "GCKeyRightGUI"
public let GCInputLeftShoulder: String = "GCInputLeftShoulder"
public let GCInputRightShoulder: String = "GCInputRightShoulder"
public let GCInputLeftTrigger: String = "GCInputLeftTrigger"
public let GCInputRightTrigger: String = "GCInputRightTrigger"
public let GCInputButtonMenu: String = "GCInputButtonMenu"
public let GCInputButtonHome: String = "GCInputButtonHome"
public let GCInputButtonOptions: String = "GCInputButtonOptions"
public let GCInputButtonA: String = "GCInputButtonA"
public let GCInputButtonB: String = "GCInputButtonB"
public let GCInputButtonX: String = "GCInputButtonX"
public let GCInputButtonY: String = "GCInputButtonY"
public let GCInputDirectionPad: String = "GCInputDirectionPad"
public let GCInputLeftThumbstick: String = "GCInputLeftThumbstick"
public let GCInputRightThumbstick: String = "GCInputRightThumbstick"
public let GCInputLeftThumbstickButton: String = "GCInputLeftThumbstickButton"
public let GCInputRightThumbstickButton: String = "GCInputRightThumbstickButton"
public let GCInputDualShockTouchpadButton: String = "GCInputDualShockTouchpadButton"
public let GCInputDualShockTouchpadOne: String = "GCInputDualShockTouchpadOne"
public let GCInputDualShockTouchpadTwo: String = "GCInputDualShockTouchpadTwo"
public let GCInputButtonShare: String = "GCInputButtonShare"
public let GCInputXboxPaddleOne: String = "GCInputXboxPaddleOne"
public let GCInputXboxPaddleTwo: String = "GCInputXboxPaddleTwo"
public let GCInputXboxPaddleThree: String = "GCInputXboxPaddleThree"
public let GCInputXboxPaddleFour: String = "GCInputXboxPaddleFour"
public let GCInputMicroGamepadDpad: String = "GCInputMicroGamepadDpad"
public let GCInputMicroGamepadButtonA: String = "GCInputMicroGamepadButtonA"
public let GCInputMicroGamepadButtonX: String = "GCInputMicroGamepadButtonX"
public let GCInputMicroGamepadButtonMenu: String = "GCInputMicroGamepadButtonMenu"
public let GCInputDirectionalDpad: String = "GCInputDirectionalDpad"
public let GCInputDirectionalCardinalDpad: String = "GCInputDirectionalCardinalDpad"
public let GCInputDirectionalTouchSurfaceButton: String = "GCInputDirectionalTouchSurfaceButton"
public let GCInputDirectionalCenterButton: String = "GCInputDirectionalCenterButton"
public let GCInputStylusPrimaryButton: String = "GCInputStylusPrimaryButton"
public let GCInputStylusSecondaryButton: String = "GCInputStylusSecondaryButton"
public let GCInputStylusTip: String = "GCInputStylusTip"
public func GCPoint2Make(_ a: Float, _ b: Float) -> GCPoint2 { _idle(); return GCPoint2() }
// let GCPoint2Zero: GCPoint2
public func GCPoint2Equal(_ a: GCPoint2, _ b: GCPoint2) -> Bool { _idle(); return false }
public func NSStringFromGCPoint2(_ a: GCPoint2) -> String { _idle(); return "" }
public let GCHapticDurationInfinite: Float = 0
public let GCInputSteeringWheel: String = "GCInputSteeringWheel"
public let GCInputShifter: String = "GCInputShifter"
public let GCInputPedalClutch: String = "GCInputPedalClutch"
public let GCInputPedalAccelerator: String = "GCInputPedalAccelerator"
public let GCInputPedalBrake: String = "GCInputPedalBrake"
public let GCInputLeftPaddle: String = "GCInputLeftPaddle"
public let GCInputRightPaddle: String = "GCInputRightPaddle"
public let kIOHIDGCSyntheticDeviceKey: String = "kIOHIDGCSyntheticDeviceKey"
public func NSDataFromGCExtendedGamepadSnapShotDataV100(_ a: UnsafeMutablePointer<GCExtendedGamepadSnapShotDataV100>?) -> Data? { _idle(); return nil }
public func GCExtendedGamepadSnapShotDataV100FromNSData(_ a: UnsafeMutablePointer<GCExtendedGamepadSnapShotDataV100>?, _ b: Data?) -> Bool { _idle(); return false }
public func NSDataFromGCGamepadSnapShotDataV100(_ a: UnsafeMutablePointer<GCGamepadSnapShotDataV100>?) -> Data? { _idle(); return nil }
public func GCGamepadSnapShotDataV100FromNSData(_ a: UnsafeMutablePointer<GCGamepadSnapShotDataV100>?, _ b: Data?) -> Bool { _idle(); return false }
public func NSDataFromGCMicroGamepadSnapShotDataV100(_ a: UnsafeMutablePointer<GCMicroGamepadSnapShotDataV100>?) -> Data? { _idle(); return nil }
public func GCMicroGamepadSnapShotDataV100FromNSData(_ a: UnsafeMutablePointer<GCMicroGamepadSnapShotDataV100>?, _ b: Data?) -> Bool { _idle(); return false }
public let GCCurrentExtendedGamepadSnapshotDataVersion: GCExtendedGamepadSnapshotDataVersion = .version1
public let GCCurrentMicroGamepadSnapshotDataVersion: GCMicroGamepadSnapshotDataVersion = .version1
public func GCExtendedGamepadSnapshotDataFromNSData(_ a: UnsafeMutablePointer<GCExtendedGamepadSnapshotData>?, _ b: Data?) -> Bool { _idle(); return false }
public func GCMicroGamepadSnapshotDataFromNSData(_ a: UnsafeMutablePointer<GCMicroGamepadSnapshotData>?, _ b: Data?) -> Bool { _idle(); return false }
public func NSDataFromGCExtendedGamepadSnapshotData(_ a: UnsafeMutablePointer<GCExtendedGamepadSnapshotData>?) -> Data? { _idle(); return nil }
public func NSDataFromGCMicroGamepadSnapshotData(_ a: UnsafeMutablePointer<GCMicroGamepadSnapshotData>?) -> Data? { _idle(); return nil }
