import CoreFoundation
import ObjectiveC

// Core Foundation's run loops, on top of RunLoop. frameworks/Sources/CoreFoundation/RunLoop.swift and Sources.swift do the same
// with the C functions of the Foundation that comes with stock Swift. GNUstep's loop has timers, but no sources to signal and no
// observers: it calls `hook` below where Core Foundation would run them.

/// The Core Foundation classes that are made here.
public class _CFOwn: NSObject, _CFTyped, @unchecked Sendable { public class var _cfTypeID: CFTypeID { 1 } }

/// A caller's info pointer, retained and released the way its context says.
final class CFInfo {
  let pointer: UnsafeMutableRawPointer?
  private var let_go: (() -> Void)?
  init(_ context: CFRunLoopTimerContext?) {
    pointer = context.flatMap { c in c.retain.map { UnsafeMutableRawPointer(mutating: $0(c.info)) } ?? c.info }
    if let release = context?.release { let pointer = pointer; let_go = { release(pointer) } }
  }
  init(stream context: CFStreamClientContext?) {
    pointer = context.flatMap { c in c.retain.map { $0(c.info) } ?? c.info }
    if let release = context?.release { let pointer = pointer; let_go = { release(pointer) } }
  }
  func end() { let_go?(); let_go = nil }
  deinit { end() }
}

public final class CFRunLoop: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 60 }
  let loop: RunLoop
  private(set) weak var thread: Thread?
  let lock = NSRecursiveLock()
  fileprivate var sources: [(mode: String, source: CFRunLoopSource)] = [], observers: [(mode: String, observer: CFRunLoopObserver)] = []
  /// A mode with nothing but sources would end at once. A timer that never fires keeps it going.
  fileprivate var keepers: [String: Timer] = [:]
  /// Timers of the common modes, for a mode that joins them later.
  fileprivate let commonTimers = NSHashTable<Timer>.weakObjects()
  fileprivate var common: Set<String> = ["kCFRunLoopDefaultMode", "UITrackingRunLoopMode"], names: Set<String> = []
  /// How many calls of CFRunLoopRunInMode are under way, which tell of entry and exit themselves.
  fileprivate var inside = 0, handled = 0

  private init(_ loop: RunLoop, _ thread: Thread) { self.loop = loop; self.thread = thread; _ = hooked }
  static let main = CFRunLoop(.main, .main)
  private static let key = "sim.CFRunLoop" as NSString
  fileprivate static var known: CFRunLoop? { Thread.isMainThread ? main : Thread.current.threadDictionary[key] as? CFRunLoop }
  static var current: CFRunLoop {
    if let known { return known }
    let made = CFRunLoop(.current, .current); Thread.current.threadDictionary[key] = made; return made
  }

  func runs(_ mode: String, in running: String) -> Bool { mode == running || (mode == "kCFRunLoopCommonModes" && common.contains(running)) }
  /// The modes to give to GNUstep for one of ours.
  func modes(_ name: String) -> [RunLoop.Mode] { name == "kCFRunLoopCommonModes" ? common.map { runLoopMode($0) } : [runLoopMode(name)] }
  /// GNUstep's loop may only be changed from its own thread.
  func change(_ work: @escaping () -> Void) {
    if thread === Thread.current { work() } else if let thread { _perform(on: thread, inModes: allModes, work) }
  }
  private var allModes: [RunLoop.Mode] { lock.lock(); defer { lock.unlock() }; return common.union(names).map { runLoopMode($0) } }
  func wake() { if let thread, thread !== Thread.current { _perform(on: thread, inModes: allModes) {} } }

  fileprivate func hold(_ name: String) {
    change { [self] in
      lock.lock(); defer { lock.unlock() }
      let needed = sources.contains { $0.mode == name }
      if needed, keepers[name] == nil {
        let timer = Timer(fire: .distantFuture, interval: 1e10, repeats: true) { _ in }
        for mode in modes(name) { loop.add(timer, forMode: mode) }
        keepers[name] = timer
      } else if !needed { keepers.removeValue(forKey: name)?.invalidate() }
    }
  }
  fileprivate func tell(_ activity: CFRunLoopActivity, _ mode: String) {
    lock.lock()
    let asked = observers.filter { runs($0.mode, in: mode) && $0.observer.valid && $0.observer.activities & activity.rawValue != 0 }.map(\.observer)
    lock.unlock()
    var told = Set<ObjectIdentifier>()   // an observer may be there for this mode and for the common ones
    for one in asked.sorted(by: { $0.order < $1.order }) where one.valid && told.insert(ObjectIdentifier(one)).inserted { if !one.repeats { one.invalidate() }; one.call(one, activity, one.info.pointer) }
  }
  fileprivate func signalled(_ mode: String) -> [CFRunLoopSource] {
    lock.lock(); defer { lock.unlock() }
    return sources.isEmpty ? [] : sources.filter { runs($0.mode, in: mode) && $0.source.valid && $0.source.signalled }.map(\.source)
  }
  fileprivate func perform(_ mode: String) -> Bool {
    let ready = signalled(mode).sorted { $0.order < $1.order }
    for one in ready where one.valid && one.takeSignal() { autoreleasepool { one.context.perform?(one.info.pointer) }; handled += 1 }
    return !ready.isEmpty
  }
}

