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
// A class that adds the method it inherits gets one of its own. Changing that leaves its parent alone. This is how most swizzling libraries work.
class Upper: NSObject { @objc dynamic func n() -> Int { 1 } }
class Lower: Upper {}
let method = class_getInstanceMethod(Lower.self, #selector(Upper.n))!
_ = [Upper().n(), Lower().n()]; same(class_addMethod(Lower.self, #selector(Upper.n), method_getImplementation(method), method_getTypeEncoding(method)), true, "a method of its own")
method_setImplementation(class_getInstanceMethod(Lower.self, #selector(Upper.n))!, imp_implementationWithBlock({ _ in 11 } as @convention(block) (AnyObject) -> Int))
same([Upper().n(), Lower().n()], [1, 11], "the parent keeps its own")
// Sets written as lists, also those that change
let some: NSMutableSet = [1, 2], row: NSMutableOrderedSet = [1], plain: NSSet = ["a", "b", "a"], ordered: NSOrderedSet = [3, 1, 3]; some.add(3); row.add(2)
same([some.count, row.count, plain.count, ordered.count], [3, 2, 2, 2], "sets from lists"); same([some.contains(3), some.contains(1)], [true, true], "and what is in them")
// Predicates with ones' complement, and the script of a language
same([NSPredicate(format: "~age == -8"), NSPredicate(format: "~(age & 3) + 1 == -3")].map { $0.evaluate(with: ["age": 7]) }, [true, true], "ones' complement")
same(["zh-Hant_HK", "zh_Hant_HK", "de-CH", "sr-Latn_RS"].map { NSLocale(localeIdentifier: $0).languageIdentifier }, ["zh-Hant", "zh-Hant", "de", "sr-Latn"], "languages with their script")
// Sizes of files and memory, as stock Swift writes them
func sizes(_ style: ByteCountFormatter.CountStyle, _ all: [Int64]) -> [String] { all.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: style) } }
same(sizes(.file, [0, 1, 999, 1500, 2500, 999_999, 2_500_000, 3_440_000, 1_234_567_890, -2_500_000]), ["Zero KB", "1 byte", "999 bytes", "2 KB", "2 KB", "1,000 KB", "2.5 MB", "3.4 MB", "1.23 GB", "-2.5 MB"], "sizes of files")
same(sizes(.memory, [1000, 1536, 1_048_576, 5_368_709_120]), ["1,000 bytes", "2 KB", "1 MB", "5 GB"], "sizes in memory")
let bytes = ByteCountFormatter(); bytes.zeroPadsFractionDigits = true; same(bytes.string(fromByteCount: 3_000_000), "3.0 MB", "a zero behind the point")
bytes.includesActualByteCount = true; same(bytes.string(fromByteCount: 1_500_000), "1.5 MB (1,500,000 bytes)", "and all bytes")
bytes.includesUnit = false; bytes.includesActualByteCount = false; same(bytes.string(fromByteCount: 1_500_000), "1.5", "only the number"); bytes.allowedUnits = .useGB; same(bytes.string(fromByteCount: 1_500_000), "0.00", "one unit")
// A download's own words
let loading = Progress(totalUnitCount: 3_000_000); loading.completedUnitCount = 1_000_000; same([loading.localizedDescription, loading.localizedAdditionalDescription], ["33% completed", "1,000,000 of 3,000,000"], "any progress")
loading.kind = .file; loading.fileOperationKind = .downloading; loading.fileURL = URL(fileURLWithPath: "/a/Notes.txt"); loading.throughput = 250_000; loading.estimatedTimeRemaining = 75
same([loading.localizedDescription, loading.localizedAdditionalDescription], ["Downloading “Notes.txt”…", "1.0 MB of 3.0 MB (250 KB/s) — About 1 minute, 15 seconds remaining"], "a file"); loading.localizedDescription = "Almost"; same(loading.localizedDescription, "Almost", "the app's words")
exit(failures == 0 ? 0 : 1)
