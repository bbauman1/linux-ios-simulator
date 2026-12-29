import Foundation

public struct SearchFieldPlacement: Sendable {
    public enum NavigationBarDrawerDisplayMode: Sendable { case automatic, always }
    public static let automatic = Self(), toolbar = Self(), sidebar = Self(), navigationBarDrawer = Self()
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self() }
}
struct SearchContent { let text: Binding<String>, prompt: Text }
extension View {
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"))
        return transformPreference(BarKey.self) { $0.search = search }
    }
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
}
struct SearchField: View {
    let search: SearchContent
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.secondary).accessibilityHidden(true)
            TextFieldBody(prompt: search.prompt, isSecure: false, text: search.text)
                .accessible { $0.role = "searchField"; $0.label = "Search" }
            if !search.text.wrappedValue.isEmpty {
                Button { search.text.wrappedValue = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.secondary) }
                    .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "Clear text"))
            }
        }
        .environment(\.textFieldStyle, .plain)
        .padding(.horizontal, 8)
        .frame(height: 36)
        .background(Color.fill.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
    }
}
