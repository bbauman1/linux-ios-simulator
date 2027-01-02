import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct FieldLineTests {
    private struct Field: View {
        @State var text: String
        @FocusState var isFocused: Bool
        var side = TextAlignment.leading
        var body: some View {
            TextField("Name", text: $text).focused($isFocused).multilineTextAlignment(side).frame(width: 120)
            Button("Type") { isFocused = true }
        }
    }
    private func focused(_ field: Field) -> ViewHost {
        let h = phone(field)
        h.element(label: "Type").map { _ = h.tap($0) }
        _ = h.labels
        return h
    }
    private func caret(_ h: ViewHost, _ offset: Int) -> CGFloat {
        _ = h.labels
        return h.editing.input?.geometry.caret(offset, h.textEngine)?.minX ?? .nan
    }

    @Test func aLongLineFollowsTheCursor() {
        let h = focused(Field(text: ""))
        h.type("The quick brown fox jumps over the lazy dog", capitalizes: false)
        #expect((100...120).contains(caret(h, 43)) && caret(h, 0) < -100)
        // The line stays where it is until the cursor would leave the field.
        h.editing.select(40..<40)
        let end = caret(h, 43)
        #expect((100...120).contains(end))
        h.editing.select(0..<0)
        #expect(abs(caret(h, 0)) < 1)
    }
    @Test func shortTextStandsWhereTheFieldWantsIt() {
        for isTyping in [false, true] {
            func start(_ side: TextAlignment) -> CGFloat {
                let field = Field(text: "ab", side: side), h = isTyping ? focused(field) : phone(field)
                _ = h.labels
                guard isTyping else { return .nan }
                return caret(h, 0)
            }
            guard isTyping else { _ = start(.trailing); continue }
            let (left, middle, right) = (start(.leading), start(.center), start(.trailing))
            #expect(abs(left) < 1 && right > 90 && abs(middle - right / 2) < 1, "\(left) \(middle) \(right)")
        }
    }
}
