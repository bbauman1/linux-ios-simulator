import CoreMedia
import CoreVideo
import Foundation
import UniformTypeIdentifiers

// The single samples of a track, writing through receivers, and what an export will be like.

// MARK: Samples of a track

/// Every sample of a track as the file lists them, in decode order. ffprobe reads the list once, the first time a cursor is made.
final class SampleList: @unchecked Sendable {
  struct Sample { let shown: Double, decoded: Double, length: Double, size: Int64, place: Int64, sync: Bool, droppable: Bool }
  let all: [Sample], url: URL
  /// Places in `all`, by the time they are shown, and the other way around
  let shown: [Int], rank: [Int]
  /// Samples that lie one behind the other in the file
  let chunks: [Range<Int>]
  private init?(_ url: URL, _ stream: Int) {
    guard let (p, out) = Media.start("ffprobe", ["-v", "error", "-select_streams", String(stream), "-show_entries", "packet=pts_time,dts_time,duration_time,size,pos,flags", "-of", "json"] + Media.source(url)) else { return nil }
    let data = out.readDataToEndOfFile(); p.finish()
    guard p.terminationStatus == 0, let packets = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["packets"] as? [[String: Any]] else { return nil }
    var all: [Sample] = []
    for k in packets {
      func n(_ key: String) -> Double? { (k[key] as? String).flatMap(Double.init) ?? (k[key] as? NSNumber)?.doubleValue }
      guard let at = n("pts_time") ?? n("dts_time") else { continue }
      let flags = k["flags"] as? String ?? ""
      all.append(Sample(shown: at, decoded: n("dts_time") ?? at, length: n("duration_time") ?? 0, size: Int64(n("size") ?? 0), place: n("pos").map { Int64($0) } ?? -1, sync: flags.contains("K"), droppable: false))
    }
    guard !all.isEmpty else { return nil }
    self.all = all; self.url = url
    shown = all.indices.sorted { (all[$0].shown, $0) < (all[$1].shown, $1) }
    var rank = [Int](repeating: 0, count: all.count); for (r, i) in shown.enumerated() { rank[i] = r }; self.rank = rank
    var chunks: [Range<Int>] = [], from = 0
    for i in all.indices.dropFirst() where all[i].place < 0 || all[i].place != all[i - 1].place + all[i - 1].size { chunks.append(from..<i); from = i }
    self.chunks = chunks + [from..<all.count]
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [(key: String, list: SampleList)] = []
  static func of(_ t: AVAssetTrack) -> SampleList? {
    guard let url = t.asset?.source.location() else { return nil }
    let date = (try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0, key = "\(t.stream) \(date) \(url.absoluteString)"
    return lock.withLock {
      if let old = known.first(where: { $0.key == key }) { return old.list }
      guard let new = SampleList(url, t.stream) else { return nil }
      if known.count > 7 { known.removeFirst() }
      known.append((key, new)); return new
    }
  }
  /// The last sample shown at this time or before it, by its place in the order shown
  func last(at t: Double) -> Int? {
    var low = 0, high = shown.count
    while low < high { let m = (low + high) / 2; if all[shown[m]].shown <= t + 1e-6 { low = m + 1 } else { high = m } }
    return low == 0 ? nil : low - 1
  }
}
private func time(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: 90000) }

open class AVSampleCursor: NSObject, NSCopying, @unchecked Sendable {
  let list: SampleList, track: AVAssetTrack
  fileprivate(set) var at: Int
  init(_ list: SampleList, _ track: AVAssetTrack, _ at: Int) { self.list = list; self.track = track; self.at = at }
  open func copy(with zone: NSZone? = nil) -> Any { AVSampleCursor(list, track, at) }
  private var it: SampleList.Sample { list.all[at] }
  private var chunk: Range<Int> { list.chunks.first { $0.contains(at) }! }

