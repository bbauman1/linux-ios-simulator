// Names of NaturalLanguage that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
import CoreML
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("NaturalLanguage: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("NaturalLanguage: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension NLTagger {
  public static func requestAssets(for a: NLLanguage, tagScheme: NLTagScheme, completionHandler: @escaping (NLTagger.AssetsResult, (any Error)?) -> Void) { _idle(); return completionHandler(.available, _unavailable()) }
  public func setModels(_ a: [NLModel], forTagScheme: NLTagScheme) { _idle() }
  public func models(forTagScheme: NLTagScheme) -> [NLModel] { _idle(); return [] }
  public static func requestAssets(for a: NLLanguage, tagScheme: NLTagScheme) async throws -> NLTagger.AssetsResult { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NLTagger.AssetsResult, any Error>) in requestAssets(for: a, tagScheme: tagScheme, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension NLTagger { public enum AssetsResult: Int, Sendable {
  case available = 0
  case notAvailable = 1
  case error = 2
} }
open class NLContextualEmbedding: NSObject, @unchecked Sendable {
  open var dimension: Int = 0
  open var hasAvailableAssets: Bool = false
  open var languages: [NLLanguage] = []
  open var maximumSequenceLength: Int = 0
  open var modelIdentifier: String = ""
  open var revision: Int = 0
  open var scripts: [NLScript] = []
  public convenience init?(modelIdentifier: String) { self.init(); self.modelIdentifier = modelIdentifier }
  public convenience init?(language: NLLanguage) { self.init() }
  public convenience init?(script: NLScript) { self.init() }
  public static func contextualEmbeddings(forValues: [NLContextualEmbeddingKey : Any]) -> [NLContextualEmbedding] { _idle(); return [] }
  open func requestAssets(completionHandler: @escaping (NLContextualEmbedding.AssetsResult, (any Error)?) -> Void) { _idle(); return completionHandler(.available, _unavailable()) }
  open func load() throws { throw _unavailable() }
  open func unload() { _idle() }
  open func embeddingResult(for a: String, language: NLLanguage? = nil) throws -> NLContextualEmbeddingResult { throw _unavailable() }
  open func requestAssets() async throws -> NLContextualEmbedding.AssetsResult { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NLContextualEmbedding.AssetsResult, any Error>) in requestAssets(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension NLContextualEmbedding { public enum AssetsResult: Int, Sendable {
  case available = 0
  case notAvailable = 1
  case error = 2
} }
open class NLContextualEmbeddingResult: NSObject, @unchecked Sendable {
  private var _language: NLLanguage?; open var language: NLLanguage { get { _language ?? _missing() } set { _language = newValue } }
  open var sequenceLength: Int = 0
  open var string: String = ""
  open func enumerateTokenVectors(in a: Range<String.Index>, using: @escaping ([Double], Range<String.Index>) -> Bool) { _idle() }
  open func tokenVector(at: String.Index) -> ([Double], Range<String.Index>)? { _idle(); return nil }
}
public struct NLContextualEmbeddingKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let languages = NLContextualEmbeddingKey(rawValue: "Languages")
  public static let revision = NLContextualEmbeddingKey(rawValue: "Revision")
  public static let scripts = NLContextualEmbeddingKey(rawValue: "Scripts")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct NLScript: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let arabic = NLScript(rawValue: "Arab")
  public static let armenian = NLScript(rawValue: "Armn")
  public static let bengali = NLScript(rawValue: "Beng")
  public static let canadianAboriginalSyllabics = NLScript(rawValue: "Cans")
  public static let cherokee = NLScript(rawValue: "Cher")
  public static let cyrillic = NLScript(rawValue: "Cyrl")
  public static let devanagari = NLScript(rawValue: "Deva")
  public static let ethiopic = NLScript(rawValue: "Ethi")
  public static let georgian = NLScript(rawValue: "Geor")
  public static let greek = NLScript(rawValue: "Grek")
  public static let gujarati = NLScript(rawValue: "Gujr")
  public static let gurmukhi = NLScript(rawValue: "Guru")
  public static let hebrew = NLScript(rawValue: "Hebr")
  public static let japanese = NLScript(rawValue: "Jpan")
  public static let kannada = NLScript(rawValue: "Knda")
  public static let khmer = NLScript(rawValue: "Khmr")
  public static let korean = NLScript(rawValue: "Kore")
  public static let lao = NLScript(rawValue: "Laoo")
  public static let latin = NLScript(rawValue: "Latn")
  public static let malayalam = NLScript(rawValue: "Mlym")
  public static let mongolian = NLScript(rawValue: "Mong")
  public static let myanmar = NLScript(rawValue: "Mymr")
  public static let oriya = NLScript(rawValue: "Orya")
  public static let simplifiedChinese = NLScript(rawValue: "Hans")
  public static let sinhala = NLScript(rawValue: "Sinh")
  public static let tamil = NLScript(rawValue: "Taml")
  public static let telugu = NLScript(rawValue: "Telu")
  public static let thai = NLScript(rawValue: "Thai")
  public static let tibetan = NLScript(rawValue: "Tibt")
  public static let traditionalChinese = NLScript(rawValue: "Hant")
  public static let undetermined = NLScript(rawValue: "Zyyy")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
/// Runs the text classifiers that Create ML makes on Linux. Files of Apple's Create ML hold numbers in a form that isn't public: Core ML refuses them.
open class NLModel: NSObject, @unchecked Sendable {
  private let model: MLModel
  public let configuration: NLModelConfiguration
  private init(model: MLModel, _ configuration: NLModelConfiguration) { self.model = model; self.configuration = configuration }
  public convenience init(contentsOf url: URL) throws { try self.init(mlModel: MLModel(contentsOf: url)) }
  public convenience init(mlModel: MLModel) throws {
    guard mlModel._labels(of: "") != nil else { throw CocoaError(.fileReadCorruptFile, userInfo: [NSLocalizedDescriptionKey: "The model doesn't classify texts"]) }
    let about = NLModelConfiguration(); about.type = .classifier; about.revision = 1
    if let own = mlModel.modelDescription.metadata[.creatorDefinedKey] as? [String: String], let language = own["language"] { about.language = NLLanguage(rawValue: language) }
    self.init(model: mlModel, about)
  }
  open func predictedLabel(for string: String) -> String? { string.isEmpty ? nil : model._labels(of: string)?.max { $0.value < $1.value }?.key }
  open func predictedLabels(forTokens tokens: [String]) -> [String] { tokens.map { predictedLabel(for: $0) ?? "" } }
  open func predictedLabelHypotheses(for string: String, maximumCount: Int) -> [String: Double] {
    guard !string.isEmpty, let all = model._labels(of: string) else { return [:] }
    return Dictionary(uniqueKeysWithValues: all.sorted { $0.value > $1.value }.prefix(max(maximumCount, 0)).map { ($0.key, $0.value) })
  }
  open func predictedLabelHypotheses(forTokens tokens: [String], maximumCount: Int) -> [[String: Double]] { tokens.map { predictedLabelHypotheses(for: $0, maximumCount: maximumCount) } }
}
open class NLModelConfiguration: NSObject, @unchecked Sendable {
  open var language: NLLanguage? = nil
  open var revision: Int = 0
  open var type: NLModel.ModelType = .sequence
  public static func supportedRevisions(for type: NLModel.ModelType) -> IndexSet { type == .classifier ? IndexSet(integer: 1) : IndexSet() }
  public static func currentRevision(for type: NLModel.ModelType) -> Int { type == .classifier ? 1 : 0 }
}
extension NLModel { public enum ModelType: Int, Sendable {
  case sequence = 1
  case classifier = 0
} }
