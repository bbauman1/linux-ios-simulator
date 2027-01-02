@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct TouchTests {
    private final class Log { var lines: [String] = [] }
    /// Moves a finger along a line in steps of 1/60 second.
    private func drag(_ host: ViewHost, _ a: CGPoint, _ b: CGPoint, from start: Double, seconds: Double, holdsAtEnd: Bool = false) -> Double {
        host.touchBegan(at: a, time: start)
        let steps = max(1, Int(seconds * 60))
        for i in 1...steps { let t = CGFloat(i) / CGFloat(steps); host.touchMoved(at: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), time: start + Double(i) / 60) }
        let end = start + Double(steps) / 60 + (holdsAtEnd ? 0.3 : 0)
        host.touchEnded(at: b, time: end)
        return end
    }

    /// The app is active at the latest when a finger comes down. In the middle of a press that would lose it.
    @Test func pressRightAfterLaunchCounts() async throws {
        struct V: View {
            @Environment(\.scenePhase) var phase
            let pressed: (ScenePhase) -> Void
            var body: some View { Button("Go") { pressed(phase) }.frame(width: 100, height: 100) }
        }
        var phases: [ScenePhase] = [], environment = EnvironmentValues()
        environment.scenePhase = .inactive
        let host = ViewHost(size: CGSize(width: 100, height: 100), environment: environment, rootView: V { phases.append($0) })
        _ = host.render()
        host.entersActiveNext()
        #expect(host.environment.scenePhase == .inactive)
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 0)
        #expect(host.environment.scenePhase == .active)
        try await Task.sleep(for: .milliseconds(60))
        host.touchEnded(at: CGPoint(x: 50, y: 50), time: 0.06)
        host.update()
        #expect(phases == [.active])
    }
    @Test func tapPressesAndReleases() {
        struct Style: ButtonStyle { let log: Log; func makeBody(configuration: Configuration) -> some View { log.lines.append(configuration.isPressed ? "down" : "up"); return configuration.label } }
        let log = Log(), host = host(100, 100, Button("Go") { log.lines.append("go") }.buttonStyle(Style(log: log)))
        log.lines = []
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 0)
        #expect(log.lines == ["down"])
        host.touchEnded(at: CGPoint(x: 50, y: 50), time: 0.05)
        #expect(log.lines == ["down", "go"] && host.isAdvancing)
        host.advance(to: 0.2)
        #expect(log.lines == ["down", "go", "up"] && !host.isAdvancing)
        // Sliding off the button before letting go does not press it.
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 1)
        host.touchMoved(at: CGPoint(x: 50, y: 99), time: 1.1)
        host.touchEnded(at: CGPoint(x: 50, y: 99), time: 1.2)
        #expect(!log.lines.dropFirst(3).contains("go"))
    }

    @Test func longPressAndDoubleTap() {
        let log = Log(), host = host(100, 100, Color.red.onTapGesture(count: 2) { log.lines.append("double") }.onLongPressGesture { log.lines.append("long") })
        let p = CGPoint(x: 50, y: 50)
        host.touchBegan(at: p, time: 0)
        host.advance(to: 0.4)
        #expect(log.lines.isEmpty)
        host.advance(to: 0.55)
        host.touchEnded(at: p, time: 0.6)
        #expect(log.lines == ["long"])
        for t in [1.0, 1.2] { host.touchBegan(at: p, time: t); host.touchEnded(at: p, time: t + 0.05) }
        #expect(log.lines == ["long", "double"])
        for t in [3.0, 4.0] { host.touchBegan(at: p, time: t); host.touchEnded(at: p, time: t + 0.05) }
        #expect(log.lines == ["long", "double"])
    }

    @Test func scrollingFollowsTheFingerAndCoasts() {
        let log = Log()
        let host = host(100, 200, ScrollView { VStack(spacing: 0) { ForEach(0..<200) { i in Button { log.lines.append("\(i)") } label: { Color.red.frame(width: 100, height: 50) }.accessibilityIdentifier("row\(i)") } } })
        func top() -> Double { host.frame("row0")![1] }
        // Held still at the end: the content stays where the finger left it, without the first 10 points, as on iOS.
        var time = drag(host, CGPoint(x: 50, y: 150), CGPoint(x: 50, y: 50), from: 0, seconds: 0.5, holdsAtEnd: true)
        host.advance(to: time + 1)
        #expect(abs(top() + 90) < 0.01 && !host.isAdvancing)
        // 1000 points per second travel about another 500 points.
        time = drag(host, CGPoint(x: 50, y: 150), CGPoint(x: 50, y: 50), from: time + 1, seconds: 0.1)
        #expect(host.isAdvancing)
        var last = top()
        while host.isAdvancing, time < 60 { time += 1.0 / 60; host.advance(to: time); #expect(top() <= last + 1e-6); last = top() }
        #expect(abs(top() + 695) < 25)
        #expect(log.lines.isEmpty)
        // A touch stops the movement without tapping.
        time = drag(host, CGPoint(x: 50, y: 150), CGPoint(x: 50, y: 50), from: time + 1, seconds: 0.1)
        host.advance(to: time + 0.1)
        host.touchBegan(at: CGPoint(x: 50, y: 100), time: time + 0.1)
        let stopped = top()
        host.touchEnded(at: CGPoint(x: 50, y: 100), time: time + 0.15)
        host.advance(to: time + 1)
        #expect(top() == stopped && log.lines.isEmpty)
    }

    @Test func nestedScrollViewsTakeTheirOwnDirection() {
        let host = host(200, 200, ScrollView { VStack(spacing: 0) {
            ScrollView(.horizontal) { HStack(spacing: 0) { ForEach(0..<10) { Box("card\($0)", 100, 100) } } }
            Box("below", 200, 1000)
        } })
        _ = drag(host, CGPoint(x: 150, y: 50), CGPoint(x: 90, y: 50), from: 0, seconds: 0.5, holdsAtEnd: true)
        #expect(abs(host.frame("card0")![0] + 50) < 0.01 && host.frame("below")![1] == 100)
        _ = drag(host, CGPoint(x: 150, y: 80), CGPoint(x: 150, y: 40), from: 2, seconds: 0.5, holdsAtEnd: true)
        #expect(abs(host.frame("card0")![0] + 50) < 0.01 && abs(host.frame("below")![1] - 70) < 0.01)
    }

    @Test func dragGesture() {
        final class Record { var ended: DragGesture.Value? }
        struct Content: View {
            let record: Record
            @State var place = CGSize.zero
            @GestureState var isDragging = false
            var body: some View {
                Color.red.frame(width: 50, height: 50).accessibilityElement().accessibilityIdentifier(isDragging ? "dragging" : "resting")
                    .offset(place)
                    .gesture(DragGesture().updating($isDragging) { _, state, _ in state = true }.onChanged { place = $0.translation }.onEnded { record.ended = $0; place = .zero })
            }
        }
        let record = Record(), host = host(300, 300, Content(record: record))
        host.touchBegan(at: CGPoint(x: 150, y: 150), time: 0)
        host.touchMoved(at: CGPoint(x: 155, y: 150), time: 0.1)
        #expect(host.frame("resting") != nil)
        host.touchMoved(at: CGPoint(x: 190, y: 170), time: 0.2)
        #expect(host.frame("dragging")! == [165, 145, 50, 50])
        host.touchEnded(at: CGPoint(x: 190, y: 170), time: 1)
        #expect(host.frame("resting")! == [125, 125, 50, 50])
        #expect(record.ended?.translation == CGSize(width: 40, height: 20) && record.ended?.startLocation == CGPoint(x: 25, y: 25))
    }

    @Test func gestureStateTellsItsLastValueWhenItGoesBack() {
        final class Record { var last: [CGFloat] = [] }
        struct Content: View {
            @GestureState var width: CGFloat
            init(record: Record) { _width = GestureState(initialValue: 0) { value, _ in record.last.append(value) } }
            var body: some View {
                Color.red.frame(width: 50, height: 50).accessibilityElement().accessibilityIdentifier("at \(Int(width))")
                    .gesture(DragGesture().updating($width) { value, state, _ in state = value.translation.width })
            }
        }
        let record = Record(), host = host(300, 300, Content(record: record))
        host.touchBegan(at: CGPoint(x: 150, y: 150), time: 0)
        host.touchMoved(at: CGPoint(x: 190, y: 150), time: 0.2)
        #expect(host.frame("at 40") != nil && record.last.isEmpty)
        host.touchEnded(at: CGPoint(x: 190, y: 150), time: 1)
        #expect(host.frame("at 0") != nil && record.last == [40])
    }

    @Test func sliderAndSwipeToDelete() {
        struct Content: View {
            @State var volume = 0.0
            @State var names = ["a", "b"]
            var body: some View { VStack { Slider(value: $volume); Text("\(Int(volume * 100))"); List { ForEach(names, id: \.self) { Text($0) }.onDelete { names.remove(atOffsets: $0) } } } }
        }
        let host = phone(Content())
        let slider = host.accessibilityElements().first { $0.role == "slider" }!.frame, y = slider[1] + 10
        _ = drag(host, CGPoint(x: slider[0] + 5, y: y), CGPoint(x: slider[0] + slider[2] * 0.75, y: y), from: 0, seconds: 0.3)
        #expect(host.labels.contains("75"))
        let row = host.element(label: "a")!.frame
        _ = drag(host, CGPoint(x: 350, y: row[1] + 10), CGPoint(x: 30, y: row[1] + 10), from: 2, seconds: 0.3)
        #expect(!host.labels.contains("a") && host.labels.contains("b"))
    }

    @Test func scrollViewsBounce() {
        let host = host(100, 200, ScrollView { Box("content", 100, 500) })
        host.touchBegan(at: CGPoint(x: 50, y: 50), time: 0)
        host.touchMoved(at: CGPoint(x: 50, y: 150), time: 0.2)
        let pulled = host.frame("content")![1]
        #expect(pulled > 30 && pulled < 60)
        // Back up: first the stretch goes, then the content scrolls.
        host.touchMoved(at: CGPoint(x: 50, y: 50), time: 0.4)
        #expect(host.frame("content")![1] == -10)
        host.touchMoved(at: CGPoint(x: 50, y: 30), time: 0.6)
        #expect(abs(host.frame("content")![1] + 30) < 1e-6)
        host.touchMoved(at: CGPoint(x: 50, y: 150), time: 0.8)
        host.touchEnded(at: CGPoint(x: 50, y: 150), time: 1.2)
        host.advance(to: 2)
        #expect(host.frame("content")![1] == 0 && !host.isAdvancing)
        // A fast flick runs into the end, goes a little further and comes back.
        var time = drag(host, CGPoint(x: 50, y: 190), CGPoint(x: 50, y: 40), from: 2, seconds: 0.1)
        var lowest = 0.0
        while host.isAdvancing, time < 20 { time += 1 / 60; host.advance(to: time); lowest = min(lowest, host.frame("content")![1]) }
        #expect(lowest < -305 && host.frame("content")![1] == -300)
    }

    @Test func pullingASheetDownAndSwipingBack() {
        struct Content: View {
            @State var isShown = false
            var body: some View { NavigationStack { VStack { NavigationLink("Next") { Text("Second") }; Button("Sheet") { isShown = true } }.sheet(isPresented: $isShown) { ScrollView { Box("inner", 300, 2000) } } } }
        }
        let host = phone(Content())
        host.tap(host.element(label: "Sheet"))
        let rest = host.frame("inner")![1]
        host.touchBegan(at: CGPoint(x: 200, y: 200), time: 0)
        host.touchMoved(at: CGPoint(x: 200, y: 300), time: 0.5)
        #expect(host.frame("inner")![1] == rest + 100)
        host.touchEnded(at: CGPoint(x: 200, y: 300), time: 1)
        #expect(host.frame("inner")![1] == rest)
        // Upwards it scrolls as usual, and downwards again too until it is at its top.
        _ = drag(host, CGPoint(x: 200, y: 600), CGPoint(x: 200, y: 500), from: 2, seconds: 0.3, holdsAtEnd: true)
        #expect(abs(host.frame("inner")![1] - (rest - 90)) < 1e-6)
        _ = drag(host, CGPoint(x: 200, y: 500), CGPoint(x: 200, y: 600), from: 3, seconds: 0.3, holdsAtEnd: true)
        #expect(abs(host.frame("inner")![1] - rest) < 1e-6)
        _ = drag(host, CGPoint(x: 200, y: 200), CGPoint(x: 200, y: 700), from: 4, seconds: 0.3)
        #expect(host.frame("inner") == nil)
        host.tap(host.element(label: "Next"))
        #expect(host.labels.contains("Second"))
        _ = drag(host, CGPoint(x: 5, y: 400), CGPoint(x: 200, y: 400), from: 6, seconds: 0.3)
        #expect(!host.labels.contains("Second"))
    }
}
