import WidgetKit
import SwiftUI
import ActivityKit

/// What the views of a Live Activity get.
public struct ActivityViewContext<Attributes: ActivityAttributes> {
  public let attributes: Attributes, state: Attributes.ContentState, activityID: String, isStale: Bool
}
/// Shows the activities that the app has running. The app keeps them in its home folder.
public struct ActivityConfiguration<Attributes: ActivityAttributes>: _OneConfiguration {
  let content: (ActivityViewContext<Attributes>) -> AnyView, island: (ActivityViewContext<Attributes>) -> DynamicIsland
  public init<Content: View>(for type: Attributes.Type, @ViewBuilder content: @escaping (ActivityViewContext<Attributes>) -> Content, dynamicIsland: @escaping (ActivityViewContext<Attributes>) -> DynamicIsland) {
    self.content = { AnyView(content($0)) }; island = dynamicIsland
  }
  private static var running: [ActivityViewContext<Attributes>] {
    _StoredActivity.all(of: Attributes.self).map { ActivityViewContext(attributes: $0.attributes, state: $0.state, activityID: $0.id, isStale: $0.stale.map { $0 < Date() } ?? false) }
  }
  public func _add(to list: inout _WidgetList) {
    let content = content, island = island
    list.items.append(.init(kind: .activity, id: "\(Attributes.self)", families: [.systemMedium], margins: false,
      load: { _, _, _ in (Self.running.map { (Date(), content($0)) }, .never) }, islands: { Self.running.map { _Island(id: $0.activityID, look: island($0)) } }))
  }
}
struct _Island { let id: String, look: DynamicIsland }

public struct DynamicIslandExpandedRegionPosition: Hashable, Sendable {
  let name: String
  public static let leading = Self(name: "leading"), trailing = Self(name: "trailing"), center = Self(name: "center"), bottom = Self(name: "bottom")
}
public struct DynamicIslandExpandedRegionVerticalPlacement: Sendable { public static let belowIfTooWide = Self() }
public struct DynamicIslandExpandedRegion<Content: View> {
  let position: DynamicIslandExpandedRegionPosition, content: Content
  public init(_ position: DynamicIslandExpandedRegionPosition, priority: Double = 0, @ViewBuilder content: () -> Content) { self.position = position; self.content = content() }
}
public struct DynamicIslandExpandedContent<Content: View> { let regions: [DynamicIslandExpandedRegionPosition: AnyView] }
@resultBuilder public enum DynamicIslandExpandedContentBuilder {
  public typealias Content = DynamicIslandExpandedContent<AnyView>
  public static func buildExpression<V: View>(_ region: DynamicIslandExpandedRegion<V>) -> Content { Content(regions: [region.position: AnyView(region.content)]) }
  public static func buildBlock(_ parts: Content...) -> Content { Content(regions: parts.reduce(into: [:]) { $0.merge($1.regions) { $1 } }) }
  public static func buildOptional(_ part: Content?) -> Content { part ?? Content(regions: [:]) }
  public static func buildEither(first: Content) -> Content { first }
  public static func buildEither(second: Content) -> Content { second }
  public static func buildLimitedAvailability(_ part: Content) -> Content { part }
}
public struct DynamicIslandMode: Hashable, Sendable { let name: String; public static let compactLeading = Self(name: "compactLeading"), compactTrailing = Self(name: "compactTrailing"), minimal = Self(name: "minimal"), expanded = Self(name: "expanded") }
public struct DynamicIsland {
  let expanded: [DynamicIslandExpandedRegionPosition: AnyView], leading: AnyView, trailing: AnyView, small: AnyView
  var url: URL?, keyline: Color?
  public init<Expanded: View, Leading: View, Trailing: View, Minimal: View>(@DynamicIslandExpandedContentBuilder expanded: () -> DynamicIslandExpandedContent<Expanded>, @ViewBuilder compactLeading: () -> Leading,
    @ViewBuilder compactTrailing: () -> Trailing, @ViewBuilder minimal: () -> Minimal) {
    self.expanded = expanded().regions; leading = AnyView(compactLeading()); trailing = AnyView(compactTrailing()); small = AnyView(minimal())
  }
  public func widgetURL(_ url: URL?) -> DynamicIsland { var it = self; it.url = url; return it }
  public func keylineTint(_ color: Color?) -> DynamicIsland { var it = self; it.keyline = color; return it }
  public func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat, for mode: DynamicIslandMode) -> DynamicIsland { self }

  // Sizes from Apple's guidelines for an iPhone that is 393 points wide. Where the space between the parts goes is a guess.
  var compact: some View {
    HStack(spacing: 0) { leading.frame(maxWidth: 52, alignment: .leading); Spacer(minLength: 126); trailing.frame(maxWidth: 52, alignment: .trailing) }
      .padding(.horizontal, 8).frame(width: 230, height: 36.67).foregroundStyle(.white).environment(\.colorScheme, .dark).background(Color.black).clipShape(Capsule())
  }
  var minimal: some View { small.padding(4).frame(minWidth: 36.67, maxWidth: 45, minHeight: 36.67, maxHeight: 36.67).fixedSize().foregroundStyle(.white).environment(\.colorScheme, .dark).background(Color.black).clipShape(Capsule()) }
  var large: some View {
    VStack(spacing: 8) {
      HStack(alignment: .top, spacing: 8) { expanded[.leading]; VStack(spacing: 0) { Color.clear.frame(height: 24); expanded[.center] }.frame(maxWidth: .infinity); expanded[.trailing] }
      expanded[.bottom]
    }.padding(16).frame(width: 371).frame(minHeight: 84, maxHeight: 160).fixedSize(horizontal: false, vertical: true).foregroundStyle(.white).environment(\.colorScheme, .dark).background(Color.black).clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
  }
}

/// Puts what doesn't fit beside the camera below it. The sizes are those of `DynamicIsland.large`.
struct _BelowCamera<Content: View>: View {
  let content: Content
  nonisolated init(content: Content) { self.content = content }
  var body: some View { BelowCameraLayout { content } }
}
private struct BelowCameraLayout: Layout {
  private let beside: CGFloat = 98, camera: CGFloat = 24
  private func isWide(_ subviews: Subviews) -> Bool { subviews.contains { $0.sizeThatFits(.unspecified).width > beside } }
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let size = subviews.first?.sizeThatFits(proposal) ?? .zero
    return CGSize(width: size.width, height: size.height + (isWide(subviews) ? camera : 0))
  }
  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    subviews.first?.place(at: CGPoint(x: bounds.minX, y: bounds.minY + (isWide(subviews) ? camera : 0)), proposal: proposal)
  }
}
