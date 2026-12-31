import Dispatch
import Foundation
import Security

// iOS 26's connections, listeners and browsers for async code, on top of NWConnection, NWListener and NWBrowser.
// TCP, UDP, TLS (clients only, as with NWListener), TLV, Coder and WebSocket work. QUIC fails when it starts.
// Apple doesn't document the bytes that Coder sends. Here each value has its length in front of it, in four bytes.

// MARK: Protocols

public protocol NetworkProtocolOptions: Sendable { func _prepare(_ parameters: NWParameters) throws }
public protocol StreamProtocol: NetworkProtocolOptions {}
public protocol DatagramProtocol: NetworkProtocolOptions {}
public protocol OneToOneProtocol: NetworkProtocolOptions {}
/// Protocols that give whole messages: what `receive()` and `messages` return for them
public protocol MessageProtocol: NetworkProtocolOptions {
  associatedtype ContentType: Sendable
  associatedtype Metadata: Sendable
  func _receive(_ wire: _Wire) async throws -> (ContentType, Metadata)?
}

@resultBuilder public enum ProtocolStackBuilder {
  public static func buildBlock<P: NetworkProtocolOptions>(_ a: P) -> P { a }
}

/// A copy with one setting more
protocol _Tuned { associatedtype Options: NWProtocolOptions; var changes: [@Sendable (Options) -> Void] { get set } }
extension _Tuned { func with(_ change: @escaping @Sendable (Options) -> Void) -> Self { var new = self; new.changes.append(change); return new } }

public struct TCP: StreamProtocol, OneToOneProtocol, _Tuned {
  typealias Options = NWProtocolTCP.Options
  var changes: [@Sendable (NWProtocolTCP.Options) -> Void] = [], ip: IP?
  public init() {}
  public init(_ below: () -> IP) { ip = below() }
  public func _prepare(_ parameters: NWParameters) {
    let options = NWProtocolTCP.Options(); for change in changes { change(options) }
    parameters.defaultProtocolStack.transportProtocol = options
  }
  public func ackStretchingDisabled(_ on: Bool) -> TCP { with { $0.disableAckStretching = on } }
  public func connectionTimeout(_ seconds: UInt32) -> TCP { with { $0.connectionTimeout = Int(seconds) } }
  public func ecnDisabled(_ on: Bool) -> TCP { with { $0.disableECN = on } }
  public func fastOpenAllowed(_ on: Bool) -> TCP { with { $0.enableFastOpen = on } }
  public func keepalive(idleTimeInSeconds: UInt32, count: UInt32, intervalInSeconds: UInt32) -> TCP {
    with { $0.enableKeepalive = true; $0.keepaliveIdle = Int(idleTimeInSeconds); $0.keepaliveCount = Int(count); $0.keepaliveInterval = Int(intervalInSeconds) }
  }
  public func maximumSegmentSize(_ size: UInt32) -> TCP { with { $0.maximumSegmentSize = Int(size) } }
  public func noDelay(_ on: Bool) -> TCP { with { $0.noDelay = on } }
  public func noOptions(_ on: Bool) -> TCP { with { $0.noOptions = on } }
  public func noPush(_ on: Bool) -> TCP { with { $0.noPush = on } }
  public func persistTimeout(_ seconds: UInt32) -> TCP { with { $0.persistTimeout = Int(seconds) } }
  public func retransmitConnectionDropTime(_ seconds: UInt32) -> TCP { with { $0.connectionDropTime = Int(seconds) } }
  public func retransmitFinDrop(_ on: Bool) -> TCP { with { $0.retransmitFinDrop = on } }
}

public struct UDP: DatagramProtocol, OneToOneProtocol, MessageProtocol {
  var checksum = true, ip: IP?
  public init() {}
  public init(_ below: () -> IP) { ip = below() }
  public func _prepare(_ parameters: NWParameters) {
    let options = NWProtocolUDP.Options(); options.preferNoChecksum = !checksum
    parameters.defaultProtocolStack.transportProtocol = options
  }
  public func noChecksumPreferred(_ on: Bool) -> UDP { var new = self; new.checksum = !on; return new }
  public struct Metadata: Sendable {}
  public func _receive(_ wire: _Wire) async throws -> (Data, Metadata)? { try await wire.message().map { ($0.0, Metadata()) } }
}

