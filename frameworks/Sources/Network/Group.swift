import Dispatch
import Foundation
import Glibc

public protocol NWGroupDescriptor { var members: [NWEndpoint] { get } }
/// Addresses that many devices listen to at once, over UDP
public final class NWMulticastGroup: NWGroupDescriptor, @unchecked Sendable {
    public private(set) var members: [NWEndpoint]
    public let sourceFilter: NWEndpoint?, isUnicastDisabled: Bool
    public init(for members: [NWEndpoint], from source: NWEndpoint? = nil, disableUnicast: Bool = false) throws {
        guard !members.isEmpty, members.allSatisfy({
            switch $0 {
            case .hostPort(.ipv4(let address), _): address.isMulticast
            case .hostPort(.ipv6(let address), _): address.isMulticast
            default: false
            }
        }) else { throw NWError.posix(.EINVAL) }
        self.members = members; sourceFilter = source; isUnicastDisabled = disableUnicast
    }
}

/// Multicast works. A group of QUIC streams fails.
public final class NWConnectionGroup: @unchecked Sendable, CustomDebugStringConvertible {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public final class Message: @unchecked Sendable {
        let context: NWConnection.ContentContext
        fileprivate weak var group: NWConnectionGroup?
        public internal(set) var remoteEndpoint: NWEndpoint?, localEndpoint: NWEndpoint?, path: NWPath?
        public static let `default` = Message(identifier: "default message")
        public init(identifier: String, expiration: UInt64 = 0, priority: Double = 0.5, isFinal: Bool = false, antecedent: NWConnection.ContentContext? = nil, metadata: [NWProtocolMetadata]? = nil) {
            context = .init(identifier: identifier, expiration: expiration, priority: priority, isFinal: isFinal, antecedent: antecedent, metadata: metadata)
        }
        public func reply(content: Data?, message: Message = .default) { if let remoteEndpoint { group?.send(content: content, to: remoteEndpoint, message: message) { _ in } } }
        public func extractConnection() -> NWConnection? { remoteEndpoint.flatMap { group?.extract(connectionTo: $0) } }
        public func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { context.protocolMetadata(definition: definition) }
    }
    public typealias Receiver = @Sendable (Message, Data?, Bool) -> Void

    public let descriptor: any NWGroupDescriptor, parameters: NWParameters
    private let work = DispatchQueue(label: "NWConnectionGroup"), lock = NSRecursiveLock()
    private var appQueue: DispatchQueue?, now = State.setup, onState: (@Sendable (State) -> Void)?, onNew: (@Sendable (NWConnection) -> Void)?, receiver: (most: Int, rejects: Bool, body: Receiver)?
    private var fd: Int32 = -1, watch: Poller.Watch?  // only used on `work`

