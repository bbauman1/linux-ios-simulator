import Foundation

// Activities: names for what a thread is working on, as tracing libraries use them. Each thread knows its own; they don't follow
// work to other queues. Apple's "current activity" is a constant that apps look up with dlsym. It isn't there, so here nil stands for it.
public final class OS_os_activity: @unchecked Sendable {
  let id: UInt64, parent: OS_os_activity?
  private static let last = Mutex64()
  init(parent: OS_os_activity?) { id = Self.last.next(); self.parent = parent }
  static var current: OS_os_activity? {
    get { Thread.current.threadDictionary["tapsim.activity"] as? OS_os_activity }
    set { Thread.current.threadDictionary["tapsim.activity"] = newValue }
  }
}
private final class Mutex64: @unchecked Sendable {
  private let lock = NSLock(); private var value: UInt64 = 0
  func next() -> UInt64 { lock.withLock { value += 1; return value } }
}
public typealias os_activity_t = OS_os_activity
public typealias os_activity_id_t = UInt64

public struct os_activity_flag_t: OptionSet, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public let OS_ACTIVITY_FLAG_DEFAULT = os_activity_flag_t([]), OS_ACTIVITY_FLAG_DETACHED = os_activity_flag_t(rawValue: 1), OS_ACTIVITY_FLAG_IF_NONE_PRESENT = os_activity_flag_t(rawValue: 2)

public struct os_activity_scope_state_s { var before: OS_os_activity?; public init() {} }
public typealias os_activity_scope_state_t = UnsafeMutablePointer<os_activity_scope_state_s>

public func _os_activity_create(_ dso: UnsafeMutableRawPointer!, _ description: UnsafePointer<CChar>, _ activity: os_activity_t?, _ flags: os_activity_flag_t) -> os_activity_t! {
  let parent = activity ?? .current
  if flags.contains(.init(rawValue: 2)), let parent { return parent }
  return OS_os_activity(parent: flags.contains(.init(rawValue: 1)) ? nil : parent)
}
/// The number of an activity, and of the one around it. 0 stands for none.
public func os_activity_get_identifier(_ activity: os_activity_t?, _ parent: UnsafeMutablePointer<os_activity_id_t>?) -> os_activity_id_t {
  let found = activity ?? .current
  parent?.pointee = found?.parent?.id ?? 0
  return found?.id ?? 0
}
public func os_activity_scope_enter(_ activity: os_activity_t!, _ state: os_activity_scope_state_t) {
  state.pointee.before = .current; OS_os_activity.current = activity
}
public func os_activity_scope_leave(_ state: os_activity_scope_state_t) { OS_os_activity.current = state.pointee.before; state.pointee.before = nil }
