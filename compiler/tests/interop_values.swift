// Swift's Data, Date, URL and other value types, crossing to Foundation's classes and back.
import Foundation

nonisolated(unsafe) var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failures += 1 } }

/// Sends a value through Objective-C storage, so that a real object is made.
func trip<T: Equatable>(_ v: T, as type: AnyClass) -> Bool {
  let array = NSArray(array: [v])
  guard (array.object(at: 0) as AnyObject).isKind(of: type) else { print("     stored as \(Swift.type(of: array.object(at: 0)))"); return false }
  return (array.object(at: 0) as? T) == v && (array as? [T]) == [v]
}
struct Song: Codable, Equatable { var id: UUID; var title: String; var url: URL?; var added: Date; var cover: Data; var tags: [String: Int] }
final class Model: NSObject { @objc dynamic var when = Date(timeIntervalSince1970: 0); @objc var file: URL? }

final class Listener: NSObject { var names: [String] = []; @objc func heard(_ n: Notification) { names.append(n.name.rawValue) } }

struct Plain: Hashable { var n: Int }
struct Wide: Hashable { var v: SIMD4<Float>, s: String }
@main struct Main {
  static func main() throws {
    let data = Data([1, 2, 3, 0, 255])
    check(trip(data, as: NSData.self), "Data"); check(trip(Data(), as: NSData.self), "empty Data")
    check((data as NSData).length == 5 && ((data as NSData) as Data) == data, "Data with as")
    // A library keeps what it observes this way: key paths are Swift objects, which can't be copied
    let paths: [AnyKeyPath: Int] = [\Model.when: 1, \Model.file: 2]
    check(NSArray(array: [paths]).object(at: 0) as? [AnyKeyPath: Int] == paths, "key paths as keys")
    check("héllo".data(using: .utf8)?.count == 6, "String.data(using:)")
    check(String(data: Data("ok".utf8), encoding: .utf8) == "ok", "String(data:encoding:)")
    let date = Date(timeIntervalSince1970: 1_700_000_000.25)
    check(trip(date, as: NSDate.self), "Date")
    check(date.addingTimeInterval(1).compare(date) == .orderedDescending, "comparing dates gives ComparisonResult")
    check(("a" as NSString).compare("b") == ComparisonResult.orderedAscending, "Objective-C gives the same ComparisonResult")
    let url = URL(string: "https://example.com/a%20b/c.png?q=1#f")!
    check(trip(url, as: NSURL.self), "URL"); check((url as NSURL).host == "example.com", "NSURL reads the host")
    let rel = URL(string: "x/y", relativeTo: URL(string: "https://example.com/z/")!)!
    check((rel as NSURL as URL).absoluteString == "https://example.com/z/x/y", "relative URL")
    check(trip(URL(fileURLWithPath: "/tmp/a b"), as: NSURL.self), "file URL")
    check(trip(UUID(), as: NSUUID.self), "UUID")
    check(trip(IndexPath(indexes: [1, 2, 3]), as: NSIndexPath.self) && trip(IndexPath(), as: NSIndexPath.self), "IndexPath")
    check(trip(Locale(identifier: "de_DE"), as: NSLocale.self), "Locale")
    check(trip(TimeZone(identifier: "Europe/Paris")!, as: NSTimeZone.self), "TimeZone")
    check(trip(TimeZone(secondsFromGMT: 19800)!, as: NSTimeZone.self), "fixed offset TimeZone")
    check(trip(DateComponents(year: 2026, month: 12, day: 29), as: NSDateComponents.self), "DateComponents")
    check(trip(DateInterval(start: date, duration: 60), as: NSDateInterval.self), "DateInterval")
    check(trip(URLQueryItem(name: "a", value: nil), as: NSURLQueryItem.self), "URLQueryItem")
    check(trip(URLComponents(string: "https://a.b/c?d=e")!, as: NSURLComponents.self), "URLComponents")
    var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "America/New_York")!; cal.firstWeekday = 2
    let back = (cal as NSCalendar) as Calendar
    check(back.identifier == .gregorian && back.timeZone == cal.timeZone && back.firstWeekday == 2, "Calendar")
    let c = cal.dateComponents([.year, .month, .day, .hour], from: date)
    check(c.year == 2023 && c.month == 11 && c.day == 14 && c.hour == 17, "Calendar components")

