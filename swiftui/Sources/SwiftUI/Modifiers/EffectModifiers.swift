import Foundation

/// Puts the content in a render group of its own and configures the group.
final class EffectItem: UnaryItem {
    private let configure: (inout RenderNode) -> Void
    private let space: AnyHashable?, movesPlaces: Bool
    /// `movesPlaces` is for effects that change where the view seems to be for those who ask for its frame.
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, space: AnyHashable? = nil, movesPlaces: Bool = false, configure: @escaping (inout RenderNode) -> Void) {
        (self.configure, self.space, self.movesPlaces) = (configure, space, movesPlaces)
        super.init(base, id: id, env: env)
        // The bar draws the glass of this button, so it has to know how much of the button is seen.
        if traits.barGlass != nil {
            var node = RenderNode(id: id, frame: .zero)
            configure(&node)
            traits.barGlass?.opacity *= node.opacity
        }
    }
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { ids.append(id); return true }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context.moved(by: rect.origin)
        if let space {
            (inner.spaces[space], inner.spaceSizes[space]) = (inner.origin, rect.size)
            if inner.tilt != nil || !inner.spaceTilts.isEmpty { inner.spaceTilts[space] = inner.tilt }
        }
        if movesPlaces {
            var node = RenderNode(id: id, frame: CGRect(origin: inner.origin, size: rect.size))
            configure(&node)
            let own = node.placement
            if !own.isIdentity { inner.tilt = inner.tilt.map(own.concatenating) ?? own }
        }
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: CGRect(origin: .zero, size: rect.size), p, inner)
        ContainerArea.drawing(context.containerShape, at: inner.origin) { configure(&node) }
        if let interaction = node.interaction, !(inner.spaces.isEmpty && interaction.spaces.isEmpty) { interaction.spaces = inner.spaces }
        return [node]
    }
}
extension RenderNode { var bounds: CGRect { CGRect(origin: .zero, size: frame.size) } }

extension View {
    func effect(_ configure: @escaping (inout RenderNode) -> Void) -> ItemModifierView<Self> { modifyItems { EffectItem($0, id: $1, env: $2, configure: configure) } }
    func movingEffect(_ configure: @escaping (inout RenderNode) -> Void) -> ItemModifierView<Self> { modifyItems { EffectItem($0, id: $1, env: $2, movesPlaces: true, configure: configure) } }

