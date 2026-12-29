// The macros of SwiftUI. They run inside the compiler, as a library in the folder that -plugin-path names.
import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

struct Problem: DiagnosticMessage, Error {
    let message: String
    init(_ message: String) { self.message = message }
    var diagnosticID: MessageID { MessageID(domain: "SwiftUI", id: "macro") }
    var severity: DiagnosticSeverity { .error }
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
        guard let type = entry.type else { return ["\(raw: head) { nonisolated(unsafe) static let defaultValue = \(entry.value!) }"] }
        return ["\(raw: head) { static var defaultValue: \(type) { \(entry.value ?? "nil") } }"]
    }
}
