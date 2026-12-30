@_exported import CoreAudioTypes
import Foundation

// The audio engine's formats, buffers, conversion and files. Its nodes are in Nodes.swift and Effects.swift.

public typealias AVAudioFrameCount = UInt32
public typealias AVAudioFramePosition = Int64
public typealias AVAudioChannelCount = UInt32
public typealias AVAudioPacketCount = UInt32
public typealias AVAudioNodeBus = Int
public typealias AVAudioNodeTapBlock = (AVAudioPCMBuffer, AVAudioTime) -> Void
public typealias AVAudioNodeCompletionHandler = @Sendable () -> Void
public typealias AVAudioConverterInputBlock = (AVAudioPacketCount, UnsafeMutablePointer<AVAudioConverterInputStatus>) -> AVAudioBuffer?
public let AVLinearPCMIsNonInterleaved = "AVLinearPCMIsNonInterleaved"
public enum AVAudioCommonFormat: UInt, Sendable { case otherFormat, pcmFormatFloat32, pcmFormatFloat64, pcmFormatInt16, pcmFormatInt32 }
public enum AVAudioConverterInputStatus: Int, Sendable { case haveData, noDataNow, endOfStream }
public enum AVAudioConverterOutputStatus: Int, Sendable { case haveData, inputRanDry, endOfStream, error }

