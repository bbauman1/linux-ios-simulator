@_exported import Foundation
import FoundationAdditions
import AVFoundation
import CoreML
import CoreMedia

// Apple's classifier of 303 sounds isn't here. A request for it recognizes silence, and otherwise hears what SIM_SOUNDS says:
//   SIM_SOUNDS="laughter:0.9,speech"          these sounds, wherever something can be heard
//   SIM_SOUNDS="dog_bark@2-4:0.8,speech@5-9"  only between these seconds
// An app's own model gets the sound that it asks for.

public protocol SNRequest: NSObjectProtocol {}
public protocol SNResult: NSObjectProtocol {}
public protocol SNResultsObserving: NSObjectProtocol {
  func request(_ request: any SNRequest, didProduce result: any SNResult)
  func request(_ request: any SNRequest, didFailWithError error: any Error)
  func requestDidComplete(_ request: any SNRequest)
}
extension SNResultsObserving {
  public func request(_ request: any SNRequest, didFailWithError error: any Error) {}
  public func requestDidComplete(_ request: any SNRequest) {}
}
public struct SNClassifierIdentifier: RawRepresentable, Hashable, Sendable {
  public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let version1 = Self(rawValue: "com.apple.SoundAnalysis.classifier.v1")
}
public enum SNTimeDurationConstraint: Sendable { case enumeratedDurations([CMTime]), durationRange(CMTimeRange) }

open class SNClassification: NSObject, @unchecked Sendable {
  public let identifier: String, confidence: Double
  init(_ identifier: String, _ confidence: Double) { self.identifier = identifier; self.confidence = confidence }
  open override var description: String { "\(identifier): \(confidence)" }
}
open class SNClassificationResult: NSObject, SNResult, @unchecked Sendable {
  /// The most likely comes first.
  public let classifications: [SNClassification], timeRange: CMTimeRange
  init(_ all: [SNClassification], _ timeRange: CMTimeRange) { classifications = all.sorted { $0.confidence > $1.confidence }; self.timeRange = timeRange }
  open func classification(forIdentifier identifier: String) -> SNClassification? { classifications.first { $0.identifier == identifier } }
}

