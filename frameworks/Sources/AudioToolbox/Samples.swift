import CoreAudioTypes
import Foundation

/// Reads and writes samples of uncompressed sound, and of µ-law and A-law, as numbers from -1 to 1.
struct SampleFormat: Equatable {
  enum Kind: Equatable { case signed, unsigned, float, ulaw, alaw }
  let kind: Kind, bytes: Int, bits: Int, bigEndian: Bool, high: Bool
  init?(_ about: AudioStreamBasicDescription) {
    let channels = Int(max(about.mChannelsPerFrame, 1)), flags = about.mFormatFlags
    switch about.mFormatID {
    case kAudioFormatULaw: (kind, bytes, bits, bigEndian, high) = (.ulaw, 1, 8, false, false)
    case kAudioFormatALaw: (kind, bytes, bits, bigEndian, high) = (.alaw, 1, 8, false, false)
    case kAudioFormatLinearPCM:
      bits = Int(about.mBitsPerChannel); bigEndian = flags & kAudioFormatFlagIsBigEndian != 0; high = flags & kAudioFormatFlagIsAlignedHigh != 0
      let frame = Int(about.mBytesPerFrame)
      bytes = frame == 0 ? (bits + 7) / 8 : flags & kAudioFormatFlagIsNonInterleaved != 0 ? frame : frame / channels
      if flags & kAudioFormatFlagIsFloat != 0 { kind = .float; guard bytes == 4 || bytes == 8 else { return nil } } else { kind = flags & kAudioFormatFlagIsSignedInteger != 0 ? .signed : .unsigned; guard (1...4).contains(bytes), bits > 0 else { return nil } }
    default: return nil
    }
  }
  @inline(__always) private func word(_ at: UnsafeRawPointer) -> UInt64 {
    var value: UInt64 = 0
    for i in 0..<bytes { value |= UInt64(at.load(fromByteOffset: i, as: UInt8.self)) << UInt64(8 * (bigEndian ? bytes - 1 - i : i)) }
    return value
  }
  @inline(__always) func read(_ at: UnsafeRawPointer) -> Double {
    switch kind {
    case .float: return bytes == 4 ? Double(Float(bitPattern: UInt32(truncatingIfNeeded: word(at)))) : Double(bitPattern: word(at))
    case .ulaw: return Double(Self.fromUlaw(at.load(as: UInt8.self))) / 32768
    case .alaw: return Double(Self.fromAlaw(at.load(as: UInt8.self))) / 32768
    case .signed, .unsigned:
      let used = min(bits, bytes * 8), shift = high ? UInt64(bytes * 8 - used) : 0, half = Double(UInt64(1) << UInt64(used - 1))
      let value = word(at) >> shift & (used == 64 ? .max : (1 << UInt64(used)) - 1)
      if kind == .unsigned { return (Double(value) - half) / half }
      return Double(Int64(bitPattern: value << UInt64(64 - used)) >> Int64(64 - used)) / half
    }
  }
  @inline(__always) func write(_ sample: Double, _ at: UnsafeMutableRawPointer) {
    var value: UInt64
    switch kind {
    case .float: value = bytes == 4 ? UInt64(Float(sample).bitPattern) : sample.bitPattern
    case .ulaw: at.storeBytes(of: Self.toUlaw(Self.whole(sample, 32768)), as: UInt8.self); return
    case .alaw: at.storeBytes(of: Self.toAlaw(Self.whole(sample, 32768)), as: UInt8.self); return
    case .signed, .unsigned:
      let used = min(bits, bytes * 8), half = Double(UInt64(1) << UInt64(used - 1))
      let whole = Self.whole(sample, half) + (kind == .unsigned ? Int(half) : 0)
      value = UInt64(bitPattern: Int64(whole)) & ((1 << UInt64(used)) - 1)
      if kind == .signed, !high, whole < 0 { value = UInt64(bitPattern: Int64(whole)) }
      if high { value <<= UInt64(bytes * 8 - used) }
    }
    for i in 0..<bytes { at.storeBytes(of: UInt8(truncatingIfNeeded: value >> UInt64(8 * (bigEndian ? bytes - 1 - i : i))), toByteOffset: i, as: UInt8.self) }
  }
  @inline(__always) private static func whole(_ sample: Double, _ half: Double) -> Int { sample.isNaN ? 0 : Int(min(max((sample * half).rounded(), -half), half - 1)) }

