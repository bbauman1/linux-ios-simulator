import Foundation
import Glibc
import Network

// Devices nearby are other apps of the same user on this machine. Each one that can be found has a small file in a shared folder, and they
// talk through Unix sockets next to it. SIM_NEARBY=<folder> puts apps in a group of their own, and SIM_NEARBY=none finds nobody.

enum Nearby {
    static let folder: URL? = {
        let setting = ProcessInfo.processInfo.environment["SIM_NEARBY"] ?? ""
        if setting == "none" { return nil }
        let url = URL(fileURLWithPath: setting.isEmpty ? "/tmp/tapsim-nearby-\(getuid())" : setting)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        // Another user could have made the folder first, to listen in.
        var info = stat()
        guard lstat(url.path, &info) == 0, info.st_uid == getuid(), info.st_mode & S_IFMT == S_IFDIR else { return nil }
        return url
    }()
    static let lock = NSRecursiveLock()
    /// Connections work on one queue, and delegates are called on another, so that they may call back.
    static let queue = DispatchQueue(label: "MultipeerConnectivity"), delegates = DispatchQueue(label: "MultipeerConnectivity.delegates")
    static func newID() -> String { String(UInt64.random(in: .min ... .max), radix: 36) }
    static func isAlive(_ process: Int32) -> Bool { kill(process, 0) == 0 || errno == EPERM }
}

struct PeerRecord: Codable, Hashable { var id: String, name: String }
struct Place: Codable { var peer: PeerRecord, address: String }
/// What an advertiser's file says.
struct Announcement: Codable { var service: String, peer: PeerRecord, info: [String: String]?, address: String, process: Int32 }

enum Message: Codable {
    case invite(PeerRecord), answer(address: String?)
    case hello(Place), others([Place]), data
    case resource(id: String, name: String, size: Int64), chunk(id: String, isLast: Bool), failed(id: String), taken(id: String)
}

/// Messages over one connection, each with a size in front.
final class Wire: @unchecked Sendable {
    private let connection: NWConnection
    private let lock = NSLock()
    private var message: ((Message, Data) -> Void)?, over: (() -> Void)?
    /// Set and called on different threads.
    var onMessage: ((Message, Data) -> Void)? { get { lock.withLock { message } } set { let old = lock.withLock { let old = message; message = newValue; return old }; _ = old } }
    var onEnd: (() -> Void)? { get { lock.withLock { over } } set { let old = lock.withLock { let old = over; over = newValue; return old }; _ = old } }

    init(_ connection: NWConnection) { self.connection = connection }
    convenience init(to address: String) { self.init(NWConnection(to: .unix(path: address), using: .tcp)) }

    func start() {
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .waiting, .cancelled: self?.end()
            default: break
            }
        }
        connection.start(queue: Nearby.queue)
        read()
    }
    private func read() {
        connection.receive(minimumIncompleteLength: 8, maximumLength: 8) { [self] sizes, _, _, _ in
            guard let sizes, sizes.count == 8 else { return end() }
            let numbers = [UInt8](sizes), head = numbers[..<4].reduce(0) { $0 << 8 | Int($1) }, body = numbers[4...].reduce(0) { $0 << 8 | Int($1) }
            guard head > 0 else { return end() }
            connection.receive(minimumIncompleteLength: head + body, maximumLength: head + body) { [self] data, _, _, _ in
                guard let data, data.count == head + body, let message = try? JSONDecoder().decode(Message.self, from: Data(data.prefix(head))) else { return end() }
                onMessage?(message, Data(data.suffix(body)))
                read()
            }
        }
    }
    func send(_ message: Message, _ body: Data = Data(), then: (@Sendable (Bool) -> Void)? = nil) {
        let head = try! JSONEncoder().encode(message)
        var all = Data([head.count, body.count].flatMap { size in [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: size >> $0) } })
        all += head; all += body
        connection.send(content: all, completion: .contentProcessed { then?($0 == nil) })
    }
    private func end() {
        let tell = onEnd
        onEnd = nil; onMessage = nil
        connection.stateUpdateHandler = nil; connection.cancel()
        tell?()
    }
    /// What was sent before still arrives.
    func close() { connection.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { [self] _ in Nearby.queue.async { self.end() } }) }
}

/// A socket in the folder that takes connections until it is let go.
final class Door {
    let address: String
    private let listener: NWListener
    init?(_ onNew: @escaping (Wire) -> Void) {
        guard let folder = Nearby.folder else { return nil }
        address = folder.appendingPathComponent(Nearby.newID() + ".sock").path
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .unix(path: address)
        guard let listener = try? NWListener(using: parameters) else { return nil }
        self.listener = listener
        // Whoever learns the address may use it at once.
        let ready = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var works = false
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready: works = true; ready.signal()
            case .failed: ready.signal()
            default: break
            }
        }
        listener.newConnectionHandler = { let wire = Wire($0); onNew(wire); wire.start() }
        listener.start(queue: DispatchQueue(label: "MultipeerConnectivity.door", target: nil))
        ready.wait()
        if !works { return nil }
    }
    deinit { listener.cancel(); unlink(address) }
}
