import Foundation

// Previews only have to compile: nothing asks for them outside Xcode.

@MainActor @preconcurrency public protocol PreviewProvider {
    associatedtype Previews: View
    @ViewBuilder static var previews: Previews { get }
    static var platform: PreviewPlatform? { get }
}
extension PreviewProvider { public static var platform: PreviewPlatform? { nil } }
public enum PreviewPlatform: Sendable { case iOS, macOS, tvOS, watchOS }
public enum PreviewLayout: Sendable { case device, sizeThatFits, fixed(width: CGFloat, height: CGFloat) }
public struct PreviewDevice: RawRepresentable, ExpressibleByStringLiteral, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral value: String) { rawValue = value }
}
/// What a preview is shown in, such as a widget of one size
public protocol PreviewContext { subscript<Key: PreviewContextKey>(key: Key.Type) -> Key.Value { get } }
public protocol PreviewContextKey { associatedtype Value; static var defaultValue: Value { get } }
public struct InterfaceOrientation: Hashable, CaseIterable, Sendable {
    let name: String
    public static let portrait = Self(name: "portrait"), portraitUpsideDown = Self(name: "portraitUpsideDown"), landscapeLeft = Self(name: "landscapeLeft"), landscapeRight = Self(name: "landscapeRight")
    public static let allCases = [portrait, portraitUpsideDown, landscapeLeft, landscapeRight]
}
extension View {
    nonisolated public func previewLayout(_ value: PreviewLayout) -> some View { self }
    nonisolated public func previewDevice(_ value: PreviewDevice?) -> some View { self }
    nonisolated public func previewContext<C: PreviewContext>(_ value: C) -> some View { self }
    nonisolated public func previewDisplayName(_ value: String?) -> some View { self }
    nonisolated public func previewInterfaceOrientation(_ value: InterfaceOrientation) -> some View { self }
}
