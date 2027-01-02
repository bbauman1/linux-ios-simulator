import Foundation

struct RemotePackage: Hashable {
    var url: String
    var requirement: [String: String]

    var manifestLine: String? {
        let location = ".package(url: \(swiftLiteral(url)), "
        func value(_ key: String) -> String { swiftLiteral(requirement[key] ?? "") }
        switch requirement["kind"] {
        case "upToNextMajorVersion": return location + "from: \(value("minimumVersion")))"
        case "upToNextMinorVersion": return location + ".upToNextMinor(from: \(value("minimumVersion"))))"
        case "exactVersion": return location + "exact: \(value("version")))"
        case "versionRange": return location + "\(value("minimumVersion"))..<\(value("maximumVersion")))"
        case "branch": return location + "branch: \(value("branch")))"
        case "revision": return location + "revision: \(value("revision")))"
        default: return nil
        }
    }
}

func swiftLiteral(_ text: String) -> String {
    "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
}

/// SwiftPM's name for a package: the last part of its address, in lower case.
func packageIdentity(_ location: String) -> String {
    var name = location
    while name.hasSuffix("/") { name.removeLast() }
    name = name.split(whereSeparator: { $0 == "/" || $0 == ":" }).last.map(String.init) ?? name
    if name.hasSuffix(".git") { name = String(name.dropLast(4)) }
    return name.lowercased()
}

/// Turns SwiftPM packages into the same kind of targets as Xcode projects.
///
/// SwiftPM does the version resolution and reads the manifests. The targets are then laid out here,
/// because SwiftPM would plan them for Linux and drop everything that is conditional on iOS.
final class PackageLoader {
    private struct Product {
        var package: String
        var kind: String
        var targets: [String]
    }

    private let graph: BuildGraph
    private let options: LoadOptions
    private var products: [String: [Product]] = [:]
    private var pending: [(target: BuildTarget, package: String, dependency: [String: Any])] = []
    private var identityByName: [String: String] = [:]
    private var pluginProducts: [String: [Product]] = [:]
    private var pluginTools: [(plugin: String, package: String, dependency: [String: Any])] = []
    /// Targets whose shaders simbuild compiles in place of a plugin.
    private var shaderTargets: Set<String> = []
    private var pluginUses: [(target: BuildTarget, package: String, use: [String: Any])] = []

    init(graph: BuildGraph, options: LoadOptions) {
        self.graph = graph
        self.options = options
    }

    /// By the target that has the app's code
    private var apps: [String: PlaygroundApp] = [:]

    /// The folders that SwiftPM reads instead of the packages themselves, by package folder.
    private var standIns: [String: String] = [:]
    /// The folders that olderTools looked at, so that packages that name each other don't go round.
    private var readable: Set<String> = []
    private var installed: ToolsVersion?

    func load(local: [String], remote: [RemotePackage], resolvedFiles: [String]) throws {
        let local = Array(Set(local.map(standardize))).sorted()
        guard !local.isEmpty || !remote.isEmpty else { return }
        guard options.readPackages else {
            graph.diagnostics.add(.note, "\(local.count) local and \(Set(remote).count) remote packages were not read")
            return
        }
        var directories: [(identity: String, path: String)] = []
        for path in local {
            guard Files.exists(path.appending(path: "Package.swift")) else {
                // A clone without --recursive leaves the folders of submodules empty.
                let isEmpty = (try? FileManager.default.contentsOfDirectory(atPath: path))?.isEmpty == true
                graph.diagnostics.error("local package has no Package.swift" + (isEmpty
                    ? ". Its folder is empty: if it is a git submodule, run `git submodule update --init --recursive`" : ""), path: path)
                continue
            }
            directories.append((packageIdentity(path), path))
        }

        for package in directories { try olderTools(for: package.path) }

        var manifests = try readManifests(directories)
        let needsResolution = !remote.isEmpty || manifests.contains { !(($0.json["dependencies"] as? [Any]) ?? []).isEmpty }
        if needsResolution {
            let originals = Dictionary(standIns.map { ($0.value, $0.key) }, uniquingKeysWith: { first, _ in first })
            let resolved = try resolve(local: directories.map { standIns[$0.path] ?? $0.path }, remote: remote, resolvedFiles: resolvedFiles)
                .map { (identity: $0.identity, path: try originals[$0.path] ?? sources(of: $0.identity, at: $0.path) ?? $0.path) }
            let known = Set(directories.map(\.path))
            manifests += try readManifests(resolved.filter { !known.contains($0.path) })
        }
        let own = Set(local)
        for manifest in manifests {
            addPackage(manifest.identity, at: manifest.path, manifest.json, includeTests: own.contains(manifest.path))
        }
        for entry in pending { connect(entry.target, package: entry.package, entry.dependency) }
        for entry in pluginTools { connectTool(entry.plugin, package: entry.package, entry.dependency) }
        for entry in pluginUses { connectPlugin(entry.target, package: entry.package, entry.use) }
    }

    /// Targets behind a product, for a project that uses it.
    func targets(for reference: PackageProductReference) -> [String]? {
        guard let candidates = products[reference.product] else { return nil }
        let match = candidates.first { $0.package == reference.package } ?? candidates[0]
        return match.targets
    }

    // MARK: Reading

    /// Packages that only bring a finished library for Apple's machines, and where its sources are, with the same version numbers.
    private static let sourceOf = ["lottie-spm": "https://github.com/airbnb/lottie-ios"]

    /// The folder with the sources of a package that only has a finished library. Nil for all others, and when they can't be fetched:
    /// then the library gets a stand-in.
    private func sources(of identity: String, at path: String) throws -> String? {
        guard let address = Self.sourceOf[identity] else { return nil }
        let version = try runProcess(["git", "-C", path, "describe", "--tags", "--exact-match"]).output.trimmed
        guard !version.isEmpty else { return nil }
        let folder = options.locations.packages.appending(path: "from-source/\(identity)-\(version)"), unfinished = folder + ".new"
        if Files.exists(folder.appending(path: "Package.swift")) { return folder }
        try? FileManager.default.removeItem(atPath: unfinished)
        try FileManager.default.createDirectory(atPath: folder.deletingLastPathComponent, withIntermediateDirectories: true)
        let result = try runProcess(["git", "clone", "-q", "--depth", "1", "--branch", version, address, unfinished])
        guard result.status == 0, rename(unfinished, folder) == 0 else {
            graph.diagnostics.warn("the sources of \(identity) \(version) could not be fetched from \(address): \(result.errors.trimmed)")
            return nil
        }
        return folder
    }

