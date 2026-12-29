import Foundation

// Run loops. libFoundation has all of this and does not show it to Swift.
@_silgen_name("CFRunLoopGetCurrent") private func runLoopGetCurrent() -> UnsafeMutableRawPointer
@_silgen_name("CFRunLoopGetMain") private func runLoopGetMain() -> UnsafeMutableRawPointer
@_silgen_name("CFRunLoopRun") private func runLoopRun()
@_silgen_name("CFRunLoopRunInMode") private func runLoopRunInMode(_ mode: UnsafeRawPointer, _ seconds: Double, _ once: UInt8) -> Int32
@_silgen_name("CFRunLoopStop") private func runLoopStop(_ loop: UnsafeMutableRawPointer)
@_silgen_name("CFRunLoopWakeUp") private func runLoopWakeUp(_ loop: UnsafeMutableRawPointer)
@_silgen_name("CFRunLoopIsWaiting") private func runLoopIsWaiting(_ loop: UnsafeMutableRawPointer) -> UInt8
@_silgen_name("CFRunLoopPerformBlock") private func runLoopPerformBlock(_ loop: UnsafeMutableRawPointer, _ mode: UnsafeRawPointer, _ block: @convention(block) () -> Void)
@_silgen_name("CFRetain") private func retain(_ object: UnsafeMutableRawPointer) -> UnsafeMutableRawPointer
@_silgen_name("CFRelease") private func release(_ object: UnsafeMutableRawPointer)

public final class CFRunLoop: Hashable, @unchecked Sendable {
  fileprivate let loop: UnsafeMutableRawPointer
  fileprivate init(_ loop: UnsafeMutableRawPointer) { self.loop = retain(loop) }
  deinit { release(loop) }
  public static func == (a: CFRunLoop, b: CFRunLoop) -> Bool { a.loop == b.loop }
  public func hash(into hasher: inout Hasher) { hasher.combine(loop) }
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

public func CFRunLoopGetCurrent() -> CFRunLoop! { CFRunLoop(runLoopGetCurrent()) }
public func CFRunLoopGetMain() -> CFRunLoop! { CFRunLoop(runLoopGetMain()) }
public func CFRunLoopRun() { runLoopRun() }
public func CFRunLoopStop(_ loop: CFRunLoop!) { runLoopStop(loop.loop) }
public func CFRunLoopWakeUp(_ loop: CFRunLoop!) { runLoopWakeUp(loop.loop) }
public func CFRunLoopIsWaiting(_ loop: CFRunLoop!) -> Bool { runLoopIsWaiting(loop.loop) != 0 }
@discardableResult public func CFRunLoopRunInMode(_ mode: CFRunLoopMode!, _ seconds: CFTimeInterval, _ returnAfterSourceHandled: Bool) -> CFRunLoopRunResult {
  CFRunLoopRunInMode(mode.rawValue, seconds, returnAfterSourceHandled)
}
/// Code written for Linux passes the mode as text.
@discardableResult public func CFRunLoopRunInMode(_ mode: CFString, _ seconds: CFTimeInterval, _ returnAfterSourceHandled: Bool) -> CFRunLoopRunResult {
  withExtendedLifetime(mode) { CFRunLoopRunResult(rawValue: runLoopRunInMode(Unmanaged.passUnretained(mode).toOpaque(), seconds, returnAfterSourceHandled ? 1 : 0)) ?? .finished }
}
public func CFRunLoopPerformBlock(_ loop: CFRunLoop!, _ mode: CFTypeRef!, _ block: @escaping () -> Void) {
  withExtendedLifetime(mode) { runLoopPerformBlock(loop.loop, Unmanaged.passUnretained(mode!).toOpaque(), block) }
}
