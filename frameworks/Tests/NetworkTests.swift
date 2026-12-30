import Foundation
import Network
import SystemConfiguration

@main struct Main {
    static func main() async {
        same(NWEndpoint.Host("10.0.0.1"), .ipv4(IPv4Address("10.0.0.1")!), "IPv4"); same(NWEndpoint.Host("example.com"), .name("example.com", nil), "name")
        check(IPv6Address("::ffff:1.2.3.4")?.asIPv4 == IPv4Address("1.2.3.4") && IPv6Address("fe80::1")!.isLinkLocal, "IPv6")
        same("\(NWEndpoint.hostPort(host: "a.b", port: 443))", "a.b:443", "description"); same(NWEndpoint.Port("https"), .https, "service name")

        setenv("SIM_NETWORK", "wifi", 1)
        let monitor = NWPathMonitor()
        same(monitor.currentPath.status, .satisfied, "status"); check(monitor.currentPath.usesInterfaceType(.wifi), "Wi-Fi")
        let path: NWPath = await withCheckedContinuation { c in
            monitor.pathUpdateHandler = { c.resume(returning: $0) }
            monitor.start(queue: DispatchQueue(label: "monitor"))
        }
        check(path.status == .satisfied && !path.isExpensive && path.supportsDNS, "first update")
        monitor.cancel()
        same(NWPathMonitor(requiredInterfaceType: .cellular).currentPath.status, .unsatisfied, "no cellular")

        var flags = SCNetworkReachabilityFlags()
        let target = SCNetworkReachabilityCreateWithName(nil, "example.com")!
        check(SCNetworkReachabilityGetFlags(target, &flags) && flags == .reachable, "reachable")
        setenv("SIM_NETWORK", "none", 1)
        check(SCNetworkReachabilityGetFlags(target, &flags) && flags.isEmpty, "not reachable")
        unsetenv("SIM_NETWORK")
        print("  this machine: \(NWPathMonitor().currentPath)")
        await connections()
        finish("Network, SystemConfiguration")
    }
}

/// Collects what handlers report, and waits for something with a limit of five seconds.
final class Log: @unchecked Sendable {
    private let lock = NSLock(); private var items: [String] = [], bytes = Data()
    func add(_ item: String) { lock.withLock { items.append(item) } }
    func add(_ data: Data) { lock.withLock { bytes.append(data) } }
    var all: [String] { lock.withLock { items } }
    var data: Data { lock.withLock { bytes } }
    func wait(_ test: @Sendable (Log) -> Bool) async -> Bool {
        for _ in 0..<500 { if test(self) { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }
        return test(self)
    }
    func wait(for item: String) async -> Bool { await wait { $0.all.contains(item) } }
}

extension Main {
    static let queue = DispatchQueue(label: "app")
    /// A server that sends back what it gets, and closes when the client has finished.
    static func echo(_ parameters: NWParameters, _ log: Log, _ kept: Kept) async throws -> NWListener {
        let listener = try NWListener(using: parameters)
        listener.stateUpdateHandler = { log.add("listener \($0)") }
        listener.newConnectionHandler = { connection in
            kept.add(connection); log.add("accepted")
            connection.start(queue: queue)
            @Sendable func next() {
                connection.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, isComplete, error in
                    let isLast = isComplete && !parameters.isUDP
                    if data != nil || isLast { connection.send(content: data, contentContext: isLast ? .finalMessage : .defaultMessage, completion: .contentProcessed { _ in }) }
                    if error == nil, !isLast { next() }
                }
            }
            next()
        }
        listener.start(queue: queue)
        sure(await log.wait(for: "listener ready"), "listener ready")
        return listener
    }
    final class Kept: @unchecked Sendable { private let lock = NSLock(); private var list: [NWConnection] = []; func add(_ c: NWConnection) { lock.withLock { list.append(c) } }; func cancel() { lock.withLock { list.forEach { $0.cancel() } } } }

