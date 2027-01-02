@_exported import Foundation
import FoundationAdditions
@_exported import UniformTypeIdentifiers

// What an app gives to Spotlight is kept in the app's own folder. There is no search page that shows it, but the app can ask for it.

public let CSSearchableItemActionType = "com.apple.corespotlightitem"
public let CSSearchableItemActivityIdentifier = "kCSSearchableItemActivityIdentifier"
public let CSQueryContinuationActionType = "com.apple.corespotlightquerycontinuation"
public let CSSearchQueryString = "kCSSearchQueryString"
public let CSIndexErrorDomain = "CSIndexErrorDomain"

open class CSPerson: NSObject, @unchecked Sendable {
  public let displayName: String?, handles: [String], handleIdentifier: String
  open var contactIdentifier: String?
  public init(displayName: String?, handles: [String], handleIdentifier: String) { self.displayName = displayName; self.handles = handles; self.handleIdentifier = handleIdentifier }
}

open class CSSearchableItemAttributeSet: NSObject, NSCopying, @unchecked Sendable {
  open var contentType: String?
  open var title: String?, displayName: String?, alternateNames: [String]?, subject: String?, contentDescription: String?, keywords: [String]?, comment: String?, textContent: String?, theme: String?
  open var identifier: String?, relatedUniqueIdentifier: String?, weakRelatedUniqueIdentifier: String?, domainIdentifier: String?, contentURL: URL?, url: URL?, path: String?
  open var thumbnailURL: URL?, thumbnailData: Data?, darkThumbnailURL: URL?
  open var contentCreationDate: Date?, contentModificationDate: Date?, addedDate: Date?, lastUsedDate: Date?, startDate: Date?, endDate: Date?, dueDate: Date?, completionDate: Date?, downloadedDate: Date?, metadataModificationDate: Date?
  open var creator: String?, kind: String?, artist: String?, album: String?, composer: String?, genre: String?, authorNames: [String]?, publishers: [String]?, creators: [String]?, contentSources: [String]?, organizations: [String]?, languages: [String]?, contributors: [String]?, containerTitle: String?, containerDisplayName: String?, containerIdentifier: String?
  open var authors: [CSPerson]?, primaryRecipients: [CSPerson]?, recipientNames: [String]?, emailAddresses: [String]?, phoneNumbers: [String]?, accountIdentifier: String?, accountHandles: [String]?, instantMessageAddresses: [String]?
  open var latitude: NSNumber?, longitude: NSNumber?, altitude: NSNumber?, namedLocation: String?, city: String?, country: String?, stateOrProvince: String?, fullyFormattedAddress: String?, postalCode: String?, thoroughfare: String?
  open var duration: NSNumber?, rating: NSNumber?, ratingDescription: String?, pageCount: NSNumber?, pageWidth: NSNumber?, pageHeight: NSNumber?, fileSize: NSNumber?, playCount: NSNumber?, trackNumber: NSNumber?, rankingHint: NSNumber?, allDay: NSNumber?, userCreated: NSNumber?, userOwned: NSNumber?, userCurated: NSNumber?
  open var supportsNavigation: NSNumber?, supportsPhoneCall: NSNumber?, information: String?, version: String?, actionIdentifiers: [String] = []
  open var htmlContentData: Data?, providerDataTypeIdentifiers: [String]?, providerFileTypeIdentifiers: [String]?, providerInPlaceFileTypeIdentifiers: [String]?
  private var custom: [String: Any] = [:]
  public init(itemContentType: String) { contentType = itemContentType }
  public override init() {}
  public convenience init(contentType: UTType) { self.init(itemContentType: contentType.identifier) }
  open func setValue(_ value: Any?, forCustomKey key: CSCustomAttributeKey) { custom[key.keyName] = value }
  open func value(forCustomKey key: CSCustomAttributeKey) -> Any? { custom[key.keyName] }
  open func copy(with zone: NSZone? = nil) -> Any {
    let new = CSSearchableItemAttributeSet(itemContentType: contentType ?? "public.item")
    new.title = title; new.displayName = displayName; new.subject = subject; new.contentDescription = contentDescription; new.keywords = keywords; new.identifier = identifier; new.relatedUniqueIdentifier = relatedUniqueIdentifier
    new.thumbnailURL = thumbnailURL; new.thumbnailData = thumbnailData; new.contentURL = contentURL; new.url = url; new.textContent = textContent; new.custom = custom; new.domainIdentifier = domainIdentifier; new.alternateNames = alternateNames
    return new
  }
  /// The words that a query looks through
  var words: [String] { [title, displayName, subject, contentDescription, textContent, artist, album, creator].compactMap { $0 } + (keywords ?? []) + (alternateNames ?? []) + (authorNames ?? []) }
}
open class CSCustomAttributeKey: NSObject, @unchecked Sendable {
  public let keyName: String
  public init?(keyName: String) { guard !keyName.isEmpty, keyName.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_") }) else { return nil }; self.keyName = keyName }
  public convenience init?(keyName: String, searchable: Bool, searchableByDefault: Bool, unique: Bool, multiValued: Bool) { self.init(keyName: keyName) }
}

open class CSSearchableItem: NSObject, @unchecked Sendable {
  open var uniqueIdentifier: String, domainIdentifier: String?, expirationDate: Date! = Date() + 30 * 86400, attributeSet: CSSearchableItemAttributeSet, isUpdate = false
  public init(uniqueIdentifier: String?, domainIdentifier: String?, attributeSet: CSSearchableItemAttributeSet) {
    self.uniqueIdentifier = uniqueIdentifier ?? UUID().uuidString; self.domainIdentifier = domainIdentifier; self.attributeSet = attributeSet
  }
  /// The app's entity behind this item, which AppIntents fills in
  public var _entity: (any Sendable)?
}

public struct CSIndexError: Error, Hashable, CustomNSError, Sendable {
  public enum Code: Int, Sendable { case unknownError = -1, indexUnavailableError = -1000, invalidItemError = -1001, invalidClientStateError = -1002, remoteConnectionError = -1003, quotaExceeded = -1004, indexingUnsupported = -1005 }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { CSIndexErrorDomain }
  public var errorCode: Int { code.rawValue }
}
public protocol CSSearchableIndexDelegate: NSObjectProtocol {
  func searchableIndex(_ searchableIndex: CSSearchableIndex, reindexAllSearchableItemsWithAcknowledgementHandler acknowledgementHandler: @escaping () -> Void)
  func searchableIndex(_ searchableIndex: CSSearchableIndex, reindexSearchableItemsWithIdentifiers identifiers: [String], acknowledgementHandler: @escaping () -> Void)
}

/// What is kept of an item between launches
struct Entry: Codable {
  var id: String, domain: String?, type: String?, title: String?, description: String?, words: [String], expires: Date
  var item: CSSearchableItem {
    let attributes = CSSearchableItemAttributeSet(itemContentType: type ?? "public.item")
    attributes.title = title; attributes.contentDescription = description
    return CSSearchableItem(uniqueIdentifier: id, domainIdentifier: domain, attributeSet: attributes)
  }
}
private final class Shelf: @unchecked Sendable {
  let file: URL, lock = NSLock()
  private var entries: [String: Entry]?, state: Data?
  private struct Kept: Codable { var entries: [String: Entry], state: Data? }
  init(_ name: String) {
    let folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/CoreSpotlight")
    file = folder.appendingPathComponent(name.replacingOccurrences(of: "/", with: "_") + ".json")
  }
  func change<T>(_ body: (inout [String: Entry], inout Data?) -> T, saves: Bool = true) -> T {
    lock.withLock {
      if entries == nil { let kept = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Kept.self, from: $0) }; entries = kept?.entries ?? [:]; state = kept?.state }
      var now = entries!, state = self.state
      let result = body(&now, &state)
      entries = now; self.state = state
      if saves {
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(Kept(entries: now, state: state)).write(to: file, options: .atomic)
      }
      return result
    }
  }
}

