import class FoundationNetworking.URLSession
import class FoundationNetworking.URLSessionWebSocketTask
import Foundation
import FoundationAdditions
import Network

final class Log: @unchecked Sendable {
    private let lock = NSLock(); private var items: [String] = []
    func add(_ item: String) { lock.withLock { items.append(item) } }
    var all: [String] { lock.withLock { items } }
    func wait(for item: String) async -> Bool {
        for _ in 0..<500 { if all.contains(item) { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }
        print("  waited for \(item), got \(all)")
        return false
    }
}
final class Kept: @unchecked Sendable {
    private let lock = NSLock(); private var list: [NWConnection] = []
    func add(_ it: NWConnection) { lock.withLock { list.append(it) } }
    var last: NWConnection? { lock.withLock { list.last } }
}
func sure(_ value: Bool, _ what: String, _ line: Int = #line) { check(value, what) }
let queue = DispatchQueue(label: "app")
typealias WS = NWProtocolWebSocket
func context(_ opcode: WS.Opcode, _ code: WS.CloseCode? = nil) -> NWConnection.ContentContext {
    let metadata = WS.Metadata(opcode: opcode)
    if let code { metadata.closeCode = code }
    return .init(identifier: "ws", metadata: [metadata])
}
func text(_ data: Data?) -> String { data.map { $0.count > 100 ? "\($0.count) bytes" : String(decoding: $0, as: UTF8.self) } ?? "nil" }

/// Echoes text and binary messages, and logs everything.
func serve(_ connection: NWConnection, _ log: Log) {
    connection.receiveMessage { data, context, isComplete, error in
        guard let metadata = context?.protocolMetadata(definition: WS.definition) as? WS.Metadata else { return log.add("server end \(error.map { "\($0)" } ?? "")") }
        log.add("server \(metadata.opcode) \(text(data))\(metadata.opcode == .close ? " \(metadata.closeCode)" : "") \(isComplete)")
        if metadata.opcode == .text || metadata.opcode == .binary { connection.send(content: data, contentContext: self_context(metadata.opcode), completion: .idempotent) }
        serve(connection, log)
    }
}
func self_context(_ opcode: WS.Opcode) -> NWConnection.ContentContext { context(opcode) }
func listen(_ connection: NWConnection, _ log: Log) {
    connection.receiveMessage { data, context, isComplete, error in
        guard let metadata = context?.protocolMetadata(definition: WS.definition) as? WS.Metadata else { return log.add("end") }
        log.add("\(metadata.opcode) \(text(data)) \(isComplete)")
        listen(connection, log)
    }
}
func parameters(_ change: (WS.Options) -> Void = { _ in }) -> NWParameters {
    let parameters = NWParameters.tcp, options = WS.Options()
    change(options)
    parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
    return parameters
}
func start(_ listener: NWListener, _ log: Log, _ kept: Kept, _ serve: @escaping @Sendable (NWConnection, Log) -> Void) async -> NWEndpoint.Port {
    listener.stateUpdateHandler = { log.add("listener \($0)") }
    listener.newConnectionHandler = { new in
        kept.add(new)
        new.stateUpdateHandler = { log.add("server \($0)") }
        new.start(queue: queue); serve(new, log)
    }
    listener.start(queue: queue)
    sure(await log.wait(for: "listener ready"), "listens")
    return listener.port ?? 0
}

// A length and a type before each message
final class Letters: NWProtocolFramerImplementation {
    static let label = "Letters", definition = NWProtocolFramer.Definition(implementation: Letters.self)
    required init(framer: NWProtocolFramer.Instance) {}
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult { .ready }
    func wakeup(framer: NWProtocolFramer.Instance) {}
    func stop(framer: NWProtocolFramer.Instance) -> Bool { true }
    func cleanup(framer: NWProtocolFramer.Instance) {}
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {
        framer.writeOutput(data: Data([message["kind"] as? UInt8 ?? 0, UInt8(messageLength >> 16), UInt8(messageLength >> 8 & 255), UInt8(messageLength & 255)]))
        do { try framer.writeOutputNoCopy(length: messageLength) } catch { framer.markFailed(error: nil) }
    }
    func handleInput(framer: NWProtocolFramer.Instance) -> Int {
        while true {
            var kind: UInt8 = 0, length = 0
            let parsed = framer.parseInput(minimumIncompleteLength: 4, maximumLength: 4) { buffer, _ in
                guard let buffer, buffer.count == 4 else { return 0 }
                kind = buffer[0]; length = Int(buffer[1]) << 16 | Int(buffer[2]) << 8 | Int(buffer[3])
                return 4
            }
            guard parsed else { return 4 }
            let message = NWProtocolFramer.Message(definition: Letters.definition)
            message["kind"] = kind
            if !framer.deliverInputNoCopy(length: length, message: message, isComplete: true) { return 0 }
        }
    }
}
/// Says a word first, and is ready once the other side has said it too.
final class Password: NWProtocolFramerImplementation {
    static let label = "Password", definition = NWProtocolFramer.Definition(implementation: Password.self)
    required init(framer: NWProtocolFramer.Instance) {}
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult { framer.scheduleWakeup(wakeupTime: .milliseconds(30)); return .willMarkReady }
    /// Ready once its own word is out and the other's is in, whichever comes first. Otherwise a message could go out before the word.
    private var said = false, heard = false
    private func next(_ framer: NWProtocolFramer.Instance) { if said, heard { framer.passThroughInput(); framer.passThroughOutput(); framer.markReady() } }
    func wakeup(framer: NWProtocolFramer.Instance) { framer.writeOutput(data: Data("sesame".utf8)); said = true; next(framer) }
    func stop(framer: NWProtocolFramer.Instance) -> Bool { true }
    func cleanup(framer: NWProtocolFramer.Instance) {}
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {}
    func handleInput(framer: NWProtocolFramer.Instance) -> Int {
        var isRight = false
        guard framer.parseInput(minimumIncompleteLength: 6, maximumLength: 6, parse: { buffer, _ in isRight = buffer.map { Data($0) } == Data("sesame".utf8); return 6 }) else { return 6 }
        guard isRight else { framer.markFailed(error: .posix(.EACCES)); return 0 }
        heard = true; next(framer)
        return 0
    }
}
func framed(_ definitions: NWProtocolFramer.Definition...) -> NWParameters {
    let parameters = NWParameters.tcp
    parameters.defaultProtocolStack.applicationProtocols = definitions.map { NWProtocolFramer.Options(definition: $0) }
    return parameters
}
func letters(_ connection: NWConnection, _ log: Log) {
    connection.receiveMessage { data, context, isComplete, error in
        guard let message = context?.protocolMetadata(definition: Letters.definition) as? NWProtocolFramer.Message else { return log.add("end") }
        log.add("\(message["kind"] as? UInt8 ?? 0) \(text(data)) \(isComplete)")
        letters(connection, log)
    }
}
func letter(_ kind: UInt8) -> NWConnection.ContentContext {
    let message = NWProtocolFramer.Message(definition: Letters.definition)
    message["kind"] = kind
    return .init(identifier: "letter", metadata: [message])
}

@main struct Main {
    static func main() async throws {
        try await webSockets(); try await framers(); try await services(); try await groups()
        finish("Network's layers, Bonjour and groups")
    }
    static func webSockets() async throws {
        let log = Log(), kept = Kept()
        let listener = try NWListener(using: parameters {
            $0.setClientRequestHandler(queue) { offered, headers in
                log.add("offered \(offered) \(headers.first { $0.name == "X-Name" }?.value ?? "-")")
                return offered.contains("bad") ? .init(status: .reject, subprotocol: nil) : .init(status: .accept, subprotocol: offered.last, additionalHeaders: [("X-Server", "yes")])
            }
        })
        let port = await start(listener, log, kept, serve)
        let client = NWConnection(to: .url(URL(string: "ws://127.0.0.1:\(port)/chat?room=1")!), using: parameters { $0.setSubprotocols(["one", "two"]); $0.setAdditionalHeaders([("X-Name", "Ada")]); $0.autoReplyPing = true })
        client.stateUpdateHandler = { log.add("client \($0)") }
        client.send(content: Data("early".utf8), contentContext: context(.text), completion: .contentProcessed { log.add("sent \($0 == nil)") })
        client.start(queue: queue); listen(client, log)
        sure(await log.wait(for: "text early true"), "a message sent before the connection was ready")
        check(log.all.contains("offered [\"one\", \"two\"] Ada") && log.all.contains("sent true"), "the server sees what the client offers")
        let own = client.metadata(definition: WS.definition) as? WS.Metadata
        same(own?.selectedSubprotocol, "two", "subprotocol"); check(own?.additionalServerHeaders?.contains { $0 == ("X-Server", "yes") } == true, "the server's headers")
        client.send(content: Data(count: 100_000), contentContext: context(.binary), completion: .idempotent)
        sure(await log.wait(for: "binary 100000 bytes true"), "a large message")
        client.send(content: Data("Hel".utf8), contentContext: context(.text), isComplete: false, completion: .idempotent)
        client.send(content: Data("lo".utf8), contentContext: context(.text), isComplete: true, completion: .idempotent)
        sure(await log.wait(for: "text Hello true"), "a message sent in two parts")
        let ping = WS.Metadata(opcode: .ping)
        ping.setPongHandler(queue) { log.add("pong \($0 == nil)") }
        kept.last?.send(content: Data("p".utf8), contentContext: .init(identifier: "ping", metadata: [ping]), completion: .idempotent)
        sure(await log.wait(for: "pong true"), "a ping is answered"); check(!log.all.contains { $0.hasPrefix("ping") }, "and not handed to the client")
        client.send(content: Data("bye".utf8), contentContext: context(.close, .protocolCode(.goingAway)), completion: .idempotent)
        sure(await log.wait(for: "server close bye protocolCode(Network.NWProtocolWebSocket.CloseCode.Defined.goingAway) true"), "close code and reason")
        client.cancel()

        let refused = NWConnection(host: "127.0.0.1", port: port, using: parameters { $0.setSubprotocols(["bad"]) })
        refused.stateUpdateHandler = { if case .failed = $0 { log.add("refused") } }
        refused.start(queue: queue)
        sure(await log.wait(for: "refused"), "a client that the server doesn't want")

        // The other web socket client that we have, URLSession's
        let task = URLSession.shared.webSocketTask(with: URL(string: "ws://127.0.0.1:\(port)/")!)
        task.resume()
        try await task.send(.string("from URLSession"))
        if case .string(let answer) = try await task.receive() { same(answer, "from URLSession", "URLSession talks to the listener") } else { check(false, "URLSession's answer") }
        task.cancel(with: .normalClosure, reason: nil)

        let small = Log(), tight = try NWListener(using: parameters { $0.maximumMessageSize = 10 })
        let other = NWConnection(host: "127.0.0.1", port: await start(tight, small, kept, serve), using: parameters())
        other.start(queue: queue); listen(other, small)
        other.send(content: Data(count: 11), contentContext: context(.binary), completion: .idempotent)
        sure(await small.wait(for: "close nil true"), "too large"); other.cancel(); tight.cancel(); listener.cancel()
        same(try? WS.CloseCode(rawValue: 4001), .privateCode(4001), "private code"); check((try? WS.CloseCode(rawValue: 20)) == nil, "no code")
    }
    static func framers() async throws {
        let log = Log(), mine = Log(), kept = Kept(), listener = try NWListener(using: framed(Letters.definition))
        let port = await start(listener, log, kept, letters)
        let client = NWConnection(host: "127.0.0.1", port: port, using: framed(Letters.definition))
        client.start(queue: queue)
        client.send(content: Data("first".utf8), contentContext: letter(1), completion: .idempotent); client.send(content: nil, contentContext: letter(2), completion: .idempotent)
        client.send(content: Data(count: 1_000_000), contentContext: letter(3), completion: .idempotent); client.send(content: Data("last".utf8), contentContext: letter(4), completion: .idempotent)
        sure(await log.wait(for: "4 last true"), "framed messages")
        same(log.all.filter { $0.hasSuffix(" true") }, ["1 first true", "2 nil true", "3 1000000 bytes true", "4 last true"], "whole and in order")
        kept.last?.receive(minimumIncompleteLength: 1, maximumLength: 2) { data, _, isComplete, _ in log.add("part \(text(data)) \(isComplete)") }
        client.requestEstablishmentReport(queue: queue) { mine.add("report \($0?.handshakes.count ?? 0) \($0?.resolutions.first?.endpointCount ?? 0) \(($0?.duration ?? 0) > 0)") }
        sure(await mine.wait(for: "report 1 1 true"), "establishment report")
        let pending = client.startDataTransferReport()
        client.send(content: Data(count: 96), contentContext: letter(5), completion: .contentProcessed { _ in pending.collect(queue: queue) { mine.add("transfer \($0.aggregatePathReport.sentApplicationByteCount)") } })
        sure(await mine.wait(for: "transfer 100"), "transfer report")
        client.cancel(); listener.cancel()

        let both = Log(), second = try NWListener(using: framed(Letters.definition, Password.definition))
        let door = await start(second, both, kept, letters)
        let guest = NWConnection(host: "127.0.0.1", port: door, using: framed(Letters.definition, Password.definition))
        guest.stateUpdateHandler = { both.add("guest \($0)") }
        guest.start(queue: queue); guest.send(content: Data("hi".utf8), contentContext: letter(7), completion: .idempotent)
        sure(await both.wait(for: "7 hi true"), "one framer on top of another that first agrees with the other side"); guest.cancel()
        let stranger = NWConnection(host: "127.0.0.1", port: door, using: .tcp)
        stranger.start(queue: queue); stranger.send(content: Data("let me in".utf8), completion: .idempotent)
        sure(await both.wait(for: "server failed(\(NWError.posix(.EACCES)))"), "a wrong word"); stranger.cancel(); second.cancel()
    }
    static func services() async throws {
        var record = NWTXTRecord(["name": "Ada", "empty": ""])
        record["Level"] = "3"
        check(record.setEntry(.none, for: "flag") && !record.setEntry(.empty, for: "a=b"), "entries")
        let back = NWTXTRecord(record.data)
        same(back, record, "text record there and back"); same(back["LEVEL"], "3", "keys in any case"); same(back.getEntry(for: "flag"), NWTXTRecord.Entry.none, "a key alone"); same(back.dictionary, ["name": "Ada", "empty": "", "Level": "3"], "dictionary")
        same(NWTXTRecord(["a": "b"]).data, Data([3]) + Data("a=b".utf8), "bytes")

        let log = Log(), kept = Kept(), browser = NWBrowser(for: .bonjourWithTXTRecord(type: "_game._tcp", domain: nil), using: .tcp)
        browser.stateUpdateHandler = { log.add("browser \($0)") }
        browser.browseResultsChangedHandler = { results, changes in
            for change in changes {
                switch change {
                case .added(let result): if case .service(let name, let type, let domain, _) = result.endpoint, case .bonjour(let text) = result.metadata { log.add("added \(name) \(type) \(domain) \(text["level"] ?? "-") of \(results.count)") }
                case .removed(let result): if case .service(let name, _, _, _) = result.endpoint { log.add("removed \(name)") }
                case .changed(_, let new, let flags): if case .bonjour(let text) = new.metadata { log.add("changed \(text["level"] ?? "-") \(flags == .metadataChanged)") }
                case .identical: break
                }
            }
        }
        browser.start(queue: queue)
        sure(await log.wait(for: "browser ready"), "browses")
        let listener = try NWListener(service: .init(name: "Table", type: "_game._tcp", txtRecord: NWTXTRecord(["level": "1"])), using: .tcp)
        listener.serviceRegistrationUpdateHandler = { if case .add(let endpoint) = $0 { log.add("registered \(endpoint)") } }
        _ = await start(listener, log, kept) { connection, log in connection.receive(minimumIncompleteLength: 1, maximumLength: 100) { data, _, _, _ in log.add("got \(text(data))") } }
        sure(await log.wait(for: "added Table _game._tcp local. 1 of 1"), "a listener's service is found"); check(log.all.contains("registered Table._game._tcplocal."), "registration")
        let guest = NWConnection(to: browser.browseResults.first!.endpoint, using: .tcp)
        guest.start(queue: queue); guest.send(content: Data("hello".utf8), completion: .idempotent)
        sure(await log.wait(for: "got hello"), "connects to a service")
        listener.service = .init(name: "Table", type: "_game._tcp", txtRecord: NWTXTRecord(["level": "2"]))
        sure(await log.wait(for: "changed 2 true"), "a changed text record")
        listener.cancel()
        sure(await log.wait(for: "removed Table"), "gone"); browser.cancel()
        sure(await log.wait(for: "browser cancelled"), "cancelled")
        let nobody = NWConnection(to: .service(name: "Nobody", type: "_game._tcp", domain: "local.", interface: nil), using: .tcp)
        nobody.stateUpdateHandler = { if case .waiting(.dns) = $0 { log.add("nobody") } }
        nobody.start(queue: queue)
        sure(await log.wait(for: "nobody"), "waits for a service that isn't there"); nobody.cancel()
    }
    static func groups() async throws {
        check((try? NWMulticastGroup(for: [.hostPort(host: "10.0.0.1", port: 5000)])) == nil, "not a multicast address")
        let log = Log(), place = NWEndpoint.hostPort(host: "239.1.2.3", port: 45678)
        func join(_ name: String) throws -> NWConnectionGroup {
            let group = NWConnectionGroup(with: try NWMulticastGroup(for: [place]), using: .udp)
            group.setReceiveHandler(maximumMessageSize: 1000, rejectOversizedMessages: true) { message, data, isComplete in
                log.add("\(name) got \(text(data)) \(isComplete)")
                if name == "b", text(data) == "hello" { message.reply(content: Data("hi there".utf8)) }
            }
            group.stateUpdateHandler = { log.add("\(name) \($0)") }
            group.start(queue: queue)
            return group
        }
        let a = try join("a"), b = try join("b")
        let areReady = await log.wait(for: "a ready"), isReady = await log.wait(for: "b ready")
        check(areReady && isReady, "both joined")
        a.send(content: Data("hello".utf8)) { log.add("sent \($0 == nil)") }
        sure(await log.wait(for: "b got hello true"), "the group hears it"); sure(await log.wait(for: "sent true"), "sent")
        a.cancel(); b.cancel()
    }
}
