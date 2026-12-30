import SwiftUI
import UIKit

// Apps draw a SwiftUI view into an image through a hosting view that is in no window
struct Badge: View { var body: some View { Color.red.frame(width: 40, height: 40).overlay { Color.blue.frame(width: 10, height: 10) } } }
@main struct Test {
    @MainActor static func pixel(_ i: UIImage, _ x: Int, _ y: Int) -> [UInt8] {
        let g = i.cgImage!, data = [UInt8](g.dataProvider!.data! as Data), at = Int(Double(y * g.height) / i.size.height) * g.bytesPerRow + Int(Double(x * g.width) / i.size.width) * 4
        return Array(data[at..<at + 4])
    }
    @MainActor static func main() {
        // default() and preferred() give the class that they are called on
        let format = UIGraphicsImageRendererFormat.default(); format.scale = 1
        let page = UIGraphicsPDFRendererFormat.preferred(); page.documentInfo = ["Title": "Badge"]
        guard UIGraphicsImageRenderer(size: CGSize(width: 7, height: 7), format: format).image(actions: { _ in }).cgImage!.width == 7 else { fatalError("The renderer ignores its format") }
        for way in ["hierarchy", "layer", "layer, measured", "layer, laid out"] {
            let view = UIHostingController(rootView: Badge()).view!
            view.backgroundColor = .clear
            view.bounds = CGRect(x: 0, y: 0, width: 40, height: 40)
            if way == "layer, measured" { view.bounds.size = view.intrinsicContentSize }
            if way == "layer, laid out" { view.layoutIfNeeded() }
            let image = UIGraphicsImageRenderer(size: view.bounds.size).image { c in
                if way == "hierarchy" { view.drawHierarchy(in: view.bounds, afterScreenUpdates: true) } else { view.layer.render(in: c.cgContext) }
            }
            let edge = pixel(image, 3, 3), middle = pixel(image, 20, 20)
            guard image.size == CGSize(width: 40, height: 40), edge[3] == 255, middle[3] == 255, edge[0] != middle[0], edge != middle else { print("\(way): \(image.size) \(edge) \(middle)"); exit(1) }
        }
        // A shadow with a positive offset falls down, both in a picture and in a view.
        func shadow(_ box: CGRect) { let c = UIGraphicsGetCurrentContext()!; c.setShadow(offset: CGSize(width: 0, height: 8), blur: 0, color: UIColor.black.cgColor); c.setFillColor(UIColor.white.cgColor); c.fill(box) }
        final class Drawn: UIView { var paint: (() -> Void)?; override func draw(_ rect: CGRect) { paint?() } }
        let box = CGRect(x: 10, y: 15, width: 20, height: 10), view = Drawn(frame: CGRect(x: 0, y: 0, width: 40, height: 40))
        view.backgroundColor = .clear; view.paint = { shadow(box) }
        for (way, image) in [("a picture", UIGraphicsImageRenderer(size: view.bounds.size).image { _ in shadow(box) }), ("a view", UIGraphicsImageRenderer(size: view.bounds.size).image { view.layer.render(in: $0.cgContext) })] {
            guard pixel(image, 20, 29)[3] == 255, pixel(image, 20, 11)[3] == 0 else { print("shadow in \(way): above \(pixel(image, 20, 11)), below \(pixel(image, 20, 29))"); exit(1) }
        }
        print("images: passed")
    }
}
