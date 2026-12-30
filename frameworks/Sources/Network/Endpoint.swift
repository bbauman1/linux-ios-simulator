import Foundation
import Glibc

public protocol IPAddress: Hashable, Sendable, CustomDebugStringConvertible {
    var rawValue: Data { get }
    var interface: NWInterface? { get }
    init?(_ rawValue: Data, _ interface: NWInterface?)
    init?(_ string: String)
    var isLoopback: Bool { get }
    var isLinkLocal: Bool { get }
    var isMulticast: Bool { get }
}

private func parse(_ family: Int32, _ text: String, bytes: Int) -> Data? {
    var out = Data(count: bytes)
    return out.withUnsafeMutableBytes { inet_pton(family, text, $0.baseAddress!) } == 1 ? out : nil
}
private func print(_ family: Int32, _ data: Data) -> String {
    var out = [CChar](repeating: 0, count: 64)
    _ = data.withUnsafeBytes { inet_ntop(family, $0.baseAddress!, &out, 64) }
    return String(decoding: out.prefix { $0 != 0 }.map(UInt8.init(bitPattern:)), as: UTF8.self)
}

public struct IPv4Address: IPAddress {
    public let rawValue: Data
    public let interface: NWInterface?
    public init?(_ rawValue: Data, _ interface: NWInterface? = nil) {
        guard rawValue.count == 4 else { return nil }
        self.rawValue = Data(rawValue); self.interface = interface
    }
    public init?(_ string: String) {
        guard let data = parse(AF_INET, string, bytes: 4) else { return nil }
        self.init(data)
    }
    public static let any = IPv4Address("0.0.0.0")!
    public static let broadcast = IPv4Address("255.255.255.255")!
    public static let loopback = IPv4Address("127.0.0.1")!
    public var isLoopback: Bool { rawValue[0] == 127 }
    public var isLinkLocal: Bool { rawValue[0] == 169 && rawValue[1] == 254 }
    public var isMulticast: Bool { rawValue[0] & 0xf0 == 0xe0 }
    public var debugDescription: String { print(AF_INET, rawValue) }
}

public struct IPv6Address: IPAddress {
    public let rawValue: Data
    public let interface: NWInterface?
    public init?(_ rawValue: Data, _ interface: NWInterface? = nil) {
        guard rawValue.count == 16 else { return nil }
        self.rawValue = Data(rawValue); self.interface = interface
    }
    public init?(_ string: String) {
        guard let data = parse(AF_INET6, String(string.prefix { $0 != "%" }), bytes: 16) else { return nil }
        self.init(data)
    }
    public static let any = IPv6Address("::")!
    public static let loopback = IPv6Address("::1")!
    public var isAny: Bool { self == .any }
    public var isLoopback: Bool { self == .loopback }
    public var isLinkLocal: Bool { rawValue[0] == 0xfe && rawValue[1] & 0xc0 == 0x80 }
    public var isUniqueLocal: Bool { rawValue[0] & 0xfe == 0xfc }
    public var isMulticast: Bool { rawValue[0] == 0xff }
    public var isIPv4Mapped: Bool { rawValue.prefix(10).allSatisfy { $0 == 0 } && rawValue[10] == 0xff && rawValue[11] == 0xff }
    public var asIPv4: IPv4Address? { isIPv4Mapped ? IPv4Address(rawValue.suffix(4)) : nil }
    public var debugDescription: String { print(AF_INET6, rawValue) }
}

/// What C code calls an endpoint. Nothing here makes one.
public final class OS_nw_endpoint: Hashable, Sendable {
    init() {}
    public static func == (a: OS_nw_endpoint, b: OS_nw_endpoint) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
}
public typealias nw_endpoint_t = OS_nw_endpoint
public enum NWEndpoint: Hashable, Sendable, CustomDebugStringConvertible {
    public enum Host: Hashable, Sendable, CustomDebugStringConvertible, ExpressibleByStringLiteral {
        case name(String, NWInterface?)
        case ipv4(IPv4Address)
        case ipv6(IPv6Address)
        public init(_ string: String) {
            self = IPv4Address(string).map(Host.ipv4) ?? IPv6Address(string).map(Host.ipv6) ?? .name(string, nil)
        }
        public init(stringLiteral value: String) { self.init(value) }
        public var interface: NWInterface? {
            switch self {
            case .name(_, let i): i
            case .ipv4(let a): a.interface
            case .ipv6(let a): a.interface
            }
        }
        public var debugDescription: String {
            switch self {
            case .name(let name, _): name
            case .ipv4(let a): a.debugDescription
            case .ipv6(let a): a.debugDescription
            }
        }
    }

    public struct Port: Hashable, Sendable, RawRepresentable, CustomDebugStringConvertible, ExpressibleByIntegerLiteral {
        public let rawValue: UInt16
        public init?(rawValue: UInt16) { self.rawValue = rawValue }
        public init(integerLiteral value: UInt16) { rawValue = value }
        public init?(_ service: String) {
            if let number = UInt16(service) { rawValue = number; return }
            guard let entry = getservbyname(service, nil) else { return nil }
            rawValue = UInt16(truncatingIfNeeded: entry.pointee.s_port).bigEndian
        }
        public var debugDescription: String { String(rawValue) }
        public static let any: Port = 0
        public static let ssh: Port = 22
        public static let smtp: Port = 25
        public static let http: Port = 80
        public static let pop: Port = 110
        public static let imap: Port = 143
        public static let https: Port = 443
        public static let imaps: Port = 993
        public static let socks: Port = 1080
    }

    case hostPort(host: Host, port: Port)
    case service(name: String, type: String, domain: String, interface: NWInterface?)
    case unix(path: String)
    case url(URL)
    case opaque(nw_endpoint_t)

    public var interface: NWInterface? {
        switch self {
        case .hostPort(let host, _): host.interface
        case .service(_, _, _, let interface): interface
        default: nil
        }
    }
    public var debugDescription: String {
        switch self {
        case .hostPort(let host, let port): if case .ipv6 = host { "\(host).\(port)" } else { "\(host):\(port)" }
        case .service(let name, let type, let domain, _): "\(name).\(type)\(domain)"
        case .unix(let path): path
        case .url(let url): url.absoluteString
        case .opaque: "opaque"
        }
    }
}
