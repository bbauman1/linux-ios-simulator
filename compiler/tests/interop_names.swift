// Operation queues, cookies, scanners, bookmarks and settings: names that GNUstep lacked, or that worked in another way.
import Foundation
import Dispatch
nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failed += 1 } }

// Operation queues
let queue = OperationQueue(); queue.maxConcurrentOperationCount = 4
nonisolated(unsafe) var order: [String] = []
let lock = NSLock()
func note(_ s: String) { lock.lock(); order.append(s); lock.unlock() }
for i in 0..<6 { queue.addOperation { usleep(20_000); note("a\(i)") } }
queue.addBarrierBlock { note("barrier") }
for i in 0..<6 { queue.addOperation { note("b\(i)") } }
queue.waitUntilAllOperationsAreFinished()
check(order.count == 13 && order.firstIndex(of: "barrier") == 6, "barrier waits, and is waited for: \(order)")
order = []; let serial = OperationQueue(); serial.maxConcurrentOperationCount = 1
serial.isSuspended = true
for i in 0..<5 { serial.addOperation { note("\(i)") } }
let urgent = BlockOperation { note("urgent") }; urgent.queuePriority = .high; serial.addOperation(urgent)
serial.addBarrierBlock { note("|") }
let late = BlockOperation { note("late") }; late.queuePriority = .veryHigh; serial.addOperation(late)
serial.addOperation { note("last") }
serial.isSuspended = false; serial.waitUntilAllOperationsAreFinished()
check(order == ["urgent", "0", "1", "2", "3", "4", "|", "late", "last"], "one at a time, in order \(order)")
let key = DispatchSpecificKey<Int>()
let under = DispatchQueue(label: "under"); under.setSpecific(key: key, value: 7)
let q2 = OperationQueue(); q2.underlyingQueue = under
nonisolated(unsafe) var seen: Int?, current = false
q2.addOperation { seen = DispatchQueue.getSpecific(key: key); current = OperationQueue.current === q2 }
q2.waitUntilAllOperationsAreFinished()
check(seen == 7 && current, "runs on the queue under it")
queue.qualityOfService = .utility; check(queue.qualityOfService == .utility, "quality of a queue")
let op = BlockOperation {}; op.qualityOfService = .userInitiated; op.completionBlock = nil; check(op.qualityOfService == .userInitiated, "quality of an operation")
let t = Thread {}; t.qualityOfService = .background; check(t.qualityOfService == .background, "quality of a thread")
nonisolated(unsafe) var mains: [Bool] = []
class Slow: Operation, @unchecked Sendable { // Says itself when it is done.
  private var going = false, done = false
  override var isAsynchronous: Bool { true }
  override var isExecuting: Bool { going }
  override var isFinished: Bool { done }
  override func start() {
    willChangeValue(forKey: "isExecuting"); going = true; didChangeValue(forKey: "isExecuting")
    DispatchQueue.global().asyncAfter(deadline: .now() + 0.1) { [self] in
      note("slow"); willChangeValue(forKey: "isExecuting"); willChangeValue(forKey: "isFinished"); going = false; done = true
      didChangeValue(forKey: "isFinished"); didChangeValue(forKey: "isExecuting")
    }
  }
}
order = []
let slow = Slow(); let after = BlockOperation { note("after"); mains.append(Thread.isMainThread) }; after.addDependency(slow)
OperationQueue.main.addOperation(slow); OperationQueue.main.addOperation(after)
OperationQueue.main.addOperation { mains.append(Thread.isMainThread && OperationQueue.current === OperationQueue.main) }
let end = Date() + 3; while mains.count < 2, Date() < end { RunLoop.main.run(until: Date() + 0.02) }
check(mains == [true, true], "main queue runs on the main thread \(mains)"); check(order == ["slow", "after"], "waits for an operation that works on by itself \(order)")

// Scanner
let s = Scanner(string: "width: 12.5, 0xFF 18446744073709551615 👩‍👩‍👧 end")
check(s.scanUpToString(":") == "width" && s.scanString(":") == ":", "words")
check(s.scanDouble() == 12.5 && s.scanCharacter() == "," && s.scanInt(representation: .hexadecimal) == 255, "numbers")
check(s.scanUInt64() == .max && s.scanCharacter() == "👩‍👩‍👧" && s.scanCharacters(from: .letters) == "end" && s.isAtEnd, "large number and emoji")

