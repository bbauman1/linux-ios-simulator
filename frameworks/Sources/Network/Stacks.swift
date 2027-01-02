import Dispatch
import Foundation
import FoundationAdditions
import Security

// The protocols of a NetworkConnection, written one in the other: Coder(Move.self, using: .json) { TLS() }

/// What the protocols together ask for. `frames` are the ones that NWConnection doesn't know, the lowest first.
public struct _NetworkStack: @unchecked Sendable {
    var ip = NWProtocolIP.Options(), tcp: NWProtocolTCP.Options?, udp: NWProtocolUDP.Options?, tls: NWProtocolTLS.Options?
    var layers: [NWProtocolOptions] = []  // the top one first, as in NWParameters
    var frames: [Frame] = [], needsQUIC = false
    /// The numbers of bytes that a message's type and its length take, in network byte order
    struct Frame { let type: Int, length: Int }

    var hasMessages: Bool { udp != nil || !layers.isEmpty }
    func parameters(_ start: NWParameters = NWParameters()) -> NWParameters {
        let new = start
        new.defaultProtocolStack.transportProtocol = udp ?? tcp ?? NWProtocolTCP.Options()
        new.defaultProtocolStack.internetProtocol = ip
        new.defaultProtocolStack.applicationProtocols = layers + (udp == nil ? [tls].compactMap { $0 } : [])
        new.usesTLS = tls != nil
        return new
    }
}

public protocol NetworkMetadataProtocol {}
public protocol ConnectionStorage {}
public struct DefaultProtocolStorage: ConnectionStorage, Sendable {}
extension NWProtocolTCP.Metadata: NetworkMetadataProtocol {}
extension NWProtocolUDP.Metadata: NetworkMetadataProtocol {}
extension NWProtocolTLS.Metadata: NetworkMetadataProtocol {}
extension NWProtocolIP.Metadata: NetworkMetadataProtocol {}
extension NWProtocolQUIC.Metadata: NetworkMetadataProtocol {}
extension NWProtocolWebSocket.Metadata: NetworkMetadataProtocol {}
extension NWProtocolFramer.Message: NetworkMetadataProtocol {}

public protocol NetworkProtocolOptions {
    associatedtype BelowProtocol
    associatedtype Metadata: NetworkMetadataProtocol
    associatedtype ProtocolStorage: ConnectionStorage = DefaultProtocolStorage
    typealias Message<T> = (content: T, metadata: Self.Metadata)
    var _stack: _NetworkStack { get }
    static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata
}
public protocol OneToOneProtocol: NetworkProtocolOptions {}
public protocol MultiplexProtocol: NetworkProtocolOptions {}
/// Bytes in order, without borders between them
public protocol StreamProtocol: OneToOneProtocol {}
public protocol MessageProtocol: OneToOneProtocol {
    associatedtype ContentType
    associatedtype LegacyMessage = NWConnection.ContentContext
    static func _content(_ data: Data) throws -> ContentType
}
extension MessageProtocol where ContentType == Data { public static func _content(_ data: Data) throws -> Data { data } }
public protocol DatagramProtocol: MessageProtocol {}

@resultBuilder public struct ProtocolStackBuilder<Top: NetworkProtocolOptions> {
    public static func buildExpression(_ top: Top) -> Top { top }
    public static func buildBlock(_ top: Top) -> Top { top }
    public static func buildEither(first: Top) -> Top { first }
    public static func buildEither(second: Top) -> Top { second }
    public static func buildLimitedAvailability(_ top: Top) -> Top { top }
}
@resultBuilder public struct ProtocolMetadataBuilder {
    public static func buildBlock(_ list: NWProtocolMetadata...) -> [NWProtocolMetadata] { list }
}

