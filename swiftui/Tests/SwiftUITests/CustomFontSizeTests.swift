@_spi(Host) @testable import SwiftUI
import Testing

/// Measured with the page type-sizes of 29-used-swiftui on iOS 18.0: 17 points become these whole numbers, in steps of the line height.
@MainActor struct CustomFontSizeTests {
    @Test func customFontsGrowWithTheLines() {
        let expected: [(DynamicTypeSize, CGFloat)] = [(.xSmall, 15), (.large, 17), (.xxxLarge, 22), (.accessibility1, 26), (.accessibility3, 37)]
        for (size, points) in expected {
            var env = EnvironmentValues()
            env.dynamicTypeSize = size
            #expect(Font.custom("Helvetica", size: 17).resolve(in: env).size == points)
            #expect(Font.custom("Helvetica", fixedSize: 17).resolve(in: env).size == 17)
        }
    }
}
@MainActor struct WordSuggestionTests {
    @Test func anEmptyFieldOffersFirstWords() throws {
        struct Page: View {
            @State var text = ""
            @FocusState var isFocused: Bool
            var body: some View { VStack { TextField("Name", text: $text).focused($isFocused).onAppear { isFocused = true }; Text("has \(text)") } }
        }
        let h = phone(Page(), ios: 18)
        h.showsKeyboard = true
        h.update(); h.advance(to: 2); h.update()
        h.tap(try #require(h.element(label: "The")))
        h.advance(to: 3); h.update()
        #expect(h.labels.contains("has The ") && !h.labels.contains("I’m"))
    }
}
