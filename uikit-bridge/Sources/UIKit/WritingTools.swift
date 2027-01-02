import CoreGraphics
import Foundation
// Writing Tools for an app's own text views. They need Apple Intelligence, which the simulator doesn't have, as an iPhone without it: the
// coordinator stays inactive and never asks its delegate for anything. Both Swift routes compile this file.

extension NSAttributedString.Key {
    public static let writingToolsExclusionAttributeName = NSAttributedString.Key("NSWritingToolsExclusion")
}
@preconcurrency @MainActor open class UIWritingToolsCoordinator: NSObject, UIInteraction {
    public enum State: Int, Sendable { case inactive = 1, noninteractive, interactiveResting, interactiveStreaming }
    public enum TextReplacementReason: Int, Sendable { case interactive = 1, noninteractive }
    public enum ContextScope: Int, Sendable { case userSelection = 1, fullDocument, visibleArea }
    public enum TextUpdateReason: Int, Sendable { case typing = 1, undoRedo }
    public enum TextAnimation: Int, Sendable { case anticipate, remove, insert }

    public final class Context: NSObject, @unchecked Sendable {
        public let attributedString: NSAttributedString, range: NSRange, identifier = UUID()
        public var resolvedRange: NSRange { range }
        public init(attributedString: NSAttributedString, range: NSRange) { self.attributedString = attributedString; self.range = range }
    }
    public final class AnimationParameters: NSObject {
        public var duration: CGFloat { 0 }
        public var delay: CGFloat { 0 }
        public var progressHandler: ((Float) -> Void)?
        public var completionHandler: (() -> Void)?
    }
    @preconcurrency @MainActor public protocol Delegate: NSObjectProtocol {
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsContextsFor scope: ContextScope, completion: @escaping ([Context]) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, replace range: NSRange, in context: Context, proposedText replacementText: NSAttributedString, reason: TextReplacementReason, animationParameters: AnimationParameters?, completion: @escaping (NSAttributedString?) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, select ranges: [NSValue], in context: Context, completion: @escaping () -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsBoundingBezierPathsFor range: NSRange, in context: Context, completion: @escaping ([UIBezierPath]) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsUnderlinePathsFor range: NSRange, in context: Context, completion: @escaping ([UIBezierPath]) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, prepareFor textAnimation: TextAnimation, for range: NSRange, in context: Context, completion: @escaping () -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsPreviewFor textAnimation: TextAnimation, of range: NSRange, in context: Context, completion: @escaping (UITargetedPreview?) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, finish textAnimation: TextAnimation, for range: NSRange, in context: Context, completion: @escaping () -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsRangeInContextWithIdentifierFor point: CGPoint, completion: @escaping (NSRange, UUID) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsSingleContainerSubrangesOf range: NSRange, in context: Context, completion: @escaping ([NSValue]) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsDecorationContainerViewFor range: NSRange, in context: Context, completion: @escaping (UIView) -> Void)
        func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, willChangeTo newState: State, completion: @escaping () -> Void)
    }

    open class var isWritingToolsAvailable: Bool { false }
    public weak var delegate: (any Delegate)?
    open private(set) weak var view: UIView?
    open var state: State { .inactive }
    open var preferredBehavior: UIWritingToolsBehavior = .default
    open var behavior: UIWritingToolsBehavior { .none }
    open var preferredResultOptions: UIWritingToolsResultOptions = []
    open var resultOptions: UIWritingToolsResultOptions { preferredResultOptions }
    open var includesTextListMarkers = false
    open weak var effectContainerView: UIView?
    open weak var decorationContainerView: UIView?
    public init(delegate: (any Delegate)?) { self.delegate = delegate; super.init() }
    open func willMove(to view: UIView?) {}
    open func didMove(to view: UIView?) { self.view = view }
    open func stopWritingTools() {}
    open func updateRange(_ range: NSRange, with replacementText: NSAttributedString, reason: TextUpdateReason, forContextWithIdentifier contextID: UUID) {}
    open func updateForReflowedTextInContextWithIdentifier(_ contextID: UUID) {}
}
extension UIWritingToolsCoordinator.Delegate {  // the optional ones
    public func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsRangeInContextWithIdentifierFor point: CGPoint, completion: @escaping (NSRange, UUID) -> Void) { completion(NSRange(location: NSNotFound, length: 0), UUID()) }
    public func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsSingleContainerSubrangesOf range: NSRange, in context: UIWritingToolsCoordinator.Context, completion: @escaping ([NSValue]) -> Void) { completion([]) }
    public func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, requestsDecorationContainerViewFor range: NSRange, in context: UIWritingToolsCoordinator.Context, completion: @escaping (UIView) -> Void) {}
    public func writingToolsCoordinator(_ writingToolsCoordinator: UIWritingToolsCoordinator, willChangeTo newState: UIWritingToolsCoordinator.State, completion: @escaping () -> Void) { completion() }
}
