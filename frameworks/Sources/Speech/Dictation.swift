import CoreMedia
import Foundation

public protocol LocaleDependentSpeechModule: SpeechModule {
  var selectedLocales: [Locale] { get }
  static var supportedLocales: [Locale] { get async }
  static func supportedLocale(equivalentTo locale: Locale) async -> Locale?
}

/// Hears the same words as `SpeechTranscriber`, with the options of the keyboard's dictation.
public final class DictationTranscriber: LocaleDependentSpeechModule, @unchecked Sendable {
  public struct ContentHint: Hashable, Sendable {
    private let name: String; private init(_ name: String) { self.name = name }
    public static let shortForm = Self("shortForm"), farField = Self("farField"), atypicalSpeech = Self("atypicalSpeech")
    public static func customizedLanguage(modelConfiguration: SFSpeechLanguageModel.Configuration) -> Self { .init("customizedLanguage") }
  }
  public enum TranscriptionOption: Hashable, Sendable, CaseIterable { case punctuation, emoji, etiquetteReplacements }
  public enum ReportingOption: Hashable, Sendable, CaseIterable { case volatileResults, alternativeTranscriptions, frequentFinalization }
  public enum ResultAttributeOption: Hashable, Sendable, CaseIterable { case audioTimeRange, transcriptionConfidence }
  public struct Preset: Hashable, Sendable {
    public var contentHints: Set<ContentHint>, transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>
    public init(contentHints: Set<ContentHint>, transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>) { self.contentHints = contentHints; self.transcriptionOptions = transcriptionOptions; self.reportingOptions = reportingOptions; self.attributeOptions = attributeOptions }
    private init(_ hints: Set<ContentHint>, _ options: Set<TranscriptionOption>, _ reporting: Set<ReportingOption> = [], _ attributes: Set<ResultAttributeOption> = []) { self.init(contentHints: hints, transcriptionOptions: options, reportingOptions: reporting, attributeOptions: attributes) }
    public static let phrase = Self([.shortForm], []), shortDictation = Self([.shortForm], [.punctuation]), progressiveShortDictation = Self([.shortForm], [.punctuation], [.volatileResults, .frequentFinalization])
    public static let longDictation = Self([], [.punctuation]), progressiveLongDictation = Self([], [.punctuation], [.volatileResults]), timeIndexedLongDictation = Self([], [.punctuation], [], [.audioTimeRange])
  }
  public struct Result: SpeechModuleResult, Sendable { public let text: AttributedString, isFinal: Bool, range: CMTimeRange; public var alternatives: [AttributedString] { [text] } }
  public static var supportedLocales: [Locale] { get async { await SpeechTranscriber.supportedLocales } }
  public static var installedLocales: [Locale] { get async { await SpeechTranscriber.installedLocales } }
  public static func supportedLocale(equivalentTo locale: Locale) async -> Locale? { await SpeechTranscriber.supportedLocale(equivalentTo: locale) }

  public let selectedLocales: [Locale], results: AsyncThrowingStream<Result, any Error>
  private let out: AsyncThrowingStream<Result, any Error>.Continuation, inner: SpeechTranscriber
  public init(locale: Locale, contentHints: Set<ContentHint>, transcriptionOptions: Set<TranscriptionOption>, reportingOptions: Set<ReportingOption>, attributeOptions: Set<ResultAttributeOption>) {
    selectedLocales = [locale]; (results, out) = AsyncThrowingStream.makeStream()
    inner = SpeechTranscriber(locale: locale, transcriptionOptions: [], reportingOptions: reportingOptions.contains(.volatileResults) ? [.volatileResults] : [], attributeOptions: Set(attributeOptions.map { $0 == .audioTimeRange ? .audioTimeRange : .transcriptionConfidence }))
  }
  public convenience init(locale: Locale, preset: Preset) { self.init(locale: locale, contentHints: preset.contentHints, transcriptionOptions: preset.transcriptionOptions, reportingOptions: preset.reportingOptions, attributeOptions: preset.attributeOptions) }
  public func _hear(_ sound: AsyncStream<Double>) async {
    async let hearing: Void = inner._hear(sound)
    do { for try await one in inner.results { out.yield(Result(text: one.text, isFinal: one.isFinal, range: one.range)) }; out.finish() } catch { out.finish(throwing: error) }
    await hearing
  }
}

/// Every piece of sound counts as speech while SIM_SPEECH says that there is some.
public final class SpeechDetector: SpeechModule, @unchecked Sendable {
  public enum SensitivityLevel: Int, Sendable, CaseIterable { case low, medium, high }
  public struct DetectionOptions: Hashable, Sendable { public let sensitivityLevel: SensitivityLevel; public init(sensitivityLevel: SensitivityLevel) { self.sensitivityLevel = sensitivityLevel } }
  public struct Result: SpeechModuleResult, Sendable { public let speechDetected: Bool, range: CMTimeRange; public var isFinal: Bool { true } }
  public let results: AsyncThrowingStream<Result, any Error>
  private let out: AsyncThrowingStream<Result, any Error>.Continuation, reports: Bool
  public init(detectionOptions: DetectionOptions, reportResults: Bool) { (results, out) = AsyncThrowingStream.makeStream(); reports = reportResults }
  public convenience init() { self.init(detectionOptions: .init(sensitivityLevel: .medium), reportResults: false) }
  public func _hear(_ sound: AsyncStream<Double>) async {
    let speaks = await SpeechTranscriber.isAvailable; for await _ in sound where reports { out.yield(Result(speechDetected: speaks, range: CMTimeRange(start: .zero, duration: .zero))) }; out.finish()
  }
}
