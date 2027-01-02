import Compression
import Foundation
import FoundationNetworking
@_exported import UIKit

// Browser extensions. What an extension says about itself in its manifest, its permissions and its address patterns are real. Its
// scripts don't run here yet: loading one only keeps it, and its background page reports that it can't be loaded.

#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct WKWebExtensionPermission: RawRepresentable, Hashable, Sendable {
  public var rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public enum WKWebExtensionWindowType: Int, Sendable { case normal, popup }
public enum WKWebExtensionWindowState: Int, Sendable { case normal, minimized, maximized, fullscreen }
public struct WKWebExtensionTabChangedProperties: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let loading = Self(rawValue: 1 << 1), muted = Self(rawValue: 1 << 2), pinned = Self(rawValue: 1 << 3), playingAudio = Self(rawValue: 1 << 4)
  public static let readerMode = Self(rawValue: 1 << 5), size = Self(rawValue: 1 << 6), title = Self(rawValue: 1 << 7), URL = Self(rawValue: 1 << 8), zoomFactor = Self(rawValue: 1 << 9)
}

@MainActor @preconcurrency public protocol WKWebExtensionWindow: NSObjectProtocol {
  func tabs(for context: WKWebExtensionContext) -> [any WKWebExtensionTab]
  func activeTab(for context: WKWebExtensionContext) -> (any WKWebExtensionTab)?
  func windowType(for context: WKWebExtensionContext) -> WKWebExtension.WindowType
  func windowState(for context: WKWebExtensionContext) -> WKWebExtension.WindowState
  func setWindowState(_ state: WKWebExtension.WindowState, for context: WKWebExtensionContext) async throws
  func isPrivate(for context: WKWebExtensionContext) -> Bool
  func frame(for context: WKWebExtensionContext) -> CGRect
  func setFrame(_ frame: CGRect, for context: WKWebExtensionContext) async throws
  func focus(for context: WKWebExtensionContext) async throws
  func close(for context: WKWebExtensionContext) async throws
}
extension WKWebExtensionWindow {
  public func tabs(for context: WKWebExtensionContext) -> [any WKWebExtensionTab] { [] }
  public func activeTab(for context: WKWebExtensionContext) -> (any WKWebExtensionTab)? { nil }
  public func windowType(for context: WKWebExtensionContext) -> WKWebExtension.WindowType { .normal }
  public func windowState(for context: WKWebExtensionContext) -> WKWebExtension.WindowState { .normal }
  public func setWindowState(_ state: WKWebExtension.WindowState, for context: WKWebExtensionContext) async throws {}
  public func isPrivate(for context: WKWebExtensionContext) -> Bool { false }
  public func frame(for context: WKWebExtensionContext) -> CGRect { .null }
  public func setFrame(_ frame: CGRect, for context: WKWebExtensionContext) async throws {}
  public func focus(for context: WKWebExtensionContext) async throws {}
  public func close(for context: WKWebExtensionContext) async throws {}
}

@MainActor @preconcurrency public protocol WKWebExtensionTab: NSObjectProtocol {
  func window(for context: WKWebExtensionContext) -> (any WKWebExtensionWindow)?
  func indexInWindow(for context: WKWebExtensionContext) -> Int
  func parentTab(for context: WKWebExtensionContext) -> (any WKWebExtensionTab)?
  func setParentTab(_ parentTab: (any WKWebExtensionTab)?, for context: WKWebExtensionContext) async throws
  func webView(for context: WKWebExtensionContext) -> WKWebView?
  func title(for context: WKWebExtensionContext) -> String?
  func isPinned(for context: WKWebExtensionContext) -> Bool
  func setPinned(_ pinned: Bool, for context: WKWebExtensionContext) async throws
  func isReaderModeAvailable(for context: WKWebExtensionContext) -> Bool
  func isReaderModeActive(for context: WKWebExtensionContext) -> Bool
  func setReaderModeActive(_ active: Bool, for context: WKWebExtensionContext) async throws
  func isPlayingAudio(for context: WKWebExtensionContext) -> Bool
  func isMuted(for context: WKWebExtensionContext) -> Bool
  func setMuted(_ muted: Bool, for context: WKWebExtensionContext) async throws
  func size(for context: WKWebExtensionContext) -> CGSize
  func zoomFactor(for context: WKWebExtensionContext) -> Double
  func setZoomFactor(_ zoomFactor: Double, for context: WKWebExtensionContext) async throws
  func url(for context: WKWebExtensionContext) -> URL?
  func pendingURL(for context: WKWebExtensionContext) -> URL?
  func isLoadingComplete(for context: WKWebExtensionContext) -> Bool
  func detectWebpageLocale(for context: WKWebExtensionContext) async throws -> Locale?
  func takeSnapshot(using configuration: WKSnapshotConfiguration, for context: WKWebExtensionContext) async throws -> UIImage?
  func loadURL(_ url: URL, for context: WKWebExtensionContext) async throws
  func reload(fromOrigin: Bool, for context: WKWebExtensionContext) async throws
  func goBack(for context: WKWebExtensionContext) async throws
  func goForward(for context: WKWebExtensionContext) async throws
  func activate(for context: WKWebExtensionContext) async throws
  func isSelected(for context: WKWebExtensionContext) -> Bool
  func setSelected(_ selected: Bool, for context: WKWebExtensionContext) async throws
  func duplicate(using configuration: WKWebExtension.TabConfiguration, for context: WKWebExtensionContext) async throws -> (any WKWebExtensionTab)?
  func close(for context: WKWebExtensionContext) async throws
  func shouldGrantPermissionsOnUserGesture(for context: WKWebExtensionContext) -> Bool
  func shouldBypassPermissions(for context: WKWebExtensionContext) -> Bool
}
extension WKWebExtensionTab {
  public func window(for context: WKWebExtensionContext) -> (any WKWebExtensionWindow)? { nil }
  public func indexInWindow(for context: WKWebExtensionContext) -> Int { NSNotFound }
  public func parentTab(for context: WKWebExtensionContext) -> (any WKWebExtensionTab)? { nil }
  public func setParentTab(_ parentTab: (any WKWebExtensionTab)?, for context: WKWebExtensionContext) async throws {}
  public func webView(for context: WKWebExtensionContext) -> WKWebView? { nil }
  public func title(for context: WKWebExtensionContext) -> String? { webView(for: context)?.title }
  public func isPinned(for context: WKWebExtensionContext) -> Bool { false }
  public func setPinned(_ pinned: Bool, for context: WKWebExtensionContext) async throws {}
  public func isReaderModeAvailable(for context: WKWebExtensionContext) -> Bool { false }
  public func isReaderModeActive(for context: WKWebExtensionContext) -> Bool { false }
  public func setReaderModeActive(_ active: Bool, for context: WKWebExtensionContext) async throws {}
  public func isPlayingAudio(for context: WKWebExtensionContext) -> Bool { false }
  public func isMuted(for context: WKWebExtensionContext) -> Bool { false }
  public func setMuted(_ muted: Bool, for context: WKWebExtensionContext) async throws {}
  public func size(for context: WKWebExtensionContext) -> CGSize { webView(for: context)?.bounds.size ?? .zero }
  public func zoomFactor(for context: WKWebExtensionContext) -> Double { 1 }
  public func setZoomFactor(_ zoomFactor: Double, for context: WKWebExtensionContext) async throws {}
  public func url(for context: WKWebExtensionContext) -> URL? { webView(for: context)?.url }
  public func pendingURL(for context: WKWebExtensionContext) -> URL? { nil }
  public func isLoadingComplete(for context: WKWebExtensionContext) -> Bool { webView(for: context).map { !$0.isLoading } ?? true }
  public func detectWebpageLocale(for context: WKWebExtensionContext) async throws -> Locale? { nil }
  public func takeSnapshot(using configuration: WKSnapshotConfiguration, for context: WKWebExtensionContext) async throws -> UIImage? { nil }
  public func loadURL(_ url: URL, for context: WKWebExtensionContext) async throws { _ = webView(for: context)?.load(URLRequest(url: url)) }
  public func reload(fromOrigin: Bool, for context: WKWebExtensionContext) async throws { _ = webView(for: context)?.reload() }
  public func goBack(for context: WKWebExtensionContext) async throws { _ = webView(for: context)?.goBack() }
  public func goForward(for context: WKWebExtensionContext) async throws { _ = webView(for: context)?.goForward() }
  public func activate(for context: WKWebExtensionContext) async throws {}
  public func isSelected(for context: WKWebExtensionContext) -> Bool { false }
  public func setSelected(_ selected: Bool, for context: WKWebExtensionContext) async throws {}
  public func duplicate(using configuration: WKWebExtension.TabConfiguration, for context: WKWebExtensionContext) async throws -> (any WKWebExtensionTab)? { nil }
  public func close(for context: WKWebExtensionContext) async throws {}
  public func shouldGrantPermissionsOnUserGesture(for context: WKWebExtensionContext) -> Bool { true }
  public func shouldBypassPermissions(for context: WKWebExtensionContext) -> Bool { false }
}