public struct TLS: StreamProtocol, OneToOneProtocol, _Tuned {
  typealias Options = NWProtocolTLS.Options
  var changes: [@Sendable (NWProtocolTLS.Options) -> Void] = [], tcp = TCP()
  public init() {}
  public init(_ below: () -> TCP) { tcp = below() }
  public func _prepare(_ parameters: NWParameters) {
    tcp._prepare(parameters)
    let options = NWProtocolTLS.Options(); for change in changes { change(options) }
    parameters.usesTLS = true; parameters.defaultProtocolStack.applicationProtocols.append(options)
  }
  public enum PeerAuthentication: Sendable { case none, optional, required }
  public func applicationProtocols(_ names: [String]) -> TLS { with { for name in names { sec_protocol_options_add_tls_application_protocol($0.securityProtocolOptions, name) } } }
  public func earlyDataEnabled(_ on: Bool) -> TLS { self }
  public func ticketsEnabled(_ on: Bool) -> TLS { self }
  public func peerAuthentication(_ how: PeerAuthentication) -> TLS { with { sec_protocol_options_set_peer_authentication_required($0.securityProtocolOptions, how == .required) } }
  public func localIdentity(_ identity: sec_identity_t) -> TLS { with { sec_protocol_options_set_local_identity($0.securityProtocolOptions, identity) } }
  /// The app's answer decides, in place of the usual check.
  public func certificateValidator(_ validator: @escaping (sec_protocol_metadata_t, sec_trust_t) async -> Bool) -> TLS {
    nonisolated(unsafe) let validator = validator  // an async closure runs where it was written
    return with { options in
      sec_protocol_options_set_verify_block(options.securityProtocolOptions, { metadata, trust, answer in
        nonisolated(unsafe) let answer = answer
        Task { answer(await validator(metadata, trust)) }
      }, .global())
    }
  }
}

/// Made to be sent with TLS on. Apple's own type; the connection code here never reads it.
public typealias sec_identity_t = SecIdentityHolder
public final class SecIdentityHolder: @unchecked Sendable { let identity: SecIdentity; init(_ identity: SecIdentity) { self.identity = identity } }
public func sec_identity_create(_ identity: SecIdentity) -> sec_identity_t? { SecIdentityHolder(identity) }
public func sec_identity_copy_ref(_ identity: sec_identity_t) -> Unmanaged<SecIdentity>? { .passRetained(identity.identity) }
/// Kept, and not sent: clients here don't show a certificate of their own, and listeners don't have TLS.
public func sec_protocol_options_set_local_identity(_ options: sec_protocol_options_t, _ identity: sec_identity_t) { options.identity = identity }

public protocol NetworkFixedWidthInteger: FixedWidthInteger, Sendable {}
extension UInt8: NetworkFixedWidthInteger {}
extension UInt16: NetworkFixedWidthInteger {}
extension UInt32: NetworkFixedWidthInteger {}
extension UInt64: NetworkFixedWidthInteger {}
extension Int8: NetworkFixedWidthInteger {}
extension Int16: NetworkFixedWidthInteger {}
extension Int32: NetworkFixedWidthInteger {}
extension Int64: NetworkFixedWidthInteger {}
func _bytes(_ value: some FixedWidthInteger) -> Data { withUnsafeBytes(of: value.bigEndian) { Data($0) } }
func _number<T: FixedWidthInteger>(_ data: Data, _ type: T.Type = T.self) -> T { data.reduce(T.zero) { T(truncatingIfNeeded: UInt64(truncatingIfNeeded: $0) << 8 | UInt64($1)) } }

/// Messages with a type and a length in front of them
public struct TLV: MessageProtocol, OneToOneProtocol {
  let below: any NetworkProtocolOptions, sizes: (type: Int, length: Int)
  public init<Below: NetworkProtocolOptions>(@ProtocolStackBuilder _ below: () -> Below) { self.below = below(); sizes = (4, 4) }
  public init<T: NetworkFixedWidthInteger, L: NetworkFixedWidthInteger, Below: NetworkProtocolOptions>(type: T.Type, length: L.Type, @ProtocolStackBuilder _ below: () -> Below) {
    self.below = below(); sizes = (MemoryLayout<T>.size, MemoryLayout<L>.size)
  }
  public func _prepare(_ parameters: NWParameters) throws { try below._prepare(parameters) }
  public struct Metadata: Sendable { public let type: Int }
  func frame(_ data: Data, _ type: Int) throws -> Data {
    guard type >= 0, sizes.type == 8 || type >> (8 * sizes.type) == 0, sizes.length == 8 || data.count >> (8 * sizes.length) == 0 else { throw NWError.posix(.EMSGSIZE) }
    return _bytes(UInt64(type)).suffix(sizes.type) + _bytes(UInt64(data.count)).suffix(sizes.length) + data
  }
  public func _receive(_ wire: _Wire) async throws -> (Data, Metadata)? {
    let head = sizes.type + sizes.length
    if wire.isDatagram {
      guard let (data, _) = try await wire.message() else { return nil }
      guard data.count >= head else { throw NWError.posix(.EBADMSG) }
      return (Data(data.dropFirst(head)), Metadata(type: _number(data.prefix(sizes.type))))
    }
    guard let start = try await wire.exactly(head) else { return nil }
    let count: UInt64 = _number(start.suffix(sizes.length)); guard count <= 1 << 30 else { throw NWError.posix(.EMSGSIZE) }
    guard let data = try await wire.exactly(Int(count)) else { throw NWError.posix(.ECONNRESET) }
    return (data, Metadata(type: _number(start.prefix(sizes.type))))
  }
}

