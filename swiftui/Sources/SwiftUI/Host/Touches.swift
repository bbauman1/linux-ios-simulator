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
        case scrolling(node: Int), sliding(node: Int)
        /// Something is being dragged to another view.
        case carrying
        /// Does nothing until the finger lifts.
        case spent
    }
    var phase = Phase.pending
    /// Interactive glass under the finger.
    var watching: [Interaction] = []
    /// The gestures that work next to what `phase` says.
    var sides: [SideTouch] = []
    let start: CGPoint, startTime: Double, targets: [Target]
    var samples: [(time: Double, point: CGPoint)]
    var location: CGPoint { samples.last!.point }
    var pressed: Interaction?
    /// The long press that is over and may turn into a drag.
    var held: Interaction?
    /// What was told that the finger rests on it.
    var resting: Interaction?
    /// The finger went too far for a long press, although nothing else took the touch.
    var hasStrayed = false
    func endRest() { resting?.onRest?(false); resting = nil }
    /// The touch stopped a moving scroll view, so it is not a tap.
    let stoppedScrolling: Bool
    init(_ point: CGPoint, _ time: Double, _ targets: [Target], stoppedScrolling: Bool) {
        (start, startTime, self.targets, self.stoppedScrolling) = (point, time, targets, stoppedScrolling)
        samples = [(time, point)]
    }
    /// The one direction it scrolls in, where the scroll view keeps to one.
    var scrollsHorizontally: Bool?
    /// How far the finger has pulled a scroll view past its end, before the resistance.
    var stretch = CGSize.zero, hasRefreshed = false
    /// What the finger moved by beyond whole pixels, which the content has yet to follow.
    var rest = CGSize.zero
    /// The resistance grows with the distance and never lets the content go further than `size`.
    static func rubberBand(_ distance: CGFloat, _ size: CGFloat) -> CGFloat {
        guard size > 0 else { return 0 }
        let amount = (1 - 1 / (abs(distance) * 0.55 / size + 1)) * size
        return distance < 0 ? -amount : amount
    }
    /// How far the content is pulled, of which the first `free` points down meet no resistance.
    func pulled(_ size: CGSize, free: CGFloat) -> CGSize {
        CGSize(width: Self.rubberBand(stretch.width, size.width), height: stretch.height > free ? free + Self.rubberBand(stretch.height - free, size.height) : max(stretch.height, 0) + Self.rubberBand(min(stretch.height, 0), size.height))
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
struct Coasting { let node: Int, velocity: CGSize, start: Double; var travelled = CGSize.zero
    /// Set once the content has hit its end, with the speed it had.
    var bounce: (velocity: CGSize, start: Double)?
}

extension ViewHost {
    /// How far a finger can move and still tap.
    private static var slop: CGFloat { 10 }
    /// Buttons in scroll views light up a little later, so that scrolling does not flash them.
    private static var pressDelay: Double { 0.1 }

    // MARK: Raw touches

    /// Puts a finger down. Times are in seconds on any clock, the same one for all touch calls and `advance`.
    public func touchBegan(at point: CGPoint, time: Double) {
        finishStarting()
        guard touch == nil else { return }
        beginInput()
        defer { endInput() }
        editing.isCopiedNew = false
        advance(to: time)
        let all = interactions(at: point).compactMap { hit in
            let interaction = hit.interaction
            return node(where: { $0.interaction === interaction }).map { (interaction, $0.node.id) as TouchTracker.Target } }
        let targets = all.filter { !$0.interaction.isSimultaneous }
        var stopped = false
        if let coasting, targets.contains(where: { $0.node == coasting.node }) { self.coasting = nil; stopped = true; settle(coasting.node, .zero) }
        touch = TouchTracker(point, time, targets, stoppedScrolling: stopped)
        if !stopped {
            touch?.watching = targets.map(\.interaction).filter { $0.onTouch != nil && $0.isEnabled }
            touch?.watching.forEach { $0.onTouch?(true) }
        }
        touch?.sides = stopped ? [] : all.enumerated().filter { $1.interaction.isSimultaneous && $1.interaction.isEnabled }.map { index, side in
            SideTouch(side.interaction, side.node, around: Set(all[index...].filter { $0.interaction.onScroll != nil }.map(\.node)))
        }
        if let open = openRow, place(ofNode: open.node) == nil { openRow = nil }
        if let open = openRow, !targets.contains(where: { $0.interaction.isSwipeButton }) {
            // The row itself can still be moved on. Any other touch only closes it.
            if targets.contains(where: { $0.node == open.node }) { return }
            touch?.phase = .spent
            touch?.sides = []
            closeRow()
            return settleTree()
        }
        if !targets.contains(where: { $0.interaction.onScroll != nil }) { showPress() }
        moveSides(time)
        // A drag without a minimum distance starts as the finger comes down, unless a button inside the view takes the touch.
        for (interaction, _) in targets where interaction.isEnabled {
            if interaction.onTap != nil || interaction.onLongPress != nil || interaction.text != nil || interaction.onSlide != nil { break }
            guard let drag = interaction.drag else { continue }
            if drag.minimumDistance == 0, interaction.endOfPress == nil { touchMoved(at: point, time: time) }
            break
        }
    }
    public func touchMoved(at point: CGPoint, time: Double) {
        guard let touch else { return }
        beginInput()
        defer { endInput() }
        advance(to: time)
        let previous = touch.location
        touch.samples.append((time, point))
        if touch.samples.count > 60 { touch.samples.removeFirst(30) }
        var step = CGSize(width: point.x - previous.x, height: point.y - previous.y)
        if case .pending = touch.phase {
            decide(touch, time)
            // The movement that decided it counts too.
            step = touch.translation
            // Scrolling begins where the finger was told from a tap. Measured on a wheel and a row of cards
            // in test-apps/10-calendar-swiftui and 13-grids-swiftui, which stay 10 points behind the finger.
            if case .scrolling = touch.phase {
                let part = max(1 - Self.slop / max(hypot(step.width, step.height), 1), 0)
                step = CGSize(width: step.width * part, height: step.height * part)
            }
        }
        moveSides(time)
        if case .scrolling(let id) = touch.phase, !environment.usesGlass { endSides(inside: id, touch, time) }
        switch touch.phase {
        case .pending, .spent: break
        case .dragging(let handler, let origin): handler.changed(dragPoint(touch, time), origin)
        case .scrolling(let id):
            // The finger has reached the keyboard.
            if interaction(id)?.keyboardGoes == .whenReached, editing.coveredHeight > 0, point.y > size.height - editing.coveredHeight { editing.focus(nil) }
            scroll(touch, id, step); showScrollBars(id, at: time)
        case .carrying: carry(to: point)
        case .sliding(let id): slide(id, point)
        }
        settleTree()
    }
    /// Fingers and their momentum move the content by whole pixels, so that what was drawn for it stays sharp and can be used again.
    private func onPixel(_ value: CGFloat) -> CGFloat { (value * environment.displayScale).rounded() / environment.displayScale }
    /// The step that ends on a whole pixel, away from the ends of the content.
    private func wholeStep(_ step: CGFloat, _ position: CGFloat, _ limit: CGFloat) -> CGFloat {
        let new = position - step
        return new > 0 && new < limit ? position - min(max(onPixel(new), 0), limit) : step
    }
    /// Moves a scroll view with the finger. What goes past its end stretches it instead.
    private func scroll(_ touch: TouchTracker, _ id: Int, _ step: CGSize) {
        guard let (node, _) = node(where: { $0.id == id }), let target = node.interaction else { return }
        func split(_ step: CGFloat, _ stretch: inout CGFloat, _ rest: inout CGFloat, _ position: CGFloat, _ limit: CGFloat) -> CGFloat {
            var step = step + rest
            rest = 0
            if stretch != 0 {
                let new = stretch + step
                if (new > 0) == (stretch > 0) { stretch = new; return 0 }
                (stretch, step) = (0, new)
            }
            let whole = wholeStep(step, position, limit)
            rest = step - whole
            let new = position - whole, reached = min(max(new, 0), limit)
            stretch = reached - new
            return position - reached
        }
        var part = CGSize.zero, step = step
        if target.locksAxis {
            let isHorizontal = touch.scrollsHorizontally ?? (abs(touch.translation.width) > abs(touch.translation.height))
            touch.scrollsHorizontally = isHorizontal
            if isHorizontal { step.height = 0 } else { step.width = 0 }
        }
        if target.onStretch == nil { part = step } else {
            if target.scrollAxes.contains(.vertical) { part.height = split(step.height, &touch.stretch.height, &touch.rest.height, target.scrollPosition.y, target.scrollLimit.y) }
            if target.scrollAxes.contains(.horizontal) {
                let sign: CGFloat = target.isRightToLeft ? -1 : 1
                touch.stretch.width *= sign
                part.width = sign * split(sign * step.width, &touch.stretch.width, &touch.rest.width, target.scrollPosition.x, target.scrollLimit.x)
                touch.stretch.width *= sign
            }
            let pulled = touch.pulled(node.frame.size, free: target.freePull)
            target.onStretch?(CGSize(width: onPixel(pulled.width), height: onPixel(pulled.height)))
            // It refreshes while the finger still pulls, and once per touch.
            if !touch.hasRefreshed, pulled.height >= RefreshPull.start, target.onRefresh?() == true { touch.hasRefreshed = true }
        }
        if part != .zero { target.onScroll?(part, false) }
    }
    /// Room was made above the content of a scroll view, or taken away if negative. False unless a finger pulls it down: then the
    /// content stays where it is.
    func keepPlace(of id: Int, room: CGFloat) -> Bool {
        guard let touch, case .scrolling(id) = touch.phase, touch.stretch.height > 0, let node = node(where: { $0.id == id })?.node, let interaction = interaction(id) else { return false }
        // The room met no resistance when it opened, so the finger is as far from its end as before. It may be in the layout already,
        // so `freePull` doesn't tell.
        var pulled = touch.pulled(node.frame.size, free: max(room, 0))
        touch.stretch.height = max(touch.stretch.height - room, 0)
        pulled.height = max(pulled.height - room, 0)
        interaction.onStretch?(CGSize(width: onPixel(pulled.width), height: onPixel(pulled.height)))
        return true
    }
    public func touchEnded(at point: CGPoint, time: Double) {
        guard let touch else { return }
        beginInput()
        defer { endInput() }
        if point != touch.location { touchMoved(at: point, time: time) } else { advance(to: time) }
        self.touch = nil
        touch.endRest()
        stopWatching(touch)
        let velocity = touch.velocity(at: time)
        defer { editing.endCopy() }
        // The gestures next to others come first, as measured with the page `gestures-nested` of test-apps/29-used-swiftui.
        if !touch.sides.isEmpty { end(touch.sides, touch, time) }
        switch touch.phase {
        case .pending:
            if let held = touch.held { held.endOfPress?(); release(touch, at: time); break }
            if touch.stoppedScrolling { release(touch, at: time); break }
            if openRow != nil, !touch.targets.contains(where: { $0.interaction.isSwipeButton }) { closeRow(); release(touch, at: time); break }
            if touch.pressed == nil { showPress(of: touch) }
            tap(touch, time)
            release(touch, at: time + (time - touch.startTime < 0.1 ? 0.1 : 0))
        case .dragging(let handler, let origin): handler.ended(dragPoint(touch, time), origin)
        case .scrolling(let id):
            guard let target = interaction(id) else { break }
            let axes = touch.scrollsHorizontally.map { $0 ? .horizontal : .vertical } ?? target.scrollAxes, velocity = CGSize(width: axes.contains(.horizontal) ? velocity.width : 0, height: axes.contains(.vertical) ? velocity.height : 0)
            let isFast = hypot(velocity.width, velocity.height) > 50 && touch.stretch == .zero
            if target.settlesOnTargets || !isFast {
                settle(id, isFast ? CGSize(width: Deceleration.distance(velocity.width), height: Deceleration.distance(velocity.height)) : .zero)
            } else {
                target.onScrollPhase?(.decelerating)
                coasting = Coasting(node: id, velocity: velocity, start: time)
            }
        case .sliding: release(touch, at: time)
        case .carrying: drop()
        case .spent: break
        }
        settleTree()
    }
    public func touchCancelled() {
        guard let touch else { return }
        beginInput()
        defer { endInput() }
        self.touch = nil
        touch.endRest()
        stopWatching(touch)
        for side in touch.sides { side.cancelled() }
        touch.pressed?.onPress?(false)
        if case .pending = touch.phase { touch.held?.endOfPress?() }
        if case .dragging(let handler, _) = touch.phase { handler.cancelled() }
        if case .scrolling(let id) = touch.phase { settle(id, .zero) }
        if case .carrying = touch.phase { cancelDrag() }
        settleTree()
    }
    /// Moves long presses, highlights and coasting scroll views on. Call it before each frame.
    public func advance(to time: Double) {
        beginInput()
        defer { endInput() }
        if let touch, case .scrolling(let id) = touch.phase { showScrollBars(id, at: time) } else if let coasting { showScrollBars(coasting.node, at: time) } else if scrollBars.advance(to: time) { layoutAgain() }
        if let waiting = waitingTap, time >= waiting.until { waitingTap = nil; waiting.action() }
        if let (interaction, end) = releasing, time >= end { releasing = nil; interaction.onPress?(false) }
        advanceTouch(to: time)
        forOtherTouches { advanceTouch(to: time) }
        advanceCoasting(to: time)
        scrollWhileCarrying(at: time)
        advanceValues(to: time)
        settleTree()
    }
    private func advanceTouch(to time: Double) {
        if let touch { for side in touch.sides { side.advanced(time - touch.startTime) } }
        if let touch, case .pending = touch.phase {
            let held = time - touch.startTime
            if touch.pressed == nil, held >= Self.pressDelay, !touch.stoppedScrolling { showPress() }
            let target = touch.held == nil && !touch.hasStrayed ? touch.targets.first { $0.interaction.isEnabled && $0.interaction.onLongPress != nil }?.interaction : nil
            if touch.resting == nil, held >= Self.pressDelay, !touch.stoppedScrolling, let target, target.onRest != nil { touch.resting = target; target.onRest?(true) }
            if let target, held >= target.longPressDuration {
                if target.endOfPress != nil { touch.held = target } else { touch.phase = .spent }
                target.onLongPress?()
                touch.endRest()
                if touch.held == nil { release(touch, at: time) }
            }
        }
    }
    private func advanceCoasting(to time: Double) {
        if let moving = coasting, let bounce = moving.bounce {
            // A critically damped spring that starts at the end of the content.
            let t = max(time - bounce.start, 0), rate = 12.0, factor = t * exp(-rate * t)
            let isOver = t > 0.1 && hypot(bounce.velocity.width, bounce.velocity.height) * factor < 0.3
            interaction(moving.node)?.onStretch?(isOver ? .zero : CGSize(width: onPixel(bounce.velocity.width * factor), height: onPixel(bounce.velocity.height * factor)))
            if isOver { coasting = nil }
        } else if var moving = coasting {
            let elapsed = max(time - moving.start, 0)
            let total = CGSize(width: Deceleration.distance(moving.velocity.width, after: elapsed), height: Deceleration.distance(moving.velocity.height, after: elapsed))
            let speed = Deceleration.velocity(hypot(moving.velocity.width, moving.velocity.height), after: elapsed)
            let before = node(where: { $0.id == moving.node })?.node.interaction
            var step = CGSize(width: total.width - moving.travelled.width, height: total.height - moving.travelled.height)
            if let before {
                let sign: CGFloat = before.isRightToLeft ? -1 : 1
                step.width = sign * wholeStep(sign * step.width, before.scrollPosition.x, before.scrollLimit.x)
                step.height = wholeStep(step.height, before.scrollPosition.y, before.scrollLimit.y)
                if step != .zero { before.onScroll?(step, false) }
            }
            moving.travelled = CGSize(width: moving.travelled.width + step.width, height: moving.travelled.height + step.height)
            coasting = moving
            settleTree()
            // Nothing scrolled means that an end is reached.
            let isAtEnd = step != .zero && interaction(moving.node) === before
            if speed < 10 || before == nil || isAtEnd {
                coasting = nil
                settle(moving.node, .zero)
                if isAtEnd, before?.onStretch != nil, speed > 100 {
                    moving.bounce = (CGSize(width: Deceleration.velocity(moving.velocity.width, after: elapsed), height: Deceleration.velocity(moving.velocity.height, after: elapsed)), time)
                    coasting = moving
                }
            }
        }
    }
    /// Whether `advance` has something to do as time passes, even when no more input comes.
    public var isAdvancing: Bool { coasting != nil || waitingTap != nil || scrollBars.isShown && touch == nil || dragSession != nil || releasing != nil || pendingLongPress || isPlayingValues }
    private var pendingLongPress: Bool { ([touch].compactMap { $0 } + fingers.otherTouches).contains(where: isWaiting) }
    private func isWaiting(_ touch: TouchTracker) -> Bool {
        if touch.sides.contains(where: \.waitsForPress) { return true }
        guard case .pending = touch.phase else { return false }
        return touch.pressed == nil || (touch.held == nil && !touch.hasStrayed && touch.targets.contains { $0.interaction.onLongPress != nil })
    }

    func closeRow() {
        let row = openRow
        openRow = nil
        row?.close()
    }

    // MARK: Gestures next to others

    private func moveSides(_ time: Double) {
        guard let touch, !touch.sides.isEmpty else { return }
        let point = dragPoint(touch, time)
        for side in touch.sides { side.moved(point, place(ofNode: side.node)?.origin ?? .zero, slop: Self.slop) }
    }
    /// The drags inside a scroll view that has begun to move.
    private func endSides(inside id: Int, _ touch: TouchTracker, _ time: Double) {
        for side in touch.sides where side.interaction.drag != nil && side.around.contains(id) { side.stop(dragPoint(touch, time), place(ofNode: side.node)?.origin ?? .zero) }
    }
    private func end(_ sides: [SideTouch], _ touch: TouchTracker, _ time: Double) {
        let point = dragPoint(touch, time)
        for side in sides {
            let origin = place(ofNode: side.node)?.origin ?? .zero
            guard side.ended(point, origin) else { continue }
            if side.interaction.tapCount > 1 {
                let count = sideTaps[side.node].map { time - $0.time < 0.35 ? $0.count + 1 : 1 } ?? 1
                sideTaps[side.node] = count < side.interaction.tapCount ? (time, count) : nil
                if count < side.interaction.tapCount { continue }
            }
            side.tap(at: point.location, origin)
        }
    }

    // MARK: Steps

    private func settleTree() { update() }
    private func stopWatching(_ touch: TouchTracker) {
        let all = touch.watching
        touch.watching = []
        all.forEach { $0.onTouch?(false) }
    }
    private func interaction(_ id: Int) -> Interaction? { node(where: { $0.id == id })?.node.interaction }
    private func dragPoint(_ touch: TouchTracker, _ time: Double) -> DragPoint {
        DragPoint(start: touch.start, location: touch.location, velocity: touch.velocity(at: time), time: Date())
    }
    private func showPress(of released: TouchTracker? = nil) {
        guard let touch = released ?? touch, touch.pressed == nil, let target = touch.targets.first(where: { $0.interaction.onTap != nil || $0.interaction.onLongPress != nil || $0.interaction.onSlide != nil })?.interaction, target.isEnabled else { return }
        if touch.hasStrayed, target.onLongPress != nil, target.onTap == nil { return }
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
    private func decide(_ touch: TouchTracker, _ time: Double) {
        let moved = touch.translation, distance = hypot(moved.width, moved.height), isHorizontal = abs(moved.width) > abs(moved.height)
        func choose(_ phase: TouchTracker.Phase) {
            touch.phase = phase
            touch.endRest()
            if case .scrolling = phase { stopWatching(touch) }
            touch.pressed?.onPress?(false)
            touch.pressed = nil
        }
        if distance > Self.slop, touch.held == nil, lift(touch, at: time) { return choose(.carrying) }
        for (index, (interaction, id)) in touch.targets.enumerated() where interaction.isEnabled {
            if let held = touch.held, held !== interaction { continue }
            // A scroll view around it starts earlier than a drag that waits for more, however large the steps of the finger are.
            let comesLate = interaction.drag.map { $0.minimumDistance > Self.slop } == true && touch.held == nil && touch.targets[(index + 1)...].contains {
                $0.interaction.isEnabled && $0.interaction.onScroll != nil && $0.interaction.scrollAxes.contains(isHorizontal ? .horizontal : .vertical) }
            if let drag = interaction.drag, !comesLate, distance >= drag.minimumDistance, interaction.endOfPress == nil || touch.held === interaction {
                return choose(.dragging(drag, origin: node(where: { $0.id == id })?.origin ?? .zero))
            }
            guard distance > Self.slop, touch.held == nil else { continue }
            if let goBack = interaction.goBack, isHorizontal, environment.layoutDirection == .rightToLeft ? touch.start.x > size.width - 24 && moved.width < 0 : touch.start.x < 24 && moved.width > 0 { return choose(.dragging(goBack, origin: .zero)) }
            // Pulled down at its top, the content of a sheet moves the sheet.
            if interaction.onScroll != nil, !isHorizontal, interaction.scrollPosition.y <= 0, touch.targets.contains(where: { $0.interaction.pull != nil && (moved.height > 0 || $0.interaction.pullsBothWays) }) { continue }
            if let pull = interaction.pull, !isHorizontal, moved.height > 0 || interaction.pullsBothWays { return choose(.dragging(pull, origin: .zero)) }
            // The handle stays pressed while it moves.
            if interaction.onSlide != nil { showPress(); touch.phase = .sliding(node: id); return }
            if interaction.onScroll != nil, interaction.scrollAxes.contains(isHorizontal ? .horizontal : .vertical) {
                // On iOS 27 a drag next to others that is under way inside of the scroll view keeps it still. Before, scrolling ends the drag.
                let inner = touch.sides.filter { $0.around.contains(id) }
                if environment.usesGlass, inner.contains(where: { $0.drags(after: distance) }) { continue }
                if interaction.keyboardGoes == .atOnce { editing.focus(nil) }
                closeRow()
                // One finger is enough to scroll it.
                if fingers.otherTouches.contains(where: { if case .scrolling(id) = $0.phase { true } else { false } }) { return choose(.spent) }
                return choose(.scrolling(node: id))
            }
            if let swipe = interaction.swipe, isHorizontal, swipe.canMove(moved.width < 0 ? -1 : 1) { return choose(.dragging(swipe.handler, origin: .zero)) }
        }
        let press = touch.targets.first { $0.interaction.isEnabled && $0.interaction.onLongPress != nil }?.interaction
        if distance > press?.longPressDistance ?? Self.slop, touch.held == nil, !touch.hasStrayed {
            touch.hasStrayed = true
            touch.endRest()
            if let press, touch.pressed === press { touch.pressed = nil; press.onPress?(false) }
        }
    }
    private func slide(_ id: Int, _ point: CGPoint) {
        guard let (node, origin) = node(where: { $0.id == id }), node.frame.width > 0 else { return }
        node.interaction?.onSlide?(min(max((point.x - origin.x) / node.frame.width, 0), 1))
    }
    /// Lets a scroll view travel the rest of its way and stop on a target, a page or a full title.
    private func settle(_ id: Int, _ rest: CGSize) {
        // Cards and pages snap as recorded in test-apps/13-grids-swiftui.
        withAnimation(interaction(id)?.settlesOnTargets == true ? .snap : .smooth) { interaction(id)?.onScroll?(rest, true) }
        withAnimation(.smooth) { interaction(id)?.onStretch?(.zero) }
    }
    private func tap(_ touch: TouchTracker, _ time: Double) {
        // A single tap waits while a view further in could still get its second one.
        var waits = false
        func act(_ interaction: Interaction, _ id: Int, waits: Bool, _ action: @escaping () -> Void) {
            let place = node(where: { $0.id == id }).map { (touch.location, touch.location - $0.origin) }
            let run = { interaction.tapPlace = place; action(); interaction.tapPlace = nil }
            if waits { waitingTap = (time + 0.35, run) } else { run() }
        }
        for (index, (interaction, id)) in touch.targets.enumerated() {
            guard interaction.onTap != nil || interaction.text != nil || interaction.onSlide != nil else { continue }
            if interaction.tapCount > 1 {
                let count = lastTap.map { $0.node == id && time - $0.time < 0.35 ? $0.count + 1 : 1 } ?? 1
                lastTap = (id, time, count)
                // Until there are enough taps, a view further out can react to a single one.
                if count < interaction.tapCount {
                    guard interaction.isEnabled else { continue }
                    if let fewer = interaction.fewerTaps.first(where: { $0.count == count }) { return act(interaction, id, waits: fewer.waits || !environment.usesGlass, fewer.action) }
                    waits = true
                    continue
                }
                if interaction.fewerTaps.contains(where: { !$0.waits }) { waitingTap?.action() }
                (lastTap, waitingTap) = (nil, nil)
            } else if interaction.isTapGesture, interaction.isEnabled, let (outer, outerID) = touch.targets[(index + 1)...].first(where: { $0.interaction.tapCount > 1 && $0.interaction.isEnabled }), let onTap = interaction.onTap {
                // A double tap further out comes before the single one in here.
                let count = lastTap.map { $0.node == outerID && time - $0.time < 0.35 ? $0.count + 1 : 1 } ?? 1
                guard count >= outer.tapCount, let all = outer.onTap else { lastTap = (outerID, time, count); return act(interaction, id, waits: true, onTap) }
                (lastTap, waitingTap) = (nil, nil)
                return act(outer, outerID, waits: false, all)
            }
            guard interaction.isEnabled else { return }
            // Letting go well outside the view is not a tap.
            if let (node, origin) = node(where: { $0.id == id }), !CGRect(origin: origin, size: node.frame.size).insetBy(dx: -30, dy: -30).contains(touch.location), touch.location != touch.start { return }
            if let text = interaction.text, let place = place(of: interaction) {
                let count = lastTap.map { $0.node == id && time - $0.time < 0.35 ? $0.count + 1 : 1 } ?? 1
                lastTap = (id, time, count)
                editing.tap(text, at: CGPoint(x: touch.location.x - place.x, y: touch.location.y - place.y), count: count)
            }
            if interaction.onSlide != nil { slide(id, touch.location) }
            if let onTap = interaction.onTap { act(interaction, id, waits: waits && interaction.text == nil && interaction.onSlide == nil, onTap) }
            if interaction.isSwipeButton { openRow = nil }
            return
        }
    }
    func place(of interaction: Interaction) -> CGPoint? { node(where: { $0.interaction === interaction })?.origin }
    func place(ofNode id: Int) -> (node: RenderNode, origin: CGPoint)? { node(where: { $0.id == id }) }
    func place(where matches: (RenderNode) -> Bool) -> (node: RenderNode, origin: CGPoint)? { node(where: matches) }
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
