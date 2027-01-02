import CoreGraphics
import CoreImage
import CoreVideo
import Foundation
import ImageIO
import UniformTypeIdentifiers

public protocol PromptRepresentable { @PromptBuilder var promptRepresentation: Prompt { get } }
public protocol InstructionsRepresentable { @InstructionsBuilder var instructionsRepresentation: Instructions { get } }
/// Texts after one another become one, with a line break in between.
func joined(_ all: [[Transcript.Segment]]) -> [Transcript.Segment] {
  var out: [Transcript.Segment] = []
  for one in all.joined() { if case .text(let new) = one { if new.content.isEmpty { continue }; if case .text(var old)? = out.last { old.content += "\n" + new.content; out[out.count - 1] = .text(old); continue } }; out.append(one) }
  return out
}
public struct Prompt: PromptRepresentable, Sendable {
  var segments: [Transcript.Segment]
  public init(_ content: some PromptRepresentable) { self = content.promptRepresentation }
  public init(@PromptBuilder _ content: () throws -> Prompt) rethrows { self = try content() }
  init(text: String) { segments = [.text(.init(content: text))] }
  init(joining all: [Prompt]) { segments = joined(all.map(\.segments)) }
  init(segments: [Transcript.Segment]) { self.segments = segments }
  public var promptRepresentation: Prompt { return self }  // `return` keeps the builder out
}
public struct Instructions: InstructionsRepresentable, Sendable {
  var segments: [Transcript.Segment]
  public init(_ content: some InstructionsRepresentable) { self = content.instructionsRepresentation }
  public init(@InstructionsBuilder _ content: () throws -> Instructions) rethrows { self = try content() }
  init(text: String) { segments = [.text(.init(content: text))] }
  init(joining all: [Instructions]) { segments = joined(all.map(\.segments)) }
  public var instructionsRepresentation: Instructions { return self }
}
extension String: PromptRepresentable, InstructionsRepresentable {
  public var promptRepresentation: Prompt { return Prompt(text: self) }
  public var instructionsRepresentation: Instructions { return Instructions(text: self) }
}
@resultBuilder public struct PromptBuilder {
  public static func buildExpression(_ one: some PromptRepresentable) -> Prompt { one.promptRepresentation }
  public static func buildExpression(_ one: Prompt) -> Prompt { one }
  public static func buildBlock(_ parts: Prompt...) -> Prompt { Prompt(joining: parts) }
  public static func buildArray(_ parts: [Prompt]) -> Prompt { Prompt(joining: parts) }
  public static func buildOptional(_ part: Prompt?) -> Prompt { part ?? Prompt(joining: []) }
  public static func buildEither(first: Prompt) -> Prompt { first }
  public static func buildEither(second: Prompt) -> Prompt { second }
  public static func buildLimitedAvailability(_ part: Prompt) -> Prompt { part }
}
@resultBuilder public struct InstructionsBuilder {
  public static func buildExpression(_ one: some InstructionsRepresentable) -> Instructions { one.instructionsRepresentation }
  public static func buildExpression(_ one: Instructions) -> Instructions { one }
  public static func buildBlock(_ parts: Instructions...) -> Instructions { Instructions(joining: parts) }
  public static func buildArray(_ parts: [Instructions]) -> Instructions { Instructions(joining: parts) }
  public static func buildOptional(_ part: Instructions?) -> Instructions { part ?? Instructions(joining: []) }
  public static func buildEither(first: Instructions) -> Instructions { first }
  public static func buildEither(second: Instructions) -> Instructions { second }
  public static func buildLimitedAvailability(_ part: Instructions) -> Instructions { part }
}

