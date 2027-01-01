import Foundation
@_exported import UIKit
import FoundationNetworking
import WebKit
// Safari's page inside an app: a web view between Safari's bars. Without a browser on the computer, the web view says so.

#if SIM_OBJC_RUNTIME  // Stock Swift has no optional methods on Linux, so there each has a default.
@objc(SFSafariViewControllerDelegate) @MainActor @preconcurrency public protocol SFSafariViewControllerDelegate: NSObjectProtocol {
  @objc optional func safariViewControllerDidFinish(_ controller: SFSafariViewController)
  @objc optional func safariViewController(_ controller: SFSafariViewController, didCompleteInitialLoad didLoadSuccessfully: Bool)
  @objc optional func safariViewController(_ controller: SFSafariViewController, initialLoadDidRedirectTo URL: URL)
  @objc(safariViewController:activityItemsForURL:title:) optional func safariViewController(_ controller: SFSafariViewController, activityItemsFor URL: URL, title: String?) -> [UIActivity]
  @objc(safariViewController:excludedActivityTypesForURL:title:) optional func safariViewController(_ controller: SFSafariViewController, excludedActivityTypesFor URL: URL, title: String?) -> [UIActivity.ActivityType]
  @objc optional func safariViewControllerWillOpenInBrowser(_ controller: SFSafariViewController)
}
extension SFSafariViewControllerDelegate {
  func _finished(_ page: SFSafariViewController) { safariViewControllerDidFinish?(page) }
  func _loaded(_ page: SFSafariViewController, _ ok: Bool) { safariViewController?(page, didCompleteInitialLoad: ok) }
  func _redirected(_ page: SFSafariViewController, _ url: URL) { safariViewController?(page, initialLoadDidRedirectTo: url) }
  func _activities(_ page: SFSafariViewController, _ url: URL, _ title: String?) -> [UIActivity] { safariViewController?(page, activityItemsFor: url, title: title) ?? [] }
  func _excluded(_ page: SFSafariViewController, _ url: URL, _ title: String?) -> [UIActivity.ActivityType] { safariViewController?(page, excludedActivityTypesFor: url, title: title) ?? [] }
  func _opensBrowser(_ page: SFSafariViewController) { safariViewControllerWillOpenInBrowser?(page) }
}
#else
@MainActor @preconcurrency public protocol SFSafariViewControllerDelegate: NSObjectProtocol {
  func safariViewControllerDidFinish(_ controller: SFSafariViewController)
  func safariViewController(_ controller: SFSafariViewController, didCompleteInitialLoad didLoadSuccessfully: Bool)
  func safariViewController(_ controller: SFSafariViewController, initialLoadDidRedirectTo URL: URL)
  func safariViewController(_ controller: SFSafariViewController, activityItemsFor URL: URL, title: String?) -> [UIActivity]
  func safariViewController(_ controller: SFSafariViewController, excludedActivityTypesFor URL: URL, title: String?) -> [UIActivity.ActivityType]
  func safariViewControllerWillOpenInBrowser(_ controller: SFSafariViewController)
}
extension SFSafariViewControllerDelegate {
  public func safariViewControllerDidFinish(_ controller: SFSafariViewController) {}
  public func safariViewController(_ controller: SFSafariViewController, didCompleteInitialLoad didLoadSuccessfully: Bool) {}
  public func safariViewController(_ controller: SFSafariViewController, initialLoadDidRedirectTo URL: URL) {}
  public func safariViewController(_ controller: SFSafariViewController, activityItemsFor URL: URL, title: String?) -> [UIActivity] { [] }
  public func safariViewController(_ controller: SFSafariViewController, excludedActivityTypesFor URL: URL, title: String?) -> [UIActivity.ActivityType] { [] }
  public func safariViewControllerWillOpenInBrowser(_ controller: SFSafariViewController) {}
}
extension SFSafariViewControllerDelegate {
  func _finished(_ page: SFSafariViewController) { safariViewControllerDidFinish(page) }
  func _loaded(_ page: SFSafariViewController, _ ok: Bool) { safariViewController(page, didCompleteInitialLoad: ok) }
  func _redirected(_ page: SFSafariViewController, _ url: URL) { safariViewController(page, initialLoadDidRedirectTo: url) }
  func _activities(_ page: SFSafariViewController, _ url: URL, _ title: String?) -> [UIActivity] { safariViewController(page, activityItemsFor: url, title: title) }
  func _excluded(_ page: SFSafariViewController, _ url: URL, _ title: String?) -> [UIActivity.ActivityType] { safariViewController(page, excludedActivityTypesFor: url, title: title) }
  func _opensBrowser(_ page: SFSafariViewController) { safariViewControllerWillOpenInBrowser(page) }
}
#endif

