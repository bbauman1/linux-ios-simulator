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
extension WKUIDelegate {
  func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
    webView?(w, createWebViewWith: c, for: a, windowFeatures: f) ?? nil
  }
  func webView(_ w: WKWebView, runJavaScriptAlertPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor @Sendable () -> Void) {
    if responds(to: NSSelectorFromString("webView:runJavaScriptAlertPanelWithMessage:initiatedByFrame:completionHandler:")) { webView?(w, runJavaScriptAlertPanelWithMessage: m, initiatedByFrame: f, completionHandler: done) } else { done() }
  }
  func webView(_ w: WKWebView, runJavaScriptConfirmPanelWithMessage m: String, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor @Sendable (Bool) -> Void) {
    if responds(to: NSSelectorFromString("webView:runJavaScriptConfirmPanelWithMessage:initiatedByFrame:completionHandler:")) { webView?(w, runJavaScriptConfirmPanelWithMessage: m, initiatedByFrame: f, completionHandler: done) } else { done(false) }
  }
  func webView(_ w: WKWebView, runJavaScriptTextInputPanelWithPrompt p: String, defaultText t: String?, initiatedByFrame f: WKFrameInfo, completionHandler done: @escaping @MainActor @Sendable (String?) -> Void) {
    if responds(to: NSSelectorFromString("webView:runJavaScriptTextInputPanelWithPrompt:defaultText:initiatedByFrame:completionHandler:")) { webView?(w, runJavaScriptTextInputPanelWithPrompt: p, defaultText: t, initiatedByFrame: f, completionHandler: done) } else { done(nil) }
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
