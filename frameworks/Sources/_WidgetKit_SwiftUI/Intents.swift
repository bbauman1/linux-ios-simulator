import AppIntents
import SwiftUI
import WidgetKit

// Widgets and controls that people set up with an App Intent.

public struct AppIntentRecommendation<Intent: WidgetConfigurationIntent> {
  let intent: Intent, description: Text
  public init(intent: Intent, description: Text) { (self.intent, self.description) = (intent, description) }
  public init(intent: Intent, description: LocalizedStringKey) { self.init(intent: intent, description: Text(description)) }
  @_disfavoredOverload public init<S: StringProtocol>(intent: Intent, description: S) { self.init(intent: intent, description: Text(description)) }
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

public struct AppIntentConfiguration<Intent: WidgetConfigurationIntent, Content: View>: WidgetConfiguration {
  public typealias Body = Never
  let kind: String, content: (Any) -> Content
  public init<Provider: AppIntentTimelineProvider>(kind: String, intent: Intent.Type = Intent.self, provider: Provider, @ViewBuilder content: @escaping (Provider.Entry) -> Content) where Provider.Intent == Intent {
    self.kind = kind
    self.content = { content($0 as! Provider.Entry) }
  }
}

// MARK: - Controls

@MainActor @preconcurrency public protocol ControlWidgetConfiguration {}
/// A control is written like a widget, and stands beside widgets in a bundle.
@MainActor @preconcurrency public protocol ControlWidget: Widget where Body == EmptyWidgetConfiguration {
  associatedtype Control: ControlWidgetConfiguration
  var body: Control { get }
}
extension ControlWidget { public var body: EmptyWidgetConfiguration { EmptyWidgetConfiguration() } }
@MainActor @preconcurrency public protocol ControlWidgetTemplate {}

public protocol ControlValueProvider {
  associatedtype Value
  var previewValue: Value { get }
  func currentValue() async throws -> Value
}
public protocol AppIntentControlValueProvider {
  associatedtype Configuration: ControlConfigurationIntent
  associatedtype Value
  func previewValue(configuration: Configuration) -> Value
  func currentValue(configuration: Configuration) async throws -> Value
}
public struct StaticControlConfiguration<Content: ControlWidgetTemplate>: ControlWidgetConfiguration {
  public init(kind: String, content: @escaping () -> Content) {}
  public init<Provider: ControlValueProvider>(kind: String, provider: Provider, content: @escaping (Provider.Value) -> Content) {}
}
public struct AppIntentControlConfiguration<Configuration: ControlConfigurationIntent, Content: ControlWidgetTemplate>: ControlWidgetConfiguration {
  public init(kind: String, intent: Configuration.Type = Configuration.self, content: @escaping (Configuration) -> Content) {}
  public init<Provider: AppIntentControlValueProvider>(kind: String, provider: Provider, content: @escaping (Provider.Value) -> Content) where Provider.Configuration == Configuration {}
}
extension ControlWidgetConfiguration {
  public func displayName(_ name: LocalizedStringResource) -> some ControlWidgetConfiguration { self }
  public func description(_ text: LocalizedStringResource) -> some ControlWidgetConfiguration { self }
  public func promptsForUserConfiguration() -> some ControlWidgetConfiguration { self }
}
extension ControlWidgetTemplate {
  public func tint(_ color: Color?) -> some ControlWidgetTemplate { self }
  public func disabled(_ disabled: Bool) -> some ControlWidgetTemplate { self }
}
public struct ControlWidgetButton<Label: View, ActionLabel: View, Action: AppIntent>: ControlWidgetTemplate {
  public init(action: Action, @ViewBuilder label: @escaping () -> Label) where ActionLabel == EmptyView {}
  public init(action: Action, @ViewBuilder label: @escaping () -> Label, @ViewBuilder actionLabel: @escaping (Bool) -> ActionLabel) {}
  public init(_ title: LocalizedStringKey, action: Action, @ViewBuilder actionLabel: @escaping (Bool) -> ActionLabel) where Label == Text {}
}
public struct ControlWidgetToggle<Label: View, ValueLabel: View, Action: SetValueIntent>: ControlWidgetTemplate {
  public init(isOn: Bool, action: Action, @ViewBuilder label: @escaping () -> Label, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) {}
  public init(_ title: LocalizedStringKey, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) where Label == Text {}
  @_disfavoredOverload public init<S: StringProtocol>(_ title: S, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) where Label == Text {}
}
extension View {
  nonisolated public func controlWidgetActionHint(_ hint: LocalizedStringKey) -> some View { self }
  nonisolated public func controlWidgetStatus(_ status: LocalizedStringKey) -> some View { self }
}
