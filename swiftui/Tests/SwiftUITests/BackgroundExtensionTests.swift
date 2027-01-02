import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct BackgroundExtensionTests {
    private func host(_ view: some View) -> ViewHost {
        ViewHost(size: CGSize(width: 300, height: 400), safeAreaInsets: EdgeInsets(top: 50, leading: 0, bottom: 30, trailing: 0), rootView: view)
    }
    /// Where blurred copies are drawn, in the window.
    private func strips(_ node: RenderNode, _ origin: CGPoint = .zero) -> [CGRect] {
        let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y)
        return node.children.contains { $0.softEdge != nil } ? [frame] : node.children.flatMap { strips($0, frame.origin) }
    }
    @Test func fillsOnlyTheSafeAreaThatTheViewReaches() {
        #expect(strips(host(Color.red.backgroundExtensionEffect()).render()) == [CGRect(x: 0, y: 0, width: 300, height: 50), CGRect(x: 0, y: 370, width: 300, height: 30)])
        #expect(strips(host(Color.red.frame(width: 100, height: 100).backgroundExtensionEffect()).render()).isEmpty)
        #expect(strips(host(Color.red.backgroundExtensionEffect(isEnabled: false)).render()).isEmpty)
        let page = ScrollView { Color.red.frame(height: 200).backgroundExtensionEffect() }
        #expect(strips(host(page).render()).isEmpty)
        let beside = page.safeAreaInset(edge: .leading, spacing: 0) { Color.clear.frame(width: 60) }
        #expect(strips(host(beside).render()).map(\.width) == [60])
    }
    @Test func whatSaysThatNothingIsHereKeepsAMargin() {
        var card = CGRect.zero, icon = CGRect.zero
        let page = ScrollView {
            ContentUnavailableView { Color.red.frame(width: 40, height: 40).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { icon = $0 } }
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { card = $0 }
        }
        let view = host(page); _ = view.render(); _ = view.render()
        #expect(icon.minY - card.minY == 16 && card.height >= 72, "\(icon) \(card)")
    }
    /// As on a page above an app's own tab bar: the page ends before the safe area does.
    @Test func aPageAboveSomethingElseDoesNotGoOnBelowIt() {
        let page = NavigationStack { Color.red.backgroundExtensionEffect() }
        #expect(strips(host(page).render()).contains { $0.maxY == 400 })
        let above = VStack(spacing: 0) { page; Color.blue.frame(height: 40).padding(.bottom, 5) }, drawn = strips(host(above).render())
        #expect(!drawn.contains { $0.maxY > 326 }, "\(drawn)")
    }
    @Test func aBarAtTheSideTakesRoomFromTheContentAndIsPartOfItsSafeArea() {
        var content = CGRect.zero, bar = CGRect.zero
        let page = Color.red.backgroundExtensionEffect().onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { content = $0 }
            .safeAreaInset(edge: .leading, spacing: 10) { Color.blue.frame(width: 60).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { bar = $0 } }
        let view = host(page), drawn = strips(view.render())
        _ = view.render()
        #expect(content == CGRect(x: 70, y: 50, width: 230, height: 320) && bar == CGRect(x: 0, y: 50, width: 60, height: 320), "\(content) \(bar)")
        #expect(drawn.contains(CGRect(x: 0, y: 0, width: 70, height: 400)) && drawn.contains(CGRect(x: 70, y: 0, width: 230, height: 50)), "\(drawn)")
    }
}
