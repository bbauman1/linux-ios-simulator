// Shows system materials and rounded corners over measured backdrops, so that our renderer can be fitted to screenshots.
// Launch arguments:
//   -page tiles|edge|bars   -material ultraThin|thin|regular|thick|ultraThick|bar|chrome|none (none leaves the material out)
//   -page corners           (no material)
// Uses only public API. One file, iOS 18 or later. Meant for a 393 x 852 pt screen (iPhone 16).
import SwiftUI
import UIKit

@main struct MaterialProbeApp: App {
    var body: some Scene { WindowGroup { Probe().statusBarHidden().persistentSystemOverlays(.hidden) } }
}

struct Chrome: UIViewRepresentable {
    func makeUIView(context: Context) -> UIVisualEffectView { UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial)) }
    func updateUIView(_ view: UIVisualEffectView, context: Context) {}
}

final class CornerView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        // x, y, width, height, radius, continuous
        let boxes: [(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, Bool)] = [
            (10, 20, 180, 180, 30, true), (203, 20, 180, 180, 30, false),
            (10, 210, 100, 100, 10, true), (120, 210, 100, 100, 20, true), (230, 210, 100, 100, 30, true),
            (10, 320, 100, 100, 35, true), (120, 320, 100, 100, 40, true), (230, 320, 100, 100, 45, true),
            (10, 430, 100, 100, 10, false), (120, 430, 100, 100, 35, false), (230, 430, 100, 100, 50, false),
            (10, 540, 180, 50, 12, true), (203, 540, 180, 50, 20, true),
            (10, 600, 180, 50, 25, true), (203, 600, 180, 50, 25, false),
        ]
        for b in boxes {
            let v = UIView(frame: CGRect(x: b.0, y: b.1, width: b.2, height: b.3))
            v.backgroundColor = .black
            v.layer.cornerRadius = b.4
            v.layer.cornerCurve = b.5 ? .continuous : .circular
            addSubview(v)
        }
    }
    required init?(coder: NSCoder) { fatalError() }
}
struct Corners: UIViewRepresentable {
    func makeUIView(context: Context) -> CornerView { CornerView(frame: .zero) }
    func updateUIView(_ view: CornerView, context: Context) {}
}

struct Probe: View {
    let page = UserDefaults.standard.string(forKey: "page") ?? "tiles"
    let style = UserDefaults.standard.string(forKey: "material") ?? "regular"

    var body: some View {
        ZStack(alignment: .topLeading) {
            if page == "corners" {
                Corners()
                // The same shapes drawn by SwiftUI instead of a layer.
                RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.black).frame(width: 100, height: 100).offset(x: 10, y: 660)
                RoundedRectangle(cornerRadius: 30, style: .circular).fill(.black).frame(width: 100, height: 100).offset(x: 120, y: 660)
                Capsule(style: .continuous).fill(.black).frame(width: 150, height: 50).offset(x: 230, y: 660)
            } else {
                Canvas(opaque: true, rendersAsynchronously: false) { c, size in backdrop(&c, size) }
                switch page {
                case "tiles":
                    ForEach(0..<Self.colors.count, id: \.self) { i in
                        material(CGFloat(i % 6) * 65 + 13.5, CGFloat(i / 6) * 65 + 13.5, 40, 40)
                    }
                case "edge":
                    material(20, 20, 353, 300)
                    material(20, 340, 353, 44)
                    material(20, 404, 353, 20)
                    material(20, 444, 353, 380)
                default:
                    material(0, 0, 393, 96)
                    material(0, 769, 393, 83)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea()
    }

    @ViewBuilder func fill() -> some View {
        switch style {
        case "none": Color.clear
        case "ultraThin": Rectangle().fill(.ultraThinMaterial)
        case "thin": Rectangle().fill(.thinMaterial)
        case "thick": Rectangle().fill(.thickMaterial)
        case "ultraThick": Rectangle().fill(.ultraThickMaterial)
        case "bar": Rectangle().fill(.bar)
        case "chrome": Chrome()
        default: Rectangle().fill(.regularMaterial)
        }
    }
    func material(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> some View {
        fill().frame(width: w, height: h).offset(x: x, y: y)
    }

    // 78 flat colours: 18 greys, then 12 hues at 5 combinations of saturation and brightness.
    static let colors: [Color] = {
        var c = (0..<18).map { i in Color(.sRGB, white: Double(i * 15) / 255) }
        for (s, b) in [(1.0, 1.0), (1.0, 0.5), (0.5, 1.0), (0.5, 0.5), (0.2, 0.9)] {
            for h in 0..<12 {
                // sRGB from hue, so that the exact values are known.
                func f(_ n: Double) -> Double {
                    let k = (n + Double(h) * 0.5).truncatingRemainder(dividingBy: 6)
                    return b * (1 - s * max(0, min(k, 4 - k, 1)))
                }
                c.append(Color(.sRGB, red: f(5), green: f(3), blue: f(1)))
            }
        }
        return c
    }()

    func backdrop(_ c: inout GraphicsContext, _ size: CGSize) {
        func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
            c.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(color))
        }
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255) }
        if page == "tiles" {
            for (i, color) in Self.colors.enumerated() { rect(CGFloat(i % 6) * 65 + 1, CGFloat(i / 6) * 65 + 1, 65, 65, color) }
            return
        }
        // Black and white steps, a thin line, and saturated blocks, the same behind every piece.
        rect(0, 0, size.width, size.height, .white)
        rect(0, 0, 120, size.height, .black)
        rect(200, 0, 4, size.height, .black)
        for y in stride(from: CGFloat(0), to: size.height, by: 160) {
            rect(260, y, 133, 80, rgb(230, 40, 40))
            rect(260, y + 80, 133, 80, rgb(30, 90, 220))
        }
    }
}
