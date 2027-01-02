@_exported import WidgetKit
@_spi(Host) import SwiftUI
import _AppIntents_SwiftUI  // also loads its `Button(intent:)` for files that only import WidgetKit
import Intents
import ActivityKit

/// What a program with widgets has to show. Each configuration adds its own.
@MainActor public struct _WidgetList {
  struct Item {
    enum Kind { case widget, activity, control }
    enum Next { case end, never, after(Date) }
    var kind: Kind, id: String, families: [WidgetFamily], name: Text? = nil, details: Text? = nil, margins = true
    /// The views of a timeline and when each one starts. `preview` asks for the placeholder, which is drawn at once.
    var load: @MainActor (_ family: WidgetFamily, _ preview: Bool, _ size: CGSize) async -> ([(Date, AnyView)], Next)
    /// The other looks of a Live Activity.
    var islands: @MainActor () -> [_Island] = { [] }
  }
  var items: [Item] = []
}

// MARK: Widgets
@MainActor @preconcurrency public protocol WidgetConfiguration {
  associatedtype Body: WidgetConfiguration
  var body: Body { get }
  func _add(to list: inout _WidgetList)
}
extension WidgetConfiguration { public func _add(to list: inout _WidgetList) { body._add(to: &list) } }
extension Never: WidgetConfiguration {}
public protocol _OneConfiguration: WidgetConfiguration where Body == Never {}
extension _OneConfiguration { public var body: Never { fatalError("a configuration of the system has no body") } }

@MainActor @preconcurrency public protocol Widget {
  associatedtype Body: WidgetConfiguration
  init()
  var body: Body { get }
  func _addWidgets(to list: inout _WidgetList)
}
extension Widget {
  public func _addWidgets(to list: inout _WidgetList) { body._add(to: &list) }
  public static func main() { WidgetGallery.start { var list = _WidgetList(); Self()._addWidgets(to: &list); return list } }
}
@MainActor @preconcurrency public protocol WidgetBundle {
  associatedtype Body: Widget
  init()
  @WidgetBundleBuilder var body: Body { get }
}
extension WidgetBundle { public static func main() { WidgetGallery.start { var list = _WidgetList(); Self().body._addWidgets(to: &list); return list } } }

/// Several widgets, as a bundle's body lists them.
public struct _WidgetGroup: Widget {
  let add: @MainActor (inout _WidgetList) -> Void
  public init() { add = { _ in } }
  init(_ add: @escaping @MainActor (inout _WidgetList) -> Void) { self.add = add }
  public var body: some WidgetConfiguration { EmptyWidgetConfiguration() }
  public func _addWidgets(to list: inout _WidgetList) { add(&list) }
}
@MainActor @resultBuilder public enum WidgetBundleBuilder {
  public static func buildExpression<W: Widget>(_ widget: W) -> _WidgetGroup { _WidgetGroup { widget._addWidgets(to: &$0) } }
  public static func buildExpression<C: ControlWidget>(_ control: C) -> _WidgetGroup { _WidgetGroup { control.body._add(to: &$0) } }
  public static func buildBlock(_ parts: _WidgetGroup...) -> _WidgetGroup { _WidgetGroup { list in parts.forEach { $0.add(&list) } } }
  public static func buildOptional(_ part: _WidgetGroup?) -> _WidgetGroup { part ?? _WidgetGroup() }
  public static func buildEither(first: _WidgetGroup) -> _WidgetGroup { first }
  public static func buildEither(second: _WidgetGroup) -> _WidgetGroup { second }
  public static func buildLimitedAvailability(_ part: _WidgetGroup) -> _WidgetGroup { part }
}
public struct EmptyWidgetConfiguration: _OneConfiguration { public init() {}; public func _add(to list: inout _WidgetList) {} }

