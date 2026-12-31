import Foundation

// Drag and drop within the app: a finger that has rested on a view lifts a copy of it and carries what it stands for to
// another view. The public API is in Views/DragAndDrop.swift.

/// What a finger carries.
struct DragPayload {
    /// `NSItemProvider` objects, which this file does not need to know.
    var providers: [AnyObject] = []
    /// The values themselves, for `dropDestination` in the same app.
    var values: [Any] = []
    /// The row of a `ForEach` that this is.
    var row: (source: Int, index: Int)?
    var preview: (@MainActor () -> [RenderNode])?
}
@MainActor struct DropPoint {
    let payload: DragPayload
    /// In the coordinates of the view it is over.
    let location: CGPoint, size: CGSize
}
enum DropMark {
    /// Letting go here does nothing.
    case refused
    case accepted
    /// The item would go between rows, at this height of the view.
    case line(CGFloat)
}
/// A view that things can be dropped on.
@MainActor struct DropTarget {
    var accepts: (DragPayload) -> Bool
    var entered: (DropPoint) -> Void = { _ in }
    var moved: (DropPoint) -> DropMark = { _ in .accepted }
    var exited: (DropPoint) -> Void = { _ in }
    var dropped: (DropPoint) -> Bool
}
@MainActor struct DragSession {
    let payload: DragPayload, preview: [RenderNode], frame: CGRect, start: CGPoint
    var location: CGPoint
    var over: (id: Int, target: DropTarget, point: DropPoint, mark: DropMark, frame: CGRect)?
    var scrolledAt: Double
    /// The gap in a list that waits for the carried row.
    var gap: RowGap?
}
struct RowGap {
    let source: Int, old: Int, height: CGFloat, move: @MainActor (IndexSet, Int) -> Void
    /// Where the row would end up, and how far that is from its old place.
    var place: Int, distance: CGFloat = 0
    /// How far a row stands from its place.
    func shift(of index: Int) -> CGFloat {
        if index == old { return distance }
        if index > old, index <= place { return -height }
        if index < old, index >= place { return height }
        return 0
    }
}
/// Rows of a `ForEach` that can be moved, or that take items between them.
struct RowDrop {
    let source: Int, index: Int
    var move: (@MainActor (IndexSet, Int) -> Void)?
    var insert: RowInsertion?
    /// Moves or inserts where the finger is: above the middle of a row it goes before it.
    @MainActor var target: DropTarget {
        func place(_ point: DropPoint) -> Int { point.location.y < point.size.height / 2 ? index : index + 1 }
        func isMine(_ payload: DragPayload) -> Bool { move != nil && payload.row?.source == source }
        return DropTarget(accepts: { isMine($0) || insert?.accepts($0) == true }, moved: { .line(place($0) == index ? 0 : $0.size.height) }, dropped: { point in
            let new = place(point)
            if isMine(point.payload), let move, let old = point.payload.row?.index {
                if new != old, new != old + 1 { withAnimation { move(IndexSet(integer: old), new) } }
            } else { insert?.perform(new, point.payload) }
            return true
        })
    }
}
struct RowInsertion {
    let accepts: @MainActor (DragPayload) -> Bool, perform: @MainActor (Int, DragPayload) -> Void
}

extension ViewHost {
    /// How long the finger rests before the view comes along. A context menu opens after 0.5 seconds.
    private static var liftDelay: Double { 0.35 }
    /// Scrolling starts this close to the ends of a scroll view.
    private static var scrollMargin: CGFloat { 60 }

