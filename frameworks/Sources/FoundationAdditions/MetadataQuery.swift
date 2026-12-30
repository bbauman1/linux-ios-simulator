import Foundation

public let NSMetadataQueryUbiquitousDocumentsScope = "NSMetadataQueryUbiquitousDocumentsScope", NSMetadataQueryUbiquitousDataScope = "NSMetadataQueryUbiquitousDataScope"
public let NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope = "NSMetadataQueryAccessibleUbiquitousExternalDocumentsScope"
public let NSMetadataItemFSNameKey = "kMDItemFSName", NSMetadataItemDisplayNameKey = "kMDItemDisplayName", NSMetadataItemURLKey = "kMDItemURL", NSMetadataItemPathKey = "kMDItemPath"
public let NSMetadataItemFSSizeKey = "kMDItemFSSize", NSMetadataItemFSCreationDateKey = "kMDItemFSCreationDate", NSMetadataItemFSContentChangeDateKey = "kMDItemFSContentChangeDate"
public let NSMetadataItemContentTypeKey = "kMDItemContentType", NSMetadataItemIsUbiquitousKey = "NSMetadataItemIsUbiquitousKey"
public let NSMetadataUbiquitousItemDownloadingStatusKey = "NSMetadataUbiquitousItemDownloadingStatusKey", NSMetadataUbiquitousItemPercentDownloadedKey = "NSMetadataUbiquitousItemPercentDownloadedKey"
public let NSMetadataUbiquitousItemIsDownloadingKey = "NSMetadataUbiquitousItemIsDownloadingKey", NSMetadataUbiquitousItemIsUploadedKey = "NSMetadataUbiquitousItemIsUploadedKey"
public let NSMetadataUbiquitousItemHasUnresolvedConflictsKey = "NSMetadataUbiquitousItemHasUnresolvedConflictsKey"
public let NSMetadataUbiquitousItemDownloadingStatusCurrent = "NSMetadataUbiquitousItemDownloadingStatusCurrent", NSMetadataUbiquitousItemDownloadingStatusDownloaded = "NSMetadataUbiquitousItemDownloadingStatusDownloaded"
public let NSMetadataUbiquitousItemDownloadingStatusNotDownloaded = "NSMetadataUbiquitousItemDownloadingStatusNotDownloaded"
public let NSMetadataQueryUpdateAddedItemsKey = "kMDQueryUpdateAddedItems", NSMetadataQueryUpdateChangedItemsKey = "kMDQueryUpdateChangedItems", NSMetadataQueryUpdateRemovedItemsKey = "kMDQueryUpdateRemovedItems"

extension NSNotification.Name {
  public static let NSMetadataQueryDidStartGathering = Self("NSMetadataQueryDidStartGatheringNotification"), NSMetadataQueryGatheringProgress = Self("NSMetadataQueryGatheringProgressNotification")
  public static let NSMetadataQueryDidFinishGathering = Self("NSMetadataQueryDidFinishGatheringNotification"), NSMetadataQueryDidUpdate = Self("NSMetadataQueryDidUpdateNotification")
}

open class NSMetadataItem: NSObject, @unchecked Sendable {
  let values: [String: Any]
  public init?(url: URL) {
    guard let found = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
    values = [NSMetadataItemURLKey: url, NSMetadataItemPathKey: url.path, NSMetadataItemFSNameKey: url.lastPathComponent, NSMetadataItemDisplayNameKey: url.deletingPathExtension().lastPathComponent, NSMetadataItemFSSizeKey: found[.size] ?? 0,
              NSMetadataItemFSContentChangeDateKey: found[.modificationDate] ?? Date(), NSMetadataItemIsUbiquitousKey: false]
  }
  open var attributes: [String] { values.keys.sorted() }
  open func value(forAttribute key: String) -> Any? { values[key] }
  open func values(forAttributes keys: [String]) -> [String: Any]? { values.filter { keys.contains($0.key) } }
}

/// Finds files in folders. Nobody is signed in to iCloud Drive here, so its places have none, and the search ends right away.
open class NSMetadataQuery: NSObject, @unchecked Sendable {
  open var predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor] = [], searchScopes: [Any] = [], searchItems: [Any]?
  open var valueListAttributes: [String] = [], groupingAttributes: [String]?, notificationBatchingInterval: TimeInterval = 1, operationQueue: OperationQueue?
  open private(set) var isStarted = false, isGathering = false, isStopped = false, results: [Any] = []
  public override init() {}
  open var resultCount: Int { results.count }
  open func result(at index: Int) -> Any { results[index] }
  open func index(ofResult result: Any) -> Int { results.firstIndex { ($0 as AnyObject) === (result as AnyObject) } ?? NSNotFound }
  open func enumerateResults(_ block: (Any, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { var stop: ObjCBool = false; for (i, r) in results.enumerated() { block(r, i, &stop); if stop.boolValue { return } } }
  open func value(ofAttribute name: String, forResultAt index: Int) -> Any? { (results[index] as? NSMetadataItem)?.value(forAttribute: name) }
  open func disableUpdates() {}
  open func enableUpdates() {}
  open func stop() { isStopped = true; isGathering = false }
  @discardableResult open func start() -> Bool {
    guard !isStarted || isStopped, predicate != nil else { return false }
    (isStarted, isGathering, isStopped) = (true, true, false)
    NotificationCenter.default.post(name: .NSMetadataQueryDidStartGathering, object: self)
    let folders = searchScopes.compactMap { ($0 as? URL) ?? ($0 as? String).flatMap { $0.hasPrefix("/") ? URL(fileURLWithPath: $0) : nil } }
    let work: @Sendable () -> Void = { [weak self] in
      guard let self, !self.isStopped else { return }
      self.results = folders.flatMap { FileManager.default.enumerator(at: $0, includingPropertiesForKeys: nil)?.compactMap { ($0 as? URL).flatMap(NSMetadataItem.init(url:)) } ?? [] }.filter { self.predicate!.evaluate(with: $0.values) }
      self.isGathering = false
      NotificationCenter.default.post(name: .NSMetadataQueryDidFinishGathering, object: self)
    }
    if let operationQueue { operationQueue.addOperation(work) } else { DispatchQueue.main.async(execute: work) }
    return true
  }
}
