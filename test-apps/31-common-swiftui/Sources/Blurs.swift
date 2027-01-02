import SwiftUI

private struct Stripes: View {
    var body: some View {
        HStack(spacing: 0) { Color.red; Color.yellow; Color.blue; Color.green }.overlay(alignment: .bottom) { Color.black.frame(height: 20) }.frame(width: 80, height: 60)
    }
}

/// Blurs that are opaque or not, and the options of a canvas's filters.
struct BlursPage: View {
    private func cell(_ draw: @escaping (inout GraphicsContext, CGRect) -> Void) -> some View {
        Canvas { context, size in
            context.fill(Path(CGRect(x: 0, y: 0, width: size.width / 2, height: size.height)), with: .color(.yellow))
            draw(&context, CGRect(x: 15, y: 15, width: 40, height: 40))
        }
        .frame(width: 80, height: 80).border(.gray)
    }
    private func shadow(_ options: GraphicsContext.ShadowOptions, _ blend: GraphicsContext.BlendMode = .normal) -> some View {
        cell { context, rect in
            context.addFilter(.shadow(color: .blue, radius: 5, x: 8, y: 8, blendMode: blend, options: options))
            context.fill(Path(ellipseIn: rect), with: .color(.red))
        }
    }
    private func dots(_ min: Double, _ max: Double) -> some View {
        cell { context, rect in
            context.addFilter(.alphaThreshold(min: min, max: max, color: .purple))
            context.addFilter(.blur(radius: 8))
            context.drawLayer { $0.fill(Path(ellipseIn: rect), with: .color(.black)) }
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 30) { Stripes().blur(radius: 8); Stripes().blur(radius: 8, opaque: true); Stripes().blur(radius: 8, opaque: true).clipped() }
            HStack(spacing: 30) {
                Circle().fill(.red).frame(width: 60, height: 60).blur(radius: 8, opaque: true)
                Circle().fill(.red).frame(width: 60, height: 60).drawingGroup(opaque: true)
                Stripes().blur(radius: 25, opaque: true).clipped()
                Stripes().blur(radius: 25).clipped()
            }
            HStack(spacing: 10) { shadow([]); shadow(.shadowOnly); shadow(.shadowAbove); shadow(.invertsAlpha) }
            HStack(spacing: 10) { shadow(.disablesGroup); shadow([], .multiply); shadow([.invertsAlpha, .shadowAbove]); shadow([.invertsAlpha, .shadowOnly]) }
            HStack(spacing: 10) { dots(0.5, 1); dots(0.2, 0.6); dots(0.4, 0.5); dots(0.8, 1) }
            HStack(spacing: 10) {
                cell { context, rect in
                    context.addFilter(.blur(radius: 6, options: .opaque)); context.fill(Path(rect), with: .color(.red))
                }
                cell { context, rect in
                    context.fill(Path(CGRect(x: 0, y: 0, width: 80, height: 80)), with: .tiledImage(Image(systemName: "star.fill"), sourceRect: CGRect(x: 0, y: 0, width: 0.5, height: 1)))
                }
                cell { context, rect in
                    context.stroke(Path(ellipseIn: rect), with: .radialGradient(Gradient(colors: [.red, .blue]), center: CGPoint(x: 35, y: 35), startRadius: 0, endRadius: 8, options: .mirror), lineWidth: 12)
                }
                cell { context, rect in
                    context.fill(Path(CGRect(x: 0, y: 0, width: 80, height: 80)), with: .linearGradient(Gradient(colors: [.red, .blue]), startPoint: .zero, endPoint: CGPoint(x: 20, y: 0), options: .repeat))
                }
            }
        }
        .padding()
    }
}

/// Plays another animation and notes its values.
private struct Noted: CustomAnimation {
    final class Values: @unchecked Sendable { var lines: [(TimeInterval, Double)] = [] }
    let name: String, base: Animation, values: Values
    static func == (a: Self, b: Self) -> Bool { a.name == b.name }
    func hash(into hasher: inout Hasher) { hasher.combine(name) }
    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
        let now = base.animate(value: value, time: time, context: &context)
        values.lines.append((time, now.map { ($0.magnitudeSquared / max(value.magnitudeSquared, 1e-9)).squareRoot() } ?? -1))
        return now
    }
}

/// What springs that start with a speed do, as numbers: time and part of the way.
struct SpringsPage: View {
    @State private var ways = [CGFloat](repeating: 0, count: 5)
    @State private var shown: [String] = []
    private static let all: [(String, Animation)] = [
        ("still", .interpolatingSpring(stiffness: 170, damping: 15)),
        ("five", .interpolatingSpring(stiffness: 170, damping: 15, initialVelocity: 5)),
        ("heavy", .interpolatingSpring(mass: 2, stiffness: 100, damping: 20, initialVelocity: 10)),
        ("bounce", .interpolatingSpring(duration: 0.5, bounce: 0.2, initialVelocity: 3)),
        ("blend", .spring(response: 0.5, dampingFraction: 0.8, blendDuration: 0.3)),
    ]
    private static let notes = all.map { _ in Noted.Values() }
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Button("Start") { for i in 0..<5 { withAnimation(Animation(Noted(name: Self.all[i].0, base: Self.all[i].1, values: Self.notes[i]))) { ways[i] = 200 } } }
                Button("Show") {
                    shown = Self.all.indices.map { i in
                        let lines = Self.notes[i].lines
                        let picked = lines.enumerated().filter { $0.offset < 40 && $0.offset % 2 == 0 }.map(\.element) + lines.suffix(1)
                        return "\(Self.all[i].0) \(lines.count): " + picked.map { String(format: "%.3f %.3f", $0.0, $0.1) }.joined(separator: ", ")
                    }
                }
            }
            ForEach(0..<5) { Rectangle().fill(.blue).frame(width: 20, height: 12).offset(x: ways[$0]) }
            ForEach(shown, id: \.self) { Text($0).font(.system(size: 8)) }
        }
        .padding()
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
