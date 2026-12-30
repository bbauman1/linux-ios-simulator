@_implementationOnly import CNetwork
import Dispatch
import Foundation
import Glibc

/// Waits for sockets on a thread of its own. Dispatch's sources lose events on Linux when they are suspended often,
/// or when one socket has both a reading and a writing source.
final class Poller: @unchecked Sendable {
    static let shared = Poller()
    private let epoll = sim_poll_create(), lock = NSLock()
    private var watches: [UInt64: Watch] = [:], last: UInt64 = 0

    /// One socket. `arm` asks for a single call of the handler, on the queue, once the socket can be read or written.
    final class Watch: @unchecked Sendable {
        fileprivate let fd: Int32, queue: DispatchQueue, id: UInt64, handler: @Sendable () -> Void
        fileprivate init(_ fd: Int32, _ queue: DispatchQueue, _ id: UInt64, _ handler: @escaping @Sendable () -> Void) { self.fd = fd; self.queue = queue; self.id = id; self.handler = handler }
        func arm(read: Bool, write: Bool) {
            sim_poll_arm(Poller.shared.epoll, fd, id, read ? 1 : 0, write ? 1 : 0)
        }
        /// Also closes the socket.
        func close() {
            Poller.shared.lock.withLock { Poller.shared.watches[id] = nil }
            sim_poll_remove(Poller.shared.epoll, fd)
            Glibc.close(fd)
        }
    }
    func watch(_ fd: Int32, _ queue: DispatchQueue, _ handler: @escaping @Sendable () -> Void) -> Watch {
        let watch = lock.withLock { () -> Watch in
            last += 1
            let watch = Watch(fd, queue, last, handler)
            watches[last] = watch
            return watch
        }
        sim_poll_add(epoll, fd, watch.id)
        return watch
    }
    private init() {
        let thread = Thread { [self] in
            var ids = [UInt64](repeating: 0, count: 64)
            while true {
                let n = sim_poll_wait(epoll, &ids, 64)
                for id in ids[..<Int(n)] {
                    guard let watch = lock.withLock({ watches[id] }) else { continue }
                    watch.queue.async { [self] in if lock.withLock({ watches[id] }) != nil { watch.handler() } }
                }
            }
        }
        thread.name = "Network"
        thread.start()
    }
}
