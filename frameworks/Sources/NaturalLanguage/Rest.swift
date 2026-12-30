// Names of NaturalLanguage that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("NaturalLanguage: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("NaturalLanguage: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension NLTokenizer {
}
extension NLTokenizer.Attributes {
}
extension NLLanguageRecognizer {
}
extension NLLanguage {
}
extension NLTagger {
  public static func requestAssets(for a: NLLanguage, tagScheme: NLTagScheme, completionHandler: @escaping (NLTagger.AssetsResult, (any Error)?) -> Void) { _idle(); return completionHandler(.available, _unavailable()) }
  public func setOrthography(_ a: NSOrthography, range: Range<String.Index>) { _idle() }
  public func tagHypotheses(at: String.Index, unit: NLTokenUnit, scheme: NLTagScheme, maximumCount: Int) -> ([String : Double], Range<String.Index>) { _missing("tagHypotheses") }
  public func tokenRange(for a: Range<String.Index>, unit: NLTokenUnit) -> Range<String.Index> { _missing("tokenRange") }
  public func setModels(_ a: [NLModel], forTagScheme: NLTagScheme) { _idle() }
  public func models(forTagScheme: NLTagScheme) -> [NLModel] { _idle(); return [] }
  public func setGazetteers(_ a: [NLGazetteer], for b: NLTagScheme) { _idle() }
  public func gazetteers(for a: NLTagScheme) -> [NLGazetteer] { _idle(); return [] }
  public static func requestAssets(for a: NLLanguage, tagScheme: NLTagScheme) async throws -> NLTagger.AssetsResult { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NLTagger.AssetsResult, any Error>) in requestAssets(for: a, tagScheme: tagScheme, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension NLTagger { public enum AssetsResult: Int, Sendable {
  case available
  case notAvailable
  case error
} }
extension NLTagScheme {
}
extension NLTagger.Options {
}
extension NLTag {
}
open class NLGazetteer: NSObject, @unchecked Sendable {
  open var data: Data = Data()
  open var language: NLLanguage? = nil
  public convenience init(contentsOf: URL) throws { self.init() }
  public convenience init(data: Data) throws { self.init(); self.data = data }
  public convenience init(dictionary: [String : [String]], language: NLLanguage? = nil) throws { self.init(); self.language = language }
  public convenience init(contentsOfURL: URL) throws { self.init() }
  public static func write(_ a: [String : [String]], language: NLLanguage? = nil, to: URL) throws { throw _unavailable() }
  open func label(for a: String) -> String? { _idle(); return nil }
}
open class NLEmbedding: NSObject, @unchecked Sendable {
  open var dimension: Int = 0
  open var vocabularySize: Int = 0
  open var language: NLLanguage? = nil
  open var revision: Int = 0
  public convenience init(contentsOf: URL) throws { self.init() }
  public convenience init(contentsOfURL: URL) throws { self.init() }
  public static func wordEmbedding(for a: NLLanguage) -> NLEmbedding? { _idle(); return nil }
  public static func wordEmbedding(for a: NLLanguage, revision: Int) -> NLEmbedding? { _idle(); return nil }
  public static func sentenceEmbedding(for a: NLLanguage) -> NLEmbedding? { _idle(); return nil }
  public static func sentenceEmbedding(for a: NLLanguage, revision: Int) -> NLEmbedding? { _idle(); return nil }
  open func contains(_ a: String) -> Bool { _idle(); return false }
  open func vector(for a: String) -> [Double]? { _idle(); return nil }
  public static func write(_ a: [String : [Double]], language: NLLanguage? = nil, revision: Int, to: URL) throws { throw _unavailable() }
  public static func currentRevision(for a: NLLanguage) -> Int { _idle(); return 0 }
  public static func supportedRevisions(for a: NLLanguage) -> IndexSet { _idle(); return IndexSet() }
  public static func currentSentenceEmbeddingRevision(for a: NLLanguage) -> Int { _idle(); return 0 }
  public static func supportedSentenceEmbeddingRevisions(for a: NLLanguage) -> IndexSet { _idle(); return IndexSet() }
}
public enum NLDistanceType: Int, Sendable {
  case cosine
}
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
  case available
  case notAvailable
  case error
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
  public static let languages = NLContextualEmbeddingKey(rawValue: "languages")
  public static let revision = NLContextualEmbeddingKey(rawValue: "revision")
  public static let scripts = NLContextualEmbeddingKey(rawValue: "scripts")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct NLScript: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let arabic = NLScript(rawValue: "arabic")
  public static let armenian = NLScript(rawValue: "armenian")
  public static let bengali = NLScript(rawValue: "bengali")
  public static let canadianAboriginalSyllabics = NLScript(rawValue: "canadianAboriginalSyllabics")
  public static let cherokee = NLScript(rawValue: "cherokee")
  public static let cyrillic = NLScript(rawValue: "cyrillic")
  public static let devanagari = NLScript(rawValue: "devanagari")
  public static let ethiopic = NLScript(rawValue: "ethiopic")
  public static let georgian = NLScript(rawValue: "georgian")
  public static let greek = NLScript(rawValue: "greek")
  public static let gujarati = NLScript(rawValue: "gujarati")
  public static let gurmukhi = NLScript(rawValue: "gurmukhi")
  public static let hebrew = NLScript(rawValue: "hebrew")
  public static let japanese = NLScript(rawValue: "japanese")
  public static let kannada = NLScript(rawValue: "kannada")
  public static let khmer = NLScript(rawValue: "khmer")
  public static let korean = NLScript(rawValue: "korean")
  public static let lao = NLScript(rawValue: "lao")
  public static let latin = NLScript(rawValue: "latin")
  public static let malayalam = NLScript(rawValue: "malayalam")
  public static let mongolian = NLScript(rawValue: "mongolian")
  public static let myanmar = NLScript(rawValue: "myanmar")
  public static let oriya = NLScript(rawValue: "oriya")
  public static let simplifiedChinese = NLScript(rawValue: "simplifiedChinese")
  public static let sinhala = NLScript(rawValue: "sinhala")
  public static let tamil = NLScript(rawValue: "tamil")
  public static let telugu = NLScript(rawValue: "telugu")
  public static let thai = NLScript(rawValue: "thai")
  public static let tibetan = NLScript(rawValue: "tibetan")
  public static let traditionalChinese = NLScript(rawValue: "traditionalChinese")
  public static let undetermined = NLScript(rawValue: "undetermined")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class NLModel: NSObject, @unchecked Sendable {
  private var _configuration: NLModelConfiguration?; open var configuration: NLModelConfiguration { get { if let it = _configuration { return it }; let it: NLModelConfiguration = NLModelConfiguration(); _configuration = it; return it } set { _configuration = newValue } }
  public convenience init(contentsOf: URL) throws { self.init() }
  public convenience init(contentsOfURL: URL) throws { self.init() }
  open func predictedLabel(for a: String) -> String? { _idle(); return nil }
  open func predictedLabels(forTokens: [String]) -> [String] { _idle(); return [] }
  open func predictedLabelHypotheses(for a: String, maximumCount: Int) -> [String : Double] { _idle(); return [:] }
  open func predictedLabelHypotheses(forTokens: [String], maximumCount: Int) -> [[String : Double]] { _idle(); return [] }
}
open class NLModelConfiguration: NSObject, @unchecked Sendable {
  open var language: NLLanguage? = nil
  open var revision: Int = 0
  open var type: NLModel.ModelType = .sequence
  public static func supportedRevisions(for a: NLModel.ModelType) -> IndexSet { _idle(); return IndexSet() }
  public static func currentRevision(for a: NLModel.ModelType) -> Int { _idle(); return 0 }
}
extension NLModel { public enum ModelType: Int, Sendable {
  case sequence
  case classifier
} }
