import Foundation
import FoundationAdditions

public enum NLTokenUnit: Int, Sendable { case word, sentence, paragraph, document }

/// Splits text by Unicode's rules. Chinese, Japanese and Thai words come from ICU's dictionaries, not Apple's.
func units(_ unit: NLTokenUnit, _ text: String, _ range: Range<String.Index>) -> [Range<String.Index>] {
    guard !text.isEmpty else { return [] }
    if unit == .document { return [text.startIndex..<text.endIndex] }
    // Units that the range only touches count too, so the search covers whole paragraphs.
    let whole = text.paragraphRange(for: range)
    var found: [Range<String.Index>] = []
    if unit == .paragraph {
        var at = whole.lowerBound
        while at < whole.upperBound { let next = text.paragraphRange(for: at..<at); found.append(next); at = next.upperBound }
    } else {
        for part in _textBreaks(text[whole], words: unit == .word) where unit == .sentence || part.kind != .between || text[part.range].unicodeScalars.contains(where: \.properties.isEmojiPresentation) {
            found.append(part.range)
        }
    }
    return found.filter { $0.upperBound > range.lowerBound && ($0.lowerBound < range.upperBound || range.isEmpty && $0.lowerBound == range.lowerBound) }
}

open class NLTokenizer: NSObject {
    public struct Attributes: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let numeric = Self(rawValue: 1), symbolic = Self(rawValue: 2), emoji = Self(rawValue: 4)
    }
    public let unit: NLTokenUnit
    open var string: String?
    public init(unit: NLTokenUnit) { self.unit = unit }
    open func setLanguage(_ language: NLLanguage) {}

    open func tokenRange(at index: String.Index) -> Range<String.Index> {
        guard let string, index < string.endIndex else { return index..<index }
        return units(unit, string, index..<string.index(after: index)).first ?? index..<string.index(after: index)
    }
    open func tokenRange(for range: Range<String.Index>) -> Range<String.Index> {
        guard let string, let first = units(unit, string, range).first, let last = units(unit, string, range).last else { return range }
        return first.lowerBound..<last.upperBound
    }
    open func tokens(for range: Range<String.Index>) -> [Range<String.Index>] { string.map { units(unit, $0, range) } ?? [] }
    open func enumerateTokens(in range: Range<String.Index>, using block: (Range<String.Index>, Attributes) -> Bool) {
        guard let string else { return }
        for token in units(unit, string, range) {
            var attributes: Attributes = []
            if unit == .word {
                if string[token].contains(where: \.isNumber) { attributes.insert(.numeric) }
                if string[token].unicodeScalars.contains(where: \.properties.isEmojiPresentation) { attributes.formUnion([.emoji, .symbolic]) }
            }
            if !block(token, attributes) { return }
        }
    }
}

public struct NLTagScheme: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let tokenType = Self("TokenType"), lexicalClass = Self("LexicalClass"), nameType = Self("NameType"), nameTypeOrLexicalClass = Self("NameTypeOrLexicalClass")
    public static let lemma = Self("Lemma"), language = Self("Language"), script = Self("Script"), sentimentScore = Self("SentimentScore")
}
public struct NLTag: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let word = Self("Word"), punctuation = Self("Punctuation"), whitespace = Self("Whitespace"), other = Self("Other"), noun = Self("Noun"), verb = Self("Verb")
    public static let adjective = Self("Adjective"), adverb = Self("Adverb"), pronoun = Self("Pronoun"), determiner = Self("Determiner"), particle = Self("Particle")
    public static let preposition = Self("Preposition"), number = Self("Number"), conjunction = Self("Conjunction"), interjection = Self("Interjection"), classifier = Self("Classifier")
    public static let idiom = Self("Idiom"), otherWord = Self("OtherWord"), sentenceTerminator = Self("SentenceTerminator"), openQuote = Self("OpenQuote"), closeQuote = Self("CloseQuote")
    public static let openParenthesis = Self("OpenParenthesis"), closeParenthesis = Self("CloseParenthesis"), wordJoiner = Self("WordJoiner"), dash = Self("Dash")
    public static let otherPunctuation = Self("OtherPunctuation"), paragraphBreak = Self("ParagraphBreak"), otherWhitespace = Self("OtherWhitespace")
    public static let personalName = Self("PersonalName"), placeName = Self("PlaceName"), organizationName = Self("OrganizationName")
}