open class AVAudioFormat: NSObject, @unchecked Sendable {
  public let commonFormat: AVAudioCommonFormat, sampleRate: Double, channelCount: AVAudioChannelCount, isInterleaved: Bool
  public init?(commonFormat format: AVAudioCommonFormat, sampleRate: Double, channels: AVAudioChannelCount, interleaved: Bool) {
    guard channels > 0, format != .otherFormat else { return nil }
    commonFormat = format; self.sampleRate = sampleRate; channelCount = channels; isInterleaved = interleaved
  }
  public convenience init?(standardFormatWithSampleRate sampleRate: Double, channels: AVAudioChannelCount) { self.init(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: channels, interleaved: false) }
  public convenience init?(streamDescription asbd: UnsafePointer<AudioStreamBasicDescription>) {
    let one = asbd.pointee; guard one.mFormatID == kAudioFormatLinearPCM else { return nil }
    let float = one.mFormatFlags & kAudioFormatFlagIsFloat != 0
    let format: AVAudioCommonFormat = float ? (one.mBitsPerChannel == 64 ? .pcmFormatFloat64 : .pcmFormatFloat32) : one.mBitsPerChannel == 16 ? .pcmFormatInt16 : .pcmFormatInt32
    self.init(commonFormat: format, sampleRate: one.mSampleRate, channels: one.mChannelsPerFrame, interleaved: one.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0)
  }
  /// With the keys of AVAudioRecorder's settings, for uncompressed sound.
  public convenience init?(settings: [String: Any]) {
    func number(_ key: String) -> Double? { (settings[key] as? NSNumber)?.doubleValue ?? (settings[key] as? Int).map(Double.init) ?? settings[key] as? Double ?? (settings[key] as? UInt32).map(Double.init) }
    guard UInt32(number(AVFormatIDKey) ?? 0) == kAudioFormatLinearPCM else { return nil }
    let bits = number(AVLinearPCMBitDepthKey) ?? 16, float = settings[AVLinearPCMIsFloatKey] as? Bool ?? false
    self.init(commonFormat: float ? (bits == 64 ? .pcmFormatFloat64 : .pcmFormatFloat32) : bits == 32 ? .pcmFormatInt32 : .pcmFormatInt16, sampleRate: number(AVSampleRateKey) ?? 44100, channels: UInt32(number(AVNumberOfChannelsKey) ?? 1),
              interleaved: !(settings[AVLinearPCMIsNonInterleaved] as? Bool ?? false))
  }
  open var isStandard: Bool { commonFormat == .pcmFormatFloat32 && !isInterleaved }
  var width: Int { switch commonFormat { case .pcmFormatInt16: 2; case .pcmFormatFloat64: 8; default: 4 } }
  open var settings: [String: Any] {
    [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: Int(channelCount), AVLinearPCMBitDepthKey: width * 8, AVLinearPCMIsFloatKey: [.pcmFormatFloat32, .pcmFormatFloat64].contains(commonFormat),
     AVLinearPCMIsNonInterleaved: !isInterleaved, AVLinearPCMIsBigEndianKey: false]
  }
  private lazy var description_: UnsafeMutablePointer<AudioStreamBasicDescription> = {
    let float = commonFormat == .pcmFormatFloat32 || commonFormat == .pcmFormatFloat64, frame = UInt32(width) * (isInterleaved ? channelCount : 1), new = UnsafeMutablePointer<AudioStreamBasicDescription>.allocate(capacity: 1)
    new.initialize(to: .init(mSampleRate: sampleRate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: (float ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked | (isInterleaved ? 0 : kAudioFormatFlagIsNonInterleaved),
                             mBytesPerPacket: frame, mFramesPerPacket: 1, mBytesPerFrame: frame, mChannelsPerFrame: channelCount, mBitsPerChannel: UInt32(width * 8), mReserved: 0)); return new
  }()
  open var streamDescription: UnsafePointer<AudioStreamBasicDescription> { .init(description_) }
  open override func isEqual(_ object: Any?) -> Bool { (object as? AVAudioFormat).map { ($0.commonFormat, $0.sampleRate, $0.channelCount, $0.isInterleaved || $0.channelCount == 1) == (commonFormat, sampleRate, channelCount, isInterleaved || channelCount == 1) } ?? false }
  open override var hash: Int { sampleRate.hashValue ^ Int(channelCount) }
}
open class AVAudioTime: NSObject, @unchecked Sendable {
  public let hostTime: UInt64, sampleTime: AVAudioFramePosition, sampleRate: Double, isHostTimeValid: Bool, isSampleTimeValid: Bool
  public init(hostTime: UInt64) { self.hostTime = hostTime; sampleTime = 0; sampleRate = 0; isHostTimeValid = true; isSampleTimeValid = false }
  public init(sampleTime: AVAudioFramePosition, atRate sampleRate: Double) { hostTime = 0; self.sampleTime = sampleTime; self.sampleRate = sampleRate; isHostTimeValid = false; isSampleTimeValid = true }
  public init(hostTime: UInt64, sampleTime: AVAudioFramePosition, atRate sampleRate: Double) { self.hostTime = hostTime; self.sampleTime = sampleTime; self.sampleRate = sampleRate; isHostTimeValid = true; isSampleTimeValid = true }
  open class func hostTime(forSeconds seconds: TimeInterval) -> UInt64 { UInt64(seconds * 1e9) }
  open class func seconds(forHostTime hostTime: UInt64) -> TimeInterval { Double(hostTime) / 1e9 }
}

// MARK: Buffers
open class AVAudioBuffer: NSObject, @unchecked Sendable {
  public let format: AVAudioFormat
  let list: UnsafeMutableAudioBufferListPointer
  init(_ format: AVAudioFormat, _ capacity: Int) {
    self.format = format; let buffers = format.isInterleaved ? 1 : Int(format.channelCount), size = max(1, capacity) * format.width * (format.isInterleaved ? Int(format.channelCount) : 1)
    list = AudioBufferList.allocate(maximumBuffers: buffers)
    for index in 0..<buffers { let memory = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16); memory.initializeMemory(as: UInt8.self, repeating: 0, count: size); list[index] = AudioBuffer(mNumberChannels: format.isInterleaved ? format.channelCount : 1, mDataByteSize: 0, mData: memory) }
  }
  deinit { for buffer in list { buffer.mData?.deallocate() }; UnsafeMutableRawPointer(list.unsafeMutablePointer).deallocate() }
  open var audioBufferList: UnsafePointer<AudioBufferList> { list.unsafePointer }
  open var mutableAudioBufferList: UnsafeMutablePointer<AudioBufferList> { list.unsafeMutablePointer }
}
open class AVAudioPCMBuffer: AVAudioBuffer, @unchecked Sendable {
  public let frameCapacity: AVAudioFrameCount
  private var pointers: UnsafeMutablePointer<UnsafeMutableRawPointer>
  public init?(pcmFormat format: AVAudioFormat, frameCapacity: AVAudioFrameCount) {
    self.frameCapacity = frameCapacity; let count = Int(format.channelCount); pointers = .allocate(capacity: count); super.init(format, Int(frameCapacity))
    for channel in 0..<count { pointers[channel] = format.isInterleaved ? list[0].mData! + channel * format.width : list[channel].mData! }
  }
  deinit { pointers.deallocate() }
  open var frameLength: AVAudioFrameCount = 0 {
    didSet { precondition(frameLength <= frameCapacity, "frameLength is over frameCapacity"); for index in list.indices { list[index].mDataByteSize = frameLength * UInt32(format.width) * (format.isInterleaved ? format.channelCount : 1) } }
  }
  open var stride: Int { format.isInterleaved ? Int(format.channelCount) : 1 }
  private func channels<T>(_ wanted: AVAudioCommonFormat, _ type: T.Type) -> UnsafePointer<UnsafeMutablePointer<T>>? {
    format.commonFormat == wanted ? UnsafeRawPointer(pointers).assumingMemoryBound(to: UnsafeMutablePointer<T>.self) : nil
  }
  open var floatChannelData: UnsafePointer<UnsafeMutablePointer<Float>>? { channels(.pcmFormatFloat32, Float.self) }
  open var int16ChannelData: UnsafePointer<UnsafeMutablePointer<Int16>>? { channels(.pcmFormatInt16, Int16.self) }
  open var int32ChannelData: UnsafePointer<UnsafeMutablePointer<Int32>>? { channels(.pcmFormatInt32, Int32.self) }
  func get(_ channel: Int, _ frame: Int) -> Double {
    let place = pointers[channel] + frame * stride * format.width
    switch format.commonFormat {
    case .pcmFormatInt16: return Double(place.load(as: Int16.self)) / 32768
    case .pcmFormatInt32: return Double(place.load(as: Int32.self)) / 2_147_483_648
    case .pcmFormatFloat64: return place.load(as: Double.self)
    default: return Double(place.load(as: Float.self))
    }
  }
  func set(_ channel: Int, _ frame: Int, _ value: Double) {
    let place = pointers[channel] + frame * stride * format.width
    switch format.commonFormat {
    case .pcmFormatInt16: place.storeBytes(of: Int16(max(-32768, min(32767, (value * 32768).rounded()))), as: Int16.self)
    case .pcmFormatInt32: place.storeBytes(of: Int32(max(-2_147_483_648, min(2_147_483_647, (value * 2_147_483_648).rounded()))), as: Int32.self)
    case .pcmFormatFloat64: place.storeBytes(of: value, as: Double.self)
    default: place.storeBytes(of: Float(value), as: Float.self)
    }
  }
}
public enum AVAudioConverterPrimeMethod: Int, Sendable { case pre, normal, none }
/// Between uncompressed formats. Another rate is drawn as straight lines between samples.
open class AVAudioConverter: NSObject, @unchecked Sendable {
  public let inputFormat: AVAudioFormat, outputFormat: AVAudioFormat
  open var primeMethod = AVAudioConverterPrimeMethod.normal, downmix = false, sampleRateConverterQuality = 0
  private var waiting: [[Double]], place = 0.0, ended = false
  public init?(from fromFormat: AVAudioFormat, to toFormat: AVAudioFormat) { guard fromFormat.sampleRate > 0, toFormat.sampleRate > 0 else { return nil }; inputFormat = fromFormat; outputFormat = toFormat; waiting = Array(repeating: [], count: Int(toFormat.channelCount)) }
  open func reset() { waiting = waiting.map { _ in [] }; place = 0; ended = false }
  private func take(_ buffer: AVAudioPCMBuffer) {
    let from = Int(buffer.format.channelCount), to = waiting.count
    for channel in 0..<to {
      for frame in 0..<Int(buffer.frameLength) {
        waiting[channel].append(to == 1 && from > 1 ? (0..<from).reduce(0) { $0 + buffer.get($1, frame) } / Double(from) : from == 1 ? buffer.get(0, frame) : channel < from ? buffer.get(channel, frame) : 0)
      }
    }
  }
  open func convert(to outputBuffer: AVAudioPCMBuffer, from inputBuffer: AVAudioPCMBuffer) throws {
    guard inputBuffer.format.sampleRate == outputBuffer.format.sampleRate, outputBuffer.frameCapacity >= inputBuffer.frameLength else { throw NSError(domain: NSOSStatusErrorDomain, code: -50) }
    reset(); take(inputBuffer); for channel in waiting.indices { for frame in waiting[channel].indices { outputBuffer.set(channel, frame, waiting[channel][frame]) } }
    outputBuffer.frameLength = inputBuffer.frameLength; reset()
  }
  @discardableResult open func convert(to outputBuffer: AVAudioBuffer, error outError: UnsafeMutablePointer<NSError?>?, withInputFrom inputBlock: AVAudioConverterInputBlock) -> AVAudioConverterOutputStatus {
    guard let out = outputBuffer as? AVAudioPCMBuffer else { outError?.pointee = NSError(domain: NSOSStatusErrorDomain, code: -50); return .error }
    let step = inputFormat.sampleRate / outputFormat.sampleRate; var made = 0, dry = false
    while made < Int(out.frameCapacity) {
      let count = waiting[0].count, index = Int(place)
      if index + 1 < count || index < count && (ended || step == 1) {
        for channel in waiting.indices { let now = waiting[channel][index], next = index + 1 < count ? waiting[channel][index + 1] : now; out.set(channel, made, now + (next - now) * (place - Double(index))) }
        made += 1; place += step; continue
      }
      if ended { break }
      let used = min(index, count); for channel in waiting.indices { waiting[channel].removeFirst(used) }; place -= Double(used)
      var status = AVAudioConverterInputStatus.haveData
      let more = inputBlock(AVAudioPacketCount((Double(Int(out.frameCapacity) - made) * step).rounded(.up)), &status)
      if status == .endOfStream { ended = true } else if status == .noDataNow { dry = true; break } else if let more = more as? AVAudioPCMBuffer, more.frameLength > 0 { take(more) } else { dry = true; break }
    }
    out.frameLength = AVAudioFrameCount(made)
    return made > 0 && !dry ? .haveData : ended && made == 0 ? .endOfStream : dry ? .inputRanDry : .haveData
  }
}

