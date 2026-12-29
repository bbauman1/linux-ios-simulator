import SwiftUI

@main
struct CanvasApp: App {
    /// The page comes from the launch argument `-page <name>`, so every page is one launch away.
    private let page = UserDefaults.standard.string(forKey: "page") ?? "shapes"

    var body: some Scene {
        WindowGroup {
            CanvasPage(name: page)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .background(.white)
                .foregroundStyle(.black)
                .ignoresSafeArea()
        }
    }
}

struct CanvasPage: View {
    let name: String

    var body: some View {
        switch name {
        case "paths": PathsPage()
        case "gradients": GradientsPage()
        case "transforms": TransformsPage()
        case "images": ImagesPage()
        case "text": TextPage()
        default: ShapesPage()
        }
    }
}

enum Palette {
    static let blue = Color(red: 0.24, green: 0.39, blue: 0.87)
    static let red = Color(red: 0.90, green: 0.28, blue: 0.30)
    static let green = Color(red: 0.19, green: 0.64, blue: 0.42)
    static let yellow = Color(red: 1.00, green: 0.70, blue: 0.14)
}

/// A 100 x 100 cell at a fixed place on a three-column grid, matching CanvasUIKit.
struct Cell<Content: View>: View {
    let index: Int
    @ViewBuilder let content: Content

    init(_ index: Int, @ViewBuilder content: () -> Content) {
        self.index = index
        self.content = content()
    }

    var body: some View {
        content
            .frame(width: 100, height: 100)
            .accessibilityElement()
            .accessibilityLabel("Cell \(index)")
            .accessibilityIdentifier("cell\(index)")
            .offset(x: CGFloat(20 + (index % 3) * 120), y: CGFloat(90 + (index / 3) * 120))
    }
}

struct ShapesPage: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Cell(0) { Rectangle().fill(Palette.blue) }
            Cell(1) { RoundedRectangle(cornerRadius: 20, style: .circular).fill(Palette.blue) }
            Cell(2) { RoundedRectangle(cornerRadius: 30, style: .continuous).fill(Palette.blue) }
            Cell(3) { Circle().fill(Palette.blue) }
            Cell(4) { Rectangle().strokeBorder(Palette.red, lineWidth: 4) }
            Cell(5) {
                RoundedRectangle(cornerRadius: 20, style: .circular)
                    .fill(Palette.yellow)
                    .strokeBorder(.black, lineWidth: 1)
            }
            Cell(6) { Rectangle().fill(.white).shadow(color: .black.opacity(0.3), radius: 8, x: 0, y: 4) }
            Cell(7) { Rectangle().fill(Palette.green).opacity(0.5) }
            Cell(8) { Rectangle().fill(Palette.green.opacity(0.5)) }
            Cell(9) { UnevenRoundedRectangle(topLeadingRadius: 30, bottomTrailingRadius: 30, style: .circular).fill(Palette.red) }
            Cell(10) {
                Palette.yellow
                    .overlay(alignment: .topLeading) { Palette.blue.frame(width: 100, height: 100).offset(x: 50, y: 50) }
                    .clipShape(RoundedRectangle(cornerRadius: 30, style: .circular))
            }
            Cell(11) {
                Palette.yellow
                    .overlay(alignment: .topLeading) { Palette.blue.frame(width: 50, height: 50).offset(x: 60, y: 60) }
            }
        }
    }
}

struct Star: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            for i in 0..<5 {
                let angle = CGFloat(i) * 4 * .pi / 5 - .pi / 2
                let point = CGPoint(x: 50 + 42 * cos(angle), y: 52 + 42 * sin(angle))
                i == 0 ? path.move(to: point) : path.addLine(to: point)
            }
            path.closeSubpath()
        }
    }
}

struct Zigzag: View {
    let join: CGLineJoin
    let cap: CGLineCap

    var body: some View {
        Path { $0.addLines([CGPoint(x: 18, y: 75), CGPoint(x: 40, y: 28), CGPoint(x: 60, y: 72), CGPoint(x: 82, y: 25)]) }
            .stroke(Palette.blue, style: StrokeStyle(lineWidth: 12, lineCap: cap, lineJoin: join))
    }
}

