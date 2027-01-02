import CoreData
import Foundation

public class Author: NSManagedObject { nonisolated(unsafe) static var log: [String] = []
  public override func awakeFromInsert() { super.awakeFromInsert(); setPrimitiveValue(Date(timeIntervalSinceReferenceDate: 5), forKey: "born") }
  public override func awakeFromFetch() { Self.log.append("fetch") }
  public override func willSave() { Self.log.append("willSave") }
  public override func didSave() { Self.log.append("didSave") } }
public class Book: NSManagedObject {}
public class Genre: NSManagedObject {}
public class Chapter: NSManagedObject {}
public class Comic: Book {}
extension Author {
  public class func fetchRequest() -> NSFetchRequest<Author> { NSFetchRequest<Author>(entityName: "Author") }
  @_NSManaged public var name: String?
  @_NSManaged public var born: Date?
  @_NSManaged public var rating: Double
  @_NSManaged public var books: NSSet?
  @_NSManagedFunction public func addToBooks(_ value: Book)
  @_NSManagedFunction public func removeFromBooks(_ value: Book)
  @_NSManagedFunction public func addToBooks(_ values: NSSet)
}
extension Book {
  public class func fetchRequest() -> NSFetchRequest<Book> { NSFetchRequest<Book>(entityName: "Book") }
  @_NSManaged public var title: String?
  @_NSManaged public var pageCount: Int32
  @_NSManaged public var isRead: Bool
  @_NSManaged public var tags: [String]?
  @_NSManaged public var price: NSDecimalNumber?
  @_NSManaged public var key: UUID?
  @_NSManaged public var link: URL?
  @_NSManaged public var cover: Data?
  @_NSManaged public var titleKey: String?
  @_NSManaged public var language: String?
  @_NSManaged public var author: Author?
  @_NSManaged public var genres: Set<Genre>
  @_NSManaged public var chapters: NSOrderedSet?
  @_NSManagedFunction public func addToChapters(_ value: Chapter)
  @_NSManagedFunction public func insertIntoChapters(_ value: Chapter, at idx: Int)
  @_NSManagedFunction public func removeFromChapters(at idx: Int)
}
extension Genre { @_NSManaged public var name: String?
  @_NSManaged public var books: Set<Book>? }
extension Chapter { @_NSManaged public var name: String?
  @_NSManaged public var book: Book? }
extension Comic { @_NSManaged public var artist: String? }
extension Book: Identifiable {}

final class Watcher: NSFetchedResultsControllerDelegate {
  var log: [String] = []
  func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) { log.append("will") }
  func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) { log.append("did") }
  // Written out, because a type from an Objective-C header prints as a number.
  func word(_ type: NSFetchedResultsChangeType) -> String { switch type { case .insert: "insert"; case .delete: "delete"; case .move: "move"; case .update: "update"; @unknown default: "?" } }
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange anObject: Any, at old: IndexPath?, for type: NSFetchedResultsChangeType, newIndexPath: IndexPath?) {
    log.append("\(word(type)) \((anObject as! Book).title!) \(old.map { "\($0[0]).\($0[1])" } ?? "-") \(newIndexPath.map { "\($0[0]).\($0[1])" } ?? "-")") }
  func controller(_ controller: NSFetchedResultsController<any NSFetchRequestResult>, didChange info: any NSFetchedResultsSectionInfo, atSectionIndex index: Int, for type: NSFetchedResultsChangeType) { log.append("section \(word(type)) \(info.name) \(index)") }
}

