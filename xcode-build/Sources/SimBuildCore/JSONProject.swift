import Foundation

/// Reads `project.xcproj`, the JSON form of a project that Xcode has written since 27.2, and gives the same objects as
/// `project.pbxproj`, so that everything after it works the same way for both.
///
/// The JSON is a tree: a file says which phases it is in, and references are names or paths of names instead of ids.
struct JSONProject {
    typealias Object = XcodeProjectFile.Object
    typealias JSON = [String: Any]

    private(set) var objects: [String: Object] = [:]
    private(set) var project: Object = [:]
    private var count = 0
    private let directory: String
    /// A group, folder or file in the navigator, to find by name.
    private final class Item { let id: String, name: String; var children: [Item] = []; init(_ id: String, _ name: String) { (self.id, self.name) = (id, name) } }
    private var top = Item("root", "")
    private var targets: [String: String] = [:]
    private var phases: [(target: String, kind: String, name: String?, id: String)] = []

    static func read(_ data: Data, directory: String) throws -> JSONProject {
        guard let root = try JSONSerialization.jsonObject(with: strict(data)) as? JSON else { throw SimBuildError("not an object") }
        if let needed = root["required-capabilities"] as? [String], !needed.isEmpty {
            throw SimBuildError("the project needs a newer simbuild, with support for \(needed.joined(separator: ", "))")
        }
        return try JSONProject(root, directory: directory)
    }

    /// Xcode writes a comma after the last element too, and allows comments.
    private static func strict(_ data: Data) -> Data {
        let bytes = [UInt8](data)
        var result: [UInt8] = [], i = 0, comma: Int?
        result.reserveCapacity(bytes.count)
        while i < bytes.count {
            let c = bytes[i]
            switch c {
            case UInt8(ascii: "\""):
                comma = nil
                let start = i
                i += 1
                while i < bytes.count, bytes[i] != UInt8(ascii: "\"") { i += bytes[i] == UInt8(ascii: "\\") ? 2 : 1 }
                i = min(i + 1, bytes.count)
                result += bytes[start..<i]
                continue
            case UInt8(ascii: "/") where i + 1 < bytes.count && bytes[i + 1] == UInt8(ascii: "/"):
                while i < bytes.count, bytes[i] != 10 { i += 1 }
                continue
            case UInt8(ascii: "/") where i + 1 < bytes.count && bytes[i + 1] == UInt8(ascii: "*"):
                i += 2
                while i + 1 < bytes.count, !(bytes[i] == UInt8(ascii: "*") && bytes[i + 1] == UInt8(ascii: "/")) { i += 1 }
                i += 2
                continue
            case UInt8(ascii: ","): comma = result.count
            case UInt8(ascii: "]"), UInt8(ascii: "}"):
                if let comma { result[comma] = UInt8(ascii: " ") }
                comma = nil
            case 9, 10, 13, 32: break
            default: comma = nil
            }
            result.append(c)
            i += 1
        }
        return Data(result)
    }

    // MARK: Objects

    private mutating func add(_ isa: String, id: String? = nil, _ fields: [String: PlistValue?]) -> String {
        count += 1
        let id = id ?? "\(isa)-\(count)"
        var object = fields.compactMapValues { $0 }
        object["isa"] = .string(isa)
        objects[id] = object
        return id
    }
    private mutating func append(_ value: String, to key: String, of id: String) {
        let old = objects[id]?[key]?.array ?? []
        objects[id]?[key] = .array(old + [.string(value)])
    }

