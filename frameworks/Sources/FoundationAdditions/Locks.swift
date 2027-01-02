@_implementationOnly import CLocalized
import Foundation

/// The locks of `@synchronized`: one for each object, for as long as someone holds or waits for it.
private final class ObjectLocks: @unchecked Sendable {
  final class Entry { let lock = NSRecursiveLock(); var users = 0 }
  static let shared = ObjectLocks()
  let lock = NSLock(); var entries: [ObjectIdentifier: Entry] = [:]
}
@discardableResult public func objc_sync_enter(_ object: Any) -> Int32 {
  let all = ObjectLocks.shared, id = ObjectIdentifier(object as AnyObject)
  let entry = all.lock.withLock { let entry = all.entries[id] ?? .init(); entry.users += 1; all.entries[id] = entry; return entry }
  entry.lock.lock(); return 0
}
@discardableResult public func objc_sync_exit(_ object: Any) -> Int32 {
  let all = ObjectLocks.shared, id = ObjectIdentifier(object as AnyObject)
  return all.lock.withLock {
    guard let entry = all.entries[id] else { return -1 }
    entry.lock.unlock(); entry.users -= 1; if entry.users == 0 { all.entries[id] = nil }
    return 0
  }
}

/// From libkern/OSAtomic.h. Waiting threads let others run.
public typealias OSSpinLock = Int32
public let OS_SPINLOCK_INIT: Int32 = 0
public func OSSpinLockTry(_ lock: UnsafeMutablePointer<OSSpinLock>!) -> Bool { sim_swap32(0, 1, lock) }
public func OSSpinLockLock(_ lock: UnsafeMutablePointer<OSSpinLock>!) { while !sim_swap32(0, 1, lock) { sched_yield() } }
public func OSSpinLockUnlock(_ lock: UnsafeMutablePointer<OSSpinLock>!) { _ = sim_swap32(1, 0, lock) }

#if !SIM_OBJC_RUNTIME
extension NSObjectProtocol {
  /// Reads a property by its name. nil if there is none, where Apple's raises an exception.
  @_disfavoredOverload public func value(forKey key: String) -> Any? { KeyValue.value(self, path: [key]) }
  /// Classes have no properties to read here.
  @_disfavoredOverload public static func value(forKey key: String) -> Any? { nil }
}
#endif
