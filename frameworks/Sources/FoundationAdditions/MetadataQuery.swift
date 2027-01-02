import Foundation

// Searches for files by what is known about them. There is no iCloud here, so searches of its folders end without results.
// Folders that an app names itself are searched.

extension Notification.Name {
  public static let NSMetadataQueryDidStartGathering = Self("NSMetadataQueryDidStartGatheringNotification"), NSMetadataQueryGatheringProgress = Self("NSMetadataQueryGatheringProgressNotification")
  public static let NSMetadataQueryDidFinishGathering = Self("NSMetadataQueryDidFinishGatheringNotification"), NSMetadataQueryDidUpdate = Self("NSMetadataQueryDidUpdateNotification")
}
public let NSMetadataQueryUbiquitousDocumentsScope = "NSMetadataQueryUbiquitousDocumentsScope", NSMetadataQueryUbiquitousDataScope = "NSMetadataQueryUbiquitousDataScope"
public let NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope = "NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope"
public let NSMetadataQueryUpdateAddedItemsKey = "kMDQueryUpdateAddedItems", NSMetadataQueryUpdateChangedItemsKey = "kMDQueryUpdateChangedItems", NSMetadataQueryUpdateRemovedItemsKey = "kMDQueryUpdateRemovedItems"
public let NSMetadataQueryResultContentRelevanceAttribute = "kMDQueryResultContentRelevance"
public let NSMetadataItemFSNameKey = "kMDItemFSName", NSMetadataItemDisplayNameKey = "kMDItemDisplayName", NSMetadataItemURLKey = "kMDItemURL", NSMetadataItemPathKey = "kMDItemPath"
public let NSMetadataItemFSSizeKey = "kMDItemFSSize", NSMetadataItemFSCreationDateKey = "kMDItemFSCreationDate", NSMetadataItemFSContentChangeDateKey = "kMDItemFSContentChangeDate"
public let NSMetadataItemContentTypeKey = "kMDItemContentType", NSMetadataItemContentTypeTreeKey = "kMDItemContentTypeTree", NSMetadataItemIsUbiquitousKey = "NSMetadataItemIsUbiquitousKey"
public let NSMetadataUbiquitousItemHasUnresolvedConflictsKey = "NSMetadataUbiquitousItemHasUnresolvedConflictsKey", NSMetadataUbiquitousItemDownloadingStatusKey = "NSMetadataUbiquitousItemDownloadingStatusKey"
public let NSMetadataUbiquitousItemDownloadingStatusNotDownloaded = "NSMetadataUbiquitousItemDownloadingStatusNotDownloaded", NSMetadataUbiquitousItemDownloadingStatusDownloaded = "NSMetadataUbiquitousItemDownloadingStatusDownloaded"
public let NSMetadataUbiquitousItemDownloadingStatusCurrent = "NSMetadataUbiquitousItemDownloadingStatusCurrent"
public let NSMetadataUbiquitousItemIsDownloadingKey = "NSMetadataUbiquitousItemIsDownloadingKey", NSMetadataUbiquitousItemIsUploadedKey = "NSMetadataUbiquitousItemIsUploadedKey", NSMetadataUbiquitousItemIsUploadingKey = "NSMetadataUbiquitousItemIsUploadingKey"
public let NSMetadataUbiquitousItemPercentDownloadedKey = "NSMetadataUbiquitousItemPercentDownloadedKey", NSMetadataUbiquitousItemPercentUploadedKey = "NSMetadataUbiquitousItemPercentUploadedKey"
public let NSMetadataUbiquitousItemDownloadingErrorKey = "NSMetadataUbiquitousItemDownloadingErrorKey", NSMetadataUbiquitousItemUploadingErrorKey = "NSMetadataUbiquitousItemUploadingErrorKey"
public let NSMetadataUbiquitousItemDownloadRequestedKey = "NSMetadataUbiquitousItemDownloadRequestedKey", NSMetadataUbiquitousItemIsExternalDocumentKey = "NSMetadataUbiquitousItemIsExternalDocumentKey"
public let NSMetadataUbiquitousItemContainerDisplayNameKey = "NSMetadataUbiquitousItemContainerDisplayNameKey", NSMetadataUbiquitousItemURLInLocalContainerKey = "NSMetadataUbiquitousItemURLInLocalContainerKey"
public let NSMetadataUbiquitousItemIsSharedKey = "NSMetadataUbiquitousItemIsSharedKey"

/// One file that a search found.
open class NSMetadataItem: NSObject, @unchecked Sendable {
  let all: [String: Any]
  public init?(url: URL) {
    guard let facts = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
    var all: [String: Any] = [NSMetadataItemURLKey: url as NSURL, NSMetadataItemPathKey: url.path, NSMetadataItemFSNameKey: url.lastPathComponent, NSMetadataItemDisplayNameKey: url.deletingPathExtension().lastPathComponent, NSMetadataItemIsUbiquitousKey: false]
    all[NSMetadataItemFSSizeKey] = facts[.size]
    all[NSMetadataItemFSCreationDateKey] = facts[.creationDate] ?? facts[.modificationDate]
    all[NSMetadataItemFSContentChangeDateKey] = facts[.modificationDate]
    self.all = all
  }
  open func value(forAttribute key: String) -> Any? { all[key] }
  open func values(forAttributes keys: [String]) -> [String: Any]? { all.filter { keys.contains($0.key) } }
  open var attributes: [String] { all.keys.sorted() }
}

