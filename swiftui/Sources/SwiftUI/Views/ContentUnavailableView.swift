import Foundation

/// What a screen shows when it has nothing else. Sizes and colors are estimates.
public struct ContentUnavailableView<Label: View, Description: View, Actions: View>: View {
    let label: Label, description: Description, actions: Actions
    nonisolated public init(@ViewBuilder label: () -> Label, @ViewBuilder description: () -> Description = { EmptyView() }, @ViewBuilder actions: () -> Actions = { EmptyView() }) {
        (self.label, self.description, self.actions) = (label(), description(), actions())
    }
    @Environment(\.usesGlass) private var usesGlass
    private var hasOnlyTitle: Bool { actions is EmptyView && (description is EmptyView || (description as? Text?) == .some(.none)) }
    public var body: some View {
        // Measured with the page `unavailable` of test-apps/29-used-swiftui.
        VStack(spacing: usesGlass ? 30 : 20) {
            VStack(spacing: 3) {
                label.labelStyle(UnavailableLabelStyle())
                description.font(usesGlass ? .title3 : .subheadline).containerForeground(.secondary)
            }
            // With nothing but a title, no room is left for what comes below it.
            if !hasOnlyTitle { VStack(spacing: 20) { actions }.font(.subheadline).controlSize(.small) }
        }
        .multilineTextAlignment(.center).padding(.horizontal, 32).padding(.vertical)  // a card around it in a scroll view measures 16 more at the top and the bottom
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
private struct UnavailableLabelStyle: LabelStyle {
    @Environment(\.usesGlass) private var usesGlass
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: usesGlass ? 20 : 15) {
            configuration.icon.font(.system(size: usesGlass ? 40 : 48)).foregroundStyle(.secondary)
            configuration.title.font(usesGlass ? .title3.bold() : .title2.bold())
        }
    }
}
extension ContentUnavailableView where Label == SwiftUI.Label<Text, Image>, Description == Text?, Actions == EmptyView {
    nonisolated init(_ title: Text, _ icon: Image, _ description: Text?) { self.init { SwiftUI.Label(title: { title }, icon: { icon }) } description: { description } actions: { EmptyView() } }
    nonisolated public init(_ title: LocalizedStringKey, systemImage name: String, description: Text? = nil) { self.init(Text(title), Image(systemName: name), description) }
    nonisolated public init(_ title: LocalizedStringKey, image name: String, description: Text? = nil) { self.init(Text(title), Image(name), description) }
    nonisolated public init(_ title: LocalizedStringKey, image resource: ImageResource, description: Text? = nil) { self.init(Text(title), Image(resource), description) }
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ title: S, systemImage name: String, description: Text? = nil) { self.init(Text(title), Image(systemName: name), description) }
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ title: S, image name: String, description: Text? = nil) { self.init(Text(title), Image(name), description) }
    @_disfavoredOverload nonisolated public init<S: StringProtocol>(_ title: S, image resource: ImageResource, description: Text? = nil) { self.init(Text(title), Image(resource), description) }
}
public struct SearchUnavailableContent {
    public struct Label: View {
        /// What was searched for. Without it, the search field around this view is asked.
        var text: String?
        @Environment(\.outerSearch) private var search
        public var body: some View {
            let text = text ?? search?.content?.text.wrappedValue ?? ""
            SwiftUI.Label { Text(verbatim: text.isEmpty ? "No Results" : "No Results for “\(text)”") } icon: { Image(systemName: "magnifyingglass") }
        }
    }
    public struct Description: View { public var body: some View { Text(verbatim: "Check the spelling or try a new search.") } }
    public struct Actions: View { public var body: some View { EmptyView() } }
}
extension ContentUnavailableView where Label == SearchUnavailableContent.Label, Description == SearchUnavailableContent.Description, Actions == SearchUnavailableContent.Actions {
    public static var search: Self { search(for: nil) }
    public static func search(text: String) -> Self { search(for: text) }
    private static func search(for text: String?) -> Self { Self { SearchUnavailableContent.Label(text: text) } description: { SearchUnavailableContent.Description() } actions: { SearchUnavailableContent.Actions() } }
}
