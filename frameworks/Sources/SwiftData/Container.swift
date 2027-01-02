@_exported import CoreLocation
import Foundation
import FoundationAdditions

public struct SwiftDataError: Error, Equatable, Hashable, LocalizedError, Sendable {
  let name: String
  public static let loadIssueModelContainer = Self(name: "loadIssueModelContainer"), unknownSchema = Self(name: "unknownSchema"), includePendingChangesWithBatchSize = Self(name: "includePendingChangesWithBatchSize")
  public static let modelValidationFailure = Self(name: "modelValidationFailure"), missingModelContext = Self(name: "missingModelContext"), backwardMigration = Self(name: "backwardMigration")
  public static let configurationFileNameContainsInvalidCharacters = Self(name: "configurationFileNameContainsInvalidCharacters"), duplicateConfiguration = Self(name: "duplicateConfiguration")
  public static let unsupportedPredicate = Self(name: "unsupportedPredicate"), unsupportedSortDescriptor = Self(name: "unsupportedSortDescriptor")
  public var errorDescription: String? { "SwiftDataError.\(name)" }
}

public struct ModelConfiguration: Identifiable, Hashable, Sendable {
  public struct GroupContainer: Hashable, Sendable { let id: String?; public static let automatic = Self(id: ""), none = Self(id: nil); public static func identifier(_ name: String) -> Self { Self(id: name) } }
  public struct CloudKitDatabase: Hashable, Sendable { let id: String?; public static let automatic = Self(id: ""), none = Self(id: nil); public static func `private`(_ name: String) -> Self { Self(id: name) } }
  public let name: String, url: URL, isStoredInMemoryOnly: Bool, allowsSave: Bool, groupAppContainerIdentifier: String?, cloudKitContainerIdentifier: String?
  public internal(set) var schema: Schema?
  public var id: String { url.path }
  public init(_ name: String? = nil, schema: Schema? = nil, isStoredInMemoryOnly: Bool = false, allowsSave: Bool = true, groupContainer: GroupContainer = .automatic, cloudKitDatabase: CloudKitDatabase = .automatic) {
    let group = groupContainer.id.flatMap { $0.isEmpty ? Self.entitled("com.apple.security.application-groups") : $0 }
    let folder = group.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0)?.appendingPathComponent("Library/Application Support", isDirectory: true) } ?? .applicationSupportDirectory
    self.name = name ?? "default"; self.schema = schema; self.isStoredInMemoryOnly = isStoredInMemoryOnly; self.allowsSave = allowsSave
    url = isStoredInMemoryOnly ? URL(fileURLWithPath: "/dev/null") : folder.appendingPathComponent(self.name + ".store"); groupAppContainerIdentifier = group; cloudKitContainerIdentifier = cloudKitDatabase.id.flatMap { $0.isEmpty ? Self.entitled("com.apple.developer.icloud-container-identifiers") : $0 }
  }
  /// The first of the containers or groups in the app's entitlements, which simbuild puts into the app.
  static func entitled(_ key: String, app: Bundle = .main) -> String? {
    (NSDictionary(contentsOf: app.bundleURL.appendingPathComponent("archived-expanded-entitlements.xcent"))?[key] as? [String])?.first
  }
  public init(isStoredInMemoryOnly: Bool) { self.init(String?.none, schema: nil, isStoredInMemoryOnly: isStoredInMemoryOnly, allowsSave: true) }
  public init(for type: any PersistentModel.Type, _ more: any PersistentModel.Type..., isStoredInMemoryOnly: Bool = false) { self.init(String?.none, schema: Schema([type] + more), isStoredInMemoryOnly: isStoredInMemoryOnly, allowsSave: true) }
  public init(_ name: String? = nil, schema: Schema? = nil, url: URL, allowsSave: Bool = true, cloudKitDatabase: CloudKitDatabase = .automatic) {
    self.name = name ?? url.deletingPathExtension().lastPathComponent; self.schema = schema; self.url = url; self.allowsSave = allowsSave
    isStoredInMemoryOnly = url.path == "/dev/null"; groupAppContainerIdentifier = nil; cloudKitContainerIdentifier = cloudKitDatabase.id.flatMap { $0.isEmpty ? Self.entitled("com.apple.developer.icloud-container-identifiers") : $0 }
  }
}

public protocol VersionedSchema: SendableMetatype { static var models: [any PersistentModel.Type] { get }; static var versionIdentifier: Schema.Version { get } }
public protocol SchemaMigrationPlan: SendableMetatype { static var schemas: [any VersionedSchema.Type] { get }; static var stages: [MigrationStage] { get } }
public enum MigrationStage: @unchecked Sendable {
  case lightweight(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type)
  case custom(fromVersion: any VersionedSchema.Type, toVersion: any VersionedSchema.Type, willMigrate: ((ModelContext) throws -> Void)?, didMigrate: ((ModelContext) throws -> Void)?)
  var versions: (from: any VersionedSchema.Type, to: any VersionedSchema.Type) { switch self { case .lightweight(let a, let b), .custom(let a, let b, _, _): (a, b) } }
}