public protocol NetworkEncoder { func encode<T: Encodable>(_ value: T) throws -> Data }
public protocol NetworkDecoder { func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T }
extension JSONEncoder: NetworkEncoder {}
extension JSONDecoder: NetworkDecoder {}
extension PropertyListEncoder: NetworkEncoder {}
extension PropertyListDecoder: NetworkDecoder {}
public protocol NetworkCoder: Sendable {
  associatedtype Encoder: NetworkEncoder
  associatedtype Decoder: NetworkDecoder
  func makeEncoder() -> Encoder
  func makeDecoder() -> Decoder
}
public struct NetworkJSONCoder: NetworkCoder {
  public init() {}
  public func makeEncoder() -> JSONEncoder { JSONEncoder() }
  public func makeDecoder() -> JSONDecoder { JSONDecoder() }
}
public struct NetworkPropertyListCoder: NetworkCoder {
  public init() {}
  public func makeEncoder() -> PropertyListEncoder { let it = PropertyListEncoder(); it.outputFormat = .binary; return it }
  public func makeDecoder() -> PropertyListDecoder { PropertyListDecoder() }
}
extension NetworkCoder where Self == NetworkJSONCoder { public static var json: NetworkJSONCoder { NetworkJSONCoder() } }
extension NetworkCoder where Self == NetworkPropertyListCoder { public static var propertyList: NetworkPropertyListCoder { NetworkPropertyListCoder() } }

/// Codable values as messages
public struct Coder<Receiving: Decodable & Sendable, Sending: Encodable & Sendable, Format: NetworkCoder>: MessageProtocol, OneToOneProtocol {
  let below: any NetworkProtocolOptions, format: Format
  public init<Below: NetworkProtocolOptions>(receiving: Receiving.Type, sending: Sending.Type, using format: Format, @ProtocolStackBuilder _ below: () -> Below) { self.below = below(); self.format = format }
  public init<Below: NetworkProtocolOptions>(_ type: Receiving.Type, using format: Format, @ProtocolStackBuilder _ below: () -> Below) where Receiving == Sending { self.below = below(); self.format = format }
  public func _prepare(_ parameters: NWParameters) throws { try below._prepare(parameters) }
  public struct Metadata: Sendable {}
  public func _receive(_ wire: _Wire) async throws -> (Receiving, Metadata)? {
    var data: Data
    if wire.isMessages {
      guard let (whole, _) = try await wire.message() else { return nil }; data = whole
    } else {
      guard let start = try await wire.exactly(4) else { return nil }
      let count: UInt32 = _number(start); guard count <= 1 << 30 else { throw NWError.posix(.EMSGSIZE) }
      guard let whole = try await wire.exactly(Int(count)) else { throw NWError.posix(.ECONNRESET) }; data = whole
    }
    return (try format.makeDecoder().decode(Receiving.self, from: data), Metadata())
  }
}

public struct WebSocket: MessageProtocol, OneToOneProtocol, _Tuned {
  typealias Options = NWProtocolWebSocket.Options
  let below: any NetworkProtocolOptions
  var changes: [@Sendable (NWProtocolWebSocket.Options) -> Void] = [{ $0.autoReplyPing = true }]
  public init<Below: NetworkProtocolOptions>(@ProtocolStackBuilder _ below: () -> Below) { self.below = below() }
  public func _prepare(_ parameters: NWParameters) throws {
    try below._prepare(parameters)
    let options = NWProtocolWebSocket.Options(); for change in changes { change(options) }
    parameters.defaultProtocolStack.applicationProtocols.insert(options, at: 0)
  }
  public func additionalHeaders(_ headers: [(name: String, value: String)]) -> WebSocket { with { $0.setAdditionalHeaders(headers) } }
  public func autoReplyPing(_ on: Bool) -> WebSocket { with { $0.autoReplyPing = on } }
  public func maximumMessageSize(_ size: Int) -> WebSocket { with { $0.maximumMessageSize = size } }
  public func skipHandshake(_ on: Bool) -> WebSocket { with { $0.skipHandshake = on } }
  public func subprotocols(_ names: [String]) -> WebSocket { with { $0.setSubprotocols(names) } }
  public struct Metadata: Sendable { public let opcode: NWProtocolWebSocket.Opcode }
  public func _receive(_ wire: _Wire) async throws -> (Data, Metadata)? {
    try await wire.message().map { ($0.0, Metadata(opcode: ($0.1?.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata)?.opcode ?? .binary)) }
  }
}
extension QUIC: MessageProtocol {
  public struct Metadata: Sendable {}
  public func _prepare(_ parameters: NWParameters) throws { throw NWError.posix(.EPROTONOSUPPORT) }
  public func _receive(_ wire: _Wire) async throws -> (Data, Metadata)? { throw NWError.posix(.EPROTONOSUPPORT) }
}

