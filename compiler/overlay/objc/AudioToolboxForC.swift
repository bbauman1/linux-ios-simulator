// Functions of Audio Toolbox for C whose data holds callbacks: C's are two words long, Swift's three. c-functions.py makes the others.
// A line that starts with "// C:" goes into the header.
import CoreAudioTypes
import Foundation

private typealias Render = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, UnsafeRawPointer?, UInt32, UInt32, UnsafeMutableRawPointer?) -> OSStatus
private typealias Played = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, OSStatus) -> Void

private func render(_ c: UnsafeRawPointer) -> AURenderCallbackStruct {
  let user = c.load(fromByteOffset: 8, as: UnsafeMutableRawPointer?.self)
  guard let call = c.load(as: UnsafeRawPointer?.self).map({ unsafeBitCast($0, to: Render.self) }) else { return .init(inputProc: nil, inputProcRefCon: user) }
  return .init(inputProc: { _, flags, at, bus, frames, data in call(user, flags, at, bus, frames, data) }, inputProcRefCon: user)
}

/// C's run loop is an NSRunLoop, Swift's a class of its own. Nearly all code passes the current one or the main one.
func runLoop(_ c: UnsafeRawPointer) -> CFRunLoop {
  let one = Unmanaged<AnyObject>.fromOpaque(c).takeUnretainedValue()
  return one as? CFRunLoop ?? (one === RunLoop.main ? CFRunLoopGetMain() : CFRunLoopGetCurrent())
}

// typedef struct ScheduledAudioFileRegion: the time (64 bytes), the callback, its data, the file, the loops, the first frame, the number of frames
private func region(_ c: UnsafeRawPointer) -> ScheduledAudioFileRegion? {
  guard let file = c.load(fromByteOffset: 80, as: OpaquePointer?.self) else { return nil }
  let user = c.load(fromByteOffset: 72, as: UnsafeMutableRawPointer?.self), call = c.load(fromByteOffset: 64, as: UnsafeRawPointer?.self).map { unsafeBitCast($0, to: Played.self) }
  var copy = [UInt8](UnsafeRawBufferPointer(start: c, count: 112))
  return .init(mTimeStamp: c.load(as: AudioTimeStamp.self), mCompletionProc: call.map { call in { _, _, status in copy.withUnsafeMutableBytes { call(user, $0.baseAddress, status) } } },
    mCompletionProcUserData: user, mAudioFile: file, mLoopCount: c.load(fromByteOffset: 88, as: UInt32.self), mStartFrame: c.load(fromByteOffset: 96, as: Int64.self), mFramesToPlay: c.load(fromByteOffset: 104, as: UInt32.self))
}

// C: CF_EXPORT OSStatus AudioUnitSetProperty(AudioUnit unit, AudioUnitPropertyID property, AudioUnitScope scope, AudioUnitElement element, const void *data, UInt32 size);
@_cdecl("AudioUnitSetProperty") @_spi(C) public func c_AudioUnitSetProperty(_ unit: OpaquePointer?, _ property: UInt32, _ scope: UInt32, _ element: UInt32, _ data: UnsafeRawPointer?, _ size: UInt32) -> OSStatus {
  guard let unit else { return -50 }
  switch property {
  case kAudioUnitProperty_SetRenderCallback, kAudioOutputUnitProperty_SetInputCallback:
    guard let data, size >= 16 else { return kAudioUnitErr_InvalidPropertyValue }
    var call = render(data); return AudioUnitSetProperty(unit, property, scope, element, &call, UInt32(MemoryLayout<AURenderCallbackStruct>.size))
  case kAudioUnitProperty_ScheduledFileRegion:
    guard let data, size >= 108, var one = region(data) else { return kAudioUnitErr_InvalidPropertyValue }
    return AudioUnitSetProperty(unit, property, scope, element, &one, UInt32(MemoryLayout<ScheduledAudioFileRegion>.size))
  default: return AudioUnitSetProperty(unit, property, scope, element, data, size)
  }
}

