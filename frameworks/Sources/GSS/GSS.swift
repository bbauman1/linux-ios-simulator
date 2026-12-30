// The names of Apple's GSS, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("GSS: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

// typealias OM_uint32
// typealias OM_uint64
// typealias gss_uint32
// typealias gss_status_id_t
// typealias gss_qop_t
// typealias gss_iov_buffer_t
// typealias gss_iov_buffer_desc
public struct gss_iov_buffer_desc_struct: @unchecked Sendable {
  public init() {  }
}
// typealias gss_buffer_t
// typealias gss_const_buffer_t
// typealias gss_buffer_set_t
// typealias gss_buffer_desc
public struct gss_buffer_desc_struct: @unchecked Sendable {
  public var length: Int = 0
  public var value: UnsafeMutableRawPointer! = nil
  public init() {  }
  public init(length: Int, value: UnsafeMutableRawPointer!) { self.length = length; self.value = value }
}
// typealias gss_buffer_set_desc
public struct gss_buffer_set_desc_struct: @unchecked Sendable {
  public var count: Int = 0
  public init() {  }
}
// typealias gss_ctx_id_t
public struct gss_channel_bindings_struct: @unchecked Sendable {
  public init() {  }
}
// typealias gss_channel_bindings_t
// typealias gss_const_channel_bindings_t
// typealias gss_auth_identity_t
// typealias gss_const_cred_id_t
// typealias gss_cred_id_t
// typealias gss_cred_usage_t
// typealias gss_name_t
// typealias gss_const_name_t
// typealias gss_OID
// typealias gss_OID_set
// typealias gss_OID_desc
// typealias gss_const_OID
// typealias gss_const_OID_set
public struct gss_OID_desc_struct: @unchecked Sendable {
  public var elements: UnsafeMutableRawPointer! = nil
  public init() {  }
}
// typealias gss_OID_set_desc
public struct gss_OID_set_desc_struct: @unchecked Sendable {
  public var count: Int = 0
  public init() {  }
}
// typealias gss_krb5_cfx_keydata_t
// typealias gss_krb5_lucid_context_v1_t
// typealias gss_krb5_lucid_context_version_t
// typealias gss_krb5_lucid_key_t
// typealias gss_krb5_rfc1964_keydata_t
public let GSS_C_MECH_CODE: Int32 = 2
public let GSS_C_GSS_CODE: Int32 = 1
public let GSS_S_COMPLETE: Int32 = 0
public let GSS_S_CALL_BAD_STRUCTURE: UInt = 50331648
public let GSS_S_CALL_INACCESSIBLE_READ: UInt = 16777216
public let GSS_S_CALL_INACCESSIBLE_WRITE: UInt = 33554432
public let GSS_S_BAD_MECH: UInt = 65536
public let GSS_S_BAD_NAME: UInt = 131072
public let GSS_S_BAD_NAMETYPE: UInt = 196608
public let GSS_S_BAD_MIC: UInt = 393216
public let GSS_S_BAD_SIG: UInt = 393216
public let GSS_S_BAD_STATUS: UInt = 327680
public let GSS_S_BAD_BINDINGS: UInt = 262144
public let GSS_S_NO_CRED: UInt = 458752
public let GSS_S_NO_CONTEXT: UInt = 524288
public let GSS_S_DEFECTIVE_TOKEN: UInt = 589824
public let GSS_S_DEFECTIVE_CREDENTIAL: UInt = 655360
public let GSS_S_CREDENTIALS_EXPIRED: UInt = 720896
public let GSS_S_CONTEXT_EXPIRED: UInt = 786432
public let GSS_S_FAILURE: UInt = 851968
public let GSS_S_BAD_QOP: UInt = 917504
public let GSS_S_UNAUTHORIZED: UInt = 983040
public let GSS_S_UNAVAILABLE: UInt = 1048576
public let GSS_S_DUPLICATE_ELEMENT: UInt = 1114112
public let GSS_S_NAME_NOT_MN: UInt = 1179648
public let GSS_S_BAD_MECH_ATTR: UInt = 1245184
public let GSS_S_CRED_UNAVAIL: UInt = 851968
public let GSS_C_CALLING_ERROR_MASK: UInt = 255
public let GSS_C_CALLING_ERROR_OFFSET: Int32 = 24
public let GSS_C_ROUTINE_ERROR_MASK: UInt = 255
public let GSS_C_ROUTINE_ERROR_OFFSET: Int32 = 16
public let GSS_C_SUPPLEMENTARY_MASK: UInt = 65535
public let GSS_C_SUPPLEMENTARY_OFFSET: Int32 = 0
public let GSS_C_DELEG_FLAG: Int32 = 1
public let GSS_C_MUTUAL_FLAG: Int32 = 2
public let GSS_C_REPLAY_FLAG: Int32 = 4
public let GSS_C_SEQUENCE_FLAG: Int32 = 8
public let GSS_C_CONF_FLAG: Int32 = 16
public let GSS_C_INTEG_FLAG: Int32 = 32
public let GSS_C_ANON_FLAG: Int32 = 64
public let GSS_C_PROT_READY_FLAG: Int32 = 128
public let GSS_C_TRANS_FLAG: Int32 = 256
public let GSS_C_DCE_STYLE: Int32 = 4096
public let GSS_C_IDENTIFY_FLAG: Int32 = 8192
public let GSS_C_EXTENDED_ERROR_FLAG: Int32 = 16384
public let GSS_C_DELEG_POLICY_FLAG: Int32 = 32768
public let GSS_C_AF_NS: Int32 = 6
public let GSS_C_AF_BSC: Int32 = 17
public let GSS_C_AF_DLI: Int32 = 13
public let GSS_C_AF_DSS: Int32 = 18
public let GSS_C_AF_LAT: Int32 = 14
public let GSS_C_AF_NBS: Int32 = 7
public let GSS_C_AF_OSI: Int32 = 19
public let GSS_C_AF_PUP: Int32 = 4
public let GSS_C_AF_SNA: Int32 = 11
public let GSS_C_AF_X25: Int32 = 21
public let GSS_C_AF_ECMA: Int32 = 8
public let GSS_C_AF_INET: Int32 = 2
public let GSS_C_AF_CCITT: Int32 = 10
public let GSS_C_AF_CHAOS: Int32 = 5
public let GSS_C_AF_INET6: Int32 = 24
public let GSS_C_AF_LOCAL: Int32 = 1
public let GSS_C_AF_DECnet: Int32 = 12
public let GSS_C_AF_HYLINK: Int32 = 15
public let GSS_C_AF_UNSPEC: Int32 = 0
public let GSS_C_AF_DATAKIT: Int32 = 9
public let GSS_C_AF_IMPLINK: Int32 = 3
public let GSS_C_AF_NULLADDR: Int32 = 255
public let GSS_C_AF_APPLETALK: Int32 = 16
public let kGSSICAppleSourceAppPID: String = "kGSSICAppleSourceAppPID"
public let kGSSICAppleSourceAppAuditToken: String = "kGSSICAppleSourceAppAuditToken"
public let kGSSICAppleSourceAppSigningIdentity: String = "kGSSICAppleSourceAppSigningIdentity"
public let kGSSICPassword: String = "kGSSICPassword"
public let kGSSICCertificate: String = "kGSSICCertificate"
public let kGSSCredentialUsage: String = "kGSSCredentialUsage"
public let kGSSICVerifyCredential: String = "kGSSICVerifyCredential"
public let kGSSICLKDCHostname: String = "kGSSICLKDCHostname"
public let kGSSICKerberosCacheName: String = "kGSSICKerberosCacheName"
public let kGSSICSiteName: String = "kGSSICSiteName"
public let kGSSICAppIdentifierACL: String = "kGSSICAppIdentifierACL"
public let kGSSICCreateNewCredential: String = "kGSSICCreateNewCredential"
public let kGSSICAppleSourceApp: String = "kGSSICAppleSourceApp"
public let kGSSICVerifyCredentialAcceptorName: String = "kGSSICVerifyCredentialAcceptorName"
public let kGSSICAuthenticationContext: String = "kGSSICAuthenticationContext"
public let GSS_C_PRF_KEY_FULL: Int32 = 0
public let GSS_C_PRF_KEY_PARTIAL: Int32 = 1
public let kGSS_C_INITIATE: String = "kGSS_C_INITIATE"
public let kGSS_C_ACCEPT: String = "kGSS_C_ACCEPT"
public let kGSS_C_BOTH: String = "kGSS_C_BOTH"
public let kGSSChangePasswordOldPassword: String = "kGSSChangePasswordOldPassword"
public let kGSSChangePasswordNewPassword: String = "kGSSChangePasswordNewPassword"
public let GSS_C_INDEFINITE: UInt = 4294967295
public let GSS_C_INITIATE: Int32 = 1
public let GSS_C_ACCEPT: Int32 = 2
public let GSS_C_BOTH: Int32 = 0
public let GSS_C_OPTION_MASK: Int32 = 65535
public let GSS_C_CRED_NO_UI: Int32 = 65536
public let GSS_C_QOP_DEFAULT: Int32 = 0
public let GSS_KRB5_CONF_C_QOP_DES: Int32 = 256
public let GSS_KRB5_CONF_C_QOP_DES3_KD: Int32 = 512
public let GSS_IOV_BUFFER_FLAG_ALLOCATE: Int32 = 65536
public let GSS_IOV_BUFFER_FLAG_ALLOCATED: Int32 = 131072
public let GSS_IOV_BUFFER_TYPE_DATA: Int32 = 1
public let GSS_IOV_BUFFER_TYPE_EMPTY: Int32 = 0
public let GSS_IOV_BUFFER_TYPE_FLAG_ALLOCATE: Int32 = 65536
public let GSS_IOV_BUFFER_TYPE_FLAG_ALLOCATED: Int32 = 131072
public let GSS_IOV_BUFFER_TYPE_FLAG_MASK: UInt32 = 4294901760
public let GSS_IOV_BUFFER_TYPE_HEADER: Int32 = 2
public let GSS_IOV_BUFFER_TYPE_MECH_PARAMS: Int32 = 3
public let GSS_IOV_BUFFER_TYPE_PADDING: Int32 = 9
public let GSS_IOV_BUFFER_TYPE_SIGN_ONLY: Int32 = 11
public let GSS_IOV_BUFFER_TYPE_STREAM: Int32 = 10
public let GSS_IOV_BUFFER_TYPE_TRAILER: Int32 = 7
