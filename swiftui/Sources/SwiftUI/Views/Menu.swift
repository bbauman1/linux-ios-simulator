import Foundation

// MARK: - Floating content

/// Where the control that opens a menu or popover is, in the window.
final class FloatingAnchor {
    enum Style { case popover, menu, preview }
    nonisolated(unsafe) var frame = CGRect.zero, gap: CGFloat = 6, style = Style.popover
    /// The side of it where a popover should be, if there is room.
    nonisolated(unsafe) var edge: Edge?
    /// Trailing edge of the title in a button that shows the current choice. The menu lines up with it.
    nonisolated(unsafe) var titleEnd: CGFloat?
    /// Bar buttons take touches in the bar's whole height.
    nonisolated(unsafe) var minHeight: CGFloat = 0
    /// How far the glass of a bar button reaches beyond it at the sides.
    nonisolated(unsafe) var barMargin: CGFloat = 0
    /// Whether it is a button in a bar. There a popover hangs below it, and on glass covers it.
    nonisolated(unsafe) var isInBar = false
    /// How far a popover on an iPad reaches beyond the control's trailing edge.
    nonisolated(unsafe) var overhang: CGFloat = 0
    /// Whether the first choice of a menu is the one nearest to its button, and whether the menu is above that.
    nonisolated(unsafe) var isNearestFirst = false, isAbove = false
    /// On glass a menu opens upwards from buttons in the lower half of the screen, or of what the keyboard leaves of it.
    /// Measured with buttons at 376 and 590 points, and at 516 above a keyboard.
    nonisolated(unsafe) var opensUp = false
    /// Whether its menu on glass was open before.
    nonisolated(unsafe) var hasOpened = false
    /// What a held view looks like, drawn above the blurred screen while its menu is open.
    nonisolated(unsafe) var preview: [RenderNode] = [], previewShape: Path?
    /// The outline of the list row that is lifted instead of the view. The app may give the view an outline of its own.
    nonisolated(unsafe) var rowShape: Path?, hasOwnShape = false
    /// Whether the view had grown under the finger when the menu opened.
    nonisolated(unsafe) var wasResting = false
    /// Opens the context menu.
    nonisolated(unsafe) var open: (() -> Void)?
    /// What the app shows in place of the held view.
    nonisolated(unsafe) var ownPreview: RenderNode?
    /// What closing without a choice does.
    nonisolated(unsafe) var cancel: (() -> Void)?
    nonisolated init() {}
}
/// The context menus in a list row. iOS lifts the whole row for them, and holding it anywhere opens the first.
final class RowMenus { nonisolated(unsafe) var found: [(anchor: FloatingAnchor, isLifted: Bool)] = [] }
final class FloatingAnchorItem: UnaryItem {
    let anchor: FloatingAnchor, isLifted: Bool, usesGlass: Bool, isInBar: Bool
    /// How many controls under an open menu were rendered, so that the glass around one knows of it.
    nonisolated(unsafe) static var underMenus = 0
    nonisolated(unsafe) static weak var lastUnderMenu: FloatingAnchor?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor, isLifted: Bool = false) { (self.anchor, self.isLifted, usesGlass, isInBar) = (anchor, isLifted, env.usesGlass, env.isInBar); anchor.isInBar = env.isInBar; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        anchor.frame = CGRect(origin: context.origin + rect.origin, size: rect.size)
        if !isLifted { anchor.opensUp = anchor.frame.midY > context.safeArea.midY - 0.5 }
        let turnsToDrop = usesGlass && anchor.style == .menu
        guard anchor.style == .preview || isLifted || turnsToDrop else { return super.render(in: rect, p, context) }
        var node = RenderNode(id: id, frame: rect)
        node.children = super.render(in: node.bounds, p, context.moved(by: rect.origin))
        anchor.preview = node.children
        if turnsToDrop {
            if isLifted { anchor.hasOpened = true; Self.underMenus += 1; Self.lastUnderMenu = anchor }
            var button = RenderNode(id: -id - (1 << 46), frame: node.bounds)
            button.children = node.children
            button.opacity = isLifted ? 0 : 1
            // A node of its own, because the button's place in the page follows other animations.
            var thrown = RenderNode(id: -id - (1 << 47), frame: node.bounds)
            thrown.frame.origin.y = isLifted && !isInBar ? (anchor.opensUp ? 11 : -11) : 0
            if anchor.hasOpened {
                // The button is gone after 0.05 s. The closing menu throws it back, and it comes to rest from there.
                button.resetsAnimation = true
                thrown.animation = .use(isLifted ? .linear(duration: 0.01).delay(0.1) : .spring(response: 0.38, dampingFraction: 1).delay(0.22))
                button.animation = .use(.underMenu(isLifted))
            }
            thrown.children = [button]
            node.children = [thrown]
            return [node]
        }
        if anchor.style == .preview, !anchor.hasOwnShape, let row = context.rowMenus {
            // The row hides as a whole.
            row.found.append((anchor, isLifted))
        } else { node.opacity = isLifted ? 0 : 1 }
        return [node]
    }
}
/// Notes where the title of a pop-up button ends.
final class FloatingTitleItem: UnaryItem {
    let anchor: FloatingAnchor
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor) { self.anchor = anchor; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        anchor.titleEnd = context.origin.x + rect.maxX
        return super.render(in: rect, p, context)
    }
}
extension RenderNode {
    /// The same picture as a second part of the screen, which animates by itself.
    var copyWithOwnIDs: RenderNode {
        var copy = self
        copy.id = -id - (1 << 44)
        copy.children = children.map(\.copyWithOwnIDs)
        copy.mask = mask?.map(\.copyWithOwnIDs)
        return copy
    }
    /// The wide, soft shadow of floating panels. It leaves the panel's own area free, because the panel's material would
    /// show it.
    @MainActor static func panelShadow(id: Int, frame: CGRect, cornerRadius: CGFloat, isBubble: Bool = false, isGlass: Bool = false, foot: CGFloat? = nil, strength: CGFloat = 1) -> RenderNode {
        let reach: CGFloat = 170
        var node = RenderNode(id: id, frame: frame)
        let shape = SheetShape(radius: cornerRadius, bottomRadius: foot ?? cornerRadius, extra: 0).path(in: node.bounds)
        var panel = RenderNode(id: id - (1 << 42), frame: node.bounds)
        panel.content = .shape(shape, .color(.init(red: 0, green: 0, blue: 0)), ShapeDrawing())
        if isBubble {
            panel.shadow = ShadowEffect(color: .init(red: 0, green: 0, blue: 0, opacity: 0.42), radius: 70, offset: .zero)
        } else {
            // The shadow of a larger shape, which itself stays out of sight. Sizes measured on iOS 18.0 and 27.2, where it is a little green.
            let more = isGlass ? 40 : 44.4, grown = CGRect(x: -more, y: -more, width: frame.width + 2 * more, height: frame.height + 2 * more), away: CGFloat = 3000
            panel.frame.origin.x -= away
            panel.content = .shape(Path(grown), .color(.init(red: 0, green: 0, blue: 0)), ShapeDrawing())
            panel.shadow = ShadowEffect(color: isGlass ? .init(red: 0.055, green: 0.205, blue: 0, opacity: 0.108) : .init(red: 0, green: 0, blue: 0, opacity: 0.087 * Float(strength)), radius: isGlass ? 40 : 37.5, offset: CGSize(width: away, height: 0))
            if !isGlass { node.glassBlend = GlassBlend(isFill: false, isDark: false, isPanelShadow: true) }
        }
        var around = Path(node.bounds.insetBy(dx: -reach, dy: -reach))
        around.addPath(shape)
        var hole = RenderNode(id: id - (1 << 43), frame: node.bounds)
        hole.content = .shape(around, .color(.init(red: 0, green: 0, blue: 0)), ShapeDrawing(evenOdd: true))
        node.children = [panel]
        node.mask = [hole]
        node.allowsHitTesting = false
        return node
    }
}
/// Places its content next to the anchor, inside the safe area, and grows it out of the anchor.
final class FloatingItem: UnaryItem {
    let anchor: FloatingAnchor, usesGlass: Bool, isPad: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor) { (self.anchor, usesGlass, isPad) = (anchor, env.usesGlass, env.isWideWindow); super.init(base, id: id, env: env) }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let isMenu = anchor.style != .popover, isPreview = anchor.style == .preview
        var area = context.safeArea.insetBy(dx: isPad && !usesGlass && anchor.style == .menu ? 24 : isMenu ? 8 : isPad && usesGlass ? 20 : 16, dy: 8)
        // A menu on glass may lie over a bar button, right below the safe area.
        if usesGlass, anchor.style == .menu { area.origin.y -= 8; area.size.height += isPad || context.withoutKeyboard != nil ? 8 : 16 }
        // A held view grows, as far as the screen has room for it.
        let lift = isPreview && anchor.ownPreview == nil && anchor.frame.width > 0 ? min(1.13, (area.width - 16) / anchor.frame.width) : 1
        var from = isPreview ? anchor.frame.insetBy(dx: anchor.frame.width * (1 - lift) / 2, dy: anchor.frame.height * (1 - lift) / 2) : anchor.frame.insetBy(dx: -anchor.barMargin, dy: min(0, (anchor.frame.height - anchor.minHeight) / 2)), gap = isPreview ? isPad && !usesGlass ? 20.2 : 16 : anchor.gap
        let proposal = ProposedViewSize(width: area.width, height: area.height), size = base.size(proposal)
        if isPreview, let own = anchor.ownPreview {
            from = CGRect(origin: CGPoint(x: anchor.frame.midX - own.frame.width / 2, y: anchor.frame.midY - own.frame.height / 2), size: own.frame.size)
            from.origin.x = max(min(from.minX, area.maxX - from.width), area.minX)
            from.origin.y = max(min(from.minY, area.maxY - from.height - gap - size.height), area.minY)
        }
        var x: CGFloat
        // On glass a menu lies over its button, with the top in the same place or as low as there is room, and in the
        // middle. Where that is nearer than 16 points to the left side of the screen, it starts with the button. Nearer than that to the right side, it ends with the button.
        let covers = usesGlass && anchor.style == .menu
        if isMenu, !covers {
            // Under a list row from edge to edge, which shrinks, it starts at the row's edge.
            x = lift < 1 ? from.minX : from.midX - size.width / 2
            if let end = anchor.titleEnd, from.midX > area.midX { x = end + 16 - size.width }
        } else if covers, isPad { x = from.midX > area.midX ? from.maxX - size.width : from.minX }
        else if covers {
            x = from.midX - size.width / 2
            if x + size.width > area.maxX - 8 { x = min(from.maxX, area.maxX - 8) - size.width } else if x < area.minX + 8 {
                // A button at 36 points has its menu there, one at 20 has it at 16, and so has a picker in a row. Where between 20 and 36 it changes is a guess.
                x = anchor.titleEnd == nil && from.minX > area.minX + 20 ? from.minX : area.minX + 8
            }
        }
        else { x = from.midX > area.midX ? from.maxX + anchor.overhang - size.width : from.minX - anchor.overhang }
        x = min(max(x, area.minX), max(area.minX, area.maxX - size.width))
        let fitsBelow = from.maxY + gap + size.height <= area.maxY, fitsAbove = from.minY - gap - size.height >= area.minY
        let isBelow = covers ? !anchor.opensUp : (isPreview || !usesGlass && isMenu) && fitsBelow && fitsAbove ? from.midY < area.midY - 0.5 : fitsBelow || !fitsAbove && area.maxY - from.maxY >= from.minY - area.minY
        let y = min(max(covers ? (isBelow ? from.minY : from.maxY - size.height) : isBelow ? from.maxY + gap : from.minY - gap - size.height, area.minY), max(area.minY, area.maxY - size.height))
        anchor.isAbove = !isBelow
        let frame = CGRect(origin: CGPoint(x: x, y: y) - context.origin, size: size)
        var node = RenderNode(id: id, frame: frame)
        node.children = base.render(in: node.bounds, proposal, context.moved(by: frame.origin))
        // Keeps taps between the rows from closing it.
        node.contentShape = Path(node.bounds)
        let start = UnitPoint(x: size.width > 0 ? min(max((from.midX - x) / size.width, 0), 1) : 0.5, y: isBelow ? 0 : 1)
        let parts = [TransitionPart.opacity, .scale(x: 0.2, y: 0.2, anchor: start)]
        // As recorded on iOS 18.0: while a menu or a calendar grows or shrinks, its lowest part is missing.
        let cut = parts + [.cut(0.5, cornerRadius: FloatingMetrics.cornerRadius, isAbove: !isBelow)]
        node.transition = NodeTransition(insertion: cut, removal: cut)
        if usesGlass, isMenu {
            // It comes out of a small round drop in the held view.
            let drop = min(from.width, from.height, 44), middle = isPreview ? (isBelow ? from.maxY - drop / 2 : from.minY + drop / 2) : from.midY
            let grow = [TransitionPart.grow(from: CGRect(x: from.midX - x - drop / 2, y: middle - y - drop / 2, width: drop, height: drop), isCentred: true)]
            node.transition = NodeTransition(insertion: grow, removal: grow + [.opacity])
            if covers {
                let button = from.offsetBy(dx: -x, dy: -y)
                node.transition = NodeTransition(insertion: [.drop(from: button, height: size.height, isUp: !isBelow, isLeaving: false)], removal: [.drop(from: button, height: size.height, isUp: !isBelow, isLeaving: true)])
            }
        }
        guard isPreview else { return [node] }
        var held = RenderNode(id: -id - (1 << 41), frame: anchor.frame.offsetBy(dx: -context.origin.x, dy: -context.origin.y))
        held.children = anchor.preview.map(\.copyWithOwnIDs)
        held.clip = anchor.previewShape ?? anchor.rowShape
        held.transforms = [.scale(x: lift, y: lift, anchor: .center)]
        held.shadow = .held(usesGlass: usesGlass)
        held.allowsHitTesting = false
        held.accessibility = AccessibilityProperties(isHidden: true)
        var settle = [TransitionPart.scale(x: 1 / lift, y: 1 / lift, anchor: .center), .shadow], opening = settle
        if anchor.wasResting, lift > 1 { let grown = min(RestingItem.scale / lift, 1); opening = [.scale(x: grown, y: grown, anchor: .center)] }
        if let own = anchor.ownPreview {
            held.frame = from.offsetBy(dx: -context.origin.x, dy: -context.origin.y)
            held.children = [own]
            held.clip = RoundedRectangle(cornerRadius: usesGlass ? FloatingMetrics.glassRadius : FloatingMetrics.cornerRadius).path(in: held.bounds)
            let part = from.width > 0 ? min(anchor.frame.width / from.width, 1) : 1
            settle = [.scale(x: part, y: part, anchor: .center), .opacity]
            opening = settle
        }
        held.transition = NodeTransition(insertion: opening, removal: settle)
        // A menu without rows leaves only the preview.
        return size.height < 1 ? [held] : [held, node]
    }
}
extension ShadowEffect {
    static func held(usesGlass: Bool, isShown: Bool = true) -> Self { Self(color: .init(red: 0, green: 0, blue: 0, opacity: isShown ? usesGlass ? 0.3 : 0.36 : 0), radius: usesGlass ? 20 : 13, offset: .zero) }
}
/// Grows and gets a shadow while a finger rests on it, before its context menu opens. Rows of lists don't: there the whole row is lifted.
private final class RestingItem: UnaryItem {
    static let scale: CGFloat = 1.07
    let isResting: Bool, usesGlass: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, isResting: Bool) { (self.isResting, usesGlass) = (isResting, env.usesGlass); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard context.rowMenus == nil else { return super.render(in: rect, p, context) }
        var node = RenderNode(id: id, frame: rect)
        node.children = super.render(in: node.bounds, p, context.moved(by: rect.origin))
        // A wide view has no room to grow that much.
        let room = rect.width > 0 ? max((context.safeArea.width - 8) / rect.width, 1) : 1, scale = isResting ? min(Self.scale, room) : 1
        node.transforms = [.scale(x: scale, y: scale, anchor: .center)]
        node.shadow = .held(usesGlass: usesGlass, isShown: isResting)
        return [node]
    }
}
enum FloatingMetrics {
    static let cornerRadius: CGFloat = 13, menuWidth: CGFloat = 250, rowHeight: CGFloat = 43.67, menuGap: CGFloat = 5.33
    /// On glass, as measured on test-apps/09-menus-swiftui.
    static let glassRadius: CGFloat = 34, glassRow: CGFloat = 42, glassEnd: CGFloat = 10
    /// An iPad's menus, measured from test-apps/24-pad-swiftui and 24-pad-uikit. The arrow of a submenu makes them wider.
    static let padRow: CGFloat = 43.5, padGlassWidth: CGFloat = 224, padGlassRow: CGFloat = 38, padGlassRadius: CGFloat = 27, arrowRoom: CGFloat = 12
    /// While a submenu is open beside its row, both menus are a little smaller.
    static let besideScale: CGFloat = 0.99
}
private final class PanelShadowItem: UnaryItem {
    private let isBare: Bool
    override init(_ base: LayoutItem, id: Int, env: EnvironmentValues) { isBare = env.lacksPanelShadow; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        // Over the dimmed screen of a held view there is none.
        (isBare ? [] : [.panelShadow(id: -id, frame: rect, cornerRadius: FloatingMetrics.cornerRadius)]) + super.render(in: rect, p, context)
    }
}
/// The panel that menus and date pickers appear on.
struct FloatingPanel<Content: View>: View {
    let width: CGFloat?
    var glassRadius = FloatingMetrics.glassRadius
    let content: Content
    @Environment(\.usesGlass) private var usesGlass
    @ViewBuilder var body: some View {
        if usesGlass {
            let shape = RoundedRectangle(cornerRadius: glassRadius)
            content.frame(width: width).clipShape(shape).glassEffect(.frosted, in: shape)
        } else { opaque }
    }
    private var opaque: some View {
        content.frame(width: width).background(.regularMaterial).clipShape(RoundedRectangle(cornerRadius: FloatingMetrics.cornerRadius))
            .modifyItems { PanelShadowItem($0, id: $1, env: $2) }
    }
}
extension View {
    /// Shows `content` floating next to this view.
    func floating<V: View>(isPresented: Binding<Bool>, width: CGFloat?, gap: CGFloat = 6, glassRadius: CGFloat = FloatingMetrics.glassRadius, @ViewBuilder content: @escaping () -> V) -> some View {
        FloatingSource(content: self, isPresented: isPresented, width: width, gap: gap, style: .popover, given: nil, previewShape: nil, presented: { FloatingPanel(width: width, glassRadius: glassRadius, content: content()) })
    }
    /// Shows a menu next to this view, or next to an enlarged copy of it.
    func menu<V: View>(isPresented: Binding<Bool>, anchor: FloatingAnchor? = nil, isPreview: Bool = false, previewShape: ((CGRect) -> Path)? = nil, @ViewBuilder content: @escaping () -> V) -> some View {
        FloatingSource(content: self, isPresented: isPresented, width: FloatingMetrics.menuWidth, gap: FloatingMetrics.menuGap, style: isPreview ? .preview : .menu, given: anchor, previewShape: previewShape, presented: { MenuPanel(content: content()).environment(\.lacksPanelShadow, isPreview) })
    }
}
private struct FloatingSource<Content: View, Presented: View>: View {
    let content: Content
    @Binding var isPresented: Bool
    let width: CGFloat?, gap: CGFloat, style: FloatingAnchor.Style, given: FloatingAnchor?, previewShape: ((CGRect) -> Path)?, presented: () -> Presented
    @State private var own = FloatingAnchor()
    @Environment(\.isInBar) private var isInBar
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.editing) private var editing
    @Environment(\.isInList) private var isInList
    @Environment(\.menuOrder) private var order
    @Environment(\.isWideWindow) private var isWide
    var body: some View {
        let binding = $isPresented, anchor = given ?? own, isLifted = isPresented && (style == .preview || usesGlass && style == .menu), previewShape = previewShape
        let _ = (anchor.gap, anchor.style, anchor.minHeight) = (isInBar && style == .menu ? 1 / 3 : isWide && style == .popover && gap < 0 && (isInList || !usesGlass) ? 9 : gap, style, isInBar ? 44 : style == .menu && !usesGlass ? 34 : 0)
        let _ = anchor.barMargin = usesGlass && isInBar ? 10 : 0
        // A menu that shows the current choice keeps its order, and so does one among rows.
        let _ = anchor.isNearestFirst = style == .menu && (order == .priority || order == .automatic && !isInList && anchor.titleEnd == nil)
        let isCalendar = isWide && !usesGlass && style == .popover && gap < 0, _ = anchor.overhang = isCalendar ? 3.5 : 0
        let _ = anchor.hasOwnShape = previewShape != nil
        PresentationSource(content: content.modifyItems { FloatingAnchorItem($0, id: $1, env: $2, anchor: anchor, isLifted: isLifted) }.trait { $0.isButton = true; if isLifted { $0.isUnderMenu = true } }, isPresented: isPresented, kind: .floating, anchor: anchor,
                           dismiss: { binding.wrappedValue = false }, presented: { [presented] in
            anchor.previewShape = previewShape?(CGRect(origin: .zero, size: anchor.frame.size))
            return presented().environment(\.menuRunsUp, usesGlass && style == .menu && anchor.opensUp).environment(\.menuAnchor, style == .menu ? anchor : nil)
        })
        .onChange(of: isPresented && style == .menu, initial: true) { _, isOpen in
            if isOpen { editing?.openMenus.insert(ObjectIdentifier(anchor)) } else { editing?.openMenus.remove(ObjectIdentifier(anchor)) }
        }
        .onDisappear { editing?.openMenus.remove(ObjectIdentifier(anchor)) }
    }
}

