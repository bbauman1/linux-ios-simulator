import Foundation
import FoundationAdditions

@main struct LinguisticTaggerTests {
  static let text = "Hi, big world. Bye!"
  static func main() {
    findsWordsPunctuationAndSpaces()
    meaningsAreMissingWithoutLanguageModels()
    finish("NSLinguisticTagger")
  }

  static func findsWordsPunctuationAndSpaces() {
    let tagger = NSLinguisticTagger(tagSchemes: [.tokenType, .lexicalClass], options: 0)
    tagger.string = text
    let all = NSRange(location: 0, length: text.utf16.count)
    var words: [String] = [], sentences: Set<Int> = []
    tagger.enumerateTags(in: all, scheme: .tokenType, options: [.omitWhitespace, .omitPunctuation]) { tag, part, sentence, _ in
      check(tag == .word, "tagger")
      words.append((text as NSString).substring(with: part)); sentences.insert(sentence.location)
    }
    check(words == ["Hi", "big", "world", "Bye"], "tagger")
    check(sentences == [0, 15], "tagger")
    var first: [NSLinguisticTag?] = []
    tagger.enumerateTags(in: all, unit: .word, scheme: .tokenType) { tag, _, stop in first.append(tag); if first.count == 3 { stop.pointee = true } }
    check(first == [.word, .punctuation, .whitespace], "tagger")
  }

  static func meaningsAreMissingWithoutLanguageModels() {
    let tagger = NSLinguisticTagger(tagSchemes: [.lexicalClass], options: 0)
    check(tagger.tag(at: 0, unit: .word, scheme: .tokenType) == nil, "tagger")
    tagger.string = text
    var part = NSRange()
    check(tagger.tag(at: 5, unit: .word, scheme: .lexicalClass, tokenRange: &part) == nil, "tagger")
    check(part == NSRange(location: 4, length: 3), "tagger")
    check(!NSLinguisticTagger.availableTagSchemes(forLanguage: "en").contains(.lexicalClass), "tagger")
  }
}
