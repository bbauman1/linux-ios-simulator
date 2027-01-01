import SwiftUI

// Do shadows of views and of Canvas follow what scales and turns them? One cell each.
@main struct TurnedShadowProbeApp: App { var body: some Scene { WindowGroup { Probe() } } }

struct Cell<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { content.frame(width: 110, height: 110).border(.gray.opacity(0.4), width: 1) }
}
struct Card: View {
    var size: CGFloat = 40
    var body: some View { RoundedRectangle(cornerRadius: size / 5).fill(.white).frame(width: size, height: size).shadow(color: .blue, radius: 6, x: 0, y: 12) }
}
struct Draw: View {
    var change: (inout GraphicsContext) -> Void
    var body: some View {
        Canvas { c, size in
            c.translateBy(x: size.width / 2, y: size.height / 2)
            change(&c)
        }
    }
}
let square = Path(CGRect(x: -20, y: -20, width: 40, height: 40))

struct Probe: View {
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(110), spacing: 8), count: 3), spacing: 8) {
            Group {
                Cell { Card() }
                Cell { Card().scaleEffect(0.5) }
                Cell { Card(size: 20).scaleEffect(2) }
                Cell { Card().rotationEffect(.degrees(90)) }
                Cell { Card().scaleEffect(x: 1.5, y: 0.5) }
                Cell { Card().rotation3DEffect(.degrees(50), axis: (0, 1, 0)) }
            }
            Group {
                Cell { Text("Text").font(.title.bold()).shadow(color: .blue, radius: 2, x: 0, y: 8) }
                Cell { Text("Text").font(.title.bold()).shadow(color: .blue, radius: 2, x: 0, y: 8).scaleEffect(1.5) }
                Cell { Text("Text").font(.title.bold()).shadow(color: .blue, radius: 2, x: 0, y: 8).rotationEffect(.degrees(90)) }
                Cell { HStack(spacing: 0) { Card(size: 20); Card(size: 20) }.compositingGroup().shadow(color: .red, radius: 4, x: 10, y: 0).scaleEffect(1.5) }
                Cell { Circle().fill(.white.shadow(.drop(color: .blue, radius: 6, x: 0, y: 12))).frame(width: 40, height: 40).scaleEffect(0.5) }
                Cell { Circle().fill(.white.shadow(.inner(color: .blue, radius: 6, x: 0, y: 12))).frame(width: 40, height: 40).rotationEffect(.degrees(90)) }
            }
            Group {
                Cell { Draw { c in c.addFilter(.shadow(color: .blue, radius: 6, x: 0, y: 12)); c.fill(square, with: .color(.white)) } }
                Cell { Draw { c in c.scaleBy(x: 0.5, y: 0.5); c.addFilter(.shadow(color: .blue, radius: 6, x: 0, y: 12)); c.fill(square, with: .color(.white)) } }
                Cell { Draw { c in c.addFilter(.shadow(color: .blue, radius: 6, x: 0, y: 12)); c.scaleBy(x: 0.5, y: 0.5); c.fill(square, with: .color(.white)) } }
                Cell { Draw { c in c.rotate(by: .degrees(90)); c.addFilter(.shadow(color: .blue, radius: 6, x: 0, y: 12)); c.fill(square, with: .color(.white)) } }
                Cell { Draw { c in c.addFilter(.shadow(color: .blue, radius: 6, x: 0, y: 12)); c.rotate(by: .degrees(90)); c.fill(square, with: .color(.white)) } }
                Cell { Draw { c in c.addFilter(.blur(radius: 4)); c.scaleBy(x: 1.5, y: 0.5); c.fill(square, with: .color(.blue)) } }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(.white).statusBarHidden()
    }
}
