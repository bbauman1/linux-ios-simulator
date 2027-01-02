import Foundation
import FoundationNetworking
@_exported import UIKit

// MARK: Errors

public let WKErrorDomain = "WKErrorDomain"
public struct WKError: CustomNSError, Hashable, @unchecked Sendable {
  public enum Code: Int, Sendable {
    case unknown = 1, webContentProcessTerminated, webViewInvalidated, javaScriptExceptionOccurred, javaScriptResultTypeIsUnsupported, contentRuleListStoreCompileFailed, contentRuleListStoreLookUpFailed,
         contentRuleListStoreRemoveFailed, contentRuleListStoreVersionMismatch, attributedStringContentFailedToLoad, attributedStringContentLoadTimedOut, javaScriptInvalidFrameTarget, navigationAppBoundDomain,
         javaScriptAppBoundDomain, duplicateCredential, malformedCredential, credentialNotFound
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? WKError)?.code == code }
  }
  public let code: Code
  let message: String
  init(_ code: Code, _ message: String) { self.code = code; self.message = message }
  /// What the app gave, or an error from elsewhere that it wants to handle as this type
  private var given: NSError?
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.init(code, userInfo[NSLocalizedDescriptionKey] as? String ?? ""); if !userInfo.isEmpty { given = NSError(domain: WKErrorDomain, code: code.rawValue, userInfo: userInfo) } }
  public init(_nsError error: NSError) { self.init(Code(rawValue: error.code) ?? .unknown, error.localizedDescription); given = error }
  public var _nsError: NSError { given ?? NSError(domain: WKErrorDomain, code: code.rawValue, userInfo: errorUserInfo) }
  public var userInfo: [String: Any] { errorUserInfo }
  public static var errorDomain: String { WKErrorDomain }
  public var errorCode: Int { given?.code ?? code.rawValue }
  public var errorUserInfo: [String: Any] {
    if let given { return given.userInfo }
    return [NSLocalizedDescriptionKey: code == .javaScriptExceptionOccurred ? "A JavaScript exception occurred" : code == .javaScriptResultTypeIsUnsupported ? "JavaScript execution returned a result of an unsupported type" : message, "WKJavaScriptExceptionMessage": message]
  }
  public static let javaScriptExceptionOccurred = Code.javaScriptExceptionOccurred, javaScriptResultTypeIsUnsupported = Code.javaScriptResultTypeIsUnsupported, unknown = Code.unknown,
    webContentProcessTerminated = Code.webContentProcessTerminated, webViewInvalidated = Code.webViewInvalidated, contentRuleListStoreCompileFailed = Code.contentRuleListStoreCompileFailed, contentRuleListStoreLookUpFailed = Code.contentRuleListStoreLookUpFailed, contentRuleListStoreRemoveFailed = Code.contentRuleListStoreRemoveFailed, contentRuleListStoreVersionMismatch = Code.contentRuleListStoreVersionMismatch, attributedStringContentFailedToLoad = Code.attributedStringContentFailedToLoad, attributedStringContentLoadTimedOut = Code.attributedStringContentLoadTimedOut, javaScriptInvalidFrameTarget = Code.javaScriptInvalidFrameTarget, navigationAppBoundDomain = Code.navigationAppBoundDomain, javaScriptAppBoundDomain = Code.javaScriptAppBoundDomain, duplicateCredential = Code.duplicateCredential, malformedCredential = Code.malformedCredential, credentialNotFound = Code.credentialNotFound
}

// MARK: Navigation

/*@objc(WKNavigationType)*/ public enum WKNavigationType: Int, Sendable { case linkActivated = 0, formSubmitted, backForward, reload, formResubmitted, other = -1 }
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public enum WKNavigationActionPolicy: Int, Sendable { case cancel = 0, allow, download }
public enum WKNavigationResponsePolicy: Int, Sendable { case cancel = 0, allow, download }
public enum WKPermissionDecision: Int, Sendable { case prompt = 0, grant, deny }
public enum WKMediaCaptureType: Int, Sendable { case camera = 0, microphone, cameraAndMicrophone }
/// What the videos and sounds on a page do.
public enum WKMediaPlaybackState: Int, Sendable { case none = 0, playing, paused, suspended }
#endif
/*@objc(WKMediaCaptureState)*/ public enum WKMediaCaptureState: Int, Sendable { case none = 0, active, muted }

