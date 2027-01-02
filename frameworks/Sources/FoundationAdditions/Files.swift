import Foundation

extension URL {
  private static func folder(_ kind: FileManager.SearchPathDirectory) -> URL {
    FileManager.default.urls(for: kind, in: .userDomainMask).first ?? homeDirectory
  }
  public static var documentsDirectory: URL { folder(.documentDirectory) }
  public static var cachesDirectory: URL { folder(.cachesDirectory) }
  public static var libraryDirectory: URL { folder(.libraryDirectory) }
  public static var applicationSupportDirectory: URL { folder(.applicationSupportDirectory) }
  public static var downloadsDirectory: URL { folder(.downloadsDirectory) }
  public static var desktopDirectory: URL { folder(.desktopDirectory) }
  public static var picturesDirectory: URL { folder(.picturesDirectory) }
  public static var moviesDirectory: URL { folder(.moviesDirectory) }
  public static var musicDirectory: URL { folder(.musicDirectory) }
  public static var sharedPublicDirectory: URL { folder(.sharedPublicDirectory) }
  public static var applicationDirectory: URL { folder(.applicationDirectory) }
  public static var userDirectory: URL { folder(.userDirectory) }
}

extension FileManager {
  /// A folder that an app shares with its extensions. It is in `SIMULATOR_SHARED_CONTAINERS` if that is set, so that several
  /// apps can share it, and otherwise in the app's own home. Any group is allowed, since there are no entitlements here.
  /*@objc(containerURLForSecurityApplicationGroupIdentifier:)*/ open func containerURL(forSecurityApplicationGroupIdentifier group: String) -> URL? {
    guard !group.isEmpty, !group.contains("/"), group != ".." else { return nil }
    let library = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Library", isDirectory: true)
    // No space in the name, as on iOS: apps read such files with `url.path()`, which would turn it into %20.
    let root = ProcessInfo.processInfo.environment["SIMULATOR_SHARED_CONTAINERS"].map { URL(fileURLWithPath: $0, isDirectory: true) } ?? library.appendingPathComponent("AppGroup", isDirectory: true)
    let old = library.appendingPathComponent("Group Containers", isDirectory: true)  // its name until January 2027
    if fileExists(atPath: old.path), !fileExists(atPath: root.path) { try? moveItem(at: old, to: root) }
    let folder = root.appendingPathComponent(group, isDirectory: true)
    try? createDirectory(at: folder.appendingPathComponent("Library/Caches"), withIntermediateDirectories: true)
    return folder
  }
#if !SIM_OBJC_RUNTIME
  /// As on an iPhone, where the Files app shows what an app threw away: in a hidden folder of its documents.
  public func trashItem(at url: URL, resultingItemURL: UnsafeMutablePointer<NSURL?>?) throws {
    let trash = URL.documentsDirectory.appendingPathComponent(".Trash", isDirectory: true), name = url.deletingPathExtension().lastPathComponent, kind = url.pathExtension
    try createDirectory(at: trash, withIntermediateDirectories: true)
    var place = trash.appendingPathComponent(url.lastPathComponent), count = 1
    while fileExists(atPath: place.path) { count += 1; place = trash.appendingPathComponent("\(name) \(count)" + (kind.isEmpty ? "" : "." + kind)) }
    try moveItem(at: url, to: place)
    resultingItemURL?.pointee = place as NSURL
  }
#endif
  /// Files in iCloud are in a folder of their own, and always here. Without SIM_ICLOUD nobody is signed in, as in a new simulator.
  public var ubiquityIdentityToken: (any NSCoding & NSCopying & NSObjectProtocol)? { _CloudFiles.root == nil ? nil : "simulated-user" as NSString }
  /// The container, made when it is asked for. nil means the first one in the app's entitlements.
  public func url(forUbiquityContainerIdentifier identifier: String?) -> URL? { _CloudFiles.container(identifier) }
  public func isUbiquitousItem(at url: URL) -> Bool { _CloudFiles.holds(url) }
  public func startDownloadingUbiquitousItem(at url: URL) throws { guard _CloudFiles.holds(url), fileExists(atPath: url.path) else { throw CocoaError(.fileNoSuchFile) } }
  public func evictUbiquitousItem(at url: URL) throws { try startDownloadingUbiquitousItem(at: url) }
  public func setUbiquitous(_ flag: Bool, itemAt url: URL, destinationURL: URL) throws {
    guard _CloudFiles.root != nil else { throw CocoaError(CocoaError.Code(rawValue: 4353)) }
    guard _CloudFiles.holds(flag ? destinationURL : url) else { throw CocoaError(.fileWriteInvalidFileName) }
    try moveItem(at: url, to: destinationURL)
  }
  public func url(forPublishingUbiquitousItemAt url: URL, expiration: AutoreleasingUnsafeMutablePointer<NSDate?>?) throws -> URL { throw CocoaError(CocoaError.Code(rawValue: 4353)) }
}

