import CoreFoundation
import Foundation

// Queues of buffers and of pointers.

public typealias CMBuffer = CFTypeRef
public typealias CMBufferGetTimeCallback = @Sendable (CMBuffer, UnsafeMutableRawPointer?) -> CMTime
public typealias CMBufferGetBooleanCallback = @Sendable (CMBuffer, UnsafeMutableRawPointer?) -> Bool
public typealias CMBufferGetSizeCallback = @Sendable (CMBuffer, UnsafeMutableRawPointer?) -> Int
public typealias CMBufferCompareCallback = @Sendable (CMBuffer, CMBuffer, UnsafeMutableRawPointer?) -> CFComparisonResult
public typealias CMBufferGetTimeHandler = (CMBuffer) -> CMTime
public typealias CMBufferGetBooleanHandler = (CMBuffer) -> Bool
public typealias CMBufferGetSizeHandler = (CMBuffer) -> Int
public typealias CMBufferCompareHandler = (CMBuffer, CMBuffer) -> CFComparisonResult
public typealias CMBufferQueueTriggerToken = OpaquePointer
public typealias CMBufferQueueTriggerHandler = (CMBufferQueueTriggerToken) -> Void
public typealias CMBufferQueueTriggerCallback = @Sendable (UnsafeMutableRawPointer?, CMBufferQueueTriggerToken) -> Void
public typealias CMBufferQueueTriggerCondition = Int32
public typealias CMBufferValidationHandler = (CMBufferQueue, CMBuffer) -> OSStatus
public typealias CMBufferValidationCallback = @Sendable (CMBufferQueue, CMBuffer, UnsafeMutableRawPointer?) -> OSStatus
public let kCMBufferQueueTrigger_WhenDurationBecomesLessThan: Int32 = 1, kCMBufferQueueTrigger_WhenDurationBecomesLessThanOrEqualTo: Int32 = 2, kCMBufferQueueTrigger_WhenDurationBecomesGreaterThan: Int32 = 3, kCMBufferQueueTrigger_WhenDurationBecomesGreaterThanOrEqualTo: Int32 = 4
public let kCMBufferQueueTrigger_WhenMinPresentationTimeStampChanges: Int32 = 5, kCMBufferQueueTrigger_WhenMaxPresentationTimeStampChanges: Int32 = 6, kCMBufferQueueTrigger_WhenDataBecomesReady: Int32 = 7, kCMBufferQueueTrigger_WhenEndOfDataReached: Int32 = 8
public let kCMBufferQueueTrigger_WhenReset: Int32 = 9, kCMBufferQueueTrigger_WhenBufferCountBecomesLessThan: Int32 = 10, kCMBufferQueueTrigger_WhenBufferCountBecomesGreaterThan: Int32 = 11, kCMBufferQueueTrigger_WhenDurationBecomesGreaterThanOrEqualToAndBufferCountBecomesGreaterThan: Int32 = 12

private func fault(_ code: OSStatus) -> NSError { NSError(domain: NSOSStatusErrorDomain, code: Int(code)) }
private func status(_ body: () throws -> Void) -> OSStatus { do { try body(); return 0 } catch { return OSStatus(truncatingIfNeeded: (error as NSError).code) } }

public struct CMBufferCallbacks: @unchecked Sendable {
  public var version: UInt32, refcon: UnsafeMutableRawPointer?, getDecodeTimeStamp: CMBufferGetTimeCallback?, getPresentationTimeStamp: CMBufferGetTimeCallback?, getDuration: CMBufferGetTimeCallback
  public var isDataReady: CMBufferGetBooleanCallback?, compare: CMBufferCompareCallback?, dataBecameReadyNotification: Unmanaged<CFString>?, getSize: CMBufferGetSizeCallback?
  public init(version: UInt32, refcon: UnsafeMutableRawPointer?, getDecodeTimeStamp: CMBufferGetTimeCallback?, getPresentationTimeStamp: CMBufferGetTimeCallback?, getDuration: @escaping CMBufferGetTimeCallback, isDataReady: CMBufferGetBooleanCallback?, compare: CMBufferCompareCallback?, dataBecameReadyNotification: Unmanaged<CFString>?, getSize: CMBufferGetSizeCallback?) {
    self.version = version; self.refcon = refcon; self.getDecodeTimeStamp = getDecodeTimeStamp; self.getPresentationTimeStamp = getPresentationTimeStamp; self.getDuration = getDuration
    self.isDataReady = isDataReady; self.compare = compare; self.dataBecameReadyNotification = dataBecameReadyNotification; self.getSize = getSize
  }
}

