@_spi(Host) import SwiftUI
import UIKit
// A SwiftUI view tree inside a UIView: it draws the tree's nodes, passes touches and text in, and shows its accessibility elements.

/// Learns the content's sizes while it is laid out.
final class SizeProbe { var ideal = CGSize.zero, fitted = CGSize.zero }
struct ProbeLayout: Layout {
    let probe: SizeProbe
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let content = subviews.first else { return .zero }
        probe.ideal = content.sizeThatFits(.unspecified)
        probe.fitted = content.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        return content.sizeThatFits(proposal)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for s in subviews { s.place(at: bounds.origin, proposal: proposal) }
    }
}
final class HostReference: @unchecked Sendable { weak var view: HostView? }
private struct HostKey: EnvironmentKey { static let defaultValue = HostReference() }
extension EnvironmentValues { var _uiHost: HostReference { get { self[HostKey.self] } set { self[HostKey.self] = newValue } } }

private func now() -> Double { UIKit.CACurrentMediaTime() }

@MainActor enum Shared {
    static let text = RenderTextEngine(scale: UIScreen.main.scale)
    static var drawings: [Bool: Drawing] = [:]
    static func drawing(isDark: Bool) -> Drawing {
        if let d = drawings[isDark] { return d }
        AssetCatalog.isOnPad = UIDevice.current.userInterfaceIdiom == .pad
        let d = Drawing(text: text, assets: AssetCatalog(folder: nil, scale: UIScreen.main.scale, isDark: isDark))
        drawings[isDark] = d
        _ = NamedColors.install
        return d
    }
}

@MainActor final class HostView: UIView, _SIMFrameClient, UIKeyInput, _SIMTypedText, _SIMFitsWidth {
    /// Made when it is first needed. By then the view is usually in its place, so it knows the SwiftUI views around it.
    private(set) lazy var host: ViewHost = makeHost()
    private var isMade = false, root: AnyView
    /// The environment around the UIKit view that this one is in, when that is itself inside SwiftUI.
    private var surrounding: EnvironmentValues?
    let probe = SizeProbe()
    private let animator = Animator(), reference = HostReference()
    private var shown: RenderNode?
    private(set) lazy var glass: KeptGlass = {
        let kept = KeptGlass()
        kept.others = { [weak self] in self.map { [$0.glass] + $0.layerViews.map(\.glass) } ?? [] }
        return kept
    }()
    private var isDark = false, needsRender = true, isRendering = false
    private var elements: [ElementView] = [], elementsAreOld = false
    var sizesContent = false
    /// UIKit views inside the SwiftUI tree, by the identifier that marks their place.
    var embedded: [String: UIView] = [:]
    /// How many of UIKit's gesture recognizers are on views in the SwiftUI tree
    var recognizerCount = 0
    var onIdealSize: ((CGSize) -> Void)?

    /// Made while the app starts. Its views come up inactive and then hear that the app became active, although it already is when they are first laid out.
    private var isLaunching: Bool
    /// The environment of the representable that is making or updating its view right now
    static var current: EnvironmentValues?

