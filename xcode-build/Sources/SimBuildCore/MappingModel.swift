import Foundation

/// A Core Data mapping model, read from the `xcmapping.xml` of an `.xcmappingmodel`. Written as described in contracts/compiled-data-models.md.
struct MappingModel {
    let compiled: [String: Any]

    static func resourceName(_ path: String) -> String { path.lastPathComponent.deletingPathExtension + ".cdm" }

    init(_ path: String, moduleName: String) throws {
        let file = path.appending(path: "xcmapping.xml")
        guard var data = FileManager.default.contents(atPath: file) else { throw SimBuildError("\(file): cannot read the mapping model") }
        // It holds a copy of both models, which can be larger than the parser takes.
        for key in ["sourcemodeldata", "destinationmodeldata"] {
            if let start = data.range(of: Data("name=\"\(key)\" type=\"binary\">".utf8)), let end = data[start.upperBound...].firstIndex(of: UInt8(ascii: "<")) { data.removeSubrange(start.upperBound..<end) }
        }
        guard let root = XMLTree.parse(data) else { throw SimBuildError("\(path): cannot read the mapping model") }
        // The file is itself a store of Core Data: objects with attributes, and relationships by id.
        struct Object { var type: String, values: [String: String] = [:], links: [String: [String]] = [:] }
        var objects: [String: Object] = [:], order: [String] = []
        for node in root.all("object") {
            guard let id = node.attributes["id"] else { continue }
            var object = Object(type: node.attributes["type"] ?? "")
            for child in node.children {
                guard let name = child.attributes["name"] else { continue }
                if child.name == "attribute" { object.values[name] = child.text }
                if child.name == "relationship" { object.links[name] = (child.attributes["idrefs"] ?? "").split(separator: " ").map(String.init) }
            }
            objects[id] = object
            order.append(id)
        }
        guard let model = objects.values.first(where: { $0.type == "XDDEVMAPPINGMODEL" }) else { throw SimBuildError("\(file): there is no mapping model in it") }
        func text(_ value: String?) -> String? { value.flatMap { $0.isEmpty ? nil : $0 } }
        func version(_ key: String) -> String { (model.values[key] ?? "").lastPathComponent.deletingPathExtension }
        func properties(_ ids: [String]?) throws -> [[String: Any]] {
            try (ids ?? []).compactMap { objects[$0] }.sorted { ($0.values["name"] ?? "") < ($1.values["name"] ?? "") }.map { property in
                var result: [String: Any] = ["name": property.values["name"] ?? ""]
                if let data = text(property.values["valueexpressiondata"]) {
                    guard let bytes = Data(base64Encoded: data, options: .ignoreUnknownCharacters), let expression = ArchivedExpression(bytes)?.format else {
                        throw SimBuildError("\(file): cannot read the expression of \(property.values["name"] ?? "")")
                    }
                    result["expression"] = expression
                }
                return result
            }
        }
        let entities = order.compactMap { objects[$0] }.filter { $0.type == "XDDEVENTITYMAPPING" }
            .sorted { (Int($0.values["mappingnumber"] ?? "") ?? 0) < (Int($1.values["mappingnumber"] ?? "") ?? 0) }
        compiled = ["version": 1, "source": version("sourcemodelpath"), "destination": version("destinationmodelpath"), "entities": try entities.map { entity in
            var result: [String: Any] = ["attributes": try properties(entity.links["attributemappings"]), "relationships": try properties(entity.links["relationshipmappings"])]
            result["source"] = text(entity.values["sourcename"])
            result["destination"] = text(entity.values["destinationname"])
            result["name"] = text(entity.values["name"])
            if let policy = text(entity.values["migrationpolicyclassname"]) { result["policy"] = policy.contains(".") ? policy : "\(moduleName).\(policy)" }
            return result
        }]
    }
}

/// An NSExpression in a keyed archive, turned back into its format string.
struct ArchivedExpression {
    let format: String

    init?(_ data: Data) {
        // Foundation reads the archive's references as objects of a private type. As XML, under another key, they are plain numbers.
        guard let any = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let xml = (try? PropertyListSerialization.data(fromPropertyList: any, format: .xml, options: 0)).map({ String(decoding: $0, as: UTF8.self) }) else { return nil }
        let data = Data(xml.replacingOccurrences(of: "<key>CF$UID</key>", with: "<key>reference</key>").utf8)
        guard let archive = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any],
              let objects = archive["$objects"] as? [Any], let top = archive["$top"] as? [String: Any], let root = top["root"] ?? top.values.first else { return nil }
        func object(_ value: Any?) -> Any? {
            guard let index = (value as? [String: Any])?["reference"] as? Int else { return value }
            guard objects.indices.contains(index), objects[index] as? String != "$null" else { return nil }
            return objects[index]
        }
        func name(_ value: [String: Any]) -> String { (object(value["$class"]) as? [String: Any])?["$classname"] as? String ?? "" }
        func list(_ value: Any?) -> [Any] { ((object(value) as? [String: Any])?["NS.objects"] as? [Any]) ?? [] }
        func constant(_ value: Any?) -> String? {
            switch object(value) {
            case nil: return "nil"
            case let text as String: return "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
            case let number as NSNumber: return "\(number)"
            case let other as [String: Any]:
                if let text = other["NS.string"] as? String { return constant(text) }
                if let time = other["NS.time"] as? NSNumber { return "CAST(\(time), \"NSDate\")" }
                return nil
            default: return nil
            }
        }
        func written(_ value: Any?) -> String? {
            guard let node = object(value) as? [String: Any] else { return nil }
            switch name(node) {
            case "NSSelfExpression": return "SELF"
            case "NSConstantValueExpression": return constant(node["NSConstantValue"])
            case "NSVariableExpression": return (object(node["NSVariable"]) as? String).map { "$" + $0 }
            case "NSKeyPathSpecifierExpression": return object(node["NSKeyPath"]) as? String
            case "NSAggregateExpression":
                let items = list(node["NSCollection"]).map(written)
                return items.contains { $0 == nil } ? nil : "{" + items.compactMap { $0 }.joined(separator: ", ") + "}"
            case "NSKeyPathExpression":
                guard let path = list(node["NSArguments"]).first.flatMap(written) else { return nil }
                guard let base = written(node["NSOperand"]), base != "SELF" else { return path }
                return "\(base).\(path)"
            case "NSFunctionExpression":
                guard let selector = object(node["NSSelectorName"]) as? String else { return nil }
                let arguments = list(node["NSArguments"]).map(written)
                guard !arguments.contains(where: { $0 == nil }) else { return nil }
                let all = arguments.compactMap { $0 }
                // Built-in functions belong to a class of Foundation, others to an object.
                let operand = object(node["NSOperand"]) as? [String: Any]
                if let operand, name(operand) == "NSConstantValueExpression", let owner = object(operand["NSConstantValue"]) as? [String: Any], owner["NSClassName"] != nil || owner["NSConstantValueClassName"] != nil || name(owner).contains("ClassReference") {
                    return "\(selector)(\(all.joined(separator: ", ")))"
                }
                guard let target = written(node["NSOperand"]) else { return "\(selector)(\(all.joined(separator: ", ")))" }
                return "FUNCTION(" + ([target, "\"\(selector)\""] + all).joined(separator: ", ") + ")"
            default: return nil
            }
        }
        guard let format = written(root) else { return nil }
        self.format = format
    }
}
