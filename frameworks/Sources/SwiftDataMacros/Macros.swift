// The macros of SwiftData. They run inside the compiler, as a library in the folder that -plugin-path names.
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

// Not a DiagnosticMessage: Swift 6.4 added a member to that, and these libraries are also loaded by the compiler for apps with Objective-C, which is older.
struct Problem: Error, CustomStringConvertible {
  let description: String
  init(_ message: String) { description = message }
}

extension AttributeListSyntax {
  func named(_ name: String) -> AttributeSyntax? {
    lazy.compactMap { $0.as(AttributeSyntax.self) }.first { $0.attributeName.trimmedDescription.split(separator: ".").last.map(String.init) == name }
  }
}
extension VariableDeclSyntax {
  /// The name of the property if it is one that a model stores.
  var stored: (name: String, binding: PatternBindingSyntax)? {
    guard bindings.count == 1, let binding = bindings.first, let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.trimmedDescription,
      !modifiers.contains(where: { ["static", "class", "lazy"].contains($0.name.text) }), attributes.named("Transient") == nil else { return nil }
    switch binding.accessorBlock?.accessors {
    case .getter: return nil
    case .accessors(let list) where !list.allSatisfy({ ["willSet", "didSet"].contains($0.accessorSpecifier.text) }): return nil
    default: return (name, binding)
    }
  }
}
/// The name without the backticks that a reserved word needs.
func plain(_ name: String) -> String { name.filter { $0 != "`" } }

public struct ModelMacro: MemberMacro, MemberAttributeMacro, ExtensionMacro {
  static func properties(_ group: some DeclGroupSyntax) -> [(name: String, binding: PatternBindingSyntax, decl: VariableDeclSyntax)] {
    group.memberBlock.members.compactMap { $0.decl.as(VariableDeclSyntax.self) }.compactMap { decl in decl.stored.map { ($0.name, $0.binding, decl) } }
  }

  public static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard let type = declaration.as(ClassDeclSyntax.self) else { throw Problem("@Model can only be applied to a class") }
    let name = type.name.trimmedDescription
    let access = type.modifiers.lazy.map(\.name.text).first { ["public", "open", "package"].contains($0) }.map { $0 == "open" ? "public " : $0 + " " } ?? ""
    let properties = properties(declaration)
    // Whoever inherits from a model has its conformances already.
    let parents = type.inheritanceClause?.inheritedTypes.map(\.type.trimmedDescription) ?? []
    let isSub = !parents.isEmpty && !protocols.contains { $0.trimmedDescription.hasSuffix("PersistentModel") } && !parents.contains { $0.hasSuffix("PersistentModel") }
    let override = isSub ? "override " : ""
    let metadata = properties.map { item in
      var parts = ["name: \"\(plain(item.name))\"", "keypath: \\\(name).\(item.name)"]
      if let value = item.binding.initializer?.value.trimmedDescription { parts.append("defaultValue: \(value)") }
      for kind in ["Attribute", "Relationship"] {
        if let attribute = item.decl.attributes.named(kind) { parts.append("metadata: SwiftData.Schema.\(kind)(\(attribute.arguments?.trimmedDescription ?? ""))") }
      }
      return "SwiftData.Schema.PropertyMetadata(\(parts.joined(separator: ", ")))"
    }
    var statements: [String] = [], constraints: [String] = []
    for member in declaration.memberBlock.members {
      guard let macro = member.decl.as(MacroExpansionDeclSyntax.self) else { continue }
      switch macro.macroName.text {
      case "Unique": constraints += macro.arguments.map(\.expression.trimmedDescription)
      default: break
      }
    }
    statements += properties.map { "_\(plain($0.name)) = _SwiftDataNoType()" }
    return [
      "@SwiftData.Transient private var _$backingData: SwiftData.ModelBacking = SwiftData.ModelBacking(for: \(raw: name).self)",
      isSub ? "\(raw: access)override var persistentBackingData: SwiftData.ModelBacking { get { _$backingData.joined(super.persistentBackingData) } set { _$backingData = newValue; super.persistentBackingData = newValue } }"
        : "\(raw: access)var persistentBackingData: SwiftData.ModelBacking { get { _$backingData } set { _$backingData = newValue } }",
      """
      \(raw: access)\(raw: override)class var schemaMetadata: [SwiftData.Schema.PropertyMetadata] {
        return \(raw: isSub ? "super.schemaMetadata + " : "")[\(raw: metadata.map { "\n    " + $0 }.joined(separator: ","))
        ]
      }
      """,
      "\(raw: access)\(raw: override)class var uniqueKeyPaths: [[AnyKeyPath]] { let all: [[PartialKeyPath<\(raw: name)>]] = [\(raw: constraints.joined(separator: ", "))]; return \(raw: isSub ? "super.uniqueKeyPaths + " : "")all }",
      """
      \(raw: access)required init(backingData: SwiftData.ModelBacking) {
        \(raw: statements.joined(separator: "\n  "))
        \(raw: isSub ? "super.init(backingData: backingData)" : "self.persistentBackingData = backingData")
      }
      """,
      "@SwiftData.Transient private let _$observationRegistrar = Observation.ObservationRegistrar()",
      """
      \(raw: access)\(raw: override)func notifyChange(of name: String) {
        switch name {
        \(raw: properties.map { "case \"\(plain($0.name))\": _$observationRegistrar.withMutation(of: self, keyPath: \\.\($0.name)) {}" }.joined(separator: "\n  "))
        default: \(raw: isSub ? "super.notifyChange(of: name)" : "break")
        }
      }
      """,
      "nonisolated internal func access<_M>(keyPath: KeyPath<\(raw: name), _M>) { _$observationRegistrar.access(self, keyPath: keyPath) }",
      "nonisolated internal func withMutation<_M, _R>(keyPath: KeyPath<\(raw: name), _M>, _ mutation: () throws -> _R) rethrows -> _R { try _$observationRegistrar.withMutation(of: self, keyPath: keyPath, mutation) }",
      "struct _SwiftDataNoType { }",
    ]
  }

  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingAttributesFor member: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AttributeSyntax] {
    // A 'let' is stored like a 'var': the compiler warns about it, or refuses it in Swift 6
    guard let decl = member.as(VariableDeclSyntax.self) else { return [] }
    if decl.bindings.count > 1, decl.bindings.allSatisfy({ $0.accessorBlock == nil }), decl.attributes.named("Transient") == nil { throw Problem("declare each property of a model on a line of its own") }
    return decl.stored == nil ? [] : ["@SwiftData._PersistedProperty"]
  }

  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    let wanted = protocols.map(\.trimmedDescription).filter { $0.hasSuffix("PersistentModel") || $0.hasSuffix("Observable") }
    // Models belong to their context's actor, also where a module gives everything else to the main actor
    return try wanted.map { try ExtensionDeclSyntax("nonisolated extension \(type.trimmed): \(raw: $0.hasSuffix("Observable") ? "Observation.Observable" : "SwiftData.PersistentModel") {}") }
  }
}

