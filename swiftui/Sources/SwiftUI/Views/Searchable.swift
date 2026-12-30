import Foundation

public struct SearchFieldPlacement: Sendable {
    public enum NavigationBarDrawerDisplayMode: Sendable { case automatic, always }
    var isDrawer = false, isAlwaysShown = false
    public static let automatic = Self(), toolbar = Self(), sidebar = Self(), navigationBarDrawer = Self(isDrawer: true)
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self(isDrawer: true, isAlwaysShown: displayMode == .always) }
}
struct SearchContent { let text: Binding<String>, prompt: Text; /** Told when a search begins and ends. */ var isPresented: Binding<Bool>?; var placement = SearchFieldPlacement.automatic }
extension View {
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), placement: placement)
        return transformPreference(BarKey.self) { $0.search = search }
    }
    public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
}
extension View {
    @_disfavoredOverload public func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
    public func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), isPresented: isPresented, placement: placement)
        return transformPreference(BarKey.self) { $0.search = search }
    }
    public func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
    @_disfavoredOverload public func searchable<S: StringProtocol>(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
}
struct SearchField: View {
    enum Look: Equatable { case bar, floating, /** Gray until someone searches, and folded by this much. */ folding(CGFloat) }
    let search: SearchContent
    var look = Look.bar
    @Environment(\.usesGlass) private var usesGlass
    var body: some View { Group { if usesGlass { glass } else { plain } }.transformEnvironment(\.submitLabel) { if $0 == .return { $0 = .search } } }
    /// Measured on iOS 27.2 with test apps 03 and 14.
    private var glass: some View {
        let floats = look == .floating, height: CGFloat = floats ? 48 : 44, inset = (height - 20 - 1 / 3) / 2
        var fold: CGFloat?
        if case .folding(let folded) = look { fold = folded }
        return HStack(spacing: floats ? 8 + 2 / 3 : 7 + 1 / 3) {
            Image(systemName: "magnifyingglass").font(.system(size: 17, weight: .semibold)).frame(width: 20 + 2 / 3).accessibilityHidden(true)
            TextFieldBody(prompt: search.prompt, isSecure: false, text: search.text)
                .accessible { $0.role = "searchField"; $0.label = "Search" }
            if !search.text.wrappedValue.isEmpty {
                Button { search.text.wrappedValue = "" } label: { Image(systemName: "xmark.circle.fill").frame(width: 20, height: 20) }
                    .buttonStyle(.plain).accessibilityLabel(Text(verbatim: "Clear text"))
            }
        }
        .environment(\.textFieldStyle, AnyTextFieldStyle(kind: .plain))
        .environment(\.placeholderStyle, fold == nil ? nil : .secondary)
        .fontWeight(.medium)
        .environment(\.fieldMargins, EdgeInsets(top: inset, leading: floats ? 41 + 1 / 3 : 40, bottom: inset, trailing: search.text.wrappedValue.isEmpty ? 14 : 42))
        .padding(EdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 14 + 1 / 3))
        .opacity(1 - min((fold ?? 0) / 9, 1))
        .frame(height: max(height - (fold ?? 0), 0))
        .glassEffect(fold == nil ? .regular : .identity)
        .background { if fold != nil { Capsule().fill(Color.tertiaryFill) } }
    }
    private var plain: some View {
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
