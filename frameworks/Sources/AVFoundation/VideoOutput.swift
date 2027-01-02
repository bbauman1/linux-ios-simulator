import CoreImage
import Foundation

// A player's frames as pixel buffers, for apps that draw video themselves, with Metal for example.

open class AVPlayerItemOutput: NSObject, @unchecked Sendable {
  open var suppressesPlayerRendering = false
  weak var item: AVPlayerItem?
  func left() {}
  /// The item's time when the clock of CACurrentMediaTime() shows `t`
  open func itemTime(forHostTime t: CFTimeInterval) -> CMTime {
    guard let item else { return .invalid }
    let at = item.at + (item.clock.map { (t - $0.host) * $0.rate } ?? 0)
    return CMTime(seconds: max(0, min(at, item.end ?? .infinity)), preferredTimescale: 1_000_000_000)
  }
  open func itemTime(forMachAbsoluteTime t: Int64) -> CMTime { itemTime(forHostTime: Double(t) / 1e9) }  // it counts nanoseconds here
  open func itemTime(for s: CVTimeStamp) -> CMTime { itemTime(forMachAbsoluteTime: Int64(s.hostTime)) }
}
public protocol AVPlayerItemOutputPullDelegate: NSObjectProtocol {
  func outputMediaDataWillChange(_ sender: AVPlayerItemOutput)
  func outputSequenceWasFlushed(_ output: AVPlayerItemOutput)
}
extension AVPlayerItemOutputPullDelegate {
  public func outputMediaDataWillChange(_ sender: AVPlayerItemOutput) {}
  public func outputSequenceWasFlushed(_ output: AVPlayerItemOutput) {}
}
public protocol AVPlayerItemOutputPushDelegate: NSObjectProtocol { func outputSequenceWasFlushed(_ output: AVPlayerItemOutput) }
extension AVPlayerItemOutputPushDelegate { public func outputSequenceWasFlushed(_ output: AVPlayerItemOutput) {} }

open class AVPlayerItemVideoOutput: AVPlayerItemOutput, @unchecked Sendable {
  private let kind: PixelKind, size: (Int, Int)?
  private let lock = NSRecursiveLock()
  private var frames: Frames<CVPixelBuffer>?, jumps = 0
  private weak var held: (any AVPlayerItemOutputPullDelegate)?
  private var queue: DispatchQueue?
  open var delegate: (any AVPlayerItemOutputPullDelegate)? { held }
  open var delegateQueue: DispatchQueue? { queue }
  open func setDelegate(_ d: (any AVPlayerItemOutputPullDelegate)?, queue q: DispatchQueue?) { held = d; queue = q }

  public init(pixelBufferAttributes a: [String: any Sendable]? = nil) {
    let v = a?[kCVPixelBufferPixelFormatTypeKey as String] as Any?, all = (v as? [Any]) ?? (v as? [NSNumber]) ?? (v as? [OSType]) ?? v.map { [$0] } ?? []
    let types = all.compactMap { number($0).map { OSType($0) } }
    if let odd = types.first, !types.contains(where: { PixelKind.of($0) != nil }) { NSLog("tapsim: a video output can't give pixels of the format %u, so they come as BGRA", odd) }
    kind = types.lazy.compactMap { PixelKind.of($0) }.first ?? PixelKind.of(kCVPixelFormatType_32BGRA)!
    if let w = number(a?[kCVPixelBufferWidthKey as String]), let h = number(a?[kCVPixelBufferHeightKey as String]), w >= 1, h >= 1 { size = (Int(w), Int(h)) } else { size = nil }
  }
  public convenience init(outputSettings s: [String: any Sendable]?) { self.init(pixelBufferAttributes: s) }
  public convenience init(pixelBufferAttributes a: CVPixelBufferAttributes) { self.init(pixelBufferAttributes: a.rawAttributes) }
  deinit { frames?.stop() }
  override func left() { lock.withLock { frames?.stop(); frames = nil } }

