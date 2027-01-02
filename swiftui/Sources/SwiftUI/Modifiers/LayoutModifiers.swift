import Foundation

// MARK: - Frame

final class FrameItem: UnaryItem {
    let width: CGFloat?, height: CGFloat?, alignment: Alignment
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, width: CGFloat?, height: CGFloat?, alignment: Alignment) {
        // `width: .infinity` is a common slip. It counts as no width at all.
        func length(_ l: CGFloat?) -> CGFloat? { l.flatMap { $0.isFinite ? max($0, 0) : nil } }
        (self.width, self.height, self.alignment) = (length(width), length(height), alignment)
        super.init(base, id: id, env: env)
        traits.isSpacer = false
        traits.holdsOnlySpacer = false
        if height != nil { (traits.top, traits.bottom) = (nil, nil) }
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: width ?? p.width, height: height ?? p.height) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        if let width, let height { return CGSize(width: width, height: height) }
        let child = base.size(childProposal(p))
        return CGSize(width: width ?? child.width, height: height ?? child.height)
    }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint { alignedOrigin(p, alignment) }
}
extension UnaryItem {
    /// Aligns the child inside this item. The item's own guides are its default ones.
    func alignedOrigin(_ p: ProposedViewSize, _ alignment: Alignment) -> CGPoint {
        let size = size(p)
        return alignment.offset(of: base.dimensions(childProposal(p)), in: ViewDimensions(width: size.width, height: size.height) { _ in nil })
    }
}
final class FlexibleFrameItem: UnaryItem {
    struct Bounds {
        var minimum: CGFloat?, ideal: CGFloat?, maximum: CGFloat?
        func offer(_ proposed: CGFloat?) -> CGFloat? {
            guard let value = proposed ?? ideal else { return nil }
            return max(min(value, maximum ?? .infinity), minimum ?? -.infinity)
        }
        /// The frame follows the proposal between its limits. A missing limit is the child's size.
        func resolve(_ proposed: CGFloat?, child: CGFloat) -> CGFloat {
            if minimum == nil, maximum == nil { return proposed == nil ? ideal ?? child : child }
            var low = minimum ?? child
            let high = maximum.map { max($0, minimum ?? 0) } ?? max(child, low)
            low = min(low, high)
            return min(max(proposed ?? ideal ?? child, low), high)
        }
    }
    let width: Bounds, height: Bounds, alignment: Alignment
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, width: Bounds, height: Bounds, alignment: Alignment) {
        (self.width, self.height, self.alignment) = (width, height, alignment)
        super.init(base, id: id, env: env)
        traits.isSpacer = false
        traits.holdsOnlySpacer = false
        // Measured on iOS 18.0 and 27.2: what is inside the frame doesn't decide when a stack asks the frame.
        traits.layoutPriority = 0
        if height.minimum != nil || height.ideal != nil || height.maximum != nil { (traits.top, traits.bottom) = (nil, nil) }
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize {
        // A child that measured itself without a proposal is drawn with the size that its limits left it. Measured on iOS.
        var offer = measured(p)
        if offer.width == nil, width.maximum != nil || width.minimum != nil { offer.width = size(p).width }
        if offer.height == nil, height.maximum != nil || height.minimum != nil { offer.height = size(p).height }
        return offer
    }
    private func measured(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: width.offer(p.width), height: height.offer(p.height)) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let child = base.size(measured(p))
        return CGSize(width: width.resolve(p.width, child: child.width), height: height.resolve(p.height, child: child.height))
    }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint { alignedOrigin(p, alignment) }
}
extension View {
    nonisolated public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View {
        modifyItems { FrameItem($0, id: $1, env: $2, width: width, height: height, alignment: alignment) }
    }
    nonisolated public func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil,
                      minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> some View {
        modifyItems {
            FlexibleFrameItem($0, id: $1, env: $2, width: .init(minimum: minWidth, ideal: idealWidth, maximum: maxWidth),
                              height: .init(minimum: minHeight, ideal: idealHeight, maximum: maxHeight), alignment: alignment)
        }
    }
}

// MARK: - Padding, offset, position