/// Reads and writes WAV files. Other kinds throw.
open class AVAudioFile: NSObject, @unchecked Sendable {
  public let url: URL, fileFormat: AVAudioFormat, processingFormat: AVAudioFormat
  open var framePosition: AVAudioFramePosition = 0
  open private(set) var length: AVAudioFramePosition = 0
  private var data = Data(), writes = false
  private static func bad(_ code: Int = 0x7479_703F) -> NSError { NSError(domain: "com.apple.coreaudio.avfaudio", code: code) }
  public convenience init(forReading fileURL: URL) throws { try self.init(forReading: fileURL, commonFormat: .pcmFormatFloat32, interleaved: false) }
  public init(forReading fileURL: URL, commonFormat format: AVAudioCommonFormat, interleaved: Bool) throws {
    var all = try Data(contentsOf: fileURL)
    if all.prefix(4) != Data("RIFF".utf8), let (p, out) = Media.start("ffmpeg", ["-v", "error"] + Media.source(fileURL) + ["-vn", "-f", "wav", "-c:a", "pcm_f32le", "-"]) {  // MP3, AAC, AIFF and others
      all = out.readDataToEndOfFile(); p.waitUntilExit()
    }
    guard all.count > 12, all.prefix(4) == Data("RIFF".utf8), all[8..<12] == Data("WAVE".utf8) else { throw Self.bad() }
    func number(_ at: Int, _ bytes: Int) -> Int { (0..<bytes).reduce(0) { $0 | Int(all[at + $1]) << (8 * $1) } }
    var at = 12, kind: AVAudioFormat?, samples: Data?
    while at + 8 <= all.count {
      let name = String(decoding: all[at..<at + 4], as: UTF8.self), size = min(number(at + 4, 4), all.count - at - 8)
      if name == "fmt ", size >= 16 {
        let code = number(at + 8, 2) == 0xFFFE && size >= 26 ? number(at + 32, 2) : number(at + 8, 2), bits = number(at + 22, 2)
        let common: AVAudioCommonFormat = switch (code, bits) { case (1, 16): .pcmFormatInt16; case (1, 32): .pcmFormatInt32; case (3, 32): .pcmFormatFloat32; case (3, 64): .pcmFormatFloat64; default: .otherFormat }
        kind = AVAudioFormat(commonFormat: common, sampleRate: Double(number(at + 12, 4)), channels: UInt32(number(at + 10, 2)), interleaved: true)
      } else if name == "data" { samples = Data(all[at + 8..<at + 8 + size]) }
      at += 8 + size + size % 2
    }
    guard let kind, let samples, let work = AVAudioFormat(commonFormat: format, sampleRate: kind.sampleRate, channels: kind.channelCount, interleaved: interleaved) else { throw Self.bad() }
    url = fileURL; fileFormat = kind; processingFormat = work; data = samples; super.init(); length = AVAudioFramePosition(samples.count / (kind.width * Int(kind.channelCount)))
  }
  public convenience init(forWriting fileURL: URL, settings: [String: Any]) throws { try self.init(forWriting: fileURL, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false) }
  public init(forWriting fileURL: URL, settings: [String: Any], commonFormat format: AVAudioCommonFormat, interleaved: Bool) throws {
    guard let asked = AVAudioFormat(settings: settings), let kind = AVAudioFormat(commonFormat: asked.commonFormat, sampleRate: asked.sampleRate, channels: asked.channelCount, interleaved: true),
          let work = AVAudioFormat(commonFormat: format, sampleRate: kind.sampleRate, channels: kind.channelCount, interleaved: interleaved) else { throw Self.bad() }
    url = fileURL; fileFormat = kind; processingFormat = work; writes = true; super.init(); try save()
  }
  open func read(into buffer: AVAudioPCMBuffer) throws { try read(into: buffer, frameCount: buffer.frameCapacity) }
  open func read(into buffer: AVAudioPCMBuffer, frameCount frames: AVAudioFrameCount) throws {
    let count = min(Int(frames), Int(buffer.frameCapacity), Int(length - framePosition)), size = fileFormat.width * Int(fileFormat.channelCount)
    guard count > 0, let part = AVAudioPCMBuffer(pcmFormat: fileFormat, frameCapacity: UInt32(count)) else { buffer.frameLength = 0; if framePosition >= length, length > 0 { throw Self.bad(-39) }; return }
    data.withUnsafeBytes { part.list[0].mData!.copyMemory(from: $0.baseAddress! + Int(framePosition) * size, byteCount: count * size) }
    for channel in 0..<min(Int(buffer.format.channelCount), Int(fileFormat.channelCount)) { for frame in 0..<count { buffer.set(channel, frame, part.get(channel, frame)) } }
    buffer.frameLength = UInt32(count); framePosition += AVAudioFramePosition(count)
  }
  /// Frames from anywhere in the file, for a player.
  func unpack(_ from: Int, _ count: Int, into block: Block, at: Int) {
    let format = fileFormat, frame = format.width * Int(format.channelCount), count = min(count, Int(length) - from); guard count > 0 else { return }
    data.withUnsafeBytes { all in AVFoundation.unpack({ all.baseAddress! + from * frame + $0 * format.width }, format, Int(format.channelCount), count, into: block, at: at) }
  }
  open func write(from buffer: AVAudioPCMBuffer) throws {
    guard writes, let part = AVAudioPCMBuffer(pcmFormat: fileFormat, frameCapacity: max(1, buffer.frameLength)) else { throw Self.bad() }
    for channel in 0..<Int(fileFormat.channelCount) { for frame in 0..<Int(buffer.frameLength) { part.set(channel, frame, buffer.get(min(channel, Int(buffer.format.channelCount) - 1), frame)) } }
    let new = Data(bytes: part.list[0].mData!, count: Int(buffer.frameLength) * fileFormat.width * Int(fileFormat.channelCount)); data.append(new)
    length += AVAudioFramePosition(buffer.frameLength); framePosition = length
    let file = try FileHandle(forUpdating: url); defer { try? file.close() }
    try file.seekToEnd(); try file.write(contentsOf: new)
    for (place, size) in [(4, 36 + data.count), (40, data.count)] { try file.seek(toOffset: UInt64(place)); try withUnsafeBytes(of: UInt32(truncatingIfNeeded: size).littleEndian) { try file.write(contentsOf: Data($0)) } }
  }
  open func close() {}
  private func save() throws {
    var all = Data("RIFF".utf8); func put(_ value: Int, _ bytes: Int) { for index in 0..<bytes { all.append(UInt8(truncatingIfNeeded: value >> (8 * index))) } }
    let frame = fileFormat.width * Int(fileFormat.channelCount), float = fileFormat.commonFormat == .pcmFormatFloat32 || fileFormat.commonFormat == .pcmFormatFloat64
    put(36 + data.count, 4); all += Data("WAVEfmt ".utf8); put(16, 4); put(float ? 3 : 1, 2); put(Int(fileFormat.channelCount), 2); put(Int(fileFormat.sampleRate), 4); put(Int(fileFormat.sampleRate) * frame, 4); put(frame, 2); put(fileFormat.width * 8, 2)
    all += Data("data".utf8); put(data.count, 4); all += data; try all.write(to: url)
  }
}