    init(root: AnyView) {
        self.root = root
        surrounding = Self.current
        isLaunching = UIApplication.shared.applicationState == .inactive
        super.init(frame: .zero)
        isOpaque = false
        contentMode = .redraw
        isMultipleTouchEnabled = true
        reference.view = self
        isDark = traitCollection.userInterfaceStyle == .dark
        _simUseTypedText(self)
        _simUseWidth(self)
        _SIMFrames.add(self)
        _ = takesLinks
        for (name, phase) in [(UIApplication.didBecomeActiveNotification, ScenePhase.active), (UIApplication.willResignActiveNotification, .inactive), (UIApplication.didEnterBackgroundNotification, .background), (UIApplication.willEnterForegroundNotification, .inactive)] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.enter(phase) } }
        }
        for name in [UIAccessibility.reduceMotionStatusDidChangeNotification, UIAccessibility.reduceTransparencyStatusDidChangeNotification, UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
                     UIAccessibility.differentiateWithoutColorDidChangeNotification, UIAccessibility.buttonShapesEnabledStatusDidChangeNotification,
                     UIAccessibility.voiceOverStatusDidChangeNotification, UIAccessibility.boldTextStatusDidChangeNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.readTraits() } }
        }
        for name in [UIResponder.keyboardWillShowNotification, UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardWillHideNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in MainActor.assumeIsolated { self?.keyboardMoves(note) } }
        }
        NotificationCenter.default.addObserver(forName: Notification.Name("UISimWillReadAccessibilityTree"), object: nil, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.showElements() } }
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    isolated deinit { if isMade { host.close() } }
    private func makeHost() -> ViewHost {
        isMade = true
        _ = TextAttributes.install  // before the host, which reads its views when it is made
        var values = surrounding ?? environmentAround() ?? EnvironmentValues()
        values._uiHost = reference
        fill(&values)
        if isLaunching, values.scenePhase == .active {
            values.scenePhase = .inactive
            // As in ViewHost.entersActiveNext
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { [weak self] in MainActor.assumeIsolated { if UIApplication.shared.applicationState == .active { self?.enter(.active) } } }
        }
        _ = Shared.drawing(isDark: isDark)
        // The real size from the start: a GeometryReader may hand its first size to something that keeps it, such as a UIKit view.
        let i = safeAreaInsets
        let host = ViewHost(size: bounds.size, safeAreaInsets: EdgeInsets(top: i.top, leading: i.left, bottom: i.bottom, trailing: i.right), textEngine: Shared.text, environment: values, imageSize: { [unowned self] in Shared.drawing(isDark: isDark).assets.size($0) },
                            symbolMetrics: { Symbols.metrics($0, scale: UIScreen.main.scale) }, hasSymbol: Symbols.exists, rootView: wrapped(root))
        host.outerUndoManager = { [weak self] in self?.undoManager }
        host.playsAnimatedValues = true
        host.isPartOfPage = isPartOfPage
        host.onPresent = { [weak self] in self?.present($0) }
        host.isInWindow = window != nil  // onAppear and tasks wait for it
        host.showsKeyboard = getenv("SIM_KEYBOARD").map { String(cString: $0) } == "1"  // SwiftUI draws its own. The flow player sets it late.
        return host
    }
    private func wrapped(_ root: AnyView) -> some View { ProbeLayout(probe: probe) { root._reportsNavigation(to: navigation) } }
    func setRoot(_ root: AnyView) {
        self.root = root
        fitted = nil
        if isMade { host.setRootView(wrapped(root)) }
        needsRender = true
        setNeedsLayout()
    }
    func _renderNow() { setNeedsLayout(); layoutIfNeeded() }

    // MARK: SwiftUI around UIKit around SwiftUI

    /// The views in `embedded` that `focused` gives or takes the keyboard, once they are on screen
    var focusing: [String: Bool] = [:]
    private func moveFocus() {
        for (id, isWanted) in focusing {
            guard let view = embedded[id], view.window != nil else { continue }
            focusing[id] = nil
            if isWanted { if view._firstResponder == nil { _ = view._focusable?.becomeFirstResponder() } } else { _ = view._firstResponder?.resignFirstResponder() }
        }
    }
    /// The environments of the views in `embedded`
    var environments: [String: EnvironmentValues] = [:]
    private func environmentAround() -> EnvironmentValues? {
        var inner: UIView = self
        while let outer = inner.superview {
            if let host = outer as? HostView { return host.embedded.first { $0.value === (inner as? PlaceView)?.inner }.flatMap { host.environments[$0.key] } }
            inner = outer
        }
        return nil
    }
    /// Hands a changed environment to the SwiftUI views inside `view`.
    static func pass(_ environment: EnvironmentValues, to view: UIView) {
        if let inner = view as? HostView { inner.surround(with: environment) } else { for v in view.subviews { pass(environment, to: v) } }
    }
    private func surround(with environment: EnvironmentValues) {
        surrounding = environment
        guard isMade else { return }
        host.updateEnvironment { $0 = environment; $0._uiHost = reference; fill(&$0) }
    }

    // MARK: Pages that UIKit presents or pushes

    /// The page around this view that can be taken away, and whether it was pushed.
    private var pageToLeave: (page: UIViewController, isPushed: Bool)? {
        var responder: UIResponder? = self
        while let r = responder, !(r is UIViewController) { responder = r.next }
        var page = responder as? UIViewController
        while let c = page {
            if let bar = c.parent as? UINavigationController, let i = bar.viewControllers.firstIndex(of: c), i > 0 { return (c, true) }
            if c.parent == nil { return c.presentingViewController == nil ? nil : (c, false) }
            page = c.parent
        }
        return nil
    }
    /// The bar and the links of these views, when they are on a page of UIKit's navigation controller
    let navigation = OuterNavigation()
    /// Whether UIKit's navigation controller is the next around these views, before any SwiftUI view
    private var isOnPage: Bool {
        var responder = next
        while let r = responder, !(r is HostView) {
            if r is UINavigationController { return true }
            responder = r.next
        }
        return false
    }
    private func leave() {
        guard let (page, isPushed) = pageToLeave else { return }
        if !isPushed { page.presentingViewController?.dismiss(animated: true) }
        else if let bar = page.navigationController, let i = bar.viewControllers.firstIndex(of: page) { bar.popToViewController(bar.viewControllers[i - 1], animated: true) }
    }

    // MARK: Sheets, covers and alerts of a part of a page

    private var controller: UIViewController? {
        var responder = next
        while let r = responder, !(r is UIViewController) { responder = r.next }
        return responder as? UIViewController
    }
    /// Whether UIKit has more on the page than these views, such as a table around them or the bar above
    private var isPartOfPage: Bool { window != nil && controller.map { $0.parent != nil || $0.viewIfLoaded !== self } ?? true }
    private var opened: OpenedPage?
    /// For the views that show only what another host's views opened
    var isOverOtherPage = false
    private func present(_ items: OutsidePresentations) {
        guard opened != nil || !items.isEmpty else { return }
        // Not while the views are being made
        DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { self?.show(items) } }
    }
    private func show(_ items: OutsidePresentations) {
        if let opened, !opened.isGone { return opened.show(items) }
        guard !items.isEmpty, var page = controller ?? window?.rootViewController else { return }
        while let above = page.presentedViewController, !above.isBeingDismissed { page = above }
        let new = OpenedPage(rootView: OutsidePresentations.view(of: nil))
        new.content.isOverOtherPage = true
        new.modalPresentationStyle = .overFullScreen
        new.overrideUserInterfaceStyle = isDark ? .dark : .light
        opened = new
        page.present(new, animated: false)
        new.view.layoutIfNeeded()  // empty first, so that what opens moves in
        new.show(items)
    }

    // MARK: What the platform provides

    private func enter(_ phase: ScenePhase) {
        guard isMade else { return }
        host.enter(phase)
        needsRender = true
    }
    private func fill(_ values: inout EnvironmentValues) {
        values.scenePhase = switch UIApplication.shared.applicationState { case .active: .active; case .background: .background; default: .inactive }
        values.colorScheme = isDark ? .dark : .light
        values.isOverOtherPage = isOverOtherPage
        // UIKit's sheets, whose backgrounds are lighter in dark mode and whose navigation bars are lower
        if surrounding == nil, environmentAround() == nil {
            values.isInSheet = traitCollection.userInterfaceLevel == .elevated
            // An iPad's columns, bubbles and cards
            values.horizontalSizeClass = traitCollection.horizontalSizeClass == .regular ? .regular : .compact
            values.verticalSizeClass = traitCollection.verticalSizeClass == .compact ? .compact : .regular
            if UIDevice.current.userInterfaceIdiom == .pad {
                let width = window?.bounds.width ?? UIScreen.main.bounds.width
                values.isWideWindow = width >= 660
                values.hasWindowButtons = (Int(UIDevice.current.systemVersion.prefix { $0 != "." }) ?? 0) >= 26 && width < UIScreen.main.bounds.width - 0.5
            }
            let names = ["XS", "S", "M", "L", "XL", "XXL", "XXXL", "AccessibilityM", "AccessibilityL", "AccessibilityXL", "AccessibilityXXL", "AccessibilityXXXL"]
            let own = traitCollection.preferredContentSizeCategory
            let category = (own == .unspecified ? UIApplication.shared.preferredContentSizeCategory : own).rawValue.dropFirst("UICTContentSizeCategory".count)
            if let i = names.firstIndex(of: String(category)) { values.dynamicTypeSize = DynamicTypeSize.allCases[i] }
            values._openLinks(in: isOnPage ? navigation : nil)
            values._useDismiss(isPresented: pageToLeave != nil) { [weak self] in self?.leave() }
        }
        // SwiftUI and UIKit imitate the same version of iOS.
        if let version = Int(UIDevice.current.systemVersion.prefix { $0 != "." }) { values.systemVersion = version }
        var settings: _AccessibilitySettings = []
        if UIAccessibility.isReduceMotionEnabled { settings.insert(.reduceMotion) }
        if UIAccessibility.isReduceTransparencyEnabled { settings.insert(.reduceTransparency) }
        if UIAccessibility.shouldDifferentiateWithoutColor { settings.insert(.differentiateWithoutColor) }
        if UIAccessibility.buttonShapesEnabled { settings.insert(.buttonShapes) }
        if UIAccessibility.isVoiceOverRunning { settings.insert(.voiceOver) }
        if UIAccessibility.isDarkerSystemColorsEnabled { settings.insert(.increaseContrast) }
        if UIAccessibility.isBoldTextEnabled { settings.insert(.boldText) }
        if values._accessibilitySettings != settings { values._accessibilitySettings = settings }
        fillLooks(&values)
    }
    /// What the app set with UINavigationBar.appearance() and the like. Called again when it sets more.
    private func fillLooks(_ values: inout EnvironmentValues) {
        seenAppearanceChanges = UIView.simAppearanceChanges
        let bar = UINavigationBar.appearance()
        func style(_ a: [NSAttributedString.Key: Any]?) -> NavigationTitleLook.Style {
            .init(font: (a?[.font] as? UIFont).map { Font($0) }, color: (a?[.foregroundColor] as? UIColor).map { SwiftUI.Color(uiColor: $0) })
        }
        var look = NavigationTitleLook()
        let over = bar.standardAppearance, edge = bar.scrollEdgeAppearance
        func first(_ a: [NSAttributedString.Key: Any]?, _ b: [NSAttributedString.Key: Any]?) -> NavigationTitleLook.Style { style(a?.isEmpty == false ? a : b) }
        look.title = first(over.titleTextAttributes, bar.titleTextAttributes)
        look.largeTitle = first((edge ?? over).largeTitleTextAttributes, bar.largeTitleTextAttributes)
        values.navigationTitleLook = look

        func color(_ c: UIColor?) -> SwiftUI.Color? { c.map { SwiftUI.Color(uiColor: $0) } }
        func barLook(_ a: UIBarAppearance, tint: UIColor?, behind: UIColor?) -> UIKitLooks.Bar {
            // Without a blur the bar shows its color, or nothing.
            let fill = a.backgroundColor ?? tint ?? behind ?? (a.backgroundEffect == nil ? .clear : nil)
            return .init(fill: color(fill), hidesLine: a.shadowColor == nil || a.shadowColor == .clear)
        }
        func atEdge(_ a: UIBarAppearance?, behind: UIColor?) -> UIKitLooks.Bar? {
            a.map { barLook($0, tint: nil, behind: behind) } ?? behind.map { .init(fill: color($0), hidesLine: true) }
        }
        func item(_ state: UITabBarItemStateAppearance, _ other: UIColor?) -> UIKitLooks.Item {
            .init(icon: color(state.iconColor ?? other), title: color(state.titleTextAttributes[.foregroundColor] as? UIColor ?? other))
        }
        var all = UIKitLooks()
        all.navigationBar = barLook(over, tint: bar.barTintColor, behind: bar.backgroundColor)
        all.navigationBarAtEdge = atEdge(edge, behind: bar.backgroundColor)
        let tabs = UITabBar.appearance(), tabLook = tabs.standardAppearance
        all.tabBar = barLook(tabLook, tint: tabs.barTintColor, behind: tabs.backgroundColor)
        all.tabBarAtEdge = atEdge(tabs.scrollEdgeAppearance, behind: tabs.backgroundColor)
        all.tab = item(tabLook.stackedLayoutAppearance.normal, tabs.unselectedItemTintColor)
        all.selectedTab = item(tabLook.stackedLayoutAppearance.selected, tabs.tintColor)
        let segments = UISegmentedControl.appearance()
        (all.segmentFill, all.segmentsFill) = (color(segments.selectedSegmentTintColor), color(segments.backgroundColor))
        all.segmentTitle = color(segments.titleTextAttributes(for: .normal)?[.foregroundColor] as? UIColor)
        all.selectedSegmentTitle = color(segments.titleTextAttributes(for: .selected)?[.foregroundColor] as? UIColor) ?? all.segmentTitle
        let dots = UIPageControl.appearance()
        (all.pageDot, all.currentPageDot) = (color(dots.pageIndicatorTintColor), color(dots.currentPageIndicatorTintColor))
        if values.uikitLooks != all { values.uikitLooks = all }
    }
    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        if isMade, previous != traitCollection { host.updateEnvironment { $0._traitChanges += 1 } }  // for keys that read traits
        readTraits()
    }
    private func readTraits() {
        let dark = traitCollection.userInterfaceStyle == .dark
        if dark != isDark { isDark = dark; needsRender = true }
        if isMade { host.updateEnvironment(fill) }
    }
    override func didMoveToWindow() { super.didMoveToWindow(); if isMade { host.isPartOfPage = isPartOfPage; host.isInWindow = window != nil }; if window != nil { readTraits(); setNeedsLayout() } }
    override func safeAreaInsetsDidChange() { super.safeAreaInsetsDidChange(); setNeedsLayout() }
    var safeAreaRegions: SafeAreaRegions = .all { didSet { needsRender = true; setNeedsLayout() } }
    override func layoutSubviews() {
        super.layoutSubviews()
        guard isMade || window != nil else { return }
        let i = safeAreaInsets
        host.isPartOfPage = isPartOfPage
        host.size = bounds.size
        host.safeAreaInsets = safeAreaRegions.contains(.container) ? EdgeInsets(top: i.top, leading: i.left, bottom: i.bottom, trailing: i.right) : EdgeInsets()
        host.outsideKeyboardHeight = !safeAreaRegions.contains(.keyboard) ? 0 : keyboardTop.map { max(convert(bounds, to: nil).maxY - $0, 0) } ?? 0
        _frame(at: now())
    }

    // MARK: Frames

    /// What the views want of the status bar and the bar for swiping home
    private(set) var statusBar = StatusBarWish()
    var onStatusBar: (() -> Void)?, onBar: ((HostedBar) -> Void)?
    private var barChanges = 0
    private var seenAppearanceChanges = 0
    /// When the animations of the last change end that isn't one of a loop, and whether a loop has changed something since
    private var end = 0.0, loops = false
    /// The size that the last frame passed on. Asking for the size works out changes too, so comparing before and after a frame isn't enough.
    private var toldSize: CGSize?
    var _isBusy: Bool { isMade && window != nil && (host.isAdvancing || host.needsUpdate && !loops || now() < end) }

    func _frame(at time: Double) {
        guard !isRendering, bounds.width > 0 || sizesContent, isMade || window != nil else { return }
        isRendering = true
        defer { isRendering = false }
        // Views often set appearances in their initializers.
        if seenAppearanceChanges != UIView.simAppearanceChanges { host.updateEnvironment(fillLooks) }
        host.advance(to: time)
        followFocus()
        guard needsRender || host.needsUpdate || animator.isAnimating else { return }
        if needsRender || host.needsUpdate {
            needsRender = false
            let tree = host.render(at: time)
            fitted = (bounds.width, probe.fitted.height)
            animator.update(tree, animation: host.animation, at: time)
            if host.isOnlyLooping { loops = true } else { (loops, end) = (false, animator.end) }
            elementsAreOld = true
            if statusBar != host.statusBar { statusBar = host.statusBar; onStatusBar?() }
            if barChanges != host.barChanges { barChanges = host.barChanges; onBar?(host.hostedBar) }
            if sizesContent, toldSize != intrinsicContentSize { toldSize = intrinsicContentSize; invalidateIntrinsicContentSize(); superview?.setNeedsLayout() }
            onIdealSize?(probe.ideal)
        }
        let tree = animator.frame(at: time)
        shown = placeEmbedded(tree)
        setNeedsDisplay()
        if !focusing.isEmpty { moveFocus() }
    }
    override func draw(_ rect: CGRect) {
        // Outside a window only an image that the app makes asks for this, so the content is made now
        if shown == nil, window == nil { _ = host; layoutSubviews() }
        guard let tree = shown, let context = UIGraphicsGetCurrentContext() else { return }
        // Under a sheet most of a page can't be seen. In a smaller view, something may show outside of it.
        let fills = window.map { $0.bounds.size == bounds.size } ?? false
        Shared.drawing(isDark: isDark).draw(fills ? tree.withoutHidden(in: bounds) : tree, in: OpaquePointer(context._simLive), keeping: glass)
    }

    // MARK: Size

    override var intrinsicContentSize: CGSize {
        // As on iOS, also without sizingOptions: apps read it to draw a SwiftUI view into an image
        settle()
        let width = bounds.width
        return width > 0 && probe.ideal.width > width ? CGSize(width: probe.ideal.width, height: probe.fitted.height) : probe.ideal
    }
    /// The width that Auto Layout found last, and the height that the content needs at a width
    private var layoutWidth: CGFloat = 0, fitted: (width: CGFloat, height: CGFloat)?
    var _layoutSize: CGSize {
        let free = intrinsicContentSize
        guard layoutWidth > 0, layoutWidth < free.width else { return layoutWidth > 0 ? probe.ideal : free }
        if fitted.map({ abs($0.width - layoutWidth) > 0.01 }) ?? true { fitted = (layoutWidth, sizeThatFits(CGSize(width: layoutWidth, height: 0)).height) }
        return CGSize(width: free.width, height: fitted!.height)
    }
    func _setLayoutWidth(_ width: Double) -> Bool {
        guard abs(width - layoutWidth) > 0.01 else { return false }
        let before = _layoutSize.height
        layoutWidth = width
        return _layoutSize.height != before
    }
    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let old = host.size, insets = host.safeAreaInsets
        host.safeAreaInsets = EdgeInsets()
        host.size = CGSize(width: size.width > 0 ? min(size.width, 100_000) : 100_000, height: 100_000)
        settle()
        let fits = probe.fitted, ideal = probe.ideal
        host.size = old; host.safeAreaInsets = insets
        settle()
        return size.width > 0 && ideal.width > size.width ? fits : ideal
    }
    private func settle() {
        ViewHost.measured = bounds.width > 0 ? nil : host
        defer { ViewHost.measured = nil }
        _ = host.accessibilityElements()
    }

    // MARK: Input

    /// The fingers on the view, and the numbers that the host knows them by.
    private var fingers: [(touch: UITouch, id: Int)] = [], lastFinger = 0
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches where !fingers.contains(where: { $0.touch === touch }) {
            lastFinger += 1
            fingers.append((touch, lastFinger))
            host.fingerBegan(lastFinger, at: touch.location(in: self), time: now())
        }
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for finger in fingers where touches.contains(finger.touch) { host.fingerMoved(finger.id, to: finger.touch.location(in: self), time: now()) }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        lift(touches) { host.fingerEnded($0.id, at: $0.touch.location(in: self), time: now()) }
        followFocus()
    }
    private func lift(_ touches: Set<UITouch>, _ end: ((touch: UITouch, id: Int)) -> Void) {
        let lifted = fingers.filter { touches.contains($0.touch) }
        fingers.removeAll { touches.contains($0.touch) }
        lifted.forEach(end)
    }
    /// The keyboard is up while a SwiftUI text field has the focus, and only then.
    private func followFocus() {
        let isEditing = host.type(""), asked = isEditing ? host.wantedKeyboard : nil, isNew = asked != keyboard
        keyboard = asked
        guard window != nil else { return }
        if isEditing != isFirstResponder { _ = isEditing ? becomeFirstResponder() : resignFirstResponder() }
        if isEditing, isNew { reloadInputViews() }
    }
    private var keyboard: WantedKeyboard?
    var _keyboardWanted: (type: UIKeyboardType, returnKey: UIReturnKeyType, isSecure: Bool, capitalization: UITextAutocapitalizationType, suggests: Bool, isDark: Bool, needsText: Bool) {
        guard let k = keyboard ?? host.wantedKeyboard else { return (.default, .default, false, .sentences, true, isDark, false) }
        let type: UIKeyboardType = switch k.kind { case .text: .default; case .email: .emailAddress; case .url: .URL; case .number: .numberPad; case .decimal: .decimalPad; case .phone: .phonePad; case .punctuation: .numbersAndPunctuation; case .twitter: .twitter; case .web: .webSearch }
        let keys: [String: UIReturnKeyType] = ["done": .done, "go": .go, "send": .send, "join": .join, "route": .route, "search": .search, "next": .next, "continue": .continue]
        let capitals: UITextAutocapitalizationType = k.capitalization == .never || k.isUnderMenu ? .none : k.capitalization == .words ? .words : k.capitalization == .characters ? .allCharacters : .sentences
        return (type, keys[k.returnKey.lowercased()] ?? .default, k.isSecure, capitals, !k.isUnderMenu, k.isDark, k.needsText)
    }
    private var keyboardTop: CGFloat?
    func keyboardMoves(_ note: Notification) {
        guard let end = (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue else { return }
        keyboardTop = note.name == UIResponder.keyboardWillHideNotification || end.isEmpty ? nil : end.minY
        // A UIKit field in this view can bring a bar of its own, and that one wins over SwiftUI's keyboard toolbar.
        var responder: UIResponder? = keyboardTop == nil ? nil : _firstResponder, hasBar = false
        while let r = responder, r !== self { if r.inputAccessoryView != nil || r.inputAccessoryViewController != nil { hasBar = true }; responder = r.next }
        if isMade { host.outsideKeyboardHasBar = hasBar }
        setNeedsLayout()
    }
    /// A tap that SwiftUI takes is none for the UIKit views around this one, such as a scroll view, unless they want to hear of it as well.
    override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
        guard let tap = recognizer as? UITapGestureRecognizer, tap.numberOfTapsRequired == 1, tap.numberOfTouchesRequired == 1, let around = tap.view, around !== self, isDescendant(of: around),
              host.takesTap(at: tap.location(in: self)) else { return super.gestureRecognizerShouldBegin(recognizer) }
        #if SIM_OBJC_RUNTIME
        return tap.delegate?.gestureRecognizer?(tap, shouldRecognizeSimultaneouslyWith: tap) == true
        #else
        return tap.delegate?.gestureRecognizer(tap, shouldRecognizeSimultaneouslyWith: tap) == true
        #endif
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { lift(touches) { host.fingerCancelled($0.id, time: now()) } }
    override var canBecomeFirstResponder: Bool { true }
    var hasText: Bool { keyboard?.needsText != true || host.focusedFieldHasText }
    var _textBeforeCaret: String { host.textBeforeCaret }
    var _wantsKeyboard: Bool { host.isEditingText }
    func insertText(_ text: String) { _ = host.type(text) }
    func _pressKey(_ name: String) -> Bool {
        guard isMade, host.pressKey(name) else { return false }
        followFocus()
        return true
    }
    func deleteBackward() { _ = host.type("\u{8}") }
    // UIKit sends Command and a letter as these.
    override func selectAll(_ sender: Any?) { _ = host.pressKey("command+a") }
    override func cut(_ sender: Any?) { _ = host.pressKey("command+x") }
    override func copy(_ sender: Any?) { _ = host.pressKey("command+c") }
    override func paste(_ sender: Any?) { _ = host.pressKey("command+v") }

    // MARK: Accessibility

    /// The views for the elements are made when someone reads the tree. That is too much work for each frame.
    private func showElements() {
        guard elementsAreOld, isMade else { return }
        elementsAreOld = false
        let tree = host.accessibilityElements().filter { !($0.identifier.map { embedded[$0] != nil } ?? false) }
        while elements.count > tree.count { elements.removeLast().removeFromSuperview() }
        while elements.count < tree.count { let e = ElementView(frame: .zero); _simUseRole(e); elements.append(e); addSubview(e) }
        for (view, element) in zip(elements, tree) { view.show(element, origin: .zero) }
    }

    // MARK: UIKit views inside

    private var placeViews: [String: PlaceView] = [:], layerViews: [LayerView] = [], above: [RenderNode] = []
    /// Puts the UIKit views where their markers are, and gives back the part of the tree that lies below all of them.
    private func placeEmbedded(_ tree: RenderNode) -> RenderNode {
        guard !embedded.isEmpty || !placeViews.isEmpty else { return tree }
        let ids = Set(embedded.keys), places = tree.places(of: ids), parts = places.isEmpty ? [tree] : tree.cut(at: ids)
        for (id, view) in placeViews where !places.contains(where: { $0.id == id }) || embedded[id] !== view.inner { view.shadowViews.forEach { $0.removeFromSuperview() }; view.removeFromSuperview(); placeViews[id] = nil }
        above = Array(parts.dropFirst())
        while layerViews.count > above.count { layerViews.removeLast().removeFromSuperview() }
        while layerViews.count < above.count { layerViews.append(LayerView(frame: .zero)); layerViews.last!.glass.others = glass.others }
        var order: [UIView] = []
        for (i, p) in places.enumerated() {
            let view = placeViews[p.id] ?? PlaceView(embedded[p.id]!)
            if placeViews[p.id] == nil { placeViews[p.id] = view; view.shows = { [weak self] in self?.needsRender = true; self?.setNeedsLayout() } }
            // `preferredColorScheme` and `environment(\.colorScheme, …)` count for the UIKit views inside too
            let scheme = environments[p.id]?.colorScheme, style: UIUserInterfaceStyle = scheme == nil || (scheme == .dark) == isDark ? .unspecified : scheme == .dark ? .dark : .light
            if view.overrideUserInterfaceStyle != style { view.overrideUserInterfaceStyle = style }
            // A UIKit page in SwiftUI's sheet lies above the others too: its bar keeps away from the sheet's top.
            let isRaised = environments[p.id]?.isInSheet == true && traitCollection.userInterfaceLevel != .elevated
            if view.isRaised != isRaised { view.isRaised = isRaised }
            view.move(to: p); order += view.shadowViews; order.append(view)
            guard i < above.count else { continue }
            let layer = layerViews[i], area = above[i].drawnArea.intersection(bounds).integral
            layer.isHidden = area.isNull || area.isEmpty
            guard !layer.isHidden else { layer.tree = nil; continue }
            layer.tree = above[i]; layer.isDark = isDark
            if layer.frame != area { layer.frame = area }
            layer.setNeedsDisplay(); order.append(layer)
        }
        let all = Set(order.map { ObjectIdentifier($0) }), now = subviews.filter { $0 is PlaceView || $0 is LayerView || all.contains(ObjectIdentifier($0)) }
        if now.count != order.count || zip(now, order).contains(where: { $0 !== $1 }) { for v in now where v is LayerView { v.removeFromSuperview() }; for v in order { addSubview(v) } }
        return parts[0]
    }
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        guard hit !== self else { return recognizerPlace(at: point) ?? self }
        // SwiftUI content above the UIKit view that was hit comes first
        let places = subviews.filter { $0 is PlaceView }
        guard let i = places.firstIndex(where: { hit.isDescendant(of: $0) }) else { return hit }
        let around = recognizerPlace(at: point)
        if i < above.count, above[i...].contains(where: { $0.hitTest(point) != nil }) { return around ?? self }
        _simTouchesAbove(places[i], around)
        return hit
    }
}

