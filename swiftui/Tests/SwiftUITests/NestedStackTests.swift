import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct NestedStackTests {
    private func all(_ view: some View) -> [(top: CGFloat, node: RenderNode)] {
        func flat(_ node: RenderNode, _ y: CGFloat) -> [(CGFloat, RenderNode)] { [(y + node.frame.minY, node)] + node.children.flatMap { flat($0, y + node.frame.minY) } }
        return flat(ViewHost(size: CGSize(width: 400, height: 800), safeAreaInsets: EdgeInsets(top: 60, leading: 0, bottom: 30, trailing: 0), rootView: view).render(), 0)
    }
    /// The background of a stack in the lower part of a screen stays there.
    @Test func aStackBelowOtherViewsPaintsOnlyItsOwnPart() {
        let gray = Color.groupedBackground.resolve(in: EnvironmentValues())
        func grays(_ view: some View) -> [CGFloat] { all(view).compactMap { if case .shape(_, .color(let color), _) = $0.node.content, color == gray { $0.top } else { nil } } }
        #expect(grays(VStack(spacing: 0) { Color.red.frame(height: 300); NavigationStack { Form { Text("a") } } }) == [360])
        #expect(grays(NavigationStack { Form { Text("a") } }) == [0])
    }
    /// The keys are dark where the app is, also if the system is not.
    @Test func keysTakeTheLookOfTheirField() {
        func isDark(_ view: some View) -> Bool? {
            let host = ViewHost(size: CGSize(width: 400, height: 800), rootView: view)
            host.showsKeyboard = false
            _ = host.render()
            host.tap(at: CGPoint(x: 200, y: 400))
            _ = host.render()
            return host.wantedKeyboard?.isDark
        }
        let field = TextField("a", text: .constant(""))
        #expect(isDark(field) == false && isDark(field.preferredColorScheme(.dark)) == true)
    }
}
