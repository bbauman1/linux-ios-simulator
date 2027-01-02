// Braille: letters, digits, punctuation and capitals in uncontracted English braille (UEB grade 1), both ways, and a map of
// raised dots. Apple has tables for many languages and contracted braille; here there is one table.
import CoreGraphics
import Foundation

open class AXBrailleTable: NSObject, @unchecked Sendable {
  static let english = "com.apple.scrod.braille.table.duxbury.eng-ueb-g1"
  public let identifier: String
  open var localizedName: String { "English (Unified), Uncontracted" }
  open var providerIdentifier: String { "tapsim" }
  open var localizedProviderName: String { "tapsim" }
  open var language: Locale.Language { Locale.Language(identifier: "en") }
  open var locales: Set<Locale> { AXBrailleTable.supportedLocales() }
  open var isEightDot: Bool { false }
  public init?(identifier: String) { guard identifier == AXBrailleTable.english else { return nil }; self.identifier = identifier }
  open override func isEqual(_ object: Any?) -> Bool { (object as? AXBrailleTable)?.identifier == identifier }
  open override var hash: Int { identifier.hashValue }
  public static func supportedLocales() -> Set<Locale> { Set(["en", "en_US", "en_GB", "en_CA", "en_AU"].map(Locale.init(identifier:))) }
  public static func defaultTable(for locale: Locale) -> AXBrailleTable? { locale.language.languageCode?.identifier == "en" ? AXBrailleTable(identifier: english) : nil }
  public static func tables(for locale: Locale) -> Set<AXBrailleTable> { defaultTable(for: locale).map { [$0] } ?? [] }
  public static func languageAgnosticTables() -> Set<AXBrailleTable> { [] }
}

open class AXBrailleTranslationResult: NSObject, @unchecked Sendable {
  public let resultString: String
  private let sources: [String.Index]
  init(_ parts: [(String, String.Index)]) { resultString = parts.map(\.0).joined(); sources = parts.flatMap { part in part.0.map { _ in part.1 } } }
  /// Where in the text the character of the result comes from.
  open func inputIndex(forResultIndex index: String.Index) -> String.Index? {
    guard index >= resultString.startIndex, index < resultString.endIndex else { return nil }
    let place = resultString.distance(from: resultString.startIndex, to: index); return place < sources.count ? sources[place] : nil
  }
}

open class AXBrailleTranslator: NSObject, @unchecked Sendable {
  public init(brailleTable: AXBrailleTable) {}
  private static let letters: [Character: Character] = Dictionary(uniqueKeysWithValues: zip("abcdefghijklmnopqrstuvwxyz", "⠁⠃⠉⠙⠑⠋⠛⠓⠊⠚⠅⠇⠍⠝⠕⠏⠟⠗⠎⠞⠥⠧⠺⠭⠽⠵"))
  private static let digits: [Character: Character] = Dictionary(uniqueKeysWithValues: zip("1234567890", "⠁⠃⠉⠙⠑⠋⠛⠓⠊⠚"))
  private static let marks: [Character: String] = [" ": "⠀", ",": "⠂", ";": "⠆", ":": "⠒", ".": "⠲", "!": "⠖", "?": "⠦", "'": "⠄", "’": "⠄", "-": "⠤", "(": "⠐⠣", ")": "⠐⠜", "/": "⠸⠌", "\"": "⠠⠶", "@": "⠈⠁", "&": "⠈⠯", "+": "⠐⠖", "=": "⠐⠶", "%": "⠨⠴", "$": "⠈⠎", "*": "⠐⠔", "#": "⠸⠹"]
  private static let backLetters = Dictionary(uniqueKeysWithValues: letters.map { ($1, $0) })
  private static let backDigits = Dictionary(uniqueKeysWithValues: digits.map { ($1, $0) })
  private static let backMarks = Dictionary(marks.filter { $0.key != "’" }.map { ($1, $0) }, uniquingKeysWith: { a, _ in a })