@main struct Main {
  static let models = URL(fileURLWithPath: "Fixtures/Library.momd"), folder = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("core")
  static func container(_ name: String = "", memory: Bool = true, model: NSManagedObjectModel? = nil) -> (NSPersistentContainer, NSError?) {
    let container = NSPersistentContainer(name: "Library", managedObjectModel: model ?? NSManagedObjectModel(contentsOf: models)!)
    let description = NSPersistentStoreDescription(url: folder.appendingPathComponent(name)); if memory { description.type = NSInMemoryStoreType; description.url = nil }
    container.persistentStoreDescriptions = [description]; var problem: NSError?
    container.loadPersistentStores { problem = $1 as NSError? }; return (container, problem)
  }
  static func book(_ title: String, _ pages: Int32, _ context: NSManagedObjectContext) -> Book { let book = Book(context: context); book.title = title; book.pageCount = pages; return book }
  static func code(_ work: () throws -> Void) -> Int { do { try work(); return 0 } catch { return (error as NSError).code } }
  static func titles(_ books: [Book]) -> [String] { books.compactMap(\.title) }

  static func main() async throws {
    try? FileManager.default.removeItem(at: folder)
    try basics(); try await observing(); try relationships(); try fetching(); try merging(); try await queues(); try controller(); try migration(); try validation()
    check(NSManagedObject.description().hasSuffix("NSManagedObject"), "a class's name")
    finish("CoreData")
  }

  static func observing() async throws {
    let (container, _) = container(), context = container.viewContext, author = Author(context: context); author.name = "a"
    nonisolated(unsafe) var seen: [String?] = [], old: [String?] = []
    let watch = author.observe(\.name, options: [.initial, .old, .new]) { _, change in seen.append(change.newValue ?? nil); old.append(change.oldValue ?? nil) }
    author.name = "b"; author.rating = 3; author.name = "b"
    same(seen, ["a", "b"], "a change is told once, after it happened"); same(old, [nil, "a"], "old values"); author.name = "a"; try context.save()
    author.name = "c"; context.rollback(); try await Task.sleep(nanoseconds: 50_000_000); same(seen.last, "a", "a rollback is told")
    let count = seen.count; watch.invalidate(); author.name = "d"; same(seen.count, count, "no longer watched")
  }

  static func basics() throws {
    let (container, problem) = container("basics.sqlite", memory: false); same(problem, nil, "opened"); let context = container.viewContext
    let author = Author(context: context); same(author.born, Date(timeIntervalSinceReferenceDate: 5), "awakeFromInsert"); same(author.rating, 1.5, "default"); author.name = "Ann"
    let book = book("Émile", 300, context); book.tags = ["x", "y"]; book.price = NSDecimalNumber(string: "12.34"); let key = UUID(); book.key = key; book.link = URL(string: "https://a.b/c"); book.cover = Data([1, 2]); book.isRead = true; book.author = author
    check(book.objectID.isTemporaryID && book.isInserted && context.hasChanges, "inserted"); same(author.books?.count, 1, "other side"); same(context.insertedObjects.count, 2, "insertedObjects")
    Author.log = []; try context.save(); same(Author.log, ["willSave", "didSave"], "saving calls"); check(!book.objectID.isTemporaryID && !book.isInserted && !context.hasChanges, "saved"); same(book.titleKey, "emile", "derived")
    let uri = book.objectID.uriRepresentation(); same(uri.scheme, "x-coredata", "uri")

    let (again, _) = Self.container("basics.sqlite", memory: false); let other = again.newBackgroundContext()
    try other.performAndWait {
      let all = try other.fetch(Book.fetchRequest()); same(all.count, 1, "stored"); let read = all[0]
      check(read.isFault, "fault"); same(read.title, "Émile", "text"); check(!read.isFault, "no fault"); same(read.pageCount, 300, "number"); same(read.tags, ["x", "y"], "transformable"); same(read.price?.stringValue, "12.34", "decimal"); same(read.key, key, "uuid")
      same(read.link?.absoluteString, "https://a.b/c", "url"); same(read.cover, Data([1, 2]), "data"); same(read.isRead, true, "bool"); same(read.author?.name, "Ann", "to-one"); same((read.author?.books as? Set<Book>)?.first, read, "same object")
      let id = again.persistentStoreCoordinator.managedObjectID(forURIRepresentation: uri); same(id.flatMap { try? other.existingObject(with: $0) }, read, "by uri")
      read.title = "New"; same(read.changedValues() as? [String: String], ["title": "New"], "changedValues"); same(read.committedValues(forKeys: ["title"])["title"] as? String, "Émile", "committed"); other.rollback(); same(read.title, "Émile", "rollback"); check(!other.hasChanges, "nothing left")
      read.title = "Émile"; check(read.hasChanges && !read.hasPersistentChangedValues, "same value"); other.refresh(read, mergeChanges: false); check(read.isFault && !read.hasChanges, "refreshed")
      read.setValue(7, forKey: "pageCount"); same(read.value(forKey: "pageCount") as? Int, 7, "by name"); same(read.value(forKeyPath: "author.name") as? String, "Ann", "by path"); try other.save()
      other.delete(read.author!); try other.save(); same(try other.count(for: Book.fetchRequest()), 0, "cascade")
    }
    same(book.managedObjectContext, context, "context"); check(NSStringFromClass(Book.self).hasSuffix("Book"), "class name"); same(NSEntityDescription.entity(forEntityName: NSStringFromClass(Book.self), in: context)?.name, "Book", "entity by class name"); same(Book.entity().name, "Book", "entity()")
    let base: NSFetchRequest<NSFetchRequestResult> = Book.fetchRequest(); same(base.entityName, "Book", "general request")
  }