/*@objc(WKNavigation)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKNavigation: NSObject { public var effectiveContentMode: WKWebpagePreferences.ContentMode { .mobile } }
/*@objc(WKFrameInfo)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKFrameInfo: NSObject {
  public let isMainFrame: Bool, request: URLRequest
  public private(set) weak var webView: WKWebView?
  init(isMainFrame: Bool, request: URLRequest, webView: WKWebView?) { self.isMainFrame = isMainFrame; self.request = request; self.webView = webView }
  public var securityOrigin: WKSecurityOrigin { WKSecurityOrigin(request.url) }
}
/*@objc(WKSecurityOrigin)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKSecurityOrigin: NSObject {
  private var url: URL?
  open var `protocol`: String { url?.scheme ?? "" }
  open var host: String { url?.host ?? "" }
  open var port: Int { url?.port ?? 0 }
  convenience init(_ url: URL?) { self.init(); self.url = url }
}
/*@objc(WKNavigationAction)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKNavigationAction: NSObject {
  public let sourceFrame: WKFrameInfo, targetFrame: WKFrameInfo?, navigationType: WKNavigationType, request: URLRequest
  public let shouldPerformDownload: Bool, modifierFlags: UIKeyModifierFlags = []
  /// Every link is followed by a tap.
  public var buttonNumber: UIEvent.ButtonMask { navigationType == .linkActivated ? .primary : [] }
  init(source: WKFrameInfo, target: WKFrameInfo?, type: WKNavigationType, request: URLRequest, isDownload: Bool = false) { shouldPerformDownload = isDownload; sourceFrame = source; targetFrame = target; navigationType = type; self.request = request }
}
/*@objc(WKNavigationResponse)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKNavigationResponse: NSObject {
  public let isForMainFrame: Bool, response: URLResponse, canShowMIMEType: Bool
  init(isForMainFrame: Bool, response: URLResponse, canShow: Bool) { self.isForMainFrame = isForMainFrame; self.response = response; canShowMIMEType = canShow }
}
/*@objc(WKBackForwardListItem)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKBackForwardListItem: NSObject {
  public let url: URL, initialURL: URL, title: String?
  var id: Int  // the browser's number, or -1 for a page of an earlier run that wasn't opened again
  init(url: URL, initialURL: URL, title: String?, id: Int) { self.url = url; self.initialURL = initialURL; self.title = title; self.id = id }
}
/*@objc(WKBackForwardList)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKBackForwardList: NSObject {
  var items: [WKBackForwardListItem] = [], at = -1
  /// Set when the list came from an earlier run. The browser doesn't know those pages, so this list leads, and going to one of them
  /// loads it: `aim` is its place until it is there.
  var isRestored = false, aim: Int?

  /// Takes over what the browser says about its own list.
  func take(_ entries: [WKBackForwardListItem], current: Int) {
    guard isRestored else { items = entries; at = current; return }
    let known = Dictionary(entries.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
    let isReplaced = items.indices.contains(at) && items[at].id >= 0 && known[items[at].id] == nil  // by location.replace
    for (i, item) in items.enumerated() where item.id >= 0 {
      if let new = known[item.id] { items[i] = new } else { item.id = -1 }  // the browser forgot it when another page took its place
    }
    guard entries.indices.contains(current) else { return }
    let now = entries[current]
    if let i = items.firstIndex(where: { $0.id == now.id }) { at = i }
    else if let aim { items[aim] = now; at = aim; self.aim = nil }
    else if isReplaced || items.indices.contains(at) && items[at].id < 0 && items[at].url == now.url { items[at] = now }  // or loaded by its address
    else { items.replaceSubrange((at + 1)..., with: [now]); at += 1 }
  }
  /// What an app keeps of a tab: the addresses and titles of its pages.
  var state: Data? {
    guard items.indices.contains(at) else { return nil }
    return try? JSONSerialization.data(withJSONObject: ["at": at, "pages": items.map { ["url": $0.url.absoluteString, "title": $0.title ?? ""] }] as [String: Any])
  }
  func restore(_ state: Data) -> WKBackForwardListItem? {
    guard let all = (try? JSONSerialization.jsonObject(with: state)) as? [String: Any], let pages = all["pages"] as? [[String: String]], let at = all["at"] as? Int else { return nil }
    let items = pages.compactMap { p in p["url"].flatMap { URL(string: $0) }.map { WKBackForwardListItem(url: $0, initialURL: $0, title: p["title"], id: -1) } }
    guard items.count == pages.count, items.indices.contains(at) else { return nil }
    self.items = items; self.at = at; isRestored = true
    return items[at]
  }
  public var currentItem: WKBackForwardListItem? { item(at: 0) }
  public var backItem: WKBackForwardListItem? { item(at: -1) }
  public var forwardItem: WKBackForwardListItem? { item(at: 1) }
  public var backList: [WKBackForwardListItem] { at > 0 ? Array(items[..<at]) : [] }
  public var forwardList: [WKBackForwardListItem] { at + 1 < items.count ? Array(items[(at + 1)...]) : [] }
  open func item(at index: Int) -> WKBackForwardListItem? { items.indices.contains(at + index) ? items[at + index] : nil }
}

/// Linux Foundation has no authentication that a delegate can answer here, so pages use what the system trusts.
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
@MainActor @preconcurrency public protocol WKNavigationDelegate: NSObjectProtocol {
  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void)
  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, preferences: WKWebpagePreferences, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void)
  func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void)
  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy
  func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences)
  func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy
  func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!)
  func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!)
  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error)
  func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!)
  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!)
  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error)
  func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
  func webView(_ webView: WKWebView, respondTo challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
  func webViewWebContentProcessDidTerminate(_ webView: WKWebView)
  func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload)
  func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload)
}
// An app implements one form of each question. The defaults lead from one to the next, and the last one allows.
extension WKNavigationDelegate {
  @preconcurrency public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, preferences: WKWebpagePreferences, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy, WKWebpagePreferences) -> Void) {
    self.webView(webView, decidePolicyFor: navigationAction) { decisionHandler($0, preferences) }
  }
  @preconcurrency public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
    Task { @MainActor in decisionHandler(await self.webView(webView, decidePolicyFor: navigationAction, preferences: webView.configuration.defaultWebpagePreferences).0) }
  }
  public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, preferences: WKWebpagePreferences) async -> (WKNavigationActionPolicy, WKWebpagePreferences) {
    (await self.webView(webView, decidePolicyFor: navigationAction), preferences)
  }
  public func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy { .allow }
  @preconcurrency public func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) {
    Task { @MainActor in decisionHandler(await self.webView(webView, decidePolicyFor: navigationResponse)) }
  }
  public func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse) async -> WKNavigationResponsePolicy { .allow }
  public func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {}
  public func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {}
  public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {}
  public func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {}
  public func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {}
  public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {}
  @preconcurrency public func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping @MainActor @Sendable (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) { completionHandler(.performDefaultHandling, nil) }
  public func webView(_ webView: WKWebView, respondTo challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) { (.performDefaultHandling, nil) }
  public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {}
  public func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {}
  public func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {}
}
#endif
#if !SIM_OBJC_RUNTIME
public enum WKDownloadRedirectPolicy: Int, Sendable { case cancel = 0, allow }
#endif
/// The file is loaded apart from the page, without the page's cookies.
/*@objc(WKDownload)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKDownload: NSObject {
  public typealias RedirectPolicy = WKDownloadRedirectPolicy
  public private(set) var originalRequest: URLRequest?
  open weak var delegate: (any WKDownloadDelegate)?
  /// The page that the download came from
  open private(set) weak var webView: WKWebView?
  init(_ r: URLRequest?, from page: WKWebView) { originalRequest = r; webView = page }
  @preconcurrency open func cancel(_ completionHandler: (@MainActor @Sendable (Data?) -> Void)? = nil) { isOver = true; session?.invalidateAndCancel(); session = nil; completionHandler?(nil) }
  /// Counts the bytes that have come.
  public let progress = Progress(totalUnitCount: 0)
  private var session: URLSession?, isOver = false
  /// Called right after the app got the download, so that its delegate is set.
  func start() {
    DispatchQueue.main.async { [self] in
      guard let request = originalRequest, let store = webView?.configuration.websiteDataStore.httpCookieStore else { load(nil); return }
      store.getAllCookies { [self] all in load(request.url.map { u in all.filter { Self.fits($0, u) } }) }
    }
  }
  private static func fits(_ c: HTTPCookie, _ u: URL) -> Bool {
    let host = (u.host ?? "").lowercased(), domain = c.domain.lowercased(), path = u.path.isEmpty ? "/" : u.path
    return (domain.hasPrefix(".") ? ("." + host).hasSuffix(domain) : host == domain) && (!c.isSecure || u.scheme == "https")
      && (path == c.path || path.hasPrefix(c.path.hasSuffix("/") ? c.path : c.path + "/"))
  }
  private func load(_ cookies: [HTTPCookie]?) {
    do {
      guard var request = originalRequest, !isOver else { return }
      if let cookies, !cookies.isEmpty { for (k, v) in HTTPCookie.requestHeaderFields(with: cookies) { request.setValue(v, forHTTPHeaderField: k) } }
      let session = URLSession(configuration: .default, delegate: Loader(self), delegateQueue: nil)
      self.session = session
      session.downloadTask(with: request).resume()
      session.finishTasksAndInvalidate()
    }
  }
  private final class Loader: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    let download: WKDownload, progress: Progress
    private var file: URL?
    init(_ d: WKDownload) { download = d; progress = d.progress }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytes: Int64, totalBytesWritten written: Int64, totalBytesExpectedToWrite expected: Int64) {
      if progress.totalUnitCount != expected { progress.totalUnitCount = expected }
      progress.completedUnitCount = written
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
      // The session removes its file when this returns.
      let kept = FileManager.default.temporaryDirectory.appendingPathComponent("WKDownload-" + UUID().uuidString)
      if (try? FileManager.default.moveItem(at: location, to: kept)) != nil { file = kept }
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
      let file = file, response = task.response
      DispatchQueue.main.async { self.download.loaded(file, response, error) }
    }
  }
  private func loaded(_ file: URL?, _ response: URLResponse?, _ error: (any Error)?) {
    session = nil
    func drop() { if let file { try? FileManager.default.removeItem(at: file) } }
    guard !isOver, let delegate else { drop(); return }
    guard let file, let response else { drop(); delegate.download(self, didFailWithError: error ?? URLError(.unknown), resumeData: nil); return }
    var name = response.suggestedFilename ?? "Unknown"
    if name == "Unknown", let last = response.url?.lastPathComponent, last != "/", !last.isEmpty { name = last }  // Linux's Foundation looks at the headers only
    delegate.download(self, decideDestinationUsing: response, suggestedFilename: name) { place in
      guard let place, !self.isOver else { drop(); return }
      do { try FileManager.default.moveItem(at: file, to: place); self.delegate?.downloadDidFinish(self) } catch { drop(); self.delegate?.download(self, didFailWithError: error, resumeData: nil) }
    }
  }
}
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has it.
@MainActor @preconcurrency public protocol WKDownloadDelegate: NSObjectProtocol {
  func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping @MainActor @Sendable (URL?) -> Void)
  func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String) async -> URL?
  func download(_ download: WKDownload, decidedPolicyForHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest) async -> WKDownload.RedirectPolicy
  func downloadDidFinish(_ download: WKDownload)
  func download(_ download: WKDownload, didFailWithError error: any Error, resumeData: Data?)
}
extension WKDownloadDelegate {
  // An app writes one of these two.
  @preconcurrency public func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping @MainActor @Sendable (URL?) -> Void) {
    Task { @MainActor in completionHandler(await self.download(download, decideDestinationUsing: response, suggestedFilename: suggestedFilename)) }
  }
  public func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String) async -> URL? { nil }
  public func download(_ download: WKDownload, decidedPolicyForHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest) async -> WKDownload.RedirectPolicy { .allow }
  public func downloadDidFinish(_ download: WKDownload) {}
  public func download(_ download: WKDownload, didFailWithError error: any Error, resumeData: Data?) {}
}
#endif

// MARK: What a page asks the app to show

/*@objc(WKWindowFeatures)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKWindowFeatures: NSObject { public var menuBarVisibility: NSNumber?, statusBarVisibility: NSNumber?, toolbarsVisibility: NSNumber?, allowsResizing: NSNumber?, x: NSNumber?, y: NSNumber?, width: NSNumber?, height: NSNumber? }
/// The link under a finger. Nothing here shows a page's own menus yet, so the methods about them aren't called.
/*@objc(WKContextMenuElementInfo)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKContextMenuElementInfo: NSObject { public internal(set) var linkURL: URL? }
/// The names for previews by a firm press, from before iOS 13. They are never called.
/*@objc(WKPreviewElementInfo)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKPreviewElementInfo: NSObject { public internal(set) var linkURL: URL? }
/// What a page's file field accepts. Pages here don't open one yet, so the delegate isn't asked.
/*@objc(WKOpenPanelParameters)*/ @MainActor @preconcurrency open class WKOpenPanelParameters: NSObject {
  open var allowsMultipleSelection: Bool { false }
  open var allowsDirectories: Bool { false }
}

