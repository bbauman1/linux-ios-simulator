import Foundation
import FoundationAdditions
@_exported import UIKit

// Signing in. There is no account here, so every request ends as if the person had closed the sheet.
// SIM_PASSKEYS=1 makes and uses passkeys (Passkeys.swift). SIM_APPLE_ID=<user identifier> lets Sign in with Apple succeed instead, with a made-up name and address.

public typealias ASPresentationAnchor = UIWindow
let simulatedUser = ProcessInfo.processInfo.environment["SIM_APPLE_ID"].flatMap { $0.isEmpty ? nil : $0 }

public let ASAuthorizationErrorDomain = "com.apple.AuthenticationServices.AuthorizationError"
public struct ASAuthorizationError: CustomNSError, Hashable, @unchecked Sendable {
  public enum Code: Int, Sendable {
    case unknown = 1000, canceled, invalidResponse, notHandled, failed, notInteractive, matchedExcludedCredential, credentialImport, credentialExport, preferSignInWithApple, deviceNotConfiguredForPasskeyCreation
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? ASAuthorizationError)?.code == code }
  }
  public let code: Code
  private let info: [String: Any]
  public init(_ code: Code) { self.init(code, userInfo: [:]) }
  public init(_ code: Code, userInfo: [String: Any]) { self.code = code; info = userInfo }
  public var errorUserInfo: [String: Any] { info }
  public static func == (a: Self, b: Self) -> Bool { a.code == b.code }
  public func hash(into h: inout Hasher) { h.combine(code) }
  public static var errorDomain: String { ASAuthorizationErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let unknown = Code.unknown, canceled = Code.canceled, invalidResponse = Code.invalidResponse, notHandled = Code.notHandled, failed = Code.failed, notInteractive = Code.notInteractive, matchedExcludedCredential = Code.matchedExcludedCredential
}

/*@objc(ASAuthorizationProvider)*/ public protocol ASAuthorizationProvider: AnyObject {}
/*@objc(ASAuthorizationCredential)*/ public protocol ASAuthorizationCredential: AnyObject {}
/*@objc(ASAuthorization)*/ public final class ASAuthorization: NSObject, @unchecked Sendable {
  public struct Scope: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let fullName = Self("full_name"), email = Self("email") }
  public struct OpenIDOperation: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let operationImplicit = Self("implicit"), operationLogin = Self("login"), operationRefresh = Self("refresh"), operationLogout = Self("logout") }
  /*@objc*/ public let provider: any ASAuthorizationProvider
  /*@objc*/ public let credential: any ASAuthorizationCredential
  init(_ provider: any ASAuthorizationProvider, _ credential: any ASAuthorizationCredential) { self.provider = provider; self.credential = credential }
}
/*@objc(ASAuthorizationRequest)*/ open class ASAuthorizationRequest: NSObject, @unchecked Sendable {
  /*@objc*/ public let provider: any ASAuthorizationProvider
  init(provider: any ASAuthorizationProvider) { self.provider = provider }
}
/*@objc(ASAuthorizationOpenIDRequest)*/ open class ASAuthorizationOpenIDRequest: ASAuthorizationRequest, @unchecked Sendable {
  open var requestedScopes: [ASAuthorization.Scope]?, state: String?, nonce: String?, requestedOperation = ASAuthorization.OpenIDOperation.operationImplicit
}

// MARK: Sign in with Apple

/*@objc(ASAuthorizationAppleIDRequest)*/ public final class ASAuthorizationAppleIDRequest: ASAuthorizationOpenIDRequest, @unchecked Sendable { public var user: String? }
public enum ASUserDetectionStatus: Int, Sendable { case unsupported, unknown, likelyReal }
public enum ASUserAgeRange: Int, Sendable { case unknown, child, notChild }
/*@objc(ASAuthorizationAppleIDCredential)*/ public final class ASAuthorizationAppleIDCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable {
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
/*@objc(ASAuthorizationAppleIDProvider)*/ public final class ASAuthorizationAppleIDProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
  public enum CredentialState: Int, Sendable { case revoked, authorized, notFound, transferred }
  public static let credentialRevokedNotification = NSNotification.Name("ASAuthorizationAppleIDCredentialRevokedNotification")
  /*@objc*/ public func createRequest() -> ASAuthorizationAppleIDRequest { ASAuthorizationAppleIDRequest(provider: self) }
  public func credentialState(forUserID userID: String) async throws -> CredentialState { userID == simulatedUser ? .authorized : .notFound }
  @preconcurrency public func getCredentialState(forUserID userID: String, completion: @escaping @Sendable (CredentialState, (any Error)?) -> Void) { DispatchQueue.global().async { completion(userID == simulatedUser ? .authorized : .notFound, nil) } }
}

// MARK: Passwords, of which there are none

public final class ASPasswordCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable { public let user: String, password: String; public init(user: String, password: String) { self.user = user; self.password = password } }
public final class ASAuthorizationPasswordRequest: ASAuthorizationRequest, @unchecked Sendable {}
public final class ASAuthorizationPasswordProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable { public func createRequest() -> ASAuthorizationPasswordRequest { .init(provider: self) } }