private let hook: @convention(c) (UnsafeRawPointer, UnsafeRawPointer, UInt) -> Bool = { _, mode, activity in
  guard let loop = CFRunLoop.known else { return false }
  if activity == 256 { return stopRequested(loop.loop) }
  // A request to stop counts for the run that is under way, not for a later one.
  if loop.inside == 0, activity == CFRunLoopActivity.entry.rawValue || activity == CFRunLoopActivity.exit.rawValue { _ = takeStopRequest(loop.loop) }
  guard !(loop.sources.isEmpty && loop.observers.isEmpty) else { return false }
  let mode = coreName(Unmanaged<NSString>.fromOpaque(mode).takeUnretainedValue() as String), what = CFRunLoopActivity(rawValue: activity)
  switch what {
  case .entry, .exit: if loop.inside == 0 { loop.tell(what, mode) }; return false
  case .beforeSources: loop.tell(what, mode); return loop.perform(mode)
  case .beforeWaiting:
    if !loop.signalled(mode).isEmpty || stopRequested(loop.loop) { return true }
    loop.tell(what, mode); return !loop.signalled(mode).isEmpty || stopRequested(loop.loop)
  case .afterWaiting: loop.tell(what, mode); return loop.perform(mode)
  default: loop.tell(what, mode); return false
  }
}
@_silgen_name("sim_set_run_loop_hook") private func setHook(_ hook: @convention(c) (UnsafeRawPointer, UnsafeRawPointer, UInt) -> Bool)
@_silgen_name("sim_remove_timer") private func removeTimer(_ loop: AnyObject, _ timer: AnyObject, _ mode: AnyObject)
@_silgen_name("sim_has_timer") private func hasTimer(_ loop: AnyObject, _ timer: AnyObject, _ mode: AnyObject) -> Bool
@_silgen_name("sim_next_fire") private func nextFire(_ loop: AnyObject, _ mode: AnyObject) -> Double
private let hooked: Void = setHook(hook)

public struct CFRunLoopMode: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
  public static let defaultMode = CFRunLoopMode(rawValue: "kCFRunLoopDefaultMode"), commonModes = CFRunLoopMode(rawValue: "kCFRunLoopCommonModes")
}
public let kCFRunLoopDefaultMode: CFRunLoopMode! = .defaultMode
public let kCFRunLoopCommonModes: CFRunLoopMode! = .commonModes
public enum CFRunLoopRunResult: Int32, Sendable { case finished = 1, stopped, timedOut, handledSource }

/// The loops that were asked to stop. A request counts for the innermost run.
private let stopLock = NSLock()
nonisolated(unsafe) private var stopRequests: Set<ObjectIdentifier> = []
private func stopRequested(_ loop: RunLoop) -> Bool { stopLock.lock(); defer { stopLock.unlock() }; return stopRequests.contains(ObjectIdentifier(loop)) }
private func requestStop(_ loop: RunLoop) { stopLock.lock(); stopRequests.insert(ObjectIdentifier(loop)); stopLock.unlock() }
private func takeStopRequest(_ loop: RunLoop) -> Bool {
  stopLock.lock(); defer { stopLock.unlock() }
  return stopRequests.remove(ObjectIdentifier(loop)) != nil
}
private func runLoopMode(_ name: String) -> RunLoop.Mode {
  switch name {
  case "kCFRunLoopDefaultMode": .default
  case "kCFRunLoopCommonModes": .common
  case let other: RunLoop.Mode(rawValue: other)
  }
}
/// GNUstep has names of its own for the two modes that everybody uses.
private func coreName(_ name: String) -> String { name == RunLoop.Mode.default.rawValue ? "kCFRunLoopDefaultMode" : name == RunLoop.Mode.common.rawValue ? "kCFRunLoopCommonModes" : name }
private func coreName(_ mode: CFRunLoopMode) -> String { coreName(mode.rawValue as String) }

