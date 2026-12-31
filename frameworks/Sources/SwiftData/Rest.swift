// Names of SwiftData that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreData

func _missing<T>(_ what: String = #function) -> T { fatalError("SwiftData: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("SwiftData: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension ModelContainer {
  public func configurationName(forStoreIdentifier: String) -> String? { _idle(); return nil }
  public func storeIdentifier(forConfigurationNamed: String) -> String? { _idle(); return nil }
}
extension PersistentModel {
  public func getValue<Value>(forKey: KeyPath<Self, Value?>) -> Value? { nil }
  public func setValue<Value>(forKey: KeyPath<Self, Value?>, to: Value?) {  }
  public func setValue<Value>(forKey: KeyPath<Self, Value>, to: Value) {  }
  public func setTransformableValue<Value>(forKey: KeyPath<Self, Value>, to: Value) {  }
}
extension PersistentIdentifier {
  public static func identifier<T>(for a: String, entityName: String, primaryKey: T) throws -> PersistentIdentifier { throw _unavailable() }
}
public protocol BackingData {
  associatedtype Model
  var metadata: Any { get }
  var persistentModelID: PersistentIdentifier? { get }
  func getTransformableValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value
  func getValue<Value>(forKey: KeyPath<Self.Model, Value>) -> Value
  func getValue<Value>(forKey: KeyPath<Self.Model, Value?>) -> Value?
  func setTransformableValue<Value>(forKey: KeyPath<Self.Model, Value>, to: Value)
  func setValue<Value>(forKey: KeyPath<Self.Model, Value>, to: Value)
  func setValue<Value>(forKey: KeyPath<Self.Model, Value?>, to: Value?)
}
extension BackingData {
  public var metadata: Any { () }
  public var persistentModelID: PersistentIdentifier? { nil }
  public func getValue<Value>(forKey: KeyPath<Self.Model, Value?>) -> Value? { nil }
  public func setTransformableValue<Value>(forKey: KeyPath<Self.Model, Value>, to: Value) {  }
  public func setValue<Value>(forKey: KeyPath<Self.Model, Value>, to: Value) {  }
  public func setValue<Value>(forKey: KeyPath<Self.Model, Value?>, to: Value?) {  }
}
extension Schema {
  public func save(to: URL) throws { throw _unavailable() }
  public static func load(from: URL) throws -> Schema { throw _unavailable() }
}
extension Schema { open class CompositeAttribute: NSObject, @unchecked Sendable {
  open var properties: [Schema.Attribute] = []
  public convenience init(name: String, originalName: String? = nil, options: [Schema.Attribute.Option], valueType: any Any.Type, defaultValue: Any? = nil, hashModifier: String? = nil) { self.init() }
} }
public protocol SchemaProperty: Decodable, Encodable, Hashable {
  var isAttribute: Bool { get }
  var isOptional: Bool { get }
  var isRelationship: Bool { get }
  var isTransient: Bool { get }
  var isUnique: Bool { get }
  var name: String { get }
  var originalName: String { get }
  var valueType: any Any.Type { get }
}
extension SchemaProperty {
  public var isAttribute: Bool { false }
  public var isOptional: Bool { false }
  public var isRelationship: Bool { false }
  public var isTransient: Bool { false }
  public var isUnique: Bool { false }
  public var name: String { "" }
  public var originalName: String { "" }
}
public protocol RelationshipCollection {
  associatedtype PersistentElement
}
extension Schema { open class Index: NSObject, @unchecked Sendable {
} }
extension Schema.Index { public enum CodingKeys: Sendable {
  case indices
} }
extension Schema.Index { public enum Types: Sendable {
} }
extension Schema { open class Unique: NSObject, @unchecked Sendable {
} }
extension Schema.Unique { public enum CodingKeys: Sendable {
  case constraints
} }
public struct HistoryDescriptor: @unchecked Sendable {
  public var fetchLimit: UInt64 = 0
  init() {}
}
open class DefaultStore: NSObject, @unchecked Sendable {
  open var name: String = ""
}
public struct DefaultSnapshot: @unchecked Sendable {
  init() {}
}
public protocol DataStore {
  var configuration: Self.Configuration { get }
  associatedtype Configuration
  var identifier: String { get }
  var schema: Schema { get }
  associatedtype Snapshot
  func erase() throws
  func initializeState(for a: EditingState)
  func cachedSnapshots(for a: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier : Self.Snapshot]
  func invalidateState(for a: EditingState)
}
extension DataStore {
  public var identifier: String { "" }
  public func erase() throws { throw _unavailable() }
  public func initializeState(for a: EditingState) {  }
  public func cachedSnapshots(for a: [PersistentIdentifier], editingState: EditingState) throws -> [PersistentIdentifier : Self.Snapshot] { throw _unavailable() }
  public func invalidateState(for a: EditingState) {  }
}
public protocol DataStoreConfiguration: Hashable {
  associatedtype Store
  var name: String { get }
  var schema: Schema? { get }
  func validate() throws
}
extension DataStoreConfiguration {
  public var name: String { "" }
  public var schema: Schema? { nil }
  public func validate() throws { throw _unavailable() }
}
public struct DataStoreFetchRequest: @unchecked Sendable {
  private var _editingState: EditingState?; public var editingState: EditingState { get { _editingState ?? EditingState() } set { _editingState = newValue } }
  init() {}
}
public struct DataStoreFetchResult: @unchecked Sendable {
  init() {}
}
public protocol DataStoreSnapshot: Decodable, Encodable, Sendable {
  var persistentIdentifier: PersistentIdentifier { get }
  func copy(persistentIdentifier: PersistentIdentifier, remappedIdentifiers: [PersistentIdentifier : PersistentIdentifier]?) -> Self
}
public struct DataStoreSaveChangesRequest: @unchecked Sendable {
  private var _editingState: EditingState?; public var editingState: EditingState { get { _editingState ?? EditingState() } set { _editingState = newValue } }
  init() {}
}
open class DataStoreSaveChangesResult: NSObject, @unchecked Sendable {
  open var historyToken: (any HistoryToken)? = nil
  open var remappedIdentifiers: [PersistentIdentifier : PersistentIdentifier] = [:]
  open var storeIdentifier: String = ""
}
public struct EditingState: @unchecked Sendable {
  public var author: String? = nil
  init() {}
}
public protocol DataStoreBatching: DataStore {
}
public struct DataStoreBatchDeleteRequest: @unchecked Sendable {
  private var _editingState: EditingState?; public var editingState: EditingState { get { _editingState ?? EditingState() } set { _editingState = newValue } }
  public var includeSubclasses: Bool = false
  init() {}
}
public protocol HistoryProviding {
  associatedtype HistoryType
  static var historyType: Self.HistoryType.Type { get }
}
public struct ModelDocument: @unchecked Sendable {
  init() {}
}
public enum HistoryChange: Sendable {
  case delete(any HistoryDelete)
  case insert(any HistoryInsert)
  case update(any HistoryUpdate)
  public var changedPersistentIdentifier: PersistentIdentifier { _missing() }
}
public protocol HistoryDelete {
  var changeIdentifier: Self.ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: Self.TransactionIdentifier { get }
  associatedtype ChangeIdentifier
  associatedtype Model
  associatedtype TransactionIdentifier
}
public protocol HistoryInsert {
  associatedtype ChangeIdentifier
  associatedtype Model
  associatedtype TransactionIdentifier
  var changeIdentifier: Self.ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: Self.TransactionIdentifier { get }
}
public protocol HistoryToken: Comparable, Decodable, Encodable, Hashable, Identifiable, Sendable {
  associatedtype TokenType
  var storeIdentifier: String { get }
  var tokenValue: Self.TokenType? { get }
}
extension HistoryToken {
  public var storeIdentifier: String { "" }
  public var tokenValue: Self.TokenType? { nil }
}
public protocol HistoryTransaction: Hashable, Identifiable, Sendable {
  associatedtype TokenType
  associatedtype TransactionIdentifier
  var author: String? { get }
  var changes: [HistoryChange] { get }
  var storeIdentifier: String { get }
  var timestamp: Date { get }
  var token: Self.TokenType { get }
  var transactionIdentifier: Self.TransactionIdentifier { get }
}
extension HistoryTransaction {
  public var author: String? { nil }
  public var changes: [HistoryChange] { [] }
  public var storeIdentifier: String { "" }
  public var timestamp: Date { Date(timeIntervalSince1970: 0) }
}
public protocol HistoryUpdate {
  associatedtype ChangeIdentifier
  associatedtype Model
  associatedtype TransactionIdentifier
  var changeIdentifier: Self.ChangeIdentifier { get }
  var changedPersistentIdentifier: PersistentIdentifier { get }
  var transactionIdentifier: Self.TransactionIdentifier { get }
  var updatedAttributes: [any PartialKeyPath<Self.Model> & Sendable] { get }
}
extension HistoryUpdate {
  public var updatedAttributes: [any PartialKeyPath<Self.Model> & Sendable] { [] }
}
public struct HistoryTombstone: @unchecked Sendable {
  init() {}
}
public struct DefaultHistoryInsert: Hashable, @unchecked Sendable {
  init() {}
}
public struct DefaultHistoryUpdate: Hashable, @unchecked Sendable {
  init() {}
}
public struct DefaultHistoryDelete: Hashable, @unchecked Sendable {
  init() {}
}
public struct DefaultHistoryToken: @unchecked Sendable {
  public var storeIdentifier: String = ""
  init() {}
}
public struct DefaultHistoryTransaction: @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public var processIdentifier: String = ""
  init() {}
}
open class ResultsObserver: NSObject, @unchecked Sendable {
}
open class HistoryObserver: NSObject, @unchecked Sendable {
  open var eventCounter: Int = 0
  open var observedModels: [any PersistentModel.Type] = []
  open var authors: Set<String> = []
}
public enum DataStoreSnapshotCodingKey: Sendable {
  case persistentIdentifier
  case modeledProperty(String)
}
extension SwiftDataError {
  public static let sortingPendingChangesWithIdentifiers = SwiftDataError(name: "sortingPendingChangesWithIdentifiers")
  public static let unsupportedKeyPath = SwiftDataError(name: "unsupportedKeyPath")
  public static let historyTokenExpired = SwiftDataError(name: "historyTokenExpired")
  public static let invalidTransactionFetchRequest = SwiftDataError(name: "invalidTransactionFetchRequest")
  public static let configurationFileNameTooLong = SwiftDataError(name: "configurationFileNameTooLong")
  public static let configurationSchemaNotFoundInContainerSchema = SwiftDataError(name: "configurationSchemaNotFoundInContainerSchema")
  public static let unknownDataStoreSchema = SwiftDataError(name: "unknownDataStoreSchema")
}
public enum DataStoreError: Swift.Error, Sendable {
  case invalidPredicate
  case preferInMemoryFilter
  case preferInMemorySort
  case unsupportedFeature
}
public struct ResultsSection: Equatable, @unchecked Sendable {
  init() {}
}
public struct SectionedResults: Equatable, @unchecked Sendable {
  init() {}
}
extension NSManagedObjectModel {
  /// Core Data's view of the models. Nil, because the two keep their data in different ways here.
  public static func makeManagedObjectModel(for types: [any PersistentModel.Type], mergedWith models: [NSManagedObjectModel] = []) -> NSManagedObjectModel? { nil }
}
