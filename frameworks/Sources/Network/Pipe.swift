import Dispatch
import Foundation

// A plain connection for FoundationAdditions, whose web sockets need TCP and TLS. That module can't import this one, so it
// finds these three functions by name.

/// Events: 1 is open, 2 brings bytes, 3 is the end and always comes last, once. Its numbers are the kind of error
/// (0 none, 1 POSIX, 2 DNS, 3 TLS) and the error's code.
public typealias PipeHandler = @convention(c) (UnsafeMutableRawPointer, Int32, UnsafeRawPointer?, Int, Int32) -> Void

final class Pipe: @unchecked Sendable {
    let connection: NWConnection, queue = DispatchQueue(label: "Pipe")
    private let context: UnsafeMutableRawPointer, handler: PipeHandler
    private var isOver = false, isOpen = false, isLeaving = false

    init(_ connection: NWConnection, _ context: UnsafeMutableRawPointer, _ handler: @escaping PipeHandler) {
        self.connection = connection; self.context = context; self.handler = handler
        connection.stateUpdateHandler = { [self] in
            switch $0 {
            case .ready: isOpen = true; handler(self.context, 1, nil, 0, 0); read()
            case .waiting(let error), .failed(let error): end(error)
            case .cancelled: end(nil)
            case .setup, .preparing: break
            }
        }
        connection.start(queue: queue)
    }
    private func read() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [self] data, _, isLast, error in
            if isOver { return }
            if !isLeaving { data?.withUnsafeBytes { handler(context, 2, $0.baseAddress, $0.count, 0) } }
            if isLast || error != nil { end(error) } else { read() }
        }
    }
    /// Says goodbye and reads on for a moment. Closing while bytes from the other side are unread makes the system reset the
    /// connection, and then the other side can lose what was sent last, such as the reason for closing.
    func leave() {
        queue.async { [self] in
            guard isOpen, !isOver, !isLeaving else { return connection.cancel() }
            isLeaving = true
            connection.send(content: nil, contentContext: .finalMessage, isComplete: true, completion: .idempotent)
            queue.asyncAfter(deadline: .now() + 2) { self.connection.cancel() }
        }
    }
    private func end(_ error: NWError?) {
        if isOver { return }
        isOver = true
        connection.cancel()
        switch error {
        case nil: handler(context, 3, nil, 0, 0)
        case .posix(let code): handler(context, 3, nil, 1, code.rawValue)
        case .dns(let code): handler(context, 3, nil, 2, code)
        case .tls(let code): handler(context, 3, nil, 3, code)
        }
    }
}

@_cdecl("tapsim_pipe_open") public func pipeOpen(_ host: UnsafePointer<CChar>, _ port: UInt16, _ isSecure: Int32, _ proxyHost: UnsafePointer<CChar>?, _ proxyPort: UInt16, _ proxyRequest: UnsafePointer<CChar>?, _ context: UnsafeMutableRawPointer, _ handler: @escaping PipeHandler) -> UnsafeMutableRawPointer {
    let tcp = NWProtocolTCP.Options()
    tcp.noDelay = true
    let connection = NWConnection(host: NWEndpoint.Host(String(cString: host)), port: NWEndpoint.Port(rawValue: port)!, using: NWParameters(tls: isSecure != 0 ? NWProtocolTLS.Options() : nil, tcp: tcp))
    if let proxyHost, let proxyRequest {
        connection.proxy = (.hostPort(host: NWEndpoint.Host(String(cString: proxyHost)), port: NWEndpoint.Port(rawValue: proxyPort)!), Data(String(cString: proxyRequest).utf8))
    }
    return Unmanaged.passRetained(Pipe(connection, context, handler)).toOpaque()
}
@_cdecl("tapsim_pipe_send") public func pipeSend(_ pipe: UnsafeMutableRawPointer, _ bytes: UnsafeRawPointer, _ count: Int) {
    Unmanaged<Pipe>.fromOpaque(pipe).takeUnretainedValue().connection.send(content: Data(bytes: bytes, count: count), completion: .idempotent)
}
/// Call it once. What was sent before still goes out, if the other side takes it.
@_cdecl("tapsim_pipe_close") public func pipeClose(_ pipe: UnsafeMutableRawPointer) { Unmanaged<Pipe>.fromOpaque(pipe).takeRetainedValue().leave() }
