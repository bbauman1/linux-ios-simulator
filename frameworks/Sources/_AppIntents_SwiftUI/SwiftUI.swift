@_exported import AppIntents
@_exported import SwiftUI

extension IntentResult where Self == IntentResultContainer<Never> {
  public static func result(view: some View) -> Self { Self(_value: nil, view: view) }
  public static func result(dialog: IntentDialog, view: some View) -> Self { Self(_value: nil, dialog: dialog, view: view) }
}
extension IntentResult {
  public static func result<V>(value: V, view: some View) -> Self where Self == IntentResultContainer<V> { Self(_value: value, view: view) }
  public static func result<V>(value: V, dialog: IntentDialog, view: some View) -> Self where Self == IntentResultContainer<V> { Self(_value: value, dialog: dialog, view: view) }
}
@MainActor private func run(_ intent: some AppIntent) { Task { do { _ = try await intent.perform() } catch { FileHandle.standardError.write(Data("\(type(of: intent)) failed: \(error)\n".utf8)) } } }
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
public struct ShortcutsLink: View { let action: () -> Void; public init(action: @escaping () -> Void = {}) { self.action = action }; public var body: some View { Button(action: action) { Label("Shortcuts", systemImage: "square.2.layers.3d") }.buttonStyle(.bordered) } }
public struct ShortcutsLinkStyle: Hashable, Sendable {
  let name: String
  public static let automatic = Self(name: "automatic"), automaticOutline = Self(name: "automaticOutline"), light = Self(name: "light"), lightOutline = Self(name: "lightOutline"), dark = Self(name: "dark"), darkOutline = Self(name: "darkOutline")
}
/// Accepted, but the button keeps its look.
extension View { public func shortcutsLinkStyle(_ style: ShortcutsLinkStyle) -> some View { self } }
extension View {
  /// Says which of the app's entities a view shows, for the system's assistant. There is none here.
  nonisolated public func appEntityIdentifier(_ identifier: EntityIdentifier?) -> some View { self }
  nonisolated public func appEntityIdentifier<ID: Hashable>(forSelectionType type: ID.Type = ID.self, identifier: @escaping (ID) -> EntityIdentifier?) -> some View { self }
}
