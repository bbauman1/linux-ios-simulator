// Names of GameController that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation
import CoreHaptics

func _missing<T>(_ what: String = #function) -> T { fatalError("GameController: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("GameController: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class GCControllerLiveInput: GCControllerInputState, @unchecked Sendable {
  open var unmapped: GCControllerLiveInput? = nil
  open func nextInputState() -> (any GCControllerInputState & GCDevicePhysicalInputStateDiff)? { _idle(); return nil }
  open func capture() -> GCControllerInputState { _idle(); return GCControllerInputState() }
}
open class GCControllerInputState: NSObject, @unchecked Sendable {
}
public typealias GCMouseMoved = (GCMouseInput, Float, Float) -> Void
open class GCMouseInput: GCPhysicalInputProfile, @unchecked Sendable {
  /// Never called, as no mouse is connected: GCMouse.current is nil.
  open var mouseMovedHandler: GCMouseMoved?
  private var _leftButton: GCControllerButtonInput?; open var leftButton: GCControllerButtonInput { get { if let it = _leftButton { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _leftButton = it; return it } set { _leftButton = newValue } }
  open var rightButton: GCControllerButtonInput? = nil
  open var middleButton: GCControllerButtonInput? = nil
  open var auxiliaryButtons: [GCControllerButtonInput]? = nil
  private var _scroll: GCDeviceCursor?; open var scroll: GCDeviceCursor { get { if let it = _scroll { return it }; let it: GCDeviceCursor = GCDeviceCursor(); _scroll = it; return it } set { _scroll = newValue } }
}
extension GCExtendedGamepad {
  public func saveSnapshot() -> GCExtendedGamepadSnapshot { _idle(); return GCExtendedGamepadSnapshot() }
}
open class GCDualShockGamepad: GCExtendedGamepad, @unchecked Sendable {
  open var touchpadButton: GCControllerButtonInput! = nil
  open var touchpadPrimary: GCControllerDirectionPad! = nil
  open var touchpadSecondary: GCControllerDirectionPad! = nil
}
open class GCXboxGamepad: GCExtendedGamepad, @unchecked Sendable {
  open var paddleButton1: GCControllerButtonInput? = nil
  open var paddleButton2: GCControllerButtonInput? = nil
  open var paddleButton3: GCControllerButtonInput? = nil
  open var paddleButton4: GCControllerButtonInput? = nil
  open var buttonShare: GCControllerButtonInput? = nil
}
open class GCDualSenseGamepad: GCExtendedGamepad, @unchecked Sendable {
  private var _touchpadButton: GCControllerButtonInput?; open var touchpadButton: GCControllerButtonInput { get { if let it = _touchpadButton { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _touchpadButton = it; return it } set { _touchpadButton = newValue } }
  private var _touchpadPrimary: GCControllerDirectionPad?; open var touchpadPrimary: GCControllerDirectionPad { get { if let it = _touchpadPrimary { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _touchpadPrimary = it; return it } set { _touchpadPrimary = newValue } }
  private var _touchpadSecondary: GCControllerDirectionPad?; open var touchpadSecondary: GCControllerDirectionPad { get { if let it = _touchpadSecondary { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _touchpadSecondary = it; return it } set { _touchpadSecondary = newValue } }
  open override var leftTrigger: GCDualSenseAdaptiveTrigger { triggers.0 as! GCDualSenseAdaptiveTrigger }
  open override var rightTrigger: GCDualSenseAdaptiveTrigger { triggers.1 as! GCDualSenseAdaptiveTrigger }
  override class func makeTrigger() -> GCControllerButtonInput { GCDualSenseAdaptiveTrigger() }
}
extension GCMicroGamepad {
  public func setStateFrom(_ a: GCMicroGamepad) { _idle() }
  public func saveSnapshot() -> GCMicroGamepadSnapshot { _idle(); return GCMicroGamepadSnapshot() }
}
open class GCDirectionalGamepad: GCMicroGamepad, @unchecked Sendable {
}
extension GCControllerElement { public enum SystemGestureState: Int, Sendable {
  case enabled = 0
  case alwaysReceive = 1
  case disabled = 2
} }
open class GCControllerTouchpad: GCControllerElement, @unchecked Sendable {
  private var _touchSurface: GCControllerDirectionPad?; open var touchSurface: GCControllerDirectionPad { get { if let it = _touchSurface { return it }; let it: GCControllerDirectionPad = GCControllerDirectionPad(); _touchSurface = it; return it } set { _touchSurface = newValue } }
  private var _button: GCControllerButtonInput?; open var button: GCControllerButtonInput { get { if let it = _button { return it }; let it: GCControllerButtonInput = GCControllerButtonInput(); _button = it; return it } set { _button = newValue } }
  open var touchState: GCControllerTouchpad.TouchState = .up
  open var reportsAbsoluteTouchSurfaceValues: Bool = false
  open func setValueForXAxis(_ a: Float, yAxis: Float, touchDown: Bool, buttonValue: Float) { _idle() }
}
extension GCControllerTouchpad { public enum TouchState: Int, Sendable {
  case up = 0
  case down = 1
  case moving = 2
} }
open class GCDeviceCursor: GCControllerDirectionPad, @unchecked Sendable {
}
open class GCDualSenseAdaptiveTrigger: GCControllerButtonInput, @unchecked Sendable {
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
  case off = 0
  case feedback = 1
  case weapon = 2
  case vibration = 3
  case slopeFeedback = 4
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
  case unknown = -1
  case feedbackNoLoad = 0
  case feedbackLoadApplied = 1
  case weaponReady = 2
  case weaponFiring = 3
  case weaponFired = 4
  case vibrationNotVibrating = 5
  case vibrationIsVibrating = 6
  case slopeFeedbackReady = 7
  case slopeFeedbackApplyingLoad = 8
  case slopeFeedbackFinished = 9
} }
public protocol GCGameControllerSceneDelegate: NSObjectProtocol {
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
public protocol GCDevicePhysicalInput: GCDevicePhysicalInputState {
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
public protocol GCDevicePhysicalInputState: NSObjectProtocol {
  var device: (any GCDevice)? { get }
  var lastEventTimestamp: TimeInterval { get }
  var lastEventLatency: TimeInterval { get }
}
extension GCDevicePhysicalInputState {
  public var device: (any GCDevice)? { nil }
  public var lastEventTimestamp: TimeInterval { 0 }
  public var lastEventLatency: TimeInterval { 0 }
}
public protocol GCDevicePhysicalInputStateDiff: NSObjectProtocol {
  func change(for a: any GCPhysicalInputElement) -> GCDevicePhysicalInputElementChange
  func changedElements() -> NSEnumerator?
}
extension GCDevicePhysicalInputStateDiff {
  public func change(for a: any GCPhysicalInputElement) -> GCDevicePhysicalInputElementChange { .unknownChange }
  public func changedElements() -> NSEnumerator? { nil }
}
public enum GCDevicePhysicalInputElementChange: Int, Sendable {
  case unknownChange = -1
  case noChange = 0
  case changed = 1
}
public struct GCPhysicalInputElementCollection: @unchecked Sendable {
  init() {}
}
public protocol GCPhysicalInputElement: NSObjectProtocol {
  var localizedName: String? { get }
  var sfSymbolsName: String? { get }
  var aliases: Set<String> { get }
}
extension GCPhysicalInputElement {
  public var localizedName: String? { nil }
  public var sfSymbolsName: String? { nil }
  public var aliases: Set<String> { [] }
}
public protocol GCButtonElement: GCPhysicalInputElement {
  var touchedInput: (any GCTouchedStateInput)? { get }
  var pressedInput: any GCLinearInput & GCPressedStateInput { get }
  var forceInput: (any GCLinearInput)? { get }
}
extension GCButtonElement {
  public var touchedInput: (any GCTouchedStateInput)? { nil }
  public var forceInput: (any GCLinearInput)? { nil }
}
public protocol GCAxisElement: GCPhysicalInputElement {
  var absoluteInput: (any GCAxisInput)? { get }
  var relativeInput: any GCRelativeInput { get }
}
extension GCAxisElement {
  public var absoluteInput: (any GCAxisInput)? { nil }
}
public protocol GCSwitchElement: GCPhysicalInputElement {
  var positionInput: any GCSwitchPositionInput { get }
}
public protocol GCDirectionPadElement: GCPhysicalInputElement {
  var left: any GCLinearInput & GCPressedStateInput { get }
  var right: any GCLinearInput & GCPressedStateInput { get }
  var up: any GCLinearInput & GCPressedStateInput { get }
  var down: any GCLinearInput & GCPressedStateInput { get }
  var xAxis: any GCAxisInput { get }
  var yAxis: any GCAxisInput { get }
  var xyAxes: any GCAxis2DInput { get }
}
public protocol GCAxis2DInput: NSObjectProtocol {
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
public protocol GCPhysicalInputSource: NSObjectProtocol {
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
public struct GCPhysicalInputElementName: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var shifter: GCPhysicalInputElementName { var it = GCPhysicalInputElementName(); it._which = "shifter"; return it }
  init() {}
}
public protocol GCPhysicalInputElementTypedName: Hashable, RawRepresentable<String>, Sendable {
  associatedtype PhysicalInputElement
}
public struct GCButtonElementName: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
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
public struct GCAxisElementName: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var steeringWheel: GCAxisElementName { var it = GCAxisElementName(); it._which = "steeringWheel"; return it }
  init() {}
}
public struct GCSwitchElementName: @unchecked Sendable {
  init() {}
}
public struct GCDirectionPadElementName: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var directionPad: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "directionPad"; return it }
  public static var leftThumbstick: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "leftThumbstick"; return it }
  public static var rightThumbstick: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "rightThumbstick"; return it }
  public static var thumbstick: GCDirectionPadElementName { var it = GCDirectionPadElementName(); it._which = "thumbstick"; return it }
  init() {}
}
public typealias GCMotionValueChangedHandler = (GCMotion) -> Void
open class GCMotion: NSObject, @unchecked Sendable {
  /// Kept and not called: no controller here moves.
  open var valueChangedHandler: GCMotionValueChangedHandler? = nil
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
  case unknown = -1
  case discharging = 0
  case charging = 1
  case full = 2
} }
open class GCDeviceHaptics: NSObject, @unchecked Sendable {
  open var supportedLocalities: Set<GCHapticsLocality> = []
  /// None for a place that the controller doesn't have, and a controller here has none.
  open func createEngine(withLocality locality: GCHapticsLocality) -> CHHapticEngine? { supportedLocalities.contains(locality) ? try? CHHapticEngine() : nil }
}
public struct GCHapticsLocality: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let `default` = GCHapticsLocality(rawValue: "Default")
  public static let all = GCHapticsLocality(rawValue: "All")
  public static let handles = GCHapticsLocality(rawValue: "Handles")
  public static let leftHandle = GCHapticsLocality(rawValue: "Left Handle")
  public static let rightHandle = GCHapticsLocality(rawValue: "Right Handle")
  public static let triggers = GCHapticsLocality(rawValue: "Triggers")
  public static let leftTrigger = GCHapticsLocality(rawValue: "Left Trigger")
  public static let rightTrigger = GCHapticsLocality(rawValue: "Right Trigger")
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
public protocol GCTouchedStateInput: NSObjectProtocol {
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
public protocol GCPressedStateInput: NSObjectProtocol {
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
open class GCRacingWheelInput: GCRacingWheelInputState, @unchecked Sendable {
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
public protocol GCAxisInput: NSObjectProtocol {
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
public protocol GCRelativeInput: NSObjectProtocol {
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
public protocol GCSwitchPositionInput: NSObjectProtocol {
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
public protocol GCLinearInput: NSObjectProtocol {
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
open class GCGamepad: GCPhysicalInputProfile, @unchecked Sendable {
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
open class GCExtendedGamepadSnapshot: GCExtendedGamepad, @unchecked Sendable {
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
open class GCGamepadSnapshot: GCGamepad, @unchecked Sendable {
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
open class GCMicroGamepadSnapshot: GCMicroGamepad, @unchecked Sendable {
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
  private var _leftThumbstickButton: ObjCBool?; public var leftThumbstickButton: ObjCBool { get { _leftThumbstickButton ?? false } set { _leftThumbstickButton = newValue } }
  public var leftThumbstickX: Float = 0
  public var leftThumbstickY: Float = 0
  public var leftTrigger: Float = 0
  public var rightShoulder: Float = 0
  private var _rightThumbstickButton: ObjCBool?; public var rightThumbstickButton: ObjCBool { get { _rightThumbstickButton ?? false } set { _rightThumbstickButton = newValue } }
  public var rightThumbstickX: Float = 0
  public var rightThumbstickY: Float = 0
  public var rightTrigger: Float = 0
  public var size: UInt16 = 0
  private var _supportsClickableThumbsticks: ObjCBool?; public var supportsClickableThumbsticks: ObjCBool { get { _supportsClickableThumbsticks ?? false } set { _supportsClickableThumbsticks = newValue } }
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
  case version1 = 256
  case version2 = 257
}
public enum GCMicroGamepadSnapshotDataVersion: Int, Sendable {
  case version1 = 256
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
public protocol GCPhysicalInputExtents: NSObjectProtocol {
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
  case `defer` = 1
  case disabled = 2
  case systemDefault = 0
  case unavailable = -1
}
public enum GCControllerHomeButtonSettingSystemAction: Int, Sendable {
  case disabled = 2
  case openCurrentApplication = 1
  case other = 0
  case unavailable = -1
}
public enum GCControllerHomeButtonSettingsCustomizationActivity: Int, Sendable {
  case customizeInAppAction = 2
  case customizeSystemAction = 1
}
public let GCProductCategoryDualSense: String = "DualSense"
public let GCProductCategoryDualShock4: String = "DualShock 4"
public let GCProductCategoryMFi: String = "MFi"
public let GCProductCategoryXboxOne: String = "Xbox One"
public let GCProductCategoryArcadeStick: String = "Arcade Stick"
public let GCProductCategoryHID: String = "HID"
public let GCProductCategorySiriRemote1stGen: String = "Siri Remote (1st Generation)"
public let GCProductCategorySiriRemote2ndGen: String = "Siri Remote (2nd Generation)"
public let GCProductCategoryControlCenterRemote: String = "Control Center Remote"
public let GCProductCategoryUniversalElectronicsRemote: String = "Universal Electronics Remote"
public let GCProductCategoryCoalescedRemote: String = "Coalesced Remote"
public let GCProductCategoryMouse: String = "Mouse"
public let GCProductCategoryKeyboard: String = "Keyboard"
public let GCProductCategorySpatialStylus: String = "GCProductCategorySpatialStylus"
public let GCProductCategorySpatialController: String = "Spatial Controller"
public let GCKeyA: String = "A"
public let GCKeyB: String = "B"
public let GCKeyC: String = "C"
public let GCKeyD: String = "D"
public let GCKeyE: String = "E"
public let GCKeyF: String = "F"
public let GCKeyG: String = "G"
public let GCKeyH: String = "H"
public let GCKeyI: String = "I"
public let GCKeyJ: String = "J"
public let GCKeyK: String = "K"
public let GCKeyL: String = "L"
public let GCKeyM: String = "M"
public let GCKeyN: String = "N"
public let GCKeyO: String = "O"
public let GCKeyP: String = "P"
public let GCKeyQ: String = "Q"
public let GCKeyR: String = "R"
public let GCKeyS: String = "S"
public let GCKeyT: String = "T"
public let GCKeyU: String = "U"
public let GCKeyV: String = "V"
public let GCKeyW: String = "W"
public let GCKeyX: String = "X"
public let GCKeyY: String = "Y"
public let GCKeyZ: String = "Z"
public let GCKeyOne: String = "One"
public let GCKeyTwo: String = "Two"
public let GCKeyThree: String = "Three"
public let GCKeyFour: String = "Four"
public let GCKeyFive: String = "Five"
public let GCKeySix: String = "Six"
public let GCKeySeven: String = "Seven"
public let GCKeyEight: String = "Eight"
public let GCKeyNine: String = "Nine"
public let GCKeyZero: String = "Zero"
public let GCKeyTab: String = "Tab"
public let GCKeySpacebar: String = "Spacebar"
public let GCKeyHyphen: String = "Hyphen"
public let GCKeyEqualSign: String = "EqualSign"
public let GCKeyOpenBracket: String = "OpenBracket"
public let GCKeyCloseBracket: String = "CloseBracket"
public let GCKeyBackslash: String = "Backslash"
public let GCKeyNonUSPound: String = "NonUSPound"
public let GCKeySemicolon: String = "Semicolon"
public let GCKeyQuote: String = "Quote"
public let GCKeyGraveAccentAndTilde: String = "GraveAccentAndTilde"
public let GCKeyComma: String = "Comma"
public let GCKeyPeriod: String = "Period"
public let GCKeySlash: String = "Slash"
public let GCKeyCapsLock: String = "CapsLock"
public let GCKeyDeleteOrBackspace: String = "DeleteOrBackspace"
public let GCKeyEscape: String = "Escape"
public let GCKeyReturnOrEnter: String = "ReturnOrEnter"
public let GCKeyNonUSBackslash: String = "NonUSBackslash"
public let GCKeyApplication: String = "Application"
public let GCKeyPower: String = "Power"
public let GCKeyF1: String = "F1"
public let GCKeyF2: String = "F2"
public let GCKeyF3: String = "F3"
public let GCKeyF4: String = "F4"
public let GCKeyF5: String = "F5"
public let GCKeyF6: String = "F6"
public let GCKeyF7: String = "F7"
public let GCKeyF8: String = "F8"
public let GCKeyF9: String = "F9"
public let GCKeyF10: String = "F10"
public let GCKeyF11: String = "F11"
public let GCKeyF12: String = "F12"
public let GCKeyF13: String = "F13"
public let GCKeyF14: String = "F14"
public let GCKeyF15: String = "F15"
public let GCKeyF16: String = "F16"
public let GCKeyF17: String = "F17"
public let GCKeyF18: String = "F18"
public let GCKeyF19: String = "F19"
public let GCKeyF20: String = "F20"
public let GCKeyPrintScreen: String = "PrintScreen"
public let GCKeyScrollLock: String = "ScrollLock"
public let GCKeyPause: String = "Pause"
public let GCKeyInsert: String = "Insert"
public let GCKeyHome: String = "Home"
public let GCKeyPageUp: String = "PageUp"
public let GCKeyDeleteForward: String = "DeleteForward"
public let GCKeyEnd: String = "End"
public let GCKeyPageDown: String = "PageDown"
public let GCKeyRightArrow: String = "RightArrow"
public let GCKeyLeftArrow: String = "LeftArrow"
public let GCKeyDownArrow: String = "DownArrow"
public let GCKeyUpArrow: String = "UpArrow"
public let GCKeyKeypadNumLock: String = "KeypadNumLock"
public let GCKeyKeypadSlash: String = "KeypadSlash"
public let GCKeyKeypadAsterisk: String = "KeypadAsterisk"
public let GCKeyKeypadHyphen: String = "KeypadHyphen"
public let GCKeyKeypadPlus: String = "KeypadPlus"
public let GCKeyKeypadEnter: String = "KeypadEnter"
public let GCKeyKeypad1: String = "Keypad1"
public let GCKeyKeypad2: String = "Keypad2"
public let GCKeyKeypad3: String = "Keypad3"
public let GCKeyKeypad4: String = "Keypad4"
public let GCKeyKeypad5: String = "Keypad5"
public let GCKeyKeypad6: String = "Keypad6"
public let GCKeyKeypad7: String = "Keypad7"
public let GCKeyKeypad8: String = "Keypad8"
public let GCKeyKeypad9: String = "Keypad9"
public let GCKeyKeypad0: String = "Keypad0"
public let GCKeyKeypadPeriod: String = "KeypadPeriod"
public let GCKeyKeypadEqualSign: String = "KeypadEqualSign"
public let GCKeyInternational1: String = "International1"
public let GCKeyInternational2: String = "International2"
public let GCKeyInternational3: String = "International3"
public let GCKeyInternational4: String = "International4"
public let GCKeyInternational5: String = "International5"
public let GCKeyInternational6: String = "International6"
public let GCKeyInternational7: String = "International7"
public let GCKeyInternational8: String = "International8"
public let GCKeyInternational9: String = "International9"
public let GCKeyLANG1: String = "LANG1"
public let GCKeyLANG2: String = "LANG2"
public let GCKeyLANG3: String = "LANG3"
public let GCKeyLANG4: String = "LANG4"
public let GCKeyLANG5: String = "LANG5"
public let GCKeyLANG6: String = "LANG6"
public let GCKeyLANG7: String = "LANG7"
public let GCKeyLANG8: String = "LANG8"
public let GCKeyLANG9: String = "LANG9"
public let GCKeyLeftControl: String = "LeftControl"
public let GCKeyLeftShift: String = "LeftShift"
public let GCKeyLeftAlt: String = "LeftAlt"
public let GCKeyLeftGUI: String = "LeftGUI"
public let GCKeyRightControl: String = "RightControl"
public let GCKeyRightShift: String = "RightShift"
public let GCKeyRightAlt: String = "RightAlt"
public let GCKeyRightGUI: String = "RightGUI"
public let GCInputLeftShoulder: String = "Left Shoulder"
public let GCInputRightShoulder: String = "Right Shoulder"
public let GCInputLeftTrigger: String = "Left Trigger"
public let GCInputRightTrigger: String = "Right Trigger"
public let GCInputButtonMenu: String = "Button Menu"
public let GCInputButtonHome: String = "Button Home"
public let GCInputButtonOptions: String = "Button Options"
public let GCInputButtonA: String = "Button A"
public let GCInputButtonB: String = "Button B"
public let GCInputButtonX: String = "Button X"
public let GCInputButtonY: String = "Button Y"
public let GCInputDirectionPad: String = "Direction Pad"
public let GCInputLeftThumbstick: String = "Left Thumbstick"
public let GCInputRightThumbstick: String = "Right Thumbstick"
public let GCInputLeftThumbstickButton: String = "Left Thumbstick Button"
public let GCInputRightThumbstickButton: String = "Right Thumbstick Button"
public let GCInputDualShockTouchpadButton: String = "Touchpad Button"
public let GCInputDualShockTouchpadOne: String = "Touchpad 1"
public let GCInputDualShockTouchpadTwo: String = "Touchpad 2"
public let GCInputButtonShare: String = "Button Share"
public let GCInputXboxPaddleOne: String = "Paddle 1"
public let GCInputXboxPaddleTwo: String = "Paddle 2"
public let GCInputXboxPaddleThree: String = "Paddle 3"
public let GCInputXboxPaddleFour: String = "Paddle 4"
public let GCInputMicroGamepadDpad: String = "Direction Pad"
public let GCInputMicroGamepadButtonA: String = "Button A"
public let GCInputMicroGamepadButtonX: String = "Button X"
public let GCInputMicroGamepadButtonMenu: String = "Button Menu"
public let GCInputDirectionalDpad: String = "Direction Pad"
public let GCInputDirectionalCardinalDpad: String = "Cardinal Direction Pad"
public let GCInputDirectionalTouchSurfaceButton: String = "Button A"
public let GCInputDirectionalCenterButton: String = "Button Center"
public let GCInputStylusPrimaryButton: String = "GCInputStylusPrimaryButton"
public let GCInputStylusSecondaryButton: String = "GCInputStylusSecondaryButton"
public let GCInputStylusTip: String = "GCInputStylusTip"
public func GCPoint2Make(_ a: Float, _ b: Float) -> GCPoint2 { _idle(); return GCPoint2() }
// let GCPoint2Zero: GCPoint2
public func GCPoint2Equal(_ a: GCPoint2, _ b: GCPoint2) -> Bool { _idle(); return false }
public func NSStringFromGCPoint2(_ a: GCPoint2) -> String { _idle(); return "" }
public let GCHapticDurationInfinite: Float = 1000000.0
public let GCInputSteeringWheel: String = "GCInputSteeringWheel"
public let GCInputShifter: String = "GCInputShifter"
public let GCInputPedalClutch: String = "GCInputPedalClutch"
public let GCInputPedalAccelerator: String = "GCInputPedalAccelerator"
public let GCInputPedalBrake: String = "GCInputPedalBrake"
public let GCInputLeftPaddle: String = "GCInputLeftPaddle"
public let GCInputRightPaddle: String = "GCInputRightPaddle"
public let kIOHIDGCSyntheticDeviceKey: String = "GCSyntheticDevice"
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
