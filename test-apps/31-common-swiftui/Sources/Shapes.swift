import SwiftUI

/// A few pixels that are made here, to see how they are made larger.
private let dots: Image = {
    let size = 4
    var bytes: [UInt8] = []
    for y in 0..<size { for x in 0..<size { bytes += (x + y) % 2 == 0 ? [230, 60, 40, 255] : [40, 90, 220, 255] } }
    let provider = CGDataProvider(data: Data(bytes) as CFData)!
    let image = CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: size * 4,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                        provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
    return Image(decorative: image, scale: 1)
}()

/// An app's own shape that can be drawn smaller.
private struct Ticket: InsettableShape {
    var inset: CGFloat = 0
    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: inset, dy: inset)
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.midY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
    func inset(by amount: CGFloat) -> Ticket { Ticket(inset: inset + amount) }
}

struct ShapesPage: View {
    private let ring = AngularGradient(colors: [.red, .yellow, .green, .blue, .red], center: .center)
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Ellipse().fill(EllipticalGradient(colors: [.yellow, .red])).frame(width: 110, height: 60)
                Rectangle().fill(EllipticalGradient(colors: [.white, .blue], center: .topLeading, startRadiusFraction: 0.1, endRadiusFraction: 1)).frame(width: 110, height: 60)
                Ellipse().strokeBorder(.green, lineWidth: 8).frame(width: 110, height: 60)
            }
            HStack(spacing: 12) {
                Ticket().strokeBorder(.orange, lineWidth: 6).frame(width: 110, height: 60)
                Ticket().stroke(.orange, lineWidth: 6).frame(width: 110, height: 60)
                Ticket().inset(by: 10).fill(.orange).frame(width: 110, height: 60).border(.gray)
            }
            HStack(spacing: 12) {
                Circle().strokeBorder(ring, lineWidth: 12).frame(width: 70, height: 70)
                Circle().trim(from: 0.1, to: 0.7).stroke(ring, style: StrokeStyle(lineWidth: 10, lineCap: .round)).frame(width: 70, height: 70)
                Circle().strokeBorder(.purple, style: StrokeStyle(lineWidth: 5, dash: [8, 5], dashPhase: 3)).frame(width: 70, height: 70)
                UnevenRoundedRectangle(topLeadingRadius: 30, bottomTrailingRadius: 30).fill(.teal.gradient).frame(width: 70, height: 70)
            }
            HStack(spacing: 12) {
                dots.resizable().interpolation(.none).frame(width: 70, height: 70)
                dots.resizable().interpolation(.low).frame(width: 70, height: 70)
                dots.resizable().interpolation(.high).frame(width: 70, height: 70)
                dots.resizable().antialiased(true).rotationEffect(.degrees(20)).frame(width: 60, height: 60)
            }
            HStack(spacing: 12) {
                dots.resizable(resizingMode: .tile).frame(width: 70, height: 40)
                Rectangle().fill(.mint).frame(width: 70, height: 40).projectionEffect(ProjectionTransform(CGAffineTransform(a: 1, b: 0, c: 0.4, d: 1, tx: 0, ty: 0)))
                Text("Group").font(.title2.bold()).padding(8).background(.pink).blendMode(.multiply).drawingGroup()
                Text("Turned").rotation3DEffect(.degrees(45), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.8).font(.title2)
            }
            HStack(spacing: 12) {
                Path { p in p.addEllipse(in: CGRect(x: 0, y: 0, width: 60, height: 60)); p.addRect(CGRect(x: 15, y: 15, width: 30, height: 30)) }
                    .fill(.indigo, style: FillStyle(eoFill: true)).frame(width: 60, height: 60)
                ContainerRelativeShape().fill(.brown).frame(width: 60, height: 60).containerShape(RoundedRectangle(cornerRadius: 20))
                Capsule().fill(.linearGradient(colors: [.black, .white], startPoint: .leading, endPoint: .trailing)).frame(width: 100, height: 30)
                Rectangle().fill(.red).frame(width: 60, height: 60).mask(alignment: .top) { Circle().frame(width: 40) }
            }
        }
        .padding()
    }
}
