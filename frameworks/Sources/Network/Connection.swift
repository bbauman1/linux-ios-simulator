import Dispatch
import Foundation
import Glibc

// Sockets. Everything happens on a private queue; the app's handlers are called on the queue it passed to start().

private let streamType = Int32(SOCK_STREAM.rawValue), datagramType = Int32(SOCK_DGRAM.rawValue)

private final class Addresses {
    var list: [(family: Int32, bytes: [UInt8])] = []
    init(_ endpoint: NWEndpoint, _ type: Int32, passive: Bool = false) throws {
        switch endpoint {
        case .unix(let path):
            var address = sockaddr_un()
            address.sun_family = sa_family_t(AF_UNIX)
            guard path.utf8.count < MemoryLayout.size(ofValue: address.sun_path) else { throw NWError.posix(.ENAMETOOLONG) }
            withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: path.utf8) }
            list = [(AF_UNIX, withUnsafeBytes(of: address) { Array($0) })]
        case .hostPort(let host, let port): try look(host.debugDescription, port.rawValue, type, passive)
        case .url(let url):
            guard let host = url.host else { throw NWError.posix(.EINVAL) }
            try look(host, UInt16(url.port ?? (["https", "wss"].contains(url.scheme) ? 443 : 80)), type, passive)
        case .service, .opaque: throw NWError.dns(-65554)  // Bonjour
        }
    }
    private func look(_ host: String, _ port: UInt16, _ type: Int32, _ passive: Bool) throws {
        var hints = addrinfo(), found: UnsafeMutablePointer<addrinfo>?
        hints.ai_socktype = type; hints.ai_flags = passive ? AI_PASSIVE : 0
        guard getaddrinfo(host, String(port), &hints, &found) == 0 else { throw NWError.dns(-65554) }
        defer { freeaddrinfo(found) }
        for entry in sequence(first: found, next: { $0?.pointee.ai_next }).compactMap({ $0?.pointee }) {
            list.append((entry.ai_family, Array(UnsafeRawBufferPointer(start: entry.ai_addr, count: Int(entry.ai_addrlen)))))
        }
    }
}
private func with<T>(_ bytes: [UInt8], _ body: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T {
    bytes.withUnsafeBytes { body($0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t($0.count)) }
}
private func endpoint(_ bytes: [UInt8]) -> NWEndpoint? {
    var host = [CChar](repeating: 0, count: 128), port = [CChar](repeating: 0, count: 16)
    func text(_ c: [CChar]) -> String { String(decoding: c.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self) }
    guard with(bytes, { getnameinfo($0, $1, &host, 128, &port, 16, NI_NUMERICHOST | NI_NUMERICSERV) }) == 0, let number = NWEndpoint.Port(text(port)) else { return nil }
    var name = NWEndpoint.Host(text(host))
    if case .ipv6(let address) = name, let old = address.asIPv4 { name = .ipv4(old) }
    return .hostPort(host: name, port: number)
}
private func address(of fd: Int32, peer: Bool) -> [UInt8]? {
    var bytes = [UInt8](repeating: 0, count: 128), size = socklen_t(128)
    let ok = bytes.withUnsafeMutableBytes { raw in
        let pointer = raw.baseAddress!.assumingMemoryBound(to: sockaddr.self)
        return peer ? getpeername(fd, pointer, &size) : getsockname(fd, pointer, &size)
    }
    return ok == 0 ? Array(bytes[..<Int(size)]) : nil
}
private func set(_ fd: Int32, _ level: Int32, _ option: Int32, _ value: Int32) { var value = value; setsockopt(fd, level, option, &value, 4) }
private func open(_ family: Int32, _ type: Int32, _ parameters: NWParameters) -> Int32 {
    let fd = socket(family, type | Int32(SOCK_NONBLOCK.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0)
    guard fd >= 0 else { return fd }
    if parameters.allowLocalEndpointReuse { set(fd, SOL_SOCKET, SO_REUSEADDR, 1) }
    if let tcp = parameters.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options, type == streamType, family != AF_UNIX { tune(fd, tcp) }
    return fd
}
private func tune(_ fd: Int32, _ tcp: NWProtocolTCP.Options) {
    let level = Int32(IPPROTO_TCP)
    if tcp.noDelay { set(fd, level, TCP_NODELAY, 1) }
    if tcp.enableKeepalive {
        set(fd, SOL_SOCKET, SO_KEEPALIVE, 1)
        if tcp.keepaliveIdle > 0 { set(fd, level, TCP_KEEPIDLE, Int32(clamping: tcp.keepaliveIdle)) }
        if tcp.keepaliveInterval > 0 { set(fd, level, TCP_KEEPINTVL, Int32(clamping: tcp.keepaliveInterval)) }
        if tcp.keepaliveCount > 0 { set(fd, level, TCP_KEEPCNT, Int32(clamping: tcp.keepaliveCount)) }
    }
}

public final class NWConnection: @unchecked Sendable, CustomDebugStringConvertible {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled }
    public enum SendCompletion: Sendable { case contentProcessed(@Sendable (NWError?) -> Void), idempotent }
    public final class ContentContext: Sendable {
        public let identifier: String, isFinal: Bool, relativePriority: Double, expirationMilliseconds: UInt64
        public init(identifier: String, expiration: UInt64 = 0, priority: Double = 0.5, isFinal: Bool = false, antecedent: ContentContext? = nil, metadata: [NWProtocolMetadata]? = nil) {
            self.identifier = identifier; self.isFinal = isFinal; relativePriority = priority; expirationMilliseconds = expiration
        }
        public static let defaultMessage = ContentContext(identifier: "default message")
        public static let finalMessage = ContentContext(identifier: "final message", isFinal: true)
        public static let defaultStream = ContentContext(identifier: "default stream", isFinal: true)
    }
    public typealias Receiver = @Sendable (Data?, ContentContext?, Bool, NWError?) -> Void

    public let endpoint: NWEndpoint, parameters: NWParameters
    private let work = DispatchQueue(label: "NWConnection"), lock = NSRecursiveLock()
    // Guarded by the lock
    private var appQueue: DispatchQueue?, now = State.setup, onState: (@Sendable (State) -> Void)?, onPath: (@Sendable (NWPath) -> Void)?
    private var onViable: (@Sendable (Bool) -> Void)?, onBetter: (@Sendable (Bool) -> Void)?, path: NWPath?
    // Only used on `work`
    private var fd: Int32 = -1, watch: Poller.Watch?, isOpen = false, sendIsBlocked = false
    private var untried: [(family: Int32, bytes: [UInt8])] = [], timer: DispatchWorkItem?
    private var outgoing: [(data: Data, sent: Int, closes: Bool, completion: SendCompletion)] = []
    private var wanted: [(least: Int, most: Int, message: Bool, completion: Receiver)] = []
    private var early: [(data: Data, sent: Int, closes: Bool, completion: SendCompletion)] = [], tls: TLSClient?, isSecure = false  // with TLS, `early` waits for the handshake
    /// For the module's own use: reach the endpoint through an HTTP proxy, which answers `request` first. Set before start.
    var proxy: (place: NWEndpoint, request: Data)?
    private var proxyAnswer: Data?  // while the proxy hasn't answered
    private var buffer = Data(), datagrams: [Data] = [], ended: NWError??

    public init(to endpoint: NWEndpoint, using parameters: NWParameters) { self.endpoint = endpoint; self.parameters = parameters }
    public convenience init(host: NWEndpoint.Host, port: NWEndpoint.Port, using parameters: NWParameters) { self.init(to: .hostPort(host: host, port: port), using: parameters) }
    /// One that a listener accepted
    fileprivate init(accepted fd: Int32, from endpoint: NWEndpoint, _ parameters: NWParameters, first: Data? = nil) {
        self.endpoint = endpoint; self.parameters = parameters; self.fd = fd
        if let first { datagrams = [first] }
    }
    /// A datagram that reached the listener's socket before this connection had its own
    fileprivate func take(_ datagram: Data) { work.async { [self] in datagrams.append(datagram); deliver(); arm() } }
    deinit { if fd >= 0, watch == nil { close(fd) } }

    public var state: State { lock.withLock { now } }
    public var queue: DispatchQueue? { lock.withLock { appQueue } }
    public var currentPath: NWPath? { lock.withLock { path } }
    public var maximumDatagramSize: Int { parameters.isDatagram ? 65507 : 0 }
    public var debugDescription: String { "[\(endpoint) \(parameters)]" }
    public var stateUpdateHandler: (@Sendable (State) -> Void)? { get { lock.withLock { onState } } set { lock.withLock { onState = newValue } } }
    public var pathUpdateHandler: (@Sendable (NWPath) -> Void)? { get { lock.withLock { onPath } } set { lock.withLock { onPath = newValue } } }
    public var viabilityUpdateHandler: (@Sendable (Bool) -> Void)? { get { lock.withLock { onViable } } set { lock.withLock { onViable = newValue } } }
    public var betterPathUpdateHandler: (@Sendable (Bool) -> Void)? { get { lock.withLock { onBetter } } set { lock.withLock { onBetter = newValue } } }

    private func tell(_ body: @escaping @Sendable () -> Void) { (queue ?? .main).async(execute: body) }
    /// Nothing comes after failed or cancelled, except that a failed connection can still be cancelled.
    private func become(_ new: State) {
        lock.lock(); defer { lock.unlock() }
        if now == new || now == .cancelled { return }
        if case .failed = now, new != .cancelled { return }
        now = new
        tell { [self] in stateUpdateHandler?(new) }
    }

    public func start(queue: DispatchQueue) {
        let isFirst = lock.withLock { () -> Bool in
            guard appQueue == nil, now == .setup else { return false }
            appQueue = queue
            return true
        }
        if isFirst { work.async { self.connect() } }
    }
    /// Tries again after waiting.
    public func restart() { work.async { if case .waiting = self.state { self.connect() } } }

    private func connect() {
        if state == .cancelled { return }
        become(.preparing)
        tls = nil; isSecure = false
        if let options = parameters.tlsOptions {  // never in the clear: without OpenSSL, or with UDP, it fails
            guard !parameters.isDatagram, fd < 0, let client = TLSClient(options, endpoint) else { return fail(.tls(-9800)) }
            tls = client
        }
        if fd >= 0 { return connected() }
        do { untried = try Addresses(proxy?.place ?? endpoint, parameters.isDatagram ? datagramType : streamType).list } catch { return become(.waiting(error as? NWError ?? .posix(.EIO))) }
        let limit = (parameters.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options)?.connectionTimeout ?? 0
        if limit > 0 {
            let item = DispatchWorkItem { [weak self] in self?.untried = []; self?.next(.posix(.ETIMEDOUT)) }
            timer = item; work.asyncAfter(deadline: .now() + .seconds(limit), execute: item)
        }
        next(.posix(.EHOSTUNREACH))
    }
    /// Tries the next address, or waits because of `error` if there is none.
    private func next(_ error: NWError) {
        closeSocket()
        guard !untried.isEmpty else { timer?.cancel(); return become(.waiting(error)) }
        let (family, bytes) = untried.removeFirst()
        fd = open(family, parameters.isDatagram ? datagramType : streamType, parameters)
        guard fd >= 0 else { return next(.last()) }
        if let local = parameters.requiredLocalEndpoint, let from = try? Addresses(local, streamType, passive: true).list.first(where: { $0.family == family }) {
            guard with(from.bytes, { bind(fd, $0, $1) }) == 0 else { return next(.last()) }
        }
        if with(bytes, { Glibc.connect(fd, $0, $1) }) == 0 { return connected() }
        guard errno == EINPROGRESS else { return next(.last()) }
        watch = Poller.shared.watch(fd, work) { self.ready() }  // keeps the connection alive until it is cancelled or fails, as on iOS
        watch?.arm(read: false, write: true)
    }
    /// The socket can be read or written, or is broken. Reading or writing it tells which.
    private func ready() {
        if isOpen { sendIsBlocked = false; write(); read(); return arm() }
        var code: Int32 = 0, size = socklen_t(4)
        getsockopt(fd, SOL_SOCKET, SO_ERROR, &code, &size)
        if code == 0 { connected() } else { next(.last(code)) }
    }
    /// The socket is open, but the proxy or TLS isn't done.
    private var isPreparing: Bool { proxyAnswer != nil || tls != nil && !isSecure }
    private func arm() {
        let reads = (!wanted.isEmpty || isPreparing) && ended == nil
        if isOpen, reads || sendIsBlocked { watch?.arm(read: reads, write: sendIsBlocked) }
    }
    private func connected() {
        var new = NWPath.current()
        new.localEndpoint = address(of: fd, peer: false).flatMap(Network.endpoint); new.remoteEndpoint = address(of: fd, peer: true).flatMap(Network.endpoint)
        let path = new
        lock.withLock { self.path = path }
        if watch == nil { watch = Poller.shared.watch(fd, work) { self.ready() } }
        isOpen = true
        if let proxy { proxyAnswer = Data(); outgoing.insert((proxy.request, 0, false, .idempotent), at: 0); write(); return arm() }
        start(path)
    }
    private func start(_ path: NWPath) {
        if tls != nil { shakeHands(); return arm() }
        ready(path)
    }
    private func shakeHands() {
        guard let tls else { return }
        let result = tls.handshake()
        let answer = tls.drain()
        if !answer.isEmpty { outgoing.append((answer, 0, false, .idempotent)); write() }  // also the alert that tells why it failed
        switch result {
        case nil: return
        case .failure(let error): fail(error)
        case .success:
            guard isOpen, let path = currentPath else { return }
            isSecure = true
            let items = early
            early = []
            for item in items { queue(item) }
            ready(path)
        }
    }
    private func queue(_ item: (data: Data, sent: Int, closes: Bool, completion: SendCompletion)) {
        var item = item
        if let tls {
            guard isSecure else { return early.append(item) }
            guard var bytes = item.data.isEmpty ? Data() : tls.encrypt(item.data) else { return fail(.tls(-9800)) }
            if item.closes { bytes += tls.finish() }
            item.data = bytes
        }
        outgoing.append(item)
    }
    public func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? {
        work.sync { definition === NWProtocolTLS.definition && isSecure ? tls?.metadata : nil }
    }
    private func ready(_ path: NWPath) {
        timer?.cancel()
        tell { [self] in pathUpdateHandler?(path); viabilityUpdateHandler?(true) }
        become(.ready)
        write(); deliver(); arm()
    }
    private func closeSocket() {
        if let watch { watch.close() } else if fd >= 0 { close(fd) }
        if tls != nil, !isSecure { outgoing = [] }
        watch = nil; fd = -1; proxyAnswer = nil; isOpen = false; sendIsBlocked = false
    }
    private func fail(_ error: NWError) { become(.failed(error)); stop(error) }
    private func stop(_ error: NWError) {
        timer?.cancel(); closeSocket()
        let sends = outgoing + early, receives = wanted
        outgoing = []; early = []; wanted = []; ended = .some(error)
        for item in sends { if case .contentProcessed(let done) = item.completion { tell { done(error) } } }
        for item in receives { tell { item.completion(nil, nil, false, error) } }
    }
    /// Data whose send has completed is still delivered. Sends that still wait end with an error.
    public func cancel() {
        work.async { [self] in
            if state == .cancelled { return }
            if isSecure, isOpen, outgoing.isEmpty, let tls { outgoing.append((tls.finish(), 0, false, .idempotent)); write() }
            stop(.posix(.ECANCELED)); become(.cancelled)
            tell { [self] in lock.withLock { onState = nil; onPath = nil; onViable = nil; onBetter = nil } }
        }
    }
    public func forceCancel() { cancel() }
    public func cancelCurrentEndpoint() { cancel() }
    public func batch(_ body: () -> Void) { body() }

    // MARK: Sending

    public func send(content: Data?, contentContext: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) {
        work.async { [self] in
            if case .some(let error) = ended, !isOpen, let error { if case .contentProcessed(let done) = completion { tell { done(error) } }; return }
            queue((content ?? Data(), 0, contentContext.isFinal && isComplete, completion))
            write(); arm()
        }
    }
    public func send<D: DataProtocol>(content: D?, contentContext: ContentContext = .defaultMessage, isComplete: Bool = true, completion: SendCompletion) {
        send(content: content.map { Data($0) } as Data?, contentContext: contentContext, isComplete: isComplete, completion: completion)
    }
    private func write() {
        guard isOpen, !sendIsBlocked else { return }
        while let item = outgoing.first {
            if item.data.count > item.sent || parameters.isDatagram {
                let n = item.data.withUnsafeBytes { Glibc.send(fd, $0.baseAddress.map { $0 + item.sent }, $0.count - item.sent, Int32(MSG_NOSIGNAL)) }
                if n < 0 {
                    if errno == EINTR { continue }
                    if errno == EAGAIN { sendIsBlocked = true; return }
                    return fail(.last())
                }
                outgoing[0].sent += n
                if !parameters.isDatagram, outgoing[0].sent < item.data.count { continue }
            }
            outgoing.removeFirst()
            if item.closes, !parameters.isDatagram { shutdown(fd, Int32(SHUT_WR)) }
            if case .contentProcessed(let done) = item.completion { tell { done(nil) } }
        }
    }

    // MARK: Receiving

    public func receive(minimumIncompleteLength: Int, maximumLength: Int, completion: @escaping Receiver) {
        work.async { [self] in wanted.append((max(minimumIncompleteLength, 0), max(maximumLength, 1), false, completion)); deliver(); arm() }
    }
    /// For TCP, where there are no messages, this is everything until the other side closes.
    public func receiveMessage(completion: @escaping Receiver) {
        work.async { [self] in wanted.append((.max, .max, true, completion)); deliver(); arm() }
    }
    private func read() {
        var chunk = [UInt8](repeating: 0, count: 65536)
        // Reading stops once there is enough for whoever asked, so that a fast sender is held back.
        while isOpen, ended == nil, !wanted.isEmpty || isPreparing {
            let n = recv(fd, &chunk, chunk.count, 0)
            if n > 0, var answer = proxyAnswer {
                answer.append(contentsOf: chunk[..<n]); proxyAnswer = answer
                guard let end = answer.range(of: Data("\r\n\r\n".utf8)) else { if answer.count > 65536 { return fail(.posix(.ECONNREFUSED)) }; continue }
                let status = String(decoding: answer[..<end.lowerBound], as: UTF8.self).split(separator: " ", maxSplits: 2).dropFirst().first
                guard status?.hasPrefix("2") == true, end.upperBound == answer.endIndex, let path = currentPath else { return fail(.posix(.ECONNREFUSED)) }
                proxyAnswer = nil
                start(path)
                continue
            }
            if n > 0, let tls {
                chunk.withUnsafeBytes { tls.feed(UnsafeRawBufferPointer(rebasing: $0[..<n])) }
                if !isSecure { shakeHands(); if !isSecure { continue } }
                do {
                    let (data, isOver) = try tls.read()
                    buffer.append(data)
                    if isOver { ended = .some(nil) }
                } catch { return fail(error as? NWError ?? .tls(-9800)) }
                let answer = tls.drain()
                if !answer.isEmpty { outgoing.append((answer, 0, false, .idempotent)); write() }
            } else if n == 0, isPreparing { return fail(.tls(-9806)) }
            else if n > 0 || n == 0 && parameters.isDatagram { if parameters.isDatagram { datagrams.append(Data(chunk[..<n])) } else { buffer.append(contentsOf: chunk[..<n]) } }
            else if n == 0 { ended = .some(nil) }
            else if errno == EINTR { continue }
            else if errno == EAGAIN { break }
            else { return fail(.last()) }
            deliver()
        }
    }
    private func deliver() {
        while let item = wanted.first {
            if parameters.isDatagram {
                if !datagrams.isEmpty { let data = datagrams.removeFirst(); wanted.removeFirst(); tell { item.completion(data, .defaultMessage, true, nil) }; continue }
                if case .some(let error) = ended { wanted.removeFirst(); tell { item.completion(nil, nil, false, error) }; continue }
            } else {
                let isOver = ended != nil
                if !buffer.isEmpty, buffer.count >= item.least || isOver || buffer.count >= item.most {
                    let data = Data(buffer.prefix(item.most)); buffer = Data(buffer.dropFirst(data.count)); wanted.removeFirst()
                    let isLast = isOver && buffer.isEmpty && ended! == nil
                    tell { item.completion(data, isLast ? .finalMessage : .defaultStream, isLast, nil) }
                    continue
                }
                if case .some(let error) = ended { wanted.removeFirst(); tell { item.completion(nil, error == nil ? .finalMessage : nil, error == nil, error) }; continue }
            }
            break
        }
    }
}

/// Listens on a port of this machine. Bonjour services are kept and not announced.
public final class NWListener: @unchecked Sendable, CustomDebugStringConvertible {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public struct Service: Equatable, Sendable {
        public var name: String?, type: String, domain: String?, txtRecord: Data?
        public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: Data? = nil) { self.name = name; self.type = type; self.domain = domain; self.txtRecord = txtRecord }
    }
    public static let InfiniteConnectionLimit = Int.max
    public let parameters: NWParameters
    public var service: Service?
    private let wantedPort: NWEndpoint.Port, work = DispatchQueue(label: "NWListener"), lock = NSRecursiveLock()
    private var appQueue: DispatchQueue?, now = State.setup, onState: (@Sendable (State) -> Void)?, onNew: (@Sendable (NWConnection) -> Void)?, boundPort: NWEndpoint.Port?, limit = Int.max
    private var watch: Poller.Watch?
    private struct Peer { weak var connection: NWConnection? }
    private var peers: [NWEndpoint: Peer] = [:]  // UDP only

    public init(using parameters: NWParameters, on port: NWEndpoint.Port = .any) throws {
        self.parameters = parameters
        if port == .any, case .hostPort(_, let local)? = parameters.requiredLocalEndpoint { wantedPort = local } else { wantedPort = port }
    }
    @_disfavoredOverload public convenience init(service: Service? = nil, using parameters: NWParameters) throws { try self.init(using: parameters, on: .any); self.service = service }

    public var state: State { lock.withLock { now } }
    public var queue: DispatchQueue? { lock.withLock { appQueue } }
    public var port: NWEndpoint.Port? { lock.withLock { boundPort } }
    public var newConnectionLimit: Int { get { lock.withLock { limit } } set { lock.withLock { limit = newValue } } }
    public var stateUpdateHandler: (@Sendable (State) -> Void)? { get { lock.withLock { onState } } set { lock.withLock { onState = newValue } } }
    public var newConnectionHandler: (@Sendable (NWConnection) -> Void)? { get { lock.withLock { onNew } } set { lock.withLock { onNew = newValue } } }
    public var debugDescription: String { "[\(parameters), port \(port?.rawValue ?? 0)]" }

    private func become(_ new: State) {
        lock.lock(); defer { lock.unlock() }
        if now == new || now == .cancelled { return }
        now = new
        (appQueue ?? .main).async { [self] in stateUpdateHandler?(new) }
    }
    public func start(queue: DispatchQueue) {
        let isFirst = lock.withLock { () -> Bool in
            guard appQueue == nil, now == .setup else { return false }
            appQueue = queue
            return true
        }
        if isFirst { work.async { self.listen() } }
    }
    private func listen() {
        if state == .cancelled { return }
        if parameters.usesTLS { return become(.failed(.tls(-9800))) }
        let type = parameters.isDatagram ? datagramType : streamType
        var places: [NWEndpoint] = []
        if case .hostPort(let host, _)? = parameters.requiredLocalEndpoint { places = [.hostPort(host: host, port: wantedPort)] }
        else if case .unix? = parameters.requiredLocalEndpoint { places = [parameters.requiredLocalEndpoint!] }
        else if parameters.acceptLocalOnly { places = [.hostPort(host: "127.0.0.1", port: wantedPort)] }
        else { places = [.hostPort(host: "::", port: wantedPort), .hostPort(host: "0.0.0.0", port: wantedPort)] }  // the first takes IPv4 too
        var error = NWError.posix(.EADDRNOTAVAIL)
        for place in places {
            guard let (family, bytes) = try? Addresses(place, type, passive: true).list.first else { continue }
            let fd = Network.open(family, type, parameters)
            guard fd >= 0 else { error = .last(); continue }
            if !parameters.isDatagram { set(fd, SOL_SOCKET, SO_REUSEADDR, 1) } else { set(fd, SOL_SOCKET, SO_REUSEPORT, 1) }
            if family == AF_INET6 { set(fd, Int32(IPPROTO_IPV6), IPV6_V6ONLY, 0) }
            guard with(bytes, { bind(fd, $0, $1) }) == 0, parameters.isDatagram || Glibc.listen(fd, 128) == 0 else { error = .last(); close(fd); if error == .posix(.EADDRINUSE) { break }; continue }
            if let own = address(of: fd, peer: false), case .hostPort(_, let port)? = endpoint(own) { lock.withLock { boundPort = port } }
            watch = Poller.shared.watch(fd, work) { [self] in accept(fd, family); watch?.arm(read: true, write: false) }
            watch?.arm(read: true, write: false)
            return become(.ready)
        }
        become(.failed(error))
    }
    private func accept(_ fd: Int32, _ family: Int32) {
        while true {
            var bytes = [UInt8](repeating: 0, count: 128), size = socklen_t(128), first: Data?, new: Int32
            if parameters.isDatagram {
                // Each peer gets a socket of its own on the same port. The kernel then sends it what comes from that peer.
                var chunk = [UInt8](repeating: 0, count: 65536)
                let n = bytes.withUnsafeMutableBytes { raw in recvfrom(fd, &chunk, chunk.count, 0, raw.baseAddress!.assumingMemoryBound(to: sockaddr.self), &size) }
                guard n >= 0, let own = address(of: fd, peer: false) else { return }
                let data = Data(chunk[..<n])
                if let peer = endpoint(Array(bytes[..<Int(size)])).flatMap({ peers[$0]?.connection }), peer.state != .cancelled { peer.take(data); continue }
                first = data
                new = Network.open(family, datagramType, parameters)
                set(new, SOL_SOCKET, SO_REUSEPORT, 1)
                guard new >= 0, with(own, { bind(new, $0, $1) }) == 0, with(Array(bytes[..<Int(size)]), { connect(new, $0, $1) }) == 0 else { if new >= 0 { close(new) }; continue }
            } else {
                new = bytes.withUnsafeMutableBytes { raw in Glibc.accept(fd, raw.baseAddress!.assumingMemoryBound(to: sockaddr.self), &size) }
                guard new >= 0 else { return }
                _ = fcntl(new, F_SETFL, O_NONBLOCK); _ = fcntl(new, F_SETFD, FD_CLOEXEC)
                if let tcp = parameters.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options, family != AF_UNIX { tune(new, tcp) }
            }
            let (allowed, queue) = lock.withLock { () -> (Bool, DispatchQueue?) in
                guard limit > 0, onNew != nil else { return (false, nil) }
                if limit < .max { limit -= 1 }
                return (true, appQueue)
            }
            guard allowed else { close(new); continue }
            let connection = NWConnection(accepted: new, from: endpoint(Array(bytes[..<Int(size)])) ?? .unix(path: ""), parameters, first: first)
            if parameters.isDatagram { peers = peers.filter { $0.value.connection != nil }; peers[connection.endpoint] = Peer(connection: connection) }
            (queue ?? .main).async { [self] in newConnectionHandler?(connection) }
        }
    }
    public func cancel() {
        work.async { [self] in
            watch?.close(); watch = nil
            become(.cancelled)
            (queue ?? .main).async { [self] in lock.withLock { onState = nil; onNew = nil } }
        }
    }
}
