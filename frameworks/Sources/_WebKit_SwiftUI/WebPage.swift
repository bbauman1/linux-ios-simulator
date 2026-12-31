import FoundationNetworking
import Observation
@_exported import SwiftUI
@_exported import WebKit
import _SwiftUI_UIKit

/// A page that SwiftUI apps load and watch, new in iOS 26. A `WKWebView` does the work, also when no `WebView` shows it.
@MainActor @Observable public final class WebPage {
  public struct Configuration {
    public var websiteDataStore = WKWebsiteDataStore.default(), userContentController = WKUserContentController()
    public var applicationNameForUserAgent: String? = "Mobile/15E148", limitsNavigationsToAppBoundDomains = false, upgradeKnownHostsToHTTPS = true
    public var allowsInlinePredictions = false, supportsAdaptiveImageGlyph = false, loadsSubresources = true, suppressesIncrementalRendering = false
    public var defaultNavigationPreferences = NavigationPreferences()
    public enum MediaPlaybackBehavior: Hashable, Sendable { case automatic, allowsInlinePlayback, alwaysFullscreen }
    public var mediaPlaybackBehavior = MediaPlaybackBehavior.automatic, allowsAirPlayForMediaPlayback = true
    /// Kept, but pages have no camera, microphone or motion here, so nothing asks it.
    public var deviceSensorAuthorization = DeviceSensorAuthorization(decision: .prompt)
    @MainActor public init() {}
  }
  public struct DeviceSensorAuthorization {
    public enum Permission: Hashable, Sendable { case deviceOrientationAndMotion, mediaCapture(WKMediaCaptureType) }
    let decide: (Permission, FrameInfo, WKSecurityOrigin) async -> WKPermissionDecision
    public init(decision: WKPermissionDecision) { decide = { _, _, _ in decision } }
    public init(decisionHandler: @escaping (Permission, FrameInfo, WKSecurityOrigin) async -> WKPermissionDecision) { decide = decisionHandler }
  }
  public struct NavigationPreferences: Sendable {
    public enum ContentMode: Hashable, Sendable { case recommended, mobile, desktop }
    public var preferredContentMode = ContentMode.recommended, allowsContentJavaScript = true, isLockdownModeEnabled = false
    public init() {}
    @MainActor init(_ old: WKWebpagePreferences) {
      preferredContentMode = switch old.preferredContentMode { case .recommended: .recommended; case .mobile: .mobile; case .desktop: .desktop }
      (allowsContentJavaScript, isLockdownModeEnabled) = (old.allowsContentJavaScript, old.isLockdownModeEnabled)
    }
    @MainActor var preferences: WKWebpagePreferences {
      let new = WKWebpagePreferences()
      new.preferredContentMode = switch preferredContentMode { case .recommended: .recommended; case .mobile: .mobile; case .desktop: .desktop }
      (new.allowsContentJavaScript, new.isLockdownModeEnabled) = (allowsContentJavaScript, isLockdownModeEnabled)
      return new
    }
  }
  public enum NavigationEvent: Hashable, Sendable { case startedProvisionalNavigation, receivedServerRedirect, committed, finished }
  public enum NavigationError: Error { case failedProvisionalNavigation(any Error), pageClosed, webContentProcessTerminated, invalidURL }
  public struct FrameInfo {
    let info: WKFrameInfo
    @MainActor public var isMainFrame: Bool { info.isMainFrame }
    @MainActor public var request: URLRequest { info.request }
    @MainActor public var securityOrigin: WKSecurityOrigin { info.securityOrigin }
  }
  @MainActor public struct NavigationAction {
    let action: WKNavigationAction
    public var source: FrameInfo { FrameInfo(info: action.sourceFrame) }
    public var target: FrameInfo? { action.targetFrame.map { FrameInfo(info: $0) } }
    public var navigationType: WKNavigationType { action.navigationType }
    public var request: URLRequest { action.request }
    public var shouldPerformDownload: Bool { action.shouldPerformDownload }
  }
  @MainActor public struct NavigationResponse {
    let whole: WKNavigationResponse
    public var isForMainFrame: Bool { whole.isForMainFrame }
    public var response: URLResponse { whole.response }
    public var canShowMimeType: Bool { whole.canShowMIMEType }
  }
  @MainActor public protocol NavigationDeciding {
    mutating func decidePolicy(for action: NavigationAction, preferences: inout NavigationPreferences) async -> WKNavigationActionPolicy
    mutating func decidePolicy(for response: NavigationResponse) async -> WKNavigationResponsePolicy
  }
  /// The places before and after this one.
  public struct BackForwardList: Equatable {
    public struct Item: Equatable, Identifiable {
      public struct ID: Hashable, Sendable { let number: ObjectIdentifier }
      let item: WKBackForwardListItem
      public let id: ID, title: String?, url: URL, initialURL: URL
      @MainActor init(_ item: WKBackForwardListItem) { (self.item, id, title, url, initialURL) = (item, ID(number: ObjectIdentifier(item)), item.title, item.url, item.initialURL) }
      public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.title == b.title && a.url == b.url }
    }
    public private(set) var backList: [Item] = [], currentItem: Item?, forwardList: [Item] = []
    init() {}
    @MainActor init(_ list: WKBackForwardList) { (backList, currentItem, forwardList) = (list.backList.map(Item.init), list.currentItem.map(Item.init), list.forwardList.map(Item.init)) }
    public subscript(_ index: Int) -> Item? {
      if index == 0 { return currentItem }
      let list = index > 0 ? forwardList : backList.reversed(), place = abs(index) - 1
      return list.indices.contains(place) ? list[place] : nil
    }
  }
  public struct CSSMediaType: Hashable, RawRepresentable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let all = Self(rawValue: "all"), screen = Self(rawValue: "screen"), print = Self(rawValue: "print")
  }

  public private(set) var title = ""
  public private(set) var url: URL?
  public private(set) var isLoading = false
  public private(set) var estimatedProgress = 0.0
  public private(set) var hasOnlySecureContent = false
  public private(set) var themeColor: Color?
  public private(set) var backForwardList = BackForwardList()
  public var customUserAgent: String? { didSet { view.customUserAgent = customUserAgent } }
  public var mediaType: CSSMediaType? { didSet { view.mediaType = mediaType?.rawValue } }
  public var isInspectable = false
  public var isBlockedByScreenTime: Bool { false }
  public var isWritingToolsActive: Bool { false }

  @ObservationIgnored let view: WKWebView
  @ObservationIgnored private var watcher: Watcher!
  @ObservationIgnored private var tokens: [NSKeyValueObservation] = []
  @ObservationIgnored private var decider: (any NavigationDeciding)?
  private typealias Stream = AsyncThrowingStream<NavigationEvent, any Error>
  /// Who waits for one navigation, and who for all of them.
  @ObservationIgnored private var single: [ObjectIdentifier: Stream.Continuation] = [:]
  @ObservationIgnored private var every: [Int: Stream.Continuation] = [:]
  @ObservationIgnored private var count = 0

  public convenience init() { self.init(Configuration(), nil) }
  public convenience init(configuration: Configuration) { self.init(configuration, nil) }
  public convenience init(navigationDecider: some NavigationDeciding) { self.init(Configuration(), navigationDecider) }
  public convenience init(configuration: Configuration, navigationDecider: some NavigationDeciding) { self.init(configuration, navigationDecider) }
  private init(_ settings: Configuration, _ decider: (any NavigationDeciding)?) {
    let configuration = WKWebViewConfiguration()
    configuration.websiteDataStore = settings.websiteDataStore
    configuration.userContentController = settings.userContentController
    configuration.applicationNameForUserAgent = settings.applicationNameForUserAgent
    configuration.allowsInlineMediaPlayback = settings.mediaPlaybackBehavior == .allowsInlinePlayback
    configuration.allowsAirPlayForMediaPlayback = settings.allowsAirPlayForMediaPlayback
    configuration.defaultWebpagePreferences = settings.defaultNavigationPreferences.preferences
    view = WKWebView(frame: .zero, configuration: configuration)
    self.decider = decider
    watcher = Watcher(self)
    view.navigationDelegate = watcher
    view._refused = { [weak self] navigation, error in MainActor.assumeIsolated { self?.fail(navigation, error) } }
    // Each of them only tells when the page's value is another one.
    tokens = [
      view.observe(\.title) { [weak self] _, _ in MainActor.assumeIsolated { self?.look() } }, view.observe(\.url) { [weak self] _, _ in MainActor.assumeIsolated { self?.look() } },
      view.observe(\.isLoading) { [weak self] _, _ in MainActor.assumeIsolated { self?.look() } }, view.observe(\.estimatedProgress) { [weak self] _, _ in MainActor.assumeIsolated { self?.look() } },
      view.observe(\.themeColor) { [weak self] _, _ in MainActor.assumeIsolated { self?.look() } }]
  }
  isolated deinit {
    for one in single.values { one.finish(throwing: NavigationError.pageClosed) }
    for one in every.values { one.finish(throwing: NavigationError.pageClosed) }
  }
  fileprivate func look() {
    if title != view.title ?? "" { title = view.title ?? "" }
    if url != view.url { url = view.url }
    if isLoading != view.isLoading { isLoading = view.isLoading }
    if estimatedProgress != view.estimatedProgress { estimatedProgress = view.estimatedProgress }
    if hasOnlySecureContent != view.hasOnlySecureContent { hasOnlySecureContent = view.hasOnlySecureContent }
    let color = view.themeColor.map { Color(uiColor: $0) }, list = BackForwardList(view.backForwardList)
    if themeColor != color { themeColor = color }
    if backForwardList != list { backForwardList = list }
  }

  // MARK: Loading

  private func follow(_ navigation: WKNavigation?) -> Stream {
    Stream { waiting in
      guard let navigation else { return waiting.finish(throwing: NavigationError.invalidURL) }
      let id = ObjectIdentifier(navigation)
      single[id] = waiting
      waiting.onTermination = { [weak self] _ in Task { @MainActor in self?.single[id] = nil } }
    }
  }
  @discardableResult public func load(_ url: URL?) -> some AsyncSequence<NavigationEvent, any Error> { follow(url.flatMap { view.load(URLRequest(url: $0)) }) }
  @discardableResult public func load(_ request: URLRequest) -> some AsyncSequence<NavigationEvent, any Error> { follow(view.load(request)) }
  @discardableResult public func load(_ item: BackForwardList.Item) -> some AsyncSequence<NavigationEvent, any Error> { follow(view.go(to: item.item)) }
  @discardableResult public func load(_ data: Data, mimeType: String, characterEncoding: String.Encoding, baseURL: URL) -> some AsyncSequence<NavigationEvent, any Error> {
    let name = switch characterEncoding { case .isoLatin1: "iso-8859-1"; case .utf16: "utf-16"; case .windowsCP1252: "windows-1252"; default: "utf-8" }
    return follow(view.load(data, mimeType: mimeType, characterEncodingName: name, baseURL: baseURL))
  }
  @discardableResult public func load(html: String, baseURL: URL = URL(string: "about:blank")!) -> some AsyncSequence<NavigationEvent, any Error> { follow(view.loadHTMLString(html, baseURL: baseURL)) }
  @discardableResult public func load(simulatedRequest request: URLRequest, responseHTML: String) -> some AsyncSequence<NavigationEvent, any Error> { follow(view.loadSimulatedRequest(request, responseHTML: responseHTML)) }
  @discardableResult public func load(simulatedRequest request: URLRequest, response: URLResponse, responseData: Data) -> some AsyncSequence<NavigationEvent, any Error> { follow(view.loadSimulatedRequest(request, response: response, responseData: responseData)) }
  @discardableResult public func reload(fromOrigin: Bool = false) -> some AsyncSequence<NavigationEvent, any Error> { follow(fromOrigin ? view.reloadFromOrigin() : view.reload()) }
  public func stopLoading() { view.stopLoading() }
  /// Every navigation of the page, also those that a tap on a link starts.
  public var navigations: some AsyncSequence<NavigationEvent, any Error> {
    Stream { waiting in
      count += 1
      let id = count
      every[id] = waiting
      waiting.onTermination = { [weak self] _ in Task { @MainActor in self?.every[id] = nil } }
    }
  }
  fileprivate func tell(_ navigation: WKNavigation?, _ event: NavigationEvent) {
    look()
    for one in every.values { one.yield(event) }
    guard let navigation, let one = single[ObjectIdentifier(navigation)] else { return }
    one.yield(event)
    if event == .finished { one.finish() }
  }
  fileprivate func fail(_ navigation: WKNavigation?, _ error: any Error) {
    look()
    let own = NavigationError.failedProvisionalNavigation(error)
    for one in every.values { one.finish(throwing: own) }
    if let navigation { single[ObjectIdentifier(navigation)]?.finish(throwing: own) }
  }
  fileprivate func decide(_ action: WKNavigationAction, _ preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) {
    guard var asked = decider else { return (.allow, preferences) }
    var wanted = NavigationPreferences(preferences)
    let answer = await asked.decidePolicy(for: NavigationAction(action: action), preferences: &wanted)
    decider = asked
    return (answer, wanted.preferences)
  }
  fileprivate func decide(_ response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
    guard var asked = decider else { return response.canShowMIMEType ? .allow : .cancel }
    let answer = await asked.decidePolicy(for: NavigationResponse(whole: response))
    decider = asked
    return answer
  }

  // MARK: Scripts and media

  @discardableResult public func callJavaScript(_ functionBody: String, arguments: [String: Any] = [:], in frame: FrameInfo? = nil, contentWorld: WKContentWorld? = nil) async throws -> sending Any? {
    nonisolated(unsafe) let result = try await view.callAsyncJavaScript(functionBody, arguments: arguments, in: frame?.info, contentWorld: contentWorld ?? .page)
    return result
  }
  public func pauseAllMediaPlayback() async { view.pauseAllMediaPlayback() }
  public func closeAllMediaPresentations() async { view.closeAllMediaPresentations() }
}
extension WebPage.NavigationDeciding {
  public mutating func decidePolicy(for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy { .allow }
  public mutating func decidePolicy(for response: WebPage.NavigationResponse) async -> WKNavigationResponsePolicy { response.canShowMimeType ? .allow : .cancel }
}

private final class Watcher: NSObject, WKNavigationDelegate {
  weak var page: WebPage?
  init(_ page: WebPage) { self.page = page }
  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { page?.tell(navigation, .startedProvisionalNavigation) }
  func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) { page?.tell(navigation, .receivedServerRedirect) }
  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { page?.tell(navigation, .committed) }
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { page?.tell(navigation, .finished) }
  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { page?.fail(navigation, error) }
  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) { page?.fail(navigation, error) }
  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) { await page?.decide(action, preferences) ?? (.cancel, preferences) }
  func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy { await page?.decide(response) ?? .cancel }
}