    private init(_ root: JSON, directory: String) throws {
        self.directory = directory
        var packages: [String: String] = [:], packageIDs: [String] = []
        for package in root["packages"] as? [JSON] ?? [] {
            let id: String, location: String
            if let path = package["path"] as? String {
                location = path
                id = add("XCLocalSwiftPackageReference", ["relativePath": .string(path)])
            } else {
                location = package["repository"] as? String ?? ""
                id = add("XCRemoteSwiftPackageReference", ["repositoryURL": .string(location), "requirement": Self.requirement(package["version"] as? JSON ?? [:])])
            }
            packages[packageIdentity(location)] = id
            packageIDs.append(id)
        }
        // Targets and phases first, since files name them.
        let targetList = root["targets"] as? [JSON] ?? []
        for target in targetList { addTarget(target) }
        var memberships: [(id: String, list: [Any])] = [], ids: [String] = []
        for item in root["files"] as? [JSON] ?? [] {
            let child = addReference(item, folder: directory, &memberships)
            top.children.append(child); ids.append(child.id)
        }
        let main = add("PBXGroup", ["sourceTree": .string("<group>"), "children": Self.list(ids)])
        for (id, list) in memberships { for member in list { join(member, ["fileRef": .string(id)]) } }
        for product in root["imported-products"] as? [JSON] ?? [] {
            let path = Self.path(product["path"] as? String ?? product["name"] as? String ?? "").path
            let id = add("PBXReferenceProxy", ["path": .string(path), "sourceTree": .string("BUILT_PRODUCTS_DIR")])
            for member in product["target-membership"] as? [Any] ?? [] { join(member, ["fileRef": .string(id)]) }
        }
        for target in targetList { finish(target, packages) }

        let names = (root["configurations"] as? [Any] ?? []).map { $0 as? String ?? ($0 as? JSON)?["name"] as? String ?? "" }
        let fallback = root["default-configuration"] as? String
        project = [
            "mainGroup": .string(main), "projectDirPath": .string(""),
            "developmentRegion": .string((root["localizations"] as? JSON)?["development"] as? String ?? "en"),
            "packageReferences": Self.list(packageIDs),
            "targets": Self.list(targetList.compactMap { ($0["name"] as? String).flatMap { targets[$0] } }),
            "buildConfigurationList": .string(configurations(root, names, fallback, files: root["configurations"])),
        ]
        project["projectReferences"] = .array(objects.filter { $0.value["isa"]?.string == "PBXFileReference" && $0.value["path"]?.string?.hasSuffix(".xcodeproj") == true }
            .keys.sorted().map { .dictionary(["ProjectRef": .string($0)]) })
        for target in targetList {
            guard let name = target["name"] as? String, let id = targets[name] else { continue }
            let list = configurations(target, names, fallback, files: target["specialized-configurations"])
            objects[id]?["buildConfigurationList"] = .string(list)
        }
    }

    /// One object for each configuration. Values that belong to only one of them have a `[config=…]` condition.
    private mutating func configurations(_ owner: JSON, _ names: [String], _ fallback: String?, files: Any?) -> String {
        let settings = Self.plist(owner["build-settings"] as? JSON ?? [:])
        var bases: [String: Any] = [:]
        for entry in files as? [Any] ?? [] {
            if let entry = entry as? JSON, let name = entry["name"] as? String, let file = entry["file"] { bases[name] = file }
        }
        let ids = names.map { name -> String in
            var fields: [String: PlistValue] = ["name": .string(name), "buildSettings": settings]
            if let file = bases[name] as? JSON, let anchor = file["anchor"].flatMap(find) {
                fields["baseConfigurationReferenceAnchor"] = .string(anchor)
                fields["baseConfigurationReferenceRelativePath"] = .string(Self.names(file["relative-path"] ?? "").joined(separator: "/"))
            } else if let id = bases[name].flatMap(find) {
                fields["baseConfigurationReference"] = .string(id)
            }
            return add("XCBuildConfiguration", fields)
        }
        return add("XCConfigurationList", ["buildConfigurations": Self.list(ids), "defaultConfigurationName": fallback.map { .string($0) }])
    }

    // MARK: Files