  static func relationships() throws {
    let (container, _) = container(), context = container.viewContext
    let a = Author(context: context), b = Author(context: context); a.name = "a"; b.name = "b"; let one = book("one", 1, context), two = book("two", 2, context)
    a.addToBooks(NSSet(array: [one, two])); same(one.author, a, "add"); b.addToBooks(one); same(a.books?.count, 1, "moved away"); same(one.author, b, "moved"); b.removeFromBooks(one); same(one.author, nil, "removed"); one.author = a
    let g = Genre(context: context), h = Genre(context: context); g.name = "g"; h.name = "h"; one.genres = [g, h]; same(g.books, [one], "many to many"); two.genres.insert(g); same(g.books?.count, 2, "insert")
    let chapters = (0..<4).map { number in let chapter = Chapter(context: context); chapter.name = "c\(number)"; return chapter }
    for chapter in chapters.prefix(3) { one.addToChapters(chapter) }; one.insertIntoChapters(chapters[3], at: 1); func order(_ book: Book) -> [String] { (book.chapters?.array as? [Chapter])?.compactMap(\.name) ?? [] }; same(order(one), ["c0", "c3", "c1", "c2"], "ordered")
    same(one.mutableOrderedSetValue(forKeyPath: "chapters").count, 4, "mutableOrderedSetValue by path")
    try context.save(); let fresh = container.newBackgroundContext()
    try fresh.performAndWait {
      let one = try fresh.existingObject(with: one.objectID) as! Book; same(order(one), ["c0", "c3", "c1", "c2"], "stored order"); same(one.genres.compactMap(\.name).sorted(), ["g", "h"], "stored many"); one.removeFromChapters(at: 0); same(order(one), ["c3", "c1", "c2"], "remove at")
      one.genres = one.genres.filter { $0.name == "h" }; try fresh.save()
    }
    context.refreshAllObjects(); same(g.books, [two], "others see it"); same(order(one), ["c3", "c1", "c2"], "others see the order")
    two.mutableSetValue(forKey: "genres").add(h); same(h.books?.count, 2, "mutableSetValue"); two.mutableSetValue(forKeyPath: "genres").remove(h); same(h.books?.count, 1, "mutableSetValue by path"); two.mutableSetValue(forKeyPath: "genres").add(h); two.genres = []
    context.delete(h); same(Self.code { try context.save() }, NSValidationRelationshipDeniedDeleteError, "deny"); context.rollback(); check(!h.isDeleted, "undeleted")
    context.delete(one); try context.save(); same(h.books?.count, 0, "nullified"); same(try context.count(for: NSFetchRequest<Chapter>(entityName: "Chapter")), 1, "cascade in order"); same(a.books?.allObjects as? [Book], [two], "nullified in one to many")
  }

