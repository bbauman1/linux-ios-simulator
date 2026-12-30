import Dispatch
import Foundation
import Glibc

// Reads a movie's frames and sound one after the other, and writes new movies. ffmpeg decodes and encodes, one process for each track.

public let AVVideoCodecKey = "AVVideoCodecKey", AVVideoWidthKey = "AVVideoWidthKey", AVVideoHeightKey = "AVVideoHeightKey", AVVideoScalingModeKey = "AVVideoScalingModeKey", AVVideoCompressionPropertiesKey = "AVVideoCompressionPropertiesKey"
public let AVVideoScalingModeFit = "AVVideoScalingModeFit", AVVideoScalingModeResize = "AVVideoScalingModeResize", AVVideoScalingModeResizeAspect = "AVVideoScalingModeResizeAspect", AVVideoScalingModeResizeAspectFill = "AVVideoScalingModeResizeAspectFill"
public let AVVideoAverageBitRateKey = "AverageBitRate", AVVideoQualityKey = "Quality", AVVideoMaxKeyFrameIntervalKey = "MaxKeyFrameInterval", AVVideoMaxKeyFrameIntervalDurationKey = "MaxKeyFrameIntervalDuration", AVVideoAllowFrameReorderingKey = "AllowFrameReordering"
public let AVVideoExpectedSourceFrameRateKey = "ExpectedFrameRate", AVVideoAverageNonDroppableFrameRateKey = "AverageNonDroppableFrameRate", AVVideoProfileLevelKey = "ProfileLevel", AVVideoH264EntropyModeKey = "H264EntropyMode"
public let AVVideoH264EntropyModeCAVLC = "CAVLC", AVVideoH264EntropyModeCABAC = "CABAC"
public let AVVideoProfileLevelH264Baseline30 = "H264_Baseline_3_0", AVVideoProfileLevelH264Baseline31 = "H264_Baseline_3_1", AVVideoProfileLevelH264Baseline41 = "H264_Baseline_4_1", AVVideoProfileLevelH264BaselineAutoLevel = "H264_Baseline_AutoLevel"
public let AVVideoProfileLevelH264Main30 = "H264_Main_3_0", AVVideoProfileLevelH264Main31 = "H264_Main_3_1", AVVideoProfileLevelH264Main32 = "H264_Main_3_2", AVVideoProfileLevelH264Main41 = "H264_Main_4_1", AVVideoProfileLevelH264MainAutoLevel = "H264_Main_AutoLevel"
public let AVVideoProfileLevelH264High40 = "H264_High_4_0", AVVideoProfileLevelH264High41 = "H264_High_4_1", AVVideoProfileLevelH264HighAutoLevel = "H264_High_AutoLevel"
public let AVVideoCodecH264 = "avc1", AVVideoCodecJPEG = "jpeg", AVVideoCodecHEVC = "hvc1"
public let AVVideoPixelAspectRatioKey = "AVVideoPixelAspectRatioKey", AVVideoPixelAspectRatioHorizontalSpacingKey = "HorizontalSpacing", AVVideoPixelAspectRatioVerticalSpacingKey = "VerticalSpacing"
public let AVVideoCleanApertureKey = "AVVideoCleanApertureKey", AVVideoCleanApertureWidthKey = "CleanApertureWidth", AVVideoCleanApertureHeightKey = "CleanApertureHeight", AVVideoCleanApertureHorizontalOffsetKey = "HorizontalOffset", AVVideoCleanApertureVerticalOffsetKey = "VerticalOffset"
public let AVVideoColorPropertiesKey = "AVVideoColorPropertiesKey", AVVideoColorPrimariesKey = "ColorPrimaries", AVVideoTransferFunctionKey = "TransferFunction", AVVideoYCbCrMatrixKey = "YCbCrMatrix", AVVideoAllowWideColorKey = "AVVideoAllowWideColor"
public let AVVideoColorPrimaries_ITU_R_709_2 = "ITU_R_709_2", AVVideoColorPrimaries_P3_D65 = "P3_D65", AVVideoColorPrimaries_ITU_R_2020 = "ITU_R_2020", AVVideoTransferFunction_ITU_R_709_2 = "ITU_R_709_2", AVVideoYCbCrMatrix_ITU_R_709_2 = "ITU_R_709_2", AVVideoYCbCrMatrix_ITU_R_601_4 = "ITU_R_601_4", AVVideoYCbCrMatrix_ITU_R_2020 = "ITU_R_2020"

private func number(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue ?? (v as? Int).map(Double.init) ?? (v as? UInt32).map(Double.init) ?? (v as? Double) ?? (v as? CGFloat).map { Double($0) } ?? (v as? Float).map(Double.init) }

