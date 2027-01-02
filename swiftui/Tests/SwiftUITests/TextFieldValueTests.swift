import Foundation
@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct TextFieldValueTests {
    private struct Page: View {
        @State var city = ""
        @State var log = ""
        @State var count = 5
        @State var price: Double? = nil
        @State var total = 2.5
        var body: some View {
            VStack {
                TextField("City", text: $city) { log += "return " }.disableAutocorrection(true).accessibilityIdentifier("city")
                TextField("Old", text: $city, onEditingChanged: { log += $0 ? "begin " : "end " }).accessibilityIdentifier("old")
                TextField("Count", value: $count, format: .number).accessibilityIdentifier("count")
                TextField("Price", value: $price, format: .number).accessibilityIdentifier("price")
                TextField("Total", value: $total, formatter: NumberFormatter()).accessibilityIdentifier("total")
                SecureField("Secret", text: $city) { log += "secret " }
                Text("log \(log)")
                Text("count \(count) price \(price ?? -1) total \(total)")
            }
        }
    }
    @Test func olderClosuresAreCalled() {
        let host = phone(Page())
        host.tap(host.element(identifier: "city")); host.type("a\n", capitalizes: false)
        #expect(host.labels.contains("log return "))
        host.tap(host.element(identifier: "old")); host.tap(host.element(identifier: "city"))
        #expect(host.labels.contains("log return begin end "))
    }
    @Test func valuesAreReadWhenEditingEnds() {
        let host = phone(Page())
        host.tap(host.element(identifier: "count")); host.type("7", capitalizes: false)
        #expect(host.labels.contains { $0.hasPrefix("count 5 ") })
        host.type("\n", capitalizes: false)
        #expect(host.labels.contains { $0.hasPrefix("count 57 ") })
        host.tap(host.element(identifier: "price")); host.type("3", capitalizes: false)
        host.tap(host.element(identifier: "count"))
        #expect(host.labels.contains { $0.contains("price 3.0") })
        host.type("x\n", capitalizes: false)
        #expect(host.labels.contains { $0.hasPrefix("count 57 ") })
    }
    @Test func fieldsWithoutCorrectionsHaveNoSuggestions() {
        let host = phone(VStack {
            TextField("Plain", text: .constant("")).accessibilityIdentifier("plain")
            TextField("Exact", text: .constant("")).autocorrectionDisabled().accessibilityIdentifier("exact")
        })
        host.showsKeyboard = true
        host.tap(host.element(identifier: "plain"))
        let usual = host.keyboardFrame.height
        host.tap(host.element(identifier: "exact"))
        #expect(usual - host.keyboardFrame.height == 45, "\(usual) \(host.keyboardFrame.height)")
    }
    @Test func lineHeightsAreWrittenAsAppleDoes() throws {
        for (height, text) in [(AttributedString.LineHeight.multiple(factor: 1.5), #"{"baselineInterval":{"multiple":{"factor":1.5}}}"#), (.exact(points: 20), #"{"baselineInterval":{"exact":{"points":20}}}"#), (.variable, #"{"baselineInterval":{"variable":{}}}"#)] {
            let data = try JSONEncoder().encode(height)
            #expect(String(decoding: data, as: UTF8.self) == text)
            #expect(try JSONDecoder().decode(AttributedString.LineHeight.self, from: data) == height)
        }
        var words = AttributedString("a"); words.lineHeight = .exact(points: 30)
        #expect(words.swiftUI.lineHeight == .exact(points: 30))
    }
}
