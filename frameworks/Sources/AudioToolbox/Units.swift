import CoreAudioTypes
import CoreFoundation
import Dispatch
import Foundation
internal import SimSound

// Audio units, versions 2: outputs, mixers, converters and the file player are here, effects in UnitEffects.swift. The spatial mixer has no places, and the
// iPod's equalizer lets sound pass unchanged. Instruments are silent unless the audio engine plays them. An output plays what it gets.

public typealias AudioUnit = OpaquePointer
public typealias AudioComponent = OpaquePointer
public typealias AudioComponentInstance = OpaquePointer
public typealias AudioUnitPropertyID = UInt32
public typealias AudioUnitScope = UInt32
public typealias AudioUnitElement = UInt32
public typealias AudioUnitParameterID = UInt32
public typealias AudioUnitParameterValue = Float32
public typealias AURenderCallback = @Sendable (UnsafeMutableRawPointer, UnsafeMutablePointer<AudioUnitRenderActionFlags>, UnsafePointer<AudioTimeStamp>, UInt32, UInt32, UnsafeMutablePointer<AudioBufferList>?) -> OSStatus
public typealias AudioUnitPropertyListenerProc = @Sendable (UnsafeMutableRawPointer, AudioUnit, AudioUnitPropertyID, AudioUnitScope, AudioUnitElement) -> Void
public struct AudioComponentFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let unsearchable = Self(rawValue: 1), sandboxSafe = Self(rawValue: 2), isV3AudioUnit = Self(rawValue: 4), requiresAsyncInstantiation = Self(rawValue: 8), canLoadInProcess = Self(rawValue: 16) }
public struct AudioComponentInstantiationOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let loadOutOfProcess = Self(rawValue: 1), loadInProcess = Self(rawValue: 2) }
public struct AudioComponentDescription: Equatable, Hashable, Sendable {
  public var componentType: OSType = 0, componentSubType: OSType = 0, componentManufacturer: OSType = 0, componentFlags: UInt32 = 0, componentFlagsMask: UInt32 = 0
  public init() {}
  public init(componentType: OSType, componentSubType: OSType, componentManufacturer: OSType, componentFlags: UInt32, componentFlagsMask: UInt32) { self.componentType = componentType; self.componentSubType = componentSubType; self.componentManufacturer = componentManufacturer; self.componentFlags = componentFlags; self.componentFlagsMask = componentFlagsMask }
}
public struct AURenderCallbackStruct { public var inputProc: AURenderCallback?, inputProcRefCon: UnsafeMutableRawPointer?; public init() {}; public init(inputProc: AURenderCallback?, inputProcRefCon: UnsafeMutableRawPointer?) { self.inputProc = inputProc; self.inputProcRefCon = inputProcRefCon } }
public struct AudioUnitConnection { public var sourceAudioUnit: AudioUnit?, sourceOutputNumber: UInt32 = 0, destInputNumber: UInt32 = 0; public init() {}; public init(sourceAudioUnit: AudioUnit?, sourceOutputNumber: UInt32, destInputNumber: UInt32) { self.sourceAudioUnit = sourceAudioUnit; self.sourceOutputNumber = sourceOutputNumber; self.destInputNumber = destInputNumber } }
public struct AUChannelInfo: Sendable { public var inChannels: Int16 = 0, outChannels: Int16 = 0; public init() {}; public init(inChannels: Int16, outChannels: Int16) { self.inChannels = inChannels; self.outChannels = outChannels } }
public struct ScheduledAudioFileRegion {
  public var mTimeStamp = AudioTimeStamp(), mCompletionProc: ((UnsafeMutableRawPointer?, UnsafeMutablePointer<ScheduledAudioFileRegion>, OSStatus) -> Void)?, mCompletionProcUserData: UnsafeMutableRawPointer?, mAudioFile: AudioFileID, mLoopCount: UInt32, mStartFrame: Int64, mFramesToPlay: UInt32
  public init(mTimeStamp: AudioTimeStamp, mCompletionProc: ((UnsafeMutableRawPointer?, UnsafeMutablePointer<ScheduledAudioFileRegion>, OSStatus) -> Void)?, mCompletionProcUserData: UnsafeMutableRawPointer?, mAudioFile: AudioFileID, mLoopCount: UInt32, mStartFrame: Int64, mFramesToPlay: UInt32) {
    self.mTimeStamp = mTimeStamp; self.mCompletionProc = mCompletionProc; self.mCompletionProcUserData = mCompletionProcUserData; self.mAudioFile = mAudioFile; self.mLoopCount = mLoopCount; self.mStartFrame = mStartFrame; self.mFramesToPlay = mFramesToPlay
  }
}

