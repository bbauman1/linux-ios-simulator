import AudioToolbox
import Foundation
import Glibc

/// Writes sound into a file as it comes, so that a long take needs no more memory than a short one.
protocol SoundWriter: AnyObject {
  /// Interleaved samples, as they lie in memory
  func write(_ samples: UnsafeRawBufferPointer) throws
  /// Waits until the file is complete, and says whether it is.
  @discardableResult func end() -> Bool
}

/// ffmpeg writes the file from the samples that it's given.
final class EncodedSound: SoundWriter, @unchecked Sendable {
  private let process = Process()
  private var pipe: Int32 = -1, broken = false
  /// `input` tells how the samples lie in memory, `output` what to make of them.
  init?(_ url: URL, input: [String], output: [String]) {
    guard let tool = Media.tool("ffmpeg"), FileManager.default.createFile(atPath: url.path, contents: nil) else { return nil }
    // A socket instead of a pipe: writing to one that ffmpeg closed gives an error, not a signal that ends the app.
    var ends: [Int32] = [0, 0]
    guard socketpair(AF_UNIX, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0, &ends) == 0 else { return nil }
    defer { close(ends[1]) }
    process.executableURL = URL(fileURLWithPath: tool); process.arguments = ["-v", "error"] + input + ["-i", "pipe:0"] + output + ["-y", "file:" + url.path]
    process.standardInput = FileHandle(fileDescriptor: ends[1], closeOnDealloc: false); process.standardOutput = FileHandle.nullDevice; process.standardError = FileHandle.standardError
    do { try process.run() } catch { close(ends[0]); return nil }
    pipe = ends[0]
  }
  func write(_ samples: UnsafeRawBufferPointer) throws {
    var at = 0
    while at < samples.count, !broken { let n = send(pipe, samples.baseAddress! + at, samples.count - at, Int32(MSG_NOSIGNAL)); if n > 0 { at += n } else if errno != EINTR { broken = true } }
    if broken { throw NSError(domain: NSPOSIXErrorDomain, code: Int(EPIPE)) }
  }
  func end() -> Bool {
    guard pipe >= 0 else { return !broken && process.terminationStatus == 0 }
    close(pipe); pipe = -1; process.finish(); return !broken && process.terminationStatus == 0
  }
  deinit { end() }
}

/// Samples that aren't compressed, in a WAVE, AIFF or CAF file. The file can be read after each write.
final class PlainSound: SoundWriter {
  enum Kind { case wave, aiff, caf
    init(_ url: URL) { switch url.pathExtension.lowercased() { case "wav", "wave": self = .wave; case "aif", "aiff", "aifc": self = .aiff; default: self = .caf } }
  }
  /// How the samples lie in the file, and in the memory that `write` gets.
  let about: AudioStreamBasicDescription, memory: AVAudioCommonFormat
  private let kind: Kind, file: FileHandle, big: Bool, float: Bool, bits: Int, head: Int
  private var size = 0

