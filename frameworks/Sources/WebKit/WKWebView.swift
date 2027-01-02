import Foundation
import FoundationNetworking
import Security
@_exported import UIKit

/// A web page. Chromium loads, draws and scrolls it, and sends pictures; touches and typed text go the other way.
/*@objc(WKWebView)*/ @preconcurrency @MainActor open class WKWebView: UIView, UIKeyInput, _SIMWatched {
  open private(set) var configuration: WKWebViewConfiguration
  open weak var navigationDelegate: (any WKNavigationDelegate)?
  /*@objc(UIDelegate)*/ open weak var uiDelegate: (any WKUIDelegate)?
  open var scrollView: UIScrollView { scroller }
  /// Pages can't use a camera or microphone here.
  /*@objc*/ open private(set) var cameraCaptureState = WKMediaCaptureState.none, microphoneCaptureState = WKMediaCaptureState.none
  @preconcurrency open func setCameraCaptureState(_ state: WKMediaCaptureState, completionHandler: (@MainActor @Sendable () -> Void)? = nil) { completionHandler?() }
  @preconcurrency open func setMicrophoneCaptureState(_ state: WKMediaCaptureState, completionHandler: (@MainActor @Sendable () -> Void)? = nil) { completionHandler?() }
  public let backForwardList = WKBackForwardList()
  public nonisolated(unsafe) let _watchers = _SIMWatchers()

  // What apps watch
  /*@objc*/ open private(set) var title: String? { didSet { _watchers.tell() } }
  /*@objc(URL)*/ open private(set) var url: URL? { didSet { _watchers.tell() } }
  /*@objc(loading)*/ open private(set) var isLoading = false { didSet { _watchers.tell() } }
  /*@objc*/ open private(set) var estimatedProgress = 0.0 { didSet { _watchers.tell() } }
  /*@objc*/ open private(set) var themeColor: UIColor? { didSet { _watchers.tell() } }
  public enum FullscreenState: Int, Sendable { case notInFullscreen, enteringFullscreen, inFullscreen, exitingFullscreen }
  /// Films play inside the page here.
  open var fullscreenState: FullscreenState { .notInFullscreen }
  /*@objc*/ open var canGoBack: Bool { backForwardList.backItem != nil }
  /*@objc*/ open var canGoForward: Bool { backForwardList.forwardItem != nil }
  /*@objc*/ open var hasOnlySecureContent: Bool { url?.scheme == "https" }
  #if SIM_OBJC_RUNTIME
  nonisolated override open func addObserver(_ observer: NSObject, forKeyPath keyPath: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) { _addWatcher(observer, keyPath, options, context) }
  nonisolated override open func removeObserver(_ observer: NSObject, forKeyPath keyPath: String, context: UnsafeMutableRawPointer?) { _removeWatcher(observer, keyPath) }
  nonisolated override open func removeObserver(_ observer: NSObject, forKeyPath keyPath: String) { _removeWatcher(observer, keyPath) }
  #endif
  public nonisolated func _watchedValue(_ keyPath: String) -> Any? {
    MainActor.assumeIsolated {
      switch keyPath {
      case "title": title
      case "URL", "url": url
      case "loading", "isLoading": isLoading
      case "estimatedProgress": estimatedProgress
      case "canGoBack": canGoBack
      case "canGoForward": canGoForward
      case "hasOnlySecureContent": hasOnlySecureContent
      case "themeColor": themeColor
      case "fullscreenState": fullscreenState
      default: nil
      }
    }
  }

  open var allowsBackForwardNavigationGestures = false { didSet { for g in edges { g.isEnabled = allowsBackForwardNavigationGestures } } }
  open var customUserAgent: String? { didSet { sendUserAgent() } }
  private var finder: WebFinder?
  /// Nil until it is turned on.
  open var findInteraction: UIFindInteraction? { finder?.interaction }
  open var isFindInteractionEnabled: Bool {
    get { finder != nil }
    set {
      guard newValue != (finder != nil) else { return }
      if newValue { let new = WebFinder(self); finder = new; addInteraction(new.interaction) } else if let old = finder { old.interaction.dismissFindNavigator(); removeInteraction(old.interaction); finder = nil }
    }
  }
  open var pageZoom: CGFloat = 1 { didSet { applyZoom() } }
  /// What browsers set as "viewScale", for larger text
  var viewScale: CGFloat = 1 { didSet { if viewScale != oldValue { applyZoom() } } }
  /// The steps of showing a page that the app wants to hear of, by WebKit's numbers for them
  var observedRendering: UInt = 0
  private func applyZoom() { run("document.documentElement.style.zoom = \(pageZoom * viewScale)") }
  open var mediaType: String?
  open var allowsLinkPreview = true, isInspectable = false
  open private(set) var minimumViewportInset = UIEdgeInsets.zero, maximumViewportInset = UIEdgeInsets.zero
  /// Kept: pages see one height here, whatever the bars do.
  open func setMinimumViewportInset(_ minimum: UIEdgeInsets, maximumViewportInset maximum: UIEdgeInsets) { minimumViewportInset = minimum; maximumViewportInset = maximum }
  @preconcurrency open func startDownload(using request: URLRequest, completionHandler: @escaping @MainActor @Sendable (WKDownload) -> Void) { let file = WKDownload(request, from: self); completionHandler(file); file.start() }
  @nonobjc open func startDownload(using request: URLRequest) async -> WKDownload { let file = WKDownload(request, from: self); file.start(); return file }
  open var underPageBackgroundColor: UIColor! = .systemBackground
  open var interactionState: Any? {
    get { backForwardList.state }
    // A load that was asked for just before is dropped, or its page would come into the list as one more
    set { if let d = newValue as? Data, let page = backForwardList.restore(d) { stops += 1; _watchers.tell(); go(to: page) } }
  }
  /*@objc(handlesURLScheme:)*/ open class func handlesURLScheme(_ scheme: String) -> Bool { ["http", "https", "file", "about", "data", "blob"].contains(scheme.lowercased()) }

  private let scroller = Scroller(), picture = PageView(), note = UILabel()
  private var edges: [UIScreenEdgePanGestureRecognizer] = []
  private var page: String?, target: String?, mainFrame = "", waiting: [() -> Void] = []
  private var elements: PageElements?
  private var hasFrame = false, obscured = UIEdgeInsets.zero

  /*@objc(initWithFrame:configuration:)*/ public init(frame: CGRect, configuration: WKWebViewConfiguration) {
    self.configuration = configuration.copy() as! WKWebViewConfiguration
    super.init(frame: frame)
    setUp()
  }
  public convenience init() { self.init(frame: .zero, configuration: WKWebViewConfiguration()) }
  public override convenience init(frame: CGRect) {
    let given = WKWebView.asked; WKWebView.asked = nil
    self.init(frame: frame, configuration: given ?? WKWebViewConfiguration())
  }
  private static var asked: WKWebViewConfiguration?
  /// What the source rewriter makes of `self.init(frame:configuration:)` in an app's class members. It goes through init(frame:),
  /// which every subclass has, and from there into the subclass's own initializer.
  public static func _made<T: WKWebView>(_ type: T.Type, frame: CGRect, configuration: WKWebViewConfiguration? = nil) -> T {
    asked = configuration
    return (type as UIView.Type).init(frame: frame) as! T
  }
  public required init?(coder: NSCoder) {
    configuration = WKWebViewConfiguration()
    super.init(coder: coder)
    setUp()
  }
  // Not isolated, because a subclass with a deinit of its own couldn't override that.
  deinit {
    if let target { Browser.shared.send("Target.closeTarget", ["targetId": target]) }
    if let page { DispatchQueue.main.async { Browser.shared.detach(page) } }
  }

  private func setUp() {
    backgroundColor = .systemBackground
    scroller.page = self; picture.page = self
    scroller.panGestureRecognizer.isEnabled = false  // Chromium scrolls
    scroller.showsVerticalScrollIndicator = true
    addSubview(scroller); scroller.addSubview(picture)
    for edge in [UIRectEdge.left, .right] {
      let g = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(swipe)); g.edges = edge; g.isEnabled = false
      addGestureRecognizer(g); edges.append(g)
    }
    configuration.userContentController.attach(self)
    elements = PageElements(in: picture) { [weak self] in
      guard let self, let page, !mainFrame.isEmpty else { return nil }
      let r = Browser.shared.ask("Runtime.evaluate", ["expression": PageElements.script, "returnByValue": true], page: page, seconds: 0.5)
      return (r?["result"] as? [String: Any])?["value"] as? [[String: Any]]
    }
    if Browser.shared.isRunning { connect() } else { say("Web pages need Chromium.\n\nInstall it, or set SIM_BROWSER to the path of a Chromium or Chrome.") }
  }
  private func say(_ text: String) {
    note.text = text
    note.numberOfLines = 0; note.textAlignment = .center; note.textColor = .secondaryLabel; note.font = .preferredFont(forTextStyle: .body)
    addSubview(note)
  }
  @objc private func swipe(_ g: UIScreenEdgePanGestureRecognizer) {
    guard g.state == .ended, abs(g.translation(in: self).x) > 60 else { return }
    if g.edges == .left { goBack() } else { goForward() }
  }
  /// Whether there is a browser to show pages with. For the frameworks that are built on this one.
  public static var _canShowPages: Bool { Browser.shared.isRunning }
  private static var unavailable: NSError { NSError(domain: NSURLErrorDomain, code: NSURLErrorResourceUnavailable, userInfo: [NSLocalizedDescriptionKey: "There is no Chromium to show web pages with."]) }
  private func connect() {
    // A window each: of the tabs in one window, only the one in front draws.
    configuration.websiteDataStore.send("Target.createTarget", ["url": "about:blank", "newWindow": true]) { [weak self] r, _ in
      guard let id = r["targetId"] as? String else {
        guard let self else { return }
        say("Chromium didn't start.\n\nSet SIM_WEB_LOG=1 to see what it says.")
        if !waiting.isEmpty { waiting = []; current = current ?? WKNavigation(); fail(Self.unavailable) }
        return
      }
      guard let self else { Browser.shared.send("Target.closeTarget", ["targetId": id]); return }
      target = id
      Browser.shared.send("Target.attachToTarget", ["targetId": id, "flatten": true]) { [weak self] r, _ in
        guard let self, let s = r["sessionId"] as? String else { return }
        page = s
        Browser.shared.attach(s, frame: { [weak self] data in
          // On the reading thread, so that unpacking a picture doesn't hold up the app
          guard let image = UIImage(data: data)?.cgImage else { return }
          nonisolated(unsafe) let i = image
          DispatchQueue.main.async { self?.show(i) }
        }) { [weak self] in self?.event($0, $1) }
        for d in ["Page", "Runtime", "Network"] { send(d + ".enable") }
        send("Page.setInterceptFileChooserDialog", ["enabled": true])
        send("Emulation.setTouchEmulationEnabled", ["enabled": true, "maxTouchPoints": 5])

        send("Fetch.enable", ["patterns": [["resourceType": "Document", "requestStage": "Request"], ["resourceType": "Document", "requestStage": "Response"], ["urlPattern": "*://*.tapsim.invalid/*", "requestStage": "Request"]]])
        send("Runtime.addBinding", ["name": "_tapsimPost"])
        sendUserAgent(); resize(); look(); installScripts()
        send("Page.getFrameTree") { [weak self] r, _ in
          guard let self else { return }
          mainFrame = ((r["frameTree"] as? [String: Any])?["frame"] as? [String: Any])?["id"] as? String ?? ""
          stream()
          let all = waiting; waiting = []
          for w in all { w() }
        }
      }
    }
  }
  private func send(_ method: String, _ parameters: [String: Any] = [:], _ reply: Browser.Reply? = nil) { if let page { Browser.shared.send(method, parameters, page: page, reply) } }
  private func ready(_ work: @escaping () -> Void) { if mainFrame.isEmpty { waiting.append(work) } else { work() } }
  private func run(_ script: String) { ready { self.send("Runtime.evaluate", ["expression": script]) } }

  // MARK: Look

  open override func layoutSubviews() {
    super.layoutSubviews()
    scroller.frame = bounds; note.frame = bounds.insetBy(dx: 32, dy: 0)
    resize()
  }
  fileprivate private(set) var viewport = CGRect.zero
  private var keyboard: CGFloat = 0
  fileprivate func resize() {
    let i = scroller.adjustedContentInset
    var r = bounds.inset(by: UIEdgeInsets(top: i.top, left: i.left, bottom: max(i.bottom, keyboard), right: i.right))
    if r.width < 1 || r.height < 1 { r = CGRect(x: 0, y: 0, width: 320, height: 480) }
    picture.frame = CGRect(origin: CGPoint(x: scroller.contentOffset.x + i.left, y: scroller.contentOffset.y + i.top), size: r.size)
    sendInsets()
    guard page != nil, r.size != viewport.size else { viewport.origin = r.origin; return }
    viewport = r
    let desktop = configuration.defaultWebpagePreferences?.preferredContentMode == .desktop
    send("Emulation.setDeviceMetricsOverride", ["width": Int(r.width.rounded()), "height": Int(r.height.rounded()), "deviceScaleFactor": UIScreen.main.scale, "mobile": !desktop,
                                                "screenWidth": Int(UIScreen.main.bounds.width), "screenHeight": Int(UIScreen.main.bounds.height)])
  }
  /// The browser sends pictures only while the view is in a window. Apps load pages ahead of time, and every picture costs time.
  private var isStreaming = false
  private var snapshots = 0  // that are being taken
  private func stream() {
    guard !mainFrame.isEmpty, isStreaming != (window != nil) else { return }
    isStreaming.toggle()
    if isStreaming { send("Page.startScreencast", ["format": "jpeg", "quality": 92, "everyNthFrame": 1]) } else { send("Page.stopScreencast") }
  }
  /// What a page reads with env(safe-area-inset-top): the part of the safe area that the page isn't already kept out of.
  private var pageInsets = UIEdgeInsets.zero
  private func sendInsets() {
    let s = safeAreaInsets, i = scroller.adjustedContentInset
    let new = UIEdgeInsets(top: max(0, s.top - i.top), left: max(0, s.left - i.left), bottom: keyboard > 0 ? 0 : max(0, s.bottom - i.bottom), right: max(0, s.right - i.right))
    guard page != nil, new != pageInsets else { return }
    pageInsets = new
    send("Emulation.setSafeAreaInsetsOverride", ["insets": ["top": Int(new.top.rounded()), "left": Int(new.left.rounded()), "bottom": Int(new.bottom.rounded()), "right": Int(new.right.rounded())]])
  }
  open override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); resize() }
  private func sendUserAgent() {
    let system = UIDevice.current.systemVersion
    let own = "Mozilla/5.0 (iPhone; CPU iPhone OS \(system.replacingOccurrences(of: ".", with: "_")) like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) \(configuration.applicationNameForUserAgent ?? "")"
    send("Emulation.setUserAgentOverride", ["userAgent": customUserAgent ?? own, "platform": "iPhone"])
  }
  private func look() { send("Emulation.setEmulatedMedia", ["features": [["name": "prefers-color-scheme", "value": traitCollection.userInterfaceStyle == .dark ? "dark" : "light"]]]) }
  open override func traitCollectionDidChange(_ previous: UITraitCollection?) { super.traitCollectionDidChange(previous); look() }
  private func show(_ image: CGImage) {
    guard !hidesPicture, snapshots == 0 else { return }
    hasFrame = true
    CATransaction.begin(); CATransaction.setDisableActions(true)
    picture.shown.contents = image; picture.shown.frame = CGRect(x: 0, y: 0, width: CGFloat(image.width) / UIScreen.main.scale, height: CGFloat(image.height) / UIScreen.main.scale)
    CATransaction.commit()
  }
  private var hidesPicture = false

  // MARK: Loading

  private var current: WKNavigation?, isCommitted = false, isAllowed = false, pending: URLRequest?, stops = 0, pages: [String: (Data, String)] = [:], folders: [String: URL] = [:], count = 0
  private var kind = WKNavigationType.other, asksForFile = false, loader: String?

  /*@objc(loadRequest:)*/ @discardableResult open func load(_ request: URLRequest) -> WKNavigation? {
    guard let u = request.url else { return nil }
    return begin(request, .other) { self.navigate(u) }
  }
  /*@objc(loadData:MIMEType:characterEncodingName:baseURL:)*/ @discardableResult open func load(_ data: Data, mimeType: String, characterEncodingName: String, baseURL: URL) -> WKNavigation? {
    count += 1
    // The page needs an address of its own that can answer. Files next to it come from the folder of baseURL.
    var u = baseURL
    if !["http", "https"].contains(baseURL.scheme ?? "") {
      let host = "page\(count).tapsim.invalid"
      folders[host] = baseURL.isFileURL ? (baseURL.hasDirectoryPath ? baseURL : baseURL.deletingLastPathComponent()) : nil
      u = URL(string: "http://\(host)/")!
      shown[u.absoluteString] = baseURL
    }
    pages[u.absoluteString] = (data, "\(mimeType); charset=\(characterEncodingName.isEmpty ? "utf-8" : characterEncodingName)")
    return begin(URLRequest(url: baseURL), .other) { self.navigate(u) }
  }
  /*@objc(loadHTMLString:baseURL:)*/ @discardableResult open func loadHTMLString(_ string: String, baseURL: URL?) -> WKNavigation? { load(Data(inside(rules(inPage: string), page: baseURL?.scheme ?? "about").utf8), mimeType: "text/html", characterEncodingName: "utf-8", baseURL: baseURL ?? URL(string: "about:blank")!) }
  /*@objc(loadFileURL:allowingReadAccessToURL:)*/ @discardableResult open func loadFileURL(_ URL: URL, allowingReadAccessTo readAccessURL: URL) -> WKNavigation? { load(URLRequest(url: URL)) }
  @discardableResult open func loadFileRequest(_ request: URLRequest, allowingReadAccessTo readAccessURL: URL) -> WKNavigation { load(request) ?? WKNavigation() }
  @discardableResult open func loadSimulatedRequest(_ request: URLRequest, responseHTML string: String) -> WKNavigation { loadHTMLString(string, baseURL: request.url) ?? WKNavigation() }
  @discardableResult open func loadSimulatedRequest(_ request: URLRequest, response: URLResponse, responseData data: Data) -> WKNavigation {
    load(data, mimeType: response.mimeType ?? "text/html", characterEncodingName: response.textEncodingName ?? "utf-8", baseURL: request.url!) ?? WKNavigation()
  }
  // Toolbar buttons are often aimed straight at these.
  @objc @discardableResult open func reload() -> WKNavigation? { url == nil ? nil : begin(URLRequest(url: url!), .reload) { self.send("Page.reload") } }
  @objc @discardableResult open func reloadFromOrigin() -> WKNavigation? { url == nil ? nil : begin(URLRequest(url: url!), .reload) { self.send("Page.reload", ["ignoreCache": true]) } }
  @objc @discardableResult open func goBack() -> WKNavigation? { backForwardList.backItem.flatMap { go(to: $0) } }
  @objc @discardableResult open func goForward() -> WKNavigation? { backForwardList.forwardItem.flatMap { go(to: $0) } }
  /*@objc(goToBackForwardListItem:)*/ @discardableResult open func go(to item: WKBackForwardListItem) -> WKNavigation? {
    begin(URLRequest(url: item.url), .backForward) { [self] in
      if item.id >= 0 { send("Page.navigateToHistoryEntry", ["entryId": item.id]) }
      else { backForwardList.aim = backForwardList.items.firstIndex { $0 === item }; navigate(item.url) }
    }
  }
  @objc open func stopLoading() {
    stops += 1
    send("Page.stopLoading")
    if isLoading { fail(NSError(domain: NSURLErrorDomain, code: NSURLErrorCancelled, userInfo: [NSLocalizedDescriptionKey: "cancelled"])) }
  }

  /// Addresses of pages that the app handed over, and what the app knows them as
  private var shown: [String: URL] = [:]
  private func outside(_ s: String) -> URL? {
    if let u = shown[s] { return u }
    guard let u = URL(string: s) else { return nil }
    guard let host = u.host, host.hasSuffix(".scheme.tapsim.invalid") else { return u }
    var scheme = host.dropLast(".scheme.tapsim.invalid".count), rest = s.range(of: host).map { s[$0.upperBound...] } ?? ""  // Chromium may have made it https
    if let own = configuration.schemes.keys.filter({ scheme.hasSuffix("." + $0) }).max(by: { $0.count < $1.count }) { rest = "/" + scheme.dropLast(own.count + 1) + rest; scheme = own[...] }
    return URL(string: scheme.hasSuffix(".plain") ? scheme.dropLast(".plain".count) + ":" + rest.dropFirst() : scheme + ":/" + rest)
  }
  /// The same for addresses in what the app gives the page: `app://host/path`, and `app:name`, which has a host of its own.
  /// The app's host goes in front, `host.app.scheme.tapsim.invalid`, so that `/file` in a page means the same host. Where a script puts
  /// the address together, the host isn't known yet: it becomes the first part of the path.
  /// A page whose own address is https gets https ones: Chromium keeps others out of it.
  private func inside(_ text: String, page: String? = nil) -> String {
    let web = (page ?? url?.scheme) == "https" ? "https" : "http"
    return configuration.schemes.keys.reduce(text) { text, s in
      guard text.range(of: s + ":", options: .caseInsensitive) != nil else { return text }
      let name = NSRegularExpression.escapedPattern(for: s), from = "(?i)(?<![a-z0-9+.-])" + name
      return text.replacingOccurrences(of: "(?<![A-Za-z0-9+.-])(?i:" + name + ")://(" + Self.host + ")(?=[/?#)\\s<&\\\\]|[\"'`](?!\\s*\\+)|$)", with: "\(web)://$1.\(s).scheme.tapsim.invalid", options: .regularExpression)
        .replacingOccurrences(of: from + "://", with: "\(web)://\(s).scheme.tapsim.invalid/", options: .regularExpression)
        .replacingOccurrences(of: "(?i)(?<=[\"'(=])" + name + ":(?=[^\\s\"'/])", with: "\(web)://\(s).plain.scheme.tapsim.invalid/", options: .regularExpression)
        // In patterns of scripts: /^app:\/\/host\/page/
        .replacingOccurrences(of: "(?<![A-Za-z0-9+.-])(?i:" + name + "):\\\\/\\\\/(" + Self.host + ")(?=\\\\/|[/?#)|$\"'])", with: "\(web):\\\\/\\\\/$1.\(s).scheme.tapsim.invalid", options: .regularExpression)
        // Pages ask `location.protocol === 'app:'`, and the browser can only answer http:
        .replacingOccurrences(of: "(?i)(?<=[!=]=\\s{0,4}[\"'`])" + name + ":(?=[\"'`])", with: "\(web):", options: .regularExpression)
        .replacingOccurrences(of: "(?i)(?<=[\"'`])" + name + ":(?=[\"'`]\\s*[!=]==?[^=])", with: "\(web):", options: .regularExpression)
    }
  }
  private static let host = "[a-z0-9][a-z0-9_-]*(?:\\.[a-z0-9_-]+)*"  // one that Chromium leaves as it is
  /// A page's security rules name the app's schemes too, as `style-src app:`.
  private func rules(_ text: String) -> String {
    configuration.schemes.keys.reduce(text) { text, s in
      text.replacingOccurrences(of: "(?i)(?<![a-z0-9+.-])\(NSRegularExpression.escapedPattern(for: s)):[^\\s;\"',]*", with: "\(s).scheme.tapsim.invalid *.\(s).scheme.tapsim.invalid \(s).plain.scheme.tapsim.invalid", options: .regularExpression)
    }
  }
  private func rules(inPage text: String) -> String {
    guard let tag = text.range(of: "(?i)<meta\\s[^>]*content-security-policy[^>]*>", options: .regularExpression) else { return text }
    return text.replacingCharacters(in: tag, with: rules(String(text[tag])))
  }
  /// `app://host/path` becomes an address that Chromium takes, and that a WKURLSchemeHandler answers.
  private func inside(_ u: URL) -> String {
    guard let s = u.scheme?.lowercased(), configuration.schemes[s] != nil else { return u.absoluteString }
    let rest = u.absoluteString.dropFirst(s.count + 1)
    if !rest.hasPrefix("/") { return "http://\(s).plain.scheme.tapsim.invalid/" + rest }
    if let host = rest.range(of: "^//" + Self.host + "(?=[/?#]|$)", options: .regularExpression) { return "http://\(rest[host].dropFirst(2)).\(s).scheme.tapsim.invalid" + rest[host.upperBound...] }
    return "http://\(s).scheme.tapsim.invalid/" + rest.drop { $0 == "/" }
  }
  /// The page asked for a scheme that Chromium leaves to other programs. Chromium still goes through with that for a moment,
  /// which cancels a page that the app loads right after its answer.
  private var isLeaving = false
  private func navigate(_ u: URL) {
    let n = current
    send("Page.navigate", ["url": inside(u)]) { [weak self] r, error in
      // A late answer about a page that another one has replaced says nothing about that one
      guard let self, let text = r["errorText"] as? String ?? error, current === n else { return }
      if isLeaving, text.contains("ABORTED") { isLeaving = false; navigate(u) } else { fail(Self.error(text, u)) }
    }
  }
  /// Asks the app, tells it that a navigation starts, and starts it.
  private func begin(_ request: URLRequest, _ type: WKNavigationType, _ work: @escaping () -> Void) -> WKNavigation {
    let n = WKNavigation(), frame = WKFrameInfo(isMainFrame: true, request: request, webView: self)
    guard Browser.shared.isRunning else {
      DispatchQueue.main.async { self.current = n; self.fail(Self.unavailable) }
      return n
    }
    isLoading = true
    let stop = stops
    // The app hears of the page only after load returns, as its first question goes through another program in WebKit
    ready { DispatchQueue.main.async {
      guard stop == self.stops else { return }
      self.ask(WKNavigationAction(source: frame, target: frame, type: type, request: request)) { allowed in
        guard allowed else { self.isLoading = false; self._refused?(n, NSError(domain: "WebKitErrorDomain", code: 102, userInfo: [NSLocalizedDescriptionKey: "Frame load interrupted", NSURLErrorFailingURLErrorKey: request.url as Any])); return }
        self.isAllowed = true; self.pending = request
        self.backForwardList.aim = nil; self.start(n); work()
      }
    } }
    return n
  }
  /// Navigation delegates don't hear of a page that they refused before it started. SwiftUI's WebPage has someone waiting for it.
  public var _refused: ((WKNavigation, NSError) -> Void)?
  private func ask(_ action: WKNavigationAction, _ then: @escaping (Bool) -> Void) {
    guard let d = navigationDelegate else { then(true); return }
    var asked = false
    d.webView(self, decidePolicyFor: action, preferences: configuration.defaultWebpagePreferences) { policy, _ in
      precondition(!asked, "Completion handler passed to -[WKNavigationDelegate webView:decidePolicyForNavigationAction:preferences:decisionHandler:] was called more than once"); asked = true
      if policy == .download { let file = WKDownload(action.request, from: self); d.webView(self, navigationAction: action, didBecome: file); file.start() }
      // Browsers add 2 to `allow`, which keeps links out of other apps.
      then(policy != .cancel && policy != .download)
    }
  }
  private func start(_ n: WKNavigation) {
    current = n; isCommitted = false
    isLoading = true; estimatedProgress = 0.1
    navigationDelegate?.webView(self, didStartProvisionalNavigation: n)
  }
  private func fail(_ error: NSError) {
    guard let n = current else { isLoading = false; return }
    current = nil; isAllowed = false; isLoading = false; estimatedProgress = isCommitted ? 1 : 0
    if isCommitted { navigationDelegate?.webView(self, didFail: n, withError: error) } else { navigationDelegate?.webView(self, didFailProvisionalNavigation: n, withError: error) }
  }
  private static func error(_ text: String, _ u: URL) -> NSError {
    let codes: [(String, Int, String)] = [
      ("ABORTED", NSURLErrorCancelled, "cancelled"), ("NAME_NOT_RESOLVED", NSURLErrorCannotFindHost, "A server with the specified hostname could not be found."), ("INTERNET_DISCONNECTED", NSURLErrorNotConnectedToInternet, "The Internet connection appears to be offline."),
      ("TIMED_OUT", NSURLErrorTimedOut, "The request timed out."), ("CERT", NSURLErrorServerCertificateUntrusted, "The certificate for this server is invalid."), ("SSL", NSURLErrorSecureConnectionFailed, "An SSL error has occurred and a secure connection to the server cannot be made."),
      ("FILE_NOT_FOUND", NSURLErrorFileDoesNotExist, "The requested URL was not found on this server."), ("TOO_MANY_REDIRECTS", NSURLErrorHTTPTooManyRedirects, "too many HTTP redirects"), ("CONNECTION", NSURLErrorCannotConnectToHost, "Could not connect to the server."), ("TUNNEL", NSURLErrorCannotConnectToHost, "Could not connect to the server."), ("UNKNOWN_URL", NSURLErrorUnsupportedURL, "unsupported URL"),
      ("INVALID_URL", NSURLErrorBadURL, "bad URL")]
    let c = codes.first { text.contains($0.0) } ?? ("", NSURLErrorUnknown, text)
    return NSError(domain: NSURLErrorDomain, code: c.1, userInfo: [NSLocalizedDescriptionKey: c.2, NSURLErrorFailingURLErrorKey: u, NSURLErrorFailingURLStringErrorKey: u.absoluteString])
  }

  // MARK: What the browser says

  private func event(_ name: String, _ p: [String: Any]) {
    let isMain = p["frameId"] as? String == mainFrame
    switch name {
    case "Page.screencastFrame":
      if let id = p["sessionId"] { send("Page.screencastFrameAck", ["sessionId": id]) }
      if let m = p["metadata"] as? [String: Any] {
        let now = Self.number(m["pageScaleFactor"]); if now > 0, now != zoom { zoom = now; measure() }
        scroller.follow(CGPoint(x: Self.number(m["scrollOffsetX"]) * zoom, y: Self.number(m["scrollOffsetY"]) * zoom))
      }
    case "Page.frameRequestedNavigation":
      guard isMain, let s = p["url"] as? String, let u = outside(s) else { return }
      switch p["reason"] as? String { case "anchorClick": kind = .linkActivated; case "formSubmissionGet", "formSubmissionPost": kind = .formSubmitted; case "reload": kind = .reload; default: kind = .other }
      asksForFile = p["disposition"] as? String == "download"
      // Chromium leaves schemes that it doesn't know to other programs. The app may want them, for example to end signing in.
      if !["http", "https", "file", "about", "data", "blob", "javascript"].contains(u.scheme?.lowercased() ?? "") {
        let r = URLRequest(url: u), from = here()
        isLeaving = true
        ask(WKNavigationAction(source: from, target: from, type: kind, request: r)) { allowed in
          guard allowed else { return }
          if self.configuration.schemes[u.scheme!.lowercased()] != nil { self.isAllowed = true; self.start(WKNavigation()); self.navigate(u) } else { self.start(WKNavigation()); self.fail(Self.error("UNKNOWN_URL", u)) }
        }
      }
    case "Fetch.requestPaused": paused(p)
    case "Page.frameNavigated":
      guard let f = p["frame"] as? [String: Any], f["parentId"] == nil else { return }
      if let lost = f["unreachableUrl"] as? String {  // Chromium's own page about the error
        hidesPicture = true
        // Going back has no answer that tells of a failure. Others have one, which came first.
        fail(Self.error(lostBy ?? "CONNECTION", outside(lost) ?? here().request.url!))
        lostBy = nil
        return
      }
      hidesPicture = false; isAllowed = false; isCommitted = true; isLeaving = false
      if current == nil { start(WKNavigation()); isCommitted = true }
      loader = f["loaderId"] as? String
      title = ""  // first: whoever hears of the new address must not read the old page's title
      url = outside((f["url"] as? String ?? "") + (f["urlFragment"] as? String ?? ""))
      estimatedProgress = max(estimatedProgress, 0.5)
      history()
      if let n = current { navigationDelegate?.webView(self, didCommit: n) }
      // A page that Chromium has kept as it was is there at once, and doesn't load
      if p["type"] as? String == "BackForwardCacheRestore" { loaded() }
    case "Page.navigatedWithinDocument": if isMain { url = outside(p["url"] as? String ?? ""); history() }
    case "Page.domContentEventFired":
      estimatedProgress = max(estimatedProgress, 0.8)
      #if SIM_OBJC_RUNTIME
      if observedRendering != 0 { evaluate("new Promise(r => requestAnimationFrame(() => requestAnimationFrame(() => r(1))))", waits: true) { [weak self] _, e in if e == nil { self?.tellRendered() } } }
      #endif
    case "Page.loadEventFired": loaded()
    case "Network.loadingFailed": if p["type"] as? String == "Document" { lostBy = p["errorText"] as? String }
    case "Page.windowOpen":
      guard let u = outside(p["url"] as? String ?? "") else { return }
      let c = configuration.copy() as! WKWebViewConfiguration
      if let new = uiDelegate?.webView(self, createWebViewWith: c, for: WKNavigationAction(source: here(), target: nil, type: .linkActivated, request: URLRequest(url: u)), windowFeatures: WKWindowFeatures()) { new.load(URLRequest(url: u)) }
    case "Page.javascriptDialogOpening": dialog(p)
    case "Runtime.bindingCalled": if p["name"] as? String == "_tapsimPost", let s = p["payload"] as? String, let m = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] { posted(m) }
    case "Inspector.targetCrashed": navigationDelegate?.webViewWebContentProcessDidTerminate(self)
    default: break
    }
  }
  fileprivate static func number(_ v: Any?) -> Double { (v as? NSNumber)?.doubleValue ?? 0 }
  private func here() -> WKFrameInfo { WKFrameInfo(isMainFrame: true, request: URLRequest(url: url ?? URL(string: "about:blank")!), webView: self) }
  private func loaded() {
    guard isCommitted, let n = current else { return }
    readTitle { [self] in
      guard current === n else { return }
      // The app may look at the list as soon as it hears about the end
      history { [self] in
        guard current === n else { return }
        current = nil; estimatedProgress = 1; isLoading = false
        navigationDelegate?.webView(self, didFinish: n)
      }
    }
  }
  /// Why the last document didn't come
  private var lostBy: String?
  private func readTitle(_ then: @escaping () -> Void) { send("Runtime.evaluate", ["expression": "document.title", "returnByValue": true]) { [self] r, _ in title = (r["result"] as? [String: Any])?["value"] as? String ?? title; then() } }
  private func history(_ then: @escaping () -> Void = {}) {
    send("Page.getNavigationHistory") { [weak self] r, _ in
      defer { then() }
      guard let self, let entries = r["entries"] as? [[String: Any]] else { return }
      // The empty page that every web view starts with doesn't count
      let real = entries.enumerated().filter { !($0.offset == 0 && $0.element["url"] as? String == "about:blank") }
      let old = Dictionary(backForwardList.items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
      let items = real.map { e in
        let id = Int(Self.number(e.element["id"])), u = self.outside(e.element["url"] as? String ?? "") ?? URL(string: "about:blank")!, t = e.element["title"] as? String
        if let o = old[id], o.url == u, o.title == t { return o }
        return WKBackForwardListItem(url: u, initialURL: self.outside(e.element["userTypedURL"] as? String ?? "") ?? u, title: t, id: id)
      }
      backForwardList.take(items, current: Int(Self.number(r["currentIndex"])) - (entries.count - real.count))
      _watchers.tell()
    }
  }

  private func paused(_ p: [String: Any]) {
    guard let id = p["requestId"] as? String, let q = p["request"] as? [String: Any], let s = q["url"] as? String, let u = outside(s) else { return }
    let isMain = p["frameId"] as? String == mainFrame, isPage = p["resourceType"] as? String == "Document"
    var request = URLRequest(url: u)
    request.httpMethod = q["method"] as? String
    for (k, v) in q["headers"] as? [String: String] ?? [:] { request.setValue(v, forHTTPHeaderField: k) }
    if let body = q["postData"] as? String { request.httpBody = Data(body.utf8) }

    if let status = p["responseStatusCode"] as? NSNumber {  // the answer is there
      let headers = Dictionary((p["responseHeaders"] as? [[String: Any]] ?? []).map { ($0["name"] as? String ?? "", $0["value"] as? String ?? "") }) { a, b in a + ", " + b }
      // A server that sends the page on to an app, as at the end of signing in. Chromium would drop that without a word.
      if isMain, isPage, (300..<400).contains(status.intValue), let l = headers.first(where: { $0.key.lowercased() == "location" })?.value, let to = URL(string: l), let scheme = to.scheme?.lowercased(),
         !["http", "https", "file", "about", "data", "blob", "javascript"].contains(scheme) {
        let r = URLRequest(url: to), frame = WKFrameInfo(isMainFrame: true, request: r, webView: self)
        send("Fetch.failRequest", ["requestId": id, "errorReason": "Aborted"])
        let n = current; current = nil  // Chromium's own word about the end comes too early
        ask(WKNavigationAction(source: here(), target: frame, type: .other, request: r)) { [self] allowed in
          guard current == nil else { return }  // the app went on to another page
          current = n
          if allowed, configuration.schemes[scheme] != nil { isAllowed = true; navigate(to) }
          else { fail(allowed ? Self.error("UNKNOWN_URL", to) : NSError(domain: "WebKitErrorDomain", code: 102, userInfo: [NSLocalizedDescriptionKey: "Frame load interrupted", NSURLErrorFailingURLErrorKey: to])) }
        }
        return
      }
      guard isMain, isPage, !(300..<400).contains(status.intValue), let r = HTTPURLResponse(url: u, statusCode: status.intValue, httpVersion: "HTTP/1.1", headerFields: headers) else { send("Fetch.continueRequest", ["requestId": id]); return }
      let mime = r.mimeType ?? "text/html", canShow = mime.hasPrefix("text/") || mime.hasPrefix("image/") || mime.hasPrefix("video/") || mime.hasPrefix("audio/") || ["application/json", "application/pdf", "application/xhtml+xml", "application/xml", "application/javascript"].contains(mime)
      let response = WKNavigationResponse(isForMainFrame: true, response: r, canShow: canShow)
      let decided = { @MainActor @Sendable [self] (policy: WKNavigationResponsePolicy) in
        if policy == .allow, canShow {
          // Chromium would save what the server calls an attachment. WebKit shows it.
          if headers.contains(where: { $0.key.lowercased() == "content-disposition" }) {
            send("Fetch.continueResponse", ["requestId": id, "responseCode": status.intValue, "responseHeaders": headers.filter { $0.key.lowercased() != "content-disposition" }.map { ["name": $0.key, "value": $0.value] }])
          } else { send("Fetch.continueRequest", ["requestId": id]) }
          return
        }
        let n = current; current = nil  // Chromium's own word about the end comes without the reason
        send("Fetch.failRequest", ["requestId": id, "errorReason": "Aborted"])
        if policy == .download { let file = WKDownload(request, from: self); navigationDelegate?.webView(self, navigationResponse: response, didBecome: file); file.start() }
        current = n
        fail(NSError(domain: "WebKitErrorDomain", code: policy == .allow ? 100 : 102, userInfo: [NSLocalizedDescriptionKey: policy == .allow ? "Content with specified MIME type can’t be shown." : "Frame load interrupted", NSURLErrorFailingURLErrorKey: u]))
      }
      if let d = navigationDelegate { d.webView(self, decidePolicyFor: response, decisionHandler: decided) } else { decided(.allow) }
      return
    }
    if p["responseErrorReason"] != nil { send("Fetch.continueRequest", ["requestId": id]); return }
    if p["redirectedRequestId"] != nil, isMain, isPage, let n = current { navigationDelegate?.webView(self, didReceiveServerRedirectForProvisionalNavigation: n) }

    let go = { [self] in
      if answer(id, s, request) { return }
      var more: [String: Any] = ["requestId": id]
      if isMain, isPage, let r = pending, r.url == u {  // what the app put into its request
        if let m = r.httpMethod, m != "GET" { more["method"] = m }
        if let b = r.httpBody { more["postData"] = b.base64EncodedString() }
        if let h = r.allHTTPHeaderFields, !h.isEmpty { more["headers"] = request.allHTTPHeaderFields!.merging(h) { _, b in b }.map { ["name": $0.key, "value": $0.value] } }
      }
      if isMain { pending = nil }
      send("Fetch.continueRequest", more)
    }
    guard isPage, !(isMain && isAllowed) || p["redirectedRequestId"] != nil else { go(); return }
    let type = isMain ? kind : .other, frame = WKFrameInfo(isMainFrame: isMain, request: request, webView: self)
    ask(WKNavigationAction(source: isMain ? here() : frame, target: frame, type: type, request: request, isDownload: isMain && asksForFile)) { [self] allowed in
      guard allowed else {
        send("Fetch.failRequest", ["requestId": id, "errorReason": "Aborted"])
        if isMain, current != nil { fail(NSError(domain: "WebKitErrorDomain", code: 102, userInfo: [NSLocalizedDescriptionKey: "Frame load interrupted", NSURLErrorFailingURLErrorKey: u])) }
        return
      }
      if isMain, p["redirectedRequestId"] == nil { start(WKNavigation()) }
      go()
    }
  }
  /// Pages from the app itself: HTML that it handed over, files next to it, and what its scheme handlers say.
  private func answer(_ id: String, _ s: String, _ request: URLRequest) -> Bool {
    func fulfil(_ data: Data?, _ type: String?, _ status: Int = 200, _ headers: [String: String] = [:]) {
      var h = headers; h["Content-Type"] = h["Content-Type"] ?? type; h["Access-Control-Allow-Origin"] = h["Access-Control-Allow-Origin"] ?? "*"
      send("Fetch.fulfillRequest", ["requestId": id, "responseCode": data == nil ? 404 : status, "responseHeaders": h.map { ["name": $0.key, "value": $0.value] }, "body": (data ?? Data()).base64EncodedString()])
    }
    if let (data, type) = pages[s] { fulfil(data, type); return true }
    guard let u = URL(string: s), let host = u.host, host.hasSuffix(".tapsim.invalid") else { return false }
    let types = ["html": "text/html", "htm": "text/html", "css": "text/css", "js": "text/javascript", "mjs": "text/javascript", "json": "application/json", "svg": "image/svg+xml", "png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg", "gif": "image/gif", "webp": "image/webp", "woff": "font/woff", "woff2": "font/woff2", "ttf": "font/ttf", "otf": "font/otf", "mp4": "video/mp4", "mp3": "audio/mpeg"]
    if host.hasSuffix(".scheme.tapsim.invalid"), let scheme = request.url?.scheme, let handler = configuration.schemes[scheme] {
      let task = SchemeTask(request) { [weak self] r, data in
        guard let self else { return }
        let type = r?.mimeType ?? types[u.pathExtension.lowercased()]  // a style sheet without a type is one, and any other type isn't
        var data = data
        // The page's own full addresses have to take the detour too
        if ["text/html", "text/css", "text/javascript", "application/javascript"].contains(type ?? ""), let d = data, let t = String(data: d, encoding: .utf8) { data = Data(inside(type == "text/html" ? rules(inPage: t) : t).utf8) }
        var headers = (r as? HTTPURLResponse)?.allHeaderFields as? [String: String] ?? [:]
        for (k, v) in headers where k.lowercased() == "content-security-policy" { headers[k] = rules(v) }
        fulfil(data, type.map { t in (r?.textEncodingName).map { "\(t); charset=\($0)" } ?? t }, (r as? HTTPURLResponse)?.statusCode ?? 200, headers)
      }
      handler.webView(self, start: task)
      return true
    }
    let file = folders[host].map { $0.appendingPathComponent(u.path) }
    fulfil(file.flatMap { $0.standardizedFileURL.path.hasPrefix(folders[host]!.standardizedFileURL.path) ? try? Data(contentsOf: $0) : nil }, types[u.pathExtension.lowercased()] ?? "application/octet-stream")
    return true
  }
  private func dialog(_ p: [String: Any]) {
    let text = p["message"] as? String ?? "", frame = here()
    func answer(_ ok: Bool, _ text: String? = nil) { send("Page.handleJavaScriptDialog", text.map { ["accept": ok, "promptText": $0] } ?? ["accept": ok]) }
    guard let d = uiDelegate else { answer(false); return }
    switch p["type"] as? String {
    case "alert": d.webView(self, runJavaScriptAlertPanelWithMessage: text, initiatedByFrame: frame) { answer(true) }
    case "confirm": d.webView(self, runJavaScriptConfirmPanelWithMessage: text, initiatedByFrame: frame) { answer($0) }
    case "prompt": d.webView(self, runJavaScriptTextInputPanelWithPrompt: text, defaultText: p["defaultPrompt"] as? String, initiatedByFrame: frame) { answer($0 != nil, $0) }
    default: answer(true)
    }
  }

  // MARK: Scripts

  private var installed: [String] = []
  func installScripts() {
    guard page != nil else { return }
    for id in installed { send("Page.removeScriptToEvaluateOnNewDocument", ["identifier": id]) }
    installed = []
    let c = configuration.userContentController
    let names = String(decoding: (try? JSONSerialization.data(withJSONObject: Array(c.handlers.keys).sorted())) ?? Data("[]".utf8), as: UTF8.self)
    let bridge = """
      (() => {
        // WebKit has no service workers in pages that a WKURLSchemeHandler answers
        if (location.host.endsWith('.scheme.tapsim.invalid')) delete Navigator.prototype.serviceWorker;
        const post = window._tapsimPost; if (!post) return;
        const w = window.webkit = window.webkit || {}, h = w.messageHandlers = {};
        const s = window._tapsim = window._tapsim || {n: 0, waiting: {}};
        s.reply = (id, ok, v) => { const p = s.waiting[id]; delete s.waiting[id]; if (p) p[ok ? 0 : 1](ok ? v : new Error(v)); };
        for (const name of \(names)) h[name] = {postMessage: v => new Promise((yes, no) => { const id = ++s.n; s.waiting[id] = [yes, no]; post(JSON.stringify({name, id, body: v === undefined ? null : v})); })};
        if (window !== window.top || s.watches) return; s.watches = true;
        const field = e => e && (e.isContentEditable || e.tagName === 'TEXTAREA' || e.tagName === 'INPUT' && !['button','checkbox','radio','submit','reset','range','color','file','image','hidden','date','time'].includes(e.type));
        addEventListener('focusin', e => { if (field(e.target)) post(JSON.stringify({focus: e.target.inputMode || e.target.type || 'text', line: e.target.tagName === 'INPUT'})); }, true);
        addEventListener('focusout', e => post(JSON.stringify({focus: null})), true);
        const title = () => post(JSON.stringify({title: document.title}));
        const theme = () => { const m = document.querySelector('meta[name=theme-color]'); if (!m) return; const d = document.createElement('i'); d.style.color = m.content; document.documentElement.append(d); const c = getComputedStyle(d).color; d.remove(); post(JSON.stringify({theme: c.match(/[\\d.]+/g).map(Number)})); };
        const size = () => post(JSON.stringify({size: [document.documentElement.scrollWidth, document.documentElement.scrollHeight]}));
        addEventListener('DOMContentLoaded', () => { title(); theme(); size(); new MutationObserver(title).observe(document.head || document.documentElement, {childList: true, subtree: true, characterData: true}); new ResizeObserver(size).observe(document.documentElement); });
      })()
      """
    let scripts = [bridge] + c.userScripts.map { s in
      let once = s.isForMainFrameOnly ? "if (window === window.top) " : ""
      // The source runs as if it stood in the page, so its names are global
      // It runs in later pages too, whose addresses start with http or https
      let both = [inside(s.source, page: "http"), inside(s.source, page: "https")], same = both[0] == both[1]
      let text = String(decoding: (try? JSONSerialization.data(withJSONObject: same ? [both[0]] : both)) ?? Data("[\"\"]".utf8), as: UTF8.self)
      let run = "(0, eval)(\(text)[\(same ? "0" : "location.protocol === 'https:' ? 1 : 0")])"
      return s.injectionTime == .atDocumentStart ? once + run : once + "(document.readyState === 'loading' ? addEventListener('DOMContentLoaded', () => { \(run) }) : \(run))"
    }
    for s in scripts { send("Page.addScriptToEvaluateOnNewDocument", ["source": s]) { [weak self] r, _ in if let id = r["identifier"] as? String { self?.installed.append(id) } } }
    send("Runtime.evaluate", ["expression": bridge])  // handlers work in the page that is open, too
  }
  private func posted(_ m: [String: Any]) {
    if let name = m["name"] as? String {
      guard let h = configuration.userContentController.handlers[name] else { return }
      let c = configuration.userContentController, id = Int(Self.number(m["id"])), message = WKScriptMessage(body: m["body"] ?? NSNull(), name: name, webView: self, frame: here())
      switch h {
      case .plain(let h): h.userContentController(c, didReceive: message); run("_tapsim.reply(\(id), true, null)")
      case .reply(let h):
        h.userContentController(c, didReceive: message) { [weak self] v, error in
          let text = Self.json(error ?? v ?? NSNull()) ?? "null"
          self?.run("_tapsim.reply(\(id), \(error == nil), \(text))")
        }
      }
    } else if let t = m["title"] as? String { if t != title { title = t } }
    else if let c = m["theme"] as? [NSNumber], c.count >= 3 { themeColor = UIColor(red: c[0].doubleValue / 255, green: c[1].doubleValue / 255, blue: c[2].doubleValue / 255, alpha: c.count > 3 ? c[3].doubleValue : 1) }
    else if let s = m["size"] as? [NSNumber], s.count == 2 { pageSize = CGSize(width: s[0].doubleValue, height: s[1].doubleValue); measure() }
    else if m.keys.contains("focus") {
      field = m["focus"] as? String; isLine = m["line"] as? Bool ?? false
      if field == nil { DispatchQueue.main.async { if self.field == nil, self.isFirstResponder { _ = self.resignFirstResponder() } } }
      else if isFirstResponder { reloadInputViews() } else { _ = becomeFirstResponder() }
    }
  }
  private static func json(_ v: Any) -> String? {
    if let u = v as? URL { return json(u.absoluteString) }
    guard JSONSerialization.isValidJSONObject([v]), let d = try? JSONSerialization.data(withJSONObject: [v]) else { return nil }
    return String(String(decoding: d, as: UTF8.self).dropFirst().dropLast())
  }
  /*@nonobjc*/ func evaluate(_ expression: String, waits: Bool, _ done: ((Any?, (any Error)?) -> Void)?) {
    guard Browser.shared.isRunning else { DispatchQueue.main.async { done?(nil, WKError(.webViewInvalidated, "There is no Chromium to run scripts in.")) }; return }
    ready {
      self.send("Runtime.evaluate", ["expression": self.inside(expression), "returnByValue": true, "awaitPromise": waits, "userGesture": true]) { r, failure in
        let result = r["result"] as? [String: Any]
        if let e = r["exceptionDetails"] as? [String: Any] {
          let text = (e["exception"] as? [String: Any])?["description"] as? String ?? (e["exception"] as? [String: Any])?["value"].map { "\($0)" } ?? e["text"] as? String ?? ""
          done?(nil, WKError(.javaScriptExceptionOccurred, String(text.split(separator: "\n").first ?? "")))
        } else if failure != nil || ["function", "symbol", "bigint"].contains(result?["type"] as? String ?? "") {
          done?(nil, WKError(.javaScriptResultTypeIsUnsupported))
        } else {
          let v = result?["value"]
          done?(v, nil)
        }
      }
    }
  }
  /*@objc(evaluateJavaScript:completionHandler:)*/ @preconcurrency open func evaluateJavaScript(_ javaScriptString: String, completionHandler: (@MainActor @Sendable (Any?, (any Error)?) -> Void)? = nil) { evaluate(javaScriptString, waits: false, completionHandler) }
  @preconcurrency open func evaluateJavaScript(_ javaScript: String, in frame: WKFrameInfo? = nil, in contentWorld: WKContentWorld, completionHandler: (@MainActor @Sendable (Result<Any, any Error>) -> Void)? = nil) {
    evaluate(javaScript, waits: false) { v, e in completionHandler?(e.map { .failure($0) } ?? .success(v ?? NSNull())) }
  }
  @discardableResult open func evaluateJavaScript(_ javaScriptString: String) async throws -> Any? {
    let r: Result<Any?, any Error> = await withCheckedContinuation { c in evaluate(javaScriptString, waits: false) { v, e in nonisolated(unsafe) let r: Result<Any?, any Error> = e.map { .failure($0) } ?? .success(v); c.resume(returning: r) } }
    return try r.get()
  }
  @discardableResult open func evaluateJavaScript(_ javaScript: String, in frame: WKFrameInfo? = nil, contentWorld: WKContentWorld) async throws -> Any? { try await evaluateJavaScript(javaScript) }
  private func function(_ body: String, _ arguments: [String: Any]) -> String {
    let all = arguments.sorted { $0.key < $1.key }
    return "(async function(\(all.map(\.key).joined(separator: ", "))) {\n\(body)\n})(\(all.map { Self.json($0.value) ?? "null" }.joined(separator: ", ")))"
  }
  @preconcurrency open func callAsyncJavaScript(_ functionBody: String, arguments: [String: Any] = [:], in frame: WKFrameInfo? = nil, in contentWorld: WKContentWorld, completionHandler: (@MainActor @Sendable (Result<Any, any Error>) -> Void)? = nil) {
    evaluate(function(functionBody, arguments), waits: true) { v, e in completionHandler?(e.map { .failure($0) } ?? .success(v ?? NSNull())) }
  }
  /// The name that Objective-C's own method has in Swift.
  @preconcurrency public func __callAsyncJavaScript(_ functionBody: String, arguments: [String: Any]?, inFrame frame: WKFrameInfo?, in contentWorld: WKContentWorld, completionHandler: (@MainActor @Sendable (Any?, (any Error)?) -> Void)? = nil) {
    evaluate(function(functionBody, arguments ?? [:]), waits: true) { v, e in completionHandler?(e == nil ? v ?? NSNull() : nil, e) }
  }
  @discardableResult open func callAsyncJavaScript(_ functionBody: String, arguments: [String: Any] = [:], in frame: WKFrameInfo? = nil, contentWorld: WKContentWorld) async throws -> Any? {
    let text = function(functionBody, arguments)
    let r: Result<Any?, any Error> = await withCheckedContinuation { c in evaluate(text, waits: true) { v, e in nonisolated(unsafe) let r: Result<Any?, any Error> = e.map { .failure($0) } ?? .success(v); c.resume(returning: r) } }
    return try r.get()
  }

  // MARK: Pictures and finding

  /*@objc(takeSnapshotWithConfiguration:completionHandler:)*/ @preconcurrency open func takeSnapshot(with configuration: WKSnapshotConfiguration?, completionHandler: @escaping @MainActor @Sendable (UIImage?, (any Error)?) -> Void) {
    ready { [self] in
      let r = (configuration?.rect).flatMap { $0.isNull ? nil : $0 } ?? CGRect(origin: .zero, size: viewport.size), scale = (configuration?.snapshotWidth).map { $0.doubleValue / r.width } ?? 1
      let at = scroller.pageOffset
      snapshots += 1
      send("Page.captureScreenshot", ["format": "png", "clip": ["x": r.minX + at.x, "y": r.minY + at.y, "width": r.width, "height": r.height, "scale": scale]]) { a, error in
        self.snapshots -= 1
        // Chromium draws the whole page for a snapshot in the snapshot's size, and sends that as the page's picture. This asks for the real one.
        if self.snapshots == 0, self.isStreaming { self.send("Page.stopScreencast"); self.isStreaming = false; self.stream() }
        let image = (a["data"] as? String).flatMap { Data(base64Encoded: $0) }.flatMap { UIImage(data: $0, scale: UIScreen.main.scale) }
        completionHandler(image, image == nil ? WKError(.unknown, error ?? "No picture") : nil)
      }
    }
  }
  open func takeSnapshot(configuration: WKSnapshotConfiguration?) async throws -> UIImage {
    let r: Result<UIImage, any Error> = await withCheckedContinuation { c in takeSnapshot(with: configuration) { i, e in nonisolated(unsafe) let r: Result<UIImage, any Error> = i.map { .success($0) } ?? .failure(e!); c.resume(returning: r) } }
    return try r.get()
  }
  @preconcurrency open func createPDF(configuration: WKPDFConfiguration = .init(), completionHandler: @escaping @MainActor @Sendable (Result<Data, any Error>) -> Void) {
    ready { [self] in
      send("Page.printToPDF", ["printBackground": true, "marginTop": 0, "marginBottom": 0, "marginLeft": 0, "marginRight": 0, "paperWidth": viewport.width / 96, "paperHeight": max(pageSize.height, viewport.height) / 96]) { r, error in
        completionHandler((r["data"] as? String).flatMap { Data(base64Encoded: $0) }.map { .success($0) } ?? .failure(WKError(.unknown, error ?? "No PDF")))
      }
    }
  }
  open func pdf(configuration: WKPDFConfiguration = .init()) async throws -> Data { try await withCheckedContinuation { c in createPDF(configuration: configuration) { c.resume(returning: $0) } }.get() }
  @preconcurrency open func find(_ string: String, configuration: WKFindConfiguration = .init(), completionHandler: @escaping @MainActor @Sendable (WKFindResult) -> Void) {
    evaluate("window.find(\(Self.json(string) ?? "''"), \(configuration.caseSensitive), \(configuration.backwards), \(configuration.wraps))", waits: false) { v, _ in completionHandler(WKFindResult(v as? Bool ?? false)) }
  }
  @preconcurrency open func closeAllMediaPresentations(completionHandler: (@MainActor @Sendable () -> Void)? = nil) { completionHandler?() }
  /// Pauses what plays now, or lets it go on. A page can still start something new while suspended.
  @preconcurrency open func setAllMediaPlaybackSuspended(_ suspended: Bool, completionHandler: (@MainActor @Sendable () -> Void)? = nil) {
    evaluate(suspended ? "document.querySelectorAll('video,audio').forEach(e => { if (!e.paused) { e.pause(); e.simSuspended = true } })"
      : "document.querySelectorAll('video,audio').forEach(e => { if (e.simSuspended) { e.simSuspended = false; e.play() } })", waits: false) { _, _ in completionHandler?() }
  }
  /// What the videos and sounds on the page do now.
  @preconcurrency open func requestMediaPlaybackState(completionHandler: @escaping @MainActor @Sendable (WKMediaPlaybackState) -> Void) {
    evaluate("(() => { const all = [...document.querySelectorAll('video,audio')]; return all.some(e => e.simSuspended) ? 3 : all.some(e => !e.paused && !e.ended) ? 1 : all.some(e => e.currentTime > 0) ? 2 : 0 })()", waits: false) { v, _ in
      completionHandler(WKMediaPlaybackState(rawValue: (v as? NSNumber)?.intValue ?? 0) ?? .none)
    }
  }
  open func requestMediaPlaybackState() async -> WKMediaPlaybackState { await withCheckedContinuation { c in requestMediaPlaybackState { c.resume(returning: $0) } } }
  /// Parts of the page under the app's own bars. Kept for the app to read: the page isn't told.
  open var obscuredContentInsets: UIEdgeInsets { get { obscured } set { obscured = newValue } }
  @preconcurrency open func pauseAllMediaPlayback(completionHandler: (@MainActor @Sendable () -> Void)? = nil) { evaluate("document.querySelectorAll('video,audio').forEach(e => e.pause())", waits: false) { _, _ in completionHandler?() } }

  // MARK: Touches and typing

  private var fingers: [UITouch: Int] = [:]
  fileprivate func touch(_ type: String, _ touches: Set<UITouch>, _ event: UIEvent?) {
    for t in touches where type == "touchStart" { fingers[t] = (0..<10).first { !fingers.values.contains($0) } ?? 9 }
    let over = type == "touchEnd" ? touches : []
    let down = (event?.allTouches ?? touches).filter { fingers[$0] != nil && !over.contains($0) }
    let points: [[String: Any]] = type == "touchCancel" ? [] : down.map { let p = $0.location(in: picture); return ["x": p.x / zoom, "y": p.y / zoom, "id": fingers[$0]!] }
    send("Input.dispatchTouchEvent", ["type": type, "touchPoints": points])
    if type == "touchEnd" || type == "touchCancel" { for t in touches { fingers[t] = nil } }
  }
  fileprivate func scroll(to p: CGPoint) { run("scrollTo(\(p.x / zoom), \(p.y / zoom))") }
  /// How large the page is shown. One made for desktop screens is 980 wide and shrunk to fit.
  private var zoom: CGFloat = 1, pageSize = CGSize.zero
  private func measure() { scroller.contentSize = CGSize(width: max(pageSize.width * zoom, viewport.width), height: pageSize.height * zoom) }

  private var field: String?, isLine = false
  open override var canBecomeFirstResponder: Bool { true }
  open var hasText: Bool { true }
  open var keyboardType: UIKeyboardType {
    get { switch field { case "email": .emailAddress; case "url": .URL; case "tel": .phonePad; case "number", "decimal": .decimalPad; case "numeric": .numberPad; case "search": .webSearch; default: .default } }
    set {}
  }
  open func insertText(_ text: String) {
    if text == "\n" {
      for type in ["rawKeyDown", "char", "keyUp"] { send("Input.dispatchKeyEvent", ["type": type, "key": "Enter", "code": "Enter", "windowsVirtualKeyCode": 13].merging(type == "char" ? ["text": "\r"] : [:]) { a, _ in a }) }
    } else { send("Input.insertText", ["text": text]) }
  }
  open func deleteBackward() { for type in ["rawKeyDown", "keyUp"] { send("Input.dispatchKeyEvent", ["type": type, "key": "Backspace", "code": "Backspace", "windowsVirtualKeyCode": 8]) } }
  @discardableResult open override func resignFirstResponder() -> Bool {
    if field != nil { field = nil; run("document.activeElement && document.activeElement.blur()") }
    return super.resignFirstResponder()
  }
  open override func didMoveToWindow() {
    super.didMoveToWindow()
    stream()
    guard window != nil, tokens.isEmpty else { return }
    for name in [UIResponder.keyboardWillShowNotification, UIResponder.keyboardWillHideNotification] {
      tokens.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in
        nonisolated(unsafe) let note = note
        MainActor.assumeIsolated {
          guard let self, let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
          let bottom = self.convert(self.bounds, to: nil).maxY
          self.keyboard = note.name == UIResponder.keyboardWillHideNotification || !self.isFirstResponder ? 0 : max(0, bottom - end.minY)
          self.resize()
        }
      })
    }
  }
  private var tokens: [any NSObjectProtocol] = []
}