    nonisolated public func opacity(_ opacity: Double) -> some View { effect { $0.opacity = opacity.isNaN ? 0 : opacity; $0.spreadsEffects = true } }
    /// Keeps the space but draws nothing and takes no input.
    nonisolated public func hidden() -> some View { effect { $0.opacity = 0; $0.accessibility = AccessibilityProperties(isHidden: true) } }
    nonisolated public func clipShape<S: Shape>(_ shape: S, style: FillStyle = FillStyle()) -> some View {
        modifyItems { base, id, env in
            let direction = env.layoutDirection
            return EffectItem(base, id: id, env: env) { $0.clip = shape.path(in: $0.bounds, direction); $0.clipsEvenOdd = style.isEOFilled }
        }
    }
    nonisolated public func clipped(antialiased: Bool = false) -> some View { clipShape(Rectangle()) }
    nonisolated public func cornerRadius(_ radius: CGFloat, antialiased: Bool = true) -> some View { clipShape(RoundedRectangle(cornerRadius: radius, style: .circular)) }
    nonisolated public func blur(radius: CGFloat, opaque: Bool = false) -> some View { effect { $0.blurRadius = radius } }
    nonisolated public func shadow(color: Color = Color(white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> some View {
        modifyItems { base, id, env in
            let shadow = ShadowEffect(color: color.resolve(in: env), radius: radius, offset: CGSize(width: x, height: y))
            return EffectItem(base, id: id, env: env) { $0.shadow = shadow; $0.spreadsEffects = true }
        }
    }
    nonisolated public func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some View { movingEffect { $0.transforms.append(.scale(x: x, y: y, anchor: anchor)) } }
    nonisolated public func scaleEffect(_ s: CGFloat, anchor: UnitPoint = .center) -> some View { scaleEffect(x: s, y: s, anchor: anchor) }
    nonisolated public func scaleEffect(_ s: CGSize, anchor: UnitPoint = .center) -> some View { scaleEffect(x: s.width, y: s.height, anchor: anchor) }
    /// Turns the other way where text runs from right to left. Measured on iOS 18.0 and 27.2.
    nonisolated public func rotationEffect(_ angle: Angle, anchor: UnitPoint = .center) -> some View {
        modifyItems { base, id, env in
            let radians = env.layoutDirection == .rightToLeft ? -angle.radians : angle.radians
            return EffectItem(base, id: id, env: env, movesPlaces: true) { $0.transforms.append(.rotation(radians: radians, anchor: anchor)) }
        }
    }
    /// The same way in every language, for our own controls.
    nonisolated func turned(_ angle: Angle) -> some View { effect { $0.transforms.append(.rotation(radians: angle.radians, anchor: .center)) } }

    nonisolated public func rotation3DEffect(_ angle: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some View {
        movingEffect { $0.transforms.append(.rotation3D(radians: angle.radians, axis: [axis.x, axis.y, axis.z].map { Double($0) }, anchor: anchor, anchorZ: anchorZ, perspective: perspective)) }
    }
    /// Effects further out apply to the view as a whole, not to each part of it.
    nonisolated public func compositingGroup() -> some View { effect { $0.compositing = .group } }
    nonisolated public func drawingGroup(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear) -> some View { effect { $0.compositing = .group } }
    nonisolated public func mask<Mask: View>(alignment: Alignment = .center, @ViewBuilder _ mask: () -> Mask) -> some View {
        MaskView(content: self, mask: mask().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment))
    }
    nonisolated public func mask<Mask: View>(_ mask: Mask) -> some View { self.mask { mask } }

    nonisolated public func contentShape<S: Shape>(_ shape: S, eoFill: Bool = false) -> some View {
        modifyItems { base, id, env in
            let direction = env.layoutDirection
            return EffectItem(base, id: id, env: env) { $0.contentShape = shape.path(in: $0.bounds, direction) }
        }
    }
    nonisolated public func allowsHitTesting(_ enabled: Bool) -> some View { effect { $0.allowsHitTesting = enabled } }
    func interactive(_ configure: @escaping @MainActor (Interaction) -> Void) -> some View {
        modifyItems { base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            configure(interaction)
            return EffectItem(base, id: id, env: env) { $0.interaction = interaction }
        }
    }
    nonisolated public func onTapGesture(count: Int = 1, perform action: @escaping () -> Void) -> some View { interactive { $0.onTap = action; $0.tapCount = count } }
    nonisolated public func onTapGesture(count: Int = 1, coordinateSpace: some CoordinateSpaceProtocol = .local, perform action: @escaping (CGPoint) -> Void) -> some View { gesture(SpatialTapGesture(count: count, coordinateSpace: coordinateSpace).onEnded { action($0.location) }) }
    @_disfavoredOverload nonisolated public func onTapGesture(count: Int = 1, coordinateSpace: CoordinateSpace, perform action: @escaping (CGPoint) -> Void) -> some View { gesture(SpatialTapGesture(count: count, coordinateSpace: coordinateSpace).onEnded { action($0.location) }) }
    nonisolated public func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, perform action: @escaping () -> Void, onPressingChanged: ((Bool) -> Void)? = nil) -> some View { interactive { $0.onLongPress = action; ($0.longPressDuration, $0.longPressDistance) = (minimumDuration, maximumDistance); $0.onPress = onPressingChanged } }
    nonisolated public func onLongPressGesture(minimumDuration: Double = 0.5, maximumDistance: CGFloat = 10, pressing: ((Bool) -> Void)?, perform action: @escaping () -> Void) -> some View { onLongPressGesture(minimumDuration: minimumDuration, maximumDistance: maximumDistance, perform: action, onPressingChanged: pressing) }
    nonisolated public func coordinateSpace<T: Hashable>(name: T) -> some View { modifyItems { EffectItem($0, id: $1, env: $2, space: AnyHashable(name)) { _ in } } }
    nonisolated public func coordinateSpace(_ name: NamedCoordinateSpace) -> some View { modifyItems { EffectItem($0, id: $1, env: $2, space: name.name) { _ in } } }

    // MARK: Accessibility

    func accessible(_ change: @escaping (inout AccessibilityProperties) -> Void) -> some View {
        effect { var properties = $0.accessibility ?? .init(); change(&properties); $0.accessibility = properties }
    }
    /// Names a control by its title when that isn't drawn.
    @ViewBuilder nonisolated func accessibilityTitle(_ title: Text?) -> some View {
        if let title {
            modifyItems { base, id, env in
                let string = title.resolve(in: env).string
                return EffectItem(base, id: id, env: env) { $0.accessibility = AccessibilityProperties(title: string) }
            }
        } else { self }
    }
    /// For UI tests, which look for bars, rows and alerts by their type.
    @ViewBuilder func testContainer(_ type: String, identifier: Text? = nil, label: Text? = nil) -> some View {
        if AccessibilityElement.isTested {
            modifyItems { base, id, env in
                let name = identifier?.resolve(in: env).string, title = label?.resolve(in: env).string
                return EffectItem(base, id: id, env: env) {
                    var properties = AccessibilityProperties()
                    (properties.container, properties.containerIdentifier, properties.containerLabel) = (.init(type: type), name, title)
                    $0.accessibility = properties
                }
            }
        } else { self }
    }
    /// For UI tests: whether something that is presented takes the touches on this.
    @ViewBuilder func testCovered(_ isCovered: Bool) -> some View {
        if AccessibilityElement.isTested {
            effect { if isCovered { $0.accessibility = AccessibilityProperties(); $0.accessibility?.details = .init(hittable: false) } }
        } else { self }
    }
    func testDetails(_ details: AccessibilityElement.Details) -> some View { accessible { $0.details = details } }
    nonisolated public func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> some View { accessible { $0.element = children.element } }
    nonisolated public func accessibilityLabel(_ label: Text) -> some View { modifyItems { base, id, env in
        let string = label.resolve(in: env).string
        return EffectItem(base, id: id, env: env) { $0.accessibility = AccessibilityProperties(label: string) }
    } }
    nonisolated public func accessibilityLabel(_ key: LocalizedStringKey) -> some View { accessibilityLabel(Text(key)) }
    @_disfavoredOverload nonisolated public func accessibilityLabel<S: StringProtocol>(_ label: S) -> some View { accessibilityLabel(Text(label)) }
    nonisolated public func accessibilityValue(_ value: Text) -> some View { modifyItems { base, id, env in
        let string = value.resolve(in: env).string
        return EffectItem(base, id: id, env: env) { $0.accessibility = AccessibilityProperties(value: string) }
    } }
    nonisolated public func accessibilityValue(_ key: LocalizedStringKey) -> some View { accessibilityValue(Text(key)) }
    @_disfavoredOverload nonisolated public func accessibilityValue<S: StringProtocol>(_ value: S) -> some View { accessibilityValue(Text(value)) }
    nonisolated public func accessibilityIdentifier(_ identifier: String) -> some View { accessible { $0.identifier = identifier } }
    nonisolated public func accessibilityHidden(_ hidden: Bool) -> some View { accessible { $0.isHidden = hidden } }
    nonisolated public func accessibilityAddTraits(_ traits: AccessibilityTraits) -> some View { accessible {
        if traits.contains(.isButton) { $0.role = "button" } else if traits.contains(.isHeader) { $0.role = "heading" } else if traits.contains(.isImage) { $0.role = "image" }
        if traits.contains(.isSelected) { $0.details = .init(selected: true) }
    } }

    // MARK: Animation

    nonisolated public func animation<V: Equatable>(_ animation: Animation?, value: V) -> some View { AnimatedView(content: self, animation: .use(animation), value: value) }
    @available(*, deprecated, message: "Use animation(_:value:) instead.")
    nonisolated public func animation(_ animation: Animation?) -> some View { ScopedAnimationView(content: self, scope: .use(animation)) }
    nonisolated public func transaction(_ transform: @escaping (inout Transaction) -> Void) -> some View { ScopedAnimationView(content: self, scope: .transaction(transform)) }
    /// Only for the changes that come with a new value.
    nonisolated public func transaction(value: some Equatable, _ transform: @escaping (inout Transaction) -> Void) -> some View { AnimatedView(content: self, animation: .transaction(transform), value: value) }
    /// Animates only what `body` adds to this view.
    nonisolated public func animation<V: View>(_ animation: Animation?, @ViewBuilder body: (PlaceholderContentView<Self>) -> V) -> some View {
        scoped({ _ in animation }, body)
    }
    nonisolated public func transaction<V: View>(_ transform: @escaping (inout Transaction) -> Void, @ViewBuilder body: (PlaceholderContentView<Self>) -> V) -> some View {
        scoped({
            var transaction = Transaction(animation: $0)
            transform(&transaction)
            return transaction.disablesAnimations ? nil : transaction.animation
        }, body)
    }
    /// The animation around the body is kept, and the view inside goes on with it.
    nonisolated private func scoped<V: View>(_ change: @escaping (Animation?) -> Animation?, _ body: (PlaceholderContentView<Self>) -> V) -> some View {
        let outer = OuterAnimation()
        let inside = ScopedAnimationView(content: self, scope: .transform { _ in outer.value })
        // The place of it all moves with everything else, so it has a node of its own.
        return ScopedAnimationView(content: body(PlaceholderContentView(view: AnyView(inside))), scope: .transform { outer.value = $0; return change($0) }).effect { _ in }
    }
}
final class OuterAnimation { var value: Animation? }
public struct AccessibilityChildBehavior: Hashable, Sendable {
    let element: AccessibilityProperties.Element
    public static let ignore = Self(element: .ignoreChildren), combine = Self(element: .combineChildren), contain = Self(element: .containChildren)
}
public struct AccessibilityTraits: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let isButton = Self(rawValue: 1), isHeader = Self(rawValue: 2), isSelected = Self(rawValue: 4), isImage = Self(rawValue: 8), isLink = Self(rawValue: 16), isStaticText = Self(rawValue: 32)
}

