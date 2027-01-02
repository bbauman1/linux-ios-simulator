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
t("groups in the new text", "a1b2".replacingOccurrences(of: "([a-z])([0-9])", with: "$2$1", options: .regularExpression) == "1a2b" && "$1".replacingOccurrences(of: "1", with: "$1") == "$$1")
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
t("RegexBuilder", "a42".firstMatch(of: numbered)?.1 == "42")
// Plurals: a bundle gives a text that finds its right form when the number is put in.
let folder = NSTemporaryDirectory() + "plurals-\(getpid()).bundle"
try! FileManager.default.createDirectory(atPath: folder + "/en.lproj", withIntermediateDirectories: true)
func rule(_ type: String, _ forms: [String: String]) -> [String: String] { forms.merging(["NSStringFormatSpecTypeKey": "NSStringPluralRuleType", "NSStringFormatValueTypeKey": type]) { a, _ in a } }
try! PropertyListSerialization.data(fromPropertyList: [
  "days": ["NSStringLocalizedFormatKey": "%1$#@v1@", "v1": rule("d", ["zero": "Today", "one": "Yesterday", "other": "%1$d days ago"])],
  "in": ["NSStringLocalizedFormatKey": "%@ has %#@n@ and %.1f", "n": rule("ld", ["one": "%ld page", "other": "%ld pages"])],
] as [String: Any], format: .xml, options: 0).write(to: URL(fileURLWithPath: folder + "/en.lproj/Localizable.stringsdict"))
try! "plain = \"Plain\";".write(toFile: folder + "/en.lproj/Localizable.strings", atomically: true, encoding: .utf8)
let bundle = Bundle(path: folder)!
let days = bundle.localizedString(forKey: "days", value: "none", table: nil)
t("plural, other form: \(days)", days == "%1$d days ago")
let three = [0, 1, 5].map { String(format: days, $0) }
t("plural \(three)", three == ["Today", "Yesterday", "5 days ago"])
t("plural, localizedStringWithFormat", String.localizedStringWithFormat(days, 1) == "Yesterday" && NSString.localizedStringWithFormat(days as NSString, 0) == "Today")
let inside = bundle.localizedString(forKey: "in", value: nil, table: "")
t("plural among others \(String(format: inside, "Ann", 1, 2.5))", String(format: inside, "Ann", 1, 2.5) == "Ann has 1 page and 2.5" && String(format: inside, "Ann" as NSString, 7, 2.5) == "Ann has 7 pages and 2.5")
t("texts without plurals", bundle.localizedString(forKey: "plain", value: nil, table: nil) == "Plain" && bundle.localizedString(forKey: "lost", value: "V", table: nil) == "V" && String(format: "%d days ago", 1) == "1 days ago")
t("text from data by Objective-C's encodings", NSMutableString(data: Data("é".utf8), encoding: NSUTF8StringEncoding) == "é" && ("é" as NSString).data(using: NSISOLatin1StringEncoding) == Data([0xe9]))
let dos = String.Encoding(rawValue: UInt(CFStringConvertEncodingToNSStringEncoding(0x0400))), old = Data([0x61, 0x82])
t("older encodings", String(data: old, encoding: dos) == "a\u{e9}" && String(data: old, encoding: .windowsCP1251) == "a\u{201a}" && String(bytes: [0x82, 0xa0], encoding: .shiftJIS) == "\u{3042}" && String(data: Data(), encoding: dos) == "")
t("to an older encoding", "a\u{e9}".data(using: dos) == old && "\u{3042}".data(using: dos) == nil)
@inline(never) func namesOfCallers() -> [String] { Thread.callStackSymbols }
let first = namesOfCallers().first ?? ""
t("names in the call stack: \(first)", first.hasPrefix("0   ") && first.range(of: #"^0 +\S+ +0x[0-9a-f]{16} \S*namesOfCallers\S* \+ [0-9]+$"#, options: .regularExpression) != nil)
let moment = Date(timeIntervalSince1970: 1_700_000_000.125), iso = ISO8601DateFormatter()
func text(_ o: ISO8601DateFormatter.Options) -> String { iso.formatOptions = o; return iso.string(from: moment) }
t("ISO 8601 \(iso.string(from: moment))", iso.string(from: moment) == "2023-11-14T22:13:20Z" && iso.date(from: "2023-11-14T22:13:20Z")?.timeIntervalSince1970 == 1_700_000_000)
iso.timeZone = TimeZone(identifier: "Asia/Kolkata")
t("ISO 8601 parts", text(.withInternetDateTime) == "2023-11-15T03:43:20+05:30" && text(.withFullDate) == "2023-11-15" && text([.withInternetDateTime, .withFractionalSeconds]) == "2023-11-15T03:43:20.125+05:30"
  && text([.withYear, .withMonth, .withDay, .withTime, .withTimeZone]) == "20231115T034320+0530" && text([.withYear, .withWeekOfYear, .withDay, .withDashSeparatorInDate]) == "2023-W46-03" && (iso.copy() as! ISO8601DateFormatter).timeZone.identifier == "Asia/Kolkata")
// These gave a time zone back that they didn't hold, and it was gone for everybody
for _ in 0..<50 { autoreleasepool { let f = DateFormatter(); f.timeZone = TimeZone(identifier: "Asia/Kolkata"); _ = f.copy(); let i = ISO8601DateFormatter(); i.timeZone = f.timeZone } }
t("time zones of copied formatters", NSTimeZone(name: "Asia/Kolkata")?.secondsFromGMT == 19800)
t("parts of a date", NSCalendar(identifier: .gregorian)!.components([.year, .month], from: moment).year == 2023)
try? FileManager.default.removeItem(atPath: folder)
// Emoji in sets of characters and in searches
let smile = CharacterSet(charactersIn: "😀")
for s in ["a😀b😀c" as NSString, NSMutableString(string: "a😀b😀c")] {
  t("first emoji", s.rangeOfCharacter(from: smile) == NSRange(location: 1, length: 2)); t("last emoji", s.rangeOfCharacter(from: smile, options: .backwards) == NSRange(location: 4, length: 2))
  t("another emoji", s.rangeOfCharacter(from: CharacterSet(charactersIn: "😃")).location == NSNotFound); t("no letter", s.rangeOfCharacter(from: CharacterSet.letters.inverted) == NSRange(location: 1, length: 2))
}
t("trimmed emoji", "😀 hi 😀".trimmingCharacters(in: smile.union(.whitespaces)) == "hi" && "😃hi".trimmingCharacters(in: smile) == "😃hi")
var fewer = smile.union(.letters); fewer.remove("😀"); t("sets with emoji", !fewer.contains("😀") && fewer.contains("a") && fewer == CharacterSet.letters && fewer.inverted.contains("😀") && !smile.inverted.contains("😀"))
exit(failed ? 1 : 0)
