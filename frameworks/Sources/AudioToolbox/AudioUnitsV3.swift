import CoreAudioTypes
import CoreMIDI
import Foundation
internal import SimSound

// Audio units as classes: an app's own ones render with their block, and Apple's are the C ones of Units.swift inside.
// AVAudioFormat belongs to AVFoundation, which adds the parts that need it.

public typealias AUAudioUnitStatus = OSStatus
public typealias AUEventSampleTime = Int64
public typealias AUAudioFrameCount = UInt32
/// Added to an offset in frames: that far into the buffer that is rendered next.
public let AUEventSampleTimeImmediate = AUEventSampleTime(bitPattern: 0xFFFF_FFFF_0000_0000)
public typealias AURenderPullInputBlock = (UnsafeMutablePointer<AudioUnitRenderActionFlags>, UnsafePointer<AudioTimeStamp>, AUAudioFrameCount, Int, UnsafeMutablePointer<AudioBufferList>) -> AUAudioUnitStatus
public typealias AURenderBlock = (UnsafeMutablePointer<AudioUnitRenderActionFlags>, UnsafePointer<AudioTimeStamp>, AUAudioFrameCount, Int, UnsafeMutablePointer<AudioBufferList>, AURenderPullInputBlock?) -> AUAudioUnitStatus
public typealias AUInternalRenderBlock = (UnsafeMutablePointer<AudioUnitRenderActionFlags>, UnsafePointer<AudioTimeStamp>, AUAudioFrameCount, Int, UnsafeMutablePointer<AudioBufferList>, UnsafePointer<AURenderEvent>?, AURenderPullInputBlock?) -> AUAudioUnitStatus
public typealias AURenderObserver = (AudioUnitRenderActionFlags, UnsafePointer<AudioTimeStamp>, AUAudioFrameCount, Int) -> Void
public typealias AUScheduleParameterBlock = (AUEventSampleTime, AUAudioFrameCount, AUParameterAddress, AUValue) -> Void
public typealias AUScheduleMIDIEventBlock = (AUEventSampleTime, UInt8, Int, UnsafePointer<UInt8>) -> Void
public typealias AUMIDIOutputEventBlock = (AUEventSampleTime, UInt8, Int, UnsafePointer<UInt8>) -> OSStatus
public typealias AUMIDIEventListBlock = (AUEventSampleTime, UInt8, UnsafePointer<MIDIEventList>) -> OSStatus
public typealias AUHostMusicalContextBlock = (UnsafeMutablePointer<Double>?, UnsafeMutablePointer<Double>?, UnsafeMutablePointer<Int>?, UnsafeMutablePointer<Double>?, UnsafeMutablePointer<Int>?, UnsafeMutablePointer<Double>?) -> Bool
public typealias AUHostTransportStateBlock = (UnsafeMutablePointer<AUHostTransportStateFlags>?, UnsafeMutablePointer<Double>?, UnsafeMutablePointer<Double>?, UnsafeMutablePointer<Double>?) -> Bool

// MARK: What happens during a buffer. Laid out as in C, because apps go through the list with pointers.

