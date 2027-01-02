import Foundation

/// Words that follow a number, as in `^[\(count) song](inflect: true)`. English only: other languages keep the word as it is.
public enum _Inflection {
  /// Puts the marked words into the right form and takes the marks away. `number` gives the text that a character stands for,
  /// for callers that keep values out of the text.
  public static func resolve(_ text: String, locale: Locale = .current, number: (Character) -> String? = { _ in nil }) -> String {
    guard text.contains("^[") else { return text }
    var result = "", rest = Substring(text)
    // By hand, because a chart asks for its words again in every picture, and a regular expression is compiled each time.
    while let start = rest.firstRange(of: "^[") {
      guard let middle = rest[start.upperBound...].firstIndex(of: "]"), let end = rest[middle...].firstIndex(of: ")"), rest[middle...].hasPrefix("](") else {
        result += rest[..<start.upperBound]; rest = rest[start.upperBound...]
        continue
      }
      let phrase = String(rest[start.upperBound..<middle]), changes = rest[middle..<end].filter { !$0.isWhitespace }.contains("inflect:true") && (locale.language.languageCode?.identifier ?? "en") == "en"
      result += rest[..<start.lowerBound] + (changes ? inflect(phrase, number) : phrase)
      rest = rest[rest.index(after: end)...]
    }
    return result + rest
  }

  private static func inflect(_ phrase: String, _ number: (Character) -> String?) -> String {
    var words = phrase.components(separatedBy: " ")
    guard let place = words.firstIndex(where: { count($0, number) != nil }), let count = count(words[place], number) else { return phrase }
    // The noun is the last word, or the one before "of" and the like, as in "3 pieces of cake".
    let links: Set = ["of", "in", "on", "at", "for", "from", "with", "to", "by", "and", "or"]
    let end = words[(place + 1)...].firstIndex { links.contains($0.lowercased()) } ?? words.endIndex
    guard end > place + 1, let noun = words[(place + 1)..<end].lastIndex(where: { $0.contains(where: \.isLetter) }) else { return phrase }
    let word = words[noun], letters = word.prefix { $0.isLetter || $0 == "-" || $0 == "'" }
    words[noun] = (count == 1 ? singular(String(letters)) : plural(String(letters))) + word.dropFirst(letters.count)
    return words.joined(separator: " ")
  }
  private static func count(_ word: String, _ number: (Character) -> String?) -> Double? {
    let text = word.count == 1 ? number(word.first!) ?? word : word
    return Double(text.replacingOccurrences(of: ",", with: ""))
  }

  private static let irregular = ["person": "people", "child": "children", "man": "men", "woman": "women", "foot": "feet", "tooth": "teeth", "goose": "geese", "mouse": "mice",
                                  "leaf": "leaves", "life": "lives", "shelf": "shelves", "half": "halves", "knife": "knives", "wolf": "wolves", "loaf": "loaves", "wife": "wives",
                                  "potato": "potatoes", "tomato": "tomatoes", "hero": "heroes", "echo": "echoes", "quiz": "quizzes", "is": "are", "was": "were", "has": "have",
                                  "analysis": "analyses", "basis": "bases", "crisis": "crises", "bus": "buses", "movie": "movies", "cookie": "cookies", "tie": "ties", "pie": "pies", "axis": "axes"]
  private static let unchanging: Set = ["sheep", "fish", "series", "species", "deer", "aircraft", "news", "music", "information", "equipment"]
  private static let singulars = Dictionary(irregular.map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
  private static func like(_ word: String, _ new: String) -> String {
    word.count > 1 && word == word.uppercased() ? new.uppercased() : word.first?.isUppercase == true ? new.prefix(1).uppercased() + new.dropFirst() : new
  }
  static func plural(_ word: String) -> String {
    let lower = word.lowercased()
    if unchanging.contains(lower) || singulars[lower] != nil { return word }
    if let known = irregular[lower] { return like(word, known) }
    if lower.hasSuffix("s"), !lower.hasSuffix("ss"), !lower.hasSuffix("us"), !lower.hasSuffix("is") { return word }   // already plural
    let capitals = word.count > 1 && word == word.uppercased()
    func adding(_ end: String, dropping: Int = 0) -> String { word.dropLast(dropping) + (capitals ? end.uppercased() : end) }
    if lower.hasSuffix("y"), let before = lower.dropLast().last, !"aeiou".contains(before) { return adding("ies", dropping: 1) }
    if ["s", "x", "z", "ch", "sh"].contains(where: lower.hasSuffix) { return adding("es") }
    return adding("s")
  }
  static func singular(_ word: String) -> String {
    let lower = word.lowercased()
    if unchanging.contains(lower) || irregular[lower] != nil { return word }
    if let known = singulars[lower] { return like(word, known) }
    if lower.hasSuffix("ies"), lower.count > 4 { return word.dropLast(3) + (word == word.uppercased() ? "Y" : "y") }
    if ["sses", "xes", "ches", "shes", "zzes"].contains(where: lower.hasSuffix) { return String(word.dropLast(2)) }
    if lower.hasSuffix("s"), !lower.hasSuffix("ss"), !lower.hasSuffix("us"), !lower.hasSuffix("is") { return String(word.dropLast()) }
    return word
  }
}