/// A copy with one thing changed. The options are classes, so they are made anew.
private protocol Changeable { var _stack: _NetworkStack { get set } }
extension Changeable {
    func with(_ change: (inout _NetworkStack) -> Void) -> Self { var new = self; change(&new._stack); return new }
    func withIP(_ change: (NWProtocolIP.Options) -> Void) -> Self { change(_stack.ip); return self }
    func withTCP(_ change: (NWProtocolTCP.Options) -> Void) -> Self { change(_stack.tcp!); return self }
    func withTLS(_ change: (SecProtocolOptions) -> Void) -> Self { change(_stack.tls!.securityProtocolOptions); return self }
}

public struct IP: NetworkProtocolOptions, Changeable, Sendable {
    public typealias BelowProtocol = Never
    public typealias Metadata = NWProtocolIP.Metadata
    public var _stack = _NetworkStack()
    public init() {}
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
    public func version(_ version: NWProtocolIP.Options.Version) -> IP { withIP { $0.version = version } }
    public func hopLimit(_ limit: UInt8) -> IP { withIP { $0.hopLimit = limit } }
    public func minimumMTU(_ use: Bool) -> IP { withIP { $0.useMinimumMTU = use } }
    public func fragmentationDisabled(_ disabled: Bool) -> IP { withIP { $0.disableFragmentation = disabled } }
    public func receiveTimeCalculated(_ calculated: Bool) -> IP { withIP { $0.shouldCalculateReceiveTime = calculated } }
    public func localAddressPreference(_ preference: NWProtocolIP.Options.AddressPreference) -> IP { withIP { $0.localAddressPreference = preference } }
    public func multicastLoopbackDisabled(_ disabled: Bool) -> IP { withIP { $0.disableMulticastLoopback = disabled } }
}

public struct TCP: StreamProtocol, Changeable, Sendable {
    public typealias BelowProtocol = IP
    public typealias Metadata = NWProtocolTCP.Metadata
    public var _stack: _NetworkStack
    public init() { self.init { IP() } }
    public init(@ProtocolStackBuilder<IP> _ below: () -> IP) { _stack = below()._stack; _stack.tcp = NWProtocolTCP.Options() }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
    public func noDelay(_ on: Bool) -> TCP { withTCP { $0.noDelay = on } }
    public func noPush(_ on: Bool) -> TCP { withTCP { $0.noPush = on } }
    public func noOptions(_ on: Bool) -> TCP { withTCP { $0.noOptions = on } }
    public func keepalive(idleTimeInSeconds: UInt32, count: UInt32, intervalInSeconds: UInt32) -> TCP {
        withTCP { $0.enableKeepalive = true; $0.keepaliveIdle = Int(idleTimeInSeconds); $0.keepaliveCount = Int(count); $0.keepaliveInterval = Int(intervalInSeconds) }
    }
    public func maximumSegmentSize(_ size: UInt32) -> TCP { withTCP { $0.maximumSegmentSize = Int(size) } }
    public func connectionTimeout(_ seconds: UInt32) -> TCP { withTCP { $0.connectionTimeout = Int(seconds) } }
    public func persistTimeout(_ seconds: UInt32) -> TCP { withTCP { $0.persistTimeout = Int(seconds) } }
    public func retransmitConnectionDropTime(_ seconds: UInt32) -> TCP { withTCP { $0.connectionDropTime = Int(seconds) } }
    public func retransmitFinDrop(_ on: Bool) -> TCP { withTCP { $0.retransmitFinDrop = on } }
    public func ackStretchingDisabled(_ on: Bool) -> TCP { withTCP { $0.disableAckStretching = on } }
    public func fastOpenAllowed(_ on: Bool) -> TCP { withTCP { $0.enableFastOpen = on } }
    public func ecnDisabled(_ on: Bool) -> TCP { withTCP { $0.disableECN = on } }
}