private let everywhere: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
@MainActor private func views<Entry: TimelineEntry, Content: View>(_ timeline: Timeline<Entry>, _ content: (Entry) -> Content) -> ([(Date, AnyView)], _WidgetList.Item.Next) {
  (timeline.entries.map { ($0.date, AnyView(content($0))) }, timeline.policy == .atEnd ? .end : timeline.policy._date.map { .after($0) } ?? .never)
}
private struct Box<T>: @unchecked Sendable { let value: T }
/// A completion that a provider calls once, on any thread.
private func once<T>(_ body: (@escaping @Sendable (T) -> Void) -> Void) async -> T {
  let box: Box<T> = await withCheckedContinuation { done in body { done.resume(returning: Box(value: $0)) } }
  return box.value
}
public struct StaticConfiguration<Content: View>: _OneConfiguration {
  let item: _WidgetList.Item
  public init<Provider: TimelineProvider>(kind: String, provider: Provider, @ViewBuilder content: @escaping (Provider.Entry) -> Content) {
    item = .init(kind: .widget, id: kind, families: everywhere, load: { family, preview, size in
      let context = TimelineProviderContext(_simulator: family, isPreview: preview, displaySize: size)
      if preview { return views(Timeline(entries: [provider.placeholder(in: context)], policy: .never), content) }
      return views(await once { provider.getTimeline(in: context, completion: $0) }, content)
    })
  }
  public func _add(to list: inout _WidgetList) { list.items.append(item) }
}
/// The widget is set up as it comes, with the default values of its intent: there is nothing to change them with.
public struct AppIntentConfiguration<Intent: WidgetConfigurationIntent, Content: View>: _OneConfiguration {
  let item: _WidgetList.Item
  public init<Provider: AppIntentTimelineProvider>(kind: String, intent: Intent.Type = Intent.self, provider: Provider, @ViewBuilder content: @escaping (Provider.Entry) -> Content) where Provider.Intent == Intent {
    item = .init(kind: .widget, id: kind, families: everywhere, load: { family, preview, size in
      let context = TimelineProviderContext(_simulator: family, isPreview: preview, displaySize: size)
      if preview { return views(Timeline(entries: [provider.placeholder(in: context)], policy: .never), content) }
      return views(await provider.timeline(for: Intent(), in: context), content)
    })
  }
  public func _add(to list: inout _WidgetList) { list.items.append(item) }
}
public struct IntentConfiguration<Intent: INIntent, Content: View>: _OneConfiguration {
  let item: _WidgetList.Item
  public init<Provider: IntentTimelineProvider>(kind: String, intent: Intent.Type, provider: Provider, @ViewBuilder content: @escaping (Provider.Entry) -> Content) where Provider.Intent == Intent {
    item = .init(kind: .widget, id: kind, families: everywhere, load: { family, preview, size in
      let context = TimelineProviderContext(_simulator: family, isPreview: preview, displaySize: size)
      if preview { return views(Timeline(entries: [provider.placeholder(in: context)], policy: .never), content) }
      return views(await once { provider.getTimeline(for: Intent._simDefaults(), in: context, completion: $0) }, content)
    })
  }
  public func _add(to list: inout _WidgetList) { list.items.append(item) }
}

/// A configuration with something changed about each widget in it.
struct ChangedConfiguration<Base: WidgetConfiguration>: _OneConfiguration {
  let base: Base, change: @MainActor (inout _WidgetList.Item) -> Void
  func _add(to list: inout _WidgetList) { let start = list.items.count; base._add(to: &list); for i in start..<list.items.count { change(&list.items[i]) } }
}
extension WidgetConfiguration {
  private func with(_ change: @escaping @MainActor (inout _WidgetList.Item) -> Void) -> ChangedConfiguration<Self> { .init(base: self, change: change) }
  public func supportedFamilies(_ families: [WidgetFamily]) -> some WidgetConfiguration { with { if $0.kind == .widget { $0.families = families } } }
  public func configurationDisplayName(_ name: Text) -> some WidgetConfiguration { with { $0.name = name } }
  public func configurationDisplayName(_ name: LocalizedStringKey) -> some WidgetConfiguration { with { $0.name = Text(name) } }
  @_disfavoredOverload public func configurationDisplayName<S: StringProtocol>(_ name: S) -> some WidgetConfiguration { with { $0.name = Text(name) } }
  @_disfavoredOverload public func configurationDisplayName(_ name: LocalizedStringResource) -> some WidgetConfiguration { with { $0.name = Text(name) } }
  public func description(_ text: Text) -> some WidgetConfiguration { with { $0.details = text } }
  public func description(_ text: LocalizedStringKey) -> some WidgetConfiguration { with { $0.details = Text(text) } }
  @_disfavoredOverload public func description<S: StringProtocol>(_ text: S) -> some WidgetConfiguration { with { $0.details = Text(text) } }
  @_disfavoredOverload public func description(_ text: LocalizedStringResource) -> some WidgetConfiguration { with { $0.details = Text(text) } }
  public func contentMarginsDisabled() -> some WidgetConfiguration { with { $0.margins = false } }
  // What only matters on a real Home Screen
  public func containerBackgroundRemovable(_ removable: Bool = true) -> some WidgetConfiguration { self }
  public func disfavoredLocations(_ locations: [WidgetLocation], for families: [WidgetFamily]) -> some WidgetConfiguration { self }
  public func promptsForUserConfiguration() -> some WidgetConfiguration { self }
  public func supplementalActivityFamilies(_ families: [ActivityFamily]) -> some WidgetConfiguration { self }
  public func supportedMountingStyles(_ styles: [WidgetMountingStyle]) -> some WidgetConfiguration { self }
  public func widgetTexture(_ texture: WidgetTexture) -> some WidgetConfiguration { self }
  public func associatedKind(_ kind: String) -> some WidgetConfiguration { self }
  public func pushHandler<Handler: WidgetPushHandler>(_ handler: Handler.Type) -> some WidgetConfiguration { self }
  public func onBackgroundURLSessionEvents(matching: ((String) -> Bool)? = nil, _ urlSessionEvent: @escaping (String, @escaping () -> Void) -> Void) -> some WidgetConfiguration { self }
  public func onBackgroundURLSessionEvents(matching: String, _ urlSessionEvent: @escaping (String, @escaping () -> Void) -> Void) -> some WidgetConfiguration { self }
}

