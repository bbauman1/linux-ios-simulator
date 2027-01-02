import Foundation

/// One version of a Core Data model, read from the `contents` file of an `.xcdatamodel`.
struct DataModel {
    struct Entity {
        var name: String
        /// Without its module.
        var className: String
        /// Empty for the module that the model is built into. Nil when the class has no module, as in Objective-C.
        var module: String?
        var parent: String?
        /// `class` for a whole generated class, `category` for an extension of the app's own class.
        var generation: String?
        var node: XMLTree
    }

    let path: String
    let name: String
    let root: XMLTree
    private(set) var entities: [Entity] = []
    private(set) var diagnostics: [Diagnostic] = []

    init(_ path: String) throws {
        self.path = path
        name = path.lastPathComponent.deletingPathExtension
        let contents = path.appending(path: "contents")
        guard Files.exists(contents) else { throw SimBuildError("\(path): this model has no contents file; save it with a newer Xcode") }
        guard let root = XMLTree.read(contents), root.name == "model" else { throw SimBuildError("\(contents): cannot read the model") }
        self.root = root
        entities = root.children.filter { $0.name == "entity" }.map { node in
            // `Name`, `.Name` for the model's own module, or `Module.Name`.
            let represented = (node.attributes["representedClassName"] ?? "").split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            return Entity(name: node.attributes["name"] ?? "",
                          className: represented.last.flatMap { $0.isEmpty ? nil : $0 } ?? "NSManagedObject",
                          module: represented.count == 2 ? represented[0] : nil, parent: node.attributes["parentEntity"],
                          generation: node.attributes["codeGenerationType"], node: node)
        }
        check()
    }

