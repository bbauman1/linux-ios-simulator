import Foundation

// Timers, observers, sources, sockets and streams that call back. Core Foundation gets a function of ours and an object
// that holds the caller's function and context, because the objects it passes have to become Swift ones first.

public typealias CFContextRetain = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFContextRelease = @convention(c) (UnsafeRawPointer?) -> Void
public typealias CFContextDescribe = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public struct CFRunLoopTimerContext {
  public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: CFContextRetain?, release: CFContextRelease?, copyDescription: CFContextDescribe?
  public init() {}
  public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: CFContextRetain?, release: CFContextRelease?, copyDescription: CFContextDescribe?) { self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription }
}
public typealias CFRunLoopObserverContext = CFRunLoopTimerContext
public typealias CFSocketContext = CFRunLoopTimerContext
public struct CFStreamClientContext {
  public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)?, release: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?, copyDescription: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeRawPointer?)?
  public init() {}
  public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?)?, release: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?, copyDescription: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeRawPointer?)?) { self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription }
}
public struct CFRunLoopSourceContext {
  public var version: CFIndex = 0, info: UnsafeMutableRawPointer?, retain: CFContextRetain?, release: CFContextRelease?, copyDescription: CFContextDescribe?, equal: CFArrayEqualCallBack?, hash: CFDictionaryHashCallBack?
  public var schedule: ((UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)?, cancel: ((UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)?, perform: ((UnsafeMutableRawPointer?) -> Void)?
  public init() {}
  public init(version: CFIndex, info: UnsafeMutableRawPointer!, retain: CFContextRetain?, release: CFContextRelease?, copyDescription: CFContextDescribe?, equal: CFArrayEqualCallBack?, hash: CFDictionaryHashCallBack?, schedule: ((UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)?, cancel: ((UnsafeMutableRawPointer?, CFRunLoop?, CFRunLoopMode?) -> Void)?, perform: ((UnsafeMutableRawPointer?) -> Void)?) {
    self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription; self.equal = equal; self.hash = hash; self.schedule = schedule; self.cancel = cancel; self.perform = perform
  }
}
public typealias CFRunLoopTimerCallBack = (CFRunLoopTimer?, UnsafeMutableRawPointer?) -> Void
public typealias CFRunLoopObserverCallBack = (CFRunLoopObserver?, CFRunLoopActivity, UnsafeMutableRawPointer?) -> Void
public typealias CFSocketCallBack = (CFSocket?, CFSocketCallBackType, CFData?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void
public typealias CFReadStreamClientCallBack = (CFReadStream?, CFStreamEventType, UnsafeMutableRawPointer?) -> Void
public typealias CFWriteStreamClientCallBack = (CFWriteStream?, CFStreamEventType, UnsafeMutableRawPointer?) -> Void
public struct CFSocketCallBackType: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let readCallBack = Self(rawValue: 1), acceptCallBack = Self(rawValue: 2), dataCallBack = Self(rawValue: 3), connectCallBack = Self(rawValue: 4), writeCallBack = Self(rawValue: 8) }
public struct CFStreamEventType: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let openCompleted = Self(rawValue: 1), hasBytesAvailable = Self(rawValue: 2), canAcceptBytes = Self(rawValue: 4), errorOccurred = Self(rawValue: 8), endEncountered = Self(rawValue: 16) }
public let kCFSocketAutomaticallyReenableReadCallBack: CFOptionFlags = 1, kCFSocketAutomaticallyReenableAcceptCallBack: CFOptionFlags = 2, kCFSocketAutomaticallyReenableDataCallBack: CFOptionFlags = 3, kCFSocketAutomaticallyReenableWriteCallBack: CFOptionFlags = 8, kCFSocketLeaveErrors: CFOptionFlags = 64, kCFSocketCloseOnInvalidate: CFOptionFlags = 128

private class Holder {
  let call: Any, info: UnsafeMutableRawPointer?, let_go: () -> Void
  init(_ call: Any, _ context: CFRunLoopTimerContext?) {
    self.call = call
    info = context.flatMap { c in c.retain.map { UnsafeMutableRawPointer(mutating: $0(c.info)) } ?? c.info }
    let info = info; let_go = { context?.release?(info) }
  }
  init(_ call: Any, stream context: CFStreamClientContext?) {
    self.call = call
    info = context.flatMap { c in c.retain.map { $0(c.info) } ?? c.info }
    let info = info; let_go = { context?.release?(info) }
  }
  deinit { let_go() }
  static func of(_ raw: UnsafeRawPointer?) -> Holder { Unmanaged<Holder>.fromOpaque(raw!).takeUnretainedValue() }
}
private let retainHolder: CFContextRetain = { UnsafeRawPointer(Unmanaged<Holder>.fromOpaque($0!).retain().toOpaque()) }
private let releaseHolder: CFContextRelease = { Unmanaged<Holder>.fromOpaque($0!).release() }
/// Calls `make` with a context for Core Foundation that holds the caller's.
private func holding<T>(_ holder: Holder, _ make: (UnsafeRawPointer) -> T) -> T {
  withExtendedLifetime(holder) { withUnsafePointer(to: CFRunLoopTimerContext(version: 0, info: Unmanaged.passUnretained(holder).toOpaque(), retain: retainHolder, release: releaseHolder, copyDescription: nil)) { make(UnsafeRawPointer($0)) } }
}
typealias Made = UnsafeMutableRawPointer
private func shown<C>(_ into: UnsafeMutablePointer<C>?, _ read: (UnsafeMutableRawPointer) -> Void) -> Holder {
  var mine = CFRunLoopTimerContext(); read(&mine); return Holder.of(mine.info)
}

// MARK: Timers and observers

@_silgen_name("CFRunLoopTimerCreate") private func timerCreate(_ a: Raw?, _ at: Double, _ every: Double, _ flags: UInt, _ order: Int, _ call: @convention(c) (Made?, Made?) -> Void, _ c: Raw?) -> Made?
@_silgen_name("CFRunLoopTimerGetContext") private func timerContext(_ t: Raw, _ c: Made)
@_silgen_name("CFRunLoopObserverCreate") private func observerCreate(_ a: Raw?, _ activities: UInt, _ repeats: UInt8, _ order: Int, _ call: @convention(c) (Made?, UInt, Made?) -> Void, _ c: Raw?) -> Made?
@_silgen_name("CFRunLoopObserverGetContext") private func observerContext(_ t: Raw, _ c: Made)

public func CFRunLoopTimerCreate(_ allocator: CFAllocator!, _ fireDate: CFAbsoluteTime, _ interval: CFTimeInterval, _ flags: CFOptionFlags, _ order: CFIndex, _ callout: CFRunLoopTimerCallBack!, _ context: UnsafeMutablePointer<CFRunLoopTimerContext>!) -> CFRunLoopTimer! {
  holding(Holder(callout!, context?.pointee)) { mine in
    timerCreate(nil, fireDate, interval, flags, order, { timer, info in let held = Holder.of(info); (held.call as! CFRunLoopTimerCallBack)(timer.map { CFRunLoopTimer($0, owned: false) }, held.info) }, mine).map { CFRunLoopTimer($0, owned: true) }
  }
}
public func CFRunLoopTimerCreateWithHandler(_ allocator: CFAllocator!, _ fireDate: CFAbsoluteTime, _ interval: CFTimeInterval, _ flags: CFOptionFlags, _ order: CFIndex, _ block: ((CFRunLoopTimer?) -> Void)!) -> CFRunLoopTimer! {
  let block = block!; return CFRunLoopTimerCreate(allocator, fireDate, interval, flags, order, { timer, _ in block(timer) }, nil)
}
public func CFRunLoopTimerGetContext(_ timer: CFRunLoopTimer!, _ context: UnsafeMutablePointer<CFRunLoopTimerContext>!) { context.pointee.info = shown(context) { timerContext(timer.raw, $0) }.info }
public func CFRunLoopObserverCreate(_ allocator: CFAllocator!, _ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ callout: CFRunLoopObserverCallBack!, _ context: UnsafeMutablePointer<CFRunLoopObserverContext>!) -> CFRunLoopObserver! {
  holding(Holder(callout!, context?.pointee)) { mine in
    observerCreate(nil, activities, repeats ? 1 : 0, order, { observer, activity, info in let held = Holder.of(info); (held.call as! CFRunLoopObserverCallBack)(observer.map { CFRunLoopObserver($0, owned: false) }, CFRunLoopActivity(rawValue: activity & 0xffff_ffff), held.info) }, mine).map { CFRunLoopObserver($0, owned: true) }
  }
}
public func CFRunLoopObserverCreateWithHandler(_ allocator: CFAllocator!, _ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ block: ((CFRunLoopObserver?, CFRunLoopActivity) -> Void)!) -> CFRunLoopObserver! {
  let block = block!; return CFRunLoopObserverCreate(allocator, activities, repeats, order, { observer, activity, _ in block(observer, activity) }, nil)
}
public func CFRunLoopObserverGetContext(_ observer: CFRunLoopObserver!, _ context: UnsafeMutablePointer<CFRunLoopObserverContext>!) { context.pointee.info = shown(context) { observerContext(observer.raw, $0) }.info }

// MARK: Sources

private struct SourceContext {
  var version = 0, info: UnsafeMutableRawPointer?, retain: CFContextRetain?, release: CFContextRelease?, describe: CFContextDescribe?, equal: CFArrayEqualCallBack?, hash: CFDictionaryHashCallBack?
  var schedule: (@convention(c) (Made?, Made?, Raw?) -> Void)?, cancel: (@convention(c) (Made?, Made?, Raw?) -> Void)?, perform: (@convention(c) (Made?) -> Void)?
}
@_silgen_name("CFRunLoopSourceCreate") private func sourceCreate(_ a: Raw?, _ order: Int, _ c: Raw) -> Made?
@_silgen_name("CFRunLoopSourceGetContext") private func sourceContext(_ s: Raw, _ c: Made)
public func CFRunLoopSourceCreate(_ allocator: CFAllocator!, _ order: CFIndex, _ context: UnsafeMutablePointer<CFRunLoopSourceContext>!) -> CFRunLoopSource! {
  let given = context.pointee
  let holder = Holder(given, CFRunLoopTimerContext(version: 0, info: given.info, retain: given.retain, release: given.release, copyDescription: nil))
  return withExtendedLifetime(holder) {
    var mine = SourceContext(); mine.info = Unmanaged.passUnretained(holder).toOpaque(); mine.retain = retainHolder; mine.release = releaseHolder
    mine.schedule = { info, loop, mode in let held = Holder.of(info); (held.call as! CFRunLoopSourceContext).schedule?(held.info, loop.map { CFRunLoop($0, owned: false) }, mode.map { CFRunLoopMode(rawValue: borrowed($0)!) }) }
    mine.cancel = { info, loop, mode in let held = Holder.of(info); (held.call as! CFRunLoopSourceContext).cancel?(held.info, loop.map { CFRunLoop($0, owned: false) }, mode.map { CFRunLoopMode(rawValue: borrowed($0)!) }) }
    mine.perform = { info in let held = Holder.of(info); (held.call as! CFRunLoopSourceContext).perform?(held.info) }
    return sourceCreate(nil, order, &mine).map { CFRunLoopSource($0, owned: true) }
  }
}
public func CFRunLoopSourceGetContext(_ source: CFRunLoopSource!, _ context: UnsafeMutablePointer<CFRunLoopSourceContext>!) {
  var mine = SourceContext(); sourceContext(source.raw, &mine); let held = Holder.of(mine.info)
  context.pointee = held.call as! CFRunLoopSourceContext; context.pointee.info = held.info
}

// MARK: Sockets

private typealias SocketCall = @convention(c) (Made?, UInt, Raw?, Raw?, Made?) -> Void
@_silgen_name("CFSocketCreate") private func socketCreate(_ a: Raw?, _ family: Int32, _ type: Int32, _ proto: Int32, _ types: UInt, _ call: SocketCall, _ c: Raw?) -> Made?
@_silgen_name("CFSocketCreateWithNative") private func socketCreateNative(_ a: Raw?, _ native: Int32, _ types: UInt, _ call: SocketCall, _ c: Raw?) -> Made?
@_silgen_name("CFSocketGetContext") private func socketContext(_ s: Raw, _ c: Made)
private let socketCalled: SocketCall = { socket, type, address, data, info in
  let held = Holder.of(info)
  (held.call as! CFSocketCallBack)(socket.map { CFSocket($0, owned: false) }, CFSocketCallBackType(rawValue: type), borrowed(address), data, held.info)
}
public func CFSocketCreate(_ allocator: CFAllocator!, _ family: Int32, _ type: Int32, _ proto: Int32, _ types: CFOptionFlags, _ callout: CFSocketCallBack!, _ context: UnsafePointer<CFSocketContext>!) -> CFSocket! {
  holding(Holder(callout ?? { _, _, _, _, _ in }, context?.pointee)) { socketCreate(nil, family, type, proto, types, socketCalled, $0).map { CFSocket($0, owned: true) } }
}
public func CFSocketCreateWithNative(_ allocator: CFAllocator!, _ native: CFSocketNativeHandle, _ types: CFOptionFlags, _ callout: CFSocketCallBack!, _ context: UnsafePointer<CFSocketContext>!) -> CFSocket! {
  holding(Holder(callout ?? { _, _, _, _, _ in }, context?.pointee)) { socketCreateNative(nil, native, types, socketCalled, $0).map { CFSocket($0, owned: true) } }
}
public func CFSocketGetContext(_ socket: CFSocket!, _ context: UnsafeMutablePointer<CFSocketContext>!) { context.pointee.info = shown(context) { socketContext(socket.raw, $0) }.info }

// MARK: Streams

@_silgen_name("CFReadStreamSetClient") func readClient(_ s: Raw, _ events: UInt, _ call: (@convention(c) (Made?, UInt, Made?) -> Void)?, _ c: Raw?) -> UInt8
@_silgen_name("CFWriteStreamSetClient") func writeClient(_ s: Raw, _ events: UInt, _ call: (@convention(c) (Made?, UInt, Made?) -> Void)?, _ c: Raw?) -> UInt8
@_silgen_name("CFReadStreamSetDispatchQueue") private func readQueue(_ s: Raw, _ q: Raw?)
@_silgen_name("CFWriteStreamSetDispatchQueue") private func writeQueue(_ s: Raw, _ q: Raw?)

/// A queue in Swift holds the one that C knows, as its only field.
private func inside(_ queue: DispatchQueue?) -> Raw? {
#if SIM_OBJC_RUNTIME
  queue.map { UnsafeRawPointer(Unmanaged.passUnretained($0).toOpaque()) }
#else
  queue.map { Unmanaged.passUnretained($0).toOpaque().load(fromByteOffset: 16, as: Raw.self) }
#endif
}
@discardableResult public func CFReadStreamSetClient(_ stream: CFReadStream!, _ events: CFOptionFlags, _ callout: CFReadStreamClientCallBack!, _ context: UnsafeMutablePointer<CFStreamClientContext>!) -> Bool {
  guard let callout else { return readClient(stream.raw, 0, nil, nil) != 0 }
  return holding(Holder(callout, stream: context?.pointee)) { readClient(stream.raw, events, { stream, event, info in let held = Holder.of(info); (held.call as! CFReadStreamClientCallBack)(stream.map { _ReadStream($0, owned: false) }, CFStreamEventType(rawValue: event), held.info) }, $0) != 0 }
}
@discardableResult public func CFWriteStreamSetClient(_ stream: CFWriteStream!, _ events: CFOptionFlags, _ callout: CFWriteStreamClientCallBack!, _ context: UnsafeMutablePointer<CFStreamClientContext>!) -> Bool {
  guard let callout else { return writeClient(stream.raw, 0, nil, nil) != 0 }
  return holding(Holder(callout, stream: context?.pointee)) { writeClient(stream.raw, events, { stream, event, info in let held = Holder.of(info); (held.call as! CFWriteStreamClientCallBack)(stream.map { _WriteStream($0, owned: false) }, CFStreamEventType(rawValue: event), held.info) }, $0) != 0 }
}
public func CFReadStreamSetDispatchQueue(_ stream: CFReadStream!, _ queue: DispatchQueue!) { readQueue(stream.raw, inside(queue)) }
public func CFWriteStreamSetDispatchQueue(_ stream: CFWriteStream!, _ queue: DispatchQueue!) { writeQueue(stream.raw, inside(queue)) }
// MARK: Notifications

public typealias CFNotificationCallback = @Sendable (CFNotificationCenter?, UnsafeMutableRawPointer?, CFNotificationName?, UnsafeRawPointer?, CFDictionary?) -> Void
public enum CFNotificationSuspensionBehavior: CFIndex, Sendable { case drop = 1, coalesce, hold, deliverImmediately }
public let kCFNotificationDeliverImmediately: CFOptionFlags = 1, kCFNotificationPostToAllSessions: CFOptionFlags = 2
/// The local center is `NotificationCenter.default`. The Darwin center also reaches other programs with the same home folder, see DarwinSignals.swift.
/// It tells its observers on the main run loop, as Apple's does.
public final class CFNotificationCenter: @unchecked Sendable {
  fileprivate struct Entry { let observer: UnsafeRawPointer?, name: CFNotificationName?, object: UnsafeRawPointer?, token: NSObjectProtocol }
  fileprivate let center: NotificationCenter, darwin: Bool
  private let lock = NSLock(); private var entries: [Entry] = []
  fileprivate init(_ center: NotificationCenter, darwin: Bool) { self.center = center; self.darwin = darwin }
  fileprivate func add(_ entry: Entry) { lock.withLock { entries.append(entry) } }
  fileprivate func remove(where test: (Entry) -> Bool) {
    let gone = lock.withLock { let gone = entries.filter(test); entries.removeAll(where: test); return gone }
    for entry in gone { center.removeObserver(entry.token) }
  }
}
private let localCenter = CFNotificationCenter(.default, darwin: false), darwinCenter = CFNotificationCenter(NotificationCenter(), darwin: true)
public func CFNotificationCenterGetLocalCenter() -> CFNotificationCenter! { localCenter }
public func CFNotificationCenterGetDarwinNotifyCenter() -> CFNotificationCenter! { darwinCenter }
public func CFNotificationCenterAddObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ callBack: CFNotificationCallback!, _ name: CFString!, _ object: UnsafeRawPointer!, _ behavior: CFNotificationSuspensionBehavior) {
  let object = center.darwin ? nil : object, callBack = callBack!, center = center!
  if center.darwin { let posts = center.center; DarwinSignals.shared.listen("CoreFoundation") { name in DispatchQueue.main.async { posts.post(name: NSNotification.Name(name), object: nil) } } }
  let filter: Any? = object.map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() }
  nonisolated(unsafe) let observer = observer, call = callBack
  let token = center.center.addObserver(forName: name.map { NSNotification.Name($0 as String) }, object: filter, queue: nil) { [unowned center] note in
    let sender = note.object as AnyObject?
    withExtendedLifetime(sender) { call(center, UnsafeMutableRawPointer(mutating: observer), CFNotificationName(rawValue: note.name.rawValue as NSString), sender.map { UnsafeRawPointer(Unmanaged.passUnretained($0).toOpaque()) }, note.userInfo.map { NSDictionary(dictionary: $0) }) }
  }
  center.add(.init(observer: observer, name: name.map { CFNotificationName(rawValue: $0) }, object: object, token: token))
}
public func CFNotificationCenterRemoveObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!) {
  center.remove { $0.observer == observer && (name == nil || $0.name == name) && (object == nil || center.darwin || $0.object == object) }
}
public func CFNotificationCenterRemoveEveryObserver(_ center: CFNotificationCenter!, _ observer: UnsafeRawPointer!) { center.remove { $0.observer == observer } }
public func CFNotificationCenterPostNotification(_ center: CFNotificationCenter!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!, _ userInfo: CFDictionary!, _ immediately: Bool) {
  var info: [AnyHashable: Any]?
  if let userInfo { info = [:]; userInfo.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? AnyHashable { info![key] = value } } }
  let title = NSNotification.Name(name.rawValue as String)
  if center.darwin { let posts = center.center; DarwinSignals.shared.send(title.rawValue); DispatchQueue.main.async { posts.post(name: title, object: nil) }; return }
  center.center.post(name: title, object: object.map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() }, userInfo: info)
}
public func CFNotificationCenterPostNotificationWithOptions(_ center: CFNotificationCenter!, _ name: CFNotificationName!, _ object: UnsafeRawPointer!, _ userInfo: CFDictionary!, _ options: CFOptionFlags) { CFNotificationCenterPostNotification(center, name, object, userInfo, options & kCFNotificationDeliverImmediately != 0) }
public func CFNotificationCenterGetTypeID() -> CFTypeID { 74 }

