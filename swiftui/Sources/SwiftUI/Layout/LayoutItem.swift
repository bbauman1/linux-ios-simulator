import Foundation

public protocol LayoutValueKey {
    associatedtype Value
    static var defaultValue: Value { get }
}

/// What the containers around an item want to know of it. Every wrapper takes these over from what it wraps, so all that few
/// items have is in a box of its own.
@dynamicMemberLookup
struct ItemTraits {
    var layoutPriority = 0.0
    var zIndex = 0.0
    var isSpacer = false
    /// The ends of a stack that a spacer takes up. Like the spacer itself, they need no gap to their neighbours.
    var spacerEdges: Edge.Set = []
    /// A stack that always holds one spacer and nothing else. It yields to all others, as a spacer does.
    var holdsOnlySpacer = false
    /// A row of nothing but spacers. It keeps the usual distance to text, which other views without text come closer to.
    var isBlankRow = false
    var isImage = false
    /// Something to press, unlike plain text, which gets tighter glass in a bar.
    var isButton = false
    /// A stack in a bar whose parts are buttons, which bring their own room.
    var holdsBarButtons = false
    /// Set for text: its extra space between lines, which also separates stacked texts.
    var textLeading: CGFloat?
    var top: TextEdge?, bottom: TextEdge?

    private final class Box { var traits: RareTraits; init(_ traits: RareTraits) { self.traits = traits } }
    var yields: Bool { isSpacer || holdsOnlySpacer }

    private var box: Box?
    subscript<T>(dynamicMember path: WritableKeyPath<RareTraits, T>) -> T {
        get { box?.traits[keyPath: path] ?? RareTraits.none[keyPath: path] }
        _modify {
            if box == nil { box = Box(.none) } else if !isKnownUniquelyReferenced(&box) { box = Box(box!.traits) }
            yield &box!.traits[keyPath: path]
        }
    }
}
struct RareTraits {
    nonisolated(unsafe) static let none = RareTraits()
    /// Set for the page of a tab: hides and shows it.
    var visibility: VisibilityScope?
    var tag: AnyHashable?, exactTag: ObjectIdentifier?
    var buttonRole: ButtonRole?
    var layoutValues: [ObjectIdentifier: Any] = [:]
    var container = ContainerValues()
    /// In a bar, it does not share the glass of its neighbours.
    var drawsOwnGlass = false
    /// The glass that a button wants from the bar that it is in.
    var barGlass: Glass?
    /// A bar item without any glass, neither the bar's nor its own.
    var hasNoGlass = false
    /// In a bar, the buttons before and after it are on separate pieces of glass.
    var splitsBarGlass = false
    /// In the middle of the bar at the bottom, whatever else is there.
    var isBarStatus = false
    /// In a bar, its glass is hidden while its menu lies there.
    var isUnderMenu = false
    var section: SectionTrait?
    /// What `sectionActions` gave the section that this is in.
    var sectionActions: AnyView?
    /// Removes the row, from `ForEach.onDelete`.
    var delete: (@MainActor () -> Void)?
    var swipeActions: [RowActions] = []
    /// From `ForEach.onMove` and `onInsert`.
    var rowDrop: RowDrop?
    var isMoveDisabled = false, isDeleteDisabled = false
    /// Alerts show text fields above their buttons.
    var isTextInput = false
    var list = ListTraits()
    var menu = MenuTraits()
}
struct SectionTrait {
    enum Role { case header, row, footer }
    let id: Int
    let role: Role
}