final class Component: @unchecked Sendable {
  let about: AudioComponentDescription, name: String, isBuiltIn: Bool
  init(_ type: OSType, _ subtype: OSType, _ name: String) { about = .init(componentType: type, componentSubType: subtype, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 2, componentFlagsMask: 0); self.name = "Apple: " + name; isBuiltIn = true }
  /// An app's own audio unit, from AUAudioUnit.registerSubclass
  init(_ about: AudioComponentDescription, _ name: String) { self.about = about; self.name = name; isBuiltIn = false }
  nonisolated(unsafe) private static var registered: [Component] = []
  private static let guarded = NSLock()
  static func add(_ one: Component) { guarded.withLock { registered.removeAll { $0.about.componentSubType == one.about.componentSubType && $0.about.componentType == one.about.componentType && $0.about.componentManufacturer == one.about.componentManufacturer }; registered.append(one) } }
  static var all: [Component] { builtIn + guarded.withLock { registered } }
  private static let builtIn: [Component] = [
    .init(kAudioUnitType_Output, kAudioUnitSubType_RemoteIO, "AURemoteIO"), .init(kAudioUnitType_Output, kAudioUnitSubType_VoiceProcessingIO, "AUVoiceProcessor"), .init(kAudioUnitType_Output, kAudioUnitSubType_GenericOutput, "GenericOutput"),
    .init(kAudioUnitType_Mixer, kAudioUnitSubType_MultiChannelMixer, "AUMultiChannelMixer"), .init(kAudioUnitType_Mixer, kAudioUnitSubType_MatrixMixer, "AUMatrixMixer"), .init(kAudioUnitType_Mixer, kAudioUnitSubType_SpatialMixer, "AUSpatialMixer"),
    .init(kAudioUnitType_FormatConverter, kAudioUnitSubType_AUConverter, "AUConverter"), .init(kAudioUnitType_FormatConverter, kAudioUnitSubType_Varispeed, "AUVarispeed"), .init(kAudioUnitType_FormatConverter, kAudioUnitSubType_NewTimePitch, "AUNewTimePitch"), .init(kAudioUnitType_FormatConverter, kAudioUnitSubType_AUiPodTimeOther, "AUTimePitch"),
    .init(kAudioUnitType_Effect, kAudioUnitSubType_LowPassFilter, "AULowpass"), .init(kAudioUnitType_Effect, kAudioUnitSubType_HighPassFilter, "AUHipass"), .init(kAudioUnitType_Effect, kAudioUnitSubType_BandPassFilter, "AUBandpass"), .init(kAudioUnitType_Effect, kAudioUnitSubType_HighShelfFilter, "AUHighShelfFilter"),
    .init(kAudioUnitType_Effect, kAudioUnitSubType_LowShelfFilter, "AULowShelfFilter"), .init(kAudioUnitType_Effect, kAudioUnitSubType_ParametricEQ, "AUParametricEQ"), .init(kAudioUnitType_Effect, kAudioUnitSubType_NBandEQ, "AUNBandEQ"), .init(kAudioUnitType_Effect, kAudioUnitSubType_PeakLimiter, "AUPeakLimiter"),
    .init(kAudioUnitType_Effect, kAudioUnitSubType_DynamicsProcessor, "AUDynamicsProcessor"), .init(kAudioUnitType_Effect, kAudioUnitSubType_Reverb2, "AUReverb2"), .init(kAudioUnitType_Effect, kAudioUnitSubType_Delay, "AUDelay"), .init(kAudioUnitType_Effect, kAudioUnitSubType_Distortion, "AUDistortion"), .init(kAudioUnitType_Effect, kAudioUnitSubType_AUiPodEQ, "AUiPodEQ"), .init(kAudioUnitType_Effect, kAudioUnitSubType_NewTimePitch, "AUNewPitch"),
    .init(kAudioUnitType_Generator, kAudioUnitSubType_AudioFilePlayer, "AUAudioFilePlayer"), .init(kAudioUnitType_Generator, kAudioUnitSubType_ScheduledSoundPlayer, "AUScheduledSoundPlayer"), .init(kAudioUnitType_MusicDevice, kAudioUnitSubType_Sampler, "AUSampler"), .init(kAudioUnitType_MusicDevice, kAudioUnitSubType_MIDISynth, "AUMIDISynth"),
  ]
  var id: AudioComponent { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  static func of(_ id: AudioComponent) -> Component { Unmanaged<Component>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  func fits(_ wanted: AudioComponentDescription) -> Bool { (wanted.componentType == 0 || wanted.componentType == about.componentType) && (wanted.componentSubType == 0 || wanted.componentSubType == about.componentSubType) && (wanted.componentManufacturer == 0 || wanted.componentManufacturer == about.componentManufacturer) }
}
public func AudioComponentFindNext(_ after: AudioComponent?, _ wanted: UnsafePointer<AudioComponentDescription>) -> AudioComponent? {
  let from = after.flatMap { after in Component.all.firstIndex { $0.id == after } }.map { $0 + 1 } ?? 0; return Component.all[from...].first { $0.fits(wanted.pointee) }?.id
}
public func AudioComponentCount(_ wanted: UnsafePointer<AudioComponentDescription>) -> UInt32 { UInt32(Component.all.filter { $0.fits(wanted.pointee) }.count) }
public func AudioComponentCopyName(_ component: AudioComponent, _ out: UnsafeMutablePointer<Unmanaged<CFString>?>) -> OSStatus { out.pointee = .passRetained(Component.of(component).name as NSString); return noErr }
public func AudioComponentGetDescription(_ component: AudioComponent, _ out: UnsafeMutablePointer<AudioComponentDescription>) -> OSStatus { out.pointee = Component.of(component).about; return noErr }
public func AudioComponentGetVersion(_ component: AudioComponent, _ out: UnsafeMutablePointer<UInt32>) -> OSStatus { out.pointee = 0x10000; return noErr }

private final class Unit: @unchecked Sendable {
  enum Source { case none, call(AURenderCallbackStruct), unit(AudioUnit, UInt32) }
  struct Key: Hashable { let id, scope, element: UInt32 }
  let component: Component, lock = NSRecursiveLock(); var kind: OSType { component.about.componentSubType }
  var formats: [Key: AudioStreamBasicDescription] = [:], sources: [UInt32: Source] = [:], parameters: [Key: Float32] = [:], other: [Key: Data] = [:], elements: [UInt32: UInt32], listeners: [(AudioUnitPropertyID, AudioUnitPropertyListenerProc, UnsafeMutableRawPointer)] = []
  var ready = false, running = false, most: UInt32 = 1156, takesInput = false, gives = true, inputCall: AURenderCallbackStruct?, notified: [AURenderCallbackStruct] = [], last = noErr
  var converters: [UInt32: Converter] = [:], effect: Processor?, stretcher: Stretcher?, bands = 16, linked: Linked?, midi: ((UInt8, UInt8, UInt8, Int) -> Void)?, ramps = Ramps(), own: UnsafeMutableRawPointer?, ownSize = 0, regions: [ScheduledAudioFileRegion] = [], playing = 0, startsAt = 0.0, begun = false
  /// Plays the notes of an instrument that stands alone. A node has one of its own.
  lazy var synth: Synth? = component.about.componentType == kAudioUnitType_MusicDevice && component.about.componentManufacturer == kAudioUnitManufacturer_Apple ? Synth(followsPrograms: kind != kAudioUnitSubType_Sampler) : nil
  func set(_ id: UInt32, _ scope: UInt32, _ element: UInt32, _ value: Float) {
    parameters[Key(id: id, scope: scope, element: element)] = value; guard scope == 0 else { return }; if let linked { linked.set(id, value) } else if (900...903).contains(id) { synth?.set(id, value) }
  }
  /// Moves what glides on to where it is after so many frames.
  func step(_ frames: Int) { if !ramps.isEmpty { ramps.step(frames, now: { value($0.id, $0.scope, $0.element) }, set: { set($0.id, $0.scope, $0.element, $1) }) } }
  /// Parameters that live elsewhere, in a node of the audio engine.
  struct Linked { let get: (UInt32) -> Float?, set: (UInt32, Float) -> Void }
  var bypassed: Bool { linked?.get(simBypass).map { $0 != 0 } ?? (other[Key(id: kAudioUnitProperty_BypassEffect, scope: 0, element: 0)]?.first ?? 0 != 0) }
  private(set) lazy var knobs = Knob.all(kind, bands: bands)
  func use(bands: Int) { self.bands = bands; knobs = Knob.all(kind, bands: bands); effect = nil }
  /// What a parameter is now, or what it is at first.
  func value(_ id: UInt32, _ scope: UInt32 = 0, _ element: UInt32 = 0) -> Float {
    if scope == 0, let known = linked?.get(id) { return known }
    if let known = parameters[Key(id: id, scope: scope, element: element)] ?? effect?.meter(id).map(Float.init) { return known }
    if component.about.componentType == kAudioUnitType_Mixer { return kind == kAudioUnitSubType_MatrixMixer ? (id == kMatrixMixerParam_Enable ? 1 : 0) : id < 2 ? 1 : 0 }
    return knobs.first { $0.id == id }?.normal ?? 0
  }
  init(_ component: Component) { self.component = component; elements = [kAudioUnitScope_Global: 1, kAudioUnitScope_Input: component.about.componentType == kAudioUnitType_Mixer ? 8 : component.about.componentSubType == kAudioUnitSubType_RemoteIO || component.about.componentSubType == kAudioUnitSubType_VoiceProcessingIO ? 2 : 1, kAudioUnitScope_Output: component.about.componentSubType == kAudioUnitSubType_RemoteIO || component.about.componentSubType == kAudioUnitSubType_VoiceProcessingIO ? 2 : 1]; if component.about.componentType == kAudioUnitType_Generator || component.about.componentType == kAudioUnitType_MusicDevice { elements[kAudioUnitScope_Input] = 0 } }
  deinit { own?.deallocate() }
  var id: AudioUnit { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  static func of(_ id: AudioUnit) -> Unit { Unmanaged<Unit>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  static let standard = AudioStreamBasicDescription(mSampleRate: 44100, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsNonInterleaved, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
  func format(_ scope: UInt32, _ element: UInt32) -> AudioStreamBasicDescription { formats[Key(id: 0, scope: scope, element: element)] ?? Self.standard }
  func parameter(_ id: UInt32, _ scope: UInt32, _ element: UInt32, _ normal: Float) -> Double { Double(parameters[Key(id: id, scope: scope, element: element)] ?? normal) }
  func changed(_ property: UInt32, _ scope: UInt32, _ element: UInt32) { for (wanted, call, user) in listeners where wanted == property { call(user, id, property, scope, element) } }

  /// Runs `body` with buffers for that many frames. They have room for the longest round, as Apple's do: an app may use them for what it reads ahead.
  private func buffers<T>(_ about: AudioStreamBasicDescription, _ frames: Int, _ body: (UnsafeMutableAudioBufferListPointer) -> T) -> T {
    let many = about.separate ? Int(about.mChannelsPerFrame) : 1, size = frames * Int(about.mBytesPerFrame), room = max(frames, Int(most)) * Int(about.mBytesPerFrame), list = AudioBufferList.allocate(maximumBuffers: many), data = UnsafeMutableRawPointer.allocate(byteCount: max(many * room, 1), alignment: 16)
    defer { free(list.unsafeMutablePointer); data.deallocate() }; memset(data, 0, many * room)
    for i in 0..<many { list[i] = .init(mNumberChannels: about.separate ? 1 : about.mChannelsPerFrame, mDataByteSize: UInt32(size), mData: data + i * room) }
    return body(list)
  }
  private func pull(_ element: UInt32, _ frames: Int, _ at: UnsafePointer<AudioTimeStamp>) -> (Channels?, UnsafeMutableAudioBufferListPointer?, OSStatus, () -> Void) {
    let about = format(kAudioUnitScope_Input, element), many = about.separate ? Int(about.mChannelsPerFrame) : 1, size = frames * Int(about.mBytesPerFrame), room = max(frames, Int(most)) * Int(about.mBytesPerFrame), list = AudioBufferList.allocate(maximumBuffers: many), data = UnsafeMutableRawPointer.allocate(byteCount: max(many * room, 1), alignment: 16)
    memset(data, 0, many * room); for i in 0..<many { list[i] = .init(mNumberChannels: about.separate ? 1 : about.mChannelsPerFrame, mDataByteSize: UInt32(size), mData: data + i * room) }
    var flags = AudioUnitRenderActionFlags(), status = noErr
    switch sources[element] ?? .none {
    case .none: status = kAudioUnitErr_NoConnection
    case .call(let call): status = call.inputProc?(call.inputProcRefCon ?? UnsafeMutableRawPointer(bitPattern: 8)!, &flags, at, element, UInt32(frames), list.unsafeMutablePointer) ?? kAudioUnitErr_NoConnection
    case .unit(let from, let output): status = Unit.of(from).render(&flags, at, output, UInt32(frames), list.unsafeMutablePointer)
    }
    if flags.contains(.unitRenderAction_OutputIsSilence) { for one in list { if let to = one.mData { memset(to, 0, Int(one.mDataByteSize)) } } }
    return (Channels(about, list), list, status, { free(list.unsafeMutablePointer); data.deallocate() })
  }
  func render(_ flags: inout AudioUnitRenderActionFlags, _ at: UnsafePointer<AudioTimeStamp>, _ bus: UInt32, _ frames: UInt32, _ out: UnsafeMutablePointer<AudioBufferList>) -> OSStatus {
    lock.lock(); defer { lock.unlock() }
    guard ready else { return kAudioUnitErr_Uninitialized }; guard frames <= most else { last = kAudioUnitErr_TooManyFramesToProcess; return last }; guard bus < elements[kAudioUnitScope_Output] ?? 1 else { return kAudioUnitErr_InvalidElement }
    let about = kind == kAudioUnitSubType_RemoteIO && bus == 0 || kind == kAudioUnitSubType_VoiceProcessingIO && bus == 0 || kind == kAudioUnitSubType_GenericOutput ? format(kAudioUnitScope_Input, 0) : format(kAudioUnitScope_Output, bus), list = UnsafeMutableAudioBufferListPointer(out), size = Int(frames) * Int(about.mBytesPerFrame)
    // Without memory of the caller's, the unit lends its own until the next time.
    if list.contains(where: { $0.mData == nil }) { let needed = max(size * list.count, 1); if needed > ownSize { own?.deallocate(); own = .allocate(byteCount: needed, alignment: 16); ownSize = needed }; for i in list.indices { list[i].mData = own! + i * size; list[i].mDataByteSize = UInt32(size); if list[i].mNumberChannels == 0 { list[i].mNumberChannels = about.separate ? 1 : about.mChannelsPerFrame } } }
    for i in list.indices { list[i].mDataByteSize = UInt32(size); memset(list[i].mData!, 0, size) }
    guard list.count == (about.separate ? Int(about.mChannelsPerFrame) : 1), let output = Channels(about, list) else { last = kAudio_ParamError; return last }
    if linked == nil { step(Int(frames)) }
    var before = flags.union(.unitRenderAction_PreRender); for one in notified { _ = one.inputProc?(one.inputProcRefCon ?? UnsafeMutableRawPointer(bitPattern: 8)!, &before, at, bus, frames, out) }
    last = make(output, Int(frames), at, bus)
    var after = flags.union(.unitRenderAction_PostRender); for one in notified { _ = one.inputProc?(one.inputProcRefCon ?? UnsafeMutableRawPointer(bitPattern: 8)!, &after, at, bus, frames, out) }
    return last
  }
  private func make(_ output: Channels, _ frames: Int, _ at: UnsafePointer<AudioTimeStamp>, _ bus: UInt32) -> OSStatus {
    let channels = output.starts.count
    if component.about.componentType == kAudioUnitType_MusicDevice {
      guard let synth else { return noErr }
      let many = min(2, channels), rate = format(kAudioUnitScope_Output, bus).mSampleRate, made = UnsafeMutablePointer<Float>.allocate(capacity: many * frames); defer { made.deallocate() }
      made.update(repeating: 0, count: many * frames); synth.render((0..<many).map { made + $0 * frames }, frames, rate); for c in 0..<many { for i in 0..<min(frames, output.frames) { output.write(Double(made[c * frames + i]), c, i) } }
      return noErr
    }
    if kind == kAudioUnitSubType_AudioFilePlayer { play(output, frames, at.pointee.mSampleTime); return noErr }
    if kind == kAudioUnitSubType_ScheduledSoundPlayer { return noErr }
    if bus == 1, elements[kAudioUnitScope_Output] == 2 {
      guard takesInput else { return noErr }
      var heard = [Float](repeating: 0, count: frames); simsound_microphone_read(&heard, UInt32(frames), Int64(at.pointee.mSampleTime), format(kAudioUnitScope_Output, 1).mSampleRate)
      for channel in 0..<channels { for i in 0..<min(frames, output.frames) { output.write(Double(heard[i]), channel, i) } }
      return noErr
    }
    if kind == kAudioUnitSubType_MatrixMixer { return matrix(output, frames, at, bus) }
    if component.about.componentType == kAudioUnitType_Mixer {
      var sum = Array(repeating: [Double](repeating: 0, count: frames), count: channels)
      for element in 0..<(elements[kAudioUnitScope_Input] ?? 1) {
        guard case let source = sources[element] ?? .none, parameter(kMultiChannelMixerParam_Enable, kAudioUnitScope_Input, element, 1) != 0 else { continue }
        if case .none = source { continue }
        let (input, _, status, done) = pull(element, frames, at); defer { done() }; guard status == noErr else { return status }; guard let input else { continue }
        let volume = parameter(kMultiChannelMixerParam_Volume, kAudioUnitScope_Input, element, 1), pan = parameter(kMultiChannelMixerParam_Pan, kAudioUnitScope_Input, element, 0), from = input.starts.count
        for channel in 0..<channels where from == 1 || channel < from {
          let side = channels == 2 && pan != 0 ? (channel == 0 ? min(1, 1 - pan) : min(1, 1 + pan)) : 1
          for i in 0..<min(frames, input.frames) { sum[channel][i] += input.read(from == 1 ? 0 : channel, i) * volume * side }
        }
      }
      let volume = parameter(kMultiChannelMixerParam_Volume, kAudioUnitScope_Output, bus, 1); for channel in 0..<channels { for i in 0..<frames { output.write(sum[channel][i] * volume, channel, i) } }
      return noErr
    }
    let from = format(kAudioUnitScope_Input, 0), to = kind == kAudioUnitSubType_AUConverter ? format(kAudioUnitScope_Output, 0) : { var same = from; same.mChannelsPerFrame = UInt32(channels); return same }()
    var rate = 1.0; if kind == kAudioUnitSubType_Varispeed, !bypassed { rate = max(0.25, min(4, Double(value(kVarispeedParam_PlaybackRate)) * pow(2, Double(linked == nil ? value(kVarispeedParam_PlaybackCents) : 0) / 1200))) }
    if from.mSampleRate != to.mSampleRate || rate != 1 {
      var faster = from; faster.mSampleRate *= rate
      if converters[0] == nil || converters[0]!.from.mSampleRate != faster.mSampleRate { converters[0] = Converter(faster, to) }
      guard let converter = converters[0] else { return kAudioUnitErr_FormatNotSupported }
      while converter.ready(ended: false) < frames { let wanted = Int((Double(frames - converter.ready(ended: false)) * converter.step).rounded(.up)) + 1, (input, _, status, done) = pull(0, wanted, at); defer { done() }; guard status == noErr else { return status }; guard let input else { return kAudioUnitErr_FormatNotSupported }; converter.take(input, wanted) }
      converter.put(output, 0, frames); return noErr
    }
    if !bypassed, kind == kAudioUnitSubType_NewTimePitch || kind == kAudioUnitSubType_AUiPodTimeOther {
      var status = noErr; if stretcher == nil { stretcher = Stretcher() }
      let made = stretcher!.run(Int(from.mChannelsPerFrame), frames, max(from.mSampleRate, 1), speed: Double(max(1 / 32, min(32, value(0)))), cents: Double(max(-2400, min(2400, value(1))))) { wanted in
        // Not more at once than the unit before may be asked for
        var all = Array(repeating: [Float](), count: Int(from.mChannelsPerFrame)), left = wanted, time = at.pointee; time.mSampleTime = asked
        while left > 0 { let many = min(left, Int(most)), (input, _, now, done) = pull(0, many, &time); defer { done() }; status = now; guard now == noErr, let input else { return nil }; for c in all.indices { for i in 0..<many { all[c].append(Float(input.read(min(c, input.starts.count - 1), i))) } }; left -= many; time.mSampleTime += Double(many) }
        asked = time.mSampleTime; return all
      }
      guard let made else { return status == noErr ? kAudioUnitErr_FormatNotSupported : status }
      for channel in 0..<channels { let source = made[min(channel, made.count - 1)]; for i in 0..<frames { output.write(Double(source[i]), channel, i) } }; return noErr
    }
    let (input, _, status, done) = pull(0, frames, at); defer { done() }; guard status == noErr, let input else { return status == noErr ? kAudioUnitErr_FormatNotSupported : status }
    if effect == nil { effect = Processor.make(kind) }
    guard !bypassed, let effect else {
      for channel in 0..<channels where input.starts.count == 1 || channel < input.starts.count { let source = input.starts.count == 1 ? 0 : channel; for i in 0..<min(frames, input.frames) { output.write(input.read(source, i), channel, i) } }
      return noErr
    }
    var sound = (0..<channels).map { channel -> [Float] in let source = input.starts.count == 1 ? 0 : channel; return source < input.starts.count ? (0..<frames).map { $0 < input.frames ? Float(input.read(source, $0)) : 0 } : .init(repeating: 0, count: frames) }
    effect.run(&sound, max(from.mSampleRate, 1)) { $0 == .max ? Double(bands) : Double(value($0)) }
    for channel in 0..<channels { for i in 0..<frames { output.write(Double(sound[channel][i]), channel, i) } }
    return noErr
  }
  private var asked = 0.0
  /// Every channel of every input goes to every output, as loud as the input, the output, the crossing and the whole together say.
  func levels() -> (inputs: Int, outputs: Int, [Float]) {
    let ins = (0..<(elements[kAudioUnitScope_Input] ?? 0)).reduce(0) { $0 + Int(format(kAudioUnitScope_Input, $1).mChannelsPerFrame) }, outs = (0..<(elements[kAudioUnitScope_Output] ?? 0)).reduce(0) { $0 + Int(format(kAudioUnitScope_Output, $1).mChannelsPerFrame) }
    var all: [Float] = []
    for i in 0...ins { for o in 0...outs { all.append(value(kMatrixMixerParam_Volume, i < ins && o < outs || i == ins && o == outs ? 0 : i < ins ? 1 : 2, i < ins && o < outs ? UInt32(i) << 16 | UInt32(o) : i < ins ? UInt32(i) : o < outs ? UInt32(o) : .max)) } }
    return (ins, outs, all)
  }
  private func matrix(_ output: Channels, _ frames: Int, _ at: UnsafePointer<AudioTimeStamp>, _ bus: UInt32) -> OSStatus {
    let (_, outs, all) = levels(), wide = outs + 1, first = (0..<bus).reduce(0) { $0 + Int(format(kAudioUnitScope_Output, $1).mChannelsPerFrame) }; var sum = Array(repeating: [Double](repeating: 0, count: frames), count: output.starts.count), row = 0
    for element in 0..<(elements[kAudioUnitScope_Input] ?? 0) {
      let many = Int(format(kAudioUnitScope_Input, element).mChannelsPerFrame), begin = row; row += many
      guard case let source = sources[element] ?? .none, value(kMatrixMixerParam_Enable, kAudioUnitScope_Input, element) != 0 else { continue }; if case .none = source { continue }
      let (input, _, status, done) = pull(element, frames, at); defer { done() }; guard status == noErr else { return status }; guard let input else { continue }
      for from in 0..<min(many, input.starts.count) { for to in sum.indices where first + to < outs {
        let loud = Double(all[(begin + from) * wide + first + to] * all[(begin + from) * wide + outs] * all[(all.count / wide - 1) * wide + first + to] * all[all.count - 1]); if loud != 0 { for i in 0..<min(frames, input.frames) { sum[to][i] += input.read(from, i) * loud } }
      } }
    }
    for to in sum.indices { for i in 0..<frames { output.write(sum[to][i], to, i) } }
    return noErr
  }
  private func play(_ output: Channels, _ frames: Int, _ now: Double) {
    if !begun { begun = true; if startsAt < 0 { startsAt = now } }
    var done = 0
    while done < frames, let region = regions.first {
      let file = SoundFile.of(region.mAudioFile), start = Int(region.mStartFrame), length = region.mFramesToPlay == .max ? max(0, file.packetCount - start) : min(Int(region.mFramesToPlay), max(0, file.packetCount - start)), all = length * (region.mLoopCount == .max ? 1 << 30 : Int(region.mLoopCount) + 1)
      guard length > 0, playing < all, let one = SampleFormat(file.about) else { var gone = regions.removeFirst(); playing = 0; gone.mCompletionProc?(gone.mCompletionProcUserData, &gone, noErr); continue }
      let many = min(frames - done, all - playing), size = file.packetSize, have = Int(file.about.mChannelsPerFrame)
      file.sound.withUnsafeBytes { raw in for i in 0..<many { let frame = raw.baseAddress! + (start + (playing + i) % length) * size; for channel in 0..<output.starts.count where have == 1 || channel < have { output.write(one.read(frame + (have == 1 ? 0 : channel) * one.bytes), channel, done + i) } } }
      done += many; playing += many
    }
  }
  /// The mixer asks an output that is running for sound, 10 ms at a time.
  private var voice: OpaquePointer?, time = AudioTimeStamp()
  func start() {
    let rate = max(format(kAudioUnitScope_Input, 0).mSampleRate, 8000); time.mSampleTime = 0; time.mFlags = [.sampleTimeValid, .hostTimeValid]; time.mRateScalar = 1
    if takesInput { simsound_microphone_prepare(format(kAudioUnitScope_Output, 1).mSampleRate) }
    let new = simsound_voice_start_with_rate({ context, out, frames, now in Unmanaged<Unit>.fromOpaque(context!).takeUnretainedValue().ask(out!, frames, UInt64(now)) }, Unmanaged.passRetained(self).toOpaque(), rate, min(most, UInt32(rate * 0.01)))
    lock.withLock { voice = new }
  }
  /// Called without the lock, which the mixer may be waiting for.
  func stop() {
    running = false
    guard let old = lock.withLock({ defer { voice = nil }; return voice }) else { return }
    simsound_voice_stop(old); Unmanaged.passUnretained(self).release()
  }
  private func ask(_ out: UnsafeMutablePointer<Float>, _ frames: UInt32, _ now: UInt64) {
    guard running else { return }
    var flags = AudioUnitRenderActionFlags(); time.mHostTime = now
    if takesInput, let call = inputCall { _ = call.inputProc?(call.inputProcRefCon ?? UnsafeMutableRawPointer(bitPattern: 8)!, &flags, &time, 1, frames, nil) }
    if gives, case let source = sources[0] ?? .none { if case .none = source {} else {
      let about = format(kAudioUnitScope_Input, 0)
      buffers(about, Int(frames)) { list in
        guard render(&flags, &time, 0, frames, list.unsafeMutablePointer) == noErr, let sound = Channels(about, list) else { return }
        let right = sound.starts.count > 1 ? 1 : 0; for i in 0..<Int(frames) { out[i * 2] = Float(sound.read(0, i)); out[i * 2 + 1] = Float(sound.read(right, i)) }
      }
    } }
    time.mSampleTime += Double(frames)
  }
}
public func AudioComponentInstanceNew(_ component: AudioComponent, _ out: UnsafeMutablePointer<AudioComponentInstance?>) -> OSStatus { out.pointee = OpaquePointer(Unmanaged.passRetained(Unit(Component.of(component))).toOpaque()); return noErr }
public func AudioComponentInstantiate(_ component: AudioComponent, _ options: AudioComponentInstantiationOptions, _ done: @escaping (AudioComponentInstance?, OSStatus) -> Void) { var made: AudioComponentInstance?; let status = AudioComponentInstanceNew(component, &made); nonisolated(unsafe) let done = done, one = made; DispatchQueue.global().async { done(one, status) } }
@discardableResult public func AudioComponentInstanceDispose(_ unit: AudioComponentInstance) -> OSStatus { Unit.of(unit).stop(); Unmanaged<Unit>.fromOpaque(UnsafeRawPointer(unit)).release(); return noErr }
public func AudioComponentInstanceGetComponent(_ unit: AudioComponentInstance) -> AudioComponent? { Unit.of(unit).component.id }
@discardableResult public func AudioUnitInitialize(_ unit: AudioUnit) -> OSStatus { Unit.of(unit).ready = true; return noErr }
@discardableResult public func AudioUnitUninitialize(_ unit: AudioUnit) -> OSStatus { let one = Unit.of(unit); one.stop(); one.ready = false; return noErr }
@discardableResult public func AudioUnitReset(_ unit: AudioUnit, _ scope: AudioUnitScope, _ element: AudioUnitElement) -> OSStatus { let one = Unit.of(unit); one.lock.withLock { one.synth?.reset(); one.converters = [:]; one.effect = nil; one.stretcher = nil; one.regions = []; one.playing = 0; one.begun = false }; return noErr }
public func AudioUnitRender(_ unit: AudioUnit, _ flags: UnsafeMutablePointer<AudioUnitRenderActionFlags>?, _ at: UnsafePointer<AudioTimeStamp>, _ bus: UInt32, _ frames: UInt32, _ out: UnsafeMutablePointer<AudioBufferList>) -> OSStatus { var own = flags?.pointee ?? []; let status = Unit.of(unit).render(&own, at, bus, frames, out); flags?.pointee = own; return status }
/// Core Audio asks for a time that starts at zero.
@discardableResult public func AudioOutputUnitStart(_ unit: AudioUnit) -> OSStatus {
  let one = Unit.of(unit); guard one.component.about.componentType == kAudioUnitType_Output, one.kind != kAudioUnitSubType_GenericOutput else { return kAudioUnitErr_InvalidProperty }; guard one.ready else { return kAudioUnitErr_Uninitialized }; guard !one.running else { return noErr }
  one.running = true; one.start(); one.changed(kAudioOutputUnitProperty_IsRunning, 0, 0); return noErr
}
@discardableResult public func AudioOutputUnitStop(_ unit: AudioUnit) -> OSStatus { let one = Unit.of(unit); guard one.running else { return noErr }; one.stop(); one.changed(kAudioOutputUnitProperty_IsRunning, 0, 0); return noErr }

public func AudioUnitSetProperty(_ unit: AudioUnit, _ property: AudioUnitPropertyID, _ scope: AudioUnitScope, _ element: AudioUnitElement, _ data: UnsafeRawPointer?, _ size: UInt32) -> OSStatus {
  let one = Unit.of(unit), key = Unit.Key(id: 0, scope: scope, element: element); one.lock.lock(); defer { one.lock.unlock() }
  func value<T>(_ type: T.Type) -> T? { Int(size) >= MemoryLayout<T>.size ? data?.load(as: T.self) : nil }
  let bad = kAudioUnitErr_InvalidPropertyValue
  switch property {
  case kAudioUnitProperty_StreamFormat: guard scope <= 2 else { return kAudioUnitErr_InvalidScope }; guard element < one.elements[scope] ?? 1 else { return kAudioUnitErr_InvalidElement }; guard let new = value(AudioStreamBasicDescription.self), new.mChannelsPerFrame > 0, SampleFormat(new) != nil else { return kAudioUnitErr_FormatNotSupported }; one.formats[key] = new
    // Effects have the same format on both sides.
    if one.component.about.componentType == kAudioUnitType_Effect { one.formats[.init(id: 0, scope: 1, element: element)] = new; one.formats[.init(id: 0, scope: 2, element: element)] = new }
    one.converters = [:]
  case kAudioUnitProperty_SampleRate: guard let rate = value(Double.self) else { return bad }; var new = one.format(scope, element); new.mSampleRate = rate; one.formats[key] = new
  case kAudioUnitProperty_SetRenderCallback: guard let call = value(AURenderCallbackStruct.self) else { return bad }; guard element < one.elements[kAudioUnitScope_Input] ?? 1 else { return kAudioUnitErr_InvalidElement }; one.sources[element] = call.inputProc == nil ? Unit.Source.none : .call(call)
  case kAudioUnitProperty_MakeConnection: guard let made = value(AudioUnitConnection.self) else { return bad }; one.sources[made.destInputNumber] = made.sourceAudioUnit.map { .unit($0, made.sourceOutputNumber) } ?? Unit.Source.none; if let from = made.sourceAudioUnit { one.formats[.init(id: 0, scope: 1, element: made.destInputNumber)] = Unit.of(from).format(kAudioUnitScope_Output, made.sourceOutputNumber) }
  case kAudioUnitProperty_MaximumFramesPerSlice: guard let most = value(UInt32.self) else { return bad }; one.most = most
  case kAudioUnitProperty_ElementCount: guard let many = value(UInt32.self) else { return bad }; guard one.component.about.componentType == kAudioUnitType_Mixer, scope == 1 else { return kAudioUnitErr_PropertyNotWritable }; one.elements[scope] = many
  case kAudioOutputUnitProperty_EnableIO: guard let on = value(UInt32.self) else { return bad }; if scope == 1, element == 1 { one.takesInput = on != 0 } else if scope == 2, element == 0 { one.gives = on != 0 } else { return kAudioUnitErr_InvalidElement }
  case kAudioOutputUnitProperty_SetInputCallback: guard let call = value(AURenderCallbackStruct.self) else { return bad }; one.inputCall = call
  case kAudioUnitProperty_ScheduledFileIDs: return noErr
  case kAudioUnitProperty_ScheduledFileRegion: guard let region = value(ScheduledAudioFileRegion.self) else { return bad }; one.regions.append(region)
  case kAudioUnitProperty_ScheduleStartTimeStamp: guard let at = value(AudioTimeStamp.self) else { return bad }; one.startsAt = at.mSampleTime
  case kAUNBandEQProperty_NumberOfBands where one.kind == kAudioUnitSubType_NBandEQ: guard let many = value(UInt32.self), many > 0, many <= 64 else { return bad }; one.use(bands: Int(many))
  case kAudioUnitProperty_MatrixLevels where one.kind == kAudioUnitSubType_MatrixMixer:
    let (ins, outs, all) = one.levels(); guard let data, Int(size) >= all.count * 4 else { return bad }; let new = data.assumingMemoryBound(to: Float32.self)
    for i in 0...ins { for o in 0...outs { one.parameters[.init(id: 0, scope: i < ins && o < outs || i == ins && o == outs ? 0 : i < ins ? 1 : 2, element: i < ins && o < outs ? UInt32(i) << 16 | UInt32(o) : i < ins ? UInt32(i) : o < outs ? UInt32(o) : .max)] = new[i * (outs + 1) + o] } }
  case kAudioUnitProperty_ParameterList, kAudioUnitProperty_ParameterInfo, kAudioUnitProperty_TailTime, kAudioUnitProperty_MatrixDimensions, kAUNBandEQProperty_MaxNumberOfBands, kAudioOutputUnitProperty_IsRunning, kAudioUnitProperty_Latency, kAudioUnitProperty_SupportedNumChannels, kAudioOutputUnitProperty_HasIO, kAudioUnitProperty_LastRenderError: return kAudioUnitErr_PropertyNotWritable
  // An instrument's sounds: the bank to choose from, one instrument of a bank, or files
  case kMusicDeviceProperty_SoundBankURL where one.synth != nil: guard let url = value(Unmanaged<CFURL>.self)?.takeUnretainedValue() else { return bad }; let status = one.synth!.use(bank: url as URL); guard status == noErr else { return status }
  case kAUSamplerProperty_LoadInstrument where one.synth != nil:
    guard let what = value(AUSamplerInstrumentData.self) else { return bad }; let url = what.fileURL.takeUnretainedValue() as URL
    let status = what.instrumentType == UInt8(kInstrumentType_SF2Preset) ? one.synth!.load(url, program: Int(what.presetID), msb: Int(what.bankMSB), lsb: Int(what.bankLSB)) : one.synth!.load(any: url); guard status == noErr else { return status }
  case kAUSamplerProperty_LoadPresetFromBank where one.synth != nil:
    guard let what = value(AUSamplerBankPresetData.self) else { return bad }; let status = one.synth!.load(what.bankURL.takeUnretainedValue() as URL, program: Int(what.presetID), msb: Int(what.bankMSB), lsb: Int(what.bankLSB)); guard status == noErr else { return status }
  case kAUSamplerProperty_LoadAudioFiles where one.synth != nil:
    guard let all = value(Unmanaged<CFArray>.self)?.takeUnretainedValue() as? [Any] else { return bad }; let status = one.synth!.load(files: all.compactMap { $0 as? URL }); guard status == noErr else { return status }
  case kAUMIDISynthProperty_EnablePreload where one.synth != nil: break
  case kAudioUnitProperty_ClassInfo where one.synth != nil:
    guard let all = value(Unmanaged<CFPropertyList>.self)?.takeUnretainedValue() as? [String: Any] else { return bad }; if all["Instrument"] != nil { let status = one.synth!.load(preset: all); guard status == noErr else { return status } }
  default: guard let data, property < 4000 else { return kAudioUnitErr_InvalidProperty }; one.other[.init(id: property, scope: scope, element: element)] = Data(bytes: data, count: Int(size)); if property == kAudioUnitProperty_BypassEffect { one.linked?.set(simBypass, (value(UInt32.self) ?? 0) == 0 ? 0 : 1) }
  }
  one.changed(property, scope, element); return noErr
}
public func AudioUnitGetPropertyInfo(_ unit: AudioUnit, _ property: AudioUnitPropertyID, _ scope: AudioUnitScope, _ element: AudioUnitElement, _ size: UnsafeMutablePointer<UInt32>?, _ writable: UnsafeMutablePointer<DarwinBoolean>?) -> OSStatus {
  switch property {
  case kAudioUnitProperty_StreamFormat: size?.pointee = 40; writable?.pointee = true
  case kAudioUnitProperty_SampleRate: size?.pointee = 8; writable?.pointee = true
  case kAudioUnitProperty_Latency, kAudioUnitProperty_TailTime: size?.pointee = 8; writable?.pointee = false
  case kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitProperty_ElementCount, kAudioOutputUnitProperty_EnableIO: size?.pointee = 4; writable?.pointee = true
  case kAudioOutputUnitProperty_IsRunning, kAudioOutputUnitProperty_HasIO, kAudioUnitProperty_LastRenderError: size?.pointee = 4; writable?.pointee = false
  case kAudioUnitProperty_ParameterList: size?.pointee = scope == 0 ? UInt32(Unit.of(unit).knobs.count * 4) : 0; writable?.pointee = false
  case kAudioUnitProperty_ParameterInfo: size?.pointee = UInt32(MemoryLayout<AudioUnitParameterInfo>.size); writable?.pointee = false
  case kAudioUnitProperty_BypassEffect: size?.pointee = 4; writable?.pointee = true
  case kAUNBandEQProperty_NumberOfBands where Unit.of(unit).kind == kAudioUnitSubType_NBandEQ: size?.pointee = 4; writable?.pointee = true
  case kAUNBandEQProperty_MaxNumberOfBands where Unit.of(unit).kind == kAudioUnitSubType_NBandEQ: size?.pointee = 4; writable?.pointee = false
  case kAudioUnitProperty_MatrixLevels where Unit.of(unit).kind == kAudioUnitSubType_MatrixMixer: size?.pointee = UInt32(Unit.of(unit).levels().2.count * 4); writable?.pointee = true
  case kAudioUnitProperty_MatrixDimensions where Unit.of(unit).kind == kAudioUnitSubType_MatrixMixer: size?.pointee = 8; writable?.pointee = false
  default: guard let known = Unit.of(unit).other[.init(id: property, scope: scope, element: element)] else { return kAudioUnitErr_InvalidProperty }; size?.pointee = UInt32(known.count); writable?.pointee = true
  }
  return noErr
}
public func AudioUnitGetProperty(_ unit: AudioUnit, _ property: AudioUnitPropertyID, _ scope: AudioUnitScope, _ element: AudioUnitElement, _ out: UnsafeMutableRawPointer, _ size: UnsafeMutablePointer<UInt32>) -> OSStatus {
  let one = Unit.of(unit), bad = kAudioUnitErr_InvalidPropertyValue; one.lock.lock(); defer { one.lock.unlock() }
  switch property {
  case kAudioUnitProperty_StreamFormat: guard element < one.elements[scope] ?? 1 else { return kAudioUnitErr_InvalidElement }; return give(one.format(scope, element), size, out, bad)
  case kAudioUnitProperty_SampleRate: return give(one.format(scope, element).mSampleRate, size, out, bad)
  case kAudioUnitProperty_Latency: return give(0.0, size, out, bad)
  case kAudioUnitProperty_TailTime: return give((one.effect ?? Processor.make(one.kind))?.tail { Double(one.value($0)) } ?? 0, size, out, bad)
  case kAudioUnitProperty_ParameterList: return give(scope == 0 ? one.knobs.map(\.id).withUnsafeBytes { Data($0) } : Data(), size, out, bad)
  case kAudioUnitProperty_ParameterInfo:
    guard scope == 0, let knob = one.knobs.first(where: { $0.id == element }) else { return kAudioUnitErr_InvalidElement }
    var info = AudioUnitParameterInfo(); info.cfNameString = .passRetained(knob.title as NSString); info.unit = knob.unit; info.minValue = knob.least; info.maxValue = knob.most; info.defaultValue = knob.normal
    info.flags = knob.readsOnly ? [.flag_IsReadable, .flag_HasCFNameString, .flag_CFNameRelease] : [.flag_IsReadable, .flag_IsWritable, .flag_HasCFNameString, .flag_CFNameRelease, .flag_CanRamp]; return give(info, size, out, bad)
  case kAudioUnitProperty_BypassEffect: return give(UInt32(one.bypassed ? 1 : 0), size, out, bad)
  case kAUNBandEQProperty_NumberOfBands where one.kind == kAudioUnitSubType_NBandEQ: return give(UInt32(one.bands), size, out, bad)
  case kAUNBandEQProperty_MaxNumberOfBands where one.kind == kAudioUnitSubType_NBandEQ: return give(UInt32(64), size, out, bad)
  case kAudioUnitProperty_MatrixLevels where one.kind == kAudioUnitSubType_MatrixMixer: return give(one.levels().2.withUnsafeBytes { Data($0) }, size, out, bad)
  case kAudioUnitProperty_MatrixDimensions where one.kind == kAudioUnitSubType_MatrixMixer: let (ins, outs, _) = one.levels(); return give((UInt32(ins), UInt32(outs)), size, out, bad)
  case kAudioUnitProperty_MaximumFramesPerSlice: return give(one.most, size, out, bad)
  case kAudioUnitProperty_ElementCount: return give(one.elements[scope] ?? 0, size, out, bad)
  case kAudioOutputUnitProperty_EnableIO: return give(UInt32(scope == 1 ? (one.takesInput ? 1 : 0) : (one.gives ? 1 : 0)), size, out, bad)
  case kAudioOutputUnitProperty_IsRunning: return give(UInt32(one.running ? 1 : 0), size, out, bad)
  case kAudioOutputUnitProperty_HasIO: return give(UInt32(1), size, out, bad)
  case kAudioUnitProperty_LastRenderError: let last = one.last; one.last = noErr; return give(last, size, out, bad)
  case kAudioUnitProperty_CurrentPlayTime: var at = AudioTimeStamp(); at.mSampleTime = one.begun ? Double(one.playing) : -1; at.mFlags = .sampleTimeValid; return give(at, size, out, bad)
  default: return one.other[.init(id: property, scope: scope, element: element)].map { give($0, size, out, bad) } ?? kAudioUnitErr_InvalidProperty
  }
}
@discardableResult public func AudioUnitSetParameter(_ unit: AudioUnit, _ id: AudioUnitParameterID, _ scope: AudioUnitScope, _ element: AudioUnitElement, _ value: AudioUnitParameterValue, _ offset: UInt32) -> OSStatus { let one = Unit.of(unit); one.lock.withLock { if offset > 0 || !one.ramps.isEmpty { one.ramps.add(.init(id: id, scope: scope, element: element, start: Int(offset), length: 0, from: nil, to: value)) }; if offset == 0 { one.set(id, scope, element, value) } }; return noErr }
public func AudioUnitScheduleParameters(_ unit: AudioUnit, _ events: UnsafePointer<AudioUnitParameterEvent>, _ count: UInt32) -> OSStatus {
  let one = Unit.of(unit); one.lock.withLock { for i in 0..<Int(count) { let e = events[i]; switch e.eventType {
  case .parameterEvent_Ramped: let r = e.eventValues.ramp; one.ramps.add(.init(id: e.parameter, scope: e.scope, element: e.element, start: Int(r.startBufferOffset), length: Int(r.durationInFrames), from: r.startValue, to: r.endValue))
  default: let now = e.eventValues.immediate; one.ramps.add(.init(id: e.parameter, scope: e.scope, element: e.element, start: Int(now.bufferOffset), length: 0, from: nil, to: now.value))
  } } }; return noErr
}
/// Moves a parameter from what it is to another value.
func ramp(_ unit: AudioUnit, _ id: AudioUnitParameterID, _ scope: AudioUnitScope, _ element: AudioUnitElement, to value: Float, start: Int, length: Int) { let one = Unit.of(unit); one.lock.withLock { one.ramps.add(.init(id: id, scope: scope, element: element, start: start, length: length, from: nil, to: value)) } }
/// For a node of the audio engine, before it renders: what glides moves on.
@_spi(Simulator) public func simStep(_ unit: AudioUnit, _ frames: Int) { let one = Unit.of(unit); one.lock.withLock { one.step(frames) } }
public func AudioUnitGetParameter(_ unit: AudioUnit, _ id: AudioUnitParameterID, _ scope: AudioUnitScope, _ element: AudioUnitElement, _ out: UnsafeMutablePointer<AudioUnitParameterValue>) -> OSStatus {
  let one = Unit.of(unit); out.pointee = one.lock.withLock { one.value(id, scope, element) }; return noErr
}
@discardableResult public func AudioUnitAddPropertyListener(_ unit: AudioUnit, _ property: AudioUnitPropertyID, _ call: @escaping AudioUnitPropertyListenerProc, _ user: UnsafeMutableRawPointer?) -> OSStatus { Unit.of(unit).listeners.append((property, call, user ?? UnsafeMutableRawPointer(bitPattern: 8)!)); return noErr }
@discardableResult public func AudioUnitRemovePropertyListenerWithUserData(_ unit: AudioUnit, _ property: AudioUnitPropertyID, _ call: @escaping AudioUnitPropertyListenerProc, _ user: UnsafeMutableRawPointer?) -> OSStatus { Unit.of(unit).listeners.removeAll { $0.0 == property && $0.2 == user ?? UnsafeMutableRawPointer(bitPattern: 8)! }; return noErr }
@discardableResult public func AudioUnitAddRenderNotify(_ unit: AudioUnit, _ call: @escaping AURenderCallback, _ user: UnsafeMutableRawPointer?) -> OSStatus { let one = Unit.of(unit); one.lock.withLock { one.notified.append(.init(inputProc: call, inputProcRefCon: user)) }; return noErr }
@discardableResult public func AudioUnitRemoveRenderNotify(_ unit: AudioUnit, _ call: @escaping AURenderCallback, _ user: UnsafeMutableRawPointer?) -> OSStatus { let one = Unit.of(unit); one.lock.withLock { one.notified.removeAll { $0.inputProcRefCon == user } }; return noErr }
@discardableResult public func MusicDeviceMIDIEvent(_ unit: AudioUnit, _ status: UInt32, _ data1: UInt32, _ data2: UInt32, _ offset: UInt32) -> OSStatus { let one = Unit.of(unit), (a, b, c) = (UInt8(truncatingIfNeeded: status), UInt8(truncatingIfNeeded: data1), UInt8(truncatingIfNeeded: data2)); if let midi = one.midi { midi(a, b, c, Int(offset)) } else { one.synth?.event(a, b, c, offset: Int(offset)) }; return noErr }
@discardableResult public func MusicDeviceSysEx(_ unit: AudioUnit, _ data: UnsafePointer<UInt8>, _ count: UInt32) -> OSStatus { noErr }

/// The number that stands for kAudioUnitProperty_BypassEffect here.
@_spi(Simulator) public let simBypass = UInt32.max - 1
/// For the audio engine: a unit that stands for a node, whose parameters and notes belong to the node.
@_spi(Simulator) public func simLink(_ unit: AudioUnit, get: @escaping (UInt32) -> Float?, set: @escaping (UInt32, Float) -> Void, midi: ((UInt8, UInt8, UInt8, Int) -> Void)? = nil, synth: Synth? = nil) { let one = Unit.of(unit); one.lock.withLock { one.linked = .init(get: get, set: set); one.midi = midi; one.synth = synth } }
/// Whether the component is one of this list, and what it is called.
@_spi(Simulator) public func simComponents() -> [(about: AudioComponentDescription, name: String)] { Component.all.map { ($0.about, $0.name) } }

// MARK: Graphs

public typealias AUGraph = OpaquePointer
public typealias AUNode = Int32
final class Graph {
  var nodes: [AUNode: (AudioComponentDescription, AudioUnit?)] = [:], next: AUNode = 1, links: [(AUNode, UInt32, AUNode, UInt32)] = [], calls: [(AUNode, UInt32, AURenderCallbackStruct)] = [], opened = false, ready = false, running = false
  static func of(_ id: AUGraph) -> Graph { Unmanaged<Graph>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  func connect() {
    for (from, output, to, input) in links { if let source = nodes[from]?.1, let target = nodes[to]?.1 { var made = AudioUnitConnection(sourceAudioUnit: source, sourceOutputNumber: output, destInputNumber: input); _ = AudioUnitSetProperty(target, kAudioUnitProperty_MakeConnection, kAudioUnitScope_Input, input, &made, UInt32(MemoryLayout<AudioUnitConnection>.size)) } }
    for (node, input, call) in calls { if let unit = nodes[node]?.1 { var call = call; _ = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, input, &call, UInt32(MemoryLayout<AURenderCallbackStruct>.size)) } }
  }
  var output: AudioUnit? { nodes.values.first { $0.0.componentType == kAudioUnitType_Output }?.1 }
}
func simInstrument(_ id: AUGraph, _ node: AUNode) -> AudioUnit? { let nodes = Graph.of(id).nodes; return (nodes[node] ?? nodes.sorted { $0.key < $1.key }.first { $0.value.0.componentType == kAudioUnitType_MusicDevice }?.value)?.1 }
public func NewAUGraph(_ out: UnsafeMutablePointer<AUGraph?>) -> OSStatus { out.pointee = OpaquePointer(Unmanaged.passRetained(Graph()).toOpaque()); return noErr }
@discardableResult public func DisposeAUGraph(_ id: AUGraph) -> OSStatus { AUGraphClose(id); Unmanaged<Graph>.fromOpaque(UnsafeRawPointer(id)).release(); return noErr }
public func AUGraphAddNode(_ id: AUGraph, _ about: UnsafePointer<AudioComponentDescription>, _ out: UnsafeMutablePointer<AUNode>) -> OSStatus {
  let graph = Graph.of(id); if about.pointee.componentType == kAudioUnitType_Output, graph.nodes.values.contains(where: { $0.0.componentType == kAudioUnitType_Output }) { return kAUGraphErr_OutputNodeErr }
  var unit: AudioUnit?; if graph.opened { guard let found = AudioComponentFindNext(nil, about) else { return kAUGraphErr_InvalidAudioUnit }; _ = AudioComponentInstanceNew(found, &unit) }
  graph.nodes[graph.next] = (about.pointee, unit); out.pointee = graph.next; graph.next += 1; return noErr
}
public func AUGraphRemoveNode(_ id: AUGraph, _ node: AUNode) -> OSStatus { let graph = Graph.of(id); guard let gone = graph.nodes.removeValue(forKey: node) else { return kAUGraphErr_NodeNotFound }; graph.links.removeAll { $0.0 == node || $0.2 == node }; graph.calls.removeAll { $0.0 == node }; if let unit = gone.1 { AudioComponentInstanceDispose(unit) }; return noErr }
public func AUGraphGetNodeCount(_ id: AUGraph, _ out: UnsafeMutablePointer<UInt32>) -> OSStatus { out.pointee = UInt32(Graph.of(id).nodes.count); return noErr }
public func AUGraphGetIndNode(_ id: AUGraph, _ index: UInt32, _ out: UnsafeMutablePointer<AUNode>) -> OSStatus { let all = Graph.of(id).nodes.keys.sorted(); guard index < all.count else { return kAUGraphErr_NodeNotFound }; out.pointee = all[Int(index)]; return noErr }
public func AUGraphNodeInfo(_ id: AUGraph, _ node: AUNode, _ about: UnsafeMutablePointer<AudioComponentDescription>?, _ unit: UnsafeMutablePointer<AudioUnit?>?) -> OSStatus { guard let one = Graph.of(id).nodes[node] else { return kAUGraphErr_NodeNotFound }; about?.pointee = one.0; unit?.pointee = one.1; return noErr }
public func AUGraphConnectNodeInput(_ id: AUGraph, _ from: AUNode, _ output: UInt32, _ to: AUNode, _ input: UInt32) -> OSStatus { let graph = Graph.of(id); guard graph.nodes[from] != nil, graph.nodes[to] != nil else { return kAUGraphErr_NodeNotFound }; graph.links.removeAll { $0.2 == to && $0.3 == input }; graph.links.append((from, output, to, input)); if graph.ready { graph.connect() }; return noErr }
public func AUGraphDisconnectNodeInput(_ id: AUGraph, _ node: AUNode, _ input: UInt32) -> OSStatus { let graph = Graph.of(id); graph.links.removeAll { $0.2 == node && $0.3 == input }; graph.calls.removeAll { $0.0 == node && $0.1 == input }; if let unit = graph.nodes[node]?.1 { var none = AURenderCallbackStruct(); _ = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, 1, input, &none, UInt32(MemoryLayout<AURenderCallbackStruct>.size)) }; return noErr }
public func AUGraphSetNodeInputCallback(_ id: AUGraph, _ node: AUNode, _ input: UInt32, _ call: UnsafePointer<AURenderCallbackStruct>) -> OSStatus { let graph = Graph.of(id); guard graph.nodes[node] != nil else { return kAUGraphErr_NodeNotFound }; graph.calls.removeAll { $0.0 == node && $0.1 == input }; graph.calls.append((node, input, call.pointee)); if graph.opened { graph.connect() }; return noErr }
@discardableResult public func AUGraphClearConnections(_ id: AUGraph) -> OSStatus { Graph.of(id).links = []; return noErr }
@discardableResult public func AUGraphUpdate(_ id: AUGraph, _ done: UnsafeMutablePointer<DarwinBoolean>?) -> OSStatus { Graph.of(id).connect(); done?.pointee = true; return noErr }
public func AUGraphOpen(_ id: AUGraph) -> OSStatus {
  let graph = Graph.of(id); guard !graph.opened else { return noErr }
  for (node, one) in graph.nodes { var about = one.0, unit: AudioUnit?; guard let found = AudioComponentFindNext(nil, &about) else { return kAUGraphErr_InvalidAudioUnit }; _ = AudioComponentInstanceNew(found, &unit); graph.nodes[node]!.1 = unit }
  graph.opened = true; graph.connect(); return noErr
}
@discardableResult public func AUGraphClose(_ id: AUGraph) -> OSStatus { let graph = Graph.of(id); AUGraphStop(id); for (node, one) in graph.nodes { if let unit = one.1 { AudioComponentInstanceDispose(unit) }; graph.nodes[node]!.1 = nil }; graph.opened = false; graph.ready = false; return noErr }
public func AUGraphInitialize(_ id: AUGraph) -> OSStatus { let graph = Graph.of(id); guard graph.opened else { return kAudioUnitErr_Uninitialized }; graph.connect(); for one in graph.nodes.values { if let unit = one.1 { AudioUnitInitialize(unit) } }; graph.ready = true; return noErr }
@discardableResult public func AUGraphUninitialize(_ id: AUGraph) -> OSStatus { let graph = Graph.of(id); AUGraphStop(id); for one in graph.nodes.values { if let unit = one.1 { AudioUnitUninitialize(unit) } }; graph.ready = false; return noErr }
@discardableResult public func AUGraphStart(_ id: AUGraph) -> OSStatus { let graph = Graph.of(id); guard graph.ready else { return kAudioUnitErr_Uninitialized }; guard let unit = graph.output else { return kAUGraphErr_OutputNodeErr }; graph.running = true; return AudioOutputUnitStart(unit) }
@discardableResult public func AUGraphStop(_ id: AUGraph) -> OSStatus { let graph = Graph.of(id); guard graph.running, let unit = graph.output else { return noErr }; graph.running = false; return AudioOutputUnitStop(unit) }
public func AUGraphIsRunning(_ id: AUGraph, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { out.pointee = DarwinBoolean(Graph.of(id).running); return noErr }
public func AUGraphIsOpen(_ id: AUGraph, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { out.pointee = DarwinBoolean(Graph.of(id).opened); return noErr }
public func AUGraphIsInitialized(_ id: AUGraph, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { out.pointee = DarwinBoolean(Graph.of(id).ready); return noErr }
