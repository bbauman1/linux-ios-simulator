import Foundation

/// How a scroll view slows down. `UIScrollView` documents its normal rate as 0.998 per millisecond.
enum Deceleration {
    private static let decay = -log(0.998) * 1000
    static func distance(_ velocity: CGFloat) -> CGFloat { velocity / decay }
    static func distance(_ velocity: CGFloat, after time: Double) -> CGFloat { velocity / decay * (1 - exp(-decay * time)) }
    static func velocity(_ velocity: CGFloat, after time: Double) -> CGFloat { velocity * exp(-decay * time) }
}

/// One finger, from touching down until everything it set in motion has come to rest.
@MainActor final class TouchTracker {
    typealias Target = (interaction: Interaction, node: Int)
    enum Phase {
        /// Not decided yet between a tap, a long press and a drag.
        case pending
        case dragging(DragHandler, origin: CGPoint)
        case scrolling(node: Int), sliding(node: Int), swiping(node: Int)
        /// Does nothing until the finger lifts.
        case spent
    }
    var phase = Phase.pending
    let start: CGPoint, startTime: Double, targets: [Target]
    var samples: [(time: Double, point: CGPoint)]
    var location: CGPoint { samples.last!.point }
    var pressed: Interaction?
    /// The touch stopped a moving scroll view, so it is not a tap.
    let stoppedScrolling: Bool
    init(_ point: CGPoint, _ time: Double, _ targets: [Target], stoppedScrolling: Bool) {
        (start, startTime, self.targets, self.stoppedScrolling) = (point, time, targets, stoppedScrolling)
        samples = [(time, point)]
    }
    var translation: CGSize { CGSize(width: location.x - start.x, height: location.y - start.y) }
    /// Points per second over the last tenth of a second.
    func velocity(at time: Double) -> CGSize {
        let recent = samples.filter { time - $0.time <= 0.1 }
        guard let first = recent.first, let last = recent.last, last.time - first.time > 0.001 else { return .zero }
        let span = last.time - first.time
        return CGSize(width: (last.point.x - first.point.x) / span, height: (last.point.y - first.point.y) / span)
    }
}
struct Coasting { let node: Int, velocity: CGSize, start: Double; var travelled = CGSize.zero }

extension ViewHost {
    /// How far a finger can move and still tap.
    private static var slop: CGFloat { 10 }
    /// Buttons in scroll views light up a little later, so that scrolling does not flash them.
    private static var pressDelay: Double { 0.1 }

    // MARK: Raw touches

