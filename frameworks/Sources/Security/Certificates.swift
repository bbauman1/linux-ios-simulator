@_implementationOnly import CSecurity
import Foundation
import FoundationNetworking

func owned(_ bytes: SimBytes) -> Data? {
    guard let start = bytes.bytes else { return nil }
    defer { free(start) }
    return Data(bytes: start, count: bytes.count)
}
extension Data {
    func bytes<R>(_ body: (UnsafePointer<UInt8>, Int) -> R) -> R {
        withUnsafeBytes { raw in
            var none: UInt8 = 0
            return raw.isEmpty ? body(&none, 0) : body(raw.baseAddress!.assumingMemoryBound(to: UInt8.self), raw.count)
        }
    }
}
func digest(_ sha: Int32, _ data: Data) -> Data { data.bytes { owned(sim_digest(sha, $0, $1)) ?? Data() } }

public final class SecCertificate: Hashable, @unchecked Sendable {
    struct Info {
        var summary, commonName: String?
        var emails: [String]
        var issuer, subject, serial, publicKey: Data
        var publicKeyIsRSA: Bool
        var notBefore, notAfter: Date
    }
    let data: Data
    let info: Info

    init?(data: Data) {
        var raw = SimCertificateInfo()
        guard data.bytes({ sim_certificate_info($0, $1, &raw) }) else { return nil }
        defer { sim_certificate_info_free(&raw) }
        func copy(_ b: SimBytes) -> Data { b.bytes.map { Data(bytes: $0, count: b.count) } ?? Data() }
        func text(_ b: SimBytes) -> String? { b.bytes == nil ? nil : String(decoding: copy(b), as: UTF8.self) }
        self.data = data
        info = Info(
            summary: text(raw.summary), commonName: text(raw.commonName),
            emails: (text(raw.emails) ?? "").split(separator: "\n").map(String.init),
            issuer: copy(raw.issuer), subject: copy(raw.subject), serial: copy(raw.serial), publicKey: copy(raw.publicKey),
            publicKeyIsRSA: raw.publicKeyIsRSA, notBefore: Date(timeIntervalSince1970: TimeInterval(raw.notBefore)),
            notAfter: Date(timeIntervalSince1970: TimeInterval(raw.notAfter)))
    }
    public static func == (a: SecCertificate, b: SecCertificate) -> Bool { a.data == b.data }
    public func hash(into hasher: inout Hasher) { hasher.combine(data) }
}

