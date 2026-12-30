import Foundation

extension PrivateCloudComputeLanguageModel: LanguageModel {
  public struct Executor: LanguageModelExecutor {
    public typealias Model = PrivateCloudComputeLanguageModel
    public struct Configuration: Hashable, Sendable {}
    public init(configuration: Configuration) throws {}
    public nonisolated(nonsending) func respond(to request: LanguageModelExecutorGenerationRequest, model: PrivateCloudComputeLanguageModel, streamingInto channel: LanguageModelExecutorGenerationChannel) async throws { try await Source.current.respond(request, channel) }
  }
  public var capabilities: LanguageModelCapabilities { .init([.guidedGeneration, .toolCalling, .vision, .reasoning]) }
  public var executorConfiguration: Executor.Configuration { .init() }
}
