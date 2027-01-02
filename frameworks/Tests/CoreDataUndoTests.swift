import CoreData
import Foundation

@main struct CoreDataUndoTests {
  static func main() throws {
    let note = NSEntityDescription(), folder = NSEntityDescription(), model = NSManagedObjectModel(); note.name = "Note"; folder.name = "Folder"
    let to = NSRelationshipDescription(), from = NSRelationshipDescription()
    to.name = "folder"; to.destinationEntity = folder; to.maxCount = 1; to.isOptional = true; to.deleteRule = .nullifyDeleteRule; to.inverseRelationship = from
    from.name = "notes"; from.destinationEntity = note; from.maxCount = 0; from.isOptional = true; from.deleteRule = .cascadeDeleteRule; from.inverseRelationship = to
    let title = NSAttributeDescription(), name = NSAttributeDescription(); title.name = "title"; title.attributeType = .stringAttributeType; title.isOptional = true; name.name = "name"; name.attributeType = .stringAttributeType; name.isOptional = true
    note.properties = [title, to]; folder.properties = [name, from]; model.entities = [note, folder]
    let place = FileManager.default.temporaryDirectory.appendingPathComponent("undo-\(getpid())"); defer { try? FileManager.default.removeItem(at: place) }
    let c = NSPersistentContainer(name: "Undo", managedObjectModel: model); c.persistentStoreDescriptions = [NSPersistentStoreDescription(url: place.appendingPathComponent("a.sqlite"))]; c.loadPersistentStores { check($1 == nil, "opened") }
    let context = c.viewContext, undo = UndoManager(); check(context.undoManager == nil, "none at first, as on iOS"); undo.groupsByEvent = false; context.undoManager = undo
    func step(_ work: () throws -> Void) rethrows { undo.beginUndoGrouping(); try work(); undo.endUndoGrouping() }
    func stored(_ entity: String) throws -> Int { let other = c.newBackgroundContext(); return try other.performAndWait { try other.count(for: NSFetchRequest<any NSFetchRequestResult>(entityName: entity)) } }
    func titles() throws -> [String] { try context.fetch(NSFetchRequest<NSManagedObject>(entityName: "Note")).compactMap { $0.value(forKey: "title") as? String }.sorted() }

    // New and changed objects
    var a: NSManagedObject!; step { a = NSEntityDescription.insertNewObject(forEntityName: "Note", into: context); a.setValue("one", forKey: "title") }; check(undo.canUndo, "something to undo")
    step { a.setValue("two", forKey: "title"); a.setValue("three", forKey: "title") }
    context.undo(); same(a.value(forKey: "title") as? String, "one", "a value"); context.redo(); same(a.value(forKey: "title") as? String, "three", "and again")
    context.undo(); context.undo(); same(try titles(), [], "not made"); check(!context.hasChanges, "nothing to save"); context.redo(); context.redo(); same(try titles(), ["three"], "made again")

    // After saving
    try context.save(); step { a.setValue("four", forKey: "title") }; try context.save(); context.undo(); same(a.value(forKey: "title") as? String, "three", "past a save"); check(context.hasChanges, "to save"); try context.save(); context.refresh(a, mergeChanges: false); same(a.value(forKey: "title") as? String, "three", "saved")
    context.undo(); context.undo(); try context.save(); same(try stored("Note"), 0, "taken out of the store"); context.redo(); try context.save(); same(try stored("Note"), 1, "and put back")

    // Relationships, and what goes along with a deletion
    undo.removeAllActions(); let box = NSEntityDescription.insertNewObject(forEntityName: "Folder", into: context); box.setValue("box", forKey: "name"); let b = NSEntityDescription.insertNewObject(forEntityName: "Note", into: context); b.setValue("b", forKey: "title"); undo.disableUndoRegistration(); context.processPendingChanges(); undo.enableUndoRegistration(); check(!undo.canUndo, "not while it's off")
    step { box.setValue(NSSet(array: [a!, b]), forKey: "notes") }; same((b.value(forKey: "folder") as? NSManagedObject), box, "both sides"); context.undo(); check(b.value(forKey: "folder") == nil, "both sides back"); same((box.value(forKey: "notes") as? NSSet)?.count, 0, "none in it"); context.redo(); same((box.value(forKey: "notes") as? NSSet)?.count, 2, "two again"); try context.save()
    step { context.delete(box) }; same(try titles(), [], "gone with it"); context.undo(); same(try titles().count, 2, "back with it"); same((a.value(forKey: "folder") as? NSManagedObject)?.value(forKey: "name") as? String, "box", "and in it"); check(!context.deletedObjects.contains(box), "not deleted")
    context.redo(); try context.save(); same(try stored("Note"), 0, "saved as gone"); context.undo(); try context.save(); same(try stored("Note"), 2, "back after a save"); same(try stored("Folder"), 1, "the folder too")
    let other = c.newBackgroundContext(); try other.performAndWait { let box = try other.fetch(NSFetchRequest<NSManagedObject>(entityName: "Folder")).first; same((box?.value(forKey: "notes") as? NSSet)?.count, 2, "still together"); same(box?.value(forKey: "name") as? String, "box", "with its name") }

    // Told to those who watch, and forgotten
    nonisolated(unsafe) var told = 0; nonisolated(unsafe) let watched: NSManagedObject = b; let seen = NotificationCenter.default.addObserver(forName: .NSManagedObjectContextObjectsDidChange, object: context, queue: nil) { if ($0.userInfo?[NSUpdatedObjectsKey] as? Set<NSManagedObject>)?.contains(watched) == true { told += 1 } }
    step { b.setValue("c", forKey: "title") }; context.undo(); same(told, 2, "told"); NotificationCenter.default.removeObserver(seen)
    step { b.setValue("d", forKey: "title") }; context.rollback(); check(!undo.canUndo, "rolling back forgets"); step { b.setValue("e", forKey: "title") }; context.reset(); check(!undo.canUndo, "resetting too")

    // By event, without groups of one's own
    let new = NSEntityDescription.insertNewObject(forEntityName: "Folder", into: context); new.setValue("x", forKey: "name"); context.undoManager = nil; undo.groupsByEvent = true; context.undoManager = undo; new.setValue("y", forKey: "name"); undo.undo(); same(new.value(forKey: "name") as? String, "x", "by event"); check(undo.canRedo, "to redo"); undo.redo(); same(new.value(forKey: "name") as? String, "y", "redone")
    finish("CoreData undo")
  }
}