@discardableResult public func SecCertificateCreateWithData(_ allocator: CFAllocator?, _ data: CFData) -> SecCertificate? { SecCertificate(data: data as Data) }
@discardableResult public func SecCertificateCopyData(_ certificate: SecCertificate) -> CFData { certificate.data as NSData }
@discardableResult public func SecCertificateCopySubjectSummary(_ certificate: SecCertificate) -> CFString? { certificate.info.summary.map { $0 as NSString } }
@discardableResult public func SecCertificateCopySerialNumberData(_ certificate: SecCertificate, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFData? {
    certificate.info.serial as NSData
}
@discardableResult public func SecCertificateCopyNormalizedIssuerSequence(_ certificate: SecCertificate) -> CFData? { certificate.info.issuer as NSData }
@discardableResult public func SecCertificateCopyNormalizedSubjectSequence(_ certificate: SecCertificate) -> CFData? { certificate.info.subject as NSData }
@discardableResult public func SecCertificateCopyNotValidBeforeDate(_ certificate: SecCertificate) -> CFDate? { certificate.info.notBefore as NSDate }
@discardableResult public func SecCertificateCopyNotValidAfterDate(_ certificate: SecCertificate) -> CFDate? { certificate.info.notAfter as NSDate }
@discardableResult public func SecCertificateCopyKey(_ certificate: SecCertificate) -> SecKey? {
    SecKey(data: certificate.info.publicKey, isRSA: certificate.info.publicKeyIsRSA, isPrivate: false)
}
@discardableResult public func SecCertificateCopyCommonName(_ certificate: SecCertificate, _ commonName: UnsafeMutablePointer<CFString?>) -> OSStatus {
    commonName.pointee = certificate.info.commonName.map { $0 as NSString }
    return errSecSuccess
}
@discardableResult public func SecCertificateCopyEmailAddresses(_ certificate: SecCertificate, _ emails: UnsafeMutablePointer<CFArray?>) -> OSStatus {
    emails.pointee = certificate.info.emails as NSArray
    return errSecSuccess
}

public final class SecIdentity: Sendable, Hashable {
    public static func == (a: SecIdentity, b: SecIdentity) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    let certificate: SecCertificate
    let key: SecKey
    init(certificate: SecCertificate, key: SecKey) { self.certificate = certificate; self.key = key }
}
@discardableResult public func SecIdentityCopyCertificate(_ identity: SecIdentity, _ certificate: UnsafeMutablePointer<SecCertificate?>) -> OSStatus {
    certificate.pointee = identity.certificate
    return errSecSuccess
}
@discardableResult public func SecIdentityCopyPrivateKey(_ identity: SecIdentity, _ key: UnsafeMutablePointer<SecKey?>) -> OSStatus {
    key.pointee = identity.key
    return errSecSuccess
}

@discardableResult public func SecPKCS12Import(_ data: CFData, _ options: CFDictionary, _ items: UnsafeMutablePointer<CFArray?>) -> OSStatus {
    guard let password = (options as? [String: Any])?["passphrase"] as? String else { return errSecAuthFailed }
    var raw = SimIdentity()
    let ok = (data as Data).bytes { sim_pkcs12($0, $1, password, &raw) }
    let key = owned(raw.key), certificates = owned(raw.chain).map(splitDER) ?? []
    guard ok, let key, let leaf = certificates.first, let privateKey = SecKey(data: key, isRSA: raw.keyIsRSA, isPrivate: true) else {
        return errSecPkcs12VerifyFailure
    }
    var trust: SecTrust?
    SecTrustCreateWithCertificates(certificates as NSArray, SecPolicyCreateBasicX509(), &trust)
    let entry: [String: Any] = [
        "identity": SecIdentity(certificate: leaf, key: privateKey), "chain": certificates, "trust": trust!]
    items.pointee = [entry] as NSArray
    return errSecSuccess
}

/// Splits certificates that follow each other, by the length at the start of each.
func splitDER(_ data: Data) -> [SecCertificate] {
    var out: [SecCertificate] = [], rest = data[...]
    while rest.count > 4 {
        let bytes = [UInt8](rest.prefix(6)), extra = bytes[1] & 0x80 == 0 ? 0 : Int(bytes[1] & 0x7f)
        guard extra <= 4 else { break }
        let length = extra == 0 ? Int(bytes[1]) : bytes[2..<(2 + extra)].reduce(0) { $0 << 8 | Int($1) }
        let whole = 2 + extra + length
        guard rest.count >= whole else { break }
        if let certificate = SecCertificate(data: Data(rest.prefix(whole))) { out.append(certificate) }
        rest = rest.dropFirst(whole)
    }
    return out
}

public final class SecPolicy: Hashable, Sendable {
    public static func == (a: SecPolicy, b: SecPolicy) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    let isTLS: Bool
    let hostName: String?
    /// Nothing here can ask whether a certificate was revoked, so a policy that insists on an answer always fails.
    let needsRevocationAnswer: Bool
    init(isTLS: Bool, hostName: String?, needsRevocationAnswer: Bool = false) { self.isTLS = isTLS; self.hostName = hostName; self.needsRevocationAnswer = needsRevocationAnswer }
}
@discardableResult public func SecPolicyCreateRevocation(_ flags: CFOptionFlags) -> SecPolicy? {
    SecPolicy(isTLS: false, hostName: nil, needsRevocationAnswer: flags & kSecRevocationRequirePositiveResponse != 0)
}
@discardableResult public func SecPolicyCreateBasicX509() -> SecPolicy { SecPolicy(isTLS: false, hostName: nil) }
@discardableResult public func SecPolicyCreateSSL(_ server: Bool, _ hostname: CFString?) -> SecPolicy {
    SecPolicy(isTLS: server, hostName: hostname.map { $0 as String })
}

public enum SecTrustResultType: UInt32, Sendable {
    case invalid = 0, proceed = 1, deny = 3, unspecified = 4, recoverableTrustFailure = 5, fatalTrustFailure = 6, otherError = 7
}

public final class SecTrust: Hashable, @unchecked Sendable {
    public static func == (a: SecTrust, b: SecTrust) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    fileprivate let lock = NSLock()
    fileprivate let certificates: [SecCertificate]
    fileprivate var policies: [SecPolicy]
    fileprivate var anchors: [SecCertificate]?
    fileprivate var anchorsOnly = true  // applies only once anchors are set
    fileprivate var date: Date?
    fileprivate var evaluated: (status: OSStatus, chain: [SecCertificate])?

    init(certificates: [SecCertificate], policies: [SecPolicy]) { self.certificates = certificates; self.policies = policies }

    /// This machine's own list of authorities stands in for the ones that iOS ships.
    private static let system: [SecCertificate] = {
        let files = ["/etc/ssl/certs/ca-certificates.crt", "/etc/pki/tls/certs/ca-bundle.crt", "/etc/ssl/cert.pem"]
        let preferred = ProcessInfo.processInfo.environment["SSL_CERT_FILE"].map { [$0] } ?? []
        guard let pem = (preferred + files).lazy.compactMap({ try? Data(contentsOf: URL(fileURLWithPath: $0)) }).first else { return [] }
        return pem.bytes { owned(sim_pem_to_der($0, $1)) }.map(splitDER) ?? []
    }()

    fileprivate func change(_ body: (SecTrust) -> Void) -> OSStatus {
        lock.withLock { body(self); evaluated = nil }
        return errSecSuccess
    }

    fileprivate func evaluate() -> (status: OSStatus, chain: [SecCertificate]) {
        lock.withLock {
            if let evaluated { return evaluated }
            let roots = (anchors ?? []) + (anchors == nil || !anchorsOnly ? Self.system : [])
            let time = Int64((date ?? Date()).timeIntervalSince1970)
            var result: (status: OSStatus, chain: [SecCertificate]) = (errSecSuccess, [])
            for policy in policies {
                var bytes = SimBytes(), count = 0
                let status = Self.withSpans(certificates) { mine in
                    Self.withSpans(roots) { roots in
                        sim_trust_evaluate(mine.baseAddress, mine.count, roots.baseAddress, roots.count, policy.isTLS, policy.hostName, time, &bytes, &count)
                    }
                }
                let chain = owned(bytes).map(splitDER) ?? []
                result = (status == SimTrustOK && policy.needsRevocationAnswer ? errSecIncompleteCertRevocationCheck : Self.code(status), chain.isEmpty ? Array(certificates.prefix(1)) : chain)
                if result.status != errSecSuccess { break }
            }
            evaluated = result
            return result
        }
    }
    private static func code(_ result: SimTrustResult) -> OSStatus {
        switch result {
        case SimTrustOK: errSecSuccess
        case SimTrustExpired: errSecCertificateExpired
        case SimTrustNotYetValid: errSecCertificateNotValidYet
        case SimTrustHostName: errSecHostNameMismatch
        case SimTrustInvalidInput: errSecParam
        default: errSecNotTrusted
        }
    }
    private static func withSpans<R>(_ list: [SecCertificate], _ body: (UnsafeBufferPointer<SimSpan>) -> R) -> R {
        let copies = list.map { certificate -> UnsafeMutableBufferPointer<UInt8> in
            let copy = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: certificate.data.count)
            _ = copy.initialize(from: certificate.data)
            return copy
        }
        defer { copies.forEach { $0.deallocate() } }
        return copies.map { SimSpan(bytes: $0.baseAddress, count: $0.count) }.withUnsafeBufferPointer(body)
    }
}

