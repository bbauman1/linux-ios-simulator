// The names of Apple's MusicUnderstanding, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreMedia
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("MusicUnderstanding: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MusicUnderstandingSession: NSObject, @unchecked Sendable {
  public var loudnessResults: some Sendable & AsyncSequence<LoudnessResult, any Error> { AsyncThrowingStream<LoudnessResult, any Error> { $0.finish() } }
  public convenience init<Provider>(audioProvider: Provider) { self.init() }
  public convenience init(asset: any AVAsset & Sendable) async throws { self.init() }
  open func analyze() async throws -> MusicUnderstandingSession.SessionResult { throw _unavailable() }
  open func analyze(for a: Set<AnalysisType>) async throws -> MusicUnderstandingSession.SessionResult { throw _unavailable() }
  open func cancel() async {  }
}
extension MusicUnderstandingSession { public struct SessionResult: @unchecked Sendable, Codable {
  public var instrumentActivity: InstrumentActivityResult? = nil
  public var key: KeyResult? = nil
  public var loudness: LoudnessResult? = nil
  public var pace: PaceResult? = nil
  public var rhythm: RhythmResult? = nil
  public var structure: StructureResult? = nil
  init() {}
} }
extension MusicUnderstandingSession { public struct RangedValue: Codable, @unchecked Sendable {
  private var _range: CMTimeRange?; public var range: CMTimeRange { get { _range ?? CMTimeRange(start: .zero, duration: .zero) } set { _range = newValue } }
  init() {}
} }
extension MusicUnderstandingSession { public struct TimedValue: Codable, @unchecked Sendable {
  public var time: CMTime = .invalid
  init() {}
} }
public struct RhythmResult: @unchecked Sendable, Codable {
  public var bars: [CMTime] = []
  public var beats: [CMTime] = []
  public var beatsPerMinute: Float? = nil
  init() {}
}
public struct KeyResult: @unchecked Sendable, Codable {
  init() {}
}
extension KeyResult { public struct KeySignature: @unchecked Sendable, Codable {
  public var mode: KeyResult.Mode = .major
  public var tonic: KeyResult.Tonic = .a
  init() {}
} }
extension KeyResult { public enum Mode: String, Sendable, Codable {
  case major
  case minor
} }
extension KeyResult { public enum Tonic: String, Sendable, Codable {
  case a
  case aFlat
  case aSharp
  case b
  case bFlat
  case c
  case cSharp
  case d
  case dFlat
  case dSharp
  case e
  case eFlat
  case f
  case fSharp
  case g
  case gFlat
  case gSharp
} }
public struct LoudnessResult: @unchecked Sendable, Codable {
  init() {}
}
public struct PaceResult: @unchecked Sendable, Codable {
  init() {}
}
public struct StructureResult: @unchecked Sendable, Codable {
  public var phrases: [CMTimeRange] = []
  public var sections: [CMTimeRange] = []
  public var segments: [CMTimeRange] = []
  init() {}
}
public struct InstrumentActivityResult: @unchecked Sendable, Codable {
  public var ranges: [InstrumentActivityResult.Instrument : [CMTimeRange]] = [:]
  init() {}
}
extension InstrumentActivityResult { public struct Instrument: Hashable, @unchecked Sendable, Codable {
  private var _which = ""
  public var rawValue: String = ""
  public static var bass: InstrumentActivityResult.Instrument { var it = Instrument(); it._which = "bass"; return it }
  public static var drum: InstrumentActivityResult.Instrument { var it = Instrument(); it._which = "drum"; return it }
  public static var other: InstrumentActivityResult.Instrument { var it = Instrument(); it._which = "other"; return it }
  public static var vocal: InstrumentActivityResult.Instrument { var it = Instrument(); it._which = "vocal"; return it }
  init() {}
} }
public struct AnalysisType: Hashable, @unchecked Sendable, Codable {
  private var _which = ""
  public static var key: AnalysisType { var it = AnalysisType(); it._which = "key"; return it }
  public static var instrumentActivity: AnalysisType { var it = AnalysisType(); it._which = "instrumentActivity"; return it }
  public static var loudness: AnalysisType { var it = AnalysisType(); it._which = "loudness"; return it }
  public static var pace: AnalysisType { var it = AnalysisType(); it._which = "pace"; return it }
  public var rawValue: String = ""
  public static var rhythm: AnalysisType { var it = AnalysisType(); it._which = "rhythm"; return it }
  public static var structure: AnalysisType { var it = AnalysisType(); it._which = "structure"; return it }
  init() {}
}
public enum MusicUnderstandingError: Swift.Error, Sendable {
  case emptyAnalysisSet
  case internalError
  case invalidAsset
  case sessionInProgress
  case hasProtectedContent
}