/// The kinds of pixels that go in and out, by ffmpeg's names
private struct Kind {
  let type: OSType, name: String, tag: String, full: Bool
  static let all = [Kind(type: kCVPixelFormatType_32BGRA, name: "bgra", tag: "BGRA", full: true), Kind(type: kCVPixelFormatType_32RGBA, name: "rgba", tag: "RGBA", full: true), Kind(type: kCVPixelFormatType_32ARGB, name: "argb", tag: "ARGB", full: true),
                    Kind(type: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, name: "nv12", tag: "NV12", full: false), Kind(type: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, name: "nv12", tag: "NV12", full: true)]
  static func of(_ t: OSType) -> Kind? { all.first { $0.type == t } }
  /// Bytes in a row and rows of each plane, without any room between them
  func planes(_ w: Int, _ h: Int) -> [(Int, Int)] { name == "nv12" ? [(w, h), ((w + 1) / 2 * 2, (h + 1) / 2)] : [(w * 4, h)] }
  func bytes(_ w: Int, _ h: Int) -> Int { planes(w, h).reduce(0) { $0 + $1.0 * $1.1 } }
  /// Between a pixel buffer and packed bytes
  func copy(_ b: CVPixelBuffer, _ packed: UnsafeMutableRawPointer, into: Bool) {
    CVPixelBufferLockBaseAddress(b, []); defer { CVPixelBufferUnlockBaseAddress(b, []) }
    var at = packed
    for (i, (row, rows)) in planes(CVPixelBufferGetWidth(b), CVPixelBufferGetHeight(b)).enumerated() {
      let planar = CVPixelBufferIsPlanar(b)
      guard let base = planar ? CVPixelBufferGetBaseAddressOfPlane(b, i) : CVPixelBufferGetBaseAddress(b) else { return }
      let stride = planar ? CVPixelBufferGetBytesPerRowOfPlane(b, i) : CVPixelBufferGetBytesPerRow(b)
      for y in 0..<rows { if into { memcpy(base + y * stride, at, row) } else { memcpy(at, base + y * stride, row) }; at += row }
    }
  }
}

// MARK: Reading

