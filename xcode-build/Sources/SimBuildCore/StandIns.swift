import Foundation

/// Sources that take the place of a library which only exists as a finished xcframework for Apple's machines.
///
/// Such a framework says what it offers: Swift code in a `.swiftinterface` file, Objective-C code in its headers. From these come
/// sources with the same names. What they do is as little as possible: functions that can fail do, others return nothing or
/// something empty, and where that isn't possible the app stops with a message that names the library.
public struct StandIn {
    /// The modules that the sources in a folder ask for
    static func imports(in folder: String) -> [String] {
        var names: Set<String> = []
        for path in Files.walk(folder) where ["h", "m", "swift"].contains(path.pathExtension) {
            for line in (readText(folder.appending(path: path)) ?? "").split(separator: "\n") where line.contains("import") || line.contains("#include") {
                if let name = ImportReport.swiftImport(line) ?? ImportReport.clangImport(line) { names.insert(name) }
            }
        }
        return names.sorted()
    }

    public let module: String
    /// The text of each file by its name, and the headers to copy
    public var files: [String: String] = [:]
    public var headers: String?
    private var headerPlace = "include"
    public var hasSwift = false
    private var needsKernel = false
    /// The Objective-C classes in the headers, each with the class it builds on
    private var superclasses: [String: String] = [:]
    private var demands = HeaderDemands()
    /// Swift for the methods in the headers that take Metal's objects
    private var metal: [String] = []
    /// C definitions of the enums that Swift declares for Objective-C, by name
    private var swiftEnums: [String: String] = [:]

    /// The module's name alone
    static func module(ofXcframework path: String) -> String? {
        guard let slice = slice(of: path) else { return nil }
        let framework = (try? FileManager.default.contentsOfDirectory(atPath: slice))?.first { $0.hasSuffix(".framework") }
        return framework?.deletingPathExtension ?? readText(slice.appending(path: "Headers/module.modulemap")).flatMap { moduleName(inMap: $0) }
    }

    /// Whether its headers import those of a module
    static func headers(ofXcframework path: String, name module: String) -> Bool {
        guard let slice = slice(of: path) else { return false }
        let framework = (try? FileManager.default.contentsOfDirectory(atPath: slice))?.first { $0.hasSuffix(".framework") }
        return Files.allFiles(slice.appending(path: (framework.map { $0 + "/" } ?? "") + "Headers")).contains { $0.hasSuffix(".h") && readText($0)?.contains("<\(module)/") == true }
    }

