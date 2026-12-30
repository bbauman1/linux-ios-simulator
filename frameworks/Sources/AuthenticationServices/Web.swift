import Foundation

// Signing in on a web page. There is no browser to show it, so a session ends as cancelled.

public let ASWebAuthenticationSessionErrorDomain = "com.apple.AuthenticationServices.WebAuthenticationSession"
public struct ASWebAuthenticationSessionError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case canceledLogin = 1, presentationContextNotProvided, presentationContextInvalid
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? ASWebAuthenticationSessionError)?.code == code } }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { ASWebAuthenticationSessionErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let canceledLogin = Code.canceledLogin, presentationContextNotProvided = Code.presentationContextNotProvided, presentationContextInvalid = Code.presentationContextInvalid
}
@MainActor @preconcurrency public protocol ASWebAuthenticationPresentationContextProviding: AnyObject { func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor }
@preconcurrency open class ASWebAuthenticationSession: NSObject, @unchecked Sendable {
  public typealias CompletionHandler = (URL?, (any Error)?) -> Void
  public final class Callback: NSObject, @unchecked Sendable {
    let matches: (URL) -> Bool
    init(_ matches: @escaping (URL) -> Bool) { self.matches = matches }
    public static func customScheme(_ customScheme: String) -> Callback { .init { $0.scheme?.lowercased() == customScheme.lowercased() } }
    public static func https(host: String, path: String) -> Callback { .init { $0.scheme == "https" && $0.host == host && $0.path == path } }
    public func matchesURL(_ url: URL) -> Bool { matches(url) }
  }
  private var done: CompletionHandler?
  private var hasStarted = false
  open weak var presentationContextProvider: (any ASWebAuthenticationPresentationContextProviding)?
  open var prefersEphemeralWebBrowserSession = false, additionalHeaderFields: [String: String]?
  open var canStart: Bool { !hasStarted && done != nil }
  public init(url: URL, callbackURLScheme: String?, completionHandler: @escaping CompletionHandler) { done = completionHandler }
  public init(url: URL, callback: Callback, completionHandler: @escaping CompletionHandler) { done = completionHandler }
  @discardableResult open func start() -> Bool {
    guard canStart else { return false }
    hasStarted = true
    let code: ASWebAuthenticationSessionError.Code = presentationContextProvider == nil ? .presentationContextNotProvided : .canceledLogin
    DispatchQueue.main.async { self.end(code) }
    return true
  }
  open func cancel() { if hasStarted { end(.canceledLogin) } else { done = nil } }
  private func end(_ code: ASWebAuthenticationSessionError.Code) { let handler = done; done = nil; handler?(nil, ASWebAuthenticationSessionError(code)) }
}

// MARK: Password managers

public let ASExtensionErrorDomain = "ASExtensionErrorDomain"
public struct ASExtensionError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case failed = 0, userCanceled = 1, userInteractionRequired = 100, credentialIdentityNotFound = 101, matchedExcludedCredential = 102 }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { ASExtensionErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let failed = Code.failed, userCanceled = Code.userCanceled, userInteractionRequired = Code.userInteractionRequired, credentialIdentityNotFound = Code.credentialIdentityNotFound
}
public final class ASCredentialServiceIdentifier: NSObject, @unchecked Sendable {
  public enum IdentifierType: Int, Sendable { case domain, URL, app }
  public let identifier: String, type: IdentifierType
  public init(identifier: String, type: IdentifierType) { self.identifier = identifier; self.type = type }
}
public protocol ASCredentialIdentity: AnyObject { var serviceIdentifier: ASCredentialServiceIdentifier { get }; var user: String { get }; var recordIdentifier: String? { get }; var rank: Int { get set } }
public final class ASPasswordCredentialIdentity: NSObject, ASCredentialIdentity, @unchecked Sendable {
  public let serviceIdentifier: ASCredentialServiceIdentifier, user: String, recordIdentifier: String?
  public var rank = 0
  public init(serviceIdentifier: ASCredentialServiceIdentifier, user: String, recordIdentifier: String?) { self.serviceIdentifier = serviceIdentifier; self.user = user; self.recordIdentifier = recordIdentifier }
}
public final class ASCredentialIdentityStoreState: NSObject, @unchecked Sendable { public let isEnabled = false, supportsIncrementalUpdates = false }
/// iOS offers these above the keyboard. No password manager is switched on here, so it refuses them.
public final class ASCredentialIdentityStore: NSObject, @unchecked Sendable {
  public static let shared = ASCredentialIdentityStore()
  public func state() async -> ASCredentialIdentityStoreState { .init() }
  public func getState(_ completion: @escaping @Sendable (ASCredentialIdentityStoreState) -> Void) { completion(.init()) }
  @discardableResult public func saveCredentialIdentities(_ identities: [any ASCredentialIdentity]) async throws -> Bool { false }
  @discardableResult public func replaceCredentialIdentities(_ identities: [any ASCredentialIdentity]) async throws -> Bool { false }
  @discardableResult public func removeCredentialIdentities(_ identities: [any ASCredentialIdentity]) async throws -> Bool { false }
  @discardableResult public func removeAllCredentialIdentities() async throws -> Bool { false }
  public func removeAllCredentialIdentities(_ completion: (@Sendable (Bool, (any Error)?) -> Void)?) { completion?(false, nil) }
}
