import CoreFoundation
import Dispatch
import Foundation

// notify(3): small signals with a name and a number each. The Darwin center of Core Foundation takes them to other programs with the same home folder.

public typealias notify_handler_t = @Sendable (Int32) -> Void
public let NOTIFY_STATUS_OK: Int32 = 0, NOTIFY_STATUS_INVALID_NAME: Int32 = 1, NOTIFY_STATUS_INVALID_TOKEN: Int32 = 2, NOTIFY_STATUS_INVALID_PORT: Int32 = 3
public let NOTIFY_STATUS_INVALID_FILE: Int32 = 4, NOTIFY_STATUS_INVALID_SIGNAL: Int32 = 5, NOTIFY_STATUS_INVALID_REQUEST: Int32 = 6, NOTIFY_STATUS_NOT_AUTHORIZED: Int32 = 7
public let NOTIFY_STATUS_OPT_DISABLE: Int32 = 8, NOTIFY_STATUS_SERVER_NOT_FOUND: Int32 = 9, NOTIFY_STATUS_NULL_INPUT: Int32 = 10, NOTIFY_STATUS_FAILED: Int32 = 1_000_000
public let NOTIFY_REUSE: Int32 = 1, NOTIFY_TOKEN_INVALID: Int32 = -1
public let kNotifyClockSet = "com.apple.system.clock_set", kNotifyTimeZoneChange = "com.apple.system.timezone", kNotifyASLDBUpdate = "com.apple.system.logger.message"
public let kNotifyDSCacheInvalidation = "com.apple.system.DirectoryService.InvalidateCache", kNotifyDSCacheInvalidationGroup = "com.apple.system.DirectoryService.InvalidateCache.group"
public let kNotifyDSCacheInvalidationHost = "com.apple.system.DirectoryService.InvalidateCache.host", kNotifyDSCacheInvalidationService = "com.apple.system.DirectoryService.InvalidateCache.service"
public let kNotifyDSCacheInvalidationUser = "com.apple.system.DirectoryService.InvalidateCache.user"
public let kNotifySCHostNameChange = "com.apple.system.hostname", kNotifySCNetworkChange = "com.apple.system.config.network_change"
public let kNotifyVFSLowDiskSpace = "com.apple.system.lowdiskspace", kNotifyVFSLowDiskSpaceOtherFS = "com.apple.system.lowdiskspace.user", kNotifyVFSLowDiskSpaceRootFS = "com.apple.system.lowdiskspace.system"
public let kNotifyVFSMount = "com.apple.system.kernel.mount", kNotifyVFSUnmount = "com.apple.system.kernel.unmount", kNotifyVFSUpdate = "com.apple.system.kernel.mountupdate"

private final class Center: @unchecked Sendable {
  final class Token: @unchecked Sendable {
    let name: String, tell: (@Sendable (Int32) -> Void)?
    var hasNews = true, pauses = 0, missed = false  // the first check says that there is something new
    init(_ name: String, _ tell: (@Sendable (Int32) -> Void)?) { self.name = name; self.tell = tell }
  }
  static let shared = Center()
  private let lock = NSLock()
  private var tokens: [Int32: Token] = [:], states: [String: UInt64] = [:], last: Int32 = 0, listened: Set<String> = [], own: [String: Int] = [:]

  func add(_ name: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<Int32>?, _ tell: (@Sendable (Int32) -> Void)?) -> UInt32 {
    guard let name, let out else { return UInt32(NOTIFY_STATUS_NULL_INPUT) }
    return add(String(cString: name), out, tell)
  }
  private func add(_ name: String, _ out: UnsafeMutablePointer<Int32>, _ tell: (@Sendable (Int32) -> Void)?) -> UInt32 {
    guard !name.isEmpty else { return UInt32(NOTIFY_STATUS_INVALID_NAME) }
    let isNew = lock.withLock { last += 1; tokens[last] = Token(name, tell); out.pointee = last; return listened.insert(name).inserted }
    // One listener for each name hears what this module and Core Foundation post.
    if isNew { CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, name, _, _ in if let name { Center.shared.heard(name.rawValue as String) } }, name as NSString, nil, .deliverImmediately) }
    return 0
  }
  /// Core Foundation's center tells its observers on the main run loop; what this module posted itself has been passed on by then.
  private func heard(_ name: String) {
    let isOwn = lock.withLock { () -> Bool in guard let count = own[name], count > 0 else { return false }; own[name] = count - 1; return true }
    if !isOwn { posted(name) }
  }
  func post(_ name: String) {
    lock.withLock { if listened.contains(name) { own[name, default: 0] += 1 } }
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName(rawValue: name as NSString), nil, nil, true)
    posted(name)
  }
  private func posted(_ name: String) {
    let calls = lock.withLock { tokens.compactMap { id, token -> (Int32, @Sendable (Int32) -> Void)? in
      guard token.name == name else { return nil }
      if token.pauses > 0 { token.missed = true; return nil }
      token.hasNews = true; return token.tell.map { (id, $0) }
    } }
    for (id, tell) in calls.sorted(by: { $0.0 < $1.0 }) { tell(id) }
  }
  func with(_ id: Int32, _ body: (Token) -> Void) -> UInt32 { lock.withLock { guard let token = tokens[id] else { return UInt32(NOTIFY_STATUS_INVALID_TOKEN) }; body(token); return 0 } }
  func cancel(_ id: Int32) -> UInt32 { lock.withLock { tokens.removeValue(forKey: id) == nil ? UInt32(NOTIFY_STATUS_INVALID_TOKEN) : 0 } }
  func isValid(_ id: Int32) -> Bool { lock.withLock { tokens[id] != nil } }
  func resume(_ id: Int32) -> UInt32 {
    var tell: (@Sendable (Int32) -> Void)?
    let status = with(id) { token in token.pauses = max(0, token.pauses - 1); if token.pauses == 0, token.missed { token.missed = false; token.hasNews = true; tell = token.tell } }
    tell?(id); return status
  }
  func state(_ id: Int32) -> UInt64? { lock.withLock { tokens[id].map { states[$0.name] ?? 0 } } }
  func set(_ id: Int32, _ state: UInt64) -> UInt32 { lock.withLock { guard let token = tokens[id] else { return UInt32(NOTIFY_STATUS_INVALID_TOKEN) }; states[token.name] = state; return 0 } }
}