public struct ASAuthorizationPublicKeyCredentialUserVerificationPreference: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let preferred = Self(rawValue: "preferred"), required = Self(rawValue: "required"), discouraged = Self(rawValue: "discouraged") }
public struct ASAuthorizationPublicKeyCredentialAttestationKind: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let none = Self(rawValue: "none"), direct = Self(rawValue: "direct"), indirect = Self(rawValue: "indirect"), enterprise = Self(rawValue: "enterprise") }

// MARK: The controller

#if SIM_OBJC_RUNTIME
@objc(ASAuthorizationControllerDelegate) @MainActor @preconcurrency public protocol ASAuthorizationControllerDelegate: NSObjectProtocol {
  @objc(authorizationController:didCompleteWithAuthorization:) optional func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization)
  @objc(authorizationController:didCompleteWithError:) optional func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error)
}
#else
@MainActor @preconcurrency public protocol ASAuthorizationControllerDelegate: AnyObject {
  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization)
  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error)
}
extension ASAuthorizationControllerDelegate {
  public func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {}
  public func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {}
}
#endif
/*@objc(ASAuthorizationControllerPresentationContextProviding)*/ @MainActor @preconcurrency public protocol ASAuthorizationControllerPresentationContextProviding: AnyObject { /*@objc(presentationAnchorForAuthorizationController:)*/ func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor }

/*@objc(ASAuthorizationController)*/ @MainActor @preconcurrency open class ASAuthorizationController: NSObject {
  public struct RequestOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let preferImmediatelyAvailableCredentials = Self(rawValue: 1) }
  /*@objc*/ public let authorizationRequests: [ASAuthorizationRequest]
  /*@objc*/ open weak var delegate: (any ASAuthorizationControllerDelegate)?
  /*@objc*/ open weak var presentationContextProvider: (any ASAuthorizationControllerPresentationContextProviding)?
  /// iOS keeps a controller until its answer has come.
  private static var running: [ASAuthorizationController] = []
  /*@objc*/ public init(authorizationRequests: [ASAuthorizationRequest]) { self.authorizationRequests = authorizationRequests; super.init() }
  /*@objc*/ open func performRequests() { performRequests(options: []) }
  open func performRequests(options: RequestOptions) {
    guard !Self.running.contains(where: { $0 === self }) else { return }
    Self.running.append(self)
    DispatchQueue.main.async { MainActor.assumeIsolated { self.end(Self.answer(self.authorizationRequests)) } }
  }
  /// Waits for a passkey in the keyboard's suggestions. Nobody picks one, so nothing happens until cancel().
  open func performAutoFillAssistedRequests() { if !Self.running.contains(where: { $0 === self }) { Self.running.append(self) } }
  /*@objc*/ open func cancel() { end(.failure(ASAuthorizationError(.canceled))) }
  private func end(_ result: Result<ASAuthorization, any Error>) {
    guard let index = Self.running.firstIndex(where: { $0 === self }) else { return }
    Self.running.remove(at: index)
    switch result {
    #if SIM_OBJC_RUNTIME
    case .success(let authorization): delegate?.authorizationController?(controller: self, didCompleteWithAuthorization: authorization)
    case .failure(let error): delegate?.authorizationController?(controller: self, didCompleteWithError: error)
    #else
    case .success(let authorization): delegate?.authorizationController(controller: self, didCompleteWithAuthorization: authorization)
    case .failure(let error): delegate?.authorizationController(controller: self, didCompleteWithError: error)
    #endif
    }
  }
  public static func answer(_ requests: [ASAuthorizationRequest]) -> Result<ASAuthorization, any Error> {
    var problem = ASAuthorizationError(.canceled) as any Error
    for request in requests {
      do {
        switch request {
        case let request as ASAuthorizationAppleIDRequest: if let simulatedUser { return .success(ASAuthorization(request.provider, ASAuthorizationAppleIDCredential(request, simulatedUser))) }
        case let request as ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest where PasskeyStore.isOn: return .success(ASAuthorization(request.provider, try PasskeyStore.shared.register(request)))
        case let request as ASAuthorizationPlatformPublicKeyCredentialAssertionRequest where PasskeyStore.isOn: return .success(ASAuthorization(request.provider, try PasskeyStore.shared.sign(request)))
        case let request as ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest where PasskeyStore.isOn: return .success(ASAuthorization(request.provider, try PasskeyStore.shared.createAccount(request)))
        default: break
        }
      } catch { problem = error }
    }
    for request in requests {
      switch request {
      case is ASAuthorizationAppleIDRequest: simulatorHint("SIM_APPLE_ID", "Sign in with Apple was cancelled, because no account is set. Start the app with SIM_APPLE_ID=<user identifier> to sign in.")
      case is ASAuthorizationPasswordRequest: simulatorHint("passwords", "The app asked for a saved password. There are none here, so the request was cancelled.")
      default: if !PasskeyStore.isOn { simulatorHint("SIM_PASSKEYS", "The request for a passkey was cancelled. Start the app with SIM_PASSKEYS=1 to create and use passkeys.") }
      }
    }
    return .failure(problem)
  }
}
