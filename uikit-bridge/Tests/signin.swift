import AuthenticationServices
import FoundationNetworking
import UIKit
import WebKit

// Signing in on a web page, against a small server in this process. Without a browser on the computer, nothing is checked.
@main class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = Page(); window!.makeKeyAndVisible(); return true
    }
}
/// `/` is a page that goes on to `/go`, which sends the browser to the app's own scheme.
func serve() -> UInt16 {
    let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
    var a = sockaddr_in(); a.sin_family = sa_family_t(AF_INET); a.sin_addr.s_addr = inet_addr("127.0.0.1")
    var size = socklen_t(MemoryLayout<sockaddr_in>.size)
    withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(s, $0, size); listen(s, 8); getsockname(s, $0, &size) } }
    Thread.detachNewThread {
        while true {
            let c = accept(s, nil, nil); if c < 0 { continue }
            var b = [UInt8](repeating: 0, count: 8192)
            let n = read(c, &b, b.count), path = String(decoding: b.prefix(max(n, 0)), as: UTF8.self).split(separator: " ").dropFirst().first ?? "/"
            let page = "<title>Sign in</title><script>setTimeout(() => location = '/go', 50)</script>"
            let answer = path == "/go" ? "HTTP/1.1 302 Found\r\nLocation: testapp://back?code=7\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                : "HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: \(page.utf8.count)\r\nConnection: close\r\n\r\n\(page)"
            _ = Array(answer.utf8).withUnsafeBytes { write(c, $0.baseAddress!, $0.count) }
            close(c)
        }
    }
    return UInt16(bigEndian: a.sin_port)
}
class Page: UIViewController, ASWebAuthenticationPresentationContextProviding, WKNavigationDelegate {
    var failures = 0, asked: [String] = [], ended: CheckedContinuation<Int, Never>?
    func check(_ name: String, _ ok: Bool, _ detail: Any = "") { if !ok { failures += 1; print("FAILED \(name) \(detail)") } }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { view.window! }
    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); setvbuf(stdout, nil, _IONBF, 0); Task { await run() } }
    func until(_ what: () -> Bool) async { for _ in 0..<150 { if what() { return }; try? await Task.sleep(nanoseconds: 30_000_000) } }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        asked.append(navigationAction.request.url!.absoluteString); decisionHandler(navigationAction.request.url!.scheme == "testapp" ? .cancel : .allow)
    }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { ended?.resume(returning: 0); ended = nil }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { ended?.resume(returning: (error as NSError).code); ended = nil }

    func run() async {
        guard WKWebView._canShowPages else { print("signin: no browser, skipped"); exit(0) }
        let home = URL(string: "http://127.0.0.1:\(serve())/")!
        func session(_ url: URL, _ isPrivate: Bool, _ done: @escaping (URL?, (any Error)?) -> Void) -> ASWebAuthenticationSession {
            let s = ASWebAuthenticationSession(url: url, callbackURLScheme: "testapp", completionHandler: done); s.presentationContextProvider = self; s.prefersEphemeralWebBrowserSession = isPrivate; return s
        }
        // A private session shows its page at once, and the page leads to the app
        for url in [home, home.appendingPathComponent("go")] {
            var got: (URL?, (any Error)?)?
            let s = session(url, true) { got = ($0, $1) }
            check("starts once", s.start() && !s.start()); await until { got != nil }
            check("signed in", got?.0?.absoluteString == "testapp://back?code=7" && got?.1 == nil, got as Any)
            await until { presentedViewController == nil }; check("sheet is gone", presentedViewController == nil)
        }
        // Others ask first
        var got: (URL?, (any Error)?)?
        let s = session(home, false) { got = ($0, $1) }
        s.start(); await until { presentedViewController is UIAlertController }
        let question = presentedViewController as? UIAlertController
        check("question", question?.title?.hasSuffix("Wants to Use “127.0.0.1” to Sign In") == true && question?.actions.map(\.title) == ["Cancel", "Continue"], question?.title as Any)
        s.cancel(); await until { got != nil }
        check("cancelled", got?.0 == nil && (got?.1 as? ASWebAuthenticationSessionError)?.code == .canceledLogin, got as Any)
        await until { presentedViewController == nil }

        // The same in a web view of the app's own. The page that loads right after is not disturbed.
        let web = WKWebView(frame: view.bounds); web.navigationDelegate = self; view.addSubview(web)
        let code = await withCheckedContinuation { ended = $0; web.load(URLRequest(url: home.appendingPathComponent("go"))) }
        check("redirect to the app", asked.last == "testapp://back?code=7" && code == 102, (asked, code))
        for i in 0..<5 {
            let code = await withCheckedContinuation { ended = $0; web.loadHTMLString("<title>\(i)</title>", baseURL: nil) }
            check("page \(i)", code == 0 && web.title == "\(i)", (code, web.title as Any))
            asked = []; _ = try? await web.evaluateJavaScript("location.href = 'testapp://link'; 0"); await until { asked.contains("testapp://link") }
        }
        print(failures == 0 ? "signin: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
