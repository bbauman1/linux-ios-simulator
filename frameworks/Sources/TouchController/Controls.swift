@_exported import CoreGraphics
@_exported import Foundation
import GameController
import Metal
@_exported import UIKit

// The controls that lie on a game, and what they tell its controller. Points have their origin at the top left, as in views.

public let TCGameControllerProductCategoryTouchController = "Touch Controller"

public protocol TCControlLayout: NSObjectProtocol {
  var anchor: TCControlLayoutAnchor { get set }
  var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem { get set }
  /// From the anchor to the middle of the control
  var offset: CGPoint { get set }
  var position: CGPoint { get }
  var size: CGSize { get set }
  /// Lower ones are drawn first.
  var zIndex: Int { get set }
}
public protocol TCControl: TCControlLayout {
  var colliderShape: TCColliderShape { get }
  var highlightDuration: TimeInterval { get set }  // optional at Apple
  var isEnabled: Bool { get set }
  var isPressed: Bool { get }
  var label: TCControlLabel { get }
  func handleTouchBegan(at point: CGPoint)
  func handleTouchMoved(at point: CGPoint)
  func handleTouchEnded(at point: CGPoint)
}
open class TCControlLabel: NSObject, @unchecked Sendable {
  public let name: String, role: Role
  public init(name: String, role: Role) { self.name = name; self.role = role }
  open override func isEqual(_ object: Any?) -> Bool { (object as? TCControlLabel).map { $0.name == name && $0.role == role } ?? false }
  open override var hash: Int { name.hash }
  open override var description: String { "<TCControlLabel \(name)>" }
  open class var buttonA: TCControlLabel { .init(name: GCInputButtonA, role: .button) }
  open class var buttonB: TCControlLabel { .init(name: GCInputButtonB, role: .button) }
  open class var buttonX: TCControlLabel { .init(name: GCInputButtonX, role: .button) }
  open class var buttonY: TCControlLabel { .init(name: GCInputButtonY, role: .button) }
  open class var buttonMenu: TCControlLabel { .init(name: GCInputButtonMenu, role: .button) }
  open class var buttonOptions: TCControlLabel { .init(name: GCInputButtonOptions, role: .button) }
  open class var buttonLeftShoulder: TCControlLabel { .init(name: GCInputLeftShoulder, role: .button) }
  open class var buttonRightShoulder: TCControlLabel { .init(name: GCInputRightShoulder, role: .button) }
  open class var buttonLeftTrigger: TCControlLabel { .init(name: GCInputLeftTrigger, role: .button) }
  open class var buttonRightTrigger: TCControlLabel { .init(name: GCInputRightTrigger, role: .button) }
  open class var leftThumbstickButton: TCControlLabel { .init(name: GCInputLeftThumbstickButton, role: .button) }
  open class var rightThumbstickButton: TCControlLabel { .init(name: GCInputRightThumbstickButton, role: .button) }
  open class var directionPad: TCControlLabel { .init(name: GCInputDirectionPad, role: .directionPad) }
  open class var leftThumbstick: TCControlLabel { .init(name: GCInputLeftThumbstick, role: .directionPad) }
  open class var rightThumbstick: TCControlLabel { .init(name: GCInputRightThumbstick, role: .directionPad) }
}

/// What descriptors of all kinds have
open class _TCDescriptor: NSObject, @unchecked Sendable {
  open var anchor = TCControlLayoutAnchor.center, anchorCoordinateSystem = TCControlLayoutAnchorCoordinateSystem.relative, offset = CGPoint.zero, size = CGSize(width: 50, height: 50), zIndex = 0
  open var colliderShape = TCColliderShape.circle, highlightDuration: TimeInterval = 0.2
  public override init() {}
}
open class TCButtonDescriptor: _TCDescriptor, @unchecked Sendable { open var label = TCControlLabel.buttonA, contents: TCControlContents? }
open class TCSwitchDescriptor: _TCDescriptor, @unchecked Sendable { open var label = TCControlLabel.buttonA, contents: TCControlContents?, switchedOnContents: TCControlContents? }
open class TCThumbstickDescriptor: _TCDescriptor, @unchecked Sendable {
  open var label = TCControlLabel.leftThumbstick, backgroundContents: TCControlContents?, stickContents: TCControlContents?, stickSize = CGSize(width: 60, height: 60), hidesWhenNotPressed = false
  public override init() { super.init(); size = CGSize(width: 120, height: 120) }
}
open class TCThrottleDescriptor: _TCDescriptor, @unchecked Sendable {
  open var label = TCControlLabel.buttonRightTrigger, backgroundContents: TCControlContents?, indicatorContents: TCControlContents?, indicatorSize = CGSize(width: 50, height: 50), throttleSize = CGSize(width: 50, height: 150)
  open var orientation = TCThrottle.Orientation.vertical, baseValue: CGFloat = 0, snapsToBaseValue = false
  public override init() { super.init(); size = CGSize(width: 50, height: 150); colliderShape = .rect }
}
open class TCTouchpadDescriptor: _TCDescriptor, @unchecked Sendable {
  open var label = TCControlLabel.rightThumbstick, contents: TCControlContents?, reportsRelativeValues = false
  public override init() { super.init(); size = CGSize(width: 200, height: 200); colliderShape = .rect }
}
open class TCDirectionPadDescriptor: _TCDescriptor, @unchecked Sendable {
  open var compositeLabel: TCControlLabel?, upLabel: TCControlLabel?, downLabel: TCControlLabel?, leftLabel: TCControlLabel?, rightLabel: TCControlLabel?
  open var upContents: TCControlContents?, downContents: TCControlContents?, leftContents: TCControlContents?, rightContents: TCControlContents?
  open var isDigital = false, isRadial = false, inputIsMutuallyExclusive = false
  public override init() { super.init(); size = CGSize(width: 150, height: 150) }
}