    /// Puts a finger down. Times are in seconds on any clock, the same one for all touch calls and `advance`.
    public func touchBegan(at point: CGPoint, time: Double) {
        guard touch == nil else { return }
        advance(to: time)
        let targets = interactions(at: point).compactMap { hit in
            let interaction = hit.interaction
            return node(where: { $0.interaction === interaction }).map { (interaction, $0.node.id) as TouchTracker.Target } }
        var stopped = false
        if let coasting, targets.contains(where: { $0.node == coasting.node }) { self.coasting = nil; stopped = true; settle(coasting.node, .zero) }
        touch = TouchTracker(point, time, targets, stoppedScrolling: stopped)
        if !targets.contains(where: { $0.interaction.onScroll != nil }) { showPress() }
    }
    public func touchMoved(at point: CGPoint, time: Double) {
        guard let touch else { return }
        advance(to: time)
        let previous = touch.location
        touch.samples.append((time, point))
        if touch.samples.count > 60 { touch.samples.removeFirst(30) }
        var step = CGSize(width: point.x - previous.x, height: point.y - previous.y)
        if case .pending = touch.phase {
            decide(touch)
            // The movement that decided it counts too.
            step = touch.translation
        }
        switch touch.phase {
        case .pending, .spent, .swiping: break
        case .dragging(let handler, let origin): handler.changed(dragPoint(touch, time), origin)
        case .scrolling(let id): interaction(id)?.onScroll?(step, false)
        case .sliding(let id): slide(id, point)
        }
        settleTree()
    }
    public func touchEnded(at point: CGPoint, time: Double) {
        guard let touch else { return }
        if point != touch.location { touchMoved(at: point, time: time) } else { advance(to: time) }
        self.touch = nil
        let velocity = touch.velocity(at: time)
        switch touch.phase {
        case .pending:
            if touch.stoppedScrolling { release(touch, at: time); break }
            if touch.pressed == nil { showPress(of: touch) }
            tap(touch, time)
            release(touch, at: time + (time - touch.startTime < 0.1 ? 0.1 : 0))
        case .dragging(let handler, let origin): handler.ended(dragPoint(touch, time), origin)
        case .scrolling(let id):
            guard let target = interaction(id) else { break }
            let axes = target.scrollAxes, velocity = CGSize(width: axes.contains(.horizontal) ? velocity.width : 0, height: axes.contains(.vertical) ? velocity.height : 0)
            let isFast = hypot(velocity.width, velocity.height) > 50
            if target.settlesOnTargets || !isFast {
                settle(id, isFast ? CGSize(width: Deceleration.distance(velocity.width), height: Deceleration.distance(velocity.height)) : .zero)
            } else { coasting = Coasting(node: id, velocity: velocity, start: time) }
        case .swiping(let id):
            if let found = node(where: { $0.id == id }), -touch.translation.width > found.node.frame.width / 2 { withAnimation { found.node.interaction?.onDelete?() } }
        case .sliding, .spent: break
        }
        settleTree()
    }
    public func touchCancelled() {
        guard let touch else { return }
        self.touch = nil
        touch.pressed?.onPress?(false)
        if case .dragging(let handler, _) = touch.phase { handler.cancelled() }
        if case .scrolling(let id) = touch.phase { settle(id, .zero) }
        settleTree()
    }
    /// Moves long presses, highlights and coasting scroll views on. Call it before each frame.
    public func advance(to time: Double) {
        if let (interaction, end) = releasing, time >= end { releasing = nil; interaction.onPress?(false) }
        if let touch, case .pending = touch.phase {
            let held = time - touch.startTime
            if touch.pressed == nil, held >= Self.pressDelay, !touch.stoppedScrolling { showPress() }
            if let target = touch.targets.first(where: { $0.interaction.isEnabled && $0.interaction.onLongPress != nil })?.interaction, held >= target.longPressDuration {
                touch.phase = .spent
                target.onLongPress?()
                release(touch, at: time)
            }
        }
        if var moving = coasting {
            let elapsed = max(time - moving.start, 0)
            let total = CGSize(width: Deceleration.distance(moving.velocity.width, after: elapsed), height: Deceleration.distance(moving.velocity.height, after: elapsed))
            let speed = Deceleration.velocity(hypot(moving.velocity.width, moving.velocity.height), after: elapsed)
            let before = node(where: { $0.id == moving.node })?.node.interaction
            let step = CGSize(width: total.width - moving.travelled.width, height: total.height - moving.travelled.height)
            before?.onScroll?(step, false)
            moving.travelled = total
            coasting = moving
            settleTree()
            // Nothing scrolled means that an end is reached.
            if speed < 10 || before == nil || (step != .zero && interaction(moving.node) === before) { coasting = nil; settle(moving.node, .zero) }
        }
        settleTree()
    }
    /// Whether `advance` has something to do as time passes, even when no more input comes.
    public var isAdvancing: Bool { coasting != nil || releasing != nil || pendingLongPress }
    private var pendingLongPress: Bool {
        guard let touch, case .pending = touch.phase else { return false }
        return touch.pressed == nil || touch.targets.contains { $0.interaction.onLongPress != nil }
    }

    // MARK: Steps

