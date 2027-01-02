@_spi(Simulator) import AudioToolbox
import Foundation
internal import SimSound

// Plays sound that an app takes apart itself, in time with a clock that it shares with pictures.

/// Sound as it waits to be heard. The mixer's thread asks for it.
private final class Waiting: @unchecked Sendable {
  struct Part { var start: Double, rate: Double, sound: [[Float]]; var end: Double { start + Double(sound[0].count) / rate } }
  static let room = 1.0
  let lock = NSLock()
  private var parts: [Part] = [], place = 0.0, decoder: (about: AudioStreamBasicDescription, does: _SoundDecoder)?
  private var asks: (on: DispatchQueue, run: @Sendable () -> Void)?, asking = false
  var volume: Float = 1, muted = false, varies = false, state = AVQueuedSampleBufferRenderingStatus.unknown, problem: (any Error)?, clock: CMTimebase?
  var filled: (() -> Void)?
  private var voice: OpaquePointer?, stretch: (does: OpaquePointer, channels: Int, rate: Double)?
  deinit { simsound_stretch_close(stretch?.does) }

  private var length: Double { parts.last.map { max(0, $0.end - max(place, parts[0].start)) } ?? 0 }
  var ready: Bool { lock.withLock { length < Self.room } }
  /// Enough to begin with, or all there is.
  var enough: Bool { lock.withLock { length > 0.1 || !parts.isEmpty && asks == nil } }

  func add(_ buffer: CMSampleBuffer) {
    lock.withLock {
      guard state != .failed else { return }
      guard let about = buffer.formatDescription?.audioStreamBasicDescription, let sound = samples(buffer, about) else {
        state = .failed; problem = NSError(domain: "AVFoundationErrorDomain", code: -11833, userInfo: [NSLocalizedDescriptionKey: "This kind of sound can't be decoded here"]); return
      }
      state = .rendering
      guard let first = sound.first, !first.isEmpty else { return }
      let start = buffer.presentationTimeStamp.isNumeric ? buffer.presentationTimeStamp.seconds : parts.last?.end ?? place
      parts.append(Part(start: start, rate: about.mSampleRate, sound: sound))
    }
    filled?(); again()
  }
  private func samples(_ buffer: CMSampleBuffer, _ about: AudioStreamBasicDescription) -> [[Float]]? {
    if about.mFormatID == kAudioFormatLinearPCM { return try? buffer.withAudioBufferList { list, _ in _simSamples(about, list) } }
    if decoder.map({ $0.about.mFormatID != about.mFormatID || $0.about.mSampleRate != about.mSampleRate || $0.about.mChannelsPerFrame != about.mChannelsPerFrame }) ?? true {
      guard let new = _SoundDecoder(about) else { return nil }
      new.cookie = buffer.formatDescription?.magicCookie
      decoder = (about, new)
    }
    guard let data = buffer.dataBuffer, let bytes = try? data.dataBytes(), let table = try? buffer.audioStreamPacketDescriptions() else { return nil }
    return bytes.withUnsafeBytes { all in
      var sound: [[Float]] = []
      for packet in table {
        let from = Int(packet.mStartOffset), to = from + Int(packet.mDataByteSize); guard from >= 0, from <= to, to <= all.count else { break }
        let part = decoder!.does.decode(UnsafeRawBufferPointer(rebasing: all[from..<to])); if sound.isEmpty { sound = part } else { for c in sound.indices where c < part.count { sound[c] += part[c] } }
      }
      return sound
    }
  }
  func clear() { lock.withLock { parts = []; decoder?.does.reset(); if let stretch { simsound_stretch_reset(stretch.does) }; state = .unknown; problem = nil }; again() }
  /// Forgets what comes after a time, unless that time has been heard already.
  func clear(from time: Double) -> Bool {
    let did = lock.withLock { () -> Bool in
      guard clock.map({ $0.rate == 0 || $0.time.seconds < time }) ?? true else { return false }
      parts.removeAll { $0.start >= time }
      if let last = parts.last, last.end > time { let keep = max(0, Int(((time - last.start) * last.rate).rounded())); parts[parts.count - 1].sound = last.sound.map { Array($0.prefix(keep)) } }
      parts.removeAll { $0.sound[0].isEmpty }; return true
    }
    again(); return did
  }
  func ask(_ queue: DispatchQueue, _ run: @escaping @Sendable () -> Void) { lock.withLock { asks = (queue, run) }; again() }
  func stopAsking() { lock.withLock { asks = nil }; filled?() }
  /// Asks for more, one call at a time, for as long as there is room.
  func again() {
    let next = lock.withLock { () -> (on: DispatchQueue, run: @Sendable () -> Void)? in guard let asks, !asking, length < Self.room else { return nil }; asking = true; return asks }
    next?.on.async { next?.run(); self.lock.withLock { self.asking = false } }
  }

