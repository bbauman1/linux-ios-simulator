import Foundation

// `safeAreaInset` and `safeAreaBar`, and how scrolled content fades out under a bar.

struct SafeAreaInsetView<Content: View, Bar: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, bar: Bar, edge: VerticalEdge, alignment: HorizontalAlignment, spacing: CGFloat, isBar: Bool
    func makeNode(_ context: NodeContext) -> Node { SafeAreaInsetNode<Content, Bar>(context) }
}
final class SafeAreaInsetNode<Content: View, Bar: View>: Node, BarNode {
    private var content: Node?, bar: Node?
    override var children: [Node] { [content, bar].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let views: (any View, any View) = apart { look(view, as: SafeAreaInsetView<Content, Bar>.self) { ($0.pointee.content, $0.pointee.bar) } }
        content = reconcile(content, views.0, env)
        bar = reconcile(bar, views.1, env)
    }
    func isBar(_ child: Node) -> Bool { child !== content }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        guard let content = content?.pageItem() else { return [] }
        let view = view as! SafeAreaInsetView<Content, Bar>
        return [SafeAreaInsetItem(content, id: host.itemID(id, 0), env: env, bar: bar?.singleItem(alignment: Alignment(horizontal: view.alignment, vertical: .center)), edge: view.edge, alignment: view.alignment, spacing: view.spacing,
                                  fades: view.isBar && env.usesGlass)]
    }
}
final class SafeAreaInsetItem: UnaryItem {
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { false }
    let bar: LayoutItem?, edge: VerticalEdge, alignment: HorizontalAlignment, spacing: CGFloat, fades: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, bar: LayoutItem?, edge: VerticalEdge, alignment: HorizontalAlignment, spacing: CGFloat, fades: Bool) {
        (self.bar, self.edge, self.alignment, self.spacing, self.fades) = (bar, edge, alignment, spacing, fades)
        super.init(base, id: id, env: env)
    }
    /// The bar is offered all the room but the gap, so one that can grow covers the page. Measured on iOS 18.0 and 27.2.
    private func barOffer(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: p.width, height: p.height.map { max(0, $0 - spacing) }) }
    private func barSize(_ p: ProposedViewSize) -> CGSize { bar?.size(barOffer(p)) ?? .zero }
    private func inset(_ p: ProposedViewSize) -> CGFloat { barSize(p).height + spacing }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: p.width, height: p.height.map { max(0, $0 - inset(p)) }) }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint { CGPoint(x: max(0, barSize(p).width - base.size(childProposal(p)).width) / 2, y: edge == .top ? inset(p) : 0) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let size = base.size(childProposal(p))
        return CGSize(width: max(size.width, barSize(p).width), height: size.height + inset(p))
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let room = inset(p), safe = context.safeArea, origin = context.origin
        var inner = context
        let offer = barOffer(.init(width: rect.width, height: p.height)), size = bar?.size(offer) ?? .zero
        var barNodes: [RenderNode] = []
        if let bar {
            var x = ViewDimensions(width: rect.width, height: rect.height) { _ in nil }[alignment] - bar.dimensions(offer)[alignment]
            if isRightToLeft { x = rect.width - x - size.width }
            barNodes = bar.render(in: CGRect(x: rect.minX + x, y: edge == .top ? rect.minY : rect.maxY - size.height, width: size.width, height: size.height), offer, context)
        }
        // Beside the bar, not at the edge of the screen, content reaches no further than the bar does.
        if edge == .bottom {
            let end = origin.y + rect.maxY
            if end < safe.maxY - 0.5 { inner.container.size.height = max(0, end - inner.container.minY) }
            inner.safeArea.size.height = max(0, min(safe.maxY, end - room) - safe.minY)
            if fades {
                inner.fadeBottom = end - room
                inner.fadePush.bottom = max(inner.fadePush.bottom, EdgeFade.push(of: barNodes, in: (rect.maxY - size.height)...rect.maxY, from: inner.container.maxY - origin.y, towardsEnd: true))
            }
        } else {
            let start = origin.y + rect.minY, top = max(safe.minY, start + room)
            if start > safe.minY + 0.5 { inner.container = CGRect(x: inner.container.minX, y: start, width: inner.container.width, height: max(0, inner.container.maxY - start)) }
            inner.safeArea = CGRect(x: safe.minX, y: top, width: safe.width, height: max(0, safe.maxY - top))
            if fades {
                // Bars around this one are in its safe area too, so the outermost bar says how much the status bar takes.
                if inner.fadeTop == nil { inner.fadeSafeTop = start > safe.minY + 0.5 ? 0 : min(safe.minY - context.container.minY, context.host.safeAreaInsets.top) }
                inner.fadeTop = start + room
                inner.fadePush.top = max(inner.fadePush.top, EdgeFade.push(of: barNodes, in: rect.minY...(rect.minY + size.height), from: inner.container.minY + inner.fadeSafeTop - origin.y, towardsEnd: false))
            }
        }
        return super.render(in: rect, p, inner) + barNodes
    }
}

