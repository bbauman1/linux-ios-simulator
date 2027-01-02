@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

/// Names that were accepted and did nothing before.
@MainActor @Suite struct QuietNamesTests {
    @Test func clearColorsLetTouchesThrough() {
        final class Taps { var below = 0, above = 0 }
        let taps = Taps()
        func tap(_ view: some View) -> (Int, Int) {
            (taps.below, taps.above) = (0, 0)
            let h = phone(view)
            _ = h.render()
            h.tap(at: CGPoint(x: 201, y: 450))
            return (taps.below, taps.above)
        }
        let below = Color.red.onTapGesture { taps.below += 1 }
        #expect(tap(below.overlay { Color.clear }) == (1, 0))
        #expect(tap(below.overlay { GeometryReader { _ in Color.clear.onAppear {} } }) == (1, 0))
        #expect(tap(below.overlay { Rectangle().fill(.clear).onTapGesture { taps.above += 1 } }) == (1, 0))
        #expect(tap(below.overlay { Color.clear.contentShape(Rectangle()).onTapGesture { taps.above += 1 } }) == (0, 1))
        #expect(tap(below.overlay { Color.black.opacity(0.001).onTapGesture { taps.above += 1 } }) == (0, 1))
    }
    @Test func accessibilityChildrenStandForTheirParent() {
        let h = phone(Canvas { _, _ in }.accessibilityLabel("Graph").accessibilityChildren { HStack { Text("Mon 3"); Text("Tue 5") } })
        let all = String(describing: h.accessibilityElements())
        #expect(all.contains("Mon 3") && all.contains("Tue 5"))
    }
    @Test func findsInAnEditor() throws {
        struct Page: View {
            @State var text = "One fish, two fish, red Fish"
            @State var isFinding = false
            var body: some View { VStack { Button("Open") { isFinding = true }; TextEditor(text: $text).findNavigator(isPresented: $isFinding); Text("now: \(text)") } }
        }
        let h = phone(Page())
        _ = h.render()
        #expect(h.element(identifier: "find-field") == nil)
        h.tap(h.element(label: "Open"))
        _ = h.render()
        #expect(h.element(identifier: "find-field") != nil)
        h.type("fish")
        _ = h.render()
        #expect(h.element(label: "1 of 3") != nil)
        h.tap(h.element(label: "Previous"))
        _ = h.render()
        #expect(h.element(label: "3 of 3") != nil)
        h.tap(h.element(label: "Done"))
        _ = h.render()
        #expect(h.element(identifier: "find-field") == nil)
    }
    @Test func matches() {
        #expect(FindPlaces.matches("a", in: "Abca") == [0..<1, 3..<4])
        #expect(FindPlaces.matches("", in: "Abca").isEmpty)
        #expect(FindPlaces.matches("é", in: "née").count == 2)
    }
    #if canImport(FoundationAdditions)
    @Test func activitiesAreCurrentWhileShown() {
        final class Seen { var titles: [String] = [] }
        let seen = Seen(), h = phone(Text("a").userActivity("org.example.page") { $0.title = "Page"; seen.titles.append($0.activityType) })
        _ = h.render()
        #expect(seen.titles == ["org.example.page"])
    }
    #endif
    @Test func backgroundTasksRun() async {
        struct Empty: App { var body: some Scene { WindowGroup { Text("a") }.backgroundTask(.appRefresh("org.example.refresh")) { Done.count += 1 } } }
        enum Done { nonisolated(unsafe) static var count = 0 }
        _ = Empty().body
        #expect(BackgroundTaskActions.action(for: "other") == nil)
        await BackgroundTaskActions.action(for: "org.example.refresh")?()
        #expect(Done.count == 1)
    }
    @Test func scrollingKeepsToOneDirection() {
        func moved(_ lock: ScrollGestureAxisLock) -> CGPoint {
            final class Place { var point = CGPoint.zero }
            let place = Place()
            let h = phone(ScrollView([.horizontal, .vertical]) { Color.red.frame(width: 2000, height: 3000) }.scrollGestureAxisLock(lock).onScrollGeometryChange(for: CGPoint.self) { $0.contentOffset } action: { place.point = $1 })
            _ = h.render()
            h.touchBegan(at: CGPoint(x: 300, y: 600), time: 0)
            for i in 1...10 { h.touchMoved(at: CGPoint(x: 300 - 6 * CGFloat(i), y: 600 - 20 * CGFloat(i)), time: Double(i) / 10) }
            _ = h.render()
            return place.point
        }
        let free = moved(.disabled), locked = moved(.directional)
        #expect(free.x - locked.x > 30 && locked.y > 100, "\(free) \(locked)")
    }
    @Test func menusOpenAwayFromTheNearerHalf() throws {
        struct Page: View { let y: CGFloat; var body: some View { Menu("Options") { Button("One") {}; Button("Two") {} }.position(x: 200, y: y) } }
        for (y, isBelow) in [(300.0, true), (600.0, false)] {
            let h = phone(Page(y: y), ios: 18)
            _ = h.render()
            h.tap(h.element(label: "Options"))
            _ = h.render()
            #expect((try #require(h.frame(label: "One"))[1] > y) == isBelow)
        }
    }
    @Test func timedProgressSaysWhatIsLeft() {
        let now = Date(), h = phone(ProgressView(timerInterval: now.addingTimeInterval(-10)...now.addingTimeInterval(3600)))
        #expect(h.labels.contains { $0.contains("59:") || $0.contains("1:00:00") }, "\(h.labels)")
    }
    @Test func outlinesInTables() {
        struct Node: Identifiable { let id: Int; var inner: [Node]? }
        let rows = OutlineGroup([Node(id: 1, inner: [Node(id: 2), Node(id: 3)]), Node(id: 4)], children: \.inner)._rows
        #expect(rows.map(\.value.id) == [1, 4] && rows[0].children?.map(\.value.id) == [2, 3])
    }
    @Test func palettesChoose() {
        struct Page: View {
            @State var shape = "square"
            var body: some View {
                Menu("Shape") {
                    Picker("Shape", selection: $shape) { ForEach(["circle", "square"], id: \.self) { Image(systemName: $0).accessibilityLabel($0).tag($0) } }.pickerStyle(.palette).paletteSelectionEffect(.symbolVariant(.fill))
                }
                Text("now \(shape)")
            }
        }
        let h = phone(Page())
        _ = h.render()
        h.tap(h.element(label: "Shape"))
        _ = h.render()
        h.tap(h.element(label: "circle"))
        _ = h.render()
        #expect(h.labels.contains("now circle"))
    }
}
