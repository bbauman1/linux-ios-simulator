import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct SectionIndexTests {
    private struct Page: View {
        var visibility = Visibility.automatic
        var body: some View {
            List { ForEach(["A", "B", "C", "D", "E"], id: \.self) { letter in
                Section(letter) { ForEach(0..<10) { Text(verbatim: "Row \(letter)\($0)") } }.sectionIndexLabel(letter == "B" ? nil : Text(letter))
            } }.listStyle(.plain).listSectionIndexVisibility(visibility)
        }
    }
    /// Where a text is drawn, in the window.
    private func places(_ text: String, _ node: RenderNode, _ origin: CGPoint = .zero) -> [CGRect] {
        let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y)
        if case .text(let drawn) = node.content, drawn.string == text { return [frame] }
        return node.children.flatMap { places(text, $0, frame.origin) }
    }
    private func letter(_ text: String, _ host: ViewHost) -> CGRect? { places(text, host.render()).first { $0.minX > 380 } }
    private func show(_ page: Page) -> ViewHost {
        let host = ViewHost(size: CGSize(width: 402, height: 700), rootView: page)
        host.update(); _ = host.render(); host.update()
        return host
    }
    @Test func lettersJumpToTheirSections() throws {
        let host = show(Page())
        #expect(letter("A", host) != nil && letter("B", host) == nil && letter("E", host) != nil)
        let d = try #require(letter("D", host))
        #expect((places("Row D0", host.render()).first?.minY ?? 9999) > 700)
        host.tap(at: CGPoint(x: d.midX, y: d.midY))
        host.update()
        let row = try #require(places("Row D0", host.render()).first)
        #expect(row.minY > 0 && row.minY < 80, "\(row)")
    }
    @Test func canBeHidden() { #expect(letter("A", show(Page(visibility: .hidden))) == nil) }
    @Test func lettersThatDoNotFitBecomeDots() {
        #expect(SectionIndexModifier.shown(3, in: 100) == [0, 1, 2])
        let few = SectionIndexModifier.shown(26, in: 100)
        #expect(few.count == 7 && few.first == 0 && few.last == 25 && few.filter { $0 == nil }.count == 3)
    }
}
