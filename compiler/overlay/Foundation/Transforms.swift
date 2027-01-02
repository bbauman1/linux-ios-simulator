import CoreFoundation
import Glibc

// Text in another script or form. The names are ICU's, and any other of its names works too.

public struct StringTransform: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let latinToKatakana = Self("Latin-Katakana"), latinToHiragana = Self("Latin-Hiragana"), latinToHangul = Self("Latin-Hangul"), latinToArabic = Self("Latin-Arabic"), latinToHebrew = Self("Latin-Hebrew")
  public static let latinToThai = Self("Latin-Thai"), latinToCyrillic = Self("Latin-Cyrillic"), latinToGreek = Self("Latin-Greek"), toLatin = Self("Any-Latin"), mandarinToLatin = Self("Han-Latin")
  public static let hiraganaToKatakana = Self("Hiragana-Katakana"), fullwidthToHalfwidth = Self("Fullwidth-Halfwidth"), toXMLHex = Self("Any-Hex/XML"), toUnicodeName = Self("Any-Name")
  public static let stripCombiningMarks = Self("NFD; [:nonspacing mark:]Remove; NFC"), stripDiacritics = Self("NFD; [:Diacritic:]Remove; NFC")
}
@_silgen_name("sim_transform") private func transform(_ name: UnsafePointer<UInt16>, _ nameLength: Int32, _ reverse: Int32, _ text: UnsafePointer<UInt16>, _ length: Int32, _ newLength: UnsafeMutablePointer<Int32>) -> UnsafeMutablePointer<UInt16>?

extension String {
  func _transformed(_ name: String, reverse: Bool) -> String? {
    var length: Int32 = 0; let id = Array(name.utf16), text = Array(utf16)
    guard let made = transform(id, Int32(id.count), reverse ? 1 : 0, text, Int32(text.count), &length) else { return nil }
    defer { free(made) }
    return String(decoding: UnsafeBufferPointer(start: made, count: Int(length)), as: UTF16.self)
  }
}
extension StringProtocol {
  /// Nil if there is no such transform, or no way back from it.
  public func applyingTransform(_ transform: StringTransform, reverse: Bool) -> String? { String(self)._transformed(transform.rawValue, reverse: reverse) }
}
extension NSString {
  public func applyingTransform(_ transform: StringTransform, reverse: Bool) -> String? { (self as String)._transformed(transform.rawValue, reverse: reverse) }
}
extension NSMutableString {
  @discardableResult public func applyTransform(_ transform: StringTransform, reverse: Bool, range: NSRange, updatedRange: NSRangePointer?) -> Bool {
    guard let new = substring(with: range)._transformed(transform.rawValue, reverse: reverse) else { return false }
    replaceCharacters(in: range, with: new); updatedRange?.pointee = NSRange(location: range.location, length: new.utf16.count); return true
  }
}
extension NSString {
  /// Apple's Swift also copies an NSString.
  @nonobjc @_disfavoredOverload public convenience init(string: NSString) { self.init(string: string as String) }
}
