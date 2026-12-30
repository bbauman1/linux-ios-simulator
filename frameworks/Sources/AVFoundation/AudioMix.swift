import CoreImage
import Foundation

// Volumes of an asset's tracks over time, for players, readers and exports

open class AVAudioMixInputParameters: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  var id = kCMPersistentTrackID_Invalid, volumes = AVVideoCompositionLayerInstruction.Ramps<Float>(), algorithm: AVAudioTimePitchAlgorithm?
  public override init() { super.init() }
  open var trackID: CMPersistentTrackID { id }
  open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm? { algorithm }
  open func getVolumeRamp(for t: CMTime, startVolume s: UnsafeMutablePointer<Float>?, endVolume e: UnsafeMutablePointer<Float>?, timeRange r: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let v = volumes.at(t) else { return false }; s?.pointee = v.start; e?.pointee = v.end; r?.pointee = v.range; return true
  }
  func volume(at t: Double) -> Float { volumes.value(CMTime(seconds: t, preferredTimescale: 90000)) { $0 + ($1 - $0) * Float($2) } ?? 1 }
  /// The same for ffmpeg, whose clock starts at `start`
  func expression(from start: Double) -> String {
    var text = "1"
    for r in volumes.all {
      let a = r.range.start.seconds - start, d = r.range.duration.isNumeric ? r.range.duration.seconds : 0
      let during = d > 0 ? "if(lt(t,\(a + d)),\(r.start)+(\(r.end - r.start))*(t-(\(a)))/\(d),\(r.end))" : "\(r.end)"
      text = "if(lt(t,\(a)),\(text),\(during))"
    }
    return text
  }
  fileprivate func fill(_ o: AVAudioMixInputParameters) -> AVAudioMixInputParameters { o.id = id; o.volumes = volumes; o.algorithm = algorithm; return o }
  open func copy(with zone: NSZone? = nil) -> Any { fill(AVAudioMixInputParameters()) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { fill(AVMutableAudioMixInputParameters()) }
}
open class AVMutableAudioMixInputParameters: AVAudioMixInputParameters, @unchecked Sendable {
  public convenience init(track: AVAssetTrack?) { self.init(); id = track?.trackID ?? kCMPersistentTrackID_Invalid }
  open override var trackID: CMPersistentTrackID { get { id } set { id = newValue } }
  open override var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm? { get { algorithm } set { algorithm = newValue } }
  open func setVolume(_ v: Float, at t: CMTime) { volumes.add(CMTimeRange(start: t, duration: .zero), v, v) }
  open func setVolumeRamp(fromStartVolume s: Float, toEndVolume e: Float, timeRange r: CMTimeRange) { volumes.add(r, s, e) }
}
open class AVAudioMix: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  fileprivate var held: [AVAudioMixInputParameters] = []
  public override init() { super.init() }
  open var inputParameters: [AVAudioMixInputParameters] { held }
  func volume(of track: CMPersistentTrackID, at t: Double) -> Float { held.first { $0.id == track }?.volume(at: t) ?? 1 }
  func expression(_ track: CMPersistentTrackID, from start: Double) -> String { held.first { $0.id == track }?.expression(from: start) ?? "1" }
  /// ffmpeg's arguments for an export, which takes the first sound track
  func filters(_ info: Probe, from start: Double, input: Int = 0) -> [String] {
    guard let t = info.tracks.first(where: { $0.kind == .audio }), held.contains(where: { $0.id == t.id }) else { return [] }
    return (input > 0 ? ["-map", "\(input):a:0"] : []) + ["-af", "asetnsamples=n=64:p=0,volume='\(expression(t.id, from: start))':eval=frame"]
  }
  open func copy(with zone: NSZone? = nil) -> Any { let m = AVAudioMix(); m.held = held; return m }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { let m = AVMutableAudioMix(); m.held = held; return m }
}
open class AVMutableAudioMix: AVAudioMix, @unchecked Sendable {
  open override var inputParameters: [AVAudioMixInputParameters] { get { held } set { held = newValue.map { $0.copy() as! AVAudioMixInputParameters } } }
}

