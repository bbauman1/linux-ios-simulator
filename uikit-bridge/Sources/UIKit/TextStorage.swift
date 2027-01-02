// NSTextStorage is an NSMutableAttributedString for Apple. Swift's own Foundation has that class for itself here, so this
// gives the storage the same members. Where an app passes or returns it as one, the rewriter
// puts _simText around it, which makes a LiveText.
import SimObjC

private func range(_ r: NSRange) -> SORange { SORange(a: r.location, b: r.length) }
private func dictionary(_ a: [NSAttributedString.Key: Any]) -> _P { _dict(a, { _ns($0.rawValue) }, { _any($0) ?? so_null() }) }
extension NSTextStorage {
    public convenience init(string: String, attributes: [NSAttributedString.Key: Any]? = nil) {
        self.init()
        setAttributedString(NSAttributedString(string: string, attributes: attributes))
    }
    public convenience init(attributedString: NSAttributedString) { self.init(); setAttributedString(attributedString) }
    public var length: Int { so_attributed_length(_o) }
    public func isEqual(to other: NSAttributedString) -> Bool { attributedSubstring(from: NSRange(location: 0, length: length)).isEqual(to: other) }
    private var whole: NSRange { NSRange(location: 0, length: length) }
    public func attributedSubstring(from r: NSRange) -> NSAttributedString { _attributed(_o).attributedSubstring(from: r) }
    public func attribute(_ name: NSAttributedString.Key, at location: Int, effectiveRange: UnsafeMutablePointer<NSRange>?) -> Any? { attributes(at: location, effectiveRange: effectiveRange)[name] }
    public func enumerateAttributes(in r: NSRange, options: NSAttributedString.EnumerationOptions = [], using block: ([NSAttributedString.Key: Any], NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        _attributed(_o).enumerateAttributes(in: r, options: options, using: block)
    }
    public func enumerateAttribute(_ name: NSAttributedString.Key, in r: NSRange, options: NSAttributedString.EnumerationOptions = [], using block: (Any?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        _attributed(_o).enumerateAttribute(name, in: r, options: options, using: block)
    }
    public func isEqual(to other: NSAttributedString) -> Bool { _attributed(_o).isEqual(to: other) }
    public func beginEditing() { so_attributed_editing(_o, 1) }
    public func endEditing() { so_attributed_editing(_o, 0) }
    public func setAttributedString(_ s: NSAttributedString) { so_attributed_replace_attributed(_o, range(whole), _ns(s)) }
    public func append(_ s: NSAttributedString) { so_attributed_replace_attributed(_o, SORange(a: length, b: 0), _ns(s)) }
    public func insert(_ s: NSAttributedString, at location: Int) { so_attributed_replace_attributed(_o, SORange(a: location, b: 0), _ns(s)) }
    public func deleteCharacters(in r: NSRange) { so_attributed_replace(_o, range(r), _ns("")) }
    public func replaceCharacters(in r: NSRange, with s: NSAttributedString) { so_attributed_replace_attributed(_o, range(r), _ns(s)) }
    public func addAttributes(_ a: [NSAttributedString.Key: Any], range r: NSRange) { so_attributed_add(_o, dictionary(a), range(r)) }
    public func addAttribute(_ name: NSAttributedString.Key, value: Any, range r: NSRange) { addAttributes([name: value], range: r) }
    public func removeAttribute(_ name: NSAttributedString.Key, range r: NSRange) { so_attributed_remove(_o, _ns(name.rawValue), range(r)) }
}
/// The text of a storage, as Foundation's own class: changes to it change the storage. It reads the text again when the storage has another length.
private final class StorageText: NSMutableString {
    private var storage: NSTextStorage!, text = NSString()
    init(_ storage: NSTextStorage) { super.init(capacity: 0); self.storage = storage; read() }
    required init?(coder: NSCoder) { super.init(capacity: 0) }
    required init(capacity: Int) { super.init(capacity: capacity) }
    required init(string: String) { super.init(capacity: 0) }
    required init(characters: UnsafePointer<unichar>, length: Int) { super.init(capacity: 0) }
    required init(unicodeScalarLiteral value: StaticString) { super.init(capacity: 0) }
    required init(extendedGraphemeClusterLiteral value: StaticString) { super.init(capacity: 0) }
    required init(stringLiteral value: StaticString) { super.init(capacity: 0) }
    private func read() { text = _attributed(storage._o).string as NSString }
    private func fresh() -> NSString { if storage != nil, text.length != storage.length { read() }; return text }
    override var length: Int { fresh().length }
    override func character(at index: Int) -> unichar { fresh().character(at: index) }
    override func replaceCharacters(in r: NSRange, with s: String) { so_attributed_replace(storage._o, SORange(a: r.location, b: r.length), _ns(s)); read() }
}
extension NSTextStorage { public var mutableString: NSMutableString { StorageText(self) } }


/// As UITextExtras.m does it for Objective-C: a paragraph has the style of its first character, and an attachment belongs to its own character.
private protocol Fixable: AnyObject {
    var string: String { get }
    var length: Int { get }
    func attribute(_ name: NSAttributedString.Key, at location: Int, effectiveRange: UnsafeMutablePointer<NSRange>?) -> Any?
    func addAttribute(_ name: NSAttributedString.Key, value: Any, range: NSRange)
    func removeAttribute(_ name: NSAttributedString.Key, range: NSRange)
}
extension NSMutableAttributedString: Fixable {
    public func fixAttributes(in range: NSRange) { fix(self, range) }
}
extension NSTextStorage: Fixable {
    public func fixAttributes(in range: NSRange) { fix(self, range) }
}
private func fix(_ s: some Fixable, _ range: NSRange) {
    precondition(range.location >= 0 && range.upperBound <= s.length, "\(range) is outside a text of \(s.length)")
    let text = s.string as NSString
    var i = range.location
    while i < range.upperBound {
        let paragraph = text.paragraphRange(for: NSRange(location: i, length: 0))
        guard paragraph.length > 0 else { break }
        let style = s.attribute(.paragraphStyle, at: paragraph.location, effectiveRange: nil) as? NSParagraphStyle
        var at = paragraph.location, same = true
        while at < paragraph.upperBound, same {
            var run = NSRange()
            same = s.attribute(.paragraphStyle, at: at, effectiveRange: &run) as? NSParagraphStyle == style
            at = max(run.upperBound, at + 1)
        }
        if !same {
            if let style { s.addAttribute(.paragraphStyle, value: style, range: paragraph) } else { s.removeAttribute(.paragraphStyle, range: paragraph) }
        }
        i = paragraph.upperBound
    }
    i = range.location
    while i < range.upperBound {
        var run = NSRange()
        let attachment = s.attribute(.attachment, at: i, effectiveRange: &run)
        let end = min(max(run.upperBound, i + 1), range.upperBound)
        if attachment != nil { for c in i..<end where text.character(at: c) != 0xFFFC { s.removeAttribute(.attachment, range: NSRange(location: c, length: 1)) } }
        i = end
    }
}

/// A storage as Foundation's class. What an app changes here changes the storage, and what changes the storage shows here.
///
/// Foundation reads other attributed strings past their methods, so this also keeps a copy in Foundation's own way.
private final class LiveText: NSMutableAttributedString, @unchecked Sendable {
    let storage: NSTextStorage
    private var seen = SORange(a: -1, b: 0), isInside = false
    private lazy var text = LiveString(self)

    init(_ storage: NSTextStorage) { self.storage = storage; super.init(string: ""); update() }
    required init?(coder: NSCoder) { nil }

    private func update() {
        let now = so_storage_edits(storage._o)
        guard now.a != seen.a, !isInside else { return }
        seen = now; inside { super.setAttributedString(_attributed(storage._o)) }
    }
    private func inside(_ body: () -> Void) { isInside = true; body(); isInside = false }
    /// Changes the storage, then the copy: in the same way, or as a whole if a delegate or the storage's own class changed more.
    private func change(_ there: () -> Void, _ here: () -> Void) {
        if isInside { return here() }
        update()
        there()
        let now = so_storage_edits(storage._o)
        if type(of: storage) == NSTextStorage.self, now.b == seen.b { seen = now; inside(here) } else { update() }
    }
    private func read<T>(_ body: () -> T) -> T { update(); return body() }

    override var string: String { read { super.string } }
    override var length: Int { read { super.length } }
    override var mutableString: NSMutableString { text }
    override func attributes(at i: Int, effectiveRange r: NSRangePointer?) -> [NSAttributedString.Key: Any] { read { super.attributes(at: i, effectiveRange: r) } }
    override func attributes(at i: Int, longestEffectiveRange r: NSRangePointer?, in limit: NSRange) -> [NSAttributedString.Key: Any] { read { super.attributes(at: i, longestEffectiveRange: r, in: limit) } }
    override func attribute(_ name: NSAttributedString.Key, at i: Int, effectiveRange r: NSRangePointer?) -> Any? { read { super.attribute(name, at: i, effectiveRange: r) } }
    override func attribute(_ name: NSAttributedString.Key, at i: Int, longestEffectiveRange r: NSRangePointer?, in limit: NSRange) -> Any? { read { super.attribute(name, at: i, longestEffectiveRange: r, in: limit) } }
    override func attributedSubstring(from r: NSRange) -> NSAttributedString { read { super.attributedSubstring(from: r) } }
    override func isEqual(to other: NSAttributedString) -> Bool { read { super.isEqual(to: other) } }
    override func isEqual(_ other: Any?) -> Bool { read { super.isEqual(other) } }
    override func copy(with zone: NSZone? = nil) -> Any { read { NSAttributedString(attributedString: self) } }
    override func mutableCopy(with zone: NSZone? = nil) -> Any { read { NSMutableAttributedString(attributedString: self) } }
    override func enumerateAttributes(in r: NSRange, options: NSAttributedString.EnumerationOptions = [], using block: ([NSAttributedString.Key: Any], NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        read { super.enumerateAttributes(in: r, options: options, using: block) }
    }
    override func enumerateAttribute(_ name: NSAttributedString.Key, in r: NSRange, options: NSAttributedString.EnumerationOptions = [], using block: (Any?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        read { super.enumerateAttribute(name, in: r, options: options, using: block) }
    }

    override func replaceCharacters(in r: NSRange, with s: String) { change({ storage.replaceCharacters(in: r, with: s) }, { super.replaceCharacters(in: r, with: s) }) }
    override func replaceCharacters(in r: NSRange, with s: NSAttributedString) { change({ storage.replaceCharacters(in: r, with: s) }, { super.replaceCharacters(in: r, with: s) }) }
    override func setAttributes(_ a: [NSAttributedString.Key: Any]?, range: NSRange) { change({ storage.setAttributes(a, range: range) }, { super.setAttributes(a, range: range) }) }
    override func addAttribute(_ name: NSAttributedString.Key, value: Any, range: NSRange) { change({ storage.addAttribute(name, value: value, range: range) }, { super.addAttribute(name, value: value, range: range) }) }
    override func addAttributes(_ a: [NSAttributedString.Key: Any] = [:], range: NSRange) { change({ storage.addAttributes(a, range: range) }, { super.addAttributes(a, range: range) }) }
    override func removeAttribute(_ name: NSAttributedString.Key, range: NSRange) { change({ storage.removeAttribute(name, range: range) }, { super.removeAttribute(name, range: range) }) }
    override func insert(_ s: NSAttributedString, at i: Int) { change({ storage.insert(s, at: i) }, { super.insert(s, at: i) }) }
    override func append(_ s: NSAttributedString) { change({ storage.append(s) }, { super.append(s) }) }
    override func deleteCharacters(in r: NSRange) { change({ storage.deleteCharacters(in: r) }, { super.deleteCharacters(in: r) }) }
    override func setAttributedString(_ s: NSAttributedString) { change({ storage.setAttributedString(s) }, { super.setAttributedString(s) }) }
    override func beginEditing() { storage.beginEditing() }
    override func endEditing() { storage.endEditing(); update() }
}
private final class LiveString: NSMutableString {
    private unowned let owner: LiveText
    init(_ owner: LiveText) { self.owner = owner; super.init(capacity: 0) }
    required init(capacity: Int) { fatalError() }
    required init?(coder: NSCoder) { nil }
    required init(stringLiteral value: StaticString) { fatalError() }
    required init(unicodeScalarLiteral value: StaticString) { fatalError() }
    required init(extendedGraphemeClusterLiteral value: StaticString) { fatalError() }
    required init(string: String) { fatalError() }
    required init(characters: UnsafePointer<unichar>, length: Int) { fatalError() }
    override var length: Int { owner.length }
    override func character(at i: Int) -> unichar { (owner.string as NSString).character(at: i) }
    override func replaceCharacters(in range: NSRange, with s: String) { owner.replaceCharacters(in: range, with: s) }
}

/// The rewriter puts this around a `textStorage` that an app returns, assigns or passes on. It changes something only where
/// the other side wants an attributed string.
public func _simText<T>(_ value: T) -> T { value }
@_disfavoredOverload public func _simText(_ value: NSTextStorage) -> NSMutableAttributedString { LiveText(value) }
@_disfavoredOverload public func _simText<S: NSTextStorage>(_ value: S?) -> NSMutableAttributedString? { value.map { LiveText($0) } }
public func _simTextIfAny<T>(_ value: T) -> T { value }
@_disfavoredOverload public func _simTextIfAny(_ value: NSTextStorage?) -> NSMutableAttributedString? { value.map(LiveText.init) }