    /// A folder that stands in for a package written for newer Swift tools than the installed ones: links to everything in it and
    /// beside it, and a manifest that asks for the installed version. Nil when the package can be read as it is. Packages that this one
    /// names by a relative path get theirs too, in the same places as the originals, so that the paths still lead there.
    @discardableResult private func olderTools(for path: String) throws -> String? {
        if let known = standIns[path] { return known }
        guard readable.insert(path).inserted, let text = try? String(contentsOfFile: path.appending(path: "Package.swift"), encoding: .utf8),
              let wanted = Self.toolsVersion(text), let installed = try installedTools() else { return nil }
        let manager = FileManager.default, others = Self.neighbours(in: text).map { standardize(path.appending(path: $0)) }.filter { $0 != path }
        // SwiftPM finds a manifest for the installed version by itself.
        let isNewer = try wanted > installed && !manager.contentsOfDirectory(atPath: path).contains { $0.hasPrefix("Package@swift-") }
        let changed = try others.filter { try olderTools(for: $0) != nil }
        guard isNewer || !changed.isEmpty else { return nil }
        let parent = (path as NSString).deletingLastPathComponent, folder = Self.place(of: path, in: olderToolsFolder)
        try ownFolder(folder, like: path)
        for other in others where !changed.contains(other) && Files.exists(other) {
            let link = Self.place(of: other, in: olderToolsFolder)
            try manager.createDirectory(atPath: (link as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
            if !Files.exists(link) { try? manager.removeItem(atPath: link); try manager.createSymbolicLink(atPath: link, withDestinationPath: other) }
        }
        try link(parent, into: (folder as NSString).deletingLastPathComponent)
        let manifest = folder.appending(path: "Package.swift")
        if (try? manager.destinationOfSymbolicLink(atPath: manifest)) != nil { try manager.removeItem(atPath: manifest) }
        try Files.writeIfChanged(isNewer ? Self.withToolsVersion(installed, text) : text, to: manifest)
        standIns[path] = folder
        if isNewer { graph.diagnostics.warn("the package asks for Swift tools \(wanted.major).\(wanted.minor); reading it with \(installed.major).\(installed.minor)", path: path) }
        return folder
    }
    private var olderToolsFolder: String { options.locations.packages.appending(path: "older-tools/tree") }
    private static func place(of path: String, in tree: String) -> String { tree.appending(path: String(path.drop { $0 == "/" })) }

    /// Makes a real folder with links to what is in the original. It may have been a link itself, or lie in one.
    private func ownFolder(_ folder: String, like original: String) throws {
        let manager = FileManager.default
        if folder != olderToolsFolder {
            let parent = (folder as NSString).deletingLastPathComponent
            if parent.hasPrefix(olderToolsFolder) { try ownFolder(parent, like: (original as NSString).deletingLastPathComponent) }
            if (try? manager.destinationOfSymbolicLink(atPath: folder)) != nil {
                try manager.removeItem(atPath: folder); try manager.createDirectory(atPath: folder, withIntermediateDirectories: true); try link(original, into: folder)
            }
        }
        try manager.createDirectory(atPath: folder, withIntermediateDirectories: true)
        if Files.exists(original.appending(path: "Package.swift")) { try link(original, into: folder) }
    }
    private func link(_ original: String, into folder: String) throws {
        let manager = FileManager.default
        for entry in try manager.contentsOfDirectory(atPath: original) where entry != ".build" {
            let link = folder.appending(path: entry)
            if (try? manager.attributesOfItem(atPath: link)) == nil { try manager.createSymbolicLink(atPath: link, withDestinationPath: original.appending(path: entry)) }
        }
    }

    /// The relative paths of other packages in a manifest
    static func neighbours(in manifest: String) -> [String] {
        let pattern = #"\.package\(\s*(?:name:\s*"[^"]*"\s*,\s*)?path:\s*"([^"/][^"]*)""#
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return [] }
        return expression.matches(in: manifest, range: NSRange(manifest.startIndex..., in: manifest)).compactMap { Range($0.range(at: 1), in: manifest).map { String(manifest[$0]) } }
    }

    struct ToolsVersion: Comparable {
        var major: Int, minor: Int
        static func < (a: Self, b: Self) -> Bool { (a.major, a.minor) < (b.major, b.minor) }
    }

    private static let toolsVersionLine = #"(?m)^//[ \t]*swift-tools-version[ \t]*:[ \t]*([0-9]+)(?:\.([0-9]+))?(?:\.[0-9]+)?"#

    static func toolsVersion(_ manifest: String) -> ToolsVersion? {
        guard let match = try? NSRegularExpression(pattern: toolsVersionLine)
            .firstMatch(in: manifest, range: NSRange(manifest.startIndex..., in: manifest)),
              let major = Range(match.range(at: 1), in: manifest).flatMap({ Int(manifest[$0]) }) else { return nil }
        return ToolsVersion(major: major, minor: Range(match.range(at: 2), in: manifest).flatMap { Int(manifest[$0]) } ?? 0)
    }

    static func withToolsVersion(_ version: ToolsVersion, _ manifest: String) -> String {
        guard let range = manifest.range(of: toolsVersionLine, options: .regularExpression) else { return manifest }
        // The installed tools know versions of systems up to 26 by name, and later ones as a text.
        return manifest.replacingCharacters(in: range, with: "// swift-tools-version:\(version.major).\(version.minor)")
            .replacingOccurrences(of: #"\(\s*\.v(2[7-9]|[3-9][0-9])_([0-9]+)\s*\)"#, with: "(\"$1.$2\")", options: .regularExpression)
            .replacingOccurrences(of: #"\(\s*\.v(2[7-9]|[3-9][0-9])\s*\)"#, with: "(\"$1.0\")", options: .regularExpression)
    }

    /// Asked for only once, and only when there are packages to read.
    private func installedTools() throws -> ToolsVersion? {
        if let installed { return installed }
        let output = try runProcess([options.toolchain.hostSwiftc, "--version"]).output
        guard let range = output.range(of: #"(?<=Swift version )[0-9]+\.[0-9]+"#, options: .regularExpression) else { return nil }
        let parts = output[range].split(separator: ".").compactMap { Int($0) }
        installed = ToolsVersion(major: parts[0], minor: parts[1])
        return installed
    }

    /// Asks SwiftPM to resolve everything together, through a package that depends on all of it.
    private func resolve(local: [String], remote: [RemotePackage],
                         resolvedFiles: [String]) throws -> [(identity: String, path: String)] {
        // A package opened by itself is resolved as itself, which also covers what its tests and
        // targets without a product need.
        if remote.isEmpty, local.count == 1 {
            return try resolve(package: local[0], scratch: options.locations.packages.appending(path: "root-build"), changed: false)
        }
        let directory = options.locations.packages
        let file = directory.appending(path: "unreachable.json")
        if options.updatePackages { try? FileManager.default.removeItem(atPath: file) }
        var unreachable = UnreachablePackages(file: file)
        while true {
            let used = remote.compactMap { package -> RemotePackage? in
                switch unreachable.ways[package.url] {
                case .missing: return nil
                case .address(let other): return RemotePackage(url: other, requirement: package.requirement)
                case nil: return package
                }
            }
            (failedClones, failure) = ([], nil)
            let found = try resolve(local: local, reachable: used, resolvedFiles: resolvedFiles)
            // Only those that the project names itself can be left out here.
            let canGoOn = try !failedClones.isEmpty && Set(failedClones).isSubset(of: used.map(\.url)) && unreachable.add(failedClones)
            if !canGoOn {
                if let failure { graph.diagnostics.error(failure) }
                for package in remote where unreachable.ways[package.url] == .missing {
                    graph.diagnostics.warn("the package \(package.url) is private, so the app is built without it")
                    missing.insert(packageIdentity(package.url))
                }
                return found
            }
            try unreachable.save()
        }
    }
    /// The packages that were left out, by identity.
    private(set) var missing: Set<String> = []
    /// The repositories that SwiftPM could not clone the last time, and what it said.
    private var failedClones: [String] = [], failure: String?

    private func resolve(local: [String], reachable remote: [RemotePackage], resolvedFiles: [String]) throws -> [(identity: String, path: String)] {
        let directory = options.locations.packages
        var lines: [String] = []
        var seen: Set<String> = []
        for path in local where seen.insert(packageIdentity(path)).inserted {
            lines.append(".package(path: \(swiftLiteral(path)))")
        }
        for package in remote where seen.insert(packageIdentity(package.url)).inserted {
            if let line = package.manifestLine { lines.append(line) }
            else { graph.diagnostics.error("unknown version requirement for \(package.url)") }
        }
        let manifest = """
        // swift-tools-version:6.0
        // Written by simbuild to resolve every package together.
        import PackageDescription
        let package = Package(name: "SimBuildDependencies", platforms: [.macOS(.v15), .iOS(.v18)], dependencies: [
            \(lines.joined(separator: ",\n    "))
        ])

        """
        let changed = try Files.writeIfChanged(manifest, to: directory.appending(path: "Package.swift"))
        let pins = resolvedFiles.first(where: Files.exists)
        var pinsChanged = false
        if let pins, let data = FileManager.default.contents(atPath: pins) {
            // SwiftPM rewrites its own copy, so the comparison is with the last one taken.
            pinsChanged = try Files.writeIfChanged(data, to: directory.appending(path: "Xcode.resolved"))
            if pinsChanged { try Files.writeIfChanged(mirrors?.adapt(data) ?? data, to: directory.appending(path: "Package.resolved")) }
        }
        return try resolve(package: directory, scratch: directory.appending(path: ".build"), changed: changed || pinsChanged)
    }

    private func resolve(package: String, scratch: String, changed: Bool) throws -> [(identity: String, path: String)] {
        let state = scratch.appending(path: "workspace-state.json")
        let manifest = scratch.appending(path: "simbuild-manifest.swift")
        let manifestChanged = try FileManager.default.contents(atPath: package.appending(path: "Package.swift"))
            .map { try Files.writeIfChanged($0 + Data("\n// FIREBASE_SOURCE_FIRESTORE".utf8), to: manifest) } ?? true
        let incomplete = scratch.appending(path: "simbuild-incomplete")
        if changed || manifestChanged || options.updatePackages { try? FileManager.default.removeItem(atPath: incomplete) }
        if Files.exists(incomplete) { return Self.checkouts(in: scratch) }
        if changed || manifestChanged || !Files.exists(state) || options.updatePackages {
            var result: ProcessResult
            // Revisions of our copies must not end up in a package of the user's.
            let own = package.appending(path: "Package.resolved"), before = FileManager.default.contents(atPath: own)
            defer {
                if package != options.locations.packages, mirrors?.arguments.isEmpty == false, FileManager.default.contents(atPath: own) != before {
                    if let before { try? before.write(to: URL(fileURLWithPath: own)) } else { try? FileManager.default.removeItem(atPath: own) }
                }
            }
            repeat {
                result = try runProcess(try swiftPackage + (mirrors?.arguments ?? []) + ["--package-path", package, "--scratch-path", scratch, "resolve"])
            } while try result.status != 0 && useMirrors(for: result.errors, package: package, scratch: scratch)
            guard result.status == 0 else {
                // Binary downloads come last and cannot run on Linux anyway, so carry on when they fail.
                let failures = result.errors.split(separator: "\n").filter { $0.contains("error:") && !$0.hasSuffix("fatalError") }
                if !failures.isEmpty, failures.allSatisfy({ $0.contains("binary target") }) {
                    graph.diagnostics.warn("some binary-only packages could not be downloaded; they need stand-ins anyway")
                    try Files.writeIfChanged("", to: incomplete)
                    return Self.checkouts(in: scratch)
                }
                try? FileManager.default.removeItem(atPath: manifest)
                let reason = (result.errors + result.output).split(separator: "\n").filter { $0.contains("error:") }
                let message = "package resolution failed: " + (reason.isEmpty ? result.errors.trimmed : reason.joined(separator: "; "))
                failedClones = UnreachablePackages.addresses(in: result.errors)
                if failedClones.isEmpty || package != options.locations.packages { graph.diagnostics.error(message) } else { failure = message }
                return []
            }
        }
        guard let result = Self.recorded(in: scratch) else { throw SimBuildError("cannot read \(state)") }
        try Self.showPackages(of: scratch, in: options.locations.packages)
        return result.map { ($0.identity, $0.path) }
    }

    /// Xcode keeps the packages right in `SourcePackages`, where plugins that collect licenses look for them.
    static func showPackages(of scratch: String, in folder: String) throws {
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        for name in ["workspace-state.json", "checkouts"] {
            let link = folder.appending(path: name), target = scratch.appending(path: name)
            if (try? FileManager.default.destinationOfSymbolicLink(atPath: link)) == target { continue }
            try? FileManager.default.removeItem(atPath: link)
            try FileManager.default.createSymbolicLink(atPath: link, withDestinationPath: target)
        }
    }

    /// The packages that SwiftPM wrote down: its checkouts, and folders that another package names by path.
    static func recorded(in scratch: String) -> [(identity: String, path: String, isFolder: Bool)]? {
        guard let data = FileManager.default.contents(atPath: scratch.appending(path: "workspace-state.json")),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dependencies = (json["object"] as? [String: Any])?["dependencies"] as? [[String: Any]] else { return nil }
        return dependencies.compactMap { entry in
            guard let reference = entry["packageRef"] as? [String: Any],
                  let identity = reference["identity"] as? String else { return nil }
            if reference["kind"] as? String == "fileSystem", let location = reference["location"] as? String {
                return (identity, location, true)
            }
            guard let subpath = entry["subpath"] as? String else { return nil }
            return (identity, scratch.appending(path: "checkouts/" + subpath), false)
        }
    }

    private var mirrors: PackageMirrors? {
        (try? installedTools()).flatMap { $0 }.map { PackageMirrors(folder: options.locations.packages.appending(path: "older-tools/mirrors"), installed: $0) }
    }
    private func useMirrors(for errors: String, package: String, scratch: String) throws -> Bool {
        guard let mirrors else { return false }
        let refused = try mirrors.add(PackageMirrors.suspects(in: errors), scratch: scratch)
        guard !refused.isEmpty else { return false }
        graph.diagnostics.warn("\(refused.joined(separator: ", ")) asks for newer Swift tools; reading it with \(mirrors.installed.major).\(mirrors.installed.minor)")
        // Only a file of our own is changed.
        let pins = package.appending(path: "Package.resolved")
        if package == options.locations.packages, let data = FileManager.default.contents(atPath: pins) { try Files.writeIfChanged(mirrors.adapt(data), to: pins) }
        return true
    }

    /// The packages that were fetched before SwiftPM gave up.
    static func checkouts(in scratch: String) -> [(identity: String, path: String)] {
        let folder = scratch.appending(path: "checkouts")
        let fetched = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).sorted().map { (packageIdentity($0), folder.appending(path: $0)) }
        return (fetched + (recorded(in: scratch) ?? []).filter(\.isFolder).map { ($0.identity, $0.path) })
            .filter { Files.exists($0.1.appending(path: "Package.swift")) }
    }

    /// `swift package`, with manifests compiled by `ToolSteps.compileManifest`.
    private var swiftPackage: [String] {
        get throws {
            // Firestore comes as a binary for Apple's systems, or as source when its manifest sees this.
            let command = ["FIREBASE_SOURCE_FIRESTORE=1", options.toolchain.hostSwift, "package"]
            guard let tool = options.tool else { return command }
            let script = options.locations.packages.appending(path: "compile-manifest")
            let words = [tool, "tool", "compile-manifest", "--compiler", options.toolchain.hostSwiftc].map(shellQuote).joined(separator: " ")
            if try Files.writeIfChanged("#!/bin/sh\nexec \(words) -- \"$@\"\n", to: script) {
                try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script)
            }
            return ["SWIFT_EXEC_MANIFEST=" + script] + command
        }
    }

    private struct Manifest { var identity: String; var path: String; var json: [String: Any] }

    private func readManifests(_ packages: [(identity: String, path: String)]) throws -> [Manifest] {
        let lock = NSLock()
        var results: [Int: Manifest] = [:]
        DispatchQueue.concurrentPerform(iterations: packages.count) { index in
            let package = packages[index]
            do {
                let json = try manifest(at: package.path)
                lock.withLock { results[index] = Manifest(identity: package.identity, path: package.path, json: json) }
            } catch {
                lock.withLock { graph.diagnostics.error("cannot read manifest: \(error)", path: package.path) }
            }
        }
        return results.sorted { $0.key < $1.key }.map(\.value)
    }

    private func manifest(at path: String) throws -> [String: Any] {
        let manager = FileManager.default
        var key = Data(options.toolchain.hostSwift.utf8)
        if options.tool != nil { key.append(Data("macOS".utf8)) }
        key.append(Data("FIREBASE_SOURCE_FIRESTORE".utf8))
        for name in ((try? manager.contentsOfDirectory(atPath: path)) ?? []).sorted()
        where name.hasPrefix("Package") && name.hasSuffix(".swift") {
            key.append(manager.contents(atPath: path.appending(path: name)) ?? Data())
        }
        let cache = options.locations.packages.appending(path: "manifests/\(packageIdentity(path))-\(stableHash(key + Data(path.utf8))).json")
        if let data = manager.contents(atPath: cache), let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            return json
        }
        let result = try runProcess(try swiftPackage + ["--package-path", standIns[path] ?? path,
                                     "--scratch-path", options.locations.packages.appending(path: "scratch/\(stableHash(Data(path.utf8)))"),
                                     "dump-package"])
        let data = Data(result.output.utf8)
        guard result.status == 0, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SimBuildError(result.errors.trimmed)
        }
        try Files.writeIfChanged(data, to: cache)
        return json
    }

