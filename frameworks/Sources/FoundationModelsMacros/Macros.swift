import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// `@Generable` makes a type one that a model could write, with `PartiallyGenerated`, where every property can still be missing.
public struct GenerableMacro: ExtensionMacro, MemberMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    [try ExtensionDeclSyntax("nonisolated extension \(type.trimmed): FoundationModels.Generable {}")]
  }
  public static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard declaration.is(StructDeclSyntax.self) else { return [] }
    let access = declaration.modifiers.map(\.name.text).first { ["public", "package"].contains($0) }.map { $0 + " " } ?? ""
    let properties = declaration.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }.filter { !$0.modifiers.contains { $0.name.text == "static" } }.flatMap(\.bindings).compactMap { binding -> String? in
      guard binding.accessorBlock == nil, let type = binding.typeAnnotation?.type.trimmedDescription else { return nil }
      return "\(access)var \(binding.pattern.trimmedDescription): (\(type)).PartiallyGenerated?"
    }
    return ["\(raw: access)nonisolated struct PartiallyGenerated: Sendable, Identifiable {\n\(raw: access)var id = FoundationModels.GenerationID()\n\(raw: properties.joined(separator: "\n"))\n}"]
  }
}
/// `@Guide` only tells the model something.
public struct GuideMacro: PeerMacro {
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