struct PathsPage: View {
    private let back = Color(white: 0.95)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Cell(0) { Star().fill(Palette.red).background(back) }
            Cell(1) { Star().fill(Palette.red, style: FillStyle(eoFill: true)).background(back) }
            Cell(2) { Star().stroke(Palette.red, lineWidth: 2).background(back) }
            Cell(3) { Zigzag(join: .miter, cap: .butt).background(back) }
            Cell(4) { Zigzag(join: .round, cap: .round).background(back) }
            Cell(5) { Zigzag(join: .bevel, cap: .square).background(back) }
            Cell(6) {
                Path(CGRect(x: 15, y: 15, width: 70, height: 70))
                    .stroke(Palette.green, style: StrokeStyle(lineWidth: 4, dash: [12, 6])).background(back)
            }
            Cell(7) {
                Path {
                    $0.move(to: CGPoint(x: 10, y: 80))
                    $0.addCurve(to: CGPoint(x: 90, y: 20), control1: CGPoint(x: 40, y: -20), control2: CGPoint(x: 60, y: 120))
                }
                .stroke(Palette.green, lineWidth: 5).background(back)
            }
            Cell(8) {
                Path {
                    $0.move(to: CGPoint(x: 50, y: 50))
                    $0.addArc(center: CGPoint(x: 50, y: 50), radius: 40, startAngle: .zero, endAngle: .degrees(270), clockwise: false)
                    $0.closeSubpath()
                }
                .fill(Palette.yellow).background(back)
            }
            // Immediate-mode drawing: one-pixel lines at 3x, on and off the pixel grid.
            Cell(9) {
                Canvas { context, _ in
                    for i in 0..<10 {
                        context.fill(Path(CGRect(x: 10, y: 8 + CGFloat(i) * (9 + 1.0 / 12), width: 80, height: 1.0 / 3)), with: .color(.black))
                    }
                }
                .background(back)
            }
            Cell(10) {
                HStack(spacing: 0) { Palette.blue; Palette.yellow }
                    .mask { Circle().frame(width: 70, height: 70) }
                    .background(back)
            }
            Cell(11) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Palette.blue)
                    .stroke(.black, lineWidth: 3)
                    .frame(width: 80, height: 50)
                    .frame(width: 100, height: 100)
                    .background(back)
            }
        }
    }
}

struct GradientsPage: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Cell(0) { LinearGradient(colors: [Palette.blue, Palette.red], startPoint: .top, endPoint: .bottom) }
            Cell(1) { LinearGradient(colors: [Palette.blue, Palette.red], startPoint: .topLeading, endPoint: .bottomTrailing) }
            Cell(2) {
                LinearGradient(stops: [.init(color: Palette.blue, location: 0), .init(color: Palette.yellow, location: 0.2), .init(color: Palette.red, location: 1)], startPoint: .top, endPoint: .bottom)
            }
            Cell(3) { RadialGradient(colors: [Palette.yellow, Palette.red], center: .center, startRadius: 0, endRadius: 50) }
            Cell(4) { AngularGradient(colors: [Palette.blue, Palette.red, Palette.blue], center: .center) }
            Cell(5) { LinearGradient(colors: [Palette.blue, Palette.blue.opacity(0)], startPoint: .top, endPoint: .bottom) }
        }
    }
}

struct TransformsPage: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            Cell(0) { Palette.blue.rotationEffect(.degrees(15)) }
            Cell(1) { Palette.blue.scaleEffect(x: 0.5, y: 0.8) }
            Cell(2) { Palette.blue.scaleEffect(0.6).rotationEffect(.degrees(45)).offset(x: 10, y: -10) }
            Cell(3) {
                Palette.green.overlay(alignment: .topLeading) {
                    Palette.yellow.frame(width: 70, height: 40).rotationEffect(.degrees(20), anchor: .topLeading).offset(x: 20, y: 10)
                }
            }
            Cell(4) {
                ZStack(alignment: .topLeading) {
                    Color.clear
                    Palette.red.frame(width: 50, height: 50).offset(x: 10, y: 10)
                    Palette.blue.frame(width: 50, height: 50).offset(x: 40, y: 40)
                }
                .compositingGroup()
                .opacity(0.5)
            }
            Cell(5) { Palette.red.rotation3DEffect(.degrees(45), axis: (x: 0, y: 1, z: 0), perspective: 1 / 3) }
        }
    }
}

