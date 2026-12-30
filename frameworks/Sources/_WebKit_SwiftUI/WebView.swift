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
    if view.superview !== holder { for old in holder.subviews { old.removeFromSuperview() }; holder.addSubview(view); holder.setNeedsLayout() }
  }
}
private struct Settings { var swipes = true, previews = true, isBare = false }
private struct SettingsKey: EnvironmentKey { static var defaultValue: Settings { Settings() } }
extension EnvironmentValues { fileprivate var webViewSettings: Settings { get { self[SettingsKey.self] } set { self[SettingsKey.self] = newValue } } }
extension View {
  nonisolated public func webViewBackForwardNavigationGestures(_ value: WebView.BackForwardNavigationGesturesBehavior) -> some View { transformEnvironment(\.webViewSettings) { $0.swipes = value.isOn } }
  nonisolated public func webViewLinkPreviews(_ value: WebView.LinkPreviewBehavior) -> some View { transformEnvironment(\.webViewSettings) { $0.previews = value.isOn } }
  /// The background behind the page. The page's own background stays.
  nonisolated public func webViewContentBackground(_ visibility: Visibility) -> some View { transformEnvironment(\.webViewSettings) { $0.isBare = visibility == .hidden } }
  // These build and change nothing: Chromium decides about them.
  nonisolated public func webViewMagnificationGestures(_ value: WebView.MagnificationGesturesBehavior) -> some View { self }
  nonisolated public func webViewElementFullscreenBehavior(_ value: WebView.ElementFullscreenBehavior) -> some View { self }
  nonisolated public func webViewTextSelection(_ selectability: TextSelectability) -> some View { self }
}