    private mutating func addReference(_ json: JSON, folder: String, _ memberships: inout [(id: String, list: [Any])]) -> Item {
        let place = Self.path(json["path"] as? String ?? "")
        let name = json["name"] as? String ?? place.path.lastPathComponent
        var fields: [String: PlistValue?] = ["path": place.path.isEmpty ? nil : .string(place.path), "name": .string(name), "sourceTree": .string(place.tree)]
        let own = place.tree == "SOURCE_ROOT" ? absolute(place.path, relativeTo: directory) : absolute(place.path, relativeTo: folder)
        let id = json["id"] as? String, members = json["target-membership"] as? [Any] ?? []
        let kind = json["kind"] as? String ?? "file-reference"
        switch kind {
        case "folder":
            let types = json["file-types"] as? JSON ?? [:], opaque = json["opaque-folders"] as? [String] ?? []
            fields["explicitFileTypes"] = Self.plist(types)
            fields["explicitFolders"] = Self.list(opaque)
            let item = Item(add("PBXFileSystemSynchronizedRootGroup", id: id, fields), name)
            for case let target as String in members { if let target = targets[target] { append(item.id, to: "fileSystemSynchronizedGroups", of: target) } }
            for exception in json["membership-exceptions"] as? [JSON] ?? [] { append(addException(exception), to: "exceptions", of: item.id) }
            return item
        case "group", "variant-group", "version-group":
            let isa = ["group": "PBXGroup", "variant-group": "PBXVariantGroup"][kind] ?? "XCVersionGroup"
            let children = (json["children"] as? [JSON] ?? []).map { addReference($0, folder: own, &memberships) }
            fields["children"] = Self.list(children.map(\.id))
            let item = Item(add(isa, id: id, fields), name)
            item.children = children
            if !members.isEmpty { memberships.append((item.id, members)) }
            return item
        default:
            if let type = json["type"] as? String {
                fields["explicitFileType"] = .string(type)
                fields["lastKnownFileType"] = .string(type)
            } else if place.path.pathExtension.isEmpty, Files.isDirectory(own) {
                fields["lastKnownFileType"] = .string("folder")
            }
            let item = Item(add("PBXFileReference", id: id, fields), name)
            if !members.isEmpty { memberships.append((item.id, members)) }
            return item
        }
    }

    private mutating func addException(_ json: JSON) -> String {
        let members = json["inclusions"] as? [String] ?? json["exclusions"] as? [String] ?? []
        var fields: [String: PlistValue?] = ["membershipExceptions": Self.list(members)]
        if let platforms = json["platforms"] as? JSON { fields["platformFiltersByRelativePath"] = Self.plist(platforms) }
        if let attributes = json["attributes"] as? [String: JSON] {
            fields["attributesByRelativePath"] = .dictionary(attributes.mapValues { Self.list(Self.attributes($0)) })
        }
        guard let target = json["target"] as? String else {
            fields["buildPhase"] = json["build-phase"].flatMap(phase).map { .string($0) }
            return add("PBXFileSystemSynchronizedGroupBuildPhaseMembershipExceptionSet", fields)
        }
        fields["target"] = targets[target].map { .string($0) }
        fields["publicHeaders"] = Self.list(json["public-headers"] as? [String] ?? [])
        fields["privateHeaders"] = Self.list(json["private-headers"] as? [String] ?? [])
        fields["additionalCompilerFlagsByRelativePath"] = Self.plist(json["compiler-flags"] as? JSON ?? [:])
        return add("PBXFileSystemSynchronizedBuildFileExceptionSet", fields)
    }

    /// Puts a file into a build phase. The entry is the phase alone, or an object with more about the file.
    private mutating func join(_ entry: Any, in target: String? = nil, _ fields: [String: PlistValue]) {
        let json = entry as? JSON
        guard let phase = phase(json?["build-phase"] ?? entry, in: target) else { return }
        var fields = fields, settings: [String: PlistValue] = [:]
        if let platforms = json?["platforms"] as? [String] { fields["platformFilters"] = Self.list(platforms) }
        if let flags = json?["arguments"] as? String { settings["COMPILER_FLAGS"] = .string(flags) }
        let attributes = Self.attributes(json ?? [:])
        if !attributes.isEmpty { settings["ATTRIBUTES"] = Self.list(attributes) }
        if !settings.isEmpty { fields["settings"] = .dictionary(settings) }
        append(add("PBXBuildFile", fields), to: "files", of: phase)
    }

    private static func attributes(_ json: JSON) -> [String] {
        var result: [String] = []
        if let role = json["header-role"] as? String { result.append(role.capitalized) }
        if json["is-weak"] as? Bool == true { result.append("Weak") }
        if json["code-sign-on-copy"] as? Bool == true { result.append("CodeSignOnCopy") }
        if json["header-preservation"] as? String == "remove-on-copy" { result.append("RemoveHeadersOnCopy") }
        return result
    }

    // MARK: Targets