public struct UDP: DatagramProtocol, Changeable, Sendable {
    public typealias BelowProtocol = IP
    public typealias Metadata = NWProtocolUDP.Metadata
    public typealias ContentType = Data
    public var _stack: _NetworkStack
    public init() { self.init { IP() } }
    public init(@ProtocolStackBuilder<IP> _ below: () -> IP) { _stack = below()._stack; _stack.udp = NWProtocolUDP.Options() }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
    public func noChecksumPreferred(_ on: Bool) -> UDP { _stack.udp!.preferNoChecksum = on; return self }
}

public struct TLS: StreamProtocol, Changeable, Sendable {
    public enum PeerAuthentication: Sendable { case none, optional, required }
    public typealias BelowProtocol = TCP
    public typealias Metadata = NWProtocolTLS.Metadata
    public var _stack: _NetworkStack
    public init() { self.init { TCP() } }
    public init(@ProtocolStackBuilder<TCP> _ below: () -> TCP) { _stack = below()._stack; _stack.tls = NWProtocolTLS.Options() }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { context?.protocolMetadata(definition: NWProtocolTLS.definition) as? Metadata ?? Metadata() }
    public func applicationProtocols(_ names: [String]) -> TLS { withTLS { $0.protocols = names } }
    public func localIdentity(_ identity: sec_identity_t) -> TLS { withTLS { $0.identity = identity } }
    public func version(min: tls_protocol_version_t? = nil, max: tls_protocol_version_t? = nil) -> TLS { withTLS { $0.least = min ?? $0.least; $0.most = max ?? $0.most } }
    public func peerAuthentication(_ kind: PeerAuthentication) -> TLS { withTLS { $0.verifies = kind == .required } }
    public func certificateValidator(@_inheritActorContext _ validator: @escaping @isolated(any) @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) -> TLS { withTLS { decide($0, validator) } }
    // OpenSSL chooses these three.
    public func cipherSuites(_ suites: [tls_ciphersuite_t]) -> TLS { self }
    public func ticketsEnabled(_ on: Bool) -> TLS { self }
    public func earlyDataEnabled(_ on: Bool) -> TLS { self }
}
private struct Handed<T>: @unchecked Sendable { let it: T; init(_ it: T) { self.it = it } }
private func decide(_ options: SecProtocolOptions, _ validator: @escaping @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) {
    options.decide = ({ metadata, trust, done in
        let done = Handed(done)
        Task { done.it(await validator(metadata, trust)) }
    }, DispatchQueue(label: "Network.certificates"))
}

/// Needs a DTLS library, so its connections fail.
public struct DTLS: DatagramProtocol, Changeable, Sendable {
    public enum PeerAuthentication: Sendable { case none, optional, required }
    public typealias BelowProtocol = UDP
    public typealias Metadata = NWProtocolTLS.Metadata
    public typealias ContentType = Data
    public var _stack: _NetworkStack
    public init() { self.init { UDP() } }
    public init(@ProtocolStackBuilder<UDP> _ below: () -> UDP) { _stack = below()._stack; _stack.tls = NWProtocolTLS.Options() }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
    public func applicationProtocols(_ names: [String]) -> DTLS { withTLS { $0.protocols = names } }
    public func localIdentity(_ identity: sec_identity_t) -> DTLS { withTLS { $0.identity = identity } }
    public func version(min: tls_protocol_version_t? = nil, max: tls_protocol_version_t? = nil) -> DTLS { withTLS { $0.least = min ?? $0.least; $0.most = max ?? $0.most } }
    public func peerAuthentication(_ kind: PeerAuthentication) -> DTLS { withTLS { $0.verifies = kind == .required } }
    public func certificateValidator(@_inheritActorContext _ validator: @escaping @isolated(any) @Sendable (sec_protocol_metadata_t, sec_trust_t) async -> Bool) -> DTLS { withTLS { decide($0, validator) } }
    public func cipherSuites(_ suites: [tls_ciphersuite_t]) -> DTLS { self }
    public func ticketsEnabled(_ on: Bool) -> DTLS { self }
    public func earlyDataEnabled(_ on: Bool) -> DTLS { self }
}

