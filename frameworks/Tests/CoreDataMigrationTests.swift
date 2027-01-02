import CoreData
import Foundation

final class SplitName: NSEntityMigrationPolicy, @unchecked Sendable {
  override func createDestinationInstances(forSource source: NSManagedObject, in mapping: NSEntityMapping, manager: NSMigrationManager) throws {
    try super.createDestinationInstances(forSource: source, in: mapping, manager: manager)
    let new = manager.destinationInstances(forEntityMappingName: mapping.name, sourceInstances: [source])[0], parts = (source.value(forKey: "name") as! String).split(separator: " ").map(String.init)
    new.setValue(parts[0], forKey: "first"); new.setValue(parts.last, forKey: "last")
  }
  override func endInstanceCreation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws { manager.userInfo = ["created": manager.destinationInstances(forEntityMappingName: mapping.name, sourceInstances: nil).count] }
}
final class DropAll: NSEntityMigrationPolicy, @unchecked Sendable {
  override func createDestinationInstances(forSource source: NSManagedObject, in mapping: NSEntityMapping, manager: NSMigrationManager) throws {}
}
final class Refuse: NSEntityMigrationPolicy, @unchecked Sendable {
  struct No: Error {}
  override func performCustomValidation(forMapping mapping: NSEntityMapping, manager: NSMigrationManager) throws { throw No() }
}