@MainActor @preconcurrency public protocol WKWebExtensionControllerDelegate: NSObjectProtocol {
  func webExtensionController(_ controller: WKWebExtensionController, openWindowsFor extensionContext: WKWebExtensionContext) -> [any WKWebExtensionWindow]
  func webExtensionController(_ controller: WKWebExtensionController, focusedWindowFor extensionContext: WKWebExtensionContext) -> (any WKWebExtensionWindow)?
  func webExtensionController(_ controller: WKWebExtensionController, openNewWindowUsing configuration: WKWebExtension.WindowConfiguration, for extensionContext: WKWebExtensionContext) async throws -> (any WKWebExtensionWindow)?
  func webExtensionController(_ controller: WKWebExtensionController, openNewTabUsing configuration: WKWebExtension.TabConfiguration, for extensionContext: WKWebExtensionContext) async throws -> (any WKWebExtensionTab)?
  func webExtensionController(_ controller: WKWebExtensionController, openOptionsPageFor extensionContext: WKWebExtensionContext) async throws
  func webExtensionController(_ controller: WKWebExtensionController, promptForPermissions permissions: Set<WKWebExtension.Permission>, in tab: (any WKWebExtensionTab)?, for extensionContext: WKWebExtensionContext) async -> (Set<WKWebExtension.Permission>, Date?)
  func webExtensionController(_ controller: WKWebExtensionController, promptForPermissionToAccess urls: Set<URL>, in tab: (any WKWebExtensionTab)?, for extensionContext: WKWebExtensionContext) async -> (Set<URL>, Date?)
  func webExtensionController(_ controller: WKWebExtensionController, promptForPermissionMatchPatterns matchPatterns: Set<WKWebExtension.MatchPattern>, in tab: (any WKWebExtensionTab)?, for extensionContext: WKWebExtensionContext) async -> (Set<WKWebExtension.MatchPattern>, Date?)
  func webExtensionController(_ controller: WKWebExtensionController, didUpdate action: WKWebExtension.Action, forExtensionContext context: WKWebExtensionContext)
  func webExtensionController(_ controller: WKWebExtensionController, presentActionPopup action: WKWebExtension.Action, for context: WKWebExtensionContext) async throws
  func webExtensionController(_ controller: WKWebExtensionController, sendMessage message: Any, toApplicationWithIdentifier applicationIdentifier: String?, for extensionContext: WKWebExtensionContext) async throws -> Any?
  func webExtensionController(_ controller: WKWebExtensionController, connectUsing port: WKWebExtension.MessagePort, for extensionContext: WKWebExtensionContext) async throws
}
extension WKWebExtensionControllerDelegate {
  public func webExtensionController(_ controller: WKWebExtensionController, openWindowsFor extensionContext: WKWebExtensionContext) -> [any WKWebExtensionWindow] { [] }
  public func webExtensionController(_ controller: WKWebExtensionController, focusedWindowFor extensionContext: WKWebExtensionContext) -> (any WKWebExtensionWindow)? { nil }
  public func webExtensionController(_ controller: WKWebExtensionController, openNewWindowUsing configuration: WKWebExtension.WindowConfiguration, for extensionContext: WKWebExtensionContext) async throws -> (any WKWebExtensionWindow)? { nil }
  public func webExtensionController(_ controller: WKWebExtensionController, openNewTabUsing configuration: WKWebExtension.TabConfiguration, for extensionContext: WKWebExtensionContext) async throws -> (any WKWebExtensionTab)? { nil }
  public func webExtensionController(_ controller: WKWebExtensionController, openOptionsPageFor extensionContext: WKWebExtensionContext) async throws {}
  public func webExtensionController(_ controller: WKWebExtensionController, promptForPermissions permissions: Set<WKWebExtension.Permission>, in tab: (any WKWebExtensionTab)?, for extensionContext: WKWebExtensionContext) async -> (Set<WKWebExtension.Permission>, Date?) { ([], nil) }
  public func webExtensionController(_ controller: WKWebExtensionController, promptForPermissionToAccess urls: Set<URL>, in tab: (any WKWebExtensionTab)?, for extensionContext: WKWebExtensionContext) async -> (Set<URL>, Date?) { ([], nil) }
  public func webExtensionController(_ controller: WKWebExtensionController, promptForPermissionMatchPatterns matchPatterns: Set<WKWebExtension.MatchPattern>, in tab: (any WKWebExtensionTab)?, for extensionContext: WKWebExtensionContext) async -> (Set<WKWebExtension.MatchPattern>, Date?) { ([], nil) }
  public func webExtensionController(_ controller: WKWebExtensionController, didUpdate action: WKWebExtension.Action, forExtensionContext context: WKWebExtensionContext) {}
  public func webExtensionController(_ controller: WKWebExtensionController, presentActionPopup action: WKWebExtension.Action, for context: WKWebExtensionContext) async throws {}
  public func webExtensionController(_ controller: WKWebExtensionController, sendMessage message: Any, toApplicationWithIdentifier applicationIdentifier: String?, for extensionContext: WKWebExtensionContext) async throws -> Any? { throw WKWebExtension.MessagePort.Error(.notConnected) }
  public func webExtensionController(_ controller: WKWebExtensionController, connectUsing port: WKWebExtension.MessagePort, for extensionContext: WKWebExtensionContext) async throws { throw WKWebExtension.MessagePort.Error(.notConnected) }
}
#endif

extension WKWebExtensionPermission {
  public static let activeTab = Self(rawValue: "activeTab"), alarms = Self(rawValue: "alarms"), clipboardWrite = Self(rawValue: "clipboardWrite")
  public static let contextMenus = Self(rawValue: "contextMenus"), cookies = Self(rawValue: "cookies"), declarativeNetRequest = Self(rawValue: "declarativeNetRequest")
  public static let declarativeNetRequestFeedback = Self(rawValue: "declarativeNetRequestFeedback"), declarativeNetRequestWithHostAccess = Self(rawValue: "declarativeNetRequestWithHostAccess")
  public static let menus = Self(rawValue: "menus"), nativeMessaging = Self(rawValue: "nativeMessaging"), scripting = Self(rawValue: "scripting"), storage = Self(rawValue: "storage")
  public static let tabs = Self(rawValue: "tabs"), unlimitedStorage = Self(rawValue: "unlimitedStorage"), webNavigation = Self(rawValue: "webNavigation"), webRequest = Self(rawValue: "webRequest")
  /// Those that WebKit knows. It leaves others out of an extension's lists.
  static let known: Set<Self> = [activeTab, alarms, clipboardWrite, contextMenus, cookies, declarativeNetRequest, declarativeNetRequestFeedback, declarativeNetRequestWithHostAccess,
                                 menus, nativeMessaging, scripting, storage, tabs, unlimitedStorage, webNavigation, webRequest]
}