@discardableResult public func notify_post(_ name: UnsafePointer<CChar>!) -> UInt32 {
  guard let name else { return UInt32(NOTIFY_STATUS_NULL_INPUT) }
  Center.shared.post(String(cString: name)); return 0
}
@discardableResult public func notify_register_check(_ name: UnsafePointer<CChar>!, _ token: UnsafeMutablePointer<Int32>!) -> UInt32 { Center.shared.add(name, token, nil) }
@discardableResult public func notify_register_dispatch(_ name: UnsafePointer<CChar>!, _ token: UnsafeMutablePointer<Int32>!, _ queue: DispatchQueue!, _ handler: notify_handler_t!) -> UInt32 {
  guard let queue, let handler else { return UInt32(NOTIFY_STATUS_NULL_INPUT) }
  return Center.shared.add(name, token) { id in queue.async { if Center.shared.isValid(id) { handler(id) } } }
}
@discardableResult public func notify_register_signal(_ name: UnsafePointer<CChar>!, _ signal: Int32, _ token: UnsafeMutablePointer<Int32>!) -> UInt32 { Center.shared.add(name, token) { _ in kill(getpid(), signal) } }
/// The token is written to the file descriptor each time, its highest byte first. With NOTIFY_REUSE in `flags` it is the one given, otherwise a new one.
@discardableResult public func notify_register_file_descriptor(_ name: UnsafePointer<CChar>!, _ file: UnsafeMutablePointer<Int32>!, _ flags: Int32, _ token: UnsafeMutablePointer<Int32>!) -> UInt32 {
  guard let file else { return UInt32(NOTIFY_STATUS_NULL_INPUT) }
  var out = file.pointee
  if flags & NOTIFY_REUSE == 0 { var ends: [Int32] = [0, 0]; guard pipe(&ends) == 0 else { return UInt32(NOTIFY_STATUS_INVALID_FILE) }; file.pointee = ends[0]; out = ends[1] }
  let end = out
  return Center.shared.add(name, token) { id in var bytes = id.bigEndian; _ = write(end, &bytes, 4) }
}
/// There are no Mach ports on Linux.
@discardableResult public func notify_register_mach_port(_ name: UnsafePointer<CChar>!, _ port: UnsafeMutablePointer<UInt32>!, _ flags: Int32, _ token: UnsafeMutablePointer<Int32>!) -> UInt32 { UInt32(NOTIFY_STATUS_INVALID_PORT) }
@discardableResult public func notify_check(_ token: Int32, _ check: UnsafeMutablePointer<Int32>!) -> UInt32 {
  guard let check else { return UInt32(NOTIFY_STATUS_NULL_INPUT) }
  return Center.shared.with(token) { check.pointee = $0.hasNews ? 1 : 0; $0.hasNews = false }
}
@discardableResult public func notify_cancel(_ token: Int32) -> UInt32 { Center.shared.cancel(token) }
@discardableResult public func notify_suspend(_ token: Int32) -> UInt32 { Center.shared.with(token) { $0.pauses += 1 } }
@discardableResult public func notify_resume(_ token: Int32) -> UInt32 { Center.shared.resume(token) }
@discardableResult public func notify_set_state(_ token: Int32, _ state: UInt64) -> UInt32 { Center.shared.set(token, state) }
@discardableResult public func notify_get_state(_ token: Int32, _ state: UnsafeMutablePointer<UInt64>!) -> UInt32 {
  guard let value = Center.shared.state(token) else { return UInt32(NOTIFY_STATUS_INVALID_TOKEN) }
  state?.pointee = value; return 0
}
public func notify_is_valid_token(_ token: Int32) -> Bool { Center.shared.isValid(token) }