/// Token types, language and script. The schemes that need a model of the language (word classes, names, lemmas, sentiment) give no tag.
open class NLTagger: NSObject {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let omitWords = Self(rawValue: 1), omitPunctuation = Self(rawValue: 2), omitWhitespace = Self(rawValue: 4), omitOther = Self(rawValue: 8)
        public static let joinNames = Self(rawValue: 16), joinContractions = Self(rawValue: 32)
    }
    public let tagSchemes: [NLTagScheme]
    open var string: String?
    public init(tagSchemes: [NLTagScheme]) { self.tagSchemes = tagSchemes }
    open class func availableTagSchemes(for unit: NLTokenUnit, language: NLLanguage) -> [NLTagScheme] { unit == .word ? [.tokenType, .language, .script] : unit == .sentence || unit == .paragraph ? [.language, .script, .sentimentScore] : [.language, .script] }
    open var dominantLanguage: NLLanguage? { string.flatMap(NLLanguageRecognizer.dominantLanguage) }
    open func setLanguage(_ language: NLLanguage, range: Range<String.Index>) {}

    open func enumerateTags(in range: Range<String.Index>, unit: NLTokenUnit, scheme: NLTagScheme, options: Options = [], using block: (NLTag?, Range<String.Index>) -> Bool) {
        guard let string else { return }
        for (part, type) in parts(string, range, unit) {
            if unit == .word, type == .word && options.contains(.omitWords) || type == .punctuation && options.contains(.omitPunctuation)
                || type == .whitespace && options.contains(.omitWhitespace) || type == .other && options.contains(.omitOther) { continue }
            if !block(tag(string, part, type, scheme), part) { return }
        }
    }
    open func tags(in range: Range<String.Index>, unit: NLTokenUnit, scheme: NLTagScheme, options: Options = []) -> [(NLTag?, Range<String.Index>)] {
        var result: [(NLTag?, Range<String.Index>)] = []
        enumerateTags(in: range, unit: unit, scheme: scheme, options: options) { result.append(($0, $1)); return true }
        return result
    }
    open func tag(at index: String.Index, unit: NLTokenUnit, scheme: NLTagScheme) -> (NLTag?, Range<String.Index>) {
        guard let string, index < string.endIndex, let first = parts(string, index..<string.index(after: index), unit).first else { return (nil, index..<index) }
        return (tag(string, first.0, first.1, scheme), first.0)
    }
    open func tokenRange(at index: String.Index, unit: NLTokenUnit) -> Range<String.Index> { tag(at: index, unit: unit, scheme: .tokenType).1 }

    var gazetteers: [NLTagScheme: [NLGazetteer]] = [:]
    open func setGazetteers(_ gazetteers: [NLGazetteer], for tagScheme: NLTagScheme) { self.gazetteers[tagScheme] = gazetteers }
    open func gazetteers(for tagScheme: NLTagScheme) -> [NLGazetteer] { gazetteers[tagScheme] ?? [] }
    open func setOrthography(_ orthography: NSOrthography, range: Range<String.Index>) {}
    /// All units that the range touches
    open func tokenRange(for range: Range<String.Index>, unit: NLTokenUnit) -> Range<String.Index> {
        guard let string else { return range }
        let found = parts(string, range, unit).map(\.0)
        return (found.first?.lowerBound ?? range.lowerBound)..<(found.last?.upperBound ?? range.upperBound)
    }
    /// The tag of `tag(at:unit:scheme:)`, which is sure of itself.
    open func tagHypotheses(at index: String.Index, unit: NLTokenUnit, scheme: NLTagScheme, maximumCount: Int) -> ([String: Double], Range<String.Index>) {
        let (tag, range) = tag(at: index, unit: unit, scheme: scheme)
        return (maximumCount > 0 ? tag.map { [$0.rawValue: 1] } ?? [:] : [:], range)
    }

    private func tag(_ text: String, _ part: Range<String.Index>, _ type: NLTag, _ scheme: NLTagScheme) -> NLTag? {
        if let own = gazetteers[scheme], let label = own.lazy.compactMap({ $0.label(for: String(text[part])) }).first { return NLTag(label) }
        return switch scheme {
        case .sentimentScore: NLTag(Mood.score(text[part]))
        case .tokenType: type
        case .language: NLLanguageRecognizer.dominantLanguage(for: String(text[part])).map { NLTag($0.rawValue) }
        case .script: text[part].unicodeScalars.lazy.compactMap(Script.init).first.map { NLTag($0.rawValue) }
        default: nil
        }
    }
    /// Words, and for `.word` what is between them.
    private func parts(_ text: String, _ range: Range<String.Index>, _ unit: NLTokenUnit) -> [(Range<String.Index>, NLTag)] {
        let tokens = units(unit, text, range)
        guard unit == .word else { return tokens.map { ($0, .word) } }
        var result: [(Range<String.Index>, NLTag)] = [], at = range.lowerBound
        func between(_ end: String.Index) {
            while at < end {
                let c = text[at]
                func kind(_ c: Character) -> NLTag { c.isWhitespace ? .whitespace : c.isPunctuation ? .punctuation : .other }
                var next = text.index(after: at)
                if c.isWhitespace { while next < end, text[next].isWhitespace { next = text.index(after: next) } }
                result.append((at..<next, kind(c))); at = next
            }
        }
        for token in tokens { between(token.lowerBound); result.append((token, .word)); at = max(at, token.upperBound) }
        between(range.upperBound)
        return result
    }
}
