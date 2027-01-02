import Foundation

/// What the tables of a store look like, which is written into the store. It is not Apple's format.
/// There is a table for each entity without a parent, with columns for its children too, and one for each many-to-many relationship.
struct StoreLayout: Codable, Equatable {
  struct Property: Codable, Equatable { var name: String, kind: String, isOptional: Bool, value: Column?, old: String?
    static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.kind == b.kind && a.isOptional == b.isOptional } }
  struct Entity: Codable, Equatable { var name: String, root: String, properties: [Property], old: String?
    static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.root == b.root && a.properties == b.properties } }
  var entities: [Entity] = [], joins: [String: String] = [:]   // the second is the name it had, or nothing

  init(_ list: [NSEntityDescription]) throws {
    for entity in list.sorted(by: { ($0.name ?? "") < ($1.name ?? "") }) {
      let own = entity.own.filter { !$0.isTransient }.sorted { $0.name < $1.name }
      entities.append(Entity(name: entity.name ?? "", root: entity.root.name ?? "", properties: try own.compactMap { property in
        if let attribute = property as? NSAttributeDescription { return Property(name: property.name, kind: Self.kind(attribute.attributeType), isOptional: property.isOptional, value: attribute.defaultValue == nil ? nil : try attribute.column(attribute.defaultValue), old: property.renamingIdentifier) }
        guard let relationship = property as? NSRelationshipDescription else { return nil }
        let name = "\(relationship.isToMany ? "many" : "one") \(relationship.destinationEntity?.root.name ?? "")"
        if case .join(let table, let from, _, _, _) = relationship.storage, from == "a" { joins[table] = property.renamingIdentifier.map { "\(entity.renamingIdentifier ?? entity.name ?? "").\($0)" } ?? "" }
        return Property(name: property.name, kind: name, isOptional: true, value: nil, old: property.renamingIdentifier)
      }, old: entity.renamingIdentifier))
    }
    // Columns for the places in ordered relationships.
    for entity in list { for case let relationship as NSRelationshipDescription in entity.own where relationship.isOrdered && !relationship.isTransient {
      if case .inverseColumn(let inverse) = relationship.storage, let place = entities.firstIndex(where: { $0.name == inverse.entity.name }) { entities[place].properties.append(Property(name: inverse.name + "_order", kind: "order", isOptional: true, value: nil, old: nil)) }
    } }
  }
  private static func kind(_ type: NSAttributeType) -> String {
    switch type {
    case .integer16AttributeType, .integer32AttributeType, .integer64AttributeType, .doubleAttributeType, .floatAttributeType, .booleanAttributeType: "number"; case .decimalAttributeType: "decimal"; case .stringAttributeType: "text"; case .dateAttributeType: "date"
    case .UUIDAttributeType: "uuid"; case .URIAttributeType: "url"; default: "data"
    }
  }

  static func metadata(_ file: SQLiteFile, _ key: String) -> String? { if case .text(let value)? = try? file.run("SELECT value FROM _metadata WHERE key = ?", [.text(key)]).first?.first { value } else { nil } }
  private static func set(_ file: SQLiteFile, _ key: String, _ value: String) throws { try file.run("INSERT OR REPLACE INTO _metadata VALUES (?, ?)", [.text(key), .text(value)]) }
  static func write(_ file: SQLiteFile, _ values: [String: Any]) throws { guard metadata(file, "uuid") != nil else { throw failure(NSPersistentStoreOpenError, "The file is not a store of Core Data.") }; setMetadata(file, values) }
  static func setMetadata(_ file: SQLiteFile, _ values: [String: Any]) {
    let own = values.filter { ![NSStoreTypeKey, NSStoreUUIDKey, NSStoreModelVersionHashesKey, NSStoreModelVersionIdentifiersKey].contains($0.key) }
    if let data = try? PropertyListSerialization.data(fromPropertyList: own, format: .xml, options: 0) { try? set(file, "app", String(decoding: data, as: UTF8.self)) }
  }
  private static func tables(_ file: SQLiteFile) throws -> [String] { try file.run("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'").compactMap { if case .text(let name) = $0[0] { name } else { nil } } }
  static func clear(_ file: SQLiteFile) throws { try file.transaction { for table in try tables(file) { try file.run("DROP TABLE \(SQLiteFile.quoted(table))") } } }

  static func prepare(_ file: SQLiteFile, _ list: [NSEntityDescription], readOnly: Bool, migrates: Bool, infers: Bool) throws {
    let new = try StoreLayout(list), encoder = JSONEncoder(); encoder.outputFormatting = .sortedKeys
    let hashes = String(decoding: try encoder.encode(Dictionary(list.map { ($0.name ?? "", $0.versionHash) }) { $1 }), as: UTF8.self)
    let tables = try tables(file)
    if tables.contains("Z_METADATA") { throw failure(NSPersistentStoreOpenError, "This store was made by Apple's Core Data, whose file format this simulator does not read.") }
    if !tables.isEmpty, !tables.contains("_metadata") { throw failure(NSPersistentStoreOpenError, "The file is a database, but not a store of Core Data.") }
    if tables.contains("_metadata"), let text = metadata(file, "layout"), let old = try? JSONDecoder().decode(StoreLayout.self, from: Data(text.utf8)) {
      if metadata(file, "hashes") == hashes { return }
      // Stores of tapsim until December 2026 kept what the hashes are made of. The same model gets its hashes now.
      if let kept = metadata(file, "hashes").flatMap({ try? JSONDecoder().decode([String: Data].self, from: Data($0.utf8)) }), kept.count == list.count, list.allSatisfy({ entity in kept[entity.name ?? ""].map { $0.count != 32 && sha256($0) == entity.versionHash } == true }) { if !readOnly { try set(file, "hashes", hashes) }; return }
      guard migrates else { throw failure(NSPersistentStoreIncompatibleVersionHashError, "The model used to open the store is incompatible with the one used to create the store") }
      guard infers else { throw failure(NSMigrationMissingMappingModelError, "Persistent store migration failed, missing mapping model.") }
      if readOnly { throw failure(NSPersistentStoreIncompatibleVersionHashError, "The model used to open the store is incompatible with the one used to create the store, which is read-only") }
      try file.transaction { try new.migrate(file, from: old); try set(file, "hashes", hashes); try set(file, "layout", String(decoding: encoder.encode(new), as: UTF8.self)) }
      return
    }
    try file.transaction {
      try file.run("CREATE TABLE IF NOT EXISTS _metadata (key TEXT PRIMARY KEY, value TEXT)"); try file.run("CREATE TABLE IF NOT EXISTS _keys (name TEXT PRIMARY KEY, last INTEGER)")
      try set(file, "uuid", UUID().uuidString); try set(file, "hashes", hashes); try set(file, "layout", String(decoding: encoder.encode(new), as: UTF8.self))
      for root in Set(new.entities.map(\.root)) { try new.create(file, root) }
      for join in new.joins.keys { try Self.createJoin(file, join) }
      try new.index(file, list)
    }
  }
  private func isColumn(_ property: Property) -> Bool { !property.kind.hasPrefix("many ") }
  /// The columns of a table, with the entity that each comes from.
  private func columns(_ root: String) -> [(property: Property, entity: Entity)] {
    var seen = Set<String>(); return entities.filter { $0.root == root }.flatMap { entity in entity.properties.filter(isColumn).map { ($0, entity) } }.filter { seen.insert($0.0.name).inserted }
  }
  private func create(_ file: SQLiteFile, _ root: String) throws { try file.run("CREATE TABLE \(SQLiteFile.quoted(root)) (_pk INTEGER PRIMARY KEY, _ent TEXT NOT NULL, _opt INTEGER NOT NULL\(columns(root).map { ", " + SQLiteFile.quoted($0.property.name) }.joined()))") }
  private static func createJoin(_ file: SQLiteFile, _ name: String) throws {
    try file.run("CREATE TABLE \(SQLiteFile.quoted(name)) (a INTEGER NOT NULL, b INTEGER NOT NULL, a_order INTEGER DEFAULT 0, b_order INTEGER DEFAULT 0, PRIMARY KEY (a, b)) WITHOUT ROWID"); try file.run("CREATE INDEX \(SQLiteFile.quoted(name + " b")) ON \(SQLiteFile.quoted(name)) (b)")
  }
  private func index(_ file: SQLiteFile, _ list: [NSEntityDescription]) throws {
    for entity in list {
      let table = entity.root.name ?? ""
      var wanted = entity.own.compactMap { ($0 as? NSRelationshipDescription)?.isToMany == false && !$0.isTransient ? [$0.name] : nil } + entity.uniquenessConstraints.map { $0.compactMap { $0 as? String } }
      wanted += entity.indexes.map { $0.elements.compactMap { $0.property }.filter { !$0.isTransient }.map(\.name) }
      for names in wanted where !names.isEmpty { try file.run("CREATE INDEX IF NOT EXISTS \(SQLiteFile.quoted(table + " " + names.joined(separator: " "))) ON \(SQLiteFile.quoted(table)) (\(names.map(SQLiteFile.quoted).joined(separator: ", ")))") }
    }
  }

  // MARK: Inferred migration
  private func migrate(_ file: SQLiteFile, from old: StoreLayout) throws {
    func refuse(_ why: String) -> NSError { failure(NSInferredMappingModelError, "Persistent store migration failed, can't automatically infer mapping model on source store. \(why)", ["reason": why]) }
    let q = SQLiteFile.quoted
    // Which old entity became which new one.
    var sources: [String: Entity] = [:]
    for entity in entities { sources[entity.name] = old.entities.first { $0.name == (entity.old ?? entity.name) } ?? old.entities.first { $0.name == entity.name } }
    var renames: [String: [(String, String)]] = [:]
    let kept = Set(sources.values.map(\.name))
    for entity in old.entities where !kept.contains(entity.name) { try file.run("DELETE FROM \(q(entity.root)) WHERE _ent = ?", [.text(entity.name)]) }
    var roots: [String: String] = [:]   // new table: old table
    for entity in entities { if let source = sources[entity.name] {
      if let known = roots[entity.root], known != source.root { throw refuse("The entity \(entity.name) moved to another parent.") }
      if roots.contains(where: { $0.value == source.root && $0.key != entity.root }) { throw refuse("The entity \(entity.name) moved to another parent.") }
      roots[entity.root] = source.root
    } }
    // To-many relationships that become to-one, and the other way round, keep what they connect.
    func pairs(_ from: StoreLayout, _ entity: Entity, _ property: Property) throws -> [[Column]] { try file.run("SELECT _pk, \(q(property.name)) FROM \(q(entity.root)) WHERE \(q(property.name)) IS NOT NULL AND _ent = ?", [.text(entity.name)]) }
    var saved: [(entity: Entity, property: Property, rows: [[Column]])] = []
    for entity in entities { guard let source = sources[entity.name] else { continue }
      for property in entity.properties { guard let before = source.properties.first(where: { $0.name == (property.old ?? property.name) }) ?? source.properties.first(where: { $0.name == property.name }) else { continue }
        if before.kind.hasPrefix("one "), property.kind.hasPrefix("many ") { saved.append((entity, property, try pairs(old, source, before))) }
      }
    }

    for index in try file.run("SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%'") { if case .text(let name) = index[0], !name.hasSuffix(" b") { try file.run("DROP INDEX \(q(name))") } }
    for table in Set(old.entities.map(\.root)) where !roots.values.contains(table) { try file.run("DROP TABLE \(q(table))") }
    for (new, before) in roots where new != before { try file.run("ALTER TABLE \(q(before)) RENAME TO \(q("\u{1}" + new))"); try file.run("UPDATE _keys SET name = ? WHERE name = ?", [.text("\u{1}" + new), .text(before)]) }
    for (new, before) in roots where new != before { try file.run("ALTER TABLE \(q("\u{1}" + new)) RENAME TO \(q(new))"); try file.run("UPDATE _keys SET name = ? WHERE name = ?", [.text(new), .text("\u{1}" + new)]) }
    for entity in entities { if let source = sources[entity.name], source.name != entity.name { try file.run("UPDATE \(q(entity.root)) SET _ent = ? WHERE _ent = ?", [.text("\u{1}" + entity.name), .text(source.name)]) } }
    for root in roots.keys { try file.run("UPDATE \(q(root)) SET _ent = substr(_ent, 2) WHERE _ent LIKE char(1) || '%'") }

    for root in Set(entities.map(\.root)) {
      guard let before = roots[root] else { try create(file, root); continue }
      let had = old.columns(before), want = columns(root); var used = Set<String>(), added: [(Property, Entity)] = []
      for (property, entity) in want {
        guard let match = had.first(where: { $0.property.name == (property.old ?? property.name) }) ?? had.first(where: { $0.property.name == property.name }) else { added.append((property, entity)); continue }
        guard match.property.kind == property.kind || property.kind.hasPrefix("one ") && match.property.kind.hasPrefix("one ") else { throw refuse("The type of \(entity.name).\(property.name) changed from \(match.property.kind) to \(property.kind).") }
        used.insert(match.property.name)
        if match.property.name != property.name { renames[root, default: []].append((match.property.name, property.name)) }
        if match.property.isOptional, !property.isOptional, let value = property.value { try file.run("UPDATE \(q(root)) SET \(q(match.property.name)) = ? WHERE \(q(match.property.name)) IS NULL", [value]) }
      }
      for (property, _) in had where !used.contains(property.name) { try file.run("ALTER TABLE \(q(root)) DROP COLUMN \(q(property.name))") }
      for (index, rename) in (renames[root] ?? []).enumerated() { try file.run("ALTER TABLE \(q(root)) RENAME COLUMN \(q(rename.0)) TO \(q("\u{1}\(index)"))") }
      for (index, rename) in (renames[root] ?? []).enumerated() { try file.run("ALTER TABLE \(q(root)) RENAME COLUMN \(q("\u{1}\(index)")) TO \(q(rename.1))") }
      for (property, entity) in added {
        if !property.isOptional, property.value == nil { throw refuse("Validation error missing attribute values on mandatory destination attribute: entity = \(entity.name), attribute = \(property.name)") }
        try file.run("ALTER TABLE \(q(root)) ADD COLUMN \(q(property.name))")
        if let value = property.value {
          // Children of the entity have the property too.
          let owners = entities.filter { $0.root == root && ($0.name == entity.name || entity.name == root) }.map(\.name)
          for owner in owners { try file.run("UPDATE \(q(root)) SET \(q(property.name)) = ? WHERE _ent = ?", [value, .text(owner)]) }
        }
      }
    }
    var keptJoins = Set<String>()
    for (join, was) in joins {
      let parts = join.split(separator: ".", maxSplits: 1).map(String.init), source = sources[parts[0]].map { "\($0.name).\(parts[1])" }
      if let before = [was, source, join].compactMap({ $0 }).first(where: { old.joins[$0] != nil }) {
        keptJoins.insert(before)
        if before != join { try file.run("DROP INDEX IF EXISTS \(q(before + " b"))"); try file.run("ALTER TABLE \(q(before)) RENAME TO \(q(join))"); try file.run("CREATE INDEX \(q(join + " b")) ON \(q(join)) (b)") }
        continue
      }
      try Self.createJoin(file, join)
      for item in saved where "\(item.entity.name).\(item.property.name)" == join { for row in item.rows { try file.run("INSERT OR IGNORE INTO \(q(join)) (a, b) VALUES (?, ?)", row) } }
    }
    for join in old.joins.keys where !keptJoins.contains(join) { try file.run("DROP TABLE \(q(join))") }
  }
}
extension Column: Codable {
  init(from decoder: any Decoder) throws {
    let parts = try decoder.singleValueContainer().decode([String].self)
    self = switch parts.first { case "i": .int(Int64(parts[1]) ?? 0); case "r": .real(Double(parts[1]) ?? 0); case "t": .text(parts[1]); case "b": .blob(Data(base64Encoded: parts[1]) ?? Data()); default: .null }
  }
  func encode(to encoder: any Encoder) throws {
    let parts: [String] = switch self { case .null: ["n"]; case .int(let value): ["i", "\(value)"]; case .real(let value): ["r", "\(value)"]; case .text(let value): ["t", value]; case .blob(let value): ["b", value.base64EncodedString()] }
    var container = encoder.singleValueContainer(); try container.encode(parts)
  }
}
