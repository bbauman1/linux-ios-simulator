@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct FarScrollTests {
    private final class Box { var proxy: ScrollViewProxy? }
    private struct Page: View {
        let box: Box
        var body: some View {
            ScrollViewReader { proxy in
                let _ = box.proxy = proxy
                ScrollView { LazyVStack(spacing: 0) { ForEach(0..<100, id: \.self) { Text("Row \($0)").frame(height: 50).id($0) } } }
            }
        }
    }
    /// The numbers of the rows in view.
    private func rows(_ host: ViewHost, _ height: CGFloat) -> [Int] {
        var found: [Int] = []
        func walk(_ node: RenderNode, _ y: CGFloat) {
            let y = y + node.frame.minY
            if case .text(let text) = node.content, y > -20, y < height, let number = Int(text.string.dropFirst(4)) { found.append(number) }
            node.children.forEach { walk($0, y) }
        }
        walk(host.render(), 0)
        return found.sorted()
    }
    @Test func rowsGoByOnTheWay() {
        let box = Box(), host = ViewHost(size: CGSize(width: 200, height: 400), rootView: Page(box: box))
        host.playsAnimatedValues = true
        func shown(at time: Double) -> [Int] { host.advance(to: time); host.render(at: time); return rows(host, 400) }
        #expect(shown(at: 0).first == 0)
        withAnimation(.linear(duration: 1)) { box.proxy!.scrollTo(80, anchor: .top) }
        _ = shown(at: 1); _ = shown(at: 1.01)
        for time in [1.25, 1.5, 1.75] {
            let rows = shown(at: time), expected = Int(80 * (time - 1))
            #expect(rows.count >= 7 && abs(rows.first! - expected) <= 2, "\(time): \(rows)")
        }
        #expect(shown(at: 2.1).contains(80) && shown(at: 2.2).first! >= 79)
        #expect(!host.isAdvancing)
        // A change of mind on the way goes on from there.
        withAnimation(.linear(duration: 1)) { box.proxy!.scrollTo(0, anchor: .top) }
        _ = shown(at: 3); _ = shown(at: 3.01)
        #expect(abs(shown(at: 3.5).first! - 40) <= 2)
        box.proxy!.scrollTo(5, anchor: .top)
        #expect(shown(at: 3.6).first! >= 4 && shown(at: 3.7).first! <= 5)
    }
}
