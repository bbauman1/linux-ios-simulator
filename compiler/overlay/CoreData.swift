// The part of frameworks/Sources/CoreData that needs Objective-C: @NSManaged as the compiler does it. Such properties and functions are
// Objective-C methods without code. Each class gets them when its first object is made.
import Foundation
import ObjectiveC

public typealias _ComparisonPredicate = NSComparisonPredicate
public typealias _PredicateExpression = NSExpression

func _names(_ type: AnyClass) -> (short: String, full: String) {
  let full = NSStringFromClass(type)
  return full.hasPrefix("_Tt") ? ("\(type)", String(reflecting: type)) : (full.split(separator: ".").last.map(String.init) ?? full, full)
}

/// Apple's initializer isn't `required`, so apps override it without that word. Only Objective-C can still call it for a class that it gets.
@objc private protocol Making { @objc(initWithEntity:insertIntoManagedObjectContext:) init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) }
extension NSManagedObject {
  static func _make(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) -> NSManagedObject {
    unsafeBitCast(self as AnyClass, to: (any Making.Type).self).init(entity: entity, insertInto: context) as! NSManagedObject
  }
}

@objc private protocol MakingInContext { @objc(initWithContext:) init(context: NSManagedObjectContext) }
extension NSManagedObject {
  /// What simbuild writes for `self.init(context: context)` where `self` is some subclass. Swift allows that only for classes from
  /// Objective-C and for initializers that are `required`.
  public static func _made(context: NSManagedObjectContext) -> Self {
    unsafeDowncast(unsafeBitCast(self as AnyClass, to: (any MakingInContext.Type).self).init(context: context), to: self)
  }
}

private let lock = NSLock()
nonisolated(unsafe) private var ready: Set<ObjectIdentifier> = []

extension NSManagedObject {
  class func installManagedMethods() {
    lock.withLock {
      var type: AnyClass = self
      while type != NSManagedObject.self, ready.insert(ObjectIdentifier(type)).inserted, let parent = class_getSuperclass(type) { install(type); type = parent }
    }
  }
}

private typealias Object = NSManagedObject
private func add(_ type: AnyClass, _ name: String, _ block: Any, _ encoding: String) {
  class_addMethod(type, sel_registerName(name), imp_implementationWithBlock(block as AnyObject), encoding)
}

private func install(_ type: AnyClass) {
  var count: UInt32 = 0
  guard let list = class_copyPropertyList(type, &count) else { return }
  defer { free(list) }
  for i in 0..<Int(count) {
    let attributes = property_getAttributes(list[i]).map { String(cString: $0) } ?? "", parts = attributes.split(separator: ",")
    guard parts.contains("D"), let first = parts.first, first.count > 1 else { continue }
    let name = String(cString: property_getName(list[i])), kind = first.dropFirst().first!
    let getter = parts.first { $0.hasPrefix("G") }.map { String($0.dropFirst()) } ?? name
    let capital = name.prefix(1).uppercased() + name.dropFirst(), setter = parts.first { $0.hasPrefix("S") }.map { String($0.dropFirst()) } ?? "set\(capital):"
    // primitiveName is the value of name, read and written without telling anyone.
    let isPrimitive = name.hasPrefix("primitive") && name.count > 9, key = isPrimitive ? name.dropFirst(9).prefix(1).lowercased() + name.dropFirst(10) : name
    let read: (Object) -> Any? = isPrimitive ? { $0.primitiveValue(forKey: key) } : { object in
      guard object.entity.propertiesByName[key] != nil else { fatalError("The entity \(object.entity.name ?? "") has no property \(key), which \(Swift.type(of: object)) declares with @NSManaged.") }
      return object.value(forKey: key)
    }
    let write: (Object, Any?) -> Void = isPrimitive ? { $0.setPrimitiveValue($1, forKey: key) } : { $0.setValue($1, forKey: key) }
    func number(_ object: Object) -> NSNumber? { let value = read(object); return value as? NSNumber ?? (value as? Date).map { NSNumber(value: $0.timeIntervalSinceReferenceDate) } }
    func scalar<T>(_ get: Any, _ set: Any, _: T.Type) { add(type, getter, get, "\(kind)@:"); add(type, setter, set, "v@:\(kind)") }
    switch kind {
    case "@":
      add(type, getter, { read($0).map { $0 as AnyObject } } as @convention(block) (Object) -> AnyObject?, "@@:")
      add(type, setter, { write($0, $1) } as @convention(block) (Object, AnyObject?) -> Void, "v@:@")
      if !isPrimitive { relationship(type, String(capital)) }
    case "q": scalar({ number($0)?.int64Value ?? 0 } as @convention(block) (Object) -> Int64, { write($0, NSNumber(value: $1)) } as @convention(block) (Object, Int64) -> Void, Int64.self)
    case "i": scalar({ number($0)?.int32Value ?? 0 } as @convention(block) (Object) -> Int32, { write($0, NSNumber(value: $1)) } as @convention(block) (Object, Int32) -> Void, Int32.self)
    case "s": scalar({ number($0)?.int16Value ?? 0 } as @convention(block) (Object) -> Int16, { write($0, NSNumber(value: $1)) } as @convention(block) (Object, Int16) -> Void, Int16.self)
    case "B", "c", "C": scalar({ number($0)?.boolValue ?? false } as @convention(block) (Object) -> Bool, { write($0, NSNumber(value: $1)) } as @convention(block) (Object, Bool) -> Void, Bool.self)
    case "d": scalar({ number($0)?.doubleValue ?? 0 } as @convention(block) (Object) -> Double, { write($0, NSNumber(value: $1)) } as @convention(block) (Object, Double) -> Void, Double.self)
    case "f": scalar({ number($0)?.floatValue ?? 0 } as @convention(block) (Object) -> Float, { write($0, NSNumber(value: $1)) } as @convention(block) (Object, Float) -> Void, Float.self)
    default: break
    }
  }
}

