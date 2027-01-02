import Foundation

// Parameters that change at a time within a buffer, or that glide from one value to another over many of them.

public struct AudioUnitParameter: @unchecked Sendable {
  public var mAudioUnit: AudioUnit, mParameterID: AudioUnitParameterID, mScope: AudioUnitScope, mElement: AudioUnitElement
  public init(mAudioUnit: AudioUnit, mParameterID: AudioUnitParameterID, mScope: AudioUnitScope, mElement: AudioUnitElement) { self.mAudioUnit = mAudioUnit; self.mParameterID = mParameterID; self.mScope = mScope; self.mElement = mElement }
}
public struct AudioUnitParameterEvent: Sendable {
  public struct __Unnamed_struct_ramp: Sendable { public var startBufferOffset: Int32 = 0, durationInFrames: UInt32 = 0, startValue: AudioUnitParameterValue = 0, endValue: AudioUnitParameterValue = 0; public init() {}
    public init(startBufferOffset: Int32, durationInFrames: UInt32, startValue: AudioUnitParameterValue, endValue: AudioUnitParameterValue) { self.startBufferOffset = startBufferOffset; self.durationInFrames = durationInFrames; self.startValue = startValue; self.endValue = endValue } }
  public struct __Unnamed_struct_immediate: Sendable { public var bufferOffset: UInt32 = 0, value: AudioUnitParameterValue = 0; public init() {}; public init(bufferOffset: UInt32, value: AudioUnitParameterValue) { self.bufferOffset = bufferOffset; self.value = value } }
  /// Two views of the same memory, as in C
  public struct __Unnamed_union_eventValues: Sendable {
    public var ramp = __Unnamed_struct_ramp(); public init() {}; public init(ramp: __Unnamed_struct_ramp) { self.ramp = ramp }; public init(immediate: __Unnamed_struct_immediate) { self.immediate = immediate }
    public var immediate: __Unnamed_struct_immediate {
      get { .init(bufferOffset: UInt32(bitPattern: ramp.startBufferOffset), value: Float(bitPattern: ramp.durationInFrames)) }
      set { ramp.startBufferOffset = Int32(bitPattern: newValue.bufferOffset); ramp.durationInFrames = newValue.value.bitPattern }
    }
  }
  public var scope: AudioUnitScope = 0, element: AudioUnitElement = 0, parameter: AudioUnitParameterID = 0, eventType = AUParameterEventType.parameterEvent_Immediate, eventValues = __Unnamed_union_eventValues()
  public init() {}
  public init(scope: AudioUnitScope, element: AudioUnitElement, parameter: AudioUnitParameterID, eventType: AUParameterEventType, eventValues: __Unnamed_union_eventValues) { self.scope = scope; self.element = element; self.parameter = parameter; self.eventType = eventType; self.eventValues = eventValues }
}
/// The parameters of one unit that are on their way. Places count from the start of the next buffer.
struct Ramps {
  struct One { var id, scope, element: UInt32, start: Int, length: Int, from: Float?, to: Float }
  private(set) var all: [One] = []
  var isEmpty: Bool { all.isEmpty }
  mutating func add(_ one: One) {
    // A new value for the same parameter ends what was going on, unless it comes later.
    if one.start <= 0 { all.removeAll { $0.id == one.id && $0.scope == one.scope && $0.element == one.element && $0.start <= 0 } }; all.append(one)
  }
  /// What the parameters are at the end of the next buffer.
  mutating func step(_ frames: Int, now: (One) -> Float, set: (One, Float) -> Void) {
    for i in all.indices {
      guard all[i].start < frames else { all[i].start -= frames; continue }
      let begin = all[i].from ?? now(all[i]); all[i].from = begin; all[i].start -= frames
      set(all[i], all[i].length <= 0 ? all[i].to : begin + (all[i].to - begin) * Float(min(1, Double(-all[i].start) / Double(all[i].length))))
    }
    all.removeAll { $0.from != nil && -$0.start >= $0.length }
  }
}
