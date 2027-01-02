import AVFoundation
import SimSound

private final class Told: @unchecked Sendable { private let lock = NSLock(); private var all = 0, end: Float = 0; func add(_ n: Int, _ x: Float) { lock.withLock { all += n; end = x } }; var frames: Int { lock.withLock { all } }; var last: Float { lock.withLock { end } } }
@main struct EngineTests {
  static func tone(_ hertz: Double, _ seconds: Double, _ rate: Double = 48000, channels: UInt32 = 1, loud: Float = 0.5) -> AVAudioPCMBuffer {
    let buffer = AVAudioPCMBuffer(pcmFormat: AVAudioFormat(standardFormatWithSampleRate: rate, channels: channels)!, frameCapacity: UInt32(rate * seconds))!; buffer.frameLength = buffer.frameCapacity
    for c in 0..<Int(channels) { for i in 0..<Int(buffer.frameLength) { buffer.floatChannelData![c][i] = loud * Float(sin(2 * .pi * hertz * Double(i) / rate)) } }; return buffer
  }
  /// Renders without waiting, 512 frames at a time.
  static func render(_ engine: AVAudioEngine, _ seconds: Double, _ each: (Int) -> Void = { _ in }) -> Ear.Heard {
    let format = engine.manualRenderingFormat, buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 512)!; var heard = Ear.Heard(left: [], right: []); let count = Int(seconds * format.sampleRate)
    while heard.left.count < count {
      each(heard.left.count); check((try? engine.renderOffline(UInt32(min(512, count - heard.left.count)), to: buffer)) == .success, "renders")
      heard.left += UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)); heard.right += UnsafeBufferPointer(start: buffer.floatChannelData![1], count: Int(buffer.frameLength))
    }
    return heard
  }
  static func offline() -> AVAudioEngine { let engine = AVAudioEngine(); try! engine.enableManualRenderingMode(.offline, format: AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!, maximumFrameCount: 4096); return engine }
  static func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
  /// A looped tone through an effect.
  static func through(_ effect: AVAudioNode, _ hertz: Double = 1000, _ seconds: Double = 0.5) -> Ear.Heard {
    let engine = offline(), player = AVAudioPlayerNode(), sound = tone(hertz, 0.1); engine.attach(player); engine.attach(effect); engine.connect(player, to: effect, format: sound.format); engine.connect(effect, to: engine.mainMixerNode, format: nil)
    try! engine.start(); player.scheduleBuffer(sound, options: .loops); player.play(); return render(engine, seconds)
  }

  /// A buffer over the app's own memory, which gives that back at its end.
  static func borrowed() {
    var samples: [Int16] = [100, -100, 200, -200, 300, -300], returned = 0
    let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 24000, channels: 2, interleaved: true)!
    samples.withUnsafeMutableBytes { memory in
      var list = AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(memory.count), mData: memory.baseAddress))
      do {
        let buffer = AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: &list) { _ in returned += 1 }!
        check(buffer.frameLength == 3 && buffer.frameCapacity == 3, "frames"); check(buffer.int16ChannelData![1][2] == -200, "the right channel"); buffer.int16ChannelData![0][0] = 7
      }
      list.mBuffers.mData = nil; check(AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: &list) == nil, "nothing in it")
    }
    check(samples[0] == 7, "the app's memory"); check(returned == 1, "given back once")
  }

  /// Rules that AudioKit's tests showed, whose checksums come from Apple's engine.
  static func rules() throws {
    let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!, engine = AVAudioEngine(), player = AVAudioPlayerNode(), room = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
    try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 1024); engine.attach(player); engine.connect(player, to: engine.mainMixerNode, format: format); engine.connect(engine.mainMixerNode, to: engine.outputNode, format: format)
    func go(_ frames: Int) throws -> [Float] { var all: [Float] = [], left = frames; while left > 0 { let many = min(left, 1024); _ = try engine.renderOffline(UInt32(many), to: room); all += UnsafeBufferPointer(start: room.floatChannelData![0], count: many); left -= many }; return all }
    func seconds() -> Double? { player.lastRenderTime.flatMap { player.playerTime(forNodeTime: $0) }.map { Double($0.sampleTime) / $0.sampleRate } }
    let sound = tone(500, 1, 44100, channels: 2); sound.floatChannelData![0][0] = -0.0
    try engine.start(); player.scheduleBuffer(sound, at: AVAudioTime(hostTime: DispatchTime.now().uptimeNanoseconds + 1_000_000_000)); player.play()
    let heard = try go(44100); check(heard == Array(UnsafeBufferPointer(start: sound.floatChannelData![0], count: 44100)), "the same samples, at once"); check(heard[0].sign == .minus, "to the bit")
    same(seconds(), 1, "the time counts the last part of a round"); player.stop(); player.scheduleBuffer(sound); player.play(); same(seconds(), 0, "from the start again"); _ = try go(22050); same(seconds(), 0.5, "goes on"); player.stop()
    // What a tap waits to tell comes when it is removed.
    var told = 0; player.installTap(onBus: 0, bufferSize: 4410, format: nil) { buffer, _ in told += Int(buffer.frameLength) }; _ = try go(13230); player.removeTap(onBus: 0); same(told, 13230, "nothing is lost"); engine.stop()
    // The input takes the format of rendering by hand.
    let echo = AVAudioEngine(), given = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 10)!, out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 10)!; given.frameLength = 10; out.frameLength = 10; given.floatChannelData![0][0] = 42
    try echo.enableManualRenderingMode(.realtime, format: format, maximumFrameCount: 10); same(echo.inputNode.outputFormat(forBus: 0).sampleRate, 44100, "its rate"); echo.connect(echo.inputNode, to: echo.mainMixerNode, format: nil); echo.connect(echo.mainMixerNode, to: echo.outputNode, format: format)
    _ = echo.inputNode.setManualRenderingInputPCMFormat(format) { _ in UnsafePointer(given.audioBufferList) }; try echo.start(); same(echo.manualRenderingBlock(10, out.mutableAudioBufferList, nil), .success, "by hand"); same(out.floatChannelData![0][0], 42, "goes through"); echo.stop()
    // A streaming player: it reads its input into the list that the engine writes to, and something that changes the speed reads ahead.
    let stream = AVAudioEngine(), faster = AVAudioUnitTimePitch(), stereo = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 44100, channels: 2, interleaved: true)!; stream.attach(faster); faster.rate = 2
    try stream.enableManualRenderingMode(.realtime, format: stereo, maximumFrameCount: 256); let shared = AudioBufferList.allocate(maximumBuffers: 1), place = UnsafeMutablePointer<Float>.allocate(capacity: 512); var asked: [UInt32] = [], seen = 0
    _ = stream.inputNode.setManualRenderingInputPCMFormat(stereo) { n in
      asked.append(n); for i in 0..<min(Int(n), 256) { let x = sin(Float(seen + i) * 0.1) / 2; place[i * 2] = x; place[i * 2 + 1] = x }
      seen += Int(n); shared[0].mDataByteSize = n * 8; return UnsafePointer(shared.unsafeMutablePointer)
    }
    stream.connect(stream.inputNode, to: faster, format: nil); stream.connect(faster, to: stream.mainMixerNode, format: nil); try stream.start(); var loudest: Float = 0, sizes = Set<UInt32>()
    for _ in 0..<40 {
      shared[0] = .init(mNumberChannels: 2, mDataByteSize: 200 * 8, mData: place); _ = stream.manualRenderingBlock(200, shared.unsafeMutablePointer, nil)
      sizes.insert(shared[0].mDataByteSize); loudest = max(loudest, (0..<400).map { abs(place[$0]) }.max()!)
    }
    check((asked.max() ?? 999) <= 256, "asked for at most the longest round"); near(Double(seen), 16000, 3000, "twice as fast"); same(sizes, [1600], "the size of what it made"); near(Double(loudest), 0.5, 0.2, "how loud"); stream.stop(); place.deallocate(); free(shared.unsafeMutablePointer)
    // Another speed starts without fading in, and leaves nothing behind.
    let pitch = AVAudioUnitTimePitch(), steady = AVAudioSourceNode(format: format) { _, _, count, list in for buffer in UnsafeMutableAudioBufferListPointer(list) { let p = buffer.mData!.assumingMemoryBound(to: Float.self); for i in 0..<Int(count) { p[i] = 0.5 } }; return 0 }
    engine.attach(pitch); engine.attach(steady); engine.connect(steady, to: pitch, format: format); engine.connect(pitch, to: engine.mainMixerNode, format: format); try engine.start(); check(try go(4096).allSatisfy { $0 == 0.5 }, "steady from the start"); pitch.rate = 2; _ = try go(4096); pitch.rate = 1; check(try go(4096).allSatisfy { $0 == 0.5 }, "and after another speed"); engine.stop()
    // A file says how its samples lie in it.
    let ffmpeg = Process(), url = URL(fileURLWithPath: NSTemporaryDirectory() + "/deep.aiff"); ffmpeg.executableURL = URL(fileURLWithPath: "/usr/bin/env"); ffmpeg.arguments = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "sine=500:d=0.1", "-c:a", "pcm_s24be", url.path]; try ffmpeg.run(); ffmpeg.waitUntilExit()
    let deep = try AVAudioFile(forReading: url); same(deep.fileFormat.streamDescription.pointee.mBitsPerChannel, 24, "24 bits"); same(deep.fileFormat.commonFormat, .otherFormat, "of no common kind"); same(deep.processingFormat.commonFormat, .pcmFormatFloat32, "read as numbers"); same(deep.length, 4410, "length")
  }

  static let ear = Ear()
  nonisolated(unsafe) static var began: DispatchSemaphore?
  static func byHand() throws {
    // Two players in one mixer, one of them at another rate
    let engine = offline(), a = AVAudioPlayerNode(), b = AVAudioPlayerNode(), low = tone(500, 0.5), high = tone(2000, 0.5, 44100, channels: 2)
    for node in [a, b] { engine.attach(node) }
    engine.connect(a, to: engine.mainMixerNode, format: low.format); engine.connect(b, to: engine.mainMixerNode, format: high.format)
    same(engine.mainMixerNode.nextAvailableInputBus, 2, "two inputs"); check(engine.outputConnectionPoints(for: a, outputBus: 0).first?.node === engine.mainMixerNode, "connected")
    try engine.start(); a.scheduleBuffer(low); b.scheduleBuffer(high); a.volume = 0.5; b.pan = 1; a.play(); b.play()
    var heard = render(engine, 1)
    near(heard.tone(500, to: 0.5), 0.25, 0.005, "half as loud"); near(heard.tone(500, right: true, to: 0.5), 0.25, 0.005, "on both sides"); near(heard.tone(2000, right: true, from: 0.01, to: 0.49), 0.5, 0.005, "another rate"); check(heard.tone(2000, to: 0.49) < 0.001, "only on the right")
    near(heard.seconds, 0.5, 0.011, "length"); same(engine.manualRenderingSampleTime, 48000, "time")
    engine.mainMixerNode.outputVolume = 0; a.scheduleBuffer(low); check(render(engine, 0.2).seconds <= 0.02, "turned down"); engine.mainMixerNode.outputVolume = 1; a.stop()

    // Order, times, loops
    let one = tone(500, 0.1), two = tone(1500, 0.1); a.volume = 1; _ = render(engine, 0.02)  // it gets louder within a hundredth of a second
    a.scheduleBuffer(one); a.scheduleBuffer(two); a.scheduleBuffer(one, at: AVAudioTime(sampleTime: 14400, atRate: 48000)); a.play(); heard = render(engine, 0.5)
    near(heard.tone(500, to: 0.1), 0.5, 0.01, "first"); near(heard.tone(1500, from: 0.1, to: 0.2), 0.5, 0.01, "then"); check(heard.tone(500, from: 0.2, to: 0.3) < 0.001, "a gap"); near(heard.tone(500, from: 0.3, to: 0.4), 0.5, 0.01, "at its time"); a.stop()
    a.scheduleBuffer(one, options: .loops); a.play(); heard = render(engine, 0.35) { if $0 == 5120 { a.scheduleBuffer(two, options: .interruptsAtLoop) } }
    near(heard.tone(500, to: 0.2), 0.5, 0.01, "goes round"); near(heard.tone(1500, from: 0.2, to: 0.3), 0.5, 0.01, "after the round"); a.scheduleBuffer(one, options: .loops); _ = render(engine, 0.1); a.scheduleBuffer(two, options: .interrupts); near(render(engine, 0.1).tone(1500), 0.5, 0.01, "at once")
    a.stop(); a.scheduleBuffer(one, options: .loops); a.play(); _ = render(engine, 0.25); let node = a.lastRenderTime, at = node.flatMap { a.playerTime(forNodeTime: $0) }; near(Double(at?.sampleTime ?? 0), 12000, 512, "place"); a.pause(); check(render(engine, 0.1).seconds <= 0.02, "paused"); a.stop()

    // A file, from the middle
    let url = URL(fileURLWithPath: NSTemporaryDirectory() + "/half.wav"), file = try AVAudioFile(forWriting: url, settings: one.format.settings); try file.write(from: one); try file.write(from: two)
    let back = try AVAudioFile(forReading: url); same(back.length, 9600, "written in two parts"); a.scheduleSegment(back, startingFrame: 4800, frameCount: 9999, at: nil); a.play(); heard = render(engine, 0.2)
    near(heard.tone(1500, to: 0.1), 0.5, 0.01, "second half"); near(heard.seconds, 0.1, 0.011, "to its end"); engine.stop()

    // Effects
    let filter = AVAudioUnitEQ(numberOfBands: 1), band = filter.bands[0]; band.bypass = false; band.filterType = .lowPass; band.frequency = 1000
    near(through(filter, 1000).tone(1000, from: 0.2), 0.5 * 0.7071, 0.01, "3 dB down where it starts"); check(through(filter, 8000).tone(8000, from: 0.2) < 0.02, "high tones go"); near(through(filter, 100).tone(100, from: 0.2), 0.5, 0.01, "low ones stay")
    band.filterType = .parametric; band.gain = 6; near(through(filter, 1000).tone(1000, from: 0.2), 0.5 * 1.995, 0.02, "6 dB up"); filter.bypass = true; near(through(filter, 1000).tone(1000, from: 0.2), 0.5, 0.01, "bypassed")
    band.filterType = .highShelf; band.gain = -12; filter.bypass = false; near(through(filter, 10000).tone(10000, from: 0.2), 0.5 * 0.2512, 0.02, "12 dB down above"); near(through(filter, 100).tone(100, from: 0.2), 0.5, 0.02, "the same below")
    let pitch = AVAudioUnitTimePitch(); pitch.pitch = 1200; heard = through(pitch, 500); near(heard.tone(1000, from: 0.2), 0.5, 0.05, "an octave up"); check(heard.tone(500, from: 0.2) < 0.02, "and not the old tone")
    pitch.pitch = 0; pitch.rate = 2; near(through(pitch, 500).tone(500, from: 0.2), 0.5, 0.05, "faster at the same pitch")
    let speed = AVAudioUnitVarispeed(); speed.rate = 1.5; near(through(speed, 500).tone(750, from: 0.2), 0.5, 0.01, "faster and higher")
    let delay = AVAudioUnitDelay(); delay.delayTime = 0.2; delay.feedback = 50; delay.lowPassCutoff = 20000
    func short(_ effect: AVAudioNode) -> Ear.Heard { let e = offline(), p = AVAudioPlayerNode(); e.attach(p); e.attach(effect); e.connect(p, to: effect, format: one.format); e.connect(effect, to: e.mainMixerNode, format: one.format); try! e.start(); p.scheduleBuffer(one); p.play(); return render(e, 1) }
    heard = short(delay); check(heard.tone(500, to: 0.19) < 0.01, "nothing yet"); let first = heard.tone(500, from: 0.2, to: 0.3); near(first, 0.5, 0.06, "echo"); near(heard.tone(500, from: 0.4, to: 0.5) / first, 0.5, 0.05, "the next is half as loud")
    let hall = AVAudioUnitReverb(); hall.loadFactoryPreset(.cathedral); hall.wetDryMix = 50; heard = short(hall); check(heard.left[14400..<24000].contains { abs($0) > 0.005 } && heard.left.allSatisfy { abs($0) < 1 }, "goes on in a cathedral")
    heard = through(AVAudioUnitDistortion(), 500); check(heard.tone(1500, from: 0.2) > 0.02 && heard.left.allSatisfy { abs($0) < 1 }, "overtones")

    // An instrument, places
    // The tap of iOS 27, whose buffers only can be read
    let source = AVAudioSourceNode { _, _, frames, list in for b in UnsafeMutableAudioBufferListPointer(list) { b.mData!.assumingMemoryBound(to: Float.self).update(repeating: 0.25, count: Int(frames)) }; return noErr }
    let listened = offline(); listened.attach(source); listened.connect(source, to: listened.mainMixerNode, format: nil); let told = Told()
    try source.installAudioTap(onBus: 0, bufferSize: 4800, format: nil) { buffer, _ in
      guard case .float(let samples) = buffer.channelData(1) else { return }; told.add(samples.count, samples[samples.count - 1]); check(samples.count == buffer.frameLength && buffer.stride == 1, "a span as long as the sound")
    }
    check((try? source.installAudioTap(onBus: 0, bufferSize: 4800, format: nil) { _, _ in }) == nil, "only one tap at a time")
    try listened.start(); _ = render(listened, 0.5); source.removeTap(onBus: 0); check(told.frames >= 19200 && told.last == 0.25, "a tap hears \(told.frames) frames, \(told.last)")
    let pairs = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 8000, channels: 2, interleaved: true)!, own = AVAudioPCMBuffer(pcmFormat: pairs, frameCapacity: 4)!; own.frameLength = 3; for i in 0..<6 { own.int16ChannelData![0][i] = Int16(i) }
    let kept = AVReadOnlyAudioPCMBuffer(copying: own); own.int16ChannelData![0][5] = 99; if case .int16(let right) = kept.channelData(1) { same([right.count, Int(right[0]), Int(right[4])], [5, 1, 5], "turns, from its first sample on") } else { check(false, "16 bits") }
    let made = try AVReadOnlyAudioPCMBuffer(format: pairs, frameCapacity: 10) { list in list.pointee.mBuffers.mData!.storeBytes(of: 7, as: Int16.self); list.pointee.mBuffers.mDataByteSize = 8 }
    do { let place = FileManager.default.temporaryDirectory.appendingPathComponent("kept.caf"); var out: AVAudioFile? = try AVAudioFile(forWriting: place, settings: pairs.settings, commonFormat: .pcmFormatInt16, interleaved: true); try out!.write(from: kept); out = nil
    let back = try AVAudioFile(forReading: place, commonFormat: .pcmFormatInt16, interleaved: true).read(frameCount: 50); same(back.frameLength, kept.frameLength, "read-only, through a file"); if case .int16(let a) = back.channelData(1), case .int16(let b) = kept.channelData(1) { same([a[0], a[4]], [b[0], b[4]], "the same sound") }
    let mine = AVAudioPCMBuffer(copying: kept); withExtendedLifetime(mine) { same(mine.int16ChannelData![1][0], 1, "a buffer of its own") } }
    same([made.frameLength, made.frameCapacity], [2, 10], "as long as its closure says"); same(made.withUnsafeAudioBufferList { $0.pointee.mBuffers.mData!.load(as: Int16.self) }, 7, "its list")
    let keys = AVAudioUnitSampler(), band2 = offline(); band2.attach(keys); band2.connect(keys, to: band2.mainMixerNode, format: nil); try band2.start(); keys.startNote(69, withVelocity: 127, onChannel: 0); near(render(band2, 0.2).tone(440), 0.095, 0.03, "A"); keys.stopNote(69, onChannel: 0); _ = render(band2, 0.5); check(render(band2, 0.1).seconds == 0, "over")
    try keys.loadAudioFiles(at: [Ear.file("piano-A4.wav", 440, 1)]); keys.startNote(81, withVelocity: 127, onChannel: 0); near(render(band2, 0.2).tone(880), 0.216, 0.02, "the app's own sound, an octave up")
    let room = offline(), space = AVAudioEnvironmentNode(), bird = AVAudioPlayerNode(); room.attach(space); room.attach(bird); room.connect(bird, to: space, format: low.format); room.connect(space, to: room.mainMixerNode, format: nil); try room.start(); bird.position = AVAudioMake3DPoint(4, 0, 0); bird.scheduleBuffer(low); bird.play()
    heard = render(room, 0.2); check(heard.tone(500, right: true) > 0.1 && heard.tone(500) < 0.01, "to the right"); bird.position = AVAudioMake3DPoint(0, 0, -1); heard = render(room, 0.1); near(heard.tone(500), 0.5, 0.05, "in front")

    // A sound that waits already when its player is connected
    let early = offline(), waiting = AVAudioPlayerNode(); early.attach(waiting); waiting.scheduleBuffer(tone(500, 0.1, 24000)); early.connect(waiting, to: early.mainMixerNode, format: nil); try early.start(); waiting.play()
    heard = render(early, 0.3); near(heard.seconds, 0.1, 0.011, "not faster"); near(heard.tone(500, from: 0.02, to: 0.09), 0.5, 0.02, "nor higher")

    // One player in two mixers, connected before anybody knows the format
    for _ in 0..<8 {
      let fan = offline(), source = AVAudioPlayerNode(), mixers = [AVAudioMixerNode(), AVAudioMixerNode()], slow = tone(500, 0.1, 44100); for node in [source] + mixers { fan.attach(node) }
      fan.connect(source, to: mixers.map { AVAudioConnectionPoint(node: $0, bus: 0) }, fromBus: 0, format: nil); for mixer in mixers { fan.connect(mixer, to: fan.mainMixerNode, format: nil) }
      try fan.start(); source.scheduleBuffer(slow); source.play(); heard = render(fan, 0.3); near(heard.seconds, 0.1, 0.011, "all of it"); near(heard.tone(500, from: 0.02, to: 0.09), 1, 0.02, "twice")
    }

  }

  static func main() async throws { borrowed();
    try byHand(); try rules()
    // Through the speaker, with a tap on the way
    let ear = ear, live = AVAudioEngine(), voice = AVAudioPlayerNode(), lock = NSLock(); nonisolated(unsafe) var tapped: [Float] = [], times: [Int64] = [], ends = 0
    live.attach(voice); live.connect(voice, to: live.mainMixerNode, format: nil)
    live.mainMixerNode.installTap(onBus: 0, bufferSize: 1024, format: nil) { buffer, time in lock.withLock { tapped += UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)); times.append(time.sampleTime) } }
    try live.start(); let begin = Ear.now; voice.scheduleBuffer(tone(700, 0.5, 44100, channels: 2), completionHandler: { lock.withLock { ends += 1 } }); voice.play(); try await Task.sleep(for: .milliseconds(300)); same(lock.withLock { ends }, 0, "not over yet")
    try await Task.sleep(for: .milliseconds(600)); live.mainMixerNode.removeTap(onBus: 0); live.stop(); try await Task.sleep(for: .milliseconds(100)); same(lock.withLock { ends }, 1, "over")
    let heard = ear.heard(begin, Ear.now); near(heard.seconds, 0.5, 0.03, "heard"); near(heard.tone(700, from: 0.1, to: 0.45), 0.5, 0.02, "loud and at the right pitch"); check(tapped.contains { $0 > 0.49 }, "tap"); check(times.count >= 5 && zip(times, times.dropFirst()).allSatisfy { $1 - $0 == 4800 }, "in order, a tenth of a second each")
    let quiet = Ear.now; try await Task.sleep(for: .milliseconds(200)); same(ear.heard(quiet, Ear.now).seconds, 0, "quiet once stopped")
    // What is called for sound may ask about the engine while that stops
    let asked = AVAudioEngine(), asking = DispatchSemaphore(value: 0), stopped = DispatchSemaphore(value: 0), once = NSLock(); nonisolated(unsafe) var calls = 0
    let source = AVAudioSourceNode { [unowned asked] _, _, _, _ in if once.withLock({ calls += 1; return calls }) == 1 { asking.signal(); usleep(100000) }; _ = asked.isRunning; return 0 }
    asked.attach(source); asked.connect(source, to: asked.mainMixerNode, format: nil); try asked.start(); check(asking.wait(timeout: .now() + 5) == .success, "asked for sound")
    DispatchQueue.global().async { asked.stop(); stopped.signal() }
    check(stopped.wait(timeout: .now() + 5) == .success, "stops"); check(!asked.isRunning, "and says so")

    // A player that is closed while the app is being told of its end waits, because what is told may go after that
    let short = Ear.file("short.wav", 600, 0.05), told = UnsafeMutablePointer<Int32>.allocate(capacity: 1); told.pointee = 0; let player = simsound_player_open(short.path)
    let began = DispatchSemaphore(value: 0); Self.began = began
    simsound_player_on_end(player, { EngineTests.began?.signal(); usleep(50000); $0!.assumingMemoryBound(to: Int32.self).pointee = 1 }, told); simsound_player_play(player, 0, 1, 0)
    check(began.wait(timeout: .now() + 5) == .success, "ends"); simsound_player_close(player); same(told.pointee, 1, "closed only after its end was told")
    finish("Engine")
  }
}
