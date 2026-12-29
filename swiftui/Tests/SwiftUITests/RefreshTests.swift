@testable @_spi(Host) import SwiftUI
import Testing

private final class Gate: @unchecked Sendable { var runs = 0, isOpen = false }
@MainActor @Suite struct RefreshTests {
    @Test func pullingDownRefreshes() async throws {
        let gate = Gate()
        let host = host(200, 400, ScrollView { Box("a", 200, 900) }.refreshable { gate.runs += 1; while !gate.isOpen { try? await Task.sleep(for: .milliseconds(2)) } })
        func pull(_ distance: CGFloat, _ time: Double) {
            host.touchBegan(at: CGPoint(x: 100, y: 50), time: time)
            for i in 1...10 { host.touchMoved(at: CGPoint(x: 100, y: 50 + distance * CGFloat(i) / 10), time: time + Double(i) / 60) }
            host.touchEnded(at: CGPoint(x: 100, y: 50 + distance), time: time + 1)
        }
        pull(60, 0)
        try await Task.sleep(for: .milliseconds(20))
        #expect(gate.runs == 0 && host.frame("a")![1] == 0)
        func wait(until isDone: () -> Bool) async throws { for _ in 0..<500 where !isDone() { try await Task.sleep(for: .milliseconds(5)) } }
        pull(300, 5)
        try await wait { gate.runs == 1 }
        #expect(gate.runs == 1); #expect(host.frame("a")![1] == 60)
        gate.isOpen = true
        try await wait { host.frame("a")![1] == 0 }
        #expect(host.frame("a")![1] == 0)
    }
    @Test func equalViewsAreNotRunAgain() {
        struct Row: View, Equatable { let n: Int, note: String; static nonisolated func == (a: Self, b: Self) -> Bool { a.n == b.n }; var body: some View { Text(note) } }
        struct Page: View { @State var n = 0; var body: some View { VStack { Row(n: n / 2, note: "note\(n)").equatable(); Button("go") { n += 1 } } } }
        let host = phone(Page())
        host.tap(host.control(label: "go"))
        #expect(host.labels.contains("note0"))
        host.tap(host.control(label: "go"))
        #expect(host.labels.contains("note2"))
    }
    @Test func modifiersReadTheEnvironment() {
        struct Spaced: EnvironmentalModifier {
            struct Pad: ViewModifier { let n: CGFloat; func body(content: Content) -> some View { content.padding(.leading, n) } }
            func resolve(in e: EnvironmentValues) -> some ViewModifier { Pad(n: e.isEnabled ? 10 : 30) }
        }
        let host = host(200, 100, VStack(alignment: .leading, spacing: 0) { Box("a", 20, 20).modifier(Spaced()); Box("b", 20, 20).modifier(Spaced()).disabled(true) })
        #expect(host.frame("b")![0] - host.frame("a")![0] == 20)
    }
    @Test func navigationTitlesFollowTheHost() {
        let host = phone(NavigationStack { Text("x").navigationTitle("Films") })
        host.updateEnvironment { $0.navigationTitleLook.largeTitle = .init(font: .system(size: 60)) }
        let height = host.element(label: "Films")!.frame[3]
        #expect(height > 60)
    }
}