extension WKWebExtension {
  public typealias Permission = WKWebExtensionPermission
  public typealias WindowType = WKWebExtensionWindowType
  public typealias WindowState = WKWebExtensionWindowState
  public typealias TabChangedProperties = WKWebExtensionTabChangedProperties
  public typealias MatchPattern = WKWebExtensionMatchPattern
  public typealias Action = WKWebExtensionAction
  public typealias Command = WKWebExtensionCommand
  public typealias MessagePort = WKWebExtensionMessagePort
  public typealias DataRecord = WKWebExtensionDataRecord
  public typealias DataType = WKWebExtensionDataType
  public typealias TabConfiguration = WKWebExtensionTabConfiguration
  public typealias WindowConfiguration = WKWebExtensionWindowConfiguration

  public nonisolated static let errorDomain = "WKWebExtensionErrorDomain"
  public struct Error: CustomNSError, Hashable, Sendable {
    public enum Code: Int, Sendable {
      case unknown = 1, resourceNotFound, invalidResourceCodeSignature, invalidManifest, unsupportedManifestVersion, invalidManifestEntry, invalidDeclarativeNetRequestEntry, invalidBackgroundPersistence, invalidArchive
    }
    public var code: Code, text = ""
    public init(_ code: Code) { self.code = code }
    init(_ code: Code, _ text: String) { self.code = code; self.text = text }
    public static var errorDomain: String { WKWebExtension.errorDomain }
    public var errorCode: Int { code.rawValue }
    public var errorUserInfo: [String: Any] { text.isEmpty ? [:] : [NSLocalizedDescriptionKey: text] }
  }
}

// MARK: Extensions

/// The files of an extension, in a folder or in a zip archive
private struct ExtensionFiles {
  let folder: URL?
  private var archive = Data(), entries: [String: (offset: Int, packed: Int, size: Int, method: Int)] = [:]

  init(_ url: URL) throws {
    var isFolder: ObjCBool = false
    guard url.isFileURL, FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder) else { throw WKWebExtension.Error(.resourceNotFound, "Unable to find \"\(url.lastPathComponent)\".") }
    if isFolder.boolValue { folder = url; return }
    folder = nil
    archive = Data(try Data(contentsOf: url, options: .mappedIfSafe))
    guard readDirectory() else { throw WKWebExtension.Error(.invalidArchive, "Unable to extract \"\(url.lastPathComponent)\".") }
    // An archive often holds one folder with everything in it.
    let tops = Set(entries.keys.filter { !$0.hasPrefix("__MACOSX") }.map { $0.prefix { $0 != "/" } })
    if entries["manifest.json"] == nil, tops.count == 1, let top = tops.first {
      entries = Dictionary(entries.compactMap { name, entry in name.hasPrefix(top + "/") ? (String(name.dropFirst(top.count + 1)), entry) : nil }, uniquingKeysWith: { a, _ in a })
    }
  }

  private func number(_ at: Int, _ count: Int) -> Int? {
    guard at >= 0, at + count <= archive.count else { return nil }
    return (0..<count).reduce(0) { $0 | Int(archive[at + $1]) << (8 * $1) }
  }
  private mutating func readDirectory() -> Bool {
    var end = archive.count - 22
    let first = max(0, end - 65_535)
    while end >= first, number(end, 4) != 0x0605_4b50 { end -= 1 }
    guard end >= first, let count = number(end + 10, 2), var at = number(end + 16, 4) else { return false }
    for _ in 0..<count {
      guard number(at, 4) == 0x0201_4b50, let method = number(at + 10, 2), let packed = number(at + 20, 4), let size = number(at + 24, 4), let name = number(at + 28, 2),
            let extra = number(at + 30, 2), let comment = number(at + 32, 2), let offset = number(at + 42, 4), at + 46 + name <= archive.count else { return false }
      entries[String(decoding: archive[(at + 46)..<(at + 46 + name)], as: UTF8.self)] = (offset, packed, size, method)
      at += 46 + name + extra + comment
    }
    return true
  }

  func data(_ path: String) -> Data? {
    let name = path.split(separator: "/").filter { $0 != "." }.joined(separator: "/")
    guard !name.isEmpty, !name.split(separator: "/").contains("..") else { return nil }
    if let folder { return try? Data(contentsOf: folder.appendingPathComponent(name)) }
    guard let entry = entries[name], number(entry.offset, 4) == 0x0403_4b50, let nameLength = number(entry.offset + 26, 2), let extra = number(entry.offset + 28, 2) else { return nil }
    let start = entry.offset + 30 + nameLength + extra
    guard start + entry.packed <= archive.count, entry.size <= 256 << 20 else { return nil }
    let packed = archive[start..<(start + entry.packed)]
    if entry.method == 0 { return Data(packed) }
    guard entry.method == 8, entry.size > 0 else { return entry.size == 0 ? Data() : nil }
    var result = Data(count: entry.size)
    let written = result.withUnsafeMutableBytes { to in
      packed.withUnsafeBytes { from in
        compression_decode_buffer(to.bindMemory(to: UInt8.self).baseAddress!, entry.size, from.bindMemory(to: UInt8.self).baseAddress!, entry.packed, nil, COMPRESSION_ZLIB)
      }
    }
    return written == entry.size ? result : nil
  }
}

