import SwiftUI
import WebKit
import _SwiftUI_UIKit

/// Shows a web page.
@MainActor @preconcurrency public struct WebView: View {
  private let given: WebPage?, url: URL?
  @State private var own: WebPage?
  public init(_ page: WebPage) { (given, url) = (page, nil) }
  /// Loads the address when it appears, and again when it is another one.
  public init(url: URL?) { (given, self.url) = (nil, url) }
  public var body: some View {
    if let page = given ?? own { Surface(page: page).task(id: url) { if given == nil, let url, page.url != url { page.load(url) } } } else { Color.clear.onAppear { own = WebPage() } }
  }

  public struct BackForwardNavigationGesturesBehavior: Sendable {
    let isOn: Bool
    public static let automatic = Self(isOn: true), enabled = Self(isOn: true), disabled = Self(isOn: false)
  }
  public struct MagnificationGesturesBehavior: Sendable { public static let automatic = Self(), enabled = Self(), disabled = Self() }
  public struct LinkPreviewBehavior: Sendable {
    let isOn: Bool
    public static let automatic = Self(isOn: true), enabled = Self(isOn: true), disabled = Self(isOn: false)
  }
  public struct ElementFullscreenBehavior: Sendable { public static let automatic = Self(), enabled = Self(), disabled = Self() }
}
/// Holds the page's view, which can only be in one place: the newest one gets it.
private final class Holder: UIView {
  var watches: [any GeometryWatching] = []
  /// The scroll that was asked for and not done yet, because the page wasn't there.
  private var wanted: ScrollPosition?, last: ScrollPosition?
  func go(to position: ScrollPosition?, in scroll: UIScrollView) {
    guard let position, position != last else { return }
    (last, wanted) = (position, position)
    goOn(in: scroll)
  }
  private func goOn(in scroll: UIScrollView) {
    guard let position = wanted, scroll.contentSize.height > 0, scroll.bounds.height > 0 else { return }
    let i = scroll.adjustedContentInset, size = scroll.contentSize, room = scroll.bounds.size
    let least = CGPoint(x: -i.left, y: -i.top), most = CGPoint(x: max(least.x, size.width + i.right - room.width), y: max(least.y, size.height + i.bottom - room.height))
    var to = scroll.contentOffset
    switch position.edge { case .top: to.y = least.y; case .bottom: to.y = most.y; case .leading: to.x = least.x; case .trailing: to.x = most.x; case nil: break }
    if let x = position.x { to.x = x - i.left }
    if let y = position.y { to.y = y - i.top }
    // A page that is still loading can be too short.
    if to.y <= most.y && to.x <= most.x { wanted = nil }
    to = CGPoint(x: min(max(to.x, least.x), most.x), y: min(max(to.y, least.y), most.y))
    if to != scroll.contentOffset { scroll.setContentOffset(to, animated: false) }
  }
  private var tokens: [NSKeyValueObservation] = []
  func follow(_ scroll: UIScrollView) {
    let look: @Sendable () -> Void = { [weak self, weak scroll] in
      MainActor.assumeIsolated {
        guard let self, let scroll else { return }
        let insets = scroll.adjustedContentInset
        let now = ScrollGeometry(contentOffset: scroll.contentOffset, contentSize: scroll.contentSize, contentInsets: EdgeInsets(top: insets.top, leading: insets.left, bottom: insets.bottom, trailing: insets.right), containerSize: scroll.bounds.size)
        for watch in self.watches { watch.look(at: now) }
        if scroll.isDragging { self.wanted = nil }
      }
    }
    tokens = [scroll.observe(\.contentOffset) { _, _ in look() }, scroll.observe(\.contentSize) { [weak self] scroll, _ in look(); MainActor.assumeIsolated { self?.goOn(in: scroll) } }, scroll.observe(\.bounds) { _, _ in look() }]
  }
  override func layoutSubviews() { super.layoutSubviews(); for view in subviews { view.frame = bounds } }
}
private struct Surface: UIViewRepresentable {
  let page: WebPage
  func makeUIView(context: Context) -> Holder { Holder() }
  func updateUIView(_ holder: Holder, context: Context) {
    let view = page.view, settings = context.environment.webViewSettings
    view.allowsBackForwardNavigationGestures = settings.swipes
    view.allowsLinkPreview = settings.previews
    view.backgroundColor = settings.isBare ? .clear : .systemBackground
    for (old, new) in zip(holder.watches, settings.watches) { new.goOn(from: old) }
    holder.watches = settings.watches
    if view.superview !== holder { for old in holder.subviews { old.removeFromSuperview() }; holder.addSubview(view); holder.setNeedsLayout(); holder.follow(view.scrollView) }
    holder.go(to: settings.position?.wrappedValue, in: view.scrollView)
  }
}
private struct Settings { var swipes = true, previews = true, isBare = false, position: Binding<ScrollPosition>?, watches: [any GeometryWatching] = [] }
@MainActor private protocol GeometryWatching: AnyObject {
  func look(at geometry: ScrollGeometry)
  func goOn(from old: any GeometryWatching)
}
private final class GeometryWatch<Value: Equatable>: GeometryWatching {
  private let transform: (ScrollGeometry) -> Value, action: (Value, Value) -> Void
  private var last: Value?
  nonisolated init(_ transform: @escaping (ScrollGeometry) -> Value, _ action: @escaping (Value, Value) -> Void) { (self.transform, self.action) = (transform, action) }
  func look(at geometry: ScrollGeometry) {
    let now = transform(geometry), before = last
    last = now
    if let before, before != now { action(before, now) }
  }
  /// The view was made again: the new modifier knows what the old one saw.
  func goOn(from old: any GeometryWatching) { if let old = old as? GeometryWatch<Value> { last = old.last } }
}
private struct SettingsKey: EnvironmentKey { static var defaultValue: Settings { Settings() } }
extension EnvironmentValues { fileprivate var webViewSettings: Settings { get { self[SettingsKey.self] } set { self[SettingsKey.self] = newValue } } }
extension View {
  nonisolated public func webViewBackForwardNavigationGestures(_ value: WebView.BackForwardNavigationGesturesBehavior) -> some View { transformEnvironment(\.webViewSettings) { $0.swipes = value.isOn } }
  nonisolated public func webViewLinkPreviews(_ value: WebView.LinkPreviewBehavior) -> some View { transformEnvironment(\.webViewSettings) { $0.previews = value.isOn } }
  /// The background behind the page. The page's own background stays.
  nonisolated public func webViewContentBackground(_ visibility: Visibility) -> some View { transformEnvironment(\.webViewSettings) { $0.isBare = visibility == .hidden } }
  /// Calls the action when a value made from the page's position and size changes.
  nonisolated public func webViewOnScrollGeometryChange<T: Hashable>(for type: T.Type, of transform: @escaping (ScrollGeometry) -> T, action: @escaping (_ oldValue: T, _ newValue: T) -> Void) -> some View {
    transformEnvironment(\.webViewSettings) { $0.watches.append(GeometryWatch(transform, action)) }
  }
  /// Scrolls the page to an edge or a point. Views with an id don't exist in it.
  nonisolated public func webViewScrollPosition(_ position: Binding<ScrollPosition>) -> some View { transformEnvironment(\.webViewSettings) { $0.position = position } }
  /// An iPhone has none of the inputs this is about, such as a look or a hand gesture.
  nonisolated public func webViewScrollInputBehavior(_ behavior: ScrollInputBehavior, for input: ScrollInputKind) -> some View { self }
  // These build and change nothing: Chromium decides about them.
  nonisolated public func webViewMagnificationGestures(_ value: WebView.MagnificationGesturesBehavior) -> some View { self }
  nonisolated public func webViewElementFullscreenBehavior(_ value: WebView.ElementFullscreenBehavior) -> some View { self }
  nonisolated public func webViewTextSelection(_ selectability: TextSelectability) -> some View { self }
}
