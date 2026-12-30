@_spi(Simulator) import AudioToolbox
import Foundation

// Audio units as nodes of an engine. A node of ours, such as AVAudioUnitDelay, has a unit whose parameters are the node's own; other units render themselves.

/// Runs a unit of AudioToolbox between the nodes before and after it.
final class Host: @unchecked Sendable {
  let unit: AudioUnit, about: AudioComponentDescription
  /// What the unit may ask for while it renders.
  private var now: (node: AVAudioNode, rate: Double, round: Round)?, pulls = [UInt32: UInt64](), set: [Double] = [], frame = 0.0
  init?(_ about: AudioComponentDescription) {
    var about = about, made: AudioUnit?; guard let found = AudioComponentFindNext(nil, &about), AudioComponentInstanceNew(found, &made) == noErr, let made else { return nil }
    unit = made; self.about = about; _ = AudioComponentGetDescription(found, &self.about)
  }
  deinit { AudioComponentInstanceDispose(unit) }
  func put<T>(_ property: AudioUnitPropertyID, _ scope: AudioUnitScope, _ element: UInt32, _ value: T) { var value = value; _ = AudioUnitSetProperty(unit, property, scope, element, &value, UInt32(MemoryLayout<T>.size)) }
  func count(_ scope: AudioUnitScope) -> Int { var many: UInt32 = 0, size: UInt32 = 4; return AudioUnitGetProperty(unit, kAudioUnitProperty_ElementCount, scope, 0, &many, &size) == noErr ? Int(many) : 1 }
  func reset() { AudioUnitReset(unit, kAudioUnitScope_Global, 0) }
  private static func floats(_ rate: Double, _ channels: Int) -> AudioStreamBasicDescription { .init(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsNonInterleaved, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: UInt32(channels), mBitsPerChannel: 32, mReserved: 0) }
  private func prepare(_ node: AVAudioNode, _ bus: Int, _ channels: Int, _ rate: Double, _ round: Round) {
    let links = (0..<count(kAudioUnitScope_Input)).map { node.link($0, round) }, wanted = [rate, Double(bus), Double(channels)] + links.map { Double($0.map { $0.from.width($0.bus) } ?? 0) }
    guard wanted != set else { return }; set = wanted
    AudioUnitUninitialize(unit); put(kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitScope_Global, 0, UInt32(1 << 18)); put(kAudioUnitProperty_StreamFormat, kAudioUnitScope_Output, UInt32(bus), Self.floats(rate, channels))
    for (i, link) in links.enumerated() {
      if let link { put(kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, UInt32(i), Self.floats(rate, link.from.width(link.bus))) }
      put(kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, UInt32(i), AURenderCallbackStruct(inputProc: link == nil ? nil : { user, _, _, element, frames, list in Unmanaged<Host>.fromOpaque(user).takeUnretainedValue().give(element, Int(frames), list) }, inputProcRefCon: Unmanaged.passUnretained(self).toOpaque()))
    }
    // An effect has one format for both sides; the block takes over whatever comes out.
    AudioUnitInitialize(unit)
  }
  private func give(_ element: UInt32, _ frames: Int, _ list: UnsafeMutablePointer<AudioBufferList>?) -> OSStatus {
    guard let now, let list, let link = now.node.link(Int(element), now.round) else { return kAudioUnitErr_NoConnection }
    // Asked twice in one round, the nodes before give what comes next, not the same again.
    let again = pulls[element, default: 0]; pulls[element] = again + 1
    let heard = link.pull(frames, now.rate, Round(graph: now.round.graph, number: now.round.number | again << 48, host: now.round.host))
    for (c, buffer) in UnsafeMutableAudioBufferListPointer(list).enumerated() { if let to = buffer.mData, !heard.channels.isEmpty { memcpy(to, heard.channels[min(c, heard.channels.count - 1)], min(frames * 4, Int(buffer.mDataByteSize))) } }
    return noErr
  }
  func render(_ node: AVAudioNode, _ bus: Int, _ block: Block, _ round: Round) {
    let rate = node.outputFormat(forBus: bus).sampleRate; block.clear(); prepare(node, bus, block.channels.count, rate, round)
    var channels = block.channels.count; if about.componentType != kAudioUnitType_Mixer, let link = node.link(0, round) { channels = link.from.width(link.bus) }
    let made = Block(); made.size(channels, block.frames); let list = AudioBufferList.allocate(maximumBuffers: channels); defer { free(list.unsafeMutablePointer) }
    for (c, to) in made.channels.enumerated() { list[c] = .init(mNumberChannels: 1, mDataByteSize: UInt32(block.frames * 4), mData: to) }
    var flags = AudioUnitRenderActionFlags(), at = AudioTimeStamp(); at.mSampleTime = frame; at.mHostTime = round.host; at.mFlags = [.sampleTimeValid, .hostTimeValid]; frame += Double(block.frames)
    now = (node, rate, round); pulls = [:]; let status = AudioUnitRender(unit, &flags, &at, UInt32(bus), UInt32(block.frames), list.unsafeMutablePointer); now = nil
    if status == noErr { block.copy(made) }
  }
}

extension AVAudioNode {
  static func about(_ type: OSType, _ kind: OSType) -> AudioComponentDescription { .init(componentType: type, componentSubType: kind, componentManufacturer: kAudioUnitManufacturer_Apple, componentFlags: 0, componentFlagsMask: 0) }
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
