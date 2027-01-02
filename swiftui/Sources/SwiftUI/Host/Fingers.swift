import Foundation

/// Every finger on the screen. The first one is the host's `touch`. More fingers on other views have touches of their own,
/// so that several views can be held at once. Two fingers on a view that takes pinches, or on views inside it, pinch.
@MainActor final class Fingers {
    fileprivate var first: Int?, others: [Int: TouchTracker] = [:], places: [Int: CGPoint] = [:]
    /// The first finger's touch, while another one's stands in for it.
    fileprivate var parked: TouchTracker?
    fileprivate var pinch: (a: Int, b: Int, start: CGSize, middle: CGPoint, turn: Double)?
    var otherTouches: [TouchTracker] { Array(others.values) + [parked].compactMap { $0 } }
}
extension ViewHost {
    /// Whether a finger that came down at a point, on a view that the host doesn't draw, and moved on would scroll something or move a sheet.
    @_spi(Host) public func scrolls(from point: CGPoint, by moved: CGSize) -> Bool {
        let isHorizontal = abs(moved.width) > abs(moved.height)
        return interactions(at: point).contains { hit in
            let i = hit.interaction
            guard i.isEnabled else { return false }
            return i.onScroll != nil && i.scrollAxes.contains(isHorizontal ? .horizontal : .vertical) || i.pull != nil && !isHorizontal && (moved.height > 0 || i.pullsBothWays)
        }
    }
    /// Puts a finger down. `id` tells it apart until it lifts.
    public func fingerBegan(_ id: Int, at point: CGPoint, time: Double) {
        guard fingers.places[id] == nil else { return }
        let active = (touch == nil ? [] : [fingers.first].compactMap { $0 }) + fingers.others.keys
        fingers.places[id] = point
        guard fingers.pinch == nil else { return }
        guard !active.isEmpty else { fingers.first = id; return touchBegan(at: point, time: time) }
        let here = interactions(at: point).map(\.interaction)
        if active.count == 1, let other = fingers.places[active[0]] {
            let there = Set(interactions(at: other).map { ObjectIdentifier($0.interaction) })
            if here.contains(where: { $0.isEnabled && !$0.pinches.isEmpty && there.contains(ObjectIdentifier($0)) }) {
                let middle = CGPoint(x: (point.x + other.x) / 2, y: (point.y + other.y) / 2)
                using(active[0]) { touchCancelled() }
                fingers.pinch = (active[0], id, CGSize(width: point.x - other.x, height: point.y - other.y), middle, 0)
                return pinchBegan(at: middle, time: time)
            }
        }
        // A second finger on the same view does nothing.
        if let first = here.first(where: { !$0.isSimultaneous }) {
            let node = place(where: { $0.interaction === first })?.node.id
            if (fingers.otherTouches + [touch].compactMap { $0 }).contains(where: { $0.targets.first?.node == node }) { return }
        }
        using(id, isNew: true) { touchBegan(at: point, time: time) }
    }
    public func fingerMoved(_ id: Int, to point: CGPoint, time: Double) {
        guard fingers.places[id] != nil else { return }
        fingers.places[id] = point
        guard let pinch = fingers.pinch else { return using(id) { touchMoved(at: point, time: time) } }
        guard id == pinch.a || id == pinch.b, let a = fingers.places[pinch.a], let b = fingers.places[pinch.b] else { return }
        let start = pinch.start, line = CGSize(width: b.x - a.x, height: b.y - a.y)
        // atan2 starts again after half a turn, so the angle goes on from the last one.
        let angle = atan2(start.width * line.height - start.height * line.width, start.width * line.width + start.height * line.height)
        let turn = pinch.turn + (angle - pinch.turn).remainder(dividingBy: 2 * .pi)
        fingers.pinch?.turn = turn
        pinchChanged(scale: hypot(line.width, line.height) / max(hypot(start.width, start.height), 1), rotation: .radians(turn),
                     moved: CGSize(width: (a.x + b.x) / 2 - pinch.middle.x, height: (a.y + b.y) / 2 - pinch.middle.y), time: time)
    }
    public func fingerEnded(_ id: Int, at point: CGPoint, time: Double) { lift(id, time) { touchEnded(at: point, time: time) } }
    /// The system took the finger's touch away.
    public func fingerCancelled(_ id: Int, time: Double) { lift(id, time) { touchCancelled() } }
    private func lift(_ id: Int, _ time: Double, _ end: () -> Void) {
        guard fingers.places.removeValue(forKey: id) != nil else { return }
        if let pinch = fingers.pinch {
            // The other finger does nothing more, until it comes down again.
            if id == pinch.a || id == pinch.b { fingers.pinch = nil; pinchEnded(time: time) }
        } else { using(id, end) }
        if fingers.first == id { fingers.first = nil }
    }
    /// Lets the finger's own touch stand in for the first one's.
    private func using(_ id: Int, isNew: Bool = false, _ work: () -> Void) {
        if id == fingers.first { return work() }
        let own = fingers.others.removeValue(forKey: id)
        guard own != nil || isNew else { return }
        fingers.parked = touch
        touch = own
        work()
        fingers.others[id] = touch
        touch = fingers.parked
        fingers.parked = nil
    }
    func forOtherTouches(_ work: () -> Void) { if fingers.parked == nil { for id in fingers.others.keys.sorted() { using(id, work) } } }
}