public struct WebSocket: MessageProtocol, Changeable, Sendable {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias Metadata = NWProtocolWebSocket.Metadata
    public typealias ContentType = Data
    public var _stack: _NetworkStack
    public init<Below: StreamProtocol>(@ProtocolStackBuilder<Below> _ below: () -> Below) { _stack = below()._stack; _stack.layers.insert(NWProtocolWebSocket.Options(), at: 0) }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { context?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? Metadata ?? Metadata(opcode: .binary) }
    private func set(_ change: (NWProtocolWebSocket.Options) -> Void) -> WebSocket { change(_stack.layers[0] as! NWProtocolWebSocket.Options); return self }
    public func autoReplyPing(_ on: Bool) -> WebSocket { set { $0.autoReplyPing = on } }
    public func maximumMessageSize(_ size: Int) -> WebSocket { set { $0.maximumMessageSize = size } }
    public func skipHandshake(_ on: Bool) -> WebSocket { set { $0.skipHandshake = on } }
    public func additionalHeaders(_ headers: [(name: String, value: String)]) -> WebSocket { set { $0.setAdditionalHeaders(headers) } }
    public func subprotocols(_ names: [String]) -> WebSocket { set { $0.setSubprotocols(names) } }
}

public struct TLVMetadata: NetworkMetadataProtocol, Sendable { public let type: Int }
/// Messages with a number for their type. Each has the type, its length and its bytes on the wire.
public struct TLV: MessageProtocol, Sendable {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias Metadata = TLVMetadata
    public typealias ContentType = Data
    public var _stack: _NetworkStack
    public init<Below: OneToOneProtocol>(@ProtocolStackBuilder<Below> _ below: () -> Below) { self.init(type: UInt32.self, length: UInt32.self, below) }
    public init<T: FixedWidthInteger, L: FixedWidthInteger, Below: OneToOneProtocol>(type: T.Type, length: L.Type, @ProtocolStackBuilder<Below> _ below: () -> Below) {
        _stack = below()._stack; _stack.frames.append(.init(type: T.bitWidth / 8, length: L.bitWidth / 8))
    }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata(type: type) }
}

public protocol FramerProtocol { static var definition: NWProtocolFramer.Definition { get } }
public struct Framer<T: FramerProtocol>: MessageProtocol, @unchecked Sendable {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias Metadata = NWProtocolFramer.Message
    public typealias ContentType = Data
    public var _stack: _NetworkStack
    public let options = NWProtocolFramer.Options(definition: T.definition)
    public init<Below: OneToOneProtocol>(@ProtocolStackBuilder<Below> _ below: () -> Below) { _stack = below()._stack; _stack.layers.insert(options, at: 0) }
    public init<Below: OneToOneProtocol>(using: T.Type, @ProtocolStackBuilder<Below> _ below: () -> Below) { self.init(below) }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { context?.protocolMetadata(definition: T.definition) as? Metadata ?? Metadata(definition: T.definition) }
}

// MARK: Coder

public protocol NetworkEncoder { func encode<T: Encodable>(_ value: T) throws -> Data }
public protocol NetworkDecoder { func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T }
extension JSONEncoder: NetworkEncoder {}
extension JSONDecoder: NetworkDecoder {}
extension PropertyListEncoder: NetworkEncoder {}
extension PropertyListDecoder: NetworkDecoder {}
public protocol NetworkCoder: Sendable {
    associatedtype Decoder: NetworkDecoder
    associatedtype Encoder: NetworkEncoder
    init()
    func makeDecoder() -> Decoder
    func makeEncoder() -> Encoder
}
public struct NetworkJSONCoder: NetworkCoder {
    public init() {}
    public func makeDecoder() -> JSONDecoder { JSONDecoder() }
    public func makeEncoder() -> JSONEncoder { JSONEncoder() }
}
public struct NetworkPropertyListCoder: NetworkCoder {
    public init() {}
    public func makeDecoder() -> PropertyListDecoder { PropertyListDecoder() }
    public func makeEncoder() -> PropertyListEncoder { let new = PropertyListEncoder(); new.outputFormat = .binary; return new }
}
extension NetworkCoder where Self == NetworkJSONCoder { public static var json: NetworkJSONCoder { .init() } }
extension NetworkCoder where Self == NetworkPropertyListCoder { public static var propertyList: NetworkPropertyListCoder { .init() } }

