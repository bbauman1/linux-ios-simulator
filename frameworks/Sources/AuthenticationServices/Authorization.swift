import Foundation
@_exported import UIKit

// Signing in. There is no account here, so every request ends as if the person had closed the sheet.
// SIM_APPLE_ID=<user identifier> lets Sign in with Apple succeed instead, with a made-up name and address.

public typealias ASPresentationAnchor = UIWindow
let simulatedUser = ProcessInfo.processInfo.environment["SIM_APPLE_ID"].flatMap { $0.isEmpty ? nil : $0 }

public let ASAuthorizationErrorDomain = "com.apple.AuthenticationServices.AuthorizationError"
public struct ASAuthorizationError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case unknown = 1000, canceled, invalidResponse, notHandled, failed, notInteractive, matchedExcludedCredential, credentialImport, credentialExport, preferSignInWithApple, deviceNotConfiguredForPasskeyCreation
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? ASAuthorizationError)?.code == code }
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { ASAuthorizationErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let unknown = Code.unknown, canceled = Code.canceled, invalidResponse = Code.invalidResponse, notHandled = Code.notHandled, failed = Code.failed, notInteractive = Code.notInteractive, matchedExcludedCredential = Code.matchedExcludedCredential
}

public protocol ASAuthorizationProvider: AnyObject {}
public protocol ASAuthorizationCredential: AnyObject {}
public final class ASAuthorization: NSObject, @unchecked Sendable {
  public struct Scope: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let fullName = Self("full_name"), email = Self("email") }
  public struct OpenIDOperation: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let operationImplicit = Self("implicit"), operationLogin = Self("login"), operationRefresh = Self("refresh"), operationLogout = Self("logout") }
  public let provider: any ASAuthorizationProvider, credential: any ASAuthorizationCredential
  init(_ provider: any ASAuthorizationProvider, _ credential: any ASAuthorizationCredential) { self.provider = provider; self.credential = credential }
}
open class ASAuthorizationRequest: NSObject, @unchecked Sendable {
  public let provider: any ASAuthorizationProvider
  init(provider: any ASAuthorizationProvider) { self.provider = provider }
}
open class ASAuthorizationOpenIDRequest: ASAuthorizationRequest, @unchecked Sendable {
  open var requestedScopes: [ASAuthorization.Scope]?, state: String?, nonce: String?, requestedOperation = ASAuthorization.OpenIDOperation.operationImplicit
}

// MARK: Sign in with Apple

public final class ASAuthorizationAppleIDRequest: ASAuthorizationOpenIDRequest, @unchecked Sendable { public var user: String? }
public enum ASUserDetectionStatus: Int, Sendable { case unsupported, unknown, likelyReal }
public enum ASUserAgeRange: Int, Sendable { case unknown, child, notChild }
public final class ASAuthorizationAppleIDCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable {
  public let user: String, state: String?, authorizedScopes: [ASAuthorization.Scope], authorizationCode: Data?, identityToken: Data?, email: String?, fullName: PersonNameComponents?, realUserStatus = ASUserDetectionStatus.unsupported, userAgeRange = ASUserAgeRange.unknown
  /// The token has the right form and no signature, so a server that checks it says no.
  init(_ request: ASAuthorizationAppleIDRequest, _ user: String) {
    self.user = user; state = request.state; authorizedScopes = request.requestedScopes ?? []
    email = authorizedScopes.contains(.email) ? "person@example.com" : nil
    fullName = authorizedScopes.contains(.fullName) ? { var name = PersonNameComponents(); name.givenName = "Alex"; name.familyName = "Example"; return name }() : nil
    authorizationCode = Data("simulated".utf8)
    let now = Int(Date().timeIntervalSince1970)
    var claims: [String: Any] = ["iss": "https://appleid.apple.com", "aud": Bundle.main.bundleIdentifier ?? "", "sub": user, "iat": now, "exp": now + 86400]
    claims["nonce"] = request.nonce; claims["email"] = email
    func part(_ data: Data) -> String { data.base64EncodedString().replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "") }
    identityToken = (try? JSONSerialization.data(withJSONObject: claims, options: .sortedKeys)).map { Data((part(Data(#"{"alg":"none"}"#.utf8)) + "." + part($0) + ".").utf8) }
  }
}
public final class ASAuthorizationAppleIDProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
  public enum CredentialState: Int, Sendable { case revoked, authorized, notFound, transferred }
  public static let credentialRevokedNotification = NSNotification.Name("ASAuthorizationAppleIDCredentialRevokedNotification")
  public func createRequest() -> ASAuthorizationAppleIDRequest { ASAuthorizationAppleIDRequest(provider: self) }
  public func credentialState(forUserID userID: String) async throws -> CredentialState { userID == simulatedUser ? .authorized : .notFound }
  public func getCredentialState(forUserID userID: String, completion: @escaping @Sendable (CredentialState, (any Error)?) -> Void) { DispatchQueue.global().async { completion(userID == simulatedUser ? .authorized : .notFound, nil) } }
}

// MARK: Passwords and passkeys, of which there are none

public final class ASPasswordCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable { public let user: String, password: String; public init(user: String, password: String) { self.user = user; self.password = password } }
public final class ASAuthorizationPasswordRequest: ASAuthorizationRequest, @unchecked Sendable {}
public final class ASAuthorizationPasswordProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable { public func createRequest() -> ASAuthorizationPasswordRequest { .init(provider: self) } }

public struct ASAuthorizationPublicKeyCredentialUserVerificationPreference: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let preferred = Self(rawValue: "preferred"), required = Self(rawValue: "required"), discouraged = Self(rawValue: "discouraged") }
public struct ASAuthorizationPublicKeyCredentialAttestationKind: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let none = Self(rawValue: "none"), direct = Self(rawValue: "direct"), indirect = Self(rawValue: "indirect"), enterprise = Self(rawValue: "enterprise") }
public protocol ASAuthorizationPublicKeyCredentialRegistration: ASAuthorizationCredential { var rawAttestationObject: Data? { get }; var rawClientDataJSON: Data { get }; var credentialID: Data { get } }
public protocol ASAuthorizationPublicKeyCredentialAssertion: ASAuthorizationCredential { var rawAuthenticatorData: Data! { get }; var userID: Data! { get }; var signature: Data! { get }; var rawClientDataJSON: Data { get }; var credentialID: Data { get } }
/// Nothing makes these two; they are for apps that ask what they got.
public final class ASAuthorizationPlatformPublicKeyCredentialRegistration: NSObject, ASAuthorizationPublicKeyCredentialRegistration, @unchecked Sendable { public let rawAttestationObject: Data?, rawClientDataJSON: Data, credentialID: Data; private override init() { rawAttestationObject = nil; rawClientDataJSON = Data(); credentialID = Data() } }
public final class ASAuthorizationPlatformPublicKeyCredentialAssertion: NSObject, ASAuthorizationPublicKeyCredentialAssertion, @unchecked Sendable { public let rawAuthenticatorData: Data!, userID: Data!, signature: Data!, rawClientDataJSON: Data, credentialID: Data; private override init() { rawAuthenticatorData = nil; userID = nil; signature = nil; rawClientDataJSON = Data(); credentialID = Data() } }
public final class ASAuthorizationPlatformPublicKeyCredentialDescriptor: NSObject, @unchecked Sendable { public var credentialID: Data; public init(credentialID: Data) { self.credentialID = credentialID } }
public final class ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest: ASAuthorizationRequest, @unchecked Sendable {
  public var challenge: Data, name: String, userID: Data, displayName: String?, relyingPartyIdentifier: String, userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, attestationPreference = ASAuthorizationPublicKeyCredentialAttestationKind.none, excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]?
  init(_ provider: ASAuthorizationPlatformPublicKeyCredentialProvider, _ challenge: Data, _ name: String, _ userID: Data) { self.challenge = challenge; self.name = name; self.userID = userID; relyingPartyIdentifier = provider.relyingPartyIdentifier; super.init(provider: provider) }
}
public final class ASAuthorizationPlatformPublicKeyCredentialAssertionRequest: ASAuthorizationRequest, @unchecked Sendable {
  public var challenge: Data, relyingPartyIdentifier: String, allowedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor] = [], userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred
  init(_ provider: ASAuthorizationPlatformPublicKeyCredentialProvider, _ challenge: Data) { self.challenge = challenge; relyingPartyIdentifier = provider.relyingPartyIdentifier; super.init(provider: provider) }
}
public final class ASAuthorizationPlatformPublicKeyCredentialProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
  public let relyingPartyIdentifier: String
  public init(relyingPartyIdentifier: String) { self.relyingPartyIdentifier = relyingPartyIdentifier }
  public func createCredentialRegistrationRequest(challenge: Data, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { .init(self, challenge, name, userID) }
  public func createCredentialAssertionRequest(challenge: Data) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { .init(self, challenge) }
}

