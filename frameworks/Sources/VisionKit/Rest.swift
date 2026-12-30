// Names of VisionKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UIKit
import CoreImage

func _missing<T>(_ what: String = #function) -> T { fatalError("VisionKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("VisionKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ImageAnalyzer: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var supportedTextRecognitionLanguages: [String] { [] }
  open func analyze(_ a: UIImage, configuration: ImageAnalyzer.Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  open func analyze(_ a: CGImage, orientation: CGImagePropertyOrientation, configuration: ImageAnalyzer.Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  open func analyze(_ a: CVPixelBuffer, orientation: CGImagePropertyOrientation, configuration: ImageAnalyzer.Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  open func analyze(_ a: CIImage, orientation: CGImagePropertyOrientation, configuration: ImageAnalyzer.Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  open func analyze(_ a: UIImage, orientation: UIImage.Orientation, configuration: ImageAnalyzer.Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  open func analyze(imageAt: URL, orientation: CGImagePropertyOrientation, configuration: ImageAnalyzer.Configuration) async throws -> ImageAnalysis { throw _unavailable() }
}
extension ImageAnalyzer { public struct Configuration: @unchecked Sendable {
  private var _analysisTypes: ImageAnalyzer.AnalysisTypes?; public var analysisTypes: ImageAnalyzer.AnalysisTypes { get { _analysisTypes ?? _missing() } set { _analysisTypes = newValue } }
  public var locales: [String] = []
  public init(_ a: ImageAnalyzer.AnalysisTypes) {  }
  init() {}
} }
extension ImageAnalyzer { public struct AnalysisTypes: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let machineReadableCode = AnalysisTypes(rawValue: 0)
  public static let text = AnalysisTypes(rawValue: 1)
  public static let visualLookUp = AnalysisTypes(rawValue: 2)
} }
open class ImageAnalysis: NSObject, @unchecked Sendable {
  open var transcript: String = ""
  open func hasResults(for a: ImageAnalyzer.AnalysisTypes) -> Bool { _idle(); return false }
}
open class ImageAnalysisInteraction: NSObject, @unchecked Sendable {
  open weak var delegate: (any ImageAnalysisInteractionDelegate)? = nil
  open var analysis: ImageAnalysis? = nil
  open var view: UIView? = nil
  open var preferredInteractionTypes: ImageAnalysisInteraction.InteractionTypes = []
  open var activeInteractionTypes: ImageAnalysisInteraction.InteractionTypes = []
  open var text: String = ""
  open var selectedText: String = ""
  open var selectedAttributedText: AttributedString = AttributedString()
  open var hasActiveTextSelection: Bool = false
  open var selectedRanges: [Range<String.Index>] = []
  open var subjects: Set<ImageAnalysisInteraction.Subject> = []
  open var highlightedSubjects: Set<ImageAnalysisInteraction.Subject> = []
  open var liveTextButtonVisible: Bool = false
  open var isSupplementaryInterfaceHidden: Bool = false
  open var selectableItemsHighlighted: Bool = false
  open var allowLongPressForDataDetectorsInTextMode: Bool = false
  open var supplementaryInterfaceContentInsets: UIEdgeInsets = .zero
  open var supplementaryInterfaceFont: UIFont? = nil
  open var contentsRect: CGRect = .zero
  public convenience init(_ a: any ImageAnalysisInteractionDelegate) { self.init() }
  open func willMove(to: UIView? = nil) { _idle() }
  open func didMove(to: UIView? = nil) { _idle() }
  open func hasText(at: CGPoint) -> Bool { _idle(); return false }
  open func analysisHasText(at: CGPoint) -> Bool { _idle(); return false }
  open func hasDataDetector(at: CGPoint) -> Bool { _idle(); return false }
  open func resetTextSelection() { _idle() }
  open func image(for a: Set<ImageAnalysisInteraction.Subject>) async throws -> UIImage { throw _unavailable() }
  open func subject(at: CGPoint) async -> ImageAnalysisInteraction.Subject? { _idle(); return nil }
  open func hasInteractiveItem(at: CGPoint) -> Bool { _idle(); return false }
  open func hasSupplementaryInterface(at: CGPoint) -> Bool { _idle(); return false }
  open func setSupplementaryInterfaceHidden(_ a: Bool, animated: Bool) { _idle() }
  open func setContentsRectNeedsUpdate() { _idle() }
}
extension ImageAnalysisInteraction { public struct InteractionTypes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let automatic = InteractionTypes(rawValue: 1 << 0)
  public static let textSelection = InteractionTypes(rawValue: 1 << 1)
  public static let dataDetectors = InteractionTypes(rawValue: 1 << 2)
  public static let imageSubject = InteractionTypes(rawValue: 1 << 3)
  public static let visualLookUp = InteractionTypes(rawValue: 1 << 4)
  public static let automaticTextOnly = InteractionTypes(rawValue: 1 << 5)
} }
extension ImageAnalysisInteraction { public struct Subject: Hashable, @unchecked Sendable {
  public var image: UIImage = UIImage()
  public var bounds: CGRect = .zero
  init() {}
} }
extension ImageAnalysisInteraction { public enum SubjectUnavailable: Sendable {
  case imageUnavailable
} }
public protocol ImageAnalysisInteractionDelegate: NSObjectProtocol {
  func contentView(for a: ImageAnalysisInteraction) -> UIView?
  func contentsRect(for a: ImageAnalysisInteraction) -> CGRect
  func presentingViewController(for a: ImageAnalysisInteraction) -> UIViewController?
  func interaction(_ a: ImageAnalysisInteraction, shouldBeginAt: CGPoint, for c: ImageAnalysisInteraction.InteractionTypes) -> Bool
  func interaction(_ a: ImageAnalysisInteraction, liveTextButtonDidChangeToVisible: Bool)
  func interaction(_ a: ImageAnalysisInteraction, highlightSelectedItemsDidChange: Bool)
  func textSelectionDidChange(_ a: ImageAnalysisInteraction)
}
extension ImageAnalysisInteractionDelegate {
  public func contentView(for a: ImageAnalysisInteraction) -> UIView? { nil }
  public func contentsRect(for a: ImageAnalysisInteraction) -> CGRect { .zero }
  public func presentingViewController(for a: ImageAnalysisInteraction) -> UIViewController? { nil }
  public func interaction(_ a: ImageAnalysisInteraction, shouldBeginAt: CGPoint, for c: ImageAnalysisInteraction.InteractionTypes) -> Bool { false }
  public func interaction(_ a: ImageAnalysisInteraction, liveTextButtonDidChangeToVisible: Bool) {  }
  public func interaction(_ a: ImageAnalysisInteraction, highlightSelectedItemsDidChange: Bool) {  }
  public func textSelectionDidChange(_ a: ImageAnalysisInteraction) {  }
}
open class ImageAnalysisOverlayView: UIView {
  open weak var delegate: (any ImageAnalysisOverlayViewDelegate)? = nil
  open var analysis: ImageAnalysis? = nil
  open var preferredInteractionTypes: ImageAnalysisOverlayView.InteractionTypes = []
  open var activeInteractionTypes: ImageAnalysisOverlayView.InteractionTypes = []
  open var text: String = ""
  open var selectedText: String = ""
  open var selectedAttributedText: AttributedString = AttributedString()
  open var hasActiveTextSelection: Bool = false
  open var selectedRanges: [Range<String.Index>] = []
  open var subjects: Set<ImageAnalysisOverlayView.Subject> = []
  open var highlightedSubjects: Set<ImageAnalysisOverlayView.Subject> = []
  open var liveTextButtonVisible: Bool = false
  open var isSupplementaryInterfaceHidden: Bool = false
  open var selectableItemsHighlighted: Bool = false
  private var _supplementaryInterfaceContentInsets: NSEdgeInsets?; open var supplementaryInterfaceContentInsets: NSEdgeInsets { get { _supplementaryInterfaceContentInsets ?? _missing() } set { _supplementaryInterfaceContentInsets = newValue } }
  open var contentsRect: CGRect = .zero
  public convenience init(_ a: any ImageAnalysisOverlayViewDelegate) { self.init() }
  open func viewDidMoveToSuperview() { _idle() }
  open func analysisHasText(at: CGPoint) -> Bool { _idle(); return false }
  open func hasText(at: CGPoint) -> Bool { _idle(); return false }
  open func hasDataDetector(at: CGPoint) -> Bool { _idle(); return false }
  open func resetSelection() { _idle() }
  open func subject(at: CGPoint) async -> ImageAnalysisOverlayView.Subject? { _idle(); return nil }
  open func beginSubjectAnalysisIfNecessary() { _idle() }
  open func hasInteractiveItem(at: CGPoint) -> Bool { _idle(); return false }
  open func hasSupplementaryInterface(at: CGPoint) -> Bool { _idle(); return false }
  open func setSupplementaryInterfaceHidden(_ a: Bool, animated: Bool) { _idle() }
  open func setContentsRectNeedsUpdate() { _idle() }
}
extension ImageAnalysisOverlayView { public struct InteractionTypes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let automatic = InteractionTypes(rawValue: 1 << 0)
  public static let textSelection = InteractionTypes(rawValue: 1 << 1)
  public static let dataDetectors = InteractionTypes(rawValue: 1 << 2)
  public static let imageSubject = InteractionTypes(rawValue: 1 << 3)
  public static let visualLookUp = InteractionTypes(rawValue: 1 << 4)
  public static let automaticTextOnly = InteractionTypes(rawValue: 1 << 5)
} }
extension ImageAnalysisOverlayView { public struct Subject: Hashable, @unchecked Sendable {
  public var bounds: CGRect = .zero
  init() {}
} }
extension ImageAnalysisOverlayView { public struct MenuTag: @unchecked Sendable {
  public static var copyImage: Int { 0 }
  public static var shareImage: Int { 0 }
  public static var copySubject: Int { 0 }
  public static var shareSubject: Int { 0 }
  public static var lookupItem: Int { 0 }
  public static var recommendedAppItems: Int { 0 }
  init() {}
} }
extension ImageAnalysisOverlayView { public enum SubjectUnavailable: Sendable {
  case imageUnavailable
} }
public protocol ImageAnalysisOverlayViewDelegate: NSObjectProtocol {
  func contentsRect(for a: ImageAnalysisOverlayView) -> CGRect
  func overlayView(_ a: ImageAnalysisOverlayView, shouldBeginAt: CGPoint, forAnalysisType: ImageAnalysisOverlayView.InteractionTypes) -> Bool
  func overlayView(_ a: ImageAnalysisOverlayView, liveTextButtonDidChangeToVisible: Bool)
  func overlayView(_ a: ImageAnalysisOverlayView, highlightSelectedItemsDidChange: Bool)
  func textSelectionDidChange(_ a: ImageAnalysisOverlayView)
}
extension ImageAnalysisOverlayViewDelegate {
  public func contentsRect(for a: ImageAnalysisOverlayView) -> CGRect { .zero }
  public func overlayView(_ a: ImageAnalysisOverlayView, shouldBeginAt: CGPoint, forAnalysisType: ImageAnalysisOverlayView.InteractionTypes) -> Bool { false }
  public func overlayView(_ a: ImageAnalysisOverlayView, liveTextButtonDidChangeToVisible: Bool) {  }
  public func overlayView(_ a: ImageAnalysisOverlayView, highlightSelectedItemsDidChange: Bool) {  }
  public func textSelectionDidChange(_ a: ImageAnalysisOverlayView) {  }
}
public struct CameraRegionView: @unchecked Sendable {
  public init(isContrastAndVibrancyEnhancementEnabled: Bool, pixelBufferProcessor: ((Result<CameraRegionView.PixelBufferProcessingContext, any Error>) async -> CVReadOnlyPixelBuffer?)? = nil) {  }
  init() {}
}
extension CameraRegionView { public struct PixelBufferProcessingContext: @unchecked Sendable {
  private var _pixelBuffer: CVReadOnlyPixelBuffer?; public var pixelBuffer: CVReadOnlyPixelBuffer { get { _pixelBuffer ?? _missing() } set { _pixelBuffer = newValue } }
  public var timestamp: TimeInterval = 0
  init() {}
} }
extension DataScannerViewController {
}
extension DataScannerViewController.RecognizedDataType {
}
extension DataScannerViewControllerDelegate {
}
extension VNDocumentCameraViewController {
}
extension VNDocumentCameraViewControllerDelegate {
}
extension VNDocumentCameraScan {
}
