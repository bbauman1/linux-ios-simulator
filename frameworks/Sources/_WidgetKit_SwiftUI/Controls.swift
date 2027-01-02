import WidgetKit
import SwiftUI
import AppIntents

// Controls of Control Center: a tile with the control's symbol and name.
@MainActor @preconcurrency public protocol ControlWidget {
  associatedtype Body: ControlWidgetConfiguration
  init()
  @ControlWidgetConfigurationBuilder var body: Body { get }
}
extension ControlWidget { public static func main() { WidgetGallery.start { var list = _WidgetList(); Self().body._add(to: &list); return list } } }
/// An app's own type gives its control in its body.
@MainActor @preconcurrency public protocol ControlWidgetConfiguration {
  associatedtype Body: ControlWidgetConfiguration = EmptyControlWidgetConfiguration
  @ControlWidgetConfigurationBuilder var body: Body { get }
  func _add(to list: inout _WidgetList)
}
extension ControlWidgetConfiguration { public func _add(to list: inout _WidgetList) { body._add(to: &list) } }
extension ControlWidgetConfiguration where Body == EmptyControlWidgetConfiguration { public var body: EmptyControlWidgetConfiguration { .init() } }
public struct EmptyControlWidgetConfiguration: ControlWidgetConfiguration { public typealias Body = Self; public init() {}; public var body: Self { self }; public func _add(to list: inout _WidgetList) {} }
@MainActor @resultBuilder public enum ControlWidgetConfigurationBuilder {
  public static func buildExpression<C: ControlWidgetConfiguration>(_ content: C) -> C { content }
  public static func buildBlock<C: ControlWidgetConfiguration>(_ configuration: C) -> C { configuration } }
@MainActor @preconcurrency public protocol ControlWidgetTemplate {
  associatedtype Body: ControlWidgetTemplate = EmptyControlWidgetTemplate
  @ControlWidgetTemplateBuilder var body: Body { get }
  var _tile: AnyView { get }
}
extension ControlWidgetTemplate { public var _tile: AnyView { body._tile } }
extension ControlWidgetTemplate where Body == EmptyControlWidgetTemplate { public var body: EmptyControlWidgetTemplate { .init() } }
public struct EmptyControlWidgetTemplate: ControlWidgetTemplate { public typealias Body = Self; public init() {}; public var body: Self { self }; public var _tile: AnyView { AnyView(EmptyView()) } }
@MainActor @resultBuilder public enum ControlWidgetTemplateBuilder {
  public static func buildExpression<C: ControlWidgetTemplate>(_ content: C) -> C { content }
  public static func buildBlock<C: ControlWidgetTemplate>(_ template: C) -> C { template } }

struct ControlConfiguration: ControlWidgetConfiguration { var item: _WidgetList.Item; func _add(to list: inout _WidgetList) { list.items.append(item) } }
@MainActor private func control(_ kind: String, _ tile: @escaping @MainActor (_ preview: Bool) async -> AnyView?) -> _WidgetList.Item {
  .init(kind: .control, id: kind, families: [.systemSmall], load: { _, preview, _ in (await tile(preview).map { [(Date(), $0)] } ?? [], .never) })
}
public struct StaticControlConfiguration<Content: ControlWidgetTemplate>: ControlWidgetConfiguration {
  let item: _WidgetList.Item
  public init(kind: String, @ControlWidgetTemplateBuilder content: @escaping () -> Content) { item = control(kind) { _ in content()._tile } }
  public init<Provider: ControlValueProvider>(kind: String, provider: Provider, @ControlWidgetTemplateBuilder content: @escaping (Provider.Value) -> Content) {
    item = control(kind) { preview in preview ? content(provider.previewValue)._tile : content((try? await provider.currentValue()) ?? provider.previewValue)._tile }
  }
  public func _add(to list: inout _WidgetList) { list.items.append(item) }
}
public struct AppIntentControlConfiguration<Configuration: ControlConfigurationIntent, Content: ControlWidgetTemplate>: ControlWidgetConfiguration {
  let item: _WidgetList.Item
  public init(kind: String, intent: Configuration.Type = Configuration.self, @ControlWidgetTemplateBuilder content: @escaping (Configuration) -> Content) { item = control(kind) { _ in content(Configuration())._tile } }
  public init<Provider: AppIntentControlValueProvider>(kind: String, provider: Provider, @ControlWidgetTemplateBuilder content: @escaping (Provider.Value) -> Content) where Provider.Configuration == Configuration {
    item = control(kind) { preview in
      let intent = Configuration(), old = provider.previewValue(configuration: intent); return content(preview ? old : (try? await provider.currentValue(configuration: intent)) ?? old)._tile
    }
  }
  public func _add(to list: inout _WidgetList) { list.items.append(item) }
}
extension ControlWidgetConfiguration {
  private func with(_ change: (inout _WidgetList.Item) -> Void) -> some ControlWidgetConfiguration { var list = _WidgetList(); _add(to: &list); change(&list.items[0]); return ControlConfiguration(item: list.items[0]) }
  public func displayName(_ name: LocalizedStringResource) -> some ControlWidgetConfiguration { with { $0.name = Text(name) } }
  public func description(_ text: LocalizedStringResource) -> some ControlWidgetConfiguration { with { $0.details = Text(text) } }
  public func promptsForUserConfiguration() -> some ControlWidgetConfiguration { self }
  public func pushHandler<Handler: ControlPushHandler>(_ handler: Handler.Type) -> some ControlWidgetConfiguration { self }
}