public final class CMBufferQueue: NSObject, @unchecked Sendable {
  public typealias TriggerToken = CMBufferQueueTriggerToken
  public enum TriggerCondition: Sendable {
    case whenDurationBecomesLessThan(CMTime), whenDurationBecomesLessThanOrEqualTo(CMTime), whenDurationBecomesGreaterThan(CMTime), whenDurationBecomesGreaterThanOrEqualTo(CMTime)
    case whenMinPresentationTimeStampChanges, whenMaxPresentationTimeStampChanges, whenDataBecomesReady, whenEndOfDataReached, whenReset
    case whenBufferCountBecomesLessThan(CMItemCount), whenBufferCountBecomesGreaterThan(CMItemCount)
  }
  /// How the queue learns about the things in it
  public struct Handlers: @unchecked Sendable {
    public struct Builder: @unchecked Sendable {
      fileprivate var made: Handlers
      public var dataBecameReadyNotification: String? { get { made.dataBecameReadyNotification } set { made.dataBecameReadyNotification = newValue } }
      public mutating func compare(_ handler: @escaping CMBufferCompareHandler) { made.compare = handler }
      public mutating func getDecodeTimeStamp(_ handler: @escaping CMBufferGetTimeHandler) { made.getDecodeTimeStamp = handler }
      public mutating func getDuration(_ handler: @escaping CMBufferGetTimeHandler) { made.getDuration = handler }
      public mutating func getPresentationTimeStamp(_ handler: @escaping CMBufferGetTimeHandler) { made.getPresentationTimeStamp = handler }
      public mutating func getSize(_ handler: @escaping CMBufferGetSizeHandler) { made.getSize = handler }
      public mutating func isDataReady(_ handler: @escaping CMBufferGetBooleanHandler) { made.isDataReady = handler }
    }
    public private(set) var getDecodeTimeStamp: CMBufferGetTimeHandler?, getPresentationTimeStamp: CMBufferGetTimeHandler?, getDuration: CMBufferGetTimeHandler = { _ in .invalid }
    public private(set) var isDataReady: CMBufferGetBooleanHandler?, compare: CMBufferCompareHandler?, getSize: CMBufferGetSizeHandler?, dataBecameReadyNotification: String?
    private init() {}
    public init(withHandlers body: (inout Builder) -> Void) { self = Handlers().withHandlers(body) }
    public func withHandlers(_ body: (inout Builder) -> Void) -> Handlers { var builder = Builder(made: self); body(&builder); return builder.made }
    public static let unsortedSampleBuffers = Handlers {
      $0.getDecodeTimeStamp { ($0 as! CMSampleBuffer).decodeTimeStamp }; $0.getPresentationTimeStamp { ($0 as! CMSampleBuffer).presentationTimeStamp }; $0.getDuration { ($0 as! CMSampleBuffer).duration }
      $0.isDataReady { CMSampleBufferDataIsReady($0 as! CMSampleBuffer) }; $0.getSize { ($0 as! CMSampleBuffer).totalSampleSize }
    }
    public static let outputPTSSortedSampleBuffers = unsortedSampleBuffers.withHandlers {
      $0.getDecodeTimeStamp { ($0 as! CMSampleBuffer).outputDecodeTimeStamp }; $0.getPresentationTimeStamp { ($0 as! CMSampleBuffer).outputPresentationTimeStamp }; $0.getDuration { ($0 as! CMSampleBuffer).outputDuration }
      $0.compare { CFComparisonResult(rawValue: Int(CMTimeCompare(($0 as! CMSampleBuffer).outputPresentationTimeStamp, ($1 as! CMSampleBuffer).outputPresentationTimeStamp)))! }
    }
    fileprivate init(_ c: CMBufferCallbacks) {
      let user = c.refcon; getDuration = { c.getDuration($0, user) }
      if let f = c.getDecodeTimeStamp { getDecodeTimeStamp = { f($0, user) } }; if let f = c.getPresentationTimeStamp { getPresentationTimeStamp = { f($0, user) } }
      if let f = c.isDataReady { isDataReady = { f($0, user) } }; if let f = c.compare { compare = { f($0, $1, user) } }; if let f = c.getSize { getSize = { f($0, user) } }
      dataBecameReadyNotification = c.dataBecameReadyNotification.map { $0.takeUnretainedValue() as String }
    }
  }
  public struct Buffers: Sequence, @unchecked Sendable { fileprivate let all: [CMBuffer]; public func makeIterator() -> IndexingIterator<[CMBuffer]> { all.makeIterator() } }
  public enum Error {
    public static let allocationFailed = fault(kCMBufferQueueError_AllocationFailed), requiredParameterMissing = fault(kCMBufferQueueError_RequiredParameterMissing), invalidCMBufferCallbacksStruct = fault(kCMBufferQueueError_InvalidCMBufferCallbacksStruct)
    public static let enqueueAfterEndOfData = fault(kCMBufferQueueError_EnqueueAfterEndOfData), queueIsFull = fault(kCMBufferQueueError_QueueIsFull), badTriggerDuration = fault(kCMBufferQueueError_BadTriggerDuration)
    public static let cannotModifyQueueFromTriggerCallback = fault(kCMBufferQueueError_CannotModifyQueueFromTriggerCallback), invalidTriggerCondition = fault(kCMBufferQueueError_InvalidTriggerCondition)
    public static let invalidTriggerToken = fault(kCMBufferQueueError_InvalidTriggerToken), invalidBuffer = fault(kCMBufferQueueError_InvalidBuffer)
  }