  static func fetching() throws {
    let (container, _) = container(), context = container.viewContext, a = Author(context: context); a.name = "Ann"
    for number in 1...6 { let book = book("t\(number)", Int32(number * 10), context); if number < 4 { book.author = a }; book.isRead = number % 2 == 0 }
    let comic = Comic(context: context); comic.title = "comic"; comic.artist = "Al"; comic.pageCount = 5; try context.save()
    func find(_ format: String, _ arguments: Any...) throws -> [String] { let request = Book.fetchRequest(); request.predicate = NSPredicate(format: format, argumentArray: arguments); request.sortDescriptors = [NSSortDescriptor(key: "title", ascending: true)]; return titles(try context.fetch(request)) }
    same(try find("pageCount > 30"), ["t4", "t5", "t6"], "greater"); same(try find("author.name == %@ && pageCount >= %d", "Ann", 20), ["t2", "t3"], "path"); same(try find("author == %@", a), ["t1", "t2", "t3"], "object"); same(try find("author == nil && isRead == YES"), ["t4", "t6"], "nil"); same(try find("author.name != 'Ann'").count, 4, "not equal through nil")
    same(try find("title IN %@", ["t1", "t9"]), ["t1"], "in"); same(try find("title BEGINSWITH[c] 'T' AND NOT (pageCount BETWEEN {20, 60})"), ["t1"], "not"); same(try find("SELF IN %@", [comic]), ["comic"], "self"); same(try find("genres.@count == 0").count, 7, "count"); same(try find("pageCount == 10.5"), [], "fraction"); same(try find("author.books.@count == 3").count, 3, "deep count")
    let late = book("late", 35, context); same(try find("pageCount > 30 AND pageCount < 50"), ["late", "t4"], "unsaved too"); late.author = a; same(try find("author.name == 'Ann'").count, 4, "unsaved path")
    let request = Book.fetchRequest(); request.includesPendingChanges = false; same(try context.count(for: request), 7, "only saved"); request.includesPendingChanges = true; request.includesSubentities = false; same(try context.count(for: request), 7, "without children")
    request.includesSubentities = true; request.sortDescriptors = [NSSortDescriptor(key: "isRead", ascending: false), NSSortDescriptor(key: "pageCount", ascending: false)]; request.fetchLimit = 3; request.fetchOffset = 1; same(titles(try context.fetch(request)), ["t4", "t2", "t5"], "sort, limit, offset"); context.delete(late); try context.save()
    same(try context.fetch(NSFetchRequest<Comic>(entityName: "Comic")).first?.artist, "Al", "child"); check(try context.fetch(Book.fetchRequest()).contains { $0 is Comic }, "children come with parents")

    let count = NSExpressionDescription(); count.name = "count"; count.expression = NSExpression(forFunction: "count:", arguments: [NSExpression(forKeyPath: "title")]); count.expressionResultType = .integer64AttributeType
    let sum = NSExpressionDescription(); sum.name = "sum"; sum.expression = NSExpression(forFunction: "sum:", arguments: [NSExpression(forKeyPath: "pageCount")]); sum.expressionResultType = .integer32AttributeType
    let rows = NSFetchRequest<NSFetchRequestResult>(entityName: "Book"); rows.resultType = .dictionaryResultType; rows.propertiesToGroupBy = ["isRead"]; rows.propertiesToFetch = ["isRead", count, sum]; rows.sortDescriptors = [NSSortDescriptor(key: "isRead", ascending: true)]
    let groups = try context.fetch(rows) as? [[String: Any]]; same(groups?.map { $0["count"] as? Int }, [4, 3], "groups"); same(groups?.map { $0["sum"] as? Int }, [95, 120], "sums")
    let typed = NSExpressionDescription(); typed.name = "sum"; typed.expression = NSExpression(forFunction: "sum:", arguments: [NSExpression(forKeyPath: \Book.pageCount)]); typed.expressionResultType = .integer64AttributeType
    rows.propertiesToFetch = ["isRead", typed]; same((try context.fetch(rows) as? [[String: Any]])?.map { $0["sum"] as? Int }, [95, 120], "sums through a key path")
    let byName = Book.fetchRequest(); byName.sortDescriptors = [NSSortDescriptor(keyPath: \Book.title, ascending: false)]
    let byText = Book.fetchRequest(); byText.sortDescriptors = [NSSortDescriptor(key: "title", ascending: false)]
    same(titles(try context.fetch(byName)), titles(try context.fetch(byText)), "sorted by an optional property")
    rows.propertiesToGroupBy = nil; rows.propertiesToFetch = [sum]; same((try context.fetch(rows) as? [[String: Any]])?.first?["sum"] as? Int, 215, "one sum"); rows.propertiesToFetch = ["language"]; rows.returnsDistinctResults = true; rows.sortDescriptors = nil; same((try context.fetch(rows) as? [[String: Any]])?.count, 1, "distinct")
    let dictionaries = NSFetchRequest<NSDictionary>(entityName: "Author"); dictionaries.resultType = .dictionaryResultType; same(try context.fetch(dictionaries).first?["name"] as? String, "Ann", "NSDictionary")
    let ids = NSFetchRequest<NSManagedObjectID>(entityName: "Author"); ids.resultType = .managedObjectIDResultType; same(try context.fetch(ids), [a.objectID], "ids")
    let template = container.managedObjectModel.fetchRequestFromTemplate(withName: "Long", substitutionVariables: ["PAGES": 45])!; same(try context.fetch(template).count, 2, "template")

    let update = NSBatchUpdateRequest(entityName: "Book"); update.predicate = NSPredicate(format: "pageCount > 40"); update.propertiesToUpdate = ["pageCount": 40]; update.resultType = .updatedObjectIDsResultType
    let changed = (try context.execute(update) as? NSBatchUpdateResult)?.result as? [NSManagedObjectID]; same(changed?.count, 2, "batch update"); NSManagedObjectContext.mergeChanges(fromRemoteContextSave: [NSUpdatedObjectsKey: changed!], into: [context]); same(try find("pageCount == 40").count, 3, "batch updated")
    let erase = NSBatchDeleteRequest(fetchRequest: { let r = NSFetchRequest<NSFetchRequestResult>(entityName: "Author"); return r }()); erase.resultType = .resultTypeCount; same((try context.execute(erase) as? NSBatchDeleteResult)?.result as? Int, 1, "batch delete"); context.reset(); same(try context.count(for: Book.fetchRequest()), 4, "batch cascade")
    let insert = NSBatchInsertRequest(entityName: "Genre", objects: [["name": "x"], ["name": "y"]]); insert.resultType = .count; same((try context.execute(insert) as? NSBatchInsertResult)?.result as? Int, 2, "batch insert"); same(try context.count(for: NSFetchRequest<Genre>(entityName: "Genre")), 2, "batch inserted")
  }

