import CoreData
@objc(Item) final class Item: NSManagedObject { @NSManaged var n: Int64; @NSManaged var name: String?; @NSManaged var list: List? }
@objc(List) final class List: NSManagedObject { @NSManaged var title: String?; @NSManaged var items: Set<Item>? }
func model() -> NSManagedObjectModel {
  func a(_ n: String, _ t: NSAttributeType) -> NSAttributeDescription { let a = NSAttributeDescription(); a.name = n; a.attributeType = t; a.isOptional = true; return a }
  let i = NSEntityDescription(), l = NSEntityDescription(); i.name = "Item"; i.managedObjectClassName = "Item"; l.name = "List"; l.managedObjectClassName = "List"
  let up = NSRelationshipDescription(), down = NSRelationshipDescription(); up.name = "list"; up.destinationEntity = l; up.maxCount = 1; up.isOptional = true; down.name = "items"; down.destinationEntity = i; down.maxCount = 0; down.isOptional = true; up.inverseRelationship = down; down.inverseRelationship = up
  i.properties = [a("n", .integer64AttributeType), a("name", .stringAttributeType), up]; l.properties = [a("title", .stringAttributeType), down]
  let m = NSManagedObjectModel(); m.entities = [i, l]; return m
}
extension NSManagedObject {
  static func made(in context: NSManagedObjectContext) -> Self { self._made(context: context) }  // as simbuild writes it
  convenience init(named name: String, in context: NSManagedObjectContext) { self.init(context: context); setValue(name, forKey: "name") }
}
func check(_ ok: Bool, _ w: String) { print(ok ? "ok  " : "FAIL", w) }
let c = NSPersistentContainer(name: "T", managedObjectModel: model()); let dir = FileManager.default.temporaryDirectory.appendingPathComponent("cd-\(getpid())")
try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true); c.persistentStoreDescriptions = [NSPersistentStoreDescription(url: dir.appendingPathComponent("t.sqlite"))]
c.loadPersistentStores { _, e in if let e { print("FAIL store", e) } }; c.viewContext.automaticallyMergesChangesFromParent = true
do {
  // Objects of a class that is only known while the app runs
  let type: NSManagedObject.Type = List.self, item = Item.made(in: c.viewContext), list = type._made(context: c.viewContext), named = Item(named: "x", in: c.viewContext)
  check(item.isInserted && item.entity.name == "Item" && list is List && list.entity.name == "List" && named.name == "x", "objects of an unknown class")
  c.viewContext.rollback()
}
nonisolated(unsafe) var errors = [String](); let l = NSLock(); let g = DispatchGroup()
let t0 = Date()
for i in 0..<150 { g.enter(); c.performBackgroundTask { x in defer { g.leave() }
  let list = List(context: x); list.title = "L\(i)"; for k in 0..<10 { let it = Item(context: x); it.n = Int64(i * 10 + k); it.name = "n\(k)"; it.list = list }
  do { try x.save(); let r = NSFetchRequest<Item>(entityName: "Item"); r.predicate = NSPredicate(format: "list == %@ AND n >= %d", list, i * 10 + 5); let f = try x.fetch(r); if f.count != 5 { l.withLock { errors.append("fetch \(f.count)") } } } catch { l.withLock { errors.append("\(error)") } } } }
g.wait(); check(errors.isEmpty, "150 background saves \(errors.prefix(3)) \(Int(-t0.timeIntervalSinceNow * 1000)) ms")
let v = c.viewContext; check((try? v.count(for: NSFetchRequest<Item>(entityName: "Item"))) == 1500, "all are there")
let contexts = (0..<8).map { _ in c.newBackgroundContext() }; await withTaskGroup(of: Void.self) { t in for i in 0..<400 { t.addTask { let x = contexts[i % 8]; do { try await x.perform { let r = NSFetchRequest<List>(entityName: "List"); r.predicate = NSPredicate(format: "title == %@", "L\(i % 150)"); let o = try x.fetch(r); if o.first?.items?.count != 10 { l.withLock { errors.append("items \(o.count) \(o.first?.items?.count ?? -1)") } } } } catch { l.withLock { errors.append("\(error)") } } } } }
check(errors.isEmpty, "400 fetches in 8 contexts \(errors.prefix(3))"); try? FileManager.default.removeItem(at: dir)
