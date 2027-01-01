import CoreGraphics
import Foundation

// Movies put together from parts of other assets. When something reads one, ffmpeg makes a file of it first, each track by itself, and keeps tracks that haven't changed.

open class AVAssetTrackSegment: NSObject, @unchecked Sendable {
  public let timeMapping: CMTimeMapping
  init(mapping: CMTimeMapping) { timeMapping = mapping }
  open var isEmpty: Bool { false }
}
open class AVCompositionTrackSegment: AVAssetTrackSegment, @unchecked Sendable {
  let from: AVAsset?
  public let sourceURL: URL?, sourceTrackID: CMPersistentTrackID
  init(_ from: AVAsset?, _ id: CMPersistentTrackID, _ source: CMTimeRange, _ target: CMTimeRange) {
    self.from = from; sourceTrackID = id; sourceURL = (from?.source as? AVURLAsset)?.url
    super.init(mapping: CMTimeMapping(source: source, target: target))
  }
  public convenience init(url: URL, trackID: CMPersistentTrackID, sourceTimeRange s: CMTimeRange, targetTimeRange t: CMTimeRange) { self.init(AVURLAsset(url: url), trackID, s, t) }
  public convenience init(timeRange r: CMTimeRange) { self.init(nil, kCMPersistentTrackID_Invalid, CMTimeRange(start: .invalid, duration: .invalid), r) }
  open override var isEmpty: Bool { from == nil }
  var source: CMTimeRange { timeMapping.source }
  var target: CMTimeRange { timeMapping.target }
  var length: Double { target.duration.seconds }
  var track: AVAssetTrack? { from?.track(withTrackID: sourceTrackID) }
  func moved(to t: CMTimeRange) -> AVCompositionTrackSegment { .init(from, sourceTrackID, source, t) }
  /// The part between two times of the composition
  func part(_ a: CMTime, _ b: CMTime) -> AVCompositionTrackSegment {
    let t = CMTimeRange(start: a, end: b)
    guard from != nil, target.duration > .zero else { return moved(to: t) }
    if source.duration == target.duration { return .init(from, sourceTrackID, CMTimeRange(start: source.start + (a - target.start), duration: t.duration), t) }
    let k = source.duration.seconds / target.duration.seconds
    func at(_ x: CMTime) -> CMTime { source.start + CMTimeMultiplyByFloat64(x - target.start, multiplier: k) }
    return .init(from, sourceTrackID, CMTimeRange(start: at(a), end: at(b)), t)
  }
  var key: String { isEmpty ? "-,\(target.start.seconds),\(target.duration.seconds)" : "\(ObjectIdentifier(from!)),\((from as? AVComposition)?.key ?? ""),\(sourceTrackID),\(source.start.seconds),\(source.duration.seconds),\(target.start.seconds),\(target.duration.seconds)" }
}

/// A file that goes away with the last asset that uses it
final class Made: @unchecked Sendable { let url: URL; init(_ u: URL) { url = u }; deinit { try? FileManager.default.removeItem(at: url) } }

public protocol _HasSegments: AnyObject {}
extension AVAssetTrack: _HasSegments {}
extension _HasSegments where Self: AVAssetTrack {
  public var segments: [AVAssetTrackSegment] { (self as? AVCompositionTrack)?.parts ?? [AVAssetTrackSegment(mapping: CMTimeMapping(source: timeRange, target: timeRange))] }
  public func segment(forTrackTime t: CMTime) -> AVAssetTrackSegment? { segments.first { $0.timeMapping.target.containsTime(t) } }
}
extension _HasSegments where Self: AVCompositionTrack {
  public var segments: [AVCompositionTrackSegment] { parts }
  public func segment(forTrackTime t: CMTime) -> AVCompositionTrackSegment? { parts.first { $0.target.containsTime(t) } }
}