// MARK: Tokenizer

@_silgen_name("tapsim_cf_breaks") private func textBreaks(_ kind: Int32, _ locale: UnsafePointer<CChar>, _ text: UnsafePointer<UInt16>, _ length: Int32, _ ends: UnsafeMutablePointer<Int32>, _ kinds: UnsafeMutablePointer<Int32>, _ capacity: Int32) -> Int32
public let kCFStringTokenizerUnitWord: CFOptionFlags = 0, kCFStringTokenizerUnitSentence: CFOptionFlags = 1, kCFStringTokenizerUnitParagraph: CFOptionFlags = 2, kCFStringTokenizerUnitLineBreak: CFOptionFlags = 3, kCFStringTokenizerUnitWordBoundary: CFOptionFlags = 4
public let kCFStringTokenizerAttributeLatinTranscription: CFOptionFlags = 1 << 16, kCFStringTokenizerAttributeLanguage: CFOptionFlags = 1 << 17
public struct CFStringTokenizerTokenType: OptionSet, Sendable { public let rawValue: CFOptionFlags; public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }; public static let normal = Self(rawValue: 1), hasSubTokensMask = Self(rawValue: 2), hasDerivedSubTokensMask = Self(rawValue: 4), hasHasNumbersMask = Self(rawValue: 8), hasNonLettersMask = Self(rawValue: 16), isCJWordMask = Self(rawValue: 32) }
public final class CFStringTokenizer {
  fileprivate var string: NSString, tokens: [(range: NSRange, type: CFStringTokenizerTokenType)] = [], at = -1
  private let unit: CFOptionFlags, locale: String
  fileprivate init(_ string: NSString, _ range: CFRange, _ options: CFOptionFlags, _ locale: String) { self.string = string; unit = options & 0xffff; self.locale = locale; read(range) }
  fileprivate func read(_ range: CFRange) {
    tokens = []; at = -1
    guard range.length > 0 else { return }
    if unit == kCFStringTokenizerUnitParagraph {
      var from = range.location; let end = range.location + range.length
      while from < end { let line = NSIntersectionRange(string.paragraphRange(for: NSRange(location: from, length: 0)), NSRange(location: from, length: end - from)); tokens.append((line, .normal)); from = NSMaxRange(line) }
      return
    }
    var text = [UInt16](repeating: 0, count: range.length); string.getCharacters(&text, range: NSRange(location: range.location, length: range.length))
    var ends = [Int32](repeating: 0, count: range.length + 1), kinds = ends
    let kind: Int32 = unit == kCFStringTokenizerUnitSentence ? 3 : unit == kCFStringTokenizerUnitLineBreak ? 2 : 1
    let count = Int(textBreaks(kind, locale, text, Int32(text.count), &ends, &kinds, Int32(ends.count)))
    var from = 0
    for i in 0..<count {
      let end = Int(ends[i]); defer { from = end }
      // Below 100 are spaces and punctuation, below 200 numbers, and from 400 on kana and ideographs.
      if unit == kCFStringTokenizerUnitWord && kinds[i] < 100 { continue }
      var type = CFStringTokenizerTokenType.normal
      if kind == 1 {
        let letters = text[from..<end]
        if letters.contains(where: { 48...57 ~= $0 }) { type.insert(.hasHasNumbersMask) }
        if String(decoding: letters, as: UTF16.self).unicodeScalars.contains(where: { !$0.properties.isAlphabetic }) { type.insert(.hasNonLettersMask) }
        if kinds[i] >= 400 { type.insert(.isCJWordMask) }
      }
      tokens.append((NSRange(location: range.location + from, length: end - from), type))
    }
  }
}
public func CFStringTokenizerCreate(_ allocator: CFAllocator!, _ string: CFString!, _ range: CFRange, _ options: CFOptionFlags, _ locale: CFLocale!) -> CFStringTokenizer! { CFStringTokenizer(string.copy() as! NSString, range, options, locale.map { ($0 as Locale).identifier } ?? Locale.current.identifier) }
public func CFStringTokenizerSetString(_ tokenizer: CFStringTokenizer!, _ string: CFString!, _ range: CFRange) { tokenizer.string = string.copy() as! NSString; tokenizer.read(range) }
@discardableResult public func CFStringTokenizerAdvanceToNextToken(_ tokenizer: CFStringTokenizer!) -> CFStringTokenizerTokenType {
  guard tokenizer.at + 1 < tokenizer.tokens.count else { tokenizer.at = tokenizer.tokens.count; return [] }
  tokenizer.at += 1; return tokenizer.tokens[tokenizer.at].type
}
@discardableResult public func CFStringTokenizerGoToTokenAtIndex(_ tokenizer: CFStringTokenizer!, _ index: CFIndex) -> CFStringTokenizerTokenType {
  guard let found = tokenizer.tokens.firstIndex(where: { NSLocationInRange(index, $0.range) }) else { return [] }
  tokenizer.at = found; return tokenizer.tokens[found].type
}
public func CFStringTokenizerGetCurrentTokenRange(_ tokenizer: CFStringTokenizer!) -> CFRange {
  guard tokenizer.tokens.indices.contains(tokenizer.at) else { return CFRange(location: kCFNotFound, length: 0) }
  let range = tokenizer.tokens[tokenizer.at].range; return CFRange(location: range.location, length: range.length)
}
/// Gives the token in Latin letters when asked for a transcription. Languages are not told apart here.
public func CFStringTokenizerCopyCurrentTokenAttribute(_ tokenizer: CFStringTokenizer!, _ attribute: CFOptionFlags) -> CFTypeRef! {
  guard attribute == kCFStringTokenizerAttributeLatinTranscription, tokenizer.tokens.indices.contains(tokenizer.at) else { return nil }
  return (tokenizer.string.substring(with: tokenizer.tokens[tokenizer.at].range).applyingTransform(.toLatin, reverse: false)).map { $0 as NSString }
}
public func CFStringTokenizerGetTypeID() -> CFTypeID { 75 }
