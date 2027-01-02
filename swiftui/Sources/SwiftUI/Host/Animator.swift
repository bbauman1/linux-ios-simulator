import Foundation

/// Plays the changes between the drawings of a `ViewHost`. The view tree always holds the final
/// state, which is what input and accessibility use. Only the drawing passes through here.
///
/// Every change of a number adds the distance that is still to go, which its animation then takes
/// away. A change that interrupts another one therefore continues smoothly from where things are.
@_spi(Host) @MainActor public final class Animator {
    private struct Motion {
        var delta: [Double]
        let animation: Animation, start: Double
        var isForever: Bool { animation.duration == .infinity }
        func remaining(_ time: Double) -> Double { 1 - animation.progress(at: time - start) }
        func isOver(_ time: Double) -> Bool { time - start >= animation.duration }
    }
    /// How far a node is away: 0 in place, 1 gone.
    private struct Presence {
        var target = 0.0, parts: [TransitionPart] = [], motions: [Motion] = []
        init(target: Double = 0, parts: [TransitionPart] = []) { (self.target, self.parts) = (target, parts) }
        /// How far a menu was from its way when another change interrupted it.
        var fall = 0.0
        private var from = 0.0, start = 0.0
        /// How far away a part is that has an animation of its own.
        func value(_ time: Double, in animation: Animation) -> Double { target + (from - target) * (1 - animation.progress(at: time - start)) }
        /// Makes the change last until the parts with their own animations have arrived too.
        mutating func waitForParts() {
            for case .timed(_, let animation) in parts { motions.append(Motion(delta: [0], animation: animation, start: start)) }
        }
        func value(_ time: Double) -> Double { motions.reduce(target) { $0 + $1.delta[0] * $1.remaining(time) } }
        mutating func move(to new: Double, from old: Double, _ animation: Animation, _ time: Double) {
            fall = drop(time)
            (target, from, start) = (new, old, time)
            motions = [Motion(delta: [old - new], animation: animation, start: time)]
            waitForParts()
        }
        /// How many points a menu on glass hangs away from the straight way between its button and its place.
        func drop(_ time: Double) -> Double {
            guard let motion = motions.first else { return 0 }
            let now = time - motion.start, end = min(max((motion.animation.duration - now) / 0.15, 0), 1), rest = fall * (1 + 30 * now) * exp(-30 * now)
            for case .drop(_, let height, _, let isLeaving) in parts { return (rest + Animator.drop(height: height, isLeaving: isLeaving, after: now)) * end }
            return 0
        }
    }
    /// How many points a menu on glass hangs away from the straight way between its button and its place. Measured on iOS 27.2
    /// from the recordings of test-apps/09-menus-swiftui: a second spring takes it back a little later than the first one moves it.
    private nonisolated static func drop(height: CGFloat, isLeaving: Bool, after time: Double) -> Double {
        func spring(_ speed: Double, _ damping: Double, _ t: Double) -> Double {
            guard t > 0 else { return 0 }
            guard damping < 1 else { return 1 - (1 + speed * t) * exp(-speed * t) }
            let turn = speed * (1 - damping * damping).squareRoot()
            return 1 - exp(-damping * speed * t) * (cos(turn * t) + damping * speed / turn * sin(turn * t))
        }
        if isLeaving { return 2 * min(height, 400) * (spring(32.5, 1, time) - spring(28.2, 1, time - 0.002)) }
        return min(17 + 0.226 * height, 100) * (spring(16.7, 0.76, time) - spring(16.1, 0.69, time - 0.165))
    }
    /// The effects on a symbol, and the one that it replaces.
    private struct SymbolState {
        var look: SymbolLook, clocks: [SymbolClock], old: SymbolLook?, since = 0.0
        init?(_ node: RenderNode, at time: Double) {
            guard let look = Self.look(node) else { return nil }
            (self.look, clocks) = (look, look.drawing.effects.map { SymbolClock($0, isNew: true, at: time) })
        }
        /// Nil for symbols that never move.
        private static func look(_ node: RenderNode) -> SymbolLook? {
            guard case .image(let source, let drawing) = node.content, case .system = source, drawing.swap != nil || !drawing.effects.isEmpty else { return nil }
            return SymbolLook(source: source, drawing: drawing, size: node.frame.size)
        }
        private static func name(_ look: SymbolLook) -> String { if case .system(let request) = look.source { request.name } else { "" } }
        static func update(_ state: inout SymbolState?, _ node: RenderNode, at time: Double) {
            guard var new = state, let look = look(node) else { state = SymbolState(node, at: time); return }
            if look.drawing.swap != nil, name(look) != name(new.look) { (new.old, new.since) = (new.look, time) }
            new.look = look
            for (index, play) in look.drawing.effects.enumerated() {
                if index < new.clocks.count { new.clocks[index].update(play, at: time) } else { new.clocks.append(SymbolClock(play, isNew: false, at: time)) }
            }
            new.clocks.removeLast(new.clocks.count - look.drawing.effects.count)
            state = new
        }
        /// When nothing moves any more, at the latest.
        var end: Double {
            let swap = old == nil ? -.infinity : since + 0.8 / (look.drawing.swap?.speed ?? 1)
            return zip(look.drawing.effects, clocks).reduce(swap) { max($0, $1.1.end($1.0)) }
        }
        func show(_ node: inout RenderNode, at time: Double) {
            guard case .image(let source, var drawing) = node.content else { return }
            drawing.moment = SymbolMoment(plays: zip(drawing.effects, clocks).compactMap { $1.now($0, time) }, old: old.map { [$0] } ?? [], since: time - since)
            node.content = .image(source, drawing)
        }
    }
    private final class Snapshot { let node: RenderNode; init(_ node: RenderNode) { self.node = node } }
    /// An object, because there is one for each node, and every drawing looks at all of them.
    private final class Record {
        var numbers: [Double], shape: [Int]
        var motions: [Motion] = []
        var presence: Presence
        /// What a covered node looked like, while it is still moving away.
        var snapshot: Snapshot?
        var isLeftOut = false, isSpoke = false
        /// The last change in a container that made this piece of glass swell.
        var swells = 0
        var symbol: SymbolState?, symbolMoves = false
        init(numbers: [Double], shape: [Int], presence: Presence = Presence()) { (self.numbers, self.shape, self.presence) = (numbers, shape, presence) }
        func updateSymbol(_ node: RenderNode, at time: Double) {
            guard case .image = node.content else { if symbol != nil { (symbol, symbolMoves) = (nil, false) }; return }
            SymbolState.update(&symbol, node, at: time)
            symbolMoves = symbol.map { $0.end > time } ?? false
        }
    }
    /// A removed node on its way out, drawn after the sibling it followed.
    private struct Ghost { var node: RenderNode, after: Int?, presence: Presence }

    private var records: [Int: Record] = [:]
    private var ghosts: [Int: [Ghost]] = [:]
    private var tree: RenderNode?
    /// How many pages of navigation stacks are drawn. More than one means that a finger moves one.
    private var pages = 0
    public init() {}