open class AVCompositionTrack: AVAssetTrack, @unchecked Sendable {
  /// In order and without gaps, from zero on
  var parts: [AVCompositionTrackSegment] = []
  fileprivate let id: CMPersistentTrackID, kind: AVMediaType
  fileprivate var turn = CGAffineTransform.identity, language: String?, enabled = true, scale: CMTimeScale = 0, loudness: Float = 1
  fileprivate var made: (key: String, file: Made)?
  init(_ id: CMPersistentTrackID, _ kind: AVMediaType, _ a: AVAsset) {
    self.id = id; self.kind = kind
    super.init(Probe.Track(id: id, kind: kind, codec: "", size: .zero, turned: 0, rate: 0, bits: 0, duration: 0, language: nil, channels: 0, sampleRate: 0), a)
  }
  /// The first piece of media says what the track is like.
  fileprivate var first: AVAssetTrack? { parts.lazy.compactMap(\.track).first }
  /// Where the track is in the file that is made
  override var stream: Int { asset?._tracks.filter { ($0 as? AVCompositionTrack)?.parts.isEmpty == false }.firstIndex { $0 === self } ?? 0 }  // tracks without parts aren't in it
  open override var trackID: CMPersistentTrackID { id }
  open override var mediaType: AVMediaType { kind }
  open override var naturalSize: CGSize { first?.naturalSize ?? .zero }
  open override var nominalFrameRate: Float { parts.lazy.compactMap(\.track?.nominalFrameRate).max() ?? 0 }
  open override var minFrameDuration: CMTime { first?.minFrameDuration ?? .invalid }
  open override var estimatedDataRate: Float { first?.estimatedDataRate ?? 0 }
  open override var timeRange: CMTimeRange { CMTimeRange(start: .zero, end: parts.last?.target.end ?? .zero) }
  open override var preferredTransform: CGAffineTransform { turn }
  open override var isEnabled: Bool { enabled }
  open override var languageCode: String? { language }
  open override var formatDescriptions: [Any] { first?.formatDescriptions ?? [] }
  fileprivate var probed: Probe.Track {
    let f = first?.track, a = Int((atan2(Double(turn.b), Double(turn.a)) * 180 / .pi).rounded())
    return Probe.Track(id: id, kind: kind, codec: f?.codec ?? "", size: naturalSize, turned: a % 90 == 0 ? (a + 360) % 360 : 0, rate: Double(nominalFrameRate), bits: f?.bits ?? 0, duration: timeRange.duration.seconds, language: language, channels: f?.channels ?? 0, sampleRate: f?.sampleRate ?? 0, noted: .hd)  // as the joined file is written
  }
  fileprivate var key: String { "\(kind.rawValue);" + parts.map(\.key).joined(separator: ";") }
  fileprivate func copied(_ a: AVComposition, mutable: Bool) -> AVCompositionTrack {
    let t = mutable ? AVMutableCompositionTrack(id, kind, a) : AVCompositionTrack(id, kind, a)
    t.parts = parts; t.turn = turn; t.language = language; t.enabled = enabled; t.scale = scale; t.loudness = loudness; t.made = made; return t
  }

  /// Cuts the parts at a time, so that something can go in or out there.
  fileprivate func cut(_ t: CMTime) {
    guard let i = parts.firstIndex(where: { $0.target.start < t && t < $0.target.end }) else { return }
    let p = parts[i]; parts.replaceSubrange(i...i, with: [p.part(p.target.start, t), p.part(t, p.target.end)])
  }
  /// Puts the parts one behind the other again.
  fileprivate func close() {
    var at = CMTime.zero
    parts = parts.filter { $0.target.duration > .zero }.map { p in defer { at = at + p.target.duration }; return p.target.start == at ? p : p.moved(to: CMTimeRange(start: at, duration: p.target.duration)) }
  }
  fileprivate func insert(_ new: AVCompositionTrackSegment, at t: CMTime) {
    let end = timeRange.end, t = t.isNumeric ? t : end
    if t > end { parts.append(.init(timeRange: CMTimeRange(start: end, end: t))) } else { cut(t) }
    parts.insert(new, at: parts.firstIndex { $0.target.start >= t } ?? parts.count); close()
  }
  fileprivate func remove(_ r: CMTimeRange) { cut(r.start); cut(r.end); parts.removeAll { $0.target.start >= r.start && $0.target.end <= r.end }; close() }
  fileprivate func scale(_ r: CMTimeRange, _ d: CMTime) {
    guard r.duration > .zero else { return }
    cut(r.start); cut(r.end)
    let k = d.seconds / r.duration.seconds, last = parts.lastIndex { $0.target.start >= r.start && $0.target.end <= r.end }
    var used = CMTime.zero
    for (i, p) in parts.enumerated() where p.target.start >= r.start && p.target.end <= r.end {
      let long = i == last && p.target.end == r.end ? d - used : CMTimeMultiplyByFloat64(p.target.duration, multiplier: k)
      used = used + long; parts[i] = p.moved(to: CMTimeRange(start: p.target.start, duration: long))
    }
    close()
  }

