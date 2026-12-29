import Foundation

// MARK: - Floating content

/// Where the control that opens a menu or popover is, in the window.
final class FloatingAnchor { nonisolated(unsafe) var frame = CGRect.zero, gap: CGFloat = 6; nonisolated init() {} }
private final class FloatingAnchorItem: UnaryItem {
    let anchor: FloatingAnchor
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor) { self.anchor = anchor; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        anchor.frame = CGRect(origin: context.origin + rect.origin, size: rect.size)
        return super.render(in: rect, p, context)
    }
}
/// Places its content next to the anchor, inside the safe area, and grows it out of the anchor.
final class FloatingItem: UnaryItem {
    let anchor: FloatingAnchor, shadow: ShadowEffect
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor) {
        self.anchor = anchor
        shadow = ShadowEffect(color: .init(red: 0, green: 0, blue: 0, opacity: 0.16), radius: 80, offset: .zero)
        super.init(base, id: id, env: env)
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let area = context.safeArea.insetBy(dx: 16, dy: 8), gap = anchor.gap, from = anchor.frame
        let proposal = ProposedViewSize(width: area.width, height: area.height), size = base.size(proposal)
        let isTrailing = from.midX > area.midX
        let x = min(max(isTrailing ? from.maxX - size.width : from.minX, area.minX), max(area.minX, area.maxX - size.width))
        let isBelow = from.maxY + gap + size.height <= area.maxY || area.maxY - from.maxY >= from.minY - area.minY
        let y = min(max(isBelow ? from.maxY + gap : from.minY - gap - size.height, area.minY), max(area.minY, area.maxY - size.height))
        let frame = CGRect(origin: CGPoint(x: x, y: y) - context.origin, size: size)
        var node = RenderNode(id: id, frame: frame)
        node.children = base.render(in: node.bounds, proposal, context.moved(by: frame.origin))
        node.shadow = shadow
        // Keeps taps between the rows from closing it.
        node.contentShape = Path(node.bounds)
        let start = UnitPoint(x: size.width > 0 ? min(max((from.midX - x) / size.width, 0), 1) : 0.5, y: isBelow ? 0 : 1)
        let parts = [TransitionPart.opacity, .scale(x: 0.2, y: 0.2, anchor: start)]
        node.transition = NodeTransition(insertion: parts, removal: parts)
        return [node]
    }
}
/// The panel that menus and date pickers appear on.
struct FloatingPanel<Content: View>: View {
    let width: CGFloat?, content: Content
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        // Nearly opaque until there is a real blur behind it.
        content.frame(width: width).background(scheme == .dark ? Color(white: 0.145, opacity: 0.98) : Color(white: 0.965, opacity: 0.98)).clipShape(RoundedRectangle(cornerRadius: 13))
    }
}
extension View {
    /// Shows `content` floating next to this view.
    func floating<V: View>(isPresented: Binding<Bool>, width: CGFloat?, gap: CGFloat = 6, @ViewBuilder content: @escaping () -> V) -> some View { FloatingSource(content: self, isPresented: isPresented, width: width, gap: gap, presented: content) }
}
private struct FloatingSource<Content: View, Presented: View>: View {
    let content: Content
    @Binding var isPresented: Bool
    let width: CGFloat?, gap: CGFloat, presented: () -> Presented
    @State private var anchor = FloatingAnchor()
    var body: some View {
        let binding = $isPresented, _ = anchor.gap = gap
        PresentationSource(content: content.modifyItems { [anchor] in FloatingAnchorItem($0, id: $1, env: $2, anchor: anchor) }, isPresented: isPresented, kind: .floating, anchor: anchor,
                           dismiss: { binding.wrappedValue = false }, presented: { [width, presented] in FloatingPanel(width: width, content: presented()) })
    }
}

// MARK: - Menu

private struct InMenuKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var isInMenu: Bool { get { self[InMenuKey.self] } set { self[InMenuKey.self] = newValue } } }

