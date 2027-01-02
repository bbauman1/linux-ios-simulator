@_exported import CoreAudioTypes
import AudioToolbox
import CoreMedia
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

/// What the channels are for: a number that names a usual order, or a list of descriptions.
open class AVAudioChannelLayout: NSObject, @unchecked Sendable {
  private let memory: UnsafeMutableRawPointer
  public init(layout: UnsafePointer<AudioChannelLayout>) {
    let size = AudioChannelLayout.sizeInBytes(maximumDescriptions: max(1, Int(layout.pointee.mNumberChannelDescriptions))); memory = .allocate(byteCount: size, alignment: 8)
    memory.copyMemory(from: layout, byteCount: layout.pointee.mNumberChannelDescriptions == 0 ? AudioChannelLayout.sizeInBytes(maximumDescriptions: 0) : size)
  }
  public convenience init?(layoutTag: AudioChannelLayoutTag) {
    guard layoutTag != kAudioChannelLayoutTag_UseChannelDescriptions, layoutTag != kAudioChannelLayoutTag_UseChannelBitmap, AudioChannelLayoutTag_GetNumberOfChannels(layoutTag) > 0 else { return nil }
    var one = AudioChannelLayout(); one.mChannelLayoutTag = layoutTag; self.init(layout: &one)
  }
  deinit { memory.deallocate() }
  open var layout: UnsafePointer<AudioChannelLayout> { .init(memory.assumingMemoryBound(to: AudioChannelLayout.self)) }
  open var layoutTag: AudioChannelLayoutTag { layout.pointee.mChannelLayoutTag }
  open var channelCount: AVAudioChannelCount {
    switch layoutTag { case kAudioChannelLayoutTag_UseChannelDescriptions: layout.pointee.mNumberChannelDescriptions; case kAudioChannelLayoutTag_UseChannelBitmap: UInt32(layout.pointee.mChannelBitmap.rawValue.nonzeroBitCount); default: AudioChannelLayoutTag_GetNumberOfChannels(layoutTag) }
  }
  open override func isEqual(_ object: Any?) -> Bool {
    guard let other = object as? AVAudioChannelLayout, other.layoutTag == layoutTag, other.channelCount == channelCount else { return false }
    let from = AudioChannelLayout.sizeInBytes(maximumDescriptions: 0); return layoutTag != kAudioChannelLayoutTag_UseChannelDescriptions || memcmp(memory + from, other.memory + from, Int(channelCount) * MemoryLayout<AudioChannelDescription>.stride) == 0
  }
  open override var hash: Int { Int(layoutTag) }
}
/*@objcMembers*/ open class AVAudioFormat: NSObject, @unchecked Sendable {
  public let commonFormat: AVAudioCommonFormat, sampleRate: Double, channelCount: AVAudioChannelCount, isInterleaved: Bool, channelLayout: AVAudioChannelLayout?
  open var magicCookie: Data?
  /// For compressed sound, what it was made from
  private let other: AudioStreamBasicDescription?
  private init(_ format: AVAudioCommonFormat, _ rate: Double, _ channels: AVAudioChannelCount, _ interleaved: Bool, _ layout: AVAudioChannelLayout?, _ other: AudioStreamBasicDescription? = nil) { commonFormat = format; sampleRate = rate; channelCount = channels; isInterleaved = interleaved; channelLayout = layout; self.other = other }
  /// For us, with any number of channels.
  convenience init(plain rate: Double, _ channels: Int, _ format: AVAudioCommonFormat = .pcmFormatFloat32, interleaved: Bool = false) { let count = UInt32(max(1, channels)); self.init(format, rate, count, interleaved, count > 2 ? AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | count) : nil) }
  /// 48,000 samples a second in stereo.
  public convenience override init() { self.init(plain: 48000, 2) }
  /// More than two channels need a layout.
  public convenience init?(commonFormat format: AVAudioCommonFormat, sampleRate: Double, channels: AVAudioChannelCount, interleaved: Bool) {
    guard channels > 0, channels <= 2, format != .otherFormat else { return nil }
    self.init(format, sampleRate, channels, interleaved, nil)
  }
  public convenience init(commonFormat format: AVAudioCommonFormat, sampleRate: Double, interleaved: Bool, channelLayout layout: AVAudioChannelLayout) { self.init(format, sampleRate, layout.channelCount, interleaved, layout) }
  public convenience init?(standardFormatWithSampleRate sampleRate: Double, channels: AVAudioChannelCount) { self.init(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: channels, interleaved: false) }
  public convenience init(standardFormatWithSampleRate sampleRate: Double, channelLayout layout: AVAudioChannelLayout) { self.init(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, interleaved: false, channelLayout: layout) }
  public convenience init?(streamDescription asbd: UnsafePointer<AudioStreamBasicDescription>) { self.init(streamDescription: asbd, channelLayout: nil) }
  public convenience init?(streamDescription asbd: UnsafePointer<AudioStreamBasicDescription>, channelLayout layout: AVAudioChannelLayout?) {
    let one = asbd.pointee; guard one.mChannelsPerFrame > 0, one.mChannelsPerFrame <= 2 || layout?.channelCount == one.mChannelsPerFrame else { return nil }
    let float = one.mFormatFlags & kAudioFormatFlagIsFloat != 0, separate = one.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0, native = one.mFormatID == kAudioFormatLinearPCM && one.mFormatFlags & kAudioFormatFlagIsBigEndian == 0 && (float || one.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0)
    let format: AVAudioCommonFormat = switch (native, float, one.mBitsPerChannel) { case (true, true, 64): .pcmFormatFloat64; case (true, true, 32): .pcmFormatFloat32; case (true, false, 16): .pcmFormatInt16; case (true, false, 32): .pcmFormatInt32; default: .otherFormat }
    self.init(format, one.mSampleRate, one.mChannelsPerFrame, one.mFormatID != kAudioFormatLinearPCM || !separate, layout, format == .otherFormat ? one : nil)
  }
  /// With the keys of AVAudioRecorder's settings.
  public convenience init?(settings: [String: Any]) {
    func number(_ key: String) -> Double? { (settings[key] as? NSNumber)?.doubleValue ?? (settings[key] as? Int).map(Double.init) ?? settings[key] as? Double ?? (settings[key] as? UInt32).map(Double.init) }
    guard let kind = number(AVFormatIDKey).map({ UInt32($0) }) else { return nil }
    let layout = (settings[AVChannelLayoutKey] as? Data).flatMap { data in data.count >= AudioChannelLayout.sizeInBytes(maximumDescriptions: 0) ? data.withUnsafeBytes { raw -> AVAudioChannelLayout in let copy = UnsafeMutableRawPointer.allocate(byteCount: max(raw.count, MemoryLayout<AudioChannelLayout>.size), alignment: 8); defer { copy.deallocate() }; copy.copyMemory(from: raw.baseAddress!, byteCount: raw.count); return .init(layout: copy.assumingMemoryBound(to: AudioChannelLayout.self)) } : nil }
    let rate = number(AVSampleRateKey) ?? 44100, channels = UInt32(number(AVNumberOfChannelsKey) ?? layout.map { Double($0.channelCount) } ?? 1), bits = UInt32(number(AVLinearPCMBitDepthKey) ?? 16)
    let float = number(AVLinearPCMIsFloatKey) ?? 0 != 0, separate = number(AVLinearPCMIsNonInterleaved) ?? 0 != 0, big = number(AVLinearPCMIsBigEndianKey) ?? 0 != 0, pcm = kind == kAudioFormatLinearPCM, frame = bits / 8 * (separate ? 1 : channels)
    var one = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: kind, mFormatFlags: pcm ? (float ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked | (separate ? kAudioFormatFlagIsNonInterleaved : 0) | (big ? kAudioFormatFlagIsBigEndian : 0) : 0,
                                          mBytesPerPacket: pcm ? frame : 0, mFramesPerPacket: pcm ? 1 : kind == kAudioFormatAppleLossless ? 4096 : 1024, mBytesPerFrame: pcm ? frame : 0, mChannelsPerFrame: channels, mBitsPerChannel: pcm ? bits : 0, mReserved: 0)
    self.init(streamDescription: &one, channelLayout: layout)
  }
  public convenience init(cmAudioFormatDescription formatDescription: CMAudioFormatDescription) {
    var one = formatDescription.audioStreamBasicDescription ?? AVAudioNode.standard.streamDescription.pointee; let count = max(1, one.mChannelsPerFrame); one.mChannelsPerFrame = count
    let made = AVAudioFormat(streamDescription: &one, channelLayout: count > 2 ? AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | count) : nil)!
    self.init(made.commonFormat, made.sampleRate, made.channelCount, made.isInterleaved, made.channelLayout, made.other)
    magicCookie = formatDescription.magicCookie
  }
  open var isStandard: Bool { commonFormat == .pcmFormatFloat32 && !isInterleaved }
  var width: Int { switch commonFormat { case .pcmFormatInt16: 2; case .pcmFormatFloat64: 8; case .otherFormat: Int(other!.mBitsPerChannel / 8); default: 4 } }
  open var settings: [String: Any] {
    var all: [String: Any] = [AVFormatIDKey: streamDescription.pointee.mFormatID, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: Int(channelCount)]
    if let channelLayout { all[AVChannelLayoutKey] = Data(bytes: channelLayout.layout, count: AudioChannelLayout.sizeInBytes(maximumDescriptions: Int(channelLayout.layout.pointee.mNumberChannelDescriptions))) }
    guard streamDescription.pointee.mFormatID == kAudioFormatLinearPCM else { return all }
    all[AVLinearPCMBitDepthKey] = Int(streamDescription.pointee.mBitsPerChannel); all[AVLinearPCMIsFloatKey] = streamDescription.pointee.mFormatFlags & kAudioFormatFlagIsFloat != 0
    all[AVLinearPCMIsNonInterleaved] = !isInterleaved; all[AVLinearPCMIsBigEndianKey] = streamDescription.pointee.mFormatFlags & kAudioFormatFlagIsBigEndian != 0; return all
  }
  private lazy var description_: UnsafeMutablePointer<AudioStreamBasicDescription> = {
    let new = UnsafeMutablePointer<AudioStreamBasicDescription>.allocate(capacity: 1); if let other { new.initialize(to: other); return new }
    let float = commonFormat == .pcmFormatFloat32 || commonFormat == .pcmFormatFloat64, frame = UInt32(width) * (isInterleaved ? channelCount : 1)
    new.initialize(to: .init(mSampleRate: sampleRate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: (float ? kAudioFormatFlagIsFloat : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked | (isInterleaved ? 0 : kAudioFormatFlagIsNonInterleaved),
                             mBytesPerPacket: frame, mFramesPerPacket: 1, mBytesPerFrame: frame, mChannelsPerFrame: channelCount, mBitsPerChannel: UInt32(width * 8), mReserved: 0)); return new
  }()
  deinit { description_.deallocate() }
  open var streamDescription: UnsafePointer<AudioStreamBasicDescription> { .init(description_) }
  open private(set) lazy var formatDescription: CMAudioFormatDescription = {
    var made: CMAudioFormatDescription?; let cookie = magicCookie ?? Data()
    _ = cookie.withUnsafeBytes { CMAudioFormatDescriptionCreate(allocator: nil, asbd: streamDescription, layoutSize: channelLayout == nil ? 0 : AudioChannelLayout.sizeInBytes(maximumDescriptions: 0), layout: channelLayout.map { UnsafeRawPointer($0.layout) }, magicCookieSize: cookie.count, magicCookie: cookie.isEmpty ? nil : $0.baseAddress, extensions: nil, formatDescriptionOut: &made) }
    return made!
  }()
  open override func isEqual(_ object: Any?) -> Bool {
    guard let to = object as? AVAudioFormat, (to.commonFormat, to.sampleRate, to.channelCount, to.isInterleaved || to.channelCount == 1) == (commonFormat, sampleRate, channelCount, isInterleaved || channelCount == 1) else { return false }
    // Without a layout one and two channels are mono and stereo.
    func tag(_ f: AVAudioFormat) -> AudioChannelLayoutTag { f.channelLayout?.layoutTag ?? (f.channelCount == 1 ? kAudioChannelLayoutTag_Mono : kAudioChannelLayoutTag_Stereo) }
    return tag(to) == tag(self) && (channelLayout == nil || to.channelLayout == nil || channelLayout!.isEqual(to.channelLayout)) && to.other.map { [$0.mFormatID, $0.mFormatFlags, $0.mBitsPerChannel] } == other.map { [$0.mFormatID, $0.mFormatFlags, $0.mBitsPerChannel] }
  }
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
#if SIM_OBJC_RUNTIME
extension AVAudioFormat {   // for Objective-C, which has enums of its own
  @objc(commonFormat) var _commonFormat: UInt { UInt(commonFormat.rawValue) }
  @objc(copyWithZone:) func _copy(_ zone: NSZone?) -> Any { self }
}
#endif

// MARK: Buffers
open class AVAudioBuffer: NSObject, @unchecked Sendable {
  public let format: AVAudioFormat
  let list: UnsafeMutableAudioBufferListPointer
  /// Called instead of freeing the memory, when that belongs to somebody else
  private var release: ((UnsafePointer<AudioBufferList>) -> Void)?
  init(_ format: AVAudioFormat, _ capacity: Int) {
    self.format = format; let buffers = format.isInterleaved ? 1 : Int(format.channelCount), size = max(1, capacity) * format.width * (format.isInterleaved ? Int(format.channelCount) : 1)
    list = AudioBufferList.allocate(maximumBuffers: buffers)
    for index in 0..<buffers { let memory = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16); memory.initializeMemory(as: UInt8.self, repeating: 0, count: size); list[index] = AudioBuffer(mNumberChannels: format.isInterleaved ? format.channelCount : 1, mDataByteSize: 0, mData: memory) }
  }
  /// Memory for packets
  init(_ format: AVAudioFormat, bytes: Int) {
    self.format = format; list = AudioBufferList.allocate(maximumBuffers: 1); let memory = UnsafeMutableRawPointer.allocate(byteCount: max(1, bytes), alignment: 16); memory.initializeMemory(as: UInt8.self, repeating: 0, count: max(1, bytes))
    list[0] = AudioBuffer(mNumberChannels: format.channelCount, mDataByteSize: 0, mData: memory)
  }
  /// Memory of the app. The list itself is copied, because apps pass one from their stack.
  init(_ format: AVAudioFormat, _ given: UnsafePointer<AudioBufferList>, _ deallocator: ((UnsafePointer<AudioBufferList>) -> Void)?) {
    let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: given)); self.format = format; list = AudioBufferList.allocate(maximumBuffers: buffers.count)
    for index in buffers.indices { list[index] = buffers[index] }
    release = deallocator ?? { _ in }
  }
  public override convenience init() { self.init(AVAudioNode.standard, 0) }
  deinit { if let release { release(list.unsafePointer) } else { for buffer in list { buffer.mData?.deallocate() } }; UnsafeMutableRawPointer(list.unsafeMutablePointer).deallocate() }
  open var audioBufferList: UnsafePointer<AudioBufferList> { list.unsafePointer }
  open var mutableAudioBufferList: UnsafeMutablePointer<AudioBufferList> { list.unsafeMutablePointer }
}
open class AVAudioPCMBuffer: AVAudioBuffer, @unchecked Sendable {
  public let frameCapacity: AVAudioFrameCount
  private var pointers: UnsafeMutablePointer<UnsafeMutableRawPointer>
  public init?(pcmFormat format: AVAudioFormat, frameCapacity: AVAudioFrameCount) {
    guard format.commonFormat != .otherFormat else { return nil }
    self.frameCapacity = frameCapacity; let count = Int(format.channelCount); pointers = .allocate(capacity: count); super.init(format, Int(frameCapacity))
    for channel in 0..<count { pointers[channel] = format.isInterleaved ? list[0].mData! + channel * format.width : list[channel].mData! }
  }
  /// Uses the app's memory as it is. It holds as many frames as fit in it, and all of them count.
  public init?(pcmFormat format: AVAudioFormat, bufferListNoCopy bufferList: UnsafePointer<AudioBufferList>, deallocator: ((UnsafePointer<AudioBufferList>) -> Void)? = nil) {
    let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: bufferList)), count = Int(format.channelCount), frame = format.width * (format.isInterleaved ? count : 1)
    guard format.commonFormat != .otherFormat, frame > 0, buffers.count == (format.isInterleaved ? 1 : count), buffers.allSatisfy({ $0.mData != nil }) else { return nil }
    frameCapacity = AVAudioFrameCount(Int(buffers.map(\.mDataByteSize).min() ?? 0) / frame); pointers = .allocate(capacity: count); super.init(format, bufferList, deallocator)
    for channel in 0..<count { pointers[channel] = format.isInterleaved ? list[0].mData! + channel * format.width : list[channel].mData! }
    frameLength = frameCapacity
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
/// Packets of compressed sound
open class AVAudioCompressedBuffer: AVAudioBuffer, @unchecked Sendable {
  public let packetCapacity: AVAudioPacketCount, maximumPacketSize: Int
  open var packetCount: AVAudioPacketCount = 0 { didSet { precondition(packetCount <= packetCapacity, "packetCount is over packetCapacity") } }
  /// Nil when all packets have the same size
  public let packetDescriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?
  open var packetDependencies: UnsafeMutablePointer<AudioStreamPacketDependencyDescription>? { nil }
  public init(format: AVAudioFormat, packetCapacity: AVAudioPacketCount, maximumPacketSize: Int) {
    self.packetCapacity = packetCapacity; self.maximumPacketSize = maximumPacketSize; let count = max(1, Int(packetCapacity))
    packetDescriptions = format.streamDescription.pointee.mBytesPerPacket > 0 ? nil : .allocate(capacity: count); packetDescriptions?.initialize(repeating: .init(), count: count)
    super.init(format, bytes: Int(packetCapacity) * maximumPacketSize)
  }
  /// For formats whose packets all have the same size
  public convenience init(format: AVAudioFormat, packetCapacity: AVAudioPacketCount) { self.init(format: format, packetCapacity: packetCapacity, maximumPacketSize: Int(format.streamDescription.pointee.mBytesPerPacket)) }
  public convenience init(copying other: AVAudioCompressedBuffer) {
    self.init(format: other.format, packetCapacity: other.packetCapacity, maximumPacketSize: other.maximumPacketSize); data.copyMemory(from: other.data, byteCount: Int(other.byteLength)); byteLength = other.byteLength; packetCount = other.packetCount
    if let from = other.packetDescriptions { packetDescriptions?.update(from: from, count: Int(packetCount)) }
  }
  deinit { packetDescriptions?.deallocate() }
  open var data: UnsafeMutableRawPointer { list[0].mData! }
  open var byteCapacity: UInt32 { packetCapacity * UInt32(maximumPacketSize) }
  open var byteLength: UInt32 { get { list[0].mDataByteSize } set { precondition(newValue <= byteCapacity, "byteLength is over byteCapacity"); list[0].mDataByteSize = newValue } }
  var packets: [UnsafeRawBufferPointer] {
    let size = Int(format.streamDescription.pointee.mBytesPerPacket)
    return (0..<Int(packetCount)).compactMap { i in
      let (from, count) = packetDescriptions.map { (Int($0[i].mStartOffset), Int($0[i].mDataByteSize)) } ?? (i * size, size)
      return from >= 0 && from + count <= Int(byteCapacity) ? UnsafeRawBufferPointer(start: data + from, count: count) : nil
    }
  }
  /// False if there is no room left
  func add(_ packet: Data) -> Bool {
    let from = Int(byteLength); guard packetCount < packetCapacity, from + packet.count <= Int(byteCapacity) else { return false }
    packet.withUnsafeBytes { if let base = $0.baseAddress { (data + from).copyMemory(from: base, byteCount: $0.count) } }
    packetDescriptions?[Int(packetCount)] = .init(mStartOffset: Int64(from), mVariableFramesInPacket: 0, mDataByteSize: UInt32(packet.count)); byteLength += UInt32(packet.count); packetCount += 1; return true
  }
}

