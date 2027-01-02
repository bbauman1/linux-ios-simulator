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
}
