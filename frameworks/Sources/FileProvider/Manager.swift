import Foundation
import FoundationNetworking
import UniformTypeIdentifiers

// The app's side of a file provider: its domains, which stay in Library/FileProvider of its home, and their folders.
// The files themselves come from the app's extension. Extensions don't run here, so a domain is empty: there is nothing to
// signal, wait for or synchronize, and an item other than the root is not found.
private struct Kept: Codable {
  var id: String, name: String, path: String, isHidden: Bool, isReplicated: Bool, reason: String?
  init(_ it: NSFileProviderDomain) { id = it.identifier.rawValue; name = it.displayName; path = it.pathRelativeToDocumentStorage; isHidden = it.isHidden; isReplicated = it.isReplicated }
  var domain: NSFileProviderDomain {
    let it = NSFileProviderDomain(identifier: NSFileProviderDomainIdentifier(id), displayName: name, pathRelativeToDocumentStorage: path)
    it.isHidden = isHidden; it.isReplicated = isReplicated; it.isDisconnected = reason != nil; return it
  }
}
private enum Domains {
  static let lock = NSLock()
  static var folder: URL { URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/FileProvider") }
  static var list: URL { folder.appendingPathComponent("domains.json") }
  static func read() -> [Kept] { (try? JSONDecoder().decode([Kept].self, from: Data(contentsOf: list))) ?? [] }
  static func change(_ body: (inout [Kept]) throws -> Void) throws {
    try lock.withLock { var all = read(); try body(&all); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try JSONEncoder().encode(all).write(to: list, options: .atomic) }
  }
  static func safe(_ id: String) -> String { id.isEmpty || id.hasPrefix(".") || id.contains("/") ? "domain-" + Data(id.utf8).map { String(format: "%02x", $0) }.joined() : id }
}
open class NSFileProviderManager: NSObject, @unchecked Sendable {
  private static let shared = NSFileProviderManager(domain: nil)
  open class var `default`: NSFileProviderManager { shared }
  private let id: String?
  private init(domain: String?) { id = domain }
  /// Works for a domain that was added.
  public convenience init?(for domain: NSFileProviderDomain) { guard Domains.lock.withLock({ Domains.read() }).contains(where: { $0.id == domain.identifier.rawValue }) else { return nil }; self.init(domain: domain.identifier.rawValue) }

  open var documentStorageURL: URL { made("File Provider Storage") }
  open var providerIdentifier: String { Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName }
  private var root: URL { made(id.map { "Domains/" + Domains.safe($0) } ?? "Domains") }
  private func made(_ path: String) -> URL { let url = Domains.folder.appendingPathComponent(path, isDirectory: true); try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true); return url }
  open func temporaryDirectoryURL() throws -> URL { made("Temporary/" + Domains.safe(id ?? "default")) }
  open func stateDirectoryURL() throws -> URL { made("State/" + Domains.safe(id ?? "default")) }

  /// Answers on another queue, as the system's process does.
  private static func say(_ body: @escaping () -> Void) { nonisolated(unsafe) let body = body; DispatchQueue.global().async { body() } }
  private static func attempt(_ done: @escaping ((any Error)?) -> Void, _ body: () throws -> Void) { do { try body(); say { done(nil) } } catch { say { done(error) } } }
  private func known(_ done: @escaping ((any Error)?) -> Void) { Self.attempt(done) { if let id, !Domains.lock.withLock({ Domains.read() }).contains(where: { $0.id == id }) { throw NSFileProviderError(.providerDomainNotFound) } } }
  private func only(_ item: NSFileProviderItemIdentifier, _ done: @escaping ((any Error)?) -> Void) { if item == .rootContainer || item == .workingSet || item == .trashContainer { known(done) } else { Self.say { done(Self.unknown(item)) } } }
  private static func unknown(_ item: NSFileProviderItemIdentifier) -> any Error { NSFileProviderError(.noSuchItem, userInfo: [NSFileProviderErrorNonExistentItemIdentifierKey: item.rawValue]) }

