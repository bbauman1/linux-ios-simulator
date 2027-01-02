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
        // Measured on iOS 18.0 and 27.2. The space of one letter height before the text is where Apple's logo belongs, which isn't ours to draw.
        Text(verbatim: "\u{2003}" + label.title).font(.system(size: space.size.height * 0.38, weight: .medium)).lineLimit(1).minimumScaleFactor(0.4)
          .foregroundStyle(style == .black ? Color.white : Color.black).padding(.horizontal, 12).accessibilityLabel(label.title)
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
  @MainActor public func authenticate(using url: URL, callbackURLScheme: String, preferredBrowserSession: BrowserSession? = nil) async throws -> URL {
    try await authenticate(using: url, callback: .customScheme(callbackURLScheme), preferredBrowserSession: preferredBrowserSession, additionalHeaderFields: [:])
  }
  @MainActor public func authenticate(using url: URL, callback: ASWebAuthenticationSession.Callback, preferredBrowserSession: BrowserSession? = nil, additionalHeaderFields: [String: String]) async throws -> URL {
    let window = KeyWindow()
    nonisolated(unsafe) var session: ASWebAuthenticationSession?
    return try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { done in
        let s = ASWebAuthenticationSession(url: url, callback: callback) { [window] url, error in _ = window; if let url { done.resume(returning: url) } else { done.resume(throwing: error ?? ASWebAuthenticationSessionError(.canceledLogin)) } }
        s.prefersEphemeralWebBrowserSession = preferredBrowserSession == .ephemeral
        s.additionalHeaderFields = additionalHeaderFields.isEmpty ? nil : additionalHeaderFields
        s.presentationContextProvider = window
        session = s
        if !s.start() { done.resume(throwing: ASWebAuthenticationSessionError(.presentationContextInvalid)) }
      }
    } onCancel: { DispatchQueue.main.async { session?.cancel() } }
  }
}
private final class KeyWindow: NSObject, ASWebAuthenticationPresentationContextProviding {
  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    let all = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
    return all.first(where: \.isKeyWindow) ?? all.first ?? UIWindow()
  }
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
extension EnvironmentValues {
  /// For moving passwords between apps. Each of them answers that this isn't possible here.
  public var credentialExportManager: ASCredentialExportManager { .init() }
  public var credentialImportManager: ASCredentialImportManager { .init() }
}