struct Heard: Sendable {
  let name: String, confidence: Double, from: Double, to: Double
  static let all: [Heard] = (ProcessInfo.processInfo.environment["SIM_SOUNDS"] ?? "").split(separator: ",").map { one in
    let parts = one.split(separator: ":", maxSplits: 1), place = parts[0].split(separator: "@", maxSplits: 1), times = place.count > 1 ? place[1].split(separator: "-").compactMap { Double($0) } : []
    return Heard(name: place[0].trimmingCharacters(in: .whitespaces), confidence: parts.count > 1 ? Double(parts[1]) ?? 0.9 : 0.9, from: times.first ?? 0, to: times.count > 1 ? times[1] : .infinity)
  }
}
open class SNClassifySoundRequest: NSObject, SNRequest, @unchecked Sendable {
  let model: MLModel?, input: String, room: Int
  private let lock = NSLock(); private var overlap = 0.5, window = CMTime(value: 3, timescale: 1)
  /// The names that the built-in classifier knows here. Apple's knows 303.
  private static let common = ["silence", "speech", "whispering", "laughter", "baby_laughter", "crying_sobbing", "baby_crying", "shout", "screaming", "cough", "sneeze", "snoring", "breathing", "singing", "whistling", "finger_snapping", "clapping", "applause", "cheering", "crowd", "chatter", "music", "guitar", "piano", "drum", "violin_fiddle", "dog", "dog_bark", "cat", "cat_meow", "bird", "bird_chirp_tweet", "rooster_crow", "insect", "rain", "thunder", "wind", "ocean", "water_tap_faucet", "fire_crackle", "car_horn", "car_passing_by", "siren", "train", "airplane", "helicopter", "motorcycle", "bicycle_bell", "door_bell", "door_slam", "knock", "telephone_bell_ringing", "alarm_clock", "smoke_detector", "typing", "vacuum_cleaner", "glass_breaking", "gunshot_gunfire", "fireworks"]
  public init(mlModel: MLModel) throws {
    guard let first = mlModel.modelDescription.inputDescriptionsByName.values.first(where: { $0.type == .multiArray }), mlModel.modelDescription.predictedFeatureName != nil else { throw SNError(.invalidModel, userInfo: [NSLocalizedDescriptionKey: "The model doesn't classify sounds"]) }
    model = mlModel; input = first.name; room = 15_600; super.init(); window = CMTime(value: 15_600, timescale: 16_000)
  }
  public init(classifierIdentifier: SNClassifierIdentifier) throws { guard classifierIdentifier == .version1 else { throw SNError(.unknownError, userInfo: [NSLocalizedDescriptionKey: "There is no classifier called \(classifierIdentifier.rawValue)"]) }; model = nil; input = ""; room = 0 }
  open var knownClassifications: [String] { model.map { ($0.modelDescription.classLabels ?? []).map { "\($0)" } } ?? Self.common + Heard.all.map(\.name).filter { !Self.common.contains($0) } }
  open var overlapFactor: Double { get { lock.withLock { overlap } } set { lock.withLock { overlap = min(max(newValue, 0), 0.99) } } }
  open var windowDurationConstraint: SNTimeDurationConstraint { model == nil ? .durationRange(CMTimeRange(start: CMTime(value: 1, timescale: 2), end: CMTime(value: 15, timescale: 1))) : .enumeratedDurations([CMTime(value: 15_600, timescale: 16_000)]) }
  /// The nearest length that the classifier takes
  open var windowDuration: CMTime {
    get { lock.withLock { window } }
    set { guard newValue.isNumeric else { return }; switch windowDurationConstraint { case .durationRange(let range): lock.withLock { window = CMTimeMinimum(CMTimeMaximum(newValue, range.start), range.end) }; case .enumeratedDurations(let all): lock.withLock { window = all[0] } } }
  }
  func classify(_ sound: ArraySlice<Float>, _ rate: Double, _ start: Int) throws -> [SNClassification] {
    if let model {
      let array = try MLMultiArray(shape: [NSNumber(value: room)], dataType: .float32), to = array.dataPointer.assumingMemoryBound(to: Float.self), step = rate / 16_000
      // Each value is the mean of what falls on it, or lies between two.
      for i in 0..<room {
        let at = Double(i) * step, low = sound.startIndex + Int(at); guard low < sound.endIndex else { break }
        if step > 1 { let high = min(sound.endIndex, max(low + 1, sound.startIndex + Int(at + step))); to[i] = sound[low..<high].reduce(0, +) / Float(high - low) }
        else { let next = min(low + 1, sound.endIndex - 1), part = Float(at - at.rounded(.down)); to[i] = sound[low] * (1 - part) + sound[next] * part }
      }
      let made = try model.prediction(from: MLDictionaryFeatureProvider(dictionary: [input: MLFeatureValue(multiArray: array)])), about = model.modelDescription
      if let name = about.predictedProbabilitiesName, let all = made.featureValue(for: name)?.dictionaryValue, !all.isEmpty { return all.map { SNClassification("\($0.key)", $0.value.doubleValue) } }
      return about.predictedFeatureName.flatMap { made.featureValue(for: $0) }.map { [SNClassification($0.type == .int64 ? "\($0.int64Value)" : $0.stringValue, 1)] } ?? []
    }
    let from = Double(start) / rate, to = from + Double(sound.count) / rate, loud = sound.isEmpty ? 0 : (sound.reduce(0) { $0 + $1 * $1 } / Float(sound.count)).squareRoot(), isSilent = loud < 0.0005  // -66 dB
    var all: [String: Double] = Dictionary(uniqueKeysWithValues: knownClassifications.map { ($0, 0) }); if isSilent { all["silence"] = 0.98 }
    else { if Heard.all.isEmpty { simulatorHint("SIM_SOUNDS", "Sound Analysis hears only silence. Start the app with SIM_SOUNDS=<names>, such as laughter,speech, to let it hear them.") }; for one in Heard.all where one.from < to && one.to > from { all[one.name] = max(all[one.name] ?? 0, one.confidence) } }
    return all.map { SNClassification($0.key, $0.value) }
  }
}

