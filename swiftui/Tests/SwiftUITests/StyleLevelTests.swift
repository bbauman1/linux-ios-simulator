import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct StyleLevelTests {
    private func images(_ node: RenderNode) -> [ImageDrawing] {
        var own: [ImageDrawing] = []
        if case .image(_, let drawing) = node.content { own = [drawing] }
        return own + node.children.flatMap(images)
    }
    private func texts(_ node: RenderNode) -> [Paint] {
        var own: [Paint] = []
        if case .text(let text) = node.content { own = text.runs.map(\.paint) }
        return own + node.children.flatMap(texts)
    }
    private func paint(_ color: Color, _ opacity: Double = 1) -> Paint { Paint.color(color.resolve(in: EnvironmentValues())).opacity(opacity) }

    @Test func levelsFollowTheStyleAround() {
        let h = phone(VStack {
            Text("a").foregroundStyle(.secondary)
            VStack { Text("b"); Text("c").foregroundStyle(.secondary); VStack { Text("d") }.foregroundStyle(.secondary) }.foregroundStyle(.red)
            VStack { Text("e"); Text("f").foregroundStyle(.secondary); Text("g").foregroundStyle(.tertiary) }.foregroundStyle(.red, .green, .blue)
            VStack { Text("h").foregroundStyle(.secondary) }.foregroundStyle(.primary)
        })
        let secondary = paint(Color.secondary)
        #expect(texts(h.render()) == [secondary, paint(.red), paint(.red, 0.5), paint(.red, 0.5), paint(.red), paint(.red, 0.5), paint(.red, 0.25), secondary])
    }
    @Test func symbolsHaveLayers() {
        let h = phone(VStack {
            Image(systemName: "star.circle")
            Image(systemName: "star.circle").foregroundStyle(.white, .green)
            Image(systemName: "star.circle").symbolRenderingMode(.hierarchical).foregroundStyle(.red)
            Image(systemName: "star.circle").symbolRenderingMode(.monochrome).foregroundStyle(.white, .green)
        })
        let layers = images(h.render()).map(\.layers)
        #expect(layers.count == 4 && layers[0].isEmpty && layers[3].isEmpty)
        #expect(layers[1] == [paint(.white), paint(.green)] && layers[2].prefix(2) == [paint(.red), paint(.red, 0.5)])
    }
    @Test func scrollPhases() {
        final class Log { var phases: [ScrollPhase] = [] }
        let log = Log()
        let h = phone(ScrollView { Color.red.frame(height: 5000) }.onScrollPhaseChange { old, new in
            #expect(old == log.phases.last ?? .idle)
            log.phases.append(new)
        })
        func swipe(at time: Double, pause: Double) {
            h.touchBegan(at: CGPoint(x: 200, y: 600), time: time)
            for i in 1...10 { h.touchMoved(at: CGPoint(x: 200, y: 600 - 20 * CGFloat(i)), time: time + 0.016 * Double(i)) }
            if pause > 0 { h.advance(to: time + 0.2 + pause); h.touchMoved(at: CGPoint(x: 200, y: 399), time: time + 0.2 + pause) }
            h.touchEnded(at: CGPoint(x: 200, y: pause > 0 ? 399 : 400), time: time + 0.17 + (pause > 0 ? pause + 0.1 : 0))
        }
        swipe(at: 0, pause: 0)
        #expect(log.phases == [.tracking, .interacting, .decelerating])
        for i in 1...400 { h.advance(to: 0.2 + Double(i) / 60) }
        #expect(log.phases == [.tracking, .interacting, .decelerating, .idle])
        log.phases = []
        h.touchBegan(at: CGPoint(x: 200, y: 600), time: 10)
        h.touchEnded(at: CGPoint(x: 200, y: 600), time: 10.05)
        #expect(log.phases == [.tracking, .idle])
        log.phases = []
        swipe(at: 20, pause: 1)
        #expect(log.phases == [.tracking, .interacting, .idle])
    }
}
@MainActor @Suite struct StyleEffectTests {
    @Test func stylesTakeShadowsAndBlending() {
        let h = host(200, 100, VStack { Text("A").foregroundStyle(.red.shadow(.inner(radius: 2)).blendMode(.plusLighter)); Rectangle().fill(.quaternary.blendMode(.plusDarker)); Text("B").foregroundStyle(.shadow(.drop(radius: 1))) })
        h.render()
        #expect(h.labels == ["A", "B"])
    }
}