  static func merging() throws {
    let (container, _) = container(), one = container.viewContext, two = container.newBackgroundContext()
    let mine = book("start", 1, one); try one.save(); let theirs = try two.performAndWait { try two.existingObject(with: mine.objectID) as! Book }
    func clash() throws { theirs.title = "theirs"; theirs.isRead.toggle(); try two.performAndWait { try two.save() }; mine.title = "mine"; mine.pageCount += 1 }
    try clash(); same(Self.code { try one.save() }, NSManagedObjectMergeError, "conflict"); check(mine.isUpdated && mine.title == "mine", "still changed"); one.mergePolicy = NSMergePolicy.mergeByPropertyObjectTrump; try one.save(); same(mine.title, "mine", "object wins"); same(mine.isRead, true, "other property merged")
    two.refreshAllObjects(); same(theirs.title, "mine", "seen"); same(theirs.pageCount, 2, "seen too"); one.mergePolicy = NSMergeByPropertyStoreTrumpMergePolicy; try clash(); try one.save(); same(mine.title, "theirs", "store wins"); same(mine.pageCount, 3, "own change stays"); two.refreshAllObjects()
    one.mergePolicy = NSRollbackMergePolicy; try clash(); try one.save(); same(mine.title, "theirs", "rollback policy"); same(mine.pageCount, 3, "rollback policy too")

    let a = Author(context: one); a.name = "Ann"; a.rating = 1; try one.save(); let again = Author(context: one); again.name = "Ann"; again.rating = 2; let work = book("by Ann", 1, one); work.author = again
    one.mergePolicy = NSErrorMergePolicy; same(Self.code { try one.save() }, NSManagedObjectConstraintMergeError, "constraint"); one.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy; try one.save()
    let all = try one.fetch(Author.fetchRequest()); same(all, [a], "one left"); same(a.rating, 2, "upsert"); same(work.author, a, "relinked"); same(a.books?.allObjects as? [Book], [work], "relinked back")
  }

