// The macros of SwiftUI. They run inside the compiler, as a library in the folder that -plugin-path names.
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

// Not a DiagnosticMessage: Swift 6.4 added a member to that, and these libraries are also loaded by the compiler for apps with Objective-C, which is older.
struct Problem: Error, CustomStringConvertible {
    let description: String
    init(_ message: String) { description = message }
}

/// `#Preview` leaves nothing behind: nothing asks for previews outside Xcode.
public struct PreviewMacro: DeclarationMacro {
    public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
/// `@Previewable` only marks a variable.
public struct PreviewableMacro: PeerMacro {
    public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}

/// `@Entry` turns a variable with a default into a key and the accessors that use it.
public struct EntryMacro: AccessorMacro, PeerMacro {
    private struct Entry { let name: String, type: TypeSyntax?, value: ExprSyntax? }
    private static func entry(_ declaration: some DeclSyntaxProtocol) throws -> Entry {
        guard let variable = declaration.as(VariableDeclSyntax.self), variable.bindingSpecifier.tokenKind == .keyword(.var), variable.bindings.count == 1,
              let binding = variable.bindings.first, let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text, binding.accessorBlock == nil
        else { throw Problem("@Entry needs one stored variable") }
        let type = binding.typeAnnotation?.type
        let isOptional = type.map { $0.is(OptionalTypeSyntax.self) || $0.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) || $0.as(IdentifierTypeSyntax.self)?.name.text == "Optional" } ?? false
        if binding.initializer == nil, !isOptional { throw Problem("@Entry needs a default value") }
        return Entry(name: name.filter { $0 != "`" }, type: type?.trimmed, value: binding.initializer?.value.trimmed)
    }
    /// The key protocol for the type that is extended.
    private static func keyProtocol(in context: some MacroExpansionContext) throws -> String {
        let extended = context.lexicalContext.lazy.compactMap { $0.as(ExtensionDeclSyntax.self) }.first?.extendedType.trimmedDescription.split(separator: ".").last
        switch extended {
        case "EnvironmentValues": return "EnvironmentKey"
        case "Transaction": return "TransactionKey"
        case "ContainerValues": return "ContainerValueKey"
        case "FocusedValues": return "FocusedValueKey"
        default: throw Problem("@Entry works in extensions of EnvironmentValues, Transaction, ContainerValues and FocusedValues")
        }
    }
    public static func expansion(of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AccessorDeclSyntax] {
        let key = "__Key_\(try entry(declaration).name)"
        return ["get { self[\(raw: key).self] }", "set { self[\(raw: key).self] = newValue }"]
    }
    public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        // The accessor half already reports what is wrong.
        guard let entry = try? entry(declaration), let keyProtocol = try? keyProtocol(in: context) else { _ = try keyProtocol(in: context); return [] }
        let head = "private struct __Key_\(entry.name): SwiftUI.\(keyProtocol)"
        if keyProtocol == "FocusedValueKey", let type = entry.type {
            let wrapped = type.as(OptionalTypeSyntax.self)?.wrappedType ?? type
            return ["\(raw: head) { typealias Value = \(wrapped) }"]
        }
        // Without a written type, only a stored constant can take it from the default.
        guard let type = entry.type else { return ["\(raw: head) { nonisolated(unsafe) static let defaultValue = SwiftUI._entryDefault { \(entry.value!) } }"] }
        return ["\(raw: head) { static var defaultValue: \(type) { SwiftUI._entryDefault { \(entry.value ?? "nil") } } }"]
    }
}

/// `@Animatable` puts the variables that a type stores into its `animatableData`, except those marked `@AnimatableIgnored`.
public struct AnimatableMacro: MemberMacro, ExtensionMacro {
    /// What a variable without a written type holds, as far as its first value tells.
    private static func type(of value: ExprSyntax) -> String? {
        if value.is(FloatLiteralExprSyntax.self) { return "Double" }
        if let prefix = value.as(PrefixOperatorExprSyntax.self) { return type(of: prefix.expression) }
        let name = (value.as(FunctionCallExprSyntax.self)?.calledExpression ?? value)
        if let member = name.as(MemberAccessExprSyntax.self), let base = member.base?.trimmedDescription { return base.first?.isUppercase == true ? base : nil }
        let text = name.trimmedDescription
        return value.is(FunctionCallExprSyntax.self) && text.first?.isUppercase == true ? text : nil
    }
    public static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
        guard declaration.is(StructDeclSyntax.self) || declaration.is(ClassDeclSyntax.self) else { throw Problem("@Animatable works on structs and classes") }
        var fields: [(name: String, type: String)] = []
        for member in declaration.memberBlock.members {
            guard let variable = member.decl.as(VariableDeclSyntax.self), variable.bindingSpecifier.tokenKind == .keyword(.var), !variable.modifiers.contains(where: { ["static", "class", "lazy"].contains($0.name.text) }) else { continue }
            // Variables with a wrapper, such as @State, have their own way to change.
            guard variable.attributes.isEmpty else { continue }
            var following: String?
            for binding in variable.bindings.reversed() {
                guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { continue }
                if let block = binding.accessorBlock {
                    guard case .accessors(let list) = block.accessors, list.allSatisfy({ ["willSet", "didSet"].contains($0.accessorSpecifier.text) }) else { continue }
                }
                if name == "animatableData" { return [] }
                // In `var x, y: Double` the type stands behind the last name.
                following = binding.typeAnnotation?.type.trimmedDescription ?? (binding.initializer == nil ? following : nil)
                guard let type = following ?? binding.initializer.flatMap({ type(of: $0.value) }) else { throw Problem("@Animatable needs the type of '\(name)', or @AnimatableIgnored in front of it") }
                fields.insert((name, type), at: fields.count)
            }
        }
        let access = declaration.modifiers.contains { ["public", "open", "package"].contains($0.name.text) } ? "public " : ""
        guard !fields.isEmpty else { return ["nonisolated \(raw: access)var animatableData: SwiftUI.EmptyAnimatableData { get { .init() } set {} }"] }
        let types = fields.map { "(\($0.type)).AnimatableData" }.joined(separator: ", "), values = fields.map { "\($0.name).animatableData" }.joined(separator: ", ")
        let sets = fields.enumerated().map { "\($1.name).animatableData = newValue.value" + (fields.count == 1 ? "" : ".\($0)") }.joined(separator: "; ")
        return ["""
            nonisolated \(raw: access)var animatableData: SwiftUI.AnimatableValues<\(raw: types)> {
                get { SwiftUI.AnimatableValues(\(raw: values)) }
                set { \(raw: sets) }
            }
            """]
    }
    public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
        protocols.isEmpty ? [] : [try ExtensionDeclSyntax("extension \(type.trimmed): nonisolated SwiftUI.Animatable {}")]
    }
}