open class AVAssetReader: _AVObject, @unchecked Sendable {
  public enum Status: Int, Sendable { case unknown, reading, completed, failed, cancelled }
  public let asset: AVAsset
  open private(set) var outputs: [AVAssetReaderOutput] = []
  open var timeRange = CMTimeRange(start: .zero, duration: .positiveInfinity)
  private let lock = NSLock()
  private var state = Status.unknown, problem: (any Error)?
  open var status: Status { lock.withLock { state } }
  open var error: (any Error)? { lock.withLock { problem } }
  public init(asset: AVAsset) throws { self.asset = asset }
  open func canAdd(_ o: AVAssetReaderOutput) -> Bool { status == .unknown && o.reader == nil }
  open func add(_ o: AVAssetReaderOutput) { guard canAdd(o) else { return }; o.reader = self; outputs.append(o) }
  open func startReading() -> Bool {
    guard status == .unknown else { return false }
    guard let url = asset.source.location(), asset.info != nil else { finish(.failed, AVError(.fileFormatNotRecognized)); return false }
    lock.withLock { state = .reading }
    let start = timeRange.start.isNumeric ? timeRange.start.seconds : 0
    let end = timeRange.duration.isNumeric ? start + timeRange.duration.seconds : Double.infinity
    for o in outputs { guard o.begin(url, start, end) else { finish(.failed, AVError(.decoderNotFound)); return false } }
    if outputs.isEmpty { finish(.completed) }
    changed(); return true
  }
  open func cancelReading() { if status == .reading { finish(.cancelled) } }
  fileprivate func finish(_ s: Status, _ e: (any Error)? = nil) { lock.withLock { state = s; problem = e }; if s != .completed { outputs.forEach { $0.stop() } }; changed() }
  fileprivate func ended() { if status == .reading, outputs.allSatisfy(\.isDone) { finish(.completed) } }
  deinit { outputs.forEach { $0.stop() } }
}
open class AVAssetReaderOutput: NSObject, @unchecked Sendable {
  open var mediaType: AVMediaType { .video }
  open var alwaysCopiesSampleData = true, supportsRandomAccess = false
  fileprivate weak var reader: AVAssetReader?
  fileprivate var isDone = false
  fileprivate func begin(_ url: URL, _ start: Double, _ end: Double) -> Bool { false }
  fileprivate func stop() {}
  open func copyNextSampleBuffer() -> CMSampleBuffer? { nil }
}
/// Without settings it gives decoded samples too, because compressed ones aren't handed out here.
open class AVAssetReaderTrackOutput: AVAssetReaderOutput, @unchecked Sendable {
  public let track: AVAssetTrack, outputSettings: [String: Any]?
  open var audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.spectral
  private let kind: Kind, sound: AudioStreamBasicDescription
  private var size: (Int, Int)
  // What the composition outputs below ask for
  fileprivate var composition: AVVideoComposition?, mix: AVAudioMix?, others: [AVAssetTrack] = []
  private var process: Process?, out: FileHandle?, times: [Double] = [], next = 0, from = 0.0
  private let lock = NSLock()
  override open var mediaType: AVMediaType { track.mediaType }
  public init(track: AVAssetTrack, outputSettings s: [String: Any]?) {
    self.track = track; outputSettings = s
    kind = Kind.of(OSType(number(s?[kCVPixelBufferPixelFormatTypeKey as String]) ?? 0)) ?? Kind.of(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange)!
    size = (Int(number(s?[kCVPixelBufferWidthKey as String]) ?? track.naturalSize.width), Int(number(s?[kCVPixelBufferHeightKey as String]) ?? track.naturalSize.height))
    let source = track.track, channels = UInt32(number(s?[AVNumberOfChannelsKey]) ?? Double(source.channels > 0 ? source.channels : 2)), float = (s?[AVLinearPCMIsFloatKey] as? Bool) ?? (number(s?[AVLinearPCMIsFloatKey]) ?? 0 != 0)
    let bits = float ? 32 : [16, 24, 32].contains(number(s?[AVLinearPCMBitDepthKey]) ?? 16) ? UInt32(number(s?[AVLinearPCMBitDepthKey]) ?? 16) : 16
    sound = AudioStreamBasicDescription(mSampleRate: number(s?[AVSampleRateKey]) ?? (source.sampleRate > 0 ? source.sampleRate : 44100), mFormatID: kAudioFormatLinearPCM,
      mFormatFlags: (float ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked, mBytesPerPacket: channels * bits / 8, mFramesPerPacket: 1, mBytesPerFrame: channels * bits / 8, mChannelsPerFrame: channels, mBitsPerChannel: bits, mReserved: 0)
  }
  /// When each frame is shown, in order
  private static func frameTimes(_ url: URL, _ index: Int) -> [Double] {
    guard let (p, out) = Media.start("ffprobe", ["-v", "error", "-select_streams", String(index), "-show_entries", "packet=pts_time,flags", "-of", "csv=p=0"] + Media.source(url)) else { return [] }
    let text = String(decoding: out.readDataToEndOfFile(), as: UTF8.self); p.waitUntilExit()
    return text.split(separator: "\n").compactMap { line in let parts = line.split(separator: ","); return parts.count > 1 && parts[1].contains("D") ? nil : parts.first.flatMap { Double($0) } }.sorted()
  }
  override fileprivate func begin(_ url: URL, _ start: Double, _ end: Double) -> Bool {
    let index = Int(track.trackID) - 1, video = mediaType == .video
    var a = ["-v", "error", "-copyts", "-noautorotate"] + Media.source(url) + ["-map", "0:\(index)"]
    let range = (start > 0 ? ["start=\(start)"] : []) + (end < .infinity ? ["end=\(end)"] : [])
    if video {
      times = Self.frameTimes(url, index).filter { $0 >= start - 1e-6 && $0 < end - 1e-6 }
      let scale = "scale=\(size.0):\(size.1):out_range=" + (kind.full ? "full" : "limited")
      var steps: [String] = [], filter = scale
      if let composition {
        if outputSettings?[kCVPixelBufferWidthKey as String] == nil { size = (Int(composition.renderSize.width), Int(composition.renderSize.height)); filter = "scale=\(size.0):\(size.1):out_range=" + (kind.full ? "full" : "limited") }
        steps = composition.filters(track)
        // Frames come at a steady rate then, which frame() counts from the first.
        if composition.frameDuration.isNumeric, composition.frameDuration.value > 0 { times = Array(times.prefix(1)) }
      }
      a += ["-vf", ((range.isEmpty ? [] : ["trim=" + range.joined(separator: ":")]) + steps + [filter]).joined(separator: ","), "-fps_mode", "passthrough", "-pix_fmt", kind.name] + ["-f", "rawvideo", "pipe:1"]
    } else {
      guard mediaType == .audio else { return false }
      func steps(_ t: AVAssetTrack) -> String {
        ((range.isEmpty ? [] : ["atrim=" + range.joined(separator: ":")]) + (mix?.inputParameters.first { $0.trackID == t.trackID }?.expression.map { ["volume='\($0)':eval=frame"] } ?? [])).joined(separator: ",")
      }
      if others.isEmpty {
        if !steps(track).isEmpty { a += ["-af", steps(track)] }
      } else {
        let all = [track] + others, parts = all.enumerated().map { i, t in "[0:\(t.trackID - 1)]" + (steps(t).isEmpty ? "anull" : steps(t)) + "[s\(i)]" }
        a.removeLast(2)
        a += ["-filter_complex", parts.joined(separator: ";") + ";" + all.indices.map { "[s\($0)]" }.joined() + "amix=inputs=\(all.count):normalize=0[mixed]", "-map", "[mixed]"]
      }
      let float = sound.mFormatFlags & kAudioFormatFlagIsFloat != 0
      a += ["-ac", String(sound.mChannelsPerFrame), "-ar", String(Int(sound.mSampleRate)), "-f", float ? "f32le" : "s\(sound.mBitsPerChannel)le", "pipe:1"]
    }
    guard let (p, o) = Media.start("ffmpeg", a) else { return false }
    from = start; process = p; out = o; return true
  }
  override fileprivate func stop() { process?.terminate() }
  override open func copyNextSampleBuffer() -> CMSampleBuffer? {
    lock.lock()
    guard !isDone, let out, let reader, reader.status == .reading else { lock.unlock(); return nil }
    let sample = mediaType == .video ? frame(out) : samples(out)
    if sample == nil { isDone = true; process?.waitUntilExit() }
    lock.unlock()
    if sample == nil { reader.ended() }
    return sample
  }
  private func frame(_ out: FileHandle) -> CMSampleBuffer? {
    guard var data = Media.read(out, kind.bytes(size.0, size.1)) else { return nil }
    var made: CVPixelBuffer?
    guard CVPixelBufferCreate(nil, size.0, size.1, kind.type, nil, &made) == kCVReturnSuccess, let b = made else { return nil }
    data.withUnsafeMutableBytes { kind.copy(b, $0.baseAddress!, into: true) }
    let steady = composition?.frameDuration, step = steady.map { $0.isNumeric && $0.value > 0 } == true ? steady!.seconds : track.nominalFrameRate > 0 ? 1 / Double(track.nominalFrameRate) : 1 / 30.0
    let at = next < times.count ? times[next] : (times.last ?? from) + Double(next - max(0, times.count - 1)) * step
    let length = next + 1 < times.count ? times[next + 1] - at : step
    next += 1
    guard let format = try? CMFormatDescription(imageBuffer: b) else { return nil }
    return try? CMSampleBuffer(imageBuffer: b, formatDescription: format, sampleTiming: CMSampleTimingInfo(duration: CMTime(seconds: length, preferredTimescale: 90000), presentationTimeStamp: CMTime(seconds: at, preferredTimescale: 90000), decodeTimeStamp: .invalid))
  }
  private func samples(_ out: FileHandle) -> CMSampleBuffer? {
    let size = Int(sound.mBytesPerFrame), most = 8192 * size
    var data = Data(count: most)
    let have = data.withUnsafeMutableBytes { b in
      var at = 0
      while at < most { let n = Glibc.read(out.fileDescriptor, b.baseAddress! + at, most - at); if n > 0 { at += n } else if n == 0 || errno != EINTR { break } }
      return at / size
    }
    guard have > 0, let format = try? CMFormatDescription(audioStreamBasicDescription: sound) else { return nil }
    var block: CMBlockBuffer?
    guard CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: have * size, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: have * size, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == 0, let block else { return nil }
    data.withUnsafeBytes { _ = CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block, offsetIntoDestination: 0, dataLength: have * size) }
    let rate = Int32(sound.mSampleRate), at = CMTime(value: Int64((from * sound.mSampleRate).rounded()) + Int64(next), timescale: rate)
    next += have
    return try? CMSampleBuffer(dataBuffer: block, formatDescription: format, numSamples: have, sampleTimings: [CMSampleTimingInfo(duration: CMTime(value: 1, timescale: rate), presentationTimeStamp: at, decodeTimeStamp: .invalid)], sampleSizes: [size])
  }
}

