import Foundation
import FoundationAdditions
import Network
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

@main struct Tests {
    static func main() async throws {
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
        finish("StructuredNetworkTests")
    }
}
