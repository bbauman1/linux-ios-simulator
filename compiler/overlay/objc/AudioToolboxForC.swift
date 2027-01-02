// Functions of Audio Toolbox for C whose data holds callbacks: C's are two words long, Swift's three. audiotoolbox.py makes the others.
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
  var one = render(call); return AUGraphSetNodeInputCallback(graph, node, input, &one)
}

// C: CF_EXPORT OSStatus MusicSequenceGetSequenceType(MusicSequence sequence, MusicSequenceType *out);
@_cdecl("MusicSequenceGetSequenceType") @_spi(C) public func c_MusicSequenceGetSequenceType(_ sequence: OpaquePointer?, _ out: UnsafeMutablePointer<UInt32>?) -> OSStatus {
  guard let sequence, let out else { return -50 }
  var type = MusicSequenceType.beats; let status = MusicSequenceGetSequenceType(sequence, &type); out.pointee = type.rawValue; return status
}