/// The functions that change a relationship, under the names that Xcode gives them.
private func relationship(_ type: AnyClass, _ name: String) {
  let one: (String) -> @convention(block) (Object, AnyObject) -> Void = { verb in { $0._changeManagedRelationship(verb + name, ["_": $1]) } }
  for (selector, verb) in [("add\(name)Object:", "addTo"), ("add\(name):", "addTo"), ("remove\(name)Object:", "removeFrom"), ("remove\(name):", "removeFrom")] { add(type, selector, one(verb), "v@:@") }
  add(type, "insertObject:in\(name)AtIndex:", { $0._changeManagedRelationship("insertInto" + name, ["_": $1, "at": $2]) } as @convention(block) (Object, AnyObject, Int) -> Void, "v@:@q")
  add(type, "removeObjectFrom\(name)AtIndex:", { $0._changeManagedRelationship("removeFrom" + name, ["at": $1]) } as @convention(block) (Object, Int) -> Void, "v@:q")
  add(type, "insert\(name):atIndexes:", { $0._changeManagedRelationship("insertInto" + name, ["_": $1, "at": $2]) } as @convention(block) (Object, AnyObject, NSIndexSet) -> Void, "v@:@@")
  add(type, "remove\(name)AtIndexes:", { $0._changeManagedRelationship("removeFrom" + name, ["at": $1]) } as @convention(block) (Object, NSIndexSet) -> Void, "v@:@")
  add(type, "replaceObjectIn\(name)AtIndex:withObject:", { $0._changeManagedRelationship("replace" + name, ["at": $1, "with": $2]) } as @convention(block) (Object, Int, AnyObject) -> Void, "v@:q@")
  add(type, "replace\(name)AtIndexes:with\(name):", { $0._changeManagedRelationship("replace" + name, ["at": $1, "with": $2]) } as @convention(block) (Object, NSIndexSet, AnyObject) -> Void, "v@:@@")
}

/// What frameworks/ calls an object that answers for many. GNUstep's expressions only need its value(forKey:).
protocol _KeyValueGroup { var _members: [Any] { get } }