@discardableResult public func SecTrustCreateWithCertificates(_ certificates: CFTypeRef, _ policies: CFTypeRef?, _ trust: UnsafeMutablePointer<SecTrust?>) -> OSStatus {
    let list = (certificates as? SecCertificate).map { [$0] } ?? (certificates as? NSArray)?.compactMap { $0 as? SecCertificate } ?? []
    guard !list.isEmpty else { return errSecParam }
    trust.pointee = SecTrust(certificates: list, policies: policyList(policies))
    return errSecSuccess
}
private func policyList(_ value: CFTypeRef?) -> [SecPolicy] {
    let list = (value as? SecPolicy).map { [$0] } ?? (value as? NSArray)?.compactMap { $0 as? SecPolicy } ?? []
    return list.isEmpty ? [SecPolicyCreateBasicX509()] : list
}
@discardableResult public func SecTrustSetPolicies(_ trust: SecTrust, _ policies: CFTypeRef) -> OSStatus { trust.change { $0.policies = policyList(policies) } }
@discardableResult public func SecTrustSetAnchorCertificates(_ trust: SecTrust, _ anchors: CFArray?) -> OSStatus {
    trust.change { $0.anchors = anchors?.compactMap { $0 as? SecCertificate }; $0.anchorsOnly = true }
}
@discardableResult public func SecTrustSetAnchorCertificatesOnly(_ trust: SecTrust, _ only: Bool) -> OSStatus { trust.change { $0.anchorsOnly = only } }
@discardableResult public func SecTrustSetVerifyDate(_ trust: SecTrust, _ date: CFDate) -> OSStatus { trust.change { $0.date = date as Date } }
/// Nothing is ever fetched here, so there is nothing to switch off.
@discardableResult public func SecTrustSetNetworkFetchAllowed(_ trust: SecTrust, _ allowed: Bool) -> OSStatus { errSecSuccess }

