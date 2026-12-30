#if canImport(Symbols)
import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

/// What effects do to a symbol over time. Where its parts are then is tested in symbols/.
@MainActor struct SymbolEffectTests {
    final class Model: ObservableObject { @Published var isOn = false; @Published var plays = 0 }

    /// Draws a view, and says which effects its symbol has at a time.
    @MainActor final class Player<Content: View> {
        let host: ViewHost, animator = Animator()
        init(_ view: Content) { host = ViewHost(size: CGSize(width: 200, height: 200), rootView: view); update(at: 0) }
        func update(at time: Double) { animator.update(host.render(at: time), animation: host.animation, at: time) }
        func symbol(at time: Double) -> SymbolMoment {
            func find(_ node: RenderNode) -> SymbolMoment? {
                if case .image(_, let drawing) = node.content { return drawing.effectsNow }
                return node.children.lazy.compactMap(find).first
            }
            return find(animator.frame(at: time)) ?? SymbolMoment(plays: [])
        }
    }
    struct Once: View { @ObservedObject var model: Model; var body: some View { Image(systemName: "star").symbolEffect(.bounce, value: model.plays) } }
    struct Lasting: View { @ObservedObject var model: Model; var body: some View { Image(systemName: "star").symbolEffect(.pulse, isActive: model.isOn) } }
    struct Hiding: View { @ObservedObject var model: Model; var body: some View { Image(systemName: "star").symbolEffect(.disappear, isActive: model.isOn) } }
    struct Swapping: View { @ObservedObject var model: Model; var body: some View { Image(systemName: model.isOn ? "bell.slash" : "bell").contentTransition(.symbolEffect(.replace)) } }
    struct Removed: View { @ObservedObject var model: Model; var body: some View { Lasting(model: model).symbolEffectsRemoved() } }

    @Test func playsOnceForEachChange() {
        let model = Model(), player = Player(Once(model: model))
        #expect(player.symbol(at: 0).isEmpty && !player.animator.isAnimating)
        model.plays = 1
        player.update(at: 1); player.update(at: 1)
        #expect(player.symbol(at: 1.2).plays.first.map { abs($0.time - 0.2) < 1e-9 && $0.play.kind == SymbolPlay.bounce && $0.stopped == nil } == true)
        #expect(player.animator.isAnimating && player.animator.end < 4)
        #expect(player.symbol(at: 5).isEmpty && !player.animator.isAnimating)
    }
    @Test func goesOnUntilItIsSwitchedOff() {
        let model = Model(), player = Player(Lasting(model: model))
        model.isOn = true
        player.update(at: 1)
        #expect(player.symbol(at: 100).plays.first?.time == 99)
        #expect(player.animator.isAnimating)
        // Nothing waits for it.
        #expect(player.animator.end <= 1)
        model.isOn = false
        player.update(at: 101)
        #expect(player.symbol(at: 101.5).plays.first?.stopped == 100)
        #expect(player.symbol(at: 110).isEmpty && !player.animator.isAnimating)
    }
    @Test func staysHidden() {
        let model = Model(), player = Player(Hiding(model: model))
        model.isOn = true
        player.update(at: 1)
        #expect(player.symbol(at: 1.1).plays.count == 1)
        #expect((player.symbol(at: 50).plays.first?.time ?? 0) > 40 && !player.animator.isAnimating)
        model.isOn = false
        player.update(at: 51)
        #expect(player.symbol(at: 51.1).plays.first?.stopped != nil)
        #expect(player.symbol(at: 60).isEmpty)
        // One that is hidden from the start doesn't play.
        model.isOn = true
        let other = Player(Hiding(model: model))
        #expect((other.symbol(at: 0).plays.first?.time ?? 0) > 100 && !other.animator.isAnimating)
    }
    @Test func replacesTheOldSymbol() {
        let model = Model(), player = Player(Swapping(model: model))
        model.isOn = true
        player.update(at: 1)
        let half = player.symbol(at: 1.1)
        guard case .system(let request)? = half.old.first?.source else { Issue.record("no old symbol"); return }
        #expect(request.name == "bell" && abs(half.since - 0.1) < 1e-9)
        #expect(player.symbol(at: 3).isEmpty && !player.animator.isAnimating)
    }
    @Test func canBeRemoved() {
        let model = Model(), player = Player(Removed(model: model))
        model.isOn = true
        player.update(at: 1)
        #expect(player.symbol(at: 1.5).isEmpty && !player.animator.isAnimating)
    }
    @Test func optionsSayHowOften() {
        func play(_ options: SymbolEffectOptions) -> SymbolPlay? {
            let model = Model()
            struct Page: View {
                @ObservedObject var model: Model
                let options: SymbolEffectOptions
                var body: some View { Image(systemName: "star").symbolEffect(.wiggle.left.wholeSymbol, options: options, value: model.plays) }
            }
            let player = Player(Page(model: model, options: options))
            model.plays = 1
            player.update(at: 1); player.update(at: 1)
            return player.symbol(at: 1.1).plays.first?.play
        }
        #expect(play(.default)?.count == 1 && play(.default)?.way == 3 && play(.default)?.scope == 1)
        #expect(play(.repeat(.periodic(2, delay: 0.5)))?.count == 2 && play(.repeat(.periodic(2, delay: 0.5)))?.delay == 0.5)
        #expect(play(.speed(2))?.speed == 2)
    }
}
#endif
