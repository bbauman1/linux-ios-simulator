import Testing
@_spi(Host) @testable import SwiftUI

/// Measured with the page "labels" of test-apps/30-core-swiftui on iOS 18.0 and 27.2.
@MainActor @Suite struct LabelPlaceTests {
    @MainActor private final class Places { var middles: [String: Double] = [:] }
    private struct Labels: View {
        let places: Places
        private func noted<V: View>(_ name: String, _ view: V) -> some View {
            view.onGeometryChange(for: Double.self) { Double($0.frame(in: .global).midY) } action: { places.middles[name] = $0 }
        }
        var body: some View {
            Label { noted("lines", Text("one two three four").frame(width: 60)) } icon: { noted("number", Text("9.")) }
            Label { VStack { noted("first", Text("one")); Text("two").font(.title) } } icon: { noted("other", Text("8.")) }
            Label { noted("square", Color.red.frame(width: 50, height: 50)) } icon: { noted("middle", Text("7.")) }
        }
    }
    @Test func iconsStayBesideTheFirstLine() throws {
        let places = Places(), h = host(300, 300, VStack { Labels(places: places) })
        h.update()
        let m = places.middles
        #expect(try #require(m["lines"]) > #require(m["number"]) + 9)
        #expect(try abs(#require(m["first"]) - #require(m["other"])) < 0.1)
        #expect(try abs(#require(m["square"]) - #require(m["middle"])) < 0.1)
    }
    @Test func iconsInListsAreInTheMiddle() throws {
        let places = Places(), h = phone(List { Labels(places: places) })
        h.update()
        #expect(try abs(#require(places.middles["lines"]) - #require(places.middles["number"])) < 0.1)
    }
}
