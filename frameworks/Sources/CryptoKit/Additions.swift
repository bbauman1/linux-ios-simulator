// Compiled into CryptoKit together with the sources of apple/swift-crypto. See scripts/crypto.sh.

extension MutableRawSpan {
    mutating func initializeWithRandomBytes(count: Int) {
        withUnsafeMutableBytes { $0.initializeWithRandomBytes(count: count) }
    }
}

/// There is none here. Apps are expected to check this before they use its keys, which are not declared.
public enum SecureEnclave {
    public static var isAvailable: Bool { false }
}
