import Foundation

// More of what only assistive apps use. It compiles and changes nothing, as in Accessibility.swift.

public enum AccessibilityHeadingLevel: UInt, Sendable { case unspecified, h1, h2, h3, h4, h5, h6 }
public enum AccessibilityLabeledPairRole: Hashable, Sendable { case label, content }
public struct AccessibilityTextContentType: Hashable, Sendable {
    let name: String
    public static let plain = Self(name: "plain"), console = Self(name: "console"), fileSystem = Self(name: "fileSystem"), messaging = Self(name: "messaging"), narrative = Self(name: "narrative")
    public static let sourceCode = Self(name: "sourceCode"), spreadsheet = Self(name: "spreadsheet"), wordProcessing = Self(name: "wordProcessing")
}
public struct AccessibilityDirectTouchOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let silentOnTouch = Self(rawValue: 1), requiresActivation = Self(rawValue: 2)
}
public struct AccessibilityTechnologies: SetAlgebra, Sendable {
    private var kinds: Set<Int> = []
    public init() {}
    private init(_ kind: Int) { kinds = [kind] }
    public static let voiceOver = Self(1), switchControl = Self(2)
    public func contains(_ member: Self) -> Bool { member.kinds.isSubset(of: kinds) }
    public func union(_ other: Self) -> Self { var s = self; s.formUnion(other); return s }
    public func intersection(_ other: Self) -> Self { var s = self; s.formIntersection(other); return s }
    public func symmetricDifference(_ other: Self) -> Self { var s = self; s.formSymmetricDifference(other); return s }
    public mutating func insert(_ new: Self) -> (inserted: Bool, memberAfterInsert: Self) { let isNew = !contains(new); formUnion(new); return (isNew, new) }
    public mutating func remove(_ member: Self) -> Self? { let had = contains(member); kinds.subtract(member.kinds); return had ? member : nil }
    public mutating func update(with new: Self) -> Self? { let had = contains(new); formUnion(new); return had ? new : nil }
    public mutating func formUnion(_ other: Self) { kinds.formUnion(other.kinds) }
    public mutating func formIntersection(_ other: Self) { kinds.formIntersection(other.kinds) }
    public mutating func formSymmetricDifference(_ other: Self) { kinds.formSymmetricDifference(other.kinds) }
}
public struct AccessibilityCustomContentKey: Equatable, Sendable {
    let id: String
    nonisolated public init(_ label: Text, id: String) { self.id = id }
    nonisolated public init(_ labelKey: LocalizedStringKey, id: String) { self.id = id }
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ labelKey: S, id: String) { self.id = id }
    nonisolated public init(_ labelKey: LocalizedStringKey) { id = labelKey.key }
}
public struct AccessibilitySystemRotor: Hashable, Sendable {
    let name: String
    public static func links(visited: Bool) -> Self { Self(name: visited ? "visitedLinks" : "unvisitedLinks") }
    public static func headings(level: AccessibilityHeadingLevel) -> Self { Self(name: "heading\(level.rawValue)") }
    public static var links: Self { Self(name: "links") }
    public static var headings: Self { Self(name: "headings") }
    public static var boldText: Self { Self(name: "boldText") }
    public static var italicText: Self { Self(name: "italicText") }
    public static var underlineText: Self { Self(name: "underlineText") }
    public static var misspelledWords: Self { Self(name: "misspelledWords") }
    public static var images: Self { Self(name: "images") }
    public static var textFields: Self { Self(name: "textFields") }
    public static var tables: Self { Self(name: "tables") }
    public static var lists: Self { Self(name: "lists") }
    public static var landmarks: Self { Self(name: "landmarks") }
}
@MainActor @preconcurrency public protocol AccessibilityRotorContent {
    associatedtype Body: AccessibilityRotorContent
    @AccessibilityRotorContentBuilder var body: Body { get }
}
extension Never: AccessibilityRotorContent {}
extension AccessibilityRotorContent where Body == Never { public var body: Never { fatalError("\(Self.self) has no body") } }
public struct AccessibilityRotorEntry<ID: Hashable>: AccessibilityRotorContent {
    public typealias Body = Never
    nonisolated public init(_ label: Text, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    nonisolated public init(_ label: Text, _ id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    nonisolated public init(_ labelKey: LocalizedStringKey, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    nonisolated public init(_ labelKey: LocalizedStringKey, _ id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ label: S, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ label: S, _ id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
}
extension AccessibilityRotorEntry where ID == Never {
    nonisolated public init(_ label: Text?, textRange: Range<String.Index>, prepare: @escaping () -> Void = {}) {}
}
public struct _RotorContents: AccessibilityRotorContent { public typealias Body = Never; nonisolated init() {} }
extension ForEach: AccessibilityRotorContent where Content: AccessibilityRotorContent { public var body: Never { fatalError("ForEach has no body") } }
extension Optional: AccessibilityRotorContent where Wrapped: AccessibilityRotorContent { public var body: Never { fatalError("Optional has no body") } }
@resultBuilder public struct AccessibilityRotorContentBuilder {
    public static func buildExpression<C: AccessibilityRotorContent>(_ content: C) -> C { content }
    public static func buildBlock() -> _RotorContents { .init() }
    public static func buildBlock<C: AccessibilityRotorContent>(_ content: C) -> C { content }
    @_disfavoredOverload public static func buildBlock<each C: AccessibilityRotorContent>(_ content: repeat each C) -> _RotorContents { .init() }
    public static func buildIf<C: AccessibilityRotorContent>(_ content: C?) -> C? { content }
    public static func buildEither<C: AccessibilityRotorContent>(first: C) -> _RotorContents { .init() }
    public static func buildEither<C: AccessibilityRotorContent>(second: C) -> _RotorContents { .init() }
    public static func buildLimitedAvailability<C: AccessibilityRotorContent>(_ content: C) -> _RotorContents { .init() }
}
extension View {
    nonisolated public func accessibilityHeading(_ level: AccessibilityHeadingLevel) -> some View { self }
    nonisolated public func accessibilityTextContentType(_ value: AccessibilityTextContentType) -> some View { self }
    nonisolated public func accessibilityDirectTouch(_ isDirectTouchArea: Bool = true, options: AccessibilityDirectTouchOptions = []) -> some View { self }
    nonisolated public func accessibilityLabeledPair<ID: Hashable>(role: AccessibilityLabeledPairRole, id: ID, in namespace: Namespace.ID) -> some View { self }
    nonisolated public func accessibilityDragPoint(_ point: UnitPoint, description: Text, isEnabled: Bool = true) -> some View { self }
    nonisolated public func accessibilityDragPoint(_ point: UnitPoint, description: LocalizedStringKey, isEnabled: Bool = true) -> some View { self }
    nonisolated public func accessibilityDropPoint(_ point: UnitPoint, description: Text, isEnabled: Bool = true) -> some View { self }
    nonisolated public func accessibilityDropPoint(_ point: UnitPoint, description: LocalizedStringKey, isEnabled: Bool = true) -> some View { self }
    nonisolated public func accessibilityScrollStatus(_ status: Text, isEnabled: Bool = true) -> some View { self }
    nonisolated public func accessibilityScrollStatus(_ status: LocalizedStringKey, isEnabled: Bool = true) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityScrollStatus<S: StringProtocol>(_ status: S, isEnabled: Bool = true) -> some View { self }
    nonisolated public func accessibilityDefaultFocus<V: Hashable>(_ binding: AccessibilityFocusState<V>.Binding, _ value: V) -> some View { self }
    nonisolated public func accessibilityRotorEntry<ID: Hashable>(id: ID, in namespace: Namespace.ID) -> some View { self }
    nonisolated public func accessibilityRotor<C: AccessibilityRotorContent>(_ systemRotor: AccessibilitySystemRotor, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    nonisolated public func accessibilityRotor<C: AccessibilityRotorContent>(_ label: Text, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    nonisolated public func accessibilityRotor<C: AccessibilityRotorContent>(_ labelKey: LocalizedStringKey, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityRotor<S: StringProtocol, C: AccessibilityRotorContent>(_ label: S, @AccessibilityRotorContentBuilder entries: @escaping () -> C) -> some View { self }
    nonisolated public func accessibilityRotor<Entry: Identifiable>(_ systemRotor: AccessibilitySystemRotor, entries: [Entry], entryLabel: KeyPath<Entry, String>) -> some View { self }
    nonisolated public func accessibilityRotor<Entry: Identifiable>(_ label: Text, entries: [Entry], entryLabel: KeyPath<Entry, String>) -> some View { self }
    nonisolated public func accessibilityRotor<Entry: Identifiable>(_ labelKey: LocalizedStringKey, entries: [Entry], entryLabel: KeyPath<Entry, String>) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityRotor<S: StringProtocol, Entry: Identifiable>(_ labelKey: S, entries: [Entry], entryLabel: KeyPath<Entry, String>) -> some View { self }
    nonisolated public func accessibilityRotor<Entry, ID: Hashable>(_ systemRotor: AccessibilitySystemRotor, entries: [Entry], entryID: KeyPath<Entry, ID>, entryLabel: KeyPath<Entry, String>) -> some View { self }
    nonisolated public func accessibilityRotor<Entry, ID: Hashable>(_ label: Text, entries: [Entry], entryID: KeyPath<Entry, ID>, entryLabel: KeyPath<Entry, String>) -> some View { self }
    nonisolated public func accessibilityRotor<Entry, ID: Hashable>(_ labelKey: LocalizedStringKey, entries: [Entry], entryID: KeyPath<Entry, ID>, entryLabel: KeyPath<Entry, String>) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityRotor<S: StringProtocol, Entry, ID: Hashable>(_ labelKey: S, entries: [Entry], entryID: KeyPath<Entry, ID>, entryLabel: KeyPath<Entry, String>) -> some View { self }
    nonisolated public func accessibilityRotor(_ systemRotor: AccessibilitySystemRotor, textRanges: [Range<String.Index>]) -> some View { self }
    nonisolated public func accessibilityRotor(_ label: Text, textRanges: [Range<String.Index>]) -> some View { self }
    nonisolated public func accessibilityRotor(_ labelKey: LocalizedStringKey, textRanges: [Range<String.Index>]) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityRotor<S: StringProtocol>(_ labelKey: S, textRanges: [Range<String.Index>]) -> some View { self }
}
extension Text {
    nonisolated public func accessibilityHeading(_ level: AccessibilityHeadingLevel) -> Text { self }
    nonisolated public func accessibilityTextContentType(_ value: AccessibilityTextContentType) -> Text { self }
}
#if canImport(Accessibility)
extension View {
    nonisolated public func accessibilityCustomContent(_ key: AccessibilityCustomContentKey, _ value: Text?, importance: AXCustomContent.Importance = .default) -> some View { self }
    nonisolated public func accessibilityCustomContent(_ key: AccessibilityCustomContentKey, _ valueKey: LocalizedStringKey, importance: AXCustomContent.Importance = .default) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityCustomContent<V: StringProtocol>(_ key: AccessibilityCustomContentKey, _ value: V, importance: AXCustomContent.Importance = .default) -> some View { self }
    nonisolated public func accessibilityCustomContent(_ label: Text, _ value: Text, importance: AXCustomContent.Importance = .default) -> some View { self }
    nonisolated public func accessibilityCustomContent(_ labelKey: LocalizedStringKey, _ value: Text, importance: AXCustomContent.Importance = .default) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityCustomContent<S: StringProtocol>(_ labelKey: S, _ value: Text, importance: AXCustomContent.Importance = .default) -> some View { self }
    nonisolated public func accessibilityCustomContent(_ labelKey: LocalizedStringKey, _ valueKey: LocalizedStringKey, importance: AXCustomContent.Importance = .default) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityCustomContent<S: StringProtocol>(_ labelKey: S, _ valueKey: S, importance: AXCustomContent.Importance = .default) -> some View { self }
    @_disfavoredOverload nonisolated public func accessibilityCustomContent<V: StringProtocol>(_ labelKey: LocalizedStringKey, _ value: V, importance: AXCustomContent.Importance = .default) -> some View { self }
}
#endif
extension ForEach where Content: AccessibilityRotorContent {
    @_disfavoredOverload public init(_ data: Data, @AccessibilityRotorContentBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data: data, content: content, id: { $0.id }) }
    @_disfavoredOverload public init(_ data: Data, id: KeyPath<Data.Element, ID>, @AccessibilityRotorContentBuilder content: @escaping (Data.Element) -> Content) { self.init(data: data, content: content, id: { $0[keyPath: id] }) }
}
#if canImport(FoundationAdditions)
import FoundationAdditions
extension AccessibilityRotorEntry {
    nonisolated public init(_ label: LocalizedStringResource, id: ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
    nonisolated public init(_ label: LocalizedStringResource, id: ID, in namespace: Namespace.ID, textRange: Range<String.Index>? = nil, prepare: @escaping () -> Void = {}) {}
}
#endif
