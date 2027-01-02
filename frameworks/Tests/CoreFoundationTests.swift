import CoreFoundation
import Dispatch
import Foundation
import Glibc

nonisolated(unsafe) private var alive: [AnyObject] = []
private func kept(_ object: AnyObject) -> UnsafeMutableRawPointer { alive.append(object); return Unmanaged.passUnretained(object).toOpaque() }
nonisolated(unsafe) private var fired = 0, released = 0, seen: [String] = [], total = 0

@main struct CoreFoundationTests {
  static func main() throws {
    text(); collections(); values(); times(); runLoops(); streams(); signals(); notifications(); tokens(); ports(); smaller()
    finish("CoreFoundation")
  }

  static func text() {
    let s = CFStringCreateWithCString(nil, "Grüße, Welt", CFStringBuiltInEncodings.UTF8.rawValue)!
    same(CFStringGetLength(s), 11, "length"); same(s as String, "Grüße, Welt", "text")
    let part = CFStringCreateWithSubstring(nil, s, CFRangeMake(0, 5))!
    same(part as String, "Grüße", "substring")
    let m = CFStringCreateMutableCopy(nil, 0, "one two one" as NSString)!
    same(CFStringFindAndReplace(m, "one" as NSString, "1" as NSString, CFRangeMake(0, CFStringGetLength(m)), []), 2, "replaced")
    same(m as String, "1 two 1", "after replacing")
    CFStringAppend(m, "!" as NSString); CFStringUppercase(m, nil); same(m as String, "1 TWO 1!", "append, upper case")
    CFStringTrim(m, "!" as NSString); same(m as String, "1 TWO 1", "trim")
    same(CFStringCompare("a" as NSString, "B" as NSString, .compareCaseInsensitive), .compareLessThan, "compare")
    same(CFStringCompare("file10" as NSString, "file9" as NSString, .compareNumerically), .compareGreaterThan, "compare numbers")
    same(CFStringHasPrefix(s, "Grü" as NSString), true, "prefix"); same(CFStringHasSuffix(s, "Grü" as NSString), false, "suffix")
    same(CFStringFind(s, "Welt" as NSString, []).location, 7, "find"); same(CFStringGetIntValue("42 apples" as NSString), 42, "int value")
    let pieces = CFStringCreateArrayBySeparatingStrings(nil, "a,b,c" as NSString, "," as NSString)!
    same(CFArrayGetCount(pieces), 3, "pieces"); same(pieces as? [String], ["a", "b", "c"], "pieces as Swift")
    same(CFStringCreateByCombiningStrings(nil, pieces, "-" as NSString) as String?, "a-b-c", "joined")
    let latin = NSMutableString(string: "Привет"); same(CFStringTransform(latin, nil, kCFStringTransformToLatin, false), true, "transform"); same(latin as String, "Privet", "to Latin")
    var buffer = [CChar](repeating: 0, count: 32)
    same(CFStringGetCString("héllo" as NSString, &buffer, 32, CFStringBuiltInEncodings.UTF8.rawValue), true, "C string"); same(String(cString: buffer), "héllo", "C string text")
    same(CFStringGetCharacterAtIndex("abc" as NSString, 1), 98, "character")
    same(withVaList([3, "x" as NSString]) { CFStringCreateWithFormatAndArguments(nil, nil, "%d %@" as NSString, $0) } as String?, "3 x", "format")
    let data = CFStringCreateExternalRepresentation(nil, "é" as NSString, CFStringBuiltInEncodings.UTF8.rawValue, 0)!
    same((data as Data).hex, "c3a9", "as data")
  }