  /// Moves by a number of samples, and gives how many it really were: the track ends somewhere.
  @discardableResult open func stepInDecodeOrder(byCount n: Int64) -> Int64 { let old = at; at = Int(min(max(Int64(at) + n, 0), Int64(list.all.count - 1))); return Int64(at - old) }
  @discardableResult open func stepInPresentationOrder(byCount n: Int64) -> Int64 {
    let old = list.rank[at], new = Int(min(max(Int64(old) + n, 0), Int64(list.all.count - 1))); at = list.shown[new]; return Int64(new - old)
  }
  /// Goes to the sample that is decoded at the new time, or to the first or last one if the time is outside the track.
  @discardableResult open func step(byDecodeTime d: CMTime, wasPinned: UnsafeMutablePointer<ObjCBool>? = nil) -> CMTime {
    guard d.isNumeric else { wasPinned?.pointee = false; return .zero }
    let old = it.decoded, to = old + d.seconds, end = list.all.last!
    wasPinned?.pointee = ObjCBool(to < list.all[0].decoded - 1e-6 || to > end.decoded + end.length + 1e-6)
    at = list.all.lastIndex { $0.decoded <= to + 1e-6 } ?? 0
    return time(it.decoded - old)
  }
  @discardableResult open func step(byPresentationTime d: CMTime, wasPinned: UnsafeMutablePointer<ObjCBool>? = nil) -> CMTime {
    guard d.isNumeric else { wasPinned?.pointee = false; return .zero }
    let old = it.shown, to = old + d.seconds, first = list.all[list.shown[0]], end = list.all[list.shown.last!]
    wasPinned?.pointee = ObjCBool(to < first.shown - 1e-6 || to > end.shown + end.length + 1e-6)
    at = list.shown[list.last(at: to) ?? 0]
    return time(it.shown - old)
  }

  open var presentationTimeStamp: CMTime { time(it.shown) }
  open var decodeTimeStamp: CMTime { time(it.decoded) }
  open var currentSampleDuration: CMTime { time(it.length) }
  open func comparePositionInDecodeOrder(withPositionOf c: AVSampleCursor) -> ComparisonResult { at < c.at ? .orderedAscending : at > c.at ? .orderedDescending : .orderedSame }
  open func maySamplesWithEarlierDecodeTimeStampsHavePresentationTimeStamps(laterThan c: AVSampleCursor) -> Bool { list.all[..<at].contains { $0.shown > c.it.shown } }
  open func maySamplesWithLaterDecodeTimeStampsHavePresentationTimeStamps(earlierThan c: AVSampleCursor) -> Bool { list.all[(at + 1)...].contains { $0.shown < c.it.shown } }
  open func copyCurrentSampleFormatDescription() -> CMFormatDescription { track.formatDescriptions[0] as! CMFormatDescription }

  open var currentSampleSyncInfo: AVSampleCursorSyncInfo { .init(sampleIsFullSync: ObjCBool(it.sync), sampleIsPartialSync: false, sampleIsDroppable: false) }
  /// Whether others need a sample isn't written in most files, so only what a sync sample means is known.
  open var currentSampleDependencyInfo: AVSampleCursorDependencyInfo {
    .init(sampleIndicatesWhetherItHasDependentSamples: false, sampleHasDependentSamples: false, sampleIndicatesWhetherItDependsOnOthers: true, sampleDependsOnOthers: ObjCBool(!it.sync), sampleIndicatesWhetherItHasRedundantCoding: false, sampleHasRedundantCoding: false)
  }
  open var currentSampleAudioDependencyInfo: AVSampleCursorAudioDependencyInfo { .init(audioSampleIsIndependentlyDecodable: ObjCBool(it.sync), audioSamplePacketRefreshCount: 0) }
  open var currentSampleDependencyAttachments: [AnyHashable: Any]? { nil }
  /// How many samples before this one a decoder has to read first
  open var samplesRequiredForDecoderRefresh: Int { at - (list.all[...at].lastIndex { $0.sync } ?? 0) }

