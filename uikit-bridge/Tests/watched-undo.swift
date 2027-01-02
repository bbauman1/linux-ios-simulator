import UIKit

// An undo manager that looks at every registration, and the smaller names that handwriting apps use.
final class Document: NSObject { var text = "a"; @objc func put(_ t: NSString) { text = t as String } }
final class Watched: UndoManager {
    var seen = 0
    override func registerUndo(withTarget target: Any, selector: Selector, object anObject: Any?) { seen += 1; super.registerUndo(withTarget: target, selector: selector, object: anObject) }
    override func __registerUndoWithTarget(_ target: Any, handler undoHandler: @escaping @MainActor (Any) -> Void) {
        guard target is Document else { return }
        seen += 1; super.__registerUndoWithTarget(target, handler: undoHandler)
    }
    override func prepare(withInvocationTarget target: Any) -> Any { super.prepare(withInvocationTarget: target) }
}
final class Formula { let size: CGFloat; init?(_ source: String, textFont: CTFont) { guard !source.isEmpty else { return nil }; size = CTFontGetSize(textFont) } }

// Apps that let people choose a language look up texts this way.
final class Language: Bundle, @unchecked Sendable { override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String { "chosen " + super.localizedString(forKey: key, value: value, table: tableName) } }

@main struct Main {
    @MainActor static func main() {
        let undo = Watched(), document = Document()
        undo.groupsByEvent = false
        undo.beginUndoGrouping()
        undo.registerUndo(withTarget: document) { $0.text = "b" }
        undo.registerUndo(withTarget: NSObject()) { _ in fatalError("dropped") }
        undo.endUndoGrouping()
        precondition(undo.seen == 1 && undo.undoCount == 1 && undo.redoCount == 0)
        undo.undo()
        precondition(document.text == "b" && undo.undoCount == 0)
        undo.beginUndoGrouping()
        undo.registerUndo(withTarget: document, selector: #selector(Document.put(_:)), object: "c" as NSString)
        undo.endUndoGrouping()
        undo.undo()
        precondition(document.text == "c" && undo.seen == 2)

        let a = CGPath(ellipseIn: CGRect(x: 0, y: 0, width: 10, height: 10), transform: nil)
        precondition(a.intersects(CGPath(rect: CGRect(x: 4, y: 4, width: 10, height: 10), transform: nil)))
        precondition(!a.intersects(CGPath(rect: CGRect(x: 9.5, y: 9.5, width: 10, height: 10), transform: nil)))  // only the boxes meet

        precondition(Formula("x", textFont: UIFont.systemFont(ofSize: 21))?.size == 21)
        let style = NSMutableParagraphStyle()
        style.tabStops = style.tabStops?.map { NSTextTab(textAlignment: $0.alignment, location: $0.location * 2, options: $0.options) }
        precondition(style.tabStops.first?.location == 56)
        let features: [[UIFontDescriptor.FeatureKey: Int]] = [[.type: kUpperCaseType, .selector: kUpperCaseSmallCapsSelector]]
        precondition(features.count == 1)
        object_setClass(Bundle.main, Language.self)
        precondition(NSLocalizedString("word", comment: "") == "chosen word")
        final class Inner: UIView { final class Deeper {} }
        precondition(NSStringFromClass(Formula.self).hasSuffix(".Formula") && NSStringFromClass(Inner.self).hasPrefix("_Tt") && NSStringFromClass(Inner.Deeper.self) != NSStringFromClass(Inner.self))
        let storage = NSTextStorage(string: "one"), same = NSAttributedString(string: "one")
        precondition(storage.isEqual(to: same) && !storage.isEqual(to: NSAttributedString(string: "two")))
        let drag = NSItemProvider(); drag.teamData = Data([1])
        precondition((drag.copy() as! NSItemProvider).teamData == Data([1]))
        AccessibilityNotification.Announcement("3 matches").post()
        print("watched undo: all passed")
    }
}