// MARK: Parameters

public struct NWParametersBuilder<ApplicationProtocol: NetworkProtocolOptions>: Sendable {
  let stack: ApplicationProtocol
  var changes: [@Sendable (NWParameters) -> Void] = []
  public static func parameters(@ProtocolStackBuilder _ stack: () -> ApplicationProtocol) -> Self { Self(stack: stack()) }
  func make() throws -> NWParameters { let it = NWParameters(); try stack._prepare(it); for change in changes { change(it) }; return it }
  public func _with(_ change: @escaping @Sendable (NWParameters) -> Void) -> Self { var new = self; new.changes.append(change); return new }
  public func constrainedPathsProhibited(_ on: Bool) -> Self { _with { $0.prohibitConstrainedPaths = on } }
  public func expensivePathsProhibited(_ on: Bool) -> Self { _with { $0.prohibitExpensivePaths = on } }
  public func dnssecValidationRequired(_ on: Bool) -> Self { self }
  public func ultraConstrainedPathsAllowed(_ on: Bool) -> Self { self }
  public func expiredDNSBehavior(_ how: NWParameters.ExpiredDNSBehavior) -> Self { _with { $0.expiredDNSBehavior = how } }
  public func fastOpenAllowed(_ on: Bool) -> Self { _with { $0.allowFastOpen = on } }
  public func localEndpoint(_ endpoint: NWEndpoint?) -> Self { _with { $0.requiredLocalEndpoint = endpoint } }
  public func localEndpointReuseAllowed(_ on: Bool) -> Self { _with { $0.allowLocalEndpointReuse = on } }
  public func localOnly(_ on: Bool) -> Self { _with { $0.acceptLocalOnly = on } }
  /// Port 0 is any. The rest of the machine can reach it, unless `localOnly` is set too.
  public func localPort(_ port: NWEndpoint.Port) -> Self { _with { $0.wantedPort = port } }
  public func multipathServiceType(_ type: NWParameters.MultipathServiceType) -> Self { _with { $0.multipathServiceType = type } }
  public func noProxiesPreferred(_ on: Bool) -> Self { _with { $0.preferNoProxies = on } }
  public func peerToPeerIncluded(_ on: Bool) -> Self { _with { $0.includePeerToPeer = on } }
  public func prohibitedInterfaceTypes(_ types: [NWInterface.InterfaceType]) -> Self { _with { $0.prohibitedInterfaceTypes = types } }
  public func prohibitedInterfaces(_ interfaces: [NWInterface]) -> Self { _with { $0.prohibitedInterfaces = interfaces } }
  public func requiredInterface(_ interface: NWInterface) -> Self { _with { $0.requiredInterface = interface } }
  public func requiredInterfaceType(_ type: NWInterface.InterfaceType) -> Self { _with { $0.requiredInterfaceType = type } }
  public func serviceClass(_ value: NWParameters.ServiceClass) -> Self { _with { $0.serviceClass = value } }
}

// MARK: Connections

/// The reading side of a connection, one reader at a time
public final class _Wire: @unchecked Sendable {
  let connection: NWConnection
  var isDatagram: Bool { connection.parameters.isDatagram }
  /// Whether something below keeps messages apart already
  var isMessages: Bool { isDatagram || !connection.parameters.framing.isEmpty }
  private let lock = NSLock(); private var busy = false, waiting: [CheckedContinuation<Void, Never>] = []
  init(_ connection: NWConnection) { self.connection = connection }

