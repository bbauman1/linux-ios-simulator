import CoreImage
import Foundation

// How the frames of a video are put together: Apple's own layers with ramps, an app's compositor, or Core Image filters.
// Composer, at the end, runs it for players, readers, thumbnails and exports.

@preconcurrency public protocol AVVideoCompositionInstructionProtocol: NSObjectProtocol, Sendable {
  var timeRange: CMTimeRange { get }
  var enablePostProcessing: Bool { get }
  var containsTweening: Bool { get }
  var requiredSourceTrackIDs: [NSValue]? { get }
  var passthroughTrackID: CMPersistentTrackID { get }
  var requiredSourceSampleDataTrackIDs: [NSNumber] { get }
}
extension AVVideoCompositionInstructionProtocol { public var requiredSourceSampleDataTrackIDs: [NSNumber] { [] } }

open class AVVideoCompositionInstruction: NSObject, AVVideoCompositionInstructionProtocol, NSCopying, NSMutableCopying, @unchecked Sendable {
  public struct Configuration: @unchecked Sendable {
    public var backgroundColor: CGColor?, enablePostProcessing: Bool, layerInstructions: [AVVideoCompositionLayerInstruction], requiredSourceSampleDataTrackIDs: [CMPersistentTrackID], timeRange: CMTimeRange
    public init(backgroundColor: CGColor? = nil, enablePostProcessing: Bool = true, layerInstructions: [AVVideoCompositionLayerInstruction] = [], requiredSourceSampleDataTrackIDs: [CMPersistentTrackID] = [], timeRange: CMTimeRange = .zero) {
      self.backgroundColor = backgroundColor; self.enablePostProcessing = enablePostProcessing; self.layerInstructions = layerInstructions
      self.requiredSourceSampleDataTrackIDs = requiredSourceSampleDataTrackIDs; self.timeRange = timeRange
    }
  }
  var held = Configuration()
  public override init() { super.init() }
  public convenience init(configuration c: Configuration) { self.init(); held = c }
  open var timeRange: CMTimeRange { held.timeRange }
  open var backgroundColor: CGColor? { held.backgroundColor }
  open var layerInstructions: [AVVideoCompositionLayerInstruction] { held.layerInstructions }
  open var enablePostProcessing: Bool { held.enablePostProcessing }
  open var containsTweening: Bool { held.layerInstructions.contains { $0.held.changes } }
  open var requiredSourceTrackIDs: [NSValue]? { held.layerInstructions.map { NSNumber(value: $0.trackID) } }
  open var requiredSourceSampleDataTrackIDs: [NSNumber] { held.requiredSourceSampleDataTrackIDs.map { NSNumber(value: $0) } }
  open var passthroughTrackID: CMPersistentTrackID { kCMPersistentTrackID_Invalid }
  open func copy(with zone: NSZone? = nil) -> Any { AVVideoCompositionInstruction(configuration: held) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { AVMutableVideoCompositionInstruction(configuration: held) }
}
open class AVMutableVideoCompositionInstruction: AVVideoCompositionInstruction, @unchecked Sendable {
  open override var timeRange: CMTimeRange { get { held.timeRange } set { held.timeRange = newValue } }
  open override var backgroundColor: CGColor? { get { held.backgroundColor } set { held.backgroundColor = newValue } }
  open override var layerInstructions: [AVVideoCompositionLayerInstruction] { get { held.layerInstructions } set { held.layerInstructions = newValue } }
  open override var enablePostProcessing: Bool { get { held.enablePostProcessing } set { held.enablePostProcessing = newValue } }
  open override var requiredSourceSampleDataTrackIDs: [NSNumber] { get { super.requiredSourceSampleDataTrackIDs } set { held.requiredSourceSampleDataTrackIDs = newValue.map(\.int32Value) } }
}

/// Where a track's picture goes, how much of it shows and how strongly, over time
open class AVVideoCompositionLayerInstruction: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  public struct OpacityRamp: Sendable { public var timeRange: CMTimeRange, start: Float, end: Float
    public init(timeRange: CMTimeRange, start: Float, end: Float) { self.timeRange = timeRange; self.start = start; self.end = end } }
  public struct TransformRamp: Sendable { public var timeRange: CMTimeRange, start: CGAffineTransform, end: CGAffineTransform
    public init(timeRange: CMTimeRange, start: CGAffineTransform, end: CGAffineTransform) { self.timeRange = timeRange; self.start = start; self.end = end } }
  public struct CropRectangleRamp: Sendable { public var timeRange: CMTimeRange, start: CGRect, end: CGRect
    public init(timeRange: CMTimeRange, start: CGRect, end: CGRect) { self.timeRange = timeRange; self.start = start; self.end = end } }