/*@objc(WKWebExtension)*/ @MainActor @preconcurrency open class WKWebExtension: NSObject, @unchecked Sendable {
  private let files: ExtensionFiles?
  public let manifest: [String: Any]
  /*@objc*/ public private(set) var errors: [any Swift.Error] = []
  private var texts: [String: String] = [:]

  public convenience init(appExtensionBundle: Bundle) async throws {
    guard let folder = appExtensionBundle.resourceURL else { throw Error(.resourceNotFound) }
    try await self.init(resourceBaseURL: folder)
  }
  public init(resourceBaseURL: URL) async throws {
    let files = try ExtensionFiles(resourceBaseURL)
    guard let data = files.data("manifest.json") else { throw Error(.invalidManifest, "Unable to find `manifest.json`.") }
    guard let manifest = (try? JSONSerialization.jsonObject(with: Self.withoutComments(data))) as? [String: Any] else { throw Error(.invalidManifest, "Unable to parse manifest because of an unexpected format.") }
    self.files = files
    self.manifest = manifest
    super.init()
    if let locale = manifest["default_locale"] as? String { texts = messages(locale) }
    if let language = Locale.preferredLanguages.first?.replacingOccurrences(of: "-", with: "_") {
      for folder in [String(language.prefix { $0 != "_" }), language] { texts.merge(messages(folder)) { $1 } }
    }
    if ![2, 3].contains(manifestVersion) { throw Error(.unsupportedManifestVersion, "An unsupported `manifest_version` was specified.") }
    if displayName == nil { errors.append(Error(.invalidManifestEntry, "Missing or empty `name` manifest entry.")) }
    if version == nil { errors.append(Error(.invalidManifestEntry, "Missing or empty `version` manifest entry.")) }
  }

  /// Extensions may have lines that start with // in their manifest.
  private static func withoutComments(_ data: Data) -> Data {
    let text = String(decoding: data, as: UTF8.self)
    guard text.contains("//") else { return data }
    return Data(text.split(separator: "\n", omittingEmptySubsequences: false).filter { !$0.drop { $0 == " " || $0 == "\t" }.hasPrefix("//") }.joined(separator: "\n").utf8)
  }
  private func messages(_ locale: String) -> [String: String] {
    guard let data = files?.data("_locales/\(locale)/messages.json"), let all = (try? JSONSerialization.jsonObject(with: Self.withoutComments(data))) as? [String: Any] else { return [:] }
    return Dictionary(all.compactMap { key, value in ((value as? [String: Any])?["message"] as? String).map { (key.lowercased(), $0) } }, uniquingKeysWith: { a, _ in a })
  }
  /// A text of the manifest, with `__MSG_name__` in the person's language
  private func text(_ value: Any?) -> String? {
    guard var text = value as? String else { return nil }
    while let start = text.range(of: "__MSG_"), let end = text.range(of: "__", range: start.upperBound..<text.endIndex) {
      text.replaceSubrange(start.lowerBound..<end.upperBound, with: texts[text[start.upperBound..<end.lowerBound].lowercased()] ?? "")
    }
    return text.isEmpty ? nil : text
  }

  public var manifestVersion: Double { (manifest["manifest_version"] as? NSNumber)?.doubleValue ?? 0 }
  /*@objc*/ open func supportsManifestVersion(_ version: Double) -> Bool { manifestVersion >= version }
  public var defaultLocale: Locale? { (manifest["default_locale"] as? String).map { Locale(identifier: $0) } }
  public var displayName: String? { text(manifest["name"]) }
  public var displayShortName: String? { text(manifest["short_name"]) ?? displayName }
  public var displayVersion: String? { text(manifest["version_name"]) ?? version }
  public var displayDescription: String? { text(manifest["description"]) }
  public var version: String? { text(manifest["version"]) }
  private var action: [String: Any]? { (manifest["action"] ?? manifest["browser_action"] ?? manifest["page_action"]) as? [String: Any] }
  public var displayActionLabel: String? { text(action?["default_title"]) ?? displayShortName }
  var popupPath: String? { action?["default_popup"] as? String }

  open func icon(for size: CGSize) -> UIImage? { image(manifest["icons"], size) }
  open func actionIcon(for size: CGSize) -> UIImage? { image(action?["default_icon"], size) ?? icon(for: size) }
  /// The smallest picture that is sharp at this size, or the largest one
  private func image(_ value: Any?, _ size: CGSize) -> UIImage? {
    if let path = value as? String { return files?.data(path).flatMap { UIImage(data: $0) } }
    let sizes = (value as? [String: Any] ?? [:]).compactMap { key, path in Double(key).flatMap { size in (path as? String).map { (size, $0) } } }.sorted { $0.0 < $1.0 }
    let scale = UIScreen.main.scale, wanted = Double(max(size.width, size.height) * scale)
    guard let path = (sizes.first { $0.0 >= wanted } ?? sizes.last)?.1, let data = files?.data(path) else { return nil }
    return UIImage(data: data, scale: scale)
  }

  private func names(_ keys: String...) -> [String] { keys.flatMap { (manifest[$0] as? [Any] ?? []).compactMap { $0 as? String } } }
  private func permissions(_ key: String) -> Set<Permission> { Set(names(key).map { Permission(rawValue: $0) }).intersection(Permission.known) }
  private func patterns(_ keys: [String]) -> Set<MatchPattern> { Set(keys.flatMap { names($0) }.compactMap { try? MatchPattern(string: $0) }) }
  private var contentScripts: [[String: Any]] { manifest["content_scripts"] as? [[String: Any]] ?? [] }
  var scriptPatterns: Set<MatchPattern> { Set(contentScripts.flatMap { $0["matches"] as? [String] ?? [] }.compactMap { try? MatchPattern(string: $0) }) }
  /*@objc*/ public var requestedPermissions: Set<Permission> { permissions("permissions") }
  /*@objc*/ public var optionalPermissions: Set<Permission> { permissions("optional_permissions").subtracting(requestedPermissions) }
  public var requestedPermissionMatchPatterns: Set<MatchPattern> { patterns(manifestVersion >= 3 ? ["host_permissions"] : ["permissions"]) }
  public var optionalPermissionMatchPatterns: Set<MatchPattern> { patterns(manifestVersion >= 3 ? ["optional_host_permissions"] : ["optional_permissions"]).subtracting(requestedPermissionMatchPatterns) }
  /*@objc*/ public var allRequestedMatchPatterns: Set<MatchPattern> { requestedPermissionMatchPatterns.union(scriptPatterns) }

  private var background: [String: Any]? { manifest["background"] as? [String: Any] }
  public var hasBackgroundContent: Bool { background.map { $0["service_worker"] != nil || $0["scripts"] != nil || $0["page"] != nil } ?? false }
  public var hasPersistentBackgroundContent: Bool { hasBackgroundContent && manifestVersion < 3 && background?["persistent"] as? Bool ?? true }
  /*@objc*/ public var hasInjectedContent: Bool { !contentScripts.isEmpty }
  var optionsPath: String? { (manifest["options_ui"] as? [String: Any])?["page"] as? String ?? manifest["options_page"] as? String }
  var newTabPath: String? { ((manifest["browser_url_overrides"] ?? manifest["chrome_url_overrides"]) as? [String: Any])?["newtab"] as? String }
  public var hasOptionsPage: Bool { optionsPath != nil }
  /*@objc*/ public var hasOverrideNewTabPage: Bool { newTabPath != nil }
  /*@objc*/ public var hasCommands: Bool { !commandTitles.isEmpty }
  var commandTitles: [(id: String, title: String)] {
    (manifest["commands"] as? [String: Any] ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, text(($0.value as? [String: Any])?["description"]) ?? displayActionLabel ?? $0.key) }
  }
  public var hasContentModificationRules: Bool { !((manifest["declarative_net_request"] as? [String: Any])?["rule_resources"] as? [Any] ?? []).isEmpty }
}

// MARK: Address patterns

