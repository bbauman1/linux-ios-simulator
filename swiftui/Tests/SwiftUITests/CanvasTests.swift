@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct CanvasTests {
    private func drawn<S: View>(_ canvas: Canvas<S>) -> RenderNode {
        let host = ViewHost(size: CGSize(width: 100, height: 100), rootView: canvas)
        host.update()
        func find(_ node: RenderNode) -> RenderNode? { node.accessibility?.isHidden == true ? node : node.children.lazy.compactMap(find).first }
        return find(host.render())!
    }
    private func all(_ node: RenderNode) -> [RenderNode] { [node] + node.children.flatMap(all) + (node.mask ?? []).flatMap(all) }
    private let box = Path(CGRect(x: 10, y: 20, width: 30, height: 40))

    @Test func pointsOfGradientsFollowTheTransform() {
        let node = drawn(Canvas { c, _ in
            c.translateBy(x: 10, y: 0); c.scaleBy(x: 2, y: 2)
            c.fill(box, with: .linearGradient(Gradient(colors: [.red, .blue]), startPoint: CGPoint(x: 5, y: 0), endPoint: CGPoint(x: 20, y: 0)))
        }).children[0]
        guard case .shape(let path, .linear(_, let start, let end), _) = node.content else { Issue.record("no gradient"); return }
        #expect(path.boundingRect == CGRect(x: 30, y: 40, width: 60, height: 80) && abs(start.x - 0.2) < 0.001 && abs(end.x - 0.5) < 0.001)
    }
    @Test func gradientsStretchWithTheirShape() {
        let ramp = Gradient(colors: [.red, .blue]), from = CGPoint(x: 5, y: 0), to = CGPoint(x: 20, y: 0)
        let shadings: [GraphicsContext.Shading] = [.linearGradient(ramp, startPoint: from, endPoint: to), .radialGradient(ramp, center: from, startRadius: 0, endRadius: 40), .conicGradient(ramp, center: from), .style(.radialGradient(ramp, center: .center, startRadius: 0, endRadius: 40))]
        func matrix(_ change: @escaping (inout GraphicsContext) -> Void, stroked: Bool = false) -> [Bool] {
            shadings.map { shading in
                let node = drawn(Canvas { c, _ in change(&c); if stroked { c.stroke(box, with: shading, lineWidth: 4) } else { c.fill(box, with: shading) } })
                return all(node).contains { !$0.transforms.isEmpty }
            }
        }
        #expect(matrix { $0.scaleBy(x: 1.5, y: 1) } == [true, true, true, true])
        #expect(matrix({ $0.scaleBy(x: 1.5, y: 1) }, stroked: true) == [true, true, true, true])
        // Turned or grown evenly, circles stay round and need no transform; mirrored, only the angles change their way.
        #expect(matrix { $0.rotate(by: .degrees(30)); $0.scaleBy(x: 2, y: 2) } == [false, false, false, true])
        #expect(matrix { $0.scaleBy(x: -1, y: 1) } == [false, false, true, true])
        #expect(matrix { $0.translateBy(x: 3, y: 4) } == [false, false, false, false])
        // The radii stay in the coordinates of the context, and the shape too.
        let node = drawn(Canvas { c, _ in c.scaleBy(x: 1.5, y: 1); c.fill(box, with: shadings[1]) }).children[0]
        guard let inner = node.children.first, case .shape(_, .radial(_, let center, let start, let end), _) = inner.content else { Issue.record("no gradient"); return }
        #expect(inner.frame == CGRect(x: 10, y: 20, width: 30, height: 40) && start == 0 && end == 40 && abs(center.x + 5.0 / 30) < 0.001 && abs(center.y + 0.5) < 0.001)
    }
    @Test func stylesCountWithinTheShape() {
        let node = drawn(Canvas { c, _ in c.fill(box, with: .style(.linearGradient(colors: [.red, .blue], startPoint: .top, endPoint: .bottom))) }).children[0]
        #expect(node.frame == CGRect(x: 10, y: 20, width: 30, height: 40))
    }
    /// The view around it reads nothing, so only the drawing code depends on the state.
    @Test func drawsAgainWhenWhatItReadsChanges() {
        struct Dots: View {
            @State private var count = 0
            let bodies: Log
            var body: some View {
                bodies.count += 1
                return VStack {
                    Canvas { c, _ in for i in 0..<count { c.fill(Path(CGRect(x: i * 10, y: 0, width: 5, height: 5)), with: .color(.red)) } }
                    Button("More") { count += 2 }
                }
            }
        }
        final class Log { var count = 0 }
        func shapes(_ node: RenderNode) -> Int { (node.isDrawing ? node.children.count : 0) + node.children.map(shapes).reduce(0, +) }
        let log = Log(), h = phone(Dots(bodies: log))
        #expect(shapes(h.render()) == 0)
        if let more = h.element(label: "More") { h.tap(more); h.tap(more) }
        #expect(shapes(h.render()) == 4 && log.count == 1)
    }
    @Test func emptyCanvasTakesTouches() {
        var touches = 0
        let h = phone(Canvas { _, _ in }.gesture(DragGesture(minimumDistance: 0).onChanged { _ in touches += 1 }))
        h.touchBegan(at: CGPoint(x: 200, y: 400), time: 1); h.touchEnded(at: CGPoint(x: 200, y: 400), time: 1.1)
        #expect(touches == 1)
    }
    @Test func drawingCodeMayChangeWhatItReads() {
        struct Counter: View {
            @State private var frames = 0
            var body: some View { Canvas { c, _ in frames += 1; c.fill(Path(CGRect(x: 0, y: 0, width: frames, height: 5)), with: .color(.red)) } }
        }
        let h = phone(Counter())
        _ = h.render()
        #expect(h.unsettledUpdates == 0)
    }
    @Test func shadingOfTextCountsInTheCanvas() {
        let node = drawn(Canvas { c, _ in
            c.translateBy(x: 5, y: 0)
            var text = c.resolve(Text("Shaded"))
            text.shading = .linearGradient(Gradient(colors: [.red, .blue]), startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 100, y: 0))
            c.draw(text, in: CGRect(x: 20, y: 30, width: 80, height: 40))
        }).children[0]
        guard case .text(let string) = node.content, case .linear(_, let start, let end)? = string.runs.first?.paint else { Issue.record("no gradient"); return }
        #expect(abs(start.x + 0.25) < 0.001 && abs(end.x - 1) < 0.001 && start.y == end.y)
    }
    /// The colors in Apple's picture of test-apps/canvas-probe, a quarter, a half and three quarters of the way.
    @Test func gradientsOnTextBlendAsAppleDoes() {
        #expect(Color.Resolved(colorSpace: .sRGB, red: 0.5, green: 0, blue: 1) == Color.Resolved(red: 0.5, green: 0, blue: 1))
        func color(_ r: Float, _ g: Float, _ b: Float) -> Color.Resolved { Color.Resolved(red: r / 255, green: g / 255, blue: b / 255) }
        func check(_ from: Color.Resolved, _ to: Color.Resolved, _ expected: [Color.Resolved]) {
            guard case .linear(let stops, _, _) = Paint.linear([.init(color: from, location: 0), .init(color: to, location: 1)], .leading, .trailing).perceptual else { return }
            for (i, e) in expected.enumerated() {
                let c = stops[4 * (i + 1)]
                #expect(c.location == 0.25 * CGFloat(i + 1))
                #expect(max(abs(c.color.red - e.red), abs(c.color.green - e.green), abs(c.color.blue - e.blue)) < 1.6 / 255)
            }
        }
        let red = color(255, 59, 48), yellow = color(255, 204, 0), blue = color(0, 122, 255)
        check(red, yellow, [color(255, 106, 45), color(255, 141, 39), color(255, 173, 28)])
        check(yellow, blue, [color(202, 191, 130), color(148, 174, 181), color(91, 152, 221)])
    }
    /// Colors in Apple's picture of test-apps/14-glass-swiftui, page gradients, at the top, in the middle and at the bottom.
    @Test func aColorsOwnGradientGoesByItsLight() {
        func check(_ color: Color, _ expected: [[Float]]) {
            let stops = color.gradient.gradient.resolve(EnvironmentValues())
            for (place, want) in zip([0, 0.5, 1] as [CGFloat], expected) {
                let next = stops.firstIndex { $0.location >= place - 0.0001 }!, a = stops[max(next - 1, 0)], b = stops[next]
                let t = b.location > a.location ? Float((place - a.location) / (b.location - a.location)) : 1
                for (part, value) in zip([\Color.Resolved.red, \.green, \.blue], want) {
                    let shown = min(max(a.color[keyPath: part] + (b.color[keyPath: part] - a.color[keyPath: part]) * t, 0), 1) * 255
                    #expect(abs(shown - value) < 2.5, "\(color) at \(place): \(shown), not \(value)")
                }
            }
        }
        check(Color(white: 0), [[51, 51, 51], [14, 15, 15], [0, 0, 0]])
        check(Color(white: 0.5), [[160, 160, 160], [137, 137, 137], [127, 127, 127]])
        check(Color(white: 0.75), [[210, 210, 210], [197, 197, 197], [191, 191, 191]])
        check(Color(white: 0.9), [[230, 230, 230], [223, 223, 223], [207, 207, 207]])
        check(Color(hue: 0, saturation: 1, brightness: 0.8), [[240, 44, 44], [214, 13, 12], [204, 0, 0]])
        check(Color(hue: 1 / 3, saturation: 0.45, brightness: 0.9), [[126, 230, 126], [118, 224, 119], [101, 212, 101]])
        check(Color(hue: 2 / 3, saturation: 0.45, brightness: 0.9), [[164, 164, 251], [137, 137, 235], [126, 126, 230]])
    }
    /// Measured on test-apps/18-details, page edges, and test-apps/canvas-probe.
    @Test func onlyGradientsInACanvasBlendTheirNumbers() {
        func first(_ node: RenderNode) -> (Paint, ShapeDrawing)? {
            if case .shape(_, let paint, let drawing) = node.content, case .linear = paint { return (paint, drawing) }
            return node.children.lazy.compactMap { first($0) }.first
        }
        let ramp = Gradient(colors: [.orange, .pink])
        let canvas = first(drawn(Canvas { c, _ in c.fill(box, with: .linearGradient(ramp, startPoint: .zero, endPoint: CGPoint(x: 40, y: 0))) }))
        #expect(canvas?.1.blendsNumbers == true)
        func shown(_ view: some View) -> (Paint, ShapeDrawing)? {
            let host = ViewHost(size: CGSize(width: 90, height: 30), rootView: view)
            host.update()
            return first(host.render())
        }
        #expect(shown(Rectangle().fill(ramp))?.1.blendsNumbers == false)
        #expect(shown(LinearGradient(gradient: ramp, startPoint: .leading, endPoint: .trailing))?.1.blendsNumbers == false)
        // An app that asks for the device's space gets it: halfway is the middle of the numbers.
        guard case .linear(let stops, _, _)? = shown(Rectangle().fill(ramp.colorSpace(.device)))?.0.perceptual,
              let middle = stops.first(where: { abs($0.location - 0.5) < 0.001 }), let a = stops.first, let b = stops.last else { Issue.record("no gradient"); return }
        #expect(abs(middle.color.green - (a.color.green + b.color.green) / 2) < 0.01)
    }
    @Test func clipsAddUpAndFiltersRunLastFirst() {
        let clips = drawn(Canvas { c, _ in
            c.clip(to: box); c.clip(to: Path(CGRect(x: 20, y: 0, width: 80, height: 100)))
            #expect(c.clipBoundingRect == CGRect(x: 20, y: 20, width: 20, height: 40))
            c.fill(box, with: .foreground)
        }).children[0]
        #expect(clips.clip != nil && clips.children[0].clip != nil)
        let filters = drawn(Canvas { c, _ in c.addFilter(.brightness(0.5)); c.addFilter(.blur(radius: 3)); c.fill(box, with: .foreground) }).children[0]
        #expect(filters.colors != nil && filters.blurRadius == 0 && filters.children[0].blurRadius == 3)
        // A quarter turn around the place that the context had when it got the filter
        var turn = ProjectionTransform(); (turn.m11, turn.m12, turn.m21, turn.m22) = (0, 1, -1, 0)
        let quarter = turn
        let turned = drawn(Canvas { c, _ in c.translateBy(x: 20, y: 30); c.addFilter(.projectionTransform(quarter)); c.translateBy(x: 5, y: 0); c.fill(box, with: .foreground) }).children[0]
        #expect(turned.transforms == [.matrix([0, 1, 0, -1, 0, 0, 50, 10, 1])])
    }
    // Measured with test-apps/turned-shadow-probe on iOS 18.0 and 27.2
    @Test func shadowsAndBlursGoByTheTransformAtTheirTime() {
        func filtered(_ change: @escaping (inout GraphicsContext) -> Void) -> [RenderNode] {
            all(drawn(Canvas { c, _ in change(&c); c.fill(box, with: .color(.white)) })).filter { $0.shadow != nil || $0.blurRadius > 0 }
        }
        let shadow = GraphicsContext.Filter.shadow(color: .blue, radius: 6, x: 0, y: 12)
        let small = filtered { $0.scaleBy(x: 0.5, y: 0.5); $0.addFilter(shadow) }[0].shadow
        #expect(small?.radius == 3 && small?.offset == CGSize(width: 0, height: 6))
        let later = filtered { $0.addFilter(shadow); $0.scaleBy(x: 0.5, y: 0.5); $0.rotate(by: .degrees(90)) }[0].shadow
        #expect(later?.radius == 6 && later?.offset == CGSize(width: 0, height: 12))
        let turned = filtered { $0.rotate(by: .degrees(90)); $0.addFilter(shadow) }[0].shadow
        #expect(turned.map { abs($0.radius - 6) < 0.001 && abs($0.offset.width + 12) < 0.001 && abs($0.offset.height) < 0.001 } == true)
        #expect(filtered { $0.scaleBy(x: 3, y: 3); $0.addFilter(.blur(radius: 2)) }[0].blurRadius == 6)
        // Stretched, the filter keeps its numbers, inside the transform.
        let wide = filtered { $0.scaleBy(x: 1.5, y: 0.5); $0.addFilter(shadow) }[0]
        #expect(wide.shadow?.radius == 6 && wide.children.count == 1 && !wide.children[0].transforms.isEmpty)
    }
    @Test func blursInARowAreOne() {
        let node = drawn(Canvas { c, _ in c.addFilter(.blur(radius: 6)); c.addFilter(.brightness(0.5)); c.addFilter(.blur(radius: 3)); c.addFilter(.blur(radius: 4)); c.fill(box, with: .foreground) }).children[0]
        #expect(node.blurRadius == 6 && node.children[0].colors != nil && node.children[0].children[0].blurRadius == 5)
        #expect(node.children[0].children[0].children[0].blurRadius == 0)
        // Each in the size of its time
        let sizes = drawn(Canvas { c, _ in c.addFilter(.blur(radius: 3)); c.scaleBy(x: 2, y: 2); c.addFilter(.blur(radius: 2)); c.fill(box, with: .foreground) }).children[0]
        #expect(sizes.blurRadius == 5 && sizes.children[0].blurRadius == 0)
    }
    @Test func colorsCanBeMixedByAMatrix() {
        var matrix = ColorMatrix()
        #expect(matrix.r1 == 1 && matrix.g2 == 1 && matrix.b3 == 1 && matrix.a4 == 1 && matrix.r2 == 0)
        (matrix.r1, matrix.r2, matrix.g5) = (0, 1, 0.5)
        let node = drawn(Canvas { c, _ in c.addFilter(.colorMatrix(matrix)); c.fill(box, with: .foreground) }).children[0]
        #expect(node.colors?.values == [0, 1, 0, 0, 0, 0, 1, 0, 0, 0.5, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0])
    }
    @Test func shortcutsWorkInEveryLocalization() {
        var count = 0
        let h = host(200, 100, Button("Save") { count += 1 }.keyboardShortcut("s", modifiers: .command, localization: .withoutMirroring))
        h.pressKey("command+s")
        #expect(count == 1)
        #expect(CoordinateSpace.global.isGlobal && !CoordinateSpace.local.isGlobal && CoordinateSpace.local.isLocal)
    }
    @Test func layersStartAfreshAndCopiesKeepTheirState() {
        let node = drawn(Canvas { c, _ in
            c.opacity = 0.5
            c.drawLayer { inner in #expect(inner.opacity == 1); inner.opacity = 0.2 }
            #expect(c.opacity == 0.5)
            c.clipToLayer(options: .inverse) { $0.fill(box, with: .foreground) }
            c.fill(box, with: .color(.red))
        })
        #expect(node.children.count == 2 && node.children[1].mask?.count == 2 && node.compositing == nil)
        #expect(drawn(Canvas { c, _ in c.blendMode = .xor; c.fill(box, with: .foreground) }).compositing == .group)
    }
    @Test func symbolsAreFoundByTagAndDrawnSeveralTimes() {
        let node = drawn(Canvas { c, _ in
            #expect(c.resolveSymbol(id: "a")?.size == CGSize(width: 12, height: 8))
            for x in 0..<3 { c.draw(c.resolveSymbol(id: "a")!, at: CGPoint(x: x * 20, y: 50), anchor: .topLeading) }
        } symbols: { Color.red.frame(width: 12, height: 8).tag("a"); Text("B").tag("b") })
        #expect(node.children.map(\.frame.minX) == [0, 20, 40])
        let ids = all(node).map(\.id)
        #expect(Set(ids).count == ids.count)
    }
    @Test func textAndTiles() {
        let node = drawn(Canvas { c, _ in
            let text = c.resolve(Text("Hello")), size = text.measure(in: CGSize(width: 100, height: 100))
            #expect(size.width > 0 && text.firstBaseline(in: size) > 0)
            c.draw(text, at: CGPoint(x: 50, y: 50), anchor: .topLeading)
            c.fill(Path(CGRect(x: 0, y: 0, width: 60, height: 60)), with: .tiledImage(Image(systemName: "star"), scale: 1))
        })
        #expect(node.children[0].frame.origin == CGPoint(x: 50, y: 50))
        #expect(node.children[1].children.count >= 4 && node.children[1].mask?.count == 1)
    }
    @Test func clipsKeepTheTransformTheyWereMadeWith() {
        let node = drawn(Canvas { c, _ in c.clip(to: box); c.translateBy(x: 5, y: 0); c.clip(to: box); c.fill(box, with: .color(.red)) }).children[0]
        #expect([node.clip, node.children[0].clip].map { $0?.boundingRect.minX } == [10, 15])
    }
    @Test func textFollowsTheTransform() {
        let node = drawn(Canvas { c, _ in
            c.draw(Text("Four"), at: CGPoint(x: 50, y: 25))
            c.translateBy(x: 10, y: 10); c.scaleBy(x: 2, y: 2)
            c.draw(Text("Four"), at: CGPoint(x: 5, y: 5), anchor: .topLeading)
        })
        #expect(node.children[0].frame.midX == 50 && node.children[0].frame.midY == 25)
        #expect(node.children[1].transforms.count == 1 && node.children[1].children[0].frame.origin == CGPoint(x: 5, y: 5))
    }
    @Test func gradientsRepeat() {
        let gradient = Gradient(colors: [.red, .blue]).resolve(EnvironmentValues())
        let (stops, from, to) = GraphicsContext.GradientOptions.mirror.repeated(gradient, from: -0.5, to: 1.5)
        #expect(from == -1 && to == 2 && stops.count == 6)
        #expect(stops[0].color == gradient[1].color && stops[2].color == gradient[0].color && stops[4].color == gradient[1].color)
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
