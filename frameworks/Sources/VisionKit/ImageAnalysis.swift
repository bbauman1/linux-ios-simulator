import Foundation
import UIKit
import CoreImage
import Vision

// Live Text and Visual Look Up need Apple's own models. As on Apple's simulator, ImageAnalyzer.isSupported is false, and an analysis throws.

public final class ImageAnalyzer: @unchecked Sendable {
  public struct AnalysisTypes: OptionSet, Hashable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let text = AnalysisTypes(rawValue: 1), machineReadableCode = AnalysisTypes(rawValue: 2), visualLookUp = AnalysisTypes(rawValue: 4)
  }
  public struct Configuration: Sendable {
    public let analysisTypes: AnalysisTypes
    public var locales: [String] = []
    public init(_ types: AnalysisTypes) { analysisTypes = types }
  }
  public init() {}
  public static var isSupported: Bool { false }
  public static var supportedTextRecognitionLanguages: [String] { [] }
  public func analyze(_ image: UIImage, configuration: Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  public func analyze(_ image: UIImage, orientation: UIImage.Orientation, configuration: Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  public func analyze(_ cgImage: CGImage, orientation: CGImagePropertyOrientation, configuration: Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  public func analyze(_ ciImage: CIImage, orientation: CGImagePropertyOrientation, configuration: Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  public func analyze(_ pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation, configuration: Configuration) async throws -> ImageAnalysis { throw _unavailable() }
  public func analyze(imageAt url: URL, orientation: CGImagePropertyOrientation, configuration: Configuration) async throws -> ImageAnalysis { throw _unavailable() }
}

public final class ImageAnalysis: @unchecked Sendable {
  init() {}
  public var transcript: String { "" }
  public func hasResults(for types: ImageAnalyzer.AnalysisTypes) -> Bool { false }
}

/// Belongs to a view as on iOS, and never has anything to show.
@preconcurrency @MainActor open class ImageAnalysisInteraction: NSObject, UIInteraction, @unchecked Sendable {
  public struct InteractionTypes: OptionSet, Hashable, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let automatic = InteractionTypes(rawValue: 1), textSelection = InteractionTypes(rawValue: 2), dataDetectors = InteractionTypes(rawValue: 4)
    public static let imageSubject = InteractionTypes(rawValue: 8), visualLookUp = InteractionTypes(rawValue: 16), automaticTextOnly = InteractionTypes(rawValue: 32)
  }
  public enum SubjectUnavailable: Error, Sendable { case imageUnavailable }
  @preconcurrency @MainActor public struct Subject: Hashable, Sendable {
    let id: Int
    public let bounds: CGRect
    public var image: UIImage { get async throws { throw SubjectUnavailable.imageUnavailable } }
    public nonisolated static func == (a: Subject, b: Subject) -> Bool { a.id == b.id }
    public nonisolated func hash(into hasher: inout Hasher) { hasher.combine(id) }
  }

  open private(set) weak var view: UIView?
  open weak var delegate: (any ImageAnalysisInteractionDelegate)?
  open var analysis: ImageAnalysis?
  open var preferredInteractionTypes: InteractionTypes = []
  open var activeInteractionTypes: InteractionTypes { [] }
  open var isSupplementaryInterfaceHidden = false
  open var allowLongPressForDataDetectorsInTextMode = true
  open var selectableItemsHighlighted = false
  open var supplementaryInterfaceContentInsets = UIEdgeInsets.zero
  open var supplementaryInterfaceFont: UIFont?
  open var liveTextButtonVisible: Bool { false }
  open var text: String { "" }
  open var selectedText: String { "" }
  open var selectedAttributedText: AttributedString { AttributedString() }
  open var selectedRanges: [Range<String.Index>] = []
  open var hasActiveTextSelection: Bool { false }
  open var highlightedSubjects: Set<Subject> = []
  open var subjects: Set<Subject> { get async { [] } }
  /// Where the picture is in the view, in parts of its size
  open var contentsRect: CGRect { delegate?.contentsRect(for: self) ?? CGRect(x: 0, y: 0, width: 1, height: 1) }

  public override init() { super.init() }
  public convenience init(_ delegate: any ImageAnalysisInteractionDelegate) { self.init(); self.delegate = delegate }
  open func willMove(to view: UIView?) { if view == nil { self.view = nil } }
  open func didMove(to view: UIView?) { self.view = view }
  open func hasText(at point: CGPoint) -> Bool { false }
  open func analysisHasText(at point: CGPoint) -> Bool { false }
  open func hasDataDetector(at point: CGPoint) -> Bool { false }
  open func hasInteractiveItem(at point: CGPoint) -> Bool { false }
  open func hasSupplementaryInterface(at point: CGPoint) -> Bool { false }
  open func resetTextSelection() {}
  open func setContentsRectNeedsUpdate() {}
  open func setSupplementaryInterfaceHidden(_ hidden: Bool, animated: Bool) { isSupplementaryInterfaceHidden = hidden }
  open func image(for subjects: Set<Subject>) async throws -> UIImage { throw SubjectUnavailable.imageUnavailable }
  open func subject(at point: CGPoint) async -> Subject? { nil }
}

@preconcurrency @MainActor public protocol ImageAnalysisInteractionDelegate: AnyObject {
  func contentView(for interaction: ImageAnalysisInteraction) -> UIView?
  func contentsRect(for interaction: ImageAnalysisInteraction) -> CGRect
  func presentingViewController(for interaction: ImageAnalysisInteraction) -> UIViewController?
  func interaction(_ interaction: ImageAnalysisInteraction, shouldBeginAt point: CGPoint, for interactionType: ImageAnalysisInteraction.InteractionTypes) -> Bool
  func interaction(_ interaction: ImageAnalysisInteraction, liveTextButtonDidChangeToVisible visible: Bool)
  func interaction(_ interaction: ImageAnalysisInteraction, highlightSelectedItemsDidChange highlightSelectedItems: Bool)
  func textSelectionDidChange(_ interaction: ImageAnalysisInteraction)
}
extension ImageAnalysisInteractionDelegate {
  public func contentView(for interaction: ImageAnalysisInteraction) -> UIView? { nil }
  public func contentsRect(for interaction: ImageAnalysisInteraction) -> CGRect { CGRect(x: 0, y: 0, width: 1, height: 1) }
  public func presentingViewController(for interaction: ImageAnalysisInteraction) -> UIViewController? { nil }
  public func interaction(_ interaction: ImageAnalysisInteraction, shouldBeginAt point: CGPoint, for interactionType: ImageAnalysisInteraction.InteractionTypes) -> Bool { true }
  public func interaction(_ interaction: ImageAnalysisInteraction, liveTextButtonDidChangeToVisible visible: Bool) {}
  public func interaction(_ interaction: ImageAnalysisInteraction, highlightSelectedItemsDidChange highlightSelectedItems: Bool) {}
  public func textSelectionDidChange(_ interaction: ImageAnalysisInteraction) {}
}
