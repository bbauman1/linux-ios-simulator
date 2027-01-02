import Foundation

// Apple's Foundation shows all of Darwin, where these have the type that pthread_mutexattr_settype takes. In Glibc they are Int.
// They are disfavored so that code written for Linux, such as Int32(PTHREAD_MUTEX_RECURSIVE), still means Glibc's.
@_disfavoredOverload public var PTHREAD_MUTEX_NORMAL: Int32 { 0 }
@_disfavoredOverload public var PTHREAD_MUTEX_RECURSIVE: Int32 { 1 }
@_disfavoredOverload public var PTHREAD_MUTEX_ERRORCHECK: Int32 { 2 }
@_disfavoredOverload public var PTHREAD_MUTEX_DEFAULT: Int32 { 0 }
public var PTHREAD_MUTEX_POLICY_FAIRSHARE_NP: Int32 { 1 }
public var PTHREAD_MUTEX_POLICY_FIRSTFIT_NP: Int32 { 3 }
/// Linux mutexes are always handed to whoever comes first, so there is nothing to choose.
@discardableResult
public func pthread_mutexattr_setpolicy_np(_ attributes: UnsafeMutablePointer<pthread_mutexattr_t>, _ policy: Int32) -> Int32 {
  policy == PTHREAD_MUTEX_POLICY_FAIRSHARE_NP || policy == PTHREAD_MUTEX_POLICY_FIRSTFIT_NP ? 0 : EINVAL
}

/// The label of a queue, or of the one that this code runs on.
@_disfavoredOverload public func __dispatch_queue_get_label(_ queue: DispatchQueue?) -> UnsafePointer<CChar> {
  let label = queue?.label ?? currentQueueLabel()
  return labels.withLock { known in
    if let old = known[label] { return UnsafePointer(old) }
    let copy = strdup(label)!; known[label] = copy; return UnsafePointer(copy)
  }
}
// The strings are kept, because callers do not free them.
nonisolated(unsafe) private var labelStrings: [String: UnsafeMutablePointer<CChar>] = [:]
private struct Labels: Sendable { let lock = NSLock(); func withLock<T>(_ work: (inout [String: UnsafeMutablePointer<CChar>]) -> T) -> T { lock.withLock { work(&labelStrings) } } }
private let labels = Labels()
private func currentQueueLabel() -> String {
  // dispatch_queue_get_label(NULL) is not in Swift's Dispatch, but its library has it.
  typealias Function = @convention(c) (OpaquePointer?) -> UnsafePointer<CChar>?
  guard let symbol = dlsym(nil, "dispatch_queue_get_label") else { return Thread.isMainThread ? "com.apple.main-thread" : "" }
  return unsafeBitCast(symbol, to: Function.self)(nil).map { String(cString: $0) } ?? ""
}

// Foundation brings these along from Darwin. The module Darwin, where a target imports it, wins.
@_disfavoredOverload public func mach_absolute_time() -> UInt64 { var now = timespec(); clock_gettime(CLOCK_MONOTONIC, &now); return UInt64(now.tv_sec) * 1_000_000_000 + UInt64(now.tv_nsec) }
@_disfavoredOverload public func clock_gettime_nsec_np(_ clock: clockid_t) -> UInt64 { var now = timespec(); clock_gettime(clock, &now); return UInt64(now.tv_sec) * 1_000_000_000 + UInt64(now.tv_nsec) }
@_disfavoredOverload public func mach_approximate_time() -> UInt64 { mach_absolute_time() }
/// Goes on while the computer sleeps
@_disfavoredOverload public func mach_continuous_time() -> UInt64 { var now = timespec(); clock_gettime(CLOCK_BOOTTIME, &now); return UInt64(now.tv_sec) * 1_000_000_000 + UInt64(now.tv_nsec) }
extension DispatchQueue {
  @discardableResult public func asyncAndWait<T>(flags: DispatchWorkItemFlags = [], execute work: () throws -> T) rethrows -> T { try sync(flags: flags, execute: work) }
  public func asyncAndWait(execute item: DispatchWorkItem) { sync(execute: item) }
}
/// iOS has a class of its own for serial queues, which can run an actor's code. An app may make DispatchQueue an executor itself, so
/// the executor here is another object, which the queue keeps.
public typealias DispatchSerialQueue = DispatchQueue
private final class QueueExecutor: SerialExecutor, @unchecked Sendable {
  static let key = DispatchSpecificKey<QueueExecutor>(), lock = NSLock()
  unowned let queue: DispatchQueue
  init(_ queue: DispatchQueue) { self.queue = queue }
  func enqueue(_ job: consuming ExecutorJob) {
    let job = UnownedJob(job)
    queue.async { job.runSynchronously(on: self.asUnownedSerialExecutor()) }
  }
  func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
  func checkIsolated() { dispatchPrecondition(condition: .onQueue(queue)) }
}
extension DispatchQueue {
  public func asUnownedSerialExecutor() -> UnownedSerialExecutor {
    QueueExecutor.lock.withLock {
      if let known = getSpecific(key: QueueExecutor.key) { return known.asUnownedSerialExecutor() }
      let new = QueueExecutor(self); setSpecific(key: QueueExecutor.key, value: new); return new.asUnownedSerialExecutor()
    }
  }
}
#if !SIM_OBJC_RUNTIME
extension Thread { public class var main: Thread { mainThread } }
#endif
