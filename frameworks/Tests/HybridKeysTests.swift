// Encryption and agreement with elliptic curve keys. The vectors were made with Python's cryptography package.
import Foundation
import Security

@main enum HybridKeysTests {
  static func data(_ hex: String) -> Data { var d = Data(), i = hex.startIndex; while i < hex.endIndex { let j = hex.index(i, offsetBy: 2); d.append(UInt8(hex[i..<j], radix: 16)!); i = j }; return d }
  static func key(_ kind: CFString, _ bits: Int) -> SecKey { SecKeyCreateRandomKey([kSecAttrKeyType: kind, kSecAttrKeySizeInBits: bits] as CFDictionary, nil)! }
  static func main() {
    let fixed = SecKeyCreateWithData(data("040031b3f4fb169af4e1ca1ca5e5ca4891eb9462dab53f4dedc360dec746a614402b7aaae3b96907d4af8f822e39839cd8a686aa2c55d3d49eacf6c6c54db058032053dbbf6ec7135c4e994d3464c478db6f48d3ca21052c8f44915edc96e02c39") as CFData,
                                     [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClass: kSecAttrKeyClassPrivate] as CFDictionary, nil)!
    let once = "0465d6b7be1c10b37a3839caae761c7a2fb181c475303dd75cbeb2fe568bfcecd36525cf75e50a21942ce985740452e5f04ee9d284102c60e60a2e33b8284666d3"
    same(SecKeyCreateDecryptedData(fixed, .eciesEncryptionCofactorX963SHA256AESGCM, data(once + "34f5709f7f8fbf9ec6a35902f49bae39334ad3fa6e") as CFData, nil) as Data?, Data("hello".utf8), "a text from elsewhere")
    same(SecKeyCreateDecryptedData(fixed, .eciesEncryptionStandardVariableIVX963SHA256AESGCM, data(once + "66e4a5dd152d8a1c87ff5ee9a69234ba7e8610d946") as CFData, nil) as Data?, Data("hello".utf8), "with a nonce of its own")
    let other = SecKeyCreateWithData(data(once) as CFData, [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClass: kSecAttrKeyClassPublic] as CFDictionary, nil)!
    let wanted = [SecKeyKeyExchangeParameter.requestedSize.rawValue as String: 48, SecKeyKeyExchangeParameter.sharedInfo.rawValue as String: Data("info".utf8)] as [String: Any]
    same(SecKeyCopyKeyExchangeResult(fixed, .ecdhKeyExchangeStandardX963SHA256, other, wanted as CFDictionary, nil) as Data?, data("5b2ee4feebea96b12fa07d4a9fb77dd51aaa14d5416d85d4bf7503f6ac5bb85645583a987fb7f862afbbde574dff60de"), "a key derived from the agreement")

    for (name, mine, ways) in [("P-256", key(kSecAttrKeyTypeECSECPrimeRandom, 256), [SecKeyAlgorithm.eciesEncryptionCofactorVariableIVX963SHA256AESGCM, .eciesEncryptionStandardX963SHA1AESGCM, .eciesEncryptionCofactorX963SHA512AESGCM]),
                              ("P-521", key(kSecAttrKeyTypeECSECPrimeRandom, 521), [.eciesEncryptionCofactorVariableIVX963SHA512AESGCM]), ("RSA", key(kSecAttrKeyTypeRSA, 2048), [.rsaEncryptionOAEPSHA256AESGCM, .rsaEncryptionOAEPSHA512AESGCM])] {
      let theirs = SecKeyCopyPublicKey(mine)!
      for way in ways {
        check(SecKeyIsAlgorithmSupported(theirs, .encrypt, way) && !SecKeyIsAlgorithmSupported(theirs, .decrypt, way) && SecKeyIsAlgorithmSupported(mine, .decrypt, way), "\(name) can \(way.rawValue)")
        for text in [Data(), Data(repeating: 7, count: 5000)] {
          guard let box = SecKeyCreateEncryptedData(theirs, way, text as CFData, nil) as Data? else { check(false, "\(name) \(way.rawValue)"); continue }
          same(box.count, text.count + 16 + (name == "RSA" ? 256 : name == "P-256" ? 65 : 133), "length"); same(SecKeyCreateDecryptedData(mine, way, box as CFData, nil) as Data?, text, "\(name) there and back")
          var broken = box; broken[broken.count - 1] ^= 1; var problem: Unmanaged<CFError>?
          check(SecKeyCreateDecryptedData(mine, way, broken as CFData, &problem) == nil && problem?.takeRetainedValue() != nil, "a changed text is refused")
        }
      }
      if name != "RSA" {
        let sign = SecKeyAlgorithm.ecdsaSignatureMessageRFC4754SHA256, text = Data("text".utf8) as CFData, signature = SecKeyCreateSignature(mine, sign, text, nil)!
        same((signature as Data).count, name == "P-256" ? 64 : 132, "two numbers"); check(SecKeyVerifySignature(theirs, sign, text, signature, nil), "verified")
        check(!SecKeyVerifySignature(theirs, sign, Data("texts".utf8) as CFData, signature, nil) && !SecKeyVerifySignature(theirs, sign, text, Data() as CFData, nil), "refused")
      }
    }
    finish("encryption with keys")
  }
}
