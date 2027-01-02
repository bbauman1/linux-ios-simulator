// Pages that an app serves itself, under a scheme of its own.
import FoundationNetworking
import UIKit
import WebKit

private final class Files: NSObject, WKURLSchemeHandler {
  func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
    let url = task.request.url!, script = url.path.hasSuffix(".js"), look = url.path.hasSuffix("look")
    let text = script ? """
      const kind = "shelf:" === location.protocol ? 'app' : 'web';
      window.found = [location.protocol === 'shelf:', location.protocol !== 'shelf:', kind, location.href === 'shelf://home/index.html',
        isSecureContext, typeof crypto.randomUUID, 'serviceWorker' in navigator, 'shelf:' + 'x', window.early,
        getComputedStyle(document.documentElement).color, document.characterSet, new URL('/a', 'shelf://home/b/c').href === 'shelf://home/a', new Image().src = 'shelf://' + 'home/x'].join(' ');
      """ : look ? "html { color: rgb(1, 2, 3) }" : "<!doctype html><meta http-equiv=Content-Security-Policy content=\"default-src 'none'; style-src shelf:; script-src 'self' 'unsafe-eval'\"><title>Shelf</title><link rel=stylesheet href=/look><script src='app.js'></script>"
    // The page brings security rules, in its head and in a header. The style sheet has no type.
    if !look, !script { task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "text/html; charset=utf-8", "Content-Security-Policy": "style-src shelf://home; script-src shelf: 'unsafe-eval'"])!) }
    else { task.didReceive(URLResponse(url: url, mimeType: look ? nil : "text/javascript", expectedContentLength: text.utf8.count, textEncodingName: "utf-8")) }
    task.didReceive(Data(text.utf8)); task.didFinish()
  }
  func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}

private final class Retiring: NSObject, WKNavigationDelegate {
  var committed: WKNavigation?, asked: [String] = []
  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    asked.append(action.request.url?.absoluteString ?? "nothing"); decisionHandler(action.targetFrame?.isMainFrame == true ? .allow : .cancel)
  }
  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { committed = navigation }
}

@main struct WebSchemeTests {
  @MainActor static func main() async throws {
    let settings = WKWebViewConfiguration()
    settings.setURLSchemeHandler(Files(), forURLScheme: "shelf")
    settings.userContentController.addUserScript(WKUserScript(source: "window.early = location.protocol == 'shelf:' && /^shelf:\\/\\/home\\/index/.test(location.href)", injectionTime: .atDocumentStart, forMainFrameOnly: true))
    let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 300), configuration: settings)
    web.load(URLRequest(url: URL(string: "shelf://home/index.html")!))
    var found: String?
    for _ in 0..<200 where found == nil { try await Task.sleep(for: .milliseconds(50)); found = try? await web.evaluateJavaScript("window.found") as? String }
    let expected = "true false app true true function false shelf:x true rgb(1, 2, 3) UTF-8 true http://shelf.scheme.tapsim.invalid/home/x"  // the last one is put together by the script
    same(found, expected, "what the page sees")

    // A tab that comes back in a later run: its pages are there again, and going to them loads them
    func open(_ name: String, _ web: WKWebView, _ go: () -> Void) async throws {
      go()
      for _ in 0..<200 where web.isLoading || web.url?.lastPathComponent != name { try await Task.sleep(for: .milliseconds(50)) }
    }
    func list(_ web: WKWebView) -> String {
      let all = web.backForwardList, pages = all.backList + [all.currentItem].compactMap { $0 } + all.forwardList
      return pages.map { $0.url.lastPathComponent }.joined(separator: " ") + ", \(all.currentItem?.url.lastPathComponent ?? "none")"
    }
    let to = { (name: String, web: WKWebView) in _ = web.load(URLRequest(url: URL(string: "shelf://home/" + name)!)) }
    for name in ["one", "two", "three"] { try await open(name, web) { to(name, web) } }
    try await open("two", web) { web.goBack() }
    same(list(web), "index.html one two three, two", "pages of a tab")
    let later = WKWebView(frame: web.frame, configuration: settings)
    try await open("two", later) { to("two", later); later.interactionState = web.interactionState as? Data; to("two", later) }
    same(list(later), "index.html one two three, two", "pages that came back")
    try await open("one", later) { later.goBack() }
    same(list(later), "index.html one two three, one", "back to a page of before")
    try await open("two", later) { later.goForward() }
    try await open("three", later) { later.goForward() }
    same("\(list(later)) \(later.canGoForward)", "index.html one two three, three false", "forward again")
    try await open("one", later) { later.go(to: later.backForwardList.item(at: -2)!) }
    try await open("new", later) { to("new", later) }
    same(list(later), "index.html one new, new", "a new page ends the list")

    // An app that ends a page: out of the window, stopped, and then an empty page that counts once it is there
    let retiring = Retiring(); web.stopLoading(); web.removeFromSuperview(); web.navigationDelegate = retiring
    let end = web.load(URLRequest(url: URL(string: "about:blank")!))
    for _ in 0..<100 where retiring.committed == nil { try await Task.sleep(for: .milliseconds(50)) }
    check(retiring.committed != nil && retiring.committed === end, "an empty page is committed, \(retiring.asked)")
    finish("WebScheme")
  }
}
