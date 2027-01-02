@_implementationOnly import CSecurity
import Foundation

public final class SecKey: Hashable, @unchecked Sendable {
    let data: Data       // Apple's external format
    let publicData: Data
    let isRSA, isPrivate: Bool
    let bits: Int
    let attributes: [String: Any]

    init?(data: Data, isRSA: Bool, isPrivate: Bool, attributes: [String: Any] = [:]) {
        var bits: Int32 = 0
        guard data.bytes({ sim_key_check(isRSA, isPrivate, $0, $1, &bits) }),
              let publicData = data.bytes({ owned(sim_key_public(isRSA, $0, $1)) }) else { return nil }
        (self.data, self.publicData, self.isRSA, self.isPrivate, self.bits) = (data, publicData, isRSA, isPrivate, Int(bits))
        self.attributes = attributes
    }
    public static func == (a: SecKey, b: SecKey) -> Bool { a.data == b.data }
    public func hash(into hasher: inout Hasher) { hasher.combine(data) }

    var blockSize: Int { (bits + 7) / 8 }
}

private typealias ErrorOut = UnsafeMutablePointer<Unmanaged<CFError>?>?
private func fail<T>(_ error: ErrorOut, _ status: OSStatus) -> T? {
    error?.pointee = .passRetained(failure(status))
    return nil
}
/// `42` is RSA and `73` is EC, as text or as a number.
private func isRSA(_ attributes: [String: Any]) -> Bool? {
    switch (attributes["type"] as? String) ?? (attributes["type"] as? Int).map(String.init) {
    case "42": true
    case "73": false
    default: nil
    }
}

