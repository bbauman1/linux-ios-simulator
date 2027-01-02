import CoreFoundation
import Foundation

final class Ears: NSObject, StreamDelegate, @unchecked Sendable {
  var events: [Stream.Event] = [], got = ""; let bell = DispatchSemaphore(value: 0)
  func stream(_ stream: Stream, handle event: Stream.Event) {
    events.append(event)
    if event == .hasBytesAvailable, let input = stream as? InputStream { var b = [UInt8](repeating: 0, count: 99); let n = input.read(&b, maxLength: 99); if n > 0 { got += String(decoding: b[..<n], as: UTF8.self) } }
    if event == .endEncountered || event == .errorOccurred { bell.signal() }
  }
}
/// Answers one connection in capitals.
func server() -> Int {
  let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0); var a = sockaddr_in(); a.sin_family = sa_family_t(AF_INET); a.sin_addr.s_addr = UInt32(0x7F00_0001).bigEndian; var size = socklen_t(MemoryLayout.size(ofValue: a))
  withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(s, $0, size); _ = getsockname(s, $0, &size) } }; listen(s, 1)
  Thread.detachNewThread { let c = accept(s, nil, nil); var b = [UInt8](repeating: 0, count: 99); let n = recv(c, &b, 99, 0); let up = Array(String(decoding: b[..<max(n, 0)], as: UTF8.self).uppercased().utf8); _ = send(c, up, up.count, 0); close(c); close(s) }
  return Int(UInt16(bigEndian: a.sin_port))
}
@main struct Main {
  static func main() throws {
    // On a queue
    var read: Unmanaged<CFReadStream>?, write: Unmanaged<CFWriteStream>?
    CFStreamCreatePairWithSocketToHost(nil, "127.0.0.1" as NSString, UInt32(server()), &read, &write)
    let input: InputStream = read!.takeRetainedValue(), output: OutputStream = write!.takeRetainedValue(), ears = Ears(), queue = DispatchQueue(label: "streams")
    same(input.streamStatus, .notOpen, "not open"); input.delegate = ears; CFReadStreamSetDispatchQueue(input, queue); input.open(); output.open(); same(output.write([104, 105], maxLength: 2), 2, "writes")
    check(ears.bell.wait(timeout: .now() + 5) == .success, "ends"); queue.sync { same(ears.got, "HI", "the answer"); same(ears.events.first, .openCompleted, "opens first"); same(ears.events.last, .endEncountered, "ends last") }
    same(input.property(forKey: Stream.PropertyKey(CFStreamPropertyKey.socketRemoteHostName.rawValue as String)) as? String, "127.0.0.1", "whose"); input.delegate = nil; input.close(); output.close(); same(input.streamStatus, .closed, "closed")
    // On a run loop, as older code does it
    var i: InputStream?, o: OutputStream?
    #if SIM_OBJC_RUNTIME
    Stream.getStreamsToHost(withName: "127.0.0.1", port: server(), inputStream: &i, outputStream: &o)
    #else
    Stream.getStreamsToHost(withName: "127.0.0.1", port: server(), inputStream: AutoreleasingUnsafeMutablePointer(&i), outputStream: AutoreleasingUnsafeMutablePointer(&o))
    #endif
    let second = Ears()
    i!.delegate = second; i!.schedule(in: .current, forMode: .default); i!.open(); o!.open(); _ = o!.write([111, 107], maxLength: 2); let end = Date() + 5
    while second.events.last != .endEncountered, Date() < end { RunLoop.current.run(mode: .default, before: Date() + 0.1) }
    same(second.got, "OK", "over the run loop"); i!.remove(from: .current, forMode: .default); i!.close(); o!.close()
    // Foundation's own ones, given to Core Foundation
    let data = InputStream(data: Data("own".utf8)); check(CFReadStreamOpen(data), "opens"); var b = [UInt8](repeating: 0, count: 9); same(CFReadStreamRead(data, &b, 9), 3, "reads"); same(CFGetTypeID(data), CFReadStreamGetTypeID(), "its type")
    finish("Streams")
  }
}
