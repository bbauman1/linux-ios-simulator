// What SwiftUI gets when a file imports both it and SwiftData.
import FoundationAdditions
@_exported import SwiftData
// Not exported: files that use SwiftData alone see this module too, and SwiftUI has a Transaction like StoreKit's.
public import SwiftUI

private struct ModelContextKey: EnvironmentKey { nonisolated(unsafe) static var defaultValue: ModelContext { fallback }
  /// Views without a container above them read from an empty store, and what they insert is gone at the end.
  nonisolated(unsafe) private static let fallback: ModelContext = { do { return ModelContext(try ModelContainer(for: Schema([]), configurations: ModelConfiguration(isStoredInMemoryOnly: true))) } catch { fatalError("\(error)") } }()
}
extension EnvironmentValues {
  public var modelContext: ModelContext { get { self[ModelContextKey.self] } set { self[ModelContextKey.self] = newValue } }
}

/// Keeps the container of a `.modelContainer(for:)` for as long as its view.
@MainActor private final class Holder {
  var container: ModelContainer?
  func get(_ types: [any PersistentModel.Type], _ inMemory: Bool, _ autosaves: Bool, _ undoes: Bool, _ done: (Result<ModelContainer, any Error>) -> Void) -> ModelContainer {
    if let container { return container }
    do {
      let made = try ModelContainer(for: Schema(types), configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory))
      made.mainContext.autosaveEnabled = autosaves
      container = made; done(.success(made)); return made
    } catch { done(.failure(error)); fatalError("SwiftData could not open its store: \(error)") }
  }
}
private struct ContainerView<Content: View>: View {
  let content: Content, types: [any PersistentModel.Type], inMemory: Bool, autosaves: Bool, undoes: Bool, done: (Result<ModelContainer, any Error>) -> Void
  @State private var holder = Holder()
  var body: some View {
    let context = holder.get(types, inMemory, autosaves, undoes, done).mainContext
    content.environment(\.modelContext, context).modifier(Undoing(context: undoes ? context : nil))
  }
}
/// Gives the context the undo manager of the window, so that the app's undo buttons and Command Z reach its changes.
private struct Undoing: ViewModifier {
  let context: ModelContext?
  @Environment(\.undoManager) private var undoManager
  func body(content: Content) -> some View {
    if let context, let undoManager, context.undoManager !== undoManager { context.undoManager = undoManager }
    return content
  }
}
extension View {
  public func modelContext(_ modelContext: ModelContext) -> some View { environment(\.modelContext, modelContext) }
  @MainActor public func modelContainer(_ container: ModelContainer) -> some View { environment(\.modelContext, container.mainContext) }
  @MainActor public func modelContainer(for modelType: any PersistentModel.Type, inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some View {
    modelContainer(for: [modelType], inMemory: inMemory, isAutosaveEnabled: isAutosaveEnabled, isUndoEnabled: isUndoEnabled, onSetup: onSetup)
  }
  @MainActor public func modelContainer(for modelTypes: [any PersistentModel.Type], inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some View {
    ContainerView(content: self, types: modelTypes, inMemory: inMemory, autosaves: isAutosaveEnabled, undoes: isUndoEnabled, done: onSetup)
  }
}
extension Scene {
  public func modelContext(_ modelContext: ModelContext) -> some Scene { environment(\.modelContext, modelContext) }
  @MainActor public func modelContainer(_ container: ModelContainer) -> some Scene { environment(\.modelContext, container.mainContext) }
  @MainActor public func modelContainer(for modelType: any PersistentModel.Type, inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some Scene {
    modelContainer(for: [modelType], inMemory: inMemory, isAutosaveEnabled: isAutosaveEnabled, isUndoEnabled: isUndoEnabled, onSetup: onSetup)
  }
  @MainActor public func modelContainer(for modelTypes: [any PersistentModel.Type], inMemory: Bool = false, isAutosaveEnabled: Bool = true, isUndoEnabled: Bool = false, onSetup: @escaping (Result<ModelContainer, any Error>) -> Void = { _ in }) -> some Scene {
    // Scenes are values that may be made again, so the containers stay in a list.
    let key = modelTypes.map { String(reflecting: $0) }.joined(separator: ",") + "\(inMemory)", holder = SceneContainers.all[key] ?? Holder(); SceneContainers.all[key] = holder
    let context = holder.get(modelTypes, inMemory, isAutosaveEnabled, isUndoEnabled, onSetup).mainContext
    return environment(\.modelContext, context)._windowModifier(Undoing(context: isUndoEnabled ? context : nil))
  }
}
@MainActor private enum SceneContainers { static var all: [String: Holder] = [:] }

/// The Result.Element lets Swift work out Element for a bare `@Query var items: [Item]`.
@MainActor @propertyWrapper @preconcurrency
public struct Query<Element: PersistentModel, Result: Collection>: DynamicProperty where Result.Element == Element {
  @MainActor private final class Results { var items: [Element] = [], error: (any Error)?, seen: (context: ObjectIdentifier, change: Int, descriptor: String)? }
  @Environment(\.modelContext) public var modelContext
  @State private var results = Results()
  private let descriptor: FetchDescriptor<Element>, key: String

  private func current() -> Results {
    let context = modelContext, change = context._changes.value
    if let seen = results.seen, seen == (ObjectIdentifier(context), change, key) { return results }
    results.seen = (ObjectIdentifier(context), change, key)
    guard context.container.schema.entity(for: Element.self) != nil else { results.items = []; results.error = SwiftDataError.unknownSchema; return results }
    do { results.items = try context.fetch(descriptor); results.error = nil } catch { results.error = error }
    return results
  }
  public var fetchError: (any Error)? { current().error }
  public var wrappedValue: Result { current().items as! Result }

  /// In the type itself, not in the extension below, so that a memberwise initializer finds it: `@Query var items: [Item]` needs no argument there.
  public init() { self.init(FetchDescriptor<Element>()) }
  init(_ descriptor: FetchDescriptor<Element>) {
    self.descriptor = descriptor
    key = "\(descriptor.predicate.map { outline($0.expression) } ?? "")|\(descriptor.sortBy)|\(descriptor.fetchLimit ?? -1)|\(descriptor.fetchOffset ?? 0)"
  }
}
/// What a predicate asks, as text. Its own description ends the app when it contains an expression that Foundation doesn't know.
private func outline(_ value: Any) -> String {
  if value is PredicateExpressions.VariableID { return "v" }  // new each time
  let parts = Mirror(reflecting: value).children
  return parts.isEmpty ? "\(value)" : "\(type(of: value))(\(parts.map { outline($0.value) }.joined(separator: ",")))"
}
extension Query where Result == [Element] {
  public init(_ descriptor: FetchDescriptor<Element>, animation: Animation? = nil) { self.init(descriptor) }
  public init(_ descriptor: FetchDescriptor<Element>, transaction: Transaction) { self.init(descriptor) }
  public init(filter: Predicate<Element>? = nil, sort descriptors: [SortDescriptor<Element>] = [], animation: Animation? = nil) { self.init(FetchDescriptor(predicate: filter, sortBy: descriptors)) }
  public init(filter: Predicate<Element>? = nil, sort descriptors: [SortDescriptor<Element>] = [], transaction: Transaction) { self.init(FetchDescriptor(predicate: filter, sortBy: descriptors)) }
  public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort keyPath: KeyPath<Element, Value> & Sendable, order: SortOrder = .forward, animation: Animation? = nil) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(keyPath, order: order)])) }
  public init<Value: Comparable>(filter: Predicate<Element>? = nil, sort keyPath: KeyPath<Element, Value?> & Sendable, order: SortOrder = .forward, animation: Animation? = nil) { self.init(FetchDescriptor(predicate: filter, sortBy: [SortDescriptor(keyPath, order: order)])) }
}

