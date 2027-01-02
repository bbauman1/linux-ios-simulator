@_exported import AVFoundation
@_exported import CoreMedia
@_exported import Foundation
import FoundationAdditions

// Nothing here understands speech. SIM_SPEECH="some words" is what a listener hears, word by word; without it speech recognition is not available.

private var said: String? {
  if let text = ProcessInfo.processInfo.environment["SIM_SPEECH"], !text.isEmpty { return text }
  simulatorHint("SIM_SPEECH", "Speech recognition is not available. Start the app with SIM_SPEECH=\"some words\" to let it hear them."); return nil
}
private func parts(_ text: String) -> [String] { let words = text.split(separator: " "); return words.indices.map { words[...$0].joined(separator: " ") } }
private func missing(_ text: String) -> NSError { NSError(domain: "kLSRErrorDomain", code: 201, userInfo: [NSLocalizedDescriptionKey: text]) }

public enum SFSpeechRecognizerAuthorizationStatus: Int, Sendable { case notDetermined, denied, restricted, authorized }
public enum SFSpeechRecognitionTaskHint: Int, Sendable { case unspecified, dictation, search, confirmation }
public enum SFSpeechRecognitionTaskState: Int, Sendable { case starting, running, finishing, canceling, completed }

public protocol SFSpeechRecognizerDelegate: NSObjectProtocol { func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) }
extension SFSpeechRecognizerDelegate { public func speechRecognizer(_ speechRecognizer: SFSpeechRecognizer, availabilityDidChange available: Bool) {} }
open class SFTranscriptionSegment: NSObject, @unchecked Sendable {
  public let substring: String, substringRange: NSRange, timestamp: TimeInterval, duration: TimeInterval, confidence: Float, alternativeSubstrings: [String] = []
  init(_ text: String, _ range: NSRange, _ index: Int) { substring = text; substringRange = range; timestamp = Double(index) * 0.2; duration = 0.2; confidence = 1 }
}
open class SFTranscription: NSObject, @unchecked Sendable {
  public let formattedString: String, segments: [SFTranscriptionSegment]
  init(_ text: String) {
    formattedString = text; var all: [SFTranscriptionSegment] = []
    for word in text.split(separator: " ") { all.append(SFTranscriptionSegment(String(word), NSRange(word.startIndex..<word.endIndex, in: text), all.count)) }
    segments = all
  }
}
open class SFSpeechRecognitionResult: NSObject, @unchecked Sendable {
  public let bestTranscription: SFTranscription, isFinal: Bool
  open var transcriptions: [SFTranscription] { [bestTranscription] }
  init(_ text: String, _ final: Bool) { bestTranscription = SFTranscription(text); isFinal = final }
}
open class SFSpeechRecognitionRequest: NSObject, @unchecked Sendable {
  open var taskHint = SFSpeechRecognitionTaskHint.unspecified, shouldReportPartialResults = true, contextualStrings: [String] = [], requiresOnDeviceRecognition = false, addsPunctuation = false
  fileprivate let lock = NSLock()
  fileprivate var ready = true, ended = true, changed: (() -> Void)?
}
open class SFSpeechURLRecognitionRequest: SFSpeechRecognitionRequest, @unchecked Sendable { public let url: URL; public init(url URL: URL) { url = URL } }
open class SFSpeechAudioBufferRecognitionRequest: SFSpeechRecognitionRequest, @unchecked Sendable {
  public override init() { super.init(); ready = false; ended = false }
  open var nativeAudioFormat: AVAudioFormat { AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)! }
  open func append(_ audioPCMBuffer: AVAudioPCMBuffer) { let first = lock.withLock { () -> (() -> Void)? in defer { ready = true }; return ready ? nil : changed }; first?() }
  open func endAudio() { let changed = lock.withLock { ready = true; ended = true; return self.changed }; changed?() }
}
public protocol SFSpeechRecognitionTaskDelegate: NSObjectProtocol {
  func speechRecognitionDidDetectSpeech(_ task: SFSpeechRecognitionTask)
  func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didHypothesizeTranscription transcription: SFTranscription)
  func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didFinishRecognition recognitionResult: SFSpeechRecognitionResult)
  func speechRecognitionTaskFinishedReadingAudio(_ task: SFSpeechRecognitionTask)
  func speechRecognitionTaskWasCancelled(_ task: SFSpeechRecognitionTask)
  func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didFinishSuccessfully successfully: Bool)
}
extension SFSpeechRecognitionTaskDelegate {
  public func speechRecognitionDidDetectSpeech(_ task: SFSpeechRecognitionTask) {}
  public func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didHypothesizeTranscription transcription: SFTranscription) {}
  public func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didFinishRecognition recognitionResult: SFSpeechRecognitionResult) {}
  public func speechRecognitionTaskFinishedReadingAudio(_ task: SFSpeechRecognitionTask) {}
  public func speechRecognitionTaskWasCancelled(_ task: SFSpeechRecognitionTask) {}
  public func speechRecognitionTask(_ task: SFSpeechRecognitionTask, didFinishSuccessfully successfully: Bool) {}
}
open class SFSpeechRecognitionTask: NSObject, @unchecked Sendable {
  open private(set) var state = SFSpeechRecognitionTaskState.starting, error: (any Error)?
  open var isFinishing: Bool { state == .finishing }
  open var isCancelled: Bool { state == .canceling }
  private let request: SFSpeechRecognitionRequest, queue: OperationQueue, tell: (SFSpeechRecognitionResult?, (any Error)?) -> Void
  private var words: [String] = []
  fileprivate init(_ request: SFSpeechRecognitionRequest, _ queue: OperationQueue, _ tell: @escaping (SFSpeechRecognitionResult?, (any Error)?) -> Void) {
    self.request = request; self.queue = queue; self.tell = tell; super.init()
    guard let said else { queue.addOperation { [self] in end(nil, missing("Speech recognition is not available. Set SIM_SPEECH to what it should hear")) }; return }
    words = parts(said)
    let ready = request.lock.withLock { request.changed = { [weak self] in self?.next() }; return request.ready }
    if ready { next() }
  }
  private var going = false, index = 0
  /// A word more, every fifth of a second. The whole counts as final once the sound has ended.
  private func next() { queue.addOperation { [self] in guard !going, state.rawValue < 2 else { return }; going = true; state = .running; step() } }
  private func step() {
    guard state == .running || state == .finishing else { return }
    if index < words.count, state == .running {
      if request.shouldReportPartialResults { tell(SFSpeechRecognitionResult(words[index], false), nil) }
      index += 1; queue.schedule(after: .init(Date(timeIntervalSinceNow: 0.2))) { [self] in step() }
    } else if request.lock.withLock({ request.ended }) || state == .finishing { end(SFSpeechRecognitionResult(words.last ?? "", true), nil) } else { going = false }
  }
  private func end(_ result: SFSpeechRecognitionResult?, _ problem: (any Error)?) { guard state != .completed else { return }; let gone = state == .canceling; state = .completed; error = problem; if !gone { tell(result, problem) } }
  open func finish() { queue.addOperation { [self] in guard state.rawValue < 2 else { return }; state = .finishing; if !going { going = true; step() } } }
  open func cancel() { queue.addOperation { [self] in guard state.rawValue < 3 else { return }; tell(nil, NSError(domain: "kLSRErrorDomain", code: 301, userInfo: [NSLocalizedDescriptionKey: "Recognition request was canceled"])); state = .canceling } }
}
open class SFSpeechRecognizer: NSObject, @unchecked Sendable {
  private static let key = "simulator.SpeechAsked"
  open class func supportedLocales() -> Set<Locale> { Set(["en-US", "en-GB", "de-DE", "fr-FR", "es-ES", "it-IT", "ja-JP", "ko-KR", "pt-BR", "zh-CN"].map(Locale.init(identifier:))) }
  /// The user is asked once. With SIM_SPEECH the answer is yes without a question, and with SIM_SPEECH=deny no.
  private static let refusedKey = "simulator.SpeechRefused"
  open class func authorizationStatus() -> SFSpeechRecognizerAuthorizationStatus { !UserDefaults.standard.bool(forKey: key) ? .notDetermined : said.map { $0 == "deny" } ?? UserDefaults.standard.bool(forKey: refusedKey) ? .denied : .authorized }
  open class func requestAuthorization(_ handler: @escaping (SFSpeechRecognizerAuthorizationStatus) -> Void) {
    nonisolated(unsafe) let handler = handler
    let finish: @Sendable () -> Void = { UserDefaults.standard.set(true, forKey: key); DispatchQueue.global().async { handler(authorizationStatus()) } }
    if said != nil || UserDefaults.standard.bool(forKey: key) { return finish() }
    simulatorAsk(forAccessTo: "speech", purposes: ["NSSpeechRecognitionUsageDescription"], title: "“\(simulatorAppName)” Would Like to Access Speech Recognition") { UserDefaults.standard.set(!$0, forKey: refusedKey); finish() }
  }
  public let locale: Locale
  open weak var delegate: (any SFSpeechRecognizerDelegate)?
  open var defaultTaskHint = SFSpeechRecognitionTaskHint.unspecified, queue = OperationQueue.main
  open var supportsOnDeviceRecognition = said != nil
  /// `SFSpeechRecognizer()` can fail too, which only works as a default, because NSObject's own `init()` cannot.
  public init?(locale: Locale = Locale(identifier: "en-US")) { self.locale = locale }
  open var isAvailable: Bool { said != nil }
  @discardableResult open func recognitionTask(with request: SFSpeechRecognitionRequest, resultHandler: @escaping (SFSpeechRecognitionResult?, (any Error)?) -> Void) -> SFSpeechRecognitionTask { SFSpeechRecognitionTask(request, queue, resultHandler) }
  @discardableResult open func recognitionTask(with request: SFSpeechRecognitionRequest, delegate: any SFSpeechRecognitionTaskDelegate) -> SFSpeechRecognitionTask {
    var made: SFSpeechRecognitionTask!, first = true
    made = SFSpeechRecognitionTask(request, queue) { [weak delegate] result, error in
      guard let delegate, let made else { return }
      if first, result != nil { first = false; delegate.speechRecognitionDidDetectSpeech(made) }
      if let result, !result.isFinal { delegate.speechRecognitionTask(made, didHypothesizeTranscription: result.bestTranscription); return }
      if let result { delegate.speechRecognitionTaskFinishedReadingAudio(made); delegate.speechRecognitionTask(made, didFinishRecognition: result) }
      if (error as NSError?)?.code == 301 { delegate.speechRecognitionTaskWasCancelled(made) }
      delegate.speechRecognitionTask(made, didFinishSuccessfully: result != nil)
    }
    return made
  }
}

