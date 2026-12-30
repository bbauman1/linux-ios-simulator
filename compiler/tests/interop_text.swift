// Walking through texts, and characters that nobody sees.
import Foundation
import RegexBuilder
nonisolated(unsafe) var failed = false
func t(_ s: String, _ r: Bool) { print(r ? "ok  " : "FAIL", s); if !r { failed = true } }
let e = "a👨‍👩‍👧e\u{301}z" as NSString
var parts: [String] = []
e.enumerateSubstrings(in: NSRange(location: 0, length: e.length), options: .byComposedCharacterSequences) { s, _, _, _ in parts.append(s ?? "") }
t("composed characters \(parts)", parts.count == 4)
parts = []; ("one\ntwo\n" as NSString).enumerateSubstrings(in: NSRange(location: 0, length: 8), options: []) { s, _, _, _ in parts.append(s ?? "") }
t("lines \(parts)", parts == ["one", "two"])
parts = []; ("Hi there, you" as NSString).enumerateSubstrings(in: NSRange(location: 0, length: 13), options: .byWords) { s, _, _, _ in parts.append(s ?? "") }
t("words \(parts)", parts == ["Hi", "there", "you"])
t("invisible \(("a\u{200B}b" as NSString).replacingOccurrences(of: "\u{200B}", with: ""))", ("a\u{200B}b" as NSString).replacingOccurrences(of: "\u{200B}", with: "") == "ab")
t("invisible, String", "a\u{200E}b\u{FEFF}".replacingOccurrences(of: "\u{200E}", with: "").replacingOccurrences(of: "\u{FEFF}", with: "") == "ab")
let m = NSMutableArray(array: [1, 2, 3]); var n = 0; for x in m { n += (x as! Int) }; t("mutable array", n == 6)
m.removeAllObjects(); for _ in m { n += 1 }; t("emptied", n == 6)
for c in ["\u{200E}", "\u{FEFF}", "\u{200B}", "\u{200D}", "\u{FE0F}"] {
  let s = "a\(c)b", code = String(c.unicodeScalars.first!.value, radix: 16)
  t("U+\(code) is found and removed", s.replacingOccurrences(of: c, with: "") == "ab" && s.replacingOccurrences(of: c, with: "", options: .literal) == "ab")
  t("U+\(code) keeps its place", (c as NSString).length == 1 && ("\(c)ab" as NSString).length == 3 && (s as NSString).length == 3)
}
t("a mark at the start of characters", NSString(characters: [0xFEFF, 0x61], length: 2).length == 2)
parts = []; e.enumerateSubstrings(in: NSRange(location: 0, length: e.length), options: [.byComposedCharacterSequences, .reverse]) { s, _, _, _ in parts.append(s ?? "") }
t("backwards \(parts)", parts == ["z", "e\u{301}", "👨‍👩‍👧", "a"])
let numbered = Regex { "a"; Capture { OneOrMore(.digit) } }
check("a42".firstMatch(of: numbered)?.1 == "42", "RegexBuilder")
exit(failed ? 1 : 0)
