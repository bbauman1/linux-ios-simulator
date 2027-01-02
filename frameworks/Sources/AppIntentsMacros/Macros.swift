import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

/// "openPhotoAlbum" and "OpenPhotoAlbumIntent" as words for a person.
private func words(_ name: String, without ending: String = "") -> String {
  var result = "", name = name
  if !ending.isEmpty, name.hasSuffix(ending), name != ending { name.removeLast(ending.count) }
  for character in name { if character.isUppercase, let last = result.last, last.isLowercase { result += " " + character.lowercased() } else { result.append(result.isEmpty ? Character(character.uppercased()) : character) } }
  return result
}
/// Stored variables without attributes of their own, which a schema turns into parameters or properties.
private func isPlainVariable(_ member: some DeclSyntaxProtocol) -> String? {
  guard let variable = member.as(VariableDeclSyntax.self), variable.attributes.isEmpty, variable.bindingSpecifier.tokenKind == .keyword(.var), !variable.modifiers.contains(where: { $0.name.text == "static" }),
    variable.bindings.count == 1, let binding = variable.bindings.first, binding.accessorBlock == nil, binding.initializer == nil else { return nil }
  return binding.pattern.trimmedDescription
}
private func declares(_ name: String, _ group: some DeclGroupSyntax) -> Bool {
  group.memberBlock.members.contains { $0.decl.as(VariableDeclSyntax.self)?.bindings.contains { $0.pattern.trimmedDescription == name } ?? false }
}
/// An intent can have a parameter with the name of something that the protocol wants of the type.
private func declaresForType(_ name: String, _ group: some DeclGroupSyntax) -> Bool {
  group.memberBlock.members.contains { $0.decl.as(VariableDeclSyntax.self).map { v in v.modifiers.contains { $0.name.text == "static" } && v.bindings.contains { $0.pattern.trimmedDescription == name } } ?? false }
}
private func access(_ group: some DeclGroupSyntax) -> String { group.modifiers.contains { ["public", "open"].contains($0.name.text) } ? "public " : "" }
/// ".photos.openAlbum" of `(schema: .photos.openAlbum)`
private func schema(_ node: AttributeSyntax) -> String { node.arguments?.as(LabeledExprListSyntax.self)?.first { $0.label?.text == "schema" }?.expression.trimmedDescription ?? "" }

