import Foundation

public enum ProductKind: String, Codable, Sendable {
    case application, appExtension, framework, staticFramework, staticLibrary, dynamicLibrary
    case unitTestBundle, uiTestBundle, bundle, commandLineTool, aggregate
    /// Package targets: a module linked into whatever uses it, a compiler plugin, and code that is
    /// only available as a binary.
    case packageModule, macro, systemLibrary, binary, unsupported

    init(productType: String) {
        let prefix = "com.apple.product-type."
        switch productType.hasPrefix(prefix) ? String(productType.dropFirst(prefix.count)) : productType {
        case "application", "application.on-demand-install-capable", "application.messages": self = .application
        case "app-extension", "extensionkit-extension", "app-extension.messages",
             "app-extension.intents-service", "app-extension.messages-sticker-pack": self = .appExtension
        case "framework": self = .framework
        case "framework.static": self = .staticFramework
        case "library.static": self = .staticLibrary
        case "library.dynamic": self = .dynamicLibrary
        case "bundle.unit-test": self = .unitTestBundle
        case "bundle.ui-testing": self = .uiTestBundle
        case "bundle": self = .bundle
        case "tool": self = .commandLineTool
        default: self = .unsupported
        }
    }

    var isFramework: Bool { self == .framework || self == .staticFramework }
    /// Has a folder of its own that resources go into.
    var isWrapper: Bool {
        switch self {
        case .application, .appExtension, .framework, .staticFramework, .unitTestBundle, .uiTestBundle, .bundle: return true
        default: return false
        }
    }
    /// Code is folded into the binary of whatever depends on it.
    var linksStatically: Bool {
        switch self {
        case .staticFramework, .staticLibrary, .packageModule: return true
        default: return false
        }
    }
    var isDynamicCode: Bool { self == .framework || self == .dynamicLibrary }
    public var isTest: Bool { self == .unitTestBundle || self == .uiTestBundle }
}

public struct SourceFile: Codable, Equatable, Sendable {
    public var path: String
    public var flags: [String] = []
}

public struct HeaderFile: Codable, Equatable, Sendable {
    public enum Visibility: String, Codable, Sendable { case `public`, `private`, project }
    public var path: String
    public var visibility: Visibility
}

public struct ResourceFile: Codable, Equatable, Sendable {
    public var path: String
    /// The language folder this belongs in, such as `en` for `en.lproj`.
    public var region: String?
    /// Copy the file or folder exactly as it is.
    public var verbatim = false
    /// Folder inside the resources folder, for package resources that keep their layout.
    public var subfolder: String?
}

public struct CopyPhase: Codable, Sendable {
    public enum Item: Codable, Sendable, Equatable {
        case file(String)
        case product(String)
    }
    public var name: String
    /// Where to copy to, before settings are expanded.
    public var destination: String
    public var items: [Item]
}

public struct ScriptPhase: Codable, Sendable {
    public var name: String
    public var shell: String
    public var script: String
    public var inputs: [String]
    public var outputs: [String]
    public var inputFileLists: [String]
    public var outputFileLists: [String]
    public var alwaysOutOfDate: Bool
    /// Ran before the first Sources phase in the project file.
    public var beforeSources: Bool
    /// The script finds stand-ins for a Mac's tools.
    public var bringsTools = false
}

public struct PackageProductReference: Codable, Hashable, Sendable {
    public var product: String
    /// Package identity or name, when the project says which package it comes from.
    public var package: String?
}

public struct TargetDependency: Hashable, Sendable {
    public var id: String
    /// False for a target that only has to be built first.
    public var link: Bool
    /// A program that runs on this machine during the build, for a build tool plugin.
    public var host = false
}

public final class BuildTarget {
    public let id: String
    public let name: String
    public var kind: ProductKind
    /// The project file or package folder that defines this target.
    public let container: String
    public let settings: SettingsScope

    public var sources: [SourceFile] = []
    public var headers: [HeaderFile] = []
    /// Headers that the project only shows. As in Xcode, every target finds them by name.
    public var projectHeaders: [String] = []
    public var resources: [ResourceFile] = []
    public var copyPhases: [CopyPhase] = []
    public var scripts: [ScriptPhase] = []
    public var buildRulePatterns: [String] = []
    public var systemFrameworks: [String] = []
    /// Libraries and frameworks that already exist on disk.
    public var prebuiltLibraries: [String] = []
    public var dependencies: [TargetDependency] = []
    public var packageProducts: [PackageProductReference] = []

    /// Set for pods that are static libraries: a module map that has to be beside the library, with its umbrella header.
    var podModuleMap: (source: String, umbrella: String, destination: String)?

    /// Set for the C and Objective-C libraries of a Bazel workspace.
    var headerList: HeaderList?

    /// Set for package targets.
    public var package: PackageTargetInfo?
    /// Build tool plugins that make files for this target.
    var plugins: [String] = []
    /// Plugins that an Xcode project names. They become `plugins` once the packages have been read.
    var pluginProducts: [PackageProductReference] = []
    /// Where a compiled library or program was downloaded from.
    var binaryAddress: String?
    /// Files in a package target's folder that are not part of the build. Plugins may read them.
    var otherFiles: [String] = []
    /// Files whose bytes become constants in the code.
    var embedded: [String] = []
    /// The manifest names resources, whether or not the files are there.
    var namesResources = false

