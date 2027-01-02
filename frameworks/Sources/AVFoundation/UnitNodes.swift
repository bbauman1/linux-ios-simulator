@_spi(Simulator) import AudioToolbox
import Foundation

// Audio units as nodes of an engine. A node of ours, such as AVAudioUnitDelay, has a unit whose parameters are the node's own; other units render themselves.

/// Runs a unit of AudioToolbox between the nodes before and after it.
final class Host: @unchecked Sendable {
  let unit: AudioUnit; private(set) var about: AudioComponentDescription
  /// An app's own class. Its parameters stand in `unit` for whoever uses the C functions.
  let own: AUAudioUnit?
  /// What the unit may ask for while it renders.
  private var now: (node: AVAudioNode, rate: Double, round: Round)?, pulls = [UInt32: UInt64](), set: [Double] = [], frame = 0.0, block: AURenderBlock?
  init?(_ about: AudioComponentDescription) {
    var about = about, made: AudioUnit?; guard let found = AudioComponentFindNext(nil, &about), AudioComponentInstanceNew(found, &made) == noErr, let made else { return nil }
    unit = made; own = nil; self.about = about; _ = AudioComponentGetDescription(found, &self.about)
  }
  init(_ about: AudioComponentDescription, _ own: AUAudioUnit) {
    var plain = AVAudioNode.about(kAudioUnitType_Effect, kAudioUnitSubType_AUiPodEQ), made: AudioUnit?; _ = AudioComponentInstanceNew(AudioComponentFindNext(nil, &plain)!, &made); unit = made!; self.about = about; self.own = own
    simLink(unit, get: { [weak own] id in id == simBypass ? own.map { $0.shouldBypassEffect ? 1 : 0 } : own?.parameterTree?.parameter(withAddress: AUParameterAddress(id))?.value }, set: { [weak own] in if $0 == simBypass { own?.shouldBypassEffect = $1 != 0 } else { own?.parameterTree?.parameter(withAddress: AUParameterAddress($0))?.value = $1 } },
            midi: { [weak own] (status: UInt8, one: UInt8, two: UInt8, offset: Int) in let short = status >> 4 == 12 || status >> 4 == 13; own?.scheduleMIDIEventBlock?(AUEventSampleTimeImmediate + Int64(offset), 0, short ? 2 : 3, [status, one, two]) })
  }
  deinit { AudioComponentInstanceDispose(unit) }
  func put<T>(_ property: AudioUnitPropertyID, _ scope: AudioUnitScope, _ element: UInt32, _ value: T) { var value = value; _ = AudioUnitSetProperty(unit, property, scope, element, &value, UInt32(MemoryLayout<T>.size)) }
  func count(_ scope: AudioUnitScope) -> Int { if let own { return scope == kAudioUnitScope_Input ? own.inputBusses.count : own.outputBusses.count }; var many: UInt32 = 0, size: UInt32 = 4; return AudioUnitGetProperty(unit, kAudioUnitProperty_ElementCount, scope, 0, &many, &size) == noErr ? Int(many) : 1 }
  func reset() { own?.reset(); AudioUnitReset(unit, kAudioUnitScope_Global, 0) }
  private static func floats(_ rate: Double, _ channels: Int) -> AudioStreamBasicDescription { .init(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsNonInterleaved, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: UInt32(channels), mBitsPerChannel: 32, mReserved: 0) }
  private func prepare(_ node: AVAudioNode, _ bus: Int, _ channels: Int, _ rate: Double, _ round: Round) {
    let links = (0..<count(kAudioUnitScope_Input)).map { node.link($0, round) }, wanted = [rate, Double(bus), Double(channels)] + links.map { Double($0.map { $0.from.width($0.bus) } ?? 0) }
    guard wanted != set else { return }; set = wanted
    if let own {
      // Only what is allocated is freed: units such as AudioKit's don't expect more.
      if own.renderResourcesAllocated { own.deallocateRenderResources() }; own.maximumFramesToRender = max(own.maximumFramesToRender, 4800)
      if bus < own.outputBusses.count { own.outputBusses[bus]._format = Self.floats(rate, channels) }
      for (i, link) in links.enumerated() where i < own.inputBusses.count { if let link { own.inputBusses[i]._format = Self.floats(rate, link.from.width(link.bus)) } }
      do { try own.allocateRenderResources(); block = own.renderBlock } catch { block = nil }; return
    }
    AudioUnitUninitialize(unit); put(kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitScope_Global, 0, UInt32(1 << 18)); put(kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, UInt32(bus), Self.floats(rate, channels))
    for (i, link) in links.enumerated() {
      if let link { put(kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, UInt32(i), Self.floats(rate, link.from.width(link.bus))) }
      let ask: AURenderCallback = { user, _, _, element, frames, list in Unmanaged<Host>.fromOpaque(user).takeUnretainedValue().give(element, Int(frames), list) }
      put(kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, UInt32(i), AURenderCallbackStruct(inputProc: link == nil ? nil : ask, inputProcRefCon: Unmanaged.passUnretained(self).toOpaque()))
    }
    // An effect has one format for both sides; the block takes over whatever comes out.
    AudioUnitInitialize(unit)
  }
  private func give(_ element: UInt32, _ frames: Int, _ list: UnsafeMutablePointer<AudioBufferList>?) -> OSStatus {
    guard let now, let list, let link = now.node.link(Int(element), now.round) else { return kAudioUnitErr_NoConnection }
    // Asked twice in one round, the nodes before give what comes next, not the same again.
    let again = pulls[element, default: 0]; pulls[element] = again + 1
    let heard = link.pull(frames, now.rate, Round(graph: now.round.graph, number: now.round.number | again << 48, host: now.round.host))
    for (c, buffer) in UnsafeMutableAudioBufferListPointer(list).enumerated() { 
      guard !heard.channels.isEmpty else { continue }; let from = heard.channels[min(c, heard.channels.count - 1)]
      // Without memory of the unit's, it gets a look at ours.
      if let to = buffer.mData { memcpy(to, from, frames * 4) } else { UnsafeMutableAudioBufferListPointer(list)[c].mData = UnsafeMutableRawPointer(from) }; UnsafeMutableAudioBufferListPointer(list)[c].mDataByteSize = UInt32(frames * 4)
    }
    return noErr
  }
  func render(_ node: AVAudioNode, _ bus: Int, _ block: Block, _ round: Round) {
    let rate = node.outputFormat(forBus: bus).sampleRate; block.clear(); prepare(node, bus, block.channels.count, rate, round)
    var channels = block.channels.count; if about.componentType != kAudioUnitType_Mixer, let link = node.link(0, round) { channels = link.from.width(link.bus) }
    let made = Block(); made.size(channels, block.frames); let list = AudioBufferList.allocate(maximumBuffers: channels); defer { free(list.unsafeMutablePointer) }
    for (c, to) in made.channels.enumerated() { list[c] = .init(mNumberChannels: 1, mDataByteSize: UInt32(block.frames * 4), mData: to) }
    var flags = AudioUnitRenderActionFlags(), at = AudioTimeStamp(); at.mSampleTime = frame; at.mHostTime = round.host; at.mFlags = [.sampleTimeValid, .hostTimeValid]; frame += Double(block.frames)
    now = (node, rate, round); pulls = [:]; defer { now = nil }
    if let own {
      if block.frames > own.maximumFramesToRender { if own.renderResourcesAllocated { own.deallocateRenderResources() }; own.maximumFramesToRender = UInt32(block.frames); try? own.allocateRenderResources() }
      guard let call = self.block else { return }
      if call(&flags, &at, UInt32(block.frames), bus, list.unsafeMutablePointer, { _, _, frames, bus, list in self.give(UInt32(bus), Int(frames), list) }) == noErr {
        // It may answer with memory of its own.
        for (c, to) in made.channels.enumerated() { if let from = list[c].mData, from != UnsafeMutableRawPointer(to) { memcpy(to, from, block.frames * 4) } }
        if !flags.contains(.unitRenderAction_OutputIsSilence) { block.copy(made) }
      }
      return
    }
    let status = AudioUnitRender(unit, &flags, &at, UInt32(bus), UInt32(block.frames), list.unsafeMutablePointer)
    if status == noErr { block.copy(made) }
  }
}

