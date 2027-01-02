import Foundation
@_exported import SwiftUI
@_exported import Translation

private struct TranslationTask: ViewModifier {
  let configuration: TranslationSession.Configuration?, action: (TranslationSession) async -> Void
  func body(content: Content) -> some View {
    content.task(id: configuration) { if let configuration { await action(TranslationSession(_configuration: configuration)) } }
  }
}
/// The sheet with a translation. Without languages it shows the text and says why there is no translation.
private struct TranslationSheet: View {
  let text: String
  @Environment(\.dismiss) private var dismiss
  var body: some View {
    NavigationStack {
      List {
        Section("Original") { Text(verbatim: text) }
        Section("Translation") { Text("Translation is not available in this simulator.").foregroundStyle(.secondary) }
      }
      .navigationTitle("Translate").navigationBarTitleDisplayMode(.inline)
      .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
    }
    .presentationDetents([.medium, .large])
  }
}
extension View {
  /// Runs again when the configuration changes or is invalidated.
  public func translationTask(_ configuration: TranslationSession.Configuration?, action: @escaping (_ session: TranslationSession) async -> Void) -> some View { modifier(TranslationTask(configuration: configuration, action: action)) }
  public func translationTask(source: Locale.Language? = nil, target: Locale.Language? = nil, action: @escaping (_ session: TranslationSession) async -> Void) -> some View { translationTask(.init(source: source, target: target), action: action) }
  public func translationTask(source: Locale.Language? = nil, target: Locale.Language? = nil, preferredStrategy: TranslationSession.Strategy, action: @escaping (_ session: TranslationSession) async -> Void) -> some View { translationTask(source: source, target: target, action: action) }
  public func translationPresentation(isPresented: Binding<Bool>, text: String, attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds), arrowEdge: Edge = .top, replacementAction: ((String) -> Void)? = nil) -> some View {
    sheet(isPresented: isPresented) { TranslationSheet(text: text) }
  }
}
