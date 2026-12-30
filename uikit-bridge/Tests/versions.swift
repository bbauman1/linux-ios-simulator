import SwiftUI
import UIKit

// A view of another type for each version of iOS. simbuild adds the second question to each check, so that the answer follows SIM_IOS.
enum _SimIOS { nonisolated(unsafe) static var now = 18; static func runs(_ major: Int, _ minor: Int) -> Bool { now >= major } }
extension View {
    func either() -> some View {
        if #available(iOS 26, *), _SimIOS.runs(26, 0) { return frame(width: 30, height: 10) } else { return background(Color.red.frame(width: 1)).frame(width: 20, height: 10) }
    }
    func early() -> some View {
        let wide = frame(width: 50, height: 10)
        if #available(iOS 26, *), _SimIOS.runs(26, 0) { return wide }
        return [40].map { width in return width }.first.map { padding(0).frame(width: CGFloat($0), height: 10) }
    }
    var guarded: some View {
        guard #available(iOS 26, *), _SimIOS.runs(26, 0) else { return AnyView(self).frame(width: 60, height: 10).padding(1) }
        return frame(width: 70, height: 10)
    }
}
extension View {
    @ViewBuilder func built() -> some View { if #available(iOS 26, *) { self } else { padding() } }
}

@main struct Main {
    @MainActor static func main() {
        var failures = 0
        func check(_ got: CGSize, _ want: CGFloat, _ what: String) { if got.width != want { failures += 1; print("FAILED: \(what): \(got)") } }
        func size(_ v: some View) -> CGSize { UIHostingController(rootView: v).sizeThatFits(in: CGSize(width: 300, height: 300)) }
        for (version, widths) in [(18, [20.0, 40, 62]), (26, [30, 50, 70])] {
            _SimIOS.now = version
            check(size(Color.blue.either()), widths[0], "if and else on \(version)"); check(size(Color.blue.early()), widths[1], "an early return on \(version)")
            check(size(Color.blue.guarded), widths[2], "guard on \(version)")
        }
        // The devices here have no hinge, so an interaction keeps quiet.
        let view = UIView(), hinge = UIHingeInteraction { _, _ in failures += 1; print("FAILED: a hinge") }
        view.addInteraction(hinge)
        if !hinge.isEnabled || hinge.view !== view || !view.interactions.contains(where: { $0 is UIHingeInteraction }) || UIHinge.Status.fullyOpen == .closed { failures += 1; print("FAILED: the hinge interaction") }
        print(failures == 0 ? "versions: all passed" : "versions: \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}