  /// The mixer uses this for as long as the clock runs.
  func play(_ on: Bool) {
    if on {
      lock.withLock {
        guard voice == nil, clock != nil else { return }
        voice = simsound_voice_start_with_rate({ context, out, frames, time in Unmanaged<Waiting>.fromOpaque(context!).takeUnretainedValue().give(out!, Int(frames), time) }, Unmanaged.passRetained(self).toOpaque(), parts.first?.rate ?? 48000, 480)
      }
    } else if let old = lock.withLock({ () -> OpaquePointer? in defer { voice = nil }; return voice }) { simsound_voice_stop(old); Unmanaged.passUnretained(self).release() }
  }
  private func give(_ out: UnsafeMutablePointer<Float>, _ wanted: Int, _ heard: Int64) {
    lock.lock(); defer { lock.unlock(); again() }
    guard let clock, let voice, clock.rate > 0 else { return }
    let speed = clock.rate, ahead = heard > 0 ? (Double(heard) - Double(DispatchTime.now().uptimeNanoseconds)) / 1e9 : 0, now = clock.time.seconds + max(0, min(ahead, 1)) * speed
    // Stretching looks ahead, so it is that much further in the sound.
    if abs(now - place) > (speed == 1 || varies ? 0.04 : 0.3) { place = now; if let stretch { simsound_stretch_reset(stretch.does) } }
    while let first = parts.first, first.end <= place { parts.removeFirst() }
    guard let first = parts.first else { place += Double(wanted) * speed / 48000; return }
    let rate = first.rate, channels = first.sound.count, loud = muted ? 0 : max(0, volume)
    simsound_voice_set_rate(voice, varies ? rate * speed : rate)
    if speed == 1 || varies {
      let sound = take(wanted, rate, channels)
      for i in 0..<wanted { out[2 * i] = sound[0][i] * loud; out[2 * i + 1] = sound[channels > 1 ? 1 : 0][i] * loud }
    } else {
      if stretch == nil || stretch!.channels != channels || stretch!.rate != rate { simsound_stretch_close(stretch?.does); stretch = (simsound_stretch_open(UInt32(channels), rate), channels, rate) }
      let given = take(Int(simsound_stretch_needs(stretch!.does, speed, UInt32(wanted))), rate, channels); let made = [[Float]](repeating: .init(repeating: 0, count: wanted), count: channels)
      let ins = given.map { one in let p = UnsafeMutablePointer<Float>.allocate(capacity: max(1, one.count)); p.initialize(from: one, count: one.count); return UnsafePointer(p) as UnsafePointer<Float>? }
      let outs = made.map { one in let p = UnsafeMutablePointer<Float>.allocate(capacity: wanted); p.initialize(from: one, count: wanted); return p as UnsafeMutablePointer<Float>? }
      defer { ins.forEach { $0?.deallocate() }; outs.forEach { $0?.deallocate() } }
      simsound_stretch_run(stretch!.does, speed, ins, UInt32(given[0].count), outs, UInt32(wanted))
      for i in 0..<wanted { out[2 * i] = outs[0]![i] * loud; out[2 * i + 1] = outs[channels > 1 ? 1 : 0]![i] * loud }
    }
  }
  /// The next frames, with silence where there is nothing. Buffers whose times are a hair apart follow each other without a gap.
  private func take(_ wanted: Int, _ rate: Double, _ channels: Int) -> [[Float]] {
    var made = [[Float]](repeating: .init(repeating: 0, count: wanted), count: channels), done = 0
    while done < wanted, let part = parts.first, part.rate == rate, part.sound.count == channels {
      var index = Int(((place - part.start) * rate).rounded())
      if index < 0 { if place - part.start < -0.003 { let skip = min(-index, wanted - done); done += skip; place += Double(skip) / rate; continue }; index = 0; place = part.start }
      let many = min(wanted - done, part.sound[0].count - index)
      if many > 0 { for c in 0..<channels { made[c].replaceSubrange(done..<done + many, with: part.sound[c][index..<index + many]) }; done += many; place += Double(many) / rate }
      if index + many >= part.sound[0].count { parts.removeFirst(); if let next = parts.first, abs(next.start - place) < 0.003 { place = next.start } }
    }
    if done < wanted { place += Double(wanted - done) / rate }
    return made
  }
}

