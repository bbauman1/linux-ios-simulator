import Foundation

// Shapes that an app puts together while it runs. They are checked, as Apple's are, but no model fills them in.

public struct DynamicGenerationSchema: Sendable {
  public struct Property: Sendable {
    let name: String, schema: DynamicGenerationSchema
    public init(name: String, description: String? = nil, schema: DynamicGenerationSchema, isOptional: Bool = false) { self.name = name; self.schema = schema }
  }
  indirect enum Kind: Sendable { case object([Property]), choices([DynamicGenerationSchema]), words([String]), list(DynamicGenerationSchema), type(String), reference(String), null }
  let name: String?, kind: Kind
  private init(_ name: String?, _ kind: Kind) { self.name = name; self.kind = kind }
  public init(name: String, description: String? = nil, properties: [Property]) { self.init(name, .object(properties)) }
  public init(name: String, description: String? = nil, representNilExplicitlyInGeneratedContent: Bool, properties: [Property]) { self.init(name, .object(properties)) }
  public init(name: String, description: String? = nil, anyOf choices: [DynamicGenerationSchema]) { self.init(name, .choices(choices)) }
  public init(name: String, description: String? = nil, anyOf choices: [String]) { self.init(name, .words(choices)) }
  public init(arrayOf itemSchema: DynamicGenerationSchema, minimumElements: Int? = nil, maximumElements: Int? = nil) { self.init(nil, .list(itemSchema)) }
  public init<Value: Generable>(type: Value.Type, guides: [GenerationGuide<Value>] = []) { self.init(nil, .type(String(describing: type))) }
  public init(referenceTo name: String) { self.init(nil, .reference(name)) }
  public static let null = Self(nil, .null)
}
public struct GenerationSchema: Sendable, CustomDebugStringConvertible {
  public enum SchemaError: LocalizedError {
    public struct Context: Sendable { public let debugDescription: String; public init(debugDescription: String) { self.debugDescription = debugDescription } }
    case duplicateType(schema: String?, type: String, context: Context), duplicateProperty(schema: String, property: String, context: Context)
    case emptyTypeChoices(schema: String, context: Context), undefinedReferences(schema: String?, references: [String], context: Context)
    public var errorDescription: String? {
      switch self { case .duplicateType(_, _, let c), .duplicateProperty(_, _, let c), .emptyTypeChoices(_, let c), .undefinedReferences(_, _, let c): c.debugDescription }
    }
  }
  public let name: String
  public var debugDescription: String { name }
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
      case .list(let item): try look(item)
      case .reference(let name): wanted.append(name)
      case .type, .null: break
      }
    }
    for schema in [root] + dependencies { try look(schema) }
    let missing = wanted.filter { !names.contains($0) }
    if !missing.isEmpty { throw SchemaError.undefinedReferences(schema: root.name, references: missing, context: .init(debugDescription: "No schema is called \(missing.joined(separator: ", "))")) }
    name = root.name ?? "Schema"
  }
}

/// What a model wrote for a schema. Apps can also read JSON with it.
public struct GeneratedContent: Generable, Equatable, CustomDebugStringConvertible {
  private let text: String
  public init(json: String) throws {
    guard (try? JSONSerialization.jsonObject(with: Data(json.utf8), options: .fragmentsAllowed)) != nil else { throw Self.wrong("This isn't JSON") }
    text = json
  }
  private init(value: Any) throws { text = String(decoding: try JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed, .sortedKeys]), as: UTF8.self) }
  private static func wrong(_ text: String) -> LanguageModelSession.GenerationError { .decodingFailure(.init(debugDescription: text)) }
  private var object: Any? { try? JSONSerialization.jsonObject(with: Data(text.utf8), options: .fragmentsAllowed) }
  public var jsonString: String { text }
  public var isComplete: Bool { true }
  public var debugDescription: String { text }
  /// Reads numbers, texts, lists of these and further content. The shapes of an app's own types aren't known here.
  public func value<Value: Generable>(_ type: Value.Type = Value.self) throws -> Value {
    if let own = self as? Value { return own }
    guard let type = type as? any Decodable.Type, let value = try? JSONDecoder().decode(type, from: Data(text.utf8)) as? Value else { throw Self.wrong("The content isn't a \(Value.self)") }
    return value
  }
  public func value<Value: Generable>(_ type: Value.Type = Value.self, forProperty property: String) throws -> Value {
    guard let one = (object as? [String: Any])?[property] else { throw Self.wrong("There is no property called \(property)") }
    return try Self(value: one).value(type)
  }
}
extension LanguageModelSession {
  private static var none: GenerationError { .assetsUnavailable(.init(debugDescription: "There is no language model on this device")) }
  @discardableResult public nonisolated(nonsending) func respond(to prompt: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<GeneratedContent> { throw Self.none }
  @discardableResult public nonisolated(nonsending) func respond(to prompt: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) async throws -> Response<GeneratedContent> { throw Self.none }
  @discardableResult public nonisolated(nonsending) func respond(schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init(), @PromptBuilder prompt: () throws -> Prompt) async throws -> Response<GeneratedContent> { _ = try prompt(); throw Self.none }
  public func streamResponse(to prompt: String, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<GeneratedContent> { .init() }
  public func streamResponse(to prompt: Prompt, schema: GenerationSchema, includeSchemaInPrompt: Bool = true, options: GenerationOptions = .init()) -> ResponseStream<GeneratedContent> { .init() }
}