    /// Takes the next drawing. `animation` is the host's animation for the changes in it.
    public func update(_ new: RenderNode, animation: Animation?, at time: Double) {
        for step in new.earlier { take(step.tree, animation: step.animation, at: time) }
        take(new, animation: animation, at: time)
    }
    private func take(_ new: RenderNode, animation: Animation?, at time: Double) {
        prune(time)
        guard let old = tree else {
            tree = new
            add(new, time)
            pages = 1
            return
        }
        var ids = Set<Int>()
        var removals: [Int: [TransitionPart]] = [:], glassRemovals: [Int: [TransitionPart]] = [:]
        pages = 0
        func collect(_ node: RenderNode) { ids.insert(node.id); if node.barElement == .page, !node.children.isEmpty { pages += 1 }; if let removal = node.childRemoval { removals[node.id] = removal }; glassRemovals.merge(node.glassRemovals) { $1 }; if node.isDrawing { return }; node.children.forEach(collect); node.mask?.forEach(collect) }
        collect(new)
        let known = Set(records.keys)
        let twins = Twins(old: old, new: new, ids: ids, known: known)
        var childAnimations: [Int: Animation?] = [:]

        let own = new.ownAnimations
        func visit(_ node: RenderNode, inherited: Animation?, isInPlace: Bool, base: Animation?, isOwn: Bool = false) {
            var (inherited, base, isOwn) = (inherited, base, isOwn)
            if !isOwn, !own.isEmpty, let animation = own[node.id] { (inherited, base, isOwn) = (animation, animation, true) }
            let current = node.animation.resolve(inherited: inherited, host: base)
            let inner = node.resetsAnimation ? base : current
            childAnimations[node.id] = .some(inner)
            var childrenInPlace = true
            let (numbers, shape) = NodeNumbers.read(node)
            if let record = records[node.id] {
                let wasCovered = record.presence.target == 1
                change(record, numbers, shape, current, time)
                record.updateSymbol(node, at: time)
                if let parts = glassRemovals[node.id], case .swell(let count) = parts.first, record.swells != count {
                    record.swells = count
                    if let current, node.covered == nil, record.presence.motions.isEmpty {
                        record.presence.parts = parts
                        record.presence.move(to: 0, from: 1, current == .glass ? .linear(duration: 0.3) : current, time)
                    }
                }
                if let parts = node.covered, !wasCovered {
                    if let current, let old = find(node.id, in: old) {
                        let from = record.presence.value(time)
                        record.snapshot = Snapshot(present(old, time, applyingPresence: false))
                        record.presence.parts = parts
                        record.presence.move(to: 1, from: from, current, time)
                    } else { record.presence = Presence(target: 1, parts: parts) }
                } else if node.covered == nil, wasCovered {
                    let from = record.presence.value(time)
                    if let current { record.presence.move(to: 0, from: from, current, time) } else { record.presence = Presence() }
                    record.snapshot = nil
                }
                // Rows that come near the screen again are not new.
                if wasCovered || node.covered != nil || record.isLeftOut { childrenInPlace = false }
                (record.isLeftOut, record.isSpoke) = (node.isLeftOut, node.spoke != nil)
            } else if let start = node.cameFrom {
                var before = numbers
                (before[0], before[1]) = (Double(start.x), Double(start.y))
                let record = Record(numbers: before, shape: shape)
                record.updateSymbol(node, at: time)
                change(record, numbers, shape, current, time)
                records[node.id] = record
                childrenInPlace = false
            } else {
                let record = Record(numbers: numbers, shape: shape)
                record.updateSymbol(node, at: time)
                let isAllNew = !contains(node, anyOf: known)
                let goesInside = isInPlace && isAllNew && Self.transition(of: node)?.goesInside == true
                if goesInside {} else if isInPlace, isAllNew, let transition = Self.transition(of: node), let animation = transition.animation(leaving: false, in: current), !transition.insertion.isEmpty {
                    record.presence.parts = transition.insertion
                    // A view that comes back while it is leaving starts where it is.
                    let from = removeGhost(node.id, time) ?? 1
                    record.presence.move(to: 0, from: from, animation, time)
                }
                if let parts = node.covered { record.presence = Presence(target: 1, parts: parts) }
                (record.isLeftOut, record.isSpoke) = (node.isLeftOut, node.spoke != nil)
                childrenInPlace = !isAllNew || goesInside
                if let animation = current, let start = twins.starts[node.id] {
                    // The same content goes on from how the old view looks. Other content grows out of its place.
                    record.presence = Presence()
                    switch start {
                    case .same(let twin, let shift):
                        var look = present(twin, time, applyingPresence: false)
                        look.frame.origin = CGPoint(x: look.frame.minX + shift.width, y: look.frame.minY + shift.height)
                        let from = NodeNumbers.read(look).0
                        if from.count == numbers.count { record.motions = [Motion(delta: zip(from, numbers).map { $0 - $1 }, animation: animation, start: time)] }
                    case .other(let parts):
                        record.presence.parts = parts
                        record.presence.move(to: 0, from: 1, animation, time)
                    case .around: break
                    }
                }
                records[node.id] = record
            }
            if node.isDrawing { return }
            for child in node.children { visit(child, inherited: inner, isInPlace: childrenInPlace, base: base, isOwn: isOwn) }
            for child in node.mask ?? [] { visit(child, inherited: inner, isInPlace: false, base: base, isOwn: isOwn) }
        }
        // Removed nodes are found in the old tree, and drawn as they look right now.
        var leaving: [(parent: Int, ghost: Ghost, transition: NodeTransition)] = []
        func findRemoved(_ node: RenderNode) {
            if node.isDrawing { return }
            var previous: Int?
            for child in node.children {
                if ids.contains(child.id) { previous = child.id; findRemoved(child); continue }
                if contains(child, anyOf: ids) { findRemoved(child); continue }
                leave(child, from: node, after: previous, movedBy: .zero)
            }
        }
        func leave(_ child: RenderNode, from node: RenderNode, after previous: Int?, movedBy shift: CGPoint) {
                let presence = records[child.id]?.presence ?? Presence()
                // A spinner's spokes keep their own strength in the picture, because they go on turning.
                var look = spun(present(child, time, applyingPresence: false), time, back: true)
                look.frame.origin = CGPoint(x: look.frame.minX + shift.x, y: look.frame.minY + shift.y)
                var transition = Self.transition(of: child)!
                if transition.goesInside {
                    for inner in child.children { leave(inner, from: node, after: previous, movedBy: look.frame.origin) }
                    return
                }
                if !glassRemovals.isEmpty, let parts = Self.glassPiece(in: child, where: { glassRemovals[$0.id] != nil }).flatMap({ glassRemovals[$0.id] }), !parts.isEmpty { transition.removal = parts }
                if let removal = removals[node.id] { transition.removal = removal }
                if let twin = twins.ends[child.id] { transition.removal = twin }
                // What was on the old glass lies on the new one, not below it.
                let isCarried = transition.removal.contains { if case .turnInto = $0 { true } else { false } }
                let last = isCarried ? find(node.id, in: new)?.children.last?.id : nil
                leaving.append((node.id, Ghost(node: look, after: last ?? previous, presence: presence), transition))
        }
        findRemoved(old)
        visit(new, inherited: animation, isInPlace: true, base: animation)
        for (parent, ghost, transition) in leaving {
            guard let inherited = childAnimations[parent], let animation = transition.animation(leaving: true, in: inherited), !transition.removal.isEmpty, records[parent]?.presence.target != 1, records[parent]?.isLeftOut != true else { continue }
            var ghost = ghost
            ghost.presence.move(to: 1, from: ghost.presence.value(time), animation, time)
            ghost.presence.parts = transition.removal
            ghost.presence.waitForParts()
            ghosts[parent, default: []].append(ghost)
        }
        for id in known where !ids.contains(id) { records[id] = nil; ghosts[id] = nil }
        tree = new
    }
    /// What to draw at a time, in the seconds that `update` used.
    public func frame(at time: Double) -> RenderNode {
        guard let tree else { return RenderNode(id: 0, frame: .zero) }
        prune(time)
        var result = isAnimating ? present(tree, time) : tree
        if pages > (isAnimating ? 0 : 1) { BarMotion.apply(to: &result, in: tree.frame.size) { records[$0].map { $0.presence.target == 0 && !$0.presence.motions.isEmpty } ?? false } }
        return result
    }
    /// Whether the drawing will still change by itself, as of the last call with a time.
    public var isAnimating: Bool { !ghosts.isEmpty || records.values.contains { !$0.motions.isEmpty || !$0.presence.motions.isEmpty || $0.symbolMoves || $0.isSpoke } }
    /// When the last animation that ends will have ended.
    public var end: Double {
        let motions = records.values.flatMap { $0.motions + $0.presence.motions } + ghosts.values.joined().flatMap(\.presence.motions)
        let symbols = records.values.compactMap { $0.symbolMoves ? $0.symbol?.end : nil }.filter { $0 < .infinity }
        return max(motions.filter { !$0.isForever }.map { $0.start + $0.animation.duration }.max() ?? 0, symbols.max() ?? 0)
    }