  static func collections() {
    let a = CFArrayCreateMutable(nil, 0, &kCFTypeArrayCallBacks)!
    for word in ["pear", "apple", "fig"] { let s = word as NSString; CFArrayAppendValue(a, kept(s)) }
    same(CFArrayGetCount(a), 3, "array"); same(a as? [String], ["pear", "apple", "fig"], "array as Swift")
    CFArraySortValues(a, CFRangeMake(0, 3), { x, y, _ in CFStringCompare(Unmanaged<NSString>.fromOpaque(x!).takeUnretainedValue(), Unmanaged<NSString>.fromOpaque(y!).takeUnretainedValue(), []).rawValue }, nil)
    same(a as? [String], ["apple", "fig", "pear"], "sorted")
    CFArrayRemoveValueAtIndex(a, 0); same(Unmanaged<NSString>.fromOpaque(CFArrayGetValueAtIndex(a, 0)).takeUnretainedValue(), "fig", "value")
    // Plain numbers, not objects
    let plain = CFArrayCreateMutable(nil, 0, nil)!
    for n in 1...4 { CFArrayAppendValue(plain, UnsafeRawPointer(bitPattern: n)) }
    same(CFArrayGetValueAtIndex(plain, 2), UnsafeRawPointer(bitPattern: 3), "plain pointer")
    CFArrayApplyFunction(plain, CFRangeMake(0, 4), { value, _ in total += Int(bitPattern: value) }, nil); same(total, 10, "applied")
    same(CFArrayGetFirstIndexOfValue(plain, CFRangeMake(0, 4), UnsafeRawPointer(bitPattern: 4)), 3, "first index")
    // An array that Swift made
    let swift = NSArray(array: ["x" as NSString, "y" as NSString])
    same(Unmanaged<NSString>.fromOpaque(CFArrayGetValueAtIndex(swift, 1)).takeUnretainedValue(), "y", "value of a Swift array")

    let d = CFDictionaryCreateMutable(nil, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks)!
    let key = "k" as NSString, value = NSNumber(value: 7)
    CFDictionarySetValue(d, kept(key), kept(value))
    same(CFDictionaryGetCount(d), 1, "dictionary"); same(d["k"] as? Int, 7, "dictionary as Swift")
    same(CFDictionaryContainsKey(d, kept("k" as NSString)), true, "has key")
    var found: UnsafeRawPointer?
    same(CFDictionaryGetValueIfPresent(d, kept(key), &found), true, "value if present"); same(found.map { Unmanaged<NSNumber>.fromOpaque($0).takeUnretainedValue() }, 7, "found")
    CFDictionaryApplyFunction(d, { k, v, _ in seen.append("\(Unmanaged<NSString>.fromOpaque(k!).takeUnretainedValue())=\(Unmanaged<NSNumber>.fromOpaque(v!).takeUnretainedValue())") }, nil); same(seen, ["k=7"], "each pair")
    CFDictionaryRemoveAllValues(d); same(CFDictionaryGetCount(d), 0, "emptied")

    let set = CFSetCreateMutable(nil, 0, &kCFTypeSetCallBacks)!
    for word in ["a", "b", "a"] { CFSetAddValue(set, kept(word as NSString)) }
    same(CFSetGetCount(set), 2, "set"); same(set.contains("b"), true, "set as Swift")
    let bag = CFBagCreateMutable(nil, 0, &kCFTypeBagCallBacks)!
    for word in ["a", "b", "a"] { CFBagAddValue(bag, kept(word as NSString)) }
    same(CFBagGetCount(bag), 3, "bag"); same(CFBagGetCountOfValue(bag, kept("a" as NSString)), 2, "twice in the bag")

    var calls = CFBinaryHeapCallBacks(); calls.compare = { a, b, _ in Int(bitPattern: a) < Int(bitPattern: b) ? -1 : a == b ? 0 : 1 }
    let heap = CFBinaryHeapCreate(nil, 0, &calls, nil)!
    for n in [5, 2, 9, 1] { CFBinaryHeapAddValue(heap, UnsafeRawPointer(bitPattern: n)) }
    same(CFBinaryHeapGetCount(heap), 4, "heap"); same(CFBinaryHeapGetMinimum(heap), UnsafeRawPointer(bitPattern: 1), "smallest")
    CFBinaryHeapRemoveMinimumValue(heap); same(CFBinaryHeapGetMinimum(heap), UnsafeRawPointer(bitPattern: 2), "next smallest")

    func node(_ n: Int) -> CFTree { var c = CFTreeContext(); c.info = UnsafeMutableRawPointer(bitPattern: n); return CFTreeCreate(nil, &c) }
    func number(_ t: CFTree?) -> Int { var c = CFTreeContext(); CFTreeGetContext(t, &c); return Int(bitPattern: c.info) }
    let root = node(100); for n in [3, 1, 2] { CFTreeAppendChild(root, node(n)) }
    same(CFTreeGetChildCount(root), 3, "children"); same(number(CFTreeGetFirstChild(root)), 3, "first child")
    CFTreeSortChildren(root, { a, b, _ in number(Unmanaged<CFTree>.fromOpaque(a!).takeUnretainedValue()) < number(Unmanaged<CFTree>.fromOpaque(b!).takeUnretainedValue()) ? .compareLessThan : .compareGreaterThan }, nil)
    same((0..<3).map { number(CFTreeGetChildAtIndex(root, $0)) }, [1, 2, 3], "sorted children"); same(number(CFTreeGetParent(CFTreeGetFirstChild(root))), 100, "parent")

    let bits = CFBitVectorCreateMutable(nil, 0)!; CFBitVectorSetCount(bits, 10); CFBitVectorSetBitAtIndex(bits, 4, 1)
    same(CFBitVectorGetBitAtIndex(bits, 4), 1, "bit"); same(CFBitVectorGetCountOfBit(bits, CFRangeMake(0, 10), 1), 1, "bits set")
  }

