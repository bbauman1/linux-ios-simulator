import UIKit

// A text storage of the app's own, as code editors have it: UIKit reads and writes through its four methods.
final class Highlighter: NSTextStorage {
    let backing = NSMutableAttributedString()
    var edits: [String] = []
    override init() { super.init() }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    override var string: String { backing.string }
    override func attributes(at location: Int, effectiveRange range: NSRangePointer?) -> [NSAttributedString.Key: Any] { backing.attributes(at: location, effectiveRange: range) }
    override func replaceCharacters(in range: NSRange, with str: String) {
        beginEditing(); backing.replaceCharacters(in: range, with: str)
        edited(.editedCharacters, range: range, changeInLength: (str as NSString).length - range.length); endEditing()
    }
    override func setAttributes(_ attrs: [NSAttributedString.Key: Any]?, range: NSRange) {
        beginEditing(); backing.setAttributes(attrs, range: range); edited(.editedAttributes, range: range, changeInLength: 0); endEditing()
    }
    override func processEditing() {
        if editedMask.contains(.editedCharacters) {
            edits.append("\(editedRange.location) \(editedRange.length) \(changeInLength)")
            let text = string as NSString, line = text.paragraphRange(for: editedRange)
            removeAttribute(.foregroundColor, range: line)
            let words = try! NSRegularExpression(pattern: "\\b(let|var)\\b")
            words.enumerateMatches(in: string, range: line) { m, _, _ in self.addAttribute(.foregroundColor, value: UIColor.red, range: m!.range) }
        }
        super.processEditing()
    }
}
final class Listener: NSObject, NSTextStorageDelegate {
    var told: [String] = []
    func textStorage(_ textStorage: NSTextStorage, didProcessEditing editedMask: NSTextStorage.EditActions, range editedRange: NSRange, changeInLength delta: Int) { told.append("\(editedMask.contains(.editedCharacters)) \(editedRange.location) \(editedRange.length) \(delta)") }
}
@main struct Test {
    @MainActor static func main() {
        var failures = 0
        func check(_ name: String, _ ok: Bool, _ detail: Any = "") { if !ok { failures += 1; print("FAILED \(name) \(detail)") } }
        func red(_ s: NSTextStorage) -> [String] {
            var r: [String] = []
            s.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: s.length)) { v, range, _ in if v as? UIColor == .red { r.append((s.string as NSString).substring(with: range)) } }
            return r
        }
        let storage = Highlighter(), layout = NSLayoutManager(), box = NSTextContainer(size: CGSize(width: 300, height: 10_000))
        storage.addLayoutManager(layout); layout.addTextContainer(box)
        let view = UITextView(frame: CGRect(x: 0, y: 0, width: 300, height: 400), textContainer: box)
        check("the view's storage", view.textStorage === storage, view.textStorage)
        view.text = "let a = 1\nprint(a)"
        check("text", storage.string == "let a = 1\nprint(a)" && storage.backing.string == storage.string && view.text == storage.string, storage.string)
        check("colored", red(storage) == ["let"], red(storage))
        view.selectedRange = NSRange(location: storage.length, length: 0); view.insertText("\nvar b = 2")
        check("typing", view.text.hasSuffix("var b = 2") && red(storage) == ["let", "var"], (view.text as Any, red(storage), storage.edits))
        let high = layout.usedRect(for: box).height
        storage.replaceCharacters(in: NSRange(location: 0, length: 0), with: "one\ntwo\n")
        check("laid out again", layout.usedRect(for: box).height > high + 20, (high, layout.usedRect(for: box)))
        storage.append(NSAttributedString(string: "!", attributes: [.kern: 3])); check("attributes", storage.attribute(.kern, at: storage.length - 1, effectiveRange: nil) as? Int == 3)

        // One without a class of its own
        let plain = NSTextStorage(string: "abc"), listener = Listener(); plain.delegate = listener
        plain.replaceCharacters(in: NSRange(location: 1, length: 1), with: "xyz"); plain.addAttribute(.kern, value: 2, range: NSRange(location: 0, length: 2))
        check("delegate", listener.told == ["true 1 3 2", "false 0 2 0"], listener.told); check("plain", plain.string == "axyzc" && plain.length == 5)
        let made = Box().viewProvider(for: view, location: NSTextContentStorage().documentRange.location, textContainer: nil) as? BoxProvider
        check("a view in a text", made?.parent === view && made?.view?.frame.width == 7, made as Any)
        print(failures == 0 ? "storage: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
/// A view inside a text, made with TextKit 2
final class BoxProvider: NSTextAttachmentViewProvider {
    let parent: UIView?
    override init(textAttachment: NSTextAttachment, parentView: UIView?, textLayoutManager: NSTextLayoutManager?, location: any NSTextLocation) {
        parent = parentView
        super.init(textAttachment: textAttachment, parentView: parentView, textLayoutManager: textLayoutManager, location: location)
    }
    override func loadView() { view = UIView(frame: CGRect(x: 0, y: 0, width: 7, height: 7)) }
}
final class Box: NSTextAttachment {
    override func viewProvider(for parentView: UIView?, location: any NSTextLocation, textContainer: NSTextContainer?) -> NSTextAttachmentViewProvider? {
        BoxProvider(textAttachment: self, parentView: parentView, textLayoutManager: textContainer?.textLayoutManager, location: location)
    }
}
