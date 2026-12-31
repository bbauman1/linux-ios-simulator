#if os(Linux)
import Dispatch
import Foundation
import Glibc

// Sources that watch a file, which Dispatch makes only on Apple's systems. Here inotify watches.

/// Opens a file only to watch it. Linux has no such mode, so it opens for reading.
public let O_EVTONLY: Int32 = O_RDONLY

public protocol DispatchSourceFileSystemObject: DispatchSourceProtocol, Sendable {
  var handle: Int32 { get }
  var data: DispatchSource.FileSystemEvent { get }
  var mask: DispatchSource.FileSystemEvent { get }
}
extension DispatchSource {
  public class func makeFileSystemObjectSource(fileDescriptor: Int32, eventMask: DispatchSource.FileSystemEvent, queue: DispatchQueue? = nil) -> any DispatchSourceFileSystemObject {
    FileEventSource(fileDescriptor, eventMask, queue)
  }
}
private final class FileEventSource: DispatchSourceFileSystemObject, @unchecked Sendable {
  let handle: Int32, mask: DispatchSource.FileSystemEvent
  let watch: Int32, source: any DispatchSourceRead
  private let lock = NSLock()
  private var latest: DispatchSource.FileSystemEvent = [], size: off_t = 0, links: nlink_t = 0

  init(_ handle: Int32, _ mask: DispatchSource.FileSystemEvent, _ queue: DispatchQueue?) {
    (self.handle, self.mask) = (handle, mask)
    let watch = inotify_init1(Int32(IN_NONBLOCK | IN_CLOEXEC))
    self.watch = watch
    // The file may have been moved since it was opened, but its descriptor still leads to it.
    inotify_add_watch(watch, "/proc/self/fd/\(handle)", UInt32(IN_MODIFY | IN_ATTRIB | IN_MOVE_SELF | IN_DELETE_SELF | IN_CREATE | IN_DELETE | IN_MOVED_FROM | IN_MOVED_TO))
    source = DispatchSource.makeReadSource(fileDescriptor: watch, queue: queue)
    (size, links) = state
    source.setCancelHandler { close(watch) }
  }
  private var state: (off_t, nlink_t) { var info = stat(); return fstat(handle, &info) == 0 ? (info.st_size, info.st_nlink) : (0, 0) }
  var data: DispatchSource.FileSystemEvent { lock.lock(); defer { lock.unlock() }; return latest }

  /// Reads what happened and says whether the app asked for any of it.
  private func hasNews() -> Bool {
    var bits: UInt32 = 0
    withUnsafeTemporaryAllocation(byteCount: 4096, alignment: 8) { buffer in
      while case let count = read(watch, buffer.baseAddress!, buffer.count), count > 0 {
        var place = 0
        while place + 16 <= count {
          bits |= buffer.loadUnaligned(fromByteOffset: place + 4, as: UInt32.self)
          place += 16 + Int(buffer.loadUnaligned(fromByteOffset: place + 12, as: UInt32.self))
        }
      }
    }
    func has(_ flags: Int32) -> Bool { bits & UInt32(flags) != 0 }
    let (newSize, newLinks) = state
    lock.lock(); defer { lock.unlock() }
    var events: DispatchSource.FileSystemEvent = []
    if has(IN_MODIFY | IN_CREATE | IN_DELETE | IN_MOVED_FROM | IN_MOVED_TO) { events.insert(.write) }
    if newSize > size { events.insert(.extend) }
    if has(IN_MOVE_SELF) { events.insert(.rename) }
    if newLinks != links { events.insert(.link) } else if has(IN_ATTRIB) { events.insert(.attrib) }
    // While the descriptor is open, a removed file only loses its last name.
    if has(IN_DELETE_SELF) || newLinks == 0 && links > 0 { events.insert(.delete) }
    (size, links) = (newSize, newLinks)
    latest = events.intersection(mask)
    return !latest.isEmpty
  }
  func wrapped(_ handler: (() -> Void)?) -> () -> Void { { [weak self] in if self?.hasNews() == true { handler?() } } }
  func closing(_ handler: (() -> Void)?) -> () -> Void { { [watch] in close(watch); handler?() } }
}
/// Dispatch's own versions of these only work for its own sources.
extension DispatchSourceFileSystemObject {
  private var own: FileEventSource { self as! FileEventSource }
  public func setEventHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (() -> Void)?) { own.source.setEventHandler(qos: qos, flags: flags, handler: own.wrapped(handler)) }
  public func setEventHandler(handler: DispatchWorkItem) { own.source.setEventHandler(handler: own.wrapped { handler.perform() }) }
  public func setCancelHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (() -> Void)?) { own.source.setCancelHandler(qos: qos, flags: flags, handler: own.closing(handler)) }
  public func setCancelHandler(handler: DispatchWorkItem) { own.source.setCancelHandler(handler: own.closing { handler.perform() }) }
  public func setRegistrationHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (() -> Void)?) { own.source.setRegistrationHandler(qos: qos, flags: flags, handler: handler) }
  public func setRegistrationHandler(handler: DispatchWorkItem) { own.source.setRegistrationHandler(handler: handler) }
  public func activate() { own.source.activate() }
  public func cancel() { own.source.cancel() }
  public func resume() { own.source.resume() }
  public func suspend() { own.source.suspend() }
  public var isCancelled: Bool { own.source.isCancelled }
}

extension DispatchQueue: @retroactive Equatable, @retroactive Hashable {
  /// The queue in C. `DispatchQueue.main` makes a new object around it each time, with this as the only field.
  private var inside: UnsafeRawPointer { withExtendedLifetime(self) { Unmanaged.passUnretained(self).toOpaque().load(fromByteOffset: 16, as: UnsafeRawPointer.self) } }
  public static func == (a: DispatchQueue, b: DispatchQueue) -> Bool { a.inside == b.inside }
  public func hash(into hasher: inout Hasher) { hasher.combine(inside) }
}
#endif