  open var currentChunkStorageURL: URL? { list.url }
  open var currentSampleStorageRange: AVSampleCursorStorageRange { .init(offset: it.place, length: it.size) }
  open var currentChunkStorageRange: AVSampleCursorStorageRange { .init(offset: list.all[chunk.lowerBound].place, length: list.all[chunk].reduce(0) { $0 + $1.size }) }
  open var currentSampleIndexInChunk: Int64 { Int64(at - chunk.lowerBound) }
  open var currentChunkInfo: AVSampleCursorChunkInfo {
    let c = list.all[chunk], first = c.first!
    return .init(chunkSampleCount: Int64(c.count), chunkHasUniformSampleSizes: ObjCBool(c.allSatisfy { $0.size == first.size }), chunkHasUniformSampleDurations: ObjCBool(c.allSatisfy { abs($0.length - first.length) < 1e-6 }), chunkHasUniformFormatDescriptions: true)
  }
}

extension AVAssetTrack {
  public var canProvideSampleCursors: Bool { !(self is AVCompositionTrack) && [.video, .audio].contains(mediaType) && asset?.source.location()?.isFileURL == true }
  private var samples: SampleList? { canProvideSampleCursors ? SampleList.of(self) : nil }
  /// At the sample shown at this time, or at the first one if none is shown yet
  public func makeSampleCursor(presentationTimeStamp t: CMTime) -> AVSampleCursor? { samples.map { AVSampleCursor($0, self, $0.shown[t.isNumeric ? $0.last(at: t.seconds) ?? 0 : t == .positiveInfinity ? $0.shown.count - 1 : 0]) } }
  public func makeSampleCursorAtFirstSampleInDecodeOrder() -> AVSampleCursor? { samples.map { AVSampleCursor($0, self, 0) } }
  public func makeSampleCursorAtLastSampleInDecodeOrder() -> AVSampleCursor? { samples.map { AVSampleCursor($0, self, $0.all.count - 1) } }
  public func samplePresentationTime(forTrackTime t: CMTime) -> CMTime {
    guard t.isNumeric, let list = samples, let i = list.last(at: t.seconds) else { return .invalid }
    return time(list.all[list.shown[i]].shown)
  }
  @preconcurrency public func loadSamplePresentationTime(forTrackTime t: CMTime, completionHandler done: @escaping @Sendable (CMTime, (any Error)?) -> Void) {
    DispatchQueue.global().async { let at = self.samplePresentationTime(forTrackTime: t); done(at, at.isValid ? nil : AVError(.unknown)) }
  }
  public func loadSamplePresentationTime(forTrackTime t: CMTime) async throws -> CMTime {
    try await withCheckedThrowingContinuation { c in loadSamplePresentationTime(forTrackTime: t) { at, e in if let e { c.resume(throwing: e) } else { c.resume(returning: at) } } }
  }
  /// The segment that contains a time, or else the closest one
  private func near(_ t: CMTime) -> AVAssetTrackSegment? {
    let all = segments
    if let hit = all.first(where: { $0.timeMapping.target.containsTime(t) }) { return hit }
    guard t.isNumeric else { return t == .positiveInfinity ? all.last : all.first }
    func away(_ s: AVAssetTrackSegment) -> Double { let r = s.timeMapping.target; return min(abs(r.start.seconds - t.seconds), abs(r.end.seconds - t.seconds)) }
    return all.min { away($0) < away($1) }
  }
  @preconcurrency public func loadSegment(forTrackTime t: CMTime, completionHandler done: @escaping @Sendable (AVAssetTrackSegment?, (any Error)?) -> Void) { DispatchQueue.global().async { done(self.near(t), nil) } }
  public func loadSegment(forTrackTime t: CMTime) async throws -> AVAssetTrackSegment? { near(t) }
}

/// Which samples to read: from one cursor on, up to another one or to a number of them
open class AVSampleBufferRequest: NSObject, @unchecked Sendable {
  public let startCursor: AVSampleCursor
  open var direction = Direction.none, limitCursor: AVSampleCursor?, preferredMinSampleCount = 0, maxSampleCount = 0, mode = Mode.immediate, overrideTime = CMTime.invalid
  public init(start: AVSampleCursor) { startCursor = start }
  public convenience init(startCursor: AVSampleCursor) { self.init(start: startCursor) }
}
/// Reads samples from the file as they are, without decoding them.
open class AVSampleBufferGenerator: NSObject, @unchecked Sendable {
  private let asset: AVAsset
  public init(asset: AVAsset, timebase: CMTimebase? = nil) { self.asset = asset }
  open func makeSampleBuffer(for r: AVSampleBufferRequest) throws -> CMSampleBuffer {
    let from = r.startCursor, all = from.list.all, most = r.maxSampleCount > 0 ? r.maxSampleCount : max(1, r.preferredMinSampleCount)
    var picked = [from.at]
    if r.direction != .none {
      let step = r.direction.rawValue
      while picked.count < most, picked.last! != r.limitCursor?.at, all.indices.contains(picked.last! + step) { picked.append(picked.last! + step) }
    }
    guard let file = try? FileHandle(forReadingFrom: from.list.url) else { throw AVError(.contentIsUnavailable) }
    defer { try? file.close() }
    var data = Data(), timings: [CMSampleTimingInfo] = []
    for i in picked {
      let s = all[i]; guard s.place >= 0 else { throw AVError(.fileFormatNotRecognized) }
      try file.seek(toOffset: UInt64(s.place))
      guard let part = try file.read(upToCount: Int(s.size)), part.count == s.size else { throw AVError(.fileFailedToParse) }
      data.append(part); timings.append(CMSampleTimingInfo(duration: time(s.length), presentationTimeStamp: time(s.shown), decodeTimeStamp: time(s.decoded)))
    }
    var block: CMBlockBuffer?
    guard CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: data.count, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: data.count, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == 0, let block else { throw AVError(.outOfMemory) }
    data.withUnsafeBytes { _ = CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: data.count) }
    let made = try CMSampleBuffer(dataBuffer: block, formatDescription: from.copyCurrentSampleFormatDescription(), numSamples: picked.count, sampleTimings: timings, sampleSizes: picked.map { Int(all[$0].size) })
    if r.overrideTime.isNumeric { try made.setOutputPresentationTimeStamp(r.overrideTime) }
    return made
  }
  open func createSampleBuffer(for r: AVSampleBufferRequest) -> CMSampleBuffer? { try? makeSampleBuffer(for: r) }
  open func makeBatch() -> AVSampleBufferGeneratorBatch { AVSampleBufferGeneratorBatch() }
  open func makeSampleBuffer(for r: AVSampleBufferRequest, addTo b: AVSampleBufferGeneratorBatch) throws -> CMSampleBuffer { try makeSampleBuffer(for: r) }
  /// The data is there as soon as the buffer is.
  @preconcurrency open class func notifyOfDataReady(for b: CMSampleBuffer, completionHandler done: @escaping @Sendable (Bool, (any Error)?) -> Void) { DispatchQueue.global().async { done(true, nil) } }
  @discardableResult open class func notifyOfDataReady(for b: CMSampleBuffer) async throws -> Bool { true }
}
open class AVSampleBufferGeneratorBatch: NSObject, @unchecked Sendable {
  @preconcurrency open func makeDataReady(completionHandler done: @escaping @Sendable ((any Error)?) -> Void) { DispatchQueue.global().async { done(nil) } }
  open func makeDataReady() async throws {}
  open func cancel() {}
}

