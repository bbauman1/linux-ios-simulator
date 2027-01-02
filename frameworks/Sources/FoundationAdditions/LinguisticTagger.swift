import Foundation

public struct NSLinguisticTagScheme: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let tokenType = Self("TokenType"), lexicalClass = Self("LexicalClass"), nameType = Self("NameType")
  public static let nameTypeOrLexicalClass = Self("NameTypeOrLexicalClass"), lemma = Self("Lemma"), language = Self("Language"), script = Self("Script")
}
public struct NSLinguisticTag: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let word = Self("Word"), punctuation = Self("Punctuation"), whitespace = Self("Whitespace"), other = Self("Other")
  public static let noun = Self("Noun"), verb = Self("Verb"), adjective = Self("Adjective"), adverb = Self("Adverb"), pronoun = Self("Pronoun")
  public static let determiner = Self("Determiner"), particle = Self("Particle"), preposition = Self("Preposition"), number = Self("Number")
  public static let conjunction = Self("Conjunction"), interjection = Self("Interjection"), classifier = Self("Classifier"), idiom = Self("Idiom")
  public static let otherWord = Self("OtherWord"), sentenceTerminator = Self("SentenceTerminator"), openQuote = Self("OpenQuote"), closeQuote = Self("CloseQuote")
  public static let openParenthesis = Self("OpenParenthesis"), closeParenthesis = Self("CloseParenthesis"), wordJoiner = Self("WordJoiner")
  public static let dash = Self("Dash"), otherPunctuation = Self("OtherPunctuation"), paragraphBreak = Self("ParagraphBreak"), otherWhitespace = Self("OtherWhitespace")
  public static let personalName = Self("PersonalName"), placeName = Self("PlaceName"), organizationName = Self("OrganizationName")
}
public enum NSLinguisticTaggerUnit: Int, Sendable { case word, sentence, paragraph, document }

