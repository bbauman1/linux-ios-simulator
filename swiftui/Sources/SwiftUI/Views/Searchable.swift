import Foundation

public struct SearchFieldPlacement: Sendable {
    public enum NavigationBarDrawerDisplayMode: Sendable { case automatic, always }
    var isDrawer = false, isAlwaysShown = false, isPrincipal = false
    public static let automatic = Self(), toolbar = Self(), sidebar = Self(), navigationBarDrawer = Self(isDrawer: true)
    /// In the middle of the bar, in place of the title.
    public static var toolbarPrincipal: Self { Self(isPrincipal: true) }
    public static func navigationBarDrawer(displayMode: NavigationBarDrawerDisplayMode) -> Self { Self(isDrawer: true, isAlwaysShown: displayMode == .always) }
}
struct SearchContent { let text: Binding<String>, prompt: Text; /** Whether the title and the buttons stay during a search. */ var keepsBar = false; /** Whether a field at the bottom is only a button until someone searches. */ var isMinimized = false; /** Whether someone has searched here. */ var wasUsed: StateLocation<Bool>?; /** Told when a search begins and ends. */ var isPresented: Binding<Bool>?; var placement = SearchFieldPlacement.automatic, tokens: SearchTokens?, selection: Binding<TextSelection?>?; var typing = SearchTyping() }
/// What is said about typing around `searchable`. The bar that has the field is outside of that.
struct SearchTyping {
    var submit: [SubmitAction]?, keyboard: KeyboardKind?, capitalization: TextInputAutocapitalization?, autocorrects: Bool?, label: SubmitLabel?
}
extension View {
    nonisolated public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), placement: placement)
        return modifier(Searching(search: search))
    }
    nonisolated public func searchable(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
}
extension View {
    @_disfavoredOverload nonisolated public func searchable<S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, placement: placement, prompt: Text(prompt)) }
    nonisolated public func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil) -> some View {
        let search = SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), isPresented: isPresented, placement: placement)
        return modifier(Searching(search: search))
    }
    nonisolated public func searchable(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
    @_disfavoredOverload nonisolated public func searchable<S: StringProtocol>(text: Binding<String>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: S) -> some View { searchable(text: text, isPresented: isPresented, placement: placement, prompt: Text(prompt)) }
}
/// What someone chose to search for, in front of the text in the field.
struct SearchTokens { let chips: AnyView, isEmpty: () -> Bool, clear: () -> Void }
extension View {
    nonisolated public func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable {
        tokenSearch(text, tokens, isPresented, placement, prompt, token)
    }
    nonisolated public func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable {
        tokenSearch(text, tokens, nil, placement, prompt, token)
    }
    /// The suggested tokens are listed during the search. Choosing one puts it into the field in place of the text.
    nonisolated public func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable {
        tokenSearch(text, tokens, isPresented, placement, prompt, token).searchSuggestions { SuggestedTokens(text: text, tokens: tokens, suggested: suggestedTokens, token: token) }
    }
    nonisolated public func searchable<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(text: Binding<String>, tokens: Binding<C>, suggestedTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable {
        tokenSearch(text, tokens, nil, placement, prompt, token).searchSuggestions { SuggestedTokens(text: text, tokens: tokens, suggested: suggestedTokens, token: token) }
    }
    /// Views of the tokens can change them. A tap on such a token belongs to its view, so only the delete key and the field's clear button take one away.
    nonisolated public func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, isPresented: Binding<Bool>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable {
        editableSearch(text, editableTokens, isPresented, placement, prompt, token)
    }
    nonisolated public func searchable<C: RandomAccessCollection & RangeReplaceableCollection>(text: Binding<String>, editableTokens: Binding<C>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable {
        editableSearch(text, editableTokens, nil, placement, prompt, token)
    }
    nonisolated private func editableSearch<C: RandomAccessCollection & RangeReplaceableCollection>(_ text: Binding<String>, _ tokens: Binding<C>, _ isPresented: Binding<Bool>?, _ placement: SearchFieldPlacement, _ prompt: Text?, _ token: @escaping (Binding<C.Element>) -> some View) -> some View where C.Element: Identifiable {
        let chosen = SearchTokens(chips: AnyView(EditableChips(tokens: tokens, token: token)), isEmpty: { tokens.wrappedValue.isEmpty }, clear: { tokens.wrappedValue = C() })
        return modifier(Searching(search: SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), isPresented: isPresented, placement: placement, tokens: chosen)))
    }
    nonisolated private func tokenSearch<C: RandomAccessCollection & RangeReplaceableCollection, T: View>(_ text: Binding<String>, _ tokens: Binding<C>, _ isPresented: Binding<Bool>?, _ placement: SearchFieldPlacement, _ prompt: Text?, _ token: @escaping (C.Element) -> T) -> some View where C.Element: Identifiable {
        let chips = AnyView(TokenChips(tokens: tokens, token: token))
        let chosen = SearchTokens(chips: chips, isEmpty: { tokens.wrappedValue.isEmpty }, clear: { tokens.wrappedValue = C() })
        return modifier(Searching(search: SearchContent(text: text, prompt: prompt ?? Text(verbatim: "Search"), isPresented: isPresented, placement: placement, tokens: chosen)))
    }
}
/// A tap takes a token away. Its look is an estimate.
private struct TokenChips<C: RandomAccessCollection & RangeReplaceableCollection, T: View>: View where C.Element: Identifiable {
    let tokens: Binding<C>, token: (C.Element) -> T
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(tokens.wrappedValue)) { one in
                Button { tokens.wrappedValue.removeAll { $0.id == one.id } } label: {
                    token(one).tokenLook()
                }
                .buttonStyle(.plain)
            }
        }
        .fixedSize()
    }
}
private struct EditableChips<C: RandomAccessCollection & RangeReplaceableCollection, T: View>: View where C.Element: Identifiable {
    let tokens: Binding<C>, token: (Binding<C.Element>) -> T
    /// The collection has no setter for one element, so its place is replaced.
    private func binding(_ one: C.Element) -> Binding<C.Element> {
        Binding { tokens.wrappedValue.first { $0.id == one.id } ?? one } set: { new in
            guard let place = tokens.wrappedValue.firstIndex(where: { $0.id == one.id }) else { return }
            tokens.wrappedValue.replaceSubrange(place...place, with: [new])
        }
    }
    var body: some View {
        HStack(spacing: 4) { ForEach(Array(tokens.wrappedValue)) { token(binding($0)).tokenLook() } }.fixedSize()
    }
}
extension View {
    fileprivate func tokenLook() -> some View {
        font(.system(size: 15)).lineLimit(1).padding(.horizontal, 6).frame(height: 24).background(Color.tertiaryFill, in: RoundedRectangle(cornerRadius: 6))
    }
}
private struct SuggestedTokens<C: RandomAccessCollection & RangeReplaceableCollection, T: View>: View where C.Element: Identifiable {
    let text: Binding<String>, tokens: Binding<C>, suggested: Binding<C>, token: (C.Element) -> T
    var body: some View {
        ForEach(suggested.wrappedValue.filter { one in !tokens.wrappedValue.contains { $0.id == one.id } }) { one in
            Button { tokens.wrappedValue.append(one); text.wrappedValue = "" } label: { token(one).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) }
        }
    }
}
/// Whether the search field at the bottom of a phone is only a button until someone taps it. Since iOS 26.
public struct SearchToolbarBehavior: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), minimize = Self(name: "minimize")
}
extension View { nonisolated public func searchToolbarBehavior(_ behavior: SearchToolbarBehavior) -> some View {
    transformPreference(BarKey.self) { $0.search?.isMinimized = behavior == .minimize }
} }
/// What starts a search in a tab view with a search tab.
public struct TabSearchActivation: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), searchTabSelection = Self(name: "searchTabSelection")
}
extension View {
    /// Choosing the search tab starts a search. In the iOS 27 look, that tab gets its own button, and the tab bar turns into the field.
    public func tabViewSearchActivation(_ activation: TabSearchActivation) -> some View { environment(\.tabSearchActivation, activation) }
}
/// Gives the field to the bar above, or to the stacks inside.
private struct Searching: ViewModifier {
    let search: SearchContent
    @State private var outer = OuterSearch()
    @State private var wasUsed = StateLocation(false)
    @Environment(\.searchKeepsBar) private var keepsBar
    @Environment(\.submit) private var submit
    @Environment(\.keyboardKind) private var keyboard
    @Environment(\.autocapitalization) private var capitalization
    @Environment(\.disableAutocorrection) private var withoutCorrection
    @Environment(\.submitLabel) private var label
    func body(content: Content) -> some View {
        var search = search
        let _ = search.wasUsed = wasUsed, _ = search.keepsBar = keepsBar
        // A search field is no text field for `onSubmit(of:)`.
        let _ = search.typing = SearchTyping(submit: submit?.filter { $0.triggers.contains(.search) }.map { SubmitAction(triggers: .text, run: $0.run) },
                                             keyboard: keyboard, capitalization: capitalization, autocorrects: withoutCorrection.map { !$0 }, label: label)
        let _ = outer.content = search
        content.environment(\.outerSearch, outer).transformPreference(BarKey.self) { [search] in $0.search = search }
    }
}
/// A search that belongs to a whole tab view or stack. Always the same object, so that a new text doesn't update everything inside.
final class OuterSearch { nonisolated(unsafe) var content: SearchContent?; nonisolated init() {} }
/// The search of the screen that the search tab shows, while the tab bar is its field.
@MainActor final class TabField {
    let bar: StateLocation<BarContent>, title: TitleCollapse
    init(bar: StateLocation<BarContent>, title: TitleCollapse) { (self.bar, self.title) = (bar, title) }
    func start() { title.isSearching.set(true, transaction: .current); bar.current.search?.wasUsed?.set(true, transaction: .current); bar.current.search?.isPresented?.wrappedValue = true }
    func end() { bar.current.search?.text.wrappedValue = ""; title.isSearching.set(false, transaction: .current); bar.current.search?.isPresented?.wrappedValue = false }
}
private struct OuterSearchKey: EnvironmentKey { static var defaultValue: OuterSearch? { nil } }
private struct ActivationKey: EnvironmentKey { static var defaultValue: TabSearchActivation { .automatic } }
private struct SearchKeepsBarKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct SearchTabKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var outerSearch: OuterSearch? { get { self[OuterSearchKey.self] } set { self[OuterSearchKey.self] = newValue } }
    var tabSearchActivation: TabSearchActivation { get { self[ActivationKey.self] } set { self[ActivationKey.self] = newValue } }
    var searchKeepsBar: Bool { get { self[SearchKeepsBarKey.self] } set { self[SearchKeepsBarKey.self] = newValue } }
    /// Inside a tab with the search role.
    var isInSearchTab: Bool { get { self[SearchTabKey.self] } set { self[SearchTabKey.self] = newValue } }
}
extension View {
    /// What someone may be looking for, in a list over the screen until it is empty or the search ends.
    nonisolated public func searchSuggestions<S: View>(@ViewBuilder _ suggestions: () -> S) -> some View {
        let hasNone = S.self == EmptyView.self
        return modifier(HandingOn(part: AnyView(suggestions())) { if !hasNone { $0.suggestions = $0.suggestions ?? $1 } })
    }
    /// The older form, with the suggestions in the same call.
    nonisolated public func searchable<S: View>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: Text? = nil, @ViewBuilder suggestions: () -> S) -> some View {
        searchable(text: text, placement: placement, prompt: prompt).searchSuggestions(suggestions)
    }
    nonisolated public func searchable<S: View>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: LocalizedStringKey, @ViewBuilder suggestions: () -> S) -> some View {
        searchable(text: text, placement: placement, prompt: prompt).searchSuggestions(suggestions)
    }
    @_disfavoredOverload nonisolated public func searchable<V: View, S: StringProtocol>(text: Binding<String>, placement: SearchFieldPlacement = .automatic, prompt: S, @ViewBuilder suggestions: () -> V) -> some View {
        searchable(text: text, placement: placement, prompt: prompt).searchSuggestions(suggestions)
    }
    /// The text that a suggestion puts into the search field.
    nonisolated public func searchCompletion(_ completion: String) -> some View { modifier(SearchCompletion(text: completion)) }
    /// What is marked in the search field.
    nonisolated public func searchSelection(_ selection: Binding<TextSelection?>) -> some View { transformPreference(BarKey.self) { $0.search?.selection = selection } }
    nonisolated public func searchFocused(_ binding: FocusState<Bool>.Binding) -> some View { modifier(SearchFocus(isFocused: { binding.wrappedValue }, set: { binding.wrappedValue = $0 })) }
    nonisolated public func searchFocused<V: Hashable>(_ binding: FocusState<V>.Binding, equals value: V) -> some View {
        modifier(SearchFocus(isFocused: { binding.wrappedValue == value }, set: { if $0 { binding.wrappedValue = value } else if binding.wrappedValue == value { binding.wrappedValue = binding.reset } }))
    }
}
/// When the choice between search scopes appears. It goes when the search ends.
public struct SearchScopeActivation: Hashable, Sendable {
    let name: String
    /// On an iPhone, the same as `onTextEntry`.
    public static let automatic = Self(name: "automatic"), onTextEntry = Self(name: "onTextEntry"), onSearchPresentation = Self(name: "onSearchPresentation")
}
struct SearchScopes { let picker: AnyView, activation: SearchScopeActivation }
extension View {
    nonisolated public func searchScopes<V: Hashable, S: View>(_ scope: Binding<V>, @ViewBuilder scopes: () -> S) -> some View { searchScopes(scope, activation: .automatic, scopes) }
    nonisolated public func searchScopes<V: Hashable, S: View>(_ scope: Binding<V>, activation: SearchScopeActivation, @ViewBuilder _ scopes: () -> S) -> some View {
        let all = scopes()
        let made = SearchScopes(picker: AnyView(Picker(selection: scope) { all } label: { Text(verbatim: "Scope") }.pickerStyle(.segmented)), activation: activation)
        return transformPreference(BarKey.self) { $0.scopes = $0.scopes ?? made }
    }
}
/// Exists only during a search. Its distances are estimates.
struct ScopeBar: View {
    let scopes: SearchScopes, search: SearchContent
    @State private var hasTyped = false
    var body: some View {
        let isTyping = !search.text.wrappedValue.isEmpty
        Group {
            if scopes.activation == .onSearchPresentation || hasTyped || isTyping {
                scopes.picker.labelsHidden().padding(EdgeInsets(top: 1, leading: 16, bottom: 8, trailing: 16))
            }
        }
        .onChange(of: isTyping, initial: true) { _, isTyping in if isTyping { hasTyped = true } }
    }
}
private struct SearchTextKey: EnvironmentKey { static var defaultValue: Binding<String>? { nil } }
extension EnvironmentValues { fileprivate var searchText: Binding<String>? { get { self[SearchTextKey.self] } set { self[SearchTextKey.self] = newValue } } }
private struct TakenKey: EnvironmentKey { static var defaultValue: StateLocation<String?>? { nil } }
extension EnvironmentValues { fileprivate var takenSuggestion: StateLocation<String?>? { get { self[TakenKey.self] } set { self[TakenKey.self] = newValue } } }
private struct SearchCompletion: ViewModifier {
    let text: String
    @Environment(\.searchText) private var search
    @Environment(\.takenSuggestion) private var taken
    func body(content: Content) -> some View {
        if let search { Button { search.wrappedValue = text; taken?.set(text, transaction: .current) } label: { content.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle()) } } else { content }
    }
}
/// Ties the focus state to the search.
private struct SearchFocus: ViewModifier {
    let isFocused: () -> Bool, set: (Bool) -> Void
    func body(content: Content) -> some View {
        content.transformPreference(BarKey.self) { bar in
            guard var search = bar.search else { return }
            let own = search.isPresented
            search.isPresented = Binding(get: { own?.wrappedValue == true || isFocused() }, set: { own?.wrappedValue = $0; set($0) })
            bar.search = search
        }
    }
}
struct SuggestionList: View {
    let bar: StateLocation<BarContent>, title: TitleCollapse
    var body: some View {
        if title.isSearching.get(), let search = bar.get().search, let suggestions = bar.get().suggestions, title.takenSuggestion.get() != search.text.wrappedValue {
            ChildrenReader(suggestions) { children in
                if !children.isEmpty { List { ForEach(children) { $0 } }.listStyle(.plain).background(Color.systemBackground, ignoresSafeAreaEdges: .all) }
            }
            .environment(\.searchText, search.text).environment(\.takenSuggestion, title.takenSuggestion)
        }
    }
}
struct SearchField: View {
    enum Look: Equatable { case bar, floating, /** On glass that the tab bar draws. */ tabBar, /** Gray until someone searches, and folded by this much. */ folding(CGFloat) }
    let search: SearchContent
    var look = Look.bar
    private var hasTokens: Bool { search.tokens?.isEmpty() == false }
    @Environment(\.usesGlass) private var usesGlass
    var body: some View { Group { if usesGlass { glass } else { plain } }.environment(\.submitLabel, search.typing.label.flatMap { $0 == .return ? nil : $0 } ?? .search).environment(\.submit, search.typing.submit)
        .environment(\.keyboardKind, search.typing.keyboard ?? .text).environment(\.autocapitalization, search.typing.capitalization ?? .sentences).environment(\.disableAutocorrection, search.typing.autocorrects.map { !$0 }).environment(\.submitNeedsText, true).environment(\.fieldSelection, search.selection) }
    /// Measured on iOS 27.2 with test apps 03 and 14.
    private var glass: some View {
        let floats = look == .floating || look == .tabBar
        var fold: CGFloat?
        if case .folding(let folded) = look { fold = folded }
        let height: CGFloat = floats ? 48 : fold != nil && search.wasUsed?.get() != true ? 42 : 44, inset = (height - 20 - 1 / 3) / 2
        return HStack(spacing: floats ? 8 + 2 / 3 : 7 + 1 / 3) {
            Image(systemName: "magnifyingglass").font(.system(size: 17, weight: .semibold)).frame(width: 20 + 2 / 3).accessibilityHidden(true)
                .opacity(look == .tabBar ? 0 : 1)  // the tab bar brings its own
            if hasTokens { search.tokens?.chips }
            TextFieldBody(prompt: hasTokens ? Text(verbatim: "") : search.prompt, isSecure: false, text: search.text)
                .accessible { $0.role = "searchField"; $0.label = "Search" }
            if hasTokens || !search.text.wrappedValue.isEmpty {
                Button { search.text.wrappedValue = ""; search.tokens?.clear() } label: { Image(systemName: "xmark.circle.fill").frame(width: 20, height: 20) }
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
        .glassEffect(fold == nil && look != .tabBar ? .bar : .identity)
        .background { if fold != nil { Capsule().fill(Color.tertiaryFill) } }
    }
    private var plain: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.secondary).accessibilityHidden(true)
            if hasTokens { search.tokens?.chips }
            TextFieldBody(prompt: hasTokens ? Text(verbatim: "") : search.prompt, isSecure: false, text: search.text)
                .accessible { $0.role = "searchField"; $0.label = "Search" }
            if hasTokens || !search.text.wrappedValue.isEmpty {
                Button { search.text.wrappedValue = ""; search.tokens?.clear() } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.secondary) }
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
