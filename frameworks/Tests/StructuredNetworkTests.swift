import Foundation
import FoundationAdditions
import Network
import Security
import Synchronization

// NetworkConnection, NetworkListener and NetworkBrowser: each kind of protocol goes from one to the other and back.
struct Move: Codable, Equatable, Sendable { var name: String, x: Int }
enum Shape: Int { case circle = 1, square = 7 }
final class States: Sendable {
    private let list = Mutex<[String]>([])
    func add(_ it: String) { list.withLock { $0.append(it) } }
    var all: [String] { list.withLock { $0 } }
    func wait(_ it: String) async -> Bool { for _ in 0..<500 { if all.contains(where: { $0.hasPrefix(it) }) { return true }; try? await Task.sleep(for: .milliseconds(10)) }; return false }
}
func port<P>(_ listener: NetworkListener<P>) async -> NWEndpoint.Port {
    for _ in 0..<500 { if let port = listener.port { return port }; try? await Task.sleep(for: .milliseconds(10)) }
    return 0
}
/// Runs a listener that way for as long as the client needs it.
func with<P>(isolation: isolated (any Actor)? = #isolation, _ listener: NetworkListener<P>, _ serve: @escaping @Sendable (NetworkConnection<P>) async throws -> Void, _ client: (NWEndpoint) async throws -> Void) async throws {
    let server = Task { try await listener.run(serve) }
    try await client(.hostPort(host: "127.0.0.1", port: await port(listener)))
    server.cancel()
    let end = await server.result
    if case .failure(let error) = end { check(error is CancellationError, "a listener ends when its task is cancelled") } else { check(false, "a listener ends with an error") }
}

/// As WiFiAware's: the simulated phone has no such radio.
struct NoRadio: ListenerProvider, BrowserProvider {
    var service: NWListener.Service { .init(type: "_none._tcp") }
    var _descriptor: NWBrowser.Descriptor { .bonjour(type: "_none._tcp", domain: nil) }
    var _problem: NWError? { .posix(.ENODEV) }
    func _found(_ result: NWBrowser.Result) -> NWEndpoint? { result.endpoint }
}