/// Says which animation the changes inside use, both for the drawing and for views with animatable data.
struct ScopedAnimationView<Content: View>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, scope: AnimationScope
    func makeNode(_ context: NodeContext) -> Node { ScopedAnimationNode<Content>(context) }
}
final class ScopedAnimationNode<Content: View>: Node {
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override var scopedAnimation: AnimationScope { view.map { look($0, as: ScopedAnimationView<Content>.self) { $0.pointee.scope } } ?? .inherited }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: ScopedAnimationView<Content>.self) { $0.pointee.content as any View } }, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        super.makeItems().map { EffectItem($0, id: host.itemID(id, $0.id), env: env) { [scope = scopedAnimation] in $0.animation = scope } }
    }
}

/// Tags the drawing with an animation on the updates in which `value` changes.
extension AnimationScope {
    static func transaction(_ transform: @escaping (inout Transaction) -> Void) -> Self {
        .transform { animation in
            var transaction = Transaction(animation: animation)
            transform(&transaction)
            return transaction.disablesAnimations ? nil : transaction.animation
        }
    }
}
struct AnimatedView<Content: View, V: Equatable>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, animation: AnimationScope, value: V
    func makeNode(_ context: NodeContext) -> Node { AnimatedNode<Content, V>(context) }
}
final class AnimatedNode<Content: View, V: Equatable>: Node {
    private var child: Node?
    /// The animation of the last change of the value, and the drawing it belongs to.
    private var active: (animation: AnimationScope, drawing: Int)?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override var scopedAnimation: AnimationScope {
        if let active, active.drawing == host.drawingCount { active.animation } else { .inherited }
    }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        let content: any View = apart {
            let old = self.view.map { look($0, as: AnimatedView<Content, V>.self) { $0.pointee.value } }
            super.update(view, env)
            return look(view, as: AnimatedView<Content, V>.self) { new in
                if let old { if old != new.pointee.value { active = (new.pointee.animation, host.drawingCount) } } else { host.hasNewAnimatedViews = true }
                return new.pointee.content
            }
        }
        child = reconcile(child, content, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        super.makeItems().map {
            EffectItem($0, id: host.itemID(id, $0.id), env: env) { [weak self] node in
                // Layout can run again later for other reasons, which this animation must not touch.
                if let self { node.animation = self.scopedAnimation }
            }
        }
    }
}

