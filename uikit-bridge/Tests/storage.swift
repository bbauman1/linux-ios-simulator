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
final class Keeper {
    weak var editor: UITextView?
    init(_ e: UITextView) { editor = e }
    var _textStorage: NSTextStorage? { editor?.textStorage }
    var mainTextStorage: NSTextStorage { editor!.textStorage }
    var whole: NSAttributedString? { if editor == nil { return nil }; return _textStorage }
    var sure: NSAttributedString { return mainTextStorage }
    var same: NSTextStorage? { return _textStorage }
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
        // Attributes put right, in Foundation's class and in the storage
        let picture = Picture(data: Data([1, 2, 3]), ofType: "public.data"), style = NSMutableParagraphStyle(); style.firstLineHeadIndent = 7
        style.lineBreakStrategy = [.pushOut, NSParagraphStyle.LineBreakStrategy.hangulWordPriority]
        let mixed = NSMutableAttributedString(string: "x\u{FFFC}y\nsecond", attributes: [.attachment: picture]); mixed.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: 1))
        let stored = NSTextStorage(attributedString: mixed)
        mixed.fixAttributes(in: NSRange(location: 0, length: mixed.length)); stored.fixAttributes(in: NSRange(location: 0, length: stored.length))
        func fixed(_ name: NSAttributedString.Key, _ at: (Int) -> Any?) -> [Int] { (0..<10).filter { at($0) != nil } }
        for (n, s) in [("text", mixed), ("storage", stored.attributedSubstring(from: NSRange(location: 0, length: stored.length)))] {
            check("attachments of the \(n)", fixed(.attachment) { s.attribute(.attachment, at: $0, effectiveRange: nil) } == [1], s)
            check("styles of the \(n)", fixed(.paragraphStyle) { s.attribute(.paragraphStyle, at: $0, effectiveRange: nil) } == [0, 1, 2, 3], s)
        }
        // An attachment of an app's own class in an archive
        picture.bounds = CGRect(x: 1, y: -2, width: 30, height: 40)
        let archive = try? NSKeyedArchiver.archivedData(withRootObject: picture, requiringSecureCoding: true)
        let back = archive.flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: Picture.self, from: $0) }
        check("an archived attachment", back?.contents == Data([1, 2, 3]) && back?.fileType == "public.data" && back?.bounds == picture.bounds, back as Any)
        // A formatted text in an archive, as editors save it
        style.tabStops = [NSTextTab(textAlignment: .center, location: 50)]; style.textLists = [NSTextList(markerFormat: .disc, options: [], startingItemNumber: 3)]
        let shadow = NSShadow(); shadow.shadowOffset = CGSize(width: 2, height: 3); shadow.shadowBlurRadius = 4; shadow.shadowColor = UIColor.red
        let look: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 20), .foregroundColor: UIColor.blue, .paragraphStyle: style, .shadow: shadow, .underlineStyle: 1]
        let formatted = NSMutableAttributedString(string: "formatted", attributes: look); formatted.append(NSAttributedString(string: " and plain", attributes: [.paragraphStyle: NSParagraphStyle.default]))
        do {
            let saved = try NSKeyedArchiver.archivedData(withRootObject: formatted, requiringSecureCoding: false)
            let text = try NSKeyedUnarchiver.unarchivedObject(ofClass: NSAttributedString.self, from: saved)
            let a = text?.attributes(at: 0, effectiveRange: nil) ?? [:]
            check("a formatted text in an archive", text?.string == formatted.string && (a[.font] as? UIFont) == .boldSystemFont(ofSize: 20) && (a[.foregroundColor] as? UIColor) == .blue && (a[.underlineStyle] as? Int) == 1, a)
            check("its paragraph style", (a[.paragraphStyle] as? NSParagraphStyle) == style && (a[.shadow] as? NSShadow)?.shadowBlurRadius == 4, (a[.paragraphStyle] as Any, style))
            check("a plain style", (text?.attribute(.paragraphStyle, at: 12, effectiveRange: nil) as? NSParagraphStyle) == .default)
        } catch { check("a formatted text in an archive", false, error) }
        // The storage as an attributed string that apps change, as text editors do
        let editor = UITextView(); editor.text = "abc def"
        let live = editor.writer!, all = { NSRange(location: 0, length: live.length) }
        live.addAttribute(.kern, value: 2, range: NSRange(location: 0, length: 3)); live.append(NSAttributedString(string: "!"))
        check("changed through a live text", editor.text == "abc def!" && editor.textStorage.attribute(.kern, at: 2, effectiveRange: nil) as? Int == 2, editor.text as Any)
        editor.textStorage.replaceCharacters(in: NSRange(location: 0, length: 1), with: "XY"); live.mutableString.append("?")
        live.mutableString.replaceOccurrences(of: "def", with: "DEF", range: all())
        check("a live text follows", live.string == "XYbc DEF!?" && editor.text == live.string && live.length == 10, (live.string, editor.text as Any))
        check("copies of a live text", NSAttributedString(attributedString: live).string == live.string && live == NSAttributedString(attributedString: editor.writer!) && (live.copy() as? NSAttributedString)?.length == 10)
        var kerns: [NSRange] = []; live.enumerateAttribute(.kern, in: all()) { v, r, _ in if v != nil { kerns.append(r) } }
        check("attributes of a live text", kerns.map(\.length).reduce(0, +) == 4, kerns)
        func count(_ s: NSAttributedString) -> Int { s.length }
        func isSame(_ s: NSTextStorage) -> Bool { s === editor.textStorage }
        func isStorage(_ s: Any) -> Bool { s is NSTextStorage }
        check("a storage that is passed on", count(editor.textStorage) == 10 && isSame(editor.textStorage) && isStorage(editor.textStorage))
        let maybe: UITextView? = editor, text: NSAttributedString? = maybe?.textStorage
        check("a storage that may be missing", text?.string == live.string && maybe?.textStorage === editor.textStorage)
        let keeper = Keeper(editor)
        check("a storage under another name", keeper.whole?.string == live.string && keeper.sure.string == live.string && keeper.same === editor.textStorage)
        check("compared", editor.textStorage.isEqual(to: NSAttributedString(attributedString: live)) && !editor.textStorage.isEqual(to: NSAttributedString(string: "x")))
        let label = UILabel(); label.attributedText = editor.textStorage; check("a storage that is assigned", label.text == live.string)
        let own: NSMutableAttributedString = storage.asText; own.append(NSAttributedString(string: "\nlet z = 0"))
        check("a live text of a storage of its own class", storage.string.hasSuffix("let z = 0") && own.string == storage.string && own.attribute(.foregroundColor, at: own.length - 9, effectiveRange: nil) as? UIColor == .red, own)
        let kept = NSTextStorage(string: "kept")
        check("key", CacheKey(width: 1, attributedText: kept) == CacheKey(width: 1, attributedText: NSAttributedString(string: "kept")))
        func hide(_ r: NSRange, in text: NSMutableAttributedString) { text.addAttribute(.kern, value: 9, range: r) }
        func restyle(_ storage: NSTextStorage) { hide(NSRange(location: 1, length: 1), in: storage) }
        restyle(editor.textStorage); check("a parameter that is passed on", editor.textStorage.attribute(.kern, at: 1, effectiveRange: nil) as? Int == 9)
        let file = FileWrapper(regularFileWithContents: Data("hi".utf8)); file.preferredFilename = "a.txt"
        let attached = NSTextAttachment(fileWrapper: file); attached.contents.map { check("the file of an attachment", $0.count == 2 && attached.fileWrapper?.preferredFilename == "a.txt") }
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
/// As RichTextKit has it
final class Picture: NSTextAttachment {
    override init(data contentData: Data?, ofType uti: String?) { super.init(data: contentData, ofType: uti) }
    required init?(coder: NSCoder) { super.init(coder: coder) }
    override class var supportsSecureCoding: Bool { true }
}
/// As RichTextKit and others have them
extension UITextView { var writer: NSMutableAttributedString? { textStorage } }
extension Highlighter { var asText: NSMutableAttributedString { let textStorage: NSTextStorage = self; return textStorage } }
/// As StyledTextKit has it
struct CacheKey: Hashable { let width: CGFloat, attributedText: NSAttributedString }
