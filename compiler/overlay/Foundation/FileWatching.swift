// DispatchSource.makeFileSystemObjectSource, on Linux's inotify.
import Dispatch
import ObjectiveC
import SimDarwin

extension DispatchSource {
  public class func makeFileSystemObjectSource(fileDescriptor: Int32, eventMask: FileSystemEvent, queue: DispatchQueue? = nil) -> any DispatchSourceFileSystemObject {
    FileWatch(fileDescriptor, eventMask, queue)
  }
}

// Dispatch has these for its own sources, which it expects behind every such protocol.
extension DispatchSourceFileSystemObject {
  private var watch: FileWatch { self as! FileWatch }
  public var handle: Int32 { watch.file }
  public var data: DispatchSource.FileSystemEvent { watch.found }
  public var mask: DispatchSource.FileSystemEvent { watch.wanted }
  public var isCancelled: Bool { watch.source.isCancelled }
  public func setEventHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (@convention(block) () -> Void)?) { watch.handler = handler }
  public func setEventHandler(handler: DispatchWorkItem) { watch.handler = { handler.perform() } }
  public func setCancelHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (@convention(block) () -> Void)?) { watch.onCancel = handler }
  public func setCancelHandler(handler: DispatchWorkItem) { watch.onCancel = { handler.perform() } }
  public func setRegistrationHandler(qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [], handler: (@convention(block) () -> Void)?) {
    watch.source.setRegistrationHandler(qos: qos, flags: flags, handler: handler)
  }
  public func setRegistrationHandler(handler: DispatchWorkItem) { watch.source.setRegistrationHandler(handler: handler) }
  public func cancel() { watch.source.cancel() }
  public func resume() { watch.source.resume() }
  public func suspend() { watch.source.suspend() }
  public func activate() { watch.source.activate() }
}

private final class FileWatch: NSObject, DispatchSourceFileSystemObject, @unchecked Sendable {
  let file: Int32, wanted: DispatchSource.FileSystemEvent
  private(set) var found: DispatchSource.FileSystemEvent = []
  private let events: Int32
  let source: any DispatchSourceRead
  var handler: (() -> Void)?, onCancel: (() -> Void)?

  // Linux names the file, not the descriptor, but /proc has a link from one to the other.
  init(_ file: Int32, _ wanted: DispatchSource.FileSystemEvent, _ queue: DispatchQueue?) {
    self.file = file; self.wanted = wanted
    events = inotify_init1(Int32(IN_NONBLOCK | IN_CLOEXEC))
    inotify_add_watch(events, "/proc/self/fd/\(file)", UInt32(IN_MODIFY | IN_ATTRIB | IN_MOVE_SELF | IN_DELETE_SELF | IN_CREATE | IN_DELETE | IN_MOVED_FROM | IN_MOVED_TO))
    source = DispatchSource.makeReadSource(fileDescriptor: events, queue: queue)
    super.init()
    let events = events
    source.setEventHandler { [weak self] in self?.read() }
    source.setCancelHandler { [weak self] in close(events); self?.onCancel?(); self?.onCancel = nil; self?.handler = nil }
  }
  private func read() {
    var found: DispatchSource.FileSystemEvent = [], info = stat()
    withUnsafeTemporaryAllocation(byteCount: 4096, alignment: 8) { buffer in
      while case let n = SimDarwin.read(events, buffer.baseAddress!, 4096), n > 0 {
        var at = 0
        while at < n {
          let kind = Int32(bitPattern: buffer.load(fromByteOffset: at + 4, as: UInt32.self)), name = buffer.load(fromByteOffset: at + 12, as: UInt32.self)
          if kind & (IN_MODIFY | IN_CREATE | IN_DELETE | IN_MOVED_FROM | IN_MOVED_TO) != 0 { found.formUnion([.write, .extend]) }
          if kind & IN_ATTRIB != 0 { found.insert(.attrib) }
          if kind & IN_MOVE_SELF != 0 { found.insert(.rename) }
          if kind & IN_DELETE_SELF != 0 { found.insert(.delete) }
          at += 16 + Int(name)
        }
      }
    }
    // Deleting a file that is still open only changes its number of links.
    if found.contains(.attrib), fstat(file, &info) == 0 { found.insert(info.st_nlink == 0 ? .delete : .link) }
    self.found = found.intersection(wanted)
    if !self.found.isEmpty { handler?() }
  }
}