// MARK: Tracks and types of files

extension AVURLAsset {
  /// The types that Apple's simulator names, without those that have no declared type
  static let playable = """
    com.apple.coreaudio-format com.apple.immersive-video com.apple.itunes-timed-text com.apple.m4a-audio com.apple.m4v-video com.apple.mpeg-4-ringtone com.apple.protected-mpeg-4-audio
    com.apple.protected-mpeg-4-audio-b com.apple.quicktime-audio com.apple.quicktime-movie com.audible.aa-audiobook com.audible.aax-audiobook com.microsoft.waveform-audio com.scenarist.closed-caption
    com.sony.wave64 org.3gpp.adaptive-multi-rate-audio org.w3.webvtt org.xiph.flac org.xiph.ogg-audio public.3gpp public.3gpp2 public.aac-audio public.ac3-audio public.aifc-audio public.aiff-audio
    public.au-audio public.avi public.enhanced-ac3-audio public.m3u-playlist public.mp2 public.mp3 public.mp4a-loas public.mpeg-4 public.mpeg-4-audio public.pls-playlist
    """.split(whereSeparator: \.isWhitespace).map(String.init)
  private static let playableMIME = """
    application/mp4 application/ogg application/ttml+xml application/vnd.apple.mpegurl application/x-mpegurl audio/3gpp audio/3gpp2 audio/AMR audio/AMR-WB audio/aac audio/aacp audio/aiff audio/basic audio/flac
    audio/mp3 audio/mp4 audio/mpa audio/mpeg audio/mpeg3 audio/mpegurl audio/mpg audio/ogg audio/scpls audio/usac audio/vnd.wave audio/wav audio/wave audio/x-aac audio/x-aiff audio/x-caf audio/x-m4a audio/x-m4b
    audio/x-m4p audio/x-m4r audio/x-mp3 audio/x-mpeg audio/x-mpeg3 audio/x-mpegurl audio/x-mpg audio/x-quicktime audio/x-scpls audio/x-wav text/scc text/vtt video/3gpp video/3gpp2 video/avi video/mp4
    video/msvideo video/quicktime video/vnd.avi video/x-m4v video/x-msvideo
    """.split(whereSeparator: \.isWhitespace).map(String.init)
  public static var audiovisualContentTypes: [UTType] { playable.map { UTType(importedAs: $0) } }
  public static func audiovisualMIMETypes() -> [String] { playableMIME }
  /// A track whose media can go into this track of a composition without being encoded again
  public func compatibleTrack(for a: AVCompositionTrack) -> AVAssetTrack? {
    let first = a.parts.lazy.compactMap(\.track).first
    return _tracks.first { t in t.mediaType == a.mediaType && (first.map { $0.track.codec == t.track.codec && $0.naturalSize == t.naturalSize && $0.track.sampleRate == t.track.sampleRate && $0.track.channels == t.track.channels } ?? true) }
  }
  @preconcurrency public func findCompatibleTrack(for a: AVCompositionTrack, completionHandler done: @escaping @Sendable (AVAssetTrack?, (any Error)?) -> Void) {
    DispatchQueue.global().async { self.info == nil ? done(nil, AVError(.fileFormatNotRecognized)) : done(self.compatibleTrack(for: a), nil) }
  }
  public func findCompatibleTrack(for a: AVCompositionTrack) async throws -> AVAssetTrack? { try await _ready(); return compatibleTrack(for: a) }
}

