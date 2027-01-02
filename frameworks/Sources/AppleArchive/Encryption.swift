// Encrypted archives: only the names, for now. Encrypting and decrypting streams can't be made.
@_exported import Foundation
import System
import CryptoKit

func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ArchiveEncryptionContext: NSObject, @unchecked Sendable {
  open var mainKey: SymmetricKey? = nil
  open var symmetricKey: SymmetricKey? = nil
  private var _signatureMode: ArchiveEncryptionContext.SignatureMode?; open var signatureMode: ArchiveEncryptionContext.SignatureMode { get { if let it = _signatureMode { return it }; let it: ArchiveEncryptionContext.SignatureMode = ArchiveEncryptionContext.SignatureMode(); _signatureMode = it; return it } set { _signatureMode = newValue } }
  open var archiveIdentifier: Data? = nil
  open var authData: Data? = nil
  private var _checksumMode: ArchiveEncryptionContext.ChecksumMode?; open var checksumMode: ArchiveEncryptionContext.ChecksumMode { get { if let it = _checksumMode { return it }; let it: ArchiveEncryptionContext.ChecksumMode = ArchiveEncryptionContext.ChecksumMode(); _checksumMode = it; return it } set { _checksumMode = newValue } }
  open var containerSize: Int = 0
  private var _encryptionMode: ArchiveEncryptionContext.EncryptionMode?; open var encryptionMode: ArchiveEncryptionContext.EncryptionMode { get { if let it = _encryptionMode { return it }; let it: ArchiveEncryptionContext.EncryptionMode = ArchiveEncryptionContext.EncryptionMode(); _encryptionMode = it; return it } set { _encryptionMode = newValue } }
  private var _compressionAlgorithm: ArchiveCompression?; open var compressionAlgorithm: ArchiveCompression { get { if let it = _compressionAlgorithm { return it }; let it: ArchiveCompression = .none; _compressionAlgorithm = it; return it } set { _compressionAlgorithm = newValue } }
  open var compressionBlockSize: Int = 0
  open var paddingSize: Int = 0
  private var _profile: ArchiveEncryptionContext.Profile?; open var profile: ArchiveEncryptionContext.Profile { get { if let it = _profile { return it }; let it: ArchiveEncryptionContext.Profile = ArchiveEncryptionContext.Profile(); _profile = it; return it } set { _profile = newValue } }
  open var rawSize: Int = 0
  open var signatureEncryptionKey: SymmetricKey? = nil
  open var password: String? = nil
  public convenience init?(from: ArchiveByteStream) { return nil }
  public convenience init(profile: ArchiveEncryptionContext.Profile, compressionAlgorithm: ArchiveCompression, compressionBlockSize: Int) { self.init(); self.profile = profile; self.compressionAlgorithm = compressionAlgorithm; self.compressionBlockSize = compressionBlockSize }
  open func generateSymmetricKey() throws -> SymmetricKey { throw _unavailable() }
  open func setSymmetricKey(_ a: SymmetricKey) throws { throw _unavailable() }
  open func setRecipientPrivateKey(_ a: P256.KeyAgreement.PrivateKey) throws { throw _unavailable() }
  open func setSigningPrivateKey(_ a: P256.Signing.PrivateKey) throws { throw _unavailable() }
  open func setRecipientPublicKey(_ a: P256.KeyAgreement.PublicKey) throws { throw _unavailable() }
  open func setSigningPublicKey(_ a: P256.Signing.PublicKey) throws { throw _unavailable() }
  public static func sign(encryptedStream: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext) throws { throw _unavailable() }
  open func decryptAttributes() -> Bool { false }
  open func generatePassword() throws -> String { throw _unavailable() }
  open func setPassword(_ a: String) throws { throw _unavailable() }
}
extension ArchiveEncryptionContext { public struct SignatureMode: @unchecked Sendable {
  private var _which = ""
  public static var none: ArchiveEncryptionContext.SignatureMode { var it = SignatureMode(); it._which = "none"; return it }
  public static var ecdsa_p256: ArchiveEncryptionContext.SignatureMode { var it = SignatureMode(); it._which = "ecdsa_p256"; return it }
  public var rawValue: UInt32 = 0
  init() {}
} }
extension ArchiveEncryptionContext { public struct ChecksumMode: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var none: ArchiveEncryptionContext.ChecksumMode { var it = ChecksumMode(); it._which = "none"; return it }
  public static var murmurhash64: ArchiveEncryptionContext.ChecksumMode { var it = ChecksumMode(); it._which = "murmurhash64"; return it }
  public static var sha256: ArchiveEncryptionContext.ChecksumMode { var it = ChecksumMode(); it._which = "sha256"; return it }
  init() {}
} }
extension ArchiveEncryptionContext { public struct EncryptionMode: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var none: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "none"; return it }
  public static var ecdhe_p256: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "ecdhe_p256"; return it }
  public static var scrypt: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "scrypt"; return it }
  public static var symmetric: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "symmetric"; return it }
  init() {}
} }
extension ArchiveEncryptionContext { public struct Profile: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var hkdf_sha256_hmac__none__ecdsa_p256: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_hmac__none__ecdsa_p256"; return it }
  public static var hkdf_sha256_aesctr_hmac__symmetric__none: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__symmetric__none"; return it }
  public static var hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256"; return it }
  public static var hkdf_sha256_aesctr_hmac__ecdhe_p256__none: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__ecdhe_p256__none"; return it }
  public static var hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256"; return it }
  public static var hkdf_sha256_aesctr_hmac__scrypt__none: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__scrypt__none"; return it }
  init() {}
} }