// MARK: iOS 26
public protocol SpeechModule: AnyObject, Sendable {
  associatedtype Result: SpeechModuleResult, Sendable
  associatedtype Results: AsyncSequence, Sendable where Results.Element == Result
  var results: Results { get }
  func _hear(_ sound: AsyncStream<Double>) async
}
extension AnalyzerInput { var seconds: Double { Double(buffer.frameLength) / max(1, buffer.format.sampleRate) } }
extension AttributeScopes {
  public struct SpeechAttributes: AttributeScope {
    public let transcriptionConfidence: ConfidenceAttribute, audioTimeRange: TimeRangeAttribute
    public enum ConfidenceAttribute: AttributedStringKey { public typealias Value = Double; public static let name = "ConfidenceAttribute" }
    public enum TimeRangeAttribute: AttributedStringKey { public typealias Value = CMTimeRange; public static let name = "TimeRangeAttribute" }
  }
  public var speech: SpeechAttributes.Type { SpeechAttributes.self }
}
extension AttributeDynamicLookup {
  public subscript<T: AttributedStringKey>(dynamicMember path: KeyPath<AttributeScopes.SpeechAttributes, T>) -> T { self[T.self] }
}
extension AttributedString {
  /// The words with the times at which they were said, which are spread evenly over what was heard.
  init(_ text: String, over seconds: Double, _ wanted: Set<SpeechTranscriber.ResultAttributeOption>) {
    self.init()
    let words = text.split(separator: " "), one = seconds / Double(max(1, words.count))
    func time(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: 1000) }
    for (i, word) in words.enumerated() {
      var piece = AttributedString((i > 0 ? " " : "") + word)
      if wanted.contains(.audioTimeRange) { piece[AttributeScopes.SpeechAttributes.TimeRangeAttribute.self] = CMTimeRange(start: time(Double(i) * one), end: time(Double(i + 1) * one)) }
      if wanted.contains(.transcriptionConfidence) { piece[AttributeScopes.SpeechAttributes.ConfidenceAttribute.self] = 1 }
      append(piece)
    }
  }
}
public struct AnalyzerInput: @unchecked Sendable { public let buffer: AVAudioPCMBuffer, bufferStartTime: CMTime?; public init(buffer: AVAudioPCMBuffer, bufferStartTime: CMTime? = nil) { self.buffer = buffer; self.bufferStartTime = bufferStartTime } }
public final class SpeechTranscriber: LocaleDependentSpeechModule, @unchecked Sendable {
  public enum TranscriptionOption: Hashable, Sendable, CaseIterable { case etiquetteReplacements }
  public enum ReportingOption: Hashable, Sendable, CaseIterable { case volatileResults, alternativeTranscriptions, fastResults, frequentFinalization }
  public enum ResultAttributeOption: Hashable, Sendable, CaseIterable { case audioTimeRange, transcriptionConfidence }
  public struct Preset: Hashable, Sendable {
    public var transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>
    public init(transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>) { self.transcriptionOptions = transcriptionOptions; self.reportingOptions = reportingOptions; self.attributeOptions = attributeOptions }
    private init(_ reporting: Set<ReportingOption>, _ attributes: Set<ResultAttributeOption> = []) { self.init(transcriptionOptions: [], reportingOptions: reporting, attributeOptions: attributes) }
    public static let transcription = Self([]), progressiveTranscription = Self([.volatileResults]), transcriptionWithAlternatives = Self([.alternativeTranscriptions]),
      timeIndexedTranscriptionWithAlternatives = Self([.alternativeTranscriptions], [.audioTimeRange]), timeIndexedProgressiveTranscription = Self([.volatileResults, .fastResults], [.audioTimeRange])
  }
  public struct Result: SpeechModuleResult, Sendable { public let text: AttributedString, isFinal: Bool, range: CMTimeRange; public var alternatives: [AttributedString] { [text] } }
  public static var isAvailable: Bool { said != nil }
  public static var supportedLocales: [Locale] { get async { said == nil ? [] : Array(SFSpeechRecognizer.supportedLocales()) } }
  public static var installedLocales: [Locale] { get async { await supportedLocales } }
  public static func supportedLocale(equivalentTo locale: Locale) async -> Locale? { let all = await supportedLocales; return all.first { $0.identifier(.bcp47) == locale.identifier(.bcp47) } ?? all.first { $0.language.languageCode == locale.language.languageCode } }
  public let results: AsyncThrowingStream<Result, any Error>
  private let out: AsyncThrowingStream<Result, any Error>.Continuation, partial: Bool, wanted: Set<ResultAttributeOption>
  public let selectedLocales: [Locale]
  public init(locale: Locale, transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>) { (results, out) = AsyncThrowingStream.makeStream(); selectedLocales = [locale]; partial = reportingOptions.contains(.volatileResults); wanted = attributeOptions }
  public convenience init(locale: Locale, preset: Preset) { self.init(locale: locale, transcriptionOptions: preset.transcriptionOptions, reportingOptions: preset.reportingOptions, attributeOptions: preset.attributeOptions) }
  public func _hear(_ sound: AsyncStream<Double>) async {
    guard let said else { return out.finish(throwing: missing("Speech recognition is not available. Set SIM_SPEECH to what it should hear")) }
    var words = parts(said).makeIterator(), any = false, seconds = 0.0
    func result(_ text: String, _ final: Bool) -> Result { Result(text: AttributedString(text, over: seconds, wanted), isFinal: final, range: CMTimeRange(start: .zero, duration: CMTime(seconds: seconds, preferredTimescale: 1000))) }
    for await more in sound { any = true; seconds += more; if partial, let next = words.next() { out.yield(result(next, false)) } }
    if any { out.yield(result(said, true)) }
    out.finish()
  }
}
public actor SpeechAnalyzer {
  public struct Options: Sendable { public let priority: TaskPriority, modelRetention: ModelRetention, ignoresResourceLimits: Bool; public init(priority: TaskPriority, modelRetention: ModelRetention, ignoresResourceLimits: Bool = false) { self.priority = priority; self.modelRetention = modelRetention; self.ignoresResourceLimits = ignoresResourceLimits }; public enum ModelRetention: Sendable, CaseIterable { case whileInUse, lingering, processLifetime } }
  public private(set) var modules: [any SpeechModule], context = AnalysisContext(), volatileRange: CMTimeRange?
  private var sound: [AsyncStream<Double>.Continuation]
  private var work: Task<Void, Never>?
  public init(modules: [any SpeechModule], options: Options? = nil) {
    self.modules = modules; sound = Self.connect(modules)
  }
  private static func connect(_ modules: [any SpeechModule]) -> [AsyncStream<Double>.Continuation] {
    modules.map { module in let (stream, one) = AsyncStream<Double>.makeStream(); Task { await module._hear(stream) }; return one }
  }
  @preconcurrency public init<S: AsyncSequence & Sendable>(inputSequence: S, modules: [any SpeechModule], options: Options? = nil, analysisContext: AnalysisContext = AnalysisContext(), volatileRangeChangedHandler: (@Sendable (CMTimeRange, Bool, Bool) -> Void)? = nil) where S.Element == AnalyzerInput {
    self.modules = modules; sound = Self.connect(modules); context = analysisContext; let sound = sound; work = Task { do { for try await input in inputSequence { for one in sound { one.yield(input.seconds) } } } catch {} }
  }
  @preconcurrency public init(inputAudioFile: AVAudioFile, modules: [any SpeechModule], options: Options? = nil, analysisContext: AnalysisContext = AnalysisContext(), finishAfterFile: Bool = false, volatileRangeChangedHandler: (@Sendable (CMTimeRange, Bool, Bool) -> Void)? = nil) async throws {
    self.modules = modules; sound = Self.connect(modules); context = analysisContext; try await start(inputAudioFile: inputAudioFile, finishAfterFile: finishAfterFile)
  }
  /// Modules that were there already go on. Those that are gone end.
  public func setModules(_ new: [any SpeechModule]) async throws {
    for (old, one) in zip(modules, sound) where !new.contains(where: { $0 === old }) { one.finish() }
    let kept = zip(modules, sound).map { ($0, $1) }; modules = new
    sound = new.map { module in kept.first { $0.0 === module }?.1 ?? Self.connect([module])[0] }
  }
  public func setContext(_ context: AnalysisContext) async throws { self.context = context }
  @preconcurrency public func setVolatileRangeChangedHandler(_ handler: (@Sendable (CMTimeRange, Bool, Bool) -> Void)?) {}
  /// A tick for each half second of the file
  public func analyzeSequence(from file: AVAudioFile) async throws -> CMTime? {
    let seconds = Double(file.length) / file.fileFormat.sampleRate; guard seconds > 0 else { return nil }
    for i in 0..<Int((seconds * 2).rounded(.up)) { for one in sound { one.yield(min(0.5, seconds - Double(i) / 2)) } }
    return CMTime(seconds: seconds, preferredTimescale: 600)
  }
  public func analyzeSequence<S: AsyncSequence & Sendable>(_ inputSequence: S) async throws -> CMTime? where S.Element == AnalyzerInput {
    var seconds = 0.0; for try await input in inputSequence { seconds += Double(input.buffer.frameLength) / input.buffer.format.sampleRate; for one in sound { one.yield(input.seconds) } }
    return seconds > 0 ? CMTime(seconds: seconds, preferredTimescale: 600) : nil
  }
  public func start(inputAudioFile: AVAudioFile, finishAfterFile: Bool = false) async throws { _ = try await analyzeSequence(from: inputAudioFile); if finishAfterFile { for one in sound { one.finish() } } }
  public func cancelAnalysis(before: CMTime) {}
  public func finalize(through: CMTime? = nil) async throws {}
  public func finalizeAndFinish(through: CMTime) async throws { for one in sound { one.finish() } }
  public func finish(after: CMTime) async throws { for one in sound { one.finish() } }
  public static func bestAvailableAudioFormat(compatibleWith modules: [any SpeechModule], considering: AVAudioFormat? = nil) async -> AVAudioFormat? { said == nil ? nil : AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true) }
  @preconcurrency public func prepareToAnalyze(in audioFormat: AVAudioFormat? = nil, withProgressReadyHandler: (@Sendable (Progress) -> Void)? = nil) async throws {}
  public func start<S: AsyncSequence & Sendable>(inputSequence: S) async throws where S.Element == AnalyzerInput {
    let sound = sound; work = Task { do { for try await input in inputSequence { for one in sound { one.yield(input.seconds) } } } catch {} }
  }
  public func finalizeAndFinishThroughEndOfInput() async throws { await work?.value; for one in sound { one.finish() } }
  public func cancelAndFinishNow() async { work?.cancel(); for one in sound { one.finish() } }
}
public final class AssetInstallationRequest: @unchecked Sendable { public let progress = Progress(totalUnitCount: 1); public func downloadAndInstall() async throws { progress.completedUnitCount = 1 } }
public final class AssetInventory: @unchecked Sendable {
  public enum Status: Int, Sendable { case unsupported, supported, downloading, installed }
  public static func status(forModules modules: [any SpeechModule]) async -> Status { said == nil ? .unsupported : .installed }
  public static func assetInstallationRequest(supporting modules: [any SpeechModule]) async throws -> AssetInstallationRequest? { nil }
}
