@_implementationOnly import CSecurity
import Foundation

// Encryption with a key for one message, which the other side's key protects: what apps use with keys of the Secure
// Enclave. The layouts are the ones that Apple's results have, so that a server can read them:
// - EC: the public key made for this message, then the text, then a tag of 16 bytes. X9.63 makes the AES key from what
//   both keys agree on and from that public key. The names with VariableIV also take the nonce from there, in the others it is zero.
// - RSA: the AES key, encrypted with OAEP, then text and tag. The nonce is zero, and the tag covers the public key too.

extension SecKeyAlgorithm {
    public static let ecdhKeyExchangeCofactorX963SHA1 = Self(rawValue: "algid:keyexchange:ECDHC:KDFX963:SHA1")
    public static let ecdhKeyExchangeCofactorX963SHA224 = Self(rawValue: "algid:keyexchange:ECDHC:KDFX963:SHA224")
    public static let ecdhKeyExchangeCofactorX963SHA256 = Self(rawValue: "algid:keyexchange:ECDHC:KDFX963:SHA256")
    public static let ecdhKeyExchangeCofactorX963SHA384 = Self(rawValue: "algid:keyexchange:ECDHC:KDFX963:SHA384")
    public static let ecdhKeyExchangeCofactorX963SHA512 = Self(rawValue: "algid:keyexchange:ECDHC:KDFX963:SHA512")
    public static let ecdhKeyExchangeStandardX963SHA1 = Self(rawValue: "algid:keyexchange:ECDH:KDFX963:SHA1")
    public static let ecdhKeyExchangeStandardX963SHA224 = Self(rawValue: "algid:keyexchange:ECDH:KDFX963:SHA224")
    public static let ecdhKeyExchangeStandardX963SHA256 = Self(rawValue: "algid:keyexchange:ECDH:KDFX963:SHA256")
    public static let ecdhKeyExchangeStandardX963SHA384 = Self(rawValue: "algid:keyexchange:ECDH:KDFX963:SHA384")
    public static let ecdhKeyExchangeStandardX963SHA512 = Self(rawValue: "algid:keyexchange:ECDH:KDFX963:SHA512")
    public static let ecdsaSignatureDigestRFC4754 = Self(rawValue: "algid:sign:ECDSA:digest-RFC4754")
    public static let ecdsaSignatureDigestRFC4754SHA1 = Self(rawValue: "algid:sign:ECDSA:digest-RFC4754:SHA1")
    public static let ecdsaSignatureDigestRFC4754SHA224 = Self(rawValue: "algid:sign:ECDSA:digest-RFC4754:SHA224")
    public static let ecdsaSignatureDigestRFC4754SHA256 = Self(rawValue: "algid:sign:ECDSA:digest-RFC4754:SHA256")
    public static let ecdsaSignatureDigestRFC4754SHA384 = Self(rawValue: "algid:sign:ECDSA:digest-RFC4754:SHA384")
    public static let ecdsaSignatureDigestRFC4754SHA512 = Self(rawValue: "algid:sign:ECDSA:digest-RFC4754:SHA512")
    public static let ecdsaSignatureDigestX962 = Self(rawValue: "algid:sign:ECDSA:digest-X962")
    public static let ecdsaSignatureMessageRFC4754SHA1 = Self(rawValue: "algid:sign:ECDSA:message-RFC4754:SHA1")
    public static let ecdsaSignatureMessageRFC4754SHA224 = Self(rawValue: "algid:sign:ECDSA:message-RFC4754:SHA224")
    public static let ecdsaSignatureMessageRFC4754SHA256 = Self(rawValue: "algid:sign:ECDSA:message-RFC4754:SHA256")
    public static let ecdsaSignatureMessageRFC4754SHA384 = Self(rawValue: "algid:sign:ECDSA:message-RFC4754:SHA384")
    public static let ecdsaSignatureMessageRFC4754SHA512 = Self(rawValue: "algid:sign:ECDSA:message-RFC4754:SHA512")
    public static let ecdsaSignatureRFC4754 = Self(rawValue: "algid:sign:ECDSA:RFC4754")
    public static let eciesEncryptionCofactorVariableIVX963SHA224AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA224:AESGCM-KDFIV")
    public static let eciesEncryptionCofactorVariableIVX963SHA256AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA256:AESGCM-KDFIV")
    public static let eciesEncryptionCofactorVariableIVX963SHA384AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA384:AESGCM-KDFIV")
    public static let eciesEncryptionCofactorVariableIVX963SHA512AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA512:AESGCM-KDFIV")
    public static let eciesEncryptionCofactorX963SHA1AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA1:AESGCM")
    public static let eciesEncryptionCofactorX963SHA224AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA224:AESGCM")
    public static let eciesEncryptionCofactorX963SHA256AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA256:AESGCM")
    public static let eciesEncryptionCofactorX963SHA384AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA384:AESGCM")
    public static let eciesEncryptionCofactorX963SHA512AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDHC:KDFX963:SHA512:AESGCM")
    public static let eciesEncryptionStandardVariableIVX963SHA224AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA224:AESGCM-KDFIV")
    public static let eciesEncryptionStandardVariableIVX963SHA256AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM-KDFIV")
    public static let eciesEncryptionStandardVariableIVX963SHA384AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA384:AESGCM-KDFIV")
    public static let eciesEncryptionStandardVariableIVX963SHA512AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA512:AESGCM-KDFIV")
    public static let eciesEncryptionStandardX963SHA1AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA1:AESGCM")
    public static let eciesEncryptionStandardX963SHA224AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA224:AESGCM")
    public static let eciesEncryptionStandardX963SHA256AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA256:AESGCM")
    public static let eciesEncryptionStandardX963SHA384AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA384:AESGCM")
    public static let eciesEncryptionStandardX963SHA512AESGCM = Self(rawValue: "algid:encrypt:ECIES:ECDH:KDFX963:SHA512:AESGCM")
    public static let rsaEncryptionOAEPSHA1AESGCM = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA1:AESGCM")
    public static let rsaEncryptionOAEPSHA224AESGCM = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA224:AESGCM")
    public static let rsaEncryptionOAEPSHA256AESGCM = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA256:AESGCM")
    public static let rsaEncryptionOAEPSHA384AESGCM = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA384:AESGCM")
    public static let rsaEncryptionOAEPSHA512AESGCM = Self(rawValue: "algid:encrypt:RSA:OAEP:SHA512:AESGCM")