  func alone<T>(_ body: () async throws -> T) async throws -> T {
    await withCheckedContinuation { next in
      let isFree = lock.withLock { () -> Bool in if busy { waiting.append(next); return false }; busy = true; return true }
      if isFree { next.resume() }
    }
    defer { lock.withLock { () -> CheckedContinuation<Void, Never>? in if waiting.isEmpty { busy = false; return nil }; return waiting.removeFirst() }?.resume() }
    // A read can't be taken back, so a reader that is canceled ends the connection.
    return try await withTaskCancellationHandler { try Task.checkCancellation(); return try await body() } onCancel: { connection.cancel() }
  }
  /// nil when the other side is done
  func some(_ least: Int, _ most: Int) async throws -> Data? {
    try await withCheckedThrowingContinuation { next in
      connection.receive(minimumIncompleteLength: least, maximumLength: most) { data, _, _, error in
        if let data, !data.isEmpty { next.resume(returning: data) } else if let error { next.resume(throwing: Task<Never, Never>.isCancelled ? CancellationError() : error) } else { next.resume(returning: nil) }
      }
    }
  }
  func exactly(_ count: Int) async throws -> Data? {
    if count == 0 { return Data() }
    guard let data = try await some(count, count) else { return nil }
    guard data.count == count else { throw NWError.posix(.ECONNRESET) }
    return data
  }
  func message() async throws -> (Data, NWConnection.ContentContext?)? {
    try await withCheckedThrowingContinuation { next in
      connection.receiveMessage { data, context, _, error in
        if let error { next.resume(throwing: error) } else if data == nil && context == nil { next.resume(returning: nil) } else { next.resume(returning: (data ?? Data(), context)) }
      }
    }
  }
}

open class NetworkChannel<ApplicationProtocol: NetworkProtocolOptions>: Identifiable, @unchecked Sendable {
  public enum State: Sendable { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled }
  let stack: ApplicationProtocol, wire: _Wire
  /// Why it can't start at all
  let problem: NWError?
  let lock = NSRecursiveLock(); private var started = false, now = State.setup, onState: (@Sendable (State) -> Void)?
  init(_ stack: ApplicationProtocol, _ connection: NWConnection, _ problem: NWError?) {
    self.stack = stack; self.problem = problem; wire = _Wire(connection)
  }
  deinit { wire.connection.stateUpdateHandler = nil; wire.connection.cancel() }

  public let id = UUID().uuidString
  public var parameters: NWParameters { wire.connection.parameters }
  public var state: State { lock.withLock { now } }
  public var currentPath: NWPath? { wire.connection.currentPath }
  public var remoteEndpoint: NWEndpoint? { wire.connection.endpoint }
  public var localEndpoint: NWEndpoint? { wire.connection.currentPath?.localEndpoint }
  public var maximumDatagramSize: Int { wire.connection.maximumDatagramSize }
  public func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { wire.connection.metadata(definition: definition) }

  private func become(_ new: State) { lock.withLock { () -> (@Sendable (State) -> Void)? in now = new; return onState }?(new) }
  func watch(_ handler: @escaping @Sendable (State) -> Void) { lock.withLock { onState = handler } }
  /// The first send or receive starts it too.
  func open() throws {
    let isFirst = lock.withLock { defer { started = true }; return !started }
    if let problem { if isFirst { become(.failed(problem)) }; throw problem }
    guard isFirst else { return }
    wire.connection.stateUpdateHandler = { [weak self] state in
      let new: State = switch state {
      case .setup: .setup
      case .waiting(let error): .waiting(error)
      case .preparing: .preparing
      case .ready: .ready
      case .failed(let error): .failed(error)
      case .cancelled: .cancelled
      }
      self?.become(new)
    }
    wire.connection.start(queue: DispatchQueue(label: "NetworkConnection"))
  }
  func write(_ data: Data?, _ context: NWConnection.ContentContext = .defaultMessage, isComplete: Bool = true) async throws {
    try Task.checkCancellation(); try open()
    try await withCheckedThrowingContinuation { (next: CheckedContinuation<Void, any Error>) in
      wire.connection.send(content: data, contentContext: context, isComplete: isComplete, completion: .contentProcessed { if let error = $0 { next.resume(throwing: error) } else { next.resume() } })
    }
  }
}

