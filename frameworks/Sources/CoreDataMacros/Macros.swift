import SwiftSyntax
import SwiftSyntaxMacros
public struct ManagedMacro: AccessorMacro {
  public static func expansion(of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AccessorDeclSyntax] {
    guard let name = declaration.as(VariableDeclSyntax.self)?.bindings.first?.pattern.trimmedDescription else { return [] }
    let key = name.filter { $0 != "`" }
    return ["get { _managedValue(\"\(raw: key)\") }", "set { _setManagedValue(newValue, \"\(raw: key)\") }"]
  }
}
public struct ManagedFunctionMacro: BodyMacro {
  public static func expansion(of node: AttributeSyntax, providingBodyFor declaration: some DeclSyntaxProtocol & WithOptionalCodeBlockSyntax, in context: some MacroExpansionContext) throws -> [CodeBlockItemSyntax] {
    guard let function = declaration.as(FunctionDeclSyntax.self) else { return [] }
    let names = function.signature.parameterClause.parameters.map { ($0.firstName.text, ($0.secondName ?? $0.firstName).text) }
    return ["_changeManagedRelationship(\"\(raw: function.name.text)\", [\(raw: names.map { "\"\($0.0)\": \($0.1)" }.joined(separator: ", "))])"]
  }
}