open class CSSearchableIndex: NSObject, @unchecked Sendable {
  private static let shelves = NSLock()
  nonisolated(unsafe) private static var open: [String: Shelf] = [:]
  private static let shared = CSSearchableIndex(name: "default")
  open weak var indexDelegate: (any CSSearchableIndexDelegate)?
  private let shelf: Shelf, queue = DispatchQueue(label: "CSSearchableIndex")
  private var batch: [(inout [String: Entry]) -> Void]?
  public init(name: String) { shelf = Self.shelves.withLock { let s = Self.open[name] ?? Shelf(name); Self.open[name] = s; return s } }
  public convenience init(name: String, protectionClass: FileProtectionType?) { self.init(name: name) }
  open class func `default`() -> CSSearchableIndex { shared }
  /// Every index of the app that was opened, the default one too.
  static func opened() -> [CSSearchableIndex] { _ = shared; return shelves.withLock { Array(open.keys) }.sorted().map { CSSearchableIndex(name: $0) } }
  open class func isIndexingAvailable() -> Bool { true }

  private func change(_ done: (@Sendable ((any Error)?) -> Void)?, _ body: @escaping (inout [String: Entry]) -> Void) {
    nonisolated(unsafe) let body = body
    queue.async { [self] in
      if batch != nil { batch!.append(body) } else { shelf.change { entries, _ in body(&entries) } }
      done?(nil)
    }
  }
  @preconcurrency open func indexSearchableItems(_ items: [CSSearchableItem], completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) {
    let new = items.map { Entry(id: $0.uniqueIdentifier, domain: $0.domainIdentifier, type: $0.attributeSet.contentType, title: $0.attributeSet.title ?? $0.attributeSet.displayName, description: $0.attributeSet.contentDescription, words: $0.attributeSet.words, expires: $0.expirationDate ?? .distantFuture) }
    change(completionHandler) { entries in for entry in new { entries[entry.id] = entry } }
  }
  @preconcurrency open func deleteSearchableItems(withIdentifiers identifiers: [String], completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) {
    change(completionHandler) { entries in for id in identifiers { entries[id] = nil } }
  }
  /// Also the domains inside: "a" stands for "a.b" too.
  @preconcurrency open func deleteSearchableItems(withDomainIdentifiers domains: [String], completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) {
    change(completionHandler) { entries in entries = entries.filter { item in !domains.contains { item.value.domain == $0 || item.value.domain?.hasPrefix($0 + ".") == true } } }
  }
  @preconcurrency open func deleteAllSearchableItems(completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { change(completionHandler) { $0 = [:] } }
  open func indexSearchableItems(_ items: [CSSearchableItem]) async throws { await withCheckedContinuation { c in indexSearchableItems(items) { _ in c.resume() } } }
  open func deleteSearchableItems(withIdentifiers identifiers: [String]) async throws { await withCheckedContinuation { c in deleteSearchableItems(withIdentifiers: identifiers) { _ in c.resume() } } }
  open func deleteSearchableItems(withDomainIdentifiers domains: [String]) async throws { await withCheckedContinuation { c in deleteSearchableItems(withDomainIdentifiers: domains) { _ in c.resume() } } }
  open func deleteAllSearchableItems() async throws { await withCheckedContinuation { c in deleteAllSearchableItems { _ in c.resume() } } }

  open func beginBatch() { queue.sync { batch = [] } }
  @preconcurrency open func endBatch(withClientState clientState: Data, completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) {
    queue.async { [self] in
      let changes = batch ?? []
      batch = nil
      shelf.change { entries, state in changes.forEach { $0(&entries) }; state = clientState }
      completionHandler?(nil)
    }
  }
  @preconcurrency open func fetchLastClientState(completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    queue.async { [self] in completionHandler(shelf.change({ _, state in state }, saves: false), nil) }
  }
  func all() -> [Entry] { queue.sync { shelf.change({ entries, _ in entries.values.filter { $0.expires > Date() }.sorted { $0.id < $1.id } }, saves: false) } }
}

/// Finds an app's own items. Without a name it knows, a comparison looks through all words. Of the query language it knows comparisons with ==, joined by && and ||, whose text may have * and the letters c and d after it.
open class CSSearchQuery: NSObject, @unchecked Sendable {
  public let queryString: String
  open var foundItemsHandler: (([CSSearchableItem]) -> Void)?, completionHandler: (((any Error)?) -> Void)?, protectionClasses: [FileProtectionType] = []
  open private(set) var foundItemCount = 0, isCancelled = false
  public init(queryString: String, attributes: [String]?) { self.queryString = queryString }
  public convenience init(queryString: String, queryContext: CSSearchQueryContext?) { self.init(queryString: queryString, attributes: queryContext?.fetchAttributes) }
  func find() -> [CSSearchableItem] { CSSearchableIndex.everything().filter { matches($0) }.map(\.item) }
  open func start() {
    DispatchQueue.global().async { [self] in
      let found = find()
      guard !isCancelled else { return }
      foundItemCount = found.count
      if !found.isEmpty { foundItemsHandler?(found) }
      completionHandler?(nil)
    }
  }
  open func cancel() { isCancelled = true }
  private func matches(_ entry: Entry) -> Bool {
    queryString.components(separatedBy: "||").contains { $0.components(separatedBy: "&&").allSatisfy { test($0, entry) } }
  }
  private func test(_ comparison: String, _ entry: Entry) -> Bool {
    let sides = comparison.components(separatedBy: "==")
    guard sides.count == 2 else { return false }
    let name = sides[0].trimmingCharacters(in: .whitespaces).trimmingCharacters(in: ["(", " "])
    let parts = sides[1].split(whereSeparator: { "\"'".contains($0) }).map(String.init).filter { !$0.allSatisfy(\.isWhitespace) }
    guard let pattern = parts.first else { return false }
    let letters = parts.count > 1 ? parts[1] : ""
    var options: NSString.CompareOptions = []
    if letters.contains("c") { options.insert(.caseInsensitive) }
    if letters.contains("d") { options.insert(.diacriticInsensitive) }
    let texts: [String] = switch name { case "title", "displayName": [entry.title].compactMap { $0 }; case "contentDescription": [entry.description].compactMap { $0 }; case "domainIdentifier": [entry.domain].compactMap { $0 }; default: entry.words }
    let core = pattern.trimmingCharacters(in: ["*"]), starts = pattern.hasPrefix("*"), ends = pattern.hasSuffix("*")
    return texts.contains { text in
      guard let range = text.range(of: core, options: options) else { return core.isEmpty }
      return (starts || range.lowerBound == text.startIndex) && (ends || text.hasSuffix(text[range]))
    }
  }
}

extension NSUserActivity {
  nonisolated(unsafe) private static let attributesKey = UnsafeRawPointer(UnsafeMutablePointer<UInt8>.allocate(capacity: 1))
  /*@objc*/ public var contentAttributeSet: CSSearchableItemAttributeSet? {
    get { objc_getAssociatedObject(self, Self.attributesKey) as? CSSearchableItemAttributeSet }
    set { objc_setAssociatedObject(self, Self.attributesKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
  }
}
