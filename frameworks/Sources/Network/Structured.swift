import Dispatch
import Foundation
import FoundationAdditions
import Security

// NetworkConnection, NetworkListener and NetworkBrowser: the newer way to use the network, with async calls. They stand on NWConnection, NWListener and NWBrowser.

public protocol Connectable { var _endpoint: NWEndpoint { get } }
extension NWEndpoint: Connectable { public var _endpoint: NWEndpoint { self } }

/// Hands out what arrives to the tasks that wait for it, in the order in which they asked. A task that is cancelled loses nothing for the next one.
private final class Inbox: @unchecked Sendable {
    private struct Waiter { let id: Int, attempt: () -> (() -> Void)?, stop: (any Error) -> Void }
    private let lock = NSLock(), base: NWConnection, isStream: Bool
    // Guarded by the lock
    private var waiters: [Waiter] = [], last = 0, isAsking = false
    fileprivate var buffer = Data(), messages: [(data: Data, context: NWConnection.ContentContext?)] = [], half = Data(), context: NWConnection.ContentContext?
    fileprivate var isOver = false, error: NWError?

    init(_ base: NWConnection, isStream: Bool) { self.base = base; self.isStream = isStream }

    /// `want` runs with the lock held, until it gives something or throws.
    func wait<T>(_ want: @escaping (Inbox) throws -> T?) async throws -> T {
        let id = lock.withLock { last += 1; return last }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (done: CheckedContinuation<Handed<T>, any Error>) in
                lock.lock()
                if Task.isCancelled { lock.unlock(); return done.resume(throwing: CancellationError()) }
                waiters.append(Waiter(id: id, attempt: { [unowned self] in
                    do { return try want(self).map { it in let it = Handed(it); return { done.resume(returning: it) } } } catch { return { done.resume(throwing: error) } }
                }, stop: { done.resume(throwing: $0) }))
                serve()
            }.it
        } onCancel: {
            lock.lock()
            let at = waiters.firstIndex { $0.id == id }, gone = at.map { waiters.remove(at: $0) }
            serve()
            gone?.stop(CancellationError())
        }
    }
    /// Called with the lock held, and gives it back
    private func serve() {
        var ready: [() -> Void] = []
        while let done = waiters.first?.attempt() { waiters.removeFirst(); ready.append(done) }
        let asks = !waiters.isEmpty && !isAsking && !isOver
        if asks { isAsking = true }
        lock.unlock()
        for done in ready { done() }
        guard asks else { return }
        let took: NWConnection.Receiver = { [weak self] data, context, isComplete, error in self?.take(data, context, isComplete, error) }
        if isStream { base.receive(minimumIncompleteLength: 1, maximumLength: 65536, completion: took) } else { base.receiveMessage(completion: took) }
    }
    private func take(_ data: Data?, _ context: NWConnection.ContentContext?, _ isComplete: Bool, _ error: NWError?) {
        lock.lock(); isAsking = false
        if let error { isOver = true; self.error = error }
        else if isStream { buffer.append(data ?? Data()); self.context = context; if isComplete { isOver = true } }
        else if let context, context !== NWConnection.ContentContext.finalMessage || data != nil { messages.append((data ?? Data(), context)) }
        else { isOver = true }
        serve()
    }
}
private struct Handed<T>: @unchecked Sendable { let it: T; init(_ it: T) { self.it = it } }

private func number(_ data: Data) -> Int { data.reduce(0) { $0 << 8 | Int($1) } }
private func bigEndian(_ value: Int, _ size: Int) -> Data { Data((0..<size).reversed().map { $0 < 8 ? UInt8(truncatingIfNeeded: value >> ($0 * 8)) : 0 }) }