struct Tile: View {
  let label: AnyView, on: Bool, tint: Color?, act: @MainActor () -> Void
  var body: some View {
    Button(action: act) { label.labelStyle(TileLabelStyle(on: on, tint: tint)).frame(width: 158, height: 70).background(Color.black.opacity(0.35)).clipShape(Capsule()) }.buttonStyle(.plain)
  }
}
private struct TileLabelStyle: LabelStyle {
  let on: Bool, tint: Color?
  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: 10) {
      configuration.icon.font(.system(size: 22)).foregroundStyle(on ? Color.white : Color.white.opacity(0.9)).frame(width: 50, height: 50).background(on ? tint ?? .blue : Color.white.opacity(0.15)).clipShape(Circle())
      configuration.title.font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
    }.padding(.horizontal, 10)
  }
}
@MainActor private func run<Intent: AppIntent>(_ intent: Intent) { Task { _ = try? await intent.perform(); Reloads.shared.count += 1 } }
public struct ControlWidgetButton<Label: View, Action: AppIntent>: ControlWidgetTemplate {
  let label: Label, action: Action
  public init(action: Action, @ViewBuilder label: () -> Label) { self.action = action; self.label = label() }
  public init(action: Action, @ViewBuilder label: () -> Label, @ViewBuilder actionLabel: @escaping (Bool) -> some View) { self.action = action; self.label = label() }
  public var _tile: AnyView { let action = action; return AnyView(Tile(label: AnyView(label), on: false, tint: nil) { run(action) }) }
}
extension ControlWidgetButton where Label == Text {
  public init(_ title: LocalizedStringKey, action: Action) { self.init(action: action) { Text(title) } }
  @_disfavoredOverload public init(_ title: LocalizedStringResource, action: Action) { self.init(action: action) { Text(title) } }
}
public struct ControlWidgetToggle<Label: View, ValueLabel: View, Action: SetValueIntent>: ControlWidgetTemplate where Action.ValueType == Bool {
  let label: Label, isOn: Bool, action: Action, value: (Bool) -> ValueLabel
  public init(isOn: Bool, action: Action, @ViewBuilder label: () -> Label, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) { self.isOn = isOn; self.action = action; self.label = label(); value = valueLabel }
  public var _tile: AnyView {
    var action = action; action.value = !isOn; let next = action
    // The value's label brings the symbol, the control's own the name.
    return AnyView(Tile(label: AnyView(SwiftUI.Label { VStack(alignment: .leading, spacing: 0) { label; value(isOn).labelStyle(.titleOnly).opacity(0.7) } } icon: { value(isOn).labelStyle(.iconOnly) }), on: isOn, tint: nil) { run(next) })
  }
}
extension ControlWidgetToggle where Label == Text {
  public init(_ title: LocalizedStringKey, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) { self.init(isOn: isOn, action: action, label: { Text(title) }, valueLabel: valueLabel) }
  @_disfavoredOverload public init(_ title: LocalizedStringResource, isOn: Bool, action: Action, @ViewBuilder valueLabel: @escaping (Bool) -> ValueLabel) { self.init(isOn: isOn, action: action, label: { Text(title) }, valueLabel: valueLabel) }
}
extension ControlWidgetTemplate {
  public func tint(_ color: Color?) -> some ControlWidgetTemplate { ChangedTemplate(_tile: AnyView(_tile.tint(color))) }
  public func disabled(_ disabled: Bool) -> some ControlWidgetTemplate { ChangedTemplate(_tile: AnyView(_tile.disabled(disabled))) }
  /// Hides the words while the device is locked, which this one never is.
  public func privacySensitive(_ sensitive: Bool = true) -> some ControlWidgetTemplate { ChangedTemplate(_tile: AnyView(_tile.privacySensitive(sensitive))) }
}
struct ChangedTemplate: ControlWidgetTemplate { let _tile: AnyView }
extension View {
  /// Words for the control's state and for what the Action button does. The tiles here show neither.
  public func controlWidgetStatus(_ status: LocalizedStringResource) -> some View { self }
  public func controlWidgetActionHint(_ hint: LocalizedStringResource) -> some View { self }
}