    /// The versions of an `.xcdatamodeld`, or the model itself, and the one in use.
    static func versions(_ path: String) throws -> (all: [String], current: String) {
        if path.pathExtension == "xcdatamodel" { return ([path], path) }
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: path)) ?? []).filter { $0.pathExtension == "xcdatamodel" }.sorted()
        guard let first = names.first else { throw SimBuildError("\(path): there is no model in it") }
        var current: String?
        if let data = FileManager.default.contents(atPath: path.appending(path: ".xccurrentversion")),
           let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] {
            current = plist["_XCCurrentVersionName"] as? String
        }
        if let current, !names.contains(current) { throw SimBuildError("\(path): the current version, \(current), is missing") }
        let original = path.lastPathComponent.deletingPathExtension + ".xcdatamodel"
        return (names.map { path.appending(path: $0) }, path.appending(path: current ?? (names.contains(original) ? original : first)))
    }

    static func resourceName(_ path: String) -> String {
        path.lastPathComponent.deletingPathExtension + (path.pathExtension == "xcdatamodeld" ? ".momd" : ".mom")
    }

    private func entity(_ name: String?) -> Entity? { entities.first { $0.name == name } }
    private func flag(_ node: XMLTree, _ name: String) -> Bool { node.attributes[name] == "YES" }
    private func isToMany(_ node: XMLTree) -> Bool { flag(node, "toMany") }

    // MARK: Checks

    /// Attributes and elements that this file knows about. Anything else is reported.
    private static let known: [String: Set<String>] = [
        "model": ["type", "documentVersion", "lastSavedToolsVersion", "systemVersion", "minimumToolsVersion", "sourceLanguage", "usedWithCloudKit",
                  "usedWithSwiftData", "userDefinedModelVersionIdentifier", "name", "macOSVersion", "iOSVersion"],
        "entity": ["name", "representedClassName", "parentEntity", "isAbstract", "codeGenerationType", "syncable", "elementID",
                   "versionHashModifier", "coreSpotlightDisplayNameExpression"],
        "attribute": ["name", "attributeType", "optional", "transient", "indexed", "syncable", "usesScalarValueType", "defaultValueString",
                      "defaultDateTimeInterval", "minValueString", "maxValueString", "minDateTimeInterval", "maxDateTimeInterval",
                      "regularExpressionString", "valueTransformerName", "customClassName", "allowsExternalBinaryDataStorage",
                      "elementID", "versionHashModifier", "derived", "derivationExpression", "spotlightIndexingEnabled",
                      "preserveAfterDeletion", "allowsCloudEncryption", "storedInTruthFile"],
        "relationship": ["name", "optional", "transient", "toMany", "ordered", "minCount", "maxCount", "deletionRule", "destinationEntity",
                         "inverseName", "inverseEntity", "indexed", "syncable", "elementID", "versionHashModifier", "spotlightIndexingEnabled",
                         "storedInTruthFile"],
        "fetchedProperty": ["name", "optional", "transient", "syncable", "indexed", "elementID", "versionHashModifier"],
        "fetchRequest": ["name", "entity", "predicateString", "fetchLimit", "fetchBatchSize", "resultType", "includeSubentities",
                         "includePropertyValues", "returnObjectsAsFaults", "returnDistinctResults", "includesPendingChanges"],
        "fetchIndex": ["name"], "fetchIndexElement": ["property", "expression", "expressionType", "type", "order"],
        "configuration": ["name", "usedWithCloudKit"], "memberEntity": ["name"], "constraint": ["value"], "index": ["value"], "entry": ["key", "value"],
        "userInfo": [], "uniquenessConstraints": [], "uniquenessConstraint": [], "compoundIndexes": [], "compoundIndex": [], "elements": [], "element": [],
    ]

    private mutating func check() {
        var found: [Diagnostic] = []
        func report(_ severity: Diagnostic.Severity, _ message: String) { found.append(Diagnostic(severity: severity, message: message, path: path)) }
        func visit(_ node: XMLTree) {
            guard node.name != "elements" else { return }
            guard let attributes = Self.known[node.name] else { return report(.warning, "<\(node.name)> is not supported yet") }
            for name in node.attributes.keys.sorted() where !attributes.contains(name) {
                report(.warning, "\(name) of <\(node.name)> is not supported yet")
            }
            node.children.forEach(visit)
        }
        visit(root)
        for entity in entities {
            if let parent = entity.parent {
                var next: String? = parent, seen: Set = [entity.name]
                while let name = next, seen.insert(name).inserted { next = self.entity(name)?.parent }
                if self.entity(parent) == nil { report(.error, "\(entity.name): the parent entity \(parent) does not exist") }
                else if next != nil { report(.error, "\(entity.name): its parent entities form a circle") }
            }
            for node in entity.node.children where node.name == "relationship" {
                let name = "\(entity.name).\(node.attributes["name"] ?? "")"
                guard let destination = self.entity(node.attributes["destinationEntity"]) else {
                    report(.error, "\(name): the destination entity does not exist")
                    continue
                }
                guard let inverse = node.attributes["inverseName"] else { continue }
                // An inverse may be declared by a parent of the destination.
                var owner: Entity? = self.entity(node.attributes["inverseEntity"]) ?? destination, steps = 0
                while let candidate = owner, steps <= entities.count,
                      !candidate.node.children.contains(where: { $0.name == "relationship" && $0.attributes["name"] == inverse }) {
                    owner = self.entity(candidate.parent)
                    steps += 1
                }
                if owner == nil || steps > entities.count { report(.error, "\(name): the inverse relationship \(inverse) does not exist") }
            }
        }
        var names: [String: Int] = [:]
        for diagnostic in found { names[diagnostic.message, default: 0] += 1 }
        diagnostics = found.filter { names.removeValue(forKey: $0.message) != nil }
    }

    // MARK: The compiled model

    func compiled(moduleName: String) -> NibValue {
        var result: [String: NibValue] = ["version": .int(1)]
        let identifier = root.attributes["userDefinedModelVersionIdentifier"] ?? ""
        result["versionIdentifiers"] = .array(identifier.isEmpty ? [] : [.string(identifier)])
        result["entities"] = .array(entities.map { compile($0, moduleName) })
        result["configurations"] = list(root, "configuration") { node in
            ["name": text(node, "name"), "entities": .array(node.children.compactMap { text($0, "name") })]
        }
        result["fetchRequests"] = list(root, "fetchRequest", fetchRequest)
        return .object(result)
    }

    private func text(_ node: XMLTree, _ name: String) -> NibValue? {
        node.attributes[name].flatMap { $0.isEmpty ? nil : .string($0) }
    }
    private func number(_ node: XMLTree, _ name: String) -> NibValue? { node.attributes[name].flatMap(Int.init).map { .int($0) } }
    private func yes(_ node: XMLTree, _ name: String) -> NibValue? { flag(node, name) ? .bool(true) : nil }

    private func list(_ node: XMLTree, _ name: String, _ convert: (XMLTree) -> [String: NibValue?]) -> NibValue? {
        let items = node.children.filter { $0.name == name }.map { NibValue.object(convert($0).compactMapValues { $0 }) }
        return items.isEmpty ? nil : .array(items)
    }

    private func common(_ node: XMLTree) -> [String: NibValue?] {
        let information = node.children.first { $0.name == "userInfo" }?.children.filter { $0.name == "entry" } ?? []
        return ["name": text(node, "name"), "renamingIdentifier": text(node, "elementID"), "versionHashModifier": text(node, "versionHashModifier"),
                "userInfo": information.isEmpty ? nil : .object(Dictionary(
                    information.map { ($0.attributes["key"] ?? "", .string($0.attributes["value"] ?? "")) }, uniquingKeysWith: { $1 }))]
    }

    private func property(_ node: XMLTree) -> [String: NibValue?] {
        common(node).merging(["optional": yes(node, "optional"), "transient": yes(node, "transient"),
                              "indexedBySpotlight": yes(node, "spotlightIndexingEnabled")]) { $1 }
    }

    private func compile(_ entity: Entity, _ moduleName: String) -> NibValue {
        let node = entity.node
        var result = common(node)
        result["class"] = .string(entity.className)
        result["module"] = entity.module.map { .string($0.isEmpty ? moduleName : $0) }
        result["parent"] = entity.parent.map { .string($0) }
        result["abstract"] = yes(node, "isAbstract")
        result["spotlightDisplayName"] = text(node, "coreSpotlightDisplayNameExpression")
        result["attributes"] = list(node, "attribute", attribute)
        result["relationships"] = list(node, "relationship", relationship)
        result["fetchedProperties"] = list(node, "fetchedProperty") { node in
            property(node).merging(["fetchRequest": node.children.first { $0.name == "fetchRequest" }
                .map { .object(fetchRequest($0).compactMapValues { $0 }) }]) { $1 }
        }
        result["indexes"] = indexes(node)
        let constraints = node.all("uniquenessConstraint").map { NibValue.array($0.children.compactMap { text($0, "value") }) }
        if !constraints.isEmpty { result["uniquenessConstraints"] = .array(constraints) }
        return .object(result.compactMapValues { $0 })
    }

    private func attribute(_ node: XMLTree) -> [String: NibValue?] {
        let type = node.attributes["attributeType"] ?? "Undefined"
        var result = property(node)
        result["type"] = .string(type)
        result["default"] = value(node, "default", type)
        result["minimum"] = value(node, "min", type)
        result["maximum"] = value(node, "max", type)
        result["regularExpression"] = text(node, "regularExpressionString")
        result["class"] = text(node, "customClassName")
        result["valueTransformer"] = text(node, "valueTransformerName")
        result["externalStorage"] = yes(node, "allowsExternalBinaryDataStorage")
        result["derivation"] = flag(node, "derived") ? text(node, "derivationExpression") : nil
        result["preservedAfterDeletion"] = yes(node, "preserveAfterDeletion")
        result["cloudEncryption"] = yes(node, "allowsCloudEncryption")
        return result
    }

    /// The length limits of a string are numbers, and its default is text.
    private func value(_ node: XMLTree, _ prefix: String, _ type: String) -> NibValue? {
        if type == "Date" { return node.attributes[prefix + "DateTimeInterval"].flatMap(Double.init).map { .double($0) } }
        guard let raw = node.attributes[prefix + "ValueString"] else { return nil }
        switch type {
        case "Integer 16", "Integer 32", "Integer 64": return Int(raw).map { .int($0) } ?? Double(raw).flatMap { Int(exactly: $0.rounded()) }.map { .int($0) }
            ?? (prefix == "default" && !raw.isEmpty ? .int(0) : nil) // such as NO, left from an attribute that was a Boolean
        case "Double", "Float": return Double(raw).map { .double($0) }
        case "Boolean": return .bool(["YES", "1", "TRUE"].contains(raw.uppercased()))
        case "String" where prefix != "default": return Int(raw).map { .int($0) }
        default: return .string(raw)
        }
    }

    private func relationship(_ node: XMLTree) -> [String: NibValue?] {
        let toMany = isToMany(node)
        return property(node).merging([
            "destination": text(node, "destinationEntity"), "inverse": text(node, "inverseName"),
            "toMany": toMany ? .bool(true) : nil, "ordered": yes(node, "ordered"),
            "minimumCount": number(node, "minCount"), "maximumCount": toMany ? number(node, "maxCount") : .int(1),
            "deleteRule": .string(["Nullify": "nullify", "Cascade": "cascade", "Deny": "deny"][node.attributes["deletionRule"] ?? ""] ?? "noAction"),
        ]) { $1 }
    }

    private func fetchRequest(_ node: XMLTree) -> [String: NibValue?] {
        var result: [String: NibValue?] = ["name": text(node, "name"), "entity": text(node, "entity"), "predicate": text(node, "predicateString")]
        for (key, name) in [("limit", "fetchLimit"), ("batchSize", "fetchBatchSize"), ("resultType", "resultType")] { result[key] = number(node, name) }
        for name in ["includeSubentities", "includePropertyValues", "returnObjectsAsFaults", "returnDistinctResults", "includesPendingChanges"] {
            if node.attributes[name] != nil { result[name] = .bool(flag(node, name)) }
        }
        return result
    }

    /// Named indexes, and the two older ways of asking for one.
    private func indexes(_ node: XMLTree) -> NibValue? {
        var result = node.children.filter { $0.name == "fetchIndex" }.map { index -> NibValue in
            let elements = list(index, "fetchIndexElement") { node in
                ["property": text(node, "property"), "expression": text(node, "expression"), "expressionType": text(node, "expressionType"),
                 "type": .string((node.attributes["type"] ?? "Binary").lowercased()), "ascending": .bool(node.attributes["order"] != "descending")]
            }
            return .object(["name": .string(index.attributes["name"] ?? ""), "elements": elements ?? .array([])])
        }
        func binary(_ names: [String]) -> NibValue {
            .object(["elements": .array(names.map { .object(["property": .string($0), "type": .string("binary"), "ascending": .bool(true)]) })])
        }
        result += node.all("compoundIndex").map { binary($0.children.compactMap { $0.attributes["value"] }) }
        result += node.children.filter { flag($0, "indexed") }.compactMap { $0.attributes["name"].map { binary([$0]) } }
        return result.isEmpty ? nil : .array(result)
    }

    // MARK: Generated classes

    var generatesSwift: Bool { entities.contains { $0.generation != nil } && root.attributes["sourceLanguage"] == "Swift" }
    var generatesObjectiveC: Bool { entities.contains { $0.generation != nil } && root.attributes["sourceLanguage"] != "Swift" }

    /// The generated classes that some of the app's own code declares `Identifiable`, which can be said only once.
    func identifiable(in sources: [String]) -> [String] {
        let names = entities.filter { $0.generation != nil }.map(\.className)
        let texts = sources.compactMap(readText).filter { $0.contains("Identifiable") }
        return names.filter { name in
            texts.contains { $0.range(of: "(extension|class)\\s+\(NSRegularExpression.escapedPattern(for: name))\\s*:[^{]*\\bIdentifiable\\b", options: .regularExpression) != nil }
        }
    }

    /// The classes and extensions that Xcode generates for this model, in one file.
    /// `identifiable` names the classes that the app itself declares `Identifiable`.
    /// With `macros`, for compilers without Objective-C: `CoreData` from frameworks/ has macros that do what `@NSManaged` does.
    func swiftSource(macros: Bool = false, nonisolated: Bool = false, identifiable: Set<String> = []) -> String {
        var text = "// Generated from \(name).xcdatamodel. Changes are overwritten.\n\npublic import Foundation\npublic import CoreData\n"
        for entity in entities where entity.generation != nil { text += "\n" + source(entity, declaresIdentifiable: !identifiable.contains(entity.className)) }
        // In a target whose code is the main actor's, these classes still belong to the queue of their context, as the class above them does.
        if nonisolated { text = text.replacing(#/(?m)^(?:public class|extension) /#) { "nonisolated " + $0.0 } }
        guard macros else { return text }
        return text.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("@objc(") }
            .map { line in
                line.replacingOccurrences(of: "    @nonobjc public", with: "    public")
                    .replacingOccurrences(of: "    @NSManaged public func", with: "    @_NSManagedFunction public func")
                    .replacingOccurrences(of: "    @NSManaged public var", with: "    @_NSManaged public var")
            }.joined(separator: "\n")
    }

    private func source(_ entity: Entity, declaresIdentifiable: Bool) -> String {
        let type = entity.className
        var text = ""
        if entity.generation == "class" {
            let parent = self.entity(entity.parent)?.className ?? "NSManagedObject"
            text += "@objc(\(type))\npublic class \(type): \(parent) {}\n\n"
        }
        text += """
        extension \(type) {
            @nonobjc public class func fetchRequest() -> NSFetchRequest<\(type)> {
                return NSFetchRequest<\(type)>(entityName: "\(entity.name)")
            }


        """
        func byName(_ kind: String) -> [XMLTree] {
            entity.node.children.filter { $0.name == kind }.sorted { ($0.attributes["name"] ?? "") < ($1.attributes["name"] ?? "") }
        }
        func declare(_ node: XMLTree, _ type: String) { text += "    @NSManaged public var \(escaped(node.attributes["name"] ?? "")): \(type)\n" }
        for node in byName("attribute") { declare(node, swiftType(node)) }
        for node in byName("relationship") {
            declare(node, isToMany(node) ? (flag(node, "ordered") ? "NSOrderedSet?" : "NSSet?") : destination(node) + "?")
        }
        for node in byName("fetchedProperty") { declare(node, "[\(fetched(node))]?") }
        text += "}\n"
        for node in byName("relationship") where isToMany(node) { text += "\n" + accessors(node, of: type) }
        // A child already conforms through its parent.
        if entity.parent == nil, declaresIdentifiable { text += "\nextension \(type): Identifiable {}\n" }
        return text
    }

    private func destination(_ node: XMLTree) -> String { entity(node.attributes["destinationEntity"])?.className ?? "NSManagedObject" }
    private func fetched(_ node: XMLTree) -> String { entity(node.first("fetchRequest")?.attributes["entity"])?.className ?? "NSManagedObject" }

    private func swiftType(_ node: XMLTree) -> String {
        let scalar = flag(node, "usesScalarValueType")
        switch node.attributes["attributeType"] ?? "" {
        case "Integer 16": return scalar ? "Int16" : "NSNumber?"
        case "Integer 32": return scalar ? "Int32" : "NSNumber?"
        case "Integer 64": return scalar ? "Int64" : "NSNumber?"
        case "Double": return scalar ? "Double" : "NSNumber?"
        case "Float": return scalar ? "Float" : "NSNumber?"
        case "Boolean": return scalar ? "Bool" : "NSNumber?"
        case "Date": return scalar ? "TimeInterval" : "Date?"
        case "Decimal": return "NSDecimalNumber?"
        case "String": return "String?"
        case "Binary": return "Data?"
        case "UUID": return "UUID?"
        case "URI": return "URL?"
        default: return (node.attributes["customClassName"].flatMap { $0.isEmpty ? nil : $0 } ?? "NSObject") + "?"
        }
    }

    private func accessors(_ node: XMLTree, of type: String) -> String {
        let property = node.attributes["name"] ?? "", value = destination(node)
        let name = property.prefix(1).uppercased() + property.dropFirst()
        var methods: [(String, String)] = []
        let set = flag(node, "ordered") ? "NSOrderedSet" : "NSSet"
        if flag(node, "ordered") {
            methods += [
                ("insertObject:in\(name)AtIndex:", "insertInto\(name)(_ value: \(value), at idx: Int)"),
                ("removeObjectFrom\(name)AtIndex:", "removeFrom\(name)(at idx: Int)"),
                ("insert\(name):atIndexes:", "insertInto\(name)(_ values: [\(value)], at indexes: NSIndexSet)"),
                ("remove\(name)AtIndexes:", "removeFrom\(name)(at indexes: NSIndexSet)"),
                ("replaceObjectIn\(name)AtIndex:withObject:", "replace\(name)(at idx: Int, with value: \(value))"),
                ("replace\(name)AtIndexes:with\(name):", "replace\(name)(at indexes: NSIndexSet, with values: [\(value)])"),
            ]
        }
        methods += [
            ("add\(name)Object:", "addTo\(name)(_ value: \(value))"), ("remove\(name)Object:", "removeFrom\(name)(_ value: \(value))"),
            ("add\(name):", "addTo\(name)(_ values: \(set))"), ("remove\(name):", "removeFrom\(name)(_ values: \(set))"),
        ]
        return "// Accessors for \(property)\nextension \(type) {\n"
            + methods.map { "    @objc(\($0))\n    @NSManaged public func \($1)\n" }.joined(separator: "\n") + "}\n"
    }

    private func escaped(_ name: String) -> String {
        let keywords: Set = ["class", "default", "extension", "in", "is", "as", "let", "var", "func", "import", "internal", "operator",
                             "private", "protocol", "public", "return", "self", "static", "struct", "enum", "switch", "case", "where", "while", "for",
                             "if", "else", "do", "repeat", "guard", "break", "continue", "throw", "throws", "try", "catch", "true", "false", "nil",
                             "init", "deinit", "subscript", "typealias", "associatedtype", "inout", "defer", "fallthrough", "rethrows", "super", "any"]
        return keywords.contains(name) ? "`\(name)`" : name
    }
}