/// Stands for a SwiftUI element in UIKit's accessibility tree. It draws nothing and takes no touches.
@MainActor final class ElementView: UIView, _SIMAccessibilityRole {
    private(set) var _role = "genericElement", _activation: CGPoint?, _testDetails: String?
    private var parts: [ElementView] = []
    override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false; isOpaque = false }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    func show(_ e: AccessibilityElement, origin: CGPoint) {
        _role = e.role
        isAccessibilityElement = e.children.isEmpty
        accessibilityLabel = e.label; accessibilityIdentifier = e.identifier; accessibilityValue = e.value
        accessibilityTraits = e.enabled == false ? .notEnabled : []
        _testDetails = e.covered == true ? "{\"covered\":true}" : e.details.flatMap { try? JSONEncoder().encode($0) }.map { String(decoding: $0, as: UTF8.self) }
        _activation = e.activationPoint.map { CGPoint(x: $0.x - e.frame[0], y: $0.y - e.frame[1]) }
        let new = CGRect(x: e.frame[0] - origin.x, y: e.frame[1] - origin.y, width: e.frame[2], height: e.frame[3])
        if frame != new { frame = new }
        while parts.count > e.children.count { parts.removeLast().removeFromSuperview() }
        while parts.count < e.children.count { let p = ElementView(frame: .zero); parts.append(p); addSubview(p) }
        for (view, child) in zip(parts, e.children) { view.show(child, origin: CGPoint(x: e.frame[0], y: e.frame[1])) }
    }
}

