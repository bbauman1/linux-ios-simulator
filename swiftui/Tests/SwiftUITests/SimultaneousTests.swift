import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

/// Gestures that work next to each other, and views whose window goes away.
@MainActor @Suite struct SimultaneousTests {
    private final class Log { var events: [String] = [] }

    @Test func aButtonHearsAnExtraTap() {
        let log = Log(), h = phone(Button("Go") { log.events.append("button") }.simultaneousGesture(TapGesture().onEnded { log.events.append("gesture") }))
        h.element(label: "Go").map { _ = h.tap($0) }
        #expect(log.events.sorted() == ["button", "gesture"])
    }
    @Test func anExtraDragDoesNotStopScrolling() {
        let log = Log()
        let h = phone(ScrollView { ForEach(0..<60, id: \.self) { Text("Row \($0)").frame(height: 40) } }.simultaneousGesture(DragGesture().onChanged { log.events.append("\(Int($0.translation.height))") }.onEnded { _ in log.events.append("end") }))
        let before = h.element(label: "Row 5")!.frame[1]
        h.touchBegan(at: CGPoint(x: 200, y: 500), time: 1)
        for step in 1...6 { h.touchMoved(at: CGPoint(x: 200, y: 500 - Double(step) * 20), time: 1 + Double(step) * 0.02) }
        h.touchEnded(at: CGPoint(x: 200, y: 380), time: 1.5)
        #expect(log.events.last == "end" && log.events.dropLast().last == "-120")
        #expect(h.element(label: "Row 5")!.frame[1] < before - 60)
    }
    @Test func pinchingAndTurningWorkTogether() {
        let log = Log()
        let h = phone(Color.red.frame(width: 200, height: 200).gesture(MagnifyGesture().onEnded { log.events.append("size \($0.magnification)") }).simultaneousGesture(RotateGesture().onEnded { log.events.append("turn \(Int($0.rotation.degrees.rounded()))") }))
        h.pinchBegan(at: CGPoint(x: 200, y: 432), time: 1)
        h.pinchChanged(scale: 1.5, rotation: .degrees(20), time: 1.1)
        h.pinchEnded(time: 1.2)
        #expect(log.events.sorted() == ["size 1.5", "turn 20"])
    }
    @Test func priorityBeatsTheViewsInside() {
        let log = Log(), h = phone(Text("Tap").onTapGesture { log.events.append("inside") }.highPriorityGesture(TapGesture().onEnded { log.events.append("outside") }))
        h.element(label: "Tap").map { _ = h.tap($0) }
        #expect(log.events == ["outside"])
    }
    @Test func extraPressesAndDoubleTaps() {
        let log = Log()
        let h = phone(Text("Tap").onTapGesture { log.events.append("tap") }.simultaneousGesture(TapGesture(count: 2).onEnded { log.events.append("double") }).simultaneousGesture(LongPressGesture().onEnded { _ in log.events.append("long") }))
        let place = CGPoint(x: 201, y: 449)
        for time in [1.0, 1.2] { h.touchBegan(at: place, time: time); h.touchEnded(at: place, time: time + 0.05) }
        #expect(log.events == ["tap", "double", "tap"])
        h.touchBegan(at: place, time: 3)
        #expect(h.isAdvancing)
        h.advance(to: 3.6)
        #expect(log.events.last == "long")
    }

    @Test func viewsLeaveAndEnterTheWindow() {
        struct Page: View {
            let log: Log
            @State var count = 0
            @State var showsMore = false
            var body: some View {
                VStack {
                    Button("Count \(count)") { count += 1 }
                    Button("More") { showsMore = true }
                    if showsMore { Text("Extra").onAppear { log.events.append("extra") } }
                }.onAppear { log.events.append("in") }.onDisappear { log.events.append("out") }
            }
        }
        let log = Log(), h = phone(Page(log: log))
        h.element(label: "Count 0").map { _ = h.tap($0) }
        #expect(log.events == ["in"])
        h.isInWindow = false
        #expect(log.events == ["in", "out"])
        // What is new appears only when the window is back.
        h.element(label: "More").map { _ = h.tap($0) }
        #expect(log.events == ["in", "out"] && h.labels.contains("Extra"))
        h.isInWindow = true
        #expect(log.events.dropFirst(2).sorted() == ["extra", "in"] && h.labels.contains("Count 1"))
    }
}