struct MenuTraits {
    /// Whether the row shows a checkmark. Nil for rows that cannot have one.
    var isChecked: Bool?
    var isDivider = false
    var staysOpen = false
}
/// Lays the views in a menu out as its rows.
struct MenuRows<Content: View>: View {
    let content: Content
    @Environment(\.dismiss) private var dismiss
    private static func startsGroup(_ children: [ChildView], _ index: Int) -> Bool {
        let before = children[index - 1].traits, this = children[index].traits
        return before.menu.isDivider || before.section?.id != this.section?.id
    }
    var body: some View {
        ChildrenReader(content.environment(\.isInMenu, true).environment(\.isInList, false).buttonStyle(MenuRowStyle())) { all in
            let children = all.filter { !$0.traits.menu.isDivider }, dividers = Set(all.indices.filter { $0 > 0 && all[$0 - 1].traits.menu.isDivider }.map { all[$0].id })
            let hasChecks = children.contains { $0.traits.menu.isChecked != nil }
            let rows = VStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                    if index > 0 {
                        if dividers.contains(child.id) || Self.startsGroup(children, index) { Rectangle().fill(Color.black.opacity(0.08)).frame(height: 8) } else { Divider() }
                    }
                    if child.traits.section?.role == .header {
                        child.font(.system(size: 12)).foregroundStyle(Color.secondary).padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 30, alignment: .leading)
                    } else {
                        HStack(spacing: 0) {
                            if hasChecks { Image(systemName: "checkmark").font(.system(size: 14, weight: .semibold)).opacity(child.traits.menu.isChecked == true ? 1 : 0).accessibilityHidden(true).frame(width: 34).padding(.trailing, -16) }
                            child
                        }
                        .modifyItems { [dismiss] in MenuActionItem($0, id: $1, env: $2, dismiss: child.traits.menu.staysOpen ? nil : dismiss) }
                    }
                }
            }
            ViewThatFits(in: .vertical) { rows; ScrollView { rows } }
        }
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
private struct MenuRowStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body).lineLimit(2)
            .foregroundStyle(!isEnabled ? Color.tertiary : configuration.role == .destructive ? .red : .primary)
            .padding(EdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(configuration.isPressed ? Color.fill : Color.clear)
    }
}

public struct Menu<Label: View, Content: View>: View {
    let label: Label, content: Content, primaryAction: (() -> Void)?
    @State private var isOpen = false
    @Environment(\.isInMenu) private var isInMenu
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (self.content, self.label, primaryAction) = (content(), label(), nil) }
    /// A tap runs the action and a long press opens the menu.
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, primaryAction: @escaping () -> Void) { (self.content, self.label, self.primaryAction) = (content(), label(), primaryAction) }
    public var body: some View {
        if isInMenu {
            // A submenu unfolds in place.
            Button { isOpen.toggle() } label: {
                HStack { label; Spacer(minLength: 0); Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).rotationEffect(.degrees(isOpen ? 90 : 0)).accessibilityHidden(true) }
            }
            .trait { $0.menu.staysOpen = true }
            if isOpen { content }
        } else {
            Button { if let primaryAction { primaryAction() } else { isOpen = true } } label: { label }
                .interactive { if primaryAction != nil { $0.onLongPress = { isOpen = true } } }
                .floating(isPresented: $isOpen, width: 250) { MenuRows(content: content) }
        }
    }
}
extension Menu where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.init(content: content) { Text(title) } }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content) { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
private struct ContextMenu<Items: View>: ViewModifier {
    let items: Items
    @State private var isOpen = false
    func body(content: Content) -> some View {
        content.interactive { $0.onLongPress = { isOpen = true } }.floating(isPresented: $isOpen, width: 250) { MenuRows(content: items) }
    }
}
extension View {
    /// Opens on a long press. The view is not lifted out of the screen as on iOS.
    public func contextMenu<Items: View>(@ViewBuilder menuItems: () -> Items) -> some View { modifier(ContextMenu(items: menuItems())) }
}
