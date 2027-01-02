import CoreFoundation
import Foundation

public typealias AUValue = Float
public typealias AUParameterAddress = UInt64
public typealias AUParameterObserverToken = UnsafeMutableRawPointer
public typealias AUParameterObserver = (AUParameterAddress, AUValue) -> Void
public typealias AUParameterRecordingObserver = (Int, UnsafePointer<AURecordedParameterEvent>) -> Void
public typealias AUParameterAutomationObserver = (Int, UnsafePointer<AUParameterAutomationEvent>) -> Void
public typealias AUImplementorValueObserver = (AUParameter, AUValue) -> Void
public typealias AUImplementorValueProvider = (AUParameter) -> AUValue
public typealias AUImplementorStringFromValueCallback = (AUParameter, UnsafePointer<AUValue>?) -> String
public typealias AUImplementorValueFromStringCallback = (AUParameter, String) -> AUValue
public typealias AUImplementorDisplayNameWithLengthCallback = (AUParameterNode, Int) -> String

/// A knob of an audio unit, or a group of them. AUAudioUnit makes a tree of these for each of Apple's units.
/*@objc(AUParameterNode)*/ /*@objcMembers*/ open class AUParameterNode: NSObject, @unchecked Sendable {
  open fileprivate(set) var identifier = "", displayName = ""
  fileprivate weak var parent: AUParameterNode?
  private struct Listener { var token: AUParameterObserverToken, value: AUParameterObserver?, record: AUParameterRecordingObserver?, automate: AUParameterAutomationObserver? }
  private var listeners: [Listener] = []
  private let lock = NSLock()
  private var own: (observer: AUImplementorValueObserver?, provider: AUImplementorValueProvider?, string: AUImplementorStringFromValueCallback?, parse: AUImplementorValueFromStringCallback?, name: AUImplementorDisplayNameWithLengthCallback?)
  public typealias AUParameterObserver = AudioToolbox.AUParameterObserver
  public typealias AUParameterRecordingObserver = AudioToolbox.AUParameterRecordingObserver
  public typealias AUImplementorValueObserver = AudioToolbox.AUImplementorValueObserver
  public typealias AUImplementorValueProvider = AudioToolbox.AUImplementorValueProvider
  public typealias AUImplementorStringFromValueCallback = AudioToolbox.AUImplementorStringFromValueCallback
  public typealias AUImplementorValueFromStringCallback = AudioToolbox.AUImplementorValueFromStringCallback
  public typealias AUImplementorDisplayNameWithLengthCallback = AudioToolbox.AUImplementorDisplayNameWithLengthCallback

  open var keyPath: String { guard let parent, !(parent is AUParameterTree) else { return identifier }; return parent.keyPath + "." + identifier }
  open func displayName(withLength maximumLength: Int) -> String { nearest(\.own.name).map { $0(self, maximumLength) } ?? String(displayName.prefix(maximumLength)) }
  // What a group sets holds for all that is in it.
  open var implementorValueObserver: AUImplementorValueObserver { get { nearest(\.own.observer) ?? { _, _ in } } set { own.observer = newValue } }
  open var implementorValueProvider: AUImplementorValueProvider { get { nearest(\.own.provider) ?? { $0.kept } } set { own.provider = newValue } }
  open var implementorStringFromValueCallback: AUImplementorStringFromValueCallback { get { nearest(\.own.string) ?? { $0.text($1?.pointee ?? $0.value) } } set { own.string = newValue } }
  open var implementorValueFromStringCallback: AUImplementorValueFromStringCallback { get { nearest(\.own.parse) ?? { $0.number($1) } } set { own.parse = newValue } }
  open var implementorDisplayNameWithLengthCallback: AUImplementorDisplayNameWithLengthCallback { get { nearest(\.own.name) ?? { String($0.displayName.prefix($1)) } } set { own.name = newValue } }
  private func nearest<T>(_ path: KeyPath<AUParameterNode, T?>) -> T? { var at: AUParameterNode? = self; while let node = at { if let it = node[keyPath: path] { return it }; at = node.parent }; return nil }

  /*@objc(tokenByAddingParameterObserver:)*/ open func token(byAddingParameterObserver observer: @escaping AUParameterObserver) -> AUParameterObserverToken { listen(observer, nil, nil) }
  /*@objc(tokenByAddingParameterRecordingObserver:)*/ open func token(byAddingParameterRecordingObserver observer: @escaping AUParameterRecordingObserver) -> AUParameterObserverToken { listen(nil, observer, nil) }
  /*@objc(tokenByAddingParameterAutomationObserver:)*/ open func token(byAddingParameterAutomationObserver observer: @escaping AUParameterAutomationObserver) -> AUParameterObserverToken { listen(nil, nil, observer) }
  private func listen(_ value: AUParameterObserver?, _ record: AUParameterRecordingObserver?, _ automate: AUParameterAutomationObserver?) -> AUParameterObserverToken {
    let token = AUParameterObserverToken.allocate(byteCount: 1, alignment: 1); lock.withLock { listeners.append(Listener(token: token, value: value, record: record, automate: automate)) }; return token
  }
  open func removeParameterObserver(_ token: AUParameterObserverToken) { lock.withLock { if let i = listeners.firstIndex(where: { $0.token == token }) { listeners.remove(at: i); token.deallocate() } } }
  fileprivate func tell(_ address: AUParameterAddress, _ value: AUValue, _ originator: AUParameterObserverToken?, _ host: UInt64, _ type: AUParameterAutomationEventType) {
    for one in lock.withLock({ listeners }) where one.token != originator {
      one.value?(address, value)
      if let record = one.record { var e = AURecordedParameterEvent(); e.hostTime = host; e.address = address; e.value = value; record(1, &e) }
      if let automate = one.automate { var e = AUParameterAutomationEvent(); e.hostTime = host; e.address = address; e.value = value; e.eventType = type; automate(1, &e) }
    }
    parent?.tell(address, value, originator, host, type)
  }
}
/*@objc(AUParameterGroup)*/ /*@objcMembers*/ open class AUParameterGroup: AUParameterNode, @unchecked Sendable {
  open fileprivate(set) var children: [AUParameterNode] = []
  open var allParameters: [AUParameter] { children.flatMap { ($0 as? AUParameterGroup)?.allParameters ?? ($0 as? AUParameter).map { [$0] } ?? [] } }
  fileprivate func fill(_ nodes: [AUParameterNode]) { children = nodes; for node in nodes { node.parent = self } }
  /// Apple's groups give their children for key-value coding.
  /*override*/ open func value(forKey key: String) -> Any? { children.first { $0.identifier == key } }
}
/*@objc(AUParameter)*/ /*@objcMembers*/ open class AUParameter: AUParameterNode, @unchecked Sendable {
  open fileprivate(set) var address: AUParameterAddress = 0, minValue: AUValue = 0, maxValue: AUValue = 1, unit = AudioUnitParameterUnit.generic, unitName: String?, flags: AudioUnitParameterOptions = [], valueStrings: [String]?, dependentParameters: [NSNumber]?
  fileprivate(set) var kept: AUValue = 0
  /// AUParameter keeps a value inside its bounds.
  open var value: AUValue { get { implementorValueProvider(self) } set { setValue(newValue, originator: nil) } }
  open func setValue(_ value: AUValue, originator: AUParameterObserverToken?) { setValue(value, originator: originator, atHostTime: 0) }
  open func setValue(_ value: AUValue, originator: AUParameterObserverToken?, atHostTime hostTime: UInt64) { setValue(value, originator: originator, atHostTime: hostTime, eventType: .value) }
  open func setValue(_ value: AUValue, originator: AUParameterObserverToken?, atHostTime hostTime: UInt64, eventType: AUParameterAutomationEventType) {
    kept = max(minValue, min(maxValue, value)); implementorValueObserver(self, kept); tell(address, kept, originator, hostTime, eventType)
  }
  open func string(fromValue value: UnsafePointer<AUValue>?) -> String { implementorStringFromValueCallback(self, value) }
  /*@objc(valueFromString:)*/ open func value(from string: String) -> AUValue { implementorValueFromStringCallback(self, string) }
  fileprivate func text(_ value: AUValue) -> String { if let names = valueStrings, names.indices.contains(Int(value - minValue)) { return names[Int(value - minValue)] }; return String(format: "%.2f", Double(value)) }
  fileprivate func number(_ text: String) -> AUValue { valueStrings?.firstIndex(of: text).map { AUValue($0) + minValue } ?? AUValue(text) ?? 0 }
}
/*@objc(AUParameterTree)*/ /*@objcMembers*/ open class AUParameterTree: AUParameterGroup, @unchecked Sendable {
  private lazy var byAddress = Dictionary(allParameters.map { ($0.address, $0) }) { first, _ in first }
  open func parameter(withAddress address: AUParameterAddress) -> AUParameter? { byAddress[address] }
  /// The audio units of the older kind have the address in three parts. AUAudioUnitV2Bridge packs them like this.
  open func parameter(withID paramID: AudioUnitParameterID, scope: AudioUnitScope, element: AudioUnitElement) -> AUParameter? { byAddress[UInt64(paramID) | UInt64(scope) << 32 | UInt64(element) << 48] }
  open class func createParameter(withIdentifier identifier: String, name: String, address: AUParameterAddress, min: AUValue, max: AUValue, unit: AudioUnitParameterUnit, unitName: String?, flags: AudioUnitParameterOptions = [], valueStrings: [String]?, dependentParameters: [NSNumber]?) -> AUParameter {
    let it = AUParameter(); it.identifier = identifier; it.displayName = name; it.address = address; it.minValue = min; it.maxValue = max; it.unit = unit; it.unitName = unitName; it.flags = flags; it.valueStrings = valueStrings; it.dependentParameters = dependentParameters; it.kept = Swift.max(min, Swift.min(max, 0)); return it
  }
  open class func createGroup(withIdentifier identifier: String, name: String, children: [AUParameterNode]) -> AUParameterGroup { let it = AUParameterGroup(); it.identifier = identifier; it.displayName = name; it.fill(children); return it }
  open class func createGroupTemplate(_ children: [AUParameterNode]) -> AUParameterGroup { let it = AUParameterGroup(); it.fill(children); return it }
  open class func createGroup(fromTemplate templateGroup: AUParameterGroup, identifier: String, name: String, addressOffset: AUParameterAddress) -> AUParameterGroup {
    func copy(_ node: AUParameterNode) -> AUParameterNode {
      if let p = node as? AUParameter { return createParameter(withIdentifier: p.identifier, name: p.displayName, address: p.address + addressOffset, min: p.minValue, max: p.maxValue, unit: p.unit, unitName: p.unitName, flags: p.flags, valueStrings: p.valueStrings, dependentParameters: p.dependentParameters) }
      return createGroup(withIdentifier: node.identifier, name: node.displayName, children: (node as! AUParameterGroup).children.map(copy))
    }
    return createGroup(withIdentifier: identifier, name: name, children: templateGroup.children.map(copy))
  }
  open class func createTree(withChildren children: [AUParameterNode]) -> AUParameterTree { let it = AUParameterTree(); it.fill(children); return it }
}
