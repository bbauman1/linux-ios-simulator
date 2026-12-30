import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// What an intent, entity or choice with a schema doesn't have to write itself: its conformance and its name.
private func named(_ d: some DeclGroupSyntax, _ member: String, _ type: String) -> [DeclSyntax] {
  let has = d.memberBlock.members.contains { $0.decl.as(VariableDeclSyntax.self)?.bindings.contains { $0.pattern.trimmedDescription == member } == true }
  let name = (d.asProtocol((any NamedDeclSyntax).self)?.name.text ?? "").reduce("") { $0 + ($1.isUppercase && !$0.isEmpty ? " " : "") + String($1) }
  let access = d.modifiers.map(\.name.text).first { ["public", "package"].contains($0) }.map { $0 + " " } ?? ""
  return has ? [] : ["\(raw: access)nonisolated static var \(raw: member): \(raw: type) { \(literal: name) }"]
}
private func conforming(_ type: some TypeSyntaxProtocol, _ protocols: [TypeSyntax]) throws -> [ExtensionDeclSyntax] {
  try protocols.map { try ExtensionDeclSyntax("extension \(type.trimmed): \($0.trimmed) {}") }
}
public struct IntentMacro: MemberMacro, ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, providingMembersOf d: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] { named(d, "title", "LocalizedStringResource") }
  public static func expansion(of node: AttributeSyntax, attachedTo d: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] { try conforming(type, protocols) }
}
public struct EntityMacro: MemberMacro, ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, providingMembersOf d: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] { named(d, "typeDisplayRepresentation", "TypeDisplayRepresentation") }
  public static func expansion(of node: AttributeSyntax, attachedTo d: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] { try conforming(type, protocols) }
}
