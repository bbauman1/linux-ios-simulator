// The names of Apple's IdentityDocumentServices, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Security

func _missing<T>(_ what: String = #function) -> T { fatalError("IdentityDocumentServices: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class IdentityDocumentProviderRegistrationStore: NSObject, @unchecked Sendable {
  open var registrations: [any IdentityDocumentRegistration] = []
  open var status: IdentityDocumentProviderRegistrationStore.Status = .notDetermined
  open func addRegistration(_ a: some IdentityDocumentRegistration) async throws { throw _unavailable() }
  open func removeRegistration(forDocumentIdentifier: String) async throws { throw _unavailable() }
}
extension IdentityDocumentProviderRegistrationStore { public enum Status: Sendable {
  case authorized
  case notAuthorized
  case notDetermined
  case notSupported
} }
extension IdentityDocumentProviderRegistrationStore { public enum RegistrationError: Swift.Error, Sendable, LocalizedError {
  case invalidRequest
  case notAuthorized
  case notSupported
  case unknown
} }
public protocol IdentityDocumentRegistration {
  var documentIdentifier: String { get }
}
extension IdentityDocumentRegistration {
  public var documentIdentifier: String { "" }
}
public struct MobileDocumentRegistration: @unchecked Sendable {
  public var invalidationDate: Date? = nil
  public var mobileDocumentType: String = ""
  public var supportedAuthorityKeyIdentifiers: [Data] = []
  public var supportedIssuerKeyIdentifiers: [Data] = []
  public init(mobileDocumentType: String, supportedAuthorityKeyIdentifiers: [Data], documentIdentifier: String, invalidationDate: Date? = nil) { self.mobileDocumentType = mobileDocumentType; self.supportedAuthorityKeyIdentifiers = supportedAuthorityKeyIdentifiers; self.invalidationDate = invalidationDate }
  public init(mobileDocumentType: String, supportedIssuerKeyIdentifiers: [Data], supportedAuthorityKeyIdentifiers: [Data], documentIdentifier: String, invalidationDate: Date? = nil) { self.mobileDocumentType = mobileDocumentType; self.supportedIssuerKeyIdentifiers = supportedIssuerKeyIdentifiers; self.supportedAuthorityKeyIdentifiers = supportedAuthorityKeyIdentifiers; self.invalidationDate = invalidationDate }
  init() {}
}
public struct VerifiableCredentialRegistration: @unchecked Sendable {
  public var verifiableCredentialTypes: [String] = []
  public var supportedIssuerKeyIdentifiers: [Data] = []
  public var supportedAuthorityKeyIdentifiers: [Data] = []
  public var invalidationDate: Date? = nil
  public var documentIdentifier: String = ""
  public init(verifiableCredentialTypes: [String], supportedIssuerKeyIdentifiers: [Data], supportedAuthorityKeyIdentifiers: [Data], documentIdentifier: String, invalidationDate: Date? = nil) { self.verifiableCredentialTypes = verifiableCredentialTypes; self.supportedIssuerKeyIdentifiers = supportedIssuerKeyIdentifiers; self.supportedAuthorityKeyIdentifiers = supportedAuthorityKeyIdentifiers; self.documentIdentifier = documentIdentifier; self.invalidationDate = invalidationDate }
  init() {}
}
public struct IdentityDocumentWebPresentmentRawRequestValidator: @unchecked Sendable {
  public init() {  }
  public func validateISO18013MobileDocumentRequest(_ a: Data, origin: URL) throws -> ISO18013MobileDocumentRequest { throw _unavailable() }
  public func validateOpenID4VPRequest(_ a: Data, exchangeProtocol: OpenID4VPExchangeProtocolIdentifier, origin: URL) throws -> OpenID4VPRequest { throw _unavailable() }
}
public protocol IdentityDocumentWebPresentmentRequest {
}
public struct ISO18013MobileDocumentRequest: @unchecked Sendable {
  public var presentmentRequests: [ISO18013MobileDocumentRequest.PresentmentRequest] = []
  public var requestAuthentications: [ISO18013MobileDocumentRequest.RequestAuthentication] = []
  public init(presentmentRequests: [ISO18013MobileDocumentRequest.PresentmentRequest], requestAuthentications: [ISO18013MobileDocumentRequest.RequestAuthentication]) { self.presentmentRequests = presentmentRequests; self.requestAuthentications = requestAuthentications }
  init() {}
}
extension ISO18013MobileDocumentRequest { public struct DocumentRequest: @unchecked Sendable {
  public var documentType: String = ""
  public var issuerKeyIdentifiers: [Data] = []
  public var namespaces: [String : [String : ISO18013MobileDocumentRequest.ElementInfo]] = [:]
  public init(documentType: String, namespaces: [String : [String : ISO18013MobileDocumentRequest.ElementInfo]]) { self.documentType = documentType; self.namespaces = namespaces }
  public init(documentType: String, namespaces: [String : [String : ISO18013MobileDocumentRequest.ElementInfo]], issuerKeyIdentifiers: [Data]) { self.documentType = documentType; self.namespaces = namespaces; self.issuerKeyIdentifiers = issuerKeyIdentifiers }
  init() {}
} }
extension ISO18013MobileDocumentRequest { public struct DocumentRequestSet: @unchecked Sendable {
  public var requests: [ISO18013MobileDocumentRequest.DocumentRequest] = []
  public init(requests: [ISO18013MobileDocumentRequest.DocumentRequest]) { self.requests = requests }
  init() {}
} }
extension ISO18013MobileDocumentRequest { public struct ElementInfo: @unchecked Sendable {
  public var isRetaining: Bool = false
  public init(isRetaining: Bool) { self.isRetaining = isRetaining }
  init() {}
} }
extension ISO18013MobileDocumentRequest { public struct PresentmentRequest: @unchecked Sendable {
  public var documentRequestSets: [ISO18013MobileDocumentRequest.DocumentRequestSet] = []
  public var isMandatory: Bool = false
  public init(documentRequestSets: [ISO18013MobileDocumentRequest.DocumentRequestSet], isMandatory: Bool) { self.documentRequestSets = documentRequestSets; self.isMandatory = isMandatory }
  init() {}
} }
extension ISO18013MobileDocumentRequest { public struct RequestAuthentication: @unchecked Sendable {
  public var authenticationCertificateChain: [SecCertificate] = []
  public init(authenticationCertificateChain: [SecCertificate]) { self.authenticationCertificateChain = authenticationCertificateChain }
  init() {}
} }
public protocol IdentityDocumentWebPresentmentResponse {
}
public struct ISO18013MobileDocumentResponse: @unchecked Sendable {
  public var responseData: Data = Data()
  public init(responseData: Data) { self.responseData = responseData }
  init() {}
}
public struct IdentityDocumentWebPresentmentRawRequest: @unchecked Sendable {
  public var requestData: Data = Data()
  public var requestType: IdentityDocumentWebPresentmentRawRequest.RequestType = .iso18013MobileDocument
  public init(requestType: IdentityDocumentWebPresentmentRawRequest.RequestType, requestData: Data) { self.requestType = requestType; self.requestData = requestData }
  init() {}
}
extension IdentityDocumentWebPresentmentRawRequest { public enum RequestType: Sendable {
  case iso18013MobileDocument
  case openID4VP(OpenID4VPExchangeProtocolIdentifier)
} }
public struct OpenID4VPRequest: @unchecked Sendable {
  public var exchangeProtocol: OpenID4VPExchangeProtocolIdentifier = .multisignedV1
  private var _query: DigitalCredentialsQuery?; public var query: DigitalCredentialsQuery { get { _query ?? DigitalCredentialsQuery() } set { _query = newValue } }
  public var requestAuthentications: [OpenID4VPRequest.RequestAuthentication] = []
  public init(exchangeProtocol: OpenID4VPExchangeProtocolIdentifier, query: DigitalCredentialsQuery, requestAuthentications: [OpenID4VPRequest.RequestAuthentication]) { self.exchangeProtocol = exchangeProtocol; self.query = query; self.requestAuthentications = requestAuthentications }
  init() {}
}
extension OpenID4VPRequest { public struct RequestAuthentication: @unchecked Sendable {
  public var certificateChain: [SecCertificate] = []
  public var clientIdentifier: String = ""
  public var identifier: String = ""
  public var prefix: OpenID4VPRequest.ClientIdentifierPrefix? = nil
  public init(prefix: OpenID4VPRequest.ClientIdentifierPrefix? = nil, identifier: String, certificateChain: [SecCertificate]) { self.prefix = prefix; self.identifier = identifier; self.certificateChain = certificateChain }
  init() {}
} }
extension OpenID4VPRequest { public struct ClientIdentifierPrefix: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let decentralizedIdentifier = ClientIdentifierPrefix(rawValue: "decentralizedIdentifier")
  public static let openIDFederation = ClientIdentifierPrefix(rawValue: "openIDFederation")
  public static let verifierAttestation = ClientIdentifierPrefix(rawValue: "verifierAttestation")
  public static let x509Hash = ClientIdentifierPrefix(rawValue: "x509Hash")
  public static let x509_SAN_DNS = ClientIdentifierPrefix(rawValue: "x509_SAN_DNS")
} }
public struct OpenID4VPResponse: @unchecked Sendable {
  public var exchangeProtocol: OpenID4VPExchangeProtocolIdentifier = .multisignedV1
  public var responseData: Data = Data()
  public init(exchangeProtocol: OpenID4VPExchangeProtocolIdentifier, responseData: Data) { self.exchangeProtocol = exchangeProtocol; self.responseData = responseData }
  init() {}
}
public enum OpenID4VPExchangeProtocolIdentifier: String, Sendable {
  case multisignedV1
  case signedV1
  case unsignedV1
}
public struct DigitalCredentialsQuery: @unchecked Sendable {
  public var credentials: [DigitalCredentialsQuery.CredentialQuery] = []
  public var credentialSets: [DigitalCredentialsQuery.CredentialSetQuery] = []
  public init(credentials: [DigitalCredentialsQuery.CredentialQuery], credentialSets: [DigitalCredentialsQuery.CredentialSetQuery]) { self.credentials = credentials; self.credentialSets = credentialSets }
  init() {}
}
extension DigitalCredentialsQuery { public struct CredentialQuery: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public var format: DigitalCredentialsQuery.CredentialFormat = .unknown
  public var multiple: Bool = false
  private var _meta: DigitalCredentialsQuery.Metadata?; public var meta: DigitalCredentialsQuery.Metadata { get { _meta ?? DigitalCredentialsQuery.Metadata() } set { _meta = newValue } }
  public var trustedAuthorities: [DigitalCredentialsQuery.TrustedAuthoritiesQuery] = []
  public var requireCryptographicHolderBinding: Bool = false
  public var claims: [DigitalCredentialsQuery.ClaimsQuery] = []
  public var claimSets: [Set<String>] = []
  public init(id: String, format: DigitalCredentialsQuery.CredentialFormat, multiple: Bool, meta: DigitalCredentialsQuery.Metadata, trustedAuthorities: [DigitalCredentialsQuery.TrustedAuthoritiesQuery], requireCryptographicHolderBinding: Bool, claims: [DigitalCredentialsQuery.ClaimsQuery], claimSets: [Set<String>]) { self.id = id; self.format = format; self.multiple = multiple; self.meta = meta; self.trustedAuthorities = trustedAuthorities; self.requireCryptographicHolderBinding = requireCryptographicHolderBinding; self.claims = claims; self.claimSets = claimSets }
  init() {}
} }
extension DigitalCredentialsQuery { public enum CredentialFormat: Sendable {
  case dcSDJWT
  case msoMDoc
  case unknown
} }
extension DigitalCredentialsQuery { public struct Metadata: @unchecked Sendable {
  public var documentType: String? = nil
  public var verifiableCredentialTypes: [String] = []
  public init(documentType: String? = nil, verifiableCredentialTypes: [String]) { self.documentType = documentType; self.verifiableCredentialTypes = verifiableCredentialTypes }
  init() {}
} }
extension DigitalCredentialsQuery { public struct CredentialSetQuery: @unchecked Sendable {
  public var isRequired: Bool = false
  public var options: [Set<String>] = []
  public init(options: [Set<String>], isRequired: Bool) { self.options = options; self.isRequired = isRequired }
  init() {}
} }
extension DigitalCredentialsQuery { public struct ClaimsQuery: Identifiable, @unchecked Sendable {
  public var id: String? = nil
  private var _path: DigitalCredentialsQuery.ClaimsQuery.ClaimPath?; public var path: DigitalCredentialsQuery.ClaimsQuery.ClaimPath { get { _path ?? DigitalCredentialsQuery.ClaimsQuery.ClaimPath() } set { _path = newValue } }
  public var values: [DigitalCredentialsQuery.ClaimsQuery.AcceptedValue] = []
  public var intentToRetain: Bool? = nil
  public init(id: String? = nil, path: DigitalCredentialsQuery.ClaimsQuery.ClaimPath, values: [DigitalCredentialsQuery.ClaimsQuery.AcceptedValue], intentToRetain: Bool? = nil) { self.id = id; self.path = path; self.values = values; self.intentToRetain = intentToRetain }
  init() {}
} }
extension DigitalCredentialsQuery.ClaimsQuery { public struct ClaimPath: @unchecked Sendable {
  public var components: [DigitalCredentialsQuery.ClaimsQuery.PathComponent] = []
  public init(_ a: [DigitalCredentialsQuery.ClaimsQuery.PathComponent]) {  }
  public init(arrayLiteral: DigitalCredentialsQuery.ClaimsQuery.PathComponent...) {  }
  init() {}
} }
extension DigitalCredentialsQuery.ClaimsQuery { public enum PathComponent: Sendable {
  case allArrayElements
  case arrayElement(index: UInt)
  case key(String)
} }
extension DigitalCredentialsQuery.ClaimsQuery { public enum AcceptedValue: Sendable {
  case boolean(Bool)
  case integer(Int)
  case string(String)
} }
extension DigitalCredentialsQuery { public struct TrustedAuthoritiesQuery: @unchecked Sendable {
  public var type: DigitalCredentialsQuery.TrustedAuthoritiesQuery.AuthorityType = .authorityKeyIdentifier
  public var values: [String] = []
  public init(type: DigitalCredentialsQuery.TrustedAuthoritiesQuery.AuthorityType, values: [String]) { self.type = type; self.values = values }
  init() {}
} }
extension DigitalCredentialsQuery.TrustedAuthoritiesQuery { public enum AuthorityType: String, Sendable {
  case authorityKeyIdentifier
  case etsiTrustedList
  case openIDFederation
} }
public struct IdentityDocumentPresentmentError: CustomNSError, Hashable, Sendable, LocalizedError {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "IdentityDocumentPresentmentErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var cancelled: IdentityDocumentPresentmentError.Code { .cancelled }
  public static var invalidRequest: IdentityDocumentPresentmentError.Code { .invalidRequest }
  public static var notEntitled: IdentityDocumentPresentmentError.Code { .notEntitled }
  public static var requestInProgress: IdentityDocumentPresentmentError.Code { .requestInProgress }
  public static var unknown: IdentityDocumentPresentmentError.Code { .unknown }
}
extension IdentityDocumentPresentmentError { public enum Code: String, Sendable {
  case cancelled
  case invalidRequest
  case notEntitled
  case requestInProgress
  case unknown
} }
