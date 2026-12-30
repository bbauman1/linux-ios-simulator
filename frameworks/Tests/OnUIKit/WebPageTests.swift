import SwiftUI
import UIKit
import _SwiftUI_UIKit
import WebKit
import _SwiftUI_UIKit
import _WebKit_SwiftUI

@MainActor private struct Refusing: WebPage.NavigationDeciding {
  mutating func decidePolicy(for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy { action.request.url?.path == "/no" ? .cancel : .allow }
}
@main struct WebPageTests {
  @MainActor static func main() async throws {
    let page = WebPage(navigationDecider: Refusing())
    var events: [WebPage.NavigationEvent] = []
    let base = URL(string: "http://example.com/one")!
    for try await event in page.load(html: "<title>One</title><p id=a>Hello</p>", baseURL: base) { events.append(event) }
    same(events, [.startedProvisionalNavigation, .committed, .finished], "events")
    same(page.title, "One", "title"); check(!page.isLoading, "loading")
    let text = try await page.callJavaScript("return document.getElementById(id).textContent + n", arguments: ["id": "a", "n": 2])
    same(text as? String, "Hello2", "script")
    // Files, because going back loads the page again.
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("web-page-\(getpid())")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    for name in ["Two", "Three"] {
      let file = folder.appendingPathComponent(name + ".html")
      try "<title>\(name)</title>".write(to: file, atomically: true, encoding: .utf8)
      for try await _ in page.load(file) {}
    }
    same(page.title, "Three", "third title"); same(page.backForwardList.backList.last?.url.lastPathComponent, "Two.html", "back")
    if let item = page.backForwardList.backList.last { for try await _ in page.load(item) {} }
    same(page.title, "Two", "back again"); same(page.backForwardList.forwardList.count, 1, "forward")
    var failed = false
    do { for try await _ in page.load(URL?.none) {} } catch WebPage.NavigationError.invalidURL { failed = true }
    check(failed, "no address")
    failed = false
    do { for try await _ in page.load(URL(string: "http://example.com/no")) {} } catch WebPage.NavigationError.failedProvisionalNavigation { failed = true }
    check(failed, "refused")
    // On the screen: the page's view fills the one in SwiftUI, and moves to a new place.
    func shown(_ view: UIView) -> WKWebView? { view as? WKWebView ?? view.subviews.lazy.compactMap(shown).first }
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), host = UIHostingController(rootView: WebView(page).webViewContentBackground(.hidden).frame(width: 200, height: 100))
    window.rootViewController = host; window.isHidden = false; window.layoutIfNeeded()
    let web = shown(window); same(web?.bounds.size, CGSize(width: 200, height: 100), "size"); same(web?.backgroundColor, .clear, "background")
    finish("WebPageTests")
  }
}
