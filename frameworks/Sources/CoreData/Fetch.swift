import Foundation

#if !SIM_OBJC_RUNTIME  // Otherwise compiler/overlay/CoreDataRequests.h has these.
public enum NSPersistentStoreRequestType: UInt, Sendable { case fetchRequestType = 1, saveRequestType, batchInsertRequestType = 5, batchUpdateRequestType, batchDeleteRequestType }
open class NSPersistentStoreRequest: NSObject {
  open var affectedStores: [NSPersistentStore]?
  open var requestType: NSPersistentStoreRequestType { .fetchRequestType }
}
public struct NSFetchRequestResultType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let managedObjectResultType = Self([]), managedObjectIDResultType = Self(rawValue: 1), dictionaryResultType = Self(rawValue: 2), countResultType = Self(rawValue: 4) }

/// What every fetch request has, whatever it returns. Requests of different types are different classes in Swift, where Objective-C has one.
open class _NSFetchRequestBase: NSPersistentStoreRequest {
  public internal(set) var entityName: String?
  open var entity: NSEntityDescription? { didSet { if let entity { entityName = entity.name } } }
  open var predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?, fetchLimit = 0, fetchOffset = 0, fetchBatchSize = 0
  open var includesSubentities = true, includesPropertyValues = true, includesPendingChanges = true, returnsObjectsAsFaults = true, shouldRefreshRefetchedObjects = false, returnsDistinctResults = false
  open var relationshipKeyPathsForPrefetching: [String]?, resultType = NSFetchRequestResultType.managedObjectResultType, propertiesToFetch: [Any]?, propertiesToGroupBy: [Any]?, havingPredicate: NSPredicate?
  func take(_ other: _NSFetchRequestBase) {
    entityName = other.entityName; entity = other.entity; predicate = other.predicate; sortDescriptors = other.sortDescriptors; fetchLimit = other.fetchLimit; fetchOffset = other.fetchOffset; fetchBatchSize = other.fetchBatchSize
    includesSubentities = other.includesSubentities; includesPropertyValues = other.includesPropertyValues; includesPendingChanges = other.includesPendingChanges; returnsObjectsAsFaults = other.returnsObjectsAsFaults; returnsDistinctResults = other.returnsDistinctResults
    relationshipKeyPathsForPrefetching = other.relationshipKeyPathsForPrefetching; resultType = other.resultType; propertiesToFetch = other.propertiesToFetch; propertiesToGroupBy = other.propertiesToGroupBy; havingPredicate = other.havingPredicate; affectedStores = other.affectedStores
  }
}
open class NSFetchRequest<ResultType>: _NSFetchRequestBase, NSCopying, @unchecked Sendable {
  public override init() { super.init(); if let type = ResultType.self as? NSManagedObject.Type { NSEntityDescription.remember(type) } }
  public convenience init(entityName: String) { self.init(); self.entityName = entityName }
  public func copy(with zone: NSZone? = nil) -> Any { let new = NSFetchRequest<ResultType>(); new.take(self); return new }
  /// Runs in the context whose `perform` is running.
  open func execute() throws -> [ResultType] {
    guard let context = NSManagedObjectContext.current else { throw failure(NSCoreDataError, "execute() works only inside perform of a context") }
    return try context.fetch(self)
  }
}
#endif
open class NSPersistentStoreResult: NSObject {}

