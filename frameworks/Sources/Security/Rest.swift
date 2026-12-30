// Names of Security that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("Security: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("Security: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public enum SecExternalFormat: UInt32, Sendable {
  case formatUnknown
  case formatOpenSSL
  case formatSSH
  case formatBSAFE
  case formatSSHv2
  case formatRawKey
  case formatWrappedPKCS8
  case formatWrappedOpenSSL
  case formatWrappedSSH
  case formatWrappedLSH
  case formatX509Cert
  case formatPEMSequence
  case formatPKCS7
  case formatPKCS12
  case formatNetscapeCertSequence
}
public enum SecExternalItemType: UInt32, Sendable {
  case itemTypeUnknown
  case itemTypePrivateKey
  case itemTypePublicKey
  case itemTypeSessionKey
  case itemTypeCertificate
  case itemTypeAggregate
}
public struct SecItemImportExportFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let pemArmour = SecItemImportExportFlags(rawValue: 1 << 0)
}
public struct SecItemImportExportKeyParameters: @unchecked Sendable {
  public var accessRef: Unmanaged<SecAccess>? = nil
  public var alertPrompt: Unmanaged<CFString>? = nil
  public var alertTitle: Unmanaged<CFString>? = nil
  public var keyAttributes: Unmanaged<CFArray>? = nil
  public var keyUsage: Unmanaged<CFArray>? = nil
  public var passphrase: Unmanaged<CFTypeRef>? = nil
  public var version: UInt32 = 0
  public init() {  }
}
open class SecPassword: NSObject, @unchecked Sendable {
}
public enum SecPreferencesDomain: Int32, Sendable {
  case user
  case system
  case common
  case dynamic
}
open class SecAccess: NSObject, @unchecked Sendable {
}
open class SecTrustedApplication: NSObject, @unchecked Sendable {
}
open class SecCode: NSObject, @unchecked Sendable {
}
public struct SecCSFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let considerExpiration = SecCSFlags(rawValue: 1 << 0)
  public static let enforceRevocationChecks = SecCSFlags(rawValue: 1 << 1)
  public static let checkTrustedAnchors = SecCSFlags(rawValue: 1 << 2)
  public static let noNetworkAccess = SecCSFlags(rawValue: 1 << 3)
  public static let reportProgress = SecCSFlags(rawValue: 1 << 4)
  public static let quickCheck = SecCSFlags(rawValue: 1 << 5)
  public static let applyEmbeddedPolicy = SecCSFlags(rawValue: 1 << 6)
  public static let matchGuestRequirementInKernel = SecCSFlags(rawValue: 1 << 7)
  public static let stripDisallowedXattrs = SecCSFlags(rawValue: 1 << 8)
  public static let useClassicalSignature = SecCSFlags(rawValue: 1 << 9)
  public static let usePostQuantumSignature = SecCSFlags(rawValue: 1 << 10)
}
open class SecStaticCode: NSObject, @unchecked Sendable {
}
public struct SecCodeSignatureFlags: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let host = SecCodeSignatureFlags(rawValue: 0)
  public static let adhoc = SecCodeSignatureFlags(rawValue: 1)
  public static let forceHard = SecCodeSignatureFlags(rawValue: 2)
  public static let forceKill = SecCodeSignatureFlags(rawValue: 3)
  public static let forceExpiration = SecCodeSignatureFlags(rawValue: 4)
  public static let enforcement = SecCodeSignatureFlags(rawValue: 5)
  public static let libraryValidation = SecCodeSignatureFlags(rawValue: 6)
  public static let restrict = SecCodeSignatureFlags(rawValue: 7)
  public static let runtime = SecCodeSignatureFlags(rawValue: 8)
  public static let linkerSigned = SecCodeSignatureFlags(rawValue: 9)
}
public enum SecCSDigestAlgorithm: UInt32, Sendable {
  case codeSignatureHashSHA1
  case codeSignatureHashSHA256
  case codeSignatureHashSHA256Truncated
  case codeSignatureHashSHA384
  case codeSignatureHashSHA512
  case codeSignatureNoHash
}
open class SecRequirement: NSObject, @unchecked Sendable {
}
public enum SecRequirementType: UInt32, Sendable {
  case hostRequirementType
  case guestRequirementType
  case designatedRequirementType
  case libraryRequirementType
  case pluginRequirementType
  case invalidRequirementType
  public static var requirementTypeCount: SecRequirementType { .hostRequirementType }
}
public struct SecCodeStatus: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let valid = SecCodeStatus(rawValue: 0)
  public static let hard = SecCodeStatus(rawValue: 1)
  public static let kill = SecCodeStatus(rawValue: 2)
  public static let debugged = SecCodeStatus(rawValue: 3)
  public static let platform = SecCodeStatus(rawValue: 4)
}
open class SecTask: NSObject, @unchecked Sendable {
}
public struct SecKeyKeyExchangeParameter: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
}
public struct SecPadding: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let sigRaw = SecPadding(rawValue: 16384)
  public static let PKCS1 = SecPadding(rawValue: 1)
  public static let OAEP = SecPadding(rawValue: 2)
  public static let PKCS1MD2 = SecPadding(rawValue: 32768)
  public static let PKCS1MD5 = SecPadding(rawValue: 32769)
  public static let PKCS1SHA1 = SecPadding(rawValue: 32770)
  public static let PKCS1SHA224 = SecPadding(rawValue: 32771)
  public static let PKCS1SHA256 = SecPadding(rawValue: 32772)
  public static let PKCS1SHA384 = SecPadding(rawValue: 32773)
  public static let PKCS1SHA512 = SecPadding(rawValue: 32774)
}
public enum SecKeySizes: UInt32, Sendable {
  case secDefaultKeySize
  case sec3DES192
  case secAES128
  case secAES256
  case secp384r1
  case secp521r1
  case secRSAMin
  case secRSAMax
  public static var secAES192: SecKeySizes { .secDefaultKeySize }
  public static var secp192r1: SecKeySizes { .secDefaultKeySize }
  public static var secp256r1: SecKeySizes { .secDefaultKeySize }
}
public struct SecKeyUsage: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let crlSign = SecKeyUsage(rawValue: 1 << 0)
  public static let contentCommitment = SecKeyUsage(rawValue: 1 << 1)
  public static let critical = SecKeyUsage(rawValue: 1 << 2)
  public static let dataEncipherment = SecKeyUsage(rawValue: 1 << 3)
  public static let decipherOnly = SecKeyUsage(rawValue: 1 << 4)
  public static let digitalSignature = SecKeyUsage(rawValue: 1 << 5)
  public static let encipherOnly = SecKeyUsage(rawValue: 1 << 6)
  public static let keyAgreement = SecKeyUsage(rawValue: 1 << 7)
  public static let keyCertSign = SecKeyUsage(rawValue: 1 << 8)
  public static let keyEncipherment = SecKeyUsage(rawValue: 1 << 9)
  public static let nonRepudiation = SecKeyUsage(rawValue: 1 << 10)
  public static let all = SecKeyUsage(rawValue: 1 << 11)
}
open class SecIdentitySearch: NSObject, @unchecked Sendable {
}
open class SecPolicySearch: NSObject, @unchecked Sendable {
}
public struct SecTrustOptionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let allowExpired = SecTrustOptionFlags(rawValue: 1 << 0)
  public static let leafIsCA = SecTrustOptionFlags(rawValue: 1 << 1)
  public static let fetchIssuerFromNet = SecTrustOptionFlags(rawValue: 1 << 2)
  public static let allowExpiredRoot = SecTrustOptionFlags(rawValue: 1 << 3)
  public static let requireRevPerCert = SecTrustOptionFlags(rawValue: 1 << 4)
  public static let useTrustSettings = SecTrustOptionFlags(rawValue: 1 << 5)
  public static let implicitAnchors = SecTrustOptionFlags(rawValue: 1 << 6)
}
public struct SecTrustSettingsKeyUsage: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let useSignature = SecTrustSettingsKeyUsage(rawValue: 1 << 0)
  public static let useEnDecryptData = SecTrustSettingsKeyUsage(rawValue: 1 << 1)
  public static let useEnDecryptKey = SecTrustSettingsKeyUsage(rawValue: 1 << 2)
  public static let useSignCert = SecTrustSettingsKeyUsage(rawValue: 1 << 3)
  public static let useSignRevocation = SecTrustSettingsKeyUsage(rawValue: 1 << 4)
  public static let useKeyExchange = SecTrustSettingsKeyUsage(rawValue: 1 << 5)
  public static let useAny = SecTrustSettingsKeyUsage(rawValue: 1 << 6)
}
public enum SecTrustSettingsResult: UInt32, Sendable {
  case invalid
  case trustRoot
  case trustAsRoot
  case deny
  case unspecified
}
public enum SecTrustSettingsDomain: UInt32, Sendable {
  case user
  case admin
  case system
}
public enum SecQWACTLSBindingError: CFIndex, Swift.Error, Sendable {
  case certificate
  case expired
  case malformed
  case notBound
  case profile
  case signature
  case unavailable
}
public struct CMSSignedAttributes: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let attrSmimeCapabilities = CMSSignedAttributes(rawValue: 0)
  public static let attrSmimeEncryptionKeyPrefs = CMSSignedAttributes(rawValue: 1)
  public static let attrSmimeMSEncryptionKeyPrefs = CMSSignedAttributes(rawValue: 2)
  public static let attrSigningTime = CMSSignedAttributes(rawValue: 3)
  public static let attrAppleCodesigningHashAgility = CMSSignedAttributes(rawValue: 4)
  public static let attrAppleCodesigningHashAgilityV2 = CMSSignedAttributes(rawValue: 5)
  public static let attrAppleExpirationTime = CMSSignedAttributes(rawValue: 6)
}
public enum CMSCertificateChainMode: UInt32, Sendable {
  case none
  case signerOnly
  case chain
  case chainWithRoot
  case chainWithRootOrFail
}
public enum CMSSignerStatus: UInt32, Sendable {
  case unsigned
  case valid
  case needsDetachedContent
  case invalidSignature
  case invalidCert
  case invalidIndex
}
public enum SSLProtocolSide: Int32, Sendable {
  case serverSide
  case clientSide
}
public enum SSLConnectionType: Int32, Sendable {
  case streamType
  case datagramType
}
open class SSLContext: NSObject, @unchecked Sendable {
}
public enum SSLSessionOption: Int32, Sendable {
  case breakOnServerAuth
  case breakOnCertRequested
  case breakOnClientAuth
  case falseStart
  case sendOneByteRecord
  case allowServerIdentityChange
  case fallback
  case breakOnClientHello
  case allowRenegotiation
  case enableSessionTickets
}
public enum SSLAuthenticate: Int32, Sendable {
  case neverAuthenticate
  case alwaysAuthenticate
  case tryAuthenticate
}
public enum SSLSessionState: Int32, Sendable {
  case idle
  case handshake
  case connected
  case closed
  case aborted
}
public enum tls_protocol_version_t: UInt16, Sendable {
  case TLSv10 = 769
  case TLSv11 = 770
  case TLSv12 = 771
  case TLSv13 = 772
  case DTLSv10 = 65279
  case DTLSv12 = 65277
}
public enum SSLProtocol: Int32, Sendable {
  case sslProtocolUnknown = 0
  case sslProtocol2 = 1
  case sslProtocol3 = 2
  case sslProtocol3Only = 3
  case sslProtocolAll = 6
  case tlsProtocol1 = 4
  case tlsProtocol1Only = 5
  case tlsProtocol11 = 7
  case tlsProtocol12 = 8
  case tlsProtocol13 = 10
  case tlsProtocolMaxSupported = 999
  case dtlsProtocol1 = 9
  case dtlsProtocol12 = 11
}
public enum tls_ciphersuite_group_t: UInt16, Sendable {
  case ats = 3
  case ats_compatibility = 4
  case compatibility = 1
  case `default` = 0
  case legacy = 2
  case ats_fcp_v2_1 = 5
}
public enum tls_ciphersuite_t: UInt16, Sendable {
  case AES_128_GCM_SHA256 = 4865
  case AES_256_GCM_SHA384 = 4866
  case CHACHA20_POLY1305_SHA256 = 4867
  case ECDHE_ECDSA_WITH_3DES_EDE_CBC_SHA = 49160
  case ECDHE_ECDSA_WITH_AES_128_CBC_SHA = 49161
  case ECDHE_ECDSA_WITH_AES_128_CBC_SHA256 = 49187
  case ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 = 49195
  case ECDHE_ECDSA_WITH_AES_256_CBC_SHA = 49162
  case ECDHE_ECDSA_WITH_AES_256_CBC_SHA384 = 49188
  case ECDHE_ECDSA_WITH_AES_256_GCM_SHA384 = 49196
  case ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256 = 52393
  case ECDHE_RSA_WITH_3DES_EDE_CBC_SHA = 49170
  case ECDHE_RSA_WITH_AES_128_CBC_SHA = 49171
  case ECDHE_RSA_WITH_AES_128_CBC_SHA256 = 49191
  case ECDHE_RSA_WITH_AES_128_GCM_SHA256 = 49199
  case ECDHE_RSA_WITH_AES_256_CBC_SHA = 49172
  case ECDHE_RSA_WITH_AES_256_CBC_SHA384 = 49192
  case ECDHE_RSA_WITH_AES_256_GCM_SHA384 = 49200
  case ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 = 52392
  case RSA_WITH_3DES_EDE_CBC_SHA = 10
  case RSA_WITH_AES_128_CBC_SHA = 47
  case RSA_WITH_AES_128_CBC_SHA256 = 60
  case RSA_WITH_AES_128_GCM_SHA256 = 156
  case RSA_WITH_AES_256_CBC_SHA = 53
  case RSA_WITH_AES_256_CBC_SHA256 = 61
  case RSA_WITH_AES_256_GCM_SHA384 = 157
}
public enum SSLCiphersuiteGroup: Int32, Sendable {
  case `default`
  case compatibility
  case legacy
  case ATS
  case atsCompatibility
  case atsfcp_v2_1
}
public enum SSLClientCertificateState: Int32, Sendable {
  case certNone
  case certRequested
  case certSent
  case certRejected
}
public protocol OS_sec_certificate {
}
public protocol OS_sec_identity {
}
public protocol OS_sec_object {
}
public protocol OS_sec_protocol_metadata {
}
public protocol OS_sec_protocol_options {
}
public protocol OS_sec_trust {
}
public struct extension_data_format: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct SecCEBasicConstraints: @unchecked Sendable {
  public var critical: Bool = false
  public var isCA: Bool = false
  public var pathLenConstraint: UInt32 = 0
  public var pathLenConstraintPresent: Bool = false
  public var present: Bool = false
  public init() {  }
  public init(present: Bool, critical: Bool, isCA: Bool, pathLenConstraintPresent: Bool, pathLenConstraint: UInt32) { self.present = present; self.critical = critical; self.isCA = isCA; self.pathLenConstraintPresent = pathLenConstraintPresent; self.pathLenConstraint = pathLenConstraint }
}
public struct SecCEPolicyConstraints: @unchecked Sendable {
  public var critical: Bool = false
  public var inhibitPolicyMapping: UInt32 = 0
  public var inhibitPolicyMappingPresent: Bool = false
  public var present: Bool = false
  public var requireExplicitPolicy: UInt32 = 0
  public var requireExplicitPolicyPresent: Bool = false
  public init() {  }
  public init(present: Bool, critical: Bool, requireExplicitPolicyPresent: Bool, requireExplicitPolicy: UInt32, inhibitPolicyMappingPresent: Bool, inhibitPolicyMapping: UInt32) { self.present = present; self.critical = critical; self.requireExplicitPolicyPresent = requireExplicitPolicyPresent; self.requireExplicitPolicy = requireExplicitPolicy; self.inhibitPolicyMappingPresent = inhibitPolicyMappingPresent; self.inhibitPolicyMapping = inhibitPolicyMapping }
}
// let callerSecuritySession: SecuritySessionId
// let noSecuritySession: SecuritySessionId
nonisolated(unsafe) public let kSecAttrAccess: CFString = "kSecAttrAccess"
nonisolated(unsafe) public let kSecAttrSyncViewHint: CFString = "kSecAttrSyncViewHint"
nonisolated(unsafe) public let kSecAttrPersistantReference: CFString = "kSecAttrPersistantReference"
nonisolated(unsafe) public let kSecAttrPersistentReference: CFString = "kSecAttrPersistentReference"
nonisolated(unsafe) public let kSecUseUserIndependentKeychain: CFString = "kSecUseUserIndependentKeychain"
nonisolated(unsafe) public let kSecAttrPRF: CFString = "kSecAttrPRF"
nonisolated(unsafe) public let kSecAttrSalt: CFString = "kSecAttrSalt"
nonisolated(unsafe) public let kSecAttrRounds: CFString = "kSecAttrRounds"
nonisolated(unsafe) public let kSecAttrIsSensitive: CFString = "kSecAttrIsSensitive"
nonisolated(unsafe) public let kSecAttrIsExtractable: CFString = "kSecAttrIsExtractable"
nonisolated(unsafe) public let kSecAttrKeyTypeDSA: CFString = "kSecAttrKeyTypeDSA"
nonisolated(unsafe) public let kSecAttrKeyTypeAES: CFString = "kSecAttrKeyTypeAES"
nonisolated(unsafe) public let kSecAttrKeyTypeDES: CFString = "kSecAttrKeyTypeDES"
nonisolated(unsafe) public let kSecAttrKeyType3DES: CFString = "kSecAttrKeyType3DES"
nonisolated(unsafe) public let kSecAttrKeyTypeRC4: CFString = "kSecAttrKeyTypeRC4"
nonisolated(unsafe) public let kSecAttrKeyTypeRC2: CFString = "kSecAttrKeyTypeRC2"
nonisolated(unsafe) public let kSecAttrKeyTypeCAST: CFString = "kSecAttrKeyTypeCAST"
nonisolated(unsafe) public let kSecAttrKeyTypeECDSA: CFString = "kSecAttrKeyTypeECDSA"
nonisolated(unsafe) public let kSecAttrPRFHmacAlgSHA1: CFString = "kSecAttrPRFHmacAlgSHA1"
nonisolated(unsafe) public let kSecAttrPRFHmacAlgSHA224: CFString = "kSecAttrPRFHmacAlgSHA224"
nonisolated(unsafe) public let kSecAttrPRFHmacAlgSHA256: CFString = "kSecAttrPRFHmacAlgSHA256"
nonisolated(unsafe) public let kSecAttrPRFHmacAlgSHA384: CFString = "kSecAttrPRFHmacAlgSHA384"
nonisolated(unsafe) public let kSecAttrPRFHmacAlgSHA512: CFString = "kSecAttrPRFHmacAlgSHA512"
nonisolated(unsafe) public let kSecMatchSubjectStartsWith: CFString = "kSecMatchSubjectStartsWith"
nonisolated(unsafe) public let kSecMatchSubjectEndsWith: CFString = "kSecMatchSubjectEndsWith"
nonisolated(unsafe) public let kSecMatchSubjectWholeString: CFString = "kSecMatchSubjectWholeString"
nonisolated(unsafe) public let kSecMatchDiacriticInsensitive: CFString = "kSecMatchDiacriticInsensitive"
nonisolated(unsafe) public let kSecMatchWidthInsensitive: CFString = "kSecMatchWidthInsensitive"
nonisolated(unsafe) public let kSecUseKeychain: CFString = "kSecUseKeychain"
public func SecAccessControlGetTypeID() -> CFTypeID { _missing("SecAccessControlGetTypeID") }
public func SecItemExport(_ a: CFTypeRef, _ b: SecExternalFormat, _ c: SecItemImportExportFlags, _ d: UnsafePointer<SecItemImportExportKeyParameters>?, _ e: UnsafeMutablePointer<CFData?>) -> OSStatus { _idle(); return -4 }
public let SEC_KEY_IMPORT_EXPORT_PARAMS_VERSION: Int32 = 0
public let kSecKeyKeyClass: Int32 = 0
public let kSecKeyPrintName: Int32 = 0
public let kSecKeyAlias: Int32 = 0
public let kSecKeyPermanent: Int32 = 0
public let kSecKeyPrivate: Int32 = 0
public let kSecKeyModifiable: Int32 = 0
public let kSecKeyLabel: Int32 = 0
public let kSecKeyApplicationTag: Int32 = 0
public let kSecKeyKeyCreator: Int32 = 0
public let kSecKeyKeyType: Int32 = 0
public let kSecKeyKeySizeInBits: Int32 = 0
public let kSecKeyEffectiveKeySize: Int32 = 0
public let kSecKeyStartDate: Int32 = 0
public let kSecKeyEndDate: Int32 = 0
public let kSecKeySensitive: Int32 = 0
public let kSecKeyAlwaysSensitive: Int32 = 0
public let kSecKeyExtractable: Int32 = 0
public let kSecKeyNeverExtractable: Int32 = 0
public let kSecKeyEncrypt: Int32 = 0
public let kSecKeyDecrypt: Int32 = 0
public let kSecKeyDerive: Int32 = 0
public let kSecKeySign: Int32 = 0
public let kSecKeyVerify: Int32 = 0
public let kSecKeySignRecover: Int32 = 0
public let kSecKeyVerifyRecover: Int32 = 0
public let kSecKeyWrap: Int32 = 0
public let kSecKeyUnwrap: Int32 = 0
public let SEC_KEYCHAIN_SETTINGS_VERS1: Int32 = 0
public let kSecUnlockStateStatus: UInt32 = 0
public let kSecReadPermStatus: UInt32 = 0
public let kSecWritePermStatus: UInt32 = 0
public let kSecUseOnlyUID: Int = 0
public let kSecUseOnlyGID: Int = 0
public let kSecHonorRoot: Int = 0
public let kSecMatchBits: Int = 0
nonisolated(unsafe) public let kSecACLAuthorizationAny: CFString = "kSecACLAuthorizationAny"
nonisolated(unsafe) public let kSecACLAuthorizationLogin: CFString = "kSecACLAuthorizationLogin"
nonisolated(unsafe) public let kSecACLAuthorizationGenKey: CFString = "kSecACLAuthorizationGenKey"
nonisolated(unsafe) public let kSecACLAuthorizationDelete: CFString = "kSecACLAuthorizationDelete"
nonisolated(unsafe) public let kSecACLAuthorizationExportWrapped: CFString = "kSecACLAuthorizationExportWrapped"
nonisolated(unsafe) public let kSecACLAuthorizationExportClear: CFString = "kSecACLAuthorizationExportClear"
nonisolated(unsafe) public let kSecACLAuthorizationImportWrapped: CFString = "kSecACLAuthorizationImportWrapped"
nonisolated(unsafe) public let kSecACLAuthorizationImportClear: CFString = "kSecACLAuthorizationImportClear"
nonisolated(unsafe) public let kSecACLAuthorizationSign: CFString = "kSecACLAuthorizationSign"
nonisolated(unsafe) public let kSecACLAuthorizationEncrypt: CFString = "kSecACLAuthorizationEncrypt"
nonisolated(unsafe) public let kSecACLAuthorizationDecrypt: CFString = "kSecACLAuthorizationDecrypt"
nonisolated(unsafe) public let kSecACLAuthorizationMAC: CFString = "kSecACLAuthorizationMAC"
nonisolated(unsafe) public let kSecACLAuthorizationDerive: CFString = "kSecACLAuthorizationDerive"
nonisolated(unsafe) public let kSecACLAuthorizationKeychainCreate: CFString = "kSecACLAuthorizationKeychainCreate"
nonisolated(unsafe) public let kSecACLAuthorizationKeychainDelete: CFString = "kSecACLAuthorizationKeychainDelete"
nonisolated(unsafe) public let kSecACLAuthorizationKeychainItemRead: CFString = "kSecACLAuthorizationKeychainItemRead"
nonisolated(unsafe) public let kSecACLAuthorizationKeychainItemInsert: CFString = "kSecACLAuthorizationKeychainItemInsert"
nonisolated(unsafe) public let kSecACLAuthorizationKeychainItemModify: CFString = "kSecACLAuthorizationKeychainItemModify"
nonisolated(unsafe) public let kSecACLAuthorizationKeychainItemDelete: CFString = "kSecACLAuthorizationKeychainItemDelete"
nonisolated(unsafe) public let kSecACLAuthorizationChangeACL: CFString = "kSecACLAuthorizationChangeACL"
nonisolated(unsafe) public let kSecACLAuthorizationChangeOwner: CFString = "kSecACLAuthorizationChangeOwner"
nonisolated(unsafe) public let kSecACLAuthorizationIntegrity: CFString = "kSecACLAuthorizationIntegrity"
nonisolated(unsafe) public let kSecACLAuthorizationPartitionID: CFString = "kSecACLAuthorizationPartitionID"
public func SecTrustedApplicationGetTypeID() -> CFTypeID { _missing("SecTrustedApplicationGetTypeID") }
public func SecCodeCopySelf(_ a: SecCSFlags, _ b: UnsafeMutablePointer<SecCode?>) -> OSStatus { _idle(); return -4 }
public func SecCodeGetTypeID() -> CFTypeID { _missing("SecCodeGetTypeID") }
public func SecStaticCodeCreateWithPath(_ a: CFURL, _ b: SecCSFlags, _ c: UnsafeMutablePointer<SecStaticCode?>) -> OSStatus { _idle(); return -4 }
public func SecStaticCodeCreateWithPathAndAttributes(_ a: CFURL, _ b: SecCSFlags, _ c: CFDictionary, _ d: UnsafeMutablePointer<SecStaticCode?>) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kSecCodeAttributeArchitecture: CFString = "kSecCodeAttributeArchitecture"
nonisolated(unsafe) public let kSecCodeAttributeSubarchitecture: CFString = "kSecCodeAttributeSubarchitecture"
nonisolated(unsafe) public let kSecCodeAttributeBundleVersion: CFString = "kSecCodeAttributeBundleVersion"
nonisolated(unsafe) public let kSecCodeAttributeUniversalFileOffset: CFString = "kSecCodeAttributeUniversalFileOffset"
public func SecStaticCodeGetTypeID() -> CFTypeID { _missing("SecStaticCodeGetTypeID") }
public func SecCodeCopyPath(_ a: SecStaticCode, _ b: SecCSFlags, _ c: UnsafeMutablePointer<CFURL?>) -> OSStatus { _idle(); return -4 }
public func SecCodeCopyStaticCode(_ a: SecCode, _ b: SecCSFlags, _ c: UnsafeMutablePointer<SecStaticCode?>) -> OSStatus { _idle(); return -4 }
public let kSecCSUseAllArchitectures: UInt32 = 0
public func SecCodeCopySigningInformation(_ a: SecStaticCode, _ b: SecCSFlags, _ c: UnsafeMutablePointer<CFDictionary?>) -> OSStatus { _idle(); return -4 }
public let kSecCSInternalInformation: UInt32 = 0
public let kSecCSSigningInformation: UInt32 = 0
public let kSecCSRequirementInformation: UInt32 = 0
public let kSecCSDynamicInformation: UInt32 = 0
public let kSecCSContentInformation: UInt32 = 0
public let kSecCSSkipResourceDirectory: UInt32 = 0
public let kSecCSCalculateCMSDigest: UInt32 = 0
nonisolated(unsafe) public let kSecCodeInfoCdHashes: CFString = "kSecCodeInfoCdHashes"
nonisolated(unsafe) public let kSecCodeInfoCertificates: CFString = "kSecCodeInfoCertificates"
nonisolated(unsafe) public let kSecCodeInfoChangedFiles: CFString = "kSecCodeInfoChangedFiles"
nonisolated(unsafe) public let kSecCodeInfoCMS: CFString = "kSecCodeInfoCMS"
nonisolated(unsafe) public let kSecCodeInfoDesignatedRequirement: CFString = "kSecCodeInfoDesignatedRequirement"
nonisolated(unsafe) public let kSecCodeInfoDigestAlgorithm: CFString = "kSecCodeInfoDigestAlgorithm"
nonisolated(unsafe) public let kSecCodeInfoDigestAlgorithms: CFString = "kSecCodeInfoDigestAlgorithms"
nonisolated(unsafe) public let kSecCodeInfoEntitlements: CFString = "kSecCodeInfoEntitlements"
nonisolated(unsafe) public let kSecCodeInfoEntitlementsDict: CFString = "kSecCodeInfoEntitlementsDict"
nonisolated(unsafe) public let kSecCodeInfoFormat: CFString = "kSecCodeInfoFormat"
nonisolated(unsafe) public let kSecCodeInfoFlags: CFString = "kSecCodeInfoFlags"
nonisolated(unsafe) public let kSecCodeInfoIdentifier: CFString = "kSecCodeInfoIdentifier"
nonisolated(unsafe) public let kSecCodeInfoImplicitDesignatedRequirement: CFString = "kSecCodeInfoImplicitDesignatedRequirement"
nonisolated(unsafe) public let kSecCodeInfoMainExecutable: CFString = "kSecCodeInfoMainExecutable"
nonisolated(unsafe) public let kSecCodeInfoPList: CFString = "kSecCodeInfoPList"
nonisolated(unsafe) public let kSecCodeInfoPlatformIdentifier: CFString = "kSecCodeInfoPlatformIdentifier"
nonisolated(unsafe) public let kSecCodeInfoRequirements: CFString = "kSecCodeInfoRequirements"
nonisolated(unsafe) public let kSecCodeInfoRequirementData: CFString = "kSecCodeInfoRequirementData"
nonisolated(unsafe) public let kSecCodeInfoRuntimeVersion: CFString = "kSecCodeInfoRuntimeVersion"
nonisolated(unsafe) public let kSecCodeInfoSource: CFString = "kSecCodeInfoSource"
nonisolated(unsafe) public let kSecCodeInfoStatus: CFString = "kSecCodeInfoStatus"
nonisolated(unsafe) public let kSecCodeInfoTeamIdentifier: CFString = "kSecCodeInfoTeamIdentifier"
nonisolated(unsafe) public let kSecCodeInfoTime: CFString = "kSecCodeInfoTime"
nonisolated(unsafe) public let kSecCodeInfoTimestamp: CFString = "kSecCodeInfoTimestamp"
nonisolated(unsafe) public let kSecCodeInfoTrust: CFString = "kSecCodeInfoTrust"
nonisolated(unsafe) public let kSecCodeInfoUnique: CFString = "kSecCodeInfoUnique"
public func SecCodeCopyDesignatedRequirement(_ a: SecStaticCode, _ b: SecCSFlags, _ c: UnsafeMutablePointer<SecRequirement?>) -> OSStatus { _idle(); return -4 }
public func SecRequirementGetTypeID() -> CFTypeID { _missing("SecRequirementGetTypeID") }
public func SecRequirementCopyData(_ a: SecRequirement, _ b: SecCSFlags, _ c: UnsafeMutablePointer<CFData?>) -> OSStatus { _idle(); return -4 }
public func SecRequirementCreateWithData(_ a: CFData, _ b: SecCSFlags, _ c: UnsafeMutablePointer<SecRequirement?>) -> OSStatus { _idle(); return -4 }
public func SecRequirementCopyString(_ a: SecRequirement, _ b: SecCSFlags, _ c: UnsafeMutablePointer<CFString?>) -> OSStatus { _idle(); return -4 }
public func SecRequirementCreateWithString(_ a: CFString, _ b: SecCSFlags, _ c: UnsafeMutablePointer<SecRequirement?>) -> OSStatus { _idle(); return -4 }
public func SecRequirementCreateWithStringAndErrors(_ a: CFString, _ b: SecCSFlags, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?, _ d: UnsafeMutablePointer<SecRequirement?>) -> OSStatus { _idle(); return -4 }
public func SecCodeCopyGuestWithAttributes(_ a: SecCode?, _ b: CFDictionary?, _ c: SecCSFlags, _ d: UnsafeMutablePointer<SecCode?>) -> OSStatus { _idle(); return -4 }
// let kSecNoGuest: SecGuestRef
public let kSecCSDedicatedHost: UInt32 = 0
public let kSecCSGenerateGuestHash: UInt32 = 0
nonisolated(unsafe) public let kSecGuestAttributeArchitecture: CFString = "kSecGuestAttributeArchitecture"
nonisolated(unsafe) public let kSecGuestAttributeAudit: CFString = "kSecGuestAttributeAudit"
nonisolated(unsafe) public let kSecGuestAttributeCanonical: CFString = "kSecGuestAttributeCanonical"
nonisolated(unsafe) public let kSecGuestAttributeDynamicCode: CFString = "kSecGuestAttributeDynamicCode"
nonisolated(unsafe) public let kSecGuestAttributeDynamicCodeInfoPlist: CFString = "kSecGuestAttributeDynamicCodeInfoPlist"
nonisolated(unsafe) public let kSecGuestAttributeHash: CFString = "kSecGuestAttributeHash"
nonisolated(unsafe) public let kSecGuestAttributeMachPort: CFString = "kSecGuestAttributeMachPort"
nonisolated(unsafe) public let kSecGuestAttributePid: CFString = "kSecGuestAttributePid"
nonisolated(unsafe) public let kSecGuestAttributeSubarchitecture: CFString = "kSecGuestAttributeSubarchitecture"
public func SecCodeCopyHost(_ a: SecCode, _ b: SecCSFlags, _ c: UnsafeMutablePointer<SecCode?>) -> OSStatus { _idle(); return -4 }
public func SecCodeMapMemory(_ a: SecStaticCode, _ b: SecCSFlags) -> OSStatus { _idle(); return -4 }
public func SecTaskCreateFromSelf(_ a: CFAllocator?) -> SecTask? { _idle(); return nil }
public func SecTaskGetTypeID() -> CFTypeID { _missing("SecTaskGetTypeID") }
public func SecTaskCopySigningIdentifier(_ a: SecTask, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFString? { _idle(); return nil }
public func SecTaskCopyValueForEntitlement(_ a: SecTask, _ b: CFString, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFTypeRef? { _idle(); return nil }
public func SecTaskCopyValuesForEntitlements(_ a: SecTask, _ b: CFArray, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFDictionary? { _idle(); return nil }
public func SecCodeCheckValidity(_ a: SecCode, _ b: SecCSFlags, _ c: SecRequirement?) -> OSStatus { _idle(); return -4 }
public func SecCodeCheckValidityWithErrors(_ a: SecCode, _ b: SecCSFlags, _ c: SecRequirement?, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> OSStatus { _idle(); return -4 }
public func SecStaticCodeCheckValidity(_ a: SecStaticCode, _ b: SecCSFlags, _ c: SecRequirement?) -> OSStatus { _idle(); return -4 }
public func SecStaticCodeCheckValidityWithErrors(_ a: SecStaticCode, _ b: SecCSFlags, _ c: SecRequirement?, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> OSStatus { _idle(); return -4 }
public let kSecCSCheckAllArchitectures: UInt32 = 0
public let kSecCSDoNotValidateExecutable: UInt32 = 0
public let kSecCSDoNotValidateResources: UInt32 = 0
public let kSecCSBasicValidateOnly: UInt32 = 0
public let kSecCSCheckNestedCode: UInt32 = 0
public let kSecCSStrictValidate: UInt32 = 0
public let kSecCSFullReport: UInt32 = 0
public let kSecCSCheckGatekeeperArchitectures: UInt32 = 0
public let kSecCSRestrictSymlinks: UInt32 = 0
public let kSecCSRestrictToAppLike: UInt32 = 0
public let kSecCSRestrictSidebandData: UInt32 = 0
public let kSecCSUseSoftwareSigningCert: UInt32 = 0
public let kSecCSValidatePEH: UInt32 = 0
public let kSecCSSingleThreaded: UInt32 = 0
public let errSecCSAmbiguousBundleFormat: OSStatus = 0
public let errSecCSBadBundleFormat: OSStatus = 0
public let errSecCSBadDictionaryFormat: OSStatus = 0
public let errSecCSBadDiskImageFormat: OSStatus = 0
public let errSecCSBadObjectFormat: OSStatus = 0
public let errSecCSDBAccess: OSStatus = 0
public let errSecCSDBDenied: OSStatus = 0
public let errSecCSDbCorrupt: OSStatus = 0
public let errSecCSSigDBAccess: OSStatus = 0
public let errSecCSSigDBDenied: OSStatus = 0
public let errSecCSHostProtocolContradiction: OSStatus = 0
public let errSecCSHostProtocolDedicationError: OSStatus = 0
public let errSecCSHostProtocolInvalidAttribute: OSStatus = 0
public let errSecCSHostProtocolInvalidHash: OSStatus = 0
public let errSecCSHostProtocolNotProxy: OSStatus = 0
public let errSecCSHostProtocolRelativePath: OSStatus = 0
public let errSecCSHostProtocolStateError: OSStatus = 0
public let errSecCSHostProtocolUnrelated: OSStatus = 0
public let errSecCSSignatureFailed: OSStatus = 0
public let errSecCSSignatureInvalid: OSStatus = 0
public let errSecCSSignatureNotVerifiable: OSStatus = 0
public let errSecCSSignatureUnsupported: OSStatus = 0
public let errSecCSUnsigned: OSStatus = 0
public let errSecCSUnsignedNestedCode: OSStatus = 0
public let errSecCSUnsupportedDigestAlgorithm: OSStatus = 0
public let errSecCSSignatureUntrusted: OSStatus = 0
public let errSecCSDSStoreSymlink: OSStatus = 0
public let errSecCSFileHardQuarantined: OSStatus = 0
public let errSecCSInvalidSymlink: OSStatus = 0
public let errSecCSNoMainExecutable: OSStatus = 0
public let errSecCSRegularFile: OSStatus = 0
public let errSecCSUnsealedAppRoot: OSStatus = 0
public let errSecCSUnsealedFrameworkRoot: OSStatus = 0
public let errSecCSResourceDirectoryFailed: OSStatus = 0
public let errSecCSResourceNotSupported: OSStatus = 0
public let errSecCSResourceRulesInvalid: OSStatus = 0
public let errSecCSResourcesInvalid: OSStatus = 0
public let errSecCSResourcesNotFound: OSStatus = 0
public let errSecCSResourcesNotSealed: OSStatus = 0
public let errSecCSBadCallbackValue: OSStatus = 0
public let errSecCSBadFrameworkVersion: OSStatus = 0
public let errSecCSBadLVArch: OSStatus = 0
public let errSecCSBadMainExecutable: OSStatus = 0
public let errSecCSBadNestedCode: OSStatus = 0
public let errSecCSBadResource: OSStatus = 0
public let errSecCSCMSTooLarge: OSStatus = 0
public let errSecCSCancelled: OSStatus = 0
public let errSecCSGuestInvalid: OSStatus = 0
public let errSecCSHelperFailed: OSStatus = 0
public let errSecCSHostReject: OSStatus = 0
public let errSecCSInfoPlistFailed: OSStatus = 0
public let errSecCSInternalError: OSStatus = 0
public let errSecCSInvalidAttributeValues: OSStatus = 0
public let errSecCSInvalidFlags: OSStatus = 0
public let errSecCSInvalidObjectRef: OSStatus = 0
public let errSecCSInvalidPlatform: OSStatus = 0
public let errSecCSMultipleGuests: OSStatus = 0
public let errSecCSNoMatches: OSStatus = 0
public let errSecCSNoSuchCode: OSStatus = 0
public let errSecCSNotAHost: OSStatus = 0
public let errSecCSNotAppLike: OSStatus = 0
public let errSecCSNotSupported: OSStatus = 0
public let errSecCSObjectRequired: OSStatus = 0
public let errSecCSOutdated: OSStatus = 0
public let errSecCSReqFailed: OSStatus = 0
public let errSecCSReqInvalid: OSStatus = 0
public let errSecCSReqUnsupported: OSStatus = 0
public let errSecCSStaticCodeChanged: OSStatus = 0
public let errSecCSStaticCodeNotFound: OSStatus = 0
public let errSecCSTooBig: OSStatus = 0
public let errSecCSUnimplemented: OSStatus = 0
public let errSecCSUnsupportedGuestAttributes: OSStatus = 0
public let errSecCSVetoed: OSStatus = 0
public let errSecCSWeakResourceEnvelope: OSStatus = 0
public let errSecCSWeakResourceRules: OSStatus = 0
public let errSecCSBadTeamIdentifier: OSStatus = 0
public let errSecCSInvalidAssociatedFileData: OSStatus = 0
public let errSecCSInvalidTeamIdentifier: OSStatus = 0
public let errSecMultipleExecSegments: OSStatus = 0
public let errSecCSInvalidEntitlements: OSStatus = 0
public let errSecCSInvalidRuntimeVersion: OSStatus = 0
public let errSecCSRevokedNotarization: OSStatus = 0
nonisolated(unsafe) public let kSecCFErrorArchitecture: CFString = "kSecCFErrorArchitecture"
nonisolated(unsafe) public let kSecCFErrorPattern: CFString = "kSecCFErrorPattern"
nonisolated(unsafe) public let kSecCFErrorResourceSeal: CFString = "kSecCFErrorResourceSeal"
nonisolated(unsafe) public let kSecCFErrorResourceAdded: CFString = "kSecCFErrorResourceAdded"
nonisolated(unsafe) public let kSecCFErrorResourceAltered: CFString = "kSecCFErrorResourceAltered"
nonisolated(unsafe) public let kSecCFErrorResourceMissing: CFString = "kSecCFErrorResourceMissing"
nonisolated(unsafe) public let kSecCFErrorResourceSideband: CFString = "kSecCFErrorResourceSideband"
nonisolated(unsafe) public let kSecCFErrorInfoPlist: CFString = "kSecCFErrorInfoPlist"
nonisolated(unsafe) public let kSecCFErrorGuestAttributes: CFString = "kSecCFErrorGuestAttributes"
nonisolated(unsafe) public let kSecCFErrorRequirementSyntax: CFString = "kSecCFErrorRequirementSyntax"
nonisolated(unsafe) public let kSecCFErrorPath: CFString = "kSecCFErrorPath"
public func SecCertificateGetTypeID() -> CFTypeID { _missing("SecCertificateGetTypeID") }
public func SecCertificateCopyShortDescription(_ a: CFAllocator?, _ b: SecCertificate, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFString? { _idle(); return nil }
public func SecCertificateCopyLongDescription(_ a: CFAllocator?, _ b: SecCertificate, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFString? { _idle(); return nil }
public func SecCertificateCopyValues(_ a: SecCertificate, _ b: CFArray?, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFDictionary? { _idle(); return nil }
nonisolated(unsafe) public let kSecOIDADC_CERT_POLICY: CFString = "kSecOIDADC_CERT_POLICY"
nonisolated(unsafe) public let kSecOIDAPPLE_CERT_POLICY: CFString = "kSecOIDAPPLE_CERT_POLICY"
nonisolated(unsafe) public let kSecOIDAPPLE_EKU_CODE_SIGNING: CFString = "kSecOIDAPPLE_EKU_CODE_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EKU_CODE_SIGNING_DEV: CFString = "kSecOIDAPPLE_EKU_CODE_SIGNING_DEV"
nonisolated(unsafe) public let kSecOIDAPPLE_EKU_ICHAT_ENCRYPTION: CFString = "kSecOIDAPPLE_EKU_ICHAT_ENCRYPTION"
nonisolated(unsafe) public let kSecOIDAPPLE_EKU_ICHAT_SIGNING: CFString = "kSecOIDAPPLE_EKU_ICHAT_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EKU_RESOURCE_SIGNING: CFString = "kSecOIDAPPLE_EKU_RESOURCE_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EKU_SYSTEM_IDENTITY: CFString = "kSecOIDAPPLE_EKU_SYSTEM_IDENTITY"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION: CFString = "kSecOIDAPPLE_EXTENSION"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_AAI_INTERMEDIATE: CFString = "kSecOIDAPPLE_EXTENSION_AAI_INTERMEDIATE"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_ADC_APPLE_SIGNING: CFString = "kSecOIDAPPLE_EXTENSION_ADC_APPLE_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_ADC_DEV_SIGNING: CFString = "kSecOIDAPPLE_EXTENSION_ADC_DEV_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_APPLEID_INTERMEDIATE: CFString = "kSecOIDAPPLE_EXTENSION_APPLEID_INTERMEDIATE"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_APPLE_SIGNING: CFString = "kSecOIDAPPLE_EXTENSION_APPLE_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_CODE_SIGNING: CFString = "kSecOIDAPPLE_EXTENSION_CODE_SIGNING"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_INTERMEDIATE_MARKER: CFString = "kSecOIDAPPLE_EXTENSION_INTERMEDIATE_MARKER"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_ITMS_INTERMEDIATE: CFString = "kSecOIDAPPLE_EXTENSION_ITMS_INTERMEDIATE"
nonisolated(unsafe) public let kSecOIDAPPLE_EXTENSION_WWDR_INTERMEDIATE: CFString = "kSecOIDAPPLE_EXTENSION_WWDR_INTERMEDIATE"
nonisolated(unsafe) public let kSecOIDAuthorityInfoAccess: CFString = "kSecOIDAuthorityInfoAccess"
nonisolated(unsafe) public let kSecOIDAuthorityKeyIdentifier: CFString = "kSecOIDAuthorityKeyIdentifier"
nonisolated(unsafe) public let kSecOIDBasicConstraints: CFString = "kSecOIDBasicConstraints"
nonisolated(unsafe) public let kSecOIDBiometricInfo: CFString = "kSecOIDBiometricInfo"
nonisolated(unsafe) public let kSecOIDCSSMKeyStruct: CFString = "kSecOIDCSSMKeyStruct"
nonisolated(unsafe) public let kSecOIDCertIssuer: CFString = "kSecOIDCertIssuer"
nonisolated(unsafe) public let kSecOIDCertificatePolicies: CFString = "kSecOIDCertificatePolicies"
nonisolated(unsafe) public let kSecOIDClientAuth: CFString = "kSecOIDClientAuth"
nonisolated(unsafe) public let kSecOIDCollectiveStateProvinceName: CFString = "kSecOIDCollectiveStateProvinceName"
nonisolated(unsafe) public let kSecOIDCollectiveStreetAddress: CFString = "kSecOIDCollectiveStreetAddress"
nonisolated(unsafe) public let kSecOIDCommonName: CFString = "kSecOIDCommonName"
nonisolated(unsafe) public let kSecOIDCountryName: CFString = "kSecOIDCountryName"
nonisolated(unsafe) public let kSecOIDCrlDistributionPoints: CFString = "kSecOIDCrlDistributionPoints"
nonisolated(unsafe) public let kSecOIDCrlNumber: CFString = "kSecOIDCrlNumber"
nonisolated(unsafe) public let kSecOIDCrlReason: CFString = "kSecOIDCrlReason"
nonisolated(unsafe) public let kSecOIDDOTMAC_CERT_EMAIL_ENCRYPT: CFString = "kSecOIDDOTMAC_CERT_EMAIL_ENCRYPT"
nonisolated(unsafe) public let kSecOIDDOTMAC_CERT_EMAIL_SIGN: CFString = "kSecOIDDOTMAC_CERT_EMAIL_SIGN"
nonisolated(unsafe) public let kSecOIDDOTMAC_CERT_EXTENSION: CFString = "kSecOIDDOTMAC_CERT_EXTENSION"
nonisolated(unsafe) public let kSecOIDDOTMAC_CERT_IDENTITY: CFString = "kSecOIDDOTMAC_CERT_IDENTITY"
nonisolated(unsafe) public let kSecOIDDOTMAC_CERT_POLICY: CFString = "kSecOIDDOTMAC_CERT_POLICY"
nonisolated(unsafe) public let kSecOIDDeltaCrlIndicator: CFString = "kSecOIDDeltaCrlIndicator"
nonisolated(unsafe) public let kSecOIDDescription: CFString = "kSecOIDDescription"
nonisolated(unsafe) public let kSecOIDEKU_IPSec: CFString = "kSecOIDEKU_IPSec"
nonisolated(unsafe) public let kSecOIDEmailAddress: CFString = "kSecOIDEmailAddress"
nonisolated(unsafe) public let kSecOIDEmailProtection: CFString = "kSecOIDEmailProtection"
nonisolated(unsafe) public let kSecOIDExtendedKeyUsage: CFString = "kSecOIDExtendedKeyUsage"
nonisolated(unsafe) public let kSecOIDExtendedKeyUsageAny: CFString = "kSecOIDExtendedKeyUsageAny"
nonisolated(unsafe) public let kSecOIDExtendedUseCodeSigning: CFString = "kSecOIDExtendedUseCodeSigning"
nonisolated(unsafe) public let kSecOIDGivenName: CFString = "kSecOIDGivenName"
nonisolated(unsafe) public let kSecOIDHoldInstructionCode: CFString = "kSecOIDHoldInstructionCode"
nonisolated(unsafe) public let kSecOIDInvalidityDate: CFString = "kSecOIDInvalidityDate"
nonisolated(unsafe) public let kSecOIDIssuerAltName: CFString = "kSecOIDIssuerAltName"
nonisolated(unsafe) public let kSecOIDIssuingDistributionPoint: CFString = "kSecOIDIssuingDistributionPoint"
nonisolated(unsafe) public let kSecOIDIssuingDistributionPoints: CFString = "kSecOIDIssuingDistributionPoints"
nonisolated(unsafe) public let kSecOIDKERBv5_PKINIT_KP_CLIENT_AUTH: CFString = "kSecOIDKERBv5_PKINIT_KP_CLIENT_AUTH"
nonisolated(unsafe) public let kSecOIDKERBv5_PKINIT_KP_KDC: CFString = "kSecOIDKERBv5_PKINIT_KP_KDC"
nonisolated(unsafe) public let kSecOIDKeyUsage: CFString = "kSecOIDKeyUsage"
nonisolated(unsafe) public let kSecOIDLocalityName: CFString = "kSecOIDLocalityName"
nonisolated(unsafe) public let kSecOIDMS_NTPrincipalName: CFString = "kSecOIDMS_NTPrincipalName"
nonisolated(unsafe) public let kSecOIDMicrosoftSGC: CFString = "kSecOIDMicrosoftSGC"
nonisolated(unsafe) public let kSecOIDNameConstraints: CFString = "kSecOIDNameConstraints"
nonisolated(unsafe) public let kSecOIDNetscapeCertSequence: CFString = "kSecOIDNetscapeCertSequence"
nonisolated(unsafe) public let kSecOIDNetscapeCertType: CFString = "kSecOIDNetscapeCertType"
nonisolated(unsafe) public let kSecOIDNetscapeSGC: CFString = "kSecOIDNetscapeSGC"
nonisolated(unsafe) public let kSecOIDOCSPSigning: CFString = "kSecOIDOCSPSigning"
nonisolated(unsafe) public let kSecOIDOrganizationName: CFString = "kSecOIDOrganizationName"
nonisolated(unsafe) public let kSecOIDOrganizationalUnitName: CFString = "kSecOIDOrganizationalUnitName"
nonisolated(unsafe) public let kSecOIDPolicyConstraints: CFString = "kSecOIDPolicyConstraints"
nonisolated(unsafe) public let kSecOIDPolicyMappings: CFString = "kSecOIDPolicyMappings"
nonisolated(unsafe) public let kSecOIDPrivateKeyUsagePeriod: CFString = "kSecOIDPrivateKeyUsagePeriod"
nonisolated(unsafe) public let kSecOIDQC_Statements: CFString = "kSecOIDQC_Statements"
nonisolated(unsafe) public let kSecOIDSRVName: CFString = "kSecOIDSRVName"
nonisolated(unsafe) public let kSecOIDSerialNumber: CFString = "kSecOIDSerialNumber"
nonisolated(unsafe) public let kSecOIDServerAuth: CFString = "kSecOIDServerAuth"
nonisolated(unsafe) public let kSecOIDStateProvinceName: CFString = "kSecOIDStateProvinceName"
nonisolated(unsafe) public let kSecOIDStreetAddress: CFString = "kSecOIDStreetAddress"
nonisolated(unsafe) public let kSecOIDSubjectAltName: CFString = "kSecOIDSubjectAltName"
nonisolated(unsafe) public let kSecOIDSubjectDirectoryAttributes: CFString = "kSecOIDSubjectDirectoryAttributes"
nonisolated(unsafe) public let kSecOIDSubjectEmailAddress: CFString = "kSecOIDSubjectEmailAddress"
nonisolated(unsafe) public let kSecOIDSubjectInfoAccess: CFString = "kSecOIDSubjectInfoAccess"
nonisolated(unsafe) public let kSecOIDSubjectKeyIdentifier: CFString = "kSecOIDSubjectKeyIdentifier"
nonisolated(unsafe) public let kSecOIDSubjectPicture: CFString = "kSecOIDSubjectPicture"
nonisolated(unsafe) public let kSecOIDSubjectSignatureBitmap: CFString = "kSecOIDSubjectSignatureBitmap"
nonisolated(unsafe) public let kSecOIDSurname: CFString = "kSecOIDSurname"
nonisolated(unsafe) public let kSecOIDTimeStamping: CFString = "kSecOIDTimeStamping"
nonisolated(unsafe) public let kSecOIDTitle: CFString = "kSecOIDTitle"
nonisolated(unsafe) public let kSecOIDUseExemptions: CFString = "kSecOIDUseExemptions"
nonisolated(unsafe) public let kSecOIDX509V1CertificateIssuerUniqueId: CFString = "kSecOIDX509V1CertificateIssuerUniqueId"
nonisolated(unsafe) public let kSecOIDX509V1CertificateSubjectUniqueId: CFString = "kSecOIDX509V1CertificateSubjectUniqueId"
nonisolated(unsafe) public let kSecOIDX509V1IssuerName: CFString = "kSecOIDX509V1IssuerName"
nonisolated(unsafe) public let kSecOIDX509V1IssuerNameCStruct: CFString = "kSecOIDX509V1IssuerNameCStruct"
nonisolated(unsafe) public let kSecOIDX509V1IssuerNameLDAP: CFString = "kSecOIDX509V1IssuerNameLDAP"
nonisolated(unsafe) public let kSecOIDX509V1IssuerNameStd: CFString = "kSecOIDX509V1IssuerNameStd"
nonisolated(unsafe) public let kSecOIDX509V1SerialNumber: CFString = "kSecOIDX509V1SerialNumber"
nonisolated(unsafe) public let kSecOIDX509V1Signature: CFString = "kSecOIDX509V1Signature"
nonisolated(unsafe) public let kSecOIDX509V1SignatureAlgorithm: CFString = "kSecOIDX509V1SignatureAlgorithm"
nonisolated(unsafe) public let kSecOIDX509V1SignatureAlgorithmParameters: CFString = "kSecOIDX509V1SignatureAlgorithmParameters"
nonisolated(unsafe) public let kSecOIDX509V1SignatureAlgorithmTBS: CFString = "kSecOIDX509V1SignatureAlgorithmTBS"
nonisolated(unsafe) public let kSecOIDX509V1SignatureCStruct: CFString = "kSecOIDX509V1SignatureCStruct"
nonisolated(unsafe) public let kSecOIDX509V1SignatureStruct: CFString = "kSecOIDX509V1SignatureStruct"
nonisolated(unsafe) public let kSecOIDX509V1SubjectName: CFString = "kSecOIDX509V1SubjectName"
nonisolated(unsafe) public let kSecOIDX509V1SubjectNameCStruct: CFString = "kSecOIDX509V1SubjectNameCStruct"
nonisolated(unsafe) public let kSecOIDX509V1SubjectNameLDAP: CFString = "kSecOIDX509V1SubjectNameLDAP"
nonisolated(unsafe) public let kSecOIDX509V1SubjectNameStd: CFString = "kSecOIDX509V1SubjectNameStd"
nonisolated(unsafe) public let kSecOIDX509V1SubjectPublicKey: CFString = "kSecOIDX509V1SubjectPublicKey"
nonisolated(unsafe) public let kSecOIDX509V1SubjectPublicKeyAlgorithm: CFString = "kSecOIDX509V1SubjectPublicKeyAlgorithm"
nonisolated(unsafe) public let kSecOIDX509V1SubjectPublicKeyAlgorithmParameters: CFString = "kSecOIDX509V1SubjectPublicKeyAlgorithmParameters"
nonisolated(unsafe) public let kSecOIDX509V1SubjectPublicKeyCStruct: CFString = "kSecOIDX509V1SubjectPublicKeyCStruct"
nonisolated(unsafe) public let kSecOIDX509V1ValidityNotAfter: CFString = "kSecOIDX509V1ValidityNotAfter"
nonisolated(unsafe) public let kSecOIDX509V1ValidityNotBefore: CFString = "kSecOIDX509V1ValidityNotBefore"
nonisolated(unsafe) public let kSecOIDX509V1Version: CFString = "kSecOIDX509V1Version"
nonisolated(unsafe) public let kSecOIDX509V3Certificate: CFString = "kSecOIDX509V3Certificate"
nonisolated(unsafe) public let kSecOIDX509V3CertificateCStruct: CFString = "kSecOIDX509V3CertificateCStruct"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionCStruct: CFString = "kSecOIDX509V3CertificateExtensionCStruct"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionCritical: CFString = "kSecOIDX509V3CertificateExtensionCritical"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionId: CFString = "kSecOIDX509V3CertificateExtensionId"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionStruct: CFString = "kSecOIDX509V3CertificateExtensionStruct"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionType: CFString = "kSecOIDX509V3CertificateExtensionType"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionValue: CFString = "kSecOIDX509V3CertificateExtensionValue"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionsCStruct: CFString = "kSecOIDX509V3CertificateExtensionsCStruct"
nonisolated(unsafe) public let kSecOIDX509V3CertificateExtensionsStruct: CFString = "kSecOIDX509V3CertificateExtensionsStruct"
nonisolated(unsafe) public let kSecOIDX509V3CertificateNumberOfExtensions: CFString = "kSecOIDX509V3CertificateNumberOfExtensions"
nonisolated(unsafe) public let kSecOIDX509V3SignedCertificate: CFString = "kSecOIDX509V3SignedCertificate"
nonisolated(unsafe) public let kSecOIDX509V3SignedCertificateCStruct: CFString = "kSecOIDX509V3SignedCertificateCStruct"
nonisolated(unsafe) public let kSecPropertyKeyType: CFString = "kSecPropertyKeyType"
nonisolated(unsafe) public let kSecPropertyKeyLabel: CFString = "kSecPropertyKeyLabel"
nonisolated(unsafe) public let kSecPropertyKeyLocalizedLabel: CFString = "kSecPropertyKeyLocalizedLabel"
nonisolated(unsafe) public let kSecPropertyKeyValue: CFString = "kSecPropertyKeyValue"
nonisolated(unsafe) public let kSecPropertyTypeWarning: CFString = "kSecPropertyTypeWarning"
nonisolated(unsafe) public let kSecPropertyTypeSuccess: CFString = "kSecPropertyTypeSuccess"
nonisolated(unsafe) public let kSecPropertyTypeSection: CFString = "kSecPropertyTypeSection"
nonisolated(unsafe) public let kSecPropertyTypeData: CFString = "kSecPropertyTypeData"
nonisolated(unsafe) public let kSecPropertyTypeString: CFString = "kSecPropertyTypeString"
nonisolated(unsafe) public let kSecPropertyTypeURL: CFString = "kSecPropertyTypeURL"
nonisolated(unsafe) public let kSecPropertyTypeDate: CFString = "kSecPropertyTypeDate"
nonisolated(unsafe) public let kSecPropertyTypeArray: CFString = "kSecPropertyTypeArray"
nonisolated(unsafe) public let kSecPropertyTypeNumber: CFString = "kSecPropertyTypeNumber"
nonisolated(unsafe) public let kSecPropertyTypeTitle: CFString = "kSecPropertyTypeTitle"
nonisolated(unsafe) public let kSecPropertyTypeError: CFString = "kSecPropertyTypeError"
public let kSecSubjectItemAttr: Int = 0
public let kSecIssuerItemAttr: Int = 0
public let kSecSerialNumberItemAttr: Int = 0
public let kSecPublicKeyHashItemAttr: Int = 0
public let kSecSubjectKeyIdentifierItemAttr: Int = 0
public let kSecCertTypeItemAttr: Int = 0
public let kSecCertEncodingItemAttr: Int = 0
public func SecCertificateSetPreferred(_ a: SecCertificate?, _ b: CFString, _ c: CFArray?) -> OSStatus { _idle(); return -4 }
public func SecCertificateCopyPreferred(_ a: CFString, _ b: CFArray?) -> SecCertificate? { _idle(); return nil }
public func SecCertificateCopyNormalizedIssuerContent(_ a: SecCertificate, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFData? { _idle(); return nil }
public func SecCertificateCopyNormalizedSubjectContent(_ a: SecCertificate, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFData? { _idle(); return nil }
public func SecCertificateCopySerialNumber(_ a: SecCertificate) -> CFData? { _idle(); return nil }
public func SecCertificateCopyPublicKey(_ a: SecCertificate) -> SecKey? { _idle(); return nil }
public func SecKeyGetTypeID() -> CFTypeID { _missing("SecKeyGetTypeID") }
public func SecKeyGeneratePair(_ a: CFDictionary, _ b: UnsafeMutablePointer<SecKey?>?, _ c: UnsafeMutablePointer<SecKey?>?) -> OSStatus { _idle(); return -4 }
public func SecKeyEncrypt(_ a: SecKey, _ b: SecPadding, _ c: UnsafePointer<UInt8>, _ d: Int, _ e: UnsafeMutablePointer<UInt8>, _ f: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SecKeyDecrypt(_ a: SecKey, _ b: SecPadding, _ c: UnsafePointer<UInt8>, _ d: Int, _ e: UnsafeMutablePointer<UInt8>, _ f: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SecKeyRawSign(_ a: SecKey, _ b: SecPadding, _ c: UnsafePointer<UInt8>, _ d: Int, _ e: UnsafeMutablePointer<UInt8>, _ f: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SecKeyRawVerify(_ a: SecKey, _ b: SecPadding, _ c: UnsafePointer<UInt8>, _ d: Int, _ e: UnsafePointer<UInt8>, _ f: Int) -> OSStatus { _idle(); return -4 }
public func SecKeyGenerateSymmetric(_ a: CFDictionary, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> SecKey? { _idle(); return nil }
public func SecKeyCreateFromData(_ a: CFDictionary, _ b: CFData, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> SecKey? { _idle(); return nil }
public func SecKeyDeriveFromPassword(_ a: CFString, _ b: CFDictionary, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> SecKey? { _idle(); return nil }
public func SecKeyWrapSymmetric(_ a: SecKey, _ b: SecKey, _ c: CFDictionary, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> CFData? { _idle(); return nil }
public func SecKeyUnwrapSymmetric(_ a: UnsafeMutablePointer<Unmanaged<CFData>?>, _ b: SecKey, _ c: CFDictionary, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> SecKey? { _idle(); return nil }
public func SecIdentityCreateWithCertificate(_ a: CFTypeRef?, _ b: SecCertificate, _ c: UnsafeMutablePointer<SecIdentity?>) -> OSStatus { _idle(); return -4 }
public func SecIdentityGetTypeID() -> CFTypeID { _missing("SecIdentityGetTypeID") }
nonisolated(unsafe) public let kSecImportExportKeychain: CFString = "kSecImportExportKeychain"
nonisolated(unsafe) public let kSecImportExportAccess: CFString = "kSecImportExportAccess"
public func SecIdentityCopySystemIdentity(_ a: CFString, _ b: UnsafeMutablePointer<SecIdentity?>, _ c: UnsafeMutablePointer<CFString?>?) -> OSStatus { _idle(); return -4 }
public func SecIdentitySetSystemIdentity(_ a: CFString, _ b: SecIdentity?) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kSecIdentityDomainDefault: CFString = "kSecIdentityDomainDefault"
nonisolated(unsafe) public let kSecIdentityDomainKerberosKDC: CFString = "kSecIdentityDomainKerberosKDC"
public func SecIdentitySetPreferred(_ a: SecIdentity?, _ b: CFString, _ c: CFArray?) -> OSStatus { _idle(); return -4 }
public func SecIdentityCopyPreferred(_ a: CFString, _ b: CFArray?, _ c: CFArray?) -> SecIdentity? { _idle(); return nil }
// let kSecRevocationCRLMethod: CFOptionFlags
// let kSecRevocationNetworkAccessDisabled: CFOptionFlags
// let kSecRevocationOCSPMethod: CFOptionFlags
// let kSecRevocationPreferCRL: CFOptionFlags
// let kSecRevocationRequirePositiveResponse: CFOptionFlags
// let kSecRevocationUseAnyAvailableMethod: CFOptionFlags
public func SecPolicyGetTypeID() -> CFTypeID { _missing("SecPolicyGetTypeID") }
public func SecPolicyCreateWithProperties(_ a: CFTypeRef, _ b: CFDictionary?) -> SecPolicy? { _idle(); return nil }
public func SecPolicyCopyProperties(_ a: SecPolicy) -> CFDictionary? { _idle(); return nil }
nonisolated(unsafe) public let kSecPolicyOid: CFString = "kSecPolicyOid"
nonisolated(unsafe) public let kSecPolicyName: CFString = "kSecPolicyName"
nonisolated(unsafe) public let kSecPolicyClient: CFString = "kSecPolicyClient"
nonisolated(unsafe) public let kSecPolicyRevocationFlags: CFString = "kSecPolicyRevocationFlags"
nonisolated(unsafe) public let kSecPolicyTeamIdentifier: CFString = "kSecPolicyTeamIdentifier"
nonisolated(unsafe) public let kSecPolicyKU_DigitalSignature: CFString = "kSecPolicyKU_DigitalSignature"
nonisolated(unsafe) public let kSecPolicyKU_NonRepudiation: CFString = "kSecPolicyKU_NonRepudiation"
nonisolated(unsafe) public let kSecPolicyKU_KeyEncipherment: CFString = "kSecPolicyKU_KeyEncipherment"
nonisolated(unsafe) public let kSecPolicyKU_DataEncipherment: CFString = "kSecPolicyKU_DataEncipherment"
nonisolated(unsafe) public let kSecPolicyKU_KeyAgreement: CFString = "kSecPolicyKU_KeyAgreement"
nonisolated(unsafe) public let kSecPolicyKU_KeyCertSign: CFString = "kSecPolicyKU_KeyCertSign"
nonisolated(unsafe) public let kSecPolicyKU_CRLSign: CFString = "kSecPolicyKU_CRLSign"
nonisolated(unsafe) public let kSecPolicyKU_EncipherOnly: CFString = "kSecPolicyKU_EncipherOnly"
nonisolated(unsafe) public let kSecPolicyKU_DecipherOnly: CFString = "kSecPolicyKU_DecipherOnly"
nonisolated(unsafe) public let kSecPolicyAppleX509Basic: CFString = "kSecPolicyAppleX509Basic"
nonisolated(unsafe) public let kSecPolicyAppleSSL: CFString = "kSecPolicyAppleSSL"
nonisolated(unsafe) public let kSecPolicyAppleSMIME: CFString = "kSecPolicyAppleSMIME"
nonisolated(unsafe) public let kSecPolicyAppleEAP: CFString = "kSecPolicyAppleEAP"
nonisolated(unsafe) public let kSecPolicyAppleIPsec: CFString = "kSecPolicyAppleIPsec"
nonisolated(unsafe) public let kSecPolicyApplePKINITClient: CFString = "kSecPolicyApplePKINITClient"
nonisolated(unsafe) public let kSecPolicyApplePKINITServer: CFString = "kSecPolicyApplePKINITServer"
nonisolated(unsafe) public let kSecPolicyAppleCodeSigning: CFString = "kSecPolicyAppleCodeSigning"
nonisolated(unsafe) public let kSecPolicyMacAppStoreReceipt: CFString = "kSecPolicyMacAppStoreReceipt"
nonisolated(unsafe) public let kSecPolicyAppleIDValidation: CFString = "kSecPolicyAppleIDValidation"
nonisolated(unsafe) public let kSecPolicyAppleTimeStamping: CFString = "kSecPolicyAppleTimeStamping"
nonisolated(unsafe) public let kSecPolicyApplePassbookSigning: CFString = "kSecPolicyApplePassbookSigning"
nonisolated(unsafe) public let kSecPolicyApplePayIssuerEncryption: CFString = "kSecPolicyApplePayIssuerEncryption"
nonisolated(unsafe) public let kSecPolicyAppleRevocation: CFString = "kSecPolicyAppleRevocation"
public func SecTrustGetTypeID() -> CFTypeID { _missing("SecTrustGetTypeID") }
public func SecTrustCopyResult(_ a: SecTrust) -> CFDictionary? { _idle(); return nil }
nonisolated(unsafe) public let kSecTrustCertificateTransparency: CFString = "kSecTrustCertificateTransparency"
nonisolated(unsafe) public let kSecTrustCertificateTransparencyWhiteList: CFString = "kSecTrustCertificateTransparencyWhiteList"
nonisolated(unsafe) public let kSecTrustEvaluationDate: CFString = "kSecTrustEvaluationDate"
nonisolated(unsafe) public let kSecTrustExtendedValidation: CFString = "kSecTrustExtendedValidation"
nonisolated(unsafe) public let kSecTrustOrganizationName: CFString = "kSecTrustOrganizationName"
nonisolated(unsafe) public let kSecTrustResultValue: CFString = "kSecTrustResultValue"
nonisolated(unsafe) public let kSecTrustRevocationChecked: CFString = "kSecTrustRevocationChecked"
nonisolated(unsafe) public let kSecTrustRevocationValidUntilDate: CFString = "kSecTrustRevocationValidUntilDate"
public func SecTrustGetVerifyTime(_ a: SecTrust) -> CFAbsoluteTime { _missing("SecTrustGetVerifyTime") }
public func SecTrustCopyAnchorCertificates(_ a: UnsafeMutablePointer<CFArray?>) -> OSStatus { _idle(); return -4 }
public func SecTrustCopyCustomAnchorCertificates(_ a: SecTrust, _ b: UnsafeMutablePointer<CFArray?>) -> OSStatus { _idle(); return -4 }
public func SecTrustCopyExceptions(_ a: SecTrust) -> CFData? { _idle(); return nil }
public func SecTrustCopyPolicies(_ a: SecTrust, _ b: UnsafeMutablePointer<CFArray?>) -> OSStatus { _idle(); return -4 }
public func SecTrustCopyProperties(_ a: SecTrust) -> CFArray? { _idle(); return nil }
public func SecTrustSetExceptions(_ a: SecTrust, _ b: CFData?) -> Bool { _idle(); return false }
public func SecTrustSetOptions(_ a: SecTrust, _ b: SecTrustOptionFlags) -> OSStatus { _idle(); return -4 }
public func SecTrustGetNetworkFetchAllowed(_ a: SecTrust, _ b: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { _idle(); return -4 }
public func SecTrustSetOCSPResponse(_ a: SecTrust, _ b: CFTypeRef?) -> OSStatus { _idle(); return -4 }
public func SecTrustSetSignedCertificateTimestamps(_ a: SecTrust, _ b: CFArray?) -> OSStatus { _idle(); return -4 }
public func SecTrustSettingsCopyCertificates(_ a: SecTrustSettingsDomain, _ b: UnsafeMutablePointer<CFArray?>?) -> OSStatus { _idle(); return -4 }
public func SecTrustSettingsCopyModificationDate(_ a: SecCertificate, _ b: SecTrustSettingsDomain, _ c: UnsafeMutablePointer<CFDate?>) -> OSStatus { _idle(); return -4 }
public let kSecTrustSettingsPolicy: String = "kSecTrustSettingsPolicy"
public let kSecTrustSettingsApplication: String = "kSecTrustSettingsApplication"
public let kSecTrustSettingsPolicyString: String = "kSecTrustSettingsPolicyString"
public let kSecTrustSettingsKeyUsage: String = "kSecTrustSettingsKeyUsage"
public let kSecTrustSettingsAllowedError: String = "kSecTrustSettingsAllowedError"
public let kSecTrustSettingsResult: String = "kSecTrustSettingsResult"
public func SecTrustSettingsCopyTrustSettings(_ a: SecCertificate, _ b: SecTrustSettingsDomain, _ c: UnsafeMutablePointer<CFArray?>) -> OSStatus { _idle(); return -4 }
public func SecTrustSettingsCreateExternalRepresentation(_ a: SecTrustSettingsDomain, _ b: UnsafeMutablePointer<CFData?>) -> OSStatus { _idle(); return -4 }
public func SecTrustSettingsImportExternalRepresentation(_ a: SecTrustSettingsDomain, _ b: CFData) -> OSStatus { _idle(); return -4 }
public func SecTrustSettingsRemoveTrustSettings(_ a: SecCertificate, _ b: SecTrustSettingsDomain) -> OSStatus { _idle(); return -4 }
public func SecTrustSettingsSetTrustSettings(_ a: SecCertificate, _ b: SecTrustSettingsDomain, _ c: CFTypeRef?) -> OSStatus { _idle(); return -4 }
public func SecTrustCreateAndVerifyQWACTLSBinding(_ a: CFData, _ b: SecTrust, _ c: UnsafeMutablePointer<CFError?>?) -> SecTrust? { _idle(); return nil }
nonisolated(unsafe) public let kSecQWACTLSBindingErrorDomain: CFString = "kSecQWACTLSBindingErrorDomain"
public func SecTrustSetKeychains(_ a: SecTrust, _ b: CFTypeRef?) -> OSStatus { _idle(); return -4 }
public func CMSEncodeContent(_ a: CFTypeRef?, _ b: CFTypeRef?, _ c: CFTypeRef?, _ d: Bool, _ e: CMSSignedAttributes, _ f: UnsafeRawPointer, _ g: Int, _ h: UnsafeMutablePointer<CFData?>?) -> OSStatus { _idle(); return -4 }
// let kSecRandomDefault: SecRandomRef
public func SecEncryptTransformGetTypeID() -> CFTypeID { _missing("SecEncryptTransformGetTypeID") }
public func SecDecryptTransformGetTypeID() -> CFTypeID { _missing("SecDecryptTransformGetTypeID") }
public func SecDigestTransformGetTypeID() -> CFTypeID { _missing("SecDigestTransformGetTypeID") }
public func SecGroupTransformGetTypeID() -> CFTypeID { _missing("SecGroupTransformGetTypeID") }
nonisolated(unsafe) public let kSecEncodeLineLengthAttribute: CFString = "kSecEncodeLineLengthAttribute"
nonisolated(unsafe) public let kSecEncodeTypeAttribute: CFString = "kSecEncodeTypeAttribute"
nonisolated(unsafe) public let kSecDecodeTypeAttribute: CFString = "kSecDecodeTypeAttribute"
nonisolated(unsafe) public let kSecCompressionRatio: CFString = "kSecCompressionRatio"
nonisolated(unsafe) public let kSecDigestTypeAttribute: CFString = "kSecDigestTypeAttribute"
nonisolated(unsafe) public let kSecDigestLengthAttribute: CFString = "kSecDigestLengthAttribute"
nonisolated(unsafe) public let kSecDigestHMACKeyAttribute: CFString = "kSecDigestHMACKeyAttribute"
nonisolated(unsafe) public let kSecInputIsAttributeName: CFString = "kSecInputIsAttributeName"
nonisolated(unsafe) public let kSecEncryptionMode: CFString = "kSecEncryptionMode"
nonisolated(unsafe) public let kSecEncryptKey: CFString = "kSecEncryptKey"
nonisolated(unsafe) public let kSecIVKey: CFString = "kSecIVKey"
nonisolated(unsafe) public let kSecPaddingKey: CFString = "kSecPaddingKey"
nonisolated(unsafe) public let kSecOAEPEncodingParametersAttributeName: CFString = "kSecOAEPEncodingParametersAttributeName"
nonisolated(unsafe) public let kSecOAEPMGF1DigestAlgorithmAttributeName: CFString = "kSecOAEPMGF1DigestAlgorithmAttributeName"
nonisolated(unsafe) public let kSecOAEPMessageLengthAttributeName: CFString = "kSecOAEPMessageLengthAttributeName"
nonisolated(unsafe) public let kSecTransformInputAttributeName: CFString = "kSecTransformInputAttributeName"
nonisolated(unsafe) public let kSecTransformOutputAttributeName: CFString = "kSecTransformOutputAttributeName"
nonisolated(unsafe) public let kSecTransformDebugAttributeName: CFString = "kSecTransformDebugAttributeName"
nonisolated(unsafe) public let kSecKeyAttributeName: CFString = "kSecKeyAttributeName"
nonisolated(unsafe) public let kSecSignatureAttributeName: CFString = "kSecSignatureAttributeName"
nonisolated(unsafe) public let kSecTransformAbortAttributeName: CFString = "kSecTransformAbortAttributeName"
nonisolated(unsafe) public let kSecTransformTransformName: CFString = "kSecTransformTransformName"
nonisolated(unsafe) public let kSecBase32Encoding: CFString = "kSecBase32Encoding"
nonisolated(unsafe) public let kSecBase64Encoding: CFString = "kSecBase64Encoding"
nonisolated(unsafe) public let kSecZLibEncoding: CFString = "kSecZLibEncoding"
nonisolated(unsafe) public let kSecDigestMD2: CFString = "kSecDigestMD2"
nonisolated(unsafe) public let kSecDigestMD4: CFString = "kSecDigestMD4"
nonisolated(unsafe) public let kSecDigestMD5: CFString = "kSecDigestMD5"
nonisolated(unsafe) public let kSecDigestSHA1: CFString = "kSecDigestSHA1"
nonisolated(unsafe) public let kSecDigestSHA2: CFString = "kSecDigestSHA2"
nonisolated(unsafe) public let kSecDigestHMACMD5: CFString = "kSecDigestHMACMD5"
nonisolated(unsafe) public let kSecDigestHMACSHA1: CFString = "kSecDigestHMACSHA1"
nonisolated(unsafe) public let kSecDigestHMACSHA2: CFString = "kSecDigestHMACSHA2"
nonisolated(unsafe) public let kSecLineLength64: CFString = "kSecLineLength64"
nonisolated(unsafe) public let kSecLineLength76: CFString = "kSecLineLength76"
nonisolated(unsafe) public let kSecInputIsDigest: CFString = "kSecInputIsDigest"
nonisolated(unsafe) public let kSecInputIsPlainText: CFString = "kSecInputIsPlainText"
nonisolated(unsafe) public let kSecInputIsRaw: CFString = "kSecInputIsRaw"
nonisolated(unsafe) public let kSecPaddingNoneKey: CFString = "kSecPaddingNoneKey"
nonisolated(unsafe) public let kSecPaddingOAEPKey: CFString = "kSecPaddingOAEPKey"
nonisolated(unsafe) public let kSecPaddingPKCS1Key: CFString = "kSecPaddingPKCS1Key"
nonisolated(unsafe) public let kSecPaddingPKCS5Key: CFString = "kSecPaddingPKCS5Key"
nonisolated(unsafe) public let kSecPaddingPKCS7Key: CFString = "kSecPaddingPKCS7Key"
nonisolated(unsafe) public let kSecModeNoneKey: CFString = "kSecModeNoneKey"
nonisolated(unsafe) public let kSecModeCBCKey: CFString = "kSecModeCBCKey"
nonisolated(unsafe) public let kSecModeCFBKey: CFString = "kSecModeCFBKey"
nonisolated(unsafe) public let kSecModeECBKey: CFString = "kSecModeECBKey"
nonisolated(unsafe) public let kSecModeOFBKey: CFString = "kSecModeOFBKey"
nonisolated(unsafe) public let kSecTransformActionAttributeNotification: CFString = "kSecTransformActionAttributeNotification"
nonisolated(unsafe) public let kSecTransformActionAttributeValidation: CFString = "kSecTransformActionAttributeValidation"
nonisolated(unsafe) public let kSecTransformActionCanExecute: CFString = "kSecTransformActionCanExecute"
nonisolated(unsafe) public let kSecTransformActionExternalizeExtraData: CFString = "kSecTransformActionExternalizeExtraData"
nonisolated(unsafe) public let kSecTransformActionFinalize: CFString = "kSecTransformActionFinalize"
nonisolated(unsafe) public let kSecTransformActionInternalizeExtraData: CFString = "kSecTransformActionInternalizeExtraData"
nonisolated(unsafe) public let kSecTransformActionProcessData: CFString = "kSecTransformActionProcessData"
nonisolated(unsafe) public let kSecTransformActionStartingExecution: CFString = "kSecTransformActionStartingExecution"
nonisolated(unsafe) public let kSecTransformErrorDomain: CFString = "kSecTransformErrorDomain"
// let kSecTransformErrorAttributeNotFound: CFIndex
// let kSecTransformErrorInvalidOperation: CFIndex
// let kSecTransformErrorNotInitializedCorrectly: CFIndex
// let kSecTransformErrorMoreThanOneOutput: CFIndex
// let kSecTransformErrorInvalidInputDictionary: CFIndex
// let kSecTransformErrorInvalidAlgorithm: CFIndex
// let kSecTransformErrorInvalidLength: CFIndex
// let kSecTransformErrorInvalidType: CFIndex
// let kSecTransformErrorInvalidInput: CFIndex
// let kSecTransformErrorNameAlreadyRegistered: CFIndex
// let kSecTransformErrorUnsupportedAttribute: CFIndex
// let kSecTransformOperationNotSupportedOnGroup: CFIndex
// let kSecTransformErrorMissingParameter: CFIndex
// let kSecTransformErrorInvalidConnection: CFIndex
// let kSecTransformTransformIsExecuting: CFIndex
// let kSecTransformInvalidOverride: CFIndex
// let kSecTransformTransformIsNotRegistered: CFIndex
// let kSecTransformErrorAbortInProgress: CFIndex
// let kSecTransformErrorAborted: CFIndex
// let kSecTransformInvalidArgument: CFIndex
nonisolated(unsafe) public let kSecTransformPreviousErrorKey: CFString = "kSecTransformPreviousErrorKey"
nonisolated(unsafe) public let kSecTransformAbortOriginatorKey: CFString = "kSecTransformAbortOriginatorKey"
public let errSecDskFull: OSStatus = -34
public let errSecCoreFoundationUnknown: OSStatus = -4960
public let errSecInternalError: OSStatus = -67671
public let errSecDuplicateCallback: OSStatus = -25297
public let errSecInvalidCallback: OSStatus = -25298
public let errSecInvalidSearchRef: OSStatus = -25305
public let errSecWrongSecVersion: OSStatus = -25310
public let errSecKeySizeNotAllowed: OSStatus = -25311
public let errSecNoStorageModule: OSStatus = -25312
public let errSecNoCertificateModule: OSStatus = -25313
public let errSecNoPolicyModule: OSStatus = -25314
public let errSecDataNotAvailable: OSStatus = -25316
public let errSecDataNotModifiable: OSStatus = -25317
public let errSecInvalidPrefsDomain: OSStatus = -25319
public let errSecInDarkWake: OSStatus = -25320
public let errSecUnknownCriticalExtensionFlag: OSStatus = -67603
public let errSecCertificateCannotOperate: OSStatus = -67817
public let errSecCertificateSuspended: OSStatus = -67821
public let errSecInvalidCertAuthority: OSStatus = -67826
public let errSecInvalidCertificateGroup: OSStatus = -67691
public let errSecInvalidCertificateRef: OSStatus = -67690
public let errSecCertificateNameNotAllowed: OSStatus = -67900
public let errSecCertificatePolicyNotAllowed: OSStatus = -67899
public let errSecCertificateValidityPeriodTooLong: OSStatus = -67901
public let errSecACLAddFailed: OSStatus = -67698
public let errSecACLChangeFailed: OSStatus = -67699
public let errSecACLDeleteFailed: OSStatus = -67696
public let errSecACLNotSimple: OSStatus = -25240
public let errSecACLReplaceFailed: OSStatus = -67697
public let errSecAppleAddAppACLSubject: OSStatus = -67589
public let errSecInvalidBaseACLs: OSStatus = -67851
public let errSecInvalidACL: OSStatus = -67702
public let errSecCRLExpired: OSStatus = -67613
public let errSecCRLNotValidYet: OSStatus = -67614
public let errSecCRLNotFound: OSStatus = -67615
public let errSecCRLServerDown: OSStatus = -67616
public let errSecCRLBadURI: OSStatus = -67617
public let errSecCRLNotTrusted: OSStatus = -67620
public let errSecUnknownCertExtension: OSStatus = -67618
public let errSecUnknownCRLExtension: OSStatus = -67619
public let errSecCRLPolicyFailed: OSStatus = -67621
public let errSecCRLAlreadySigned: OSStatus = -67684
public let errSecIDPFailure: OSStatus = -67622
public let errSecInvalidCRLEncoding: OSStatus = -67828
public let errSecInvalidCRLType: OSStatus = -67829
public let errSecInvalidCRL: OSStatus = -67830
public let errSecInvalidCRLGroup: OSStatus = -67816
public let errSecInvalidCRLIndex: OSStatus = -67858
public let errSecInvaldCRLAuthority: OSStatus = -67827
public let errSecSMIMEEmailAddressesNotFound: OSStatus = -67623
public let errSecSMIMEBadExtendedKeyUsage: OSStatus = -67624
public let errSecSMIMEBadKeyUsage: OSStatus = -67625
public let errSecSMIMEKeyUsageNotCritical: OSStatus = -67626
public let errSecSMIMENoEmailAddress: OSStatus = -67627
public let errSecSMIMESubjAltNameNotCritical: OSStatus = -67628
public let errSecSSLBadExtendedKeyUsage: OSStatus = -67629
public let errSecOCSPBadResponse: OSStatus = -67630
public let errSecOCSPBadRequest: OSStatus = -67631
public let errSecOCSPUnavailable: OSStatus = -67632
public let errSecOCSPStatusUnrecognized: OSStatus = -67633
public let errSecEndOfData: OSStatus = -67634
public let errSecNetworkFailure: OSStatus = -67636
public let errSecOCSPNotTrustedToAnchor: OSStatus = -67637
public let errSecRecordModified: OSStatus = -67638
public let errSecOCSPSignatureError: OSStatus = -67639
public let errSecOCSPNoSigner: OSStatus = -67640
public let errSecOCSPResponderMalformedReq: OSStatus = -67641
public let errSecOCSPResponderInternalError: OSStatus = -67642
public let errSecOCSPResponderTryLater: OSStatus = -67643
public let errSecOCSPResponderSignatureRequired: OSStatus = -67644
public let errSecOCSPResponderUnauthorized: OSStatus = -67645
public let errSecOCSPResponseNonceMismatch: OSStatus = -67646
public let errSecCodeSigningBadCertChainLength: OSStatus = -67647
public let errSecCodeSigningNoBasicConstraints: OSStatus = -67648
public let errSecCodeSigningBadPathLengthConstraint: OSStatus = -67649
public let errSecCodeSigningNoExtendedKeyUsage: OSStatus = -67650
public let errSecCodeSigningDevelopment: OSStatus = -67651
public let errSecResourceSignBadCertChainLength: OSStatus = -67652
public let errSecResourceSignBadExtKeyUsage: OSStatus = -67653
public let errSecTrustSettingDeny: OSStatus = -67654
public let errSecInvalidSubjectName: OSStatus = -67655
public let errSecUnknownQualifiedCertStatement: OSStatus = -67656
public let errSecMobileMeRequestQueued: OSStatus = -67657
public let errSecMobileMeRequestRedirected: OSStatus = -67658
public let errSecMobileMeServerError: OSStatus = -67659
public let errSecMobileMeServerNotAvailable: OSStatus = -67660
public let errSecMobileMeServerAlreadyExists: OSStatus = -67661
public let errSecMobileMeServerServiceErr: OSStatus = -67662
public let errSecMobileMeRequestAlreadyPending: OSStatus = -67663
public let errSecMobileMeNoRequestPending: OSStatus = -67664
public let errSecMobileMeCSRVerifyFailure: OSStatus = -67665
public let errSecMobileMeFailedConsistencyCheck: OSStatus = -67666
public let errSecKeyUsageIncorrect: OSStatus = -67731
public let errSecKeyBlobTypeIncorrect: OSStatus = -67732
public let errSecKeyHeaderInconsistent: OSStatus = -67733
public let errSecKeyIsSensitive: OSStatus = -25258
public let errSecUnsupportedKeyFormat: OSStatus = -67734
public let errSecUnsupportedKeySize: OSStatus = -67735
public let errSecInvalidKeyUsageMask: OSStatus = -67736
public let errSecUnsupportedKeyUsageMask: OSStatus = -67737
public let errSecInvalidKeyAttributeMask: OSStatus = -67738
public let errSecUnsupportedKeyAttributeMask: OSStatus = -67739
public let errSecInvalidKeyLabel: OSStatus = -67740
public let errSecUnsupportedKeyLabel: OSStatus = -67741
public let errSecInvalidKeyFormat: OSStatus = -67742
public let errSecInvalidKeyBlob: OSStatus = -67599
public let errSecInvalidKeyHierarchy: OSStatus = -67713
public let errSecInvalidKeyUsageForPolicy: OSStatus = -67608
public let errSecInvalidAttributeKey: OSStatus = -67748
public let errSecInvalidAttributeInitVector: OSStatus = -67750
public let errSecInvalidAttributeSalt: OSStatus = -67752
public let errSecInvalidAttributePadding: OSStatus = -67754
public let errSecInvalidAttributeRandom: OSStatus = -67756
public let errSecInvalidAttributeSeed: OSStatus = -67758
public let errSecInvalidAttributePassphrase: OSStatus = -67760
public let errSecInvalidAttributeKeyLength: OSStatus = -67762
public let errSecInvalidAttributeBlockSize: OSStatus = -67764
public let errSecInvalidAttributeOutputSize: OSStatus = -67766
public let errSecInvalidAttributeRounds: OSStatus = -67768
public let errSecInvalidAlgorithmParms: OSStatus = -67770
public let errSecInvalidAttributeLabel: OSStatus = -67772
public let errSecInvalidAttributeKeyType: OSStatus = -67774
public let errSecInvalidAttributeMode: OSStatus = -67776
public let errSecInvalidAttributeEffectiveBits: OSStatus = -67778
public let errSecInvalidAttributeStartDate: OSStatus = -67780
public let errSecInvalidAttributeEndDate: OSStatus = -67782
public let errSecInvalidAttributeVersion: OSStatus = -67784
public let errSecInvalidAttributePrime: OSStatus = -67786
public let errSecInvalidAttributeBase: OSStatus = -67788
public let errSecInvalidAttributeSubprime: OSStatus = -67790
public let errSecInvalidAttributeIterationCount: OSStatus = -67792
public let errSecInvalidAttributeDLDBHandle: OSStatus = -67794
public let errSecInvalidAttributeAccessCredentials: OSStatus = -67796
public let errSecInvalidAttributePublicKeyFormat: OSStatus = -67798
public let errSecInvalidAttributePrivateKeyFormat: OSStatus = -67800
public let errSecInvalidAttributeSymmetricKeyFormat: OSStatus = -67802
public let errSecInvalidAttributeWrappedKeyFormat: OSStatus = -67804
public let errSecMissingAttributeKey: OSStatus = -67749
public let errSecMissingAttributeInitVector: OSStatus = -67751
public let errSecMissingAttributeSalt: OSStatus = -67753
public let errSecMissingAttributePadding: OSStatus = -67755
public let errSecMissingAttributeRandom: OSStatus = -67757
public let errSecMissingAttributeSeed: OSStatus = -67759
public let errSecMissingAttributePassphrase: OSStatus = -67761
public let errSecMissingAttributeKeyLength: OSStatus = -67763
public let errSecMissingAttributeBlockSize: OSStatus = -67765
public let errSecMissingAttributeOutputSize: OSStatus = -67767
public let errSecMissingAttributeRounds: OSStatus = -67769
public let errSecMissingAlgorithmParms: OSStatus = -67771
public let errSecMissingAttributeLabel: OSStatus = -67773
public let errSecMissingAttributeKeyType: OSStatus = -67775
public let errSecMissingAttributeMode: OSStatus = -67777
public let errSecMissingAttributeEffectiveBits: OSStatus = -67779
public let errSecMissingAttributeStartDate: OSStatus = -67781
public let errSecMissingAttributeEndDate: OSStatus = -67783
public let errSecMissingAttributeVersion: OSStatus = -67785
public let errSecMissingAttributePrime: OSStatus = -67787
public let errSecMissingAttributeBase: OSStatus = -67789
public let errSecMissingAttributeSubprime: OSStatus = -67791
public let errSecMissingAttributeIterationCount: OSStatus = -67793
public let errSecMissingAttributeDLDBHandle: OSStatus = -67795
public let errSecMissingAttributeAccessCredentials: OSStatus = -67797
public let errSecMissingAttributePublicKeyFormat: OSStatus = -67799
public let errSecMissingAttributePrivateKeyFormat: OSStatus = -67801
public let errSecMissingAttributeSymmetricKeyFormat: OSStatus = -67803
public let errSecMissingAttributeWrappedKeyFormat: OSStatus = -67805
public let errSecTimestampMissing: OSStatus = -67882
public let errSecTimestampInvalid: OSStatus = -67883
public let errSecTimestampNotTrusted: OSStatus = -67884
public let errSecTimestampServiceNotAvailable: OSStatus = -67885
public let errSecTimestampBadAlg: OSStatus = -67886
public let errSecTimestampBadRequest: OSStatus = -67887
public let errSecTimestampBadDataFormat: OSStatus = -67888
public let errSecTimestampTimeNotAvailable: OSStatus = -67889
public let errSecTimestampUnacceptedPolicy: OSStatus = -67890
public let errSecTimestampUnacceptedExtension: OSStatus = -67891
public let errSecTimestampAddInfoNotAvailable: OSStatus = -67892
public let errSecTimestampSystemFailure: OSStatus = -67893
public let errSecSigningTimeMissing: OSStatus = -67894
public let errSecTimestampRejection: OSStatus = -67895
public let errSecTimestampWaiting: OSStatus = -67896
public let errSecTimestampRevocationWarning: OSStatus = -67897
public let errSecTimestampRevocationNotification: OSStatus = -67898
public let errSecInvalidAction: OSStatus = -67823
public let errSecInvalidAddinFunctionTable: OSStatus = -67716
public let errSecInvalidAlgorithm: OSStatus = -67747
public let errSecInvalidAuthority: OSStatus = -67824
public let errSecInvalidAuthorityKeyID: OSStatus = -67606
public let errSecInvalidBundleInfo: OSStatus = -67857
public let errSecInvalidContext: OSStatus = -67746
public let errSecInvalidDBList: OSStatus = -67681
public let errSecInvalidDBLocation: OSStatus = -67875
public let errSecInvalidData: OSStatus = -67673
public let errSecInvalidDatabaseBlob: OSStatus = -67598
public let errSecInvalidDigestAlgorithm: OSStatus = -67815
public let errSecInvalidEncoding: OSStatus = -67853
public let errSecInvalidExtendedKeyUsage: OSStatus = -67609
public let errSecInvalidFormType: OSStatus = -67831
public let errSecInvalidGUID: OSStatus = -67679
public let errSecInvalidHandle: OSStatus = -67680
public let errSecInvalidHandleUsage: OSStatus = -67668
public let errSecInvalidID: OSStatus = -67832
public let errSecInvalidIDLinkage: OSStatus = -67610
public let errSecInvalidIdentifier: OSStatus = -67833
public let errSecInvalidIndex: OSStatus = -67834
public let errSecInvalidIndexInfo: OSStatus = -67877
public let errSecInvalidInputVector: OSStatus = -67744
public let errSecInvalidLoginName: OSStatus = -67813
public let errSecInvalidModifyMode: OSStatus = -67879
public let errSecInvalidName: OSStatus = -67689
public let errSecInvalidNetworkAddress: OSStatus = -67683
public let errSecInvalidNewOwner: OSStatus = -67878
public let errSecInvalidNumberOfFields: OSStatus = -67685
public let errSecInvalidOutputVector: OSStatus = -67745
public let errSecInvalidOwnerEdit: OSStatus = -25244
public let errSecInvalidPVC: OSStatus = -67708
public let errSecInvalidParsingModule: OSStatus = -67868
public let errSecInvalidPassthroughID: OSStatus = -67682
public let errSecInvalidPasswordRef: OSStatus = -25261
public let errSecInvalidPointer: OSStatus = -67675
public let errSecInvalidPolicyIdentifiers: OSStatus = -67835
public let errSecInvalidQuery: OSStatus = -67693
public let errSecInvalidReason: OSStatus = -67837
public let errSecInvalidRecord: OSStatus = -67701
public let errSecInvalidRequestInputs: OSStatus = -67838
public let errSecInvalidRequestor: OSStatus = -67855
public let errSecInvalidResponseVector: OSStatus = -67839
public let errSecInvalidRoot: OSStatus = -67612
public let errSecInvalidSampleValue: OSStatus = -67703
public let errSecInvalidScope: OSStatus = -67706
public let errSecInvalidServiceMask: OSStatus = -67717
public let errSecInvalidSignature: OSStatus = -67688
public let errSecInvalidStopOnPolicy: OSStatus = -67840
public let errSecInvalidSubServiceID: OSStatus = -67719
public let errSecInvalidSubjectKeyID: OSStatus = -67607
public let errSecInvalidTimeString: OSStatus = -67836
public let errSecInvalidTrustSetting: OSStatus = -25242
public let errSecInvalidTrustSettings: OSStatus = -25262
public let errSecInvalidTuple: OSStatus = -67841
public let errSecInvalidTupleCredendtials: OSStatus = -67852
public let errSecInvalidTupleGroup: OSStatus = -67850
public let errSecInvalidValidityPeriod: OSStatus = -67854
public let errSecUnsupportedAddressType: OSStatus = -67848
public let errSecUnsupportedFieldFormat: OSStatus = -67860
public let errSecUnsupportedFormat: OSStatus = -25256
public let errSecUnsupportedIndexInfo: OSStatus = -67861
public let errSecUnsupportedLocality: OSStatus = -67862
public let errSecUnsupportedNumAttributes: OSStatus = -67863
public let errSecUnsupportedNumIndexes: OSStatus = -67864
public let errSecUnsupportedNumRecordTypes: OSStatus = -67865
public let errSecUnsupportedNumSelectionPreds: OSStatus = -67873
public let errSecUnsupportedOperator: OSStatus = -67874
public let errSecUnsupportedQueryLimits: OSStatus = -67872
public let errSecUnsupportedService: OSStatus = -67849
public let errSecUnsupportedVectorOfBuffers: OSStatus = -67743
public let errSecAppleInvalidKeyEndDate: OSStatus = -67593
public let errSecAppleInvalidKeyStartDate: OSStatus = -67592
public let errSecApplePublicKeyIncomplete: OSStatus = -67590
public let errSecAppleSSLv2Rollback: OSStatus = -67595
public let errSecAppleSignatureMismatch: OSStatus = -67591
public let errSecEMMLoadFailed: OSStatus = -67709
public let errSecEMMUnloadFailed: OSStatus = -67710
public let errSecModuleManagerInitializeFailed: OSStatus = -67721
public let errSecModuleManagerNotFound: OSStatus = -67722
public let errSecModuleManifestVerifyFailed: OSStatus = -67678
public let errSecModuleNotLoaded: OSStatus = -67718
public let errSecAddinLoadFailed: OSStatus = -67711
public let errSecAddinUnloadFailed: OSStatus = -67714
public let errSecAlgorithmMismatch: OSStatus = -67730
public let errSecAlreadyLoggedIn: OSStatus = -67814
public let errSecAttachHandleBusy: OSStatus = -67728
public let errSecAttributeNotInContext: OSStatus = -67720
public let errSecBlockSizeMismatch: OSStatus = -67810
public let errSecCallbackFailed: OSStatus = -67695
public let errSecConversionError: OSStatus = -67594
public let errSecDatabaseLocked: OSStatus = -67869
public let errSecDatastoreIsOpen: OSStatus = -67870
public let errSecDeviceError: OSStatus = -67727
public let errSecDeviceFailed: OSStatus = -67588
public let errSecDeviceReset: OSStatus = -67587
public let errSecDeviceVerifyFailed: OSStatus = -67812
public let errSecEventNotificationCallbackNotFound: OSStatus = -67723
public let errSecExtendedKeyUsageNotCritical: OSStatus = -67881
public let errSecFieldSpecifiedMultiple: OSStatus = -67866
public let errSecFileTooBig: OSStatus = -67597
public let errSecFunctionFailed: OSStatus = -67677
public let errSecFunctionIntegrityFail: OSStatus = -67670
public let errSecIncompatibleDatabaseBlob: OSStatus = -67600
public let errSecIncompatibleFieldFormat: OSStatus = -67867
public let errSecIncompatibleKeyBlob: OSStatus = -67601
public let errSecIncompatibleVersion: OSStatus = -67704
public let errSecInputLengthError: OSStatus = -67724
public let errSecInsufficientClientID: OSStatus = -67586
public let errSecInsufficientCredentials: OSStatus = -67822
public let errSecInvalidAccessCredentials: OSStatus = -67700
public let errSecInvalidAccessRequest: OSStatus = -67876
public let errSecLibraryReferenceNotFound: OSStatus = -67715
public let errSecMDSError: OSStatus = -67674
public let errSecMemoryError: OSStatus = -67672
public let errSecMissingRequiredExtension: OSStatus = -67880
public let errSecMissingValue: OSStatus = -67871
public let errSecMultiplePrivKeys: OSStatus = -25259
public let errSecMultipleValuesUnsupported: OSStatus = -67842
public let errSecNoAccessForItem: OSStatus = -25243
public let errSecNoBasicConstraints: OSStatus = -67604
public let errSecNoBasicConstraintsCA: OSStatus = -67605
public let errSecNoDefaultAuthority: OSStatus = -67844
public let errSecNoFieldValues: OSStatus = -67859
public let errSecNoTrustSettings: OSStatus = -25263
public let errSecNotInitialized: OSStatus = -67667
public let errSecNotLoggedIn: OSStatus = -67729
public let errSecNotSigner: OSStatus = -26267
public let errSecOutputLengthError: OSStatus = -67725
public let errSecPVCAlreadyConfigured: OSStatus = -67707
public let errSecPVCReferentNotFound: OSStatus = -67669
public let errSecPassphraseRequired: OSStatus = -25260
public let errSecPathLengthConstraintExceeded: OSStatus = -67611
public let errSecPolicyNotFound: OSStatus = -25241
public let errSecPrivilegeNotGranted: OSStatus = -67705
public let errSecPrivilegeNotSupported: OSStatus = -67726
public let errSecPublicKeyInconsistent: OSStatus = -67811
public let errSecQuerySizeUnknown: OSStatus = -67809
public let errSecQuotaExceeded: OSStatus = -67596
public let errSecRejectedForm: OSStatus = -67845
public let errSecRequestDescriptor: OSStatus = -67856
public let errSecRequestLost: OSStatus = -67846
public let errSecRequestRejected: OSStatus = -67847
public let errSecSelfCheckFailed: OSStatus = -67676
public let errSecServiceNotAvailable: OSStatus = -67585
public let errSecStagedOperationInProgress: OSStatus = -67806
public let errSecStagedOperationNotStarted: OSStatus = -67807
public let errSecTagNotFound: OSStatus = -67692
public let errSecTrustNotAvailable: OSStatus = -25245
public let errSecUnknownFormat: OSStatus = -25257
public let errSecUnknownTag: OSStatus = -67687
public let errSecVerificationFailure: OSStatus = -67686
public let errSecVerifyActionFailed: OSStatus = -67825
public let SEC_OS_IPHONE: Int32 = 1
public let SEC_OS_OSX: Int32 = 0
public let SEC_OS_OSX_INCLUDES: Bool = false
public let SECURITY_TYPE_UNIFICATION: Int32 = 1
nonisolated(unsafe) public let kCMSEncoderDigestAlgorithmSHA1: CFString = "kCMSEncoderDigestAlgorithmSHA1"
nonisolated(unsafe) public let kCMSEncoderDigestAlgorithmSHA256: CFString = "kCMSEncoderDigestAlgorithmSHA256"
// let CSSM_X509_DATAFORMAT_ENCODED: extension_data_format
// let CSSM_X509_DATAFORMAT_PAIR: extension_data_format
// let CSSM_X509_DATAFORMAT_PARSED: extension_data_format
public let errSSLEarlyDataRejected: OSStatus = -9890
public let errSecCSCMSConstructionFailed: OSStatus = 0
public let errSecCSRemoteSignerFailed: OSStatus = 0
public let errSecCertificateDuplicateExtension: OSStatus = -67903
public let errSecCertificateIsCA: OSStatus = -67902
public let errSecInvalidCRLAuthority: OSStatus = -67827
public let errSecInvalidTupleCredentials: OSStatus = -67852
public let errSecRestrictedAPI: OSStatus = -34020
// let kCSSM_APPLEDL_MASK_MODE: cssm_appledl_open_parameters_mask
public let kSecCSAllowNetworkAccess: UInt32 = 0
public let kSecCSFastExecutableValidation: UInt32 = 0
public let CE_CD_AffiliationChanged: Int32 = 0
public let CE_CD_CACompromise: Int32 = 0
public let CE_CD_CertificateHold: Int32 = 0
public let CE_CD_CessationOfOperation: Int32 = 0
public let CE_CD_KeyCompromise: Int32 = 0
public let CE_CD_Superseded: Int32 = 0
public let CE_CD_Unspecified: Int32 = 0
public let CE_CR_AffiliationChanged: Int32 = 0
public let SecCECR_AffiliationChanged: Int32 = 0
public let CE_CR_CACompromise: Int32 = 0
public let SecCECR_CACompromise: Int32 = 0
public let CE_CR_CertificateHold: Int32 = 0
public let SecCECR_CertificateHold: Int32 = 0
public let CE_CR_CessationOfOperation: Int32 = 0
public let SecCECR_CessationOfOperation: Int32 = 0
public let CE_CR_KeyCompromise: Int32 = 0
public let SecCECR_KeyCompromise: Int32 = 0
public let CE_CR_RemoveFromCRL: Int32 = 0
public let SecCECR_RemoveFromCRL: Int32 = 0
public let CE_CR_Superseded: Int32 = 0
public let SecCECR_Superseded: Int32 = 0
public let CE_CR_Unspecified: Int32 = 0
public let SecCECR_Unspecified: Int32 = 0
public let CE_KU_CRLSign: Int32 = 0
public let SecCEKU_CRLSign: Int32 = 0
public let CE_KU_DataEncipherment: Int32 = 0
public let SecCEKU_DataEncipherment: Int32 = 0
public let CE_KU_DecipherOnly: Int32 = 0
public let SecCEKU_DecipherOnly: Int32 = 0
public let CE_KU_DigitalSignature: Int32 = 0
public let SecCEKU_DigitalSignature: Int32 = 0
public let CE_KU_EncipherOnly: Int32 = 0
public let SecCEKU_EncipherOnly: Int32 = 0
public let CE_KU_KeyAgreement: Int32 = 0
public let SecCEKU_KeyAgreement: Int32 = 0
public let CE_KU_KeyCertSign: Int32 = 0
public let SecCEKU_KeyCertSign: Int32 = 0
public let CE_KU_KeyEncipherment: Int32 = 0
public let SecCEKU_KeyEncipherment: Int32 = 0
public let CE_KU_NonRepudiation: Int32 = 0
public let SecCEKU_NonRepudiation: Int32 = 0
public let APPLE_ADS_OID_LENGTH: Int32 = 0
public let APPLE_ALG_OID_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_APPLEID_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_APPLEID_SHARING_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_MACAPPSTORE_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_MACAPPSTORE_RECEIPT_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_MOBILE_STORE_SIGNING_LENGTH: Int32 = 0
public let APPLE_CERT_POLICIES_TEST_MOBILE_STORE_SIGNING_LENGTH: Int32 = 0
public let APPLE_DOTMAC_CERT_EXTEN_OID_LENGTH: Int32 = 0
public let APPLE_DOTMAC_CERT_OID_LENGTH: Int32 = 0
public let APPLE_DOTMAC_CERT_REQ_OID_LENGTH: Int32 = 0
public let APPLE_DOTMAC_CERT_REQ_VALUE_OID_LENGTH: Int32 = 0
public let APPLE_EKU_CODE_SIGNING_LENGTH: Int32 = 0
public let APPLE_EKU_OID_LENGTH: Int32 = 0
public let APPLE_EXTENSION_AAI_INTERMEDIATE_LENGTH: Int32 = 0
public let APPLE_EXTENSION_APPLEID_INTERMEDIATE_LENGTH: Int32 = 0
public let APPLE_EXTENSION_APPLEID_SHARING_LENGTH: Int32 = 0
public let APPLE_EXTENSION_CODE_SIGNING_LENGTH: Int32 = 0
public let APPLE_EXTENSION_ESCROW_SERVICE_LENGTH: Int32 = 0
public let APPLE_EXTENSION_INTERMEDIATE_MARKER_LENGTH: Int32 = 0
public let APPLE_EXTENSION_ITMS_INTERMEDIATE_LENGTH: Int32 = 0
public let APPLE_EXTENSION_MACAPPSTORE_RECEIPT_LENGTH: Int32 = 0
public let APPLE_EXTENSION_OID_LENGTH: Int32 = 0
public let APPLE_EXTENSION_SYSINT2_INTERMEDIATE_LENGTH: Int32 = 0
public let APPLE_EXTENSION_WWDR_INTERMEDIATE_LENGTH: Int32 = 0
public let APPLE_OID_LENGTH: Int32 = 0
public let APPLE_TP_OID_LENGTH: Int32 = 0
public let INTEL_CDSASECURITY_LENGTH: Int32 = 0
public let INTEL_CERT_AND_PRIVATE_KEY_2_0_LENGTH: Int32 = 0
public let INTEL_LENGTH: Int32 = 0
public let INTEL_SEC_ALGS_LENGTH: Int32 = 0
public let INTEL_SEC_FORMATS_LENGTH: Int32 = 0
public let INTEL_SEC_OBJECT_BUNDLE_LENGTH: Int32 = 0
public let INTEL_X509V2_CRL_R08_LENGTH: Int32 = 0
public let INTEL_X509V3_CERT_PRIVATE_EXTENSIONS_LENGTH: Int32 = 0
public let INTEL_X509V3_CERT_R08_LENGTH: Int32 = 0
public let INTEL_X509V3_SIGN_R08_LENGTH: Int32 = 0
public let INTEL_X509_C_DATATYPE: Int32 = 0
public let INTEL_X509_LDAPSTRING_DATATYPE: Int32 = 0
public let NETSCAPE_BASE_OID_LEN: Int32 = 0
public let NETSCAPE_CERT_EXTEN_LENGTH: Int32 = 0
public let NETSCAPE_CERT_POLICY_LENGTH: Int32 = 0
public let OID_AD_LENGTH: Int32 = 0
public let OID_AD_OCSP_LENGTH: Int32 = 0
public let OID_ANSI_X9_42_LEN: Int32 = 0
public let OID_ANSI_X9_42_NAMED_SCHEME_LEN: Int32 = 0
public let OID_ANSI_X9_42_SCHEME_LEN: Int32 = 0
public let OID_ANSI_X9_62_ELL_CURVE_LEN: Int32 = 0
public let OID_ANSI_X9_62_LEN: Int32 = 0
public let OID_ANSI_X9_62_SIG_TYPE_LEN: Int32 = 0
public let OID_ATTR_TYPE_LENGTH: Int32 = 0
public let OID_CERTICOM_ELL_CURVE_LEN: Int32 = 0
public let OID_CERTICOM_LEN: Int32 = 0
public let OID_DS: Int32 = 0
public let OID_DS_LENGTH: Int32 = 0
public let OID_ETSI_LENGTH: Int32 = 0
public let OID_ETSI_QCS_LENGTH: Int32 = 0
public let OID_EXTENSION_LENGTH: Int32 = 0
public let OID_ISO_CCITT_DIR_SERVICE: Int32 = 0
public let OID_ISO_IDENTIFIED_ORG: Int32 = 0
public let OID_ISO_MEMBER: Int32 = 0
public let OID_ISO_MEMBER_LENGTH: Int32 = 0
public let OID_ISO_STANDARD: Int32 = 0
public let OID_ITU_RFCDATA: Int32 = 0
public let OID_ITU_RFCDATA_2342_LENGTH: Int32 = 0
public let OID_ITU_RFCDATA_2342_UCL_DIRECTORYPILOT_ATTRIBUTES_DOMAINCOMPONENT_LENGTH: Int32 = 0
public let OID_ITU_RFCDATA_2342_UCL_DIRECTORYPILOT_ATTRIBUTES_LENGTH: Int32 = 0
public let OID_ITU_RFCDATA_2342_UCL_DIRECTORYPILOT_ATTRIBUTES_USERID_LENGTH: Int32 = 0
public let OID_ITU_RFCDATA_2342_UCL_DIRECTORYPILOT_LENGTH: Int32 = 0
public let OID_ITU_RFCDATA_2342_UCL_LENGTH: Int32 = 0
public let OID_ITU_RFCDATA_MEMBER_LENGTH: Int32 = 0
public let OID_KERBv5_LEN: Int32 = 0
public let OID_KERBv5_PKINIT_LEN: Int32 = 0
public let OID_KP_LENGTH: Int32 = 0
public let OID_NIST_HASHALG_LENGTH: Int32 = 0
public let OID_OIW_ALGORITHM_LENGTH: Int32 = 0
public let OID_OIW_LENGTH: Int32 = 0
public let OID_OIW_SECSIG_LENGTH: Int32 = 0
public let OID_OTHER_NAME_LENGTH: Int32 = 0
public let OID_PDA_LENGTH: Int32 = 0
public let OID_PE_LENGTH: Int32 = 0
public let OID_PKCS_11_LENGTH: Int32 = 0
public let OID_PKCS_12_LENGTH: Int32 = 0
public let OID_PKCS_1_LENGTH: Int32 = 0
public let OID_PKCS_3_LENGTH: Int32 = 0
public let OID_PKCS_5_LENGTH: Int32 = 0
public let OID_PKCS_7_LENGTH: Int32 = 0
public let OID_PKCS_9_LENGTH: Int32 = 0
public let OID_PKCS_LENGTH: Int32 = 0
public let OID_PKIX_LENGTH: Int32 = 0
public let OID_QCS_LENGTH: Int32 = 0
public let OID_QT_LENGTH: Int32 = 0
public let OID_RSA_ENCRYPT_LENGTH: Int32 = 0
public let OID_RSA_HASH_LENGTH: Int32 = 0
public let OID_RSA_LENGTH: Int32 = 0
public let OID_US_LENGTH: Int32 = 0
// let oidAdCAIssuer: DERItem
// let oidAdOCSP: DERItem
// let oidAnsip384r1: DERItem
// let oidAnsip521r1: DERItem
// let oidAnyExtendedKeyUsage: DERItem
// let oidAnyPolicy: DERItem
// let oidAuthorityInfoAccess: DERItem
// let oidAuthorityKeyIdentifier: DERItem
// let oidBasicConstraints: DERItem
// let oidCertificatePolicies: DERItem
// let oidCommonName: DERItem
// let oidCountryName: DERItem
// let oidCrlDistributionPoints: DERItem
// let oidDescription: DERItem
// let oidEcPrime192v1: DERItem
// let oidEcPrime256v1: DERItem
// let oidEcPubKey: DERItem
// let oidEmailAddress: DERItem
// let oidEntrustVersInfo: DERItem
// let oidExtendedKeyUsage: DERItem
// let oidExtendedKeyUsageClientAuth: DERItem
// let oidExtendedKeyUsageCodeSigning: DERItem
// let oidExtendedKeyUsageEmailProtection: DERItem
// let oidExtendedKeyUsageIPSec: DERItem
// let oidExtendedKeyUsageMicrosoftSGC: DERItem
// let oidExtendedKeyUsageNetscapeSGC: DERItem
// let oidExtendedKeyUsageOCSPSigning: DERItem
// let oidExtendedKeyUsageServerAuth: DERItem
// let oidExtendedKeyUsageTimeStamping: DERItem
// let oidFee: DERItem
// let oidFriendlyName: DERItem
// let oidGoogleEmbeddedSignedCertificateTimestamp: DERItem
// let oidGoogleOCSPSignedCertificateTimestamp: DERItem
// let oidInhibitAnyPolicy: DERItem
// let oidIssuerAltName: DERItem
// let oidKeyUsage: DERItem
// let oidLocalKeyId: DERItem
// let oidLocalityName: DERItem
// let oidMSNTPrincipalName: DERItem
// let oidMd2: DERItem
// let oidMd2Rsa: DERItem
// let oidMd4: DERItem
// let oidMd4Rsa: DERItem
// let oidMd5: DERItem
// let oidMd5Fee: DERItem
// let oidMd5Rsa: DERItem
// let oidNameConstraints: DERItem
// let oidNetscapeCertType: DERItem
// let oidOrganizationName: DERItem
// let oidOrganizationalUnitName: DERItem
// let oidPolicyConstraints: DERItem
// let oidPolicyMappings: DERItem
// let oidPrivateKeyUsagePeriod: DERItem
// let oidQtCps: DERItem
// let oidQtUNotice: DERItem
// let oidRsa: DERItem
// let oidSha1: DERItem
// let oidSha1Dsa: DERItem
// let oidSha1DsaCommonOIW: DERItem
// let oidSha1DsaOIW: DERItem
// let oidSha1Ecdsa: DERItem
// let oidSha1Fee: DERItem
// let oidSha1Rsa: DERItem
// let oidSha1RsaOIW: DERItem
// let oidSha224: DERItem
// let oidSha224Ecdsa: DERItem
// let oidSha224Rsa: DERItem
// let oidSha256: DERItem
// let oidSha256Ecdsa: DERItem
// let oidSha256Rsa: DERItem
// let oidSha384: DERItem
// let oidSha384Ecdsa: DERItem
// let oidSha384Rsa: DERItem
// let oidSha512: DERItem
// let oidSha512Ecdsa: DERItem
// let oidSha512Rsa: DERItem
// let oidStateOrProvinceName: DERItem
// let oidSubjectAltName: DERItem
// let oidSubjectInfoAccess: DERItem
// let oidSubjectKeyIdentifier: DERItem
public let APPLE_EXTENSION_DEVELOPER_AUTHENTICATION_LENGTH: Int32 = 0
public let APPLE_EXTENSION_PROVISIONING_PROFILE_SIGNING_LENGTH: Int32 = 0
public let APPLE_EXTENSION_SERVER_AUTHENTICATION_LENGTH: Int32 = 0
public let CE_NCT_ObjSign: Int32 = 0
public let CE_NCT_ObjSignCA: Int32 = 0
public let CE_NCT_Reserved: Int32 = 0
public let CE_NCT_SMIME: Int32 = 0
public let CE_NCT_SMIME_CA: Int32 = 0
public let CE_NCT_SSL_CA: Int32 = 0
public let CE_NCT_SSL_Client: Int32 = 0
public let CE_NCT_SSL_Server: Int32 = 0
public let kKeychainDbSuffix: String = "kKeychainDbSuffix"
public func SSLCreateContext(_ a: CFAllocator?, _ b: SSLProtocolSide, _ c: SSLConnectionType) -> SSLContext? { _idle(); return nil }
public func SSLContextGetTypeID() -> CFTypeID { _missing("SSLContextGetTypeID") }
public func SSLSetSessionOption(_ a: SSLContext, _ b: SSLSessionOption, _ c: Bool) -> OSStatus { _idle(); return -4 }
public func SSLGetSessionOption(_ a: SSLContext, _ b: SSLSessionOption, _ c: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { _idle(); return -4 }
public func SSLSetSessionConfig(_ a: SSLContext, _ b: CFString) -> OSStatus { _idle(); return -4 }
public func SSLSetClientSideAuthenticate(_ a: SSLContext, _ b: SSLAuthenticate) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kSSLSessionConfig_3DES_fallback: CFString = "kSSLSessionConfig_3DES_fallback"
nonisolated(unsafe) public let kSSLSessionConfig_ATSv1: CFString = "kSSLSessionConfig_ATSv1"
nonisolated(unsafe) public let kSSLSessionConfig_ATSv1_noPFS: CFString = "kSSLSessionConfig_ATSv1_noPFS"
nonisolated(unsafe) public let kSSLSessionConfig_RC4_fallback: CFString = "kSSLSessionConfig_RC4_fallback"
nonisolated(unsafe) public let kSSLSessionConfig_TLSv1_3DES_fallback: CFString = "kSSLSessionConfig_TLSv1_3DES_fallback"
nonisolated(unsafe) public let kSSLSessionConfig_TLSv1_RC4_fallback: CFString = "kSSLSessionConfig_TLSv1_RC4_fallback"
nonisolated(unsafe) public let kSSLSessionConfig_TLSv1_fallback: CFString = "kSSLSessionConfig_TLSv1_fallback"
nonisolated(unsafe) public let kSSLSessionConfig_anonymous: CFString = "kSSLSessionConfig_anonymous"
nonisolated(unsafe) public let kSSLSessionConfig_default: CFString = "kSSLSessionConfig_default"
nonisolated(unsafe) public let kSSLSessionConfig_legacy: CFString = "kSSLSessionConfig_legacy"
nonisolated(unsafe) public let kSSLSessionConfig_legacy_DHE: CFString = "kSSLSessionConfig_legacy_DHE"
nonisolated(unsafe) public let kSSLSessionConfig_standard: CFString = "kSSLSessionConfig_standard"
public func SSLHandshake(_ a: SSLContext) -> OSStatus { _idle(); return -4 }
public func SSLReHandshake(_ a: SSLContext) -> OSStatus { _idle(); return -4 }
public func SSLClose(_ a: SSLContext) -> OSStatus { _idle(); return -4 }
public func SSLSetPeerID(_ a: SSLContext, _ b: UnsafeRawPointer?, _ c: Int) -> OSStatus { _idle(); return -4 }
public func SSLGetPeerID(_ a: SSLContext, _ b: UnsafeMutablePointer<UnsafeRawPointer?>, _ c: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLGetSessionState(_ a: SSLContext, _ b: UnsafeMutablePointer<SSLSessionState>) -> OSStatus { _idle(); return -4 }
public func SSLSetError(_ a: SSLContext, _ b: OSStatus) -> OSStatus { _idle(); return -4 }
public func SSLRead(_ a: SSLContext, _ b: UnsafeMutableRawPointer, _ c: Int, _ d: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLGetBufferedReadSize(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLWrite(_ a: SSLContext, _ b: UnsafeRawPointer?, _ c: Int, _ d: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLGetDatagramWriteSize(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLGetMaxDatagramRecordSize(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLSetMaxDatagramRecordSize(_ a: SSLContext, _ b: Int) -> OSStatus { _idle(); return -4 }
public func SSLSetDatagramHelloCookie(_ a: SSLContext, _ b: UnsafeRawPointer?, _ c: Int) -> OSStatus { _idle(); return -4 }
public func SSLSetPeerDomainName(_ a: SSLContext, _ b: UnsafePointer<CChar>?, _ c: Int) -> OSStatus { _idle(); return -4 }
public func SSLGetPeerDomainNameLength(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLGetPeerDomainName(_ a: SSLContext, _ b: UnsafeMutablePointer<CChar>, _ c: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLCopyRequestedPeerName(_ a: SSLContext, _ b: UnsafeMutablePointer<CChar>, _ c: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLCopyRequestedPeerNameLength(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLSetProtocolVersionMax(_ a: SSLContext, _ b: SSLProtocol) -> OSStatus { _idle(); return -4 }
public func SSLSetProtocolVersionMin(_ a: SSLContext, _ b: SSLProtocol) -> OSStatus { _idle(); return -4 }
public func SSLGetProtocolVersionMax(_ a: SSLContext, _ b: UnsafeMutablePointer<SSLProtocol>) -> OSStatus { _idle(); return -4 }
public func SSLGetProtocolVersionMin(_ a: SSLContext, _ b: UnsafeMutablePointer<SSLProtocol>) -> OSStatus { _idle(); return -4 }
public func SSLGetNegotiatedProtocolVersion(_ a: SSLContext, _ b: UnsafeMutablePointer<SSLProtocol>) -> OSStatus { _idle(); return -4 }
public func SSLCopyALPNProtocols(_ a: SSLContext, _ b: UnsafeMutablePointer<Unmanaged<CFArray>?>) -> OSStatus { _idle(); return -4 }
public func SSLSetALPNProtocols(_ a: SSLContext, _ b: CFArray) -> OSStatus { _idle(); return -4 }
public func SSLGetNumberSupportedCiphers(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLGetNumberEnabledCiphers(_ a: SSLContext, _ b: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
public func SSLSetDiffieHellmanParams(_ a: SSLContext, _ b: UnsafeRawPointer?, _ c: Int) -> OSStatus { _idle(); return -4 }
public func SSLGetDiffieHellmanParams(_ a: SSLContext, _ b: UnsafeMutablePointer<UnsafeRawPointer?>, _ c: UnsafeMutablePointer<Int>) -> OSStatus { _idle(); return -4 }
// let SSL_DHE_DSS_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite
// let SSL_DHE_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let SSL_DHE_DSS_WITH_DES_CBC_SHA: SSLCipherSuite
// let SSL_DHE_RSA_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite
// let SSL_DHE_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let SSL_DHE_RSA_WITH_DES_CBC_SHA: SSLCipherSuite
// let SSL_DH_DSS_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite
// let SSL_DH_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let SSL_DH_DSS_WITH_DES_CBC_SHA: SSLCipherSuite
// let SSL_DH_RSA_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite
// let SSL_DH_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let SSL_DH_RSA_WITH_DES_CBC_SHA: SSLCipherSuite
// let SSL_DH_anon_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite
// let SSL_DH_anon_EXPORT_WITH_RC4_40_MD5: SSLCipherSuite
// let SSL_DH_anon_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let SSL_DH_anon_WITH_DES_CBC_SHA: SSLCipherSuite
// let SSL_DH_anon_WITH_RC4_128_MD5: SSLCipherSuite
// let SSL_FORTEZZA_DMS_WITH_FORTEZZA_CBC_SHA: SSLCipherSuite
// let SSL_FORTEZZA_DMS_WITH_NULL_SHA: SSLCipherSuite
// let SSL_NO_SUCH_CIPHERSUITE: SSLCipherSuite
// let SSL_NULL_WITH_NULL_NULL: SSLCipherSuite
// let SSL_RSA_EXPORT_WITH_DES40_CBC_SHA: SSLCipherSuite
// let SSL_RSA_EXPORT_WITH_RC2_CBC_40_MD5: SSLCipherSuite
// let SSL_RSA_EXPORT_WITH_RC4_40_MD5: SSLCipherSuite
// let SSL_RSA_WITH_3DES_EDE_CBC_MD5: SSLCipherSuite
// let SSL_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let SSL_RSA_WITH_DES_CBC_MD5: SSLCipherSuite
// let SSL_RSA_WITH_DES_CBC_SHA: SSLCipherSuite
// let SSL_RSA_WITH_IDEA_CBC_MD5: SSLCipherSuite
// let SSL_RSA_WITH_IDEA_CBC_SHA: SSLCipherSuite
// let SSL_RSA_WITH_NULL_MD5: SSLCipherSuite
// let SSL_RSA_WITH_NULL_SHA: SSLCipherSuite
// let SSL_RSA_WITH_RC2_CBC_MD5: SSLCipherSuite
// let SSL_RSA_WITH_RC4_128_MD5: SSLCipherSuite
// let SSL_RSA_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_AES_128_CCM_8_SHA256: SSLCipherSuite
// let TLS_AES_128_CCM_SHA256: SSLCipherSuite
// let TLS_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_CHACHA20_POLY1305_SHA256: SSLCipherSuite
// let TLS_DHE_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_DHE_DSS_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_DHE_DSS_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_DHE_DSS_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_DHE_DSS_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_DHE_DSS_WITH_AES_256_CBC_SHA256: SSLCipherSuite
// let TLS_DHE_DSS_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_DHE_PSK_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_DHE_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_DHE_PSK_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_DHE_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_DHE_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_DHE_PSK_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_DHE_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_DHE_PSK_WITH_NULL_SHA: SSLCipherSuite
// let TLS_DHE_PSK_WITH_NULL_SHA256: SSLCipherSuite
// let TLS_DHE_PSK_WITH_NULL_SHA384: SSLCipherSuite
// let TLS_DHE_PSK_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_DHE_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_DHE_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_DHE_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_DHE_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_DHE_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_DHE_RSA_WITH_AES_256_CBC_SHA256: SSLCipherSuite
// let TLS_DHE_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_DH_DSS_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_DH_DSS_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_DH_DSS_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_DH_DSS_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_DH_DSS_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_DH_DSS_WITH_AES_256_CBC_SHA256: SSLCipherSuite
// let TLS_DH_DSS_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_DH_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_DH_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_DH_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_DH_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_DH_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_DH_RSA_WITH_AES_256_CBC_SHA256: SSLCipherSuite
// let TLS_DH_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_DH_anon_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_DH_anon_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_DH_anon_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_DH_anon_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_DH_anon_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_DH_anon_WITH_AES_256_CBC_SHA256: SSLCipherSuite
// let TLS_DH_anon_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_DH_anon_WITH_RC4_128_MD5: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_NULL_SHA: SSLCipherSuite
// let TLS_ECDHE_ECDSA_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_ECDHE_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_NULL_SHA: SSLCipherSuite
// let TLS_ECDHE_RSA_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_NULL_SHA: SSLCipherSuite
// let TLS_ECDH_ECDSA_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_NULL_SHA: SSLCipherSuite
// let TLS_ECDH_RSA_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_ECDH_anon_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_anon_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_anon_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_ECDH_anon_WITH_NULL_SHA: SSLCipherSuite
// let TLS_ECDH_anon_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_EMPTY_RENEGOTIATION_INFO_SCSV: SSLCipherSuite
// let TLS_NULL_WITH_NULL_NULL: SSLCipherSuite
// let TLS_PSK_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_PSK_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_PSK_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_PSK_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite
// let TLS_PSK_WITH_NULL_SHA: SSLCipherSuite
// let TLS_PSK_WITH_NULL_SHA256: SSLCipherSuite
// let TLS_PSK_WITH_NULL_SHA384: SSLCipherSuite
// let TLS_PSK_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_RSA_PSK_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_RSA_PSK_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_RSA_PSK_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_RSA_PSK_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_RSA_PSK_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_RSA_PSK_WITH_AES_256_CBC_SHA384: SSLCipherSuite
// let TLS_RSA_PSK_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_RSA_PSK_WITH_NULL_SHA: SSLCipherSuite
// let TLS_RSA_PSK_WITH_NULL_SHA256: SSLCipherSuite
// let TLS_RSA_PSK_WITH_NULL_SHA384: SSLCipherSuite
// let TLS_RSA_PSK_WITH_RC4_128_SHA: SSLCipherSuite
// let TLS_RSA_WITH_3DES_EDE_CBC_SHA: SSLCipherSuite
// let TLS_RSA_WITH_AES_128_CBC_SHA: SSLCipherSuite
// let TLS_RSA_WITH_AES_128_CBC_SHA256: SSLCipherSuite
// let TLS_RSA_WITH_AES_128_GCM_SHA256: SSLCipherSuite
// let TLS_RSA_WITH_AES_256_CBC_SHA: SSLCipherSuite
// let TLS_RSA_WITH_AES_256_CBC_SHA256: SSLCipherSuite
// let TLS_RSA_WITH_AES_256_GCM_SHA384: SSLCipherSuite
// let TLS_RSA_WITH_NULL_MD5: SSLCipherSuite
// let TLS_RSA_WITH_NULL_SHA: SSLCipherSuite
// let TLS_RSA_WITH_NULL_SHA256: SSLCipherSuite
// let TLS_RSA_WITH_RC4_128_MD5: SSLCipherSuite
// let TLS_RSA_WITH_RC4_128_SHA: SSLCipherSuite
public func SSLSetCertificateAuthorities(_ a: SSLContext, _ b: CFTypeRef, _ c: Bool) -> OSStatus { _idle(); return -4 }
public func SSLCopyCertificateAuthorities(_ a: SSLContext, _ b: UnsafeMutablePointer<CFArray?>) -> OSStatus { _idle(); return -4 }
public func SSLAddDistinguishedName(_ a: SSLContext, _ b: UnsafeRawPointer?, _ c: Int) -> OSStatus { _idle(); return -4 }
public func SSLCopyDistinguishedNames(_ a: SSLContext, _ b: UnsafeMutablePointer<CFArray?>) -> OSStatus { _idle(); return -4 }
public func SSLSetCertificate(_ a: SSLContext, _ b: CFArray?) -> OSStatus { _idle(); return -4 }
public func SSLGetClientCertificateState(_ a: SSLContext, _ b: UnsafeMutablePointer<SSLClientCertificateState>) -> OSStatus { _idle(); return -4 }
public func SSLCopyPeerTrust(_ a: SSLContext, _ b: UnsafeMutablePointer<SecTrust?>) -> OSStatus { _idle(); return -4 }
public func SSLSetOCSPResponse(_ a: SSLContext, _ b: CFData) -> OSStatus { _idle(); return -4 }
public func SSLSetSessionTicketsEnabled(_ a: SSLContext, _ b: Bool) -> OSStatus { _idle(); return -4 }
public let errSSLATSViolation: OSStatus = -9880
public let errSSLATSMinimumVersionViolation: OSStatus = -9881
public let errSSLATSCiphersuiteViolation: OSStatus = -9882
public let errSSLATSMinimumKeySizeViolation: OSStatus = -9883
public let errSSLATSLeafCertificateHashAlgorithmViolation: OSStatus = -9884
public let errSSLATSCertificateHashAlgorithmViolation: OSStatus = -9885
public let errSSLATSCertificateTrustViolation: OSStatus = -9886
public let errSSLBadCert: OSStatus = -9808
public let errSSLBadCertificateStatusResponse: OSStatus = -9862
public let errSSLCertExpired: OSStatus = -9814
public let errSSLCertNotYetValid: OSStatus = -9815
public let errSSLCertificateRequired: OSStatus = -9863
public let errSSLClientCertRequested: OSStatus = -9842
public let errSSLHostNameMismatch: OSStatus = -9843
public let errSSLNoRootCert: OSStatus = -9813
public let errSSLPeerBadCert: OSStatus = -9825
public let errSSLPeerCertExpired: OSStatus = -9828
public let errSSLPeerCertRevoked: OSStatus = -9827
public let errSSLPeerCertUnknown: OSStatus = -9829
public let errSSLPeerUnsupportedCert: OSStatus = -9826
public let errSSLUnknownRootCert: OSStatus = -9812
public let errSSLXCertChainInvalid: OSStatus = -9807
public let errSSLPeerUnknownCA: OSStatus = -9831
public let errSSLClientHelloReceived: OSStatus = -9851
public let errSSLClosedAbort: OSStatus = -9806
public let errSSLClosedGraceful: OSStatus = -9805
public let errSSLClosedNoNotify: OSStatus = -9816
public let errSSLConnectionRefused: OSStatus = -9844
public let errSSLPeerAuthCompleted: OSStatus = -9841
public let errSSLWouldBlock: OSStatus = -9803
public let errSSLCrypto: OSStatus = -9809
public let errSSLDecryptionFail: OSStatus = -9845
public let errSSLPeerDecryptError: OSStatus = -9834
public let errSSLPeerDecryptionFail: OSStatus = -9821
public let errSSLWeakPeerEphemeralDHKey: OSStatus = -9850
public let errSSLBadCipherSuite: OSStatus = -9818
public let errSSLBadConfiguration: OSStatus = -9848
public let errSSLBadRecordMac: OSStatus = -9846
public let errSSLBufferOverflow: OSStatus = -9817
public let errSSLConfigurationFailed: OSStatus = -9854
public let errSSLDecodeError: OSStatus = -9859
public let errSSLDecompressFail: OSStatus = -9857
public let errSSLFatalAlert: OSStatus = -9802
public let errSSLHandshakeFail: OSStatus = -9858
public let errSSLIllegalParam: OSStatus = -9830
public let errSSLInappropriateFallback: OSStatus = -9860
public let errSSLInternal: OSStatus = -9810
public let errSSLMissingExtension: OSStatus = -9861
public let errSSLModuleAttach: OSStatus = -9811
public let errSSLNegotiation: OSStatus = -9801
public let errSSLNetworkTimeout: OSStatus = -9853
public let errSSLPeerAccessDenied: OSStatus = -9832
public let errSSLPeerBadRecordMac: OSStatus = -9820
public let errSSLPeerDecodeError: OSStatus = -9833
public let errSSLPeerDecompressFail: OSStatus = -9823
public let errSSLPeerExportRestriction: OSStatus = -9835
public let errSSLPeerHandshakeFail: OSStatus = -9824
public let errSSLPeerInsufficientSecurity: OSStatus = -9837
public let errSSLPeerInternalError: OSStatus = -9838
public let errSSLPeerNoRenegotiation: OSStatus = -9840
public let errSSLPeerProtocolVersion: OSStatus = -9836
public let errSSLPeerRecordOverflow: OSStatus = -9822
public let errSSLPeerUnexpectedMsg: OSStatus = -9819
public let errSSLPeerUserCancelled: OSStatus = -9839
public let errSSLProtocol: OSStatus = -9800
public let errSSLRecordOverflow: OSStatus = -9847
public let errSSLSessionNotFound: OSStatus = -9804
public let errSSLTransportReset: OSStatus = -9852
public let errSSLUnexpectedMessage: OSStatus = -9856
public let errSSLUnexpectedRecord: OSStatus = -9849
public let errSSLUnknownPSKIdentity: OSStatus = -9864
public let errSSLUnrecognizedName: OSStatus = -9865
public let errSSLUnsupportedExtension: OSStatus = -9855
public func SSLSetEncryptionCertificate(_ a: SSLContext, _ b: CFArray) -> OSStatus { _idle(); return -4 }
// let gGuidAppleCSP: cssm_guid
// let gGuidAppleCSPDL: cssm_guid
// let gGuidAppleDotMacDL: cssm_guid
// let gGuidAppleDotMacTP: cssm_guid
// let gGuidAppleFileDL: cssm_guid
// let gGuidAppleLDAPDL: cssm_guid
// let gGuidAppleSdCSPDL: cssm_guid
// let gGuidAppleX509CL: cssm_guid
// let gGuidAppleX509TP: cssm_guid
// let gGuidCssm: cssm_guid
public func sec_protocol_options_get_default_max_dtls_protocol_version() -> tls_protocol_version_t { _idle(); return .TLSv10 }
public func sec_protocol_options_get_default_max_tls_protocol_version() -> tls_protocol_version_t { _idle(); return .TLSv10 }
public func sec_protocol_options_get_default_min_dtls_protocol_version() -> tls_protocol_version_t { _idle(); return .TLSv10 }
public func sec_protocol_options_get_default_min_tls_protocol_version() -> tls_protocol_version_t { _idle(); return .TLSv10 }
public func sec_release(_ a: UnsafeMutableRawPointer!) { _idle() }
public func sec_retain(_ a: UnsafeMutableRawPointer!) -> UnsafeMutableRawPointer! { _idle(); return nil }
public let errSecErrnoBase: Int32 = 0
public let errSecErrnoLimit: Int32 = 0
public let kKeychainSuffix: String = "kKeychainSuffix"
public let kSystemKeychainDir: String = "kSystemKeychainDir"
public let kSystemKeychainName: String = "kSystemKeychainName"
public let kSystemUnlockFile: String = "kSystemUnlockFile"
nonisolated(unsafe) public let kSecCFErrorResourceRecursive: CFString = "kSecCFErrorResourceRecursive"
nonisolated(unsafe) public let kSecCodeInfoDefaultDesignatedLightweightCodeRequirement: CFString = "kSecCodeInfoDefaultDesignatedLightweightCodeRequirement"
nonisolated(unsafe) public let kSecCodeInfoStapledNotarizationTicket: CFString = "kSecCodeInfoStapledNotarizationTicket"
nonisolated(unsafe) public let kSecImportToMemoryOnly: CFString = "kSecImportToMemoryOnly"
nonisolated(unsafe) public let kSecMatchHostOrSubdomainOfHost: CFString = "kSecMatchHostOrSubdomainOfHost"
public func SecCodeValidateFileResource(_ a: SecStaticCode, _ b: CFString, _ c: CFData, _ d: SecCSFlags) -> OSStatus { _idle(); return -4 }
public func SecTaskGetCodeSignStatus(_ a: SecTask) -> UInt32 { _idle(); return 0 }
// let TLS_ECDHE_PSK_WITH_CHACHA20_POLY1305_SHA256: SSLCipherSuite
public let errSecCSDetachedCertificates: OSStatus = 0
public let errSecCSMultipleSelfSigning: OSStatus = 0
public let errSecCSRemoteSignerFirstSlotFull: OSStatus = 0
public let errSecCSRemoteSignerSecondSlotFull: OSStatus = 0
public let errSecCSUnsupportedAlgorithm: OSStatus = 0
public let errSecMissingQualifiedCertStatement: OSStatus = -67904
nonisolated(unsafe) public let kSecCFErrorDetachedCertificates: CFString = "kSecCFErrorDetachedCertificates"
public let kSecCSMaxSignatures: Int = 0
nonisolated(unsafe) public let kSecCodeInfoChosenSignature: CFString = "kSecCodeInfoChosenSignature"
nonisolated(unsafe) public let kSecCodeInfoSignerInfoSKID: CFString = "kSecCodeInfoSignerInfoSKID"
nonisolated(unsafe) public let kSecCodeInfoTotalSignatures: CFString = "kSecCodeInfoTotalSignatures"
nonisolated(unsafe) public let kSecPolicyAppleEAPClient: CFString = "kSecPolicyAppleEAPClient"
nonisolated(unsafe) public let kSecPolicyAppleEAPServer: CFString = "kSecPolicyAppleEAPServer"
nonisolated(unsafe) public let kSecPolicyAppleIPSecClient: CFString = "kSecPolicyAppleIPSecClient"
nonisolated(unsafe) public let kSecPolicyAppleIPSecServer: CFString = "kSecPolicyAppleIPSecServer"
nonisolated(unsafe) public let kSecPolicyAppleSSLClient: CFString = "kSecPolicyAppleSSLClient"
nonisolated(unsafe) public let kSecPolicyAppleSSLServer: CFString = "kSecPolicyAppleSSLServer"
nonisolated(unsafe) public let kSecTrustQCStatements: CFString = "kSecTrustQCStatements"
nonisolated(unsafe) public let kSecTrustQWACValidation: CFString = "kSecTrustQWACValidation"
public func SecIdentityCreate(_ a: CFAllocator?, _ b: SecCertificate, _ c: SecKey) -> SecIdentity? { _idle(); return nil }