#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has them.
@MainActor @preconcurrency public protocol WKPreviewActionItem: UIPreviewActionItem { var identifier: String { get } }
@MainActor @preconcurrency public protocol WKUIDelegate: NSObjectProtocol {
  func webView(_ webView: WKWebView, shouldPreviewElement elementInfo: WKPreviewElementInfo) -> Bool
  func webView(_ webView: WKWebView, previewingViewControllerForElement elementInfo: WKPreviewElementInfo, defaultActions previewActions: [any WKPreviewActionItem]) -> UIViewController?
  func webView(_ webView: WKWebView, commitPreviewingViewController previewingViewController: UIViewController)
  func webView(_ webView: WKWebView, contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo, completionHandler: @escaping @MainActor @Sendable (UIContextMenuConfiguration?) -> Void)
  func webView(_ webView: WKWebView, contextMenuWillPresentForElement elementInfo: WKContextMenuElementInfo)
  func webView(_ webView: WKWebView, contextMenuForElement elementInfo: WKContextMenuElementInfo, willCommitWithAnimator animator: any UIContextMenuInteractionCommitAnimating)
  func webView(_ webView: WKWebView, contextMenuDidEndForElement elementInfo: WKContextMenuElementInfo)
  func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView?
  func webViewDidClose(_ webView: WKWebView)
  func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable () -> Void)
  func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (Bool) -> Void)
  func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (String?) -> Void)
  func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async
  func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async -> Bool
  func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo) async -> String?
  func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void)
  func webView(_ webView: WKWebView, requestGeolocationPermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void)
  func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable ([URL]?) -> Void)
}
extension WKUIDelegate {
  @preconcurrency public func webView(_ webView: WKWebView, requestGeolocationPermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void) { decisionHandler(.prompt) }
  @preconcurrency public func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable ([URL]?) -> Void) { completionHandler(nil) }
  public func webView(_ webView: WKWebView, shouldPreviewElement elementInfo: WKPreviewElementInfo) -> Bool { false }
  public func webView(_ webView: WKWebView, previewingViewControllerForElement elementInfo: WKPreviewElementInfo, defaultActions previewActions: [any WKPreviewActionItem]) -> UIViewController? { nil }
  public func webView(_ webView: WKWebView, commitPreviewingViewController previewingViewController: UIViewController) {}
  @preconcurrency public func webView(_ webView: WKWebView, contextMenuConfigurationForElement elementInfo: WKContextMenuElementInfo, completionHandler: @escaping @MainActor @Sendable (UIContextMenuConfiguration?) -> Void) { completionHandler(nil) }
  public func webView(_ webView: WKWebView, contextMenuWillPresentForElement elementInfo: WKContextMenuElementInfo) {}
  public func webView(_ webView: WKWebView, contextMenuForElement elementInfo: WKContextMenuElementInfo, willCommitWithAnimator animator: any UIContextMenuInteractionCommitAnimating) {}
  public func webView(_ webView: WKWebView, contextMenuDidEndForElement elementInfo: WKContextMenuElementInfo) {}
  public func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
  public func webViewDidClose(_ webView: WKWebView) {}
  @preconcurrency public func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable () -> Void) {
    Task { @MainActor in await self.webView(webView, runJavaScriptAlertPanelWithMessage: message, initiatedByFrame: frame); completionHandler() }
  }
  @preconcurrency public func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (Bool) -> Void) {
    Task { @MainActor in completionHandler(await self.webView(webView, runJavaScriptConfirmPanelWithMessage: message, initiatedByFrame: frame)) }
  }
  @preconcurrency public func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (String?) -> Void) {
    Task { @MainActor in completionHandler(await self.webView(webView, runJavaScriptTextInputPanelWithPrompt: prompt, defaultText: defaultText, initiatedByFrame: frame)) }
  }
  public func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async {}
  public func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async -> Bool { false }
  public func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo) async -> String? { nil }
  @preconcurrency public func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin, initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType, decisionHandler: @escaping @MainActor @Sendable (WKPermissionDecision) -> Void) { decisionHandler(.deny) }
}
#endif

