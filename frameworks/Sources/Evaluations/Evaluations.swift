// The names of Apple's Evaluations, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("Evaluations: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol Evaluation {
  associatedtype Sample
  associatedtype SampleLoader
  var dataset: Self.SampleLoader { get }
  associatedtype Subject
  func subject(from: Self.Sample) async throws -> Self.Subject
  var name: String { get }
  func aggregateMetrics(using: inout MetricsAggregator)
  func run(info: [String : String]) async throws -> EvaluationResult
  static func computeSiriMetrics(into: inout MetricsAggregator)
}
extension Evaluation {
  public func subject(from: Self.Sample) async throws -> Self.Subject { throw _unavailable() }
  public var name: String { "" }
  public func aggregateMetrics(using: inout MetricsAggregator) {  }
  public func run(info: [String : String]) async throws -> EvaluationResult { throw _unavailable() }
  public static func computeSiriMetrics(into: inout MetricsAggregator) {  }
}
public protocol EvaluationSubject {
  associatedtype Value
  var transcript: StructuredTranscript? { get }
  var value: Self.Value { get }
}
extension EvaluationSubject {
  public var transcript: StructuredTranscript? { nil }
}
public struct ModelSubject: @unchecked Sendable {
  public var transcript: StructuredTranscript? = nil
  init() {}
}
public struct StructuredTranscript: @unchecked Sendable {
  public var instructionText: String = ""
  public var prompts: [String] = []
  init() {}
}
public enum StructuredValue: Sendable, Codable {
  case string(String)
  case int(Int)
  case double(Double)
  case bool(Bool)
  case null
  case array([StructuredValue])
  case dictionary([String : StructuredValue])
  public var value: Any { () }
}
public protocol EvaluatorProtocol {
  associatedtype Input
  associatedtype Subject
  func metrics(subject: Self.Subject, input: Self.Input) async throws -> [Metric]
}
extension EvaluatorProtocol {
  public func metrics(subject: Self.Subject, input: Self.Input) async throws -> [Metric] { throw _unavailable() }
}
public struct EvaluatorsBuilder: @unchecked Sendable {
  init() {}
}
public struct EvaluationTrait: @unchecked Sendable {
  init() {}
}
public struct EvaluationContext: @unchecked Sendable {
  private var _which = ""
  private var _result: EvaluationResult?; public var result: EvaluationResult { get { _result ?? EvaluationResult() } set { _result = newValue } }
  public static var current: EvaluationContext { var it = EvaluationContext(); it._which = "current"; return it }
  init() {}
}
public struct EvaluationResult: @unchecked Sendable {
  public var evaluationInfo: [String : String] = [:]
  public var evaluationID: String = ""
  public var resultID: UUID = UUID()
  public var reportMetadata: [String : any Sendable] = [:]
  private var _errors: EvaluationRunErrors?; public var errors: EvaluationRunErrors { get { _errors ?? EvaluationRunErrors() } set { _errors = newValue } }
  public var startTime: Date = Date(timeIntervalSince1970: 0)
  public var endTime: Date = Date(timeIntervalSince1970: 0)
  public var duration: TimeInterval = 0
  public var groupedSummary: String = ""
  public init(jsonData: Data) throws {  }
  init() {}
  public func aggregateValue(_ a: AggregationOperation) -> Double { 0 }
  public func saveJSON(to: URL, includeReportMetadata: Bool, includeTranscripts: Bool) throws -> URL { throw _unavailable() }
  public func jsonData(includeReportMetadata: Bool, includeTranscripts: Bool, jsonOptions: JSONSerialization.WritingOptions) throws -> Data { throw _unavailable() }
  public static func loadJSON(from: URL) throws -> EvaluationResult { throw _unavailable() }
  public static func loadJSONLines(from: URL) async throws -> [EvaluationResult] { throw _unavailable() }
}
extension EvaluationResult { public enum DataFrameKind: Sendable {
  case detailed
  case summary
} }
public enum EvaluationError: Swift.Error, Sendable, LocalizedError {
  case duplicateMetricName(name: String)
  case missingTranscript(evaluatorType: String)
}
public enum EvaluatorError: Swift.Error, Sendable, LocalizedError {
  case failed(evaluator: (any EvaluatorProtocol)?, evaluatorType: String, reason: String)
}
public enum SubjectInferenceError: Swift.Error, Sendable, Codable, LocalizedError {
  case failed(reason: String)
}
public enum EvaluationResultsError: Swift.Error, Sendable, LocalizedError {
  case emptyJSONFile
  case fileNotFound(URL)
  case invalidJSONFormat
}
public struct ModelSample: @unchecked Sendable, Codable {
  public var promptDescription: String = ""
  public var instructionsDescription: String? = nil
  private var _input: ModelSampleInput?; public var input: ModelSampleInput { get { _input ?? ModelSampleInput() } set { _input = newValue } }
  public var expectations: TrajectoryExpectation? = nil
  init() {}
}
public struct ModelSampleInput: @unchecked Sendable, Codable {
  public var instructionsDescription: String? = nil
  public var promptDescription: String = ""
  init() {}
}
public struct ModelSampleOutput: @unchecked Sendable, Codable {
  init() {}
}
public protocol ModelSampleProtocol {
  associatedtype Expectation
  var input: ModelSampleInput { get }
}
public protocol SampleProtocol {
  associatedtype ExpectedValue
  associatedtype Input
  var expected: Self.ExpectedValue? { get }
  var input: Self.Input { get }
}
extension SampleProtocol {
  public var expected: Self.ExpectedValue? { nil }
}
public protocol Loader {
  associatedtype Sample
  var stream: any AsyncSequence<Self.Sample, any Error> { get }
}
public struct ArrayLoader: @unchecked Sendable {
  init() {}
}
public struct JSONLoader: @unchecked Sendable {
  public init(url: URL, decoder: JSONDecoder) {  }
  init() {}
}
public struct StreamLoader: @unchecked Sendable {
  init() {}
}
open class SampleGenerator: NSObject, @unchecked Sendable {
}
extension SampleGenerator { public enum SamplingStrategy: Sendable {
  case random(retries: Int)
  case slidingWindow
} }
public struct Metric: @unchecked Sendable {
  private var _which = ""
  public static var toolsAllPass: Metric { var it = Metric(); it._which = "toolsAllPass"; return it }
  public static var toolsPercentagePass: Metric { var it = Metric(); it._which = "toolsPercentagePass"; return it }
  public static var intentsPass: Metric { var it = Metric(); it._which = "intentsPass"; return it }
  public static var foundEntitiesPass: Metric { var it = Metric(); it._which = "foundEntitiesPass"; return it }
  public static var onScreenEntitiesPass: Metric { var it = Metric(); it._which = "onScreenEntitiesPass"; return it }
  public static var siriResponsePass: Metric { var it = Metric(); it._which = "siriResponsePass"; return it }
  public static var skillsLoadedPass: Metric { var it = Metric(); it._which = "skillsLoadedPass"; return it }
  public var name: String = ""
  public var value: Metric.Value = .failing
  public var doubleValue: Double? = nil
  public var rationale: String? = nil
  public var metricDescription: String? = nil
  public static var foundEntitiesAllPass: Metric { var it = Metric(); it._which = "foundEntitiesAllPass"; return it }
  public static var foundEntitiesPercentagePass: Metric { var it = Metric(); it._which = "foundEntitiesPercentagePass"; return it }
  public static var intentsAllPass: Metric { var it = Metric(); it._which = "intentsAllPass"; return it }
  public static var intentsPercentagePass: Metric { var it = Metric(); it._which = "intentsPercentagePass"; return it }
  public static var onScreenEntitiesAllPass: Metric { var it = Metric(); it._which = "onScreenEntitiesAllPass"; return it }
  public static var onScreenEntitiesPercentagePass: Metric { var it = Metric(); it._which = "onScreenEntitiesPercentagePass"; return it }
  public static var siriResponseAllPass: Metric { var it = Metric(); it._which = "siriResponseAllPass"; return it }
  public static var siriResponsePercentagePass: Metric { var it = Metric(); it._which = "siriResponsePercentagePass"; return it }
  public static var skillsLoadedAllPass: Metric { var it = Metric(); it._which = "skillsLoadedAllPass"; return it }
  public init(_ a: String, description: String? = nil) {  }
  init() {}
  public func passing(rationale: String? = nil) -> Metric { Metric() }
  public func failing(rationale: String? = nil) -> Metric { Metric() }
  public func scoring(_ a: Double, rationale: String? = nil) -> Metric { Metric() }
  public func ignore(rationale: String? = nil) -> Metric { Metric() }
}
extension Metric { public enum Value: Sendable {
  case failing
  case ignore
  case passing
  case scoring(Double)
} }
public struct Evaluator: @unchecked Sendable {
  init() {}
}
public struct MetricsAggregator: @unchecked Sendable {
  init() {}
  public func computeMean(of: Metric) {  }
  public func computeMedian(of: Metric) {  }
  public func computeMode(of: Metric) {  }
  public func computeMinimum(of: Metric) {  }
  public func computeMaximum(of: Metric) {  }
  public func computeStandardDeviation(of: Metric) {  }
  public func computeVariance(of: Metric) {  }
  public func custom(of: Metric, label: String, _ c: @escaping ([Double]) -> Double) {  }
  public func group(_ a: String, _ b: @escaping (inout MetricsAggregator.Group) -> Void) {  }
}
extension MetricsAggregator { public struct Group: @unchecked Sendable {
  public var name: String = ""
  init() {}
  public func computeMean(of: Metric) {  }
  public func computeMedian(of: Metric) {  }
  public func computeMode(of: Metric) {  }
  public func computeMinimum(of: Metric) {  }
  public func computeMaximum(of: Metric) {  }
  public func computeStandardDeviation(of: Metric) {  }
  public func computeVariance(of: Metric) {  }
  public func custom(of: Metric, label: String, _ c: @escaping ([Double]) -> Double) {  }
} }
public struct AggregateMetric: @unchecked Sendable, Codable {
  public var group: String? = nil
  public var label: String = ""
  private var _operation: AggregationOperation?; public var operation: AggregationOperation { get { _operation ?? _missing() } set { _operation = newValue } }
  public var sourceMetric: String? = nil
  public var value: Double = 0
  init() {}
}
public enum AggregationOperation: Sendable, Codable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  case custom(label: String)
  case maximum(of: Metric)
  case mean(of: Metric)
  case median(of: Metric)
  case minimum(of: Metric)
  case mode(of: Metric)
  case standardDeviation(of: Metric)
  case variance(of: Metric)
  public var label: String { "" }
}
public struct EvaluationRunErrors: @unchecked Sendable, Codable {
  private var _which = ""
  public var hasFailures: Bool = false
  public static var clean: EvaluationRunErrors { var it = EvaluationRunErrors(); it._which = "clean"; return it }
  public var inferenceFailureCount: Int = 0
  public var evaluatorFailureCount: Int = 0
  public var failingEvaluatorTypes: Set<String> = []
  public var anyInferenceProduced: Bool = false
  public var metricsNotFound: [String] = []
  init() {}
}
public struct ResultColumn: @unchecked Sendable {
  public var name: String = ""
  init() {}
}
public struct ModelJudgeEvaluator: @unchecked Sendable {
  public static var defaultInstructions: String { "" }
  public var dimensions: [ScoreDimension] = []
  public var scoringMode: ScoringMode = .continuous
  init() {}
}
public enum ScoringMode: Sendable {
  case continuous
  case discrete
}
public enum ModelJudgeError: Swift.Error, Sendable, LocalizedError {
  case invalidResponse(String)
  case invalidScore(dimension: String, value: String)
  case jsonDecodingFailed(response: String, underlying: any Error)
  case missingDimension(String, response: String)
  case noScaleValues(dimension: String)
}
public struct ModelJudgePrompt: @unchecked Sendable {
  public static var defaultInstructions: String { "" }
  public var instructions: String = ""
  init() {}
}
public struct ScoreDimension: @unchecked Sendable {
  public var name: String = ""
  private var _metric: Metric?; public var metric: Metric { get { _metric ?? Metric() } set { _metric = newValue } }
  private var _scale: ScoringScale?; public var scale: ScoringScale { get { _scale ?? ScoringScale() } set { _scale = newValue } }
  public var description: String? = nil
  public init(_ a: String, description: String? = nil, scale: ScoringScale) { self.description = description; self.scale = scale }
  init() {}
}
public struct ScoringScale: @unchecked Sendable {
  public var options: [ScaleOption] = []
  public init(options: [ScaleOption]) { self.options = options }
  init() {}
  public static func passFail(passDescription: String, failDescription: String) -> ScoringScale { ScoringScale() }
  public static func numeric(_ a: [Double : String]) -> ScoringScale { ScoringScale() }
  public static func custom<Level>(_ a: Level.Type) -> ScoringScale { ScoringScale() }
}
public struct ScaleOption: @unchecked Sendable {
  public var guideDescription: String = ""
  public var label: String = ""
  public var value: Double = 0
  public init(label: String, guideDescription: String, value: Double) { self.label = label; self.guideDescription = guideDescription; self.value = value }
  init() {}
}
public protocol ScoreLevel {
  var guideDescription: String { get }
  var label: String { get }
  var value: Double { get }
}
extension ScoreLevel {
  public var guideDescription: String { "" }
  public var label: String { "" }
  public var value: Double { 0 }
}
public struct ToolCallEvaluator: @unchecked Sendable {
  private var _allPass: Metric?; public var allPass: Metric { get { _allPass ?? Metric() } set { _allPass = newValue } }
  private var _percentagePass: Metric?; public var percentagePass: Metric { get { _percentagePass ?? Metric() } set { _percentagePass = newValue } }
  public init(allPass: Metric, percentagePass: Metric) { self.allPass = allPass; self.percentagePass = percentagePass }
  init() {}
}
public struct TrajectoryExpectation: @unchecked Sendable, Codable {
  public var ordered: [ToolExpectation] = []
  public var unordered: [ToolExpectation] = []
  public var disallowed: [ToolExpectation] = []
  public var allowsAdditionalCalls: Bool = false
  public init(expected: String, arguments: [ArgumentMatcher]) {  }
  public init(ordered: [ToolExpectation], unordered: [ToolExpectation], allowsAdditionalToolCalls: Bool) { self.ordered = ordered; self.unordered = unordered }
  public init(ordered: [ToolExpectation], unordered: [ToolExpectation], disallowed: [ToolExpectation]) { self.ordered = ordered; self.unordered = unordered; self.disallowed = disallowed }
  public init(unordered: [ToolExpectation]) { self.unordered = unordered }
  init() {}
}
public struct ToolExpectation: Codable, @unchecked Sendable {
  public var name: String = ""
  public var arguments: [ArgumentMatcher] = []
  public var isAnyOrderGroup: Bool = false
  public init(_ a: String, arguments: [ArgumentMatcher]) { self.arguments = arguments }
  init() {}
  public static func anyOrder(_ a: [ToolExpectation]) -> ToolExpectation { ToolExpectation() }
}
public enum ArgumentMatcher: Sendable, Codable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  case exact(argumentName: String, value: ArgumentValue)
  case keyOnly(argumentName: String)
  case oneOf(argumentName: String, allowedValues: [ArgumentValue])
  case range(argumentName: String, minimum: Double?, maximum: Double?)
  case pattern(argumentName: String, regex: String)
  case contains(argumentName: String, substring: String)
  case hasPrefix(argumentName: String, prefix: String)
  case hasSuffix(argumentName: String, suffix: String)
  case naturalLanguage(argumentName: String, criteria: String)
}
public enum ArgumentValue: Sendable, Codable {
  case string(String)
  case int(Int)
  case double(Double)
  case bool(Bool)
  public var structuredValue: StructuredValue { .null }
}
extension ArgumentMatcher { public enum PartiallyGenerated: Sendable {
} }
extension ToolExpectation { public enum PartiallyGenerated: Sendable {
} }
