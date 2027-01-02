// What a page's files do: the app is asked about the answer, and gets those that it wants to save.
import FoundationNetworking
import Glibc
import UIKit
import WebKit

/// Answers a few addresses on this machine.
private func serve() -> UInt16 {
  let s = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
  var a = sockaddr_in(); a.sin_family = sa_family_t(AF_INET); a.sin_addr.s_addr = inet_addr("127.0.0.1")
  var size = socklen_t(MemoryLayout<sockaddr_in>.size)
  withUnsafeMutablePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(s, $0, size); listen(s, 9); getsockname(s, $0, &size) } }
  Thread.detachNewThread {
    while true {
      let c = accept(s, nil, nil); guard c >= 0 else { return }
      Thread.detachNewThread {
        var text = [UInt8](repeating: 0, count: 8192); let n = max(0, read(c, &text, text.count)), asked = String(decoding: text[..<n], as: UTF8.self)
        let path = asked.split(separator: " ").dropFirst().first.map(String.init) ?? "/"
        let (type, more, body) = switch path {
        case "/seeds.zip": ("application/zip", "", asked.contains("Cookie: herb=mint") ? "packed" : "no cookie")
        case "/list": ("text/plain", "Content-Disposition: attachment; filename=\"my list.txt\"\r\n", "basil")
        default: ("text/html", "Set-Cookie: herb=mint; Path=/\r\n", "<title>Garden</title>")
        }
        let all = "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\n\(more)Content-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
        _ = Array(all.utf8).withUnsafeBytes { write(c, $0.baseAddress, $0.count) }; close(c)
      }
    }
  }
  return UInt16(bigEndian: a.sin_port)
}

/// Written with async methods, as many apps are.
private final class Saver: NSObject, WKNavigationDelegate, WKDownloadDelegate {
  var asked: [String] = [], failed: [Int] = [], saves = true, finished = false, place: URL?, error: (any Error)?
  func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy {
    asked.append("\(navigationResponse.response.url!.path) \(navigationResponse.canShowMIMEType)")
    return saves && navigationResponse.response.url!.path != "/" ? .download : .allow
  }
  func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { download.delegate = self }
  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) { failed.append((error as NSError).code) }
  func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String) async -> URL? {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    place = folder.appendingPathComponent(suggestedFilename); return place
  }
  func downloadDidFinish(_ download: WKDownload) { finished = true }
  func download(_ download: WKDownload, didFailWithError error: any Error, resumeData: Data?) { self.error = error }
}

@main struct WebDownloadTests {
  @MainActor static func main() async throws {
    let home = "http://127.0.0.1:\(serve())", web = WKWebView(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), app = Saver(); web.navigationDelegate = app
    func wait(_ ready: () -> Bool) async throws { for _ in 0..<200 where !ready() { try await Task.sleep(for: .milliseconds(50)) } }
    func open(_ path: String) { web.load(URLRequest(url: URL(string: home + path)!)) }
    open("/"); try await wait { web.title == "Garden" }
    open("/seeds.zip"); try await wait { app.finished || app.error != nil }
    same(try? String(contentsOf: app.place!, encoding: .utf8), "packed", "a file with the page's cookie")
    same(app.place?.lastPathComponent, "seeds.zip", "its name")
    app.finished = false
    open("/list"); try await wait { app.finished || app.error != nil }
    same(app.place?.lastPathComponent, "my list.txt", "the name that the server gives")
    same(app.failed, [102, 102], "the page doesn't change")
    same(web.url?.path, "/", "the page stays")
    app.saves = false
    open("/seeds.zip"); try await wait { app.failed.count == 3 }
    same(app.failed.last, 100, "a file that can't be shown")
    open("/list"); try await wait { web.url?.path == "/list" && !web.isLoading }
    same(try? await web.evaluateJavaScript("document.body.innerText") as? String, "basil", "an attachment that the app wants to show")
    same(app.asked, ["/ true", "/seeds.zip false", "/list true", "/seeds.zip false", "/list true"], "questions to the app")
  }
}