public class NetworkChannel<ApplicationProtocol: NetworkProtocolOptions>: Hashable, Identifiable, CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), preparing, ready, failed(NWError), cancelled }
    public typealias Message = ApplicationProtocol.Message<Data>

    public let id = UUID().uuidString
    let base: NWConnection, stack: _NetworkStack
    private let inbox: Inbox, begun = NSLock()
    private var isBegun = false

    init(_ base: NWConnection, _ stack: _NetworkStack) { self.base = base; self.stack = stack; inbox = Inbox(base, isStream: !stack.hasMessages) }
    deinit { base.cancel() }

    public static func == (a: NetworkChannel, b: NetworkChannel) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    public var debugDescription: String { base.debugDescription }
    public var parameters: NWParameters { base.parameters }
    public var maximumDatagramSize: Int { base.maximumDatagramSize }
    public var state: State { stack.needsQUIC ? .failed(.posix(.EPROTONOSUPPORT)) : state(base.state) }
    func state(_ state: NWConnection.State) -> State {
        switch state { case .setup: .setup; case .waiting(let e): .waiting(e); case .preparing: .preparing; case .ready: .ready; case .failed(let e): .failed(e); case .cancelled: .cancelled }
    }
    public func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { base.metadata(definition: definition) }

    /// The first thing that a connection is asked to do starts it.
    func begin() throws {
        if stack.needsQUIC { throw NWError.posix(.EPROTONOSUPPORT) }
        guard begun.withLock({ defer { isBegun = true }; return !isBegun }) else { return }
        base.start(queue: DispatchQueue(label: "Network.connection"))
    }
    public func establishmentReport() async throws -> NWConnection.EstablishmentReport {
        try begin()
        return try await withCheckedThrowingContinuation { done in
            base.requestEstablishmentReport(queue: .global()) { report in let it = Handed(report); if let report = it.it { done.resume(returning: report) } else { done.resume(throwing: NWError.posix(.ENOTCONN)) } }
        }
    }
    public func dataTransferReport() async throws -> NWConnection.DataTransferReport {
        try begin()
        return await withCheckedContinuation { done in base.startDataTransferReport().collect(queue: .global()) { done.resume(returning: $0) } }
    }

    // MARK: Sending

    private func context(_ metadata: [NWProtocolMetadata], isFinal: Bool) -> NWConnection.ContentContext {
        metadata.isEmpty ? (isFinal ? .finalMessage : .defaultMessage) : .init(identifier: "message", isFinal: isFinal, metadata: metadata)
    }
    fileprivate func pack(_ data: Data, type: Int) -> Data {
        stack.frames.reversed().enumerated().reduce(data) { data, frame in bigEndian(frame.offset == 0 ? type : 0, frame.element.type) + bigEndian(data.count, frame.element.length) + data }
    }
    fileprivate func put(_ data: Data, _ metadata: [NWProtocolMetadata], type: Int = 0, isFinal: Bool = false, isComplete: Bool = true) async throws {
        try begin(); try Task.checkCancellation()
        let data = pack(data, type: type), context = context(marked(metadata), isFinal: isFinal)
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            base.send(content: data, contentContext: context, isComplete: isComplete, completion: .contentProcessed { error in if let error { done.resume(throwing: error) } else { done.resume() } })
        }
    }
    fileprivate func post(_ data: Data, _ metadata: [NWProtocolMetadata], type: Int = 0, isFinal: Bool = false, isComplete: Bool = true) {
        guard (try? begin()) != nil else { return }
        base.send(content: pack(data, type: type), contentContext: context(marked(metadata), isFinal: isFinal), isComplete: isComplete, completion: .idempotent)
    }
    /// A web socket wants to know what a message is.
    private func marked(_ metadata: [NWProtocolMetadata]) -> [NWProtocolMetadata] {
        stack.layers.contains { $0 is NWProtocolWebSocket.Options } && !metadata.contains { $0 is NWProtocolWebSocket.Metadata } ? metadata + [NWProtocolWebSocket.Metadata(opcode: .binary)] : metadata
    }

    // MARK: Receiving

    /// What came belongs to a message. What the connection agreed on, as for TLS, is the same for all of them.
    fileprivate func known(_ context: NWConnection.ContentContext?) -> NWConnection.ContentContext? {
        guard ApplicationProtocol.Metadata.self == NWProtocolTLS.Metadata.self, let agreed = base.metadata(definition: NWProtocolTLS.definition) else { return context }
        return .init(identifier: context?.identifier ?? "", metadata: (context?.protocolMetadata ?? []) + [agreed])
    }
    fileprivate func bytes(_ least: Int, _ most: Int, exactly: Bool = false) async throws -> ApplicationProtocol.Message<Data> {
        try begin()
        let (data, context) = try await inbox.wait { inbox -> (Data, NWConnection.ContentContext?)? in
            if inbox.buffer.count >= least || inbox.isOver && !inbox.buffer.isEmpty && !exactly {
                let part = Data(inbox.buffer.prefix(most)); inbox.buffer = Data(inbox.buffer.dropFirst(part.count))
                return (part, inbox.context)
            }
            if inbox.isOver { throw inbox.error ?? .posix(.ENODATA) }
            return nil
        }
        return (data, ApplicationProtocol._metadata(known(context), type: 0))
    }
    /// The next message with what the frames around it said, or nil once the other side is done
    fileprivate func next() async throws -> (data: Data, type: Int, context: NWConnection.ContentContext?)? {
        try begin()
        let frames = stack.frames, isStream = !stack.hasMessages
        return try await inbox.wait { inbox -> (Data, Int, NWConnection.ContentContext?)?? in
            var data: Data, type = 0, context: NWConnection.ContentContext?, rest = frames[...]
            if isStream {
                guard let frame = rest.popFirst() else { throw NWError.posix(.EINVAL) }
                guard let (found, kind, size) = try unpack(inbox.buffer, frame) else {
                    if inbox.isOver { if let error = inbox.error { throw error }; if inbox.buffer.isEmpty { return .some(nil) }; throw NWError.posix(.ECONNRESET) }
                    return nil
                }
                inbox.buffer = Data(inbox.buffer.dropFirst(size)); data = found; type = kind; context = inbox.context
            } else {
                guard !inbox.messages.isEmpty else { if inbox.isOver { if let error = inbox.error { throw error }; return .some(nil) }; return nil }
                (data, context) = inbox.messages.removeFirst()
            }
            while let frame = rest.popFirst() {
                guard let (found, kind, _) = try unpack(data, frame) else { throw NWError.posix(.EBADMSG) }
                data = found; type = kind
            }
            return .some((data, type, context))
        }
    }
    fileprivate func message() async throws -> (data: Data, type: Int, context: NWConnection.ContentContext?) {
        guard let it = try await next() else { throw NWError.posix(.ENODATA) }
        return it
    }
}
private func unpack(_ data: Data, _ frame: _NetworkStack.Frame) throws -> (Data, Int, Int)? {
    let head = frame.type + frame.length
    guard data.count >= head else { return nil }
    let start = data.startIndex, type = number(data[start..<start + frame.type]), length = number(data[start + frame.type..<start + head])
    guard length >= 0, length < .max - head else { throw NWError.posix(.EMSGSIZE) }
    guard data.count >= head + length else { return nil }
    return (Data(data[start + head..<start + head + length]), type, head + length)
}