/// Such as `*://*.example.com/*`
/*@objc(WKWebExtensionMatchPattern)*/ @preconcurrency open class WKWebExtensionMatchPattern: NSObject, @unchecked Sendable {
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let ignoreSchemes = Self(rawValue: 1), ignorePaths = Self(rawValue: 2), matchBidirectionally = Self(rawValue: 4)
  }
  public static let errorDomain = "WKWebExtensionMatchPatternErrorDomain"
  public struct Error: CustomNSError, Hashable, Sendable {
    public enum Code: Int, Sendable { case unknown = 1, invalidScheme, invalidHost, invalidPath }
    public var code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { WKWebExtensionMatchPattern.errorDomain }
    public var errorCode: Int { code.rawValue }
  }

  private static let lock = NSLock()
  nonisolated(unsafe) private static var schemes: Set<String> = ["*", "http", "https", "file", "ftp", "ws", "wss", "webkit-extension"]
  /*@objc*/ open class func registerCustomURLScheme(_ urlScheme: String) { lock.withLock { _ = schemes.insert(urlScheme.lowercased()) } }
  /*@nonobjc*/ public class func allURLs() -> Self { self.init(nil) }
  /*@nonobjc*/ public class func allHostsAndSchemes() -> Self { self.init(("*", "*", "/*")) }

  /*@objc*/ public let scheme: String?, host: String?, path: String?
  /*@objc*/ public let matchesAllURLs: Bool
  /*@nonobjc*/ required public init(_ parts: (String, String, String)?) { scheme = parts?.0; host = parts?.1; path = parts?.2; matchesAllURLs = parts == nil; super.init() }
  /*@nonobjc*/ public convenience init(string: String) throws {
    if string == "<all_urls>" { self.init(nil); return }
    guard let mark = string.range(of: "://") else { throw Error(.invalidScheme) }
    let rest = string[mark.upperBound...]
    guard let slash = rest.firstIndex(of: "/") else { throw Error(.invalidPath) }
    try self.init(scheme: String(string[..<mark.lowerBound]), host: String(rest[..<slash]), path: String(rest[slash...]))
  }
  /*@nonobjc*/ public convenience init(scheme: String, host: String, path: String) throws {
    let scheme = scheme.lowercased()
    guard Self.lock.withLock({ Self.schemes.contains(scheme) }) else { throw Error(.invalidScheme) }
    guard scheme == "file" ? host.isEmpty : !host.isEmpty, host == "*" || !(host.hasPrefix("*.") ? host.dropFirst(2) : host[...]).contains("*"), !host.contains(":") || host.hasPrefix("[") else { throw Error(.invalidHost) }
    guard path.hasPrefix("/") else { throw Error(.invalidPath) }
    self.init((scheme, host.lowercased(), path))
  }

  /*@objc*/ public var string: String { matchesAllURLs ? "<all_urls>" : "\(scheme!)://\(host!)\(path!)" }
  /*@objc*/ public var matchesAllHosts: Bool { matchesAllURLs || host == "*" }
  open override var description: String { string }
  open override var hash: Int { string.hashValue }
  open override func isEqual(_ object: Any?) -> Bool { (object as? WKWebExtensionMatchPattern)?.string == string }

  /*@nonobjc*/ public func matches(_ url: URL?, options: Options = []) -> Bool {
    guard let url, let scheme = url.scheme?.lowercased() else { return false }
    let query = url.query.map { "?" + $0 } ?? ""
    return covers(scheme, url.host?.lowercased() ?? "", (url.path.isEmpty ? "/" : url.path) + query, options)
  }
  /*@nonobjc*/ public func matches(_ pattern: WKWebExtensionMatchPattern?, options: Options = []) -> Bool {
    guard let pattern else { return false }
    func covers(_ a: WKWebExtensionMatchPattern, _ b: WKWebExtensionMatchPattern) -> Bool {
      a.matchesAllURLs || !b.matchesAllURLs && a.covers(b.scheme!, b.host!, b.path!, options)
    }
    return covers(self, pattern) || options.contains(.matchBidirectionally) && covers(pattern, self)
  }
  private func covers(_ scheme: String, _ host: String, _ path: String, _ options: Options) -> Bool {
    guard !matchesAllURLs else { return scheme == "*" || Self.lock.withLock { Self.schemes.contains(scheme) } }
    if !options.contains(.ignoreSchemes) { guard self.scheme == scheme || self.scheme == "*" && ["*", "http", "https"].contains(scheme) else { return false } }
    let mine = self.host!
    guard mine == "*" || mine == host || mine.hasPrefix("*.") && (host == mine.dropFirst(2) || host.hasSuffix(mine.dropFirst(1))) else { return false }
    return options.contains(.ignorePaths) || Self.fits(Array(path.utf8), Array(self.path!.utf8))
  }
  /// Whether the text fits a pattern where * stands for any text
  private static func fits(_ text: [UInt8], _ pattern: [UInt8]) -> Bool {
    let star = UInt8(ascii: "*")
    var t = 0, p = 0, last: (p: Int, t: Int)?
    while t < text.count {
      if p < pattern.count, pattern[p] == star { last = (p, t); p += 1 }
      else if p < pattern.count, pattern[p] == text[t] { p += 1; t += 1 }
      else if let l = last { p = l.p + 1; t = l.t + 1; last = (l.p, t) }
      else { return false }
    }
    return pattern[p...].allSatisfy { $0 == star }
  }
}

// MARK: Parts of an extension

/*@objc(WKWebExtensionAction)*/ @MainActor @preconcurrency open class WKWebExtensionAction: NSObject, @unchecked Sendable {
  /*@objc*/ public private(set) weak var webExtensionContext: WKWebExtensionContext?
  /*@objc*/ public private(set) var associatedTab: (any WKWebExtensionTab)?
  init(_ context: WKWebExtensionContext, _ tab: (any WKWebExtensionTab)?) { webExtensionContext = context; associatedTab = tab }
  /*@objc*/ open func icon(for size: CGSize) -> UIImage? { webExtensionContext?.webExtension.actionIcon(for: size) }
  /*@objc*/ public var label: String { webExtensionContext?.webExtension.displayActionLabel ?? "" }
  /*@objc*/ public var badgeText: String { "" }
  /*@objc*/ open var hasUnreadBadgeText = false
  /*@objc*/ open var inspectionName: String?
  /*@objc*/ public var isEnabled: Bool { true }
  public var menuItems: [UIMenuElement] { [] }
  /// Its page would need the extension's scripts.
  /*@objc*/ public var presentsPopup: Bool { false }
  /*@objc*/ public var popupViewController: UIViewController? { nil }
  /*@objc*/ public var popupWebView: WKWebView? { nil }
  /*@objc*/ open func closePopup() {}
}

/*@objc(WKWebExtensionCommand)*/ @MainActor @preconcurrency open class WKWebExtensionCommand: NSObject, @unchecked Sendable {
  /*@objc*/ public private(set) weak var webExtensionContext: WKWebExtensionContext?
  /*@objc*/ public let id: String, title: String
  /*@objc*/ open var activationKey: String?
  open var modifierFlags: UIKeyModifierFlags = []
  init(_ context: WKWebExtensionContext, _ id: String, _ title: String) { webExtensionContext = context; self.id = id; self.title = title }
  public var menuItem: UIMenuElement { UIAction(title: title) { [weak self] _ in if let self { self.webExtensionContext?.performCommand(self) } } }
  /*@objc*/ public var keyCommand: UIKeyCommand? { nil }
}

/*@objc(WKWebExtensionMessagePort)*/ @MainActor @preconcurrency open class WKWebExtensionMessagePort: NSObject, @unchecked Sendable {
  public nonisolated static let errorDomain = "WKWebExtensionMessagePortErrorDomain"
  public struct Error: CustomNSError, Hashable, Sendable {
    public enum Code: Int, Sendable { case unknown = 1, notConnected, messageInvalid }
    public var code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { WKWebExtensionMessagePort.errorDomain }
    public var errorCode: Int { code.rawValue }
  }
  /*@objc*/ public let applicationIdentifier: String?
  init(_ identifier: String?) { applicationIdentifier = identifier }
  /*@objc*/ open var messageHandler: ((Any?, (any Swift.Error)?) -> Void)?
  /*@objc*/ open var disconnectHandler: (((any Swift.Error)?) -> Void)?
  /*@objc*/ public private(set) var isDisconnected = false
  /*@objc*/ open func sendMessage(_ message: Any?, completionHandler: (((any Swift.Error)?) -> Void)? = nil) { completionHandler?(Error(.notConnected)) }
  /*@objc*/ open func disconnect() { disconnect(throwing: nil) }
  /*@objc*/ open func disconnect(throwing error: (any Swift.Error)?) {
    guard !isDisconnected else { return }
    isDisconnected = true
    disconnectHandler?(error)
  }
}

public struct WKWebExtensionDataType: RawRepresentable, Hashable, Sendable {
  public var rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let local = Self("local"), session = Self("session"), synchronized = Self("synchronized")
}
/*@objc(WKWebExtensionDataRecord)*/ @MainActor @preconcurrency open class WKWebExtensionDataRecord: NSObject, @unchecked Sendable {
  public let displayName: String, uniqueIdentifier: String
  public var containedDataTypes: Set<WKWebExtension.DataType> { [] }
  public var errors: [any Error] { [] }
  public var totalSizeInBytes: Int { 0 }
  open func sizeInBytes(ofTypes dataTypes: Set<WKWebExtension.DataType>) -> Int { 0 }
  init(_ name: String, _ identifier: String) { displayName = name; uniqueIdentifier = identifier }
}

