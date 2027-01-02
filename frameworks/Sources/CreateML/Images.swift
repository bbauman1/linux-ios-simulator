import CoreGraphics
import CoreImage
import CoreML
import Foundation
import TabularData
import Vision

/// Learns to tell pictures apart: logistic regression on what Vision's picture print says about shapes and colors.
/// Apple starts from a large trained network, which isn't public, so its classifiers are far better with real photos.
public struct MLImageClassifier: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  private var trained: Trained
  public var model: MLModel { get { trained.model } set { trained.model = newValue } }
  public let modelParameters: ModelParameters, trainingMetrics: MLClassifierMetrics, validationMetrics: MLClassifierMetrics

  public enum DataSource: Sendable {
    /// A folder for each label, or files named like `cat.1.jpg`
    case labeledDirectories(at: URL), labeledFiles(at: URL), filesByLabel([String: [URL]])
    private static func pictures(_ folder: URL) throws -> [URL] {
      guard let all = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: .skipsHiddenFiles) else { throw MLCreateError.io(reason: "There is no folder at \(folder.path)") }; return all.sorted { $0.path < $1.path }
    }
    private static func isPicture(_ url: URL) -> Bool { ["png", "jpg", "jpeg", "heic", "heif", "gif", "bmp", "tif", "tiff", "webp"].contains(url.pathExtension.lowercased()) }
    public func labeledImages() throws -> [String: [URL]] { try labeled(Self.isPicture) }
    func labeled(_ isRight: (URL) -> Bool) throws -> [String: [URL]] {
      switch self {
      case .filesByLabel(let all): return all
      case .labeledFiles(let url): return Dictionary(grouping: try Self.pictures(url).filter(isRight)) { String($0.lastPathComponent.prefix { $0 != "." }) }
      case .labeledDirectories(let url): return try Dictionary(uniqueKeysWithValues: Self.pictures(url).filter(\.hasDirectoryPath).map { ($0.lastPathComponent, try Self.pictures($0).filter(isRight)) }).filter { !$0.value.isEmpty }
      }
    }
    public func stratifiedSplit(proportions: [Double], seed: Int = timestampSeed()) throws -> [[String: [URL]]] { var luck = Luck(seed); return try stratifiedSplit(proportions: proportions, generator: &luck) }
    public func stratifiedSplit<RNG: RandomNumberGenerator>(proportions: [Double], generator: inout RNG) throws -> [[String: [URL]]] {
      var out = [[String: [URL]]](repeating: [:], count: proportions.count); let total = proportions.reduce(0, +)
      for (label, files) in try labeledImages().sorted(by: { $0.key < $1.key }) {
        let mixed = files.shuffled(using: &generator); var from = 0, sum = 0.0
        for (i, part) in proportions.enumerated() { sum += part / total; let to = i == proportions.count - 1 ? mixed.count : Int((sum * Double(mixed.count)).rounded()); if to > from { out[i][label] = Array(mixed[from..<to]) }; from = max(from, to) }
      }
      return out
    }
  }
  public struct CustomFeatureExtractor: CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public var modelPath: URL, outputName: String?
    public init(modelPath: URL, outputName: String? = nil) { self.modelPath = modelPath; self.outputName = outputName }
    public var description: String { modelPath.lastPathComponent + (outputName.map { " (\($0))" } ?? "") }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
  public enum FeatureExtractorType: CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    case scenePrint(revision: Int?), custom(CustomFeatureExtractor)
    public var description: String { switch self { case .scenePrint(let revision): "Image Feature Print" + (revision.map { " V\($0)" } ?? ""); case .custom(let own): "\(own)" } }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }
  public struct ImageAugmentationOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let crop = Self(rawValue: 1 << 0), rotation = Self(rawValue: 1 << 1), blur = Self(rawValue: 1 << 2), exposure = Self(rawValue: 1 << 3), noise = Self(rawValue: 1 << 4), flip = Self(rawValue: 1 << 5)
  }
  public struct ModelParameters: CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public enum ClassifierType: Sendable { case logisticRegressor, multilayerPerceptron(layerSizes: [Int]) }
    public enum ModelAlgorithmType: Sendable { case transferLearning(featureExtractor: FeatureExtractorType, classifier: ClassifierType) }
    public enum ValidationData: Sendable { case split(strategy: MLSplitStrategy), dataSource(DataSource), dictionary([String: [URL]]), none }
    public var validation: ValidationData, maxIterations: Int, augmentationOptions: ImageAugmentationOptions, algorithm: ModelAlgorithmType
    public var featureExtractor: FeatureExtractorType {
      get { switch algorithm { case .transferLearning(let extractor, _): extractor } }
      set { switch algorithm { case .transferLearning(_, let classifier): algorithm = .transferLearning(featureExtractor: newValue, classifier: classifier) } }
    }
    public var validationData: [String: [URL]]? {
      get { switch validation { case .dictionary(let all): all; case .dataSource(let source): try? source.labeledImages(); case .none: [:]; case .split: nil } }
      set { validation = newValue.map { $0.isEmpty ? .none : .dictionary($0) } ?? .split(strategy: .automatic) }
    }
    public init(validation: ValidationData = .split(strategy: .automatic), maxIterations: Int = 25, augmentation: ImageAugmentationOptions, algorithm: ModelAlgorithmType = .transferLearning(featureExtractor: .scenePrint(revision: nil), classifier: .logisticRegressor)) { self.validation = validation; self.maxIterations = maxIterations; augmentationOptions = augmentation; self.algorithm = algorithm }
    public init(featureExtractor: FeatureExtractorType = .scenePrint(revision: 1), validation: ValidationData = .split(strategy: .automatic), maxIterations: Int = 25, augmentationOptions: ImageAugmentationOptions = []) { self.init(validation: validation, maxIterations: maxIterations, augmentation: augmentationOptions, algorithm: .transferLearning(featureExtractor: featureExtractor, classifier: .logisticRegressor)) }
    public init(featureExtractor: FeatureExtractorType = .scenePrint(revision: 1), validationData: DataSource, maxIterations: Int = 25, augmentationOptions: ImageAugmentationOptions = []) { self.init(featureExtractor: featureExtractor, validation: .dataSource(validationData), maxIterations: maxIterations, augmentationOptions: augmentationOptions) }
    public init(featureExtractor: FeatureExtractorType = .scenePrint(revision: 1), validationData: [String: [URL]]?, maxIterations: Int = 25, augmentationOptions: ImageAugmentationOptions = []) { self.init(featureExtractor: featureExtractor, maxIterations: maxIterations, augmentationOptions: augmentationOptions); self.validationData = validationData }
    public var description: String { "maxIterations: \(maxIterations)\nfeatureExtractor: \(featureExtractor)" }
    public var debugDescription: String { description }
    public var playgroundDescription: Any { description }
  }

  // MARK: Training
  private static func print(_ image: CIImage) throws -> [Double] {
    let request = VNGenerateImageFeaturePrintRequest(); try VNImageRequestHandler(ciImage: image).perform([request])
    guard let found = request.results?.first else { throw MLCreateError.generic(reason: "Vision can't read a picture") }; return found.data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)).map(Double.init) }
  }
  private static func open(_ url: URL) throws -> CIImage { guard let image = CIImage(contentsOf: url, options: [.applyOrientationProperty: true]) else { throw MLCreateError.io(reason: "Can't read the picture \(url.path)") }; return image }
  private static func variants(_ image: CIImage, _ how: ImageAugmentationOptions) -> [CIImage] {
    let size = image.extent; var all = [image]
    if how.contains(.flip) { all.append(image.transformed(by: CGAffineTransform(scaleX: -1, y: 1))) }
    if how.contains(.crop) { all.append(image.cropped(to: size.insetBy(dx: size.width * 0.1, dy: size.height * 0.1))) }
    if how.contains(.rotation) { for angle in [-0.17, 0.17] { all.append(image.clampedToExtent().transformed(by: CGAffineTransform(translationX: size.midX, y: size.midY).rotated(by: angle).translatedBy(x: -size.midX, y: -size.midY)).cropped(to: size)) } }
    if how.contains(.exposure) { for stops in [-0.7, 0.7] { all.append(image.applyingFilter("CIExposureAdjust", parameters: ["inputEV": stops])) } }
    if how.contains(.blur) { all.append(image.clampedToExtent().applyingGaussianBlur(sigma: size.width / 100).cropped(to: size)) }
    return all
  }
  private init(_ source: DataSource, _ parameters: ModelParameters, _ coach: Coach) throws {
    if case .custom(let own) = parameters.featureExtractor { throw MLCreateError.generic(reason: "Learning from the features of \(own) doesn't work on Linux yet") }
    var learning = flat(try source.labeledImages()), check: [(URL, String)] = []; let names = Set(learning.map(\.1)).sorted(); guard names.count > 1 else { throw MLCreateError.generic(reason: "An image classifier needs pictures of at least two labels") }
    switch parameters.validation {
    case .none: break
    case .dataSource(let other): check = flat(try other.labeledImages())
    case .dictionary(let other): check = flat(other)
    case .split(let how):
      let (ratio, seed) = how.resolve(count: learning.count), count = Int((Double(learning.count) * ratio).rounded()); var luck = Luck(seed); let mixed = learning.shuffled(using: &luck)
      if count > 0, Set(mixed.dropFirst(count).map(\.1)).count == names.count { check = Array(mixed.prefix(count)); learning = Array(mixed.dropFirst(count)) }
    }
    let number = Dictionary(uniqueKeysWithValues: zip(names, 0...)); var rows: [[Double]] = [], y: [Int] = []; coach.enter(.extractingFeatures, of: learning.count)
    for (url, label) in learning { try coach.check(); for image in Self.variants(try Self.open(url), parameters.augmentationOptions) { rows.append(try Self.print(image)); y.append(number[label]!) } }
    coach.enter(.training, of: parameters.maxIterations); let width = rows[0].count; var x = Sparse(width: width); for row in rows { x.append(row.enumerated().map { ($0, $1) }) }
    let found = try climb(x, y, labels: names.count, l1: 0, l2: 0.01, rounds: max(parameters.maxIterations, 1) * 20, coach) { round, loss in if round % 20 == 0 { coach.report(round / 20, parameters.maxIterations, [.loss: loss]) } }
    var weights = found.weights, offsets = found.offsets; if names.count > 2 { let first = weights.removeFirst(), start = offsets.removeFirst(); weights = weights.map { zip($0, first).map { $0 - $1 } }; offsets = offsets.map { $0 - start } }
    let learned = Learned.logistic(weights: weights, offsets: offsets, .texts(names)), input = Port(name: "image", kind: .picture(299)), middle = Port(name: "sceneprint", kind: .numbers(width)), outputs = [Port(name: "classLabel", kind: .text), Port(name: "classLabelProbs", kind: .textScores)]
    let look = modelFile(inputs: [input], outputs: [middle], metadata: MLModelMetadata(author: "tapsim", shortDescription: ""), field: 2002) { m in m.message(20) { $0.int(1, 1) } }
    let last = modelFile(inputs: [middle], outputs: outputs, predicted: "classLabel", scores: "classLabelProbs", field: learned.field, learned.write)
    let file = modelFile(inputs: [input], outputs: outputs, predicted: "classLabel", scores: "classLabelProbs", field: 200) { m in m.message(1) { $0.data(1, look); $0.data(1, last) } }
    coach.enter(.evaluating); if let folder = coach.parameters?.sessionDirectory { coach.save(parameters.maxIterations, file, [:], folder) }
    trained = try Trained(Data(file)); modelParameters = parameters
    func best(_ row: [Double]) -> String { let sums = [0] + zip(weights, offsets).map { w, b in zip(w, row).reduce(b) { $0 + $1.0 * $1.1 } }; return names[sums.indices.max { sums[$0] < sums[$1] }!] }
    trainingMetrics = MLClassifierMetrics(y.map { names[$0] }, rows.map(best)); validationMetrics = MLClassifierMetrics(check.map(\.1), try check.map { best(try Self.print(Self.open($0.0))) })
  }
  public init(trainingData: DataSource, parameters: ModelParameters = ModelParameters(featureExtractor: .scenePrint(revision: 1))) throws { try self.init(trainingData, parameters, Coach()) }
  public init(trainingData: [String: [URL]], parameters: ModelParameters = ModelParameters(featureExtractor: .scenePrint(revision: 1))) throws { try self.init(.filesByLabel(trainingData), parameters, Coach()) }
  public init(checkpoint: MLCheckpoint) throws { trained = try Trained(checkpoint); modelParameters = ModelParameters(validation: .none); trainingMetrics = MLClassifierMetrics(); validationMetrics = MLClassifierMetrics() }
  public static var _defaultSessionParameters: MLTrainingSessionParameters { MLTrainingSessionParameters() }
  public static func makeTrainingSession(trainingData: DataSource, parameters: ModelParameters = ModelParameters(featureExtractor: .scenePrint(revision: 1)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(sessionParameters) { try Self(trainingData, parameters, $0) } }
  public static func train(trainingData: DataSource, parameters: ModelParameters = ModelParameters(featureExtractor: .scenePrint(revision: 1)), sessionParameters: MLTrainingSessionParameters = _defaultSessionParameters) throws -> MLJob<Self> { try resume(makeTrainingSession(trainingData: trainingData, parameters: parameters, sessionParameters: sessionParameters)) }
  public static func resume(_ session: MLTrainingSession<Self>) throws -> MLJob<Self> { try session.job { try Self(checkpoint: $0) } }
  public static func restoreTrainingSession(sessionParameters: MLTrainingSessionParameters) throws -> MLTrainingSession<Self> { try MLTrainingSession(restoring: sessionParameters) }

  // MARK: Using it
  public func prediction(from image: CGImage) throws -> String {
    let value = try MLFeatureValue(cgImage: image, pixelsWide: 299, pixelsHigh: 299, pixelFormatType: kCVPixelFormatType_32BGRA)
    return try model.prediction(from: MLDictionaryFeatureProvider(dictionary: ["image": value])).featureValue(for: "classLabel")?.stringValue ?? ""
  }
  public func prediction(from image: URL) throws -> String { let picture = try Self.open(image); guard let drawn = CIContext().createCGImage(picture, from: picture.extent) else { throw MLCreateError.io(reason: "Can't read the picture \(image.path)") }; return try prediction(from: drawn) }
  public func predictions(from images: [URL]) throws -> [String] { try images.map { try prediction(from: $0) } }
  public func evaluation(on labeledImages: DataSource) -> MLClassifierMetrics { do { let all = flat(try labeledImages.labeledImages()); return MLClassifierMetrics(all.map(\.1), try predictions(from: all.map(\.0))) } catch { return MLClassifierMetrics(error: error) } }
  public func evaluation(on labeledImages: [String: [URL]]) -> MLClassifierMetrics { evaluation(on: .filesByLabel(labeledImages)) }
  public func write(to fileURL: URL, metadata: MLModelMetadata? = nil) throws { try trained.write(fileURL, metadata) }
  public func write(toFile path: String, metadata: MLModelMetadata? = nil) throws { try write(to: URL(fileURLWithPath: path), metadata: metadata) }
  public var description: String { "MLImageClassifier\n\nParameters\n\(modelParameters)\n\nPerformance on Training Data\n\(trainingMetrics)\n\nPerformance on Validation Data\n\(validationMetrics)" }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
}
private func flat(_ all: [String: [URL]]) -> [(URL, String)] { all.sorted { $0.key < $1.key }.flatMap { label, urls in urls.map { ($0, label) } } }
