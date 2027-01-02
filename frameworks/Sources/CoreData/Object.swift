import Dispatch
import Foundation
import FoundationAdditions

/// There is one of these for each stored object in a coordinator, so two are equal only if they are the same one.
/// It keeps its identity when the object is saved for the first time.
open class NSManagedObjectID: NSObject, NSCopying, _PredicateComparable, @unchecked Sendable {
  public internal(set) var entity: NSEntityDescription
  public internal(set) weak var persistentStore: NSPersistentStore?
  var key: Int64?, storeName = ""
  private lazy var temporary = UUID().uuidString
  init(_ entity: NSEntityDescription, _ store: NSPersistentStore? = nil, key: Int64? = nil) { self.entity = entity; persistentStore = store; self.key = key; storeName = store?.identifier ?? "" }
  open var isTemporaryID: Bool { key == nil }
  open func uriRepresentation() -> URL { URL(string: key.map { "x-coredata://\(storeName)/\(entity.name ?? "")/p\($0)" } ?? "x-coredata:///\(entity.name ?? "")/t\(temporary)")! }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override var description: String { "<x-coredata: \(uriRepresentation().absoluteString)>" }
  public var _predicateValue: AnyHashable { self }
}

#if !SIM_OBJC_RUNTIME  // See compiler/overlay/CoreDataRequests.h. build-coredata.sh asks for it in the types that Apple limits to it.
public protocol NSFetchRequestResult {}
extension Dictionary: NSFetchRequestResult where Key == String, Value == Any {}
extension NSDictionary: NSFetchRequestResult {}
extension NSNumber: NSFetchRequestResult {}
#endif
extension NSManagedObjectID: NSFetchRequestResult {}

/// The objects at the other end of a to-many relationship.
struct IDList: Equatable {
  private(set) var list: [NSManagedObjectID] = [], set: Set<NSManagedObjectID> = []
  init(_ ids: some Sequence<NSManagedObjectID> = []) { for id in ids where set.insert(id).inserted { list.append(id) } }
  mutating func append(_ id: NSManagedObjectID) { if set.insert(id).inserted { list.append(id) } }
  mutating func remove(_ id: NSManagedObjectID) { if set.remove(id) != nil { if list.last === id { list.removeLast() } else { list.removeAll { $0 === id } } } }
}
/// What the store, or the parent context, has for one object. To-one relationships are IDs, to-many ones are left out.
struct Snapshot { var version: Int64, values: [String: Any] }

private final class WatchToken: Sendable {}
extension NSObjectProtocol where Self: NSManagedObject {
  @preconcurrency public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    var last = self[keyPath: keyPath]
    if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last : nil, oldValue: nil)) }
    let token = WatchToken(), id = ObjectIdentifier(token)
    _watchers[id] = { [weak self] in
      guard let self else { return }
      let now = self[keyPath: keyPath], old = last
      if let a = now as? AnyHashable, let b = old as? AnyHashable, a == b { return }
      last = now
      changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
    }
    return NSKeyValueObservation(_stop: { [weak self] in withExtendedLifetime(token) { self?._watchers[id] = nil } })
  }
}

open class NSManagedObject: NSObject, _KeyValueReadable, _PredicateComparable, NSFetchRequestResult {
  public let entity: NSEntityDescription
  public internal(set) var objectID: NSManagedObjectID
  public internal(set) weak var managedObjectContext: NSManagedObjectContext?
  public internal(set) var isInserted = false, isUpdated = false, isDeleted = false
  /// Values are loaded, or the object is new.
  var isLoaded = false, isFetched = false, version: Int64 = 0, serial = 0
  var values: [String: Any] = [:], committed: [String: Any] = [:], changedKeys: Set<String> = [], eventKeys: Set<String> = []
  public var _observers: [ObjectIdentifier: () -> Void] = [:]
  /// Called after a change. They look for themselves whether what they watch is among it.
  public var _watchers: [ObjectIdentifier: () -> Void] = [:]
  /// Combine's publisher, which _CoreData_Combine puts here
  public var _publisher: AnyObject?

