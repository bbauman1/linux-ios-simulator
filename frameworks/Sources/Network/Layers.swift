import Dispatch
import Foundation

// Protocols between the app and the stream: web sockets, and framers that the app writes. All of it runs on the connection's queue.

typealias Context = NWConnection.ContentContext

/// `above` is closer to the app. Without one, the connection itself takes what arrives; without `below`, it sends what goes out.
class Layer: @unchecked Sendable {
    weak var connection: NWConnection?
    var above: Layer?
    weak var below: Layer?
    private(set) var isReady = false
    /// What is below works now.
    func start() {}
    func input(_ data: Data) {}
    func inputEnded() { if let above { above.inputEnded() } }
    func output(_ data: Data, _ context: Context, _ isComplete: Bool) {}
    func stop() {}
    var metadata: NWProtocolMetadata? { nil }

    final func down(_ data: Data, _ context: Context = .defaultMessage, _ isComplete: Bool = true) {
        if let below { below.output(data, context, isComplete) } else { connection?.sendBelow(data) }
    }
    final func up(_ data: Data, _ context: Context, _ isComplete: Bool) {
        if let above { above.input(data) } else { connection?.receivedAbove(data, context, isComplete) }
    }
    final func becomeReady() {
        if isReady { return }
        isReady = true
        if let above { above.start() } else { connection?.layersAreReady() }
    }
    static func make(_ options: NWProtocolOptions) -> Layer? {
        if let options = options as? NWProtocolWebSocket.Options { return WebSocketLayer(options) }
        if let options = options as? NWProtocolFramer.Options { return FramerLayer(options) }
        return nil
    }
}

// MARK: Framers

public final class NWProtocolFramer: NWProtocol, @unchecked Sendable {
    public enum StartResult: Sendable { case ready, willMarkReady }
    public final class Definition: NWProtocolDefinition, @unchecked Sendable {
        let implementation: any NWProtocolFramerImplementation.Type
        public init(implementation: any NWProtocolFramerImplementation.Type) { self.implementation = implementation; super.init(implementation.label) }
    }
    public final class Options: NWProtocolOptions, @unchecked Sendable {
        let definition: Definition
        private var values: [String: Any] = [:]
        public init(definition: Definition) { self.definition = definition }
        public subscript(key: String) -> Any? { get { values[key] } set { values[key] = newValue } }
    }
    public final class Message: NWProtocolMetadata, @unchecked Sendable {
        private var values: [String: Any] = [:]
        public init(definition: Definition) { super.init(); self.definition = definition }
        public init(instance: Instance) { super.init(); definition = instance.options.definition }
        public subscript(key: String) -> Any? { get { values[key] } set { values[key] = newValue } }
    }
    public final class Instance: @unchecked Sendable {
        public enum WakeupTime: Sendable { case milliseconds(UInt64), forever }
        public let options: Options
        fileprivate weak var layer: FramerLayer?
        fileprivate init(_ options: Options) { self.options = options }
        public var remote: NWEndpoint? { layer?.connection.map { $0.currentPath?.remoteEndpoint ?? $0.endpoint } }
        public var local: NWEndpoint? { layer?.connection?.currentPath?.localEndpoint }
        public var parameters: NWParameters? { layer?.connection?.parameters }

