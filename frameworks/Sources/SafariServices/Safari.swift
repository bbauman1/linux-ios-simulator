import Foundation
@_exported import UIKit
// Safari's page inside an app. There is no web browser here, so the page shows its address instead of its content.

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

@preconcurrency @MainActor open class SFSafariViewController: UIViewController {
  public final class Configuration: NSObject, NSCopying, @unchecked Sendable {
    public var entersReaderIfAvailable = false, barCollapsingEnabled = true
    public var activityButton: ActivityButton?
    public func copy(with zone: NSZone? = nil) -> Any { let c = Configuration(); c.entersReaderIfAvailable = entersReaderIfAvailable; c.barCollapsingEnabled = barCollapsingEnabled; c.activityButton = activityButton; return c }
  }
  public final class ActivityButton: NSObject, @unchecked Sendable {
    public let templateImage: UIImage?, extensionIdentifier: String?
    public init(templateImage: UIImage, extensionIdentifier: String) { self.templateImage = templateImage; self.extensionIdentifier = extensionIdentifier }
  }
  public final class PrewarmingToken: NSObject, @unchecked Sendable { public func invalidate() {} }
  public final class DataStore: NSObject, @unchecked Sendable {
    public static let `default` = DataStore()
    public func clearWebsiteData(completionHandler: (() -> Void)? = nil) { completionHandler?() }
    public func clearWebsiteData() async {}
  }
  public enum DismissButtonStyle: Int, Sendable { case done, close, cancel }

  open weak var delegate: (any SFSafariViewControllerDelegate)?
  public let configuration: Configuration
  open var preferredBarTintColor: UIColor? { didSet { color() } }
  open var preferredControlTintColor: UIColor? { didSet { color() } }
  open var dismissButtonStyle = DismissButtonStyle.done { didSet { if isViewLoaded { fill() } } }
  private let url: URL
  private let bar = UINavigationBar(), item = UINavigationItem(), tools = UIToolbar(), note = UILabel()

  public init(url: URL, configuration: Configuration) {
    // Apple's stops the app here too
    precondition(["http", "https"].contains(url.scheme?.lowercased()), "The specified URL has an unsupported scheme. Only HTTP and HTTPS URLs are supported.")
    self.url = url
    self.configuration = configuration
    super.init(nibName: nil, bundle: nil)
    modalPresentationStyle = .fullScreen
  }
  public convenience init(url: URL) { self.init(url: url, configuration: Configuration()) }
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
    note.text = "Web pages are not shown in this simulator.\n\n\(url.absoluteString)"
    note.numberOfLines = 0; note.textAlignment = .center; note.textColor = .secondaryLabel; note.font = .preferredFont(forTextStyle: .body)
    let guide = view.safeAreaLayoutGuide
    for v in [note, bar, tools] as [UIView] { v.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(v) }
    NSLayoutConstraint.activate([
      bar.topAnchor.constraint(equalTo: guide.topAnchor), bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      tools.bottomAnchor.constraint(equalTo: guide.bottomAnchor), tools.leadingAnchor.constraint(equalTo: view.leadingAnchor), tools.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      note.centerYAnchor.constraint(equalTo: guide.centerYAnchor), note.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 32), note.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -32),
    ])
    let share = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), style: .plain, target: self, action: #selector(share))
    let browser = UIBarButtonItem(image: UIImage(systemName: "safari"), style: .plain, target: self, action: #selector(openInBrowser))
    let back = UIBarButtonItem(image: UIImage(systemName: "chevron.backward"), style: .plain, target: nil, action: nil), forward = UIBarButtonItem(image: UIImage(systemName: "chevron.forward"), style: .plain, target: nil, action: nil)
    share.accessibilityLabel = "Share"; browser.accessibilityLabel = "Open in Safari"; back.accessibilityLabel = "Back"; forward.accessibilityLabel = "Forward"
    back.isEnabled = false; forward.isEnabled = false
    tools.items = [back, .flexibleSpace(), forward, .flexibleSpace(), share, .flexibleSpace(), browser]
    fill(); color()
  }
  private func fill() {
    item.title = url.host.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 }
    item.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: dismissButtonStyle == .done ? .done : dismissButtonStyle == .close ? .close : .cancel, target: self, action: #selector(finish))
  }
  private func color() {
    guard isViewLoaded else { return }
    bar.barTintColor = preferredBarTintColor; tools.barTintColor = preferredBarTintColor
    bar.tintColor = preferredControlTintColor; tools.tintColor = preferredControlTintColor
  }
  private var hasLoaded = false
  open override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    guard !hasLoaded else { return }
    hasLoaded = true
    delegate?.safariViewController(self, didCompleteInitialLoad: false)
  }
  @objc private func finish() {
    let delegate = delegate
    if let nav = navigationController, nav.viewControllers.first !== self { nav.popViewController(animated: true) } else { dismiss(animated: true) }
    delegate?.safariViewControllerDidFinish(self)
  }
  @objc private func openInBrowser() { delegate?.safariViewControllerWillOpenInBrowser(self); UIApplication.shared.open(url) }
  @objc private func share() {
    let sheet = UIActivityViewController(activityItems: [url], applicationActivities: delegate?.safariViewController(self, activityItemsFor: url, title: nil))
    sheet.excludedActivityTypes = delegate?.safariViewController(self, excludedActivityTypesFor: url, title: nil)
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
public final class SSReadingList: NSObject, @unchecked Sendable {
  private static let shared = SSReadingList()
  public class func `default`() -> SSReadingList? { shared }
  public class func supportsURL(_ url: URL) -> Bool { ["http", "https"].contains(url.scheme?.lowercased()) }
  public func addItem(with url: URL, title: String?, previewText: String?) throws { if !Self.supportsURL(url) { throw SSReadingListError(.urlSchemeNotAllowed) } }
}

public final class SFContentBlockerState: NSObject, @unchecked Sendable {
  public let isEnabled: Bool
  init(isEnabled: Bool) { self.isEnabled = isEnabled }
}
/// Content blockers can be reloaded, but nobody has turned them on in Settings.
public final class SFContentBlockerManager: NSObject, @unchecked Sendable {
  public class func reloadContentBlocker(withIdentifier identifier: String, completionHandler: (@Sendable (Error?) -> Void)? = nil) { DispatchQueue.main.async { completionHandler?(nil) } }
  public class func reloadContentBlocker(withIdentifier identifier: String) async throws {}
  public class func getStateOfContentBlocker(withIdentifier identifier: String, completionHandler: @escaping @Sendable (SFContentBlockerState?, Error?) -> Void) { DispatchQueue.main.async { completionHandler(SFContentBlockerState(isEnabled: false), nil) } }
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
public final class SFAuthenticationSession: NSObject, @unchecked Sendable {
  public typealias CompletionHandler = (URL?, Error?) -> Void
  private var done: CompletionHandler?
  public init(url: URL, callbackURLScheme: String?, completionHandler: @escaping CompletionHandler) { done = completionHandler }
  /// Ends as if the person had closed the page.
  @discardableResult public func start() -> Bool { DispatchQueue.main.async { self.cancel() }; return true }
  public func cancel() { let d = done; done = nil; d?(nil, SFAuthenticationError(.canceledLogin)) }
}