// MARK: The controller

@MainActor @preconcurrency public protocol ASAuthorizationControllerDelegate: AnyObject {
  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization)
  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error)
}
extension ASAuthorizationControllerDelegate {
  public func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {}
  public func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {}
}
@MainActor @preconcurrency public protocol ASAuthorizationControllerPresentationContextProviding: AnyObject { func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor }

@MainActor @preconcurrency open class ASAuthorizationController: NSObject {
  public struct RequestOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let preferImmediatelyAvailableCredentials = Self(rawValue: 1) }
  public let authorizationRequests: [ASAuthorizationRequest]
  open weak var delegate: (any ASAuthorizationControllerDelegate)?
  open weak var presentationContextProvider: (any ASAuthorizationControllerPresentationContextProviding)?
  /// iOS keeps a controller until its answer has come.
  private static var running: [ASAuthorizationController] = []
  public init(authorizationRequests: [ASAuthorizationRequest]) { self.authorizationRequests = authorizationRequests; super.init() }
  open func performRequests() { performRequests(options: []) }
  open func performRequests(options: RequestOptions) {
    guard !Self.running.contains(where: { $0 === self }) else { return }
    Self.running.append(self)
    DispatchQueue.main.async { MainActor.assumeIsolated { self.end(Self.answer(self.authorizationRequests)) } }
  }
  /// Waits for a passkey in the keyboard's suggestions. Nobody picks one, so nothing happens until cancel().
  open func performAutoFillAssistedRequests() { if !Self.running.contains(where: { $0 === self }) { Self.running.append(self) } }
  open func cancel() { end(.failure(ASAuthorizationError(.canceled))) }
  private func end(_ result: Result<ASAuthorization, any Error>) {
    guard let index = Self.running.firstIndex(where: { $0 === self }) else { return }
    Self.running.remove(at: index)
    switch result {
    case .success(let authorization): delegate?.authorizationController(controller: self, didCompleteWithAuthorization: authorization)
    case .failure(let error): delegate?.authorizationController(controller: self, didCompleteWithError: error)
    }
  }
  public static func answer(_ requests: [ASAuthorizationRequest]) -> Result<ASAuthorization, any Error> {
    guard let simulatedUser, let request = requests.lazy.compactMap({ $0 as? ASAuthorizationAppleIDRequest }).first else { return .failure(ASAuthorizationError(.canceled)) }
    return .success(ASAuthorization(request.provider, ASAuthorizationAppleIDCredential(request, simulatedUser)))
  }
}
