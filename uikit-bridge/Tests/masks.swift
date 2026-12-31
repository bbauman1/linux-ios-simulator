// Masks of SwiftUI around a UIKit view: they fade the view out where they are clear.
import SwiftUI
import UIKit

struct Red: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { let view = UIView(); view.backgroundColor = .red; return view }
    func updateUIView(_ view: UIView, context: Context) {}
}
/// Hides itself, as apps do with a volume slider
struct Hidden: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { let view = UIView(); view.backgroundColor = .red; view.alpha = 0; return view }
    func updateUIView(_ view: UIView, context: Context) {}
}
struct Page: View {
    var body: some View {
        VStack(spacing: 0) {
            Red().frame(width: 100, height: 100).mask { LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom) }
            Red().frame(width: 100, height: 100).mask { Color.black.frame(width: 50) }.mask { Color.black.frame(height: 50) }
            Red().frame(width: 100, height: 100)
            Hidden().frame(width: 100, height: 100)
            Red().frame(width: 100, height: 100).opacity(0.5)
        }
        .frame(width: 100, height: 500).background(Color.white).ignoresSafeArea()
    }
}
@main struct MaskTests {
    @MainActor static func main() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 500)), page = UIHostingController(rootView: Page())
        page.safeAreaRegions = []
        window.rootViewController = page
        window.isHidden = false
        window.layoutIfNeeded()
        let image = UIGraphicsImageRenderer(size: window.bounds.size).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        let g = image.cgImage!, data = [UInt8](g.dataProvider!.data! as Data), scale = g.width / 100
        /// How much green there is: none in the red view, all in the white behind it.
        func green(_ x: Int, _ y: Int) -> Int { Int(data[y * scale * g.bytesPerRow + x * scale * 4 + 1]) }
        let seen = [green(50, 3), green(50, 50), green(50, 97), green(50, 150), green(10, 150), green(50, 110), green(50, 250)]
        precondition(seen[0] > 235 && (100...155).contains(seen[1]) && seen[2] < 20, "a gradient fades the view: \(seen)")
        precondition(seen[3] == 0 && seen[4] == 255 && seen[5] == 255, "two masks cut the view: \(seen)")
        precondition(seen[6] == 0, "the view without a mask shows: \(seen)")
        precondition(green(50, 350) == 255 && (120...135).contains(green(50, 450)), "the view's own alpha counts: \(green(50, 350)) \(green(50, 450))")
        print("masks: ok")
    }
}
