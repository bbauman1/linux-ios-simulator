// The names of Apple's TouchController, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import Metal
import GameController

func _missing<T>(_ what: String = #function) -> T { fatalError("TouchController: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class TCTouchController: NSObject, @unchecked Sendable {
  open var buttons: [TCButton] = []
  open var controls: [any TCControl] = []
  private var _device: (any MTLDevice)?; open var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  open var directionPads: [TCDirectionPad] = []
  open var drawableSize: CGSize = .zero
  open var size: CGSize = .zero
  open var switches: [TCSwitch] = []
  open var isConnected: Bool = false
  public static var isSupported: Bool { false }
  open var throttles: [TCThrottle] = []
  open var thumbsticks: [TCThumbstick] = []
  open var touchpads: [TCTouchpad] = []
  private var _controller: GCController?; open var controller: GCController { get { _controller ?? _missing() } set { _controller = newValue } }
  public convenience init(descriptor: TCTouchControllerDescriptor) { self.init() }
  open func addButton(descriptor: TCButtonDescriptor) -> TCButton { _missing("addButton") }
  open func addDirectionPad(descriptor: TCDirectionPadDescriptor) -> TCDirectionPad { TCDirectionPad() }
  open func addSwitch(descriptor: TCSwitchDescriptor) -> TCSwitch { TCSwitch() }
  open func addThrottle(descriptor: TCThrottleDescriptor) -> TCThrottle { TCThrottle() }
  open func addThumbstick(descriptor: TCThumbstickDescriptor) -> TCThumbstick { TCThumbstick() }
  open func addTouchpad(descriptor: TCTouchpadDescriptor) -> TCTouchpad { TCTouchpad() }
  open func connect() {  }
  open func disconnect() {  }
  open func control(at: CGPoint) -> (any TCControl)? { nil }
  open func automaticallyLayoutControls(for a: [TCControlLabel]) {  }
  open func render(using: any MTLRenderCommandEncoder) {  }
  open func handleTouchBegan(at: CGPoint, index: Int) -> Bool { false }
  open func handleTouchEnded(at: CGPoint, index: Int) -> Bool { false }
  open func handleTouchMoved(at: CGPoint, index: Int) -> Bool { false }
  open func removeControl(_ a: any TCControl) {  }
  open func removeAllControls() {  }
}
open class TCTouchControllerDescriptor: NSObject, @unchecked Sendable {
  private var _colorPixelFormat: MTLPixelFormat?; open var colorPixelFormat: MTLPixelFormat { get { _colorPixelFormat ?? _missing() } set { _colorPixelFormat = newValue } }
  private var _depthAttachmentPixelFormat: MTLPixelFormat?; open var depthAttachmentPixelFormat: MTLPixelFormat { get { _depthAttachmentPixelFormat ?? _missing() } set { _depthAttachmentPixelFormat = newValue } }
  private var _device: (any MTLDevice)?; open var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  open var drawableSize: CGSize = .zero
  open var sampleCount: Int = 0
  open var size: CGSize = .zero
  private var _stencilAttachmentPixelFormat: MTLPixelFormat?; open var stencilAttachmentPixelFormat: MTLPixelFormat { get { _stencilAttachmentPixelFormat ?? _missing() } set { _stencilAttachmentPixelFormat = newValue } }
}
open class TCButtonDescriptor: NSObject, @unchecked Sendable {
  open var contents: TCControlContents? = nil
  open var highlightDuration: TimeInterval = 0
  open var zIndex: Int = 0
  private var _label: TCControlLabel?; open var label: TCControlLabel { get { if let it = _label { return it }; let it: TCControlLabel = TCControlLabel(); _label = it; return it } set { _label = newValue } }
  open var offset: CGPoint = .zero
  open var size: CGSize = .zero
  open var anchor: TCControlLayoutAnchor = .bottomCenter
  open var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem = .absolute
  open var colliderShape: TCColliderShape = .circle
}
public enum TCControlLayoutAnchor: Int, Sendable {
  case bottomCenter = 7
  case bottomLeft = 6
  case bottomRight = 8
  case center = 4
  case centerLeft = 3
  case centerRight = 5
  case topCenter = 1
  case topLeft = 0
  case topRight = 2
}
public enum TCControlLayoutAnchorCoordinateSystem: Int, Sendable {
  case absolute = 1
  case relative = 0
}
public enum TCColliderShape: Int, Sendable {
  case circle = 0
  case leftSide = 2
  case rect = 1
  case rightSide = 3
}
open class TCDirectionPadDescriptor: NSObject, @unchecked Sendable {
  open var compositeLabel: TCControlLabel? = nil
  open var downContents: TCControlContents? = nil
  open var downLabel: TCControlLabel? = nil
  open var highlightDuration: TimeInterval = 0
  open var inputIsMutuallyExclusive: Bool = false
  open var isDigital: Bool = false
  open var isRadial: Bool = false
  open var leftContents: TCControlContents? = nil
  open var leftLabel: TCControlLabel? = nil
  open var offset: CGPoint = .zero
  open var rightContents: TCControlContents? = nil
  open var rightLabel: TCControlLabel? = nil
  open var size: CGSize = .zero
  open var upContents: TCControlContents? = nil
  open var upLabel: TCControlLabel? = nil
  open var zIndex: Int = 0
  open var anchor: TCControlLayoutAnchor = .bottomCenter
  open var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem = .absolute
  open var colliderShape: TCColliderShape = .circle
}
open class TCSwitchDescriptor: NSObject, @unchecked Sendable {
  open var contents: TCControlContents? = nil
  open var highlightDuration: TimeInterval = 0
  private var _label: TCControlLabel?; open var label: TCControlLabel { get { if let it = _label { return it }; let it: TCControlLabel = TCControlLabel(); _label = it; return it } set { _label = newValue } }
  open var offset: CGPoint = .zero
  open var size: CGSize = .zero
  open var switchedOnContents: TCControlContents? = nil
  open var zIndex: Int = 0
  open var anchor: TCControlLayoutAnchor = .bottomCenter
  open var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem = .absolute
  open var colliderShape: TCColliderShape = .circle
}
open class TCThrottleDescriptor: NSObject, @unchecked Sendable {
  open var backgroundContents: TCControlContents? = nil
  open var baseValue: CGFloat = 0
  open var highlightDuration: TimeInterval = 0
  open var indicatorContents: TCControlContents? = nil
  open var indicatorSize: CGSize = .zero
  private var _label: TCControlLabel?; open var label: TCControlLabel { get { if let it = _label { return it }; let it: TCControlLabel = TCControlLabel(); _label = it; return it } set { _label = newValue } }
  open var offset: CGPoint = .zero
  open var orientation: TCThrottle.Orientation = .horizontal
  open var size: CGSize = .zero
  open var snapsToBaseValue: Bool = false
  open var throttleSize: CGSize = .zero
  open var zIndex: Int = 0
  open var anchor: TCControlLayoutAnchor = .bottomCenter
  open var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem = .absolute
  open var colliderShape: TCColliderShape = .circle
}
open class TCThumbstickDescriptor: NSObject, @unchecked Sendable {
  open var backgroundContents: TCControlContents? = nil
  open var hidesWhenNotPressed: Bool = false
  open var highlightDuration: TimeInterval = 0
  private var _label: TCControlLabel?; open var label: TCControlLabel { get { if let it = _label { return it }; let it: TCControlLabel = TCControlLabel(); _label = it; return it } set { _label = newValue } }
  open var offset: CGPoint = .zero
  open var size: CGSize = .zero
  open var stickContents: TCControlContents? = nil
  open var stickSize: CGSize = .zero
  open var zIndex: Int = 0
  open var anchor: TCControlLayoutAnchor = .bottomCenter
  open var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem = .absolute
  open var colliderShape: TCColliderShape = .circle
}
open class TCTouchpadDescriptor: NSObject, @unchecked Sendable {
  open var contents: TCControlContents? = nil
  open var highlightDuration: TimeInterval = 0
  private var _label: TCControlLabel?; open var label: TCControlLabel { get { if let it = _label { return it }; let it: TCControlLabel = TCControlLabel(); _label = it; return it } set { _label = newValue } }
  open var offset: CGPoint = .zero
  open var reportsRelativeValues: Bool = false
  open var size: CGSize = .zero
  open var zIndex: Int = 0
  open var anchor: TCControlLayoutAnchor = .bottomCenter
  open var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem = .absolute
  open var colliderShape: TCColliderShape = .circle
}
public protocol TCControl {
  var isEnabled: Bool { get }
  var highlightDuration: TimeInterval { get }
  var label: TCControlLabel { get }
  var isPressed: Bool { get }
  func handleTouchBegan(at: CGPoint)
  func handleTouchMoved(at: CGPoint)
  func handleTouchEnded(at: CGPoint)
  var colliderShape: TCColliderShape { get }
}
extension TCControl {
  public var isEnabled: Bool { false }
  public var highlightDuration: TimeInterval { 0 }
  public var isPressed: Bool { false }
  public func handleTouchBegan(at: CGPoint) {  }
  public func handleTouchMoved(at: CGPoint) {  }
  public func handleTouchEnded(at: CGPoint) {  }
  public var colliderShape: TCColliderShape { .circle }
}
open class TCControlLabel: NSObject, @unchecked Sendable {
  open var role: TCControlLabel.Role = .button
  public static let buttonA: TCControlLabel = TCControlLabel()
  public static let buttonB: TCControlLabel = TCControlLabel()
  public static let buttonLeftShoulder: TCControlLabel = TCControlLabel()
  public static let buttonLeftTrigger: TCControlLabel = TCControlLabel()
  public static let buttonMenu: TCControlLabel = TCControlLabel()
  public static let buttonOptions: TCControlLabel = TCControlLabel()
  public static let buttonRightShoulder: TCControlLabel = TCControlLabel()
  public static let buttonRightTrigger: TCControlLabel = TCControlLabel()
  public static let buttonX: TCControlLabel = TCControlLabel()
  public static let buttonY: TCControlLabel = TCControlLabel()
  public static let directionPad: TCControlLabel = TCControlLabel()
  public static let leftThumbstick: TCControlLabel = TCControlLabel()
  public static let leftThumbstickButton: TCControlLabel = TCControlLabel()
  public static let rightThumbstick: TCControlLabel = TCControlLabel()
  public static let rightThumbstickButton: TCControlLabel = TCControlLabel()
  open var name: String = ""
  public convenience init(name: String, role: TCControlLabel.Role) { self.init(); self.name = name; self.role = role }
}
extension TCControlLabel { public enum Role: Int, Sendable {
  case button
  case directionPad
} }
@preconcurrency @MainActor open class TCButton: UIView {
  open var contents: TCControlContents? = nil
  open var highlightDuration: TimeInterval = 0
  open var colliderShape: TCColliderShape = .circle
}
open class TCDirectionPad: NSObject, @unchecked Sendable {
  open var compositeLabel: TCControlLabel? = nil
  open var downContents: TCControlContents? = nil
  open var downLabel: TCControlLabel? = nil
  open var highlightDuration: TimeInterval = 0
  open var inputIsMutuallyExclusive: Bool = false
  open var isDigital: Bool = false
  open var isRadial: Bool = false
  open var leftContents: TCControlContents? = nil
  open var leftLabel: TCControlLabel? = nil
  open var rightContents: TCControlContents? = nil
  open var rightLabel: TCControlLabel? = nil
  open var upContents: TCControlContents? = nil
  open var upLabel: TCControlLabel? = nil
  open var colliderShape: TCColliderShape = .circle
}
open class TCSwitch: NSObject, @unchecked Sendable {
  open var contents: TCControlContents? = nil
  open var highlightDuration: TimeInterval = 0
  open var isSwitchedOn: Bool = false
  open var switchedOnContents: TCControlContents? = nil
  open var colliderShape: TCColliderShape = .circle
}
open class TCThumbstick: NSObject, @unchecked Sendable {
  open var backgroundContents: TCControlContents? = nil
  open var hidesWhenNotPressed: Bool = false
  open var highlightDuration: TimeInterval = 0
  open var stickContents: TCControlContents? = nil
  open var stickSize: CGSize = .zero
  open var colliderShape: TCColliderShape = .circle
}
open class TCThrottle: NSObject, @unchecked Sendable {
  open var backgroundContents: TCControlContents? = nil
  open var baseValue: CGFloat = 0
  open var highlightDuration: TimeInterval = 0
  open var indicatorContents: TCControlContents? = nil
  open var indicatorSize: CGSize = .zero
  open var snapsToBaseValue: Bool = false
  open var throttleSize: CGSize = .zero
  open var colliderShape: TCColliderShape = .circle
  open var orientation: TCThrottle.Orientation = .horizontal
}
extension TCThrottle { public enum Orientation: Int, Sendable {
  case horizontal
  case vertical
} }
open class TCTouchpad: NSObject, @unchecked Sendable {
  open var contents: TCControlContents? = nil
  open var highlightDuration: TimeInterval = 0
  open var reportsRelativeValues: Bool = false
  open var colliderShape: TCColliderShape = .circle
}
open class TCControlContents: NSObject, @unchecked Sendable {
  open var images: [TCControlImage] = []
  public convenience init(images: [TCControlImage]) { self.init(); self.images = images }
  public static func buttonContents(forSystemImageNamed: String, size: CGSize, shape: TCControlContents.ButtonShape, controller: TCTouchController) -> TCControlContents { TCControlContents() }
  public static func directionPadContents(label: TCControlLabel, size: CGSize, style: TCControlContents.DpadElementStyle, direction: TCControlContents.DpadDirection, controller: TCTouchController) -> TCControlContents { TCControlContents() }
  public static func switchedOnContents(forSystemImageNamed: String, size: CGSize, shape: TCControlContents.ButtonShape, controller: TCTouchController) -> TCControlContents { TCControlContents() }
  public static func throttleBackgroundContents(size: CGSize, controller: TCTouchController) -> TCControlContents { TCControlContents() }
  public static func throttleIndicatorContents(size: CGSize, controller: TCTouchController) -> TCControlContents { TCControlContents() }
  public static func thumbstickStickBackgroundContents(size: CGSize, controller: TCTouchController) -> TCControlContents { TCControlContents() }
  public static func thumbstickStickContents(size: CGSize, controller: TCTouchController) -> TCControlContents { TCControlContents() }
}
extension TCControlContents { public enum ButtonShape: Int, Sendable {
  case circle
  case rect
} }
extension TCControlContents { public enum DpadDirection: Int, Sendable {
  case down
  case left
  case right
  case up
} }
extension TCControlContents { public enum DpadElementStyle: Int, Sendable {
  case circle
  case pentagon
} }
open class TCControlImage: NSObject, @unchecked Sendable {
  open var highlightTexture: (any MTLTexture)? = nil
  open var offset: CGPoint = .zero
  open var size: CGSize = .zero
  private var _texture: (any MTLTexture)?; open var texture: any MTLTexture { get { _texture ?? _missing() } set { _texture = newValue } }
  private var _tintColor: CGColor?; open var tintColor: CGColor { get { if let it = _tintColor { return it }; let it: CGColor = CGColor(red: 0, green: 0, blue: 0, alpha: 1); _tintColor = it; return it } set { _tintColor = newValue } }
  public convenience init?(cgImage: CGImage, size: CGSize, device: any MTLDevice) { self.init(); self.size = size }
  public convenience init(texture: any MTLTexture, size: CGSize) { self.init(); self.texture = texture; self.size = size }
  public convenience init(texture: any MTLTexture, size: CGSize, highlight: (any MTLTexture)? = nil, offset: CGPoint, tintColor: CGColor) { self.init(); self.texture = texture; self.size = size; self.offset = offset; self.tintColor = tintColor }
  public convenience init?(uiImage: UIImage, size: CGSize, device: any MTLDevice) { self.init(); self.size = size }
  public convenience init?(CGImage: CGImage, size: CGSize, device: any MTLDevice) { self.init(); self.size = size }
  public convenience init?(UIImage: UIImage, size: CGSize, device: any MTLDevice) { self.init(); self.size = size }
  public convenience init(texture: any MTLTexture, size: CGSize, highlightTexture: (any MTLTexture)? = nil, offset: CGPoint, tintColor: CGColor) { self.init(); self.texture = texture; self.size = size; self.highlightTexture = highlightTexture; self.offset = offset; self.tintColor = tintColor }
}
public protocol TCControlLayout {
  var anchor: TCControlLayoutAnchor { get }
  var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem { get }
  var offset: CGPoint { get }
  var position: CGPoint { get }
  var size: CGSize { get }
  var zIndex: Int { get }
}
extension TCControlLayout {
  public var anchor: TCControlLayoutAnchor { .bottomCenter }
  public var anchorCoordinateSystem: TCControlLayoutAnchorCoordinateSystem { .absolute }
  public var offset: CGPoint { .zero }
  public var position: CGPoint { .zero }
  public var size: CGSize { .zero }
  public var zIndex: Int { 0 }
}
public let TCGameControllerProductCategoryTouchController: String = "Touch Controller"