/// Where files in iCloud are: with SIM_ICLOUD=1 in the app's Library, and with SIM_ICLOUD=<folder> in that folder, which several apps can share.
public enum _CloudFiles {
  public static let root: URL? = {
    guard let text = ProcessInfo.processInfo.environment["SIM_ICLOUD"], !text.isEmpty, text != "0" else { return nil }
    return (text == "1" ? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library", isDirectory: true) : URL(fileURLWithPath: text, isDirectory: true)).appendingPathComponent("Mobile Documents", isDirectory: true)
  }()
  /// The first container in the app's entitlements, which simbuild puts into the app
  public static let mainContainer: String = {
    let app = Bundle.main, all = (try? Data(contentsOf: app.bundleURL.appendingPathComponent("archived-expanded-entitlements.xcent"))).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }
    return ["com.apple.developer.icloud-container-identifiers", "com.apple.developer.ubiquity-container-identifiers"].lazy.compactMap { (all?[$0] as? [String])?.first }.first ?? "iCloud." + (app.bundleIdentifier ?? "app")
  }()
  public static func container(_ identifier: String?) -> URL? {
    guard let root else { simulatorHint("SIM_ICLOUD", "No iCloud account is signed in. Start the app with SIM_ICLOUD=1 to sign in to a stand-in for iCloud Drive."); return nil }
    let name = (identifier ?? mainContainer).replacingOccurrences(of: ".", with: "~")
    guard !name.isEmpty, !name.contains("/") else { return nil }
    let folder = root.appendingPathComponent(name, isDirectory: true)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    lock.withLock { _ = opened.insert(folder) }
    return folder
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var opened: Set<URL> = []
  /// The containers that this app uses: its first, and those that it asked for
  public static var containers: [URL] { container(nil) == nil ? [] : lock.withLock { opened.sorted { $0.path < $1.path } } }
  public static func holds(_ url: URL) -> Bool { root.map { url.standardizedFileURL.path.hasPrefix($0.standardizedFileURL.path + "/") } ?? false }
}

#if SIM_OBJC_RUNTIME
/// Objective-C's, so that subclasses may override what an extension fulfils.
@objc public protocol NSFilePresenter: NSObjectProtocol {
  var presentedItemURL: URL? { get }
  var presentedItemOperationQueue: OperationQueue { get }
  @objc optional func relinquishPresentedItem(toReader reader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
  @objc optional func relinquishPresentedItem(toWriter writer: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
  @objc optional func savePresentedItemChanges(completionHandler: @escaping @Sendable (Error?) -> Void)
  @objc optional func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable (Error?) -> Void)
  @objc(presentedItemDidMoveToURL:) optional func presentedItemDidMove(to newURL: URL)
  @objc optional func presentedItemDidChange()
  @objc(presentedSubitemDidAppearAtURL:) optional func presentedSubitemDidAppear(at url: URL)
  @objc(presentedSubitemDidChangeAtURL:) optional func presentedSubitemDidChange(at url: URL)
}
extension NSFilePresenter {
  fileprivate func presentedItemDidMove(to newURL: URL) { presentedItemDidMove?(to: newURL) }
  fileprivate func presentedItemDidChange() { presentedItemDidChange?() }
  fileprivate func presentedSubitemDidChange(at url: URL) { presentedSubitemDidChange?(at: url) }
}
#else
public protocol NSFilePresenter: NSObjectProtocol {
  var presentedItemURL: URL? { get }
  var presentedItemOperationQueue: OperationQueue { get }
  func relinquishPresentedItem(toReader reader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
  func relinquishPresentedItem(toWriter writer: @escaping @Sendable ((@Sendable () -> Void)?) -> Void)
  func savePresentedItemChanges(completionHandler: @escaping @Sendable (Error?) -> Void)
  func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable (Error?) -> Void)
  func presentedItemDidMove(to newURL: URL)
  func presentedItemDidChange()
  func presentedSubitemDidAppear(at url: URL)
  func presentedSubitemDidChange(at url: URL)
}
extension NSFilePresenter {
  public func relinquishPresentedItem(toReader reader: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { reader(nil) }
  public func relinquishPresentedItem(toWriter writer: @escaping @Sendable ((@Sendable () -> Void)?) -> Void) { writer(nil) }
  public func savePresentedItemChanges(completionHandler: @escaping @Sendable (Error?) -> Void) { completionHandler(nil) }
  public func accommodatePresentedItemDeletion(completionHandler: @escaping @Sendable (Error?) -> Void) { completionHandler(nil) }
  public func presentedItemDidMove(to newURL: URL) {}
  public func presentedItemDidChange() {}
  public func presentedSubitemDidAppear(at url: URL) {}
  public func presentedSubitemDidChange(at url: URL) {}
}
#endif

open class NSFileAccessIntent: NSObject, @unchecked Sendable {
  public let url: URL
  let writes: Bool
  init(_ url: URL, writes: Bool) { self.url = url; self.writes = writes }
  open class func readingIntent(with url: URL, options: NSFileCoordinator.ReadingOptions = []) -> Self { unsafeDowncast(NSFileAccessIntent(url, writes: false), to: Self.self) }
  open class func writingIntent(with url: URL, options: NSFileCoordinator.WritingOptions = []) -> Self { unsafeDowncast(NSFileAccessIntent(url, writes: true), to: Self.self) }
}

#if SIM_OBJC_RUNTIME
public typealias _ErrorPlace = NSErrorPointer
#else
public typealias _ErrorPlace = UnsafeMutablePointer<NSError?>?
#endif
/// Lets one part of an app at a time change a file, and tells the others. It works within one process: an app and its extension
/// do not wait for each other.
open class NSFileCoordinator: NSObject, @unchecked Sendable {
  public struct ReadingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let withoutChanges = Self(rawValue: 1), resolvesSymbolicLink = Self(rawValue: 2), immediatelyAvailableMetadataOnly = Self(rawValue: 4), forUploading = Self(rawValue: 8)
  }
  public struct WritingOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let forDeleting = Self(rawValue: 1), forMoving = Self(rawValue: 2), forMerging = Self(rawValue: 4), forReplacing = Self(rawValue: 8), contentIndependentMetadataOnly = Self(rawValue: 16)
  }
  private struct Weak: @unchecked Sendable { weak var presenter: (any NSFilePresenter)? }
  private nonisolated(unsafe) static var presenters: [any NSFilePresenter] = []
  private static let listLock = NSLock()
  /// One access at a time in the whole process. It can be entered again on the same thread, for coordinations inside others.
  private static let access = NSRecursiveLock()