/// A picture that goes to the model with a prompt
public struct ImageAttachmentContent: Sendable, Equatable { let image: Transcript.ImageAttachment }
public struct Attachment<Content>: Sendable where Content: Sendable {
  let content: Content; var label: String?
  init(_content: Content) { content = _content }  // not public, or `Attachment(picture)` alone would hold the picture itself
  public func label(_ label: String) -> Attachment<Content> { var it = self; it.label = label; return it }
}
extension Attachment: PromptRepresentable where Content == ImageAttachmentContent {
  public init(_ image: CGImage, orientation: CGImagePropertyOrientation? = nil) { self.init(_content: ImageAttachmentContent(image: .init(image, orientation: orientation))) }
  public init(_ pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(cvPixelBuffer: pixelBuffer), orientation: orientation) }
  public init(imageURL: URL, orientation: CGImagePropertyOrientation? = nil) { self.init(_content: ImageAttachmentContent(image: .init(imageURL: imageURL, orientation: orientation))) }
  public init(_ image: CIImage, orientation: CGImagePropertyOrientation? = nil) {
    // An image without an end, or an empty one, can't be a picture.
    let size = image.extent.isInfinite || image.extent.isEmpty ? CGRect(x: 0, y: 0, width: 1, height: 1) : image.extent
    self.init(CIContext().createCGImage(image, from: size)!, orientation: orientation)
  }
  public var promptRepresentation: Prompt { return Prompt(segments: [.attachment(.init(content: .image(content.image), label: label))]) }
}

