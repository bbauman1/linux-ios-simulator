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
        getComputedStyle(document.documentElement).color].join(' ');
      """ : look ? "html { color: rgb(1, 2, 3) }" : "<!doctype html><title>Shelf</title><link rel=stylesheet href=look><script src='app.js'></script>"
    task.didReceive(URLResponse(url: url, mimeType: look ? nil : script ? "text/javascript" : "text/html", expectedContentLength: text.utf8.count, textEncodingName: "utf-8"))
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
    settings.userContentController.addUserScript(WKUserScript(source: "window.early = location.protocol == 'shelf:'", injectionTime: .atDocumentStart, forMainFrameOnly: true))
    let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 300), configuration: settings)
    web.load(URLRequest(url: URL(string: "shelf://home/index.html")!))
    var found: String?
    for _ in 0..<200 where found == nil { try await Task.sleep(for: .milliseconds(50)); found = try? await web.evaluateJavaScript("window.found") as? String }
    let expected = "true false app true true function false shelf:x true rgb(1, 2, 3)"
    same(found, expected, "what the page sees")

    // An app that ends a page: out of the window, stopped, and then an empty page that counts once it is there
    let retiring = Retiring(); web.stopLoading(); web.removeFromSuperview(); web.navigationDelegate = retiring
    let end = web.load(URLRequest(url: URL(string: "about:blank")!))
    for _ in 0..<100 where retiring.committed == nil { try await Task.sleep(for: .milliseconds(50)) }
    check(retiring.committed != nil && retiring.committed === end, "an empty page is committed, \(retiring.asked)")
    finish("WebScheme")
  }
}
