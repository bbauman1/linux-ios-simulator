// Core Foundation's functions on Foundation's classes: collections, data, text, numbers, addresses and property lists.
import Foundation

nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String, line: Int = #line) { if ok { print("ok \(what)") } else { failed += 1; print("FAIL \(what), line \(line)") } }
func p(_ x: AnyObject) -> UnsafeRawPointer { UnsafeRawPointer(Unmanaged.passUnretained(x).toOpaque()) }
func o(_ p: UnsafeRawPointer?) -> AnyObject? { p.map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() } }

do {
  let query = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks)!, key = "class" as NSString, value = "generic" as NSString
  CFDictionaryAddValue(query, p(key), p(value)); CFDictionaryAddValue(query, p(key), p("other" as NSString))
  check(o(CFDictionaryGetValue(query, p(key))) as? String == "generic" && CFDictionaryGetCount(query) == 1, "add leaves what is there")
  CFDictionarySetValue(query, p(key), p(NSNumber(value: 5))); check((query as NSDictionary)["class"] as? Int == 5, "set")
  var found: UnsafeRawPointer?; check(CFDictionaryGetValueIfPresent(query, p(key), &found) && found != nil && !CFDictionaryGetValueIfPresent(query, p(value), nil), "if present")
  CFDictionaryRemoveValue(query, p(key)); check(CFDictionaryGetCount(query) == 0, "removed")
}
do {
  let list = CFArrayCreateMutable(nil, 0, &kCFTypeArrayCallBacks)!
  let words = ["pear", "apple", "fig"].map { $0 as NSString }; for word in words { CFArrayAppendValue(list, p(word)) }
  CFArraySortValues(list, CFRange(location: 0, length: 3), { a, b, _ in CFStringCompare(Unmanaged<NSString>.fromOpaque(a!).takeUnretainedValue(), Unmanaged<NSString>.fromOpaque(b!).takeUnretainedValue(), []).rawValue }, nil)
  let fig = "fig" as NSString, pear = "pear" as NSString  // kept to the end, for their addresses
  defer { withExtendedLifetime((fig, pear)) {} }
  check(list as? [String] == ["apple", "fig", "pear"], "sorted"); check(CFArrayGetFirstIndexOfValue(list, CFRangeMake(0, 3), p(fig)) == 1, "index")
  var new: [UnsafeRawPointer?] = [p(words[0])]; CFArrayReplaceValues(list, CFRangeMake(0, 2), &new, 1); check(list as? [String] == ["pear", "pear"], "replaced")
  check(CFArrayContainsValue(list, CFRangeMake(0, 2), p(pear)) && CFArrayGetCountOfValue(list, CFRangeMake(0, 2), p(pear)) == 2, "contains")
}
do {
  let data = CFDataCreateMutable(nil, 0)!, bytes: [UInt8] = [1, 2, 3, 4]; CFDataAppendBytes(data, bytes, 4); CFDataReplaceBytes(data, CFRangeMake(1, 2), [9], 1)
  check(Array(data as Data) == [1, 9, 4], "bytes"); check(CFDataFind(data, CFDataCreate(nil, [4], 1), CFRangeMake(0, 3), []).location == 2, "find bytes"); CFDataSetLength(data, 1); check(data.length == 1, "length")
}
do {
  let text = CFStringCreateMutableCopy(nil, 0, "Grüße aus Köln" as NSString)!, utf8 = CFStringConvertNSStringEncodingToEncoding(4)
  check(CFStringFind(text, "KÖLN" as NSString, .compareCaseInsensitive).location == 10 && CFStringFind(text, "x" as NSString, []).location == kCFNotFound, "find")
  var buffer = [CChar](repeating: 0, count: 32); check(CFStringGetCString(text, &buffer, 32, utf8) && String(cString: buffer) == "Grüße aus Köln" && !CFStringGetCString(text, &buffer, 5, utf8), "C string")
  var room = [UInt8](repeating: 0, count: 4), used = 0; check(CFStringGetBytes(text, CFRangeMake(0, 5), utf8, 0, false, &room, 4, &used) == 3 && used == 4, "whole characters that fit")
  CFStringUppercase(text, nil); CFStringTrim(text, "N" as NSString); CFStringPad(text, "." as NSString, 15, 0); check(text as String == "GRÜSSE AUS KÖL.", "changed: \(text)")
  CFStringNormalize(text, .D); check(CFStringGetLength(text) == 17, "taken apart"); check(CFStringCreateWithCString(nil, "héy", utf8) as String == "héy", "from C")
}
do {
  var small: Int8 = 0, wide = 3.5; check(!CFNumberGetValue(NSNumber(value: 300), .sInt8Type, &small) && CFNumberGetValue(NSNumber(value: -7), .sInt8Type, &small) && small == -7, "narrow number")
  let number = CFNumberCreate(nil, .doubleType, &wide)!; check(CFNumberIsFloatType(number) && number.doubleValue == 3.5 && CFNumberGetType(number) == .float64Type, "number")
  let url = CFURLCreateWithString(nil, "https://me:x@example.com:81/a%20b/c.txt?q=1#z" as NSString, nil)!
  check(CFURLCopyHostName(url) as String == "example.com" && CFURLGetPortNumber(url) == 81 && CFURLCopyPath(url) as String == "/a%20b/c.txt" && CFURLCopyPathExtension(url) as String == "txt" && CFURLCopyUserName(url) as String == "me", "address")
  check(CFURLCreateStringByAddingPercentEscapes(nil, "a b&c/ü" as NSString, nil, "&/" as NSString, 0x0800_0100) as String == "a%20b%26c%2F%C3%BC", "escapes")
  let uuid = CFUUIDCreate(nil)!; check(CFUUIDCreateFromUUIDBytes(nil, CFUUIDGetUUIDBytes(uuid)) == uuid && CFUUIDCreateFromString(nil, CFUUIDCreateString(nil, uuid)) == uuid, "UUID")
  check(CFGetTypeID(uuid) == CFUUIDGetTypeID() && CFGetTypeID(NSSet()) == CFSetGetTypeID() && CFGetTypeID(kCFBooleanTrue) == CFBooleanGetTypeID(), "types")
}
do {
  let data = CFPropertyListCreateData(nil, ["a": [1, 2]] as NSDictionary, .binaryFormat_v1_0, 0, nil)!.takeRetainedValue(); var format = CFPropertyListFormat.xmlFormat_v1_0
  let back = CFPropertyListCreateWithData(nil, data, 0, &format, nil)!.takeRetainedValue() as? [String: [Int]]; check(back == ["a": [1, 2]] && format == .binaryFormat_v1_0, "property list")
  var error: Unmanaged<CFError>?; check(CFPropertyListCreateWithData(nil, CFDataCreate(nil, [1, 2], 2), 0, nil, &error) == nil && error != nil, "not a property list"); error?.release()
  let calendar = CFCalendarCreateWithIdentifier(nil, CFCalendarIdentifier("gregorian" as NSString))!; CFCalendarSetTimeZone(calendar, CFTimeZoneCreateWithName(nil, "Europe/Berlin" as NSString, false))
  check(CFCalendarGetRangeOfUnit(calendar, .day, .month, 0).length == 31 && CFTimeZoneGetName(CFCalendarCopyTimeZone(calendar)) as String == "Europe/Berlin", "calendar")
  check(CFCharacterSetIsCharacterMember(CFCharacterSetGetPredefined(.decimalDigit), 0x35), "digits")
  let mutable = NSMutableData(); mutable.length = 3; mutable.append([7] as [UInt8], length: 1); check(Array(mutable as Data) == [0, 0, 0, 7], "NSMutableData")
}
do { // NSCalendar's own methods
  let c = NSCalendar(calendarIdentifier: .gregorian)!; c.timeZone = TimeZone(identifier: "Europe/Berlin")!
  let day = c.date(era: 1, year: 2024, month: 2, day: 10, hour: 15, minute: 30, second: 0, nanosecond: 0)!
  check(c.range(of: .day, in: .month, for: day) == NSRange(location: 1, length: 29) && c.ordinality(of: .day, in: .year, for: day) == 41, "range and position")
  let start = c.startOfDay(for: day); check(day.timeIntervalSince(start) == 15.5 * 3600, "start of day")
  check(c.date(byAdding: .month, value: 1, to: day, options: [])! == c.date(era: 1, year: 2024, month: 3, day: 10, hour: 15, minute: 30, second: 0, nanosecond: 0)!, "a month later")
  check(c.isDate(day, inSameDayAs: start) && !c.isDateInToday(day) && c.isDateInToday(Date()) && c.isDateInWeekend(day), "which day")
  check(c.compare(day, to: start, toUnitGranularity: .day) == .orderedSame && c.compare(day, to: start, toUnitGranularity: .hour) == .orderedDescending, "comparing")
  var parts = DateComponents(); parts.hour = 9
  var found = 0; c.enumerateDates(startingAfter: day, matching: parts, options: .matchNextTime) { _, exact, stop in found += 1; if !exact || found == 3 { stop.pointee = true } }
  check(found == 3 && c.nextDate(after: day, matching: parts, options: .matchNextTime)!.timeIntervalSince(start) == 33 * 3600, "searching")
  var from: NSDate?; var length: TimeInterval = 0
  check(c.range(of: .month, start: &from, interval: &length, for: day) && length == 29 * 86400, "a month's length")
}
do { // Geometry in JSON
  let text = String(decoding: try! JSONEncoder().encode([CGRect(x: 1, y: 2, width: 3, height: 4.5)]), as: UTF8.self); check(text == "[[[1,2],[3,4.5]]]", "a rectangle in JSON: \(text)")
  check(try! JSONDecoder().decode([CGPoint].self, from: Data("[[5,6]]".utf8)) == [CGPoint(x: 5, y: 6)], "a point from JSON")
}
do { // Blocks, stopping and text in other scripts
  final class Counter: NSObject { var count = 0; @objc func add() { count += 1 } }
  let counter = Counter(), loop = CFRunLoopGetCurrent()!
  RunLoop.current.perform(#selector(Counter.add), target: counter, argument: nil, order: 0, modes: [.default, .common])
  CFRunLoopRunInMode(.defaultMode, 0.02, false); check(counter.count == 1, "a call in both modes runs once: \(counter.count)")
  RunLoop.current.perform(#selector(Counter.add), target: counter, argument: nil, order: 0, modes: [.common])
  CFRunLoopRunInMode(.defaultMode, 0.02, false); check(counter.count == 2, "a call in the common modes: \(counter.count)")
  var fired = 0; let timer = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent(), 0.001, 0, 0) { _ in fired += 1; if fired == 3 { CFRunLoopStop(loop) } }
  CFRunLoopAddTimer(loop, timer, .commonModes); check(CFRunLoopRunInMode(.defaultMode, 5, false) == .stopped && fired == 3, "stops at once: \(fired)"); CFRunLoopTimerInvalidate(timer)
  check("こんにちは".applyingTransform(.toLatin, reverse: false) == "kon'nichiha" && "Ünïcode".applyingTransform(.stripDiacritics, reverse: false) == "Unicode", "transforms")
  check("ひらがな".applyingTransform(.hiraganaToKatakana, reverse: false) == "ヒラガナ" && "ヒラ".applyingTransform(.hiraganaToKatakana, reverse: true) == "ひら", "there and back")
  check("a".applyingTransform(StringTransform("No-Such"), reverse: false) == nil, "unknown transform")
}
do {
  // A file read on a queue: its bytes, then its end, once
  final class Ears: NSObject, StreamDelegate, @unchecked Sendable {
    var bytes = 0, ends = 0, elsewhere = 0; let done = DispatchSemaphore(value: 0), mark = DispatchSpecificKey<Bool>()
    func stream(_ stream: Stream, handle event: Stream.Event) {
      if event == .openCompleted { return }
      if DispatchQueue.getSpecific(key: mark) != true { elsewhere += 1 }
      if event == .endEncountered { ends += 1; done.signal() }
      if event == .hasBytesAvailable { var some = [UInt8](repeating: 0, count: 1000); bytes += max((stream as! InputStream).read(&some, maxLength: 1000), 0) }
    }
  }
  let path = NSTemporaryDirectory() + "/stream-\(getpid())", ears = Ears(), queue = DispatchQueue(label: "ears"); queue.setSpecific(key: ears.mark, value: true)
  FileManager.default.createFile(atPath: path, contents: Data(repeating: 7, count: 10_500))
  let file = InputStream(fileAtPath: path)!; file.delegate = ears; CFReadStreamSetDispatchQueue(file, queue); CFReadStreamOpen(file)
  check(ears.done.wait(timeout: .now() + 5) == .success, "a file's stream ends"); usleep(50_000)
  queue.sync { check(ears.bytes == 10_500 && ears.ends == 1 && ears.elsewhere == 0, "all of it on its queue, and one end") }
  CFReadStreamSetDispatchQueue(file, nil); file.close(); try? FileManager.default.removeItem(atPath: path)
}
exit(failed == 0 ? 0 : 1)
do {
  func bytes(_ e: UInt, _ external: Bool, _ size: Int) -> [UInt8] { var room = [UInt8](repeating: 0, count: size), used = 0; _ = CFStringGetBytes("ab" as NSString, CFRangeMake(0, 2), CFStringConvertNSStringEncodingToEncoding(e), 0, external, &room, size, &used); return Array(room[..<used]) }
  check(bytes(10, false, 4) == [97, 0, 98, 0] && bytes(10, true, 6) == [255, 254, 97, 0, 98, 0], "UTF-16 has one mark at most: \(bytes(10, false, 4))")
  let stream = CFReadStreamCreateWithBytesNoCopy(nil, Array("abcd".utf8), 4, nil)!; CFReadStreamOpen(stream); var n = 0, rest = [UInt8](repeating: 0, count: 4)
  let first = CFReadStreamGetBuffer(stream, 2, &n); check(n == 2 && first?[0] == 97 && CFReadStreamRead(stream, &rest, 4) == 2 && rest[0] == 99, "a stream's buffer counts as read")
  let loop = CFRunLoopGetCurrent()!; CFRunLoopStop(loop)
  var fired = 0; let timer = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent(), 0.005, 0, 0) { _ in fired += 1 }
  CFRunLoopAddTimer(loop, timer, .commonModes); check(CFRunLoopRunInMode(.defaultMode, 0.03, false) == .timedOut && fired > 1, "stopping a loop that doesn't run does nothing")
  let own = CFRunLoopMode("Own" as NSString); CFRunLoopAddCommonMode(loop, own); fired = 0
  check(CFRunLoopContainsTimer(loop, timer, own) && CFRunLoopRunInMode(own, 0.03, false) == .timedOut && fired > 1, "a new common mode gets the timers"); CFRunLoopTimerInvalidate(timer)
  var told = 0; let watch = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.entry.rawValue, true, 0) { _, _ in told += 1 }
  CFRunLoopAddObserver(loop, watch, .defaultMode); CFRunLoopAddObserver(loop, watch, .commonModes); CFRunLoopRunInMode(.defaultMode, 0.01, false); check(told == 1, "an observer in two modes is told once: \(told)"); CFRunLoopObserverInvalidate(watch)
}
do {
  var wrong = 0
  for _ in 0..<60 {
    let parent = Progress(totalUnitCount: 64), children = (0..<64).map { _ in Progress(totalUnitCount: 1) }; for one in children { parent.addChild(one, withPendingUnitCount: 1) }
    DispatchQueue.concurrentPerform(iterations: 64) { children[$0].completedUnitCount = 1 }
    if parent.completedUnitCount != 64 || !parent.isFinished || parent.fractionCompleted != 1 { wrong += 1 }
  }
  check(wrong == 0, "progress of children that finish at once: \(wrong)")
}
