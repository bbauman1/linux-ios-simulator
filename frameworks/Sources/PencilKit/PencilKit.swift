// The names of Apple's PencilKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("PencilKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class PKCanvasView: UIScrollView {
  #if !SIM_OBJC_RUNTIME   // Otherwise it is the scroll view's, which a PKCanvasViewDelegate fits too.
  open weak var delegate: (any PKCanvasViewDelegate)? = nil
  #endif
  private var _tool: (any PKTool)?; open var tool: any PKTool { get { _tool ?? _missing() } set { _tool = newValue } }
  open var isRulerActive: Bool = false
  open var allowsFingerDrawing: Bool = false
  open var drawingPolicy: PKCanvasViewDrawingPolicy = .`default`
  private var _drawingGestureRecognizer: UIGestureRecognizer?; open var drawingGestureRecognizer: UIGestureRecognizer { get { _drawingGestureRecognizer ?? _missing() } set { _drawingGestureRecognizer = newValue } }
  private var _drawing: PKDrawing?; open var drawing: PKDrawing { get { if let it = _drawing { return it }; let it: PKDrawing = PKDrawing(); _drawing = it; return it } set { _drawing = newValue } }
  open var selection: Set<UUID> = []
  open var maximumSupportedContentVersion: PKContentVersion = .version1
  open var isDrawingEnabled: Bool = false
}
public protocol PKCanvasViewDelegate: UIScrollViewDelegate {
  func canvasViewDrawingDidChange(_ a: PKCanvasView)
  func canvasViewDidFinishRendering(_ a: PKCanvasView)
  func canvasViewSelectionDidChange(_ a: PKCanvasView)
  func canvasViewDidBeginUsingTool(_ a: PKCanvasView)
  func canvasViewDidEndUsingTool(_ a: PKCanvasView)
}
extension PKCanvasViewDelegate {
  public func canvasViewDrawingDidChange(_ a: PKCanvasView) {  }
  public func canvasViewDidFinishRendering(_ a: PKCanvasView) {  }
  public func canvasViewSelectionDidChange(_ a: PKCanvasView) {  }
  public func canvasViewDidBeginUsingTool(_ a: PKCanvasView) {  }
  public func canvasViewDidEndUsingTool(_ a: PKCanvasView) {  }
}
public enum PKCanvasViewDrawingPolicy: UInt, Sendable {
  case `default`
  case anyInput
  case pencilOnly
}
public struct PKDrawing: @unchecked Sendable {
  public var bounds: CGRect = .zero
  public var strokes: [PKStroke] = []
  public var requiredContentVersion: PKContentVersion = .version1
  public init<S>(strokes: S) {  }
  public init(data: Data) throws {  }
  public init() {  }
  public func image(from: CGRect, scale: CGFloat) -> UIImage { UIImage() }
  public func dataRepresentation() -> Data { Data() }
  public func transform(using: CGAffineTransform) {  }
  public func transformed(using: CGAffineTransform) -> PKDrawing { PKDrawing() }
  public func append(_ a: PKDrawing) {  }
  public func appending(_ a: PKDrawing) -> PKDrawing { PKDrawing() }
  public func erasePath(_ a: PKStrokePath, mask: UIBezierPath? = nil, transform: CGAffineTransform) {  }
  public func erasingPath(_ a: PKStrokePath, mask: UIBezierPath? = nil, transform: CGAffineTransform) -> PKDrawing { PKDrawing() }
  public func draw(in a: CGContext, frame: CGRect, from: CGRect, darkUserInterfaceStyle: Bool) async {  }
}
open class PKDrawingReference: NSObject, @unchecked Sendable {
  open var bounds: CGRect = .zero
  open var strokes: [PKStroke] = []
  open var requiredContentVersion: PKContentVersion = .version1
  public convenience init(data: Data) throws { self.init() }
  public convenience init(strokes: [PKStroke]) { self.init(); self.strokes = strokes }
  open func image(from: CGRect, scale: CGFloat) -> UIImage { UIImage() }
  open func dataRepresentation() -> Data { Data() }
  open func applying(_ a: CGAffineTransform) -> PKDrawing { PKDrawing() }
  open func appendingStrokes(_ a: [PKStroke]) -> PKDrawing { PKDrawing() }
  open func appending(_ a: PKDrawing) -> PKDrawing { PKDrawing() }
  open func erasingStrokePath(_ a: PKStrokePath, mask: UIBezierPath? = nil, transform: CGAffineTransform) -> PKDrawing { PKDrawing() }
}
public struct PKStroke: Identifiable, @unchecked Sendable {
  private var _ink: PKInk?; public var ink: PKInk { get { _ink ?? PKInk() } set { _ink = newValue } }
  public var mask: UIBezierPath? = nil
  public var maskedPathRanges: [ClosedRange<CGFloat>] = []
  private var _path: PKStrokePath?; public var path: PKStrokePath { get { _path ?? PKStrokePath() } set { _path = newValue } }
  public var renderBounds: CGRect = .zero
  public var transform: CGAffineTransform = .identity
  public var randomSeed: UInt32 = 0
  public var id: UUID = UUID()
  public var renderGroupID: UUID? = nil
  public var renderState: PKStroke.RenderState? = nil
  public var requiredContentVersion: PKContentVersion = .version1
  public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform, mask: UIBezierPath? = nil) { self.ink = ink; self.path = path; self.transform = transform; self.mask = mask }
  public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform, mask: UIBezierPath? = nil, randomSeed: UInt32) { self.ink = ink; self.path = path; self.transform = transform; self.mask = mask; self.randomSeed = randomSeed }
  public init(ink: PKInk, path: PKStrokePath, transform: CGAffineTransform, mask: UIBezierPath? = nil, randomSeed: UInt32, id: UUID, renderGroupID: UUID? = nil, renderState: PKStroke.RenderState? = nil) { self.ink = ink; self.path = path; self.transform = transform; self.mask = mask; self.randomSeed = randomSeed; self.id = id; self.renderGroupID = renderGroupID; self.renderState = renderState }
  init() {}
  public func substroke(range: ClosedRange<CGFloat>) -> PKStroke { PKStroke() }
}
extension PKStroke { public struct RenderState: @unchecked Sendable {
  public var grainOffset: CGPoint? = nil
  public init(grainOffset: CGPoint? = nil) { self.grainOffset = grainOffset }
  public init(_ a: PKStrokeRenderStateReference) {  }
  init() {}
} }
open class PKStrokeRenderStateReference: NSObject, @unchecked Sendable {
  open var grainOffset: CGPoint = .zero
  public convenience init(_ a: PKStroke.RenderState) { self.init() }
}
open class PKStrokeReference: NSObject, @unchecked Sendable {
  private var _ink: PKInk?; open var ink: PKInk { get { if let it = _ink { return it }; let it: PKInk = PKInk(); _ink = it; return it } set { _ink = newValue } }
  open var mask: UIBezierPath? = nil
  private var _path: PKStrokePath?; open var path: PKStrokePath { get { if let it = _path { return it }; let it: PKStrokePath = PKStrokePath(); _path = it; return it } set { _path = newValue } }
  open var renderBounds: CGRect = .zero
  open var transform: CGAffineTransform = .identity
  open var randomSeed: UInt32 = 0
  open var requiredContentVersion: PKContentVersion = .version1
  open var renderGroupID: UUID? = nil
  open var renderState: PKStrokeRenderStateReference? = nil
  open var strokeID: UUID = UUID()
  public convenience init(ink: PKInk, strokePath: PKStrokePath, transform: CGAffineTransform, mask: UIBezierPath? = nil) { self.init(); self.ink = ink; self.transform = transform; self.mask = mask }
  public convenience init(ink: PKInk, strokePath: PKStrokePath, transform: CGAffineTransform, mask: UIBezierPath? = nil, randomSeed: UInt32) { self.init(); self.ink = ink; self.transform = transform; self.mask = mask; self.randomSeed = randomSeed }
  public convenience init(ink: PKInk, strokePath: PKStrokePath, transform: CGAffineTransform, mask: UIBezierPath? = nil, randomSeed: UInt32, strokeID: UUID, renderGroupID: UUID? = nil, renderState: PKStrokeRenderStateReference? = nil) { self.init(); self.ink = ink; self.transform = transform; self.mask = mask; self.randomSeed = randomSeed; self.strokeID = strokeID; self.renderGroupID = renderGroupID; self.renderState = renderState }
}
public struct PKStrokePath: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  private var _bezierRepresentation: CGPath?; public var bezierRepresentation: CGPath { get { _bezierRepresentation ?? CGMutablePath() } set { _bezierRepresentation = newValue } }
  public var creationDate: Date = Date(timeIntervalSince1970: 0)
  public init() {  }
  public init<T>(controlPoints: T, creationDate: Date) { self.creationDate = creationDate }
  public init<T>(controlPoints: T, creationDate: Date, id: UUID) { self.creationDate = creationDate; self.id = id }
  public init(bezierPath: CGPath, creationDate: Date, pointProvider: @escaping (PKStrokePath.ConvertedBezierPoint) -> PKStrokePoint) { self.creationDate = creationDate }
  public func interpolatedPoints(in a: ClosedRange<CGFloat>? = nil, by: PKStrokePath.InterpolatedSlice.Stride) -> PKStrokePath.InterpolatedSlice { PKStrokePath.InterpolatedSlice() }
  public func interpolatedLocation(at: CGFloat) -> CGPoint { .zero }
  public func interpolatedPoint(at: CGFloat) -> PKStrokePoint { PKStrokePoint() }
  public func parametricValue(_ a: CGFloat, offsetBy: PKStrokePath.InterpolatedSlice.Stride) -> CGFloat { 0 }
}
extension PKStrokePath { public struct ConvertedBezierPoint: @unchecked Sendable {
  public var index: Int = 0
  public var pointCount: Int = 0
  public var location: CGPoint = .zero
  public var bezierSegmentIndex: Int = 0
  init() {}
} }
open class PKConvertedBezierPointReference: NSObject, @unchecked Sendable {
  open var index: Int = 0
  open var pointCount: Int = 0
  open var location: CGPoint = .zero
  open var bezierSegmentIndex: Int = 0
}
extension PKStrokePath { public struct InterpolatedSlice: @unchecked Sendable {
  init() {}
} }
extension PKStrokePath.InterpolatedSlice { public enum Stride: Sendable {
  case distance(CGFloat)
  case parametricStep(CGFloat)
  case time(TimeInterval)
} }
open class PKStrokePathReference: NSObject, @unchecked Sendable {
  open var count: Int = 0
  open var creationDate: Date = Date(timeIntervalSince1970: 0)
  private var _bezierRepresentation: CGPath?; open var bezierRepresentation: CGPath { get { if let it = _bezierRepresentation { return it }; let it: CGPath = CGMutablePath(); _bezierRepresentation = it; return it } set { _bezierRepresentation = newValue } }
  open var strokePathID: UUID = UUID()
  public convenience init(controlPoints: [PKStrokePoint], creationDate: Date) { self.init(); self.creationDate = creationDate }
  public convenience init(bezierPath: CGPath, creationDate: Date, pointProvider: @escaping (PKConvertedBezierPointReference) -> PKStrokePoint) { self.init(); self.creationDate = creationDate }
  public convenience init(controlPoints: [PKStrokePoint], creationDate: Date, strokePathID: UUID) { self.init(); self.creationDate = creationDate; self.strokePathID = strokePathID }
  open func interpolatedLocation(at: CGFloat) -> CGPoint { .zero }
  open func interpolatedPoint(at: CGFloat) -> PKStrokePoint { PKStrokePoint() }
  open func parametricValue(_ a: CGFloat, offsetByDistance: CGFloat) -> CGFloat { 0 }
  open func parametricValue(_ a: CGFloat, offsetByTime: TimeInterval) -> CGFloat { 0 }
  open func point(at: Int) -> PKStrokePoint { PKStrokePoint() }
}
public struct PKStrokePoint: @unchecked Sendable {
  public var location: CGPoint = .zero
  public var timeOffset: TimeInterval = 0
  public var altitude: CGFloat = 0
  public var azimuth: CGFloat = 0
  public var force: CGFloat = 0
  public var size: CGSize = .zero
  public var opacity: CGFloat = 0
  public var secondaryScale: CGFloat = 0
  public var threshold: CGFloat = 0
  public var lateralJitter: CGFloat = 0
  public init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat) { self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude }
  public init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat) { self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale }
  public init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat, threshold: CGFloat) { self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale; self.threshold = threshold }
  public init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat, threshold: CGFloat, lateralJitter: CGFloat) { self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale; self.threshold = threshold; self.lateralJitter = lateralJitter }
  init() {}
}
open class PKStrokePointReference: NSObject, @unchecked Sendable {
  open var location: CGPoint = .zero
  open var timeOffset: TimeInterval = 0
  open var altitude: CGFloat = 0
  open var azimuth: CGFloat = 0
  open var force: CGFloat = 0
  open var size: CGSize = .zero
  open var opacity: CGFloat = 0
  open var secondaryScale: CGFloat = 0
  open var lateralJitter: CGFloat = 0
  open var threshold: CGFloat = 0
  public convenience init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat) { self.init(); self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude }
  public convenience init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat) { self.init(); self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale }
  public convenience init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat, threshold: CGFloat) { self.init(); self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale; self.threshold = threshold }
  public convenience init(location: CGPoint, timeOffset: TimeInterval, size: CGSize, opacity: CGFloat, force: CGFloat, azimuth: CGFloat, altitude: CGFloat, secondaryScale: CGFloat, threshold: CGFloat, lateralJitter: CGFloat) { self.init(); self.location = location; self.timeOffset = timeOffset; self.size = size; self.opacity = opacity; self.force = force; self.azimuth = azimuth; self.altitude = altitude; self.secondaryScale = secondaryScale; self.threshold = threshold; self.lateralJitter = lateralJitter }
}
public struct PKInk: @unchecked Sendable {
  public var color: UIColor = .clear
  public var requiredContentVersion: PKContentVersion = .version1
  init() {}
}
open class PKInkReference: NSObject, @unchecked Sendable {
  open var color: UIColor = .clear
  open var requiredContentVersion: PKContentVersion = .version1
}
open class PKStrokeRecognizer: NSObject, @unchecked Sendable {
  private var _drawing: PKDrawing?; open var drawing: PKDrawing { get { if let it = _drawing { return it }; let it: PKDrawing = PKDrawing(); _drawing = it; return it } set { _drawing = newValue } }
  open var indexableContent: String? = nil
  public static var supportedLanguages: Set<Locale.Language> { [] }
  open var languages: [Locale.Language] = []
  public static var recognitionVersion: Int { 0 }
  public convenience init(preferredLanguages: [Locale.Language]? = nil) { self.init() }
  open func updateDrawing(_ a: PKDrawing) async {  }
  open func recognizedText(strokeIDs: Set<UUID>? = nil) async -> String? { nil }
  open func search(_ a: String, fullWordsOnly: Bool, caseMatchingOnly: Bool) async -> [PKStrokeRecognizer.SearchResult] { [] }
}
extension PKStrokeRecognizer { public struct SearchResult: @unchecked Sendable {
  public var strokes: Set<UUID> = []
  public var bounds: CGRect = .zero
  init() {}
} }
open class PKToolPicker: NSObject, @unchecked Sendable {
  open var toolItems: [PKToolPickerItem] = []
  open var isVisible: Bool = false
  private var _selectedToolItem: PKToolPickerItem?; open var selectedToolItem: PKToolPickerItem { get { if let it = _selectedToolItem { return it }; let it: PKToolPickerItem = PKToolPickerItem(); _selectedToolItem = it; return it } set { _selectedToolItem = newValue } }
  open var selectedToolItemIdentifier: String = ""
  open var isRulerActive: Bool = false
  private var _colorUserInterfaceStyle: UIUserInterfaceStyle?; open var colorUserInterfaceStyle: UIUserInterfaceStyle { get { if let it = _colorUserInterfaceStyle { return it }; let it: UIUserInterfaceStyle = .unspecified; _colorUserInterfaceStyle = it; return it } set { _colorUserInterfaceStyle = newValue } }
  private var _overrideUserInterfaceStyle: UIUserInterfaceStyle?; open var overrideUserInterfaceStyle: UIUserInterfaceStyle { get { if let it = _overrideUserInterfaceStyle { return it }; let it: UIUserInterfaceStyle = .unspecified; _overrideUserInterfaceStyle = it; return it } set { _overrideUserInterfaceStyle = newValue } }
  open var showsDrawingPolicyControls: Bool = false
  open var stateAutosaveName: String? = nil
  open var accessoryItem: UIBarButtonItem? = nil
  open var maximumSupportedContentVersion: PKContentVersion = .version1
  private var _selectedTool: (any PKTool)?; open var selectedTool: any PKTool { get { _selectedTool ?? _missing() } set { _selectedTool = newValue } }
  open var colorMaximumLinearExposure: CGFloat = 0
  open var prefersDismissControlVisible: Bool = false
  public static var defaultToolItems: [PKToolPickerItem] { [] }
  public convenience init(toolItems: [PKToolPickerItem]) { self.init(); self.toolItems = toolItems }
  open func addObserver(_ a: any PKToolPickerObserver) {  }
  open func removeObserver(_ a: any PKToolPickerObserver) {  }
  open func setVisible(_ a: Bool, forFirstResponder: UIResponder) {  }
  open func frameObscured(in a: UIView) -> CGRect { .zero }
  public static func shared(for a: UIWindow) -> PKToolPicker? { nil }
}
open class PKToolPickerInkingItem: PKToolPickerItem, @unchecked Sendable {
  private var _inkingTool: PKInkingTool?; open var inkingTool: PKInkingTool { get { if let it = _inkingTool { return it }; let it: PKInkingTool = PKInkingTool(); _inkingTool = it; return it } set { _inkingTool = newValue } }
  open var allowsColorSelection: Bool = false
  public convenience init(type: PKInkingTool.InkType, color: UIColor? = nil, width: CGFloat? = nil, identifier: String? = nil) { self.init() }
  public convenience init(type: PKInkingTool.InkType, color: UIColor? = nil, width: CGFloat? = nil, azimuth: CGFloat? = nil, identifier: String? = nil) { self.init() }
}
open class PKToolPickerEraserItem: PKToolPickerItem, @unchecked Sendable {
  private var _eraserTool: PKEraserTool?; open var eraserTool: PKEraserTool { get { if let it = _eraserTool { return it }; let it: PKEraserTool = PKEraserTool(); _eraserTool = it; return it } set { _eraserTool = newValue } }
  public convenience init(type: PKEraserTool.EraserType) { self.init() }
  public convenience init(type: PKEraserTool.EraserType, width: CGFloat) { self.init() }
}
open class PKToolPickerLassoItem: PKToolPickerItem, @unchecked Sendable {
  private var _lassoTool: PKLassoTool?; open var lassoTool: PKLassoTool { get { if let it = _lassoTool { return it }; let it: PKLassoTool = PKLassoTool(); _lassoTool = it; return it } set { _lassoTool = newValue } }
}
open class PKToolPickerRulerItem: PKToolPickerItem, @unchecked Sendable {
}
open class PKToolPickerScribbleItem: PKToolPickerItem, @unchecked Sendable {
}
open class PKToolPickerCustomItem: PKToolPickerItem, @unchecked Sendable {
  open var color: UIColor = .clear
  open var width: CGFloat = 0
  private var _configuration: PKToolPickerCustomItem.Configuration?; open var configuration: PKToolPickerCustomItem.Configuration { get { if let it = _configuration { return it }; let it: PKToolPickerCustomItem.Configuration = PKToolPickerCustomItem.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open var allowsColorSelection: Bool = false
  public convenience init(configuration: PKToolPickerCustomItem.Configuration) { self.init(); self.configuration = configuration }
  open func reloadImage() {  }
}
extension PKToolPickerCustomItem { public struct Configuration: @unchecked Sendable {
  public var identifier: String = ""
  public var name: String = ""
  public var defaultColor: UIColor = .clear
  public var allowsColorSelection: Bool = false
  public var defaultWidth: CGFloat = 0
  public var widthVariants: [CGFloat : UIImage] = [:]
  public var imageProvider: ((PKToolPickerCustomItem) -> UIImage)? = nil
  public var viewControllerProvider: ((PKToolPickerCustomItem) -> UIViewController)? = nil
  public init(identifier: String, name: String) { self.identifier = identifier; self.name = name }
  init() {}
} }
open class PKToolPickerItem: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var tool: (any PKTool)? = nil
}
public protocol PKToolPickerObserver: NSObjectProtocol {
  func toolPickerSelectedToolItemDidChange(_ a: PKToolPicker)
  func toolPickerIsRulerActiveDidChange(_ a: PKToolPicker)
  func toolPickerVisibilityDidChange(_ a: PKToolPicker)
  func toolPickerFramesObscuredDidChange(_ a: PKToolPicker)
  func toolPickerSelectedToolDidChange(_ a: PKToolPicker)
}
extension PKToolPickerObserver {
  public func toolPickerSelectedToolItemDidChange(_ a: PKToolPicker) {  }
  public func toolPickerIsRulerActiveDidChange(_ a: PKToolPicker) {  }
  public func toolPickerVisibilityDidChange(_ a: PKToolPicker) {  }
  public func toolPickerFramesObscuredDidChange(_ a: PKToolPicker) {  }
  public func toolPickerSelectedToolDidChange(_ a: PKToolPicker) {  }
}
public struct PKInkingTool: @unchecked Sendable {
  public var color: UIColor = .clear
  public var width: CGFloat = 0
  private var _ink: PKInk?; public var ink: PKInk { get { _ink ?? PKInk() } set { _ink = newValue } }
  public var inkType: PKInkingTool.InkType = .marker
  public var requiredContentVersion: PKContentVersion = .version1
  public var azimuth: CGFloat = 0
  public init(_ a: PKInkingTool.InkType, color: UIColor, width: CGFloat? = nil) { self.color = color }
  public init(ink: PKInk, width: CGFloat) { self.ink = ink; self.width = width }
  public init(_ a: PKInkingTool.InkType, color: UIColor, width: CGFloat? = nil, azimuth: CGFloat) { self.color = color; self.azimuth = azimuth }
  init() {}
  public static func convertColor(_ a: UIColor, from: UIUserInterfaceStyle, to: UIUserInterfaceStyle) -> UIColor { .clear }
}
extension PKInkingTool { public enum InkType: Sendable {
  case marker
  case pen
  case pencil
  case monoline
  case fountainPen
  case watercolor
  case crayon
  case reed
  public var defaultWidth: CGFloat { 0 }
  public var validWidthRange: ClosedRange<CGFloat> { _missing() }
  public var requiredContentVersion: PKContentVersion { .version1 }
} }
open class PKInkingToolReference: NSObject, @unchecked Sendable {
  open var color: UIColor = .clear
  open var width: CGFloat = 0
  private var _ink: PKInk?; open var ink: PKInk { get { if let it = _ink { return it }; let it: PKInk = PKInk(); _ink = it; return it } set { _ink = newValue } }
  open var requiredContentVersion: PKContentVersion = .version1
  open var azimuth: CGFloat = 0
  public convenience init(ink: PKInk, width: CGFloat) { self.init(); self.ink = ink; self.width = width }
  public static func convert(_ a: UIColor, from: UIUserInterfaceStyle, to: UIUserInterfaceStyle) -> UIColor { .clear }
  public static func invertColor(_ a: CGColor) -> Unmanaged<CGColor> { .passRetained(CGColor(red: 1, green: 1, blue: 1, alpha: 1)) }
}
public struct PKEraserTool: @unchecked Sendable {
  public var eraserType: PKEraserTool.EraserType = .vector
  public var width: CGFloat = 0
  public init(_ a: PKEraserTool.EraserType) {  }
  public init(_ a: PKEraserTool.EraserType, width: CGFloat) { self.width = width }
  init() {}
}
extension PKEraserTool { public enum EraserType: Sendable {
  case vector
  case bitmap
  case fixedWidthBitmap
  public var defaultWidth: CGFloat { 0 }
  public var validWidthRange: ClosedRange<CGFloat> { _missing() }
} }
open class PKEraserToolReference: NSObject, @unchecked Sendable {
  open var width: CGFloat = 0
}
public struct PKLassoTool: @unchecked Sendable {
  public init() {  }
}
open class PKLassoToolReference: NSObject, @unchecked Sendable {
}
public protocol PKTool {
}
public enum PKContentVersion: Int, Sendable {
  case version1
  case version2
  case version3
  case version4
  case version5
  public static var latest: PKContentVersion { .version1 }
}
nonisolated(unsafe) public let PKAppleDrawingTypeIdentifier: CFString = "PKAppleDrawingTypeIdentifier"