@_silgen_name("SIMAddLinkTaker") private func addLinkTaker(_ taker: @convention(c) (UnsafePointer<CChar>, Bool) -> Bool)
/// Links from outside go to `onOpenURL`, and those that a view opens leave through UIKit, which knows the app's own.
@MainActor private let takesLinks: Void = {
    addLinkTaker { text, _ in
        guard let url = URL(string: String(cString: text)) else { return false }
        return MainActor.assumeIsolated { ViewHost.open(url) }
    }
    OpenURLAction.system = { url in
        MainActor.assumeIsolated {
            let opens = UIApplication.shared.canOpenURL(url)
            if opens { UIApplication.shared.open(url) }
            return opens
        }
    }
}()

/// Lies over the whole window while something is open that came from a part of the page below.
private final class OpenedPage: UIHostingController<AnyView> {
    private var items: OutsidePresentations?
    private(set) var isGone = false
    private var isClosing: Bool { items?.isEmpty ?? true }
    override func loadView() { super.loadView(); view.backgroundColor = .clear }
    func show(_ new: OutsidePresentations) {
        items = new
        rootView = OutsidePresentations.view(of: new)
        if isClosing { leaveWhenStill() }
    }
    /// Goes once the sheet has moved out, unless something else opens until then.
    private func leaveWhenStill() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.isClosing, !self.isGone else { return }
                if self.content._isBusy { return self.leaveWhenStill() }
                self.isGone = true
                self.presentingViewController?.dismiss(animated: false)
            }
        }
    }
    /// UIKit code of the app can take it away too.
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        guard !isGone, presentingViewController == nil || isBeingDismissed else { return }
        isGone = true
        items?.dismiss()
    }
}
