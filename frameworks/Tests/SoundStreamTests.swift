import AudioToolbox
import Foundation

/// What a stream handed out
final class Heard {
  var properties: [UInt32] = [], packets: [Data] = [], about = AudioStreamBasicDescription(), type: UInt32 = 0, count: UInt64?, bytes: UInt64?, offset: Int64 = 0
}

@main struct SoundStreamTests {
  static func file(_ name: String, _ more: [String]) throws -> Data {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("stream-\(getpid())-\(name)"); defer { try? FileManager.default.removeItem(at: url) }
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "sine=frequency=1000:sample_rate=44100:duration=2", "-ac", "2"] + more + [url.path]
    try p.run(); p.waitUntilExit(); return try Data(contentsOf: url)
  }
  static func open(_ heard: Heard) -> AudioFileStreamID {
    var stream: AudioFileStreamID?
    same(AudioFileStreamOpen(Unmanaged.passUnretained(heard).toOpaque(), { user, stream, id, _ in
      let heard = Unmanaged<Heard>.fromOpaque(user).takeUnretainedValue(); heard.properties.append(id); var size: UInt32
      switch id {
      case kAudioFileStreamProperty_DataFormat: size = 40; AudioFileStreamGetProperty(stream, id, &size, &heard.about)
      case kAudioFileStreamProperty_FileFormat: size = 4; AudioFileStreamGetProperty(stream, id, &size, &heard.type)
      case kAudioFileStreamProperty_DataOffset: size = 8; AudioFileStreamGetProperty(stream, id, &size, &heard.offset)
      case kAudioFileStreamProperty_AudioDataPacketCount: size = 8; var n: UInt64 = 0; AudioFileStreamGetProperty(stream, id, &size, &n); heard.count = n
      case kAudioFileStreamProperty_AudioDataByteCount: size = 8; var n: UInt64 = 0; AudioFileStreamGetProperty(stream, id, &size, &n); heard.bytes = n
      default: break
      }
    }, { user, bytes, count, data, descriptions in
      let heard = Unmanaged<Heard>.fromOpaque(user).takeUnretainedValue()
      for i in 0..<Int(count) {
        if let descriptions { heard.packets.append(Data(bytes: data + Int(descriptions[i].mStartOffset), count: Int(descriptions[i].mDataByteSize))) } else { let size = Int(bytes / count); heard.packets.append(Data(bytes: data + i * size, count: size)) }
      }
    }, 0, &stream), 0, "opens")
    return stream!
  }
  static func feed(_ stream: AudioFileStreamID, _ data: Data, by step: Int) {
    var at = 0; while at < data.count { let part = Data(data[at..<min(at + step, data.count)]); part.withUnsafeBytes { bytes in _ = AudioFileStreamParseBytes(stream, UInt32(bytes.count), bytes.baseAddress, []) }; at += step }
  }
  /// Decodes packets to samples and says how loud they are and how often they cross zero in a second.
  static func decoded(_ heard: Heard, cookie: Data? = nil) -> (frames: Int, loud: Double, tone: Double) {
    final class Source { var packets: [Data], at = 0, about = AudioStreamPacketDescription(), memory = UnsafeMutableRawPointer.allocate(byteCount: 65536, alignment: 16), one = UnsafeMutablePointer<AudioStreamPacketDescription>.allocate(capacity: 1); init(_ p: [Data]) { packets = p } }
    var to = AudioStreamBasicDescription(mSampleRate: heard.about.mSampleRate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
    var converter: AudioConverterRef?; same(AudioConverterNew(&heard.about, &to, &converter), 0, "a converter"); guard let converter else { return (0, 0, 0) }
    if let cookie { cookie.withUnsafeBytes { _ = AudioConverterSetProperty(converter, kAudioConverterDecompressionMagicCookie, UInt32(cookie.count), $0.baseAddress!) } }
    let source = Source(heard.packets); var samples: [Int16] = []
    while true {
      var room = [Int16](repeating: 0, count: 1000), count: UInt32 = 1000
      room.withUnsafeMutableBytes { bytes in
        var list = AudioBufferList(mNumberBuffers: 1, mBuffers: .init(mNumberChannels: 1, mDataByteSize: 2000, mData: bytes.baseAddress))
        _ = AudioConverterFillComplexBuffer(converter, { _, count, list, descriptions, user in
          let source = Unmanaged<Source>.fromOpaque(user!).takeUnretainedValue(); guard source.at < source.packets.count else { count.pointee = 0; return 0 }
          let packet = source.packets[source.at]; source.at += 1; packet.copyBytes(to: source.memory.assumingMemoryBound(to: UInt8.self), count: packet.count)
          list.pointee.mBuffers.mData = source.memory; list.pointee.mBuffers.mDataByteSize = UInt32(packet.count); source.one.pointee = .init(mStartOffset: 0, mVariableFramesInPacket: 0, mDataByteSize: UInt32(packet.count)); descriptions?.pointee = source.one; count.pointee = 1; return 0
        }, Unmanaged.passUnretained(source).toOpaque(), &count, &list, nil)
      }
      if count == 0 { break }; samples += room[0..<Int(count)]
    }
    AudioConverterDispose(converter); let middle = samples.count > 60000 ? Array(samples[10000..<54100]) : samples
    let loud = middle.isEmpty ? 0 : (middle.reduce(0.0) { $0 + pow(Double($1) / 32768, 2) } / Double(middle.count)).squareRoot(), rises = zip(middle, middle.dropFirst()).filter { $0 < 0 && $1 >= 0 }.count
    return (samples.count, loud, Double(rises))
  }

  static func main() throws {
    let ear = Ear()
    // WAVE: packets of one size
    let wave = try file("a.wav", []), plain = Heard(), one = open(plain); feed(one, wave, by: 701)
    same(plain.type, kAudioFileWAVEType, "WAVE"); same(plain.about.mSampleRate, 44100, "rate"); same(plain.count, 88200, "packets it says it has"); same(plain.packets.count, 88200, "packets that came"); same(plain.properties.last, kAudioFileStreamProperty_ReadyToProducePackets, "ready last")
    same(plain.packets.reduce(Data(), +).prefix(4000), Data(wave[Int(plain.offset)...]).prefix(4000), "the same bytes")
    var at: Int64 = 0, flags: AudioFileStreamSeekFlags = []; same(AudioFileStreamSeek(one, 1000, &at, &flags), 0, "seeks"); same(at, 4000, "where"); check(!flags.contains(.offsetIsEstimated), "exactly"); AudioFileStreamClose(one)

    // MP3 with a frame that says how many follow
    let mp3 = try file("a.mp3", ["-b:a", "128k"]), radio = Heard(), two = open(radio); feed(two, mp3, by: 333)
    same(radio.type, kAudioFileMP3Type, "MP3"); same(radio.about.mFormatID, kAudioFormatMPEGLayer3, "its format"); same(radio.about.mFramesPerPacket, 1152, "frames"); same(UInt64(radio.packets.count), radio.count, "as many as it says")
    var rate: UInt32 = 0, size: UInt32 = 4; same(AudioFileStreamGetProperty(two, kAudioFileStreamProperty_BitRate, &size, &rate), 0, "bit rate"); check(abs(Int(rate) - 128000) < 2000, "\(rate) bits a second")
    same(AudioFileStreamSeek(two, 10, &at, &flags), 0, "seeks back"); same(at, Int64(radio.packets[0..<10].reduce(0) { $0 + $1.count }), "to a frame it knows")
    let before = radio.packets; radio.packets = []; feed(two, Data(mp3[(Int(radio.offset) + Int(at))...]), by: 4096); same(radio.packets.first, before[10], "goes on there"); AudioFileStreamClose(two)
    radio.packets = before; let tone = decoded(radio); same(tone.frames, before.count * 1152, "all frames"); check(abs(tone.tone - 1000) <= 2, "\(tone.tone) Hz"); check(tone.loud > 0.05, "loud \(tone.loud)")

    // In the middle of a broadcast: no beginning, and a hole
    let late = Heard(), three = open(late); feed(three, Data(mp3[5003..<9000]) + Data(mp3[9777...]), by: 512); check(late.packets.count > 50, "\(late.packets.count) packets after a hole"); check(late.packets.allSatisfy { $0[0] == 0xFF }, "each begins with its header"); AudioFileStreamClose(three)

    // AAC in ADTS, and noise
    let adts = try file("a.aac", ["-b:a", "96k"]), aac = Heard(), four = open(aac); feed(four, adts, by: 1000); same(aac.type, kAudioFileAAC_ADTSType, "ADTS"); same(aac.about.mFormatID, kAudioFormatMPEG4AAC, "AAC"); let low = decoded(aac); check(abs(low.tone - 1000) <= 2, "\(low.tone) Hz in AAC"); AudioFileStreamClose(four)
    // The same without the headers, as films keep it: the settings come from the format or from a cookie
    let bare = Heard(); bare.about = aac.about; bare.packets = aac.packets.map { Data($0.dropFirst($0[1] & 1 == 1 ? 7 : 9)) }; let film = decoded(bare); check(abs(film.tone - 1000) <= 2, "\(film.tone) Hz without headers")
    let told = decoded(bare, cookie: Data([0x12, 0x10])); check(abs(told.tone - 1000) <= 2, "\(told.tone) Hz with a cookie")
    // MPEG-4, whose table says where the packets are. It has to come first in a stream.
    for (name, more, id, frames) in [("AAC", ["-c:a", "aac"], kAudioFormatMPEG4AAC, UInt32(1024)), ("Apple Lossless", ["-c:a", "alac"], kAudioFormatAppleLossless, 4096)] {
      let m4a = try file("a.m4a", more + ["-movflags", "+faststart"]), song = Heard(), film = open(song); feed(film, m4a, by: 3001); var cookie = Data(count: 200), size: UInt32 = 200
      same(song.type, kAudioFileM4AType, "M4A"); same(song.about.mFormatID, id, name); same(song.about.mSampleRate, 44100, "rate"); same(song.about.mChannelsPerFrame, 2, "channels"); same(song.about.mFramesPerPacket, frames, "frames"); same(song.properties.last, kAudioFileStreamProperty_ReadyToProducePackets, "ready last")
      same(UInt64(song.packets.count), song.count, "as many as it says"); same(UInt64(song.packets.reduce(0) { $0 + $1.count }), song.bytes, "and as long")
      same(cookie.withUnsafeMutableBytes { AudioFileStreamGetProperty(film, kAudioFileStreamProperty_MagicCookieData, &size, $0.baseAddress!) }, 0, "its cookie"); cookie = Data(cookie.prefix(Int(size)))
      let sound = decoded(song, cookie: cookie); check(abs(sound.tone - 1000) <= 2, "\(sound.tone) Hz in \(name)"); check(sound.loud > 0.05, "loud \(sound.loud)")
      let before = song.packets; song.packets = []; same(AudioFileStreamSeek(film, 15, &at, &flags), 0, "seeks"); check(!flags.contains(.offsetIsEstimated), "exactly")
      let rest = Data(m4a[(Int(song.offset) + Int(at))...]); rest.withUnsafeBytes { _ = AudioFileStreamParseBytes(film, UInt32(rest.count), $0.baseAddress, .discontinuity) }; same(song.packets.count, before.count - 15, "the rest"); same(song.packets.first, before[15], "from there on"); AudioFileStreamClose(film)
      let url = FileManager.default.temporaryDirectory.appendingPathComponent("whole-\(getpid()).m4a"); try m4a.write(to: url); defer { try? FileManager.default.removeItem(at: url) }
      var whole: AudioFileID?; same(AudioFileOpenURL(url as NSURL, .readPermission, 0, &whole), 0, "as a file"); if let whole { var n: UInt64 = 0; size = 8; same(AudioFileGetProperty(whole, kAudioFilePropertyAudioDataPacketCount, &size, &n), 0, "count"); same(n, UInt64(before.count), "the same packets"); AudioFileClose(whole) }
      // Cut anywhere, neither crashes.
      for end in stride(from: 9, to: min(m4a.count, 3000), by: 37) { let cut = Heard(), s = open(cut); feed(s, Data(m4a[..<end]), by: 500); AudioFileStreamClose(s); var broken = m4a; broken[end] ^= 0x55; let odd = Heard(), t = open(odd); feed(t, broken, by: 60000); AudioFileStreamClose(t) }
    }
    let last = try file("b.m4a", ["-c:a", "aac"]), late2 = open(Heard()); same(last.withUnsafeBytes { AudioFileStreamParseBytes(late2, UInt32(last.count), $0.baseAddress, []) }, kAudioFileStreamError_NotOptimized, "the table after the sound")
    let noise = Heard(), five = open(noise); feed(five, Data((0..<200_000).map { UInt8($0 % 251) }), by: 5000); same(AudioFileStreamParseBytes(five, 0, nil, []), kAudioFileStreamError_UnsupportedFileType, "not a sound"); AudioFileStreamClose(five)
    // The packets of the MP3 file, as an audio queue plays them
    final class Ended: @unchecked Sendable { let lock = NSLock(); var buffers = 0 }
    let ended = Ended(); var queue: AudioQueueRef?; same(AudioQueueNewOutput(&radio.about, { user, _, _ in let e = Unmanaged<Ended>.fromOpaque(user!).takeUnretainedValue(); e.lock.withLock { e.buffers += 1 } }, Unmanaged.passUnretained(ended).toOpaque(), nil, nil, 0, &queue), 0, "a queue")
    for start in stride(from: 0, to: 40, by: 10) {
      var buffer: AudioQueueBufferRef?; AudioQueueAllocateBuffer(queue!, 16384, &buffer); var at = 0, table: [AudioStreamPacketDescription] = []
      for packet in before[start..<start + 10] { packet.copyBytes(to: buffer!.pointee.mAudioData.assumingMemoryBound(to: UInt8.self) + at, count: packet.count); table.append(.init(mStartOffset: Int64(at), mVariableFramesInPacket: 0, mDataByteSize: UInt32(packet.count))); at += packet.count }
      buffer!.pointee.mAudioDataByteSize = UInt32(at); same(AudioQueueEnqueueBuffer(queue!, buffer!, 10, table), 0, "a buffer of packets")
    }
    let started = Ear.now; AudioQueueStart(queue!, nil); for _ in 0..<300 where ended.lock.withLock({ ended.buffers }) < 4 { usleep(10_000) }
    same(ended.lock.withLock { ended.buffers }, 4, "all buffers played"); AudioQueueStop(queue!, true); usleep(50_000)
    let heard = ear.heard(started, Ear.now), tones = [250.0, 440, 500, 1000, 2000].map { ($0, heard.tone($0, from: 0.2, to: 0.8)) }.sorted { $0.1 > $1.1 }
    check(heard.seconds > 0.8 && tones[0].0 == 1000 && tones[0].1 > 0.08, "\(heard.seconds) s heard, loudest \(tones[0])"); print("loudest", tones[0]); AudioQueueDispose(queue!, true)
    finish("Sound streams")
  }
}