@main struct CoreDataMigrationTests {
  static let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("migration-\(ProcessInfo.processInfo.processIdentifier)")
  static func write(_ json: [String: Any], _ name: String) throws { try JSONSerialization.data(withJSONObject: json).write(to: folder.appendingPathComponent(name)) }
  static func text(_ name: String, optional: Bool = true) -> [String: Any] { ["name": name, "type": "String", "optional": optional] }
  static func link(_ name: String, _ to: String, _ inverse: String, many: Bool) -> [String: Any] { ["name": name, "destination": to, "inverse": inverse, "toMany": many, "optional": true, "deleteRule": "nullify"] }
  static func refused(_ code: Int, _ what: String, _ work: () throws -> Void) { do { try work(); check(false, what) } catch { same((error as NSError).code, code, what) } }
  static func open(_ model: NSManagedObjectModel, _ url: URL, _ options: [AnyHashable: Any]? = nil) throws -> NSManagedObjectContext {
    let c = NSPersistentStoreCoordinator(managedObjectModel: model); try c.addPersistentStore(ofType: NSSQLiteStoreType, configurationName: nil, at: url, options: options)
    let context = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType); context.persistentStoreCoordinator = c; return context
  }
  static func all(_ context: NSManagedObjectContext, _ name: String, by key: String) throws -> [NSManagedObject] {
    let request = NSFetchRequest<NSManagedObject>(entityName: name); request.sortDescriptors = [NSSortDescriptor(key: key, ascending: true)]; return try context.fetch(request)
  }

  static func main() throws {
    let momd = folder.appendingPathComponent("Library.momd"); try FileManager.default.createDirectory(at: momd, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    let book: [String: Any] = ["name": "Book", "attributes": [text("title"), ["name": "pages", "type": "Integer 32", "optional": true]], "relationships": [link("author", "Author", "books", many: false)]]
    try write(["entities": [book, ["name": "Author", "attributes": [text("name")], "relationships": [link("books", "Book", "author", many: true)]], ["name": "Note", "attributes": [text("body")]]]], "Library.momd/Library.mom")
    let author: [String: Any] = ["name": "Author", "attributes": [text("first", optional: false), text("last", optional: false)], "relationships": [link("books", "Book", "author", many: true)]]
    var note: [String: Any] = ["name": "Note", "attributes": [text("body")]]
    var newBook = book; newBook["attributes"] = [text("title"), ["name": "length", "type": "String", "optional": true]]
    try write(["entities": [newBook, author, note]], "Library.momd/Library 2.mom")
    note["attributes"] = [text("body"), text("kind")]; try write(["entities": [newBook, author, note]], "Library.momd/Library 3.mom")
    try PropertyListSerialization.data(fromPropertyList: ["NSManagedObjectModel_CurrentVersionName": "Library 3"], format: .xml, options: 0).write(to: momd.appendingPathComponent("VersionInfo.plist"))
    // A mapping model as the build writes it
    let module = String(reflecting: SplitName.self).split(separator: ".")[0]
    let mapping: [String: Any] = ["source": "Library", "destination": "Library 2", "entities": [
      ["source": "Book", "destination": "Book", "attributes": [["name": "title", "expression": "uppercase:($source.title)"], ["name": "length", "expression": "CAST($source.pages, 'NSString')"]], "relationships": [["name": "author"]]],
      ["source": "Author", "destination": "Author", "policy": "\(module).SplitName", "attributes": [["name": "first"], ["name": "last"]],
       "relationships": [["name": "books", "expression": "FUNCTION($manager, \"destinationInstancesForEntityMappingNamed:sourceInstances:\", \"BookToBook\", $source.books)"]]],
      ["source": "Note", "destination": "Note", "predicate": "body != \"n1\"", "attributes": [["name": "body"]]]]]
    try write(mapping, "Move.cdm")
    let optional: [String: Any] = ["name": "Author", "attributes": [text("name"), text("first"), text("last")], "relationships": [link("books", "Book", "author", many: true)]]
    try write(["entities": [newBook, optional, note]], "Library.momd/Library 1b.mom")
    let models = ["Library", "Library 2", "Library 3"].map { NSManagedObjectModel(contentsOf: momd.appendingPathComponent("\($0).mom"))! }, bundle = Bundle(url: folder)!

    let store = folder.appendingPathComponent("a.sqlite")
    do {
      let context = try open(models[0], store)
      for (name, titles) in [("Ada Lovelace", ["Notes", "Letters"]), ("Jules Verne", ["Nautilus"])] {
        let author = NSEntityDescription.insertNewObject(forEntityName: "Author", into: context); author.setValue(name, forKey: "name")
        for (i, title) in titles.enumerated() { let book = NSEntityDescription.insertNewObject(forEntityName: "Book", into: context); book.setValue(title, forKey: "title"); book.setValue(100 + i, forKey: "pages"); book.setValue(author, forKey: "author") }
      }
      for i in 0..<3 { NSEntityDescription.insertNewObject(forEntityName: "Note", into: context).setValue("n\(i)", forKey: "body") }
      try context.save()
    }
    // Which model a store needs
    let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(ofType: NSSQLiteStoreType, at: store)
    check(models[0].isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata) && !models[1].isConfiguration(withName: nil, compatibleWithStoreMetadata: metadata), "versions differ")
    same(NSManagedObjectModel.mergedModel(from: [bundle], forStoreMetadata: metadata)?.entityVersionHashesByName, models[0].entityVersionHashesByName, "the model of a store")
    check(NSManagedObjectModel(byMerging: [models[1], models[2]], forStoreMetadata: metadata) == nil, "none of these")
    let merged = NSManagedObjectModel(byMerging: [models[0]])!, asking = NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType)
    asking.persistentStoreCoordinator = NSPersistentStoreCoordinator(managedObjectModel: merged)
    check(NSEntityDescription.entity(forEntityName: "Book", in: asking)?.relationshipsByName["author"]?.destinationEntity === merged.entitiesByName["Author"], "a merged model knows its entities by name")
    refused(NSPersistentStoreIncompatibleVersionHashError, "no migration asked for") { _ = try open(models[1], store) }
    refused(NSInferredMappingModelError, "can't be inferred") { _ = try NSMappingModel.inferredMappingModel(forSourceModel: models[0], destinationModel: models[1]) }
    refused(NSMigrationMissingMappingModelError, "nil") { try NSMigrationManager(sourceModel: models[0], destinationModel: models[1]).migrateStore(from: store, sourceType: NSSQLiteStoreType, with: nil, toDestinationURL: folder.appendingPathComponent("x"), destinationType: NSSQLiteStoreType) }

    let found = NSMappingModel(from: [bundle], forSourceModel: models[0], destinationModel: models[1]); same(found?.entityMappings.map(\.name), ["BookToBook", "AuthorToAuthor", "NoteToNote"], "found by its versions")
    check(NSMappingModel(from: [bundle], forSourceModel: models[1], destinationModel: models[2]) == nil, "not for others"); same(found?.entityMappingsByName["AuthorToAuthor"]?.mappingType, .customEntityMappingType, "with a policy")
    let second = folder.appendingPathComponent("b.sqlite"), manager = NSMigrationManager(sourceModel: models[0], destinationModel: models[1])
    try manager.migrateStore(from: store, sourceType: NSSQLiteStoreType, with: found, toDestinationURL: second, destinationType: NSSQLiteStoreType)
    same(manager.userInfo?["created"] as? Int, 2, "the policy sees what it made"); same(manager.migrationProgress, 1, "done")
    func verify(_ context: NSManagedObjectContext, _ what: String) throws {
      let authors = try all(context, "Author", by: "last"), books = try all(context, "Book", by: "title")
      same(authors.map { "\($0.value(forKey: "first")!)-\($0.value(forKey: "last")!)" }, ["Ada-Lovelace", "Jules-Verne"], what + ": names split"); same(books.map { $0.value(forKey: "title") as! String }, ["LETTERS", "NAUTILUS", "NOTES"], what + ": expressions")
      same(books[0].value(forKey: "length") as? String, "101", what + ": number to text"); same((books[0].value(forKey: "author") as? NSManagedObject)?.objectID, authors[0].objectID, what + ": to one")
      same((authors[0].value(forKey: "books") as? NSSet)?.count, 2, what + ": to many"); same(try all(context, "Note", by: "body").map { $0.value(forKey: "body") as! String }, ["n0", "n2"], what + ": only some")
    }
    try verify(try open(models[1], second), "by hand"); check((try? open(models[0], store)) != nil, "the old store stays")

    // Inferred, from 2 to 3, in place and into a new file
    let inferred = try NSMappingModel.inferredMappingModel(forSourceModel: models[1], destinationModel: models[2]); same(Set(inferred.entityMappings.map(\.name)), ["IEM_Copy_Author", "IEM_Copy_Book", "IEM_Transform_Note"], "inferred names")
    let third = folder.appendingPathComponent("c.sqlite"); try NSMigrationManager(sourceModel: models[1], destinationModel: models[2]).migrateStore(from: second, sourceType: NSSQLiteStoreType, with: inferred, toDestinationURL: third, destinationType: NSSQLiteStoreType)
    try verify(try open(models[2], third), "inferred")
    refused(NSPersistentStoreIncompatibleVersionHashError, "not a store of the source model") { try NSMigrationManager(sourceModel: models[0], destinationModel: models[2]).migrateStore(from: third, sourceType: NSSQLiteStoreType, with: inferred, toDestinationURL: folder.appendingPathComponent("y"), destinationType: NSSQLiteStoreType) }

    // Policies that drop or refuse, and stopping
    let entities = found!.entityMappings!; entities[2].entityMigrationPolicyClassName = "\(module).DropAll"
    let fourth = folder.appendingPathComponent("d.sqlite"); try manager.migrateStore(from: store, sourceType: NSSQLiteStoreType, with: found, toDestinationURL: fourth, destinationType: NSSQLiteStoreType)
    same(try all(try open(models[1], fourth), "Note", by: "body").count, 0, "dropped")
    entities[2].entityMigrationPolicyClassName = "\(module).Refuse"
    do { try manager.migrateStore(from: store, sourceType: NSSQLiteStoreType, with: found, toDestinationURL: folder.appendingPathComponent("e.sqlite"), destinationType: NSSQLiteStoreType); check(false, "refused") } catch { check(error is Refuse.No, "the policy's own error") }
    entities[2].entityMigrationPolicyClassName = "Nowhere.Policy"
    refused(NSEntityMigrationPolicyError, "no such class") { try manager.migrateStore(from: store, sourceType: NSSQLiteStoreType, with: found, toDestinationURL: folder.appendingPathComponent("f.sqlite"), destinationType: NSSQLiteStoreType) }

    // Stages: a handler splits the names between two lightweight steps.
    let middle = NSManagedObjectModelReference(name: "Library 1b", in: bundle, versionChecksum: "1b")
    final class Log: @unchecked Sendable { var lines: [String] = [] }; let log = Log()
    let stage = NSCustomMigrationStage(migratingFrom: NSManagedObjectModelReference(model: models[0], versionChecksum: "1"), to: middle)
    stage.willMigrateHandler = { manager, _ in log.lines.append("will \(try manager.container!.newBackgroundContext().count(for: NSFetchRequest<NSManagedObject>(entityName: "Author")))") }
    stage.didMigrateHandler = { manager, _ in
      let context = manager.container!.newBackgroundContext()
      for author in try context.fetch(NSFetchRequest<NSManagedObject>(entityName: "Author")) { let parts = (author.value(forKey: "name") as! String).split(separator: " ").map(String.init); author.setValue(parts[0], forKey: "first"); author.setValue(parts[1], forKey: "last") }
      try context.save(); log.lines.append("did")
    }
    let stages = NSStagedMigrationManager([NSLightweightMigrationStage(["0", "1"]), stage, NSLightweightMigrationStage(["3"])])
    let options: [AnyHashable: Any] = [NSPersistentStoreStagedMigrationManagerOptionKey: stages, NSMigratePersistentStoresAutomaticallyOption: true, NSInferMappingModelAutomaticallyOption: true]
    let staged = try open(models[2], store, options); same(log.lines, ["will 2", "did"], "handlers"); same(try all(staged, "Author", by: "last").map { $0.value(forKey: "first") as! String }, ["Ada", "Jules"], "stages"); check(stages.container == nil, "no container afterwards")
    _ = try open(models[2], store, options); same(log.lines.count, 2, "only once")

    // The hash that simbuild writes into VersionInfo.plist, see DataModelTests.swift there
    func entity(_ name: String, _ own: [NSPropertyDescription]) -> NSEntityDescription { let new = NSEntityDescription(); new.name = name; new.properties = own; return new }
    func shop() -> NSManagedObjectModel {
      let title = NSAttributeDescription(), pages = NSAttributeDescription(), writer = NSRelationshipDescription(), books = NSRelationshipDescription()
      title.name = "title"; title.attributeType = .stringAttributeType; pages.name = "pages"; pages.attributeType = .integer64AttributeType; pages.isOptional = false; pages.defaultValue = 0; writer.name = "author"; writer.maxCount = 1; books.name = "books"
      let a = entity("Author", [books]), b = entity("Book", [title, pages, writer]); writer.destinationEntity = a; books.destinationEntity = b; writer.inverseRelationship = books; books.inverseRelationship = writer
      let model = NSManagedObjectModel(); model.entities = [a, b]; return model
    }
    same(shop().entityVersionHashesByName["Book"]!.map { String(format: "%02x", $0) }.joined(), "5a4a353f70433517d52116b4b1791812fa113f2685bb7f5653d2f309b50d85fb", "hash")
    same(shop(), shop(), "models that say the same"); check(shop() != models[0], "another model")

    // A damaged file doesn't open, and can be destroyed
    let harmed = URL(fileURLWithPath: NSTemporaryDirectory() + "harmed-\(UUID().uuidString).sqlite"), before = try open(shop(), harmed)
    NSEntityDescription.insertNewObject(forEntityName: "Book", into: before).setValue("Emma", forKey: "Title"); try before.save()
    var bytes = try Data(contentsOf: harmed); bytes.replaceSubrange(0..<100, with: Data(repeating: 0xff, count: 100)); try bytes.write(to: harmed)
    do { _ = try open(shop(), harmed); check(false, "opened") } catch { same((error as NSError).domain, NSCocoaErrorDomain, "doesn't open") }
    try NSPersistentStoreCoordinator(managedObjectModel: shop()).destroyPersistentStore(at: harmed, ofType: NSSQLiteStoreType)
    same(try open(shop(), harmed).count(for: NSFetchRequest<NSManagedObject>(entityName: "Book")), 0, "a new one")
    finish("Core Data migration")
  }
}
