import Foundation

// Styles that also cast a shadow or mix with what is behind them, such as `.red.shadow(.drop(radius: 4))`.

public struct ShadowStyle: Equatable, Sendable {
    let color: Color, radius: CGFloat, offset: CGSize, isInner: Bool
    public static func drop(color: Color = .init(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> ShadowStyle {
        .init(color: color, radius: radius, offset: CGSize(width: x, height: y), isInner: false)
    }
    public static func inner(color: Color = .init(.sRGBLinear, white: 0, opacity: 0.55), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> ShadowStyle {
        .init(color: color, radius: radius, offset: CGSize(width: x, height: y), isInner: true)
    }
}
extension ShapeStyle {
    public func shadow(_ style: ShadowStyle) -> some ShapeStyle { _EffectShapeStyle(base: self, shadow: style) }
    public func blendMode(_ mode: BlendMode) -> some ShapeStyle { _EffectShapeStyle(base: self, blendMode: mode) }
}
extension ShapeStyle where Self == AnyShapeStyle {
    public static func shadow(_ style: ShadowStyle) -> AnyShapeStyle { AnyShapeStyle(_EffectShapeStyle(base: ForegroundStyle(), shadow: style)) }
    public static func opacity(_ opacity: Double) -> AnyShapeStyle { AnyShapeStyle(ForegroundStyle().opacity(opacity)) }
    public static func blendMode(_ mode: BlendMode) -> AnyShapeStyle { AnyShapeStyle(_EffectShapeStyle(base: ForegroundStyle(), blendMode: mode)) }
}
public struct _EffectShapeStyle<Base: ShapeStyle>: PaintableStyle {
    let base: Base
    var shadow: ShadowStyle?, blendMode: BlendMode?
    func paint(in env: EnvironmentValues) -> Paint { AnyShapeStyle(base).paint(in: env) }
    func effects(in env: EnvironmentValues) -> StyleEffects {
        var effects = AnyShapeStyle(base).effects(in: env)
        if let shadow {
            let effect = ShadowEffect(color: shadow.color.resolve(in: env), radius: shadow.radius, offset: shadow.offset)
            if shadow.isInner { effects.inner.append(effect) } else { effects.drops.append(effect) }
        }
        if let blendMode { effects.blendMode = blendMode }
        return effects
    }
}

/// What a style does beyond its paint.
struct StyleEffects {
    var drops: [ShadowEffect] = [], inner: [ShadowEffect] = [], blendMode: BlendMode?
    var isEmpty: Bool { drops.isEmpty && inner.isEmpty && blendMode == nil }

    /// The item, which draws one shape, text or symbol, with the effects around it.
    @MainActor func applied(to item: LayoutItem, _ node: Node) -> LayoutItem {
        guard !isEmpty else { return item }
        var item = item, part = 0
        func add(_ configure: @escaping (inout RenderNode) -> Void) {
            part += 1
            let traits = item.traits
            item = EffectItem(item, id: -node.host.itemID(node.id, 0) - ((60 + part) << 41), env: node.env, configure: configure)
            item.traits = traits
        }
        for shadow in inner { add { Self.addInner(shadow, to: &$0) } }
        for shadow in drops { add { [isPlain = inner.isEmpty] in $0.shadow = shadow; $0.spreadsEffects = isPlain } }  // inner ones cast no shadow of their own
        if let blendMode { add { $0.blendMode = blendMode } }
        return item
    }
    /// The shadow of what is around the drawing, which falls on the drawing: its color wherever the moved and blurred drawing isn't.
    private static func addInner(_ shadow: ShadowEffect, to node: inout RenderNode) {
        let reach = shadow.radius * 3 + max(abs(shadow.offset.width), abs(shadow.offset.height)), area = node.bounds.insetBy(dx: -reach, dy: -reach), drawing = node.children
        func id(_ n: Int) -> Int { node.id - (n << 48) }
        var moved = RenderNode(id: id(1), frame: node.bounds.offsetBy(dx: shadow.offset.width, dy: shadow.offset.height))
        moved.children = drawing.map { $0.silent }
        moved.blurRadius = shadow.radius
        var color = RenderNode(id: id(2), frame: area, content: .shape(Path(CGRect(origin: .zero, size: area.size)), .color(shadow.color), ShapeDrawing()))
        color.compositing = .sourceOut
        var around = RenderNode(id: id(3), frame: node.bounds)
        around.compositing = .group
        around.children = [moved, color]
        around.mask = drawing.map { $0.silent }
        node.children.append(around)
    }
}
extension RenderNode {
    /// A copy that only draws.
    fileprivate var silent: RenderNode {
        var copy = self
        (copy.interaction, copy.accessibility, copy.allowsHitTesting) = (nil, AccessibilityProperties(isHidden: true), false)
        copy.children = children.map(\.silent)
        return copy
    }
}
