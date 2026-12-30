import SwiftUI

// Text and icons painted with gradients and shaders, and what Canvas can draw. One cell each.
@main struct CanvasProbeApp: App { var body: some Scene { WindowGroup { Probe() } } }

let rainbow = LinearGradient(colors: [.red, .yellow, .blue], startPoint: .leading, endPoint: .trailing)
let ramp = Gradient(colors: [.red, .yellow, .blue])

struct Cell<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { content.frame(width: 90, height: 60).border(.gray.opacity(0.4), width: 1) }
}
struct Draw: View {
    var renderer: (inout GraphicsContext, CGSize) -> Void
    init(_ renderer: @escaping (inout GraphicsContext, CGSize) -> Void) { self.renderer = renderer }
    var body: some View { Cell { Canvas(renderer: renderer) } }
}
let box = Path(CGRect(x: 15, y: 10, width: 60, height: 40)), disc = Path(ellipseIn: CGRect(x: 25, y: 10, width: 40, height: 40))

struct Probe: View {
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(90), spacing: 4), count: 4), spacing: 4) {
            Group {
                Cell { Text("Gradient").foregroundStyle(rainbow) }
                Cell { Text("two lines of colored text").bold().foregroundStyle(LinearGradient(colors: [.purple, .orange], startPoint: .top, endPoint: .bottom)) }
                Cell { Text("Hi 🎉 there").foregroundStyle(rainbow) }
                Cell { (Text("Red ").foregroundStyle(.red) + Text("mix").foregroundStyle(rainbow) + Text(" end")).underline() }
                Cell { Image(systemName: "heart.fill").font(.largeTitle).foregroundStyle(rainbow) }
                Cell { Label("Label", systemImage: "star.fill").foregroundStyle(rainbow) }
                Cell { Text("Shader").font(.title3.bold()).foregroundStyle(ShaderLibrary.stripes(.float(8))) }
                Cell { Text("Radial").font(.title2.bold()).foregroundStyle(RadialGradient(colors: [.red, .blue], center: .center, startRadius: 0, endRadius: 40)).opacity(0.5) }
            }
            Group {
                Draw { c, _ in c.fill(box, with: .linearGradient(ramp, startPoint: CGPoint(x: 15, y: 0), endPoint: CGPoint(x: 75, y: 0))) }
                Draw { c, _ in c.fill(box, with: .linearGradient(ramp, startPoint: CGPoint(x: 30, y: 0), endPoint: CGPoint(x: 45, y: 0), options: .repeat)) }
                Draw { c, _ in c.fill(box, with: .linearGradient(ramp, startPoint: CGPoint(x: 30, y: 0), endPoint: CGPoint(x: 45, y: 0), options: .mirror)) }
                Draw { c, _ in c.fill(box, with: .radialGradient(ramp, center: CGPoint(x: 45, y: 30), startRadius: 5, endRadius: 30)) }
                Draw { c, _ in c.fill(box, with: .conicGradient(ramp, center: CGPoint(x: 45, y: 30), angle: .degrees(45))) }
                Draw { c, _ in c.fill(disc, with: .shader(ShaderLibrary.stripes(.float(10)))) }
                Draw { c, _ in c.stroke(disc, with: .linearGradient(ramp, startPoint: CGPoint(x: 25, y: 0), endPoint: CGPoint(x: 65, y: 0)), lineWidth: 6) }
                Draw { c, _ in c.rotate(by: .degrees(20)); c.scaleBy(x: 1, y: 0.6); c.stroke(box, with: .color(.blue), lineWidth: 6) }
            }
            Group {
                Draw { c, _ in c.draw(Text("Center"), at: CGPoint(x: 45, y: 30)) }
                Draw { c, _ in c.draw(Text("Corner").bold(), at: CGPoint(x: 5, y: 5), anchor: .topLeading) }
                Draw { c, _ in c.translateBy(x: 45, y: 30); c.rotate(by: .degrees(-30)); c.scaleBy(x: 1.3, y: 1.3); c.draw(Text("Turned"), at: .zero) }
                Draw { c, _ in var t = c.resolve(Text("Shaded").font(.title3.bold())); t.shading = .linearGradient(ramp, startPoint: .zero, endPoint: CGPoint(x: 70, y: 0)); c.draw(t, at: CGPoint(x: 45, y: 30)) }
                Draw { c, _ in c.draw(Text("Wraps inside of the given space"), in: CGRect(x: 10, y: 5, width: 70, height: 50)) }
                Draw { c, _ in c.draw(Image(systemName: "bolt.fill"), at: CGPoint(x: 25, y: 30)); c.draw(Image(systemName: "bolt.fill"), in: CGRect(x: 45, y: 10, width: 30, height: 40)) }
                Draw { c, _ in var i = c.resolve(Image(systemName: "moon.fill")); i.shading = .color(.purple); c.draw(i, in: CGRect(x: 30, y: 15, width: 30, height: 30)) }
                Cell { Canvas { c, _ in for n in 0..<3 { if let s = c.resolveSymbol(id: n) { c.draw(s, at: CGPoint(x: 18 + 27 * n, y: 30)) } } } symbols: { ForEach(0..<3) { Text("\($0)").padding(6).background(.orange, in: Circle()).tag($0) } } }
            }
            Group {
                Draw { c, _ in c.clip(to: disc); c.fill(box, with: .color(.green)) }
                Draw { c, _ in c.clip(to: disc); c.clip(to: Path(CGRect(x: 0, y: 0, width: 45, height: 60))); c.fill(box, with: .color(.green)) }
                Draw { c, _ in c.clip(to: disc, options: .inverse); c.fill(box, with: .color(.green)) }
                Draw { c, _ in c.clipToLayer { $0.draw(Text("MASK").font(.title2.bold()), at: CGPoint(x: 45, y: 30)) }; c.fill(box, with: .color(.pink)) }
                Draw { c, _ in c.addFilter(.shadow(color: .black, radius: 4, x: 3, y: 3)); c.fill(disc, with: .color(.yellow)) }
                Draw { c, _ in c.addFilter(.blur(radius: 4)); c.fill(disc, with: .color(.blue)) }
                Draw { c, _ in c.addFilter(.alphaThreshold(min: 0.5, color: .teal)); c.addFilter(.blur(radius: 5)); c.drawLayer { $0.fill(Path(ellipseIn: CGRect(x: 15, y: 15, width: 30, height: 30)), with: .color(.black)); $0.fill(Path(ellipseIn: CGRect(x: 44, y: 15, width: 30, height: 30)), with: .color(.black)) } }
                Draw { c, _ in c.addFilter(.hueRotation(.degrees(90))); c.fill(box, with: .color(.red)) }
            }
            Group {
                Draw { c, _ in c.addFilter(.colorInvert()); c.fill(box, with: .color(.red)) }
                Draw { c, _ in c.addFilter(.grayscale(1)); c.fill(box, with: .linearGradient(ramp, startPoint: CGPoint(x: 15, y: 0), endPoint: CGPoint(x: 75, y: 0))) }
                Draw { c, _ in c.addFilter(.colorMultiply(.yellow)); c.fill(box, with: .color(.teal)) }
                Draw { c, _ in c.addFilter(.distortionShader(ShaderLibrary.wave(.float(3)), maxSampleOffset: CGSize(width: 0, height: 3))); c.fill(box, with: .color(.indigo)) }
                Draw { c, _ in c.addFilter(.colorShader(ShaderLibrary.bands(.float(12)))); c.fill(box, with: .color(.indigo)) }
                Draw { c, _ in c.fill(box, with: .color(.yellow)); c.blendMode = .multiply; c.fill(disc, with: .color(.cyan)) }
                Draw { c, _ in c.opacity = 0.5; c.drawLayer { $0.fill(box, with: .color(.red)); $0.fill(disc, with: .color(.blue)) } }
                Draw { c, _ in c.fill(box, with: .color(.red)); c.blendMode = .destinationOut; c.fill(disc, with: .color(.black)) }
            }
        }
    }
}