/// Everything that was said in a session
public struct Transcript: Sendable, Equatable, RandomAccessCollection, Codable {
  public enum Entry: Sendable, Identifiable, Equatable, CustomStringConvertible {
    case instructions(Instructions), prompt(Prompt), toolCalls(ToolCalls), toolOutput(ToolOutput), response(Response), reasoning(Reasoning), data(DataEntry)
    public var id: String { switch self { case .instructions(let v): v.id; case .prompt(let v): v.id; case .toolCalls(let v): v.id; case .toolOutput(let v): v.id; case .response(let v): v.id; case .reasoning(let v): v.id; case .data(let v): v.id } }
    public var description: String {
      switch self { case .instructions(let v): "(Instructions) \(v)"; case .prompt(let v): "(Prompt) \(v)"; case .toolCalls(let v): "(ToolCalls) \(v)"; case .toolOutput(let v): "(ToolOutput) \(v)"; case .response(let v): "(Response) \(v)"; case .reasoning(let v): "(Reasoning) \(v)"; case .data(let v): "(Data) \(v.contentType.identifier)" }
    }
  }
  public enum Segment: Sendable, Identifiable, Equatable, CustomStringConvertible {
    case text(TextSegment), structure(StructuredSegment), attachment(AttachmentSegment)
    public var id: String { switch self { case .text(let v): v.id; case .structure(let v): v.id; case .attachment(let v): v.id } }
    public var description: String { switch self { case .text(let v): v.content; case .structure(let v): v.content.jsonString; case .attachment(let v): v.label ?? "Attachment" } }
  }
  public struct TextSegment: Sendable, Identifiable, Equatable, CustomStringConvertible { public var id, content: String; public init(id: String = UUID().uuidString, content: String) { self.id = id; self.content = content }; public var description: String { content } }
  public struct StructuredSegment: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id, source: String, content: GeneratedContent; public var schemaName: String { get { source } set { source = newValue } }
    public init(id: String = UUID().uuidString, source: String, content: GeneratedContent) { self.id = id; self.source = source; self.content = content }
    public init(id: String = UUID().uuidString, schemaName: String, content: GeneratedContent) { self.init(id: id, source: schemaName, content: content) }
    public var description: String { content.jsonString }
  }
  public struct AttachmentSegment: Sendable, Identifiable, Equatable { public var id: String, content: Attachment, label: String?; public init(id: String = UUID().uuidString, content: Attachment, label: String? = nil) { self.id = id; self.content = content; self.label = label } }
  public enum Attachment: Sendable, Equatable { case image(ImageAttachment), data(DataAttachment) }
  public struct DataAttachment: Sendable, Equatable { public var contentType: UTType, content: Data, metadata: GeneratedContent; public init(contentType: UTType, content: Data, metadata: GeneratedContent = .init(kind: .null)) { self.contentType = contentType; self.content = content; self.metadata = metadata } }
  public struct ImageAttachment: @unchecked Sendable, Equatable {
    private let image: CGImage?; public let url: URL?, orientation: CGImagePropertyOrientation
    public init(_ image: CGImage, orientation: CGImagePropertyOrientation? = nil) { self.image = image; url = nil; self.orientation = orientation ?? .up }
    public init(imageURL: URL, orientation: CGImagePropertyOrientation? = nil) { image = CGImageSourceCreateWithURL(imageURL as CFURL, nil).flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }; url = imageURL; self.orientation = orientation ?? .up }
    /// One clear pixel if the file isn't a picture
    public var cgImage: CGImage { image ?? Self.clear }
    static var clear: CGImage { CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()! }
    var png: Data? { let out = NSMutableData(); guard let to = CGImageDestinationCreateWithData(out as CFMutableData, UTType.png.identifier as CFString, 1, nil) else { return nil }; CGImageDestinationAddImage(to, cgImage, nil); return CGImageDestinationFinalize(to) ? out as Data : nil }
    public static func == (a: Self, b: Self) -> Bool { a.url == b.url && a.orientation == b.orientation && (a.url != nil || a.image === b.image) }
  }
  public struct Instructions: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id: String, segments: [Segment], toolDefinitions: [ToolDefinition]
    public init(id: String = UUID().uuidString, segments: [Segment], toolDefinitions: [ToolDefinition]) { self.id = id; self.segments = segments; self.toolDefinitions = toolDefinitions }
    public var description: String { plain(segments) }
  }
  public struct ToolDefinition: Sendable, Equatable {
    public var name, description: String, parameters: GenerationSchema
    public init(name: String, description: String, parameters: GenerationSchema) { self.name = name; self.description = description; self.parameters = parameters }
    public init(tool: some Tool) { self.init(name: tool.name, description: tool.description, parameters: tool.parameters) }
    public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.description == b.description }
  }
  public struct Prompt: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id: String, segments: [Segment], options: GenerationOptions, responseFormat: ResponseFormat?, contextOptions = ContextOptions(), metadata: [String: GeneratedContent] = [:]
    public init(id: String = UUID().uuidString, segments: [Segment], options: GenerationOptions = .init(), responseFormat: ResponseFormat? = nil) { self.id = id; self.segments = segments; self.options = options; self.responseFormat = responseFormat }
    public init(id: String = UUID().uuidString, metadata: [String: any ConvertibleToGeneratedContent], segments: [Segment], options: GenerationOptions = .init(), responseFormat: ResponseFormat? = nil, contextOptions: ContextOptions = .init()) { self.init(id: id, segments: segments, options: options, responseFormat: responseFormat); self.contextOptions = contextOptions; self.metadata = metadata.mapValues { $0.generatedContent } }
    public var description: String { plain(segments) }
  }
  public struct ResponseFormat: Sendable, Equatable {
    public enum Kind: Sendable { case schema(GenerationSchema) }
    public let kind: Kind; public var name: String { switch kind { case .schema(let schema): schema.name } }
    public init(schema: GenerationSchema) { kind = .schema(schema) }
    public init<Content: Generable>(type: Content.Type) { kind = .schema(Content.generationSchema) }
    public static func == (a: Self, b: Self) -> Bool { a.name == b.name }
  }
  public struct ToolCall: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id, toolName: String, arguments: GeneratedContent, metadata: [String: GeneratedContent] = [:]
    public init(id: String, toolName: String, arguments: GeneratedContent) { self.id = id; self.toolName = toolName; self.arguments = arguments }
    public init(id: String, metadata: [String: any ConvertibleToGeneratedContent], toolName: String, arguments: GeneratedContent) { self.init(id: id, toolName: toolName, arguments: arguments); self.metadata = metadata.mapValues { $0.generatedContent } }
    public var description: String { "\(toolName): \(arguments.jsonString)" }
  }
  public struct ToolCalls: Sendable, Identifiable, Equatable, RandomAccessCollection, CustomStringConvertible {
    public var id: String; var calls: [ToolCall]
    public init<S: Sequence>(id: String = UUID().uuidString, _ calls: S) where S.Element == ToolCall { self.id = id; self.calls = Array(calls) }
    public var startIndex: Int { 0 }; public var endIndex: Int { calls.count }; public subscript(index: Int) -> ToolCall { calls[index] }
    public var description: String { calls.map(\.description).joined(separator: "; ") }
  }
  public struct ToolOutput: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id, toolName: String, segments: [Segment]
    public init(id: String, toolName: String, segments: [Segment]) { self.id = id; self.toolName = toolName; self.segments = segments }
    public var description: String { "\(toolName): \(plain(segments))" }
  }
  public struct Response: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id: String, assetIDs: [String] = [], segments: [Segment], metadata: [String: GeneratedContent] = [:]
    public init(id: String = UUID().uuidString, assetIDs: [String], segments: [Segment]) { self.id = id; self.assetIDs = assetIDs; self.segments = segments }
    public init(id: String = UUID().uuidString, metadata: [String: any ConvertibleToGeneratedContent], segments: [Segment]) { self.id = id; self.segments = segments; self.metadata = metadata.mapValues { $0.generatedContent } }
    public var description: String { plain(segments) }
  }
  public struct Reasoning: Sendable, Identifiable, Equatable, CustomStringConvertible {
    public var id: String, segments: [Segment], signature: Data?, metadata: [String: GeneratedContent] = [:]
    public init(id: String = UUID().uuidString, metadata: [String: any ConvertibleToGeneratedContent] = [:], segments: [Segment], signature: Data? = nil) { self.id = id; self.segments = segments; self.signature = signature; self.metadata = metadata.mapValues { $0.generatedContent } }
    public var description: String { plain(segments) }
  }
  public struct DataEntry: Sendable, Identifiable, Equatable { public var id: String, contentType: UTType, content: Data, metadata: GeneratedContent; public init(id: String = UUID().uuidString, contentType: UTType, content: Data, metadata: GeneratedContent = .init(kind: .null)) { self.id = id; self.contentType = contentType; self.content = content; self.metadata = metadata } }

  var entries: [Entry]
  public init(entries: some Sequence<Entry> = []) { self.entries = Array(entries) }
  public var startIndex: Int { 0 }
  public var endIndex: Int { entries.count }
  public subscript(index: Int) -> Entry { entries[index] }

  /// The entries without the instructions, which can be changed
  public var history: HistoryView {
    get { HistoryView(entries: entries.filter { !$0.isInstructions }) }
    set { entries = entries.filter(\.isInstructions) + newValue.entries }
  }
  public struct HistoryView: Sendable, RandomAccessCollection, MutableCollection, RangeReplaceableCollection, ExpressibleByArrayLiteral {
    public struct Index: Hashable, Comparable, Sendable { let at: Int; public static func < (a: Self, b: Self) -> Bool { a.at < b.at } }
    public typealias SubSequence = Slice<HistoryView>
    var entries: [Entry]
    init(entries: [Entry]) { self.entries = entries }
    public init() { entries = [] }
    public init(arrayLiteral elements: Entry...) { entries = elements }
    public var startIndex: Index { Index(at: 0) }; public var endIndex: Index { Index(at: entries.count) }
    public func index(after i: Index) -> Index { Index(at: i.at + 1) }; public func index(before i: Index) -> Index { Index(at: i.at - 1) }
    public func index(_ i: Index, offsetBy n: Int) -> Index { Index(at: i.at + n) }; public func distance(from a: Index, to b: Index) -> Int { b.at - a.at }
    public subscript(i: Index) -> Entry { get { entries[i.at] } set { entries[i.at] = newValue } }
    public mutating func replaceSubrange<C: Collection>(_ range: Range<Index>, with new: C) where C.Element == Entry { entries.replaceSubrange(range.lowerBound.at..<range.upperBound.at, with: new) }
  }

  // The names in a saved transcript. Pictures are saved as PNG files.
  public func encode(to encoder: any Encoder) throws { try GeneratedContent(properties: ["type": "FoundationModels.Transcript", "version": 1, "transcript": GeneratedContent(properties: ["entries": entries.map(\.saved)])]).encode(to: encoder) }
  public init(from decoder: any Decoder) throws {
    let all = try GeneratedContent(from: decoder), list = try all.value(GeneratedContent.self, forProperty: "transcript").value([GeneratedContent].self, forProperty: "entries"); entries = try list.map(Entry.init(saved:))
  }
}
func plain(_ all: [Transcript.Segment]) -> String { all.map(\.description).joined(separator: "\n") }

