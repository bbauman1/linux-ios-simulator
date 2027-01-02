import UIKit

// An app's own text with documents, as Apple's Swift form of UITextSearching has them, and one without, as Runestone's
final class Place: UITextRange { let at: Int; init(_ at: Int) { self.at = at; super.init() } }
final class Pages: NSObject, UITextSearching {
    typealias DocumentIdentifier = Int
    let pages = ["a cat", "no", "cat and cat"]
    var marked: [String] = [], replaced: [String] = [], seen: [Int?] = []
    var selectedTextRange: UITextRange? { nil }
    var supportsTextReplacement: Bool { true }
    func compare(_ foundRange: UITextRange, toRange: UITextRange, document: Int?) -> ComparisonResult {
        let a = (foundRange as! Place).at, b = (toRange as! Place).at
        return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
    }
    func compare(document: Int, toDocument: Int) -> ComparisonResult { document < toDocument ? .orderedAscending : .orderedDescending }
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<Int>) {
        for (i, page) in pages.enumerated().reversed() {
            var from = page.startIndex
            while let r = page.range(of: queryString, range: from..<page.endIndex) {
                resultAggregator.foundRange(Place(page.distance(from: page.startIndex, to: r.lowerBound)), searchString: queryString, document: i); from = r.upperBound
            }
        }
        precondition(resultAggregator.allFoundRanges.count == 3)
        resultAggregator.finishedSearching()
    }
    func decorate(foundTextRange: UITextRange, document: Int?, usingStyle style: UITextSearchFoundTextStyle) {
        if style == .highlighted { marked.append("\(document!).\((foundTextRange as! Place).at)") }
    }
    func clearAllDecoratedFoundText() {}
    func scrollRangeToVisible(_ range: UITextRange, inDocument: Int?) { seen.append(inDocument) }
    func replace(foundTextRange: UITextRange, document: Int?, withText replacementText: String) { replaced.append("\(document!).\((foundTextRange as! Place).at) \(replacementText)") }
}
final class Plain: NSObject { var asked = "" }
extension Plain: UITextSearching {
    var selectedTextRange: UITextRange? { nil }
    func compare(_ foundRange: UITextRange, toRange: UITextRange, document: AnyHashable??) -> ComparisonResult { .orderedSame }
    func performTextSearch(queryString: String, options: UITextSearchOptions, resultAggregator: UITextSearchAggregator<AnyHashable?>) {
        asked = queryString
        DispatchQueue.global().async { resultAggregator.foundRange(Place(1), searchString: queryString, document: nil); resultAggregator.finishedSearching() }
    }
    func decorate(foundTextRange: UITextRange, document: AnyHashable??, usingStyle style: UITextSearchFoundTextStyle) { precondition(document == nil) }
    func clearAllDecoratedFoundText() {}
}
/// As Runestone has it
final class Steps: UITextInputStringTokenizer {
    let step: Int
    init(textInput: UIResponder & UITextInput, step: Int) { self.step = step; super.init(textInput: textInput) }
    override func isPosition(_ position: UITextPosition, atBoundary granularity: UITextGranularity, inDirection direction: UITextDirection) -> Bool { granularity == .line || super.isPosition(position, atBoundary: granularity, inDirection: direction) }
}
/// UIKit asks an app's own objects which of them are equal, and copies identifiers
final class Name: NSObject, NSCopying {
    let n: Int
    init(_ n: Int) { self.n = n }
    func copy(with zone: NSZone? = nil) -> Any { Name(n) }
    override func isEqual(_ other: Any?) -> Bool { (other as? Name)?.n == n }
    override var hash: Int { n }
}
@main struct Test {
    @MainActor static func main() {
        let pages = Pages(), session = UITextSearchingFindSession(searchableObject: pages)
        session.performSearch(query: "cat", options: nil)
        precondition(session.resultCount == 3 && session.highlightedResultIndex == 0, "\(session.resultCount)")
        session.highlightNextResult(in: .forward); session.highlightNextResult(in: .forward)
        precondition(pages.marked == ["0.2", "2.0", "2.8"] && pages.seen == [0, 2, 2], "\(pages.marked) \(pages.seen)")
        precondition(session.searchableObject === pages && session.supportsReplacement)
        session.performSingleReplacement(query: "cat", replacementString: "dog", options: nil)
        precondition(pages.replaced == ["2.8 dog"], "\(pages.replaced)")
        let plain = Plain(), second = UITextSearchingFindSession(searchableObject: plain)
        second.performSearch(query: "x", options: nil)
        for _ in 0..<50 where second.resultCount == 0 { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        precondition(plain.asked == "x" && second.resultCount == 1)
        let text = UITextView(); text.text = "one two one"
        let third = UITextSearchingFindSession(searchableObject: text); third.performSearch(query: "one", options: nil)
        for _ in 0..<50 where third.resultCount == 0 { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        precondition(third.resultCount == 2 && third.searchableObject === text)
        let menu = UIContextMenuConfiguration(identifier: Name(4), previewProvider: nil)
        precondition((menu.identifier as? Name) == Name(4) && (menu.identifier as? Name) != Name(5))
        let lines = [NSValue(cgRect: CGRect(x: 0, y: 0, width: 50, height: 20))]
        precondition(UIPreviewParameters(textLineRects: lines).visiblePath!.bounds.width > 50 && UIDragPreviewParameters(textLineRects: lines).visiblePath != nil)
        let view = UIView(), tools = UIWritingToolsCoordinator(delegate: nil)
        view.addInteraction(tools); precondition(tools.view === view && tools.state == .inactive && !UIWritingToolsCoordinator.isWritingToolsAvailable)
        view.removeInteraction(tools); precondition(tools.view == nil)
        guard let layer = view.value(forKey: "layer") as? AnyObject, layer.responds(to: Selector(("setNeedsDisplay"))) else { fatalError("any object") }
        text.text = "one two"
        let steps = Steps(textInput: text, step: 3), middle = text.position(from: text.beginningOfDocument, offset: 2)!, plainSteps = UITextInputStringTokenizer(textInput: text)
        precondition(steps.step == 3 && steps.isPosition(middle, atBoundary: .line, inDirection: .storage(.forward)) && !steps.isPosition(middle, atBoundary: .word, inDirection: .storage(.forward)))
        precondition(text.offset(from: middle, to: steps.position(from: middle, toBoundary: .word, inDirection: .storage(.forward))!) == text.offset(from: middle, to: plainSteps.position(from: middle, toBoundary: .word, inDirection: .storage(.forward))!))
        print("text searching: passed")
    }
}
