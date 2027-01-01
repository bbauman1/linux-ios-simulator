import Foundation

// Rules for the attributes that a text or a text editor may have.

public protocol AttributedTextFormattingDefinition<Scope> {
    associatedtype Scope: AttributeScope
    associatedtype Body: AttributedTextFormattingDefinition
    typealias ValueConstraint = AttributedTextFormatting.ValueConstraint
    @AttributedTextFormatting.DefinitionBuilder<Scope> var body: Body { get }
    func _constrain(_ attributes: inout AttributeContainer)
}
extension AttributedTextFormattingDefinition {
    public func _constrain(_ attributes: inout AttributeContainer) { body._constrain(&attributes) }
    /// Changes the attributes that the definition doesn't allow.
    public func constrain(_ container: inout AttributeContainer) { _constrain(&container) }
}
extension Never: AttributedTextFormattingDefinition {
    public typealias Scope = AttributeScopes.SwiftUIAttributes
    public func _constrain(_ attributes: inout AttributeContainer) {}
}

extension Optional: AttributedTextFormattingDefinition where Wrapped: AttributedTextFormattingDefinition {
    public typealias Scope = Wrapped.Scope
    public var body: Never { return fatalError("An optional definition has no body") }
    public func _constrain(_ attributes: inout AttributeContainer) { self?._constrain(&attributes) }
}

public protocol AttributedTextValueConstraint: AttributedTextFormattingDefinition, Hashable, Sendable where Body == Never {
    associatedtype AttributeKey: AttributedStringKey where AttributeKey.Value: Sendable
    typealias Attributes = AttributedTextFormatting.AttributeContainerProxy<Scope, AttributeKey>
    func constrain(_ container: inout Attributes)
}
extension AttributedTextValueConstraint {
    public var body: Never { return fatalError("A constraint has no body") }
    public func _constrain(_ attributes: inout AttributeContainer) {
        var proxy = Attributes(container: attributes)
        constrain(&proxy)
        attributes = proxy.container
    }
}

public enum AttributedTextFormatting {
    /// Shows all attributes, and lets only `Attribute` be changed.
    @dynamicMemberLookup public struct AttributeContainerProxy<Scope: AttributeScope, Attribute: AttributedStringKey>: Sendable where Attribute.Value: Sendable {
        var container: AttributeContainer
        public subscript(_ key: Attribute.Type) -> Attribute.Value? { get { container[key] } set { container[key] = newValue } }
        public subscript(dynamicMember keyPath: KeyPath<Scope, Attribute>) -> Attribute.Value? { get { container[Attribute.self] } set { container[Attribute.self] = newValue } }
        /// The attributes of a scope inside this one, such as `foundation`.
        @dynamicMemberLookup public struct Scoped<Subscope: AttributeScope>: Sendable {
            var container: AttributeContainer
            public subscript(dynamicMember keyPath: KeyPath<Subscope, Attribute>) -> Attribute.Value? { get { container[Attribute.self] } set { container[Attribute.self] = newValue } }
            @_disfavoredOverload public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<Subscope, T>) -> T.Value? where T.Value: Sendable { container[T.self] }
        }
        public subscript<S: AttributeScope>(dynamicMember keyPath: KeyPath<Scope, S.Type>) -> Scoped<S> { get { Scoped(container: container) } set { container = newValue.container } }
        @_disfavoredOverload public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<Scope, T>) -> T.Value? where T.Value: Sendable { container[T.self] }
    }
    public struct ValueConstraint<Scope: AttributeScope, AttributeKey: AttributedStringKey>: AttributedTextValueConstraint where AttributeKey.Value: Sendable {
        let values: Set<AttributeKey.Value?>, fallback: AttributeKey.Value?
        public init(for key: KeyPath<Scope, AttributeKey>, values: Set<AttributeKey.Value?>, default fallback: AttributeKey.Value?) { (self.values, self.fallback) = (values, fallback) }
        public func constrain(_ container: inout AttributeContainerProxy<Scope, AttributeKey>) { if !values.contains(container[AttributeKey.self]) { container[AttributeKey.self] = fallback } }
    }
    public struct EmptyDefinition<Scope: AttributeScope>: AttributedTextFormattingDefinition {
        public init() {}
        public var body: Never { return fatalError("An empty definition has no body") }
        public func _constrain(_ attributes: inout AttributeContainer) {}
    }
    public struct TupleDefinition<Scope: AttributeScope, each Definition: AttributedTextFormattingDefinition>: AttributedTextFormattingDefinition {
        let definitions: (repeat each Definition)
        public var body: Never { return fatalError("Several definitions have no body") }
        public func _constrain(_ attributes: inout AttributeContainer) { repeat (each definitions)._constrain(&attributes) }
    }
    public struct AnyDefinition<Scope: AttributeScope>: AttributedTextFormattingDefinition {
        let apply: (inout AttributeContainer) -> Void
        public init<D: AttributedTextFormattingDefinition>(_ definition: D) where D.Scope == Scope { apply = { definition._constrain(&$0) } }
        public var body: Never { return fatalError("A definition of any type has no body") }
        public func _constrain(_ attributes: inout AttributeContainer) { apply(&attributes) }
    }
    @resultBuilder public struct DefinitionBuilder<Scope: AttributeScope> {
        public static func buildExpression<D: AttributedTextFormattingDefinition>(_ definition: D) -> D where D.Scope == Scope { definition }
        public static func buildBlock() -> EmptyDefinition<Scope> { EmptyDefinition() }
        public static func buildIf<D: AttributedTextFormattingDefinition>(_ definition: D?) -> D? where D.Scope == Scope { definition }
        public static func buildEither<D: AttributedTextFormattingDefinition>(first definition: D) -> AnyDefinition<Scope> where D.Scope == Scope { AnyDefinition(definition) }
        public static func buildEither<D: AttributedTextFormattingDefinition>(second definition: D) -> AnyDefinition<Scope> where D.Scope == Scope { AnyDefinition(definition) }
        public static func buildLimitedAvailability<D: AttributedTextFormattingDefinition>(_ definition: D) -> AnyDefinition<Scope> where D.Scope == Scope { AnyDefinition(definition) }
        public static func buildBlock<D: AttributedTextFormattingDefinition>(_ definition: D) -> D where D.Scope == Scope { definition }
        @_disfavoredOverload public static func buildBlock<each D: AttributedTextFormattingDefinition>(_ definitions: repeat each D) -> TupleDefinition<Scope, repeat each D> { TupleDefinition(definitions: (repeat each definitions)) }
    }
}

