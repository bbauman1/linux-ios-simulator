import Foundation
internal import SimSound

// A player with a clock of its own. It shows frames in its layers and plays the sound that belongs to them.

open class AVPlayerItem: _AVObject, NSCopying, @unchecked Sendable {
  /*@objc(AVPlayerItemStatus)*/ public enum Status: Int, Sendable { case unknown, readyToPlay, failed }
  public static let didPlayToEndTimeNotification = Notification.Name("AVPlayerItemDidPlayToEndTimeNotification")
  public static let failedToPlayToEndTimeNotification = Notification.Name("AVPlayerItemFailedToPlayToEndTimeNotification")
  public static let playbackStalledNotification = Notification.Name("AVPlayerItemPlaybackStalledNotification")
  public static let timeJumpedNotification = Notification.Name("AVPlayerItemTimeJumpedNotification")
  public static let newErrorLogEntryNotification = Notification.Name("AVPlayerItemNewErrorLogEntryNotification")
  public static let newAccessLogEntryNotification = Notification.Name("AVPlayerItemNewAccessLogEntryNotification")
  public static let mediaSelectionDidChangeNotification = Notification.Name("AVPlayerItemMediaSelectionDidChangeNotification")

  public let asset: AVAsset
  /*@objc*/ open internal(set) var status = Status.unknown { didSet { changed() } }
  /*@objc*/ open internal(set) var error: (any Error)?
  /*@objc*/ open internal(set) var isPlaybackLikelyToKeepUp = false
  /*@objc*/ open var isPlaybackBufferFull: Bool { false }
  /*@objc*/ open var isPlaybackBufferEmpty: Bool { status != .readyToPlay }
  open var forwardPlaybackEndTime = CMTime.invalid, reversePlaybackEndTime = CMTime.invalid
  open var preferredForwardBufferDuration = 0.0, preferredPeakBitRate = 0.0, preferredPeakBitRateForExpensiveNetworks = 0.0, preferredMaximumResolution = CGSize.zero
  open var canUseNetworkResourcesForLiveStreamingWhilePaused = false, automaticallyPreservesTimeOffsetFromLive = false, externalMetadata: [AVMetadataItem] = []
  open var audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.timeDomain
  /// Seconds into the media, moved by the player that has this item
  var at = 0.0
  /// Counts the jumps, so that the frames start again at the new place
  var jumps = 0
  /// The end was announced already
  var ended = false
  /// The player's clock: when `at` was right, and how fast it goes on from there
  var clock: (host: Double, rate: Double)? { didSet { if base != nil, clock?.rate != oldValue?.rate || clock == nil { follow() } } }
  private var base: CMTimebase?
  private func follow() { try? base?.setTime(currentTime()); try? base?.setRate(clock?.rate ?? 0) }
  open var timebase: CMTimebase? {
    guard status == .readyToPlay else { return nil }
    if base == nil { base = try? CMTimebase(sourceClock: .hostTimeClock) }
    follow(); return base
  }
  open var videoComposition: AVVideoComposition? { didSet { composer = nil; jumps += 1; let p = _Sent(owner); DispatchQueue.main.async { (p.value as? AVPlayer)?.shows() } } }
  open var audioMix: AVAudioMix? { didSet {
    if sounds != nil { DispatchQueue.global().async { self.mixSound(); DispatchQueue.main.async { (self.owner as? AVPlayer)?.sounds() } } }
    else { let p = _Sent(owner); DispatchQueue.main.async { (p.value as? AVPlayer)?.mixed() } }
  } }
  /// Of a composition, the tap gets all tracks at once.
  var tap: MTAudioProcessingTap? { audioMix?.tap(sounds == nil ? asset.info?.tracks.first { $0.kind == .audio }?.id : nil) }
  open var customVideoCompositor: (any AVVideoCompositing)? { compose()?.custom }
  private var composer: Composer?
  /// All sound tracks of a composition in one file. Then the volumes are already in it.
  private(set) var sounds: URL?
  private func mixSound() { sounds = (asset.source as? AVComposition)?.sound(audioMix) }
  private let making = NSLock()
  func compose() -> Composer? {
    making.withLock { if composer == nil, let c = videoComposition { composer = Composer(c, asset) }; return composer }
  }
  open private(set) var outputs: [AVPlayerItemOutput] = []
  open func add(_ o: AVPlayerItemOutput) { guard o.item == nil else { return }; o.item = self; outputs.append(o) }
  open func remove(_ o: AVPlayerItemOutput) { guard let i = outputs.firstIndex(where: { $0 === o }) else { return }; outputs.remove(at: i); o.item = nil; o.left() }
  private var asked = false
  public init(asset: AVAsset, automaticallyLoadedAssetKeys keys: [String]? = nil) { self.asset = asset }
  public convenience init(url: URL) { self.init(asset: AVURLAsset(url: url)) }
  func prepare() {
    guard !asked else { return }
    asked = true
    DispatchQueue.global().async {
      let ok = self.asset.info != nil && self.asset.source.location() != nil  // a composition is made into a file here
      self.mixSound()
      DispatchQueue.main.async {
        if ok { self.isPlaybackLikelyToKeepUp = true; self.status = .readyToPlay } else { self.error = AVError(.fileFormatNotRecognized); self.status = .failed }
      }
    }
  }
  private var isReady: Bool { status == .readyToPlay }
  open var duration: CMTime { isReady ? asset.duration : .indefinite }
  open var presentationSize: CGSize { isReady ? videoComposition?.renderSize ?? asset.info!.shown : .zero }
  open var tracks: [AVPlayerItemTrack] { isReady ? asset._tracks.map(AVPlayerItemTrack.init) : [] }
  /// All of it as soon as it is ready, unless it is a stream without an end
  /*@objc*/ open var loadedTimeRanges: [NSValue] { isReady && duration.isNumeric ? [NSValue(timeRange: CMTimeRange(start: .zero, duration: duration))] : [] }
  open var seekableTimeRanges: [NSValue] { loadedTimeRanges }
  open var canPlayFastForward: Bool { true }
  open var canPlayReverse: Bool { false }
  open func currentTime() -> CMTime { CMTime(seconds: at, preferredTimescale: 1_000_000_000) }
  open func currentDate() -> Date? { nil }
  /// Where playing ends, or nil for a stream without an end
  var end: Double? { forwardPlaybackEndTime.isNumeric ? forwardPlaybackEndTime.seconds : isReady && duration.isNumeric ? duration.seconds : nil }
  open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completionHandler h: ((Bool) -> Void)?) {
    if t.isNumeric || t.isPositiveInfinity { at = max(0, min(t.isNumeric ? t.seconds : .infinity, end ?? (t.isNumeric ? .infinity : at))); jumps += 1; ended = false }
    let done = _Sent(h)
    DispatchQueue.main.async {
      (self.owner as? AVPlayer)?.jumped()
      NotificationCenter.default.post(name: Self.timeJumpedNotification, object: self)
      done.value?(t.isValid)
    }
  }
  open func seek(to t: CMTime, completionHandler h: ((Bool) -> Void)?) { seek(to: t, toleranceBefore: .positiveInfinity, toleranceAfter: .positiveInfinity, completionHandler: h) }
  @discardableResult open func seek(to t: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t) { c.resume(returning: $0) } } }
  @discardableResult open func seek(to t: CMTime, toleranceBefore b: CMTime, toleranceAfter a: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t, toleranceBefore: b, toleranceAfter: a) { c.resume(returning: $0) } } }
  open func cancelPendingSeeks() {}
  open func step(byCount n: Int) { at = max(0, at + Double(n) / max(asset.info?.video?.rate ?? 30, 1)); jumps += 1; (owner as? AVPlayer)?.jumped() }
  open func copy(with zone: NSZone? = nil) -> Any { let i = AVPlayerItem(asset: asset); i.forwardPlaybackEndTime = forwardPlaybackEndTime; i.videoComposition = videoComposition; i.audioMix = audioMix; return i }
}
struct _Sent<T>: @unchecked Sendable { let value: T; init(_ v: T) { value = v } }
extension Notification.Name {
  public static let AVPlayerItemDidPlayToEndTime = AVPlayerItem.didPlayToEndTimeNotification, AVPlayerItemFailedToPlayToEndTime = AVPlayerItem.failedToPlayToEndTimeNotification
  public static let AVPlayerItemPlaybackStalled = AVPlayerItem.playbackStalledNotification, AVPlayerItemTimeJumped = AVPlayerItem.timeJumpedNotification
  public static let AVPlayerItemNewErrorLogEntry = AVPlayerItem.newErrorLogEntryNotification, AVPlayerItemNewAccessLogEntry = AVPlayerItem.newAccessLogEntryNotification
}
public let AVPlayerItemFailedToPlayToEndTimeErrorKey = "AVPlayerItemFailedToPlayToEndTimeErrorKey"
open class AVPlayerItemTrack: NSObject, @unchecked Sendable { public let assetTrack: AVAssetTrack?; open var isEnabled = true; init(_ t: AVAssetTrack) { assetTrack = t } }
public struct AVAudioTimePitchAlgorithm: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let timeDomain = Self(rawValue: "TimeDomain"), spectral = Self(rawValue: "Spectral"), varispeed = Self(rawValue: "Varispeed") }
public enum AVPlayerAudiovisualBackgroundPlaybackPolicy: Int, Sendable { case automatic = 1, pauses, continuesIfPossible }

