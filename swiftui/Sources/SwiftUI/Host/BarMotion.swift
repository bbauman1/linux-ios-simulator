import Foundation

/// Parts of a navigation bar that go their own way while a page comes or goes, and what they are in.
enum BarElement { case page, bar, item, title, largeTitle, search, chevron, backTitle }

/// On iOS 18 the bar stays where it is while pages move below it: buttons fade in place, the title comes part of the way,
/// and the title of the page before turns into the label of the back button. This rearranges a finished drawing by how far
/// the upper page has come, so that pushes, pops and the swipe from the edge all look the same.
/// Fitted to a recording of iOS 18.0. The bar's background moves with its page.
enum BarMotion {
    /// How far the title comes from, as a part of the page's width.
    static let titleWay: CGFloat = 0.65
    private struct Page { var index: Int, path: [Int], x: CGFloat, width: CGFloat }
    private struct Piece { var part: BarElement, node: RenderNode }

    static func apply(to node: inout RenderNode) {
        guard !node.isDrawing, node.barElement != .page else { return }
        let pages = node.children.count < 2 ? [] : node.children.indices.compactMap { index in page(in: node.children[index]).map { Page(index: index, path: $0.path, x: $0.x, width: $0.width) } }
        guard pages.count > 1 else {
            for i in node.children.indices { apply(to: &node.children[i]) }
            return
        }
        let top = pages[pages.count - 1], below = pages[pages.count - 2]
        guard top.width > 0, abs(top.x) > 0.1 else { return }
        let part = min(max(1 - abs(top.x) / top.width, 0), 1), side: CGFloat = top.x < 0 ? -1 : 1
        let new = pieces(of: top, in: &node), old = pieces(of: below, in: &node)
        node.children += arrange(old: old, new: new, part: part, way: side * top.width, shift: below.x)
    }

    /// The page in a child of a stack, which only few views lie around. None while it is covered or zooms out of something.
    private static func page(in node: RenderNode) -> (path: [Int], x: CGFloat, width: CGFloat)? {
        var node = node, path: [Int] = [], x: CGFloat = 0
        for _ in 0..<8 {
            guard node.transforms.isEmpty else { return nil }
            x += node.frame.minX
            if node.barElement == .page { return node.children.isEmpty ? nil : (path, x, node.frame.width) }
            // A page that moves aside has a shade after it.
            guard let first = node.children.first else { return nil }
            path.append(0)
            node = first
        }
        return nil
    }
    /// Takes the parts out of a page's bar. They keep the places that they have when the page is at rest.
    private static func pieces(of page: Page, in stack: inout RenderNode) -> [Piece] {
        var found: [Piece] = []
        func take(_ node: inout RenderNode, _ origin: CGPoint, _ opacity: Double) {
            for i in node.children.indices.reversed() {
                let child = node.children[i]
                if let part = child.barElement, part != .bar, part != .page {
                    var piece = child
                    piece.frame.origin = CGPoint(x: origin.x + child.frame.minX, y: origin.y + child.frame.minY)
                    piece.opacity *= opacity
                    found.append(Piece(part: part, node: piece))
                    node.children.remove(at: i)
                } else if !child.isDrawing, !child.children.isEmpty {
                    take(&node.children[i], CGPoint(x: origin.x + child.frame.minX, y: origin.y + child.frame.minY), opacity * child.opacity)
                }
            }
        }
        /// Bars are drawn last, so this rarely looks at the page's content.
        func findBar(_ node: inout RenderNode, _ origin: CGPoint, _ opacity: Double) -> Bool {
            if node.barElement == .bar { take(&node, origin, opacity); return true }
            if node.isDrawing { return false }
            for i in node.children.indices.reversed() {
                let child = node.children[i]
                if findBar(&node.children[i], CGPoint(x: origin.x + child.frame.minX, y: origin.y + child.frame.minY), opacity * child.opacity) { return true }
            }
            return false
        }
        func descend(_ node: inout RenderNode, _ path: ArraySlice<Int>, _ y: CGFloat) {
            if let next = path.first { descend(&node.children[next], path.dropFirst(), y + node.children[next].frame.minY) } else { _ = findBar(&node, CGPoint(x: 0, y: y), 1) }
        }
        descend(&stack.children[page.index], page.path[...], stack.children[page.index].frame.minY)
        return found
    }
    private static func text(in node: RenderNode) -> String? {
        if case .text(let text) = node.content { return text.string }
        for child in node.children { if let text = text(in: child) { return text } }
        return nil
    }
    private static func arrange(old: [Piece], new: [Piece], part: Double, way: CGFloat, shift: CGFloat) -> [RenderNode] {
        var result: [RenderNode] = []
        func add(_ piece: Piece, _ opacity: Double, x: CGFloat = 0) {
            var node = piece.node
            node.opacity *= min(max(opacity, 0), 1)
            node.frame.origin.x += x
            if node.opacity > 0 { result.append(node) }
        }
        /// Draws a text on its way from one place and size to another.
        func add(_ piece: Piece, _ opacity: Double, from start: CGRect, to end: CGRect) {
            var node = piece.node
            func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * part }
            let scale = mix(start.width, end.width) / max(node.frame.width, 1)
            node.frame.origin = CGPoint(x: mix(start.midX, end.midX) - node.frame.width / 2, y: mix(start.midY, end.midY) - node.frame.height / 2)
            node.transforms.append(.scale(x: scale, y: scale, anchor: .center))
            node.opacity *= opacity
            if node.opacity > 0 { result.append(node) }
        }
        let label = new.first { $0.part == .backTitle }, hasChevron = old.contains { $0.part == .chevron }
        let source = old.first { $0.part == .largeTitle } ?? old.first { $0.part == .title }
        let turns = label.flatMap { label in source.map { text(in: $0.node) == text(in: label.node) && $0.node.frame.width > 0 && label.node.frame.width > 0 } } ?? false
        for piece in old {
            switch piece.part {
            case _ where turns && piece.node.id == source?.node.id: add(piece, 1 - part, from: piece.node.frame, to: label!.node.frame)
            case .title: add(piece, 1 - part, x: -way * titleWay * part)
            case .largeTitle, .backTitle: add(piece, 1 - part, x: shift)
            case .search: add(piece, 1, x: -way * part)
            case .chevron: if !new.contains(where: { $0.part == .chevron }) { add(piece, 1 - part) }
            default: add(piece, 1 - part)
            }
        }
        for piece in new {
            switch piece.part {
            case .title: add(piece, part, x: way * titleWay * (1 - part))
            case .backTitle: if turns { add(piece, part, from: source!.node.frame, to: piece.node.frame) } else { add(piece, part) }
            // It comes last, once the page has nearly arrived. Between two pages that both have one, it stays.
            case .chevron: add(piece, hasChevron ? 1 : (part - 0.89) / 0.1)
            case .largeTitle, .search: add(piece, 1, x: way * (1 - part))
            default: add(piece, part)
            }
        }
        return result
    }
}
extension View {
    func barElement(_ part: BarElement?) -> some View { effect { $0.barElement = part } }
}