  public required init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) {
    self.entity = entity; objectID = NSManagedObjectID(entity); super.init()
    NSEntityDescription.remember(type(of: self))
    if let context {
      if entity.isAbstract { fatalError("Cannot insert the abstract entity \(entity.name ?? "")") }
      for (name, attribute) in entity.attributesByName { if let value = attribute.defaultValue { values[name] = attribute.normalized(value) } }
      isLoaded = true; isFetched = true; context.insert(self)
    }
  }
  public required convenience init(context: NSManagedObjectContext) { self.init(entity: type(of: self).entity(for: context), insertInto: context) }
  public convenience override init() { self.init(entity: type(of: self).entity(), insertInto: nil) }
  /*override*/ open class func description() -> String { NSStringFromClass(self) }
  private class func entity(for context: NSManagedObjectContext) -> NSEntityDescription {
    guard let entity = context.persistentStoreCoordinator?.managedObjectModel.find(self) ?? NSManagedObjectModel.anyEntity(self) else { fatalError("An NSManagedObject of class '\(self)' must have a valid NSEntityDescription.") }
    return entity
  }
  open class func entity() -> NSEntityDescription {
    guard let entity = NSManagedObjectModel.anyEntity(self) else { fatalError("+entity: no loaded model has an entity for the class \(self)") }
    return entity
  }
  open class var contextShouldIgnoreUnmodeledPropertyChanges: Bool { true }

  // MARK: State
  open var hasChanges: Bool { isInserted || isUpdated || isDeleted }
  open var isFault: Bool { !isFetched }
  open var faultingState: Int { isFetched ? 0 : 1 }
  open var hasPersistentChangedValues: Bool { isInserted || isDeleted || changedKeys.contains { !(entity.propertiesByName[$0]?.isTransient ?? true) && !same(values[$0], committed[$0]) } }
  open func hasFault(forRelationshipNamed key: String) -> Bool { !isLoaded || values[key] == nil && entity.relationshipsByName[key]?.isToMany == true }
  func same(_ a: Any?, _ b: Any?) -> Bool {
    switch (a, b) {
    case (nil, nil): true; case let (a as IDList, b as IDList): a.list == b.list; case let (a as NSManagedObjectID, b as NSManagedObjectID): a === b
    case let (a as AnyHashable, b as AnyHashable): a == b; default: false
    }
  }
  open func changedValues() -> [String: Any] { exported(changedKeys) { self.values[$0] } }
  open func changedValuesForCurrentEvent() -> [String: Any] { exported(eventKeys) { self.values[$0] } }
  open func committedValues(forKeys keys: [String]?) -> [String: Any] {
    load(); let keys = keys ?? Array(entity.propertiesByName.keys)
    return exported(Set(keys)) { key in
      if self.entity.relationshipsByName[key]?.isToMany == true { _ = self.raw(key) }
      return self.committed[key]
    }
  }
  private func exported(_ keys: Set<String>, _ read: (String) -> Any?) -> [String: Any] { Dictionary(uniqueKeysWithValues: keys.map { ($0, visible($0, read($0)) ?? NSNull()) }) }

  // MARK: Reading and writing values
  /// Loads the values if this is a fault. An object that is gone from the store has none.
  func load() {
    if !isLoaded, !isDeleted || !objectID.isTemporaryID {
      isLoaded = true
      if let snapshot = managedObjectContext?.snapshot(objectID) { take(snapshot) } else { managedObjectContext?.missing(self) }
    }
    if !isFetched { isFetched = true; if !isInserted { awakeFromFetch() } }
  }
  func take(_ snapshot: Snapshot) { version = snapshot.version; committed = snapshot.values; values = snapshot.values; isLoaded = true }
  /// The kept form: IDs for relationships. Nil if there is no value.
  func raw(_ key: String) -> Any? {
    load()
    if let value = values[key] { return value }
    guard let relationship = entity.propertiesByName[key] as? NSRelationshipDescription, relationship.isToMany else { return nil }
    let list = objectID.isTemporaryID && isInserted && managedObjectContext?.parent == nil ? IDList() : IDList(managedObjectContext?.related(objectID, relationship) ?? [])
    values[key] = list; committed[key] = list
    return list
  }
  func visible(_ key: String, _ raw: Any?) -> Any? {
    switch raw {
    case let id as NSManagedObjectID where entity.propertiesByName[key] is NSRelationshipDescription: return managedObjectContext?.object(with: id)
    case let list as IDList:
      let objects = list.list.compactMap { managedObjectContext?.object(with: $0) }
      // Apple's are mutable underneath, and apps cast them.
      return entity.relationshipsByName[key]?.isOrdered == true ? NSMutableOrderedSet(array: objects) : NSMutableSet(array: objects)
    default: return raw
    }
  }
  open func primitiveValue(forKey key: String) -> Any? { visible(key, raw(key)) }
  /// Changes the value without its inverse relationship, and without telling anyone.
  open func setPrimitiveValue(_ value: Any?, forKey key: String) { load(); store(kept(value, key), key, quietly: true) }
  open /*override*/ func value(forKey key: String) -> Any? {
    if let property = entity.propertiesByName[key] {
      if let property = property as? NSFetchedPropertyDescription { return fetched(property) }
      return primitiveValue(forKey: key)
    }
    switch key {
    case "objectID": return objectID; case "entity": return entity; case "managedObjectContext": return managedObjectContext; case "hasChanges": return hasChanges
    case "isInserted": return isInserted; case "isUpdated": return isUpdated; case "isDeleted": return isDeleted; case "isFault": return isFault
    default: Self.complain("\(entity.name ?? "") has no property \(key) in its model. Computed Swift properties cannot be read by name on Linux."); return nil
    }
  }
  nonisolated(unsafe) private static var complaints = Set<String>()
  private static func complain(_ text: String) { if complaints.insert(text).inserted { FileHandle.standardError.write(Data("CoreData: \(text)\n".utf8)) } }
  open /*override*/ func setValue(_ value: Any?, forKey key: String) {
    // "Date" finds setDate: as "date" does.
    let key = entity.propertiesByName[key] != nil ? key : key.prefix(1).lowercased() + key.dropFirst()
    guard entity.propertiesByName[key] != nil else { fatalError("[<\(type(of: self))> setValue:forUndefinedKey:]: the entity \(entity.name ?? "") is not key value coding-compliant for the key \"\(key)\".") }
    assign(kept(value, key), key)
  }
  open /*override*/ func setValue(_ value: Any?, forKeyPath path: String) {
    var parts = path.split(separator: ".").map(String.init); let last = parts.removeLast()
    var target: NSManagedObject? = self; for part in parts { target = target?.value(forKey: part) as? NSManagedObject }
    target?.setValue(value, forKey: last)
  }
  open /*override*/ func setValuesForKeys(_ values: [String: Any]) { for (key, value) in values { setValue(value, forKey: key) } }
  open /*override*/ func dictionaryWithValues(forKeys keys: [String]) -> [String: Any] { Dictionary(uniqueKeysWithValues: keys.map { ($0, value(forKey: $0) ?? NSNull()) }) }
  open func objectIDs(forRelationshipNamed key: String) -> [NSManagedObjectID] { (raw(key) as? IDList)?.list ?? (raw(key) as? NSManagedObjectID).map { [$0] } ?? [] }

  private func kept(_ value: Any?, _ key: String) -> Any? {
    let property = entity.propertiesByName[key]
    if let attribute = property as? NSAttributeDescription {
      let normal = attribute.normalized(value)
      if normal == nil, let value = unwrap(value) { fatalError("Unacceptable type of value for attribute: property = \"\(key)\"; desired type = \(attribute.attributeType); given type = \(type(of: value)); value = \(value).") }
      return normal
    }
    guard let relationship = property as? NSRelationshipDescription else { return unwrap(value) }
    func id(_ item: Any) -> NSManagedObjectID {
      guard let object = item as? NSManagedObject else { fatalError("\(type(of: item)) is not a managed object, for the relationship \(key)") }
      if let mine = managedObjectContext, let other = object.managedObjectContext, mine !== other { fatalError("Illegal attempt to establish a relationship '\(key)' between objects in different contexts") }
      if object.managedObjectContext == nil, !object.isDeleted, let managedObjectContext { managedObjectContext.insert(object) }
      return object.objectID
    }
    guard let value = unwrap(value) else { return relationship.isToMany ? IDList() : nil }
    if !relationship.isToMany { return id(value) }
    let items: [Any] = switch value {
    case let value as NSOrderedSet: value.array; case let value as NSSet: value.allObjects; case let value as [NSManagedObject]: value
    case let value as Set<NSManagedObject>: Array(value); case let value as any Collection: value.map { $0 as Any }
    default: fatalError("Unacceptable type of value for to-many relationship: property = \"\(key)\"; given type = \(type(of: value))")
    }
    return IDList(items.map(id))
  }
  /// Changes a value and the other side of a relationship.
  func assign(_ new: Any?, _ key: String) {
    let old = raw(key)
    guard let relationship = entity.propertiesByName[key] as? NSRelationshipDescription else { store(new, key); return }
    if same(old, new) { if !changedKeys.contains(key), !relationship.isToMany { store(new, key) }; return }
    store(new, key)
    guard let inverse = relationship.inverseRelationship, let context = managedObjectContext else { return }
    let before = (old as? IDList) ?? IDList((old as? NSManagedObjectID).map { [$0] } ?? []), after = (new as? IDList) ?? IDList((new as? NSManagedObjectID).map { [$0] } ?? [])
    for id in before.list where !after.set.contains(id) { context.object(with: id).unlink(objectID, inverse) }
    for id in after.list where !before.set.contains(id) { context.object(with: id).link(objectID, inverse) }
  }
  private func unlink(_ id: NSManagedObjectID, _ relationship: NSRelationshipDescription) {
    if var list = raw(relationship.name) as? IDList { list.remove(id); store(list, relationship.name) } else if raw(relationship.name) as? NSManagedObjectID === id { store(nil, relationship.name) }
  }
  private func link(_ id: NSManagedObjectID, _ relationship: NSRelationshipDescription) {
    let old = raw(relationship.name)
    if var list = old as? IDList { list.append(id); store(list, relationship.name); return }
    // The other end had another partner, which loses it.
    if let old = old as? NSManagedObjectID, old !== id, let inverse = relationship.inverseRelationship { managedObjectContext?.object(with: old).unlink(objectID, inverse) }
    store(id, relationship.name)
  }
  func store(_ new: Any?, _ key: String, quietly: Bool = false) {
    if !quietly { announce() }
    managedObjectContext?.note(self, key, quietly: quietly); values[key] = new
    defer { tellWatchers() }
    guard managedObjectContext != nil, !isDeleted || quietly else { return }
    changedKeys.insert(key); eventKeys.insert(key)
    if !isInserted, !isDeleted { managedObjectContext?.update(self) } else if isInserted { managedObjectContext?.touched(self) }
  }
  func announce() {
    for observer in _observers.values { observer() }
  }
  /// After a change. Refreshing and rolling back call it once the values are there.
  func tellWatchers() { for watcher in _watchers.values { watcher() } }
  func forgetEvent() { eventKeys = [] }
  /// Back to a fault.
  func empty() {
    guard isLoaded || isFetched else { return }
    if isFetched { willTurnIntoFault() }
    isLoaded = false; let was = isFetched; isFetched = false; values = [:]; committed = [:]; changedKeys = []; eventKeys = []; if was { didTurnIntoFault() }
  }

  private func fetched(_ property: NSFetchedPropertyDescription) -> Any? {
    guard let context = managedObjectContext, let request = property.fetchRequest?.copy() as? NSFetchRequest<any NSFetchRequestResult> else { return [NSManagedObject]() }
    request.predicate = request.predicate?.withSubstitutionVariables(["FETCH_SOURCE": self, "FETCHED_PROPERTY": property])
    return (try? context.objects(request)) ?? [NSManagedObject]()
  }
  open /*override*/ func mutableSetValue(forKey key: String) -> NSMutableSet { ManagedSet(self, key) }
  open func mutableOrderedSetValue(forKey key: String) -> NSMutableOrderedSet { ManagedOrderedSet(self, key) }
  /// The last name of a path belongs to the object that the others lead to.
  private final func last(of path: String) -> (NSManagedObject, String) {
    var object = self, names = path.split(separator: ".").map(String.init)
    while names.count > 1, let next = object.value(forKey: names[0]) as? NSManagedObject { object = next; names.removeFirst() }
    return (object, names.joined(separator: "."))
  }
  open /*override*/ func mutableSetValue(forKeyPath path: String) -> NSMutableSet { let (object, key) = last(of: path); return object.mutableSetValue(forKey: key) }
  open func mutableOrderedSetValue(forKeyPath path: String) -> NSMutableOrderedSet { let (object, key) = last(of: path); return object.mutableOrderedSetValue(forKey: key) }

  // MARK: @NSManaged
  public func _managedValue<Value>(_ key: String) -> Value {
    guard entity.propertiesByName[key] != nil else { fatalError("The entity \(entity.name ?? "") has no property \(key), which \(type(of: self)) declares with @NSManaged.") }
    return Self.converted(value(forKey: key), key)
  }
  public func _setManagedValue<Value>(_ value: Value, _ key: String) { setValue(value, forKey: key) }
  static func converted<Value>(_ value: Any?, _ key: String) -> Value {
    let optional = Value.self as? any AnyOptional.Type, wanted: Any.Type = optional?.wrapped ?? Value.self
    func give(_ value: Any) -> Value { value as! Value }
    guard let value else {
      if let optional { return optional.nothing as! Value }
      switch wanted {
      case is any Numeric.Type: return give(NSNumber(value: 0)); case is Bool.Type: return give(false); case is String.Type: return give(""); case is NSSet.Type: return give(NSSet()); case is NSOrderedSet.Type: return give(NSOrderedSet())
      default: if let empty = NSSet() as? Value { return empty }; fatalError("\(key) is nil, but its type \(Value.self) is not optional")
      }
    }
    if let number = value as? NSNumber, !(value is NSDecimalNumber) {
      switch wanted {
      case is Bool.Type: return give(number.boolValue); case is Int.Type: return give(number.intValue); case is Int16.Type: return give(number.int16Value); case is Int32.Type: return give(number.int32Value); case is Int64.Type: return give(number.int64Value)
      case is Double.Type: return give(number.doubleValue); case is Float.Type: return give(number.floatValue); default: break
      }
    }
    if wanted is Double.Type, let date = value as? Date { return give(date.timeIntervalSinceReferenceDate) }
    if wanted is Decimal.Type, let number = value as? NSDecimalNumber { return give(number.decimalValue) }
    if let set = value as? NSOrderedSet, let array = set.array as? Value { return array }
    guard let result = value as? Value else { fatalError("\(key) has a value of type \(type(of: value)), not \(Value.self)") }
    return result
  }
  /// The functions `addToX(_:)`, `removeFromX(_:)`, `insertIntoX(_:at:)`, `removeFromX(at:)`, `replaceX(at:with:)`, and those named `addXObject(_:)`.
  public func _changeManagedRelationship(_ function: String, _ arguments: [String: Any]) {
    let forms: [(prefix: String, suffix: String, kind: Int)] = [("addTo", "", 0), ("removeFrom", "", 1), ("insertInto", "", 2), ("replace", "", 3), ("add", "Object", 0), ("remove", "Object", 1), ("add", "", 0), ("remove", "", 1)]
    for (prefix, suffix, kind) in forms where function.hasPrefix(prefix) && function.hasSuffix(suffix) {
      let name = String(function.dropFirst(prefix.count).dropLast(suffix.count))
      guard let key = entity.relationshipsByName.keys.first(where: { $0.prefix(1).uppercased() + $0.dropFirst() == name }), var list = raw(key) as? IDList else { continue }
      let items = (arguments["_"] ?? arguments["with"]).map { $0 is NSManagedObject ? NSSet(object: $0) : $0 }, given = items.flatMap { (kept($0, key) as? IDList)?.list } ?? []
      let places: [Int]? = (arguments["at"] as? Int).map { [$0] } ?? (arguments["at"] as? NSIndexSet).map { Array($0 as IndexSet) } ?? (arguments["at"] as? IndexSet).map { Array($0) }
      switch (kind, places) {
      case (0, _): for id in given { list.append(id) }
      case (1, nil): for id in given { list.remove(id) }
      case (1, let places?): let all = list.list; for place in places { list.remove(all[place]) }
      case (2, let places?): var all = list.list.filter { !given.contains($0) }; for (place, id) in zip(places, given) { all.insert(id, at: place) }; list = IDList(all)
      case (3, let places?): var all = list.list; for (place, id) in zip(places, given) { all[place] = id }; list = IDList(all)
      default: break
      }
      assign(list, key); return
    }
    fatalError("CoreData does not know what \(function) on \(type(of: self)) should do")
  }

  // MARK: For subclasses
  open func awakeFromInsert() {}
  open func awakeFromFetch() {}
  open func awake(fromSnapshotEvents flags: NSSnapshotEventType) {}
  open func prepareForDeletion() {}
  open func willSave() {}
  open func didSave() {}
  open func willTurnIntoFault() {}
  open func didTurnIntoFault() {}
  open func willAccessValue(forKey key: String?) { load() }
  open func didAccessValue(forKey key: String?) {}
  open /*override*/ func willChangeValue(forKey key: String) {
    announce()
    #if SIM_OBJC_RUNTIME  // For those that called addObserver
    super.willChangeValue(forKey: key)
    #endif
  }
  open /*override*/ func didChangeValue(forKey key: String) {
    if entity.propertiesByName[key] != nil { store(raw(key), key, quietly: true) }
    #if SIM_OBJC_RUNTIME
    super.didChangeValue(forKey: key)
    #endif
  }
  open func validateForInsert() throws { try validate() }
  open func validateForUpdate() throws { try validate() }
  open func validateForDelete() throws {
    for (name, relationship) in entity.relationshipsByName where relationship.deleteRule == .denyDeleteRule && committedLink(name) { throw problem(NSValidationRelationshipDeniedDeleteError, name, "Items cannot be deleted from “\(name)”.") }
  }
  private func committedLink(_ name: String) -> Bool { objectIDs(forRelationshipNamed: name).contains { managedObjectContext?.object(with: $0).isDeleted == false } }

  private func problem(_ code: Int, _ key: String, _ text: String) -> NSError {
    NSError(domain: NSCocoaErrorDomain, code: code, userInfo: [NSValidationObjectErrorKey: self, NSValidationKeyErrorKey: key, NSValidationValueErrorKey: value(forKey: key) ?? NSNull(), NSLocalizedDescriptionKey: text, NSValidationPredicateErrorKey: key])
  }
  private func validate() throws {
    var problems: [NSError] = []
    for (name, property) in entity.propertiesByName where !property.isTransient {
      let value = raw(name)
      if let attribute = property as? NSAttributeDescription, !(attribute is NSDerivedAttributeDescription) {
        guard let value else { if !attribute.isOptional { problems.append(problem(NSValidationMissingMandatoryPropertyError, name, "\(name) is a required value.")) }; continue }
        let size: Double?, tooLarge: Int, tooSmall: Int
        switch value {
        case let value as String: (size, tooLarge, tooSmall) = (Double(value.utf16.count), NSValidationStringTooLongError, NSValidationStringTooShortError)
        case let value as Date: (size, tooLarge, tooSmall) = (value.timeIntervalSinceReferenceDate, NSValidationDateTooLateError, NSValidationDateTooSoonError)
        case let value as NSNumber: (size, tooLarge, tooSmall) = (value.doubleValue, NSValidationNumberTooLargeError, NSValidationNumberTooSmallError)
        default: (size, tooLarge, tooSmall) = (nil, 0, 0)
        }
        if let size, let maximum = attribute.maximum, size > maximum { problems.append(problem(tooLarge, name, "\(name) is too \(value is String ? "long" : "large").")) }
        if let size, let minimum = attribute.minimum, size < minimum { problems.append(problem(tooSmall, name, "\(name) is too \(value is String ? "short" : "small").")) }
        if let pattern = attribute.pattern, let text = value as? String, !NSPredicate(format: "SELF MATCHES %@", pattern).evaluate(with: text) { problems.append(problem(NSValidationStringPatternMatchingError, name, "\(name) does not match its pattern.")) }
      } else if let relationship = property as? NSRelationshipDescription {
        // A side that nobody looked at is as it was when it was saved.
        let count = (value as? IDList)?.list.count ?? (value == nil ? 0 : 1)
        // A required to-many relationship may be empty unless it has a minimum count. Wikipedia's tests rely on that.
        if count == 0 { if !relationship.isOptional, !relationship.isToMany || relationship.minCount > 0 { problems.append(problem(NSValidationMissingMandatoryPropertyError, name, "\(name) is a required value.")) } }
        else if count < relationship.minCount { problems.append(problem(NSValidationRelationshipLacksMinimumCountError, name, "Too few items in \(name).")) }
        else if relationship.maxCount > 1, count > relationship.maxCount { problems.append(problem(NSValidationRelationshipExceedsMaximumCountError, name, "Too many items in \(name).")) }
      }
    }
    if problems.count == 1 { throw problems[0] }
    if !problems.isEmpty { throw NSError(domain: NSCocoaErrorDomain, code: NSValidationMultipleErrorsError, userInfo: [NSDetailedErrorsKey: problems, NSLocalizedDescriptionKey: "Multiple validation errors occurred."]) }
  }

  public var _predicateValue: AnyHashable { objectID }
  open override var description: String {
    let data = isLoaded ? "{\n" + values.keys.sorted().map { key in "    \(key) = \(values[key].map { ($0 as? IDList).map { "\($0.list)" } ?? "\($0)" } ?? "nil");\n" }.joined() + "}" : "<fault>"
    return "<\(type(of: self)): \(ObjectIdentifier(self).hashValue)> (entity: \(entity.name ?? ""); id: \(objectID); data: \(data))"
  }
}
// With a compiler that knows Objective-C, /*override*/ becomes override. See compiler/overlay/CoreData.swift.
extension NSManagedObject {
  /// The generated classes have one of their own that says which class comes out.
  @_disfavoredOverload public class func fetchRequest() -> NSFetchRequest<any NSFetchRequestResult> { NSFetchRequest(entityName: entity().name ?? "\(self)") }
}
public struct NSSnapshotEventType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let undoInsertion = Self(rawValue: 2), undoDeletion = Self(rawValue: 4), undoUpdate = Self(rawValue: 8), rollback = Self(rawValue: 16), refresh = Self(rawValue: 32), mergePolicy = Self(rawValue: 64) }

