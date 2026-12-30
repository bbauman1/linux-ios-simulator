import Foundation
import FoundationAdditions

@main struct Tests {
  static func main() throws {
    let text = "Hello, big world. It's me!\nSecond line"
    func all(_ options: NSString.EnumerationOptions) -> [String] { var out: [String] = []; text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: options) { part, _, _, _ in out.append(part!) }; return out }
    same(all(.byWords), ["Hello", "big", "world", "It's", "me", "Second", "line"], "words"); same(all([.byWords, .reverse]).first, "line", "backwards"); same(all(.byLines), ["Hello, big world. It's me!", "Second line"], "lines"); same(all(.bySentences).count, 3, "sentences"); same(all(.byComposedCharacterSequences).count, text.count, "characters")
    var wholes: [String] = [], count = 0; text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { part, _, whole, stop in check(part == nil, "no text"); wholes.append(String(text[whole])); count += 1; stop = count == 2 }; same(wholes, ["Hello, ", "big "], "with what follows, and stopped")
    let old = "👋 Zwei Wörter" as NSString; var ranges: [NSRange] = []; old.enumerateSubstrings(in: NSRange(location: 0, length: old.length), options: .byWords) { _, range, _, _ in ranges.append(range) }; same(ranges, [NSRange(location: 3, length: 4), NSRange(location: 8, length: 6)], "NSString")
    let values = try URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]); check((values.volumeAvailableCapacityForImportantUsage ?? 0) > 0, "room")
    same(UINT64_MAX, .max, "a limit")
    finish("Substring")
  }
}
