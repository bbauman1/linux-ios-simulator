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

    private struct Numbered: View {
        @State var path: [AnyHashable] = []
        var body: some View { NavigationStack(path: $path) { Button("Both") { path = [99, "sheep"] }.navigationTitle("Home").navigationDestination(for: Int.self) { Text("Number \($0)").navigationTitle("\($0)") }.navigationDestination(for: String.self) { Text("Text \($0)").navigationTitle("Visualise") } } }
    }
    @Test func theMiddleOfAShortBackButton() {
        let host = phone(Numbered())
        host.tap(host.control(label: "Both"))
        #expect(host.labels.contains("Text sheep"))
        host.tap(host.control(label: "99"))
        #expect(host.labels.contains("Number 99"))
        host.tap(host.control(label: "Home"))
        #expect(host.labels.contains("Both"))
    }

    private struct LinkLook: ButtonStyle { func makeBody(configuration: Configuration) -> some View { NavigationLink {} label: { configuration.label } } }
    private struct Borrowed: View {
        @State var taps = 0
        var body: some View { NavigationStack { List { Button("Row") { taps += 1 }.buttonStyle(LinkLook()); Text("Taps \(taps)") } } }
    }
    @Test func aButtonWithTheLookOfALink() {
        let host = phone(Borrowed())
        host.tap(host.control(label: "Row"))
        #expect(host.labels.contains("Taps 1"))
    }

    /// A stack's state has actions that hold the stack. Whatever the app gave the pages stayed in memory with it.
    private final class Model { nonisolated(unsafe) static var count = 0; let text = "Inside"; init() { Self.count += 1 }; deinit { Self.count -= 1 } }
    private struct Settings: View {
        @State private var model = Model()
        @State private var path: [Int] = []
        @Environment(\.dismiss) private var dismiss
        var body: some View {
            NavigationStack(path: $path) {
                List { Button("Next") { path = [1] }; Text(model.text) }
                    .navigationDestination(for: Int.self) { Text("Number \($0) \(model.text)") }
                    .toolbar { Button("Done") { dismiss() } }.navigationTitle("Settings")
            }
        }
    }
    private struct Opener: View {
        @State var isShown = false
        var body: some View { Button("Open") { isShown = true }.sheet(isPresented: $isShown) { Settings() } }
    }
    @Test func aClosedStackLeavesNothingBehind() {
        let host = phone(Opener())
        var time = 0.0
        func settle() { for _ in 0..<80 { time += 1 / 30.0; host.advance(to: time) } }
        for _ in 0..<4 {
            host.tap(host.control(label: "Open")); settle()
            host.tap(host.control(label: "Next")); settle()
            #expect(host.labels.contains("Number 1 Inside"))
            host.tap(host.control(label: "Settings")); settle()
            host.tap(host.control(label: "Done")); settle()
            #expect(!host.labels.contains("Inside"))
        }
        #expect(Model.count <= 1)  // the drawing can still have the last one
    }
}