  private final class Trigger { let kind: Int32, time: CMTime, count: Int, call: CMBufferQueueTriggerHandler?; var was = false, last = CMTime.invalid; init(_ kind: Int32, _ time: CMTime, _ count: Int, _ call: CMBufferQueueTriggerHandler?) { self.kind = kind; self.time = time; self.count = count; self.call = call } }
  private struct State { var all: [CMBuffer] = [], ended = false, triggers: [Trigger] = [], check: ((CMBufferQueue, CMBuffer) throws -> Void)? }
  private let lock = NSRecursiveLock(), capacity: Int, know: Handlers
  private var now = State(), watcher: (any NSObjectProtocol)?

  /// A capacity of 0 has no limit.
  public init(capacity: CMItemCount, handlers: Handlers) throws {
    self.capacity = capacity; know = handlers; super.init()
    if let name = handlers.dataBecameReadyNotification { watcher = NotificationCenter.default.addObserver(forName: Notification.Name(name), object: nil, queue: nil) { [weak self] _ in self?.change { _ in } } }
  }
  deinit { if let watcher { NotificationCenter.default.removeObserver(watcher) } }

  /// Changes the queue, and then calls the triggers whose conditions have become true.
  @discardableResult private func change<T>(reset: Bool = false, _ body: (inout State) throws -> T) rethrows -> T {
    lock.lock(); let result: T; do { result = try body(&now) } catch { lock.unlock(); throw error }
    let calls = now.triggers.filter { trigger in
      if trigger.kind == kCMBufferQueueTrigger_WhenReset { return reset }
      if trigger.kind == kCMBufferQueueTrigger_WhenMinPresentationTimeStampChanges || trigger.kind == kCMBufferQueueTrigger_WhenMaxPresentationTimeStampChanges {
        let time = trigger.kind == kCMBufferQueueTrigger_WhenMinPresentationTimeStampChanges ? minPresentationTimeStamp : maxPresentationTimeStamp; defer { trigger.last = time }
        return time.isValid != trigger.last.isValid || time.isValid && CMTimeCompare(time, trigger.last) != 0
      }
      let isTrue = holds(trigger); defer { trigger.was = isTrue }; return isTrue && !trigger.was
    }
    lock.unlock(); for trigger in calls { trigger.call?(Self.token(trigger)) }; return result
  }
  private static func token(_ trigger: Trigger) -> TriggerToken { OpaquePointer(Unmanaged.passUnretained(trigger).toOpaque()) }
  private func holds(_ trigger: Trigger) -> Bool {
    func than() -> Int32 { CMTimeCompare(duration, trigger.time) }
    switch trigger.kind {
    case 1: return than() < 0
    case 2: return than() <= 0
    case 3: return than() > 0
    case 4: return than() >= 0
    case 5: return !now.all.isEmpty
    case 6: return !now.all.isEmpty
    case 7: return now.all.first.map { know.isDataReady?($0) ?? true } ?? false
    case 8: return isAtEndOfData
    case 10: return now.all.count < trigger.count
    case 11: return now.all.count > trigger.count
    case 12: return than() >= 0 && now.all.count > trigger.count
    default: return false
    }
  }