// MARK: Tags

/// Leaves out what says who or where somebody is.
open class AVMetadataItemFilter: NSObject, @unchecked Sendable {
  open class func forSharing() -> AVMetadataItemFilter { AVMetadataItemFilter() }
  func passes(_ i: AVMetadataItem) -> Bool {
    let name = (i.identifier?.rawValue ?? (i.key as? NSString).map { $0 as String } ?? "").lowercased()
    return !["location", "%a9xyz", "itsk/apid", "itsk/ownr", "itsk/purd", "accountkind"].contains { name.contains($0) }
  }
}
extension AVMetadataItem {
  public class func metadataItems(from all: [AVMetadataItem], filteredBy f: AVMetadataItemFilter) -> [AVMetadataItem] { all.filter(f.passes) }
  public class func metadataItems(from all: [AVMetadataItem], with l: Locale) -> [AVMetadataItem] {
    all.filter { i in i.extendedLanguageTag.map { Locale(identifier: $0).language.minimalIdentifier == l.language.minimalIdentifier } ?? false }
  }
  /// In the order of the languages, the items of the first one before the others. Items in no asked language are left out.
  public class func metadataItems(from all: [AVMetadataItem], filteredAndSortedAccordingToPreferredLanguages languages: [String]) -> [AVMetadataItem] {
    func fits(_ tag: String, _ want: String) -> Bool { let a = Locale(identifier: tag).language, b = Locale(identifier: want).language; return a.minimalIdentifier == b.minimalIdentifier || a.languageCode == b.languageCode && a.script == b.script }
    let ranked = all.enumerated().compactMap { n, i in i.extendedLanguageTag.flatMap { t in languages.firstIndex { fits(t, $0) } }.map { (rank: $0, n: n, item: i) } }
    return ranked.sorted { ($0.rank, $0.n) < ($1.rank, $1.n) }.map(\.item)
  }
  /// The space and the key in one name, such as itsk/%A9nam. Everything but letters, digits, dots and dashes is written as its byte.
  public class func identifier(forKey key: Any, keySpace: AVMetadataKeySpace) -> AVMetadataIdentifier? {
    var bytes: [UInt8]
    if let k = key as? AVMetadataKey { bytes = Self.bytes(k.rawValue) } else if let k = key as? String { bytes = Self.bytes(k) } else if let k = key as? Data { bytes = Array(k) }
    else if let k = key as? NSNumber { let v = k.uint32Value; bytes = (0..<4).map { UInt8(truncatingIfNeeded: v >> (24 - 8 * $0)) } } else { return nil }
    let plain = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_".utf8)
    return AVMetadataIdentifier(rawValue: (keySpace == .common ? "common" : keySpace.rawValue) + "/" + bytes.map { plain.contains($0) ? String(UnicodeScalar($0)) : String(format: "%%%02X", $0) }.joined())
  }
  private class func bytes(_ s: String) -> [UInt8] { s.data(using: .isoLatin1).map { Array($0) } ?? Array(s.utf8) }
  public class func keySpace(forIdentifier i: AVMetadataIdentifier) -> AVMetadataKeySpace? {
    guard let slash = i.rawValue.firstIndex(of: "/") else { return nil }
    let name = String(i.rawValue[..<slash]); return name == "common" ? .common : AVMetadataKeySpace(rawValue: name)
  }
  public class func key(forIdentifier i: AVMetadataIdentifier) -> Any? {
    guard let slash = i.rawValue.firstIndex(of: "/") else { return nil }
    var out: [UInt8] = [], rest = i.rawValue[i.rawValue.index(after: slash)...].utf8[...]
    while let c = rest.popFirst() {
      if c == UInt8(ascii: "%"), rest.count >= 2, let v = UInt8(String(decoding: rest.prefix(2), as: UTF8.self), radix: 16) { out.append(v); rest = rest.dropFirst(2) } else { out.append(c) }
    }
    return String(bytes: out, encoding: .utf8) ?? String(bytes: out, encoding: .isoLatin1)
  }
}