    init(id: String, name: String, kind: ProductKind, container: String, settings: SettingsScope) {
        self.id = id
        self.name = name
        self.kind = kind
        self.container = container
        self.settings = settings
    }

    public var moduleName: String { settings.string("PRODUCT_MODULE_NAME") }
    public var productName: String { settings.string("PRODUCT_NAME") }

    func addDependency(_ id: String, link: Bool) {
        if let index = dependencies.firstIndex(where: { $0.id == id && !$0.host }) {
            if link { dependencies[index].link = true }
        } else if id != self.id {
            dependencies.append(TargetDependency(id: id, link: link))
        }
    }
}

public struct PackageTargetInfo: Sendable {
    /// Name used for `package` access.
    public var identity: String
    /// Name in the manifest, which resource bundles are named after.
    public var name: String
    public var directory: String
    public var publicHeaders: String?
    /// Its headers are found as <Name/Header.h> too, as those of a framework are.
    public var headersAsFramework = false
    /// For the stand-in of a compiled library, whose module has the library's headers beside its Swift code.
    public var mixesHeaders = false
    public var defaultLocalization: String?
    /// SwiftPM tells the compiler which package a module belongs to only from tools version 5.9 on. Older packages may rely on that:
    /// swift-syntax 600 says `@retroactive` between its own modules.
    public var namesItself = true
}

public struct Scheme: Codable, Sendable {
    public var name: String
    public var configuration: String
    /// Target that the Run button launches.
    public var launchTarget: String?
    public var buildTargets: [String]
    public var launch = LaunchSettings()
}

/// What a scheme gives to the app that it runs.
public struct LaunchSettings: Codable, Sendable, Equatable {
    public var arguments: [String] = []
    public var environment: [String: String] = [:]
    /// The .storekit file with the products that the app can sell.
    public var storeKitFile: String?
    /// The target whose settings stand in for $(NAME) in the texts above.
    public var expansionTarget: String?
    public init() {}
}

/// Everything that was read, with dependencies resolved to target ids.
public final class BuildGraph {
    public internal(set) var targets: [String: BuildTarget] = [:]
    public internal(set) var order: [String] = []
    public internal(set) var schemes: [Scheme] = []

    /// What a target is started with: by the scheme with this name, or else by the target's own, which Xcode names after it.
    public func launchSettings(scheme name: String?, target id: String) -> LaunchSettings {
        let short = targets[id]?.name
        guard var found = schemes.first(where: { $0.name == name ?? short && (name != nil || $0.launchTarget == id) })?.launch else { return LaunchSettings() }
        if let settings = (found.expansionTarget.flatMap { try? target(named: $0) } ?? targets[id])?.settings {
            found.arguments = found.arguments.map(settings.expand)
            found.environment = found.environment.mapValues(settings.expand)
        }
        // One line of the list can hold several, as in a shell.
        found.arguments = found.arguments.flatMap(splitWords)
        return found
    }
    var plugins: [String: BuildToolPlugin] = [:]
    var packages: [String: PackageSummary] = [:]
    public let diagnostics: Diagnostics

    init(diagnostics: Diagnostics) { self.diagnostics = diagnostics }

    func add(_ target: BuildTarget) {
        if targets.updateValue(target, forKey: target.id) == nil { order.append(target.id) }
    }

    public var allTargets: [BuildTarget] { order.compactMap { targets[$0] } }

    /// The apps of a project, without App Clips and others that are part of another app.
    public var startingApps: [BuildTarget] {
        let apps = allTargets.filter { $0.kind == .application }, inner = Set(apps.flatMap { $0.dependencies.map(\.id) })
        return apps.filter { !inner.contains($0.id) }
    }

    /// Targets needed to build `roots`, dependencies first.
    public func closure(of roots: [String]) throws -> [BuildTarget] {
        var result: [BuildTarget] = []
        var state: [String: Bool] = [:]
        func visit(_ id: String, trail: [String]) throws {
            if state[id] == true { return }
            if state[id] == false {
                throw SimBuildError("targets depend on each other: " + (trail + [id]).joined(separator: " -> "))
            }
            guard let target = targets[id] else { return }
            state[id] = false
            for dependency in target.dependencies { try visit(dependency.id, trail: trail + [id]) }
            state[id] = true
            result.append(target)
        }
        for root in roots { try visit(root, trail: []) }
        return result
    }

    /// Finds a target by id, or by name when only one has that name.
    public func target(named name: String) throws -> BuildTarget {
        if let exact = targets[name] { return exact }
        let matches = allTargets.filter { $0.name == name }
        // A project target is what people mean when a package has one with the same name.
        let preferred = matches.filter { $0.package == nil }
        switch (matches.count, preferred.count) {
        case (1, _): return matches[0]
        case (_, 1): return preferred[0]
        case (0, _): throw SimBuildError("no target named '\(name)'")
        default: throw SimBuildError("'\(name)' is ambiguous: " + matches.map(\.id).joined(separator: ", "))
        }
    }
}
