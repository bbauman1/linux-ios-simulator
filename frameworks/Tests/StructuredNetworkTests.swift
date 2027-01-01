import Foundation
import Network

// NetworkConnection and NetworkListener, the async forms of iOS 26, with both ends on this machine
struct Note: Codable, Sendable, Equatable { var id: Int, text: String }

/// Starts a listener whose connections `serve` answers, and hands its address to `use`.
@MainActor func between<P: NetworkProtocolOptions>(_ listener: NetworkListener<P>, serve: @escaping @Sendable (NetworkConnection<P>) async throws -> Void, use: (NWEndpoint) async throws -> Void) async throws {
    let (ready, more) = AsyncStream<Void>.makeStream()
    listener.onStateUpdate { _, state in if case .ready = state { more.yield() } }
    let running = Task { try await listener.run(serve) }
    for await _ in ready { break }
    try await use(.hostPort(host: "127.0.0.1", port: listener.port!))
    running.cancel()
    do { try await running.value; check(false, "a canceled listener throws") } catch { check(error is CancellationError, "a canceled listener: \(error)") }
}

@main struct Main {
    static func main() async throws {
        try await between(NetworkListener { TCP() }, serve: { connection in
            let count = try await connection.receive(as: UInt16.self).content
            let data = try await connection.receive(exactly: Int(count)).content
            try await connection.send(Data(data.reversed()), endOfStream: true)
        }) { place in
            let connection = NetworkConnection(to: place) { TCP().noDelay(true) }
            try await connection.send(UInt16(5)); try await connection.send(Data("hello".utf8))
            same(String(decoding: try await connection.receive(exactly: 5).content, as: UTF8.self), "olleh", "bytes there and back")
            if case .ready = connection.state {} else { check(false, "state \(connection.state)") }
        }
        try await between(NetworkListener { TLV { TCP() } }, serve: { connection in
            for try await (content, metadata) in connection.messages { try await connection.send(content + Data([UInt8(metadata.type)]), type: metadata.type + 1) }
        }) { place in
            let connection = NetworkConnection(to: place) { TLV { TCP() } }
            try await connection.send(Data([1, 2]), type: 7); try await connection.send(Data(), type: 9)
            let first = try await connection.receive(), second = try await connection.receive()
            check(first.content == Data([1, 2, 7]) && first.metadata.type == 8 && second.content == Data([9]) && second.metadata.type == 10, "messages with a type: \(first) \(second)")
        }
        try await between(NetworkListener { Coder(Note.self, using: .json) { TCP() } }, serve: { connection in
            let note = try await connection.receive().content
            try await connection.send(Note(id: note.id + 1, text: note.text.uppercased()))
        }) { place in
            let connection = NetworkConnection(to: place) { Coder(Note.self, using: .json) { TCP() } }
            try await connection.send(Note(id: 1, text: "hi"))
            same(try await connection.receive().content, Note(id: 2, text: "HI"), "values")
        }
        finish("NetworkConnection, NetworkListener")
    }
}