  /// Values that are set at some times and change evenly during others
  struct Ramps<Value: Sendable>: Sendable {
    var all: [(range: CMTimeRange, start: Value, end: Value)] = []
    mutating func add(_ range: CMTimeRange, _ start: Value, _ end: Value) {
      all.removeAll { $0.range.start == range.start }
      all.append((range, start, end)); all.sort { $0.range.start < $1.range.start }
    }
    /// The last ramp that began by then, and the time until the next one
    func at(_ t: CMTime) -> (range: CMTimeRange, start: Value, end: Value)? {
      guard let i = all.lastIndex(where: { $0.range.start <= t }) else { return nil }
      let r = all[i], next = i + 1 < all.count ? all[i + 1].range.start : CMTime.positiveInfinity
      if r.range.duration > .zero, t < r.range.end { return r }
      let from = r.range.duration > .zero ? r.range.end : r.range.start
      return (next.isNumeric ? CMTimeRange(start: from, end: next) : CMTimeRange(start: from, duration: .positiveInfinity), r.end, r.end)
    }
    func value(_ t: CMTime, _ mix: (Value, Value, Double) -> Value) -> Value? {
      guard let r = at(t) else { return nil }
      guard r.range.duration.isNumeric, r.range.duration.seconds > 0 else { return r.end }
      return mix(r.start, r.end, min(1, max(0, (t - r.range.start).seconds / r.range.duration.seconds)))
    }
  }
  public struct Configuration: Sendable {
    public var trackID: CMPersistentTrackID
    var opacity = Ramps<Float>(), transform = Ramps<CGAffineTransform>(), crop = Ramps<CGRect>()
    var changes: Bool { opacity.all.contains { $0.start != $0.end } || transform.all.contains { $0.start != $0.end } || crop.all.contains { $0.start != $0.end } }
    public init(trackID: CMPersistentTrackID) { self.trackID = trackID }
    public init(assetTrack: AVAssetTrack) { trackID = assetTrack.trackID }
    public mutating func setOpacity(_ v: Float, at t: CMTime) { opacity.add(CMTimeRange(start: t, duration: .zero), v, v) }
    public mutating func addOpacityRamp(_ r: OpacityRamp) { opacity.add(r.timeRange, r.start, r.end) }
    public func opacityRamp(at t: CMTime) -> OpacityRamp? { opacity.at(t).map { OpacityRamp(timeRange: $0.range, start: $0.start, end: $0.end) } }
    public mutating func setTransform(_ v: CGAffineTransform, at t: CMTime) { transform.add(CMTimeRange(start: t, duration: .zero), v, v) }
    public mutating func addTransformRamp(_ r: TransformRamp) { transform.add(r.timeRange, r.start, r.end) }
    public func transformRamp(at t: CMTime) -> TransformRamp? { transform.at(t).map { TransformRamp(timeRange: $0.range, start: $0.start, end: $0.end) } }
    public mutating func setCropRectangle(_ v: CGRect, at t: CMTime) { crop.add(CMTimeRange(start: t, duration: .zero), v, v) }
    public mutating func addCropRectangleRamp(_ r: CropRectangleRamp) { crop.add(r.timeRange, r.start, r.end) }
    public func cropRectangleRamp(at t: CMTime) -> CropRectangleRamp? { crop.at(t).map { CropRectangleRamp(timeRange: $0.range, start: $0.start, end: $0.end) } }

    func opacity(at t: CMTime) -> CGFloat { CGFloat(opacity.value(t) { $0 + ($1 - $0) * Float($2) } ?? 1) }
    func transform(at t: CMTime) -> CGAffineTransform {
      transform.value(t) { a, b, k in
        let k = CGFloat(k); func m(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x + (y - x) * k }
        return CGAffineTransform(a: m(a.a, b.a), b: m(a.b, b.b), c: m(a.c, b.c), d: m(a.d, b.d), tx: m(a.tx, b.tx), ty: m(a.ty, b.ty))
      } ?? .identity
    }
    func crop(at t: CMTime) -> CGRect? {
      crop.value(t) { a, b, k in
        let k = CGFloat(k); func m(_ x: CGFloat, _ y: CGFloat) -> CGFloat { x + (y - x) * k }
        return CGRect(x: m(a.minX, b.minX), y: m(a.minY, b.minY), width: m(a.width, b.width), height: m(a.height, b.height))
      }
    }
  }
  var held = Configuration(trackID: kCMPersistentTrackID_Invalid)
  public override init() { super.init() }
  public convenience init(configuration c: Configuration) { self.init(); held = c }
  open var trackID: CMPersistentTrackID { held.trackID }
  public func opacityRamp(at t: CMTime) -> OpacityRamp? { held.opacityRamp(at: t) }
  public func transformRamp(at t: CMTime) -> TransformRamp? { held.transformRamp(at: t) }
  public func cropRectangleRamp(at t: CMTime) -> CropRectangleRamp? { held.cropRectangleRamp(at: t) }
  open func getOpacityRamp(for t: CMTime, startOpacity s: UnsafeMutablePointer<Float>?, endOpacity e: UnsafeMutablePointer<Float>?, timeRange r: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let v = held.opacity.at(t) else { return false }; s?.pointee = v.start; e?.pointee = v.end; r?.pointee = v.range; return true
  }
  open func getTransformRamp(for t: CMTime, start s: UnsafeMutablePointer<CGAffineTransform>?, end e: UnsafeMutablePointer<CGAffineTransform>?, timeRange r: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let v = held.transform.at(t) else { return false }; s?.pointee = v.start; e?.pointee = v.end; r?.pointee = v.range; return true
  }
  open func getCropRectangleRamp(for t: CMTime, startCropRectangle s: UnsafeMutablePointer<CGRect>?, endCropRectangle e: UnsafeMutablePointer<CGRect>?, timeRange r: UnsafeMutablePointer<CMTimeRange>?) -> Bool {
    guard let v = held.crop.at(t) else { return false }; s?.pointee = v.start; e?.pointee = v.end; r?.pointee = v.range; return true
  }
  open func copy(with zone: NSZone? = nil) -> Any { AVVideoCompositionLayerInstruction(configuration: held) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { AVMutableVideoCompositionLayerInstruction(configuration: held) }
}
open class AVMutableVideoCompositionLayerInstruction: AVVideoCompositionLayerInstruction, @unchecked Sendable {
  public convenience init(assetTrack t: AVAssetTrack) { self.init(); held.trackID = t.trackID }
  open override var trackID: CMPersistentTrackID { get { held.trackID } set { held.trackID = newValue } }
  open func setOpacity(_ v: Float, at t: CMTime) { held.setOpacity(v, at: t) }
  open func setOpacityRamp(fromStartOpacity s: Float, toEndOpacity e: Float, timeRange r: CMTimeRange) { held.opacity.add(r, s, e) }
  open func setTransform(_ v: CGAffineTransform, at t: CMTime) { held.setTransform(v, at: t) }
  open func setTransformRamp(fromStart s: CGAffineTransform, toEnd e: CGAffineTransform, timeRange r: CMTimeRange) { held.transform.add(r, s, e) }
  open func setCropRectangle(_ v: CGRect, at t: CMTime) { held.setCropRectangle(v, at: t) }
  open func setCropRectangleRamp(fromStartCropRectangle s: CGRect, toEndCropRectangle e: CGRect, timeRange r: CMTimeRange) { held.crop.add(r, s, e) }
}

// MARK: The composition

public protocol AVVideoCompositionValidationHandling: NSObjectProtocol {
  func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidValueForKey key: String) -> Bool
  func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingEmptyTimeRange r: CMTimeRange) -> Bool
  func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTimeRangeIn i: any AVVideoCompositionInstructionProtocol) -> Bool
  func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTrackIDIn i: any AVVideoCompositionInstructionProtocol, layerInstruction l: AVVideoCompositionLayerInstruction, asset: AVAsset) -> Bool
}
extension AVVideoCompositionValidationHandling {
  public func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidValueForKey key: String) -> Bool { true }
  public func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingEmptyTimeRange r: CMTimeRange) -> Bool { true }
  public func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTimeRangeIn i: any AVVideoCompositionInstructionProtocol) -> Bool { true }
  public func videoComposition(_ c: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTrackIDIn i: any AVVideoCompositionInstructionProtocol, layerInstruction l: AVVideoCompositionLayerInstruction, asset: AVAsset) -> Bool { true }
}

