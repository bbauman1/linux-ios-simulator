import Foundation

// MARK: - How a sheet or popover shows

/// A height that a sheet can rest at.
public struct PresentationDetent: Hashable, @unchecked Sendable {
    /// What a custom height can depend on.
    @dynamicMemberLookup public struct Context {
        public let maxDetentValue: CGFloat
        let environment: EnvironmentValues
        public subscript<T>(dynamicMember path: KeyPath<EnvironmentValues, T>) -> T { environment[keyPath: path] }
    }
    enum Kind: Hashable { case large, medium, fraction(CGFloat), height(CGFloat), custom(ObjectIdentifier) }
    let kind: Kind
    var resolve: ((Context) -> CGFloat?)?
    public static let medium = Self(kind: .medium), large = Self(kind: .large)
    public static func fraction(_ fraction: CGFloat) -> Self { Self(kind: .fraction(fraction)) }
    public static func height(_ height: CGFloat) -> Self { Self(kind: .height(height)) }
    public static func custom<D: CustomPresentationDetent>(_ type: D.Type) -> Self { Self(kind: .custom(ObjectIdentifier(type)), resolve: { D.height(in: $0) }) }
    public static func == (a: Self, b: Self) -> Bool { a.kind == b.kind }
    public func hash(into hasher: inout Hasher) { hasher.combine(kind) }
    /// The height above the bottom safe area.
    func height(_ context: Context) -> CGFloat {
        let wanted: CGFloat = switch kind {
        case .large: context.maxDetentValue
        // Measured: 419.33 of 749 on an iPhone 16.
        case .medium: (context.maxDetentValue * 0.56 * 3).rounded() / 3
        case .fraction(let part): context.maxDetentValue * part
        case .height(let height): height
        case .custom: resolve?(context) ?? 0
        }
        return min(max(wanted, 0), context.maxDetentValue)
    }
}
public protocol CustomPresentationDetent { static func height(in context: PresentationDetent.Context) -> CGFloat? }
extension CustomPresentationDetent { public typealias Context = PresentationDetent.Context }

public struct PresentationAdaptation: Hashable, Sendable {
    enum Kind { case automatic, none, popover, sheet, cover }
    let kind: Kind
    public static let automatic = Self(kind: .automatic), none = Self(kind: .none), popover = Self(kind: .popover), sheet = Self(kind: .sheet), fullScreenCover = Self(kind: .cover)
}
public struct PresentationBackgroundInteraction: Sendable {
    enum Kind: Sendable { case automatic, enabled, disabled, upThrough(PresentationDetent) }
    let kind: Kind
    public static let automatic = Self(kind: .automatic), enabled = Self(kind: .enabled), disabled = Self(kind: .disabled)
    public static func enabled(upThrough detent: PresentationDetent) -> Self { Self(kind: .upThrough(detent)) }
}
public struct PresentationContentInteraction: Equatable, Sendable {
    let resizes: Bool?
    public static let automatic = Self(resizes: nil), resizes = Self(resizes: true), scrolls = Self(resizes: false)
}

