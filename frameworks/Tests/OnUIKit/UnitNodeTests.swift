import AVFoundation
import SimSound

private let mono = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
/// An effect as apps write them.
private final class Half: AUAudioUnit, @unchecked Sendable {
  final class State: @unchecked Sendable { var gain: Float = 0.5, notes: [UInt8] = [] }
  let state = State(); var ins: AUAudioUnitBusArray!, outs: AUAudioUnitBusArray!
  override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
    try super.init(componentDescription: componentDescription, options: options); let state = state
    ins = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [try AUAudioUnitBus(format: mono)]); outs = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [try AUAudioUnitBus(format: mono)])
    parameterTree = AUParameterTree.createTree(withChildren: [AUParameterTree.createParameter(withIdentifier: "gain", name: "Gain", address: 0, min: 0, max: 1, unit: .linearGain, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)])
    parameterTree!.implementorValueObserver = { _, value in state.gain = value }; parameterTree!.implementorValueProvider = { _ in state.gain }
  }
  override var inputBusses: AUAudioUnitBusArray { ins }
  override var outputBusses: AUAudioUnitBusArray { outs }
  override var internalRenderBlock: AUInternalRenderBlock {
    let state = state
    return { flags, at, frames, _, out, events, pull in
      var event = events; while let one = event { if one.pointee.head.eventType == .parameter { state.gain = one.pointee.parameter.value }; event = one.pointee.head.next.map { UnsafePointer($0) } }
      let status = pull?(flags, at, frames, 0, out) ?? noErr; for buffer in UnsafeMutableAudioBufferListPointer(out) { let to = buffer.mData!.assumingMemoryBound(to: Float.self); for i in 0..<Int(frames) { to[i] *= state.gain } }; return status
    }
  }
}