  public func enqueue(_ buffer: CMBuffer) throws {
    try change { state in
      if state.ended { throw Error.enqueueAfterEndOfData }; if capacity > 0, state.all.count >= capacity { throw Error.queueIsFull }
      try state.check?(self, buffer)
      let at = know.compare.map { compare in state.all.lastIndex { compare($0, buffer) != .compareGreaterThan }.map { $0 + 1 } ?? 0 } ?? state.all.count
      state.all.insert(buffer, at: at)
    }
  }
  public func dequeue() -> CMBuffer? { change { $0.all.isEmpty ? nil : $0.all.removeFirst() } }
  public func dequeueIfDataReady() -> CMBuffer? { change { state in guard let first = state.all.first, know.isDataReady?(first) ?? true else { return nil }; state.all.removeFirst(); return first } }
  /// Nothing can be added after this, until the queue is reset.
  public func markEndOfData() throws { change { $0.ended = true } }
  public func reset() throws { try reset { _ in } }
  public func reset(_ body: (CMBuffer) throws -> Void) throws { let old = change(reset: true) { state in defer { state.all = []; state.ended = false }; return state.all }; for one in old { try body(one) } }
  public func setValidationHandler(_ handler: @escaping (CMBufferQueue, CMBuffer) throws -> Void) { lock.withLock { now.check = handler } }

  public var head: CMBuffer? { lock.withLock { now.all.first } }
  public var bufferCount: CMItemCount { lock.withLock { now.all.count } }
  public var isEmpty: Bool { bufferCount == 0 }
  public var buffers: Buffers { lock.withLock { Buffers(all: now.all) } }
  public var containsEndOfData: Bool { lock.withLock { now.ended } }
  public var isAtEndOfData: Bool { lock.withLock { now.ended && now.all.isEmpty } }
  public var totalSize: Int { buffers.reduce(0) { $0 + (know.getSize?($1) ?? 0) } }
  public var duration: CMTime { buffers.reduce(.zero) { CMTimeAdd($0, know.getDuration($1)) } }
  public var firstDecodeTimeStamp: CMTime { head.flatMap { know.getDecodeTimeStamp?($0) } ?? .invalid }
  public var firstPresentationTimeStamp: CMTime { head.flatMap { know.getPresentationTimeStamp?($0) } ?? .invalid }
  private func pick(_ times: [CMTime], _ sign: Int32) -> CMTime { times.reduce(CMTime.invalid) { !$0.isValid || CMTimeCompare($1, $0) * sign > 0 ? $1 : $0 } }
  private func times(_ of: CMBufferGetTimeHandler?) -> [CMTime] { of.map { of in buffers.map(of).filter(\.isNumeric) } ?? [] }
  public var minDecodeTimeStamp: CMTime { pick(times(know.getDecodeTimeStamp), -1) }
  public var minPresentationTimeStamp: CMTime { pick(times(know.getPresentationTimeStamp), -1) }
  public var maxPresentationTimeStamp: CMTime { pick(times(know.getPresentationTimeStamp), 1) }
  public var endPresentationTimeStamp: CMTime { pick(times { [know] one in let length = know.getDuration(one), start = know.getPresentationTimeStamp?(one) ?? .invalid; return length.isNumeric ? CMTimeAdd(start, length) : start }, 1) }

