import CoreFoundation
import ObjectiveC

// Core Foundation's run loops, on top of RunLoop. frameworks/Sources/CoreFoundation/RunLoop.swift does the same with
// the C functions of the Foundation that comes with stock Swift.

public final class CFRunLoop: Hashable, @unchecked Sendable {
  let loop: RunLoop, thread: Thread
  init(_ loop: RunLoop, _ thread: Thread) { self.loop = loop; self.thread = thread }
  public static func == (a: CFRunLoop, b: CFRunLoop) -> Bool { a.loop === b.loop }
  public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(loop)) }
}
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
private func takeStopRequest(_ loop: RunLoop) -> Bool {
  stopLock.lock(); defer { stopLock.unlock() }
  return stopRequests.remove(ObjectIdentifier(loop)) != nil
}
private func runLoopMode(_ name: CFString) -> RunLoop.Mode {
  switch name as String {
  case "kCFRunLoopDefaultMode": .default
  case "kCFRunLoopCommonModes": .common
  case let other: RunLoop.Mode(rawValue: other)
  }
}

public func CFRunLoopGetCurrent() -> CFRunLoop! { CFRunLoop(.current, .current) }
public func CFRunLoopGetMain() -> CFRunLoop! { CFRunLoop(.main, .main) }
public func CFRunLoopRun() {
  while true {
    let result = CFRunLoopRunInMode(.defaultMode, 1e10, false)
    if result == .stopped || result == .finished { return }
  }
}
public func CFRunLoopStop(_ loop: CFRunLoop!) {
  stopLock.lock(); stopRequests.insert(ObjectIdentifier(loop.loop)); stopLock.unlock()
  CFRunLoopWakeUp(loop)
}
public func CFRunLoopWakeUp(_ loop: CFRunLoop!) { _perform(on: loop.thread, inModes: [.common]) {} }
@discardableResult public func CFRunLoopRunInMode(_ mode: CFRunLoopMode!, _ seconds: CFTimeInterval, _ returnAfterSourceHandled: Bool) -> CFRunLoopRunResult {
  CFRunLoopRunInMode(mode.rawValue, seconds, returnAfterSourceHandled)
}
/// Code written for Linux passes the mode as text.
@discardableResult public func CFRunLoopRunInMode(_ mode: CFString, _ seconds: CFTimeInterval, _ returnAfterSourceHandled: Bool) -> CFRunLoopRunResult {
  let loop = RunLoop.current, end = Date(timeIntervalSinceNow: seconds), mode = runLoopMode(mode)
  while true {
    let ran = loop.run(mode: mode, before: end)
    if takeStopRequest(loop) { return .stopped }
    if !ran { return .finished }
    if Date() >= end { return .timedOut }
    if returnAfterSourceHandled { return .handledSource }
  }
}
public func CFRunLoopPerformBlock(_ loop: CFRunLoop!, _ mode: CFTypeRef!, _ block: @escaping () -> Void) {
  let names = (mode as? NSArray).map { $0.compactMap { $0 as? NSString } } ?? [mode as? NSString].compactMap { $0 }
  _perform(on: loop.thread, inModes: names.map(runLoopMode), block)
}