/*@objc(SFSafariViewController)*/ /*@objcMembers*/ @preconcurrency @MainActor open class SFSafariViewController: UIViewController {
  /*@objc(SFSafariViewControllerConfiguration)*/ /*@objcMembers*/ public final class Configuration: NSObject, NSCopying, @unchecked Sendable {
    public var entersReaderIfAvailable = false, barCollapsingEnabled = true
    public var activityButton: ActivityButton?
    public func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(); c.entersReaderIfAvailable = entersReaderIfAvailable; c.barCollapsingEnabled = barCollapsingEnabled; c.activityButton = activityButton; return c }
  }
  /*@objc(SFSafariViewControllerActivityButton)*/ /*@objcMembers*/ public final class ActivityButton: NSObject, @unchecked Sendable {
    public let templateImage: UIImage?, extensionIdentifier: String?
    public init(templateImage: UIImage, extensionIdentifier: String) { self.templateImage = templateImage; self.extensionIdentifier = extensionIdentifier }
  }
  /*@objc(SFSafariViewControllerPrewarmingToken)*/ /*@objcMembers*/ public final class PrewarmingToken: NSObject, @unchecked Sendable { public func invalidate() {} }
  /*@objc(SFSafariViewControllerDataStore)*/ /*@objcMembers*/ public final class DataStore: NSObject, @unchecked Sendable {
    public static let `default` = DataStore()
    public func clearWebsiteData(completionHandler: (() -> Void)? = nil) { completionHandler?() }
    /*@nonobjc*/ public func clearWebsiteData() async {}
  }
  public enum DismissButtonStyle: Int, Sendable { case done, close, cancel }

  open weak var delegate: (any SFSafariViewControllerDelegate)?
  public let configuration: Configuration
  open var preferredBarTintColor: UIColor? { didSet { color() } }
  open var preferredControlTintColor: UIColor? { didSet { color() } }
  open var dismissButtonStyle = DismissButtonStyle.done { didSet { if isViewLoaded { fill() } } }
  private let url: URL
  private let bar = UINavigationBar(), item = UINavigationItem(), tools = UIToolbar(), web = WKWebView(), listener = Listener()
  private let back = UIBarButtonItem(image: UIImage(systemName: "chevron.backward"), style: .plain, target: nil, action: nil), forward = UIBarButtonItem(image: UIImage(systemName: "chevron.forward"), style: .plain, target: nil, action: nil)
  private var watches: [NSKeyValueObservation] = []
  private final class Listener: NSObject, WKNavigationDelegate, WKUIDelegate {
    weak var page: SFSafariViewController?
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) { if let page, !page.hasLoaded, let u = webView.url { page.delegate?._redirected(page, u) } }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { page?.loaded(true) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { page?.loaded(false) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) { page?.loaded(false) }
    // Links to a new window open in the same page, and those for other apps leave this one
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { webView.load(navigationAction.request); return nil }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor (WKNavigationActionPolicy) -> Void) {
      let u = navigationAction.request.url, isWeb = ["http", "https", "about", "data", "blob"].contains(u?.scheme?.lowercased() ?? "about")
      if !isWeb, let u { UIApplication.shared.open(u) }
      decisionHandler(isWeb ? .allow : .cancel)
    }
  }

  /*@objc(initWithURL:configuration:)*/ public init(url: URL, configuration: Configuration) {
    // Apple's stops the app here too
    let refusal = "The specified URL has an unsupported scheme. Only HTTP and HTTPS URLs are supported."
#if SIM_OBJC_RUNTIME // Objective-C code can catch it
    if !["http", "https"].contains(url.scheme?.lowercased()) { NSException(name: .invalidArgumentException, reason: refusal, userInfo: nil).raise() }
#else
    precondition(["http", "https"].contains(url.scheme?.lowercased()), refusal)
#endif
    self.url = url
    self.configuration = configuration
    super.init(nibName: nil, bundle: nil)
    modalPresentationStyle = .fullScreen
  }
  /*@objc(initWithURL:)*/ public convenience init(url: URL) { self.init(url: url, configuration: Configuration()) }
  public convenience init(url: URL, entersReaderIfAvailable: Bool) {
    let c = Configuration(); c.entersReaderIfAvailable = entersReaderIfAvailable
    self.init(url: url, configuration: c)
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  @discardableResult public static func prewarmConnections(to URLs: [URL]) -> PrewarmingToken { PrewarmingToken() }

  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    bar.items = [item]
    listener.page = self; web.navigationDelegate = listener; web.uiDelegate = listener
    web.allowsBackForwardNavigationGestures = true
    let guide = view.safeAreaLayoutGuide
    for v in [web, bar, tools] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(v) }
    NSLayoutConstraint.activate([
      bar.topAnchor.constraint(equalTo: guide.topAnchor), bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      tools.bottomAnchor.constraint(equalTo: guide.bottomAnchor), tools.leadingAnchor.constraint(equalTo: view.leadingAnchor), tools.trailingAnchor.constraint(equalTo: view.trailingAnchor),
web.topAnchor.constraint(equalTo: bar.bottomAnchor), web.bottomAnchor.constraint(equalTo: tools.topAnchor), web.leadingAnchor.constraint(equalTo: view.leadingAnchor), web.trailingAnchor.constraint(equalTo: view.trailingAnchor),
    ])
    let share = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), style: .plain, target: self, action: #selector(share))
    let browser = UIBarButtonItem(image: UIImage(systemName: "safari"), style: .plain, target: self, action: #selector(openInBrowser))
    share.accessibilityLabel = "Share"; browser.accessibilityLabel = "Open in Safari"; back.accessibilityLabel = "Back"; forward.accessibilityLabel = "Forward"
    back.target = self; back.action = #selector(goBack); forward.target = self; forward.action = #selector(goForward)
    back.isEnabled = false; forward.isEnabled = false
    watches = [
      web.observe(\.canGoBack) { [weak self] w, _ in MainActor.assumeIsolated { self?.back.isEnabled = w.canGoBack } },
      web.observe(\.canGoForward) { [weak self] w, _ in MainActor.assumeIsolated { self?.forward.isEnabled = w.canGoForward } },
      web.observe(\.url) { [weak self] _, _ in MainActor.assumeIsolated { self?.fillTitle() } },
    ]
    tools.items = [back, .flexibleSpace(), forward, .flexibleSpace(), share, .flexibleSpace(), browser]
    fill(); color()
  }
  private func fill() {
    fillTitle()
    let again = UIBarButtonItem(barButtonSystemItem: .refresh, target: self, action: #selector(reload)); again.accessibilityLabel = "Reload"
    item.rightBarButtonItem = again
    item.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: dismissButtonStyle == .done ? .done : dismissButtonStyle == .close ? .close : .cancel, target: self, action: #selector(finish))
  }
  private var current: URL { web.url ?? url }
  private func fillTitle() { item.title = current.host.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 } }
  private func color() {
    guard isViewLoaded else { return }
    bar.barTintColor = preferredBarTintColor; tools.barTintColor = preferredBarTintColor
    bar.tintColor = preferredControlTintColor; tools.tintColor = preferredControlTintColor
  }
  private var hasStarted = false, hasLoaded = false
  open override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !hasStarted else { return }
    hasStarted = true
    web.load(URLRequest(url: url))
  }
  private func loaded(_ ok: Bool) {
    guard !hasLoaded else { return }
    hasLoaded = true
    delegate?._loaded(self, ok)
  }
  @objc private func finish() {
    let delegate = delegate
    if let nav = navigationController, nav.viewControllers.first !== self { nav.popViewController(animated: true) } else { dismiss(animated: true) }
    delegate?._finished(self)
  }
  @objc private func openInBrowser() { delegate?._opensBrowser(self); UIApplication.shared.open(current) }
  @objc private func goBack() { web.goBack() }
  @objc private func goForward() { web.goForward() }
  @objc private func reload() { web.reload() }
  @objc private func share() {
    let sheet = UIActivityViewController(activityItems: [current], applicationActivities: delegate?._activities(self, current, web.title))
    sheet.excludedActivityTypes = delegate?._excluded(self, current, web.title)
    present(sheet, animated: true)
  }
}

