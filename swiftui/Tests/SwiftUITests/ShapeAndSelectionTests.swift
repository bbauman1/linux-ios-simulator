import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct ShapeAndSelectionTests {
    /// What is drawn, with paths in window coordinates.
    private func drawn(_ node: RenderNode, _ origin: CGPoint = .zero) -> [(path: Path, line: CGFloat?)] {
        let origin = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY)
        var found: [(path: Path, line: CGFloat?)] = []
        if case .shape(let path, _, let drawing) = node.content, path.boundingRect.width < 200 { found.append((path.offsetBy(dx: origin.x, dy: origin.y), drawing.stroke?.lineWidth)) }
        if let clip = node.clip, clip.boundingRect.width < 200 { found.append((clip.offsetBy(dx: origin.x, dy: origin.y), nil)) }
        return found + node.children.flatMap { drawn($0, origin) }
    }
    @Test func outlinesAreShapes() {
        let shape = Circle().stroke(lineWidth: 4)
        let h = phone(shape.fill(.red).frame(width: 40, height: 40))
        // Still drawn as a line.
        #expect(drawn(h.render()).compactMap(\.line) == [4])
        #if canImport(CoreGraphics)
        #expect(shape.path(in: CGRect(x: 0, y: 0, width: 40, height: 40)).boundingRect.width > 43)
        #endif
    }
    @Test func shapesChange() {
        let area = CGRect(x: 0, y: 0, width: 100, height: 50)
        #expect(Rectangle().size(width: 10, height: 20).path(in: area).boundingRect == CGRect(x: 0, y: 0, width: 10, height: 20))
        #expect(Rectangle().scale(0.5).path(in: area).boundingRect == CGRect(x: 25, y: 12.5, width: 50, height: 25))
        #expect(Rectangle().offset(CGSize(width: 3, height: 4)).path(in: area).boundingRect.origin == CGPoint(x: 3, y: 4))
        let turned = Rectangle().rotation(.degrees(90)).path(in: area).boundingRect
        #expect(abs(turned.minX - 25) < 0.01 && abs(turned.height - 100) < 0.01)
    }
    @Test func shapesArePaintedMoreThanOnce() {
        let h = phone(Capsule().fill(.red).stroke(.blue, lineWidth: 2).strokeBorder(.green, lineWidth: 6).frame(width: 60, height: 30))
        #expect(drawn(h.render()).map(\.line) == [nil, 2, 6])
        #expect(drawn(h.render()).allSatisfy { $0.path.boundingRect.width <= 60 })
    }
    @Test func shapesFollowTheirContainer() {
        let h = phone(ZStack { ContainerRelativeShape().fill(.red).padding(8) }.frame(width: 100, height: 100).containerShape(RoundedRectangle(cornerRadius: 20, style: .circular)))
        let inner = drawn(h.render()).map(\.path)
        #expect(inner.count == 1)
        guard let path = inner.first else { return }
        let box = path.boundingRect, wanted = RoundedRectangle(cornerRadius: 12, style: .circular).path(in: box)
        #expect(box.width == 84)
        for (a, b) in zip(path.elements, wanted.elements) {
            if case .line(let p) = a, case .line(let q) = b { #expect(abs(p.x - q.x) < 0.01 && abs(p.y - q.y) < 0.01) }
        }
        #expect(path.elements.count == wanted.elements.count)
        // A rectangle without a container.
        let plain = phone(ContainerRelativeShape().fill(.red).frame(width: 30, height: 30))
        #expect(drawn(plain.render()).first?.path.elements.count == 5)
    }

    private struct Editor: View {

        @State var text = "one two"
        @State var selection: TextSelection?
        private var part: String {
            guard case .selection(let range)? = selection?.indices else { return "none" }
            return selection!.isInsertion ? "at \(text.distance(from: text.startIndex, to: range.lowerBound))" : String(text[range])
        }
        var body: some View {
            VStack {
                TextField("Words", text: $text, selection: $selection)
                Button("Pick") { selection = TextSelection(range: text.range(of: "one")!) }
                Text("selected \(part)")
            }
        }
    }
    @Test func appsReadAndSetTheSelection() {
        let h = phone(Editor())
        #expect(h.labels.contains("selected none"))
        h.tap(at: CGPoint(x: 200, y: 432))
        #expect(h.labels.contains { $0.hasPrefix("selected at ") })
        _ = h.element(label: "Pick").map { h.tap($0) }
        #expect(h.labels.contains("selected one"))
        #expect(h.type("x"))
        #expect(h.labels.contains("selected at 1"), "\(h.labels)")
    }
}
extension ShapeAndSelectionTests {
    @Test func colorsDescribeThemselves() {
        #expect("\(Color(red: 1, green: 0.5, blue: 0))" == "#FF8000FF" && "\(Color.red)" == "red")
    }
    @Test func barsFollowAProgress() async throws {
        let progress = Progress(totalUnitCount: 4)
        progress.completedUnitCount = 1
        let h = phone(ProgressView(progress))
        func value(_ e: [AccessibilityElement]) -> String? { e.lazy.compactMap { $0.role == "progressIndicator" ? $0.value : value($0.children) }.first }
        #expect(value(h.accessibilityElements()) == "25%")
        progress.completedUnitCount = 4
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(value(h.accessibilityElements()) == "100%")
    }
}