        /// False when there are fewer bytes than that. `parse` returns how many it is done with.
        @discardableResult public func parseInput(minimumIncompleteLength: Int, maximumLength: Int, parse: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
            layer?.parse(\.incoming, layer?.isEnded ?? true, minimumIncompleteLength, maximumLength, parse) ?? false
        }
        @discardableResult public func parseOutput(minimumIncompleteLength: Int, maximumLength: Int, parse: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
            layer?.parse(\.outgoing, layer?.outputIsComplete ?? true, minimumIncompleteLength, maximumLength, parse) ?? false
        }
        public func writeOutput(data: Data) { layer?.down(data) }
        public func writeOutput<Output: DataProtocol>(data: Output) { layer?.down(Data(data)) }
        /// The next bytes of the message that is being sent
        public func writeOutputNoCopy(length: Int) throws {
            guard let layer, length >= 0, layer.outgoing.count >= length else { throw NWError.posix(.EINVAL) }
            layer.down(layer.take(\.outgoing, length))
        }
        public func deliverInput(data: Data, message: Message, isComplete: Bool) { layer?.deliver(data, message, isComplete) }
        /// Hands over the next bytes of the input, also those that haven't arrived yet. False if some are missing: they follow by themselves.
        public func deliverInputNoCopy(length: Int, message: Message, isComplete: Bool) -> Bool {
            guard let layer, layer.owed == nil else { return false }
            layer.owed = (length, message, isComplete)
            return layer.payOwed()
        }
        public func passThroughInput() { layer?.passesInput = true }
        public func passThroughOutput() { layer?.passesOutput = true }
        public func markReady() { layer?.becomeReady() }
        public func markFailed(error: NWError? = nil) { layer?.connection?.fail(error ?? .posix(.ECONNABORTED)) }
        /// Puts a protocol between this one and the app, before this one is ready.
        public func prependApplicationProtocol(options: NWProtocolOptions) throws {
            guard let layer, !layer.isReady, let new = Layer.make(options) else { throw NWError.posix(.EINVAL) }
            new.connection = layer.connection; new.above = layer.above; new.below = layer; layer.above?.below = new; layer.above = new
        }
        public func prependApplicationProtocolIgnoringReady(options: NWProtocolOptions) throws { try prependApplicationProtocol(options: options) }
        public func async(execute: @escaping () -> Void) {
            nonisolated(unsafe) let execute = execute
            layer?.connection?.work.async { execute() }
        }
        public func scheduleWakeup(wakeupTime: WakeupTime) { layer?.wake(wakeupTime) }
    }
}
public protocol NWProtocolFramerImplementation: AnyObject {
    static var label: String { get }
    init(framer: NWProtocolFramer.Instance)
    func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult
    /// Returns how many bytes it needs before it's called again, or 0 for any.
    func handleInput(framer: NWProtocolFramer.Instance) -> Int
    func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool)
    func wakeup(framer: NWProtocolFramer.Instance)
    func stop(framer: NWProtocolFramer.Instance) -> Bool
    func cleanup(framer: NWProtocolFramer.Instance)
}

final class FramerLayer: Layer, @unchecked Sendable {
    fileprivate var incoming = Data(), outgoing = Data(), isEnded = false, outputIsComplete = true, passesInput = false, passesOutput = false
    fileprivate var owed: (left: Int, message: NWProtocolFramer.Message, isComplete: Bool)?
    private let instance: NWProtocolFramer.Instance, implementation: any NWProtocolFramerImplementation
    private var needed = 0, isHandling = false, isOver = false, timer: DispatchWorkItem?, last: Context?

