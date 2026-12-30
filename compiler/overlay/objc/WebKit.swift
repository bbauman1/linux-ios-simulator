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
