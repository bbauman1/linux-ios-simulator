import CoreGraphics
import Foundation

// How a movie's tracks are put together: size, frame rate, place and turn of the picture, and volumes.
// AVAssetReader's composition outputs follow these. Players and export sessions only keep them.

public protocol AVVideoCompositionInstructionProtocol: NSObjectProtocol {
  var timeRange: CMTimeRange { get }
  var enablePostProcessing: Bool { get }
  var containsTweening: Bool { get }
  var requiredSourceTrackIDs: [NSValue]? { get }
  var passthroughTrackID: CMPersistentTrackID { get }
}
open class AVVideoCompositionLayerInstruction: NSObject, NSCopying, @unchecked Sendable {
  open var trackID: CMPersistentTrackID { track }
  fileprivate var track = CMPersistentTrackID(0)
  fileprivate var transforms: [(CMTimeRange, CGAffineTransform, CGAffineTransform)] = [], opacities: [(CMTimeRange, Float, Float)] = [], crops: [(CMTimeRange, CGRect, CGRect)] = []
  /// The picture's place when the movie starts. Later changes aren't drawn.
  var transform: CGAffineTransform { transforms.first?.1 ?? .identity }
  public override required init() {}
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.track = track; c.transforms = transforms; c.opacities = opacities; c.crops = crops; return c }
  open func getTransformRamp(for time: CMTime, start: UnsafeMutablePointer<CGAffineTransform>?, end: UnsafeMutablePointer<CGAffineTransform>?, timeRange: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let r = transforms.last(where: { $0.0.start <= time }) else { return false }
    timeRange?.pointee = r.0; start?.pointee = r.1; end?.pointee = r.2; return true
  }
  open func getOpacityRamp(for time: CMTime, startOpacity: UnsafeMutablePointer<Float>?, endOpacity: UnsafeMutablePointer<Float>?, timeRange: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let r = opacities.last(where: { $0.0.start <= time }) else { return false }
    timeRange?.pointee = r.0; startOpacity?.pointee = r.1; endOpacity?.pointee = r.2; return true
  }
}
open class AVMutableVideoCompositionLayerInstruction: AVVideoCompositionLayerInstruction, @unchecked Sendable {
  override open var trackID: CMPersistentTrackID { get { track } set { track = newValue } }
  public required init() {}
  public convenience init(assetTrack: AVAssetTrack) { self.init(); track = assetTrack.trackID }
  open func setTransform(_ t: CGAffineTransform, at time: CMTime) { transforms.append((CMTimeRange(start: time, duration: .positiveInfinity), t, t)) }
  open func setTransformRamp(fromStart a: CGAffineTransform, toEnd b: CGAffineTransform, timeRange: CMTimeRange) { transforms.append((timeRange, a, b)) }
  open func setOpacity(_ o: Float, at time: CMTime) { opacities.append((CMTimeRange(start: time, duration: .positiveInfinity), o, o)) }
  open func setOpacityRamp(fromStartOpacity a: Float, toEndOpacity b: Float, timeRange: CMTimeRange) { opacities.append((timeRange, a, b)) }
  open func setCropRectangle(_ r: CGRect, at time: CMTime) { crops.append((CMTimeRange(start: time, duration: .positiveInfinity), r, r)) }
  open func setCropRectangleRamp(fromStartCropRectangle a: CGRect, toEndCropRectangle b: CGRect, timeRange: CMTimeRange) { crops.append((timeRange, a, b)) }
}
open class AVVideoCompositionInstruction: NSObject, NSCopying, AVVideoCompositionInstructionProtocol, @unchecked Sendable {
  fileprivate var range = CMTimeRange.zero, layers: [AVVideoCompositionLayerInstruction] = [], color: CGColor?, processing = true
  open var timeRange: CMTimeRange { range }
  open var layerInstructions: [AVVideoCompositionLayerInstruction] { layers }
  open var backgroundColor: CGColor? { color }
  open var enablePostProcessing: Bool { processing }
  open var containsTweening: Bool { true }
  open var requiredSourceTrackIDs: [NSValue]? { nil }
  open var passthroughTrackID: CMPersistentTrackID { 0 }
  public override required init() {}
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.range = range; c.layers = layers; c.color = color; c.processing = processing; return c }
}
open class AVMutableVideoCompositionInstruction: AVVideoCompositionInstruction, @unchecked Sendable {
  override open var timeRange: CMTimeRange { get { range } set { range = newValue } }
  override open var layerInstructions: [AVVideoCompositionLayerInstruction] { get { layers } set { layers = newValue } }
  override open var backgroundColor: CGColor? { get { color } set { color = newValue } }
  override open var enablePostProcessing: Bool { get { processing } set { processing = newValue } }
}
open class AVVideoComposition: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  fileprivate struct Values { var frame = CMTime.zero, size = CGSize.zero, scale: Float = 1, instructions: [any AVVideoCompositionInstructionProtocol] = [], primaries: String?, transfer: String?, matrix: String? }
  fileprivate var values = Values()
  open var frameDuration: CMTime { values.frame }
  open var renderSize: CGSize { values.size }
  open var renderScale: Float { values.scale }
  open var instructions: [any AVVideoCompositionInstructionProtocol] { values.instructions }
  open var colorPrimaries: String? { values.primaries }
  open var colorTransferFunction: String? { values.transfer }
  open var colorYCbCrMatrix: String? { values.matrix }
  public override required init() {}
  /// The asset's first video track, upright
  public convenience init(propertiesOf asset: AVAsset) {
    self.init()
    guard let t = asset.tracks(withMediaType: .video).first else { return }
    let box = CGRect(origin: .zero, size: t.naturalSize).applying(t.preferredTransform)
    values.size = CGSize(width: abs(box.width), height: abs(box.height))
    values.frame = CMTime(value: 1, timescale: Int32(max(1, t.nominalFrameRate > 0 ? t.nominalFrameRate.rounded() : 30)))
    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: t), all = AVMutableVideoCompositionInstruction()
    layer.setTransform(t.preferredTransform.concatenating(CGAffineTransform(translationX: -box.minX, y: -box.minY)), at: .zero)
    all.timeRange = CMTimeRange(start: .zero, duration: asset.duration); all.layerInstructions = [layer]; values.instructions = [all]
  }
  open func copy(with zone: NSZone? = nil) -> Any { let c = AVVideoComposition(); c.values = values; return c }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { let c = AVMutableVideoComposition(); c.values = values; return c }

  /// ffmpeg's filters for the first layer. Turns by a quarter, flips, moves and sizes are drawn, other turns are left out.
  func filters(_ track: AVAssetTrack) -> [String] {
    let layers = (instructions.first as? AVVideoCompositionInstruction)?.layerInstructions ?? []
    let t = (layers.first { $0.trackID == track.trackID } ?? layers.first)?.transform ?? .identity
    let size = track.naturalSize, box = CGRect(origin: .zero, size: size).applying(t), side = abs(t.a) < 1e-4 && abs(t.d) < 1e-4
    var f = ["format=yuv444p"]
    if side { f.append("transpose=cclock_flip") }
    if (side ? t.c : t.a) < 0 { f.append("hflip") }
    if (side ? t.b : t.d) < 0 { f.append("vflip") }
    let w = max(1, Int(abs(box.width).rounded())), h = max(1, Int(abs(box.height).rounded())), x = Int(box.minX.rounded()), y = Int(box.minY.rounded())
    let across = max(1, Int(renderSize.width)), down = max(1, Int(renderSize.height))
    f.append("scale=\(w):\(h)")
    if x != 0 || y != 0 || w != across || h != down {
      f.append("pad=\(max(0, x) + w + across):\(max(0, y) + h + down):\(max(0, x)):\(max(0, y))")
      f.append("crop=\(across):\(down):\(max(0, -x)):\(max(0, -y))")
    }
    if frameDuration.isNumeric, frameDuration.value > 0 { f.append("fps=\(frameDuration.timescale)/\(frameDuration.value)") }
    return f
  }
}
open class AVMutableVideoComposition: AVVideoComposition, @unchecked Sendable {
  override open var frameDuration: CMTime { get { values.frame } set { values.frame = newValue } }
  override open var renderSize: CGSize { get { values.size } set { values.size = newValue } }
  override open var renderScale: Float { get { values.scale } set { values.scale = newValue } }
  override open var instructions: [any AVVideoCompositionInstructionProtocol] { get { values.instructions } set { values.instructions = newValue } }
  override open var colorPrimaries: String? { get { values.primaries } set { values.primaries = newValue } }
  override open var colorTransferFunction: String? { get { values.transfer } set { values.transfer = newValue } }
  override open var colorYCbCrMatrix: String? { get { values.matrix } set { values.matrix = newValue } }
}

