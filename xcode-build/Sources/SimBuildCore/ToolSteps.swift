import Foundation
import Synchronization

struct ResourceCopy: Codable {
    var source: String
    var destination: String
}

struct ScriptSpec: Codable {
    var shell: String
    var script: String
    var directory: String
    var environment: [String: String]
    var outputs: [String]
}

/// The steps that a build plan runs through `simbuild tool`.
public enum ToolSteps {
    public static func copy(_ source: String, to destination: String, stamp: String) throws {
        try sync(source, destination)
        try touch(stamp)
    }

    public static func copyResources(list: String, stamp: String) throws {
        let copies = try JSONDecoder().decode([ResourceCopy].self, from: read(list))
        // Take away what an earlier build put here and this one no longer has.
        let record = stamp + ".json"
        if let data = FileManager.default.contents(atPath: record),
           let earlier = try? JSONDecoder().decode([ResourceCopy].self, from: data) {
            let current = Set(copies.map(\.destination))
            for old in earlier where !current.contains(old.destination) {
                try? FileManager.default.removeItem(atPath: old.destination)
            }
        }
        for copy in copies { try sync(copy.source, copy.destination) }
        try Files.writeIfChanged(read(list), to: record)
        try touch(stamp)
    }

    public static func assets(spec: String, output: String) throws {
        let compiler = AssetCatalogCompiler.compile(spec: try JSONDecoder().decode(AssetSpec.self, from: read(spec)))
        let vectors = VectorImages.render(&compiler.assets.images, from: compiler.files, into: output)
        let icons = VectorImages.render(compiler.composedIcons, into: output)
        for (name, file) in icons.made {
            compiler.assets.appIcons[name] = .init(preservesVector: false, renditions: [.init(file: file, scale: 1, size: [1024, 1024], traits: .init())])
        }
        try SymbolTemplate.writeWithoutUses(&compiler.files, of: compiler.assets.symbols, into: output)
        let symbols = try SymbolTemplate.write(&compiler.assets.symbols, from: compiler.files, into: output)
        for warning in compiler.warnings + vectors.warnings + icons.warnings + symbols { print(warning.description) }
        let files = compiler.files.filter { !vectors.unused.contains($0.key) }
        let folder = output.appending(path: "files")
        for name in (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
        where files["files/" + name] == nil && !vectors.made.contains("files/" + name) && !icons.made.values.contains("files/" + name) {
            try FileManager.default.removeItem(atPath: folder.appending(path: name))
        }
        for (name, source) in files where source != output.appending(path: name) { try sync(source, output.appending(path: name)) }
        // Always rewritten, because what counts is that the files beside it are now in place.
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        try Data((jsonText(compiler.assets) + "\n").utf8).write(to: URL(fileURLWithPath: output.appending(path: "index.json")))
    }

    public static func assetSymbols(catalogs: [String], output: String, extensions: Bool, isPackage: Bool) throws {
        let compiler = AssetCatalogCompiler()
        catalogs.forEach(compiler.add)
        try Files.writeIfChanged(AssetSymbols.swiftSource(compiler.assets, extensions: extensions, isPackage: isPackage), to: output)
    }

    public static func stringSymbols(catalogs: [String], output: String, isPackage: Bool) throws {
        try Files.writeIfChanged(StringSymbols.swiftSource(catalogs, isPackage: isPackage), to: output)
    }

    public static func modelClass(_ path: String, output: String, isPackage: Bool) throws {
        try Files.writeIfChanged(MachineLearningModel(path).swiftSource(name: path.lastPathComponent.deletingPathExtension, isPackage: isPackage), to: output)
    }

    public static func intentClasses(_ path: String, output: String) throws {
        try Files.writeIfChanged(IntentDefinition(path).swiftSource(name: path.lastPathComponent), to: output)
    }

    public static func strings(_ path: String, output: String, stamp: String, plurals: Bool = true) throws {
        let files = try StringCatalog.compile(path, plurals: plurals)
        // Languages that have been taken out of the catalog since the last build.
        let earlier = (readText(stamp) ?? "").split(separator: "\n").map(String.init)
        for name in earlier where files[name] == nil { try? FileManager.default.removeItem(atPath: output.appending(path: name)) }
        // A catalog without any text gives no file, but the bundle that it belongs to is copied into the app all the same.
        try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
        for (name, data) in files { try Files.writeIfChanged(data, to: output.appending(path: name)) }
        try touch(stamp)
        try Data(files.keys.sorted().joined(separator: "\n").utf8).write(to: URL(fileURLWithPath: stamp))
    }

    /// Foundation's name can go in front of a type then. ZIPFoundation only imports it on Windows in one file.
    static func alwaysImportsFoundation(_ text: String) -> Bool {
        var elsewhere: [Bool] = []
        for line in text.split(separator: "\n") {
            let line = line.drop { $0.isWhitespace }
            if line.hasPrefix("#if ") || line.hasPrefix("#elseif ") {
                if line.hasPrefix("#elseif ") { _ = elsewhere.popLast() }
                elsewhere.append(line.contains(#/^#\w+ os\((?:Windows|Linux|Android|FreeBSD|WASI)\)/#))
            } else if line.hasPrefix("#else") { _ = elsewhere.popLast(); elsewhere.append(false) } else if line.hasPrefix("#endif") { _ = elsewhere.popLast() } else if !elsewhere.contains(true), line.contains(#/^(?:import \w+; )*(?:\w+ )?import Foundation\b/#) { return true }
        }
        return false
    }

    /// Runs swiftc, which remembers only the second in which a file was changed. It would miss a change in the same second as the
    /// one before it, so the objects of files that changed since the last time are taken away: then it compiles them.
    /// `wholeMap` is the map of a module that is compiled as a whole, where the driver looks after that.
    public static func compileSwift(outputMap: String?, wholeMap: String? = nil, command: [String]) throws -> Int32 {
        guard let outputMap else { return try compileAgainIfSlow(command, outputMap: wholeMap) }
        let stamp = outputMap + ".started"
        if let last = SourceNotes.lastChange(stamp) {
            let map = try JSONDecoder().decode([String: [String: String]].self, from: read(outputMap))
            for (source, outputs) in map {
                guard let object = outputs["object"], let change = SourceNotes.lastChange(source), change >= last else { continue }
                unlink(object)
            }
        }
        try touch(stamp)
        return try compileAgainIfSlow(command, outputMap: outputMap)
    }

    /// What the driver runs for each file when a module needs the older rules for some and the newer ones for others.
    public static func compileFile(_ command: [String]) throws -> Int32 {
        var result = try runProcess(command)
        if result.status != 0, (result.output + result.errors).contains("unable to type-check this expression in reasonable time") {
            result = try runProcess(command + ["-enable-constraint-solver-performance-hacks"])
        }
        FileHandle.standardOutput.write(Data(result.output.utf8))
        FileHandle.standardError.write(Data(result.errors.utf8))
        return result.status
    }

    /// The compiler gives up on some long expressions that Xcode's takes. With the rules for choosing overloads that it had before, it finds
    /// those in no time. They are only used then, because they can choose differently.
    private static func compileAgainIfSlow(_ command: [String], outputMap: String? = nil) throws -> Int32 {
        func errors(_ result: ProcessResult) -> Set<Substring> { Set((result.output + result.errors).split(separator: "\n").filter { $0.contains("error: ") }) }
        var result = try runProcess(command)
        let first = result.status == 0 ? [] : errors(result)
        if first.contains(where: { $0.contains("unable to type-check this expression in reasonable time") }) {
            result = try runProcess(command + ["-Xfrontend", "-enable-constraint-solver-performance-hacks"])
            // Another file may only work without them. Each gets what it needs now, which takes longer.
            if let outputMap, result.status != 0, errors(result).contains(where: { $0.contains("unable to type-check") || !first.contains($0) }),
               let program = try? FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe"), let compiler = command.first, compiler.hasPrefix("/") {
                let frontend = outputMap + ".frontend", real = compiler.deletingLastPathComponent.appending(path: "swift-frontend")
                try Files.writeIfChanged("#!/bin/sh\nexec '\(program)' tool compile-file -- '\(real)' \"$@\"\n", to: frontend)
                chmod(frontend, 0o755)
                result = try runProcess(command + ["-no-whole-module-optimization", "-disable-batch-mode", "-driver-use-frontend-path", frontend])
            }
        }
        FileHandle.standardOutput.write(Data(result.output.utf8))
        FileHandle.standardError.write(Data(result.errors.utf8))
        return result.status
    }

    /// Swift gives a class its long name at run time (_TtC3App4Page) unless the code names it for Objective-C, and clang refers to it by the
    /// short one from the header when it compiles for GNUstep. This makes an object that has the short names too. It goes into each library
    /// and app that can use the classes. The names are hidden there, or they would take the place of other classes with such a name.
    public static func nameClasses(in header: String, clang: String, output: String) throws {
        let text = String(decoding: try read(header), as: UTF8.self), assembly = output.deletingPathExtension + ".s"
        var lines = ["  .section __objc_class_refs,\"aw\",@progbits", "  .p2align 3"], long: String?
        for line in text.split(separator: "\n") {
            if line.hasPrefix("SWIFT_CLASS(\"") { long = String(line.dropFirst(13).prefix { $0 != "\"" }) }
            guard let name = long, line.hasPrefix("@interface ") else { continue }
            let short = line.dropFirst(11).prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            lines += ["  .weak \"._OBJC_REF_CLASS_\(short)\"", "  .hidden \"._OBJC_REF_CLASS_\(short)\"", "  .weak \"OBJC_CLASS_$_\(name)\"", "\"._OBJC_REF_CLASS_\(short)\":", "  .quad \"OBJC_CLASS_$_\(name)\""]
            long = nil
        }
        try Files.writeIfChanged((lines + ["  .section .note.GNU-stack,\"\",@progbits", ""]).joined(separator: "\n"), to: assembly)
        try replaceProcess(with: [clang, "-c", assembly, "-o", output])
    }

    private static func replaceProcess(with command: [String]) throws -> Never {
        var words: [UnsafeMutablePointer<CChar>?] = command.map { strdup($0) }
        words.append(nil)
        execvp(command[0], words)
        throw CocoaError(.executableNotLoadable, userInfo: [NSFilePathErrorKey: command[0]])
    }

    public static let autolinkVariable = "SIMBUILD_AUTOLINK_EXTRACT"

    /// Links with swiftc. Every Swift object names the libraries it needs, and swiftc hands all those names to the linker, which then opens the
    /// same library once for each object. An app with thousands of files runs into Linux's limit of 65,530 mapped files that way, and the linker
    /// says "Cannot allocate memory". So simbuild takes the place of the tool that collects the names, and keeps each one once.
    public static func link(_ command: [String]) throws -> Never {
        let compiler = command.first ?? "swiftc"
        let folders = compiler.contains("/") ? [compiler.deletingLastPathComponent] : (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init)
        var places: [String] = []
        if let folder = folders.first(where: { FileManager.default.isExecutableFile(atPath: $0.appending(path: compiler.lastPathComponent)) }) {
            let real = URL(fileURLWithPath: folder.appending(path: compiler.lastPathComponent)).resolvingSymlinksInPath().path
            places = [folder, real.deletingLastPathComponent]
            // Swiftly puts itself in place of every tool, and refuses to be started by a tool that it started. Its swiftc says where the real one is.
            if real.lastPathComponent == "swiftly" { places = [try resourceFolder(of: compiler).deletingLastPathComponent.deletingLastPathComponent.appending(path: "bin")] }
        }
        for object in objects(in: command) where object.contains(".mm") { keepPrivateGroups(in: object) }
        let command = command + librariesForObjectiveC(command)
        if let tool = places.map({ $0.appending(path: "swift-autolink-extract") }).first(where: FileManager.default.isExecutableFile(atPath:)) {
            setenv(autolinkVariable, tool, 1)
            setenv("SWIFT_DRIVER_SWIFT_AUTOLINK_EXTRACT_EXEC", try FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe"), 1)
        } else if let status = try linkInSteps(command) { exit(status) }
        try replaceProcess(with: command)
    }

    /// Flags for frameworks that only Objective-C files import. Clang notes their libraries in the objects in a way that Linux's linker passes over.
    static func librariesForObjectiveC(_ command: [String]) -> [String] {
        Set(objects(in: command).flatMap { linkedLibraries(of: $0) }.filter { $0.hasPrefix("swift") }).sorted().map { "-l" + $0 }
    }

    private static func objects(in command: [String]) -> [String] {
        command.flatMap { $0.hasPrefix("@") ? splitWords(readText(String($0.dropFirst())) ?? "") : [$0] }.filter { $0.hasSuffix(".o") }
    }

    /// The linker keeps one of several groups of the same name, as templates need. Clang also puts the private functions in such groups that copy
    /// and destroy what a block holds, if that is a C++ value of a type that only its file knows, such as a lambda. Then two files have different
    /// functions of the same name, and the linker stops with "relocation refers to a discarded section". Here those groups are marked as not shared.
    static func keepPrivateGroups(in object: String) {
        guard let file = try? Data(contentsOf: URL(fileURLWithPath: object), options: .alwaysMapped), file.count > 64, file.starts(with: [0x7f, 0x45, 0x4c, 0x46, 2, 1]) else { return }
        var marks: [Int] = []
        file.withUnsafeBytes { bytes in
            func read<T: FixedWidthInteger>(_ at: Int, _: T.Type) -> Int { at >= 0 && at <= bytes.count - MemoryLayout<T>.size ? Int(truncatingIfNeeded: bytes.loadUnaligned(fromByteOffset: at, as: T.self)) : 0 }
            let table = read(40, UInt64.self)
            func section(_ index: Int) -> Int { table + index * 64 }
            for index in 0..<read(60, UInt16.self) where read(section(index) + 4, UInt32.self) == 17 {  // SHT_GROUP
                // Its link is the table of symbols, and its info the symbol that it is named after.
                let group = read(section(index) + 24, UInt64.self), symbols = read(section(read(section(index) + 40, UInt32.self)) + 24, UInt64.self)
                let symbol = symbols + 24 * read(section(index) + 44, UInt32.self), isLocal = symbol + 24 <= bytes.count && read(symbol + 4, UInt8.self) >> 4 == 0
                if isLocal, read(group, UInt32.self) == 1 { marks.append(group) }
            }
        }
        guard !marks.isEmpty, let handle = FileHandle(forWritingAtPath: object) else { return }
        defer { try? handle.close() }
        var before = stat()
        let isKnown = fstat(handle.fileDescriptor, &before) == 0
        for mark in marks { try? handle.seek(toOffset: UInt64(mark)); try? handle.write(contentsOf: Data(count: 4)) }
        // Ninja compiles a file again if its object is newer than it remembers.
        if isKnown { _ = futimens(handle.fileDescriptor, [before.st_atim, before.st_mtim]) }
    }

    /// The older Swift driver in the compiler for Objective-C always starts its own tool. But it tells which two programs it would run, the
    /// one that collects the names and the linker, so they are run here. Nil if it says anything else.
    private static func linkInSteps(_ command: [String]) throws -> Int32? {
        let jobs = try runProcess(command + ["-driver-print-jobs"]).output.split(separator: "\n").map { line in
            // Long lists are in a file that is gone by now, and repeated behind a #.
            let parts = line.components(separatedBy: " # "), words = splitWords(parts[0])
            return parts.count > 1 && words.count == 2 && words[1].hasPrefix("@") ? words.prefix(1) + splitWords(parts.dropFirst().joined(separator: " # ")) : words
        }
        guard jobs.count == 2, jobs[0].first?.lastPathComponent == "swift-autolink-extract", let option = jobs[0].lastIndex(of: "-o"), option + 1 < jobs[0].count else { return nil }
        let list = jobs[0][option + 1] + ".rsp"
        defer { for file in [list, jobs[0][option + 1]] { try? FileManager.default.removeItem(atPath: file) } }
        func write(_ words: some Sequence<String>) throws {
            let lines = words.map { "\"" + $0.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\"\n" }
            try Data(lines.joined().utf8).write(to: URL(fileURLWithPath: list))
        }
        try write(jobs[0].dropFirst())
        let status = try extractAutolink(with: jobs[0][0], ["@" + list])
        guard status == 0 else { return status }
        try write(jobs[1].dropFirst())
        let linker = Process()
        linker.executableURL = URL(fileURLWithPath: jobs[1][0]); linker.arguments = ["@" + list]
        try linker.run(); linker.waitUntilExit()
        return linker.terminationStatus
    }

    /// `usr/lib/swift` of the toolchain.
    private static func resourceFolder(of compiler: String) throws -> String {
        struct Info: Decodable { struct Paths: Decodable { var runtimeResourcePath: String }; var paths: Paths }
        return try JSONDecoder().decode(Info.self, from: Data(runProcess([compiler, "-print-target-info"]).output.utf8)).paths.runtimeResourcePath
    }

    public static func extractAutolink(with tool: String, _ arguments: [String]) throws -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return process.terminationStatus }
        var words = arguments
        if words.count == 1, words[0].hasPrefix("@") {   // Very long lists come in a file, one word on each line.
            words = String(decoding: try read(String(words[0].dropFirst())), as: UTF8.self).split(separator: "\n").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"'")) }
        }
        guard let option = words.lastIndex(of: "-o"), option + 1 < words.count else { return 0 }
        var seen: Set<Substring> = []
        let lines = String(decoding: try read(words[option + 1]), as: UTF8.self).split(separator: "\n").filter { !$0.hasPrefix("-l") || seen.insert($0).inserted }
        try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: URL(fileURLWithPath: words[option + 1]))
        return 0
    }

    /// The libraries that an object's `.linker-options` name, which clang writes for `link "name"` in the module maps of imported modules.
    static func linkedLibraries(of object: String) -> [String] {
        guard let file = try? Data(contentsOf: URL(fileURLWithPath: object), options: .alwaysMapped), file.count > 64, file.starts(with: [0x7f, 0x45, 0x4c, 0x46, 2, 1]) else { return [] }
        func number(_ place: Int, _ size: Int) -> Int {
            guard place >= 0, place + size <= file.count else { return 0 }
            return (0..<size).reversed().reduce(0) { $0 << 8 | Int(truncatingIfNeeded: UInt64(file[place + $1])) }
        }
        let table = number(0x28, 8), entry = number(0x3a, 2), count = number(0x3c, 2), names = number(table + number(0x3e, 2) * entry + 0x18, 8)
        let wanted = Data(".linker-options\0".utf8)
        var result: [String] = []
        for header in (0..<count).map({ table + $0 * entry }) {
            let name = names + number(header, 4), start = number(header + 0x18, 8), size = number(header + 0x20, 8)
            guard name >= 0, name + wanted.count <= file.count, file[name..<name + wanted.count] == wanted, start >= 0, size >= 0, start <= file.count, size <= file.count - start else { continue }
            let words = file[start..<start + size].split(separator: 0).map { String(decoding: $0, as: UTF8.self) }
            result += zip(words, words.dropFirst()).enumerated().filter { $0.offset % 2 == 0 && $0.element.0 == "lib" }.map(\.element.1)
        }
        return result
    }

    public static func convertLibrary(_ library: String, to output: String, support: String, clang: String, archiver: String) throws {
        try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        try BinaryLibrary.convert(library, to: output, support: support, clang: clang, archiver: archiver)
    }

    /// A storyboard or XIB. The output always exists afterwards, because the build waits for it.
    public static func nib(_ path: String, moduleName: String, output: String) throws {
        let (compiled, warnings) = try NibCompiler.compile(path, moduleName: moduleName)
        for warning in warnings { print(warning.description) }
        try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        try Data((jsonText(compiled ?? .object(["version": .int(1)])) + "\n").utf8).write(to: URL(fileURLWithPath: output))
    }

    public static func findTests(list: String, conditions: [String], ui: Bool = false, host: String? = nil, output: String) throws {
        var scan = TestScan(conditions: Set(conditions))
        for path in splitWords(readText(list) ?? "") {
            guard let text = readText(path) else { continue }
            scan.add(rewritePlatformConditions(text) ?? text)
        }
        try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        try Data(TestScan.runner(scan.cases, usesSwiftTesting: scan.usesSwiftTesting && !ui, ui: ui, host: host).utf8).write(to: URL(fileURLWithPath: output))
    }

    public static func infoPlist(spec: String, output: String) throws {
        try JSONDecoder().decode(InfoPlistSpec.self, from: read(spec)).write(to: output)
    }

    /// On a Mac, `sed -i` wants the ending of a backup as a word of its own, and scripts pass an empty one: `sed -i '' "s/a/b/" file`.
    /// This is a folder with a `sed` that takes both.
    static func macSed(beside path: String) throws -> String? {
        guard let sed = ["/usr/bin/sed", "/bin/sed"].first(where: Files.exists) else { return nil }
        let folder = path + ".tools", file = folder.appending(path: "sed")
        try Files.writeIfChanged("""
            #!/bin/bash
            words=()
            last=
            for word in "$@"; do
                [ "$last" = -i ] && [ -z "$word" ] || words+=("$word")
                last=$word
            done
            exec \(sed) "${words[@]}"

            """, to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file)
        return folder
    }

    public static func runScript(spec path: String, stamp: String) throws {
        let spec = try JSONDecoder().decode(ScriptSpec.self, from: read(path))
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        // On a Mac, sh is bash, and many scripts for /bin/sh use what only bash has.
        var shell = splitWords(spec.shell)
        if ["/bin/sh", "sh"].contains(shell.first), ["/bin/bash", "/usr/bin/bash"].contains(where: Files.exists) { shell.replaceSubrange(...0, with: ["bash", "--posix"]) }
        process.arguments = shell + [spec.script]
        process.currentDirectoryURL = URL(fileURLWithPath: spec.directory)
        var environment = ProcessInfo.processInfo.environment
        for (name, value) in spec.environment where name != "PATH" && name != "HOME" { environment[name] = value }
        if let folder = try macSed(beside: path) { environment["PATH"] = folder + ":" + (environment["PATH"] ?? "/usr/local/bin:/usr/bin:/bin") }
        process.environment = environment
        for output in spec.outputs {
            try FileManager.default.createDirectory(atPath: output.deletingLastPathComponent, withIntermediateDirectories: true)
        }
        try process.run()
        process.waitUntilExit()
        // A generator that CocoaPods can't get for Linux, such as R.swift. Projects often keep the file that it made.
        if process.terminationStatus == 127, !spec.outputs.isEmpty, spec.outputs.allSatisfy(Files.exists) {
            print("warning: a script needs a program that is not here, so what it made before stays")
            return try touch(stamp)
        }
        // A program for Macs, of the same project, that makes a file for the app to read. The app opens without what is in it.
        if process.terminationStatus == 127, !spec.outputs.isEmpty, spec.outputs.allSatisfy({ fileRole($0) == .resource }) {
            print("warning: a script needs a program that is not here, so the app gets empty files: \(spec.outputs.map(\.lastPathComponent).joined(separator: ", "))")
            for output in spec.outputs where !Files.exists(output) { try touch(output) }
            return try touch(stamp)
        }
        guard process.terminationStatus == 0 else {
            throw SimBuildError("script failed with exit code \(process.terminationStatus)")
        }
        for output in spec.outputs where !Files.exists(output) {
            // Xcode only minds when something needs the file. Projects list one that is never written, so that the script always runs.
            if [.ignored, .resource].contains(fileRole(output)) { try touch(output); continue }
            throw SimBuildError("script did not produce \(output)")
        }
        try touch(stamp)
    }

    // MARK: Platform conditions

    /// Whether the rewriter has something to do for the compiler that knows Objective-C: `FontCasts` in uikit-bridge/Sources/simrewrite.
    static func needsRewriterWithInterop(_ text: String) -> Bool {
        ["CTFont", "mode_t", "off_t", "S_IF", "st_mode", "import WatchConnectivity", "NSMapTable<"].contains { text.contains($0) } || text.contains("self.init(") && text.matches(of: #/self\.init\(/#).count > 1 || returnsOptionalPair(text)
            || text.contains(#/\b(?:let|var) (\w+)(?: *:[^=\n]*)? *=[^\n]*?\{[^;]{0,400}?[^.\w]\1\(/#)  // a function called while a constant of its name is made
    }

    /// A function that returns numbers as an optional pair, see `optionalPair` in the rewriter
    static func returnsOptionalPair(_ text: String) -> Bool { text.contains("return (") && text.contains(#/\([^()\n]*: ?(Double|CGFloat)\b[^()\n]*\)\?|\([^()\n]*, ?(Double|CGFloat)\)\?|\((Double|CGFloat),[^()\n]*\)\?/#) }

    /// Whether a source uses something that only the source rewriter can make compile. SwiftUI apps can use UIKit's names, such as
    /// `UIDevice`, without importing it.
    ///
    /// By default `\b` finds no word in `width:UIScreen`, as Unicode keeps letters around a colon or a point together.
    static func needsRewriter(_ text: String) -> Bool {
        ["@objc", "#selector", "#keyPath", "@IB", "@NSManaged", "NSSelectorFromString", " AnyObject)?.", " as AnyObject).", "func < (lhs: NSNumber", "func getObjectValue(", "func observeValue(", "forResourcesWithExtension:", " as CVarArg", "ComponentsFormatStyle", "CTFont", ".isSubclass(of:", ".isEqual("].contains { text.contains($0) }
            || text.contains("#Predicate") && text.contains(".evaluate(")
            || text.contains(#/\bNS(Text(?!CheckingResult)|Layout|WritingDirection|(Mutable)?ParagraphStyle|Directional|Collection|DiffableDataSource|Shadow|StringDrawing|DataAsset)/#.wordBoundaryKind(.simple))
            || text.contains(#/\b(UI|CI|CA|UN)[A-Z]|#(color|image)Literal|\.(keyboardType|textContentType)\(|\b(uiColor|uiImage):|\.uiImage\b/#.wordBoundaryKind(.simple))
            // Foundation for Linux refuses this in async functions
            || text.contains("Timer.scheduledTimer(") || text.contains("in: .tracking") || text.contains("RunLoop.Mode.tracking")
            // A type of a package with a name that Foundation or Combine has too. The rewriter has the full list.
            || text.contains(#/\b(?!Foundation|Combine|SwiftUI)[A-Z]\w*\.(Notification|Operation|Process|Thread|Stream|Timer|Progress|Unit|Data|Date|Calendar|Predicate|Expression|Record|Publisher|Subject)\b/#.wordBoundaryKind(.simple))
            // Watching a property by its key path
            || text.contains(#/\b(observe\(|(publisher|ChangeValue)\(for:)\s*\\/#.wordBoundaryKind(.simple))
            || text.contains("AnyObject") && (text.contains(".isEqual(to:") || text.contains(#/\["\w+"\] as\b/#))
            // Another view for each version of iOS
            || text.contains("some ") && text.contains("return ") && text.contains(#/#(un)?available\s*\(/#)
            // A plain constant of a type on the main actor, which code outside of it reads
            || text.contains("@MainActor") && text.contains(#/\bstatic let \w+ *(: *\w+ *)?= *["\d.tf]/#)
            // A default argument that names a function which runs elsewhere: Swift 6.3 crashes
            || text.contains("@concurrent") && text.contains(#/@escaping [^=\n]*= *[A-Z]\w*\.[a-z]/#)
            // A function on the main actor to observe: Swift 6.3 crashes
            || text.contains("Observations(") || text.contains(#/\bObservations *\{ *@MainActor/#)
            // A condition on several values that Swift 6.3 takes too long to check
            || text.contains("$1") && text.contains(#/\{[^{}\n]*\$1[^{}\n]*(?:&&|\|\|)/#)
            // An override that an extension declares
            || text.contains("override ") && text.contains(#/\bextension [A-Z]/#)
            // A private property with a value, which the initializer that Swift writes for a struct leaves out since Swift 6.4
            || text.contains("struct ") && text.contains(#/(?m)^[ \t]+(file)?private var \w+ *(:[^=\{\n]*)?(=|\?[ \t]*$)/#)
            // Arguments of a block without names, used in its `defer`
            || text.contains("defer {") && text.contains(#/defer \{[^\}]*\$\d/#)
            || returnsOptionalPair(text)
            // A block that Foundation for Linux wants to keep
            || text.contains(".enumerateMatches(in:")
            // A formatter's names of months and days, which may be missing on Apple's
            || text.contains("Symbols") && text.contains(#/\blet \w+ *= *[\w.]+Symbols\b/#)
            // Blocks with Swift's types
            || text.contains("@convention(block)")
            // These bring UIKit along, and their delegates need it.
            || text.contains(#/\bimport (AVFoundation|AVKit|AuthenticationServices|MediaPlayer|MessageUI|MetalKit|PhotosUI|QuickLook|QuartzCore|SafariServices|WebKit)\b/#)
    }

    /// Writes copies of the files that ask about the platform, lets a rewriter change them further, and writes an overlay that
    /// makes the compiler read each copy under the original name.
    ///
    /// The compiler only compiles files again that changed on disk, and does not see that the copy of another one did, as
    /// rewriting one file can depend on others. So the object file of each source with a new copy is deleted.
    public static func prepareSources(list: String, folder: String, overlay: String, outputMap: String = "", keepConditions: Bool = false, hasDarwin: Bool = true, hasCamera: Bool = false, separateNetworking: Bool = false, hasUIKit: Bool = false, checksMembers: Bool = false, isLenient: Bool = false, hideDarwin: Bool = false,
                                      namesBindable: Bool = false, asLinux: Bool = false, module: String = "", rewriter: [String] = []) throws {
        let paths = splitWords(readText(list) ?? "")
        var copies: [String: String] = [:]
        let hasOwnBundle = paths.contains { $0.lastPathComponent == "resource_bundle_accessor.swift" }
        // Each file by itself, so they are spread over the cores.
        let made = Mutex<[Result<(String, String), Error>]>([])
        DispatchQueue.concurrentPerform(iterations: paths.count) { index in
            let path = paths[index]
            guard let original = readText(path) else { return }
            let spelled = spellOptionals(original), text = spelled ?? original
            let copy = folder.appending(path: "\(stableHash(Data(path.utf8)))-\(path.lastPathComponent)")
            func keep(_ rewritten: String) {
                let result = Result { try Files.writeIfChanged(rewritten, to: copy); return (path, copy) }
                made.withLock { $0.append(result) }
            }
            if asLinux {
                let failures = expectFailures(text)
                return (hideApple(failures ?? text) ?? failures).map(keep) ?? ()
            }
            // The compiler answers most questions like one for iOS.
            let timers = holdTimers(text)
            if keepConditions {
                let adapted = adaptForInterop(timers ?? text, hasDarwin: hasDarwin, hasOwnBundle: hasOwnBundle, namesBindable: namesBindable) ?? timers ?? spelled
                let imports = rewriteSubmoduleImports(adapted ?? text) ?? adapted
                let named = (hasUIKit ? importUIKit(imports ?? text, checksMembers: checksMembers) : nil) ?? imports
                return (writeKeyPaths(named ?? text) ?? named).map(keep) ?? ()
            }
            let hidden = hideNetwork(text) ?? spelled
            let streams = showNetworking(hidden ?? text) ?? hidden
            let shown = showDarwin(streams ?? text) ?? (hideDarwin ? Self.hideDarwin(streams ?? text) : nil) ?? showObjectiveC(streams ?? text) ?? streams
            // The compiler can't answer this one by itself: see below.
            let asDevice = hasCamera && isAboutCamera(text)
            let conditions = rewritePlatformConditions(shown ?? text, answers: [("os", "iOS"), ("targetEnvironment", asDevice ? "none" : "simulator")]) ?? shown
            let imports = rewriteSubmoduleImports(conditions ?? text) ?? conditions
            let combine = publishCombine(imports ?? text) ?? imports
            let networking = (separateNetworking ? qualifyNetworking(combine ?? text) : nil) ?? combine
            let held = holdTimers(networking ?? text) ?? networking
            let numbered = (separateNetworking ? nameErrorCodes(held ?? text) : nil) ?? held
            let versions = rewriteVersionChecks(numbered ?? text, keepOpaque: rewriter.isEmpty) ?? numbered
            let relaxed = relaxFoundation(versions ?? text) ?? versions
            let actors = (isLenient ? relaxActors(relaxed ?? text) : nil) ?? relaxed
            let matches = enumerateAtOnce(actors ?? text) ?? actors
            let bindable = (namesBindable ? nameBindable(matches ?? text) : nil) ?? matches
            let bundles = nameBundle(bindable ?? text, hasOwn: hasOwnBundle) ?? bindable
            let properties = nameHiddenProperties(bundles ?? text) ?? bundles
            guard let rewritten = (hasUIKit ? importUIKit(properties ?? text, checksMembers: checksMembers) : nil) ?? properties else { return }
            keep(rewritten)
        }
        for result in made.withLock({ $0 }) {
            let (path, copy) = try result.get()
            copies[path] = copy
        }
        if hasUIKit, let (path, text) = bringUIKit(paths.lazy.compactMap { path in readText(copies[path] ?? path).map { (path, $0) } }) {
            let copy = folder.appending(path: "\(stableHash(Data(path.utf8)))-uikit-\(path.lastPathComponent)")
            try Files.writeIfChanged(text, to: copy)
            copies[path] = copy
        }
        for (path, text) in freeEntities(paths.lazy.compactMap { path in readText(copies[path] ?? path).map { (path, $0) } }) {
            let copy = folder.appending(path: "\(stableHash(Data(path.utf8)))-entities-\(path.lastPathComponent)")
            try Files.writeIfChanged(text, to: copy)
            copies[path] = copy
        }
        // One file of the module declares what the version checks of all of them ask.
        if let first = paths.first(where: { copies[$0].flatMap(readText)?.contains("_SimIOS.runs(") == true }), let copy = copies[first], let text = readText(copy) {
            let declared = folder.appending(path: "\(stableHash(Data(first.utf8)))-versions-\(first.lastPathComponent)")
            try Files.writeIfChanged(text + versionDeclaration, to: declared)
            copies[first] = declared
        }
        if !rewriter.isEmpty {
            let output = folder.appending(path: "rewritten")
            let sources = output + ".txt", map = output + ".json"
            try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
            try? FileManager.default.removeItem(atPath: map)
            try Files.writeIfChanged(paths.map { (copies[$0] ?? $0) + "\n" }.joined(), to: sources)
            let result = try runProcess(rewriter + ["--module", module, "--sources", sources, "--output", output, "--map", map])
            print(result.output + result.errors, terminator: "")
            guard result.status == 0 else { throw SimBuildError("the source rewriter failed for \(module)") }
            guard let data = FileManager.default.contents(atPath: map), let changed = try? JSONDecoder().decode([String: String].self, from: data)
            else { throw SimBuildError("the source rewriter did not write \(map)") }
            for path in paths {
                guard let copy = changed[copies[path] ?? path] else { continue }
                guard Files.exists(copy) else { throw SimBuildError("the source rewriter did not write \(copy)") }
                copies[path] = copy
            }
        }
        let record = folder.appending(path: "copies.json")
        let hashes = try copies.mapValues { stableHash(try read($0)) }
        if !outputMap.isEmpty {
            let before = (try? JSONDecoder().decode([String: String].self, from: read(record))) ?? [:]
            let outputs = try JSONDecoder().decode([String: [String: String]].self, from: read(outputMap))
            for path in paths where before[path] != hashes[path] {
                if let object = outputs[path]?["object"], Files.exists(object) { try FileManager.default.removeItem(atPath: object) }
            }
        }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let recorded = try encoder.encode(hashes)
        try recorded.write(to: URL(fileURLWithPath: record))
        let entries = paths.compactMap { path in
            copies[path].map { """
                {"type": "file", "name": \(jsonString(path)), "external-contents": \(jsonString($0))}
            """ }
        }
        // The first line makes the module compile again when only a copy changed, such as after an update of the rewriter.
        try Files.writeIfChanged("""
        # \(stableHash(recorded))
        {"version": 0, "case-sensitive": "true", "use-external-names": "false", "roots": [
        \(entries.joined(separator: ",\n"))
        ]}

        """, to: overlay)
    }

    /// Answers `os(...)` and `targetEnvironment(...)` as an iOS simulator would. The replacements
    /// keep each line's length, so error messages still point at the right place. Returns nil when
    /// there is nothing to change.
    static func rewritePlatformConditions(_ text: String, answers: [(String, String)] = [("os", "iOS"), ("targetEnvironment", "simulator")]) -> String? {
        guard text.contains("os(") || text.contains("targetEnvironment(") else { return nil }
        var changed = false
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { line -> String in
            let start = line.drop { $0 == " " || $0 == "\t" }
            guard start.hasPrefix("#if") || start.hasPrefix("#elseif") else { return String(line) }
            var result = String(line)
            for (name, truth) in answers {
                var from = result.startIndex
                while let range = result.range(of: name + "(", range: from..<result.endIndex) {
                    let previous = range.lowerBound > result.startIndex ? result[result.index(before: range.lowerBound)] : " "
                    guard !previous.isLetter, !previous.isNumber, previous != "_",
                          let close = result[range.upperBound...].firstIndex(of: ")") else {
                        from = range.upperBound
                        continue
                    }
                    let argument = String(result[range.upperBound..<close]).trimmed
                    let whole = range.lowerBound..<result.index(after: close)
                    let length = result.distance(from: whole.lowerBound, to: whole.upperBound)
                    let answer = argument == truth ? "true" : "false"
                    let offset = result.distance(from: result.startIndex, to: whole.lowerBound)
                    result.replaceSubrange(whole, with: answer.padding(toLength: max(length, answer.count), withPad: " ", startingAt: 0))
                    from = result.index(result.startIndex, offsetBy: offset + answer.count)
                    changed = true
                }
            }
            return result
        }
        return changed ? lines.joined(separator: "\n") : nil
    }

    /// The file that SIM_CAMERA names, which apps see through a stand-in camera.
    static let cameraFile: String? = ProcessInfo.processInfo.environment["SIM_CAMERA"].flatMap { ["", "allow", "deny"].contains($0) ? nil : $0 }
    /// Many apps leave their camera out of simulators with `#if targetEnvironment(simulator)`. While there is one, files that use a
    /// camera are built as for a device.
    static func isAboutCamera(_ text: String) -> Bool {
        guard text.contains("targetEnvironment(simulator)") else { return false }
        // Whatever handles the camera's pictures has to agree on how they are read, so all files with pixel buffers count.
        if ["AVCapture", "CVMetalTexture", "cvMetalTexture", "CVPixelBuffer", "CVImageBuffer", "CMSampleBuffer"].contains(where: text.contains) { return true }
        // A list of pages, for example, that leaves out the one for the camera: the word stands right beside the condition.
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
        return lines.indices.contains { line in
            lines[line].contains("targetEnvironment(simulator)") && lines[max(0, line - 2)...min(lines.count - 1, line + 3)].contains { $0.contains("camera") || $0.contains("Camera") }
        }
    }

    /// The package swift-perception has a `Bindable` for older versions and marks it as obsoleted in iOS 17. Only a compiler for iOS understands
    /// that, so a file that means SwiftUI's has to say so.
    static func nameBindable(_ text: String) -> String? {
        guard text.contains("Bindable"), ImportReport.imports("SwiftUI", text), !text.contains(#/(struct|class|enum|protocol|func|typealias) +Bindable\b/#) else { return nil }
        let result = text.replacing(#/@Bindable\b(?!\.)/#, with: "@SwiftUI.Bindable").replacing(#/(^|[^\w.@])Bindable(?=[(<])/#.anchorsMatchLineEndings()) { "\($0.1)SwiftUI.Bindable" }
        return result == text ? nil : result
    }

    /// The block that NSRegularExpression runs for each match doesn't outlive the call on Apple's systems, so it can use other blocks
    /// that don't. Foundation for Linux wants one to keep. FoundationAdditions has a method that takes both.
    static func enumerateAtOnce(_ text: String) -> String? {
        // An app's own method of that name has no range, or it stands in the file.
        guard text.contains("enumerateMatches(in:"), !text.contains(#/func enumerateMatches\(in [^)]*\brange\b/#) else { return nil }
        let result = text.replacing(#/\benumerateMatches(\(in:[^{}]*?\brange:)/#.wordBoundaryKind(.simple)) { "_simEnumerateMatches\($0.1)" }
        return result == text ? nil : result
    }

    /// Darwin is hidden from `canImport`, because packages that support Linux ask for it to choose between the two. A file that has
    /// os_unfair_lock behind that question would lose the lock: we do have it, so the answer in such a file is yes.
    ///
    /// Apple's Foundation brings all of Darwin. Ours brings Glibc, so files with a name that only Darwin has get the import.
    static func showDarwin(_ text: String) -> String? {
        if !text.contains("import Darwin"), ["funopen(", "pthread_main_np(", "AF_LINK", "kern_return_t", "KERN_SUCCESS", "mach_port_t", "st_mtimespec", "st_atimespec", "st_ctimespec", "st_birthtimespec", "st_flags", "UTIME_OMIT", "renamex_np(", "renameatx_np(", "F_FULLFSYNC", "F_BARRIERFSYNC", "F_NOCACHE", "F_GETPATH", "COPYFILE_", "clonefile(", "UnsafeMutablePointer<DIR>", "mach_task_self_", "mach_task_basic_info", "mach_timebase_info", "clock_gettime_nsec_np(", "backtrace_symbols(", "task_vm_info_data_t", "getxattr(", "setxattr(", "removexattr(", "listxattr("].contains(where: text.contains) {
            return text.replacing(#/(?m)^[ \t]*import /#, with: "import Darwin; import ", maxReplacements: 1)
        }
        if let named = importNamedDarwin(text) { return named }
        if text.contains("_dyld_"), !text.contains(#/import (?:MachO|Darwin)\b/#) {
            // The first import can be inside an #if, as in the Composable Architecture's warnings.
            return text.replacing(#/(?m)^([ \t]*)import /#, maxReplacements: 1) { "\($0.1)import MachO; import " }
        }
        // Apple's AVFoundation brings the log.
        if text.contains("OSLog."), text.contains("import AVFoundation"), !text.contains(#/import (?:os|OSLog)\b/#) {
            return text.replacing("import AVFoundation", with: "import AVFoundation; import os", maxReplacements: 1)
        }
        // Its StoreKit brings UIKit. Ours is for apps without UIKit too.
        if text.contains("import StoreKit"), text.contains(#/\bUI(?:Application|WindowScene|ViewController|View)\b/#), !text.contains(#/import (?:UIKit|SwiftUI)\b/#) {
            return text.replacing("import StoreKit", with: "import StoreKit; import UIKit", maxReplacements: 1)
        }
        // Swift Crypto hands everything to CryptoKit on iOS. One file for Linux only writes memset_s with a library that isn't built then.
        guard text.contains("canImport(Darwin)"), text.contains("os_unfair_lock") || text.contains("extension timespec") || text.contains("CCryptoBoringSSL") || text.contains("extension LocalizedStringResource") || text.contains("func memset_s(") else { return nil }
        // As long as before, so that errors point at the right place. The import comes with the first line that is code.
        let shown = text.replacingOccurrences(of: "canImport(Darwin)", with: "true             ")
            .replacing(#/canImport\((?:Glibc|Musl|Bionic)\)/#) { "false" + String(repeating: " ", count: $0.0.count - 5) }  // later questions in the same file
        return shown.contains("import Darwin") ? shown : shown.replacing(#/(?m)^import /#, with: "import Darwin; import ", maxReplacements: 1)
    }

    /// `Darwin.ceil(x)`, in a file that only imports Foundation
    static func importNamedDarwin(_ text: String) -> String? {
        guard text.contains("Darwin."), !text.contains("import Darwin"), !text.contains("canImport(Darwin)"), text.contains(#/(?m)^(?:[^\/"\n]*[^\w.\/"\n])?Darwin\.[a-z_]/#) else { return nil }
        let isPublic = text.contains("@inlinable")  // Such functions can only call what other modules see too.
        return text.replacing(#/(?m)^((?:public |internal |private |fileprivate )?import )/#, maxReplacements: 1) { (isPublic ? "public import Darwin; " : "import Darwin; ") + $0.1 }
    }

    /// ObjectiveC is hidden from `canImport` too. A package may leave a whole file out on Linux with that question, though all that
    /// the file needs is a Foundation like Apple's, which ours is. A file with another way for Linux, or with the runtime's own
    /// functions, stays as it is.
    static func showObjectiveC(_ text: String) -> String? {
        let question = "#if canImport(ObjectiveC)"
        if let whole = expectFailures(text) { return whole }
        guard text.contains(question), !text.contains("import ObjectiveC"), !text.contains("#else"), !text.contains("import XCTest") else { return nil }
        let code = text.replacing(#/(?s)/\*.*?\*//#, with: "").split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !$0.hasPrefix("//") }
        // The first #if closes with the last line.
        guard code.first == question, code.last?.hasPrefix("#endif") == true else { return nil }
        var depth = 0
        for line in code.dropLast() {
            if line.hasPrefix("#if") { depth += 1 } else if line.hasPrefix("#endif") { depth -= 1 }
            if depth == 0 { return nil }
        }
        return text.replacingOccurrences(of: "canImport(ObjectiveC)", with: "true                 ")
    }
    /// Apple's Foundation also brings CFNetwork, and Swift there turns Core Foundation's names of stream properties into Foundation's.
    static func showNetworking(_ text: String) -> String? {
        var result = text
        if text.contains("CFHTTP"), text.contains(#/\bCFHTTP(?:Message|Authentication)/#), !text.contains("import CFNetwork") {
            result.replace(#/(?m)^import Foundation\b/#, with: "import Foundation; import CFNetwork", maxReplacements: 1)
        }
        if text.contains(" as Stream.PropertyKey") { result.replace(#/\b(k\w+) as Stream\.PropertyKey\b/#) { "Stream.PropertyKey(\($0.1))" } }
        return result == text ? nil : result
    }

    /// For a package that is built as on Linux, while the simulator's modules can be found too.
    static func hideApple(_ text: String) -> String? {
        let result = text.replacing(#/canImport\((?:Darwin|Network|Security|CryptoKit|CommonCrypto|os|OSLog|Combine|ObjectiveC|UIKit|SwiftUI|CoreFoundation|CoreServices|SystemConfiguration|Compression)\)/#) { "false" + String(repeating: " ", count: $0.0.count - 5) }
        return result == text ? nil : result
    }
    /// One file of a module that needs Darwin makes it visible to the others, whose questions have to get the usual answer.
    static func hideDarwin(_ text: String) -> String? {
        guard text.contains("canImport(Darwin)"), !text.contains("import Darwin") else { return nil }
        return text.replacingOccurrences(of: "canImport(Darwin)", with: "false            ")
    }

    /// The stores of older versions of The Composable Architecture, which apps use too, call this for their tests.
    static func expectFailures(_ text: String) -> String? {
        guard text.contains("XCTExpectFailureWithOptionsInBlock"), text.contains("#if canImport(ObjectiveC)"), !text.contains("#else") else { return nil }
        return text + """

            #if !canImport(ObjectiveC)
            @_disfavoredOverload public func XCTExpectFailure<R>(_ failureReason: String? = nil, enabled: Bool? = nil, strict: Bool? = nil, failingBlock: () throws -> R) rethrows -> R { try failingBlock() }
            @_disfavoredOverload public func XCTExpectFailure(_ failureReason: String? = nil, enabled: Bool? = nil, strict: Bool? = nil) {}
            #endif

            """
    }

    /// Files that the compiler with interop would misread. There a module has both Darwin and Glibc once one of its files, or of its
    /// dependencies, needs Darwin, while code expects only one of them. Foundation brings Darwin along.
    static func adaptForInterop(_ original: String, hasDarwin: Bool = true, hasOwnBundle: Bool = false, namesBindable: Bool = false) -> String? {
        // `Darwin.close(file)` says it by name, also in a file that only imports Foundation.
        let start = hideNetwork(original) ?? original
        let text = hasDarwin && start.contains("Darwin.") && !start.contains("canImport(Darwin)") ? showDarwin(start) ?? start : start
        let linux = hasDarwin && (text.contains("canImport(Darwin)") || text.contains(#/(?m)^\s*(?:@\w+ )?(?:public )?import (?:Foundation|UIKit|SwiftUI)\b/#)) ? text.replacing(#/canImport\((?:Glibc|Musl|Bionic)\)/#) { "false" + String(repeating: " ", count: $0.0.count - 5) } : text
        var named = linux
        // UIKit brings the File Provider along on Apple's systems.
        if named.contains("NSFileProviderError"), !named.contains("import FileProvider") {
            named = named.replacing(#/(?m)^((?:public |internal |private |fileprivate )?import )/#, maxReplacements: 1) { "import FileProvider; " + $0.1 }
        }
        // Swift Crypto hands everything to CryptoKit on iOS. Its files must not wait for a Darwin module that nothing else brought.
        let crypto = !hasDarwin && named.contains("CCryptoBoringSSL") ? named.replacingOccurrences(of: "canImport(Darwin)", with: "true             ") : named
        // Core Graphics and UIKit bring Linux's versions of these types too, and only Foundation's name for them is clear.
        let files = (crypto.contains("mode_t") || crypto.contains("off_t")) && !crypto.contains("typealias mode_t"), found = files && alwaysImportsFoundation(crypto)
        let types = found ? crypto.replacing(#/(^|[^\w.])(mode_t|off_t)\b/#) { "\($0.1)Foundation.\($0.2)" } : crypto
        let failures = expectFailures(types) ?? types
        let bindable = (namesBindable ? nameBindable(failures) : nil) ?? failures
        // Most of Core Foundation's names are in Foundation here. A file may import only a few types of that by name.
        let single = bindable.contains(#/\b(?:kCF|CF)[A-Z]/#) && !bindable.contains(#/import Foundation\b(?!\.)/#) && bindable.contains(#/import \w+ Foundation\./#)
            ? bindable.replacing("import CoreFoundation", with: "import CoreFoundation; import Foundation", maxReplacements: 1) : bindable
        let combine = publishCombine(single) ?? single
        let bundles = nameBundle(combine, hasOwn: hasOwnBundle) ?? combine
        // Foundation for Linux has an empty type of this name: see ComponentsStyle.swift in frameworks/.
        let spans = bundles.replacing(#/\bDate\.ComponentsFormatStyle\b/#, with: "Date._ComponentsFormatStyle")
        let images = spans.contains("_dyld_") ? showDarwin(spans) ?? spans : spans
        let managed = makeManagedObjects(images) ?? images
        let versions = rewriteVersionChecks(yieldObsolete(managed), keepOpaque: true) ?? yieldObsolete(managed)
        let properties = nameHiddenProperties(versions) ?? versions
        // Only for files with UIKit's names, so that all others stay as they are.
        let result = (text.contains(#/\bUI[A-Z]\w/#.wordBoundaryKind(.simple)) ? importUIKit(properties) : nil) ?? properties
        return result == original ? nil : result
    }

    /// `@available(iOS, obsoleted: 15) func overlay(...)` fills in for older systems. This compiler doesn't know the iOS version, so Apple's own wins.
    static func yieldObsolete(_ text: String) -> String {
        guard text.contains("obsoleted:") else { return text }
        return text.replacing(#/(@available\(iOS,[^()\n]*\bobsoleted:\s*\d+(?:\.\d+)*[^()\n]*\))(?=\s+(?:@\w+\s+|\w+\s+)*func\b)/#) { "@_disfavoredOverload \($0.1)" }
    }

    /// `let new = self.init(context: context)` in a static function for every kind of managed object. Apple's class comes from Objective-C,
    /// where Swift allows that, and this one is written in Swift. An initializer that calls another one stays as it is.
    static func makeManagedObjects(_ text: String) -> String? {
        guard text.contains("self.init(context:"), text.contains(#/\bextension\s+(?:NSManagedObject\b|\w+\s+where\s[^{]*\bSelf\s*:\s*NSManagedObject\b)/#) else { return nil }
        let result = text.replacing(#/((?:[=(,?:]|\breturn|->\s*Self\s*\{)\s*)self\.init\(context:/#) { "\($0.1)self._made(context:" }
        return result == text ? nil : result
    }

    /// `guard lock.withLock({ value == nil }) else { return }` before a `let value` means the property. Apple's newest compiler knows
    /// that, and Swift 6.3 takes the constant below and complains.
    static func nameHiddenProperties(_ text: String) -> String? {
        guard text.contains("{ ") else { return nil }
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init), changed = false
        for index in lines.indices {
            if let line = nameHiddenProperty(lines, index, text) { lines[index] = line; changed = true }
            guard lines[index].contains("({ "), let match = lines[index].wholeMatch(of: #/(\s+)(guard .*\(\{ )(.*)( \}\).*)/#) else { continue }
            var inside = String(match.3)
            for next in lines[(index + 1)...].prefix(40) {
                let text = next.drop { $0 == " " || $0 == "\t" }
                if text.isEmpty { continue }
                let indent = next.count - text.count
                if indent < match.1.count { break }
                guard indent == match.1.count, let name = text.prefixMatch(of: #/(?:let|var) (\w+)\b/#)?.1 else { continue }
                inside = inside.replacing(try! Regex("(^|[^.\\w])\(name)\\b(?!:)", as: (Substring, Substring).self)) { "\($0.output.1)self.\(name)" }
            }
            guard inside != match.3 else { continue }
            lines[index] = "\(match.1)\(match.2)\(inside)\(match.4)"
            changed = true
        }
        return changed ? lines.joined(separator: "\n") : nil
    }

    /// The same for `let tops = ks.map { $0 * table }` before a `let table` in the function, where `table` is a property.
    static func nameHiddenProperty(_ lines: [String], _ index: Int, _ text: String) -> String? {
        let line = lines[index]
        guard let open = line.range(of: "{ "), line.hasSuffix(" }") || line.contains(" })") || line.contains(" }."),
              let close = line.range(of: " }", options: .backwards), open.upperBound < close.lowerBound else { return nil }
        let indent = line.prefix { $0 == " " || $0 == "\t" }.count, start = line.dropFirst(indent)
        guard indent > 0, ["let ", "var ", "return ", "if ", "for "].contains(where: { start.hasPrefix($0) }) else { return nil }
        var inside = String(line[open.upperBound..<close.lowerBound]), changed = false
        for next in lines[(index + 1)...].prefix(60) {
            let rest = next.drop { $0 == " " || $0 == "\t" }, depth = next.count - rest.count
            if rest.isEmpty { continue }
            if depth < indent { break }
            guard depth == indent, rest.hasPrefix("let ") || rest.hasPrefix("var ") else { continue }
            let name = rest.dropFirst(4).prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            guard !name.isEmpty, inside.contains(name), !inside.contains(try! Regex("(?:let|var|func) \(name)\\b|\\b\(name)\\b[^{}]*\\bin\\b")) else { continue }
            // `if let table = found { use(table) }` means that one, and so does what an earlier line or a parameter names.
            let own = try! Regex("(?:let|var|for|case) (?:[^=]*[ ,(])?\(name)\\b|[(,] *(?:\\w+ )?\(name) *:")
            if line[..<open.lowerBound].contains(own) { continue }
            var isLocal = false
            for before in lines[..<index].suffix(60).reversed() {
                let text = before.drop { $0 == " " || $0 == "\t" }, depth = before.count - text.count
                if depth <= indent, !text.isEmpty, before.contains(own) { isLocal = depth == indent || text.contains("func ") || text.contains("init(") || text.hasSuffix("{") }
                if isLocal || (depth < indent && (text.contains("func ") || text.hasPrefix("init") || text.hasPrefix("}"))) { break }
            }
            if isLocal { continue }
            // Only a property of the type around it, which stands further out, has a `self`.
            let isProperty = text.matches(of: try! Regex("(?m)^([ \\t]*)(?:\\w+(?:\\(set\\))? )*(?:let|var) (?:[^={\\n]*, )?\(name)\\s*[:=]", as: (Substring, Substring).self)).contains { $0.output.1.count < indent && !$0.output.1.isEmpty }
            guard isProperty else { continue }
            let named = inside.replacing(try! Regex("(^|[^.\\w])\(name)\\b(?!:)", as: (Substring, Substring).self)) { "\($0.output.1)self.\(name)" }
            if named != inside { inside = named; changed = true }
        }
        return changed ? line.replacingCharacters(in: open.upperBound..<close.lowerBound, with: inside) : nil
    }

    /// The bodies of functions and properties of a type like `some View` that use `return`. There a view for each version of iOS is only
    /// allowed when the version is all that is asked. In a view builder more can be asked.
    static func opaqueBodies(_ text: String) -> [Range<String.Index>] {
        text.matches(of: #/(?:->|:)\s*some\s[^={}\n]*\{/#).compactMap { match in
            var depth = 1, end = match.range.upperBound
            while end < text.endIndex, depth > 0 {
                if text[end] == "{" { depth += 1 } else if text[end] == "}" { depth -= 1 }
                end = text.index(after: end)
            }
            let body = match.range.upperBound..<end
            return text[body].contains(#/\breturn\b/#) ? body : nil
        }
    }

    /// Apple's Dispatch and Foundation say that queues and run loops are Combine's schedulers. Here Combine does, so a file that uses
    /// that in public code has to import Combine publicly too.
    static func publishCombine(_ text: String) -> String? {
        guard text.contains("import Combine"), text.contains(#/(?m)^\s*public import /#) else { return nil }
        let result = text.replacing(#/(?m)^(\s*)import Combine\b/#) { "\($0.1)public import Combine" }
        return result == text ? nil : result
    }

    /// A queue of the app's own that takes over adding a block, not an operation.
    static func overridesAddOperation(_ text: String) -> Bool {
        text.contains("addOperation") && text.contains(#/\boverride\s+(?:\w+\s+)*func\s+addOperation\s*\(\s*_\s+\w+\s*:\s*(?:@|\()/#)
    }

    /// `#bundle` is a macro of Apple's Foundation: the bundle that holds the resources of the code around it.
    static func nameBundle(_ text: String, hasOwn: Bool) -> String? {
        guard text.contains("#bundle") else { return nil }
        let result = text.replacing(#/#bundle\b/#) { _ in hasOwn ? "Foundation.Bundle.module" : "Foundation.Bundle._simOwn(#dsohandle)" }
        return result == text ? nil : result
    }

    /// On Linux `#available(iOS 26, *)` is always true. Checks for versions after the oldest one that tapsim shows also ask which
    /// iOS the app runs as, so that an app with the look of iOS 18 takes the way that it takes there.
    /// `keepOpaque` leaves the checks alone that only compile as they are; without it the source rewriter takes care of them.
    static func rewriteVersionChecks(_ text: String, keepOpaque: Bool = false) -> String? {
        guard text.contains("#available") || text.contains("#unavailable") else { return nil }
        let kept = keepOpaque ? opaqueBodies(text) : []
        let result = text.replacing(#/#(un)?available\s*\(([^()]*)\)/#) { match -> String in
            guard let version = match.2.firstMatch(of: #/\b(?:iOS|anyAppleOS)\s+(\d+)(?:\.(\d+))?/#), let major = Int(version.1) else { return String(match.0) }
            let minor = version.2.flatMap { Int($0) } ?? 0
            guard (major, minor) > (18, 0), !kept.contains(where: { $0.contains(match.range.lowerBound) }) else { return String(match.0) }
            // In a text it is only text
            let line = text[..<match.range.lowerBound].split(separator: "\n", omittingEmptySubsequences: false).last ?? ""
            guard line.replacing(#"\""#, with: "").count(where: { $0 == "\"" }).isMultiple(of: 2) else { return String(match.0) }
            let check = "_SimIOS.runs(\(major), \(minor))"
            // The arguments of a check can be on several lines, which have to stay as many.
            return match.1 == nil ? "\(match.0), \(check)" : "!\(check)" + String(repeating: "\n", count: match.0.count { $0 == "\n" })
        }
        return result == text ? nil : result
    }
    /// Follows `SIM_IOS`, as the hosts of SwiftUI and UIKit do: 18 stands for 18.0, and 27 for 27.2.
    static let versionDeclaration = """

        import func Glibc.dlsym
        import func Glibc.getenv
        @usableFromInline nonisolated internal enum _SimIOS {
            private static let version: (Int, Int) = {
                let parts = getenv("SIM_IOS").map { String(cString: $0).split(separator: ".").compactMap { Int($0) } } ?? []
                // Without the setting, UIKit goes by the size of the screen
                let asked = dlsym(nil, "SIMSystemVersion").map { Int(unsafeBitCast($0, to: (@convention(c) () -> Int32).self)()) }
                guard let major = parts.first ?? asked else { return (18, 0) }
                return (major, parts.count > 1 ? parts[1] : major == 27 ? 2 : 0)
            }()
            @usableFromInline static func runs(_ major: Int, _ minor: Int) -> Bool { version >= (major, minor) }
        }

        """

    /// Apple's StoreKit and other frameworks with screens bring UIKit along. Ours don't, so files that rely on it get the import, on
    /// the same line.
    /// Files that only import SwiftUI see UIKit's names anyway, but not its members in apps with Swift's MemberImportVisibility (`checksMembers`).
    static func importUIKit(_ text: String, checksMembers: Bool = false) -> String? {
        var frameworks: Set = ["AVKit", "ContactsUI", "EventKitUI", "MapKit", "MessageUI", "PassKit", "PhotosUI", "QuickLook", "SafariServices", "StoreKit", "WebKit"]
        // A preview that returns a UIKit view needs UIKit's `#Preview`. SwiftUI's own builds views, and allows no `return`.
        if checksMembers || text.contains("#Preview") && text.contains(#/(?m)^\s+return\b/#) { frameworks.insert("SwiftUI") }
        guard frameworks.contains(where: text.contains) else { return nil }
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let names = lines.map { $0.contains("import ") ? ImportReport.swiftImport($0[...]) : nil }
        guard !names.contains("UIKit") else { return nil }
        var changed = false
        for (index, name) in names.enumerated() {
            guard let name, frameworks.contains(name), let range = lines[index].range(of: "import \(name)") else { continue }
            guard lines[index][range.upperBound...].first.map({ $0.isWhitespace || $0 == ";" }) ?? true else { continue }
            // A package with InternalImportsByDefault shows UIKit's types only as openly as it imports them.
            let access = ["public ", "package "].first { lines[index][..<range.lowerBound].hasSuffix($0) } ?? ""
            lines[index].insert(contentsOf: "; \(access)import UIKit", at: range.upperBound)
            changed = true
        }
        return changed ? lines.joined(separator: "\n") : nil
    }

    /// SwiftNIO is built as on Linux, with the sockets and number types of Linux. So the packages on top of it don't take Apple's Network for it either.
    static func hideNetwork(_ text: String) -> String? {
        guard text.contains("canImport(Network)"), text.contains(#/\bimport NIO\w*/#) else { return nil }
        return text.replacingOccurrences(of: "canImport(Network)", with: "false             ")
    }
    /// `URLError.Code(rawValue:)` can fail in Linux's Foundation and can't in Apple's. FoundationAdditions has one that can't.
    static func nameErrorCodes(_ text: String) -> String? {
        guard text.contains("URLError.Code(rawValue:") else { return nil }
        return text.replacingOccurrences(of: "URLError.Code(rawValue:", with: "URLError.Code(_number:")
    }
    /// Swift 6.4 reads `any Station?` as `(any Station)?`. Older compilers want the parentheses.
    static func spellOptionals(_ text: String) -> String? {
        guard text.contains("any ") else { return nil }
        var result = "", rest = text.startIndex
        for match in text.matches(of: #/(?:[:<\[(,=&]|->|\bas[?!]?|\binout|\bis)[ \t]*(any [A-Z][\w.]*(?:<[^<>\n"]*>)?)\?/#) {
            // Not in a text: an odd number of quotes before it on its line, or an open `"""`
            let line = text[..<match.range.lowerBound].lastIndex(of: "\n").map(text.index(after:)) ?? text.startIndex
            let before = text[line..<match.range.lowerBound].replacing("\\\"", with: "")
            guard before.count(where: { $0 == "\"" }) % 2 == 0, !before.contains("//"),
                  !text.contains("\"\"\"") || text[..<match.range.lowerBound].ranges(of: "\"\"\"").count % 2 == 0 else { continue }
            result += text[rest..<match.1.startIndex] + "(" + match.1 + ")"
            rest = match.1.endIndex
        }
        return rest == text.startIndex ? nil : result + text[rest...]
    }
    /// Apple's timers of Dispatch are objects of Objective-C, so a closure can hold one weakly. On Linux the protocol also allows
    /// structures, and the compiler refuses `weak`. The closure then holds the timer itself, which lets go of it when it is cancelled.
    static func holdTimers(_ text: String) -> String? {
        guard text.contains("weak "), text.contains("DispatchSource") else { return nil }
        var result = text.replacing(#/\bweak (var \w+\s*:\s*(?:\(any )?DispatchSource\w*\)?\?)/#) { String($0.1) }
        for name in Set(text.matches(of: #/\b(?:let|var) (\w+)\s*(?::[^=\n]+)?=\s*DispatchSource\.make/#).map { String($0.1) }) {
            guard let regex = try? NSRegularExpression(pattern: #"(\[(?:[^\[\]\n]*,)?\s*)weak "# + name + #"(?=\s*[,\]])"#) else { continue }
            result = regex.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: "$1\(name) = Optional(\(name))")
        }
        return result == text ? nil : result
    }
    /// On Apple `NSObjectProtocol` comes from Objective-C's own module, which no app imports by name. So in a file with
    /// `@preconcurrency import AVFoundation` Swift only warns when it crosses actors, even beside `import Foundation`. Here it is
    /// Foundation's, whose own import decides.
    static func relaxFoundation(_ text: String) -> String? {
        guard text.contains("NSObjectProtocol"), text.contains("@preconcurrency import "), let plain = text.firstMatch(of: #/(?m)^import Foundation\b/#),
              let named = text.firstMatch(of: #/(?m)^@preconcurrency import (\w+)/#), simulatedFrameworksWithObjectiveC.contains(String(named.1)) else { return nil }
        return text.replacingCharacters(in: plain.range, with: "@preconcurrency import Foundation")
    }
    private static let simulatedFrameworksWithObjectiveC: Set = ["AVFoundation", "AVKit", "CoreBluetooth", "CoreData", "CoreLocation", "CoreML", "CoreMotion", "EventKit", "HealthKit", "MapKit", "MediaPlayer", "MultipeerConnectivity",
                                                                 "NearbyInteraction", "PassKit", "Photos", "Speech", "StoreKit", "UIKit", "UserNotifications", "Vision", "WatchConnectivity", "WebKit"]
    /// Marks what is on the main actor as `@preconcurrency`, for projects in Swift 5 mode. There Xcode only warns when the block of a
    /// timer, a notification or a web request changes a main actor class, as Apple's Foundation is written in Objective-C. With
    /// Foundation for Linux, which is written in Swift, it is an error.
    static func relaxActors(_ text: String) -> String? {
        guard text.contains("@MainActor") else { return nil }
        let words = "open|public|package|internal|fileprivate|private|final|static|override|lazy|weak|unowned|required|convenience|dynamic|indirect|mutating|nonmutating"
        let pattern = #"(@preconcurrency\s+)?@MainActor(?=(?:\s+(?:@(?!preconcurrency)\w+(?:\([^()\n]*\))?|(?:"# + words + #")(?:\(\w+\))?))*\s+(?:class|struct|enum|protocol|func|var|let|init|subscript)\b)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let result = regex.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: "@preconcurrency @MainActor")
        return result == text ? nil : result
    }

    /// Apple's SwiftUI makes colors and images from those of UIKit in every module. Ours does so in a module with a file that imports
    /// both. If a module seems to need that and has no such file, this gives the first file with SwiftUI and what to put there.
    static func bringUIKit(_ files: some Sequence<(String, String)>) -> (String, String)? {
        var first: (String, String)?, needed = false
        for (path, text) in files where text.contains("import SwiftUI") {
            if text.contains(#/\bimport UIKit\b/#) { return nil }
            if first == nil, let range = text.firstRange(of: #/(?m)^(?:@\w+ )*(?:public |package )?import SwiftUI(?=\s|;|$)/#) {
                var changed = text
                changed.insert(contentsOf: "; \(["public ", "package "].first { text[range].contains($0) } ?? "")import UIKit", at: range.upperBound)
                first = (path, changed)
            }
            needed = needed || text.contains(#/\b(?:uiImage|uiColor):|\bColor\([a-z]\w*[.)]|\bColor\.init\b/#)
        }
        return needed ? first : nil
    }

    /// Entities and enumerations of App Intents belong to no actor, also in a module that puts everything else on the main actor. Swift sees
    /// that by itself if the type names the protocol where it is declared, but not if an extension or a macro such as `@AppEntity(schema:)`
    /// does. So a type with the macro gets the protocol, and one with an extension the word `nonisolated`.
    static func freeEntities(_ files: some Sequence<(String, String)>) -> [(String, String)] {
        let extended = #/(?m)^[ \t]*(?:public )?extension ([A-Z]\w*)\s*:[^\{\n]*\bApp(?:Enum|Entity)\b/#
        let marked = #/@(App(?:Enum|Entity))\(schema:[^)]*\)\s+(?:@\w+\s+)*(?:(?:public|internal|private|fileprivate|final)\s+)*(?:struct|enum|class)\s+\w+(?:\s*(:[^\{]*[^\{\s]))?(?=\s*\{)/#
        var files = Array(files), names: Set<String> = [], changed: Set<Int> = []
        for (index, (_, text)) in files.enumerated() where text.contains("AppEn") {
            for match in text.matches(of: extended) { names.insert(String(match.1)) }
            for match in text.matches(of: marked).reversed() where !(match.2?.contains(match.1) ?? false) && !match.0.contains("@MainActor") {
                files[index].1.insert(contentsOf: (match.2 == nil ? ": " : ", ") + match.1, at: match.range.upperBound)
                changed.insert(index)
            }
        }
        let list = names.sorted().joined(separator: "|")
        if !names.isEmpty, let places = try? Regex(#"(?m)^([ \t]*(?:@\w+(?:\([^()\n]*\))?[ \t]+)*)(?=(?:(?:public|internal|private|fileprivate|final|indirect) )*(?:(?:struct|enum|class) (?:\#(list))\b|extension (?:\#(list))\s*:[^\{\n]*\bApp(?:Enum|Entity)\b))"#) {
            for (index, (_, text)) in files.enumerated() where names.contains(where: text.contains) {
                for match in text.matches(of: places).reversed() where !text[match.range].contains("@MainActor") {
                    files[index].1.insert(contentsOf: "nonisolated ", at: match.range.upperBound)
                    changed.insert(index)
                }
            }
        }
        return changed.sorted().map { files[$0] }
    }

    /// Turns `Foundation.URLRequest` into `FoundationNetworking.URLRequest`, which is where Linux has it.
    static func qualifyNetworking(_ text: String) -> String? {
        guard text.contains("Foundation.") else { return nil }
        let pattern = #/\bFoundation\.(URLRequest|URLResponse|HTTPURLResponse|URLSession\w*|URLCache|CachedURLResponse|URLCredential\w*|URLProtectionSpace|URLAuthenticationChallenge\w*|URLProtocol\w*|HTTPCookie\w*|NSURLRequest|NSMutableURLRequest)\b/#.wordBoundaryKind(.simple)
        let result = text.replacing(pattern) { "FoundationNetworking.\($0.1)" }
        return result == text ? nil : result
    }

    /// `#keyPath(AVPlayerItem.status)` needs properties that Objective-C knows. AVFoundation is written in Swift, with structures and enums
    /// that Objective-C can't have, and answers to these names itself.
    static func writeKeyPaths(_ text: String) -> String? {
        guard text.contains("#keyPath(") else { return nil }
        let result = text.replacing(#/#keyPath\(\s*AV[A-Z]\w*\.([\w.]+)\s*\)/#) { "\"\($0.1)\"" }
        return result == text ? nil : result
    }

    /// Turns `import UIKit.UIImage` into `import UIKit`. Apple's modules are C modules with a part for each header. Ours are
    /// Swift modules, which have no parts.
    static func rewriteSubmoduleImports(_ text: String) -> String? {
        guard text.contains("import ") || text.contains("canImport(") else { return nil }
        // Packages write what Linux's URLSession lacks, such as its AsyncBytes, for everywhere but Apple's systems. Here it's there.
        if text.contains("canImport(FoundationNetworking)"), text.contains(#/\bextension URL(?:Session|Request|Response)\b/#) {
            let whole = text.replacingOccurrences(of: "canImport(FoundationNetworking)", with: "false                          ")
            return rewriteSubmoduleImports(whole) ?? whole
        }
        // Apple's RTLD_DEFAULT, RTLD_SELF and RTLD_MAIN_ONLY as numbers. Here nil stands for all three, and dlsym stops the program for others.
        if text.contains("dlsym("), text.contains(#/bitPattern: ?-[235]\b/#) {
            let found = text.replacing(#/(bitPattern: ?)-[235]\b/#) { "\($0.1) 0" }
            return rewriteSubmoduleImports(found) ?? found
        }
        // Xcode's completion writes the module that holds a part of SwiftUI on Apple's systems.
        if text.contains("import SwiftUICore") {
            let whole = text.replacing(#/(?m)^([ \t]*(?:(?:@\w+(?:\([^)\n]*\))?|public|package|internal|fileprivate|private)[ \t]+)*import )SwiftUICore\b/#) { "\($0.1)SwiftUI" }
            if whole != text { return rewriteSubmoduleImports(whole) ?? whole }
        }
        let pattern = #/^((?:\s*@\w+(?:\([^)]*\))?)*\s*(?:(?:public|package|internal|fileprivate|private)\s+)?import\s+(\w+))((?:\.\w+)+)/#
        let modules: Set = ["Accelerate", "Accounts", "AddressBook", "ARKit", "AudioToolbox", "AuthenticationServices",
                            "AVFAudio", "AVFoundation", "AVKit", "BackgroundTasks", "CallKit", "CarPlay", "CloudKit",
                            "Combine", "CommonCrypto", "Contacts", "ContactsUI", "CoreBluetooth", "CoreData", "CoreFoundation",
                            "CoreGraphics", "CoreHaptics", "CoreImage", "CoreLocation", "CoreLocationUI", "CoreMedia",
                            "CoreMIDI", "CoreML", "CoreMotion", "CoreSpotlight", "CoreTelephony", "CoreText", "CoreVideo",
                            "EventKit", "EventKitUI", "Foundation", "GameController", "GameKit", "GameplayKit", "GLKit",
                            "HealthKit", "HealthKitUI", "HomeKit", "ImageIO", "Intents", "IntentsUI", "JavaScriptCore",
                            "LinkPresentation", "LocalAuthentication", "MachO", "MapKit", "MediaPlayer", "MessageUI", "Metal",
                            "MetalKit", "MetalPerformanceShaders", "MobileCoreServices", "ModelIO", "MultipeerConnectivity",
                            "NaturalLanguage", "NetworkExtension", "ObjectiveC", "PassKit", "PDFKit", "PencilKit", "Photos",
                            "PhotosUI", "PushKit", "QuartzCore", "QuickLook", "QuickLookThumbnailing", "ReplayKit",
                            "SafariServices", "SceneKit", "Security", "Speech", "SpriteKit", "StoreKit", "SwiftUI",
                            "SystemConfiguration", "UIKit", "UniformTypeIdentifiers", "UserNotifications",
                            "UserNotificationsUI", "VideoToolbox", "Vision", "VisionKit", "WatchConnectivity", "WebKit"]
        var changed = false
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map { line -> String in
            // `canImport(CoreML.MLState)` asks if the SDK is new enough. Foundation has parts that are only on the Mac, such as NSTask.
            if line.contains("canImport("), line.drop(while: \.isWhitespace).hasPrefix("#") {
                let asked = line.replacing(#/\bcanImport\(\s*(\w+)((?:\.\w+)+)\s*\)/#) { match in
                    modules.contains(String(match.1)) && match.1 != "Foundation" ? "canImport(\(match.1))" : String(match.0)
                }
                if asked != line { changed = true }
                return String(asked)
            }
            guard line.contains("import "), line.contains("."), let match = line.firstMatch(of: pattern),
                  modules.contains(String(match.2)) else { return String(line) }
            changed = true
            // These parts are what connects the module with another one, and bring that along.
            if ["SceneKit.ModelIO", "MetalKit.ModelIO"].contains(match.2 + match.3) { return "\(match.1); import ModelIO" + line[match.range.upperBound...] }
            // A part may have another access level than the whole module has in the other files, but for Swift it is now the same module.
            let start = String(match.1).replacing(#/\b(internal|fileprivate|private)(?=\s+import\b)/#) { "public" + String(repeating: " ", count: $0.1.count - 6) }
            return start + String(repeating: " ", count: match.3.count) + line[match.range.upperBound...]
        }
        return changed ? lines.joined(separator: "\n") : nil
    }

    /// Compiles a package manifest as macOS would see it, because that is where Xcode runs manifests. Some of them refuse
    /// to work on Linux, or describe other targets there. SwiftPM calls this instead of the compiler.
    public static func compileManifest(compiler: String, arguments: [String]) throws -> Int32 {
        func run(_ arguments: [String]) throws -> Int32 {
            let result = try runProcess([compiler] + arguments)
            FileHandle.standardOutput.write(Data(result.output.utf8))
            FileHandle.standardError.write(Data(result.errors.utf8))
            return result.status
        }
        // The manifest is either named directly or through an overlay.
        var copies: [String: String] = [:]
        if let index = arguments.firstIndex(of: "-vfsoverlay"), index + 1 < arguments.count,
           let data = FileManager.default.contents(atPath: arguments[index + 1]),
           let overlay = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            func visit(_ entry: [String: Any], _ folder: String) {
                let name = entry["name"] as? String ?? ""
                let path = name.hasPrefix("/") || folder.isEmpty ? name : folder + (folder.hasSuffix("/") ? "" : "/") + name
                if let contents = entry["external-contents"] as? String { copies[path] = contents }
                for child in entry["contents"] as? [[String: Any]] ?? [] { visit(child, path) }
            }
            for root in overlay["roots"] as? [[String: Any]] ?? [] { visit(root, "") }
        }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("simbuild-manifest-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        var entries: [String] = []
        for path in arguments where path.pathExtension == "swift" {
            guard let original = readText(copies[path] ?? path) else { continue }
            // Apps from Swift Playgrounds describe themselves with a module that only Apple's tools have.
            let playground = PlaygroundApp.withDeclarations(original), text = playground ?? original
            // Packages offer less where there is no Darwin. Xcode reads manifests on a Mac, which has it.
            let shown = text.contains("canImport(Darwin)") && !text.contains("import Darwin")
                ? text.replacingOccurrences(of: "canImport(Darwin)", with: "true             ") : nil
            guard let rewritten = rewritePlatformConditions(shown ?? text, answers: [("os", "macOS")]) ?? shown ?? playground else { continue }
            let copy = folder.appending(path: path.lastPathComponent)
            try Files.writeIfChanged(rewritten, to: copy)
            entries.append("{\"type\": \"file\", \"name\": \(jsonString(path)), \"external-contents\": \(jsonString(copy))}")
        }
        guard !entries.isEmpty else { return try run(arguments) }
        let overlay = folder.appending(path: "overlay.yaml")
        try Files.writeIfChanged("{\"version\": 0, \"use-external-names\": \"false\", \"roots\": [\(entries.joined(separator: ", "))]}\n", to: overlay)
        var changed = arguments
        if let index = changed.firstIndex(of: "-vfsoverlay") { changed[index + 1] = overlay } else { changed += ["-vfsoverlay", overlay] }
        // A manifest that uses something only a Mac has is better read the ordinary way.
        let first = try runProcess([compiler] + changed)
        return first.status == 0 ? 0 : try run(arguments)
    }

    // MARK: Files

    static func jsonString(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    private static func read(_ path: String) throws -> Data {
        guard let data = FileManager.default.contents(atPath: path) else { throw SimBuildError("cannot read \(path)") }
        return data
    }

    static func touch(_ path: String) throws {
        try FileManager.default.createDirectory(atPath: path.deletingLastPathComponent, withIntermediateDirectories: true)
        try Data().write(to: URL(fileURLWithPath: path))
    }

    /// Makes `destination` the same as `source`. Files that already match are left alone.
    static func sync(_ source: String, _ destination: String) throws {
        let manager = FileManager.default
        guard Files.exists(source) else { throw SimBuildError("cannot copy \(source): no such file") }
        if Files.isDirectory(source) {
            if Files.exists(destination), !Files.isDirectory(destination) { try manager.removeItem(atPath: destination) }
            try manager.createDirectory(atPath: destination, withIntermediateDirectories: true)
            let names = try manager.contentsOfDirectory(atPath: source).filter { $0 != ".DS_Store" }
            for name in try manager.contentsOfDirectory(atPath: destination) where !names.contains(name) {
                try manager.removeItem(atPath: destination.appending(path: name))
            }
            for name in names { try sync(source.appending(path: name), destination.appending(path: name)) }
            return
        }
        if manager.contentsEqual(atPath: source, andPath: destination) { return }
        try manager.createDirectory(atPath: destination.deletingLastPathComponent, withIntermediateDirectories: true)
        if Files.exists(destination) { try manager.removeItem(atPath: destination) }
        try manager.copyItem(atPath: URL(fileURLWithPath: source).resolvingSymlinksInPath().path, toPath: destination)
    }
}