  public func installTrigger(condition: TriggerCondition, _ body: CMBufferQueueTriggerHandler? = nil) throws -> TriggerToken {
    switch condition {
    case .whenDurationBecomesLessThan(let t): try install(1, t, 0, body)
    case .whenDurationBecomesLessThanOrEqualTo(let t): try install(2, t, 0, body)
    case .whenDurationBecomesGreaterThan(let t): try install(3, t, 0, body)
    case .whenDurationBecomesGreaterThanOrEqualTo(let t): try install(4, t, 0, body)
    case .whenMinPresentationTimeStampChanges: try install(5, .invalid, 0, body)
    case .whenMaxPresentationTimeStampChanges: try install(6, .invalid, 0, body)
    case .whenDataBecomesReady: try install(7, .invalid, 0, body)
    case .whenEndOfDataReached: try install(8, .invalid, 0, body)
    case .whenReset: try install(9, .invalid, 0, body)
    case .whenBufferCountBecomesLessThan(let n): try install(10, .invalid, n, body)
    case .whenBufferCountBecomesGreaterThan(let n): try install(11, .invalid, n, body)
    }
  }
  fileprivate func install(_ kind: Int32, _ time: CMTime, _ count: Int, _ body: CMBufferQueueTriggerHandler?) throws -> TriggerToken {
    guard (1...12).contains(kind) else { throw Error.invalidTriggerCondition }; if kind <= 4 || kind == 12, !time.isNumeric { throw Error.badTriggerDuration }
    let new = Trigger(kind, time, count, body); lock.withLock { new.was = holds(new); new.last = kind == 5 ? minPresentationTimeStamp : maxPresentationTimeStamp; now.triggers.append(new) }; return Self.token(new)
  }
  public func removeTrigger(_ token: TriggerToken) throws { try lock.withLock { guard let at = now.triggers.firstIndex(where: { Self.token($0) == token }) else { throw Error.invalidTriggerToken }; now.triggers.remove(at: at) } }
  public func testTrigger(_ token: TriggerToken) -> Bool { lock.withLock { now.triggers.first { Self.token($0) == token }.map(holds) ?? false } }
}