  // ITU-T G.711
  static func fromUlaw(_ code: UInt8) -> Int { let code = ~code, size = (Int(code & 15) << 3 + 0x84) << Int(code >> 4 & 7) - 0x84; return code & 0x80 != 0 ? -size : size }
  static func toUlaw(_ sample: Int) -> UInt8 {
    let size = min(abs(sample), 32635) + 0x84, exponent = max(0, Int.bitWidth - size.leadingZeroBitCount - 8)
    return ~(UInt8(sample < 0 ? 0x80 : 0) | UInt8(exponent << 4) | UInt8(size >> (exponent + 3) & 15))
  }
  static func fromAlaw(_ code: UInt8) -> Int {
    let code = code ^ 0x55, exponent = Int(code >> 4 & 7), low = Int(code & 15) << 4 + 8, size = exponent == 0 ? low : (low + 0x100) << (exponent - 1)
    return code & 0x80 != 0 ? size : -size
  }
  static func toAlaw(_ sample: Int) -> UInt8 {
    let size = min(sample < 0 ? -sample - 1 : sample, 32767), exponent = max(0, Int.bitWidth - size.leadingZeroBitCount - 8)
    return (UInt8(sample >= 0 ? 0x80 : 0) | UInt8(exponent << 4) | UInt8(size >> (exponent == 0 ? 4 : exponent + 3) & 15)) ^ 0x55
  }
}

/// Where the samples of each channel are, in one buffer for all or one for each.
struct Channels {
  let format: SampleFormat; var starts: [UnsafeMutableRawPointer], step: Int, frames: Int
  init?(_ about: AudioStreamBasicDescription, _ list: UnsafeMutableAudioBufferListPointer) {
    guard let format = SampleFormat(about) else { return nil }
    self.format = format; starts = []; step = 0; frames = .max
    for buffer in list {
      guard let data = buffer.mData else { return nil }
      let many = Int(max(buffer.mNumberChannels, 1)); step = many * format.bytes; frames = min(frames, Int(buffer.mDataByteSize) / step)
      for channel in 0..<many { starts.append(data + channel * format.bytes) }
    }
    if starts.isEmpty { return nil }
  }
  @inline(__always) func read(_ channel: Int, _ frame: Int) -> Double { format.read(starts[channel] + frame * step) }
  @inline(__always) func write(_ value: Double, _ channel: Int, _ frame: Int) { format.write(value, starts[channel] + frame * step) }
}

func code(_ text: String) -> UInt32 { text.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
/// Copies a property's value out, as Apple's C functions do.
func give<T>(_ value: T, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer, _ tooSmall: OSStatus) -> OSStatus {
  guard Int(size.pointee) >= MemoryLayout<T>.size else { return tooSmall }
  out.initializeMemory(as: T.self, repeating: value, count: 1); size.pointee = UInt32(MemoryLayout<T>.size); return noErr
}
func give(_ data: Data, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer, _ tooSmall: OSStatus) -> OSStatus {
  guard Int(size.pointee) >= data.count else { return tooSmall }
  data.withUnsafeBytes { if let from = $0.baseAddress { out.copyMemory(from: from, byteCount: data.count) } }; size.pointee = UInt32(data.count); return noErr
}
extension AudioStreamBasicDescription {
  /// Bytes for one frame of every channel, also when each channel has a buffer of its own
  var wholeFrame: Int { mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0 && mFormatID == kAudioFormatLinearPCM ? Int(mBytesPerFrame * mChannelsPerFrame) : Int(mBytesPerFrame) }
  var separate: Bool { mFormatID == kAudioFormatLinearPCM && mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0 }
}
