import UIKit
// Overrides only the two designated ones, and so inherits all others
class OwnBarItem: UIBarButtonItem {
    var set = 0
    override init() { super.init(); set += 1 }
    required init?(coder: NSCoder) { super.init(coder: coder); set += 1 }
}
final class OldLinks: NSObject, UITextViewDelegate {
    func textView(_ textView: UITextView, shouldInteractWith URL: URL, in characterRange: NSRange) -> Bool { false }
    func textView(_ textView: UITextView, shouldInteractWith textAttachment: NSTextAttachment, in characterRange: NSRange) -> Bool { false }
}
// Members of common classes, as apps override and call them.
struct ThemeTrait: UITraitDefinition { static let defaultValue = "plain" }
class ManyDelegate: NSObject, UITableViewDelegate, UICollectionViewDelegate {
  func tableView(_ tableView: UITableView, shouldBeginMultipleSelectionInteractionAt indexPath: IndexPath) -> Bool { true }
  func tableView(_ tableView: UITableView, didBeginMultipleSelectionInteractionAt indexPath: IndexPath) {}
  func tableViewDidEndMultipleSelectionInteraction(_ tableView: UITableView) {}
  func collectionView(_ collectionView: UICollectionView, shouldBeginMultipleSelectionInteractionAt indexPath: IndexPath) -> Bool { true }
}
class Knob: UIControl {
  override func menuAttachmentPoint(for configuration: UIContextMenuConfiguration) -> CGPoint { CGPoint(x: 3, y: 0) }
  override func contextMenuInteraction(_ interaction: UIContextMenuInteraction, previewForHighlightingMenuWithConfiguration configuration: UIContextMenuConfiguration) -> UITargetedPreview? { nil }
}
class AdaptDelegate: NSObject, UIAdaptivePresentationControllerDelegate {
  func presentationController(_ presentationController: UIPresentationController, prepare adaptivePresentationController: UIPresentationController) {}
  func presentationController(_ presentationController: UIPresentationController, willPresentWithAdaptiveStyle style: UIModalPresentationStyle, transitionCoordinator: (any UIViewControllerTransitionCoordinator)?) {}
}
final class TabsDelegate: NSObject, UITabBarControllerDelegate {
    var asked = 0
    func tabBarController(_ tabBarController: UITabBarController, animationControllerForTransitionFrom fromVC: UIViewController, to toVC: UIViewController) -> (any UIViewControllerAnimatedTransitioning)? { asked += 1; return nil }
    func tabBarController(_ tabBarController: UITabBarController, interactionControllerFor animationController: any UIViewControllerAnimatedTransitioning) -> (any UIViewControllerInteractiveTransitioning)? { nil }
}
final class RangesDelegate: NSObject, UITextFieldDelegate {
    var asked: [NSRange] = []
    func textField(_ textField: UITextField, shouldChangeCharactersInRanges ranges: [NSValue], replacementString string: String) -> Bool { asked += ranges.map { $0.rangeValue }; return true }
}
final class Turning: UICollectionViewFlowLayout {
  var log: [String] = []
  override func prepareForTransition(to newLayout: UICollectionViewLayout) { super.prepareForTransition(to: newLayout); log.append("to") }
  override func prepareForTransition(from oldLayout: UICollectionViewLayout) { super.prepareForTransition(from: oldLayout); log.append("from") }
  override func finalizeLayoutTransition() { super.finalizeLayoutTransition(); log.append("end") }
  override func prepare(forAnimatedBoundsChange oldBounds: CGRect) { super.prepare(forAnimatedBoundsChange: oldBounds) }
  override func finalizeAnimatedBoundsChange() { super.finalizeAnimatedBoundsChange() }
  override func initialLayoutAttributesForAppearingDecorationElement(ofKind kind: String, at path: IndexPath) -> UICollectionViewLayoutAttributes? { super.initialLayoutAttributesForAppearingDecorationElement(ofKind: kind, at: path) }
  override func finalLayoutAttributesForDisappearingDecorationElement(ofKind kind: String, at path: IndexPath) -> UICollectionViewLayoutAttributes? { nil }
  override func indexPathsToDeleteForDecorationView(ofKind kind: String) -> [IndexPath] { super.indexPathsToDeleteForDecorationView(ofKind: kind) }
  override func indexPathsToInsertForSupplementaryView(ofKind kind: String) -> [IndexPath] { super.indexPathsToInsertForSupplementaryView(ofKind: kind) }
  override var developmentLayoutDirection: UIUserInterfaceLayoutDirection { .leftToRight }
  override func invalidationContext(forInteractivelyMovingItems targets: [IndexPath], withTargetPosition position: CGPoint, previousIndexPaths: [IndexPath], previousPosition: CGPoint) -> UICollectionViewLayoutInvalidationContext {
    super.invalidationContext(forInteractivelyMovingItems: targets, withTargetPosition: position, previousIndexPaths: previousIndexPaths, previousPosition: previousPosition)
  }
  override func invalidationContextForEndingInteractiveMovementOfItems(toFinalIndexPaths paths: [IndexPath], previousIndexPaths: [IndexPath], movementCancelled: Bool) -> UICollectionViewLayoutInvalidationContext {
    super.invalidationContextForEndingInteractiveMovementOfItems(toFinalIndexPaths: paths, previousIndexPaths: previousIndexPaths, movementCancelled: movementCancelled)
  }
}
final class Tile: UICollectionViewCell {
  override func willTransition(from oldLayout: UICollectionViewLayout, to newLayout: UICollectionViewLayout) { super.willTransition(from: oldLayout, to: newLayout) }
  override func didTransition(from oldLayout: UICollectionViewLayout, to newLayout: UICollectionViewLayout) {}
}
final class Row: UITableViewCell {
  var log: [UInt] = []
  override func willTransition(to state: UITableViewCell.StateMask) { super.willTransition(to: state); log.append(state.rawValue) }
  override func didTransition(to state: UITableViewCell.StateMask) { super.didTransition(to: state) }
  override func dragStateDidChange(_ dragState: UITableViewCell.DragState) {}
}
final class Card: UIView {
  var set = 0
  let title = UILabel()
  override class var requiresConstraintBasedLayout: Bool { true }
  override func updateProperties() { super.updateProperties(); set += 1 }
  override var forFirstBaselineLayout: UIView { title }
  override var forLastBaselineLayout: UIView { title }
  override func alignmentRect(forFrame frame: CGRect) -> CGRect { super.alignmentRect(forFrame: frame).insetBy(dx: 1, dy: 1) }
}
final class Page: UIViewController {
  override func updateProperties() { super.updateProperties() }
  override var prefersPointerLocked: Bool { true }
  override var childViewControllerForPointerLock: UIViewController? { nil }
  override var prefersInterfaceOrientationLocked: Bool { true }
  override func size(forChildContentContainer container: any UIContentContainer, withParentContainerSize parentSize: CGSize) -> CGSize { super.size(forChildContentContainer: container, withParentContainerSize: parentSize) }
  override func toggleBoldface(_ sender: Any?) {}
  override func increaseSize(_ sender: Any?) {}
}
final class Panel: UIWindow { override var canBecomeKey: Bool { false } }

