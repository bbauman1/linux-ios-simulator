// What SwiftUI gets when a file imports both it and CoreData.
@_exported import _CoreData_Combine
import Foundation
public import SwiftUI  // not exported, so that files without SwiftUI don't see its names

private struct ContextKey: EnvironmentKey {
  /// Views without a context above them get one without a store, as on iOS.
  nonisolated(unsafe) static let defaultValue = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
}
extension EnvironmentValues { public var managedObjectContext: NSManagedObjectContext { get { self[ContextKey.self] } set { self[ContextKey.self] = newValue } } }

/// What to fetch, which a view can change later
private struct Wish<Result: NSFetchRequestResult> {
  var request: NSFetchRequest<Result>?, entity: NSEntityDescription?, predicate: NSPredicate?, sort: [NSSortDescriptor] = [], typedSort: [SortDescriptor<Result>] = []
  /// Two wishes with the same text ask for the same.
  var text: String { "\(request.map { "\(ObjectIdentifier(type(of: $0))) \($0)" } ?? "")|\(entity?.name ?? "")|\(predicate?.predicateFormat ?? "")|\(sort.map { "\($0.key ?? "\($0.keyPath as Any)") \($0.ascending)" })|\(typedSort)" }
}
/// Fetches when a view asks after a change, and tells the view about changes.
private final class Results<Result: NSFetchRequestResult>: ObservableObject {
  let objectWillChange = ObservableObjectPublisher()
  var items: [Result] = [], first = "", wish: Wish<Result>?, context: NSManagedObjectContext?, isOld = true, animation: Animation?
  private var observer: (any NSObjectProtocol)?
  deinit { observer.map(NotificationCenter.default.removeObserver) }

  func update(_ new: Wish<Result>, _ context: NSManagedObjectContext, _ animation: Animation?) {
    self.animation = animation
    let text = new.text
    if wish == nil || text != first { wish = new; first = text; isOld = true }  // the view above asks for something else
    if context !== self.context {
      self.context = context; isOld = true; observer.map(NotificationCenter.default.removeObserver)
      observer = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: context, queue: nil) { [weak self] _ in self?.change {} }
    }
  }
  func change(_ work: () -> Void) {
    isOld = true; work()
    if let animation { withAnimation(animation) { objectWillChange.send() } } else { objectWillChange.send() }
  }
  func fetched() -> [Result] {
    guard isOld, let wish, let context else { return items }
    isOld = false
    guard context.persistentStoreCoordinator != nil || context.parent != nil else { items = []; return items }
    let request: NSFetchRequest<Result>
    if let given = wish.request { request = given.copy() as! NSFetchRequest<Result> } else {
      request = NSFetchRequest<Result>()
      request.entity = wish.entity ?? (Result.self as? NSManagedObject.Type)?.entity()
    }
    request.predicate = wish.predicate; if !wish.sort.isEmpty || wish.request == nil { request.sortDescriptors = wish.sort }
    do { items = try context.fetch(request) } catch { print("CoreData: a fetch for a view failed: \(error)"); items = [] }
    if !wish.typedSort.isEmpty { items.sort(using: wish.typedSort) }
    return items
  }
  var sort: [NSSortDescriptor] { get { wish?.sort ?? [] } set { change { wish?.sort = newValue; wish?.typedSort = [] } } }
  var typedSort: [SortDescriptor<Result>] { get { wish?.typedSort ?? [] } set { change { wish?.typedSort = newValue; wish?.sort = [] } } }
  var predicate: NSPredicate? { get { wish?.predicate } set { change { wish?.predicate = newValue } } }
}

public struct FetchedResults<Result: NSFetchRequestResult>: RandomAccessCollection {
  fileprivate let results: Results<Result>, items: [Result]
  public var startIndex: Int { 0 }
  public var endIndex: Int { items.count }
  public subscript(position: Int) -> Result { items[position] }
  public var nsPredicate: NSPredicate? { get { results.predicate } nonmutating set { results.predicate = newValue } }
  public var nsSortDescriptors: [NSSortDescriptor] { get { results.sort } nonmutating set { results.sort = newValue } }
  public var sortDescriptors: [SortDescriptor<Result>] { get { results.typedSort } nonmutating set { results.typedSort = newValue } }
}
@MainActor @propertyWrapper @preconcurrency
public struct FetchRequest<Result: NSFetchRequestResult>: DynamicProperty {
  public struct Configuration {
    fileprivate let results: Results<Result>
    public var nsPredicate: NSPredicate? { get { results.predicate } nonmutating set { results.predicate = newValue } }
    public var nsSortDescriptors: [NSSortDescriptor] { get { results.sort } nonmutating set { results.sort = newValue } }
    public var sortDescriptors: [SortDescriptor<Result>] { get { results.typedSort } nonmutating set { results.typedSort = newValue } }
  }
  @Environment(\.managedObjectContext) private var context
  @StateObject private var results = Results<Result>()
  private let wish: Wish<Result>, animation: Animation?
  private var current: Results<Result> { let kept = results; kept.update(wish, context, animation); return kept }
  public mutating func update() { _ = current }
  public var wrappedValue: FetchedResults<Result> { let kept = current; return FetchedResults(results: kept, items: kept.fetched()) }
  public var projectedValue: Binding<Configuration> { let kept = current; return Binding(get: { Configuration(results: kept) }, set: { _ in }) }

