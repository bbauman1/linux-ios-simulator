import UIKit

// Text and documents: names of Objective-C that Swift's Foundation or the generator doesn't have
class Editor: UIView, @unchecked Sendable { let text = UITextView(); var changes = 0 }
extension Editor: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) { changes += 1 }
}
// Overrides what an extension of its parent has. Objective-C allows it, as the method belongs to a delegate.
final class Coloring: Editor, @unchecked Sendable {
    var colored = 0
    override func textViewDidChange(_ textView: UITextView) { super.textViewDidChange(textView); colored += 1 }
}
final class Tapped: UITextView, UIGestureRecognizerDelegate, @unchecked Sendable {
    var asked = 0
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive _: UITouch) -> Bool { asked += 1; return true }
    override func removeDictationResultPlaceholder(_ placeholder: Any, willInsertResult: Bool) { asked += 100; super.removeDictationResultPlaceholder(placeholder, willInsertResult: willInsertResult) }
}
final class Paper: UIDocument, @unchecked Sendable {
    var closed = 0, told = 0
    override func contents(forType typeName: String) throws -> Any { Data("x".utf8) }
    override func close(completionHandler: (@Sendable (Bool) -> Void)? = nil) { closed += 1; super.close(completionHandler: completionHandler) }
    @objc func tell(_ what: Any?) { told += 1 }
}
final class Browser: UIDocumentBrowserViewController, @unchecked Sendable {}

@main struct Test {
    @MainActor static func main() throws {
        let plain = Editor(), other = Coloring(); for e in [plain, other] as [Editor] { e.text.delegate = e; e.text.insertText("a"); (e as UITextViewDelegate).textViewDidChange?(e.text) }
        precondition(plain.changes == 2 && other.changes == 2 && other.colored == 2, "\(plain.changes) \(other.changes) \(other.colored)")

        let text = UITextView(); text.text = "Hello world"; let all = text.textStorage.mutableString
        precondition(all.length == 11 && all.character(at: 4) == 111 && all.substring(with: NSRange(location: 6, length: 5)) == "world")
        all.replaceCharacters(in: NSRange(location: 0, length: 5), with: "Bye"); precondition(text.text == "Bye world" && all.length == 9)
        precondition(all.rangeOfCharacter(from: .whitespaces).location == 3); text.text = "new"; precondition(all as String == "new")
        text.allowedWritingToolsResultOptions = .plainText; precondition(text.allowedWritingToolsResultOptions == .plainText)

        let tapped = Tapped(); tapped.text = "one two"; tapped.selectedRange = NSRange(location: 0, length: 4)
        let place = tapped.insertDictationResultPlaceholder; precondition(tapped.text == "two"); tapped.removeDictationResultPlaceholder(place, willInsertResult: false); precondition(tapped.asked == 100)

        precondition(protocol_getMethodDescription(UITextViewDelegate.self, #selector(UITextViewDelegate.textViewDidChange(_:)), false, true).name != nil)
        precondition(protocol_getMethodDescription(UITextViewDelegate.self, Selector(("nothing:")), false, true).name == nil)

        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("names-\(getpid())"); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("a.txt"), paper = Paper(fileURL: file); paper.close(completionHandler: nil); precondition(paper.closed == 1)
        paper.perform(#selector(Paper.tell), on: .main, with: nil, waitUntilDone: true); precondition(paper.told == 1)
        paper.presentedItemDidMove(to: folder.appendingPathComponent("b.txt")); precondition(paper.fileURL.lastPathComponent == "b.txt")
        try Data("x".utf8).write(to: file); let browser = Browser(forOpening: [.plainText]); nonisolated(unsafe) var now: URL?
        browser.renameDocument(at: file, proposedName: "c") { url, _ in now = url }
        for _ in 0..<50 where now == nil { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
        precondition(now?.lastPathComponent == "c.txt" && FileManager.default.fileExists(atPath: folder.appendingPathComponent("c.txt").path), "\(String(describing: now))")
        // What every class has in Objective-C, also one that is only known as AnyClass
        let any: AnyClass = Coloring.self
        precondition(any.isSubclass(of: Editor.self) && any.isSubclass(of: UIView.self) && !any.isSubclass(of: UILabel.self) && any.superclass() == Editor.self)
        precondition(UIView.instancesRespond(to: #selector(UIView.layoutSubviews)) && !NSObject.instancesRespond(to: Selector(("nothing"))))
        precondition(NSSortDescriptor(key: "a", ascending: true).selector == Selector(("compare:")))
        let undo: Foundation.UndoManager = Foundation.UndoManager(); precondition(!undo.canUndo)
        try Data("y".utf8).write(to: file); try FileManager.default.replaceItem(at: file, withItemAt: now!, backupItemName: nil, options: [], resultingItemURL: nil); let swapped = try String(contentsOf: file, encoding: .utf8); precondition(swapped == "x")
        print("text-names: all passed")
    }
}