final class Scenes: UIResponder, UIWindowSceneDelegate {
  var window: UIWindow?
  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {}
  func scene(_ scene: UIScene, willContinueUserActivityWithType userActivityType: String) {}
  func scene(_ scene: UIScene, didFailToContinueUserActivityWithType userActivityType: String, error: any Error) {}
  func scene(_ scene: UIScene, didUpdate userActivity: NSUserActivity) {}
  func scene(_ scene: UIScene, restoreInteractionStateWith stateRestorationActivity: NSUserActivity) {}
  func stateRestorationActivity(for scene: UIScene) -> NSUserActivity? { nil }
  func windowScene(_ windowScene: UIWindowScene, performActionFor shortcutItem: UIApplicationShortcutItem, completionHandler: @escaping (Bool) -> Void) { completionHandler(true) }
  func windowScene(_ windowScene: UIWindowScene, didUpdateEffectiveGeometry previousEffectiveGeometry: UIWindowScene.Geometry) {}
}
@objc protocol Routing { func routeHome(_ x: AnyObject) }
final class Router: NSObject, Routing { var got: String?; @objc func routeHome(_ x: AnyObject) { got = x as? String ?? "?" } }
final class Ticks: NSObject { @objc func tick(_ link: CADisplayLink) {} }
@main struct Main {
  @MainActor static func main() {
    var failed = 0
    func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED: \(what)") } }
    let router = Router(), known: (NSObjectProtocol & Routing)? = router
    if let known, known.responds(to: Selector(("routeHome:"))) { known.perform(Selector(("routeHome:")), with: "x") }
    check(router.got == "x", "perform on an object known by a protocol")
    let a = Turning(), b = Turning()
    a.sectionInsetReference = .fromSafeArea
    let grid = UICollectionView(frame: CGRect(x: 0, y: 0, width: 300, height: 300), collectionViewLayout: a)
    grid.setCollectionViewLayout(b, animated: false)
    check(a.log == ["to", "end"] && b.log == ["from", "end"], "layouts told \(a.log) \(b.log)")
    let row = Row(style: .default, reuseIdentifier: nil)
    row.setEditing(true, animated: false); check(row.log == [1] && !row.showingDeleteConfirmation, "cell state")
    row.multipleSelectionBackgroundView = UIView(); row.focusStyle = .custom
    let card = Card(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
    card.setNeedsUpdateProperties(); card.updatePropertiesIfNeeded(); check(card.set == 1, "properties")
    check(card.alignmentRect(forFrame: card.frame).width == 8 && card.frame(forAlignmentRect: card.frame) == card.frame, "alignment")
    let object: NSObject = card
    object.accessibilityLabel = "Card"; check(card.accessibilityLabel == "Card", "a view held as an object")
    card.accessibilityIdentifier = "card"; check((object as? any UIAccessibilityIdentification)?.accessibilityIdentifier == "card", "and read as one")
    let page = Page(); page.view.addSubview(card)
    page.setContentScrollView(grid, for: .top); check(page.contentScrollView(for: .top) === grid && page.contentScrollView(for: .bottom) == nil, "content scroll view")
    page.setContentScrollView(nil); check(page.contentScrollView(for: .top) == nil, "no content scroll view")
    let pointed = UIButton(); pointed.pointerStyleProvider = { b, _, _ in UIPointerStyle(effect: .lift(UITargetedPreview(view: b))) }
    check(pointed.pointerStyleProvider != nil, "a button's pointer")
    let part = UIPointerRegion(rect: .zero, identifier: 3); check(part.identifier == AnyHashable(3) && UIPointerRegion(rect: .zero).identifier == nil, "a part's number")
    let wide = UITraitCollection { traits in traits.horizontalSizeClass = .regular }; check(wide.horizontalSizeClass == .regular, "traits from a closure")
    page.addKeyCommand(UIKeyCommand(input: "k", modifierFlags: .command, action: #selector(Page.toggleBoldface(_:)))); check(page.keyCommands?.count == 1, "key commands")
    check(page.activePresentationController == nil, "presentation")
    let x = UIView(), y = UIView(); page.view.addSubview(x); page.view.addSubview(y)
    let gap: NSLayoutDimension = x.trailingAnchor.anchorWithOffset(to: y.leadingAnchor)
    gap.constraint(equalToConstant: 12).isActive = true
    let board = UIPasteboard.withUniqueName()
    board.urls = [URL(string: "https://example.com/1")!, URL(string: "https://example.com/2")!]
    board.addItems([["public.utf8-plain-text": "three"]])
    check(board.urls?.count == 2 && board.numberOfItems == 3 && board.images == nil, "pasteboard")
    check(board.itemSet(withPasteboardTypes: ["public.url"]) == IndexSet([0, 1]), "items of a type")
    check(board.types(forItemSet: IndexSet(integer: 2))?.first == ["public.utf8-plain-text"], "types of items")
    check(board.data(forPasteboardType: "public.url", inItemSet: nil)?.count == 2, "data of items")
    UIPasteboard.remove(withName: board.name)
    let action = UIAction(title: "On", subtitle: "Below", image: nil, discoverabilityTitle: "Turns it on", state: .on) { _ in }
    check(action.subtitle == "Below" && action.discoverabilityTitle == "Turns it on", "actions")
    let menu = UIMenu(preferredElementSize: .medium, children: [action]); menu.preferredElementSize = .small
    let preferences = UIMenuDisplayPreferences(); preferences.maximumNumberOfTitleLines = 3; menu.displayPreferences = preferences
    check(menu.preferredElementSize == .small && menu.displayPreferences?.maximumNumberOfTitleLines == 3, "menus")
    let item = UIBarButtonItem(title: "A", style: .plain, target: nil, action: nil)
    item.setTitlePositionAdjustment(UIOffset(horizontal: 2, vertical: 3), for: .default); check(item.titlePositionAdjustment(for: .default).vertical == 3, "bar buttons")
    item.setBackgroundImage(UIImage(), for: .normal, barMetrics: .default); item.setBackButtonTitlePositionAdjustment(.zero, for: .default)
    check(item.creatingFixedGroup().barButtonItems.count == 1 && item.creatingOptionalGroup(customizationIdentifier: "o", isInDefaultCustomization: true).barButtonItems.first === item, "groups")
    let stepper = UIStepper(); stepper.setIncrementImage(UIImage(), for: .normal); stepper.setDecrementImage(nil, for: .normal)
    let bar = UIProgressView(progressViewStyle: .default); bar.progressImage = UIImage(); bar.trackImage = nil
    let button = UIButton(type: .custom); button.setTitleShadowColor(.red, for: .normal); check(button.currentTitleShadowColor == .red, "title shadow")
    let line: NSUnderlineStyle = [.single, .patternDashDot, .byWord]; check(line.contains(.byWord), "underlines")
    let app: ((UIApplication) -> Void) = { $0.beginReceivingRemoteControlEvents(); $0.setMinimumBackgroundFetchInterval(UIApplication.backgroundFetchIntervalMinimum) }; _ = app
    let touch: ((UITouch) -> UITouch.Properties) = { $0.estimatedPropertiesExpectingUpdates }; _ = touch
    let field = UITextField(); field.background = UIImage(); field.disabledBackground = nil; field.clearsOnInsertion = true
    let stack = UIStackView(arrangedSubviews: [x]); stack.setCustomSpacing(UIStackView.spacingUseSystem, after: x); stack.isBaselineRelativeArrangement = true
    check(stack.customSpacing(after: x) == UIStackView.spacingUseSystem && stack.customSpacing(after: y) == UIStackView.spacingUseDefault, "stack spacing")
    check(x.constraintsAffectingLayout(for: .horizontal).count >= 0 && UIFont.smallSystemFontSize == 12, "constraints and sizes")
    let segments = UISegmentedControl(items: ["A"]); segments.setContentOffset(CGSize(width: 1, height: 2), forSegmentAt: 0); check(segments.contentOffsetForSegment(at: 0).height == 2, "segments")
    let tab = UITabBarItem(title: "T", image: nil, tag: 0); tab.setBadgeTextAttributes([.foregroundColor: UIColor.red], for: .normal); check(tab.badgeTextAttributes(for: .normal)?.count == 1, "badges")
    let search = UISearchBar(); search.setScopeBarButtonTitleTextAttributes([.foregroundColor: UIColor.red], for: .normal); search.setSearchFieldBackgroundImage(UIImage(), for: .normal)
    search.setPositionAdjustment(UIOffset(horizontal: 1, vertical: 0), for: .search); check(search.positionAdjustment(for: .search).horizontal == 1, "search bars")
    check(button.effectiveContentHorizontalAlignment == .center, "alignment of content")
    check(!Panel(frame: .zero).canBecomeKey, "windows")
    check(Scenes().stateRestorationActivity(for: UIScene()) == nil, "scene delegates")
    let long = UILongPressGestureRecognizer(); long.numberOfTapsRequired = 1; long.numberOfTouchesRequired = 2; check(long.modifierFlags.isEmpty, "gestures")
    x.anchorPoint = CGPoint(x: 0, y: 1); check(x.layer.anchorPoint.y == 1, "anchor points")
    let label = UILabel(); label.lineBreakStrategy = .hangulWordPriority; label.allowsDefaultTighteningForTruncation = true; check(label.lineBreakStrategy == .hangulWordPriority, "labels")
    page.viewRespectsSystemMinimumLayoutMargins = false; check(page.systemMinimumLayoutMargins.leading == 16 && page.tab == nil, "page margins")
    check(page.targetViewController(forAction: #selector(UIViewController.show(_:sender:)), sender: nil) !== x, "targets")
    var header = UIListContentConfiguration.prominentInsetGroupedHeader(); header.alpha = 0.5; check(header.alpha == 0.5, "headers")
    _ = [UIListContentConfiguration.header(), .footer(), .plainFooter(), .extraProminentInsetGroupedHeader()]
    _ = [UIWindow.didBecomeVisibleNotification, UIWindow.didBecomeHiddenNotification, UIWindow.didBecomeKeyNotification, UIWindow.didResignKeyNotification]
    let bars = UINavigationItem(title: "T"); bars.subtitle = "S"; bars.largeTitle = "L"; bars.largeSubtitle = "LS"; bars.subtitleView = nil; bars.largeSubtitleView = UIView()
    bars.attributedSubtitle = AttributedString("Styled"); bars.attributedTitle = nil; check(bars.attributedSubtitle.map { String($0.characters) } == "Styled" && bars.largeAttributedSubtitle == nil, "subtitles")
    let looks = UINavigationBarAppearance(); looks.subtitleTextAttributes = [.foregroundColor: UIColor.red]; check(looks.subtitleTextAttributes.count == 1 && looks.largeSubtitleTextAttributes.isEmpty, "looks of subtitles")
    let key = UIKeyCommand(title: "Bold", image: nil, action: #selector(UIResponderStandardEditActions.copy(_:)), input: "b", modifierFlags: .command, propertyList: nil,
                           alternates: [UICommandAlternate(title: "Italic", action: #selector(UIResponderStandardEditActions.cut(_:)), modifierFlags: .alternate)], state: .on)
    check(key.alternates.first?.title == "Italic" && key.state == .on && UICommand(title: "C", action: #selector(UIResponderStandardEditActions.copy(_:))).alternates.isEmpty, "commands")
    check(UIBarButtonItem(title: "T", image: UIImage(), target: nil, action: nil).menu == nil, "a bar button without a menu")
    let both = UIBarButtonItem(title: "T", image: UIImage(), target: nil, action: nil, menu: menu); both.identifier = "i"; both.hidesSharedBackground = true; both.sharesBackground = false
    check(both.image != nil && both.menu != nil && !both.sharesBackground, "more bar buttons")
    let kind: UITabBarItem.SystemItem = .search; let system = UITabBarItem(tabBarSystemItem: kind, tag: 1); system.titlePositionAdjustment = UIOffset(horizontal: 0, vertical: 2)
    let tabs = UITabBar(); tabs.itemPositioning = .centered; tabs.barStyle = .black; tabs.selectionIndicatorImage = UIImage(); check(tabs.itemPositioning == .centered, "tab bars")
    check(button.subtitleLabel == nil && !button.isHeld && button.preferredSymbolConfigurationForImage(in: .normal) == nil, "buttons")
    let open: (UIScene) -> Void = { $0.open(URL(string: "https://example.com")!, options: nil, completionHandler: nil); _ = UIScene.OpenExternalURLOptions().universalLinksOnly }; _ = open
    let tokens = UISearchTextField(); tokens.insertToken(UISearchToken(icon: nil, text: "K"), at: 0); check(tokens.tokens(in: tokens.textualRange).count == 1, "tokens")
    check(UITableView().contextMenuInteraction == nil, "menus of lists")
    let dark = UITraitCollection(UITraitUserInterfaceStyle.self, value: .dark), light = dark.replacing(UITraitUserInterfaceStyle.self, value: .light)
    check(dark.userInterfaceStyle == .dark && light.userInterfaceStyle == .light && light.changedTraits(from: dark).contains { $0 == UITraitUserInterfaceStyle.self } && dark.changedTraits(from: dark).isEmpty, "changed traits")
    let proxy: (any UITextDocumentProxy) -> Void = { $0.setMarkedText("a", selectedRange: NSRange(location: 1, length: 0)); $0.unmarkText(); _ = ($0.documentInputMode, $0.documentIdentifier) }; _ = proxy
    let editor = UITextView(); editor.text = "abc"
    let state = editor.interactionState; editor.interactionState = state; editor.selectedRanges = [NSRange(location: 0, length: 0)]; check(editor.selectedRanges.count == 1, "states of text")
    check(editor.shouldChangeText(in: editor.selectedTextRange!, replacementText: "a") && editor.attributedText(in: editor.selectedTextRange!).length == 0, "text by range")
    UIResponder().validate(UICommand(title: "C", action: #selector(UIResponderStandardEditActions.copy(_:))))
    let themed = UITraitCollection { $0[ThemeTrait.self] = "bold" }, watched = UIView(); var heard: [String] = []
    check(themed[ThemeTrait.self] == "bold" && UITraitCollection()[ThemeTrait.self] == "plain" && themed.changedTraits(from: UITraitCollection()).contains { $0 == ThemeTrait.self }, "a trait of the app's own")
    watched.registerForTraitChanges([ThemeTrait.self]) { (v: UIView, old: UITraitCollection) in heard.append(old[ThemeTrait.self] + v.traitCollection[ThemeTrait.self]) }
    watched.traitOverrides[ThemeTrait.self] = "loud"; check(watched.traitCollection[ThemeTrait.self] == "loud", "its value in a view: \(heard)")
    let tabsDelegate = TabsDelegate(); check(tabsDelegate.responds(to: Selector(("tabBarController:animationControllerForTransitionFromViewController:toViewController:"))), "tab transitions")
    let ranges = RangesDelegate(), typed = UITextField(); typed.delegate = ranges
    typed.text = "abc"; _ = typed.shouldChangeText(in: typed.textRange(from: typed.beginningOfDocument, to: typed.endOfDocument)!, replacementText: "x")
    check(ranges.asked.isEmpty || ranges.asked == [NSRange(location: 0, length: 3)], "ranges for delegates")
    let adapt = AdaptDelegate(); check(adapt.responds(to: Selector(("presentationController:prepareAdaptivePresentationController:"))) && adapt.responds(to: Selector(("presentationController:willPresentWithAdaptiveStyle:transitionCoordinator:"))), "adapted presentations")
    let storage = NSTextStorage(string: "a"); storage.ensureAttributesAreFixed(in: NSRange(location: 0, length: 1)); storage.invalidateAttributes(in: NSRange(location: 0, length: 1))
    check(!storage.fixesAttributesLazily && NSTextStorage.willProcessEditingNotification != NSTextStorage.didProcessEditingNotification, "notes of text storage")
    let named = UIAccessibilityCustomAction(attributedName: NSAttributedString(string: "Edit"), image: nil) { _ in true }; named.category = UIAccessibilityCustomAction.editCategory
    let rotor = UIAccessibilityCustomRotor(attributedName: NSAttributedString(string: "Links")) { _ in nil }
    check(named.name == "Edit" && named.category != nil && rotor.name == "Links" && rotor.attributedName.string == "Links", "named accessibility")
    let many = ManyDelegate(); for name in ["tableView:shouldBeginMultipleSelectionInteractionAtIndexPath:", "tableView:didBeginMultipleSelectionInteractionAtIndexPath:", "tableViewDidEndMultipleSelectionInteraction:", "collectionView:shouldBeginMultipleSelectionInteractionAtIndexPath:"] { check(many.responds(to: Selector((name))), name) }
    let knob = Knob(); knob.isContextMenuInteractionEnabled = true; check(knob.menuAttachmentPoint(for: UIContextMenuConfiguration(identifier: nil, previewProvider: nil, actionProvider: nil)).x == 3 && UIControl.Event.menuActionTriggered.rawValue == 1 << 14, "menus of controls")
    let parts = UISegmentedControl(items: ["A", "B"]); parts.setContentPositionAdjustment(UIOffset(horizontal: 2, vertical: 0), forSegmentType: .left, barMetrics: .default); check(parts.contentPositionAdjustment(forSegmentType: .left, barMetrics: .default).horizontal == 2, "segments")
    check(UISwitch().style == .sliding && UINavigationItem(title: "").searchBarPlacement == .stacked, "styles"); let placed = UINavigationItem(title: ""); placed.preferredSearchBarPlacement = .inline; placed.titleAlignment = .leading
    let tabLook = UITabBarAppearance(); tabLook.stackedItemPositioning = .centered; tabLook.stackedItemSpacing = 4; check(tabLook.stackedItemSpacing == 4, "tab bar looks")
    let iconItem = OwnBarItem(image: nil, style: .plain, target: nil, action: nil), namedItem = OwnBarItem(title: "T", style: .done, target: nil, action: nil), doneItem = OwnBarItem(barButtonSystemItem: .add, target: nil, action: nil)
    check(iconItem.set == 1 && namedItem.set == 1 && namedItem.title == "T" && namedItem.style == .done && doneItem.set == 1 && doneItem.image != nil, "initializers that a bar item inherits: \(iconItem.set) \(namedItem.set) \(doneItem.set)")
    namedItem.setBackButtonBackgroundVerticalPositionAdjustment(3, for: .default)
    check(namedItem.backButtonBackgroundVerticalPositionAdjustment(for: .default) == 3 && UIApplication.statusBarOrientationUserInfoKey != UIApplication.statusBarFrameUserInfoKey, "old names")
    check(OldLinks().responds(to: Selector(("textView:shouldInteractWithURL:inRange:"))) && OldLinks().responds(to: Selector(("textView:shouldInteractWithTextAttachment:inRange:"))), "links and pictures as before iOS 10")
    let days = UICalendarView(); days.fontDesign = .rounded; days.setVisibleDateComponents(DateComponents(year: 2030, month: 4), animated: false)
    check(days.fontDesign == .rounded && days.visibleDateComponents.month == 4, "calendars")
    let written = UITextView(); written.text = "one two"
    check(UITextDirection.layout(.left).rawValue == UITextLayoutDirection.left.rawValue && written.tokenizer.isPosition(written.beginningOfDocument, atBoundary: .word, inDirection: .storage(.backward)), "directions of text")
    check(UIMenu(options: .displayInline, preferredElementSize: .small, children: []).preferredElementSize == .small && UIMenu(children: []).preferredElementSize == .automatic, "sizes of menu elements")
    let scroller = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 80)); scroller.contentInset.top = 10
    check(scroller.visibleSize == CGSize(width: 100, height: 80) && NSParagraphStyle.defaultWritingDirection(forLanguage: "ar") == .rightToLeft && NSParagraphStyle.defaultWritingDirection(forLanguage: nil) == .leftToRight, "visible size and direction")
    let asked = UIPasteboard.withUniqueName()
    for (text, isAddress, isNumber) in [("https://example.com/a?b=1", true, false), ("example.com/a", true, false), ("42.5", false, true), ("me@example.com", false, false), ("Two words.", false, false)] {
        asked.string = text
        asked.detectPatterns(for: [\.probableWebURL, \.number, \.probableWebSearch]) { found in
            let found = (try? found.get()) ?? []; check(found.contains(\.probableWebURL) == isAddress && found.contains(\.number) == isNumber && found.contains(\.probableWebSearch) != isAddress, "kind of \(text)")
        }
    }
    UIPasteboard.remove(withName: asked.name)
    let ticks = Ticks(), ticking = UIScreen.main.displayLink(withTarget: ticks, selector: #selector(Ticks.tick(_:)))
    check(UIScreen.screens == [UIScreen.main] && UIScreen.main.mirrored == nil && ticking?.isPaused == false && UIScreen.didConnectNotification != UIScreen.didDisconnectNotification, "the only screen")
    let marked = UITab(title: "T", image: nil, identifier: "t"); marked.accessibilityIdentifier = "first"; check(marked.accessibilityIdentifier == "first", "a tab's identifier for tests")
    let behind = UISheetPresentationController(presentedViewController: UIViewController(), presenting: nil); behind.backgroundEffect = UIColorEffect(color: .systemBackground)
    check(behind.backgroundEffect == UIColorEffect(color: .systemBackground) && behind.backgroundEffect != UIColorEffect(color: .red), "a colour behind a sheet")
    print(failed == 0 ? "member names: passed" : "member names: \(failed) failed"); exit(failed == 0 ? 0 : 1)
  }
}
