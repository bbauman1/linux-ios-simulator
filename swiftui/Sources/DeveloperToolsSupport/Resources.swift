import Foundation

/// An image of an asset catalog, as Xcode's generated symbols name it.
public struct ImageResource: Hashable, @unchecked Sendable {
    @_spi(Host) public let name: String, bundle: Bundle
    public init(name: String, bundle: Bundle) { (self.name, self.bundle) = (name, bundle) }
}
/// A color of an asset catalog, as Xcode's generated symbols name it.
public struct ColorResource: Hashable, @unchecked Sendable {
    @_spi(Host) public let name: String, bundle: Bundle
    public init(name: String, bundle: Bundle) { (self.name, self.bundle) = (name, bundle) }
}

/// What `#Preview` stands for. Apps that look for their own previews find none here, because nothing registers them.
public struct Preview { public struct ViewTraits: Sendable {} }
public protocol PreviewRegistry {
    static var fileID: String { get }
    static var line: Int { get }
    static var column: Int { get }
    @MainActor static func makePreview() throws -> Preview
}
