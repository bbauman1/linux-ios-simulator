import Foundation
import FoundationAdditions
import AppIntents
import Intents
import notify

/// What a widget is drawn for.
public struct TimelineProviderContext: Sendable {
  /// The values that the view may be drawn with. `_WidgetKit_SwiftUI` adds the ones that are SwiftUI's.
  public struct EnvironmentVariants: Sendable { public var displayScale: [CGFloat]? { [3] } }
  public let family: WidgetFamily, isPreview: Bool, displaySize: CGSize
  public var environmentVariants: EnvironmentVariants { EnvironmentVariants() }
  public init(_simulator family: WidgetFamily, isPreview: Bool, displaySize: CGSize) { self.family = family; self.isPreview = isPreview; self.displaySize = displaySize }
}
public protocol TimelineProvider {
  associatedtype Entry: TimelineEntry
  typealias Context = TimelineProviderContext
  func placeholder(in context: Context) -> Entry
  @preconcurrency func getSnapshot(in context: Context, completion: @escaping @Sendable (Entry) -> Void)
  @preconcurrency func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<Entry>) -> Void)
}
public protocol AppIntentTimelineProvider {
  associatedtype Entry: TimelineEntry
  associatedtype Intent: WidgetConfigurationIntent
  typealias Context = TimelineProviderContext
  func placeholder(in context: Context) -> Entry
  func snapshot(for configuration: Intent, in context: Context) async -> Entry
  func timeline(for configuration: Intent, in context: Context) async -> Timeline<Entry>
  func recommendations() -> [AppIntentRecommendation<Intent>]
}
extension AppIntentTimelineProvider { public func recommendations() -> [AppIntentRecommendation<Intent>] { [] } }
public protocol IntentTimelineProvider {
  associatedtype Entry: TimelineEntry
  associatedtype Intent: INIntent
  typealias Context = TimelineProviderContext
  func placeholder(in context: Context) -> Entry
  @preconcurrency func getSnapshot(for configuration: Intent, in context: Context, completion: @escaping @Sendable (Entry) -> Void)
  @preconcurrency func getTimeline(for configuration: Intent, in context: Context, completion: @escaping @Sendable (Timeline<Entry>) -> Void)
  func recommendations() -> [IntentRecommendation<Intent>]
}
extension IntentTimelineProvider { public func recommendations() -> [IntentRecommendation<Intent>] { [] } }
public struct AppIntentRecommendation<Intent: WidgetConfigurationIntent>: @unchecked Sendable {
  public let intent: Intent, description: String
  public init(intent: Intent, description: LocalizedStringResource) { self.intent = intent; self.description = String(localized: description) }
  @_disfavoredOverload public init<S: StringProtocol>(intent: Intent, description: S) { self.intent = intent; self.description = String(description) }
}
public struct IntentRecommendation<Intent: INIntent>: @unchecked Sendable {
  public let intent: Intent, description: String
  public init<S: StringProtocol>(intent: Intent, description: S) { self.intent = intent; self.description = String(description) }
}

/// Values that a control in Control Center shows.
public protocol ControlValueProvider<Value> {
  associatedtype Value
  var previewValue: Value { get }
  func currentValue() async throws -> Value
}
public protocol AppIntentControlValueProvider<Value> {
  associatedtype Value
  associatedtype Configuration: ControlConfigurationIntent
  func previewValue(configuration: Configuration) -> Value
  func currentValue(configuration: Configuration) async throws -> Value
}

/// An app and its widgets are programs of their own. The app tells the other one with a notification of the system that it has something new.
extension WidgetCenter {
  public static let _simulatorReload = "tapsim.widgets.reload"
  /// What the app has just put into its defaults has to be on disk before the widgets look.
  func reload() {
    #if SIM_OBJC_RUNTIME
    UserDefaults.standard.synchronize()
    #else
    _saveDefaults()
    #endif
    _ = notify_post(Self._simulatorReload)
  }
}
