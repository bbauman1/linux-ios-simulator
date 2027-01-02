import AVFoundation
import AudioToolbox

/// Writes small banks, so that the test needs no file of anybody's.
private struct Writer {
  var data = Data()
  mutating func add<T: FixedWidthInteger>(_ n: T) { withUnsafeBytes(of: n.littleEndian) { data.append(contentsOf: $0) } }
  mutating func add(_ text: String, _ size: Int) { data.append(contentsOf: (Array(text.utf8) + Array(repeating: 0, count: size)).prefix(size)) }
  static func part(_ name: String, _ body: Data) -> Data { var w = Writer(); w.add(name, 4); w.add(UInt32(body.count)); w.data += body; if body.count % 2 == 1 { w.data.append(0) }; return w.data }
  static func list(_ name: String, _ parts: [Data]) -> Data { part("LIST", Data(name.utf8) + parts.reduce(Data(), +)) }
}
/// 441 Hz at 44100: 100 samples to the turn, so a loop of ten turns has no seam.
private func sine(_ count: Int, _ loud: Double = 0.5) -> [Int16] { (0..<count).map { Int16(loud * 32767 * sin(2 * .pi * Double($0) / 100)) } }
private func words(_ all: [Int16]) -> Data { var w = Writer(); all.forEach { w.add($0) }; return w.data }

private func soundFont() -> Data {
  // Two recordings: one that repeats, and one that is short
  let long = sine(2000), short = sine(4410), gap = [Int16](repeating: 0, count: 46)
  var heads = Writer(); func head(_ w: inout Writer, _ name: String, _ from: Int, _ count: Int, _ key: UInt8) { w.add(name, 20); w.add(UInt32(from)); w.add(UInt32(from + count)); w.add(UInt32(from + 500)); w.add(UInt32(from + 1500)); w.add(UInt32(44100)); w.add(key); w.add(Int8(0)); w.add(UInt16(0)); w.add(UInt16(1)) }
  head(&heads, "long", 0, 2000, 69); head(&heads, "short", 2046, 4410, 69); heads.add("EOS", 46)
  var inst = Writer(), ibag = Writer(), igen = Writer(), phdr = Writer(), pbag = Writer(), pgen = Writer(), bags: UInt16 = 0, gens: UInt16 = 0
  func instrument(_ name: String, _ zones: [[(UInt16, Int)]]) { inst.add(name, 20); inst.add(bags); for z in zones { ibag.add(gens); ibag.add(UInt16(0)); bags += 1; for (kind, value) in z { igen.add(kind); igen.add(UInt16(truncatingIfNeeded: value)); gens += 1 } } }
  // Low keys repeat, high ones are quiet by a tenth of 30 dB and to the left. Before both: a release of a tenth of a second.
  instrument("Organ", [[(38, -3986)], [(43, 71 << 8 | 0), (54, 1), (53, 0)], [(43, 127 << 8 | 72), (17, -500), (48, 300), (54, 1), (53, 0)]])
  instrument("Drum", [[(53, 1)]])
  // Fades away by half a second, and opens its filter
  instrument("Pluck", [[(36, -1200), (37, 1000), (54, 1), (53, 0)]]); instrument("Dull", [[(8, 4500), (54, 1), (53, 0)]])
  inst.add("EOI", 20); inst.add(bags); ibag.add(gens); ibag.add(UInt16(0)); igen.add(UInt32(0))
  var pbags: UInt16 = 0, pgens: UInt16 = 0
  func preset(_ name: String, _ program: UInt16, _ bank: UInt16, _ zone: [(UInt16, Int)]) { phdr.add(name, 20); phdr.add(program); phdr.add(bank); phdr.add(pbags); phdr.add(UInt64(0)); phdr.add(UInt32(0)); pbag.add(pgens); pbag.add(UInt16(0)); pbags += 1; for (kind, value) in zone { pgen.add(kind); pgen.add(UInt16(truncatingIfNeeded: value)); pgens += 1 } }
  preset("Kit", 0, 128, [(41, 1)]); preset("Organ", 0, 0, [(41, 0)]); preset("High organ", 5, 0, [(51, 12), (41, 0)]); preset("Pluck", 7, 0, [(41, 2)]); preset("Dull", 1, 2, [(41, 3)])
  phdr.add("EOP", 24); phdr.add(pbags); phdr.add(UInt64(0)); phdr.add(UInt32(0)); pbag.add(pgens); pbag.add(UInt16(0)); pgen.add(UInt32(0))
  var version = Writer(); version.add(UInt16(2)); version.add(UInt16(1))
  let about = [("phdr", phdr.data), ("pbag", pbag.data), ("pmod", Data(count: 10)), ("pgen", pgen.data), ("inst", inst.data), ("ibag", ibag.data), ("imod", Data(count: 10)), ("igen", igen.data), ("shdr", heads.data)].map { Writer.part($0.0, $0.1) }
  return Writer.part("RIFF", Data("sfbk".utf8) + Writer.list("INFO", [Writer.part("ifil", version.data)]) + Writer.list("sdta", [Writer.part("smpl", words(long + gap + short + gap))]) + Writer.list("pdta", about))
}
private func downloadable() -> Data {
  var format = Writer(); format.add(UInt16(1)); format.add(UInt16(1)); format.add(UInt32(44100)); format.add(UInt32(88200)); format.add(UInt16(2)); format.add(UInt16(16))
  var tuning = Writer(); tuning.add(UInt32(20)); tuning.add(UInt16(69)); tuning.add(Int16(0)); tuning.add(Int32(0)); tuning.add(UInt32(0)); tuning.add(UInt32(1)); tuning.add(UInt32(16)); tuning.add(UInt32(0)); tuning.add(UInt32(500)); tuning.add(UInt32(1000))
  let wave = Writer.list("wave", [Writer.part("fmt ", format.data), Writer.part("wsmp", tuning.data), Writer.part("data", words(sine(2000)))])
  var head = Writer(); head.add(UInt32(1)); head.add(UInt32(0)); head.add(UInt32(3)); var region = Writer(); [0, 127, 0, 127, 0, 0].forEach { region.add(UInt16($0)) }; var link = Writer(); link.add(UInt16(0)); link.add(UInt16(0)); link.add(UInt32(1)); link.add(UInt32(0))
  let one = Writer.list("ins ", [Writer.part("insh", head.data), Writer.list("lrgn", [Writer.list("rgn ", [Writer.part("rgnh", region.data), Writer.part("wlnk", link.data)])]), Writer.list("INFO", [Writer.part("INAM", Data("Flute\0".utf8))])])
  var table = Writer(); table.add(UInt32(8)); table.add(UInt32(1)); table.add(UInt32(0)); var count = Writer(); count.add(UInt32(1))
  return Writer.part("RIFF", Data("DLS ".utf8) + Writer.part("colh", count.data) + Writer.list("lins", [one]) + Writer.part("ptbl", table.data) + Writer.list("wvpl", [wave]))
}