@discardableResult public func SecKeyCreateRandomKey(_ parameters: CFDictionary, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> SecKey? {
    let attributes = parameters as? [String: Any] ?? [:]
    // There is no Secure Enclave here; saying so lets apps take the path they have for devices without one.
    guard attributes["tkid"] == nil else { return fail(error, errSecUnimplemented) }
    guard let rsa = isRSA(attributes), let bits = (attributes["bsiz"] as? Int) ?? (attributes["bsiz"] as? String).flatMap({ Int($0) }),
          !rsa || (1024...8192).contains(bits), let data = owned(sim_key_generate(rsa, Int32(bits))),
          let key = SecKey(data: data, isRSA: rsa, isPrivate: true, attributes: attributes) else { return fail(error, errSecParam) }
    let own = attributes["private"] as? [String: Any] ?? [:]
    if (own["perm"] ?? attributes["perm"]) as? Bool == true {
        var item: [String: Any] = ["class": "keys", "v_Ref": key]
        for name in ["atag", "labl", "agrp", "pdmn", "accc"] { item[name] = own[name] ?? attributes[name] }
        let status = SecItemAdd(item as NSDictionary, nil)
        guard status == errSecSuccess else { return fail(error, status) }
    }
    return key
}
@discardableResult public func SecKeyCreateWithData(_ keyData: CFData, _ attributes: CFDictionary, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> SecKey? {
    let values = attributes as? [String: Any] ?? [:]
    guard let rsa = isRSA(values), let kind = (values["kcls"] as? String) ?? (values["kcls"] as? Int).map(String.init),
          let key = SecKey(data: keyData as Data, isRSA: rsa, isPrivate: kind == "1", attributes: values) else { return fail(error, errSecParam) }
    return key
}
@discardableResult public func SecKeyCopyExternalRepresentation(_ key: SecKey, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFData? { key.data as NSData }
@discardableResult public func SecKeyCopyPublicKey(_ key: SecKey) -> SecKey? {
    key.isPrivate ? SecKey(data: key.publicData, isRSA: key.isRSA, isPrivate: false) : key
}
@discardableResult public func SecKeyGetBlockSize(_ key: SecKey) -> Int { key.blockSize }
@discardableResult public func SecKeyCopyAttributes(_ key: SecKey) -> CFDictionary? {
    var out = key.attributes.filter { $0.key != "private" && $0.key != "public" }
    out["type"] = key.isRSA ? "42" : "73"
    out["kcls"] = key.isPrivate ? "1" : "0"
    out["bsiz"] = key.bits; out["esiz"] = key.bits
    out["klbl"] = digest(1, key.publicData)
    out["v_Data"] = key.data
    return out as NSDictionary
}

public enum SecKeyOperationType: Int, Sendable { case sign, verify, encrypt, decrypt, keyExchange }

public struct SecKeyAlgorithm: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }

    enum Kind { case signature(rsa: Bool, SimPadding), encryption(SimPadding), exchange, hybrid(rsa: Bool) }
    /// What the name says: the kind, the digest, and whether the caller has hashed the message already.
    var parts: (kind: Kind, sha: Int32, isDigest: Bool)? {
        let name = rawValue
        let sha = [512, 384, 256, 224, 1].first { name.contains("SHA\($0)") } ?? 0
        let isRaw = name.hasSuffix(":raw"), isDigest = isRaw || name.contains(":digest")
        if name.contains(":sign:RSA") { return (.signature(rsa: true, name.contains("PSS") ? SimPadPSS : isRaw ? SimPadNone : SimPadPKCS1), Int32(sha), isDigest) }
        if name.contains(":sign:ECDSA") { return (.signature(rsa: false, SimPadNone), Int32(sha), isDigest) }
        if name.contains(":AESGCM") { return (.hybrid(rsa: name.contains(":RSA")), Int32(sha), false) }
        if name.contains(":encrypt:RSA") {
            return (.encryption(name.contains("OAEP") ? SimPadOAEP : name.contains("PKCS1") ? SimPadPKCS1 : SimPadNone), Int32(sha), false)
        }
        return name.hasPrefix("algid:keyexchange:ECDH") ? (.exchange, Int32(sha), false) : nil
    }

    /// Nothing added: the data is as long as the key.
    public static let rsaSignatureRaw = Self(rawValue: "algid:sign:RSA:raw")
    /// For a digest that has its algorithm in front already.
    public static let rsaSignatureDigestPKCS1v15Raw = Self(rawValue: "algid:sign:RSA:digest-PKCS1v15")
    public static let rsaSignatureMessagePKCS1v15SHA1 = Self(rawValue: "algid:sign:RSA:message-PKCS1v15:SHA1")
    public static let rsaSignatureMessagePSSSHA1 = Self(rawValue: "algid:sign:RSA:message-PSS:SHA1:SHA1:20")
    public static let ecdsaSignatureMessageX962SHA1 = Self(rawValue: "algid:sign:ECDSA:message-X962:SHA1")
    public static let rsaSignatureDigestPKCS1v15SHA1 = Self(rawValue: "algid:sign:RSA:digest-PKCS1v15:SHA1")
    public static let rsaSignatureDigestPSSSHA1 = Self(rawValue: "algid:sign:RSA:digest-PSS:SHA1:SHA1:20")
    public static let ecdsaSignatureDigestX962SHA1 = Self(rawValue: "algid:sign:ECDSA:digest-X962:SHA1")
    public static let rsaEncryptionOAEPSHA1 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA1")
    public static let rsaSignatureMessagePKCS1v15SHA224 = Self(rawValue: "algid:sign:RSA:message-PKCS1v15:SHA224")
    public static let rsaSignatureMessagePSSSHA224 = Self(rawValue: "algid:sign:RSA:message-PSS:SHA224:SHA224:24")
    public static let ecdsaSignatureMessageX962SHA224 = Self(rawValue: "algid:sign:ECDSA:message-X962:SHA224")
    public static let rsaSignatureDigestPKCS1v15SHA224 = Self(rawValue: "algid:sign:RSA:digest-PKCS1v15:SHA224")
    public static let rsaSignatureDigestPSSSHA224 = Self(rawValue: "algid:sign:RSA:digest-PSS:SHA224:SHA224:24")
    public static let ecdsaSignatureDigestX962SHA224 = Self(rawValue: "algid:sign:ECDSA:digest-X962:SHA224")
    public static let rsaEncryptionOAEPSHA224 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA224")
    public static let rsaSignatureMessagePKCS1v15SHA256 = Self(rawValue: "algid:sign:RSA:message-PKCS1v15:SHA256")
    public static let rsaSignatureMessagePSSSHA256 = Self(rawValue: "algid:sign:RSA:message-PSS:SHA256:SHA256:32")
    public static let ecdsaSignatureMessageX962SHA256 = Self(rawValue: "algid:sign:ECDSA:message-X962:SHA256")
    public static let rsaSignatureDigestPKCS1v15SHA256 = Self(rawValue: "algid:sign:RSA:digest-PKCS1v15:SHA256")
    public static let rsaSignatureDigestPSSSHA256 = Self(rawValue: "algid:sign:RSA:digest-PSS:SHA256:SHA256:32")
    public static let ecdsaSignatureDigestX962SHA256 = Self(rawValue: "algid:sign:ECDSA:digest-X962:SHA256")
    public static let rsaEncryptionOAEPSHA256 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA256")
    public static let rsaSignatureMessagePKCS1v15SHA384 = Self(rawValue: "algid:sign:RSA:message-PKCS1v15:SHA384")
    public static let rsaSignatureMessagePSSSHA384 = Self(rawValue: "algid:sign:RSA:message-PSS:SHA384:SHA384:48")
    public static let ecdsaSignatureMessageX962SHA384 = Self(rawValue: "algid:sign:ECDSA:message-X962:SHA384")
    public static let rsaSignatureDigestPKCS1v15SHA384 = Self(rawValue: "algid:sign:RSA:digest-PKCS1v15:SHA384")
    public static let rsaSignatureDigestPSSSHA384 = Self(rawValue: "algid:sign:RSA:digest-PSS:SHA384:SHA384:48")
    public static let ecdsaSignatureDigestX962SHA384 = Self(rawValue: "algid:sign:ECDSA:digest-X962:SHA384")
    public static let rsaEncryptionOAEPSHA384 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA384")
    public static let rsaSignatureMessagePKCS1v15SHA512 = Self(rawValue: "algid:sign:RSA:message-PKCS1v15:SHA512")
    public static let rsaSignatureMessagePSSSHA512 = Self(rawValue: "algid:sign:RSA:message-PSS:SHA512:SHA512:64")
    public static let ecdsaSignatureMessageX962SHA512 = Self(rawValue: "algid:sign:ECDSA:message-X962:SHA512")
    public static let rsaSignatureDigestPKCS1v15SHA512 = Self(rawValue: "algid:sign:RSA:digest-PKCS1v15:SHA512")
    public static let rsaSignatureDigestPSSSHA512 = Self(rawValue: "algid:sign:RSA:digest-PSS:SHA512:SHA512:64")
    public static let ecdsaSignatureDigestX962SHA512 = Self(rawValue: "algid:sign:ECDSA:digest-X962:SHA512")
    public static let rsaEncryptionOAEPSHA512 = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA512")
    public static let rsaEncryptionPKCS1 = Self(rawValue: "algid:encrypt:RSA:PKCS1")
    public static let rsaEncryptionRaw = Self(rawValue: "algid:encrypt:RSA:raw")
    public static let ecdhKeyExchangeStandard = Self(rawValue: "algid:keyexchange:ECDH")
    public static let ecdhKeyExchangeCofactor = Self(rawValue: "algid:keyexchange:ECDHC")
}

@discardableResult public func SecKeyIsAlgorithmSupported(_ key: SecKey, _ operation: SecKeyOperationType, _ algorithm: SecKeyAlgorithm) -> Bool {
    guard let parts = algorithm.parts else { return false }
    switch (parts.kind, operation) {
    case (.signature(let rsa, _), .sign): return key.isRSA == rsa && key.isPrivate
    case (.signature(let rsa, _), .verify): return key.isRSA == rsa
    case (.encryption, .encrypt): return key.isRSA && !key.isPrivate
    case (.encryption, .decrypt): return key.isRSA && key.isPrivate
    case (.hybrid(let rsa), .encrypt): return key.isRSA == rsa && !key.isPrivate
    case (.hybrid(let rsa), .decrypt): return key.isRSA == rsa && key.isPrivate
    case (.exchange, .keyExchange): return !key.isRSA && key.isPrivate
    default: return false
    }
}

public func SecKeyCreateSignature(
    _ key: SecKey, _ algorithm: SecKeyAlgorithm, _ dataToSign: CFData, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?
) -> CFData? {
    guard SecKeyIsAlgorithmSupported(key, .sign, algorithm), let parts = algorithm.parts, case .signature(let rsa, let padding) = parts.kind else {
        return fail(error, errSecParam)
    }
    let hash = parts.isDigest ? dataToSign as Data : digest(parts.sha, dataToSign as Data)
    let signature = key.data.bytes { k, kn in hash.bytes { h, hn in owned(sim_key_sign(rsa, k, kn, padding, parts.sha, h, hn)) } }.flatMap { algorithm.isPlain ? plain($0, key.blockSize) : $0 }
    return signature.map { $0 as NSData } ?? fail(error, errSecParam)
}

public func SecKeyVerifySignature(
    _ key: SecKey, _ algorithm: SecKeyAlgorithm, _ signedData: CFData, _ signature: CFData, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?
) -> Bool {
    guard SecKeyIsAlgorithmSupported(key, .verify, algorithm), let parts = algorithm.parts, case .signature(let rsa, let padding) = parts.kind else {
        error?.pointee = .passRetained(failure(errSecParam))
        return false
    }
    let hash = parts.isDigest ? signedData as Data : digest(parts.sha, signedData as Data)
    let signature = algorithm.isPlain ? der(signature as Data) : signature as Data
    let ok = key.data.bytes { k, kn in
        hash.bytes { h, hn in signature.bytes { s, sn in sim_key_verify(rsa, k, kn, padding, parts.sha, h, hn, s, sn) } }
    }
    if !ok { error?.pointee = .passRetained(failure(errSecVerifyFailed, "The signature does not match.")) }
    return ok
}

private func crypt(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ data: CFData, _ operation: SecKeyOperationType, _ error: ErrorOut) -> CFData? {
    guard SecKeyIsAlgorithmSupported(key, operation, algorithm), let parts = algorithm.parts else { return fail(error, errSecParam) }
    if case .hybrid = parts.kind {
        let out = operation == .encrypt ? seal(key, algorithm, data as Data) : open(key, algorithm, data as Data)
        return out.map { $0 as NSData } ?? fail(error, operation == .encrypt ? errSecParam : errSecDecode)
    }
    guard case .encryption(let padding) = parts.kind else { return fail(error, errSecParam) }
    let out = key.data.bytes { k, kn in
        (data as Data).bytes { d, dn in owned(sim_key_crypt(operation == .encrypt, k, kn, padding, parts.sha, d, dn)) }
    }
    return out.map { $0 as NSData } ?? fail(error, operation == .encrypt ? errSecParam : errSecDecode)
}
public func SecKeyCreateEncryptedData(
    _ key: SecKey, _ algorithm: SecKeyAlgorithm, _ plaintext: CFData, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?
) -> CFData? { crypt(key, algorithm, plaintext, .encrypt, error) }
public func SecKeyCreateDecryptedData(
    _ key: SecKey, _ algorithm: SecKeyAlgorithm, _ ciphertext: CFData, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?
) -> CFData? { crypt(key, algorithm, ciphertext, .decrypt, error) }

public func SecKeyCopyKeyExchangeResult(
    _ privateKey: SecKey, _ algorithm: SecKeyAlgorithm, _ publicKey: SecKey, _ parameters: CFDictionary, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?
) -> CFData? {
    guard SecKeyIsAlgorithmSupported(privateKey, .keyExchange, algorithm), !publicKey.isRSA else { return fail(error, errSecParam) }
    let secret = privateKey.data.bytes { k, kn in publicKey.publicData.bytes { p, pn in owned(sim_key_agree(k, kn, p, pn)) } }
    guard let secret, let sha = algorithm.parts?.sha, sha != 0 else { return secret.map { $0 as NSData } ?? fail(error, errSecParam) }
    let wanted = parameters as? [String: Any] ?? [:]
    guard let size = wanted["requestedSize"] as? Int ?? (wanted["requestedSize"] as? NSNumber)?.intValue, size > 0 else { return fail(error, errSecParam) }
    return stretch(secret, sha, size, wanted["sharedInfo"] as? Data ?? (wanted["sharedInfo"] as? NSData).map { $0 as Data } ?? Data()) as NSData
}
