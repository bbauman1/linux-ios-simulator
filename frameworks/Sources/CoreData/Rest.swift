// Names of CoreData that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreData: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreData: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension NSPersistentContainer {
  public func loadPersistentStores() async throws -> NSPersistentStoreDescription { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSPersistentStoreDescription, any Error>) in loadPersistentStores(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension NSManagedObjectModel {
  public convenience init?(byMerging: [NSManagedObjectModel], forStoreMetadata: [String : Any]) { self.init() }
  public convenience init?(byMergingModels: [NSManagedObjectModel]? = nil) { self.init() }
  public convenience init?(byMergingModels: [NSManagedObjectModel], forStoreMetadata: [String : Any]) { self.init() }
  public convenience init?(contentsOfURL: URL) { self.init() }
  public static func mergedModel(from: [Bundle]? = nil, forStoreMetadata: [String : Any]) -> NSManagedObjectModel? { _idle(); return nil }
}
extension NSFetchIndexDescription {
}
extension NSFetchIndexElementDescription {
}
extension NSEntityDescription {
}
extension NSPropertyDescription {
  public func setValidationPredicates(_ a: [NSPredicate]?, withValidationWarnings: [String]? = nil) { _idle() }
}
extension NSAttributeDescription.AttributeType {
}
extension NSManagedObjectContext {
  public func shouldHandleInaccessibleFault(_ a: NSManagedObject, for b: NSManagedObjectID, triggeredByProperty: NSPropertyDescription? = nil) -> Bool { _idle(); return false }
  public func detectConflicts(for a: NSManagedObject) { _idle() }
  public func observeValue(forKeyPath: String? = nil, of: Any? = nil, change: [String : Any]? = nil, context: UnsafeMutableRawPointer? = nil) { _idle() }
  public func setQueryGenerationFrom(_ a: NSQueryGenerationToken?) throws { throw _unavailable() }
  public static func new() -> Self { _missing("new") }
  public func lock() { _idle() }
  public func tryLock() -> Bool { _idle(); return false }
  public func unlock() { _idle() }
}
extension NSManagedObjectContext.ConcurrencyType {
}
extension NSManagedObjectContext { public struct DidMergeChangesAsyncMessage: @unchecked Sendable {
  public var deletedIDs: Set<NSManagedObjectID> = []
  public var historyToken: NSPersistentHistoryToken? = nil
  public var insertedIDs: Set<NSManagedObjectID> = []
  public var invalidatedIDs: Set<NSManagedObjectID> = []
  public var queryGeneration: NSQueryGenerationToken? = nil
  public var refreshedIDs: Set<NSManagedObjectID> = []
  public var updatedIDs: Set<NSManagedObjectID> = []
  init() {}
} }
extension NSManagedObjectContext { public struct DidMergeChangesMessage: @unchecked Sendable {
  public var deletedIDs: Set<NSManagedObjectID> = []
  public var historyToken: NSPersistentHistoryToken? = nil
  public var insertedIDs: Set<NSManagedObjectID> = []
  public var invalidatedIDs: Set<NSManagedObjectID> = []
  public var queryGeneration: NSQueryGenerationToken? = nil
  public var refreshedIDs: Set<NSManagedObjectID> = []
  public var updatedIDs: Set<NSManagedObjectID> = []
  init() {}
} }
extension NSManagedObjectContext { public struct DidSaveMessage: @unchecked Sendable {
  public var deleted: Set<NSManagedObject> = []
  public var historyToken: NSPersistentHistoryToken? = nil
  public var inserted: Set<NSManagedObject> = []
  public var queryGeneration: NSQueryGenerationToken? = nil
  public var updated: Set<NSManagedObject> = []
  init() {}
} }
extension NSManagedObjectContext { public struct DidSaveObjectIDsAsyncMessage: @unchecked Sendable {
  public var deletedIDs: Set<NSManagedObjectID> = []
  public var historyToken: NSPersistentHistoryToken? = nil
  public var insertedIDs: Set<NSManagedObjectID> = []
  public var invalidatedIDs: Set<NSManagedObjectID> = []
  public var queryGeneration: NSQueryGenerationToken? = nil
  public var refreshedIDs: Set<NSManagedObjectID> = []
  public var updatedIDs: Set<NSManagedObjectID> = []
  init() {}
} }
extension NSManagedObjectContext { public struct DidSaveObjectIDsMessage: @unchecked Sendable {
  public var deletedIDs: Set<NSManagedObjectID> = []
  public var historyToken: NSPersistentHistoryToken? = nil
  public var insertedIDs: Set<NSManagedObjectID> = []
  public var invalidatedIDs: Set<NSManagedObjectID> = []
  public var queryGeneration: NSQueryGenerationToken? = nil
  public var refreshedIDs: Set<NSManagedObjectID> = []
  public var updatedIDs: Set<NSManagedObjectID> = []
  init() {}
} }
extension NSManagedObjectContext { public struct ObjectsDidChangeMessage: @unchecked Sendable {
  public var deleted: Set<NSManagedObject> = []
  public var inserted: Set<NSManagedObject> = []
  public var invalidated: Set<NSManagedObject> = []
  public var invalidatedAll: Bool? = nil
  public var refreshed: Set<NSManagedObject> = []
  public var updated: Set<NSManagedObject> = []
  init() {}
} }
extension NSManagedObjectContext { public struct WillSaveMessage: @unchecked Sendable {
  init() {}
} }
extension NSManagedObject {
  public func validateValue(_ a: UnsafeMutablePointer<AnyObject?>, forKey: String) throws { throw _unavailable() }
  public func observationInfo() -> UnsafeMutableRawPointer? { _idle(); return nil }
  public func setObservationInfo(_ a: UnsafeMutableRawPointer?) { _idle() }
}
extension NSSnapshotEventType {
}
extension NSManagedObjectID {
}
extension NSPersistentStoreCoordinator {
  public static var registeredStoreTypes: [String : NSValue] { [:] }
  public static func registerStoreClass(_ a: AnyClass?, type: NSPersistentStore.StoreType) { _idle() }
  public static func registerStoreClass(_ a: AnyClass?, forStoreType: String) { _idle() }
  public func migratePersistentStore(_ a: NSPersistentStore, to: URL, options: [AnyHashable : Any]? = nil, type: NSPersistentStore.StoreType) throws -> NSPersistentStore { throw _unavailable() }
  public func replacePersistentStore(at: URL, destinationOptions: [AnyHashable : Any]? = nil, withPersistentStoreFrom: URL, sourceOptions: [AnyHashable : Any]? = nil, type: NSPersistentStore.StoreType) throws { throw _unavailable() }
  public static func setMetadata(_ a: [String : Any]?, type: NSPersistentStore.StoreType, at: URL, options: [AnyHashable : Any]? = nil) throws { throw _unavailable() }
  public static func setMetadata(_ a: [String : Any]?, forPersistentStoreOfType: String, at: URL, options: [AnyHashable : Any]? = nil) throws { throw _unavailable() }
  public func finishDeferredLightweightMigrationTask() throws { throw _unavailable() }
  public func finishDeferredLightweightMigration() throws { throw _unavailable() }
  @discardableResult public func perform<T>(_ a: @escaping () throws -> T) async rethrows -> T { _missing("perform") }
  public func performAndWait(_ a: @escaping () -> Void) { _idle(); return a() }
  public func execute(_ a: NSPersistentStoreRequest, with: NSManagedObjectContext) throws -> Any { throw _unavailable() }
  public func currentPersistentHistoryToken(fromStores: [Any]? = nil) -> NSPersistentHistoryToken? { _idle(); return nil }
  public static func elementsDerived(fromExternalRecordAt: URL) -> [AnyHashable : Any] { _idle(); return [:] }
  public static func metadataForPersistentStore(with: URL) throws -> [AnyHashable : Any] { throw _unavailable() }
  public static func metadataForPersistentStore(ofType: String? = nil, at: URL) throws -> [String : Any] { throw _unavailable() }
  public static func removeUbiquitousContentAndPersistentStore(at: URL, options: [AnyHashable : Any]? = nil) throws { throw _unavailable() }
  public static func setMetadata(_ a: [String : Any]?, forPersistentStoreOfType: String? = nil, at: URL) throws { throw _unavailable() }
  public func importStore(withIdentifier: String? = nil, fromExternalRecordsDirectoryAt: URL, to: URL, options: [AnyHashable : Any]? = nil, ofType: String) throws -> NSPersistentStore { throw _unavailable() }
  public func tryLock() -> Bool { _idle(); return false }
  public func unlock() { _idle() }
  public func managedObjectID(for a: String) -> NSManagedObjectID? { _idle(); return nil }
  public static func cachedModelForPersistentStore(at: URL, options: [AnyHashable : Any]? = nil) throws -> NSManagedObjectModel { throw _unavailable() }
  public func addPersistentStore(with: NSPersistentStoreDescription) async throws -> NSPersistentStoreDescription { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSPersistentStoreDescription, any Error>) in addPersistentStore(with: with, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
open class NSCoreDataCoreSpotlightDelegate: NSObject, @unchecked Sendable {
  open var isIndexingEnabled: Bool = false
  public static var indexDidUpdateNotification: Notification.Name { Notification.Name("indexDidUpdateNotification") }
  public convenience init(forStoreWith: NSPersistentStoreDescription, coordinator: NSPersistentStoreCoordinator) { self.init() }
  public convenience init(forStoreWith: NSPersistentStoreDescription, model: NSManagedObjectModel) { self.init() }
  public convenience init(forStoreWithDescription: NSPersistentStoreDescription, coordinator: NSPersistentStoreCoordinator) { self.init() }
  public convenience init(forStoreWithDescription: NSPersistentStoreDescription, model: NSManagedObjectModel) { self.init() }
  open func domainIdentifier() -> String { _idle(); return "" }
  open func indexName() -> String? { _idle(); return nil }
  open func deleteSpotlightIndex(completionHandler: @escaping ((any Error)?) -> Void) { _idle(); return completionHandler(_unavailable()) }
  open func startSpotlightIndexing() { _idle() }
  open func stopSpotlightIndexing() { _idle() }
  open func deleteSpotlightIndex() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in deleteSpotlightIndex(completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
}
extension NSCoreDataCoreSpotlightDelegate { public struct IndexDidUpdateMessage: @unchecked Sendable {
  public var historyToken: NSPersistentHistoryToken? = nil
  public var storeUUID: String = ""
  init() {}
} }
public enum NSPersistentStoreUbiquitousTransitionType: UInt, Sendable {
  case accountAdded
  case accountRemoved
  case contentRemoved
  case initialImportCompleted
}
extension NSPersistentStoreCoordinator { public struct RemoteChangeMessage: @unchecked Sendable {
  public var historyToken: NSPersistentHistoryToken? = nil
  public var storeURL: URL = URL(fileURLWithPath: "/")
  public var storeUUID: String = ""
  init() {}
} }
extension NSPersistentStoreCoordinator { public struct StoresDidChangeAsyncMessage: @unchecked Sendable {
  public var addedStores: [NSPersistentStore] = []
  public var removedStores: [NSPersistentStore] = []
  public var uuidChangedStores: (oldValue: NSPersistentStore, newValue: NSPersistentStore)? = nil
  init() {}
} }
extension NSPersistentStoreCoordinator { public struct StoresDidChangeMessage: @unchecked Sendable {
  public var addedStores: [NSPersistentStore] = []
  public var removedStores: [NSPersistentStore] = []
  public var uuidChangedStores: (oldValue: NSPersistentStore, newValue: NSPersistentStore)? = nil
  init() {}
} }
extension NSPersistentStore {
  public static func metadataForPersistentStore(with: URL) throws -> [String : Any] { throw _unavailable() }
  public static func setMetadata(_ a: [String : Any]?, forPersistentStoreAt: URL) throws { throw _unavailable() }
  public func loadMetadata() throws { throw _unavailable() }
  public func didAdd(to: NSPersistentStoreCoordinator) { _idle() }
  public func willRemove(from: NSPersistentStoreCoordinator? = nil) { _idle() }
  public static func migrationManagerClass() -> AnyClass { _missing("migrationManagerClass") }
}
extension NSPersistentStore.StoreType {
}
extension NSPersistentStoreDescription {
  public convenience init(URL: URL) { self.init() }
}
open class NSPersistentStoreAsynchronousResult: NSObject, @unchecked Sendable {
  open var operationError: (any Error)? = nil
  open var progress: Progress? = nil
  open func cancel() { _idle() }
}
open class NSSaveChangesRequest: NSObject, @unchecked Sendable {
  open var insertedObjects: Set<NSManagedObject>? = nil
  open var updatedObjects: Set<NSManagedObject>? = nil
  open var deletedObjects: Set<NSManagedObject>? = nil
  open var lockedObjects: Set<NSManagedObject>? = nil
  public convenience init(inserted: Set<NSManagedObject>? = nil, updated: Set<NSManagedObject>? = nil, deleted: Set<NSManagedObject>? = nil, locked: Set<NSManagedObject>? = nil) { self.init() }
  public convenience init(insertedObjects: Set<NSManagedObject>? = nil, updatedObjects: Set<NSManagedObject>? = nil, deletedObjects: Set<NSManagedObject>? = nil, lockedObjects: Set<NSManagedObject>? = nil) { self.init(); self.insertedObjects = insertedObjects; self.updatedObjects = updatedObjects; self.deletedObjects = deletedObjects; self.lockedObjects = lockedObjects }
}
open class NSAtomicStore: NSObject, @unchecked Sendable {
  public convenience init(persistentStoreCoordinator: NSPersistentStoreCoordinator? = nil, configurationName: String? = nil, at: URL, options: [AnyHashable : Any]? = nil) { self.init() }
  open func load() throws { throw _unavailable() }
  open func addCacheNodes(_ a: Set<NSAtomicStoreCacheNode>) { _idle() }
  open func newCacheNode(for a: NSManagedObject) -> NSAtomicStoreCacheNode { _idle(); return NSAtomicStoreCacheNode() }
  open func newReferenceObject(for a: NSManagedObject) -> Any { _idle(); return () }
  open func updateCacheNode(_ a: NSAtomicStoreCacheNode, from: NSManagedObject) { _idle() }
  open func willRemoveCacheNodes(_ a: Set<NSAtomicStoreCacheNode>) { _idle() }
  open func save() throws { throw _unavailable() }
  open func cacheNodes() -> Set<NSAtomicStoreCacheNode> { _idle(); return [] }
  open func cacheNode(for a: NSManagedObjectID) -> NSAtomicStoreCacheNode? { _idle(); return nil }
  open func referenceObject(for a: NSManagedObjectID) -> Any { _idle(); return () }
}
open class NSAtomicStoreCacheNode: NSObject, @unchecked Sendable {
  open var propertyCache: NSMutableDictionary? = nil
  open func value(forKey: String) -> Any? { _idle(); return nil }
  open func setValue(_ a: Any?, forKey: String) { _idle() }
}
open class NSIncrementalStore: NSObject, @unchecked Sendable {
  open func execute(_ a: NSPersistentStoreRequest, with: NSManagedObjectContext? = nil) throws -> Any { throw _unavailable() }
  open func newValue(forRelationship: NSRelationshipDescription, forObjectWith: NSManagedObjectID, with: NSManagedObjectContext? = nil) throws -> Any { throw _unavailable() }
  open func obtainPermanentIDs(for a: [NSManagedObject]) throws -> [NSManagedObjectID] { throw _unavailable() }
  open func referenceObject(for a: NSManagedObjectID) -> Any { _idle(); return () }
  open func managedObjectContextDidRegisterObjects(with: [NSManagedObjectID]) { _idle() }
  open func managedObjectContextDidUnregisterObjects(with: [NSManagedObjectID]) { _idle() }
  public static func identifierForNewStore(at: URL) -> Any { _idle(); return () }
  open func loadMetadata() throws { throw _unavailable() }
}
open class NSIncrementalStoreNode: NSObject, @unchecked Sendable {
  open var version: UInt64 = 0
  open func update(withValues: [String : Any], version: UInt64) { _idle() }
  open func value(for a: NSPropertyDescription) -> Any? { _idle(); return nil }
}
open class NSCompositeAttributeDescription: NSObject, @unchecked Sendable {
  open var elements: [NSAttributeDescription] = []
}
extension NSFetchRequest {
}
extension NSFetchRequestResultType {
}
open class NSFetchRequestExpression: NSObject, @unchecked Sendable {
  open var isCountOnlyRequest: Bool = false
}
extension NSFetchedResultsController {
  public func sectionIndexTitle(forSectionName: String) -> String? { _idle(); return nil }
}
extension NSFetchedResultsControllerDelegate {
}
extension NSFetchedResultsSectionInfo {
  public var numberOfObjects: Int { 0 }
  public var objects: [Any]? { nil }
  public var name: String { "" }
  public var indexTitle: String? { nil }
}
extension NSPersistentCloudKitContainer {
  public static var eventChangedNotification: NSNotification.Name { Notification.Name("eventChangedNotification") }
  public static var eventNotificationUserInfoKey: String { "" }
  public func canUpdateRecord(forManagedObjectWith: NSManagedObjectID) -> Bool { _idle(); return false }
  public func canDeleteRecord(forManagedObjectWith: NSManagedObjectID) -> Bool { _idle(); return false }
  public func canModifyManagedObjects(in a: NSPersistentStore) -> Bool { _idle(); return false }
  public func initializeCloudKitSchema(options: NSPersistentCloudKitContainerSchemaInitializationOptions = []) throws { throw _unavailable() }
}
public struct NSPersistentCloudKitContainerSchemaInitializationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let dryRun = NSPersistentCloudKitContainerSchemaInitializationOptions(rawValue: 1 << 0)
  public static let printSchema = NSPersistentCloudKitContainerSchemaInitializationOptions(rawValue: 1 << 1)
}
extension NSPersistentCloudKitContainer { open class Event: NSObject, @unchecked Sendable {
  open var type: NSPersistentCloudKitContainer.EventType = .setup
  open var identifier: UUID = UUID()
  open var storeIdentifier: String = ""
  open var succeeded: Bool = false
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date? = nil
  open var error: (any Error)? = nil
} }
extension NSPersistentCloudKitContainer { public enum EventType: Int, Sendable {
  case setup
  case `import`
  case export
} }
open class NSPersistentCloudKitContainerEventRequest: NSObject, @unchecked Sendable {
  open var resultType: NSPersistentCloudKitContainerEventResult.ResultType = .events
  public static func fetchEvents(after: Date) -> Self { _missing("fetchEvents") }
  public static func fetchEvents(after: NSPersistentCloudKitContainer.Event? = nil) -> Self { _missing("fetchEvents") }
}
open class NSPersistentCloudKitContainerEventResult: NSObject, @unchecked Sendable {
  open var result: Any? = nil
  open var resultType: NSPersistentCloudKitContainerEventResult.ResultType = .events
}
extension NSPersistentCloudKitContainerEventResult { public enum ResultType: Int, Sendable {
  case events
  case countEvents
} }
extension NSPersistentCloudKitContainer { public struct EventChangedMessage: @unchecked Sendable {
  private var _event: NSPersistentCloudKitContainer.Event?; public var event: NSPersistentCloudKitContainer.Event { get { _event ?? NSPersistentCloudKitContainer.Event() } set { _event = newValue } }
  init() {}
} }
extension NSPersistentCloudKitContainerOptions {
}
open class NSPersistentHistoryToken: NSObject, @unchecked Sendable {
}
open class NSPersistentHistoryChangeRequest: NSObject, @unchecked Sendable {
  open var resultType: NSPersistentHistoryResultType = .statusOnly
  open var token: NSPersistentHistoryToken? = nil
  public static func fetchHistory(after: Date) -> Self { _missing("fetchHistory") }
  public static func fetchHistory(after: NSPersistentHistoryToken? = nil) -> Self { _missing("fetchHistory") }
  public static func fetchHistory(after: NSPersistentHistoryTransaction? = nil) -> Self { _missing("fetchHistory") }
  public static func deleteHistory(before: Date) -> Self { _missing("deleteHistory") }
  public static func deleteHistory(before: NSPersistentHistoryToken? = nil) -> Self { _missing("deleteHistory") }
  public static func deleteHistory(before: NSPersistentHistoryTransaction? = nil) -> Self { _missing("deleteHistory") }
}
open class NSPersistentHistoryResult: NSObject, @unchecked Sendable {
  open var result: Any? = nil
  open var resultType: NSPersistentHistoryResultType = .statusOnly
}
public enum NSPersistentHistoryResultType: Int, Sendable {
  case statusOnly
  case count
  case objectIDs
  case transactionsAndChanges
  case transactionsOnly
  case changesOnly
}
open class NSPersistentHistoryTransaction: NSObject, @unchecked Sendable {
  public static var entityDescription: NSEntityDescription? { nil }
  open var author: String? = nil
  open var bundleID: String = ""
  open var changes: [NSPersistentHistoryChange]? = nil
  open var contextName: String? = nil
  open var processID: String = ""
  open var storeID: String = ""
  open var timestamp: Date = Date(timeIntervalSince1970: 0)
  private var _token: NSPersistentHistoryToken?; open var token: NSPersistentHistoryToken { get { if let it = _token { return it }; let it: NSPersistentHistoryToken = NSPersistentHistoryToken(); _token = it; return it } set { _token = newValue } }
  open var transactionNumber: Int64 = 0
  open func objectIDNotification() -> Notification { _missing("objectIDNotification") }
  public static func entityDescription(with: NSManagedObjectContext) -> NSEntityDescription? { _idle(); return nil }
}
open class NSPersistentHistoryChange: NSObject, @unchecked Sendable {
  public static var entityDescription: NSEntityDescription? { nil }
  open var changeID: Int64 = 0
  open var changeType: NSPersistentHistoryChangeType = .delete
  open var tombstone: [AnyHashable : Any]? = nil
  open var transaction: NSPersistentHistoryTransaction? = nil
  open var updatedProperties: Set<NSPropertyDescription>? = nil
  public static func entityDescription(with: NSManagedObjectContext) -> NSEntityDescription? { _idle(); return nil }
}
public enum NSPersistentHistoryChangeType: Int, Sendable {
  case delete
  case insert
  case update
}
extension NSConstraintConflict {
}
extension NSMergeConflict {
}
extension NSMergePolicy {
  public func resolve(mergeConflicts: [Any]) throws { throw _unavailable() }
  public func resolve(constraintConflicts: [NSConstraintConflict]) throws { throw _unavailable() }
  public func resolve(optimisticLockingConflicts: [NSMergeConflict]) throws { throw _unavailable() }
}
open class NSQueryGenerationToken: NSObject, @unchecked Sendable {
  public static let current: NSQueryGenerationToken = NSQueryGenerationToken()
}
extension NSBatchInsertRequest {
}
extension NSBatchUpdateRequest {
}
extension NSBatchDeleteRequest {
}
open class NSStagedMigrationManager: NSObject, @unchecked Sendable {
  open var container: NSPersistentContainer? = nil
  open var stages: [NSMigrationStage] = []
  public convenience init(_ a: [NSMigrationStage]) { self.init() }
}
open class NSLightweightMigrationStage: NSObject, @unchecked Sendable {
  open var versionChecksums: [String] = []
  public convenience init(_ a: [String]) { self.init() }
}
open class NSCustomMigrationStage: NSObject, @unchecked Sendable {
  private var _currentModel: NSManagedObjectModelReference?; open var currentModel: NSManagedObjectModelReference { get { if let it = _currentModel { return it }; let it: NSManagedObjectModelReference = NSManagedObjectModelReference(); _currentModel = it; return it } set { _currentModel = newValue } }
  private var _nextModel: NSManagedObjectModelReference?; open var nextModel: NSManagedObjectModelReference { get { if let it = _nextModel { return it }; let it: NSManagedObjectModelReference = NSManagedObjectModelReference(); _nextModel = it; return it } set { _nextModel = newValue } }
  open var willMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)? = nil
  open var didMigrateHandler: ((NSStagedMigrationManager, NSCustomMigrationStage) throws -> Void)? = nil
  public convenience init(migratingFrom: NSManagedObjectModelReference, to: NSManagedObjectModelReference) { self.init() }
}
open class NSManagedObjectModelReference: NSObject, @unchecked Sendable {
  private var _resolvedModel: NSManagedObjectModel?; open var resolvedModel: NSManagedObjectModel { get { if let it = _resolvedModel { return it }; let it: NSManagedObjectModel = NSManagedObjectModel(); _resolvedModel = it; return it } set { _resolvedModel = newValue } }
  open var versionChecksum: String = ""
  public convenience init(model: NSManagedObjectModel, versionChecksum: String) { self.init(); self.versionChecksum = versionChecksum }
  public convenience init(fileURL: URL, versionChecksum: String) { self.init(); self.versionChecksum = versionChecksum }
  public convenience init(name: String, in b: Bundle? = nil, versionChecksum: String) { self.init(); self.versionChecksum = versionChecksum }
  public convenience init(entityVersionHashes: [AnyHashable : Any], in b: Bundle? = nil, versionChecksum: String) { self.init(); self.versionChecksum = versionChecksum }
  public convenience init(entityVersionHashes: [AnyHashable : Any], inBundle: Bundle? = nil, versionChecksum: String) { self.init(); self.versionChecksum = versionChecksum }
  public convenience init(name: String, inBundle: Bundle? = nil, versionChecksum: String) { self.init(); self.versionChecksum = versionChecksum }
}
open class NSMigrationStage: NSObject, @unchecked Sendable {
  open var label: String! = nil
}
open class NSMigrationManager: NSObject, @unchecked Sendable {
  private var _destinationModel: NSManagedObjectModel?; open var destinationModel: NSManagedObjectModel { get { if let it = _destinationModel { return it }; let it: NSManagedObjectModel = NSManagedObjectModel(); _destinationModel = it; return it } set { _destinationModel = newValue } }
  private var _mappingModel: NSMappingModel?; open var mappingModel: NSMappingModel { get { if let it = _mappingModel { return it }; let it: NSMappingModel = NSMappingModel(); _mappingModel = it; return it } set { _mappingModel = newValue } }
  private var _sourceModel: NSManagedObjectModel?; open var sourceModel: NSManagedObjectModel { get { if let it = _sourceModel { return it }; let it: NSManagedObjectModel = NSManagedObjectModel(); _sourceModel = it; return it } set { _sourceModel = newValue } }
  open var userInfo: [AnyHashable : Any]? = nil
  open var usesStoreSpecificMigrationManager: Bool = false
  open var migrationProgress: Float = 0
  private var _currentEntityMapping: NSEntityMapping?; open var currentEntityMapping: NSEntityMapping { get { if let it = _currentEntityMapping { return it }; let it: NSEntityMapping = NSEntityMapping(); _currentEntityMapping = it; return it } set { _currentEntityMapping = newValue } }
  public convenience init(sourceModel: NSManagedObjectModel, destinationModel: NSManagedObjectModel) { self.init(); self.sourceModel = sourceModel; self.destinationModel = destinationModel }
  open func destinationEntity(for a: NSEntityMapping) -> NSEntityDescription? { _idle(); return nil }
  open func sourceEntity(for a: NSEntityMapping) -> NSEntityDescription? { _idle(); return nil }
  open func associate(sourceInstance: NSManagedObject, withDestinationInstance: NSManagedObject, for c: NSEntityMapping) { _idle() }
  open func destinationInstances(forEntityMappingName: String, sourceInstances: [NSManagedObject]? = nil) -> [NSManagedObject] { _idle(); return [] }
  open func sourceInstances(forEntityMappingName: String, destinationInstances: [NSManagedObject]? = nil) -> [NSManagedObject] { _idle(); return [] }
  open func migrateStore(from: URL, sourceType: String, options: [AnyHashable : Any]? = nil, with: NSMappingModel? = nil, toDestinationURL: URL, destinationType: String, destinationOptions: [AnyHashable : Any]? = nil) throws { throw _unavailable() }
  open func cancelMigrationWithError(_ a: any Error) { _idle() }
  open func reset() { _idle() }
}
open class NSMappingModel: NSObject, @unchecked Sendable {
  open var entityMappings: [NSEntityMapping]! = nil
  open var entityMappingsByName: [String : NSEntityMapping] = [:]
  public convenience init?(from: [Bundle]? = nil, forSourceModel: NSManagedObjectModel? = nil, destinationModel: NSManagedObjectModel? = nil) { self.init() }
  public convenience init?(contentsOf: URL? = nil) { self.init() }
  public convenience init?(contentsOfURL: URL? = nil) { self.init() }
  public convenience init?(fromBundles: [Bundle]? = nil, forSourceModel: NSManagedObjectModel? = nil, destinationModel: NSManagedObjectModel? = nil) { self.init() }
  public static func inferredMappingModel(forSourceModel: NSManagedObjectModel, destinationModel: NSManagedObjectModel) throws -> NSMappingModel { throw _unavailable() }
}
open class NSEntityMapping: NSObject, @unchecked Sendable {
  open var sourceEntityName: String? = nil
  open var sourceEntityVersionHash: Data? = nil
  open var destinationEntityName: String? = nil
  open var destinationEntityVersionHash: Data? = nil
  open var name: String! = nil
  open var mappingType: NSEntityMappingType = .undefinedEntityMappingType
  open var entityMigrationPolicyClassName: String? = nil
  open var attributeMappings: [NSPropertyMapping]? = nil
  open var relationshipMappings: [NSPropertyMapping]? = nil
  open var userInfo: [AnyHashable : Any]? = nil
}
open class NSEntityMigrationPolicy: NSObject, @unchecked Sendable {
  open func begin(_ a: NSEntityMapping, with: NSMigrationManager) throws { throw _unavailable() }
  open func createDestinationInstances(forSource: NSManagedObject, in b: NSEntityMapping, manager: NSMigrationManager) throws { throw _unavailable() }
  open func endInstanceCreation(forMapping: NSEntityMapping, manager: NSMigrationManager) throws { throw _unavailable() }
  open func createRelationships(forDestination: NSManagedObject, in b: NSEntityMapping, manager: NSMigrationManager) throws { throw _unavailable() }
  open func endRelationshipCreation(forMapping: NSEntityMapping, manager: NSMigrationManager) throws { throw _unavailable() }
  open func performCustomValidation(forMapping: NSEntityMapping, manager: NSMigrationManager) throws { throw _unavailable() }
  open func end(_ a: NSEntityMapping, manager: NSMigrationManager) throws { throw _unavailable() }
}
public enum NSEntityMappingType: UInt, Sendable {
  case undefinedEntityMappingType
  case customEntityMappingType
  case addEntityMappingType
  case removeEntityMappingType
  case copyEntityMappingType
  case transformEntityMappingType
}
open class NSPropertyMapping: NSObject, @unchecked Sendable {
  open var name: String? = nil
  open var userInfo: [AnyHashable : Any]? = nil
}
public let NSManagedObjectContextQueryGenerationKey: String = "NSManagedObjectContextQueryGenerationKey"
public let NSEntityMigrationPolicyError: Int = 0
public let NSManagedObjectModelReferenceNotFoundError: Int = 0
public let NSMigrationCancelledError: Int = 0
public let NSMigrationConstraintViolationError: Int = 0
public let NSMigrationManagerDestinationStoreError: Int = 0
public let NSMigrationManagerSourceStoreError: Int = 0
public let NSPersistentHistoryTokenExpiredError: Int = 0
public let NSStagedMigrationBackwardMigrationError: Int = 0
public let NSStagedMigrationFrameworkVersionMismatchError: Int = 0
public let NSValidateXMLStoreOption: String = "NSValidateXMLStoreOption"
public let NSExternalRecordsDirectoryOption: String = "NSExternalRecordsDirectoryOption"
public let NSExternalRecordExtensionOption: String = "NSExternalRecordExtensionOption"
public let NSExternalRecordsFileFormatOption: String = "NSExternalRecordsFileFormatOption"
public let NSPersistentStoreUbiquitousContentNameKey: String = "NSPersistentStoreUbiquitousContentNameKey"
public let NSPersistentStoreUbiquitousContentURLKey: String = "NSPersistentStoreUbiquitousContentURLKey"
public let NSPersistentStoreUbiquitousPeerTokenOption: String = "NSPersistentStoreUbiquitousPeerTokenOption"
public let NSPersistentStoreRemoveUbiquitousMetadataOption: String = "NSPersistentStoreRemoveUbiquitousMetadataOption"
public let NSPersistentStoreUbiquitousContainerIdentifierKey: String = "NSPersistentStoreUbiquitousContainerIdentifierKey"
public let NSPersistentStoreRebuildFromUbiquitousContentOption: String = "NSPersistentStoreRebuildFromUbiquitousContentOption"
public let NSPersistentStoreOSCompatibility: String = "NSPersistentStoreOSCompatibility"
public let NSPersistentStoreDeferredLightweightMigrationOptionKey: String = "NSPersistentStoreDeferredLightweightMigrationOptionKey"
public let NSCoreDataCoreSpotlightExporter: String = "NSCoreDataCoreSpotlightExporter"
public let NSEntityNameInPathKey: String = "NSEntityNameInPathKey"
public let NSStoreUUIDInPathKey: String = "NSStoreUUIDInPathKey"
public let NSStorePathKey: String = "NSStorePathKey"
public let NSModelPathKey: String = "NSModelPathKey"
public let NSObjectURIKey: String = "NSObjectURIKey"
public let NSAddedPersistentStoresKey: String = "NSAddedPersistentStoresKey"
public let NSRemovedPersistentStoresKey: String = "NSRemovedPersistentStoresKey"
public let NSUUIDChangedPersistentStoresKey: String = "NSUUIDChangedPersistentStoresKey"
public let NSPersistentStoreConnectionPoolMaxSizeKey: String = "NSPersistentStoreConnectionPoolMaxSizeKey"
public let NSPersistentStoreUbiquitousTransitionTypeKey: String = "NSPersistentStoreUbiquitousTransitionTypeKey"
public let NSXMLExternalRecordType: String = "NSXMLExternalRecordType"
public let NSBinaryExternalRecordType: String = "NSBinaryExternalRecordType"
// let NSFetchRequestExpressionType: NSExpression.ExpressionType
// let NSErrorMergePolicy: AnyObject
// let NSMergeByPropertyStoreTrumpMergePolicy: AnyObject
// let NSMergeByPropertyObjectTrumpMergePolicy: AnyObject
// let NSOverwriteMergePolicy: AnyObject
// let NSRollbackMergePolicy: AnyObject
public let NSPersistentStoreStagedMigrationManagerOptionKey: String = "NSPersistentStoreStagedMigrationManagerOptionKey"
public let NSMigrationManagerKey: String = "NSMigrationManagerKey"
public let NSMigrationSourceObjectKey: String = "NSMigrationSourceObjectKey"
public let NSMigrationDestinationObjectKey: String = "NSMigrationDestinationObjectKey"
public let NSMigrationEntityMappingKey: String = "NSMigrationEntityMappingKey"
public let NSMigrationPropertyMappingKey: String = "NSMigrationPropertyMappingKey"
public let NSMigrationEntityPolicyKey: String = "NSMigrationEntityPolicyKey"
public let NSCoreDataVersionNumber: Double = 0
public let NSCoreDataVersionNumber10_10: Double = 0
public let NSCoreDataVersionNumber10_10_2: Double = 0
public let NSCoreDataVersionNumber10_10_3: Double = 0
public let NSCoreDataVersionNumber10_11: Double = 0
public let NSCoreDataVersionNumber10_11_3: Double = 0
public let NSCoreDataVersionNumber10_4: Double = 0
public let NSCoreDataVersionNumber10_4_3: Double = 0
public let NSCoreDataVersionNumber10_5: Double = 0
public let NSCoreDataVersionNumber10_5_3: Double = 0
public let NSCoreDataVersionNumber10_6: Double = 0
public let NSCoreDataVersionNumber10_6_2: Double = 0
public let NSCoreDataVersionNumber10_6_3: Double = 0
public let NSCoreDataVersionNumber10_7: Double = 0
public let NSCoreDataVersionNumber10_7_2: Double = 0
public let NSCoreDataVersionNumber10_7_3: Double = 0
public let NSCoreDataVersionNumber10_7_4: Double = 0
public let NSCoreDataVersionNumber10_8: Double = 0
public let NSCoreDataVersionNumber10_8_2: Double = 0
public let NSCoreDataVersionNumber10_9: Double = 0
public let NSCoreDataVersionNumber10_9_2: Double = 0
public let NSCoreDataVersionNumber10_9_3: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_3_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_3_1: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_3_2: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_4_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_4_1: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_4_2: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_4_3: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_5_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_5_1: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_6_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_6_1: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_7_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_7_1: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_8_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_8_3: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_9_0: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_9_2: Double = 0
public let NSCoreDataVersionNumber_iPhoneOS_9_3: Double = 0
public let NSPersistentHistoryTokenKey: String = "NSPersistentHistoryTokenKey"
public let NSPersistentStoreURLKey: String = "NSPersistentStoreURLKey"
public let NSBinaryStoreInsecureDecodingCompatibilityOption: String = "NSBinaryStoreInsecureDecodingCompatibilityOption"
public let NSBinaryStoreSecureDecodingClasses: String = "NSBinaryStoreSecureDecodingClasses"
public let NSPersistentStoreModelVersionChecksumKey: String = "NSPersistentStoreModelVersionChecksumKey"
