import CoreData
import Foundation

@main struct CoreDataHistoryTests {
  static func model() -> NSManagedObjectModel {
    func attribute(_ name: String, _ type: NSAttributeType, keeps: Bool = false) -> NSAttributeDescription { let a = NSAttributeDescription(); a.name = name; a.attributeType = type; a.isOptional = true; a.preservesValueInHistoryOnDeletion = keeps; return a }
    let note = NSEntityDescription(), folder = NSEntityDescription(), model = NSManagedObjectModel(); note.name = "Note"; folder.name = "Folder"
    let to = NSRelationshipDescription(), from = NSRelationshipDescription()
    to.name = "folder"; to.destinationEntity = folder; to.maxCount = 1; to.isOptional = true; to.deleteRule = .nullifyDeleteRule; to.inverseRelationship = from
    from.name = "notes"; from.destinationEntity = note; from.maxCount = 0; from.isOptional = true; from.deleteRule = .nullifyDeleteRule; from.inverseRelationship = to
    note.properties = [attribute("title", .stringAttributeType), attribute("key", .UUIDAttributeType, keeps: true), attribute("count", .integer64AttributeType, keeps: true), to]; folder.properties = [attribute("name", .stringAttributeType), from]
    model.entities = [note, folder]; return model
  }
  static let shared = model()
  static func open(_ url: URL, tracks: Bool = true) throws -> NSPersistentContainer {
    let c = NSPersistentContainer(name: "History", managedObjectModel: shared), d = NSPersistentStoreDescription(url: url); d.shouldAddStoreAsynchronously = false
    if tracks { d.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey); d.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey) }
    c.persistentStoreDescriptions = [d]; var problem: (any Error)?; c.loadPersistentStores { problem = $1 }; if let problem { throw problem }; return c
  }
  static func main() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("history-\(getpid())"); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("a.sqlite"), key = UUID()
    var c = try open(url), context = c.viewContext; nonisolated(unsafe) var tokens: [NSPersistentHistoryToken] = []
    let seen = NotificationCenter.default.addObserver(forName: .NSPersistentStoreRemoteChange, object: nil, queue: nil) { if let t = $0.userInfo?[NSPersistentHistoryTokenKey] as? NSPersistentHistoryToken { tokens.append(t) } }
    func read(_ request: NSPersistentHistoryChangeRequest) throws -> [NSPersistentHistoryTransaction] { (try context.execute(request) as? NSPersistentHistoryResult)?.result as? [NSPersistentHistoryTransaction] ?? [] }
    same(try read(.fetchHistory(after: nil as NSPersistentHistoryToken?)).count, 0, "nothing yet"); let start = c.persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil); check(start != nil, "a token from the start")

    // Insert, update, delete
    context.name = "view"; context.transactionAuthor = "app"
    let note = NSEntityDescription.insertNewObject(forEntityName: "Note", into: context); note.setValue("one", forKey: "title"); note.setValue(key, forKey: "key"); note.setValue(7, forKey: "count"); try context.save()
    note.setValue("two", forKey: "title"); context.transactionAuthor = "widget"; try context.save()
    let middle = c.persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil)!
    context.delete(note); context.transactionAuthor = nil; try context.save()
    var all = try read(.fetchHistory(after: start)); same(all.count, 3, "three saves"); same(all.map(\.author), ["app", "widget", nil], "who"); same(all.first?.contextName, "view", "from where"); same(all.map(\.transactionNumber), [1, 2, 3], "numbers")
    let changes = all.compactMap { $0.changes?.first }; same(changes.map(\.changeType), [.insert, .update, .delete], "what"); same(changes.map(\.changedObjectID).allSatisfy { $0 == note.objectID }, true, "which")
    same(changes[1].updatedProperties?.map(\.name), ["title"], "what changed in it"); same(changes[2].tombstone?["key"] as? UUID, key, "its key is left"); same((changes[2].tombstone?["count"] as? NSNumber)?.intValue, 7, "and its count"); check(changes[2].tombstone?["title"] == nil, "not its title")
    check(changes[0].transaction === all[0], "belongs to its save"); check(abs(all[2].timestamp.timeIntervalSinceNow) < 5, "when"); same(tokens.count, 3, "announced"); same(tokens.last, all.last?.token, "with its token")

    // After a token, a date and a transaction; a token that was archived
    let data = try NSKeyedArchiver.archivedData(withRootObject: middle, requiringSecureCoding: true), back = try NSKeyedUnarchiver.unarchivedObject(ofClass: NSPersistentHistoryToken.self, from: data)
    same(back, middle, "archived"); same(try read(.fetchHistory(after: back)).map(\.transactionNumber), [3], "after a token"); same(try read(.fetchHistory(after: all[0])).count, 2, "after a transaction")
    same(try read(.fetchHistory(after: Date(timeIntervalSinceNow: -60))).count, 3, "after a date"); same(try read(.fetchHistory(after: Date(timeIntervalSinceNow: 60))).count, 0, "after now")
    let asked = NSPersistentHistoryTransaction.fetchRequest!; asked.predicate = NSPredicate(format: "author != %@", "app"); same(try read(.fetchHistory(withFetch: asked)).map(\.transactionNumber), [2, 3], "by its author")
    let request = NSPersistentHistoryChangeRequest.fetchHistory(after: start); request.resultType = .changesOnly; let only = (try context.execute(request) as? NSPersistentHistoryResult)?.result as? [NSPersistentHistoryChange]; same(only?.count, 3, "changes alone"); same(only?.first?.transaction?.author, "app", "still know their save")
    request.resultType = .count; same((try context.execute(request) as? NSPersistentHistoryResult)?.result as? Int, 3, "how many")

    // Another context follows
    let other = c.newBackgroundContext(); let named = NSEntityDescription.insertNewObject(forEntityName: "Folder", into: context); named.setValue("a", forKey: "name"); try context.save()
    let there = other.performAndWait { let o = other.object(with: named.objectID); _ = o.value(forKey: "name"); return o }; named.setValue("b", forKey: "name"); try context.save()
    let last = try read(.fetchHistory(after: middle)).last!; other.performAndWait { other.mergeChanges(fromContextDidSave: last.objectIDNotification()); same(there.value(forKey: "name") as? String, "b", "merged") }

    // Batches
    let before = c.persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil); context.transactionAuthor = "batch"
    try context.execute(NSBatchInsertRequest(entityName: "Note", objects: [["title": "x", "key": key], ["title": "y"]])); let update = NSBatchUpdateRequest(entityName: "Note"); update.propertiesToUpdate = ["count": 3]; try context.execute(update)
    try context.execute(NSBatchDeleteRequest(fetchRequest: NSFetchRequest<any NSFetchRequestResult>(entityName: "Note"))); all = try read(.fetchHistory(after: before))
    same(all.map { $0.changes?.count }, [2, 2, 2], "batches"); same(all.map { $0.changes?.first?.changeType }, [.insert, .update, .delete], "their kinds"); same(all.map(\.author), ["batch", "batch", "batch"], "their author"); check(all[2].changes!.contains { $0.tombstone?["key"] as? UUID == key }, "left by a batch")

    // After a restart
    c = try open(url); context = c.viewContext; same(try read(.fetchHistory(after: before)).count, 3, "still there"); same(try read(.fetchHistory(after: before))[2].changes?.first?.changedObjectID.entity.name, "Note", "with their entities")
    // Clearing up
    let now = c.persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil)!; try context.execute(NSPersistentHistoryChangeRequest.deleteHistory(before: now)); same(try read(.fetchHistory(after: nil as NSPersistentHistoryToken?)).count, 1, "the last one stays"); same(try read(.fetchHistory(after: now)).count, 0, "nothing new")
    do { _ = try read(.fetchHistory(after: start)); check(false, "expired") } catch { same((error as NSError).code, NSPersistentHistoryTokenExpiredError, "expired") }
    try context.execute(NSPersistentHistoryChangeRequest.deleteHistory(before: Date(timeIntervalSinceNow: 60))); same(try read(.fetchHistory(after: nil as NSPersistentHistoryToken?)).count, 0, "all gone"); same(try read(.fetchHistory(after: now)).count, 0, "and no complaint")

    // Without tracking
    c = try open(folder.appendingPathComponent("b.sqlite"), tracks: false); context = c.viewContext; _ = NSEntityDescription.insertNewObject(forEntityName: "Note", into: context); try context.save()
    same(try read(.fetchHistory(after: nil as NSPersistentHistoryToken?)).count, 0, "not kept"); same(c.persistentStoreCoordinator.currentPersistentHistoryToken(fromStores: nil), nil, "no token"); NotificationCenter.default.removeObserver(seen)
    finish("CoreData history")
  }
}
