import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

private struct Property { let name, type: String, text: String?, key: String?, guides: [String], isFixed: Bool; var isID: Bool { type == "GenerationID" || type.hasSuffix(".GenerationID") } }
private func access(_ d: some DeclGroupSyntax) -> String { d.modifiers.map(\.name.text).first { ["public", "package"].contains($0) }.map { $0 + " " } ?? "" }
private func attribute(_ name: String, _ all: AttributeListSyntax) -> AttributeSyntax? { all.compactMap { $0.as(AttributeSyntax.self) }.first { $0.attributeName.trimmedDescription.split(separator: ".").last.map(String.init) == name } }
private func arguments(_ node: AttributeSyntax?) -> [LabeledExprSyntax] { if case .argumentList(let all)? = node?.arguments { Array(all) } else { [] } }
private func properties(_ declaration: some DeclGroupSyntax) -> [Property] {
  declaration.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }.filter { !$0.modifiers.contains { ["static", "lazy", "class"].contains($0.name.text) } }.flatMap { variable -> [Property] in
    let guide = arguments(attribute("Guide", variable.attributes)); func named(_ label: String) -> String? { guide.first { $0.label?.text == label }?.expression.trimmedDescription }
    // `let a, b: Int` names the type once, behind the last.
    var last: String?; return variable.bindings.reversed().compactMap { binding -> Property? in
      if let type = binding.typeAnnotation?.type.trimmedDescription { last = type }; guard let type = last else { return nil }
      if let block = binding.accessorBlock { guard case .accessors(let all) = block.accessors, all.allSatisfy({ ["willSet", "didSet"].contains($0.accessorSpecifier.text) }) else { return nil } }
      // A guide begins with a dot. Everything else is a regular expression.
      let guides = guide.filter { $0.label == nil }.map { $0.expression.trimmedDescription }.map { $0.hasPrefix(".") || $0.hasPrefix("GenerationGuide") || $0.hasPrefix("FoundationModels.GenerationGuide") ? $0 : ".pattern(\($0))" }
      return Property(name: binding.pattern.trimmedDescription, type: type, text: named("description"), key: named("key"), guides: guides, isFixed: variable.bindingSpecifier.text == "let" && binding.initializer != nil)
    }.reversed()
  }
}
private func plain(_ name: String) -> String { name.trimmingBackticks }
extension String { fileprivate var trimmingBackticks: String { String(drop { $0 == "`" }.prefix { $0 != "`" }) } }