public protocol NetworkFixedWidthInteger: FixedWidthInteger {}
extension Int8: NetworkFixedWidthInteger {}
extension Int16: NetworkFixedWidthInteger {}
extension Int32: NetworkFixedWidthInteger {}
extension Int64: NetworkFixedWidthInteger {}
extension UInt8: NetworkFixedWidthInteger {}
extension UInt16: NetworkFixedWidthInteger {}
extension UInt32: NetworkFixedWidthInteger {}
extension UInt64: NetworkFixedWidthInteger {}
private func data(_ value: some FixedWidthInteger) -> Data { withUnsafeBytes(of: value.bigEndian) { Data($0) } }

extension NetworkChannel where ApplicationProtocol: StreamProtocol {
    public func send<Content: DataProtocol>(_ content: Content, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), metadata(), isFinal: endOfStream) }
    public func send<Value: NetworkFixedWidthInteger>(_ value: Value, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(data(value), metadata(), isFinal: endOfStream) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) { post(Data(content), metadata(), isFinal: endOfStream) }
    public func sendIdempotent<Value: NetworkFixedWidthInteger>(_ value: Value, endOfStream: Bool = false, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) { post(data(value), metadata(), isFinal: endOfStream) }
    /// What there is, once it is at least so much. At the end of the stream it can be less, and after that this throws.
    public func receive(atLeast: Int = 1, atMost: Int) async throws -> ApplicationProtocol.Message<Data> { try await bytes(atLeast, atMost) }
    public func receive(exactly count: Int) async throws -> ApplicationProtocol.Message<Data> { try await bytes(count, count, exactly: true) }
    /// A number in network byte order
    public func receive<Value: NetworkFixedWidthInteger>(as type: Value.Type) async throws -> ApplicationProtocol.Message<Value> {
        let it = try await bytes(Value.bitWidth / 8, Value.bitWidth / 8, exactly: true)
        return (it.content.reduce(0) { Value.bitWidth == 8 ? Value(truncatingIfNeeded: $1) : $0 << 8 | Value(truncatingIfNeeded: $1) }, it.metadata)
    }
}
extension NetworkChannel where ApplicationProtocol: MessageProtocol {
    /// The messages until the other side is done
    public var messages: AsyncThrowingStream<ApplicationProtocol.Message<ApplicationProtocol.ContentType>, any Error> {
        AsyncThrowingStream { [self] in
            guard let it = try await next() else { return nil }
            return (try ApplicationProtocol._content(it.data), ApplicationProtocol._metadata(known(it.context), type: it.type))
        }
    }
    fileprivate func received() async throws -> ApplicationProtocol.Message<ApplicationProtocol.ContentType> {
        let it = try await message()
        return (try ApplicationProtocol._content(it.data), ApplicationProtocol._metadata(known(it.context), type: it.type))
    }
    public func receive() async throws -> ApplicationProtocol.Message<ApplicationProtocol.ContentType> { try await received() }
}
extension NetworkChannel where ApplicationProtocol: DatagramProtocol {
    public func send<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), metadata()) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) { post(Data(content), metadata()) }
}
extension NetworkChannel where ApplicationProtocol == TLV {
    public func send<Content: DataProtocol>(_ content: Content, type: Int, lastMessage: Bool = false, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), metadata(), type: type, isFinal: lastMessage) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, type: Int, lastMessage: Bool = false, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) { post(Data(content), metadata(), type: type, isFinal: lastMessage) }
}
extension NetworkChannel {
    public func send<Sending, Receiving, CoderType>(_ value: Sending, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws where ApplicationProtocol == Coder<Sending, Receiving, CoderType> {
        try await put(CoderType().makeEncoder().encode(value), metadata())
    }
    public func send<T: FramerProtocol>(_ content: Data, lastMessage: Bool = false, metadata: NWProtocolFramer.Message? = nil, @ProtocolMetadataBuilder other: () -> [NWProtocolMetadata] = { [] }) async throws where ApplicationProtocol == Framer<T> {
        try await put(content, [metadata ?? NWProtocolFramer.Message(definition: T.definition)] + other(), isFinal: lastMessage)
    }
}
extension NetworkChannel where ApplicationProtocol == WebSocket {
    private func mark(_ opcode: NWProtocolWebSocket.Opcode) -> NWProtocolWebSocket.Metadata { .init(opcode: opcode) }
    public func send<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(content), metadata()) }
    public func send(_ text: String, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(Data(text.utf8), metadata() + [mark(.text)]) }
    public func sendIdempotent<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) { post(Data(content), metadata()) }
    public func sendIdempotent(_ text: String, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) { post(Data(text.utf8), metadata() + [mark(.text)]) }
    /// A message in parts. The closure gets a function that sends the next part and says whether it is the last.
    public func startSend<Content: DataProtocol>(_ content: Content, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }, handler: ((Content, Bool) async throws -> Void) async throws -> Void) async throws {
        var all = Data(content)
        let metadata = metadata()
        try await handler { part, isLast in all.append(contentsOf: part); if isLast { try await self.put(all, metadata) } }
    }
    public func startSend(_ text: String, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }, handler: ((String, Bool) async throws -> Void) async throws -> Void) async throws {
        var all = text
        let metadata = metadata()
        try await handler { part, isLast in all += part; if isLast { try await self.put(Data(all.utf8), metadata + [self.mark(.text)]) } }
    }
    /// Returns when the other side has answered.
    public func ping<Content: DataProtocol>(_ content: Content? = Data?.none, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws {
        try begin()
        let ping = mark(.ping), data = content.map { Data($0) }
        try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
            ping.setPongHandler(.global()) { error in if let error { done.resume(throwing: error) } else { done.resume() } }
            base.send(content: data, contentContext: .init(identifier: "ping", metadata: [ping]), completion: .idempotent)
        }
    }
    public func pong<Content: DataProtocol>(_ content: Content? = Data?.none, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws { try await put(content.map { Data($0) } ?? Data(), metadata() + [mark(.pong)]) }
    public func close(code: NWProtocolWebSocket.CloseCode = .protocolCode(.normalClosure), reason: String? = nil, @ProtocolMetadataBuilder metadata: () -> [NWProtocolMetadata] = { [] }) async throws {
        let close = mark(.close); close.closeCode = code
        try await put(Data((reason ?? "").utf8), metadata() + [close])
    }
}

