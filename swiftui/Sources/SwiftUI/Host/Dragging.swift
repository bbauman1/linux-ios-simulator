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
    /// The names of the things, and which one the finger is on.
    var ids: [AnyHashable] = [], index = 0
    var operations = DropOperation.Set.copy
    /// Asks the `dragContainer` around it what to carry for this item. Without one, some sources have nothing to carry.
    var isFromContainer = false, needsContainer = false, namespace: AnyHashable?
}
/// Knows what to carry for several items. Nil if the names are of another type.
struct DragContainer { let namespace: AnyHashable?, payload: @MainActor ([AnyHashable]) -> DragPayload? }
@MainActor struct DropPoint {
    let payload: DragPayload
    /// In the coordinates of the view it is over.
    let location: CGPoint, size: CGSize
    var session: DropSession
}
enum DropMark {
    /// Letting go here does nothing.
    case refused
    case accepted(DropOperation)
    /// The item would go between rows, at this height of the view.
    case line(CGFloat)
}
/// A view that things can be dropped on.
@MainActor struct DropTarget {
    var accepts: (DragPayload) -> Bool
    var entered: (DropPoint) -> Void = { _ in }
    var moved: (DropPoint) -> DropMark = { _ in .accepted(.copy) }
    var exited: (DropPoint) -> Void = { _ in }
    var dropped: (DropPoint) -> Bool
}
/// A drag on its way. The public `DragSession` and `DropSession` are what an app sees of it.
@MainActor struct Carrying {
    let id: UUID, payload: DragPayload, source: (interaction: Interaction, node: Int)?
    let preview: [RenderNode], frame: CGRect, start: CGPoint
    var location: CGPoint
    var over: (id: Int, target: DropTarget, point: DropPoint, mark: DropMark, frame: CGRect, updated: ((DropSession) -> Void)?)?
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
        // Views around the source say more about it.
        let around = touch.targets.drop { $0.interaction !== interaction }
        if payload.isFromContainer, let item = payload.ids.first {
            for (outer, _) in around {
                guard let container = outer.dragContainer, payload.namespace == nil || container.namespace == payload.namespace, container.payload([]) != nil else { continue }
                let selection = around.lazy.compactMap(\.interaction.dragSelection).first?() ?? []
                let ids = selection.contains(item) ? selection : [item]
                guard var all = container.payload(ids) else { continue }
                if all.providers.isEmpty, all.values.isEmpty { return false }
                (all.ids, all.index, all.preview) = (ids, ids.firstIndex(of: item) ?? 0, payload.preview)
                payload = all
                break
            }
        }
        if payload.needsContainer { return false }
        if let configuration = around.lazy.compactMap(\.interaction.dragConfiguration).first { payload.operations = configuration.suggested }
        payload.row = payload.row ?? touch.targets.lazy.compactMap(\.interaction.row).first
        let preview = payload.preview?() ?? [node].map(\.copyWithOwnIDs)
        var frame = CGRect(origin: origin, size: node.frame.size)
        if payload.preview != nil, let size = preview.first?.frame.size { frame = CGRect(x: touch.start.x - size.width / 2, y: touch.start.y - size.height / 2, width: size.width, height: size.height) }
        dragSession = Carrying(id: UUID(), payload: payload, source: around.first { $0.interaction.dragUpdated != nil }.map { ($0.interaction, $0.node) }, preview: preview, frame: frame, start: touch.start, location: touch.location, scrolledAt: time)
        if let row = payload.row, let (interaction, id) = touch.targets.first(where: { $0.interaction.row.map { $0 == row } == true }), let move = interaction.moveRow, let (node, _) = place(ofNode: id) {
            dragSession?.gap = RowGap(source: row.source, old: row.index, height: node.frame.height, move: move, place: row.index)
        }
        tell(.initial)
        withAnimation(.smooth(duration: 0.2)) { layoutAgain() }
        findTarget()
        return true
    }
    /// Tells the app where the drag started.
    private func tell(_ phase: DragSession.Phase, about session: Carrying? = nil) {
        guard let session = session ?? dragSession, let source = session.source else { return }
        // The view may have changed since, or be gone.
        let place = place(ofNode: source.node)
        (place?.node.interaction?.dragUpdated ?? source.interaction.dragUpdated)?(DragSession(id: .init(value: session.id), phase: phase, location: session.location - (place?.origin ?? .zero), draggedItemIndex: session.payload.index, itemIDs: session.payload.ids))
    }
    private func tell(_ phase: DropSession.Phase, at over: (id: Int, target: DropTarget, point: DropPoint, mark: DropMark, frame: CGRect, updated: ((DropSession) -> Void)?)) {
        guard let updated = over.updated else { return }
        var session = over.point.session
        session.phase = phase
        updated(session)
    }
    private func leave(_ over: (id: Int, target: DropTarget, point: DropPoint, mark: DropMark, frame: CGRect, updated: ((DropSession) -> Void)?)) {
        over.target.exited(over.point)
        tell(.exiting, at: over)
    }
    func carry(to point: CGPoint) {
        dragSession?.location = point
        tell(.active)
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
        if findGap() { if let old = dragSession?.over { dragSession?.over = nil; leave(old) }; return }
        guard let session = dragSession else { return }
        var found: (id: Int, target: DropTarget, origin: CGPoint, size: CGSize)?, listener: Interaction?, configuration: ((DropSession) -> DropConfiguration)?, place: ReorderPlace?
        for (interaction, unit) in interactions(at: session.location) {
            if found != nil {
                if listener == nil, interaction.dropUpdated != nil { listener = interaction }
                if configuration == nil { configuration = interaction.dropConfiguration }
                continue
            }
            // Past the diagonal is after the item, in rows as in columns.
            if let places = interaction.reorderPlaces { place = place ?? (unit.x + unit.y > 1 ? places.next : places.own) }
            guard interaction.isEnabled, let target = interaction.drop, target.accepts(session.payload),
                  let (node, origin) = self.place(where: { $0.interaction === interaction }) else { continue }
            found = (node.id, target, origin, node.frame.size)
        }
        if let old = session.over, old.id != found?.id { dragSession?.over = nil; leave(old) }
        guard let found else { return }
        let isNew = session.over?.id != found.id, location = session.location - found.origin
        var info = DropSession(id: .init(value: session.id), phase: isNew ? .entering : .active, location: location, size: found.size, itemsCount: max(session.payload.providers.count, session.payload.values.count),
                               suggestedOperations: session.payload.operations, localSession: .init(itemIDs: session.payload.ids))
        info.place = place ?? (isNew ? nil : session.over?.point.session.place)
        let point = DropPoint(payload: session.payload, location: location, size: found.size, session: info)
        if isNew { found.target.entered(point) }
        var mark = found.target.moved(point)
        if let operation = configuration?(info).operation { mark = info.suggestedOperations.contains(.init(operation)) ? .accepted(operation) : .refused }
        let over = (found.id, found.target, point, mark, CGRect(origin: found.origin, size: found.size), listener?.dropUpdated)
        dragSession?.over = over
        tell(info.phase, at: over)
    }
    func drop() {
        findTarget()
        guard let session = dragSession else { return }
        dragSession = nil
        withAnimation(.smooth(duration: 0.25)) { layoutAgain() }
        /// Tells both ends how it went.
        func finish(_ operation: DropOperation, _ perform: () -> Bool) {
            tell(.ending(operation), about: session)
            let result = perform() ? operation : .cancel
            if let over = session.over { tell(.ended(result), at: over) }
            tell(.ended(result), about: session)
            guard result != .cancel, result != .forbidden else { return }
            if let over = session.over { tell(.dataTransferCompleted, at: over) }
            tell(.dataTransferCompleted, about: session)
        }
        if let gap = session.gap, gap.place != gap.old {
            return finish(.move) { withAnimation(.smooth(duration: 0.25)) { gap.move(IndexSet(integer: gap.old), gap.place > gap.old ? gap.place + 1 : gap.place) }; return true }
        }
        guard let over = session.over else { return finish(.cancel) { false } }
        switch over.mark {
        case .refused:
            over.target.exited(over.point)
            finish(.forbidden) { true }
        case .accepted(let operation): finish(operation) { over.target.dropped(over.point) }
        case .line: finish(session.payload.row == nil ? .copy : .move) { over.target.dropped(over.point) }
        }
    }
    func cancelDrag() {
        guard let session = dragSession else { return }
        dragSession = nil
        withAnimation(.smooth(duration: 0.25)) { layoutAgain() }
        if let over = session.over { leave(over) }
        tell(.ended(.cancel), about: session)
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