open class AVAudioMixInputParameters: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  fileprivate var track = CMPersistentTrackID(0), pitch: AVAudioTimePitchAlgorithm?, volumes: [(CMTimeRange, Float, Float)] = []
  open var trackID: CMPersistentTrackID { track }
  open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm? { pitch }
  public override required init() {}
  open func getVolumeRamp(for time: CMTime, startVolume: UnsafeMutablePointer<Float>?, endVolume: UnsafeMutablePointer<Float>?, timeRange: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let r = volumes.last(where: { $0.0.start <= time }) else { return false }
    timeRange?.pointee = r.0; startVolume?.pointee = r.1; endVolume?.pointee = r.2; return true
  }
  open func copy(with zone: NSZone? = nil) -> Any { copied(AVAudioMixInputParameters()) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { copied(AVMutableAudioMixInputParameters()) }
  private func copied(_ c: AVAudioMixInputParameters) -> AVAudioMixInputParameters { c.track = track; c.pitch = pitch; c.volumes = volumes; return c }
  /// The volume over time, as ffmpeg writes it
  var expression: String? {
    guard !volumes.isEmpty else { return nil }
    return volumes.sorted { $0.0.start < $1.0.start }.reduce("1") { (before: String, r) -> String in
      let start = r.0.start.isNumeric ? r.0.start.seconds : 0, length = r.0.duration.isNumeric ? r.0.duration.seconds : 0
      let now = r.1 == r.2 || length <= 0 ? "\(r.2)" : "\(r.1)+(\(r.2 - r.1))*min(1,(t-\(start))/\(length))"
      return "if(lt(t,\(start)),\(before),\(now))"
    }
  }
}
open class AVMutableAudioMixInputParameters: AVAudioMixInputParameters, @unchecked Sendable {
  override open var trackID: CMPersistentTrackID { get { track } set { track = newValue } }
  override open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm? { get { pitch } set { pitch = newValue } }
  public required init() {}
  public convenience init(track t: AVAssetTrack?) { self.init(); track = t?.trackID ?? 0 }
  open func setVolume(_ v: Float, at time: CMTime) { volumes.append((CMTimeRange(start: time, duration: .positiveInfinity), v, v)) }
  open func setVolumeRamp(fromStartVolume a: Float, toEndVolume b: Float, timeRange: CMTimeRange) { volumes.append((timeRange, a, b)) }
}
/// Volumes per track
open class AVAudioMix: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  fileprivate var parameters: [AVAudioMixInputParameters] = []
  open var inputParameters: [AVAudioMixInputParameters] { parameters }
  open func copy(with zone: NSZone? = nil) -> Any { let c = AVAudioMix(); c.parameters = parameters; return c }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { let c = AVMutableAudioMix(); c.parameters = parameters; return c }
}
open class AVMutableAudioMix: AVAudioMix, @unchecked Sendable {
  override open var inputParameters: [AVAudioMixInputParameters] { get { parameters } set { parameters = newValue } }
}