  open class func addFilePresenter(_ presenter: any NSFilePresenter) { listLock.withLock { presenters.append(presenter) } }
  open class func removeFilePresenter(_ presenter: any NSFilePresenter) { listLock.withLock { presenters.removeAll { $0 === presenter } } }
  open class var filePresenters: [any NSFilePresenter] { listLock.withLock { presenters } }

  private weak var own: (any NSFilePresenter)?
  private let cancelled = NSLock(), state = State()
  private final class State: @unchecked Sendable { var cancelled = false }
  open var purposeIdentifier = UUID().uuidString
  public init(filePresenter: (any NSFilePresenter)? = nil) { own = filePresenter; super.init() }
  public override convenience init() { self.init(filePresenter: nil) }
  open func cancel() { cancelled.withLock { state.cancelled = true } }

  private func run(_ error: _ErrorPlace, _ body: () -> Void) -> Bool {
    if cancelled.withLock({ state.cancelled }) { error?.pointee = CocoaError(.userCancelled) as NSError; return false }
    Self.access.lock()
    defer { Self.access.unlock() }
    body()
    return true
  }
  private func tell(_ url: URL, _ event: @escaping @Sendable (any NSFilePresenter) -> Void) {
    let path = url.standardizedFileURL.path
    for presenter in Self.filePresenters where presenter !== own {
      guard let shown = presenter.presentedItemURL?.standardizedFileURL.path else { continue }
      let boxed = Weak(presenter: presenter)
      if shown == path { presenter.presentedItemOperationQueue.addOperation { if let presenter = boxed.presenter { event(presenter) } } }
      else if path.hasPrefix(shown + "/") { presenter.presentedItemOperationQueue.addOperation { boxed.presenter?.presentedSubitemDidChange(at: url) } }
    }
  }