public func CFRunLoopGetTypeID() -> CFTypeID { CFRunLoop._cfTypeID }
public func CFRunLoopGetCurrent() -> CFRunLoop! { .current }
public func CFRunLoopGetMain() -> CFRunLoop! { .main }
public func CFRunLoopRun() {
  while true {
    let result = CFRunLoopRunInMode(.defaultMode, 1e10, false)
    if result == .stopped || result == .finished { return }
  }
}
public func CFRunLoopStop(_ loop: CFRunLoop!) {
  requestStop(loop.loop)
  CFRunLoopWakeUp(loop)
}
public func CFRunLoopWakeUp(_ loop: CFRunLoop!) { loop.wake() }
@discardableResult public func CFRunLoopRunInMode(_ mode: CFRunLoopMode!, _ seconds: CFTimeInterval, _ returnAfterSourceHandled: Bool) -> CFRunLoopRunResult {
  CFRunLoopRunInMode(mode.rawValue, seconds, returnAfterSourceHandled)
}
/// Code written for Linux passes the mode as text.
@discardableResult public func CFRunLoopRunInMode(_ mode: CFString, _ seconds: CFTimeInterval, _ returnAfterSourceHandled: Bool) -> CFRunLoopRunResult {
  let own = CFRunLoop.current, loop = own.loop, end = Date(timeIntervalSinceNow: seconds), name = coreName(mode as String), mode = runLoopMode(name)
  let outer = takeStopRequest(loop) && own.inside > 0
  own.tell(.entry, name); own.inside += 1
  defer { own.inside -= 1; if outer { requestStop(loop) }; own.tell(.exit, name) }
  while true {
    let before = own.handled, ran = loop.run(mode: mode, before: end)
    if takeStopRequest(loop) { return .stopped }
    if !ran { return .finished }
    if returnAfterSourceHandled, own.handled != before || Date() < end { return .handledSource }
    if Date() >= end { return .timedOut }
  }
}
public func CFRunLoopPerformBlock(_ loop: CFRunLoop!, _ mode: CFTypeRef!, _ block: @escaping () -> Void) {
  let names = (mode as? NSArray).map { $0.compactMap { $0 as? NSString } } ?? [mode as? NSString].compactMap { $0 }
  if let thread = loop.thread { _perform(on: thread, inModes: names.map { runLoopMode($0 as String) }, block) }
}
public func CFRunLoopIsWaiting(_ loop: CFRunLoop!) -> Bool { loop.thread !== Thread.current && loop.loop.currentMode != nil }
public func CFRunLoopCopyCurrentMode(_ loop: CFRunLoop!) -> CFRunLoopMode! { loop.loop.currentMode.map { CFRunLoopMode(coreName($0.rawValue) as NSString) } }
public func CFRunLoopCopyAllModes(_ loop: CFRunLoop!) -> CFArray! { loop.lock.lock(); defer { loop.lock.unlock() }; return NSArray(array: loop.common.union(loop.names).sorted().map { $0 as NSString }) }
public func CFRunLoopAddCommonMode(_ loop: CFRunLoop!, _ mode: CFRunLoopMode!) {
  loop.lock.lock(); let new = loop.common.insert(coreName(mode)).inserted, timers = loop.commonTimers.allObjects.filter(\.isValid) + [loop.keepers["kCFRunLoopCommonModes"]].compactMap { $0 }; loop.lock.unlock()
  if new, !timers.isEmpty { nonisolated(unsafe) let timers = timers, loop = loop!, name = coreName(mode); loop.change { for timer in timers { loop.loop.add(timer, forMode: runLoopMode(name)) } } }
}
extension RunLoop { public func getCFRunLoop() -> CFRunLoop { self === RunLoop.main ? .main : .current } }

// MARK: Timers

public typealias CFRunLoopTimer = Timer
private final class TimerInfo { let info: CFInfo, context: CFRunLoopTimerContext, order: Int; init(_ info: CFInfo, _ context: CFRunLoopTimerContext, _ order: Int) { self.info = info; self.context = context; self.order = order } }
private let timerInfoKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
private func timerInfo(_ timer: Timer) -> TimerInfo? { objc_getAssociatedObject(timer, timerInfoKey) as? TimerInfo }

