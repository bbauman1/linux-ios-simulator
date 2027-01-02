import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct SpinnerTests {
    private func spokes(_ node: RenderNode) -> [Double] { (node.spoke == nil ? [] : [node.opacity]) + node.children.flatMap(spokes) }
    @Test func spinnersTurnWithoutNewLayout() {
        let h = phone(ProgressView()), animator = Animator()
        animator.update(h.render(at: 0), animation: nil, at: 0)
        #expect(animator.isAnimating && animator.end == 0 && !h.needsUpdate && !h.isAdvancing)
        func brightest(_ time: Double) -> Int? { let all = spokes(animator.frame(at: time)); return all.firstIndex(of: all.max() ?? 0) }
        #expect(spokes(animator.frame(at: 0)).count == 8)
        #expect(brightest(0) == 0 && brightest(0.125) == 1 && brightest(0.5) == 4 && brightest(1) == 0)
        // Pictures for tests always show the same.
        #expect(spokes(h.render()).firstIndex(of: 0.876) == 6)
    }
    @Test func spinnersHaveTwoSizes() {
        let h = phone(VStack { ProgressView("Small"); ProgressView("Large").controlSize(.large) })
        let sizes = h.accessibilityElements().filter { $0.role == "progressIndicator" }.map { $0.frame[2] }
        #expect(sizes[1] - sizes[0] == 1)  // with their texts
    }
    @Test func spinnersGoAwayQuietly() {
        struct Page: View {
            @State var isLoading = true
            var body: some View { VStack { Button("Done") { isLoading = false }; if isLoading { ProgressView() } } }
        }
        let h = phone(Page()), animator = Animator()
        animator.update(h.render(at: 0), animation: nil, at: 0)
        h.tap(h.element(label: "Done")!)
        animator.update(h.render(at: 1), animation: nil, at: 1)
        #expect(!animator.isAnimating && spokes(animator.frame(at: 1)).isEmpty)
    }
}
