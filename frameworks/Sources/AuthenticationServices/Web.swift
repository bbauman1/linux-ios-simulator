import Foundation
import FoundationNetworking
import UIKit
import WebKit

// Signing in on a web page: iOS asks first, then shows the page in a sheet until it goes to the address that the app waits for.
// Without a browser on the computer, a session ends as cancelled.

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
/*@objc*/ @MainActor @preconcurrency public protocol ASWebAuthenticationPresentationContextProviding: AnyObject { /*@objc(presentationAnchorForWebAuthenticationSession:)*/ func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor }
/*@objc(ASWebAuthenticationSession)*/ @preconcurrency open class ASWebAuthenticationSession: NSObject, @unchecked Sendable {
  public typealias CompletionHandler = (URL?, (any Error)?) -> Void
  /*@objc(ASWebAuthenticationSessionCallback)*/ public final class Callback: NSObject, @unchecked Sendable {
    let matches: (URL) -> Bool
    init(_ matches: @escaping (URL) -> Bool) { self.matches = matches }
    /*@objc(callbackWithCustomScheme:)*/ public static func customScheme(_ customScheme: String) -> Callback { .init { $0.scheme?.lowercased() == customScheme.lowercased() } }
    /*@objc(callbackWithHTTPSHost:path:)*/ public static func https(host: String, path: String) -> Callback { .init { $0.scheme == "https" && $0.host == host && $0.path == path } }
    /*@objc(matchesURL:)*/ public func matchesURL(_ url: URL) -> Bool { matches(url) }
  }
  private var done: CompletionHandler?
  private var hasStarted = false
  private let url: URL, callback: Callback
  /// What iOS shows for it, as long as it does
  private var shown: UIViewController?
  /*@objc*/ open weak var presentationContextProvider: (any ASWebAuthenticationPresentationContextProviding)?
  /*@objc*/ open var prefersEphemeralWebBrowserSession = false
  /*@objc*/ open var additionalHeaderFields: [String: String]?
  /*@objc*/ open var canStart: Bool { !hasStarted && done != nil }
  /*@objc(initWithURL:callbackURLScheme:completionHandler:)*/ public init(url: URL, callbackURLScheme: String?, completionHandler: @escaping CompletionHandler) {
    (self.url, callback, done) = (url, callbackURLScheme.map { .customScheme($0) } ?? .init { !["http", "https", "about", "data", "blob"].contains($0.scheme?.lowercased() ?? "about") }, completionHandler)
  }
  /*@objc(initWithURL:callback:completionHandler:)*/ public init(url: URL, callback: Callback, completionHandler: @escaping CompletionHandler) { (self.url, self.callback, done) = (url, callback, completionHandler) }
  /*@objc*/ @discardableResult open func start() -> Bool {
    guard canStart else { return false }
    // Apple's stops the app here too
    precondition(["http", "https"].contains(url.scheme?.lowercased()), "The provided scheme is not valid. A scheme should not include special characters such as \":\" or \"/\".")
    hasStarted = true
    DispatchQueue.main.async { MainActor.assumeIsolated { self.show() } }
    return true
  }
  /*@objc*/ open func cancel() { if hasStarted { DispatchQueue.main.async { MainActor.assumeIsolated { self.end(nil, .canceledLogin) } } } else { done = nil } }

  @MainActor private func show() {
    guard done != nil else { return }
    guard let provider = presentationContextProvider else { end(nil, .presentationContextNotProvided); return }
    guard var top = provider.presentationAnchor(for: self).rootViewController, top.view.window != nil else { end(nil, .presentationContextInvalid); return }
    guard WKWebView._canShowPages else { end(nil, .canceledLogin); return }
    while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
    if prefersEphemeralWebBrowserSession { showPage(on: top); return }
    let info = Bundle.main.infoDictionary, app = info?["CFBundleDisplayName"] as? String ?? info?["CFBundleName"] as? String ?? "App", host = url.host ?? ""
    let question = UIAlertController(title: "“\(app)” Wants to Use “\(host.hasPrefix("www.") ? String(host.dropFirst(4)) : host)” to Sign In", message: "This allows the app and website to share information about you.", preferredStyle: .alert)
    question.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in self.shown = nil; self.end(nil, .canceledLogin) })
    let go = UIAlertAction(title: "Continue", style: .default) { _ in self.shown = nil; self.showPage(on: top) }
    question.addAction(go); question.preferredAction = go
    shown = question
    top.present(question, animated: true)
  }
  @MainActor private func showPage(on top: UIViewController) {
    guard done != nil else { return }
    var request = URLRequest(url: url)
    for (k, v) in additionalHeaderFields ?? [:] { request.setValue(v, forHTTPHeaderField: k) }
    let page = SignInPage(request, isPrivate: prefersEphemeralWebBrowserSession, matches: callback.matchesURL) { [self] url in
      end(url, .canceledLogin)
    }
    let bars = UINavigationController(rootViewController: page)
    bars.presentationController?.delegate = page
    shown = bars
    top.present(bars, animated: true)
  }
  @MainActor private func end(_ url: URL?, _ code: ASWebAuthenticationSessionError.Code) {
    guard let handler = done else { return }
    done = nil
    let finish = { handler(url, url == nil ? ASWebAuthenticationSessionError(code) : nil) }
    if let s = shown, s.presentingViewController != nil { shown = nil; s.dismiss(animated: true, completion: finish) } else { shown = nil; finish() }  // later, so that the app can show something itself
  }
}
/// The page between the bars. Its answer is the address that the app waits for, or nil for Cancel and for a sheet that was pulled down.
private final class SignInPage: UIViewController, WKNavigationDelegate, WKUIDelegate, UIAdaptivePresentationControllerDelegate {
  private let request: URLRequest, web: WKWebView, matches: (URL) -> Bool, answer: (URL?) -> Void
  init(_ request: URLRequest, isPrivate: Bool, matches: @escaping (URL) -> Bool, answer: @escaping (URL?) -> Void) {
    let c = WKWebViewConfiguration()
    if isPrivate { c.websiteDataStore = .nonPersistent() }
    (self.request, self.matches, self.answer, web) = (request, matches, answer, WKWebView(frame: .zero, configuration: c))
    super.init(nibName: nil, bundle: nil)
  }
  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  override func loadView() { view = web }
  override func viewDidLoad() {
    super.viewDidLoad()
    web.navigationDelegate = self; web.uiDelegate = self
    title = request.url?.host.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 }
    navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.answer(nil) })
    let again = UIBarButtonItem(systemItem: .refresh, primaryAction: UIAction { [weak self] _ in self?.web.reload() }); again.accessibilityLabel = "Reload"
    navigationItem.rightBarButtonItem = again
    web.load(request)
  }
  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
    guard let u = navigationAction.request.url, matches(u) else { decisionHandler(.allow); return }
    decisionHandler(.cancel); answer(u)
  }
  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { if let h = web.url?.host { title = h.hasPrefix("www.") ? String(h.dropFirst(4)) : h } }
  func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { webView.load(navigationAction.request); return nil }
  func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { answer(nil) }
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
  @preconcurrency public func getState(_ completion: @escaping @Sendable (ASCredentialIdentityStoreState) -> Void) { completion(.init()) }
  public func saveCredentialIdentities(_ identities: [any ASCredentialIdentity]) async throws {}
  public func replaceCredentialIdentities(_ identities: [any ASCredentialIdentity]) async throws {}
  public func removeCredentialIdentities(_ identities: [any ASCredentialIdentity]) async throws {}
  // The same for apps that know only passwords
  public func saveCredentialIdentities(_ identities: [ASPasswordCredentialIdentity]) async throws {}
  public func replaceCredentialIdentities(with identities: [ASPasswordCredentialIdentity]) async throws {}
  public func removeCredentialIdentities(_ identities: [ASPasswordCredentialIdentity]) async throws {}
  public func removeAllCredentialIdentities() async throws {}
  public typealias _Answer = @Sendable (Bool, (any Error)?) -> Void
  private func refuse(_ answer: _Answer?) { answer?(false, ASCredentialIdentityStoreError(.storeDisabled)) }
  @preconcurrency public func saveCredentialIdentities(_ identities: [any ASCredentialIdentity], completion: _Answer?) { refuse(completion) }
  @preconcurrency public func replaceCredentialIdentities(_ identities: [any ASCredentialIdentity], completion: _Answer?) { refuse(completion) }
  @preconcurrency public func removeCredentialIdentities(_ identities: [any ASCredentialIdentity], completion: _Answer?) { refuse(completion) }
  @preconcurrency public func saveCredentialIdentities(_ identities: [ASPasswordCredentialIdentity], completion: _Answer?) { refuse(completion) }
  @preconcurrency public func replaceCredentialIdentities(with identities: [ASPasswordCredentialIdentity], completion: _Answer?) { refuse(completion) }
  @preconcurrency public func removeCredentialIdentities(_ identities: [ASPasswordCredentialIdentity], completion: _Answer?) { refuse(completion) }
  @preconcurrency public func removeAllCredentialIdentities(_ completion: _Answer?) { refuse(completion) }
}