public func CFRunLoopTimerCreate(_ allocator: CFAllocator!, _ fireDate: CFAbsoluteTime, _ interval: CFTimeInterval, _ flags: CFOptionFlags, _ order: CFIndex, _ callout: CFRunLoopTimerCallBack!, _ context: UnsafeMutablePointer<CFRunLoopTimerContext>!) -> CFRunLoopTimer! {
  let info = CFInfo(context?.pointee), call = callout!, repeats = interval > 0
  let timer = Timer(fire: Date(timeIntervalSinceReferenceDate: fireDate), interval: max(interval, 0), repeats: repeats) { timer in call(timer, info.pointer); if !repeats { info.end() } }
  objc_setAssociatedObject(timer, timerInfoKey, TimerInfo(info, context?.pointee ?? .init(), order), .OBJC_ASSOCIATION_RETAIN)
  return timer
}
public func CFRunLoopTimerCreateWithHandler(_ allocator: CFAllocator!, _ fireDate: CFAbsoluteTime, _ interval: CFTimeInterval, _ flags: CFOptionFlags, _ order: CFIndex, _ block: ((CFRunLoopTimer?) -> Void)!) -> CFRunLoopTimer! {
  let block = block!; return CFRunLoopTimerCreate(allocator, fireDate, interval, flags, order, { timer, _ in block(timer) }, nil)
}
public func CFRunLoopTimerGetContext(_ timer: CFRunLoopTimer!, _ context: UnsafeMutablePointer<CFRunLoopTimerContext>!) { let held = timerInfo(timer); context.pointee = held?.context ?? .init(); context.pointee.info = held?.info.pointer }
public func CFRunLoopTimerInvalidate(_ timer: CFRunLoopTimer!) { timer.invalidate(); timerInfo(timer)?.info.end() }
public func CFRunLoopTimerIsValid(_ timer: CFRunLoopTimer!) -> Bool { timer.isValid }
public func CFRunLoopTimerDoesRepeat(_ timer: CFRunLoopTimer!) -> Bool { timer.timeInterval > 0 }
public func CFRunLoopTimerGetInterval(_ timer: CFRunLoopTimer!) -> CFTimeInterval { timer.timeInterval }
public func CFRunLoopTimerGetNextFireDate(_ timer: CFRunLoopTimer!) -> CFAbsoluteTime { timer.fireDate.timeIntervalSinceReferenceDate }
public func CFRunLoopTimerSetNextFireDate(_ timer: CFRunLoopTimer!, _ date: CFAbsoluteTime) { timer.fireDate = Date(timeIntervalSinceReferenceDate: date) }
public func CFRunLoopTimerGetOrder(_ timer: CFRunLoopTimer!) -> CFIndex { timerInfo(timer)?.order ?? 0 }
public func CFRunLoopTimerGetTolerance(_ timer: CFRunLoopTimer!) -> CFTimeInterval { timer.tolerance }
public func CFRunLoopTimerSetTolerance(_ timer: CFRunLoopTimer!, _ tolerance: CFTimeInterval) { timer.tolerance = tolerance }
public func CFRunLoopTimerGetTypeID() -> CFTypeID { 59 }
public func CFRunLoopAddTimer(_ loop: CFRunLoop!, _ timer: CFRunLoopTimer!, _ mode: CFRunLoopMode!) {
  let name = coreName(mode); loop.lock.lock(); loop.names.insert(name); if name == "kCFRunLoopCommonModes" { loop.commonTimers.add(timer) }; loop.lock.unlock()
  nonisolated(unsafe) let timer = timer!, loop = loop!
  loop.change { for mode in loop.modes(name) { loop.loop.add(timer, forMode: mode) } }
}
public func CFRunLoopRemoveTimer(_ loop: CFRunLoop!, _ timer: CFRunLoopTimer!, _ mode: CFRunLoopMode!) {
  nonisolated(unsafe) let timer = timer!, loop = loop!; let name = coreName(mode)
  if name == "kCFRunLoopCommonModes" { loop.lock.lock(); loop.commonTimers.remove(timer); loop.lock.unlock() }
  loop.change { for mode in loop.modes(name) { removeTimer(loop.loop, timer, mode.rawValue as NSString) } }
}
public func CFRunLoopContainsTimer(_ loop: CFRunLoop!, _ timer: CFRunLoopTimer!, _ mode: CFRunLoopMode!) -> Bool { loop.modes(coreName(mode)).contains { hasTimer(loop.loop, timer!, $0.rawValue as NSString) } }
public func CFRunLoopGetNextTimerFireDate(_ loop: CFRunLoop!, _ mode: CFRunLoopMode!) -> CFAbsoluteTime { loop.modes(coreName(mode)).map { nextFire(loop.loop, $0.rawValue as NSString) }.filter { $0 != 0 }.min() ?? 0 }

