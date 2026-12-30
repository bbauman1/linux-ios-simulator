@_exported import ActivityKit
import SwiftUI
import WidgetKit

// Live Activities on the lock screen and in the Dynamic Island. Nothing shows either.

public struct ActivityViewContext<Attributes: ActivityAttributes>: Identifiable {
  public let activityID: String, attributes: Attributes, state: Attributes.ContentState, isStale: Bool
  public var id: String { activityID }
}
public struct ActivityConfiguration<Attributes: ActivityAttributes>: WidgetConfiguration {
  public typealias Body = Never
  let content: (ActivityViewContext<Attributes>) -> AnyView, island: (ActivityViewContext<Attributes>) -> DynamicIsland
  public init<Content: View>(for attributesType: Attributes.Type, @ViewBuilder content: @escaping (ActivityViewContext<Attributes>) -> Content, dynamicIsland: @escaping (ActivityViewContext<Attributes>) -> DynamicIsland) {
    self.content = { AnyView(content($0)) }
    island = dynamicIsland
  }
}

public struct DynamicIsland {
  let expanded: AnyView, compactLeading: AnyView, compactTrailing: AnyView, minimal: AnyView
  @MainActor public init<Expanded: View, Leading: View, Trailing: View, Minimal: View>(@DynamicIslandExpandedContentBuilder expanded: @escaping () -> DynamicIslandExpandedContent<Expanded>,
                                                                         @ViewBuilder compactLeading: @escaping () -> Leading, @ViewBuilder compactTrailing: @escaping () -> Trailing, @ViewBuilder minimal: @escaping () -> Minimal) {
    (self.expanded, self.compactLeading, self.compactTrailing, self.minimal) = (AnyView(expanded().content), AnyView(compactLeading()), AnyView(compactTrailing()), AnyView(minimal()))
  }
  public func widgetURL(_ url: URL?) -> DynamicIsland { self }
  public func keylineTint(_ color: Color?) -> DynamicIsland { self }
  public func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat, for mode: DynamicIslandMode) -> DynamicIsland { self }
  public func contentMargins(_ insets: EdgeInsets, for mode: DynamicIslandMode) -> DynamicIsland { self }
}
public struct DynamicIslandMode: Hashable, Sendable {
  let name: String
  public static let expanded = Self(name: "expanded"), compactLeading = Self(name: "compactLeading"), compactTrailing = Self(name: "compactTrailing"), minimal = Self(name: "minimal")
}
public struct DynamicIslandExpandedRegionPosition: Hashable, Sendable {
  let name: String
  public static let leading = Self(name: "leading"), trailing = Self(name: "trailing"), center = Self(name: "center"), bottom = Self(name: "bottom")
}
public struct DynamicIslandExpandedRegionVerticalPlacement: Hashable, Sendable {
  let name: String
  public static let belowIfTooWide = Self(name: "belowIfTooWide")
}
public struct DynamicIslandExpandedContent<Content: View> { let content: Content }
public struct DynamicIslandExpandedRegion<Content: View> {
  let content: Content
  @MainActor public init(_ position: DynamicIslandExpandedRegionPosition, priority: Double = 0, @ViewBuilder content: @escaping () -> Content) { self.content = content() }
}
@resultBuilder public struct DynamicIslandExpandedContentBuilder {
  public static func buildExpression<Content: View>(_ region: DynamicIslandExpandedRegion<Content>) -> DynamicIslandExpandedContent<Content> { .init(content: region.content) }
  public static func buildBlock() -> DynamicIslandExpandedContent<EmptyView> { .init(content: EmptyView()) }
  public static func buildBlock<Content: View>(_ content: DynamicIslandExpandedContent<Content>) -> DynamicIslandExpandedContent<Content> { content }
  @MainActor public static func buildBlock<each Content: View>(_ content: repeat DynamicIslandExpandedContent<each Content>) -> DynamicIslandExpandedContent<TupleView<(repeat each Content)>> {
    .init(content: TupleView((repeat (each content).content)))
  }
  public static func buildOptional<Content: View>(_ content: DynamicIslandExpandedContent<Content>?) -> DynamicIslandExpandedContent<Content?> { .init(content: content?.content) }
  public static func buildEither<A: View, B: View>(first: DynamicIslandExpandedContent<A>) -> DynamicIslandExpandedContent<_ConditionalContent<A, B>> { .init(content: ViewBuilder.buildEither(first: first.content)) }
  public static func buildEither<A: View, B: View>(second: DynamicIslandExpandedContent<B>) -> DynamicIslandExpandedContent<_ConditionalContent<A, B>> { .init(content: ViewBuilder.buildEither(second: second.content)) }
  public static func buildLimitedAvailability<Content: View>(_ content: DynamicIslandExpandedContent<Content>) -> DynamicIslandExpandedContent<AnyView> { .init(content: AnyView(content.content)) }
}

private struct ActivityFamilyKey: EnvironmentKey { static var defaultValue: ActivityFamily { .medium } }
private struct FullscreenKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
  public var activityFamily: ActivityFamily { get { self[ActivityFamilyKey.self] } set { self[ActivityFamilyKey.self] = newValue } }
  public var isActivityFullscreen: Bool { get { self[FullscreenKey.self] } set { self[FullscreenKey.self] = newValue } }
  public var isDynamicIslandLimitedInWidth: Bool { false }
}
extension View {
  nonisolated public func activityBackgroundTint(_ color: Color?) -> some View { self }
  nonisolated public func activitySystemActionForegroundColor(_ color: Color?) -> some View { self }
  nonisolated public func dynamicIsland(verticalPlacement: DynamicIslandExpandedRegionVerticalPlacement) -> some View { self }
}
