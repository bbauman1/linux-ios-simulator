// NSTextStorage is an NSMutableAttributedString for Apple. Swift's own Foundation has that class for itself here, so this
// gives the storage the same members. It can't be passed as an NSAttributedString: use attributedSubstring(from:) for that.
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
    private var whole: NSRange { NSRange(location: 0, length: length) }
    public func attributedSubstring(from r: NSRange) -> NSAttributedString { _attributed(_o).attributedSubstring(from: r) }
    public func attribute(_ name: NSAttributedString.Key, at location: Int, effectiveRange: UnsafeMutablePointer<NSRange>?) -> Any? { attributes(at: location, effectiveRange: effectiveRange)[name] }
    public func enumerateAttributes(in r: NSRange, options: NSAttributedString.EnumerationOptions = [], using block: ([NSAttributedString.Key: Any], NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        _attributed(_o).enumerateAttributes(in: r, options: options, using: block)
    }
    public func enumerateAttribute(_ name: NSAttributedString.Key, in r: NSRange, options: NSAttributedString.EnumerationOptions = [], using block: (Any?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
        _attributed(_o).enumerateAttribute(name, in: r, options: options, using: block)
    }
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