@main struct SoundBankTests {
  static func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
  static func main() throws {
    let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("banks-\(getpid())"); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    let font = folder.appendingPathComponent("small.sf2"), sounds = folder.appendingPathComponent("small.dls"); try soundFont().write(to: font); try downloadable().write(to: sounds)
    let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
    func offline() throws -> AVAudioEngine { let e = AVAudioEngine(); try e.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096); return e }
    func render(_ e: AVAudioEngine, _ seconds: Double) -> Ear.Heard {
      var left = [Float](), right = [Float](), rest = Int(seconds * 48000); let b = AVAudioPCMBuffer(pcmFormat: e.manualRenderingFormat, frameCapacity: 512)!
      while rest > 0 { let n = min(rest, 512); _ = try! e.renderOffline(AVAudioFrameCount(n), to: b); left += UnsafeBufferPointer(start: b.floatChannelData![0], count: n); right += UnsafeBufferPointer(start: b.floatChannelData![1], count: n); rest -= n }
      return Ear.Heard(left: left, right: right)
    }
    func code(_ body: () throws -> Void) -> Int { do { try body(); return 0 } catch { return (error as NSError).code } }

    // One instrument of a bank
    let keys = AVAudioUnitSampler(), e = try offline(); e.attach(keys); e.connect(keys, to: e.mainMixerNode, format: nil); try e.start(); let side = 0.5 * pow(10, -4.29 / 20), middle = side * 0.5.squareRoot()
    try keys.loadSoundBankInstrument(at: font, program: 0, bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB), bankLSB: 0); keys.startNote(69, withVelocity: 127, onChannel: 0)
    var heard = render(e, 1); near(heard.tone(441, from: 0.1), middle, 0.01, "a recording that repeats goes on"); near(heard.tone(441, right: true, from: 0.9), middle, 0.01, "without a seam, on both sides")
    keys.stopNote(69, onChannel: 0); heard = render(e, 0.3); check(heard.tone(441, to: 0.02) > 0.05 && heard.tone(441, from: 0.11) < 0.001, "its release takes a tenth of a second")
    keys.startNote(69, withVelocity: 64, onChannel: 0); near(render(e, 0.2).tone(441, from: 0.05), middle * 64 * 64 / 127 / 127, 0.01, "softer"); keys.stopNote(69, onChannel: 0); _ = render(e, 0.3)
    keys.startNote(69, withVelocity: 127, onChannel: 0); _ = render(e, 0.1); keys.startNote(69, withVelocity: 64, onChannel: 0); near(render(e, 0.2).tone(441, from: 0.05), middle * 64 * 64 / 127 / 127, 0.01, "a key struck again replaces its first note"); keys.stopNote(69, onChannel: 0); check(render(e, 0.4).tone(441, from: 0.2) < 0.001, "and is let go once")
    keys.sendController(10, withValue: 32, onChannel: 0); keys.startNote(69, withVelocity: 127, onChannel: 0); heard = render(e, 0.2); near(heard.tone(441, from: 0.1), 0.5 * pow(10, -4.95 / 20), 0.01, "moved to the left"); near(heard.tone(441, right: true, from: 0.1), 0.5 * pow(10, -12.76 / 20), 0.01, "and softer on the right"); keys.sendController(10, withValue: 64, onChannel: 0); keys.stopNote(69, onChannel: 0); _ = render(e, 0.3)
    keys.startNote(81, withVelocity: 127, onChannel: 0); heard = render(e, 0.3); near(heard.tone(882, from: 0.1), side * pow(10, -0.15), 0.01, "other keys have a zone of their own"); check(heard.tone(882, right: true) < 0.001, "to the left"); keys.stopNote(81, onChannel: 0); _ = render(e, 0.3)
    keys.startNote(69, withVelocity: 127, onChannel: 0); keys.sendPitchBend(16383, onChannel: 0); near(render(e, 0.3).tone(441 * pow(2, 2 / 12.0), from: 0.1), middle, 0.02, "bent by two semitones"); keys.sendPitchBend(8192, onChannel: 0)
    keys.sendController(64, withValue: 127, onChannel: 0); keys.stopNote(69, onChannel: 0); near(render(e, 0.5).tone(441, from: 0.3), middle, 0.01, "the pedal holds it"); keys.sendController(64, withValue: 0, onChannel: 0); check(render(e, 0.4).tone(441, from: 0.2) < 0.001, "until it comes up")
    keys.overallGain = -6; keys.stereoPan = 100; keys.startNote(69, withVelocity: 127, onChannel: 0); heard = render(e, 0.2); near(heard.tone(441, right: true, from: 0.1), side * 0.5, 0.01, "quieter"); check(heard.tone(441) < 0.001, "on one side"); keys.overallGain = 0; keys.stereoPan = 0; keys.reset()
    try keys.loadSoundBankInstrument(at: font, program: 5, bankMSB: 121, bankLSB: 0); keys.startNote(57, withVelocity: 127, onChannel: 0); near(render(e, 0.2).tone(441, from: 0.1), middle, 0.01, "the preset adds an octave"); keys.reset()
    try keys.loadSoundBankInstrument(at: font, program: 7, bankMSB: 121, bankLSB: 0); keys.startNote(69, withVelocity: 127, onChannel: 0); heard = render(e, 0.4); near(heard.tone(441, from: 0.1, to: 0.12) / heard.tone(441, from: 0.05, to: 0.07), pow(10, -0.05 * 192 / 20), 0.03, "fades evenly"); keys.reset()
    try keys.loadSoundBankInstrument(at: font, program: 1, bankMSB: 121, bankLSB: 2); keys.startNote(69, withVelocity: 127, onChannel: 0); check(render(e, 0.3).tone(441, from: 0.1) < middle * 0.25, "its filter keeps high sounds back"); keys.reset()
    try keys.loadSoundBankInstrument(at: font, program: 0, bankMSB: UInt8(kAUSampler_DefaultPercussionBankMSB), bankLSB: 0); keys.startNote(69, withVelocity: 127, onChannel: 0); heard = render(e, 0.3); near(heard.seconds, 0.1, 0.011, "a drum ends by itself")
    same(code { try keys.loadSoundBankInstrument(at: font, program: 99, bankMSB: 121, bankLSB: 0) }, Int(kAudioUnitErr_InvalidPropertyValue), "no such instrument"); same(code { try keys.loadSoundBankInstrument(at: folder.appendingPathComponent("none.sf2"), program: 0, bankMSB: 121, bankLSB: 0) }, -43, "no such file")
    let broken = folder.appendingPathComponent("broken.sf2"); try soundFont().prefix(3000).write(to: broken); check(code { try keys.loadSoundBankInstrument(at: broken, program: 0, bankMSB: 121, bankLSB: 0) } != 0, "half a file")
    try keys.loadSoundBankInstrument(at: sounds, program: 3, bankMSB: 121, bankLSB: 0); keys.startNote(69, withVelocity: 127, onChannel: 0); near(render(e, 0.5).tone(441, from: 0.3), middle, 0.01, "a DLS file"); keys.reset()

    // A preset of the sampler, whose recording lies beside it
    try FileManager.default.copyItem(at: Ear.file("bell.wav", 441, 0.5), to: folder.appendingPathComponent("bell.wav"))
    let zone: [String: Any] = ["ID": 1, "enabled": true, "loop enabled": false, "min key": 60, "max key": 72, "root key": 69, "waveform": 268435457, "pitch tracking": true]
    let preset: [String: Any] = ["name": "Bell", "Instrument": ["name": "Bell", "Layers": [["ID": 0, "Envelopes": [["ID": 0, "Stages": [["stage": 1, "time": 0.0], ["stage": 5, "time": 0.05]]]], "Zones": [zone]]]], "file-references": ["Sample:268435457": "/Users/somebody/Sounds/bell.wav"]]
    let plist = folder.appendingPathComponent("Bell.aupreset"); try PropertyListSerialization.data(fromPropertyList: preset, format: .xml, options: 0).write(to: plist); try keys.loadInstrument(at: plist)
    keys.startNote(69, withVelocity: 127, onChannel: 0); near(render(e, 0.2).tone(441, from: 0.05), middle, 0.01, "a preset"); keys.reset(); keys.startNote(80, withVelocity: 127, onChannel: 0); same(render(e, 0.1).seconds, 0, "no sound for that key")

    // Many instruments at once, each channel with its own
    let held = font as CFURL; defer { withExtendedLifetime(held) {} }
    let synth = AVAudioUnitMIDIInstrument(audioComponentDescription: AudioComponentDescription(componentType: kAudioUnitType_MusicDevice, componentSubType: kAudioUnitSubType_MIDISynth, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0)), band = try offline()
    var url = Unmanaged.passUnretained(held); same(AudioUnitSetProperty(synth.audioUnit, kMusicDeviceProperty_SoundBankURL, kAudioUnitScope_Global, 0, &url, UInt32(MemoryLayout<Unmanaged<CFURL>>.size)), noErr, "a bank for all channels")
    band.attach(synth); band.connect(synth, to: band.mainMixerNode, format: nil); try band.start(); synth.sendProgramChange(5, onChannel: 1); synth.startNote(69, withVelocity: 127, onChannel: 0); synth.startNote(57, withVelocity: 127, onChannel: 1)
    near(render(band, 0.3).tone(441, from: 0.1), middle * 2, 0.02, "two programs"); synth.reset(); synth.startNote(69, withVelocity: 127, onChannel: 9); near(render(band, 0.3).seconds, 0.1, 0.011, "the tenth channel has the drums")

    // Without an engine: a graph of units, and a place within the buffer
    var graph: AUGraph?, node: AUNode = 0, out: AUNode = 0, about = AudioComponentDescription(componentType: kAudioUnitType_MusicDevice, componentSubType: kAudioUnitSubType_Sampler, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0), sampler: AudioUnit?
    NewAUGraph(&graph); AUGraphAddNode(graph!, &about, &node); about.componentType = kAudioUnitType_Output; about.componentSubType = kAudioUnitSubType_RemoteIO; AUGraphAddNode(graph!, &about, &out); AUGraphConnectNodeInput(graph!, node, 0, out, 0); AUGraphOpen(graph!); AUGraphNodeInfo(graph!, node, nil, &sampler); AUGraphInitialize(graph!)
    var data = AUSamplerInstrumentData(fileURL: Unmanaged.passUnretained(held), instrumentType: UInt8(kInstrumentType_SF2Preset), bankMSB: 121, bankLSB: 0, presetID: 0)
    same(AudioUnitSetProperty(sampler!, kAUSamplerProperty_LoadInstrument, kAudioUnitScope_Global, 0, &data, UInt32(MemoryLayout<AUSamplerInstrumentData>.size)), noErr, "loaded by the C function")
    func pull(_ unit: AudioUnit, _ frames: Int) -> [Float] {
      let buffer = AVAudioPCMBuffer(pcmFormat: AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!, frameCapacity: AVAudioFrameCount(frames))!; buffer.frameLength = AVAudioFrameCount(frames); var at = AudioTimeStamp(); at.mFlags = .sampleTimeValid
      same(AudioUnitRender(unit, nil, &at, 0, UInt32(frames), buffer.mutableAudioBufferList), noErr, "rendered"); return Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: frames))
    }
    MusicDeviceMIDIEvent(sampler!, 0x90, 69, 127, 200); let some = pull(sampler!, 512); check(some[0...200].allSatisfy { $0 == 0 } && some[210...].contains { abs($0) > 0.2 }, "a note 200 frames into the buffer")
    var sequence: MusicSequence?, track: MusicTrack?, player: MusicPlayer?, note = MIDINoteMessage(channel: 0, note: 81, velocity: 127, releaseVelocity: 0, duration: 4); NewMusicSequence(&sequence); MusicSequenceNewTrack(sequence!, &track); MusicTrackNewMIDINoteEvent(track!, 0, &note); MusicSequenceSetAUGraph(sequence!, graph)
    AudioUnitReset(sampler!, kAudioUnitScope_Global, 0); NewMusicPlayer(&player); MusicPlayerSetSequence(player!, sequence); MusicPlayerStart(player!); Thread.sleep(forTimeInterval: 0.2); check(pull(sampler!, 512).contains { abs($0) > 0.05 }, "a sequence plays the graph's instrument"); MusicPlayerStop(player!); DisposeAUGraph(graph!)
    var name: Unmanaged<CFString>?, info: Unmanaged<CFArray>?; same(CopyNameFromSoundBank(font as CFURL, &name), noErr, "a name"); same(CopyInstrumentInfoFromSoundBank(font as CFURL, &info), noErr, "its instruments")
    let all = info!.takeRetainedValue() as! [[String: Any]]; same(all.count, 5, "five"); same(all[1][kInstrumentInfoKey_Name] as? String, "High organ", "by number"); same(all.last?[kInstrumentInfoKey_MSB] as? Int, 120, "drums last"); _ = name!.takeRetainedValue()

    // A MIDI file with a bank
    let file = Data([0x4D, 0x54, 0x68, 0x64, 0, 0, 0, 6, 0, 0, 0, 1, 0, 96, 0x4D, 0x54, 0x72, 0x6B, 0, 0, 0, 12, 0, 0x90, 69, 127, 0x60, 0x80, 69, 0, 0, 0xFF, 0x2F, 0])
    check((try? AVMIDIPlayer(data: file, soundBankURL: font)) != nil, "a player with a bank"); same(code { _ = try AVMIDIPlayer(data: file, soundBankURL: folder.appendingPathComponent("none.sf2")) }, -43, "and with none")

    // What glides
    let tone = AVAudioPlayerNode(), low = AVAudioUnitEQ(numberOfBands: 1), g = try offline(), long = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 96000)!; long.frameLength = 96000; for c in 0..<2 { for i in 0..<96000 { long.floatChannelData![c][i] = Float(0.5 * sin(2 * .pi * 500 * Double(i) / 48000)) } }
    g.attach(tone); g.attach(low); g.connect(tone, to: low, format: format); g.connect(low, to: g.mainMixerNode, format: format); low.bands[0].bypass = true; try g.start(); tone.scheduleBuffer(long); tone.play()
    low.auAudioUnit.scheduleParameterBlock(AUEventSampleTimeImmediate, 48000, 0, -20); heard = render(g, 1.5); near(heard.tone(500, from: 0.49, to: 0.51), 0.5 * pow(10, -0.5), 0.02, "half way down"); near(heard.tone(500, from: 1.2), 0.05, 0.005, "there"); near(Double(low.globalGain), -20, 0.01, "the node says so")
    low.auAudioUnit.scheduleParameterBlock(AUEventSampleTimeImmediate, 0, 0, 0); near(render(g, 0.1).tone(500, from: 0.03), 0.5, 0.02, "at once")
    var event = AudioUnitParameterEvent(); event.parameter = kAUNBandEQParam_GlobalGain; event.eventType = .parameterEvent_Ramped; event.eventValues.ramp = .init(startBufferOffset: 0, durationInFrames: 4800, startValue: 0, endValue: -20)
    same(AudioUnitScheduleParameters(low.audioUnit, &event, 1), noErr, "with the C function"); heard = render(g, 0.2); near(heard.tone(500, from: 0.15), 0.05, 0.005, "quiet after a tenth of a second")
    finish("Sound banks")
  }
}
