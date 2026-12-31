import Foundation

// Shows frames that an app makes or decodes itself. Compressed frames have to go through VideoToolbox first.

public enum AVQueuedSampleBufferRenderingStatus: Int, Sendable { case unknown, rendering, failed }
public protocol AVQueuedSampleBufferRendering: NSObjectProtocol {
  var timebase: CMTimebase { get }
  func enqueue(_ sampleBuffer: CMSampleBuffer)
  func flush()
  var isReadyForMoreMediaData: Bool { get }
  func requestMediaDataWhenReady(on queue: DispatchQueue, using block: @escaping @Sendable () -> Void)
  func stopRequestingMediaData()
  var hasSufficientMediaDataForReliablePlaybackStart: Bool { get }
}

/// Waits with each frame until its time has come.
final class _FrameQueue: NSObject, @unchecked Sendable {
  static let room = 30
  private let lock = NSLock(), own = try! CMTimebase(sourceClock: .hostTimeClock)
  private var waiting: [CMSampleBuffer] = [], other: CMTimebase?, asks: (on: DispatchQueue, run: @Sendable () -> Void)?, asking = false
  private var state = AVQueuedSampleBufferRenderingStatus.unknown, problem: (any Error)?
  private var link: CADisplayLink?  // main thread only
  var show: (CGImage?) -> Void = { _ in }

  // On its own the layer follows the machine's clock.
  override init() { try? own.setRate(1, anchorTime: CMClock.hostTimeClock.time, immediateSourceTime: CMClock.hostTimeClock.time) }
  var status: AVQueuedSampleBufferRenderingStatus { lock.withLock { state } }
  var error: (any Error)? { lock.withLock { problem } }
  var control: CMTimebase? { get { lock.withLock { other } } set { lock.withLock { other = newValue }; wake() } }
  var timebase: CMTimebase { control ?? own }
  var ready: Bool { lock.withLock { waiting.count < Self.room } }

  func add(_ b: CMSampleBuffer) {
    lock.withLock {
      guard state != .failed else { return }
      if b.imageBuffer == nil, b.dataBuffer != nil {
        state = .failed
        problem = NSError(domain: "AVFoundationErrorDomain", code: -11833, userInfo: [NSLocalizedDescriptionKey: "Compressed frames can't be shown directly here. Decode them with VideoToolbox"])
        FileHandle.standardError.write(Data("AVSampleBufferDisplayLayer: compressed frames can't be shown directly, decode them with VideoToolbox\n".utf8))
        return
      }
      state = .rendering
      // By time, as frames may come in the order they were compressed in.
      let at = Self.isNow(b) ? 0 : waiting.lastIndex { Self.isNow($0) || CMTimeCompare($0.presentationTimeStamp, b.presentationTimeStamp) <= 0 }.map { $0 + 1 } ?? 0
      waiting.insert(b, at: at)
    }
    wake()
  }
  func flush(picture: Bool) {
    lock.withLock { waiting = []; state = .unknown; problem = nil }
    if picture { onMain { self.show(nil) } }
    wake()
  }
  func ask(_ q: DispatchQueue, _ f: @escaping @Sendable () -> Void) { lock.withLock { asks = (q, f) }; again() }
  func stopAsking() { lock.withLock { asks = nil } }

