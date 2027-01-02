import Dispatch
import Foundation

extension ProcessInfo {
  public enum ThermalState: Int, Sendable { case nominal, fair, serious, critical }
  public struct ActivityOptions: OptionSet, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let idleDisplaySleepDisabled = Self(rawValue: 1 << 40), idleSystemSleepDisabled = Self(rawValue: 1 << 20)
    public static let suddenTerminationDisabled = Self(rawValue: 1 << 14), automaticTerminationDisabled = Self(rawValue: 1 << 15)
    public static let userInitiated = Self(rawValue: 0x00FF_FFFF | 1 << 20), userInitiatedAllowingIdleSystemSleep = Self(rawValue: 0x00FF_FFFF & ~(1 << 20))
    public static let background = Self(rawValue: 0xFF), latencyCritical = Self(rawValue: 0xFF_0000_0000), userInteractive: Self = [.userInitiated, .latencyCritical]
  }
  public static let thermalStateDidChangeNotification = Notification.Name("NSProcessInfoThermalStateDidChangeNotification")
  /// `SIM_THERMAL_STATE` can be `fair`, `serious` or `critical`.
  public var thermalState: ThermalState {
    switch environment["SIM_THERMAL_STATE"] { case "fair": .fair; case "serious": .serious; case "critical": .critical; default: .nominal }
  }
  /// True if `SIM_LOW_POWER_MODE` is 1.
  public var isLowPowerModeEnabled: Bool { environment["SIM_LOW_POWER_MODE"] == "1" }
  public var isiOSAppOnMac: Bool { false }
  public var isMacCatalystApp: Bool { false }

  public func beginActivity(options: ActivityOptions = [], reason: String) -> any NSObjectProtocol { NSObject() }
  public func endActivity(_ activity: any NSObjectProtocol) {}
  public func performActivity(options: ActivityOptions = [], reason: String, using block: () -> Void) { block() }
  /// The time is never cut short here, so the block is only called once, with false.
  public func performExpiringActivity(withReason reason: String, using block: @escaping @Sendable (Bool) -> Void) {
    DispatchQueue.global().async { block(false) }
  }
}
extension Notification.Name {
  public static let NSProcessInfoPowerStateDidChange = Self("NSProcessInfoPowerStateDidChangeNotification")
}

/// Linux Foundation has no autoreleased objects, so this only runs the closure.
// UIKit has one that really empties a pool, which goes first.
@_disfavoredOverload public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result { try body() }

// MARK: Memory pressure
public protocol DispatchSourceMemoryPressure: DispatchSourceProtocol {}
extension DispatchSource: DispatchSourceMemoryPressure {}
extension DispatchSource {
  public struct MemoryPressureEvent: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let normal = Self(rawValue: 1), warning = Self(rawValue: 2), critical = Self(rawValue: 4), all: Self = [.normal, .warning, .critical]
  }
  /// Nothing sets this off by itself. `SimulatorMemoryPressure` posted to the default notification center does, with the event
  /// (1, 2 or 4) as an Int in the user info under "event".
  public class func makeMemoryPressureSource(eventMask: MemoryPressureEvent, queue: DispatchQueue? = nil) -> any DispatchSourceMemoryPressure {
    let source = DispatchSource.makeUserDataOrSource(queue: queue) as! DispatchSource
    let link = Link(source, eventMask)
    link.observer = NotificationCenter.default.addObserver(forName: .init("SimulatorMemoryPressure"), object: nil, queue: nil) { note in
      guard let source = link.source else { return link.stop() }
      let event = (note.userInfo?["event"] as? Int).map(UInt.init(bitPattern:)) ?? 2
      if link.mask.contains(MemoryPressureEvent(rawValue: event)), !source.isCancelled { (source as any DispatchSourceUserDataOr).or(data: event) }
    }
    return source
  }
  private final class Link: @unchecked Sendable {
    weak var source: DispatchSource?
    let mask: MemoryPressureEvent
    var observer: (any NSObjectProtocol)?
    init(_ source: DispatchSource, _ mask: MemoryPressureEvent) { self.source = source; self.mask = mask }
    func stop() { if let observer { NotificationCenter.default.removeObserver(observer) }; observer = nil }
  }
}
extension DispatchSourceMemoryPressure {
  public var data: DispatchSource.MemoryPressureEvent { .init(rawValue: (self as any DispatchSourceProtocol).data) }
  public var mask: DispatchSource.MemoryPressureEvent { .all }
}
#if !SIM_OBJC_RUNTIME
extension Unmanaged {
  /// Given back when the main thread has finished what it is doing, as with Apple's pools.
  public func autorelease() -> Unmanaged<Instance> {
    nonisolated(unsafe) let held = self; DispatchQueue.main.async { held.release() }; return self
  }
}
#endif
