@_spi(Host) import SwiftUI
import Testing

@MainActor struct HingeTests {
    @Test func saysOnceThatThereIsNoHinge() {
        final class Told { var contexts: [DeviceHingeContext] = [] }
        let told = Told()
        let host = ViewHost(size: CGSize(width: 100, height: 100), rootView: Text("a").onHingeChange { _, new in told.contexts.append(new) })
        host.render(); host.render()
        #expect(told.contexts == [DeviceHingeContext(hinge: nil)])
    }
    private let open = CGSize(width: 951, height: 669)
    @Test func tellsWhenTheHingeMoves() {
        final class Told { var contexts: [(DeviceHingeContext, DeviceHingeContext)] = [] }
        let told = Told()
        var environment = EnvironmentValues()
        environment.deviceFold = DeviceFold(angle: 180, screen: open)
        let host = ViewHost(size: open, environment: environment, rootView: Text("a").onHingeChange { told.contexts.append(($0, $1)) })
        host.render()
        host.updateEnvironment { $0.deviceFold?.angle = 120 }
        host.render()
        host.updateEnvironment { $0.deviceFold = DeviceFold(angle: 0, screen: CGSize(width: 466, height: 678)) }
        host.render()
        #expect(told.contexts.map { $0.1.hinge?.status } == [.fullyOpen, .partiallyOpen, .closed])
        #expect(told.contexts.map { $0.0.hinge?.angle.degrees.rounded() } == [180, 180, 120])
    }
    /// Where the fold and the signals are, in the coordinates of a view below a bar.
    @Test func findsTheFoldAndTheSignals() {
        final class Found { var division: [ReservedRegion] = [], flat: [ReservedRegion] = [], covered: [ReservedRegion] = [] }
        let found = Found()
        var environment = EnvironmentValues()
        environment.deviceFold = DeviceFold(angle: 120, screen: open)
        let host = ViewHost(size: open, environment: environment, rootView: GeometryReader { proxy in
            let _ = (found.division = proxy.reservedRegions(kind: .division), found.flat = proxy.reservedRegions(kind: .division, options: .includeInactive), found.covered = proxy.reservedRegions(kind: .occlusion))
            Color.clear
        }.padding(.top, 82))
        host.render()
        #expect(found.division.first?.frame == CGRect(x: 455.5, y: -82, width: 40, height: 669) && found.division.first?.isActive == true)
        #expect(found.division.first?.margins == EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20) && found.covered.count == 1)
        host.updateEnvironment { $0.deviceFold?.angle = 180 }
        host.render()
        #expect(found.division.isEmpty && found.flat.map(\.isActive) == [false])
        host.updateEnvironment { $0.deviceFold = DeviceFold(angle: 0, screen: CGSize(width: 466, height: 678)) }
        host.render()
        #expect(found.flat.isEmpty && found.covered.isEmpty)
    }
    private func arranged(_ style: some ArrangementViewStyle, angle: Double, edge: HorizontalEdge? = nil, ratio: CGFloat? = nil) -> [[Double]?] {
        var environment = EnvironmentValues()
        environment.deviceFold = DeviceFold(angle: angle, screen: open)
        let host = ViewHost(size: open, environment: environment, rootView: ArrangementView {
            Color.red.accessibilityElement().accessibilityLabel("first").splitArrangementLayoutRatio(ratio).overlayArrangementEdge(edge)
        } secondary: { Color.blue.accessibilityElement().accessibilityLabel("second") }.arrangementViewStyle(style))
        host.render()
        return ["first", "second"].map { host.element(label: $0)?.frame.map { Double($0) } }
    }
    @Test func arrangementsGoBesideTheFold() {
        let left = [0, 0, 455.5, 669], right = [495.5, 0, 455.5, 669]
        #expect(arranged(.split, angle: 120, ratio: 0.3) == [left, right])
        #expect(arranged(.split, angle: 180, ratio: 0.5) == [[0, 0, 475.5, 669], [475.5, 0, 475.5, 669]])
        #expect(arranged(.overlay, angle: 120) == [right, left])
        #expect(arranged(.overlay, angle: 120, edge: .leading) == [left, right])
        #expect(arranged(.overlay, angle: 180)[0] == [0, 0, 951, 669])
    }
    @Test func picturesAreMadeOnOtherThreads() async {
        // Not async, so that nothing hops to the main actor by itself
        nonisolated func make() { _ = Image(size: CGSize(width: 20, height: 16), label: Text("a photo")) { $0.fill(Path(CGRect(x: 0, y: 0, width: 20, height: 16)), with: .color(.red)) } }
        await Task.detached { make() }.value
    }
}
