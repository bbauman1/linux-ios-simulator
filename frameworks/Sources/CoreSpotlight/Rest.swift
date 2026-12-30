// Names of CoreSpotlight that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreSpotlight: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreSpotlight: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CSSearchableItem {
  public convenience init(uniqueIdentifier: String? = nil, domainIdentifier: String? = nil, attributeSet: CSSearchableItemAttributeSet) { self.init(); self.domainIdentifier = domainIdentifier; self.attributeSet = attributeSet }
  public convenience init(appEntity: some IndexedEntity) async { self.init() }
  public convenience init<Entity>(appEntity: Entity, priority: Int) { self.init() }
  public func compare(byRank: CSSearchableItem) -> ComparisonResult { _missing("compare") }
  public func associateAppEntity(_ a: some IndexedEntity, priority: Int) async { _idle() }
  public func associateAppEntity(_ a: some IndexedEntity, priority: Int) { _idle() }
}
extension CSSearchableItem { public struct UpdateListenerOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let summarization = UpdateListenerOptions(rawValue: 1 << 0)
  public static let priority = UpdateListenerOptions(rawValue: 1 << 1)
} }
extension CSSearchableItemAttributeSet {
  public convenience init(contentType: UTType) { self.init() }
  public convenience init(itemContentType: String) { self.init() }
  public func setValue(_ a: (any NSSecureCoding)?, forCustomKey: CSCustomAttributeKey) { _idle() }
  public func value(forCustomKey: CSCustomAttributeKey) -> (any NSSecureCoding)? { _idle(); return nil }
  public func associateAppEntity<Entity>(_ a: Entity, priority: Int) { _idle() }
}
extension CSCustomAttributeKey {
  public convenience init?(keyName: String) { self.init(); self.keyName = keyName }
  public convenience init?(keyName: String, searchable: Bool, searchableByDefault: Bool, unique: Bool, multiValued: Bool) { self.init(); self.keyName = keyName }
}
open class CSLocalizedString: NSObject, @unchecked Sendable {
  public convenience init(localizedStrings: [AnyHashable : Any]) { self.init() }
  open func localizedString() -> String { _idle(); return "" }
}
extension CSPerson {
  public convenience init(displayName: String? = nil, handles: [String], handleIdentifier: String) { self.init(); self.displayName = displayName; self.handles = handles; self.handleIdentifier = handleIdentifier }
}
extension CSSearchableIndex {
  public convenience init(name: String) { self.init() }
  public convenience init(name: String, protectionClass: FileProtectionType? = nil) { self.init() }
  public static func `default`() -> Self { _missing("`default`") }
  public static func isIndexingAvailable() -> Bool { _idle(); return false }
  public func indexSearchableItems(_ a: [CSSearchableItem], completionHandler: (((any Error)?) -> Void)? = nil) { _idle(); return completionHandler?(_unavailable()) }
  public func deleteAllSearchableItems(completionHandler: (((any Error)?) -> Void)? = nil) { _idle(); return completionHandler?(_unavailable()) }
  public func deleteSearchableItems(withDomainIdentifiers: [String], completionHandler: (((any Error)?) -> Void)? = nil) { _idle(); return completionHandler?(_unavailable()) }
  public func deleteSearchableItems(withIdentifiers: [String], completionHandler: (((any Error)?) -> Void)? = nil) { _idle(); return completionHandler?(_unavailable()) }
  public func indexAppEntities(_ a: [some IndexedEntity], priority: Int) async throws { throw _unavailable() }
  public func deleteAppEntities<Entity>(ofType: Entity.Type) async throws { throw _unavailable() }
  public func beginBatch() { _idle() }
  public func endBatch(withClientState: Data, completionHandler: (((any Error)?) -> Void)? = nil) { _idle(); return completionHandler?(_unavailable()) }
  public func endIndexBatch(expectedClientState: Data? = nil, newClientState: Data, completionHandler: (((any Error)?) -> Void)? = nil) { _idle(); return completionHandler?(_unavailable()) }
  public func fetchLastClientState(completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func fetchData(forBundleIdentifier: String, itemIdentifier: String, contentType: UTType, completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func indexSearchableItems(_ a: [CSSearchableItem]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in indexSearchableItems(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public func deleteAllSearchableItems() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in deleteAllSearchableItems(completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public func deleteSearchableItems(withDomainIdentifiers: [String]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in deleteSearchableItems(withDomainIdentifiers: withDomainIdentifiers, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public func deleteSearchableItems(withIdentifiers: [String]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in deleteSearchableItems(withIdentifiers: withIdentifiers, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public func endBatch(withClientState: Data) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in endBatch(withClientState: withClientState, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public func endIndexBatch(expectedClientState: Data? = nil, newClientState: Data) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in endIndexBatch(expectedClientState: expectedClientState, newClientState: newClientState, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public func fetchLastClientState() async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in fetchLastClientState(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func fetchData(forBundleIdentifier: String, itemIdentifier: String, contentType: UTType) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in fetchData(forBundleIdentifier: forBundleIdentifier, itemIdentifier: itemIdentifier, contentType: contentType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension CSSearchableIndexDelegate {
  public func searchableIndex(_ a: CSSearchableIndex, reindexAllSearchableItemsWithAcknowledgementHandler: @escaping () -> Void) { reindexAllSearchableItemsWithAcknowledgementHandler() }
  public func searchableIndex(_ a: CSSearchableIndex, reindexSearchableItemsWithIdentifiers: [String], acknowledgementHandler: @escaping () -> Void) { acknowledgementHandler() }
  public func searchableItemsDidUpdate(_ a: [CSSearchableItem]) {  }
  public func searchableItems(forIdentifiers: [String], searchableItemsHandler: @escaping ([CSSearchableItem]) -> Void) { searchableItemsHandler([]) }
  public func searchableItems(forIdentifiers: [String], protectionClass: FileProtectionType, searchableItemsHandler: @escaping ([CSSearchableItem]) -> Void) { searchableItemsHandler([]) }
  public func data(for a: CSSearchableIndex, itemIdentifier: String, typeIdentifier: String) throws -> Data { throw _unavailable() }
  public func fileURL(for a: CSSearchableIndex, itemIdentifier: String, typeIdentifier: String, inPlace: Bool) throws -> URL { throw _unavailable() }
  public func searchableIndexDidThrottle(_ a: CSSearchableIndex) {  }
  public func searchableIndexDidFinishThrottle(_ a: CSSearchableIndex) {  }
}
open class CSSearchableIndexDescription: NSObject, @unchecked Sendable {
  open var protectionClass: FileProtectionType? = nil
}
public struct SpotlightSearchTool: @unchecked Sendable {
  private var _configuration: SpotlightSearchTool.Configuration?; public var configuration: SpotlightSearchTool.Configuration { get { _configuration ?? SpotlightSearchTool.Configuration() } set { _configuration = newValue } }
  public var searchResults: some AsyncSequence<SpotlightSearchTool.SearchReply, Never> { AsyncStream<SpotlightSearchTool.SearchReply> { $0.finish() } }
  public var includesSchemaInInstructions: Bool = false
  public var name: String = ""
  public init(configuration: SpotlightSearchTool.Configuration) { self.configuration = configuration }
  init() {}
}
extension SpotlightSearchTool { public struct Configuration: @unchecked Sendable {
  public var sources: [SearchSource] = []
  public var contactResolver: (any ContactResolver)? = nil
  public var guide: SpotlightSearchTool.Guide? = nil
  public var customStages: [any CustomStage] = []
  public var maximumResponseSize: Int? = nil
  public init(sources: [SearchSource], guide: SpotlightSearchTool.Guide? = nil, contactResolver: (any ContactResolver)? = nil, customStages: [any CustomStage], maximumResponseSize: Int? = nil) { self.sources = sources; self.guide = guide; self.contactResolver = contactResolver; self.customStages = customStages; self.maximumResponseSize = maximumResponseSize }
  init() {}
} }
extension SpotlightSearchTool { public struct Guide: @unchecked Sendable {
  private var _which = ""
  public var level: SpotlightSearchTool.GuidanceLevel = .complete
  public var format: SpotlightSearchTool.FormatLevel = .compact
  public static var complete: SpotlightSearchTool.Guide { var it = Guide(); it._which = "complete"; return it }
  public init(level: SpotlightSearchTool.GuidanceLevel, format: SpotlightSearchTool.FormatLevel) { self.level = level; self.format = format }
  init() {}
  public static func dynamic(_ a: SpotlightSearchTool.GuidanceProfile) -> SpotlightSearchTool.Guide { _idle(); return SpotlightSearchTool.Guide() }
  public static func focused(_ a: SpotlightSearchTool.ContentDomain) -> SpotlightSearchTool.Guide { _idle(); return SpotlightSearchTool.Guide() }
} }
extension SpotlightSearchTool { public struct GuidanceProfile: @unchecked Sendable {
  public var contentType: Bool? = nil
  public var dates: Bool? = nil
  public var numericMatch: Bool? = nil
  public var people: Bool? = nil
  public var similarityMatch: Bool? = nil
  public var textMatch: Bool? = nil
  public var attributes: [SearchableItemAttribute]? = nil
  public init(textMatch: Bool? = nil, similarityMatch: Bool? = nil, numericMatch: Bool? = nil, dates: Bool? = nil, people: Bool? = nil, contentType: Bool? = nil, attributes: [SearchableItemAttribute]? = nil) { self.textMatch = textMatch; self.similarityMatch = similarityMatch; self.numericMatch = numericMatch; self.dates = dates; self.people = people; self.contentType = contentType; self.attributes = attributes }
  init() {}
} }
extension SpotlightSearchTool { public enum GuidanceLevel: Sendable {
  case complete
  case dynamic(SpotlightSearchTool.GuidanceProfile)
  case focused(SpotlightSearchTool.ContentDomain)
} }
extension SpotlightSearchTool { public struct ContentDomain: @unchecked Sendable {
  private var _which = ""
  public static var audio: SpotlightSearchTool.ContentDomain { var it = ContentDomain(); it._which = "audio"; return it }
  public static var calendar: SpotlightSearchTool.ContentDomain { var it = ContentDomain(); it._which = "calendar"; return it }
  public static var communications: SpotlightSearchTool.ContentDomain { var it = ContentDomain(); it._which = "communications"; return it }
  public static var documents: SpotlightSearchTool.ContentDomain { var it = ContentDomain(); it._which = "documents"; return it }
  public static var items: SpotlightSearchTool.ContentDomain { var it = ContentDomain(); it._which = "items"; return it }
  public static var visualMedia: SpotlightSearchTool.ContentDomain { var it = ContentDomain(); it._which = "visualMedia"; return it }
  init() {}
  public static func audio(_ a: SpotlightSearchTool.ContentDomain.Audio) -> SpotlightSearchTool.ContentDomain { _idle(); return SpotlightSearchTool.ContentDomain() }
  public static func calendar(_ a: SpotlightSearchTool.ContentDomain.Calendar) -> SpotlightSearchTool.ContentDomain { _idle(); return SpotlightSearchTool.ContentDomain() }
  public static func communications(_ a: SpotlightSearchTool.ContentDomain.Communications) -> SpotlightSearchTool.ContentDomain { _idle(); return SpotlightSearchTool.ContentDomain() }
  public static func documents(_ a: SpotlightSearchTool.ContentDomain.Documents) -> SpotlightSearchTool.ContentDomain { _idle(); return SpotlightSearchTool.ContentDomain() }
  public static func items(_ a: SpotlightSearchTool.ContentDomain.Items) -> SpotlightSearchTool.ContentDomain { _idle(); return SpotlightSearchTool.ContentDomain() }
  public static func visualMedia(_ a: SpotlightSearchTool.ContentDomain.VisualMedia) -> SpotlightSearchTool.ContentDomain { _idle(); return SpotlightSearchTool.ContentDomain() }
} }
extension SpotlightSearchTool.ContentDomain { public struct Audio: @unchecked Sendable {
  public var album: [SearchableItemAttribute]? = nil
  public var artist: [SearchableItemAttribute]? = nil
  public var date: [SearchableItemAttribute]? = nil
  public var transcription: [SearchableItemAttribute]? = nil
  public init(artist: [SearchableItemAttribute]? = nil, album: [SearchableItemAttribute]? = nil, transcription: [SearchableItemAttribute]? = nil, date: [SearchableItemAttribute]? = nil) { self.artist = artist; self.album = album; self.transcription = transcription; self.date = date }
  init() {}
} }
extension SpotlightSearchTool.ContentDomain { public struct Calendar: @unchecked Sendable {
  public var attendees: [SearchableItemAttribute]? = nil
  public var date: [SearchableItemAttribute]? = nil
  public var location: [SearchableItemAttribute]? = nil
  public var organizer: [SearchableItemAttribute]? = nil
  public init(organizer: [SearchableItemAttribute]? = nil, attendees: [SearchableItemAttribute]? = nil, location: [SearchableItemAttribute]? = nil, date: [SearchableItemAttribute]? = nil) { self.organizer = organizer; self.attendees = attendees; self.location = location; self.date = date }
  init() {}
} }
extension SpotlightSearchTool.ContentDomain { public struct Communications: @unchecked Sendable {
  public var authors: [SearchableItemAttribute]? = nil
  public var received: [SearchableItemAttribute]? = nil
  public var recipients: [SearchableItemAttribute]? = nil
  public var sent: [SearchableItemAttribute]? = nil
  public var topic: [SearchableItemAttribute]? = nil
  public init(authors: [SearchableItemAttribute]? = nil, recipients: [SearchableItemAttribute]? = nil, sent: [SearchableItemAttribute]? = nil, received: [SearchableItemAttribute]? = nil, topic: [SearchableItemAttribute]? = nil) { self.authors = authors; self.recipients = recipients; self.sent = sent; self.received = received; self.topic = topic }
  init() {}
} }
extension SpotlightSearchTool.ContentDomain { public struct Documents: @unchecked Sendable {
  public var authors: [SearchableItemAttribute]? = nil
  public var created: [SearchableItemAttribute]? = nil
  public var keywords: [SearchableItemAttribute]? = nil
  public var modified: [SearchableItemAttribute]? = nil
  public init(authors: [SearchableItemAttribute]? = nil, keywords: [SearchableItemAttribute]? = nil, created: [SearchableItemAttribute]? = nil, modified: [SearchableItemAttribute]? = nil) { self.authors = authors; self.keywords = keywords; self.created = created; self.modified = modified }
  init() {}
} }
extension SpotlightSearchTool.ContentDomain { public struct Items: @unchecked Sendable {
  public var created: [SearchableItemAttribute]? = nil
  public var modified: [SearchableItemAttribute]? = nil
  public var text: [SearchableItemAttribute]? = nil
  public var title: [SearchableItemAttribute]? = nil
  public init(title: [SearchableItemAttribute]? = nil, text: [SearchableItemAttribute]? = nil, created: [SearchableItemAttribute]? = nil, modified: [SearchableItemAttribute]? = nil) { self.title = title; self.text = text; self.created = created; self.modified = modified }
  init() {}
} }
extension SpotlightSearchTool.ContentDomain { public struct VisualMedia: @unchecked Sendable {
  public var date: [SearchableItemAttribute]? = nil
  public var description: [SearchableItemAttribute]? = nil
  public var location: [SearchableItemAttribute]? = nil
  public var people: [SearchableItemAttribute]? = nil
  public init(people: [SearchableItemAttribute]? = nil, description: [SearchableItemAttribute]? = nil, location: [SearchableItemAttribute]? = nil, date: [SearchableItemAttribute]? = nil) { self.people = people; self.description = description; self.location = location; self.date = date }
  init() {}
} }
extension SpotlightSearchTool { public enum FormatLevel: Sendable {
  case compact
  case structured
} }
extension SpotlightSearchTool { public struct SearchReply: @unchecked Sendable {
  private var _content: SpotlightSearchTool.SearchReply.Content?; public var content: SpotlightSearchTool.SearchReply.Content { get { _content ?? _missing() } set { _content = newValue } }
  public var label: String? = nil
  public var status: SpotlightSearchTool.SearchReply.Status = .complete
  private var _queryToken: SpotlightSearchTool.SearchReply.QueryToken?; public var queryToken: SpotlightSearchTool.SearchReply.QueryToken { get { _queryToken ?? SpotlightSearchTool.SearchReply.QueryToken() } set { _queryToken = newValue } }
  private var _stageToken: SpotlightSearchTool.SearchReply.StageToken?; public var stageToken: SpotlightSearchTool.SearchReply.StageToken { get { _stageToken ?? SpotlightSearchTool.SearchReply.StageToken() } set { _stageToken = newValue } }
  init() {}
} }
extension SpotlightSearchTool.SearchReply { public enum Content: Sendable {
  case count(SearchCount)
  case groupedItems([SearchableItemAttribute : [SearchableItem]])
  case items([SearchableItem])
  case scoredItems([ScoredSearchableItem])
  case statistic(SearchStatistic)
  case table(SearchResultsTable)
  case text(SearchTextResult)
} }
extension SpotlightSearchTool.SearchReply { public enum Status: Sendable {
  case complete
  case partial
} }
extension SpotlightSearchTool.SearchReply { public struct QueryToken: @unchecked Sendable {
  init() {}
} }
extension SpotlightSearchTool.SearchReply { public struct StageToken: @unchecked Sendable {
  init() {}
} }
public struct SearchSource: @unchecked Sendable {
  private var _which = ""
  public static var coreSpotlight: SearchSource { var it = SearchSource(); it._which = "coreSpotlight"; return it }
  public static var files: SearchSource { var it = SearchSource(); it._which = "files"; return it }
  init() {}
  public static func coreSpotlight(_ a: CoreSpotlightSource) -> SearchSource { _idle(); return SearchSource() }
  public static func files(_ a: FileSource) -> SearchSource { _idle(); return SearchSource() }
}
public struct CoreSpotlightSource: @unchecked Sendable {
  public var fetchAttributes: [SearchableItemAttribute] = []
  public var sourceOptions: CSSearchQueryContext.SourceOptions = []
  public var maximumResultCount: Int? = nil
  public var searchableIndexDelegate: (any CSSearchableIndexDelegate)? = nil
  public init(fetchAttributes: [SearchableItemAttribute]) { self.fetchAttributes = fetchAttributes }
  public init(searchableIndexDelegate: (any CSSearchableIndexDelegate)? = nil, fetchAttributes: [SearchableItemAttribute]) { self.searchableIndexDelegate = searchableIndexDelegate; self.fetchAttributes = fetchAttributes }
  init() {}
}
public struct FileSource: @unchecked Sendable {
  public var fetchAttributes: [SearchableItemAttribute] = []
  public var scopes: [URL] = []
  public var maximumResultCount: Int? = nil
  public init(fetchAttributes: [SearchableItemAttribute]) { self.fetchAttributes = fetchAttributes }
  init() {}
}
public struct SearchableItemAttribute: Hashable, @unchecked Sendable {
  private var _which = ""
  public static var alternateNames: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "alternateNames"; return it }
  public static var contentType: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentType"; return it }
  public static var contentTypeTree: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentTypeTree"; return it }
  public static var contentURL: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentURL"; return it }
  public static var darkThumbnailURL: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "darkThumbnailURL"; return it }
  public static var displayName: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "displayName"; return it }
  public static var keywords: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "keywords"; return it }
  public static var metadataModificationDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "metadataModificationDate"; return it }
  public static var path: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "path"; return it }
  public static var rankingHint: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "rankingHint"; return it }
  public static var relatedUniqueIdentifier: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "relatedUniqueIdentifier"; return it }
  public static var thumbnailData: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "thumbnailData"; return it }
  public static var thumbnailURL: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "thumbnailURL"; return it }
  public static var title: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "title"; return it }
  public static var domainIdentifier: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "domainIdentifier"; return it }
  public static var weakRelatedUniqueIdentifier: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "weakRelatedUniqueIdentifier"; return it }
  public static var audiences: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "audiences"; return it }
  public static var contentDescription: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentDescription"; return it }
  public static var creator: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "creator"; return it }
  public static var encodingApplications: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "encodingApplications"; return it }
  public static var fileSize: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "fileSize"; return it }
  public static var fontNames: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "fontNames"; return it }
  public static var identifier: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "identifier"; return it }
  public static var kind: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "kind"; return it }
  public static var pageCount: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "pageCount"; return it }
  public static var pageHeight: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "pageHeight"; return it }
  public static var pageWidth: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "pageWidth"; return it }
  public static var securityMethod: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "securityMethod"; return it }
  public static var subject: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "subject"; return it }
  public static var theme: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "theme"; return it }
  public static var userCreated: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "userCreated"; return it }
  public static var userCurated: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "userCurated"; return it }
  public static var userOwned: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "userOwned"; return it }
  public static var allDay: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "allDay"; return it }
  public static var completionDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "completionDate"; return it }
  public static var dueDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "dueDate"; return it }
  public static var endDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "endDate"; return it }
  public static var importantDates: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "importantDates"; return it }
  public static var startDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "startDate"; return it }
  public static var altitude: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "altitude"; return it }
  public static var city: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "city"; return it }
  public static var country: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "country"; return it }
  public static var gpsAreaInformation: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsAreaInformation"; return it }
  public static var gpsDateStamp: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDateStamp"; return it }
  public static var gpsDestinationBearing: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDestinationBearing"; return it }
  public static var gpsDestinationDistance: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDestinationDistance"; return it }
  public static var gpsDestinationLatitude: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDestinationLatitude"; return it }
  public static var gpsDestinationLongitude: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDestinationLongitude"; return it }
  public static var gpsDifferential: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDifferential"; return it }
  public static var gpsDilutionOfPrecision: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsDilutionOfPrecision"; return it }
  public static var gpsMapDatum: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsMapDatum"; return it }
  public static var gpsMeasureMode: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsMeasureMode"; return it }
  public static var gpsProcessingMethod: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsProcessingMethod"; return it }
  public static var gpsStatus: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsStatus"; return it }
  public static var gpsTrack: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "gpsTrack"; return it }
  public static var headline: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "headline"; return it }
  public static var imageDirection: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "imageDirection"; return it }
  public static var instructions: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "instructions"; return it }
  public static var latitude: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "latitude"; return it }
  public static var longitude: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "longitude"; return it }
  public static var namedLocation: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "namedLocation"; return it }
  public static var speed: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "speed"; return it }
  public static var stateOrProvince: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "stateOrProvince"; return it }
  public static var timestamp: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "timestamp"; return it }
  public static var fullyFormattedAddress: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "fullyFormattedAddress"; return it }
  public static var postalCode: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "postalCode"; return it }
  public static var subThoroughfare: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "subThoroughfare"; return it }
  public static var thoroughfare: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "thoroughfare"; return it }
  public static var comment: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "comment"; return it }
  public static var contentCreationDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentCreationDate"; return it }
  public static var contentModificationDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentModificationDate"; return it }
  public static var contentSources: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentSources"; return it }
  public static var copyright: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "copyright"; return it }
  public static var downloadedDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "downloadedDate"; return it }
  public static var editors: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "editors"; return it }
  public static var lastUsedDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "lastUsedDate"; return it }
  public static var participants: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "participants"; return it }
  public static var projects: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "projects"; return it }
  public static var addedDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "addedDate"; return it }
  public static var codecs: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "codecs"; return it }
  public static var contactKeywords: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contactKeywords"; return it }
  public static var deliveryType: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "deliveryType"; return it }
  public static var duration: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "duration"; return it }
  public static var mediaTypes: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "mediaTypes"; return it }
  public static var organizations: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "organizations"; return it }
  public static var streamable: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "streamable"; return it }
  public static var totalBitRate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "totalBitRate"; return it }
  public static var audioBitRate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "audioBitRate"; return it }
  public static var version: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "version"; return it }
  public static var videoBitRate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "videoBitRate"; return it }
  public static var contributors: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contributors"; return it }
  public static var languages: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "languages"; return it }
  public static var publishers: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "publishers"; return it }
  public static var rights: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "rights"; return it }
  public static var role: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "role"; return it }
  public static var contentRating: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "contentRating"; return it }
  public static var coverage: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "coverage"; return it }
  public static var director: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "director"; return it }
  public static var genre: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "genre"; return it }
  public static var information: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "information"; return it }
  public static var local: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "local"; return it }
  public static var originalFormat: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "originalFormat"; return it }
  public static var originalSource: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "originalSource"; return it }
  public static var performers: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "performers"; return it }
  public static var playCount: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "playCount"; return it }
  public static var producer: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "producer"; return it }
  public static var rating: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "rating"; return it }
  public static var ratingDescription: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "ratingDescription"; return it }
  public static var url: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "url"; return it }
  public static var album: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "album"; return it }
  public static var artist: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "artist"; return it }
  public static var audioChannelCount: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "audioChannelCount"; return it }
  public static var audioEncodingApplication: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "audioEncodingApplication"; return it }
  public static var audioSampleRate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "audioSampleRate"; return it }
  public static var audioTrackNumber: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "audioTrackNumber"; return it }
  public static var composer: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "composer"; return it }
  public static var keySignature: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "keySignature"; return it }
  public static var lyricist: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "lyricist"; return it }
  public static var musicalGenre: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "musicalGenre"; return it }
  public static var recordingDate: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "recordingDate"; return it }
  public static var tempo: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "tempo"; return it }
  public static var timeSignature: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "timeSignature"; return it }
  public static var generalMIDISequence: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "generalMIDISequence"; return it }
  public static var musicalInstrumentCategory: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "musicalInstrumentCategory"; return it }
  public static var musicalInstrumentName: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "musicalInstrumentName"; return it }
  public static var isoSpeed: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "isoSpeed"; return it }
  public static var acquisitionMake: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "acquisitionMake"; return it }
  public static var acquisitionModel: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "acquisitionModel"; return it }
  public static var aperture: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "aperture"; return it }
  public static var bitsPerSample: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "bitsPerSample"; return it }
  public static var cameraOwner: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "cameraOwner"; return it }
  public static var colorSpace: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "colorSpace"; return it }
  public static var flashOn: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "flashOn"; return it }
  public static var focalLength: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "focalLength"; return it }
  public static var focalLength35mmEquivalent: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "focalLength35mmEquivalent"; return it }
  public static var layerNames: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "layerNames"; return it }
  public static var lensModel: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "lensModel"; return it }
  public static var orientation: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "orientation"; return it }
  public static var pixelCount: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "pixelCount"; return it }
  public static var pixelHeight: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "pixelHeight"; return it }
  public static var pixelWidth: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "pixelWidth"; return it }
  public static var whiteBalance: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "whiteBalance"; return it }
  public static var exifGPSVersion: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "exifGPSVersion"; return it }
  public static var exifVersion: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "exifVersion"; return it }
  public static var exposureMode: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "exposureMode"; return it }
  public static var exposureProgram: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "exposureProgram"; return it }
  public static var exposureTime: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "exposureTime"; return it }
  public static var exposureTimeString: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "exposureTimeString"; return it }
  public static var fNumber: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "fNumber"; return it }
  public static var hasAlphaChannel: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "hasAlphaChannel"; return it }
  public static var maximumAperture: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "maximumAperture"; return it }
  public static var meteringMode: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "meteringMode"; return it }
  public static var profileName: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "profileName"; return it }
  public static var redEyeOn: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "redEyeOn"; return it }
  public static var resolutionHeightDPI: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "resolutionHeightDPI"; return it }
  public static var resolutionWidthDPI: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "resolutionWidthDPI"; return it }
  public static var accountHandles: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "accountHandles"; return it }
  public static var accountIdentifier: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "accountIdentifier"; return it }
  public static var authorAddresses: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "authorAddresses"; return it }
  public static var authorEmailAddresses: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "authorEmailAddresses"; return it }
  public static var authorNames: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "authorNames"; return it }
  public static var emailAddresses: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "emailAddresses"; return it }
  public static var instantMessageAddresses: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "instantMessageAddresses"; return it }
  public static var likelyJunk: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "likelyJunk"; return it }
  public static var mailboxIdentifiers: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "mailboxIdentifiers"; return it }
  public static var phoneNumbers: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "phoneNumbers"; return it }
  public static var recipientAddresses: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "recipientAddresses"; return it }
  public static var recipientEmailAddresses: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "recipientEmailAddresses"; return it }
  public static var recipientNames: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "recipientNames"; return it }
  public static var textContent: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "textContent"; return it }
  public static var containerDisplayName: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "containerDisplayName"; return it }
  public static var containerIdentifier: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "containerIdentifier"; return it }
  public static var containerOrder: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "containerOrder"; return it }
  public static var containerTitle: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "containerTitle"; return it }
  public static var supportsNavigation: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "supportsNavigation"; return it }
  public static var supportsPhoneCall: SearchableItemAttribute { var it = SearchableItemAttribute(); it._which = "supportsPhoneCall"; return it }
  init() {}
}
public protocol CustomStage {
  static var name: String { get }
  static var description: String { get }
  static var inputTypes: [SearchPipelineDataType] { get }
  static var outputType: SearchPipelineDataType { get }
  func execute(items: [SearchableItem]) async throws -> SearchPipelineData
  func execute(scoredItems: [ScoredSearchableItem]) async throws -> SearchPipelineData
  func execute(text: String) async throws -> SearchPipelineData
  func execute(count: Int) async throws -> SearchPipelineData
  func execute(groupedItems: [SearchableItemAttribute : [SearchableItem]]) async throws -> SearchPipelineData
  func execute(table: SearchResultsTable) async throws -> SearchPipelineData
  func execute(statistic: String, value: Double) async throws -> SearchPipelineData
}
extension CustomStage {
  public static var name: String { "" }
  public static var description: String { "" }
  public static var inputTypes: [SearchPipelineDataType] { [] }
  public static var outputType: SearchPipelineDataType { .items }
  public func execute(items: [SearchableItem]) async throws -> SearchPipelineData { throw _unavailable() }
  public func execute(scoredItems: [ScoredSearchableItem]) async throws -> SearchPipelineData { throw _unavailable() }
  public func execute(text: String) async throws -> SearchPipelineData { throw _unavailable() }
  public func execute(count: Int) async throws -> SearchPipelineData { throw _unavailable() }
  public func execute(groupedItems: [SearchableItemAttribute : [SearchableItem]]) async throws -> SearchPipelineData { throw _unavailable() }
  public func execute(table: SearchResultsTable) async throws -> SearchPipelineData { throw _unavailable() }
  public func execute(statistic: String, value: Double) async throws -> SearchPipelineData { throw _unavailable() }
}
public struct SearchPipelineData: @unchecked Sendable {
  private var _payload: SearchPipelineData.Payload?; public var payload: SearchPipelineData.Payload { get { _payload ?? _missing() } set { _payload = newValue } }
  public init(payload: SearchPipelineData.Payload) { self.payload = payload }
  init() {}
  public static func items(_ a: [SearchableItem]) -> SearchPipelineData { _idle(); return SearchPipelineData() }
  public static func scoredItems(_ a: [ScoredSearchableItem]) -> SearchPipelineData { _idle(); return SearchPipelineData() }
  public static func groupedItems(_ a: [SearchableItemAttribute : [SearchableItem]]) -> SearchPipelineData { _idle(); return SearchPipelineData() }
  public static func text(_ a: String) -> SearchPipelineData { _idle(); return SearchPipelineData() }
  public static func count(_ a: Int) -> SearchPipelineData { _idle(); return SearchPipelineData() }
  public static func statistic(name: String, value: Double) -> SearchPipelineData { _idle(); return SearchPipelineData() }
  public static func table(_ a: SearchResultsTable) -> SearchPipelineData { _idle(); return SearchPipelineData() }
}
extension SearchPipelineData { public enum Payload: Sendable {
  case items([SearchableItem])
  case scoredItems([ScoredSearchableItem])
  case groupedItems([SearchableItemAttribute : [SearchableItem]])
  case text(String)
  case count(Int)
  case statistic(name: String, value: Double)
  case table(SearchResultsTable)
} }
public enum SearchPipelineDataType: Sendable {
  case items
  case scoredItems
  case groupedItems
  case text
  case count
  case statistic
  case table
}
public struct ScoredSearchableItem: @unchecked Sendable {
  private var _item: SearchableItem?; public var item: SearchableItem { get { _item ?? SearchableItem() } set { _item = newValue } }
  public var score: Double = 0
  public init(item: SearchableItem, score: Double) { self.item = item; self.score = score }
  init() {}
}
public protocol ContactResolver {
  func userIdentity() -> ResolvedContact
}
extension ContactResolver {
  public func userIdentity() -> ResolvedContact { ResolvedContact() }
}
public struct ResolvedContact: @unchecked Sendable {
  public var displayName: String = ""
  public var nameComponents: [PersonNameComponents] = []
  public var names: [String] = []
  public var emailAddresses: [String] = []
  public var phoneNumbers: [String] = []
  public init(displayName: String) { self.displayName = displayName }
  init() {}
}
public struct SearchCount: @unchecked Sendable {
  public var header: String? = nil
  public var value: Int = 0
  public init(value: Int, header: String? = nil) { self.value = value; self.header = header }
  init() {}
}
public struct SearchResultsTable: @unchecked Sendable {
  public var header: String? = nil
  public var columns: [SearchResultsTable.Column] = []
  public var rows: [SearchResultsTable.Row] = []
  public init(header: String? = nil, columns: [SearchResultsTable.Column], rows: [SearchResultsTable.Row]) { self.header = header; self.columns = columns; self.rows = rows }
  init() {}
}
extension SearchResultsTable { public struct Column: @unchecked Sendable {
  public var name: String = ""
  public var type: SearchResultsTable.ValueType = .boolean
  public init(name: String, type: SearchResultsTable.ValueType) { self.name = name; self.type = type }
  init() {}
} }
extension SearchResultsTable { public struct Row: @unchecked Sendable {
  public var values: [SearchResultsTable.Value] = []
  public init(values: [SearchResultsTable.Value]) { self.values = values }
  init() {}
} }
extension SearchResultsTable { public enum Value: Sendable {
  case boolean(Bool)
  case date(Date)
  case double(Double)
  case integer(Int)
  case none
  case string(String)
} }
extension SearchResultsTable { public enum ValueType: Sendable {
  case boolean
  case date
  case double
  case integer
  case string
} }
public struct SearchStatistic: @unchecked Sendable {
  public var name: String = ""
  public var header: String? = nil
  public var value: Double = 0
  public init(name: String, value: Double, header: String? = nil) { self.name = name; self.value = value; self.header = header }
  init() {}
}
public struct SearchTextResult: @unchecked Sendable {
  public var header: String? = nil
  public var body: String = ""
  public init(body: String, header: String? = nil) { self.body = body; self.header = header }
  init() {}
}
open class CSIndexExtensionRequestHandler: NSObject, @unchecked Sendable {
}
open class CSImportExtension: NSObject, @unchecked Sendable {
  open func update(_ a: CSSearchableItemAttributeSet, forFileAt: URL) throws { throw _unavailable() }
}
open class CSUserQuery: NSObject, @unchecked Sendable {
  private var _responses: CSUserQuery.Responses?; open var responses: CSUserQuery.Responses { get { if let it = _responses { return it }; let it: CSUserQuery.Responses = CSUserQuery.Responses(); _responses = it; return it } set { _responses = newValue } }
  private var _suggestions: CSUserQuery.Suggestions?; open var suggestions: CSUserQuery.Suggestions { get { if let it = _suggestions { return it }; let it: CSUserQuery.Suggestions = CSUserQuery.Suggestions(); _suggestions = it; return it } set { _suggestions = newValue } }
  open var foundSuggestionsHandler: (([CSSuggestion]) -> Void)? = nil
  open var foundSuggestionCount: Int = 0
  public convenience init(userQueryString: String? = nil, userQueryContext: CSUserQueryContext? = nil) { self.init() }
  public static func prepare() { _idle() }
  public static func prepareProtectionClasses(_ a: [FileProtectionType]) { _idle() }
  open func start() { _idle() }
  open func cancel() { _idle() }
  open func userEngaged(_ a: CSUserQuery.Item, visibleItems: [CSUserQuery.Item], interaction: CSUserQuery.UserInteractionKind) { _idle() }
  open func userEngaged(_ a: CSUserQuery.Suggestion, visibleSuggestions: [CSUserQuery.Suggestion], interaction: CSUserQuery.UserInteractionKind) { _idle() }
}
extension CSUserQuery { public struct Responses: @unchecked Sendable {
  init() {}
} }
extension CSUserQuery.Responses { public enum Response: Sendable {
  case item(CSUserQuery.Item)
  case suggestion(CSUserQuery.Suggestion)
} }
extension CSUserQuery.Responses { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension CSUserQuery { public struct Suggestions: @unchecked Sendable {
  init() {}
} }
extension CSUserQuery.Suggestions { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension CSUserQuery { public struct Item: @unchecked Sendable {
  private var _item: CSSearchableItem?; public var item: CSSearchableItem { get { _item ?? CSSearchableItem() } set { _item = newValue } }
  init() {}
} }
extension CSUserQuery { public struct Suggestion: @unchecked Sendable {
  private var _suggestion: CSSuggestion?; public var suggestion: CSSuggestion { get { _suggestion ?? CSSuggestion() } set { _suggestion = newValue } }
  init() {}
} }
extension CSUserQuery { public enum UserInteractionKind: Int, Sendable {
  case select
  case focus
  public static var `default`: CSUserQuery.UserInteractionKind { .select }
} }
open class CSUserQueryContext: NSObject, @unchecked Sendable {
  open var maxResultCount: Int = 0
  open var maxSuggestionCount: Int = 0
  open var disableSemanticSearch: Bool = false
  open var enableRankedResults: Bool = false
  open var maxRankedResultCount: Int = 0
  public convenience init(currentSuggestion: CSSuggestion? = nil) { self.init() }
}
extension CSSearchQuery {
  public convenience init(queryString: String, attributes: [String]? = nil) { self.init() }
  public convenience init(queryString: String, queryContext: CSSearchQueryContext? = nil) { self.init() }
  public func start() { _idle() }
  public func cancel() { _idle() }
}
extension CSSearchQuery { public struct Results: @unchecked Sendable {
  init() {}
} }
extension CSSearchQuery.Results { public struct Item: @unchecked Sendable {
  private var _item: CSSearchableItem?; public var item: CSSearchableItem { get { _item ?? CSSearchableItem() } set { _item = newValue } }
  init() {}
} }
extension CSSearchQuery.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class CSSearchQueryContext: NSObject, @unchecked Sendable {
  open var fetchAttributes: [String] = []
  open var keyboardLanguage: String? = nil
  open var sourceOptions: CSSearchQueryContext.SourceOptions = []
  open var filterQueries: [String] = []
}
extension CSSearchQueryContext { public struct SourceOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let allowMail = SourceOptions(rawValue: 1 << 0)
} }
open class CSSuggestion: NSObject, @unchecked Sendable {
  open var localizedAttributedSuggestion: AttributedString = AttributedString()
  open var suggestionKind: CSSuggestion.SuggestionKind = .none
  open func compare(_ a: CSSuggestion) -> ComparisonResult { _missing("compare") }
  open func compare(byRank: CSSuggestion) -> ComparisonResult { _missing("compare") }
}
extension CSSuggestion { public enum SuggestionKind: Int, Sendable {
  case none
  case custom
  case `default`
} }
extension CSIndexError {
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CSIndexErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var indexUnavailableError: CSIndexError.Code { .indexUnavailableError }
  public static var indexingUnsupported: CSIndexError.Code { .indexingUnsupported }
  public static var invalidClientStateError: CSIndexError.Code { .invalidClientStateError }
  public static var invalidItemError: CSIndexError.Code { .invalidItemError }
  public static var mismatchedClientState: CSIndexError.Code { .mismatchedClientState }
  public static var quotaExceeded: CSIndexError.Code { .quotaExceeded }
  public static var remoteConnectionError: CSIndexError.Code { .remoteConnectionError }
  public static var unknownError: CSIndexError.Code { .unknownError }
}
public struct CSSearchQueryError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CSSearchQueryErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var cancelled: CSSearchQueryError.Code { .cancelled }
  public static var indexUnreachable: CSSearchQueryError.Code { .indexUnreachable }
  public static var invalidQuery: CSSearchQueryError.Code { .invalidQuery }
  public static var unknown: CSSearchQueryError.Code { .unknown }
}
extension CSSearchQueryError { public enum Code: Int, Sendable {
  case cancelled
  case indexUnreachable
  case invalidQuery
  case unknown
} }
public struct SearchableItem: @unchecked Sendable {
  private var _item: CSSearchableItem?; public var item: CSSearchableItem { get { _item ?? CSSearchableItem() } set { _item = newValue } }
  init() {}
}
public let CSSearchableItemActionType: String = "CSSearchableItemActionType"
public let CSSearchableItemActivityIdentifier: String = "CSSearchableItemActivityIdentifier"
public let CSQueryContinuationActionType: String = "CSQueryContinuationActionType"
public let CSSearchQueryString: String = "CSSearchQueryString"
public let CSMailboxInbox: String = "CSMailboxInbox"
public let CSMailboxDrafts: String = "CSMailboxDrafts"
public let CSMailboxSent: String = "CSMailboxSent"
public let CSMailboxJunk: String = "CSMailboxJunk"
public let CSMailboxTrash: String = "CSMailboxTrash"
public let CSMailboxArchive: String = "CSMailboxArchive"
public let CSActionIdentifier: String = "CSActionIdentifier"
public let CSIndexErrorDomain: String = "CSIndexErrorDomain"
public let CSSearchQueryErrorDomain: String = "CSSearchQueryErrorDomain"
public let CoreSpotlightAPIVersion: Int32 = 0