    // MARK: Laying out targets

    private func targetID(_ package: String, _ target: String) -> String { "\(package):\(target)" }

    private func addPackage(_ identity: String, at directory: String, _ json: [String: Any], includeTests: Bool) {
        let packageName = json["name"] as? String ?? identity
        identityByName[packageName.lowercased()] = identity
        let traits = enabledTraits(json)
        for product in json["products"] as? [[String: Any]] ?? [] {
            guard var name = product["name"] as? String else { continue }
            if let app = PlaygroundApp(productName: name) {
                name = app.name
                // As in Xcode, demo apps of the packages it depends on are not among its own. Tests are left out for the same ones.
                if includeTests, let target = (product["targets"] as? [String])?.first { apps[targetID(identity, target)] = app }
            }
            let kind = (product["type"] as? [String: Any])?.keys.first ?? "library"
            let targets = (product["targets"] as? [String] ?? []).map { targetID(identity, $0) }
            let entry = Product(package: identity, kind: kind, targets: targets)
            if kind == "plugin" { pluginProducts[name, default: []].append(entry) } else { products[name, default: []].append(entry) }
        }
        for target in json["targets"] as? [[String: Any]] ?? [] where includeTests || target["type"] as? String != "test" {
            if target["type"] as? String == "plugin" { addPlugin(target, identity: identity, directory: directory, package: json) }
            else { addTarget(target, identity: identity, packageName: packageName, directory: directory, package: json, traits: traits) }
        }
        let own = Set((json["targets"] as? [[String: Any]] ?? []).compactMap { $0["name"] as? String }.map { targetID(identity, $0) })
        graph.packages[identity] = PackageSummary(identity: identity, name: packageName, directory: directory, toolsVersion: Self.toolsVersion(json),
                                                  targets: graph.order.filter(own.contains))
    }

