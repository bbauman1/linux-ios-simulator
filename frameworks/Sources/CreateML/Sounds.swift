import AVFoundation
import CoreML
import Foundation
import TabularData

/// Learns to tell sounds apart: logistic regression on how loud each range of pitch is and how that changes.
/// Apple starts from a large trained network, which isn't public.
public struct MLSoundClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics
  static let samples = 15_600

  public struct FeatureExtractionParameters: Sendable {
    public var overlapFactor: Double, featureExtractor: ModelParameters.FeatureExtractorType, featureExtractionTimeWindowSize: TimeInterval
    public init(overlapFactor: Double = 0.5, featureExtractor: ModelParameters.FeatureExtractorType = .audioFeaturePrint(type: .sound, revision: 1), featureExtractionTimeWindowSize: TimeInterval? = nil) { self.overlapFactor = overlapFactor; self.featureExtractor = featureExtractor; self.featureExtractionTimeWindowSize = featureExtractionTimeWindowSize ?? 0.975 }
  }
  public enum DataSource: @unchecked Sendable {
    /// A folder for each label, or files named like `bell.1.wav`
    case labeledDirectories(at: URL), labeledFiles(at: URL), filesByLabel([String: [URL]])
    case features(table: MLDataTable, featureColumn: String = "features", labelColumn: String = "label", parameters: FeatureExtractionParameters = FeatureExtractionParameters())
    case featuresDataFrame(DataFrame, featureColumn: String = "features", labelColumn: String = "label", parameters: FeatureExtractionParameters = FeatureExtractionParameters())
    private static func isSound(_ url: URL) -> Bool { ["wav", "aif", "aiff", "aifc", "caf", "mp3", "m4a", "aac", "flac"].contains(url.pathExtension.lowercased()) }
    private var files: MLImageClassifier.DataSource? { switch self { case .labeledDirectories(let url): .labeledDirectories(at: url); case .labeledFiles(let url): .labeledFiles(at: url); case .filesByLabel(let all): .filesByLabel(all); case .features, .featuresDataFrame: nil } }
    public func labeledSounds() throws -> [String: [URL]] { guard let files else { throw MLCreateError.generic(reason: "Features don't name their files") }; return try files.labeled(Self.isSound) }
    public func stratifiedSplit(proportions: [Double], seed: Int = timestampSeed()) throws -> [[String: [URL]]] { try MLImageClassifier.DataSource.filesByLabel(labeledSounds()).stratifiedSplit(proportions: proportions, seed: seed) }
    public func stratifiedSplit<RNG: RandomNumberGenerator>(proportions: [Double], generator: inout RNG) throws -> [[String: [URL]]] { try MLImageClassifier.DataSource.filesByLabel(labeledSounds()).stratifiedSplit(proportions: proportions, generator: &generator) }
    /// The features of every piece of every file, with its label and the number of its file
    func features(_ overlap: Double, _ coach: Coach) throws -> [(row: [Double], label: String, file: Int)] {
      func read(_ frame: DataFrame, _ features: String, _ label: String) throws -> [(row: [Double], label: String, file: Int)] {
        for name in [features, label] where !frame.containsColumn(name) { throw MLCreateError.generic(reason: "The table has no column '\(name)'") }
        return zip(frame[features], frame[label]).enumerated().compactMap { i, pair in pair.0.flatMap(Features.list).flatMap { row in pair.1.map { (row, "\($0)", i) } } }
      }
      switch self {
      case .features(let table, let features, let label, _): return try read(table.frame, features, label)
      case .featuresDataFrame(let frame, let features, let label, _): return try read(frame, features, label)
      default:
        let all = try labeledSounds().sorted { $0.key < $1.key }.flatMap { label, urls in urls.map { (label, $0) } }; coach.enter(.extractingFeatures, of: all.count); var out: [(row: [Double], label: String, file: Int)] = []
        for (i, one) in all.enumerated() { try coach.check(); for piece in try MLSoundClassifier.pieces(one.1, overlap) { out.append((MLModel._soundPrint(piece), one.0, i)) } }; return out
      }
    }
  }
  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
    public enum ValidationData: @unchecked Sendable { case split(strategy: MLSplitStrategy), dataSource(DataSource), dictionary([String: [URL]]), none }
    public enum FeaturePrintType: Sendable { case sound }
    public enum FeatureExtractorType: Sendable { case audioFeaturePrint(type: FeaturePrintType = .sound, revision: Int = 1), vggish(revision: Int = 1) }
    public enum ClassifierType: Sendable { case logisticRegressor, multilayerPerceptron(layerSizes: [Int]) }
    public enum ModelAlgorithmType: Sendable { case transferLearning(featureExtractor: FeatureExtractorType, classifier: ClassifierType) }
    public var validation: ValidationData, maxIterations: Int, overlapFactor: Double, algorithm: ModelAlgorithmType, featureExtractionTimeWindowSize: TimeInterval
    public init(validation: ValidationData = .split(strategy: .automatic), maxIterations: Int = 25, overlapFactor: Double = 0.5, algorithm: ModelAlgorithmType = .transferLearning(featureExtractor: .audioFeaturePrint(type: .sound, revision: 1), classifier: .logisticRegressor), featureExtractionTimeWindowSize: TimeInterval = 0.975) { self.validation = validation; self.maxIterations = maxIterations; self.overlapFactor = overlapFactor; self.algorithm = algorithm; self.featureExtractionTimeWindowSize = featureExtractionTimeWindowSize }
    public var description: String { "maxIterations: \(maxIterations)\noverlapFactor: \(overlapFactor)\nalgorithm: \(algorithm)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }

  /// A file as 16,000 samples a second in one channel, in pieces of a bit less than a second
  static func pieces(_ url: URL, _ overlap: Double) throws -> [[Float]] {
    guard let file = try? AVAudioFile(forReading: url), let all = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else { throw MLCreateError.io(reason: "Can't read the sound \(url.path)") }
    try file.read(into: all); let count = Int(all.frameLength), channels = Int(file.processingFormat.channelCount); guard count > 0, let data = all.floatChannelData else { return [] }
    let mono = (0..<count).map { i in (0..<channels).reduce(Float(0)) { $0 + data[$1][i] } / Float(channels) }, ratio = file.processingFormat.sampleRate / 16_000, wanted = Int(Double(count) / ratio)
    // Each new sample is the mean of those that it stands for, or lies between two
    let x = ratio == 1 ? mono : (0..<wanted).map { i -> Float in
      let from = Double(i) * ratio; if ratio > 1 { let a = Int(from), b = min(max(a + 1, Int(from + ratio)), count); return mono[a..<b].reduce(0, +) / Float(b - a) }
      let a = Int(from), b = min(a + 1, count - 1), t = Float(from - Double(a)); return mono[a] * (1 - t) + mono[b] * t
    }
    guard x.count > samples else { return [x + [Float](repeating: 0, count: samples - x.count)] }
    return stride(from: 0, through: x.count - samples, by: max(1, Int(Double(samples) * (1 - min(max(overlap, 0), 0.95))))).map { Array(x[$0..<$0 + samples]) }
  }
  private init(_ source: DataSource, _ parameters: ModelParameters, _ coach: Coach) throws {
    var learning = try source.features(parameters.overlapFactor, coach), check: [(row: [Double], label: String, file: Int)] = []; let names = Set(learning.map(\.label)).sorted(); guard names.count > 1 else { throw MLCreateError.generic(reason: "A sound classifier needs sounds of at least two labels") }
    switch parameters.validation {
    case .none: break
    case .dataSource(let other): check = try other.features(parameters.overlapFactor, coach)
    case .dictionary(let other): check = try DataSource.filesByLabel(other).features(parameters.overlapFactor, coach)
    case .split(let how):  // whole files
      let files = Set(learning.map(\.file)).sorted(), (ratio, seed) = how.resolve(count: files.count); var luck = Luck(seed); let back = Set(files.shuffled(using: &luck).prefix(Int((Double(files.count) * ratio).rounded()))), rest = learning.filter { !back.contains($0.file) }
      if !back.isEmpty, Set(rest.map(\.label)).count == names.count { check = learning.filter { back.contains($0.file) }; learning = rest }
    }
    coach.enter(.training, of: parameters.maxIterations); let width = learning[0].row.count, number = Dictionary(uniqueKeysWithValues: zip(names, 0...)), labels = Labels.texts(names); guard learning.allSatisfy({ $0.row.count == width }) else { throw MLCreateError.type(reason: "The features have different sizes") }
    let learned = try learnLogistic((0..<width).map { i in learning.map { $0.row[i] } }, learning.map { number[$0.label]! }, labels, l1: 0, l2: 0.1, rounds: parameters.maxIterations, rescaling: true, coach)
    let input = Port(name: "audioSamples", kind: .numbers(Self.samples)), middle = Port(name: "soundprint", kind: .numbers(width)), outputs = [Port(name: "classLabel", kind: .text), Port(name: "classLabelProbs", kind: .textScores)]
    let listen = modelFile(inputs: [input], outputs: [middle], metadata: MLModelMetadata(author: "tapsim", shortDescription: ""), field: 2003) { _ in }, last = modelFile(inputs: [middle], outputs: outputs, predicted: "classLabel", scores: "classLabelProbs", field: learned.field, learned.write)
    let file = modelFile(inputs: [input], outputs: outputs, predicted: "classLabel", scores: "classLabelProbs", field: 200) { m in m.message(1) { $0.data(1, listen); $0.data(1, last) } }
    coach.enter(.evaluating); if let folder = coach.parameters?.sessionDirectory { coach.save(parameters.maxIterations, file, [:], folder) }
    trained = try Trained(Data(file)); modelParameters = parameters; guard case .logistic(let weights, let offsets, _) = learned else { fatalError("Not a classifier") }
    func metrics(_ all: [(row: [Double], label: String, file: Int)]) -> MLClassifierMetrics { MLClassifierMetrics(all.map(\.label), all.map { one in let sums = [0] + zip(weights, offsets).map { w, b in zip(w, one.row).reduce(b) { $0 + $1.0 * $1.1 } }; return names[sums.indices.max { sums[$0] < sums[$1] }!] }) }
    trainingMetrics = metrics(learning); validationMetrics = metrics(check)
  }
  public init(trainingData: DataSource, parameters: ModelParameters = ModelParameters()) throws { try self.init(trainingData, parameters, Coach()) }
  public init(trainingData: [String: [URL]], parameters: ModelParameters = ModelParameters()) throws { try self.init(.filesByLabel(trainingData), parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLClassifierMetrics(); validationMetrics = MLClassifierMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataSource, parameters: ModelParameters = .init(), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(sessionParameters) { try Self(trainingData, parameters, $0) } }
  public static func train(trainingData: DataSource, parameters: ModelParameters = .init(), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> { try resume(makeTrainingSession(trainingData: trainingData, parameters: parameters, sessionParameters: sessionParameters)) }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }
  /// Only the features, for training more than once
  public static func extractFeatures(trainingData: DataSource, parameters: FeatureExtractionParameters = FeatureExtractionParameters(), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<DataSource> {
    MLJob(sessionParameters) { coach in
      let all = try trainingData.features(parameters.overlapFactor, coach); var frame = DataFrame(); frame.append(column: Column(name: "features", contents: all.map(\.row))); frame.append(column: Column(name: "label", contents: all.map(\.label))); return .featuresDataFrame(frame, parameters: parameters)
    }
  }
  /// The label that the pieces of a file agree on most
  public func predictions(from audioFiles: [URL]) throws -> [String] { try predictions(from: audioFiles, overlapFactor: modelParameters.overlapFactor, predictionTimeWindowSize: 0) }
  public func predictions(from audioFiles: [URL], overlapFactor: Double, predictionTimeWindowSize: TimeInterval) throws -> [String] {
    try audioFiles.map { url in
      var sums: [String: Double] = [:]
      for piece in try Self.pieces(url, overlapFactor) { for (label, sure) in try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["audioSamples": MLMultiArray(piece)])).featureValue(for: "classLabelProbs")?.dictionaryValue ?? [:] { sums["\(label)", default: 0] += sure.doubleValue } }
      return sums.max { $0.value < $1.value }?.key ?? ""
    }
  }
  public func evaluation(on testingData: DataSource) -> MLClassifierMetrics { do { let all = try testingData.labeledSounds().sorted { $0.key < $1.key }.flatMap { label, urls in urls.map { ($0, label) } }; return MLClassifierMetrics(all.map(\.1), try predictions(from: all.map(\.0))) } catch { return MLClassifierMetrics(error: error) } }
  public func evaluation(on labeledSounds: [String: [URL]]) -> MLClassifierMetrics { evaluation(on: .filesByLabel(labeledSounds)) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLSoundClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
}