@discardableResult public func CMBufferQueueCreate(allocator: CFAllocator?, capacity: CMItemCount, callbacks: UnsafePointer<CMBufferCallbacks>, queueOut: UnsafeMutablePointer<CMBufferQueue?>) -> OSStatus { status { queueOut.pointee = try CMBufferQueue(capacity: capacity, handlers: .init(callbacks.pointee)) } }
private nonisolated(unsafe) let plain = callbacks(.unsortedSampleBuffers), sorted = callbacks(.outputPTSSortedSampleBuffers)
private func callbacks(_ h: CMBufferQueue.Handlers) -> UnsafePointer<CMBufferCallbacks> {
  let one = UnsafeMutablePointer<CMBufferCallbacks>.allocate(capacity: 1); nonisolated(unsafe) let h = h
  let compare: CMBufferCompareCallback = { a, b, _ in h.compare!(a, b) }
  one.initialize(to: .init(version: 1, refcon: nil, getDecodeTimeStamp: { a, _ in h.getDecodeTimeStamp!(a) }, getPresentationTimeStamp: { a, _ in h.getPresentationTimeStamp!(a) }, getDuration: { a, _ in h.getDuration(a) }, isDataReady: { a, _ in h.isDataReady!(a) }, compare: h.compare == nil ? nil : compare, dataBecameReadyNotification: nil, getSize: { a, _ in h.getSize!(a) }))
  return UnsafePointer(one)
}
public func CMBufferQueueGetCallbacksForUnsortedSampleBuffers() -> UnsafePointer<CMBufferCallbacks> { plain }
public func CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS() -> UnsafePointer<CMBufferCallbacks> { sorted }
@discardableResult public func CMBufferQueueEnqueue(_ q: CMBufferQueue, buffer: CMBuffer) -> OSStatus { status { try q.enqueue(buffer) } }
public func CMBufferQueueDequeue(_ q: CMBufferQueue) -> CMBuffer? { q.dequeue() }
public func CMBufferQueueDequeueIfDataReady(_ q: CMBufferQueue) -> CMBuffer? { q.dequeueIfDataReady() }
public func CMBufferQueueGetHead(_ q: CMBufferQueue) -> CMBuffer? { q.head }
public func CMBufferQueueCopyHead(_ q: CMBufferQueue) -> CMBuffer? { q.head }
@discardableResult public func CMBufferQueueMarkEndOfData(_ q: CMBufferQueue) -> OSStatus { status { try q.markEndOfData() } }
@discardableResult public func CMBufferQueueReset(_ q: CMBufferQueue) -> OSStatus { status { try q.reset() } }
@discardableResult public func CMBufferQueueResetWithCallback(_ q: CMBufferQueue, callback: (CMBuffer, UnsafeMutableRawPointer?) -> Void, refcon: UnsafeMutableRawPointer?) -> OSStatus { status { try q.reset { callback($0, refcon) } } }
@discardableResult public func CMBufferQueueCallForEachBuffer(_ q: CMBufferQueue, callback: (CMBuffer, UnsafeMutableRawPointer?) -> OSStatus, refcon: UnsafeMutableRawPointer?) -> OSStatus { for one in q.buffers { let r = callback(one, refcon); if r != 0 { return r } }; return 0 }
public func CMBufferQueueIsEmpty(_ q: CMBufferQueue) -> Bool { q.isEmpty }
public func CMBufferQueueGetBufferCount(_ q: CMBufferQueue) -> CMItemCount { q.bufferCount }
public func CMBufferQueueGetTotalSize(_ q: CMBufferQueue) -> Int { q.totalSize }
public func CMBufferQueueContainsEndOfData(_ q: CMBufferQueue) -> Bool { q.containsEndOfData }
public func CMBufferQueueIsAtEndOfData(_ q: CMBufferQueue) -> Bool { q.isAtEndOfData }
public func CMBufferQueueGetDuration(_ q: CMBufferQueue) -> CMTime { q.duration }
public func CMBufferQueueGetMinDecodeTimeStamp(_ q: CMBufferQueue) -> CMTime { q.minDecodeTimeStamp }
public func CMBufferQueueGetFirstDecodeTimeStamp(_ q: CMBufferQueue) -> CMTime { q.firstDecodeTimeStamp }
public func CMBufferQueueGetMinPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.minPresentationTimeStamp }
public func CMBufferQueueGetFirstPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.firstPresentationTimeStamp }
public func CMBufferQueueGetEndPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.endPresentationTimeStamp }
public func CMBufferQueueGetMaxPresentationTimeStamp(_ q: CMBufferQueue) -> CMTime { q.maxPresentationTimeStamp }
@discardableResult public func CMBufferQueueInstallTrigger(_ q: CMBufferQueue, callback: CMBufferQueueTriggerCallback?, refcon: UnsafeMutableRawPointer?, condition: CMBufferQueueTriggerCondition, time: CMTime, triggerTokenOut: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?) -> OSStatus { CMBufferQueueInstallTriggerHandler(q, condition, time, triggerTokenOut, callback.map { f in { f(refcon, $0) } }) }
@discardableResult public func CMBufferQueueInstallTriggerWithIntegerThreshold(_ q: CMBufferQueue, callback: CMBufferQueueTriggerCallback?, refcon: UnsafeMutableRawPointer?, condition: CMBufferQueueTriggerCondition, threshold: CMItemCount, triggerTokenOut: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?) -> OSStatus { CMBufferQueueInstallTriggerHandlerWithIntegerThreshold(q, condition, threshold, triggerTokenOut, callback.map { f in { f(refcon, $0) } }) }
@discardableResult public func CMBufferQueueInstallTriggerHandler(_ q: CMBufferQueue, _ condition: CMBufferQueueTriggerCondition, _ time: CMTime, _ out: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?, _ handler: CMBufferQueueTriggerHandler?) -> OSStatus { status { let token = try q.install(condition, time, 0, handler); out?.pointee = token } }
@discardableResult public func CMBufferQueueInstallTriggerHandlerWithIntegerThreshold(_ q: CMBufferQueue, _ condition: CMBufferQueueTriggerCondition, _ threshold: CMItemCount, _ out: UnsafeMutablePointer<CMBufferQueueTriggerToken?>?, _ handler: CMBufferQueueTriggerHandler?) -> OSStatus { status { let token = try q.install(condition, .zero, threshold, handler); out?.pointee = token } }
@discardableResult public func CMBufferQueueRemoveTrigger(_ q: CMBufferQueue, triggerToken: CMBufferQueueTriggerToken) -> OSStatus { status { try q.removeTrigger(triggerToken) } }
public func CMBufferQueueTestTrigger(_ q: CMBufferQueue, triggerToken: CMBufferQueueTriggerToken) -> Bool { q.testTrigger(triggerToken) }
@discardableResult public func CMBufferQueueSetValidationHandler(_ q: CMBufferQueue, _ handler: @escaping CMBufferValidationHandler) -> OSStatus { q.setValidationHandler { let r = handler($0, $1); if r != 0 { throw fault(r) } }; return 0 }
@discardableResult public func CMBufferQueueSetValidationCallback(_ q: CMBufferQueue, callback: @escaping CMBufferValidationCallback, refcon: UnsafeMutableRawPointer?) -> OSStatus { CMBufferQueueSetValidationHandler(q) { callback($0, $1, refcon) } }