    /// Views that take over from one that goes, because both have the same `matchedGeometryEffect`.
    @MainActor private struct Twins {
        enum Start {
            /// Has the same content as an old node. Its parent has moved by this much.
            case same(RenderNode, CGSize)
            case other([TransitionPart])
            /// Lies around a view that has the same content, so it appears at once.
            case around
        }
        var starts: [Int: Start] = [:]
        /// How the old ones leave. Nothing means at once.
        var ends: [Int: [TransitionPart]] = [:]

        init(old: RenderNode, new: RenderNode, ids: Set<Int>, known: Set<Int>) {
            typealias Place = (node: RenderNode, origin: CGPoint, tops: [RenderNode])
            /// Finds named views in parts of the tree that only one of the two drawings has.
            func find(_ node: RenderNode, _ origin: CGPoint, _ tops: [RenderNode], _ others: Set<Int>, _ found: inout [MatchKey: Place]) {
                let place = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY), isOnly = !others.contains(node.id), tops = isOnly ? tops + [node] : []
                if isOnly, let key = node.match, found[key] == nil { found[key] = (node, origin, tops) }
                for child in node.children { find(child, place, tops, others, &found) }
            }
            guard Self.hasMatches(new), Self.hasMatches(old) else { return }
            var before: [MatchKey: Place] = [:], after: [MatchKey: Place] = [:]
            find(old, .zero, [], ids, &before)
            find(new, .zero, [], known, &after)
            for (key, new) in after {
                guard let old = before[key] else { continue }
                let shift = CGSize(width: old.origin.x - new.origin.x, height: old.origin.y - new.origin.y)
                func isChain(_ tops: [RenderNode]) -> Bool { tops.dropLast().allSatisfy { $0.children.count == 1 } }
                if isChain(old.tops), isChain(new.tops), Self.isAlike(old.node, new.node) {
                    for top in new.tops { starts[top.id] = .around }
                    pair(old.node, new.node, shift)
                    ends[old.tops[0].id] = []
                } else {
                    let a = old.node.frame.size, b = new.node.frame.size
                    let way = CGSize(width: new.node.frame.midX - old.node.frame.midX - shift.width, height: new.node.frame.midY - old.node.frame.midY - shift.height)
                    func parts(_ own: CGSize, _ other: CGSize, _ sign: CGFloat) -> [TransitionPart] {
                        [.scale(x: other.width / max(own.width, 1), y: other.height / max(own.height, 1), anchor: .center), .offset(CGSize(width: way.width * sign, height: way.height * sign)), .opacity]
                    }
                    starts[new.node.id] = .other(parts(b, a, -1))
                    if isChain(old.tops) { ends[old.tops[0].id] = parts(a, b, 1) }
                }
            }
        }
        private static func hasMatches(_ node: RenderNode) -> Bool { node.match != nil || !node.isDrawing && node.children.contains(where: hasMatches) }
        private static func isAlike(_ a: RenderNode, _ b: RenderNode) -> Bool {
            a.children.count == b.children.count && NodeNumbers.read(a).1 == NodeNumbers.read(b).1 && zip(a.children, b.children).allSatisfy(isAlike)
        }
        private mutating func pair(_ old: RenderNode, _ new: RenderNode, _ shift: CGSize) {
            starts[new.id] = .same(old, shift)
            for (a, b) in zip(old.children, new.children) { pair(a, b, .zero) }
        }
    }

    // MARK: Bookkeeping

    private func add(_ node: RenderNode, _ time: Double) {
        let (numbers, shape) = NodeNumbers.read(node)
        let record = Record(numbers: numbers, shape: shape, presence: Presence(target: node.covered == nil ? 0 : 1, parts: node.covered ?? []))
        (record.isLeftOut, record.isSpoke) = (node.isLeftOut, node.spoke != nil)
        record.updateSymbol(node, at: time)
        records[node.id] = record
        if node.isDrawing { return }
        node.children.forEach { add($0, time) }
        node.mask?.forEach { add($0, time) }
    }
    private func change(_ record: Record, _ numbers: [Double], _ shape: [Int], _ animation: Animation?, _ time: Double) {
        let isSameShape = record.shape == shape && record.numbers.count == numbers.count
        if isSameShape, record.numbers == numbers { return }
        if !isSameShape {
            // Different content cannot blend, but its place still can.
            for index in record.motions.indices { record.motions[index].delta = Array(record.motions[index].delta.prefix(NodeNumbers.common)) }
        }
        let count = isSameShape ? numbers.count : NodeNumbers.common
        let delta = (0..<count).map { record.numbers[$0] - numbers[$0] }
        if delta.contains(where: { abs($0) > 1e-9 }) {
            // A new value ends the endless animation of the old one.
            for index in record.motions.indices where record.motions[index].isForever {
                for n in delta.indices where abs(delta[n]) > 1e-9 && n < record.motions[index].delta.count { record.motions[index].delta[n] = 0 }
            }
            if let animation { record.motions.append(Motion(delta: delta, animation: animation, start: time)) } else {
                // Changed with an animation and set back without one, all at this moment: nothing has moved.
                for index in record.motions.indices where record.motions[index].start == time {
                    for n in delta.indices where n < record.motions[index].delta.count && abs(delta[n]) > 1e-9 && abs(delta[n] + record.motions[index].delta[n]) < 1e-9 { record.motions[index].delta[n] = 0 }
                }
            }
        }
        record.numbers = numbers
        record.shape = shape
    }
    private func prune(_ time: Double) {
        for record in records.values where record.symbolMoves && record.symbol!.end <= time {
            record.symbolMoves = false
            record.symbol!.old = nil
        }
        for record in records.values where !record.motions.isEmpty || !record.presence.motions.isEmpty {
            record.motions.removeAll { $0.isOver(time) || !$0.delta.contains { $0 != 0 } }
            let wasMoving = !record.presence.motions.isEmpty
            record.presence.motions.removeAll { $0.isOver(time) }
            // A transition's body that runs on the way also hears that the view has arrived, through its onChange.
            if wasMoving, record.presence.motions.isEmpty, record.presence.target == 0 {
                for case .blend(let blend) in record.presence.parts { _ = blend.onTheWay?.node(at: 0) }
            }
            if record.presence.motions.isEmpty { record.snapshot = nil }
        }
        for (id, list) in ghosts {
            let left = list.filter { !$0.presence.motions.allSatisfy { $0.isOver(time) } }
            ghosts[id] = left.isEmpty ? nil : left
        }
    }
    private func removeGhost(_ id: Int, _ time: Double) -> Double? {
        for (parent, list) in ghosts {
            guard let index = list.firstIndex(where: { $0.node.id == id }) else { continue }
            let value = list[index].presence.value(time)
            ghosts[parent]!.remove(at: index)
            if ghosts[parent]!.isEmpty { ghosts[parent] = nil }
            return value
        }
        return nil
    }
    private func contains(_ node: RenderNode, anyOf ids: Set<Int>) -> Bool { !node.isDrawing && node.children.contains { ids.contains($0.id) || contains($0, anyOf: ids) } }
    private func find(_ id: Int, in node: RenderNode) -> RenderNode? {
        if node.id == id { return node }
        if node.isDrawing { return nil }
        for child in node.children { if let found = find(id, in: child) { return found } }
        return nil
    }
    /// The transition of a view reaches through the modifiers around it.
    private static func transition(of node: RenderNode) -> NodeTransition? {
        var current = node
        while true {
            if let transition = current.transition { return transition }
            guard current.children.count == 1 else { return .standard }
            current = current.children[0]
        }
    }

    /// The view with the glass, below the modifiers around it. Stops at a transition that the app chose.
    private static func glassPiece(in node: RenderNode, where isPiece: (RenderNode) -> Bool) -> RenderNode? {
        if isPiece(node) { return node }
        guard node.transition?.isFromGlass != false, node.children.count == 1 || node.transition?.goesInside == false else { return nil }
        for child in node.children { if let piece = glassPiece(in: child, where: isPiece) { return piece } }
        return nil
    }
    /// Shows only the top of a panel. Its first child is the shadow, which shrinks along.
    /// Takes the open submenu out of a menu, with its place in the menu's own coordinates.
    private static func takeSubmenu(from node: inout RenderNode) -> RenderNode? {
        for i in node.children.indices {
            switch node.children[i].transition?.insertion.last {
            case .unroll?, .grow(_, isCentred: false)?: return node.children.remove(at: i)
            default: break
            }
            guard var found = takeSubmenu(from: &node.children[i]) else { continue }
            found.frame.origin.x += node.children[i].frame.minX
            found.frame.origin.y += node.children[i].frame.minY
            return found
        }
        return nil
    }
    private static func show(_ shown: CGFloat, of node: inout RenderNode, cornerRadius: CGFloat) {
        // Views around the panel have one child to see, and maybe others that only fill the window.
        let visible = node.children.indices.filter { node.children[$0].opacity > 0 }
        if visible.count == 1 { show(shown, of: &node.children[visible[0]], cornerRadius: cornerRadius); return }
        let size = node.frame.size
        for i in node.children.indices {
            if i == 0 { node.children[i].transforms.append(.scale(x: 1, y: shown / max(size.height, 1), anchor: .top)) } else {
                let area = CGRect(x: -node.children[i].frame.minX, y: -node.children[i].frame.minY, width: size.width, height: shown)
                node.children[i].clip = RoundedRectangle(cornerRadius: min(cornerRadius, shown / 2)).path(in: area)
            }
        }
    }
    /// Fades what lies on a piece of glass. The glass itself is the first child.
    static func fadeContent(_ node: inout RenderNode, _ away: Double) {
        if let first = node.children.first, case .glass = first.content {
            for i in node.children.indices.dropFirst() {
                node.children[i].opacity *= min(max(1 - away, 0), 1)
                node.children[i].blurRadius += max(8 * away, 0)
            }
        } else { for i in node.children.indices { fadeContent(&node.children[i], away) } }
    }

    /// Finds the node whose first child is the glass, below what only lies around it.
    @discardableResult private static func eachGlass(_ node: inout RenderNode, others: (inout RenderNode) -> Void = { _ in }, _ change: (inout RenderNode) -> Void) -> Bool {
        if let first = node.children.first, case .glass = first.content { change(&node); return true }
        let found = node.children.indices.filter { eachGlass(&node.children[$0], others: others, change) }
        if !found.isEmpty { for i in node.children.indices where !found.contains(i) { others(&node.children[i]) } }
        return !found.isEmpty
    }
    /// Moves, shrinks, blurs and fades what lies on glass, as measured on `-page flow` of test-apps/14-glass-swiftui.
    private static func carry(_ node: inout RenderNode, by offset: CGSize, _ away: Double) {
        node.frame.origin.x += offset.width * away
        node.frame.origin.y += offset.height * away
        node.transforms.append(.scale(x: 1 - 0.4 * away, y: 1 - 0.4 * away, anchor: .center))
        node.opacity *= min(max(1 - away * away * away, 0), 1)
        node.blurRadius += 6 * away * away
    }

    /// Makes panels of glass smaller, down to `start` in the node's own coordinates. What lies on them keeps its size, and fades.
    private static func grow(_ node: inout RenderNode, from start: CGRect, isCentred: Bool, _ away: Double) {
        guard let first = node.children.first, case .glass(var glass) = first.content, !glass.shapes.isEmpty else {
            for i in node.children.indices { grow(&node.children[i], from: start.offsetBy(dx: -node.children[i].frame.minX, dy: -node.children[i].frame.minY), isCentred: isCentred, away) }
            return
        }
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * away }
        let full = glass.shapes[0].rect, width = max(mix(full.width, start.width), 1), height = max(mix(full.height, start.height), 1)
        let rect = CGRect(x: mix(full.midX, start.midX) - width / 2, y: mix(full.midY, start.midY) - height / 2, width: width, height: height)
        let radius = min(glass.shapes[0].cornerRadius, min(width, height) / 2)
        (glass.shapes[0].rect, glass.shapes[0].cornerRadius) = (rect, radius)
        node.children[0].content = .glass(glass)
        for i in node.children.indices.dropFirst() {
            let shift = CGSize(width: isCentred ? rect.midX - full.midX : rect.minX - full.minX, height: isCentred ? rect.midY - full.midY : rect.minY - full.minY)
            node.children[i].frame.origin.x += shift.width
            node.children[i].frame.origin.y += shift.height
            node.children[i].clip = RoundedRectangle(cornerRadius: radius).path(in: rect.offsetBy(dx: -node.children[i].frame.minX, dy: -node.children[i].frame.minY))
            // A submenu starts as the row that opens it, so its first row is there from the start.
            if isCentred { node.children[i].opacity *= min(max(1.1 - 1.4 * away, 0), 1) }
        }
    }

    /// A menu as a drop of glass on its way out of `button`, or back into it.
    /// Returns the glass at rest and now, in the node's own coordinates.
    @discardableResult private static func drop(_ node: inout RenderNode, from button: CGRect, isUp: Bool, isLeaving: Bool, fall: Double, _ away: Double) -> (full: CGRect, now: CGRect)? {
        guard let first = node.children.first, case .glass(var glass) = first.content, !glass.shapes.isEmpty else {
            var result: (full: CGRect, now: CGRect)?
            for i in node.children.indices {
                let origin = node.children[i].frame.origin
                guard let found = drop(&node.children[i], from: button.offsetBy(dx: -origin.x, dy: -origin.y), isUp: isUp, isLeaving: isLeaving, fall: fall, away) else { continue }
                result = result ?? (found.full.offsetBy(dx: origin.x, dy: origin.y), found.now.offsetBy(dx: origin.x, dy: origin.y))
            }
            return result
        }
        let full = glass.shapes[0].rect, start: CGFloat = 10
        let width = max(full.width + (start - full.width) * away, start)
        // Wide menus begin round, so their height is ahead.
        let left = 1 - width / full.width, shape = max(full.width / full.height, 1)
        let height = max(full.height * (left > 0 ? 1 - pow(left, shape) : 1 - left / shape), start)
        let middle = CGPoint(x: full.midX + (button.midX - full.midX) * away, y: full.midY + (button.midY - full.midY) * away + (isUp ? -fall : fall))
        let rect = CGRect(x: middle.x - width / 2, y: middle.y - height / 2, width: width, height: height)
        let radius = min(max(glass.shapes[0].cornerRadius + fall * (isLeaving ? 0.7 : 3.9), 20), min(width, height) / 2)
        (glass.shapes[0].rect, glass.shapes[0].cornerRadius) = (rect, radius)
        node.children[0].content = .glass(glass)
        // At the end of its way back only the button is left.
        if isLeaving { node.opacity *= min(max(min((0.97 - away) / 0.2, 1.25 - away), 0), 1) }
        for i in node.children.indices.dropFirst() {
            node.children[i].frame.origin.x += rect.midX - full.midX
            node.children[i].frame.origin.y += rect.midY - full.midY
            node.children[i].clip = RoundedRectangle(cornerRadius: radius).path(in: rect.offsetBy(dx: -node.children[i].frame.minX, dy: -node.children[i].frame.minY))
            node.children[i].opacity *= min(max(isLeaving ? 1 - pow(max(2 * away, 0), 1.3) : 1.3 - 1.2 * away, 0), 1)
            // It is sharp when the drop has become a panel.
            node.children[i].blurRadius += min(max(isLeaving ? 7 * away : 3 * away + fall / 20, 0), 5)
        }
        return (full, rect)
    }

    // MARK: Drawing

    private func present(_ node: RenderNode, _ time: Double, applyingPresence: Bool = true) -> RenderNode {
        var result = node
        let record = records[node.id]
        if let snapshot = record?.snapshot { result = snapshot.node } else {
            if let record, !record.motions.isEmpty {
                var numbers = record.numbers
                for motion in record.motions {
                    let rest = motion.remaining(time)
                    for (index, delta) in motion.delta.enumerated() where delta != 0 { numbers[index] += delta * rest }
                }
                NodeNumbers.write(numbers, to: &result)
            }
            if let record, record.symbolMoves { record.symbol!.show(&result, at: time) }
            result.mask = node.mask?.map { present($0, time) }
            let leaving = node.isDrawing ? [] : ghosts[node.id] ?? []
            func gone(_ id: Int?) -> [RenderNode] { leaving.filter { $0.after == id }.map { move(spun($0.node, time), $0.presence, time) } }
            result.children = node.isDrawing ? node.children : leaving.isEmpty ? node.children.map { present($0, time) } : gone(nil) + node.children.flatMap { [present($0, time)] + gone($0.id) }
            if let pixel = node.interaction?.pixel, leaving.isEmpty {
                // Animations of the position move the content by whole pixels too, counted from where it ends.
                for (index, child) in node.children.enumerated() where records[child.id]?.motions.isEmpty == false && result.children[index].frame.size == child.frame.size {
                    let way = result.children[index].frame.origin - child.frame.origin
                    result.children[index].frame.origin = child.frame.origin + CGPoint(x: (way.x / pixel).rounded() * pixel, y: (way.y / pixel).rounded() * pixel)
                }
            }
        }
        if let spoke = node.spoke { result.opacity *= Spinner.opacity(of: spoke, at: time) / Spinner.opacity(of: spoke) }
        if applyingPresence, let presence = record?.presence, !presence.motions.isEmpty { return move(result, presence, time) }
        return result
    }
    /// A spinner goes on turning while it fades away.
    private func spun(_ node: RenderNode, _ time: Double, back: Bool = false) -> RenderNode {
        func hasSpoke(_ node: RenderNode) -> Bool { node.spoke != nil || node.children.contains(where: hasSpoke) }
        guard hasSpoke(node) else { return node }
        var node = node
        if let spoke = node.spoke { let change = Spinner.opacity(of: spoke, at: time) / Spinner.opacity(of: spoke); node.opacity *= back ? 1 / change : change }
        node.children = node.children.map { spun($0, time, back: back) }
        return node
    }
    private func move(_ node: RenderNode, _ presence: Presence, _ time: Double) -> RenderNode {
        var node = node
        let away = presence.value(time), window = tree?.frame.size ?? .zero, size = node.frame.size
        func shift(_ edge: Edge, _ size: CGSize, _ away: Double) {
            switch edge {
            case .top: node.frame.origin.y -= size.height * away
            case .bottom: node.frame.origin.y += size.height * away
            case .leading: node.frame.origin.x -= size.width * away
            case .trailing: node.frame.origin.x += size.width * away
            }
        }
        for part in presence.parts {
            var part = part, away = away
            if case .timed(let own, let animation) = part { (part, away) = (own, presence.value(time, in: animation)) }
            switch part {
            case .timed: break
            case .opacity: node.opacity *= min(max(1 - away, 0), 1)
            case .blur(let radius): node.blurRadius += max(radius * away, 0)
            case .scale(let x, let y, let anchor): node.transforms.append(.scale(x: max(1 + (x - 1) * away, 0), y: max(1 + (y - 1) * away, 0), anchor: anchor))
            case .offset(let offset): node.frame.origin.x += offset.width * away; node.frame.origin.y += offset.height * away
            case .move(let edge): shift(edge, size, away)
            case .window(let edge, let part): shift(edge, CGSize(width: window.width * part, height: window.height * part), away)
            case .unroll(let height, let radius):
                Self.show(min(max(size.height + (height - size.height) * away, 1), size.height), of: &node, cornerRadius: radius)
                if let shadow = node.children.indices.first { node.children[shadow].opacity *= min(max(1 - away, 0), 1) }
            case .cut(let part, let radius, let isAbove):
                guard away > 0 else { break }
                let shown = max(size.height * (1 - part * away), 1)
                // A submenu goes to the button by itself, and loses its own lowest part.
                var submenu = Self.takeSubmenu(from: &node)
                Self.show(shown, of: &node, cornerRadius: radius)
                if submenu != nil {
                    let full = submenu!.frame.height, rest = max(full * (1 - part * away), 1)
                    Self.show(rest, of: &submenu!, cornerRadius: radius)
                    submenu!.frame.origin.x *= 1 - away
                    submenu!.frame.origin.y += ((isAbove ? shown - rest : 0) - submenu!.frame.origin.y) * away
                    node.children.append(submenu!)
                }
                if isAbove, size.height > 0 {
                    node.frame.origin.y += size.height - shown
                    if case .scale(let x, let y, let anchor)? = node.transforms.last { node.transforms[node.transforms.count - 1] = .scale(x: x, y: y, anchor: UnitPoint(x: anchor.x, y: shown / size.height)) }
                }
            case .glass(let offset, let scale):
                node.frame.origin.x += offset.width * away; node.frame.origin.y += offset.height * away
                node.transforms.append(.scale(x: max(1 + (scale - 1) * away, 0.01), y: max(1 + (scale - 1) * away, 0.01), anchor: .center))
                Self.fadeContent(&node, away)
            case .swell:
                let part = min(max(4 * away * (1 - away), 0), 1), growth = 1 + min(0.2, 12 / max(size.width, size.height, 1)) * part
                node.transforms.append(.scale(x: growth, y: growth, anchor: .center))
                Self.eachGlass(&node) { node in
                    for i in node.children.indices.dropFirst() { node.children[i].blurRadius += 5 * part; node.children[i].opacity *= 1 - 0.4 * part }
                }
            case .turnInto(let offset):
                Self.eachGlass(&node, others: { $0.opacity *= min(max(1 - 3 * away, 0), 1) }) { node in
                    node.children[0].content = .group
                    for i in node.children.indices.dropFirst() { Self.carry(&node.children[i], by: offset, min(max(2 * away, 0), 1)) }
                }
            case .turnFrom(let start):
                Self.eachGlass(&node) { node in
                    guard case .glass(var glass) = node.children[0].content, !glass.shapes.isEmpty else { return }
                    let full = glass.shapes[0].rect, half = min(full.width, full.height) / 2, isRound = glass.shapes[0].cornerRadius >= half - 0.01
                    func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * away }
                    let width = max(mix(full.width, start.width), 1), height = max(mix(full.height, start.height), 1)
                    glass.shapes[0].rect = CGRect(x: mix(full.midX, start.midX) - width / 2, y: mix(full.midY, start.midY) - height / 2, width: width, height: height)
                    glass.shapes[0].cornerRadius = isRound ? min(width, height) / 2 : min(glass.shapes[0].cornerRadius, min(width, height) / 2)
                    node.children[0].content = .glass(glass)
                    let offset = CGSize(width: start.midX - full.midX, height: start.midY - full.midY)
                    for i in node.children.indices.dropFirst() { Self.carry(&node.children[i], by: offset, min(max(2 * away, -0.1), 1)) }
                }
            case .grow(let start, let isCentred): Self.grow(&node, from: start, isCentred: isCentred, away)
            case .drop(let button, _, let isUp, let isLeaving):
                // An open submenu goes along in the same drop. It shrinks as a whole and stays sharp, its lower edge meets that of
                // the drop after a quarter of the way, and its own glass fades.
                var submenu = isLeaving ? Self.takeSubmenu(from: &node) : nil
                let glass = Self.drop(&node, from: button, isUp: isUp, isLeaving: isLeaving, fall: presence.drop(time), away)
                if submenu != nil {
                    if let glass, glass.full.width > 0 {
                        let scale = max(glass.now.width / glass.full.width, 0.01), frame = submenu!.frame, excess = frame.maxY - glass.full.maxY
                        submenu!.transforms.append(.scale(x: scale, y: scale, anchor: .center))
                        submenu!.frame.origin.x += glass.now.midX - glass.full.midX
                        submenu!.frame.origin.y = glass.now.maxY + excess * max(1 - 4 * away, 0) - 16 * min(away, 1) - frame.height * (1 + scale) / 2
                        submenu!.opacity *= min(max((0.85 - away) / 0.35, 0), 1)
                        Self.eachGlass(&submenu!) { $0.children[0].opacity *= min(max(1.2 - 3 * away, 0), 1) }
                    }
                    node.children.append(submenu!)
                }
            case .zoom(let start, let full, let radius): Self.zoom(&node, from: start, full: full, cornerRadius: radius, away)
            case .shadow: node.shadow?.color.opacity *= Float(min(max(1 - away, 0), 1))
            case .dim(let opacity):
                var dim = RenderNode(id: .min, frame: CGRect(x: -window.width, y: -window.height, width: window.width * 3, height: window.height * 3))
                dim.content = .shape(Path(dim.bounds), .color(.init(red: 0, green: 0, blue: 0, opacity: Float(min(max(opacity * away, 0), 1)))), ShapeDrawing())
                node.children.append(dim)
            case .blend(let blend):
                if let now = blend.onTheWay?.node(at: away) { Self.follow(&node, from: blend.identity, to: now) } else { Self.blend(&node, from: blend.identity, to: blend.active, away) }
            case .custom: break
            }
        }
        return node
    }
}

