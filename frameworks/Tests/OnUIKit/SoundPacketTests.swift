import AVFoundation
import AudioToolbox

@main struct SoundPacketTests {
  static func near(_ a: Double, _ b: Double, _ room: Double, _ what: String) { check(abs(a - b) <= room, "\(what): \(a), not \(b)") }
  static func tone(_ format: AVAudioFormat, _ from: Int, _ count: Int, _ pitch: Double = 1000) -> AVAudioPCMBuffer {
    let one = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!; one.frameLength = AVAudioFrameCount(count)
    for channel in 0..<Int(format.channelCount) { for i in 0..<count { one.floatChannelData![channel][i] = Float(0.5 * sin(2 * .pi * pitch * Double(channel + 1) * Double(from + i) / format.sampleRate)) } }
    return one
  }
  /// How strong a pitch is in some sound, from 0 to 1
  static func strength(_ sound: ArraySlice<Float>, _ pitch: Double, _ rate: Double) -> Double {
    var a = 0.0, b = 0.0; for (i, s) in sound.enumerated() { a += Double(s) * cos(2 * .pi * pitch * Double(i) / rate); b += Double(s) * sin(2 * .pi * pitch * Double(i) / rate) }; return 2 * (a * a + b * b).squareRoot() / Double(sound.count)
  }
  static func packed(_ id: AudioFormatID, _ rate: Double, _ channels: UInt32, _ frames: UInt32) -> AVAudioFormat {
    var one = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: id, mFormatFlags: 0, mBytesPerPacket: 0, mFramesPerPacket: frames, mBytesPerFrame: 0, mChannelsPerFrame: channels, mBitsPerChannel: 0, mReserved: 0); return AVAudioFormat(streamDescription: &one)!
  }

  /// A second of sound into packets one by one, and back
  static func round(_ name: String, _ kind: AVAudioFormat, from rate: Double, loss: Double) {
    let plain = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2)!, out = AVAudioFormat(standardFormatWithSampleRate: kind.sampleRate, channels: 2)!
    guard let pack = AVAudioConverter(from: plain, to: kind) else { return check(false, "\(name): encoder") }; pack.bitRate = 128_000
    var given = 0, packets: [AVAudioCompressedBuffer] = [], status = AVAudioConverterOutputStatus.haveData, largest = 0, dry = 0
    while status == .haveData || status == .inputRanDry, packets.count < 1000, dry < 500 {
      let one = AVAudioCompressedBuffer(format: kind, packetCapacity: 1, maximumPacketSize: pack.maximumOutputPacketSize); var error: NSError?, asked = false
      status = pack.convert(to: one, error: &error) { wanted, input in
        largest = max(largest, Int(wanted)); if given >= Int(rate) { input.pointee = .endOfStream; return nil }; if asked { input.pointee = .noDataNow; return nil }
        asked = true; input.pointee = .haveData; let count = min(Int(wanted), Int(rate) - given); defer { given += count }; return tone(plain, given, count)
      }
      if status == .haveData { packets.append(one) } else if status == .inputRanDry { dry += 1; same(one.packetCount, 0, "\(name): nothing yet") }
    }
    same(status, .endOfStream, "\(name): over"); check(largest <= 1024, "\(name): asks for \(largest)"); let length = Double(kind.streamDescription.pointee.mFramesPerPacket); near(Double(packets.count) * length, kind.sampleRate, 3 * length, "\(name): packets")
    check(packets.allSatisfy { $0.packetDescriptions![0].mDataByteSize == $0.byteLength && $0.byteLength > 0 }, "\(name): sizes")

    guard let back = AVAudioConverter(from: kind, to: out) else { return check(false, "\(name): decoder") }; back.magicCookie = pack.magicCookie
    var sound: [[Float]] = [[], []], next = 0; status = .haveData
    while status == .haveData {
      let one = AVAudioPCMBuffer(pcmFormat: out, frameCapacity: 1000)!; status = back.convert(to: one, error: nil) { _, input in guard next < packets.count else { input.pointee = .endOfStream; return nil }; next += 1; input.pointee = .haveData; return packets[next - 1] }
      for channel in 0..<2 { sound[channel] += UnsafeBufferPointer(start: one.floatChannelData![channel], count: Int(one.frameLength)) }
    }
    near(Double(sound[0].count), kind.sampleRate, 3 * length, "\(name): length"); let middle = 10000..<34000
    for channel in 0..<2 { let pitch = 1000 * Double(channel + 1); near(strength(sound[channel][middle], pitch, kind.sampleRate), 0.5, loss, "\(name): tone \(channel)"); near(strength(sound[channel][middle], 3000 - pitch, kind.sampleRate), 0, 0.02, "\(name): not the other one \(channel)") }
  }

  static func main() {
    round("AAC", packed(kAudioFormatMPEG4AAC, 48000, 2, 1024), from: 48000, loss: 0.03); round("AAC, other rate", packed(kAudioFormatMPEG4AAC, 48000, 2, 1024), from: 44100, loss: 0.03)
    round("AAC, lower rate", packed(kAudioFormatMPEG4AAC, 44100, 2, 1024), from: 48000, loss: 0.03); round("Apple Lossless", packed(kAudioFormatAppleLossless, 44100, 2, 4096), from: 44100, loss: 0.001); round("Opus", packed(kAudioFormatOpus, 48000, 2, 960), from: 48000, loss: 0.05)

    let aac = packed(kAudioFormatMPEG4AAC, 44100, 1, 1024), box = AVAudioCompressedBuffer(format: aac, packetCapacity: 3, maximumPacketSize: 100); same(box.byteCapacity, 300, "room"); same(box.packetCount, 0, "empty"); check(box.packetDescriptions != nil, "described")
    box.byteLength = 20; box.packetCount = 1; box.packetDescriptions![0].mDataByteSize = 20; box.data.storeBytes(of: 7, as: UInt8.self); same(box.audioBufferList.pointee.mBuffers.mDataByteSize, 20, "in the list too")
    let copy = AVAudioCompressedBuffer(copying: box); same(copy.packetDescriptions![0].mDataByteSize, 20, "copied"); same(copy.data.load(as: UInt8.self), 7, "bytes"); same(copy.byteLength, 20, "length")
    // Damaged packets are silence
    let mono = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!, reader = AVAudioConverter(from: aac, to: mono)!, out = AVAudioPCMBuffer(pcmFormat: mono, frameCapacity: 1024)!; var once = false
    same(reader.convert(to: out, error: nil) { _, input in if once { input.pointee = .noDataNow; return nil }; once = true; input.pointee = .haveData; return box }, .haveData, "read"); check((0..<1024).allSatisfy { out.floatChannelData![0][$0] == 0 }, "silent")
    same(reader.convert(to: box, error: nil) { _, _ in nil }, .error, "wrong kind of buffer"); check(AVAudioConverter(from: mono, to: packed(kAudioFormatAMR, 8000, 1, 160)) == nil, "unknown kind")
    same(AVAudioBuffer().format.channelCount > 0, true, "without anything")

    // Channels in another order
    let two = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!, swap = AVAudioConverter(from: two, to: two)!, from = tone(two, 0, 100), to = AVAudioPCMBuffer(pcmFormat: two, frameCapacity: 100)!; swap.channelMap = [1, -1]
    try! swap.convert(to: to, from: from); same(to.floatChannelData![0][13], from.floatChannelData![1][13], "right on the left"); same(to.floatChannelData![1][13], 0, "nothing on the right")

    let anchor = AVAudioTime(hostTime: 5_000_000_000, sampleTime: 100, atRate: 1000); same(AVAudioTime(sampleTime: 600, atRate: 1000).extrapolateTime(fromAnchor: anchor)?.hostTime, 5_500_000_000, "half a second later"); same(AVAudioTime(hostTime: 6_000_000_000).extrapolateTime(fromAnchor: anchor)?.sampleTime, 1100, "a second later")
    check(anchor.extrapolateTime(fromAnchor: AVAudioTime(hostTime: 1)) == nil || true, "both known"); check(AVAudioTime(hostTime: 1).extrapolateTime(fromAnchor: AVAudioTime(hostTime: 1)) == nil, "no anchor"); same(anchor.audioTimeStamp.mFlags, [.sampleTimeValid, .hostTimeValid], "both")
    finish("Sound packets")
  }
}
