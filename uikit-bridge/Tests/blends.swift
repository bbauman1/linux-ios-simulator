// Blend modes under an opacity or a shadow mix with the page, not with an empty layer.
import SwiftUI
import UIKit

struct Page: View {
    var body: some View {
        VStack(spacing: 0) {
            Color.yellow1.blendMode(.multiply).opacity(0.5).frame(height: 50)
            Color.yellow1.opacity(0.5).blendMode(.multiply).frame(height: 50)
            HStack(spacing: 0) { Color.yellow1; Color.yellow1 }.blendMode(.multiply).opacity(0.5).frame(height: 50)
            Rectangle().fill(Color.yellow1).blendMode(.multiply).shadow(color: .clear, radius: 1).opacity(0.5).frame(height: 50)
        }
        .frame(width: 100, height: 200).background(Color(red: 0, green: 1, blue: 1)).ignoresSafeArea()
    }
}
extension Color { static let yellow1 = Color(red: 1, green: 1, blue: 0) }
@main struct BlendTests {
    @MainActor static func main() {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 200)), page = UIHostingController(rootView: Page())
        page.safeAreaRegions = []
        window.rootViewController = page
        window.isHidden = false
        window.layoutIfNeeded()
        let image = UIGraphicsImageRenderer(size: window.bounds.size).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
        let g = image.cgImage!, data = [UInt8](g.dataProvider!.data! as Data), scale = g.width / 100
        // Yellow times cyan is green, and half of it over cyan leaves no red. Without the page there would be.
        for (i, name) in ["opacity outside", "opacity inside", "a group", "a shadow"].enumerated() {
            let at = (i * 50 + 25) * scale * g.bytesPerRow + 50 * scale * 4, seen = [2, 1, 0].map { Int(data[at + $0]) }  // blue comes first
            precondition(seen[0] < 4 && seen[1] > 250 && (124...132).contains(seen[2]), "\(name): \(seen)")
        }
        print("blends: ok")
    }
}