/// What an item knows while it is being placed.
@MainActor
struct RenderContext {
    unowned let host: ViewHost
    /// Position of the current coordinate space in the window.
    var origin = CGPoint.zero
    /// The window, and the part of it that bars and cutouts leave free, in window coordinates.
    var container: CGRect
    var safeArea: CGRect { didSet { (ignoredArea, barRoom) = (nil, nil) } }
    /// The safe area as `ignoresSafeArea` sees it. Inside another `ignoresSafeArea` it is still there, so a background that
    /// starts under the status bar grows to the top of the screen, as on iOS.
    var barArea: CGRect { get { ignoredArea ?? safeArea } set { ignoredArea = newValue } }
    var ignoredArea: CGRect?
    /// The window's own container and safe area, for what is in a card that stands for a window.
    var outer: (container: CGRect, safeArea: CGRect)?
    /// Inside a scroll view that goes on under bars: what the bars leave free.
    var areaBetweenBars: CGRect?
    /// The room that a navigation stack or a tab view takes inside `ignoresSafeArea`: its bars stay clear of the status bar.
    var barRoom: CGRect?
    /// The row of a list around what is drawn, in the window. `scrollTo` goes to the whole row.
    var row: CGRect?
    /// Collects the context menus of the list row around this.
    var rowMenus: RowMenus?
    /// The safe area as it was before the keyboard took part of it.
    var withoutKeyboard: CGRect?
    /// In a bar at the bottom: what `background(_:)` fills ends at the keyboard. Measured on iOS 27.2, where the keyboard is see-through.
    var fillsEndAtKeyboard = false
    var spaces: [AnyHashable: CGPoint] = [:]
    /// How the effects around this, such as `scaleEffect`, move what is drawn in the window. All places here leave them out.
    var tilt: ProjectionTransform?
    var spaceTilts: [AnyHashable: ProjectionTransform] = [:]
    var spaceSizes: [AnyHashable: CGSize] = [:]
    /// For `ContainerRelativeShape`.
    var containerShape: ContainerArea?
    /// Top of the visible part of the vertical scroll view around this, in window coordinates.
    var scrollTop: CGFloat?
    var scrollBottom: CGFloat?
    /// Where bars start under which scrolled content fades out, in window coordinates.
    var fadeTop: CGFloat?, fadeBottom: CGFloat?
    /// How much further in the fades begin because of what is in the bars.
    var fadePush: (top: CGFloat, bottom: CGFloat) = (0, 0)
    /// How much of the top bar lies under the status bar.
    var fadeSafeTop: CGFloat = 0
    /// The scroll view around this.
    var viewport: ScrollViewport?
    /// Belongs to the screen around this.
    var zoom: ZoomBox?
    /// The glass container around this, and how far `.offset` has moved what is being drawn since then.
    var glassMemory: GlassMemory?
    var glassOffset = CGSize.zero
    /// Receives the frames of the next layout container's children, in window coordinates.
    var reportChild: ((CGRect) -> Void)?
    /// Where a section of the lazy container around this ends, in window coordinates. Also known when its rows are far away.
    var sectionEnd: ((_ id: Int) -> CGFloat?)?
    /// The same for where its rows start, below the header.
    var sectionStart: ((_ id: Int) -> CGFloat?)?
    func moved(by offset: CGPoint) -> RenderContext {
        var copy = self
        copy.origin = origin + offset
        return copy
    }
}

/// One child of a layout container. Items are rebuilt when views change, so caches need no
/// invalidation.
@MainActor
class LayoutItem {
    let id: Int
    var traits = ItemTraits()
    /// The sizes that were worked out. Most items are asked for one or two, which need no dictionary.
    private struct Known { let proposal: ProposedViewSize, size: CGSize, version: Int? }
    private var first: Known?, second: Known?, others: [ProposedViewSize: Known] = [:]
    /// Counts up when rows of a lazy container turn out to have other heights than assumed. Sizes that depend on them are then
    /// worked out again.
    static var rowsVersion = 0
    /// Set when a size that is being worked out depends on such rows.
    static var dependsOnRows = false
    init(id: Int) { self.id = id }