    private func enabledTraits(_ json: [String: Any]) -> Set<String> {
        var enabled: Set<String> = []
        let traits = json["traits"] as? [[String: Any]] ?? []
        func enable(_ name: String) {
            for trait in traits where trait["name"] as? String == name {
                for next in trait["enabledTraits"] as? [String] ?? [] where enabled.insert(next).inserted { enable(next) }
            }
        }
        enable("default")
        return enabled
    }

    private func applies(_ condition: Any?, to package: String, traits: Set<String>) -> Bool {
        guard let condition = condition as? [String: Any] else { return true }
        let platforms = condition["platformNames"] as? [String] ?? []
        let platform = options.toolchain.linuxPackages.contains(package.lowercased()) ? "linux" : "ios"
        if !platforms.isEmpty, !platforms.contains(platform) { return false }
        if let configuration = condition["config"] as? String, configuration != buildConfiguration { return false }
        if let needed = condition["traits"] as? [String], traits.isDisjoint(with: needed) { return false }
        return true
    }

    /// SwiftPM knows only debug and release.
    private var buildConfiguration: String {
        options.context.configuration.lowercased().contains("debug") ? "debug" : "release"
    }

    private func addTarget(_ json: [String: Any], identity: String, packageName: String, directory: String,
                           package: [String: Any], traits: Set<String>, isPackage: Bool = true) {
        guard let name = json["name"] as? String, let type = json["type"] as? String else { return }
        if type == "binary", addPublicSource(of: name, json, identity: identity, directory: directory) { return }
        if type == "binary", let own = librarySource(json) {
            return addTarget(["name": name, "type": "regular", "path": own.sources], identity: identity, packageName: packageName, directory: own.folder, package: package, traits: traits)
        }
        let app = apps[targetID(identity, name)]
        var kind: ProductKind
        switch type {
        case "regular": kind = .packageModule
        case "executable": kind = app == nil ? .commandLineTool : .application
        case "macro": kind = .macro
        case "system": kind = .systemLibrary
        case "binary": kind = .binary
        case "test": kind = .unitTestBundle
        default: return
        }
        // Firebase Crashlytics has its source, but works only with Apple's kernel. Its stand-in replaces it like that of a compiled library.
        if kind == .packageModule, name.hasPrefix("Firebase"), options.toolchain.modulePathsWhenImported[name] != nil { kind = .binary }

        // So do KSCrash, all but its Swift parts, and PLCrashReporter. They read other threads' registers and the kernel's list of images.
        let isCrashReporter = kind == .packageModule && identity != "sentry-cocoa" && Self.crashReporters.contains(identity) && options.toolchain.objcInterop
            && targetDirectory(name, type: type, json, directory).map { root in
                !Files.walk(root, skip: { _ in false }).contains { $0.hasSuffix(".swift") && !$0.lastPathComponent.hasPrefix("Package") }
            } == true

        let toolsVersion = Self.toolsVersion(package)
        let languages = package["swiftLanguageVersions"] as? [String] ?? []
        let major = Int(toolsVersion.split(separator: ".").first ?? "5") ?? 5
        let language = languages.filter { ["4", "4.2", "5", "6"].contains($0) }.max() ?? (major >= 6 ? "6" : "5")

        let standIn = kind == .binary ? rustLibrary(name, json) != nil ? nil : standIn(for: name, json, identity: identity, directory: directory)
            : isCrashReporter ? headerStandIn(for: name, json, identity: identity, directory: directory) : nil
        if standIn != nil { kind = .packageModule }
        guard let root = standIn?.folder ?? targetDirectory(name, type: type, json, directory) else {
            if kind != .unitTestBundle {
                graph.diagnostics.warn("source folder for package target '\(name)' is missing", path: directory)
            }
            return
        }
        var values: [String: [String]] = [
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": (isPackage ? ["SWIFT_PACKAGE"] : []) + traits.sorted(),
            "GCC_PREPROCESSOR_DEFINITIONS": isPackage ? ["SWIFT_PACKAGE=1"] : [],
        ]
        if buildConfiguration == "debug" {
            values["SWIFT_ACTIVE_COMPILATION_CONDITIONS"]?.append("DEBUG")
            values["GCC_PREPROCESSOR_DEFINITIONS"]?.append("DEBUG=1")
        }
        var frameworks: [String] = []
        var languageOverride: String?
        for setting in json["settings"] as? [[String: Any]] ?? [] {
            guard applies(setting["condition"], to: identity, traits: traits), let kind = setting["kind"] as? [String: Any],
                  let (key, payload) = kind.first else { continue }
            let tool = setting["tool"] as? String
            let argument = (payload as? [String: Any])?["_0"]
            let words = argument as? [String] ?? (argument as? String).map { [$0] } ?? []
            func append(_ name: String, _ items: [String]) { values[name, default: []] += items }
            switch key {
            case "define" where tool == "swift": append("SWIFT_ACTIVE_COMPILATION_CONDITIONS", words)
            case "define": append("GCC_PREPROCESSOR_DEFINITIONS", words)
            case "headerSearchPath": append("HEADER_SEARCH_PATHS", words.map { absolute($0, relativeTo: root) })
            case "enableUpcomingFeature": append("OTHER_SWIFT_FLAGS", words.flatMap { ["-enable-upcoming-feature", $0] })
            case "enableExperimentalFeature": append("OTHER_SWIFT_FLAGS", words.flatMap { ["-enable-experimental-feature", $0] })
            case "strictMemorySafety": append("OTHER_SWIFT_FLAGS", ["-strict-memory-safety"])
            case "defaultIsolation":
                if words.first?.contains("MainActor") == true { append("OTHER_SWIFT_FLAGS", ["-default-isolation", "MainActor"]) }
            case "interoperabilityMode":
                if words.first == "Cxx" { append("OTHER_SWIFT_FLAGS", ["-cxx-interoperability-mode=default"]) }
            case "swiftLanguageMode": languageOverride = words.first
            case "linkedFramework": frameworks += words
            case "linkedLibrary": append("OTHER_LDFLAGS", words.map { "-l" + $0 })
            case "unsafeFlags" where tool == "swift": append("OTHER_SWIFT_FLAGS", words)
            case "unsafeFlags" where tool == "linker": append("OTHER_LDFLAGS", words)
            case "unsafeFlags": append("OTHER_CFLAGS", words)
            default: break
            }
        }
        if let library = standIn?.library {
            values["PRODUCT_MODULE_NAME"] = [library.module]
            if library.hasSwift, library.headers != nil { values["OTHER_SWIFT_FLAGS"] = ["-import-underlying-module"] }
            values["OTHER_LDFLAGS", default: []] += library.systemLibraries.map { "-l:" + $0 }
            if let path = library.linuxLibrary { values["OTHER_LDFLAGS", default: []] += ["-L" + path.deletingLastPathComponent, "-l:" + path.lastPathComponent] }
            // In Xcode the headers of a package's frameworks find each other, as vorbis' do with ogg's.
            let others = (package["targets"] as? [[String: Any]] ?? []).filter { $0["type"] as? String == "binary" }
                .compactMap { json in (json["name"] as? String).map { ($0, $0 == name ? library.module : compiledLibrary($0, json, directory: directory).flatMap(StandIn.module(of:)) ?? $0) } }
            values["HEADER_SEARCH_PATHS", default: []] += StandIn.neighbors(of: library.module, asking: library.modulesAskedFor, among: others).map { options.locations.packages.appending(path: "stand-ins/\(identity)/\($0)/include") }
        }
        var layer = values.mapValues { $0.map(settingQuote).joined(separator: " ") }
        let platforms = package["platforms"] as? [[String: Any]] ?? []
        layer["IPHONEOS_DEPLOYMENT_TARGET"] = platforms.first { $0["platformName"] as? String == "ios" }?["version"] as? String ?? "12.0"  // Xcode's default
        layer["SWIFT_VERSION"] = standIn == nil ? languageOverride ?? language : "5"
        layer["GCC_C_LANGUAGE_STANDARD"] = package["cLanguageStandard"] as? String ?? ""
        layer["CLANG_CXX_LANGUAGE_STANDARD"] = package["cxxLanguageStandard"] as? String ?? ""
        layer["SWIFT_ENABLE_BARE_SLASH_REGEX"] = "NO"  // unlike in a project, a package asks for it as a feature
        layer["PROJECT_NAME"] = identity
        layer["CLANG_ENABLE_OBJC_ARC"] = "YES"
        layer["DEVELOPMENT_LANGUAGE"] = package["defaultLocalization"] as? String ?? "en"
        if buildConfiguration == "debug" {
            layer["SWIFT_OPTIMIZATION_LEVEL"] = "-Onone"
            layer["GCC_OPTIMIZATION_LEVEL"] = "0"
            layer["ENABLE_TESTABILITY"] = "YES"
        }
        if let app {
            layer["PRODUCT_MODULE_NAME"] = c99Identifier(name)
            if toolsVersion.compare("5.9", options: .numeric) != .orderedAscending { layer["SWIFT_PACKAGE_NAME"] = c99Identifier(identity) }
            layer.merge(app.settings) { $1 }
        }
        let settings = SettingsScope(
            context: options.context,
            layers: [DefaultSettings.platform(options.context), DefaultSettings.product(kind),
                     DefaultSettings.locations(options.locations, container: directory, sourceRoot: directory,
                                               target: name, context: options.context),
                     SettingsTable(layer)],
            scalars: DefaultSettings.scalars)
        DefaultSettings.applyPlatformOverrides(to: settings)

        let target = BuildTarget(id: targetID(identity, name), name: name, kind: kind, container: directory, settings: settings)
        target.systemFrameworks = frameworks
        target.package = PackageTargetInfo(identity: identity, name: packageName, directory: root,
                                           defaultLocalization: package["defaultLocalization"] as? String,
                                           namesItself: toolsVersion.compare("5.9", options: .numeric) != .orderedAscending)
        if let app {
            // It is built like an app of a project. All its files are in the app itself, where Bundle.main finds them.
            target.package = nil
            target.namesResources = true
            do {
                if let catalog = try app.writeCatalog(in: options.locations.packages.appending(path: "playgrounds/\(stableHash(Data(directory.utf8)))")) {
                    target.resources.append(ResourceFile(path: catalog))
                }
            } catch { graph.diagnostics.error("\(error)", path: directory) }
        }
        if let standIn {
            if standIn.library.systemLibraries.isEmpty, standIn.library.linuxLibrary == nil { graph.diagnostics.warn(isCrashReporter ? "package target '\(name)' \(standIn.reason), so it gets a stand-in with its names that does nothing" : "package target '\(name)' is only available compiled, so it gets a stand-in with its names that does nothing: \(standIn.reason)", path: directory) }
            addFiles([:], root: root, toolsVersion: toolsVersion, to: target)
            target.package?.mixesHeaders = standIn.library.headers != nil
            // A package says nothing about which of its compiled libraries need each other. Their headers and interfaces do.
            for module in StandIn.imports(in: root) where module != name && module != standIn.library.module { pending.append((target, identity, ["target": [module]])) }
        } else if kind == .binary {
            // Some have a stand-in among the toolchain's modules.
            if options.toolchain.modulePathsWhenImported[name] == nil {
                target.prebuiltLibraries = compiledLibrary(name, json, directory: directory).map { [$0] } ?? []
                target.binaryAddress = json["url"] as? String
            }
        } else if kind != .systemLibrary {
            addFiles(json, root: root, toolsVersion: toolsVersion, to: target)
        }
        graph.add(target)
        let uses = json["pluginUsages"] as? [[String: Any]] ?? []
        // The usual reason for a plugin in a package with Metal is to compile the shaders, which SwiftPM's command line leaves alone.
        // It needs Apple's tools, and simbuild does that by itself.
        let shaders = uses.isEmpty || kind == .binary || target.sources.contains { fileRole($0.path) == .metal } ? []
            : Files.walk(root, skip: { _ in false }).filter { fileRole($0) == .metal }
        for use in uses { pluginUses.append((target, identity, use)) }
        if !shaders.isEmpty {
            shaderTargets.insert(target.id)
            target.sources += shaders.map { SourceFile(path: root.appending(path: $0)) }
            let known = Set(target.headers.map(\.path))
            for path in Files.walk(root, skip: { _ in false }) where fileRole(path) == .header && !known.contains(root.appending(path: path)) {
                target.headers.append(HeaderFile(path: root.appending(path: path), visibility: .project))
            }
        }
        for dependency in json["dependencies"] as? [[String: Any]] ?? [] {
            guard let list = dependency.values.first as? [Any], applies(list.last, to: identity, traits: traits) else { continue }
            pending.append((target, identity, dependency))
        }
    }