public final class NetworkConnection<ApplicationProtocol: NetworkProtocolOptions>: NetworkChannel<ApplicationProtocol>, @unchecked Sendable {
    public convenience init(to endpoint: NWEndpoint, using parameters: NWParametersBuilder<ApplicationProtocol>) { self.init(NWConnection(to: endpoint, using: parameters.parameters), parameters.stack) }
    public convenience init(to endpoint: any Connectable, using parameters: NWParametersBuilder<ApplicationProtocol>) { self.init(to: endpoint._endpoint, using: parameters) }
    public convenience init(to endpoint: NWEndpoint, @ProtocolStackBuilder<ApplicationProtocol> using stack: () -> ApplicationProtocol) { self.init(to: endpoint, using: NWParametersBuilder(stack())) }
    public convenience init(to endpoint: any Connectable, @ProtocolStackBuilder<ApplicationProtocol> using stack: () -> ApplicationProtocol) { self.init(to: endpoint._endpoint, using: NWParametersBuilder(stack())) }

    @discardableResult public func start() -> Self { try? begin(); return self }
    public func tryNextEndpoint() { base.cancelCurrentEndpoint() }
    public var currentPath: NWPath? { base.currentPath }
    public var localEndpoint: NWEndpoint? { base.currentPath?.localEndpoint }
    public var remoteEndpoint: NWEndpoint? { base.currentPath?.remoteEndpoint ?? base.endpoint }
    public var negotiatedALPN: String? { (base.metadata(definition: NWProtocolTLS.definition) as? NWProtocolTLS.Metadata)?.securityProtocolMetadata.chosen.map { String(cString: $0) } }