public struct CoderMetadata: NetworkMetadataProtocol, Sendable {}
/// Values that go over the network as they are. Over a stream each has its length in front, in four bytes. Apple doesn't say how it marks them, so both sides should be tapsim's.
public struct Coder<Sending: Encodable, Receiving: Decodable, CoderType: NetworkCoder>: MessageProtocol, @unchecked Sendable {
    public typealias BelowProtocol = any NetworkProtocolOptions
    public typealias Metadata = CoderMetadata
    public typealias ContentType = Receiving
    public var _stack: _NetworkStack
    public init<Below: OneToOneProtocol>(receiving: Receiving.Type, sending: Sending.Type, using coder: CoderType, @ProtocolStackBuilder<Below> _ below: () -> Below) {
        _stack = below()._stack
        if !_stack.hasMessages, _stack.frames.isEmpty { _stack.frames.append(.init(type: 0, length: 4)) }
    }
    public init<Below: OneToOneProtocol>(sending: Sending.Type, receiving: Receiving.Type, using coder: CoderType, @ProtocolStackBuilder<Below> _ below: () -> Below) { self.init(receiving: receiving, sending: sending, using: coder, below) }
    public init<Below: OneToOneProtocol>(_ type: Sending.Type, using coder: CoderType, @ProtocolStackBuilder<Below> _ below: () -> Below) where Sending == Receiving { self.init(receiving: type, sending: type, using: coder, below) }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
    public static func _content(_ data: Data) throws -> Receiving { try CoderType().makeDecoder().decode(Receiving.self, from: data) }
}

// MARK: QUIC. There is no library for it here, so its connections fail with "protocol not supported".

public struct QUIC: MultiplexProtocol, Changeable, Sendable {
    public struct TLS: Sendable { init() {} }
    public typealias BelowProtocol = UDP
    public typealias Metadata = NWProtocolQUIC.Metadata
    public var _stack: _NetworkStack, tls = TLS()
    public init(alpn: [String]) { self.init(alpn: alpn) { UDP() } }
    public init(alpn: [String], @ProtocolStackBuilder<UDP> _ below: () -> UDP) { _stack = below()._stack; _stack.needsQUIC = true }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
    public func idleTimeout(_ milliseconds: Int) -> QUIC { self }
    public func initialMaxData(_ value: Int) -> QUIC { self }
    public func initialMaxBidirectionalStreams(_ value: Int) -> QUIC { self }
    public func initialMaxUnidirectionalStreams(_ value: Int) -> QUIC { self }
    public func initialMaxStreamDataBidirectionalLocal(_ value: Int) -> QUIC { self }
    public func initialMaxStreamDataBidirectionalRemote(_ value: Int) -> QUIC { self }
    public func initialMaxStreamDataUnidirectional(_ value: Int) -> QUIC { self }
    public func maxDatagramFrameSize(_ value: Int) -> QUIC { self }
    public func maxUDPPayloadSize(_ value: Int) -> QUIC { self }
}
public struct QUICStream: StreamProtocol, Sendable {
    public enum Directionality: Sendable { case bidirectional, unidirectional }
    public enum Initiator: Sendable { case client, server }
    public typealias BelowProtocol = QUIC
    public typealias Metadata = NWProtocolQUIC.Metadata
    public var _stack = _NetworkStack()
    init() { _stack.needsQUIC = true }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
}
public struct QUICDatagram: DatagramProtocol, Sendable {
    public typealias BelowProtocol = QUIC
    public typealias Metadata = NWProtocolQUIC.Metadata
    public typealias ContentType = Data
    public var _stack = _NetworkStack()
    init() { _stack.needsQUIC = true }
    public static func _metadata(_ context: NWConnection.ContentContext?, type: Int) -> Metadata { Metadata() }
}