/// What the content asks of the sheet or popover it is in.
struct PresentationSettings {
    var detents: Set<PresentationDetent>?, selection: Binding<PresentationDetent>?
    var indicator = Visibility.automatic, cornerRadius: CGFloat?, background: LatestBackground?
    var interaction = PresentationBackgroundInteraction.automatic, content = PresentationContentInteraction.automatic
    var adaptation = PresentationAdaptation.automatic, isLocked = false, sizing = PresentationSizingKind.automatic
    /// Asked instead of closing, when someone wants to close the sheet.
    var asks: (@MainActor () -> Void)?
    /// What a swipe down or a tap beside the sheet does. False if it stays.
    @MainActor func leaves(_ dismiss: () -> Void) -> Bool {
        if let asks { asks(); return false }
        if !isLocked { dismiss() }
        return !isLocked
    }
}
enum PresentationSizingKind { case automatic, page, form, fitted }
struct PresentationSettingsKey: PreferenceKey {
    static var defaultValue: PresentationSettings { .init() }
    static func reduce(value: inout PresentationSettings, nextValue: () -> PresentationSettings) {
        let next = nextValue()
        if value.detents == nil { (value.detents, value.selection) = (next.detents, next.selection) }
        if value.indicator == .automatic { value.indicator = next.indicator }
        value.cornerRadius = value.cornerRadius ?? next.cornerRadius
        value.background = value.background ?? next.background
        if case .automatic = value.interaction.kind { value.interaction = next.interaction }
        if value.content == .automatic { value.content = next.content }
        if value.adaptation == .automatic { value.adaptation = next.adaptation }
        value.isLocked = value.isLocked || next.isLocked
        value.asks = value.asks ?? next.asks
        if value.sizing == .automatic { value.sizing = next.sizing }
    }
}
extension View {
    private func settings(_ change: @escaping (inout PresentationSettings) -> Void) -> some View { transformPreference(PresentationSettingsKey.self, change) }
    nonisolated public func presentationDetents(_ detents: Set<PresentationDetent>) -> some View { settings { $0.detents = detents } }
    nonisolated public func presentationDetents(_ detents: Set<PresentationDetent>, selection: Binding<PresentationDetent>) -> some View { settings { ($0.detents, $0.selection) = (detents, selection) } }
    nonisolated public func presentationDragIndicator(_ visibility: Visibility) -> some View { settings { $0.indicator = visibility } }
    nonisolated public func presentationCornerRadius(_ radius: CGFloat?) -> some View { settings { $0.cornerRadius = radius } }
    nonisolated public func presentationBackground<S: ShapeStyle>(_ style: S) -> some View { PresentationBackground(content: self, background: AnyView(Rectangle().fill(style)), style: AnyShapeStyle(style)) }
    nonisolated public func presentationBackground<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View {
        PresentationBackground(content: self, background: AnyView(ZStack(alignment: alignment) { content() }))
    }
    nonisolated public func presentationBackgroundInteraction(_ interaction: PresentationBackgroundInteraction) -> some View { settings { $0.interaction = interaction } }
    nonisolated public func presentationContentInteraction(_ behavior: PresentationContentInteraction) -> some View { settings { $0.content = behavior } }
    /// Where a sheet goes on a wide screen. A sheet as wide as a phone has only one place, and on an iPad ours stay in the middle.
    nonisolated public func presentationPlacement(_ placement: PresentationPlacement) -> some View { self }
    nonisolated public func presentationCompactAdaptation(_ adaptation: PresentationAdaptation) -> some View { settings { $0.adaptation = adaptation } }
    nonisolated public func presentationCompactAdaptation(horizontal: PresentationAdaptation, vertical: PresentationAdaptation) -> some View { settings { $0.adaptation = horizontal } }
    /// How large the card is in a wide window. A size of the app's own isn't asked for yet.
    nonisolated public func presentationSizing<S: PresentationSizing>(_ sizing: S) -> some View {
        settings { $0.sizing = sizing is PagePresentationSizing ? .page : sizing is FormPresentationSizing ? .form : sizing is FittedPresentationSizing ? .fitted : .automatic }
    }
    nonisolated public func dismissalConfirmationDialog<A: View>(_ title: Text, shouldPresent: Bool, @ViewBuilder actions: () -> A) -> some View { modifier(DismissalDialog(title: title, isNeeded: shouldPresent, actions: actions(), message: EmptyView())) }
    nonisolated public func dismissalConfirmationDialog<A: View, M: View>(_ title: Text, shouldPresent: Bool, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { modifier(DismissalDialog(title: title, isNeeded: shouldPresent, actions: actions(), message: message())) }
    nonisolated public func dismissalConfirmationDialog<A: View>(_ titleKey: LocalizedStringKey, shouldPresent: Bool, @ViewBuilder actions: () -> A) -> some View { dismissalConfirmationDialog(Text(titleKey), shouldPresent: shouldPresent, actions: actions) }
    nonisolated public func dismissalConfirmationDialog<A: View, M: View>(_ titleKey: LocalizedStringKey, shouldPresent: Bool, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { dismissalConfirmationDialog(Text(titleKey), shouldPresent: shouldPresent, actions: actions, message: message) }
    @_disfavoredOverload nonisolated public func dismissalConfirmationDialog<S: StringProtocol, A: View>(_ title: S, shouldPresent: Bool, @ViewBuilder actions: () -> A) -> some View { dismissalConfirmationDialog(Text(title), shouldPresent: shouldPresent, actions: actions) }
    @_disfavoredOverload nonisolated public func dismissalConfirmationDialog<S: StringProtocol, A: View, M: View>(_ title: S, shouldPresent: Bool, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> some View { dismissalConfirmationDialog(Text(title), shouldPresent: shouldPresent, actions: actions, message: message) }
    nonisolated public func interactiveDismissDisabled(_ isDisabled: Bool = true) -> some View { settings { $0.isLocked = isDisabled } }
}

/// The question before a sheet closes. Cancel keeps it open, and every other choice closes it.
private struct DismissalDialog<Actions: View, Message: View>: ViewModifier {
    let title: Text, isNeeded: Bool, actions: Actions, message: Message
    @State private var isShown = false
    @Environment(\.dismiss) private var dismiss
    func body(content: Content) -> some View {
        let dismiss = dismiss, isNeeded = isNeeded, shows = $isShown
        content.transformPreference(PresentationSettingsKey.self) { if isNeeded { $0.asks = { shows.wrappedValue = true } } }
            .confirmationDialog(title, isPresented: $isShown, titleVisibility: .visible) {
                ChildrenReader(actions) { children in
                    ForEach(children) { child in
                        let stays = child.traits.buttonRole == .cancel
                        child.modifyItems { AlertActionItem($0, id: $1, env: $2, dismiss: DismissAction { if !stays { dismiss() } }) }
                    }
                    // The choices that the system adds.
                    if !children.contains(where: { $0.traits.buttonRole == .destructive }) { Button("Close", role: .destructive) { dismiss() } }
                    if !children.contains(where: { $0.traits.buttonRole == .cancel }) { Button("Cancel", role: .cancel) {} }
                }
            } message: { message }
    }
}
/// The background that the content asks for now. The sheet compares its settings, and two views can't be compared: handing over
/// the background itself would count as a new setting on each update of the content, which updates the sheet and its content again.
@MainActor final class LatestBackground {
    /// The style is what a popover and its arrow are filled with. A view has none and lies behind the content only.
    let view = StateLocation<AnyView?>(nil), style = StateLocation<AnyShapeStyle?>(nil)
    nonisolated init() {}
}
struct LatestBackgroundView: View {
    let latest: LatestBackground
    var body: some View { latest.view.get() }
}
private struct PresentationBackground<Content: View>: View {
    let content: Content, background: AnyView
    var style: AnyShapeStyle?
    @State private var latest = LatestBackground()
    var body: some View {
        let latest = latest
        let _ = latest.view.set(background, transaction: .current), _ = latest.style.set(style, transaction: .current)
        content.transformPreference(PresentationSettingsKey.self) { $0.background = latest }
    }
}

// MARK: - Sheet

extension PresentationSettings {
    /// Whether the screen behind a sheet of this height can be used.
    func letsTouchesThrough(_ heights: [(detent: PresentationDetent, height: CGFloat)], _ rest: CGFloat) -> Bool {
        switch interaction.kind {
        case .enabled: true
        case .upThrough(let top): rest <= (heights.first { $0.detent == top }?.height ?? 0)
        case .automatic, .disabled: false
        }
    }
}
/// Whether what is behind a sheet can still be used.
struct OpenBehindKey: PreferenceKey { static var defaultValue: Bool { false }; static func reduce(value: inout Bool, nextValue: () -> Bool) {} }
/// How far the screen has sunk back behind each sheet: 1 at full height, and 0 where the sheet leaves it alone. It follows the finger.
/// Set while the sheet's body runs, and read when the screen is drawn after that.
@MainActor final class SheetDepths {
    var values: [Int: CGFloat] = [:]
    nonisolated init() {}
}
/// A sheet that rests at one of its heights, follows a finger between them, and closes when it is pulled below them.
struct SheetView: View {
    let item: Presentation
    var depths: SheetDepths?
    /// Of two full sheets, the lower one is narrower and darker, and the upper one begins 10 points further down.
    var isBehind = false, isOver = false
    /// Tells the screen behind whether it should sink back, which it does only under a sheet of full height.
    let setFull: @MainActor (Bool) -> Void
    @State private var settings = PresentationSettings()
    @State private var chosen: PresentationDetent?
    /// How far a finger has moved the sheet from where it rests. Down is positive.
    @State private var distance: CGFloat = 0
    @Environment(\.self) private var environment
    @Environment(\.isInSheet) private var isInSheet
    /// On iOS 27.2 a narrow window's buttons stay in view above the sheet.
    @Environment(\.hasWindowButtons) private var hasWindowButtons
    @Environment(\.deviceFold) private var fold
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.colorScheme) private var scheme
    /// The dimming goes by the page below, also where the sheet has a scheme of its own.
    @Environment(\.presenterScheme) private var presenterScheme
    var body: some View {
        GeometryReader { proxy in
            // On the outer display of a folding iPhone it covers the bar at the side, but not with its content.
            let side = fold?.hasVerticalBar == true ? proxy.safeAreaInsets.trailing : 0
            sheet(PresentationDetent.Context(maxDetentValue: proxy.size.height - (hasWindowButtons ? 44 : usesGlass && !isOver ? 0 : 10), environment: environment), width: proxy.size.width + side, safe: max(proxy.windowBottomInset, proxy.safeAreaInsets.bottom), side: side)
                .ignoresSafeArea(.container, edges: side > 0 ? .trailing : [])
        }
    }
    private var resting: PresentationDetent? {
        guard let detents = settings.detents, !detents.isEmpty else { return nil }
        if let wanted = settings.selection?.wrappedValue ?? chosen, detents.contains(wanted) { return wanted }
        return nil
    }
    private func sheet(_ context: PresentationDetent.Context, width: CGFloat, safe: CGFloat, side: CGFloat) -> some View {
        let large = context.maxDetentValue
        let heights = (settings.detents.flatMap { $0.isEmpty ? nil : $0 } ?? [.large]).map { (detent: $0, height: $0.height(context)) }.sorted { $0.height < $1.height }
        let rest = heights.first { $0.detent == resting }?.height ?? heights[0].height
        let lowest = heights[0].height, highest = heights.last!.height
        // Between its heights the sheet changes size. Below them it moves, and above them it resists.
        let wanted = rest - distance, isFull = rest >= large - 1
        let height = min(max(wanted, lowest), highest) + (wanted > highest && highest < large ? TouchTracker.rubberBand(wanted - highest, 100) : 0)
        let below = settings.isLocked && wanted < lowest ? TouchTracker.rubberBand(lowest - wanted, 300) : max(lowest - wanted, 0)
        let isLocked = settings.isLocked
        // On glass, below its full height, all of it is drawn smaller and 8 points from the edges. `float` is 1 there.
        let before = heights.last { $0.height < large - 1 }?.height
        let float = !usesGlass ? 0 : before.map { highest < large - 1 ? 1 : 1 - min(max((height - $0) / (large - $0), 0), 1) } ?? 0
        // Halfway up the glass turns solid by itself, as recorded in test-apps/11-sheets-swiftui.
        let glass: CGFloat = float < 0.5 ? 0 : 1
        let scale = 1 - 16 * float / max(width, 17), dimming = isOver ? 0 : usesGlass ? (presenterScheme ?? scheme == .dark ? 0.48 : 0.2) : isInSheet || !isFull ? 0.12 : 0
        // As recorded on iOS 18.0, the screen behind moves with the sheet, from the last height below the full one on.
        let _ = depths?.values[item.id] = highest < large - 1 ? 0 : below > 0 ? 1 - min(below / max(large, 1), 1) : before.map { min(max((height - $0) / max(large - $0, 1), 0), 1) } ?? 1
        let shape = SheetShape(radius: settings.cornerRadius ?? (usesGlass ? 38 : 10), bottomRadius: usesGlass ? 54 / scale * min(4 * float, 1) : 0, extra: usesGlass ? safe : 200)
        return ZStack(alignment: .bottom) {
            // The first sheet of full height turns the screen behind it into a card that is dimmed already.
            Color.black.opacity(settings.letsTouchesThrough(heights, rest) ? 0 : dimming).contentShape(Rectangle()).ignoresSafeArea().onTapGesture { _ = settings.leaves(item.dismiss) }
                .allowsHitTesting(!settings.letsTouchesThrough(heights, rest)).animation(.present, value: resting)
            Page(content: item.content).environment(\.sheetFloat, settings.background == nil ? glass : 0).environment(\.isInPartialSheet, !isFull || usesGlass).frame(maxWidth: .infinity, maxHeight: .infinity).avoidsKeyboard().safeAreaPadding(.trailing, side)
                .background { if let background = settings.background { LatestBackgroundView(latest: background).ignoresSafeArea() } else { Color.systemBackground.opacity(1 - glass).environment(\.isInSheet, true).animation(.sheetTurnsSolid, value: glass).ignoresSafeArea() } }
                .overlay(alignment: .top) { if settings.indicator == .visible || (settings.indicator == .automatic && heights.count > 1) {
                    // A tap goes on to the next height, and from the last one to the first.
                    if heights.count > 1 {
                        SheetGrabber().onTapGesture { [next = heights.first { $0.height > rest } ?? heights[0]] in withAnimation(.present) { chosen = next.detent; settings.selection?.wrappedValue = next.detent } }
                    } else { SheetGrabber() }
                } }
                .modifyItems { SheetTopItem($0, id: $1, env: $2) }
                .overlay { if usesGlass { Color.black.opacity(isBehind ? (scheme == .dark ? 0.3 : 0.12) : 0).ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true) } }
                .modifyItems { [top = settings.cornerRadius ?? 38, bottom = float > 0 ? 54 : 62 as CGFloat, safe] in SheetCornersItem($0, id: $1, env: $2, top: top, bottom: bottom, safe: safe) }
                .clipShape(shape)
                .effect { [dark = usesGlass && before != nil && settings.background == nil && float > 0.5 ? scheme == .dark : nil] in $0.glassBelow = dark }
                .background {
                    if usesGlass, before != nil, settings.background == nil { Color.clear.glassEffect(.frosted, in: shape) }
                    // A material shows next to nothing of the page on iOS 27.2: an even 245 over orange and blue. What it looks like in the dark wasn't measured.
                    else if usesGlass, settings.background?.style.get()?.style is Material { shape.fill(Color.systemBackground).environment(\.isInSheet, true) }
                }
                .frame(height: height)
                .scaleEffect(scale, anchor: .bottom)
                .scaleEffect(isBehind ? 1 - 30 / max(width, 60) : 1, anchor: .top)
                .offset(y: usesGlass ? 0 : below)
                // Moved only after its layout, so that its content still reaches the lower edge.
                .effect { [move = usesGlass ? below * scale + safe * (1 - scale) - 8 * float : 0] in $0.frame.origin.y += move }
                .observePreference(PresentationSettingsKey.self) { settings = $0 }
                .interactive {
                    $0.pullsBothWays = heights.count > 1 && settings.content != .scrolls
                    $0.pull = DragHandler(minimumDistance: 10, changed: { drag, _ in distance = drag.location.y - drag.start.y }, ended: { drag, _ in
                        let moved = drag.location.y - drag.start.y, end = rest - moved - drag.velocity.height * 0.1
                        if end < lowest * 0.6, settings.leaves(item.dismiss) { return }
                        let target = heights.min { abs($0.height - end) < abs($1.height - end) }!.detent
                        withAnimation(.present) {
                            distance = 0
                            if heights.count > 1 { chosen = target; settings.selection?.wrappedValue = target }
                        }
                    }, cancelled: { withAnimation(.present) { distance = 0 } })
                }
                .animation(.present, value: resting)
                .transition(.parts(insertion: [.window(.bottom, 1)], removal: [.window(.bottom, 1)]))
        }
        .preference(key: OpenBehindKey.self, value: settings.letsTouchesThrough(heights, rest))
        .onChange(of: isFull, initial: true) { setFull($1) }
    }
}
struct SheetGrabber: View {
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        if usesGlass { bar(Color.adaptive(0xC4C4C7, 0xEBEBF5, 1, 0.43), CGSize(width: 60, height: 4.5), -4.5) } else { bar(Color.adaptive(0xC4C4C6, 0x626267), CGSize(width: 36, height: 5), -5) }
    }
    private func bar(_ color: Color, _ size: CGSize, _ top: CGFloat) -> some View {
        Capsule().fill(color).frame(width: size.width, height: size.height).frame(width: 76, height: 25)
            .accessibilityElement().accessibilityLabel("Sheet Grabber").padding(.top, top)
    }
}
/// On iOS 27 the sheet's corners are the ones that concentric shapes inside follow. Measured: 38 and 54 points for one of medium height.
private final class SheetCornersItem: UnaryItem {
    let top: CGFloat, bottom: CGFloat, safe: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, top: CGFloat, bottom: CGFloat, safe: CGFloat) { (self.top, self.bottom, self.safe) = (top, bottom, safe); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var context = context
        // Only on phones with round corners, as for the screen itself.
        if context.containerShape?.isScreen == true {
            let frame = CGRect(x: rect.minX + context.origin.x, y: rect.minY + context.origin.y, width: rect.width, height: rect.height + safe)
            context.containerShape = ContainerArea(shape: UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: bottom, bottomTrailingRadius: bottom, topTrailingRadius: top), frame: frame, isScreen: true)
        }
        return super.render(in: rect, p, context)
    }
}
/// Rounded at the top, and open at the bottom so that the sheet covers the home indicator area.
/// Nothing in a sheet reaches above it, even where it touches the status bar.
private final class SheetTopItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var context = context
        let top = max(context.origin.y + rect.minY, context.container.minY)
        context.container = CGRect(x: context.container.minX, y: top, width: context.container.width, height: max(context.container.maxY - top, 0))
        return super.render(in: rect, p, context)
    }
}
struct SheetShape: Shape {
    /// `extra` is how far it reaches beyond the content.
    var radius: CGFloat, bottomRadius: CGFloat, extra: CGFloat
    nonisolated func path(in rect: CGRect) -> Path {
        UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: bottomRadius, bottomTrailingRadius: bottomRadius, topTrailingRadius: radius).path(in: CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height + extra))
    }
}
private struct PartialSheetKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct SheetFloatKey: EnvironmentKey { static var defaultValue: CGFloat { 0 } }
extension EnvironmentValues {
    /// Whether what the sheet presents goes over the whole window: below its full height, and always on iOS 27.
    var isInPartialSheet: Bool { get { self[PartialSheetKey.self] } set { self[PartialSheetKey.self] = newValue } }
    /// 1 on a sheet of glass, where the system background gives way to it.
    var sheetFloat: CGFloat { get { self[SheetFloatKey.self] } set { self[SheetFloatKey.self] = newValue } }
}