  /// The decoder for the item's place. It starts again after a jump.
  private func running(_ t: Double) -> Frames<CVPixelBuffer>? {
    guard let item, item.status == .readyToPlay, let video = item.asset.info?.video, let url = item.asset.source.location() else { return nil }
    if let frames, jumps == item.jumps { return frames }
    let flushed = frames != nil
    frames?.stop(); jumps = item.jumps
    let start = max(0, min(t, item.at))
    if let c = item.videoComposition {
      guard c.renderSize.width > 0, let made = item.compose() else { return nil }
      let kind = self.kind, size = self.size
      frames = Frames(made.arguments(url, from: start), bytes: made.bytes, from: start, rate: made.rate) { data, t in (try? made.frame(data, at: t)).flatMap { Self.convert($0, kind, size) } }
    } else {
      // As stored: an app turns the picture itself, with the track's preferredTransform.
      let (w, h) = size ?? (Int(video.size.width), Int(video.size.height)), kind = self.kind
      frames = Frames(url, from: start, w, h, rate: video.rate > 0 ? video.rate : 30, kind, video.colors, turned: false) { data, _ in kind.buffer(data, w, h, video.colors) }
    }
    if flushed, let held { let sent = _Sent(held); (queue ?? .main).async { let delegate = sent.value; delegate.outputSequenceWasFlushed(self) } }
    return frames
  }
  private static let converter = CIContext()
  private static func convert(_ b: CVPixelBuffer, _ kind: PixelKind, _ size: (Int, Int)?) -> CVPixelBuffer? {
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), (W, H) = size ?? (w, h)
    if CVPixelBufferGetPixelFormatType(b) == kind.type, w == W, h == H { return b }
    var made: CVPixelBuffer?
    guard CVPixelBufferCreate(nil, W, H, kind.type, nil, &made) == kCVReturnSuccess, let made else { return nil }
    converter.render(CIImage(cvPixelBuffer: b).transformed(by: CGAffineTransform(scaleX: CGFloat(W) / CGFloat(w), y: CGFloat(H) / CGFloat(h))), to: made)
    return made
  }

  open func hasNewPixelBuffer(forItemTime t: CMTime) -> Bool {
    guard t.isNumeric else { return false }
    return lock.withLock { running(t.seconds)?.hasNew(t.seconds) ?? false }
  }
  /// The frame for a time. It then counts as taken, but can be asked for again until the next one is due.
  open func copyPixelBuffer(forItemTime t: CMTime, itemTimeForDisplay d: UnsafeMutablePointer<CMTime>?) -> CVPixelBuffer? {
    guard t.isNumeric else { return nil }
    return lock.withLock {
      guard let f = running(t.seconds) else { return nil }
      _ = f.take(t.seconds)
      guard let last = f.last else { return nil }
      d?.pointee = CMTime(seconds: last.at, preferredTimescale: 90000)
      return last.picture
    }
  }
  public func pixelBufferAndDisplayTime(forItemTime t: CMTime) -> (pixelBuffer: CVReadOnlyPixelBuffer?, itemTimeForDisplay: CMTime) {
    var d = CMTime.invalid
    nonisolated(unsafe) let b = copyPixelBuffer(forItemTime: t, itemTimeForDisplay: &d)
    return (b.map { CVReadOnlyPixelBuffer(unsafeBuffer: $0) }, d)
  }
  /// Tells the delegate once, as soon as frames are there.
  open func requestNotificationOfMediaDataChange(withAdvanceInterval: TimeInterval) { look(0) }
  private func look(_ times: Int) {
    (queue ?? .main).asyncAfter(deadline: .now() + (times == 0 ? 0 : 0.02)) { [weak self] in
      guard let self, let item else { return }
      let f = lock.withLock { self.running(item.at) }
      if f?.hasAny == true { let delegate = held; delegate?.outputMediaDataWillChange(self) } else if times < 3000, item.status != .failed { look(times + 1) }
    }
  }
}

open class AVTimedMetadataGroup: NSObject, @unchecked Sendable {
  open var items: [AVMetadataItem], timeRange: CMTimeRange
  public init(items: [AVMetadataItem], timeRange: CMTimeRange) { self.items = items; self.timeRange = timeRange }
}
/// Files' timed notes aren't read here, so nothing comes.
public protocol AVPlayerItemMetadataOutputPushDelegate: AVPlayerItemOutputPushDelegate { func metadataOutput(_ output: AVPlayerItemMetadataOutput, didOutputTimedMetadataGroups groups: [AVTimedMetadataGroup], from track: AVPlayerItemTrack?) }
extension AVPlayerItemMetadataOutputPushDelegate { public func metadataOutput(_ output: AVPlayerItemMetadataOutput, didOutputTimedMetadataGroups groups: [AVTimedMetadataGroup], from track: AVPlayerItemTrack?) {} }
open class AVPlayerItemMetadataOutput: AVPlayerItemOutput, @unchecked Sendable {
  open private(set) weak var delegate: (any AVPlayerItemMetadataOutputPushDelegate)?
  open private(set) var delegateQueue: DispatchQueue?
  open var advanceIntervalForDelegateInvocation: TimeInterval = 0
  public init(identifiers: [String]? = nil) {}
  open func setDelegate(_ d: (any AVPlayerItemMetadataOutputPushDelegate)?, queue: DispatchQueue?) { delegate = d; delegateQueue = queue }
}