  static func values() {
  let lent = (0..<20).map { Unmanaged.passUnretained(URL(fileURLWithPath: "/tmp/bank \($0).sf2") as CFURL) }, name = Unmanaged.passUnretained("a name that is long enough" as CFString)
  let busy = (0..<2000).map { NSString(string: "other object \($0)") }
  check(lent.enumerated().allSatisfy { ($1.takeUnretainedValue() as URL).path == "/tmp/bank \($0).sf2" } && name.takeUnretainedValue() as String == "a name that is long enough" && busy.count == 2000, "objects from a cast, lent to C")

    var n: Int32 = 1234; let number = CFNumberCreate(nil, .sInt32Type, &n)!
    var back = 0.0; same(CFNumberGetValue(number, .doubleType, &back), true, "number"); same(back, 1234, "number as double")
    same(CFNumberIsFloatType(1.5 as NSNumber), true, "is a float"); same(CFNumberCompare(1 as NSNumber, 2 as NSNumber, nil), .compareLessThan, "compare numbers")
    same(CFBooleanGetValue(kCFBooleanTrue), true, "true")
    let uuid = CFUUIDCreateFromString(nil, "68753A44-4D6F-1226-9C60-0050E4C00067" as NSString)!
    same(CFUUIDCreateString(nil, uuid) as String?, "68753A44-4D6F-1226-9C60-0050E4C00067", "UUID")
    let bytes = CFUUIDGetUUIDBytes(uuid); same([bytes.byte0, bytes.byte1, bytes.byte8, bytes.byte15], [0x68, 0x75, 0x9c, 0x67], "UUID bytes")
    same(CFEqual(CFUUIDCreateFromUUIDBytes(nil, bytes), uuid), true, "UUID from bytes"); same(CFGetTypeID(uuid), CFUUIDGetTypeID(), "UUID type")
    same(CFEqual(CFUUIDCreate(nil), uuid), false, "new UUID")
    let url = CFURLCreateWithString(nil, "https://example.com:81/a/b.txt?q=1#f" as NSString, nil)!
    same(CFURLCopyHostName(url) as String?, "example.com", "host"); same(CFURLGetPortNumber(url), 81, "port"); same(CFURLCopyPathExtension(url) as String?, "txt", "extension")
    same(CFURLCopyLastPathComponent(url) as String?, "b.txt", "last part"); same(CFURLGetString(url) as String?, "https://example.com:81/a/b.txt?q=1#f", "whole")
    same(CFURLCreateStringByAddingPercentEscapes(nil, "a b&c" as NSString, nil, "&" as NSString, CFStringBuiltInEncodings.UTF8.rawValue) as String?, "a%20b%26c", "escapes")
    let data = CFDataCreateMutable(nil, 0)!; CFDataAppendBytes(data, [1, 2, 3, 4], 4); CFDataDeleteBytes(data, CFRangeMake(1, 2)); same((data as Data).hex, "0104", "data")
    let list: NSDictionary = ["a": 1, "b": ["x", "y"]]
    let xml = CFPropertyListCreateData(nil, list, .xmlFormat_v1_0, 0, nil)
    let read = xml.flatMap { CFPropertyListCreateWithData(nil, $0.takeRetainedOrSelf, 0, nil, nil) }
    same((read?.takeRetainedOrSelf as? NSDictionary)?["a"] as? Int, 1, "property list")
    let error = CFErrorCreate(nil, kCFErrorDomainPOSIX, 2, nil)!; same(CFErrorGetDomain(error) as String?, NSPOSIXErrorDomain, "error domain"); same(CFErrorGetCode(error), 2, "error code")
    same(CFSwapInt32HostToBig(0x01020304), 0x04030201, "swapped"); same(CFConvertFloat32SwappedToHost(CFConvertFloat32HostToSwapped(1.5)), 1.5, "swapped float"); same(CFByteOrderGetCurrent(), 1, "byte order")
  }

