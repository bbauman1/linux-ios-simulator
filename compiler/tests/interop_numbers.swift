import Foundation
import ObjectiveC.runtime

// Decimal numbers from text and back, and text whose encoding nobody knows.
nonisolated(unsafe) var failures = 0
func same<T: Equatable>(_ got: T, _ expected: T, _ what: String, line: Int = #line) { if got == expected { print("ok \(what)") } else { failures += 1; print("FAIL \(what): got \(got), expected \(expected) (line \(line))") } }
func text(_ s: String?) -> String { NSDecimalNumber(string: s).stringValue }

same(["1.5e3", "2E-2", "-0.07", " +4", "000.500", ".5", "5.", "-0", "12abc"].map(text), ["1500", "0.02", "-0.07", "4", "0.5", "0.5", "5", "0", "12"], "numbers")
same([nil, "", "-", "abc12", "1e200", "1e99999999999"].map(text), Array(repeating: "NaN", count: 6), "not numbers")
same(text("12345678901234567890123456789012345678.5"), "12345678901234567890123456789012345679", "38 digits, rounded")
same(text(String(repeating: "9", count: 500)), "NaN", "far too long"); same(text(String(repeating: "9", count: 60)), "1" + String(repeating: "0", count: 60), "rounded up")
same(text("0." + String(repeating: "1", count: 90)), "0." + String(repeating: "1", count: 38), "a long fraction")
same(text("1e30"), "1" + String(repeating: "0", count: 30), "no exponent"); same(text("1e-140"), "0", "too small")
same(NSDecimalNumber(string: "1,5", locale: Locale(identifier: "de_DE")).stringValue, "1.5", "a locale")
same(NSDecimalNumber(string: "1,5", locale: [NSLocale.Key.decimalSeparator: ","]).doubleValue, 1.5, "a separator")
same(NSDecimalNumber(string: "0.1").adding(NSDecimalNumber(string: "0.2")), NSDecimalNumber(string: "0.3"), "a sum")

func guess(_ data: Data, _ options: [StringEncodingDetectionOptionsKey: Any]? = nil) -> (UInt, String?) {
  var made: NSString?, lossy: ObjCBool = true
  let e = NSString.stringEncoding(for: data, encodingOptions: options, convertedString: &made, usedLossyConversion: &lossy); return (e, lossy.boolValue ? "lossy" : made as String?)
}
var g = guess(Data("Grüße".utf8)); same(g.0, String.Encoding.utf8.rawValue, "UTF-8"); same(g.1, "Grüße", "its text")
g = guess(Data([0x47, 0x72, 0xfc, 0xdf, 0x65])); same(g.0, String.Encoding.windowsCP1252.rawValue, "Windows"); same(g.1, "Grüße", "its text")
g = guess("Grüße".data(using: .utf16)!); same(g.0, String.Encoding.utf16.rawValue, "a byte-order mark"); same(g.1, "Grüße", "its text")
g = guess("plain".data(using: .utf16LittleEndian)!); same(g.1, "plain", "UTF-16 without a mark")
g = guess(Data([0xcf, 0xf0, 0xe8]), [.suggestedEncodingsKey: [String.Encoding.windowsCP1251.rawValue], .useOnlySuggestedEncodingsKey: true]); same(g.1, "При", "as suggested")
g = guess(Data([0xff, 0xff]), [.suggestedEncodingsKey: [String.Encoding.utf8.rawValue], .useOnlySuggestedEncodingsKey: true, .allowLossyKey: false]); same(g.0, 0, "nothing fits")
same(String(cString: class_getName(NSObject.self)), "NSObject", "ObjectiveC.runtime")
same(NSStringFromSelector(#selector(NSObject.description)) + NSDate.description(), "descriptionNSDate", "a class describes itself")
same(URLProtectionSpace(host: "h", port: 1, protocol: nil, realm: nil, authenticationMethod: nil).protocol == nil, true, "a space without a protocol")
exit(failures == 0 ? 0 : 1)
