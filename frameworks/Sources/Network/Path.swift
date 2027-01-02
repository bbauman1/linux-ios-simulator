@_implementationOnly import CNetwork
import Dispatch
import Foundation
import FoundationAdditions
import Glibc
internal import Synchronization

public struct NWInterface: Hashable, Sendable, CustomDebugStringConvertible {
    public enum InterfaceType: Hashable, Sendable { case other, wifi, cellular, wiredEthernet, loopback }
    public let type: InterfaceType
    public let name: String
    public let index: Int
    public var debugDescription: String { name }
}

public struct NWPath: Equatable, Sendable, CustomDebugStringConvertible {
    public enum Status: Hashable, Sendable { case satisfied, unsatisfied, requiresConnection }
    public enum UnsatisfiedReason: Hashable, Sendable {
        case notAvailable, cellularDenied, wifiDenied, localNetworkDenied, vpnInactive
    }

    public let status: Status
    public let unsatisfiedReason: UnsatisfiedReason = .notAvailable
    public let availableInterfaces: [NWInterface]
    public let isExpensive: Bool
    public let isConstrained: Bool = false
    public let isUltraConstrained: Bool = false
    public let supportsIPv4: Bool
    public let supportsIPv6: Bool
    public let supportsDNS: Bool
    public let gateways: [NWEndpoint] = []
    public internal(set) var localEndpoint: NWEndpoint?
    public internal(set) var remoteEndpoint: NWEndpoint?

    public func usesInterfaceType(_ type: NWInterface.InterfaceType) -> Bool {
        availableInterfaces.contains { $0.type == type }
    }
    public var debugDescription: String {
        "\(status), interfaces: \(availableInterfaces.map(\.name).joined(separator: ", "))"
    }

    /// The machine's real interfaces, or what SIM_NETWORK asks for: none, wifi, cellular or ethernet.
    static func current(where accepts: (NWInterface) -> Bool = { _ in true }) -> NWPath {
        var interfaces: [NWInterface] = [], v4 = false, v6 = false
        let pretend: (NWInterface.InterfaceType, String)? = switch ProcessInfo.processInfo.environment["SIM_NETWORK"] {
        case "wifi": (.wifi, "en0")
        case "cellular": (.cellular, "pdp_ip0")
        case "ethernet": (.wiredEthernet, "en1")
        default: nil
        }
        if let pretend {
            interfaces = [NWInterface(type: pretend.0, name: pretend.1, index: 1)].filter(accepts)
            v4 = !interfaces.isEmpty
        } else if ProcessInfo.processInfo.environment["SIM_NETWORK"] != "none" {
            var list: UnsafeMutablePointer<ifaddrs>?
            guard _getifaddrs(&list) == 0 else { return NWPath(interfaces: [], v4: false, v6: false) }
            defer { freeifaddrs(list) }
            for entry in sequence(first: list, next: { $0?.pointee.ifa_next }).compactMap({ $0?.pointee }) {
                let flags = Int32(bitPattern: entry.ifa_flags)
                guard flags & Int32(IFF_UP) != 0, flags & Int32(IFF_RUNNING) != 0,
                      flags & Int32(IFF_LOOPBACK) == 0, let address = entry.ifa_addr else { continue }
                let family = Int32(address.pointee.sa_family)
                if family == AF_INET6 {  // a link-local address alone does not reach the internet
                    let first = UnsafeRawPointer(address).loadUnaligned(fromByteOffset: 8, as: UInt16.self).bigEndian
                    if first & 0xffc0 == 0xfe80 { continue }
                } else if family != AF_INET { continue }
                let name = String(cString: entry.ifa_name)
                let interface = NWInterface(type: type(of: name), name: name, index: Int(_if_nametoindex(name)))
                guard accepts(interface) else { continue }
                if family == AF_INET { v4 = true } else { v6 = true }
                if !interfaces.contains(interface) { interfaces.append(interface) }
            }
        }
        return NWPath(interfaces: interfaces, v4: v4, v6: v6)
    }

    init(interfaces: [NWInterface], v4: Bool, v6: Bool) {
        status = interfaces.isEmpty ? .unsatisfied : .satisfied
        availableInterfaces = interfaces
        isExpensive = interfaces.first?.type == .cellular
        supportsIPv4 = v4; supportsIPv6 = v6; supportsDNS = v4 || v6
    }

    private static func type(of name: String) -> NWInterface.InterfaceType {
        if name == "en0" { return .wifi }   // as the status bar shows
        if access("/sys/class/net/\(name)/wireless", F_OK) == 0 { return .wifi }
        if name.hasPrefix("ww") { return .cellular }
        if name.hasPrefix("e") { return .wiredEthernet }
        return .other
    }
}

/// Reports the current path when started, and again each time the kernel announces a change of address or link.
public final class NWPathMonitor: @unchecked Sendable {
    private let accepts: @Sendable (NWInterface) -> Bool
    private let lock = NSRecursiveLock()
    private var handler: (@Sendable (NWPath) -> Void)?
    private var path: NWPath
    private var source: (any DispatchSourceRead)?
    private var cancelled = false
    private var startedQueue: DispatchQueue?

    public init() { accepts = { _ in true }; path = .current() }
    public init(requiredInterfaceType: NWInterface.InterfaceType) {
        accepts = { $0.type == requiredInterfaceType }
        path = .current(where: accepts)
    }
    public init(prohibitedInterfaceTypes: [NWInterface.InterfaceType]) {
        accepts = { !prohibitedInterfaceTypes.contains($0.type) }
        path = .current(where: accepts)
    }
    deinit { source?.cancel() }

    public var pathUpdateHandler: (@Sendable (NWPath) -> Void)? {
        get { lock.withLock { handler } }
        set { lock.withLock { handler = newValue } }
    }
    public var currentPath: NWPath { lock.withLock { path } }
    public var queue: DispatchQueue? { lock.withLock { startedQueue } }

    public func start(queue: DispatchQueue) {
        lock.withLock {
            guard startedQueue == nil, !cancelled else { return }
            startedQueue = queue
            // A netlink socket gets a message for each change. What it says does not matter; the path is read again.
            let fd = sim_network_changes()
            guard fd >= 0 else { return }
            let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: queue)
            source.setEventHandler { [weak self] in
                var buffer = [UInt8](repeating: 0, count: 8192)
                while recv(fd, &buffer, buffer.count, 0) > 0 {}
                self?.update(always: false)
            }
            source.setCancelHandler { close(fd) }
            source.resume()
            self.source = source
        }
        queue.async { [weak self] in self?.update(always: true) }
    }

    public func cancel() {
        lock.withLock {
            cancelled = true
            source?.cancel()
            source = nil
            handler = nil
        }
    }

    private func update(always: Bool) {
        let new = NWPath.current(where: accepts)
        let call: (@Sendable (NWPath) -> Void)? = lock.withLock {
            guard !cancelled, always || new != path else { return nil }
            path = new
            return handler
        }
        call?(new)
    }
}

extension NWPathMonitor: AsyncSequence {
    public typealias Element = NWPath
    public struct AsyncIterator: AsyncIteratorProtocol {
        var base: AsyncStream<NWPath>.Iterator
        public mutating func next() async -> NWPath? { await base.next() }
    }
    public func makeAsyncIterator() -> AsyncIterator {
        let (stream, continuation) = AsyncStream.makeStream(of: NWPath.self)
        pathUpdateHandler = { continuation.yield($0) }
        continuation.onTermination = { _ in self.cancel() }
        start(queue: DispatchQueue(label: "NWPathMonitor"))
        return AsyncIterator(base: stream.makeAsyncIterator())
    }
}