  static func times() {
    let zone = NSTimeZone(name: "UTC")!
    same(CFGregorianDateGetAbsoluteTime(.init(year: 2001, month: 1, day: 2, hour: 0, minute: 0, second: 1.5), zone), 86401.5, "Gregorian date")
    let date = CFAbsoluteTimeGetGregorianDate(86401.5, zone); same([Int(date.year), Int(date.month), Int(date.day), Int(date.hour)], [2001, 1, 2, 0], "back"); same(date.second, 1.5, "seconds")
    same(CFDateGetAbsoluteTime(CFDateCreate(nil, 5)), 5, "date"); same(CFDateCompare(CFDateCreate(nil, 5), CFDateCreate(nil, 6), nil), .compareLessThan, "compare dates")
    let formatter = CFDateFormatterCreate(nil, CFLocaleCreate(nil, CFLocaleIdentifier("en_US" as NSString)), .noStyle, .noStyle)!
    CFDateFormatterSetFormat(formatter, "yyyy-MM-dd HH:mm" as NSString); CFDateFormatterSetProperty(formatter, CFDateFormatterKey.timeZone.rawValue, zone)
    same(CFDateFormatterCreateStringWithAbsoluteTime(nil, formatter, 86400) as String?, "2001-01-02 00:00", "formatted date")
    let numbers = CFNumberFormatterCreate(nil, CFLocaleCreate(nil, CFLocaleIdentifier("de_DE" as NSString)), .decimalStyle)!
    same(CFNumberFormatterCreateStringWithNumber(nil, numbers, 1234.5 as NSNumber) as String?, "1.234,5", "formatted number")
  }

