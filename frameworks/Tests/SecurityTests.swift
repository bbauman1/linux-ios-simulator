import CryptoKit
import Foundation
import Security

@main struct Main {
    static func main() throws {
        keychain(); keys(); certificates()
        finish("Security")
    }

    static func keychain() {
        // The pattern nearly every keychain wrapper uses.
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "service", kSecAttrAccount as String: "me"]
        var add = base
        add[kSecValueData as String] = Data("secret".utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        same(SecItemAdd(add as CFDictionary, nil), errSecSuccess, "add")
        same(SecItemAdd(add as CFDictionary, nil), errSecDuplicateItem, "add again")
        var query = base
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        same(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess, "find")
        same(result as? Data, Data("secret".utf8), "data")
        same(SecItemUpdate(base as CFDictionary, [kSecValueData as String: Data("new".utf8)] as CFDictionary), errSecSuccess, "update")
        query[kSecReturnAttributes as String] = true
        same(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess, "find with attributes")
        let item = result as? [String: Any]
        same(item?[kSecValueData as String] as? Data, Data("new".utf8), "updated data"); same(item?[kSecAttrAccount as String] as? String, "me", "account")
        same(item?[kSecAttrAccessible as String] as? String, kSecAttrAccessibleAfterFirstUnlock as String, "accessible")
        check(item?[kSecAttrCreationDate as String] is Date, "creation date")

        add[kSecAttrAccount as String] = "you"
        add[kSecReturnPersistentRef as String] = true
        same(SecItemAdd(add as CFDictionary, &result), errSecSuccess, "add a second one")
        let ref = result as? Data
        let all: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecMatchLimit: kSecMatchLimitAll, kSecReturnAttributes: true]
        same(SecItemCopyMatching(all as CFDictionary, &result), errSecSuccess, "find all")
        same((result as? [[String: Any]])?.compactMap { $0["acct"] as? String }.sorted(), ["me", "you"], "all accounts")
        same(SecItemCopyMatching([kSecValuePersistentRef: ref!, kSecReturnData: true] as CFDictionary, &result), errSecSuccess, "find by reference")
        same(result as? Data, Data("secret".utf8), "data by reference")
        same(SecItemUpdate([kSecClass: kSecClassGenericPassword, kSecAttrAccount: "you"] as CFDictionary, [kSecAttrAccount: "me"] as CFDictionary), errSecDuplicateItem, "rename to one that exists")
        same(SecItemDelete(base as CFDictionary), errSecSuccess, "delete"); same(SecItemDelete(base as CFDictionary), errSecItemNotFound, "delete again")
        same(SecItemCopyMatching(query as CFDictionary, &result), errSecItemNotFound, "find after deleting")
        same(SecItemDelete([kSecClass: kSecClassGenericPassword] as CFDictionary), errSecSuccess, "delete the rest")