// MARK: What an export will be like

extension AVAssetExportSession {
  /// The bits of a second. ffmpeg decides them while it encodes, so for new pictures this is a rule of thumb.
  private func rate() throws -> Double {
    guard let info = asset.info else { throw AVError(.fileFormatNotRecognized) }
    let sound = info.tracks.contains { $0.kind == .audio } ? 128_000.0 : 0
    if presetName == AVAssetExportPresetAppleM4A { return sound }
    if presetName == AVAssetExportPresetPassthrough { return info.tracks.reduce(0) { $0 + $1.bits } }
    guard let v = info.video else { return sound }
    let named: [String: Double] = [AVAssetExportPreset640x480: 640 * 480, AVAssetExportPreset960x540: 960 * 540, AVAssetExportPreset1280x720: 1280 * 720, AVAssetExportPreset1920x1080: 1920 * 1080, AVAssetExportPreset3840x2160: 3840 * 2160]
    let own = Double(v.size.width * v.size.height), points = min(own, named[presetName] ?? own)
    return min(points * max(v.rate, 1) * 0.1, v.bits > 0 && points == own ? v.bits * 1.5 : .infinity) + sound
  }
  private var seconds: Double {
    let all = asset.info?.duration ?? 0, start = timeRange.start.isNumeric ? timeRange.start.seconds : 0
    return max(0, min(all - start, timeRange.duration.isNumeric ? timeRange.duration.seconds : .infinity))
  }
  @preconcurrency public func estimateOutputFileLength(completionHandler done: @escaping @Sendable (Int64, (any Error)?) -> Void) {
    DispatchQueue.global().async { do { done(Int64(try self.rate() * self.seconds / 8), nil) } catch { done(0, error) } }
  }
  /// How much of the asset fits in `fileLengthLimit`, all of it without a limit
  @preconcurrency public func estimateMaximumDuration(completionHandler done: @escaping @Sendable (CMTime, (any Error)?) -> Void) {
    DispatchQueue.global().async {
      do { let rate = try self.rate(), limit = Double(self.fileLengthLimit); done(CMTime(seconds: limit > 0 && rate > 0 ? min(self.seconds, limit * 8 / rate) : self.seconds, preferredTimescale: 600), nil) } catch { done(.invalid, error) }
    }
  }
  public var estimatedOutputFileLengthInBytes: Int64 { get async throws { try await withCheckedThrowingContinuation { c in estimateOutputFileLength { n, e in if let e { c.resume(throwing: e) } else { c.resume(returning: n) } } } } }
  public var estimatedMaximumDuration: CMTime { get async throws { try await withCheckedThrowingContinuation { c in estimateMaximumDuration { n, e in if let e { c.resume(throwing: e) } else { c.resume(returning: n) } } } } }
  /// An export that was stopped begins again from the start here.
  public func configureForResumableExport() async -> ResumptionState { .notResumable(failureReason: .unsupportedForPresetOnPlatform) }
  /// Says how far the export is, every so often, until it has ended.
  public func states(updateInterval: TimeInterval = .infinity) -> some Sendable & AsyncSequence<AVAssetExportSession.State, Never> {
    AsyncStream<AVAssetExportSession.State> { to in
      let work = Task {
        let progress = Progress(totalUnitCount: 100); var last: Status?, told = Date.distantPast
        while !Task.isCancelled {
          let now = self.status; progress.completedUnitCount = Int64(self.progress * 100)
          switch now {
          case .unknown: if last != now { to.yield(.pending) }
          case .waiting: if last != now { to.yield(.waiting) }
          case .exporting: if last != now || Date().timeIntervalSince(told) >= updateInterval { to.yield(.exporting(progress: progress)); told = Date() }
          default: to.finish(); return
          }
          last = now
          try? await Task.sleep(for: .seconds(min(max(updateInterval, 0.01), 0.05)))
        }
        to.finish()
      }
      to.onTermination = { _ in work.cancel() }
    }
  }
}