/// The video tracks as a composition arranges them. Only the first track is drawn, and without a composition it is upright.
open class AVAssetReaderVideoCompositionOutput: AVAssetReaderOutput, @unchecked Sendable {
  public let videoTracks: [AVAssetTrack], videoSettings: [String: Any]?
  open var videoComposition: AVVideoComposition?
  private let inner: AVAssetReaderTrackOutput
  public init(videoTracks: [AVAssetTrack], videoSettings: [String: Any]?) {
    precondition(!videoTracks.isEmpty, "AVAssetReaderVideoCompositionOutput needs a video track")
    self.videoTracks = videoTracks; self.videoSettings = videoSettings; inner = AVAssetReaderTrackOutput(track: videoTracks[0], outputSettings: videoSettings)
  }
  override fileprivate var isDone: Bool { get { inner.isDone } set {} }
  override fileprivate func begin(_ url: URL, _ start: Double, _ end: Double) -> Bool {
    inner.reader = reader
    inner.composition = videoComposition ?? videoTracks[0].asset.map { AVVideoComposition(propertiesOf: $0) }
    return inner.begin(url, start, end)
  }
  override fileprivate func stop() { inner.stop() }
  override open func copyNextSampleBuffer() -> CMSampleBuffer? { inner.copyNextSampleBuffer() }
}
/// The sound of all tracks together, with the volumes of a mix
open class AVAssetReaderAudioMixOutput: AVAssetReaderOutput, @unchecked Sendable {
  public let audioTracks: [AVAssetTrack], audioSettings: [String: Any]?
  open var audioMix: AVAudioMix?, audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.spectral
  private let inner: AVAssetReaderTrackOutput
  override open var mediaType: AVMediaType { .audio }
  public init(audioTracks: [AVAssetTrack], audioSettings: [String: Any]?) {
    precondition(!audioTracks.isEmpty, "AVAssetReaderAudioMixOutput needs an audio track")
    self.audioTracks = audioTracks; self.audioSettings = audioSettings; inner = AVAssetReaderTrackOutput(track: audioTracks[0], outputSettings: audioSettings)
  }
  override fileprivate var isDone: Bool { get { inner.isDone } set {} }
  override fileprivate func begin(_ url: URL, _ start: Double, _ end: Double) -> Bool {
    inner.reader = reader; inner.mix = audioMix; inner.others = Array(audioTracks.dropFirst())
    return inner.begin(url, start, end)
  }
  override fileprivate func stop() { inner.stop() }
  override open func copyNextSampleBuffer() -> CMSampleBuffer? { inner.copyNextSampleBuffer() }
}

// MARK: Writing