  /// The track alone in a file: pictures nearly without loss, sound without any
  /// It lasts until `end`, because frames of tracks that belong together are read together.
  fileprivate func file(until end: CMTime) -> Made? {
    guard !parts.isEmpty else { return nil }
    let parts = timeRange.end < end ? parts + [.init(timeRange: CMTimeRange(start: timeRange.end, end: end))] : parts, key = parts.map(\.key).joined(separator: ";")
    if let made, made.key == key { return made.file }
    var a = ["-v", "error", "-y"], chains: [String] = [], inputs = 0
    let to = FileManager.default.temporaryDirectory.appendingPathComponent("composed-" + UUID().uuidString + ".mkv")
    if kind == .video {
      let rate = min(max(Double(nominalFrameRate), 1), 120), size = naturalSize, w = max(2, Int(size.width)) / 2 * 2, h = max(2, Int(size.height)) / 2 * 2
      var frames = 0
      for (i, p) in parts.enumerated() {
        let n = Int((p.target.end.seconds * rate).rounded()) - frames; frames += max(0, n)
        guard n > 0 else { continue }
        if let from = p.from, let url = from.source.location(), let t = p.track, p.source.duration.seconds > 0 {
          a += ["-noautorotate", "-ss", String(p.source.start.seconds), "-t", String(p.source.duration.seconds)] + Media.source(url)
          chains.append("[\(inputs):\(t.stream)]setpts=(PTS-STARTPTS)*\(p.length / p.source.duration.seconds),fps=\(rate),scale=\(w):\(h):force_original_aspect_ratio=decrease\(t.track.colors.scale(to: .hd)),pad=\(w):\(h):-1:-1,setsar=1,tpad=stop=-1:stop_mode=clone,trim=end_frame=\(n),setpts=N/(\(rate)*TB),format=yuv420p[p\(i)]")
          inputs += 1
        } else { chains.append("color=black:s=\(w)x\(h):r=\(rate),trim=end_frame=\(n),setsar=1,format=yuv420p[p\(i)]") }
      }
      let names = chains.map { "[" + $0.components(separatedBy: "[").last! }
      guard !names.isEmpty else { return nil }
      a += ["-filter_complex", chains.joined(separator: ";") + ";" + names.joined() + "concat=n=\(names.count):v=1:a=0[out]", "-map", "[out]", "-c:v", "libx264", "-preset", "ultrafast", "-crf", "8", "-g", "15", "-bf", "0"] + VideoColors.hd.arguments
    } else {
      let f = first?.track, rate = Int(f.map { $0.sampleRate > 0 ? $0.sampleRate : 44100 } ?? 44100), layout = f?.channels == 1 ? "mono" : "stereo"
      var samples = 0
      for (i, p) in parts.enumerated() {
        let n = Int((p.target.end.seconds * Double(rate)).rounded()) - samples; samples += max(0, n)
        guard n > 0 else { continue }
        if let from = p.from, let url = from.source.location(), let t = p.track, p.source.duration.seconds > 0 {
          a += ["-ss", String(p.source.start.seconds), "-t", String(p.source.duration.seconds)] + Media.source(url)
          // atempo keeps the pitch. It goes from half to twice the speed at once, so more takes several steps.
          var speed = p.source.duration.seconds / p.length, steps = ""
          while speed > 2 { steps += ",atempo=2"; speed /= 2 }
          while speed < 0.5 { steps += ",atempo=0.5"; speed *= 2 }
          if abs(speed - 1) > 1e-6 { steps += ",atempo=\(speed)" }
          chains.append("[\(inputs):\(t.stream)]asetpts=PTS-STARTPTS\(steps),aresample=\(rate),aformat=sample_fmts=s16:channel_layouts=\(layout),apad,atrim=end_sample=\(n)[p\(i)]")
          inputs += 1
        } else { chains.append("anullsrc=r=\(rate):cl=\(layout),atrim=end_sample=\(n),aformat=sample_fmts=s16[p\(i)]") }
      }
      let names = chains.map { "[" + $0.components(separatedBy: "[").last! }
      guard !names.isEmpty else { return nil }
      a += ["-filter_complex", chains.joined(separator: ";") + ";" + names.joined() + "concat=n=\(names.count):v=0:a=1[out]", "-map", "[out]", "-c:a", "pcm_s16le"]
    }
    guard let (p, out) = Media.start("ffmpeg", a + ["file:" + to.path]) else { return nil }
    let file = Made(to)
    _ = out.readDataToEndOfFile(); p.finish()
    guard p.terminationStatus == 0 else { return nil }
    made = (key, file); return file
  }
}