// MARK: Settings

/*@objc(WKPreferences)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKPreferences: NSObject, NSCopying, NSSecureCoding {
  open var minimumFontSize: CGFloat = 0, javaScriptCanOpenWindowsAutomatically = false, isFraudulentWebsiteWarningEnabled = true, isTextInteractionEnabled = true, isElementFullscreenEnabled = false
  open var shouldPrintBackgrounds = false, isSiteSpecificQuirksModeEnabled = true, javaScriptEnabled = true
  public enum InactiveSchedulingPolicy: Int, Sendable { case suspend = 0, throttle, none }
  /// Pages without a window go on here, whatever this says.
  open var inactiveSchedulingPolicy = InactiveSchedulingPolicy.suspend
  public override nonisolated init() { super.init() }
  public nonisolated func copy(with zone: NSZone? = nil) -> Any { self }
  public nonisolated static var supportsSecureCoding: Bool { true }
  public nonisolated func encode(with coder: NSCoder) {
    MainActor.assumeIsolated {
      coder.encode(Double(minimumFontSize), forKey: "minimumFontSize"); coder.encode(javaScriptCanOpenWindowsAutomatically, forKey: "windows"); coder.encode(isFraudulentWebsiteWarningEnabled, forKey: "warnings")
      coder.encode(isTextInteractionEnabled, forKey: "text"); coder.encode(isElementFullscreenEnabled, forKey: "fullscreen"); coder.encode(shouldPrintBackgrounds, forKey: "backgrounds")
      coder.encode(isSiteSpecificQuirksModeEnabled, forKey: "quirks"); coder.encode(javaScriptEnabled, forKey: "scripts"); coder.encode(inactiveSchedulingPolicy.rawValue, forKey: "scheduling")
    }
  }
  public required nonisolated init?(coder: NSCoder) {
    super.init()
    MainActor.assumeIsolated {
      minimumFontSize = coder.decodeDouble(forKey: "minimumFontSize"); javaScriptCanOpenWindowsAutomatically = coder.decodeBool(forKey: "windows"); isFraudulentWebsiteWarningEnabled = coder.decodeBool(forKey: "warnings")
      isTextInteractionEnabled = coder.decodeBool(forKey: "text"); isElementFullscreenEnabled = coder.decodeBool(forKey: "fullscreen"); shouldPrintBackgrounds = coder.decodeBool(forKey: "backgrounds")
      isSiteSpecificQuirksModeEnabled = coder.decodeBool(forKey: "quirks"); javaScriptEnabled = coder.decodeBool(forKey: "scripts"); inactiveSchedulingPolicy = .init(rawValue: coder.decodeInteger(forKey: "scheduling")) ?? .suspend
    }
  }
  /// Settings that Apple doesn't document, such as developerExtrasEnabled, are accepted.
  /*override*/ open func setValue(_ value: Any?, forKey key: String) {}
}
/*@objc(WKWebpagePreferences)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKWebpagePreferences: NSObject {
  public enum ContentMode: Int, Sendable { case recommended = 0, mobile, desktop }
  open var preferredContentMode = ContentMode.recommended, allowsContentJavaScript = true, isLockdownModeEnabled = false
  public enum UpgradeToHTTPSPolicy: Int, Sendable { case keepAsRequested = 0, automaticFallbackToHTTP, userMediatedFallbackToHTTP, errorOnFailure }
  /// Kept, but a page is always loaded as asked.
  open var preferredHTTPSNavigationPolicy = UpgradeToHTTPSPolicy.keepAsRequested
  public override nonisolated init() { super.init() }
}
/*@objc(WKProcessPool)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKProcessPool: NSObject { public override nonisolated init() { super.init() } }
#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct WKAudiovisualMediaTypes: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let audio = Self(rawValue: 1), video = Self(rawValue: 2), all = Self(rawValue: .max)
}
public struct WKDataDetectorTypes: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let phoneNumber = Self(rawValue: 1), link = Self(rawValue: 2), address = Self(rawValue: 4), calendarEvent = Self(rawValue: 8), trackingNumber = Self(rawValue: 16), flightNumber = Self(rawValue: 32),
                    lookupSuggestion = Self(rawValue: 64), all = Self(rawValue: .max)
}
#endif
/*@objc(WKSelectionGranularity)*/ public enum WKSelectionGranularity: Int, Sendable { case dynamic = 0, character }
/*@objc(WKUserInterfaceDirectionPolicy)*/ public enum WKUserInterfaceDirectionPolicy: Int, Sendable { case content = 0, system }

