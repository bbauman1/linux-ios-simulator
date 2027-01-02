@_spi(Simulator) import AudioToolbox
import Foundation

private func code(_ s: String) -> UInt32 { s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
private let mono = AudioStreamBasicDescription(mSampleRate: 48000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsNonInterleaved | kAudioFormatFlagIsPacked, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 1, mBitsPerChannel: 32, mReserved: 0)

/// Multiplies its input, and writes down the notes that it gets.
private final class Gain: AUAudioUnit, @unchecked Sendable {
  final class State: @unchecked Sendable { var gain: Float = 1, notes: [[UInt8]] = [], times: [Int64] = [] }
  let state = State(); var out: AUAudioUnitBusArray!, `in`: AUAudioUnitBusArray!
  override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
    try super.init(componentDescription: componentDescription, options: options); if componentDescription.componentFlags == 99 { throw CocoaError(.fileNoSuchFile) }
    out = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [AUAudioUnitBus(_format: mono)]); self.in = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [AUAudioUnitBus(_format: mono)])
    let gain = AUParameterTree.createParameter(withIdentifier: "gain", name: "Gain", address: 3, min: 0, max: 10, unit: .linearGain, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil), state = state
    parameterTree = AUParameterTree.createTree(withChildren: [gain]); parameterTree!.implementorValueObserver = { _, v in state.gain = v }; parameterTree!.implementorValueProvider = { _ in state.gain }
  }
  override var outputBusses: AUAudioUnitBusArray { out }
  override var inputBusses: AUAudioUnitBusArray { self.in }
  override var supportsUserPresets: Bool { true }
  override var internalRenderBlock: AUInternalRenderBlock {
    let state = state
    return { flags, at, frames, _, out, events, pull in
      let status = pull?(flags, at, frames, 0, out) ?? noErr; guard status == noErr else { return status }
      let buffer = UnsafeMutableAudioBufferListPointer(out)[0].mData!.assumingMemoryBound(to: Float.self), start = Int64(at.pointee.mSampleTime); var event = events, done = 0
      func fill(to end: Int) { while done < end { buffer[done] *= state.gain; done += 1 } }
      while let e = event {
        fill(to: Int(e.pointee.head.eventSampleTime - start)); state.times.append(e.pointee.head.eventSampleTime)
        switch e.pointee.head.eventType {
        case .parameter: if e.pointee.parameter.parameterAddress == 3 { state.gain = e.pointee.parameter.value }
        case .MIDI: let m = e.pointee.MIDI; state.notes.append([m.data.0, m.data.1, m.data.2, UInt8(m.length)])
        case .midiSysEx: let length = Int(e.pointee.MIDI.length); state.notes.append(Array(UnsafeRawBufferPointer(start: UnsafeRawPointer(e) + MemoryLayout<AUMIDIEvent>.offset(of: \.data)!, count: length)))
        default: break
        }
        event = UnsafePointer(e.pointee.head.next)
      }
      fill(to: Int(frames)); return noErr
    }
  }
}

