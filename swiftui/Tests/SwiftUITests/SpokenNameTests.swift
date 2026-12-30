import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

/// The names that controls and symbols have in the accessibility trees of Apple's simulator.
@MainActor struct SpokenNameTests {
    @Test func symbols() {
        let h = host(200, 300, VStack { Image(systemName: "star.circle.fill"); Image(systemName: "bell.badge.fill"); Image(systemName: "leaf"); Image(systemName: "xmark").accessibilityLabel("Shut") })
        #expect(h.accessibilityElements().compactMap(\.label) == ["Favorite", "bell.badge.fill", "leaf", "Shut"])
    }
    @Test func buttonsAreCalledByTheirText() {
        let h = host(200, 300, VStack {
            Button { } label: { HStack { Image(systemName: "star"); Text("34") } }
            Button { } label: { Image(systemName: "plus") }
            Button { } label: { HStack { Image(systemName: "star").accessibilityLabel("Rated"); Text("5") } }
        })
        #expect(h.accessibilityElements().compactMap(\.label) == ["34", "Add", "Rated, 5"])
    }
    struct Controls: View {
        @State var count = 2
        @State var size = "S"
        var body: some View {
            Stepper("Copies: \(count)", value: $count).accessibilityIdentifier("copies")
            Stepper("Steps", value: $count).labelsHidden()
            Picker("Size", selection: $size) { Text("Small").tag("S"); Text("Large").tag("L") }
            DatePicker("Start", selection: .constant(Date(timeIntervalSince1970: 1_767_225_600)), displayedComponents: .date).environment(\.timeZone, .gmt)
        }
    }
    @Test func controls() {
        let h = host(393, 500, VStack { Controls() })
        let more = h.element(label: "Copies: 2, Increment")
        #expect(more?.identifier == "copies-Increment" && more?.value == "2")
        #expect(h.element(label: "Steps, Decrement")?.identifier == "Decrement")
        #expect(h.element(label: "Size, Small")?.role == "button")
        #expect(h.element(label: "Date Picker")?.value == "Jan 1, 2026")
        h.tap(h.control(label: "Increment")); h.render()
        #expect(h.element(label: "Copies: 3, Increment")?.value == "3")
    }
}
