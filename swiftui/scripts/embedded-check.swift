// Draws a SwiftUI view into the middle of a picture that this program owns, and taps it. Run by hand after changes to
// EmbeddedHost: see scripts/embedded-check.sh.
import Foundation
import SimRender
@_spi(Host) import SimRenderHost
@_spi(Host) import SwiftUI

struct Counter: View {
    @State private var count = 0
    var body: some View { Button("Taps: \(count)") { withAnimation { count += 1 } }.buttonStyle(.borderedProminent).padding(8) }
}
@main struct Check {
    @MainActor static func main() {
        let embedded = EmbeddedHost(size: CGSize(width: 200, height: 80), scale: 2, isDark: false, rootView: Counter())
        let ideal = embedded.host.sizeThatFits()
        precondition(ideal.width > 80 && ideal.width < 200 && ideal.height > 40, "ideal size \(ideal)")
        embedded.host.size = ideal
        let context = sr_context_create_bitmap(600, 400, 2)!
        embedded.draw(in: context, at: CGPoint(x: 100, y: 60), time: 0)
        embedded.host.touchBegan(at: CGPoint(x: ideal.width / 2, y: ideal.height / 2), time: 0.1)
        embedded.host.touchEnded(at: CGPoint(x: ideal.width / 2, y: ideal.height / 2), time: 0.2)
        precondition(embedded.host.needsUpdate, "a tap asks for an update")
        embedded.draw(in: context, at: CGPoint(x: 100, y: 120), time: 0.3)
        precondition(embedded.isAnimating, "the change is animated")
        embedded.draw(in: context, at: CGPoint(x: 100, y: 120), time: 5)
        precondition(!embedded.isAnimating && embedded.host.element(label: "Taps: 1") != nil)
        let image = sr_context_copy_image(context)!, path = CommandLine.arguments[1]
        var png = Data()
        withUnsafeMutablePointer(to: &png) { _ = sr_image_encode(image, -1, { $0!.assumingMemoryBound(to: Data.self).pointee.append($1!.assumingMemoryBound(to: UInt8.self), count: $2) }, $0) }
        FileManager.default.createFile(atPath: path, contents: png)
        print("embedded views work, ideal size \(ideal)")
    }
}
