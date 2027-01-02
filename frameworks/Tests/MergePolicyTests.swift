import CoreData
import Foundation

/// Adds the counts up instead of choosing one, and lets the standard rule settle the rest
final class Adding: NSMergePolicy, @unchecked Sendable {
  var asked: [String] = []
  init() { super.init(merge: .mergeByPropertyObjectTrumpMergePolicyType) }
  override func resolve(constraintConflicts list: [NSConstraintConflict]) throws {
    try super.resolve(constraintConflicts: list); asked.append("constraint")
    for conflict in list { guard let old = conflict.databaseObject, let new = conflict.conflictingObjects.first else { continue }; old.setValue((old.value(forKey: "count") as! Int) + (new.value(forKey: "count") as! Int), forKey: "count") }
  }
  override func resolve(optimisticLockingConflicts list: [NSMergeConflict]) throws {
    try super.resolve(optimisticLockingConflicts: list); asked.append("row")
    for conflict in list { conflict.sourceObject.setValue("\(conflict.persistedSnapshot?["title"] ?? "")+\(conflict.objectSnapshot?["title"] ?? "")", forKey: "title") }
  }
}
final class Refusing: NSMergePolicy, @unchecked Sendable { init() { super.init(merge: .errorMergePolicyType) } }

@main struct MergePolicyTests {
  static func main() throws {
    let item = NSEntityDescription(), model = NSManagedObjectModel(); item.name = "Item"
    func attribute(_ name: String, _ type: NSAttributeType) -> NSAttributeDescription { let a = NSAttributeDescription(); a.name = name; a.attributeType = type; a.isOptional = true; return a }
    item.properties = [attribute("name", .stringAttributeType), attribute("title", .stringAttributeType), attribute("count", .integer64AttributeType)]; item.uniquenessConstraints = [["name"]]; model.entities = [item]
    let c = NSPersistentContainer(name: "Policy", managedObjectModel: model), d = NSPersistentStoreDescription(); d.type = NSInMemoryStoreType; c.persistentStoreDescriptions = [d]; c.loadPersistentStores { check($1 == nil, "opened") }
    func made(_ context: NSManagedObjectContext, _ name: String, _ count: Int, _ title: String) -> NSManagedObject { let o = NSEntityDescription.insertNewObject(forEntityName: "Item", into: context); o.setValue(name, forKey: "name"); o.setValue(count, forKey: "count"); o.setValue(title, forKey: "title"); return o }
    let first = c.newBackgroundContext(), second = c.newBackgroundContext(), policy = Adding(); second.mergePolicy = policy
    try first.performAndWait { _ = made(first, "a", 2, "one"); try first.save() }
    func all(_ context: NSManagedObjectContext) throws -> [NSManagedObject] { try context.fetch(NSFetchRequest<NSManagedObject>(entityName: "Item")) }

    try second.performAndWait { _ = made(second, "a", 5, "two"); try second.save(); same(policy.asked, ["constraint"], "asked"); let left = try all(second); same(left.count, 1, "one is left"); same(left.first?.value(forKey: "count") as? Int, 7, "with both counts"); same(left.first?.value(forKey: "title") as? String, "two", "and the new title") }
    let fresh = c.newBackgroundContext(); try fresh.performAndWait { same(try all(fresh).first?.value(forKey: "count") as? Int, 7, "in the store") }

    // Somebody else changed the row
    let third = c.newBackgroundContext(); third.mergePolicy = policy; policy.asked = []
    let mine = try third.performAndWait { let o = try all(third).first!; o.setValue("mine", forKey: "title"); return o }
    try fresh.performAndWait { try all(fresh).first!.setValue("theirs", forKey: "title"); try fresh.save() }
    try third.performAndWait { try third.save(); same(policy.asked, ["row"], "asked about the row"); same(mine.value(forKey: "title") as? String, "theirs+mine", "both titles") }
    policy.asked = []; try third.performAndWait { mine.setValue("quiet", forKey: "title"); try third.save() }; same(policy.asked, [], "not without a conflict")

    let strict = c.newBackgroundContext(); strict.mergePolicy = Refusing()
    strict.performAndWait { _ = made(strict, "a", 1, "x"); do { try strict.save(); check(false, "refused") } catch { same((error as NSError).code, NSManagedObjectConstraintMergeError, "refused"); check(strict.hasChanges, "nothing is lost") } }
    finish("Merge policies")
  }
}
