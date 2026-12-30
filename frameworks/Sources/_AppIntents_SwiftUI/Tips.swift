import AppIntents
import SwiftUI

// Hints that an intent also works through Siri or Shortcuts. Neither exists here, so they only show.

public struct SiriTipView<Intent: AppIntent>: View {
  let intent: Intent
  private let isVisible: Binding<Bool>
  @State private var isClosed = false
  @Environment(\.siriTipStyle) private var style
  public init(intent: Intent, isVisible: Binding<Bool> = .constant(true)) { (self.intent, self.isVisible) = (intent, isVisible) }
  public var body: some View {
    if isVisible.wrappedValue, !isClosed {
      HStack(spacing: 12) {
        Image(systemName: "mic.circle.fill").font(.title).accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 2) {
          Text("Siri").font(.caption).opacity(0.7)
          Text("\u{201C}\(String(localized: Intent.title))\u{201D}").font(.subheadline.weight(.semibold))
        }
        Spacer(minLength: 0)
        Button { isVisible.wrappedValue = false; isClosed = true } label: { Image(systemName: "xmark").font(.footnote.weight(.semibold)).opacity(0.7) }
          .buttonStyle(.plain).accessibilityLabel("Close")
      }
      .foregroundStyle(style.text).padding(.horizontal, 16).padding(.vertical, 12)
      .background(style.fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
  }
}
public struct SiriTipViewStyle: Sendable {
  let text: Color, fill: Color
  public static let automatic = Self(text: .primary, fill: Color(white: 0.5, opacity: 0.16))
  public static let light = Self(text: .black, fill: Color(white: 0.95)), dark = Self(text: .white, fill: Color(white: 0.15)), black = Self(text: .white, fill: .black)
}
private struct SiriTipStyleKey: EnvironmentKey { static let defaultValue = SiriTipViewStyle.automatic }
extension EnvironmentValues { fileprivate var siriTipStyle: SiriTipViewStyle { get { self[SiriTipStyleKey.self] } set { self[SiriTipStyleKey.self] = newValue } } }
extension View { nonisolated public func siriTipViewStyle(_ style: SiriTipViewStyle) -> some View { environment(\.siriTipStyle, style) } }

/// The button to an app's page in Shortcuts, which is not here to open.
public struct ShortcutsLink: View {
  private let action: () -> Void
  public init() { action = {} }
  public init(action: @escaping () -> Void) { self.action = action }
  public var body: some View {
    Button(action: action) { Label("App Shortcuts", systemImage: "square.2.layers.3d.fill").font(.headline).padding(.horizontal, 16).padding(.vertical, 12) }
      .buttonStyle(.plain).background(Color(white: 0.5, opacity: 0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
  }
}
