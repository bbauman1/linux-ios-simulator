import Testing
@_spi(Host) @testable import SwiftUI

/// Sizes and places measured on Apple's simulator, from the pages `field-rows`, `spinners` and `bar-places` of test app 18.
@MainActor @Suite struct MeasuredControlTests {
    private func height(_ view: some View, ios: Int = 18) -> CGFloat {
        var height: CGFloat = 0
        let h = phone(view.onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height = $0 }, ios: ios)
        _ = h.labels
        return height
    }
    @Test func fieldsFollowTheirText() {
        let line = height(Text("A").font(.caption2))
        for ios in [18, 27] {
            #expect(abs(height(TextField("", text: .constant("A")).font(.caption2), ios: ios) - line - 5 / 3) < 0.01)
            #expect(height(TextField("", text: .constant("A")).font(.caption2).textFieldStyle(.roundedBorder), ios: ios) == 34)
        }
        #expect(height(TextField("A", text: .constant("")).font(.caption2), ios: 27) == 22)
        #expect(height(SecureField("", text: .constant("A"))) == height(Text("A")))
    }
    @Test func smallSpinners() {
        #expect(height(ProgressView().controlSize(.small)) == 14 && height(ProgressView().controlSize(.mini)) == 14)
        #expect(height(ProgressView()) == 20 && height(ProgressView().controlSize(.extraLarge)) == 37)
    }
    @Test func destructiveActionsComeLast() throws {
        for ios in [18, 27] {
            let h = phone(NavigationStack {
                Text("Inside").toolbar {
                    ToolbarItem(placement: .destructiveAction) { Button("Discard", role: .destructive) {} }
                    ToolbarItem(placement: .topBarTrailing) { Button("Star") {} }
                }
            }, ios: ios)
            let discard = try #require(h.element(label: "Discard")), star = try #require(h.element(label: "Star"))
            #expect(discard.frame[0] > star.frame[0] + star.frame[2])
        }
    }
    @Test func missingImagesTakeNoRoom() { #expect(height(Image("nothing-here")) == 0) }
}
