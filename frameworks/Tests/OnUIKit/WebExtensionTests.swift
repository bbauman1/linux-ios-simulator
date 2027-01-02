import UIKit
import WebKit

/// An extension with one folder in a zip archive
private let zipped = "UEsDBBQAAAAIAGM2n13X7m+CNQAAAHYAAAASAAAAdGlueS9tYW5pZmVzdC5qc29uq1bKTczLTEstLokvSy0qzszPU7JSMNJRUMpLzE0FMpWiMgsKUlMUqigASkDjEIYrGSrVAgBQSwECFAMUAAAACABjNp9d1+5vgjUAAAB2AAAAEgAAAAAAAAAAAAAAgAEAAAAAdGlueS9tYW5pZmVzdC5qc29uUEsFBgAAAAABAAEAQAAAAGUAAAAAAA=="
private let manifest = """
{
  // Lines like this one are allowed.
  "manifest_version": 3, "name": "__MSG_title__", "version": "1.2", "default_locale": "en",
  "permissions": ["storage", "tabs", "privacy"], "optional_permissions": ["cookies", "tabs"],
  "host_permissions": ["*://*.example.com/*"], "optional_host_permissions": ["https://other.test/a*"],
  "content_scripts": [{"matches": ["https://scripts.test/*"], "js": ["a.js"]}],
  "background": {"service_worker": "b.js"}, "options_page": "options.html", "commands": {"go": {"description": "Go"}}
}
"""
private final class Browser: NSObject, WKWebExtensionControllerDelegate, WKWebExtensionWindow {
  func webExtensionController(_ controller: WKWebExtensionController, openWindowsFor extensionContext: WKWebExtensionContext) -> [any WKWebExtensionWindow] { [self] }
}
@main struct WebExtensionTests {
  @MainActor static func main() async throws {
    typealias Pattern = WKWebExtension.MatchPattern
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("web-extension-\(getpid())")
    try FileManager.default.createDirectory(at: folder.appendingPathComponent("_locales/en"), withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try manifest.write(to: folder.appendingPathComponent("manifest.json"), atomically: true, encoding: .utf8)
    try #"{"title": {"message": "Test Tool"}}"#.write(to: folder.appendingPathComponent("_locales/en/messages.json"), atomically: true, encoding: .utf8)
    let it = try await WKWebExtension(resourceBaseURL: folder)
    same(it.displayName, "Test Tool", "name"); same(it.version, "1.2", "version"); same(it.manifestVersion, 3, "manifest version"); same(it.errors.count, 0, "errors")
    same(it.requestedPermissions, [.storage, .tabs], "permissions, without those that WebKit doesn't know"); same(it.optionalPermissions, [.cookies], "optional permissions")
    same(it.requestedPermissionMatchPatterns.map(\.string), ["*://*.example.com/*"], "patterns"); same(it.allRequestedMatchPatterns.count, 2, "patterns with those of the scripts")
    check(it.hasBackgroundContent && !it.hasPersistentBackgroundContent && it.hasInjectedContent && it.hasOptionsPage && it.hasCommands, "what it has")

    let archive = folder.appendingPathComponent("tiny.zip")
    try Data(base64Encoded: zipped)!.write(to: archive)
    same(try await WKWebExtension(resourceBaseURL: archive).displayName, "Zipped " + String(repeating: "z", count: 60), "zip archive")
    for (file, code) in [("none.zip", WKWebExtension.Error.Code.resourceNotFound), ("_locales", .invalidManifest), ("manifest.json", .invalidArchive)] {
      do { _ = try await WKWebExtension(resourceBaseURL: folder.appendingPathComponent(file)); check(false, file) } catch { same((error as? WKWebExtension.Error)?.code, code, file) }
    }

    let hosts = try Pattern(string: "*://*.example.com/a*")
    for (address, fits) in [("https://example.com/a", true), ("http://b.example.com/abc?d", true), ("ftp://example.com/a", false), ("https://badexample.com/a", false), ("https://example.com/b", false)] {
      same(hosts.matches(URL(string: address)), fits, address)
    }
    check(hosts.matches(URL(string: "https://example.com/b"), options: .ignorePaths), "without the path"); check(Pattern.allURLs().matches(hosts), "all addresses")
    check(!hosts.matches(Pattern.allURLs()) && hosts.matches(Pattern.allURLs(), options: .matchBidirectionally), "both ways"); same(hosts, try Pattern(string: "*://*.EXAMPLE.com/a*"), "equal patterns")
    for (text, code) in [("nope://a/*", Pattern.Error.Code.invalidScheme), ("https://a.*.b/*", .invalidHost), ("https://a", .invalidPath)] {
      do { _ = try Pattern(string: text); check(false, text) } catch { same((error as? Pattern.Error)?.code, code, text) }
    }

    let context = WKWebExtensionContext(for: it), browser = Browser(), controller = WKWebExtensionController()
    var told: [Notification.Name] = []
    let watcher = NotificationCenter.default.addObserver(forName: nil, object: context, queue: nil) { told.append($0.name) }
    defer { NotificationCenter.default.removeObserver(watcher) }
    same(context.permissionStatus(for: .tabs), .requestedExplicitly, "asked for"); same(context.permissionStatus(for: .cookies), .requestedImplicitly, "optional"); same(context.permissionStatus(for: .alarms), .unknown, "unknown")
    context.setPermissionStatus(.grantedExplicitly, for: .tabs); context.setPermissionStatus(.grantedExplicitly, for: .tabs, expirationDate: Date(timeIntervalSinceNow: -1))
    check(!context.hasPermission(.tabs), "ran out")
    context.setPermissionStatus(.grantedExplicitly, for: hosts)
    check(context.hasAccess(to: URL(string: "https://www.example.com/a")!) && !context.hasAccess(to: URL(string: "https://other.test/a")!), "access")
    context.setPermissionStatus(.unknown, for: hosts); check(!context.hasAccess(to: URL(string: "https://www.example.com/a")!), "taken back")
    same(told, [WKWebExtensionContext.permissionsWereGrantedNotification, WKWebExtensionContext.permissionMatchPatternsWereGrantedNotification, WKWebExtensionContext.grantedPermissionMatchPatternsWereRemovedNotification], "notifications")

    controller.delegate = browser
    try controller.load(context)
    check(context.isLoaded && controller.extensionContexts == [context] && context.openWindows.first === browser, "loaded"); same(context.optionsPageURL?.lastPathComponent, "options.html", "options page")
    do { try controller.load(context); check(false, "loaded twice") } catch { same((error as? WKWebExtensionContext.Error)?.code, .alreadyLoaded, "loaded twice") }
    do { try await context.loadBackgroundContent(); check(false, "background page") } catch { same((error as? WKWebExtensionContext.Error)?.code, .backgroundContentFailedToLoad, "background page") }
    same(context.errors.count, 1, "errors"); same(context.commands.map(\.title), ["Go"], "commands")
    try controller.unload(context); check(!context.isLoaded, "unloaded")
    finish("WebExtensionTests")
  }
}