public struct AURenderEventHeader: @unchecked Sendable {
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil, eventSampleTime: AUEventSampleTime = 0, eventType = AURenderEventType.parameter, reserved: UInt8 = 0
  public init() {}
  public init(next: UnsafeMutablePointer<AURenderEvent>?, eventSampleTime: AUEventSampleTime, eventType: AURenderEventType, reserved: UInt8) { self.next = next; self.eventSampleTime = eventSampleTime; self.eventType = eventType; self.reserved = reserved }
}
public struct AUParameterEvent: @unchecked Sendable {
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil, eventSampleTime: AUEventSampleTime = 0, eventType = AURenderEventType.parameter, reserved: (UInt8, UInt8, UInt8) = (0, 0, 0)
  public var rampDurationSampleFrames: AUAudioFrameCount = 0, parameterAddress: AUParameterAddress = 0, value: AUValue = 0
  public init() {}
  public init(next: UnsafeMutablePointer<AURenderEvent>?, eventSampleTime: AUEventSampleTime, eventType: AURenderEventType, reserved: (UInt8, UInt8, UInt8), rampDurationSampleFrames: AUAudioFrameCount, parameterAddress: AUParameterAddress, value: AUValue) { self.next = next; self.eventSampleTime = eventSampleTime; self.eventType = eventType; self.reserved = reserved; self.rampDurationSampleFrames = rampDurationSampleFrames; self.parameterAddress = parameterAddress; self.value = value }
}
public struct AUMIDIEvent: @unchecked Sendable {
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil, eventSampleTime: AUEventSampleTime = 0, eventType = AURenderEventType.MIDI, reserved: UInt8 = 0
  public var length: UInt16 = 0, cable: UInt8 = 0, data: (UInt8, UInt8, UInt8) = (0, 0, 0)
  public init() {}
  public init(next: UnsafeMutablePointer<AURenderEvent>?, eventSampleTime: AUEventSampleTime, eventType: AURenderEventType, reserved: UInt8, length: UInt16, cable: UInt8, data: (UInt8, UInt8, UInt8)) { self.next = next; self.eventSampleTime = eventSampleTime; self.eventType = eventType; self.reserved = reserved; self.length = length; self.cable = cable; self.data = data }
}
public struct AUMIDIEventList: @unchecked Sendable {
  public var next: UnsafeMutablePointer<AURenderEvent>? = nil, eventSampleTime: AUEventSampleTime = 0, eventType = AURenderEventType.midiEventList, reserved: UInt8 = 0
  public var cable: UInt8 = 0, eventList = MIDIEventList()
  public init() {}
  public init(next: UnsafeMutablePointer<AURenderEvent>?, eventSampleTime: AUEventSampleTime, eventType: AURenderEventType, reserved: UInt8, cable: UInt8, eventList: MIDIEventList) { self.next = next; self.eventSampleTime = eventSampleTime; self.eventType = eventType; self.reserved = reserved; self.cable = cable; self.eventList = eventList }
}
/// A union in C: every part begins with the same header.
public struct AURenderEvent: @unchecked Sendable {
  private var largest = AUMIDIEventList()
  private func read<T>(_ type: T.Type) -> T { withUnsafeBytes(of: largest) { $0.load(as: T.self) } }
  private mutating func write<T>(_ value: T) { withUnsafeMutableBytes(of: &largest) { $0.storeBytes(of: value, as: T.self) } }
  public var head: AURenderEventHeader { get { read(AURenderEventHeader.self) } set { write(newValue) } }
  public var parameter: AUParameterEvent { get { read(AUParameterEvent.self) } set { write(newValue) } }
  public var MIDI: AUMIDIEvent { get { read(AUMIDIEvent.self) } set { write(newValue) } }
  public var MIDIEventsList: AUMIDIEventList { get { largest } set { largest = newValue } }
  public init() {}
  public init(head: AURenderEventHeader) { self.head = head }
  public init(parameter: AUParameterEvent) { self.parameter = parameter }
  public init(MIDI: AUMIDIEvent) { self.MIDI = MIDI }
  public init(MIDIEventsList: AUMIDIEventList) { largest = MIDIEventsList }
}

// MARK: Buses and presets

open class AUAudioUnitPreset: NSObject, NSSecureCoding, @unchecked Sendable {
  public static var supportsSecureCoding: Bool { true }
  open var number = 0, name = ""
  public override init() {}
  public required init?(coder: NSCoder) { number = coder.decodeInteger(forKey: "number"); name = coder.decodeObject(of: NSString.self, forKey: "name") as String? ?? "" }
  open func encode(with coder: NSCoder) { coder.encode(number, forKey: "number"); coder.encode(name as NSString, forKey: "name") }
}

open class AUAudioUnitBus: NSObject, @unchecked Sendable {
  /// What AVFoundation shows as `format`
  public var _format: AudioStreamBasicDescription { didSet { changed?(_format) } }
  var changed: ((AudioStreamBasicDescription) -> Void)?
  public init(_format: AudioStreamBasicDescription) { self._format = _format }
  open var isEnabled = true, shouldAllocateBuffer = true, name: String?, supportedChannelLayoutTags: [NSNumber]?, supportedChannelCounts: [NSNumber]?, maximumChannelCount: UInt32 = 0, contextPresentationLatency: TimeInterval = 0
  open fileprivate(set) var index = 0, busType = AUAudioUnitBusType.output
  fileprivate weak var owner: AUAudioUnit?
  open var ownerAudioUnit: AUAudioUnit { owner ?? _missing("ownerAudioUnit of a bus that belongs to no audio unit") }
}

