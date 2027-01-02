import Foundation
#if canImport(FoundationAdditions)
@_exported import FoundationAdditions
#endif

open class NSPersistentStoreDescription: NSObject, NSCopying, @unchecked Sendable {
  open var type = NSSQLiteStoreType, configuration: String?, url: URL?, isReadOnly = false, timeout: TimeInterval = 240, shouldAddStoreAsynchronously = false
  public private(set) var options: [String: NSObject] = [:], sqlitePragmas: [String: NSObject] = [:]
  open var shouldMigrateStoreAutomatically: Bool { get { on(NSMigratePersistentStoresAutomaticallyOption) } set { setOption(NSNumber(value: newValue), forKey: NSMigratePersistentStoresAutomaticallyOption) } }
  open var shouldInferMappingModelAutomatically: Bool { get { on(NSInferMappingModelAutomaticallyOption) } set { setOption(NSNumber(value: newValue), forKey: NSInferMappingModelAutomaticallyOption) } }
  /// Kept for the app. Nothing goes to iCloud.
  open var cloudKitContainerOptions: NSPersistentCloudKitContainerOptions?
  public override init() { super.init(); shouldMigrateStoreAutomatically = true; shouldInferMappingModelAutomatically = true }
  public convenience init(url: URL) { self.init(); self.url = url }
  private func on(_ key: String) -> Bool { (options[key] as? NSNumber)?.boolValue ?? false }
  open func setOption(_ option: NSObject?, forKey key: String) { options[key] = option }
  open func setValue(_ value: NSObject?, forPragmaNamed name: String) { sqlitePragmas[name] = value }
  var allOptions: [AnyHashable: Any] { var all: [AnyHashable: Any] = [:]; for (key, value) in options { all[key] = value }; if isReadOnly { all[NSReadOnlyPersistentStoreOption] = NSNumber(value: true) }; return all }
  open func copy(with zone: NSZone? = nil) -> Any { let new = NSPersistentStoreDescription(); new.type = type; new.configuration = configuration; new.url = url; new.isReadOnly = isReadOnly; new.shouldAddStoreAsynchronously = shouldAddStoreAsynchronously; new.options = options; return new }
}
open class NSPersistentCloudKitContainerOptions: NSObject, @unchecked Sendable { public let containerIdentifier: String; public init(containerIdentifier: String) { self.containerIdentifier = containerIdentifier } }