extension Animator {
    /// Adds a part of what makes `active` different from `identity`, two versions of the same view.
    static func blend(_ node: inout RenderNode, from identity: RenderNode, to active: RenderNode, _ part: Double) {
        var (numbers, shape) = NodeNumbers.read(node)
        let (a, aShape) = NodeNumbers.read(identity), (b, bShape) = NodeNumbers.read(active)
        if shape == aShape, shape == bShape, numbers.count == a.count, a.count == b.count {
            var changed = false
            for i in numbers.indices where a[i] != b[i] { let way = (b[i] - a[i]) * part; numbers[i] = (numbers[i] + way).isNaN ? b[i] : numbers[i] + way; changed = true }
            if changed { NodeNumbers.write(numbers, to: &node); node.opacity = min(max(node.opacity, 0), 1) }
        }
        guard node.children.count == identity.children.count, node.children.count == active.children.count else { return }
        for i in node.children.indices { blend(&node.children[i], from: identity.children[i], to: active.children[i], part) }
        guard var mask = node.mask, let from = identity.mask, let to = active.mask, mask.count == from.count, mask.count == to.count else { return }
        for i in mask.indices { blend(&mask[i], from: from[i], to: to[i], part) }
        node.mask = mask
    }
    /// Adds what makes `now` different from `identity`. Where they are built in different ways, that of `now` takes the place.
    static func follow(_ node: inout RenderNode, from identity: RenderNode, to now: RenderNode) {
        func bare(_ node: RenderNode) -> RenderNode { var node = node; (node.children, node.mask) = ([], nil); return node }
        let (children, mask) = (node.children, node.mask)
        if NodeNumbers.read(identity).1 == NodeNumbers.read(now).1 {
            node = bare(node)
            blend(&node, from: bare(identity), to: bare(now), 1)
            // A shape without numbers of its own still has another outline each time.
            if case .shape = now.content, let morph = now.morph, morph.numbers.isEmpty { node.content = now.content }
        } else { node = now }
        func followAll(_ nodes: [RenderNode], _ from: [RenderNode], _ to: [RenderNode]) -> [RenderNode] {
            guard nodes.count == from.count, nodes.count == to.count else { return from.isEmpty && to.isEmpty ? nodes : to }
            var nodes = nodes
            for i in nodes.indices { follow(&nodes[i], from: from[i], to: to[i]) }
            return nodes
        }
        node.children = followAll(children, identity.children, now.children)
        node.mask = now.mask.map { followAll(mask ?? [], identity.mask ?? [], $0) }
    }
}