/// A ring of pointers that one thread fills while another empties it.
public final class CMSimpleQueue: NSObject, @unchecked Sendable {
  public enum Error { public static let allocationFailed = fault(kCMSimpleQueueError_AllocationFailed), queueIsFull = fault(kCMSimpleQueueError_QueueIsFull), parameterOutOfRange = fault(kCMSimpleQueueError_ParameterOutOfRange), requiredParameterMissing = fault(kCMSimpleQueueError_RequiredParameterMissing) }
  private let lock = NSLock(); private var ring: [UnsafeRawPointer?], start = 0, filled = 0
  public init(capacity: Int) throws { guard capacity > 0 else { throw Error.parameterOutOfRange }; ring = Array(repeating: nil, count: capacity) }
  public var capacity: Int { ring.count }
  public var count: Int { lock.withLock { filled } }
  public var fullness: Float { Float(count) / Float(capacity) }
  public var head: UnsafeRawPointer? { lock.withLock { filled == 0 ? nil : ring[start] } }
  public func enqueue(_ element: UnsafeRawPointer) throws { try lock.withLock { guard filled < ring.count else { throw Error.queueIsFull }; ring[(start + filled) % ring.count] = element; filled += 1 } }
  public func dequeue() -> UnsafeRawPointer? { lock.withLock { guard filled > 0 else { return nil }; defer { ring[start] = nil; start = (start + 1) % ring.count; filled -= 1 }; return ring[start] } }
  public func reset() throws { lock.withLock { start = 0; filled = 0 } }
}
@discardableResult public func CMSimpleQueueCreate(allocator: CFAllocator?, capacity: Int32, queueOut: UnsafeMutablePointer<CMSimpleQueue?>) -> OSStatus { status { queueOut.pointee = try CMSimpleQueue(capacity: Int(capacity)) } }
@discardableResult public func CMSimpleQueueEnqueue(_ q: CMSimpleQueue, element: UnsafeRawPointer) -> OSStatus { status { try q.enqueue(element) } }
public func CMSimpleQueueDequeue(_ q: CMSimpleQueue) -> UnsafeRawPointer? { q.dequeue() }
@discardableResult public func CMSimpleQueueReset(_ q: CMSimpleQueue) -> OSStatus { status { try q.reset() } }
public func CMSimpleQueueGetHead(_ q: CMSimpleQueue) -> UnsafeRawPointer? { q.head }
public func CMSimpleQueueGetCapacity(_ q: CMSimpleQueue) -> Int32 { Int32(q.capacity) }
public func CMSimpleQueueGetCount(_ q: CMSimpleQueue) -> Int32 { Int32(q.count) }
