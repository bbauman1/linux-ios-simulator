import Foundation

/// The shape of a value. Types come as closures, because a type can hold itself.
indirect enum Shape: Sendable {
  struct Part: Sendable { let name: String, about: String?, shape: Shape, optional: Bool }
  case any, null, value(String, [Limit]), words([String]), list(Shape, [Limit]), object([Part]), choice([Shape]), named(GenerationSchema), reference(String), type(@Sendable () -> GenerationSchema), json(GeneratedContent)
  func with(_ limits: [Limit]) -> Shape {
    if limits.isEmpty { return self }
    switch self { case .value(let name, let old): return .value(name, old + limits); case .list(let item, let old): return .list(item, old + limits); case .type(let make): let schema = make(); return schema.shape.with(limits); default: return self }
  }
}

/// The shape of what a model should write. Encoded, it is a JSON Schema.
public struct GenerationSchema: Sendable, Codable, CustomDebugStringConvertible {
  public enum SchemaError: LocalizedError {
    public struct Context: Sendable { public let debugDescription: String; public init(debugDescription: String) { self.debugDescription = debugDescription } }
    case duplicateType(schema: String?, type: String, context: Context), duplicateProperty(schema: String, property: String, context: Context)
    case emptyTypeChoices(schema: String, context: Context), undefinedReferences(schema: String?, references: [String], context: Context)
    public var errorDescription: String? { switch self { case .duplicateType(_, _, let c), .duplicateProperty(_, _, let c), .emptyTypeChoices(_, let c), .undefinedReferences(_, _, let c): c.debugDescription } }
    public var recoverySuggestion: String? { switch self { case .duplicateType: "Give each schema a name of its own."; case .duplicateProperty: "Give each property a name of its own."; case .emptyTypeChoices: "Name at least one choice."; case .undefinedReferences: "Add the missing schemas to the dependencies." } }
  }
  public struct Property: Sendable {
    let part: Shape.Part
    public init<Value: Generable>(name: String, description: String? = nil, type: Value?.Type, guides: [GenerationGuide<Value>] = []) { part = .init(name: name, about: description, shape: Self.shape(Value.self, guides), optional: true) }
    @_disfavoredOverload public init<Value: Generable>(name: String, description: String? = nil, type: Value.Type, guides: [GenerationGuide<Value>] = []) { part = .init(name: name, about: description, shape: Self.shape(type, guides), optional: false) }
    public init<Output>(name: String, description: String? = nil, type: String.Type, guides: [Regex<Output>]) { part = .init(name: name, about: description, shape: Self.shape(type, guides.map { .pattern($0) }), optional: false) }
    public init<Output>(name: String, description: String? = nil, type: String?.Type, guides: [Regex<Output>]) { part = .init(name: name, about: description, shape: Self.shape(String.self, guides.map { .pattern($0) }), optional: true) }
    private static func shape<Value: Generable>(_ type: Value.Type, _ guides: [GenerationGuide<Value>]) -> Shape { Shape.type { Value.generationSchema }.with(guides.flatMap(\.limits)) }
  }
  public let name: String
  let shape: Shape, about: String?, others: [GenerationSchema]
  init(name: String, _ shape: Shape, about: String? = nil, others: [GenerationSchema] = []) { self.name = name; self.shape = shape; self.about = about; self.others = others }
  private static func title(_ type: any Generable.Type) -> String { "\(type)" }
  public init(type: any Generable.Type, description: String? = nil, properties: [Property]) { self.init(name: Self.title(type), .object(properties.map(\.part)), about: description) }
  public init(type: any Generable.Type, description: String? = nil, representNilExplicitlyInGeneratedContent: Bool, properties: [Property]) { self.init(name: Self.title(type), .object(representNilExplicitlyInGeneratedContent ? properties.map { $0.part.optional ? .init(name: $0.part.name, about: $0.part.about, shape: .choice([$0.part.shape, .null]), optional: false) : $0.part } : properties.map(\.part)), about: description) }
  public init(type: any Generable.Type, description: String? = nil, anyOf choices: [String]) { self.init(name: Self.title(type), .words(choices), about: description) }
  public init(type: any Generable.Type, description: String? = nil, anyOf types: [any Generable.Type]) { self.init(name: Self.title(type), .choice(types.map { type in .type { type.generationSchema } }), about: description) }
  /// For enums whose cases have values
  public static func _cases(_ type: any Generable.Type, description: String?, _ cases: [(String, [Property])]) -> GenerationSchema {
    GenerationSchema(name: title(type), .choice(cases.map { name, values in .object([.init(name: "type", about: nil, shape: .words([name]), optional: false)] + (values.isEmpty ? [] : [.init(name: "value", about: nil, shape: .object(values.map(\.part)), optional: false)])) }), about: description)
  }
  /// For `@Generable(name:)`
  public func _named(_ name: String) -> GenerationSchema { GenerationSchema(name: name, shape, about: about, others: others) }