// MARK: Observers

public final class CFRunLoopObserver: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 61 }
  fileprivate let activities: CFOptionFlags, repeats: Bool, order: CFIndex, call: CFRunLoopObserverCallBack, info: CFInfo, context: CFRunLoopObserverContext
  fileprivate var valid = true, loops: [CFRunLoop] = []
  fileprivate init(_ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ call: @escaping CFRunLoopObserverCallBack, _ context: CFRunLoopObserverContext?) {
    self.activities = activities; self.repeats = repeats; self.order = order; self.call = call; info = CFInfo(context); self.context = context ?? .init()
  }
  fileprivate func invalidate() {
    guard valid else { return }
    valid = false; let from = loops; loops = []
    for loop in from { loop.lock.lock(); loop.observers.removeAll { $0.observer === self }; loop.lock.unlock() }
  }
}
public func CFRunLoopObserverCreate(_ allocator: CFAllocator!, _ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ callout: CFRunLoopObserverCallBack!, _ context: UnsafeMutablePointer<CFRunLoopObserverContext>!) -> CFRunLoopObserver! { CFRunLoopObserver(activities, repeats, order, callout!, context?.pointee) }
public func CFRunLoopObserverCreateWithHandler(_ allocator: CFAllocator!, _ activities: CFOptionFlags, _ repeats: Bool, _ order: CFIndex, _ block: ((CFRunLoopObserver?, CFRunLoopActivity) -> Void)!) -> CFRunLoopObserver! {
  let block = block!; return CFRunLoopObserver(activities, repeats, order, { observer, activity, _ in block(observer, activity) }, nil)
}
public func CFRunLoopObserverGetContext(_ observer: CFRunLoopObserver!, _ context: UnsafeMutablePointer<CFRunLoopObserverContext>!) { context.pointee = observer.context; context.pointee.info = observer.info.pointer }
public func CFRunLoopObserverDoesRepeat(_ observer: CFRunLoopObserver!) -> Bool { observer.repeats }
public func CFRunLoopObserverGetActivities(_ observer: CFRunLoopObserver!) -> CFOptionFlags { observer.activities }
public func CFRunLoopObserverGetOrder(_ observer: CFRunLoopObserver!) -> CFIndex { observer.order }
public func CFRunLoopObserverGetTypeID() -> CFTypeID { CFRunLoopObserver._cfTypeID }
public func CFRunLoopObserverInvalidate(_ observer: CFRunLoopObserver!) { observer.invalidate(); observer.info.end() }
public func CFRunLoopObserverIsValid(_ observer: CFRunLoopObserver!) -> Bool { observer.valid }
public func CFRunLoopAddObserver(_ loop: CFRunLoop!, _ observer: CFRunLoopObserver!, _ mode: CFRunLoopMode!) {
  _ = hooked; let name = coreName(mode)
  loop.lock.lock(); defer { loop.lock.unlock() }
  guard observer.valid, !loop.observers.contains(where: { $0.observer === observer && $0.mode == name }) else { return }
  loop.names.insert(name); loop.observers.append((name, observer)); observer.loops.append(loop)
}
public func CFRunLoopRemoveObserver(_ loop: CFRunLoop!, _ observer: CFRunLoopObserver!, _ mode: CFRunLoopMode!) {
  let name = coreName(mode); loop.lock.lock(); defer { loop.lock.unlock() }
  loop.observers.removeAll { $0.observer === observer && $0.mode == name }
}
public func CFRunLoopContainsObserver(_ loop: CFRunLoop!, _ observer: CFRunLoopObserver!, _ mode: CFRunLoopMode!) -> Bool {
  let name = coreName(mode); loop.lock.lock(); defer { loop.lock.unlock() }
  return loop.observers.contains { $0.observer === observer && $0.mode == name }
}

// MARK: Sources

