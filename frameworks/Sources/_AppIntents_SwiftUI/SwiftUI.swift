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
