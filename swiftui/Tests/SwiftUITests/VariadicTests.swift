import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Mark: _ViewTraitKey { static var defaultValue: String { "none" } }
private struct Lines: _VariadicView_UnaryViewRoot {
    func body(children: _VariadicView.Children) -> some View {
        let last = children.last?.id
        VStack(spacing: 0) {
            ForEach(children) { child in
                child
                Text(child[Mark.self])
                if child.id != last { Divider() }
            }
        }
    }
}
private struct Every: _VariadicView.MultiViewRoot {
    func body(children: _VariadicView.Children) -> some View { ForEach(children) { $0.frame(height: 50) } }
}
/// An app's own gesture, with state.
private struct Slide: Gesture {
    var changed: (Bool, CGFloat) -> Void
    @State private var isSliding = false
    @GestureState private var distance: CGFloat = 0
    var body: some Gesture {
        DragGesture(coordinateSpace: .global)
            .updating($distance) { value, state, _ in state = value.translation.width }
            .onChanged { value in
                if !isSliding { isSliding = true; changed(true, distance) }
            }
            .onEnded { isSliding = false; changed(false, $0.translation.width) }
    }
}
private struct Halved: ViewModifier { var isSmall: Bool; func body(content: Content) -> some View { content.frame(width: isSmall ? 50 : 100, height: 20) } }

@MainActor @Suite struct VariadicTests {
    @Test func rootsReadTheirChildren() {
        let h = phone(VStack(spacing: 0) {
            _VariadicView.Tree(Lines()) { Text("A")._trait(Mark.self, "first"); Text("B") }
            _VariadicView.Tree(Every()) { Color.red.accessibilityLabel("x"); Group { Text("C"); Text("D") } }
        })
        #expect(h.labels == ["A", "first", "B", "none", "C", "D"] || h.labels == ["A", "first", "B", "none", "x", "C", "D"])
        #expect(abs(h.element(label: "D")!.frame[1] - h.element(label: "C")!.frame[1] - 50) < 0.5)
    }
    @Test(arguments: [false, true]) func ownGesturesKeepState(isWrapped: Bool) {
        var log: [String] = []
        let slide = Slide { log.append("\($0) \(Int($1))") }
        let h = isWrapped ? host(200, 200, Color.red.gesture(slide.simultaneously(with: TapGesture()).onEnded { _ in })) : host(200, 200, Color.red.gesture(slide))
        for start in [1.0, 5.0] {
            h.touchBegan(at: CGPoint(x: 20, y: 100), time: start)
            for i in 1...4 { h.touchMoved(at: CGPoint(x: 20 + 20 * i, y: 100), time: start + Double(i) * 0.05) }
            h.touchEnded(at: CGPoint(x: 100, y: 100), time: start + 0.3)
        }
        #expect(log.count == 4 && log[1] == "false 80" && log[2].hasPrefix("true"))
    }
    @Test func gesturesCanBeMissing() {
        var taps = 0
        func gesture(_ isOn: Bool) -> _GestureStep<TapGesture>? { isOn ? TapGesture().onEnded { taps += 1 } : nil }
        for isOn in [true, false] {
            let h = host(100, 100, Color.red.simultaneousGesture(gesture(isOn)))
            _ = h.tap(at: CGPoint(x: 50, y: 50))
        }
        #expect(taps == 1)
    }
    @Test func modifiersCombine() {
        let h = phone(Color.red.accessibilityLabel("box").modifier(Halved(isSmall: true).animation(.default)).modifier(EmptyModifier().concat(_ScaleEffect(scale: CGSize(width: 2, height: 2)))))
        _ = h.render()
        var path = Path()
        path.move(to: .zero)
        path.addArc(tangent1End: CGPoint(x: 100, y: 0), tangent2End: CGPoint(x: 100, y: 100), radius: 20)
        #expect(abs(path.currentPoint!.x - 100) < 0.01 && abs(path.currentPoint!.y - 20) < 0.01)
        #expect(path.elements.count <= 4)
        #expect(abs(path.boundingRect.maxX - 100) < 0.01 && abs(path.boundingRect.minY) < 0.01)
    }
    @Test func smallCapitals() {
        let runs = Text("Ab c").font(.body.smallCaps()).resolve(in: EnvironmentValues()).runs
        #expect(runs.map(\.string) == ["A", "B", " ", "C"] && runs[1].font.size < runs[0].font.size)
        #expect(Text("Ab").font(.body.uppercaseSmallCaps()).resolve(in: EnvironmentValues()).runs.map(\.string) == ["A", "b"])
    }
}