/// The picture of the page, which also takes its touches.
private final class PageView: UIView {
  weak var page: WKWebView?
  /// A layer of its own, because this class isn't rewritten, so its view counts as one that draws itself
  let shown = CALayer()
  override init(frame: CGRect) { super.init(frame: frame); isMultipleTouchEnabled = true; clipsToBounds = true; layer.addSublayer(shown) }
  required init?(coder: NSCoder) { fatalError() }
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { page?.touch("touchStart", touches, event) }
  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { page?.touch("touchMove", touches, event) }
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { page?.touch("touchEnd", touches, event) }
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { page?.touch("touchCancel", touches, event) }
}
/// Shows where the page is, and moves it when the app asks.
private final class Scroller: UIScrollView {
  weak var page: WKWebView?
  private var follows = false
  private(set) var pageOffset = CGPoint.zero
  func follow(_ p: CGPoint) {
    guard p != pageOffset else { return }
    pageOffset = p
    follows = true; defer { follows = false }
    super.contentOffset = CGPoint(x: p.x - adjustedContentInset.left, y: p.y - adjustedContentInset.top)
  }
  override var contentOffset: CGPoint {
    get { super.contentOffset }
    set {
      super.contentOffset = newValue
      guard !follows else { return }
      let p = CGPoint(x: newValue.x + adjustedContentInset.left, y: newValue.y + adjustedContentInset.top)
      if p != pageOffset { pageOffset = p; page?.scroll(to: p) }
    }
  }
  override func setContentOffset(_ offset: CGPoint, animated: Bool) { super.setContentOffset(offset, animated: animated); if animated { contentOffset = offset } }
  override func layoutSubviews() { super.layoutSubviews(); page?.resize() }
  override func adjustedContentInsetDidChange() { super.adjustedContentInsetDidChange(); page?.resize() }
}

private final class SchemeTask: NSObject, WKURLSchemeTask {
  let request: URLRequest
  private var response: URLResponse?, data = Data(), done: ((URLResponse?, Data?) -> Void)?
  init(_ r: URLRequest, _ done: @escaping (URLResponse?, Data?) -> Void) { request = r; self.done = done }
  func didReceive(_ response: URLResponse) { self.response = response }
  func didReceive(_ data: Data) { self.data += data }
  func didFinish() { done?(response, data); done = nil }
  func didFailWithError(_ error: any Error) {
    if Browser.logs { Browser.log("the app has no answer for \(request.url?.absoluteString ?? ""): \(error)", []) }
    done?(nil, nil); done = nil
  }
}

/*@nonobjc*/ extension WKWebView {
  /// Always without one: Chromium checks certificates itself.
  public var serverTrust: SecTrust? { nil }
}