  private static func isNow(_ b: CMSampleBuffer) -> Bool {
    guard let all = CMSampleBufferGetSampleAttachmentsArray(b, createIfNecessary: false), all.count > 0, let first = all[0] as? NSDictionary else { return !b.presentationTimeStamp.isNumeric }
    return (first[kCMSampleAttachmentKey_DisplayImmediately] as? NSNumber)?.boolValue == true || !b.presentationTimeStamp.isNumeric
  }
  /// Asks for more, one call at a time, for as long as there is room.
  private func again() {
    let next: (on: DispatchQueue, run: @Sendable () -> Void)? = lock.withLock {
      guard let asks, !asking, waiting.count < Self.room else { return nil }
      asking = true; return asks
    }
    next?.on.async { next?.run(); self.lock.withLock { self.asking = false } }
  }
  private func wake() { onMain { self.step() } }
  @objc private func tick(_ l: CADisplayLink) { step() }
  private func step() {
    let now = timebase.time
    let (due, left): (CMSampleBuffer?, Bool) = lock.withLock {
      var due: CMSampleBuffer?
      while let b = waiting.first, Self.isNow(b) || CMTimeCompare(b.presentationTimeStamp, now) <= 0 { due = b; waiting.removeFirst() }
      return (due, !waiting.isEmpty || asks != nil)
    }
    if let due, let frame = due.imageBuffer.flatMap(Self.picture) { show(frame) }
    again()
    if left, link == nil { link = CADisplayLink(target: self, selector: #selector(tick(_:))); link?.add(to: .main, forMode: .common) }
    if !left { link?.invalidate(); link = nil }
  }
  private static func picture(_ b: CVImageBuffer) -> CGImage? {
    guard let bytes = b._simRGBA(), let from = CGDataProvider(data: Data(bytes) as NSData) else { return nil }
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b)
    return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: from, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  }
}
private func onMain(_ f: @escaping () -> Void) { if Thread.isMainThread { f() } else { let s = _Sent(f); DispatchQueue.main.async { s.value() } } }

open class AVSampleBufferDisplayLayer: CALayer, AVQueuedSampleBufferRendering, @unchecked Sendable {
  public static let failedToDecodeNotification = Notification.Name("AVSampleBufferDisplayLayerFailedToDecodeNotification")
  public static let requiresFlushToResumeDecodingDidChangeNotification = Notification.Name("AVSampleBufferDisplayLayerRequiresFlushToResumeDecodingDidChangeNotification")
  public static let readyForDisplayDidChangeNotification = Notification.Name("AVSampleBufferDisplayLayerReadyForDisplayDidChangeNotification")
  private var made: _FrameQueue?
  private var frames: _FrameQueue {
    if let made { return made }
    let q = _FrameQueue(); made = q
    q.show = { [weak self] image in
      guard let self else { return }
      if contents == nil { fit() }
      contents = image; isReadyForDisplay = image != nil
    }
    return q
  }
  open private(set) var isReadyForDisplay = false { didSet { if oldValue != isReadyForDisplay { NotificationCenter.default.post(name: Self.readyForDisplayDidChangeNotification, object: self) } } }
  open var videoGravity = AVLayerVideoGravity.resizeAspect { didSet { fit() } }
  private func fit() {
    contentsGravity = videoGravity == .resize ? .resize : videoGravity == .resizeAspectFill ? .resizeAspectFill : .resizeAspect
    masksToBounds = true
  }
  open var controlTimebase: CMTimebase? { get { frames.control } set { frames.control = newValue } }
  open var timebase: CMTimebase { frames.timebase }
  open var status: AVQueuedSampleBufferRenderingStatus { frames.status }
  open var error: (any Error)? { frames.error }
  open var requiresFlushToResumeDecoding: Bool { false }
  open var isReadyForMoreMediaData: Bool { frames.ready }
  open var hasSufficientMediaDataForReliablePlaybackStart: Bool { !frames.ready }
  open var preventsCapture = false, preventsDisplaySleepDuringVideoPlayback = true, preventsAutomaticBackgroundingDuringVideoPlayback = false
  open func enqueue(_ sampleBuffer: CMSampleBuffer) { frames.add(sampleBuffer) }
  open func flush() { frames.flush(picture: false) }
  open func flushAndRemoveImage() { frames.flush(picture: true) }
  @preconcurrency open func requestMediaDataWhenReady(on queue: DispatchQueue, using block: @escaping @Sendable () -> Void) { frames.ask(queue, block) }
  open func stopRequestingMediaData() { frames.stopAsking() }
  open var sampleBufferRenderer: AVSampleBufferVideoRenderer { AVSampleBufferVideoRenderer(frames) }
}

/// The same queue without the layer, so that it can be used away from the main thread.
open class AVSampleBufferVideoRenderer: NSObject, AVQueuedSampleBufferRendering, @unchecked Sendable {
  private let frames: _FrameQueue
  init(_ f: _FrameQueue) { frames = f }
  func follow(_ clock: CMTimebase?) { frames.control = clock }
  open var timebase: CMTimebase { frames.timebase }
  open var status: AVQueuedSampleBufferRenderingStatus { frames.status }
  open var error: (any Error)? { frames.error }
  open var requiresFlushToResumeDecoding: Bool { false }
  open var isReadyForMoreMediaData: Bool { frames.ready }
  open var hasSufficientMediaDataForReliablePlaybackStart: Bool { !frames.ready }
  open func enqueue(_ sampleBuffer: CMSampleBuffer) { frames.add(sampleBuffer) }
  open func flush() { frames.flush(picture: false) }
  @preconcurrency open func flush(removingDisplayedImage: Bool, completionHandler: (@Sendable () -> Void)? = nil) { frames.flush(picture: removingDisplayedImage); completionHandler?() }
  @preconcurrency open func requestMediaDataWhenReady(on queue: DispatchQueue, using block: @escaping @Sendable () -> Void) { frames.ask(queue, block) }
  open func stopRequestingMediaData() { frames.stopAsking() }
}