extension AVAudioNode {
  static func about(_ type: OSType, _ kind: OSType) -> AudioComponentDescription { .init(componentType: type, componentSubType: kind, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0) }
}
extension AUAudioUnit {
  /// Gives a node of ours the parameters and notes that were scheduled for the next frames. A bus that isn't there keeps the unit itself from rendering.
  func hand(_ frame: Int64, _ frames: Int, _ host: UInt64) {
    if !renderResourcesAllocated { setRenderResourcesAllocated(true) }; if frames > maximumFramesToRender { maximumFramesToRender = UInt32(frames) }
    var flags = AudioUnitRenderActionFlags(), at = AudioTimeStamp(), none = AudioBufferList(); at.mSampleTime = Double(frame); at.mHostTime = host; at.mFlags = [.sampleTimeValid, .hostTimeValid]; _ = renderBlock(&flags, &at, UInt32(frames), 1 << 16, &none, nil)
  }
}
extension AUAudioUnitBus {
  public convenience init(format: AVAudioFormat) throws { self.init(_format: format.streamDescription.pointee) }
  public var format: AVAudioFormat { var about = _format; let count = about.mChannelsPerFrame; return AVAudioFormat(streamDescription: &about, channelLayout: count > 2 ? AVAudioChannelLayout(layoutTag: kAudioChannelLayoutTag_DiscreteInOrder | count) : nil) ?? AVAudioNode.standard }
  public func setFormat(_ format: AVAudioFormat) throws { _format = format.streamDescription.pointee }
}
extension AVAudioUnit {
  /// Makes a node for a unit: its class goes by the unit's type. As on Apple's systems, the answer comes on another thread.
  public class func instantiate(with audioComponentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = [], completionHandler: @escaping (AVAudioUnit?, (any Error)?) -> Void) {
    nonisolated(unsafe) let done = completionHandler
    DispatchQueue.global(qos: .userInitiated).async { do { done(try make(audioComponentDescription), nil) } catch { done(nil, error) } }
  }
  public class func instantiate(with audioComponentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) async throws -> AVAudioUnit { try make(audioComponentDescription) }
  private static func make(_ about: AudioComponentDescription) throws -> AVAudioUnit {
    var wanted = about; guard let found = AudioComponentFindNext(nil, &wanted) else { throw NSError(domain: NSOSStatusErrorDomain, code: -3000, userInfo: [NSLocalizedDescriptionKey: "No audio unit fits this description"]) }
    _ = AudioComponentGetDescription(found, &wanted)
    // An app's class may refuse.
    if wanted.componentManufacturer != kAudioUnitManufacturer_Apple { _ = try AUAudioUnit._make(wanted) }
    return switch wanted.componentType {
    case kAudioUnitType_Effect, kAudioUnitType_MusicEffect, kAudioUnitType_Panner: AVAudioUnitEffect(audioComponentDescription: wanted)
    case kAudioUnitType_FormatConverter, kAudioUnitType_OfflineEffect: AVAudioUnitTimeEffect(audioComponentDescription: wanted)
    case kAudioUnitType_MusicDevice where wanted.componentManufacturer == kAudioUnitManufacturer_Apple: wanted.componentSubType == kAudioUnitSubType_Sampler ? AVAudioUnitSampler() : AVAudioUnitMIDIInstrument()
    case kAudioUnitType_MusicDevice, kAudioUnitType_RemoteInstrument: AVAudioUnitMIDIInstrument(audioComponentDescription: wanted)
    case kAudioUnitType_Generator, kAudioUnitType_RemoteGenerator: AVAudioUnitGenerator(audioComponentDescription: wanted)
    default: AVAudioUnit(wanted)
    }
  }
}