public struct AVCIImageFilteringParameters: @unchecked Sendable { public let compositionTime: CMTime, renderSize: CGSize, sourceImage: CIImage }
public struct AVCIImageFilteringResult: @unchecked Sendable {
  public let resultImage: CIImage, ciContext: CIContext?
  public init(resultImage: CIImage, ciContext: CIContext? = nil) { self.resultImage = resultImage; self.ciContext = ciContext }
}

open class AVVideoComposition: NSObject, NSCopying, NSMutableCopying, @unchecked Sendable {
  public struct PerFrameHDRDisplayMetadataPolicy: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let propagate = Self(rawValue: "Propagate"), generate = Self(rawValue: "Generate") }
  public struct Configuration: @unchecked Sendable {
    public var animationTool: AVVideoCompositionCoreAnimationTool?, colorPrimaries: String?, colorTransferFunction: String?, colorYCbCrMatrix: String?, customVideoCompositorClass: (any AVVideoCompositing.Type)?
    public var frameDuration: CMTime, instructions: [any AVVideoCompositionInstructionProtocol], perFrameHDRDisplayMetadataPolicy: PerFrameHDRDisplayMetadataPolicy, renderScale: Float, renderSize: CGSize
    public var sourceSampleDataTrackIDs: [CMPersistentTrackID], sourceTrackIDForFrameTiming: CMPersistentTrackID
    /// Core Image filters: they get the picture upright.
    var filter: (@Sendable (AVAsynchronousCIImageFilteringRequest) -> Void)?
    public init(animationTool: AVVideoCompositionCoreAnimationTool? = nil, colorPrimaries: String? = nil, colorTransferFunction: String? = nil, colorYCbCrMatrix: String? = nil, customVideoCompositorClass: (any AVVideoCompositing.Type)? = nil,
      frameDuration: CMTime = .zero, instructions: [any AVVideoCompositionInstructionProtocol] = [], perFrameHDRDisplayMetadataPolicy: PerFrameHDRDisplayMetadataPolicy = .propagate, renderScale: Float = 1, renderSize: CGSize = .zero,
      sourceSampleDataTrackIDs: [CMPersistentTrackID] = [], sourceTrackIDForFrameTiming: CMPersistentTrackID = kCMPersistentTrackID_Invalid) {
      self.animationTool = animationTool; self.colorPrimaries = colorPrimaries; self.colorTransferFunction = colorTransferFunction; self.colorYCbCrMatrix = colorYCbCrMatrix; self.customVideoCompositorClass = customVideoCompositorClass
      self.frameDuration = frameDuration; self.instructions = instructions; self.perFrameHDRDisplayMetadataPolicy = perFrameHDRDisplayMetadataPolicy; self.renderScale = renderScale; self.renderSize = renderSize
      self.sourceSampleDataTrackIDs = sourceSampleDataTrackIDs; self.sourceTrackIDForFrameTiming = sourceTrackIDForFrameTiming
    }
    /// Shows the asset as it is: every video track upright, for the whole length
    public init(for asset: AVAsset, prototypeInstruction p: AVVideoCompositionInstruction? = nil) async throws { try await asset._ready(); self.init(); take(asset, p) }
    mutating func take(_ asset: AVAsset, _ prototype: AVVideoCompositionInstruction? = nil) {
      guard let info = asset.info, let video = info.video else { return }
      renderSize = info.shown
      frameDuration = video.rate > 0 ? CMTime(seconds: 1 / video.rate, preferredTimescale: 60000) : CMTime(value: 1, timescale: 30)
      var i = prototype?.held ?? AVVideoCompositionInstruction.Configuration()
      i.timeRange = CMTimeRange(start: .zero, duration: asset.duration)
      i.layerInstructions = asset._tracks.filter { $0.mediaType == .video }.map { t in
        var l = AVVideoCompositionLayerInstruction.Configuration(assetTrack: t)
        if !t.preferredTransform.isIdentity { l.setTransform(t.preferredTransform, at: .zero) }
        return AVVideoCompositionLayerInstruction(configuration: l)
      }
      instructions = [AVVideoCompositionInstruction(configuration: i)]
    }
  }
  var held = Configuration()
  public override init() { super.init() }
  public convenience init(configuration c: Configuration) { self.init(); held = c }
  public convenience init(propertiesOf asset: AVAsset) { self.init(); held.take(asset) }
  @preconcurrency public convenience init(asset: AVAsset, applyingCIFiltersWithHandler h: @escaping @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void) { self.init(propertiesOf: asset); held.filter = h }
  @preconcurrency public convenience init(applyingFiltersTo asset: AVAsset, applier: @escaping @Sendable (AVCIImageFilteringParameters) async throws -> AVCIImageFilteringResult) async throws {
    try await asset._ready()
    self.init(asset: asset) { r in
      let p = AVCIImageFilteringParameters(compositionTime: r.compositionTime, renderSize: r.renderSize, sourceImage: r.sourceImage)
      Task.detached { do { let v = try await applier(p); r.finish(with: v.resultImage, context: v.ciContext) } catch { r.finish(with: error) } }
    }
  }
  private static func later<C: AVVideoComposition>(_ asset: AVAsset, _ h: @escaping @Sendable (C?, (any Error)?) -> Void, _ make: @escaping @Sendable () -> C) {
    DispatchQueue.global().async { if asset.info == nil { h(nil, AVError(.fileFormatNotRecognized)) } else { h(make(), nil) } }
  }
  @preconcurrency open class func videoComposition(withPropertiesOf asset: AVAsset, completionHandler h: @escaping @Sendable (AVVideoComposition?, (any Error)?) -> Void) { later(asset, h) { AVVideoComposition(propertiesOf: asset) } }
  open class func videoComposition(withPropertiesOf asset: AVAsset) async throws -> AVVideoComposition { try await asset._ready(); return AVVideoComposition(propertiesOf: asset) }
  @preconcurrency open class func videoComposition(with asset: AVAsset, applyingCIFiltersWithHandler f: @escaping @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void, completionHandler h: @escaping @Sendable (AVVideoComposition?, (any Error)?) -> Void) {
    later(asset, h) { AVVideoComposition(asset: asset, applyingCIFiltersWithHandler: f) }
  }
  @preconcurrency open class func videoComposition(with asset: AVAsset, applyingCIFiltersWithHandler f: @escaping @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void) async throws -> AVVideoComposition {
    try await asset._ready(); return AVVideoComposition(asset: asset, applyingCIFiltersWithHandler: f)
  }
  fileprivate static func laterMutable(_ asset: AVAsset, _ h: @escaping @Sendable (AVMutableVideoComposition?, (any Error)?) -> Void, _ make: @escaping @Sendable () -> AVMutableVideoComposition) { later(asset, h, make) }

  open var renderSize: CGSize { held.renderSize }
  open var renderScale: Float { held.renderScale }
  open var frameDuration: CMTime { held.frameDuration }
  open var animationTool: AVVideoCompositionCoreAnimationTool? { held.animationTool }
  open var instructions: [any AVVideoCompositionInstructionProtocol] { held.instructions }
  open var customVideoCompositorClass: (any AVVideoCompositing.Type)? { held.customVideoCompositorClass }
  open var colorPrimaries: String? { held.colorPrimaries }
  open var colorTransferFunction: String? { held.colorTransferFunction }
  open var colorYCbCrMatrix: String? { held.colorYCbCrMatrix }
  open var sourceTrackIDForFrameTiming: CMPersistentTrackID { held.sourceTrackIDForFrameTiming }
  open var sourceSampleDataTrackIDs: [CMPersistentTrackID] { held.sourceSampleDataTrackIDs }
  open var perFrameHDRDisplayMetadataPolicy: PerFrameHDRDisplayMetadataPolicy { held.perFrameHDRDisplayMetadataPolicy }

  /// Instructions have to follow each other without gaps, and name tracks that there are.
  private func check(_ ids: Set<CMPersistentTrackID>?, _ asset: AVAsset?, _ range: CMTimeRange, _ d: (any AVVideoCompositionValidationHandling)?) -> Bool {
    var fine = true
    func found(_ goOn: Bool?) -> Bool { fine = false; return goOn ?? false }
    if !(frameDuration.isNumeric && frameDuration > .zero), !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingInvalidValueForKey: "frameDuration")) { return false }
    if !(renderSize.width > 0 && renderSize.height > 0), !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingInvalidValueForKey: "renderSize")) { return false }
    if !(renderScale > 0), !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingInvalidValueForKey: "renderScale")) { return false }
    var at = range.start.isNumeric ? range.start : .zero
    for i in instructions {
      if !i.timeRange.isValid || i.timeRange.duration <= .zero || i.timeRange.start < at, i.timeRange.end > at || !i.timeRange.isValid, i !== instructions.first { if !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingInvalidTimeRangeIn: i)) { return false } }
      if i.timeRange.start > at, !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingEmptyTimeRange: CMTimeRange(start: at, end: i.timeRange.start))) { return false }
      if i.timeRange.isValid { at = CMTimeMaximum(at, i.timeRange.end) }
      if let ids, let asset, let own = i as? AVVideoCompositionInstruction { for l in own.layerInstructions where !ids.contains(l.trackID) { if !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingInvalidTrackIDIn: i, layerInstruction: l, asset: asset)) { return false } } }
    }
    let end = range.duration.isNumeric ? range.end : asset?.duration ?? at
    if end.isNumeric, end > at, !found(d?.videoComposition(self, shouldContinueValidatingAfterFindingEmptyTimeRange: CMTimeRange(start: at, end: end))) { return false }
    return fine
  }
  open func isValid(for asset: AVAsset?, timeRange: CMTimeRange, validationDelegate d: (any AVVideoCompositionValidationHandling)?) -> Bool { check(asset.map { Set($0._tracks.map(\.trackID)) }, asset, timeRange, d) }
  @preconcurrency open func determineValidity(for asset: AVAsset?, timeRange: CMTimeRange, validationDelegate d: (any AVVideoCompositionValidationHandling)?, completionHandler h: @escaping @Sendable (Bool, (any Error)?) -> Void) {
    let d = _Sent(d); DispatchQueue.global().async { h(self.isValid(for: asset, timeRange: timeRange, validationDelegate: d.value), nil) }
  }
  public func isValid(for tracks: [AVAssetTrack], assetDuration: CMTime, timeRange: CMTimeRange, validationDelegate d: (any AVVideoCompositionValidationHandling)?) -> Bool {
    check(Set(tracks.map(\.trackID)), tracks.first?.asset, timeRange.duration.isNumeric ? timeRange : CMTimeRange(start: timeRange.start, end: assetDuration), d)
  }
  open func copy(with zone: NSZone? = nil) -> Any { AVVideoComposition(configuration: held) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { AVMutableVideoComposition(configuration: held) }
}
open class AVMutableVideoComposition: AVVideoComposition, @unchecked Sendable {
  public convenience init(propertiesOf asset: AVAsset, prototypeInstruction p: AVVideoCompositionInstruction) { self.init(); held.take(asset, p) }
  @preconcurrency open override class func videoComposition(withPropertiesOf asset: AVAsset, completionHandler h: @escaping @Sendable (AVMutableVideoComposition?, (any Error)?) -> Void) { laterMutable(asset, h) { AVMutableVideoComposition(propertiesOf: asset) } }
  @preconcurrency open class func videoComposition(withPropertiesOf asset: AVAsset, prototypeInstruction p: AVVideoCompositionInstruction, completionHandler h: @escaping @Sendable (AVMutableVideoComposition?, (any Error)?) -> Void) {
    laterMutable(asset, h) { AVMutableVideoComposition(propertiesOf: asset, prototypeInstruction: p) }
  }
  @preconcurrency open override class func videoComposition(with asset: AVAsset, applyingCIFiltersWithHandler f: @escaping @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void, completionHandler h: @escaping @Sendable (AVMutableVideoComposition?, (any Error)?) -> Void) {
    laterMutable(asset, h) { AVMutableVideoComposition(asset: asset, applyingCIFiltersWithHandler: f) }
  }
  open override class func videoComposition(withPropertiesOf asset: AVAsset) async throws -> AVMutableVideoComposition { try await asset._ready(); return AVMutableVideoComposition(propertiesOf: asset) }
  @preconcurrency open override class func videoComposition(with asset: AVAsset, applyingCIFiltersWithHandler f: @escaping @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void) async throws -> AVMutableVideoComposition {
    try await asset._ready(); return AVMutableVideoComposition(asset: asset, applyingCIFiltersWithHandler: f)
  }
  open override var renderSize: CGSize { get { held.renderSize } set { held.renderSize = newValue } }
  open override var renderScale: Float { get { held.renderScale } set { held.renderScale = newValue } }
  open override var frameDuration: CMTime { get { held.frameDuration } set { held.frameDuration = newValue } }
  open override var animationTool: AVVideoCompositionCoreAnimationTool? { get { held.animationTool } set { held.animationTool = newValue } }
  open override var instructions: [any AVVideoCompositionInstructionProtocol] { get { held.instructions } set { held.instructions = newValue; held.filter = nil } }
  open override var customVideoCompositorClass: (any AVVideoCompositing.Type)? { get { held.customVideoCompositorClass } set { held.customVideoCompositorClass = newValue } }
  open override var colorPrimaries: String? { get { held.colorPrimaries } set { held.colorPrimaries = newValue } }
  open override var colorTransferFunction: String? { get { held.colorTransferFunction } set { held.colorTransferFunction = newValue } }
  open override var colorYCbCrMatrix: String? { get { held.colorYCbCrMatrix } set { held.colorYCbCrMatrix = newValue } }
  open override var sourceTrackIDForFrameTiming: CMPersistentTrackID { get { held.sourceTrackIDForFrameTiming } set { held.sourceTrackIDForFrameTiming = newValue } }
  open override var sourceSampleDataTrackIDs: [CMPersistentTrackID] { get { held.sourceSampleDataTrackIDs } set { held.sourceSampleDataTrackIDs = newValue } }
  open override var perFrameHDRDisplayMetadataPolicy: PerFrameHDRDisplayMetadataPolicy { get { held.perFrameHDRDisplayMetadataPolicy } set { held.perFrameHDRDisplayMetadataPolicy = newValue } }
}