    static func connections() async {
        do {
            // TCP: more than the socket's buffers hold, both ways, in order
            let log = Log(), kept = Kept(), listener = try await echo(.tcp, log, kept)
            check((listener.port?.rawValue ?? 0) > 0, "a port was chosen")
            let tcp = NWProtocolTCP.Options()
            tcp.noDelay = true; tcp.enableKeepalive = true; tcp.keepaliveIdle = 5; tcp.keepaliveCount = 2; tcp.keepaliveInterval = 5; tcp.connectionTimeout = 5
            let connection = NWConnection(host: "127.0.0.1", port: listener.port!, using: NWParameters(tls: nil, tcp: tcp))
            connection.stateUpdateHandler = { log.add("\($0)"); dispatchPrecondition(condition: .onQueue(queue)) }
            connection.viabilityUpdateHandler = { log.add("viable \($0)") }
            let big = Data((0..<8_000_000).map { UInt8(truncatingIfNeeded: $0 &* 31 >> 3) })
            connection.send(content: Data("early ".utf8), completion: .contentProcessed { log.add("sent early \($0 == nil)") })  // before start
            connection.start(queue: queue)
            sure(await log.wait(for: "ready"), "ready"); sure(await log.wait(for: "sent early true"), "sent before start")
            check(log.all.filter { !$0.hasPrefix("l") && $0 != "accepted" }.starts(with: ["preparing"]), "preparing first")
            sure(await log.wait(for: "viable true"), "viable")
            same(connection.currentPath?.remoteEndpoint, .hostPort(host: "127.0.0.1", port: listener.port!), "remote end")
            connection.send(content: big, contentContext: .finalMessage, completion: .contentProcessed { log.add("sent big \($0 == nil)") })
            @Sendable func next() {
                connection.receive(minimumIncompleteLength: 1, maximumLength: 100_000) { data, _, isComplete, error in
                    if let data { log.add(data); if data.count > 100_000 { log.add("too much") } }
                    if isComplete { log.add("complete") } else if error == nil { next() }
                }
            }
            next()
            sure(await log.wait(for: "complete"), "the other side closed"); check(log.data == Data("early ".utf8) + big, "8 MB came back"); check(!log.all.contains("too much"), "maximum length")
            connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { data, _, isComplete, _ in log.add("after \(data?.count ?? -1) \(isComplete)") }
            sure(await log.wait(for: "after -1 true"), "nothing after the end")
            connection.cancel()
            sure(await log.wait(for: "cancelled"), "cancelled")
            connection.send(content: Data([1]), completion: .contentProcessed { log.add("late \($0 == .posix(.ECANCELED))") })
            sure(await log.wait(for: "late true"), "sending after cancel")

            // Exact lengths, and a cancel while a receive waits
            let exact = NWConnection(host: "localhost", port: listener.port!, using: .tcp)
            exact.start(queue: queue)
            exact.receive(minimumIncompleteLength: 4, maximumLength: 4) { data, _, _, _ in log.add("four \(data.map { String(decoding: $0, as: UTF8.self) } ?? "")") }
            exact.receive(minimumIncompleteLength: 2, maximumLength: 2) { data, _, _, _ in log.add("two \(data.map { String(decoding: $0, as: UTF8.self) } ?? "")") }
            exact.send(content: Data("ab".utf8), completion: .idempotent); exact.send(content: Data("cdef".utf8), completion: .idempotent)
            sure(await log.wait(for: "two ef"), "second part"); check(log.all.contains("four abcd"), "first part")
            exact.receive(minimumIncompleteLength: 1, maximumLength: 9) { _, _, _, error in log.add("ended by \(String(describing: error))") }
            exact.cancel()
            sure(await log.wait { $0.all.contains { $0.hasPrefix("ended by") && $0.contains("ECANCELED") || $0.contains("rawValue: 125") } }, "a waiting receive ends")
            let port = listener.port!
            listener.cancel(); kept.cancel()
            sure(await log.wait(for: "listener cancelled"), "listener cancelled")

            // Nobody listens: waiting, as on iOS, and restart() tries again
            let refused = NWConnection(host: "127.0.0.1", port: port, using: .tcp), other = Log()
            refused.stateUpdateHandler = { if case .waiting(let error) = $0 { other.add(error == .posix(.ECONNREFUSED) ? "refused" : "\(error)") } else { other.add("\($0)") } }
            refused.start(queue: queue)
            sure(await other.wait(for: "refused"), "refused")
            refused.restart()
            sure(await other.wait { $0.all.filter { $0 == "refused" }.count == 2 }, "tried again")
            refused.cancel()
            sure(await other.wait(for: "cancelled"), "cancelled while waiting")

            // UDP keeps messages apart
            let datagrams = Log(), peers = Kept(), server = try await echo(.udp, datagrams, peers)
            let udp = NWConnection(host: "127.0.0.1", port: server.port!, using: .udp)
            udp.start(queue: queue)
            for text in ["one", "two", "three"] { udp.receiveMessage { data, _, isComplete, _ in datagrams.add("\(String(decoding: data ?? Data(), as: UTF8.self)) \(isComplete) \(text)") } }
            for text in ["one", "two", "three"] { udp.send(content: Data(text.utf8), completion: .idempotent) }
            sure(await datagrams.wait(for: "three true three"), "datagrams"); check(datagrams.all.contains("one true one") && datagrams.all.contains("two true two"), "in order")
            same(datagrams.all.filter { $0 == "accepted" }.count, 1, "one connection for each peer")
            udp.cancel(); server.cancel(); peers.cancel()

            let secure = NWConnection(host: "127.0.0.1", port: 443, using: .tls), tls = Log()
            secure.stateUpdateHandler = { if case .failed = $0 { tls.add("failed") } }
            secure.start(queue: queue)
            sure(await tls.wait(for: "failed"), "TLS fails instead of sending in the clear")
        } catch { check(false, "\(error)") }
    }
}
extension NWParameters { var isUDP: Bool { defaultProtocolStack.transportProtocol is NWProtocolUDP.Options } }
func sure(_ value: Bool, _ what: String) { check(value, what) }