    private static let crashReporters: Set = ["kscrash", "plcrashreporter", "sentry-cocoa"]

    private func rustLibrary(_ name: String, _ json: [String: Any]) -> RustLibrary? {
        OwnLibrary.path(for: name) == nil ? (json["url"] as? String).flatMap { RustLibrary(target: name, address: $0) } : nil
    }

    /// Where a binary target's xcframework or artifact bundle is.
    private func compiledLibrary(_ name: String, _ json: [String: Any], directory: String) -> String? {
        if let own = OwnLibrary.path(for: name) { return own }
        if let path = json["path"] as? String { return absolute(path, relativeTo: directory) }
        return Self.downloaded(name, package: directory, project: options.locations.packages)
    }
    /// SwiftPM puts what it downloads beside the folder with the packages, under the package's name in small letters.
    /// For a package in a folder of the project, that is in the project's folder for packages.
    static func downloaded(_ name: String, package: String, project: String? = nil) -> String? {
        let places = [package.deletingLastPathComponent.deletingLastPathComponent] + (project.map { [$0.appending(path: ".build"), $0.appending(path: "root-build")] } ?? [])
        for place in places {
            let folder = Files.onDisk(place.appending(path: "artifacts/\(package.lastPathComponent)/\(name)"))
            if let found = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).sorted().first(where: { ["xcframework", "artifactbundle"].contains($0.pathExtension) }) { return folder.appending(path: found) }
        }
        return nil
    }

    /// Takes a library's public source when its compiled form can't be converted. False if there is none.
    private func addPublicSource(of name: String, _ json: [String: Any], identity: String, directory: String) -> Bool {
        guard options.toolchain.modulePathsWhenImported[name] == nil, OwnLibrary.path(for: name) == nil, let address = json["url"] as? String,
              let path = compiledLibrary(name, json, directory: directory), path.pathExtension == "xcframework" else { return false }
        let reason: String
        do {
            let library = try BinaryLibrary.find(in: path)
            try library.check()
            guard try library.needsAppleCxx() else { return false }
            reason = "for Apple's C++ library"
        } catch { reason = "\(error)" }
        do {
            var made: [(targets: [[String: Any]], folder: String, manifest: [String: Any], part: PublicSource)] = []
            for part in PublicSource.parts(of: name, address: address) {
                let folder = try part.repository.download(), manifest = try manifest(at: folder)
                guard let targets = part.targets(in: manifest) else { return addProject(of: name, address: address, identity: identity, directory: directory, reason: reason) }
                made.append((targets, folder, manifest, part))
            }
            guard !made.isEmpty else { return addProject(of: name, address: address, identity: identity, directory: directory, reason: reason) }
            for (targets, folder, manifest, part) in made {
                for target in targets where graph.targets[targetID(identity, target["name"] as? String ?? "")] == nil {
                    addTarget(target, identity: identity, packageName: manifest["name"] as? String ?? identity, directory: folder, package: manifest,
                              traits: part.traits ?? enabledTraits(manifest), isPackage: part.isPackage)
                    // The compiled library is a framework, and code that uses it may be written for one.
                    graph.targets[targetID(identity, target["name"] as? String ?? "")]?.package?.headersAsFramework = true
                }
            }
            let places = made.map { "github.com/\($0.part.repository.owner)/\($0.part.repository.repository) \($0.part.repository.version)" }
            FileHandle.standardError.write(Data(("note: package target '\(name)' is only available compiled (\(reason)), so it is built from \(places.joined(separator: " and "))" + "\n").utf8))
            return true
        } catch {
            graph.diagnostics.warn("the source of '\(name)' could not be used: \(error)", path: directory)
            return false
        }
    }

    /// A package that only holds the compiled form of a framework is often the framework's own repository, with the Xcode project that makes it.
    private func addProject(of name: String, address: String, identity: String, directory: String, reason: String) -> Bool {
        guard !Self.crashReporters.contains(identity), let made = Self.projectTarget(name, address: address, directory: directory, options: options) else { return false }
        let target = BuildTarget(id: targetID(identity, name), name: name, kind: .framework, container: made.container, settings: made.settings)
        (target.sources, target.headers, target.projectHeaders, target.resources) = (made.sources, made.headers, made.projectHeaders, made.resources)
        (target.copyPhases, target.systemFrameworks) = (made.copyPhases, made.systemFrameworks)
        graph.add(target)
        FileHandle.standardError.write(Data("note: package target '\(name)' is only available compiled (\(reason)), so it is built from \(made.container.lastPathComponent) in its own repository\n".utf8))
        return true
    }
    /// The target for a framework in the projects beside a manifest, if the compiled form comes from a release of the same repository. It must need no others.
    static func projectTarget(_ name: String, address: String, directory: String, options: LoadOptions) -> BuildTarget? {
        guard let m = address.firstMatch(of: #/^https://github\.com/[\w.-]+/([\w.-]+)/releases/download//#), m.1.lowercased() == directory.lastPathComponent.lowercased() else { return nil }
        for project in ((try? FileManager.default.contentsOfDirectory(atPath: directory)) ?? []).sorted() where project.pathExtension == "xcodeproj" {
            let graph = BuildGraph(diagnostics: Diagnostics())
            guard (try? XcodeProjectLoader(graph: graph, options: options).load(directory.appending(path: project))) != nil else { continue }
            if let made = graph.allTargets.first(where: { $0.kind == .framework && $0.moduleName == name }),
               made.dependencies.isEmpty, made.packageProducts.isEmpty, !made.sources.isEmpty { return made }
        }
        return nil
    }

    /// Compiled libraries that their makers also give out as source, in a repository with the same tags: its folder of sources by name.
    static let libraryRepositories = ["airbnb/lottie-ios": "Sources"]
    /// The repository and the tag of a library that is attached to a release on GitHub, if the source is known to be there.
    static func libraryRelease(_ address: String) -> (repository: String, tag: String, sources: String)? {
        guard let m = address.wholeMatch(of: #/https://github\.com/([\w.-]+/[\w.-]+)/releases/download/([\w.-]+)/[^/]+/#), let sources = libraryRepositories[String(m.1)] else { return nil }
        return (String(m.1), String(m.2), sources)
    }
    private func librarySource(_ json: [String: Any]) -> (folder: String, sources: String)? {
        guard let release = (json["url"] as? String).flatMap(Self.libraryRelease) else { return nil }
        let folder = options.locations.packages.appending(path: "library-sources/\(release.repository.replacingOccurrences(of: "/", with: "-"))-\(release.tag)")
        if !Files.exists(folder) {
            // Under another name until it is complete
            let partial = folder + ".partial"
            try? FileManager.default.removeItem(atPath: partial)
            guard let result = try? runProcess(["git", "clone", "-q", "--depth", "1", "--branch", release.tag, "https://github.com/\(release.repository)", partial]), result.status == 0,
                  (try? FileManager.default.moveItem(atPath: partial, toPath: folder)) != nil else { return nil }
        }
        return (folder, release.sources)
    }

    /// Sources for a compiled library that can't be converted, with the reason. See `StandIn`.
    private func standIn(for name: String, _ json: [String: Any], identity: String, directory: String) -> (library: StandIn, folder: String, reason: String)? {
        // The toolchain may have a better one.
        guard options.toolchain.modulePathsWhenImported[name] == nil,
              let path = compiledLibrary(name, json, directory: directory), path.pathExtension == "xcframework" else { return nil }
        let reason: String
        do { try BinaryLibrary.find(in: path).check(); return nil } catch { reason = "\(error)" }
        // Its classes are Objective-C's when it has headers of its own.
        guard var library = StandIn(xcframework: path), options.toolchain.modulePathsWhenImported[library.module] == nil,  // the target can have another name
              library.headers == nil || options.toolchain.objcInterop || !options.toolchain.objcToolchain.isEmpty else { return nil }
        if let linux = (json["url"] as? String).flatMap(LinuxLibrary.init) {
            do { library.use(linuxLibrary: try linux.download(), missing: LinuxLibrary.missing) } catch { graph.diagnostics.warn("\(error)", path: directory) }
        }
        let folder = options.locations.packages.appending(path: "stand-ins/\(identity)/\(name)")
        do { try library.write(to: folder) } catch { graph.diagnostics.warn("no stand-in for '\(name)': \(error)"); return nil }
        return (library, folder, reason)
    }

    private func headerStandIn(for name: String, _ json: [String: Any], identity: String, directory: String) -> (library: StandIn, folder: String, reason: String)? {
        guard let root = targetDirectory(name, type: "regular", json, directory),
              let library = StandIn(module: name, publicHeaders: absolute(json["publicHeadersPath"] as? String ?? "include", relativeTo: root)) else { return nil }
        let folder = options.locations.packages.appending(path: "stand-ins/\(identity)/\(name)")
        do { try library.write(to: folder) } catch { graph.diagnostics.warn("no stand-in for '\(name)': \(error)"); return nil }
        return (library, folder, "works only with Apple's kernel")
    }

    private static func toolsVersion(_ package: [String: Any]) -> String {
        (package["toolsVersion"] as? [String: Any])?["_version"] as? String ?? "5.0"
    }

    private func addPlugin(_ json: [String: Any], identity: String, directory: String, package: [String: Any]) {
        guard let name = json["name"] as? String, (json["pluginCapability"] as? [String: Any])?.keys.contains("buildTool") == true else { return }
        let root = absolute(json["path"] as? String ?? "Plugins/" + name, relativeTo: directory)
        let excluded = (json["exclude"] as? [String] ?? []).map(standardize)
        let sources = Files.walk(root, skip: { path in excluded.contains { path == $0 || path.hasPrefix($0 + "/") } }).filter { $0.pathExtension == "swift" }
        guard !sources.isEmpty else { return }
        let id = targetID(identity, name)
        graph.plugins[id] = BuildToolPlugin(id: id, name: name, sources: sources.map { root.appending(path: $0) }, toolsVersion: Self.toolsVersion(package))
        for dependency in json["dependencies"] as? [[String: Any]] ?? [] { pluginTools.append((id, identity, dependency)) }
    }

    private func targetDirectory(_ name: String, type: String, _ json: [String: Any], _ package: String) -> String? {
        if type == "binary" { return package }
        if let path = json["path"] as? String {
            // Folder names in the wrong case work on a Mac.
            let root = Files.onDisk(absolute(path, relativeTo: package))
            return Files.isDirectory(root) ? root : nil
        }
        let parents = type == "test" ? ["Tests", "Sources", "Source", "src", "srcs"] : ["Sources", "Source", "src", "srcs"]
        for parent in parents {
            let root = Files.onDisk(package.appending(path: parent).appending(path: name))
            if Files.isDirectory(root) { return root }
        }
        // From 5.9 a package with a single target can keep its files directly in Sources.
        let single = package.appending(path: type == "test" ? "Tests" : "Sources")
        return Files.isDirectory(single) ? single : nil
    }

    private func addFiles(_ json: [String: Any], root: String, toolsVersion: String, to target: BuildTarget) {
        var excluded = (json["exclude"] as? [String] ?? []).map(standardize)
        if Files.isPackage(root) {
            // The target is the whole package. Its manifests and our own output are not part of it.
            excluded += ((try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []).filter { $0 == "Package.swift" || $0.hasPrefix("Package@swift-") }
            let output = options.locations.packages.deletingLastPathComponent
            if output.hasPrefix(root + "/") { excluded.append(String(output.dropFirst(root.count + 1))) }
        }
        let only = (json["sources"] as? [String])?.map(standardize)
        let publicHeaders = json["publicHeadersPath"] as? String ?? "include"
        func inside(_ path: String, _ folder: String) -> Bool {
            folder == "." || path == folder || path.hasPrefix(folder + "/")
        }
        var rules: [(path: String, copy: Bool)] = []
        for resource in json["resources"] as? [[String: Any]] ?? [] {
            guard let path = resource["path"] as? String else { continue }
            let rule = (resource["rule"] as? [String: Any])?.keys.first ?? "process"
            if rule == "embedInCode" {
                let full = absolute(path, relativeTo: root)
                target.embedded += Files.isDirectory(full) ? Files.walk(full).map { full.appending(path: $0) } : [full]
            }
            // Xcode compiles data models that a package only wants copied too, and apps look for the result.
            let copies = rule == "copy" && !["xcdatamodeld", "xcdatamodel"].contains(path.pathExtension)
            if copies {
                target.resources.append(ResourceFile(path: absolute(path, relativeTo: root), verbatim: true))
            }
            if rule != "embedInCode" { target.namesResources = true }
            rules.append((standardize(path), copies || rule == "embedInCode"))
        }

        let headers = absolute(publicHeaders, relativeTo: root)
        if headers.hasPrefix(options.locations.packages + "/") { Self.mendLinks(in: headers) }
        var publicFiles: [String] = []
        for path in Files.walk(root, skip: { path in excluded.contains { inside(path, $0) } },
                                     // A package with a copy of another one in its folder can name single files of that as its own.
                                     entersPackage: { path in only?.contains { $0.hasPrefix(path + "/") } == true }) {
            let full = root.appending(path: path)
            defer {
                if ![target.sources.last?.path, target.headers.last?.path, target.resources.last?.path].contains(full) { target.otherFiles.append(full) }
            }
            let role = fileRole(path)
            let rule = rules.filter { inside(path, $0.path) }.max { $0.path.count < $1.path.count }
            if rule?.copy == true { continue }
            let isSource = only?.contains { inside(path, $0) } ?? true
            switch role {
            case .swift, .clang, .assembly:
                if isSource { target.sources.append(SourceFile(path: full)) }
            case .metal, .model:
                if isSource || rule != nil { target.sources.append(SourceFile(path: full)) }
            case .header:
                let isPublic = inside(path, standardize(publicHeaders))
                if isPublic { publicFiles.append(full) }
                target.headers.append(HeaderFile(path: full, visibility: isPublic ? .public : .project))
            case .resource:
                // Xcode picks these up even when the manifest does not list them.
                let automatic = ["xcassets", "xcstrings", "storyboard", "xib"].contains(path.pathExtension)
                    || region(of: path) != nil
                if rule != nil || automatic {
                    target.resources.append(ResourceFile(path: full, region: region(of: path)))
                }
            case .ignored: break
            }
        }
        if target.sources.contains(where: { [.clang, .assembly].contains(fileRole($0.path)) }) || !publicFiles.isEmpty {
            target.package?.publicHeaders = absolute(publicHeaders, relativeTo: root)
        }
    }

    /// Links to headers that are only found where capitals don't matter, as on most Macs: Realm has one to `../../realm/` where the folder
    /// is `Realm`. They are made again in the downloaded copy.
    static func mendLinks(in folder: String) {
        let files = FileManager.default
        for name in files.enumerator(atPath: folder)?.compactMap({ $0 as? String }) ?? [] {
            let link = folder.appending(path: name)
            guard let wanted = try? files.destinationOfSymbolicLink(atPath: link), !wanted.hasPrefix("/"), !files.fileExists(atPath: link) else { continue }
            var place = link.deletingLastPathComponent, found: [String] = []
            for part in wanted.split(separator: "/").map(String.init) {
                let there = part == ".." || part == "." ? part
                    : (try? files.contentsOfDirectory(atPath: place))?.first { $0.lowercased() == part.lowercased() }
                guard let there else { break }
                found.append(there); place = standardize(place.appending(path: there))
            }
            guard found.count == wanted.split(separator: "/").count, (try? files.removeItem(atPath: link)) != nil else { continue }
            try? files.createSymbolicLink(atPath: link, withDestinationPath: found.joined(separator: "/"))
        }
    }

    // MARK: Connecting targets

    private func connect(_ target: BuildTarget, package: String, _ dependency: [String: Any]) {
        guard let (key, value) = dependency.first, let list = value as? [Any], let name = list.first as? String else { return }
        let ownTarget = targetID(package, name)
        if key == "target" || (key == "byName" && graph.targets[ownTarget] != nil) {
            if graph.targets[ownTarget] != nil { target.addDependency(ownTarget, link: true) }
            return
        }
        guard let product = find(name, in: products, package: key == "product" && list.count > 1 ? list[1] as? String : nil) else {
            graph.diagnostics.warn("\(target.id) needs package product '\(name)', which was not found")
            return
        }
        for id in product.targets where graph.targets[id] != nil { target.addDependency(id, link: true) }
    }

    private func find(_ name: String, in products: [String: [Product]], package: String?) -> Product? {
        let wanted = package?.lowercased()
        let identity = wanted.flatMap { identityByName[$0] } ?? wanted
        return products[name].map { list in list.first { $0.package == identity } ?? list[0] }
    }

    /// Notes a program that a plugin can ask for.
    private func connectTool(_ plugin: String, package: String, _ dependency: [String: Any]) {
        guard let (key, value) = dependency.first, let list = value as? [Any], let name = list.first as? String else { return }
        let own = targetID(package, name)
        let target = key != "product" && graph.targets[own] != nil ? own
            : find(name, in: products, package: key == "product" && list.count > 1 ? list[1] as? String : nil)?.targets
                .first { [.commandLineTool, .binary].contains(graph.targets[$0]?.kind) }
        if let target { graph.plugins[plugin]?.tools.append((name, target)) }
    }

    private func connectPlugin(_ target: BuildTarget, package: String, _ use: [String: Any]) {
        guard let (_, value) = use.first, let list = value as? [Any], let name = list.first as? String else { return }
        let from = list.count > 1 ? list[1] as? String : nil
        connect(target, from == nil ? [targetID(package, name)] : find(name, in: pluginProducts, package: from)?.targets ?? [], name)
    }

    func connectPlugin(_ target: BuildTarget, named name: String, package: String?) {
        connect(target, find(name, in: pluginProducts, package: package)?.targets ?? [], name)
    }

    private func connect(_ target: BuildTarget, _ ids: [String], _ name: String) {
        func skipped(_ reason: String) {
            graph.diagnostics.warn("\(target.package == nil ? "" : "package ")target '\(target.name)' uses a build tool plugin, which is not run: \(reason)", path: target.container)
        }
        let compilesShaders = shaderTargets.contains(target.id)
        guard !ids.isEmpty else { return compilesShaders ? () : skipped("\(name) was not found") }
        for id in ids {
            // Other plugins of such a target still run, as SwiftTerm's, which writes its version.
            if compilesShaders, graph.plugins[id]?.sources.contains(where: { readText($0)?.contains(#/(?i)metal/#) != false }) != false { continue }
            guard let plugin = graph.plugins[id] else { skipped("\(name) was not found"); continue }
            if let checker = plugin.tools.first(where: { graph.targets[$0.target]?.kind == .binary && BuildToolProgram.isChecker($0.name) }) {
                skipped("\(name) only checks the code, with \(checker.name)")
                continue
            }
            target.plugins.append(id)
            for tool in plugin.tools where !target.dependencies.contains(where: { $0.id == tool.target && $0.host }) && tool.target != target.id
                && graph.targets[tool.target]?.kind != .binary {
                target.dependencies.append(TargetDependency(id: tool.target, link: false, host: true))
            }
        }
    }
}

/// Hashes the same way in every run, unlike `Hasher`.
func stableHash(_ data: Data) -> String {
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    for byte in data { hash = (hash ^ UInt64(byte)) &* 0x100_0000_01b3 }
    return String(hash, radix: 16)
}

func settingQuote(_ word: String) -> String {
    guard word.contains(where: { $0.isWhitespace || $0 == "\"" || $0 == "'" || $0 == "\\" }) else { return word }
    return "\"" + word.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
}