/// Puts the video into a tree of layers, as for a title over it. It works for exports, as at Apple.
open class AVVideoCompositionCoreAnimationTool: NSObject, @unchecked Sendable {
  public struct Configuration: @unchecked Sendable {
    var videos: [CALayer] = [], parent: CALayer?, extra: (CALayer, CMPersistentTrackID)?
    public init(postProcessingAsVideoLayers videos: [CALayer], containingLayer parent: CALayer) { self.videos = videos; self.parent = parent }
    public init(additionalLayer l: CALayer, trackID: CMPersistentTrackID) { extra = (l, trackID) }
  }
  let held: Configuration
  public init(configuration c: Configuration) { held = c }
  public convenience init(postProcessingAsVideoLayer v: CALayer, in parent: CALayer) { self.init(configuration: .init(postProcessingAsVideoLayers: [v], containingLayer: parent)) }
  public convenience init(postProcessingAsVideoLayers v: [CALayer], in parent: CALayer) { self.init(configuration: .init(postProcessingAsVideoLayers: v, containingLayer: parent)) }
  public convenience init(additionalLayer l: CALayer, asTrackID id: CMPersistentTrackID) { self.init(configuration: .init(additionalLayer: l, trackID: id)) }
}

// MARK: Compositors

public struct AVEdgeWidths: Hashable, Sendable { public var left: CGFloat, top: CGFloat, right: CGFloat, bottom: CGFloat
  public init() { self.init(left: 0, top: 0, right: 0, bottom: 0) }
  public init(left: CGFloat, top: CGFloat, right: CGFloat, bottom: CGFloat) { self.left = left; self.top = top; self.right = right; self.bottom = bottom } }
