// Compiled into CryptoKit together with the sources of apple/swift-crypto. See scripts/crypto.sh.

import Foundation

extension MutableRawSpan {
    mutating func initializeWithRandomBytes(count: Int) {
        withUnsafeMutableBytes { $0.initializeWithRandomBytes(count: count) }
    }
}

/// There is none here. Apps are expected to check this before they use its keys.
public enum SecureEnclave {
    public static var isAvailable: Bool { false }
    /// There is no such chip, so these are ordinary keys and `dataRepresentation` is the key itself.
    public enum P256 {
        public enum Signing {
            public struct PrivateKey: Sendable {
                let key: CryptoKit.P256.Signing.PrivateKey
                public init(compactRepresentable: Bool = true) throws { key = .init(compactRepresentable: compactRepresentable) }
                /// Takes any access control and doesn't apply it.
                public init<Control: AnyObject>(compactRepresentable: Bool = true, accessControl: Control) throws { try self.init(compactRepresentable: compactRepresentable) }
                public init<D: ContiguousBytes>(dataRepresentation: D) throws { key = try .init(rawRepresentation: dataRepresentation) }
                public var dataRepresentation: Data { key.rawRepresentation }
                public var publicKey: CryptoKit.P256.Signing.PublicKey { key.publicKey }
                public func signature<D: DataProtocol>(for data: D) throws -> CryptoKit.P256.Signing.ECDSASignature { try key.signature(for: data) }
                public func signature<D: Digest>(for digest: D) throws -> CryptoKit.P256.Signing.ECDSASignature { try key.signature(for: digest) }
            }
        }
        public enum KeyAgreement {
            public struct PrivateKey: Sendable {
                let key: CryptoKit.P256.KeyAgreement.PrivateKey
                public init(compactRepresentable: Bool = true) throws { key = .init(compactRepresentable: compactRepresentable) }
                public init<Control: AnyObject>(compactRepresentable: Bool = true, accessControl: Control) throws { try self.init(compactRepresentable: compactRepresentable) }
                public init<D: ContiguousBytes>(dataRepresentation: D) throws { key = try .init(rawRepresentation: dataRepresentation) }
                public var dataRepresentation: Data { key.rawRepresentation }
                public var publicKey: CryptoKit.P256.KeyAgreement.PublicKey { key.publicKey }
                public func sharedSecretFromKeyAgreement(with other: CryptoKit.P256.KeyAgreement.PublicKey) throws -> SharedSecret { try key.sharedSecretFromKeyAgreement(with: other) }
            }
        }
    }
}
