// Names of WidgetKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import Intents

func _missing<T>(_ what: String = #function) -> T { fatalError("WidgetKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("WidgetKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension WidgetInfo {
  public func widgetConfigurationIntent<Intent>(of: Intent.Type) -> Intent? { _idle(); return nil }
  /// What the person chose for a widget that is set up with Siri's intents. Nobody can choose yet.
  public var configuration: INIntent? { nil }
}
extension WidgetCenter {
  public func invalidateRelevance(ofKind: String) { _idle() }
}
extension WidgetCenter { public struct UserInfoKey: @unchecked Sendable {
  public static var family: String { "" }
  public static var kind: String { "" }
  public static var activityID: String { "" }
  init() {}
} }
public protocol WidgetPushHandler {
  func pushTokenDidChange(_ a: WidgetPushInfo, widgets: [WidgetInfo])
}
extension WidgetPushHandler {
  public func pushTokenDidChange(_ a: WidgetPushInfo, widgets: [WidgetInfo]) {  }
}
public struct WidgetPushInfo: @unchecked Sendable {
  public var token: Data = Data()
  init() {}
}
public struct PreviewRelevanceEntryBuilder: @unchecked Sendable {
  init() {}
}
public struct WidgetTexture: @unchecked Sendable {
  private var _which = ""
  public static var glass: WidgetTexture { var it = WidgetTexture(); it._which = "glass"; return it }
  public static var paper: WidgetTexture { var it = WidgetTexture(); it._which = "paper"; return it }
  init() {}
}
public struct WidgetMountingStyle: @unchecked Sendable {
  private var _which = ""
  public static var elevated: WidgetMountingStyle { var it = WidgetMountingStyle(); it._which = "elevated"; return it }
  public static var recessed: WidgetMountingStyle { var it = WidgetMountingStyle(); it._which = "recessed"; return it }
  init() {}
}
public struct RelevanceConfiguration: @unchecked Sendable {
  init() {}
}
public protocol RelevanceEntriesProvider {
  associatedtype Configuration
  associatedtype Entry
}
public struct RelevanceEntriesProviderContext: @unchecked Sendable {
  public var displaySize: CGSize = .zero
  public var isPreview: Bool = false
  init() {}
}
public protocol RelevanceEntry: Sendable {
}
public struct WidgetRelevance: @unchecked Sendable {
  init() {}
}
public struct WidgetRelevanceAttribute: @unchecked Sendable {
  public init(group: WidgetRelevanceGroup) {  }
  init() {}
}
public struct WidgetRelevanceGroup: @unchecked Sendable {
  private var _which = ""
  public static var automatic: WidgetRelevanceGroup { var it = WidgetRelevanceGroup(); it._which = "automatic"; return it }
  public static var ungrouped: WidgetRelevanceGroup { var it = WidgetRelevanceGroup(); it._which = "ungrouped"; return it }
  init() {}
  public static func named(_ a: String) -> WidgetRelevanceGroup { _idle(); return WidgetRelevanceGroup() }
}
open class ControlCenter: NSObject, @unchecked Sendable {
  public static let shared: ControlCenter = ControlCenter()
  open func currentControls() async throws -> [ControlInfo] { [] }
  open func reloadAllControls() { WidgetCenter.shared.reload() }
  open func reloadControls(ofKind: String) { WidgetCenter.shared.reload() }
}
public struct ControlInfo: Identifiable, @unchecked Sendable {
  public var kind: String = ""
  public var pushInfo: ControlPushInfo? = nil
  public var id: String = ""
  init() {}
  public func configurationIntent<Intent>(of: Intent.Type) -> Intent? { _idle(); return nil }
}
public protocol ControlPushHandler {
  func pushTokensDidChange(controls: [ControlInfo])
}
extension ControlPushHandler {
  public func pushTokensDidChange(controls: [ControlInfo]) {  }
}
public struct ControlPushInfo: @unchecked Sendable {
  public var token: Data = Data()
  init() {}
}
public let NSUserActivityTypeLiveActivity: String = "NSUserActivityTypeLiveActivity"