// MARK: - Geometry

public struct NamedCoordinateSpace: Hashable { let name: AnyHashable }
public struct LocalCoordinateSpace: Hashable { public init() {} }
public struct GlobalCoordinateSpace: Hashable { public init() {} }
public enum CoordinateSpace: Hashable {
    case global, local, named(AnyHashable)
    public var isGlobal: Bool { self == .global }
    public var isLocal: Bool { self == .local }
}
public protocol CoordinateSpaceProtocol { var coordinateSpace: CoordinateSpace { get } }
extension NamedCoordinateSpace: CoordinateSpaceProtocol { public var coordinateSpace: CoordinateSpace { .named(name) } }
extension LocalCoordinateSpace: CoordinateSpaceProtocol { public var coordinateSpace: CoordinateSpace { .local } }
extension GlobalCoordinateSpace: CoordinateSpaceProtocol { public var coordinateSpace: CoordinateSpace { .global } }
extension CoordinateSpaceProtocol where Self == GlobalCoordinateSpace { public static var global: Self { .init() } }
extension CoordinateSpaceProtocol where Self == LocalCoordinateSpace { public static var local: Self { .init() } }
extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace { public static func named(_ name: some Hashable) -> Self { .init(name: AnyHashable(name)) } }
extension CoordinateSpaceProtocol where Self == NamedCoordinateSpace {
    /// The visible part of the nearest scroll view, which starts where the content rests.
    public static var scrollView: Self { .init(name: ScrollSpace.any) }
    public static func scrollView(axis: Axis) -> Self { .init(name: axis == .vertical ? ScrollSpace.vertical : .horizontal) }
}
enum ScrollSpace { case any, vertical, horizontal }

