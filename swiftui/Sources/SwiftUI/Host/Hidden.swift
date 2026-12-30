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
        guard opacity > 0.0019, transforms.allSatisfy(\.isAtRest) else { return }
        let origin = CGPoint(x: origin.x + frame.minX, y: origin.y + frame.minY)
        var place = place
        if !isDrawnAsIs { place.canCover = false }
        if let clip {
            place.window = place.window.intersection(clip.boundingRect.offsetBy(dx: origin.x, dy: origin.y))
            if place.canCover {
                let parts = clip.solidParts.map { $0.offsetBy(dx: origin.x, dy: origin.y) }
                place.clips = place.clips.map { old in old.flatMap { a in parts.map { a.intersection($0) } }.filter { $0.width >= Covers.least && $0.height >= Covers.least } } ?? parts
            }
        }
        if let shadow, let area = drawnArea {
            let reach = shadow.radius * 3 + max(abs(shadow.offset.width), abs(shadow.offset.height))
            if covers.hide(area.insetBy(dx: -reach, dy: -reach).offsetBy(dx: origin.x, dy: origin.y), in: place.window, margin: true) { (children, content) = ([], .group); return }
        }
        for index in children.indices.reversed() { children[index].leaveOutHidden(&covers, origin, place) }
        if let area = softEdge?.area, covers.hide(area.offsetBy(dx: origin.x, dy: origin.y), in: place.window) { softEdge = nil }
        switch content {
        case .glass(let glass):
            // Its shadow and what it bends reach a little further.
            let area = glass.shapes.reduce(CGRect.null) { $0.union($1.rect) }.insetBy(dx: -40, dy: -40)
            if covers.hide(area.offsetBy(dx: origin.x, dy: origin.y), in: place.window) { content = .group }
        case .shape(let path, .material, _): if covers.hide(path.boundingRect.offsetBy(dx: origin.x, dy: origin.y), in: place.window) { content = .group }
        case .shape(let path, .color(let color), let drawing) where place.canCover && color.opacity == 1 && drawing.stroke == nil:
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
        guard area.width >= Covers.least, area.height >= Covers.least, shadow == nil, let left = covers.rest(of: area.offsetBy(dx: origin.x, dy: origin.y), in: place.window) else { return }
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
        /// Whether what is drawn here ends up on the screen as it is.
        var canCover = true
    }
    private var areas: [CGRect] = []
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
    func hide(_ area: CGRect, in window: CGRect, margin: Bool = false) -> Bool {
        guard !areas.isEmpty else { return false }
        let near = margin ? Self.margin : 0, seen = area.insetBy(dx: -near, dy: -near).intersection(window)
        return seen.isEmpty || areas.contains { Self.holds($0, seen) }
    }
    /// What still shows of the area if a cover takes all of it above or below some height. Nil if nothing changes.
    func rest(of area: CGRect, in window: CGRect) -> CGRect? {
        if hide(area, in: window, margin: true) { return .zero }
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
            case .move(let p): (last, start) = (p, p)
            case .line(let p): piece(p)
            case .quadCurve(let p, let c): piece(c, p)
            case .curve(let p, let a, let b): piece(a, b, p)
            case .closeSubpath: piece(start)
            }
        }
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