    /// Nil when the framework has nothing that says what is in it.
    public init?(xcframework: String) {
        guard let slice = Self.slice(of: xcframework) else { return nil }
        let list = (try? FileManager.default.contentsOfDirectory(atPath: slice)) ?? []
        guard let framework = list.first(where: { $0.hasSuffix(".framework") }) else {
            // A static library with a folder of headers
            let folder = slice.appending(path: "Headers")
            guard let map = readText(folder.appending(path: "module.modulemap")), let name = Self.moduleName(inMap: map) else { return nil }
            module = name; headers = folder
            files["include/module.modulemap"] = map
            addObjectiveC(from: folder, importing: Files.walk(folder, skip: { _ in false }).filter { $0.hasSuffix(".h") }.map { "\"\($0)\"" })
            return
        }
        let root = slice.appending(path: framework)
        module = framework.deletingPathExtension
        let interfaces = root.appending(path: "Modules/\(module).swiftmodule")
        let interface = ((try? FileManager.default.contentsOfDirectory(atPath: interfaces)) ?? [])
            .filter { $0.hasSuffix(".swiftinterface") && !$0.hasSuffix(".private.swiftinterface") && !$0.hasSuffix(".package.swiftinterface") }
            .sorted { ($0.hasPrefix("x86_64") ? 0 : 1, $0) < ($1.hasPrefix("x86_64") ? 0 : 1, $1) }.first
        let folder = root.appending(path: "Headers"), map = readText(root.appending(path: "Modules/module.modulemap"))
        // The header that Swift writes is for Objective-C code and is written again.
        let own = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).filter { $0.hasSuffix(".h") && $0 != "\(module)-Swift.h" }.sorted()
        if !own.isEmpty, own != ["\(module)-umbrella.h"], let map {
            headers = folder; headerPlace = "include/\(module)"
            // Headers for other systems, which the framework leaves out. FFmpeg has some for Windows.
            let without = own.filter { map.contains("exclude header \"\($0)\"") }
            let umbrella = own.first { (map.contains("\"\($0)\"") || map.contains("/\($0)\"")) && !without.contains($0) } ?? own.first { $0 == module + ".h" }
            files["include/module.modulemap"] = "module \(module) {\n" + (umbrella.map { "  umbrella header \"\(module)/\($0)\"" } ?? "  umbrella \"\(module)\"")
                + without.map { "\n  exclude header \"\(module)/\($0)\"" }.joined() + "\n  export *\n  module * { export * }\n}\n"
            addObjectiveC(from: folder, importing: (umbrella.map { [$0] } ?? own.filter { !without.contains($0) }).map { "<\(module)/\($0)>" })
        }
        // C headers without a module, which only C code includes, as <Kit/Kit.h>
        if !own.isEmpty, map == nil, interface == nil {
            headers = folder; headerPlace = "include/\(module)"
            files["include/module.modulemap"] = "module \(module) {\n}\n"
            let isCxx = #/(?m)^\s*(?:namespace\s|template\s*<|#\s*include\s*<(?:string|vector|memory|utility)>)/#
            addObjectiveC(from: folder, importing: own.filter { !(readText(folder.appending(path: $0)) ?? "").contains(isCxx) }.map { "<\(module)/\($0)>" })
        }
        if let interface, let text = readText(interfaces.appending(path: interface)) {
            files[module + ".swift"] = SwiftInterface.sources(from: text, module: module, hasHeaders: headers != nil, superclasses: superclasses, demands: demands, extra: metal)
            swiftEnums = ForwardEnums.definitions(from: text, module: module)
            hasSwift = true
            // A package target with only Swift in it has no module of C headers, but the library's Swift half shows them.
            if headers != nil, !files.keys.contains(where: { $0.hasSuffix(".m") }) { files["\(module)-empty.m"] = "" }
        }
        if files.isEmpty { return nil }
    }

    /// For a package whose source is there, but works only with Apple's kernel: the same from the headers that it shows.
    init?(module: String, publicHeaders folder: String) {
        self.module = module; headers = folder; needsKernel = true
        files["include/\(module)-Kernel.h"] = Self.kernelNames
        addObjectiveC(from: folder, importing: Files.walk(folder, skip: { _ in false }).filter { $0.hasSuffix(".h") && readable(folder.appending(path: $0)) }.map { "\"\($0)\"" })
        if files.count == 1 { files["\(module)-empty.m"] = "" }
    }
    /// Whether a header, and those beside it that it includes, can be read without what only Apple's kernel and linker have.
    private func readable(_ header: String, seen: Set<String> = []) -> Bool {
        guard needsKernel, let text = readText(header) else { return true }
        return text.matches(of: #/(?m)^\s*#\s*(?:include|import)\s*[<"]([^>"\n]+)[>"]/#).allSatisfy { found in
            let name = String(found.1), beside = header.deletingLastPathComponent.appending(path: name)
            if name.hasPrefix("mach-o/"), name != "mach-o/dyld.h", name != "mach-o/dyld_images.h" { return false }
            if name.hasPrefix("SystemConfiguration/") || name == "sys/sysctl.h" { return false }
            return seen.contains(name) || !Files.exists(beside) || readable(beside, seen: seen.union([name]))
        }
    }
    /// A header's text as it is copied
    /// Facebook's headers ask for a mark, such as `extern char FBLinkable_ ## NAME;`, that keeps Apple's linker from leaving a category out.
    /// The mark is in the finished library, which isn't here.
    static func withWeakMarks(_ header: String) -> String {
        header.replacing(#/\bextern\s+char\s+(\w+\s*##\s*\w+)\s*;/#) { "extern char __attribute__((weak)) \($0.1);" }
    }
    private func adapted(_ original: String) -> String {
        let text = Self.withWeakMarks(MetalNames.removed(from: original))
        guard needsKernel else { return text }
        // Threads are numbers on Linux, and can't be nil.
        return text.replacing(#/\bpthread_t\s+(?:_Nonnull|_Nullable)\b/#, with: "pthread_t")
            .replacing(#/(?m)^\s*#\s*(?:include|import)\s*<(?:(?:mach|CoreFoundation)/[^>\n]+|sys/syslimits\.h|dlfcn\.h)>/#, with: "#include \"\(module)-Kernel.h\"")
            // Linux has it only for code that asks for GNU's names.
            .replacing(#/\bDl_info\b/#, with: "struct SIMDlInfo")
    }
    /// The names of Mach's threads and ports, for functions that nobody calls
    private static let kernelNames = """
        #pragma once
        #include <limits.h>
        #include <stdbool.h>
        #include <stdint.h>
        #include <sys/types.h>
        #include <sys/ucontext.h>
        #ifdef __OBJC__
        #import <Foundation/Foundation.h>
        #endif
        #ifndef SIM_DL_INFO
        #define SIM_DL_INFO
        struct SIMDlInfo { const char *dli_fname; void *dli_fbase; const char *dli_sname; void *dli_saddr; };
        #endif
        typedef int kern_return_t;
        typedef unsigned int mach_port_t, task_t, thread_t, thread_act_t, natural_t, mach_msg_type_number_t;
        typedef natural_t *thread_state_t;
        typedef thread_act_t *thread_act_array_t;
        typedef int thread_state_flavor_t, exception_type_t, cpu_type_t, cpu_subtype_t;
        #ifndef CF_ENUM
        #define CF_ENUM(...) NS_ENUM(__VA_ARGS__)
        #endif
        #ifndef CF_OPTIONS
        #define CF_OPTIONS(...) NS_OPTIONS(__VA_ARGS__)
        #endif
        #ifndef _STRUCT_MCONTEXT
        #define _STRUCT_MCONTEXT mcontext_t
        #define _STRUCT_MCONTEXT64 mcontext_t
        #endif

        """

    static func slice(of xcframework: String) -> String? {
        let slices = ((try? FileManager.default.contentsOfDirectory(atPath: xcframework)) ?? []).filter { $0.hasPrefix("ios-") && !$0.contains("maccatalyst") }.sorted()
        return (slices.first { $0.hasSuffix("simulator") } ?? slices.first).map { xcframework.appending(path: $0) }
    }
    /// The module that an xcframework brings
    static func module(of xcframework: String) -> String? {
        guard let slice = slice(of: xcframework) else { return nil }
        let list = (try? FileManager.default.contentsOfDirectory(atPath: slice)) ?? []
        return list.first { $0.hasSuffix(".framework") }?.deletingPathExtension ?? readText(slice.appending(path: "Headers/module.modulemap")).flatMap(moduleName)
    }
    /// What the headers ask for with `__has_include`. The library can do without it, and it may be another form of it.
    var modulesAskedFor: Set<String> {
        guard let headers else { return [] }
        var names: Set<String> = []
        for path in Files.walk(headers) where path.pathExtension == "h" {
            for part in (readText(headers.appending(path: path)) ?? "").components(separatedBy: "__has_include(<").dropFirst() {
                names.insert(String(part.prefix { $0 != "/" && $0 != ">" }))
            }
        }
        return names
    }
    static func moduleName(inMap map: String) -> String? {
        let words = map.split { $0.isWhitespace || $0 == "{" }
        return words.firstIndex(of: "module").flatMap { $0 + 1 < words.count ? String(words[$0 + 1]) : nil }
    }

    /// Classes whose methods do nothing (see `HeaderMethods`), constants, and functions that do nothing
    private mutating func addObjectiveC(from folder: String, importing: [String]) {
        var classes: [String] = [], constants: [String] = [], others: [String: String] = [:], all = "", methods = HeaderMethods()
        for file in Files.walk(folder, skip: { _ in false }) where ["h", "hh", "hpp"].contains(file.pathExtension) && !file.hasSuffix("-Swift.h") {
            let text = readText(folder.appending(path: file)) ?? "", plain = adapted(text), found = Self.objectiveC(in: plain)
            metal += MetalNames.functions(in: text); all += text + "\n"; methods.read(Self.withoutNameMacros(plain))
            classes += found.classes; constants += found.constants
            others.merge(Self.definitions(in: MetalNames.removed(from: text))) { a, _ in a }
            superclasses.merge(found.superclasses) { a, _ in a }
        }
        demands = HeaderDemands(in: all, superclasses: &superclasses)
        guard !classes.isEmpty || !constants.isEmpty || !others.isEmpty else { return }
        for name in constants { others[name] = nil }
        others = Self.withTexts(others, in: all)
        files["\(module)-ObjC.m"] = "#import <Foundation/Foundation.h>\n" + importing.map { "#import \($0)\n" }.joined()
            + "#pragma clang diagnostic ignored \"-Weverything\"\n"
            + Self.texts(named: constants, in: all)
            // Some classes say that init can't be called.
            + "@interface NSObject (StandIn\(module))\n- (id)_standInInit;\n@end\n@implementation NSObject (StandIn\(module))\n- (id)_standInInit { return [self init]; }\n@end\n"
            + Set(classes).sorted().map { "@implementation \($0)\n\(methods.body(of: $0))@end\n" }.joined() + methods.categories(of: Set(classes))
            + others.sorted { $0.key < $1.key }.map { $0.value + "\n" }.joined()
    }
    static func objectiveC(in header: String) -> (classes: [String], constants: [String], superclasses: [String: String]) {
        var classes: [String] = [], constants: [String] = [], superclasses: [String: String] = [:]
        for line in header.split(separator: "\n") {
            var text = line.trimmingCharacters(in: .whitespaces)
            // `@interface WEBRTC_TYPE (Name) : WEBRTC_TYPE(Super)` names classes through a macro. A category has no superclass.
            if text.contains(#/@interface\s+[A-Z][A-Z0-9_]*\s*\(\w+\)\s*:/#) { text = text.replacing(#/\b[A-Z][A-Z0-9_]*\s*\((\w+)\)/#) { $0.1 } }
            if let start = text.range(of: "@interface ") {
                let rest = text[start.upperBound...], name = rest.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
                // `@interface Name (Category)` adds to a class that is written elsewhere.
                if !rest.dropFirst(name.count).drop(while: { $0 == " " }).hasPrefix("(") { classes.append(String(name)) }
                let after = rest.dropFirst(name.count).drop { $0 == " " }
                if after.first == ":" { superclasses[String(name)] = String(after.dropFirst().drop { $0 == " " }.prefix { $0.isLetter || $0.isNumber || $0 == "_" }) }
            } else if text.hasSuffix(";"), text.contains("NSString"), !text.contains("("),
                      text.prefixMatch(of: #/(extern|[A-Z][A-Z0-9_]*(EXTERN|EXPORT))\s/#) != nil {
                let name = text.dropLast().reversed().prefix { $0.isLetter || $0.isNumber || $0 == "_" }
                constants.append(String(name.reversed()))
            }
        }
        return (classes, constants, superclasses)
    }
    /// A header without comments and without what it has only under a condition
    private static func plain(_ header: String) -> String {
        var text = "", conditions: [Bool] = [], isFirst = true   // True for a guard around the whole header
        for line in header.replacing(#/\/\*(?s:.*?)\*\//#, with: "").replacing(#/\/\/[^\n]*/#, with: "").split(separator: "\n") {
            let word = line.drop { $0 == " " || $0 == "\t" }
            if word.hasPrefix("#") {
                let name = word.dropFirst().drop { $0 == " " }
                if name.hasPrefix("if") { conditions.append(isFirst && name.hasPrefix("ifndef")) } else if name.hasPrefix("endif") { _ = conditions.popLast() }
                isFirst = false
            } else if conditions.allSatisfy({ $0 }) { text += line + "\n" }
        }
        return text
    }

    /// `@interface KIT_TYPE (Server) : KIT_TYPE(Base)` names classes through a macro. This writes the names themselves, everywhere.
    static func withoutNameMacros(_ header: String) -> String {
        let macros = Set(header.matches(of: #/@interface\s+([A-Z][A-Z0-9_]*)\s*\(\s*\w+\s*\)\s*:/#).map { String($0.1) })
        return macros.isEmpty ? header : header.replacing(#/\b([A-Z][A-Z0-9_]*)\s*\(\s*(\w+)\s*\)/#) { macros.contains(String($0.1)) ? String($0.2) : String($0.0) }
    }

    /// C functions that give back zero, and constants that are zero, by name
    static func definitions(in header: String) -> [String: String] {
        let text = plain(header)
        var found: [String: String] = [:]
        let start = #/(?m)^[ \t]*(?:extern|[A-Z][A-Z0-9_]*(?:EXTERN|EXPORT))\s+/#, macro = #/\b[A-Z][A-Z0-9_]*\s*\((\w+)\)/#
        for match in text.matches(of: start) {
            let statement = text[match.range.upperBound...].prefix { !";{}@#\"".contains($0) }
            guard text[statement.endIndex...].hasPrefix(";") else { continue }
            // NS_SWIFT_NAME(Name) after a declaration is what Swift calls it, and not a part of it.
            let plain = String(statement).replacing(#/\b(?:NS|CF)_SWIFT_NAME\s*\((?:[^()]|\([^()]*\))*\)/#) { _ in "" }
                .replacing(macro) { $0.1 }  // KIT_TYPE(Name)
            if let function = plain.prefixMatch(of: #/([\w\s*<>,]*[\s*>])(\w+)\s*\(((?:[^()]|\([^()]*\))*)\)/#) {
                let result = function.1.split { $0.isWhitespace }.joined(separator: " ")
                guard !result.contains("typedef"), !function.3.contains("va_list") else { continue }
                found[String(function.2)] = "\(result) \(function.2)(\(function.3)) {\(result == "void" ? "" : " return (\(result)){0}; ")}"
            } else if !plain.contains("("), !plain.contains("["), plain.contains(#/\bconst\b/#),
                      let name = plain.firstMatch(of: #/(\w+)\s*$/#) {
                found[String(name.1)] = plain.split { $0.isWhitespace }.joined(separator: " ") + " = {0};"
            }
        }
        return found
    }

    /// Texts that a library has under a name. Some headers leave out `const`, and then the definition has to as well.
    static func texts(named names: [String], in headers: String) -> String {
        Set(names).sorted().map { name in
            let isVariable = headers.contains(try! Regex("NSString\\s*\\*\\s*\(name)\\s*;"))
            return "NSString *\(isVariable ? "" : "const ")\(name) = @\"\(name)\";\n"
        }.joined()
    }
    /// Constants that are texts, such as the names of notifications, say their own name. Nothing would mean every notification to an observer.
    static func withTexts(_ definitions: [String: String], in headers: String) -> [String: String] {
        let named = headers.matches(of: #/typedef\s+NSString\s*\*\s*(?:const\s+)?(\w+)/#).map { String($0.1) }
        let texts = Set(named + ["NSNotificationName", "NSErrorDomain", "NSErrorUserInfoKey", "NSExceptionName", "NSRunLoopMode", "NSString"])
        return definitions.reduce(into: [:]) { result, item in
            let words = item.value.split { !$0.isLetter && !$0.isNumber && $0 != "_" }.map(String.init)
            let isText = item.value.hasSuffix(" = {0};") && words.first { !["const", "nonnull", "_Nonnull", "nullable", "_Nullable"].contains($0) }.map(texts.contains) == true
            result[item.key] = isText ? item.value.dropLast("{0};".count) + "@\"\(item.key)\";" : item.value
        }
    }

    /// Open libraries that apps carry as finished frameworks. Linux has the same ones, and they come with ffmpeg and curl, so these stand-ins work.
    var systemLibraries: [String] {
        guard !hasSwift, headers != nil else { return [] }
        var files = ["ogg": ["libogg.so.0"], "vorbis": ["libvorbis.so.0", "libvorbisfile.so.3", "libvorbisenc.so.2"], "opus": ["libopus.so.0"]][module] ?? []
        // Every OpenSSL 3 keeps the functions of the ones before. A name that only a newer one has is missing when the app is linked.
        if module.lowercased() == "openssl", let headers, readText(headers.appending(path: "opensslv.h"))?.contains(#/OPENSSL_VERSION_MAJOR +3\b/#) == true { files = ["libssl.so.3", "libcrypto.so.3"] }
        // ffmpeg's own libraries stay the same for programs as long as this number does.
        if module.wholeMatch(of: #/lib(av|sw)[a-z]+/#) != nil, let headers,
           let major = ["version_major.h", "version.h"].lazy.compactMap({ name in readText(headers.appending(path: name))?.firstMatch(of: #/_VERSION_MAJOR +(\d+)/#)?.1 }).first {
            files = ["\(module).so.\(major)"]
        }
        let folders = ["/usr/lib/x86_64-linux-gnu", "/usr/lib/aarch64-linux-gnu", "/usr/lib64", "/usr/lib"]
        return files.allSatisfy { file in folders.contains { Files.exists($0.appending(path: file)) } } ? files : []
    }

    /// The same version of the library for Linux, from those who make it
    public private(set) var linuxLibrary: String?
    /// Takes the library itself, with the Mac's headers. `missing` is C code for what only Apple's systems have in it.
    mutating func use(linuxLibrary path: String, missing: String) {
        linuxLibrary = path
        files = files.filter { $0.key.hasSuffix(".modulemap") }
        files["\(module)-Linux.c"] = missing
    }

    /// Writes everything into a folder. What is no longer needed goes away.
    func write(to folder: String) throws {
        if let headers {
            let copy = folder.appending(path: headerPlace)
            for file in Files.walk(headers, skip: { _ in false }) where !file.hasSuffix("-Swift.h") && !file.hasSuffix(".modulemap") && readable(headers.appending(path: file)) {
                try Files.writeIfChanged(ForwardEnums.defined(in: adapted(readText(headers.appending(path: file)) ?? ""), swiftEnums, module: module), to: copy.appending(path: file))
            }
        }
        let works = !systemLibraries.isEmpty
        for (name, text) in files { try Files.writeIfChanged(works && name.hasSuffix(".m") ? "// Linux's own library has it all.\n" : text, to: folder.appending(path: name)) }
        // Its headers ask for this one everywhere but on Apple's systems, which is why it isn't among them.
        if module == "ogg", headers != nil {
            try Files.writeIfChanged("""
                #include <stdint.h>
                typedef int16_t ogg_int16_t;
                typedef uint16_t ogg_uint16_t;
                typedef int32_t ogg_int32_t;
                typedef uint32_t ogg_uint32_t;
                typedef int64_t ogg_int64_t;
                typedef uint64_t ogg_uint64_t;

                """, to: folder.appending(path: headerPlace + "/config_types.h"))
        }
    }
}

/// Turns a `.swiftinterface` file into sources. The compiler writes these files, so every declaration is on a line of its own.
enum SwiftInterface {
    final class Node {
        var attributes: [String] = [], line = "", children: [Node] = [], hasBlock = false, raw: [String] = []
        /// Without attributes and modifiers
        var keyword = "", rest = "", modifiers: Set<String> = []
    }
    private static let modifiers: Set<String> = ["public", "open", "internal", "package", "final", "static", "override", "convenience", "required", "dynamic", "mutating",
        "nonmutating", "nonisolated", "nonisolated(unsafe)", "weak", "unowned", "unowned(unsafe)", "lazy", "indirect", "optional", "prefix", "infix", "postfix", "isolated", "consuming",
        "borrowing", "__consuming", "distributed", "sending"]
    /// Say something about the finished library that isn't so here.
    private static let dropped = ["@_hasMissingDesignatedInitializers", "@_inheritsConvenienceInitializers", "@_hasInitialValue", "@_hasStorage", "@_specialize", "@usableFromInline"]

    static func sources(from text: String, module: String, hasHeaders: Bool, superclasses: [String: String] = [:], demands: HeaderDemands = HeaderDemands(), extra: [String] = []) -> String {
        var lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)[...]
        // Names of Apple's modules that ours don't have
        lines = lines.map { $0.replacingOccurrences(of: "SwiftUICore.", with: "SwiftUI.").replacingOccurrences(of: "CoreFoundation.CG", with: "CoreGraphics.CG")
            .replacingOccurrences(of: "Foundation.ObservableObject", with: "Combine.ObservableObject") }[...]
        let nodes = parse(&lines)
        var writer = Writer(module: module, hasHeaders: hasHeaders, superclasses: superclasses, demands: demands)
        writer.collect(nodes, in: "")
        writer.write(nodes, in: nil, path: "", indent: "")
        return """
            // Written by simbuild from the interface of \(module), which only exists as a finished library for Apple's machines.
            import CoreGraphics
            import Foundation\(text.contains("Combine.") ? "\nimport Combine" : "")\(extra.isEmpty || text.contains("\nimport Metal\n") ? "" : "\nimport Metal")
            \((writer.output + extra).joined(separator: "\n"))
            struct _StandInError: Foundation.LocalizedError {
              var errorDescription: Swift.String? { "\(module) only exists as a finished library for Apple's machines, so it does nothing here." }
            }
            /// Objects that only an Objective-C protocol describes, and the types of such objects, are plain pointers. Nil is one that answers every message with nothing.
            func _nothing<Value>(_ name: Swift.String = #function) -> Value {
              guard Swift.MemoryLayout<Value>.size == Swift.MemoryLayout<Swift.Int>.size else { _standIn(name) }
              return Swift.unsafeBitCast(0, to: Value.self)
            }
            /// An object of a class from the headers, whether or not they let apps make one
            func _empty<Value>(_ type: Value.Type) -> Value { ((type as Any) as! Foundation.NSObject.Type).init() as! Value }
            @inline(never) func _standIn(_ name: Swift.String) -> Swift.Never {
              Swift.fatalError("\\(name) is not available: \(module) only exists as a finished library for Apple's machines.")
            }

            """
    }

    // MARK: Reading

    private static func parse(_ lines: inout ArraySlice<String>) -> [Node] {
        var nodes: [Node] = [], attributes: [String] = []
        while let line = lines.popFirst() {
            var text = line.trimmingCharacters(in: .whitespaces)
            if text.isEmpty || text.hasPrefix("//") { continue }
            // A closure as a default value goes on over several lines.
            while isOpen(text), let next = lines.popFirst() { text += "\n" + next.trimmingCharacters(in: .whitespaces) }
            if text.hasPrefix("}") { break }
            let node = Node()
            if text.hasPrefix("#") { node.line = text; node.keyword = "#"; nodes.append(node); continue }
            var (own, declaration) = split(text)
            own.removeAll { a in dropped.contains { a == $0 || a.hasPrefix($0 + "(") } }
            if declaration.isEmpty { attributes += own; continue }
            node.attributes = attributes + own; attributes = []
            // The other initializers build on those that the app may not use.
            if declaration.contains(#/(?:^|\s)init[?!]?[(<]/#) { node.attributes.removeAll { $0.hasPrefix("@available(*, unavailable") } }
            if declaration.hasSuffix("{}") {
                node.hasBlock = true
                declaration = String(declaration.dropLast(2)).trimmingCharacters(in: .whitespaces)
            } else if declaration.hasSuffix("{") {
                node.hasBlock = true
                declaration = String(declaration.dropLast()).trimmingCharacters(in: .whitespaces)
                let before = lines
                node.children = parse(&lines)
                node.raw = Array(before[before.startIndex..<lines.startIndex])
            }
            node.line = declaration
            read(declaration, into: node)
            nodes.append(node)
        }
        return nodes
    }
    /// The attributes at the start, and what follows them
    static func split(_ text: String) -> (attributes: [String], rest: String) {
        var rest = Substring(text), found: [String] = []
        while rest.first == "@" {
            var end = rest.index(after: rest.startIndex)
            while end < rest.endIndex, rest[end].isLetter || rest[end].isNumber || rest[end] == "_" || rest[end] == "." { end = rest.index(after: end) }
            if end < rest.endIndex, rest[end] == "(" { end = closing(rest, from: end) }
            found.append(String(rest[..<end]))
            rest = rest[end...].drop { $0 == " " }
        }
        return (found, String(rest))
    }
    private static func isOpen(_ text: String) -> Bool {
        var depth = 0, inText = false, last: Character = " "
        for c in text {
            if c == "\"", last != "\\" { inText.toggle() }
            if !inText { if c == "(" { depth += 1 } else if c == ")" { depth -= 1 } }
            last = c
        }
        return depth > 0
    }
    /// The place after the bracket that belongs to the one at `start`
    private static func closing(_ text: Substring, from start: String.Index) -> String.Index {
        var depth = 0, inText = false, i = start
        while i < text.endIndex {
            let c = text[i]
            if inText { if c == "\\" { i = text.index(after: i) } else if c == "\"" { inText = false } }
            else if c == "\"" { inText = true }
            else if "([".contains(c) { depth += 1 } else if ")]".contains(c) { depth -= 1; if depth == 0 { return text.index(after: i) } }
            i = text.index(after: i)
            if i > text.endIndex { break }
        }
        return text.endIndex
    }
    private static func read(_ declaration: String, into node: Node) {
        var rest = Substring(declaration)
        while true {
            let word = rest.prefix { $0 != " " }
            if word == "class", rest.hasPrefix("class func ") || rest.hasPrefix("class var ") || rest.hasPrefix("class subscript") || rest.hasPrefix("class override ") { node.modifiers.insert("static") }
            else if modifiers.contains(String(word)) || word.hasSuffix("(set)") { node.modifiers.insert(String(word)) }
            else if word.first == "@" { rest = Substring(split(String(rest)).rest); continue }
            else { break }
            rest = rest.dropFirst(word.count).drop { $0 == " " }
        }
        let word = rest.prefix { $0.isLetter || $0 == "_" }
        node.keyword = String(word)
        node.rest = String(rest.dropFirst(word.count).drop { $0 == " " })
    }
    /// Cuts at a separator outside of all brackets.
    static func pieces(_ text: String, at separator: Character) -> [String] {
        var parts = [""], depth = 0, inText = false, last: Character = " "
        for c in text {
            if c == "\"", last != "\\" { inText.toggle() }
            if !inText { if "([{<".contains(c) { depth += 1 } else if ")]}".contains(c) || (c == ">" && last != "-") { depth -= 1 } }
            if c == separator, depth == 0, !inText { parts.append("") } else { parts[parts.count - 1].append(c) }
            last = c
        }
        return parts.map { $0.trimmingCharacters(in: .whitespaces) }
    }
    struct Signature {
        var parameters: [(names: [String], type: String)] = [], result = "Swift.Void", fails = false
        /// Of the parentheses with the parameters, and what follows them
        init(_ text: String) {
            guard let open = text.firstIndex(of: "(") else { return }
            // An operator's name or generic parameters come before it.
            let end = closing(text[...], from: open), inner = text[text.index(after: open)..<text.index(before: end)]
            for piece in pieces(String(inner), at: ",") where !piece.isEmpty {
                let halves = pieces(piece, at: ":")
                let names = split(halves[0]).rest.split(separator: " ").map(String.init)
                parameters.append((names, halves.dropFirst().joined(separator: ": ")))
            }
            var after = String(text[end...])
            if let arrow = after.range(of: "-> ") {
                result = String(after[arrow.upperBound...]); after = String(after[..<arrow.lowerBound])
                if let condition = result.range(of: " where ") { result = String(result[..<condition.lowerBound]) }
            }
            let words = after.split(separator: " ")
            fails = words.contains("throws") || words.contains("throws(any") // a type of its own can't be made up
        }
    }

    // MARK: Writing

    struct Kind {
        var name: String, keyword: String, parents: [String], rawEnum = false, stored: [(name: String, type: String, isConstant: Bool)] = [], hasInit = false, hasPlainInit = false, hasDesignatedInit = false
        var firstCase: String?, inits: [Node] = [], hasPayload = false, comparesItself = false, takesRawValue = false
        /// The generic parameter of which every object gets a value when it is made, and which it gives out again
        var kept: String?
        var isOnMain = false
    }
    struct Writer {
        let module: String, hasHeaders: Bool, superclasses: [String: String], demands: HeaderDemands
        var output: [String] = [], kinds: [String: Kind] = [:], aliases: [String: String] = [:], wrappers: Set<String> = []
        init(module: String, hasHeaders: Bool, superclasses: [String: String], demands: HeaderDemands) { self.module = module; self.hasHeaders = hasHeaders; self.superclasses = superclasses; self.demands = demands }

        private static func name(_ rest: String) -> String { String(rest.prefix { !" :<{(".contains($0) }) }
        private func full(_ name: String, in path: String) -> String { path.isEmpty ? name : path + "." + name }
        private func own(_ type: String) -> String { type.hasPrefix(module + ".") ? String(type.dropFirst(module.count + 1)) : type }
        private static let types: Set<String> = ["class", "struct", "enum", "actor"]

        mutating func collect(_ nodes: [Node], in path: String) {
            for node in nodes where node.keyword == "typealias" && path.isEmpty {
                let halves = SwiftInterface.pieces(node.rest, at: "=")
                if halves.count == 2 { aliases[halves[0]] = halves[1] }
            }
            for node in nodes where node.hasBlock {
                if node.keyword == "extension" { collect(node.children, in: own(Self.name(node.rest))); continue }
                guard Self.types.contains(node.keyword) else { continue }
                let head = Self.name(node.rest), here = full(head, in: path)
                if node.attributes.contains("@propertyWrapper") { wrappers.insert(here) }
                let list = SwiftInterface.pieces(node.rest.components(separatedBy: " where ")[0], at: ":")
                var kind = Kind(name: here, keyword: node.keyword, parents: list.count > 1 ? SwiftInterface.pieces(list[1], at: ",") : [])
                kind.isOnMain = (node.attributes + [node.line]).contains { $0.contains("MainActor") }
                kind.rawEnum = node.keyword == "enum" && kind.parents.first.map { ["Swift.String", "Swift.Character", "Swift.IntegerLiteralType"].contains($0) || Self.isNumber($0) } == true
                for child in node.children {
                    let isStatic = child.modifiers.contains("static")
                    switch child.keyword {
                    case "var" where !child.hasBlock && !isStatic, "let" where !isStatic:
                        let halves = SwiftInterface.pieces(child.rest, at: ":")
                        if halves.count > 1 { kind.stored.append((halves[0], halves[1], child.keyword == "let")) }
                    case "init":
                        kind.hasInit = true; kind.inits.append(child)
                        if !child.modifiers.contains("convenience") { kind.hasDesignatedInit = true }
                        if child.rest == "()" { kind.hasPlainInit = true }
                        if child.rest.hasPrefix("(rawValue: ") { kind.takesRawValue = true }
                    case "case":
                        if child.rest.contains("(") { kind.hasPayload = true } else if kind.firstCase == nil { kind.firstCase = SwiftInterface.pieces(child.rest, at: ",")[0].components(separatedBy: " =")[0] }
                    case "func" where child.rest.hasPrefix("== (a: "): kind.comparesItself = true
                    default: break
                    }
                }
                if let open = list[0].firstIndex(of: "<"), list[0].hasSuffix(">") {
                    let made = kind.inits.filter { !$0.modifiers.contains("convenience") && !$0.hasBlock }.map { Signature($0.rest).parameters.map(\.type) }
                    kind.kept = SwiftInterface.pieces(String(list[0][list[0].index(after: open)...].dropLast()), at: ",").first { name in !made.isEmpty && made.allSatisfy { $0.contains(name) } }
                }
                kinds[here] = kind
                collect(node.children, in: here)
            }
        }
        private static func isNumber(_ type: String) -> Bool {
            ["Swift.Int", "Swift.UInt", "Swift.Double", "Swift.Float", "CoreGraphics.CGFloat", "Foundation.TimeInterval"].contains(type)
                || ["Swift.Int", "Swift.UInt"].contains { type.hasPrefix($0) && Int(type.dropFirst($0.count)) != nil }
        }

        /// Something empty of a type, if there is such a thing
        func value(_ type: String) -> String? {
            let type = SwiftInterface.split(type.trimmingCharacters(in: .whitespaces)).rest
            if type.hasSuffix("?") || type.hasSuffix("!") {
                let isFunction = SwiftInterface.pieces(type, at: " ").contains("->")
                return isFunction ? nil : "nil"
            }
            if type == "Swift.Void" || type == "()" { return "()" }
            if type == "Swift.Bool" { return "false" }
            if Self.isNumber(type) { return "0" }
            if type == "Swift.String" { return "\"\"" }
            if type.hasPrefix("["), type.hasSuffix("]") { return SwiftInterface.pieces(String(type.dropFirst().dropLast()), at: ":").count > 1 ? "[:]" : "[]" }
            if type.hasPrefix("Swift.Set<") { return "[]" }
            if type.hasPrefix("some ") { return type.hasSuffix("View") ? "SwiftUI.EmptyView()" : nil }
            if type.hasPrefix("_Concurrency.AsyncStream<") { return ".init { $0.finish() }" }
            if type.hasPrefix("_Concurrency.AsyncThrowingStream<") { return ".init { $0.finish(throwing: _StandInError()) }" }
            if type.hasPrefix("Combine.AnyPublisher<") { return "Combine.Empty().eraseToAnyPublisher()" }
            switch type {
            case "Foundation.NSError": return "Foundation.NSError(domain: \"\(module)\", code: 0)"
            case "SwiftUI.AnyView": return "SwiftUI.AnyView(SwiftUI.EmptyView())"
            case "CoreGraphics.CGRect", "CoreGraphics.CGSize", "CoreGraphics.CGPoint", "UIKit.UIEdgeInsets": return ".zero"
            case "Foundation.Data", "Foundation.Date", "Foundation.UUID", "UIKit.UIView", "UIKit.UIImage", "UIKit.UIViewController": return type + "()"
            default: break
            }
            if superclasses[own(type)] != nil { return "_empty(\(type).self)" }
            // Protocols of Objective-C: see `_nothing`.
            if hasHeaders, type.hasPrefix("any "), type.dropFirst(4).allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" || $0 == "." }) { return "_nothing()" }
            guard let kind = kinds[own(type)] else { return nil }
            if kind.keyword == "enum" { return kind.firstCase.map { "." + $0 } }
            if kind.takesRawValue, kind.parents.contains("Swift.OptionSet") { return type + "(rawValue: 0)" }
            return kind.hasPlainInit ? type + "()" : nil
        }
        /// What stands in a function's body
        private func body(_ type: String, fails: Bool, _ name: String, in kind: Kind? = nil) -> String {
            if let kind, kind.kept == type { return "_kept" }
            if fails { return "throw _StandInError()" }
            if type == "Swift.Void" || type == "()" { return "" }
            return value(type) ?? "_standIn(\"\(name)\")"
        }

        /// Views and view controllers of UIKit have a required `init(coder:)`, and so do all classes below them.
        private func asksForCoder(_ kind: Kind) -> Bool {
            guard var parent = kind.parents.first else { return false }
            parent = aliases[own(parent)] ?? parent
            if let next = kinds[own(parent)] { return asksForCoder(next) }
            return parent.hasPrefix("UIKit.UI") && ["View", "Control", "Controller", "Cell", "Button", "Label", "Field", "Bar", "Window"].contains(where: parent.hasSuffix)
        }

        /// An object of one of the library's own types, from an initializer whose arguments can all be empty
        private func made(_ type: String, for user: Node) -> String? {
            guard let kind = kinds[own(type)], ["class", "struct"].contains(kind.keyword) else { return nil }
            func isOnMain(_ node: Node) -> Bool { (node.attributes + [node.line]).contains { $0.contains("MainActor") } }
            // An initializer that isn't in the interface is the library's own.
            if kind.inits.isEmpty, !kind.isOnMain, kind.parents.allSatisfy({ !$0.hasPrefix("UIKit.") && kinds[own($0)] == nil && superclasses[own($0)] == nil }), kind.stored.allSatisfy({ value($0.type) != nil && !$0.isConstant }) { return type + "()" }
            for node in kind.inits where !node.hasBlock && !node.rest.hasPrefix("?") && !node.rest.hasPrefix("!") && (!isOnMain(node) || isOnMain(user)) {
                let s = Signature(node.rest)
                if s.fails || node.rest.contains(" async") || initializer(node, kind, "").contains("_standIn(") { continue }
                if let values = empty(s) { return type + values }
            }
            return nil
        }
        /// The arguments of a call where all of them can be empty
        private func empty(_ s: Signature) -> String? {
            let needed = s.parameters.filter { SwiftInterface.pieces($0.type, at: "=").count == 1 }, values = needed.compactMap { value($0.type) }
            return values.count < needed.count ? nil : "(" + zip(needed, values).map { ($0.names[0] == "_" ? "" : $0.names[0] + ": ") + $1 }.joined(separator: ", ") + ")"
        }

        mutating func write(_ nodes: [Node], in kind: Kind?, path: String, indent: String, isProtocol: Bool = false) {
            for node in nodes { write(node, in: kind, path: path, indent: indent, isProtocol: isProtocol) }
        }
        private mutating func write(_ node: Node, in kind: Kind?, path: String, indent: String, isProtocol: Bool) {
            func put(_ text: String) { output.append(indent + (node.attributes + [text]).joined(separator: " ")) }
            func label(_ name: String) -> String { (path.isEmpty ? module : path) + "." + name.replacingOccurrences(of: "\"", with: "") }
            // What the class below does is better than nothing.
            if node.modifiers.contains("override"), ["var", "func", "subscript"].contains(node.keyword) { return }
            switch node.keyword {
            case "#", "typealias", "associatedtype", "case", "operator", "precedencegroup", "macro":
                if node.keyword == "typealias", let kind, kind.keyword == "enum",
                   kind.rawEnum && node.rest.hasPrefix("RawValue ") || node.rest.hasPrefix("AllCases ") && !kind.hasPayload { return }
                // The compiler finds these by itself, and representables have another body here.
                if node.keyword == "typealias", node.rest == "Body = Swift.Never" || node.line.contains("@_opaqueReturnTypeOf") { return }
                put(node.line); if node.hasBlock { output += node.raw }
            case "import":
                if node.rest == module { if hasHeaders { put(node.line) } } else { put(node.line) }
            case "extension", "class", "struct", "enum", "actor", "protocol":
                let isExtension = node.keyword == "extension", name = Self.name(node.rest)
                // Its methods aren't in the interface, so it can't say that it has them.
                if isExtension, node.children.allSatisfy({ $0.line.isEmpty }), let parents = SwiftInterface.pieces(node.rest, at: ":").dropFirst().first,
                   SwiftInterface.pieces(parents, at: ",").contains(where: { demands.protocols.contains(own($0)) }) { return }
                let here = isExtension ? own(name) : full(name, in: path), inner = isExtension ? nil : kinds[here]
                put(node.line + " {")
                if let kept = inner?.kept { output.append(indent + "  private let _kept: \(kept)") }
                write(node.children, in: inner, path: here, indent: indent + "  ", isProtocol: node.keyword == "protocol")
                if let inner, node.keyword == "class" || node.keyword == "actor", !inner.hasDesignatedInit,
                   inner.stored.contains(where: { value($0.type) == nil || $0.isConstant }) {
                    output.append(indent + "  init(_noValues: Swift.Void) { _standIn(\"\(here)\") }")
                }
                if let inner, node.keyword == "class", !inner.hasPlainInit, let parent = inner.parents.first, demands.classes.contains(own(parent)) {
                    output.append(indent + "  public required init() { _standIn(\"\(here)\") }")
                }
                // Left out of the interface where apps can't call it, but the class above asks for it.
                if let inner, node.keyword == "class", inner.hasDesignatedInit, asksForCoder(inner), !inner.inits.contains(where: { $0.rest.contains("(coder ") || $0.rest.contains("(coder:") }) {
                    output.append(indent + "  public required init?(coder: Foundation.NSCoder) { return nil }")
                }
                output.append(indent + "}")
            case "deinit": break
            case "func":
                if isProtocol { put(node.line); return }
                if node.hasBlock { put(node.line + " {"); output += node.raw; return }
                let s = Signature(node.rest), name = Self.name(node.rest)
                if name == "==" {
                    if kind?.comparesItself == true || node.rest.hasPrefix("== (a: ") { return }
                    let both = s.parameters.map { $0.names.last ?? "" }
                    let isClass = kind.map { $0.keyword == "class" || $0.keyword == "actor" } ?? false
                    put(node.line + (isClass ? " { \(both[0]) === \(both[1]) }" : " { Swift.String(reflecting: \(both[0])) == Swift.String(reflecting: \(both[1])) }"))
                } else if name == "hash", kind?.comparesItself == true { return }
                else if !s.fails, !node.modifiers.contains("static"), !node.modifiers.contains("class"), !path.isEmpty, own(s.result) == path { put(node.line + " { self }") }
                else if !s.fails, value(s.result) == nil, let new = made(s.result, for: node) { put(node.line + " { \(new) }") }
                else { put(node.line + " { \(body(s.result, fails: s.fails, label(name), in: node.modifiers.contains("static") ? nil : kind)) }") }
            case "init":
                if isProtocol { put(node.line); return }
                if node.hasBlock { put(node.line + " {"); output += node.raw; return }
                if kind?.rawEnum == true, node.rest.hasPrefix("?(rawValue: ") { return }
                put(node.line + " { \(initializer(node, kind, label("init"))) }")
            case "var", "let", "subscript":
                if isProtocol { put(node.line + (node.hasBlock ? " { " + node.children.map(\.line).joined(separator: " ") + " }" : "")); return }
                let halves = node.keyword == "subscript" ? [] : SwiftInterface.pieces(node.rest, at: ":")
                let name = node.keyword == "subscript" ? "subscript" : halves[0]
                let type = node.keyword == "subscript" ? Signature(node.rest).result : halves.dropFirst().joined(separator: ": ")
                guard node.hasBlock else {
                    if node.modifiers.contains("static") || kind == nil { put("\(node.line) = \(value(type) ?? made(type, for: node) ?? "{ _standIn(\"\(label(name))\") }()")") }
                    else if node.keyword == "var", let v = value(type), v != "nil" { put("\(node.line) = \(v)") }
                    else { put(node.line) }
                    return
                }
                if !node.modifiers.contains("override"), name == "hashValue" || name == "unownedExecutor" { return }
                if kind?.rawEnum == true, name == "rawValue" { return }
                if name == "allCases", kind?.keyword == "enum", kind?.hasPayload == false { return }
                write(property: node, type: type, label(name), in: node.modifiers.contains("static") ? nil : kind, indent: indent)
            default: put(node.line); if node.hasBlock { output += node.raw }
            }
        }
        private mutating func write(property node: Node, type: String, _ label: String, in kind: Kind?, indent: String) {
            let accessors = node.children.filter { $0.line != "" }
            var line = node.line
            // The interface shows what the wrapper of a property makes of it, next to the wrapper.
            node.attributes.removeAll { wrappers.contains(own(String($0.dropFirst().prefix { $0 != "(" && $0 != "<" }))) }
            if line.contains("lazy ") { line = line.replacingOccurrences(of: "lazy ", with: "") }
            output.append(indent + (node.attributes + [line + " {"]).joined(separator: " "))
            // A setter can name its value: `set(newValue)`.
            let words = accessors.map { Set($0.line.split { $0 == " " || $0 == "(" }.map(String.init)) }
            for (a, w) in zip(accessors, words) {
                let head = (a.attributes + [a.line]).joined(separator: " ")
                if a.hasBlock { output.append("\(indent)  \(head) {"); output += a.raw }
                else if w.contains("get") { output.append("\(indent)  \(head) { \(body(type, fails: w.contains("throws"), label, in: kind)) }") }
                else if w.contains("_read"), !words.contains(where: { $0.contains("get") }) { output.append("\(indent)  get { \(body(type, fails: false, label, in: kind)) }") }
                else if w.contains("set") { output.append("\(indent)  \(head) {}") }
                else if w.contains("_modify"), !words.contains(where: { $0.contains("set") }) { output.append("\(indent)  set {}") }
            }
            output.append(indent + "}")
        }
        private func initializer(_ node: Node, _ kind: Kind?, _ name: String) -> String {
            let s = Signature(node.rest), stop = "_standIn(\"\(name)\")"
            // An object that only gives out again what it got has all it needs.
            if s.fails, kind?.kept == nil { return "throw _StandInError()" }
            if node.rest.hasPrefix("?") || node.rest.hasPrefix("!") { return "return nil" }
            guard let kind, ["class", "struct", "actor"].contains(kind.keyword) else { return stop }
            if node.modifiers.contains("convenience") {
                for other in kind.inits where !other.hasBlock && !other.modifiers.contains("convenience") && !"?!".contains(other.rest.prefix(1)) && !other.rest.contains(" async") {
                    let s = Signature(other.rest)
                    if !s.fails, !initializer(other, kind, "").contains("_standIn("), let values = empty(s) { return "self.init" + values }
                }
                return stop
            }
            var lines = kind.kept.flatMap { kept in s.parameters.first { $0.type == kept } }.map { ["self._kept = \($0.names.last!)"] } ?? []
            for property in kind.stored {
                if let p = s.parameters.first(where: { $0.names.contains(property.name) && SwiftInterface.pieces($0.type, at: "=")[0].hasSuffix(property.type) }) {
                    lines.append("self.\(property.name) = \(p.names.last!)")
                } else if let v = value(property.type) { if property.isConstant { lines.append("self.\(property.name) = \(v)") } }
                else { return stop }
            }
            if kind.keyword == "class", var parent = kind.parents.first {
                parent = aliases[own(parent)] ?? parent
                let isObjectiveC = superclasses[own(parent)] != nil
                if isObjectiveC {
                    // Apple's class at the end of the library's own ones
                    var name = own(parent), seen: Set<String> = []
                    while let next = superclasses[name], seen.insert(name).inserted { name = next }
                    parent = (name == "NSObject" ? "ObjectiveC." : "UIKit.") + name
                }
                if node.modifiers.contains("override"), !isObjectiveC || s.parameters.isEmpty {
                    lines.append("super.init(" + s.parameters.map { $0.names[0] == "_" ? $0.names.last! : "\($0.names[0]): \($0.names.last!)" }.joined(separator: ", ") + ")")
                } else if parent == "ObjectiveC.NSObject" { lines.append("super.init()") }
                else if ["UIKit.UIView", "UIKit.UIControl"].contains(parent), s.parameters.first?.type != "Foundation.NSCoder" { lines.append("super.init(frame: .zero)") }
                else if parent == "UIKit.UIViewController", s.parameters.first?.type != "Foundation.NSCoder" { lines.append("super.init(nibName: nil, bundle: nil)") }
                else if isObjectiveC || parent.hasPrefix("UIKit.") || kinds[own(parent)]?.keyword == "class" { return stop }
            }
            return lines.joined(separator: "; ")
        }
    }
}

/// What protocols in the headers ask of the classes that take them, and that Swift's interface leaves out
struct HeaderDemands {
    /// With methods that every class has to have, and the classes whose subclasses have to have `init()`
    var protocols: Set<String> = [], classes: Set<String> = []
    init() {}
    /// Also adds the names that classes have in Swift to `superclasses`.
    init(in headers: String, superclasses: inout [String: String]) {
        let name = "[A-Za-z_][A-Za-z0-9_]*"
        for found in MetalNames.matches(headers, "NS_SWIFT_NAME\\((\(name))\\)\\s*(?:#[^\\n]*\\n\\s*)*@interface\\s+(\(name))") where superclasses[found[1]] == nil { superclasses[found[1]] = found[2] }
        // Macros such as `NO_INIT`, which take `init` away and so ask for it
        let macros = MetalNames.matches(headers, "^[ \\t]*#[ \\t]*define[ \\t]+(\(name))((?:[^\\n]*\\\\\\n)*[^\\n]*)").filter { $0[2].contains(")init") || $0[2].contains(") init") }.map { $0[1] }
        var asksForInit: Set<String> = []
        for found in MetalNames.matches(headers, "^[ \\t]*@protocol\\s+(\(name))([^;]*?\\n.*?)@end") {
            let required = found[2].components(separatedBy: "@optional")[0]
            if !MetalNames.matches(required, "^[ \\t]*[-+][ \\t]*\\(").isEmpty { protocols.insert(found[1]) }
            let words = Set(required.split { !$0.isLetter && !$0.isNumber && $0 != "_" }.map(String.init))
            if macros.contains(where: words.contains) || !MetalNames.matches(required, "\\)[ \\t]*init\\b").isEmpty { asksForInit.insert(found[1]) }
        }
        for found in MetalNames.matches(headers, "@interface\\s+(\(name))\\s*:\\s*\(name)\\s*<([^>]*)>")
            where found[2].split(separator: ",").contains(where: { asksForInit.contains($0.trimmingCharacters(in: .whitespacesAndNewlines)) }) { classes.insert(found[1]) }
        while let more = superclasses.first(where: { classes.contains($0.value) && !classes.contains($0.key) }) { classes.insert(more.key) }
    }
}

/// Metal's types are Swift's own here, so Swift can't use them through Objective-C headers. The copies of the headers do without
/// them, and methods that take Metal's objects are written again in Swift.
enum MetalNames {
    private static func replace(_ text: String, _ pattern: String, _ by: String) -> String {
        text.replacingOccurrences(of: pattern, with: by, options: .regularExpression)
    }
    static func matches(_ text: String, _ pattern: String) -> [[String]] {
        let all = NSRange(text.startIndex..., in: text)
        return (try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators, .anchorsMatchLines]))?.matches(in: text, range: all).map { m in
            (0..<m.numberOfRanges).map { Range(m.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
        } ?? []
    }

    static func removed(from header: String) -> String {
        guard header.contains("MTL") || header.contains("Metal") || header.contains("MTK") else { return header }
        var text = replace(header, "#(import|include) *<(Metal|MetalKit|MetalPerformanceShaders)/[^>]*>", "#import <UIKit/UIKit.h>")
        text = replace(text, "@import +Metal\\w*;", "@import UIKit;")
        text = replace(text, ": *MTKView\\b", ": UIView")
        text = replace(text, "\\bMTKView *\\*", "UIView *")
        text = replace(text, "\\bMTKViewDelegate\\b", "NSObject")
        text = replace(text, "\\bMTL\\w+ *\\*", "NSObject *")
        text = replace(text, "\\bMTL\\w*Handler\\b", "id")
        let protocols = Set(matches(text, "(?:id *<|@protocol +)(MTL\\w+|CAMetalDrawable)").map { $0[1] }).sorted()
        text = replace(text, "(?<!id<)(?<!id <)(?<!@protocol )\\bMTL\\w+\\b(?! *\\()", "NSUInteger")
        guard !protocols.isEmpty else { return text }
        let forward = "\n@protocol " + protocols.joined(separator: ", ") + ";\n"
        // After the last import
        guard let last = text.range(of: "^ *(#import|#include|@import)[^\n]*$", options: [.regularExpression, .backwards]) ?? matches(text, "^ *(?:#import|#include|@import)[^\\n]*$").last.flatMap({ text.range(of: $0[0], options: .backwards) })
        else { return forward + text }
        text.insert(contentsOf: forward, at: last.upperBound)
        return text
    }

    static func functions(in header: String) -> [String] {
        guard header.contains("id<MTL") || header.contains("id<CAMetalDrawable>") else { return [] }
        let text = replace(replace(header, "(?s)/\\*.*?\\*/", ""), "//[^\n]*", "")
        var output: [String] = []
        for type in matches(text, "@(?:interface|protocol) +(\\w+)(?![\\w ,]*;)(.*?)@end") {
            let methods = matches(type[2], "^ *[-] *\\(([^;]*?)\\) *(\\w[^;{}]*);").compactMap { swift(result: $0[1], rest: $0[2]) }
            if !methods.isEmpty { output.append("extension \(type[1]) {\n" + methods.map { "  public " + $0 }.joined(separator: "\n") + "\n}") }
        }
        return output
    }
    private static func swift(result: String, rest: String) -> String? {
        guard rest.contains("id<MTL") || rest.contains("id<CAMetalDrawable>"), !rest.hasPrefix("init") else { return nil }
        // name:(type)parameter, where the type may hold parentheses of its own
        var pieces: [(name: String, type: String, parameter: String)] = [], left = Substring(rest)
        while let colon = left.firstIndex(of: ":") {
            let name = left[..<colon].trimmingCharacters(in: .whitespacesAndNewlines)
            left = left[left.index(after: colon)...].drop { $0.isWhitespace }
            guard left.first == "(" else { return nil }
            var depth = 0, end = left.startIndex
            for i in left.indices { if left[i] == "(" { depth += 1 } else if left[i] == ")" { depth -= 1; if depth == 0 { end = i; break } } }
            let type = String(left[left.index(after: left.startIndex)..<end])
            left = left[left.index(after: end)...].drop { $0.isWhitespace }
            let parameter = left.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            left = left.dropFirst(parameter.count).drop { $0.isWhitespace }
            pieces.append((name, type, String(parameter)))
        }
        guard !pieces.isEmpty else { return nil }
        var parameters: [String] = [], base = "", failure = ""
        for (index, piece) in pieces.enumerated() {
            let type = self.type(piece.type), short = shortened(piece.name, by: piece.type)
            if index == 0 { base = short } 
            parameters.append((index == 0 ? "_ " : short == piece.parameter ? "" : short + " ") + "\(piece.parameter): \(type)")
            if type.contains("(any Swift.Error) ->") { failure = "\(piece.parameter)\(type.hasSuffix("?") ? "?" : "")(_StandInError())" }
        }
        let returned = self.type(result), isVoid = returned == "Swift.Void"
        return "func \(base)(\(parameters.joined(separator: ", ")))\(isVoid ? "" : " -> " + returned) { \(isVoid ? failure : "_standIn(\"\(base)\")") }"
    }
    /// Swift leaves out the words at the end of a name that the type repeats.
    static func shortened(_ name: String, by type: String) -> String {
        let bare = replace(replace(type, "\\^|\\bid *<|[>*]|\\b(nullable|nonnull|_Nonnull|_Nullable|const)\\b", " "), "\\s+", "")
        guard !type.contains("^") else { return name }
        for start in name.indices.dropFirst() where name[start].isUppercase && bare.hasSuffix(name[start...]) { return String(name[..<start]) }
        return name
    }
    private static func type(_ text: String) -> String {
        let isOptional = text.contains("nullable") || text.contains("_Nullable")
        var bare = replace(text, "\\b(nullable|nonnull|_Nonnull|_Nullable|const|__kindof)\\b", "").trimmingCharacters(in: .whitespacesAndNewlines)
        if let block = matches(bare, "^(.*?)\\( *\\^ *\\) *\\((.*)\\)$").first {
            let inner = block[2] == "void" ? [] : SwiftInterface.pieces(block[2], at: ",").map { type(replace($0, "(?<=[>* ])\\w+$", "")) }
            let function = "(\(inner.joined(separator: ", "))) -> \(type(block[1]))"
            return isOptional ? "(\(function))?" : "@escaping \(function)"
        }
        bare = replace(bare, "\\s*\\*$", "")
        if let object = matches(bare, "^id *< *(\\w+) *>$").first { bare = "any " + (object[1].hasPrefix("MTL") ? "Metal." : object[1] == "CAMetalDrawable" ? "QuartzCore." : "") + object[1] }
        else { bare = ["void": "Swift.Void", "BOOL": "Swift.Bool", "NSInteger": "Swift.Int", "NSUInteger": "Swift.Int", "double": "Swift.Double", "float": "Swift.Float", "NSString": "Swift.String",
                       "NSError": "any Swift.Error", "id": "Any"][bare] ?? bare }
        return isOptional ? "(\(bare))?" : bare
    }
}

/// Headers announce enums that the library's Swift half declares: `typedef NS_ENUM(NSUInteger, Level);`. Swift leaves out every method that
/// takes one, unless it finds a C definition marked as coming from Swift. Xcode's is in the header that Swift writes, which comes with the library.
enum ForwardEnums {
    static func definitions(from interface: String, module: String) -> [String: String] {
        var found: [String: String] = [:]
        let heads = #/@objc(?:\((\w+)\))?\s+(?:@frozen\s+)?public enum (\w+)\s*:\s*(?:Swift\.)?(U?Int\d*)\b[^{]*\{([^}]*)\}/#
        for head in interface.matches(of: heads) {
            let name = head.1.map(String.init) ?? String(head.2)
            var next = 0, cases: [String] = []
            for line in head.4.split(separator: "\n") {
                guard let one = line.firstMatch(of: #/^\s*(?:@objc\((\w+)\)\s*)?case\s+`?(\w+)`?\s*(?:=\s*(-?\d+))?\s*$/#) else { continue }
                if let value = one.3.flatMap({ Int($0) }) { next = value }
                let text = String(one.2)
                cases.append("\(one.1.map(String.init) ?? name + text.prefix(1).uppercased() + text.dropFirst()) = \(next)")
                next += 1
            }
            let type = switch head.3 { case "Int": "NSInteger"; case "UInt": "NSUInteger"; default: head.3.lowercased() + "_t" }
            guard !cases.isEmpty else { continue }
            found[name] = "enum __attribute__((external_source_symbol(language=\"Swift\", defined_in=\"\(module)\", generated_declaration), enum_extensibility(closed))) \(name) : \(type) { \(cases.joined(separator: ", ")) };"
        }
        return found
    }
    /// Set for those who also get the header that Swift writes, which has these enums.
    static func macro(_ module: String) -> String { "SIM_SWIFT_DEFINES_ENUMS_OF_\(module)" }
    static func defined(in header: String, _ enums: [String: String], module: String) -> String {
        enums.isEmpty ? header : header.replacing(#/typedef\s+NS_(?:CLOSED_)?ENUM\(\s*\w+\s*,\s*(\w+)\s*\)\s*;/#) { match in
            String(match.0) + (enums[String(match.1)].map { "\n#ifndef \(macro(module))\n\($0)\n#endif\n" } ?? "")
        }
    }
}
