// The names of Apple's BrowserEngineKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import AVFoundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("BrowserEngineKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol BEExtensionProcess {
  func invalidate()
}
extension BEExtensionProcess {
  public func invalidate() {  }
}
public protocol WebContentExtension {
}
public struct WebContentExtensionConfiguration: @unchecked Sendable {
  init() {}
}
public protocol NetworkingExtension {
}
public struct NetworkingExtensionConfiguration: @unchecked Sendable {
  init() {}
}
public protocol RenderingExtension {
  func enableFeature(_ a: RenderingExtensionFeature)
}
extension RenderingExtension {
  public func enableFeature(_ a: RenderingExtensionFeature) {  }
}
public struct RenderingExtensionConfiguration: @unchecked Sendable {
  init() {}
}
public struct WebContentProcess: @unchecked Sendable {
  public init(bundleIdentifier: String? = nil, onInterruption: @escaping () -> Void) async throws {  }
  init() {}
  public func invalidate() {  }
  public func grantCapability(_ a: ProcessCapability) throws -> ProcessCapability.Grant { throw _unavailable() }
  @discardableResult public func grantCapability(_ a: ProcessCapability, invalidationHandler: @escaping () -> Void) throws -> ProcessCapability.Grant { throw _unavailable() }
  public func createVisibilityPropagationInteraction() -> any UIInteraction { _missing("createVisibilityPropagationInteraction") }
}
public struct NetworkingProcess: @unchecked Sendable {
  public init(bundleIdentifier: String? = nil, onInterruption: @escaping () -> Void) async throws {  }
  init() {}
  public func invalidate() {  }
  public func grantCapability(_ a: ProcessCapability) throws -> ProcessCapability.Grant { throw _unavailable() }
  @discardableResult public func grantCapability(_ a: ProcessCapability, invalidationHandler: @escaping () -> Void) throws -> ProcessCapability.Grant { throw _unavailable() }
}
public struct RenderingProcess: @unchecked Sendable {
  public init(bundleIdentifier: String? = nil, onInterruption: @escaping () -> Void) async throws {  }
  init() {}
  public func invalidate() {  }
  public func grantCapability(_ a: ProcessCapability) throws -> ProcessCapability.Grant { throw _unavailable() }
  @discardableResult public func grantCapability(_ a: ProcessCapability, invalidationHandler: @escaping () -> Void) throws -> ProcessCapability.Grant { throw _unavailable() }
  public func createVisibilityPropagationInteraction() -> any UIInteraction { _missing("createVisibilityPropagationInteraction") }
}
public enum ProcessCapability: Sendable {
  case background
  case foreground
  case suspended
  case mediaPlaybackAndCapture(environment: MediaEnvironment)
  case screenCapture(environment: MediaEnvironment)
  public func activate() throws { throw _unavailable() }
  public func request() throws -> ProcessCapability.Grant { throw _unavailable() }
  public func suspend() throws { throw _unavailable() }
}
extension ProcessCapability { public struct Grant: @unchecked Sendable {
  public var isValid: Bool = false
  init() {}
  public func invalidate() {  }
} }
open class BEProcessCapability: NSObject, @unchecked Sendable {
}
public struct MediaEnvironment: @unchecked Sendable {
  public init(webPage: URL) {  }
  init() {}
  public func activate() throws { throw _unavailable() }
  public func makeCaptureSession() throws -> AVCaptureSession { throw _unavailable() }
  public func suspend() throws { throw _unavailable() }
}
open class BEMediaEnvironment: NSObject, @unchecked Sendable {
}
open class BEWebContentFilter: NSObject, @unchecked Sendable {
  public static var shouldEvaluateURLs: Bool { false }
  open func allow(_ a: URL, completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  open func evaluateURL(_ a: URL, completionHandler: @escaping (Bool, Data?) -> Void) { completionHandler(false, nil) }
  open func evaluateURL(_ a: URL, mainFrameURL: URL, isMainFrame: Bool, completionHandler: @escaping (Bool, Data?) -> Void) { completionHandler(false, nil) }
  open func requestPermission(for a: URL, referrerURL: URL? = nil, presenting: UIView? = nil, completionHandler: @escaping (BEWebContentFilter.PermissionDecision, (any Error)?) -> Void) { completionHandler(.allowed, _unavailable()) }
  @discardableResult open func allow(_ a: URL) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in allow(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  open func evaluateURL(_ a: URL) async -> (Bool, Data?) { await withCheckedContinuation { (done: CheckedContinuation<(Bool, Data?), Never>) in evaluateURL(a, completionHandler: { x, y in done.resume(returning: (x, y)) }) } }
  open func evaluateURL(_ a: URL, mainFrameURL: URL, isMainFrame: Bool) async -> (Bool, Data?) { await withCheckedContinuation { (done: CheckedContinuation<(Bool, Data?), Never>) in evaluateURL(a, mainFrameURL: mainFrameURL, isMainFrame: isMainFrame, completionHandler: { x, y in done.resume(returning: (x, y)) }) } }
  open func requestPermission(for a: URL, referrerURL: URL? = nil, presenting: UIView? = nil) async throws -> BEWebContentFilter.PermissionDecision { try await withCheckedThrowingContinuation { (done: CheckedContinuation<BEWebContentFilter.PermissionDecision, any Error>) in requestPermission(for: a, referrerURL: referrerURL, presenting: presenting, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
extension BEWebContentFilter { public enum PermissionDecision: Int, Sendable {
  case allowed
  case denied
  case pending
  case error
} }
public enum RenderingExtensionFeature: Sendable {
  case coreML
}
public protocol RestrictedSandboxAppliable {
  func applyRestrictedSandbox(revision: RestrictedSandboxRevision)
}
extension RestrictedSandboxAppliable {
  public func applyRestrictedSandbox(revision: RestrictedSandboxRevision) {  }
}
public enum RestrictedSandboxRevision: Sendable, CaseIterable {
  case revision1
  case revision2
}
open class LayerHierarchy: NSObject, @unchecked Sendable {
  open var layer: CALayer? = nil
  private var _handle: LayerHierarchyHandle?; open var handle: LayerHierarchyHandle { get { if let it = _handle { return it }; let it: LayerHierarchyHandle = LayerHierarchyHandle(); _handle = it; return it } set { _handle = newValue } }
  open func invalidate() {  }
}
@preconcurrency @MainActor open class LayerHierarchyHostingView: UIView {
  open var handle: LayerHierarchyHandle? = nil
}
open class LayerHierarchyHostingTransactionCoordinator: NSObject, @unchecked Sendable {
  open func add(_ a: LayerHierarchyHostingView) {  }
  open func add(_ a: LayerHierarchy) {  }
  open func commit() {  }
}
open class LayerHierarchyHandle: NSObject, @unchecked Sendable {
}
public protocol BETextInput {
  var textInputView: UIView { get }
  var unscaledView: UIView { get }
  var selectionClipRect: CGRect { get }
  var unobscuredContentRect: CGRect { get }
  var selectedText: String? { get }
  var selectedTextRange: UITextRange? { get }
  var isSelectionAtDocumentStart: Bool { get }
  func selectPosition(at: CGPoint, completionHandler: @escaping () -> Void)
  func selectPosition(at: CGPoint, for b: BETextDocumentRequest, completionHandler: @escaping (BETextDocumentContext) -> Void)
  func adjustSelection(by: BEDirectionalTextRange, completionHandler: @escaping () -> Void)
  func updateCurrentSelection(to: CGPoint, from: BEGestureType, in c: UIGestureRecognizer.State)
  var selectionContainerViewAboveText: UIView? { get }
  var selectionContainerViewBelowText: UIView? { get }
  var hasMarkedText: Bool { get }
  var markedTextRange: UITextRange? { get }
  func unmarkText()
  func isPointNearMarkedText(_ a: CGPoint) -> Bool
  func insert(_ a: BETextSuggestion)
  func insert(_ a: BETextAlternatives)
  func replaceSelectedText(_ a: String, withText: String)
  func replaceDictatedText(_ a: String, withText: String)
  func add(_ a: BETextAlternatives)
  func delete(in a: UITextStorageDirection, to: UITextGranularity)
  func transposeCharactersAroundSelection()
  func selectWordForReplacement()
  func requestDocumentContext(_ a: BETextDocumentRequest, completionHandler: @escaping (BETextDocumentContext) -> Void)
  func requestTextContextForAutocorrection(completionHandler: @escaping (BETextDocumentContext) -> Void)
  func requestTextRects(for a: String, withCompletionHandler: @escaping ([UITextSelectionRect]) -> Void)
  var extendedTextInputTraits: (any BEExtendedTextInputTraits)? { get }
  var isEditable: Bool { get }
  func shiftKeyStateChanged(fromState: BEKeyModifierFlags, toState: BEKeyModifierFlags)
  func didInsertFinalDictationResult()
  func selectTextForEditMenuWithLocation(inView: CGPoint, completionHandler: @escaping (Bool, String?, NSRange) -> Void)
  func canPerformAction(_ a: Selector, withSender: Any?) -> Bool
  func textStyling(at: UITextPosition, in b: UITextStorageDirection) -> [NSAttributedString.Key : Any]?
  var asyncInputDelegate: (any BETextInputDelegate)? { get }
  var attributedMarkedText: NSAttributedString? { get }
  var automaticallyPresentEditMenu: Bool { get }
  var isReplaceAllowed: Bool { get }
  var markedText: String? { get }
  var textFirstRect: CGRect { get }
  var textLastRect: CGRect { get }
  func adjustSelectionBoundary(to: CGPoint, touchPhase: BESelectionTouchPhase, baseIsStart: Bool, flags: BESelectionFlags)
  func alternativesForSelectedText() -> [BETextAlternatives]?
  func autoscroll(to: CGPoint)
  func cancelAutoscroll()
  func caretRect(for a: UITextPosition) -> CGRect
  func handleKeyEntry(_ a: BEKeyEntry, completionHandler: @escaping (BEKeyEntry, Bool) -> Void)
  func keyboardWillDismiss()
  func move(byOffset: Int)
  func moveSelection(atBoundary: UITextGranularity, in b: UITextStorageDirection, completionHandler: @escaping () -> Void)
  func offset(from: UITextPosition, to: UITextPosition) -> Int
  func removeTextAlternatives()
  func replaceText(_ a: String, withText: String, options: BETextReplacementOptions, completionHandler: @escaping ([UITextSelectionRect]) -> Void)
  func requestPreferredArrowDirectionForEditMenu(completionHandler: @escaping (UIEditMenuArrowDirection) -> Void)
  func selectText(in a: UITextGranularity, at: CGPoint, completionHandler: @escaping () -> Void)
  func selectionRects(for a: UITextRange) -> [UITextSelectionRect]
  func setAttributedMarkedText(_ a: NSAttributedString?, selectedRange: NSRange)
  func setBaseWritingDirection(_ a: NSWritingDirection, for b: UITextRange)
  func setMarkedText(_ a: String?, selectedRange: NSRange)
  func setSelection(from: CGPoint, to: CGPoint, gesture: BEGestureType, state: UIGestureRecognizer.State)
  func text(in a: UITextRange) -> String?
  func textInteractionGesture(_ a: BEGestureType, shouldBeginAt: CGPoint) -> Bool
  func updateSelection(extent: CGPoint, boundary: UITextGranularity, completionHandler: @escaping (Bool) -> Void)
  func willInsertFinalDictationResult()
}
extension BETextInput {
  public var selectionClipRect: CGRect { .zero }
  public var unobscuredContentRect: CGRect { .zero }
  public var selectedText: String? { nil }
  public var selectedTextRange: UITextRange? { nil }
  public var isSelectionAtDocumentStart: Bool { false }
  public func selectPosition(at: CGPoint, completionHandler: @escaping () -> Void) { completionHandler() }
  public func selectPosition(at: CGPoint, for b: BETextDocumentRequest, completionHandler: @escaping (BETextDocumentContext) -> Void) {  }
  public func adjustSelection(by: BEDirectionalTextRange, completionHandler: @escaping () -> Void) { completionHandler() }
  public func updateCurrentSelection(to: CGPoint, from: BEGestureType, in c: UIGestureRecognizer.State) {  }
  public var selectionContainerViewAboveText: UIView? { nil }
  public var selectionContainerViewBelowText: UIView? { nil }
  public var hasMarkedText: Bool { false }
  public var markedTextRange: UITextRange? { nil }
  public func unmarkText() {  }
  public func isPointNearMarkedText(_ a: CGPoint) -> Bool { false }
  public func insert(_ a: BETextSuggestion) {  }
  public func insert(_ a: BETextAlternatives) {  }
  public func replaceSelectedText(_ a: String, withText: String) {  }
  public func replaceDictatedText(_ a: String, withText: String) {  }
  public func add(_ a: BETextAlternatives) {  }
  public func delete(in a: UITextStorageDirection, to: UITextGranularity) {  }
  public func transposeCharactersAroundSelection() {  }
  public func selectWordForReplacement() {  }
  public func requestDocumentContext(_ a: BETextDocumentRequest, completionHandler: @escaping (BETextDocumentContext) -> Void) {  }
  public func requestTextContextForAutocorrection(completionHandler: @escaping (BETextDocumentContext) -> Void) {  }
  public func requestTextRects(for a: String, withCompletionHandler: @escaping ([UITextSelectionRect]) -> Void) { withCompletionHandler([]) }
  public var extendedTextInputTraits: (any BEExtendedTextInputTraits)? { nil }
  public var isEditable: Bool { false }
  public func shiftKeyStateChanged(fromState: BEKeyModifierFlags, toState: BEKeyModifierFlags) {  }
  public func didInsertFinalDictationResult() {  }
  public func selectTextForEditMenuWithLocation(inView: CGPoint, completionHandler: @escaping (Bool, String?, NSRange) -> Void) { completionHandler(false, nil, NSRange()) }
  public func canPerformAction(_ a: Selector, withSender: Any?) -> Bool { false }
  public func textStyling(at: UITextPosition, in b: UITextStorageDirection) -> [NSAttributedString.Key : Any]? { nil }
  public var asyncInputDelegate: (any BETextInputDelegate)? { nil }
  public var attributedMarkedText: NSAttributedString? { nil }
  public var automaticallyPresentEditMenu: Bool { false }
  public var isReplaceAllowed: Bool { false }
  public var markedText: String? { nil }
  public var textFirstRect: CGRect { .zero }
  public var textLastRect: CGRect { .zero }
  public func adjustSelectionBoundary(to: CGPoint, touchPhase: BESelectionTouchPhase, baseIsStart: Bool, flags: BESelectionFlags) {  }
  public func alternativesForSelectedText() -> [BETextAlternatives]? { nil }
  public func autoscroll(to: CGPoint) {  }
  public func cancelAutoscroll() {  }
  public func caretRect(for a: UITextPosition) -> CGRect { .zero }
  public func handleKeyEntry(_ a: BEKeyEntry, completionHandler: @escaping (BEKeyEntry, Bool) -> Void) {  }
  public func keyboardWillDismiss() {  }
  public func move(byOffset: Int) {  }
  public func moveSelection(atBoundary: UITextGranularity, in b: UITextStorageDirection, completionHandler: @escaping () -> Void) { completionHandler() }
  public func offset(from: UITextPosition, to: UITextPosition) -> Int { 0 }
  public func removeTextAlternatives() {  }
  public func replaceText(_ a: String, withText: String, options: BETextReplacementOptions, completionHandler: @escaping ([UITextSelectionRect]) -> Void) { completionHandler([]) }
  public func requestPreferredArrowDirectionForEditMenu(completionHandler: @escaping (UIEditMenuArrowDirection) -> Void) {  }
  public func selectText(in a: UITextGranularity, at: CGPoint, completionHandler: @escaping () -> Void) { completionHandler() }
  public func selectionRects(for a: UITextRange) -> [UITextSelectionRect] { [] }
  public func setAttributedMarkedText(_ a: NSAttributedString?, selectedRange: NSRange) {  }
  public func setBaseWritingDirection(_ a: NSWritingDirection, for b: UITextRange) {  }
  public func setMarkedText(_ a: String?, selectedRange: NSRange) {  }
  public func setSelection(from: CGPoint, to: CGPoint, gesture: BEGestureType, state: UIGestureRecognizer.State) {  }
  public func text(in a: UITextRange) -> String? { nil }
  public func textInteractionGesture(_ a: BEGestureType, shouldBeginAt: CGPoint) -> Bool { false }
  public func updateSelection(extent: CGPoint, boundary: UITextGranularity, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  public func willInsertFinalDictationResult() {  }
}
public protocol BETextInputDelegate: NSObjectProtocol {
  func selectionWillChange(for a: any BETextInput)
  func selectionDidChange(for a: any BETextInput)
  func shouldDeferEventHandlingToSystem(for a: any BETextInput, context: BEKeyEntryContext) -> Bool
  func textInput(_ a: any BETextInput, deferReplaceTextActionToSystem: Any)
  func textInput(_ a: any BETextInput, setCandidateSuggestions: [BETextSuggestion]?)
  func invalidateTextEntryContext(for a: any BETextInput)
}
extension BETextInputDelegate {
  public func selectionWillChange(for a: any BETextInput) {  }
  public func selectionDidChange(for a: any BETextInput) {  }
  public func shouldDeferEventHandlingToSystem(for a: any BETextInput, context: BEKeyEntryContext) -> Bool { false }
  public func textInput(_ a: any BETextInput, deferReplaceTextActionToSystem: Any) {  }
  public func textInput(_ a: any BETextInput, setCandidateSuggestions: [BETextSuggestion]?) {  }
  public func invalidateTextEntryContext(for a: any BETextInput) {  }
}
open class BETextInteraction: NSObject, @unchecked Sendable {
  open weak var delegate: (any BETextInteractionDelegate)? = nil
  private var _textSelectionDisplayInteraction: UITextSelectionDisplayInteraction?; open var textSelectionDisplayInteraction: UITextSelectionDisplayInteraction { get { _textSelectionDisplayInteraction ?? _missing() } set { _textSelectionDisplayInteraction = newValue } }
  private var _contextMenuInteraction: UIContextMenuInteraction?; open var contextMenuInteraction: UIContextMenuInteraction { get { _contextMenuInteraction ?? _missing() } set { _contextMenuInteraction = newValue } }
  open var contextMenuInteractionDelegate: (any UIContextMenuInteractionDelegate)? = nil
  open func selectionBoundaryAdjusted(to: CGPoint, touchPhase: BESelectionTouchPhase, flags: BESelectionFlags) {  }
  open func selectionChangedWithGesture(at: CGPoint, gesture: BEGestureType, state: UIGestureRecognizer.State, flags: BESelectionFlags) {  }
  open func presentEditMenuForSelection() {  }
  open func dismissEditMenuForSelection() {  }
  open func addShortcut(forText: String, from: CGRect) {  }
  open func showReplacements(forText: String) {  }
  open func share(text: String, from: CGRect) {  }
  open func showDictionary(forTextInContext: String, definingTextInRange: NSRange, from: CGRect) {  }
  open func translate(text: String, from: CGRect) {  }
  open func transliterateChinese(forText: String) {  }
  open func editabilityChanged() {  }
  open func refreshKeyboardUI() {  }
}
public protocol BETextInteractionDelegate: NSObjectProtocol {
  func systemWillChangeSelection(for a: BETextInteraction)
  func systemDidChangeSelection(for a: BETextInteraction)
}
extension BETextInteractionDelegate {
  public func systemWillChangeSelection(for a: BETextInteraction) {  }
  public func systemDidChangeSelection(for a: BETextInteraction) {  }
}
public protocol BEResponderEditActions {
  func findSelected(_ a: Any?)
  func promptForReplace(_ a: Any?)
  func replace(_ a: Any?)
  func addShortcut(_ a: Any?)
  func lookup(_ a: Any?)
  func share(_ a: Any?)
  func translate(_ a: Any?)
  func transliterateChinese(_ a: Any?)
}
extension BEResponderEditActions {
  public func findSelected(_ a: Any?) {  }
  public func promptForReplace(_ a: Any?) {  }
  public func replace(_ a: Any?) {  }
  public func addShortcut(_ a: Any?) {  }
  public func lookup(_ a: Any?) {  }
  public func share(_ a: Any?) {  }
  public func translate(_ a: Any?) {  }
  public func transliterateChinese(_ a: Any?) {  }
}
public enum BEGestureType: Int, Sendable {
  case oneFingerTap = 1
  case oneFingerDoubleTap = 8
  case oneFingerTripleTap = 9
  case doubleTap = 3
  case twoFingerSingleTap = 10
  case doubleTapAndHold = 2
  case loupe = 0
  case forceTouch = 15
  case twoFingerRangedSelectGesture = 11
  case imPhraseBoundaryDrag = 14
}
public protocol BETextSelectionDirectionNavigation {
  func extend(in a: UITextLayoutDirection)
  func extend(in a: UITextStorageDirection, by: UITextGranularity)
  func move(in a: UITextLayoutDirection)
  func move(in a: UITextStorageDirection, by: UITextGranularity)
}
extension BETextSelectionDirectionNavigation {
  public func extend(in a: UITextLayoutDirection) {  }
  public func extend(in a: UITextStorageDirection, by: UITextGranularity) {  }
  public func move(in a: UITextLayoutDirection) {  }
  public func move(in a: UITextStorageDirection, by: UITextGranularity) {  }
}
public struct BESelectionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let phraseBoundaryChanged = BESelectionFlags(rawValue: 4)
  public static let selectionFlipped = BESelectionFlags(rawValue: 1 << 1)
  public static let wordIsNearTap = BESelectionFlags(rawValue: 1)
}
public enum BESelectionTouchPhase: Int, Sendable {
  case ended = 2
  case endedMovingBackward = 4
  case endedMovingForward = 3
  case endedNotMoving = 5
  case moved = 1
  case started = 0
}
open class BEKeyEntry: NSObject, @unchecked Sendable {
  private var _key: UIKey?; open var key: UIKey { get { _key ?? _missing() } set { _key = newValue } }
  open var state: BEKeyEntry.KeyPressState = .down
  open var isKeyRepeating: Bool = false
  open var timestamp: TimeInterval = 0
}
extension BEKeyEntry { public enum KeyPressState: Int, Sendable {
  case down
  case up
} }
open class BEKeyEntryContext: NSObject, @unchecked Sendable {
  private var _keyEntry: BEKeyEntry?; open var keyEntry: BEKeyEntry { get { if let it = _keyEntry { return it }; let it: BEKeyEntry = BEKeyEntry(); _keyEntry = it; return it } set { _keyEntry = newValue } }
  open var shouldInsertCharacter: Bool = false
  open var shouldEvaluateForInputSystemHandling: Bool = false
  open var isDocumentEditable: Bool = false
  public convenience init(keyEntry: BEKeyEntry) { self.init(); self.keyEntry = keyEntry }
}
public enum BEKeyModifierFlags: Int, Sendable {
  case capsLock = 2
  case shift = 1
  case none = 0
}
open class BEAutoFillTextSuggestion: BETextSuggestion, @unchecked Sendable {
  open var contents: [UITextContentType : String] = [:]
}
open class BETextAlternatives: NSObject, @unchecked Sendable {
  open var alternativeStrings: [String] = []
  open var primaryString: String = ""
}
open class BETextDocumentContext: NSObject, @unchecked Sendable {
  open var autocorrectedRanges: [NSValue] = []
  public convenience init(attributedSelectedText: NSAttributedString? = nil, contextBefore: NSAttributedString? = nil, contextAfter: NSAttributedString? = nil, markedText: NSAttributedString? = nil, selectedRangeInMarkedText: NSRange) { self.init() }
  public convenience init(selectedText: String? = nil, contextBefore: String? = nil, contextAfter: String? = nil, markedText: String? = nil, selectedRangeInMarkedText: NSRange) { self.init() }
  open func addTextRect(_ a: CGRect, forCharacterRange: NSRange) {  }
}
open class BETextDocumentRequest: NSObject, @unchecked Sendable {
  private var _surroundingGranularity: UITextGranularity?; open var surroundingGranularity: UITextGranularity { get { _surroundingGranularity ?? _missing() } set { _surroundingGranularity = newValue } }
  open var granularityCount: Int = 0
  open var options: BETextDocumentRequest.Options = []
}
extension BETextDocumentRequest { public struct Options: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let text = Options(rawValue: 1 << 0)
  public static let attributedText = Options(rawValue: 1 << 1)
  public static let textRects = Options(rawValue: 1 << 2)
  public static let markedTextRects = Options(rawValue: 1 << 3)
  public static let autocorrectedRanges = Options(rawValue: 1 << 4)
} }
open class BETextSuggestion: NSObject, @unchecked Sendable {
  open var inputText: String = ""
  public convenience init(inputText: String) { self.init(); self.inputText = inputText }
}
public struct BETextReplacementOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let addUnderline = BETextReplacementOptions(rawValue: 1 << 0)
}
public protocol BEExtendedTextInputTraits {
  var insertionPointColor: UIColor? { get }
  var selectionHandleColor: UIColor? { get }
  var selectionHighlightColor: UIColor? { get }
  var isSingleLineDocument: Bool { get }
  var isTypingAdaptationEnabled: Bool { get }
}
extension BEExtendedTextInputTraits {
  public var insertionPointColor: UIColor? { nil }
  public var selectionHandleColor: UIColor? { nil }
  public var selectionHighlightColor: UIColor? { nil }
  public var isSingleLineDocument: Bool { false }
  public var isTypingAdaptationEnabled: Bool { false }
}
public struct BEDirectionalTextRange: @unchecked Sendable {
  public var length: Int = 0
  public var offset: Int = 0
  public init() {  }
  public init(offset: Int, length: Int) { self.offset = offset; self.length = length }
}
open class BEWebAppManifest: NSObject, @unchecked Sendable {
  open var jsonData: Data = Data()
  open var manifestURL: URL = URL(fileURLWithPath: "/")
  public convenience init?(JSONData: Data, manifestURL: URL) { self.init(); self.manifestURL = manifestURL }
  public convenience init?(jsonData: Data, manifestURL: URL) { self.init(); self.jsonData = jsonData; self.manifestURL = manifestURL }
}
@preconcurrency @MainActor open class BEScrollView: UIScrollView {
  open weak var delegate: (any BEScrollViewDelegate)? = nil
}
open class BEScrollViewScrollUpdate: NSObject, @unchecked Sendable {
  open var timestamp: TimeInterval = 0
  open var phase: BEScrollViewScrollUpdate.Phase = .began
  open func location(in a: UIView? = nil) -> CGPoint { .zero }
  open func translation(in a: UIView? = nil) -> CGPoint { .zero }
}
extension BEScrollViewScrollUpdate { public enum Phase: Int, Sendable {
  case began
  case cancelled
  case changed
  case ended
} }
public protocol BEScrollViewDelegate: NSObjectProtocol {
  func parentScrollView(for a: BEScrollView) -> BEScrollView?
  func scrollView(_ a: BEScrollView, handle: BEScrollViewScrollUpdate, completion: @escaping (Bool) -> Void)
}
extension BEScrollViewDelegate {
  public func parentScrollView(for a: BEScrollView) -> BEScrollView? { nil }
  public func scrollView(_ a: BEScrollView, handle: BEScrollViewScrollUpdate, completion: @escaping (Bool) -> Void) { completion(false) }
}
@preconcurrency @MainActor open class BEDragInteraction: UIDragInteraction {
  public convenience init(delegate: any BEDragInteractionDelegate) { self.init(delegate: delegate as any UIDragInteractionDelegate) }
}
public protocol BEDragInteractionDelegate: UIDragInteractionDelegate {
  func dragInteraction(_ a: BEDragInteraction, prepare: any UIDragSession, completion: @escaping () -> Bool)
  func dragInteraction(_ a: BEDragInteraction, itemsForAddingTo: any UIDragSession, forTouchAt: CGPoint, completion: @escaping ([UIDragItem]) -> Bool)
}
extension BEDragInteractionDelegate {
  public func dragInteraction(_ a: BEDragInteraction, prepare: any UIDragSession, completion: @escaping () -> Bool) {  }
  public func dragInteraction(_ a: BEDragInteraction, itemsForAddingTo: any UIDragSession, forTouchAt: CGPoint, completion: @escaping ([UIDragItem]) -> Bool) {  }
}
@preconcurrency @MainActor open class BEContextMenuConfiguration: UIContextMenuConfiguration {
  open func fulfill(using: UIContextMenuConfiguration? = nil) -> Bool { false }
}
public protocol BEAccessibilityTextMarkerSupport {
  func accessibilityNextTextMarker(_ a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker?
  func accessibilityPreviousTextMarker(_ a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker?
  func accessibilityLineStartMarker(for a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker?
  func accessibilityLineEndMarker(for a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker?
  func accessibilityMarker(for a: CGPoint) -> BEAccessibilityTextMarker?
  func accessibilityTextMarker(forPosition: Int) -> BEAccessibilityTextMarker?
  func accessibilityBounds(for a: BEAccessibilityTextMarker.Range) -> CGRect
  func accessibilityTextMarkerRange() -> BEAccessibilityTextMarker.Range
  func accessibilityTextMarkerRangeForCurrentSelection() -> BEAccessibilityTextMarker.Range?
  func accessibilityTextMarkerRange(for a: NSRange) -> BEAccessibilityTextMarker.Range?
  func accessibilityRange(for a: BEAccessibilityTextMarker.Range) -> NSRange
  func accessibilityContent(for a: BEAccessibilityTextMarker.Range) -> String?
}
extension BEAccessibilityTextMarkerSupport {
  public func accessibilityNextTextMarker(_ a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker? { nil }
  public func accessibilityPreviousTextMarker(_ a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker? { nil }
  public func accessibilityLineStartMarker(for a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker? { nil }
  public func accessibilityLineEndMarker(for a: BEAccessibilityTextMarker) -> BEAccessibilityTextMarker? { nil }
  public func accessibilityMarker(for a: CGPoint) -> BEAccessibilityTextMarker? { nil }
  public func accessibilityTextMarker(forPosition: Int) -> BEAccessibilityTextMarker? { nil }
  public func accessibilityBounds(for a: BEAccessibilityTextMarker.Range) -> CGRect { .zero }
  public func accessibilityTextMarkerRange() -> BEAccessibilityTextMarker.Range { BEAccessibilityTextMarker.Range() }
  public func accessibilityTextMarkerRangeForCurrentSelection() -> BEAccessibilityTextMarker.Range? { nil }
  public func accessibilityTextMarkerRange(for a: NSRange) -> BEAccessibilityTextMarker.Range? { nil }
  public func accessibilityRange(for a: BEAccessibilityTextMarker.Range) -> NSRange { NSRange() }
  public func accessibilityContent(for a: BEAccessibilityTextMarker.Range) -> String? { nil }
}
open class BEAccessibilityTextMarker: NSObject, @unchecked Sendable {
}
extension BEAccessibilityTextMarker { open class Range: NSObject, @unchecked Sendable {
  private var _startMarker: BEAccessibilityTextMarker?; open var startMarker: BEAccessibilityTextMarker { get { if let it = _startMarker { return it }; let it: BEAccessibilityTextMarker = BEAccessibilityTextMarker(); _startMarker = it; return it } set { _startMarker = newValue } }
  private var _endMarker: BEAccessibilityTextMarker?; open var endMarker: BEAccessibilityTextMarker { get { if let it = _endMarker { return it }; let it: BEAccessibilityTextMarker = BEAccessibilityTextMarker(); _endMarker = it; return it } set { _endMarker = newValue } }
} }
public struct BEAccessibilityContainerType: OptionSet, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let landmark = BEAccessibilityContainerType(rawValue: 1)
  public static let frame = BEAccessibilityContainerType(rawValue: 64)
  public static let scrollArea = BEAccessibilityContainerType(rawValue: 512)
  public static let semanticGroup = BEAccessibilityContainerType(rawValue: 256)
  public static let article = BEAccessibilityContainerType(rawValue: 128)
  public static let fieldset = BEAccessibilityContainerType(rawValue: 8)
  public static let descriptionList = BEAccessibilityContainerType(rawValue: 2048)
  public static let list = BEAccessibilityContainerType(rawValue: 4)
  public static let table = BEAccessibilityContainerType(rawValue: 2)
  public static let tree = BEAccessibilityContainerType(rawValue: 32)
  public static let alert = BEAccessibilityContainerType(rawValue: 1024)
  public static let dialog = BEAccessibilityContainerType(rawValue: 16)
}
public enum BEAccessibilityPressedState: Int, Sendable {
  case `false` = 1
  case `true` = 2
  case mixed = 3
  case undefined = 0
}
open class BEAccessibilityRemoteElement: NSObject, @unchecked Sendable {
  public convenience init(identifier: String, hostPid: pid_t) { self.init() }
}
open class BEAccessibilityRemoteHostElement: NSObject, @unchecked Sendable {
  open var accessibilityContainer: AnyObject? = nil
  public convenience init(identifier: String, remotePid: pid_t) { self.init() }
}
public struct BEAccessibility: @unchecked Sendable {
  public static var valueChangedNotification: UIAccessibility.Notification { _missing() }
  public static var selectionChangedNotification: UIAccessibility.Notification { _missing() }
  public static var menuItem: UIAccessibilityTraits { _missing() }
  public static var popUpButton: UIAccessibilityTraits { _missing() }
  public static var radioButton: UIAccessibilityTraits { _missing() }
  public static var readOnly: UIAccessibilityTraits { _missing() }
  public static var visited: UIAccessibilityTraits { _missing() }
  init() {}
}
open class BEDownloadMonitor: NSObject, @unchecked Sendable, Identifiable {
  open var sourceURL: URL = URL(fileURLWithPath: "/")
  open var destinationURL: URL = URL(fileURLWithPath: "/")
  public convenience init(sourceURL: URL, destinationURL: URL, observedProgress: Progress, liveActivityAccessToken: Data) { self.init(); self.sourceURL = sourceURL; self.destinationURL = destinationURL }
  public static func createAccessToken() -> Data? { nil }
  open func useDownloadsFolder(placeholderType: UTType? = nil, finalFileCreatedHandler: @escaping (BEDownloadMonitor.Location?) -> Void) { finalFileCreatedHandler(nil) }
  open func beginMonitoring() async throws -> BEDownloadMonitor.Location? { throw _unavailable() }
  open func resumeMonitoring(placeholderURL: URL) async throws { throw _unavailable() }
  open func useDownloadsFolder(placeholderType: UTType? = nil) async -> BEDownloadMonitor.Location? { await withCheckedContinuation { (done: CheckedContinuation<BEDownloadMonitor.Location?, Never>) in useDownloadsFolder(placeholderType: placeholderType, finalFileCreatedHandler: { x in done.resume(returning: x) }) } }
}
extension BEDownloadMonitor { open class Location: NSObject, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
  open var bookmarkData: Data = Data()
} }
public enum BEAccessibilityOrientation: Int, Sendable {
  case horizontal = 2
  case unknown = 0
  case vertical = 1
}