// MARK: - Popover

/// On an iPhone a popover is a sheet, unless its content asks to stay a bubble. In a wide window it is always a bubble.
struct PopoverView: View {
    let item: Presentation, setFull: @MainActor (Bool) -> Void
    @State private var staysBubble = false
    @State private var background: LatestBackground?
    @Environment(\.isWideWindow) private var isWide
    var body: some View {
        let style = background?.style.get()
        ZStack {
            if isWide || staysBubble, let anchor = item.anchor {
                Color.clear.contentShape(Rectangle()).ignoresSafeArea().onTapGesture(perform: item.dismiss).accessibilityElement().accessibilityLabel("dismiss popup")
                Page(content: item.content).transformEnvironment(\.self) { if isWide { ($0.isWideWindow, $0.horizontalSizeClass) = (true, .compact) } }.background { if let background, style == nil { LatestBackgroundView(latest: background) } }.modifyItems { BubbleItem($0, id: $1, env: $2, anchor: anchor, style: style) }.onAppear { setFull(false) }
            } else {
                SheetView(item: item, setFull: setFull)
            }
        }
        .observePreference(PresentationSettingsKey.self) { staysBubble = [.popover, .none].contains($0.adaptation); if background !== $0.background { background = $0.background } }
    }
}
/// Places the content above the anchor, or below it when there is no room, on a bubble that points at it. In a wide window it can also be at the sides.
final class BubbleItem: UnaryItem {
    let anchor: FloatingAnchor, fill: Paint, isFilled: Bool, usesGlass: Bool, isDark: Bool, isWide: Bool
    static let arrow = CGSize(width: 26, height: 13)
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, anchor: FloatingAnchor, isMenu: Bool = false, style: AnyShapeStyle? = nil) {
        (self.anchor, usesGlass, isDark, isWide) = (anchor, env.usesGlass, env.colorScheme == .dark, env.isWideWindow)
        var raised = env
        raised.isInSheet = true
        isFilled = style != nil
        fill = style?.paint(in: raised) ?? (isMenu ? Material.regular.paint(in: env) : .color(Color.systemBackground.resolve(in: raised)))
        super.init(base, id: id, env: env)
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    /// The edge of the anchor that the bubble is at. On an iPad with iOS 18.0 one without a wish goes to the trailing side, or above if there is no room, and one whose wish doesn't fit above.
    private func side(_ size: CGSize, in area: CGRect) -> Edge {
        let from = anchor.frame, arrow = Self.arrow.height
        let isAbove = from.minY - arrow - size.height >= area.minY || from.minY - area.minY > area.maxY - from.maxY
        guard isWide else { return isAbove ? .top : .bottom }
        func fits(_ edge: Edge) -> Bool {
            switch edge {
            case .top: from.minY - arrow - size.height >= area.minY
            case .bottom: from.maxY + arrow + size.height <= area.maxY
            case .leading, .trailing: (edge == .leading) != isRightToLeft ? from.minX - arrow - size.width >= area.minX : from.maxX + arrow + size.width <= area.maxX
            }
        }
        let order: [Edge] = anchor.isInBar ? [.bottom, .top, .trailing, .leading] : anchor.edge.map { [$0, .top, .bottom, .trailing, .leading] } ?? [.trailing, .top, .bottom, .leading]
        return order.first(where: fits) ?? (isAbove ? .top : .bottom)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let area = isWide ? context.safeArea.insetBy(dx: 19, dy: 10) : context.safeArea.insetBy(dx: 10, dy: 10), arrow = Self.arrow
        // A bar button is higher than a flat symbol in it.
        let from = isWide && anchor.isInBar ? anchor.frame.insetBy(dx: 0, dy: min(0, (anchor.frame.height - 22) / 2)) : anchor.frame
        // In a wide window the content says how large it is.
        let wish = isWide ? base.size(.unspecified) : base.size(ProposedViewSize(width: area.width, height: area.height))
        let size = CGSize(width: min(wish.width, area.width), height: min(wish.height, area.height)), side = side(size, in: area)
        let radius = usesGlass ? min(isWide ? 27 : 34, size.width / 2, size.height / 2) : 13
        if usesGlass, isWide, anchor.isInBar {
            // It comes out of the button and covers it.
            let all = CGRect(origin: .zero, size: CGSize(width: context.safeArea.maxX, height: area.maxY)).insetBy(dx: 10, dy: 0)
            let x = min(max((from.midX - size.width / 2).rounded(.down), all.minX), max(all.minX, all.maxX - size.width))
            return bubble(CGRect(origin: CGPoint(x: x, y: from.midY - 22) - context.origin, size: size), radius, side: .top, tip: from.midX - x, hasArrow: false, context)
        }
        if side == .leading || side == .trailing {
            let isLeft = (side == .leading) != isRightToLeft
            let x = isLeft ? from.minX - arrow.height - size.width : from.maxX + arrow.height
            let y = min(max(((from.midY - size.height / 2) * 2).rounded(.down) / 2, area.minY), max(area.minY, area.maxY - size.height))
            let tip = min(max(from.midY - y, radius + arrow.width / 2), size.height - radius - arrow.width / 2)
            return bubble(CGRect(origin: CGPoint(x: x, y: y) - context.origin, size: size), radius, side: isLeft ? .trailing : .leading, tip: tip, context)
        }
        let isAbove = side == .top
        let x = min(max(((from.midX - size.width / 2) * 3).rounded(.down) / 3, area.minX), max(area.minX, area.maxX - size.width))
        let y = isAbove ? from.minY - arrow.height - size.height : from.maxY + arrow.height
        // On an iPad with iOS 18 the arrow may reach into a corner, which is square then.
        let end = arrow.width / 2 + (isWide && !usesGlass ? 0 : radius), tip = min(max(from.midX - x, end), size.width - end)
        return bubble(CGRect(origin: CGPoint(x: x, y: y) - context.origin, size: size), radius, side: isAbove ? .bottom : .top, tip: tip, context)
    }
    /// `side` is the edge of the bubble that has the arrow, whatever the direction of reading.
    private func bubble(_ frame: CGRect, _ radius: CGFloat, side: Edge, tip: CGFloat, hasArrow: Bool = true, _ context: RenderContext) -> [RenderNode] {
        let size = frame.size, arrow = Self.arrow, isFar = side == .bottom || side == .trailing, isSideways = side == .leading || side == .trailing
        var node = RenderNode(id: id, frame: frame)
        let outline = isSideways || usesGlass ? RoundedRectangle(cornerRadius: radius).path(in: node.bounds) : {
            let first = tip - arrow.width / 2 < radius ? 0 : radius, last = tip + arrow.width / 2 > size.width - radius ? 0 : radius
            return UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(topLeading: isFar ? radius : first, bottomLeading: isFar ? first : radius, bottomTrailing: isFar ? last : radius, topTrailing: isFar ? radius : last)).path(in: node.bounds)
        }()
        var shape = outline
        let edge = !isFar ? 0 : isSideways ? size.width : size.height, out: CGFloat = isFar ? 1 : -1, point = edge + out * arrow.height, inside = edge - out
        func at(_ along: CGFloat, _ away: CGFloat) -> CGPoint { isSideways ? CGPoint(x: away, y: along) : CGPoint(x: along, y: away) }
        // Slightly hollow sides and a blunt tip.
        shape.move(to: at(tip - arrow.width / 2, inside))
        shape.addLine(to: at(tip - arrow.width / 2, edge))
        shape.addQuadCurve(to: at(tip - 2, point - out), control: at(tip - arrow.width / 4 - 1, edge + (point - edge) * 0.35))
        shape.addQuadCurve(to: at(tip + 2, point - out), control: at(tip, point + out))
        shape.addQuadCurve(to: at(tip + arrow.width / 2, edge), control: at(tip + arrow.width / 4 + 1, edge + (point - edge) * 0.35))
        shape.addLine(to: at(tip + arrow.width / 2, inside))
        shape.closeSubpath()
        var back = RenderNode(id: -id, frame: node.bounds)
        back.content = .shape(hasArrow ? shape : outline, fill, ShapeDrawing())
        var content = RenderNode(id: -id - (1 << 41), frame: node.bounds)
        content.clip = outline
        content.children = base.render(in: node.bounds, ProposedViewSize(width: size.width, height: size.height), context.moved(by: frame.origin))
        if usesGlass, !isFilled {
            back.content = .glass(GlassDrawing(kind: .frosted, isDark: isDark, shapes: [.init(rect: back.bounds, cornerRadius: radius, arrow: hasArrow ? .init(at: tip, height: arrow.height, side: isSideways ? (isFar ? 8 : 4) : isFar ? 2 : 1) : nil)]))
            node.children = [back, content]
            node.glassBelow = isDark
        } else { node.children = [.panelShadow(id: -id - (1 << 42), frame: node.bounds, cornerRadius: radius, isBubble: !isWide), back, content] }
        // Keeps taps beside the content from closing it.
        node.contentShape = Path(node.bounds)
        // On glass it comes out of its arrow.
        let parts: [TransitionPart] = usesGlass ? [.opacity, .scale(x: 0.1, y: 0.1, anchor: isSideways ? UnitPoint(x: point / max(size.width, 1), y: tip / max(size.height, 1)) : UnitPoint(x: tip / max(size.width, 1), y: point / max(size.height, 1)))] : [.opacity]
        node.transition = NodeTransition(insertion: parts, removal: parts)
        return [node]
    }
}

public struct PresentationPlacement: Hashable, Sendable {
    enum Place { case automatic, center, leading, trailing }
    let place: Place
    public static let automatic = Self(place: .automatic), center = Self(place: .center), leading = Self(place: .leading), trailing = Self(place: .trailing)
}
