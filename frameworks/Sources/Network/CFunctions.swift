import Foundation

// The C functions of Network, as Swift sees them. Their objects are the classes of the Swift side.
public typealias nw_connection_t = NWConnection
public typealias nw_parameters_t = NWParameters
public typealias nw_protocol_options_t = NWProtocolOptions
public typealias nw_protocol_stack_t = NWParameters.ProtocolStack
public typealias nw_error_t = NWError
public typealias nw_content_context_t = NWConnection.ContentContext
public typealias nw_parameters_configure_protocol_block_t = (nw_protocol_options_t) -> Void
public typealias nw_connection_state_changed_handler_t = (nw_connection_state_t, nw_error_t?) -> Void
public typealias nw_connection_send_completion_t = (nw_error_t?) -> Void
public typealias nw_connection_receive_completion_t = (__DispatchData?, nw_content_context_t?, Bool, nw_error_t?) -> Void

public let nw_connection_state_invalid = nw_connection_state_t(0), nw_connection_state_waiting = nw_connection_state_t(1), nw_connection_state_preparing = nw_connection_state_t(2)
public let nw_connection_state_ready = nw_connection_state_t(3), nw_connection_state_failed = nw_connection_state_t(4), nw_connection_state_cancelled = nw_connection_state_t(5)
public let nw_error_domain_invalid = nw_error_domain_t(0), nw_error_domain_posix = nw_error_domain_t(1), nw_error_domain_dns = nw_error_domain_t(2), nw_error_domain_tls = nw_error_domain_t(3)
public let _nw_content_context_default_message = NWConnection.ContentContext.defaultMessage
public let _nw_content_context_final_send = NWConnection.ContentContext.finalMessage
public let _nw_content_context_default_stream = NWConnection.ContentContext.defaultStream
/// What an app passes to leave a protocol out, or to take it as it is
public let _nw_parameters_configure_protocol_disable: nw_parameters_configure_protocol_block_t = { $0.isLeftOut = true }
public let _nw_parameters_configure_protocol_default_configuration: nw_parameters_configure_protocol_block_t = { _ in }

public func nw_endpoint_create_host(_ hostname: UnsafePointer<CChar>, _ port: UnsafePointer<CChar>) -> nw_endpoint_t {
    let port = String(cString: port), known: [String: UInt16] = ["http": 80, "https": 443]
    return nw_endpoint_t(.hostPort(host: NWEndpoint.Host(String(cString: hostname)), port: NWEndpoint.Port(rawValue: UInt16(port) ?? known[port] ?? 0) ?? .any))
}
public func nw_parameters_create() -> nw_parameters_t { NWParameters() }
public func nw_parameters_create_secure_tcp(_ configure_tls: nw_parameters_configure_protocol_block_t, _ configure_tcp: nw_parameters_configure_protocol_block_t) -> nw_parameters_t {
    let tls = NWProtocolTLS.Options(), tcp = NWProtocolTCP.Options(); configure_tls(tls); configure_tcp(tcp)
    return NWParameters(tls: tls.isLeftOut ? nil : tls, tcp: tcp)
}
public func nw_parameters_create_secure_udp(_ configure_dtls: nw_parameters_configure_protocol_block_t, _ configure_udp: nw_parameters_configure_protocol_block_t) -> nw_parameters_t {
    let tls = NWProtocolTLS.Options(), udp = NWProtocolUDP.Options(); configure_dtls(tls); configure_udp(udp)
    return NWParameters(dtls: tls.isLeftOut ? nil : tls, udp: udp)
}
public func nw_parameters_copy_default_protocol_stack(_ parameters: nw_parameters_t) -> nw_protocol_stack_t { parameters.defaultProtocolStack }
public func nw_protocol_stack_set_transport_protocol(_ stack: nw_protocol_stack_t, _ protocol: nw_protocol_options_t) { stack.transportProtocol = `protocol` }
public func nw_tcp_create_options() -> nw_protocol_options_t { NWProtocolTCP.Options() }
public func nw_udp_create_options() -> nw_protocol_options_t { NWProtocolUDP.Options() }
public func nw_tcp_options_set_no_delay(_ options: nw_protocol_options_t, _ no_delay: Bool) { (options as? NWProtocolTCP.Options)?.noDelay = no_delay }
public func nw_tcp_options_set_connection_timeout(_ options: nw_protocol_options_t, _ seconds: UInt32) { (options as? NWProtocolTCP.Options)?.connectionTimeout = Int(seconds) }
public func nw_tcp_options_set_enable_keepalive(_ options: nw_protocol_options_t, _ enable: Bool) { (options as? NWProtocolTCP.Options)?.enableKeepalive = enable }
public func nw_tcp_options_set_keepalive_idle_time(_ options: nw_protocol_options_t, _ seconds: UInt32) { (options as? NWProtocolTCP.Options)?.keepaliveIdle = Int(seconds) }
public func nw_tcp_options_set_keepalive_interval(_ options: nw_protocol_options_t, _ seconds: UInt32) { (options as? NWProtocolTCP.Options)?.keepaliveInterval = Int(seconds) }
public func nw_tcp_options_set_keepalive_count(_ options: nw_protocol_options_t, _ count: UInt32) { (options as? NWProtocolTCP.Options)?.keepaliveCount = Int(count) }
public func nw_tls_create_options() -> nw_protocol_options_t { NWProtocolTLS.Options() }
public func nw_tls_copy_sec_protocol_options(_ options: nw_protocol_options_t) -> sec_protocol_options_t {
    guard let tls = options as? NWProtocolTLS.Options else { fatalError("nw_tls_copy_sec_protocol_options needs options for TLS") }
    return tls.securityProtocolOptions
}
/// Changes nothing: OpenSSL waits for the whole handshake.
public func sec_protocol_options_set_tls_false_start_enabled(_ options: sec_protocol_options_t, _ enabled: Bool) {}

