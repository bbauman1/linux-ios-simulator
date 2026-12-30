#if canImport(FoundationAdditions)
import Foundation
import FoundationAdditions
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct EditActionTests {
    private final class Names { var all = ["a", "b", "c"] }

    @Test func bindingsChangeWithTheRows() {
        let names = Names(), binding = Binding(get: { names.all }, set: { names.all = $0 })
        let both = ForEach(binding, id: \.self, editActions: .all) { $name in Text(name) }
        both.move?([0], 3)
        #expect(names.all == ["b", "c", "a"])
        both.delete?([0, 2])
        #expect(names.all == ["c"])
        let one = ForEach(binding, id: \.self, editActions: [.move]) { $name in Text(name) }
        #expect(one.move != nil && one.delete == nil)
        _ = List(binding, id: \.self, editActions: .delete) { $name in Text(name) }
        _ = Text("x").confirmationDialog(LocalizedStringResource("Sure?"), isPresented: .constant(false), titleVisibility: .visible) { Text("Yes") }
    }

    @Test func formattersInTexts() {
        let formatter = NumberFormatter(); formatter.numberStyle = .percent; formatter.locale = Locale(identifier: "en_US")
        #expect(Text("\(0.5, formatter: formatter) done")._resolveText(in: SwiftUICore.EnvironmentValues()) == "50% done")
    }
}
#endif