/// Raw frames or sound with their times, as a Matroska stream that ffmpeg reads from a pipe
private struct Matroska {
  static func element(_ id: UInt32, _ body: [UInt8]) -> [UInt8] { name(id) + size(body.count) + body }
  static func element(_ id: UInt32, _ v: UInt64) -> [UInt8] { element(id, (0..<8).map { UInt8(truncatingIfNeeded: v >> (56 - 8 * $0)) }) }
  static func element(_ id: UInt32, _ s: String) -> [UInt8] { element(id, Array(s.utf8)) }
  static func name(_ id: UInt32) -> [UInt8] { (0..<4).map { UInt8(truncatingIfNeeded: id >> (24 - 8 * $0)) }.drop { $0 == 0 }.map { $0 } }
  static func size(_ n: Int) -> [UInt8] { [1] + (0..<7).map { UInt8(truncatingIfNeeded: n >> (48 - 8 * $0)) } }
  /// Times are whole microseconds.
  static func header(codec: String, video: (Int, Int, String)?, sound: (Double, Int, Int)?) -> [UInt8] {
    var track = element(0xD7, 1) + element(0x73C5, 1) + element(0x83, video != nil ? 1 : 2) + element(0x86, codec)
    if let (w, h, tag) = video { track += element(0xE0, element(0xB0, UInt64(w)) + element(0xBA, UInt64(h)) + element(0x2EB524, tag)) }
    if let (rate, channels, bits) = sound { track += element(0xE1, element(0xB5, rate.bitPattern) + element(0x9F, UInt64(channels)) + element(0x6264, UInt64(bits))) }
    return element(0x1A45DFA3, element(0x4286, 1) + element(0x42F7, 1) + element(0x42F2, 4) + element(0x42F3, 8) + element(0x4282, "matroska") + element(0x4287, 4) + element(0x4285, 2))
      + name(0x18538067) + [1, 255, 255, 255, 255, 255, 255, 255] + element(0x1549A966, element(0x2AD7B1, 1000) + element(0x4D80, "tapsim") + element(0x5741, "tapsim")) + element(0x1654AE6B, element(0xAE, track))
  }
  /// What comes before `count` bytes of samples
  static func block(at microseconds: Int, count: Int) -> [UInt8] {
    let time = element(0xE7, UInt64(max(0, microseconds))), inner = 4 + count, start = name(0xA3) + size(inner) + [0x81, 0, 0, 0x80]
    return name(0x1F43B675) + size(time.count + start.count + count) + time + start
  }
}

open class AVAssetWriter: _AVObject, @unchecked Sendable {
  public enum Status: Int, Sendable { case unknown, writing, completed, failed, cancelled }
  public let outputURL: URL, outputFileType: AVFileType
  open private(set) var inputs: [AVAssetWriterInput] = []
  open var metadata: [AVMetadataItem] = [], shouldOptimizeForNetworkUse = false, movieFragmentInterval = CMTime.invalid, initialMovieFragmentInterval = CMTime.invalid, overallDurationHint = CMTime.invalid
  open var movieTimeScale: CMTimeScale = 0, directoryForTemporaryFiles: URL?, producesCombinableFragments = false
  private let lock = NSLock()
  private var state = Status.unknown, problem: (any Error)?
  fileprivate var start: CMTime?, end: CMTime?
  open var status: Status { lock.withLock { state } }
  open var error: (any Error)? { lock.withLock { problem } }
  fileprivate lazy var folder: URL = { let f = (directoryForTemporaryFiles ?? FileManager.default.temporaryDirectory).appendingPathComponent("writer-" + UUID().uuidString); try? FileManager.default.createDirectory(at: f, withIntermediateDirectories: true); return f }()

  public init(outputURL: URL, fileType: AVFileType) throws {
    guard outputURL.isFileURL else { throw AVError(.exportFailed) }
    self.outputURL = outputURL; outputFileType = fileType
  }
  public convenience init(url: URL, fileType: AVFileType) throws { try self.init(outputURL: url, fileType: fileType) }
  open var availableMediaTypes: [AVMediaType] { soundOnly ? [.audio] : [.video, .audio] }
  private var soundOnly: Bool { [.m4a, .wav, .caf, .aiff, .aifc, .mp3].contains(outputFileType) }
  open func canApply(outputSettings: [String: Any]?, forMediaType t: AVMediaType) -> Bool { availableMediaTypes.contains(t) }
  open func canAdd(_ i: AVAssetWriterInput) -> Bool { status == .unknown && i.writer == nil && availableMediaTypes.contains(i.mediaType) }
  open func add(_ i: AVAssetWriterInput) { guard canAdd(i) else { return }; i.writer = self; inputs.append(i) }
  @discardableResult open func startWriting() -> Bool {
    guard status == .unknown else { return false }
    guard !FileManager.default.fileExists(atPath: outputURL.path) else { fail(AVError(.fileAlreadyExists)); return false }
    guard FileManager.default.isWritableFile(atPath: outputURL.deletingLastPathComponent().path) else { fail(AVError(.unknown)); return false }
    guard Media.tool("ffmpeg") != nil else { fail(AVError(.encoderNotFound)); return false }
    lock.withLock { state = .writing }; changed(); inputs.forEach { $0.ask() }
    return true
  }
  open func startSession(atSourceTime t: CMTime) { if start == nil { start = t }; inputs.forEach { $0.ask() } }
  open func endSession(atSourceTime t: CMTime) { end = t }
  fileprivate func fail(_ e: any Error) { lock.withLock { if state != .cancelled { state = .failed; problem = problem ?? e } }; changed() }
  open func cancelWriting() {
    guard status == .writing else { return }
    lock.withLock { state = .cancelled }; inputs.forEach { $0.stop() }; try? FileManager.default.removeItem(at: folder); changed()
  }
  private func finish() {
    defer { try? FileManager.default.removeItem(at: folder) }
    inputs.forEach { $0.markAsFinished() }
    let parts = inputs.compactMap { i in i.close().map { (i, $0) } }
    guard status == .writing else { return }
    guard !parts.isEmpty else { return fail(AVError(.unknown)) }
    var a = ["-v", "error", "-n", "-copyts"]
    for (i, file) in parts { if i.mediaType == .video, let turn = i.turn { a += ["-display_rotation:v:0", String(turn)] }; a += ["-i", "file:" + file.path] }
    for k in parts.indices { a += ["-map", String(k)] }
    if let start, let end, end > start { a += ["-t", String((end - start).seconds)] }
    for m in metadata { if let key = m.commonKey?.rawValue, let v = m.stringValue { a += ["-metadata", key + "=" + v] } }
    a += ["-c", "copy"]
    // HEVC needs this name for Apple's players.
    if parts.contains(where: { $0.0.isHEVC }) { a += ["-tag:v", "hvc1"] }
    let form: String
    switch outputFileType { case .mov: form = "mov"; case .wav: form = "wav"; case .caf: form = "caf"; case .aiff, .aifc: form = "aiff"; case .mp3: form = "mp3"; case .m4a: form = "ipod"; default: form = "mp4" }
    if ["mov", "mp4", "ipod"].contains(form), shouldOptimizeForNetworkUse { a += ["-movflags", "+faststart"] }
    a += ["-f", form, "file:" + outputURL.path]
    guard let (p, out) = Media.start("ffmpeg", a) else { return fail(AVError(.encoderNotFound)) }
    _ = out.readDataToEndOfFile(); p.waitUntilExit()
    guard p.terminationStatus == 0 else { try? FileManager.default.removeItem(at: outputURL); return fail(AVError(.exportFailed)) }
    lock.withLock { if state == .writing { state = .completed } }; changed()
  }
  open func finishWriting(completionHandler h: @escaping @Sendable () -> Void) { DispatchQueue.global().async { if self.status == .writing { self.finish() }; h() } }
  @available(*, deprecated) @discardableResult open func finishWriting() -> Bool { if status == .writing { finish() }; return status == .completed }
  open func finishWriting() async { await withCheckedContinuation { c in finishWriting { c.resume() } } }
}