    private mutating func addTarget(_ json: JSON) {
        guard let name = json["name"] as? String else { return }
        let isa = ["aggregate": "PBXAggregateTarget", "external-build-system": "PBXLegacyTarget"][json["kind"] as? String ?? ""] ?? "PBXNativeTarget"
        let type = (json["product-type"] as? String).map { "com.apple.product-type." + $0 } ?? json["full-product-type"] as? String
        var list: [String] = []
        for entry in json["build-phases"] as? [Any] ?? [] {
            let phase = entry as? JSON ?? [:], kind = entry as? String ?? phase["kind"] as? String ?? ""
            let id = addPhase(kind, phase)
            phases.append((name, kind, phase["name"] as? String, id))
            list.append(id)
        }
        let rules = (json["build-rules"] as? [JSON] ?? []).map { rule in
            // The keys of a script are those of a script phase.
            let script = rule["script"] as? String ?? (rule["script"] as? [String])?.joined(separator: "\n")
            return add("PBXBuildRule", ["filePatterns": (rule["file-patterns"] as? String).map { .string($0) }, "fileType": (rule["file-type"] as? String).map { .string($0) },
                                        "script": script.map { .string($0) }, "inputFiles": (rule["input-paths"] as? [String]).map(Self.list), "outputFiles": (rule["output-paths"] as? [String]).map(Self.list)])
        }
        targets[name] = add(isa, id: json["id"] as? String, ["name": .string(name), "productType": type.map { .string($0) }, "buildPhases": Self.list(list), "buildRules": Self.list(rules)])
    }

    private mutating func addPhase(_ kind: String, _ json: JSON) -> String {
        let kinds = ["compile-sources": "Sources", "frameworks": "Frameworks", "headers": "Headers", "resources": "Resources", "copy": "CopyFiles", "script": "ShellScript",
                     "apple-script": "AppleScript", "java-archive": "JavaArchive", "rez": "Rez"]
        var fields: [String: PlistValue?] = ["name": (json["name"] as? String).map { .string($0) }]
        if json["scope"] as? String == "install" { fields["runOnlyForDeploymentPostprocessing"] = .string("1") }
        if kind == "copy" {
            let places = ["root": "Wrapper", "contents-directory": "Wrapper", "build-products-directory": "ProductsDirectory", "frameworks-directory": "Frameworks",
                          "resources-directory": "Resources", "plugins-directory": "PlugIns", "executables-directory": "Executables"]
            let base = json["bundle-base-path"] as? String
            fields["dstSubfolder"] = .string(base.map { places[$0] ?? $0 } ?? "AbsolutePath")
            fields["dstPath"] = .string(json["relative-path"] as? String ?? "")
        } else if kind == "script" {
            fields["shellPath"] = .string(json["shell"] as? String ?? "/bin/sh")
            fields["shellScript"] = .string(json["script"] as? String ?? (json["script"] as? [String])?.joined(separator: "\n") ?? "")
            for (key, name) in ["input-paths": "inputPaths", "output-paths": "outputPaths", "input-file-list-paths": "inputFileListPaths", "output-file-list-paths": "outputFileListPaths"] {
                fields[name] = Self.list(json[key] as? [String] ?? [])
            }
            if json["run-on-every-build"] as? Bool == true { fields["alwaysOutOfDate"] = .string("1") }
        }
        return add("PBX\(kinds[kind] ?? kind)BuildPhase", id: json["id"] as? String, fields)
    }

    /// What a target says about other targets and packages, once all of them and the files are known.
    private mutating func finish(_ json: JSON, _ packages: [String: String]) {
        guard let name = json["name"] as? String, let id = targets[name] else { return }
        if let product = json["product"].flatMap(find) { objects[id]?["productReference"] = .string(product) }
        for entry in json["dependencies"] as? [Any] ?? [] {
            let dependency = entry as? JSON ?? [:]
            var fields: [String: PlistValue?] = ["platformFilters": (dependency["platforms"] as? [String]).map(Self.list)]
            switch dependency["kind"] as? String ?? "localTarget" {
            case "package": fields["productRef"] = .string(addProduct(dependency, packages))
            case "remoteTarget":
                let proxy = add("PBXContainerItemProxy", ["containerPortal": dependency["project"].flatMap(find).map { .string($0) }, "remoteInfo": (dependency["target"] as? String).map { .string($0) }])
                fields["targetProxy"] = .string(proxy)
            default: fields["target"] = (entry as? String ?? dependency["target"] as? String).flatMap { targets[$0] }.map { .string($0) }
            }
            append(add("PBXTargetDependency", fields), to: "dependencies", of: id)
        }
        for member in json["package-product-members"] as? [JSON] ?? [] {
            let product = addProduct(member, packages)
            append(product, to: "packageProductDependencies", of: id)
            if let phase = member["build-phase"] { join(phase, in: name, ["productRef": .string(product)]) }
        }
    }