    let song = Song(id: UUID(), title: "Ünï", url: url, added: date, cover: data, tags: ["x": 1])
    check(try JSONDecoder().decode(Song.self, from: JSONEncoder().encode(song)) == song, "JSON encoder and decoder")
    check(try PropertyListDecoder().decode(Song.self, from: PropertyListEncoder().encode(song)) == song, "property list encoder and decoder")
    let json = try JSONSerialization.jsonObject(with: Data(#"{"a":[1,2.5,true,null]}"#.utf8)) as? [String: Any]
    check((json?["a"] as? [Any])?.count == 4, "JSONSerialization with Data")

    let m = Model(); m.file = url
    m.setValue(date, forKey: "when")
    check(m.when == date && m.value(forKey: "file") as? URL == url, "key-value coding with Date and URL")
    let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "UTC"); f.dateFormat = "yyyy-MM-dd HH:mm"
    check(f.string(from: date) == "2023-11-14 22:13" && f.date(from: "2023-11-14 22:13") != nil, "DateFormatter")
    let path = NSTemporaryDirectory() + "/values-\(UUID().uuidString)", file = URL(fileURLWithPath: path)
    try data.write(to: file)
    check(try FileManager.default.fileExists(atPath: path) && Data(contentsOf: file) == data, "Data to a file and back")
    try FileManager.default.removeItem(at: file)
    check(!FileManager.default.fileExists(atPath: path), "FileManager.removeItem(at:)")
    do { _ = try Data(contentsOf: file); check(false, "missing file throws") } catch { check(true, "missing file throws") }
    let d = UserDefaults.standard; d.set(date, forKey: "t"); d.set(data, forKey: "d")
    check(d.object(forKey: "t") as? Date == date && d.data(forKey: "d") == data, "UserDefaults")
    let name = Notification.Name("ping"); nonisolated(unsafe) var got: [Int] = []
    let token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { n in got.append(n.userInfo?["n"] as? Int ?? -1) }
    let l = Listener(); NotificationCenter.default.addObserver(l, selector: #selector(Listener.heard(_:)), name: name, object: nil)
    NotificationCenter.default.post(name: name, object: nil, userInfo: ["n": 5])
    NotificationCenter.default.removeObserver(token); NotificationCenter.default.post(Notification(name: name, userInfo: ["n": 6]))
    check(got == [5] && l.names == ["ping", "ping"], "NotificationCenter with a block and with a selector")
    let re = try NSRegularExpression(pattern: "b+", options: [.caseInsensitive])
    check(re.firstMatch(in: "aBBc", options: [], range: NSRange(location: 0, length: 4))?.range.length == 2, "NSRegularExpression with options")
    check(!FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).isEmpty, "FileManager.urls(for:in:)")
    var mutex = pthread_mutex_t(); check(pthread_mutex_init(&mutex, nil) == 0, "the C library comes with Foundation")
    let mixed = NSDictionary(objects: [1, 2, 3, 4], forKeys: ["s" as NSString, 7 as NSNumber, true as NSNumber, url as NSURL]) as? [AnyHashable: Any]
    check(mixed?["s"] as? Int == 1 && mixed?[7] as? Int == 2 && mixed?[true] as? Int == 3 && mixed?[url] as? Int == 4, "Objective-C keys match Swift values")
    var last = 0
    for i in 0..<500 {  // Values with no Objective-C class of their own go in a box, which counts its references like any object.
      let boxes = ["a": Plain(n: i), "b": Plain(n: 2)] as NSDictionary, list = NSMutableArray()
      list.add(Plain(n: i)); list.add(Wide(v: .one, s: "longer than fits inside a string value")); list.removeObject(at: 0)
      if (list[0] as? Wide)?.v == .one, NSSet(array: [Plain(n: 1), Plain(n: 1), Plain(n: 2)]).count == 2 { last = (boxes["a"] as? Plain)?.n ?? -1 }
    }
    check(last == 499, "plain Swift structs in Objective-C collections")
    let bytes = Data([9, 1, 2, 3, 1, 2])[1...]
    check(bytes.range(of: Data([1, 2])) == 1..<3 && bytes.range(of: Data([1, 2]), options: .backwards) == 4..<6 && bytes.range(of: Data([9])) == nil
      && bytes.range(of: Data([1, 2]), in: 2..<6) == 4..<6, "Data.range(of:)")
    check(FileHandle(forUpdatingAtPath: "/no/such/file") == nil, "FileHandle for a missing file is nil")
    func written(_ value: Any, _ options: JSONSerialization.WritingOptions = []) -> String? {
      (try? JSONSerialization.data(withJSONObject: value, options: options)).map { String(decoding: $0, as: UTF8.self) }
    }
    check(written(["b": [1, 2.5, true, NSNull()], "a": "é/\"\n", "c": [String: Int]()] as [String: Any], .sortedKeys) == #"{"a":"é\/\"\n","b":[1,2.5,true,null],"c":{}}"#, "JSON text")
    check(written(["a": 0.1, "b": ["x/y"]] as [String: Any], [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]) == "{\n  \"a\" : 0.1,\n  \"b\" : [\n    \"x/y\"\n  ]\n}", "JSON for people")
    check(written([NSObject()]) == nil && written([Double.nan]) == nil && !JSONSerialization.isValidJSONObject(["a": [Date()]]) && JSONSerialization.isValidJSONObject([1]), "JSON refuses what it can't write")
    let weak = NSMapTable<NSString, NSObject>(keyOptions: .strongMemory, valueOptions: [.weakMemory, .objectPointerPersonality])
    let held = NSObject(); weak.setObject(held, forKey: "held"); autoreleasepool { weak.setObject(NSObject(), forKey: "gone") }
    check(weak.object(forKey: "held") === held && weak.object(forKey: "gone") == nil, "NSMapTable with weak values")
    let handler = NSDecimalNumberHandler(roundingMode: .bankers, scale: 1, raiseOnExactness: false, raiseOnOverflow: false, raiseOnUnderflow: false, raiseOnDivideByZero: false)
    check(NSDecimalNumber(string: "1.25").rounding(accordingToBehavior: handler).stringValue == "1.2", "NSDecimalNumber rounding")
    check(ProcessInfo.processInfo.operatingSystemVersion.majorVersion == 18 && !ProcessInfo.processInfo.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: 18, minorVersion: 1, patchVersion: 0)), "iOS version")
    NSLog("logged %@ and %d, 100%%", "text", 3); NSLog("logged \(held === held) %")
    var files = rlimit(); check(getrlimit(RLIMIT_NOFILE, &files) == 0 && files.rlim_cur > 0, "getrlimit")
    check(ProcessInfo.processInfo.processorCount > 0, "ProcessInfo")
    print(failures, "failures"); exit(failures == 0 ? 0 : 1)
  }
}
