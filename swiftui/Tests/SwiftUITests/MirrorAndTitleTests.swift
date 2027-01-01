@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

/// Shapes where text runs from right to left, styles with a place of their own, titles made of views, and keyframes in an app's own types.
@MainActor @Suite struct MirrorAndTitleTests {
    /// A triangle at the start of its frame.
    private struct Arrow: Shape {
        nonisolated func path(in rect: CGRect) -> Path { Path { $0.move(to: rect.origin); $0.addLine(to: CGPoint(x: rect.midX / 2, y: rect.midY)); $0.addLine(to: CGPoint(x: rect.minX, y: rect.maxY)); $0.closeSubpath() } }
    }
    private struct Steady: Shape {
        nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
        nonisolated func path(in rect: CGRect) -> Path { Arrow().path(in: rect) }
    }
    @Test func shapesTurnAroundWithTheText() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 40)
        #expect(Arrow().path(in: rect, .leftToRight).boundingRect == CGRect(x: 0, y: 0, width: 25, height: 40))
        #expect(Arrow().path(in: rect, .rightToLeft).boundingRect == CGRect(x: 75, y: 0, width: 25, height: 40))
        #expect(Steady().path(in: rect, .rightToLeft).boundingRect.minX == 0)
        #expect(AnyShape(Steady()).path(in: rect, .rightToLeft).boundingRect.minX == 0)
        #expect(Arrow().stroke().path(in: rect, .rightToLeft).boundingRect.minX > 50)
        #expect(UnevenRoundedRectangle(topLeadingRadius: 20).path(in: rect, .rightToLeft).contains(CGPoint(x: 1, y: 1)))
        #expect(!UnevenRoundedRectangle(topLeadingRadius: 20).path(in: rect, .rightToLeft).contains(CGPoint(x: 99, y: 1)))
        #expect(Arrow.role == .fill && type(of: Arrow().stroke(lineWidth: 2)).role == .stroke)
    }
    @Test func aStyleCanLieInARectangle() {
        let paint = _RectShapeStyle(base: LinearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom), rect: CGRect(x: 0, y: 50, width: 100, height: 25))
        guard case .linear(_, let a, let b) = paint.place(paint.paint(in: EnvironmentValues()), in: CGRect(x: 0, y: 0, width: 100, height: 100)) else { Issue.record("no gradient"); return }
        #expect(a == UnitPoint(x: 0.5, y: 0.5) && b == UnitPoint(x: 0.5, y: 0.75))
    }
    @Test func cornersAddToTheirEdges() {
        let corners = RectangleCornerInsets(topLeading: CGSize(width: 10, height: 20), topTrailing: CGSize(width: 5, height: 30), bottomLeading: .zero, bottomTrailing: CGSize(width: 7, height: 0))
        #expect(EdgeInsets(top: 1, leading: 1, bottom: 1, trailing: 1).inset(by: corners) == EdgeInsets(top: 31, leading: 11, bottom: 1, trailing: 8))
        #expect(EdgeInsets().inset(by: corners, edges: .top) == EdgeInsets(top: 30, leading: 0, bottom: 0, trailing: 0))
    }
    @Test func viewsStayClearOfRoundCorners() {
        final class Log { var all = RectangleCornerInsets(), small = CGFloat.zero }
        let log = Log()
        let host = phone(GeometryReader { proxy -> Color in log.all = proxy.containerCornerInsets; return Color.red }.frame(width: 200, height: 100).containerShape(RoundedRectangle(cornerRadius: 40)))
        _ = host.render()
        #expect(log.all.topLeading.width == 40 && log.all.bottomTrailing.height == 40)
        let moved = phone(Text("bar").containerCornerOffset(.leading).frame(width: 200, height: 100, alignment: .topLeading))
        let still = phone(Text("bar").frame(width: 200, height: 100, alignment: .topLeading))
        moved.render(); moved.render()
        #expect(moved.element(label: "bar")!.frame == still.element(label: "bar")!.frame)
    }
    /// Sizes from Apple's simulator. The line stays as high as in the full size.
    @Test func secondaryTextIsSmaller() {
        let full = ResolvedFont(family: nil, size: 17), small = full.secondary
        #expect(abs(small.size - 13.7) < 0.01 && small.weight == 500 && abs(ResolvedFont(family: nil, size: 50).secondary.size - 32.5) < 0.01)
        let host = phone(VStack { Text("one"); Text("two").textScale(.secondary); Text("six").textScale(.secondary, isEnabled: false); HStack { Text("ten") }.textScale(.secondary) })
        let frames = ["one", "two", "six", "ten"].map { host.element(label: $0)!.frame }
        #expect(frames.allSatisfy { $0[3] == frames[0][3] } && frames[1][2] < frames[0][2])
        #expect(Text("two").textScale(.secondary)._resolveText(in: EnvironmentValues()) == "two")
    }
    @Test func sheetsWithNothingInThemClose() {
        final class Log { var isShown = true, count = 0 }
        let log = Log()
        let host = phone(Text("page")._closesAtOnce(Binding(get: { log.isShown }, set: { log.isShown = $0 }), "a sheet in a test") { log.count += 1 })
        host.update()
        #expect(!log.isShown && log.count == 1)
    }
    @Test func turningGoesTheOtherWayFromRightToLeft() {
        func angles(_ direction: LayoutDirection) -> [Double] {
            var all: [Double] = []
            func walk(_ node: RenderNode) { for case .rotation(let radians, _) in node.transforms { all.append(radians) }; node.children.forEach(walk) }
            walk(phone(Color.red.frame(width: 10, height: 10).rotationEffect(.radians(1)).environment(\.layoutDirection, direction)).render())
            return all
        }
        #expect(angles(.leftToRight) == [1] && angles(.rightToLeft) == [-1])
    }
    @Test func colorsHaveNames() {
        #expect(Text("Paint it \(accessibilityName: .red)") == Text("Paint it \("red")"))
        #expect([Color.green, .yellow, .black, .white, .brown, .orange, .blue].map { $0.spokenName(in: EnvironmentValues()) } == ["green", "yellow", "black", "white", "brown", "orange", "blue"])
    }
    private struct Hop: KeyframeTrackContent {
        let height: Double
        var body: some KeyframeTrackContent<Double> { LinearKeyframe(height, duration: 1); LinearKeyframe(0, duration: 1) }
    }
    private struct Dance: Keyframes {
        var body: some Keyframes<Double> { KeyframeTrack { Hop(height: 10); Hop(height: 20) } }
    }
    @Test func keyframesCanBeTypesOfTheApp() {
        let line = KeyframeTimeline(initialValue: 0.0) { Dance() }
        #expect(line.duration == 4 && line.value(time: 0.5) == 5 && line.value(time: 3) == 20)
    }
    @Test func aViewStandsInForTheSmallTitle() {
        let small = phone(NavigationStack { Text("page").navigationTitle("Plain").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .title) { Text("Own") } } })
        #expect(small.labels.contains("Own") && !small.labels.contains("Plain"))
        let large = phone(NavigationStack { List { Text("page") }.navigationTitle("Plain").toolbar { ToolbarItem(placement: .title) { Text("Own") } } })
        #expect(large.labels.contains("Plain") && !large.labels.contains("Own"))
    }
    @Test func theDocumentIsInTheMenuOfTheTitle() {
        let host = phone(NavigationStack { Text("page").navigationTitle("Notes").navigationBarTitleDisplayMode(.inline).navigationDocument(URL(fileURLWithPath: "/tmp/Notes.txt")) })
        host.tap(host.element(label: "Notes, Actions Menu"))
        #expect(host.labels.contains("Notes") && host.labels.contains("Share"))
    }
    private struct Finder: View {
        @State var text = ""
        let behavior: SearchToolbarBehavior
        var body: some View { NavigationStack { List { Text("text \(text)") }.navigationTitle("Recipes").searchable(text: $text, prompt: "Find a recipe").searchToolbarBehavior(behavior) }.environment(\.systemVersion, 27) }
    }
    @Test func aSearchFieldCanBeAButton() {
        let host = phone(Finder(behavior: .minimize)), usual = phone(Finder(behavior: .automatic))
        func field(_ host: ViewHost) -> Bool { host.element(label: "Search")?.role != "button" }
        #expect(field(usual) && !field(host) && host.element(label: "Search")?.role == "button")
        host.tap(host.element(label: "Search"))
        #expect(field(host) && host.labels.contains("close"))
        host.tap(host.element(label: "close"))
        #expect(!field(host) && host.element(label: "Search")?.role == "button")
    }
}