final class PaddingItem: UnaryItem {
    let insets: EdgeInsets
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, insets: EdgeInsets) {
        self.insets = insets
        super.init(base, id: id, env: env)
        traits.isSpacer = false
        traits.holdsOnlySpacer = false
        traits.spacerEdges = []
        if insets.top != 0 { traits.top = nil }
        if insets.bottom != 0 { traits.bottom = nil }
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { p.inset(by: insets) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let child = base.size(childProposal(p))
        return CGSize(width: max(0, child.width + insets.width), height: max(0, child.height + insets.height))
    }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint { CGPoint(x: insets.leading, y: insets.top) }
}
final class OffsetItem: UnaryItem {
    let offset: CGSize
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, offset: CGSize) {
        self.offset = offset
        super.init(base, id: id, env: env)
    }
    // Only drawing moves. Layout and alignment keep the original place.
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let offset = CGSize(width: isRightToLeft ? -offset.width : offset.width, height: offset.height)
        var context = context
        if context.glassMemory != nil { context.glassOffset.width += offset.width; context.glassOffset.height += offset.height }
        return super.render(in: rect.offsetBy(dx: offset.width, dy: offset.height), p, context)
    }
}
final class PositionItem: UnaryItem {
    let position: CGPoint
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, position: CGPoint) {
        self.position = position
        super.init(base, id: id, env: env)
    }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let child = base.size(p)
        return p.replacingUnspecifiedDimensions(by: child)
    }
    override func explicitGuide(_ key: AlignmentKey, _ p: ProposedViewSize) -> CGFloat? { nil }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint {
        let child = base.size(p)
        return CGPoint(x: position.x - child.width / 2, y: position.y - child.height / 2)
    }
}
final class FixedSizeItem: UnaryItem {
    let horizontal: Bool, vertical: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, horizontal: Bool, vertical: Bool) {
        (self.horizontal, self.vertical) = (horizontal, vertical)
        super.init(base, id: id, env: env)
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: horizontal ? nil : p.width, height: vertical ? nil : p.height) }
}
final class AspectRatioItem: UnaryItem {
    let ratio: CGFloat?, mode: ContentMode
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, ratio: CGFloat?, mode: ContentMode) {
        (self.ratio, self.mode) = (ratio, mode)
        super.init(base, id: id, env: env)
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize {
        let ideal = base.size(.unspecified)
        let ratio = ratio ?? (ideal.height > 0 ? ideal.width / ideal.height : 1)
        guard ratio > 0 else { return p }
        switch (p.width, p.height) {
        case (nil, nil): return ProposedViewSize(ideal.width / max(ideal.height, 0.001) > ratio ? CGSize(width: ideal.width, height: ideal.width / ratio) : CGSize(width: ideal.height * ratio, height: ideal.height))
        case (let w?, nil): return .init(width: w, height: w / ratio)
        case (nil, let h?): return .init(width: h * ratio, height: h)
        case (let w?, let h?):
            let widthLimits = (w / ratio <= h) == (mode == .fit)
            return widthLimits ? .init(width: w, height: w / ratio) : .init(width: h * ratio, height: h)
        }
    }
}
final class GuideItem: UnaryItem {
    let key: AlignmentKey, value: (ViewDimensions) -> CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, key: AlignmentKey, value: @escaping (ViewDimensions) -> CGFloat) {
        (self.key, self.value) = (key, value)
        super.init(base, id: id, env: env)
    }
    override func explicitGuide(_ key: AlignmentKey, _ p: ProposedViewSize) -> CGFloat? {
        key == self.key ? value(base.dimensions(p)) : super.explicitGuide(key, p)
    }
}
final class TraitItem: UnaryItem {
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, change: (inout ItemTraits) -> Void) {
        super.init(base, id: id, env: env)
        change(&traits)
    }
}
extension View {
    func trait(_ change: @escaping (inout ItemTraits) -> Void) -> ItemModifierView<Self> { modifyItems { TraitItem($0, id: $1, env: $2, change: change) } }