// MARK: Names that views use
public struct WidgetRenderingMode: Hashable, Sendable, CustomStringConvertible {
  public let description: String
  public static let fullColor = Self(description: "fullColor"), accented = Self(description: "accented"), vibrant = Self(description: "vibrant")
}
public struct WidgetAccentedRenderingMode: Hashable, Sendable {
  let name: String
  public static let accented = Self(name: "accented"), accentedDesaturated = Self(name: "accentedDesaturated"), desaturated = Self(name: "desaturated"), fullColor = Self(name: "fullColor")
}
public struct WidgetLocation: Hashable, Sendable {
  let name: String
  public static let homeScreen = Self(name: "homeScreen"), lockScreen = Self(name: "lockScreen"), standBy = Self(name: "standBy"), iPhoneWidgetsOnMac = Self(name: "iPhoneWidgetsOnMac"), carPlay = Self(name: "carPlay"), smartStack = Self(name: "smartStack"), watchFace = Self(name: "watchFace")
}
public struct LevelOfDetail: Hashable, Sendable { let name: String; public static let `default` = Self(name: "default"), simplified = Self(name: "simplified") }
public enum ActivityFamily: Hashable, Sendable { case small, medium }

private struct FamilyKey: EnvironmentKey { static var defaultValue: WidgetFamily { .systemMedium } }
private struct RenderingKey: EnvironmentKey { static var defaultValue: WidgetRenderingMode { .fullColor } }
private struct ContainerKey: EnvironmentKey { static var defaultValue: Bool { true } }
private struct MarginsKey: EnvironmentKey { static var defaultValue: EdgeInsets { EdgeInsets() } }
private struct FullscreenKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct ActivityFamilyKey: EnvironmentKey { static var defaultValue: ActivityFamily { .medium } }
private struct DetailKey: EnvironmentKey { static var defaultValue: LevelOfDetail { .default } }
extension EnvironmentValues {
  public var widgetFamily: WidgetFamily { get { self[FamilyKey.self] } set { self[FamilyKey.self] = newValue } }
  public var widgetRenderingMode: WidgetRenderingMode { get { self[RenderingKey.self] } set { self[RenderingKey.self] = newValue } }
  public var showsWidgetContainerBackground: Bool { get { self[ContainerKey.self] } set { self[ContainerKey.self] = newValue } }
  public var showsWidgetLabel: Bool { false }
  public var widgetContentMargins: EdgeInsets { get { self[MarginsKey.self] } set { self[MarginsKey.self] = newValue } }
  public var isActivityFullscreen: Bool { get { self[FullscreenKey.self] } set { self[FullscreenKey.self] = newValue } }
  public var activityFamily: ActivityFamily { get { self[ActivityFamilyKey.self] } set { self[ActivityFamilyKey.self] = newValue } }
  public var levelOfDetail: LevelOfDetail { get { self[DetailKey.self] } set { self[DetailKey.self] = newValue } }
}
extension TimelineProviderContext.EnvironmentVariants {
  public var colorScheme: [ColorScheme]? { [.light, .dark] }
  public var widgetRenderingMode: [WidgetRenderingMode]? { [.fullColor, .accented, .vibrant] }
}