// MARK: The list of units

public let AVAudioUnitTypeOutput = "Output", AVAudioUnitTypeMusicDevice = "Music Device", AVAudioUnitTypeMusicEffect = "Music Effect", AVAudioUnitTypeFormatConverter = "Format Converter", AVAudioUnitTypeEffect = "Effect", AVAudioUnitTypeMixer = "Mixer", AVAudioUnitTypePanner = "Panner"
public let AVAudioUnitTypeGenerator = "Generator", AVAudioUnitTypeOfflineEffect = "Offline Effect", AVAudioUnitTypeMIDIProcessor = "MIDI Processor", AVAudioUnitManufacturerNameApple = "Apple"
open class AVAudioUnitComponent: NSObject, @unchecked Sendable {
  public let audioComponent: AudioComponent, audioComponentDescription: AudioComponentDescription, name: String, manufacturerName: String
  init(_ found: AudioComponent) {
    var about = AudioComponentDescription(), text: Unmanaged<CFString>?; _ = AudioComponentGetDescription(found, &about); _ = AudioComponentCopyName(found, &text); let parts = ((text?.takeRetainedValue() as String?) ?? "").split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
    audioComponent = found; audioComponentDescription = about; name = parts.last ?? ""; manufacturerName = parts.count > 1 ? parts[0] : ""
  }
  open var typeName: String {
    switch audioComponentDescription.componentType {
    case kAudioUnitType_Output: AVAudioUnitTypeOutput; case kAudioUnitType_MusicDevice: AVAudioUnitTypeMusicDevice; case kAudioUnitType_MusicEffect: AVAudioUnitTypeMusicEffect; case kAudioUnitType_FormatConverter: AVAudioUnitTypeFormatConverter; case kAudioUnitType_Effect: AVAudioUnitTypeEffect
    case kAudioUnitType_Mixer: AVAudioUnitTypeMixer; case kAudioUnitType_Panner: AVAudioUnitTypePanner; case kAudioUnitType_Generator: AVAudioUnitTypeGenerator; case kAudioUnitType_OfflineEffect: AVAudioUnitTypeOfflineEffect; case kAudioUnitType_MIDIProcessor: AVAudioUnitTypeMIDIProcessor; default: ""
    }
  }
  open var localizedTypeName: String { typeName }
  open var version: Int { var v: UInt32 = 0; _ = AudioComponentGetVersion(audioComponent, &v); return Int(v) }
  open var versionString: String { "\(version >> 16).\(version >> 8 & 255).\(version & 255)" }
  open var isSandboxSafe: Bool { true }
  open var hasMIDIInput: Bool { [kAudioUnitType_MusicDevice, kAudioUnitType_MusicEffect, kAudioUnitType_MIDIProcessor].contains(audioComponentDescription.componentType) }
  open var hasMIDIOutput: Bool { audioComponentDescription.componentType == kAudioUnitType_MIDIProcessor }
  open var allTagNames: [String] { [] }
  open var userTagNames: [String] = []
}
open class AVAudioUnitComponentManager: NSObject, @unchecked Sendable {
  private static let one = AVAudioUnitComponentManager()
  open class func shared() -> AVAudioUnitComponentManager { one }
  open var tagNames: [String] { [] }
  open var standardLocalizedTagNames: [String] { [] }
  private var all: [AVAudioUnitComponent] { var any = AudioComponentDescription(), found: [AVAudioUnitComponent] = [], last: AudioComponent?; while let next = AudioComponentFindNext(last, &any) { found.append(.init(next)); last = next }; return found }
  open func components(matching desc: AudioComponentDescription) -> [AVAudioUnitComponent] {
    all.filter { let a = $0.audioComponentDescription; return (desc.componentType == 0 || desc.componentType == a.componentType) && (desc.componentSubType == 0 || desc.componentSubType == a.componentSubType) && (desc.componentManufacturer == 0 || desc.componentManufacturer == a.componentManufacturer) }
  }
  open func components(matching predicate: NSPredicate) -> [AVAudioUnitComponent] { all.filter { predicate.evaluate(with: ["typeName": $0.typeName, "name": $0.name, "manufacturerName": $0.manufacturerName, "allTagNames": $0.allTagNames, "hasMIDIInput": $0.hasMIDIInput, "version": $0.version] as NSDictionary) } }
  open func components(passingTest testHandler: (AVAudioUnitComponent, UnsafeMutablePointer<ObjCBool>) -> Bool) -> [AVAudioUnitComponent] { var stop = ObjCBool(false), found: [AVAudioUnitComponent] = []; for one in all { if testHandler(one, &stop) { found.append(one) }; if stop.boolValue { break } }; return found }
}