/*@objc(WKWebViewConfiguration)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKWebViewConfiguration: NSObject, NSCopying {
  open var userContentController = WKUserContentController(), websiteDataStore = WKWebsiteDataStore.default(), preferences = WKPreferences(), defaultWebpagePreferences: WKWebpagePreferences! = WKWebpagePreferences()
  open var processPool = WKProcessPool()
  open var applicationNameForUserAgent: String? = "Mobile/15E148", suppressesIncrementalRendering = false, allowsAirPlayForMediaPlayback = true, allowsInlineMediaPlayback = false, allowsPictureInPictureMediaPlayback = true
  open var mediaTypesRequiringUserActionForPlayback: WKAudiovisualMediaTypes = .all, dataDetectorTypes: WKDataDetectorTypes = [], selectionGranularity = WKSelectionGranularity.dynamic
  open var ignoresViewportScaleLimits = false, limitsNavigationsToAppBoundDomains = false, upgradeKnownHostsToHTTPS = true, supportsAdaptiveImageGlyph = false, showsSystemScreenTimeBlockingView = true
  /// There is nothing here that suggests or rewrites text.
  open var allowsInlinePredictions = false, writingToolsBehavior: UIWritingToolsBehavior = .limited
  /// The browser extensions for the pages
  open var webExtensionController: WKWebExtensionController?
  var schemes: [String: any WKURLSchemeHandler] = [:]
  public override nonisolated init() { super.init() }
  public nonisolated func copy(with zone: NSZone? = nil) -> Any {
    MainActor.assumeIsolated {
      let c = WKWebViewConfiguration()
      c.userContentController = userContentController; c.websiteDataStore = websiteDataStore; c.preferences = preferences; c.defaultWebpagePreferences = defaultWebpagePreferences; c.schemes = schemes
      c.applicationNameForUserAgent = applicationNameForUserAgent; c.allowsInlineMediaPlayback = allowsInlineMediaPlayback; c.mediaTypesRequiringUserActionForPlayback = mediaTypesRequiringUserActionForPlayback; c.dataDetectorTypes = dataDetectorTypes
      c.allowsInlinePredictions = allowsInlinePredictions; c.writingToolsBehavior = writingToolsBehavior
      c.processPool = processPool; c.suppressesIncrementalRendering = suppressesIncrementalRendering; c.selectionGranularity = selectionGranularity
      c.allowsAirPlayForMediaPlayback = allowsAirPlayForMediaPlayback; c.allowsPictureInPictureMediaPlayback = allowsPictureInPictureMediaPlayback
      c.ignoresViewportScaleLimits = ignoresViewportScaleLimits; c.limitsNavigationsToAppBoundDomains = limitsNavigationsToAppBoundDomains; c.upgradeKnownHostsToHTTPS = upgradeKnownHostsToHTTPS
      c.supportsAdaptiveImageGlyph = supportsAdaptiveImageGlyph; c.showsSystemScreenTimeBlockingView = showsSystemScreenTimeBlockingView
      c.webExtensionController = webExtensionController
      return c
    }
  }
  open func setURLSchemeHandler(_ handler: (any WKURLSchemeHandler)?, forURLScheme scheme: String) { schemes[scheme.lowercased()] = handler }
  open func urlSchemeHandler(forURLScheme scheme: String) -> (any WKURLSchemeHandler)? { schemes[scheme.lowercased()] }
  /*override*/ open func setValue(_ value: Any?, forKey key: String) {}
}

/// Answers for addresses with a scheme of the app's own.
@MainActor @preconcurrency public protocol WKURLSchemeHandler: NSObjectProtocol {
  func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask)
  func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask)
}
@MainActor @preconcurrency public protocol WKURLSchemeTask: NSObjectProtocol {
  var request: URLRequest { get }
  func didReceive(_ response: URLResponse)
  func didReceive(_ data: Data)
  func didFinish()
  func didFailWithError(_ error: any Error)
}

// MARK: Scripts

