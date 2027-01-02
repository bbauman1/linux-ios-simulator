import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

/// Apps' own types for what containers hold, and builders used in unusual ways.
@MainActor struct OwnContentTests {
    private struct Mine: TabContent {
        var body: some TabContent<String> {
            Tab("One", systemImage: "star", value: "one") { Text("First") }
            Tab("Two", systemImage: "moon", value: "two") { Text("Second") }
        }
    }
    @Test func tabsFromAnAppsOwnType() {
        let host = phone(TabView(selection: .constant("two")) { Mine() })
        #expect(host.labels.contains("One") && host.labels.contains("Two") && host.labels.contains("Second") && !host.labels.contains("First"))
    }
    /// Keyframes without tracks, with conditions and loops.
    @Test(arguments: [true, false]) func keyframesOfAPlainValue(isLong: Bool) {
        let timeline = KeyframeTimeline(initialValue: 0.0) {
            LinearKeyframe(10.0, duration: 1)
            if isLong { LinearKeyframe(30.0, duration: 1) }
            for step in 1...2 { LinearKeyframe(Double(step), duration: 1) }
        }
        #expect(timeline.duration == (isLong ? 4 : 3) && timeline.value(time: 0.5) == 5 && timeline.value(time: 1.5) == (isLong ? 20 : 5.5))
    }
    private struct Filled: ShapeStyle, View { func resolve(in environment: EnvironmentValues) -> Color { .red } }
    @Test func aStyleOfAnAppIsAView() {
        #expect(phone(Filled().frame(width: 20, height: 10).accessibilityElement().accessibilityLabel("red")).element(label: "red")!.frame[2...] == [20, 10])
    }
    #if canImport(CoreTransferable)
    /// Like `draggable(Color)` into `dropDestination(for: Color.self)`.
    @Test func colorsAreTransferred() {
        var taken: [Color] = []
        let payload = DragPayload.holding(Color(red: 1, green: 0.5, blue: 0))
        #expect(payload.holds(Color.self))
        payload.load(Color.self) { taken = $0 }
        for _ in 0..<50 where taken.isEmpty { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02)) }
        let c = taken.first?.resolve(in: EnvironmentValues())
        #expect(c?.red == 1 && abs((c?.green ?? 0) - 0.5) < 0.01 && c?.blue == 0)
    }
    #endif
}