public struct IntentMacro: MemberAttributeMacro, ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingAttributesFor member: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AttributeSyntax] {
    isPlainVariable(member) == nil ? [] : ["@AppIntents.IntentParameter"]
  }
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    let schema = schema(node), action = schema.split(separator: ".").last.map(String.init) ?? "", missing = protocols.map(\.trimmedDescription)
    // Only what every intent is, and what the schema itself says.
    var wanted: Set<String> = ["AppIntent", "AssistantSchemaIntent", "ToolIntent"]
    if schema.hasPrefix(".system.search") { wanted.insert("ShowInAppSearchResultsIntent") }
    if action.hasPrefix("open"), declares("target", declaration) { wanted.insert("OpenIntent") }
    if action.hasPrefix("delete"), declares("entities", declaration) { wanted.insert("DeleteIntent") }
    if action.hasPrefix("play") { wanted.insert("AudioPlaybackIntent") }
    let list = missing.filter { wanted.contains(String($0.split(separator: ".").last ?? "")) }
    let title = declaresForType("title", declaration) ? "" : "\(access(declaration))static var title: AppIntents.LocalizedStringResource { \"\(words(type.trimmedDescription.split(separator: ".").last.map(String.init) ?? "", without: "Intent"))\" }"
    return [try ExtensionDeclSyntax("extension \(type.trimmed)\(raw: list.isEmpty ? "" : ": " + list.joined(separator: ", ")) { \(raw: title) }")]
  }
}
/// `.tool` and `.generable` on a type that is an intent or an entity already
public struct TraitMacro: ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    protocols.isEmpty ? [] : [try ExtensionDeclSyntax("extension \(type.trimmed): \(raw: protocols.map(\.trimmedDescription).joined(separator: ", ")) {}")]
  }
}
public struct EntityMacro: MemberAttributeMacro, ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingAttributesFor member: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AttributeSyntax] {
    guard let name = isPlainVariable(member), name != "id" else { return [] }
    return ["@AppIntents.EntityProperty"]
  }
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    let list = protocols.map(\.trimmedDescription).filter { ["AppEntity", "AssistantSchemaEntity", "GenerableEntity"].contains($0.split(separator: ".").last.map(String.init) ?? "") }
    return [try named(type, list, declaration, "Entity")]
  }
}
public struct EnumMacro: ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    [try named(type, protocols.map(\.trimmedDescription), declaration, "Enum")]
  }
}
private func named(_ type: some TypeSyntaxProtocol, _ list: [String], _ declaration: some DeclGroupSyntax, _ ending: String) throws -> ExtensionDeclSyntax {
  let name = words(type.trimmedDescription.split(separator: ".").last.map(String.init) ?? "", without: ending)
  let title = declaresForType("typeDisplayRepresentation", declaration) ? "" : "\(access(declaration))static var typeDisplayRepresentation: AppIntents.TypeDisplayRepresentation { \"\(name)\" }"
  // In a module on the main actor, the extension of a type that belongs to no actor would still be on it.
  let known = declaration.inheritanceClause?.inheritedTypes.contains { ["AppEntity", "AppEnum"].contains($0.type.trimmedDescription.split(separator: ".").last.map(String.init) ?? "") } ?? false
  let free = known || declaration.modifiers.contains { $0.name.text == "nonisolated" } ? "nonisolated " : ""
  return try ExtensionDeclSyntax("\(raw: free)extension \(type.trimmed)\(raw: list.isEmpty ? "" : ": " + list.joined(separator: ", ")) { \(raw: title) }")
}

/// A value that is one of several types. `Cases` names them without the values.
public struct UnionMacro: ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    let cases = declaration.memberBlock.members.compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }.flatMap { $0.elements.map(\.name.text) }, access = access(declaration)
    guard declaration.is(EnumDeclSyntax.self), !cases.isEmpty else { throw MacroExpansionErrorMessage("@UnionValue needs an enum with cases") }
    return [try ExtensionDeclSyntax("""
      extension \(type.trimmed): AppIntents.AppUnionValue {
        \(raw: access)enum Cases: Swift.String, Swift.CaseIterable, Swift.Hashable, Swift.Sendable { case \(raw: cases.joined(separator: ", ")) }
        \(raw: access)var _case: Cases { switch self { \(raw: cases.map { "case .\($0): .\($0)" }.joined(separator: "; ")) } }
      }
      """)]
  }
}

/// `$name` for a property that is worked out. Reading it reads the property.
public struct ComputedMacro: PeerMacro {
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard let variable = declaration.as(VariableDeclSyntax.self), let binding = variable.bindings.first, let type = binding.typeAnnotation?.type.trimmedDescription, let block = binding.accessorBlock else {
      throw MacroExpansionErrorMessage("The property needs a type and a body")
    }
    let name = binding.pattern.trimmedDescription, bare = name.filter { $0 != "`" }, given = node.arguments?.as(LabeledExprListSyntax.self)?.trimmedDescription ?? ""
    var waits = false, writes = false
    if case .accessors(let list) = block.accessors { for one in list { if one.accessorSpecifier.text == "set" { writes = true } else if one.effectSpecifiers != nil { waits = true } } }
    let access = variable.modifiers.map(\.name.text).filter { ["public", "package", "fileprivate", "private"].contains($0) }.first.map { $0 + " " } ?? ""
    let way = waits ? "asyncGetter: { try await self.\(name) }" : "getter: { self.\(name) }"
    _ = writes  // Setting goes through the property itself: a copy of a struct can't change the first one.
    return ["\(raw: access)var $\(raw: bare): AppIntents.EntityProperty<\(raw: type)> { AppIntents.EntityProperty(\(raw: given.isEmpty ? "" : given + ", ")\(raw: way)) }"]
  }
}
