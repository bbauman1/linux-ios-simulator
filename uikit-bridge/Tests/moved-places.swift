// SwiftUI scales and turns the UIKit views inside too, and decides whether touches reach them.
import SwiftUI
import UIKit

struct Box: UIViewRepresentable {
    let color: UIColor, name: String
    func makeUIView(context: Context) -> UIView { let view = UIView(); view.backgroundColor = color; view.accessibilityIdentifier = name; return view }
    func updateUIView(_ view: UIView, context: Context) {}
}
struct Page: View {
    var body: some View {
        VStack(spacing: 0) {
            Box(color: .red, name: "half").frame(width: 100, height: 100).scaleEffect(0.5)
            // Twice as large inside, and cut off by what is around it
            Box(color: .red, name: "corner").frame(width: 100, height: 100).scaleEffect(2, anchor: .topLeading).frame(width: 100, height: 100).clipped()
            Box(color: .red, name: "turned").frame(width: 100, height: 20).rotationEffect(.degrees(90)).frame(width: 100, height: 100)
            ZStack {
                Box(color: .red, name: "below").frame(width: 100, height: 100)
                Box(color: .clear, name: "above").frame(width: 100, height: 100).allowsHitTesting(false)
            }
            // One inside the other
            Box(color: .red, name: "twice").frame(width: 400, height: 400).scaleEffect(0.5).frame(width: 200, height: 200).scaleEffect(0.5).frame(width: 100, height: 100)
        }
        .frame(width: 100, height: 500).background(Color.white).ignoresSafeArea()
    }
}
@main struct MovedPlaces {
    @MainActor static func main() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 500)), page = UIHostingController(rootView: Page())
        page.safeAreaRegions = []
        window.rootViewController = page
        window.isHidden = false
        window.layoutIfNeeded()
        let image = UIGraphicsImageRenderer(size: window.bounds.size).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        let g = image.cgImage!, data = [UInt8](g.dataProvider!.data! as Data), scale = g.width / 100
        func isRed(_ x: Int, _ y: Int) -> Bool { data[y * scale * g.bytesPerRow + x * scale * 4 + 1] < 20 }
        func hit(_ x: CGFloat, _ y: CGFloat) -> String? { window.hitTest(CGPoint(x: x, y: y), with: nil)?.accessibilityIdentifier }
        precondition(isRed(50, 50) && isRed(28, 28) && !isRed(20, 50) && !isRed(50, 80), "half as large")
        precondition(hit(28, 28) == "half" && hit(20, 50) != "half", "touches where it shows: \(hit(28, 28) ?? "-")")
        precondition(isRed(97, 197) && isRed(3, 103), "twice as large, up to the edge")
        precondition(isRed(50, 205) && isRed(50, 295) && !isRed(20, 250) && hit(50, 205) == "turned", "turned")
        precondition(hit(50, 350) == "below", "touches go through: \(hit(50, 350) ?? "-")")
        precondition(isRed(3, 403) && isRed(97, 497) && hit(97, 497) == "twice", "one inside the other")
        print("moved places: ok")
    }
}