/// An `EmptyView`. In a stack or a list it is nothing. But the bar of a `safeAreaInset` is always a view: an empty one takes all the
/// room, and a background behind it covers the page, as on iOS 18.0 and 27.2.
final class EmptyNode: Node {
    override func makeItems() -> [LayoutItem] {
        var node: Node = self
        while let parent = node.parent {
            if let parent = parent as? any BarNode { return parent.isBar(node) ? [EmptyItem(id: host.itemID(id, 0))] : [] }
            // Modifiers, and the app's own views, which are no more than their body. Ours can be controls.
            guard parent is any ModifierNode || parent.view is any ModifierBodyView || (parent as? EvaluatingNode)?.runsAppCode == true, parent.children.first === node else { break }
            node = parent
        }
        return []
    }
}
private final class EmptyItem: LayoutItem {
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
}
/// A node with a bar at the top or bottom edge.
@MainActor private protocol BarNode: Node { func isBar(_ child: Node) -> Bool }
/// Nodes that change how their first child looks, wherever that is.
@MainActor private protocol ModifierNode: Node {}
extension ItemModifierNode: ModifierNode {}
extension DecorationNode: ModifierNode {}
extension EnvironmentNode: ModifierNode {}
extension ProxyNode: ModifierNode {}
private protocol ModifierBodyView {}
extension ModifierBody: ModifierBodyView {}

/// A bar at a side. The content keeps clear of it, while backgrounds and what scrolls reach under it.
struct SideInsetView<Content: View, Bar: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, bar: Bar, edge: HorizontalEdge, alignment: VerticalAlignment, spacing: CGFloat
    func makeNode(_ context: NodeContext) -> Node { SideInsetNode<Content, Bar>(context) }
}
final class SideInsetNode<Content: View, Bar: View>: Node {
    private var content: Node?, bar: Node?
    override var children: [Node] { [content, bar].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let views: (any View, any View) = apart { look(view, as: SideInsetView<Content, Bar>.self) { ($0.pointee.content, $0.pointee.bar) } }
        content = reconcile(content, views.0, env)
        bar = reconcile(bar, views.1, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        guard let content = content?.pageItem() else { return [] }
        let view = view as! SideInsetView<Content, Bar>
        return [SideInsetItem(content, id: host.itemID(id, 0), env: env, bar: bar?.singleItem(alignment: Alignment(horizontal: .center, vertical: view.alignment)), edge: view.edge, alignment: view.alignment, spacing: view.spacing)]
    }
}
final class SideInsetItem: UnaryItem {
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { false }
    let bar: LayoutItem?, edge: HorizontalEdge, alignment: VerticalAlignment, spacing: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, bar: LayoutItem?, edge: HorizontalEdge, alignment: VerticalAlignment, spacing: CGFloat) {
        (self.bar, self.edge, self.alignment, self.spacing) = (bar, edge, alignment, spacing)
        super.init(base, id: id, env: env)
    }
    /// Without a bar there is no gap either.
    private func room(_ height: CGFloat?) -> CGFloat { bar.map { $0.size(ProposedViewSize(width: nil, height: height)).width + spacing } ?? 0 }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: p.width.map { max(0, $0 - room(p.height)) }, height: p.height) }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint {
        let height = bar?.size(ProposedViewSize(width: nil, height: p.height)).height ?? 0
        return CGPoint(x: edge == .leading ? room(p.height) : 0, y: max(0, height - base.size(childProposal(p)).height) / 2)
    }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let size = base.size(childProposal(p)), height = bar?.size(ProposedViewSize(width: nil, height: p.height)).height ?? 0
        return CGSize(width: size.width + room(p.height), height: max(size.height, height))
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard let bar else { return super.render(in: rect, p, context) }
        let offer = ProposedViewSize(width: nil, height: rect.height), size = bar.size(offer), room = size.width + spacing, safe = context.safeArea
        let isLeft = (edge == .leading) != isRightToLeft
        let y = ViewDimensions(width: rect.width, height: rect.height) { _ in nil }[alignment] - bar.dimensions(offer)[alignment]
        let barNodes = bar.render(in: CGRect(x: isLeft ? rect.minX : rect.maxX - size.width, y: rect.minY + y, width: size.width, height: size.height), offer, context)
        var inner = context
        let left = isLeft ? max(safe.minX, context.origin.x + rect.minX + room) : safe.minX, right = isLeft ? safe.maxX : min(safe.maxX, context.origin.x + rect.maxX - room)
        inner.safeArea = CGRect(x: left, y: safe.minY, width: max(0, right - left), height: safe.height)
        return super.render(in: rect, p, inner) + barNodes
    }
}