// Files
let file = FileManager.default.temporaryDirectory.appendingPathComponent("names-\(getpid())"); try Data("abc".utf8).write(to: file)
let mark = try file.bookmarkData(); var stale = true
check(try URL(resolvingBookmarkData: mark, bookmarkDataIsStale: &stale) == file && !stale, "bookmark")
check((try (file as NSURL).resourceValues(forKeys: [.fileSizeKey]))[.fileSizeKey] as? Int == 3, "values of an NSURL")
try FileManager.default.removeItem(at: file)
check((try? URL(resolvingBookmarkData: mark, bookmarkDataIsStale: &stale)) == nil, "bookmark of a file that is gone")
check(file.startAccessingSecurityScopedResource(), "access")

// Numbers
check(Int(truncating: 3.7) == 3 && Int(exactly: 3.7 as NSNumber) == nil && Int(exactly: 4 as NSNumber) == 4, "Int")
check(UInt8(truncating: 300) == 44 && UInt8(exactly: 300 as NSNumber) == nil && Double(truncating: 2) == 2 && Bool(truncating: 1), "others")
check(NSCalendar(calendarIdentifier: .gregorian) != nil && NSCalendar.current == Calendar.current, "calendars")
// A calendar that follows the settings hears of every change of user defaults. GNUstep's crashed then.
let following = [Calendar.autoupdatingCurrent, NSCalendar.autoupdatingCurrent as Calendar]
for i in 0..<5 { UserDefaults.standard.set(i, forKey: "calendars") }
UserDefaults.standard.removeObject(forKey: "calendars")
check(following.allSatisfy { $0.identifier == Calendar.current.identifier && $0.timeZone == Calendar.current.timeZone }, "calendars that follow the settings")
// Like Apple's, these take an optional name: any notification.
let noName: Notification.Name? = nil, hearsAll = NSObject()
NotificationCenter.default.removeObserver(hearsAll, name: noName, object: nil)
let info = ProcessInfo.processInfo; info.endActivity(info.beginActivity(options: .userInitiated, reason: "test")); check(!info.isiOSAppOnMac, "process")
var lines: [String] = []; ("one\ntwo\n" as NSString).enumerateSubstrings(in: NSRange(location: 0, length: 8), options: .byLines) { l, _, _, _ in lines.append(l ?? "nil") }
check(lines == ["one", "two"], "lines")

let plain: Error = NSError(domain: "d", code: 5, userInfo: nil)
check(type(of: plain) == NSError.self && "\(type(of: plain))" == "NSError" && plain._code == 5, "type of a plain NSError")
check(NSDecimalNumber(value: 1.25).adding(NSDecimalNumber(value: 2)).doubleValue == 3.25, "decimal numbers")

// Session settings
let c = URLSessionConfiguration.background(withIdentifier: "x"); c.isDiscretionary = true; c.sharedContainerIdentifier = "group"; c.allowsCellularAccess = false
let copy = c.copy() as! URLSessionConfiguration
check(copy.isDiscretionary && copy.sharedContainerIdentifier == "group" && !copy.allowsCellularAccess && copy.sessionSendsLaunchEvents && copy.identifier == "x", "settings stay in a copy")