struct WidgetURLKey: PreferenceKey { static var defaultValue: URL? { nil }; static func reduce(value: inout URL?, nextValue: () -> URL?) { value = value ?? nextValue() } }
struct ActivityTintKey: PreferenceKey { static var defaultValue: Color? { nil }; static func reduce(value: inout Color?, nextValue: () -> Color?) { value = value ?? nextValue() } }
extension View {
  /// What a tap on the widget opens.
  nonisolated public func widgetURL(_ url: URL?) -> some View { preference(key: WidgetURLKey.self, value: url) }
  nonisolated public func widgetAccentable(_ accentable: Bool = true) -> some View { self }
  nonisolated public func widgetLabel<S: StringProtocol>(_ label: S) -> some View { self }
  nonisolated public func widgetLabel(_ key: LocalizedStringKey) -> some View { self }
  nonisolated public func widgetLabel<Label: View>(@ViewBuilder label: () -> Label) -> some View { self }
  nonisolated public func widgetCurvesContent(_ curves: Bool = true) -> some View { self }
  nonisolated public func activityBackgroundTint(_ color: Color?) -> some View { preference(key: ActivityTintKey.self, value: color) }
  nonisolated public func activitySystemActionForegroundColor(_ color: Color?) -> some View { self }
  /// Beside the camera there is little room. Content that is wider goes below it.
  nonisolated public func dynamicIsland(verticalPlacement: DynamicIslandExpandedRegionVerticalPlacement) -> some View { _BelowCamera(content: self) }
}
extension Image {
  public func widgetAccentedRenderingMode(_ mode: WidgetAccentedRenderingMode?) -> some View { self }
}
/// The see-through plate behind widgets of the Lock Screen.
public struct AccessoryWidgetBackground: View {
  public init() {}
  public var body: some View { Color.white.opacity(0.2) }
}

// MARK: Previews, which Xcode shows and we only compile
@MainActor @resultBuilder public enum PreviewTimelineBuilder<Entry: TimelineEntry> { public static func buildBlock(_ entries: Entry...) -> [Entry] { entries } }
@freestanding(declaration) public macro Preview<W: Widget, Entry: TimelineEntry>(_ name: String? = nil, as family: WidgetFamily, widget: @escaping @MainActor () -> W, @PreviewTimelineBuilder<Entry> timeline: @escaping @MainActor () -> [Entry]) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration) public macro Preview<W: Widget, P: TimelineProvider>(_ name: String? = nil, as family: WidgetFamily, widget: @escaping @MainActor () -> W, timelineProvider: @escaping @MainActor () -> P) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration) public macro Preview<W: Widget, P: AppIntentTimelineProvider>(_ name: String? = nil, as family: WidgetFamily, using intent: P.Intent, widget: @escaping @MainActor () -> W, timelineProvider: @escaping @MainActor () -> P) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration) public macro Preview<W: Widget, A: ActivityAttributes>(_ name: String? = nil, as kind: ActivityPreviewViewKind, using attributes: A, widget: @escaping @MainActor () -> W, @PreviewActivityBuilder<A.ContentState> contentStates: @escaping @MainActor () -> [A.ContentState]) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@MainActor @resultBuilder public enum PreviewActivityBuilder<State> { public static func buildBlock(_ states: State...) -> [State] { states } }
public enum ActivityPreviewViewKind: Sendable { public enum DynamicIslandPreviewViewState: Sendable { case compact, expanded, minimal }; case content, dynamicIsland(DynamicIslandPreviewViewState) }
/// A preview at the size of a widget. Previews aren't shown here.
public struct WidgetPreviewContext: PreviewContext, Sendable {
  let family: WidgetFamily; public init(family: WidgetFamily) { self.family = family }
  public subscript<Key: PreviewContextKey>(key: Key.Type) -> Key.Value { Key.defaultValue }
}
extension View { nonisolated public func previewContext(_ context: WidgetPreviewContext) -> some View { environment(\.widgetFamily, context.family) } }
extension ActivityAttributes {
  @available(*, deprecated) @MainActor public func previewContext(_ state: ContentState, isStale: Bool = false, viewKind: ActivityPreviewViewKind) -> some View { EmptyView() }
}
private struct ActivityFamiliesKey: EnvironmentKey { static var defaultValue: Set<ActivityFamily> { [.medium] } }
/// The sizes that a Live Activity may be drawn in.
extension EnvironmentValues { public var supportedActivityFamilies: Set<ActivityFamily> { get { self[ActivityFamiliesKey.self] } set { self[ActivityFamiliesKey.self] = newValue } } }