  static func runLoops() {
    let loop = CFRunLoopGetCurrent()!
    var context = CFRunLoopTimerContext(); context.info = UnsafeMutableRawPointer(bitPattern: 3); context.release = { _ in released += 1 }
    var timer: CFRunLoopTimer? = CFRunLoopTimerCreate(nil, CFAbsoluteTimeGetCurrent() + 0.01, 0.01, 0, 0, { timer, info in fired += Int(bitPattern: info); if fired >= 9 { CFRunLoopStop(CFRunLoopGetCurrent()) } }, &context)
    CFRunLoopAddTimer(loop, timer, .defaultMode); same(CFRunLoopContainsTimer(loop, timer, .defaultMode), true, "timer added")
    same(CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 5, false), .stopped, "stopped"); same(fired, 9, "timer fired")
    var shown = CFRunLoopTimerContext(); CFRunLoopTimerGetContext(timer, &shown); same(shown.info, UnsafeMutableRawPointer(bitPattern: 3), "timer context")
    CFRunLoopTimerInvalidate(timer); same(CFRunLoopTimerIsValid(timer), false, "invalid"); timer = nil; same(released, 1, "context let go")
    var activities: [CFRunLoopActivity] = []
    let observer = CFRunLoopObserverCreateWithHandler(nil, CFRunLoopActivity.allActivities.rawValue, true, 0) { _, activity in activities.append(activity) }
    CFRunLoopAddObserver(loop, observer, .defaultMode)
    let once = CFRunLoopTimerCreateWithHandler(nil, CFAbsoluteTimeGetCurrent() + 0.01, 0, 0, 0) { _ in fired = 100 }; CFRunLoopAddTimer(loop, once, .defaultMode)
    CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0.05, false); CFRunLoopRemoveObserver(loop, observer, .defaultMode)
    same(fired, 100, "handler fired"); same(activities.first, .entry, "entry"); same(activities.last, .exit, "exit"); same(activities.contains(.beforeWaiting), true, "waited")
    var performed: [String] = []
    var source = CFRunLoopSourceContext(); source.schedule = { _, loop, mode in performed.append("schedule \(mode!.rawValue)") }; source.perform = { _ in performed.append("perform") }; source.cancel = { _, _, _ in performed.append("cancel") }
    let made = CFRunLoopSourceCreate(nil, 0, &source)!; CFRunLoopAddSource(loop, made, .defaultMode); CFRunLoopSourceSignal(made); CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0.01, true); CFRunLoopRemoveSource(loop, made, .defaultMode)
    same(performed, ["schedule kCFRunLoopDefaultMode", "perform", "cancel"], "source")
  }

  static func streams() {
    var ends: [Int32] = [0, 0]; socketpair(AF_UNIX, Int32(SOCK_STREAM.rawValue), 0, &ends)
    var read: Unmanaged<CFReadStream>?, write: Unmanaged<CFWriteStream>?, write2: Unmanaged<CFWriteStream>?
    CFStreamCreatePairWithSocket(nil, ends[0], &read, nil); CFStreamCreatePairWithSocket(nil, ends[1], nil, &write)
    let input = read!.takeRetainedValue(), output = write!.takeRetainedValue(); _ = write2; write2 = nil
    var got = Data()
    CFReadStreamSetClient(input, CFStreamEventType([.openCompleted, .hasBytesAvailable]).rawValue, { stream, event, _ in
      if event == .openCompleted { seen.append("open") }
      if event == .hasBytesAvailable { seen.append("bytes"); CFRunLoopStop(CFRunLoopGetCurrent()) }
    }, nil)
    seen = []
    CFReadStreamScheduleWithRunLoop(input, CFRunLoopGetCurrent(), .defaultMode); same(CFReadStreamOpen(input), true, "open to read"); same(CFWriteStreamOpen(output), true, "open to write")
    same(CFWriteStreamWrite(output, [104, 105], 2), 2, "written"); CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 5, false)
    same(seen, ["open", "bytes"], "events")
    var buffer = [UInt8](repeating: 0, count: 10); let n = CFReadStreamRead(input, &buffer, 10); got.append(contentsOf: buffer.prefix(max(0, n))); same(String(decoding: got, as: UTF8.self), "hi", "read")
    CFReadStreamClose(input); CFWriteStreamClose(output); same(CFReadStreamGetStatus(input), .closed, "closed"); close(ends[0]); close(ends[1])
    let memory = CFWriteStreamCreateWithAllocatedBuffers(nil, nil)!; CFWriteStreamOpen(memory); CFWriteStreamWrite(memory, [1, 2, 3], 3)
    same((CFWriteStreamCopyProperty(memory, .dataWritten) as? Data)?.hex, "010203", "in memory")

    // To a host, through a server of our own
    let listener = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0); var at = sockaddr_in(); at.sin_family = sa_family_t(AF_INET); at.sin_addr.s_addr = inet_addr("127.0.0.1"); var size = socklen_t(MemoryLayout<sockaddr_in>.size)
    withUnsafeMutablePointer(to: &at) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(listener, $0, size); listen(listener, 1); getsockname(listener, $0, &size) } }
    let number = UInt32(UInt16(bigEndian: at.sin_port))
    Thread.detachNewThread { let one = accept(listener, nil, nil); var bytes = [UInt8](repeating: 0, count: 100); let n = recv(one, &bytes, 100, 0); send(one, Array(bytes.prefix(n).reversed()), n, 0); close(one) }
    var hostRead: Unmanaged<CFReadStream>?, hostWrite: Unmanaged<CFWriteStream>?
    CFStreamCreatePairWithSocketToHost(nil, "127.0.0.1" as NSString, number, &hostRead, &hostWrite)
    let from = hostRead!.takeRetainedValue(), to = hostWrite!.takeRetainedValue(); seen = []
    CFReadStreamSetClient(from, CFStreamEventType([.openCompleted, .hasBytesAvailable, .endEncountered, .errorOccurred]).rawValue, { stream, event, _ in
      switch event {
      case .openCompleted: seen.append("open")
      case .hasBytesAvailable: var bytes = [UInt8](repeating: 0, count: 100); let n = CFReadStreamRead(stream, &bytes, 100); seen.append(String(decoding: bytes.prefix(max(n, 0)), as: UTF8.self))
      default: seen.append(event == .endEncountered ? "end" : "error"); CFRunLoopStop(CFRunLoopGetCurrent())
      }
    }, nil)
    CFWriteStreamSetClient(to, CFStreamEventType.canAcceptBytes.rawValue, { stream, _, _ in CFWriteStreamWrite(stream, Array("hello".utf8), 5); CFWriteStreamSetClient(stream, 0, nil, nil) }, nil)
    CFReadStreamScheduleWithRunLoop(from, CFRunLoopGetCurrent(), .commonModes); CFWriteStreamScheduleWithRunLoop(to, CFRunLoopGetCurrent(), .commonModes)
    same(CFReadStreamOpen(from) && CFWriteStreamOpen(to), true, "opening"); CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 5, false)
    same(seen, ["open", "olleh", "end"], "with a host"); same(CFReadStreamGetStatus(from), .atEnd, "at its end"); same(CFReadStreamCopyProperty(from, .socketRemotePortNumber) as? Int, Int(number), "remote port")
    CFReadStreamClose(from); CFWriteStreamClose(to); close(listener)
    CFStreamCreatePairWithSocketToHost(nil, "127.0.0.1" as NSString, number, &hostRead, nil); let refused = hostRead!.takeRetainedValue()
    CFReadStreamOpen(refused); var none = [UInt8](repeating: 0, count: 1); same(CFReadStreamRead(refused, &none, 1), -1, "refused"); same(CFReadStreamCopyError(refused).map { CFErrorGetCode($0) }, Int(ECONNREFUSED), "why")

    // A server socket on the run loop
    var port: UInt16 = 0
    let server = CFSocketCreate(nil, AF_INET, Int32(SOCK_STREAM.rawValue), 6, CFSocketCallBackType.acceptCallBack.rawValue, { _, type, _, data, _ in
      seen = [type == .acceptCallBack ? "accept" : "other"]; close(data!.load(as: Int32.self)); CFRunLoopStop(CFRunLoopGetCurrent())
    }, nil)!
    var address = sockaddr_in(); address.sin_family = sa_family_t(AF_INET); address.sin_addr.s_addr = inet_addr("127.0.0.1")
    same(CFSocketSetAddress(server, withUnsafeBytes(of: &address) { NSData(bytes: $0.baseAddress!, length: $0.count) }), .success, "bound")
    (CFSocketCopyAddress(server) as Data).withUnsafeBytes { port = $0.load(as: sockaddr_in.self).sin_port }
    CFRunLoopAddSource(CFRunLoopGetCurrent(), CFSocketCreateRunLoopSource(nil, server, 0), .defaultMode)
    address.sin_port = port; let client = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
    _ = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(client, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
    CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 5, false); same(seen, ["accept"], "connection"); CFSocketInvalidate(server); same(CFSocketIsValid(server), false, "socket closed"); close(client)
  }

  /// Two programs with one home folder, as an app and its widgets: here the other one is a socket in the folder.
  static func signals() {
    let home = NSTemporaryDirectory() + "signals-\(getpid())", folder = home + "/.simbuild-signals"
    try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(atPath: home) }
    FileManager.default.createFile(atPath: home + "/.simbuild-container", contents: nil)
    let old = getenv("CFFIXED_USER_HOME").map { String(cString: $0) }; setenv("CFFIXED_USER_HOME", home, 1); defer { if let old { setenv("CFFIXED_USER_HOME", old, 1) } else { unsetenv("CFFIXED_USER_HOME") } }
    func with<R>(_ name: String, _ body: (UnsafePointer<sockaddr>, socklen_t) -> R) -> R {
      var it = sockaddr_un(); it.sun_family = sa_family_t(AF_UNIX); withUnsafeMutableBytes(of: &it.sun_path) { $0.copyBytes(from: "\(folder)/\(name)".utf8.prefix($0.count - 1)) }
      return withUnsafePointer(to: it) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
    }
    let other = socket(AF_UNIX, Int32(SOCK_DGRAM.rawValue | SOCK_NONBLOCK.rawValue), 0); defer { close(other) }
    same(with("other") { bind(other, $0, $1) }, 0, "the other program listens")
    seen = []; let me = UnsafeRawPointer(bitPattern: 2), center = CFNotificationCenterGetDarwinNotifyCenter()!
    CFNotificationCenterAddObserver(center, me, { _, _, name, _, _ in seen.append("\(name!.rawValue)") }, "com.example.from" as NSString, nil, .deliverImmediately)
    let word = Array("com.example.from".utf8); same(with("\(getpid())") { sendto(other, word, word.count, 0, $0, $1) }, word.count, "sent to this program")
    for _ in 0..<50 where seen.isEmpty { CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0.02, false) }
    same(seen, ["com.example.from"], "heard from the other program")
    CFNotificationCenterPostNotification(center, .init("com.example.to" as NSString), nil, nil, true)
    var bytes = [UInt8](repeating: 0, count: 100); let count = recv(other, &bytes, 100, 0)
    same(String(decoding: bytes.prefix(max(0, count)), as: UTF8.self), "com.example.to", "told the other program"); CFNotificationCenterRemoveEveryObserver(center, me)
  }

  static func notifications() {
    seen = []
    let me = UnsafeRawPointer(bitPattern: 1), center = CFNotificationCenterGetDarwinNotifyCenter()!
    CFNotificationCenterAddObserver(center, me, { _, observer, name, _, info in seen.append("\(name!.rawValue) \(Int(bitPattern: observer)) \(info == nil)") }, "com.example.ping" as NSString, nil, .deliverImmediately)
    CFNotificationCenterPostNotification(center, .init("com.example.ping" as NSString), nil, ["a": 1] as NSDictionary, true); same(seen, [], "not at once"); CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0.05, false); same(seen, ["com.example.ping 1 true"], "Darwin notification")
    CFNotificationCenterRemoveObserver(center, me, .init("com.example.ping" as NSString), nil); CFNotificationCenterPostNotification(center, .init("com.example.ping" as NSString), nil, nil, true); CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0.05, false); same(seen.count, 1, "removed")
    let local = CFNotificationCenterGetLocalCenter()!
    CFNotificationCenterAddObserver(local, me, { _, _, name, _, info in seen.append("\(info?["a"] ?? "-")") }, "local" as NSString, nil, .deliverImmediately)
    NotificationCenter.default.post(name: .init("local"), object: nil, userInfo: ["a": 5]); same(seen.last, "5", "from NotificationCenter"); CFNotificationCenterRemoveEveryObserver(local, me)
  }

  static func tokens() {
    func all(_ text: String, _ unit: CFOptionFlags) -> [String] {
      let t = CFStringTokenizerCreate(nil, text as NSString, CFRangeMake(0, text.utf16.count), unit, CFLocaleCopyCurrent()); var out: [String] = []
      while CFStringTokenizerAdvanceToNextToken(t) != [] { let r = CFStringTokenizerGetCurrentTokenRange(t); out.append((text as NSString).substring(with: NSRange(location: r.location, length: r.length))) }
      return out
    }
    same(all("Hello, big world 42.", kCFStringTokenizerUnitWord), ["Hello", "big", "world", "42"], "words")
    same(all("One. Two! Three", kCFStringTokenizerUnitSentence), ["One. ", "Two! ", "Three"], "sentences"); same(all("a\nb\n\nc", kCFStringTokenizerUnitParagraph), ["a\n", "b\n", "\n", "c"], "paragraphs")
    let t = CFStringTokenizerCreate(nil, "Привет мир" as NSString, CFRangeMake(0, 10), kCFStringTokenizerUnitWord, nil)
    same(CFStringTokenizerGoToTokenAtIndex(t, 8), .normal, "token at"); same(CFStringTokenizerCopyCurrentTokenAttribute(t, kCFStringTokenizerAttributeLatinTranscription) as? String, "mir", "Latin")
  }

  /// A port answers what is sent to its name, also while the sender waits on its own thread.
  static func ports() {
    final class Box: @unchecked Sendable { var got: [Int32] = [] }
    let box = Box(), answer: CFMessagePortCallBack = { _, id, data, _ in box.got.append(id); return data.map { Unmanaged.passRetained($0) } }
    same(CFMessagePortCreateRemote(nil, "nobody" as NSString) == nil, true, "a port that nobody made")
    let local = CFMessagePortCreateLocal(nil, "echo" as NSString, answer, nil, nil)!
    CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMessagePortCreateRunLoopSource(nil, local, 0), .commonModes)
    let remote = CFMessagePortCreateRemote(nil, "echo" as NSString)!, data = NSData(bytes: [7, 8] as [UInt8], length: 2)
    var back: Unmanaged<CFData>?
    same(CFMessagePortSendRequest(remote, 1, data, 1, 1, CFRunLoopMode.defaultMode.rawValue, &back), kCFMessagePortSuccess, "sent from the same thread")
    same((back?.takeRetainedValue()).map { CFDataGetLength($0) }, 2, "its answer")
    final class Done: @unchecked Sendable { var status: Int32 = 99 }
    let done = Done(); nonisolated(unsafe) let other = remote
    Thread.detachNewThread { done.status = CFMessagePortSendRequest(other, 2, nil, 1, 5, CFRunLoopMode.defaultMode.rawValue, nil) }
    let end = Date() + 5; while done.status == 99, Date() < end { CFRunLoopRunInMode(.defaultMode, 0.05, false) }
    same(done.status, kCFMessagePortSuccess, "sent from another thread"); same(box.got, [1, 2], "messages")
    CFMessagePortInvalidate(local); same(CFMessagePortSendRequest(remote, 3, nil, 1, 1, nil, nil), kCFMessagePortIsInvalid, "sent to a port that is gone")
  }

  static func smaller() {
    let set = CFCharacterSetCreateWithCharactersInString(nil, "abc" as NSString)!; same(CFCharacterSetIsCharacterMember(set, 98), true, "character set"); same(CFCharacterSetIsCharacterMember(CFCharacterSetGetPredefined(.decimalDigit), 53), true, "digits")
    same(CFLocaleGetIdentifier(CFLocaleCreate(nil, CFLocaleIdentifier("fr_FR" as NSString)))?.rawValue as String?, "fr_FR", "locale")
    let zone = CFTimeZoneCreateWithTimeIntervalFromGMT(nil, 3600)!; same(CFTimeZoneGetSecondsFromGMT(zone, 0), 3600, "time zone")
    let styled = CFAttributedStringCreateMutable(nil, 0)!; CFAttributedStringReplaceString(styled, CFRangeMake(0, 0), "abcd" as NSString); CFAttributedStringSetAttribute(styled, CFRangeMake(1, 2), "key" as NSString, 9 as NSNumber)
    same(styled.attribute(NSAttributedString.Key("key"), at: 1, effectiveRange: nil) as? Int, 9, "attribute"); same(styled.attribute(NSAttributedString.Key("key"), at: 3, effectiveRange: nil) == nil, true, "outside it")
    CFPreferencesSetAppValue("tapsim-test" as NSString, "yes" as NSString, kCFPreferencesCurrentApplication); same(CFPreferencesCopyAppValue("tapsim-test" as NSString, kCFPreferencesCurrentApplication) as? String, "yes", "preferences")
    CFPreferencesSetAppValue("tapsim-test" as NSString, nil, kCFPreferencesCurrentApplication)
    same(CFBundleGetMainBundle() != nil, true, "main bundle")
    same(CFGetTypeID("x" as NSString), CFStringGetTypeID(), "string type"); same(CFGetTypeID(CFArrayCreate(nil, nil, 0, &kCFTypeArrayCallBacks)), CFArrayGetTypeID(), "array type")
  }
}
extension Unmanaged where Instance: AnyObject { var takeRetainedOrSelf: Instance { takeRetainedValue() } }
extension NSObject { @_disfavoredOverload var takeRetainedOrSelf: NSObject { self } }