/// Between uncompressed formats, and to and from packets with ffmpeg's libraries. Another rate is drawn as straight lines between samples.
open class AVAudioConverter: NSObject, @unchecked Sendable {
  public let inputFormat: AVAudioFormat, outputFormat: AVAudioFormat
  open var primeMethod = AVAudioConverterPrimeMethod.normal, downmix = false, sampleRateConverterQuality = 0
  private var waiting: [[Double]], place = 0.0, ended = false
  private var decoder: _SoundDecoder?, encoder: _SoundEncoder?
  /// Samples too few for a packet, and packets there was no room for
  private var rest: [[Float]] = [], ready: [Data] = [], finished = false
  private var packs: Bool { outputFormat.commonFormat == .otherFormat }
  public init?(from fromFormat: AVAudioFormat, to toFormat: AVAudioFormat) {
    guard fromFormat.sampleRate > 0, toFormat.sampleRate > 0, fromFormat.commonFormat != .otherFormat || _SoundDecoder.knows(fromFormat.streamDescription.pointee.mFormatID),
      toFormat.commonFormat != .otherFormat || _SoundEncoder.knows(toFormat.streamDescription.pointee.mFormatID) else { return nil }
    inputFormat = fromFormat; outputFormat = toFormat; waiting = Array(repeating: [], count: Int(toFormat.channelCount)); super.init(); rest = waiting.map { _ in [Float]() }
    if packs { maximumOutputPacketSize = 1536 * Int(toFormat.channelCount) * (toFormat.streamDescription.pointee.mFormatID == kAudioFormatAppleLossless ? 6 : 1) }
  }
  open func reset() { waiting = waiting.map { _ in [] }; rest = rest.map { _ in [] }; place = 0; ended = false; finished = false; ready = []; encoder = nil; decoder?.reset() }
  private func take(_ buffer: AVAudioPCMBuffer) { take(Int(buffer.format.channelCount), Int(buffer.frameLength), buffer.get) }
  private func take(_ from: Int, _ frames: Int, _ get: (Int, Int) -> Double) {
    let to = waiting.count, map = channelMap.map(\.intValue)
    for channel in 0..<to {
      for frame in 0..<frames {
        if map.count == to { waiting[channel].append((0..<from).contains(map[channel]) ? get(map[channel], frame) : 0); continue }
        waiting[channel].append(to == 1 && from > 1 ? (0..<from).reduce(0) { $0 + get($1, frame) } / Double(from) : from == 1 ? get(0, frame) : channel < from ? get(channel, frame) : 0)
      }
    }
  }
  private func take(_ buffer: AVAudioCompressedBuffer) {
    if decoder == nil { decoder = _SoundDecoder(inputFormat.streamDescription.pointee); decoder?.cookie = magicCookie ?? inputFormat.magicCookie ?? buffer.format.magicCookie }
    guard let decoder else { return }
    for packet in buffer.packets { let sound = decoder.decode(packet); take(sound.count, sound.first?.count ?? 0) { Double(sound[$0][$1]) } }
  }
  open func convert(to outputBuffer: AVAudioPCMBuffer, from inputBuffer: AVAudioPCMBuffer) throws {
    guard inputBuffer.format.sampleRate == outputBuffer.format.sampleRate, outputBuffer.frameCapacity >= inputBuffer.frameLength else { throw NSError(domain: NSOSStatusErrorDomain, code: -50) }
    reset(); take(inputBuffer); for channel in waiting.indices { for frame in waiting[channel].indices { outputBuffer.set(channel, frame, waiting[channel][frame]) } }
    outputBuffer.frameLength = inputBuffer.frameLength; reset()
  }
  /// Writes up to `wanted` frames, and tells how many there were and whether the app had no more for now.
  private func draw(_ wanted: Int, most: Int, _ input: AVAudioConverterInputBlock, _ set: (Int, Int, Double) -> Void) -> (Int, Bool) {
    let step = inputFormat.sampleRate / outputFormat.sampleRate; var made = 0
    while made < wanted {
      let count = waiting[0].count, index = Int(place)
      if index + 1 < count || index < count && (ended || step == 1) {
        for channel in waiting.indices { let now = waiting[channel][index], next = index + 1 < count ? waiting[channel][index + 1] : now; set(channel, made, now + (next - now) * (place - Double(index))) }
        made += 1; place += step; continue
      }
      if ended { break }
      let used = min(index, count); for channel in waiting.indices { waiting[channel].removeFirst(used) }; place -= Double(used)
      var status = AVAudioConverterInputStatus.haveData, need = min(most, max(1, Int((Double(wanted - made) * step).rounded(.up))))
      if inputFormat.commonFormat == .otherFormat { let length = max(1, Int(inputFormat.streamDescription.pointee.mFramesPerPacket)); need = (need + length - 1) / length }
      let more = input(AVAudioPacketCount(need), &status)
      if status == .endOfStream { ended = true } else if status == .noDataNow { return (made, true) } else if let more = more as? AVAudioPCMBuffer, more.frameLength > 0 { take(more) } else if let more = more as? AVAudioCompressedBuffer, more.packetCount > 0 { take(more) } else { return (made, true) }
    }
    return (made, false)
  }
  @discardableResult open func convert(to outputBuffer: AVAudioBuffer, error outError: UnsafeMutablePointer<NSError?>?, withInputFrom inputBlock: AVAudioConverterInputBlock) -> AVAudioConverterOutputStatus {
    func bad() -> AVAudioConverterOutputStatus { outError?.pointee = NSError(domain: NSOSStatusErrorDomain, code: -50); return .error }
    if packs { guard let out = outputBuffer as? AVAudioCompressedBuffer else { return bad() }; return pack(out, inputBlock) ?? bad() }
    guard let out = outputBuffer as? AVAudioPCMBuffer else { return bad() }
    let (made, dry) = draw(Int(out.frameCapacity), most: .max, inputBlock, out.set); out.frameLength = AVAudioFrameCount(made)
    return made > 0 && !dry ? .haveData : ended && made == 0 ? .endOfStream : dry ? .inputRanDry : .haveData
  }
  private func pack(_ out: AVAudioCompressedBuffer, _ input: AVAudioConverterInputBlock) -> AVAudioConverterOutputStatus? {
    if encoder == nil { encoder = _SoundEncoder(outputFormat.streamDescription.pointee, bitRate: bitRate); if let cookie = encoder?.cookie { magicCookie = cookie } }
    guard let encoder else { return nil }
    out.byteLength = 0; out.packetCount = 0
    while true {
      while let next = ready.first {
        if out.add(next) { ready.removeFirst() } else { return out.packetCount > 0 || out.packetCapacity == 0 ? .haveData : nil }   // one packet alone is too large
      }
      if out.packetCount == out.packetCapacity { return .haveData }; if finished { return out.packetCount > 0 ? .haveData : .endOfStream }
      let (_, dry) = draw(encoder.length - rest[0].count, most: 1024, input) { channel, _, value in rest[channel].append(Float(value)) }
      if rest[0].count == encoder.length || ended && !rest[0].isEmpty { ready += encoder.encode(rest); rest = rest.map { _ in [] } } else if dry { return .inputRanDry }
      if ended, waiting[0].count <= Int(place) { ready += encoder.finish(); finished = true }
    }
  }
}