// MARK: Writing through receivers

extension AVAssetWriter {
  private func attach(_ i: AVAssetWriterInput) { precondition(canAdd(i), "The input can't be added to this writer"); add(i) }
  public func inputPixelBufferReceiver(for i: AVAssetWriterInput, pixelBufferAttributes a: CVPixelBufferCreationAttributes? = nil) -> sending AVAssetWriterInput.PixelBufferReceiver { attach(i); return AVAssetWriterInput.PixelBufferReceiver(i, a) }
  // Every track is encoded once.
  public func inputPixelBufferReceiverRequestingMultiPass(for i: AVAssetWriterInput, pixelBufferAttributes a: CVPixelBufferCreationAttributes? = nil) -> sending (AVAssetWriterInput.PixelBufferReceiver, AVAssetWriterInput.MultiPassController) {
    (inputPixelBufferReceiver(for: i, pixelBufferAttributes: a), .init())
  }
  public func inputReceiver(for i: AVAssetWriterInput) -> sending AVAssetWriterInput.SampleBufferReceiver { attach(i); return AVAssetWriterInput.SampleBufferReceiver(i) }
  public func inputReceiverRequestingMultiPass(for i: AVAssetWriterInput) -> sending (AVAssetWriterInput.SampleBufferReceiver, AVAssetWriterInput.MultiPassController) { (inputReceiver(for: i), .init()) }
  public func inputCaptionReceiverRequestingMultiPass(for i: AVAssetWriterInput) -> (AVAssetWriterInput.CaptionReceiver, AVAssetWriterInput.MultiPassController) { (inputCaptionReceiver(for: i), .init()) }
  public func inputMetadataReceiverRequestingMultiPass(for i: AVAssetWriterInput) -> (AVAssetWriterInput.MetadataReceiver, AVAssetWriterInput.MultiPassController) { (inputMetadataReceiver(for: i), .init()) }
  public func inputTaggedPixelBufferGroupReceiverRequestingMultiPass(for i: AVAssetWriterInput, pixelBufferAttributes a: CVPixelBufferCreationAttributes? = nil) -> (AVAssetWriterInput.TaggedPixelBufferGroupReceiver, AVAssetWriterInput.MultiPassController) {
    (inputTaggedPixelBufferGroupReceiver(for: i, pixelBufferAttributes: a), .init())
  }
}
extension AVAssetWriterInput {
  public final class MultiPassController: @unchecked Sendable {
    /// Nil, as for any input that is encoded only once
    public var passDescriptions: (some AsyncSequence<AVAssetWriterInputPassDescription, Never>)? { AsyncStream<AVAssetWriterInputPassDescription>?.none }
  }
  /// False if there is no room right now. Throws if the writer doesn't write any more.
  fileprivate func take(_ add: () -> Bool) throws -> Bool {
    func check() throws {
      guard let writer else { throw AVError(.unknown) }
      switch writer.status { case .writing: return; case .cancelled: throw AVError(.operationCancelled); default: throw writer.error ?? AVError(.unknown) }
    }
    try check()
    guard isReadyForMoreMediaData else { return false }
    guard add() else { try check(); throw AVError(.unknown) }
    return true
  }
  public final class SampleBufferReceiver: @unchecked Sendable {
    private let input: AVAssetWriterInput
    init(_ i: AVAssetWriterInput) { input = i }
    public func append(_ b: CMReadySampleBuffer<CMSampleBuffer.DynamicContent>) async throws { while try !appendImmediately(b) { try await Task.sleep(for: .milliseconds(2)) } }
    public func appendImmediately(_ b: CMReadySampleBuffer<CMSampleBuffer.DynamicContent>) throws -> Bool { try input.take { b.withUnsafeSampleBuffer { input.append($0) } } }
    public func finish() { input.markAsFinished() }
  }
  public final class PixelBufferReceiver: @unchecked Sendable {
    private let input: AVAssetWriterInput
    public let sourcePixelBufferAttributes: CVPixelBufferCreationAttributes?
    private let lock = NSLock()
    private var pool: CVMutablePixelBuffer.Pool?
    init(_ i: AVAssetWriterInput, _ a: CVPixelBufferCreationAttributes?) { input = i; sourcePixelBufferAttributes = a }
    /// There is one once writing has started, if the receiver was made with attributes.
    public var pixelBufferPool: CVMutablePixelBuffer.Pool? {
      guard let a = sourcePixelBufferAttributes, input.writer?.status == .writing else { return nil }
      return lock.withLock { if pool == nil { pool = try? .init(pixelBufferAttributes: a) }; return pool }
    }
    /// Waits until there is room, and then adds the picture.
    public func append(_ b: CVReadOnlyPixelBuffer, with at: CMTime) async throws {
      while try !appendImmediately(b, with: at) { try await Task.sleep(for: .milliseconds(2)) }
    }
    /// False if there is no room right now
    public func appendImmediately(_ b: CVReadOnlyPixelBuffer, with at: CMTime) throws -> Bool {
      try input.take { b.withUnsafeBuffer { input.append($0, at) } }
    }
    public func finish() { input.markAsFinished() }
  }
}