// MARK: - Documents

/// The kind of document that a group with models has: a folder with their store in it.
public enum _ModelDocument {
  /// Opens the store of a document. The view that shows it keeps the container.
  @MainActor static func container(_ url: URL, _ schema: Schema, _ plan: (any SchemaMigrationPlan.Type)?, allowsSave: Bool) throws -> ModelContainer {
    try ModelContainer(for: schema, migrationPlan: plan, configurations: ModelConfiguration(schema: schema, url: url.appendingPathComponent("StoreContent/persistentStore"), allowsSave: allowsSave))
  }
  @MainActor static func create(_ url: URL, _ schema: Schema, _ plan: (any SchemaMigrationPlan.Type)?, _ prepare: (ModelContext) -> Void) throws {
    try FileManager.default.createDirectory(at: url.appendingPathComponent("StoreContent"), withIntermediateDirectories: true)
    let context = try container(url, schema, plan, allowsSave: true).mainContext
    prepare(context)
    try context.save()
  }
}
public struct _ModelDocumentView<Content: View>: View {
  let container: ModelContainer, content: () -> Content
  public var body: some View { content().modelContainer(container).onDisappear { if container.mainContext.hasChanges { try? container.mainContext.save() } } }
}
extension DocumentGroup {
  private init<Shown: View>(_ type: UTType, _ schema: @escaping @MainActor () -> Schema, _ plan: (any SchemaMigrationPlan.Type)?, prepare: ((ModelContext) -> Void)?, _ content: @escaping () -> Shown) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(_types: [type], create: prepare.map { prepare in { try _ModelDocument.create($0, schema(), plan, prepare) } }, open: { _ModelDocumentView(container: try _ModelDocument.container($0, schema(), plan, allowsSave: prepare != nil), content: content) })
  }
  /// Documents with models of a type. The content type should be a package, because each document is a folder.
  public init<Shown: View>(editing modelType: any PersistentModel.Type, contentType: UTType, @ViewBuilder editor: @escaping () -> Shown, prepareDocument: @escaping (ModelContext) -> Void = { _ in }) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(contentType, { Schema([modelType]) }, nil, prepare: prepareDocument, editor)
  }
  public init<Shown: View>(editing modelTypes: [any PersistentModel.Type], contentType: UTType, @ViewBuilder editor: @escaping () -> Shown, prepareDocument: @escaping (ModelContext) -> Void = { _ in }) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(contentType, { Schema(modelTypes) }, nil, prepare: prepareDocument, editor)
  }
  public init<Shown: View>(editing contentType: UTType, migrationPlan: any SchemaMigrationPlan.Type, @ViewBuilder editor: @escaping () -> Shown, prepareDocument: @escaping (ModelContext) -> Void = { _ in }) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(contentType, { migrationPlan.schemas.last.map { Schema(versionedSchema: $0) } ?? Schema([any PersistentModel.Type]()) }, migrationPlan, prepare: prepareDocument, editor)
  }
  public init<Shown: View>(viewing modelType: any PersistentModel.Type, contentType: UTType, @ViewBuilder viewer: @escaping () -> Shown) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(contentType, { Schema([modelType]) }, nil, prepare: nil, viewer)
  }
  public init<Shown: View>(viewing modelTypes: [any PersistentModel.Type], contentType: UTType, @ViewBuilder viewer: @escaping () -> Shown) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(contentType, { Schema(modelTypes) }, nil, prepare: nil, viewer)
  }
  public init<Shown: View>(viewing contentType: UTType, migrationPlan: any SchemaMigrationPlan.Type, @ViewBuilder viewer: @escaping () -> Shown) where Document == _ModelDocument, Content == _ModelDocumentView<Shown> {
    self.init(contentType, { migrationPlan.schemas.last.map { Schema(versionedSchema: $0) } ?? Schema([any PersistentModel.Type]()) }, migrationPlan, prepare: nil, viewer)
  }
}