/*@objc(WKUserScriptInjectionTime)*/ public enum WKUserScriptInjectionTime: Int, Sendable { case atDocumentStart = 0, atDocumentEnd }
/// Everything runs in the page's own world here.
/*@objc(WKContentWorld)*/ /*@objcMembers*/ @MainActor @preconcurrency public final class WKContentWorld: NSObject {
  public let name: String?
  init(_ name: String?) { self.name = name }
  public static let page = WKContentWorld(nil), defaultClient = WKContentWorld(nil)
  public static func world(name: String) -> WKContentWorld { WKContentWorld(name) }
}
/*@objc(WKUserScript)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKUserScript: NSObject, NSCopying {
  public let source: String, injectionTime: WKUserScriptInjectionTime, isForMainFrameOnly: Bool
  public init(source: String, injectionTime: WKUserScriptInjectionTime, forMainFrameOnly: Bool) { self.source = source; self.injectionTime = injectionTime; isForMainFrameOnly = forMainFrameOnly }
  /// Apple's class gets it from NSObject, so subclasses override it.
  public override init() { source = ""; injectionTime = .atDocumentStart; isForMainFrameOnly = false }
  public init(source: String, injectionTime: WKUserScriptInjectionTime, forMainFrameOnly: Bool, in contentWorld: WKContentWorld) { self.source = source; self.injectionTime = injectionTime; isForMainFrameOnly = forMainFrameOnly }
  public nonisolated func copy(with zone: NSZone? = nil) -> Any { self }
}
/*@objc(WKScriptMessage)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKScriptMessage: NSObject {
  public let body: Any, name: String, frameInfo: WKFrameInfo
  public private(set) weak var webView: WKWebView?
  public var world: WKContentWorld { .page }
  /// An empty one, as tests make it.
  public override init() { body = NSNull(); name = ""; frameInfo = WKFrameInfo(isMainFrame: true, request: URLRequest(url: URL(string: "about:blank")!), webView: nil); super.init() }
  init(body: Any, name: String, webView: WKWebView, frame: WKFrameInfo) { self.body = body; self.name = name; self.webView = webView; frameInfo = frame }
}
/*@objc(WKScriptMessageHandler)*/ @MainActor @preconcurrency public protocol WKScriptMessageHandler: NSObjectProtocol { /*@objc(userContentController:didReceiveScriptMessage:)*/ func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) }
@MainActor @preconcurrency public protocol WKScriptMessageHandlerWithReply: NSObjectProtocol {
  func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void)
  func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) async -> (Any?, String?)
}
extension WKScriptMessageHandlerWithReply {
  @preconcurrency public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void) {
    Task { @MainActor in let r = await self.userContentController(userContentController, didReceive: message); replyHandler(r.0, r.1) }
  }
  public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) async -> (Any?, String?) { (nil, "not implemented") }
}
/*@objc(WKUserContentController)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKUserContentController: NSObject {
  enum Handler { case plain(any WKScriptMessageHandler), reply(any WKScriptMessageHandlerWithReply) }
  public private(set) var userScripts: [WKUserScript] = []
  private(set) var handlers: [String: Handler] = [:]
  private struct Weak { weak var view: WKWebView? }
  private var views: [Weak] = []
  public override nonisolated init() { super.init() }
  func attach(_ v: WKWebView) { views.removeAll { $0.view == nil }; views.append(Weak(view: v)) }
  private func changed() { for v in views { v.view?.installScripts() } }
  open func addUserScript(_ script: WKUserScript) { userScripts.append(script); changed() }
  open func removeAllUserScripts() { userScripts = []; changed() }
  /*@objc(addScriptMessageHandler:name:)*/ open func add(_ handler: any WKScriptMessageHandler, name: String) {
    precondition(handlers[name] == nil, "Attempt to add script message handler with name '\(name)' when one already exists.")  // as at Apple
    handlers[name] = .plain(handler); changed()
  }
  /*@objc(addScriptMessageHandler:contentWorld:name:)*/ open func add(_ handler: any WKScriptMessageHandler, contentWorld: WKContentWorld, name: String) { add(handler, name: name) }
  open func addScriptMessageHandler(_ handler: any WKScriptMessageHandlerWithReply, contentWorld: WKContentWorld, name: String) { handlers[name] = .reply(handler); changed() }
  open func removeScriptMessageHandler(forName name: String) { handlers[name] = nil; changed() }
  open func removeScriptMessageHandler(forName name: String, contentWorld: WKContentWorld) { removeScriptMessageHandler(forName: name) }
  open func removeAllScriptMessageHandlers() { handlers = [:]; changed() }
  /// Rules are kept but don't block anything.
  /*@objc(addContentRuleList:)*/ open func add(_ contentRuleList: WKContentRuleList) {}
  /*@objc(removeContentRuleList:)*/ open func remove(_ contentRuleList: WKContentRuleList) {}
  open func removeAllContentRuleLists() {}
}
/*@objc(WKContentRuleList)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKContentRuleList: NSObject { public let identifier: String!; init(_ id: String) { identifier = id } }
/*@objc(WKContentRuleListStore)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKContentRuleListStore: NSObject {
  private static let shared = WKContentRuleListStore()
  private var lists: [String: WKContentRuleList] = [:]
  /*@objc(defaultStore)*/ open class func `default`() -> WKContentRuleListStore! { shared }
  @preconcurrency open func compileContentRuleList(forIdentifier identifier: String!, encodedContentRuleList: String!, completionHandler: (@MainActor @Sendable (WKContentRuleList?, (any Error)?) -> Void)!) {
    guard (try? JSONSerialization.jsonObject(with: Data(encodedContentRuleList.utf8))) is [Any] else { completionHandler(nil, WKError(.contentRuleListStoreCompileFailed, "The rules are not a JSON list.")); return }
    let l = WKContentRuleList(identifier); lists[identifier] = l; completionHandler(l, nil)
  }
  /*@nonobjc*/ @discardableResult open func compileContentRuleList(forIdentifier identifier: String!, encodedContentRuleList: String!) async throws -> WKContentRuleList? {
    try await withCheckedThrowingContinuation { c in compileContentRuleList(forIdentifier: identifier, encodedContentRuleList: encodedContentRuleList) { list, error in if let error { c.resume(throwing: error) } else { c.resume(returning: list) } } }
  }
  /*@nonobjc*/ open func contentRuleList(forIdentifier identifier: String!) async throws -> WKContentRuleList? {
    try await withCheckedThrowingContinuation { c in lookUpContentRuleList(forIdentifier: identifier) { list, error in if let error { c.resume(throwing: error) } else { c.resume(returning: list) } } }
  }
  @preconcurrency open func getAvailableContentRuleListIdentifiers(_ completionHandler: (@MainActor @Sendable ([String]?) -> Void)!) { completionHandler(lists.keys.sorted()) }
  /*@nonobjc*/ open func availableIdentifiers() async -> [String]? { lists.keys.sorted() }
  /*@nonobjc*/ open func removeContentRuleList(forIdentifier identifier: String!) async throws { lists[identifier] = nil }
  @preconcurrency open func lookUpContentRuleList(forIdentifier identifier: String!, completionHandler: (@MainActor @Sendable (WKContentRuleList?, (any Error)?) -> Void)!) { let l = lists[identifier]; completionHandler(l, l == nil ? WKError(.contentRuleListStoreLookUpFailed, "Not found") : nil) }
  @preconcurrency open func removeContentRuleList(forIdentifier identifier: String!, completionHandler: (@MainActor @Sendable ((any Error)?) -> Void)!) { lists[identifier] = nil; completionHandler(nil) }
}

