import CommonCrypto
import CryptoKit
import Foundation

typealias OneShot = (UnsafeRawPointer?, CC_LONG, UnsafeMutablePointer<UInt8>?) -> UnsafeMutablePointer<UInt8>?

func hash(_ f: OneShot, _ size: Int32, _ data: Data) -> String {
    var out = [UInt8](repeating: 0, count: Int(size))
    _ = data.withUnsafeBytes { f($0.baseAddress, CC_LONG(data.count), &out) }
    return Data(out).hex
}
func crypt(_ op: Int, _ alg: Int, _ options: Int, key: Data, iv: Data?, _ input: Data, room: Int? = nil) -> (Int32, Data, Int) {
    var out = Data(count: room ?? input.count + 16), moved = 0
    let space = out.count
    let status = out.withUnsafeMutableBytes { o in input.withUnsafeBytes { i in key.withUnsafeBytes { k in (iv ?? Data()).withUnsafeBytes { v in
        CCCrypt(CCOperation(op), CCAlgorithm(alg), CCOptions(options), k.baseAddress, key.count, v.baseAddress, i.baseAddress, input.count, o.baseAddress, space, &moved)
    } } } }
    return (status, status == 0 ? out.prefix(moved) : Data(), moved)
}

@main struct Main {
    static func main() {
        let abc = Data("abc".utf8)
        same(hash(CC_MD2, CC_MD2_DIGEST_LENGTH, abc), "da853b0d3f88d99b30283a69e6ded6bb", "MD2")
        same(hash(CC_MD2, CC_MD2_DIGEST_LENGTH, Data()), "8350e5a3e24c153df2275c9f80692773", "MD2 of nothing")
        same(hash(CC_MD4, CC_MD4_DIGEST_LENGTH, abc), "a448017aaf21d8525fc10ae87aa6729d", "MD4")
        same(hash(CC_MD4, CC_MD4_DIGEST_LENGTH, Data()), "31d6cfe0d16ae931b73c59d7e0c089c0", "MD4 of nothing")
        same(hash(CC_MD5, CC_MD5_DIGEST_LENGTH, abc), "900150983cd24fb0d6963f7d28e17f72", "MD5")
        same(hash(CC_SHA1, CC_SHA1_DIGEST_LENGTH, abc), "a9993e364706816aba3e25717850c26c9cd0d89d", "SHA-1")
        same(hash(CC_SHA224, CC_SHA224_DIGEST_LENGTH, abc), "23097d223405d8228642a477bda255b32aadbce4bda0b3f7e36c9da7", "SHA-224")
        // Every length around the block sizes, against swift-crypto.
        let bytes = Data((0..<1000).map { UInt8(truncatingIfNeeded: $0 * 7 + $0 >> 3) })
        for n in Array(0...300) + [511, 512, 513, 1000] {
            let d = bytes.prefix(n)
            check(hash(CC_MD5, 16, d) == Data(Insecure.MD5.hash(data: d)).hex, "MD5 of \(n) bytes")
            check(hash(CC_SHA1, 20, d) == Data(Insecure.SHA1.hash(data: d)).hex, "SHA-1 of \(n) bytes")
            check(hash(CC_SHA256, 32, d) == Data(SHA256.hash(data: d)).hex, "SHA-256 of \(n) bytes")
            check(hash(CC_SHA384, 48, d) == Data(SHA384.hash(data: d)).hex, "SHA-384 of \(n) bytes")
            check(hash(CC_SHA512, 64, d) == Data(SHA512.hash(data: d)).hex, "SHA-512 of \(n) bytes")
        }
        // In pieces, and with a copied context.
        var context = CC_SHA256_CTX(), out = [UInt8](repeating: 0, count: 32), out2 = out
        CC_SHA256_Init(&context)
        for start in stride(from: 0, to: 1000, by: 37) {
            let part = Data(bytes[start..<min(start + 37, 1000)])
            _ = part.withUnsafeBytes { CC_SHA256_Update(&context, $0.baseAddress, CC_LONG(part.count)) }
        }
        var copy = context
        CC_SHA256_Final(&out, &context); CC_SHA256_Final(&out2, &copy)
        same(Data(out).hex, hash(CC_SHA256, 32, bytes), "SHA-256 in pieces")
        same(out, out2, "copied context")

        for keyLength in [0, 20, 63, 64, 65, 127, 128, 129, 200] {
            let key = bytes.prefix(keyLength), symmetric = SymmetricKey(data: key)
            func mac(_ alg: Int, _ size: Int) -> Data {
                var out = Data(count: size)
                out.withUnsafeMutableBytes { o in key.withUnsafeBytes { k in bytes.withUnsafeBytes { d in
                    CCHmac(CCHmacAlgorithm(alg), k.baseAddress, key.count, d.baseAddress, bytes.count, o.baseAddress)
                } } }
                return out
            }
            same(mac(kCCHmacAlgMD5, 16), Data(HMAC<Insecure.MD5>.authenticationCode(for: bytes, using: symmetric)), "HMAC-MD5, key of \(keyLength)")
            same(mac(kCCHmacAlgSHA1, 20), Data(HMAC<Insecure.SHA1>.authenticationCode(for: bytes, using: symmetric)), "HMAC-SHA1, key of \(keyLength)")
            same(mac(kCCHmacAlgSHA256, 32), Data(HMAC<SHA256>.authenticationCode(for: bytes, using: symmetric)), "HMAC-SHA256, key of \(keyLength)")
            same(mac(kCCHmacAlgSHA384, 48), Data(HMAC<SHA384>.authenticationCode(for: bytes, using: symmetric)), "HMAC-SHA384, key of \(keyLength)")
            same(mac(kCCHmacAlgSHA512, 64), Data(HMAC<SHA512>.authenticationCode(for: bytes, using: symmetric)), "HMAC-SHA512, key of \(keyLength)")
        }

        // NIST SP 800-38A, F.1.1, F.2.1 and F.2.5
        let block = Data(hex: "6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e51")
        let k128 = Data(hex: "2b7e151628aed2a6abf7158809cf4f3c"), iv = Data(hex: "000102030405060708090a0b0c0d0e0f")
        let k256 = Data(hex: "603deb1015ca71be2b73aef0857d77811f352c073b6108d72d9810a30914dff4")
        same(crypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionECBMode, key: k128, iv: nil, block).1.hex,
             "3ad77bb40d7a3660a89ecaf32466ef97f5d3d58503b9699de785895a96fdbaaf", "AES-128 ECB")
        same(crypt(kCCEncrypt, kCCAlgorithmAES128, 0, key: k128, iv: iv, block).1.hex,
             "7649abac8119b246cee98e9b12e9197d5086cb9b507219ee95db113a917678b2", "AES-128 CBC")
        same(crypt(kCCEncrypt, kCCAlgorithmAES, 0, key: k256, iv: iv, block).1.hex,
             "f58c4c04d6e5f1ba779eabfb5f7bfbd69cfc4e967edb808d679f777bc6702c7d", "AES-256 CBC")
        for (alg, key, size) in [(kCCAlgorithmAES, k256, 16), (kCCAlgorithm3DES, Data(k256.prefix(24)), 8), (kCCAlgorithmDES, Data(k256.prefix(8)), 8)] {
            for n in [0, 1, 7, 8, 15, 16, 17, 100] {
                let plain = Data(bytes.prefix(n)), sealed = crypt(kCCEncrypt, alg, kCCOptionPKCS7Padding, key: key, iv: iv, plain)
                same(sealed.1.count, (n / size + 1) * size, "padded length of \(n), algorithm \(alg)")
                same(crypt(kCCDecrypt, alg, kCCOptionPKCS7Padding, key: key, iv: iv, sealed.1).1, plain, "round trip of \(n), algorithm \(alg)")
            }
        }
        same(crypt(kCCEncrypt, kCCAlgorithmAES, 0, key: k128, iv: iv, abc).0, Int32(kCCAlignmentError), "unaligned input")
        same(crypt(kCCEncrypt, kCCAlgorithmAES, 0, key: abc, iv: iv, block).0, Int32(kCCKeySizeError), "bad key size")
        let small = crypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, key: k128, iv: iv, block, room: 32)
        same(small.0, Int32(kCCBufferTooSmall), "small buffer"); same(small.2, 48, "size that is needed")
        same(crypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, key: k128, iv: iv, block).0, Int32(kCCDecodeError), "bad padding")

        var ref: CCCryptorRef?
        _ = k128.withUnsafeBytes { k in iv.withUnsafeBytes { v in
            CCCryptorCreate(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionPKCS7Padding), k.baseAddress, 16, v.baseAddress, &ref)
        } }
        var streamed = Data()
        for start in stride(from: 0, to: 1000, by: 13) {
            let part = Data(bytes[start..<min(start + 13, 1000)]), need = CCCryptorGetOutputLength(ref, part.count, false)
            var piece = Data(count: need), moved = 0
            let status = piece.withUnsafeMutableBytes { o in part.withUnsafeBytes { CCCryptorUpdate(ref, $0.baseAddress, part.count, o.baseAddress, need, &moved) } }
            check(status == 0 && moved == need, "update wrote \(moved) of \(need), status \(status)")
            streamed += piece
        }
        var last = Data(count: 16), moved = 0
        _ = last.withUnsafeMutableBytes { CCCryptorFinal(ref, $0.baseAddress, 16, &moved) }
        CCCryptorRelease(ref)
        same(streamed + last.prefix(moved), crypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding, key: k128, iv: iv, bytes).1, "AES in pieces")

        // RFC 6070 and RFC 7914
        func derive(_ prf: Int, _ rounds: UInt32, _ password: String, _ salt: String, _ size: Int) -> String {
            var key = [UInt8](repeating: 0, count: size)
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2), password, password.utf8.count, Array(salt.utf8), salt.utf8.count, CCPseudoRandomAlgorithm(prf), rounds, &key, size)
            return Data(key).hex
        }
        same(derive(kCCPRFHmacAlgSHA1, 4096, "password", "salt", 20), "4b007901b765489abead49d926f721d065a429c1", "PBKDF2-SHA1")
        same(derive(kCCPRFHmacAlgSHA256, 1, "passwd", "salt", 64),
             "55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc49ca9cccf179b645991664b39d77ef317c71b845b1e30bd509112041d3a19783", "PBKDF2-SHA256")
        check(CCCalibratePBKDF(CCPBKDFAlgorithm(kCCPBKDF2), 10, 16, CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), 32, 100) > 1000, "calibration")
        var a = Data(count: 32), b = a
        check(a.withUnsafeMutableBytes { CCRandomGenerateBytes($0.baseAddress, 32) } == 0 && b.withUnsafeMutableBytes { CCRandomGenerateBytes($0.baseAddress, 32) } == 0 && a != b, "random")
        // Counter mode counts in the last 8 bytes, which start again at zero without a carry.
        let secret = [UInt8](0..<16), high = [UInt8](repeating: 0xab, count: 8), counters = [UInt64.max - 1, .max, 0, 1, 2].flatMap { n in high + (0..<8).map { UInt8(truncatingIfNeeded: n >> (56 - 8 * $0)) } }
        var expected = [UInt8](repeating: 0, count: 80), wrote = 0
        CCCrypt(CCOperation(kCCEncrypt), CCAlgorithm(kCCAlgorithmAES), CCOptions(kCCOptionECBMode), secret, 16, nil, counters, 80, &expected, 80, &wrote)
        for step in [80, 7, 16, 32, 33] {
            var cryptor: CCCryptorRef?, got: [UInt8] = []
            CCCryptorCreateWithMode(CCOperation(kCCEncrypt), CCMode(kCCModeCTR), CCAlgorithm(kCCAlgorithmAES), CCPadding(ccNoPadding), Array(counters[..<16]), secret, 16, nil, 0, 0, 0, &cryptor)
            for round in 0..<2 {
                got = []
                while got.count < 80 { let n = min(step, 80 - got.count); var part = [UInt8](repeating: 0, count: n); CCCryptorUpdate(cryptor, [UInt8](repeating: 0, count: n), n, &part, n, &wrote); got += part }
                same(got, expected, "counter mode in steps of \(step), round \(round)")
                CCCryptorReset(cryptor, Array(counters[..<16]))
            }
            CCCryptorRelease(cryptor)
        }
        let chip = try! SecureEnclave.P256.Signing.PrivateKey(), again = try! SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: chip.dataRepresentation), note = Data("note".utf8)
        same(chip.publicKey.isValidSignature(try! again.signature(for: note), for: note), true, "Secure Enclave stand-in key")
        finish("CommonCrypto")
    }
}