struct ImagesPage: View {
    private let back = Color(white: 0.9)

    var body: some View {
        ZStack(alignment: .topLeading) {
            Cell(0) { Image("Pattern").resizable().background(back) }
            Cell(1) { Image("Pattern").resizable().scaledToFit().frame(width: 100, height: 100).background(back) }
            Cell(2) { Image("Pattern").resizable().scaledToFill().frame(width: 100, height: 100).clipped() }
            Cell(3) { Image("Pattern").frame(width: 100, height: 100).background(back) }
            Cell(4) { Image("Pattern").frame(width: 100, height: 100, alignment: .topLeading).background(back) }
            Cell(5) { Image("Pattern").frame(width: 100, height: 100, alignment: .bottomTrailing).background(back) }
            Cell(6) { Image("Pattern").resizable().scaledToFill().frame(width: 100, height: 100).clipShape(Circle()) }
            Cell(7) { Image("Pattern").renderingMode(.template).foregroundStyle(Palette.green).frame(width: 100, height: 100).background(back) }
            Cell(8) { Image("Pattern").resizable(capInsets: EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 8)) }
        }
    }
}

struct TextPage: View {
    private let long = "The quick brown fox jumps over the lazy dog, then turns around and does it all over again."

    var body: some View {
        ZStack(alignment: .topLeading) {
            Line("weights", y: 80, height: 24) {
                Text("\(Text("Thin ").fontWeight(.thin))\(Text("Regular "))\(Text("Medium ").fontWeight(.medium))\(Text("Bold ").fontWeight(.bold))\(Text("Black").fontWeight(.black))")
            }
            Line("designs", y: 114, height: 24) {
                Text("\(Text("Default "))\(Text("Serif ").fontDesign(.serif))\(Text("Rounded ").fontDesign(.rounded))\(Text("Mono").fontDesign(.monospaced))")
            }
            Line("left", y: 150, height: 24) { Text("Left aligned") }
            Line("center", y: 180, height: 24, alignment: .center) { Text("Centered") }
            Line("right", y: 210, height: 24, alignment: .trailing) { Text("Right aligned") }
            Line("wrapped", y: 245, height: 66) { Text(long) }
            Line("truncated", y: 320, height: 24) { Text(long).lineLimit(1) }
            Line("twoLines", y: 350, height: 44) { Text(long).lineLimit(2) }
            Line("spacing", y: 405, height: 90) { Text(long).lineSpacing(8) }
            Line("decorated", y: 505, height: 24) {
                Text("\(Text("Underline").underline()) \(Text("Strike").strikethrough()) \(Text("Kern").kerning(4)) \(Text("Color").foregroundStyle(Palette.red))")
            }
            Line("scripts", y: 540, height: 24) { Text(verbatim: "Ünïcödé  日本語  العربية  हिन्दी") }
            Line("emoji", y: 570, height: 28) { Text(verbatim: "Emoji 👋🏽 👩‍👩‍👧 🇯🇵") }
            TextSizes()
        }
        .font(.system(size: 17))
    }
}

struct TextSizes: View {
    private let sizes = [11, 13, 15, 20, 28]

    var body: some View {
        ForEach(sizes, id: \.self) { size in
            Line("size\(size)", y: 610 + CGFloat(sizes.firstIndex(of: size) ?? 0) * 32, height: 36) {
                Text("\(size) point text").font(.system(size: CGFloat(size)))
            }
        }
    }
}

struct Line<Content: View>: View {
    let id: String
    let y: CGFloat
    let height: CGFloat
    let alignment: Alignment
    let content: Content

    init(_ id: String, y: CGFloat, height: CGFloat, alignment: Alignment = .leading, @ViewBuilder content: () -> Content) {
        self.id = id
        self.y = y
        self.height = height
        self.alignment = alignment
        self.content = content()
    }

    var body: some View {
        content
            .accessibilityIdentifier(id)
            .frame(width: 350, height: height, alignment: alignment)
            .offset(x: 20, y: y)
    }
}