  public init(root: DynamicGenerationSchema, dependencies: [DynamicGenerationSchema]) throws {
    var names: Set<String> = [], wanted: [String] = []
    func look(_ schema: DynamicGenerationSchema) throws {
      if let name = schema.name, !names.insert(name).inserted { throw SchemaError.duplicateType(schema: root.name, type: name, context: .init(debugDescription: "There are two schemas called \(name)")) }
      switch schema.kind {
      case .object(let properties):
        var own: Set<String> = []
        for property in properties {
          if !own.insert(property.name).inserted { throw SchemaError.duplicateProperty(schema: schema.name ?? "", property: property.name, context: .init(debugDescription: "There are two properties called \(property.name)")) }
          try look(property.schema)
        }
      case .choices(let all):
        if all.isEmpty { throw SchemaError.emptyTypeChoices(schema: schema.name ?? "", context: .init(debugDescription: "There is nothing to choose from")) }
        for one in all { try look(one) }
      case .words(let all): if all.isEmpty { throw SchemaError.emptyTypeChoices(schema: schema.name ?? "", context: .init(debugDescription: "There is nothing to choose from")) }
      case .list(let item, _): try look(item)
      case .reference(let name): wanted.append(name)
      case .type, .null: break
      }
    }
    for schema in [root] + dependencies { try look(schema) }
    let missing = wanted.filter { !names.contains($0) }
    if !missing.isEmpty { throw SchemaError.undefinedReferences(schema: root.name, references: missing, context: .init(debugDescription: "No schema is called \(missing.joined(separator: ", "))")) }
    self.init(name: root.name ?? "Schema", root.shape, about: root.about, others: dependencies.compactMap { one in one.name.map { GenerationSchema(name: $0, one.shape, about: one.about) } })
  }