/// Encodes one track. Samples wait in a short queue, so that an app can go on while ffmpeg works.
/// Without settings the track is encoded as H.264 or AAC, because samples come in decoded here.
open class AVAssetWriterInput: _AVObject, @unchecked Sendable {
  public let mediaType: AVMediaType, outputSettings: [String: Any]?, sourceFormatHint: CMFormatDescription?
  open var expectsMediaDataInRealTime = false, transform = CGAffineTransform.identity, naturalSize = CGSize.zero, metadata: [AVMetadataItem] = [], languageCode: String?, extendedLanguageTag: String?
  open var mediaTimeScale: CMTimeScale = 0, preferredVolume: Float = 1, marksOutputTrackAsEnabled = true, performsMultiPassEncodingIfSupported = false, mediaDataLocation = "", preferredMediaChunkDuration = CMTime.invalid
  fileprivate weak var writer: AVAssetWriter?
  private let lock = NSCondition()
  private var waiting: [(at: Double, data: Data)] = [], finished = false, stopped = false, running = false, broken = false
  private var process: Process?, pipe: Int32 = -1, file: URL?, wants: (DispatchQueue, @Sendable () -> Void)?, asked = false
  private var shape: (Int, Int, OSType)?, pcm: AudioStreamBasicDescription?
  private let most = 6

  public init(mediaType: AVMediaType, outputSettings: [String: Any]?, sourceFormatHint: CMFormatDescription? = nil) { self.mediaType = mediaType; self.outputSettings = outputSettings; self.sourceFormatHint = sourceFormatHint }
  open var isReadyForMoreMediaData: Bool { guard writer?.status == .writing else { return false }; return lock.withLock { !finished && !stopped && waiting.count < most } }
  open var canPerformMultiplePasses: Bool { false }
  fileprivate var isHEVC: Bool { mediaType == .video && codec.hasPrefix("hvc1") }
  private var codec: String { let c = outputSettings?[AVVideoCodecKey]; return (c as? AVVideoCodecType)?.rawValue ?? c as? String ?? "avc1" }
  /// ffmpeg counts the turn against the clock.
  fileprivate var turn: Int? { let t = transform, a = Int((atan2(Double(t.b), Double(t.a)) * 180 / .pi).rounded()); return a == 0 ? nil : -a }