    nonisolated public func padding(_ insets: EdgeInsets) -> some View { modifyItems { PaddingItem($0, id: $1, env: $2, insets: insets) } }
    nonisolated public func padding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View { padding(EdgeInsets(edges, length ?? 16)) }
    nonisolated public func padding(_ length: CGFloat) -> some View { padding(EdgeInsets(.all, length)) }
    nonisolated public func offset(_ offset: CGSize) -> some View { modifyItems { OffsetItem($0, id: $1, env: $2, offset: offset) } }
    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some View { offset(CGSize(width: x, height: y)) }
    nonisolated public func position(_ position: CGPoint) -> some View { modifyItems { PositionItem($0, id: $1, env: $2, position: position) } }
    nonisolated public func position(x: CGFloat = 0, y: CGFloat = 0) -> some View { position(CGPoint(x: x, y: y)) }
    nonisolated public func fixedSize(horizontal: Bool, vertical: Bool) -> some View { modifyItems { FixedSizeItem($0, id: $1, env: $2, horizontal: horizontal, vertical: vertical) } }
    nonisolated public func fixedSize() -> some View { fixedSize(horizontal: true, vertical: true) }
    nonisolated public func aspectRatio(_ aspectRatio: CGFloat? = nil, contentMode: ContentMode) -> some View { modifyItems { AspectRatioItem($0, id: $1, env: $2, ratio: aspectRatio, mode: contentMode) } }
    nonisolated public func aspectRatio(_ size: CGSize, contentMode: ContentMode) -> some View { aspectRatio(size.width / size.height, contentMode: contentMode) }
    nonisolated public func scaledToFit() -> some View { aspectRatio(contentMode: .fit) }
    nonisolated public func scaledToFill() -> some View { aspectRatio(contentMode: .fill) }
    nonisolated public func alignmentGuide(_ guide: HorizontalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { modifyItems { GuideItem($0, id: $1, env: $2, key: guide.key, value: computeValue) } }
    nonisolated public func alignmentGuide(_ guide: VerticalAlignment, computeValue: @escaping (ViewDimensions) -> CGFloat) -> some View { modifyItems { GuideItem($0, id: $1, env: $2, key: guide.key, value: computeValue) } }
    nonisolated public func layoutPriority(_ value: Double) -> some View { trait { $0.layoutPriority = value } }
    nonisolated public func zIndex(_ value: Double) -> some View { trait { $0.zIndex = value } }
    nonisolated public func tag<V: Hashable>(_ tag: V) -> some View { EnvironmentModifierView(content: self, key: .path(\EnvironmentValues.sidebarChosen), value: 0, isSame: { _ in false }, apply: { $0 = $0.choosing(tag) }).trait { $0.tag = AnyHashable(tag) } }
    /// Without `includeOptional`, a selection of type `V?` doesn't find the view.
    nonisolated public func tag<V: Hashable>(_ tag: V, includeOptional: Bool) -> some View { self.tag(tag).trait { $0.exactTag = includeOptional ? nil : ObjectIdentifier(V.self) } }
    nonisolated public func layoutValue<K: LayoutValueKey>(key: K.Type, value: K.Value) -> some View { trait { $0.layoutValues[ObjectIdentifier(key)] = value } }
}

// MARK: - Background and overlay

/// Draws a second view behind or in front of each item, sized by the item.
struct DecorationView<Content: View, Decoration: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, decoration: Decoration
    let alignment: Alignment, isBehind: Bool
    /// Edges on which the decoration grows under the bars, if it touches them.
    var ignoredEdges: Edge.Set = []
    /// Collects the layouts of the texts in the content.
    var layouts: TextLayouts? = nil
    /// Called with the new content before the decoration is made for the first time.
    var prepare: ((Node) -> Void)? = nil
    func makeNode(_ context: NodeContext) -> Node { DecorationNode<Content, Decoration>(context) }
}
final class DecorationNode<Content: View, Decoration: View>: Node {
    private var content: Node?, decoration: Node?
    /// Of every view after the first, by its item. Each has state of its own, and measures its own view.
    private var others: [Int: Node] = [:], first: Int?
    private var onMaterial: (parent: Int, env: EnvironmentValues)?
    override var children: [Node] { [content, decoration].compactMap { $0 } + (others.isEmpty ? [] : others.sorted { $0.key < $1.key }.map(\.value)) }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        let (views, isBehind, prepare): ((any View, any View), Bool, ((Node) -> Void)?) = apart { look(view, as: DecorationView<Content, Decoration>.self) { (($0.pointee.content, $0.pointee.decoration), $0.pointee.isBehind, $0.pointee.prepare) } }
        var inner = env
        // The content of `.background(.thinMaterial)` lies on it. Reuses the environment made before, to keep its identity.
        if isBehind, let surface = (views.1 as? any MaterialHolder)?.surface, env.surface != surface {
            if let onMaterial, onMaterial.parent == env.id { inner = onMaterial.env } else { inner.surface = surface; onMaterial = (env.id, inner) }
        }
        content = reconcile(content, views.0, inner)
        if decoration == nil, let content { prepare?(content) }
        decoration = reconcile(decoration, views.1, env)
        for (id, other) in others { others[id] = reconcile(other, views.1, env) }
    }
    /// Joined in the order of drawing, so a background comes before the content. Measured on iOS 18.0 and 27.2.
    override func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        guard (view as? DecorationView<Content, Decoration>)?.isBehind == true, let behind = decoration?.preference(key) else { return super.preference(key) }
        guard let content = content?.preference(key) else { return behind }
        var value = behind
        K.reduce(value: &value) { content }
        return value
    }
    private func decoration(for item: Int) -> Node? {
        if let other = others[item] { return other }
        if first == nil { first = item }
        if first == item { return decoration }
        let other = reconcile(nil, look(view, as: DecorationView<Content, Decoration>.self) { $0.pointee.decoration }, env)
        others[item] = other
        return other
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let (alignment, isBehind, ignoredEdges, layouts) = look(view, as: DecorationView<Content, Decoration>.self) { ($0.pointee.alignment, $0.pointee.isBehind, $0.pointee.ignoredEdges, $0.pointee.layouts) }
        let items = content?.items ?? [], isWhole = !items.contains { $0 is DeferredItem }  // rows that wait aren't known yet
        var seen: Set<Int> = []
        defer {
            if isWhole {
                for (id, other) in others where !seen.contains(id) { other.unmount(); others[id] = nil }
                if let first, !seen.contains(first) { self.first = nil }
            }
        }
        return items.wrapped { [host, id, env, weak self] item in
            if isWhole { seen.insert(item.id) }
            let decoration = self?.decoration(for: item.id)?.singleItem(alignment: alignment)
            return DecorationItem(item, id: host.itemID(id, item.id), env: env, decoration: decoration, alignment: alignment, isBehind: isBehind, ignoredEdges: ignoredEdges, layouts: layouts)
        }
    }
}
final class DecorationItem: UnaryItem {
    let decoration: LayoutItem?, alignment: Alignment, isBehind: Bool, ignoredEdges: Edge.Set, layouts: TextLayouts?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, decoration: LayoutItem?, alignment: Alignment, isBehind: Bool, ignoredEdges: Edge.Set, layouts: TextLayouts? = nil) {
        (self.decoration, self.alignment, self.isBehind, self.ignoredEdges, self.layouts) = (decoration, alignment, isBehind, ignoredEdges, layouts)
        super.init(base, id: id, env: env)
    }
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { super.findDrawnIDs(&ids) && decoration?.findDrawnIDs(&ids) != false }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        layouts?.collect(context.host)
        let content = super.render(in: rect, p, context)
        guard let decoration else { return content }
        let area = context.extended(rect, edges: ignoredEdges, beyond: context.barArea), offer = ProposedViewSize(area.size)
        var origin = alignment.offset(of: decoration.dimensions(offer), in: ignoredEdges.isEmpty ? dimensions(p) : ViewDimensions(width: area.width, height: area.height) { _ in nil })
        let size = decoration.size(offer)
        if isRightToLeft { origin.x = area.width - origin.x - size.width }
        let extra = decoration.render(in: CGRect(origin: area.origin + origin, size: size), offer, context)
        return isBehind ? extra + content : content + extra
    }
}
extension RenderContext {
    /// Grows a rect in local coordinates to the window edge, on the given edges where it touches
    /// the edge of the safe area.
    func extended(_ rect: CGRect, edges: Edge.Set, beyond safeArea: CGRect? = nil) -> CGRect {
        let safeArea = safeArea ?? self.safeArea
        guard !edges.isEmpty else { return rect }
        var (minX, minY, maxX, maxY) = (rect.minX + origin.x, rect.minY + origin.y, rect.maxX + origin.x, rect.maxY + origin.y)
        let slack: CGFloat = 0.5
        if edges.contains(.top), minY <= safeArea.minY + slack { minY = min(minY, container.minY) }
        if edges.contains(.bottom), maxY >= safeArea.maxY - slack { maxY = max(maxY, container.maxY) }
        if edges.contains(.leading), minX <= safeArea.minX + slack { minX = min(minX, container.minX) }
        if edges.contains(.trailing), maxX >= safeArea.maxX - slack { maxX = max(maxX, container.maxX) }
        return CGRect(x: minX - origin.x, y: minY - origin.y, width: maxX - minX, height: maxY - minY)
    }
}
/// Fills a shape with a style, for the shape-taking forms of background and overlay.
protocol MaterialHolder { var surface: Surface? { get } }
struct StyledShape<S: Shape, Style: ShapeStyle>: View, MaterialHolder {
    let shape: S, style: Style, fill: FillStyle
    nonisolated var surface: Surface? { (style as? Material ?? (style as? AnyShapeStyle)?.style as? Material).map { $0.level == 0 ? .ultraThinMaterial : $0.level == 1 ? .thinMaterial : .material } }
    var body: some View { shape.fill(style, style: fill) }
}
extension View {
    nonisolated public func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { DecorationView(content: self, decoration: content(), alignment: alignment, isBehind: true) }
    @_disfavoredOverload
    nonisolated public func background<V: View>(_ background: V, alignment: Alignment = .center) -> some View { DecorationView(content: self, decoration: background, alignment: alignment, isBehind: true) }
    nonisolated public func background(ignoresSafeAreaEdges edges: Edge.Set = .all) -> some View { background(BackgroundStyle(), ignoresSafeAreaEdges: edges) }
    // Inside `containerShape` it takes that shape, which Apple's sample apps rely on. Elsewhere it is a rectangle.
    nonisolated public func background<S: ShapeStyle>(_ style: S, ignoresSafeAreaEdges edges: Edge.Set = .all) -> some View {
        DecorationView(content: self, decoration: StyledShape(shape: ContainerRelativeShape(), style: style, fill: FillStyle()), alignment: .center, isBehind: true, ignoredEdges: edges)
    }
    nonisolated public func background<S: ShapeStyle, T: Shape>(_ style: S, in shape: T, fillStyle: FillStyle = FillStyle()) -> some View {
        DecorationView(content: self, decoration: StyledShape(shape: shape, style: style, fill: fillStyle), alignment: .center, isBehind: true)
    }
    nonisolated public func background<T: Shape>(in shape: T, fillStyle: FillStyle = FillStyle()) -> some View { background(BackgroundStyle(), in: shape, fillStyle: fillStyle) }
    nonisolated public func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { DecorationView(content: self, decoration: content(), alignment: alignment, isBehind: false) }
    @_disfavoredOverload
    nonisolated public func overlay<V: View>(_ overlay: V, alignment: Alignment = .center) -> some View { DecorationView(content: self, decoration: overlay, alignment: alignment, isBehind: false) }
    nonisolated public func overlay<S: ShapeStyle>(_ style: S, ignoresSafeAreaEdges edges: Edge.Set = .all) -> some View {
        DecorationView(content: self, decoration: StyledShape(shape: ContainerRelativeShape(), style: style, fill: FillStyle()), alignment: .center, isBehind: false, ignoredEdges: edges)
    }
    nonisolated public func overlay<S: ShapeStyle, T: Shape>(_ style: S, in shape: T, fillStyle: FillStyle = FillStyle()) -> some View {
        DecorationView(content: self, decoration: StyledShape(shape: shape, style: style, fill: fillStyle), alignment: .center, isBehind: false)
    }
    nonisolated public func border<S: ShapeStyle>(_ content: S, width: CGFloat = 1) -> some View { overlay { Rectangle().strokeBorder(content, lineWidth: width) } }
}