  /// The JSON Schema. Structures inside stand under $defs, so that they can hold themselves.
  var json: GeneratedContent {
    if case .json(let whole) = shape { return whole }
    var found: [String: GeneratedContent] = [:], order: [String] = []
    func put(_ pairs: [(String, GeneratedContent)]) -> GeneratedContent { .init(kind: .structure(properties: Dictionary(pairs) { $1 }, orderedKeys: pairs.map(\.0))) }
    func text(_ v: String) -> GeneratedContent { .init(kind: .string(v)) }; func number(_ v: Int) -> GeneratedContent { .init(kind: .number(Double(v))) }
    func limited(_ limits: [Limit]) -> [(String, GeneratedContent)] {
      limits.flatMap { limit -> [(String, GeneratedContent)] in
        switch limit {
        case .words(let all): [("enum", all.generatedContent)]
        case .pattern(let v): [("pattern", text(v))]
        case .least(let v): [("minimum", v.generatedContent)]
        case .most(let v): [("maximum", v.generatedContent)]
        case .count(let least, let most): [least.map { ("minItems", number($0)) }, most.map { ("maxItems", number($0)) }].compactMap { $0 }
        case .element: []
        }
      }
    }
    func reference(_ schema: GenerationSchema) -> [(String, GeneratedContent)] {
      switch schema.shape {
      case .object, .choice, .words, .json:
        if found[schema.name] == nil { found[schema.name] = .init(kind: .null); order.append(schema.name); found[schema.name] = put(body(schema.shape, schema)) }
        return [("$ref", text("#/$defs/\(schema.name)"))]
      default: return body(schema.shape, nil)
      }
    }
    func body(_ shape: Shape, _ schema: GenerationSchema?) -> [(String, GeneratedContent)] {
      let about = (schema?.about).map { [("description", text($0))] } ?? [], title = (schema?.name).map { [("title", text($0))] } ?? []
      switch shape {
      case .any: return []
      case .null: return [("type", text("null"))]
      case .value(let name, let limits): return [("type", text(name))] + limited(limits)
      case .words(let all): return title + about + [("type", text("string")), ("enum", all.generatedContent)]
      case .list(let item, let limits): return [("type", text("array")), ("items", put(body(item.with(limits.flatMap { limit -> [Limit] in if case .element(let own) = limit { return own }; return [] }), nil)))] + limited(limits)
      case .choice(let all): return title + about + [("anyOf", .init(kind: .array(all.map { put(body($0, nil)) })))]
      case .object(let parts):
        return title + about + [("type", text("object")), ("properties", put(parts.map { part in (part.name, put((part.about.map { [("description", text($0))] } ?? []) + body(part.shape, nil))) })),
          ("required", parts.filter { !$0.optional }.map(\.name).generatedContent), ("additionalProperties", .init(kind: .bool(false))), ("x-order", parts.map(\.name).generatedContent)]
      case .named(let schema): return reference(schema)
      case .reference(let name): return [("$ref", text(name == self.name ? "#" : "#/$defs/\(name)"))]
      case .type(let make): let schema = make(); return schema.name == self.name && schema.isStructure ? [("$ref", text("#"))] : reference(schema)
      case .json(let whole): if case .structure(let all, let order) = whole.kind { return order.map { ($0, all[$0]!) } }; return []
      }
    }
    for one in others { _ = reference(one) }; var whole = body(shape, isStructure ? self : nil); if !order.isEmpty { whole.append(("$defs", put(order.map { ($0, found[$0]!) }))) }
    return put(whole)
  }
  private var isStructure: Bool { switch shape { case .object, .choice, .words: true; default: false } }
  public var debugDescription: String { json.jsonString }
  public func encode(to encoder: any Encoder) throws { try json.encode(to: encoder) }
  public init(from decoder: any Decoder) throws { self.init(json: try GeneratedContent(from: decoder)) }
}
/// As plain JSON, for schemas and transcripts
extension GeneratedContent: Codable {
  private struct Key: CodingKey { let stringValue: String; init(stringValue: String) { self.stringValue = stringValue }; var intValue: Int? { nil }; init?(intValue: Int) { nil } }
  public func encode(to encoder: any Encoder) throws {
    switch kind {
    case .null: var c = encoder.singleValueContainer(); try c.encodeNil()
    case .bool(let v): var c = encoder.singleValueContainer(); try c.encode(v)
    case .number(let v): var c = encoder.singleValueContainer(); if let whole = Int(exactly: v) { try c.encode(whole) } else { try c.encode(v) }
    case .string(let v): var c = encoder.singleValueContainer(); try c.encode(v)
    case .array(let all): var c = encoder.unkeyedContainer(); for one in all { try c.encode(one) }
    case .structure(let all, let order): var c = encoder.container(keyedBy: Key.self); for key in order { try c.encode(all[key], forKey: Key(stringValue: key)) }
    }
  }
  public init(from decoder: any Decoder) throws {
    if let c = try? decoder.container(keyedBy: Key.self) { self.init(kind: .structure(properties: Dictionary(uniqueKeysWithValues: try c.allKeys.map { ($0.stringValue, try c.decode(GeneratedContent.self, forKey: $0)) }), orderedKeys: c.allKeys.map(\.stringValue).sorted())); return }
    if var c = try? decoder.unkeyedContainer() { var all: [GeneratedContent] = []; while !c.isAtEnd { all.append(try c.decode(GeneratedContent.self)) }; self.init(kind: .array(all)); return }
    let c = try decoder.singleValueContainer(); if c.decodeNil() { self.init(kind: .null) } else if let v = try? c.decode(Bool.self) { self.init(kind: .bool(v)) } else if let v = try? c.decode(Double.self) { self.init(kind: .number(v)) } else { self.init(kind: .string(try c.decode(String.self))) }
  }
}

