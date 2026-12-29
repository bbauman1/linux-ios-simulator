// Shows system glass over measured backdrops, so that our renderer can be fitted to screenshots.
// Launch arguments: -page ramp|edge|lines|tiles|scene|merge   -glass regular|clear|tint|none (none leaves the glass out)
// Uses only public API. One file, SwiftUI, iOS 26 or later.
import SwiftUI

@main struct GlassProbeApp: App {
    var body: some Scene { WindowGroup { Probe().statusBarHidden().persistentSystemOverlays(.hidden) } }
}

struct Probe: View {
    let page = UserDefaults.standard.string(forKey: "page") ?? "ramp"
    let style = UserDefaults.standard.string(forKey: "glass") ?? "regular"
    var glass: Glass {
        switch style {
        case "clear": .clear
        case "tint": .regular.tint(.blue)
        default: .regular
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas(opaque: true, rendersAsynchronously: false) { c, size in backdrop(&c, size) }
            if style != "none" {
                switch page {
                case "tiles": tiles
                case "merge": merge
                default: shapes
                }
            }
        }
        .ignoresSafeArea()
    }

    func piece(_ s: some Shape, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> some View {
        Color.clear.frame(width: w, height: h).glassEffect(glass, in: s).offset(x: x, y: y)
    }

    // Each piece is alone, not in a container, and at whole points.
    @ViewBuilder var shapes: some View {
        piece(.capsule, 41, 70, 320, 62)
        piece(.circle, 41, 170, 44, 44)
        piece(.circle, 121, 160, 62, 62)
        piece(.capsule, 221, 170, 120, 44)
        piece(.rect(cornerRadius: 34, style: .continuous), 101, 260, 200, 160)
        piece(.rect(cornerRadius: 40, style: .continuous), 31, 460, 340, 300)
    }

    // Uniform colours, each with its own glass, for the tone curve.
    static let tileColors: [Color] = {
        func g(_ v: Double) -> Color { Color(.sRGB, red: v / 255, green: v / 255, blue: v / 255) }
        func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255) }
        return [g(0), g(32), g(64), g(96), g(128), g(160), g(192), g(224), g(255),
                rgb(255, 0, 0), rgb(0, 255, 0), rgb(0, 0, 255), rgb(192, 64, 64), rgb(64, 192, 64), rgb(64, 64, 192),
                rgb(255, 255, 0), rgb(0, 255, 255), rgb(255, 0, 255)]
    }()
    @ViewBuilder var tiles: some View {
        ForEach(0..<18, id: \.self) { i in
            piece(.capsule, CGFloat(i % 3) * 134 + 27, CGFloat(i / 3) * 145 + 42, 80, 60)
        }
    }

    // Pairs of circles at growing distances, in one container.
    @ViewBuilder var merge: some View {
        ForEach(0..<6, id: \.self) { i in
            let gap = CGFloat([0, 4, 8, 16, 24, 40][i])
            GlassEffectContainer(spacing: 30) {
                ZStack(alignment: .topLeading) {
                    piece(.circle, 100, 0, 80, 80)
                    piece(.circle, 180 + gap, 0, 80, 80)
                }
                .frame(width: 402, height: 80, alignment: .topLeading)
            }
            .offset(x: 0, y: 60 + CGFloat(i) * 130)
        }
    }

    func backdrop(_ c: inout GraphicsContext, _ size: CGSize) {
        let px: CGFloat = 1 / 3
        func fill(_ r: CGRect, _ color: Color) { c.fill(Path(r), with: .color(color), style: FillStyle(antialiased: false)) }
        func tri(_ v: CGFloat) -> CGFloat {  // 0...1...0 every 102 points: 5 levels per point
            let t = v.truncatingRemainder(dividingBy: 102)
            return t < 51 ? t / 51 : (102 - t) / 51
        }
        switch page {
        case "ramp":
            // Red encodes x and green encodes y, so a pixel's colour says where glass fetched it from.
            for iy in 0..<Int(size.height * 3) {
                let g = tri((CGFloat(iy) + 0.5) * px)
                let stops = (0...8).map { k in
                    Gradient.Stop(color: Color(.sRGB, red: k % 2 == 0 ? 0 : 1, green: g, blue: 0.5), location: CGFloat(k) / 8)
                }
                c.fill(Path(CGRect(x: 0, y: CGFloat(iy) * px, width: 408, height: px)),
                       with: .linearGradient(Gradient(stops: stops), startPoint: .zero, endPoint: CGPoint(x: 408, y: 0)),
                       style: FillStyle(antialiased: false))
            }
        case "edge":
            fill(CGRect(origin: .zero, size: size), .white)
            fill(CGRect(x: 201, y: 0, width: 201, height: size.height), .black)
        case "lines", "merge":
            fill(CGRect(origin: .zero, size: size), Color(.sRGB, white: 0.5))
            for x in stride(from: CGFloat(1), to: size.width, by: 20) { fill(CGRect(x: x, y: 0, width: 1, height: size.height), .white) }
            for y in stride(from: CGFloat(1), to: size.height, by: 20) { fill(CGRect(x: 0, y: y, width: size.width, height: 1), .black) }
        case "tiles":
            fill(CGRect(origin: .zero, size: size), .gray)
            for i in 0..<18 {
                fill(CGRect(x: CGFloat(i % 3) * 134, y: CGFloat(i / 3) * 145, width: 134, height: 145), Self.tileColors[i])
            }
        default:
            // A busy, colourful scene made only of rectangles and circles, easy to redraw exactly.
            let colors: [Color] = [.init(.sRGB, red: 0.95, green: 0.35, blue: 0.2), .init(.sRGB, red: 0.98, green: 0.8, blue: 0.2),
                                   .init(.sRGB, red: 0.2, green: 0.7, blue: 0.4), .init(.sRGB, red: 0.15, green: 0.45, blue: 0.9),
                                   .init(.sRGB, red: 0.6, green: 0.3, blue: 0.8)]
            fill(CGRect(origin: .zero, size: size), .white)
            for row in 0..<22 {
                for col in 0..<10 {
                    let r = CGRect(x: CGFloat(col) * 41 - 4, y: CGFloat(row) * 41 - 4, width: 36, height: 36)
                    let color = colors[(row * 3 + col * 2) % 5]
                    if (row + col) % 2 == 0 { c.fill(Path(ellipseIn: r), with: .color(color)) } else { fill(r, color) }
                }
            }
        }
    }
}
