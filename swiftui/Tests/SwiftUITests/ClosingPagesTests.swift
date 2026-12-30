@testable @_spi(Host) import SwiftUI
import Testing

/// Found with the UI tests of NavigationBackport.
@MainActor @Suite struct ClosingPagesTests {
    private struct Page: View {
        let number: Int
        @Binding var last: Int
        @State private var isShown = false
        var body: some View {
            Text("Page \(number)").navigationTitle("Title \(number)")
                .background(NavigationLink(destination: AnyView(Page(number: number + 1, last: $last)), isActive: Binding(get: { last > number }, set: { if !$0, isShown { last = number } }), label: { EmptyView() }).hidden())
                .onAppear { isShown = true }
                .onDisappear { isShown = false }
        }
    }
    private struct Pages: View { @State var last = 3; var body: some View { NavigationView { Page(number: 1, last: $last) } } }
    @Test func aPageAppearsBeforeTheOneAboveIsClosed() {
        let host = phone(Pages())
        #expect(host.labels.contains("Page 3"))
        host.tap(host.control(label: "Title 2"))
        #expect(host.labels.contains("Page 2") && !host.labels.contains("Page 3"))
        host.tap(host.control(label: "Title 1"))
        #expect(host.labels.contains("Page 1") && !host.labels.contains("Page 2"))
    }

    private struct AnyPath: View {
        @State var path: [AnyHashable] = [7]
        var body: some View { NavigationStack(path: $path) { Text("Root").navigationDestination(for: AnyHashable.self) { Text("Any \(String(describing: $0.base))") }.navigationDestination(for: String.self) { Text("Text \($0)") } } }
    }
    @Test func aDestinationForAnyValue() {
        #expect(phone(AnyPath()).labels.contains("Any 7"))
        #expect(phone(AnyPath(path: ["a"])).labels.contains("Text a"))
    }
}
