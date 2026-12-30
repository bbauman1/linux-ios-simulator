import Dispatch
import Foundation
import FoundationAdditions

@main struct Main {
  static func main() {
    check(DispatchQueue.main == DispatchQueue.main && DispatchQueue.main != DispatchQueue.global() && Set([DispatchQueue.main, .main]).count == 1, "queues compare by what they are")

    let path = NSTemporaryDirectory() + "watched-\(UUID().uuidString)"
    try! "a".write(toFile: path, atomically: false, encoding: .utf8)
    let file = open(path, O_EVTONLY), queue = DispatchQueue(label: "watch"), done = DispatchSemaphore(value: 0)
    let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: file, eventMask: [.write, .delete], queue: queue)
    nonisolated(unsafe) var seen: DispatchSource.FileSystemEvent = [], wasClosed = false
    nonisolated(unsafe) let watched = source
    source.setEventHandler { seen.formUnion(watched.data); if watched.data.contains(.delete) { watched.cancel() } }
    source.setCancelHandler { wasClosed = close(watched.handle) == 0; done.signal() }
    source.resume()
    queue.async { let handle = FileHandle(forWritingAtPath: path)!; handle.write(Data("bc".utf8)); handle.closeFile(); unlink(path) }
    check(done.wait(timeout: .now() + 5) == .success && seen == [.write, .delete] && wasClosed && source.isCancelled, "a source tells what happens to a file")
    finish("FileEvents")
  }
}