open class NSPersistentContainer: NSObject, @unchecked Sendable {
  public let name: String, managedObjectModel: NSManagedObjectModel, persistentStoreCoordinator: NSPersistentStoreCoordinator
  open var persistentStoreDescriptions: [NSPersistentStoreDescription]
  public private(set) lazy var viewContext: NSManagedObjectContext = { let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType); context.persistentStoreCoordinator = persistentStoreCoordinator; context.name = "viewContext"; return context }()
  open class func defaultDirectoryURL() -> URL {
    let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]; try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); return folder
  }
  public convenience init(name: String) {
    let bundles = [Bundle.main] + Bundle.allBundles
    let model = bundles.lazy.compactMap { bundle in ["momd", "mom"].lazy.compactMap { bundle.url(forResource: name, withExtension: $0) }.first }.first.flatMap(NSManagedObjectModel.init(contentsOf:))
    if model == nil { FileHandle.standardError.write(Data("CoreData: error: Failed to load model named \(name)\n".utf8)) }
    self.init(name: name, managedObjectModel: model ?? NSManagedObjectModel())
  }
  public init(name: String, managedObjectModel model: NSManagedObjectModel) {
    self.name = name; managedObjectModel = model; persistentStoreCoordinator = NSPersistentStoreCoordinator(managedObjectModel: model)
    persistentStoreDescriptions = [NSPersistentStoreDescription(url: Self.defaultDirectoryURL().appendingPathComponent(name + ".sqlite"))]
    super.init()
  }
  open func loadPersistentStores(completionHandler block: @escaping (NSPersistentStoreDescription, (any Error)?) -> Void) {
    for description in persistentStoreDescriptions {
      if self is NSPersistentCloudKitContainer, description.options[NSPersistentHistoryTrackingKey] == nil { description.setOption(NSNumber(value: true), forKey: NSPersistentHistoryTrackingKey) }  // iCloud needs it
      if let url = description.url, description.type != NSInMemoryStoreType, url.path != "/dev/null" { try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true) }
      persistentStoreCoordinator.addPersistentStore(with: description, completionHandler: block)
    }
  }
  open func newBackgroundContext() -> NSManagedObjectContext { let context = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType); context.persistentStoreCoordinator = persistentStoreCoordinator; return context }
  open func performBackgroundTask(_ block: @escaping (NSManagedObjectContext) -> Void) { let context = newBackgroundContext(); context.perform { block(context) } }
  public func performBackgroundTask<T>(_ block: @escaping (NSManagedObjectContext) throws -> T) async rethrows -> T { let context = newBackgroundContext(); return try await context.perform { try block(context) } }
}
/// Works like its parent class. Nothing goes to iCloud.
open class NSPersistentCloudKitContainer: NSPersistentContainer, @unchecked Sendable {
  open func initializeCloudKitSchema(options: NSPersistentCloudKitContainerSchemaInitializationOptions = []) throws {}
  public enum EventType: Int, Sendable { case setup, `import`, export }
  /// One exchange with iCloud. None ever happens here, so the notification is never posted.
  open class Event: NSObject, @unchecked Sendable {
    public let identifier = UUID(), storeIdentifier = "", type = EventType.setup, startDate = Date(), endDate: Date? = nil, succeeded = false, error: (any Error)? = nil
  }
  public static let eventChangedNotification = Notification.Name("NSPersistentCloudKitContainerEventChangedNotification")
  public static let eventNotificationUserInfoKey = "NSPersistentCloudKitContainerEventNotificationUserInfoKey"
}

