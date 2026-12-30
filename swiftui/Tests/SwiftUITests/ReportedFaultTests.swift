@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct ReportedFaultTests {
    private func tree<V: View>(_ view: V) -> [AccessibilityElement] {
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: view)
        host.update()
        return host.accessibilityTree().children
    }
    #if canImport(FoundationAdditions)
    private func shown(_ key: LocalizedStringKey) -> String { Text(key).resolve(in: EnvironmentValues()).string }
    @Test func countedWordsFollowTheNumber() {
        for (count, text) in [(12, "12 songs"), (1, "1 song"), (0, "0 songs"), (1234, "1,234 songs")] { #expect(shown("^[\(count) song](inflect: true)") == text) }
        #expect(shown("Mix of ^[\(1) songs](inflect: true) by \("Ann")") == "Mix of 1 song by Ann")
        #expect(shown("^[\(3) piece of cake](inflect: true)") == "3 pieces of cake")
        #expect(shown("^[\(2) Category](inflect: true), ^[\(2) box](inflect: true), ^[\(2) person](inflect: true)") == "2 Categories, 2 boxes, 2 people")
        #expect(shown("^[\(2) new song](inflect: true)") == "2 new songs")
        #expect(shown("^[\(2) \("City")](inflect: true), ^[\(3) \(Text("Song"))](inflect: true)") == "2 Cities, 3 Songs")
        #expect(shown("a ^[plain mark](other: 1) b") == "a plain mark b")
    }
    #endif
    @Test func invisibleElementsAreNotInTheTree() {
        #expect(tree(VStack { Text("Seen"); Text("Clear").opacity(0); Button("Gone") {}.opacity(0); Button("Hidden") {}.accessibilityHidden(true); HStack { Text("Inner") }.accessibilityHidden(true) }).compactMap(\.label) == ["Seen"])
        #expect(tree(HStack { Text("Named") }.accessibilityHidden(true).accessibilityIdentifier("x")).isEmpty)
        #expect(tree(HStack { Text("Named") }.accessibilityHidden(true).accessibilityLabel("x")).isEmpty)
        #expect(tree(Button { } label: { HStack { Image(systemName: "star").accessibilityHidden(true); Text("Star") } }).map(\.label) == ["Star"])
    }
    @Test func lettersAfterASpaceKeepTheirPlace() throws {
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: Text(verbatim: "12 songs").contentTransition(.numericText()))
        host.update()
        func find(_ node: RenderNode) -> RenderNode? { node.children.count == 7 ? node : node.children.lazy.compactMap(find).first }
        let letters = try #require(find(host.render())).children, whole = ViewHost(size: CGSize(width: 390, height: 844), rootView: Text(verbatim: "12 ").fixedSize())
        whole.update()
        #expect(letters[2].frame.minX > letters[1].frame.maxX + 1)
        for (a, b) in zip(letters.dropFirst(2), letters.dropFirst(3)) { #expect(abs(a.frame.maxX - b.frame.minX) < 0.5) }
    }
    @Test func glassButtonsFollowTheirSizeAndShape() throws {
        func pane(_ view: some View) -> (CGRect, GlassDrawing.Shape, Path?)? {
            let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: view)
            host.update()
            func find(_ node: RenderNode) -> (CGRect, GlassDrawing.Shape, Path?)? {
                if case .glass(let glass) = node.content { return (node.frame, glass.shapes[0], node.clip) }
                return node.children.lazy.compactMap(find).first
            }
            return find(host.render())
        }
        let large = try #require(pane(Button("Play") {}.buttonStyle(.glassProminent).controlSize(.large)))
        #expect((49...52).contains(large.0.height) && large.1.cornerRadius == large.0.height / 2)
        let square = try #require(pane(Button("Play") {}.buttonStyle(.glassProminent).buttonBorderShape(.roundedRectangle(radius: 9))))
        #expect(square.1.cornerRadius == 9)
        let even = try #require(pane(Color.clear.frame(width: 100, height: 100).glassEffect(.regular, in: UnevenRoundedRectangle(topLeadingRadius: 20, topTrailingRadius: 20))))
        #expect(even.1.cornerRadius == 20 && even.1.bottomRadius == 0 && even.2 == nil)
        let side = try #require(pane(Color.clear.frame(width: 100, height: 100).glassEffect(.regular, in: UnevenRoundedRectangle(bottomTrailingRadius: 30, topTrailingRadius: 30))))
        #expect(side.2?.contains(CGPoint(x: 99, y: 1)) == false && side.2?.contains(CGPoint(x: 1, y: 1)) == true)
    }
}
@MainActor @Test func picturesKnowTheirBundle() {
    let bundle = Bundle(for: ViewHost.self) == .main ? Bundle(path: "/tmp") : Bundle(path: "/usr")
    let h = phone(Image("dough/plain", bundle: bundle).resizable().frame(width: 40, height: 40))
    #expect(h.labels == ["dough/plain"])
    #expect(BundledName.split(BundledName.join("a", .main)).folder == nil)
    #expect(BundledName.split(BundledName.join("a", bundle)).folder == bundle?.bundlePath)
}