/// The older way to take text apart. It finds words, punctuation and spaces. What a word means (its class, its basic form, names)
/// needs Apple's language models, so those tags are missing, as they are on iOS for a language without a model.
open class NSLinguisticTagger: NSObject {
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let omitWords = Self(rawValue: 1), omitPunctuation = Self(rawValue: 2), omitWhitespace = Self(rawValue: 4), omitOther = Self(rawValue: 8), joinNames = Self(rawValue: 16)
  }
  public let tagSchemes: [NSLinguisticTagScheme]
  open var string: String?
  public init(tagSchemes: [NSLinguisticTagScheme], options: Int) { self.tagSchemes = tagSchemes }

  open class func availableTagSchemes(forLanguage language: String) -> [NSLinguisticTagScheme] { [.tokenType, .language, .script] }
  open class func availableTagSchemes(for unit: NSLinguisticTaggerUnit, language: String) -> [NSLinguisticTagScheme] { unit == .word ? [.tokenType, .language, .script] : [.language, .script] }
  /// As NaturalLanguage finds it. That framework is opened only when somebody asks.
  open class func dominantLanguage(for string: String) -> String? {
    guard let library = dlopen("libswiftNaturalLanguage.so", RTLD_NOW) ?? dlopen("libNaturalLanguage.so", RTLD_NOW), let find = dlsym(library, "sim_dominant_language"),
          let name = unsafeBitCast(find, to: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?).self)(string) else { return nil }
    defer { free(name) }
    return String(cString: name)
  }
  open var dominantLanguage: String? { string.flatMap(Self.dominantLanguage) }
  open func setOrthography(_ orthography: NSOrthography?, range: NSRange) {}
  open func stringEdited(in newRange: NSRange, changeInLength delta: Int) {}

  open func enumerateTags(in range: NSRange, unit: NSLinguisticTaggerUnit, scheme: NSLinguisticTagScheme, options: Options = [], using block: (NSLinguisticTag?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    for (part, type) in parts(unit) where NSIntersectionRange(part, range).length > 0 {
      if unit == .word, let type, type == .word && options.contains(.omitWords) || type == .punctuation && options.contains(.omitPunctuation)
        || type == .whitespace && options.contains(.omitWhitespace) || type == .other && options.contains(.omitOther) { continue }
      block(scheme == .tokenType ? type : nil, part, &stop)
      if stop.boolValue { return }
    }
  }
  open func enumerateTags(in range: NSRange, scheme: NSLinguisticTagScheme, options: Options = [], using block: (NSLinguisticTag?, NSRange, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    let sentences = parts(.sentence).map(\.0)
    enumerateTags(in: range, unit: .word, scheme: scheme, options: options) { tag, part, stop in
      block(tag, part, sentences.first { NSLocationInRange(part.location, $0) } ?? part, stop)
    }
  }
  /// A part without a tag has an empty one here, because the list can't have gaps.
  open func tags(in range: NSRange, unit: NSLinguisticTaggerUnit, scheme: NSLinguisticTagScheme, options: Options = [], tokenRanges: UnsafeMutablePointer<NSArray?>? = nil) -> [NSLinguisticTag] {
    var tags: [NSLinguisticTag] = [], ranges: [NSValue] = []
    enumerateTags(in: range, unit: unit, scheme: scheme, options: options) { tag, part, _ in tags.append(tag ?? NSLinguisticTag("")); ranges.append(NSValue(range: part)) }
    tokenRanges?.pointee = ranges as NSArray
    return tags
  }
  open func tag(at index: Int, unit: NSLinguisticTaggerUnit, scheme: NSLinguisticTagScheme, tokenRange: UnsafeMutablePointer<NSRange>? = nil) -> NSLinguisticTag? {
    guard let (part, type) = parts(unit).first(where: { NSLocationInRange(index, $0.0) }) else { return nil }
    tokenRange?.pointee = part
    return scheme == .tokenType ? type : nil
  }
  /// The form from before iOS 11, always about words.
  open func tag(at charIndex: Int, scheme: NSLinguisticTagScheme, tokenRange: UnsafeMutablePointer<NSRange>?, sentenceRange: UnsafeMutablePointer<NSRange>?) -> NSLinguisticTag? {
    var word = NSRange(location: charIndex, length: 0); let tag = tag(at: charIndex, unit: .word, scheme: scheme, tokenRange: &word)
    tokenRange?.pointee = word; sentenceRange?.pointee = self.sentenceRange(for: word); return tag
  }
  open func tokenRange(at index: Int, unit: NSLinguisticTaggerUnit) -> NSRange { parts(unit).first { NSLocationInRange(index, $0.0) }?.0 ?? NSRange(location: NSNotFound, length: 0) }
  open func sentenceRange(for range: NSRange) -> NSRange {
    parts(.sentence).map(\.0).filter { NSIntersectionRange($0, range).length > 0 }.reduce(range) { NSUnionRange($0, $1) }
  }

  private func parts(_ unit: NSLinguisticTaggerUnit) -> [(NSRange, NSLinguisticTag?)] {
    guard let string, !string.isEmpty else { return [] }
    switch unit {
    case .word:
      return _textBreaks(string[...], words: true).flatMap { part -> [(NSRange, NSLinguisticTag?)] in
        guard part.kind == .between else { return [(NSRange(part.range, in: string), .word)] }
        return string[part.range].indices.map { at in
          let character = string[at], type: NSLinguisticTag = character.isWhitespace ? .whitespace : character.isPunctuation ? .punctuation : .other
          return (NSRange(at..<string.index(after: at), in: string), type)
        }
      }
    case .sentence: return _textBreaks(string[...], words: false).map { (NSRange($0.range, in: string), nil) }
    case .paragraph:
      var result: [(NSRange, NSLinguisticTag?)] = [], at = string.startIndex
      while at < string.endIndex { let range = string.paragraphRange(for: at..<at); result.append((NSRange(range, in: string), nil)); at = range.upperBound }
      return result
    case .document: return [(NSRange(string.startIndex..., in: string), nil)]
    }
  }
}