extension ToolSteps {
    public static func mappingModel(_ path: String, moduleName: String, output: String) throws {
        try Files.writeIfChanged(JSONSerialization.data(withJSONObject: MappingModel(path, moduleName: moduleName).compiled, options: .sortedKeys), to: output)
    }

    /// The `versionHash` that our Core Data finds for each entity of a compiled model, see `fingerprint` in
    /// frameworks/Sources/CoreData/Model.swift. Apps look them up in `VersionInfo.plist` to find the versions of a model.
    static func versionHashes(_ model: String) -> [String: Data] {
        func list(_ value: Any?) -> [[String: Any]] { value as? [[String: Any]] ?? [] }
        let types = ["Integer 16": 100, "Integer 32": 200, "Integer 64": 300, "Decimal": 400, "Double": 500, "Float": 600, "String": 700, "Boolean": 800,
                     "Date": 900, "Binary": 1000, "UUID": 1100, "URI": 1200, "Transformable": 1800, "Composite": 2100]
        let json = (try? JSONSerialization.jsonObject(with: Data(model.utf8))) as? [String: Any] ?? [:], entities = list(json["entities"])
        func fingerprints(_ entity: [String: Any]) -> [String] {
            func common(_ node: [String: Any]) -> String {
                "\(node["name"] as? String ?? "")|\(node["optional"] as? Bool ?? false)|\(node["transient"] as? Bool ?? false)|\(node["versionHashModifier"] as? String ?? "")"
            }
            let parent = entities.first { $0["name"] as? String == entity["parent"] as? String && entity["parent"] != nil }
            return (parent.map(fingerprints) ?? []) + list(entity["attributes"]).map { common($0) + "|\(types[$0["type"] as? String ?? ""] ?? 0)" }
                + list(entity["relationships"]).map {
                    common($0) + "|\($0["destination"] as? String ?? "")|\($0["inverse"] as? String ?? "")|\($0["toMany"] as? Bool == true)|\($0["ordered"] as? Bool ?? false)"
                }
                + list(entity["fetchedProperties"]).map(common)
        }
        return Dictionary(entities.map { entity in
            let name = entity["name"] as? String ?? ""
            return (name, sha256(Data((name + fingerprints(entity).sorted().joined(separator: ";")).utf8)))
        }) { $1 }
    }