open class AUAudioUnitBusArray: NSObject, Swift.Sequence, @unchecked Sendable {
  open private(set) weak var owner: AUAudioUnit?
  public let busType: AUAudioUnitBusType
  private var busses: [AUAudioUnitBus] = []
  open var ownerAudioUnit: AUAudioUnit { owner ?? _missing("ownerAudioUnit after the audio unit is gone") }
  public convenience init(audioUnit owner: AUAudioUnit, busType: AUAudioUnitBusType) { self.init(audioUnit: owner, busType: busType, busses: []) }
  public init(audioUnit owner: AUAudioUnit, busType: AUAudioUnitBusType, busses: [AUAudioUnitBus]) { self.owner = owner; self.busType = busType; super.init(); replaceBusses(busses) }
  open var count: Int { busses.count }
  open var isCountChangeable: Bool { false }
  open func setBusCount(_ count: Int) throws { if count != busses.count { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kAudioUnitErr_PropertyNotWritable)) } }
  open subscript(index: Int) -> AUAudioUnitBus { busses[index] }
  open func replaceBusses(_ busArray: [AUAudioUnitBus]) { busses = busArray; for (i, bus) in busses.enumerated() { bus.index = i; bus.busType = busType; bus.owner = owner } }
  public func makeIterator() -> IndexingIterator<[AUAudioUnitBus]> { busses.makeIterator() }
  open func removeObserver(fromAllBusses observer: NSObject, forKeyPath keyPath: String, context: UnsafeMutableRawPointer?) { _idle() }
}

// MARK: The audio unit

/// The events that wait for their buffer
private final class Waiting: @unchecked Sendable {
  private struct One { var time: Int64, order: Int, event: UnsafeMutablePointer<AURenderEvent> }
  private let lock = NSLock(); private var all: [One] = [], made = 0
  func add(_ time: Int64, extra: Int = 0, _ fill: (UnsafeMutablePointer<AURenderEvent>) -> Void) {
    let room = UnsafeMutableRawPointer.allocate(byteCount: MemoryLayout<AURenderEvent>.size + extra, alignment: 16), event = room.bindMemory(to: AURenderEvent.self, capacity: 1)
    event.initialize(to: AURenderEvent()); fill(event); lock.withLock { all.append(One(time: time, order: made, event: event)); made += 1 }
  }
  /// The ones for a buffer, linked in order of time. Late ones come at its beginning.
  func take(_ start: Int64, _ frames: Int64) -> [UnsafeMutablePointer<AURenderEvent>] {
    var now: [One] = []
    lock.withLock {
      all.removeAll { one in
        let away = one.time &- AUEventSampleTimeImmediate, at = away >= 0 && away < 1 << 31 ? start + away : one.time
        guard at < start + frames else { return false }; now.append(One(time: Swift.max(at, start), order: one.order, event: one.event)); return true
      }
    }
    now.sort { ($0.time, $0.order) < ($1.time, $1.order) }
    for (i, one) in now.enumerated() { one.event.pointee.head.eventSampleTime = one.time; one.event.pointee.head.next = i + 1 < now.count ? now[i + 1].event : nil }
    return now.map(\.event)
  }
  func clear() { lock.withLock { for one in all { UnsafeMutableRawPointer(one.event).deallocate() }; all = [] } }
  deinit { clear() }
}

open class AUAudioUnit: NSObject, @unchecked Sendable {
  public let componentDescription: AudioComponentDescription
  private var unit: AudioUnit?, owns = true
  private let waiting = Waiting(), lock = NSLock()
  private var observers: [Int: AURenderObserver] = [:], nextObserver = 1

