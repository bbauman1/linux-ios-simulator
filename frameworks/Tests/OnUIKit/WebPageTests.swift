import SwiftUI
import UIKit
import _SwiftUI_UIKit
import WebKit
import _SwiftUI_UIKit
import _WebKit_SwiftUI

@MainActor private struct Refusing: WebPage.NavigationDeciding {
  mutating func decidePolicy(for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences) async -> WKNavigationActionPolicy { action.request.url?.path == "/no" ? .cancel : .allow }
}
private final class OwnWebView: WKWebView {
  var seen = ""
  override init(frame: CGRect, configuration: WKWebViewConfiguration) { super.init(frame: frame, configuration: configuration); seen = configuration.applicationNameForUserAgent ?? "" }
  required init?(coder: NSCoder) { fatalError() }
}
extension WKWebView {
  class func named(_ name: String) -> WKWebView {
    let c = WKWebViewConfiguration(); c.applicationNameForUserAgent = name
    return self.init(frame: CGRect(x: 0, y: 0, width: 9, height: 9), configuration: c)
  }
}
@main struct WebPageTests {
  @MainActor static func main() async throws {
    // Made from the class, as libraries do
    let own = OwnWebView.named("own"), plain = WKWebView.named("plain")
    same((own as? OwnWebView)?.seen, "own", "a subclass's own initializer"); same(own.configuration.applicationNameForUserAgent, "own", "its configuration")
    same(plain.configuration.applicationNameForUserAgent, "plain", "configuration"); same(plain.frame.width, 9, "frame")
    check(WKWebView(frame: .zero).configuration.applicationNameForUserAgent != "plain", "the next one has its own")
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
    // What plays on the page
    if let web {
      same(await web.requestMediaPlaybackState(), .none, "nothing to play")
      for (script, state) in [("paused', { value: false", WKMediaPlaybackState.playing), ("ended', { value: true", .none), ("currentTime', { value: 2", .paused)] {
        _ = try await page.callJavaScript("const a = document.querySelector('audio') ?? document.body.appendChild(document.createElement('audio')); Object.defineProperty(a, '\(script), configurable: true })")
        same(await web.requestMediaPlaybackState(), state, "\(state)")
      }
      await web.setAllMediaPlaybackSuspended(true); _ = try await page.callJavaScript("document.querySelector('audio').simSuspended = true")
      same(await web.requestMediaPlaybackState(), .suspended, "held back")
    }
    // Pages that were loaded ahead of time: any of them draws once it is shown, and knows where the bars are.
    let ahead = (0..<3).map { _ in WKWebView(frame: UIScreen.main.bounds) }
    for (n, view) in ahead.enumerated() {
      view.scrollView.contentInsetAdjustmentBehavior = .never
      view.loadHTMLString("<meta name=viewport content='width=device-width, viewport-fit=cover'><body style='background:rgb(\(n * 100), 0, 200)'><div id=a style='height:env(safe-area-inset-top)'>", baseURL: nil)
    }
    func wait(_ what: String, _ done: () async throws -> Bool) async throws {
      for _ in 0..<100 { if try await done() { return }; try await Task.sleep(for: .milliseconds(50)) }
      check(false, what)
    }
    for view in ahead { try await wait("loaded ahead") { !view.isLoading } }
    func picture(_ view: WKWebView) -> Any? { view.scrollView.subviews.lazy.compactMap { $0.layer.sublayers?.first?.contents }.first }
    let screen = UIWindow(frame: UIScreen.main.bounds), page0 = UIViewController(); screen.rootViewController = page0; screen.isHidden = false
    for view in ahead {
      check(picture(view) == nil, "no pictures while hidden")
      page0.view.addSubview(view); screen.layoutIfNeeded()
      try await wait("picture") { picture(view) != nil }
      let top = Int(view.safeAreaInsets.top.rounded())
      try await wait("safe area \(top)") { try await view.evaluateJavaScript("document.getElementById('a').offsetHeight") as? Int == top }
      view.removeFromSuperview()
    }
    // What is in a page has names and places in the accessibility tree. It is looked up when the tree is read.
    let named = ahead[0]
    page0.view.addSubview(named); screen.layoutIfNeeded()
    named.loadHTMLString("""
      <meta name=viewport content='width=device-width'><body style='margin:0'><h1>Plans</h1><a href='#x'>Terms</a> <button id=go disabled>Start <b>now</b></button>
      <input type=checkbox checked aria-label=Yearly><input placeholder=Mail><div style='cursor:pointer;height:50px'><p>Weekly</p></div><p style='display:none'>Gone</p>
      """, baseURL: nil)
    func parts(_ view: UIView) -> [UIView] { view.accessibilityLabel != nil && view.isAccessibilityElement ? [view] : view.subviews.flatMap(parts) }
    func read() -> [String] {
      NotificationCenter.default.post(name: Notification.Name("UISimWillReadAccessibilityTree"), object: nil)  // as UIKit does in a running app
      return parts(named).map { "\(($0 as? any _SIMAccessibilityRole)?._role ?? "") \($0.accessibilityLabel ?? "")\($0.accessibilityValue.map { "=" + $0 } ?? "")\($0.accessibilityTraits.contains(.notEnabled) ? " off" : "")" }
    }
    let wanted = ["heading Plans", "link Terms", "button Start now off", "switch Yearly=1", "textField Mail=Mail", "button Weekly"]
    try await wait("names") { !named.isLoading && read() == wanted }
    same(read(), wanted, "elements")
    same(parts(named).first { $0.accessibilityIdentifier == "go" }?.accessibilityLabel, "Start now", "identifier")
    same(parts(named).last?.bounds.height, 50, "place")
    // Pages get the stand-ins of iOS's fonts: code is as wide in every letter, and rounded and serif text differ from the default.
    named.loadHTMLString("<span id=a style='font:40px ui-monospace'>iiii</span><br><span id=b style='font:40px ui-monospace'>MMMM</span><br><span id=c style='font:40px ui-serif'>Hamburg</span><br><span id=d style='font:40px system-ui'>Hamburg</span>", baseURL: nil)
    try await wait("fonts") { try await named.evaluateJavaScript("document.getElementById('d') !== null") as? Bool == true }
    let widths = try await named.evaluateJavaScript("['a','b','c','d'].map(i => Math.round(document.getElementById(i).getBoundingClientRect().width))") as? [Int] ?? []
    check(widths.count == 4 && widths[0] == widths[1] && widths[2] != widths[3], "fonts \(widths)")
    // A page that shows an alert or is busy doesn't hold the app up for long.
    named.evaluateJavaScript("setTimeout(() => { const end = Date.now() + 1500; while (Date.now() < end); }, 0)", completionHandler: nil)
    try await Task.sleep(for: .milliseconds(300))
    let start = Date(); _ = read(); check(Date().timeIntervalSince(start) < 1, "a busy page")
    finish("WebPageTests")
  }
}