// C: CF_EXPORT OSStatus AudioUnitGetProperty(AudioUnit unit, AudioUnitPropertyID property, AudioUnitScope scope, AudioUnitElement element, void *out, UInt32 *size);
@_cdecl("AudioUnitGetProperty") @_spi(C) public func c_AudioUnitGetProperty(_ unit: OpaquePointer?, _ property: UInt32, _ scope: UInt32, _ element: UInt32, _ out: UnsafeMutableRawPointer?, _ size: UnsafeMutablePointer<UInt32>?) -> OSStatus {
  guard let unit, let out, let size else { return -50 }
  guard property == kAudioUnitProperty_ParameterInfo else { return AudioUnitGetProperty(unit, property, scope, element, out, size) }
  var info = AudioUnitParameterInfo(), room = UInt32(MemoryLayout<AudioUnitParameterInfo>.size)
  guard size.pointee >= room else { return kAudioUnitErr_InvalidPropertyValue }
  let status = AudioUnitGetProperty(unit, property, scope, element, &info, &room); guard status == noErr else { return status }
  withUnsafeBytes(of: info) { out.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
  out.storeBytes(of: info.unit.rawValue, toByteOffset: 80, as: UInt32.self); return noErr   // one byte in Swift
}

// C: CF_EXPORT OSStatus AUGraphSetNodeInputCallback(AUGraph graph, AUNode node, UInt32 input, const AURenderCallbackStruct *call);
@_cdecl("AUGraphSetNodeInputCallback") @_spi(C) public func c_AUGraphSetNodeInputCallback(_ graph: OpaquePointer?, _ node: AUNode, _ input: UInt32, _ call: UnsafeRawPointer?) -> OSStatus {
  guard let graph, let call else { return -50 }
  given.withLock { $0["\(graph) \(node) \(input)"] = (call.load(as: UInt.self), call.load(fromByteOffset: 8, as: UInt.self)) }
  var one = render(call); return AUGraphSetNodeInputCallback(graph, node, input, &one)
}

// C: CF_EXPORT OSStatus MusicSequenceGetSequenceType(MusicSequence sequence, MusicSequenceType *out);
@_cdecl("MusicSequenceGetSequenceType") @_spi(C) public func c_MusicSequenceGetSequenceType(_ sequence: OpaquePointer?, _ out: UnsafeMutablePointer<UInt32>?) -> OSStatus {
  guard let sequence, let out else { return -50 }
  var type = MusicSequenceType.beats; let status = MusicSequenceGetSequenceType(sequence, &type); out.pointee = type.rawValue; return status
}

// C: CF_EXPORT OSStatus AUGraphCountNodeInteractions(AUGraph graph, AUNode node, UInt32 *count);
// C: CF_EXPORT OSStatus AUGraphGetNodeInteractions(AUGraph graph, AUNode node, UInt32 *count, AUNodeInteraction *out);
@_cdecl("AUGraphCountNodeInteractions") @_spi(C) public func c_AUGraphCountNodeInteractions(_ graph: OpaquePointer?, _ node: AUNode, _ count: UnsafeMutablePointer<UInt32>?) -> OSStatus {
  guard let graph, let count else { return -50 }
  let one = Graph.of(graph); count.pointee = UInt32(one.links.filter { $0.0 == node || $0.2 == node }.count + one.calls.filter { $0.0 == node }.count); return noErr
}
@_cdecl("AUGraphGetNodeInteractions") @_spi(C) public func c_AUGraphGetNodeInteractions(_ graph: OpaquePointer?, _ node: AUNode, _ count: UnsafeMutablePointer<UInt32>?, _ out: UnsafeMutableRawPointer?) -> OSStatus {
  guard let graph, let count, let out else { return -50 }
  let one = Graph.of(graph), room = Int(count.pointee); var n = 0   // 32 bytes each: the kind, and at 8 the connection or the callback
  for link in one.links where n < room && (link.0 == node || link.2 == node) {
    let to = out + n * 32; n += 1; to.storeBytes(of: kAUNodeInteraction_Connection, as: UInt32.self); to.storeBytes(of: link.0, toByteOffset: 8, as: Int32.self)
    to.storeBytes(of: link.1, toByteOffset: 12, as: UInt32.self); to.storeBytes(of: link.2, toByteOffset: 16, as: Int32.self); to.storeBytes(of: link.3, toByteOffset: 20, as: UInt32.self)
  }
  for call in one.calls where n < room && call.0 == node {
    let to = out + n * 32, c = given.withLock { $0["\(graph) \(node) \(call.1)"] }; n += 1; to.storeBytes(of: kAUNodeInteraction_InputCallback, as: UInt32.self); to.storeBytes(of: node, toByteOffset: 8, as: Int32.self)
    to.storeBytes(of: call.1, toByteOffset: 12, as: UInt32.self); to.storeBytes(of: c?.0 ?? 0, toByteOffset: 16, as: UInt.self); to.storeBytes(of: c?.1 ?? 0, toByteOffset: 24, as: UInt.self)
  }
  count.pointee = UInt32(n); return noErr
}
private let given = Kept<[String: (UInt, UInt)]>([:])   // C's callbacks of graphs, to give them back
private final class Kept<T>: @unchecked Sendable {
  private var value: T; private let lock = NSLock(); init(_ value: T) { self.value = value }
  func withLock<R>(_ body: (inout T) -> R) -> R { lock.lock(); defer { lock.unlock() }; return body(&value) }
}

// The session from before AVAudioSession, in C. It remembers what it's told, and nothing interrupts it.
private struct Session { var values: [UInt32: [UInt8]] = [:] }
private let session = Kept(Session())
private func fact(_ id: UInt32) -> [UInt8]? {
  func bytes<T>(_ v: T) -> [UInt8] { withUnsafeBytes(of: v) { Array($0) } }
  if let set = session.withLock({ $0.values[id] }) { return set }
  return switch Int(id) {
  case kAudioSessionProperty_CurrentHardwareSampleRate, kAudioSessionProperty_PreferredHardwareSampleRate: bytes(48000.0)
  case kAudioSessionProperty_CurrentHardwareOutputNumberChannels: bytes(UInt32(2))
  case kAudioSessionProperty_CurrentHardwareInputNumberChannels, kAudioSessionProperty_AudioInputAvailable: bytes(UInt32(1))
  case kAudioSessionProperty_CurrentHardwareOutputVolume: bytes(Float(1))
  case kAudioSessionProperty_CurrentHardwareIOBufferDuration, kAudioSessionProperty_PreferredHardwareIOBufferDuration: bytes(Float(1024.0 / 48000))
  case kAudioSessionProperty_CurrentHardwareInputLatency, kAudioSessionProperty_CurrentHardwareOutputLatency: bytes(Float(0.01))
  case kAudioSessionProperty_AudioCategory: bytes(UInt32(kAudioSessionCategory_SoloAmbientSound))
  case kAudioSessionProperty_Mode: bytes(UInt32(kAudioSessionMode_Default))
  case kAudioSessionProperty_OtherAudioIsPlaying: bytes(UInt32(0))
  case kAudioSessionProperty_InterruptionType: bytes(UInt32(kAudioSessionInterruptionType_ShouldResume))
  case 0x726f7574: bytes(Unmanaged.passRetained("Speaker" as NSString).toOpaque())   // 'rout'
  default: nil
  }
}
// C: typedef UInt32 AudioSessionPropertyID;
// C: typedef void (*AudioSessionInterruptionListener)(void *clientData, UInt32 state);
// C: typedef void (*AudioSessionPropertyListener)(void *clientData, AudioSessionPropertyID property, UInt32 size, const void *data);
// C: enum { kAudioSessionNoError = 0, kAudioSessionNotInitialized = '!ini', kAudioSessionAlreadyInitialized = 'init', kAudioSessionUnsupportedPropertyError = 'pty?', kAudioSessionProperty_AudioRoute = 'rout' };
// C: #define kAudioSession_AudioRouteChangeKey_Reason "OutputDeviceDidChange_Reason"
// C: #define kAudioSession_AudioRouteChangeKey_OldRoute "OutputDeviceDidChange_OldRoute"
// C: CF_EXPORT OSStatus AudioSessionInitialize(CFRunLoopRef loop, CFStringRef mode, AudioSessionInterruptionListener listener, void *clientData);
// C: CF_EXPORT OSStatus AudioSessionSetActive(Boolean active);
// C: CF_EXPORT OSStatus AudioSessionSetActiveWithFlags(Boolean active, UInt32 flags);
// C: CF_EXPORT OSStatus AudioSessionGetPropertySize(AudioSessionPropertyID property, UInt32 *size);
// C: CF_EXPORT OSStatus AudioSessionGetProperty(AudioSessionPropertyID property, UInt32 *size, void *out);
// C: CF_EXPORT OSStatus AudioSessionSetProperty(AudioSessionPropertyID property, UInt32 size, const void *data);
// C: CF_EXPORT OSStatus AudioSessionAddPropertyListener(AudioSessionPropertyID property, AudioSessionPropertyListener listener, void *clientData);
// C: CF_EXPORT OSStatus AudioSessionRemovePropertyListener(AudioSessionPropertyID property);
// C: CF_EXPORT OSStatus AudioSessionRemovePropertyListenerWithUserData(AudioSessionPropertyID property, AudioSessionPropertyListener listener, void *clientData);
@_cdecl("AudioSessionInitialize") @_spi(C) public func c_AudioSessionInitialize(_ loop: UnsafeRawPointer?, _ mode: UnsafeRawPointer?, _ listener: UnsafeRawPointer?, _ user: UnsafeRawPointer?) -> OSStatus { noErr }
@_cdecl("AudioSessionSetActive") @_spi(C) public func c_AudioSessionSetActive(_ active: UInt8) -> OSStatus { noErr }
@_cdecl("AudioSessionSetActiveWithFlags") @_spi(C) public func c_AudioSessionSetActiveWithFlags(_ active: UInt8, _ flags: UInt32) -> OSStatus { noErr }
@_cdecl("AudioSessionGetPropertySize") @_spi(C) public func c_AudioSessionGetPropertySize(_ id: UInt32, _ size: UnsafeMutablePointer<UInt32>?) -> OSStatus {
  guard let size, let fact = fact(id) else { return 0x7074793f }
  size.pointee = UInt32(fact.count); return noErr
}
@_cdecl("AudioSessionGetProperty") @_spi(C) public func c_AudioSessionGetProperty(_ id: UInt32, _ size: UnsafeMutablePointer<UInt32>?, _ out: UnsafeMutableRawPointer?) -> OSStatus {
  guard let size, let out, let fact = fact(id) else { return 0x7074793f }
  let n = min(Int(size.pointee), fact.count); fact.withUnsafeBytes { out.copyMemory(from: $0.baseAddress!, byteCount: n) }; size.pointee = UInt32(n); return noErr
}
@_cdecl("AudioSessionSetProperty") @_spi(C) public func c_AudioSessionSetProperty(_ id: UInt32, _ size: UInt32, _ data: UnsafeRawPointer?) -> OSStatus {
  guard let data else { return -50 }
  session.withLock { $0.values[id] = Array(UnsafeRawBufferPointer(start: data, count: Int(size))) }; return noErr
}
@_cdecl("AudioSessionAddPropertyListener") @_spi(C) public func c_AudioSessionAddPropertyListener(_ id: UInt32, _ call: UnsafeRawPointer?, _ user: UnsafeRawPointer?) -> OSStatus { noErr }
@_cdecl("AudioSessionRemovePropertyListener") @_spi(C) public func c_AudioSessionRemovePropertyListener(_ id: UInt32) -> OSStatus { noErr }
@_cdecl("AudioSessionRemovePropertyListenerWithUserData") @_spi(C) public func c_AudioSessionRemovePropertyListenerWithUserData(_ id: UInt32, _ call: UnsafeRawPointer?, _ user: UnsafeRawPointer?) -> OSStatus { noErr }

// Objective-C's forms of what has Swift's own enums and sets of choices
extension AUParameterTree {
  @objc(createParameterWithIdentifier:name:address:min:max:unit:unitName:flags:valueStrings:dependentParameters:)
  class func _make(_ identifier: String, _ name: String, _ address: UInt64, _ min: Float, _ max: Float, _ unit: UInt32, _ unitName: String?, _ flags: UInt32, _ values: [String]?, _ dependent: [NSNumber]?) -> AUParameter {
    createParameter(withIdentifier: identifier, name: name, address: address, min: min, max: max, unit: AudioUnitParameterUnit(rawValue: unit) ?? .generic, unitName: unitName, flags: AudioUnitParameterOptions(rawValue: numericCast(flags)),
                    valueStrings: values, dependentParameters: dependent)
  }
  @objc(parameterWithID:scope:element:) func _parameter(_ id: UInt32, _ scope: UInt32, _ element: UInt32) -> AUParameter? { parameter(withID: id, scope: scope, element: element) }
}
extension AUParameter {
  @objc(unit) var _unit: UInt32 { unit.rawValue }
  @objc(flags) var _flags: UInt32 { numericCast(flags.rawValue) }
}
extension AUAudioUnitBus { @objc(busType) var _busType: Int { busType.rawValue } }
extension AUAudioUnitBusArray {
  @objc(busType) var _busType: Int { busType.rawValue }
  @objc(objectAtIndexedSubscript:) func _bus(_ index: Int) -> AUAudioUnitBus { self[index] }
}