public enum NSBatchDeleteRequestResultType: UInt, Sendable { case resultTypeStatusOnly = 0, resultTypeObjectIDs, resultTypeCount }
public enum NSBatchUpdateRequestResultType: UInt, Sendable { case statusOnlyResultType = 0, updatedObjectIDsResultType, updatedObjectsCountResultType }
public enum NSBatchInsertRequestResultType: UInt, Sendable { case statusOnly = 0, objectIDs, count }
open class NSBatchDeleteRequest: NSPersistentStoreRequest {
  public let fetchRequest: _NSFetchRequestBase; var ids: [NSManagedObjectID]?
  open var resultType = NSBatchDeleteRequestResultType.resultTypeStatusOnly
  public init(fetchRequest: _NSFetchRequestBase) { self.fetchRequest = fetchRequest }
  public init(objectIDs: [NSManagedObjectID]) { ids = objectIDs; let request = NSFetchRequest<any NSFetchRequestResult>(); request.entity = objectIDs.first?.entity; fetchRequest = request }
  open override var requestType: NSPersistentStoreRequestType { .batchDeleteRequestType }
}
open class NSBatchUpdateRequest: NSPersistentStoreRequest {
  public let entityName: String; open var entity: NSEntityDescription?, predicate: NSPredicate?, includesSubentities = true, propertiesToUpdate: [AnyHashable: Any]?, resultType = NSBatchUpdateRequestResultType.statusOnlyResultType
  public init(entityName: String) { self.entityName = entityName }
  public init(entity: NSEntityDescription) { entityName = entity.name ?? ""; self.entity = entity }
  open override var requestType: NSPersistentStoreRequestType { .batchUpdateRequestType }
}
open class NSBatchInsertRequest: NSPersistentStoreRequest {
  public let entityName: String; open var entity: NSEntityDescription?, objectsToInsert: [[String: Any]]?, dictionaryHandler: ((NSMutableDictionary) -> Bool)?, managedObjectHandler: ((NSManagedObject) -> Bool)?, resultType = NSBatchInsertRequestResultType.statusOnly
  public init(entityName: String, objects: [[String: Any]]) { self.entityName = entityName; objectsToInsert = objects }
  public init(entity: NSEntityDescription, objects: [[String: Any]]) { entityName = entity.name ?? ""; self.entity = entity; objectsToInsert = objects }
  public init(entityName: String, dictionaryHandler: @escaping (NSMutableDictionary) -> Bool) { self.entityName = entityName; self.dictionaryHandler = dictionaryHandler }
  public init(entity: NSEntityDescription, dictionaryHandler: @escaping (NSMutableDictionary) -> Bool) { entityName = entity.name ?? ""; self.entity = entity; self.dictionaryHandler = dictionaryHandler }
  public init(entityName: String, managedObjectHandler: @escaping (NSManagedObject) -> Bool) { self.entityName = entityName; self.managedObjectHandler = managedObjectHandler }
  public init(entity: NSEntityDescription, managedObjectHandler: @escaping (NSManagedObject) -> Bool) { entityName = entity.name ?? ""; self.entity = entity; self.managedObjectHandler = managedObjectHandler }
  open override var requestType: NSPersistentStoreRequestType { .batchInsertRequestType }
}
open class NSBatchDeleteResult: NSPersistentStoreResult { public let result: Any?, resultType: NSBatchDeleteRequestResultType; init(_ result: Any?, _ type: NSBatchDeleteRequestResultType) { self.result = result; resultType = type } }
open class NSBatchUpdateResult: NSPersistentStoreResult { public let result: Any?, resultType: NSBatchUpdateRequestResultType; init(_ result: Any?, _ type: NSBatchUpdateRequestResultType) { self.result = result; resultType = type } }
open class NSBatchInsertResult: NSPersistentStoreResult { public let result: Any?, resultType: NSBatchInsertRequestResultType; init(_ result: Any?, _ type: NSBatchInsertRequestResultType) { self.result = result; resultType = type } }
open class NSAsynchronousFetchResult<ResultType>: NSPersistentStoreResult { public internal(set) var finalResult: [ResultType]?, operationError: (any Error)?; public let fetchRequest: NSAsynchronousFetchRequest<ResultType>; init(_ request: NSAsynchronousFetchRequest<ResultType>) { fetchRequest = request } }
class AnyAsynchronousFetch: NSPersistentStoreRequest { func start(_ context: NSManagedObjectContext) -> NSPersistentStoreResult { NSPersistentStoreResult() } }
open class NSAsynchronousFetchRequest<ResultType>: NSPersistentStoreRequest {
  public let fetchRequest: NSFetchRequest<ResultType>, completionBlock: ((NSAsynchronousFetchResult<ResultType>) -> Void)?; open var estimatedResultCount = 0
  public init(fetchRequest: NSFetchRequest<ResultType>, completionBlock: ((NSAsynchronousFetchResult<ResultType>) -> Void)? = nil) { self.fetchRequest = fetchRequest; self.completionBlock = completionBlock }
}
protocol AsynchronousFetch { func start(_ context: NSManagedObjectContext) -> NSPersistentStoreResult }
extension NSAsynchronousFetchRequest: AsynchronousFetch {
  func start(_ context: NSManagedObjectContext) -> NSPersistentStoreResult {
    let result = NSAsynchronousFetchResult(self)
    context.perform { do { result.finalResult = try context.fetch(self.fetchRequest) } catch { result.operationError = error }; self.completionBlock?(result) }
    return result
  }
}