public final class ModelContainer: @unchecked Sendable, Equatable {
  public let schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)?
  public private(set) var configurations: Set<ModelConfiguration>
  private let stores: [String: (store: Store, allowsSave: Bool)]
  @MainActor public private(set) lazy var mainContext: ModelContext = { let context = ModelContext(self); context.followsMain = true; context.autosaveEnabled = true; return context }()

  private init(_ schema: Schema, stores: [String: (store: Store, allowsSave: Bool)]) { self.schema = schema; migrationPlan = nil; configurations = []; self.stores = stores }
  public init(for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: [ModelConfiguration]) throws {
    let configurations = configurations.isEmpty ? [ModelConfiguration()] : configurations
    var stores: [String: (store: Store, allowsSave: Bool)] = [:]
    for configuration in configurations {
      let store = try Store.at(configuration.isStoredInMemoryOnly ? nil : configuration.url)
      for entity in configuration.schema?.models ?? schema.models where stores[entity.name] == nil { stores[entity.name] = (store, configuration.allowsSave) }
    }
    self.schema = schema; self.migrationPlan = migrationPlan; self.configurations = Set(configurations); self.stores = stores
    for store in Set(stores.values.map { ObjectIdentifier($0.store) }).compactMap({ id in stores.values.first { ObjectIdentifier($0.store) == id }?.store }) {
      if let migrationPlan { try Self.migrate(store, migrationPlan, to: schema) }
      try store.transaction { for entity in schema.models where stores[entity.name]?.store === store { try store.prepare(entity) }; try store.prepareHistory() }
      try store.setMetadata("version", schema.version.description)
      // Core Data reads these to say which models a store fits.
      let hashes = Dictionary(uniqueKeysWithValues: schema.models.filter { stores[$0.name]?.store === store }.map { ($0.name, $0.versionHash) })
      try store.setMetadata("hashes", String(decoding: JSONEncoder().encode(hashes), as: UTF8.self))
    }
  }
  public convenience init(for schema: Schema, migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws { try self.init(for: schema, migrationPlan: migrationPlan, configurations: configurations as [ModelConfiguration]) }
  public convenience init(for types: any PersistentModel.Type..., migrationPlan: (any SchemaMigrationPlan.Type)? = nil, configurations: ModelConfiguration...) throws { try self.init(for: Schema(types, version: Schema.Version(1, 0, 0)), migrationPlan: migrationPlan, configurations: configurations as [ModelConfiguration]) }
  public static func == (a: ModelContainer, b: ModelContainer) -> Bool { a === b }

  private static func migrate(_ store: Store, _ plan: any SchemaMigrationPlan.Type, to schema: Schema) throws {
    guard var version = store.metadata("version") else { return }
    guard let last = plan.schemas.last, version != last.versionIdentifier.description else { return }
    // A store from before there was a plan has the default version, and counts as the first one.
    if !plan.schemas.contains(where: { $0.versionIdentifier.description == version }), let first = plan.schemas.first { version = first.versionIdentifier.description }
    func container(_ version: any VersionedSchema.Type) throws -> ModelContainer {
      let schema = Schema(versionedSchema: version)
      try store.transaction { for entity in schema.models { try store.prepare(entity) } }
      return ModelContainer(schema, stores: Dictionary(uniqueKeysWithValues: schema.models.map { ($0.name, (store, true)) }))
    }
    while let stage = plan.stages.first(where: { $0.versions.from.versionIdentifier.description == version }) {
      let (from, to) = stage.versions
      if case .custom(_, _, let willMigrate, let didMigrate) = stage {
        if let willMigrate { let context = ModelContext(try container(from)); try willMigrate(context); try context.save() }
        let context = ModelContext(try container(to)); try didMigrate?(context); try context.save()
      } else { _ = try container(to) }
      version = to.versionIdentifier.description; try store.setMetadata("version", version)
    }
  }

  /// A model and those that inherit from it, each of which has a table with all its properties
  func family(_ type: any PersistentModel.Type) -> [EntityInfo] { let mine = EntityInfo.of(type), all = schema.models.filter { $0 === mine || $0.isA(type) }; return all.isEmpty ? [mine] : all }
  func store(_ entity: String) -> Store {
    guard let store = stores[entity]?.store else { fatalError("\(entity) is not in the schema of this ModelContainer, which has \(schema.models.map(\.name).joined(separator: ", ")).") }
    return store
  }
  func allowsSave(_ entity: String) -> Bool { stores[entity]?.allowsSave ?? false }
  var allStores: [Store] { stores.values.reduce(into: []) { list, item in if !list.contains(where: { $0 === item.store }) { list.append(item.store) } } }

  public func deleteAllData() {
    do { try removeEverything() } catch { print("SwiftData could not delete everything: \(error)") }
  }
  private func removeEverything() throws {
    for entity in schema.models {
      let store = store(entity.name), keys = try store.rows(entity).map(\.key)
      try store.run("DELETE FROM \(Store.quoted(entity.name))")
      store.announce(Set(keys.map { PersistentIdentifier(storeIdentifier: store.identifier, entityName: entity.name, key: $0) }), from: nil)
    }
  }
  public func erase() throws { try removeEverything() }
}