  // Domains
  open class func add(_ domain: NSFileProviderDomain, completionHandler: @escaping ((any Error)?) -> Void) {
    attempt(completionHandler) { try Domains.change { all in let new = Kept(domain); if let i = all.firstIndex(where: { $0.id == new.id }) { all[i] = new } else { all.append(new) } }; _ = NSFileProviderManager(domain: domain.identifier.rawValue).root }
  }
  open class func getDomainsWithCompletionHandler(_ done: @escaping ([NSFileProviderDomain], (any Error)?) -> Void) { let all = Domains.lock.withLock { Domains.read() }; say { done(all.map(\.domain), nil) } }
  open class func domains() async throws -> [NSFileProviderDomain] { Domains.lock.withLock { Domains.read() }.map(\.domain) }
  private class func drop(_ ids: [String]) throws {
    for id in ids { for part in ["Domains", "Temporary", "State"] { try? FileManager.default.removeItem(at: Domains.folder.appendingPathComponent(part + "/" + Domains.safe(id))) } }
  }
  open class func remove(_ domain: NSFileProviderDomain, completionHandler: @escaping ((any Error)?) -> Void) { remove(domain, mode: .removeAll) { _, error in completionHandler(error) } }
  /// Gives the folder with what was kept, if the mode asks for it and there is something.
  open class func remove(_ domain: NSFileProviderDomain, mode: DomainRemovalMode, completionHandler: @escaping (URL?, (any Error)?) -> Void) {
    let id = domain.identifier.rawValue; var kept: URL?
    do {
      try Domains.change { all in guard let i = all.firstIndex(where: { $0.id == id }) else { throw NSFileProviderError(.providerDomainNotFound) }; all.remove(at: i) }
      let root = NSFileProviderManager(domain: id).root, files = FileManager.default
      if mode != .removeAll, !((try? files.contentsOfDirectory(atPath: root.path)) ?? []).isEmpty {
        let to = Domains.folder.appendingPathComponent("Preserved/\(Domains.safe(id))-\(UUID().uuidString)"); try files.createDirectory(at: to.deletingLastPathComponent(), withIntermediateDirectories: true); try files.moveItem(at: root, to: to); kept = to
      }
      try drop([id])
    } catch { return say { completionHandler(nil, error) } }
    let result = kept; say { completionHandler(result, nil) }
  }
  open class func removeAllDomains(completionHandler: @escaping ((any Error)?) -> Void) { attempt(completionHandler) { var ids: [String] = []; try Domains.change { ids = $0.map(\.id); $0 = [] }; try drop(ids) } }
  /// Files that the app already has become the domain's.
  open class func `import`(_ domain: NSFileProviderDomain, fromDirectoryAt url: URL, completionHandler: @escaping ((any Error)?) -> Void) {
    attempt(completionHandler) {
      let root = NSFileProviderManager(domain: domain.identifier.rawValue).root
      for name in try FileManager.default.contentsOfDirectory(atPath: url.path) { try FileManager.default.moveItem(at: url.appendingPathComponent(name), to: root.appendingPathComponent(name)) }
      try Domains.change { all in if !all.contains(where: { $0.id == domain.identifier.rawValue }) { all.append(Kept(domain)) } }
    }
  }
  private func mark(_ reason: String?, _ done: @escaping ((any Error)?) -> Void) {
    Self.attempt(done) { try Domains.change { all in guard let i = all.firstIndex(where: { $0.id == id }) else { throw NSFileProviderError(.providerDomainNotFound) }; all[i].reason = reason } }
  }
  open func disconnect(reason: String, options: DisconnectionOptions = [], completionHandler: @escaping ((any Error)?) -> Void) { mark(reason, completionHandler) }
  open func reconnect(completionHandler: @escaping ((any Error)?) -> Void) { mark(nil, completionHandler) }