    /// Writes `Model.momd`, or `Model.mom` for a model without versions.
    public static func dataModel(_ path: String, moduleName: String, output: String, stamp: String) throws {
        let versions = try DataModel.versions(path)
        var written: Set<String> = []
        var failed = false
        var hashes: [String: [String: Data]] = [:]
        func write(_ version: String, to file: String) throws {
            let model = try DataModel(version)
            for diagnostic in model.diagnostics {
                print(diagnostic.description)
                if diagnostic.severity == .error { failed = true }
            }
            let text = try jsonText(model.compiled(moduleName: moduleName))
            try Files.writeIfChanged(text + "\n", to: file)
            hashes[file.lastPathComponent.deletingPathExtension] = versionHashes(text)
            written.insert(file.lastPathComponent)
        }
        if path.pathExtension == "xcdatamodel" {
            try write(path, to: output)
        } else {
            for version in versions.all {
                // Written by Xcode 3, in a binary form. It only served to open stores of that time.
                guard version == versions.current || Files.exists(version.appending(path: "contents")) else {
                    print(Diagnostic(severity: .warning, message: "left out, this old version of the model has no contents file", path: version).description)
                    continue
                }
                try write(version, to: output.appending(path: version.lastPathComponent.deletingPathExtension + ".mom"))
            }
            let information: [String: Any] = ["NSManagedObjectModel_CurrentVersionName": versions.current.lastPathComponent.deletingPathExtension,
                                              "NSManagedObjectModel_VersionHashes": hashes]
            try Files.writeIfChanged(PropertyListSerialization.data(fromPropertyList: information, format: .binary, options: 0),
                                     to: output.appending(path: "VersionInfo.plist"))
            written.insert("VersionInfo.plist")
            for name in try FileManager.default.contentsOfDirectory(atPath: output) where !written.contains(name) {
                try FileManager.default.removeItem(atPath: output.appending(path: name))
            }
        }
        if failed { throw SimBuildError("\(path): the model has errors") }
        try touch(stamp)
    }

    public static func dataModelClasses(_ path: String, output: String, macros: Bool = false, nonisolated: Bool = false, identifiable: [String] = []) throws {
        try Files.writeIfChanged(DataModel(DataModel.versions(path).current).swiftSource(macros: macros, nonisolated: nonisolated, identifiable: Set(identifiable)), to: output)
    }
}