open class AVPlayer: _AVObject, @unchecked Sendable {
  /*@objc(AVPlayerStatus)*/ public enum Status: Int, Sendable { case unknown, readyToPlay, failed }
  /*@objc(AVPlayerTimeControlStatus)*/ public enum TimeControlStatus: Int, Sendable { case paused, waitingToPlayAtSpecifiedRate, playing }
  public enum ActionAtItemEnd: Int, Sendable { case advance, pause, none }
  public struct WaitingReason: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let toMinimizeStalls = Self(rawValue: "AVPlayerWaitingToMinimizeStallsReason"), evaluatingBufferingRate = Self(rawValue: "AVPlayerWaitingWhileEvaluatingBufferingRateReason"), noItemToPlay = Self(rawValue: "AVPlayerWaitingWithNoItemToPlayReason") }
  public static let rateDidChangeNotification = Notification.Name("AVPlayerRateDidChangeNotification")
  public static let eligibleForHDRPlaybackDidChangeNotification = Notification.Name("AVPlayerEligibleForHDRPlaybackDidChangeNotification")

  /*@objc*/ open internal(set) var currentItem: AVPlayerItem? { didSet { attach(oldValue) } }
  private var wanted: Float = 0
  private var clock: _Clock?, last: Double?, wasReady = false
  private struct Watch { let id: Int, period: Double?, times: [Double], queue: DispatchQueue?, call: (CMTime) -> Void; var mark: Double }
  private var watches: [Watch] = [], ids = 0
  private var frames: Frames<CGImage>?, framesFor: (AVPlayerItem, Int)?
  private var layers: [_Weak] = []
  fileprivate struct _Weak { weak var layer: AVPlayerLayer? }
  /// The picture shown now, for layers that join later
  fileprivate private(set) var picture: CGImage?

  public override init() { super.init() }
  public init(playerItem: AVPlayerItem?) { super.init(); currentItem = playerItem; attach(nil) }
  public init(url: URL) { super.init(); currentItem = AVPlayerItem(url: url); attach(nil) }
  deinit { quiet(); frames?.stop(); let c = clock; if Thread.isMainThread { c?.stop() } else { DispatchQueue.main.async { c?.stop() } } }

  /*@objc*/ open var status: Status { currentItem?.status == .failed ? .failed : .readyToPlay }
  /*@objc*/ open var error: (any Error)? { currentItem?.error }
  open var defaultRate: Float = 1
  /*@objc*/ open var rate: Float { get { wanted } set { guard newValue != wanted, newValue == 0 || !SoundEvents.onCall else { return }; if newValue != 0 { SoundEvents.join(self) }; wanted = newValue; update(); NotificationCenter.default.post(name: Self.rateDidChangeNotification, object: self) } }
  /*@objc*/ open var timeControlStatus: TimeControlStatus { wanted == 0 ? .paused : currentItem?.status == .readyToPlay ? .playing : .waitingToPlayAtSpecifiedRate }
  open var reasonForWaitingToPlay: WaitingReason? { timeControlStatus != .waitingToPlayAtSpecifiedRate ? nil : currentItem == nil ? .noItemToPlay : .toMinimizeStalls }
  open var volume: Float = 1 { didSet { mix(); changed() } }
  open var isMuted = false { didSet { mix(); changed() } }
  open var actionAtItemEnd = ActionAtItemEnd.pause
  open var automaticallyWaitsToMinimizeStalling = true, allowsExternalPlayback = true, usesExternalPlaybackWhileExternalScreenIsActive = false, preventsDisplaySleepDuringVideoPlayback = true, appliesMediaSelectionCriteriaAutomatically = true
  open var audiovisualBackgroundPlaybackPolicy = AVPlayerAudiovisualBackgroundPlaybackPolicy.automatic
  open var isExternalPlaybackActive: Bool { false }
  open class var eligibleForHDRPlayback: Bool { false }
  open func play() { rate = defaultRate }
  open func pause() { rate = 0 }
  open func playImmediately(atRate r: Float) { rate = r }
  open func setRate(_ r: Float, time: CMTime, atHostTime: CMTime) { if time.isNumeric { seek(to: time) }; rate = r }
  @preconcurrency open func preroll(atRate r: Float, completionHandler h: (@Sendable (Bool) -> Void)?) { DispatchQueue.main.async { h?(true) } }
  @discardableResult open func preroll(atRate r: Float) async -> Bool { await withCheckedContinuation { c in preroll(atRate: r) { c.resume(returning: $0) } } }
  open func cancelPendingPrerolls() {}
  open func replaceCurrentItem(with item: AVPlayerItem?) { guard item !== currentItem else { return }; currentItem = item }

  open func currentTime() -> CMTime { currentItem?.currentTime() ?? .zero }
  open func seek(to t: CMTime) { seek(to: t, completionHandler: { _ in }) }
  open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) { seek(to: t) }
  @preconcurrency open func seek(to t: CMTime, completionHandler h: @escaping @Sendable (Bool) -> Void) {
    guard let item = currentItem else { DispatchQueue.main.async { h(false) }; return }
    item.seek(to: t, completionHandler: h)
  }
  @preconcurrency open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime, completionHandler h: @escaping @Sendable (Bool) -> Void) { seek(to: t, completionHandler: h) }
  @discardableResult open func seek(to t: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t) { c.resume(returning: $0) } } }
  @discardableResult open func seek(to t: CMTime, toleranceBefore: CMTime, toleranceAfter: CMTime) async -> Bool { await withCheckedContinuation { c in seek(to: t) { c.resume(returning: $0) } } }

  @preconcurrency open func addPeriodicTimeObserver(forInterval i: CMTime, queue: DispatchQueue?, using block: @escaping @Sendable (CMTime) -> Void) -> Any {
    ids += 1; watches.append(Watch(id: ids, period: max(i.seconds.isFinite ? i.seconds : 1, 0.001), times: [], queue: queue, call: block, mark: -.infinity)); return ids
  }
  @preconcurrency open func addBoundaryTimeObserver(forTimes times: [NSValue], queue: DispatchQueue?, using block: @escaping @Sendable () -> Void) -> Any {
    ids += 1; watches.append(Watch(id: ids, period: nil, times: times.map(\.timeValue.seconds), queue: queue, call: { _ in block() }, mark: currentItem?.at ?? 0)); return ids
  }
  open func removeTimeObserver(_ o: Any) { watches.removeAll { $0.id == o as? Int } }

  // MARK: Playing

  private func attach(_ old: AVPlayerItem?) {
    if old !== currentItem { old?.owner = nil; old?.clock = nil }
    currentItem?.owner = self
    currentItem?.prepare()
    last = nil; frames?.stop(); frames = nil; framesFor = nil
    quiet(); sound = nil; soundFor = nil
    update()
  }
  override func changed() {
    super.changed()
    // An item that becomes ready starts the clock
    let ready = currentItem?.status == .readyToPlay
    if ready != wasReady { wasReady = ready; update() }
  }
  private func update() {
    onMain { [weak self] in
      guard let self else { return }
      changed()
      let runs = timeControlStatus == .playing
      if !runs { currentItem?.clock = nil }
      if runs { if clock == nil { clock = _Clock(self) } } else { clock?.stop(); clock = nil; last = nil }
      if runs { sing() } else { simsound_player_pause(sound); soundFor = nil; draw() }
    }
  }
  /// After a seek: the new place shows and is reported, also while paused.
  func jumped() { for i in watches.indices { watches[i].mark = watches[i].period == nil ? currentItem?.at ?? 0 : -.infinity }; draw(); tell(); changed() }
  fileprivate func tick(_ now: Double) {
    guard let item = currentItem, item.status == .readyToPlay else { return }
    let step = last.map { max(0, min(now - $0, 0.25)) } ?? 0
    last = now
    item.at = max(0, item.at + step * Double(wanted))
    let ended = item.end.map { item.at >= $0 } ?? false
    item.clock = ended ? nil : (now, Double(wanted))
    if ended { item.at = item.end!; simsound_player_pause(sound) } else { sing(); if item.audioMix != nil { mix() } }
    draw(); tell()
    guard ended, wanted > 0, !item.ended else { if !ended { item.ended = false }; return }
    item.ended = true
    if actionAtItemEnd == .pause { rate = 0 } else if actionAtItemEnd == .advance { advance() }
    NotificationCenter.default.post(name: AVPlayerItem.didPlayToEndTimeNotification, object: item)
  }
  func advance() { rate = 0 }
  private func tell() {
    guard let at = currentItem?.at else { return }
    let time = CMTime(seconds: at, preferredTimescale: 1_000_000_000)
    for i in watches.indices.reversed() where i < watches.count {
      var w = watches[i], due = false
      if let p = w.period { due = floor(at / p) != floor(w.mark / p) || w.mark == -.infinity } else { due = w.times.contains { $0 > w.mark && $0 <= at } }
      w.mark = at
      watches[i] = w
      guard due else { continue }
      let call = _Sent(w.call)
      if let q = w.queue, q !== DispatchQueue.main { q.async { call.value(time) } } else { w.call(time) }
    }
  }

  // MARK: Sound

  private var tap: MTAudioProcessingTap?
  private func quiet() { simsound_player_close(sound); tap?._unprepare(); tap = nil }
  private var sound: OpaquePointer?, soundFor: (jumps: Int, rate: Float)?
  func mix() {
    guard sound != nil else { return }
    let own: Float = currentItem.flatMap { i -> Float? in i.sounds != nil ? 1 : i.audioMix.flatMap { m in i.asset.info?.tracks.first { $0.kind == .audio }.map { m.volume(of: $0.id, at: i.at) } } } ?? 1
    simsound_player_set_volume(sound, isMuted ? 0 : volume * own, 0, 0)
  }
  /// Another mix. A tap needs a new start, but only if the sound doesn't have it yet.
  func mixed() { if sound != nil, currentItem?.tap !== tap { sounds() } else { mix() } }
  /// Another file with sound
  func sounds() { quiet(); sound = nil; soundFor = nil; if timeControlStatus == .playing { sing() } }
  /// Another composition: the picture is made again.
  func shows() { draw(); changed() }
  /// Starts the sound at the picture's place, or keeps it there. Backwards there is none.
  private func sing() {
    guard let item = currentItem, item.status == .readyToPlay, item.asset.info?.tracks.contains(where: { $0.kind == .audio }) == true else { return }
    if sound == nil {
      guard let url = item.sounds ?? item.asset.source.location() else { return }
      sound = simsound_player_open(url.isFileURL ? url.path : url.absoluteString); mix()
      if let tap = item.tap {
        self.tap = tap; tap._prepare(4096)
        simsound_player_set_filter(sound, { Unmanaged<MTAudioProcessingTap>.fromOpaque($0!).takeUnretainedValue()._process($1!, Int($2), at: $3, begins: $4 & Int32(SIMSOUND_BEGINS) != 0, ends: $4 & Int32(SIMSOUND_ENDS) != 0) }, Unmanaged.passUnretained(tap).toOpaque())
      }
    }
    if soundFor?.jumps == item.jumps, soundFor?.rate == wanted { return simsound_player_follow(sound, item.at) }
    soundFor = (item.jumps, wanted)
    if wanted > 0 { simsound_player_play(sound, item.at, Double(wanted), 0) } else { simsound_player_pause(sound) }
  }

  // MARK: Pictures

  fileprivate func join(_ l: AVPlayerLayer) { layers.append(_Weak(layer: l)); l.show(picture); update() }
  fileprivate func leave(_ l: AVPlayerLayer) { layers.removeAll { $0.layer == nil || $0.layer === l }; if layers.isEmpty { frames?.stop(); frames = nil; framesFor = nil } }
  private func draw() {
    guard layers.contains(where: { $0.layer != nil }), let item = currentItem, item.status == .readyToPlay, let info = item.asset.info, info.video != nil, let url = item.asset.source.location(), !item.outputs.contains(where: \.suppressesPlayerRendering) else { return }
    if framesFor?.0 !== item || framesFor?.1 != item.jumps {
      frames?.stop()
      let (w, h) = Media.fit(info.shown, CGSize(width: 1280, height: 1280))
      if item.videoComposition != nil {
        guard let c = item.compose() else { return }
        frames = Frames(c.arguments(url, from: item.at), bytes: c.bytes, from: item.at, rate: c.rate) { (try? c.frame($0, at: $1))?._picture() }
      } else { frames = Frames(url, from: item.at, w, h, rate: 30, PixelKind.of(kCVPixelFormatType_32RGBA)!, info.video!.colors, turned: true) { data, _ in Media.image(data, w, h) } }
      framesFor = (item, item.jumps)
    }
    if let new = frames?.take(item.at) { picture = new; for l in layers { l.layer?.show(new) } }
    // Paused: the first frame still comes, a moment later
    else if clock == nil, frames?.ended == false, frames?.shown == false { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in if self?.clock == nil { self?.draw() } } }
  }
}
private func onMain(_ f: @escaping () -> Void) { if Thread.isMainThread { f() } else { let s = _Sent(f); DispatchQueue.main.async { s.value() } } }
private final class _Clock: NSObject, @unchecked Sendable {
  weak var player: AVPlayer?
  private var link: CADisplayLink?
  init(_ p: AVPlayer) {
    player = p
    super.init()
    link = CADisplayLink(target: self, selector: #selector(tick(_:)))
    link?.add(to: .main, forMode: .common)
  }
  @objc func tick(_ l: CADisplayLink) { if let player { player.tick(l.timestamp) } else { stop() } }
  func stop() { link?.invalidate(); link = nil }
}

open class AVQueuePlayer: AVPlayer, @unchecked Sendable {
  private var queue: [AVPlayerItem] = []
  public override init() { super.init(); actionAtItemEnd = .advance }
  public init(items: [AVPlayerItem]) { super.init(playerItem: items.first); queue = Array(items.dropFirst()); actionAtItemEnd = .advance }
  public override init(playerItem: AVPlayerItem?) { super.init(playerItem: playerItem); actionAtItemEnd = .advance }
  public override init(url: URL) { super.init(url: url); actionAtItemEnd = .advance }
  open func items() -> [AVPlayerItem] { (currentItem.map { [$0] } ?? []) + queue }
  open func advanceToNextItem() { currentItem = queue.isEmpty ? nil : queue.removeFirst() }
  override func advance() { advanceToNextItem(); if currentItem == nil { rate = 0 } }
  open func canInsert(_ item: AVPlayerItem, after: AVPlayerItem?) -> Bool { !items().contains { $0 === item } }
  open func insert(_ item: AVPlayerItem, after: AVPlayerItem?) {
    guard currentItem != nil else { currentItem = item; return }
    if let after, after !== currentItem, let i = queue.firstIndex(where: { $0 === after }) { queue.insert(item, at: i + 1) } else if after != nil { queue.insert(item, at: 0) } else { queue.append(item) }
    item.prepare()
  }
  open func remove(_ item: AVPlayerItem) { if item === currentItem { advanceToNextItem() } else { queue.removeAll { $0 === item } } }
  open func removeAllItems() { queue = []; currentItem = nil }
}
/// Plays one item over and over: copies of it follow each other in the queue.
open class AVPlayerLooper: _AVObject, @unchecked Sendable {
  public enum Status: Int, Sendable { case unknown, ready, failed, cancelled }
  open private(set) var status = Status.ready { didSet { changed() } }
  open private(set) var loopCount = 0 { didSet { changed() } }
  open var error: (any Error)? { nil }
  open private(set) var loopingPlayerItems: [AVPlayerItem] = []
  private weak var player: AVQueuePlayer?
  private var token: (any NSObjectProtocol)?
  public init(player: AVQueuePlayer, templateItem: AVPlayerItem, timeRange: CMTimeRange = .invalid) {
    self.player = player
    super.init()
    loopingPlayerItems = (0..<3).map { _ in
      let i = templateItem.copy() as! AVPlayerItem
      if timeRange.isValid { i.at = timeRange.start.seconds; i.forwardPlaybackEndTime = timeRange.end }
      return i
    }
    player.removeAllItems()
    for i in loopingPlayerItems { player.insert(i, after: nil) }
    player.actionAtItemEnd = .advance
    let start = timeRange.isValid ? timeRange.start.seconds : 0
    token = NotificationCenter.default.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: nil, queue: nil) { [weak self] n in
      guard let self, status == .ready, let i = n.object as? AVPlayerItem, loopingPlayerItems.contains(where: { $0 === i }), let player = self.player else { return }
      loopCount += 1
      i.at = start; i.jumps += 1; i.ended = false
      if player.canInsert(i, after: nil) { player.insert(i, after: nil) }
    }
  }
  deinit { if let token { NotificationCenter.default.removeObserver(token) } }
  open func disableLooping() { status = .cancelled }
}