  open func coordinate(readingItemAt url: URL, options: ReadingOptions = [], error: _ErrorPlace, byAccessor reader: (URL) -> Void) {
    _ = run(error) { reader(options.contains(.resolvesSymbolicLink) ? url.resolvingSymlinksInPath() : url) }
  }
  open func coordinate(writingItemAt url: URL, options: WritingOptions = [], error: _ErrorPlace, byAccessor writer: (URL) -> Void) {
    if run(error, { writer(url) }) { tell(url) { $0.presentedItemDidChange() } }
  }
  open func coordinate(readingItemAt reading: URL, options: ReadingOptions = [], writingItemAt writing: URL, options writingOptions: WritingOptions = [],
                       error: _ErrorPlace, byAccessor body: (URL, URL) -> Void) {
    if run(error, { body(reading, writing) }) { tell(writing) { $0.presentedItemDidChange() } }
  }
  open func coordinate(writingItemAt first: URL, options: WritingOptions = [], writingItemAt second: URL, options secondOptions: WritingOptions = [],
                       error: _ErrorPlace, byAccessor body: (URL, URL) -> Void) {
    if run(error, { body(first, second) }) { tell(first) { $0.presentedItemDidChange() }; tell(second) { $0.presentedItemDidChange() } }
  }
  open func coordinate(with intents: [NSFileAccessIntent], queue: OperationQueue, byAccessor accessor: @escaping @Sendable (Error?) -> Void) {
    queue.addOperation {
      var error: NSError?
      if self.run(&error, { accessor(nil) }) { for intent in intents where intent.writes { self.tell(intent.url) { $0.presentedItemDidChange() } } } else { accessor(error) }
    }
  }
  open func item(at old: URL, willMoveTo new: URL) {}
  open func item(at old: URL, didMoveTo new: URL) { tell(old) { $0.presentedItemDidMove(to: new) } }
}

/// What `didChangeExternallyNotification` says on Apple's platforms. It is never posted here.
public let NSUbiquitousKeyValueStoreChangeReasonKey = "NSUbiquitousKeyValueStoreChangeReasonKey", NSUbiquitousKeyValueStoreChangedKeysKey = "NSUbiquitousKeyValueStoreChangedKeysKey"
public let NSUbiquitousKeyValueStoreServerChange = 0, NSUbiquitousKeyValueStoreInitialSyncChange = 1, NSUbiquitousKeyValueStoreQuotaViolationChange = 2, NSUbiquitousKeyValueStoreAccountChange = 3
/// iCloud's key-value store, for a device where nobody is signed in: values stay on this machine.
extension Notification.Name {
  /// Never sent: nobody signs in to iCloud here.
  public static let NSUbiquityIdentityDidChange = Notification.Name("NSUbiquityIdentityDidChangeNotification")
}
open class NSUbiquitousKeyValueStore: NSObject, @unchecked Sendable {
  public static let `default` = NSUbiquitousKeyValueStore()
  public static let didChangeExternallyNotification = Notification.Name("NSUbiquitousKeyValueStoreDidChangeExternallyNotification")
  private static let name = "simulator.NSUbiquitousKeyValueStore"
  private let defaults = UserDefaults(suiteName: name)!
  open func object(forKey key: String) -> Any? { defaults.object(forKey: key) }
  open func set(_ value: Any?, forKey key: String) { defaults.set(value, forKey: key) }
  open func removeObject(forKey key: String) { defaults.removeObject(forKey: key) }
  open func string(forKey key: String) -> String? { defaults.string(forKey: key) }
  open func array(forKey key: String) -> [Any]? { defaults.array(forKey: key) }
  open func dictionary(forKey key: String) -> [String: Any]? { defaults.dictionary(forKey: key) }
  open func data(forKey key: String) -> Data? { defaults.data(forKey: key) }
  open func longLong(forKey key: String) -> Int64 { Int64(defaults.integer(forKey: key)) }
  open func double(forKey key: String) -> Double { defaults.double(forKey: key) }
  open func bool(forKey key: String) -> Bool { defaults.bool(forKey: key) }
  open func set(_ value: String?, forKey key: String) { defaults.set(value, forKey: key) }
  open func set(_ value: Data?, forKey key: String) { defaults.set(value, forKey: key) }
  open func set(_ value: [Any]?, forKey key: String) { defaults.set(value, forKey: key) }
  open func set(_ value: [String: Any]?, forKey key: String) { defaults.set(value, forKey: key) }
  open func set(_ value: Int64, forKey key: String) { defaults.set(Int(value), forKey: key) }
  open func set(_ value: Double, forKey key: String) { defaults.set(value, forKey: key) }
  open func set(_ value: Bool, forKey key: String) { defaults.set(value, forKey: key) }
  open var dictionaryRepresentation: [String: Any] { UserDefaults.standard.persistentDomain(forName: Self.name) ?? [:] }
  @discardableResult open func synchronize() -> Bool { defaults.synchronize() }
}

/// Older names, which Apple still has.
extension Data.WritingOptions { public static var atomicWrite: Self { .atomic } }
extension Data.ReadingOptions {
  public static var dataReadingMapped: Self { .mappedIfSafe }
  public static var mappedRead: Self { .mappedIfSafe }
  public static var uncachedRead: Self { .uncached }
}

#if !SIM_OBJC_RUNTIME // GNUstep's Bundle gives URLs
// Linux Foundation gives an array of NSURL here, whose methods are partly properties. Its own answer is taken where that fits.
extension Bundle {
  @_disfavoredOverload public func urls(forResourcesWithExtension ext: String?, subdirectory: String?) -> [URL]? {
    (urls(forResourcesWithExtension: ext, subdirectory: subdirectory) as [NSURL]?)?.map { $0 as URL }
  }
  @_disfavoredOverload public func urls(forResourcesWithExtension ext: String?, subdirectory: String?, localization: String?) -> [URL]? {
    (urls(forResourcesWithExtension: ext, subdirectory: subdirectory, localization: localization) as [NSURL]?)?.map { $0 as URL }
  }
}
#endif
extension Bundle {
    /// What the rewriter puts in place of `urls(forResourcesWithExtension:subdirectory:)`, which gives NSURL on Linux.
    public func _urls(forResourcesWithExtension ext: String?, subdirectory: String?) -> [URL]? {
        urls(forResourcesWithExtension: ext, subdirectory: subdirectory)?.map { $0 as URL }
    }
}

#if !SIM_OBJC_RUNTIME // GNUstep has it
extension NSCalendar {
    /// The start and length of the day, week or other unit around a date.
    @discardableResult
    public func range(of unit: Unit, start: UnsafeMutablePointer<NSDate?>?, interval: UnsafeMutablePointer<TimeInterval>?, for date: Date) -> Bool {
        guard let found = range(of: unit, for: date) else { return false }
        start?.pointee = found.start as NSDate
        interval?.pointee = found.duration
        return true
    }
}
#endif

#if !SIM_OBJC_RUNTIME
extension FileManager {
  /// Apple gives the new place through a pointer. Swift's own Foundation returns it.
  public func replaceItem(at old: URL, withItemAt new: URL, backupItemName: String?, options: FileManager.ItemReplacementOptions = [], resultingItemURL: UnsafeMutablePointer<NSURL?>?) throws {
    try simulatorReplaceItem(self, old, new, backupItemName, options); resultingItemURL?.pointee = old as NSURL
  }
}
/// Puts one file or folder in the place of another. Swift's own on Linux throws and leaves neither at that place when there is no name for a backup.
public func simulatorReplaceItem(_ manager: FileManager, _ old: URL, _ new: URL, _ backupItemName: String?, _ options: FileManager.ItemReplacementOptions) throws {
  let kept = try manager.attributesOfItem(atPath: old.path)
  _ = try manager.attributesOfItem(atPath: new.path)
  let backup = old.deletingLastPathComponent().appendingPathComponent(backupItemName ?? ".\(old.lastPathComponent).\(UUID().uuidString)")
  if backupItemName != nil, manager.fileExists(atPath: backup.path) { try manager.removeItem(at: backup) }
  try manager.moveItem(at: old, to: backup)
  do { try manager.moveItem(at: new, to: old) } catch { try? manager.moveItem(at: backup, to: old); throw error }
  if !options.contains(.usingNewMetadataOnly), let mode = kept[.posixPermissions] { try? manager.setAttributes([.posixPermissions: mode], ofItemAtPath: old.path) }
  if backupItemName == nil || !options.contains(.withoutDeletingBackupItem) { try? manager.removeItem(at: backup) }
}
#endif