extension NetworkChannel where ApplicationProtocol: StreamProtocol {
  public func send(_ content: some DataProtocol, endOfStream: Bool = false) async throws {
    try await write(Data(content), endOfStream ? .finalMessage : .defaultStreamPart, isComplete: endOfStream)
  }
  public func send(_ value: some NetworkFixedWidthInteger, endOfStream: Bool = false) async throws { try await send(_bytes(value), endOfStream: endOfStream) }
  public struct Received<Content: Sendable>: Sendable { public let content: Content, metadata: Metadata }
  public struct Metadata: Sendable { public let endOfStream: Bool }
  private func got<T: Sendable>(_ content: T?) throws -> Received<T> { guard let content else { throw NWError.posix(.ENODATA) }; return Received(content: content, metadata: Metadata(endOfStream: false)) }
  public func receive(exactly count: Int) async throws -> Received<Data> { try open(); return try got(try await wire.alone { try await wire.exactly(count) }) }
  public func receive(atLeast least: Int = 1, atMost most: Int) async throws -> Received<Data> { try open(); return try got(try await wire.alone { try await wire.some(least, most) }) }
  public func receive<T: NetworkFixedWidthInteger>(as type: T.Type) async throws -> Received<T> {
    let data = try await receive(exactly: MemoryLayout<T>.size).content; return try got(_number(data, type))
  }
}
extension NWConnection.ContentContext { static let defaultStreamPart = NWConnection.ContentContext(identifier: "stream") }

extension NetworkChannel where ApplicationProtocol: MessageProtocol {
  /// Throws ENODATA when the other side is done.
  public func receive() async throws -> (content: ApplicationProtocol.ContentType, metadata: ApplicationProtocol.Metadata) {
    guard let next = try await next() else { throw NWError.posix(.ENODATA) }; return (next.0, next.1)
  }
  fileprivate func next() async throws -> (ApplicationProtocol.ContentType, ApplicationProtocol.Metadata)? { try open(); return try await wire.alone { try await stack._receive(wire) } }
  /// Every message until the other side is done
  public var messages: Messages { Messages(channel: self) }
  public struct Messages: AsyncSequence, Sendable {
    let channel: NetworkChannel
    public typealias Element = (content: ApplicationProtocol.ContentType, metadata: ApplicationProtocol.Metadata)
    public struct AsyncIterator: AsyncIteratorProtocol {
      let channel: NetworkChannel
      public mutating func next() async throws -> Element? { try await channel.next().map { ($0.0, $0.1) } }
    }
    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(channel: channel) }
  }
}
extension NetworkChannel where ApplicationProtocol == UDP {
  public func send(_ content: some DataProtocol) async throws { try await write(Data(content)) }
}
extension NetworkChannel where ApplicationProtocol == TLV {
  public func send(_ content: some DataProtocol, type: Int, lastMessage: Bool = false) async throws {
    try await write(stack.frame(Data(content), type), lastMessage ? .finalMessage : .defaultMessage)
  }
}
extension NetworkChannel {
  public func send<Receiving, Sending, Format>(_ content: Sending) async throws where ApplicationProtocol == Coder<Receiving, Sending, Format> {
    let data = try stack.format.makeEncoder().encode(content)
    try await write(wire.isMessages ? data : _bytes(UInt32(data.count)) + data)
  }
}
extension NetworkChannel where ApplicationProtocol == WebSocket {
  private func say(_ data: Data?, _ metadata: NWProtocolWebSocket.Metadata) async throws { try await write(data, NWConnection.ContentContext(identifier: "message", metadata: [metadata])) }
  public func send(_ content: some DataProtocol) async throws { try await say(Data(content), NWProtocolWebSocket.Metadata(opcode: .binary)) }
  public func send(_ text: String) async throws { try await say(Data(text.utf8), NWProtocolWebSocket.Metadata(opcode: .text)) }
  public func ping() async throws { try await say(Data(), NWProtocolWebSocket.Metadata(opcode: .ping)) }
  public func close(code: NWProtocolWebSocket.CloseCode, reason: String? = nil) async throws {
    let metadata = NWProtocolWebSocket.Metadata(opcode: .close); metadata.closeCode = code
    try await say(reason.map { Data($0.utf8) }, metadata)
  }
}

/// What a connection can go to
public protocol Connectable: Sendable { var _endpoint: NWEndpoint { get }; var _problem: NWError? { get } }
extension Connectable { public var _problem: NWError? { nil } }

public final class NetworkConnection<ApplicationProtocol: NetworkProtocolOptions>: NetworkChannel<ApplicationProtocol>, @unchecked Sendable {
  private init(_ endpoint: NWEndpoint, _ builder: NWParametersBuilder<ApplicationProtocol>, _ known: NWError?) {
    var problem = known, parameters = NWParameters()
    do { parameters = try builder.make() } catch { problem = problem ?? (error as? NWError) ?? .posix(.EINVAL) }
    super.init(builder.stack, NWConnection(to: endpoint, using: parameters), problem)
  }
  fileprivate init(accepted: NWConnection, _ stack: ApplicationProtocol) { super.init(stack, accepted, nil) }
  public convenience init(to endpoint: NWEndpoint, using parameters: NWParametersBuilder<ApplicationProtocol>) { self.init(endpoint, parameters, nil) }
  public convenience init(to endpoint: NWEndpoint, @ProtocolStackBuilder using stack: () -> ApplicationProtocol) { self.init(endpoint, .parameters(stack), nil) }
  public convenience init(to place: some Connectable, using parameters: NWParametersBuilder<ApplicationProtocol>) { self.init(place._endpoint, parameters, place._problem) }
  public convenience init(to place: some Connectable, @ProtocolStackBuilder using stack: () -> ApplicationProtocol) { self.init(place._endpoint, .parameters(stack), place._problem) }

