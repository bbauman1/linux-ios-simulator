import Testing
@testable @_spi(Host) import SwiftUI

private enum Kind: String, CaseIterable { case fruit, vegetable }
private struct Shop: View {
    var activation = SearchScopeActivation.automatic
    @State private var text = ""
    @State private var kind = Kind.fruit
    @Environment(\.toolbarVerticalEdge) private var edge
    var body: some View {
        NavigationStack {
            Text("Looking for \(kind.rawValue), \(edge == nil ? "flat" : "upright")")
                .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always))
                .searchScopes($kind, activation: activation) { ForEach(Kind.allCases, id: \.self) { Text($0.rawValue) } }
        }
    }
}
@MainActor @Suite struct SearchScopeTests {
    @Test func scopesAppearWithTheFirstLetterAndChoose() throws {
        let h = phone(Shop())
        #expect(h.element(label: "vegetable") == nil)
        h.element(label: "Search").map { _ = h.tap($0) }
        #expect(h.element(label: "vegetable") == nil)
        h.type("a")
        let choice = try #require(h.element(label: "vegetable")), field = try #require(h.element(label: "Search"))
        #expect(choice.frame[1] > field.frame[1] + field.frame[3])
        _ = h.tap(choice)
        #expect(h.labels.contains("Looking for vegetable, flat"))
        h.element(label: "Cancel").map { _ = h.tap($0) }
        #expect(h.element(label: "vegetable") == nil)
    }
    @Test func scopesCanAppearWithTheSearch() {
        let h = phone(Shop(activation: .onSearchPresentation))
        h.element(label: "Search").map { _ = h.tap($0) }
        #expect(h.element(label: "vegetable") != nil)
    }
}