    init(_ options: NWProtocolFramer.Options) {
        instance = NWProtocolFramer.Instance(options)
        implementation = options.definition.implementation.init(framer: instance)
        super.init()
        instance.layer = self
    }
    override func start() {
        if implementation.start(framer: instance) == .ready { becomeReady() }
        handle()
    }
    override func input(_ data: Data) { incoming.append(data); handle() }
    override func inputEnded() { isEnded = true; handle(); super.inputEnded() }
    override func output(_ data: Data, _ context: Context, _ isComplete: Bool) {
        if passesOutput { return down(data, context, isComplete) }
        let definition = instance.options.definition
        outgoing = data; outputIsComplete = isComplete
        let message = context.protocolMetadata(definition: definition) as? NWProtocolFramer.Message ?? NWProtocolFramer.Message(definition: definition)
        implementation.handleOutput(framer: instance, message: message, messageLength: data.count, isComplete: isComplete)
        outgoing = Data()
    }
    override func stop() {
        if isOver { return }
        isOver = true; timer?.cancel()
        _ = implementation.stop(framer: instance); implementation.cleanup(framer: instance)
    }
    private func handle() {
        if isHandling { return }  // the outer call goes on
        isHandling = true; defer { isHandling = false }
        while !isOver {
            if owed != nil, !payOwed() { return }
            if passesInput { if !incoming.isEmpty { up(take(\.incoming, incoming.count), .defaultStream, false) }; return }
            guard !incoming.isEmpty, incoming.count >= needed || isEnded else { return }
            let before = incoming.count
            needed = implementation.handleInput(framer: instance)
            if incoming.count == before, owed == nil, !passesInput { return }
        }
    }
    fileprivate func take(_ which: ReferenceWritableKeyPath<FramerLayer, Data>, _ count: Int) -> Data {
        let all = self[keyPath: which], part = Data(all.prefix(count))
        self[keyPath: which] = Data(all.dropFirst(count))
        return part
    }
    fileprivate func parse(_ which: ReferenceWritableKeyPath<FramerLayer, Data>, _ isLast: Bool, _ least: Int, _ most: Int, _ body: (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool {
        let all = self[keyPath: which]
        guard all.count >= least || isLast else { return false }
        var part = Data(all.prefix(max(most, 0)))
        let used = part.isEmpty ? body(nil, isLast) : part.withUnsafeMutableBytes { body($0, isLast && $0.count == all.count) }
        _ = take(which, min(max(used, 0), all.count))
        return true
    }
    fileprivate func deliver(_ data: Data, _ message: NWProtocolFramer.Message, _ isComplete: Bool) {
        // The parts of one message come with the same context
        let context = last.flatMap { $0.protocolMetadata.first === message ? $0 : nil } ?? Context(identifier: instance.options.definition.name, metadata: [message])
        last = isComplete ? nil : context
        up(data, context, isComplete)
    }
    /// True when nothing is missing any more
    fileprivate func payOwed() -> Bool {
        guard let (left, message, isComplete) = owed else { return true }
        let part = take(\.incoming, min(left, incoming.count)), isAll = part.count == left
        owed = isAll ? nil : (left - part.count, message, isComplete)
        if isAll || !part.isEmpty { deliver(part, message, isComplete && isAll) }
        return isAll
    }
    fileprivate func wake(_ time: NWProtocolFramer.Instance.WakeupTime) {
        timer?.cancel(); timer = nil
        guard case .milliseconds(let ms) = time else { return }
        let item = DispatchWorkItem { [weak self] in if let self, !isOver { implementation.wakeup(framer: instance) } }
        timer = item
        connection?.work.asyncAfter(deadline: .now() + .milliseconds(Int(clamping: ms)), execute: item)
    }
}

// MARK: Web sockets (RFC 6455)

public final class NWProtocolWebSocket: NWProtocol, @unchecked Sendable {
    public static let definition = NWProtocolDefinition("websocket")
    public enum Version: Sendable { case version13 }
    public enum Opcode: Int, Sendable { case cont = 0, text = 1, binary = 2, close = 8, ping = 9, pong = 10 }
    public enum CloseCode: Equatable, Sendable {
        public enum Defined: UInt16, Sendable {
            case normalClosure = 1000, goingAway, protocolError, unsupportedData
            case noStatusReceived = 1005, abnormalClosure, invalidFramePayloadData, policyViolation, messageTooBig, mandatoryExtension, internalServerError
            case tlsHandshake = 1015
        }
        case protocolCode(Defined), applicationCode(UInt16), privateCode(UInt16)
        public init(rawValue: UInt16) throws {
            if let code = Defined(rawValue: rawValue) { self = .protocolCode(code) }
            else if (3000..<4000).contains(rawValue) { self = .applicationCode(rawValue) }
            else if (4000..<5000).contains(rawValue) { self = .privateCode(rawValue) }
            else { throw NWError.posix(.EINVAL) }
        }
        var rawValue: UInt16 {
            switch self {
            case .protocolCode(let code): code.rawValue
            case .applicationCode(let code), .privateCode(let code): code
            }
        }
    }
    public struct Response: Sendable {
        public enum Status: Sendable { case accept, reject }
        public let status: Status, subprotocol: String?, additionalHeaders: [(name: String, value: String)]?
        public init(status: Status, subprotocol: String?, additionalHeaders: [(name: String, value: String)]? = nil) { self.status = status; self.subprotocol = subprotocol; self.additionalHeaders = additionalHeaders }
    }
    public final class Options: NWProtocolOptions, @unchecked Sendable {
        /// Pings are answered and not handed to the app.
        public var autoReplyPing = false
        /// 0 is any size.
        public var maximumMessageSize = 0
        public var skipHandshake = false
        fileprivate var headers: [(name: String, value: String)] = [], subprotocols: [String] = []
        fileprivate var handler: (DispatchQueue, ([String], [(name: String, value: String)]) -> Response)?
        public init(_ version: Version = .version13) {}
        public func setAdditionalHeaders(_ headers: [(name: String, value: String)]) { self.headers = headers }
        public func setSubprotocols(_ subprotocols: [String]) { self.subprotocols = subprotocols }
        /// For a listener: decides about each client.
        public func setClientRequestHandler(_ queue: DispatchQueue, handler: @escaping ([String], [(name: String, value: String)]) -> Response) { self.handler = (queue, handler) }
    }
    public final class Metadata: NWProtocolMetadata, @unchecked Sendable {
        public let opcode: Opcode
        public var closeCode = CloseCode.protocolCode(.noStatusReceived)
        public internal(set) var selectedSubprotocol: String?, additionalServerHeaders: [(String, String)]?
        fileprivate var pong: (queue: DispatchQueue, handler: (NWError?) -> Void)?
        public init(opcode: Opcode) { self.opcode = opcode; super.init(); definition = NWProtocolWebSocket.definition }
        /// For a ping that is about to be sent: called when its answer arrives.
        public func setPongHandler(_ queue: DispatchQueue, handler: @escaping (NWError?) -> Void) { pong = (queue, handler) }
    }
}

final class WebSocketLayer: Layer, @unchecked Sendable {
    private let options: NWProtocolWebSocket.Options, own = NWProtocolWebSocket.Metadata(opcode: .cont)
    private var buffer = Data(), key = "", isServer = false, hasShaken = false, isWaiting = false, isOver = false
    private var part: (opcode: NWProtocolWebSocket.Opcode, data: Data)?, sending = Data(), sentClose = false, gotClose = false
    private var pings: [(data: Data, queue: DispatchQueue, handler: (NWError?) -> Void)] = []

    init(_ options: NWProtocolWebSocket.Options) { self.options = options }
    override var metadata: NWProtocolMetadata? { hasShaken ? own : nil }

    override func start() {
        guard let connection else { return }
        isServer = connection.isAccepted
        if options.skipHandshake { hasShaken = true; becomeReady() }
        else if !isServer {
            var path = "/", host = ""
            switch connection.endpoint {
            case .url(let url):
                let parts = URLComponents(url: url, resolvingAgainstBaseURL: true)
                path = (parts?.percentEncodedPath).flatMap { $0.isEmpty ? nil : $0 } ?? "/"
                if let query = parts?.percentEncodedQuery { path += "?" + query }
                host = (parts?.percentEncodedHost ?? "") + (url.port.map { ":\($0)" } ?? "")
            case .hostPort(let name, let port): if case .ipv6 = name { host = "[\(name)]:\(port)" } else { host = "\(name):\(port)" }
            default: host = "localhost"
            }
            key = Data((0..<16).map { _ in UInt8.random(in: 0...255) }).base64EncodedString()
            var lines = ["GET \(path) HTTP/1.1"]
            if !options.headers.contains(where: { $0.name.lowercased() == "host" }) { lines.append("Host: \(host)") }
            lines += ["Upgrade: websocket", "Connection: Upgrade", "Sec-WebSocket-Key: \(key)", "Sec-WebSocket-Version: 13"]
            if !options.subprotocols.isEmpty { lines.append("Sec-WebSocket-Protocol: " + options.subprotocols.joined(separator: ", ")) }
            lines += options.headers.map { "\($0.name): \($0.value)" }
            down(Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8))
        }
        input(Data())
    }
    override func input(_ data: Data) {
        buffer.append(data)
        if !hasShaken { if isWaiting || !readHead() { return } }
        while !isOver, !gotClose, readFrame() {}
    }
    override func stop() {
        isOver = true
        let left = pings; pings = []
        for ping in left { nonisolated(unsafe) let handler = ping.handler; ping.queue.async { handler(.posix(.ECANCELED)) } }
    }
    private func fail(_ code: POSIXErrorCode) { isOver = true; connection?.fail(.posix(code)) }

    static func accept(_ key: String) -> String { Data(sha1(Array((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").utf8))).base64EncodedString() }
    /// The request or the answer, with its header lines
    private func readHead() -> Bool {
        guard let end = buffer.range(of: Data("\r\n\r\n".utf8)) else { if buffer.count > 65536 { fail(.EMSGSIZE) }; return false }
        let lines = String(decoding: buffer[..<end.lowerBound], as: UTF8.self).components(separatedBy: "\r\n")
        buffer = Data(buffer[end.upperBound...])
        let headers = lines.dropFirst().compactMap { line -> (name: String, value: String)? in
            line.firstIndex(of: ":").map { (String(line[..<$0]), line[line.index(after: $0)...].trimmingCharacters(in: .whitespaces)) }
        }
        func value(_ name: String) -> String? { headers.first { $0.name.lowercased() == name }?.value }
        let isUpgrade = value("upgrade")?.lowercased() == "websocket"
        if !isServer {
            guard lines[0].split(separator: " ").dropFirst().first == "101", isUpgrade, value("sec-websocket-accept") == Self.accept(key) else { fail(.ECONNABORTED); return false }
            own.selectedSubprotocol = value("sec-websocket-protocol"); own.additionalServerHeaders = headers.map { ($0.name, $0.value) }
            hasShaken = true; becomeReady()
            return true
        }
        guard lines[0].hasPrefix("GET "), isUpgrade, let key = value("sec-websocket-key") else {
            down(Data("HTTP/1.1 400 Bad Request\r\nConnection: close\r\nContent-Length: 0\r\n\r\n".utf8)); fail(.EPROTO); return false
        }
        let offered = (value("sec-websocket-protocol") ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        guard let (queue, handler) = options.handler else {
            answer(key, .init(status: .accept, subprotocol: offered.first { options.subprotocols.contains($0) }))
            return hasShaken
        }
        isWaiting = true
        nonisolated(unsafe) let ask = handler
        queue.async { [weak self] in
            let response = ask(offered, headers)
            guard let self else { return }
            self.connection?.work.async { if self.isOver { return }; self.isWaiting = false; self.answer(key, response); self.input(Data()) }
        }
        return false
    }
    private func answer(_ key: String, _ response: NWProtocolWebSocket.Response) {
        guard response.status == .accept else {
            down(Data("HTTP/1.1 403 Forbidden\r\nConnection: close\r\nContent-Length: 0\r\n\r\n".utf8)); return fail(.ECONNREFUSED)
        }
        var lines = ["HTTP/1.1 101 Switching Protocols", "Upgrade: websocket", "Connection: Upgrade", "Sec-WebSocket-Accept: \(Self.accept(key))"]
        if let name = response.subprotocol { lines.append("Sec-WebSocket-Protocol: \(name)"); own.selectedSubprotocol = name }
        lines += (options.headers + (response.additionalHeaders ?? [])).map { "\($0.name): \($0.value)" }
        down(Data((lines.joined(separator: "\r\n") + "\r\n\r\n").utf8))
        hasShaken = true; becomeReady()
    }

    private func close(_ code: NWProtocolWebSocket.CloseCode.Defined, _ error: POSIXErrorCode) -> Bool {
        send(.close, Data([UInt8(code.rawValue >> 8), UInt8(code.rawValue & 255)]))
        fail(error)
        return false
    }
    private func readFrame() -> Bool {
        let bytes = [UInt8](buffer.prefix(14))
        guard bytes.count >= 2 else { return false }
        var length = Int(bytes[1] & 127), head = 2
        if length == 126 { head = 4 } else if length == 127 { head = 10 }
        let isMasked = bytes[1] & 128 != 0, whole = head + (isMasked ? 4 : 0)
        guard bytes.count >= whole else { return false }
        if head > 2 {
            guard let long = Int(exactly: bytes[2..<head].reduce(UInt64(0)) { $0 << 8 | UInt64($1) }) else { return close(.messageTooBig, .EMSGSIZE) }
            length = long
        }
        let isLast = bytes[0] & 128 != 0
        guard let opcode = NWProtocolWebSocket.Opcode(rawValue: Int(bytes[0] & 15)), bytes[0] & 0x70 == 0, isMasked == isServer,
              opcode.rawValue < 8 || isLast && length < 126, (opcode == .cont) == (part != nil) || opcode.rawValue >= 8 else { return close(.protocolError, .EPROTO) }
        if options.maximumMessageSize > 0, length > options.maximumMessageSize - (part?.data.count ?? 0) { return close(.messageTooBig, .EMSGSIZE) }
        guard buffer.count - whole >= length else { return false }
        var body = [UInt8](buffer.dropFirst(whole).prefix(length))
        buffer = Data(buffer.dropFirst(whole + length))
        if isMasked { for i in body.indices { body[i] ^= bytes[head + (i & 3)] } }
        switch opcode {
        case .cont, .text, .binary:
            let kind = part?.opcode ?? opcode, data = (part?.data ?? Data()) + body
            part = isLast ? nil : (kind, data)
            if isLast { hand(kind, data) }
        case .ping:
            if options.autoReplyPing { send(.pong, Data(body)) } else { hand(.ping, Data(body)) }
        case .pong:
            guard let i = pings.firstIndex(where: { $0.data == Data(body) }) else { return true }
            let done = pings[...i]  // an answer also covers the pings before it
            pings.removeFirst(i + 1)
            for ping in done { nonisolated(unsafe) let handler = ping.handler; ping.queue.async { handler(nil) } }
        case .close:
            gotClose = true
            let code = body.count >= 2 ? try? NWProtocolWebSocket.CloseCode(rawValue: UInt16(body[0]) << 8 | UInt16(body[1])) : nil
            hand(.close, Data(body.dropFirst(2)), code)
            if !sentClose { send(.close, Data(body.prefix(2))) }
        }
        return true
    }
    private func hand(_ opcode: NWProtocolWebSocket.Opcode, _ data: Data, _ code: NWProtocolWebSocket.CloseCode? = nil) {
        let metadata = NWProtocolWebSocket.Metadata(opcode: opcode)
        metadata.selectedSubprotocol = own.selectedSubprotocol; metadata.additionalServerHeaders = own.additionalServerHeaders
        if let code { metadata.closeCode = code }
        up(data, Context(identifier: "websocket", metadata: [metadata]), true)
    }

    override func output(_ data: Data, _ context: Context, _ isComplete: Bool) {
        sending.append(data)
        guard isComplete else { return }
        let whole = sending, metadata = context.protocolMetadata(definition: NWProtocolWebSocket.definition) as? NWProtocolWebSocket.Metadata
        sending = Data()
        guard let metadata else {  // without one, the final message is the end, and anything else is binary
            return context.isFinal && whole.isEmpty ? send(.close, Data([0x03, 0xe8])) : send(.binary, whole)
        }
        if metadata.opcode == .ping, let pong = metadata.pong { pings.append((whole, pong.queue, pong.handler)) }
        guard metadata.opcode == .close else { return send(metadata.opcode, whole) }
        let code = metadata.closeCode.rawValue
        send(.close, code == 1005 ? Data() : Data([UInt8(code >> 8), UInt8(code & 255)]) + whole.prefix(123))
    }
    private func send(_ opcode: NWProtocolWebSocket.Opcode, _ data: Data) {
        if sentClose { return }
        sentClose = opcode == .close
        var out = [0x80 | UInt8(opcode.rawValue)]
        let side: UInt8 = isServer ? 0 : 128
        switch data.count {
        case ..<126: out.append(side | UInt8(data.count))
        case ..<65536: out += [side | 126, UInt8(data.count >> 8), UInt8(data.count & 255)]
        default: out.append(side | 127); out += (0..<8).map { UInt8(truncatingIfNeeded: data.count >> (56 - $0 * 8)) }
        }
        if isServer { return down(Data(out) + data) }
        let mask = (0..<4).map { _ in UInt8.random(in: 0...255) }
        out += mask; out.reserveCapacity(out.count + data.count)
        for (i, byte) in data.enumerated() { out.append(byte ^ mask[i & 3]) }
        down(Data(out))
    }
}

/// Only for the handshake, which asks for it.
private func sha1(_ message: [UInt8]) -> [UInt8] {
    var h: [UInt32] = [0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0]
    var bytes = message + [0x80]
    while bytes.count % 64 != 56 { bytes.append(0) }
    bytes += (0..<8).map { UInt8(truncatingIfNeeded: (message.count * 8) >> (56 - $0 * 8)) }
    func turn(_ x: UInt32, _ n: UInt32) -> UInt32 { x << n | x >> (32 - n) }
    for start in stride(from: 0, to: bytes.count, by: 64) {
        var w = (0..<16).map { i in (0..<4).reduce(UInt32(0)) { $0 << 8 | UInt32(bytes[start + i * 4 + $1]) } }
        for i in 16..<80 { w.append(turn(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1)) }
        var (a, b, c, d, e) = (h[0], h[1], h[2], h[3], h[4])
        for i in 0..<80 {
            let (f, k): (UInt32, UInt32) = i < 20 ? (b & c | ~b & d, 0x5a827999) : i < 40 ? (b ^ c ^ d, 0x6ed9eba1) : i < 60 ? (b & c | b & d | c & d, 0x8f1bbcdc) : (b ^ c ^ d, 0xca62c1d6)
            let next = turn(a, 5) &+ f &+ e &+ k &+ w[i]
            (e, d, c, b, a) = (d, c, turn(b, 30), a, next)
        }
        h[0] &+= a; h[1] &+= b; h[2] &+= c; h[3] &+= d; h[4] &+= e
    }
    return h.flatMap { word in (0..<4).map { UInt8(truncatingIfNeeded: word >> (24 - $0 * 8)) } }
}