  @discardableResult public func start() -> Self { try? open(); return self }
  public func tryNextEndpoint() {}
  @discardableResult public func onStateUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, State) -> Void) -> Self {
    watch { [weak self] in if let self { handler(self, $0) } }; return self
  }
  @discardableResult public func onPathUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, NWPath) -> Void) -> Self {
    wire.connection.pathUpdateHandler = { [weak self] in if let self { handler(self, $0) } }; return self
  }
  @discardableResult public func onViabilityUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, Bool) -> Void) -> Self {
    wire.connection.viabilityUpdateHandler = { [weak self] in if let self { handler(self, $0) } }; return self
  }
  @discardableResult public func onBetterPathUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, Bool) -> Void) -> Self {
    wire.connection.betterPathUpdateHandler = { [weak self] in if let self { handler(self, $0) } }; return self
  }
}

// MARK: Listeners

public protocol ListenerProvider: Sendable { var service: NWListener.Service? { get }; var _problem: NWError? { get } }
extension ListenerProvider { public var _problem: NWError? { nil } }
public struct BonjourListenerProvider: ListenerProvider {
  public let service: NWListener.Service?
  public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) {
    service = txtRecord.map { NWListener.Service(name: name, type: type, domain: domain, txtRecord: $0) } ?? NWListener.Service(name: name, type: type, domain: domain)
  }
}
extension ListenerProvider where Self == BonjourListenerProvider {
  public static func bonjour(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) -> BonjourListenerProvider { .init(name: name, type: type, domain: domain, txtRecord: txtRecord) }
}

public final class NetworkListener<ApplicationProtocol: NetworkProtocolOptions>: @unchecked Sendable {
  public enum State: Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
  public typealias ServiceRegistrationChange = NWListener.ServiceRegistrationChange
  private let stack: ApplicationProtocol, listener: NWListener, problem: NWError?
  private let lock = NSLock(); private var onState: (@Sendable (State) -> Void)?
  private init(_ builder: NWParametersBuilder<ApplicationProtocol>, _ service: NWListener.Service?, _ problem: NWError?) throws {
    let parameters = try builder.make()
    stack = builder.stack; self.problem = problem; listener = try NWListener(using: parameters, on: parameters.wantedPort ?? .any); listener.service = service
  }
  public convenience init(using parameters: NWParametersBuilder<ApplicationProtocol>) throws { try self.init(parameters, nil, nil) }
  public convenience init(@ProtocolStackBuilder using stack: () -> ApplicationProtocol) throws { try self.init(.parameters(stack), nil, nil) }
  public convenience init(for provider: some ListenerProvider, using parameters: NWParametersBuilder<ApplicationProtocol>) throws { try self.init(parameters, provider.service, provider._problem) }
  public convenience init(for provider: some ListenerProvider, @ProtocolStackBuilder using stack: () -> ApplicationProtocol) throws { try self.init(.parameters(stack), provider.service, provider._problem) }

  public var port: NWEndpoint.Port? { listener.port }
  public var service: NWListener.Service? { get { listener.service } set { listener.service = newValue } }
  public var newConnectionLimit: Int { get { listener.newConnectionLimit } set { listener.newConnectionLimit = newValue } }
  @discardableResult public func newConnectionLimit(_ limit: Int) -> Self { listener.newConnectionLimit = limit; return self }
  @discardableResult public func onStateUpdate(_ handler: @escaping @Sendable (NetworkListener<ApplicationProtocol>, State) -> Void) -> Self {
    lock.withLock { onState = { [weak self] in if let self { handler(self, $0) } } }; return self
  }
  @discardableResult public func onServiceRegistrationUpdate(_ handler: @escaping @Sendable (NetworkListener<ApplicationProtocol>, ServiceRegistrationChange) -> Void) -> Self {
    listener.serviceRegistrationUpdateHandler = { [weak self] in if let self { handler(self, $0) } }; return self
  }
  private func become(_ new: State) { lock.withLock { onState }?(new) }