extension Animation {
    /// How a button makes way for its menu on glass, and comes back when that has nearly gone.
    static func underMenu(_ isHidden: Bool) -> Animation { isHidden ? .linear(duration: 0.05) : .linear(duration: 0.06).delay(0.16) }
}
extension View {
    /// The glass of a bar's buttons, while the menu of one is open.
    func hiddenUnderMenu(_ isHidden: Bool) -> some View { opacity(isHidden ? 0 : 1).animation(.underMenu(isHidden), value: isHidden) }
}

// MARK: - Menu

private struct MenuRunsUpKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct MenuOrderKey: EnvironmentKey { static var defaultValue: MenuOrder { .automatic } }
extension EnvironmentValues {
    /// Whether the menu lies above its button.
    var menuRunsUp: Bool { get { self[MenuRunsUpKey.self] } set { self[MenuRunsUpKey.self] = newValue } }
    public var menuOrder: MenuOrder { get { self[MenuOrderKey.self] } set { self[MenuOrderKey.self] = newValue } }
}
private struct InMenuKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isInMenu: Bool { get { self[InMenuKey.self] } set { self[InMenuKey.self] = newValue } } }

struct MenuTraits {
    /// Whether the row shows a checkmark. Nil for rows that cannot have one.
    var isChecked: Bool?
    var isDivider = false
    /// The picker that the row belongs to. Lines set its choices apart from the other rows.
    var picker: FloatingAnchor?
    var staysOpen = false
    /// The row of a submenu.
    var submenuRow: FloatingAnchor?
    var opensSubmenu: Bool { submenuRow != nil }
    /// Set for labels with an icon, on glass.
    var hasIcon = false
    /// A control group: buttons beside each other, with a thick line before and after them.
    var isColumns = false
}
/// A submenu that is open above the menu it belongs to.
struct OpenSubmenu {
    let label: AnyView, content: AnyView, row: FloatingAnchor
}
private struct SubmenuKey: EnvironmentKey { static var defaultValue: ((OpenSubmenu?) -> Void)? { nil } }
extension EnvironmentValues { var showSubmenu: ((OpenSubmenu?) -> Void)? { get { self[SubmenuKey.self] } set { self[SubmenuKey.self] = newValue } } }
private struct OpenRowKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: FloatingAnchor? = nil }
extension EnvironmentValues {
    /// The row whose submenu is open beside it.
    var openMenuRow: FloatingAnchor? { get { self[OpenRowKey.self] } set { self[OpenRowKey.self] = newValue } }
}
/// On an iPad the first row of a submenu is beside the one that opened it.
private final class BesideItem: UnaryItem {
    let row: FloatingAnchor, usesGlass: Bool, corner: UnitPoint
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, row: FloatingAnchor, corner: UnitPoint) { (self.row, usesGlass, self.corner) = (row, env.usesGlass, corner); super.init(base, id: id, env: env) }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let area = context.safeArea.insetBy(dx: 8, dy: 8), proposal = ProposedViewSize(width: area.width, height: area.height), size = base.size(proposal), scale = FloatingMetrics.besideScale
        let under = rect.offsetBy(dx: context.origin.x, dy: context.origin.y), pin = CGPoint(x: under.minX + corner.x * under.width, y: under.minY + corner.y * under.height)
        let left = pin.x + (under.minX - pin.x) * scale, right = pin.x + (under.maxX - pin.x) * scale, over = usesGlass ? 9.4 : 21.5
        var x = right - over
        if x + size.width * scale > area.maxX { x = max(left + over - size.width * scale, area.minX) }
        let y = max(min(pin.y + (row.frame.minY - pin.y) * scale + (usesGlass ? 0.4 - 8 * scale : 1.1), area.maxY - size.height * scale), area.minY)
        var node = RenderNode(id: id, frame: CGRect(x: x - context.origin.x, y: y - context.origin.y, width: size.width, height: size.height))
        node.children = base.render(in: node.bounds, proposal, context.moved(by: node.frame.origin))
        node.contentShape = Path(node.bounds)
        node.transforms = [.scale(x: scale, y: scale, anchor: .topLeading)]
        let parts = [TransitionPart.opacity, .scale(x: 0.2, y: 0.2, anchor: x < left ? .topTrailing : .topLeading)]
        node.transition = NodeTransition(insertion: parts, removal: parts)
        return [node]
    }
}
/// Lies over the menu, a little above the row that opened it.
private final class SubmenuItem: UnaryItem {
    let row: FloatingAnchor, usesGlass: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, row: FloatingAnchor) { (self.row, usesGlass) = (row, env.usesGlass); super.init(base, id: id, env: env) }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let area = context.safeArea.insetBy(dx: 8, dy: 8), proposal = ProposedViewSize(width: rect.width, height: area.height), size = base.size(proposal)
        let y = max(min(row.frame.minY - (usesGlass ? 50 / 3 : 16.2), area.maxY - size.height), area.minY) - context.origin.y
        var node = RenderNode(id: id, frame: CGRect(x: rect.minX, y: y, width: size.width, height: size.height))
        var panel = RenderNode(id: -id - (1 << 45), frame: node.bounds)
        panel.children = base.render(in: node.bounds, proposal, context.moved(by: node.frame.origin))
        node.children = usesGlass ? [panel] : [.panelShadow(id: -id, frame: node.bounds, cornerRadius: FloatingMetrics.cornerRadius), panel]
        node.contentShape = Path(node.bounds)
        // Unrolls from the row that opened it.
        let parts: [TransitionPart] = usesGlass ? [.grow(from: CGRect(x: 0, y: row.frame.minY - context.origin.y - y - FloatingMetrics.glassEnd, width: size.width, height: FloatingMetrics.glassRow + 2 * FloatingMetrics.glassEnd), isCentred: false)] : [.offset(CGSize(width: 0, height: row.frame.minY - context.origin.y - y)), .unroll(height: FloatingMetrics.rowHeight, cornerRadius: FloatingMetrics.cornerRadius)]
        node.transition = NodeTransition(insertion: parts, removal: usesGlass ? parts + [.opacity] : parts)
        return [node]
    }
}
/// A menu, with the submenu that is open in it.
struct MenuPanel<Content: View>: View {
    let content: Content
    var header: AnyView?
    var close: (() -> Void)?
    @State private var submenu: OpenSubmenu?
    @Environment(\.editing) private var editing
    @Environment(\.lacksPanelShadow) private var lacksShadow
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.menuAnchor) private var anchor
    var body: some View { if isWide { beside } else { over } }
    private var beside: some View {
        let show = $submenu, isOpen = submenu != nil, frame = anchor?.frame ?? .zero
        // Away from the corner where the menu hangs from its button.
        let corner = UnitPoint(x: frame.midX > (editing?.host.size.width ?? 0) / 2 ? 1 : 0, y: (usesGlass ? anchor?.opensUp : anchor?.isAbove) == true ? 1 : 0)
        return FloatingPanel(width: nil, glassRadius: FloatingMetrics.padGlassRadius, content: MenuRows(content: content).environment(\.showSubmenu) { value in withAnimation(.control) { show.wrappedValue = value } }
            .environment(\.openMenuRow, submenu?.row).allowsHitTesting(!isOpen))
            .overlay { if isOpen { Color.clear.contentShape(Rectangle()).onTapGesture { withAnimation(.control) { show.wrappedValue = nil } }.accessibilityHidden(true) } }
            .scaleEffect(isOpen ? FloatingMetrics.besideScale : 1, anchor: corner)
            .overlay(alignment: .topLeading) {
                if let submenu { BesideBox(submenu: submenu).modifyItems { BesideItem($0, id: $1, env: $2, row: submenu.row, corner: corner) } }
            }
    }
    private var over: some View {
        let show = $submenu, isBehind = submenu != nil
        return FloatingPanel(width: FloatingMetrics.menuWidth, content: MenuRows(content: content, header: header, close: close).environment(\.showSubmenu) { value in withAnimation(.submenu) { show.wrappedValue = value } }
            .opacity(isBehind ? 0.5 : 1).animation(isBehind ? .submenuDim : .submenu, value: isBehind).allowsHitTesting(!isBehind).accessibilityHidden(isBehind))
            // The submenu's shadow is the only one while it is open.
            .environment(\.lacksPanelShadow, lacksShadow || isBehind)
            .overlay { if isBehind { Color.clear.contentShape(Rectangle()).onTapGesture { withAnimation(.submenu) { show.wrappedValue = nil } }.accessibilityHidden(true) } }
            .scaleEffect(isBehind ? (usesGlass ? 0.97 : 0.967) : 1, anchor: .topLeading)
            .overlay(alignment: .topLeading) {
                if let submenu {
                    MenuPanelBox(submenu: submenu) { withAnimation(.submenu) { show.wrappedValue = nil } }.modifyItems { SubmenuItem($0, id: $1, env: $2, row: submenu.row) }
                }
            }
    }
}
private struct BesideBox: View {
    let submenu: OpenSubmenu
    var body: AnyView { AnyView(MenuPanel(content: submenu.content)) }
}
/// The arrow turns down while the submenu opens.
private struct SubmenuArrow: ViewModifier {
    let turns: Bool
    @State private var isDown = false
    @ViewBuilder func body(content: Content) -> some View {
        if turns { content.rotationEffect(.degrees(isDown ? 0 : -90)).onAppear { withAnimation(.submenu) { isDown = true } } } else { content }
    }
}
/// The title of the row becomes bold while the submenu opens.
private struct SubmenuTitle: View {
    let title: AnyView
    @State private var isBold = false
    var body: some View {
        title.fontWeight(.semibold).opacity(isBold ? 1 : 0)
            .overlay { title.opacity(isBold ? 0 : 1).accessibilityHidden(true).allowsHitTesting(false) }
            .onAppear { withAnimation(.submenu) { isBold = true } }
    }
}
/// Ends the recursion of a menu's type in its submenus.
private struct MenuPanelBox: View {
    let submenu: OpenSubmenu, close: () -> Void
    var body: AnyView { AnyView(MenuPanel(content: submenu.content, header: submenu.label, close: close).environment(\.lacksPanelShadow, true).environment(\.menuRunsUp, false)) }
}
private enum MenuPart: LayoutValueKey { case row, line, band, title; static var defaultValue: MenuPart { .row } }
/// The rows of a menu. Above its button they go from the bottom to the top, with titles still above what they are for.
private struct MenuStack: Layout {
    let anchor: FloatingAnchor?
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) }
        return CGSize(width: proposal.width ?? sizes.map(\.width).max() ?? 0, height: sizes.reduce(0) { $0 + $1.height })
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var y = bounds.minY
        for view in anchor?.isAbove == true && anchor?.isNearestFirst == true ? Self.upwards(Array(subviews)) : Array(subviews) {
            let own = ProposedViewSize(width: bounds.width, height: nil)
            view.place(at: CGPoint(x: bounds.minX, y: y), proposal: own)
            y += view.sizeThatFits(own).height
        }
    }
    private static func upwards(_ views: [LayoutSubview]) -> [LayoutSubview] {
        var result: [LayoutSubview] = [], group: [LayoutSubview] = []
        func close() {
            // A title stays on top, with the line under it.
            let top = group.first?[MenuPart.self] == .title ? min(2, group.count) : 0
            result = group.prefix(top) + group.dropFirst(top).reversed() + result
            group = []
        }
        for view in views { if view[MenuPart.self] == .band { close(); result.insert(view, at: 0) } else { group.append(view) } }
        close()
        return result
    }
}
/// Lays the views in a menu out as its rows.
struct MenuRows<Content: View>: View {
    let content: Content
    /// The row that a submenu came from, which closes it.
    var header: AnyView?
    var close: (() -> Void)?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.menuAnchor) private var anchor
    @Environment(\.menuRunsUp) private var runsUp
    @Environment(\.menuOrder) private var order
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.openMenuRow) private var openRow
    @State private var indent = MenuIndent()
    /// From the button away: a menu that opens upwards has its first row at the bottom. Titles stay above their rows.
    private func upwards(_ rows: [ChildView]) -> [ChildView] {
        let isTitle = { (row: ChildView) in row.traits.section?.role == .header }
        var result: [ChildView] = [], title: ChildView?
        for (index, row) in rows.enumerated() {
            // The choices of a picker stay in their order.
            if let picker = row.traits.menu.picker {
                if index == 0 || rows[index - 1].traits.menu.picker !== picker { result.insert(contentsOf: rows[index...].prefix { $0.traits.menu.picker === picker }, at: 0) }
                continue
            }
            if let old = title, old.traits.section?.id != row.traits.section?.id { result.insert(old, at: 0); title = nil }
            if isTitle(row) { title = row } else { result.insert(row, at: 0) }
        }
        if let title { result.insert(title, at: 0) }
        return result
    }
    private var line: Color { scheme == .dark ? .white.opacity(0.29) : .black.opacity(0.26) }
    private func mark(_ name: String, _ isShown: Bool = true, turns: Bool = false) -> some View {
        Image(systemName: name).font(.system(size: 14, weight: .semibold)).modifier(SubmenuArrow(turns: turns)).opacity(isShown ? 1 : 0).accessibilityHidden(true).frame(width: 34).padding(.trailing, -18)
    }
    /// Without dividers, and without the title of a section whose rows come from a picker: those are a section of their own (page `menus` of
    /// test-apps/29-used-swiftui).
    private static func shown(_ all: [ChildView]) -> [ChildView] {
        let pickers = Set(all.filter { $0.traits.menu.picker != nil }.compactMap { $0.traits.section?.id })
        return all.filter { !$0.traits.menu.isDivider && !($0.traits.section.map { $0.role == .header && pickers.contains($0.id) } ?? false) }
    }
    private static func startsGroup(_ children: [ChildView], _ index: Int) -> Bool {
        let before = children[index - 1].traits, this = children[index].traits
        return before.menu.isDivider || before.section?.id != this.section?.id || before.menu.picker !== this.menu.picker || before.menu.isColumns || this.menu.isColumns
    }
    @ViewBuilder var body: some View { if usesGlass { glass } else { opaque } }
    /// Icons and check marks come before the titles, which all start at the same place. Lines separate only groups.
    private var glass: some View {
        ChildrenReader(content.font(isWide ? .subheadline : .body).foregroundStyle(Color.adaptive(0x000000, 0xFFFFFF, 0.56, 0.62)).environment(\.isInMenu, true).environment(\.imageScale, .medium).environment(\.isInList, false).environment(\.menuIndent, indent).buttonStyle(MenuRowStyle())) { all in
            let isUp = runsUp && order != .fixed, all = isUp ? upwards(Array(all)) : Array(all)
            let children = Self.shown(all), dividers = Set(all.indices.filter { $0 > 0 && all[$0 - 1].traits.menu.isDivider }.map { all[$0].id })
            let hasIcons = children.contains { $0.traits.menu.hasIcon }, hasMarks = children.contains { $0.traits.menu.isChecked == true }
            // Icons beside check marks are a guess.
            let start: CGFloat = isWide ? (hasIcons ? (hasMarks ? 67 : 55) : hasMarks ? 32 : 20) : hasIcons ? (hasMarks ? 82 : 64) : hasMarks ? 43 : 28 + 1 / 3
            let side: CGFloat = isWide ? 20 : 24, end = isWide ? 8 : FloatingMetrics.glassEnd, width = isWide ? FloatingMetrics.padGlassWidth + (children.contains(where: \.traits.menu.opensSubmenu) ? FloatingMetrics.arrowRoom : 0) : nil
            let _ = indent.value = start
            let line = Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1).padding(.horizontal, side)
            let arrow = { (name: String, turns: Bool) in Image(systemName: name).font(.system(size: 12.5, weight: isWide ? .bold : .semibold)).modifier(SubmenuArrow(turns: turns)).accessibilityHidden(true).frame(width: 30).padding(.trailing, isWide ? 8.5 : 16) }
            let rows = VStack(spacing: 0) {
                if let header, let close {
                    ChildrenReader(Button(action: close) { SubmenuTitle(title: header) }.buttonStyle(MenuRowStyle()).environment(\.isInMenu, true).environment(\.imageScale, .medium)) { parts in
                        ForEach(parts) { part in part.padding(.leading, part.traits.menu.hasIcon ? 64 : 24) }
                    }
                    .overlay(alignment: .trailing) { arrow("chevron.down", true) }
                    line.padding(EdgeInsets(top: 10, leading: 0, bottom: 9, trailing: 0))
                }
                ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                    if index > 0, dividers.contains(child.id) || Self.startsGroup(children, index) { line.padding(.top, children[index - 1].traits.menu.isColumns ? 0 : isWide ? 8 : 10).padding(.bottom, isWide ? 8 : 10) }
                    if child.traits.menu.isColumns { child } else if child.traits.section?.role == .header {
                        child.padding(.horizontal, side).padding(.vertical, isWide ? 6 : 8).frame(maxWidth: .infinity, alignment: .leading)
                    } else if !child.traits.isButton {
                        // Text among the rows, which does nothing.
                        child.padding(.vertical, isWide ? 10 : 65 / 6).padding(.leading, hasIcons && !isWide ? 28 + 1 / 3 : start).padding(.trailing, side)
                            .frame(maxWidth: .infinity, minHeight: isWide ? FloatingMetrics.padGlassRow : FloatingMetrics.glassRow, alignment: .leading)
                    } else {
                        // The submenu's first row takes this one's place, and glass would let both be seen.
                        let isCovered = !isWide && openRow != nil && child.traits.menu.submenuRow === openRow
                        child.padding(.leading, start)
                            .overlay(alignment: .leading) { if child.traits.menu.isChecked == true { Image(systemName: "checkmark").font(.system(size: isWide ? 10 : 12, weight: .black)).accessibilityHidden(true).frame(width: 30).padding(.leading, isWide ? 7 : 12 + 2 / 3) } }
                            .overlay(alignment: .trailing) { if child.traits.menu.opensSubmenu { arrow("chevron.forward", false) } }
                            .opacity(isCovered ? 0 : 1).animation(isCovered ? nil : .submenu, value: isCovered)
                            .background { if let openRow, child.traits.menu.submenuRow === openRow { Capsule().fill(Color.adaptive(0x000000, 0xFFFFFF, 0.12, 0.16)).padding(.horizontal, 8) } }
                            .modifyItems { [dismiss] in MenuActionItem($0, id: $1, env: $2, dismiss: child.traits.menu.staysOpen ? nil : dismiss) }
                    }
                }
            }
            .padding(.top, header == nil && children.first?.traits.menu.isColumns == true ? 0 : end).padding(.bottom, end).frame(width: width)
            ViewThatFits(in: .vertical) { rows; ScrollView { rows }.contentMargins(.vertical, 20, for: .scrollIndicators).scrollIndicatorsFlash(onAppear: true) }
        }
    }
    private var opaque: some View {
        ChildrenReader(content.font(.body).foregroundStyle(Color.secondary).environment(\.isInMenu, true).environment(\.imageScale, .medium).environment(\.isInList, false).buttonStyle(MenuRowStyle())) { all in
            let children = Self.shown(all), dividers = Set(all.indices.filter { $0 > 0 && all[$0 - 1].traits.menu.isDivider }.map { all[$0].id })
            let hasMarks = header != nil || children.contains { $0.traits.menu.isChecked != nil || !isWide && $0.traits.menu.opensSubmenu }
            let room = isWide && children.contains(where: \.traits.menu.opensSubmenu) ? FloatingMetrics.arrowRoom : 0, hair: CGFloat = isWide ? 1 / 2 : 1 / 3
            // The band before a row is above it, or below it in a menu that runs upwards.
            let isUp = anchor?.isAbove == true && anchor?.isNearestFirst == true
            let rows = MenuStack(anchor: header == nil ? anchor : nil) {
                if let header, let close {
                    Button(action: close) { SubmenuTitle(title: header).padding(.leading, 16) }.buttonStyle(MenuRowStyle()).environment(\.isInMenu, true).environment(\.imageScale, .medium)
                        .overlay(alignment: .leading) { mark("chevron.down", turns: true) }
                    Rectangle().fill(line).frame(height: 1 / 3)
                }
                ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                    if index > 0 {
                        if dividers.contains(child.id) || Self.startsGroup(children, index) { Rectangle().fill(Color.black.opacity(scheme == .dark ? 0.16 : 0.08)).frame(height: 8).opacity(openRow != nil && child.traits.menu.submenuRow === openRow ? 0 : 1).layoutValue(key: MenuPart.self, value: .band) } else { Rectangle().fill(line).frame(height: hair).layoutValue(key: MenuPart.self, value: .line) }
                    }
                    if child.traits.menu.isColumns { child } else if child.traits.section?.role == .header {
                        child.padding(.horizontal, 16).padding(.top, isWide ? 2 : 0).frame(maxWidth: .infinity, minHeight: isWide ? 32.5 : 30, alignment: .leading).layoutValue(key: MenuPart.self, value: .title)
                    } else if !child.traits.isButton {
                        child.padding(.horizontal, 16).padding(.vertical, 11).padding(.leading, hasMarks ? 16 : 0).frame(maxWidth: .infinity, minHeight: isWide ? FloatingMetrics.padRow : FloatingMetrics.rowHeight, alignment: .leading)
                    } else {
                        HStack(spacing: 0) {
                            if hasMarks { mark(child.traits.menu.opensSubmenu && !isWide ? "chevron.forward" : "checkmark", child.traits.menu.opensSubmenu && !isWide || child.traits.menu.isChecked == true) }
                            child.padding(.trailing, room)
                        }
                        .overlay(alignment: .trailing) { if isWide, child.traits.menu.opensSubmenu { Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.tertiary).accessibilityHidden(true).frame(width: 30).padding(.trailing, 1.5) } }
                        .background { if let openRow, child.traits.menu.submenuRow === openRow {
                            let hasBand = index > 0 && (dividers.contains(child.id) || Self.startsGroup(children, index))
                            Color.adaptive(0x000000, 0xFFFFFF, 0.09, 0.14).padding(isUp ? .bottom : .top, hasBand ? -8 : 0)
                        } }
                        .modifyItems { [dismiss] in MenuActionItem($0, id: $1, env: $2, dismiss: child.traits.menu.staysOpen ? nil : dismiss) }
                    }
                }
            }
            .frame(width: isWide ? FloatingMetrics.menuWidth + room : nil)
            ViewThatFits(in: .vertical) { rows; ScrollView { rows }.contentMargins(.vertical, 8, for: .scrollIndicators).scrollIndicatorsFlash(onAppear: true) }
        }
    }
}
/// A control group in a menu, with the icons above small titles.
struct MenuColumns<Content: View>: View {
    let content: Content
    @Environment(\.dismiss) private var dismiss
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        ChildrenReader(content.buttonStyle(MenuColumnStyle())) { children in
            HStack(spacing: 0) {
                ForEach(children) { child in child.modifyItems { [dismiss] in MenuActionItem($0, id: $1, env: $2, dismiss: child.traits.menu.staysOpen ? nil : dismiss) } }
            }
            .padding(.horizontal, usesGlass ? 8 : 0)
        }
        .trait { $0.menu.isColumns = true }
    }
}
private struct MenuColumnStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.usesGlass) private var usesGlass
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.labelStyle(MenuColumnLabelStyle(usesGlass: usesGlass)).font(usesGlass ? .system(size: 12, weight: .medium) : .system(size: 13)).lineLimit(1)
            .foregroundStyle(!isEnabled ? Color.secondary : configuration.role == .destructive ? .red.steady : .primary)
            .glassBlend(isEnabled: usesGlass && isEnabled && configuration.role == .destructive)
            .frame(maxWidth: .infinity).frame(height: usesGlass ? 77 : 64, alignment: usesGlass ? .top : .center).background(configuration.isPressed ? Color.fill : Color.clear)
    }
}
private struct MenuColumnLabelStyle: LabelStyle {
    let usesGlass: Bool
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: usesGlass ? 6 : 2.87) { configuration.icon.font(.system(size: usesGlass ? 17 : 15)).frame(height: usesGlass ? 20 : 18); configuration.title }.padding(.top, usesGlass ? 18.67 : 5)
    }
}
/// Makes the whole row run its action, and closes the menu first.
private final class MenuActionItem: UnaryItem {
    let dismiss: DismissAction?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, dismiss: DismissAction?) { self.dismiss = dismiss; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        node.contentShape = Path(node.bounds)
        node.accessibility = AccessibilityProperties(givesFrameToContent: true)
        func find(_ nodes: [RenderNode]) -> Interaction? {
            for node in nodes { if let found = node.interaction ?? find(node.children) { return found } }
            return nil
        }
        if let action = find(node.children), let tap = action.onTap {
            if let dismiss { action.onTap = { dismiss(); tap() } }
            node.interaction = action
        }
        return [node]
    }
}
/// Where the titles of a menu's rows start. The rows learn it while they are drawn.
final class MenuIndent {
    nonisolated(unsafe) var value: CGFloat = 24
    nonisolated init() {}
}
private struct MenuIndentKey: EnvironmentKey { static var defaultValue: MenuIndent? { nil } }
extension EnvironmentValues { var menuIndent: MenuIndent? { get { self[MenuIndentKey.self] } set { self[MenuIndentKey.self] = newValue } } }
private final class MenuHighlightItem: UnaryItem {
    let indent: MenuIndent?, paint: Paint
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, indent: MenuIndent?) { self.indent = indent; paint = .color(Color.adaptive(0x000000, 0xFFFFFF, 0.08, 0.12).resolve(in: env)); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard let indent else { return super.render(in: rect, p, context) }
        let start = rect.minX - indent.value + 10
        var light = RenderNode(id: -id, frame: CGRect(x: start, y: rect.minY, width: rect.maxX - 10 - start, height: rect.height))
        light.content = .shape(RoundedRectangle(cornerRadius: min(21, rect.height / 2)).path(in: light.bounds), paint, ShapeDrawing())
        return [light] + super.render(in: rect, p, context)
    }
}
/// A row is one title, a smaller text below it and one icon, also when the button's label only lists them.
private struct MenuRowLabel<Label: View>: View {
    let label: Label
    private static func isText(_ part: ChildView) -> Bool {
        var item = part.item
        while let next = (item as? UnaryItem)?.base { item = next }
        return item is TextItem
    }
    var body: some View {
        ChildrenReader(label) { parts in
            let texts = parts.filter(Self.isText), icon = parts.first { !Self.isText($0) }
            if parts.count < 2 || texts.isEmpty { ForEach(parts) { $0 } } else if let icon {
                SwiftUI.Label { title(texts) } icon: { icon }
            } else { title(texts) }
        }
    }
    private func title(_ texts: [ChildView]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            texts[0]
            // Made once more: a finished part keeps the font that it was made with.
            if texts.count > 1 {
                ChildrenReader(label) { parts in let texts = parts.filter(Self.isText); if texts.count > 1 { texts[1] } }.font(.footnote).foregroundStyle(Color.secondary)
            }
        }
    }
}
private struct MenuRowStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.menuIndent) private var indent
    @Environment(\.isWideWindow) private var isWide
    @ViewBuilder func makeBody(configuration: Configuration) -> some View { if usesGlass { glass(configuration) } else { opaque(configuration) } }
    private func glass(_ configuration: Configuration) -> some View {
        MenuRowLabel(label: configuration.label).font(isWide ? .subheadline : .body).lineLimit(2)
            .foregroundStyle(!isEnabled ? Color.adaptive(0x000000, 0xFFFFFF, 0.31, 0.23) : configuration.role == .destructive ? .red.steady : Color.primary.opacity(0.96))
            .glassBlend(isEnabled: isEnabled && configuration.role == .destructive)
            .padding(EdgeInsets(top: isWide ? 10 : 65 / 6, leading: 0, bottom: isWide ? 10 : 65 / 6, trailing: isWide ? 20 : 24))
            .frame(maxWidth: .infinity, minHeight: isWide ? FloatingMetrics.padGlassRow : FloatingMetrics.glassRow, alignment: .leading)
            // A capsule inside the panel. Not measured, because a tap doesn't show it.
            .modifyItems { [isPressed = configuration.isPressed] in MenuHighlightItem($0, id: $1, env: $2, indent: isPressed ? indent : nil) }
    }
    private func opaque(_ configuration: Configuration) -> some View {
        MenuRowLabel(label: configuration.label).font(.body).lineLimit(2)
            .foregroundStyle(!isEnabled ? Color.secondary : configuration.role == .destructive ? .red.steady : .primary)
            .padding(EdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16))
            .frame(maxWidth: .infinity, minHeight: isWide ? FloatingMetrics.padRow : FloatingMetrics.rowHeight, alignment: .leading)
            .background(configuration.isPressed ? Color.fill : Color.clear)
    }
}