        DispatchQueue.concurrentPerform(iterations: 40) { i in
            _ = SecItemAdd([kSecClass: kSecClassInternetPassword, kSecAttrServer: "s", kSecAttrAccount: "\(i)", kSecValueData: Data([UInt8(i)])] as CFDictionary, nil)
        }
        same(SecItemCopyMatching([kSecClass: kSecClassInternetPassword, kSecMatchLimit: kSecMatchLimitAll, kSecReturnAttributes: true] as CFDictionary, &result), errSecSuccess, "after adding from threads")
        same((result as? [[String: Any]])?.count, 40, "none lost")
        var bytes = [UInt8](repeating: 0, count: 32)
        check(SecRandomCopyBytes(kSecRandomDefault, 32, &bytes) == errSecSuccess && bytes != [UInt8](repeating: 0, count: 32), "random")
    }

    static func keys() {
        let message = Data("message".utf8) as CFData
        var error: Unmanaged<CFError>?
        for (type, bits, algorithms) in [
            (kSecAttrKeyTypeRSA, 2048, [SecKeyAlgorithm.rsaSignatureMessagePKCS1v15SHA256, .rsaSignatureMessagePSSSHA256, .rsaSignatureMessagePKCS1v15SHA512]),
            (kSecAttrKeyTypeECSECPrimeRandom, 256, [.ecdsaSignatureMessageX962SHA256]), (kSecAttrKeyTypeECSECPrimeRandom, 521, [.ecdsaSignatureMessageX962SHA512]),
        ] {
            guard let key = SecKeyCreateRandomKey([kSecAttrKeyType: type, kSecAttrKeySizeInBits: bits] as CFDictionary, &error),
                  let publicKey = SecKeyCopyPublicKey(key) else { check(false, "generate \(bits)"); continue }
            for algorithm in algorithms {
                let signature = SecKeyCreateSignature(key, algorithm, message, &error)
                check(signature.map { SecKeyVerifySignature(publicKey, algorithm, message, $0, nil) } == true, "sign with \(algorithm.rawValue)")
                check(signature.map { SecKeyVerifySignature(publicKey, algorithm, Data("other".utf8) as CFData, $0, nil) } == false, "refuse another message")
            }
            let copy = SecKeyCreateWithData(SecKeyCopyExternalRepresentation(key, nil)!, [kSecAttrKeyType: type, kSecAttrKeyClass: kSecAttrKeyClassPrivate] as CFDictionary, &error)
            same(copy, key, "export and import")
            if bits == 256 {  // the same formats as CryptoKit
                let other = try? P256.Signing.PublicKey(x963Representation: SecKeyCopyExternalRepresentation(publicKey, nil)! as Data)
                let signature = SecKeyCreateSignature(key, .ecdsaSignatureMessageX962SHA256, message, nil)! as Data
                check((try? P256.Signing.ECDSASignature(derRepresentation: signature)).map { other!.isValidSignature($0, for: message as Data) } == true, "CryptoKit accepts the signature")
            }
            if bits == 2048 {
                let whole = Data([0] + [UInt8](repeating: 7, count: 255)) as CFData
                for (algorithm, data) in [(SecKeyAlgorithm.rsaSignatureRaw, whole), (.rsaSignatureDigestPKCS1v15Raw, message)] {
                    let signature = SecKeyCreateSignature(key, algorithm, data, nil)
                    check(signature.map { SecKeyVerifySignature(publicKey, algorithm, data, $0, nil) } == true, "sign with \(algorithm.rawValue)")
                }
                check(SecKeyCreateSignature(key, .rsaSignatureRaw, message, nil) == nil, "raw data of another length")
                for algorithm in [SecKeyAlgorithm.rsaEncryptionOAEPSHA256, .rsaEncryptionPKCS1] {
                    let sealed = SecKeyCreateEncryptedData(publicKey, algorithm, message, nil)
                    same(sealed.flatMap { SecKeyCreateDecryptedData(key, algorithm, $0, nil) }, message, "encrypt with \(algorithm.rawValue)")
                }
            }
        }
        let tag = Data("tag".utf8)
        let stored = SecKeyCreateRandomKey([kSecAttrKeyType: kSecAttrKeyTypeEC, kSecAttrKeySizeInBits: 256, kSecPrivateKeyAttrs: [kSecAttrIsPermanent: true, kSecAttrApplicationTag: tag] as [CFString: Any]] as CFDictionary, &error)
        var found: CFTypeRef?
        same(SecItemCopyMatching([kSecClass: kSecClassKey, kSecAttrApplicationTag: tag, kSecReturnRef: true] as CFDictionary, &found), errSecSuccess, "find a stored key")
        same(found as? SecKey, stored, "stored key")
        check(SecKeyCreateRandomKey([kSecAttrKeyType: kSecAttrKeyTypeEC, kSecAttrKeySizeInBits: 256, kSecAttrTokenID: kSecAttrTokenIDSecureEnclave] as CFDictionary, &error) == nil, "no Secure Enclave")
    }

    static func certificates() {
        func file(_ name: String) -> Data { try! Data(contentsOf: URL(fileURLWithPath: "Fixtures/\(name)")) }
        let root = SecCertificateCreateWithData(nil, file("root.der") as CFData)!, leaf = SecCertificateCreateWithData(nil, file("leaf.der") as CFData)!
        same(SecCertificateCopySubjectSummary(leaf) as String?, "test.example", "summary"); check(SecCertificateCreateWithData(nil, Data([1, 2, 3]) as CFData) == nil, "not a certificate")
        same(SecCertificateCopyData(leaf) as Data, file("leaf.der"), "data")
        func evaluate(_ host: String, anchors: [SecCertificate]?, date: Date? = nil) -> (Bool, Int?, Int) {
            var trust: SecTrust?, error: CFError?
            SecTrustCreateWithCertificates([leaf] as CFArray, SecPolicyCreateSSL(true, host as CFString), &trust)
            if let anchors { SecTrustSetAnchorCertificates(trust!, anchors as CFArray) }
            if let date { SecTrustSetVerifyDate(trust!, date as CFDate) }
            let ok = SecTrustEvaluateWithError(trust!, &error)
            return (ok, error?.code, (SecTrustCopyCertificateChain(trust!) as? [SecCertificate])?.count ?? -1)
        }
        check(evaluate("test.example", anchors: [root]) == (true, nil, 2), "trusted")
        same(evaluate("other.example", anchors: [root]).1, Int(errSecHostNameMismatch), "wrong host")
        same(evaluate("test.example", anchors: nil).1, Int(errSecNotTrusted), "unknown root")
        same(evaluate("test.example", anchors: [root], date: Date(timeIntervalSince1970: 0)).1, Int(errSecCertificateNotValidYet), "too early")
        same(evaluate("test.example", anchors: [root], date: Date(timeIntervalSince1970: 32_503_680_000)).1, Int(errSecCertificateExpired), "too late")

        var items: CFArray?
        same(SecPKCS12Import(file("identity.p12") as CFData, [kSecImportExportPassphrase: "wrong"] as CFDictionary, &items), errSecPkcs12VerifyFailure, "wrong passphrase")
        same(SecPKCS12Import(file("identity.p12") as CFData, [kSecImportExportPassphrase: "test"] as CFDictionary, &items), errSecSuccess, "PKCS #12")
        var certificate: SecCertificate?
        if let identity = (items as? [[String: Any]])?.first?[kSecImportItemIdentity as String] as? SecIdentity { SecIdentityCopyCertificate(identity, &certificate) }
        same(certificate, leaf, "certificate of the identity")
        if let certificate { check(CFGetTypeID(certificate) == SecCertificateGetTypeID() && SecCertificateGetTypeID() != SecKeyGetTypeID() && SecKeyGetTypeID() != SecIdentityGetTypeID(), "each kind has a type of its own") }
    }
}