private struct HidesEdgeEffectKey: EnvironmentKey { static var defaultValue: Edge.Set { [] } }
private struct SoftEdgeEffectKey: EnvironmentKey { static var defaultValue: Edge.Set { [] } }
extension EnvironmentValues { var softEdgeEffects: Edge.Set { get { self[SoftEdgeEffectKey.self] } set { self[SoftEdgeEffectKey.self] = newValue } } }
/// Whether the page that scrolls has the gray background of grouped lists, which bars then show too.
private struct IsGroupedPageKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isGroupedPage: Bool { get { self[IsGroupedPageKey.self] } set { self[IsGroupedPageKey.self] = newValue } } }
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
    /// For `.soft`, every 15 points from where the fade begins: how far the blur reaches, how strong the content still is, and how
    /// much of a very wide blur is added. Fitted to the pages edge-heights and edge-chips in test app 18 on iOS 27.2.
    /// Behind the status bar it fades further than at the bottom.
    static let blurs = [0, 0.3, 0.55, 0.85, 1.4, 1.6, 2, 2.5, 2.5, 2.5, 2.5, 2.5], glowRadius: CGFloat = 25, step: CGFloat = 15
    static let strengths = (top: start + [0.17, 0.14, 0.1, 0.07, 0.05], bottom: start + [0.17, 0.15, 0.13, 0.12, 0.12])
    static let glows = (top: startGlows + [0.365, 0.365, 0.385, 0.41, 0.43], bottom: startGlows + [0.36, 0.36, 0.345, 0.34, 0.34])
    private static let start = [1, 0.95, 0.81, 0.64, 0.47, 0.305, 0.205], startGlows = [0, 0.035, 0.12, 0.2, 0.265, 0.34, 0.38]
    /// Behind the status bar of an iPad with tabs at the top the content doesn't fade. It is a little blurred, and mixed with a very wide
    /// blur of itself. How much of that, evenly spaced from the end of the status bar to the edge of the screen, measured on iOS 27.2.
    static let mix = [0, 0.03, 0.135, 0.29, 0.48, 0.6, 0.63, 0.63, 0.63]
    /// How far a fade reaches from the end of the scroll view, and how much it is compressed.
    struct Reach { var length: CGFloat, scale: CGFloat = 1, isMix = false }
    /// The fade keeps its place at the edge of the screen under bars of any height. Only low bars compress it, and what is in a
    /// bar pushes it further in.
    static func reach(under bar: CGFloat, safeArea: CGFloat, push: CGFloat) -> Reach? {
        guard bar > 0.5 else { return nil }
        let full = 120 + safeArea, scale = min((bar + 40) / full, 1)
        return Reach(length: full * scale + push, scale: scale)
    }
    /// How far the contents of a bar push the fade. Lines and empty space don't count, nor does what reaches out of the bar towards
    /// the page, such as a label in an overlay. The nodes lie in the coordinates of `edge` and `bar`.
    static func push(of nodes: [RenderNode], in bar: ClosedRange<CGFloat>, from edge: CGFloat, towardsEnd: Bool) -> CGFloat {
        var most: CGFloat = 0
        func look(_ nodes: [RenderNode], _ origin: CGFloat) {
            for node in nodes where node.opacity > 0.01 {
                let counts: Bool = switch node.content {
                case .group: false
                case .shape(_, .color(let color), let drawing): drawing.stroke == nil && color.opacity > 0.01
                case .shape(_, _, let drawing): drawing.stroke == nil
                default: true
                }
                let from = origin + node.frame.minY, to = from + node.frame.height
                if counts, towardsEnd ? from > bar.lowerBound - 1 : to < bar.upperBound + 1 { most = max(most, (towardsEnd ? edge - from : to - edge) - 80.5 - node.frame.height / 4) }
                look(node.children, from)
            }
        }
        look(nodes, 0)
        return most
    }
    /// Draws `children` sharp in the middle of `area`, and blurred and fading towards its ends.
    static func apply(_ children: [RenderNode], in area: CGRect, top: Reach?, bottom: Reach?, id: Int) -> [RenderNode] {
        // Whole points, so that no pixel is in two parts
        let start = min(max(top?.length ?? 0, 0), area.height).rounded(), end = max(min(area.height - (bottom?.length ?? 0), area.height), start).rounded()
        guard start > 0.5 || end < area.height - 0.5 else { return children }
        func strip(_ step: Int, _ from: CGFloat, _ to: CGFloat, towardsEnd: Bool) -> RenderNode {
            var strip = RenderNode(id: -id - (step << 41), frame: CGRect(origin: .zero, size: area.size))
            strip.allowsHitTesting = false
            strip.accessibility = AccessibilityProperties(element: .ignoreChildren)
            strip.accessibility?.isHidden = true
            // The fade can be longer than the room for it.
            let scale = (towardsEnd ? bottom : top)?.scale ?? 1, spacing: CGFloat = Self.step * scale
            let fade = min(CGFloat(blurs.count - 1) * spacing, to - from), last = Double(fade / spacing)
            func values(_ all: [Double]) -> [Double] {
                (0..<all.count).map {
                    let at = last * Double($0) / Double(all.count - 1), i = min(Int(at), all.count - 2)
                    return all[i] + (all[i + 1] - all[i]) * (at - Double(i))
                }
            }
            strip.clip = Path(CGRect(x: 0, y: from, width: area.width, height: to - from))
            var faded = RenderNode(id: -id - (step << 41) - 1, frame: strip.frame)
            if !towardsEnd, top?.isMix == true {
                faded.softEdge = SoftEdge(area: CGRect(x: 0, y: from, width: area.width, height: to - from), towardsEnd: false, fade: to - from, blurs: mix.map { min($0 * 9, 2.5) }, strengths: mix.map { 1 - $0 }, glows: mix, glowRadius: glowRadius)
            } else { faded.softEdge = SoftEdge(area: CGRect(x: 0, y: from, width: area.width, height: to - from), towardsEnd: towardsEnd, fade: fade, blurs: values(blurs), strengths: values(towardsEnd ? strengths.bottom : strengths.top), glows: values(towardsEnd ? glows.bottom : glows.top), glowRadius: glowRadius) }
            faded.children = children.compactMap { $0.echo(step + 1, from: towardsEnd ? from - 2 * glowRadius : from, to: towardsEnd ? to : to + 2 * glowRadius) }
            strip.children = [faded]
            return strip
        }
        var sharp = RenderNode(id: -id - (30 << 41), frame: CGRect(origin: .zero, size: area.size))
        sharp.children = children
        sharp.clip = Path(CGRect(x: 0, y: start, width: area.width, height: end - start))
        sharp.clipLetsTouchesIn = true
        sharp.contentShape = Path(CGRect(origin: .zero, size: area.size))
        return [sharp] + (start > 0.5 ? [strip(31, 0, start, towardsEnd: false)] : []) + (end < area.height - 0.5 ? [strip(35, end, area.height, towardsEnd: true)] : [])
    }
}
