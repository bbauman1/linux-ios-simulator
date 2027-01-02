import Foundation

/// A library that is only given out compiled, in an `.xcframework`. The part for Intel simulators can be converted when it is a
/// static library of C, C++ without its standard library, or Rust.
struct BinaryLibrary {
    /// The static library to convert.
    var archive: String
    /// Folder with its headers, and the module map in it.
    var headers: String?
    var moduleMap: String?
    /// Folder that holds it, when it is a framework.
    var frameworkFolder: String?

    /// Finds the part for Intel simulators. Throws an error that says why there is nothing to convert.
    static func find(in path: String) throws -> BinaryLibrary {
        guard path.pathExtension == "xcframework" else { throw SimBuildError("it is not an .xcframework") }
        guard let data = FileManager.default.contents(atPath: path.appending(path: "Info.plist")),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let parts = info["AvailableLibraries"] as? [[String: Any]] else { throw SimBuildError("its Info.plist cannot be read") }
        guard let part = parts.first(where: {
            $0["SupportedPlatform"] as? String == "ios" && $0["SupportedPlatformVariant"] as? String == "simulator"
                && ($0["SupportedArchitectures"] as? [String] ?? []).contains("x86_64")
        }), let identifier = part["LibraryIdentifier"] as? String, let name = part["LibraryPath"] as? String else {
            throw SimBuildError("it has no part for Intel simulators")
        }
        let folder = path.appending(path: identifier), library = folder.appending(path: name)
        guard library.pathExtension == "framework" else {
            guard library.pathExtension == "a" else { throw SimBuildError("it is a dynamic library") }
            let headers = (part["HeadersPath"] as? String).map { folder.appending(path: $0) }
            return BinaryLibrary(archive: library, headers: headers, moduleMap: headers.flatMap(moduleMap))
        }
        let map = library.appending(path: "Modules/module.modulemap")
        return BinaryLibrary(archive: library.appending(path: name.lastPathComponent.deletingPathExtension),
                             moduleMap: Files.exists(map) ? map : nil, frameworkFolder: folder)
    }

    /// Xcode finds a module map in the headers' folder, and in the folders directly inside it.
    private static func moduleMap(in headers: String) -> String? {
        let folders = ((try? FileManager.default.contentsOfDirectory(atPath: headers)) ?? []).sorted().map { headers.appending(path: $0) }
        return ([headers] + folders).map { $0.appending(path: "module.modulemap") }.first(where: Files.exists)
    }

    /// Flags with which clang and Swift's importer find its module.
    var clangFlags: [String] {
        if let frameworkFolder { return ["-F" + frameworkFolder] }
        return (headers.map { ["-I" + $0] } ?? []) + (moduleMap.map { ["-fmodule-map-file=" + $0] } ?? [])
    }

    /// Reads enough of the library to say whether `convert` can work.
    func check() throws {
        for (name, bytes) in try Self.members(of: archive) {
            if let obstacle = try AppleObject(name: name, bytes: bytes).obstacle { throw SimBuildError(obstacle) }
        }
    }

    /// Whether it was compiled for Apple's C++ library. Linux's is another one, so it links, but stops the app as soon as it uses a
    /// string or a file. Its public source is better, if there is one.
    func needsAppleCxx() throws -> Bool {
        try Self.members(of: archive).contains { try AppleObject(name: $0.name, bytes: $0.bytes).neededNames.contains { $0.contains("NSt3__1") } }
    }

    // MARK: Conversion

    /// Writes a static library for Linux. `support` is the C file with the system functions that work differently here.
    static func convert(_ archive: String, to output: String, support: String, clang: String, archiver: String) throws {
        let folder = output + ".objects"
        try? FileManager.default.removeItem(atPath: folder)
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(atPath: folder) }

        let supportObject = folder.appending(path: "support.o")
        try run([clang, "-std=gnu17", "-O2", "-fPIC", "-c", support, "-o", supportObject])
        let adapted = Set(try run([clang, "-std=gnu17", "-E", "-P", support]).components(separatedBy: CharacterSet.alphanumerics.union(["_"]).inverted)
            .filter { $0.hasPrefix("apple_") }.map { String($0.dropFirst(6)) })

        let objects = try members(of: archive).map { try AppleObject(name: $0.name, bytes: $0.bytes) }
        for object in objects { if let obstacle = object.obstacle { throw SimBuildError("\(archive.lastPathComponent) cannot run on Linux: \(obstacle)") } }
        let defined = Set(objects.flatMap(\.definedNames))
        let needed = Set(objects.flatMap(\.neededNames)).subtracting(defined)
        func linuxName(_ name: String) -> String { !defined.contains(name) && adapted.contains(name) ? "apple_" + name : name }

        // Objects are set up before the app starts. One that needs Apple's C++ library for that would end the app, used or not.
        let setsItselfUp = !needed.contains { $0.contains("St3__1") }
        var files = [supportObject]
        for (index, object) in objects.enumerated() {
            let file = folder.appending(path: "\(index).o")
            try Data(object.elf(rename: linuxName, setsItselfUp: setsItselfUp)).write(to: URL(fileURLWithPath: file))
            files.append(file)
        }

