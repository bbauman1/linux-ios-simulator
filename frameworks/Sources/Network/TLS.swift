@_implementationOnly import CNetwork
import FoundationNetworking
import Foundation

/// Apple has these in its Security framework.
public typealias sec_protocol_options_t = SecProtocolOptions
public typealias sec_protocol_metadata_t = SecProtocolMetadata
public final class SecProtocolOptions: @unchecked Sendable {
    var protocols: [String] = [], serverName: String?, least: tls_protocol_version_t?, most: tls_protocol_version_t?, verifies = true
}
public final class SecProtocolMetadata: @unchecked Sendable {
    let version: tls_protocol_version_t?, chosen: UnsafePointer<CChar>?
    init(version: tls_protocol_version_t?, chosen: String?) { self.version = version; self.chosen = chosen.flatMap { UnsafePointer(strdup($0)) } }
    deinit { free(UnsafeMutableRawPointer(mutating: chosen)) }
}
/// The type that URLSession uses too.
public typealias tls_protocol_version_t = FoundationNetworking.tls_protocol_version_t
#if SIM_OBJC_RUNTIME
public enum tls_ciphersuite_t: UInt16, Sendable {
    case RSA_WITH_AES_128_GCM_SHA256 = 0x009C, RSA_WITH_AES_256_GCM_SHA384 = 0x009D
    case AES_128_GCM_SHA256 = 0x1301, AES_256_GCM_SHA384 = 0x1302, CHACHA20_POLY1305_SHA256 = 0x1303
    case ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 = 0xC02B, ECDHE_ECDSA_WITH_AES_256_GCM_SHA384 = 0xC02C
    case ECDHE_RSA_WITH_AES_128_GCM_SHA256 = 0xC02F, ECDHE_RSA_WITH_AES_256_GCM_SHA384 = 0xC030
    case ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 = 0xCCA8, ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256 = 0xCCA9
}
#else
public typealias tls_ciphersuite_t = FoundationNetworking.tls_ciphersuite_t
#endif
/// The class behind DispatchData on Apple's systems
public typealias __DispatchData = DispatchData
public let TLS_PSK_WITH_AES_128_GCM_SHA256: Int = 0x00A8
/// Keys that both sides know in advance aren't used: a server that asks for one refuses the connection.
public func sec_protocol_options_add_pre_shared_key(_ options: sec_protocol_options_t, _ psk: __DispatchData, _ psk_identity: __DispatchData) {}
/// OpenSSL chooses among all it has.
public func sec_protocol_options_append_tls_ciphersuite(_ options: sec_protocol_options_t, _ ciphersuite: tls_ciphersuite_t) {}
public func sec_protocol_options_add_tls_application_protocol(_ options: sec_protocol_options_t, _ name: String) { options.protocols.append(name) }
public func sec_protocol_options_set_tls_server_name(_ options: sec_protocol_options_t, _ name: String) { options.serverName = name }
public func sec_protocol_options_set_min_tls_protocol_version(_ options: sec_protocol_options_t, _ version: tls_protocol_version_t) { options.least = version }
public func sec_protocol_options_set_max_tls_protocol_version(_ options: sec_protocol_options_t, _ version: tls_protocol_version_t) { options.most = version }
public func sec_protocol_options_set_peer_authentication_required(_ options: sec_protocol_options_t, _ required: Bool) { options.verifies = required }
public func sec_protocol_metadata_get_negotiated_tls_protocol_version(_ metadata: sec_protocol_metadata_t) -> tls_protocol_version_t { metadata.version ?? .TLSv12 }
/// The string lives as long as the metadata.
public func sec_protocol_metadata_get_negotiated_protocol(_ metadata: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { metadata.chosen }

/// One TLS client. It turns bytes into other bytes, and the connection moves them. Used on the connection's queue.
final class TLSClient {
    private let tls: OpaquePointer
    let metadata = NWProtocolTLS.Metadata()

    init?(_ options: SecProtocolOptions, _ endpoint: NWEndpoint) {
        var name = options.serverName ?? "", isAddress = false
        if options.serverName == nil {
            switch endpoint {
            case .hostPort(let host, _):
                if case .name = host {} else { isAddress = true }
                name = host.debugDescription
            case .url(let url): name = url.host ?? ""; isAddress = IPv4Address(name) != nil || IPv6Address(name) != nil
            default: break
            }
        }
        let list = options.protocols.flatMap { [UInt8(clamping: $0.utf8.count)] + $0.utf8.prefix(255) }
        guard !name.isEmpty, let tls = sim_tls_create(name, isAddress ? 1 : 0, options.verifies ? 1 : 0, list, UInt32(list.count), Int32(options.least?.rawValue ?? 0), Int32(options.most?.rawValue ?? 0)) else { return nil }
        self.tls = tls
    }
    deinit { sim_tls_free(tls) }

    /// nil when it needs more from the other side
    func handshake() -> Result<Void, NWError>? {
        switch sim_tls_handshake(tls) {
        case 1:
            var name: UnsafePointer<UInt8>?
            let n = sim_tls_protocol(tls, &name)
            let chosen = name.map { String(decoding: UnsafeBufferPointer(start: $0, count: Int(n)), as: UTF8.self) }
            metadata.securityProtocolMetadata = SecProtocolMetadata(version: tls_protocol_version_t(rawValue: UInt16(truncatingIfNeeded: sim_tls_version(tls))), chosen: chosen)
            return .success(())
        case 0: return nil
        default:
            // OpenSSL's reasons, as the codes that Apple's Secure Transport has for them
            let code: Int32 = switch sim_tls_verify_result(tls) {
            case 0: -9824
            case 9, 10: -9814  // expired
            case 62, 64: -9843  // another host's certificate
            case 18, 19, 20, 21: -9807  // no trusted root
            default: -9808
            }
            return .failure(.tls(code))
        }
    }
    func feed(_ bytes: UnsafeRawBufferPointer) { if bytes.count > 0 { _ = sim_tls_feed(tls, bytes.baseAddress, Int32(bytes.count)) } }
    /// What has to go to the other side now
    func drain() -> Data {
        var out = Data(), chunk = [UInt8](repeating: 0, count: 32768)
        while case let n = sim_tls_drain(tls, &chunk, 32768), n > 0 { out.append(contentsOf: chunk[..<Int(n)]) }
        return out
    }
    /// What has arrived so far, and whether the other side is done. Throws if someone changed the bytes on the way.
    func read() throws -> (Data, isOver: Bool) {
        var out = Data(), chunk = [UInt8](repeating: 0, count: 16384)
        while true {
            let n = sim_tls_read(tls, &chunk, 16384)
            if n > 0 { out.append(contentsOf: chunk[..<Int(n)]); continue }
            if n == -1 { throw NWError.tls(-9846) }
            return (out, n == -2)
        }
    }
    func encrypt(_ data: Data) -> Data? {
        var isFine = true
        data.withUnsafeBytes { raw in
            var rest = raw[...]
            while !rest.isEmpty, isFine { let part = UnsafeRawBufferPointer(rebasing: rest.prefix(1 << 20)); isFine = sim_tls_write(tls, part.baseAddress, Int32(part.count)) != 0; rest = rest.dropFirst(part.count) }
        }
        return isFine ? drain() : nil
    }
    func finish() -> Data { sim_tls_finish(tls); return drain() }
}