public struct AVPixelAspectRatio: Hashable, Sendable { public var horizontalSpacing: Int, verticalSpacing: Int
  public init() { self.init(horizontalSpacing: 0, verticalSpacing: 0) }
  public init(horizontalSpacing: Int, verticalSpacing: Int) { self.horizontalSpacing = horizontalSpacing; self.verticalSpacing = verticalSpacing } }

@preconcurrency public protocol AVVideoCompositing: NSObjectProtocol, Sendable {
  @preconcurrency var sourcePixelBufferAttributes: [String: any Sendable]? { get }
  @preconcurrency var requiredPixelBufferAttributesForRenderContext: [String: any Sendable] { get }
  func renderContextChanged(_ newRenderContext: AVVideoCompositionRenderContext)
  func startRequest(_ asyncVideoCompositionRequest: AVAsynchronousVideoCompositionRequest)
  func cancelAllPendingVideoCompositionRequests()
  var supportsWideColorSourceFrames: Bool { get }
  var supportsHDRSourceFrames: Bool { get }
  var supportsSourceTaggedBuffers: Bool { get }
  var canConformColorOfSourceFrames: Bool { get }
  func anticipateRendering(using renderHint: AVVideoCompositionRenderHint)
  func prerollForRendering(using renderHint: AVVideoCompositionRenderHint)
}
extension AVVideoCompositing {
  public func cancelAllPendingVideoCompositionRequests() {}
  public var supportsWideColorSourceFrames: Bool { false }
  public var supportsHDRSourceFrames: Bool { false }
  public var supportsSourceTaggedBuffers: Bool { false }
  public var canConformColorOfSourceFrames: Bool { false }
  public func anticipateRendering(using renderHint: AVVideoCompositionRenderHint) {}
  public func prerollForRendering(using renderHint: AVVideoCompositionRenderHint) {}
}
open class AVVideoCompositionRenderHint: NSObject, @unchecked Sendable {
  public let startCompositionTime: CMTime, endCompositionTime: CMTime
  init(_ s: CMTime, _ e: CMTime) { startCompositionTime = s; endCompositionTime = e }
}
open class AVVideoCompositionRenderContext: NSObject, @unchecked Sendable {
  public let videoComposition: AVVideoComposition, size: CGSize
  let kind: OSType
  init(_ c: AVVideoComposition, _ kind: OSType) {
    videoComposition = c; self.kind = kind
    size = CGSize(width: (c.renderSize.width * CGFloat(c.renderScale)).rounded(), height: (c.renderSize.height * CGFloat(c.renderScale)).rounded())
  }
  open var renderScale: Float { videoComposition.renderScale }
  open var renderTransform: CGAffineTransform { CGAffineTransform(scaleX: CGFloat(renderScale), y: CGFloat(renderScale)) }
  open var pixelAspectRatio: AVPixelAspectRatio { AVPixelAspectRatio(horizontalSpacing: 1, verticalSpacing: 1) }
  open var edgeWidths: AVEdgeWidths { AVEdgeWidths() }
  open var highQualityRendering: Bool { true }
  open func newPixelBuffer() -> CVPixelBuffer? {
    var b: CVPixelBuffer?
    let more = [kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](), kCVPixelBufferMetalCompatibilityKey as String: true] as [String: Any]
    return CVPixelBufferCreate(nil, Int(size.width), Int(size.height), kind, more as CFDictionary, &b) == kCVReturnSuccess ? b : nil
  }
}