    @discardableResult public func onStateUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, State) -> Void) -> Self {
        if stack.needsQUIC { DispatchQueue.global().async { [self] in handler(self, state) } }
        base.stateUpdateHandler = { [weak self] state in if let self { handler(self, self.state(state)) } }
        return self
    }
    @discardableResult public func onPathUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, NWPath) -> Void) -> Self {
        base.pathUpdateHandler = { [weak self] path in if let self { handler(self, path) } }; return self
    }
    @discardableResult public func onViabilityUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, Bool) -> Void) -> Self {
        base.viabilityUpdateHandler = { [weak self] isViable in if let self { handler(self, isViable) } }; return self
    }
    @discardableResult public func onBetterPathUpdate(_ handler: @escaping @Sendable (NetworkConnection<ApplicationProtocol>, Bool) -> Void) -> Self {
        base.betterPathUpdateHandler = { [weak self] isBetter in if let self { handler(self, isBetter) } }; return self
    }
}

// MARK: QUIC's streams

extension QUIC {
    public final class Stream<StreamProtocol: NetworkProtocolOptions>: NetworkChannel<StreamProtocol>, @unchecked Sendable {
        public let directionality = QUICStream.Directionality.bidirectional, initiator = QUICStream.Initiator.client
        public var streamID: UInt64 { 0 }
        public var streamApplicationErrorCode: UInt64 { get { 0 } set {} }
    }
    public final class Datagrams<DatagramProtocol: NetworkProtocolOptions>: NetworkChannel<DatagramProtocol>, @unchecked Sendable {}
}
extension NetworkConnection where ApplicationProtocol == QUIC {
    public func openStream(directionality: QUICStream.Directionality = .bidirectional) async throws -> QUIC.Stream<QUICStream> { throw NWError.posix(.EPROTONOSUPPORT) }
    public func openStream<New: NetworkProtocolOptions>(directionality: QUICStream.Directionality = .bidirectional, _ stack: (QUICStream) -> New) async throws -> QUIC.Stream<New> { throw NWError.posix(.EPROTONOSUPPORT) }
    public func inboundStreams(_ handler: @escaping @Sendable (QUIC.Stream<QUICStream>) async throws -> Void) async throws { throw NWError.posix(.EPROTONOSUPPORT) }
    public func inboundStreams<New: NetworkProtocolOptions>(prepending: @escaping (QUICStream) -> New, _ handler: @escaping @Sendable (QUIC.Stream<New>) async throws -> Void) async throws { throw NWError.posix(.EPROTONOSUPPORT) }
    public var datagrams: QUIC.Datagrams<QUICDatagram> { .init(base, stack) }
    public var keepalive: NWProtocolQUIC.Metadata.KeepAliveBehavior { get { .off } set {} }
    public var applicationError: NWProtocolQUIC.ApplicationError { get { .init(code: 0, reason: "") } set {} }
    public var remoteIdleTimeout: Int { 0 }
    public var remoteMaxStreamsBidirectional: Int { 0 }
    public var remoteMaxStreamsUnidirectional: Int { 0 }
    public var usableDatagramFrameSize: Int { 0 }
}