public func nw_connection_create(_ endpoint: nw_endpoint_t, _ parameters: nw_parameters_t) -> nw_connection_t { NWConnection(to: endpoint.endpoint, using: parameters) }
public func nw_connection_set_queue(_ connection: nw_connection_t, _ queue: DispatchQueue) { connection.queueForC = queue }
public func nw_connection_start(_ connection: nw_connection_t) { connection.start(queue: connection.queueForC ?? .main) }
public func nw_connection_restart(_ connection: nw_connection_t) { connection.restart() }
public func nw_connection_cancel(_ connection: nw_connection_t) { connection.cancel() }
public func nw_connection_force_cancel(_ connection: nw_connection_t) { connection.forceCancel() }
public func nw_connection_copy_endpoint(_ connection: nw_connection_t) -> nw_endpoint_t { nw_endpoint_t(connection.endpoint) }
public func nw_connection_copy_parameters(_ connection: nw_connection_t) -> nw_parameters_t { connection.parameters }
public func nw_connection_set_state_changed_handler(_ connection: nw_connection_t, _ handler: nw_connection_state_changed_handler_t?) {
    guard let handler else { connection.stateUpdateHandler = nil; return }
    nonisolated(unsafe) let tell = handler
    connection.stateUpdateHandler = {
        switch $0 {
        case .setup: break
        case .waiting(let error): tell(nw_connection_state_waiting, error)
        case .preparing: tell(nw_connection_state_preparing, nil)
        case .ready: tell(nw_connection_state_ready, nil)
        case .failed(let error): tell(nw_connection_state_failed, error)
        case .cancelled: tell(nw_connection_state_cancelled, nil)
        }
    }
}
public func nw_connection_send(_ connection: nw_connection_t, _ content: __DispatchData?, _ context: nw_content_context_t, _ is_complete: Bool, _ completion: @escaping nw_connection_send_completion_t) {
    nonisolated(unsafe) let done = completion
    connection.send(content: content.map { Data($0 as DispatchData) }, contentContext: context, isComplete: is_complete, completion: .contentProcessed { done($0) })
}
private func receiver(_ completion: @escaping nw_connection_receive_completion_t) -> NWConnection.Receiver {
    nonisolated(unsafe) let done = completion
    return { data, context, isComplete, error in done(data.map { $0.withUnsafeBytes { DispatchData(bytes: $0) } as __DispatchData }, context, isComplete, error) }
}
public func nw_connection_receive(_ connection: nw_connection_t, _ minimum_incomplete_length: UInt32, _ maximum_length: UInt32, _ completion: @escaping nw_connection_receive_completion_t) {
    connection.receive(minimumIncompleteLength: Int(minimum_incomplete_length), maximumLength: Int(maximum_length), completion: receiver(completion))
}
public func nw_connection_receive_message(_ connection: nw_connection_t, _ completion: @escaping nw_connection_receive_completion_t) { connection.receiveMessage(completion: receiver(completion)) }

public func nw_error_get_error_domain(_ error: nw_error_t) -> nw_error_domain_t {
    switch error { case .posix: nw_error_domain_posix; case .dns: nw_error_domain_dns; case .tls: nw_error_domain_tls }
}
public func nw_error_get_error_code(_ error: nw_error_t) -> Int32 {
    switch error { case .posix(let code): code.rawValue; case .dns(let code), .tls(let code): code }
}
#if SIM_OBJC_RUNTIME
public func nw_error_copy_cf_error(_ error: nw_error_t) -> Unmanaged<CFError> {
    let domain: String = switch error { case .posix: NSPOSIXErrorDomain; case .dns: "kNWErrorDomainDNS"; case .tls: NSOSStatusErrorDomain }
    return .passRetained(NSError(domain: domain, code: Int(nw_error_get_error_code(error)), userInfo: [NSLocalizedDescriptionKey: error.debugDescription]) as CFError)
}
#endif