@main struct Tests {
    static func main() async throws {
        // Something that can't work in the simulator fails at once, and says so to the app's handler too.
        let told = States()
        var failures: [NWError?] = []
        do { try await NetworkListener(for: NoRadio()) { TCP() }.onStateUpdate { told.add("listener \($1 == .failed(.posix(.ENODEV)))") }.run { _ in } } catch { failures.append(error as? NWError) }
        do { try await NetworkBrowser(for: NoRadio()).onStateUpdate { told.add("browser \($1 == .failed(.posix(.ENODEV)))") }.run { _ in } } catch { failures.append(error as? NWError) }
        same(failures, [.posix(.ENODEV), .posix(.ENODEV)], "no radio"); same(told.all, ["listener true", "browser true"], "no radio, told")

        // TCP: bytes, numbers and the end of the stream
        try await with(NetworkListener(using: .parameters { TCP() }.localOnly(true)), { connection in
            let size = try await connection.receive(as: UInt32.self).content
            let text = try await connection.receive(exactly: Int(size)).content
            try await connection.send(UInt16(text.count))
            try await connection.send(Data(text.reversed()))
            try await connection.send(Data("end".utf8), endOfStream: true)
        }) { place in
            let states = States()
            let connection = NetworkConnection(to: place) { TCP { IP().version(.v4) }.noDelay(true).connectionTimeout(5) }.onStateUpdate { states.add("\($1)"); _ = $0 }
            same(connection.state, .setup, "nothing happens before the first call")
            try await connection.send(UInt32(5)); try await connection.send(Data("hello".utf8))
            let count = try await connection.receive(as: UInt16.self).content
            same(count, 5, "a number")
            let bytes1 = try await connection.receive(exactly: 5).content; same(String(decoding: bytes1, as: UTF8.self), "olleh", "exactly so many bytes")
            let bytes2 = try await connection.receive(atLeast: 1, atMost: 100).content; same(String(decoding: bytes2, as: UTF8.self), "end", "what there is")
            var error: (any Error)?
            do { _ = try await connection.receive(atMost: 10) } catch let e { error = e }
            check(error is NWError, "after the end there is an error")
            let isReady = await states.wait("ready"); check(isReady, "ready is told"); same(connection.state, .ready, "state")
            check(connection.remoteEndpoint == place, "where it goes"); check(connection.localEndpoint != nil, "where it comes from")
            let kind: NetworkConnection<TCP>.State = .waiting(.posix(.ECONNREFUSED))
            if case .waiting(let e) = kind, case .posix(let code) = e { same(code, .ECONNREFUSED, "the state has its error") }
        }
        // A cancelled receive loses nothing.
        try await with(NetworkListener(using: .parameters { TCP() }.localOnly(true)), { connection in
            _ = try await connection.receive(exactly: 1); try await connection.send(Data("late".utf8)); _ = try await connection.receive(exactly: 1)
        }) { place in
            let connection = NetworkConnection(to: place) { TCP() }
            let first = Task { try await connection.receive(atMost: 10).content }
            try await Task.sleep(for: .milliseconds(50)); first.cancel()
            let result = await first.result
            if case .failure(let error) = result { check(error is CancellationError, "a cancelled receive") } else { check(false, "a cancelled receive should throw") }
            try await connection.send(Data("a".utf8))
            let bytes3 = try await connection.receive(exactly: 4).content; same(String(decoding: bytes3, as: UTF8.self), "late", "the next one gets the bytes")
            async let a = connection.receive(exactly: 1), b = connection.receive(exactly: 1)
            try await connection.send(Data("b".utf8))
            _ = (try? await a, try? await b)
        }
        // Codable values
        try await with(NetworkListener(using: .parameters { Coder(Move.self, using: .json) { TCP() } }.localOnly(true)), { connection in
            for try await (move, _) in connection.messages { try await connection.send(Move(name: move.name.uppercased(), x: move.x * 2)) }
        }) { place in
            let connection = NetworkConnection(to: place) { Coder(Move.self, using: .json) { TCP() } }
            for i in 1...3 { try await connection.send(Move(name: "m\(i)", x: i)) }
            for i in 1...3 { let answer = try await connection.receive().content; same(answer, Move(name: "M\(i)", x: i * 2), "a value \(i)") }
        }
        // Types and lengths, also with small numbers for them
        try await with(NetworkListener(using: .parameters { TLV(type: UInt8.self, length: UInt16.self) { TCP() } }.localOnly(true)), { connection in
            while true { let (content, metadata) = try await connection.receive(); try await connection.send(content + content, type: metadata.type + 1) }
        }) { place in
            let connection = NetworkConnection(to: place) { TLV(type: UInt8.self, length: UInt16.self) { TCP() } }
            try await connection.send(Data([1, 2]), type: Shape.square.rawValue); try await connection.send(Data(), type: Shape.circle.rawValue)
            let (content, metadata) = try await connection.receive()
            same(content, Data([1, 2, 1, 2]), "content"); same(metadata.type, 8, "type")
            let empty = try await connection.receive(); check(empty.content.isEmpty && empty.metadata.type == 2, "an empty message")
        }
        // Datagrams
        try await with(NetworkListener(using: .parameters { UDP() }.localOnly(true)), { connection in
            for try await (data, _) in connection.messages { try await connection.send(Data(data.reversed())) }
        }) { place in
            let connection = NetworkConnection(to: place) { UDP() }
            try await connection.send(Data([1, 2, 3])); let back = try await connection.receive().content; same(back, Data([3, 2, 1]), "a datagram")
        }
        // Web sockets, with values on top as well
        try await with(NetworkListener(using: .parameters { WebSocket { TCP() }.autoReplyPing(true) }.localOnly(true)), { connection in
            for try await (data, metadata) in connection.messages { if metadata.opcode == .text { try await connection.send("got \(String(decoding: data, as: UTF8.self))") } else if metadata.opcode == .binary { try await connection.send(data) } }
        }) { place in
            let connection = NetworkConnection(to: place) { WebSocket { TCP() } }
            try await connection.send("hi")
            let (data, metadata) = try await connection.receive()
            same(String(decoding: data, as: UTF8.self), "got hi", "text"); same(metadata.opcode, .text, "its kind")
            try await connection.send(Data([9])); let binary = try await connection.receive(); check(binary.content == Data([9]) && binary.metadata.opcode == .binary, "bytes")
            let waits = Task { try await connection.receive() }
            try await connection.ping(); check(true, "a ping is answered")
            waits.cancel()
            try await connection.close(reason: "done")
        }
        // Nobody is there; and QUIC, which isn't here
        let states = States()
        let nobody = NetworkConnection(to: .hostPort(host: "127.0.0.1", port: 1), using: .parameters { TCP() }.constrainedPathsProhibited(true)).onStateUpdate { states.add("\($1)"); _ = $0 }.start()
        let isWaiting = await states.wait("waiting"); check(isWaiting, "waiting is told"); _ = nobody
        let quic = NetworkConnection(to: .hostPort(host: "127.0.0.1", port: 1)) { QUIC(alpn: ["a"]).idleTimeout(3) }
        if case .failed = quic.state { check(true, "QUIC") } else { check(false, "QUIC should fail") }
        do { _ = try await quic.openStream(); check(false, "QUIC streams") } catch { check(error is NWError, "QUIC streams throw") }
        // A service is advertised, found and used.
        let name = "tapsim \(getpid())"
        try await with(NetworkListener(for: .bonjour(name: name, type: "_tapsimtest._tcp"), using: { TCP() }), { try await $0.send(Data("found".utf8)); _ = try await $0.receive(exactly: 1) }) { _ in
            let search = Task { try await NetworkBrowser(for: .bonjour("_tapsimtest._tcp")).run { all in all.first { $0.name == name }.map { .finish($0) } ?? .continue } }
            let limit = Task { try await Task.sleep(for: .seconds(8)); search.cancel() }
            let found = try? await search.value; limit.cancel()
            guard let found else { return print("  no Bonjour here, not checked") }
            let connection = NetworkConnection(to: found) { TCP() }
            let bytes4 = try await connection.receive(exactly: 5).content; same(String(decoding: bytes4, as: UTF8.self), "found", "a service that was found")
        }
        // The same port again and again, right after the last listener ended
        var kept: NWEndpoint.Port = .any
        for round in 0..<10 {
            let listener = try NetworkListener(using: .parameters { TCP() }.localEndpointReuseAllowed(true).localPort(kept))
            try await with(listener, { try await $0.send(UInt8(7)) }) { place in
                let seven = try await NetworkConnection(to: place, using: { TCP() }).receive(as: UInt8.self).content
                let now = await port(listener); if round > 0, now != kept || seven != 7 { check(false, "port \(kept) again: \(now)") }; kept = now
            }
        }
        try await secure()
        finish("StructuredNetworkTests")
    }
    /// TLS, with a certificate made here
    static func secure() async throws {
        guard FileManager.default.isExecutableFile(atPath: "/usr/bin/openssl") else { return print("  no openssl command: leaving out TLS") }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("tls-\(getpid())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
        for line in ["req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout k.key -out k.pem -days 30 -subj /CN=localhost -addext subjectAltName=DNS:localhost", "pkcs12 -export -in k.pem -inkey k.key -out k.p12 -passout pass:x"] {
            let process = Process(); process.executableURL = URL(fileURLWithPath: "/usr/bin/openssl"); process.currentDirectoryURL = folder; process.arguments = line.split(separator: " ").map(String.init)
            process.standardError = FileHandle.nullDevice; try process.run(); process.waitUntilExit(); same(process.terminationStatus, 0, "openssl")
        }
        var items: CFArray?; _ = SecPKCS12Import(try Data(contentsOf: folder.appendingPathComponent("k.p12")) as NSData, ["passphrase": "x"] as NSDictionary, &items)
        let own = ((items as? [[String: Any]])?.first?["identity"] as? SecIdentity)!, asked = States()
        nonisolated(unsafe) let identity = sec_identity_create(own)!
        let listener = try NetworkListener(using: .parameters { TLS().localIdentity(identity).applicationProtocols(["echo"]).peerAuthentication(.none) }.localOnly(true))
        try await with(listener, { connection in
            let size = try await connection.receive(as: UInt32.self).content
            try await connection.send(try await connection.receive(exactly: Int(size)).content)
        }) { place in
            let big = Data((0..<200_000).map { UInt8(truncatingIfNeeded: $0 &* 7) })
            let connection = NetworkConnection(to: place) { TLS().applicationProtocols(["h2", "echo"]).certificateValidator { _, _ in asked.add("yes"); return true } }
            try await connection.send(UInt32(big.count)); try await connection.send(big)
            let back = try await connection.receive(exactly: big.count)
            same(back.content, big, "all bytes through TLS"); same(asked.all, ["yes"], "the app looked at the certificate once")
            same(sec_protocol_metadata_get_negotiated_protocol(back.metadata.securityProtocolMetadata).map { String(cString: $0) }, "echo", "the protocol of both")
            // Nobody vouches for that certificate, so without the app's word there is no connection.
            let careful = NetworkConnection(to: place) { TLS().applicationProtocols(["echo"]) }
            var failure: (any Error)?
            do { try await careful.send(UInt32(1)); _ = try await careful.receive(exactly: 1) } catch { failure = error }
            check(failure != nil, "an unknown certificate is refused: \(String(describing: failure))")
        }
    }
}