open class AVPlayerLayer: CALayer, @unchecked Sendable {
  private var held: AVPlayer?
  public convenience init(player: AVPlayer?) { self.init(); self.player = player }
  open var player: AVPlayer? {
    get { held }
    set {
      guard newValue !== held else { return }
      held?.leave(self); held = newValue
      if let held { held.join(self) } else { show(nil) }
    }
  }
  open var videoGravity = AVLayerVideoGravity.resizeAspect { didSet { fit() } }
  // Layers keep values by name, and players are often watched with "readyForDisplay".
  open private(set) var isReadyForDisplay = false { didSet { if isReadyForDisplay != oldValue { for name in ["readyForDisplay", "isReadyForDisplay"] { setValue(isReadyForDisplay, forKey: name) } } } }
  open var pixelBufferAttributes: [String: Any]?
  /// Where the picture is inside the layer
  open var videoRect: CGRect {
    guard let s = held?.currentItem?.presentationSize, s.width > 0 else { return .zero }
    if videoGravity == .resize { return bounds }
    if videoGravity == .resizeAspect { return AVMakeRect(aspectRatio: s, insideRect: bounds) }
    let k = max(bounds.width / s.width, bounds.height / s.height), z = CGSize(width: s.width * k, height: s.height * k)
    return CGRect(x: bounds.midX - z.width / 2, y: bounds.midY - z.height / 2, width: z.width, height: z.height)
  }
  private func fit() {
    contentsGravity = videoGravity == .resize ? .resize : videoGravity == .resizeAspectFill ? .resizeAspectFill : .resizeAspect
    masksToBounds = true  // a filling picture ends at the layer's edge
  }
  fileprivate func show(_ image: CGImage?) {
    if contents == nil { fit() }
    contents = image; isReadyForDisplay = image != nil
  }
}
