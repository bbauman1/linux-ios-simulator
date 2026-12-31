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

    // Apple's C functions take what may be nil
    let place = NSTemporaryDirectory() + "optional-\(UUID().uuidString)", stream: UnsafeMutablePointer<FILE>? = fopen(place, "w+")
    var word = [CChar](repeating: 0, count: 8)
    fputs("tapsim", stream); fseek(stream, -3, SEEK_END); fgets(&word, 8, stream); fflush(stream)
    same(String(cString: word), "sim", "a file that may be nil"); same(ftell(stream), 6, "its place"); fclose(stream); unlink(place)
    let folder: OpaquePointer? = opendir("/"); check(readdir(folder) != nil, "a folder that may be nil"); closedir(folder)
    let words: UnsafePointer<CChar>? = nil; check(words == nil || strlen(words) == 0, "text that may be nil")
    let nowhere: UnsafeMutableRawPointer? = nil; memset(nowhere, 0, 0); memmove(nowhere, nowhere, 0); same(memcmp(nowhere, nowhere, 0), 0, "nothing equals nothing")
    let suites: [SSLCipherSuite] = [0x1301]; same(suites.count, 1, "cipher suites")
    finish("FileEvents")
  }
}
