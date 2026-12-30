import Foundation

// `safeAreaInset` and `safeAreaBar`, and how scrolled content fades out under a bar.

struct SafeAreaInsetView<Content: View, Bar: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, bar: Bar, edge: VerticalEdge, alignment: HorizontalAlignment, spacing: CGFloat, isBar: Bool
    func makeNode(_ context: NodeContext) -> Node { SafeAreaInsetNode<Content, Bar>(context) }
}
final class SafeAreaInsetNode<Content: View, Bar: View>: Node {
    private var content: Node?, bar: Node?
    override var children: [Node] { [content, bar].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let view = view as! SafeAreaInsetView<Content, Bar>
        content = reconcile(content, view.content, env)
        bar = reconcile(bar, view.bar, env)
    }
    override func makeItems() -> [LayoutItem] {
        guard let content = content?.singleItem() else { return [] }
        let view = view as! SafeAreaInsetView<Content, Bar>
        return [SafeAreaInsetItem(content, id: host.itemID(id, 0), env: env, bar: bar?.singleItem(alignment: Alignment(horizontal: view.alignment, vertical: .center)), edge: view.edge, alignment: view.alignment, spacing: view.spacing,
                                  fades: view.isBar && env.usesGlass)]
    }
}
final class SafeAreaInsetItem: UnaryItem {
    let bar: LayoutItem?, edge: VerticalEdge, alignment: HorizontalAlignment, spacing: CGFloat, fades: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, bar: LayoutItem?, edge: VerticalEdge, alignment: HorizontalAlignment, spacing: CGFloat, fades: Bool) {
        (self.bar, self.edge, self.alignment, self.spacing, self.fades) = (bar, edge, alignment, spacing, fades)
        super.init(base, id: id, env: env)
    }
    private func barSize(_ width: CGFloat?) -> CGSize { bar?.size(ProposedViewSize(width: width, height: nil)) ?? .zero }
    private func inset(_ width: CGFloat?) -> CGFloat { barSize(width).height + spacing }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: p.width, height: p.height.map { max(0, $0 - inset(p.width)) }) }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint { CGPoint(x: max(0, barSize(p.width).width - base.size(childProposal(p)).width) / 2, y: edge == .top ? inset(p.width) : 0) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let size = base.size(childProposal(p)), bar = barSize(p.width)
        return CGSize(width: max(size.width, bar.width), height: size.height + bar.height + spacing)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let room = barSize(p.width).height + spacing, safe = context.safeArea, origin = context.origin
        var inner = context
        // Beside the bar, not at the edge of the screen, content reaches no further than the bar does.
        if edge == .bottom {
            let end = origin.y + rect.maxY
            if end < safe.maxY - 0.5 { inner.container.size.height = max(0, end - inner.container.minY) }
            inner.safeArea.size.height = max(0, min(safe.maxY, end - room) - safe.minY)
            if fades { inner.fadeBottom = end - room }
        } else {
            let start = origin.y + rect.minY, top = max(safe.minY, start + room)
            if start > safe.minY + 0.5 { inner.container = CGRect(x: inner.container.minX, y: start, width: inner.container.width, height: max(0, inner.container.maxY - start)) }
            inner.safeArea = CGRect(x: safe.minX, y: top, width: safe.width, height: max(0, safe.maxY - top))
            if fades { inner.fadeTop = start + room }
        }
        let content = super.render(in: rect, p, inner)
        guard let bar else { return content }
        let offer = ProposedViewSize(width: rect.width, height: nil), size = bar.size(offer)
        var x = ViewDimensions(width: rect.width, height: rect.height) { _ in nil }[alignment] - bar.dimensions(offer)[alignment]
        if isRightToLeft { x = rect.width - x - size.width }
        return content + bar.render(in: CGRect(x: rect.minX + x, y: edge == .top ? rect.minY : rect.maxY - size.height, width: size.width, height: size.height), offer, context)
    }
}

