import CoreML
import Foundation
import NaturalLanguage
import TabularData

/// Learns which label goes with which words, by logistic regression on words and pairs of words. The embeddings that Apple offers
/// for transfer learning don't exist here, so those choices learn from words too.
public struct MLTextClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics

  public enum DataSource: @unchecked Sendable {
    /// A folder for each label, with a text file for each example
    case labeledDirectories(at: URL)
    public func labeledTexts() throws -> [String: [String]] {
      guard case .labeledDirectories(let url) = self else { return [:] }; let files = FileManager.default; var all: [String: [String]] = [:]
      guard let folders = try? files.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: .skipsHiddenFiles) else { throw MLCreateError.io(reason: "There is no folder at \(url.path)") }
      for folder in folders where folder.hasDirectoryPath { let texts = try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles).sorted { $0.path < $1.path }.compactMap { try? String(contentsOf: $0, encoding: .utf8) }; if !texts.isEmpty { all[folder.lastPathComponent] = texts } }
      return all
    }
    public func stratifiedSplit(proportions: [Double], seed: Int = timestampSeed(), labelColumn: String, textColumn: String) throws -> MLDataTable { let (texts, labels) = flat(try labeledTexts()); return try MLDataTable(namedColumns: [textColumn: MLUntypedColumn(texts), labelColumn: MLUntypedColumn(labels)]).stratifiedSplit(proportions: proportions, on: labelColumn, seed: seed) }
  }
  public enum FeatureExtractorType: CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    case customEmbedding(URL), staticEmbedding, bertEmbedding, elmoEmbedding, dynamicEmbedding
    public var description: String { switch self { case .customEmbedding(let url): "Custom Embedding (\(url.lastPathComponent))"; case .staticEmbedding: "Static Embedding"; case .bertEmbedding: "BERT Embedding"; case .elmoEmbedding: "ELMo Embedding"; case .dynamicEmbedding: "Dynamic Embedding" } }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
  public enum ModelAlgorithmType: CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    case crf(revision: Int?), maxEnt(revision: Int?), transferLearning(FeatureExtractorType, revision: Int?)
    public var description: String { switch self { case .crf: "Conditional Random Field"; case .maxEnt: "Maximum Entropy"; case .transferLearning(let from, _): "Transfer Learning, \(from)" } }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), table(MLDataTable, textColumn: String, labelColumn: String), dataFrame(DataFrame, textColumn: String, labelColumn: String), dataSource(DataSource), dictionary([String: [String]]), none }
    public var validation: ValidationData, algorithm: ModelAlgorithmType, language: NLLanguage?, maxIterations: Int?
    public var textColumnValidationData: String?, labelColumnValidationData: String?
    public var validationData: MLDataTable? {
      get { if case .table(let table, _, _) = validation { table } else { nil } }
      set { validation = newValue.map { .table($0, textColumn: textColumnValidationData ?? "text", labelColumn: labelColumnValidationData ?? "label") } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData = .split(strategy: .automatic), algorithm: ModelAlgorithmType = .maxEnt(revision: 1), language: NLLanguage? = nil) { self.validation = validation; self.algorithm = algorithm; self.language = language }
    public init(validationData: DataSource, algorithm: ModelAlgorithmType = .maxEnt(revision: 1), language: NLLanguage? = nil) { self.init(validation: .dataSource(validationData), algorithm: algorithm, language: language) }
    public init(validationData: MLDataTable? = nil, algorithm: ModelAlgorithmType = .maxEnt(revision: 1), language: NLLanguage? = nil, textColumnValidationData: String? = nil, labelColumnValidationData: String? = nil) {
      self.init(validation: .none, algorithm: algorithm, language: language); self.textColumnValidationData = textColumnValidationData; self.labelColumnValidationData = labelColumnValidationData; self.validationData = validationData
    }
    public var description: String { "algorithm: \(algorithm)\nlanguage: \(language?.rawValue ?? "nil")" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }

  private init(_ texts: [String], _ labels: [String], _ parameters: ModelParameters) throws {
    var texts = texts, labels = labels, checkTexts: [String] = [], checkLabels: [String] = []
    switch parameters.validation {
    case .none: break
    case .split(let how):
      let (ratio, seed) = how.resolve(count: texts.count), count = Int((Double(texts.count) * ratio).rounded())
      if count > 0, count < texts.count { var luck = Luck(seed); let mixed = texts.indices.shuffled(using: &luck), check = mixed.prefix(count), rest = mixed.dropFirst(count); if Set(rest.map { labels[$0] }).count == Set(labels).count { (checkTexts, checkLabels, texts, labels) = (check.map { texts[$0] }, check.map { labels[$0] }, rest.map { texts[$0] }, rest.map { labels[$0] }) } }
    case .table(let table, let text, let label): (checkTexts, checkLabels) = try Self.read(table.frame, text, label)
    case .dataFrame(let frame, let text, let label): (checkTexts, checkLabels) = try Self.read(frame, text, label)
    case .dataSource(let source): (checkTexts, checkLabels) = flat(try source.labeledTexts())
    case .dictionary(let all): (checkTexts, checkLabels) = flat(all)
    }
    let names = Set(labels).sorted(); guard names.count > 1 else { throw MLCreateError.generic(reason: "A text classifier needs texts of at least two labels") }
    var places: [String: Int] = [:], order: [String] = [], times: [String: Int] = [:]; let found = texts.map { Set(MLModel._terms(of: $0)) }
    for terms in found { for term in terms { times[term, default: 0] += 1 } }
    for (term, count) in times.sorted(by: { ($1.value, $0.key) < ($0.value, $1.key) }).prefix(200_000) where count > 1 || texts.count < 2000 || !term.contains(" ") { places[term] = order.count; order.append(term) }
    var rows = Sparse(width: order.count); for terms in found { let all = terms.compactMap { places[$0] }.sorted(), each = all.isEmpty ? 0 : 1 / Double(all.count).squareRoot(); rows.append(all.map { ($0, each) }) }
    let number = Dictionary(uniqueKeysWithValues: zip(names, 0...)), learned = try climb(rows, labels.map { number[$0]! }, labels: names.count, l1: 0, l2: 0.05, rounds: parameters.maxIterations ?? 300, Coach())
    var weights: [Float] = names.count == 2 ? [Float](repeating: 0, count: order.count + 1) : []; for (row, offset) in zip(learned.weights, learned.offsets) { weights += row.map(Float.init); weights.append(Float(offset)) }
    let language = parameters.language ?? NLLanguageRecognizer.dominantLanguage(for: texts.prefix(50).joined(separator: "\n"))
    let file = modelFile(inputs: [Port(name: "text", kind: .text)], outputs: [Port(name: "label", kind: .text)], predicted: "label", language: language?.rawValue, field: 2000) { m in
      m.int(1, 1); if let language { m.text(10, language.rawValue) }; m.message(100) { own in own.text(1, "words and weights"); for term in order { own.text(2, term) }; own.floats(3, weights) }; m.message(200) { list in for name in names { list.text(1, name) } }
    }
    trained = try Trained(Data(file)); modelParameters = parameters; let model = trained.model
    func metrics(_ texts: [String], _ labels: [String]) -> MLClassifierMetrics { MLClassifierMetrics(labels, texts.map { model._labels(of: $0)!.max { $0.value < $1.value }!.key }) }
    trainingMetrics = metrics(texts, labels); validationMetrics = metrics(checkTexts, checkLabels)
  }
  private static func read(_ frame: DataFrame, _ text: String, _ label: String) throws -> ([String], [String]) {
    for name in [text, label] where !frame.containsColumn(name) { throw MLCreateError.generic(reason: "The table has no column '\(name)'") }
    let pairs = zip(frame[text], frame[label]).compactMap { a, b in (a as? String).flatMap { a in b.map { (a, "\($0)") } } }; return (pairs.map(\.0), pairs.map(\.1))
  }
  public init(trainingData: DataSource, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { let (texts, labels) = flat(try trainingData.labeledTexts()); try self.init(texts, labels, parameters) }
  public init(trainingData: [String: [String]], parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { let (texts, labels) = flat(trainingData); try self.init(texts, labels, parameters) }
  public init(trainingData: DataFrame, textColumn: String, labelColumn: String, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { let (texts, labels) = try Self.read(trainingData, textColumn, labelColumn); try self.init(texts, labels, parameters) }
  public init(trainingData: MLDataTable, textColumn: String, labelColumn: String, parameters: ModelParameters = ModelParameters(validation: .split(strategy: .automatic))) throws { if let error = trainingData.error { throw error }; try self.init(trainingData: trainingData.frame, textColumn: textColumn, labelColumn: labelColumn, parameters: parameters) }

  public func prediction(from text: String) throws -> String { guard let best = try predictionWithConfidence(from: text).max(by: { $0.value < $1.value }) else { throw MLCreateError.generic(reason: "The model has no labels") }; return best.key }
  public func predictions(from texts: [String]) throws -> [String] { try texts.map(prediction) }
  public func predictionWithConfidence(from text: String) throws -> [String: Double] { guard let all = model._labels(of: text) else { throw MLCreateError.generic(reason: "The model doesn't classify texts") }; return all }
  public func predictionsWithConfidence(from texts: [String]) throws -> [[String: Double]] { try texts.map(predictionWithConfidence) }
  public func predictions(from column: MLDataColumn<String>) throws -> MLDataColumn<String> { MLDataColumn(try column.values.map { try $0.map(prediction) }) }
  private func evaluate(_ body: () throws -> ([String], [String])) -> MLClassifierMetrics { do { let (texts, labels) = try body(); return MLClassifierMetrics(labels, try predictions(from: texts)) } catch { return MLClassifierMetrics(error: error) } }
  public func evaluation(on labeledTexts: DataSource) -> MLClassifierMetrics { evaluate { flat(try labeledTexts.labeledTexts()) } }
  public func evaluation(on labeledTexts: [String: [String]]) -> MLClassifierMetrics { evaluate { flat(labeledTexts) } }
  public func evaluation(on dataFrame: DataFrame, textColumn: String, labelColumn: String) -> MLClassifierMetrics { evaluate { try Self.read(dataFrame, textColumn, labelColumn) } }
  public func evaluation(on table: MLDataTable, textColumn: String, labelColumn: String) -> MLClassifierMetrics { evaluation(on: table.frame, textColumn: textColumn, labelColumn: labelColumn) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLTextClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
}
private func flat(_ all: [String: [String]]) -> ([String], [String]) { let pairs = all.sorted { $0.key < $1.key }.flatMap { label, texts in texts.map { ($0, label) } }; return (pairs.map(\.0), pairs.map(\.1)) }