/// Many objects that answer like one, with a list for each name. count:, sum: and the like get that list.
private final class Group: NSObject, _KeyValueGroup {
  var _members: [Any] { objects }
  let objects: [NSManagedObject]; init(_ objects: [NSManagedObject]) { self.objects = objects }
  /*override*/ func value(forKey key: String) -> Any? { objects.compactMap { $0.value(forKey: key) } }
}
extension NSManagedObjectContext {
  /// Rows of names and values, with groups and sums.
  func rows(_ request: _NSFetchRequestBase, _ entity: NSEntityDescription, _ objects: [NSManagedObject]) -> [[String: Any]] {
    func path(_ item: Any) -> String { (item as? NSPropertyDescription)?.name ?? "\(item)" }
    func read(_ object: NSManagedObject, _ path: String) -> Any? {
      let value = path.contains(".") ? object.value(forKeyPath: path) : object.value(forKey: path)
      return (value as? NSManagedObject)?.objectID ?? value
    }
    func isSum(_ expression: _PredicateExpression) -> Bool { expression.expressionType == .function && (["count:", "sum:", "min:", "max:", "average:"].contains(expression.function) || (expression.arguments ?? []).contains(where: isSum)) }
    let wanted = request.propertiesToFetch ?? entity.attributesByName.keys.sorted(), expressions = wanted.compactMap { $0 as? NSExpressionDescription }
    let keys = request.propertiesToGroupBy.map { $0.map(path) }
    var groups: [[NSManagedObject]] = []
    if let keys {
      var places: [[AnyHashable]: Int] = [:]
      for object in objects {
        let key = keys.map { (read(object, $0) as? AnyHashable) ?? AnyHashable("\u{0}nil") }
        if let place = places[key] { groups[place].append(object) } else { places[key] = groups.count; groups.append([object]) }
      }
    } else if !expressions.isEmpty, expressions.contains(where: { $0.expression.map(isSum) ?? false }) { groups = [objects] } else { groups = objects.map { [$0] } }
    var rows: [[String: Any]] = groups.map { group in
      var row: [String: Any] = [:]
      for item in wanted {
        if let item = item as? NSExpressionDescription, let expression = item.expression {
          let value = isSum(expression) ? expression.expressionValue(with: Group(group), context: nil) : group.first.flatMap { expression.expressionValue(with: $0, context: nil) }
          let kind = NSAttributeDescription(); kind.attributeType = item.expressionResultType
          row[item.name] = (value as? NSManagedObject)?.objectID ?? (item.expressionResultType == .undefinedAttributeType ? value : kind.normalized(value))
        } else if let object = group.first { row[path(item)] = read(object, path(item)) }
      }
      return row
    }
    if let having = request.havingPredicate { rows = rows.filter { having.evaluate(with: $0) } }
    if request.returnsDistinctResults { var seen = Set<NSDictionary>(); rows = rows.filter { seen.insert($0 as NSDictionary).inserted } }
    if keys != nil, let order = request.sortDescriptors, !order.isEmpty { rows = Self.sorted(rows, order) }
    return rows
  }
  static func sorted<Item>(_ items: [Item], _ order: [NSSortDescriptor]) -> [Item] {
    items.enumerated().sorted { a, b in
      for descriptor in order { switch descriptor._order(a.element, b.element) { case .orderedAscending: return true; case .orderedDescending: return false; case .orderedSame: continue } }
      return a.offset < b.offset
    }.map(\.element)
  }
}
