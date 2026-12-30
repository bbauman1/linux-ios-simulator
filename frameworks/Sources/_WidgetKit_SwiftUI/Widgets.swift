@_exported import SwiftUI
@_exported import WidgetKit

// Widgets as apps declare them. Nothing shows a widget here, but its code is often part of the app too, because both use the same
// data. So everything compiles, and views that an app also shows on its own screens draw as usual.

@MainActor @preconcurrency public protocol Widget {
  associatedtype Body: WidgetConfiguration
  init()
  var body: Body { get }
}
@MainActor @preconcurrency public protocol WidgetBundle {
  associatedtype Body: Widget
  init()
  @WidgetBundleBuilder var body: Body { get }
}
extension Widget { public static func main() { print("Widgets are not shown here") } }
extension WidgetBundle { public static func main() { print("Widgets are not shown here") } }
/// Several widgets, or none.
public struct _Widgets: Widget {
  public init() {}
  public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
}
@resultBuilder public struct WidgetBundleBuilder {
  @MainActor public static func buildBlock() -> _Widgets { _Widgets() }
  @MainActor public static func buildBlock<each W: Widget>(_ widgets: repeat each W) -> _Widgets { _Widgets() }
  @MainActor public static func buildOptional(_ widget: _Widgets?) -> _Widgets { _Widgets() }
  @MainActor public static func buildEither(first widget: _Widgets) -> _Widgets { _Widgets() }
  @MainActor public static func buildEither(second widget: _Widgets) -> _Widgets { _Widgets() }
  @MainActor public static func buildLimitedAvailability(_ widget: _Widgets) -> _Widgets { _Widgets() }
}

// MARK: - Configurations

@MainActor @preconcurrency public protocol WidgetConfiguration {
  associatedtype Body: WidgetConfiguration
  var body: Body { get }
}
extension Never: WidgetConfiguration {}
extension WidgetConfiguration where Body == Never { public var body: Never { fatalError("\(Self.self) has no body") } }
public struct EmptyWidgetConfiguration: WidgetConfiguration { public typealias Body = Never; nonisolated public init() {} }

public struct StaticConfiguration<Content: View>: WidgetConfiguration {
  public typealias Body = Never
  let kind: String, content: (Any) -> Content
  public init<Provider: TimelineProvider>(kind: String, provider: Provider, @ViewBuilder content: @escaping (Provider.Entry) -> Content) {
    self.kind = kind
    self.content = { content($0 as! Provider.Entry) }
  }
}

/// How a widget looks and what it offers: kept nowhere, as nothing asks.
extension WidgetConfiguration {
  public func configurationDisplayName(_ name: Text) -> some WidgetConfiguration { self }
  public func configurationDisplayName(_ key: LocalizedStringKey) -> some WidgetConfiguration { self }
  @_disfavoredOverload public func configurationDisplayName<S: StringProtocol>(_ name: S) -> some WidgetConfiguration { self }
  public func description(_ text: Text) -> some WidgetConfiguration { self }
  public func description(_ key: LocalizedStringKey) -> some WidgetConfiguration { self }
  @_disfavoredOverload public func description<S: StringProtocol>(_ text: S) -> some WidgetConfiguration { self }
  public func supportedFamilies(_ families: [WidgetFamily]) -> some WidgetConfiguration { self }
  public func supplementalActivityFamilies(_ families: [ActivityFamily]) -> some WidgetConfiguration { self }
  public func contentMarginsDisabled() -> some WidgetConfiguration { self }
  public func containerBackgroundRemovable(_ removable: Bool = true) -> some WidgetConfiguration { self }
  public func disfavoredLocations(_ locations: [WidgetLocation], for families: [WidgetFamily]) -> some WidgetConfiguration { self }
  public func onBackgroundURLSessionEvents(matching identifier: String, _ handler: @escaping (_ identifier: String, _ completion: @escaping () -> Void) -> Void) -> some WidgetConfiguration { self }
  public func onBackgroundURLSessionEvents(matching: ((String) -> Bool)? = nil, _ handler: @escaping (_ identifier: String, _ completion: @escaping () -> Void) -> Void) -> some WidgetConfiguration { self }
  public func promptsForUserConfiguration() -> some WidgetConfiguration { self }
}
public struct WidgetLocation: Hashable, Sendable {
  let name: String
  public static let homeScreen = Self(name: "homeScreen"), lockScreen = Self(name: "lockScreen"), standBy = Self(name: "standBy"), iPhoneWidgetsOnMac = Self(name: "iPhoneWidgetsOnMac"), carPlay = Self(name: "carPlay")
}

// MARK: - Views in widgets

/// A preview at the size of a widget. Previews aren't shown here.
public struct WidgetPreviewContext: PreviewContext, Sendable {
  let family: WidgetFamily
  public init(family: WidgetFamily) { self.family = family }
  public subscript<Key: PreviewContextKey>(key: Key.Type) -> Key.Value { Key.defaultValue }
}

private struct FamilyKey: EnvironmentKey { static var defaultValue: WidgetFamily { .systemMedium } }
private struct RenderingKey: EnvironmentKey { static var defaultValue: WidgetRenderingMode { .fullColor } }
private struct ContainerKey: EnvironmentKey { static var defaultValue: Bool { true } }
private struct MarginsKey: EnvironmentKey { static var defaultValue: EdgeInsets { EdgeInsets() } }
extension EnvironmentValues {
  public var widgetFamily: WidgetFamily { get { self[FamilyKey.self] } set { self[FamilyKey.self] = newValue } }
  public var widgetRenderingMode: WidgetRenderingMode { get { self[RenderingKey.self] } set { self[RenderingKey.self] = newValue } }
  public var showsWidgetContainerBackground: Bool { get { self[ContainerKey.self] } set { self[ContainerKey.self] = newValue } }
  public var showsWidgetLabel: Bool { false }
  public var widgetContentMargins: EdgeInsets { get { self[MarginsKey.self] } set { self[MarginsKey.self] = newValue } }
}
extension View {
  nonisolated public func widgetURL(_ url: URL?) -> some View { self }
  nonisolated public func widgetAccentable(_ accentable: Bool = true) -> some View { self }
  nonisolated public func widgetLabel<S: StringProtocol>(_ label: S) -> some View { self }
  nonisolated public func widgetLabel<Label: View>(@ViewBuilder label: () -> Label) -> some View { self }
  nonisolated public func widgetCurvesContent(_ curves: Bool = true) -> some View { self }
}
extension Image {
  public func widgetAccentedRenderingMode(_ mode: WidgetAccentedRenderingMode?) -> some View { self }
}
public struct WidgetAccentedRenderingMode: Hashable, Sendable {
  let name: String
  public static let accented = Self(name: "accented"), desaturated = Self(name: "desaturated"), accentedDesaturated = Self(name: "accentedDesaturated"), fullColor = Self(name: "fullColor")
}
/// The backdrop of accessory widgets on the lock screen.
public struct AccessoryWidgetBackground: View {
  nonisolated public init() {}
  public var body: some View { Color.primary.opacity(0.12) }
}
public struct AccessoryWidgetGroup<Content: View>: View {
  let content: Content
  nonisolated public init(@ViewBuilder content: () -> Content) { self.content = content() }
  public var body: some View { HStack { content } }
}
