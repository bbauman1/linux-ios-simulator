import Foundation

/// Which compilers to use and what they can do. Read from JSON so that a custom Swift compiler and
/// the simulator's own frameworks can be dropped in without changing this tool.
public struct Toolchain: Codable, Sendable {
    /// Compiler for app code.
    public var swiftc = "swiftc"
    public var clang = "clang"
    public var clangxx = "clang++"
    public var archiver = "llvm-ar"
    /// `swift` and `swiftc` for reading package manifests and building macros, which run on this machine.
    public var hostSwift = "swift"
    public var hostSwiftc = "swiftc"

    /// Leave empty to use the compiler's own default.
    public var targetTriple = ""

    public var swiftFlags: [String] = []
    public var clangFlags: [String] = []
    public var objcFlags: [String] = ["-fobjc-runtime=gnustep-2.2", "-fblocks"]
    public var linkFlags: [String] = ["-use-ld=lld"]

    /// Where the simulator's UIKit, SwiftUI and other modules are.
    public var moduleSearchPaths: [String] = []
    /// Swift files that are compiled into every module that uses Foundation. What a module declares itself is used instead of what
    /// it imports, so these can replace functions that do not work on Linux.
    public var foundationSources: [String] = []
    /// A program, and arguments for it, that changes Swift code which the compiler cannot read, such as `@objc` without interop.
    /// It runs once for each module that needs it. README.md says how it is called.
    public var sourceRewriter: [String] = []
    /// A program, and arguments for it, that makes a `default.metallib` from a target's `.metal` files:
    /// `<program> [-I <folder>] [-D <name>] -o <output> <files>`. Without it, shaders are left out.
    public var metalCompiler: [String] = []
    /// The C file with system functions for libraries that were compiled for the iOS Simulator. Without it, they are left out.
    public var compiledLibrarySupport = ""
    /// More module folders, by module name, for targets that import that module and for those that depend on them. Others
    /// must not find the module, because `canImport` would send code that supports Linux down its Apple branch.
    public var modulePathsWhenImported: [String: [String]] = [:]
    /// Packages, by lowercase name, that are built as they are for Linux: with its platform conditions and without the
    /// simulator's modules.
    public var linuxPackages: [String] = []
    /// Module folders for single packages from `linuxPackages`, by the same names. GRDB, for one, has an own part for Combine.
    public var linuxPackageModulePaths: [String: [String]] = [:]
    public var frameworkSearchPaths: [String] = []
    /// Modules that every Swift file sees without importing them, because Apple's Foundation includes what is in them.
    public var implicitImports: [String] = []
    public var headerSearchPaths: [String] = []
    public var librarySearchPaths: [String] = []

    /// Folders with libraries that the simulator's own libraries load when an app runs.
    public var runtimeLibraryPaths: [String] = []
    /// Set when an app runs. `$(TOOLCHAIN_FILE_DIR)` stands for the folder this file is in.
    public var environment: [String: String] = [:]

    /// The Swift compiler accepts `@objc` and can write Objective-C headers.
    public var objcInterop = false
    /// The Swift compiler itself treats `os(iOS)` and `targetEnvironment(simulator)` as true. When
    /// false, a rewritten copy of the affected files is given to the compiler instead.
    public var nativePlatformConditions = false
    /// The Swift compiler has `-simulate-ios-version`: what is unavailable on iOS, or obsolete at the target's lowest version, is gone.
    public var simulatesIOSVersion = false

    /// The toolchain file of a compiler that knows Objective-C. It is used instead of this one when something that is built contains
    /// Objective-C. `$(TOOLCHAIN_FILE_DIR)` stands for the folder this file is in.
    public var objcToolchain = ""
    /// A program, and arguments for it, that makes that file when it isn't there.
    public var fetchObjcToolchain: [String] = []
    /// A program, and arguments for it, that prints where XcodeGen is, after building it if necessary. It runs when a folder has a
    /// `project.yml` and no Xcode project.
    public var xcodeGen: [String] = []
    /// A program, and arguments for it, that prints what the BUILD files of a Bazel workspace say: `scripts/read-bazel.py`.
    public var bazelReader: [String] = []