/// The schema is a member, and the extension names no types: one of a type inside another can't see its neighbours by their short names.
/// `@Generable` makes a type one that a model can write: its schema, how to read it and write it as content, and `PartiallyGenerated`, where every property can still be missing.
public struct GenerableMacro: ExtensionMacro, MemberMacro {
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    let access = access(declaration), given = arguments(node); func named(_ label: String) -> String { given.first { $0.label?.text == label }?.expression.trimmedDescription ?? "nil" }
    let explicit = named("representNilExplicitlyInGeneratedContent") == "true"; var body: String
    if let choice = declaration.as(EnumDeclSyntax.self) {
      let cases = choice.memberBlock.members.compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }.flatMap(\.elements)
      if cases.allSatisfy({ $0.parameterClause == nil }) {
        let isText = isText(choice)
        let words = words(cases, isText)
        body = """
          \(access)nonisolated init(_ content: FoundationModels.GeneratedContent) throws {
            switch try content.value(String.self) {
            \(words.map { "case \($0.1): self = .\($0.0)" }.joined(separator: "\n"))
            default: throw FoundationModels.GeneratedContent.ParsingError(rawContent: content.jsonString, debugDescription: "\\(Self.self) has no case called \\(content.jsonString)")
            }
          }
          \(access)nonisolated var generatedContent: FoundationModels.GeneratedContent {
            switch self { \(words.map { "case .\($0.0): FoundationModels.GeneratedContent(\($0.1))" }.joined(separator: "\n")) }
          }
          """
      } else {
        body = valued(cases, access)
      }
    } else {
      let all = properties(declaration), written = all.filter { !$0.isID }; func key(_ p: Property) -> String { p.key ?? "\"\(plain(p.name))\"" }
      let reads = all.filter { !$0.isFixed }.map { $0.isID ? "self.\($0.name) = content.id ?? FoundationModels.GenerationID()" : "self.\($0.name) = try content.value(forProperty: \(key($0)))" }.joined(separator: "\n")
      let id = all.first(where: \.isID)?.name
      let writes = explicit ? written.map { "all.append((\(key($0)), self.\($0.name)))" } : written.map { "if let value = FoundationModels._present(self.\($0.name)) { all.append((\(key($0)), value)) }" }
      body = """
        \(access)nonisolated init(_ content: FoundationModels.GeneratedContent) throws {
          \(reads)
        }
        \(access)nonisolated var generatedContent: FoundationModels.GeneratedContent {
          \(written.isEmpty ? "let" : "var") all: [(String, any FoundationModels.ConvertibleToGeneratedContent)] = []
          \(writes.joined(separator: "\n"))
          return FoundationModels.GeneratedContent(properties: all, id: \(id.map { "self.\($0)" } ?? "nil"), uniquingKeysWith: { _, new in new })
        }
        """
    }
    return [try ExtensionDeclSyntax("nonisolated extension \(type.trimmed): FoundationModels.Generable {\n\(raw: body)\n}")]
  }
  private static func isText(_ choice: EnumDeclSyntax) -> Bool { choice.inheritanceClause?.inheritedTypes.contains { ["String", "Swift.String"].contains($0.type.trimmedDescription) } == true }
  private static func words(_ cases: [EnumCaseElementSyntax], _ isText: Bool) -> [(String, String)] {
    cases.map { one in (one.name.text, isText ? one.rawValue?.value.trimmedDescription ?? "\"\(plain(one.name.text))\"" : "\"\(plain(one.name.text))\"") }
  }
  private static func schema(_ node: AttributeSyntax, _ declaration: some DeclGroupSyntax) -> DeclSyntax {
    let given = arguments(node); func named(_ label: String) -> String { given.first { $0.label?.text == label }?.expression.trimmedDescription ?? "nil" }
    let about = named("description"), explicit = named("representNilExplicitlyInGeneratedContent") == "true", rename = named("name") == "nil" ? "" : "._named(\(named("name")))"; var made: String
    if let choice = declaration.as(EnumDeclSyntax.self) {
      let cases = choice.memberBlock.members.compactMap { $0.decl.as(EnumCaseDeclSyntax.self) }.flatMap(\.elements)
      if cases.allSatisfy({ $0.parameterClause == nil }) {
        made = "(type: Self.self, description: \(about), anyOf: [\(words(cases, isText(choice)).map(\.1).joined(separator: ", "))])"
      } else {
        let shapes = cases.map { one in
          let types = (one.parameterClause?.parameters ?? []).enumerated().map { i, p in ".init(name: \"\(p.firstName.map { $0.text == "_" ? "_\(i)" : $0.text } ?? "_\(i)")\", type: (\(p.type.trimmedDescription)).self)" }
          return "(\"\(plain(one.name.text))\", [\(types.joined(separator: ", "))])"
        }
        made = "._cases(Self.self, description: \(about), [\(shapes.joined(separator: ", "))])"
      }
    } else {
      let written = properties(declaration).filter { !$0.isID }; func key(_ p: Property) -> String { p.key ?? "\"\(plain(p.name))\"" }
      let schema = written.map { "FoundationModels.GenerationSchema.Property(name: \(key($0)), description: \($0.text ?? "nil"), type: (\($0.type)).self\($0.guides.isEmpty ? "" : ", guides: [\($0.guides.joined(separator: ", "))]"))" }.joined(separator: ",\n")
      made = "(type: Self.self, description: \(about), representNilExplicitlyInGeneratedContent: \(explicit), properties: [\(schema)])"
    }
    return "\(raw: access(declaration))nonisolated static var generationSchema: FoundationModels.GenerationSchema { FoundationModels.GenerationSchema\(raw: made)\(raw: rename) }"
  }
  /// {"type": "circle", "value": {…}}: the values of a case go by their labels, and by _0, _1 without.
  private static func valued(_ cases: [EnumCaseElementSyntax], _ access: String) -> String {
    var reads: [String] = [], writes: [String] = []; let module = "FoundationModels"
    for one in cases {
      let name = one.name.text, text = "\"\(plain(name))\""; var takes: [String] = [], gives: [String] = [], binds: [String] = []
      for (i, p) in (one.parameterClause?.parameters ?? []).enumerated() {
        let first = p.firstName?.text ?? "_", label: String? = first == "_" ? nil : first, key = "\"\(label ?? "_\(i)")\""
        takes.append((label.map { $0 + ": " } ?? "") + "try value.value(forProperty: \(key))"); gives.append("\(key): v\(i)"); binds.append("let v\(i)")
      }
      if takes.isEmpty { reads.append("case \(text): self = .\(name)"); writes.append("case .\(name): \(module).GeneratedContent(properties: [\"type\": \(text)])"); continue }
      reads.append("case \(text): let value = try content.value(\(module).GeneratedContent.self, forProperty: \"value\"); self = .\(name)(\(takes.joined(separator: ", ")))")
      writes.append("case .\(name)(\(binds.joined(separator: ", "))): \(module).GeneratedContent(properties: [\"type\": \(text), \"value\": \(module).GeneratedContent(properties: [\(gives.joined(separator: ", "))])])")
    }
    return """
      \(access)nonisolated init(_ content: FoundationModels.GeneratedContent) throws {
        switch try content.value(String.self, forProperty: "type") {
        \(reads.joined(separator: "\n"))
        default: throw FoundationModels.GeneratedContent.ParsingError(rawContent: content.jsonString, debugDescription: "\\(Self.self) has no such case: \\(content.jsonString)")
        }
      }
      \(access)nonisolated var generatedContent: FoundationModels.GeneratedContent {
        switch self {
        \(writes.joined(separator: "\n"))
        }
      }
      """
  }
  public static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    let schema = schema(node, declaration); guard declaration.is(StructDeclSyntax.self) else { return [schema] }
    let access = access(declaration), all = properties(declaration), own = all.first { plain($0.name) == "id" }
    var fields = all.map { "\(access)var \($0.name): \($0.isID ? "FoundationModels.GenerationID" : "(\($0.type)).PartiallyGenerated?")" }; if own == nil { fields.insert("\(access)var id: FoundationModels.GenerationID", at: 0) }
    var reads = all.map { $0.isID ? "self.\($0.name) = content.id ?? FoundationModels.GenerationID()" : "self.\($0.name) = try content.value((\($0.type)).PartiallyGenerated?.self, forProperty: \($0.key ?? "\"\(plain($0.name))\""))" }; if own == nil { reads.insert("self.id = content.id ?? FoundationModels.GenerationID()", at: 0) }
    return [schema, "\(raw: access)nonisolated struct PartiallyGenerated: \(raw: own == nil || own!.isID ? "Identifiable, " : "")FoundationModels.ConvertibleFromGeneratedContent {\n\(raw: fields.joined(separator: "\n"))\n\(raw: access)nonisolated init(_ content: FoundationModels.GeneratedContent) throws {\n\(raw: reads.joined(separator: "\n"))\n}\n}"]
  }
}
/// `@Guide` tells the model something. `@Generable` reads it.
public struct GuideMacro: PeerMacro {
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
/// `#Playground` of the module Playgrounds: nothing in an app.
public struct PlaygroundMacro: DeclarationMacro {
  public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
/// `@SessionPropertyEntry` makes a variable in an extension of SessionPropertyValues one that each session keeps for itself.
public struct SessionPropertyEntryMacro: AccessorMacro, PeerMacro {
  private static func entry(_ declaration: some DeclSyntaxProtocol) -> (name: String, type: String?, value: String, isPlain: Bool)? {
    guard let binding = declaration.as(VariableDeclSyntax.self)?.bindings.first, let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text else { return nil }
    let type = binding.typeAnnotation?.type.trimmedDescription, value = binding.initializer?.value.trimmedDescription
    guard let value = value ?? (type?.hasSuffix("?") == true ? "nil" : nil) else { return nil }
    let plain = binding.initializer.map { $0.value.is(IntegerLiteralExprSyntax.self) || $0.value.is(FloatLiteralExprSyntax.self) || $0.value.is(BooleanLiteralExprSyntax.self) || $0.value.is(StringLiteralExprSyntax.self) } ?? false
    return (name.filter { $0 != "`" }, type, value, plain)
  }
  public static func expansion(of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AccessorDeclSyntax] {
    guard let entry = entry(declaration) else { return [] }
    return ["get { self[__Key_\(raw: entry.name).self] }", "set { self[__Key_\(raw: entry.name).self] = newValue }"]
  }
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard let entry = entry(declaration) else { return [] }
    let value = entry.type.map { "static var defaultValue: \($0) { \(entry.value) }" } ?? "\(entry.isPlain ? "" : "nonisolated(unsafe) ")static let defaultValue = \(entry.value)"
    return ["private struct __Key_\(raw: entry.name): FoundationModels.SessionPropertyKey { \(raw: value) }"]
  }
}