extension NSPredicate {
  /// GNUstep compares with isEqual:, so an object is not the same as its ID, or as itself in another context. A request takes both for the object.
  func _withObjects(of context: NSManagedObjectContext) -> NSPredicate {
    if let predicate = self as? NSCompoundPredicate, let parts = predicate.subpredicates as? [NSPredicate] {
      let new = parts.map { $0._withObjects(of: context) }
      return zip(parts, new).allSatisfy { $0 === $1 } ? self : NSCompoundPredicate(type: predicate.compoundPredicateType, subpredicates: new)
    }
    guard let predicate = self as? NSComparisonPredicate, predicate.predicateOperatorType != .customSelector else { return self }
    let left = predicate.leftExpression, right = predicate.rightExpression
    // objectID is a value of its own.
    guard ![left, right].contains(where: { $0.expressionType == .keyPath && $0.keyPath.hasSuffix("objectID") }) else { return self }
    let a = left._withObjects(of: context), b = right._withObjects(of: context)
    if a == nil && b == nil { return self }
    return NSComparisonPredicate(leftExpression: a ?? left, rightExpression: b ?? right, modifier: predicate.comparisonPredicateModifier, type: predicate.predicateOperatorType, options: predicate.options)
  }
}
extension NSExpression {
  fileprivate func _withObjects(of context: NSManagedObjectContext) -> NSExpression? {
    func object(_ value: Any) -> NSManagedObject? {
      if let id = value as? NSManagedObjectID { return context.object(with: id) }
      guard let object = value as? NSManagedObject, object.managedObjectContext !== context, object.managedObjectContext != nil else { return nil }
      return context.object(with: object.objectID)
    }
    // GNUstep says that SELF is a constant too.
    guard expressionType == .constantValue, self !== NSExpression.expressionForEvaluatedObject() else { return nil }
    let value: Any? = constantValue
    guard let value else { return nil }
    if let object = object(value) { return NSExpression(forConstantValue: object) }
    let items: [Any]? = (value as? NSArray).map { $0.map { $0 } } ?? (value as? NSSet)?.allObjects ?? (value as? NSOrderedSet)?.array
    guard let items, items.contains(where: { object($0) != nil }) else { return nil }
    return NSExpression(forConstantValue: items.map { object($0) ?? $0 } as NSArray)
  }
}

/// What NSFetchedResultsController in CoreDataRequests.m asks of the class that does its work
extension Results {
  @objc(initWithRequest:context:path:controller:) convenience init(_ request: _NSFetchRequestBase, _ context: NSManagedObjectContext, _ path: String?, _ controller: NSFetchedResultsController<any NSFetchRequestResult>) {
    self.init(request, context, path); kept = controller
  }
  @objc var shownSections: [Section]? { sections }
  @objc(perform:) func _perform() throws { try perform() }
}

@objc public protocol NSFetchedResultsControllerDelegate: NSObjectProtocol {
  @objc optional func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>)
  @objc optional func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>)
  @objc(controller:didChangeObject:atIndexPath:forChangeType:newIndexPath:) optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange anObject: Any, at indexPath: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?)
  @objc(controller:didChangeSection:atIndex:forChangeType:) optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange sectionInfo: any NSFetchedResultsSectionInfo, atSectionIndex sectionIndex: Int, for type: NSFetchedResultsChangeType)
  @objc(controller:sectionIndexTitleForSectionName:) optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, sectionIndexTitleForSectionName sectionName: String) -> String?
  @objc(controller:didChangeContentWithDifference:) optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith diff: CollectionDifference<NSManagedObjectID>)
  @objc(controller:didChangeContentWithSnapshot:) optional func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChangeContentWith snapshot: NSDiffableDataSourceSnapshotReference)
}

// Swift sees the convenience initializers that a class in Objective-C inherits from one in Swift, but not the designated ones. A protocol's reach it.
@_silgen_name("SIMMakeManagedObject") private func make(_ type: AnyObject, _ entity: NSEntityDescription, _ context: NSManagedObjectContext?) -> Unmanaged<AnyObject>
public protocol _NSManagedObjectMaking {}
extension NSManagedObject: _NSManagedObjectMaking {}
extension _NSManagedObjectMaking {
  public init(entity: NSEntityDescription, insertInto context: NSManagedObjectContext?) { self = make(Self.self as AnyObject, entity, context).takeRetainedValue() as! Self }
}