  @discardableResult open func append(_ s: CMSampleBuffer) -> Bool {
    let at = s.outputPresentationTimeStamp
    if mediaType == .video { guard let b = s.imageBuffer else { return false }; return append(b, at) }
    guard mediaType == .audio, let sound = s.formatDescription?.audioStreamBasicDescription, sound.mFormatID == kAudioFormatLinearPCM, let block = s.dataBuffer else { return false }
    var data = Data(count: block.dataLength)
    let ok = data.withUnsafeMutableBytes { $0.baseAddress.map { CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: block.dataLength, destination: $0) } } == 0
    guard ok else { return false }
    if sound.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0, sound.mChannelsPerFrame > 1 {
      let each = Int(sound.mBitsPerChannel / 8), channels = Int(sound.mChannelsPerFrame), frames = data.count / each / channels; var mixed = Data(count: data.count)
      mixed.withUnsafeMutableBytes { to in data.withUnsafeBytes { from in for c in 0..<channels { for i in 0..<frames { memcpy(to.baseAddress! + (i * channels + c) * each, from.baseAddress! + (c * frames + i) * each, each) } } } }
      data = mixed
    }
    if pcm == nil { pcm = sound }
    return push(at, data)
  }
  fileprivate func append(_ b: CVPixelBuffer, _ at: CMTime) -> Bool {
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), type = CVPixelBufferGetPixelFormatType(b)
    guard let kind = Kind.of(type) else { NSLog("tapsim: a movie can't be written from pixels of the format %u", type); writer?.fail(AVError(.exportFailed)); return false }
    if let shape { guard shape == (w, h, type) else { writer?.fail(AVError(.exportFailed)); return false } } else { shape = (w, h, type) }
    var data = Data(count: kind.bytes(w, h)); data.withUnsafeMutableBytes { kind.copy(b, $0.baseAddress!, into: false) }
    return push(at, data)
  }
  private func push(_ at: CMTime, _ data: Data) -> Bool {
    guard let writer, writer.status == .writing, let start = writer.start, at.isNumeric else { return false }
    let t = (at - start).seconds
    if t < -1e-6 { return true }  // before the session, so it isn't in the movie
    lock.lock(); defer { lock.unlock() }
    guard !finished, !stopped, !broken else { return false }
    if !running {
      guard launch() else { broken = true; DispatchQueue.global().async { writer.fail(AVError(.encoderNotFound)) }; return false }
      running = true; Thread.detachNewThread { [self] in work() }
    }
    while waiting.count >= most * 2, !stopped, !broken { lock.wait() }  // an app that never asks whether there is room
    waiting.append((t, data)); lock.broadcast()
    return !broken
  }
  /// The encoder and the start of its stream
  private func launch() -> Bool {
    guard let writer else { return false }
    let to = writer.folder.appendingPathComponent(UUID().uuidString + ".mkv"), s = outputSettings
    var a = ["-v", "error", "-n", "-copyts", "-f", "matroska", "-i", "pipe:0"], head: [UInt8]
    if let (w, h, type) = shape, let kind = Kind.of(type) {
      head = Matroska.header(codec: "V_UNCOMPRESSED", video: (w, h, kind.tag), sound: nil)
      let W = max(2, Int(number(s?[AVVideoWidthKey]) ?? Double(w))) / 2 * 2, H = max(2, Int(number(s?[AVVideoHeightKey]) ?? Double(h))) / 2 * 2, range = "in_range=" + (kind.full ? "full" : "limited") + ":out_range=limited:out_color_matrix=bt709"
      switch s?[AVVideoScalingModeKey] as? String {
      case AVVideoScalingModeResizeAspect, AVVideoScalingModeFit: a += ["-vf", "scale=\(W):\(H):force_original_aspect_ratio=decrease:\(range),pad=\(W):\(H):-1:-1"]
      case AVVideoScalingModeResizeAspectFill: a += ["-vf", "scale=\(W):\(H):force_original_aspect_ratio=increase:\(range),crop=\(W):\(H)"]
      default: a += ["-vf", "scale=\(W):\(H):\(range)"]
      }
      let more = s?[AVVideoCompressionPropertiesKey] as? [String: Any]
      switch codec {
      case "hvc1", "muxa": a += ["-c:v", "libx265", "-preset", "veryfast", "-x265-params", "log-level=error", "-pix_fmt", "yuv420p"]
      case "jpeg": a += ["-c:v", "mjpeg", "-q:v", String(max(2, Int(31 - 29 * (number(more?[AVVideoQualityKey]) ?? 0.8)))), "-pix_fmt", "yuvj420p"]
      case let c where c.hasPrefix("ap"): a += ["-c:v", "prores_ks", "-pix_fmt", c == "ap4h" ? "yuva444p10le" : "yuv422p10le"]
      default: a += ["-c:v", "libx264", "-preset", "veryfast", "-pix_fmt", "yuv420p"]
      }
      a += ["-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-bf", "0", "-fps_mode", "passthrough", "-enc_time_base", "1:90000"]
      if let rate = number(more?[AVVideoAverageBitRateKey]) { a += ["-b:v", String(Int(rate))] }
      if let g = number(more?[AVVideoMaxKeyFrameIntervalKey]), g > 0 { a += ["-g", String(Int(g))] }
    } else if let d = pcm {
      let float = d.mFormatFlags & kAudioFormatFlagIsFloat != 0
      head = Matroska.header(codec: float ? "A_PCM/FLOAT/IEEE" : "A_PCM/INT/LIT", video: nil, sound: (d.mSampleRate, Int(d.mChannelsPerFrame), Int(d.mBitsPerChannel)))
      switch UInt32(number(s?[AVFormatIDKey]) ?? 0) {
      case kAudioFormatLinearPCM: a += ["-c:a", (number(s?[AVLinearPCMIsFloatKey]) ?? 0) != 0 || s?[AVLinearPCMIsFloatKey] as? Bool == true ? "pcm_f32le" : "pcm_s\(Int(number(s?[AVLinearPCMBitDepthKey]) ?? 16))le"]
      case kAudioFormatAppleLossless: a += ["-c:a", "alac"]
      case _ where [.wav, .aiff].contains(writer.outputFileType): a += ["-c:a", "pcm_s16le"]
      default: a += ["-c:a", "aac", "-aac_coder", "fast"]  // the other coder cracks at the end of a tone
      }
      if let r = number(s?[AVSampleRateKey]) { a += ["-ar", String(Int(r))] }
      if let c = number(s?[AVNumberOfChannelsKey]) { a += ["-ac", String(Int(c))] }
      if let b = number(s?[AVEncoderBitRateKey]) { a += ["-b:a", String(Int(b))] }
    } else { return false }
    guard let tool = Media.tool("ffmpeg") else { return false }
    // A socket instead of a pipe: writing to one that ffmpeg closed gives an error, not a signal that ends the app.
    var ends: [Int32] = [0, 0]
    guard socketpair(AF_UNIX, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0, &ends) == 0 else { return false }
    let p = Process(); p.executableURL = URL(fileURLWithPath: tool); p.arguments = a + ["file:" + to.path]
    p.standardInput = FileHandle(fileDescriptor: ends[1], closeOnDealloc: false); p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.standardError
    do { try p.run() } catch { Glibc.close(ends[0]); Glibc.close(ends[1]); return false }
    Glibc.close(ends[1]); process = p; pipe = ends[0]; file = to
    return head.withUnsafeBytes { send($0) }
  }
  private func send(_ b: UnsafeRawBufferPointer) -> Bool {
    var at = 0
    while at < b.count { let n = Glibc.send(pipe, b.baseAddress! + at, b.count - at, Int32(MSG_NOSIGNAL)); if n > 0 { at += n } else if errno != EINTR { return false } }
    return true
  }
  private func work() {
    while true {
      lock.lock()
      while waiting.isEmpty, !finished, !stopped { lock.wait() }
      guard let first = waiting.first, !stopped else { shutdown(pipe, Int32(SHUT_WR)); running = false; lock.broadcast(); lock.unlock(); return }
      lock.unlock()
      let ok = Matroska.block(at: Int((first.at * 1e6).rounded()), count: first.data.count).withUnsafeBytes { send($0) } && first.data.withUnsafeBytes { send($0) }
      lock.lock(); waiting.removeFirst(); if !ok { broken = true; stopped = true }; lock.broadcast(); lock.unlock()
      if !ok { writer?.fail(AVError(.exportFailed)) }
      ask()
    }
  }
  open func markAsFinished() { lock.lock(); finished = true; lock.broadcast(); lock.unlock() }
  fileprivate func stop() { lock.lock(); stopped = true; process?.terminate(); lock.broadcast(); lock.unlock() }
  /// The finished track, or nil if nothing was added to it
  fileprivate func close() -> URL? {
    lock.lock(); while running { lock.wait() }; let p = process, f = file, open = pipe; pipe = -1; lock.unlock()
    guard let p, let f else { return nil }
    p.waitUntilExit(); if open >= 0 { Glibc.close(open) }
    guard p.terminationStatus == 0 else { writer?.fail(AVError(.exportFailed)); return nil }
    return f
  }
  /// The block is called whenever there is room, until the track is finished.
  open func requestMediaDataWhenReady(on queue: DispatchQueue, using block: @escaping @Sendable () -> Void) { lock.withLock { wants = (queue, block) }; ask() }
  fileprivate func ask() {
    changed()
    guard isReadyForMoreMediaData, writer?.start != nil else { return }
    lock.lock(); let go = asked ? nil : wants; asked = asked || go != nil; lock.unlock()
    guard let (queue, block) = go else { return }
    queue.async { [weak self] in
      guard let self else { return }
      if isReadyForMoreMediaData { block() }
      lock.withLock { self.asked = false }
      // An app that had nothing to add is asked again a little later.
      if isReadyForMoreMediaData { queue.asyncAfter(deadline: .now() + 0.01) { [weak self] in self?.ask() } }
    }
  }
}

