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
    @Test func picturesAreMadeOnOtherThreads() async {
        await Task.detached {
            _ = Image(size: CGSize(width: 20, height: 16), label: Text("a photo")) { $0.fill(Path(CGRect(x: 0, y: 0, width: 20, height: 16)), with: .color(.red)) }
        }.value
    }
}
