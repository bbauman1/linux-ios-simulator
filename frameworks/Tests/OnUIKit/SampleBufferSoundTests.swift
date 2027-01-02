import AVFoundation
import AudioToolbox

/// Sound that an app hands over in sample buffers, with a clock of its own.
@main struct SampleBufferSoundTests {
  static func pcm(_ hertz: Double, _ start: Double, _ seconds: Double, rate: Double = 44100, channels: UInt32 = 1) throws -> CMSampleBuffer {
    var about = AudioStreamBasicDescription(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2 * channels, mFramesPerPacket: 1, mBytesPerFrame: 2 * channels, mChannelsPerFrame: channels, mBitsPerChannel: 16, mReserved: 0)
    var format: CMFormatDescription?; same(CMAudioFormatDescriptionCreate(allocator: nil, asbd: &about, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &format), 0, "format")
    let count = Int(seconds * rate), first = Int(start * rate); var data = Data()
    for i in 0..<count { let v = Int16(16384 * sin(2 * .pi * hertz * Double(first + i) / rate)); for _ in 0..<channels { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } } }
    var out: CMSampleBuffer?; same(CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: CMBlockBuffer(copying: data), formatDescription: format!, sampleCount: count, presentationTimeStamp: CMTime(seconds: start, preferredTimescale: 1_000_000), packetDescriptions: nil, sampleBufferOut: &out), 0, "buffer"); return out!
  }
  final class Count: @unchecked Sendable { let lock = NSLock(); private var n: [Double] = []; func add(_ x: Double) { lock.withLock { n.append(x) } }; var all: [Double] { lock.withLock { n } } }

  static func main() async throws {
    let ear = Ear(), sound = AVSampleBufferAudioRenderer(), clock = AVSampleBufferRenderSynchronizer()
    same(sound.volume, 1, "loud"); same(sound.isMuted, false, "not muted"); same(sound.status, .unknown, "status"); same(clock.rate, 0, "stands still"); same(clock.delaysRateChangeUntilHasSufficientMediaData, true, "waits")
    clock.addRenderer(sound); same(clock.renderers.count, 1, "one renderer"); same(sound.timebase == clock.timebase, true, "one clock")

    // Nothing to play yet, so the clock waits. The app gives a tenth of a second at a time: one second of each tone.
    let ticks = Count(), marks = Count(), asked = Count(), told = Count()
    let posted = NotificationCenter.default.addObserver(forName: AVSampleBufferRenderSynchronizer.rateDidChangeNotification, object: clock, queue: nil) { _ in told.add(1) }
    let watching = clock.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 4), queue: .global()) { ticks.add($0.seconds) }
    let mark = clock.addBoundaryTimeObserver(forTimes: [NSValue(time: CMTime(value: 1, timescale: 2))], queue: .global()) { marks.add(1) }
    clock.setRate(1, time: .zero); usleep(200_000); same(clock.currentTime(), .zero, "waits for sound"); same(clock.rate, 1, "the rate asked for"); same(told.all.count, 1, "told")
    let started = Ear.now
    sound.requestMediaDataWhenReady(on: DispatchQueue(label: "feed")) {
      while sound.isReadyForMoreMediaData { let n = asked.all.count; if n == 20 { sound.stopRequestingMediaData(); return }; asked.add(1); sound.enqueue(try! pcm(n < 10 ? 500 : 1000, Double(n) / 10, 0.1)) }
    }
    usleep(300_000); check(asked.all.count < 20, "asked for only as much as fits: \(asked.all.count)"); same(sound.status, .rendering, "playing")
    usleep(2_000_000); same(asked.all.count, 20, "asked for all"); let whole = ear.heard(started, Ear.now)
    let begins = Double(whole.left.firstIndex { abs($0) > 0.01 } ?? 0) / 48000
    check(whole.tone(500, from: begins + 0.05, to: begins + 0.95) > 0.3, "first tone \(whole.tone(500, from: begins + 0.05, to: begins + 0.95))"); check(whole.tone(1000, from: begins + 1.05, to: begins + 1.95) > 0.3, "second tone"); check(whole.tone(1000, from: begins + 0.05, to: begins + 0.95) < 0.02, "not before its time")
    check(abs(whole.seconds - 2) < 0.06, "\(whole.seconds) s"); let time = clock.currentTime().seconds; check(time > 2 && time < 2.6, "clock at \(time)")
    check(ticks.all.count >= 8 && ticks.all.count <= 11, "\(ticks.all.count) ticks"); same(marks.all.count, 1, "passed half a second once"); clock.removeTimeObserver(watching); clock.removeTimeObserver(mark)

    // Twice as fast at the same pitch, then with a higher one
    for (algorithm, tone) in [(AVAudioTimePitchAlgorithm.timeDomain, 500.0), (.varispeed, 1000)] {
      clock.rate = 0; sound.flush(); same(sound.status, .unknown, "flushed"); sound.audioTimePitchAlgorithm = algorithm
      for i in 0..<10 { sound.enqueue(try pcm(500, 10 + Double(i) / 10, 0.1, channels: 2)) }
      let at = Ear.now; clock.setRate(2, time: CMTime(value: 10, timescale: 1)); usleep(900_000); let fast = ear.heard(at, Ear.now), from = Double(fast.left.firstIndex { abs($0) > 0.01 } ?? 0) / 48000
      check(fast.tone(tone, from: from + 0.1, to: from + 0.4) > 0.3, "\(algorithm.rawValue) has \(fast.tone(tone, from: from + 0.1, to: from + 0.4))"); check(abs(fast.seconds - 0.5) < 0.08, "\(fast.seconds) s at double speed")
    }
    // Part of what waits is taken back, and the rest is quieter
    clock.rate = 0; sound.flush(); for i in 0..<8 { sound.enqueue(try pcm(500, 20 + Double(i) / 10, 0.1)) }; sound.volume = 0.5
    same(await sound.flush(fromSourceTime: CMTime(value: 2025, timescale: 100)), true, "taken back"); var at = Ear.now; clock.setRate(1, time: CMTime(value: 20, timescale: 1)); usleep(700_000)
    let part = ear.heard(at, Ear.now); check(abs(part.seconds - 0.25) < 0.04, "\(part.seconds) s left"); let from = Double(part.left.firstIndex { abs($0) > 0.005 } ?? 0) / 48000; let loud = part.tone(500, from: from + 0.05, to: from + 0.2); check(loud > 0.12 && loud < 0.3, "half as loud: \(loud)")
    same(await sound.flush(fromSourceTime: CMTime(value: 20, timescale: 1)), false, "too late to take back"); sound.volume = 1; sound.isMuted = true; sound.flush(); for i in 0..<3 { sound.enqueue(try pcm(500, 30 + Double(i) / 10, 0.1)) }
    at = Ear.now; clock.setRate(1, time: CMTime(value: 30, timescale: 1)); usleep(400_000); same(ear.heard(at, Ear.now).seconds, 0, "muted"); sound.isMuted = false

    // Compressed sound, out of a stream
    let folder = NSTemporaryDirectory() + "/buffers-\(getpid())"; try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(atPath: folder) }
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "sine=frequency=1000:sample_rate=44100:duration=1", "-b:a", "128k", folder + "/a.mp3"]; try p.run(); p.waitUntilExit()
    final class Took { var about = AudioStreamBasicDescription(), buffers: [CMSampleBuffer] = [], frames = 0.0 }
    let took = Took(); var stream: AudioFileStreamID?
    same(AudioFileStreamOpen(Unmanaged.passUnretained(took).toOpaque(), { user, id, property, _ in
      if property == kAudioFileStreamProperty_DataFormat { var size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size); AudioFileStreamGetProperty(id, property, &size, &Unmanaged<Took>.fromOpaque(user).takeUnretainedValue().about) }
    }, { user, bytes, count, data, table in
      let took = Unmanaged<Took>.fromOpaque(user).takeUnretainedValue(); var format: CMFormatDescription?, out: CMSampleBuffer?; _ = CMAudioFormatDescriptionCreate(allocator: nil, asbd: &took.about, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &format)
      _ = CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: CMBlockBuffer(copying: Data(bytes: data, count: Int(bytes))), formatDescription: format!, sampleCount: Int(count), presentationTimeStamp: CMTime(value: Int64(took.frames), timescale: 44100), packetDescriptions: table, sampleBufferOut: &out)
      took.frames += Double(count) * 1152; took.buffers.append(out!)
    }, 0, &stream), 0, "stream"); let mp3 = try Data(contentsOf: URL(fileURLWithPath: folder + "/a.mp3")); mp3.withUnsafeBytes { all in for i in stride(from: 0, to: all.count, by: 4000) { _ = AudioFileStreamParseBytes(stream!, UInt32(min(4000, all.count - i)), all.baseAddress! + i, []) } }
    check(took.buffers.count > 2, "\(took.buffers.count) buffers"); let some = took.buffers[1], table = try some.audioStreamPacketDescriptions(); same(table.count, some.numSamples, "a description for each packet"); same(table.map { Int($0.mDataByteSize) }.reduce(0, +), some.totalSampleSize, "sizes")
    var ptr: UnsafePointer<AudioStreamPacketDescription>?, size = 0; same(CMSampleBufferGetAudioStreamPacketDescriptionsPtr(some, packetDescriptionsPointerOut: &ptr, sizeOut: &size), 0, "in C"); same(ptr?[1].mStartOffset, table[1].mStartOffset, "the same")
    clock.rate = 0; sound.flush(); took.buffers.forEach(sound.enqueue); same(sound.status, .rendering, "can be decoded"); at = Ear.now; clock.setRate(1, time: .zero); usleep(1_300_000)
    let radio = ear.heard(at, Ear.now); check(radio.tone(1000, from: 0.3, to: 0.8) > 0.05, "MP3: \(radio.tone(1000, from: 0.3, to: 0.8))"); check(abs(radio.seconds - 1) < 0.1, "\(radio.seconds) s of MP3")

    same(await clock.removeRenderer(sound, at: .invalid), true, "removed"); same(clock.renderers.count, 0, "none left"); same(await clock.removeRenderer(sound, at: .invalid), false, "not there"); NotificationCenter.default.removeObserver(posted)
    var odd = AudioStreamBasicDescription(); odd.mFormatID = 0x3f3f3f3f; odd.mSampleRate = 8000; odd.mChannelsPerFrame = 1; var format: CMFormatDescription?, out: CMSampleBuffer?; _ = CMAudioFormatDescriptionCreate(allocator: nil, asbd: &odd, layoutSize: 0, layout: nil, magicCookieSize: 3, magicCookie: [UInt8(1), 2, 3], extensions: nil, formatDescriptionOut: &format)
    var bytes = 0; same(CMAudioFormatDescriptionGetMagicCookie(format!, sizeOut: &bytes)?.load(fromByteOffset: 2, as: UInt8.self), 3, "cookie"); same(bytes, 3, "its size"); same(AVAudioFormat(cmAudioFormatDescription: format!).magicCookie, format!.magicCookie, "a format keeps it")
    _ = CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: CMBlockBuffer(copying: Data([1, 2])), formatDescription: format!, sampleCount: 1, presentationTimeStamp: .zero, packetDescriptions: nil, sampleBufferOut: &out); sound.enqueue(out!); same(sound.status, .failed, "an unknown kind fails"); check(sound.error != nil, "and says so")
    finish("Sample buffer sound")
  }
}