@main struct UnitNodeTests {
  static func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
  static func about(_ type: OSType, _ kind: OSType, _ maker: OSType = kAudioUnitManufacturer_Apple) -> AudioComponentDescription { .init(componentType: type, componentSubType: kind, componentManufacturer: maker, componentFlags: 0, componentFlagsMask: 0) }
  static func tone(_ hertz: Double, _ seconds: Double, channels: UInt32 = 1) -> AVAudioPCMBuffer {
    let buffer = AVAudioPCMBuffer(pcmFormat: AVAudioFormat(standardFormatWithSampleRate: 48000, channels: channels)!, frameCapacity: UInt32(48000 * seconds))!; buffer.frameLength = buffer.frameCapacity
    for c in 0..<Int(channels) { for i in 0..<Int(buffer.frameLength) { buffer.floatChannelData![c][i] = 0.5 * Float(sin(2 * .pi * hertz * Double(i) / 48000)) } }; return buffer
  }
  static func offline() -> AVAudioEngine { let engine = AVAudioEngine(); try! engine.enableManualRenderingMode(.offline, format: AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!, maximumFrameCount: 4096); return engine }
  static func render(_ engine: AVAudioEngine, _ seconds: Double) -> Ear.Heard {
    let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: 512)!; var heard = Ear.Heard(left: [], right: []); let count = Int(seconds * 48000)
    while heard.left.count < count { check((try? engine.renderOffline(UInt32(min(512, count - heard.left.count)), to: buffer)) == .success, "renders"); heard.left += UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)); heard.right += UnsafeBufferPointer(start: buffer.floatChannelData![1], count: Int(buffer.frameLength)) }
    return heard
  }
  /// An engine that plays a tone through a node without end
  static func playing(_ node: AVAudioNode, _ hertz: Double = 1000, channels: UInt32 = 1) -> AVAudioEngine {
    let engine = offline(), player = AVAudioPlayerNode(), sound = tone(hertz, 0.1, channels: channels); engine.attach(player); engine.attach(node); engine.connect(player, to: node, format: sound.format); engine.connect(node, to: engine.mainMixerNode, format: nil)
    try! engine.start(); player.scheduleBuffer(sound, options: .loops); player.play(); return engine
  }
  static func waited(_ about: AudioComponentDescription) -> AVAudioUnit? {
    let done = DispatchSemaphore(value: 0); nonisolated(unsafe) var made: AVAudioUnit?; AVAudioUnit.instantiate(with: about) { unit, error in made = unit; check((unit == nil) != (error == nil), "one of the two"); done.signal() }; done.wait(); return made
  }

  static func loop(_ player: AVAudioPlayerNode, _ sound: AVAudioPCMBuffer) { player.scheduleBuffer(sound, options: .loops) }
  static func hosted() async throws {
    let limiter = waited(about(kAudioUnitType_Effect, kAudioUnitSubType_PeakLimiter))!; check(limiter is AVAudioUnitEffect, "an effect"); same(limiter.name, "AUPeakLimiter", "name"); same(limiter.manufacturerName, "Apple", "maker")
    let engine = playing(limiter); near(render(engine, 0.5).tone(1000, from: 0.2), 0.5, 0.01, "quiet sound passes"); AudioUnitSetParameter(limiter.audioUnit, kLimiterParam_PreGain, 0, 0, 20, 0)
    let heard = render(engine, 0.5); check(heard.tone(1000, from: 0.2) > 0.9 && heard.left.allSatisfy { abs($0) <= 1 }, "limited"); (limiter as! AVAudioUnitEffect).bypass = true; _ = render(engine, 0.1); near(render(engine, 0.3).tone(1000), 0.5, 0.01, "bypassed"); limiter.auAudioUnit.shouldBypassEffect = false; check(!(limiter as! AVAudioUnitEffect).bypass, "one switch")
    let tree = limiter.auAudioUnit.parameterTree!; same(tree.allParameters.map(\.displayName), ["attack time", "decay time", "pre-gain"], "parameters"); tree.allParameters[2].value = 0; near(render(engine, 0.5).tone(1000, from: 0.3), 0.5, 0.01, "from the tree")
    limiter.auAudioUnit.scheduleParameterBlock(AUEventSampleTimeImmediate, 0, tree.allParameters[2].address, -20); near(render(engine, 0.5).tone(1000, from: 0.3), 0.05, 0.005, "scheduled")
    let pitch = try await AVAudioUnit.instantiate(with: about(kAudioUnitType_FormatConverter, kAudioUnitSubType_NewTimePitch)); check(pitch is AVAudioUnitTimeEffect, "a time effect"); AudioUnitSetParameter(pitch.audioUnit, kNewTimePitchParam_Pitch, 0, 0, 1200, 0); near(render(playing(pitch, 500), 0.6).tone(1000, from: 0.3), 0.5, 0.05, "an octave up")
    let fast = try await AVAudioUnit.instantiate(with: about(kAudioUnitType_FormatConverter, kAudioUnitSubType_Varispeed)); AudioUnitSetParameter(fast.audioUnit, kVarispeedParam_PlaybackRate, 0, 0, 1.5, 0); near(render(playing(fast, 500), 0.6).tone(750, from: 0.2), 0.5, 0.01, "faster, without gaps")
    check(waited(about(kAudioUnitType_Effect, 1)) == nil, "no such unit"); check(waited(about(kAudioUnitType_MusicDevice, kAudioUnitSubType_Sampler)) is AVAudioUnitSampler, "a sampler")

    // Two inputs into a matrix
    let matrix = waited(about(kAudioUnitType_Mixer, kAudioUnitSubType_MatrixMixer))!, room = offline(), a = AVAudioPlayerNode(), b = AVAudioPlayerNode(); var two = UInt32(2); same(AudioUnitSetProperty(matrix.audioUnit, kAudioUnitProperty_ElementCount, kAudioUnitScope_Input, 0, &two, 4), 0, "two inputs"); same(matrix.numberOfInputs, 2, "two inputs")
    for node in [matrix, a, b] { room.attach(node) }; room.connect(a, to: matrix, fromBus: 0, toBus: 0, format: mono); room.connect(b, to: matrix, fromBus: 0, toBus: 1, format: mono); room.connect(matrix, to: room.mainMixerNode, format: AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)); try room.start()
    loop(a, tone(500, 0.1)); loop(b, tone(2000, 0.1)); a.play(); b.play(); same(render(room, 0.1).seconds, 0, "silent at first")
    let unit = matrix.audioUnit; AudioUnitSetParameter(unit, 0, 0, .max, 1, 0); for i in 0..<2 as Range<UInt32> { AudioUnitSetParameter(unit, 0, 1, i, 1, 0); AudioUnitSetParameter(unit, 0, 2, i, 1, 0) }; AudioUnitSetParameter(unit, 0, 0, 0 << 16 | 1, 1, 0); AudioUnitSetParameter(unit, 0, 0, 1 << 16 | 0, 0.5, 0)
    let mixed = render(room, 0.2); near(mixed.tone(500, right: true), 0.5, 0.01, "one right"); near(mixed.tone(2000), 0.25, 0.01, "one left, half as loud"); check(mixed.tone(500) < 0.01 && mixed.tone(2000, right: true) < 0.01, "and not elsewhere")
  }
  static func ours() {
    let delay = AVAudioUnitDelay(); delay.delayTime = 0.25; var value: Float = 0; same(AudioUnitGetParameter(delay.audioUnit, kDelayParam_DelayTime, 0, 0, &value), 0, "get"); same(value, 0.25, "the node's own"); AudioUnitSetParameter(delay.audioUnit, kDelayParam_Feedback, 0, 0, 10, 0); same(delay.feedback, 10, "set")
    delay.auAudioUnit.parameterTree!.parameter(withAddress: 0)!.value = 40; same(delay.wetDryMix, 40, "from the tree"); delay.auAudioUnit.shouldBypassEffect = true; check(delay.bypass, "bypass"); same(delay.audioComponentDescription.componentSubType, kAudioUnitSubType_Delay, "kind")
    let equalizer = AVAudioUnitEQ(numberOfBands: 3); AudioUnitSetParameter(equalizer.audioUnit, 3002, 0, 0, 440, 0); same(equalizer.bands[2].frequency, 440, "third band"); same(equalizer.auAudioUnit.parameterTree!.allParameters.count, 16, "five for each and one for all")
    let pitch = AVAudioUnitTimePitch(), engine = playing(pitch, 500); pitch.auAudioUnit.scheduleParameterBlock(AUEventSampleTimeImmediate, 0, 1, 1200); near(render(engine, 0.6).tone(1000, from: 0.3), 0.5, 0.05, "scheduled for a node of ours")
    let keys = AVAudioUnitSampler(), band = offline(); band.attach(keys); band.connect(keys, to: band.mainMixerNode, format: nil); try! band.start(); MusicDeviceMIDIEvent(keys.audioUnit, 0x90, 69, 127, 0); near(render(band, 0.2).tone(440), 0.2, 0.08, "a note through C"); keys.auAudioUnit.scheduleMIDIEventBlock!(AUEventSampleTimeImmediate, 0, 3, [0x80, 69, 0]); _ = render(band, 0.5); same(render(band, 0.1).seconds, 0, "scheduled end")
    check(engine.outputNode.audioUnit != nil && engine.inputNode.audioUnit != nil, "the speaker's and the microphone's"); var map: [Int32] = [0]; same(AudioUnitSetProperty(engine.inputNode.audioUnit!, kAudioOutputUnitProperty_ChannelMap, 1, 0, &map, 4), 0, "channel map")
  }
  static func apps() async throws {
    let mine = about(kAudioUnitType_Effect, 0x6861_6C66, 0x5465_7374); AUAudioUnit.registerSubclass(Half.self, as: mine, name: "Test: Half", version: 1)
    let node = try await AVAudioUnit.instantiate(with: mine), own = node.auAudioUnit as? Half; check(own != nil, "the app's class"); same(node.name, "Half", "name"); same(node.manufacturerName, "Test", "maker"); let engine = playing(node, channels: 2)
    let heard = render(engine, 0.3); near(heard.tone(1000), 0.25, 0.01, "half as loud"); near(heard.tone(1000, right: true), 0.25, 0.01, "on both sides"); same(own?.outputBusses[0].format.channelCount, 2, "the engine's format")
    AudioUnitSetParameter(node.audioUnit, 0, 0, 0, 1, 0); near(render(engine, 0.2).tone(1000), 0.5, 0.01, "set through C"); own?.scheduleParameterBlock(AUEventSampleTimeImmediate, 0, 0, 0.2); near(render(engine, 0.2).tone(1000), 0.1, 0.01, "scheduled")
    let all = AVAudioUnitComponentManager.shared(); same(all.components(matching: mine).map(\.name), ["Half"], "in the list"); check(all.components(matching: about(kAudioUnitType_Effect, 0)).count > 10, "Apple's effects"); same(all.components(passingTest: { one, stop in stop.pointee = true; return true }).count, 1, "stopped"); same(all.components(matching: mine).first?.typeName, AVAudioUnitTypeEffect, "type")
  }
  static func places() throws {
    let engine = offline(), space = AVAudioEnvironmentNode(), bird = AVAudioPlayerNode(); engine.attach(space); engine.attach(bird); engine.connect(bird, to: space, format: mono); engine.connect(space, to: engine.mainMixerNode, format: nil); try engine.start()
    bird.position = AVAudioMake3DPoint(5, 0, 0); bird.scheduleBuffer(tone(500, 0.1), options: .loops); bird.play(); check(render(engine, 0.2).tone(500) < 0.01, "to the right"); bird.sourceMode = .bypass; _ = render(engine, 0.1); near(render(engine, 0.1).tone(500), 0.5, 0.02, "without a place"); bird.sourceMode = .spatializeIfMono; bird.position = AVAudioMake3DPoint(0, 0, -1)
    bird.rate = 2; _ = render(engine, 0.1); near(render(engine, 0.2).tone(1000), 0.5, 0.05, "twice as fast"); bird.rate = 1; bird.stop(); space.reverbParameters.enable = true; space.reverbParameters.loadFactoryReverbPreset(.cathedral); bird.reverbBlend = 1; bird.scheduleBuffer(tone(500, 0.1)); bird.play()
    _ = render(engine, 0.3); check(render(engine, 0.3).left.contains { abs($0) > 0.002 }, "goes on in a cathedral"); space.reverbParameters.level = -40; _ = render(engine, 0.05); check(render(engine, 0.1).left.allSatisfy { abs($0) < 0.002 }, "quieter"); same(space.outputType, .auto, "output"); same(bird.pointSourceInHeadMode, .mono, "in the head")
    let to = bird.destination(forMixer: space, bus: 0); check(to != nil, "destination"); to?.volume = 0.3; same(bird.volume, 0.3, "one volume"); check(bird.destination(forMixer: engine.mainMixerNode, bus: 0) == nil, "not connected there")
  }
  static func formats() throws {
    check(AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 6) == nil, "six channels need a layout"); let around = AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_MPEG_5_1_A)!, six = AVAudioFormat(standardFormatWithSampleRate: 44100, channelLayout: around); same(six.channelCount, 6, "six"); same(six.channelLayout?.layoutTag, kAudioChannelLayoutTag_MPEG_5_1_A, "layout")
    check(six.isEqual(AVAudioFormat(settings: six.settings)), "through settings"); same(CMFormatDescriptionGetMediaSubType(six.formatDescription), kAudioFormatLinearPCM, "description"); let stereo = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!; check(stereo.isEqual(AVAudioFormat(cmAudioFormatDescription: stereo.formatDescription)), "through a description")
    check(stereo.isEqual(AVAudioFormat(standardFormatWithSampleRate: 44100, channelLayout: AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_Stereo)!)), "stereo either way"); check(AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_UseChannelDescriptions) == nil, "no descriptions"); let ten = AVAudioPCMBuffer(pcmFormat: six, frameCapacity: 10)!; same(ten.audioBufferList.pointee.mNumberBuffers, 6, "six buffers"); withExtendedLifetime(ten) {}
    let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1, AVEncoderBitRateStrategyKey: AVAudioBitRateStrategy_Constant], packed = AVAudioFormat(settings: settings); same(packed?.commonFormat, .otherFormat, "compressed"); same(packed?.streamDescription.pointee.mFramesPerPacket, 1024, "packets"); check(AVAudioPCMBuffer(pcmFormat: packed!, frameCapacity: 1) == nil, "not samples")
    // Written as AAC once the file is closed
    let url = URL(fileURLWithPath: NSTemporaryDirectory() + "/unit-node.m4a"); try? FileManager.default.removeItem(at: url)
    do { let file = try AVAudioFile(forWriting: url, settings: settings), part = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 22050)!; part.frameLength = 22050; for i in 0..<22050 { part.floatChannelData![0][i] = 0.5 * Float(sin(2 * .pi * 440 * Double(i) / 44100)) }; try file.write(from: part); try file.write(from: part); same(file.length, 44100, "length") }
    let size = (try? Data(contentsOf: url).count) ?? 0; check(size > 2000 && size < 40000, "small: \(size)"); let back = try AVAudioFile(forReading: url), all = AVAudioPCMBuffer(pcmFormat: back.processingFormat, frameCapacity: 50000)!; try back.read(into: all); near(Double(all.frameLength), 44100, 2200, "a second"); let heard = Ear.Heard(left: Array(UnsafeBufferPointer(start: all.floatChannelData![0], count: Int(all.frameLength))), right: []); check(heard.left.contains { abs($0) > 0.4 }, "with sound")
    let session = AVAudioSession.sharedInstance(); check(session.availableInputs?.first?.dataSources == nil && session.inputDataSource == nil, "no parts"); try session.setInputDataSource(nil)
  }
  static func main() async throws { try await hosted(); ours(); try await apps(); try places(); try formats(); finish("Units as nodes") }
}