// MARK: Listener

/// `_problem` is why this can't work in the simulator, for example because it has no such radio. Then `run` fails with it.
public protocol ListenerProvider { var service: NWListener.Service { get }; var _problem: NWError? { get } }
extension ListenerProvider { public var _problem: NWError? { nil } }
public struct BonjourListenerProvider: ListenerProvider, Sendable {
    public let service: NWListener.Service
    public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) { service = .init(name: name, type: type, domain: domain, txtRecord: txtRecord?.data) }
}
extension ListenerProvider where Self == BonjourListenerProvider {
    public static func bonjour(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) -> BonjourListenerProvider { .init(name: name, type: type, domain: domain, txtRecord: txtRecord) }
}

public final class NetworkListener<ApplicationProtocol: NetworkProtocolOptions>: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, waiting(NWError), ready, failed(NWError), cancelled }
    public enum ServiceRegistrationChange: Sendable { case add(NWEndpoint), remove(NWEndpoint) }
    public typealias StateUpdateHandler = @Sendable (NetworkListener<ApplicationProtocol>, State) -> Void
    public typealias ServiceRegistrationUpdateHandler = @Sendable (NetworkListener<ApplicationProtocol>, ServiceRegistrationChange) -> Void
    private let base: NWListener, stack: _NetworkStack, lock = NSLock(), problem: NWError?
    private var onState: StateUpdateHandler?, isRunning = false

    public convenience init(for provider: (any ListenerProvider)? = nil, @ProtocolStackBuilder<ApplicationProtocol> using stack: () -> ApplicationProtocol) throws { try self.init(for: provider, using: NWParametersBuilder(stack())) }
    public init(for provider: (any ListenerProvider)? = nil, using parameters: NWParametersBuilder<ApplicationProtocol>) throws {
        stack = parameters.stack
        if stack.needsQUIC { throw NWError.posix(.EPROTONOSUPPORT) }
        base = try NWListener(using: parameters.parameters, on: .any)
        problem = provider?._problem
        if problem == nil { base.service = provider?.service }
    }
    deinit { base.cancel() }
    public var debugDescription: String { base.debugDescription }
    public var port: NWEndpoint.Port? { base.port }
    public var service: NWListener.Service? { get { base.service } set { base.service = newValue } }
    public var newConnectionLimit: Int { get { base.newConnectionLimit } set { base.newConnectionLimit = newValue } }
    public func newConnectionLimit(_ limit: Int) -> Self { newConnectionLimit = limit; return self }
    @discardableResult public func onStateUpdate(_ handler: @escaping StateUpdateHandler) -> Self { lock.withLock { onState = handler }; return self }
    @discardableResult public func onServiceRegistrationUpdate(_ handler: @escaping ServiceRegistrationUpdateHandler) -> Self {
        base.serviceRegistrationUpdateHandler = { [weak self] change in
            guard let self else { return }
            switch change { case .add(let place): handler(self, .add(place)); case .remove(let place): handler(self, .remove(place)) }
        }
        return self
    }
    private func tell(_ state: NWListener.State) -> State {
        let new: State = switch state { case .setup: .setup; case .waiting(let e): .waiting(e); case .ready: .ready; case .failed(let e): .failed(e); case .cancelled: .cancelled }
        lock.withLock { self.onState }?(self, new)
        return new
    }
    /// Runs until its task is cancelled or the listener fails. Each connection gets a task of its own and is closed when that ends. An error in one doesn't end the others.
    public func run(@_inheritActorContext _ handler: @escaping @isolated(any) @Sendable (NetworkConnection<ApplicationProtocol>) async throws -> Void) async throws {
        guard lock.withLock({ defer { isRunning = true }; return !isRunning }) else { throw NWError.posix(.EALREADY) }
        if let problem { _ = tell(.failed(problem)); throw problem }
        let (accepted, more) = AsyncThrowingStream<NWConnection, any Error>.makeStream()
        base.newConnectionHandler = { more.yield($0) }
        base.stateUpdateHandler = { [weak self] state in
            switch self?.tell(state) { case .failed(let error)?: more.finish(throwing: error); case .cancelled?, nil: more.finish(); default: break }
        }
        more.onTermination = { [base] _ in base.cancel() }
        base.start(queue: DispatchQueue(label: "Network.listener"))
        let stack = stack
        var failure: (any Error)?
        do {
            try await withThrowingDiscardingTaskGroup { group in
                for try await new in accepted { group.addTask { try? await handler(NetworkConnection(new, stack)) } }
            }
        } catch { failure = error }
        await base.end()  // whoever runs the next listener can have the same port
        if let failure { throw failure }
        try Task.checkCancellation()
    }
}

