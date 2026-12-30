@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor struct CanvasTests {
    /// What a canvas of 100 by 50 draws.
    private func nodes(_ renderer: @escaping (inout GraphicsContext, CGSize) -> Void) -> [RenderNode] {
        let recording = GraphicsContext.Recording(), h = host(100, 50, EmptyView())
        var context = GraphicsContext(bounds: CGRect(x: 0, y: 0, width: 100, height: 50), recording: recording, host: h, environment: EnvironmentValues())
        renderer(&context, CGSize(width: 100, height: 50))
        return recording.nodes
    }
    private let box = Path(CGRect(x: 0, y: 0, width: 10, height: 10))

    @Test func clipsAddUp() {
        let drawn = nodes { c, _ in
            c.clip(to: box)
            c.translateBy(x: 5, y: 0)
            c.clip(to: box)
            c.fill(box, with: .color(.red))
        }
        #expect(drawn[0].clip?.boundingRect.minX == 5)
        #expect(drawn[0].children[0].clip?.boundingRect.minX == 0)
    }
    @Test func theLastFilterComesFirst() {
        let drawn = nodes { c, _ in
            c.addFilter(.alphaThreshold(min: 0.5))
            c.addFilter(.blur(radius: 3))
            c.fill(box, with: .color(.red))
        }
        #expect(drawn[0].colors != nil)
        #expect(drawn[0].children[0].blurRadius == 3)
    }
    @Test func layersStartWithoutFilters() {
        let drawn = nodes { c, _ in
            c.opacity = 0.5
            c.translateBy(x: 10, y: 0)
            c.addFilter(.blur(radius: 3))
            c.drawLayer { $0.fill(box, with: .color(.red)); $0.fill(box, with: .color(.blue)) }
        }
        #expect(drawn.count == 1 && drawn[0].opacity == 0.5 && drawn[0].blurRadius == 3)
        let layer = drawn[0].children[0]
        #expect(layer.children.count == 2 && layer.transforms.isEmpty)
        #expect(layer.children.allSatisfy { $0.opacity == 1 && $0.blurRadius == 0 && $0.transforms.count == 1 })
    }
    @Test func textIsPlacedByItsAnchor() {
        let drawn = nodes { c, _ in
            c.draw(Text("Four"), at: CGPoint(x: 50, y: 25))
            c.draw(Text("Four"), at: .zero, anchor: .topLeading)
            c.translateBy(x: 10, y: 10)
            c.scaleBy(x: 2, y: 2)
            c.draw(Text("Four"), at: CGPoint(x: 5, y: 5), anchor: .topLeading)
        }
        #expect(drawn.map(\.frame.origin) == [CGPoint(x: 30, y: 15), .zero, CGPoint(x: 20, y: 20)])
        #expect(drawn[2].transforms.count == 1)
    }
    @Test func gradientsRepeat() {
        let gradient = Gradient(colors: [.red, .blue]).resolve(EnvironmentValues())
        let (stops, from, to) = GraphicsContext.GradientOptions.mirror.repeated(gradient, from: -0.5, to: 1.5)
        #expect(from == -1 && to == 2 && stops.count == 6)
        #expect(stops[0].color == gradient[1].color && stops[2].color == gradient[0].color && stops[4].color == gradient[1].color)
    }
    @Test func symbolsAreFoundByTag() {
        var sizes: [CGSize?] = []
        let h = host(100, 50, Canvas { c, _ in
            sizes = [c.resolveSymbol(id: 1)?.size, c.resolveSymbol(id: "none")?.size]
        } symbols: {
            Color.red.frame(width: 7, height: 8).tag(0)
            Color.red.frame(width: 9, height: 6).tag(1)
        })
        _ = h.render()
        #expect(sizes == [CGSize(width: 9, height: 6), nil])
    }
    @Test func gridsSitInTheMiddle() {
        let h = host(100, 50, VStack {
            LazyVGrid(columns: [GridItem(.fixed(40))]) { Box("middle", 40, 10) }
            LazyVGrid(columns: [GridItem(.fixed(40))], alignment: .trailing) { Box("end", 40, 10) }
        })
        #expect(h.frame("middle")?[0] == 30)
        #expect(h.frame("end")?[0] == 60)
    }
}
