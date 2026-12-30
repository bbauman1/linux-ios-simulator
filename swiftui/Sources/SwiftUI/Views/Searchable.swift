import Foundation

public struct SearchFieldPlacement: Sendable {
    public enum NavigationBarDrawerDisplayMode: Sendable { case automatic, always }
    public static let automatic = Self(), toolbar = Self(), sidebar = Self(), navigationBarDrawer = Self()
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self() }
}
struct SearchContent { let text: Binding<String>, prompt: Text; /** Told when a search begins and ends. */ var isPresented: Binding<Bool>? }
extension View {
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"))
        return transformPreference(BarKey.self) { $0.search = search }
    }
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
}
extension View {
    @_disfavoredOverload public func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
    public func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), isPresented: isPresented)
        return transformPreference(BarKey.self) { $0.search = search }
    }
    public func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
    @_disfavoredOverload public func searchable<S: StringProtocol>(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
}
struct SearchField: View {
    let search: SearchContent
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.secondary).accessibilityHidden(true)
            TextFieldBody(prompt: search.prompt, isSecure: false, text: search.text)
                .accessible { $0.role = "searchField"; $0.label = "Search" }
            if !search.text.wrappedValue.isEmpty {
                Button { search.text.wrappedValue = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.secondary) }
                    .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "Clear text"))
            }
        }
        .environment(\.textFieldStyle, AnyTextFieldStyle(kind: .plain))
        .environment(\.placeholderStyle, .secondary)
        // The whole gray box, with the magnifying glass and the button.
        .environment(\.fieldMargins, EdgeInsets(top: 7 + 5 / 6, leading: 30, bottom: 7 + 5 / 6, trailing: search.text.wrappedValue.isEmpty ? 6 : 31))
        .padding(.horizontal, 6)
        .frame(height: 36)
        .background(Color.tertiaryFill, in: RoundedRectangle(cornerRadius: 10))
    }
}
