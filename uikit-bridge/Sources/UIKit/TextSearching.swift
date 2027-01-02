import Foundation
import SimObjC
// Searching in an app's own text, as Swift has it: the documents have a type of their own, which UIKit's Objective-C form can't name.
// Both Swift routes compile this file.

/// Collects what a search finds, from any thread.
public struct UITextSearchAggregator<DocumentIdentifier: Hashable>: @unchecked Sendable {
    let all: any SIMTextSearchAggregator
    public var allFoundRanges: NSOrderedSet { NSOrderedSet(array: UITextSearchingFindSession.simRanges(of: all)) }
    public func foundRange(_ range: UITextRange, searchString: String, document: DocumentIdentifier?) { all.foundRange(range, searchString: searchString, document: _Document.box(document)) }
    public func invalidateFoundRange(_ range: UITextRange, document: DocumentIdentifier?) { all.invalidateFoundRange(range, document: _Document.box(document)) }
    public func finishedSearching() { all.finishedSearching() }
    public func invalidate() { all.invalidate() }
}

@preconcurrency @MainActor public protocol UITextSearching<DocumentIdentifier>: NSObjectProtocol {
    associatedtype DocumentIdentifier: Hashable = AnyHashable?
    var selectedTextRange: UITextRange? { get }
    func compare(_ foundRange: UITextRange, toRange: UITextRange, document: DocumentIdentifier?) -> ComparisonResult
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<DocumentIdentifier>)
    func decorate(foundTextRange: UITextRange, document: DocumentIdentifier?, usingStyle style: UITextSearchFoundTextStyle)
    func clearAllDecoratedFoundText()
    var supportsTextReplacement: Bool { get }
    func shouldReplace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText replacementText: String) -> Bool
    func replace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText replacementText: String)
    func replaceAll(queryString: String, options: UITextSearchOptions, withText replacementText: String)
    func willHighlight(foundTextRange: UITextRange, document: DocumentIdentifier?)
    func scrollRangeToVisible(_ range: UITextRange, inDocument: DocumentIdentifier?)
    var selectedTextSearchDocument: DocumentIdentifier? { get }
    func compare(document: DocumentIdentifier, toDocument: DocumentIdentifier) -> ComparisonResult
}
extension UITextSearching {
    public var supportsTextReplacement: Bool { false }
    public func shouldReplace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText replacementText: String) -> Bool { true }
    public func replace(foundTextRange: UITextRange, document: DocumentIdentifier?, withText replacementText: String) {}
    public func replaceAll(queryString: String, options: UITextSearchOptions, withText replacementText: String) {}
    public func willHighlight(foundTextRange: UITextRange, document: DocumentIdentifier?) {}
    public func scrollRangeToVisible(_ range: UITextRange, inDocument: DocumentIdentifier?) {}
    public var selectedTextSearchDocument: DocumentIdentifier? { nil }
    public func compare(document: DocumentIdentifier, toDocument: DocumentIdentifier) -> ComparisonResult { .orderedSame }
}