@main struct AudioUnitsV3Tests {
  static func run(_ unit: AUAudioUnit, at start: Double, frames: Int, _ input: AURenderPullInputBlock?) -> (OSStatus, [Float]) {
    var data = [Float](repeating: 1, count: frames), flags = AudioUnitRenderActionFlags(), time = AudioTimeStamp(); time.mSampleTime = start; time.mFlags = .sampleTimeValid; var status: OSStatus = 0; let block = unit.renderBlock
    data.withUnsafeMutableBytes { bytes in var list = AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(bytes.count), mData: bytes.baseAddress)); status = block(&flags, &time, UInt32(frames), 0, &list, input) }
    return (status, data)
  }
  static func main() async throws {
    same([MemoryLayout<AUParameterEvent>.offset(of: \.value)!, MemoryLayout<AUMIDIEvent>.offset(of: \.data)!, MemoryLayout<AURenderEventHeader>.offset(of: \.eventType)!], [32, 21, 16], "laid out as in C")
    let about = AudioComponentDescription(componentType: kAudioUnitType_MusicEffect, componentSubType: code("gain"), componentManufacturer: code("Test"), componentFlags: 0, componentFlagsMask: 0)
    check((try? AUAudioUnit(componentDescription: about)) == nil, "unknown so far"); AUAudioUnit.registerSubclass(Gain.self, as: about, name: "Test: Louder", version: 1)
    let made = try await AUAudioUnit.instantiate(with: about); guard let unit = made as? Gain else { return check(false, "an app's own class") }
    same(unit.audioUnitName, "Louder", "name"); same(unit.manufacturerName, "Test", "maker"); check(unit.componentDescription == about, "description"); var wrong = about; wrong.componentFlags = 99; var failed = false; do { _ = try AUAudioUnit._make(wrong) } catch { failed = (error as? CocoaError)?.code == .fileNoSuchFile }; check(failed, "its own error comes out")
    same(run(unit, at: 0, frames: 4, nil).0, kAudioUnitErr_Uninitialized, "not without its resources"); unit.maximumFramesToRender = 8; try unit.allocateRenderResources(); check(unit.renderResourcesAllocated, "allocated"); same(run(unit, at: 0, frames: 9, nil).0, kAudioUnitErr_TooManyFramesToProcess, "too many frames")
    nonisolated(unsafe) var phases: [UInt32] = []; let token = unit.token(byAddingRenderObserver: { flags, _, _, _ in phases.append(flags.rawValue) })
    unit.scheduleParameterBlock(AUEventSampleTimeImmediate + 2, 0, 3, 5); unit.scheduleParameterBlock(105, 0, 3, 7); unit.scheduleParameterBlock(109, 0, 3, 0); unit.scheduleMIDIEventBlock!(AUEventSampleTimeImmediate, 0, 3, [0x90, 60, 100]); unit.scheduleMIDIEventBlock!(103, 0, 6, [0xF0, 1, 2, 3, 4, 0xF7])
    let first = run(unit, at: 100, frames: 8) { _, _, frames, _, out in let p = UnsafeMutableAudioBufferListPointer(out)[0].mData!.assumingMemoryBound(to: Float.self); for i in 0..<Int(frames) { p[i] = 2 }; return noErr }
    same(first.1, [2, 2, 10, 10, 10, 14, 14, 14], "parameters at their frame"); same(unit.state.times, [100, 102, 103, 105], "in order"); same(unit.state.notes, [[0x90, 60, 100, 3], [0xF0, 1, 2, 3, 4, 0xF7]], "notes"); same(phases, [4, 8], "observer before and after"); unit.removeRenderObserver(token)
    same(run(unit, at: 108, frames: 4, nil).1, [7, 0, 0, 0], "the next buffer has the rest"); same(phases.count, 2, "observer gone"); same(run(unit, at: 112, frames: 1) { _, _, _, _, _ in -50 }.0, -50, "the input's error")
    same(unit.outputBusses.count, 1, "buses"); check(unit.outputBusses[0].ownerAudioUnit === unit, "owner"); same(unit.inputBusses.map(\.busType), [.input], "input")

    unit.parameterTree!.parameter(withAddress: 3)!.value = 4; let preset = AUAudioUnitPreset(); preset.number = -1; preset.name = "Half/way"; try unit.saveUserPreset(preset); same(unit.userPresets.map(\.name), ["Half/way"], "saved preset")
    unit.parameterTree!.parameter(withAddress: 3)!.value = 1; unit.currentPreset = unit.userPresets[0]; same(unit.state.gain, 4, "preset chosen"); try unit.deleteUserPreset(preset); check(unit.userPresets.isEmpty, "deleted")

    // One of Apple's: nothing goes in, so silence comes out
    let mixer = try AUAudioUnit(componentDescription: .init(componentType: kAudioUnitType_Mixer, componentSubType: kAudioUnitSubType_MultiChannelMixer, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0))
    check(mixer.inputBusses.count > 0 && mixer.outputBusses.count == 1, "buses of a mixer"); mixer.outputBusses[0]._format = mono; mixer.inputBusses[0]._format = mono; try mixer.allocateRenderResources()
    let mixed = run(mixer, at: 0, frames: 4) { _, _, frames, bus, out in let p = UnsafeMutableAudioBufferListPointer(out)[0]; p.mData!.assumingMemoryBound(to: Float.self).update(repeating: bus == 0 ? 0.5 : 0, count: Int(p.mDataByteSize) / 4); return noErr }
    same(mixed.0, 0, "mixer runs"); same(mixed.1, [0.5, 0.5, 0.5, 0.5], "mixer's input comes through"); check(mixer.scheduleMIDIEventBlock == nil, "a mixer takes no notes")

    var low = AudioComponentDescription(componentType: kAudioUnitType_Effect, componentSubType: kAudioUnitSubType_LowPassFilter, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0), old: AudioComponentInstance?
    _ = AudioComponentInstanceNew(AudioComponentFindNext(nil, &low)!, &old)
    do {
      let new = AUAudioUnit._wrap(old!), cutoff = new.parameterTree!.parameter(withID: kLowPassParam_CutoffFrequency, scope: kAudioUnitScope_Global, element: 0)!; same(cutoff.displayName, "cutoff frequency", "its parameter"); same(cutoff.value, 6900, "as it is at first")
      cutoff.value = 500; var value: Float = 0; _ = AudioUnitGetParameter(old!, kLowPassParam_CutoffFrequency, kAudioUnitScope_Global, 0, &value); same(value, 500, "sets the C unit's"); AudioUnitSetParameter(old!, kLowPassParam_CutoffFrequency, kAudioUnitScope_Global, 0, 800, 0); same(cutoff.value, 800, "and reads it")
      new.shouldBypassEffect = true; var on: UInt32 = 0, size: UInt32 = 4; _ = AudioUnitGetProperty(old!, kAudioUnitProperty_BypassEffect, 0, 0, &on, &size); same(on, 1, "bypassed"); let state = new.fullState; cutoff.value = 90; new.fullState = state; same(cutoff.value, 800, "state restored")
    }
    let plain = try! AUAudioUnit(componentDescription: low); check(plain.component == AudioComponentFindNext(nil, &low)!, "its component"); check(plain.supportedViewConfigurations([AUAudioUnitViewConfiguration(width: 320, height: 200, hostHasController: false)]).isEmpty, "no view")
    check(plain.profileState(forCable: 0, channel: 0).enabledProfiles.isEmpty, "no profiles"); same(AUHostTransportStateFlags([.moving, .recording]).rawValue, 6, "flags of the host")
    same(AudioComponentInstanceDispose(old!), 0, "the unit stays the caller's"); finish("Audio units")
  }
}