@discardableResult public func SecTrustEvaluateWithError(_ trust: SecTrust, _ error: UnsafeMutablePointer<CFError?>?) -> Bool {
    let status = trust.evaluate().status
    guard status != errSecSuccess else { return true }
    let name = trust.certificates[0].info.summary ?? "certificate"
    let reason = switch status {
    case errSecCertificateExpired: "certificate is expired"
    case errSecCertificateNotValidYet: "certificate is not valid yet"
    case errSecHostNameMismatch: "certificate name does not match input"
    case errSecIncompleteCertRevocationCheck: "certificate revocation check did not complete"
    default: "certificate is not trusted"
    }
    error?.pointee = failure(status, "“\(name)” \(reason)")
    return false
}
public typealias SecTrustCallback = @Sendable (SecTrust, SecTrustResultType) -> Void
@discardableResult public func SecTrustEvaluateAsync(_ trust: SecTrust, _ queue: DispatchQueue?, _ result: @escaping SecTrustCallback) -> OSStatus {
    (queue ?? .global()).async {
        var type = SecTrustResultType.invalid
        SecTrustEvaluate(trust, &type)
        result(trust, type)
    }
    return errSecSuccess
}
@discardableResult
public func SecTrustEvaluateAsyncWithError(
    _ trust: SecTrust, _ queue: DispatchQueue, _ result: @escaping @Sendable (SecTrust, Bool, CFError?) -> Void
) -> OSStatus {
    queue.async {
        var error: CFError?
        let ok = SecTrustEvaluateWithError(trust, &error)
        result(trust, ok, error)
    }
    return errSecSuccess
}
@discardableResult public func SecTrustGetTrustResult(_ trust: SecTrust, _ result: UnsafeMutablePointer<SecTrustResultType>) -> OSStatus {
    let state = trust.lock.withLock { trust.evaluated?.status }
    result.pointee = state == nil ? .invalid : state == errSecSuccess ? .unspecified : .recoverableTrustFailure
    return errSecSuccess
}
@discardableResult public func SecTrustCopyCertificateChain(_ trust: SecTrust) -> CFArray? { trust.evaluate().chain as NSArray }
@discardableResult public func SecTrustGetCertificateCount(_ trust: SecTrust) -> CFIndex { trust.evaluate().chain.count }
@discardableResult public func SecTrustGetCertificateAtIndex(_ trust: SecTrust, _ index: CFIndex) -> SecCertificate? {
    let chain = trust.evaluate().chain
    return chain.indices.contains(index) ? chain[index] : nil
}
@discardableResult public func SecTrustCopyKey(_ trust: SecTrust) -> SecKey? { SecCertificateCopyKey(trust.certificates[0]) }
@available(*, deprecated, renamed: "SecTrustCopyKey")
@discardableResult public func SecTrustCopyPublicKey(_ trust: SecTrust) -> SecKey? { SecTrustCopyKey(trust) }
@available(*, deprecated, renamed: "SecTrustEvaluateWithError")
@discardableResult public func SecTrustEvaluate(_ trust: SecTrust, _ result: UnsafeMutablePointer<SecTrustResultType>) -> OSStatus { SecTrustGetTrustResult(trust, result) }

// MARK: Passwords shared with websites. There is no iCloud Keychain, so there are none.
@preconcurrency @discardableResult public func SecAddSharedWebCredential(_ domain: CFString, _ account: CFString, _ password: CFString?, _ completion: @escaping @Sendable (CFError?) -> Void) {
    DispatchQueue.global().async { completion(failure(errSecNotAvailable, "shared web credentials are not available")) }
}
@preconcurrency @discardableResult public func SecRequestSharedWebCredential(_ domain: CFString?, _ account: CFString?, _ completion: @escaping @Sendable (CFArray?, CFError?) -> Void) {
    DispatchQueue.global().async { completion(nil, failure(errSecItemNotFound, "no matching items found")) }
}
@discardableResult public func SecCreateSharedWebCredentialPassword() -> CFString? {
    let letters = Array("abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    return (0..<4).map { _ in String((0..<3).map { _ in letters.randomElement()! }) }.joined(separator: "-") as NSString
}

// MARK: Certificates of servers. URLSession on Linux checks them by itself and never asks the app.
extension URLProtectionSpace { public var serverTrust: SecTrust? { nil } }
extension URLCredential {
    public convenience init(trust: SecTrust) { self.init(user: "", password: "", persistence: .none) }
    public convenience init(identity: SecIdentity, certificates: [Any]?, persistence: URLCredential.Persistence) { self.init(user: "", password: "", persistence: persistence) }
}