open class AVSampleBufferAudioRenderer: NSObject, AVQueuedSampleBufferRendering, @unchecked Sendable {
  public static let outputConfigurationDidChangeNotification = Notification.Name("AVSampleBufferAudioRendererOutputConfigurationDidChangeNotification")
  public static let wasFlushedAutomaticallyNotification = Notification.Name.AVSampleBufferAudioRendererWasFlushedAutomatically
  fileprivate let sound = Waiting()
  private let own = try! CMTimebase(sourceClock: .hostTimeClock)
  public override init() { super.init() }
  /// That of the synchronizer. Without one the clock stands still, and nothing is heard.
  open var timebase: CMTimebase { sound.lock.withLock { sound.clock } ?? own }
  open var status: AVQueuedSampleBufferRenderingStatus { sound.lock.withLock { sound.state } }
  open var error: (any Error)? { sound.lock.withLock { sound.problem } }
  open var audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.timeDomain { didSet { let varies = audioTimePitchAlgorithm == .varispeed; sound.lock.withLock { sound.varies = varies } } }
  open var allowedAudioSpatializationFormats: AVAudioSpatializationFormats = .multichannel
  open var audioOutputDeviceUniqueID: String?
  open var volume: Float { get { sound.lock.withLock { sound.volume } } set { sound.lock.withLock { sound.volume = newValue } } }
  open var isMuted: Bool { get { sound.lock.withLock { sound.muted } } set { sound.lock.withLock { sound.muted = newValue } } }
  open var isReadyForMoreMediaData: Bool { sound.ready }
  open var hasSufficientMediaDataForReliablePlaybackStart: Bool { sound.enough }
  open func enqueue(_ sampleBuffer: CMSampleBuffer) { sound.add(sampleBuffer) }
  open func flush() { sound.clear() }
  @preconcurrency open func flush(fromSourceTime time: CMTime, completionHandler: @escaping @Sendable (Bool) -> Void) { completionHandler(sound.clear(from: time.seconds)) }
  open func flush(fromSourceTime time: CMTime) async -> Bool { sound.clear(from: time.seconds) }
  @preconcurrency open func requestMediaDataWhenReady(on queue: DispatchQueue, using block: @escaping @Sendable () -> Void) { sound.ask(queue, block) }
  open func stopRequestingMediaData() { sound.stopAsking() }
}
public let AVSampleBufferAudioRendererFlushTimeKey = "AVSampleBufferAudioRendererFlushTimeKey"
extension NSNotification.Name {
  public static let AVSampleBufferAudioRendererWasFlushedAutomatically = Self("AVSampleBufferAudioRendererWasFlushedAutomaticallyNotification")
  public static let AVSampleBufferAudioRendererOutputConfigurationDidChange = Self("AVSampleBufferAudioRendererOutputConfigurationDidChangeNotification")
  public static let AVSampleBufferRenderSynchronizerRateDidChange = Self("AVSampleBufferRenderSynchronizerRateDidChangeNotification")
}