/// A shape that an app puts together while it runs
public struct DynamicGenerationSchema: Sendable {
  public struct Property: Sendable {
    let name: String, about: String?, schema: DynamicGenerationSchema, optional: Bool
    public init(name: String, description: String? = nil, schema: DynamicGenerationSchema, isOptional: Bool = false) { self.name = name; about = description; self.schema = schema; optional = isOptional }
  }
  indirect enum Kind: Sendable { case object([Property]), choices([DynamicGenerationSchema]), words([String]), list(DynamicGenerationSchema, [Limit]), type(Shape), reference(String), null }
  let name: String?, about: String?, kind: Kind
  private init(_ name: String?, _ about: String?, _ kind: Kind) { self.name = name; self.about = about; self.kind = kind }
  public init(name: String, description: String? = nil, properties: [Property]) { self.init(name, description, .object(properties)) }
  public init(name: String, description: String? = nil, representNilExplicitlyInGeneratedContent: Bool, properties: [Property]) {
    self.init(name, description, .object(representNilExplicitlyInGeneratedContent ? properties.map { $0.optional ? Property(name: $0.name, description: $0.about, schema: Self(nil, nil, .choices([$0.schema, .null]))) : $0 } : properties))
  }
  public init(name: String, description: String? = nil, anyOf choices: [DynamicGenerationSchema]) { self.init(name, description, .choices(choices)) }
  public init(name: String, description: String? = nil, anyOf choices: [String]) { self.init(name, description, .words(choices)) }
  public init(arrayOf itemSchema: DynamicGenerationSchema, minimumElements: Int? = nil, maximumElements: Int? = nil) { self.init(nil, nil, .list(itemSchema, minimumElements == nil && maximumElements == nil ? [] : [.count(least: minimumElements, most: maximumElements)])) }
  public init<Value: Generable>(type: Value.Type, guides: [GenerationGuide<Value>] = []) { self.init(nil, nil, .type(Shape.type { Value.generationSchema }.with(guides.flatMap(\.limits)))) }
  public init(referenceTo name: String) { self.init(nil, nil, .reference(name)) }
  public static let null = Self(nil, nil, .null)
  /// This schema's own shape
  var shape: Shape {
    switch kind {
    case .object(let all): .object(all.map { .init(name: $0.name, about: $0.about, shape: $0.schema.part, optional: $0.optional) })
    case .choices(let all): .choice(all.map(\.part))
    case .words(let all): .words(all)
    case .list(let item, let limits): .list(item.part, limits)
    case .type(let shape): shape
    case .reference(let name): .reference(name)
    case .null: .null
    }
  }
  /// Its shape inside another, where it goes by its name
  private var part: Shape { name.map { .named(GenerationSchema(name: $0, shape, about: about)) } ?? shape }
}

/// For `@Generable`: nothing for a nil, whatever its type is
public func _present(_ value: some ConvertibleToGeneratedContent) -> (any ConvertibleToGeneratedContent)? { if case .null = value.generatedContent.kind { nil } else { value } }
