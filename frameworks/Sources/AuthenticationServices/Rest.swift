// The names of Apple's AuthenticationServices, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
@_exported import UIKit
@_exported import CoreGraphics
import Security
import CryptoKit
import LocalAuthentication

func _missing<T>(_ what: String = #function) -> T { fatalError("AuthenticationServices: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

// typealias ASPresentationAnchor
extension ASAuthorizationControllerDelegate {
  public func authorizationController(_ a: ASAuthorizationController, didCompleteWithCustomMethod: ASAuthorizationCustomMethod) {  }
  public func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization: ASAuthorization) {  }
  public func authorizationController(controller: ASAuthorizationController, didCompleteWithError: any Error) {  }
}
public struct AuthorizationController: @unchecked Sendable {
  init() {}
  public func performRequest(_ a: ASAuthorizationRequest) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performRequests(_ a: [ASAuthorizationRequest]) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performRequest(_ a: ASAuthorizationRequest, options: ASAuthorizationController.RequestOptions = []) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performRequests(_ a: [ASAuthorizationRequest], options: ASAuthorizationController.RequestOptions = []) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performRequest(_ a: ASAuthorizationRequest, customMethods: [ASAuthorizationCustomMethod]) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performRequests(_ a: [ASAuthorizationRequest], customMethods: [ASAuthorizationCustomMethod]) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performAutoFillAssistedRequest(_ a: ASAuthorizationRequest) async throws -> ASAuthorizationResult { throw _unavailable() }
  public func performAutoFillAssistedRequests(_ a: [ASAuthorizationRequest]) async throws -> ASAuthorizationResult { throw _unavailable() }
}
public enum ASAuthorizationResult: Sendable {
  case appleID(ASAuthorizationAppleIDCredential)
  case customMethod(ASAuthorizationCustomMethod)
  case passkeyAssertion(ASAuthorizationPlatformPublicKeyCredentialAssertion)
  case passkeyRegistration(ASAuthorizationPlatformPublicKeyCredentialRegistration)
  case password(ASPasswordCredential)
  case securityKeyAssertion(ASAuthorizationSecurityKeyPublicKeyCredentialAssertion)
  case securityKeyRegistration(ASAuthorizationSecurityKeyPublicKeyCredentialRegistration)
  case passkeyAccountCreation(ASAuthorizationAccountCreationPlatformPublicKeyCredential)
}
public struct SignInWithAppleButton: @unchecked Sendable {
  public init(_ a: SignInWithAppleButton.Label, onRequest: @escaping (ASAuthorizationAppleIDRequest) -> Void, onCompletion: @escaping (Result<ASAuthorization, any Error>) -> Void) {  }
  init() {}
}
extension SignInWithAppleButton { public struct Label: @unchecked Sendable {
  private var _which = ""
  public static var `continue`: SignInWithAppleButton.Label { var it = Label(); it._which = "continue"; return it }
  public static var signIn: SignInWithAppleButton.Label { var it = Label(); it._which = "signIn"; return it }
  public static var signUp: SignInWithAppleButton.Label { var it = Label(); it._which = "signUp"; return it }
  init() {}
} }
extension SignInWithAppleButton { public struct Style: @unchecked Sendable {
  private var _which = ""
  public static var black: SignInWithAppleButton.Style { var it = Style(); it._which = "black"; return it }
  public static var white: SignInWithAppleButton.Style { var it = Style(); it._which = "white"; return it }
  public static var whiteOutline: SignInWithAppleButton.Style { var it = Style(); it._which = "whiteOutline"; return it }
  init() {}
} }
open class ASAuthorizationWebBrowserPublicKeyCredentialManager: NSObject, @unchecked Sendable {
  open var authorizationStateForPlatformCredentials: ASAuthorizationWebBrowserPublicKeyCredentialManager.AuthorizationState = .notDetermined
  public static var isDeviceConfiguredForPasskeys: Bool { false }
  open func requestAuthorizationForPublicKeyCredentials(_ a: @escaping (ASAuthorizationWebBrowserPublicKeyCredentialManager.AuthorizationState) -> Void) { a(.notDetermined) }
  open func platformCredentials(forRelyingParty: String) async -> [ASAuthorizationWebBrowserPlatformPublicKeyCredential] { [] }
}
extension ASAuthorizationWebBrowserPublicKeyCredentialManager { public enum AuthorizationState: Int, Sendable {
  case authorized
  case denied
  case notDetermined
} }
public struct ASAuthorizationWebBrowserPlatformPublicKeyCredential: @unchecked Sendable {
  public var customTitle: String = ""
  public var name: String = ""
  public var providerName: String = ""
  public var relyingParty: String = ""
  public var userHandle: Data = Data()
  public var credentialID: Data = Data()
  init() {}
}
public protocol ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialAssertionRequest {
  var clientData: ASPublicKeyCredentialClientData? { get }
}
extension ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialAssertionRequest {
  public var clientData: ASPublicKeyCredentialClientData? { nil }
}
public protocol ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialRegistrationRequest {
  var clientData: ASPublicKeyCredentialClientData? { get }
}
extension ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialRegistrationRequest {
  public var clientData: ASPublicKeyCredentialClientData? { nil }
}
public protocol ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialProvider {
  func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest
  func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest
}
extension ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialProvider {
  public func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest { ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest() }
  public func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest { ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest() }
}
extension ASAuthorizationPublicKeyCredentialRegistration {
  public var rawAttestationObject: Data? { nil }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialRegistration: NSObject, @unchecked Sendable {
  open var transports: [ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor.Transport] = []
  open var prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput? = nil
}
extension ASAuthorizationPublicKeyCredentialRegistrationRequest {
  public var challenge: Data { Data() }
  public var displayName: String? { nil }
  public var name: String { "" }
  public var relyingPartyIdentifier: String { "" }
  public var userID: Data { Data() }
}
extension ASAuthorizationPublicKeyCredentialAssertion {
  public var signature: Data! { nil }
  public var userID: Data! { nil }
  public var rawAuthenticatorData: Data! { nil }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialAssertion: NSObject, @unchecked Sendable {
  open var appID: Bool = false
  open var prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput? = nil
}
extension ASAuthorizationPublicKeyCredentialAssertionRequest {
  public var challenge: Data { Data() }
  public var relyingPartyIdentifier: String { "" }
  public var allowedCredentials: [any ASAuthorizationPublicKeyCredentialDescriptor] { [] }
}
extension ASPublicKeyCredential {
  public var credentialID: Data { Data() }
  public var rawClientDataJSON: Data { Data() }
}
open class ASAuthorizationPublicKeyCredentialParameters: NSObject, @unchecked Sendable {
  private var _algorithm: ASCOSEAlgorithmIdentifier?; open var algorithm: ASCOSEAlgorithmIdentifier { get { _algorithm ?? _missing() } set { _algorithm = newValue } }
  public convenience init(algorithm: ASCOSEAlgorithmIdentifier) { self.init(); self.algorithm = algorithm }
}
public struct ASCOSEAlgorithmIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let ES256 = ASCOSEAlgorithmIdentifier(rawValue: 0)
  public init(_ rawValue: Int) { self.rawValue = rawValue }
}
public struct ASCOSEEllipticCurveIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let P256 = ASCOSEEllipticCurveIdentifier(rawValue: 0)
  public init(_ rawValue: Int) { self.rawValue = rawValue }
}
public struct ASAuthorizationPublicKeyCredentialResidentKeyPreference: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let discouraged = ASAuthorizationPublicKeyCredentialResidentKeyPreference(rawValue: "discouraged")
  public static let preferred = ASAuthorizationPublicKeyCredentialResidentKeyPreference(rawValue: "preferred")
  public static let required = ASAuthorizationPublicKeyCredentialResidentKeyPreference(rawValue: "required")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension ASAuthorizationPublicKeyCredentialDescriptor {
  public var credentialID: Data { Data() }
}
public protocol ASAuthorizationWebBrowserExternallyAuthenticatableRequest {
  var authenticatedContext: LAContext? { get }
}
extension ASAuthorizationWebBrowserExternallyAuthenticatableRequest {
  public var authenticatedContext: LAContext? { nil }
}
public protocol ASAuthorizationWebBrowserPlatformPublicKeyCredentialAssertionRequest {
  var clientData: ASPublicKeyCredentialClientData? { get }
  var shouldShowHybridTransport: Bool { get }
}
extension ASAuthorizationWebBrowserPlatformPublicKeyCredentialAssertionRequest {
  public var clientData: ASPublicKeyCredentialClientData? { nil }
  public var shouldShowHybridTransport: Bool { false }
}
public protocol ASAuthorizationWebBrowserPlatformPublicKeyCredentialRegistrationRequest {
  var clientData: ASPublicKeyCredentialClientData? { get }
  var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]? { get }
  var shouldShowHybridTransport: Bool { get }
}
extension ASAuthorizationWebBrowserPlatformPublicKeyCredentialRegistrationRequest {
  public var clientData: ASPublicKeyCredentialClientData? { nil }
  public var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]? { nil }
  public var shouldShowHybridTransport: Bool { false }
}
public protocol ASAuthorizationWebBrowserPlatformPublicKeyCredentialProvider {
  func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest
  func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest
  func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest
}
extension ASAuthorizationWebBrowserPlatformPublicKeyCredentialProvider {
  public func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { ASAuthorizationPlatformPublicKeyCredentialAssertionRequest() }
  public func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest() }
  public func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest() }
}
public struct WebAuthenticationSession: @unchecked Sendable {
  init() {}
  public func authenticate(using: URL, callback: ASWebAuthenticationSession.Callback, preferredBrowserSession: WebAuthenticationSession.BrowserSession? = nil, additionalHeaderFields: [String : String]) async throws -> URL { throw _unavailable() }
  public func authenticate(using: URL, callbackURLScheme: String, preferredBrowserSession: WebAuthenticationSession.BrowserSession? = nil) async throws -> URL { throw _unavailable() }
}
extension WebAuthenticationSession { public struct BrowserSession: @unchecked Sendable {
  private var _which = ""
  public static var ephemeral: WebAuthenticationSession.BrowserSession { var it = BrowserSession(); it._which = "ephemeral"; return it }
  public static var shared: WebAuthenticationSession.BrowserSession { var it = BrowserSession(); it._which = "shared"; return it }
  init() {}
} }
open class ASWebAuthenticationSessionWebBrowserSessionManager: NSObject, @unchecked Sendable {
  public static let shared: ASWebAuthenticationSessionWebBrowserSessionManager = ASWebAuthenticationSessionWebBrowserSessionManager()
  private var _sessionHandler: (any ASWebAuthenticationSessionWebBrowserSessionHandling)?; open var sessionHandler: any ASWebAuthenticationSessionWebBrowserSessionHandling { get { _sessionHandler ?? _missing() } set { _sessionHandler = newValue } }
  open var wasLaunchedByAuthenticationServices: Bool = false
}
public protocol ASWebAuthenticationSessionWebBrowserSessionHandling {
  func begin(_ a: ASWebAuthenticationSessionRequest!)
  func cancel(_ a: ASWebAuthenticationSessionRequest!)
}
extension ASWebAuthenticationSessionWebBrowserSessionHandling {
  public func begin(_ a: ASWebAuthenticationSessionRequest!) {  }
  public func cancel(_ a: ASWebAuthenticationSessionRequest!) {  }
}
open class ASWebAuthenticationSessionRequest: NSObject, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
  open var shouldUseEphemeralSession: Bool = false
  open var uuid: UUID = UUID()
  open var additionalHeaderFields: [String : String]? = nil
  open var callback: ASWebAuthenticationSession.Callback? = nil
  open weak var delegate: (any ASWebAuthenticationSessionRequestDelegate)? = nil
  open var callbackURLScheme: String? = nil
  open func complete(withCallbackURL: URL) {  }
  open func cancelWithError(_ a: any Error) {  }
}
public protocol ASWebAuthenticationSessionRequestDelegate: NSObjectProtocol {
  func authenticationSessionRequest(_ a: ASWebAuthenticationSessionRequest, didCompleteWithCallbackURL: URL)
  func authenticationSessionRequest(_ a: ASWebAuthenticationSessionRequest, didCancelWithError: any Error)
}
extension ASWebAuthenticationSessionRequestDelegate {
  public func authenticationSessionRequest(_ a: ASWebAuthenticationSessionRequest, didCompleteWithCallbackURL: URL) {  }
  public func authenticationSessionRequest(_ a: ASWebAuthenticationSessionRequest, didCancelWithError: any Error) {  }
}
open class ASCredentialProviderViewController: UIViewController {
  open func prepareInterfaceForExtensionConfiguration() {  }
  open func prepareCredentialList(for a: [ASCredentialServiceIdentifier]) {  }
  open func prepareCredentialList(for a: [ASCredentialServiceIdentifier], requestParameters: ASPasskeyCredentialRequestParameters) {  }
  open func prepareOneTimeCodeCredentialList(for a: [ASCredentialServiceIdentifier]) {  }
  open func prepareInterface(forPasskeyRegistration: any ASCredentialRequest) {  }
  open func prepareInterfaceToProvideCredential(for a: any ASCredentialRequest) {  }
  open func provideCredentialWithoutUserInteraction(for a: any ASCredentialRequest) {  }
  open func performWithoutUserInteractionIfPossible(passkeyRegistration: ASPasskeyCredentialRequest) {  }
  open func prepareInterfaceForUserChoosingTextToInsert() {  }
  open func reportAllAcceptedPublicKeyCredentials(forRelyingParty: String, userHandle: Data, acceptedCredentialIDs: [Data]) {  }
  open func reportPublicKeyCredentialUpdate(forRelyingParty: String, userHandle: Data, newName: String) {  }
  open func reportUnknownPublicKeyCredential(forRelyingParty: String, credentialID: Data) {  }
  open func reportUnusedPasswordCredential(forDomain: String, userName: String) {  }
  open func provideCredentialWithoutUserInteraction(for a: ASPasswordCredentialIdentity) {  }
  open func prepareInterfaceToProvideCredential(for a: ASPasswordCredentialIdentity) {  }
  open func performWithoutUserInteraction(generatePasswordsRequest: ASGeneratePasswordsRequest) {  }
  open func performWithoutUserInteractionIfPossible(savePasswordRequest: ASSavePasswordRequest) {  }
  open func prepareInterface(for a: ASSavePasswordRequest) {  }
  open func prepareInterface(for a: ASGeneratePasswordsRequest) {  }
}
open class ASCredentialProviderExtensionContext: NSObject, @unchecked Sendable {
  open func completeExtensionConfigurationRequest() {  }
  open func completeRequest(withSelectedCredential: ASPasswordCredential, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  open func completeAssertionRequest(using: ASPasskeyAssertionCredential, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  open func completeRegistrationRequest(using: ASPasskeyRegistrationCredential, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  open func completeOneTimeCodeRequest(using: ASOneTimeCodeCredential, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  open func completeRequest(withTextToInsert: String, completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  open func cancelRequest(withError: any Error) {  }
  open func completeGeneratePasswordRequest(results: [ASGeneratedPassword], completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  open func completeSavePasswordRequest(completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  @discardableResult open func completeRequest(withSelectedCredential: ASPasswordCredential) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeRequest(withSelectedCredential: withSelectedCredential, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult open func completeAssertionRequest(using: ASPasskeyAssertionCredential) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeAssertionRequest(using: using, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult open func completeRegistrationRequest(using: ASPasskeyRegistrationCredential) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeRegistrationRequest(using: using, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult open func completeOneTimeCodeRequest(using: ASOneTimeCodeCredential) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeOneTimeCodeRequest(using: using, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult open func completeRequest(withTextToInsert: String) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeRequest(withTextToInsert: withTextToInsert, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult open func completeGeneratePasswordRequest(results: [ASGeneratedPassword]) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeGeneratePasswordRequest(results: results, completionHandler: { x in done.resume(returning: x) }) } }
  @discardableResult open func completeSavePasswordRequest() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in completeSavePasswordRequest(completionHandler: { x in done.resume(returning: x) }) } }
}
open class ASPasskeyAssertionCredential: NSObject, @unchecked Sendable {
  open var authenticatorData: Data = Data()
  open var clientDataHash: Data = Data()
  open var credentialID: Data = Data()
  open var relyingParty: String = ""
  open var signature: Data = Data()
  open var userHandle: Data = Data()
  open var extensionOutput: ASPasskeyAssertionCredentialExtensionOutput? = nil
  public convenience init(userHandle: Data, relyingParty: String, signature: Data, clientDataHash: Data, authenticatorData: Data, credentialID: Data) { self.init(); self.userHandle = userHandle; self.relyingParty = relyingParty; self.signature = signature; self.clientDataHash = clientDataHash; self.authenticatorData = authenticatorData; self.credentialID = credentialID }
  public convenience init(userHandle: Data, relyingParty: String, signature: Data, clientDataHash: Data, authenticatorData: Data, credentialID: Data, extensionOutput: ASPasskeyAssertionCredentialExtensionOutput? = nil) { self.init(); self.userHandle = userHandle; self.relyingParty = relyingParty; self.signature = signature; self.clientDataHash = clientDataHash; self.authenticatorData = authenticatorData; self.credentialID = credentialID; self.extensionOutput = extensionOutput }
}
public struct ASPasskeyAssertionCredentialExtensionOutput: @unchecked Sendable {
  public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput? = nil
  public var prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput? = nil
  public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput? = nil) { self.largeBlob = largeBlob; self.prf = prf }
  init() {}
}
open class ASPasskeyRegistrationCredential: NSObject, @unchecked Sendable {
  open var attestationObject: Data = Data()
  open var clientDataHash: Data = Data()
  open var credentialID: Data = Data()
  open var relyingParty: String = ""
  open var extensionOutput: ASPasskeyRegistrationCredentialExtensionOutput? = nil
  public convenience init(relyingParty: String, clientDataHash: Data, credentialID: Data, attestationObject: Data) { self.init(); self.relyingParty = relyingParty; self.clientDataHash = clientDataHash; self.credentialID = credentialID; self.attestationObject = attestationObject }
  public convenience init(relyingParty: String, clientDataHash: Data, credentialID: Data, attestationObject: Data, extensionOutput: ASPasskeyRegistrationCredentialExtensionOutput? = nil) { self.init(); self.relyingParty = relyingParty; self.clientDataHash = clientDataHash; self.credentialID = credentialID; self.attestationObject = attestationObject; self.extensionOutput = extensionOutput }
}
public struct ASPasskeyRegistrationCredentialExtensionOutput: @unchecked Sendable {
  public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput? = nil
  public var prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput? = nil
  public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput? = nil) { self.largeBlob = largeBlob; self.prf = prf }
  init() {}
}
open class ASOneTimeCodeCredential: NSObject, @unchecked Sendable {
  open var code: String = ""
  public convenience init(code: String) { self.init(); self.code = code }
}
extension ASCredentialIdentity {
  public var rank: Int { 0 }
  public var user: String { "" }
  public var recordIdentifier: String? { nil }
}
open class ASPasskeyCredentialIdentity: NSObject, @unchecked Sendable {
  open var rank: Int = 0
  open var userName: String = ""
  open var userHandle: Data = Data()
  open var relyingPartyIdentifier: String = ""
  open var credentialID: Data = Data()
  open var recordIdentifier: String? = nil
  public convenience init(relyingPartyIdentifier: String, userName: String, credentialID: Data, userHandle: Data, recordIdentifier: String? = nil) { self.init(); self.relyingPartyIdentifier = relyingPartyIdentifier; self.userName = userName; self.credentialID = credentialID; self.userHandle = userHandle; self.recordIdentifier = recordIdentifier }
}
extension ASCredentialIdentityStore { public struct IdentityTypes: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let passkey = IdentityTypes(rawValue: 0)
  public static let password = IdentityTypes(rawValue: 1)
  public static let oneTimeCode = IdentityTypes(rawValue: 2)
} }
public struct ASCredentialIdentityStoreError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ASCredentialIdentityStoreErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var internalError: ASCredentialIdentityStoreError.Code { .internalError }
  public static var storeBusy: ASCredentialIdentityStoreError.Code { .storeBusy }
  public static var storeDisabled: ASCredentialIdentityStoreError.Code { .storeDisabled }
}
extension ASCredentialIdentityStoreError { public enum Code: Int, Sendable {
  case internalError
  case storeBusy
  case storeDisabled
} }
public protocol ASCredentialRequest {
  var type: ASCredentialRequestType { get }
  var credentialIdentity: any ASCredentialIdentity { get }
}
extension ASCredentialRequest {
  public var type: ASCredentialRequestType { .passkeyAssertion }
}
public enum ASCredentialRequestType: Int, Sendable {
  case passkeyAssertion
  case passkeyRegistration
  case password
  case oneTimeCode
}
open class ASPasswordCredentialRequest: NSObject, @unchecked Sendable {
  public convenience init(credentialIdentity: ASPasswordCredentialIdentity) { self.init() }
}
open class ASOneTimeCodeCredentialRequest: NSObject, @unchecked Sendable {
  public convenience init(credentialIdentity: ASOneTimeCodeCredentialIdentity) { self.init() }
}
open class ASPasskeyCredentialRequest: NSObject, @unchecked Sendable {
  open var clientDataHash: Data = Data()
  private var _userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference?; open var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference { get { _userVerificationPreference ?? _missing() } set { _userVerificationPreference = newValue } }
  open var supportedAlgorithms: [ASCOSEAlgorithmIdentifier] = []
  open var extensionInput: ASPasskeyCredentialExtensionInput = .none
  open var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]? = nil
  public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [NSNumber]) { self.init(); self.clientDataHash = clientDataHash; self.userVerificationPreference = userVerificationPreference }
  public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [ASCOSEAlgorithmIdentifier]) { self.init(); self.clientDataHash = clientDataHash; self.userVerificationPreference = userVerificationPreference; self.supportedAlgorithms = supportedAlgorithms }
  public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [ASCOSEAlgorithmIdentifier], extensionInput: ASPasskeyAssertionCredentialExtensionInput? = nil) { self.init(); self.clientDataHash = clientDataHash; self.userVerificationPreference = userVerificationPreference; self.supportedAlgorithms = supportedAlgorithms }
  public convenience init(credentialIdentity: ASPasskeyCredentialIdentity, clientDataHash: Data, userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference, supportedAlgorithms: [ASCOSEAlgorithmIdentifier], extensionInput: ASPasskeyRegistrationCredentialExtensionInput? = nil) { self.init(); self.clientDataHash = clientDataHash; self.userVerificationPreference = userVerificationPreference; self.supportedAlgorithms = supportedAlgorithms }
}
public enum ASPasskeyCredentialExtensionInput: Sendable {
  case none
  case assertion(ASPasskeyAssertionCredentialExtensionInput)
  case registration(ASPasskeyRegistrationCredentialExtensionInput)
}
public struct ASPasskeyAssertionCredentialExtensionInput: @unchecked Sendable {
  public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput? = nil
  public var prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput? = nil
  public init(largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput? = nil, prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput? = nil) { self.largeBlob = largeBlob; self.prf = prf }
  init() {}
}
public struct ASPasskeyRegistrationCredentialExtensionInput: @unchecked Sendable {
  public var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput? = nil
  public var prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput? = nil
  init() {}
}
open class ASPasskeyCredentialRequestParameters: NSObject, @unchecked Sendable {
  open var allowedCredentials: [Data] = []
  open var clientDataHash: Data = Data()
  open var relyingPartyIdentifier: String = ""
  private var _userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference?; open var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference { get { _userVerificationPreference ?? _missing() } set { _userVerificationPreference = newValue } }
  open var extensionInput: ASPasskeyAssertionCredentialExtensionInput? = nil
}
open class ASSettingsHelper: NSObject, @unchecked Sendable {
  public static func openCredentialProviderAppSettings(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func openVerificationCodeAppSettings(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func requestToTurnOnCredentialProviderExtension(completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  public static func openCredentialProviderAppSettings() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in openCredentialProviderAppSettings(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func openVerificationCodeAppSettings() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in openVerificationCodeAppSettings(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  @discardableResult public static func requestToTurnOnCredentialProviderExtension() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in requestToTurnOnCredentialProviderExtension(completionHandler: { x in done.resume(returning: x) }) } }
}
open class ASCredentialExportManager: NSObject, @unchecked Sendable {
  open func requestExport(for a: String? = nil) async throws -> ASCredentialExportManager.ExportOptions { throw _unavailable() }
  open func exportCredentials(_ a: ASExportedCredentialData) async throws { throw _unavailable() }
}
extension ASCredentialExportManager { public struct ExportOptions: @unchecked Sendable {
  public var formatVersion: ASExportedCredentialData.FormatVersion = .v1
  init() {}
} }
public struct ASExportedCredentialData: @unchecked Sendable {
  public var accounts: [ASImportableAccount] = []
  public var exporterDisplayName: String = ""
  public var exporterRelyingPartyIdentifier: String = ""
  public var formatVersion: ASExportedCredentialData.FormatVersion = .v1
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  public init(accounts: [ASImportableAccount], formatVersion: ASExportedCredentialData.FormatVersion, exporterRelyingPartyIdentifier: String, exporterDisplayName: String, timestamp: Date) { self.accounts = accounts; self.formatVersion = formatVersion; self.exporterRelyingPartyIdentifier = exporterRelyingPartyIdentifier; self.exporterDisplayName = exporterDisplayName; self.timestamp = timestamp }
  init() {}
}
public struct ASImportableAccount: Identifiable, @unchecked Sendable {
  public var id: Data = Data()
  public var userName: String = ""
  public var email: String = ""
  public var fullName: String? = nil
  public var collections: [ASImportableCollection] = []
  public var items: [ASImportableItem] = []
  public init(id: Data, userName: String, email: String, fullName: String? = nil, collections: [ASImportableCollection], items: [ASImportableItem]) { self.id = id; self.userName = userName; self.email = email; self.fullName = fullName; self.collections = collections; self.items = items }
  init() {}
}
public struct ASImportableCollection: Identifiable, @unchecked Sendable {
  public var id: Data = Data()
  public var title: String = ""
  public var subtitle: String? = nil
  public var items: [ASImportableLinkedItem] = []
  public var subcollections: [ASImportableCollection] = []
  public var created: Date? = nil
  public var lastModified: Date? = nil
  public init(id: Data, created: Date? = nil, lastModified: Date? = nil, title: String, subtitle: String? = nil, items: [ASImportableLinkedItem], subcollections: [ASImportableCollection]) { self.id = id; self.created = created; self.lastModified = lastModified; self.title = title; self.subtitle = subtitle; self.items = items; self.subcollections = subcollections }
  init() {}
}
public struct ASImportableLinkedItem: @unchecked Sendable {
  public var item: Data = Data()
  public var account: Data? = nil
  public init(item: Data, account: Data? = nil) { self.item = item; self.account = account }
  init() {}
}
public struct ASImportableItem: Identifiable, @unchecked Sendable {
  public var id: Data = Data()
  public var created: Date? = nil
  public var lastModified: Date? = nil
  public var subtitle: String? = nil
  public var credentials: [ASImportableCredential] = []
  public var tags: [String] = []
  public var extensions: [ASImportableExtension] = []
  public var favorite: Bool = false
  public var scope: ASImportableCredentialScope? = nil
  public var title: String = ""
  public init(id: Data, created: Date, lastModified: Date, title: String, subtitle: String? = nil, favorite: Bool, scope: ASImportableCredentialScope? = nil, credentials: [ASImportableCredential], tags: [String]) { self.id = id; self.created = created; self.lastModified = lastModified; self.title = title; self.subtitle = subtitle; self.favorite = favorite; self.scope = scope; self.credentials = credentials; self.tags = tags }
  public init(id: Data, created: Date? = nil, lastModified: Date? = nil, title: String, subtitle: String? = nil, favorite: Bool, scope: ASImportableCredentialScope? = nil, credentials: [ASImportableCredential], tags: [String], extensions: [ASImportableExtension]) { self.id = id; self.created = created; self.lastModified = lastModified; self.title = title; self.subtitle = subtitle; self.favorite = favorite; self.scope = scope; self.credentials = credentials; self.tags = tags; self.extensions = extensions }
  public init(id: Data, title: String, subtitle: String? = nil, favorite: Bool, scope: ASImportableCredentialScope? = nil, credentials: [ASImportableCredential], tags: [String]) { self.id = id; self.title = title; self.subtitle = subtitle; self.favorite = favorite; self.scope = scope; self.credentials = credentials; self.tags = tags }
  init() {}
}
public enum ASImportableCredential: Sendable {
  case basicAuthentication(ASImportableCredential.BasicAuthentication)
  case passkey(ASImportableCredential.Passkey)
  case totp(ASImportableCredential.TOTP)
  case note(ASImportableCredential.Note)
  case creditCard(ASImportableCredential.CreditCard)
  case address(ASImportableCredential.Address)
  case apiKey(ASImportableCredential.APIKey)
  case customFields(ASImportableCredential.CustomFields)
  case driversLicense(ASImportableCredential.DriversLicense)
  case generatedPassword(ASImportableCredential.GeneratedPassword)
  case identityDocument(ASImportableCredential.IdentityDocument)
  case itemReference(ASImportableCredential.ItemReference)
  case passport(ASImportableCredential.Passport)
  case personName(ASImportableCredential.PersonName)
  case sshKey(ASImportableCredential.SSHKey)
  case wifi(ASImportableCredential.WiFi)
}
extension ASImportableCredential { public struct BasicAuthentication: @unchecked Sendable {
  public var password: ASImportableEditableField? = nil
  public var userName: ASImportableEditableField? = nil
  public init(userName: ASImportableEditableField? = nil, password: ASImportableEditableField? = nil) { self.userName = userName; self.password = password }
  init() {}
} }
public struct ASImportableEditableField: Identifiable, @unchecked Sendable {
  public var id: Data? = nil
  public var fieldType: ASImportableEditableField.FieldType = .boolean
  public var value: String = ""
  public var label: String? = nil
  public init(id: Data? = nil, fieldType: ASImportableEditableField.FieldType, value: String, label: String? = nil) { self.id = id; self.fieldType = fieldType; self.value = value; self.label = label }
  init() {}
}
extension ASImportableEditableField { public enum FieldType: Sendable {
  case boolean
  case concealedString
  case date
  case email
  case number
  case string
  case countryCode
  case subdivisionCode
  case wifiNetworkSecurityType
  case yearMonth
} }
extension ASImportableCredential { public struct Passkey: @unchecked Sendable {
  public var credentialID: Data = Data()
  public var relyingPartyIdentifier: String = ""
  public var userName: String = ""
  public var userDisplayName: String = ""
  public var userHandle: Data = Data()
  public var key: Data = Data()
  public var fido2Extensions: ASImportableFIDO2Extensions? = nil
  public init(credentialID: Data, relyingPartyIdentifier: String, userName: String, userDisplayName: String, userHandle: Data, key: Data) { self.credentialID = credentialID; self.relyingPartyIdentifier = relyingPartyIdentifier; self.userName = userName; self.userDisplayName = userDisplayName; self.userHandle = userHandle; self.key = key }
  public init(credentialID: Data, relyingPartyIdentifier: String, userName: String, userDisplayName: String, userHandle: Data, key: Data, fido2Extensions: ASImportableFIDO2Extensions? = nil) { self.credentialID = credentialID; self.relyingPartyIdentifier = relyingPartyIdentifier; self.userName = userName; self.userDisplayName = userDisplayName; self.userHandle = userHandle; self.key = key; self.fido2Extensions = fido2Extensions }
  init() {}
} }
extension ASImportableCredential { public struct TOTP: @unchecked Sendable {
  public var secret: Data = Data()
  public var period: UInt16 = 0
  public var digits: UInt16 = 0
  public var algorithm: ASImportableCredential.TOTP.Algorithm = .sha1
  public var issuer: String? = nil
  public var userName: String? = nil
  public init(secret: Data, period: UInt16, digits: UInt16, userName: String? = nil, algorithm: ASImportableCredential.TOTP.Algorithm, issuer: String? = nil) { self.secret = secret; self.period = period; self.digits = digits; self.userName = userName; self.algorithm = algorithm; self.issuer = issuer }
  init() {}
} }
extension ASImportableCredential.TOTP { public enum Algorithm: Sendable {
  case sha1
  case sha256
  case sha512
} }
extension ASImportableCredential { public struct Note: @unchecked Sendable {
  private var _content: ASImportableEditableField?; public var content: ASImportableEditableField { get { _content ?? ASImportableEditableField() } set { _content = newValue } }
  public init(content: ASImportableEditableField) { self.content = content }
  init() {}
} }
extension ASImportableCredential { public struct CreditCard: @unchecked Sendable {
  public var number: ASImportableEditableField? = nil
  public var fullName: ASImportableEditableField? = nil
  public var cardType: ASImportableEditableField? = nil
  public var verificationNumber: ASImportableEditableField? = nil
  public var expiryDate: ASImportableEditableField? = nil
  public var validFrom: ASImportableEditableField? = nil
  public var pin: ASImportableEditableField? = nil
  public init(number: ASImportableEditableField? = nil, fullName: ASImportableEditableField? = nil, cardType: ASImportableEditableField? = nil, verificationNumber: ASImportableEditableField? = nil, pin: ASImportableEditableField? = nil, expiryDate: ASImportableEditableField? = nil, validFrom: ASImportableEditableField? = nil) { self.number = number; self.fullName = fullName; self.cardType = cardType; self.verificationNumber = verificationNumber; self.pin = pin; self.expiryDate = expiryDate; self.validFrom = validFrom }
  init() {}
} }
extension ASImportableCredential { public struct APIKey: @unchecked Sendable {
  public var expiryDate: ASImportableEditableField? = nil
  public var key: ASImportableEditableField? = nil
  public var keyType: ASImportableEditableField? = nil
  public var url: ASImportableEditableField? = nil
  public var userName: ASImportableEditableField? = nil
  public var validFrom: ASImportableEditableField? = nil
  public init(key: ASImportableEditableField? = nil, userName: ASImportableEditableField? = nil, keyType: ASImportableEditableField? = nil, url: ASImportableEditableField? = nil, validFrom: ASImportableEditableField? = nil, expiryDate: ASImportableEditableField? = nil) { self.key = key; self.userName = userName; self.keyType = keyType; self.url = url; self.validFrom = validFrom; self.expiryDate = expiryDate }
  init() {}
} }
extension ASImportableCredential { public struct Address: @unchecked Sendable {
  public var city: ASImportableEditableField? = nil
  public var country: ASImportableEditableField? = nil
  public var postalCode: ASImportableEditableField? = nil
  public var streetAddress: ASImportableEditableField? = nil
  public var telephone: ASImportableEditableField? = nil
  public var territory: ASImportableEditableField? = nil
  public init(streetAddress: ASImportableEditableField? = nil, postalCode: ASImportableEditableField? = nil, city: ASImportableEditableField? = nil, territory: ASImportableEditableField? = nil, country: ASImportableEditableField? = nil, telephone: ASImportableEditableField? = nil) { self.streetAddress = streetAddress; self.postalCode = postalCode; self.city = city; self.territory = territory; self.country = country; self.telephone = telephone }
  init() {}
} }
extension ASImportableCredential { public struct CustomFields: Identifiable, @unchecked Sendable {
  public var fields: [ASImportableEditableField] = []
  public var id: Data? = nil
  public var label: String? = nil
  public init(id: Data? = nil, label: String? = nil, fields: [ASImportableEditableField]) { self.id = id; self.label = label; self.fields = fields }
  init() {}
} }
extension ASImportableCredential { public struct DriversLicense: @unchecked Sendable {
  public var birthDate: ASImportableEditableField? = nil
  public var country: ASImportableEditableField? = nil
  public var expiryDate: ASImportableEditableField? = nil
  public var fullName: ASImportableEditableField? = nil
  public var issueDate: ASImportableEditableField? = nil
  public var issuingAuthority: ASImportableEditableField? = nil
  public var licenseClass: ASImportableEditableField? = nil
  public var licenseNumber: ASImportableEditableField? = nil
  public var territory: ASImportableEditableField? = nil
  public init(fullName: ASImportableEditableField? = nil, birthDate: ASImportableEditableField? = nil, issueDate: ASImportableEditableField? = nil, expiryDate: ASImportableEditableField? = nil, issuingAuthority: ASImportableEditableField? = nil, territory: ASImportableEditableField? = nil, country: ASImportableEditableField? = nil, licenseNumber: ASImportableEditableField? = nil, licenseClass: ASImportableEditableField? = nil) { self.fullName = fullName; self.birthDate = birthDate; self.issueDate = issueDate; self.expiryDate = expiryDate; self.issuingAuthority = issuingAuthority; self.territory = territory; self.country = country; self.licenseNumber = licenseNumber; self.licenseClass = licenseClass }
  init() {}
} }
extension ASImportableCredential { public struct GeneratedPassword: @unchecked Sendable {
  public var password: String = ""
  public init(password: String) { self.password = password }
  init() {}
} }
extension ASImportableCredential { public struct IdentityDocument: @unchecked Sendable {
  public var birthDate: ASImportableEditableField? = nil
  public var birthPlace: ASImportableEditableField? = nil
  public var documentNumber: ASImportableEditableField? = nil
  public var expiryDate: ASImportableEditableField? = nil
  public var fullName: ASImportableEditableField? = nil
  public var identificationNumber: ASImportableEditableField? = nil
  public var issueDate: ASImportableEditableField? = nil
  public var issuingAuthority: ASImportableEditableField? = nil
  public var issuingCountry: ASImportableEditableField? = nil
  public var nationality: ASImportableEditableField? = nil
  public var sex: ASImportableEditableField? = nil
  public init(issuingCountry: ASImportableEditableField? = nil, documentNumber: ASImportableEditableField? = nil, identificationNumber: ASImportableEditableField? = nil, nationality: ASImportableEditableField? = nil, fullName: ASImportableEditableField? = nil, birthDate: ASImportableEditableField? = nil, birthPlace: ASImportableEditableField? = nil, sex: ASImportableEditableField? = nil, issueDate: ASImportableEditableField? = nil, expiryDate: ASImportableEditableField? = nil, issuingAuthority: ASImportableEditableField? = nil) { self.issuingCountry = issuingCountry; self.documentNumber = documentNumber; self.identificationNumber = identificationNumber; self.nationality = nationality; self.fullName = fullName; self.birthDate = birthDate; self.birthPlace = birthPlace; self.sex = sex; self.issueDate = issueDate; self.expiryDate = expiryDate; self.issuingAuthority = issuingAuthority }
  init() {}
} }
extension ASImportableCredential { public struct ItemReference: @unchecked Sendable {
  private var _reference: ASImportableLinkedItem?; public var reference: ASImportableLinkedItem { get { _reference ?? ASImportableLinkedItem() } set { _reference = newValue } }
  public init(reference: ASImportableLinkedItem) { self.reference = reference }
  init() {}
} }
extension ASImportableCredential { public struct Passport: @unchecked Sendable {
  public var birthDate: ASImportableEditableField? = nil
  public var birthPlace: ASImportableEditableField? = nil
  public var expiryDate: ASImportableEditableField? = nil
  public var fullName: ASImportableEditableField? = nil
  public var issueDate: ASImportableEditableField? = nil
  public var issuingAuthority: ASImportableEditableField? = nil
  public var issuingCountry: ASImportableEditableField? = nil
  public var nationalIdentificationNumber: ASImportableEditableField? = nil
  public var nationality: ASImportableEditableField? = nil
  public var passportNumber: ASImportableEditableField? = nil
  public var passportType: ASImportableEditableField? = nil
  public var sex: ASImportableEditableField? = nil
  public init(issuingCountry: ASImportableEditableField? = nil, passportType: ASImportableEditableField? = nil, passportNumber: ASImportableEditableField? = nil, nationalIdentificationNumber: ASImportableEditableField? = nil, nationality: ASImportableEditableField? = nil, fullName: ASImportableEditableField? = nil, birthDate: ASImportableEditableField? = nil, birthPlace: ASImportableEditableField? = nil, sex: ASImportableEditableField? = nil, issueDate: ASImportableEditableField? = nil, expiryDate: ASImportableEditableField? = nil, issuingAuthority: ASImportableEditableField? = nil) { self.issuingCountry = issuingCountry; self.passportType = passportType; self.passportNumber = passportNumber; self.nationalIdentificationNumber = nationalIdentificationNumber; self.nationality = nationality; self.fullName = fullName; self.birthDate = birthDate; self.birthPlace = birthPlace; self.sex = sex; self.issueDate = issueDate; self.expiryDate = expiryDate; self.issuingAuthority = issuingAuthority }
  init() {}
} }
extension ASImportableCredential { public struct PersonName: @unchecked Sendable {
  public var credentials: ASImportableEditableField? = nil
  public var generation: ASImportableEditableField? = nil
  public var given: ASImportableEditableField? = nil
  public var given2: ASImportableEditableField? = nil
  public var givenInformal: ASImportableEditableField? = nil
  public var surname: ASImportableEditableField? = nil
  public var surname2: ASImportableEditableField? = nil
  public var surnamePrefix: ASImportableEditableField? = nil
  public var title: ASImportableEditableField? = nil
  public init(title: ASImportableEditableField? = nil, given: ASImportableEditableField? = nil, givenInformal: ASImportableEditableField? = nil, given2: ASImportableEditableField? = nil, surnamePrefix: ASImportableEditableField? = nil, surname: ASImportableEditableField? = nil, surname2: ASImportableEditableField? = nil, credentials: ASImportableEditableField? = nil, generation: ASImportableEditableField? = nil) { self.title = title; self.given = given; self.givenInformal = givenInformal; self.given2 = given2; self.surnamePrefix = surnamePrefix; self.surname = surname; self.surname2 = surname2; self.credentials = credentials; self.generation = generation }
  init() {}
} }
extension ASImportableCredential { public struct SSHKey: @unchecked Sendable {
  public var creationDate: ASImportableEditableField? = nil
  public var expiryDate: ASImportableEditableField? = nil
  public var keyComment: String? = nil
  public var keyGenerationSource: ASImportableEditableField? = nil
  public var keyType: String = ""
  public var privateKey: Data = Data()
  public init(keyType: String, privateKey: Data, keyComment: String? = nil, creationDate: ASImportableEditableField? = nil, expiryDate: ASImportableEditableField? = nil, keyGenerationSource: ASImportableEditableField? = nil) { self.keyType = keyType; self.privateKey = privateKey; self.keyComment = keyComment; self.creationDate = creationDate; self.expiryDate = expiryDate; self.keyGenerationSource = keyGenerationSource }
  init() {}
} }
extension ASImportableCredential { public struct WiFi: @unchecked Sendable {
  public var hidden: ASImportableEditableField? = nil
  public var networkSecurityType: ASImportableEditableField? = nil
  public var passphrase: ASImportableEditableField? = nil
  public var ssid: ASImportableEditableField? = nil
  public init(ssid: ASImportableEditableField? = nil, networkSecurityType: ASImportableEditableField? = nil, passphrase: ASImportableEditableField? = nil, hidden: ASImportableEditableField? = nil) { self.ssid = ssid; self.networkSecurityType = networkSecurityType; self.passphrase = passphrase; self.hidden = hidden }
  init() {}
} }
extension ASExportedCredentialData { public enum FormatVersion: Sendable {
  case v1
} }
open class ASCredentialImportManager: NSObject, @unchecked Sendable {
  open func importCredentials(token: UUID) async throws -> ASExportedCredentialData { throw _unavailable() }
}
open class ASAuthorizationSingleSignOnProvider: NSObject, @unchecked Sendable {
  open var canPerformAuthorization: Bool = false
  open var url: URL = URL(fileURLWithPath: "/")
  public convenience init(identityProvider: URL) { self.init() }
  open func createRequest() -> ASAuthorizationSingleSignOnRequest { ASAuthorizationSingleSignOnRequest() }
}
open class ASAuthorizationSingleSignOnRequest: NSObject, @unchecked Sendable {
  open var isUserInterfaceEnabled: Bool = false
  open var authorizationOptions: [URLQueryItem] = []
}
open class ASAuthorizationSingleSignOnCredential: NSObject, @unchecked Sendable {
  open var identityToken: Data? = nil
  open var accessToken: Data? = nil
  open var state: String? = nil
  open var authorizedScopes: [ASAuthorization.Scope] = []
  open var authenticatedResponse: HTTPURLResponse? = nil
}
public protocol ASAuthorizationProviderExtensionAuthorizationRequestHandler {
  func beginAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest)
  func cancelAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest)
}
extension ASAuthorizationProviderExtensionAuthorizationRequestHandler {
  public func beginAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest) {  }
  public func cancelAuthorization(with: ASAuthorizationProviderExtensionAuthorizationRequest) {  }
}
open class ASAuthorizationProviderExtensionAuthorizationRequest: NSObject, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
  open var httpHeaders: [String : String] = [:]
  open var httpBody: Data = Data()
  open var realm: String = ""
  private var _requestedOperation: ASAuthorizationProviderAuthorizationOperation?; open var requestedOperation: ASAuthorizationProviderAuthorizationOperation { get { _requestedOperation ?? _missing() } set { _requestedOperation = newValue } }
  open var authorizationOptions: [AnyHashable : Any] = [:]
  open var callerBundleIdentifier: String = ""
  open var callerTeamIdentifier: String = ""
  open var localizedCallerDisplayName: String = ""
  open var isCallerManaged: Bool = false
  open var extensionData: [AnyHashable : Any] = [:]
  open var isUserInterfaceEnabled: Bool = false
  open var loginManager: ASAuthorizationProviderExtensionLoginManager? = nil
  open var callerAuditToken: Data = Data()
  open func presentAuthorizationViewController(completion: @escaping (Bool, (any Error)?) -> Void) { completion(false, _unavailable()) }
  open func complete(authorizationResult: ASAuthorizationProviderExtensionAuthorizationResult) {  }
  open func complete() {  }
  open func complete(httpAuthorizationHeaders: [String : String]) {  }
  open func complete(httpResponse: HTTPURLResponse, httpBody: Data? = nil) {  }
  open func complete(error: any Error) {  }
  open func doNotHandle() {  }
  open func cancel() {  }
  @discardableResult open func presentAuthorizationViewController() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in presentAuthorizationViewController(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public struct ASAuthorizationProviderAuthorizationOperation: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let configurationRemoved = ASAuthorizationProviderAuthorizationOperation(rawValue: "configurationRemoved")
  public static let directRequest = ASAuthorizationProviderAuthorizationOperation(rawValue: "directRequest")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class ASAuthorizationProviderExtensionAuthorizationResult: NSObject, @unchecked Sendable {
  open var httpAuthorizationHeaders: [String : String]? = nil
  open var httpResponse: HTTPURLResponse? = nil
  open var httpBody: Data? = nil
  public convenience init(httpAuthorizationHeaders: [String : String]) { self.init(); self.httpAuthorizationHeaders = httpAuthorizationHeaders }
  public convenience init(httpResponse: HTTPURLResponse, httpBody: Data? = nil) { self.init(); self.httpResponse = httpResponse; self.httpBody = httpBody }
  public convenience init(HTTPAuthorizationHeaders: [String : String]) { self.init() }
  public convenience init(HTTPResponse: HTTPURLResponse, httpBody: Data? = nil) { self.init(); self.httpBody = httpBody }
}
public protocol ASAuthorizationProviderExtensionRegistrationHandler {
  func beginDeviceRegistration(loginManager: ASAuthorizationProviderExtensionLoginManager, options: ASAuthorizationProviderExtensionRequestOptions, completion: @escaping (ASAuthorizationProviderExtensionRegistrationResult) -> Void)
  func beginUserRegistration(loginManager: ASAuthorizationProviderExtensionLoginManager, userName: String?, method: ASAuthorizationProviderExtensionAuthenticationMethod, options: ASAuthorizationProviderExtensionRequestOptions, completion: @escaping (ASAuthorizationProviderExtensionRegistrationResult) -> Void)
  func registrationDidComplete()
  func protocolVersion() -> ASAuthorizationProviderExtensionPlatformSSOProtocolVersion
  func registrationDidCancel()
  func supportedGrantTypes() -> ASAuthorizationProviderExtensionSupportedGrantTypes
  func displayNames(forGroups: [String], using: ASAuthorizationProviderExtensionLoginManager, completion: @escaping ([String : String]) -> Void)
  func keyWillRotate(for a: ASAuthorizationProviderExtensionKeyType, newKey: SecKey, loginManager: ASAuthorizationProviderExtensionLoginManager, completion: @escaping (Bool) -> Void)
  func profilePictureForUser(using: ASAuthorizationProviderExtensionLoginManager, completion: @escaping (Data) -> Void)
  var supportedDeviceEncryptionAlgorithms: [ASAuthorizationProviderExtensionEncryptionAlgorithm] { get }
  var supportedDeviceSigningAlgorithms: [ASAuthorizationProviderExtensionSigningAlgorithm] { get }
  var supportedUserSecureEnclaveKeySigningAlgorithms: [ASAuthorizationProviderExtensionSigningAlgorithm] { get }
}
extension ASAuthorizationProviderExtensionRegistrationHandler {
  public func beginDeviceRegistration(loginManager: ASAuthorizationProviderExtensionLoginManager, options: ASAuthorizationProviderExtensionRequestOptions, completion: @escaping (ASAuthorizationProviderExtensionRegistrationResult) -> Void) { completion(.failed) }
  public func beginUserRegistration(loginManager: ASAuthorizationProviderExtensionLoginManager, userName: String?, method: ASAuthorizationProviderExtensionAuthenticationMethod, options: ASAuthorizationProviderExtensionRequestOptions, completion: @escaping (ASAuthorizationProviderExtensionRegistrationResult) -> Void) { completion(.failed) }
  public func registrationDidComplete() {  }
  public func protocolVersion() -> ASAuthorizationProviderExtensionPlatformSSOProtocolVersion { .version1_0 }
  public func registrationDidCancel() {  }
  public func supportedGrantTypes() -> ASAuthorizationProviderExtensionSupportedGrantTypes { [] }
  public func displayNames(forGroups: [String], using: ASAuthorizationProviderExtensionLoginManager, completion: @escaping ([String : String]) -> Void) { completion([:]) }
  public func keyWillRotate(for a: ASAuthorizationProviderExtensionKeyType, newKey: SecKey, loginManager: ASAuthorizationProviderExtensionLoginManager, completion: @escaping (Bool) -> Void) { completion(false) }
  public func profilePictureForUser(using: ASAuthorizationProviderExtensionLoginManager, completion: @escaping (Data) -> Void) { completion(Data()) }
  public var supportedDeviceEncryptionAlgorithms: [ASAuthorizationProviderExtensionEncryptionAlgorithm] { [] }
  public var supportedDeviceSigningAlgorithms: [ASAuthorizationProviderExtensionSigningAlgorithm] { [] }
  public var supportedUserSecureEnclaveKeySigningAlgorithms: [ASAuthorizationProviderExtensionSigningAlgorithm] { [] }
}
public enum ASAuthorizationProviderExtensionAuthenticationMethod: Int, Sendable {
  case password
  case userSecureEnclaveKey
  case smartCard
  case openID
}
public struct ASAuthorizationProviderExtensionRequestOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let registrationRepair = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 0)
  public static let userInteractionEnabled = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 1)
  public static let registrationDeviceKeyMigration = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 2)
  public static let registrationSharedDeviceKeys = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 3)
  public static let userKeyInvalid = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 4)
  public static let setupAssistant = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 5)
  public static let strongerKeyAvailable = ASAuthorizationProviderExtensionRequestOptions(rawValue: 1 << 6)
}
public enum ASAuthorizationProviderExtensionRegistrationResult: Int, Sendable {
  case failed
  case failedNoRetry
  case success
  case userInterfaceRequired
}
open class ASAuthorizationProviderExtensionLoginConfiguration: NSObject, @unchecked Sendable {
  open var audience: String = ""
  open var clientID: String = ""
  open var jwksEndpointURL: URL = URL(fileURLWithPath: "/")
  open var tokenEndpointURL: URL = URL(fileURLWithPath: "/")
  open var issuer: String = ""
  open var accountDisplayName: String? = nil
  open var invalidCredentialPredicate: String? = nil
  open var customNonceRequestValues: [URLQueryItem] = []
  open var nonceEndpointURL: URL = URL(fileURLWithPath: "/")
  open var nonceResponseKeypath: String = ""
  open var serverNonceClaimName: String = ""
  open var includePreviousRefreshTokenInLoginRequest: Bool = false
  open var previousRefreshTokenClaimName: String = ""
  open var additionalScopes: String = ""
  open var customLoginRequestValues: [URLQueryItem] = []
  open var kerberosTicketMappings: [ASAuthorizationProviderExtensionKerberosMapping] = []
  open var additionalAuthorizationScopes: String? = nil
  open var customFederationUserPreauthenticationRequestValues: [URLQueryItem] = []
  open var customKeyExchangeRequestValues: [URLQueryItem] = []
  open var customKeyRequestValues: [URLQueryItem] = []
  open var customRefreshRequestValues: [URLQueryItem] = []
  open var customRequestJWTParameterName: String? = nil
  open var deviceContext: Data? = nil
  open var federationMEXURL: URL? = nil
  open var federationMEXURLKeypath: String? = nil
  open var federationPredicate: String? = nil
  open var federationRequestURN: String? = nil
  open var federationType: ASAuthorizationProviderExtensionLoginConfiguration.FederationType = .none
  open var federationUserPreauthenticationURL: URL? = nil
  open var groupRequestClaimName: String? = nil
  open var groupResponseClaimName: String? = nil
  open var jwksTrustedRootCertificates: [SecCertificate] = []
  open var keyEndpointURL: URL? = nil
  open var loginRequestEncryptionAPVPrefix: Data? = nil
  open var loginRequestEncryptionPublicKey: SecKey? = nil
  open var refreshEndpointURL: URL? = nil
  open var uniqueIdentifierClaimName: String? = nil
  open var userSecureEnclaveKeyBiometricPolicy: ASAuthorizationProviderExtensionLoginConfiguration.UserSecureEnclaveKeyBiometricPolicy = []
  open var authorizationURL: URL = URL(fileURLWithPath: "/")
  open var authorizationURLKeypath: String = ""
  open var fallbackFederationType: ASAuthorizationProviderExtensionLoginConfiguration.FederationType = .none
  open var hpkeAuthPublicKey: SecKey? = nil
  open var hpkePreSharedKey: Data? = nil
  open var hpkePreSharedKeyID: Data? = nil
  open var includePlatformSSOAuthorizationScopes: Bool = false
  private var _loginRequestEncryptionAlgorithm: ASAuthorizationProviderExtensionEncryptionAlgorithm?; open var loginRequestEncryptionAlgorithm: ASAuthorizationProviderExtensionEncryptionAlgorithm { get { _loginRequestEncryptionAlgorithm ?? _missing() } set { _loginRequestEncryptionAlgorithm = newValue } }
  open var loginRequestHPKEPreSharedKey: Data? = nil
  open var loginRequestHPKEPreSharedKeyID: Data? = nil
  open var serverNonceExpirationTime: NSNumber = 0
  public convenience init(clientID: String, issuer: String, tokenEndpointURL: URL, jwksEndpointURL: URL, audience: String? = nil) { self.init(); self.clientID = clientID; self.issuer = issuer; self.tokenEndpointURL = tokenEndpointURL; self.jwksEndpointURL = jwksEndpointURL }
  public static func configuration(openIDConfigurationURL: URL, clientID: String, issuer: String? = nil, completion: @escaping (ASAuthorizationProviderExtensionLoginConfiguration?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func setCustomAssertionRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomAssertionRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomLoginRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomLoginRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomKeyExchangeRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomKeyExchangeRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomKeyRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomKeyRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomRefreshRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomRefreshRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
  public static func configuration(openIDConfigurationURL: URL, clientID: String, issuer: String? = nil) async throws -> ASAuthorizationProviderExtensionLoginConfiguration { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ASAuthorizationProviderExtensionLoginConfiguration, any Error>) in configuration(openIDConfigurationURL: openIDConfigurationURL, clientID: clientID, issuer: issuer, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
extension ASAuthorizationProviderExtensionLoginConfiguration { public struct UserSecureEnclaveKeyBiometricPolicy: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let passwordFallback = UserSecureEnclaveKeyBiometricPolicy(rawValue: 1 << 0)
  public static let reuseDuringUnlock = UserSecureEnclaveKeyBiometricPolicy(rawValue: 1 << 1)
  public static let touchIDOrWatchAny = UserSecureEnclaveKeyBiometricPolicy(rawValue: 1 << 2)
  public static let touchIDOrWatchCurrentSet = UserSecureEnclaveKeyBiometricPolicy(rawValue: 1 << 3)
} }
extension ASAuthorizationProviderExtensionLoginConfiguration { public enum FederationType: Int, Sendable {
  case dynamicWSTrust
  case none
  case wsTrust
  case dynamicOpenID
  case openID
} }
open class ASAuthorizationProviderExtensionLoginManager: NSObject, @unchecked Sendable {
  open var loginUserName: String? = nil
  open var registrationToken: String? = nil
  open var isDeviceRegistered: Bool = false
  open var isUserRegistered: Bool = false
  open var loginConfiguration: ASAuthorizationProviderExtensionLoginConfiguration? = nil
  open var ssoTokens: [AnyHashable : Any]? = nil
  open var extensionData: [AnyHashable : Any] = [:]
  open var userLoginConfiguration: ASAuthorizationProviderExtensionUserLoginConfiguration? = nil
  open var authenticationMethod: ASAuthorizationProviderExtensionAuthenticationMethod = .password
  open func presentRegistrationViewController(completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func saveCertificate(_ a: SecCertificate, keyType: ASAuthorizationProviderExtensionKeyType) {  }
  open func saveLoginConfiguration(_ a: ASAuthorizationProviderExtensionLoginConfiguration) throws { throw _unavailable() }
  open func identity(for a: ASAuthorizationProviderExtensionKeyType) -> SecIdentity? { nil }
  open func key(for a: ASAuthorizationProviderExtensionKeyType) -> SecKey? { nil }
  open func userNeedsReauthentication(completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func userRegistrationsNeedsRepair() {  }
  open func deviceRegistrationsNeedsRepair() {  }
  open func resetKeys() {  }
  open func decryptionKeysNeedRepair() {  }
  open func resetDeviceKeys() {  }
  open func resetUserSecureEnclaveKey() {  }
  open func saveUserLoginConfiguration(_ a: ASAuthorizationProviderExtensionUserLoginConfiguration) throws { throw _unavailable() }
  open func attestKey(ofType: ASAuthorizationProviderExtensionKeyType, clientDataHash: Data) async throws -> [SecCertificate] { throw _unavailable() }
  open func attestPendingKey(ofType: ASAuthorizationProviderExtensionKeyType, clientDataHash: Data) async throws -> [SecCertificate] { throw _unavailable() }
  open func beginKeyRotation(_ a: ASAuthorizationProviderExtensionKeyType) -> SecKey? { nil }
  open func completeKeyRotation(_ a: ASAuthorizationProviderExtensionKeyType) {  }
  open func presentRegistrationViewController() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in presentRegistrationViewController(completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func userNeedsReauthentication() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in userNeedsReauthentication(completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum ASAuthorizationProviderExtensionKeyType: Int, Sendable {
  case userDeviceEncryption
  case userDeviceSigning
  case userSecureEnclaveKey
  case currentDeviceEncryption
  case currentDeviceSigning
  case sharedDeviceEncryption
  case sharedDeviceSigning
  case userSmartCard
}
open class ASAuthorizationProviderExtensionKerberosMapping: NSObject, @unchecked Sendable {
  open var clientNameKeyName: String? = nil
  open var encryptionKeyTypeKeyName: String? = nil
  open var messageBufferKeyName: String? = nil
  open var realmKeyName: String? = nil
  open var serviceNameKeyName: String? = nil
  open var sessionKeyKeyName: String? = nil
  open var ticketKeyPath: String? = nil
}
public struct ASAuthorizationCustomMethod: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let videoSubscriberAccount = ASAuthorizationCustomMethod(rawValue: "videoSubscriberAccount")
  public static let restorePurchase = ASAuthorizationCustomMethod(rawValue: "restorePurchase")
  public static let other = ASAuthorizationCustomMethod(rawValue: "other")
}
open class ASAccountAuthenticationModificationController: NSObject, @unchecked Sendable {
  open var presentationContextProvider: (any ASAccountAuthenticationModificationControllerPresentationContextProviding)? = nil
  open weak var delegate: (any ASAccountAuthenticationModificationControllerDelegate)? = nil
  open func perform(_ a: ASAccountAuthenticationModificationRequest) {  }
}
open class ASAccountAuthenticationModificationReplacePasswordWithSignInWithAppleRequest: NSObject, @unchecked Sendable {
  open var user: String = ""
  private var _serviceIdentifier: ASCredentialServiceIdentifier?; open var serviceIdentifier: ASCredentialServiceIdentifier { get { if let it = _serviceIdentifier { return it }; let it: ASCredentialServiceIdentifier = ASCredentialServiceIdentifier(); _serviceIdentifier = it; return it } set { _serviceIdentifier = newValue } }
  open var userInfo: [AnyHashable : Any]? = nil
  public convenience init(user: String, serviceIdentifier: ASCredentialServiceIdentifier, userInfo: [AnyHashable : Any]? = nil) { self.init(); self.user = user; self.serviceIdentifier = serviceIdentifier; self.userInfo = userInfo }
}
open class ASAccountAuthenticationModificationUpgradePasswordToStrongPasswordRequest: NSObject, @unchecked Sendable {
  open var user: String = ""
  private var _serviceIdentifier: ASCredentialServiceIdentifier?; open var serviceIdentifier: ASCredentialServiceIdentifier { get { if let it = _serviceIdentifier { return it }; let it: ASCredentialServiceIdentifier = ASCredentialServiceIdentifier(); _serviceIdentifier = it; return it } set { _serviceIdentifier = newValue } }
  open var userInfo: [AnyHashable : Any]? = nil
  public convenience init(user: String, serviceIdentifier: ASCredentialServiceIdentifier, userInfo: [AnyHashable : Any]? = nil) { self.init(); self.user = user; self.serviceIdentifier = serviceIdentifier; self.userInfo = userInfo }
}
open class ASAccountAuthenticationModificationRequest: NSObject, @unchecked Sendable {
}
open class ASAccountAuthenticationModificationViewController: UIViewController {
  open func convertAccountToSignInWithAppleWithoutUserInteraction(for a: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, userInfo: [AnyHashable : Any]? = nil) {  }
  open func prepareInterfaceToConvertAccountToSignInWithApple(for a: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, userInfo: [AnyHashable : Any]? = nil) {  }
  open func changePasswordWithoutUserInteraction(for a: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, newPassword: String, userInfo: [AnyHashable : Any]? = nil) {  }
  open func prepareInterfaceToChangePassword(for a: ASCredentialServiceIdentifier, existingCredential: ASPasswordCredential, newPassword: String, userInfo: [AnyHashable : Any]? = nil) {  }
  open func cancelRequest() {  }
}
public protocol ASAccountAuthenticationModificationControllerDelegate: NSObjectProtocol {
  func accountAuthenticationModificationController(_ a: ASAccountAuthenticationModificationController, didSuccessfullyComplete: ASAccountAuthenticationModificationRequest, userInfo: [AnyHashable : Any]?)
  func accountAuthenticationModificationController(_ a: ASAccountAuthenticationModificationController, didFail: ASAccountAuthenticationModificationRequest, error: any Error)
}
extension ASAccountAuthenticationModificationControllerDelegate {
  public func accountAuthenticationModificationController(_ a: ASAccountAuthenticationModificationController, didSuccessfullyComplete: ASAccountAuthenticationModificationRequest, userInfo: [AnyHashable : Any]?) {  }
  public func accountAuthenticationModificationController(_ a: ASAccountAuthenticationModificationController, didFail: ASAccountAuthenticationModificationRequest, error: any Error) {  }
}
public protocol ASAccountAuthenticationModificationControllerPresentationContextProviding {
}
open class ASAccountAuthenticationModificationExtensionContext: NSObject, @unchecked Sendable {
  open func completeUpgradeToSignInWithApple(userInfo: [AnyHashable : Any]? = nil) {  }
  open func completeChangePasswordRequest(updatedCredential: ASPasswordCredential, userInfo: [AnyHashable : Any]? = nil) {  }
  open func getSignInWithAppleUpgradeAuthorization(state: String? = nil, nonce: String? = nil, completionHandler: @escaping (ASAuthorizationAppleIDCredential?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func cancelRequest(withError: any Error) {  }
  open func getSignInWithAppleUpgradeAuthorization(state: String? = nil, nonce: String? = nil) async throws -> ASAuthorizationAppleIDCredential { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ASAuthorizationAppleIDCredential, any Error>) in getSignInWithAppleUpgradeAuthorization(state: state, nonce: nonce, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class ASCredentialUpdater: NSObject, @unchecked Sendable {
  open func reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: String, userHandle: Data, acceptedCredentialIDs: [Data]) async throws { throw _unavailable() }
  open func reportPublicKeyCredentialUpdate(relyingPartyIdentifier: String, userHandle: Data, newName: String) async throws { throw _unavailable() }
  open func reportUnusedPasswordCredential(domain: String, userName: String) async throws { throw _unavailable() }
  open func reportUnknownPublicKeyCredential(relyingPartyIdentifier: String, credentialID: Data) async throws { throw _unavailable() }
}
public enum ASAuthorizationProviderExtensionPlatformSSOProtocolVersion: Int, Sendable {
  case version1_0
  case version2_0
}
public struct ASAuthorizationProviderExtensionSupportedGrantTypes: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let jwtBearer = ASAuthorizationProviderExtensionSupportedGrantTypes(rawValue: 1 << 0)
  public static let password = ASAuthorizationProviderExtensionSupportedGrantTypes(rawValue: 1 << 1)
  public static let saml1_1 = ASAuthorizationProviderExtensionSupportedGrantTypes(rawValue: 1 << 2)
  public static let saml2_0 = ASAuthorizationProviderExtensionSupportedGrantTypes(rawValue: 1 << 3)
  public static let tokenExchange = ASAuthorizationProviderExtensionSupportedGrantTypes(rawValue: 1 << 4)
}
public enum ASPublicKeyCredentialClientDataCrossOriginValue: Int, Sendable {
  case crossOrigin
  case notSet
  case sameOriginWithAncestors
}
open class ASAuthorizationAccountCreationPlatformPublicKeyCredential: NSObject, @unchecked Sendable {
  private var _contactIdentifier: ASContactIdentifier?; open var contactIdentifier: ASContactIdentifier { get { _contactIdentifier ?? _missing() } set { _contactIdentifier = newValue } }
  private var _credentialRegistration: ASAuthorizationPlatformPublicKeyCredentialRegistration?; open var credentialRegistration: ASAuthorizationPlatformPublicKeyCredentialRegistration { get { if let it = _credentialRegistration { return it }; let it: ASAuthorizationPlatformPublicKeyCredentialRegistration = ASAuthorizationPlatformPublicKeyCredentialRegistration(); _credentialRegistration = it; return it } set { _credentialRegistration = newValue } }
  open var name: PersonNameComponents? = nil
}
open class ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest: NSObject, @unchecked Sendable {
  open var acceptedContactIdentifiers: [ASContactIdentifierRequest] = []
  open var challenge: Data = Data()
  open var relyingPartyIdentifier: String = ""
  open var shouldRequestName: Bool = false
  open var userID: Data = Data()
}
open class ASAuthorizationAccountCreationProvider: NSObject, @unchecked Sendable {
  open func createPlatformPublicKeyCredentialRegistrationRequest(acceptedContactIdentifiers: [ASContactIdentifierRequest], shouldRequestName: Bool, relyingPartyIdentifier: String, challenge: Data, userID: Data) -> ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest { ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest() }
}
open class ASAuthorizationProviderExtensionUserLoginConfiguration: NSObject, @unchecked Sendable {
  open var loginUserName: String = ""
  public convenience init(loginUserName: String) { self.init(); self.loginUserName = loginUserName }
  open func setCustomAssertionRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomAssertionRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomLoginRequestBodyClaims(_ a: [String : Any]) throws { throw _unavailable() }
  open func setCustomLoginRequestHeaderClaims(_ a: [String : Any]) throws { throw _unavailable() }
}
open class ASCredentialDataManager: NSObject, @unchecked Sendable {
  open func reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: String, userHandle: Data, acceptedCredentialIDs: [Data]) async throws { throw _unavailable() }
  open func reportPublicKeyCredentialUpdate(relyingPartyIdentifier: String, userHandle: Data, newName: String) async throws { throw _unavailable() }
  open func reportUnknownPublicKeyCredential(relyingPartyIdentifier: String, credentialID: Data) async throws { throw _unavailable() }
  open func reportUnusedPasswordCredential(domain: String, userName: String) async throws { throw _unavailable() }
}
open class ASDeliveredVerificationCodesManager: NSObject, @unchecked Sendable {
  open func consumeOneTimeCode(_ a: ASVerificationCode) async throws { throw _unavailable() }
}
extension ASDeliveredVerificationCodesManager { public struct AccountRecordForSetUp: @unchecked Sendable {
  private var _contactMethod: ASDeliveredVerificationCodesManager.AccountRecordForSetUp.ContactMethod?; public var contactMethod: ASDeliveredVerificationCodesManager.AccountRecordForSetUp.ContactMethod { get { _contactMethod ?? _missing() } set { _contactMethod = newValue } }
  private var _serviceIdentifier: ASCredentialServiceIdentifier?; public var serviceIdentifier: ASCredentialServiceIdentifier { get { _serviceIdentifier ?? ASCredentialServiceIdentifier() } set { _serviceIdentifier = newValue } }
  public var user: String? = nil
  public init(contactMethod: ASDeliveredVerificationCodesManager.AccountRecordForSetUp.ContactMethod, user: String? = nil, serviceIdentifier: ASCredentialServiceIdentifier) { self.contactMethod = contactMethod; self.user = user; self.serviceIdentifier = serviceIdentifier }
  init() {}
} }
extension ASDeliveredVerificationCodesManager.AccountRecordForSetUp { public enum ContactMethod: Sendable {
  case email(String)
} }
extension ASDeliveredVerificationCodesManager { public struct VerificationError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ASDeliveredVerificationCodesManager.VerificationErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var appIsNotEnabledCredentialProvider: ASDeliveredVerificationCodesManager.VerificationError.Code { .appIsNotEnabledCredentialProvider }
  public static var failed: ASDeliveredVerificationCodesManager.VerificationError.Code { .failed }
  public static var userPermissionDenied: ASDeliveredVerificationCodesManager.VerificationError.Code { .userPermissionDenied }
} }
extension ASDeliveredVerificationCodesManager.VerificationError { public enum Code: Sendable {
  case appIsNotEnabledCredentialProvider
  case failed
  case userPermissionDenied
} }
extension ASDeliveredVerificationCodesManager { public enum SetUpReason: Sendable {
  case passwordChange
  case signIn
} }
open class ASGeneratePasswordsRequest: NSObject, @unchecked Sendable {
  open var confirmPasswordFieldPasswordRules: String? = nil
  open var passwordFieldPasswordRules: String? = nil
  open var passwordRulesFromQuirks: String? = nil
  private var _serviceIdentifier: ASCredentialServiceIdentifier?; open var serviceIdentifier: ASCredentialServiceIdentifier { get { if let it = _serviceIdentifier { return it }; let it: ASCredentialServiceIdentifier = ASCredentialServiceIdentifier(); _serviceIdentifier = it; return it } set { _serviceIdentifier = newValue } }
  public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, passwordFieldPasswordRules: String? = nil, confirmPasswordFieldPasswordRules: String? = nil, passwordRulesFromQuirks: String? = nil) { self.init(); self.serviceIdentifier = serviceIdentifier; self.passwordFieldPasswordRules = passwordFieldPasswordRules; self.confirmPasswordFieldPasswordRules = confirmPasswordFieldPasswordRules; self.passwordRulesFromQuirks = passwordRulesFromQuirks }
}
open class ASGeneratedPassword: NSObject, @unchecked Sendable {
  private var _kind: ASGeneratedPassword.Kind?; open var kind: ASGeneratedPassword.Kind { get { _kind ?? _missing() } set { _kind = newValue } }
  open var localizedName: String = ""
  open var value: String = ""
  public convenience init(kind: ASGeneratedPassword.Kind, value: String) { self.init(); self.kind = kind; self.value = value }
}
extension ASGeneratedPassword { public struct Kind: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let alphanumeric = Kind(rawValue: "alphanumeric")
  public static let passphrase = Kind(rawValue: "passphrase")
  public static let strong = Kind(rawValue: "strong")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
open class ASOneTimeCodeCredentialIdentity: NSObject, @unchecked Sendable {
  open var label: String = ""
  public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, label: String, recordIdentifier: String? = nil) { self.init(); self.label = label }
}
open class ASSavePasswordRequest: NSObject, @unchecked Sendable {
  private var _credential: ASPasswordCredential?; open var credential: ASPasswordCredential { get { if let it = _credential { return it }; let it: ASPasswordCredential = ASPasswordCredential(); _credential = it; return it } set { _credential = newValue } }
  open var event: ASSavePasswordRequest.Event = .formDidDisappear
  open var passwordKind: ASGeneratedPassword.Kind? = nil
  private var _serviceIdentifier: ASCredentialServiceIdentifier?; open var serviceIdentifier: ASCredentialServiceIdentifier { get { if let it = _serviceIdentifier { return it }; let it: ASCredentialServiceIdentifier = ASCredentialServiceIdentifier(); _serviceIdentifier = it; return it } set { _serviceIdentifier = newValue } }
  open var sessionID: String = ""
  open var title: String? = nil
  public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, sessionID: String, event: ASSavePasswordRequest.Event) { self.init(); self.serviceIdentifier = serviceIdentifier; self.credential = credential; self.sessionID = sessionID; self.event = event }
  public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, sessionID: String, event: ASSavePasswordRequest.Event, passwordKind: ASGeneratedPassword.Kind? = nil) { self.init(); self.serviceIdentifier = serviceIdentifier; self.credential = credential; self.sessionID = sessionID; self.event = event; self.passwordKind = passwordKind }
  public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, title: String? = nil, sessionID: String, event: ASSavePasswordRequest.Event) { self.init(); self.serviceIdentifier = serviceIdentifier; self.credential = credential; self.title = title; self.sessionID = sessionID; self.event = event }
  public convenience init(serviceIdentifier: ASCredentialServiceIdentifier, credential: ASPasswordCredential, title: String? = nil, sessionID: String, event: ASSavePasswordRequest.Event, passwordKind: ASGeneratedPassword.Kind? = nil) { self.init(); self.serviceIdentifier = serviceIdentifier; self.credential = credential; self.title = title; self.sessionID = sessionID; self.event = event; self.passwordKind = passwordKind }
}
extension ASSavePasswordRequest { public enum Event: Int, Sendable {
  case formDidDisappear
  case generatedPasswordFilled
  case userInitiated
} }
public struct ASAuthorizationProviderExtensionEncryptionAlgorithm: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: NSNumber
  public init(rawValue: NSNumber) { self.rawValue = rawValue }
  public static let ecdhe_A256GCM = ASAuthorizationProviderExtensionEncryptionAlgorithm(rawValue: 0)
  public static let hpke_Curve25519_SHA256_ChachaPoly = ASAuthorizationProviderExtensionEncryptionAlgorithm(rawValue: 1)
  public static let hpke_P256_SHA256_AES_GCM_256 = ASAuthorizationProviderExtensionEncryptionAlgorithm(rawValue: 2)
  public static let hpke_P384_SHA384_AES_GCM_256 = ASAuthorizationProviderExtensionEncryptionAlgorithm(rawValue: 3)
  public init(_ rawValue: NSNumber) { self.rawValue = rawValue }
}
public struct ASAuthorizationProviderExtensionSigningAlgorithm: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: NSNumber
  public init(rawValue: NSNumber) { self.rawValue = rawValue }
  public static let ed25519 = ASAuthorizationProviderExtensionSigningAlgorithm(rawValue: 0)
  public static let es256 = ASAuthorizationProviderExtensionSigningAlgorithm(rawValue: 1)
  public static let es384 = ASAuthorizationProviderExtensionSigningAlgorithm(rawValue: 2)
  public init(_ rawValue: NSNumber) { self.rawValue = rawValue }
}
public struct ASAutoFillURLScope: @unchecked Sendable {
  public var host: String = ""
  public var path: String = ""
  public var port: Int? = nil
  public var scheme: ASAutoFillURLScope.Scheme = .http
  public var url: URL? = nil
  public init(scheme: ASAutoFillURLScope.Scheme, host: String, port: Int? = nil, path: String) { self.scheme = scheme; self.host = host; self.port = port; self.path = path }
  public init?(url: URL) { self.url = url }
  init() {}
}
extension ASAutoFillURLScope { public enum Scheme: Sendable {
  case http
  case https
} }
public struct ASEmailIdentifier: @unchecked Sendable {
  public var value: String = ""
  init() {}
}
public struct ASImportableCredentialScope: @unchecked Sendable {
  public var androidApps: [ASImportableCredentialScope.AndroidAppID] = []
  public var urls: [URL] = []
  public init(urls: [URL], androidApps: [ASImportableCredentialScope.AndroidAppID]) { self.urls = urls; self.androidApps = androidApps }
  init() {}
}
extension ASImportableCredentialScope { public struct AndroidAppCertificationFingerprint: @unchecked Sendable {
  public var fingerprint: Data = Data()
  public var hashAlgorithm: String = ""
  public init(fingerprint: Data, hashAlgorithm: String) { self.fingerprint = fingerprint; self.hashAlgorithm = hashAlgorithm }
  init() {}
} }
extension ASImportableCredentialScope { public struct AndroidAppID: @unchecked Sendable {
  public var bundleID: String = ""
  public var certificate: ASImportableCredentialScope.AndroidAppCertificationFingerprint? = nil
  public var name: String? = nil
  public init(bundleID: String, certificate: ASImportableCredentialScope.AndroidAppCertificationFingerprint? = nil, name: String? = nil) { self.bundleID = bundleID; self.certificate = certificate; self.name = name }
  init() {}
} }
public struct ASImportableFIDO2Extensions: @unchecked Sendable {
  public var hmacCredentials: ASImportableFIDO2HMACCredential? = nil
  public var largeBlob: ASImportableFIDO2LargeBlob? = nil
  public init(hmacCredentials: ASImportableFIDO2HMACCredential? = nil, largeBlob: ASImportableFIDO2LargeBlob? = nil) { self.hmacCredentials = hmacCredentials; self.largeBlob = largeBlob }
  init() {}
}
public struct ASImportableFIDO2HMACCredential: @unchecked Sendable {
  public var algorithm: ASImportableFIDO2HMACCredential.Algorithm = .sha256
  public var credentialWithUV: Data = Data()
  public var credentialWithoutUV: Data = Data()
  public init(algorithm: ASImportableFIDO2HMACCredential.Algorithm, credentialWithUV: Data, credentialWithoutUV: Data) { self.algorithm = algorithm; self.credentialWithUV = credentialWithUV; self.credentialWithoutUV = credentialWithoutUV }
  init() {}
}
extension ASImportableFIDO2HMACCredential { public enum Algorithm: Sendable {
  case sha256
} }
public struct ASImportableFIDO2LargeBlob: @unchecked Sendable {
  public var data: Data = Data()
  public var uncompressedSize: Int = 0
  public init(uncompressedSize: Int, data: Data) { self.uncompressedSize = uncompressedSize; self.data = data }
  init() {}
}
public struct ASPhoneNumberIdentifier: @unchecked Sendable {
  public var value: String = ""
  init() {}
}
public struct ASPublicKeyCredentialClientData: @unchecked Sendable {
  public var challenge: Data = Data()
  public var crossOrigin: ASPublicKeyCredentialClientData.CrossOriginValue? = nil
  public var origin: String = ""
  public var topOrigin: String? = nil
  public init(challenge: Data, origin: String, topOrigin: String? = nil, crossOrigin: ASPublicKeyCredentialClientData.CrossOriginValue? = nil) { self.challenge = challenge; self.origin = origin; self.topOrigin = topOrigin; self.crossOrigin = crossOrigin }
  init() {}
}
extension ASPublicKeyCredentialClientData { public enum CrossOriginValue: Sendable {
  case crossOrigin
  case sameOriginWithAncestors
} }
public struct ASVerificationCode: @unchecked Sendable {
  public var code: String = ""
  public var domain: String? = nil
  public var embeddedDomains: [String] = []
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  public init(code: String, timestamp: Date, domain: String? = nil, embeddedDomains: [String], id: UUID) { self.code = code; self.timestamp = timestamp; self.domain = domain; self.embeddedDomains = embeddedDomains }
  init() {}
}
public struct CredentialDataManager: @unchecked Sendable {
  init() {}
  public func reportAllAcceptedPublicKeyCredentials(relyingPartyIdentifier: String, userHandle: Data, acceptedCredentialIDs: [Data]) async throws { throw _unavailable() }
  public func reportPublicKeyCredentialUpdate(relyingPartyIdentifier: String, userHandle: Data, newName: String) async throws { throw _unavailable() }
  public func reportUnknownPublicKeyCredential(relyingPartyIdentifier: String, credentialID: Data) async throws { throw _unavailable() }
  public func reportUnusedPasswordCredential(domain: String, userName: String) async throws { throw _unavailable() }
  public func save(password: ASPasswordCredential, for b: ASAutoFillURLScope, title: String? = nil) async throws { throw _unavailable() }
}
public struct DeliveredVerificationCodesManager: @unchecked Sendable {
  init() {}
  public func consumeOneTimeCode(_ a: ASVerificationCode) async throws { throw _unavailable() }
}
public enum ASContactIdentifier: Sendable {
  case email(ASEmailIdentifier)
  case phoneNumber(ASPhoneNumberIdentifier)
}
public enum ASContactIdentifierRequest: Sendable {
  case email
  case phoneNumber
}
public enum ASImportableExtension: Sendable {
  case shared(ASImportableExtension.Shared)
}
extension ASImportableExtension { public struct Shared: @unchecked Sendable {
  public var accessors: [ASImportableExtension.Shared.SharingAccessor] = []
  public init(accessors: [ASImportableExtension.Shared.SharingAccessor]) { self.accessors = accessors }
  init() {}
} }
extension ASImportableExtension.Shared { public struct SharingAccessor: @unchecked Sendable {
  public var accountID: Data = Data()
  public var name: String = ""
  public var permissions: [ASImportableExtension.Shared.SharingAccessor.Permission] = []
  public var type: ASImportableExtension.Shared.SharingAccessor.AccessorType = .group
  public init(type: ASImportableExtension.Shared.SharingAccessor.AccessorType, accountID: Data, name: String, permissions: [ASImportableExtension.Shared.SharingAccessor.Permission]) { self.type = type; self.accountID = accountID; self.name = name; self.permissions = permissions }
  init() {}
} }
extension ASImportableExtension.Shared.SharingAccessor { public enum AccessorType: Sendable {
  case group
  case user
} }
extension ASImportableExtension.Shared.SharingAccessor { public enum Permission: Sendable {
  case create
  case delete
  case manage
  case read
  case readSecret
  case share
  case update
} }
public let ASCredentialIdentityStoreErrorDomain: String = "ASCredentialIdentityStoreErrorDomain"
public let ASExtensionLocalizedFailureReasonErrorKey: String = "ASExtensionLocalizedFailureReasonErrorKey"
public let ASCredentialExchangeActivity: String = "ASCredentialExchangeActivity"
public let ASCredentialImportToken: String = "ASCredentialImportToken"
