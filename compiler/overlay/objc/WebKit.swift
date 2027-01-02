// What a web view does where its delegate has no method. frameworks/Sources/WebKit calls these.
extension WKNavigationDelegate {
  func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, preferences p: WKWebpagePreferences, decisionHandler done: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
    if responds(to: NSSelectorFromString("webView:decidePolicyForNavigationAction:preferences:decisionHandler:")) { webView?(w, decidePolicyFor: a, preferences: p, decisionHandler: done) }
    else if responds(to: NSSelectorFromString("webView:decidePolicyForNavigationAction:decisionHandler:")) { webView?(w, decidePolicyFor: a) { done($0, p) } }
    else { done(.allow, p) }
  }
  func webView(_ w: WKWebView, decidePolicyFor r: WKNavigationResponse, decisionHandler done: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) {
    if responds(to: NSSelectorFromString("webView:decidePolicyForNavigationResponse:decisionHandler:")) { webView?(w, decidePolicyFor: r, decisionHandler: done) } else { done(.allow) }
  }
  func webView(_ w: WKWebView, didStartProvisionalNavigation n: WKNavigation!) { webView?(w, didStartProvisionalNavigation: n) }
  func webView(_ w: WKWebView, didReceiveServerRedirectForProvisionalNavigation n: WKNavigation!) { webView?(w, didReceiveServerRedirectForProvisionalNavigation: n) }
  func webView(_ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: any Error) { webView?(w, didFailProvisionalNavigation: n, withError: e) }
  func webView(_ w: WKWebView, didCommit n: WKNavigation!) { webView?(w, didCommit: n) }
  func webView(_ w: WKWebView, didFinish n: WKNavigation!) { webView?(w, didFinish: n) }
  func webView(_ w: WKWebView, didFail n: WKNavigation!, withError e: any Error) { webView?(w, didFail: n, withError: e) }
  func webViewWebContentProcessDidTerminate(_ w: WKWebView) { webViewWebContentProcessDidTerminate?(w) }
  func webView(_ w: WKWebView, navigationAction a: WKNavigationAction, didBecome d: WKDownload) { webView?(w, navigationAction: a, didBecome: d) }
  func webView(_ w: WKWebView, navigationResponse r: WKNavigationResponse, didBecome d: WKDownload) { webView?(w, navigationResponse: r, didBecome: d) }
}
extension WKDownloadDelegate {
  func downloadDidFinish(_ d: WKDownload) { downloadDidFinish?(d) }
  func download(_ d: WKDownload, didFailWithError e: any Error, resumeData r: Data?) { download?(d, didFailWithError: e, resumeData: r) }
}
extension WKUIDelegate {
  func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? { webView?(w, createWebViewWith: c, for: a, windowFeatures: f) ?? nil }
  func webViewDidClose(_ w: WKWebView) { webViewDidClose?(w) }
  func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor @Sendable () -> Void) {
    if webView?(w, runJavaScriptAlertPanelWithMessage: m, initiatedByFrame: f, completionHandler: done) == nil { done() }
  }
  func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor @Sendable (Bool) -> Void) {
    if webView?(w, runJavaScriptConfirmPanelWithMessage: m, initiatedByFrame: f, completionHandler: done) == nil { done(false) }
  }
  func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt p: String, defaultText t: String?, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor @Sendable (String?) -> Void) {
    if webView?(w, runJavaScriptTextInputPanelWithPrompt: p, defaultText: t, initiatedByFrame: f, completionHandler: done) == nil { done(nil) }
  }
}
// Swift doesn't see the initializers that an Objective-C subclass inherits from a class in Swift. A protocol's reach any subclass.
@_silgen_name("SIMMakeWebView") private func make(_ type: AnyClass, _ frame: UnsafePointer<CGRect>, _ settings: WKWebViewConfiguration) -> Unmanaged<AnyObject>
@MainActor @preconcurrency public protocol _WKWebViewMaking {}  // any type, because such an initializer can only replace "self" when it isn't sure to be an object
extension WKWebView: _WKWebViewMaking {}
extension _WKWebViewMaking {
  public init(frame: CGRect, configuration: WKWebViewConfiguration) {
    self = withUnsafePointer(to: frame) { make(Self.self as! AnyClass, $0, configuration).takeRetainedValue() as! Self }
  }
}

// SwiftUI has these for itself too, see SwiftUI/Host.swift.
/// A view that stands for an element of the accessibility tree and that nobody sees.
protocol _SIMAccessibilityRole: UIView { var _role: String { get } }
@MainActor func _simUseRole(_ v: any _SIMAccessibilityRole) {
  let role: @convention(block) (AnyObject) -> NSString? = { o in MainActor.assumeIsolated { ((o as? any _SIMAccessibilityRole)?._role).map { $0 as NSString } } }
  _ = class_addMethod(type(of: v), Selector("simAccessibilityRole"), imp_implementationWithBlock(role), "@@:")
}

// A private name that browsers set by key. They stop without it.
extension WKWebView {
  @objc var _viewScale: CGFloat { @objc(_viewScale) get { viewScale } @objc(_setViewScale:) set { viewScale = newValue } }
  @objc var _observedRenderingProgressEvents: UInt { @objc(_observedRenderingProgressEvents) get { observedRendering } @objc(_setObservedRenderingProgressEvents:) set { observedRendering = newValue } }
  /// The page has been laid out and drawn with its text. Chromium doesn't tell these apart from the first drawing.
  func tellRendered() {
    let name = Selector("_webView:renderingProgressDidChange:"), events = observedRendering & (1 << 1 | 1 << 6 | 1 << 7 | 1 << 8)
    guard events != 0, let d = navigationDelegate, let m = class_getInstanceMethod(object_getClass(d), name) else { return }
    unsafeBitCast(method_getImplementation(m), to: (@convention(c) (AnyObject, Selector, WKWebView, UInt) -> Void).self)(d, name, self, events)
  }
}