/*@objc(WKWebExtensionTabConfiguration)*/ @MainActor @preconcurrency open class WKWebExtensionTabConfiguration: NSObject, @unchecked Sendable {
  /*@objc*/ public internal(set) var window: (any WKWebExtensionWindow)?, index = 0, parentTab: (any WKWebExtensionTab)?, url: URL?
  /*@objc*/ public internal(set) var shouldBeActive = true, shouldAddToSelection = false, shouldBePinned = false, shouldBeMuted = false, shouldReaderModeBeActive = false
  override init() {}
}
/*@objc(WKWebExtensionWindowConfiguration)*/ @MainActor @preconcurrency open class WKWebExtensionWindowConfiguration: NSObject, @unchecked Sendable {
  /*@objc*/ public internal(set) var windowType = WKWebExtensionWindowType.normal, windowState = WKWebExtensionWindowState.normal, frame = CGRect.null
  public internal(set) var tabURLs: [URL] = [], tabs: [any WKWebExtensionTab] = [], shouldBeFocused = true, shouldBePrivate = false
  override init() {}
}

// MARK: Contexts

/*@objc(WKWebExtensionContext)*/ @MainActor @preconcurrency open class WKWebExtensionContext: NSObject, @unchecked Sendable {
  public enum PermissionStatus: Int, Sendable { case deniedExplicitly = -3, deniedImplicitly, requestedImplicitly, unknown, requestedExplicitly, grantedImplicitly, grantedExplicitly }
  public nonisolated static let errorDomain = "WKWebExtensionContextErrorDomain"
  public struct Error: CustomNSError, Hashable, Sendable {
    public enum Code: Int, Sendable { case unknown = 1, alreadyLoaded, notLoaded, baseURLAlreadyInUse, noBackgroundContent, backgroundContentFailedToLoad }
    public var code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { WKWebExtensionContext.errorDomain }
    public var errorCode: Int { code.rawValue }
    public var errorUserInfo: [String: Any] { code == .backgroundContentFailedToLoad ? [NSLocalizedDescriptionKey: "The background content failed to load, because tapsim doesn't run the scripts of extensions yet."] : [:] }
  }
  public nonisolated static let errorsDidUpdateNotification = Notification.Name("WKWebExtensionContextErrorsDidUpdateNotification")
  public nonisolated static let permissionsWereGrantedNotification = Notification.Name("WKWebExtensionContextPermissionsWereGrantedNotification")
  public nonisolated static let permissionsWereDeniedNotification = Notification.Name("WKWebExtensionContextPermissionsWereDeniedNotification")
  public nonisolated static let grantedPermissionsWereRemovedNotification = Notification.Name("WKWebExtensionContextGrantedPermissionsWereRemovedNotification")
  public nonisolated static let deniedPermissionsWereRemovedNotification = Notification.Name("WKWebExtensionContextDeniedPermissionsWereRemovedNotification")
  public nonisolated static let permissionMatchPatternsWereGrantedNotification = Notification.Name("WKWebExtensionContextPermissionMatchPatternsWereGrantedNotification")
  public nonisolated static let permissionMatchPatternsWereDeniedNotification = Notification.Name("WKWebExtensionContextPermissionMatchPatternsWereDeniedNotification")
  public nonisolated static let grantedPermissionMatchPatternsWereRemovedNotification = Notification.Name("WKWebExtensionContextGrantedPermissionMatchPatternsWereRemovedNotification")
  public nonisolated static let deniedPermissionMatchPatternsWereRemovedNotification = Notification.Name("WKWebExtensionContextDeniedPermissionMatchPatternsWereRemovedNotification")
  public struct NotificationUserInfoKey: RawRepresentable, Hashable, Sendable {
    public var rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let permissions = Self(rawValue: "permissions"), matchPatterns = Self(rawValue: "matchPatterns")
  }

  /*@objc*/ public let webExtension: WKWebExtension
  /*@objc*/ public internal(set) weak var webExtensionController: WKWebExtensionController?
  /*@objc*/ public var isLoaded: Bool { webExtensionController != nil }
  private var failures: [any Swift.Error] = []
  /*@objc*/ public var errors: [any Swift.Error] { webExtension.errors + failures }
  /*@objc*/ open var uniqueIdentifier = UUID().uuidString
  /*@objc*/ open var baseURL: URL
  /*@objc*/ open var isInspectable = false, inspectionName: String?, hasAccessToPrivateData = false, hasRequestedOptionalAccessToAllHosts = false
  open var unsupportedAPIs: Set<String>! = []
  public init(for webExtension: WKWebExtension) {
    self.webExtension = webExtension
    baseURL = URL(string: "webkit-extension://\(UUID().uuidString.lowercased())/")!
    super.init()
  }

  private func page(_ path: String?) -> URL? { isLoaded ? path.flatMap { URL(string: $0, relativeTo: baseURL)?.absoluteURL } : nil }
  /*@objc*/ public var optionsPageURL: URL? { page(webExtension.optionsPath) }
  /*@objc*/ public var overrideNewTabPageURL: URL? { page(webExtension.newTabPath) }
  /// For web views that show the extension's own pages
  /*@objc*/ public var webViewConfiguration: WKWebViewConfiguration? { webExtensionController.map { $0.configuration.webViewConfiguration.copy() as! WKWebViewConfiguration } }

  // MARK: Permissions

  /// Told as WebKit does it: one notification for what is new, and one for what is gone.
  private func tell<T: Hashable>(_ old: [T: Date], _ new: [T: Date], _ key: NotificationUserInfoKey, added: Notification.Name, removed: Notification.Name) {
    for (name, items) in [(added, Set(new.keys).subtracting(old.keys)), (removed, Set(old.keys).subtracting(new.keys))] where !items.isEmpty {
      NotificationCenter.default.post(name: name, object: self, userInfo: [key.rawValue: items])
    }
  }
  open var grantedPermissions: [WKWebExtension.Permission: Date] = [:] {
    didSet { tell(oldValue, grantedPermissions, .permissions, added: Self.permissionsWereGrantedNotification, removed: Self.grantedPermissionsWereRemovedNotification) }
  }
  open var deniedPermissions: [WKWebExtension.Permission: Date] = [:] {
    didSet { tell(oldValue, deniedPermissions, .permissions, added: Self.permissionsWereDeniedNotification, removed: Self.deniedPermissionsWereRemovedNotification) }
  }
  open var grantedPermissionMatchPatterns: [WKWebExtension.MatchPattern: Date] = [:] {
    didSet { tell(oldValue, grantedPermissionMatchPatterns, .matchPatterns, added: Self.permissionMatchPatternsWereGrantedNotification, removed: Self.grantedPermissionMatchPatternsWereRemovedNotification) }
  }
  open var deniedPermissionMatchPatterns: [WKWebExtension.MatchPattern: Date] = [:] {
    didSet { tell(oldValue, deniedPermissionMatchPatterns, .matchPatterns, added: Self.permissionMatchPatternsWereDeniedNotification, removed: Self.deniedPermissionMatchPatternsWereRemovedNotification) }
  }
  private func valid<T>(_ items: [T: Date]) -> Set<T> { Set(items.filter { $0.value > Date() }.keys) }
  public var currentPermissions: Set<WKWebExtension.Permission> { valid(grantedPermissions).subtracting(valid(deniedPermissions)) }
  public var currentPermissionMatchPatterns: Set<WKWebExtension.MatchPattern> { valid(grantedPermissionMatchPatterns).subtracting(valid(deniedPermissionMatchPatterns)) }
  /*@nonobjc*/ public func hasPermission(_ permission: WKWebExtension.Permission, in tab: (any WKWebExtensionTab)? = nil) -> Bool { currentPermissions.contains(permission) }
  /*@nonobjc*/ public func hasAccess(to url: URL, in tab: (any WKWebExtensionTab)? = nil) -> Bool { permissionStatus(for: url, in: tab).rawValue > PermissionStatus.requestedExplicitly.rawValue }
  /*@objc*/ public var hasAccessToAllURLs: Bool { currentPermissionMatchPatterns.contains { $0.matchesAllURLs } }
  /*@objc*/ public var hasAccessToAllHosts: Bool { currentPermissionMatchPatterns.contains { $0.matchesAllHosts } }
  /*@objc*/ public var hasInjectedContent: Bool { webExtension.hasInjectedContent }
  /*@nonobjc*/ public func hasInjectedContent(for url: URL) -> Bool { webExtension.scriptPatterns.contains { $0.matches(url) } && hasAccess(to: url) }
  /*@objc*/ public var hasContentModificationRules: Bool { webExtension.hasContentModificationRules }

  /*@nonobjc*/ public func permissionStatus(for permission: WKWebExtension.Permission, in tab: (any WKWebExtensionTab)? = nil) -> PermissionStatus {
    if valid(deniedPermissions).contains(permission) { return .deniedExplicitly }
    if valid(grantedPermissions).contains(permission) { return .grantedExplicitly }
    return webExtension.requestedPermissions.contains(permission) ? .requestedExplicitly : webExtension.optionalPermissions.contains(permission) ? .requestedImplicitly : .unknown
  }
  /*@nonobjc*/ public func permissionStatus(for url: URL, in tab: (any WKWebExtensionTab)? = nil) -> PermissionStatus { status { $0.matches(url) } }
  /*@nonobjc*/ public func permissionStatus(for pattern: WKWebExtension.MatchPattern, in tab: (any WKWebExtensionTab)? = nil) -> PermissionStatus { status { $0.matches(pattern) } }
  private func status(_ covers: (WKWebExtension.MatchPattern) -> Bool) -> PermissionStatus {
    if valid(deniedPermissionMatchPatterns).contains(where: covers) { return .deniedExplicitly }
    if let granted = valid(grantedPermissionMatchPatterns).first(where: covers) { return granted.matchesAllHosts ? .grantedImplicitly : .grantedExplicitly }
    return webExtension.allRequestedMatchPatterns.contains(where: covers) ? .requestedExplicitly : webExtension.optionalPermissionMatchPatterns.contains(where: covers) ? .requestedImplicitly : .unknown
  }

  private func set<T>(_ status: PermissionStatus, _ item: T, _ until: Date?, _ granted: inout [T: Date], _ denied: inout [T: Date]) {
    // Assigned only when something changes, so that nobody is told about nothing.
    func remove(_ list: inout [T: Date]) { if list[item] != nil { list[item] = nil } }
    switch status {
    case .grantedExplicitly: remove(&denied); granted[item] = until ?? .distantFuture
    case .deniedExplicitly: remove(&granted); denied[item] = until ?? .distantFuture
    default: remove(&granted); remove(&denied)
    }
  }
  /*@nonobjc*/ public func setPermissionStatus(_ status: PermissionStatus, for permission: WKWebExtension.Permission, expirationDate: Date? = nil) {
    var granted = grantedPermissions, denied = deniedPermissions
    set(status, permission, expirationDate, &granted, &denied)
    if granted != grantedPermissions { grantedPermissions = granted }
    if denied != deniedPermissions { deniedPermissions = denied }
  }
  /*@nonobjc*/ public func setPermissionStatus(_ status: PermissionStatus, for pattern: WKWebExtension.MatchPattern, expirationDate: Date? = nil) {
    var granted = grantedPermissionMatchPatterns, denied = deniedPermissionMatchPatterns
    set(status, pattern, expirationDate, &granted, &denied)
    if granted != grantedPermissionMatchPatterns { grantedPermissionMatchPatterns = granted }
    if denied != deniedPermissionMatchPatterns { deniedPermissionMatchPatterns = denied }
  }
  /*@nonobjc*/ public func setPermissionStatus(_ status: PermissionStatus, for url: URL, expirationDate: Date? = nil) {
    guard let pattern = try? WKWebExtension.MatchPattern(scheme: url.scheme ?? "", host: url.host ?? "", path: "/*") else { return }
    setPermissionStatus(status, for: pattern, expirationDate: expirationDate)
  }

  // MARK: What it does

  /*@nonobjc*/ open func loadBackgroundContent(completionHandler: @escaping ((any Swift.Error)?) -> Void) {
    let error = Error(!isLoaded ? .notLoaded : webExtension.hasBackgroundContent ? .backgroundContentFailedToLoad : .noBackgroundContent)
    if error.code == .backgroundContentFailedToLoad, !failures.contains(where: { ($0 as? Error) == error }) {
      failures.append(error)
      NotificationCenter.default.post(name: Self.errorsDidUpdateNotification, object: self)
    }
    DispatchQueue.main.async { completionHandler(error) }
  }
  /*@nonobjc*/ public func loadBackgroundContent() async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Swift.Error>) in
      loadBackgroundContent { error in if let error { done.resume(throwing: error) } else { done.resume() } }
    }
  }
  /*@objc*/ open func action(for tab: (any WKWebExtensionTab)?) -> WKWebExtension.Action? { isLoaded ? WKWebExtension.Action(self, tab) : nil }
  /*@objc*/ open func performAction(for tab: (any WKWebExtensionTab)?) {}
  public private(set) lazy var commands: [WKWebExtension.Command] = webExtension.commandTitles.map { WKWebExtension.Command(self, $0.id, $0.title) }
  /*@nonobjc*/ open func performCommand(_ command: WKWebExtension.Command) {}
  /*@nonobjc*/ open func performCommand(for event: UIKeyCommand) -> Bool { false }
  open func menuItems(for tab: any WKWebExtensionTab) -> [UIMenuElement] { [] }

  /// Tabs that the person has asked the extension to act on
  private var gestures: Set<ObjectIdentifier> = []
  /*@objc*/ open func userGesturePerformed(in tab: any WKWebExtensionTab) { gestures.insert(ObjectIdentifier(tab)) }
  /*@objc*/ open func hasActiveUserGesture(in tab: any WKWebExtensionTab) -> Bool { gestures.contains(ObjectIdentifier(tab)) }
  /*@objc*/ open func clearUserGesture(in tab: any WKWebExtensionTab) { gestures.remove(ObjectIdentifier(tab)) }

  // MARK: Windows and tabs

  public private(set) var openWindows: [any WKWebExtensionWindow] = []
  /*@objc*/ public private(set) var focusedWindow: (any WKWebExtensionWindow)?
  private var tabs: [any WKWebExtensionTab] = []
  /*@nonobjc*/ public var openTabs: Set<AnyHashable> { Set(tabs.compactMap { ($0 as? NSObject).map(AnyHashable.init) }) }
  /*@objc*/ open func didOpenWindow(_ newWindow: any WKWebExtensionWindow) { if !openWindows.contains(where: { $0 === newWindow }) { openWindows.insert(newWindow, at: 0) } }
  /*@objc*/ open func didCloseWindow(_ closedWindow: any WKWebExtensionWindow) {
    openWindows.removeAll { $0 === closedWindow }
    if focusedWindow === closedWindow { focusedWindow = nil }
  }
  /*@objc*/ open func didFocusWindow(_ focusedWindow: (any WKWebExtensionWindow)?) { self.focusedWindow = focusedWindow }
  /*@objc*/ open func didOpenTab(_ newTab: any WKWebExtensionTab) { if !tabs.contains(where: { $0 === newTab }) { tabs.append(newTab) } }
  /*@objc*/ open func didCloseTab(_ closedTab: any WKWebExtensionTab, windowIsClosing: Bool = false) { tabs.removeAll { $0 === closedTab }; clearUserGesture(in: closedTab) }
  /*@objc*/ open func didActivateTab(_ activatedTab: any WKWebExtensionTab, previousActiveTab previousTab: (any WKWebExtensionTab)? = nil) {}
  open func didSelectTabs(_ selectedTabs: [any WKWebExtensionTab]) {}
  open func didDeselectTabs(_ deselectedTabs: [any WKWebExtensionTab]) {}
  /*@objc*/ open func didMoveTab(_ movedTab: any WKWebExtensionTab, from index: Int, in oldWindow: (any WKWebExtensionWindow)? = nil) {}
  /*@objc*/ open func didReplaceTab(_ oldTab: any WKWebExtensionTab, with newTab: any WKWebExtensionTab) { didCloseTab(oldTab); didOpenTab(newTab) }
  /*@objc*/ open func didChangeTabProperties(_ properties: WKWebExtension.TabChangedProperties, for changedTab: any WKWebExtensionTab) {}
}