private struct HidesEdgeEffectKey: EnvironmentKey { static var defaultValue: Edge.Set { [] } }
private struct SoftEdgeEffectKey: EnvironmentKey { static var defaultValue: Edge.Set { [] } }
extension EnvironmentValues { var softEdgeEffects: Edge.Set { get { self[SoftEdgeEffectKey.self] } set { self[SoftEdgeEffectKey.self] = newValue } } }
extension EnvironmentValues { var hiddenEdgeEffects: Edge.Set { get { self[HidesEdgeEffectKey.self] } set { self[HidesEdgeEffectKey.self] = newValue } } }
extension View {
    nonisolated public func scrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View {
        transformEnvironment(\.hiddenEdgeEffects) { if hidden { $0.formUnion(edges) } else { $0.subtract(edges) } }
    }
}

extension View {
    /// `.automatic` looks like `.hard` on iOS 27.2.
    nonisolated public func scrollEdgeEffectStyle(_ style: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> some View {
        transformEnvironment(\.softEdgeEffects) { if style == .soft { $0.formUnion(edges) } else { $0.subtract(edges) } }
            .transformPreference(BarKey.self) { if edges.contains(.top) { $0.hasSoftEdge = style == .soft } }
    }
}

extension RenderNode {
    /// A second picture of the node that takes no part in touches or accessibility.
    func echo(_ step: Int) -> RenderNode { echo(step, with: children.map { $0.echo(step) }) }
    /// Only what may draw between two heights in the coordinates around the node, with room for shadows and blurs. Nil is nothing.
    func echo(_ step: Int, from: CGFloat, to: CGFloat) -> RenderNode? {
        // What moves or joins its contents is kept whole.
        guard transforms.isEmpty, shaders.isEmpty, mask == nil, blurRadius == 0, glassSpacing == nil, compositing == nil else { return echo(step) }
        let room = 40 + (shadow.map { $0.radius * 3 + abs($0.offset.height) } ?? 0), isNear = frame.maxY > from - room && frame.minY < to + room
        if !isNear, clip != nil { return nil }
        if shadow != nil { return isNear ? echo(step) : nil }
        if !isNear, children.isEmpty { return nil }
        let inside = children.compactMap { $0.echo(step, from: from - frame.minY, to: to - frame.minY) }
        if inside.isEmpty {
            if !isNear { return nil }
            if !children.isEmpty, case .group = content { return nil }
        }
        return echo(step, with: inside)
    }
    private func echo(_ step: Int, with children: [RenderNode]) -> RenderNode {
        var copy = self
        copy.id = -id - (step << 41)
        (copy.interaction, copy.contentShape, copy.match, copy.transition) = (nil, nil, nil, nil)
        copy.children = children
        copy.mask = mask?.map { $0.echo(step) }
        return copy
    }
}
enum EdgeFade {
    /// The same veil as under a navigation bar, from `top` up and from `bottom` down, where there is content.
    static func veils(in area: CGRect, top: CGFloat?, bottom: CGFloat?, paint: Paint, id: Int) -> [RenderNode] {
        func veil(_ step: Int, _ from: CGFloat, _ to: CGFloat) -> RenderNode {
            var node = RenderNode(id: -id - (step << 41), frame: CGRect(x: 0, y: from, width: area.width, height: to - from),
                                  content: .shape(Path(CGRect(x: 0, y: 0, width: area.width, height: to - from)), paint, ShapeDrawing()))
            node.allowsHitTesting = false
            return node
        }
        return (top.map { $0 > 0.5 ? [veil(31, 0, $0)] : [] } ?? []) + (bottom.map { $0 < area.height - 0.5 ? [veil(35, $0, area.height)] : [] } ?? [])
    }
    /// How far the blur reaches in each third of the fade, and after it, for `.soft`.
    static let blurs: [CGFloat] = [0.4, 1.6, 3, 3.5]
    /// Measured on iOS 27.2 under bars that take 194 and 222 points: content is untouched for 32 points, fades over the
    /// next 98, and then keeps a third of its strength. How that shrinks with lower bars is a guess.
    static let begins: CGFloat = 32, fades: CGFloat = 98, rest = 0.335
    /// Draws `children` sharp between `top` and `bottom`, and blurred and fading from there to the ends of `area`.
    /// `topFade` says how far from `top` the fade begins, negative for below it, and how long it is, where the bar's height doesn't.
    static func apply(_ children: [RenderNode], in area: CGRect, top: CGFloat?, bottom: CGFloat?, topFade: (begins: CGFloat, length: CGFloat)? = nil, id: Int) -> [RenderNode] {
        func scale(_ height: CGFloat) -> CGFloat { min(max(height, 0) / 194, 1) }
        let above = scale(top ?? 0), below = scale(area.height - (bottom ?? area.height))
        // Whole points, so that no pixel is in two parts
        let start = min(max((top ?? 0) - (topFade?.begins ?? begins * above), 0), area.height).rounded(), end = max(min((bottom ?? area.height) + begins * below, area.height), start).rounded()
        guard start > 0.5 || end < area.height - 0.5 else { return children }
        func strip(_ step: Int, _ from: CGFloat, _ to: CGFloat, towardsEnd: Bool) -> RenderNode {
            var strip = RenderNode(id: -id - (step << 41), frame: CGRect(origin: .zero, size: area.size))
            strip.allowsHitTesting = false
            strip.accessibility = AccessibilityProperties(element: .ignoreChildren)
            strip.accessibility?.isHidden = true
            let fade = min((towardsEnd ? fades * below : topFade?.length ?? fades * above).rounded(), to - from), third = fade / CGFloat(blurs.count - 1)
            for (index, blur) in blurs.enumerated() {
                let near = (third * CGFloat(index)).rounded(), far = index < blurs.count - 1 ? (third * CGFloat(index + 1)).rounded() : to - from, height = far - near, step = step + 1 + index
                let first = towardsEnd ? from + near : to - far
                if height < 0.01 { continue }
                var band = RenderNode(id: -id - (step << 41) - 1, frame: strip.frame), blurred = RenderNode(id: -id - (step << 41) - 2, frame: strip.frame)
                band.clip = Path(CGRect(x: 0, y: first, width: area.width, height: height))
                blurred.blurRadius = blur
                blurred.children = children.compactMap { $0.echo(step, from: first, to: first + height) }
                band.children = [blurred]
                strip.children.append(band)
            }
            let stops = (0...8).map { index -> Paint.Stop in
                let t = Double(index) / 8, at = fade * t / (to - from), strength = 1 - (1 - rest) * t * t * (3 - 2 * t)
                return .init(color: Color.Resolved(red: 0, green: 0, blue: 0, opacity: Float(strength)), location: towardsEnd ? at : 1 - at)
            }.sorted { $0.location < $1.location }
            strip.mask = [RenderNode(id: -id - (step << 41) - 3, frame: CGRect(x: 0, y: from, width: area.width, height: to - from),
                                     content: .shape(Path(CGRect(x: 0, y: 0, width: area.width, height: to - from)), .linear(stops, .top, .bottom), ShapeDrawing()))]
            return strip
        }
        var sharp = RenderNode(id: -id - (30 << 41), frame: CGRect(origin: .zero, size: area.size))
        sharp.children = children
        sharp.clip = Path(CGRect(x: 0, y: start, width: area.width, height: end - start))
        sharp.contentShape = Path(CGRect(origin: .zero, size: area.size))
        return [sharp] + (start > 0.5 ? [strip(31, 0, start, towardsEnd: false)] : []) + (end < area.height - 0.5 ? [strip(35, end, area.height, towardsEnd: true)] : [])
    }
}
