@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct PageTests {
    private final class Log { var events: [String] = [] }
    private struct Pages: View {
        let log: Log
        @State private var page = 0
        var body: some View {
            VStack {
                Button("Last") { page = 2 }
                TabView(selection: $page) {
                    ForEach(0..<3) { n in Color.red.overlay { Text(verbatim: "Page \(n)") }.tag(n).onAppear { log.events.append("+\(n)") }.onDisappear { log.events.append("-\(n)") } }
                }
                .tabViewStyle(.page)
            }
        }
    }
    @Test func pagesAppearWhenTheyComeIntoView() {
        let log = Log(), host = phone(Pages(log: log))
        host.update()
        #expect(log.events == ["+0"])
        host.touchBegan(at: CGPoint(x: 350, y: 500), time: 1)
        for step in 1...10 { host.touchMoved(at: CGPoint(x: 350 - Double(step) * 25, y: 500), time: 1 + Double(step) * 0.05) }
        #expect(log.events == ["+0", "+1"])
        host.touchEnded(at: CGPoint(x: 100, y: 500), time: 1.6)
        host.update()
        #expect(host.labels.contains("Page 1"))
        let last = host.element(label: "Last")!.frame
        host.tap(at: CGPoint(x: last[0] + 5, y: last[1] + 5))
        host.update()
        #expect(host.labels.contains("Page 2") && log.events.contains("+2"))
    }
}