/// Several sound tracks as one
open class AVAssetReaderAudioMixOutput: AVAssetReaderOutput, @unchecked Sendable {
  public let audioTracks: [AVAssetTrack], audioSettings: [String: Any]?
  open var audioMix: AVAudioMix?, audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.spectral
  private let inner: AVAssetReaderTrackOutput?
  open override var mediaType: AVMediaType { .audio }
  public init(audioTracks: [AVAssetTrack], audioSettings: [String: Any]?) {
    self.audioTracks = audioTracks; self.audioSettings = audioSettings; inner = audioTracks.first.map { AVAssetReaderTrackOutput(track: $0, outputSettings: audioSettings) }
  }
  override func begin(_ url: URL, _ start: Double, _ end: Double) -> Bool {
    guard let inner else { return false }
    inner.reader = reader; inner.mixing = audioTracks.map { (Int($0.trackID) - 1, audioMix?.expression($0.trackID, from: 0) ?? "1") }
    return inner.begin(url, start, end)
  }
  override func stop() { inner?.stop() }
  open override func copyNextSampleBuffer() -> CMSampleBuffer? {
    guard let s = inner?.copyNextSampleBuffer() else { isDone = true; reader?.ended(); return nil }
    return s
  }
}
/// The frames of a composition, one after the other
open class AVAssetReaderVideoCompositionOutput: AVAssetReaderOutput, @unchecked Sendable {
  public let videoTracks: [AVAssetTrack], videoSettings: [String: Any]?
  open var videoComposition: AVVideoComposition?
  open var customVideoCompositor: (any AVVideoCompositing)? { composer?.custom ?? made() }
  private var composer: Composer?, process: Process?, out: FileHandle?, from = 0.0, count = 0
  private static let converter = CIContext()
  public init(videoTracks: [AVAssetTrack], videoSettings: [String: Any]?) { self.videoTracks = videoTracks; self.videoSettings = videoSettings }
  private func made() -> (any AVVideoCompositing)? { if composer == nil, let c = videoComposition, let a = videoTracks.first?.asset { composer = Composer(c, a) }; return composer?.custom }
  override func begin(_ url: URL, _ start: Double, _ end: Double) -> Bool {
    _ = made()
    guard let c = composer else { return false }
    let a = ["-v", "error"] + (c.upright ? [] : ["-noautorotate"]) + ["-ss", String(start)] + (end < .infinity ? ["-t", String(end - start)] : []) + Media.source(url)
      + ["-an", "-vf", "fps=\(c.rate),scale=\(c.size.0):\(c.size.1):out_range=\(c.kind.full ? "full" : "limited")", "-pix_fmt", c.kind.name, "-f", "rawvideo", "pipe:1"]
    guard let (p, o) = Media.start("ffmpeg", a) else { return false }
    process = p; out = o; from = start; count = 0; return true
  }
  override func stop() { process?.terminate() }
  open override func copyNextSampleBuffer() -> CMSampleBuffer? {
    guard !isDone, let reader, reader.status == .reading, let c = composer, let out else { return nil }
    guard let data = Media.read(out, c.kind.bytes(c.size.0, c.size.1)) else { isDone = true; process?.waitUntilExit(); reader.ended(); return nil }
    do {
      let at = from + Double(count) / c.rate
      count += 1
      guard let b = try c.frame(data, at: at).map(wanted), let format = try? CMFormatDescription(imageBuffer: b) else { throw AVError(.unknown) }
      return try CMSampleBuffer(imageBuffer: b, formatDescription: format, sampleTiming: CMSampleTimingInfo(duration: CMTime(seconds: 1 / c.rate, preferredTimescale: 90000), presentationTimeStamp: CMTime(seconds: at, preferredTimescale: 90000), decodeTimeStamp: .invalid))
    } catch { reader.finish(.failed, error); return nil }
  }
  /// In the format that the settings ask for
  private func wanted(_ b: CVPixelBuffer) -> CVPixelBuffer {
    guard let type = number(videoSettings?[kCVPixelBufferPixelFormatTypeKey as String]).map({ OSType($0) }), type != CVPixelBufferGetPixelFormatType(b), PixelKind.of(type) != nil else { return b }
    var made: CVPixelBuffer?
    guard CVPixelBufferCreate(nil, CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b), type, nil, &made) == kCVReturnSuccess, let made else { return b }
    Self.converter.render(CIImage(cvPixelBuffer: b), to: made); return made
  }
}
