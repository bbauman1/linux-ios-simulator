@_implementationOnly import CNetwork
import FoundationNetworking
import Foundation
import Security

/// Apple has these in its Security framework.
public typealias sec_protocol_options_t = SecProtocolOptions
public typealias sec_protocol_metadata_t = SecProtocolMetadata
public final class SecProtocolOptions: @unchecked Sendable {
    var protocols: [String] = [], serverName: String?, least: tls_protocol_version_t?, most: tls_protocol_version_t?, verifies: Bool?, identity: SecIdentityHolder?
    var decide: (block: sec_protocol_verify_t, queue: DispatchQueue)?
}
public final class SecProtocolMetadata: @unchecked Sendable {
    let version: tls_protocol_version_t?, chosen: UnsafePointer<CChar>?
    let certificates: [SecCertificate]
    init(version: tls_protocol_version_t?, chosen: String?, certificates: [SecCertificate] = []) { self.certificates = certificates; self.version = version; self.chosen = chosen.flatMap { UnsafePointer(strdup($0)) } }
    deinit { free(UnsafeMutableRawPointer(mutating: chosen)) }
}
public typealias sec_trust_t = SecTrustHolder
public typealias sec_certificate_t = SecCertificateHolder
public final class SecTrustHolder: @unchecked Sendable { let trust: SecTrust; init(_ trust: SecTrust) { self.trust = trust } }
public final class SecCertificateHolder: @unchecked Sendable { let certificate: SecCertificate; init(_ certificate: SecCertificate) { self.certificate = certificate } }
public typealias sec_identity_t = SecIdentityHolder
public final class SecIdentityHolder: @unchecked Sendable { let identity: SecIdentity, chain: [SecCertificate]; init(_ identity: SecIdentity, _ chain: [SecCertificate]) { self.identity = identity; self.chain = chain } }
public func sec_identity_create(_ identity: SecIdentity) -> sec_identity_t? { SecIdentityHolder(identity, []) }
/// `certificates` lead from the identity's own to a trusted one, with or without its own.
public func sec_identity_create_with_certificates(_ identity: SecIdentity, _ certificates: CFArray) -> sec_identity_t? { SecIdentityHolder(identity, certificates as? [SecCertificate] ?? []) }
public func sec_identity_copy_ref(_ identity: sec_identity_t) -> Unmanaged<SecIdentity>? { .passRetained(identity.identity) }
public func sec_identity_copy_certificates_ref(_ identity: sec_identity_t) -> Unmanaged<CFArray>? { .passRetained(identity.certificates as NSArray) }
/// What this side shows. A listener needs one, a client only if the server asks for it.
public func sec_protocol_options_set_local_identity(_ options: sec_protocol_options_t, _ identity: sec_identity_t) { options.identity = identity }
extension SecIdentityHolder {
    var certificates: [SecCertificate] {
        var own: SecCertificate?; SecIdentityCopyCertificate(identity, &own); guard let own else { return chain }
        let data = SecCertificateCopyData(own) as Data; return [own] + chain.filter { SecCertificateCopyData($0) as Data != data }
    }
    /// The key in the form that OpenSSL reads
    var key: Data? {
        var key: SecKey?; SecIdentityCopyPrivateKey(identity, &key)
        guard let key, let data = SecKeyCopyExternalRepresentation(key, nil) as Data? else { return nil }
        guard data.first == 4 else { return data }  // RSA comes in its own container. A curve's key is 04, x, y and the secret number.
        let size = (data.count - 1) / 3, curve: [UInt8]
        switch size { case 32: curve = [6, 8, 0x2A, 0x86, 0x48, 0xCE, 0x3D, 3, 1, 7]; case 48: curve = [6, 5, 0x2B, 0x81, 4, 0, 0x22]; case 66: curve = [6, 5, 0x2B, 0x81, 4, 0, 0x23]; default: return nil }
        func block(_ tag: UInt8, _ body: [UInt8]) -> [UInt8] { [tag] + (body.count < 128 ? [UInt8(body.count)] : body.count < 256 ? [0x81, UInt8(body.count)] : [0x82, UInt8(body.count >> 8), UInt8(body.count & 255)]) + body }
        let all = [UInt8](data)
        return Data(block(0x30, [2, 1, 1] + block(4, Array(all[(1 + 2 * size)...])) + block(0xA0, curve) + block(0xA1, block(3, [0] + all[..<(1 + 2 * size)]))))
    }
}
public func sec_trust_create(_ trust: SecTrust) -> sec_trust_t? { SecTrustHolder(trust) }
public func sec_trust_copy_ref(_ trust: sec_trust_t) -> Unmanaged<SecTrust> { .passRetained(trust.trust) }
public func sec_certificate_create(_ certificate: SecCertificate) -> sec_certificate_t? { SecCertificateHolder(certificate) }
public func sec_certificate_copy_ref(_ certificate: sec_certificate_t) -> Unmanaged<SecCertificate> { .passRetained(certificate.certificate) }
public typealias sec_protocol_verify_complete_t = (Bool) -> Void
public typealias sec_protocol_verify_t = (sec_protocol_metadata_t, sec_trust_t, @escaping sec_protocol_verify_complete_t) -> Void
/// The app decides about the other side's certificate, in place of the usual check.
public func sec_protocol_options_set_verify_block(_ options: sec_protocol_options_t, _ verify_block: @escaping sec_protocol_verify_t, _ verify_block_queue: DispatchQueue) { options.decide = (verify_block, verify_block_queue) }
/// The other side's own certificate comes first.
@discardableResult public func sec_protocol_metadata_access_peer_certificate_chain(_ metadata: sec_protocol_metadata_t, _ handler: (sec_certificate_t) -> Void) -> Bool {
    for one in metadata.certificates { handler(SecCertificateHolder(one)) }; return !metadata.certificates.isEmpty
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
#if !SIM_OBJC_RUNTIME // there Dispatch has it
/// The class behind DispatchData on Apple's systems
public typealias __DispatchData = DispatchData
#endif
public let TLS_PSK_WITH_AES_128_GCM_SHA256: Int = 0x00A8
/// Keys that both sides know in advance aren't used: a server that asks for one refuses the connection.
public func sec_protocol_options_add_pre_shared_key(_ options: sec_protocol_options_t, _ psk: __DispatchData, _ psk_identity: __DispatchData) {}
/// OpenSSL chooses among all it has.
public func sec_protocol_options_append_tls_ciphersuite(_ options: sec_protocol_options_t, _ ciphersuite: tls_ciphersuite_t) {}
public func sec_protocol_options_add_tls_application_protocol(_ options: sec_protocol_options_t, _ name: UnsafePointer<CChar>) { options.protocols.append(String(cString: name)) }
public func sec_protocol_options_set_tls_server_name(_ options: sec_protocol_options_t, _ name: UnsafePointer<CChar>) { options.serverName = String(cString: name) }
public func sec_protocol_options_set_min_tls_protocol_version(_ options: sec_protocol_options_t, _ version: tls_protocol_version_t) { options.least = version }
public func sec_protocol_options_set_max_tls_protocol_version(_ options: sec_protocol_options_t, _ version: tls_protocol_version_t) { options.most = version }
/// The older names, with Secure Transport's versions
public func sec_protocol_options_set_tls_min_version(_ options: sec_protocol_options_t, _ version: SSLProtocol) { options.least = version._version }
public func sec_protocol_options_set_tls_max_version(_ options: sec_protocol_options_t, _ version: SSLProtocol) { options.most = version._version }
public func sec_protocol_options_set_peer_authentication_required(_ options: sec_protocol_options_t, _ required: Bool) { options.verifies = required }
public func sec_protocol_metadata_get_negotiated_tls_protocol_version(_ metadata: sec_protocol_metadata_t) -> tls_protocol_version_t { metadata.version ?? .TLSv12 }
/// The string lives as long as the metadata.
public func sec_protocol_metadata_get_negotiated_protocol(_ metadata: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { metadata.chosen }

/// One side of a TLS connection. It turns bytes into other bytes, and the connection moves them. Used on the connection's queue.
final class TLSSide {
    private let tls: OpaquePointer, decide: (block: sec_protocol_verify_t, queue: DispatchQueue)?, name: String
    enum Decision { case open, asked, made }
    /// Whether the app has approved the other side's certificate. Made from the start when it doesn't ask to.
    var decision: Decision
    let metadata = NWProtocolTLS.Metadata()

    /// `serves` is for a connection that a listener has accepted.
    init?(_ options: SecProtocolOptions, _ endpoint: NWEndpoint, serves: Bool) {
        if serves {
            guard let identity = options.identity, let tls = Self.create(nil, false, options.verifies != true ? 0 : options.decide == nil ? 1 : 2, options, identity) else { return nil }
            self.tls = tls; name = ""; decide = options.verifies == true ? options.decide : nil; decision = decide == nil ? .made : .open
            return
        }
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
        guard !name.isEmpty, let tls = Self.create(name, isAddress, options.verifies != false && options.decide == nil ? 1 : 0, options, options.identity) else { return nil }
        self.tls = tls; self.name = name; decide = options.decide; decision = decide == nil ? .made : .open
    }
    private static func create(_ host: String?, _ isAddress: Bool, _ verify: Int32, _ options: SecProtocolOptions, _ identity: SecIdentityHolder?) -> OpaquePointer? {
        let list = options.protocols.flatMap { [UInt8(clamping: $0.utf8.count)] + $0.utf8.prefix(255) }, least = Int32(options.least?.rawValue ?? 0), most = Int32(options.most?.rawValue ?? 0)
        guard let identity else { return sim_tls_create(host, isAddress ? 1 : 0, verify, list, UInt32(list.count), least, most, nil) }
        guard let key = identity.key else { return nil }
        let all = identity.certificates.map { SecCertificateCopyData($0) as Data as NSData }, lengths = all.map(\.length)
        return withExtendedLifetime(all) { key.withUnsafeBytes { key in
            all.map { Optional($0.bytes.assumingMemoryBound(to: UInt8.self)) }.withUnsafeBufferPointer { pointers in lengths.withUnsafeBufferPointer { lengths in
                var who = sim_tls_identity(certificates: pointers.baseAddress, lengths: lengths.baseAddress, count: Int32(pointers.count), key: key.bindMemory(to: UInt8.self).baseAddress, key_length: key.count)
                return sim_tls_create(host, isAddress ? 1 : 0, verify, list, UInt32(list.count), least, most, &who)
            } }
        } }
    }
    deinit { sim_tls_free(tls) }

    /// nil when it needs more from the other side
    func handshake() -> Result<Void, NWError>? {
        switch sim_tls_handshake(tls) {
        case 1:
            var name: UnsafePointer<UInt8>?
            let n = sim_tls_protocol(tls, &name)
            let chosen = name.map { String(decoding: UnsafeBufferPointer(start: $0, count: Int(n)), as: UTF8.self) }
            metadata.securityProtocolMetadata = SecProtocolMetadata(version: tls_protocol_version_t(rawValue: UInt16(truncatingIfNeeded: sim_tls_version(tls))), chosen: chosen, certificates: certificates())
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
    private func certificates() -> [SecCertificate] {
        var out: [SecCertificate] = []
        while case let count = sim_tls_certificate(tls, Int32(out.count), nil, 0), count > 0 {
            var bytes = [UInt8](repeating: 0, count: Int(count)); sim_tls_certificate(tls, Int32(out.count), &bytes, count)
            guard let one = SecCertificateCreateWithData(nil, NSData(data: Data(bytes))) else { break }
            out.append(one)
        }
        return out
    }
    /// Asks the app about the certificates. The answer comes once, on any thread.
    func ask(_ answer: @escaping @Sendable (Bool) -> Void) {
        guard let decide, let about = metadata.securityProtocolMetadata as SecProtocolMetadata?, !about.certificates.isEmpty else { return answer(false) }
        var trust: SecTrust?; SecTrustCreateWithCertificates(about.certificates as NSArray, SecPolicyCreateSSL(true, name as NSString), &trust)
        guard let trust else { return answer(false) }
        let holder = SecTrustHolder(trust), once = Once(answer); nonisolated(unsafe) let block = decide.block
        decide.queue.async { block(about, holder) { once.say($0) } }
    }
    private final class Once: @unchecked Sendable {
        private let lock = NSLock(); private var answer: (@Sendable (Bool) -> Void)?
        init(_ answer: @escaping @Sendable (Bool) -> Void) { self.answer = answer }
        func say(_ yes: Bool) { let it = lock.withLock { defer { answer = nil }; return answer }; it?(yes) }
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
/// The string has to be freed by who asked for it, and there is none when nothing was agreed on.
public func sec_protocol_metadata_copy_negotiated_protocol(_ metadata: sec_protocol_metadata_t) -> UnsafePointer<CChar>? { metadata.chosen.flatMap { UnsafePointer(strdup($0)) } }
