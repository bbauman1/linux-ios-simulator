import CryptoKit
import Foundation
import FoundationAdditions
import FoundationNetworking
import Network

/// The server's side of one web socket, as bytes in and bytes out. A text that names a command makes it misbehave.
final class ServerSocket: @unchecked Sendable {
    private var input = Data(), isOpen = false, request = ""
    let send: (Data) -> Void, cut: () -> Void, log: Log
    init(_ log: Log, send: @escaping (Data) -> Void, cut: @escaping () -> Void) { self.log = log; self.send = send; self.cut = cut }
    func frame(_ first: UInt8, _ body: Data) {
        var out = Data([first])
        switch body.count {
        case ..<126: out.append(UInt8(body.count))
        case ..<65536: out += [126, UInt8(body.count >> 8), UInt8(body.count & 255)]
        default: out.append(127); out += (0..<8).map { UInt8(truncatingIfNeeded: body.count >> (56 - 8 * $0)) }
        }
        send(out + body)
    }
    func take(_ data: Data) {
        input = Data(input + data)
        if !isOpen {
            guard let end = input.range(of: Data("\r\n\r\n".utf8)) else { return }
            request = String(decoding: input[..<end.lowerBound], as: UTF8.self); input = Data(input[end.upperBound...])
            if request.hasPrefix("GET /refuse") { return send(Data("HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n".utf8)) }
            if request.hasPrefix("GET /silent") { return }
            let key = request.components(separatedBy: "\r\n").first { $0.hasPrefix("Sec-WebSocket-Key: ") }!.dropFirst(19) + (request.hasPrefix("GET /wrong") ? "x" : "")
            let accept = Data(Insecure.SHA1.hash(data: Data((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString()
            let picked = request.contains("Sec-WebSocket-Protocol: chat, talk") ? "Sec-WebSocket-Protocol: talk\r\n" : ""
            // The first message comes in the same packet as the answer.
            send(Data("HTTP/1.1 101 Switching Protocols\r\nupgrade: WebSocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: \(accept)\r\n\(picked)\r\n".utf8) + [0x81, 2] + Data("hi".utf8))
            isOpen = true
        }
        while input.count >= 6 {
            var length = Int(input[1] & 127), head = 2
            if length >= 126 { let n = length == 126 ? 2 : 8; guard input.count >= 2 + n else { return }; length = input[2..<(2 + n)].reduce(0) { $0 << 8 | Int($1) }; head += n }
            guard input.count >= head + 4 + length else { return }
            let first = input[0], mask = [UInt8](input[head..<(head + 4)])
            check(input[1] & 0x80 != 0, "client masks")
            let body = Data(input[(head + 4)..<(head + 4 + length)].enumerated().map { $1 ^ mask[$0 & 3] })
            input = Data(input[(head + 4 + length)...])
            switch (first, String(decoding: body.prefix(100), as: UTF8.self)) {
            case (0x89, _): frame(0x8a, body)
            case (0x8a, let text): log.add("pong \(text)")
            case (0x88, _): log.add("close \(body.count < 2 ? 0 : Int(body[0]) << 8 | Int(body[1])) \(String(decoding: body.dropFirst(2), as: UTF8.self))"); frame(0x88, body); cut()
            case (0x81, "request"): frame(0x81, Data(request.utf8))
            case (0x81, "close"): frame(0x88, Data([3, 233]) + Data("bye".utf8))
            case (0x81, "cut"): cut()
            case (0x81, "fragments"): frame(0x01, Data("frag".utf8)); frame(0x89, Data("mid".utf8)); frame(0x00, Data("men".utf8)); frame(0x80, Data("t".utf8))
            case (0x81, "large"): frame(0x82, Data(count: 1_048_577))
            case (0x81, "bad text"): frame(0x81, Data([0xff, 0xfe]))
            case (0x81, "bad frame"): frame(0xc1, Data())
            default: frame(first, body)
            }
        }
    }
}

final class Log: NSObject, URLSessionWebSocketDelegate, @unchecked Sendable {
    private let lock = NSLock(); private var items: [String] = []
    func add(_ item: String) { lock.withLock { items.append(item) } }
    var all: [String] { lock.withLock { items } }
    func wait(for item: String) async -> Bool {
        for _ in 0..<500 { if all.contains(where: { $0.hasPrefix(item) }) { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }
        return false
    }
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol name: String?) { add("open \(name ?? "-")") }
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith code: URLSessionWebSocketTask.CloseCode, reason: Data?) { add("closed \(code.rawValue) \(String(decoding: reason ?? Data(), as: UTF8.self))") }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) { add("done \((error as NSError?)?.code ?? 0)") }
}

/// check, for a value that had to be awaited
func sure(_ value: Bool, _ what: String, line: Int = #line) { check(value, what, line: line) }

final class Kept: @unchecked Sendable {
    private let lock = NSLock(); private var items: [Any] = []
    func add(_ item: Any) { lock.withLock { items.append(item) } }
}

@main struct Main {
    static let queue = DispatchQueue(label: "server"), kept = Kept()

    static func text(_ task: URLSessionWebSocketTask) async -> String {
        do {
            switch try await task.receive() {
            case .string(let text): return text
            case .data(let data): return "data \(data.count)"
            @unknown default: return "?"
            }
        } catch { return "error \((error as NSError).domain == NSPOSIXErrorDomain ? "posix" : "url") \((error as NSError).code)" }
    }
    static func ready(_ listener: NWListener) async -> Int {
        listener.start(queue: queue); kept.add(listener)
        for _ in 0..<500 { if listener.state == .ready { break }; try? await Task.sleep(nanoseconds: 10_000_000) }
        return Int(listener.port?.rawValue ?? 0)
    }
    static func pump(_ connection: NWConnection, _ take: @escaping @Sendable (Data) -> Void, over: @escaping @Sendable () -> Void = {}) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { data, _, isLast, error in
            if let data { take(data) }
            if isLast || error != nil { over() } else { pump(connection, take, over: over) }
        }
    }

    static func main() async throws {
        let server = Log(), log = Log(), session = URLSession(configuration: .ephemeral, delegate: log, delegateQueue: nil)
        let listener = try NWListener(using: .tcp)
        listener.newConnectionHandler = { connection in
            let socket = ServerSocket(server, send: { connection.send(content: $0, completion: .idempotent) }, cut: { connection.cancel() })
            kept.add(connection); connection.start(queue: queue)
            pump(connection) { socket.take($0) }
        }
        let port = await ready(listener), base = "ws://localhost:\(port)"

        // Sent before the task starts, which waits
        let task = session.webSocketTask(with: URL(string: base + "/a%20b?c=d")!, protocols: ["chat", "talk"])
        let sent = Log()
        task.send(.string("héllo")) { sent.add("sent \($0 == nil)") }
        same(task.state, .suspended, "state before"); task.resume()
        same(await text(task), "hi", "first message, with the handshake"); same(await text(task), "héllo", "text")
        sure(await sent.wait(for: "sent true"), "send's handler"); sure(await log.wait(for: "open talk"), "didOpen: \(log.all)")
        same(task.state, .running, "state"); same((task.response as? HTTPURLResponse)?.statusCode, 101, "response")
        for size in [0, 125, 126, 65535, 65536, 1_000_000] {
            let data = Data((0..<size).map { UInt8(truncatingIfNeeded: $0) })
            try await task.send(.data(data))
            if case .data(let back) = try await task.receive() { check(back == data, "\(size) bytes") } else { check(false, "\(size) bytes come as data") }
        }
        try await task.sendPing()
        try await task.send(.string("fragments")); same(await text(task), "fragment", "fragments"); sure(await server.wait(for: "pong mid"), "answers pings")
        try await task.send(.string("request"))
        let request = await text(task)
        check(request.hasPrefix("GET /a%20b?c=d HTTP/1.1\r\n") && request.contains("Host: localhost:\(port)\r\n"), "request: \(request)")
        task.cancel(with: .goingAway, reason: Data("later".utf8))
        sure(await server.wait(for: "close 1001 later"), "server sees the close: \(server.all)")
        sure(await log.wait(for: "done 0"), "completes"); same(log.all, ["open talk", "closed 1001 later", "done 0"], "delegate")
        same(task.closeCode, .goingAway, "closeCode"); same(task.state, .completed, "state after"); same(await text(task), "error posix 57", "receive after the close")
        do { try await task.send(.string("x")); check(false, "send after the close") } catch { same((error as NSError).code, 57, "send after the close") }

        /// A new task that has read the greeting
        func open(_ path: String = "/", _ change: (inout URLRequest) -> Void = { _ in }) async -> (URLSessionWebSocketTask, Log) {
            let log = Log(), session = URLSession(configuration: .ephemeral, delegate: log, delegateQueue: nil)
            var request = URLRequest(url: URL(string: base + path)!)
            change(&request)
            let task = session.webSocketTask(with: request)
            task.resume()
            return (task, log)
        }
        var (other, events) = await open { $0.setValue("Bearer x", forHTTPHeaderField: "Authorization") }
        same(await text(other), "hi", "second task"); try await other.send(.string("request")); sure(await text(other).contains("Authorization: Bearer x\r\n"), "the app's headers")
        let waited = Log()
        other.receive { if case .failure(let error) = $0 { waited.add("failed \((error as NSError).code)") } }
        try await other.send(.string("close"))
        sure(await waited.wait(for: "failed 57"), "waiting when the server closes")
        sure(await events.wait(for: "done 0"), "server's close"); same(events.all, ["open -", "closed 1001 bye", "done 0"], "delegate, server's close"); same(other.closeReason, Data("bye".utf8), "closeReason")

        (other, events) = await open(); _ = await text(other); try await other.send(.string("large"))
        same(await text(other), "error posix 40", "too large"); sure(await server.wait(for: "close 1009"), "close code for too large"); same(other.closeCode, .messageTooBig, "closeCode")
        (other, events) = await open(); other.maximumMessageSize = 2_000_000; _ = await text(other); try await other.send(.string("large")); same(await text(other), "data 1048577", "larger limit"); other.cancel()
        sure(await events.wait(for: "done -999"), "cancel: \(events.all)"); same(await text(other), "error url -999", "receive after cancel")
        (other, events) = await open(); _ = await text(other); try await other.send(.string("cut")); same(await text(other), "error posix 57", "cut off"); sure(await events.wait(for: "done -1005"), "cut off: \(events.all)")
        for (command, code) in [("bad text", 1007), ("bad frame", 1002)] {
            (other, events) = await open(); _ = await text(other); try await other.send(.string(command))
            same(await text(other), "error posix 57", command); sure(await server.wait(for: "close \(code)"), "\(command): \(server.all)")
        }
        for (path, status) in [("/refuse", 403), ("/wrong", 101)] {
            (other, events) = await open(path); same(await text(other), "error url -1011", path); sure(await events.wait(for: "done -1011"), "\(path): \(events.all)")
            same((other.response as? HTTPURLResponse)?.statusCode, status, "\(path) response"); same((other.error as? URLError)?.code, .badServerResponse, "\(path) error")
        }
        (other, events) = await open("/silent") { $0.timeoutInterval = 0.3 }; same(await text(other), "error url -1001", "timeout")
        let nobody = session.webSocketTask(with: URL(string: "ws://127.0.0.1:1/")!); nobody.resume(); same(await text(nobody), "error url -1004", "nobody listens")
        // The shared session has no delegate.
        let shared = URLSession.shared.webSocketTask(with: URL(string: base)!); shared.resume(); same(await text(shared), "hi", "shared session")
        let done = Log(); shared.send(.string("later")) { _ in }; shared.receive { if case .success(.string(let text)) = $0 { done.add(text) } }; sure(await done.wait(for: "later"), "handlers"); shared.cancel()

        try await secure(session)
        finish("Web sockets")
    }

    /// Through `openssl s_server`, with a certificate made here, directly and through a proxy.
    static func secure(_ session: URLSession) async throws {
        guard FileManager.default.isExecutableFile(atPath: "/usr/bin/openssl") else { return print("  no openssl command: leaving out wss") }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("wss-\(getpid())")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        func openssl(_ line: String) -> Process {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/openssl"); process.currentDirectoryURL = folder; process.arguments = line.split(separator: " ").map(String.init)
            process.standardError = FileHandle.nullDevice
            return process
        }
        let make = openssl("req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -nodes -keyout key.pem -out cert.pem -days 30 -subj /CN=localhost -addext subjectAltName=DNS:localhost,DNS:ws.test")
        try make.run(); make.waitUntilExit()
        let spare = try NWListener(using: .tcp), port = await ready(spare)
        spare.cancel(); while spare.state != .cancelled { try await Task.sleep(nanoseconds: 1_000_000) }
        let server = openssl("s_server -accept \(port) -cert cert.pem -key key.pem -quiet"), toClient = Pipe(), fromClient = Pipe(), log = Log()
        server.standardInput = toClient; server.standardOutput = fromClient
        try server.run()
        defer { server.terminate() }
        let current = Current()
        Thread.detachNewThread {
            while case let data = fromClient.fileHandleForReading.availableData, !data.isEmpty {
                // Each connection starts with its request.
                if data.starts(with: Data("GET ".utf8)) { current.socket = ServerSocket(log, send: { toClient.fileHandleForWriting.write($0) }, cut: {}) }
                current.socket?.take(data)
            }
        }
        let url = URL(string: "wss://localhost:\(port)/")!
        for _ in 0..<100 {  // until the server listens
            let probe = NWConnection(host: "localhost", port: NWEndpoint.Port(rawValue: UInt16(port))!, using: .tcp), log = Log()
            probe.stateUpdateHandler = { log.add("\($0)") }; probe.start(queue: queue)
            for _ in 0..<100 { if !log.all.filter({ $0 != "preparing" }).isEmpty { break }; try await Task.sleep(nanoseconds: 5_000_000) }
            probe.cancel()
            if log.all.contains("ready") { break }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        let stranger = session.webSocketTask(with: url); stranger.resume(); same(await text(stranger), "error url -1202", "unknown certificate")
        setenv("SSL_CERT_FILE", folder.appendingPathComponent("cert.pem").path, 1)
        let task = session.webSocketTask(with: url); task.resume()
        same(await text(task), "hi", "wss"); let long = String(repeating: "wss ", count: 50_000)
        try await task.send(.string(long)); sure(await text(task) == long, "long text over wss")
        task.cancel(with: .normalClosure, reason: nil); sure(await log.wait(for: "close 1000"), "close over wss")

        // A proxy that knows where ws.test is
        let proxy = try NWListener(using: .tcp), seen = Log()
        proxy.newConnectionHandler = { from in
            let to = NWConnection(host: "localhost", port: NWEndpoint.Port(rawValue: UInt16(port))!, using: .tcp)
            kept.add(from); kept.add(to); from.start(queue: queue)
            from.receive(minimumIncompleteLength: 1, maximumLength: 65536) { data, _, _, _ in
                seen.add(String(decoding: data ?? Data(), as: UTF8.self))
                if data?.starts(with: Data("CONNECT no.test".utf8)) == true { return from.send(content: Data("HTTP/1.1 403 No\r\n\r\n".utf8), completion: .idempotent) }
                to.start(queue: queue)
                from.send(content: Data("HTTP/1.1 200 Connection established\r\n\r\n".utf8), completion: .idempotent)
                pump(from, { to.send(content: $0, completion: .idempotent) }, over: { to.cancel() })
                pump(to, { from.send(content: $0, completion: .idempotent) }, over: { from.cancel() })
            }
        }
        setenv("https_proxy", "http://me:s%20t@localhost:\(await ready(proxy))", 1); setenv("no_proxy", "example.com", 1)
        let far = session.webSocketTask(with: URL(string: "wss://ws.test/")!); far.resume()
        same(await text(far), "hi", "through a proxy"); check(seen.all.first?.hasPrefix("CONNECT ws.test:443 HTTP/1.1\r\n") == true && seen.all.first?.contains("Basic bWU6cyB0\r\n") == true, "proxy request: \(seen.all)")
        far.cancel()
        let barred = session.webSocketTask(with: URL(string: "wss://no.test/")!); barred.resume(); same(await text(barred), "error url -1004", "refused by the proxy")
    }
}
final class Current: @unchecked Sendable { var socket: ServerSocket? }