/// Reads anything that ffmpeg reads. Uncompressed sound is written as WAV, whatever the file's name says, and compressed sound when the file is closed.
open class AVAudioFile: NSObject, @unchecked Sendable {
  public let url: URL, fileFormat: AVAudioFormat, processingFormat: AVAudioFormat
  open var framePosition: AVAudioFramePosition = 0
  open private(set) var length: AVAudioFramePosition = 0
  private var data = Data()
  /// How the samples are kept in memory
  private let store: AVAudioFormat
  private var writer: (any SoundWriter)?
  /// What was written so far, for an app that reads the file that it writes. One that is compressed can only be read once it's closed.
  private var written: (length: AVAudioFramePosition, file: AVAudioFile)?
  private func reader() throws -> AVAudioFile {
    if let written, written.length == length { return written.file }
    guard over || writer is PlainSound else { throw Self.bad(-38) }  // not open for reading
    let new = try AVAudioFile(forReading: url, commonFormat: processingFormat.commonFormat, interleaved: processingFormat.isInterleaved); written = (length, new); return new
  }
  private static func bad(_ code: Int = 0x7479_703F) -> NSError { NSError(domain: "com.apple.coreaudio.avfaudio", code: code) }
  public convenience init(forReading fileURL: URL) throws { try self.init(forReading: fileURL, commonFormat: .pcmFormatFloat32, interleaved: false) }
  public init(forReading fileURL: URL, commonFormat format: AVAudioCommonFormat, interleaved: Bool) throws {
    // iOS also takes a path that was made into a URL without "file:".
    let fileURL = fileURL.scheme == nil ? URL(fileURLWithPath: fileURL.path) : fileURL
    var all = try Data(contentsOf: fileURL); let told = Self.kept(fileURL)
    // The usual kinds of WAVE are read as they are.
    if all.prefix(4) != Data("RIFF".utf8) || told.map({ $0.mFormatID != kAudioFormatLinearPCM || ![16, 32, 64].contains($0.mBitsPerChannel) }) ?? false, let (p, out) = Media.start("ffmpeg", ["-v", "error"] + Media.source(fileURL) + ["-vn", "-f", "wav", "-c:a", "pcm_f32le", "-"]) {  // MP3, AAC, AIFF and others
      all = out.readDataToEndOfFile(); p.finish()
    }
    guard all.count > 12, all.prefix(4) == Data("RIFF".utf8), all[8..<12] == Data("WAVE".utf8) else { throw Self.bad() }
    func number(_ at: Int, _ bytes: Int) -> Int { (0..<bytes).reduce(0) { $0 | Int(all[at + $1]) << (8 * $1) } }
    var at = 12, kind: AVAudioFormat?, samples: Data?
    while at + 8 <= all.count {
      let name = String(decoding: all[at..<at + 4], as: UTF8.self), size = min(number(at + 4, 4), all.count - at - 8)
      if name == "fmt ", size >= 16 {
        let code = number(at + 8, 2) == 0xFFFE && size >= 26 ? number(at + 32, 2) : number(at + 8, 2), bits = number(at + 22, 2)
        let common: AVAudioCommonFormat = switch (code, bits) { case (1, 16): .pcmFormatInt16; case (1, 32): .pcmFormatInt32; case (3, 32): .pcmFormatFloat32; case (3, 64): .pcmFormatFloat64; default: .otherFormat }
        if common != .otherFormat { kind = AVAudioFormat(plain: Double(number(at + 12, 4)), number(at + 10, 2), common, interleaved: true) }
      } else if name == "data" { samples = Data(all[at + 8..<at + 8 + size]) }
      at += 8 + size + size % 2
    }
    guard let kind, let samples, format != .otherFormat else { throw Self.bad() }; let work = AVAudioFormat(plain: kind.sampleRate, Int(kind.channelCount), format, interleaved: interleaved)
    let many = Int(kind.channelCount), layout = many > 2 ? AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | UInt32(many)) : nil
    var one = told ?? Self.packed(fileURL, kind)
    url = fileURL; fileFormat = one.mChannelsPerFrame == kind.channelCount ? AVAudioFormat(streamDescription: &one, channelLayout: layout) ?? kind : kind; store = kind; processingFormat = work; data = samples; super.init(); length = AVAudioFramePosition(samples.count / (kind.width * Int(kind.channelCount)))
  }
  /// How the samples lie in the file, for the kinds that AudioToolbox reads
  private static func kept(_ url: URL) -> AudioStreamBasicDescription? {
    var file: AudioFileID?; guard AudioFileOpenURL(url as CFURL, .readPermission, 0, &file) == noErr, let file else { return nil }; defer { AudioFileClose(file) }
    var one = AudioStreamBasicDescription(), size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
    return AudioFileGetProperty(file, kAudioFilePropertyDataFormat, &size, &one) == noErr ? one : nil
  }
  /// The same for sound that is compressed in a film's kind of file
  private static func packed(_ url: URL, _ kind: AVAudioFormat) -> AudioStreamBasicDescription {
    let (id, frames): (AudioFormatID, UInt32) = switch AVURLAsset(url: url).info?.tracks.first(where: { $0.kind == .audio })?.codec {
    case "aac": (kAudioFormatMPEG4AAC, 1024); case "alac": (kAudioFormatAppleLossless, 4096); case "mp3": (kAudioFormatMPEGLayer3, 1152); case "flac": (kAudioFormatFLAC, 0); case "opus": (kAudioFormatOpus, 960)
    default: (0, 0) }
    return id == 0 ? kind.streamDescription.pointee : .init(mSampleRate: kind.sampleRate, mFormatID: id, mFormatFlags: 0, mBytesPerPacket: 0, mFramesPerPacket: frames, mBytesPerFrame: 0, mChannelsPerFrame: kind.channelCount, mBitsPerChannel: 0, mReserved: 0)
  }
  public convenience init(forWriting fileURL: URL, settings: [String: Any]) throws { try self.init(forWriting: fileURL, settings: settings, commonFormat: .pcmFormatFloat32, interleaved: false) }
  public init(forWriting fileURL: URL, settings: [String: Any], commonFormat format: AVAudioCommonFormat, interleaved: Bool) throws {
    guard let asked = AVAudioFormat(settings: settings), format != .otherFormat else { throw Self.bad() }
    let about = asked.streamDescription.pointee, channels = Int(asked.channelCount), layout = asked.channelLayout ?? (channels > 2 ? AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | UInt32(channels)) : nil)
    guard let codec = AVAudioRecorder.codec(fileURL, settings) else { throw Self.bad(0x666D_743F) }  // 'fmt?'
    if about.mFormatID == kAudioFormatLinearPCM {
      guard let plain = try PlainSound(fileURL, about) else { throw Self.bad(0x666D_743F) }
      var kept = plain.about; writer = plain; store = AVAudioFormat(plain: asked.sampleRate, channels, plain.memory, interleaved: true); fileFormat = AVAudioFormat(streamDescription: &kept, channelLayout: layout) ?? store
    } else {
      store = AVAudioFormat(plain: asked.sampleRate, channels, .pcmFormatFloat32, interleaved: true); fileFormat = asked
      guard let press = EncodedSound(fileURL, input: ["-f", "f32le", "-ar", String(Int(asked.sampleRate)), "-ac", String(channels)], output: codec) else { throw Self.bad(0x7768_743F) }; writer = press  // 'wht?'
    }
    url = fileURL; processingFormat = AVAudioFormat(plain: asked.sampleRate, channels, format, interleaved: interleaved); super.init()
  }
  open func read(into buffer: AVAudioPCMBuffer) throws { try read(into: buffer, frameCount: buffer.frameCapacity) }
  open func read(into buffer: AVAudioPCMBuffer, frameCount frames: AVAudioFrameCount) throws {
    if writer != nil { let file = try reader(); file.framePosition = framePosition; defer { framePosition = file.framePosition }; return try file.read(into: buffer, frameCount: frames) }
    let count = min(Int(frames), Int(buffer.frameCapacity), Int(length - framePosition)), size = store.width * Int(store.channelCount)
    guard count > 0, let part = AVAudioPCMBuffer(pcmFormat: store, frameCapacity: UInt32(count)) else { buffer.frameLength = 0; if framePosition >= length, length > 0 { throw Self.bad(-39) }; return }
    data.withUnsafeBytes { part.list[0].mData!.copyMemory(from: $0.baseAddress! + Int(framePosition) * size, byteCount: count * size) }
    for channel in 0..<min(Int(buffer.format.channelCount), Int(store.channelCount)) { for frame in 0..<count { buffer.set(channel, frame, part.get(channel, frame)) } }
    buffer.frameLength = UInt32(count); framePosition += AVAudioFramePosition(count)
  }
  /// Frames from anywhere in the file, for a player.
  func unpack(_ from: Int, _ count: Int, into block: Block, at: Int) {
    if writer != nil { (try? reader())?.unpack(from, count, into: block, at: at); return }
    let format = store, frame = format.width * Int(format.channelCount), count = min(count, Int(length) - from); guard count > 0 else { return }
    data.withUnsafeBytes { all in AVFoundation.unpack({ all.baseAddress! + from * frame + $0 * format.width }, format, Int(format.channelCount), count, into: block, at: at) }
  }
  open func write(from buffer: AVAudioPCMBuffer) throws {
    guard let writer, !over, let part = AVAudioPCMBuffer(pcmFormat: store, frameCapacity: max(1, buffer.frameLength)) else { throw Self.bad() }
    for channel in 0..<Int(store.channelCount) { for frame in 0..<Int(buffer.frameLength) { part.set(channel, frame, buffer.get(min(channel, Int(buffer.format.channelCount) - 1), frame)) } }
    try writer.write(UnsafeRawBufferPointer(start: part.list[0].mData!, count: Int(buffer.frameLength) * store.width * Int(store.channelCount)))
    length += AVAudioFramePosition(buffer.frameLength); framePosition = length
  }
  open var isOpen: Bool { !over }
  private var over = false
  open func close() {
    guard !over else { return }; over = true; writer?.end()
  }
  deinit { close() }
}
