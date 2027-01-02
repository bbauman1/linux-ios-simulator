// The names of Apple's PaperKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import ImageIO
import PencilKit

func _missing<T>(_ what: String = #function) -> T { fatalError("PaperKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class PaperMarkupViewController: UIViewController {
  open var markup: PaperMarkup? = nil
  open var contentView: UIView? = nil
  private var _supportedFeatureSet: FeatureSet?; open var supportedFeatureSet: FeatureSet { get { if let it = _supportedFeatureSet { return it }; let it: FeatureSet = FeatureSet(); _supportedFeatureSet = it; return it } set { _supportedFeatureSet = newValue } }
  open var isEditable: Bool = false
  private var _drawingTool: (any PKTool)?; open var drawingTool: any PKTool { get { _drawingTool ?? _missing() } set { _drawingTool = newValue } }
  open var isRulerActive: Bool = false
  open var directTouchMode: PaperMarkupViewController.TouchMode = .selection
  open var directTouchAutomaticallyDraws: Bool = false
  open var indirectPointerTouchMode: PaperMarkupViewController.TouchMode = .selection
  private var _selectedMarkup: PaperMarkup?; open var selectedMarkup: PaperMarkup { get { if let it = _selectedMarkup { return it }; let it: PaperMarkup = PaperMarkup(); _selectedMarkup = it; return it } set { _selectedMarkup = newValue } }
  open var adornments: [MarkupAdornment] = []
  private var _scrollConfiguration: PaperMarkupViewController.ScrollConfiguration?; open var scrollConfiguration: PaperMarkupViewController.ScrollConfiguration { get { if let it = _scrollConfiguration { return it }; let it: PaperMarkupViewController.ScrollConfiguration = PaperMarkupViewController.ScrollConfiguration(); _scrollConfiguration = it; return it } set { _scrollConfiguration = newValue } }
  open var contentVisibleFrame: CGRect = .zero
  private var _zoomRange: ClosedRange<CGFloat>?; open var zoomRange: ClosedRange<CGFloat> { get { _zoomRange ?? _missing() } set { _zoomRange = newValue } }
  open weak var delegate: (any PaperMarkupViewController.Delegate)? = nil
  open var acceptsFirstResponder: Bool = false
  open var showsVerticalScrollIndicator: Bool = false
  open var showsHorizontalScrollIndicator: Bool = false
  public convenience init(markup: PaperMarkup? = nil, supportedFeatureSet: FeatureSet) { self.init(); self.markup = markup; self.supportedFeatureSet = supportedFeatureSet }
  open func suggestedFrameForInserting(contentInFrame: CGRect) -> CGRect { .zero }
  open func adornmentFrame(for a: UUID) -> CGRect? { nil }
  open func setContentVisibleFrame(_ a: CGRect, animated: Bool) {  }
  open func viewDidAppear() {  }
  open func viewDidLayout() {  }
}
extension PaperMarkupViewController { public enum TouchMode: Sendable {
  case selection
  case drawing
} }
extension PaperMarkupViewController { open class ScrollConfiguration: NSObject, @unchecked Sendable {
  open var visibleScrollIndicators: PaperMarkupViewController.ScrollConfiguration.Axis = []
  open var bounces: PaperMarkupViewController.ScrollConfiguration.Axis = []
  open var alwaysBounces: PaperMarkupViewController.ScrollConfiguration.Axis = []
  open var bouncesZoom: Bool = false
  private var _contentInset: NSEdgeInsets?; open var contentInset: NSEdgeInsets { get { _contentInset ?? _missing() } set { _contentInset = newValue } }
  open var adjustedContentInset: UIEdgeInsets = .zero
  private var _contentInsetAdjustmentBehavior: UIScrollView.ContentInsetAdjustmentBehavior?; open var contentInsetAdjustmentBehavior: UIScrollView.ContentInsetAdjustmentBehavior { get { _contentInsetAdjustmentBehavior ?? _missing() } set { _contentInsetAdjustmentBehavior = newValue } }
  open var isScrollEnabled: Bool = false
  open var isDirectionalLockEnabled: Bool = false
  open var scrollsToTop: Bool = false
  private var _verticalScrollIndicatorInsets: NSEdgeInsets?; open var verticalScrollIndicatorInsets: NSEdgeInsets { get { _verticalScrollIndicatorInsets ?? _missing() } set { _verticalScrollIndicatorInsets = newValue } }
  open var horizontalScrollIndicatorInsets: UIEdgeInsets = .zero
  open var zoomScale: CGFloat = 0
} }
extension PaperMarkupViewController.ScrollConfiguration { public struct Axis: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let horizontal = Axis(rawValue: 1 << 0)
  public static let vertical = Axis(rawValue: 1 << 1)
  public static let both = Axis(rawValue: 1 << 2)
} }
extension PaperMarkupViewController { public protocol Delegate: NSObjectProtocol {
  func paperMarkupViewControllerDidChangeMarkup(_ a: PaperMarkupViewController)
  func paperMarkupViewControllerDidChangeSelection(_ a: PaperMarkupViewController)
  func paperMarkupViewControllerDidBeginDrawing(_ a: PaperMarkupViewController)
  func paperMarkupViewControllerDidChangeContentVisibleFrame(_ a: PaperMarkupViewController)
  func paperMarkupViewController(_ a: PaperMarkupViewController, didTapAdornmentWithID: UUID)
  func paperMarkupViewController(_ a: PaperMarkupViewController, willUpdateAdornmentWithID: UUID, toProposedAnchor: MarkupAdornment.Anchor) -> MarkupAdornment.Anchor?
  func paperMarkupViewController(_ a: PaperMarkupViewController, didUpdateAdornmentWithID: UUID, toAnchor: MarkupAdornment.Anchor)
} }
extension PaperMarkupViewController.Delegate {
  public func paperMarkupViewControllerDidChangeMarkup(_ a: PaperMarkupViewController) {  }
  public func paperMarkupViewControllerDidChangeSelection(_ a: PaperMarkupViewController) {  }
  public func paperMarkupViewControllerDidBeginDrawing(_ a: PaperMarkupViewController) {  }
  public func paperMarkupViewControllerDidChangeContentVisibleFrame(_ a: PaperMarkupViewController) {  }
  public func paperMarkupViewController(_ a: PaperMarkupViewController, didTapAdornmentWithID: UUID) {  }
  public func paperMarkupViewController(_ a: PaperMarkupViewController, willUpdateAdornmentWithID: UUID, toProposedAnchor: MarkupAdornment.Anchor) -> MarkupAdornment.Anchor? { nil }
  public func paperMarkupViewController(_ a: PaperMarkupViewController, didUpdateAdornmentWithID: UUID, toAnchor: MarkupAdornment.Anchor) {  }
}
@preconcurrency @MainActor open class MarkupEditViewController: UIViewController {
  private var _supportedFeatureSet: FeatureSet?; open var supportedFeatureSet: FeatureSet { get { if let it = _supportedFeatureSet { return it }; let it: FeatureSet = FeatureSet(); _supportedFeatureSet = it; return it } set { _supportedFeatureSet = newValue } }
  open weak var delegate: (any MarkupEditViewController.Delegate)? = nil
  public convenience init(supportedFeatureSet: FeatureSet, additionalActions: [UIMenuElement]) { self.init(); self.supportedFeatureSet = supportedFeatureSet }
}
extension MarkupEditViewController { public protocol Delegate: NSObjectProtocol {
  func markupEditViewController(_ a: MarkupEditViewController, insertNewShape: ShapeConfiguration.Shape)
  func markupEditViewControllerInsertNewTextbox(_ a: MarkupEditViewController)
  func markupEditViewController(_ a: MarkupEditViewController, insertNewLineWithStartMarker: Bool, endMarker: Bool)
  func markupEditViewController(_ a: MarkupEditViewController, insertNewContents: PaperMarkup)
} }
extension MarkupEditViewController.Delegate {
  public func markupEditViewController(_ a: MarkupEditViewController, insertNewShape: ShapeConfiguration.Shape) {  }
  public func markupEditViewControllerInsertNewTextbox(_ a: MarkupEditViewController) {  }
  public func markupEditViewController(_ a: MarkupEditViewController, insertNewLineWithStartMarker: Bool, endMarker: Bool) {  }
  public func markupEditViewController(_ a: MarkupEditViewController, insertNewContents: PaperMarkup) {  }
}
@preconcurrency @MainActor open class MarkupToolbarViewController: UIViewController {
  private var _supportedFeatureSet: FeatureSet?; open var supportedFeatureSet: FeatureSet { get { if let it = _supportedFeatureSet { return it }; let it: FeatureSet = FeatureSet(); _supportedFeatureSet = it; return it } set { _supportedFeatureSet = newValue } }
  open weak var delegate: (any MarkupToolbarViewController.Delegate)? = nil
  open var indirectPointerTouchModes: [PaperMarkupViewController.TouchMode] = []
  open var selectedIndirectPointerTouchMode: PaperMarkupViewController.TouchMode = .selection
  private var _selectedDrawingTool: (any PKTool)?; open var selectedDrawingTool: any PKTool { get { _selectedDrawingTool ?? _missing() } set { _selectedDrawingTool = newValue } }
  private var _selectedDrawingToolItem: PKToolPickerItem?; open var selectedDrawingToolItem: PKToolPickerItem { get { _selectedDrawingToolItem ?? _missing() } set { _selectedDrawingToolItem = newValue } }
  public convenience init(supportedFeatureSet: FeatureSet) { self.init(); self.supportedFeatureSet = supportedFeatureSet }
}
extension MarkupToolbarViewController { public protocol Delegate: NSObjectProtocol {
  func markupToolbarViewController(_ a: MarkupToolbarViewController, insertNewShape: ShapeConfiguration.Shape)
  func markupToolbarViewControllerInsertNewTextbox(_ a: MarkupToolbarViewController)
  func markupToolbarViewController(_ a: MarkupToolbarViewController, insertNewLineWithStartMarker: Bool, endMarker: Bool)
  func markupToolbarViewController(_ a: MarkupToolbarViewController, insertNewContents: PaperMarkup)
  func markupToolbarViewControllerSelectedIndirectPointerTouchModeChanged(_ a: MarkupToolbarViewController)
  func markupToolbarViewControllerSelectedDrawingToolChanged(_ a: MarkupToolbarViewController)
} }
extension MarkupToolbarViewController.Delegate {
  public func markupToolbarViewController(_ a: MarkupToolbarViewController, insertNewShape: ShapeConfiguration.Shape) {  }
  public func markupToolbarViewControllerInsertNewTextbox(_ a: MarkupToolbarViewController) {  }
  public func markupToolbarViewController(_ a: MarkupToolbarViewController, insertNewLineWithStartMarker: Bool, endMarker: Bool) {  }
  public func markupToolbarViewController(_ a: MarkupToolbarViewController, insertNewContents: PaperMarkup) {  }
  public func markupToolbarViewControllerSelectedIndirectPointerTouchModeChanged(_ a: MarkupToolbarViewController) {  }
  public func markupToolbarViewControllerSelectedDrawingToolChanged(_ a: MarkupToolbarViewController) {  }
}
public struct FeatureSet: @unchecked Sendable {
  private var _which = ""
  public static var version1: FeatureSet { var it = FeatureSet(); it._which = "version1"; return it }
  public static var latest: FeatureSet { var it = FeatureSet(); it._which = "latest"; return it }
  public static var empty: FeatureSet { var it = FeatureSet(); it._which = "empty"; return it }
  public var features: Set<FeatureSet.Feature> = []
  public var shapes: Set<ShapeConfiguration.Shape> = []
  public var inks: Set<PKInkingTool.InkType> = []
  public var contentVersion: FeatureSet.ContentVersion = .version1
  public var lineMarkerPositions: FeatureSet.LineMarkerPositions = []
  public var colorMaximumLinearExposure: CGFloat = 0
  init() {}
  public func contains(_ a: FeatureSet.Feature) -> Bool { false }
  public func isSubset(of: FeatureSet) -> Bool { false }
  public func insert(_ a: FeatureSet.Feature) {  }
  public func remove(_ a: FeatureSet.Feature) {  }
}
extension FeatureSet { public enum Feature: Sendable, CaseIterable {
  case images
  case stickers
  case loupes
  case links
  case shapeFills
  case shapeStrokes
  case shapeOpacity
  case text
  case drawing
} }
extension FeatureSet { public enum ContentVersion: Sendable {
  case version1
  public static var latest: FeatureSet.ContentVersion { .version1 }
  public var pencilKitContentVersion: PKContentVersion { _missing() }
} }
extension FeatureSet { public struct LineMarkerPositions: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let plain = LineMarkerPositions(rawValue: 1 << 0)
  public static let single = LineMarkerPositions(rawValue: 1 << 1)
  public static let double = LineMarkerPositions(rawValue: 1 << 2)
  public static let all = LineMarkerPositions(rawValue: 1 << 3)
} }
public struct ShapeConfiguration: @unchecked Sendable {
  public var type: ShapeConfiguration.Shape = .rectangle
  public var fillColor: CGColor? = nil
  public var strokeColor: CGColor? = nil
  public var lineWidth: CGFloat = 0
  public init(type: ShapeConfiguration.Shape, fillColor: CGColor? = nil, strokeColor: CGColor? = nil, lineWidth: CGFloat) { self.type = type; self.fillColor = fillColor; self.strokeColor = strokeColor; self.lineWidth = lineWidth }
  init() {}
}
extension ShapeConfiguration { public enum Shape: Sendable {
  case rectangle
  case ellipse
  case line
  case chatBubble
  case roundedRectangle
  case regularPolygon
  case star
  case arrowShape
} }
public struct RenderingOptions: @unchecked Sendable {
  public var darkUserInterfaceStyle: Bool = false
  public var rightToLeftLayoutDirection: Bool = false
  public init(darkUserInterfaceStyle: Bool, layoutRightToLeft: Bool) { self.darkUserInterfaceStyle = darkUserInterfaceStyle }
  public init(traitCollection: UITraitCollection) {  }
  init() {}
}
public struct MarkupAutoresizing: @unchecked Sendable {
  private var _which = ""
  public static var flexibleHeight: MarkupAutoresizing { var it = MarkupAutoresizing(); it._which = "flexibleHeight"; return it }
  public static var flexibleWidth: MarkupAutoresizing { var it = MarkupAutoresizing(); it._which = "flexibleWidth"; return it }
  init() {}
}
public struct PaperMarkup: @unchecked Sendable {
  private var _subelements: MarkupOrderedSet?; public var subelements: MarkupOrderedSet { get { _subelements ?? MarkupOrderedSet() } set { _subelements = newValue } }
  public var bounds: CGRect = .zero
  public var contentsRenderFrame: CGRect = .zero
  private var _featureSet: FeatureSet?; public var featureSet: FeatureSet { get { _featureSet ?? FeatureSet() } set { _featureSet = newValue } }
  public var indexableContent: String? = nil
  public var backgroundColor: CGColor? = nil
  public init(bounds: CGRect) { self.bounds = bounds }
  public init(dataRepresentation: Data) throws {  }
  init() {}
  public func dataRepresentation() async throws -> Data { throw _unavailable() }
  public func draw(in a: CGContext, frame: CGRect, options: RenderingOptions) async {  }
  public func append(contentsOf: PaperMarkup) {  }
  public func append(contentsOf: PKDrawing) {  }
  public func transformContent(_ a: CGAffineTransform) {  }
  public func insertNewShape(configuration: ShapeConfiguration, frame: CGRect, rotation: CGFloat) {  }
  public func insertNewImage(_ a: CGImage, frame: CGRect, rotation: CGFloat) {  }
  public func insertNewLine(configuration: ShapeConfiguration, from: CGPoint, to: CGPoint, startMarker: Bool, endMarker: Bool) {  }
  public func insertNewTextbox(attributedText: AttributedString, frame: CGRect, rotation: CGFloat) {  }
  public func insertNewTextbox(attributedText: NSAttributedString, frame: CGRect, rotation: CGFloat) {  }
  public func removeContentUnsupported(by: FeatureSet) {  }
}
public struct MarkupOrderedSet: @unchecked Sendable {
  private var _ids: MarkupOrderedSet.ElementIDs?; public var ids: MarkupOrderedSet.ElementIDs { get { _ids ?? MarkupOrderedSet.ElementIDs() } set { _ids = newValue } }
  public var strokes: [PKStroke] = []
  public var count: Int = 0
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  public init() {  }
  public func append(contentsOf: some Sequence<any Markup>) {  }
  public func removeStroke(for a: UUID) -> PKStroke? { nil }
  public func makeIterator() -> MarkupOrderedSet.Iterator { MarkupOrderedSet.Iterator() }
}
extension MarkupOrderedSet { public enum ElementID: Sendable {
  case stroke(UUID)
} }
extension MarkupOrderedSet { public struct ElementIDs: @unchecked Sendable {
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  init() {}
} }
extension MarkupOrderedSet { public struct Iterator: AsyncIteratorProtocol, @unchecked Sendable {
  init() {}
  public mutating func next() -> (any Markup)? { nil }
} }
public struct MarkupID: @unchecked Sendable {
  public init() {  }
}
public protocol Markup {
  var frame: CGRect { get }
  var rotation: CGFloat { get }
  var renderFrame: CGRect { get }
  func applyTransform(_ a: CGAffineTransform)
  var allowedInteractions: MarkupInteractions { get }
  var featureSet: FeatureSet { get }
  func removeContentUnsupported(by: FeatureSet) -> Bool
  var elementID: MarkupOrderedSet.ElementID { get }
}
extension Markup {
  public var frame: CGRect { .zero }
  public var rotation: CGFloat { 0 }
  public var renderFrame: CGRect { .zero }
  public func applyTransform(_ a: CGAffineTransform) {  }
  public func removeContentUnsupported(by: FeatureSet) -> Bool { false }
}
public struct MarkupInteractions: @unchecked Sendable {
  private var _which = ""
  public static var rotate: MarkupInteractions { var it = MarkupInteractions(); it._which = "rotate"; return it }
  public static var resize: MarkupInteractions { var it = MarkupInteractions(); it._which = "resize"; return it }
  public static var move: MarkupInteractions { var it = MarkupInteractions(); it._which = "move"; return it }
  public static var delete: MarkupInteractions { var it = MarkupInteractions(); it._which = "delete"; return it }
  public static var style: MarkupInteractions { var it = MarkupInteractions(); it._which = "style"; return it }
  public static var select: MarkupInteractions { var it = MarkupInteractions(); it._which = "select"; return it }
  public static var all: MarkupInteractions { var it = MarkupInteractions(); it._which = "all"; return it }
  public static var readOnly: MarkupInteractions { var it = MarkupInteractions(); it._which = "readOnly"; return it }
  init() {}
}
public struct ImageMarkup: @unchecked Sendable {
  public var image: CGImage? = nil
  private var _orientation: CGImagePropertyOrientation?; public var orientation: CGImagePropertyOrientation { get { _orientation ?? _missing() } set { _orientation = newValue } }
  public var contentsBounds: CGRect = .zero
  public var opacity: CGFloat = 0
  public var accessibilityDescription: String? = nil
  init() {}
  public func replaceImage(with: URL) throws { throw _unavailable() }
  public func replaceImage(with: CGImage) {  }
}
public struct ShapeMarkup: @unchecked Sendable {
  private var _shape: ShapeMarkup.Shape?; public var shape: ShapeMarkup.Shape { get { _shape ?? _missing() } set { _shape = newValue } }
  private var _shapeScaled: ShapeMarkup.Shape?; public var shapeScaled: ShapeMarkup.Shape { get { _shapeScaled ?? _missing() } set { _shapeScaled = newValue } }
  public var fillColor: CGColor? = nil
  public var strokeColor: CGColor? = nil
  public var lineWidth: CGFloat = 0
  public var opacity: CGFloat = 0
  public var attributedText: AttributedString = AttributedString()
  public var startLineMarker: ShapeMarkup.LineMarker = .none
  public var endLineMarker: ShapeMarkup.LineMarker = .none
  private var _autoresizing: MarkupAutoresizing?; public var autoresizing: MarkupAutoresizing { get { _autoresizing ?? MarkupAutoresizing() } set { _autoresizing = newValue } }
  public init(configuration: ShapeConfiguration, frame: CGRect, rotation: CGFloat) {  }
  init() {}
}
extension ShapeMarkup { public enum Shape: Sendable {
  case arrowShape(ShapeMarkup.Shape.ArrowShape)
  case chatBubble(ShapeMarkup.Shape.ChatBubble)
  case ellipse(ShapeMarkup.Shape.Ellipse)
  case line(ShapeMarkup.Shape.Line)
  case rectangle(ShapeMarkup.Shape.Rectangle)
  case regularPolygon(ShapeMarkup.Shape.RegularPolygon)
  case star(ShapeMarkup.Shape.Star)
  public var configurationType: ShapeConfiguration.Shape { .rectangle }
  public var path: CGPath { _missing() }
  public var supportsLineMarkers: Bool { false }
  public static var ellipse: ShapeMarkup.Shape { _missing() }
  public static var rectangle: ShapeMarkup.Shape { _missing() }
  public static var star: ShapeMarkup.Shape { _missing() }
  public static func arrowShape(cornerPoint: CGPoint) -> ShapeMarkup.Shape { _missing("arrowShape") }
  public static func chatBubble(tailLocation: CGPoint, tailAngle: CGFloat) -> ShapeMarkup.Shape { _missing("chatBubble") }
  public static func line(start: CGPoint, control: CGPoint? = nil, end: CGPoint) -> ShapeMarkup.Shape { _missing("line") }
  public static func regularPolygon(sides: Int) -> ShapeMarkup.Shape { _missing("regularPolygon") }
  public static func roundedRectangle(cornerRadius: CGFloat) -> ShapeMarkup.Shape { _missing("roundedRectangle") }
  public static func star(points: Int, innerRadius: CGFloat) -> ShapeMarkup.Shape { _missing("star") }
} }
extension ShapeMarkup.Shape { public struct ArrowShape: @unchecked Sendable {
  public var cornerPoint: CGPoint = .zero
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public init(cornerPoint: CGPoint) { self.cornerPoint = cornerPoint }
  init() {}
} }
extension ShapeMarkup.Shape { public struct ChatBubble: @unchecked Sendable {
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public var tailAngle: CGFloat = 0
  public var tailLocation: CGPoint = .zero
  public init(tailLocation: CGPoint, tailAngle: CGFloat) { self.tailLocation = tailLocation; self.tailAngle = tailAngle }
  init() {}
} }
extension ShapeMarkup.Shape { public struct Ellipse: @unchecked Sendable {
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public init() {  }
} }
extension ShapeMarkup.Shape { public struct Line: @unchecked Sendable {
  public var control: CGPoint? = nil
  public var end: CGPoint = .zero
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public var start: CGPoint = .zero
  public init(start: CGPoint, control: CGPoint? = nil, end: CGPoint) { self.start = start; self.control = control; self.end = end }
  init() {}
} }
extension ShapeMarkup.Shape { public struct Rectangle: @unchecked Sendable {
  public var cornerRadius: CGFloat? = nil
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public init(cornerRadius: CGFloat? = nil) { self.cornerRadius = cornerRadius }
  init() {}
} }
extension ShapeMarkup.Shape { public struct RegularPolygon: @unchecked Sendable {
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public var sides: Int = 0
  public init(sides: Int) { self.sides = sides }
  init() {}
} }
extension ShapeMarkup.Shape { public struct Star: @unchecked Sendable {
  public var innerRadius: CGFloat = 0
  private var _path: CGPath?; public var path: CGPath { get { _path ?? CGMutablePath() } set { _path = newValue } }
  public var points: Int = 0
  public init(points: Int, innerRadius: CGFloat) { self.points = points; self.innerRadius = innerRadius }
  init() {}
} }
extension ShapeMarkup { public enum LineMarker: Sendable {
  case arrow
  case none
} }
public struct LinkMarkup: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  init() {}
}
public struct LoupeMarkup: @unchecked Sendable {
  public var magnification: CGFloat = 0
  public var strokeColor: CGColor? = nil
  public var lineWidth: CGFloat = 0
  init() {}
}
public struct MarkupAdornment: Identifiable, @unchecked Sendable {
  private var _anchor: MarkupAdornment.Anchor?; public var anchor: MarkupAdornment.Anchor { get { _anchor ?? MarkupAdornment.Anchor() } set { _anchor = newValue } }
  private var _imageConfiguration: MarkupAdornment.ImageConfiguration?; public var imageConfiguration: MarkupAdornment.ImageConfiguration { get { _imageConfiguration ?? MarkupAdornment.ImageConfiguration() } set { _imageConfiguration = newValue } }
  private var _dragRegion: MarkupAdornment.DragRegion?; public var dragRegion: MarkupAdornment.DragRegion { get { _dragRegion ?? MarkupAdornment.DragRegion() } set { _dragRegion = newValue } }
  public var scalesWithZoom: Bool = false
  public var id: UUID = UUID()
  public init(id: UUID, anchor: MarkupAdornment.Anchor, imageConfiguration: MarkupAdornment.ImageConfiguration, dragRegion: MarkupAdornment.DragRegion, scalesWithZoom: Bool) { self.id = id; self.anchor = anchor; self.imageConfiguration = imageConfiguration; self.dragRegion = dragRegion; self.scalesWithZoom = scalesWithZoom }
  init() {}
}
extension MarkupAdornment { public struct Anchor: @unchecked Sendable {
  init() {}
  public static func canvas(location: CGPoint) -> MarkupAdornment.Anchor { MarkupAdornment.Anchor() }
  public func location(in a: PaperMarkup) -> CGPoint? { nil }
} }
extension MarkupAdornment { public struct ImageConfiguration: @unchecked Sendable {
  private var _which = ""
  public static var `default`: MarkupAdornment.ImageConfiguration { var it = ImageConfiguration(); it._which = "default"; return it }
  init() {}
  public static func systemImage(_ a: String, tint: UIColor, size: CGSize? = nil, alignmentAnchor: CGPoint) -> MarkupAdornment.ImageConfiguration { MarkupAdornment.ImageConfiguration() }
  public static func image(_ a: UIImage, alignmentAnchor: CGPoint) -> MarkupAdornment.ImageConfiguration { MarkupAdornment.ImageConfiguration() }
} }
extension MarkupAdornment { public struct DragRegion: @unchecked Sendable {
  private var _which = ""
  public static var fixed: MarkupAdornment.DragRegion { var it = DragRegion(); it._which = "fixed"; return it }
  public static var canvas: MarkupAdornment.DragRegion { var it = DragRegion(); it._which = "canvas"; return it }
  init() {}
} }
public enum MarkupError: Swift.Error, Sendable {
  case incorrectFormat
  case malformedData
  case incompatibleFormatTooNew
}
