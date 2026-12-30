// The part of frameworks/Sources/CoreData that needs Objective-C: @NSManaged as the compiler does it. Such properties and functions are
// Objective-C methods without code. Each class gets them when its first object is made.
import Foundation
import ObjectiveC

public typealias _ComparisonPredicate = NSComparisonPredicate
public typealias _PredicateExpression = NSExpression
public protocol _KeyValueReadable: AnyObject { func value(forKey key: String) -> Any? }
public protocol _PredicateComparable { var _predicateValue: AnyHashable { get } }
extension NSPredicate { var _parsed: NSPredicate { self } }
extension NSSortDescriptor { func _order(_ a: Any, _ b: Any) -> ComparisonResult { compare(a, to: b) } }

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
