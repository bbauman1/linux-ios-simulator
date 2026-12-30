// Names of Speech that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreMedia
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("Speech: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("Speech: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SpeechAnalyzer: NSObject, @unchecked Sendable {
  open var modules: [any SpeechModule] = []
  open var volatileRange: CMTimeRange? = nil
  private var _context: AnalysisContext?; open var context: AnalysisContext { get { if let it = _context { return it }; let it: AnalysisContext = AnalysisContext(); _context = it; return it } set { _context = newValue } }
  public convenience init(modules: [any SpeechModule], options: SpeechAnalyzer.Options? = nil) { self.init(); self.modules = modules }
  public convenience init<InputSequence>(inputSequence: InputSequence, modules: [any SpeechModule], options: SpeechAnalyzer.Options? = nil, analysisContext: AnalysisContext, volatileRangeChangedHandler: ((CMTimeRange, Bool, Bool) -> Void)? = nil) { self.init(); self.modules = modules }
  public convenience init(inputAudioFile: AVAudioFile, modules: [any SpeechModule], options: SpeechAnalyzer.Options? = nil, analysisContext: AnalysisContext, finishAfterFile: Bool, volatileRangeChangedHandler: ((CMTimeRange, Bool, Bool) -> Void)? = nil) async throws { self.init(); self.modules = modules }
  open func setModules(_ a: [any SpeechModule]) async throws { throw _unavailable() }
  open func analyzeSequence<InputSequence>(_ a: InputSequence) async throws -> CMTime? { throw _unavailable() }
  open func analyzeSequence(from: AVAudioFile) async throws -> CMTime? { throw _unavailable() }
  open func start<InputSequence>(inputSequence: InputSequence) async throws { throw _unavailable() }
  open func start(inputAudioFile: AVAudioFile, finishAfterFile: Bool) async throws { throw _unavailable() }
  open func cancelAnalysis(before: CMTime) { _idle() }
  open func finalize(through: CMTime? = nil) async throws { throw _unavailable() }
  open func cancelAndFinishNow() async { _idle() }
  open func finalizeAndFinishThroughEndOfInput() async throws { throw _unavailable() }
  open func finalizeAndFinish(through: CMTime) async throws { throw _unavailable() }
  open func finish(after: CMTime) async throws { throw _unavailable() }
  public static func bestAvailableAudioFormat(compatibleWith: [any SpeechModule]) async -> AVAudioFormat? { _idle(); return nil }
  public static func bestAvailableAudioFormat(compatibleWith: [any SpeechModule], considering: AVAudioFormat? = nil) async -> AVAudioFormat? { _idle(); return nil }
  open func prepareToAnalyze(in a: AVAudioFormat? = nil) async throws { throw _unavailable() }
  open func prepareToAnalyze(in a: AVAudioFormat? = nil, withProgressReadyHandler: ((Progress) -> Void)? = nil) async throws { throw _unavailable() }
  open func setVolatileRangeChangedHandler(_ a: ((CMTimeRange, Bool, Bool) -> Void)?) { _idle() }
  open func setContext(_ a: AnalysisContext) async throws { throw _unavailable() }
}
extension SpeechAnalyzer { public struct Options: @unchecked Sendable {
  public var ignoresResourceLimits: Bool = false
  public var modelRetention: SpeechAnalyzer.Options.ModelRetention = .lingering
  private var _priority: TaskPriority?; public var priority: TaskPriority { get { _priority ?? _missing() } set { _priority = newValue } }
  public init(priority: TaskPriority, modelRetention: SpeechAnalyzer.Options.ModelRetention) { self.priority = priority; self.modelRetention = modelRetention }
  public init(priority: TaskPriority, modelRetention: SpeechAnalyzer.Options.ModelRetention, ignoresResourceLimits: Bool) { self.priority = priority; self.modelRetention = modelRetention; self.ignoresResourceLimits = ignoresResourceLimits }
  init() {}
} }
extension SpeechAnalyzer.Options { public enum ModelRetention: Sendable {
  case lingering
  case processLifetime
  case whileInUse
} }
extension AssetInventory {
  public static var reservedLocales: [Locale] { [] }
  public static var maximumReservedLocales: Int { 0 }
  public static func assetInstallationRequest(supporting: [any SpeechModule]) async throws -> AssetInstallationRequest? { throw _unavailable() }
  public static func reserve(locale: Locale) async throws -> Bool { throw _unavailable() }
  public static func release(reservedLocale: Locale) async -> Bool { _idle(); return false }
  public static func status(forModules: [any SpeechModule]) async -> AssetInventory.Status { _idle(); return .unsupported }
}
extension SpeechTranscriber {
  public static var isAvailable: Bool { false }
  public static var installedLocales: [Locale] { [] }
  public static var supportedLocales: [Locale] { [] }
  public var results: some Sendable & AsyncSequence<SpeechTranscriber.Result, any Error> { AsyncThrowingStream<SpeechTranscriber.Result, any Error> { $0.finish() } }
  public convenience init(locale: Locale, preset: SpeechTranscriber.Preset) { self.init() }
  public convenience init(locale: Locale, transcriptionOptions: Set<SpeechTranscriber.TranscriptionOption>, reportingOptions: Set<SpeechTranscriber.ReportingOption>, attributeOptions: Set<SpeechTranscriber.ResultAttributeOption>) { self.init() }
  public static func supportedLocale(equivalentTo: Locale) async -> Locale? { _idle(); return nil }
}
extension SpeechTranscriber.Preset {
  public static var transcription: SpeechTranscriber.Preset { var it = Preset(); it._which = "transcription"; return it }
  public static var transcriptionWithAlternatives: SpeechTranscriber.Preset { var it = Preset(); it._which = "transcriptionWithAlternatives"; return it }
  public static var timeIndexedTranscriptionWithAlternatives: SpeechTranscriber.Preset { var it = Preset(); it._which = "timeIndexedTranscriptionWithAlternatives"; return it }
  public static var progressiveTranscription: SpeechTranscriber.Preset { var it = Preset(); it._which = "progressiveTranscription"; return it }
  public static var timeIndexedProgressiveTranscription: SpeechTranscriber.Preset { var it = Preset(); it._which = "timeIndexedProgressiveTranscription"; return it }
  public init(transcriptionOptions: Set<SpeechTranscriber.TranscriptionOption>, reportingOptions: Set<SpeechTranscriber.ReportingOption>, attributeOptions: Set<SpeechTranscriber.ResultAttributeOption>) { self.transcriptionOptions = transcriptionOptions; self.reportingOptions = reportingOptions; self.attributeOptions = attributeOptions }
}
open class DictationTranscriber: NSObject, @unchecked Sendable {
  public static var installedLocales: [Locale] { [] }
  public static var supportedLocales: [Locale] { [] }
  public var results: some Sendable & AsyncSequence<DictationTranscriber.Result, any Error> { AsyncThrowingStream<DictationTranscriber.Result, any Error> { $0.finish() } }
  public convenience init(locale: Locale, preset: DictationTranscriber.Preset) { self.init() }
  public convenience init(locale: Locale, contentHints: Set<DictationTranscriber.ContentHint>, transcriptionOptions: Set<DictationTranscriber.TranscriptionOption>, reportingOptions: Set<DictationTranscriber.ReportingOption>, attributeOptions: Set<DictationTranscriber.ResultAttributeOption>) { self.init() }
  public static func supportedLocale(equivalentTo: Locale) async -> Locale? { _idle(); return nil }
}
extension DictationTranscriber { public struct Preset: @unchecked Sendable {
  private var _which = ""
  public static var phrase: DictationTranscriber.Preset { var it = Preset(); it._which = "phrase"; return it }
  public static var shortDictation: DictationTranscriber.Preset { var it = Preset(); it._which = "shortDictation"; return it }
  public static var progressiveShortDictation: DictationTranscriber.Preset { var it = Preset(); it._which = "progressiveShortDictation"; return it }
  public static var longDictation: DictationTranscriber.Preset { var it = Preset(); it._which = "longDictation"; return it }
  public static var progressiveLongDictation: DictationTranscriber.Preset { var it = Preset(); it._which = "progressiveLongDictation"; return it }
  public static var timeIndexedLongDictation: DictationTranscriber.Preset { var it = Preset(); it._which = "timeIndexedLongDictation"; return it }
  public var attributeOptions: Set<DictationTranscriber.ResultAttributeOption> = []
  public var contentHints: Set<DictationTranscriber.ContentHint> = []
  public var reportingOptions: Set<DictationTranscriber.ReportingOption> = []
  public var transcriptionOptions: Set<DictationTranscriber.TranscriptionOption> = []
  public init(contentHints: Set<DictationTranscriber.ContentHint>, transcriptionOptions: Set<DictationTranscriber.TranscriptionOption>, reportingOptions: Set<DictationTranscriber.ReportingOption>, attributeOptions: Set<DictationTranscriber.ResultAttributeOption>) { self.contentHints = contentHints; self.transcriptionOptions = transcriptionOptions; self.reportingOptions = reportingOptions; self.attributeOptions = attributeOptions }
  init() {}
} }
extension DictationTranscriber { public struct ContentHint: Hashable, @unchecked Sendable {
  private var _which = ""
  public static var shortForm: DictationTranscriber.ContentHint { var it = ContentHint(); it._which = "shortForm"; return it }
  public static var farField: DictationTranscriber.ContentHint { var it = ContentHint(); it._which = "farField"; return it }
  public static var atypicalSpeech: DictationTranscriber.ContentHint { var it = ContentHint(); it._which = "atypicalSpeech"; return it }
  init() {}
  public static func customizedLanguage(modelConfiguration: SFSpeechLanguageModel.Configuration) -> DictationTranscriber.ContentHint { _idle(); return DictationTranscriber.ContentHint() }
} }
extension DictationTranscriber { public enum ReportingOption: Sendable {
  case alternativeTranscriptions
  case frequentFinalization
  case volatileResults
} }
extension DictationTranscriber { public enum ResultAttributeOption: Sendable {
  case audioTimeRange
  case transcriptionConfidence
} }
extension DictationTranscriber { public enum TranscriptionOption: Sendable {
  case emoji
  case etiquetteReplacements
  case punctuation
} }
extension DictationTranscriber { public struct Result: @unchecked Sendable {
  public var alternatives: [AttributedString] = []
  public var text: AttributedString = AttributedString()
  init() {}
} }
open class SpeechDetector: NSObject, @unchecked Sendable {
  public var results: some Sendable & AsyncSequence<SpeechDetector.Result, any Error> { AsyncThrowingStream<SpeechDetector.Result, any Error> { $0.finish() } }
  public convenience init(detectionOptions: SpeechDetector.DetectionOptions, reportResults: Bool) { self.init() }
}
extension SpeechDetector { public struct DetectionOptions: @unchecked Sendable {
  public var sensitivityLevel: SpeechDetector.SensitivityLevel = .high
  public init(sensitivityLevel: SpeechDetector.SensitivityLevel) { self.sensitivityLevel = sensitivityLevel }
  init() {}
} }
extension SpeechDetector { public enum SensitivityLevel: Sendable {
  case high
  case low
  case medium
} }
extension SpeechDetector { public struct Result: @unchecked Sendable {
  public var speechDetected: Bool = false
  init() {}
} }
extension SpeechModule {
  public var availableCompatibleAudioFormats: [AVAudioFormat] { [] }
}
public protocol LocaleDependentSpeechModule {
  var selectedLocales: [Locale] { get }
  static var supportedLocales: [Locale] { get }
  static func supportedLocale(equivalentTo: Locale) async -> Locale?
}
extension LocaleDependentSpeechModule {
  public var selectedLocales: [Locale] { [] }
  public static var supportedLocales: [Locale] { [] }
  public static func supportedLocale(equivalentTo: Locale) async -> Locale? { nil }
}
extension AnalyzerInput {
  public init(buffer: AVAudioPCMBuffer) { self.buffer = buffer }
  public init(buffer: AVAudioPCMBuffer, bufferStartTime: CMTime? = nil) { self.buffer = buffer; self.bufferStartTime = bufferStartTime }
}
public protocol SpeechModuleResult {
  var range: CMTimeRange { get }
  var isFinal: Bool { get }
  var resultsFinalizationTime: CMTime { get }
}
extension SpeechModuleResult {
  public var isFinal: Bool { false }
  public var resultsFinalizationTime: CMTime { .invalid }
}
open class AssetInputSequenceProvider: NSObject, @unchecked Sendable {
  public var analyzerInputs: some Sendable & AsyncSequence<AnalyzerInput, any Error> { AsyncThrowingStream<AnalyzerInput, any Error> { $0.finish() } }
  public convenience init(asset: AVAsset, track: AVAssetTrack, analyzerFormat: AVAudioFormat, priority: TaskPriority? = nil) { self.init() }
  public static func provider(from: AVAsset, compatibleWith: [any SpeechModule], priority: TaskPriority? = nil) async throws -> AssetInputSequenceProvider { throw _unavailable() }
  public static func provider(from: AVAsset, track: AVAssetTrack, compatibleWith: [any SpeechModule], priority: TaskPriority? = nil) async throws -> AssetInputSequenceProvider { throw _unavailable() }
}
open class CaptureInputSequenceProvider: NSObject, @unchecked Sendable {
  public var analyzerInputs: some Sendable & AsyncSequence<AnalyzerInput, any Error> { AsyncThrowingStream<AnalyzerInput, any Error> { $0.finish() } }
  private var _captureSession: AVCaptureSession?; open var captureSession: AVCaptureSession { get { _captureSession ?? _missing() } set { _captureSession = newValue } }
  public convenience init(session: AVCaptureSession, analyzerFormat: AVAudioFormat, priority: TaskPriority? = nil) throws { self.init() }
  public static func providerWithSession(from: AVCaptureDevice, compatibleWith: [any SpeechModule], priority: TaskPriority? = nil) async throws -> CaptureInputSequenceProvider { throw _unavailable() }
  public static func provider(from: AVCaptureDevice, in b: AVCaptureSession, compatibleWith: [any SpeechModule], priority: TaskPriority? = nil) async throws -> CaptureInputSequenceProvider { throw _unavailable() }
}
open class AnalyzerInputConverter: NSObject, @unchecked Sendable {
  public convenience init(analyzerFormat: AVAudioFormat, configurationHandler: ((AVAudioConverter) -> Void)? = nil) { self.init() }
  public static func converter(compatibleWith: [any SpeechModule]) async throws -> AnalyzerInputConverter { throw _unavailable() }
  open func convert(_ a: AVAudioBuffer, at: AVAudioTime? = nil) throws -> [AnalyzerInput] { throw _unavailable() }
  open func flush() throws -> [AnalyzerInput] { throw _unavailable() }
}
open class AnalysisContext: NSObject, @unchecked Sendable {
  open var contextualStrings: [AnalysisContext.ContextualStringsTag : [String]] = [:]
  open var userData: [AnalysisContext.UserDataTag : any Sendable] = [:]
}
extension AnalysisContext { public struct ContextualStringsTag: Hashable, @unchecked Sendable {
  private var _which = ""
  public static var general: AnalysisContext.ContextualStringsTag { var it = ContextualStringsTag(); it._which = "general"; return it }
  init() {}
} }
extension AnalysisContext { public struct UserDataTag: Hashable, @unchecked Sendable {
  init() {}
} }
open class SFSpeechLanguageModel: NSObject, @unchecked Sendable {
  public static func prepareCustomLanguageModel(for a: URL, configuration: SFSpeechLanguageModel.Configuration, completion: @escaping ((any Error)?) -> Void) { _idle(); return completion(_unavailable()) }
  public static func prepareCustomLanguageModel(for a: URL, configuration: SFSpeechLanguageModel.Configuration, ignoresCache: Bool, completion: @escaping ((any Error)?) -> Void) { _idle(); return completion(_unavailable()) }
  public static func prepareCustomLanguageModel(for a: URL, clientIdentifier: String, configuration: SFSpeechLanguageModel.Configuration, completion: @escaping ((any Error)?) -> Void) { _idle(); return completion(_unavailable()) }
  public static func prepareCustomLanguageModel(for a: URL, clientIdentifier: String, configuration: SFSpeechLanguageModel.Configuration, ignoresCache: Bool, completion: @escaping ((any Error)?) -> Void) { _idle(); return completion(_unavailable()) }
  public static func prepareCustomLanguageModel(for a: URL, configuration: SFSpeechLanguageModel.Configuration) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in prepareCustomLanguageModel(for: a, configuration: configuration, completion: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public static func prepareCustomLanguageModel(for a: URL, configuration: SFSpeechLanguageModel.Configuration, ignoresCache: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in prepareCustomLanguageModel(for: a, configuration: configuration, ignoresCache: ignoresCache, completion: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public static func prepareCustomLanguageModel(for a: URL, clientIdentifier: String, configuration: SFSpeechLanguageModel.Configuration) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in prepareCustomLanguageModel(for: a, clientIdentifier: clientIdentifier, configuration: configuration, completion: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
  public static func prepareCustomLanguageModel(for a: URL, clientIdentifier: String, configuration: SFSpeechLanguageModel.Configuration, ignoresCache: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in prepareCustomLanguageModel(for: a, clientIdentifier: clientIdentifier, configuration: configuration, ignoresCache: ignoresCache, completion: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
}
extension SFSpeechLanguageModel { open class Configuration: NSObject, @unchecked Sendable {
  open var languageModel: URL = URL(fileURLWithPath: "/")
  open var vocabulary: URL? = nil
  open var weight: NSNumber? = nil
  public convenience init(languageModel: URL) { self.init(); self.languageModel = languageModel }
  public convenience init(languageModel: URL, vocabulary: URL? = nil) { self.init(); self.languageModel = languageModel; self.vocabulary = vocabulary }
  public convenience init(languageModel: URL, vocabulary: URL? = nil, weight: NSNumber? = nil) { self.init(); self.languageModel = languageModel; self.vocabulary = vocabulary; self.weight = weight }
} }
open class SFCustomLanguageModelData: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var locale: Locale = .current
  open var version: String = ""
  public convenience init(locale: Locale, identifier: String, version: String, builder: @escaping () -> any DataInsertable) { self.init(); self.locale = locale; self.identifier = identifier; self.version = version }
  public convenience init(locale: Locale, identifier: String, version: String) { self.init(); self.locale = locale; self.identifier = identifier; self.version = version }
  open func insert(term: SFCustomLanguageModelData.CustomPronunciation) { _idle() }
  public static func supportedPhonemes(locale: Locale) -> [String] { _idle(); return [] }
  open func insert(phraseCount: SFCustomLanguageModelData.PhraseCount) { _idle() }
  open func insert(phraseCountGenerator: SFCustomLanguageModelData.PhraseCountGenerator) { _idle() }
  open func export(to: URL) async throws { throw _unavailable() }
}
extension SFCustomLanguageModelData { public struct DataInsertableBuilder: @unchecked Sendable {
  init() {}
  public static func buildArray(_ a: [any DataInsertable]) -> any DataInsertable { _missing("buildArray") }
  public static func buildBlock(_ a: any DataInsertable...) -> any DataInsertable { _missing("buildBlock") }
  public static func buildEither(first: any DataInsertable) -> any DataInsertable { _missing("buildEither") }
  public static func buildEither(second: any DataInsertable) -> any DataInsertable { _missing("buildEither") }
  public static func buildOptional(_ a: (any DataInsertable)?) -> any DataInsertable { _missing("buildOptional") }
} }
extension SFCustomLanguageModelData { public struct CustomPronunciation: @unchecked Sendable {
  public var grapheme: String = ""
  public var phonemes: [String] = []
  public init(grapheme: String, phonemes: [String]) { self.grapheme = grapheme; self.phonemes = phonemes }
  init() {}
} }
extension SFCustomLanguageModelData { public struct PhraseCount: @unchecked Sendable {
  public var count: Int = 0
  public var phrase: String = ""
  public init(phrase: String, count: Int) { self.phrase = phrase; self.count = count }
  init() {}
} }
extension SFCustomLanguageModelData { public struct PhraseCountsFromTemplates: @unchecked Sendable {
  public init(classes: [String : [String]], builder: @escaping () -> any TemplateInsertable) {  }
  init() {}
} }
extension SFCustomLanguageModelData { public struct TemplateInsertableBuilder: @unchecked Sendable {
  init() {}
  public static func buildArray(_ a: [any TemplateInsertable]) -> any TemplateInsertable { _missing("buildArray") }
  public static func buildBlock(_ a: any TemplateInsertable...) -> any TemplateInsertable { _missing("buildBlock") }
  public static func buildEither(first: any TemplateInsertable) -> any TemplateInsertable { _missing("buildEither") }
  public static func buildEither(second: any TemplateInsertable) -> any TemplateInsertable { _missing("buildEither") }
  public static func buildOptional(_ a: (any TemplateInsertable)?) -> any TemplateInsertable { _missing("buildOptional") }
} }
extension SFCustomLanguageModelData { open class TemplatePhraseCountGenerator: NSObject, @unchecked Sendable {
  open func define(className: String, values: [String]) { _idle() }
  open func insert(template: String, count: Int) { _idle() }
} }
extension SFCustomLanguageModelData.TemplatePhraseCountGenerator { public struct Template: @unchecked Sendable {
  public var body: String = ""
  public var count: Int = 0
  public init(_ a: String, count: Int) { self.count = count }
  init() {}
} }
extension SFCustomLanguageModelData { open class PhraseCountGenerator: NSObject, @unchecked Sendable {
} }
extension SFCustomLanguageModelData.PhraseCountGenerator { open class Iterator: NSObject, @unchecked Sendable {
} }
extension SFCustomLanguageModelData { public struct CompoundTemplate: @unchecked Sendable {
  public init(_ a: [any TemplateInsertable]) {  }
  init() {}
} }
public protocol DataInsertable {
  func insert(data: SFCustomLanguageModelData)
}
extension DataInsertable {
  public func insert(data: SFCustomLanguageModelData) {  }
}
public protocol TemplateInsertable {
  func insert(generator: SFCustomLanguageModelData.TemplatePhraseCountGenerator)
}
extension TemplateInsertable {
  public func insert(generator: SFCustomLanguageModelData.TemplatePhraseCountGenerator) {  }
}
extension AssetInstallationRequest {
  public func downloadAndInstall() async throws { throw _unavailable() }
}
public enum SpeechModels: Sendable {
  public static func endRetention() async { _idle() }
}
extension SFSpeechRecognizer {
  public convenience init?(locale: Locale) { self.init(); self.locale = locale }
  public static func requestAuthorization(_ a: @escaping (SFSpeechRecognizerAuthorizationStatus) -> Void) { _idle(); return a(.notDetermined) }
  public static func authorizationStatus() -> SFSpeechRecognizerAuthorizationStatus { _idle(); return .notDetermined }
  @discardableResult public func recognitionTask(with: SFSpeechRecognitionRequest, resultHandler: @escaping (SFSpeechRecognitionResult?, (any Error)?) -> Void) -> SFSpeechRecognitionTask { _idle(); return resultHandler(nil, _unavailable()); return SFSpeechRecognitionTask() }
  public func recognitionTask(with: SFSpeechRecognitionRequest, delegate: any SFSpeechRecognitionTaskDelegate) -> SFSpeechRecognitionTask { _idle(); return SFSpeechRecognitionTask() }
  public static func supportedLocales() -> Set<Locale> { _idle(); return [] }
}
extension SFSpeechRecognizerDelegate {
  public func speechRecognizer(_ a: SFSpeechRecognizer, availabilityDidChange: Bool) {  }
}
extension SFSpeechRecognitionTaskDelegate {
  public func speechRecognitionDidDetectSpeech(_ a: SFSpeechRecognitionTask) {  }
  public func speechRecognitionTaskFinishedReadingAudio(_ a: SFSpeechRecognitionTask) {  }
  public func speechRecognitionTask(_ a: SFSpeechRecognitionTask, didHypothesizeTranscription: SFTranscription) {  }
  public func speechRecognitionTask(_ a: SFSpeechRecognitionTask, didFinishRecognition: SFSpeechRecognitionResult) {  }
  public func speechRecognitionTask(_ a: SFSpeechRecognitionTask, didFinishSuccessfully: Bool) {  }
  public func speechRecognitionTask(_ a: SFSpeechRecognitionTask, didProcessAudioDuration: TimeInterval) {  }
  public func speechRecognitionTaskWasCancelled(_ a: SFSpeechRecognitionTask) {  }
}
extension SFSpeechURLRecognitionRequest {
  public convenience init(url: URL) { self.init(); self.url = url }
  public convenience init(URL: URL) { self.init() }
}
extension SFSpeechAudioBufferRecognitionRequest {
  public func append(_ a: AVAudioPCMBuffer) { _idle() }
  public func appendAudioSampleBuffer(_ a: CMSampleBuffer) { _idle() }
  public func endAudio() { _idle() }
}
extension SFSpeechRecognitionTask {
  public func cancel() { _idle() }
  public func finish() { _idle() }
}
open class SFSpeechRecognitionMetadata: NSObject, @unchecked Sendable {
  open var averagePauseDuration: TimeInterval = 0
  open var speakingRate: Double = 0
  open var speechDuration: TimeInterval = 0
  open var speechStartTimestamp: TimeInterval = 0
  open var voiceAnalytics: SFVoiceAnalytics? = nil
}
open class SFVoiceAnalytics: NSObject, @unchecked Sendable {
  private var _voicing: SFAcousticFeature?; open var voicing: SFAcousticFeature { get { if let it = _voicing { return it }; let it: SFAcousticFeature = SFAcousticFeature(); _voicing = it; return it } set { _voicing = newValue } }
  private var _pitch: SFAcousticFeature?; open var pitch: SFAcousticFeature { get { if let it = _pitch { return it }; let it: SFAcousticFeature = SFAcousticFeature(); _pitch = it; return it } set { _pitch = newValue } }
  private var _jitter: SFAcousticFeature?; open var jitter: SFAcousticFeature { get { if let it = _jitter { return it }; let it: SFAcousticFeature = SFAcousticFeature(); _jitter = it; return it } set { _jitter = newValue } }
  private var _shimmer: SFAcousticFeature?; open var shimmer: SFAcousticFeature { get { if let it = _shimmer { return it }; let it: SFAcousticFeature = SFAcousticFeature(); _shimmer = it; return it } set { _shimmer = newValue } }
}
open class SFAcousticFeature: NSObject, @unchecked Sendable {
  open var frameDuration: TimeInterval = 0
  open var acousticFeatureValuePerFrame: [Double] = []
}
public struct SFSpeechError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SFSpeechErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var audioReadFailed: SFSpeechError.Code { .audioReadFailed }
  public static var internalServiceError: SFSpeechError.Code { .internalServiceError }
  public static var malformedSupplementalModel: SFSpeechError.Code { .malformedSupplementalModel }
  public static var missingParameter: SFSpeechError.Code { .missingParameter }
  public static var timeout: SFSpeechError.Code { .timeout }
  public static var undefinedTemplateClassName: SFSpeechError.Code { .undefinedTemplateClassName }
}
extension SFSpeechError { public enum Code: Int, Sendable {
  case audioReadFailed
  case timeout
  case malformedSupplementalModel
  case missingParameter
  case undefinedTemplateClassName
  case internalServiceError
  public static var audioDisordered: SFSpeechError.Code { .audioReadFailed }
  public static var incompatibleAudioFormats: SFSpeechError.Code { .audioReadFailed }
  public static var unexpectedAudioFormat: SFSpeechError.Code { .audioReadFailed }
  public static var assetLocaleNotAllocated: SFSpeechError.Code { .audioReadFailed }
  public static var cannotAllocateUnsupportedLocale: SFSpeechError.Code { .audioReadFailed }
  public static var noModel: SFSpeechError.Code { .audioReadFailed }
  public static var tooManyAssetLocalesAllocated: SFSpeechError.Code { .audioReadFailed }
  public static var insufficientResources: SFSpeechError.Code { .audioReadFailed }
  public static var moduleOutputFailed: SFSpeechError.Code { .audioReadFailed }
  public static var cannotConfigureAudioSystem: SFSpeechError.Code { .audioReadFailed }
} }
public let SFSpeechErrorDomain: String = "SFSpeechErrorDomain"