// MARK: Controllers

/*@objc(WKWebExtensionController)*/ @MainActor @preconcurrency open class WKWebExtensionController: NSObject, @unchecked Sendable {
  public typealias Configuration = WKWebExtensionControllerConfiguration
  /*@objc*/ open weak var delegate: (any WKWebExtensionControllerDelegate)?
  private let kept: Configuration
  /*@objc*/ public var configuration: Configuration { kept.copy() as! Configuration }
  public init(configuration: Configuration) { kept = configuration.copy() as! Configuration; super.init() }
  public override convenience init() { self.init(configuration: .default()) }

  public private(set) var extensionContexts: Set<WKWebExtensionContext> = []
  public var extensions: Set<WKWebExtension> { Set(extensionContexts.map(\.webExtension)) }
  /*@nonobjc*/ public func extensionContext(for webExtension: WKWebExtension) -> WKWebExtensionContext? { extensionContexts.first { $0.webExtension === webExtension } }
  /*@nonobjc*/ public func extensionContext(for url: URL) -> WKWebExtensionContext? { extensionContexts.first { $0.baseURL.scheme == url.scheme && $0.baseURL.host == url.host } }
  /*@nonobjc*/ open func load(_ extensionContext: WKWebExtensionContext) throws {
    guard !extensionContext.isLoaded else { throw WKWebExtensionContext.Error(.alreadyLoaded) }
    guard self.extensionContext(for: extensionContext.baseURL) == nil else { throw WKWebExtensionContext.Error(.baseURLAlreadyInUse) }
    extensionContexts.insert(extensionContext)
    extensionContext.webExtensionController = self
    for window in delegate.map({ openWindows(of: $0, for: extensionContext) }) ?? [] { extensionContext.didOpenWindow(window) }
  }
  /*@nonobjc*/ open func unload(_ extensionContext: WKWebExtensionContext) throws {
    guard extensionContexts.remove(extensionContext) != nil else { throw WKWebExtensionContext.Error(.notLoaded) }
    extensionContext.webExtensionController = nil
  }
  private func openWindows(of delegate: any WKWebExtensionControllerDelegate, for context: WKWebExtensionContext) -> [any WKWebExtensionWindow] {
#if SIM_OBJC_RUNTIME
    delegate.webExtensionController?(self, openWindowsFor: context) ?? []
#else
    delegate.webExtensionController(self, openWindowsFor: context)
#endif
  }

  /// Extensions store nothing, as their scripts don't run.
  /*@nonobjc*/ public class var allExtensionDataTypes: Set<WKWebExtension.DataType> { [.local, .session, .synchronized] }
  /*@nonobjc*/ public func dataRecords(ofTypes dataTypes: Set<WKWebExtension.DataType>) async -> [WKWebExtension.DataRecord] { [] }
  /*@nonobjc*/ public func dataRecord(ofTypes dataTypes: Set<WKWebExtension.DataType>, for extensionContext: WKWebExtensionContext) async -> WKWebExtension.DataRecord? { nil }
  /*@nonobjc*/ public func removeData(ofTypes dataTypes: Set<WKWebExtension.DataType>, from dataRecords: [WKWebExtension.DataRecord]) async {}

  /*@objc*/ open func didOpenWindow(_ newWindow: any WKWebExtensionWindow) { extensionContexts.forEach { $0.didOpenWindow(newWindow) } }
  /*@objc*/ open func didCloseWindow(_ closedWindow: any WKWebExtensionWindow) { extensionContexts.forEach { $0.didCloseWindow(closedWindow) } }
  /*@objc*/ open func didFocusWindow(_ focusedWindow: (any WKWebExtensionWindow)?) { extensionContexts.forEach { $0.didFocusWindow(focusedWindow) } }
  /*@objc*/ open func didOpenTab(_ newTab: any WKWebExtensionTab) { extensionContexts.forEach { $0.didOpenTab(newTab) } }
  /*@objc*/ open func didCloseTab(_ closedTab: any WKWebExtensionTab, windowIsClosing: Bool = false) { extensionContexts.forEach { $0.didCloseTab(closedTab, windowIsClosing: windowIsClosing) } }
  /*@objc*/ open func didActivateTab(_ activatedTab: any WKWebExtensionTab, previousActiveTab previousTab: (any WKWebExtensionTab)? = nil) { extensionContexts.forEach { $0.didActivateTab(activatedTab, previousActiveTab: previousTab) } }
  open func didSelectTabs(_ selectedTabs: [any WKWebExtensionTab]) { extensionContexts.forEach { $0.didSelectTabs(selectedTabs) } }
  open func didDeselectTabs(_ deselectedTabs: [any WKWebExtensionTab]) { extensionContexts.forEach { $0.didDeselectTabs(deselectedTabs) } }
  /*@objc*/ open func didMoveTab(_ movedTab: any WKWebExtensionTab, from index: Int, in oldWindow: (any WKWebExtensionWindow)? = nil) { extensionContexts.forEach { $0.didMoveTab(movedTab, from: index, in: oldWindow) } }
  /*@objc*/ open func didReplaceTab(_ oldTab: any WKWebExtensionTab, with newTab: any WKWebExtensionTab) { extensionContexts.forEach { $0.didReplaceTab(oldTab, with: newTab) } }
  /*@objc*/ open func didChangeTabProperties(_ properties: WKWebExtension.TabChangedProperties, for changedTab: any WKWebExtensionTab) { extensionContexts.forEach { $0.didChangeTabProperties(properties, for: changedTab) } }
}