/// The rules around a text. A class, because an environment value has to be compared.
final class TextRules: Equatable, @unchecked Sendable {
    let apply: @MainActor (inout AttributeContainer) -> Void
    init(_ apply: @escaping @MainActor (inout AttributeContainer) -> Void) { self.apply = apply }
    static func == (a: TextRules, b: TextRules) -> Bool { a === b }
    @MainActor func constrain(_ text: AttributedString) -> AttributedString {
        var result = text
        for run in text.runs {
            var attributes = run.attributes
            apply(&attributes)
            if attributes != run.attributes { result[run.range].setAttributes(attributes) }
        }
        return result
    }
}
private struct TextRulesKey: EnvironmentKey { static var defaultValue: TextRules? { nil } }
extension EnvironmentValues { var textRules: TextRules? { get { self[TextRulesKey.self] } set { self[TextRulesKey.self] = newValue } } }
private struct TextRulesModifier<D: AttributedTextFormattingDefinition>: ViewModifier {
    let definition: D
    /// The rules stay the same object as long as the definition does, so that texts aren't laid out again for nothing.
    @MainActor final class Known {
        private var last: (definition: D, rules: TextRules)?
        nonisolated init() {}
        func rules(for definition: D) -> TextRules {
            if let last, valuesMatch(last.definition, definition) { return last.rules }
            let new = TextRules { definition._constrain(&$0) }
            last = (definition, new)
            return new
        }
    }
    @State private var known = Known()
    func body(content: Content) -> some View { content.environment(\.textRules, known.rules(for: definition)) }
}
extension View {
    /// Texts and text editors inside show and take only attributes that the definition allows.
    public func attributedTextFormattingDefinition<D: AttributedTextFormattingDefinition>(_ definition: D) -> some View { modifier(TextRulesModifier(definition: definition)) }
    public func attributedTextFormattingDefinition<S: AttributeScope>(_ scope: KeyPath<AttributeScopes, S.Type>) -> some View { self }
}

public struct TextInputFormattingControlPlacement: Sendable {
    public struct Set: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let contextMenu = Self(rawValue: 1), inputAssistant = Self(rawValue: 2), accessoryBar = Self(rawValue: 4), fontPanel = Self(rawValue: 8)
        public static let all = Self(rawValue: 15), `default` = Self(rawValue: 3)
    }
}
extension View {
    /// Text editors here have no controls for formatting yet, so there is nothing to hide.
    nonisolated public func textInputFormattingControlVisibility(_ visibility: Visibility, for placement: TextInputFormattingControlPlacement.Set) -> some View { self }
}

#if canImport(CoreTransferable)
extension AttributedTextFormatting {
    /// A text as the views around see it: with only the attributes that their formatting definition allows.
    public struct Transferable: CoreTransferable.Transferable {
        let text: AttributedString
        @MainActor @preconcurrency public init(text: AttributedString, in environment: EnvironmentValues) { self.text = environment.textRules?.constrain(text) ?? text }
        public static var transferRepresentation: some TransferRepresentation { ProxyRepresentation(exporting: \.text) }
    }
}
#endif