// MARK: Reading List and content blockers

public let SSReadingListErrorDomain = "SSReadingListErrorDomain"
public struct SSReadingListError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case urlSchemeNotAllowed = 1 }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { SSReadingListErrorDomain }
  public var errorCode: Int { code.rawValue }
}
/// Pages are accepted and then forgotten, as there is no Safari to read them in.
/*@objc(SSReadingList)*/ public final class SSReadingList: NSObject, @unchecked Sendable {
  private static let shared = SSReadingList()
  public class func `default`() -> SSReadingList? { shared }
  public class func supportsURL(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased()) }
  public func addItem(with url: URL, title: String?, previewText: String?) throws { if !Self.supportsURL(url) { throw SSReadingListError(.urlSchemeNotAllowed) } }
}

/*@objc(SFContentBlockerState)*/ public final class SFContentBlockerState: NSObject, @unchecked Sendable {
  public let isEnabled: Bool
  init(isEnabled: Bool) { self.isEnabled = isEnabled }
}
/// Content blockers can be reloaded, but nobody has turned them on in Settings.
/*@objc(SFContentBlockerManager)*/ public final class SFContentBlockerManager: NSObject, @unchecked Sendable {
  @preconcurrency public class func reloadContentBlocker(withIdentifier identifier: String, completionHandler: (@Sendable (Error?) -> Void)? = nil) { DispatchQueue.main.async { completionHandler?(nil) } }
  public class func reloadContentBlocker(withIdentifier identifier: String) async throws {}
  @preconcurrency public class func getStateOfContentBlocker(withIdentifier identifier: String, completionHandler: @escaping @Sendable (SFContentBlockerState?, Error?) -> Void) { DispatchQueue.main.async { completionHandler(SFContentBlockerState(isEnabled: false), nil) } }
  public class func stateOfContentBlocker(withIdentifier identifier: String) async throws -> SFContentBlockerState { SFContentBlockerState(isEnabled: false) }
}

// MARK: Signing in, before AuthenticationServices

public let SFAuthenticationErrorDomain = "com.apple.SafariServices.Authentication"
public struct SFAuthenticationError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case canceledLogin = 1
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? SFAuthenticationError)?.code == code }
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { SFAuthenticationErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let canceledLogin = Code.canceledLogin
}
/*@objc(SFAuthenticationSession)*/ public final class SFAuthenticationSession: NSObject, @unchecked Sendable {
  public typealias CompletionHandler = (URL?, Error?) -> Void
  private var done: CompletionHandler?
  /*@objc(initWithURL:callbackURLScheme:completionHandler:)*/ public init(url: URL, callbackURLScheme: String?, completionHandler: @escaping CompletionHandler) { done = completionHandler }
  /// Ends as if the person had closed the page.
  /*@objc*/ @discardableResult public func start() -> Bool { DispatchQueue.main.async { self.cancel() }; return true }
  /*@objc*/ public func cancel() { let d = done; done = nil; d?(nil, SFAuthenticationError(.canceledLogin)) }
}