// MARK: Browser

public protocol BrowserProvider: Sendable {
    associatedtype Endpoint: Connectable
    var _descriptor: NWBrowser.Descriptor { get }
    func _found(_ result: NWBrowser.Result) -> Endpoint?
    var _problem: NWError? { get }
}
extension BrowserProvider { public var _problem: NWError? { nil } }
public struct Bonjour: BrowserProvider {
    public struct Endpoint: Connectable, Hashable, Identifiable, Sendable {
        public let name: String, type: String, domain: String, result: NWBrowser.Result
        public var nwEndpoint: NWEndpoint { result.endpoint }
        public var _endpoint: NWEndpoint { result.endpoint }
        public var txtRecord: NWTXTRecord { if case .bonjour(let record) = result.metadata { record } else { NWTXTRecord([:] as [String: String]) } }
        public var id: String { "\(name).\(type).\(domain)" }
    }
    let type: String, domain: String?, includesText: Bool
    public var _descriptor: NWBrowser.Descriptor { includesText ? .bonjourWithTXTRecord(type: type, domain: domain) : .bonjour(type: type, domain: domain) }
    public func _found(_ result: NWBrowser.Result) -> Endpoint? {
        guard case .service(let name, let type, let domain, _) = result.endpoint else { return nil }
        return Endpoint(name: name, type: type, domain: domain, result: result)
    }
}
extension BrowserProvider where Self == Bonjour {
    public static func bonjour(_ type: String, domain: String? = nil, includeTxtRecord: Bool = false) -> Bonjour { Bonjour(type: type, domain: domain, includesText: includeTxtRecord) }
}
public struct UnexpectedEndpointType: Error, Sendable { public let endpoint: NWEndpoint; public init(endpoint: NWEndpoint) { self.endpoint = endpoint } }

