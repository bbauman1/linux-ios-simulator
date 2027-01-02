import Foundation
import FoundationAdditions

@main struct Tests {
  static func main() throws {
    let text = "Hello, big world. It's me!\nSecond line"
    func all(_ options: NSString.EnumerationOptions) -> [String] { var out: [String] = []; text.enumerateSubstrings(in: text.startIndex..<text.endIndex, options: options) { part, _, _, _ in out.append(part!) }; return out }
    same(all(.byWords), ["Hello", "big", "world", "It's", "me", "Second", "line"], "words"); same(all([.byWords, .reverse]).first, "line", "backwards"); same(all(.byLines), ["Hello, big world. It's me!", "Second line"], "lines"); same(all(.bySentences).count, 3, "sentences"); same(all(.byComposedCharacterSequences).count, text.count, "characters")
    var wholes: [String] = [], count = 0; text.enumerateSubstrings(in: text.startIndex..., options: [.byWords, .substringNotRequired]) { part, _, whole, stop in check(part == nil, "no text"); wholes.append(String(text[whole])); count += 1; stop = count == 2 }; same(wholes, ["Hello, ", "big "], "with what follows, and stopped")
    let old = "👋 Zwei Wörter" as NSString; var ranges: [NSRange] = []; old.enumerateSubstrings(in: NSRange(location: 0, length: old.length), options: .byWords) { _, range, _, _ in ranges.append(range) }; same(ranges, [NSRange(location: 3, length: 4), NSRange(location: 8, length: 6)], "NSString")
    let changed = NSMutableString(string: old); changed.append("!")
    precondition(changed as String == "👋 Zwei Wörter!" && NSString(string: old) == old && NSString(string: "a") == "a")
    let values = try URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]); check((values.volumeAvailableCapacityForImportantUsage ?? 0) > 0, "room")
    same(UINT64_MAX, .max, "a limit")
    // Which encoding is it?
    func read(_ bytes: [UInt8], _ options: [StringEncodingDetectionOptionsKey: Any]? = nil) -> (UInt, String?, Bool) {
      var text: NSString?, lossy = ObjCBool(false); let e = NSString.stringEncoding(for: Data(bytes), encodingOptions: options, convertedString: &text, usedLossyConversion: &lossy); return (e, text.map { $0 as String }, lossy.boolValue)
    }
    var r = read(Array("grün".utf8), [.suggestedEncodingsKey: [String.Encoding.utf8.rawValue], .likelyLanguageKey: "en"]); same(r.0, String.Encoding.utf8.rawValue, "UTF-8"); same(r.1, "grün", "its text")
    r = read([0xEF, 0xBB, 0xBF, 0x61]); same(r.1, "a", "no mark in the text"); r = read([0xFF, 0xFE, 0x61, 0]); same(r.0, String.Encoding.utf16.rawValue, "UTF-16"); same(r.1, "a", "UTF-16 text")
    r = read([0x67, 0x72, 0xFC, 0x6E]); same(r.0, String.Encoding.windowsCP1252.rawValue, "Windows"); same(r.1, "grün", "Windows text"); same(r.2, false, "nothing lost")
    r = read([0x61, 0xFF], [.suggestedEncodingsKey: [String.Encoding.utf8.rawValue], .useOnlySuggestedEncodingsKey: true, .lossySubstitutionKey: "?"]); same(r.1, "a?", "something lost"); same(r.2, true, "and says so")
    r = read([0x61, 0xFF], [.suggestedEncodingsKey: [String.Encoding.utf8.rawValue], .useOnlySuggestedEncodingsKey: true, .allowLossyKey: false]); same(r.0, 0, "none fits"); same(r.1, nil, "no text")
    finish("Substring")
  }
}
