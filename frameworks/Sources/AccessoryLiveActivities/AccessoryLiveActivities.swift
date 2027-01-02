// The names of Apple's AccessoryLiveActivities, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AccessoryLiveActivities: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class LiveActivityForwarding: NSObject, @unchecked Sendable, Identifiable {
  public static var featureID: String { "" }
  public convenience init(_ a: @escaping () -> any LiveActivityForwarding.AccessoryLiveActivitiesHandler) { self.init() }
}
extension LiveActivityForwarding { public protocol AccessoryLiveActivitiesHandler {
  func activate(for a: LiveActivityForwarding.Session)
  func sessionInvalidated()
  func activityUpdated(_ a: AccessoryLiveActivity)
  func activityUpdatedForAlert(_ a: AccessoryLiveActivity) -> Bool
} }
extension LiveActivityForwarding.AccessoryLiveActivitiesHandler {
  public func activate(for a: LiveActivityForwarding.Session) {  }
  public func sessionInvalidated() {  }
  public func activityUpdated(_ a: AccessoryLiveActivity) {  }
  public func activityUpdatedForAlert(_ a: AccessoryLiveActivity) -> Bool { false }
}
extension LiveActivityForwarding { open class Session: NSObject, @unchecked Sendable {
  open var liveActivities: [AccessoryLiveActivity] = []
} }
public enum AccessoryAuthorizationResult: Sendable, CaseIterable {
  case undetermined
  case allow
  case limited
  case deny
}
public struct AccessoryLiveActivity: @unchecked Sendable {
  public var activityIdentifier: String = ""
  public var sourceBundleIdentifier: String = ""
  public var sourceBundleName: String = ""
  public var content: AccessoryLiveActivity.Content? = nil
  public var sourceBundleIcon: AccessoryLiveActivity.IconFile? = nil
  init() {}
}
extension AccessoryLiveActivity { public struct Content: @unchecked Sendable {
  public var alert: AccessoryLiveActivity.Content.AlertMessage? = nil
  init() {}
} }
extension AccessoryLiveActivity.Content { public struct AlertMessage: @unchecked Sendable {
  public var title: String = ""
  public var body: String = ""
  init() {}
} }
extension AccessoryLiveActivity { public struct IconFile: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  init() {}
} }