/// A document's identifier on its way through Objective-C. A text without documents has none.
final class _Document: NSObject, NSCopying {
    let value: AnyHashable
    init(_ value: AnyHashable) { self.value = value }
    func copy(with zone: NSZone? = nil) -> Any { self }
    override func isEqual(_ other: Any?) -> Bool { (other as? _Document)?.value == value }
    override var hash: Int { value.hashValue }
    static func box<D: Hashable>(_ d: D?) -> _Document? { d.map { _Document(AnyHashable($0)) } }
    static func open<D: Hashable>(_ d: Any?) -> D? {
        guard let d = d as? _Document else { return nil }  // D can be an optional itself, and nil would become a value of it
        return d.value.base as? D
    }
}
/// What a search session asks in place of an app's object.
final class _SearchedText<T: UITextSearching>: _SIMObject, SIMTextSearching, @unchecked Sendable {
    private weak var text: T?
    init(_ text: T) {
        #if canImport(SimObjC)  // all it answers
        _simMembers(Self.self, ["selectedTextRange", "compare(_:toRange:document:)", "performTextSearch(queryString:options:resultAggregator:)", "decorate(foundTextRange:document:usingStyle:)", "clearAllDecoratedFoundText()", "supportsTextReplacement", "shouldReplace(foundTextRange:withText:document:)", "replace(foundTextRange:withText:document:)", "replaceAll(queryString:options:withText:)", "willHighlight(foundTextRange:document:)", "scrollRangeToVisible(_:inDocument:)", "simSelectedDocument", "compare(document:toDocument:)"], [:])
        #endif
        self.text = text
        super.init()
    }
    private func document(_ d: Any?) -> T.DocumentIdentifier? { _Document.open(d) }
    var object: (any UITextSearching)? { text }
    var selectedTextRange: UITextRange? { text?.selectedTextRange }
    func compare(_ foundRange: UITextRange, toRange: UITextRange, document d: UITextSearchDocumentIdentifier?) -> ComparisonResult { text?.compare(foundRange, toRange: toRange, document: document(d)) ?? .orderedSame }
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: any SIMTextSearchAggregator) { text?.performTextSearch(queryString: queryString, options: options, resultAggregator: UITextSearchAggregator(all: resultAggregator)) }
    func decorate(foundTextRange: UITextRange, document d: UITextSearchDocumentIdentifier?, usingStyle style: UITextSearchFoundTextStyle) { text?.decorate(foundTextRange: foundTextRange, document: document(d), usingStyle: style) }
    func clearAllDecoratedFoundText() { text?.clearAllDecoratedFoundText() }
    var supportsTextReplacement: Bool { text?.supportsTextReplacement ?? false }
    func shouldReplace(foundTextRange: UITextRange, withText: String, document d: UITextSearchDocumentIdentifier?) -> Bool { text?.shouldReplace(foundTextRange: foundTextRange, document: document(d), withText: withText) ?? false }
    func replace(foundTextRange: UITextRange, withText: String, document d: UITextSearchDocumentIdentifier?) { text?.replace(foundTextRange: foundTextRange, document: document(d), withText: withText) }
    func replaceAll(queryString: String, options: UITextSearchOptions, withText: String) { text?.replaceAll(queryString: queryString, options: options, withText: withText) }
    func willHighlight(foundTextRange: UITextRange, document d: UITextSearchDocumentIdentifier?) { text?.willHighlight(foundTextRange: foundTextRange, document: document(d)) }
    func scrollRangeToVisible(_ range: UITextRange, inDocument d: UITextSearchDocumentIdentifier?) { text?.scrollRangeToVisible(range, inDocument: document(d)) }
    func compare(document a: UITextSearchDocumentIdentifier, toDocument b: UITextSearchDocumentIdentifier) -> ComparisonResult {
        guard let text, let a = document(a), let b = document(b) else { return .orderedSame }
        return text.compare(document: a, toDocument: b)
    }
}
@MainActor private protocol _Searched { var object: (any UITextSearching)? { get } }
extension _SearchedText: _Searched {}

extension UITextSearchingFindSession {
    @MainActor public convenience init(searchableObject: some UITextSearching) {
        if let own = searchableObject as? any SIMTextSearching { self.init(simSearched: own); return }
        let asked = _SearchedText(searchableObject)
        self.init(simSearched: asked)
        simKept = asked
    }
    @MainActor public var searchableObject: (any UITextSearching)? { (simKept as? any _Searched)?.object ?? simSearched as? any UITextSearching }
}
/// UIKit's own text view is one text without documents.
extension UITextView: UITextSearching {
    public typealias DocumentIdentifier = AnyHashable?
    public func compare(_ foundRange: UITextRange, toRange: UITextRange, document: AnyHashable??) -> ComparisonResult { compare(foundRange, toRange: toRange, document: nil as UITextSearchDocumentIdentifier?) }
    public func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<AnyHashable?>) { performTextSearch(queryString: queryString, options: options, resultAggregator: resultAggregator.all) }
    public func decorate(foundTextRange: UITextRange, document: AnyHashable??, usingStyle style: UITextSearchFoundTextStyle) { decorate(foundTextRange: foundTextRange, document: nil as UITextSearchDocumentIdentifier?, usingStyle: style) }
    public func shouldReplace(foundTextRange: UITextRange, document: AnyHashable??, withText replacementText: String) -> Bool { shouldReplace(foundTextRange: foundTextRange, withText: replacementText, document: nil) }
    public func replace(foundTextRange: UITextRange, document: AnyHashable??, withText replacementText: String) { replace(foundTextRange: foundTextRange, withText: replacementText, document: nil) }
    public func willHighlight(foundTextRange: UITextRange, document: AnyHashable??) { willHighlight(foundTextRange: foundTextRange, document: nil as UITextSearchDocumentIdentifier?) }
    public func scrollRangeToVisible(_ range: UITextRange, inDocument: AnyHashable??) { scrollRangeToVisible(range, inDocument: nil as UITextSearchDocumentIdentifier?) }
    public var selectedTextSearchDocument: AnyHashable?? { nil }
    public func compare(document: AnyHashable?, toDocument: AnyHashable?) -> ComparisonResult { .orderedSame }
}
