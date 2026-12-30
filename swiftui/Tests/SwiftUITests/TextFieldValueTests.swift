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
}