/// What the controls of all kinds do
open class _TCControl: NSObject, TCControl, @unchecked Sendable {
  weak var owner: TCTouchController?
  open var anchor: TCControlLayoutAnchor, anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem, offset: CGPoint, size: CGSize, zIndex: Int, highlightDuration: TimeInterval
  public let colliderShape: TCColliderShape, label: TCControlLabel
  open var isEnabled = true { didSet { if !isEnabled, isPressed { handleTouchEnded(at: position) } } }
  open fileprivate(set) var isPressed = false { didSet { if oldValue != isPressed { changed = ProcessInfo.processInfo.systemUptime } } }
  private var changed = -1e9
  init(_ d: _TCDescriptor, _ label: TCControlLabel, _ owner: TCTouchController) {
    self.owner = owner; self.label = label; anchor = d.anchor; anchorCoordinateSystem = d.anchorCoordinateSystem; offset = d.offset; size = d.size; zIndex = d.zIndex; highlightDuration = d.highlightDuration; colliderShape = d.colliderShape
  }
  open var position: CGPoint { guard let owner else { return offset }; let at = owner.place(anchor, anchorCoordinateSystem); return CGPoint(x: at.x + offset.x, y: at.y + offset.y) }
  /// 1 while it is pressed, and then less until it is dark again
  var glow: Double { isPressed ? 1 : highlightDuration <= 0 ? 0 : max(0, 1 - (ProcessInfo.processInfo.systemUptime - changed) / highlightDuration) }
  func contains(_ point: CGPoint) -> Bool {
    let middle = position, x = point.x - middle.x, y = point.y - middle.y
    return switch colliderShape {
    case .circle: x * x / max(size.width * size.width / 4, 1e-9) + y * y / max(size.height * size.height / 4, 1e-9) <= 1
    case .rect: abs(x) <= size.width / 2 && abs(y) <= size.height / 2
    case .leftSide: point.x < (owner?.size.width ?? 0) / 2
    case .rightSide: point.x >= (owner?.size.width ?? 0) / 2
    }
  }
  open func handleTouchBegan(at point: CGPoint) { isPressed = true }
  open func handleTouchMoved(at point: CGPoint) {}
  open func handleTouchEnded(at point: CGPoint) { isPressed = false }
  /// The pictures to draw, each with its place and how bright it is
  func pictures() -> [(TCControlContents, CGPoint, Double)] { [] }
}
open class TCButton: _TCControl, @unchecked Sendable {
  open var contents: TCControlContents?
  init(_ d: TCButtonDescriptor, _ owner: TCTouchController) { contents = d.contents; super.init(d, d.label, owner) }
  open override func handleTouchBegan(at point: CGPoint) { super.handleTouchBegan(at: point); owner?.controller._button(label.name).setValue(1) }
  open override func handleTouchEnded(at point: CGPoint) { super.handleTouchEnded(at: point); owner?.controller._button(label.name).setValue(0) }
  override func pictures() -> [(TCControlContents, CGPoint, Double)] { contents.map { [($0, position, glow)] } ?? [] }
}
/// Each touch turns it on or off.
open class TCSwitch: _TCControl, @unchecked Sendable {
  open var contents: TCControlContents?, switchedOnContents: TCControlContents?
  open private(set) var isSwitchedOn = false
  init(_ d: TCSwitchDescriptor, _ owner: TCTouchController) { contents = d.contents; switchedOnContents = d.switchedOnContents; super.init(d, d.label, owner) }
  open override func handleTouchBegan(at point: CGPoint) { super.handleTouchBegan(at: point); isSwitchedOn.toggle(); owner?.controller._button(label.name).setValue(isSwitchedOn ? 1 : 0) }
  override func pictures() -> [(TCControlContents, CGPoint, Double)] { ((isSwitchedOn ? switchedOnContents : nil) ?? contents).map { [($0, position, glow)] } ?? [] }
}
open class TCThumbstick: _TCControl, @unchecked Sendable {
  open var backgroundContents: TCControlContents?, stickContents: TCControlContents?, stickSize: CGSize, hidesWhenNotPressed: Bool
  private var middle: CGPoint?, tilt = CGPoint.zero
  init(_ d: TCThumbstickDescriptor, _ owner: TCTouchController) { backgroundContents = d.backgroundContents; stickContents = d.stickContents; stickSize = d.stickSize; hidesWhenNotPressed = d.hidesWhenNotPressed; super.init(d, d.label, owner) }
  /// How far the stick goes from the middle
  private var reach: CGFloat { max(1, max(size.width, size.height) / 2) }
  open override func handleTouchBegan(at point: CGPoint) {
    super.handleTouchBegan(at: point)
    // One that answers to half of the screen is wherever the thumb comes down.
    middle = colliderShape == .leftSide || colliderShape == .rightSide ? point : position; handleTouchMoved(at: point)
  }
  open override func handleTouchMoved(at point: CGPoint) {
    guard let middle else { return }
    var x = (point.x - middle.x) / reach, y = (point.y - middle.y) / reach; let far = hypot(x, y); if far > 1 { x /= far; y /= far }
    tilt = CGPoint(x: x, y: y); owner?.controller._pad(label.name).setValueForXAxis(Float(x), yAxis: Float(-y))
  }
  open override func handleTouchEnded(at point: CGPoint) { super.handleTouchEnded(at: point); middle = nil; tilt = .zero; owner?.controller._pad(label.name).setValueForXAxis(0, yAxis: 0) }
  override func pictures() -> [(TCControlContents, CGPoint, Double)] {
    if hidesWhenNotPressed, !isPressed { return [] }; let at = middle ?? position
    return (backgroundContents.map { [($0, at, glow)] } ?? []) + (stickContents.map { [($0, CGPoint(x: at.x + tilt.x * reach, y: at.y + tilt.y * reach), glow)] } ?? [])
  }
}
open class TCThrottle: _TCControl, @unchecked Sendable {
  open var backgroundContents: TCControlContents?, indicatorContents: TCControlContents?, indicatorSize: CGSize, throttleSize: CGSize, snapsToBaseValue: Bool
  open var baseValue: CGFloat { didSet { if !isPressed, snapsToBaseValue { set(baseValue) } } }
  public let orientation: Orientation
  private var value: CGFloat
  init(_ d: TCThrottleDescriptor, _ owner: TCTouchController) {
    backgroundContents = d.backgroundContents; indicatorContents = d.indicatorContents; indicatorSize = d.indicatorSize; throttleSize = d.throttleSize; baseValue = d.baseValue; snapsToBaseValue = d.snapsToBaseValue; orientation = d.orientation; value = d.baseValue
    super.init(d, d.label, owner); set(baseValue)
  }
  private func set(_ new: CGFloat) { value = max(0, min(1, new)); owner?.controller._button(label.name).setValue(Float(value)) }
  /// How long the way is
  private var length: CGFloat { max(1, orientation == .vertical ? throttleSize.height - indicatorSize.height : throttleSize.width - indicatorSize.width) }
  open override func handleTouchBegan(at point: CGPoint) { super.handleTouchBegan(at: point); handleTouchMoved(at: point) }
  open override func handleTouchMoved(at point: CGPoint) { let at = position; set(0.5 + (orientation == .vertical ? at.y - point.y : point.x - at.x) / length) }
  open override func handleTouchEnded(at point: CGPoint) { super.handleTouchEnded(at: point); if snapsToBaseValue { set(baseValue) } }
  override func pictures() -> [(TCControlContents, CGPoint, Double)] {
    let at = position, away = (value - 0.5) * length
    return (backgroundContents.map { [($0, at, glow)] } ?? []) + (indicatorContents.map { [($0, orientation == .vertical ? CGPoint(x: at.x, y: at.y - away) : CGPoint(x: at.x + away, y: at.y), glow)] } ?? [])
  }
}
open class TCTouchpad: _TCControl, @unchecked Sendable {
  open var contents: TCControlContents?, reportsRelativeValues: Bool
  private var last = CGPoint.zero
  init(_ d: TCTouchpadDescriptor, _ owner: TCTouchController) { contents = d.contents; reportsRelativeValues = d.reportsRelativeValues; super.init(d, d.label, owner) }
  private func tell(_ x: CGFloat, _ y: CGFloat) { owner?.controller._pad(label.name).setValueForXAxis(Float(max(-1, min(1, x / max(size.width / 2, 1)))), yAxis: Float(max(-1, min(1, -y / max(size.height / 2, 1))))) }
  open override func handleTouchBegan(at point: CGPoint) { super.handleTouchBegan(at: point); last = point; if !reportsRelativeValues { tell(point.x - position.x, point.y - position.y) } }
  open override func handleTouchMoved(at point: CGPoint) { if reportsRelativeValues { tell(point.x - last.x, point.y - last.y); last = point } else { tell(point.x - position.x, point.y - position.y) } }
  open override func handleTouchEnded(at point: CGPoint) { super.handleTouchEnded(at: point); tell(0, 0) }
  override func pictures() -> [(TCControlContents, CGPoint, Double)] { contents.map { [($0, position, glow)] } ?? [] }
}
/// A cross: one pad of the controller, or four buttons.
open class TCDirectionPad: _TCControl, @unchecked Sendable {
  public let compositeLabel: TCControlLabel?, upLabel: TCControlLabel?, downLabel: TCControlLabel?, leftLabel: TCControlLabel?, rightLabel: TCControlLabel?
  open var upContents: TCControlContents?, downContents: TCControlContents?, leftContents: TCControlContents?, rightContents: TCControlContents?
  open var isDigital: Bool, isRadial: Bool, inputIsMutuallyExclusive: Bool
  private var now = CGPoint.zero
  init(_ d: TCDirectionPadDescriptor, _ owner: TCTouchController) {
    compositeLabel = d.compositeLabel; upLabel = d.upLabel; downLabel = d.downLabel; leftLabel = d.leftLabel; rightLabel = d.rightLabel; upContents = d.upContents; downContents = d.downContents; leftContents = d.leftContents; rightContents = d.rightContents
    isDigital = d.isDigital; isRadial = d.isRadial; inputIsMutuallyExclusive = d.inputIsMutuallyExclusive; super.init(d, d.compositeLabel ?? d.upLabel ?? .directionPad, owner)
  }
  private func set(_ x: CGFloat, _ y: CGFloat) {
    now = CGPoint(x: x, y: y); guard let controller = owner?.controller else { return }
    if let compositeLabel { return controller._pad(compositeLabel.name).setValueForXAxis(Float(x), yAxis: Float(y)) }
    for (label, value) in [(upLabel, y), (downLabel, -y), (leftLabel, -x), (rightLabel, x)] { if let label { controller._button(label.name).setValue(Float(max(0, value))) } }
  }
  open override func handleTouchBegan(at point: CGPoint) { super.handleTouchBegan(at: point); handleTouchMoved(at: point) }
  open override func handleTouchMoved(at point: CGPoint) {
    var x = max(-1, min(1, (point.x - position.x) / max(size.width / 2, 1))), y = max(-1, min(1, (position.y - point.y) / max(size.height / 2, 1)))
    let far = hypot(x, y); guard far > 0.1 else { return set(0, 0) }
    // Eight directions, as on a cross: beside an axis only that one counts.
    if abs(x) < far * 0.383 || inputIsMutuallyExclusive && abs(x) < abs(y) { x = 0 }; if abs(y) < far * 0.383 || inputIsMutuallyExclusive && x != 0 { y = 0 }
    if isDigital || isRadial { x = x == 0 ? 0 : x < 0 ? -1 : 1; y = y == 0 ? 0 : y < 0 ? -1 : 1 }; set(x, y)
  }
  open override func handleTouchEnded(at point: CGPoint) { super.handleTouchEnded(at: point); set(0, 0) }
  override func pictures() -> [(TCControlContents, CGPoint, Double)] {
    let at = position, w = size.width / 3, h = size.height / 3
    return [(upContents, 0, -h, now.y > 0), (downContents, 0, h, now.y < 0), (leftContents, -w, 0, now.x < 0), (rightContents, w, 0, now.x > 0)].compactMap { contents, x, y, on in contents.map { ($0, CGPoint(x: at.x + x, y: at.y + y), on ? glow : 0) } }
  }
}