public struct PersistedPropertyMacro: AccessorMacro, PeerMacro {
  public static func expansion(of node: AttributeSyntax, providingAccessorsOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [AccessorDeclSyntax] {
    guard let (name, binding) = declaration.as(VariableDeclSyntax.self)?.stored, binding.accessorBlock == nil else { throw Problem("a stored property of a model cannot have willSet or didSet") }
    let key = plain(name)
    return [
      """
      @storageRestrictions(accesses: _$backingData, initializes: _\(raw: key))
      init(initialValue) {
        _$backingData.initialize("\(raw: key)", to: initialValue)
        _\(raw: key) = _SwiftDataNoType()
      }
      """,
      """
      get {
        _$observationRegistrar.access(self, keyPath: \\.\(raw: name))
        return _$backingData.value("\(raw: key)", of: self)
      }
      """,
      """
      set {
        _$observationRegistrar.withMutation(of: self, keyPath: \\.\(raw: name)) {
          _$backingData.setValue("\(raw: key)", of: self, to: newValue)
        }
      }
      """,
    ]
  }
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard let name = declaration.as(VariableDeclSyntax.self)?.stored?.name else { return [] }
    return ["@SwiftData.Transient private var _\(raw: plain(name)): _SwiftDataNoType"]
  }
}

/// For macros that only mark something: @Transient, @Attribute, @Relationship.
public struct MarkerMacro: PeerMacro {
  public static func expansion(of node: AttributeSyntax, providingPeersOf declaration: some DeclSyntaxProtocol, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}
/// #Unique and #Index, which @Model reads.
public struct ListMacro: DeclarationMacro {
  public static func expansion(of node: some FreestandingMacroExpansionSyntax, in context: some MacroExpansionContext) throws -> [DeclSyntax] { [] }
}

public struct ModelActorMacro: MemberMacro, ExtensionMacro {
  public static func expansion(of node: AttributeSyntax, providingMembersOf declaration: some DeclGroupSyntax, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [DeclSyntax] {
    guard let type = declaration.as(ActorDeclSyntax.self) else { throw Problem("@ModelActor can only be applied to an actor") }
    let access = type.modifiers.contains { $0.name.text == "public" } ? "public " : ""
    var members: [DeclSyntax] = [
      "\(raw: access)nonisolated let modelExecutor: any SwiftData.ModelExecutor",
      "\(raw: access)nonisolated let modelContainer: SwiftData.ModelContainer",
    ]
    if node.arguments?.as(LabeledExprListSyntax.self)?.contains(where: { $0.label?.text == "disableGenerateInit" && $0.expression.trimmedDescription == "true" }) != true {
      members.append("""
        \(raw: access)init(modelContainer: SwiftData.ModelContainer) {
          let modelContext = SwiftData.ModelContext(modelContainer)
          self.modelExecutor = SwiftData.DefaultSerialModelExecutor(modelContext: modelContext)
          self.modelContainer = modelContainer
        }
        """)
    }
    return members
  }
  public static func expansion(of node: AttributeSyntax, attachedTo declaration: some DeclGroupSyntax, providingExtensionsOf type: some TypeSyntaxProtocol, conformingTo protocols: [TypeSyntax], in context: some MacroExpansionContext) throws -> [ExtensionDeclSyntax] {
    protocols.isEmpty ? [] : [try ExtensionDeclSyntax("extension \(type.trimmed): SwiftData.ModelActor {}")]
  }
}