// Cookies, against a small server
let listener = socket(AF_INET, SOCK_STREAM, 0); var address = sockaddr_in(); address.sin_family = sa_family_t(AF_INET); address.sin_addr.s_addr = inet_addr("127.0.0.1")
var size = socklen_t(MemoryLayout<sockaddr_in>.size)
withUnsafeMutablePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(listener, $0, size); listen(listener, 5); getsockname(listener, $0, &size) } }
let port = UInt16(bigEndian: address.sin_port)
Thread.detachNewThread {
  while true {
    let peer = accept(listener, nil, nil); var bytes = [UInt8](repeating: 0, count: 8192); let n = max(0, read(peer, &bytes, 8192))
    let asked = String(decoding: bytes[..<n], as: UTF8.self)
    let sent = asked.split(separator: "\r\n").first { $0.lowercased().hasPrefix("cookie:") }.map { $0.dropFirst(7).trimmingCharacters(in: .whitespaces) } ?? "none"
    let answer = "HTTP/1.1 200 OK\r\nset-cookie: a=1; Path=/\r\nset-cookie: b=2; Path=/; Expires=Wed, 21 Oct 2037 07:28:00 GMT; HttpOnly\r\nset-cookie: c=3; Path=/deep\r\nset-cookie: d=4; Path=/; Secure\r\nset-cookie: e=5; Path=/; Max-Age=0\r\nset-cookie: f=6; Path=/; Domain=example.com\r\nset-cookie: g=7,h\r\nContent-Length: \(sent.utf8.count)\r\nConnection: close\r\n\r\n\(sent)"
    _ = answer.withCString { write(peer, $0, strlen($0)) }; close(peer)
  }
}
func get(_ session: URLSession, _ path: String) -> String {
  let wait = DispatchSemaphore(value: 0); nonisolated(unsafe) var text = "failed"
  session.dataTask(with: URL(string: "http://127.0.0.1:\(port)\(path)")!) { data, _, error in text = data.map { String(decoding: $0, as: UTF8.self) } ?? "\(error!)"; wait.signal() }.resume()
  _ = wait.wait(timeout: .now() + 5); return text
}
let session = URLSession(configuration: .ephemeral)
let first = get(session, "/"), second = get(session, "/"), deep = get(session, "/deep/x")
check(first == "none", "first request has no cookies: \(first)")
check(Set(second.components(separatedBy: "; ")) == ["a=1", "b=2", "g=7,h"], "cookies come back: \(second)")
check(deep.hasPrefix("c=3") && deep.contains("a=1"), "the longest path goes first: \(deep)")
check(get(URLSession(configuration: .ephemeral), "/") == "none", "each ephemeral configuration has its own")
let shared = HTTPCookieStorage.shared
shared.setCookie(HTTPCookie(properties: [.name: "x", .value: "9", .domain: ".example.com", .path: "/", .expires: Date() + 1000])!)
check(shared.cookies(for: URL(string: "http://www.example.com/")!)?.count == 1 && shared.cookies(for: URL(string: "http://example.com")!)?.count == 1 && shared.cookies(for: URL(string: "http://badexample.com/")!)?.isEmpty == true, "domains")
shared.removeCookies(since: Date() - 5); check(shared.cookies?.contains { $0.name == "x" } == false, "removed")

