import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

@MainActor struct ToolbarStateTests {
    @Test(arguments: [18, 27]) func disabledToolbarButtonsAreMarked(ios: Int) {
        let h = phone(NavigationStack { Text("x").toolbar { ToolbarItem { Button("Save") {}.disabled(true) }; ToolbarItem(placement: .cancellationAction) { Button("Cancel") {}.disabled(true) }; ToolbarItem(placement: .bottomBar) { Button("Low", systemImage: "star") {}.disabled(true) } } }, ios: ios)
        for name in ["Save", "Cancel", "Low"] { #expect(h.element(label: name)?.enabled == false, "\(name)") }
    }
    @Test(arguments: [18, 27]) func pagesBehindSheetsAreMarked(ios: Int) {
        struct Page: View {
            @State var shows = false
            var body: some View { NavigationStack { VStack { Text("behind"); Button("Open") { shows = true } }.toolbar { Button("Done") {} } }.sheet(isPresented: $shows) { Button("Done") { shows = false } } }
        }
        let h = phone(Page(), ios: ios)
        h.tap(h.element(label: "Open")); h.advance(to: 3)
        #expect(h.element(label: "behind")?.covered == true && h.element(label: "Done")?.covered == nil)
        h.tap(h.element(label: "Done")); h.advance(to: 6)
        #expect(h.element(label: "behind") != nil && h.element(label: "behind")?.covered == nil)
    }
    @Test func aLoopMakesItems() {
        enum Tint: ShapeStyle { case warm }  // needs no resolve(in:)
        let h = phone(NavigationStack { Text("x").toolbar {
            ToolbarItem(placement: .primaryAction) { Button("One") {} }
            ForEach(2..<4, id: \.self) { n in ToolbarItem(placement: .primaryAction) { Button("Item \(n)") {} }.visibilityPriority(.low) }
        } }, ios: 27)
        for name in ["One", "Item 2", "Item 3"] { #expect(h.element(label: name) != nil, "\(name)") }
    }
}