  open func translatePrintText(_ text: String) -> AXBrailleTranslationResult {
    var parts: [(String, String.Index)] = [], number = false, capitals = false, index = text.startIndex
    while index < text.endIndex {
      let it = text[index], lower = Character(it.lowercased())
      if let digit = Self.digits[it] { parts.append(((number ? "" : "⠼") + String(digit), index)); number = true; capitals = false }
      else if let letter = Self.letters[lower] {
        var before = number && "abcdefghij".contains(it) ? "⠰" : ""   // Otherwise a to j after a digit read as digits.
        if it.isUppercase {
          if !capitals {
            let word = text[index...].prefix { $0.isLetter && $0.isUppercase }.count, after = text.index(index, offsetBy: word)
            // Two signs make a whole word capital; a small letter after them would need an end sign, so then each letter gets its own.
            if word > 1, after == text.endIndex || !text[after].isLetter { before += "⠠⠠"; capitals = true } else { before += "⠠" }
          }
        } else { capitals = false }
        parts.append((before + String(letter), index)); number = false
      } else {
        capitals = false; if number, it != ".", it != "," { number = false }
        parts.append((Self.marks[it] ?? String(it), index))
      }
      index = text.index(after: index)
    }
    return AXBrailleTranslationResult(parts)
  }
  open func backTranslateBraille(_ braille: String) -> AXBrailleTranslationResult {
    var parts: [(String, String.Index)] = [], number = false, one = false, word = false, index = braille.startIndex
    while index < braille.endIndex {
      let it = braille[index], next = braille.index(after: index), following: Character? = next < braille.endIndex ? braille[next] : nil
      if let following, let mark = Self.backMarks[String([it, following])] { parts.append((String(mark), index)); index = braille.index(after: next); number = false; word = false; continue }
      switch it {
      case "⠼": number = true
      case "⠰": number = false
      case "⠠": if one { word = true; one = false } else { one = true }
      default:
        if number, let digit = Self.backDigits[it] { parts.append((String(digit), index)) }
        else if let letter = Self.backLetters[it] { number = false; parts.append((one || word ? letter.uppercased() : String(letter), index)); one = false }
        else { if it != "⠲", it != "⠂" { number = false }; word = false; one = false; parts.append((String(Self.backMarks[String(it)] ?? it), index)) }
      }
      index = next
    }
    return AXBrailleTranslationResult(parts)
  }
}

/// A picture made of pins. An app fills it; a braille display would show it.
open class AXBrailleMap: NSObject, NSCopying, @unchecked Sendable {
  public let dimensions: CGSize
  private var pins: [Float]
  init(_ size: CGSize) { dimensions = size; pins = Array(repeating: 0, count: Int(size.width) * Int(size.height)) }
  public convenience init(_dimensions size: CGSize) { self.init(size) }
  private func place(_ point: CGPoint) -> Int? { point.x >= 0 && point.y >= 0 && point.x < dimensions.width && point.y < dimensions.height ? Int(point.y) * Int(dimensions.width) + Int(point.x) : nil }
  open func setHeight(_ status: Float, at point: CGPoint) { if let place = place(point) { pins[place] = min(max(status, 0), 1) } }
  open func height(at point: CGPoint) -> Float { place(point).map { pins[$0] } ?? 0 }
  /// Dark parts of the picture are raised.
  open func present(_ image: CGImage) {
    let width = Int(dimensions.width), height = Int(dimensions.height); guard width > 0, height > 0 else { return }
    var gray = [UInt8](repeating: 255, count: width * height)
    gray.withUnsafeMutableBytes { bytes in
      guard let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return }
      context.setFillColor(gray: 1, alpha: 1); context.fill([CGRect(x: 0, y: 0, width: width, height: height)]); context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    }
    pins = gray.map { 1 - Float($0) / 255 }
  }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = AXBrailleMap(dimensions); copy.pins = pins; return copy }
}