  /// Listens until its task is canceled, or the listener fails. Each connection has a task of its own, and ends with it.
  public func run(_ handler: @escaping (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws {
    nonisolated(unsafe) let handler = handler
    if let problem { become(.failed(problem)); throw problem }
    let (accepted, more) = AsyncThrowingStream<NWConnection, any Error>.makeStream()
    listener.newConnectionHandler = { more.yield($0) }
    listener.stateUpdateHandler = { [weak self] state in
      switch state {
      case .setup: self?.become(.setup)
      case .waiting(let error): self?.become(.waiting(error))
      case .ready: self?.become(.ready)
      case .failed(let error): self?.become(.failed(error)); more.finish(throwing: error)
      case .cancelled: self?.become(.cancelled); more.finish()
      }
    }
    defer { listener.cancel() }
    listener.start(queue: DispatchQueue(label: "NetworkListener"))
    try await withThrowingTaskGroup(of: Void.self) { [stack] group in
      for try await one in accepted {
        // What goes wrong in one connection isn't the listener's end.
        group.addTask { let connection = NetworkConnection(accepted: one, stack).start(); try? await handler(connection); withExtendedLifetime(connection) {} }
      }
      group.cancelAll()
    }
    try Task.checkCancellation()
  }
}

// MARK: Browsers

public protocol BrowserProvider: Sendable {
  associatedtype Endpoint: Sendable
  /// Everything found, again after each change
  func _browse(_ state: @escaping @Sendable (NWBrowser.State) -> Void) -> AsyncThrowingStream<[Endpoint], any Error>
}
public struct Bonjour: BrowserProvider {
  let type: String, domain: String?, withRecord: Bool
  public struct Endpoint: Connectable, Hashable, Identifiable {
    public let result: NWBrowser.Result
    public var nwEndpoint: NWEndpoint { result.endpoint }
    public var _endpoint: NWEndpoint { result.endpoint }
    private var parts: (name: String, type: String, domain: String) { if case .service(let name, let type, let domain, _) = result.endpoint { (name, type, domain) } else { ("", "", "") } }
    public var name: String { parts.name }
    public var type: String { parts.type }
    public var domain: String { parts.domain }
    public var id: String { "\(name).\(type)\(domain)" }
    public var txtRecord: NWTXTRecord { if case .bonjour(let record) = result.metadata { record } else { NWTXTRecord([:] as [String: String]) } }
  }
  public func _browse(_ state: @escaping @Sendable (NWBrowser.State) -> Void) -> AsyncThrowingStream<[Endpoint], any Error> {
    let browser = NWBrowser(for: withRecord ? .bonjourWithTXTRecord(type: type, domain: domain) : .bonjour(type: type, domain: domain), using: .tcp)
    let (stream, more) = AsyncThrowingStream<[Endpoint], any Error>.makeStream()
    browser.browseResultsChangedHandler = { all, _ in more.yield(all.map(Endpoint.init(result:)).sorted { $0.id < $1.id }) }
    browser.stateUpdateHandler = { state($0); if case .failed(let error) = $0 { more.finish(throwing: error) }; if case .cancelled = $0 { more.finish() } }
    more.onTermination = { _ in browser.cancel() }
    browser.start(queue: DispatchQueue(label: "NetworkBrowser"))
    return stream
  }
}
extension BrowserProvider where Self == Bonjour {
  public static func bonjour(_ type: String, domain: String? = nil, includeTxtRecord: Bool = false) -> Bonjour { Bonjour(type: type, domain: domain, withRecord: includeTxtRecord) }
}

public final class NetworkBrowser<Provider: BrowserProvider>: @unchecked Sendable {
  public typealias State = NWBrowser.State
  public enum RunResult<Value> { case `continue`, finish(Value) }
  private let provider: Provider, lock = NSLock(); private var onState: (@Sendable (State) -> Void)?
  public init(for provider: Provider) { self.provider = provider }
  @discardableResult public func onStateUpdate(_ handler: @escaping @Sendable (NetworkBrowser<Provider>, State) -> Void) -> Self {
    lock.withLock { onState = { [weak self] in if let self { handler(self, $0) } } }; return self
  }
  /// Calls the handler with all that is there, after each change, until it returns `.finish`.
  public func run<Value>(_ handler: ([Provider.Endpoint]) async throws -> RunResult<Value>) async throws -> Value {
    for try await found in provider._browse({ [weak self] state in self.flatMap { it in it.lock.withLock { it.onState } }?(state) }) {
      if case .finish(let value) = try await handler(found) { return value }
    }
    throw CancellationError()
  }
}