extension Transcript.Segment {
  var saved: GeneratedContent {
    switch self {
    case .text(let v): GeneratedContent(properties: ["type": "text", "id": v.id, "text": v.content])
    case .structure(let v): GeneratedContent(properties: ["type": "structure", "id": v.id, "structure": GeneratedContent(properties: ["source": v.source, "content": v.content])])
    case .attachment(let v):
      switch v.content {
      case .image(let image): GeneratedContent(properties: ["type": "image", "id": v.id, "label": v.label, "url": image.url?.absoluteString, "orientation": Int(image.orientation.rawValue), "png": image.url == nil ? image.png?.base64EncodedString() : nil])
      case .data(let data): GeneratedContent(properties: ["type": "data", "id": v.id, "label": v.label, "contentType": data.contentType.identifier, "content": data.content.base64EncodedString(), "metadata": data.metadata])
      }
    }
  }
  init(saved: GeneratedContent) throws {
    let id = try saved.value(String.self, forProperty: "id"), label = try saved.value(String?.self, forProperty: "label")
    switch try saved.value(String.self, forProperty: "type") {
    case "text": self = .text(.init(id: id, content: try saved.value(forProperty: "text")))
    case "structure": let v = try saved.value(GeneratedContent.self, forProperty: "structure"); self = .structure(.init(id: id, source: try v.value(forProperty: "source"), content: try v.value(forProperty: "content")))
    case "image":
      let side = CGImagePropertyOrientation(rawValue: UInt32(try saved.value(Int?.self, forProperty: "orientation") ?? 1))
      if let url = try saved.value(String?.self, forProperty: "url").flatMap(URL.init(string:)) { self = .attachment(.init(id: id, content: .image(.init(imageURL: url, orientation: side)), label: label)); return }
      guard let png = try saved.value(String?.self, forProperty: "png").flatMap({ Data(base64Encoded: $0) }), let image = CGImageSourceCreateWithData(png as CFData, nil).flatMap({ CGImageSourceCreateImageAtIndex($0, 0, nil) }) else { throw saved.wrong("a picture") }
      self = .attachment(.init(id: id, content: .image(.init(image, orientation: side)), label: label))
    case "data": self = .attachment(.init(id: id, content: .data(.init(contentType: UTType(try saved.value(String.self, forProperty: "contentType")) ?? .data, content: Data(base64Encoded: try saved.value(String.self, forProperty: "content")) ?? Data(), metadata: try saved.value(forProperty: "metadata"))), label: label))
    case let other: throw saved.wrong("a segment (\(other))")
    }
  }
}
extension Transcript.Entry {
  var isInstructions: Bool { if case .instructions = self { true } else { false } }
  private static func map(_ all: [String: GeneratedContent]) -> GeneratedContent { .init(kind: .structure(properties: all, orderedKeys: all.keys.sorted())) }
  var saved: GeneratedContent {
    switch self {
    case .instructions(let v): GeneratedContent(properties: ["role": "instructions", "id": v.id, "contents": v.segments.map(\.saved), "tools": v.toolDefinitions.map { GeneratedContent(properties: ["type": "function", "function": GeneratedContent(properties: ["name": $0.name, "description": $0.description, "parameters": $0.parameters.json])]) }])
    case .prompt(let v): GeneratedContent(properties: ["role": "user", "id": v.id, "contents": v.segments.map(\.saved), "options": GeneratedContent(properties: ["temperature": v.options.temperature, "maximumResponseTokens": v.options.maximumResponseTokens]), "responseFormat": v.responseFormat.map { format in switch format.kind { case .schema(let schema): schema.json } }, "contextOptions": v.contextOptions == .init() ? nil : v.contextOptions.saved, "metadata": Self.map(v.metadata)])
    case .response(let v): GeneratedContent(properties: ["role": "response", "id": v.id, "contents": v.segments.map(\.saved), "assets": v.assetIDs, "metadata": Self.map(v.metadata)])
    case .toolCalls(let v): GeneratedContent(properties: ["role": "response", "id": v.id, "toolCalls": v.calls.map { GeneratedContent(properties: ["id": $0.id, "name": $0.toolName, "arguments": $0.arguments.jsonString, "metadata": Self.map($0.metadata)]) }])
    case .toolOutput(let v): GeneratedContent(properties: ["role": "tool", "id": v.id, "toolName": v.toolName, "contents": v.segments.map(\.saved)])
    case .reasoning(let v): GeneratedContent(properties: ["role": "reasoning", "id": v.id, "contents": v.segments.map(\.saved), "signature": v.signature?.base64EncodedString(), "metadata": Self.map(v.metadata)])
    case .data(let v): GeneratedContent(properties: ["role": "data", "id": v.id, "contentType": v.contentType.identifier, "content": v.content.base64EncodedString(), "metadata": v.metadata])
    }
  }
  init(saved: GeneratedContent) throws {
    let id = try saved.value(String.self, forProperty: "id"), segments = try (saved.value([GeneratedContent]?.self, forProperty: "contents") ?? []).map(Transcript.Segment.init(saved:))
    func map(_ from: GeneratedContent) throws -> [String: any ConvertibleToGeneratedContent] { if case .structure(let all, _)? = try from.value(GeneratedContent?.self, forProperty: "metadata")?.kind { all } else { [:] } }
    switch try saved.value(String.self, forProperty: "role") {
    case "instructions":
      self = .instructions(.init(id: id, segments: segments, toolDefinitions: try (saved.value([GeneratedContent]?.self, forProperty: "tools") ?? []).map { let f = try $0.value(GeneratedContent.self, forProperty: "function"); return .init(name: try f.value(forProperty: "name"), description: try f.value(forProperty: "description"), parameters: GenerationSchema(json: try f.value(forProperty: "parameters"))) }))
    case "user":
      let options = try saved.value(GeneratedContent?.self, forProperty: "options"), format = try saved.value(GeneratedContent?.self, forProperty: "responseFormat")
      self = .prompt(.init(id: id, metadata: try map(saved), segments: segments, options: .init(temperature: try options?.value(Double?.self, forProperty: "temperature") ?? nil, maximumResponseTokens: try options?.value(Int?.self, forProperty: "maximumResponseTokens") ?? nil), responseFormat: format.map { .init(schema: GenerationSchema(json: $0)) }, contextOptions: try saved.value(GeneratedContent?.self, forProperty: "contextOptions").map(ContextOptions.init(saved:)) ?? .init()))
    case "response":
      if let calls = try saved.value([GeneratedContent]?.self, forProperty: "toolCalls") { self = .toolCalls(.init(id: id, try calls.map { .init(id: try $0.value(forProperty: "id"), metadata: try map($0), toolName: try $0.value(forProperty: "name"), arguments: try GeneratedContent(json: try $0.value(forProperty: "arguments"))) })) }
      else { var v = Transcript.Response(id: id, metadata: try map(saved), segments: segments); v.assetIDs = try saved.value([String]?.self, forProperty: "assets") ?? []; self = .response(v) }
    case "tool": self = .toolOutput(.init(id: id, toolName: try saved.value(forProperty: "toolName"), segments: segments))
    case "reasoning": self = .reasoning(.init(id: id, metadata: try map(saved), segments: segments, signature: try saved.value(String?.self, forProperty: "signature").flatMap { Data(base64Encoded: $0) }))
    case "data": self = .data(.init(id: id, contentType: UTType(try saved.value(String.self, forProperty: "contentType")) ?? .data, content: Data(base64Encoded: try saved.value(String.self, forProperty: "content")) ?? Data(), metadata: try saved.value(forProperty: "metadata")))
    case let other: throw saved.wrong("an entry (\(other))")
    }
  }
}
extension GenerationSchema { init(json: GeneratedContent) { self.init(name: (try? json.value(String.self, forProperty: "title")) ?? "Schema", .json(json.inOrder)) } }
extension GeneratedContent {
  /// Decoders lose the order of keys. A schema keeps that of its properties in x-order.
  fileprivate var inOrder: GeneratedContent {
    switch kind {
    case .array(let all): return .init(kind: .array(all.map(\.inOrder)))
    case .structure(var all, let order):
      all = all.mapValues(\.inOrder)
      if let names = try? value([String].self, forProperty: "x-order"), case .structure(let parts, let old)? = all["properties"]?.kind { let known = names.filter { parts[$0] != nil }; all["properties"] = .init(kind: .structure(properties: parts, orderedKeys: known + old.filter { !known.contains($0) })) }
      return .init(kind: .structure(properties: all, orderedKeys: order))
    default: return self
    }
  }
}
extension ContextOptions {
  fileprivate var saved: GeneratedContent {
    let level: String? = switch reasoningLevel { case .light: "light"; case .moderate: "moderate"; case .deep: "deep"; case .custom(let name): "custom:" + name; case nil: nil }
    return GeneratedContent(properties: ["includeSchemaInPrompt": includeSchemaInPrompt, "reasoningLevel": level])
  }
  fileprivate init(saved: GeneratedContent) throws {
    let level = try saved.value(String?.self, forProperty: "reasoningLevel")
    self.init(includeSchemaInPrompt: try saved.value(Bool?.self, forProperty: "includeSchemaInPrompt"), reasoningLevel: level.map { switch $0 { case "light": .light; case "moderate": .moderate; case "deep": .deep; default: .custom(String($0.dropFirst(7))) } })
  }
}