open class AVAsynchronousVideoCompositionRequest: NSObject, NSCopying, @unchecked Sendable {
  public let compositionTime: CMTime, renderContext: AVVideoCompositionRenderContext, videoCompositionInstruction: any AVVideoCompositionInstructionProtocol
  let frames: [CMPersistentTrackID: CVPixelBuffer]
  private let answer: Answer
  final class Answer: @unchecked Sendable {
    private let lock = NSCondition(); private var result: Result<CVPixelBuffer?, any Error>?
    func give(_ r: Result<CVPixelBuffer?, any Error>) { lock.lock(); if result == nil { result = r; lock.broadcast() }; lock.unlock() }
    /// A compositor may finish at once or on a queue of its own. One that never does mustn't hold the video forever.
    func wait() throws -> CVPixelBuffer? {
      lock.lock(); defer { lock.unlock() }
      let limit = Date(timeIntervalSinceNow: 20)
      while result == nil { guard lock.wait(until: limit) else { throw AVError(.unknown) } }
      return try result!.get()
    }
  }
  init(_ t: CMTime, _ c: AVVideoCompositionRenderContext, _ i: any AVVideoCompositionInstructionProtocol, _ f: [CMPersistentTrackID: CVPixelBuffer], _ a: Answer) { compositionTime = t; renderContext = c; videoCompositionInstruction = i; frames = f; answer = a }
  open var sourceTrackIDs: [NSNumber] { frames.keys.sorted().map { NSNumber(value: $0) } }
  open var sourceSampleDataTrackIDs: [CMPersistentTrackID] { [] }
  open func sourceFrame(byTrackID id: CMPersistentTrackID) -> CVPixelBuffer? { frames[id] }
  open func sourceSampleBuffer(byTrackID id: CMPersistentTrackID) -> CMSampleBuffer? { nil }
  open func finish(withComposedVideoFrame b: CVPixelBuffer) { answer.give(.success(b)) }
  open func finish(with e: any Error) { answer.give(.failure(e)) }
  open func finishCancelledRequest() { answer.give(.failure(AVError(.operationCancelled))) }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class AVAsynchronousCIImageFilteringRequest: NSObject, NSCopying, @unchecked Sendable {
  public let compositionTime: CMTime, renderSize: CGSize, sourceImage: CIImage
  private let request: AVAsynchronousVideoCompositionRequest
  private static let shared = CIContext()
  init(_ r: AVAsynchronousVideoCompositionRequest, _ image: CIImage) { request = r; compositionTime = r.compositionTime; renderSize = r.renderContext.size; sourceImage = image }
  open func finish(with image: CIImage, context: CIContext?) {
    guard let b = request.renderContext.newPixelBuffer() else { return request.finish(with: AVError(.outOfMemory)) }
    (context ?? Self.shared).render(image, to: b)
    request.finish(withComposedVideoFrame: b)
  }
  open func finish(with e: any Error) { request.finish(with: e) }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}

/// Runs Core Image filters
private final class Filtering: NSObject, AVVideoCompositing, @unchecked Sendable {
  let filter: @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void
  init(_ f: @escaping @Sendable (AVAsynchronousCIImageFilteringRequest) -> Void) { filter = f }
  var sourcePixelBufferAttributes: [String: any Sendable]? { [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA] }
  var requiredPixelBufferAttributesForRenderContext: [String: any Sendable] { [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA] }
  func renderContextChanged(_: AVVideoCompositionRenderContext) {}
  func startRequest(_ r: AVAsynchronousVideoCompositionRequest) {
    guard let b = r.frames.min(by: { $0.key < $1.key })?.value else { return r.finish(with: AVError(.noImageAtTime)) }
    filter(AVAsynchronousCIImageFilteringRequest(r, CIImage(cvPixelBuffer: b)))
  }
}
/// Lays tracks over each other with their transforms, opacities and crops
private final class Layering: NSObject, AVVideoCompositing, @unchecked Sendable {
  var sourcePixelBufferAttributes: [String: any Sendable]? { [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA] }
  var requiredPixelBufferAttributesForRenderContext: [String: any Sendable] { [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA] }
  func renderContextChanged(_: AVVideoCompositionRenderContext) {}
  func startRequest(_ r: AVAsynchronousVideoCompositionRequest) {
    guard let i = r.videoCompositionInstruction as? AVVideoCompositionInstruction else { return r.finish(with: AVError(.invalidVideoComposition)) }
    guard let out = r.renderContext.newPixelBuffer() else { return r.finish(with: AVError(.outOfMemory)) }
    let drawn = out._draw { ctx, size in
      ctx.setFillColor(i.backgroundColor ?? CGColor(red: 0, green: 0, blue: 0, alpha: 1)); ctx.fill(CGRect(origin: .zero, size: size))
      // A video's origin is its upper left corner.
      ctx.translateBy(x: 0, y: size.height); ctx.scaleBy(x: 1, y: -1)
      ctx.concatenate(r.renderContext.renderTransform)
      for l in i.layerInstructions.reversed() {
        guard let b = r.frames[l.trackID], let picture = b._picture() else { continue }
        let whole = CGRect(x: 0, y: 0, width: picture.width, height: picture.height), t = r.compositionTime, opacity = l.held.opacity(at: t)
        guard opacity > 0 else { continue }
        ctx.saveGState()
        ctx.concatenate(l.held.transform(at: t))
        // Pixels that land on pixels, turned or not, need no smoothing.
        let m = ctx.ctm, near = { (x: CGFloat) in abs(x - x.rounded()) < 1e-6 }
        let exact = [m.a, m.b, m.c, m.d, m.tx, m.ty].allSatisfy(near) && abs(m.a) + abs(m.b) == 1 && abs(m.c) + abs(m.d) == 1
        if let crop = l.held.crop(at: t) { ctx.clip(to: crop.intersection(whole)) }
        ctx.setAlpha(opacity); ctx.interpolationQuality = exact ? .none : .high
        ctx.translateBy(x: 0, y: whole.height); ctx.scaleBy(x: 1, y: -1)
        ctx.draw(picture, in: whole)
        ctx.restoreGState()
      }
    }
    drawn ? r.finish(withComposedVideoFrame: out) : r.finish(with: AVError(.unknown))
  }
}
extension CVPixelBuffer {
  /// Draws into a BGRA buffer
  func _draw(_ f: (CGContext, CGSize) -> Void) -> Bool {
    CVPixelBufferLockBaseAddress(self, []); defer { CVPixelBufferUnlockBaseAddress(self, []) }
    let w = CVPixelBufferGetWidth(self), h = CVPixelBufferGetHeight(self)
    guard let base = CVPixelBufferGetBaseAddress(self), let ctx = CGContext(data: base, width: w, height: h, bitsPerComponent: 8, bytesPerRow: CVPixelBufferGetBytesPerRow(self), space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return false }
    f(ctx, CGSize(width: w, height: h)); ctx.flush(); return true
  }
  /// No larger than `most`
  func _picture(_ most: CGSize, _ colors: VideoColors) -> CGImage? { _picture(most).flatMap { Self._bright($0, colors) } }
  /// In sRGB
  private static func _bright(_ i: CGImage, _ colors: VideoColors) -> CGImage? {
    var data = Data(count: i.width * i.height * 4); let w = i.width, h = i.height
    let ok = data.withUnsafeMutableBytes { b in
      guard i._simRead(into: b.baseAddress!, bytesPerRow: w * 4) else { return false }
      colors.toSRGB(b.baseAddress!.assumingMemoryBound(to: UInt8.self), count: w * h, red: 0, blue: 2); return true
    }
    return ok ? Media.image(data, w, h) : i
  }
  private func _picture(_ most: CGSize) -> CGImage? {
    let whole = CGSize(width: CVPixelBufferGetWidth(self), height: CVPixelBufferGetHeight(self)), (w, h) = Media.fit(whole, most)
    guard let picture = _picture(), w < Int(whole.width) || h < Int(whole.height) else { return _picture() }
    guard let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return picture }
    c.interpolationQuality = .high; c.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h)); return c.makeImage()
  }
  func _picture() -> CGImage? {
    let w = CVPixelBufferGetWidth(self), h = CVPixelBufferGetHeight(self)
    if CVPixelBufferGetPixelFormatType(self) == kCVPixelFormatType_32BGRA {
      CVPixelBufferLockBaseAddress(self, .readOnly); defer { CVPixelBufferUnlockBaseAddress(self, .readOnly) }
      guard let base = CVPixelBufferGetBaseAddress(self) else { return nil }
      return CGImage._sim(bgrx: base, width: w, height: h, bytesPerRow: CVPixelBufferGetBytesPerRow(self))
    }
    return _simRGBA().flatMap { Media.image(Data($0), w, h) }
  }
}