open class AVMutableCompositionTrack: AVCompositionTrack, @unchecked Sendable {
  open override var isEnabled: Bool { get { enabled } set { enabled = newValue } }
  open override var languageCode: String? { get { language } set { language = newValue } }
  open override var preferredTransform: CGAffineTransform { get { turn } set { turn = newValue } }
  open override var preferredVolume: Float { get { loudness } set { loudness = newValue } }
  open override var naturalTimeScale: CMTimeScale { get { scale } set { scale = newValue } }
  public var segments: [AVCompositionTrackSegment]! { get { parts } set { parts = newValue ?? [] } }
  /// A time that isn't valid means the end of the track.
  open func insertTimeRange(_ r: CMTimeRange, of t: AVAssetTrack, at: CMTime) throws {
    guard t.mediaType == kind, let from = t.asset, r.isValid else { throw AVError(.invalidSourceMedia) }
    // An asset that changes later must not change what was taken from it.
    let whole = t.timeRange, start = CMTimeMaximum(r.start, whole.start), end = r.duration.isNumeric ? CMTimeMinimum(r.end, whole.end) : whole.end
    guard end > start else { throw AVError(.invalidSourceMedia) }
    let range = CMTimeRange(start: start, end: end), source = (from as? AVMutableComposition)?.copy() as? AVAsset ?? from
    insert(AVCompositionTrackSegment(source, t.trackID, range, range), at: at)
  }
  open func insertTimeRanges(_ ranges: [NSValue], of tracks: [AVAssetTrack], at t: CMTime) throws {
    var at = t.isNumeric ? t : timeRange.end
    for (r, track) in zip(ranges.map(\.timeRangeValue), tracks) { let before = timeRange.end; try insertTimeRange(r, of: track, at: at); at = at + (timeRange.end - CMTimeMaximum(before, at)) }
  }
  open func insertEmptyTimeRange(_ r: CMTimeRange) { insert(AVCompositionTrackSegment(timeRange: r), at: r.start) }
  open func removeTimeRange(_ r: CMTimeRange) { remove(r) }
  open func scaleTimeRange(_ r: CMTimeRange, toDuration d: CMTime) { scale(r, d) }
  open func validateSegments(_ all: [AVCompositionTrackSegment]) throws {
    var at = CMTime.zero
    for p in all { guard p.target.start == at, p.target.duration > .zero, p.isEmpty || p.track?.mediaType == kind else { throw AVError(.compositionTrackSegmentsNotContiguous) }; at = p.target.end }
  }
}

