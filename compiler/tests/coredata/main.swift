import CoreData
import Notes

final class Child: Note { @NSManaged var extra: String? }
func attribute(_ name: String, _ type: NSAttributeType, _ value: Any? = nil) -> NSAttributeDescription {
  let a = NSAttributeDescription(); a.name = name; a.attributeType = type; a.defaultValue = value; return a
}
let note = NSEntityDescription(), child = NSEntityDescription(), model = NSManagedObjectModel()
note.name = "Note"; note.managedObjectClassName = "Note"; child.name = "Child"; child.managedObjectClassName = NSStringFromClass(Child.self)
note.properties = [attribute("title", .stringAttributeType), attribute("views", .integer64AttributeType, 0), attribute("pinned", .booleanAttributeType, false), attribute("day", .dateAttributeType)]
child.properties = [attribute("extra", .stringAttributeType)]; note.subentities = [child]
model.entities = [note, child]
let container = NSPersistentContainer(name: "Notes", managedObjectModel: model)
container.persistentStoreDescriptions[0].type = NSInMemoryStoreType
container.loadPersistentStores { precondition($1 == nil) }
let context = container.viewContext
print(TryNotes(context))
// The same class from Swift, with the request that Objective-C makes
let request: NSFetchRequest<Note> = Note.fetchRequest()
request.predicate = NSPredicate(format: "views < 5"); request.fetchLimit = 5
let found = try context.fetch(request)
precondition(found.count == 1 && found[0].title == "a" && found[0].views == 3 && type(of: found[0]) == Note.self)
let new = Note(context: context); new.title = "from Swift"
let made = Note(entity: note, insertInto: nil); precondition(made.entity.name == "Note" && made.managedObjectContext == nil)
let last = Child(context: context); last.title = "child"; last.extra = "more"
precondition(new.awakened == 1 && last.awakened == 1 && new.entity.name == "Note" && last.entity.name == "Child")
try context.save()
let all = try context.fetch(Note.fetchRequest())
precondition(all.count == 3 && (all.compactMap { $0 as? Child }.first?.extra) == "more")
// An object's ID stands for the object, and so does the same object in another context
func count(_ predicate: NSPredicate, in context: NSManagedObjectContext) throws -> Int { let r: NSFetchRequest<Note> = Note.fetchRequest(); r.predicate = predicate; return try context.count(for: r) }
let other = container.newBackgroundContext()
for (predicate, n) in [(NSPredicate(format: "SELF == %@", new.objectID), 1), (NSPredicate(format: "SELF == %@", new), 1), (NSPredicate(format: "SELF != %@", new.objectID), 2), (NSPredicate(format: "SELF IN %@", [new.objectID, last.objectID]), 2),
                       (NSCompoundPredicate(andPredicateWithSubpredicates: [NSPredicate(format: "SELF == %@", new.objectID), NSPredicate(format: "title == 'child'")]), 0)] {
  precondition(try! count(predicate, in: context) == n && other.performAndWait { try! count(predicate, in: other) } == n, "\(predicate)")
}
let titled = try context.noteTitled("from Swift")
precondition(titled === new)
let results = NSFetchedResultsController(fetchRequest: { let r = Note.fetchRequest(); r.sortDescriptors = [NSSortDescriptor(key: "title", ascending: true)]; return r }(), managedObjectContext: context, sectionNameKeyPath: nil, cacheName: nil)
final class Watcher<T: NSFetchRequestResult>: NSObject, NSFetchedResultsControllerDelegate {
  var seen: [String] = []
  func controllerDidChangeContent(_ controller: NSFetchedResultsController<NSFetchRequestResult>) { seen.append("end \(controller === results)") }
  func controller(_ controller: NSFetchedResultsController<NSFetchRequestResult>, didChange object: Any, at from: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?) { seen.append("\(type == .delete) \(from!)") }
  func controller(_ controller: NSFetchedResultsController<NSFetchRequestResult>, didChangeContentWith diff: CollectionDifference<NSManagedObjectID>) { seen.append("removed \(diff.removals.count), added \(diff.insertions.count)") }
  func controller(_ controller: NSFetchedResultsController<NSFetchRequestResult>, didChangeContentWith snapshot: NSDiffableDataSourceSnapshotReference) { seen.append("\(snapshot.numberOfItems)") }
}
let watcher = Watcher<Note>()
results.delegate = watcher
try results.performFetch()
precondition(results.fetchedObjects?.map(\.title) == ["a", "child", "from Swift"])
context.delete(new); try context.save()
precondition(results.fetchedObjects?.count == 2)
precondition(watcher.seen == ["3", "true [0, 2]", "removed 1, added 0", "2", "end true"], "\(watcher.seen)")
final class Counter: NSObject, NSFetchedResultsControllerDelegate {
  var changes: [Int] = []
  func controller(_ controller: NSFetchedResultsController<NSFetchRequestResult>, didChangeContentWith diff: CollectionDifference<NSManagedObjectID>) { changes.append(diff.count) }
}
let counter = Counter(); results.delegate = counter
let more = Note(context: context); more.title = "z"; context.processPendingChanges()
precondition(counter.changes == [1], "\(counter.changes)")
context.delete(more); try context.save()
print("ok Objective-C's stored classes in Swift")
// An observer the way Objective-C adds it, which RxSwift uses too
final class Seen: NSObject {
  var titles: [String?] = []
  override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { titles.append(change?[.newKey] as? String) }
}
let seen = Seen(); last.addObserver(seen, forKeyPath: "title", options: .new, context: nil); last.title = "renamed"; last.extra = "x"
last.removeObserver(seen, forKeyPath: "title"); last.title = "unseen"
precondition(seen.titles == ["renamed"], "\(seen.titles)")
print("ok observing a stored object")
// <sqlite3.h> in a header is the module SQLite3, so its library comes along.
precondition(sqlite3_threadsafe() > 0)
print("ok SQLite through a header")
