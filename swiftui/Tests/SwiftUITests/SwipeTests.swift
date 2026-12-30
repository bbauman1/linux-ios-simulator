import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct SwipeTests {
    private final class Log { var events: [String] = [] }
    private struct Rows: View {
        let log: Log
        @State var names = ["Ann", "Bob", "Cid"]
        var body: some View {
            List {
                ForEach(names, id: \.self) { name in
                    Button(name) { log.events.append("open \(name)") }
                        .swipeActions { Button("Trash", role: .destructive) { names.removeAll { $0 == name } }; Button("Flag") { log.events.append("flag \(name)") }.tint(.orange) }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) { Button("Read") { log.events.append("read \(name)") } }
                }
            }
        }
    }
    private func host(_ log: Log) -> ViewHost { let h = ViewHost(size: CGSize(width: 390, height: 844), rootView: Rows(log: log)); h.update(); return h }
    private func middle(_ host: ViewHost, _ label: String) -> CGPoint? { host.element(label: label).map { CGPoint(x: $0.frame[0] + $0.frame[2] / 2, y: $0.frame[1] + $0.frame[3] / 2) } }
    private var time = 0.0
    /// Slow enough at the end that speed does not matter.
    private func swipe(_ host: ViewHost, _ name: String, _ width: CGFloat, at time: Double) {
        let y = middle(host, name)!.y, x: CGFloat = width < 0 ? 365 : 25
        host.touchBegan(at: CGPoint(x: x, y: y), time: time)
        for i in 1...10 { host.touchMoved(at: CGPoint(x: x + width * CGFloat(i) / 10, y: y), time: time + 0.02 * Double(i)) }
        host.touchMoved(at: CGPoint(x: x + width, y: y), time: time + 0.4)
        host.touchEnded(at: CGPoint(x: x + width, y: y), time: time + 0.5)
        host.advance(to: time + 1)
    }
    private func tap(_ host: ViewHost, _ point: CGPoint, at time: Double) {
        host.touchBegan(at: point, time: time); host.touchEnded(at: point, time: time + 0.05); host.advance(to: time + 0.9)
    }
    @Test func buttonsAppearAndWork() throws {
        let log = Log(), host = host(log)
        swipe(host, "Bob", -120, at: 0)
        let trash = try #require(middle(host, "Trash")), flag = try #require(middle(host, "Flag"))
        #expect(trash.x > flag.x)
        #expect(host.element(label: "Bob")!.frame[0] < 0)
        tap(host, flag, at: 2)
        #expect(log.events == ["flag Bob"] && host.element(label: "Trash") == nil)
        swipe(host, "Bob", -120, at: 4)
        tap(host, middle(host, "Trash")!, at: 6)
        #expect(host.element(label: "Bob") == nil && host.element(label: "Cid") != nil && host.openRow == nil)
    }
    @Test func aTouchElsewhereOnlyCloses() {
        let log = Log(), host = host(log)
        swipe(host, "Bob", -120, at: 0)
        tap(host, middle(host, "Cid")!, at: 2)
        #expect(log.events.isEmpty && host.element(label: "Trash") == nil)
        tap(host, middle(host, "Cid")!, at: 4)
        #expect(log.events == ["open Cid"])
        swipe(host, "Ann", -20, at: 6)
        #expect(host.element(label: "Trash") == nil)
    }
    @Test func fullSwipes() {
        let log = Log(), host = host(log)
        swipe(host, "Ann", -300, at: 0)
        #expect(host.element(label: "Ann") == nil && host.element(label: "Trash") == nil)
        // Without a full swipe the button stays to be tapped.
        swipe(host, "Bob", 300, at: 2)
        #expect(log.events.isEmpty)
        tap(host, middle(host, "Read")!, at: 4)
        #expect(log.events == ["read Bob"])
    }
}
