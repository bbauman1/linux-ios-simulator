// Names of PDFKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("PDFKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("PDFKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension PDFView {
  public func takePasswordFrom(_ a: Any) { _idle() }
  public func usePageViewController(_ a: Bool, withViewOptions: [AnyHashable : Any]? = nil) { _idle() }
  public func takeBackgroundColorFrom(_ a: Any) { _idle() }
  public func rowSize(for a: PDFPage) -> CGSize { _idle(); return .zero }
  public func zoomIn(_ a: Any?) { _idle() }
  public func zoomOut(_ a: Any?) { _idle() }
  public func draw(_ a: PDFPage) { _idle() }
  public func drawPagePost(_ a: PDFPage) { _idle() }
  public func layoutDocumentView() { _idle() }
  public func draw(_ a: PDFPage, to: CGContext) { _idle() }
  public func drawPagePost(_ a: PDFPage, to: CGContext) { _idle() }
  public func setCurrentSelection(_ a: PDFSelection?, animate: Bool) { _idle() }
  public func clearSelection() { _idle() }
  public func scrollSelectionToVisible(_ a: Any?) { _idle() }
  public func annotationsChanged(on: PDFPage) { _idle() }
  public func page(for a: CGPoint, nearest: Bool) -> PDFPage? { _idle(); return nil }
  public func convert(_ a: CGPoint, to: PDFPage) -> CGPoint { _idle(); return .zero }
  public func convert(_ a: CGRect, to: PDFPage) -> CGRect { _idle(); return .zero }
  public func convert(_ a: CGPoint, from: PDFPage) -> CGPoint { _idle(); return .zero }
  public func convert(_ a: CGRect, from: PDFPage) -> CGRect { _idle(); return .zero }
  public func areaOfInterest(forMouse: UIEvent) -> PDFAreaOfInterest { _idle(); return [] }
  public func areaOfInterest(for a: CGPoint) -> PDFAreaOfInterest { _idle(); return [] }
  public func setCursorFor(_ a: PDFAreaOfInterest) { _idle() }
  public func perform(_ a: PDFAction) { _idle() }
  public func goBack(_ a: Any?) { _idle() }
  public func goForward(_ a: Any?) { _idle() }
  public func goToFirstPage(_ a: Any?) { _idle() }
  public func goToLastPage(_ a: Any?) { _idle() }
  public func goToNextPage(_ a: Any?) { _idle() }
  public func goToPreviousPage(_ a: Any?) { _idle() }
  public func go(to: PDFPage) { _idle() }
  public func go(to: PDFDestination) { _idle() }
  public func go(to: PDFSelection) { _idle() }
  public func go(to: CGRect, on: PDFPage) { _idle() }
}
extension PDFAreaOfInterest {
  public init(rawValue: Int) { self.rawValue = rawValue }
}
extension PDFViewDelegate {
  public func pdfViewPerformFind(_ a: PDFView) {  }
  public func pdfViewPerformGo(toPage: PDFView) {  }
  public func pdfViewPerformPrint(_ a: PDFView) {  }
  public func pdfViewOpenPDF(_ a: PDFView, forRemoteGoToAction: PDFActionRemoteGoTo) {  }
  public func pdfViewWillChangeScaleFactor(_ a: PDFView, toScale: CGFloat) -> CGFloat { 0 }
  public func pdfViewWillClick(onLink: PDFView, with: URL) {  }
  public func pdfViewPrintJobTitle(_ a: PDFView) -> String { "" }
}
extension PDFDocument {
  public convenience init?(url: URL) { self.init() }
  public convenience init?(data: Data) { self.init() }
  public convenience init?(URL: URL) { self.init() }
  public func outlineItem(for a: PDFSelection) -> PDFOutline? { _idle(); return nil }
  public func unlock(withPassword: String) -> Bool { _idle(); return false }
  public func findString(_ a: String, withOptions: NSString.CompareOptions) -> [PDFSelection] { _idle(); return [] }
  public func beginFindString(_ a: String, withOptions: NSString.CompareOptions) { _idle() }
  public func beginFindStrings(_ a: [String], withOptions: NSString.CompareOptions) { _idle() }
  public func findString(_ a: String, fromSelection: PDFSelection? = nil, withOptions: NSString.CompareOptions) -> PDFSelection? { _idle(); return nil }
  public func cancelFindString() { _idle() }
  public func page(at: Int) -> PDFPage? { _idle(); return nil }
  public func index(for a: PDFPage) -> Int { _idle(); return 0 }
  public func insert(_ a: PDFPage, at: Int) { _idle() }
  public func removePage(at: Int) { _idle() }
  public func exchangePage(at: Int, withPageAt: Int) { _idle() }
  public func write(toFile: String) -> Bool { _idle(); return false }
  public func write(toFile: String, withOptions: [PDFDocumentWriteOption : Any]? = nil) -> Bool { _idle(); return false }
  public func write(to: URL) -> Bool { _idle(); return false }
  public func write(to: URL, withOptions: [PDFDocumentWriteOption : Any]? = nil) -> Bool { _idle(); return false }
  public func dataRepresentation() -> Data? { _idle(); return nil }
  public func dataRepresentation(options: [AnyHashable : Any] = [:]) -> Data? { _idle(); return nil }
}
public enum PDFPrintScalingMode: Int, Sendable {
  case pageScaleDownToFit
  case pageScaleNone
  case pageScaleToFit
}
extension PDFDocumentDelegate {
  public func documentDidUnlock(_ a: Notification) {  }
  public func didMatchString(_ a: PDFSelection) {  }
  public func documentDidBeginDocumentFind(_ a: Notification) {  }
  public func documentDidBeginPageFind(_ a: Notification) {  }
  public func documentDidEndDocumentFind(_ a: Notification) {  }
  public func documentDidEndPageFind(_ a: Notification) {  }
  public func documentDidFindMatch(_ a: Notification) {  }
}
extension PDFDocumentAttribute {
  public init(rawValue: String) { self.rawValue = rawValue }
}
extension PDFDocumentWriteOption {
  public init(rawValue: String) { self.rawValue = rawValue }
}
extension PDFPage {
  public convenience init?(image: UIImage) { self.init() }
  public convenience init?(image: UIImage, options: [PDFPage.ImageInitializationOption : Any] = [:]) { self.init() }
  public func bounds(for a: PDFDisplayBox) -> CGRect { _idle(); return .zero }
  public func setBounds(_ a: CGRect, for b: PDFDisplayBox) { _idle() }
  public func addAnnotation(_ a: PDFAnnotation) { _idle() }
  public func removeAnnotation(_ a: PDFAnnotation) { _idle() }
  public func annotation(at: CGPoint) -> PDFAnnotation? { _idle(); return nil }
  public func draw(with: PDFDisplayBox) { _idle() }
  public func transformContext(for a: PDFDisplayBox) { _idle() }
  public func characterBounds(at: Int) -> CGRect { _idle(); return .zero }
  public func characterIndex(at: CGPoint) -> Int { _idle(); return 0 }
  public func selection(for a: CGRect) -> PDFSelection? { _idle(); return nil }
  public func selectionForWord(at: CGPoint) -> PDFSelection? { _idle(); return nil }
  public func selectionForLine(at: CGPoint) -> PDFSelection? { _idle(); return nil }
  public func selection(from: CGPoint, to: CGPoint) -> PDFSelection? { _idle(); return nil }
  public func selection(for a: NSRange) -> PDFSelection? { _idle(); return nil }
  public func draw(with: PDFDisplayBox, to: CGContext) { _idle() }
  public func thumbnail(of: CGSize, for b: PDFDisplayBox) -> UIImage { _idle(); return UIImage() }
  public func transform(_ a: CGContext, for b: PDFDisplayBox) { _idle() }
  public func transform(for a: PDFDisplayBox) -> CGAffineTransform { _idle(); return .identity }
}
extension PDFPage.ImageInitializationOption {
  public init(rawValue: String) { self.rawValue = rawValue }
}
extension PDFOutline {
  public func child(at: Int) -> PDFOutline? { _idle(); return nil }
  public func insertChild(_ a: PDFOutline, at: Int) { _idle() }
  public func removeFromParent() { _idle() }
}
extension PDFSelection {
  public convenience init(document: PDFDocument) { self.init() }
  public func bounds(for a: PDFPage) -> CGRect { _idle(); return .zero }
  public func selectionsByLine() -> [PDFSelection] { _idle(); return [] }
  public func add(_ a: PDFSelection) { _idle() }
  public func add(_ a: [PDFSelection]) { _idle() }
  public func extend(atEnd: Int) { _idle() }
  public func extend(atStart: Int) { _idle() }
  public func draw(for a: PDFPage, active: Bool) { _idle() }
  public func draw(for a: PDFPage, with: PDFDisplayBox, active: Bool) { _idle() }
  public func extendForLineBoundaries() { _idle() }
  public func numberOfTextRanges(on: PDFPage) -> Int { _idle(); return 0 }
  public func range(at: Int, on: PDFPage) -> NSRange { _idle(); return NSRange() }
}
extension PDFAnnotation {
  public convenience init(bounds: CGRect, forType: PDFAnnotationSubtype, withProperties: [AnyHashable : Any]? = nil) { self.init(); self.bounds = bounds }
  public convenience init(bounds: NSRect) { self.init() }
  public convenience init(dictionary: [AnyHashable : Any], forPage: PDFPage? = nil) { self.init() }
  public convenience init(dictionary: [AnyHashable : Any], for b: PDFPage? = nil) { self.init() }
  public func draw(with: PDFDisplayBox, in b: CGContext) { _idle() }
  public func value(forAnnotationKey: PDFAnnotationKey) -> Any? { _idle(); return nil }
  public func setValue(_ a: Any, forAnnotationKey: PDFAnnotationKey) -> Bool { _idle(); return false }
  public func setBoolean(_ a: Bool, forAnnotationKey: PDFAnnotationKey) -> Bool { _idle(); return false }
  public func setRect(_ a: CGRect, forAnnotationKey: PDFAnnotationKey) -> Bool { _idle(); return false }
  public func removeValue(forAnnotationKey: PDFAnnotationKey) { _idle() }
  public static func lineStyle(fromName: String) -> PDFLineStyle { _idle(); return .none }
  public static func name(for a: PDFLineStyle) -> String { _idle(); return "" }
  public func add(_ a: UIBezierPath) { _idle() }
  public func remove(_ a: UIBezierPath) { _idle() }
  public func removeAllAppearanceStreams() { _idle() }
  public func draw(with: PDFDisplayBox) { _idle() }
}
extension PDFAnnotationSubtype {
  public init(rawValue: String) { self.rawValue = rawValue }
}
extension PDFActionGoTo {
  public convenience init(destination: PDFDestination) { self.init(); self.destination = destination }
}
open class PDFActionNamed: NSObject, @unchecked Sendable {
  open var name: PDFActionNamedName = .none
  public convenience init(name: PDFActionNamedName) { self.init(); self.name = name }
}
open class PDFActionRemoteGoTo: NSObject, @unchecked Sendable {
  open var pageIndex: Int = 0
  open var point: CGPoint = .zero
  open var url: URL = URL(fileURLWithPath: "/")
  public convenience init(pageIndex: Int, at: CGPoint, fileURL: URL) { self.init(); self.pageIndex = pageIndex }
  public convenience init(pageIndex: Int, atPoint: CGPoint, fileURL: URL) { self.init(); self.pageIndex = pageIndex }
}
open class PDFActionResetForm: NSObject, @unchecked Sendable {
  open var fields: [String]? = nil
  open var fieldsIncludedAreCleared: Bool = false
}
extension PDFActionURL {
  public convenience init(url: URL) { self.init(); self.url = url }
  public convenience init(URL: URL) { self.init() }
}
public enum PDFActionNamedName: Int, Sendable {
  case find
  case firstPage
  case goBack
  case goForward
  case goToPage
  case lastPage
  case nextPage
  case none
  case previousPage
  case print
  case zoomIn
  case zoomOut
}
extension PDFDestination {
  public convenience init(page: PDFPage, at: CGPoint) { self.init(); self.page = page }
  public convenience init(page: PDFPage, atPoint: CGPoint) { self.init(); self.page = page }
  public func compare(_ a: PDFDestination) -> ComparisonResult { _missing("compare") }
}
extension PDFAnnotationKey {
  public init(rawValue: String) { self.rawValue = rawValue }
}
public struct PDFAnnotationHighlightingMode: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let invert = PDFAnnotationHighlightingMode(rawValue: "invert")
  public static let none = PDFAnnotationHighlightingMode(rawValue: "none")
  public static let outline = PDFAnnotationHighlightingMode(rawValue: "outline")
  public static let push = PDFAnnotationHighlightingMode(rawValue: "push")
}
public struct PDFAnnotationLineEndingStyle: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let circle = PDFAnnotationLineEndingStyle(rawValue: "circle")
  public static let closedArrow = PDFAnnotationLineEndingStyle(rawValue: "closedArrow")
  public static let diamond = PDFAnnotationLineEndingStyle(rawValue: "diamond")
  public static let none = PDFAnnotationLineEndingStyle(rawValue: "none")
  public static let openArrow = PDFAnnotationLineEndingStyle(rawValue: "openArrow")
  public static let square = PDFAnnotationLineEndingStyle(rawValue: "square")
}
public struct PDFAnnotationWidgetSubtype: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let button = PDFAnnotationWidgetSubtype(rawValue: "button")
  public static let choice = PDFAnnotationWidgetSubtype(rawValue: "choice")
  public static let signature = PDFAnnotationWidgetSubtype(rawValue: "signature")
  public static let text = PDFAnnotationWidgetSubtype(rawValue: "text")
}
extension PDFBorder {
  public func draw(in a: CGRect) { _idle() }
}
public struct PDFBorderKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let dashPattern = PDFBorderKey(rawValue: "dashPattern")
  public static let lineWidth = PDFBorderKey(rawValue: "lineWidth")
  public static let style = PDFBorderKey(rawValue: "style")
}
public enum PDFTextAnnotationIconType: Int, Sendable {
  case comment
  case key
  case note
  case help
  case newParagraph
  case paragraph
  case insert
}
public struct PDFAnnotationTextIconType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let comment = PDFAnnotationTextIconType(rawValue: "comment")
  public static let key = PDFAnnotationTextIconType(rawValue: "key")
  public static let note = PDFAnnotationTextIconType(rawValue: "note")
  public static let help = PDFAnnotationTextIconType(rawValue: "help")
  public static let newParagraph = PDFAnnotationTextIconType(rawValue: "newParagraph")
  public static let paragraph = PDFAnnotationTextIconType(rawValue: "paragraph")
  public static let insert = PDFAnnotationTextIconType(rawValue: "insert")
}
public enum PDFWidgetControlType: Int, Sendable {
  case unknownControl
  case pushButtonControl
  case radioButtonControl
  case checkBoxControl
}
open class PDFAppearanceCharacteristics: NSObject, @unchecked Sendable {
  open var backgroundColor: UIColor? = nil
  open var borderColor: UIColor? = nil
  open var caption: String? = nil
  open var controlType: PDFWidgetControlType = .unknownControl
  open var downCaption: String? = nil
  open var rolloverCaption: String? = nil
  open var rotation: Int = 0
  open var appearanceCharacteristicsKeyValues: [AnyHashable : Any] = [:]
}
public struct PDFAppearanceCharacteristicsKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let backgroundColor = PDFAppearanceCharacteristicsKey(rawValue: "backgroundColor")
  public static let borderColor = PDFAppearanceCharacteristicsKey(rawValue: "borderColor")
  public static let caption = PDFAppearanceCharacteristicsKey(rawValue: "caption")
  public static let downCaption = PDFAppearanceCharacteristicsKey(rawValue: "downCaption")
  public static let rolloverCaption = PDFAppearanceCharacteristicsKey(rawValue: "rolloverCaption")
  public static let rotation = PDFAppearanceCharacteristicsKey(rawValue: "rotation")
}
public enum PDFWidgetCellState: Int, Sendable {
  case onState
  case offState
  case mixedState
}
open class PDFAnnotationButtonWidget: NSObject, @unchecked Sendable {
  open func controlType() -> PDFWidgetControlType { _idle(); return .unknownControl }
  open func setControlType(_ a: PDFWidgetControlType) { _idle() }
  open func state() -> Int { _idle(); return 0 }
  open func setState(_ a: Int) { _idle() }
  open func caption() -> String! { _idle(); return nil }
  open func setCaption(_ a: String!) { _idle() }
  open func allowsToggleToOff() -> Bool { _idle(); return false }
  open func onStateValue() -> String! { _idle(); return nil }
  open func setOnStateValue(_ a: String!) { _idle() }
  open func fieldName() -> String! { _idle(); return nil }
  open func setFieldName(_ a: String!) { _idle() }
  open func setAllowsToggleToOff(_ a: Bool) { _idle() }
}
open class PDFAnnotationChoiceWidget: NSObject, @unchecked Sendable {
  open func stringValue() -> String! { _idle(); return nil }
  open func setStringValue(_ a: String!) { _idle() }
  open func fieldName() -> String! { _idle(); return nil }
  open func setFieldName(_ a: String!) { _idle() }
  open func isListChoice() -> Bool { _idle(); return false }
  open func setIsListChoice(_ a: Bool) { _idle() }
  open func choices() -> [Any]! { _idle(); return nil }
  open func setChoices(_ a: [Any]!) { _idle() }
}
open class PDFAnnotationCircle: NSObject, @unchecked Sendable {
}
open class PDFAnnotationFreeText: NSObject, @unchecked Sendable {
  open func alignment() -> NSTextAlignment { _missing("alignment") }
  open func setAlignment(_ a: NSTextAlignment) { _idle() }
}
open class PDFAnnotationInk: NSObject, @unchecked Sendable {
  open func paths() -> [Any]! { _idle(); return nil }
}
open class PDFAnnotationLine: NSObject, @unchecked Sendable {
  open func startPoint() -> NSPoint { _missing("startPoint") }
  open func setStart(_ a: NSPoint) { _idle() }
  open func endPoint() -> NSPoint { _missing("endPoint") }
  open func setEnd(_ a: NSPoint) { _idle() }
  open func startLineStyle() -> PDFLineStyle { _idle(); return .none }
  open func setStart(_ a: PDFLineStyle) { _idle() }
  open func endLineStyle() -> PDFLineStyle { _idle(); return .none }
  open func setEnd(_ a: PDFLineStyle) { _idle() }
}
open class PDFAnnotationLink: NSObject, @unchecked Sendable {
  open func destination() -> PDFDestination! { _idle(); return nil }
  open func setDestination(_ a: PDFDestination!) { _idle() }
  open func url() -> URL! { _idle(); return nil }
  open func setURL(_ a: URL!) { _idle() }
}
open class PDFAnnotationMarkup: NSObject, @unchecked Sendable {
  open func quadrilateralPoints() -> [Any]! { _idle(); return nil }
  open func setQuadrilateralPoints(_ a: [Any]!) { _idle() }
  open func markupType() -> PDFMarkupType { _idle(); return .highlight }
  open func setMarkupType(_ a: PDFMarkupType) { _idle() }
}
open class PDFAnnotationPopup: NSObject, @unchecked Sendable {
  open func isOpen() -> Bool { _idle(); return false }
  open func setIsOpen(_ a: Bool) { _idle() }
}
open class PDFAnnotationSquare: NSObject, @unchecked Sendable {
}
open class PDFAnnotationStamp: NSObject, @unchecked Sendable {
  open func name() -> String! { _idle(); return nil }
  open func setName(_ a: String!) { _idle() }
}
open class PDFAnnotationText: NSObject, @unchecked Sendable {
  open func iconType() -> PDFTextAnnotationIconType { _idle(); return .comment }
  open func setIconType(_ a: PDFTextAnnotationIconType) { _idle() }
}
open class PDFAnnotationTextWidget: NSObject, @unchecked Sendable {
  open func stringValue() -> String! { _idle(); return nil }
  open func setStringValue(_ a: String!) { _idle() }
  open func maximumLength() -> Int { _idle(); return 0 }
  open func setMaximumLength(_ a: Int) { _idle() }
  open func alignment() -> NSTextAlignment { _missing("alignment") }
  open func setAlignment(_ a: NSTextAlignment) { _idle() }
  open func rotation() -> Int { _idle(); return 0 }
  open func setRotation(_ a: Int32) { _idle() }
  open func fieldName() -> String! { _idle(); return nil }
  open func setFieldName(_ a: String!) { _idle() }
  open func attributedStringValue() -> NSAttributedString! { _idle(); return nil }
  open func isMultiline() -> Bool { _idle(); return false }
  open func setAttributedStringValue(_ a: NSAttributedString!) { _idle() }
  open func setIsMultiline(_ a: Bool) { _idle() }
}
public protocol PDFPageOverlayViewProvider {
  func pdfView(_ a: PDFView, overlayViewFor: PDFPage) -> UIView?
  func pdfView(_ a: PDFView, willDisplayOverlayView: UIView, for c: PDFPage)
  func pdfView(_ a: PDFView, willEndDisplayingOverlayView: UIView, for c: PDFPage)
}
extension PDFPageOverlayViewProvider {
  public func pdfView(_ a: PDFView, overlayViewFor: PDFPage) -> UIView? { nil }
  public func pdfView(_ a: PDFView, willDisplayOverlayView: UIView, for c: PDFPage) {  }
  public func pdfView(_ a: PDFView, willEndDisplayingOverlayView: UIView, for c: PDFPage) {  }
}
public enum PDFAccessPermissions: UInt, Sendable {
  case allowsCommenting
  case allowsContentAccessibility
  case allowsContentCopying
  case allowsDocumentAssembly
  case allowsDocumentChanges
  case allowsFormFieldEntry
  case allowsHighQualityPrinting
  case allowsLowQualityPrinting
}
public enum PDFSelectionGranularity: UInt, Sendable {
  case character
  case line
  case word
}
public let kPDFDestinationUnspecifiedValue: CGFloat = 0
public let PDFDocumentFoundSelectionKey: String = "PDFDocumentFoundSelectionKey"
public let PDFDocumentPageIndexKey: String = "PDFDocumentPageIndexKey"