    /// RFC 4754: the two numbers of a signature side by side, not in DER.
    var isPlain: Bool { rawValue.contains("RFC4754") }
}
extension SecKeyKeyExchangeParameter {
    public static let requestedSize = Self(rawValue: "requestedSize" as NSString), sharedInfo = Self(rawValue: "sharedInfo" as NSString)
}

private func gcm(_ seal: Bool, key: Data, nonce: Data, about: Data = Data(), _ data: Data) -> Data? {
    key.bytes { k, kn in nonce.bytes { n, nn in about.bytes { a, an in data.bytes { d, dn in owned(sim_gcm(seal, k, kn, n, nn, a, an, d, dn)) } } } }
}
/// The key derivation of ANSI X9.63
func stretch(_ secret: Data, _ sha: Int32, _ count: Int, _ info: Data) -> Data {
    var out = Data(), turn: UInt32 = 1
    while out.count < count { out += digest(sha, secret + withUnsafeBytes(of: turn.bigEndian) { Data($0) } + info); turn += 1 }
    return out.prefix(count)
}
private func keys(_ mine: Data, _ theirs: Data, _ once: Data, _ algorithm: SecKeyAlgorithm, bits: Int) -> (key: Data, nonce: Data)? {
    guard let sha = algorithm.parts?.sha, let secret = mine.bytes({ k, kn in theirs.bytes { p, pn in owned(sim_key_agree(k, kn, p, pn)) } }) else { return nil }
    let size = bits <= 256 ? 16 : 32, own = algorithm.rawValue.hasSuffix("-KDFIV")
    let all = stretch(secret, sha, size + (own ? 16 : 0), once)
    return (all.prefix(size), own ? Data(all.suffix(16)) : Data(count: 16))
}
func seal(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ text: Data) -> Data? {
    guard let sha = algorithm.parts?.sha else { return nil }
    if key.isRSA {
        var session = Data(count: key.bits >= 4096 ? 32 : 16); let n = session.count
        guard session.withUnsafeMutableBytes({ sim_random($0.baseAddress!, n) }),
              let box = key.data.bytes({ k, kn in session.bytes { owned(sim_key_crypt(true, k, kn, SimPadOAEP, sha, $0, $1)) } }),
              let out = gcm(true, key: session, nonce: Data(count: 16), about: key.publicData, text) else { return nil }
        return box + out
    }
    guard let mine = owned(sim_key_generate(false, Int32(key.bits))), let once = mine.bytes({ owned(sim_key_public(false, $0, $1)) }),
          let k = keys(mine, key.publicData, once, algorithm, bits: key.bits), let out = gcm(true, key: k.key, nonce: k.nonce, text) else { return nil }
    return once + out
}
func open(_ key: SecKey, _ algorithm: SecKeyAlgorithm, _ data: Data) -> Data? {
    guard let sha = algorithm.parts?.sha else { return nil }
    let front = key.isRSA ? key.blockSize : key.publicData.count
    guard data.count >= front + 16 else { return nil }
    let first = Data(data.prefix(front)), rest = Data(data.dropFirst(front))
    if key.isRSA {
        guard let session = key.data.bytes({ k, kn in first.bytes { owned(sim_key_crypt(false, k, kn, SimPadOAEP, sha, $0, $1)) } }), [16, 32].contains(session.count) else { return nil }
        return gcm(false, key: session, nonce: Data(count: 16), about: key.publicData, rest)
    }
    return keys(key.data, first, first, algorithm, bits: key.bits).flatMap { gcm(false, key: $0.key, nonce: $0.nonce, rest) }
}

// MARK: Signatures of RFC 4754

func plain(_ der: Data, _ size: Int) -> Data? {
    var b = [UInt8](der)[...]
    func length() -> Int? {
        guard let n = b.popFirst() else { return nil }
        if n < 128 { return Int(n) }
        return n == 0x81 ? b.popFirst().map(Int.init) : nil
    }
    guard b.popFirst() == 0x30, length() != nil else { return nil }
    var out = Data()
    for _ in 0..<2 {
        guard b.popFirst() == 2, let n = length(), b.count >= n else { return nil }
        let number = b.prefix(n).drop { $0 == 0 }; b = b.dropFirst(n)
        guard number.count <= size else { return nil }
        out += Data(count: size - number.count) + Data(number)
    }
    return out
}
func der(_ plain: Data) -> Data {
    func size(_ n: Int) -> [UInt8] { n < 128 ? [UInt8(n)] : [0x81, UInt8(n)] }
    var body = [UInt8](); let b = [UInt8](plain)
    guard b.count % 2 == 0, (2...180).contains(b.count) else { return Data() }
    for half in [b.prefix(b.count / 2), b.suffix(b.count / 2)] {
        var n = Array(half.drop { $0 == 0 })
        if n.first.map({ $0 > 127 }) ?? true { n.insert(0, at: 0) }
        body += [2] + size(n.count) + n
    }
    return Data([0x30] + size(body.count) + body)
}