/// Compared only by its place, because shapes can't be compared.
struct AreaAround: Equatable {
    var area: ContainerArea?
    static func == (a: Self, b: Self) -> Bool { a.area?.frame == b.area?.frame && (a.area == nil) == (b.area == nil) }
}
public struct GeometryProxy: Equatable {
    public let size: CGSize
    public let safeAreaInsets: EdgeInsets
    let origin: CGPoint
    let spaces: [AnyHashable: CGPoint]
    var spaceSizes: [AnyHashable: CGSize] = [:]
    /// See `RenderContext.tilt`.
    var tilt: ProjectionTransform?, spaceTilts: [AnyHashable: ProjectionTransform] = [:]
    /// The window's own bottom inset where the view reaches it, even inside `ignoresSafeArea`.
    var windowBottomInset: CGFloat = 0
    var around = AreaAround()
    /// For a folding iPhone's reserved regions, whose frames are mirrored like the views.
    var fold: DeviceFold?, isRightToLeft = false
    @_disfavoredOverload
    public func frame(in space: CoordinateSpace) -> CGRect {
        switch space {
        case .local: return CGRect(origin: .zero, size: size)
        case .global: return tilt.map { CGRect(origin: origin, size: size).around($0) } ?? CGRect(origin: origin, size: size)
        case .named(let name):
            let start = spaces[name] ?? .zero, frame = CGRect(origin: origin, size: size)
            // Effects around the space as well don't count
            guard let change = ProjectionTransform.change(from: tilt, to: spaces[name] == nil ? nil : spaceTilts[name]) else { return CGRect(origin: origin - start, size: size) }
            return frame.around(change).offsetBy(dx: -start.x, dy: -start.y)
        }
    }
    /// How round the view's corners are when they follow those of the container's shape. Nil without such a shape, or one that doesn't tell its corners.
    public var concentricCornerRadii: RectangleCornerRadii? { concentricCornerRadii(in: CGRect(origin: .zero, size: size)) }
    public func concentricCornerRadii(in rect: CGRect) -> RectangleCornerRadii? {
        guard var area = around.area, let shape = area.shape as? any RoundedRectangularShape, shape.corners(in: area.frame.size) != nil else { return nil }
        area.origin = origin
        return RectangleCornerRadii(topLeading: area.radius(.topLeading, for: rect), bottomLeading: area.radius(.bottomLeading, for: rect), bottomTrailing: area.radius(.bottomTrailing, for: rect), topTrailing: area.radius(.topTrailing, for: rect))
    }
    public func frame(in space: some CoordinateSpaceProtocol) -> CGRect { frame(in: space.coordinateSpace) }
    /// Where the named view or the scroll view around this one is, in the coordinates of this view. Without such a view it is nil.
    public func bounds(of space: NamedCoordinateSpace) -> CGRect? {
        guard let start = spaces[space.name], let size = spaceSizes[space.name] else { return nil }
        let frame = CGRect(origin: start, size: size)
        return (ProjectionTransform.change(from: spaceTilts[space.name], to: tilt).map(frame.around) ?? frame).offsetBy(dx: -origin.x, dy: -origin.y)
    }
}
public struct GeometryReader<Content: View>: View, PrimitiveView {
    public typealias Body = Never
    public var content: (GeometryProxy) -> Content
    nonisolated public init(@ViewBuilder content: @escaping (GeometryProxy) -> Content) { self.content = content }
    func makeNode(_ context: NodeContext) -> Node { GeometryNode<Content>(context) }
}
/// Builds its content during layout, once the size is known.
final class GeometryNode<Content: View>: EvaluatingNode {
    override var isExchangeable: Bool { true }
    override var isContainer: Bool { true }
    private var child: Node?
    private var proxy: GeometryProxy?
    override var children: [Node] { child.map { [$0] } ?? [] }
    private var isStale = true
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        isStale = true
    }
    override func reevaluate() {
        guard let proxy else { return }
        isStale = false
        let content = (view as! GeometryReader<Content>).content
        child = reconcile(child, evaluate { content(proxy) }, env)
    }
    func content(for proxy: GeometryProxy) -> [LayoutItem] {
        if isStale || proxy != self.proxy {
            self.proxy = proxy
            reevaluate()
            // What is above may show something that this content decides, such as a title.
            invalidateLayout()
        }
        return child?.items ?? []
    }
    override func makeItems() -> [LayoutItem] {
        // A custom transition still draws what has left the page, as it was last.
        var last: [LayoutItem] = []
        return [GeometryItem(id: host.itemID(id, 0), env: env) { [weak self] in
            if let self { last = self.content(for: $0) }
            return last
        }]
    }
}
extension RenderContext {
    func proxy(for rect: CGRect) -> GeometryProxy {
        let origin = origin + rect.origin, safe = safeArea
        let near = 0.01  // sums of thirds of a point are a little off
        let insets = EdgeInsets(top: origin.y <= safe.minY + near ? safe.minY - container.minY : 0, leading: origin.x <= safe.minX + near ? safe.minX - container.minX : 0,
                                bottom: origin.y + rect.height >= safe.maxY - near ? container.maxY - safe.maxY : 0,
                                trailing: origin.x + rect.width >= safe.maxX - near ? container.maxX - safe.maxX : 0)
        return GeometryProxy(size: rect.size, safeAreaInsets: insets, origin: origin, spaces: spaces, spaceSizes: spaceSizes, tilt: tilt, spaceTilts: spaceTilts, windowBottomInset: max(0, origin.y + rect.height - (container.maxY - host.safeAreaInsets.bottom)), around: AreaAround(area: containerShape))
    }
}
final class GeometryItem: LayoutItem {
    let env: EnvironmentValues, content: (GeometryProxy) -> [LayoutItem]
    init(id: Int, env: EnvironmentValues, content: @escaping (GeometryProxy) -> [LayoutItem]) {
        (self.env, self.content) = (env, content)
        super.init(id: id)
    }
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { false }
    override func computeSize(_ p: ProposedViewSize) -> CGSize { p.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var proxy = context.proxy(for: rect)
        (proxy.fold, proxy.isRightToLeft) = (env.deviceFold, env.layoutDirection == .rightToLeft)
        let items = content(proxy)
        // Children go to the top leading corner, one over the other.
        return items.flatMap { item -> [RenderNode] in
            let offer = ProposedViewSize(rect.size), size = item.size(offer)
            let x = env.layoutDirection == .rightToLeft ? rect.maxX - size.width : rect.minX
            return item.render(in: CGRect(x: x, y: rect.minY, width: size.width, height: size.height), offer, context)
        }
    }
}
/// Reports a view's geometry. UIKit asks for the size of a view before it has one itself, and what comes out then waits for the real one.
private struct GeometryChange<T: Equatable>: View {
    final class Held { var value: T? }
    let transform: (GeometryProxy) -> T, action: (T, T) -> Void
    @State private var held = Held()
    var body: some View {
        GeometryReader { proxy in Color.clear.onChange(of: transform(proxy), initial: true) { old, new in tell(old, new) } }
    }
    private func tell(_ old: T, _ new: T) {
        if let host = ViewHost.measured {
            let isFirst = held.value == nil, held = held, action = action
            held.value = new
            if isFirst { host.afterFirstSize.append { if let value = held.value { held.value = nil; action(value, value) } } }
        } else if held.value != nil { held.value = nil; action(new, new) } else { action(old, new) }
    }
}
extension View {
    // What measures the view takes no touches, so a large overlay that watches its frame leaves the page below usable.
    nonisolated public func onGeometryChange<T: Equatable>(for type: T.Type, of transform: @escaping (GeometryProxy) -> T, action: @escaping (T) -> Void) -> some View {
        onGeometryChange(for: type, of: transform) { _, new in action(new) }
    }
    /// The first call has the same value twice.
    nonisolated public func onGeometryChange<T: Equatable>(for type: T.Type, of transform: @escaping (GeometryProxy) -> T, action: @escaping (_ oldValue: T, _ newValue: T) -> Void) -> some View {
        background(alignment: .center) { GeometryChange(transform: transform, action: action).allowsHitTesting(false) }
    }
}