  // Items
  open func getUserVisibleURL(for item: NSFileProviderItemIdentifier, completionHandler: @escaping (URL?, (any Error)?) -> Void) { let root = root; only(item) { completionHandler($0 == nil ? root : nil, $0) } }
  open class func getIdentifierForUserVisibleFile(at url: URL, completionHandler: @escaping (NSFileProviderItemIdentifier?, NSFileProviderDomainIdentifier?, (any Error)?) -> Void) {
    let path = url.standardizedFileURL.path, found = Domains.lock.withLock { Domains.read() }.first { NSFileProviderManager(domain: $0.id).root.standardizedFileURL.path == path }?.id
    say { if let found { completionHandler(.rootContainer, NSFileProviderDomainIdentifier(found), nil) } else { completionHandler(nil, nil, NSFileProviderError(.noSuchItem)) } }
  }
  open func signalEnumerator(for item: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { known(completionHandler) }
  open func reimportItems(below item: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { only(item, completionHandler) }
  open func waitForChanges(below item: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { only(item, completionHandler) }
  open func waitForStabilization(completionHandler: @escaping ((any Error)?) -> Void) { known(completionHandler) }
  open func evictItem(identifier item: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { Self.say { completionHandler(item == .rootContainer ? NSFileProviderError(.nonEvictable) : Self.unknown(item)) } }
  open func requestDownloadForItem(withIdentifier item: NSFileProviderItemIdentifier, requestedRange: NSRange? = nil, completionHandler: @escaping ((any Error)?) -> Void) { only(item, completionHandler) }
  open func requestDownloadForItem(withIdentifier item: NSFileProviderItemIdentifier, requestedRange: NSRange? = nil) async throws { try await wait { requestDownloadForItem(withIdentifier: item, requestedRange: requestedRange, completionHandler: $0) } }
  open func requestModification(of fields: NSFileProviderItemFields, forItemWithIdentifier item: NSFileProviderItemIdentifier, options: NSFileProviderModifyItemOptions = [], completionHandler: @escaping ((any Error)?) -> Void) { only(item, completionHandler) }
  open func register(_ task: URLSessionTask, forItemWithIdentifier item: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { Self.say { completionHandler(nil) } }
  open func signalErrorResolved(_ error: any Error, completionHandler: @escaping ((any Error)?) -> Void) { known(completionHandler) }
  open func globalProgress(for kind: Progress.FileOperationKind) -> Progress { let it = Progress(totalUnitCount: 0); it.kind = .file; it.setUserInfoObject(kind, forKey: .fileOperationKindKey); return it }
  open func enumeratorForMaterializedItems() -> any NSFileProviderEnumerator { Nothing() }
  open func enumeratorForPendingItems() -> any NSFileProviderPendingSetEnumerator { Nothing() }

  // Placeholders stand beside the place of a file that isn't there yet.
  open class func placeholderURL(for url: URL) -> URL { url.deletingLastPathComponent().appendingPathComponent(".\(url.lastPathComponent).icloud") }
  open class func writePlaceholder(at url: URL, withMetadata item: NSFileProviderItem) throws {
    let about: [String: Any] = ["NSURLNameKey": item.filename, "NSURLFileSizeKey": item.documentSize?.intValue ?? 0]
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true); try PropertyListSerialization.data(fromPropertyList: about, format: .binary, options: 0).write(to: url)
  }

  // For macOS and for tests of extensions
  open func claimKnownFolders(_ folders: NSFileProviderKnownFolderLocations, localizedReason: String, completionHandler: @escaping ((any Error)?) -> Void) { Self.say { completionHandler(_unavailable()) } }
  open func releaseKnownFolders(_ folders: NSFileProviderKnownFolders, localizedReason: String, completionHandler: @escaping ((any Error)?) -> Void) { Self.say { completionHandler(_unavailable()) } }
  open class func checkDomainsCanBeStoredOnVolume(at url: URL) throws -> EligibilityResult { throw _unavailable() }
  open func listAvailableTestingOperations() throws -> [any NSFileProviderTestingOperation] { [] }
  open func run(_ operations: [any NSFileProviderTestingOperation]) throws -> [AnyHashable: any Error] { throw _unavailable() }
  open func requestDiagnosticCollection(for item: NSFileProviderItemIdentifier, errorReason: any Error, completionHandler: @escaping ((any Error)?) -> Void) { Self.say { completionHandler(nil) } }
  private func wait(_ body: (@escaping ((any Error)?) -> Void) -> Void) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in body { error in if let error { done.resume(throwing: error) } else { done.resume() } } } }

  open func getUserVisibleURL(for a: NSFileProviderItemIdentifier) async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in getUserVisibleURL(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func getIdentifierForUserVisibleFile(at: URL) async throws -> (NSFileProviderItemIdentifier, NSFileProviderDomainIdentifier) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(NSFileProviderItemIdentifier, NSFileProviderDomainIdentifier), any Error>) in getIdentifierForUserVisibleFile(at: at, completionHandler: { x, y, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (x!, y!)) } }) } }
  open func reimportItems(below: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in reimportItems(below: below, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func evictItem(identifier: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in evictItem(identifier: identifier, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func requestModification(of: NSFileProviderItemFields, forItemWithIdentifier: NSFileProviderItemIdentifier, options: NSFileProviderModifyItemOptions = []) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestModification(of: of, forItemWithIdentifier: forItemWithIdentifier, options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func register(_ a: URLSessionTask, forItemWithIdentifier: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in register(a, forItemWithIdentifier: forItemWithIdentifier, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func signalEnumerator(for a: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in signalEnumerator(for: a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func waitForChanges(below: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in waitForChanges(below: below, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func `import`(_ a: NSFileProviderDomain, fromDirectoryAt: URL) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in `import`(a, fromDirectoryAt: fromDirectoryAt, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func add(_ a: NSFileProviderDomain) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in add(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func getDomainsWithCompletionHandler() async throws -> [NSFileProviderDomain] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NSFileProviderDomain], any Error>) in getDomainsWithCompletionHandler({ x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  public static func remove(_ a: NSFileProviderDomain) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in remove(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func remove(_ a: NSFileProviderDomain, mode: NSFileProviderManager.DomainRemovalMode) async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in remove(a, mode: mode, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func removeAllDomains() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeAllDomains(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func disconnect(reason: String, options: NSFileProviderManager.DisconnectionOptions = []) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in disconnect(reason: reason, options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func reconnect() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in reconnect(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func waitForStabilization() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in waitForStabilization(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func claimKnownFolders(_ a: NSFileProviderKnownFolderLocations, localizedReason: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in claimKnownFolders(a, localizedReason: localizedReason, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func releaseKnownFolders(_ a: NSFileProviderKnownFolders, localizedReason: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in releaseKnownFolders(a, localizedReason: localizedReason, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func signalErrorResolved(_ a: any Error) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in signalErrorResolved(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func requestDiagnosticCollection(for a: NSFileProviderItemIdentifier, errorReason: any Error) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestDiagnosticCollection(for: a, errorReason: errorReason, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
private final class Nothing: NSObject, NSFileProviderPendingSetEnumerator {
  func enumerateItems(for observer: any NSFileProviderEnumerationObserver, startingAt page: NSFileProviderPage) { observer.finishEnumerating(upTo: nil) }
  func enumerateChanges(for observer: any NSFileProviderChangeObserver, from anchor: NSFileProviderSyncAnchor) { observer.finishEnumeratingChanges(upTo: anchor, moreComing: false) }
  func currentSyncAnchor(completionHandler: @escaping (NSFileProviderSyncAnchor?) -> Void) { completionHandler(NSFileProviderSyncAnchor(Data())) }
}

// Items of older extensions only have an identifier for their type, and no versions.
extension NSFileProviderItemProtocol {
  public var contentType: UTType { UTType(typeIdentifier) ?? .data }
  public var itemVersion: NSFileProviderItemVersion { NSFileProviderItemVersion(contentVersion: versionIdentifier ?? Data(), metadataVersion: Data()) }
  public var typeAndCreator: NSFileProviderTypeAndCreator { NSFileProviderTypeAndCreator() }
}