    /// Foundation can read `.stringsdict` files. When false, plural strings are built with only their "other" form, and
    /// the rules go into `.plurals` files instead.
    public var pluralStrings = true

    public init() {}

    public init(from decoder: Decoder) throws {
        self.init()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ path: WritableKeyPath<Toolchain, T>) throws {
            if let value = try container.decodeIfPresent(T.self, forKey: key) { self[keyPath: path] = value }
        }
        try read(.swiftc, \.swiftc); try read(.clang, \.clang); try read(.clangxx, \.clangxx)
        try read(.archiver, \.archiver); try read(.hostSwift, \.hostSwift); try read(.hostSwiftc, \.hostSwiftc)
        try read(.targetTriple, \.targetTriple)
        try read(.swiftFlags, \.swiftFlags); try read(.clangFlags, \.clangFlags)
        try read(.objcFlags, \.objcFlags); try read(.linkFlags, \.linkFlags)
        try read(.implicitImports, \.implicitImports); try read(.pluralStrings, \.pluralStrings)
        try read(.foundationSources, \.foundationSources); try read(.sourceRewriter, \.sourceRewriter)
        try read(.metalCompiler, \.metalCompiler); try read(.compiledLibrarySupport, \.compiledLibrarySupport)
        try read(.modulePathsWhenImported, \.modulePathsWhenImported); try read(.linuxPackages, \.linuxPackages)
        try read(.linuxPackageModulePaths, \.linuxPackageModulePaths)
        try read(.moduleSearchPaths, \.moduleSearchPaths); try read(.frameworkSearchPaths, \.frameworkSearchPaths)
        try read(.headerSearchPaths, \.headerSearchPaths); try read(.librarySearchPaths, \.librarySearchPaths)
        try read(.runtimeLibraryPaths, \.runtimeLibraryPaths); try read(.environment, \.environment)
        try read(.objcToolchain, \.objcToolchain); try read(.fetchObjcToolchain, \.fetchObjcToolchain)
        try read(.xcodeGen, \.xcodeGen); try read(.bazelReader, \.bazelReader)
        try read(.objcInterop, \.objcInterop); try read(.nativePlatformConditions, \.nativePlatformConditions)
        try read(.simulatesIOSVersion, \.simulatesIOSVersion)
    }

    /// Where the compiler keeps Swift's own libraries. Prebuilt modules may have been built where Swift is in another folder,
    /// so they cannot always find these themselves.
    var swiftLibraryPaths: [String] {
        struct Info: Decodable {
            struct Paths: Decodable { var runtimeLibraryPaths: [String] }
            var paths: Paths
        }
        let target = targetTriple.isEmpty ? [] : ["-target", targetTriple]
        guard let result = try? runProcess([swiftc, "-print-target-info"] + target), result.status == 0 else { return [] }
        return (try? JSONDecoder().decode(Info.self, from: Data(result.output.utf8)))?.paths.runtimeLibraryPaths ?? []
    }

    /// Relative paths in the file are relative to the file.
    public static func load(_ path: String) throws -> Toolchain {
        guard let data = FileManager.default.contents(atPath: path) else { throw SimBuildError("cannot read \(path)") }
        var toolchain = try JSONDecoder().decode(Toolchain.self, from: data)
        let base = absolute(path, relativeTo: FileManager.default.currentDirectoryPath).deletingLastPathComponent
        func tool(_ value: String) -> String { value.contains("/") ? absolute(value, relativeTo: base) : value }
        toolchain.swiftc = tool(toolchain.swiftc)
        toolchain.clang = tool(toolchain.clang)
        toolchain.clangxx = tool(toolchain.clangxx)
        toolchain.archiver = tool(toolchain.archiver)
        toolchain.hostSwift = tool(toolchain.hostSwift)
        toolchain.hostSwiftc = tool(toolchain.hostSwiftc)
        toolchain.moduleSearchPaths = toolchain.moduleSearchPaths.map { absolute($0, relativeTo: base) }
        func located(_ value: String) -> String { value.replacingOccurrences(of: "$(TOOLCHAIN_FILE_DIR)", with: base) }
        toolchain.objcToolchain = located(toolchain.objcToolchain)
        toolchain.fetchObjcToolchain = toolchain.fetchObjcToolchain.map(located)
        toolchain.xcodeGen = toolchain.xcodeGen.map(located)
        toolchain.bazelReader = toolchain.bazelReader.map(located)
        toolchain.sourceRewriter = toolchain.sourceRewriter.map {
            $0.replacingOccurrences(of: "$(TOOLCHAIN_FILE_DIR)", with: base)
        }
        if let program = toolchain.sourceRewriter.first { toolchain.sourceRewriter[0] = tool(program) }
        toolchain.metalCompiler = toolchain.metalCompiler.map { $0.replacingOccurrences(of: "$(TOOLCHAIN_FILE_DIR)", with: base) }
        if let program = toolchain.metalCompiler.first { toolchain.metalCompiler[0] = tool(program) }
        if !toolchain.compiledLibrarySupport.isEmpty {
            toolchain.compiledLibrarySupport = absolute(located(toolchain.compiledLibrarySupport), relativeTo: base)
        }
        toolchain.foundationSources = toolchain.foundationSources.map { absolute($0, relativeTo: base) }
        toolchain.modulePathsWhenImported = toolchain.modulePathsWhenImported.mapValues { $0.map { absolute($0, relativeTo: base) } }
        toolchain.linuxPackageModulePaths = toolchain.linuxPackageModulePaths.mapValues { $0.map { absolute($0, relativeTo: base) } }
        toolchain.frameworkSearchPaths = toolchain.frameworkSearchPaths.map { absolute($0, relativeTo: base) }
        toolchain.headerSearchPaths = toolchain.headerSearchPaths.map { absolute($0, relativeTo: base) }
        toolchain.librarySearchPaths = toolchain.librarySearchPaths.map { absolute($0, relativeTo: base) }
        toolchain.runtimeLibraryPaths = toolchain.runtimeLibraryPaths.map { absolute($0, relativeTo: base) }
        toolchain.environment = toolchain.environment.mapValues { $0.replacingOccurrences(of: "$(TOOLCHAIN_FILE_DIR)", with: base) }
        return toolchain
    }
}

public struct ProcessResult {
    public var status: Int32
    public var data: Data
    public var output: String
    public var errors: String
}

@discardableResult
public func runProcess(_ arguments: [String], directory: String? = nil, input: String? = nil) throws -> ProcessResult {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = arguments
    if let directory { process.currentDirectoryURL = URL(fileURLWithPath: directory) }
    let output = Pipe(), errors = Pipe()
    process.standardInput = input.flatMap(FileHandle.init(forReadingAtPath:)) ?? FileHandle.nullDevice
    process.standardOutput = output
    process.standardError = errors
    try process.run()
    // Both pipes are drained together so that neither can fill up and stall the child.
    nonisolated(unsafe) var errorData = Data()
    let group = DispatchGroup()
    let queue = DispatchQueue(label: "simbuild.stderr")
    group.enter()
    queue.async {
        errorData = errors.fileHandleForReading.readDataToEndOfFile()
        group.leave()
    }
    let outputData = output.fileHandleForReading.readDataToEndOfFile()
    group.wait()
    process.waitUntilExit()
    return ProcessResult(status: process.terminationStatus, data: outputData, output: String(decoding: outputData, as: UTF8.self),
                         errors: String(decoding: errorData, as: UTF8.self))
}
