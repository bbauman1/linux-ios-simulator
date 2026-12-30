@_exported import AuthenticationServices
@_exported import SwiftUI

public struct SignInWithAppleButton: View {
  public struct Label: Hashable, Sendable { let title: String
    public static let signIn = Self(title: "Sign in with Apple"), signUp = Self(title: "Sign up with Apple"), `continue` = Self(title: "Continue with Apple") }
  public struct Style: Hashable, Sendable { let name: String
    public static let black = Self(name: "black"), white = Self(name: "white"), whiteOutline = Self(name: "whiteOutline") }
  private let label: Label, request: (ASAuthorizationAppleIDRequest) -> Void, done: (Result<ASAuthorization, any Error>) -> Void
  @Environment(\.signInWithAppleButtonStyle) private var style
  public init(_ label: Label = .signIn, onRequest: @escaping (ASAuthorizationAppleIDRequest) -> Void, onCompletion: @escaping (Result<ASAuthorization, any Error>) -> Void) { self.label = label; request = onRequest; done = onCompletion }
  public var body: some View {
    Button {
      let one = ASAuthorizationAppleIDProvider().createRequest(); request(one)
      Task { @MainActor in done(ASAuthorizationController.answer([one])) }
    } label: {
      GeometryReader { space in
        Text(label.title).font(.system(size: min(space.size.height * 0.43, 32), weight: .medium)).foregroundStyle(style == .black ? Color.white : Color.black)
          .frame(width: space.size.width, height: space.size.height)
          .background(style == .black ? Color.black : Color.white, in: RoundedRectangle(cornerRadius: 6))
          .overlay { if style == .whiteOutline { RoundedRectangle(cornerRadius: 6).stroke(Color.black, lineWidth: 1) } }
      }
      .frame(minWidth: 140, maxWidth: 375, minHeight: 30, maxHeight: 64)
    }
    .buttonStyle(.plain)
  }
}
private struct StyleKey: EnvironmentKey { static let defaultValue = SignInWithAppleButton.Style.black }
extension EnvironmentValues { var signInWithAppleButtonStyle: SignInWithAppleButton.Style { get { self[StyleKey.self] } set { self[StyleKey.self] = newValue } } }
extension View { public func signInWithAppleButtonStyle(_ style: SignInWithAppleButton.Style) -> some View { environment(\.signInWithAppleButtonStyle, style) } }

/// `@Environment(\.webAuthenticationSession)`
public struct WebAuthenticationSession: Sendable {
  public enum BrowserSession: Hashable, Sendable { case ephemeral, shared }
  @MainActor public func authenticate(using url: URL, callbackURLScheme: String, preferredBrowserSession: BrowserSession? = nil) async throws -> URL { throw ASWebAuthenticationSessionError(.canceledLogin) }
  @MainActor public func authenticate(using url: URL, callback: ASWebAuthenticationSession.Callback, preferredBrowserSession: BrowserSession? = nil, additionalHeaderFields: [String: String]) async throws -> URL { throw ASWebAuthenticationSessionError(.canceledLogin) }
}
public enum ASAuthorizationResult: @unchecked Sendable { case appleID(ASAuthorizationAppleIDCredential), password(ASPasswordCredential), passkeyAssertion(ASAuthorizationPlatformPublicKeyCredentialAssertion), passkeyRegistration(ASAuthorizationPlatformPublicKeyCredentialRegistration) }
/// `@Environment(\.authorizationController)`
public struct AuthorizationController: Sendable {
  @MainActor public func performRequests(_ requests: [ASAuthorizationRequest], options: ASAuthorizationController.RequestOptions = []) async throws -> ASAuthorizationResult {
    guard let credential = try ASAuthorizationController.answer(requests).get().credential as? ASAuthorizationAppleIDCredential else { throw ASAuthorizationError(.canceled) }
    return .appleID(credential)
  }
  @MainActor public func performRequest(_ request: ASAuthorizationRequest, options: ASAuthorizationController.RequestOptions = []) async throws -> ASAuthorizationResult { try await performRequests([request], options: options) }
}
extension EnvironmentValues {
  public var webAuthenticationSession: WebAuthenticationSession { .init() }
  public var authorizationController: AuthorizationController { .init() }
}