public final class NetworkBrowser<Provider: BrowserProvider>: CustomDebugStringConvertible, @unchecked Sendable {
    public enum State: Equatable, Sendable { case setup, ready, failed(NWError), cancelled, waiting(NWError) }
    public enum RunResult<T> { case `continue`, finish(T) }
    public typealias StateUpdateHandler = @Sendable (NetworkBrowser<Provider>, State) -> Void
    private let provider: Provider, base: NWBrowser, lock = NSLock()
    private var onState: StateUpdateHandler?
    public init(for provider: Provider, using parameters: NWParameters? = nil) { self.provider = provider; base = NWBrowser(for: provider._descriptor, using: parameters ?? NWParameters()) }
    deinit { base.cancel() }
    public var debugDescription: String { base.debugDescription }
    @discardableResult public func onStateUpdate(_ handler: @escaping StateUpdateHandler) -> Self { lock.withLock { onState = handler }; return self }
    /// Tells the closure about everything that is there, each time that changes, until the closure is content.
    public func run<Return>(isolation: isolated (any Actor)? = #isolation, _ handler: ([Provider.Endpoint]) async throws -> RunResult<Return>) async throws -> Return {
        if let problem = provider._problem { lock.withLock { onState }?(self, .failed(problem)); throw problem }
        let (found, more) = AsyncThrowingStream<[NWBrowser.Result], any Error>.makeStream(bufferingPolicy: .bufferingNewest(1))
        base.browseResultsChangedHandler = { results, _ in more.yield(Array(results)) }
        base.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            let new: State = switch state { case .setup: .setup; case .ready: .ready; case .failed(let e): .failed(e); case .cancelled: .cancelled; case .waiting(let e): .waiting(e) }
            lock.withLock { self.onState }?(self, new)
            if case .failed(let error) = state { more.finish(throwing: error) }
        }
        more.onTermination = { [base] _ in base.cancel() }
        base.start(queue: DispatchQueue(label: "Network.browser"))
        defer { base.cancel() }
        for try await results in found {
            if case .finish(let it) = try await handler(results.compactMap(provider._found).sorted { "\($0._endpoint)" < "\($1._endpoint)" }) { return it }
        }
        throw CancellationError()
    }
    public func run(isolation: isolated (any Actor)? = #isolation, _ handler: ([Provider.Endpoint]) async throws -> Void) async throws {
        let _: Never = try await run { try await handler($0); return .continue }
    }
}
