import Foundation
import CoreData
import SwiftData

enum Mood: String, Codable { case good, bad }
struct Place: Codable, Equatable { var x: Double, name: String? }

@Model public class Tag: Equatable {
  public var title: String = ""
  public var tags: [String] = []
  public var lastUse: Date = Date()
  public init(title: String) { self.title = title; self.lastUse = Date(timeIntervalSince1970: 5) }
}
@Model final class Author {
  @Attribute(.unique) var name: String
  var age: Int?
  @Relationship(deleteRule: .cascade, inverse: \Book.author) var books: [Book] = []
  @Relationship(deleteRule: .cascade) var profile: Profile?
  @Transient var clicks = 0
  @Attribute(.ephemeral) var isOpen = false
  init(name: String, age: Int? = nil) { self.name = name; self.age = age }
  @Transient private var touches = 0
  var watched: Int { access(keyPath: \.watched); return touches }
  func touch() { withMutation(keyPath: \.watched) { touches += 1 } }
  var upper: String { name.uppercased() }
}
@Model final class Profile { var text: String; var rowID: Int? = 3  // a name that SQLite reserves
  init(_ text: String) { self.text = text } }
@Model final class Book {
  var title: String
  var author: Author?
  var genres: [Genre]
  var mood: Mood = Mood.good
  var place: Place?
  var url: URL? = nil
  var id2: UUID
  var ratio: Float = 0.5
  var data: Data?
  init(_ title: String, author: Author? = nil, genres: [Genre] = []) { self.title = title; self.author = author; self.genres = genres; id2 = UUID() }
}
@Model final class Genre { #Unique<Genre>([\.name, \.kind]); var name: String; var kind: Int; var note = ""; var books: [Book] = []; init(_ name: String, _ kind: Int, note: String = "") { self.name = name; self.kind = kind; self.note = note } }

@ModelActor actor Importer {
  func add(_ count: Int, to id: PersistentIdentifier) throws { let author = self[id, as: Author.self]!; for n in 0..<count { modelContext.insert(Book("import \(n)", author: author)) }; try modelContext.save() }
}

enum V1: VersionedSchema {
  static var models: [any PersistentModel.Type] { [Note.self] }
  static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
  @Model final class Note { var text: String; var old: Int = 1; init(_ text: String) { self.text = text } }
}
enum V2: VersionedSchema {
  static var models: [any PersistentModel.Type] { [Note.self] }
  static var versionIdentifier: Schema.Version { Schema.Version(2, 0, 0) }
  @Model final class Note { var text: String; @Attribute(originalName: "old") var renamed: Int = 2; var added: String = "new"; var length: Int = 0; init(_ text: String) { self.text = text } }
}
enum Plan: SchemaMigrationPlan {
  static var schemas: [any VersionedSchema.Type] { [V1.self, V2.self] }
  static var stages: [MigrationStage] { [.custom(fromVersion: V1.self, toVersion: V2.self, willMigrate: nil) { context in for note in try context.fetch(FetchDescriptor<V2.Note>()) { note.length = note.text.count } }] }
}

@main struct Main {
  static var everything: [any PersistentModel.Type] { [Author.self, Tag.self] }
  @MainActor static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("sd-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appendingPathComponent("a.store")

    // What Core Data says about a store.
    let stored = folder.appendingPathComponent("models.store"); _ = try ModelContainer(for: Author.self, configurations: ModelConfiguration(url: stored))
    let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: stored)
    check(NSManagedObjectModel.makeManagedObjectModel(for: [Author.self])!.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata), "the store fits its models")
    check(!NSManagedObjectModel.makeManagedObjectModel(for: [Tag.self])!.isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata), "and no others")

    // Before and after insertion.
    let memory = try ModelContainer(for: Author.self, Tag.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)), context = ModelContext(memory)
    let tag = Tag(title: "a"); same(tag.title, "a", "read"); same(tag.lastUse, Date(timeIntervalSince1970: 5), "set in init"); check(tag.modelContext == nil && !context.hasChanges, "not inserted")
    context.insert(tag); check(context.hasChanges && tag.modelContext === context, "inserted"); same(try context.fetch(FetchDescriptor<Tag>()).count, 1, "found before it is saved")
    var pending = FetchDescriptor<Tag>(); pending.includePendingChanges = false; same(try context.fetch(pending).count, 0, "only saved ones")
    try context.save(); check(!context.hasChanges, "saved"); tag.title = "b"; check(context.hasChanges && tag.hasChanges, "changed"); context.rollback(); same(tag.title, "a", "rolled back"); check(!context.hasChanges, "nothing left")
    for n in 0..<5 { let item = Tag(title: "t\(n)"); item.lastUse = Date(timeIntervalSince1970: Double(10 - n)); item.tags = ["x", "\(n)"]; context.insert(item) }
    let wanted = "t"; var descriptor = FetchDescriptor<Tag>(predicate: #Predicate { $0.title.starts(with: wanted) && $0.title != "t3" }, sortBy: [SortDescriptor(\.lastUse)])
    same(try context.fetch(descriptor).map(\.title), ["t4", "t2", "t1", "t0"], "predicate and order"); descriptor.fetchLimit = 2; descriptor.fetchOffset = 1; same(try context.fetch(descriptor).map(\.title), ["t2", "t1"], "limit and offset")
    same(try context.fetchCount(FetchDescriptor<Tag>(predicate: #Predicate { $0.tags.contains("4") })), 1, "inside a list"); try context.delete(model: Tag.self, where: #Predicate { $0.title == "t0" }); same(try context.fetchCount(FetchDescriptor<Tag>()), 5, "deleted by predicate")
    try context.save(); let other = ModelContext(memory); same(try other.fetch(FetchDescriptor<Tag>(sortBy: [SortDescriptor(\.title, order: .reverse)])).map(\.title), ["t4", "t3", "t2", "t1", "a"], "another context")
    let quiet = Flag(); let silent = withObservationTracking { tag.getValue(forKey: \.title) } onChange: { quiet.value = true }
    same(silent, tag.title, "read by key path"); tag.title = "y"; check(!quiet.value, "a value read by key path is not observed")
    tag.setValue(forKey: \.title, to: "x"); same(tag.title, "x", "set by key path")
    let change = Flag(); withObservationTracking { _ = tag.title } onChange: { change.value = true }; tag.title = "z"; check(change.value, "observed")
    let seen = Flag(), author = Author(name: "W"); withObservationTracking { _ = author.watched } onChange: { seen.value = true }; author.touch(); check(seen.value && author.watched == 1, "observed by hand")

    // What was saved, transaction by transaction
    let past = ModelContext(memory); past.author = "me"; let first = Tag(title: "h1"); past.insert(first); try past.save()
    let begun = try past.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>()).last!; same(begun.author, "me", "author"); same(begun.changes.map(\.changedPersistentIdentifier), [first.persistentModelID], "what was new")
    first.title = "h2"; try past.save(); past.delete(first); past.author = nil; try past.save(); let token = begun.token
    let later = try past.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.token > token })); same(later.count, 2, "after a token")
    if case .update? = later.first?.changes.first, case .delete? = later.last?.changes.first { check(true, "kinds") } else { check(false, "kinds") }
    let me = "me"; same(try past.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.author == me })).count, 2, "by author")
    try past.deleteHistory(HistoryDescriptor<DefaultHistoryTransaction>(predicate: #Predicate { $0.token > token })); same(try past.fetchHistory(HistoryDescriptor<DefaultHistoryTransaction>()).last?.token, token, "forgotten")
    same(try JSONDecoder().decode(DefaultHistoryToken.self, from: JSONEncoder().encode(token)), token, "a kept token")

    // Relationships, in a file.
    do {
      let container = try ModelContainer(for: Schema(everything), configurations: ModelConfiguration(url: file)), context = container.mainContext
      let ann = Author(name: "Ann", age: 40), fiction = Genre("fiction", 1); let one = Book("One", author: ann, genres: [fiction]); one.place = Place(x: 1.5, name: nil); one.mood = .bad; one.url = URL(string: "https://a.co/b?c")
      context.insert(one); check(ann.modelContext === context && fiction.modelContext === context, "brings its friends"); same(ann.books.map(\.title), ["One"], "the other end"); same(fiction.books.map(\.title), ["One"], "many to many")
      ann.books.append(Book("Two")); ann.profile = Profile("hi"); same(ann.books[1].author?.name, "Ann", "the other end of a list"); ann.clicks = 3; ann.isOpen = true
      let bob = Author(name: "Bob"); context.insert(bob); let two = ann.books[1]; two.author = bob; same(ann.books.count, 1, "moved away"); same(bob.books.map(\.title), ["Two"], "moved here"); bob.books = []; check(two.author == nil, "let go"); ann.books.append(two)
      try context.save(); same(ann.books.count, 2, "after saving"); check(ann.isOpen && ann.clicks == 3, "not stored, not lost")
      let changes = context._changes.value; try await Importer(modelContainer: container).add(3, to: ann.persistentModelID); try await Task.sleep(for: .milliseconds(100))
      same(ann.books.count, 5, "from an actor"); check(context._changes.value > changes, "queries hear of it")
      let twin = Author(name: "Ann", age: 41); context.insert(twin); try context.save(); same(try context.fetch(FetchDescriptor<Author>(sortBy: [SortDescriptor(\.name)])).map(\.age), [41, nil], "unique"); same(ann.age, 41, "the older object too"); same(twin.persistentModelID, ann.persistentModelID, "one identity")
      context.insert(Genre("fiction", 1, note: "again")); context.insert(Genre("fiction", 2)); try context.save(); same(try context.fetch(FetchDescriptor<Genre>()).map(\.note), ["again", ""], "unique together")
      bob.name = "Rob"; try await Task.sleep(for: .milliseconds(100)); check(!context.hasChanges, "saves by itself")
    }
    do {
      let container = try ModelContainer(for: Schema(everything), configurations: ModelConfiguration(url: file)), context = ModelContext(container)
      let one = try context.fetch(FetchDescriptor<Book>(predicate: #Predicate { $0.author?.name == "Ann" && $0.title == "One" })).first!
      check(one.place == Place(x: 1.5, name: nil) && one.mood == .bad && one.url?.query == "c" && one.ratio == 0.5 && one.data == nil, "values read back"); same(one.genres.first?.note, "again", "many to many read back"); same(one.genres.first?.books.count, 1, "and its other end")
      let ann = one.author!; same(ann.books.count, 5, "list read back"); check(!ann.isOpen && ann.clicks == 0 && ann.profile?.text == "hi" && ann.profile?.rowID == 3, "ephemeral")
      same(try context.fetchCount(FetchDescriptor<Author>(predicate: #Predicate { $0.books.contains { $0.title == "Two" } })), 1, "through a relationship")
      context.delete(ann); check(ann.isDeleted, "deleted"); try context.save(); same(try context.fetchCount(FetchDescriptor<Book>()), 0, "cascade"); same(try context.fetchCount(FetchDescriptor<Profile>()), 0, "cascade to one"); same(try context.fetch(FetchDescriptor<Author>()).map(\.name), ["Rob"], "saved by itself")
      let id = try context.fetchIdentifiers(FetchDescriptor<Author>())[0]; let copy = try JSONDecoder().decode(PersistentIdentifier.self, from: JSONEncoder().encode(id)); same((context.model(for: copy) as? Author)?.name, "Rob", "by identifier")
    }

    // Migration.
    let notes = ModelConfiguration(url: folder.appendingPathComponent("n.store"))
    do { let container = try ModelContainer(for: Schema(versionedSchema: V1.self), configurations: notes), context = ModelContext(container); let note = V1.Note("hello"); note.old = 7; context.insert(note); try context.save() }
    let context2 = ModelContext(try ModelContainer(for: Schema(versionedSchema: V2.self), migrationPlan: Plan.self, configurations: notes)), note = try context2.fetch(FetchDescriptor<V2.Note>())[0]
    check(note.text == "hello" && note.renamed == 7 && note.added == "new" && note.length == 5, "migrated: \(note.renamed) \(note.added) \(note.length)")

    // Undo.
    do {
      let context = ModelContext(try ModelContainer(for: Schema(everything), configurations: ModelConfiguration(isStoredInMemoryOnly: true))), undo = UndoManager(); undo.groupsByEvent = false
      func step(_ change: () throws -> Void) rethrows { undo.beginUndoGrouping(); try change(); undo.endUndoGrouping() }
      let ann = Author(name: "Ann"), first = Book("First", author: ann); context.insert(first); try context.save(); context.undoManager = undo
      check(!undo.canUndo, "nothing to undo yet")
      step { ann.name = "Anna"; ann.name = "Annie" }; check(undo.canUndo, "can undo"); undo.undo(); same(ann.name, "Ann", "a value back"); check(undo.canRedo && !undo.canUndo, "can redo"); undo.redo(); same(ann.name, "Annie", "a value again"); undo.undo()
      let second = Book("Second"); step { context.insert(second); second.author = ann }; same(ann.books.count, 2, "two books"); undo.undo()
      same(ann.books.map(\.title), ["First"], "a new object is gone"); same(try context.fetchCount(FetchDescriptor<Book>()), 1, "also when fetching"); check(second.modelContext == nil, "it belongs nowhere")
      undo.redo(); same(ann.books.count, 2, "and is back"); try context.save(); same(try context.fetchCount(FetchDescriptor<Book>()), 2, "saved")
      undo.undo(); try context.save(); same(try context.fetchCount(FetchDescriptor<Book>()), 1, "undone after saving")
      step { context.delete(ann) }; same(try context.fetchCount(FetchDescriptor<Book>()), 0, "deleted with its books"); undo.undo()
      same(try context.fetch(FetchDescriptor<Author>()).map(\.name), ["Ann"], "a deleted object is back"); same(ann.books.map(\.title), ["First"], "with its books"); check(first.author === ann, "and they with their author")
      step { context.delete(ann) }; try context.save(); undo.undo(); try context.save(); same(try ModelContext(context.container).fetch(FetchDescriptor<Author>()).first?.books.map(\.title), ["First"], "back after saving")
      step { ann.name = "X" }; context.rollback(); same(ann.name, "Ann", "rolled back"); check(!undo.canUndo, "rolling back forgets")
    }

    // Memory: nothing keeps a saved object alive.
    weak var gone: Author?; do { let author = Author(name: "M"); let book = Book("B", author: author); context.insert(book); try context.save(); gone = author }; check(gone == nil, "freed")
    let start = Date(); for n in 0..<5000 { context.insert(Book("\(n)")) }; try context.save(); let read = ModelContext(memory); same(try read.fetchCount(FetchDescriptor<Book>(predicate: #Predicate { $0.title.contains("99") })), 95, "many"); print("  5000 books in and out in \(Int(Date().timeIntervalSince(start) * 1000)) ms")
    finish("SwiftData")
  }
}
final class Flag: @unchecked Sendable { var value = false }