open class AVComposition: AVAsset, NSCopying, NSMutableCopying, @unchecked Sendable {
  fileprivate var list: [AVCompositionTrack] = [], size: CGSize?
  private let making = NSLock()
  private var made: (key: String, file: Made)?, mixed: (key: String, file: Made)?
  public override init() { super.init() }
  override var _tracks: [AVAssetTrack] { list }
  open override var duration: CMTime { list.map(\.timeRange.duration).max() ?? .zero }
  open override var naturalSize: CGSize { size ?? list.first { $0.kind == .video && !$0.parts.isEmpty }?.naturalSize ?? .zero }
  override var probe: Probe? {
    let all = list.filter { !$0.parts.isEmpty }.map(\.probed)
    guard !all.isEmpty else { return nil }
    var p = Probe(); p.tracks = all; p.duration = duration.seconds; return p
  }
  override var isLoaded: Bool { true }
  open override var commonMetadata: [AVMetadataItem] { [] }
  fileprivate var key: String { list.map { "\($0.id):\($0.turn):\($0.key)" }.joined(separator: "|") }
  /// A track's picture is missing where it has an empty part.
  func shows(_ id: CMPersistentTrackID, at t: Double) -> Bool {
    let time = CMTime(seconds: t + 1e-4, preferredTimescale: 90000)
    return list.first { $0.id == id }?.parts.first { $0.target.containsTime(time) }.map { !$0.isEmpty } ?? false
  }
  /// The composition as a file, with its tracks in order
  override func location() -> URL? {
    making.lock(); defer { making.unlock() }
    let key = key
    if let made, made.key == key { return made.file.url }
    let all = list, end = duration, lock = NSLock(); nonisolated(unsafe) var files: [Int: Made] = [:]
    DispatchQueue.concurrentPerform(iterations: all.count) { i in let f = all[i].file(until: end); lock.withLock { files[i] = f } }
    let used = all.indices.filter { !all[$0].parts.isEmpty }
    guard !used.isEmpty, used.allSatisfy({ files[$0] != nil }) else { return nil }
    let to = FileManager.default.temporaryDirectory.appendingPathComponent("composition-" + UUID().uuidString + ".mov")
    var a = ["-v", "error", "-y"]
    for i in used { let turned = all[i].probed.turned; a += (turned == 0 ? [] : ["-display_rotation:v:0", String(-turned)]) + ["-i", "file:" + files[i]!.url.path] }
    for k in used.indices { a += ["-map", "\(k):0"] }
    guard let (p, out) = Media.start("ffmpeg", a + ["-c", "copy", "-video_track_timescale", "90000", "file:" + to.path]) else { return nil }
    let file = Made(to)
    _ = out.readDataToEndOfFile(); p.finish()
    guard p.terminationStatus == 0 else { return nil }
    made = (key, file); return to
  }
  /// All sound tracks together with their volumes, for a player, which plays a single one
  func sound(_ mix: AVAudioMix?) -> URL? {
    guard let info, info.tracks.count(where: { $0.kind == .audio }) > 1, let url = location() else { return nil }
    let key = key + "|" + info.tracks.map { mix?.expression($0.id, from: 0) ?? "" }.joined(separator: "|")
    making.lock(); defer { making.unlock() }
    if let mixed, mixed.key == key { return mixed.file.url }
    let to = FileManager.default.temporaryDirectory.appendingPathComponent("mix-" + UUID().uuidString + ".wav")
    guard let (p, out) = Media.start("ffmpeg", ["-v", "error", "-y"] + Media.source(url) + AVAudioMix.filters(mix, self, info, from: 0) + ["-c:a", "pcm_s16le", "file:" + to.path]) else { return nil }
    let file = Made(to)
    _ = out.readDataToEndOfFile(); p.finish()
    guard p.terminationStatus == 0 else { return nil }
    mixed = (key, file); return to
  }
  fileprivate func fill<C: AVComposition>(_ c: C, mutable: Bool) -> C {
    making.lock(); defer { making.unlock() }
    c.list = list.map { $0.copied(c, mutable: mutable) }; c.size = size; c.made = made; c.mixed = mixed; return c
  }
  open func copy(with zone: NSZone? = nil) -> Any { fill(AVComposition(), mutable: false) }
  open func mutableCopy(with zone: NSZone? = nil) -> Any { fill(AVMutableComposition(), mutable: true) }
}
open class AVMutableComposition: AVComposition, @unchecked Sendable {
  public convenience init(urlAssetInitializationOptions: [String: Any]?) { self.init() }
  open override var naturalSize: CGSize { get { super.naturalSize } set { size = newValue } }
  @discardableResult open func addMutableTrack(withMediaType t: AVMediaType, preferredTrackID p: CMPersistentTrackID) -> AVMutableCompositionTrack? {
    guard t == .video || t == .audio else { return nil }  // subtitles can't be composed here
    let made = AVMutableCompositionTrack(p != kCMPersistentTrackID_Invalid && !list.contains { $0.id == p } ? p : unusedTrackID(), t, self)
    list.append(made); return made
  }
  open override func unusedTrackID() -> CMPersistentTrackID { (list.map(\.id).max() ?? 0) + 1 }
  open func removeTrack(_ t: AVCompositionTrack) { list.removeAll { $0 === t } }
  /// A track that could take media like that of another one
  open func mutableTrack(compatibleWith t: AVAssetTrack) -> AVMutableCompositionTrack? { list.first { $0.kind == t.mediaType && ($0.parts.isEmpty || $0.naturalSize == t.naturalSize && $0.turn == t.preferredTransform) } as? AVMutableCompositionTrack }
  /// Puts all tracks of an asset in, and moves what comes later.
  open func insertTimeRange(_ r: CMTimeRange, of a: AVAsset, at t: CMTime) throws {
    let t = t.isNumeric ? t : duration, tracks = a._tracks.filter { $0.mediaType == .video || $0.mediaType == .audio }
    guard !tracks.isEmpty else { throw AVError(.invalidSourceMedia) }
    let long = r.duration.isNumeric ? CMTimeMinimum(r.duration, a.duration - r.start) : a.duration - r.start
    guard long > .zero else { throw AVError(.invalidSourceMedia) }
    var free = list
    for source in tracks {
      let i = free.firstIndex { $0.kind == source.mediaType && ($0.parts.isEmpty || $0.naturalSize == source.naturalSize) }
      let to = i.map { free.remove(at: $0) as! AVMutableCompositionTrack } ?? addMutableTrack(withMediaType: source.mediaType, preferredTrackID: kCMPersistentTrackID_Invalid)!
      if to.parts.isEmpty { to.turn = source.preferredTransform }
      let before = to.timeRange.end
      try to.insertTimeRange(CMTimeRange(start: r.start, duration: long), of: source, at: t)
      // A track that ends early is filled up, so that what follows stays together.
      let got = to.timeRange.end - CMTimeMaximum(before, t)
      if got < long, before > t { to.insertEmptyTimeRange(CMTimeRange(start: t + got, duration: long - got)) }
    }
    for other in free where other.timeRange.end > t { other.insert(AVCompositionTrackSegment(timeRange: CMTimeRange(start: t, duration: long)), at: t) }
  }
  open func insertTimeRange(_ r: CMTimeRange, of a: AVAsset, at t: CMTime, isolation: isolated (any Actor)? = #isolation) async throws { try await a._ready(); try _insert(r, a, t) }
  private func _insert(_ r: CMTimeRange, _ a: AVAsset, _ t: CMTime) throws { try insertTimeRange(r, of: a, at: t) }
  @preconcurrency open func insertTimeRange(_ r: CMTimeRange, of a: AVAsset, at t: CMTime, completionHandler h: @escaping @Sendable ((any Error)?) -> Void) {
    DispatchQueue.global().async { do { try self._insert(r, a, t); h(nil) } catch { h(error) } }
  }
  open func insertEmptyTimeRange(_ r: CMTimeRange) { for t in list where t.timeRange.end > r.start { t.insert(AVCompositionTrackSegment(timeRange: r), at: r.start) } }
  open func removeTimeRange(_ r: CMTimeRange) { list.forEach { $0.remove(r) } }
  open func scaleTimeRange(_ r: CMTimeRange, toDuration d: CMTime) { list.forEach { $0.scale(r, d) } }
}
extension _HasTracks where Self: AVComposition {
  public var tracks: [AVCompositionTrack] { _tracks as! [AVCompositionTrack] }
  public func track(withTrackID id: CMPersistentTrackID) -> AVCompositionTrack? { tracks.first { $0.trackID == id } }
  public func tracks(withMediaType t: AVMediaType) -> [AVCompositionTrack] { tracks.filter { $0.mediaType == t } }
  public func loadTracks(withMediaType t: AVMediaType) async throws -> [AVCompositionTrack] { tracks(withMediaType: t) }
  public func loadTrack(withTrackID id: CMPersistentTrackID) async throws -> AVCompositionTrack? { track(withTrackID: id) }
}
extension _HasTracks where Self: AVMutableComposition {
  public var tracks: [AVMutableCompositionTrack] { _tracks as! [AVMutableCompositionTrack] }
  public func track(withTrackID id: CMPersistentTrackID) -> AVMutableCompositionTrack? { tracks.first { $0.trackID == id } }
  public func tracks(withMediaType t: AVMediaType) -> [AVMutableCompositionTrack] { tracks.filter { $0.mediaType == t } }
  public func loadTracks(withMediaType t: AVMediaType) async throws -> [AVMutableCompositionTrack] { tracks(withMediaType: t) }
  public func loadTrack(withTrackID id: CMPersistentTrackID) async throws -> AVMutableCompositionTrack? { track(withTrackID: id) }
}
extension AVPartialAsyncProperty where Root: AVComposition { public static var tracks: AVAsyncProperty<Root, [AVCompositionTrack]> { .init { $0.tracks } } }
extension AVPartialAsyncProperty where Root: AVMutableComposition { public static var tracks: AVAsyncProperty<Root, [AVMutableCompositionTrack]> { .init { $0.tracks } } }