// MARK: Results that follow changes
#if !SIM_OBJC_RUNTIME  // Otherwise compiler/overlay/CoreDataRequests.h has these.
public protocol NSFetchedResultsSectionInfo { var name: String { get }; var indexTitle: String? { get }; var numberOfObjects: Int { get }; var objects: [Any]? { get } }
public enum NSFetchedResultsChangeType: UInt, Sendable { case insert = 1, delete, move, update }
public protocol NSFetchedResultsControllerDelegate: AnyObject {
  func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>)
  func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>)
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange anObject: Any, at indexPath: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?)
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange sectionInfo: any NSFetchedResultsSectionInfo, atSectionIndex sectionIndex: Int, for type: NSFetchedResultsChangeType)
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, sectionIndexTitleForSectionName sectionName: String) -> String?
  /// Also comes after the first fetch.
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith snapshot: NSDiffableDataSourceSnapshotReference)
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith diff: CollectionDifference<NSManagedObjectID>)
}
extension NSFetchedResultsControllerDelegate {
  public func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) {}
  public func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) {}
  public func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange anObject: Any, at indexPath: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?) {}
  public func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange sectionInfo: any NSFetchedResultsSectionInfo, atSectionIndex sectionIndex: Int, for type: NSFetchedResultsChangeType) {}
  public func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, sectionIndexTitleForSectionName sectionName: String) -> String? { sectionName.first.map { String($0).uppercased() } }
  public func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith diff: CollectionDifference<NSManagedObjectID>) {}
  public func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith snapshot: NSDiffableDataSourceSnapshotReference) {}
}
#endif
final class Section: NSObject, NSFetchedResultsSectionInfo {
  let name: String; var items: [NSManagedObject]
  init(name: String, items: [NSManagedObject]) { self.name = name; self.items = items }
  /// Asks the controller, whose method an app can override
  var title: ((String) -> String?)?
  var indexTitle: String? { title.map { $0(name) } ?? name.first.map { String($0).uppercased() } }; var numberOfObjects: Int { items.count }; var objects: [Any]? { items }
}
/// What controllers of different types share, since delegates get one of the general type.
final class Results {
  let request: _NSFetchRequestBase, context: NSManagedObjectContext, path: String?
  var sections: [Section]? { didSet { for s in sections ?? [] { s.title = title } } }
  var observer: (any NSObjectProtocol)?, title: ((String) -> String?)?
  weak var delegate: (any NSFetchedResultsControllerDelegate)?
#if SIM_OBJC_RUNTIME
  weak var kept: NSFetchedResultsController<any NSFetchRequestResult>?
  var controller: NSFetchedResultsController<any NSFetchRequestResult> { kept! }
#else
  lazy var controller = NSFetchedResultsController<any NSFetchRequestResult>(self)
#endif
  init(_ request: _NSFetchRequestBase, _ context: NSManagedObjectContext, _ path: String?) { self.request = request; self.context = context; self.path = path }
  deinit { observer.map(NotificationCenter.default.removeObserver) }
  func load() throws -> [Section] {
    let objects = try context.objects(request)
    guard let path else { return [Section(name: "", items: objects)] }
    var all: [Section] = []
    for object in objects {
      let name = object.value(forKeyPath: path).map { "\($0)" } ?? ""
      if let place = all.lastIndex(where: { $0.name == name }) { all[place].items.append(object) } else { all.append(Section(name: name, items: [object])) }
    }
    return all
  }
  func perform() throws {
    sections = try load()
    if observer == nil { observer = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: context, queue: nil) { [weak self] in self?.changed($0) } }
    if delegate != nil { delegate?.controller(controller, didChangeContentWith: snapshot([])) }
  }
  private func snapshot(_ updates: [NSManagedObject]) -> NSDiffableDataSourceSnapshotReference {
    let made = NSDiffableDataSourceSnapshotReference(); made.appendSections(withIdentifiers: (sections ?? []).map(\.name))
    for section in sections ?? [] { made.appendItems(withIdentifiers: section.items.map(\.objectID), intoSectionWithIdentifier: section.name) }
    made.reloadItems(withIdentifiers: updates.map(\.objectID)); return made
  }
  private func changed(_ note: Notification) {
#if SIM_OBJC_RUNTIME
    guard let kept else { return }
    defer { withExtendedLifetime(kept) {} }
#endif
    guard let old = sections, let new = try? load() else { return }
    func set(_ key: String) -> Set<NSManagedObject> { note.userInfo?[key] as? Set<NSManagedObject> ?? [] }
    let touched = set(NSUpdatedObjectsKey).union(set(NSRefreshedObjectsKey))
    func places(_ sections: [Section]) -> [NSManagedObject: IndexPath] { var all: [NSManagedObject: IndexPath] = [:]; for (s, section) in sections.enumerated() { for (i, item) in section.items.enumerated() { all[item] = [s, i] } }; return all }
    let before = places(old), after = places(new)
    let beforeNames = old.map(\.name), afterNames = new.map(\.name), lines = (old.flatMap(\.items), new.flatMap(\.items))
    let updates = lines.1.filter { touched.contains($0) && before[$0] != nil }
    guard lines.0 != lines.1 || beforeNames != afterNames || before != after || !updates.isEmpty else { return }
    let difference = lines.1.map(\.objectID).difference(from: lines.0.map(\.objectID)).inferringMoves(), delegate = delegate
    delegate?.controllerWillChangeContent(controller)
    sections = new
    for (index, section) in old.enumerated() where !afterNames.contains(section.name) { delegate?.controller(controller, didChange: section, atSectionIndex: index, for: .delete) }
    for (index, section) in new.enumerated() where !beforeNames.contains(section.name) { delegate?.controller(controller, didChange: section, atSectionIndex: index, for: .insert) }
    // An object moves if it changed its section or its place among those that stay.
    var moved = Set<NSManagedObject>()
    for case .insert(_, let id, let from?) in difference { if let object = lines.1.first(where: { $0.objectID === id }) { _ = from; moved.insert(object) } }
    for item in lines.0 where after[item] == nil { delegate?.controller(controller, didChange: item, at: before[item], for: .delete, newIndexPath: nil) }
    for item in lines.1 {
      guard let was = before[item], let place = after[item] else { delegate?.controller(controller, didChange: item, at: nil, for: .insert, newIndexPath: after[item]); continue }
      if moved.contains(item) || beforeNames[was[0]] != afterNames[place[0]] { delegate?.controller(controller, didChange: item, at: was, for: .move, newIndexPath: place) }
      else if touched.contains(item) { delegate?.controller(controller, didChange: item, at: was, for: .update, newIndexPath: place) }
    }
    delegate?.controller(controller, didChangeContentWith: difference)
    delegate?.controller(controller, didChangeContentWith: snapshot(updates))
    delegate?.controllerDidChangeContent(controller)
  }
}
#if !SIM_OBJC_RUNTIME
open class NSFetchedResultsController<ResultType>: NSObject, @unchecked Sendable {
  let results: Results; private let owner: NSFetchRequest<ResultType>?, cache: String?
  public init(fetchRequest: NSFetchRequest<ResultType>, managedObjectContext context: NSManagedObjectContext, sectionNameKeyPath: String?, cacheName name: String?) {
    if fetchRequest.sortDescriptors == nil { fatalError("An instance of NSFetchedResultsController requires a fetch request with sort descriptors") }
    results = Results(fetchRequest, context, sectionNameKeyPath); owner = fetchRequest; cache = name; super.init()
    results.title = { [weak self] name in self?.sectionIndexTitle(forSectionName: name) }
  }
  init(_ results: Results) { self.results = results; owner = nil; cache = nil; super.init() }
  open var fetchRequest: NSFetchRequest<ResultType> { if let owner { return owner }; let request = NSFetchRequest<ResultType>(); request.take(results.request); return request }
  open var managedObjectContext: NSManagedObjectContext { results.context }
  open var sectionNameKeyPath: String? { results.path }
  open var cacheName: String? { cache }
  open weak var delegate: (any NSFetchedResultsControllerDelegate)? { get { results.delegate } set { results.delegate = newValue } }
  open class func deleteCache(withName name: String?) {}
  open func performFetch() throws { try results.perform() }
  open var fetchedObjects: [ResultType]? { results.sections?.flatMap { $0.items.compactMap { $0 as? ResultType } } }
  open var sections: [any NSFetchedResultsSectionInfo]? { results.sections }
  open var sectionIndexTitles: [String] { results.sections?.compactMap(\.indexTitle) ?? [] }
  open func sectionIndexTitle(forSectionName sectionName: String) -> String? {
    if let delegate = results.delegate { return delegate.controller(results.controller, sectionIndexTitleForSectionName: sectionName) }
    return sectionName.first.map { String($0).uppercased() }
  }
  open func section(forSectionIndexTitle title: String, at index: Int) -> Int { index }
  open func object(at indexPath: IndexPath) -> ResultType { results.sections![indexPath[0]].items[indexPath[1]] as! ResultType }
  open func indexPath(forObject object: ResultType) -> IndexPath? {
    guard let object = object as? NSManagedObject else { return nil }
    for (section, items) in (results.sections ?? []).enumerated() { if let item = items.items.firstIndex(of: object) { return [section, item] } }
    return nil
  }
  /// The one that delegates get stands for the app's own.
  open override func isEqual(_ object: Any?) -> Bool { (object as? any HasResults)?.results === results }
  open override var hash: Int { ObjectIdentifier(results).hashValue }
}
protocol HasResults { var results: Results { get } }
extension NSFetchedResultsController: HasResults {}
#endif