public struct Menu<Label: View, Content: View>: View {
    let label: Label, content: Content, primaryAction: (() -> Void)?
    @State private var isOpen = false
    @State private var row = FloatingAnchor()
    @Environment(\.isInMenu) private var isInMenu
    @Environment(\.showSubmenu) private var showSubmenu
    @Environment(\.menuStyle) private var style
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label, primaryAction) = (content(), label(), nil) }
    /// A tap runs the action and a long press opens the menu.
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, primaryAction: @escaping () -> Void) { (self.content, self.label, self.primaryAction) = (content(), label(), primaryAction) }
    public var body: some View {
        if isInMenu {
            Button { showSubmenu?(OpenSubmenu(label: AnyView(label), content: AnyView(content), row: row)) } label: { label }
                .modifyItems { [row] in FloatingAnchorItem($0, id: $1, env: $2, anchor: row) }
                .trait { ($0.menu.staysOpen, $0.menu.submenuRow) = (true, row) }
        } else if let style {
            style.make(MenuStyleConfiguration(label: .init(view: AnyView(label)), content: .init(view: AnyView(content)), primaryAction: primaryAction)).environment(\.menuStyle, nil)
        } else {
            Button { if let primaryAction { primaryAction() } else { isOpen = true } } label: { label }
                .modifyItems { [content] base, id, env in
                    let interaction = Interaction()
                    interaction.isEnabled = env.isEnabled
                    if primaryAction != nil { interaction.onLongPress = { isOpen = true } }
                    return EffectItem(base, id: id, env: env) { $0.interaction = interaction; $0.keyExtras = env.isEnabled ? .closed(content, env) : nil }
                }
                .environment(\.showsMenu, isOpen)
                .menu(isPresented: $isOpen) { content }
        }
    }
}
extension Menu where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
private struct PreviewShapeKey: PreferenceKey {
    static var defaultValue: PreviewShape? { nil }
    static func reduce(value: inout PreviewShape?, nextValue: () -> PreviewShape?) { value = value ?? nextValue() }
}
struct PreviewShape: Equatable {
    let path: (CGRect) -> Path
    /// Compared by the outline it gives a sample rectangle.
    static func == (a: Self, b: Self) -> Bool { let sample = CGRect(x: 0, y: 0, width: 200, height: 100); return a.path(sample) == b.path(sample) }
}
private struct ContextMenuModifier<Items: View>: ViewModifier {
    let items: Items
    var preview: AnyView?
    @State private var anchor = FloatingAnchor()
    @State private var isOpen = false
    @State private var isResting = false
    @State private var shape: PreviewShape?
    func body(content: Content) -> some View {
        content.onPreferenceChange(PreviewShapeKey.self) { shape = $0 }.modifyItems { [anchor, preview] base, id, env in
            let interaction = Interaction()
            interaction.isEnabled = env.isEnabled
            interaction.onRest = { [$isResting] resting in withAnimation(.rest) { $isResting.wrappedValue = resting } }
            interaction.onLongPress = { [unowned host = env.editing!.host] in
                // The preview is a picture from this moment, so it doesn't load anything itself.
                let room = ProposedViewSize(width: host.size.width - 32, height: host.size.height * 0.55)
                anchor.ownPreview = preview.flatMap { host.draw($0.background(Color.systemBackground), in: env, room).first }
                anchor.wasResting = isResting
                isOpen = true
            }
            anchor.open = interaction.isEnabled ? interaction.onLongPress : nil
            return EffectItem(base, id: id, env: env) { $0.interaction = interaction }
        }.accessible { $0.givesFrameToContent = true }.menu(isPresented: $isOpen, anchor: anchor, isPreview: true, previewShape: shape?.path) { items }
            .modifyItems { [isResting] in RestingItem($0, id: $1, env: $2, isResting: isResting) }
    }
}
extension View {
    /// Opens on a long press, next to an enlarged copy of the view.
    nonisolated public func contextMenu<Items: View>(@ViewBuilder menuItems: () -> Items) -> some View { modifier(ContextMenuModifier(items: menuItems())) }
    /// Shows `preview` instead of the view itself, as it looks when the menu opens.
    nonisolated public func contextMenu<Items: View, Preview: View>(@ViewBuilder menuItems: () -> Items, @ViewBuilder preview: () -> Preview) -> some View {
        modifier(ContextMenuModifier(items: menuItems(), preview: AnyView(preview())))
    }
    @available(*, deprecated, message: "Use contextMenu(menuItems:) instead")
    @ViewBuilder nonisolated public func contextMenu<Items: View>(_ contextMenu: ContextMenu<Items>?) -> some View {
        if let contextMenu { modifier(ContextMenuModifier(items: contextMenu.items)) } else { self }
    }
}
/// A menu that is made apart from the view it belongs to, as in iOS 13
@available(*, deprecated, message: "Use contextMenu(menuItems:) instead")
public struct ContextMenu<MenuItems: View> {
    let items: MenuItems
    public init(@ViewBuilder menuItems: () -> MenuItems) { items = menuItems() }
}
public struct ContentShapeKinds: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let interaction = Self(rawValue: 1), dragPreview = Self(rawValue: 2), contextMenuPreview = Self(rawValue: 4), hoverEffect = Self(rawValue: 8), accessibility = Self(rawValue: 16)
}
extension View {
    @ViewBuilder nonisolated public func contentShape<S: Shape>(_ kinds: ContentShapeKinds, _ shape: S, eoFill: Bool = false) -> some View {
        let preview = kinds.contains(.contextMenuPreview) ? PreviewShape { shape.path(in: $0) } : nil, takesTouches = kinds.contains(.interaction)
        effect { if takesTouches { $0.contentShape = shape.path(in: $0.bounds) } }.preference(key: PreviewShapeKey.self, value: preview)
    }
}
private struct NoShadowKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var lacksPanelShadow: Bool { get { self[NoShadowKey.self] } set { self[NoShadowKey.self] = newValue } } }
private struct InBarKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct BarButtonSizeKey: EnvironmentKey { static var defaultValue: CGFloat { 44 } }
extension EnvironmentValues {
    var isInBar: Bool { get { self[InBarKey.self] } set { self[InBarKey.self] = newValue } }
    /// How high the glass of a button in a bar is.
    var barButtonSize: CGFloat { get { self[BarButtonSizeKey.self] } set { self[BarButtonSizeKey.self] = newValue } }
}
private struct ShowsMenuKey: EnvironmentKey { static var defaultValue: Bool { false } }
/// Whether a button's own menu is open, which keeps it looking pressed.
extension EnvironmentValues { var showsMenu: Bool { get { self[ShowsMenuKey.self] } set { self[ShowsMenuKey.self] = newValue } } }