/// An object whose class is only known while the app runs. The class counts as one whose init() is required, so the call goes through its own table.
open class _Made: NSObject { public required override init() { super.init() } }
private func made(_ t: AnyClass) -> NSObject { unsafeBitCast(t, to: _Made.Type.self).init() }

/// Makes the frames of a composition, one after the other.
final class Composer: @unchecked Sendable {
  let composition: AVVideoComposition, kind: PixelKind, compositor: any AVVideoCompositing
  /// The app's compositor, or nil for those that are built in
  var custom: (any AVVideoCompositing)? { compositor is Layering || compositor is Filtering ? nil : compositor }
  private let lock = NSLock()  // one frame at a time, also when a player and an output both ask
  let upright: Bool, rate: Double
  /// The tracks that the frames come from, with their places in the file and their sizes
  let parts: [(id: CMPersistentTrackID, stream: Int, w: Int, h: Int, colors: VideoColors)]
  private let movie: AVComposition?, end: Double
  private let context: AVVideoCompositionRenderContext, tool: AVVideoCompositionCoreAnimationTool?
  private static func kind(_ a: [String: any Sendable]?) -> PixelKind {
    let v = a?[kCVPixelBufferPixelFormatTypeKey as String] as Any?
    let all = (v as? [Any]) ?? (v as? [NSNumber]) ?? (v as? [OSType]) ?? (v as? [Int]) ?? v.map { [$0] } ?? []
    return all.lazy.compactMap { number($0).flatMap { PixelKind.of(OSType($0)) } }.first ?? PixelKind.of(kCVPixelFormatType_32BGRA)!
  }
  init?(_ c: AVVideoComposition, _ asset: AVAsset, given: (any AVVideoCompositing)? = nil, tool usesTool: Bool = false) {
    guard let info = asset.info, let video = info.video else { return nil }
    composition = c.copy() as! AVVideoComposition
    upright = c.held.filter != nil
    movie = asset.source as? AVComposition; end = info.duration
    let all = asset._tracks.filter { $0.mediaType == .video && $0.naturalSize.width > 0 }, needed = Set(c.instructions.flatMap { i in i.requiredSourceTrackIDs?.compactMap { ($0 as? NSNumber)?.int32Value } ?? all.map(\.trackID) } + c.instructions.map(\.passthroughTrackID))
    if upright { parts = all.prefix(1).map { ($0.trackID, $0.stream, Int(info.shown.width), Int(info.shown.height), $0.track.colors) } }
    else { let used = all.filter { needed.contains($0.trackID) }; parts = (used.isEmpty ? Array(all.prefix(1)) : used).map { ($0.trackID, $0.stream, Int($0.naturalSize.width), Int($0.naturalSize.height), $0.track.colors) } }
    rate = c.frameDuration.isNumeric && c.frameDuration > .zero ? 1 / c.frameDuration.seconds : video.rate > 0 ? video.rate : 30
    if let given { compositor = given }
    else if let f = c.held.filter { compositor = Filtering(f) }
    else if let t = c.customVideoCompositorClass { guard let made = made(t as AnyClass) as? any AVVideoCompositing else { return nil }; compositor = made }
    else { compositor = Layering() }
    kind = Self.kind(compositor.sourcePixelBufferAttributes)
    context = AVVideoCompositionRenderContext(composition, Self.kind(compositor.requiredPixelBufferAttributesForRenderContext).type)
    guard context.size.width >= 1, context.size.height >= 1 else { return nil }
    tool = usesTool ? c.animationTool : nil
    compositor.renderContextChanged(context)
  }
  // With several tracks, ffmpeg puts their pictures below each other into one, so that they stay together.
  private var sheet: (w: Int, h: Int) { (parts.map(\.w).max()! + parts.map(\.w).max()! % 2, parts.map(\.h).max()! + parts.map(\.h).max()! % 2) }
  var bytes: Int { parts.count == 1 ? kind.bytes(parts[0].w, parts[0].h) : kind.bytes(sheet.w, sheet.h * parts.count) }
  func arguments(_ url: URL, from start: Double, length: Double = .infinity, frames: Int? = nil) -> [String] {
    let range = "out_range=\(kind.full ? "full" : "limited")", length = parts.count > 1 ? min(length, max(0.001, end - start)) : length
    var a = ["-v", "error"] + (upright ? [] : ["-noautorotate"]) + ["-ss", String(max(0, start))] + Media.source(url)
    if parts.count == 1 { a += ["-map", "0:\(parts[0].stream)", "-vf", "fps=\(rate),scale=\(parts[0].w):\(parts[0].h):\(range)" + parts[0].colors.scale()] } else {
      let one = parts.enumerated().map { i, p in "[0:\(p.stream)]fps=\(rate),scale=\(p.w):\(p.h):\(range)\(p.colors.scale()),format=\(kind.name),pad=\(sheet.w):\(sheet.h):0:0,tpad=stop_duration=\(end + 1)[p\(i)]" }
      a += ["-filter_complex", one.joined(separator: ";") + ";" + parts.indices.map { "[p\($0)]" }.joined() + "vstack=inputs=\(parts.count)[out]", "-map", "[out]"]
    }
    if let frames { a += ["-frames:v", String(frames)] }
    return a + (length.isFinite ? ["-t", String(length)] : []) + ["-pix_fmt", kind.name, "-f", "rawvideo", "pipe:1"]
  }
  /// One frame's bytes
  func data(_ url: URL, at seconds: Double) -> Data? {
    guard let (p, out) = Media.start("ffmpeg", arguments(url, from: seconds, frames: 1)) else { return nil }
    let data = out.readDataToEndOfFile(); p.finish()
    return data.count == bytes ? data : nil
  }
  private func sources(_ data: Data, _ t: Double) -> [CMPersistentTrackID: CVPixelBuffer] {
    var all: [CMPersistentTrackID: CVPixelBuffer] = [:]
    for (i, p) in parts.enumerated() where movie?.shows(p.id, at: t) ?? true {
      if parts.count == 1 { all[p.id] = kind.buffer(data, p.w, p.h, p.colors); continue }
      var part = Data(capacity: kind.bytes(p.w, p.h)), at = 0
      for ((row, rows), (wide, high)) in zip(kind.planes(p.w, p.h), kind.planes(sheet.w, sheet.h)) {
        for y in 0..<rows { let from = at + (i * high + y) * wide; part.append(data[from..<from + row]) }
        at += wide * high * parts.count
      }
      all[p.id] = kind.buffer(part, p.w, p.h, p.colors)
    }
    return all
  }
  func frame(_ data: Data, at seconds: Double) throws -> CVPixelBuffer? {
    lock.lock(); defer { lock.unlock() }
    let n = (seconds * rate).rounded(), step = composition.frameDuration
    let time = abs(n / rate - seconds) < 1e-4 && step.isNumeric && step > .zero ? CMTimeMultiply(step, multiplier: Int32(n)) : CMTime(seconds: seconds, preferredTimescale: 90000)
    guard let i = composition.instructions.first(where: { $0.timeRange.containsTime(time) }) ?? (composition.held.filter != nil ? composition.instructions.last : nil) else { throw AVError(.invalidVideoComposition) }
    let given = sources(data, seconds)
    var out = given[i.passthroughTrackID] ?? given.min { $0.key < $1.key }?.value
    if composition.held.filter != nil || i.passthroughTrackID == kCMPersistentTrackID_Invalid {
      let wanted = i.requiredSourceTrackIDs.map { Set($0.compactMap { ($0 as? NSNumber)?.int32Value }) }
      let answer = AVAsynchronousVideoCompositionRequest.Answer()
      compositor.startRequest(AVAsynchronousVideoCompositionRequest(time, context, i, given.filter { wanted?.contains($0.key) ?? true }, answer))
      out = try answer.wait()
    }
    if let tool, let parent = tool.held.parent, let picture = out?._picture(), let b = context.newPixelBuffer() {
      for v in tool.held.videos { v.contents = picture; v.contentsGravity = .resize }
      // In a composition, layers count from the lower left corner unless the app flips them.
      parent.isGeometryFlipped.toggle(); defer { parent.isGeometryFlipped.toggle() }
      let drawn = b._draw { ctx, size in
        ctx.translateBy(x: 0, y: size.height); ctx.scaleBy(x: 1, y: -1)
        ctx.scaleBy(x: size.width / max(parent.bounds.width, 1), y: size.height / max(parent.bounds.height, 1))
        parent.render(in: ctx)
      }
      if drawn { out = b }
    }
    return out
  }
  func stop() { compositor.cancelAllPendingVideoCompositionRequests() }
}