// MARK: Parameters

public protocol NWParametersProvider { var parameters: NWParameters { get } }
extension NWParametersProvider {
    private func with(_ change: (NWParameters) -> Void) -> Self { change(parameters); return self }
    public func constrainedPathsProhibited(_ on: Bool) -> Self { with { $0.prohibitConstrainedPaths = on } }
    public func ultraConstrainedPathsAllowed(_ on: Bool) -> Self { with { $0.allowUltraConstrainedPaths = on } }
    public func expensivePathsProhibited(_ on: Bool) -> Self { with { $0.prohibitExpensivePaths = on } }
    public func dnssecValidationRequired(_ on: Bool) -> Self { with { $0.requiresDNSSECValidation = on } }
    public func expiredDNSBehavior(_ behavior: NWParameters.ExpiredDNSBehavior) -> Self { with { $0.expiredDNSBehavior = behavior } }
    public func fastOpenAllowed(_ on: Bool) -> Self { with { $0.allowFastOpen = on } }
    public func localEndpoint(_ endpoint: NWEndpoint?) -> Self { with { $0.requiredLocalEndpoint = endpoint } }
    public func localEndpointReuseAllowed(_ on: Bool) -> Self { with { $0.allowLocalEndpointReuse = on } }
    public func localOnly(_ on: Bool) -> Self { with { $0.acceptLocalOnly = on } }
    public func localPort(_ port: NWEndpoint.Port) -> Self { with { $0.requiredLocalEndpoint = .hostPort(host: $0.acceptLocalOnly ? "127.0.0.1" : "::", port: port) } }
    public func multipathServiceType(_ type: NWParameters.MultipathServiceType) -> Self { with { $0.multipathServiceType = type } }
    public func noProxiesPreferred(_ on: Bool) -> Self { with { $0.preferNoProxies = on } }
    public func peerToPeerIncluded(_ on: Bool) -> Self { with { $0.includePeerToPeer = on } }
    public func prohibitedInterfaceTypes(_ types: [NWInterface.InterfaceType]) -> Self { with { $0.prohibitedInterfaceTypes = types } }
    public func prohibitedInterfaces(_ interfaces: [NWInterface]) -> Self { with { $0.prohibitedInterfaces = interfaces } }
    public func requiredInterface(_ interface: NWInterface) -> Self { with { $0.requiredInterface = interface } }
    public func requiredInterfaceType(_ type: NWInterface.InterfaceType) -> Self { with { $0.requiredInterfaceType = type } }
    public func serviceClass(_ service: NWParameters.ServiceClass) -> Self { with { $0.serviceClass = service } }
}
public struct NWParametersBuilder<Top: NetworkProtocolOptions>: NWParametersProvider, @unchecked Sendable {
    public let parameters: NWParameters
    let stack: _NetworkStack
    init(_ top: Top, _ start: NWParameters = NWParameters()) { stack = top._stack; parameters = stack.parameters(start) }
    public init(@ProtocolStackBuilder<Top> _ stack: () -> Top) { self.init(stack()) }
    public init(@ProtocolStackBuilder<Top> auto stack: () -> Top) { self.init(stack()) }
    public static func parameters(@ProtocolStackBuilder<Top> _ stack: () -> Top) -> Self { Self(stack()) }
    public static func parameters(initialParameters: NWParameters, @ProtocolStackBuilder<Top> _ stack: () -> Top) -> Self { Self(stack(), initialParameters) }
}