public protocol NSMetadataQueryDelegate: NSObjectProtocol {
  func metadataQuery(_ query: NSMetadataQuery, replacementObjectForResultObject result: NSMetadataItem) -> Any
  func metadataQuery(_ query: NSMetadataQuery, replacementValueForAttribute name: String, value: Any) -> Any
}
extension NSMetadataQueryDelegate {
  public func metadataQuery(_ query: NSMetadataQuery, replacementObjectForResultObject result: NSMetadataItem) -> Any { result }
  public func metadataQuery(_ query: NSMetadataQuery, replacementValueForAttribute name: String, value: Any) -> Any { value }
}

open class NSMetadataQuery: NSObject, @unchecked Sendable {
  open weak var delegate: (any NSMetadataQueryDelegate)?
  open var predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor] = [], valueListAttributes: [String] = [], groupingAttributes: [String]?
  open var notificationBatchingInterval: TimeInterval = 1, searchScopes: [Any] = [], searchItems: [Any]?, operationQueue: OperationQueue?
  open private(set) var isStarted = false, isGathering = false, isStopped = false
  open private(set) var results: [Any] = []
  private var turn = 0
  public override init() { super.init() }

  @discardableResult open func start() -> Bool {
    guard !isStarted, predicate != nil else { return false }
    (isStarted, isGathering, isStopped, results) = (true, true, false, [])
    turn += 1
    let mine = turn
    tell(.NSMetadataQueryDidStartGathering)
    let search: @Sendable () -> Void = { [weak self] in
      guard let self, isStarted, turn == mine else { return }
      results = find().map { self.delegate?.metadataQuery(self, replacementObjectForResultObject: $0) ?? $0 }
      isGathering = false
      tell(.NSMetadataQueryDidFinishGathering)
    }
    if let operationQueue { operationQueue.addOperation(search) } else { DispatchQueue.main.async(execute: search) }
    return true
  }
  open func stop() { (isStarted, isGathering, isStopped) = (false, false, true) }
  /// The results only change when the search starts again.
  open func disableUpdates() {}
  open func enableUpdates() {}
  open var resultCount: Int { results.count }
  open func result(at index: Int) -> Any { results[index] }
  open func index(ofResult result: Any) -> Int { results.firstIndex { ($0 as AnyObject) === (result as AnyObject) } ?? NSNotFound }
  open func enumerateResults(_ body: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { enumerateResults(options: [], using: body) }
  open func enumerateResults(options: NSEnumerationOptions = [], using body: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    for (index, one) in options.contains(.reverse) ? Array(results.enumerated().reversed()) : Array(results.enumerated()) where !stop.boolValue { body(one, index, &stop) }
  }
  open func value(ofAttribute name: String, forResultAt index: Int) -> Any? { (results[index] as? NSMetadataItem)?.value(forAttribute: name) }

  private func tell(_ name: Notification.Name) { NotificationCenter.default.post(name: name, object: self) }
  private func find() -> [NSMetadataItem] {
    var found: [NSMetadataItem] = []
    for scope in searchScopes {
      guard let folder = scope as? URL ?? (scope as? NSURL).map({ $0 as URL }) ?? (scope as? String).flatMap({ $0.hasPrefix("/") ? URL(fileURLWithPath: $0) : nil }) else { continue }
      for case let file as URL in FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil) ?? .init() { if let item = NSMetadataItem(url: file) { found.append(item) } }
    }
    if let predicate { found = found.filter { predicate.evaluate(with: $0.all as NSDictionary) } }
    return found
  }
}

// MARK: iCloud's part of a file's values
#if !SIM_OBJC_RUNTIME
public struct URLUbiquitousItemDownloadingStatus: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let current = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusCurrent"), downloaded = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusDownloaded")
  public static let notDownloaded = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusNotDownloaded")
}
extension URLResourceValues {
  /// Nothing of a file is in iCloud.
  public var ubiquitousItemDownloadingStatus: URLUbiquitousItemDownloadingStatus? { nil }
  public var ubiquitousItemIsShared: Bool? { nil }
  public var ubiquitousItemIsDownloading: Bool? { nil }
  public var ubiquitousItemIsUploaded: Bool? { nil }
  public var ubiquitousItemIsUploading: Bool? { nil }
  public var ubiquitousItemHasUnresolvedConflicts: Bool? { nil }
  public var ubiquitousItemDownloadRequested: Bool? { nil }
  public var ubiquitousItemContainerDisplayName: String? { nil }
  public var ubiquitousItemDownloadingError: NSError? { nil }
  public var ubiquitousItemUploadingError: NSError? { nil }
}
#endif