    final func size(_ proposal: ProposedViewSize) -> CGSize {
        let known = first?.proposal == proposal ? first : second?.proposal == proposal ? second : others.isEmpty ? nil : others[proposal]
        if let known, known.version == nil || known.version == Self.rowsVersion {
            if known.version != nil { Self.dependsOnRows = true }
            return known.size
        }
        let (size, depends) = Self.noticingRows { computeSize(proposal) }
        let new = Known(proposal: proposal, size: size, version: depends ? Self.rowsVersion : nil)
        if first == nil || first?.proposal == proposal { first = new } else if second == nil || second?.proposal == proposal { second = new } else { others[proposal] = new }
        return size
    }
    /// Whether it is as large as `old` was wherever that was asked for, so that nothing around it moves.
    final func takesThePlace(of old: LayoutItem) -> Bool {
        guard id == old.id else { return false }
        for known in [old.first, old.second].compactMap({ $0 }) + old.others.values where known.version != nil || size(known.proposal) != known.size { return false }
        return true
    }
    /// Adds the ids of the outermost nodes that it may draw, and maybe of some inside them. False if they can't be known before.
    func findDrawnIDs(_ ids: inout [Int]) -> Bool { ids.append(id); return true }
    /// Runs `work` and tells whether it depends on rows of a lazy container.
    static func noticingRows<T>(_ work: () -> T) -> (T, Bool) {
        let outer = dependsOnRows
        dependsOnRows = false
        let result = work(), depends = dependsOnRows
        dependsOnRows = outer || depends
        return (result, depends)
    }
    func computeSize(_ proposal: ProposedViewSize) -> CGSize { .zero }
    /// A guide set by the content, as opposed to the guide's default value.
    func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? { nil }
    /// Produces the drawing for this item at `rect`, whose size is `size(proposal)`.
    func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] { [] }

    final func dimensions(_ proposal: ProposedViewSize) -> ViewDimensions {
        let size = size(proposal)
        return ViewDimensions(width: size.width, height: size.height) { key in
            MainActor.assumeIsolated { self.explicitGuide(key, proposal) }
        }
    }
}

/// Wraps one item. The default behaviour passes everything through.
@MainActor
class UnaryItem: LayoutItem {
    let base: LayoutItem
    let isRightToLeft: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues) {
        self.base = base
        isRightToLeft = env.layoutDirection == .rightToLeft
        super.init(id: id)
        traits = base.traits
    }
    func childProposal(_ proposal: ProposedViewSize) -> ProposedViewSize { proposal }
    /// Child origin in a left-to-right layout.
    func childOrigin(_ proposal: ProposedViewSize) -> CGPoint { .zero }

    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { base.size(childProposal(proposal)) }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        guard let value = base.explicitGuide(key, childProposal(proposal)) else { return nil }
        let origin = childOrigin(proposal)
        return value + (key.axis == .horizontal ? origin.x : origin.y)
    }
    override func findDrawnIDs(_ ids: inout [Int]) -> Bool { ids.append(id); return base.findDrawnIDs(&ids) }
    final func childRect(_ rect: CGRect, _ proposal: ProposedViewSize) -> CGRect {
        let size = base.size(childProposal(proposal))
        var origin = childOrigin(proposal)
        if isRightToLeft { origin.x = rect.width - origin.x - size.width }
        return CGRect(origin: rect.origin + origin, size: size)
    }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        base.render(in: childRect(rect, proposal), childProposal(proposal), context)
    }
}

/// Adapts each layout item of its content, so that modifying a `Group` modifies its members.
struct ItemModifierView<Content: View>: View, PrimitiveView {
    typealias Body = Never
    typealias Transform = @MainActor (_ base: LayoutItem, _ id: Int, _ env: EnvironmentValues) -> LayoutItem
    let content: Content
    let transform: Transform
    func makeNode(_ context: NodeContext) -> Node { ItemModifierNode<Content>(context) }
}
final class ItemModifierNode<Content: View>: Node {
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: ItemModifierView<Content>.self) { $0.pointee.content as any View } }, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let transform = look(view, as: ItemModifierView<Content>.self) { $0.pointee.transform }
        return super.makeItems().wrapped { [host, id, env] in transform($0, host.itemID(id, $0.id), env) }
    }
}
extension View {
    func modifyItems(_ transform: @escaping ItemModifierView<Self>.Transform) -> ItemModifierView<Self> {
        ItemModifierView(content: self, transform: transform)
    }
}
extension ItemTraits {
    /// Whether the app tagged the view with this choice, or with the same as an optional.
    func isTagged<S: Hashable>(_ choice: S) -> Bool {
        guard let tag = self.tag, self.exactTag.map({ $0 == ObjectIdentifier(S.self) }) ?? true else { return false }
        return tag == AnyHashable(choice) || tag == AnyHashable(Optional(choice))
    }
    func choice<S: Hashable>(as type: S.Type) -> S? { self.exactTag.map { $0 == ObjectIdentifier(S.self) } ?? true ? self.tag?.base as? S : nil }
}
