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
  public func takeBackgroundColorFrom(_ a: Any) { _idle() }
  public func rowSize(for a: PDFPage) -> CGSize { _idle(); return .zero }
  public func draw(_ a: PDFPage) { _idle() }
  public func drawPagePost(_ a: PDFPage) { _idle() }
  public func draw(_ a: PDFPage, to: CGContext) { _idle() }
  public func drawPagePost(_ a: PDFPage, to: CGContext) { _idle() }
  public func areaOfInterest(forMouse: UIEvent) -> PDFAreaOfInterest { _idle(); return [] }
  public func setCursorFor(_ a: PDFAreaOfInterest) { _idle() }
  public func perform(_ a: PDFAction) { _idle() }
  public func goBack(_ a: Any?) { _idle() }
  public func goForward(_ a: Any?) { _idle() }
}
extension PDFViewDelegate {
  public func pdfViewPerformFind(_ a: PDFView) {  }
  public func pdfViewPerformGo(toPage: PDFView) {  }
  public func pdfViewPerformPrint(_ a: PDFView) {  }
  public func pdfViewOpenPDF(_ a: PDFView, forRemoteGoToAction: PDFActionRemoteGoTo) {  }
  public func pdfViewPrintJobTitle(_ a: PDFView) -> String { "" }
}
extension PDFDocument {
  public convenience init?(URL: URL) { self.init() }
}
public enum PDFPrintScalingMode: Int, Sendable {
  case pageScaleDownToFit
  case pageScaleNone
  case pageScaleToFit
}
extension PDFDocumentDelegate {
  public func documentDidBeginPageFind(_ a: Notification) {  }
  public func documentDidEndPageFind(_ a: Notification) {  }
}
extension PDFPage {
  public func draw(with: PDFDisplayBox) { _idle() }
  public func transformContext(for a: PDFDisplayBox) { _idle() }
}
extension PDFAnnotation {
  public func setBoolean(_ a: Bool, forAnnotationKey: PDFAnnotationKey) -> Bool { _idle(); return false }
  public func setRect(_ a: CGRect, forAnnotationKey: PDFAnnotationKey) -> Bool { _idle(); return false }
  public static func lineStyle(fromName: String) -> PDFLineStyle { _idle(); return .none }
  public static func name(for a: PDFLineStyle) -> String { _idle(); return "" }
  public func removeAllAppearanceStreams() { _idle() }
  public func draw(with: PDFDisplayBox) { _idle() }
}
open class PDFActionNamed: PDFAction, @unchecked Sendable {
  open var name: PDFActionNamedName = .none
  public convenience init(name: PDFActionNamedName) { self.init(); self.name = name }
}
open class PDFActionRemoteGoTo: PDFAction, @unchecked Sendable {
  open var pageIndex: Int = 0
  open var point: CGPoint = .zero
  open var url: URL = URL(fileURLWithPath: "/")
  public convenience init(pageIndex: Int, at: CGPoint, fileURL: URL) { self.init(); self.pageIndex = pageIndex }
  public convenience init(pageIndex: Int, atPoint: CGPoint, fileURL: URL) { self.init(); self.pageIndex = pageIndex }
}
open class PDFActionResetForm: PDFAction, @unchecked Sendable {
  open var fields: [String]? = nil
  open var fieldsIncludedAreCleared: Bool = false
}
public enum PDFActionNamedName: Int, Sendable {
  case find = 8
  case firstPage = 3
  case goBack = 5
  case goForward = 6
  case goToPage = 7
  case lastPage = 4
  case nextPage = 1
  case none = 0
  case previousPage = 2
  case print = 9
  case zoomIn = 10
  case zoomOut = 11
}
public struct PDFAnnotationHighlightingMode: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let invert = PDFAnnotationHighlightingMode(rawValue: "/I")
  public static let none = PDFAnnotationHighlightingMode(rawValue: "/N")
  public static let outline = PDFAnnotationHighlightingMode(rawValue: "/O")
  public static let push = PDFAnnotationHighlightingMode(rawValue: "/P")
}
public struct PDFAnnotationLineEndingStyle: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let circle = PDFAnnotationLineEndingStyle(rawValue: "/Circle")
  public static let closedArrow = PDFAnnotationLineEndingStyle(rawValue: "/ClosedArrow")
  public static let diamond = PDFAnnotationLineEndingStyle(rawValue: "/Diamond")
  public static let none = PDFAnnotationLineEndingStyle(rawValue: "/None")
  public static let openArrow = PDFAnnotationLineEndingStyle(rawValue: "/OpenArrow")
  public static let square = PDFAnnotationLineEndingStyle(rawValue: "/Square")
}
public struct PDFAnnotationWidgetSubtype: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let button = PDFAnnotationWidgetSubtype(rawValue: "/Btn")
  public static let choice = PDFAnnotationWidgetSubtype(rawValue: "/Ch")
  public static let signature = PDFAnnotationWidgetSubtype(rawValue: "/Sig")
  public static let text = PDFAnnotationWidgetSubtype(rawValue: "/Tx")
}
extension PDFBorder {
  public func draw(in a: CGRect) { _idle() }
}
public struct PDFBorderKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let dashPattern = PDFBorderKey(rawValue: "D")
  public static let lineWidth = PDFBorderKey(rawValue: "W")
  public static let style = PDFBorderKey(rawValue: "S")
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
  public static let comment = PDFAnnotationTextIconType(rawValue: "/Comment")
  public static let key = PDFAnnotationTextIconType(rawValue: "/Key")
  public static let note = PDFAnnotationTextIconType(rawValue: "/Note")
  public static let help = PDFAnnotationTextIconType(rawValue: "/Help")
  public static let newParagraph = PDFAnnotationTextIconType(rawValue: "/NewParagraph")
  public static let paragraph = PDFAnnotationTextIconType(rawValue: "/Paragraph")
  public static let insert = PDFAnnotationTextIconType(rawValue: "/Insert")
}
public enum PDFWidgetControlType: Int, Sendable {
  case unknownControl = -1
  case pushButtonControl = 0
  case radioButtonControl = 1
  case checkBoxControl = 2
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
  public static let backgroundColor = PDFAppearanceCharacteristicsKey(rawValue: "BG")
  public static let borderColor = PDFAppearanceCharacteristicsKey(rawValue: "BC")
  public static let caption = PDFAppearanceCharacteristicsKey(rawValue: "CA")
  public static let downCaption = PDFAppearanceCharacteristicsKey(rawValue: "AC")
  public static let rolloverCaption = PDFAppearanceCharacteristicsKey(rawValue: "RC")
  public static let rotation = PDFAppearanceCharacteristicsKey(rawValue: "R")
}
public enum PDFWidgetCellState: Int, Sendable {
  case onState = 1
  case offState = 0
  case mixedState = -1
}
open class PDFAnnotationButtonWidget: PDFAnnotation, @unchecked Sendable {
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
open class PDFAnnotationChoiceWidget: PDFAnnotation, @unchecked Sendable {
  open func stringValue() -> String! { _idle(); return nil }
  open func setStringValue(_ a: String!) { _idle() }
  open func fieldName() -> String! { _idle(); return nil }
  open func setFieldName(_ a: String!) { _idle() }
  open func isListChoice() -> Bool { _idle(); return false }
  open func setIsListChoice(_ a: Bool) { _idle() }
  open func choices() -> [Any]! { _idle(); return nil }
  open func setChoices(_ a: [Any]!) { _idle() }
}
open class PDFAnnotationCircle: PDFAnnotation, @unchecked Sendable {
}
open class PDFAnnotationFreeText: PDFAnnotation, @unchecked Sendable {
  open func alignment() -> NSTextAlignment { _missing("alignment") }
  open func setAlignment(_ a: NSTextAlignment) { _idle() }
}
open class PDFAnnotationInk: PDFAnnotation, @unchecked Sendable {
  open func paths() -> [Any]! { _idle(); return nil }
}
open class PDFAnnotationLine: PDFAnnotation, @unchecked Sendable {
  open func startPoint() -> NSPoint { _missing("startPoint") }
  open func setStart(_ a: NSPoint) { _idle() }
  open func endPoint() -> NSPoint { _missing("endPoint") }
  open func setEnd(_ a: NSPoint) { _idle() }
  open func startLineStyle() -> PDFLineStyle { _idle(); return .none }
  open func setStart(_ a: PDFLineStyle) { _idle() }
  open func endLineStyle() -> PDFLineStyle { _idle(); return .none }
  open func setEnd(_ a: PDFLineStyle) { _idle() }
}
open class PDFAnnotationLink: PDFAnnotation, @unchecked Sendable {
  open func destination() -> PDFDestination! { _idle(); return nil }
  open func setDestination(_ a: PDFDestination!) { _idle() }
  open func url() -> URL! { _idle(); return nil }
  open func setURL(_ a: URL!) { _idle() }
}
open class PDFAnnotationMarkup: PDFAnnotation, @unchecked Sendable {
  open func quadrilateralPoints() -> [Any]! { _idle(); return nil }
  open func setQuadrilateralPoints(_ a: [Any]!) { _idle() }
  open func markupType() -> PDFMarkupType { _idle(); return .highlight }
  open func setMarkupType(_ a: PDFMarkupType) { _idle() }
}
open class PDFAnnotationPopup: PDFAnnotation, @unchecked Sendable {
  open func isOpen() -> Bool { _idle(); return false }
  open func setIsOpen(_ a: Bool) { _idle() }
}
open class PDFAnnotationSquare: PDFAnnotation, @unchecked Sendable {
}
open class PDFAnnotationStamp: PDFAnnotation, @unchecked Sendable {
  open func name() -> String! { _idle(); return nil }
  open func setName(_ a: String!) { _idle() }
}
open class PDFAnnotationText: PDFAnnotation, @unchecked Sendable {
  open func iconType() -> PDFTextAnnotationIconType { _idle(); return .comment }
  open func setIconType(_ a: PDFTextAnnotationIconType) { _idle() }
}
open class PDFAnnotationTextWidget: PDFAnnotation, @unchecked Sendable {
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
public protocol PDFPageOverlayViewProvider: NSObjectProtocol {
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
  case allowsCommenting = 64
  case allowsContentAccessibility = 32
  case allowsContentCopying = 16
  case allowsDocumentAssembly = 8
  case allowsDocumentChanges = 4
  case allowsFormFieldEntry = 128
  case allowsHighQualityPrinting = 2
  case allowsLowQualityPrinting = 1
}
public enum PDFSelectionGranularity: UInt, Sendable {
  case character = 0
  case line = 2
  case word = 1
}