// Names that a feed reader uses
extension DateFormatter { static let shared = { let f = DateFormatter(); f.dateFormat = "yyyy"; f.timeZone = TimeZone(identifier: "UTC"); return f }() }
func shares<T: Sendable>(_ value: T) -> T { value }
check(shares(DateFormatter.shared).string(from: Date(timeIntervalSince1970: 0)) == "1970" && shares(Bundle.main) === Bundle.main && shares(NSLock()).try(), "shared between tasks")
let code: FourCharCode = "abcd".utf8.reduce(0) { $0 << 8 | FourCharCode($1) }
check(code == 0x61626364 && OSType(code) == code, "four letter codes")
final class Ticker: NSObject { var ticks = 0; @objc func tick(_ timer: Timer) { ticks += 1; if ticks == 3 { timer.invalidate() } } }
let ticker = Ticker()
let timer = Timer.scheduledTimer(timeInterval: 0.01, target: ticker, selector: #selector(Ticker.tick(_:)), userInfo: nil, repeats: true)
RunLoop.current.run(until: Date() + 0.2)
check(ticker.ticks == 3 && !timer.isValid, "a timer with a target: \(ticker.ticks)")
UserDefaults.standard.register(defaults: ["interop-ready": true])
check(UserDefaults.standard.bool(forKey: "interop-ready") && UserDefaults.standard.dictionaryRepresentation().keys.contains("interop-ready"), "defaults to start with")
let noDate: Date? = nil
UserDefaults.standard.set(Date(), forKey: "interop-date"); UserDefaults.standard.set(noDate, forKey: "interop-date")
check(UserDefaults.standard.object(forKey: "interop-date") == nil, "a default set to nil")
let strict = URLSessionConfiguration.ephemeral; strict.httpCookieAcceptPolicy = .never
let policy: HTTPCookie.AcceptPolicy = strict.httpCookieAcceptPolicy
check(policy == .never, "cookie policies")
final class Watcher: NSObject, URLSessionTaskDelegate { func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {} }
check(Watcher() as URLSessionTaskDelegate is Watcher, "a delegate that hears of finished tasks only")
struct Offline: LocalizedError, RecoverableError { var errorDescription: String? { "Offline" }; var recoveryOptions: [String] { ["Retry", "Cancel"] }; func attemptRecovery(optionIndex: Int) -> Bool { optionIndex == 0 } }
Offline().attemptRecovery(optionIndex: 0) { check($0, "recovered") }
check((Offline() as NSError).localizedRecoveryOptions == ["Retry", "Cancel"], "ways out of an error")
let broken = NSException(name: .invalidArgumentException, reason: "why", userInfo: nil)
check(broken.name == .invalidArgumentException && broken.reason == "why" && NSExceptionName("Mine").rawValue == "Mine", "names of exceptions")
let note = FileManager.default.temporaryDirectory.appendingPathComponent("interop-note"); var trouble: NSError?, noted = ""
NSFileCoordinator().coordinate(writingItemAt: note, options: .forReplacing, error: &trouble) { try! Data("hi".utf8).write(to: $0) }
NSFileCoordinator().coordinate(readingItemAt: note, options: [], error: nil) { noted = try! String(contentsOf: $0, encoding: .utf8) }
check(noted == "hi" && trouble == nil, "coordinated files")
let later = Timer(fireAt: Date() + 100, interval: 0, target: ticker, selector: #selector(Ticker.tick(_:)), userInfo: nil, repeats: false)
check(later.isValid && later.fireDate > Date() + 90, "a timer for a time")
// An operation of an app's own that says itself when it's ready and done, by key path or by name
final class Late: Operation, @unchecked Sendable {
  let named: Bool; var go = false, done = false, busy = false
  init(named: Bool) { self.named = named }
  override var isReady: Bool { super.isReady && go }
  override var isFinished: Bool { done }
  override var isExecuting: Bool { busy }
  override var isAsynchronous: Bool { true }
  override func start() { busy = true; note("late") }
  func ready() {
    if named { willChangeValue(forKey: "isReady"); go = true; didChangeValue(forKey: "isReady") }
    else { willChangeValue(for: \.isReady); go = true; didChangeValue(for: \.isReady) }
  }
  func finish() {
    if named { willChangeValue(forKey: "isFinished"); done = true; didChangeValue(forKey: "isFinished") }
    else { willChangeValue(for: \.isFinished); done = true; didChangeValue(for: \.isFinished) }
  }
}
for named in [false, true] {
  order = []; let one = OperationQueue(); one.maxConcurrentOperationCount = 1; let late = Late(named: named)
  nonisolated(unsafe) var seen = false
  let watch = late.observe(\.isFinished) { _, _ in seen = true }
  one.addOperation(late); let after = BlockOperation { note("after") }; after.addDependency(late); one.addOperation(after)
  usleep(50_000); check(order == [], "waits until it's ready: \(order)")
  late.ready(); usleep(100_000); check(order == ["late"], "starts then, named \(named): \(order)")
  late.finish(); usleep(100_000); check(order == ["late", "after"] && seen, "the next one follows, named \(named): \(order) \(seen)"); watch.invalidate()
}
// Names that OneBusAway and its packages use
final class Described: NSObject {
  override var debugDescription: String { "for debugging" }
  override func forwardingTarget(for aSelector: Selector!) -> Any? { nil }
}
check(String(reflecting: Described()) == "for debugging" && String(reflecting: NSString("a")) == "a", "debugDescription: \(String(reflecting: Described())) \(String(reflecting: NSString("a")))")
let span = DateIntervalFormatter(); span.dateStyle = .none; span.timeStyle = .short; check(span.timeStyle == .short && span.dateStyle != .medium, "styles")
var small: UInt32 = 0, large: UInt64 = 0
check(Scanner(string: "ff8800").scanHexInt32(&small) && small == 0xff8800 && Scanner(string: "0x1ffffffff").scanHexInt64(&large) && large == 0x1ffffffff, "hexadecimal: \(small) \(large)")
check(NSDecimalNumber(value: Int64.max).stringValue == "9223372036854775807" && NSDecimalNumber(value: UInt64.max).stringValue == "18446744073709551615" && NSDecimalNumber(value: true) == 1, "whole numbers")
check(["9223372036854775807", "-12.5", "1E3", "0.00000000001", "-1234567890123.25"].map { NSDecimalNumber(string: $0).stringValue } == ["9223372036854775807", "-12.5", "1000", "0.00000000001", "-1234567890123.25"], "decimals as text: \(["9223372036854775807", "-12.5", "1E3", "0.00000000001", "-1234567890123.25"].map { NSDecimalNumber(string: $0).stringValue })")
check(NSDecimalNumber(value: Int64.max).int64Value == .max && NSDecimalNumber(value: Int64.min).int64Value == .min && NSDecimalNumber(string: "-12.9").intValue == -12, "whole numbers out of decimals")
let clock = DateFormatter(); var days = Calendar.current; clock.timeZone = TimeZone(identifier: "Asia/Tokyo"); days.timeZone = clock.timeZone
check(days.timeZone.identifier == "Asia/Tokyo", "a formatter's time zone needs no unwrapping")
let sixteen = [UInt8](0..<16), id: NSUUID = sixteen.withUnsafeBytes { NSUUID(uuidBytes: $0.bindMemory(to: UInt8.self).baseAddress) }
check(id.uuidString == "00010203-0405-0607-0809-0A0B0C0D0E0F" && NSURL(string: "https://example.com/a")?.absoluteString?.count == 21, "bytes of a UUID, text of an address")
check(NSURLErrorAppTransportSecurityRequiresSecureConnection == -1022 && URLError(.timedOut).networkUnavailableReason == nil && Bundle._simOwn(#dsohandle) == .main, "network errors and a bundle")
var walked: [String] = []; for case let s as String in NSArray(array: ["a", "b"]).objectEnumerator() { walked.append(s) }
check(walked == ["a", "b"] && Measurement(value: 1.5, unit: UnitDuration.seconds).converted(to: .milliseconds).value == 1500, "walking an enumerator, milliseconds")
let eight = Date(timeIntervalSince1970: 0)..<Date(timeIntervalSince1970: 500), spanStyle = Date._ComponentsFormatStyle(style: .narrow, locale: Locale(identifier: "en_US"), fields: [.minute])
check(spanStyle.format(eight) == "8m" && Date._ComponentsFormatStyle(style: .wide, locale: Locale(identifier: "en_US"), fields: [.minute, .second]).format(eight) == "8 minutes, 20 seconds", "a span: \(spanStyle.format(eight))")
// A locale's parts are texts, and an observer's name may be missing: then it hears everything.
let parts = NSLocale.components(fromLocaleIdentifier: "pt_BR")
check(parts[NSLocale.Key.countryCode.rawValue]?.lowercased() == "br" && parts[NSLocale.Key.languageCode.rawValue]?.uppercased() == "PT", "parts of a locale: \(parts)")
check(NSLocale.localeIdentifier(fromComponents: parts) == "pt_BR", "a locale from its parts")
final class Ear: NSObject { var heard = 0; @objc func hear(_ n: Notification) { heard += 1 } }
let ear = Ear(), center = NotificationCenter(), any: Notification.Name? = nil
center.addObserver(ear, selector: #selector(Ear.hear(_:)), name: any, object: nil)
center.post(name: Notification.Name("one"), object: nil); center.post(name: Notification.Name("two"), object: nil)
center.removeObserver(ear, name: any, object: nil); center.post(name: Notification.Name("three"), object: nil)
check(ear.heard == 2, "an observer of every name: \(ear.heard)")
// Marks of a request, for protocols that load addresses
let marked = NSMutableURLRequest(url: URL(string: "https://example.com")!)
URLProtocol.setProperty(true, forKey: "seen", in: marked); URLProtocol.setProperty(2, forKey: "times", in: marked)
check(URLProtocol.property(forKey: "seen", in: marked as URLRequest) as? Bool == true, "a mark on a request")
URLProtocol.removeProperty(forKey: "seen", in: marked); URLProtocol.removeProperty(forKey: "never", in: marked)
check(URLProtocol.property(forKey: "seen", in: marked as URLRequest) == nil && URLProtocol.property(forKey: "times", in: marked as URLRequest) as? Int == 2, "taken away again")
URLProtocol.setProperty(false, forKey: "seen", in: marked); check(URLProtocol.property(forKey: "seen", in: marked as URLRequest) as? Bool == false, "and set again")
let before = marked.copy() as! NSURLRequest; URLProtocol.setProperty(3, forKey: "times", in: marked)
check(URLProtocol.property(forKey: "times", in: before as URLRequest) as? Int == 2 && URLProtocol.property(forKey: "times", in: marked as URLRequest) as? Int == 3, "a copy keeps its own marks")
let pairs: NSDictionary = ["a": 1, "b": 2]
check(Set(pairs.allKeys.compactMap { $0 as? String }) == ["a", "b"] && pairs.allValues.count == 2, "keys and values are properties")
check(CFHash("text" as CFString) == CFHash("text" as CFString) && CFHash(3 as NSNumber) == CFHash(3 as NSNumber), "equal objects have the same hash")
check(NSMultipleUnderlyingErrorsKey == "NSMultipleUnderlyingErrorsKey", "the key for several errors behind one")
check(POSIXError(.ENOENT, userInfo: ["a": "b"]).code == .ENOENT, "an error of the system with more to say keeps its code")
let undo = UndoManager(), closing = NotificationCenter.default.addObserver(forName: .NSUndoManagerDidCloseUndoGroup, object: undo, queue: nil) { _ in closed += 1 }; var closed = 0
undo.groupsByEvent = false; undo.beginUndoGrouping(); undo.registerUndo(withTarget: undo) { _ in }; undo.endUndoGrouping()
check(closed == 1, "a closed group of changes tells so: \(closed)"); undo.undo(); check(closed == 1, "undoing it doesn't: \(closed)"); _ = closing
undo.beginUndoGrouping(); undo.registerUndo(withTarget: undo) { _ in }; undo.setActionIsDiscardable(true); undo.endUndoGrouping(); check(undo.undoActionIsDiscardable, "a change that may be lost")
undo.beginUndoGrouping(); undo.registerUndo(withTarget: undo) { _ in }; undo.endUndoGrouping(); check(!undo.undoActionIsDiscardable, "the next one may not")
let words = DateFormatter(); words.locale = Locale(identifier: "en_US"); words.calendar = Calendar(identifier: .gregorian)
check(words.monthSymbols?[0] == "January" && words.shortWeekdaySymbols.count == 7 && words.calendar.component(.year, from: Date(timeIntervalSince1970: 86400)) == 1970, "a date formatter's words may be unwrapped, and its calendar is used as it is")
check(words.amSymbol?.isEmpty == false && words.locale.identifier.hasPrefix("en_US") && words.timeZone?.identifier != nil, "its other properties too")
// Formatters, and the names of days that a calendar knows
let mass = MassFormatter(); mass.numberFormatter.locale = Locale(identifier: "de_DE")
check((mass as Formatter).string(for: 2) == "2 kg", "mass as a formatter: \((mass as Formatter).string(for: 2) ?? "nil")")
mass.unitStyle = .long; check(mass.string(fromValue: 1, unit: .pound) == "1 pound" && mass.unitString(fromValue: 3, unit: .stone) == "stones", "long units")
let far = LengthFormatter(); far.unitStyle = .short; check(far.string(fromValue: 5, unit: .kilometer) == "5km" && far.string(for: 2) == "2m", "length: \(far.string(fromValue: 5, unit: .kilometer))")
check(EnergyFormatter().string(fromJoules: 100) == "100 J", "energy: \(EnergyFormatter().string(fromJoules: 100))")
let money = NumberFormatter(); money.numberStyle = .currency; money.currencySymbol = "€"
check("5 €".contains(money.currencySymbol), "currency symbol"); if let sign = money.currencySymbol { check(sign == "€", "and as an optional") }
let week = NSCalendar(identifier: .gregorian)!; week.locale = Locale(identifier: "en_US"); week.firstWeekday = 2
check(week.shortStandaloneWeekdaySymbols == ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"], "days: \(week.shortStandaloneWeekdaySymbols)")
check(week.veryShortStandaloneWeekdaySymbols.first == "S" && week.monthSymbols.last == "December" && week.amSymbol == "AM", "months")
// Decimal numbers through the C functions
func rounds(_ text: String, _ scale: Int, _ mode: NSDecimalNumber.RoundingMode) -> String { var from = Decimal(string: text)!, to = Decimal(); NSDecimalRound(&to, &from, scale, mode); return "\(to)" }
let roundings = [("2.345", 2), ("-2.345", 2), ("2.5", 0), ("15", -1), ("0.00001", 2), ("999.99", 1), ("7", 3)]
check(roundings.map { rounds($0.0, $0.1, .plain) } == ["2.35", "-2.35", "3", "20", "0", "1000", "7"], "plain: \(roundings.map { rounds($0.0, $0.1, .plain) })")
check(roundings.map { rounds($0.0, $0.1, .down) } == ["2.34", "-2.35", "2", "10", "0", "999.9", "7"], "down: \(roundings.map { rounds($0.0, $0.1, .down) })")
check(roundings.map { rounds($0.0, $0.1, .up) } == ["2.35", "-2.34", "3", "20", "0.01", "1000", "7"], "up: \(roundings.map { rounds($0.0, $0.1, .up) })")
check(roundings.map { rounds($0.0, $0.1, .bankers) } == ["2.34", "-2.34", "2", "20", "0", "1000", "7"], "to even: \(roundings.map { rounds($0.0, $0.1, .bankers) })")
var six = Decimal(6), four = Decimal(4), answer = Decimal(), none = Decimal()
check(NSDecimalDivide(&answer, &six, &four, .plain) == .noError && answer == Decimal(string: "1.5")! && NSDecimalDivide(&answer, &six, &none, .plain) == .divideByZero && NSDecimalIsNotANumber(&answer), "division")
NSDecimalMultiplyByPowerOf10(&answer, &six, -2, .plain); check("\(answer)" == "0.06" && NSDecimalCompare(&answer, &four) == .orderedAscending && NSDecimalNumber(value: 2).raising(toThePower: 3) == 8, "tens, order and powers")
let wait = Measurement(value: 1500, unit: UnitDuration.milliseconds); check(wait.converted(to: .seconds).value == 1.5 && wait.unit.symbol == "ms" && Measurement(value: 2, unit: UnitDuration.seconds).converted(to: .microseconds).value.rounded() == 2e6, "parts of a second")
let allowed = NSMutableCharacterSet.alphanumeric(); allowed.addCharacters(in: "*-")
check("a *".addingPercentEncoding(withAllowedCharacters: allowed as CharacterSet) == "a%20*" && !CharacterSet.alphanumerics.contains("*") && NSMutableCharacterSet.whitespaceAndNewline().characterIsMember(10), "sets of characters that change")
UserDefaults.standard.set("kept", forKey: "saved-now"); _saveDefaults()
check(UserDefaults.standard.string(forKey: "saved-now") == "kept", "defaults are written when widgets look"); UserDefaults.standard.removeObject(forKey: "saved-now")

// Databases such as Realm take predicates apart.
let both = NSPredicate(format: "a == 1 AND NOT (b < 2.5)") as! NSCompoundPredicate, one = both.subpredicates[0] as! NSComparisonPredicate
check(both.isMember(of: NSCompoundPredicate.self) && (both.subpredicates[1] as AnyObject).isMember(of: NSCompoundPredicate.self), "combined predicates are of the class that is in the headers")
check(String(cString: (one.rightExpression.constantValue as! NSNumber).objCType) != "d" && both.evaluate(with: ["a": 1, "b": 3]) && !both.evaluate(with: ["a": 1, "b": 2]), "numbers in predicates without a point are whole")
check(NSPredicate(format: "TRUEPREDICATE") == NSPredicate(value: true) && NSPredicate(value: true) != NSPredicate(value: false) && NSPredicate(format: "a = 1") == NSPredicate(format: "a == 1"), "predicates that say the same are equal")
let counted = NSPredicate(format: "SUBQUERY(stops, $stop, $stop.id == %@).@count > 0", "m1") as! NSComparisonPredicate, call = counted.leftExpression
check(call.expressionType == .function && call.function == "valueForKeyPath:" && call.operand.expressionType == .subquery && (call.arguments?.first as? NSExpression)?.keyPath == "@count", "a subquery can be taken apart")
let inner = call.operand.predicate.withSubstitutionVariables(["stop": NSExpression.expressionForEvaluatedObject()]) as! NSComparisonPredicate
check(inner.leftExpression.operand.expressionType == .evaluatedObject && inner.evaluate(with: ["id": "m1"]) && !inner.evaluate(with: ["id": "m2"]), "a variable can stand for SELF")
check(counted.evaluate(with: ["stops": [["id": "m0"], ["id": "m1"]]]) && !counted.evaluate(with: ["stops": [["id": "m0"]]]), "subqueries count")
// Collections that Objective-C's loops can walk
do {
  var many = NSFastEnumerationIterator(NSArray(array: Array(0..<40)) as any NSFastEnumeration), all: [Int] = []
  while let n = many.next() as? Int { all.append(n) }
  check(all == Array(0..<40) && many.next() == nil, "walks an array in parts: \(all.count)")
  var keys = NSFastEnumerationIterator(NSMapTable<NSString, NSString>.strongToStrongObjects() as any NSFastEnumeration), none = NSFastEnumerationIterator(NSArray())
  check(keys.next() == nil && none.next() == nil, "walks nothing")
  var left = NSFastEnumerationIterator(NSArray(array: ["a", "b"]).reverseObjectEnumerator())
  check(left.next() as? String == "b" && left.next() as? String == "a" && left.next() == nil, "walks an enumerator")
}
// Searches without accents, which Realm and predicates ask for with [cd]
do {
  let s = "Un Café, deux cafés" as NSString
  func at(_ text: NSString, _ what: String, _ o: NSString.CompareOptions) -> [Int] { let r = text.range(of: what, options: o); return r.location == NSNotFound ? [] : [r.location, r.length] }
  check(at(s, "CAFE", [.caseInsensitive, .diacriticInsensitive]) == [3, 4] && at(s, "cafe", .diacriticInsensitive) == [14, 4], "finds without accents")
  check(at(s, "CAFÉ", [.caseInsensitive, .diacriticInsensitive, .backwards]) == [14, 4] && at(s, "tea", .diacriticInsensitive) == [], "finds the last, or nothing")
  check(at(s, "un", [.caseInsensitive, .diacriticInsensitive, .anchored]) == [0, 2] && at(s, "cafe", [.diacriticInsensitive, .anchored]) == [], "finds at the start only")
  check(at(s.decomposedStringWithCanonicalMapping as NSString, "cafe,", [.caseInsensitive, .diacriticInsensitive]) == [3, 6], "finds separate accents")
  check(at("ＡＢＣ", "abc", [.caseInsensitive, .widthInsensitive]) == [0, 3] && at(NSMutableString(string: s as String), "e", [.diacriticInsensitive, .backwards]) == [17, 1], "finds wide letters, and in text that changes")
  check(s.range(of: "cafe", options: .diacriticInsensitive, range: NSRange(location: 15, length: 4)).location == NSNotFound, "finds only in the range")
  check(at("👩🏽‍🚀 ok", "👩🏽‍🚀", .diacriticInsensitive) == [0, 7], "finds emoji")
}

print(failed == 0 ? "all good" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