public final class CFRunLoopSource: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 58 }
  fileprivate let context: CFRunLoopSourceContext, info: CFInfo, order: CFIndex
  private let lock = NSLock()
  private var flag = false
  fileprivate var valid = true, loops: [(loop: CFRunLoop, mode: String)] = []
  init(_ context: CFRunLoopSourceContext, order: CFIndex) {
    self.context = context; self.order = order
    info = CFInfo(CFRunLoopTimerContext(version: 0, info: context.info, retain: context.retain, release: context.release, copyDescription: nil))
  }
  fileprivate var signalled: Bool { lock.lock(); defer { lock.unlock() }; return flag }
  /// Whether some loop has it.
  var isScheduled: Bool { lock.lock(); defer { lock.unlock() }; return !loops.isEmpty }
  fileprivate func takeSignal() -> Bool { lock.lock(); defer { lock.unlock() }; let had = flag; flag = false; return had }
  func signal() { lock.lock(); flag = true; lock.unlock() }
  /// Signals it from another thread, and wakes the loops that have it.
  func signalAndWake() { signal(); lock.lock(); let all = loops; lock.unlock(); for one in all { one.loop.wake() } }
  fileprivate func joined(_ loop: CFRunLoop, _ mode: String) { lock.lock(); loops.append((loop, mode)); lock.unlock(); context.schedule?(info.pointer, loop, shown(mode)) }
  fileprivate func left(_ loop: CFRunLoop, _ mode: String) { lock.lock(); loops.removeAll { $0.loop === loop && $0.mode == mode }; lock.unlock(); context.cancel?(info.pointer, loop, shown(mode)) }
  private func shown(_ mode: String) -> CFRunLoopMode { mode == "kCFRunLoopCommonModes" ? .defaultMode : CFRunLoopMode(mode as NSString) }
  func invalidate() {
    lock.lock(); let all = loops, was = valid; valid = false; flag = false; lock.unlock()
    guard was else { return }
    for one in all { CFRunLoopRemoveSource(one.loop, self, CFRunLoopMode(one.mode as NSString)) }
    info.end()
  }
}
public func CFRunLoopSourceCreate(_ allocator: CFAllocator!, _ order: CFIndex, _ context: UnsafeMutablePointer<CFRunLoopSourceContext>!) -> CFRunLoopSource! { CFRunLoopSource(context.pointee, order: order) }
public func CFRunLoopSourceGetContext(_ source: CFRunLoopSource!, _ context: UnsafeMutablePointer<CFRunLoopSourceContext>!) { context.pointee = source.context; context.pointee.info = source.info.pointer }
public func CFRunLoopSourceGetOrder(_ source: CFRunLoopSource!) -> CFIndex { source.order }
public func CFRunLoopSourceGetTypeID() -> CFTypeID { CFRunLoopSource._cfTypeID }
public func CFRunLoopSourceInvalidate(_ source: CFRunLoopSource!) { source.invalidate() }
public func CFRunLoopSourceIsValid(_ source: CFRunLoopSource!) -> Bool { source.valid }
public func CFRunLoopSourceSignal(_ source: CFRunLoopSource!) { if source.valid { source.signal() } }
public func CFRunLoopAddSource(_ loop: CFRunLoop!, _ source: CFRunLoopSource!, _ mode: CFRunLoopMode!) {
  _ = hooked; let name = coreName(mode)
  loop.lock.lock()
  guard source.valid, !loop.sources.contains(where: { $0.source === source && $0.mode == name }) else { loop.lock.unlock(); return }
  loop.names.insert(name); loop.sources.append((name, source)); loop.lock.unlock()
  loop.hold(name); source.joined(loop, name)
}
public func CFRunLoopRemoveSource(_ loop: CFRunLoop!, _ source: CFRunLoopSource!, _ mode: CFRunLoopMode!) {
  let name = coreName(mode); loop.lock.lock()
  guard let at = loop.sources.firstIndex(where: { $0.source === source && $0.mode == name }) else { loop.lock.unlock(); return }
  loop.sources.remove(at: at); loop.lock.unlock()
  loop.hold(name); source.left(loop, name)
}
public func CFRunLoopContainsSource(_ loop: CFRunLoop!, _ source: CFRunLoopSource!, _ mode: CFRunLoopMode!) -> Bool {
  let name = coreName(mode); loop.lock.lock(); defer { loop.lock.unlock() }
  return loop.sources.contains { $0.source === source && $0.mode == name }
}
