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
@MainActor @preconcurrency public struct PreviewTrait<T>: Sendable {
    nonisolated init() {}
    public static func fixedLayout(width: CGFloat, height: CGFloat) -> Self { .init() }
}
extension PreviewTrait where T == Preview.ViewTraits {
    public static var defaultLayout: Self { .init() }
    public static var sizeThatFitsLayout: Self { .init() }
    public static var portrait: Self { .init() }
    public static var portraitUpsideDown: Self { .init() }
    public static var landscapeLeft: Self { .init() }
    public static var landscapeRight: Self { .init() }
}
public protocol PreviewRegistry {
    static var fileID: String { get }
    static var line: Int { get }
    static var column: Int { get }
    @MainActor static func makePreview() throws -> Preview
}
