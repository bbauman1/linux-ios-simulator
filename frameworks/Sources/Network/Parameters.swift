import Dispatch
import Foundation

public enum NWError: Error, Hashable, Sendable, CustomDebugStringConvertible, LocalizedError {
    case posix(POSIXErrorCode)
    case dns(Int32)
    case tls(Int32)
    /// iOS 26 has it as a case with a code. A fourth case here would stop apps that name only the three above, which is only a warning with Apple's.
    /// Nothing here ever fails with it.
    public static let wifiAware = NWError.dns(.min)
    public var debugDescription: String {
        switch self {
        case .posix(let code): "POSIXErrorCode(rawValue: \(code.rawValue)): \(String(cString: strerror(code.rawValue)))"
        case .dns(let code): "\(code): \(code == -65554 ? "NoSuchRecord" : "DNS error")"
        case .tls(let code): "\(code): TLS error"
        }
    }
    public var errorDescription: String? { debugDescription }
    static func last(_ code: Int32 = errno) -> NWError { .posix(POSIXErrorCode(rawValue: code) ?? .EIO) }
}

open class NWProtocolOptions: @unchecked Sendable { init() {} }
open class NWProtocolMetadata: @unchecked Sendable { var definition: NWProtocolDefinition?; init() {} }
open class NWProtocolDefinition: Equatable, CustomDebugStringConvertible, @unchecked Sendable {
    public let name: String; init(_ name: String) { self.name = name }
    public static func == (a: NWProtocolDefinition, b: NWProtocolDefinition) -> Bool { a === b }
    public var debugDescription: String { name }
}
open class NWProtocol: @unchecked Sendable {}

public final class NWProtocolTCP: NWProtocol, @unchecked Sendable {
    public static let definition = NWProtocolDefinition("tcp")
    public final class Options: NWProtocolOptions, @unchecked Sendable {
        public var noDelay = false, noPush = false, noOptions = false
        public var enableKeepalive = false, keepaliveCount = 0, keepaliveIdle = 0, keepaliveInterval = 0
        public var maximumSegmentSize = 0, connectionTimeout = 0, persistTimeout = 0, connectionDropTime = 0
        public var retransmitFinDrop = false, disableAckStretching = false, enableFastOpen = false, disableECN = false
        public override init() {}
    }
}
public final class NWProtocolUDP: NWProtocol, @unchecked Sendable {
    public static let definition = NWProtocolDefinition("udp")
    public final class Options: NWProtocolOptions, @unchecked Sendable { public var preferNoChecksum = false; public override init() {} }
}
/// For connections over TCP, through the system's OpenSSL 3. A listener, or UDP, that asks for it fails.
public final class NWProtocolTLS: NWProtocol, @unchecked Sendable {
    public static let definition = NWProtocolDefinition("tls")
    public final class Options: NWProtocolOptions, @unchecked Sendable { public let securityProtocolOptions = SecProtocolOptions(); public override init() {} }
    public final class Metadata: NWProtocolMetadata, @unchecked Sendable {
        public internal(set) var securityProtocolMetadata = SecProtocolMetadata(version: nil, chosen: nil)
        override init() { super.init(); definition = NWProtocolTLS.definition }
    }
}
public final class NWProtocolIP: NWProtocol, @unchecked Sendable {
    public static let definition = NWProtocolDefinition("ip")
    public final class Options: NWProtocolOptions, @unchecked Sendable {
        public enum Version: Sendable { case any, v4, v6 }
        public var version = Version.any, hopLimit: UInt8 = 0
    }
}

public final class NWParameters: @unchecked Sendable, CustomDebugStringConvertible {
    public enum ServiceClass: Sendable { case bestEffort, background, interactiveVideo, interactiveVoice, responsiveData, signaling }
    public enum MultipathServiceType: Sendable { case disabled, handover, interactive, aggregate }
    public enum ExpiredDNSBehavior: Sendable { case systemDefault, allow, prohibit, persistent }
    public final class ProtocolStack: @unchecked Sendable {
        public var applicationProtocols: [NWProtocolOptions] = []
        public var transportProtocol: NWProtocolOptions?
        public var internetProtocol: NWProtocolOptions? = NWProtocolIP.Options()
    }
    public let defaultProtocolStack = ProtocolStack()
    /// These two and `requiredLocalEndpoint` work. The rest is kept and changes nothing.
    public var allowLocalEndpointReuse = false, acceptLocalOnly = false
    public var requiredLocalEndpoint: NWEndpoint?
    public var requiredInterface: NWInterface?, requiredInterfaceType = NWInterface.InterfaceType.other
    public var prohibitedInterfaces: [NWInterface]?, prohibitedInterfaceTypes: [NWInterface.InterfaceType]?
    public var prohibitExpensivePaths = false, prohibitConstrainedPaths = false, preferNoProxies = false, includePeerToPeer = false, allowFastOpen = false
    public var serviceClass = ServiceClass.bestEffort, multipathServiceType = MultipathServiceType.disabled, expiredDNSBehavior = ExpiredDNSBehavior.systemDefault
    var usesTLS = false
    var tlsOptions: SecProtocolOptions? { usesTLS ? (defaultProtocolStack.applicationProtocols.lazy.compactMap { $0 as? NWProtocolTLS.Options }.first ?? NWProtocolTLS.Options()).securityProtocolOptions : nil }

    /// The protocols on top of TLS, the one closest to the app first
    var framing: [NWProtocolOptions] { defaultProtocolStack.applicationProtocols.filter { $0 is NWProtocolWebSocket.Options || $0 is NWProtocolFramer.Options } }

    public init() { defaultProtocolStack.transportProtocol = NWProtocolTCP.Options() }
    public init(tls: NWProtocolTLS.Options?, tcp: NWProtocolTCP.Options = NWProtocolTCP.Options()) {
        usesTLS = tls != nil; defaultProtocolStack.transportProtocol = tcp
        if let tls { defaultProtocolStack.applicationProtocols = [tls] }
    }
    public init(dtls: NWProtocolTLS.Options?, udp: NWProtocolUDP.Options = NWProtocolUDP.Options()) {
        usesTLS = dtls != nil; defaultProtocolStack.transportProtocol = udp
    }
    public static var tcp: NWParameters { NWParameters(tls: nil) }
    public static var tls: NWParameters { NWParameters(tls: NWProtocolTLS.Options()) }
    public static var udp: NWParameters { NWParameters(dtls: nil) }
    public static var dtls: NWParameters { NWParameters(dtls: NWProtocolTLS.Options()) }
    public func copy() -> NWParameters {
        let new = NWParameters()
        new.defaultProtocolStack.applicationProtocols = defaultProtocolStack.applicationProtocols
        new.defaultProtocolStack.transportProtocol = defaultProtocolStack.transportProtocol
        new.usesTLS = usesTLS; new.allowLocalEndpointReuse = allowLocalEndpointReuse; new.acceptLocalOnly = acceptLocalOnly; new.requiredLocalEndpoint = requiredLocalEndpoint
        return new
    }
    var isDatagram: Bool { defaultProtocolStack.transportProtocol is NWProtocolUDP.Options }
    public var debugDescription: String { (isDatagram ? "udp" : "tcp") + (usesTLS ? ", tls" : "") }
}