/// Cuts a sound into windows for each request.
private final class Cutter {
  private final class Job { let request: any SNRequest, observer: Weak; var start: Int, isOver = false; init(_ r: any SNRequest, _ o: any SNResultsObserving, _ s: Int) { request = r; observer = Weak(value: o); start = s } }
  private struct Weak { weak var value: (any SNResultsObserving)? }
  let rate: Double; private let lock = NSRecursiveLock(); private var jobs: [Job] = [], sound: [Float] = [], first: Int?, isOver = false
  init(_ rate: Double) { self.rate = rate }
  func add(_ request: any SNRequest, _ observer: any SNResultsObserving) throws { guard request is SNClassifySoundRequest else { throw SNError(.operationFailed) }; lock.withLock { jobs.removeAll { $0.request === request }; jobs.append(Job(request, observer, (first ?? 0) + sound.count)) } }
  func remove(_ request: (any SNRequest)?) { lock.withLock { jobs.removeAll { request == nil || $0.request === request } } }
  func hear(_ new: [Float], at place: Int?) {
    lock.withLock {
      if isOver { return }
      // A jump begins anew. Requests that wait for sound start with what comes first.
      if let place, first == nil || place != first! + sound.count { first = place; sound = []; for job in jobs { job.start = place } } else if first == nil { first = 0 }
      sound += new; work(last: false); let needed = jobs.map(\.start).min() ?? first! + sound.count, old = min(sound.count, max(0, needed - first!)); if old > 0 { sound.removeFirst(old); first! += old }
    }
  }
  func end() { lock.withLock { if isOver { return }; isOver = true; work(last: true); for job in jobs where !job.isOver { job.observer.value?.requestDidComplete(job.request) } } }
  private func work(last: Bool) {
    guard let first else { return }
    for job in jobs where !job.isOver {
      guard let request = job.request as? SNClassifySoundRequest else { continue }; let size = max(1, Int(request.windowDuration.seconds * rate)), step = max(1, Int(Double(size) * (1 - request.overlapFactor)))
      while first + sound.count - job.start >= size, jobs.contains(where: { $0 === job }) {
        let from = job.start - first
        do { let made = SNClassificationResult(try request.classify(sound[from..<from + size], rate, job.start), CMTimeRange(start: CMTime(value: CMTimeValue(job.start), timescale: CMTimeScale(rate)), duration: CMTime(value: CMTimeValue(size), timescale: CMTimeScale(rate)))); job.observer.value?.request(request, didProduce: made) }
        catch { job.isOver = true; job.observer.value?.request(request, didFailWithError: error); break }
        job.start += step
      }
    }
  }
}
/// All channels together
private func mono(_ buffer: AVAudioPCMBuffer) -> [Float]? {
  let n = Int(buffer.frameLength), channels = Int(buffer.format.channelCount), step = buffer.stride; guard channels > 0 else { return nil }; var all = [Float](repeating: 0, count: n)
  if let data = buffer.floatChannelData { for c in 0..<channels { for i in 0..<n { all[i] += data[c][i * step] } } }
  else if let data = buffer.int16ChannelData { for c in 0..<channels { for i in 0..<n { all[i] += Float(data[c][i * step]) / 32768 } } }
  else if let data = buffer.int32ChannelData { for c in 0..<channels { for i in 0..<n { all[i] += Float(data[c][i * step]) / 2_147_483_648 } } } else { return nil }
  if channels > 1 { for i in 0..<n { all[i] /= Float(channels) } }; return all
}

open class SNAudioStreamAnalyzer: NSObject, @unchecked Sendable {
  private let cutter: Cutter
  public init(format: AVAudioFormat) { cutter = Cutter(format.sampleRate) }
  open func add(_ request: any SNRequest, withObserver observer: any SNResultsObserving) throws { try cutter.add(request, observer) }
  open func remove(_ request: any SNRequest) { cutter.remove(request) }
  open func removeAllRequests() { cutter.remove(nil) }
  open func analyze(_ audioBuffer: AVAudioBuffer, atAudioFramePosition position: AVAudioFramePosition) { guard let buffer = audioBuffer as? AVAudioPCMBuffer, let sound = mono(buffer) else { return }; cutter.hear(sound, at: Int(position)) }
  open func completeAnalysis() { cutter.end() }
}
open class SNAudioFileAnalyzer: NSObject, @unchecked Sendable {
  private let file: AVAudioFile, cutter: Cutter, lock = NSLock(); private var isCancelled = false
  public init(url: URL) throws { do { file = try AVAudioFile(forReading: url) } catch { throw SNError(.invalidFile, userInfo: [NSLocalizedDescriptionKey: "\(url.lastPathComponent) can't be read as a sound"]) }; cutter = Cutter(file.processingFormat.sampleRate) }
  open func add(_ request: any SNRequest, withObserver observer: any SNResultsObserving) throws { try cutter.add(request, observer) }
  open func remove(_ request: any SNRequest) { cutter.remove(request) }
  open func removeAllRequests() { cutter.remove(nil) }
  private func run() -> Bool {
    file.framePosition = 0; guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 1 << 15) else { return false }
    while file.framePosition < file.length { if lock.withLock({ isCancelled }) { return false }; do { try file.read(into: buffer) } catch { return false }; guard buffer.frameLength > 0, let sound = mono(buffer) else { break }; cutter.hear(sound, at: nil) }
    cutter.end(); return true
  }
  /// Comes back when the whole file is done.
  open func analyze() { _ = run() }
  @preconcurrency open func analyze(completionHandler: (@Sendable (Bool) -> Void)? = nil) { DispatchQueue.global().async { let done = self.run(); completionHandler?(done) } }
  @discardableResult open func analyze() async -> Bool { await withTaskCancellationHandler { await withCheckedContinuation { done in analyze { done.resume(returning: $0) } } } onCancel: { cancelAnalysis() } }
  open func cancelAnalysis() { lock.withLock { isCancelled = true } }
}

public let SNErrorDomain = "com.apple.SoundAnalysis"
public struct SNError: CustomNSError, LocalizedError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknownError = 1, operationFailed, invalidFormat, invalidModel, invalidFile }
  public let code: Code, userInfo: [String: String]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { SNErrorDomain }
  public var errorCode: Int { code.rawValue }; public var errorUserInfo: [String: Any] { userInfo }; public var errorDescription: String? { userInfo[NSLocalizedDescriptionKey] }
  public static var unknownError: Code { .unknownError }
  public static var operationFailed: Code { .operationFailed }
  public static var invalidFormat: Code { .invalidFormat }
  public static var invalidModel: Code { .invalidModel }
  public static var invalidFile: Code { .invalidFile }
}