// MARK: - Safe area

public struct SafeAreaRegions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let container = Self(rawValue: 1), keyboard = Self(rawValue: 2), all = Self(rawValue: .max)
}
/// Bars: they take the safe area from the window again, so `ignoresSafeArea` around them changes nothing. Assumed from how
/// UIKit's controllers work; there is no picture from Apple's simulator yet.
class BarRoomItem: UnaryItem {
    /// Where the bars and pages go, and what they are told.
    func room(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> (CGRect, ProposedViewSize, RenderContext) {
        guard let free = context.barRoom else { return (rect, p, context) }
        let area = rect.intersection(free.offsetBy(dx: -context.origin.x, dy: -context.origin.y))
        guard !area.isEmpty else { return (rect, p, context) }
        var inner = context
        inner.safeArea = free
        return (area, ProposedViewSize(area.size), inner)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let (rect, p, context) = room(in: rect, p, context)
        return super.render(in: rect, p, context)
    }
}
/// A container that is a view of UIKit on iOS. It takes no touches outside its own area, however far things inside stick out.
final class TouchAreaItem: BarRoomItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let (rect, p, context) = room(in: rect, p, context)
        var node = RenderNode(id: id, frame: rect)
        node.touchArea = context.extended(rect, edges: .all).offsetBy(dx: -rect.minX, dy: -rect.minY)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        return [node]
    }
}
/// Leaves in its node how far bars and cutouts reach over the view, for one that takes care of that itself, such as a UIKit view.
final class CoveredEdgesItem: UnaryItem {
    private let hidden: Edge.Set
    override init(_ base: LayoutItem, id: Int, env: EnvironmentValues) { hidden = env.hiddenEdgeEffects; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let place = rect.offsetBy(dx: context.origin.x, dy: context.origin.y), free = context.barArea
        // A keyboard is no part of UIKit's safe area.
        let bottom = max(free.maxY, context.withoutKeyboard?.maxY ?? free.maxY)
        var node = RenderNode(id: id, frame: rect)
        node.coveredEdges = EdgeInsets(top: max(0, free.minY - place.minY), leading: max(0, free.minX - place.minX), bottom: max(0, place.maxY - bottom), trailing: max(0, place.maxX - free.maxX))
        let top = hidden.contains(.top) ? nil : context.fadeTop, end = hidden.contains(.bottom) ? nil : context.fadeBottom
        if top != nil || end != nil { node.veiledEdges = VeiledEdges(top: max(0, (top ?? 0) - place.minY), bottom: max(0, place.maxY - (end ?? place.maxY)), ownTop: max(0, (top ?? 0) - context.container.minY - context.host.safeAreaInsets.top)) }
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        return [node]
    }
}
@_spi(Host) extension View {
    /// It stands for a view of UIKit, which takes touches in all of its frame.
    nonisolated public func _tellingCoveredEdges() -> some View { contentShape(Rectangle()).modifyItems { CoveredEdgesItem($0, id: $1, env: $2) } }
}
final class IgnoresSafeAreaItem: UnaryItem {
    let edges: Edge.Set, regions: SafeAreaRegions, alignment: Alignment?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, edges: Edge.Set, regions: SafeAreaRegions, alignment: Alignment? = nil) {
        (self.edges, self.regions, self.alignment) = (edges, regions, alignment)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        // Measured on iOS 18.0 and 27.2: the view is first placed as if it respected the safe area. Where it then reaches an edge of
        // that, it gets the room beyond too, from which it is laid out again.
        var edges = edges, outer = context
        // The bottom edge belongs to the keyboard while there is one. Ignoring only that stops at the bars again.
        if !regions.contains(.keyboard), context.withoutKeyboard != nil { edges.remove(.bottom) }
        if !regions.contains(.container) {
            guard let free = context.withoutKeyboard, edges.contains(.bottom) else { return super.render(in: rect, p, context) }
            (edges, outer.container) = (.bottom, free)
        }
        let area = outer.extended(rect, edges: edges, beyond: context.barArea), offer = ProposedViewSize(area.size), size = base.size(offer)
        var inner = context
        inner.safeArea = context.safeArea.union(area.offsetBy(dx: context.origin.x, dy: context.origin.y))
        inner.barArea = context.barArea
        if regions.contains(.container) {
            var room = context.barRoom ?? context.barArea
            if regions.contains(.keyboard), let free = context.withoutKeyboard { room.size.height = max(room.maxY, free.maxY) - room.minY }
            inner.barRoom = room
        }
        // What does not fit starts at the top left, unless the app aligns it. A view of a fixed height at the top moves up to the edge, and
        // leaves its room below empty.
        let isAtTop = area.minY < rect.minY && area.maxY <= rect.maxY + 0.5 // Heights in thirds of a point don't add up exactly.
        var place = CGRect(x: max(area.midX - size.width / 2, area.minX), y: isAtTop ? area.minY : max(area.midY - size.height / 2, area.minY), width: size.width, height: size.height)
        if let alignment { place.origin = area.origin + alignment.offset(of: base.dimensions(offer), in: ViewDimensions(width: area.width, height: area.height) { _ in nil }) }
        return base.render(in: place, offer, inner)
    }
}
extension View {
    nonisolated public func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { modifyItems { IgnoresSafeAreaItem($0, id: $1, env: $2, edges: edges, regions: regions) } }
    /// The alignment places a view that doesn't fill the larger area.
    nonisolated public func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all, alignment: Alignment?) -> some View { modifyItems { IgnoresSafeAreaItem($0, id: $1, env: $2, edges: edges, regions: regions, alignment: alignment) } }
    nonisolated public func edgesIgnoringSafeArea(_ edges: Edge.Set) -> some View { ignoresSafeArea(edges: edges) }
    /// The content keeps clear of the bar, but what scrolls inside, and backgrounds, still reach under it.
    nonisolated public func safeAreaInset<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View {
        SafeAreaInsetView(content: self, bar: content(), edge: edge, alignment: alignment, spacing: spacing ?? 8, isBar: false)
    }
    /// The same at a side. The bar is offered the full height.
    nonisolated public func safeAreaInset<V: View>(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View {
        SideInsetView(content: self, bar: content(), edge: edge, alignment: alignment, spacing: spacing ?? 8)
    }
    nonisolated public func safeAreaBar<V: View>(edge: HorizontalEdge, alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View {
        SideInsetView(content: self, bar: content(), edge: edge, alignment: alignment, spacing: spacing ?? 0)
    }
    /// On iOS 26 and later, what scrolls under the bar is blurred and fades out. The space is 0, measured on iOS 27.2.
    nonisolated public func safeAreaBar<V: View>(edge: VerticalEdge, alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> V) -> some View {
        SafeAreaInsetView(content: self, bar: content(), edge: edge, alignment: alignment, spacing: spacing ?? 0, isBar: true)
    }
}
/// Makes any content count as one layout child.
struct Single<Content: View>: View { let content: Content; var body: some View { ZStack { content } } }
/// A page: several views in it without a stack are below each other.
struct Page<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content
    func makeNode(_ context: NodeContext) -> Node { PageNode<Content>(context) }
}
/// For a host that puts a layout of its own around the page
@_spi(Host) @MainActor public func page(_ content: some View) -> some View { Page(content: content) }
final class PageNode<Content: View>: Node {
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { (view as! Page<Content>).content as any View }, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] { child?.pageItem().map { [$0] } ?? [] }
}
/// What `aspectRatio` returns on iOS. Packages use it by its name for views that have an `aspectRatio` of their own.
public struct _AspectRatioLayout: ViewModifier {
    public var aspectRatio: CGFloat?, contentMode: ContentMode
    nonisolated public init(aspectRatio: CGFloat?, contentMode: ContentMode) { (self.aspectRatio, self.contentMode) = (aspectRatio, contentMode) }
    public func body(content: Content) -> some View { content.aspectRatio(aspectRatio, contentMode: contentMode) }
}
