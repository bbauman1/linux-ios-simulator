// What `import Foundation` brings along, and names that need a Swift declaration.
@_exported import FoundationInternationalization
@_exported import Dispatch
@_exported import SimDarwin

// FoundationEssentials has small versions of these for its own use. The Objective-C classes are the real ones.
public typealias Dimension = NSDimension
public typealias FileManager = NSFileManager
public typealias NotificationCenter = NSNotificationCenter
public typealias ProcessInfo = NSProcessInfo
public typealias FileManagerDelegate = NSFileManagerDelegate
public typealias NSErrorPointer = AutoreleasingUnsafeMutablePointer<NSError?>?

/// Each value goes to Objective-C as `String(format:)` passes it.
public func NSLog(_ format: String, _ values: any CVarArg...) {
  withVaList([String(format: format, arguments: values) as NSString]) { NSLogv("%@", $0) }
}

extension NSProcessInfo {
  /// The iOS version that UIKit shows apps, or 18.0 without UIKit.
  public var operatingSystemVersion: OperatingSystemVersion {
    if let set = getenv("SIMULATOR_RUNTIME_VERSION") {
      let parts = String(cString: set).split(separator: ".").map { Int($0) ?? 0 } + [0, 0, 0]
      return OperatingSystemVersion(majorVersion: parts[0], minorVersion: parts[1], patchVersion: parts[2])
    }
    var major = 18
    if let chosen = dlsym(nil, "SIMSystemVersion") { major = Int(unsafeBitCast(chosen, to: (@convention(c) () -> Int32).self)()) }
    return OperatingSystemVersion(majorVersion: major, minorVersion: major >= 27 ? 2 : 0, patchVersion: 0)
  }
  public func isOperatingSystemAtLeast(_ version: OperatingSystemVersion) -> Bool {
    let now = operatingSystemVersion
    return (now.majorVersion, now.minorVersion, now.patchVersion) >= (version.majorVersion, version.minorVersion, version.patchVersion)
  }
}

extension NSUbiquitousKeyValueStore {
  @discardableResult public func synchronize() -> Bool { __synchronize(); return true }
}

extension NSPointerFunctions.Options { // Options of value 0, which the compiler leaves out.
  public static var strongMemory: Self { [] }
  public static var objectPersonality: Self { [] }
}

// GNUstep has none of these, so nothing posts them: the simulated device never gets hot, low on power, or a new day.
extension NSProcessInfo {
  public enum ThermalState: Int, Sendable { case nominal, fair, serious, critical }
  public static let thermalStateDidChangeNotification = NSNotification.Name("NSProcessInfoThermalStateDidChangeNotification")
  public var thermalState: ThermalState { .nominal }
  public var isLowPowerModeEnabled: Bool { false }
}
extension NSNotification.Name {
  public static let NSProcessInfoPowerStateDidChange = Self("NSProcessInfoPowerStateDidChangeNotification")
  public static let NSSystemClockDidChange = Self("NSSystemClockDidChangeNotification"), NSCalendarDayChanged = Self("NSCalendarDayChangedNotification")
}
public let NSUbiquitousKeyValueStoreChangedKeysKey = "NSUbiquitousKeyValueStoreChangedKeysKey", NSUbiquitousKeyValueStoreChangeReasonKey = "NSUbiquitousKeyValueStoreChangeReasonKey"
public let NSUbiquitousKeyValueStoreServerChange = 0, NSUbiquitousKeyValueStoreInitialSyncChange = 1, NSUbiquitousKeyValueStoreQuotaViolationChange = 2, NSUbiquitousKeyValueStoreAccountChange = 3