/// Which animation the changes in a part of the drawing use.
@_spi(Host) public enum AnimationScope {
    /// That of the part around it, and at the top that of the transaction.
    case inherited
    case use(Animation?)
    case transform((Animation?) -> Animation?)
    func resolve(inherited: Animation?, host: Animation?) -> Animation? {
        switch self {
        case .inherited: return inherited
        case .use(let animation): return animation
        case .transform(let change): return change(inherited)
        }
    }
}
/// A shape that can be drawn between two of its states.
@_spi(Host) public struct ShapeMorph {
    let type: ObjectIdentifier, numbers: [Double]
    let path: (CGRect, [Double]) -> Path
}

/// Turns what can animate in a node into a list of numbers and back. Two nodes with an equal
/// `shape` can be blended number by number.
@MainActor private struct NodeNumbers {
    /// The leading numbers that every node has: its frame and opacity.
    static let common = 5
    private var numbers: [Double] = [], shape: [Int] = [], index = 0
    private let isReading: Bool

    static func read(_ node: RenderNode) -> ([Double], [Int]) {
        var coder = NodeNumbers(isReading: true), node = node
        coder.code(&node)
        return (coder.numbers, coder.shape)
    }
    static func write(_ numbers: [Double], to node: inout RenderNode) {
        var coder = NodeNumbers(isReading: false)
        coder.numbers = numbers
        coder.code(&node)
    }
    private init(isReading: Bool) { self.isReading = isReading }

