import Testing
@_spi(Host) @testable import SwiftUI

/// Sheets that open below a style of an app's own, as the paging library PagerTabStripView hands one down.
@MainActor @Suite struct SheetSettlingTests {
    private protocol PageStyle { var bar: () -> AnyView { get } }
    private struct Plain: PageStyle { var bar: () -> AnyView; var other: () -> AnyView; var size: CGFloat }
    private struct StyleKey: EnvironmentKey { static var defaultValue: any PageStyle { Plain(bar: { AnyView(Text("a")) }, other: { AnyView(Text("b")) }, size: 1) } }
    private struct Page: View {
        @State var isOpen = false
        var body: some View { Button("Open") { isOpen = true }.sheet(isPresented: $isOpen) { Text("In the sheet") } }
    }
    private struct Styled: View {
        @State var width: CGFloat = 0
        var body: some View { Page().transformEnvironment(\.self) { $0[StyleKey.self] = Plain(bar: { AnyView(Color.red.frame(width: width)) }, other: { AnyView(Color.red) }, size: 2) } }
    }
    @Test func opensBelowAnOwnStyle() throws {
        let h = phone(Styled())
        h.tap(try #require(h.element(label: "Open")))
        for i in 1...30 { h.render(at: Double(i) * 0.05) }
        #expect(h.element(label: "In the sheet") != nil)
        #expect(h.unsettledUpdates == 0)
    }
}