    private func settleTree() { update() }
    private func interaction(_ id: Int) -> Interaction? { node(where: { $0.id == id })?.node.interaction }
    private func dragPoint(_ touch: TouchTracker, _ time: Double) -> DragPoint {
        DragPoint(start: touch.start, location: touch.location, velocity: touch.velocity(at: time), time: Date())
    }
    private func showPress(of released: TouchTracker? = nil) {
        guard let touch = released ?? touch, touch.pressed == nil, let target = touch.targets.first(where: { $0.interaction.onTap != nil || $0.interaction.onLongPress != nil })?.interaction, target.isEnabled else { return }
        touch.pressed = target
        target.onPress?(true)
        settleTree()
    }
    private func release(_ touch: TouchTracker, at time: Double) {
        guard let pressed = touch.pressed else { return }
        touch.pressed = nil
        releasing?.interaction.onPress?(false)
        releasing = (pressed, time)
    }
    /// The finger has moved: works out what it is doing.
    private func decide(_ touch: TouchTracker) {
        let moved = touch.translation, distance = hypot(moved.width, moved.height), isHorizontal = abs(moved.width) > abs(moved.height)
        func choose(_ phase: TouchTracker.Phase) {
            touch.phase = phase
            touch.pressed?.onPress?(false)
            touch.pressed = nil
        }
        for (interaction, id) in touch.targets where interaction.isEnabled {
            if let drag = interaction.drag, distance >= drag.minimumDistance {
                return choose(.dragging(drag, origin: node(where: { $0.id == id })?.origin ?? .zero))
            }
            guard distance > Self.slop else { continue }
            if interaction.onSlide != nil { return choose(.sliding(node: id)) }
            if interaction.onScroll != nil, interaction.scrollAxes.contains(isHorizontal ? .horizontal : .vertical) { return choose(.scrolling(node: id)) }
            if interaction.onDelete != nil, isHorizontal, moved.width < 0 { return choose(.swiping(node: id)) }
        }
    }
    private func slide(_ id: Int, _ point: CGPoint) {
        guard let (node, origin) = node(where: { $0.id == id }), node.frame.width > 0 else { return }
        node.interaction?.onSlide?(min(max((point.x - origin.x) / node.frame.width, 0), 1))
    }
    /// Lets a scroll view travel the rest of its way and stop on a target, a page or a full title.
    private func settle(_ id: Int, _ rest: CGSize) { withAnimation(.smooth) { interaction(id)?.onScroll?(rest, true) } }
    private func tap(_ touch: TouchTracker, _ time: Double) {
        for (interaction, id) in touch.targets {
            guard interaction.onTap != nil || interaction.text != nil || interaction.onSlide != nil else { continue }
            if interaction.tapCount > 1 {
                let count = lastTap.map { $0.node == id && time - $0.time < 0.35 ? $0.count + 1 : 1 } ?? 1
                lastTap = (id, time, count)
                // Until there are enough taps, a view further out can react to a single one.
                if count < interaction.tapCount { continue }
                lastTap = nil
            }
            guard interaction.isEnabled else { return }
            // Letting go well outside the view is not a tap.
            if let (node, origin) = node(where: { $0.id == id }), !CGRect(origin: origin, size: node.frame.size).insetBy(dx: -30, dy: -30).contains(touch.location), touch.location != touch.start { return }
            if let text = interaction.text { focus(text) }
            if interaction.onSlide != nil { slide(id, touch.location) }
            interaction.onTap?()
            return
        }
    }
    /// The first node that matches, and its place in the window. Ignores rotation and scaling.
    private func node(where matches: (RenderNode) -> Bool) -> (node: RenderNode, origin: CGPoint)? {
        func search(_ node: RenderNode, _ origin: CGPoint) -> (RenderNode, CGPoint)? {
            let place = origin + node.frame.origin
            if matches(node) { return (node, place) }
            for child in node.children { if let found = search(child, place) { return found } }
            return nil
        }
        return search(update(), .zero)
    }
}