/// One clock for sound and pictures.
open class AVSampleBufferRenderSynchronizer: NSObject, @unchecked Sendable {
  public static let rateDidChangeNotification = Notification.Name.AVSampleBufferRenderSynchronizerRateDidChange
  private final class Watch { let at: (Double) -> Bool, queue: DispatchQueue, call: (CMTime) -> Void; init(_ queue: DispatchQueue?, _ call: @escaping (CMTime) -> Void, _ at: @escaping (Double) -> Bool) { self.queue = queue ?? .main; self.call = call; self.at = at } }
  public let timebase = try! CMTimebase(sourceClock: .hostTimeClock)
  private let lock = NSRecursiveLock()
  private var all: [any AVQueuedSampleBufferRendering] = [], wanted: Float = 0, late = false, watches: [Watch] = [], timer: (any DispatchSourceTimer)?
  public override init() { super.init() }
  deinit { timer?.cancel(); for one in all { (one as? AVSampleBufferAudioRenderer)?.sound.play(false) } }

  open var renderers: [any AVQueuedSampleBufferRendering] { lock.withLock { all } }
  /// Waits with the start until every renderer of sound has something to play.
  open var delaysRateChangeUntilHasSufficientMediaData = true
  open func currentTime() -> CMTime { timebase.time }
  open var rate: Float { get { lock.withLock { wanted } } set { setRate(newValue, time: .invalid) } }
  open func setRate(_ rate: Float, time: CMTime) { setRate(rate, time: time, atHostTime: .invalid) }
  open func setRate(_ rate: Float, time: CMTime, atHostTime host: CMTime) {
    let changed = lock.withLock { () -> Bool in
      defer { wanted = rate }
      if rate != 0, timebase.rate == 0, !host.isNumeric, delaysRateChangeUntilHasSufficientMediaData, !enough { if time.isNumeric { try? timebase.setTime(time) }; late = true } else { late = false; begin(rate, time, host) }
      return wanted != rate
    }
    if changed { NotificationCenter.default.post(name: Self.rateDidChangeNotification, object: self) }
  }
  private var enough: Bool { all.allSatisfy { ($0 as? AVSampleBufferAudioRenderer)?.hasSufficientMediaDataForReliablePlaybackStart ?? true } }
  private func begin(_ rate: Float, _ time: CMTime, _ host: CMTime) {
    if host.isNumeric { try? timebase.setRate(Double(rate), anchorTime: time.isNumeric ? time : timebase.time, immediateSourceTime: host) } else { if time.isNumeric { try? timebase.setTime(time) }; try? timebase.setRate(Double(rate)) }
    for one in all { if let sound = (one as? AVSampleBufferAudioRenderer)?.sound { sound.play(rate > 0) } }
    watch()
  }
  private func filled() { lock.withLock { if late, enough { late = false; begin(wanted, .invalid, .invalid) } } }

