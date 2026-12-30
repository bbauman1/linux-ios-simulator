import Foundation

// Rotors are lists that VoiceOver steps through. VoiceOver doesn't run here, so the content is accepted and not used.

@MainActor @preconcurrency public protocol AccessibilityRotorContent {
    associatedtype Body: AccessibilityRotorContent
    @AccessibilityRotorContentBuilder var body: Body { get }
}
extension Never: AccessibilityRotorContent {}
extension AccessibilityRotorContent where Body == Never { public var body: Never { fatalError() } }
public struct AccessibilityRotorEntry<ID: Hashable>: AccessibilityRotorContent {
    public typealias Body = Never
    nonisolated public init(_ label: Text, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    nonisolated public init(_ label: Text, _ id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    @_disfavoredOverload nonisolated public init<L: StringProtocol>(_ label: L, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    @_disfavoredOverload nonisolated public init<L: StringProtocol>(_ label: L, _ id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
}
extension AccessibilityRotorEntry where ID == Never {
    nonisolated public init(_ label: Text? = nil, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) {}
}
extension ForEach: AccessibilityRotorContent where Content: AccessibilityRotorContent { public typealias Body = Never }
public struct _RotorContent: AccessibilityRotorContent { public typealias Body = Never }
@resultBuilder public struct AccessibilityRotorContentBuilder {
    public static func buildExpression<C: AccessibilityRotorContent>(_ content: C) -> C { content }
    public static func buildBlock<C: AccessibilityRotorContent>(_ content: C) -> C { content }
    @_disfavoredOverload public static func buildBlock<each C: AccessibilityRotorContent>(_ content: repeat each C) -> _RotorContent { .init() }
    public static func buildIf<C: AccessibilityRotorContent>(_ content: C?) -> _RotorContent { .init() }
    public static func buildEither<C: AccessibilityRotorContent>(first: C) -> _RotorContent { .init() }
    public static func buildEither<C: AccessibilityRotorContent>(second: C) -> _RotorContent { .init() }
    public static func buildLimitedAvailability<C: AccessibilityRotorContent>(_ content: C) -> _RotorContent { .init() }
}
public enum AccessibilityHeadingLevel: UInt, Sendable { case unspecified, h1, h2, h3, h4, h5, h6 }
public struct AccessibilitySystemRotor: Sendable {
    public static func links(visited: Bool) -> Self { .init() }
    public static func headings(level: AccessibilityHeadingLevel) -> Self { .init() }
    public static let links = Self(), headings = Self(), boldText = Self(), italicText = Self(), underlineText = Self(), misspelledWords = Self()
    public static let images = Self(), textFields = Self(), tables = Self(), lists = Self(), landmarks = Self()
}
extension View {
    nonisolated public func accessibilityRotor<C: AccessibilityRotorContent>(_ label: Text, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    nonisolated public func accessibilityRotor<C: AccessibilityRotorContent>(_ rotor: AccessibilitySystemRotor, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    nonisolated public func accessibilityRotor<C: AccessibilityRotorContent>(_ label: LocalizedStringKey, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityRotor<L: StringProtocol, C: AccessibilityRotorContent>(_ label: L, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    nonisolated public func accessibilityRotorEntry<ID: Hashable>(id: ID, in namespace: Namespace.ID) -> some View { self }
}
