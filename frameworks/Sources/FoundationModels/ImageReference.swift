@_exported import Foundation

/// A picture that the model names by its label. Tools and answers can hold one, and the app looks it up in the session's history.
public struct ImageReference: Generable, Equatable, Sendable {
  public let attachmentLabel: String
  public static var generationSchema: GenerationSchema {
    GenerationSchema(type: Self.self, properties: [.init(name: "attachmentLabel", description: "The label of an image in this conversation", type: String.self)])
  }
  public var generatedContent: GeneratedContent { GeneratedContent(properties: ["attachmentLabel": attachmentLabel]) }
  public init(_ content: GeneratedContent) throws { attachmentLabel = try content.value(String.self, forProperty: "attachmentLabel") }

  /// The newest picture with the label
  public func resolved(in history: some Sequence<Transcript.Entry>) -> Transcript.ImageAttachment? {
    var found: Transcript.ImageAttachment?
    for entry in history { for case .attachment(let a) in Self.segments(entry) where a.label == attachmentLabel { if case .image(let image) = a.content { found = image } } }
    return found
  }

  private static func segments(_ entry: Transcript.Entry) -> [Transcript.Segment] {
    switch entry { case .instructions(let v): v.segments; case .prompt(let v): v.segments; case .toolOutput(let v): v.segments; case .response(let v): v.segments; default: [] }
  }

  public struct PartiallyGenerated: ConvertibleFromGeneratedContent, Equatable, Sendable {
    public var attachmentLabel: String.PartiallyGenerated?
    public init(_ content: GeneratedContent) throws { attachmentLabel = try? content.value(String?.self, forProperty: "attachmentLabel") }
  }
}