  open func addRenderer(_ renderer: any AVQueuedSampleBufferRendering) {
    lock.withLock {
      guard !all.contains(where: { $0 === renderer }) else { return }; all.append(renderer)
      if let layer = renderer as? AVSampleBufferDisplayLayer { layer.controlTimebase = timebase } else if let video = renderer as? AVSampleBufferVideoRenderer { video.follow(timebase) }
      if let sound = (renderer as? AVSampleBufferAudioRenderer)?.sound { sound.lock.withLock { sound.clock = timebase }; sound.filled = { [weak self] in self?.filled() }; if timebase.rate > 0 { sound.play(true) } }
    }
  }
  private func drop(_ renderer: any AVQueuedSampleBufferRendering) -> Bool {
    lock.withLock {
      guard let at = all.firstIndex(where: { $0 === renderer }) else { return false }; all.remove(at: at)
      if let layer = renderer as? AVSampleBufferDisplayLayer { layer.controlTimebase = nil } else if let video = renderer as? AVSampleBufferVideoRenderer { video.follow(nil) }
      if let sound = (renderer as? AVSampleBufferAudioRenderer)?.sound { sound.filled = nil; sound.play(false); sound.lock.withLock { sound.clock = nil } }
      return true
    }
  }
  /// At a time that hasn't come yet, the renderer goes on until then.
  @preconcurrency open func removeRenderer(_ renderer: any AVQueuedSampleBufferRendering, at time: CMTime, completionHandler: (@Sendable (Bool) -> Void)? = nil) {
    nonisolated(unsafe) let renderer = renderer
    if time.isNumeric, timebase.rate > 0, time.seconds > timebase.time.seconds { DispatchQueue.global().asyncAfter(deadline: .now() + (time.seconds - timebase.time.seconds) / timebase.rate) { let did = self.drop(renderer); completionHandler?(did) } } else { let did = drop(renderer); completionHandler?(did) }
  }
  @discardableResult open func removeRenderer(_ renderer: any AVQueuedSampleBufferRendering, at time: CMTime) async -> Bool { await withCheckedContinuation { done in removeRenderer(renderer, at: time) { done.resume(returning: $0) } } }

  // MARK: Being told the time

  @preconcurrency @discardableResult open func addPeriodicTimeObserver(forInterval interval: CMTime, queue: DispatchQueue? = nil, using block: @escaping @Sendable (CMTime) -> Void) -> Any {
    let step = max(interval.seconds.isFinite ? interval.seconds : 1, 0.001); var last = Int.min
    return add(Watch(queue, block) { now in let count = Int((now / step + 1e-6).rounded(.down)); defer { last = count }; return count != last })
  }
  @preconcurrency @discardableResult open func addBoundaryTimeObserver(forTimes times: [NSValue], queue: DispatchQueue? = nil, using block: @escaping @Sendable () -> Void) -> Any {
    let times = times.map { $0.timeValue.seconds }; var last = timebase.time.seconds
    return add(Watch(queue, { _ in block() }) { now in defer { last = now }; return now > last && now - last < 0.5 && times.contains { $0 > last && $0 <= now } })
  }
  open func removeTimeObserver(_ observer: Any) { lock.withLock { watches.removeAll { $0 === observer as AnyObject }; watch() } }
  private func add(_ one: Watch) -> Any { lock.withLock { watches.append(one); watch() }; return one }
  /// Looks at the clock 100 times a second while it runs and somebody wants to know. Also once when it stops or jumps.
  private func watch() {
    if timebase.rate == 0 || watches.isEmpty { timer?.cancel(); timer = nil; look() } else if timer == nil {
      let new = DispatchSource.makeTimerSource(queue: .global()); new.schedule(deadline: .now(), repeating: 0.01); new.setEventHandler { [weak self] in self?.lock.withLock { self?.look() } }; new.resume(); timer = new
    }
  }
  private func look() { let now = timebase.time; for one in watches where one.at(now.seconds) { nonisolated(unsafe) let one = one; one.queue.async { one.call(now) } } }

  open func sampleBufferReceiver(adding renderer: AVSampleBufferAudioRenderer) -> AVSampleBufferAudioRenderer.Receiver { addRenderer(renderer); return .init(renderer) }
  open func sampleBufferReceiver(adding renderer: AVSampleBufferVideoRenderer) -> AVSampleBufferVideoRenderer.Receiver { addRenderer(renderer); return AVSampleBufferVideoRenderer.Receiver() }
  open func removeReceiver(_ receiver: AVSampleBufferAudioRenderer.Receiver, at time: CMTime) async -> Bool { await removeRenderer(receiver.renderer, at: time) }
  open func removeReceiver(_ receiver: AVSampleBufferVideoRenderer.Receiver, at time: CMTime) async -> Bool { false }
}