  /// `asked` is how the app wants its samples.
  init?(_ url: URL, _ asked: AudioStreamBasicDescription) throws {
    kind = Kind(url); bits = Int(asked.mBitsPerChannel); float = asked.mFormatFlags & kAudioFormatFlagIsFloat != 0
    guard float ? bits == 32 || bits == 64 : [8, 16, 24, 32].contains(bits) else { return nil }
    memory = float ? bits == 64 ? .pcmFormatFloat64 : .pcmFormatFloat32 : bits <= 16 ? .pcmFormatInt16 : .pcmFormatInt32
    switch kind { case .wave: big = false; case .aiff: big = true; case .caf: big = asked.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 }
    let frame = UInt32(bits / 8) * asked.mChannelsPerFrame
    about = .init(mSampleRate: asked.mSampleRate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: (float ? kAudioFormatFlagIsFloat : bits == 8 && kind == .wave ? 0 : kAudioFormatFlagIsSignedInteger) | kAudioFormatFlagIsPacked | (big ? kAudioFormatFlagIsBigEndian : 0),
                  mBytesPerPacket: frame, mFramesPerPacket: 1, mBytesPerFrame: frame, mChannelsPerFrame: asked.mChannelsPerFrame, mBitsPerChannel: UInt32(bits), mReserved: 0)
    let start = Self.header(kind, about, 0); head = start.count
    try start.write(to: url); file = try FileHandle(forUpdating: url); try file.seekToEnd()
  }
  func write(_ samples: UnsafeRawBufferPointer) throws {
    var data: Data; let wide = memory == .pcmFormatInt16 ? 2 : 4
    if bits == wide * 8 || bits == 64 { data = Data(samples) } else {
      // The upper bytes of each number
      let keep = bits / 8; data = Data(count: samples.count / wide * keep)
      data.withUnsafeMutableBytes { (out: UnsafeMutableRawBufferPointer) in for i in 0..<samples.count / wide { for j in 0..<keep { out[i * keep + j] = samples[i * wide + wide - keep + j] } } }
    }
    if bits == 8, kind == .wave { data.withUnsafeMutableBytes { (all: UnsafeMutableRawBufferPointer) in for i in all.indices { all[i] ^= 0x80 } } }
    let step = bits / 8
    if big, step > 1 { data.withUnsafeMutableBytes { (all: UnsafeMutableRawBufferPointer) in for at in stride(from: 0, to: all.count, by: step) { for j in 0..<step / 2 { all.swapAt(at + j, at + step - 1 - j) } } } }
    try file.write(contentsOf: data); size += data.count
    // The sizes at the front
    try file.seek(toOffset: 0); try file.write(contentsOf: Self.header(kind, about, size)); try file.seek(toOffset: UInt64(head + size))
  }
  func end() -> Bool {
    // Parts of a RIFF or AIFF file have even lengths.
    if kind != .caf, size % 2 == 1 { try? file.write(contentsOf: Data([0])) }
    return (try? file.close()) != nil
  }

  private static func header(_ kind: Kind, _ about: AudioStreamBasicDescription, _ size: Int) -> Data {
    var all = Data(); let big = kind != .wave, float = about.mFormatFlags & kAudioFormatFlagIsFloat != 0, channels = Int(about.mChannelsPerFrame), bits = Int(about.mBitsPerChannel), frame = Int(about.mBytesPerFrame), even = size + size % 2
    func put(_ text: String) { all += Data(text.utf8) }
    func put(_ value: Int, _ bytes: Int) { for i in 0..<bytes { all.append(UInt8(truncatingIfNeeded: value >> (8 * (big ? bytes - 1 - i : i)))) } }
    switch kind {
    case .wave:
      put("RIFF"); put(36 + even, 4); put("WAVEfmt "); put(16, 4); put(float ? 3 : 1, 2); put(channels, 2); put(Int(about.mSampleRate), 4); put(Int(about.mSampleRate) * frame, 4); put(frame, 2); put(bits, 2)
      put("data"); put(size, 4)
    case .aiff:
      // Only the newer AIFF-C knows floating point.
      let common = float ? 24 : 18, version = float ? 12 : 0
      put("FORM"); put(4 + version + 8 + common + 16 + even, 4); put(float ? "AIFC" : "AIFF"); if float { put("FVER"); put(4, 4); put(0xA280_5140, 4) }
      put("COMM"); put(common, 4); put(channels, 2); put(size / frame, 4); put(bits, 2)
      // The rate as a number of 80 bits
      let power = Int(log2(about.mSampleRate)); put(16383 + power, 2); put(Int(bitPattern: UInt(about.mSampleRate * exp2(Double(63 - power)))), 8)
      if float { put(bits == 64 ? "fl64" : "fl32"); put(0, 2) }  // and an empty name
      put("SSND"); put(8 + size, 4); put(0, 8)
    case .caf:
      put("caff"); put(1, 2); put(0, 2); put("desc"); put(32, 8); put(Int(bitPattern: UInt(about.mSampleRate.bitPattern)), 8); put("lpcm")
      put((float ? 1 : 0) | (about.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 ? 0 : 2), 4); put(frame, 4); put(1, 4); put(channels, 4); put(bits, 4)
      put("data"); put(4 + size, 8); put(0, 4)
    }
    return all
  }
}
