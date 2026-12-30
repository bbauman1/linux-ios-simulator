// What `.symbolEffect` and `.contentTransition(.symbolEffect)` ask of a symbol. symbols/src/effects.c knows how its parts move then.

/// An effect on a symbol. The numbers are those of `SimSymbolEffect` in symbols/.
@_spi(Host) public struct SymbolPlay: Hashable, Sendable {
    public var kind: UInt32, way: UInt32 = 0, scope: UInt32 = 0, angle = 0.0, speed = 1.0
    /// 0 for as long as it is active.
    public var count: Int32 = 1
    /// Seconds between two plays; negative for the effect's own.
    public var delay = -1.0
    public var plain = false, cumulative = false, reverses = false, hidesInactive = false
    /// How often it was set off, for effects that follow a value. Others are active or not.
    var plays: Int?
    var isActive = false

    static let appear: UInt32 = 0, disappear: UInt32 = 1, bounce: UInt32 = 2, breathe: UInt32 = 3, pulse: UInt32 = 4, rotate: UInt32 = 5
    static let scale: UInt32 = 6, wiggle: UInt32 = 7, variableColor: UInt32 = 8, drawOn: UInt32 = 9, drawOff: UInt32 = 10
    /// Gives the symbol a look and keeps it.
    var holds: Bool { [Self.appear, Self.disappear, Self.scale, Self.drawOn, Self.drawOff].contains(kind) }

    /// The longest that one play takes, in all symbols. The effect itself ends earlier.
    private var length: Double {
        switch kind {
        case Self.bounce: 1.2
        case Self.wiggle: 1
        case Self.rotate: 2.5
        case Self.breathe: 3
        case Self.pulse: 2
        case Self.variableColor: 4
        case Self.drawOn, Self.drawOff: 3
        default: 1
        }
    }
    /// Seconds after the start at which it is over, at the latest. Infinite if nothing ends it.
    var end: Double {
        if holds { return length / speed }
        return count == 0 ? .infinity : Double(count) * (length + max(delay, delay < 0 ? 1 : 0)) / speed
    }
    /// The same after it was switched off.
    var ending: Double { (length + (kind == Self.rotate ? 2 : 0) + max(delay, 0)) / speed }
}
/// How one symbol replaces another.
@_spi(Host) public struct SymbolSwap: Hashable, Sendable {
    /// That of `SimSymbolReplaceStyle`.
    public var style: UInt32 = 0
    /// What the two have in common stays, such as the bell of `bell` and `bell.slash`.
    public var keepsCommon = true
    public var speed = 1.0
}
@_spi(Host) public struct SymbolLook: Hashable, Sendable {
    public var source: ImageSource, drawing: ImageDrawing, size: CGSize
}
/// Where the effects on a symbol are in one frame.
@_spi(Host) public struct SymbolMoment: Hashable, Sendable {
    public struct Play: Hashable, Sendable {
        /// `stopped`: the time after the start at which it was switched off.
        public var play: SymbolPlay, time: Double, stopped: Double?
    }
    public var plays: [Play]
    /// The symbol that is being replaced, if any, and for how long already.
    public var old: [SymbolLook] = [], since = 0.0
    public var isEmpty: Bool { plays.isEmpty && old.isEmpty }
}
extension ImageDrawing {
    /// The symbol by itself, as it is without effects.
    public var still: ImageDrawing { var copy = self; (copy.effects, copy.swap, copy.moment) = ([], nil, nil); return copy }
    /// What effects do to the symbol. Outside of animations, that is what the ones that hold a look have left.
    public var effectsNow: SymbolMoment {
        moment ?? SymbolMoment(plays: effects.compactMap { SymbolClock($0, isNew: true, at: 0).now($0, 0) })
    }
}
/// When an effect started and stopped.
struct SymbolClock {
    private var plays: Int?, isActive: Bool, start: Double?, stop: Double?
    private static let longAgo = 1000.0
    /// Effects that a new view already has don't play, except for those that go on and on.
    init(_ play: SymbolPlay, isNew: Bool, at time: Double) {
        (plays, isActive) = (play.plays, play.isActive)
        if play.plays == nil, play.isActive { start = play.holds ? time - Self.longAgo : time }
        // Nothing has appeared yet.
        if play.plays == nil, !play.isActive, play.kind == SymbolPlay.appear { (start, stop) = (time - 2 * Self.longAgo, time - Self.longAgo) }
    }
    mutating func update(_ play: SymbolPlay, at time: Double) {
        if let new = play.plays, new != plays { (start, stop) = (time, nil) }
        if play.plays == nil, play.isActive != isActive {
            if play.isActive { (start, stop) = (time, nil) } else { stop = time }
        }
        (plays, isActive) = (play.plays, play.isActive)
    }
    func end(_ play: SymbolPlay) -> Double {
        guard let start else { return -.infinity }
        guard let stop else { return start + play.end }
        return play.holds ? stop + play.ending : min(start + play.end, stop + play.ending)
    }
    func now(_ play: SymbolPlay, _ time: Double) -> SymbolMoment.Play? {
        guard let start else { return nil }
        if time >= end(play), !play.holds { return nil }
        return .init(play: play, time: time - start, stopped: stop.map { $0 - start })
    }
}