// MARK: - Styles

public struct MenuStyleConfiguration {
    public struct Label: View { let view: AnyView; public var body: some View { view } }
    public struct Content: View { let view: AnyView; public var body: some View { view } }
    public let label: Label, content: Content
    let primaryAction: (() -> Void)?
}
@MainActor @preconcurrency public protocol MenuStyle {
    associatedtype Body: View
    typealias Configuration = MenuStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
extension Menu where Label == MenuStyleConfiguration.Label, Content == MenuStyleConfiguration.Content {
    public init(_ configuration: MenuStyleConfiguration) { (label, content, primaryAction) = (configuration.label, configuration.content, configuration.primaryAction) }
}
/// A menu always looks like a button here, so it takes the button style around it.
public struct DefaultMenuStyle: MenuStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { Menu(configuration) } }
public struct ButtonMenuStyle: MenuStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { Menu(configuration) } }
public struct BorderlessButtonMenuStyle: MenuStyle { public init() {}; public func makeBody(configuration: Configuration) -> some View { Menu(configuration).buttonStyle(.borderless) } }
extension MenuStyle where Self == DefaultMenuStyle { public static var automatic: Self { .init() } }
extension MenuStyle where Self == ButtonMenuStyle { public static var button: Self { .init() } }
extension MenuStyle where Self == BorderlessButtonMenuStyle { public static var borderlessButton: Self { .init() } }
private struct MenuStyleBody<S: MenuStyle>: View {
    var box: StyleBox<S>
    let configuration: MenuStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration) }
}
struct MenuStyleBox { let make: @MainActor (MenuStyleConfiguration) -> AnyView }
private struct MenuStyleKey: EnvironmentKey { static var defaultValue: MenuStyleBox? { nil } }
extension EnvironmentValues { var menuStyle: MenuStyleBox? { get { self[MenuStyleKey.self] } set { self[MenuStyleKey.self] = newValue } } }
extension View {
    /// A phone's menus show no indicator either way.
    nonisolated public func menuIndicator(_ visibility: Visibility) -> some View { environment(\.menuIndicatorVisibility, visibility) }
    nonisolated public func menuStyle<S: MenuStyle>(_ style: S) -> some View {
        changeEnvironment(\.menuStyle, by: style) { $0 = style is DefaultMenuStyle || style is ButtonMenuStyle ? nil : MenuStyleBox { AnyView(MenuStyleBody(box: StyleBox(style: style), configuration: $0)) } }
    }
}
private struct MenuAnchorKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: FloatingAnchor? = nil }
extension EnvironmentValues {
    /// What an open menu hangs from.
    var menuAnchor: FloatingAnchor? { get { self[MenuAnchorKey.self] } set { self[MenuAnchorKey.self] = newValue } }
}
