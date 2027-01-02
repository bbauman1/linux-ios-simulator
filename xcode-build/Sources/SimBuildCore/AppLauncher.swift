import Foundation

/// Starts a built app with its own home folder, as iOS does.
public struct AppLauncher {
    public var executable: String
    /// The app's home folder. Kept between runs, so that saved data is still there.
    public var container: String
    public var toolchain: Toolchain

    private static let marker = ".simbuild-container"

    public init(product: BuiltProduct, dataFolder: String, toolchain: Toolchain) throws {
        guard product.kind == .application, let executable = product.executable else {
            throw SimBuildError("\(product.target) is not an app that can be run")
        }
        self.executable = executable
        container = dataFolder
        self.toolchain = toolchain
    }

    /// Creates the folders that iOS promises. With `reset`, removes what earlier runs saved.
    public func prepareContainer(reset: Bool = false, shared: Bool = false) throws {
        let files = FileManager.default
        let marker = container.appending(path: Self.marker)
        if reset, files.fileExists(atPath: container) {
            // --data can name any folder, so only empty one that was made here.
            guard files.fileExists(atPath: marker) else {
                throw SimBuildError("not resetting \(container), because simbuild did not create it")
            }
            try files.removeItem(atPath: container)
        }
        let isNew = !files.fileExists(atPath: container)
        for folder in ["Documents", "Library/Caches", "Library/Preferences", "tmp"] {
            try files.createDirectory(atPath: container.appending(path: folder), withIntermediateDirectories: true)
        }
        // The app may be running, and need its fonts.
        if !shared { try? files.removeItem(atPath: fontFolder) }
        for name in appFonts {
            let font = executable.deletingLastPathComponent.appending(path: name), link = fontFolder.appending(path: name)
            guard files.fileExists(atPath: font), !shared || !files.fileExists(atPath: link) else { continue }
            try files.createDirectory(atPath: link.deletingLastPathComponent, withIntermediateDirectories: true)
            try files.createSymbolicLink(atPath: link, withDestinationPath: font)
        }
        if isNew { try Data().write(to: URL(fileURLWithPath: marker)) }
    }

    /// Links to the fonts that Info.plist lists. iOS loads those before the app starts, and no others from the app.
    private var fontFolder: String { container.appending(path: ".simbuild-fonts") }

    private var appFonts: [String] {
        let path = executable.deletingLastPathComponent.appending(path: "Info.plist")
        guard let data = FileManager.default.contents(atPath: path),
              let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return [] }
        // Xcode leaves an empty line in the list easily, and a font can be there twice.
        return Set(info["UIAppFonts"] as? [String] ?? []).filter { !$0.isEmpty && !$0.split(separator: "/").contains("..") }.sorted()
    }

    public func environment(_ inherited: [String: String], scheme: LaunchSettings = LaunchSettings()) -> [String: String] {
        // The scheme's variables are defaults too. Those that tell this computer where things are stay as they are.
        var result = scheme.environment.merging(inherited) { $1 }
        if let file = scheme.storeKitFile, inherited["SIMULATOR_STOREKIT_CONFIG"] == nil { result["SIMULATOR_STOREKIT_CONFIG"] = file }
        // What the toolchain file says is a default, so that a single run can differ.
        for (name, value) in toolchain.environment where result[name] == nil { result[name] = value }
        let libraries = (inherited["LD_LIBRARY_PATH"] ?? "").split(separator: ":").map(String.init)
            + toolchain.librarySearchPaths + toolchain.runtimeLibraryPaths + toolchain.swiftLibraryPaths
        if !libraries.isEmpty { result["LD_LIBRARY_PATH"] = libraries.joined(separator: ":") }
        if FileManager.default.fileExists(atPath: fontFolder) {
            result["SIMRENDER_FONT_PATH"] = (result["SIMRENDER_FONT_PATH"] ?? "/usr/share/fonts") + ":" + fontFolder
        }
        // Another date for the device, see viewer/clock/simdate.c. Found through LD_LIBRARY_PATH.
        if let date = result["SIM_DATE"], !date.isEmpty { result["LD_PRELOAD"] = (inherited["LD_PRELOAD"].map { $0 + ":" } ?? "") + "libsimdate.so" }
        result["HOME"] = container
        result["CFFIXED_USER_HOME"] = container
        result["TMPDIR"] = container.appending(path: "tmp")
        // Where Foundation on Linux looks for Application Support, caches and preferences.
        result["XDG_DATA_HOME"] = container.appending(path: "Library/Application Support")
        result["XDG_CACHE_HOME"] = container.appending(path: "Library/Caches")
        result["XDG_CONFIG_HOME"] = container.appending(path: "Library/Preferences")
        return result
    }

    /// Runs the program and returns its exit code. A crash counts as 128 plus the signal, as in a shell.
    public func wait(arguments: [String], extra: [String: String] = [:]) throws -> Int32 {
        Self.makeRoomForDeepViews()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = environment(ProcessInfo.processInfo.environment).merging(extra) { $1 }
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        try process.run()
        process.waitUntilExit()
        return process.terminationReason == .uncaughtSignal ? 128 + process.terminationStatus : process.terminationStatus
    }

    /// Replaces this process with the app, so that signals and the exit code are the app's own.
    public func start(arguments: [String], scheme: LaunchSettings = LaunchSettings()) throws -> Never {
        let variables = environment(ProcessInfo.processInfo.environment, scheme: scheme).map { "\($0.key)=\($0.value)" }
        Self.makeRoomForDeepViews()
        // As on iOS, where an app starts at the root of the file system.
        _ = chdir("/")
        var argv: [UnsafeMutablePointer<CChar>?] = ([executable] + arguments).map { strdup($0) } + [nil]
        var envp: [UnsafeMutablePointer<CChar>?] = variables.map { strdup($0) } + [nil]
        execve(executable, &argv, &envp)
        throw SimBuildError("cannot start \(executable): \(String(cString: strerror(errno)))")
    }

    /// Lets the main thread of programs started from here use 64 MB of stack. SwiftUI updates a view inside its parent's
    /// update, and the screens of large apps need more than the 8 MB that Linux gives. Memory is only taken when it is used.
    static func makeRoomForDeepViews() {
        var limit = rlimit()
        guard getrlimit(__rlimit_resource_t(RLIMIT_STACK.rawValue), &limit) == 0 else { return }
        let wanted = min(rlim_t(64 << 20), limit.rlim_max)
        guard limit.rlim_cur < wanted else { return }
        limit.rlim_cur = wanted
        setrlimit(__rlimit_resource_t(RLIMIT_STACK.rawValue), &limit)
    }
}