/// Sets that change the relationship they came from.
private final class ManagedSet: NSMutableSet {
  let owner: NSManagedObject, key: String
  init(_ owner: NSManagedObject, _ key: String) { self.owner = owner; self.key = key; super.init(capacity: 0) }
  required /*override*/ init(capacity: Int) { fatalError() }
  required init?(coder: NSCoder) { fatalError() }
  override init(objects: UnsafePointer<AnyObject>!, count: Int) { fatalError() }
  private var now: NSSet { owner.value(forKey: key) as? NSSet ?? NSSet() }
  override var count: Int { now.count }
  override func member(_ object: Any) -> Any? { now.member(object) }
  override func objectEnumerator() -> NSEnumerator { now.objectEnumerator() }
  override func add(_ object: Any) { owner.setValue(now.allObjects + [object], forKey: key) }
  override func remove(_ object: Any) { owner.setValue(now.allObjects.filter { $0 as AnyObject !== object as AnyObject }, forKey: key) }
}
private final class ManagedOrderedSet: NSMutableOrderedSet {
  let owner: NSManagedObject, key: String
  init(_ owner: NSManagedObject, _ key: String) { self.owner = owner; self.key = key; super.init(capacity: 0) }
  override init(capacity: Int) { fatalError() }
  required init?(coder: NSCoder) { fatalError() }
  required init(arrayLiteral elements: Any...) { fatalError() }
  override init(objects: UnsafePointer<AnyObject>!, count: Int) { fatalError() }
  private var now: [Any] { (owner.value(forKey: key) as? NSOrderedSet)?.array ?? [] }
  private func set(_ items: [Any]) { owner.setValue(items, forKey: key) }
  override var count: Int { now.count }
  override func object(at index: Int) -> Any { now[index] }
  override func index(of object: Any) -> Int { now.firstIndex { $0 as AnyObject === object as AnyObject } ?? NSNotFound }
  override func insert(_ object: Any, at index: Int) { if self.index(of: object) == NSNotFound { var items = now; items.insert(object, at: index); set(items) } }
  override func removeObject(at index: Int) { var items = now; items.remove(at: index); set(items) }
  override func replaceObject(at index: Int, with object: Any) { var items = now; items[index] = object; set(items) }
}
