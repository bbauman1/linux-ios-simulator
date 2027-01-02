import FoundationNetworking
import UIKit
import WebKit

// Real pages in Chromium. Without a browser on the computer, only the messages about that are checked.
@main struct Test {
    @MainActor static func main() {
        // As in an app with a long name in a folder far down
        let long = NSTemporaryDirectory() + "/" + String(repeating: "folder/", count: 15); try? FileManager.default.createDirectory(atPath: long, withIntermediateDirectories: true); setenv("TMPDIR", long, 1)
        UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(App.self))
    }
}
class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = Page(); window!.makeKeyAndVisible(); return true
    }
}
class Page: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKURLSchemeHandler {
    var web: WKWebView!, log: [String] = [], messages: [String] = [], progress: [Double] = [], asked: [String] = [], finished: CheckedContinuation<Void, Never>?, token: NSKeyValueObservation?, titles: [String] = []
    override func loadView() {
        let c = WKWebViewConfiguration()
        c.userContentController.add(self, name: "app")
        c.userContentController.addUserScript(WKUserScript(source: "var early = 'yes'", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        c.userContentController.addUserScript(WKUserScript(source: "document.body.dataset.late = 'ok'", injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        c.setURLSchemeHandler(self, forURLScheme: "app")
        web = WKWebView(frame: .zero, configuration: c); web.navigationDelegate = self; web.uiDelegate = self
        view = web
        web.addObserver(self, forKeyPath: #keyPath(WKWebView.estimatedProgress), options: .new, context: nil)
        token = web.observe(\.title, options: [.new]) { [weak self] w, c in MainActor.assumeIsolated { self?.titles.append(w.title ?? "") } }
    }
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { if keyPath == "estimatedProgress" { progress.append(web.estimatedProgress) } }
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        asked.append("\(navigationAction.navigationType.rawValue) \(navigationAction.request.url!.absoluteString)")
        decisionHandler(["example.org", "callback"].contains(navigationAction.request.url?.host) ? .cancel : .allow)
    }
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { log.append("start") }
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) { log.append("commit") }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { log.append("finish"); finished?.resume(); finished = nil }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { log.append("failed \((error as NSError).code)"); finished?.resume(); finished = nil }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) { log.append(message); completionHandler(true) }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) { messages.append("\(message.name) \((message.body as? [String: Any])?["n"] as? Int ?? -1)") }
    var styles: [String] = []
    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        let css = task.request.url!.absoluteString.hasSuffix("css")
        if css { styles.append(task.request.url!.absoluteString) }
        let data = Data((css ? "p { color: rgb(1, 2, 3) }" : "<title>own</title><link rel=stylesheet href='app://host/a.css'><p id=p>scheme").utf8)
        task.didReceive(HTTPURLResponse(url: task.request.url!, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": css ? "text/css" : "text/html"])!); task.didReceive(data); task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}

    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); setvbuf(stdout, nil, _IONBF, 0); Task { await run() } }
    func wait(_ start: () -> Void) async { await withCheckedContinuation { finished = $0; start() } }
    func until(_ what: () -> Bool) async { for _ in 0..<100 { if what() { return }; try? await Task.sleep(nanoseconds: 30_000_000) } }
    func check(_ name: String, _ ok: Bool, _ detail: Any = "") { if !ok { failures += 1; print("FAILED \(name) \(detail)") } }
    var failures = 0
    func done() { print(failures == 0 ? "web: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1) }
    func value(_ s: String) async -> String { do { return "\(try await web.evaluateJavaScript(s) ?? "nil")" } catch { return "error \(error)" } }

    func run() async {
        for action in [#selector(WKWebView.reload), #selector(WKWebView.reloadFromOrigin), #selector(WKWebView.goBack), #selector(WKWebView.goForward), #selector(WKWebView.stopLoading)] {
            check("a button for \(action)", web.responds(to: action) && UIApplication.shared.sendAction(action, to: web, from: nil, for: nil))
        }
        let html = """
          <meta name=viewport content="width=device-width"><meta name=theme-color content="#ff0000"><title>First</title>
          <body style="margin:0"><div id=red style="height:100px;background:rgb(255,0,0)" onclick="document.title='tapped'"></div>
          <a id=a style="display:block;height:60px" href="https://example.org/x">link</a><input id=i style="display:block;height:60px;width:300px"><div style="height:3000px"></div>
          """
        await wait { web.loadHTMLString(html, baseURL: nil) }
        guard log != ["failed -1006"], log != ["failed \(NSURLErrorResourceUnavailable)"] else { print("web: no browser, skipped"); exit(0) }
        check("order", log == ["start", "commit", "finish"], log)
        check("title", web.title == "First" && titles.contains("First"), titles)
        check("url", web.url?.absoluteString == "about:blank", web.url as Any)
        check("progress", progress.last == 1 && progress.count >= 3 && !web.isLoading, progress)
        check("asked", asked == ["-1 about:blank"], asked)
        let early = await value("early"), late = await value("document.body.dataset.late"), wide = await value("innerWidth"), sum = await value("[1, {a: 2}].length"), bad = await value("nothing.here")
        check("scripts", early == "yes" && late == "ok", (early, late)); check("width", wide == "\(Int(web.bounds.width))", wide); check("result", sum == "2", sum); check("exception", bad.contains("ReferenceError"), bad)
        let slow = try? await web.callAsyncJavaScript("await new Promise(r => setTimeout(r, 10)); return a + 1", arguments: ["a": 4], contentWorld: .page) as? Int
        check("async script", slow == 5, slow as Any)
        _ = await value("webkit.messageHandlers.app.postMessage({n: 7}); 0"); await until { !messages.isEmpty }
        check("message", messages == ["app 7"], messages)
        await until { web.themeColor != nil }; check("theme", web.themeColor == UIColor(red: 1, green: 0, blue: 0, alpha: 1), web.themeColor as Any)
        let ok = await value("confirm('sure?')"); check("confirm", ok == "true" || ok == "1", ok); check("confirm asked", log.last == "sure?", log)

        // Pictures
        let shot = try? await web.takeSnapshot(configuration: nil)
        check("snapshot", shot.map { abs($0.size.width - web.bounds.width) < 1 } ?? false, shot?.size as Any)
        await until { red() }; check("on screen", red())
        // Scrolling, both ways
        web.scrollView.contentOffset = CGPoint(x: 0, y: 400 - web.scrollView.adjustedContentInset.top)
        var y = ""; for _ in 0..<50 { if y == "400" { break }; y = await value("scrollY") }; check("scroll from the app", y == "400", y)
        _ = try? await web.callAsyncJavaScript("await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))); scrollTo(0, 0)", contentWorld: .page); await until { web.scrollView.contentOffset.y == -web.scrollView.adjustedContentInset.top }
        check("scroll from the page", web.scrollView.contentOffset.y == -web.scrollView.adjustedContentInset.top, web.scrollView.contentOffset)
        check("content size", web.scrollView.contentSize.height > 3000, web.scrollView.contentSize)
        // A link to elsewhere, which the app refuses, and one for the app
        _ = await value("document.getElementById('a').click()"); await until { asked.count > 1 }; check("link", asked.last == "0 https://example.org/x", asked)
        _ = await value("location.href = 'myapp://callback?code=1'"); await until { asked.count > 2 }; check("app link", asked.last?.hasSuffix("myapp://callback?code=1") == true, asked)
        check("still there", web.title == "First")
        check("find is off", web.findInteraction == nil)
        web.isFindInteractionEnabled = true
        _ = await value("document.body.insertAdjacentHTML('beforeend', '<div>needle and nee<b>dle</b></div><p style=\"display:none\">needle</p><p>nee</p><p>dle NEEDLES</p>')")
        if let finder = web.findInteraction, let session = finder.delegate?.findInteraction(finder, sessionFor: web) {
            session.performSearch(query: "needle", options: nil); await until { session.resultCount > 0 }
            check("found", session.resultCount == 3 && session.highlightedResultIndex == 0, (session.resultCount, session.highlightedResultIndex))
            session.highlightNextResult(in: .backward); check("the last one", session.highlightedResultIndex == 2)
            let marked = await value("String([...CSS.highlights.get('tapsim-current')][0])"); check("marked", marked == "NEEDLE", marked)
            session.invalidateFoundResults(); let left = await value("CSS.highlights.size"); check("nothing marked", session.resultCount == 0 && left == "0", left)
        } else { check("find is on", false) }
        web.isFindInteractionEnabled = false
        // The app's own scheme, and going back
        log = []; await wait { web.load(URLRequest(url: URL(string: "app://host/index.html")!)) }
        let color = await value("getComputedStyle(document.getElementById('p')).color")
        check("scheme", web.title == "own" && web.url?.absoluteString == "app://host/index.html", (web.title as Any, web.url as Any, log)); check("scheme's files", color == "rgb(1, 2, 3)", color)
        await until { web.canGoBack }; check("can go back", web.canGoBack && !web.canGoForward, web.backForwardList.backList)
        await wait { web.goBack() }; await until { web.canGoForward }; check("back", web.title == "First" && web.canGoForward, web.title as Any)
        // A page of the app's own HTML that uses the scheme without slashes
        await wait { web.loadHTMLString("<link rel=stylesheet href='App:Name=1.css'><p id=p>plain", baseURL: URL(string: "https://plain.example/")) }
        let plain = await value("getComputedStyle(document.getElementById('p')).color")
        check("scheme without slashes", plain == "rgb(1, 2, 3)" && styles.last?.lowercased() == "app:name=1.css", (plain, styles))
        // Files next to the page
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("site", isDirectory: true); try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? Data("document.title = 'from file'".utf8).write(to: folder.appendingPathComponent("a.js"))
        await wait { web.loadHTMLString("<script src=a.js></script>", baseURL: folder) }; check("file next to it", web.title == "from file", web.title as Any)
        try? Data("<title>file</title>".utf8).write(to: folder.appendingPathComponent("b.html"))
        await wait { web.loadFileURL(folder.appendingPathComponent("b.html"), allowingReadAccessTo: folder) }; check("file", web.title == "file" && web.url?.isFileURL == true, web.title as Any)
        // Cookies
        let store = web.configuration.websiteDataStore.httpCookieStore
        await store.setCookie(HTTPCookie(properties: [.name: "a", .value: "b", .domain: "example.com", .path: "/"])!)
        let set = await store.allCookies(); if let c = set.first(where: { $0.name == "a" }) { await store.deleteCookie(c) }; let left = await store.allCookies()
        check("cookies", set.contains { $0.name == "a" && $0.value == "b" } && !left.contains { $0.name == "a" }, (set, left))
        // An address that nobody answers
        log = []; await wait { web.load(URLRequest(url: URL(string: "http://127.0.0.1:59998/")!)) }; check("failure", log == ["start", "failed \(NSURLErrorCannotConnectToHost)"], log)
        done()
    }
    func red() -> Bool {
        let part = CGRect(x: 100, y: web.scrollView.adjustedContentInset.top + 50, width: 10, height: 10)
        let image = UIGraphicsImageRenderer(bounds: part).image { _ in web.drawHierarchy(in: web.bounds, afterScreenUpdates: true) }
        let g = image.cgImage!, data = [UInt8](g.dataProvider!.data! as Data), at = 5 * g.bytesPerRow + 20
        let blueFirst = g.byteOrderInfo == .order32Little  // as iOS makes pictures
        return data[at + (blueFirst ? 2 : 0)] > 240 && data[at + 1] < 20 && data[at + (blueFirst ? 0 : 2)] < 20
    }
}
