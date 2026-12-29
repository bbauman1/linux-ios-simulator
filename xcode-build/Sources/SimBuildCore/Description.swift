import Foundation

/// What `simbuild describe` prints.
public struct TargetDescription: Codable {
    public struct Dependency: Codable { public var target: String; public var link: Bool }
    public var id: String
    public var name: String
    public var kind: ProductKind
    public var container: String
    public var productName: String
    public var moduleName: String
    public var bundleIdentifier: String
    public var deploymentTarget: String
    public var swiftVersion: String
    public var sources: [SourceFile]
    public var headers: [HeaderFile]
    public var resources: [ResourceFile]
    public var copyPhases: [CopyPhase]
    public var scripts: [ScriptPhase]
    public var systemFrameworks: [String]
    public var prebuiltLibraries: [String]
    public var dependencies: [Dependency]
    public var packageProducts: [PackageProductReference]

    public init(_ target: BuildTarget) {
        id = target.id
        name = target.name
        kind = target.kind
        container = target.container
        productName = target.productName
        moduleName = target.moduleName
        bundleIdentifier = target.settings.string("PRODUCT_BUNDLE_IDENTIFIER")
        deploymentTarget = target.settings.string("IPHONEOS_DEPLOYMENT_TARGET")
        swiftVersion = target.settings.string("SWIFT_VERSION")
        sources = target.sources
        headers = target.headers
        resources = target.resources
        copyPhases = target.copyPhases
        scripts = target.scripts
        systemFrameworks = target.systemFrameworks
        prebuiltLibraries = target.prebuiltLibraries
        dependencies = target.dependencies.map { Dependency(target: $0.id, link: $0.link) }
        packageProducts = target.packageProducts
    }
}

public func jsonText<T: Encodable>(_ value: T) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    return String(decoding: try encoder.encode(value), as: UTF8.self)
}
