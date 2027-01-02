import Foundation
#if canImport(Glibc)
import Glibc
#endif

/// A project's own way to turn a kind of file into something else: the "Build Rules" page of a target in Xcode.
public struct BuildRule: Codable, Sendable {
    /// Patterns such as `*.ci.metal`, or else one of Xcode's file types.
    public var patterns: [String]
    public var fileType: String
    public var script: String
    public var inputs: [String]
    public var outputs: [String]
    /// The flags for the compiler when it gets each output.
    public var flags: [String]

    var name: String { patterns.isEmpty ? fileType : patterns.joined(separator: " ") }

    /// The endings of Xcode's file types that projects write rules for. The others have their ending as the last word.
    private static let endings: [String: [String]] = [
        "sourcecode.yacc": ["y", "ym", "yy", "ypp", "ymm"], "sourcecode.lex": ["l", "lm", "ll", "lpp", "lmm"], "sourcecode.glsl": ["glsl", "vsh", "fsh", "vert", "frag"],
        "sourcecode.cpp.cpp": ["cpp", "cc", "cxx", "c++"], "sourcecode.c.objc": ["m"], "sourcecode.cpp.objcpp": ["mm"], "sourcecode.asm": ["s", "S"],
        "sourcecode.asm.asm": ["asm"], "sourcecode.nasm": ["nasm"], "sourcecode.mig": ["defs"], "text.plist.strings": ["strings"], "text.plist.xml": ["plist"],
    ]

    func matches(_ path: String) -> Bool {
        if patterns.isEmpty { return (Self.endings[fileType] ?? [String(fileType.split(separator: ".").last ?? "")]).contains(path.pathExtension) }
        return patterns.contains { fnmatch($0.contains("/") ? $0 : "*/" + $0, path, 0) == 0 }
    }

    /// What the script finds about its file in its environment. Outputs use the same names.
    static func environment(for path: String) -> [String: String] {
        let name = path.lastPathComponent
        return ["INPUT_FILE_PATH": path, "SCRIPT_INPUT_FILE": path, "INPUT_FILE_DIR": path.deletingLastPathComponent, "INPUT_FILE_NAME": name,
                "INPUT_FILE_BASE": name.deletingPathExtension, "INPUT_FILE_SUFFIX": path.pathExtension.isEmpty ? "" : "." + path.pathExtension,
                "INPUT_FILE_REGION_PATH_COMPONENT": ""]
    }

    func outputs(for path: String, _ settings: SettingsScope) -> [String] {
        let known = Self.environment(for: path), root = settings.string("SRCROOT")
        return outputs.map { output in
            var output = output
            for (name, value) in known { output = output.replacingOccurrences(of: "$(\(name))", with: value).replacingOccurrences(of: "${\(name)}", with: value) }
            return standardize(absolute(settings.expand(output), relativeTo: root))
        }
    }
}

/// `xcrun metal` and `xcrun metallib`, with which projects compile kernels for Core Image as Apple's documentation shows.
/// The first only notes the shaders and their options in its `.air` file, because all shaders of a library are compiled in one go.
enum MetalTools {
    private struct Shaders: Codable { var sources: [String], options: [String] }

    /// Scripts that give the tool's place on a Mac find the one in PATH instead.
    static func findable(_ script: String) -> String { script.replacingOccurrences(of: "/usr/bin/xcrun", with: "xcrun") }

    /// The command that compiles the library, or nil when nothing is left to do.
    static func command(_ words: [String], compiler: [String], directory: String) throws -> [String]? {
        var words = words[...]
        while let first = words.first, first.hasPrefix("-") {
            words.removeFirst()
            if ["sdk", "toolchain"].contains(first.drop { $0 == "-" }) { words = words.dropFirst() }
        }
        guard let name = words.popFirst() else { throw SimBuildError("xcrun needs the name of a tool") }
        guard ["metal", "metallib"].contains(name) else { throw SimBuildError("xcrun \(name) is not available on Linux") }
        var files: [String] = [], options: [String] = [], output = name == "metal" ? "default.air" : "default.metallib", compilesOnly = false
        while let word = words.popFirst() {
            switch word {
            case "-o": output = words.popFirst() ?? output
            case "-c": compilesOnly = true
            case "-I", "-D": if let value = words.popFirst() { options += [word, word == "-I" ? absolute(value, relativeTo: directory) : value] }
            case "-fcikernel": options.append(word)
            case "-target", "-isysroot", "-MF", "-MT", "-x", "-include", "-isystem", "-iframework", "-F", "-serialize-diagnostics": words = words.dropFirst()
            case _ where word.hasPrefix("-I"): options += ["-I", absolute(String(word.dropFirst(2)), relativeTo: directory)]
            case _ where word.hasPrefix("-D"): options += ["-D", String(word.dropFirst(2))]
            case _ where word.hasPrefix("-"): break
            default:
                let path = absolute(word, relativeTo: directory)
                // Apple's own example passes the list of header folders without an -I.
                if Files.isDirectory(path) { options += ["-I", path] } else { files.append(path) }
            }
        }
        output = absolute(output, relativeTo: directory)
        guard !files.isEmpty else { throw SimBuildError("\(name) got no files") }
        var shaders = Shaders(sources: files, options: options)
        if name == "metallib" {
            shaders = Shaders(sources: [], options: options)
            for file in files {
                guard let data = FileManager.default.contents(atPath: file), let part = try? JSONDecoder().decode(Shaders.self, from: data) else {
                    throw SimBuildError("\(file) was not made by this build, and compiled shaders from a Mac can't be used here")
                }
                shaders.sources += part.sources
                shaders.options += part.options
            }
        } else if let missing = files.first(where: { !Files.exists($0) }) {
            throw SimBuildError("\(missing) is missing")
        } else if compilesOnly || output.pathExtension == "air" {
            try Files.writeIfChanged(jsonText(shaders) + "\n", to: output)
            return nil
        }
        guard !compiler.isEmpty else { throw SimBuildError("the toolchain file names no \"metalCompiler\"") }
        return compiler + shaders.options + ["-o", output] + shaders.sources
    }
}