// MARK: Data

public let WKWebsiteDataTypeCookies = "WKWebsiteDataTypeCookies", WKWebsiteDataTypeDiskCache = "WKWebsiteDataTypeDiskCache", WKWebsiteDataTypeMemoryCache = "WKWebsiteDataTypeMemoryCache",
           WKWebsiteDataTypeLocalStorage = "WKWebsiteDataTypeLocalStorage", WKWebsiteDataTypeSessionStorage = "WKWebsiteDataTypeSessionStorage", WKWebsiteDataTypeIndexedDBDatabases = "WKWebsiteDataTypeIndexedDBDatabases",
           WKWebsiteDataTypeWebSQLDatabases = "WKWebsiteDataTypeWebSQLDatabases", WKWebsiteDataTypeOfflineWebApplicationCache = "WKWebsiteDataTypeOfflineWebApplicationCache",
           WKWebsiteDataTypeFetchCache = "WKWebsiteDataTypeFetchCache", WKWebsiteDataTypeServiceWorkerRegistrations = "WKWebsiteDataTypeServiceWorkerRegistrations",
           WKWebsiteDataTypeScreenTime = "WKWebsiteDataTypeScreenTime"  // nothing is ever kept for it
/*@objc(WKWebsiteDataRecord)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKWebsiteDataRecord: NSObject { public let displayName: String, dataTypes: Set<String>; init(_ n: String, _ t: Set<String>) { displayName = n; dataTypes = t } }
/*@objc(WKWebsiteDataStore)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKWebsiteDataStore: NSObject {
  private static let shared = WKWebsiteDataStore(persistent: true)
  public let isPersistent: Bool
  /// Chromium's name for a profile that is kept apart
  var context: String?
  private var waiting: [() -> Void]?
  public private(set) lazy var httpCookieStore = WKHTTPCookieStore(self)
  init(persistent: Bool) { isPersistent = persistent }
  /// Kept and given back. Pages don't use them yet.
  /*@nonobjc*/ public final var proxyConfigurations: [ProxyConfiguration] = []
  /// Set for a store that an app keeps apart under a name of its own. What is in it lasts until the app ends.
  public private(set) var identifier: UUID?
  private var first: WKWebsiteDataStore?
  private static var named: [UUID: WKWebsiteDataStore] = [:]
  public convenience init(forIdentifier identifier: UUID) {
    self.init(persistent: true); self.identifier = identifier
    // Two of the same name share what is in them.
    if let known = Self.named[identifier] { first = known } else { Self.named[identifier] = self }
  }
  /*@nonobjc*/ @preconcurrency open class func fetchAllDataStoreIdentifiers(_ completionHandler: @escaping @MainActor @Sendable ([UUID]) -> Void) { let all = Array(named.keys); DispatchQueue.main.async { completionHandler(all) } }
  /*@nonobjc*/ public class var allDataStoreIdentifiers: [UUID] { get async { Array(named.keys) } }
  /*@nonobjc*/ open class func remove(forIdentifier identifier: UUID) async throws {
    if let context = named.removeValue(forKey: identifier)?.context, !context.isEmpty { Browser.shared.send("Target.disposeBrowserContext", ["browserContextId": context]) }
  }
  @preconcurrency open class func remove(forIdentifier identifier: UUID, completionHandler: @escaping @MainActor @Sendable ((any Error)?) -> Void) { Task { @MainActor in try? await remove(forIdentifier: identifier); completionHandler(nil) } }
  /*@objc(defaultDataStore)*/ open class func `default`() -> WKWebsiteDataStore { shared }
  /*@objc(nonPersistentDataStore)*/ open class func nonPersistent() -> WKWebsiteDataStore { WKWebsiteDataStore(persistent: false) }
  open class func allWebsiteDataTypes() -> Set<String> {
    [WKWebsiteDataTypeCookies, WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeLocalStorage, WKWebsiteDataTypeSessionStorage, WKWebsiteDataTypeIndexedDBDatabases, WKWebsiteDataTypeWebSQLDatabases,
     WKWebsiteDataTypeOfflineWebApplicationCache, WKWebsiteDataTypeFetchCache, WKWebsiteDataTypeServiceWorkerRegistrations]
  }
  /// Runs `work` once the profile is there.
  func ready(_ work: @escaping () -> Void) {
    if isPersistent && identifier == nil || context != nil { work(); return }
    if let first { first.ready { self.context = first.context; work() }; return }
    if waiting != nil { waiting!.append(work); return }
    waiting = [work]
    Browser.shared.send("Target.createBrowserContext") { r, _ in
      self.context = r["browserContextId"] as? String ?? ""
      let all = self.waiting ?? []; self.waiting = nil
      for w in all { w() }
    }
  }
  func send(_ method: String, _ parameters: [String: Any] = [:], _ reply: Browser.Reply? = nil) {
    ready { Browser.shared.send(method, parameters.merging((self.context ?? "").isEmpty ? [:] : ["browserContextId": self.context!]) { a, _ in a }, reply) }
  }
  /*@objc(fetchDataRecordsOfTypes:completionHandler:)*/ @preconcurrency open func fetchDataRecords(ofTypes types: Set<String>, completionHandler: @escaping @MainActor @Sendable ([WKWebsiteDataRecord]) -> Void) {
    httpCookieStore.getAllCookies { completionHandler(Set($0.map { $0.domain.hasPrefix(".") ? String($0.domain.dropFirst()) : $0.domain }).sorted().map { WKWebsiteDataRecord($0, [WKWebsiteDataTypeCookies]) }) }
  }
  /*@nonobjc*/ open func dataRecords(ofTypes types: Set<String>) async -> [WKWebsiteDataRecord] { await withCheckedContinuation { c in fetchDataRecords(ofTypes: types) { nonisolated(unsafe) let r = $0; c.resume(returning: r) } } }
  /*@objc(removeDataOfTypes:forDataRecords:completionHandler:)*/ @preconcurrency open func removeData(ofTypes types: Set<String>, for records: [WKWebsiteDataRecord], completionHandler: @escaping @MainActor @Sendable () -> Void) {
    guard !records.isEmpty else { completionHandler(); return }
    var left = records.count
    for r in records { for s in ["https://", "http://"] { send("Storage.clearDataForOrigin", ["origin": s + r.displayName, "storageTypes": "all"]) { _, _ in if s == "http://" { left -= 1; if left == 0 { completionHandler() } } } } }
  }
  /*@objc(removeDataOfTypes:modifiedSince:completionHandler:)*/ @preconcurrency open func removeData(ofTypes types: Set<String>, modifiedSince date: Date, completionHandler: @escaping @MainActor @Sendable () -> Void) {
    if types.contains(WKWebsiteDataTypeCookies) { send("Storage.clearCookies") }
    fetchDataRecords(ofTypes: types) { self.removeData(ofTypes: types, for: $0, completionHandler: completionHandler) }
  }
  /*@nonobjc*/ open func removeData(ofTypes types: Set<String>, for records: [WKWebsiteDataRecord]) async { await withCheckedContinuation { c in removeData(ofTypes: types, for: records) { c.resume() } } }
  /*@nonobjc*/ open func removeData(ofTypes types: Set<String>, modifiedSince date: Date) async { await withCheckedContinuation { c in removeData(ofTypes: types, modifiedSince: date) { c.resume() } } }
}
@MainActor @preconcurrency public protocol WKHTTPCookieStoreObserver: NSObjectProtocol { func cookiesDidChange(in cookieStore: WKHTTPCookieStore) }
extension WKHTTPCookieStoreObserver { public func cookiesDidChange(in cookieStore: WKHTTPCookieStore) {} }
/*@objc(WKHTTPCookieStore)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKHTTPCookieStore: NSObject {
  private unowned let store: WKWebsiteDataStore
  private struct Weak { weak var object: (any WKHTTPCookieStoreObserver)? }
  private var observers: [Weak] = []
  init(_ s: WKWebsiteDataStore) { store = s }
  @preconcurrency open func getAllCookies(_ completionHandler: @escaping @MainActor @Sendable ([HTTPCookie]) -> Void) {
    store.send("Storage.getCookies") { r, _ in
      completionHandler((r["cookies"] as? [[String: Any]] ?? []).compactMap { c in
        var p: [HTTPCookiePropertyKey: Any] = [.name: c["name"] as? String ?? "", .value: c["value"] as? String ?? "", .domain: c["domain"] as? String ?? "", .path: c["path"] as? String ?? "/"]
        if let e = (c["expires"] as? NSNumber)?.doubleValue, e > 0 { p[.expires] = Date(timeIntervalSince1970: e) }
        if c["secure"] as? Bool == true { p[.secure] = "TRUE" }
        if c["httpOnly"] as? Bool == true { p[HTTPCookiePropertyKey("HttpOnly")] = "TRUE" }
        return HTTPCookie(properties: p)
      })
    }
  }
  /*@nonobjc*/ open func allCookies() async -> [HTTPCookie] { await withCheckedContinuation { c in getAllCookies { nonisolated(unsafe) let r = $0; c.resume(returning: r) } } }
  @preconcurrency open func setCookie(_ cookie: HTTPCookie, completionHandler: (@MainActor @Sendable () -> Void)? = nil) {
    var c: [String: Any] = ["name": cookie.name, "value": cookie.value, "domain": cookie.domain, "path": cookie.path, "secure": cookie.isSecure, "httpOnly": cookie.isHTTPOnly]
    if let e = cookie.expiresDate { c["expires"] = e.timeIntervalSince1970 }
    store.send("Storage.setCookies", ["cookies": [c]]) { _, _ in self.tell(); completionHandler?() }
  }
  /*@nonobjc*/ open func setCookie(_ cookie: HTTPCookie) async { await withCheckedContinuation { c in setCookie(cookie) { c.resume() } } }
  /*@objc(deleteCookie:completionHandler:)*/ @preconcurrency open func delete(_ cookie: HTTPCookie, completionHandler: (@MainActor @Sendable () -> Void)? = nil) {
    // Chromium only clears all of them, or those of a page. An expired copy takes the cookie away.
    store.send("Storage.setCookies", ["cookies": [["name": cookie.name, "value": "", "domain": cookie.domain, "path": cookie.path, "secure": cookie.isSecure, "expires": 1]]]) { _, _ in self.tell(); completionHandler?() }
  }
  /*@nonobjc*/ open func deleteCookie(_ cookie: HTTPCookie) async { await withCheckedContinuation { c in delete(cookie) { c.resume() } } }
  open func add(_ observer: any WKHTTPCookieStoreObserver) { observers.append(Weak(object: observer)) }
  open func remove(_ observer: any WKHTTPCookieStoreObserver) { observers.removeAll { $0.object == nil || $0.object === observer } }
  private func tell() { for o in observers { o.object?.cookiesDidChange(in: self) } }
}

/*@objc(WKSnapshotConfiguration)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKSnapshotConfiguration: NSObject {
  open var rect = CGRect.null, snapshotWidth: NSNumber?, afterScreenUpdates = true
  public override nonisolated init() { super.init() }
}
/*@objc(WKPDFConfiguration)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKPDFConfiguration: NSObject { open var rect: CGRect?, allowTransparentBackground = false; public override nonisolated init() { super.init() } }
/*@objc(WKFindConfiguration)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKFindConfiguration: NSObject { open var backwards = false, caseSensitive = false, wraps = true; public override nonisolated init() { super.init() } }
/*@objc(WKFindResult)*/ /*@objcMembers*/ @MainActor @preconcurrency open class WKFindResult: NSObject { public let matchFound: Bool; init(_ f: Bool) { matchFound = f } }