        // Linux often has a function of the same name that takes other numbers or structures, so only those on a list are used directly.
        let same = Set((readText(support.deletingLastPathComponent.appending(path: "same-on-linux.txt")) ?? "")
            .split(separator: "\n").filter { !$0.hasPrefix("#") }.flatMap { $0.split(separator: " ") }.map(String.init))
        // What neither Linux's C library nor the support code has. The app may still define it. If not, using it stops the app and
        // says why; most libraries bring along much that they never call. Another library may define it too, so the linker gets these
        // last. Only for names that Linux uses for something else the stand-in stays here, before the system's function.
        let missing = needed.filter { !adapted.contains($0) && !same.contains($0) }.sorted()
        let plain = missing.filter { $0.allSatisfy { $0 == "_" || $0.isASCII && ($0.isLetter || $0.isNumber) } }
        let system = dlopen(nil, RTLD_NOW)
        func standIns(_ names: [String], _ file: String) throws -> [String] {
            guard !names.isEmpty else { return [] }
            let code = "#include <stdio.h>\n#include <stdlib.h>\n" + names.map { name in
                "__attribute__((weak, visibility(\"hidden\"))) void stop_\(name)(void) __asm__(\"\(name)\");\nvoid stop_\(name)(void) { "
                    + "fputs(\"\(archive.lastPathComponent) called \(name), which tapsim doesn't have for compiled libraries.\\n\", stderr); abort(); }\n"
            }.joined()
            let source = folder.appending(path: file + ".c"), object = folder.appending(path: file + ".o")
            try Data(code.utf8).write(to: URL(fileURLWithPath: source))
            try run([clang, "-O1", "-fPIC", "-c", source, "-o", object])
            return [object]
        }
        files += try standIns(plain.filter { dlsym(system, $0) != nil }, "other")
        let last = missingLibrary(for: output)
        try? FileManager.default.removeItem(atPath: last)
        try run([archiver, "rcs", last] + standIns(plain.filter { dlsym(system, $0) == nil }, "missing"))
        let list = folder.appending(path: "files.rsp")
        try Data(files.map { "\"\($0)\"" }.joined(separator: "\n").utf8).write(to: URL(fileURLWithPath: list))
        let result = output + ".new"
        try? FileManager.default.removeItem(atPath: result)
        try run([archiver, "rcs", result, "@" + list])
        guard rename(result, output) == 0 else { throw SimBuildError("cannot write \(output)") }
        if !missing.isEmpty { print("note: \(archive.lastPathComponent) can use \(missing.count) system functions that stop the app here: "
                                    + missing.joined(separator: ", ")) }
    }

    /// The stand-ins for what a converted library misses.
    static func missingLibrary(for archive: String) -> String { archive.deletingPathExtension + ".missing.a" }

    @discardableResult
    private static func run(_ command: [String]) throws -> String {
        let result = try runProcess(command)
        guard result.status == 0 else { throw SimBuildError("\(command[0].lastPathComponent) failed: \(result.errors)") }
        return result.output
    }

    // MARK: Reading

    /// The object files in a static library, or the one file if it is an object itself.
    static func members(of path: String) throws -> [(name: String, bytes: [UInt8])] {
        guard let file = FileManager.default.contents(atPath: path) else { throw SimBuildError("cannot read \(path)") }
        var library = file[...]
        func big(_ start: Int, _ length: Int) -> Int { file[start..<start + length].reduce(0) { $0 << 8 | Int($1) } }
        if file.count > 8, [0xcafe_babe, 0xcafe_babf].contains(big(0, 4)) {
            let long = big(0, 4) == 0xcafe_babf, size = long ? 32 : 20, count = big(4, 4)
            guard file.count >= 8 + size * count, let entry = (0..<count).map({ 8 + size * $0 }).first(where: { big($0, 4) == 0x0100_0007 }) else {
                throw SimBuildError("\(path.lastPathComponent) has no part for Intel processors")
            }
            let start = big(entry + 8, long ? 8 : 4), length = big(entry + (long ? 16 : 12), long ? 8 : 4)
            guard start + length <= file.count else { throw SimBuildError("\(path.lastPathComponent) is damaged") }
            library = file[start..<start + length]
        }
        guard library.starts(with: Data("!<arch>\n".utf8)) else {
            // File type 1 is an object; 6 is a dynamic library.
            guard library.count > 16, library.starts(with: [0xcf, 0xfa, 0xed, 0xfe]) else { throw SimBuildError("\(path.lastPathComponent) is not a library") }
            guard library[library.startIndex + 12] == 1 else { throw SimBuildError("it is a dynamic library") }
            return [(path.lastPathComponent, Array(library))]
        }
        var result: [(String, [UInt8])] = []
        var start = library.startIndex + 8
        while start + 60 <= library.endIndex {
            func field(_ offset: Int, _ length: Int) -> String {
                String(decoding: library[start + offset..<start + offset + length], as: UTF8.self).trimmingCharacters(in: .whitespaces)
            }
            var name = field(0, 16), body = start + 60
            guard let size = Int(field(48, 10)), size >= 0, body + size <= library.endIndex else { throw SimBuildError("\(path.lastPathComponent) is damaged") }
            let end = body + size
            if name.hasPrefix("#1/"), let length = Int(name.dropFirst(3)), length <= size {
                name = String(decoding: library[body..<body + length].prefix { $0 != 0 }, as: UTF8.self)
                body += length
            }
            let isObject = library[body..<end].starts(with: [0xcf, 0xfa, 0xed, 0xfe])
            if library[body..<end].starts(with: [0x42, 0x43]) || library[body..<end].starts(with: [0xde, 0xc0, 0x17, 0x0b]) {
                throw SimBuildError("it holds code for Apple's linker to compile, not machine code")
            }
            if isObject { result.append((name, Array(library[body..<end]))) }
            start = end + size % 2
        }
        return result
    }
}
