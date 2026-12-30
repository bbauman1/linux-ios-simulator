import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// `@Parameter static var isOn: Bool = false` keeps the value in `$isOn`, which rules read.
public struct ParameterMacro: AccessorMacro, PeerMacro {
  private static func parts(_ declaration: some DeclSyntaxProtocol) -> (name: String, type: String, value: String, access: String)? {
    guard let variable = declaration.as(VariableDeclSyntax.self), let binding = variable.bindings.first, let value = binding.initializer?.value else { return nil }
    let name = binding.pattern.trimmedDescription.filter { $0 != "`" }
    let type: String
    if let written = binding.typeAnnotation?.type { type = written.trimmedDescription }
    else if value.is(BooleanLiteralExprSyntax.self) { type = "Bool" } else if value.is(IntegerLiteralExprSyntax.self) { type = "Int" }
    else if value.is(FloatLiteralExprSyntax.self) { type = "Double" } else if value.is(StringLiteralExprSyntax.self) { type = "String" }
    else { return nil }
    let access = variable.modifiers.map(\.name.text).filter { ["public", "package", "fileprivate", "private"].contains($0) && variable.modifiers.first?.detail == nil }.first ?? ""
    return (name, type, value.trimmedDescription, access.isEmpty ? "" : access + " ")
  }
  public static func expansion(of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AccessorDeclSyntax] {
    guard let it = parts(declaration) else { throw MacroExpansionErrorMessage("@Parameter needs a type and a first value") }
    return ["get { $\(raw: it.name).wrappedValue }", "set { $\(raw: it.name).wrappedValue = newValue }"]
  }
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard let it = parts(declaration) else { return [] }
    let options = node.arguments?.as(LabeledExprListSyntax.self)?.trimmedDescription ?? ""
    return ["\(raw: it.access)static let $\(raw: it.name): Tips.Parameter<\(raw: it.type)> = Tips.Parameter(Self.self, \"\(raw: it.name)\", \(raw: it.value)\(raw: options.isEmpty ? "" : ", options: [\(options)]"))"]
  }
}

/// `#Rule(Self.$isOn) { $0 }` is a call.
public struct RuleMacro: ExpressionMacro {
  public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> ExprSyntax {
    guard let body = node.trailingClosure?.trimmed else { throw MacroExpansionErrorMessage("#Rule needs a closure") }
    return "Tips.Rule(\(raw: node.arguments.trimmedDescription)) \(body)"
  }
}