    /// Picks up what is under the finger, if it can be. Called when the finger moves.
    func lift(_ touch: TouchTracker, at time: Double) -> Bool {
        let isHandle = touch.targets.contains { $0.interaction.liftsAtOnce }
        guard dragSession == nil else { return false }
        guard isHandle || (touch.samples.dropLast().last?.time ?? time) - touch.startTime >= Self.liftDelay || time - touch.startTime >= Self.liftDelay && touch.samples.count <= 2,
              let (interaction, id) = touch.targets.first(where: { $0.interaction.lift != nil }), interaction.isEnabled,
              let (node, origin) = place(ofNode: id), var payload = interaction.lift?() else { return false }
        payload.row = payload.row ?? touch.targets.lazy.compactMap(\.interaction.row).first
        let preview = payload.preview?() ?? [node].map(\.copyWithOwnIDs)
        var frame = CGRect(origin: origin, size: node.frame.size)
        if payload.preview != nil, let size = preview.first?.frame.size { frame = CGRect(x: touch.start.x - size.width / 2, y: touch.start.y - size.height / 2, width: size.width, height: size.height) }
        dragSession = DragSession(payload: payload, preview: preview, frame: frame, start: touch.start, location: touch.location, scrolledAt: time)
        if let row = payload.row, let (interaction, id) = touch.targets.first(where: { $0.interaction.row.map { $0 == row } == true }), let move = interaction.moveRow, let (node, _) = place(ofNode: id) {
            dragSession?.gap = RowGap(source: row.source, old: row.index, height: node.frame.height, move: move, place: row.index)
        }
        withAnimation(.smooth(duration: 0.2)) { layoutAgain() }
        findTarget()
        return true
    }
    func carry(to point: CGPoint) {
        dragSession?.location = point
        layoutAgain()
        findTarget()
    }
    /// Lets the rows around the finger make room. False if the finger has left them for something else.
    private func findGap() -> Bool {
        guard let session = dragSession, var gap = session.gap else { return false }
        var rows: [(index: Int, frame: CGRect)] = []
        func search(_ node: RenderNode, _ origin: CGPoint) {
            let place = origin + node.frame.origin
            if let interaction = node.interaction, let row = interaction.row {
                if row.source == gap.source { rows.append((row.index, CGRect(origin: CGPoint(x: place.x, y: place.y - interaction.rowShift), size: node.frame.size))) }
                return
            }
            for child in node.children { search(child, place) }
        }
        search(tree, .zero)
        let finger = session.location, area = rows.reduce(CGRect.null) { $0.union($1.frame) }
        // What can also go elsewhere leaves the list.
        let isInside = session.payload.providers.isEmpty && session.payload.values.isEmpty || area.contains(finger)
        let place = !isInside ? gap.old : rows.reduce(gap.old) { place, row in
            if row.index > gap.old, finger.y > row.frame.midY { return max(place, row.index) }
            if row.index < gap.old, finger.y < row.frame.midY { return min(place, row.index) }
            return place
        }
        if place != gap.place {
            gap.place = place
            gap.distance = rows.reduce(0) { $0 + ($1.index > gap.old && $1.index <= place ? $1.frame.height : $1.index < gap.old && $1.index >= place ? -$1.frame.height : 0) }
            dragSession?.gap = gap
            withAnimation(.smooth(duration: 0.25)) { layoutAgain() }
        }
        return isInside
    }
    private func findTarget() {
        if findGap() { if let old = dragSession?.over { dragSession?.over = nil; old.target.exited(old.point) }; return }
        guard let session = dragSession else { return }
        var found: (id: Int, target: DropTarget, origin: CGPoint, size: CGSize)?
        for (interaction, _) in interactions(at: session.location) {
            guard interaction.isEnabled, let target = interaction.drop, target.accepts(session.payload),
                  let (node, origin) = place(where: { $0.interaction === interaction }) else { continue }
            found = (node.id, target, origin, node.frame.size)
            break
        }
        if let old = session.over, old.id != found?.id { dragSession?.over = nil; old.target.exited(old.point) }
        guard let found else { return }
        let point = DropPoint(payload: session.payload, location: session.location - found.origin, size: found.size)
        if session.over?.id != found.id { found.target.entered(point) }
        dragSession?.over = (found.id, found.target, point, found.target.moved(point), CGRect(origin: found.origin, size: found.size))
    }
    func drop() {
        findTarget()
        guard let session = dragSession else { return }
        dragSession = nil
        withAnimation(.smooth(duration: 0.25)) { layoutAgain() }
        if let gap = session.gap, gap.place != gap.old { return withAnimation(.smooth(duration: 0.25)) { gap.move(IndexSet(integer: gap.old), gap.place > gap.old ? gap.place + 1 : gap.place) } }
        guard let over = session.over else { return }
        if case .refused = over.mark { over.target.exited(over.point) } else { _ = over.target.dropped(over.point) }
    }
    func cancelDrag() {
        guard let session = dragSession else { return }
        dragSession = nil
        withAnimation(.smooth(duration: 0.25)) { layoutAgain() }
        if let over = session.over { over.target.exited(over.point) }
    }
    /// Near the end of a scroll view, its content moves along.
    func scrollWhileCarrying(at time: Double) {
        guard let session = dragSession, time > session.scrolledAt else { return }
        let step = min(time - session.scrolledAt, 0.05)
        dragSession?.scrolledAt = time
        for (interaction, _) in interactions(at: session.location) {
            guard let scroll = interaction.onScroll, let (node, origin) = place(where: { $0.interaction === interaction }) else { continue }
            func speed(_ position: CGFloat, _ start: CGFloat, _ end: CGFloat, _ offset: CGFloat, _ limit: CGFloat) -> CGFloat {
                let margin = Self.scrollMargin, before = max(start + margin - position, 0), after = max(position - end + margin, 0)
                if before > 0, offset > 0 { return min(offset, min(before / margin, 1) * 700 * step) }
                if after > 0, offset < limit { return -min(limit - offset, min(after / margin, 1) * 700 * step) }
                return 0
            }
            var move = CGSize.zero
            if interaction.scrollAxes.contains(.vertical) {
                move.height = speed(session.location.y, max(origin.y, safeAreaInsets.top), min(origin.y + node.frame.height, size.height - safeAreaInsets.bottom), interaction.scrollPosition.y, interaction.scrollLimit.y)
            }
            if interaction.scrollAxes.contains(.horizontal), !interaction.isRightToLeft {
                move.width = speed(session.location.x, max(origin.x, 0), min(origin.x + node.frame.width, size.width), interaction.scrollPosition.x, interaction.scrollLimit.x)
            }
            if move != .zero { scroll(move, false); return findTarget() }
        }
    }
    /// A view on its own, at the size it chooses.
    func draw(_ view: some View, in env: EnvironmentValues, _ proposal: ProposedViewSize = .unspecified, keptAs id: Int? = nil) -> [RenderNode] {
        let node = id.flatMap { keptNodes[$0] } ?? makeNode(for: view, NodeContext(host: self, parent: nil))
        node.update(view, env)
        if let id { keptNodes[id] = node }
        defer { if id == nil { node.unmount() } }
        guard let item = node.singleItem() else { return [] }
        let size = item.size(proposal), window = CGRect(origin: .zero, size: self.size)
        var drawing = RenderNode(id: item.id - (1 << 43), frame: CGRect(origin: .zero, size: size))
        drawing.children = item.render(in: drawing.bounds, proposal, RenderContext(host: self, container: window, safeArea: window))
        return [drawing]
    }
    /// The carried copy and the line between rows, above everything else.
    func drawDrag() -> [RenderNode] {
        guard let session = dragSession else { return [] }
        var nodes: [RenderNode] = []
        if let over = session.over, case .line(let y) = over.mark {
            let line = CGRect(x: over.frame.minX, y: over.frame.minY + y - 1, width: over.frame.width, height: 2)
            nodes.append(RenderNode(id: -(1 << 40) - 1, frame: line, content: .shape(Path(CGRect(origin: .zero, size: line.size)), .color(Color.accentColor.resolve(in: environment)), ShapeDrawing())))
        }
        var node = RenderNode(id: -(1 << 40) - 2, frame: session.frame.offsetBy(dx: session.location.x - session.start.x, dy: session.location.y - session.start.y))
        node.children = session.preview.map { var copy = $0; copy.frame.origin = .zero; return copy }
        node.opacity = 0.9
        node.shadow = ShadowEffect(color: .init(red: 0, green: 0, blue: 0, opacity: 0.25), radius: 10, offset: CGSize(width: 0, height: 4))
        node.transition = NodeTransition(insertion: [.opacity], removal: [.opacity])
        nodes.append(node)
        return nodes.map { var node = $0; node.allowsHitTesting = false; node.accessibility = AccessibilityProperties(isHidden: true); return node }
    }
}