  private init(_ wish: Wish<Result>, _ animation: Animation?) { self.wish = wish; self.animation = animation }
  public init(entity: NSEntityDescription, sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { self.init(Wish(entity: entity, predicate: predicate, sort: sortDescriptors), animation) }
  public init(fetchRequest: NSFetchRequest<Result>, animation: Animation? = nil) { self.init(Wish(request: fetchRequest, predicate: fetchRequest.predicate, sort: fetchRequest.sortDescriptors ?? []), animation) }
  public init(fetchRequest: NSFetchRequest<Result>, transaction: Transaction) { self.init(fetchRequest: fetchRequest, animation: transaction.animation) }
}
extension FetchRequest where Result: NSManagedObject {
  @_disfavoredOverload public init(sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { self.init(Wish(predicate: predicate, sort: sortDescriptors), animation) }
  public init(sortDescriptors: [SortDescriptor<Result>], predicate: NSPredicate? = nil, animation: Animation? = nil) { self.init(Wish(predicate: predicate, typedSort: sortDescriptors), animation) }
}

public struct SectionedFetchResults<SectionIdentifier: Hashable, Result: NSFetchRequestResult>: RandomAccessCollection {
  public struct Section: Identifiable, RandomAccessCollection {
    public let id: SectionIdentifier
    fileprivate var items: [Result]
    public var startIndex: Int { 0 }
    public var endIndex: Int { items.count }
    public subscript(position: Int) -> Result { items[position] }
  }
  fileprivate let results: Results<Result>, sections: [Section], path: Path
  fileprivate final class Path { var value: KeyPath<Result, SectionIdentifier>; init(_ value: KeyPath<Result, SectionIdentifier>) { self.value = value } }
  public var startIndex: Int { 0 }
  public var endIndex: Int { sections.count }
  public subscript(position: Int) -> Section { sections[position] }
  public var sectionIdentifier: KeyPath<Result, SectionIdentifier> { get { path.value } nonmutating set { results.change { path.value = newValue } } }
  public var nsPredicate: NSPredicate? { get { results.predicate } nonmutating set { results.predicate = newValue } }
  public var nsSortDescriptors: [NSSortDescriptor] { get { results.sort } nonmutating set { results.sort = newValue } }
  public var sortDescriptors: [SortDescriptor<Result>] { get { results.typedSort } nonmutating set { results.typedSort = newValue } }
}
@MainActor @propertyWrapper @preconcurrency
public struct SectionedFetchRequest<SectionIdentifier: Hashable, Result: NSFetchRequestResult>: DynamicProperty {
  public typealias Results = SectionedFetchResults<SectionIdentifier, Result>
  public struct Configuration {
    fileprivate let all: Results
    public var sectionIdentifier: KeyPath<Result, SectionIdentifier> { get { all.sectionIdentifier } nonmutating set { all.sectionIdentifier = newValue } }
    public var nsPredicate: NSPredicate? { get { all.nsPredicate } nonmutating set { all.nsPredicate = newValue } }
    public var nsSortDescriptors: [NSSortDescriptor] { get { all.nsSortDescriptors } nonmutating set { all.nsSortDescriptors = newValue } }
    public var sortDescriptors: [SortDescriptor<Result>] { get { all.sortDescriptors } nonmutating set { all.sortDescriptors = newValue } }
  }
  @Environment(\.managedObjectContext) private var context
  @StateObject private var results = _CoreData_SwiftUI.Results<Result>()
  @State private var path: Results.Path
  private let wish: Wish<Result>, animation: Animation?
  public mutating func update() { results.update(wish, context, animation) }
  public var wrappedValue: Results {
    let kept = results; kept.update(wish, context, animation)
    var sections: [Results.Section] = []
    // As in Core Data, a section ends where the next object has another identifier.
    for item in kept.fetched() { let id = item[keyPath: path.value]; if sections.last?.id == id { sections[sections.count - 1].items.append(item) } else { sections.append(.init(id: id, items: [item])) } }
    return Results(results: kept, sections: sections, path: path)
  }
  public var projectedValue: Binding<Configuration> { let all = wrappedValue; return Binding(get: { Configuration(all: all) }, set: { _ in }) }

  private init(_ wish: Wish<Result>, _ path: KeyPath<Result, SectionIdentifier>, _ animation: Animation?) { self.wish = wish; self.animation = animation; _path = State(initialValue: .init(path)) }
  public init(entity: NSEntityDescription, sectionIdentifier: KeyPath<Result, SectionIdentifier>, sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { self.init(Wish(entity: entity, predicate: predicate, sort: sortDescriptors), sectionIdentifier, animation) }
  public init(fetchRequest: NSFetchRequest<Result>, sectionIdentifier: KeyPath<Result, SectionIdentifier>, animation: Animation? = nil) { self.init(Wish(request: fetchRequest, predicate: fetchRequest.predicate, sort: fetchRequest.sortDescriptors ?? []), sectionIdentifier, animation) }
  public init(fetchRequest: NSFetchRequest<Result>, sectionIdentifier: KeyPath<Result, SectionIdentifier>, transaction: Transaction) { self.init(fetchRequest: fetchRequest, sectionIdentifier: sectionIdentifier, animation: transaction.animation) }
}
extension SectionedFetchRequest where Result: NSManagedObject {
  @_disfavoredOverload public init(sectionIdentifier: KeyPath<Result, SectionIdentifier>, sortDescriptors: [NSSortDescriptor], predicate: NSPredicate? = nil, animation: Animation? = nil) { self.init(Wish(predicate: predicate, sort: sortDescriptors), sectionIdentifier, animation) }
  public init(sectionIdentifier: KeyPath<Result, SectionIdentifier>, sortDescriptors: [SortDescriptor<Result>], predicate: NSPredicate? = nil, animation: Animation? = nil) { self.init(Wish(predicate: predicate, typedSort: sortDescriptors), sectionIdentifier, animation) }
}