open class AVAssetWriterInputPixelBufferAdaptor: NSObject, @unchecked Sendable {
  public let assetWriterInput: AVAssetWriterInput, sourcePixelBufferAttributes: [String: Any]?
  private let lock = NSLock()
  private var pool: CVPixelBufferPool?
  public init(assetWriterInput: AVAssetWriterInput, sourcePixelBufferAttributes: [String: Any]?) { self.assetWriterInput = assetWriterInput; self.sourcePixelBufferAttributes = sourcePixelBufferAttributes }
  /// There is one once writing has started.
  open var pixelBufferPool: CVPixelBufferPool? {
    guard assetWriterInput.writer?.status == .writing, var a = sourcePixelBufferAttributes else { return nil }
    return lock.withLock {
      if pool == nil {
        for (key, other) in [(kCVPixelBufferWidthKey as String, AVVideoWidthKey), (kCVPixelBufferHeightKey as String, AVVideoHeightKey)] { a[key] = NSNumber(value: Int(number(a[key]) ?? number(assetWriterInput.outputSettings?[other]) ?? 0)) }
        a[kCVPixelBufferPixelFormatTypeKey as String] = NSNumber(value: UInt32(number(a[kCVPixelBufferPixelFormatTypeKey as String]) ?? Double(kCVPixelFormatType_32BGRA)))
        CVPixelBufferPoolCreate(nil, nil, a as NSDictionary, &pool)
      }
      return pool
    }
  }
  @discardableResult open func append(_ b: CVPixelBuffer, withPresentationTime t: CMTime) -> Bool { assetWriterInput.append(b, t) }
}