    public init(with descriptor: any NWGroupDescriptor, using parameters: NWParameters) { self.descriptor = descriptor; self.parameters = parameters }
    public var state: State { lock.withLock { now } }
    public var queue: DispatchQueue? { lock.withLock { appQueue } }
    public var stateUpdateHandler: (@Sendable (State) -> Void)? { get { lock.withLock { onState } } set { lock.withLock { onState = newValue } } }
    public var newConnectionHandler: (@Sendable (NWConnection) -> Void)? { get { lock.withLock { onNew } } set { lock.withLock { onNew = newValue } } }
    public var debugDescription: String { "[\(descriptor.members)]" }
    public func setReceiveHandler(maximumMessageSize: Int = .max, rejectOversizedMessages: Bool = false, handler: Receiver?) { lock.withLock { receiver = handler.map { (maximumMessageSize, rejectOversizedMessages, $0) } } }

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
        if isFirst { work.async { self.join() } }
    }
    private func join() {
        if state == .cancelled { return }
        guard descriptor is NWMulticastGroup, parameters.isDatagram, !parameters.usesTLS, case .hostPort(let first, let port)? = descriptor.members.first else { return become(.failed(.posix(.EOPNOTSUPP))) }
        let isNew: Bool = if case .ipv6 = first { true } else { false }
        fd = socket(isNew ? AF_INET6 : AF_INET, Int32(SOCK_DGRAM.rawValue) | Int32(SOCK_NONBLOCK.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0)
        guard fd >= 0 else { return become(.failed(.last())) }
        var one: Int32 = 1
        setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, 4); setsockopt(fd, SOL_SOCKET, SO_REUSEPORT, &one, 4)
        guard let own = try? Addresses(.hostPort(host: isNew ? "::" : "0.0.0.0", port: port), Int32(SOCK_DGRAM.rawValue), passive: true).list.first, withAddress(own.bytes, { bind(fd, $0, $1) }) == 0 else { return fail(.last()) }
        for case .hostPort(let host, _) in descriptor.members {
            switch host {
            case .ipv4(let address):
                var request = ip_mreqn()
                _ = withUnsafeMutableBytes(of: &request.imr_multiaddr) { address.rawValue.copyBytes(to: $0) }
                if setsockopt(fd, Int32(IPPROTO_IP), IP_ADD_MEMBERSHIP, &request, socklen_t(MemoryLayout<ip_mreqn>.size)) == 0 { continue }
                // Without a network there is still this machine
                request.imr_ifindex = Int32(if_nametoindex("lo"))
                guard setsockopt(fd, Int32(IPPROTO_IP), IP_ADD_MEMBERSHIP, &request, socklen_t(MemoryLayout<ip_mreqn>.size)) == 0 else { return fail(.last()) }
                setsockopt(fd, Int32(IPPROTO_IP), IP_MULTICAST_IF, &request, socklen_t(MemoryLayout<ip_mreqn>.size))
            case .ipv6(let address):
                var request = ipv6_mreq()
                _ = withUnsafeMutableBytes(of: &request.ipv6mr_multiaddr) { address.rawValue.copyBytes(to: $0) }
                guard setsockopt(fd, Int32(IPPROTO_IPV6), IPV6_JOIN_GROUP, &request, socklen_t(MemoryLayout<ipv6_mreq>.size)) == 0 else { return fail(.last()) }
            default: break
            }
        }
        watch = Poller.shared.watch(fd, work) { [self] in read() }
        watch?.arm(read: true, write: false)
        become(.ready)
    }
    private func fail(_ error: NWError) { close(fd); fd = -1; become(.failed(error)) }
    private func read() {
        var chunk = [UInt8](repeating: 0, count: 65536), from = [UInt8](repeating: 0, count: 128)
        while fd >= 0 {
            var size = socklen_t(128)
            let n = from.withUnsafeMutableBytes { recvfrom(fd, &chunk, chunk.count, 0, $0.baseAddress!.assumingMemoryBound(to: sockaddr.self), &size) }
            guard n >= 0 else { break }
            let message = Message(identifier: "group message"), sender = endpoint(Array(from[..<Int(size)]))
            message.group = self; message.remoteEndpoint = sender
            if let wanted = (descriptor as? NWMulticastGroup)?.sourceFilter, case .hostPort(let host, _) = wanted, case .hostPort(let other, _)? = sender, host != other { continue }
            guard let receiver = lock.withLock({ receiver }), n <= receiver.most || !receiver.rejects else { continue }
            let data = Data(chunk[..<min(n, receiver.most)])
            (queue ?? .main).async { receiver.body(message, data, n <= receiver.most) }
        }
        watch?.arm(read: true, write: false)
    }
    /// To everyone in the group, or to one endpoint
    public func send(content: Data?, to endpoint: NWEndpoint? = nil, message: Message = .default, completion: @escaping @Sendable (NWError?) -> Void) {
        work.async { [self] in
            var error: NWError? = fd < 0 ? .posix(.ENOTCONN) : nil
            for place in endpoint.map({ [$0] }) ?? descriptor.members where error == nil {
                guard let to = try? Addresses(place, Int32(SOCK_DGRAM.rawValue)).list.first else { error = .posix(.EHOSTUNREACH); break }
                let data = content ?? Data()
                let n = data.withUnsafeBytes { bytes in withAddress(to.bytes) { sendto(fd, bytes.baseAddress, bytes.count, Int32(MSG_NOSIGNAL), $0, $1) } }
                if n < 0 { error = .last() }
            }
            let result = error
            (queue ?? .main).async { completion(result) }
        }
    }
    public func extract(connectionTo endpoint: NWEndpoint? = nil, using options: NWProtocolOptions? = nil) -> NWConnection? { endpoint.map { NWConnection(to: $0, using: parameters) } }
    public func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { nil }
    public func reinsert(connection: NWConnection) -> Bool { false }
    public func cancel() {
        work.async { [self] in
            watch?.close(); watch = nil; fd = -1
            become(.cancelled)
            (queue ?? .main).async { [self] in lock.withLock { onState = nil; onNew = nil; receiver = nil } }
        }
    }
}
extension NWConnection {
    public convenience init?(from group: NWConnectionGroup, to endpoint: NWEndpoint?, using options: NWProtocolOptions? = nil) {
        guard let endpoint else { return nil }
        self.init(to: endpoint, using: group.parameters)
    }
    public convenience init?(message: NWConnectionGroup.Message) {
        guard let group = message.group, let endpoint = message.remoteEndpoint else { return nil }
        self.init(to: endpoint, using: group.parameters)
    }
}