  public convenience init(componentDescription: AudioComponentDescription) throws { try self.init(componentDescription: componentDescription, options: []) }
  public init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
    self.componentDescription = componentDescription; var about = componentDescription, made: AudioUnit?
    if let found = AudioComponentFindNext(nil, &about), Component.of(found).isBuiltIn { _ = AudioComponentInstanceNew(found, &made) }
    // A class of the app needs no component.
    unit = made; super.init(); if made == nil, type(of: self) == AUAudioUnit.self { throw NSError(domain: NSOSStatusErrorDomain, code: -3000) }
  }
  deinit { if owns, let unit { AudioComponentInstanceDispose(unit) } }
  /// Another way to use a C unit that somebody else keeps, such as a node of AVAudioEngine
  @_spi(Simulator) public static func _wrap(_ unit: AudioUnit) -> AUAudioUnit {
    var about = AudioComponentDescription(); if let part = AudioComponentInstanceGetComponent(unit) { _ = AudioComponentGetDescription(part, &about) }
    let it = try! AUAudioUnit(componentDescription: about); if let own = it.unit { AudioComponentInstanceDispose(own) }; it.unit = unit; it.owns = false; return it
  }

  // MARK: Classes of the app

  nonisolated(unsafe) private static var classes: [(about: AudioComponentDescription, type: AUAudioUnit.Type)] = []
  private static let guarded = NSLock()
  open class func registerSubclass(_ cls: AnyClass, as componentDescription: AudioComponentDescription, name: String, version: UInt32) {
    guard let type = cls as? AUAudioUnit.Type else { return }
    guarded.withLock { classes.removeAll { $0.about == componentDescription }; classes.append((componentDescription, type)) }; Component.add(Component(componentDescription, name))
  }
  open class func instantiate(with componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) async throws -> AUAudioUnit { try _make(componentDescription, options) }
  open class func instantiate(with componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = [], completionHandler: @escaping (AUAudioUnit?, (any Error)?) -> Void) {
    nonisolated(unsafe) let done = completionHandler; DispatchQueue.global().async { do { let it = try _make(componentDescription, options); done(it, nil) } catch { done(nil, error) } }
  }
  public static func _make(_ about: AudioComponentDescription, _ options: AudioComponentInstantiationOptions = []) throws -> AUAudioUnit {
    guard let type = guarded.withLock({ classes.last { $0.about.componentType == about.componentType && $0.about.componentSubType == about.componentSubType && $0.about.componentManufacturer == about.componentManufacturer }?.type }) else { return try AUAudioUnit(componentDescription: about, options: options) }
    return try make(type, about, options)
  }
  /// The initializer isn't `required`, so Swift can't call it on a class that is only known now. Its place in the table of methods is the same in every subclass.
  private static func make(_ type: AUAudioUnit.Type, _ about: AudioComponentDescription, _ options: AudioComponentInstantiationOptions) throws -> AUAudioUnit {
#if SIM_OBJC_RUNTIME
    let first = 22, size = 160  // after what an Objective-C class has
#else
    let first = 6, size = 32
#endif
    let base = unsafeBitCast(AUAudioUnit.self as AnyClass, to: UnsafePointer<UInt>.self), sizes = UnsafeRawPointer(base).advanced(by: size).assumingMemoryBound(to: UInt32.self)
    if let own = dlsym(UnsafeMutableRawPointer(bitPattern: 0), "$s12AudioToolbox11AUAudioUnitC20componentDescription7optionsAcA0a9ComponentF0V_AA0aH20InstantiationOptionsVtKcfC"), let slot = (first..<Int(sizes[0] - sizes[1]) / 8).first(where: { base[$0] == UInt(bitPattern: own) }) {
      let table = unsafeBitCast(type as AnyClass, to: UnsafePointer<UInt>.self); var error: UnsafeMutableRawPointer?
      let d = SimSoundUnitKind(type: about.componentType, subtype: about.componentSubType, manufacturer: about.componentManufacturer, flags: about.componentFlags, mask: about.componentFlagsMask)
      let made = simsound_make_unit(UnsafeRawPointer(bitPattern: table[slot]), table, d, options.rawValue, &error)
      if let error { throw unsafeBitCast(error, to: (any Error).self) }
      if let made { return Unmanaged<AUAudioUnit>.fromOpaque(made).takeRetainedValue() }
    }
    throw _unavailable()
  }

  // MARK: About it

  open var componentName: String? { var about = componentDescription; return AudioComponentFindNext(nil, &about).map { Component.of($0).name } }
  /// "Maker: Name" is how audio units are called.
  open var audioUnitName: String? { componentName.map { $0.split(separator: ":", maxSplits: 1).last.map { $0.trimmingCharacters(in: .whitespaces) } ?? $0 } }
  open var manufacturerName: String? { componentName.flatMap { $0.contains(":") ? String($0.prefix { $0 != ":" }) : nil } }
  open var audioUnitShortName: String? { nil }
  open var componentVersion: UInt32 { 0x10000 }
  open var isLoadedInProcess: Bool { true }
  open var providesUserInterface: Bool { false }
  open var isMusicDeviceOrEffect: Bool { componentDescription.componentType == kAudioUnitType_MusicDevice || componentDescription.componentType == kAudioUnitType_MusicEffect }
  open var virtualMIDICableCount: Int { isMusicDeviceOrEffect ? 1 : 0 }
  open var midiOutputNames: [String] { [] }
  open var channelCapabilities: [NSNumber]? { nil }
  open var channelMap: [NSNumber]?
  open var latency: TimeInterval { 0 }
  open var tailTime: TimeInterval { 0 }
  open var shouldBypassEffect: Bool {
    get { guard let unit else { return bypassed }; var on: UInt32 = 0, size: UInt32 = 4; return AudioUnitGetProperty(unit, kAudioUnitProperty_BypassEffect, kAudioUnitScope_Global, 0, &on, &size) == noErr && on != 0 }
    set { bypassed = newValue; if let unit { var on: UInt32 = newValue ? 1 : 0; _ = AudioUnitSetProperty(unit, kAudioUnitProperty_BypassEffect, kAudioUnitScope_Global, 0, &on, 4) } }
  }
  private var bypassed = false
  open var renderQuality = 127, isRenderingOffline = false, supportsMPE = false, contextName: String?, midiOutputBufferSizeHint = 0
  open var canProcessInPlace: Bool { false }
  open var migrateFromPlugin: [Any] { [] }
  private var experience: (any SpatialAudioExperience)?
  open var intendedSpatialExperience: any SpatialAudioExperience { get { experience ?? _missing() } set { experience = newValue } }
  open func messageChannel(for channelName: String) -> any AUMessageChannel { _missing("messageChannel") }

  // MARK: Buses

  private func bus(_ scope: UInt32, _ element: UInt32) -> AUAudioUnitBus {
    var format = AudioStreamBasicDescription(), size: UInt32 = 40; _ = AudioUnitGetProperty(unit!, kAudioUnitProperty_StreamFormat, scope, element, &format, &size)
    let it = AUAudioUnitBus(_format: format), unit = unit!; it.changed = { var new = $0; _ = AudioUnitSetProperty(unit, kAudioUnitProperty_StreamFormat, scope, element, &new, 40) }; return it
  }
  private func busses(_ type: AUAudioUnitBusType, _ scope: UInt32) -> AUAudioUnitBusArray {
    var many: UInt32 = 0, size: UInt32 = 4; if let unit { _ = AudioUnitGetProperty(unit, kAudioUnitProperty_ElementCount, scope, 0, &many, &size) }
    return AUAudioUnitBusArray(audioUnit: self, busType: type, busses: (0..<many).map { bus(scope, $0) })
  }
  private lazy var ownInputs = busses(.input, kAudioUnitScope_Input)
  private lazy var ownOutputs = busses(.output, kAudioUnitScope_Output)
  open var inputBusses: AUAudioUnitBusArray { ownInputs }
  /// Subclasses give their own.
  open var outputBusses: AUAudioUnitBusArray { ownOutputs }

  // MARK: Rendering

  private var allocated = false
  open var maximumFramesToRender: AUAudioFrameCount = 512
  open var renderResourcesAllocated: Bool { allocated }
  open func setRenderResourcesAllocated(_ flag: Bool) { allocated = flag }
  open func allocateRenderResources() throws {
    if let unit { var most = maximumFramesToRender; _ = AudioUnitSetProperty(unit, kAudioUnitProperty_MaximumFramesPerSlice, kAudioUnitScope_Global, 0, &most, 4); AudioUnitInitialize(unit) }
    allocated = true
  }
  open func deallocateRenderResources() { if let unit { AudioUnitUninitialize(unit) }; allocated = false; waiting.clear() }
  open func reset() { if let unit { AudioUnitReset(unit, kAudioUnitScope_Global, 0) }; waiting.clear() }

  /// Subclasses give their own. This is the one of Apple's units.
  open var internalRenderBlock: AUInternalRenderBlock {
    guard let unit else { return { _, _, _, _, _, _, _ in kAudioUnitErr_Uninitialized } }
    let inputs = UInt32(clamping: inputBusses.count)
    return { flags, at, frames, bus, out, first, pull in
      var next = first.map { UnsafeMutablePointer(mutating: $0) }
      while let event = next {
        let offset = UInt32(clamping: event.pointee.head.eventSampleTime - Int64(at.pointee.mSampleTime))
        switch event.pointee.head.eventType {
        case .parameter, .parameterRamp: let p = event.pointee.parameter; AudioUnitSetParameter(unit, UInt32(truncatingIfNeeded: p.parameterAddress), UInt32(p.parameterAddress >> 32 & 0xFFFF), UInt32(p.parameterAddress >> 48), p.value, offset)
        case .MIDI: let m = event.pointee.MIDI; MusicDeviceMIDIEvent(unit, UInt32(m.data.0), UInt32(m.data.1), UInt32(m.data.2), offset)
        default: break
        }
        next = event.pointee.head.next
      }
      guard let pull else { return AudioUnitRender(unit, flags, at, UInt32(bus), frames, out) }
      // Only for the time of this call: the block that gives the input isn't kept.
      return withoutActuallyEscaping(pull) { pull in
        let box = Unmanaged.passRetained(Pull(pull)); defer { box.release() }
        var call = AURenderCallbackStruct(inputProc: { user, flags, at, bus, frames, data in guard let data else { return kAudio_ParamError }; return Unmanaged<Pull>.fromOpaque(user).takeUnretainedValue().block(flags, at, frames, Int(bus), data) }, inputProcRefCon: box.toOpaque())
        for i in 0..<inputs { _ = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, i, &call, UInt32(MemoryLayout<AURenderCallbackStruct>.size)) }
        defer { var none = AURenderCallbackStruct(); for i in 0..<inputs { _ = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, i, &none, UInt32(MemoryLayout<AURenderCallbackStruct>.size)) } }
        return AudioUnitRender(unit, flags, at, UInt32(bus), frames, out)
      }
    }
  }
  private final class Pull { let block: AURenderPullInputBlock; init(_ block: @escaping AURenderPullInputBlock) { self.block = block } }

  open var renderBlock: AURenderBlock {
    let inner = internalRenderBlock, waiting = waiting
    return { [weak self] flags, at, frames, bus, out, pull in
      guard let self, allocated else { return kAudioUnitErr_Uninitialized }; guard frames <= maximumFramesToRender else { return kAudioUnitErr_TooManyFramesToProcess }
      let watching = lock.withLock { Array(self.observers.values) }; for one in watching { one([.unitRenderAction_PreRender], at, frames, bus) }
      let events = waiting.take(Int64(at.pointee.mSampleTime), Int64(frames)); defer { for one in events { UnsafeMutableRawPointer(one).deallocate() } }
      let status = inner(flags, at, frames, bus, out, events.first.map { UnsafePointer($0) }, pull)
      for one in watching { one(status == noErr ? [.unitRenderAction_PostRender] : [.unitRenderAction_PostRender, .unitRenderAction_PostRenderError], at, frames, bus) }; return status
    }
  }
  open func token(byAddingRenderObserver observer: @escaping AURenderObserver) -> Int { lock.withLock { let n = nextObserver; nextObserver += 1; observers[n] = observer; return n } }
  open func removeRenderObserver(_ token: Int) { _ = lock.withLock { observers.removeValue(forKey: token) } }

  open var scheduleParameterBlock: AUScheduleParameterBlock {
    let waiting = waiting
    return { time, ramp, address, value in waiting.add(time) { $0.pointee.parameter = AUParameterEvent(next: nil, eventSampleTime: time, eventType: ramp > 0 ? .parameterRamp : .parameter, reserved: (0, 0, 0), rampDurationSampleFrames: ramp, parameterAddress: address, value: value) } }
  }
  open var scheduleMIDIEventBlock: AUScheduleMIDIEventBlock? {
    guard isMusicDeviceOrEffect || componentDescription.componentType == kAudioUnitType_MIDIProcessor else { return nil }; let waiting = waiting
    return { time, cable, length, bytes in
      guard length > 0, length < 65536 else { return }
      waiting.add(time, extra: length) { event in
        event.pointee.MIDI = AUMIDIEvent(next: nil, eventSampleTime: time, eventType: bytes[0] == 0xF0 ? .midiSysEx : .MIDI, reserved: 0, length: UInt16(length), cable: cable, data: (0, 0, 0))
        UnsafeMutableRawPointer(event).advanced(by: MemoryLayout<AUMIDIEvent>.offset(of: \.data)!).copyMemory(from: bytes, byteCount: length)
      }
    }
  }
  open var scheduleMIDIEventListBlock: AUMIDIEventListBlock? {
    guard scheduleMIDIEventBlock != nil else { return nil }; let waiting = waiting
    return { time, cable, list in waiting.add(time) { $0.pointee.MIDIEventsList = AUMIDIEventList(next: nil, eventSampleTime: time, eventType: .midiEventList, reserved: 0, cable: cable, eventList: list.pointee) }; return noErr }
  }
  open var midiOutputEventBlock: AUMIDIOutputEventBlock?, midiOutputEventListBlock: AUMIDIEventListBlock?, musicalContextBlock: AUHostMusicalContextBlock?, transportStateBlock: AUHostTransportStateBlock?

  // MARK: Settings

  private var tree: AUParameterTree?
  /// Apple's units have one made from the parameters of the C unit, whose number is the identifier.
  open var parameterTree: AUParameterTree? {
    get { lock.withLock { if tree == nil, let unit { tree = Self.tree(unit) }; return tree } }
    set { lock.withLock { tree = newValue } }
  }
  private static func tree(_ unit: AudioUnit) -> AUParameterTree? {
    var size: UInt32 = 0; guard AudioUnitGetPropertyInfo(unit, kAudioUnitProperty_ParameterList, kAudioUnitScope_Global, 0, &size, nil) == noErr, size > 0 else { return nil }
    var ids = [AudioUnitParameterID](repeating: 0, count: Int(size) / 4); guard AudioUnitGetProperty(unit, kAudioUnitProperty_ParameterList, kAudioUnitScope_Global, 0, &ids, &size) == noErr else { return nil }
    let all = ids.compactMap { id -> AUParameter? in
      var info = AudioUnitParameterInfo(), size = UInt32(MemoryLayout<AudioUnitParameterInfo>.size); guard AudioUnitGetProperty(unit, kAudioUnitProperty_ParameterInfo, kAudioUnitScope_Global, id, &info, &size) == noErr else { return nil }
      let name = info.cfNameString.map { $0.takeRetainedValue() as String } ?? "\(id)"
      return AUParameterTree.createParameter(withIdentifier: "\(id)", name: name, address: UInt64(id), min: info.minValue, max: info.maxValue, unit: info.unit, unitName: nil, flags: info.flags, valueStrings: nil, dependentParameters: nil)
    }
    let tree = AUParameterTree.createTree(withChildren: all)
    tree.implementorValueObserver = { AudioUnitSetParameter(unit, UInt32(truncatingIfNeeded: $0.address), kAudioUnitScope_Global, 0, $1, 0) }
    tree.implementorValueProvider = { var value: AudioUnitParameterValue = 0; _ = AudioUnitGetParameter(unit, UInt32(truncatingIfNeeded: $0.address), kAudioUnitScope_Global, 0, &value); return value }
    return tree
  }
  open var allParameterValues: Bool { true }
  open func parametersForOverview(withCount count: Int) -> [NSNumber] { parameterTree?.allParameters.prefix(count).map { NSNumber(value: $0.address) } ?? [] }
  open var factoryPresets: [AUAudioUnitPreset]? { nil }
  open var currentPreset: AUAudioUnitPreset? { didSet { if let preset = currentPreset, preset.number < 0, let state = try? presetState(for: preset) { fullState = state } } }
  /// What describes the unit, and the values of its parameters by their address
  open var fullState: [String: Any]? {
    get {
      let c = componentDescription, values = Dictionary((parameterTree?.allParameters ?? []).map { (String($0.address), Double($0.value)) }) { $1 }
      return ["type": Int(c.componentType), "subtype": Int(c.componentSubType), "manufacturer": Int(c.componentManufacturer), "version": 0, "name": currentPreset?.name ?? "Untitled", "data": (try? PropertyListSerialization.data(fromPropertyList: values, format: .binary, options: 0)) ?? Data()]
    }
    set { guard let data = newValue?["data"] as? Data, let values = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Double] else { return }; for one in parameterTree?.allParameters ?? [] { if let value = values[String(one.address)] { one.value = AUValue(value) } } }
  }
  open var fullStateForDocument: [String: Any]? { get { fullState } set { fullState = newValue } }

  open var supportsUserPresets: Bool { false }
  private var folder: URL {
    func text(_ code: UInt32) -> String { String((0..<4).map { let c = UInt8(truncatingIfNeeded: code >> (24 - 8 * $0)); return c.isASCIIText ? Character(UnicodeScalar(c)) : "_" }) }
    let c = componentDescription; return URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Audio/Presets/" + [c.componentManufacturer, c.componentType, c.componentSubType].map(text).joined(separator: "-"))
  }
  private func file(_ preset: AUAudioUnitPreset) -> URL { folder.appendingPathComponent(preset.name.replacingOccurrences(of: "/", with: ":") + ".aupreset") }
  open var userPresets: [AUAudioUnitPreset] {
    let names = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []).filter { $0.pathExtension == "aupreset" }.sorted { $0.path < $1.path }
    return names.enumerated().map { let it = AUAudioUnitPreset(); it.number = -1 - $0.offset; it.name = $0.element.deletingPathExtension().lastPathComponent.replacingOccurrences(of: ":", with: "/"); return it }
  }
  open func saveUserPreset(_ userPreset: AUAudioUnitPreset) throws {
    guard userPreset.number < 0, !userPreset.name.isEmpty else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kAudio_ParamError)) }
    var state = fullState ?? [:]; state["name"] = userPreset.name; try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try PropertyListSerialization.data(fromPropertyList: state, format: .xml, options: 0).write(to: file(userPreset), options: .atomic)
  }
  open func deleteUserPreset(_ userPreset: AUAudioUnitPreset) throws { try FileManager.default.removeItem(at: file(userPreset)) }
  open func presetState(for userPreset: AUAudioUnitPreset) throws -> [String: Any] { try PropertyListSerialization.propertyList(from: Data(contentsOf: file(userPreset)), format: nil) as? [String: Any] ?? [:] }

  // MARK: Input and output of the device

  open var canPerformInput: Bool { unit != nil && componentDescription.componentType == kAudioUnitType_Output }
  open var canPerformOutput: Bool { canPerformInput }
  open var isInputEnabled = false, isOutputEnabled = true
  open var deviceInputLatency: TimeInterval { 0 }
  open var deviceOutputLatency: TimeInterval { 0 }
  open var outputProvider: AURenderPullInputBlock? {
    didSet {
      guard let unit else { return }; provider = outputProvider.map(Pull.init); var call = AURenderCallbackStruct()
      if let provider { call = AURenderCallbackStruct(inputProc: { user, flags, at, bus, frames, data in guard let data else { return kAudio_ParamError }; return Unmanaged<Pull>.fromOpaque(user).takeUnretainedValue().block(flags, at, frames, Int(bus), data) }, inputProcRefCon: Unmanaged.passUnretained(provider).toOpaque()) }
      _ = AudioUnitSetProperty(unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &call, UInt32(MemoryLayout<AURenderCallbackStruct>.size))
    }
  }
  private var provider: Pull?
  open var inputHandler: ((UnsafeMutablePointer<AudioUnitRenderActionFlags>, UnsafePointer<AudioTimeStamp>, AUAudioFrameCount, Int) -> Void)?
  open private(set) var isRunning = false
  open func startHardware() throws { guard let unit, canPerformOutput else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kAudioUnitErr_InvalidProperty)) }; let status = AudioOutputUnitStart(unit); guard status == noErr else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }; isRunning = true }
  open func stopHardware() { if let unit { AudioOutputUnitStop(unit) }; isRunning = false }
}
private extension UInt8 { var isASCIIText: Bool { (48...57).contains(self) || (65...90).contains(self) || (97...122).contains(self) } }

/// One of Apple's units, or an old one, behind the new interface. AUAudioUnit does that itself here.
open class AUAudioUnitV2Bridge: AUAudioUnit, @unchecked Sendable { open var audioUnit: AudioUnit? { nil } }