  static func queues() async throws {
    let (container, _) = container(), view = container.viewContext; view.automaticallyMergesChangesFromParent = true
    let background = container.newBackgroundContext()
    let id = try await background.perform { let book = book("async", 1, background); try background.save(); return book.objectID }
    let shown = try await view.perform { try view.fetch(Book.fetchRequest()).first! }; same(shown.objectID, id, "same id"); same(shown.title, "async", "title")
    try await background.perform { (background.object(with: id) as! Book).title = "changed"; try background.save() }
    await view.perform {}; same(shown.title, "changed", "merged by itself")
    do { try await background.perform { throw CocoaError(.fileNoSuchFile) }; check(false, "throws") } catch { check(true, "throws") }
    let child = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType); child.parent = view
    let new = try await child.perform { () -> NSManagedObjectID in
      let old = try child.existingObject(with: id) as! Book; same(old.title, "changed", "child reads"); old.title = "child"; let author = Author(context: child); author.name = "C"; old.author = author; same(try child.count(for: Author.fetchRequest()), 1, "child fetch"); try child.save(); return author.objectID }
    await view.perform { same(shown.title, "child", "parent has it"); check(view.hasChanges, "parent unsaved"); same(shown.author?.name, "C", "parent has new ones"); same((view.object(with: new) as? Author)?.books?.allObjects as? [Book], [shown], "both sides") }
    try await view.perform { try view.save() }; check(!new.isTemporaryID, "permanent for both"); same(try await background.perform { try background.count(for: Author.fetchRequest()) }, 1, "saved through parent")
    let pages = try await container.performBackgroundTask { context in try NSFetchRequest<Book>(entityName: "Book").execute().count }; same(pages, 1, "execute()")
  }

  static func controller() throws {
    let (container, _) = container(), context = container.viewContext; for (title, pages) in [("a", 1), ("b", 1), ("c", 2)] as [(String, Int32)] { _ = book(title + title, pages, context) }; try context.save()
    let request = Book.fetchRequest(); request.sortDescriptors = [NSSortDescriptor(key: "pageCount", ascending: true), NSSortDescriptor(key: "title", ascending: true)]
    let plain = NSFetchRequest<NSManagedObject>(entityName: request.entityName!); plain.sortDescriptors = []; _ = NSFetchedResultsController(fetchRequest: plain, managedObjectContext: context, sectionNameKeyPath: nil, cacheName: nil)  // An empty order is allowed, only nil is not
    let controller = NSFetchedResultsController(fetchRequest: request, managedObjectContext: context, sectionNameKeyPath: "pageCount", cacheName: nil), watcher = Watcher(); controller.delegate = watcher; try controller.performFetch()
    same(controller.sections?.map(\.name), ["1", "2"], "sections"); same(controller.sections?.map(\.numberOfObjects), [2, 1], "in sections"); let b = controller.object(at: [0, 1]); same(b.title, "bb", "object at"); same(controller.indexPath(forObject: b), [0, 1], "place")
    b.title = "bc"; context.processPendingChanges(); same(watcher.log, ["will", "update bc 0.1 0.1", "did"], "update"); watcher.log = []
    b.pageCount = 3; context.processPendingChanges(); same(watcher.log, ["will", "section insert 3 2", "move bc 0.1 2.0", "did"], "move"); watcher.log = []
    context.delete(b); _ = book("ab", 1, context); try context.save(); same(watcher.log, ["will", "section delete 3 2", "delete bc 2.0 -", "insert ab - 0.1", "did"], "delete and insert"); same(controller.fetchedObjects?.count, 3, "fetchedObjects")
    final class Named: NSFetchedResultsController<NSFetchRequestResult> { override func sectionIndexTitle(forSectionName sectionName: String) -> String? { sectionName == "1" ? "one" : nil } }
    let any = NSFetchRequest<NSFetchRequestResult>(entityName: request.entityName!); any.sortDescriptors = request.sortDescriptors; any.predicate = request.predicate
    let own = Named(fetchRequest: any, managedObjectContext: context, sectionNameKeyPath: "pageCount", cacheName: nil); try own.performFetch()
    same(own.sectionIndexTitles, ["one"], "own titles"); controller.delegate = nil; same(controller.sectionIndexTitles, ["1", "2"], "titles")
  }

  static func migration() throws {
    let old = NSManagedObjectModel(contentsOf: models.appendingPathComponent("Library.mom"))!, url = folder.appendingPathComponent("old.sqlite")
    do {
      let (container, _) = container("old.sqlite", memory: false, model: old), context = container.viewContext
      let book = NSEntityDescription.insertNewObject(forEntityName: "Book", into: context); check(book is Book, "class"); book.setValue("kept", forKey: "title"); book.setValue(77, forKey: "pages"); book.setValue("s", forKey: "shelf"); let author = NSEntityDescription.insertNewObject(forEntityName: "Author", into: context); author.setValue("A", forKey: "name"); author.setValue(Set([book]), forKey: "books")
      let genre = Genre(context: context); genre.name = "g"; genre.books = [book as! Book]; try context.save()
    }
    let new = NSManagedObjectModel(contentsOf: models)!; check(!new.isConfiguration(withName: nil, compatibleWithStoreMetadata: try NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: NSSQLiteStoreType, at: url)), "not compatible"); check(old.isConfiguration(withName: nil, compatibleWithStoreMetadata: try NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: NSSQLiteStoreType, at: url)), "compatible")
    same(code { try NSPersistentStoreCoordinator(managedObjectModel: new).addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: url) }, NSPersistentStoreIncompatibleVersionHashError, "no migration without the option")
    let bad = NSManagedObjectModel(contentsOf: models.appendingPathComponent("Library 3.mom"))!; same(container("old.sqlite", memory: false, model: bad).1?.code, NSInferredMappingModelError, "a new value without a default")
    let (container, problem) = container("old.sqlite", memory: false); same(problem, nil, "migrated"); let book = try container.viewContext.fetch(Book.fetchRequest()).first
    same(book?.title, "kept", "kept"); same(book?.pageCount, 77, "renamed"); same(book?.language, "en", "new default"); same(book?.author?.name, "A", "to-one kept"); same(book?.genres.first?.name, "g", "many to many kept"); book?.pageCount = 78; try container.viewContext.save()
  }

  static func validation() throws {
    let (container, _) = container(), context = container.viewContext, book = Book(context: context)
    same(code { try context.save() }, NSValidationMissingMandatoryPropertyError, "required"); book.title = "x"; same(code { try context.save() }, NSValidationStringTooShortError, "too short"); let author = Author(context: context); same(code { try context.save() }, NSValidationMultipleErrorsError, "several")
    book.title = "ok"; author.name = "n"; same(code { try context.save() }, 0, "valid"); book.title = nil; do { try context.save() } catch { same((error as NSError).userInfo[NSValidationKeyErrorKey] as? String, "title", "key"); check((error as NSError).userInfo[NSValidationObjectErrorKey] as? Book === book, "object") }
    context.rollback(); context.delete(book); let gone = book.objectID; try context.save(); check((try? context.existingObject(with: gone)) == nil, "gone"); same(book.managedObjectContext, nil, "no context")
  }
}