    private mutating func addProduct(_ json: JSON, _ packages: [String: String]) -> String {
        let name = json["product-name"] as? String ?? "", isPlugin = json["product-type"] as? String == "build-tool-plugin"
        let package = (json["package"] as? String).flatMap { packages[packageIdentity($0)] }
        return add("XCSwiftPackageProductDependency", ["productName": .string(isPlugin && !name.hasPrefix("plugin:") ? "plugin:" + name : name), "package": package.map { .string($0) }])
    }

    private static func requirement(_ json: JSON) -> PlistValue {
        func one(_ kind: String, _ key: String, _ value: String) -> PlistValue { .dictionary(["kind": .string(kind), key: .string(value)]) }
        if let value = json["revision"] as? String { return one("revision", "revision", value) }
        if let value = json["branch"] as? String { return one("branch", "branch", value) }
        if let value = json["version"] as? String { return one("exactVersion", "version", value) }
        if let value = json["up-to-next-minor-version"] as? String { return one("upToNextMinorVersion", "minimumVersion", value) }
        if let value = json["up-to-next-major-version"] as? String { return one("upToNextMajorVersion", "minimumVersion", value) }
        let range = (json["version-range"] as? String)?.components(separatedBy: "..<")
        guard let low = range?.first ?? json["version-range-min"] as? String, let high = range?.last ?? json["version-range-max"] as? String else { return .dictionary([:]) }
        return .dictionary(["kind": .string("versionRange"), "minimumVersion": .string(low), "maximumVersion": .string(high)])
    }

    // MARK: References

    /// The parts of a path of names: "Group/File", or a list when a name has a slash in it.
    private static func names(_ reference: Any) -> [String] {
        if let text = reference as? String { return text.components(separatedBy: "/") }
        return (reference as? [Any] ?? []).compactMap { $0 as? String ?? ($0 as? JSON)?["name"] as? String }
    }
    /// The object that a reference to the navigator means: "id:…", or a path of names from the top.
    private func find(_ reference: Any) -> String? {
        if let text = reference as? String, text.hasPrefix("id:") { return String(text.dropFirst(3)) }
        var item = top
        for name in Self.names(reference) where name != "." {
            guard let next = item.children.first(where: { $0.name == name }) else { return nil }
            item = next
        }
        return item === top ? nil : item.id
    }
    /// "Target/compile-sources" or "Target/copy/Name", without the target where that is clear.
    private func phase(_ reference: Any) -> String? { phase(reference, in: nil) }
    private func phase(_ reference: Any, in target: String?) -> String? {
        if let text = reference as? String, text.hasPrefix("id:") { return String(text.dropFirst(3)) }
        let names = (target.map { [$0] } ?? []) + Self.names(reference)
        guard names.count >= 2 else { return nil }
        let name = names.count > 2 ? names[2...].joined(separator: "/") : nil
        return phases.first { $0.target == names[0] && $0.kind == names[1] && $0.name == name }?.id
            ?? phases.first { $0.target == names[0] && $0.kind == names[1] && name == nil }?.id
    }
    /// "<PRODUCTS>/App.app", "<PROJECT>/File", "/File" or "File", which is relative to the group.
    private static func path(_ text: String) -> (tree: String, path: String) {
        if text.hasPrefix("/") || text.hasPrefix("~") { return ("<absolute>", (text as NSString).expandingTildeInPath) }
        guard text.hasPrefix("<"), let end = text.range(of: ">/") else { return ("<group>", text.replacingOccurrences(of: "\\<", with: "<")) }
        let base = String(text[text.index(after: text.startIndex)..<end.lowerBound])
        let trees = ["PROJECT": "SOURCE_ROOT", "PRODUCTS": "BUILT_PRODUCTS_DIR", "SDK": "SDKROOT", "DEVELOPER": "DEVELOPER_DIR"]
        return (trees[base] ?? String(base.dropFirst(base.hasPrefix("USER:") ? 5 : 0)), String(text[end.upperBound...]))
    }
    private static func list(_ values: [String]) -> PlistValue { .array(values.map { .string($0) }) }
    private static func plist(_ json: JSON) -> PlistValue {
        .dictionary(json.compactMapValues { value in
            if let text = value as? String { return .string(text) }
            if let values = value as? [String] { return list(values) }
            return nil
        })
    }
}
