// Names of WidgetKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("WidgetKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("WidgetKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct StaticConfiguration: @unchecked Sendable {
  init() {}
}
public struct AppIntentConfiguration: @unchecked Sendable {
  init() {}
}
extension WidgetInfo {
  public func widgetConfigurationIntent<Intent>(of: Intent.Type) -> Intent? { _idle(); return nil }
}
public struct WidgetRenderingMode: @unchecked Sendable {
  private var _which = ""
  public static var fullColor: WidgetRenderingMode { var it = WidgetRenderingMode(); it._which = "fullColor"; return it }
  public static var accented: WidgetRenderingMode { var it = WidgetRenderingMode(); it._which = "accented"; return it }
  public static var vibrant: WidgetRenderingMode { var it = WidgetRenderingMode(); it._which = "vibrant"; return it }
  init() {}
}
public struct WidgetAccentedRenderingMode: @unchecked Sendable {
  private var _which = ""
  public static var accented: WidgetAccentedRenderingMode { var it = WidgetAccentedRenderingMode(); it._which = "accented"; return it }
  public static var accentedDesaturated: WidgetAccentedRenderingMode { var it = WidgetAccentedRenderingMode(); it._which = "accentedDesaturated"; return it }
  public static var desaturated: WidgetAccentedRenderingMode { var it = WidgetAccentedRenderingMode(); it._which = "desaturated"; return it }
  public static var fullColor: WidgetAccentedRenderingMode { var it = WidgetAccentedRenderingMode(); it._which = "fullColor"; return it }
  init() {}
}
public struct AccessoryWidgetBackground: @unchecked Sendable {
  public init() {  }
}
public struct WidgetLocation: @unchecked Sendable {
  private var _which = ""
  public static var carPlay: WidgetLocation { var it = WidgetLocation(); it._which = "carPlay"; return it }
  public static var iPhoneWidgetsOnMac: WidgetLocation { var it = WidgetLocation(); it._which = "iPhoneWidgetsOnMac"; return it }
  public static var homeScreen: WidgetLocation { var it = WidgetLocation(); it._which = "homeScreen"; return it }
  public static var lockScreen: WidgetLocation { var it = WidgetLocation(); it._which = "lockScreen"; return it }
  public static var smartStack: WidgetLocation { var it = WidgetLocation(); it._which = "smartStack"; return it }
  public static var standBy: WidgetLocation { var it = WidgetLocation(); it._which = "standBy"; return it }
  public static var watchFace: WidgetLocation { var it = WidgetLocation(); it._which = "watchFace"; return it }
  init() {}
}
public protocol TimelineProvider {
  associatedtype Entry
}
extension TimelineProvider {
}
public protocol AppIntentTimelineProvider {
  associatedtype Entry
  associatedtype Intent
}
extension AppIntentTimelineProvider {
}
public protocol IntentTimelineProvider {
  associatedtype Entry
  associatedtype Intent
}
extension IntentTimelineProvider {
}
public struct TimelineProviderContext: @unchecked Sendable {
  public var isPreview: Bool = false
  public var family: WidgetFamily = .systemSmall
  public var displaySize: CGSize = .zero
  private var _environmentVariants: TimelineProviderContext.EnvironmentVariants?; public var environmentVariants: TimelineProviderContext.EnvironmentVariants { get { _environmentVariants ?? TimelineProviderContext.EnvironmentVariants() } set { _environmentVariants = newValue } }
  init() {}
}
extension TimelineProviderContext { public struct EnvironmentVariants: @unchecked Sendable {
  init() {}
} }
extension TimelineEntry {
  public var date: Date { Date(timeIntervalSince1970: 0) }
}
extension TimelineReloadPolicy {
}
extension WidgetCenter {
  public func getCurrentConfigurations(_ a: @escaping (Result<[WidgetInfo], any Error>) -> Void) { _idle(); return a(.failure(_unavailable())) }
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
public struct PreviewActivityBuilder: @unchecked Sendable {
  init() {}
}
public struct PreviewRelevanceEntryBuilder: @unchecked Sendable {
  init() {}
}
public struct PreviewTimelineBuilder: @unchecked Sendable {
  init() {}
  public static func buildArray(_ a: [[any TimelineEntry]]) -> [any TimelineEntry] { _idle(); return [] }
  public static func buildExpression(_ a: some TimelineEntry) -> [any TimelineEntry] { _idle(); return [] }
  public static func buildPartialBlock(accumulated: [any TimelineEntry], next: [any TimelineEntry]) -> [any TimelineEntry] { _idle(); return [] }
  public static func buildPartialBlock(first: [any TimelineEntry]) -> [any TimelineEntry] { _idle(); return [] }
}
public struct WidgetPreviewContext: @unchecked Sendable {
  public init(family: WidgetFamily) {  }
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
public struct LevelOfDetail: @unchecked Sendable {
  private var _which = ""
  public static var `default`: LevelOfDetail { var it = LevelOfDetail(); it._which = "default"; return it }
  public static var simplified: LevelOfDetail { var it = LevelOfDetail(); it._which = "simplified"; return it }
  init() {}
}
public struct AccessoryWidgetGroup: @unchecked Sendable {
  init() {}
}
public struct AccessoryWidgetGroupStyle: @unchecked Sendable {
  private var _which = ""
  public static var automatic: AccessoryWidgetGroupStyle { var it = AccessoryWidgetGroupStyle(); it._which = "automatic"; return it }
  public static var circular: AccessoryWidgetGroupStyle { var it = AccessoryWidgetGroupStyle(); it._which = "circular"; return it }
  public static var roundedSquare: AccessoryWidgetGroupStyle { var it = AccessoryWidgetGroupStyle(); it._which = "roundedSquare"; return it }
  init() {}
}
extension TimelineEntryRelevance {
}
public struct RelevanceConfiguration: @unchecked Sendable {
  init() {}
}
public protocol RelevanceEntriesProvider {
  associatedtype Configuration
  associatedtype Entry
}
extension RelevanceEntriesProvider {
}
public struct RelevanceEntriesProviderContext: @unchecked Sendable {
  public var displaySize: CGSize = .zero
  public var isPreview: Bool = false
  init() {}
}
public protocol RelevanceEntry {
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
public struct AppIntentRecommendation: @unchecked Sendable {
  init() {}
}
public struct IntentConfiguration: @unchecked Sendable {
  init() {}
}
public struct IntentRecommendation: @unchecked Sendable {
  init() {}
}
public struct ActivityConfiguration: @unchecked Sendable {
  init() {}
}
public struct ActivityViewContext: @unchecked Sendable {
  public var isStale: Bool = false
  public var activityID: String = ""
  init() {}
}
public struct DynamicIsland: @unchecked Sendable {
  init() {}
  public func widgetURL(_ a: URL?) -> DynamicIsland { _idle(); return DynamicIsland() }
}
public struct DynamicIslandExpandedRegion: @unchecked Sendable {
  init() {}
}
public struct DynamicIslandExpandedRegionPosition: @unchecked Sendable {
  private var _which = ""
  public static var bottom: DynamicIslandExpandedRegionPosition { var it = DynamicIslandExpandedRegionPosition(); it._which = "bottom"; return it }
  public static var center: DynamicIslandExpandedRegionPosition { var it = DynamicIslandExpandedRegionPosition(); it._which = "center"; return it }
  public static var leading: DynamicIslandExpandedRegionPosition { var it = DynamicIslandExpandedRegionPosition(); it._which = "leading"; return it }
  public static var trailing: DynamicIslandExpandedRegionPosition { var it = DynamicIslandExpandedRegionPosition(); it._which = "trailing"; return it }
  init() {}
}
public struct DynamicIslandExpandedRegionVerticalPlacement: @unchecked Sendable {
  private var _which = ""
  public static var `default`: DynamicIslandExpandedRegionVerticalPlacement { var it = DynamicIslandExpandedRegionVerticalPlacement(); it._which = "default"; return it }
  public static var belowIfTooWide: DynamicIslandExpandedRegionVerticalPlacement { var it = DynamicIslandExpandedRegionVerticalPlacement(); it._which = "belowIfTooWide"; return it }
  init() {}
}
public struct DynamicIslandExpandedContent: @unchecked Sendable {
  init() {}
}
public struct DynamicIslandExpandedContentBuilder: @unchecked Sendable {
  init() {}
}
public struct DynamicIslandMode: @unchecked Sendable {
  private var _which = ""
  public static var compactLeading: DynamicIslandMode { var it = DynamicIslandMode(); it._which = "compactLeading"; return it }
  public static var compactTrailing: DynamicIslandMode { var it = DynamicIslandMode(); it._which = "compactTrailing"; return it }
  public static var expanded: DynamicIslandMode { var it = DynamicIslandMode(); it._which = "expanded"; return it }
  public static var minimal: DynamicIslandMode { var it = DynamicIslandMode(); it._which = "minimal"; return it }
  init() {}
}
public enum ActivityPreviewViewKind: Sendable {
  case content
  case dynamicIsland(ActivityPreviewViewKind.DynamicIslandPreviewViewState)
}
extension ActivityPreviewViewKind { public enum DynamicIslandPreviewViewState: Sendable {
  case compact
  case minimal
  case expanded
} }
public enum ActivityFamily: Sendable {
  case small
  case medium
}
public struct SupportedActivityFamiliesEnvironmentKey: @unchecked Sendable {
  init() {}
}
public struct StaticControlConfiguration: @unchecked Sendable {
  init() {}
}
public struct AppIntentControlConfiguration: @unchecked Sendable {
  init() {}
}
open class ControlCenter: NSObject, @unchecked Sendable {
  public static let shared: ControlCenter = ControlCenter()
  open func currentControls() async throws -> [ControlInfo] { throw _unavailable() }
  open func reloadAllControls() { _idle() }
  open func reloadControls(ofKind: String) { _idle() }
}
public struct ControlInfo: Identifiable, @unchecked Sendable {
  public var kind: String = ""
  public var pushInfo: ControlPushInfo? = nil
  public var id: String = ""
  init() {}
  public func configurationIntent<Intent>(of: Intent.Type) -> Intent? { _idle(); return nil }
}
public struct ControlWidgetButton: @unchecked Sendable {
  init() {}
}
public struct ControlWidgetButtonDefaultActionLabel: @unchecked Sendable {
  init() {}
}
public struct ControlWidgetToggle: @unchecked Sendable {
  init() {}
}
public struct ControlWidgetToggleDefaultLabel: @unchecked Sendable {
  init() {}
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
public protocol ControlValueProvider {
  associatedtype Value
  var previewValue: Self.Value { get }
  func currentValue() async throws -> Self.Value
}
extension ControlValueProvider {
  public func currentValue() async throws -> Self.Value { throw _unavailable() }
}
public protocol AppIntentControlValueProvider {
  associatedtype Configuration
  associatedtype Value
  func currentValue(configuration: Self.Configuration) async throws -> Self.Value
  func previewValue(configuration: Self.Configuration) -> Self.Value
}
extension AppIntentControlValueProvider {
  public func currentValue(configuration: Self.Configuration) async throws -> Self.Value { throw _unavailable() }
}
public let NSUserActivityTypeLiveActivity: String = "NSUserActivityTypeLiveActivity"