    private mutating func code(_ value: inout Double) {
        if isReading { numbers.append(value) } else { value = numbers[index]; index += 1 }
    }
    private mutating func code(_ value: inout CGFloat) { var v = Double(value); code(&v); value = CGFloat(v) }
    private mutating func code(_ value: inout Float) { var v = Double(value); code(&v); value = Float(v) }
    private mutating func code(_ value: inout CGPoint) { code(&value.x); code(&value.y) }
    /// Colors blend in Oklab with the opacity multiplied in, as measured on iOS 18.0 and 27.2, so one that fades in from clear keeps its own.
    private mutating func code(_ value: inout Color.Resolved) {
        var parts = isReading ? ColorVector(value, .perceptual).v : .zero
        code(&parts.x); code(&parts.y); code(&parts.z); code(&parts.w)
        if !isReading {
            let mixed = ColorVector(parts).resolved(.perceptual, isClamped: false)
            (value.red, value.green, value.blue, value.opacity) = (mixed.red, mixed.green, mixed.blue, mixed.opacity)
        }
    }
    private static func light(_ v: Float) -> Double { let v = Double(v), s = abs(v); return (v < 0 ? -1 : 1) * (s <= 0.04045 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)) }
    private static func stored(_ v: Double) -> Float { let s = abs(v); return Float((v < 0 ? -1 : 1) * (s <= 0.0031308 ? s * 12.92 : 1.055 * pow(s, 1 / 2.4) - 0.055)) }
    private mutating func mark(_ kind: Int) { if isReading { shape.append(kind) } }

    private mutating func code(_ node: inout RenderNode) {
        code(&node.frame.origin.x); code(&node.frame.origin.y)
        // Text keeps its final size, because another width would break its lines elsewhere.
        if case .text = node.content { var w = 0.0, h = 0.0; code(&w); code(&h) } else {
            var w = node.frame.width, h = node.frame.height
            code(&w); code(&h)
            node.frame.size = CGSize(width: max(w, 0), height: max(h, 0))
        }
        code(&node.opacity)
        code(&node.blurRadius)
        mark(node.shadow == nil ? 0 : 1)
        if var shadow = node.shadow {
            code(&shadow.color); code(&shadow.radius); code(&shadow.offset.width); code(&shadow.offset.height)
            shadow.radius = max(shadow.radius, 0)
            node.shadow = shadow
        }
        node.blurRadius = max(node.blurRadius, 0)
        mark(node.colors == nil ? 0 : 1)
        if var colors = node.colors { for i in colors.values.indices { code(&colors.values[i]) }; node.colors = colors }
        mark(node.softEdge == nil ? 0 : 1)
        if var edge = node.softEdge { code(&edge.area.origin.y); code(&edge.area.size.height); code(&edge.fade); node.softEdge = edge }
        mark(node.transforms.count)
        for i in node.transforms.indices {
            switch node.transforms[i] {
            case .scale(var x, var y, let anchor): mark(1); code(&x); code(&y); node.transforms[i] = .scale(x: x, y: y, anchor: anchor)
            case .rotation(var angle, let anchor): mark(2); code(&angle); node.transforms[i] = .rotation(radians: angle, anchor: anchor)
            case .rotation3D(var angle, let axis, let anchor, let z, let perspective):
                mark(3); code(&angle)
                node.transforms[i] = .rotation3D(radians: angle, axis: axis, anchor: anchor, anchorZ: z, perspective: perspective)
            case .wheel(var place): mark(4); code(&place.rows); node.transforms[i] = .wheel(place)
            case .matrix(var m): mark(5); for j in m.indices { code(&m[j]) }; node.transforms[i] = .matrix(m)
            }
        }
        mark(node.clip == nil ? 0 : 1)
        if var clip = node.clip { code(&clip); node.clip = clip }
        // The numbers and colors that a shader gets move too, even when another shader takes over: measured on iOS 18.0.
        // Arrays jump, and colors mix in linear light.
        mark(node.shaders.count)
        for i in node.shaders.indices {
            var shader = node.shaders[i].shader
            mark(shader.values.count)
            for k in shader.values.indices {
                switch shader.values[k] {
                case .floats(var v): mark(v.count); for j in v.indices { code(&v[j]) }; shader.values[k] = .floats(v)
                case .colors(let c) where c.count == 1:
                    var color = c[0]
                    for part in [\Color.Resolved.red, \.green, \.blue] {
                        var light = Self.light(color[keyPath: part])
                        code(&light)
                        color[keyPath: part] = Self.stored(light)
                    }
                    code(&color.opacity)
                    mark(-2); shader.values[k] = .colors([color])
                case .boundingRect, .array, .colors, .image, .data: mark(-1)
                }
            }
            if !isReading { node.shaders[i].shader = shader }
        }
        switch node.content {
        case .group: mark(0)
        case .text: mark(1)
        case .image(let source, var drawing):
            mark(2)
            mark(source.hashValue)
            if var tint = drawing.tint { code(&tint); drawing.tint = tint }
            mark(drawing.layers.count)
            for index in drawing.layers.indices { code(&drawing.layers[index]) }
            node.content = .image(source, drawing)
        case .glass(var glass):
            mark(4); mark(glass.kind.rawValue); mark(glass.isDark ? 1 : 0); mark(glass.shapes.count)
            // No tint is a clear one.
            var tint = glass.tint ?? .init(red: 0, green: 0, blue: 0, opacity: 0)
            code(&tint)
            glass.tint = tint.opacity > 0.001 ? tint : nil
            code(&glass.spacing); code(&glass.opacity)
            for i in glass.shapes.indices {
                var rect = glass.shapes[i].rect, w = rect.width, h = rect.height
                code(&rect.origin.x); code(&rect.origin.y); code(&w); code(&h); code(&glass.shapes[i].cornerRadius)
                mark(glass.shapes[i].bottomRadius == nil ? 0 : 1); mark(glass.shapes[i].arrow == nil ? 0 : 1); mark(glass.shapes[i].isEased ? 1 : 0); mark(glass.shapes[i].outline == nil ? 0 : 1)
                if var outline = glass.shapes[i].outline { code(&outline); glass.shapes[i].outline = outline }
                if var bottom = glass.shapes[i].bottomRadius { code(&bottom); glass.shapes[i].bottomRadius = bottom }
                if var arrow = glass.shapes[i].arrow { code(&arrow.at); glass.shapes[i].arrow = arrow }
                rect.size = CGSize(width: max(w, 0), height: max(h, 0))
                glass.shapes[i].rect = rect
            }
            node.content = .glass(glass)
        case .shape(var path, var paint, var drawing):
            mark(3)
            code(&paint)
            mark(drawing.stroke == nil ? 0 : 1)
            if var stroke = drawing.stroke { code(&stroke.lineWidth); code(&stroke.dashPhase); stroke.lineWidth = max(stroke.lineWidth, 0); drawing.stroke = stroke }
            if let morph = node.morph {
                mark(morph.type.hashValue)
                var values = morph.numbers
                for i in values.indices { code(&values[i]) }
                if !isReading { path = morph.path(node.bounds, values) }
            } else {
                mark(0)
                code(&path)
            }
            node.content = .shape(path, paint, drawing)
        }
    }
    private mutating func code(_ paint: inout Paint) {
        func code(_ stops: [Paint.Stop], _ coder: inout NodeNumbers) -> [Paint.Stop] {
            coder.mark(stops.count)
            return stops.map { var s = $0; coder.code(&s.color); coder.code(&s.location); return s }
        }
        switch paint {
        case .color(var c): mark(1); self.code(&c); paint = .color(c)
        case .linear(let s, var a, var b):
            mark(2)
            let s = code(s, &self)
            self.code(&a.x); self.code(&a.y); self.code(&b.x); self.code(&b.y)
            paint = .linear(s, a, b)
        case .radial(let s, var c, var a, var b):
            mark(3)
            let s = code(s, &self)
            self.code(&c.x); self.code(&c.y); self.code(&a); self.code(&b)
            paint = .radial(s, center: c, startRadius: a, endRadius: b)
        case .elliptical(let s, var c, var a, var b):
            mark(12)
            let s = code(s, &self)
            self.code(&c.x); self.code(&c.y); self.code(&a.width); self.code(&a.height); self.code(&b.width); self.code(&b.height)
            paint = .elliptical(s, center: c, start: a, end: b)
        case .angular(let s, var c, var a, var b):
            mark(4)
            let s = code(s, &self)
            self.code(&c.x); self.code(&c.y); self.code(&a); self.code(&b)
            paint = .angular(s, center: c, start: a, end: b)
        case .material(let level, var c): mark(5); mark(level); self.code(&c); paint = .material(level, c)
        case .mesh(var mesh):
            mark(7); mark(mesh.width); mark(mesh.height)
            func code(_ p: inout SIMD2<Float>) {
                var x = CGFloat(p.x), y = CGFloat(p.y)
                self.code(&x); self.code(&y)
                p = SIMD2(Float(x), Float(y))
            }
            for i in mesh.points.indices {
                code(&mesh.points[i].position); code(&mesh.points[i].leadingControlPoint); code(&mesh.points[i].topControlPoint)
                code(&mesh.points[i].trailingControlPoint); code(&mesh.points[i].bottomControlPoint)
            }
            for i in mesh.colors.indices { self.code(&mesh.colors[i]) }
            self.code(&mesh.background)
            paint = .mesh(mesh)
        case .image(let i, let part, var scale, var o):
            mark(8); self.code(&scale); self.code(&o)
            paint = .image(i, part: part, scale: scale, opacity: min(max(o, 0), 1))
        case .shader(let s, var o): mark(6); self.code(&o); paint = .shader(s, opacity: min(max(o, 0), 1))
        }
    }
    private mutating func code(_ path: inout Path) {
        mark(path.elements.count)
        if isReading {
            numbers.reserveCapacity(numbers.count + path.elements.count * 6)
            shape.reserveCapacity(shape.count + path.elements.count)
            func add(_ p: CGPoint) { numbers.append(Double(p.x)); numbers.append(Double(p.y)) }
            for element in path.elements {
                switch element {
                case .move(let p): shape.append(1); add(p)
                case .line(let p): shape.append(2); add(p)
                case .quadCurve(let p, let c): shape.append(3); add(p); add(c)
                case .curve(let p, let a, let b): shape.append(4); add(p); add(a); add(b)
                case .closeSubpath: shape.append(5)
                }
            }
            return
        }
        path = Path(elements: path.elements.map {
            switch $0 {
            case .move(var p): mark(1); code(&p); return .move(to: p)
            case .line(var p): mark(2); code(&p); return .line(to: p)
            case .quadCurve(var p, var c): mark(3); code(&p); code(&c); return .quadCurve(to: p, control: c)
            case .curve(var p, var a, var b): mark(4); code(&p); code(&a); code(&b); return .curve(to: p, control1: a, control2: b)
            case .closeSubpath: mark(5); return .closeSubpath
            }
        })
    }
}
