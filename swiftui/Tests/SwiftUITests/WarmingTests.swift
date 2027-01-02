import Testing
@testable import SwiftUI

/// Types that are built before a page shows them, beside the app.
struct WarmingTests {
    struct Inner<Content: View>: View {
        var content: Content
        var body: some View { content.padding() }
    }
    struct Page: View {
        var isOpen = false
        var body: some View {
            VStack { if isOpen { Inner(content: Text("a")).modifier(Framed()) } else { Text("b") } }
        }
    }
    struct Framed: ViewModifier {
        func body(content: Content) -> some View { content.border(.red) }
    }
    /// Holds itself with a larger type each time.
    struct Endless<Value>: View {
        var depth = 0
        var body: some View { if depth < 2 { AnyView(Endless<[Value]>(depth: depth + 1)) } }
    }
    struct Nested<Value>: View {
        struct Own<Number: BinaryInteger>: View { var body: some View { Text("c") } }
        var body: some View { Own<Int>() }
    }
    struct Sized<let count: Int>: View {
        var body: some View { Text("\(count)") }
    }
    struct Several<each Part: View>: View {
        var parts: (repeat each Part)
        var body: some View { Text("d") }
    }

    @Test func goesIntoBranchesThatAreNotShown() {
        #expect(Warming.prepareNow(Page.self) > 8)
        // Each type is looked at once. Those of the closed branch are known already.
        #expect(Warming.prepareNow(Page.self) == 0)
        #expect(Warming.prepareNow(Inner<Text>.self) == 0)
        #expect(Warming.prepareNow(ModifierBody<Framed>.self) == 0)
    }
    /// Parameters that are numbers, lists of types, or belong to the type around it must not be read as types.
    @Test func leavesOtherParametersAlone() {
        #expect(Warming.prepareNow(Sized<3>.self) > 0)
        #expect(Warming.prepareNow(Several<Text, Color>.self) > 0)
        #expect(Warming.prepareNow(Nested<String>.self) > 0)
        #expect(Warming.prepareNow(Endless<Int>.self) > 0)
    }
}