/*@objc(WKWebExtensionControllerConfiguration)*/ @MainActor @preconcurrency open class WKWebExtensionControllerConfiguration: NSObject, NSCopying, @unchecked Sendable {
  /*@objc*/ public private(set) var isPersistent = true
  /*@objc*/ public private(set) var identifier: UUID?
  /*@objc*/ open var webViewConfiguration: WKWebViewConfiguration! = WKWebViewConfiguration()
  /*@objc*/ open var defaultWebsiteDataStore: WKWebsiteDataStore! = .default()
  override init() { super.init() }
  /*@nonobjc*/ public class func `default`() -> WKWebExtensionControllerConfiguration { WKWebExtensionControllerConfiguration() }
  /*@nonobjc*/ public class func nonPersistent() -> WKWebExtensionControllerConfiguration {
    let made = WKWebExtensionControllerConfiguration()
    made.isPersistent = false
    made.defaultWebsiteDataStore = .nonPersistent()
    return made
  }
  /*@nonobjc*/ public convenience init(identifier: UUID) { self.init(); self.identifier = identifier }
  public nonisolated func copy(with zone: NSZone? = nil) -> Any {
    MainActor.assumeIsolated {
      let copy = WKWebExtensionControllerConfiguration()
      copy.isPersistent = isPersistent; copy.identifier = identifier; copy.defaultWebsiteDataStore = defaultWebsiteDataStore
      // The same one, so that scripts added to it later count too.
      copy.webViewConfiguration = webViewConfiguration
      return copy
    }
  }
}
