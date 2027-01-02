import Foundation

extension RenderNode {
    /// Without what something solid hides, such as most of a page under a sheet of full height. The engine leaves out only what is
    /// under rectangles, and a sheet has round corners. Glass, materials and soft edges it can't leave out at all: they read what
    /// is behind them, so they are drawn before it knows what comes in front.
    @_spi(Host) public func withoutHidden(in window: CGRect) -> RenderNode {
        var result = self, covers = Covers()
        result.leaveOutHidden(&covers, .zero, Covers.Place(window: window))
        return result
    }
    private var isDrawnAsIs: Bool {
        opacity == 1 && mask == nil && blurRadius < 0.03 && colors == nil && softEdge == nil && shaders.isEmpty && compositing == nil && glassBlend == nil && (blendMode ?? .normal) == .normal
    }
    /// Goes from the front to the back, and collects what is solid on the way.
    private mutating func leaveOutHidden(_ covers: inout Covers, _ origin: CGPoint, _ place: Covers.Place) {
        guard opacity > 0.0019 else { return }
        if let index = transforms.firstIndex(where: { !$0.isAtRest }) {
            // A page is a little smaller while it lies under a sheet. What is in it is compared in its own coordinates, and hides nothing itself.
            guard transforms[(index + 1)...].allSatisfy(\.isAtRest), case .scale(let x, let y, let anchor) = transforms[index], x >= 0.5, x <= 2, y >= 0.5, y <= 2 else { return }
            let held = CGPoint(x: frame.width * anchor.x, y: frame.height * anchor.y), at = CGPoint(x: origin.x + frame.minX + held.x, y: origin.y + frame.minY + held.y)
            func inside(_ r: CGRect) -> CGRect { CGRect(x: (r.minX - at.x) / x + held.x, y: (r.minY - at.y) / y + held.y, width: r.width / x, height: r.height / y) }
            var there = Covers.Place(window: inside(place.window)), local = covers.mapped(inside)
            (there.reach, there.canCover) = (place.reach / min(x, y), false)
            let (corner, kept) = (frame.origin, transforms)
            (frame.origin, transforms) = (.zero, [])
            leaveOutHidden(&local, .zero, there)
            (frame.origin, transforms) = (corner, kept)
            return
        }
        let origin = CGPoint(x: origin.x + frame.minX, y: origin.y + frame.minY)
        var place = place
        // A shader works on every pixel it is asked for, which can take most of a frame. So it is asked only for what shows.
        if !shaders.isEmpty, let left = covers.rest(of: place.window, in: place), left.isEmpty || left.height < place.window.height - 1 {
            if left.isEmpty { self = RenderNode(id: id, frame: frame); return }
            var inner = self
            inner.frame.origin = .zero
            var outer = RenderNode(id: id, frame: frame)
            (outer.transforms, inner.transforms) = (transforms, [])
            outer.clip = Path(left.offsetBy(dx: -origin.x, dy: -origin.y))
            place.window = left
            inner.leaveOutHidden(&covers, origin, place)
            outer.children = [inner]
            self = outer
            return
        }
        if !isDrawnAsIs { place.canCover = false }
        let reach = shadow.map { $0.radius * 3 + max(abs($0.offset.width), abs($0.offset.height)) } ?? 0
        if shadow != nil, let area = drawnArea {
            if covers.hide(area.insetBy(dx: -reach, dy: -reach).offsetBy(dx: origin.x, dy: origin.y), in: place, margin: true) { (children, content) = ([], .group); return }
        }
        // What is in here shows further out than it lies.
        place.reach += reach + (blurRadius < 0.03 ? 0 : blurRadius * 3) + (shaders.isEmpty ? 0 : 10_000)
        if let clip {
            if place.reach == 0 { place.window = place.window.intersection(clip.boundingRect.offsetBy(dx: origin.x, dy: origin.y)) }
            if place.canCover {
                let parts = clip.solidParts.map { $0.offsetBy(dx: origin.x, dy: origin.y) }
                place.clips = place.clips.map { old in old.flatMap { a in parts.map { a.intersection($0) } }.filter { $0.width >= Covers.least && $0.height >= Covers.least } } ?? parts
            }
        }
        // The engine finds what is hidden in a large drawing by itself, which costs less.
        if !(isDrawing && children.count > 60) { for index in children.indices.reversed() { children[index].leaveOutHidden(&covers, origin, place) } }
        if let area = softEdge?.area, covers.hide(area.offsetBy(dx: origin.x, dy: origin.y), in: place) { softEdge = nil }
        switch content {
        case .glass(let glass):
            // Its shadow and what it bends reach a little further.
            let area = glass.shapes.reduce(CGRect.null) { $0.union($1.rect) }.insetBy(dx: -40, dy: -40)
            if covers.hide(area.offsetBy(dx: origin.x, dy: origin.y), in: place) { content = .group }
        case .shape(let path, .material, _): if covers.hide(path.boundingRect.offsetBy(dx: origin.x, dy: origin.y), in: place) { content = .group }
        case .shape(let path, .color(let color), let drawing) where place.canCover && color.opacity == 1 && !color.followsGlass && drawing.stroke == nil:
            let box = path.boundingRect
            trim(box, covers, origin, place)  // first, or it would hide itself
            if box.width >= Covers.least, box.height >= Covers.least { for part in path.solidParts { covers.add(part.offsetBy(dx: origin.x, dy: origin.y), place) } }
        case .shape(let path, _, let drawing) where drawing.stroke == nil: trim(path.boundingRect, covers, origin, place)
        case .image: trim(CGRect(origin: .zero, size: frame.size), covers, origin, place)
        default: break
        }
    }
    /// Leaves out a shape or picture, or cuts off the part that doesn't show.
    private mutating func trim(_ area: CGRect, _ covers: Covers, _ origin: CGPoint, _ place: Covers.Place) {
        guard area.width >= Covers.least, area.height >= Covers.least, let left = covers.rest(of: area.offsetBy(dx: origin.x, dy: origin.y), in: place) else { return }
        if left.isEmpty { content = .group } else if children.isEmpty, clip == nil, isDrawnAsIs { clip = Path(left.offsetBy(dx: -origin.x, dy: -origin.y)) }
    }
    /// Where the node and those in it draw, in its own coordinates. Nil where that isn't simple.
    private var drawnArea: CGRect? {
        guard transforms.allSatisfy(\.isAtRest), blurRadius == 0, softEdge == nil, shaders.isEmpty else { return nil }
        var area = CGRect.null
        switch content {
        case .group: break
        case .shape(let path, _, let drawing): area = path.boundingRect.insetBy(dx: -(drawing.stroke?.lineWidth ?? 0), dy: -(drawing.stroke?.lineWidth ?? 0))
        case .image: area = CGRect(origin: .zero, size: frame.size)
        case .text, .glass: return nil
        }
        for child in children where child.opacity > 0 {
            guard child.shadow == nil, let inner = child.drawnArea else { return nil }
            area = area.union(inner.offsetBy(dx: child.frame.minX, dy: child.frame.minY))
        }
        return area
    }
}
extension RenderTransform {
    fileprivate var isAtRest: Bool {
        switch self {
        case .scale(let x, let y, _): x == 1 && y == 1
        case .rotation(let radians, _): radians == 0
        default: false
        }
    }
}
private struct Covers {
    /// Smaller ones hide little, and looking at them takes time.
    static let least: CGFloat = 150
    struct Place {
        /// What can show at most.
        var window: CGRect
        /// Where everything shows that lies in one of these. Nil: everywhere.
        var clips: [CGRect]?
        /// How far around itself something here shows, through a shadow, blur or shader of its own or of what holds it.
        var reach: CGFloat = 0
        /// Whether what is drawn here ends up on the screen as it is.
        var canCover = true
    }
    private var areas: [CGRect] = []
    func mapped(_ change: (CGRect) -> CGRect) -> Covers { var result = self; result.areas = areas.map(change); return result }
    /// `contains` works with sums, which can be off in the last digit.
    private static func holds(_ a: CGRect, _ b: CGRect) -> Bool { b.minX > a.minX - 0.001 && b.minY > a.minY - 0.001 && b.maxX < a.maxX + 0.001 && b.maxY < a.maxY + 0.001 }
    mutating func add(_ area: CGRect, _ place: Place) {
        for part in place.clips?.map(area.intersection) ?? [area] where part.width >= Self.least && part.height >= Self.least && !areas.contains(where: { Self.holds($0, part) }) {
            areas.removeAll { Self.holds(part, $0) }
            areas.append(part)
        }
    }
    /// Glass and blurs beside a cover read a little of what is under its edge. So plain things count as hidden from this far inside.
    private static let margin: CGFloat = 60
    func hide(_ area: CGRect, in place: Place, margin: Bool = false) -> Bool {
        guard !areas.isEmpty else { return false }
        let near = place.reach + (margin ? Self.margin : 0), seen = area.insetBy(dx: -near, dy: -near).intersection(place.window)
        return seen.isEmpty || areas.contains { Self.holds($0, seen) }
    }
    /// What still shows of the area if a cover takes all of it above or below some height. Nil if nothing changes.
    func rest(of area: CGRect, in place: Place) -> CGRect? {
        if hide(area, in: place, margin: true) { return .zero }
        guard place.reach == 0 else { return nil }
        let window = place.window
        let seen = area.intersection(window), wide = area.insetBy(dx: -Self.margin, dy: 0).intersection(window)
        for cover in areas where cover.minX < wide.minX + 0.001 && cover.maxX > wide.maxX - 0.001 {
            let top = cover.minY + Self.margin, bottom = cover.maxY - Self.margin
            if cover.maxY > min(area.maxY + Self.margin, window.maxY) - 0.001, top > seen.minY, top < seen.maxY { return CGRect(x: seen.minX, y: seen.minY, width: seen.width, height: top - seen.minY) }
            if cover.minY < max(area.minY - Self.margin, window.minY) + 0.001, bottom < seen.maxY, bottom > seen.minY { return CGRect(x: seen.minX, y: bottom, width: seen.width, height: seen.maxY - bottom) }
        }
        return nil
    }
}
extension Path {
    /// Rectangles that this surely fills: all of a rectangle, and with round corners the parts between them.
    var solidParts: [CGRect] {
        if let plainRect { return [plainRect] }
        guard elements.count <= 60 else { return [] }
        // What the outline passes through: the ends and control points of each piece hold it.
        let box = boundingRect
        var pieces: [CGRect] = [], last = CGPoint.zero, start = CGPoint.zero
        func piece(_ points: CGPoint...) {
            let x = points.map(\.x) + [last.x], y = points.map(\.y) + [last.y]
            pieces.append(CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!))
            last = points.last!
        }
        for element in elements {
            switch element {
            case .move(let p):
                if last != start { piece(start) }  // filling closes what is open
                (last, start) = (p, p)
            case .line(let p): piece(p)
            case .quadCurve(let p, let c): piece(c, p)
            case .curve(let p, let a, let b): piece(a, b, p)
            case .closeSubpath: piece(start)
            }
        }
        if last != start { piece(start) }
        // Along each direction, as far as the corners reach.
        let near: CGFloat = 0.01, across = box.insetBy(dx: near, dy: near)
        let corners = pieces.filter { $0.width > near && $0.height > near }
        let top = corners.filter { $0.minY < box.midY }.map(\.maxY).max() ?? box.minY, bottom = corners.filter { $0.maxY > box.midY }.map(\.minY).min() ?? box.maxY
        let left = corners.filter { $0.minX < box.midX }.map(\.maxX).max() ?? box.minX, right = corners.filter { $0.maxX > box.midX }.map(\.minX).min() ?? box.maxX
        return [(box.minX, top, box.maxX, bottom), (left, box.minY, right, box.maxY)].compactMap { l, t, r, b in
            guard r - l > 1, b - t > 1 else { return nil }
            let part = CGRect(x: l, y: t, width: r - l, height: b - t), inner = part.intersection(across)
            return pieces.contains { $0.maxX > inner.minX && $0.minX < inner.maxX && $0.maxY > inner.minY && $0.minY < inner.maxY } || !contains(CGPoint(x: part.midX, y: part.midY)) ? nil : part
        }
    }
}
