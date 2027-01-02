@_exported import AppIntents
@_exported import SwiftUI

/// Stands for a view of any type in the type of a result, so an intent can return different views.
public enum _SnippetView {}
extension IntentResult {
  public static func result<S: View>(view: S) -> Self where Self == IntentResultContainer<Never, Never, _SnippetView, Never> { Self(_value: nil, view: view) }
  public static func result<S: View>(dialog: IntentDialog, view: S) -> Self where Self == IntentResultContainer<Never, Never, _SnippetView, IntentDialog> { Self(_value: nil, dialog: dialog, view: view) }
  public static func result<V, S: View>(value: V, view: S) -> Self where Self == IntentResultContainer<V, Never, _SnippetView, Never> { Self(_value: value, view: view) }
  public static func result<V, S: View>(value: V, dialog: IntentDialog, view: S) -> Self where Self == IntentResultContainer<V, Never, _SnippetView, IntentDialog> { Self(_value: value, dialog: dialog, view: view) }
  public static func result<S: View>(@ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<Never, Never, _SnippetView, Never> { Self(_value: nil, view: content()) }
  public static func result<S: View>(dialog: IntentDialog, @ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<Never, Never, _SnippetView, IntentDialog> { Self(_value: nil, dialog: dialog, view: content()) }
  public static func result<V, S: View>(value: V, @ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<V, Never, _SnippetView, Never> { Self(_value: value, view: content()) }
  public static func result<V, S: View>(value: V, dialog: IntentDialog, @ViewBuilder content: () -> S) -> Self where Self == IntentResultContainer<V, Never, _SnippetView, IntentDialog> { Self(_value: value, dialog: dialog, view: content()) }
}
@MainActor private func run(_ intent: some AppIntent) {
  OpenURLIntent._open = { EnvironmentValues().openURL($0) }
  Task {
    do {
      // What the result opens runs next, as when Apple's system runs the intent.
      var next: (any AppIntent)? = intent
      while let one = next { _IntentWatchers.willRun(one); next = try await _IntentProgress.$running.withValue(Progress(totalUnitCount: 0)) { (try await one.perform() as? any _ResultThatOpens)?.opensIntent } }
    } catch { FileHandle.standardError.write(Data("\(type(of: intent)) failed: \(error)\n".utf8)) }
  }
}
private struct IntentWatch<I: AppIntent>: ViewModifier {
  final class Owner { deinit { let id = ObjectIdentifier(self); Task { @MainActor in _IntentWatchers.remove(id) } } }
  let action: (I) -> Void
  @State private var owner = Owner()
  func body(content: Content) -> some View {
    content.onAppear { _IntentWatchers.remove(ObjectIdentifier(owner)); _IntentWatchers.add(owner) { if let intent = $0 as? I { action(intent) } } }
      .onDisappear { _IntentWatchers.remove(ObjectIdentifier(owner)) }
  }
}
extension View {
  /// Runs `action` when the app gets such an intent while this view is on the screen.
  nonisolated public func onAppIntentExecution<I: AppIntent>(_ intent: I.Type, perform action: @escaping (I) -> Void) -> some View { modifier(IntentWatch(action: action)) }
}
extension Button {
  @preconcurrency @MainActor public init(role: ButtonRole? = nil, intent: some AppIntent, @ViewBuilder label: () -> Label) { self.init(role: role, action: { run(intent) }, label: label) }
}
extension Button where Label == Text {
  @preconcurrency @MainActor public init(_ titleKey: LocalizedStringKey, role: ButtonRole? = nil, intent: some AppIntent) { self.init(titleKey, role: role, action: { run(intent) }) }
  @_disfavoredOverload @preconcurrency @MainActor public init(_ title: some StringProtocol, role: ButtonRole? = nil, intent: some AppIntent) { self.init(title, role: role, action: { run(intent) }) }
}
extension Button where Label == SwiftUI.Label<Text, Image> {
  @preconcurrency @MainActor public init(_ titleKey: LocalizedStringKey, systemImage: String, role: ButtonRole? = nil, intent: some AppIntent) { self.init(titleKey, systemImage: systemImage, role: role, action: { run(intent) }) }
  @_disfavoredOverload @preconcurrency @MainActor public init(_ title: some StringProtocol, systemImage: String, role: ButtonRole? = nil, intent: some AppIntent) { self.init(title, systemImage: systemImage, role: role, action: { run(intent) }) }
}
extension Toggle {
  @preconcurrency @MainActor public init(isOn: Bool, intent: some AppIntent, @ViewBuilder label: () -> Label) { self.init(isOn: Binding(get: { isOn }, set: { _ in run(intent) }), label: label) }
}
extension Toggle where Label == Text {
  @preconcurrency @MainActor public init(_ titleKey: LocalizedStringKey, isOn: Bool, intent: some AppIntent) { self.init(isOn: isOn, intent: intent) { Text(titleKey) } }
  @_disfavoredOverload @preconcurrency @MainActor public init(_ title: some StringProtocol, isOn: Bool, intent: some AppIntent) { self.init(isOn: isOn, intent: intent) { Text(title) } }
}

/// How to ask Siri for an intent. There is no Siri here, so the tip is only a picture of one.
public struct SiriTipView<Intent: AppIntent>: View {
  let intent: Intent; @Binding var isVisible: Bool
  @Environment(\.siriTipViewStyle) private var style
  public init(intent: Intent, isVisible: Binding<Bool> = .constant(true)) { self.intent = intent; _isVisible = isVisible }
  public var body: some View {
    if isVisible {
      HStack(spacing: 10) { Image(systemName: "mic.circle.fill").font(.title2); Text(Intent.title).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading); Button { isVisible = false } label: { Image(systemName: "xmark").font(.footnote) }.buttonStyle(.plain).accessibilityLabel("Close") }
        .padding(12).foregroundStyle(style == .dark ? Color.white : style == .light ? .black : .primary).background(style == .dark ? Color.black.opacity(0.85) : style == .light ? .white : Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
    }
  }
}
public struct SiriTipViewStyle: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), light = Self(name: "light"), dark = Self(name: "dark") }
private struct SiriTipStyleKey: EnvironmentKey { static let defaultValue = SiriTipViewStyle.automatic }
extension EnvironmentValues { public var siriTipViewStyle: SiriTipViewStyle { get { self[SiriTipStyleKey.self] } set { self[SiriTipStyleKey.self] = newValue } } }
extension View { public func siriTipViewStyle(_ style: SiriTipViewStyle) -> some View { environment(\.siriTipViewStyle, style) } }
/// Opens the app's page in Shortcuts, which isn't here
public struct ShortcutsLink: View {
  let action: () -> Void
  @Environment(\.shortcutsLinkStyle) private var style
  @Environment(\.colorScheme) private var scheme
  public init(action: @escaping () -> Void = {}) { self.action = action }
  public var body: some View {
    let isDark = style.look == .dark || style.look == .automatic && scheme == .light
    let front = isDark ? Color.white : .black, shape = RoundedRectangle(cornerRadius: 10)
    Button(action: action) {
      Label("Shortcuts", systemImage: "square.2.layers.3d").font(.body.weight(.medium)).foregroundStyle(front).padding(.horizontal, 16).padding(.vertical, 10)
        .background(isDark ? Color.black : .white, in: shape)
        .overlay { if style.hasOutline { shape.strokeBorder(front.opacity(0.4), lineWidth: 1) } }
    }.buttonStyle(.plain)
  }
}
public struct ShortcutsLinkStyle: Hashable, Sendable {
  enum Look { case automatic, light, dark }
  let look: Look, hasOutline: Bool
  public static let automatic = Self(look: .automatic, hasOutline: false), light = Self(look: .light, hasOutline: false), dark = Self(look: .dark, hasOutline: false)
  public static let automaticOutline = Self(look: .automatic, hasOutline: true), lightOutline = Self(look: .light, hasOutline: true), darkOutline = Self(look: .dark, hasOutline: true)
}
private struct ShortcutsLinkStyleKey: EnvironmentKey { static let defaultValue = ShortcutsLinkStyle.automatic }
extension EnvironmentValues { fileprivate var shortcutsLinkStyle: ShortcutsLinkStyle { get { self[ShortcutsLinkStyleKey.self] } set { self[ShortcutsLinkStyleKey.self] = newValue } } }
extension View { public func shortcutsLinkStyle(_ style: ShortcutsLinkStyle) -> some View { environment(\.shortcutsLinkStyle, style) } }

extension View {
  nonisolated public func accessibilityAction(_ actionKind: AccessibilityActionKind = .default, intent: some AppIntent) -> some View { accessibilityAction(actionKind) { MainActor.assumeIsolated { run(intent) } } }
  nonisolated public func accessibilityAction(named name: Text, intent: some AppIntent) -> some View { accessibilityAction(named: name) { MainActor.assumeIsolated { run(intent) } } }
  nonisolated public func accessibilityAction(intent: some AppIntent, @ViewBuilder label: () -> some View) -> some View { accessibilityAction(action: { MainActor.assumeIsolated { run(intent) } }, label: label) }
}
extension View {
  /// Says which of the app's entities a view shows, for the system's assistant. There is none here.
  nonisolated public func appEntityIdentifier(_ identifier: EntityIdentifier?) -> some View { self }
  nonisolated public func appEntityIdentifier<ID: Hashable>(forSelectionType type: ID.Type = ID.self, identifier: @escaping (ID) -> EntityIdentifier?) -> some View { self }
}
