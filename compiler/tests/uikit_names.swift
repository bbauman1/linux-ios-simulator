// Names that large apps use, tried against the UIKit of build-uikit.sh. Run by apps.sh.
import UIKit
var bad = 0
func check(_ ok: Bool, _ what: String) { if !ok { bad += 1; print("FAIL", what) } }
class Pad: UIView, UIInputViewAudioFeedback {
  var enableInputClicksWhenVisible: Bool { true }
  override init(frame: CGRect) { super.init(frame: frame) }
  required init?(coder: NSCoder) { super.init(coder: coder) }
}
class Accepts: UIView {
  var got = 0
  override var pasteConfiguration: UIPasteConfiguration? { get { UIPasteConfiguration(acceptableTypeIdentifiers: ["public.text"]) } set {} }
}
class Scene: NSObject, UIWindowSceneDelegate {
  func preferredWindowingControlStyle(for scene: UIWindowScene) -> UIWindowScene.WindowingControlStyle { .minimal }
}
class Drops: NSObject, UIDropInteractionDelegate {
  func dropInteraction(_ i: UIDropInteraction, canHandle s: UIDropSession) -> Bool { s.hasItemsConforming(toTypeIdentifiers: ["public.image"]) && s.canLoadObjects(ofClass: UIImage.self) }
  func dropInteraction(_ i: UIDropInteraction, performDrop s: UIDropSession) { _ = s.loadObjects(ofClass: UIImage.self) { images in print(images.count) } }
}
// Cells that follow their state
extension UIConfigurationStateCustomKey { static let starred = UIConfigurationStateCustomKey("starred") }
final class StateCell: UITableViewCell {
  var seen: [Bool] = []
  override var configurationState: UICellConfigurationState { var s = super.configurationState; s[.starred] = "yes"; return s }
  override func updateConfiguration(using state: UICellConfigurationState) {
    super.updateConfiguration(using: state)
    seen.append(state.isSelected && state[.starred] == AnyHashable("yes"))
    var c = defaultContentConfiguration(); c.text = state.isSelected ? "on" : "off"; contentConfiguration = c
    var b = UIBackgroundConfiguration.listPlainCell().updated(for: state); b.cornerRadius = 8; backgroundConfiguration = b
  }
}
struct Following: UIContentConfiguration {
  var on = false
  func makeContentView() -> any UIView & UIContentView { FollowingView(self) }
  func updated(for state: any UIConfigurationState) -> Following { Following(on: (state as? UICellConfigurationState)?.isSelected ?? false) }
}
final class FollowingView: UIView, UIContentView {
  var configuration: any UIContentConfiguration
  init(_ c: Following) { configuration = c; super.init(frame: .zero) }
  required init?(coder: NSCoder) { nil }
}
final class LineWide: NSTextAttachment {
  var seen: CGFloat = 0
  override func attachmentBounds(for textContainer: NSTextContainer?, proposedLineFragment lineFrag: CGRect, glyphPosition position: CGPoint, characterIndex charIndex: Int) -> CGRect {
    seen = lineFrag.width; return CGRect(x: 0, y: 0, width: lineFrag.width - 10, height: 20)
  }
}
final class Finder: NSObject, UISearchTextFieldDelegate, UITableViewDelegate {
  func searchTextField(_ searchTextField: UISearchTextField, didSelect suggestion: any UISearchSuggestion) {}
  func tableView(_ tableView: UITableView, didUpdateFocusIn context: UITableViewFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) { _ = context.nextFocusedIndexPath }
}
@MainActor func paint(_ r: UIGraphicsRenderer) -> CGFloat { r.format.bounds.width }
final class Box { var n = 0 }
let item = UIDragItem(itemProvider: NSItemProvider(object: "hi" as NSString))
check(item.itemProvider.canLoadObject(ofClass: NSString.self), "provider")
let m = UndoManager(), box = Box()
m.registerUndo(withTarget: box) { $0.n = 5 }
m.undo(); check(box.n == 5, "undo")
let own = NSMutableArray(object: 1); m.registerUndo(withTarget: own) { $0.removeAllObjects() }; m.undo(); check(own.count == 0, "undo of an object")

let f = UITextField(frame: .zero)
check(f.typingAttributes == nil, "typing")
f.supportsAdaptiveImageGlyph = false
f.setAttributedMarkedText(NSAttributedString(string: "x"), selectedRange: NSRange(location: 1, length: 0))
check(f.markedTextRange != nil, "marked"); _ = f.selectionAffinity
check(f.textStyling(at: f.beginningOfDocument, in: .forward) != nil, "styling")
let s = NSMutableAttributedString(string: "a\u{FFFC}"); s.fixAttributes(in: NSRange(location: 0, length: 2))
let menu = UIMenu(title: "t", subtitle: "s", image: nil, identifier: nil, options: [], children: [])
check(menu.subtitle == "s", "menu")
let g = UITapGestureRecognizer(); g.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
let v = Pad(frame: .zero); v.accessibilityTraits = [.toggleButton, .button]; v.accessibilityExpandedStatus = .expanded
check(v.accessibilityTraits.contains(.toggleButton), "trait")
let n = UILocalNotification(); n.alertBody = "b"; n.fireDate = Date(); n.soundName = UILocalNotificationDefaultSoundName
let slider = UISlider(); let c: UISlider.TrackConfiguration? = slider.trackConfiguration; check(c == nil, "track")
let glyph = NSAdaptiveImageGlyph(imageContent: Data([1, 2])); check(glyph.contentIdentifier.count > 4, "glyph")
let attrs: [NSAttributedString.Key: Any] = [.adaptiveImageGlyph: glyph]; check(attrs.count == 1, "key")
let corners = UICornerConfiguration.corners(topLeftRadius: .fixed(8), topRightRadius: nil, bottomLeftRadius: nil, bottomRightRadius: nil)
let plate = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
plate.cornerConfiguration = corners
check(plate.effectiveRadius(corner: .topLeft) == 8 && plate.effectiveRadius(corner: .allCorners) == 0, "corners")
v.layer.isGeometryFlipped = true; check(v.layer.contentsAreFlipped(), "flipped"); v.layer.anchorPointZ = 2
let png = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { $0.cgContext.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }.pngData()!
let picture = CGImage(pngDataProviderSource: CGDataProvider(data: png as CFData)!, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
check(picture != nil && picture?.masking(picture!) != nil && picture?.isMask == false, "images")
check(NSCoder.cgRect(for: NSCoder.string(for: CGRect(x: 1, y: 2.5, width: 3, height: 4))) == CGRect(x: 1, y: 2.5, width: 3, height: 4), "small name 1")
check(NSCoder.string(for: CGPoint(x: 1, y: 2)) == "{1, 2}" && NSCoder.cgSize(for: "none") == .zero, "small name 2")
var white: CGFloat = 0
UIConfigurationColorTransformer.grayscale(.red).getWhite(&white, alpha: nil)
check(abs(white - 0.2126) < 0.01, "small name 3")
check(NSAttributedString.Key.accessibilitySpeechPitch.rawValue == "UIAccessibilitySpeechAttributePitch", "small name 4")
check(UIApplication.openNotificationSettingsURLString == "app-settings:notifications", "small name 5")
let row = StateCell(style: .default, reuseIdentifier: nil)
row.frame = CGRect(x: 0, y: 0, width: 300, height: 44)
row.layoutIfNeeded(); row.isSelected = true; row.layoutIfNeeded()
check(row.seen == [false, true], "cell updates")
check((row.contentConfiguration as? UIListContentConfiguration)?.text == "on" && row.backgroundConfiguration?.cornerRadius == 8, "cell content")
check(row.backgroundConfiguration?.backgroundColor == .systemGray4, "cell background")
let plain = UITableViewCell(style: .default, reuseIdentifier: nil)
plain.contentConfiguration = Following(); plain.isSelected = true; plain.layoutIfNeeded()
check((plain.contentConfiguration as? Following)?.on == true, "own content follows")
var calls = 0
let head = UITableViewHeaderFooterView(reuseIdentifier: nil)
head.configurationUpdateHandler = { view, state in calls += state.isPinned ? 0 : 1 }
head.layoutIfNeeded(); check(calls == 1, "header updates")
var tinted = UIBackgroundConfiguration.clear(); tinted.backgroundColorTransformer = .init { _ in .green }
check(tinted.resolvedBackgroundColor(for: .red) == .green, "background transformer")
check(MainActor.assumeIsolated { paint(UIGraphicsImageRenderer(bounds: CGRect(x: 0, y: 0, width: 4, height: 4))) } >= 0 && UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).allowsImageOutput, "common names")
let marks: [NSAttributedString.Key: Any] = [.textHighlightStyle: NSAttributedString.TextHighlightStyle.default, .textHighlightColorScheme: NSAttributedString.TextHighlightColorScheme.pink]
let page = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { c in
  c.fill(CGRect(x: 0, y: 0, width: 1, height: 1), blendMode: .normal); NSAttributedString(string: "     x", attributes: marks).draw(at: .zero)
}
check(page.size.width == 40 && UITraitCollection.current.activeAppearance == .active, "common names")
let grows = UIImageView(); grows.adjustsImageSizeForAccessibilityContentSizeCategory = true
check(grows.adjustsImageSizeForAccessibilityContentSizeCategory, "common names")
let bill = UIMarkupTextPrintFormatter(markupText: "<h1>Bill</h1>" + String(repeating: "<p>Line</p>", count: 120))
let pages = UIPrintPageRenderer()
pages.addPrintFormatter(bill, startingAtPageAt: 0)
pages.setValue(NSValue(cgRect: CGRect(x: 0, y: 0, width: 595, height: 842)), forKey: "paperRect")
pages.setValue(NSValue(cgRect: CGRect(x: 20, y: 20, width: 555, height: 802)), forKey: "printableRect")
check(pages.numberOfPages > 2 && pages.numberOfPages < 7, "printing and menus")
let file = UIGraphicsPDFRenderer(bounds: pages.paperRect).pdfData { c in
  for i in 0..<pages.numberOfPages { c.beginPage(); pages.drawPage(at: i, in: pages.printableRect) }
}
check(file.count > 1000 && UIView().viewPrintFormatter().pageCount == 0, "printing and menus")
var ran = false
let runs: any UIMenuLeaf = UIAction(title: "Run") { _ in ran = true }
runs.performWithSender(nil, target: nil)
check(ran, "printing and menus")
let shortcut = UIMutableApplicationShortcutItem(type: "a", localizedTitle: "A"); shortcut.localizedTitle = "B"
check(shortcut.localizedTitle == "B" && UIPrintInfo(dictionary: ["jobName": "J"]).jobName == "J", "printing and menus")
let weeks = UICalendarSelectionWeekOfYear(delegate: nil), days = UICalendarView()
days.selectionBehavior = weeks
weeks.setSelected(DateComponents(weekOfYear: 3, yearForWeekOfYear: 2026), animated: false)
check(weeks.selectedWeekOfYear?.weekOfYear == 3, "weeks and wide pictures")
let wide = LineWide(), page2 = UITextView(frame: CGRect(x: 0, y: 0, width: 210, height: 300))
wide.image = page
page2.attributedText = NSAttributedString(attachment: wide); page2.layoutIfNeeded()
check(wide.seen == 210, "weeks and wide pictures")
final class Gauge: UIView {
  @Invalidating(.layout, .display) var level = 0
  var laid = 0
  override func layoutSubviews() { super.layoutSubviews(); laid += 1 }
}
let gauge = Gauge(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
gauge.layoutIfNeeded()
let laid = gauge.laid
gauge.level = 0; gauge.layoutIfNeeded()
check(gauge.laid == laid, "invalidating")
gauge.level = 4; gauge.layoutIfNeeded()
check(gauge.laid == laid + 1 && gauge.level == 4, "invalidating")
let rail = UIAttachmentBehavior.slidingAttachment(with: gauge, attachmentAnchor: gauge.center, axisOfTranslation: CGVector(dx: 1, dy: 0))
rail.attachmentRange = UIFloatRange(minimum: -5, maximum: 5)
check(rail.attachmentRange.maximum == 5 && UIFloatRange.infinite.isInfinite, "physics and regions")
let region = gauge.layoutGuide(for: .margins(cornerAdaptation: .horizontal))
check(region === gauge.layoutMarginsGuide && gauge.edgeInsets(for: .safeArea()).top == 0, "physics and regions")
let help = UIButton(); help.toolTip = "Help"
help.pointerStyleProvider = { button, _, _ in MainActor.assumeIsolated { UIPointerStyle(effect: .lift(UITargetedPreview(view: button))) } }
check(help.pointerStyleProvider != nil, "a button's pointer")
let part = UIPointerRegion(rect: .zero, identifier: 3); check(part.identifier == AnyHashable(3) && UIPointerRegion(rect: .zero).identifier == nil, "a part's number")
let widened = UITraitCollection { traits in traits.horizontalSizeClass = .regular }
check(widened.horizontalSizeClass == .regular, "traits from a closure")
final class Drawer: UIViewController { @objc var contentScrollView: UIScrollView? }  // setContentScrollView(_:) is for Swift alone
let drawer = Drawer(); let scrolls = UIScrollView(); drawer.contentScrollView = scrolls
check(drawer.contentScrollView === scrolls && drawer.contentScrollView(for: .top) == nil, "a property of the app's own")
let pointer = UIPointerStyle.system(); pointer.accessories = [.arrow(.top)]
check(help.toolTipInteraction?.defaultToolTip == "Help" && pointer.accessories[0].position == .top, "tool tips")
let shape = UIGraphicsImageRendererFormat.default(); shape.scale = 1; shape.opaque = true
let small = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4), format: shape)
UIGraphicsImageRendererFormat.preferred().scale = 2
UIGraphicsPDFRendererFormat.default().documentInfo = [:]
check(small.image { _ in }.scale == 1 && small.jpegData(withCompressionQuality: 0.8) { _ in }.count > 100, "renderer formats")
actor Shrinker {
  func size(_ data: Data) -> CGSize? {
    guard let image = UIImage(data: data), image.jpegData(compressionQuality: 0.5) != nil else { return nil }
    return image.size
  }
}
nonisolated func pixels(_ image: UIImage) -> CGFloat { image.size.width * image.scale }
check(pixels(small.image { _ in }) == 4, "pictures off the main actor")
// `import UIKit` brings Image I/O, Core Text, uniform types and notifications along
let bytes = small.pngData { _ in } as CFData, source = CGImageSourceCreateWithData(bytes, nil)!
check(CGImageSourceGetType(source) as String? == UTType.png.identifier && CGImageSourceGetCount(source) == 1, "Image I/O without importing it")
check(CTFontGetSize(CTFontCreateWithName("Helvetica" as CFString, 12, nil)) == 12 && UNMutableNotificationContent().title.isEmpty, "Core Text and notifications without importing them")
// A page or view from a storyboard, whose class has no initializer of its own
final class Stored: UIViewController { let list = [1, 2]; var name = "kept" }
final class StoredTable: UITableViewController { let list = [1, 2] }
final class StoredView: UITableView { let list = [1, 2] }
let archive = NSKeyedArchiver(requiringSecureCoding: false); archive.finishEncoding()
let reader = try! NSKeyedUnarchiver(forReadingFrom: archive.encodedData)
check(Stored(coder: reader)?.list.count == 2 && Stored(coder: reader)?.name == "kept" && StoredTable(coder: reader)?.list.count == 2 && StoredView(coder: reader)?.list.count == 2, "stored properties of what a storyboard makes")
let vibrant: UIVibrancyEffectStyle = .secondaryLabel
check(UIVisualEffectView(effect: UIVibrancyEffect(blurEffect: UIBlurEffect(style: .regular), style: vibrant)).effect is UIVibrancyEffect, "vibrancy styles")
check(!small.image { _ in }.isHighDynamicRange, "dynamic range")
let hitLayer = CALayer(); hitLayer.frame = CGRect(x: 10, y: 10, width: 20, height: 20)
check(hitLayer.hitTest(CGPoint(x: 15, y: 15)) === hitLayer && hitLayer.hitTest(CGPoint(x: 5, y: 5)) == nil, "layer hits")
check(UIImage(systemName: "wifi", variableValue: 0.5, configuration: nil) != nil && UIImage(named: "none", in: nil, variableValue: 0.5, configuration: nil) == nil, "symbol values")
let web = try NSAttributedString(data: Data("<b>Hi</b> there".utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil)
let rich = try web.data(from: NSRange(location: 0, length: web.length), documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
check(web.string == "Hi there" && String(decoding: rich.prefix(5), as: UTF8.self) == "{\\rtf", "HTML and RTF text")
check(CGBitmapInfo(alpha: .premultipliedFirst, byteOrder: .order32Little).rawValue == 8194, "byte order")
check(CGColorSpace(name: CGColorSpace.sRGB)?.numberOfComponents == 3 && CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)?.numberOfComponents == 1, "color space names")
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
let iconItem = OwnBarItem(image: nil, style: .plain, target: nil, action: nil), namedItem = OwnBarItem(title: "T", style: .done, target: nil, action: nil), doneItem = OwnBarItem(barButtonSystemItem: .add, target: nil, action: nil)
check(iconItem.set == 1 && namedItem.set == 1 && namedItem.title == "T" && namedItem.style == .done && doneItem.set == 1 && doneItem.image != nil, "initializers that a bar item inherits: \(iconItem.set) \(namedItem.set) \(doneItem.set)")
namedItem.setBackButtonBackgroundVerticalPositionAdjustment(3, for: .default)
check(namedItem.backButtonBackgroundVerticalPositionAdjustment(for: .default) == 3 && UIApplication.statusBarOrientationUserInfoKey != UIApplication.statusBarFrameUserInfoKey, "old names")
check(OldLinks().responds(to: Selector(("textView:shouldInteractWithURL:inRange:"))) && OldLinks().responds(to: Selector(("textView:shouldInteractWithTextAttachment:inRange:"))), "links and pictures as before iOS 10")
let literal: UIColor = #colorLiteral(red: 1, green: 0.5, blue: 0, alpha: 1)
check(literal.cgColor.components?[1] == 0.5, "color literals")
let pictureLiteral = { UIColor(patternImage: #imageLiteral(resourceName: "none")) }; _ = pictureLiteral
let monthDays = UICalendarView(); monthDays.fontDesign = .serif
check(monthDays.fontDesign == .serif && UITextDirection.storage(.backward).rawValue == UITextStorageDirection.backward.rawValue && UITextDirection.layout(.up).rawValue == UITextLayoutDirection.up.rawValue, "calendar fonts, directions of text")
// Accessories, and rows that the user drags to another place
do {
  let list = UICollectionView(frame: CGRect(x: 0, y: 0, width: 393, height: 700), collectionViewLayout: UICollectionViewCompositionalLayout.list(using: .init(appearance: .insetGrouped)))
  let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)); window.addSubview(list); window.isHidden = false
  let row = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, name in
    cell.accessories = [.delete(), .multiselect(), .insert(), .reorder(options: .init(showsVerticalSeparator: true)), .detail(actionHandler: {}), .label(text: name, displayed: .whenEditing)]
  }
  let source = UICollectionViewDiffableDataSource<Int, String>(collectionView: list) { v, p, name in v.dequeueConfiguredReusableCell(using: row, for: p, item: name) }
  // A fetched results controller names its sections with strings. Apps that take them for numbers work as long as they don't read one.
  let named = NSDiffableDataSourceSnapshotReference(); named.appendSections(withIdentifiers: ["A", "B"]); named.appendItems(withIdentifiers: ["x", "y"], intoSectionWithIdentifier: "B")
  let taken = named as NSDiffableDataSourceSnapshot<Int, String>, right = named as NSDiffableDataSourceSnapshot<String, String>
  check(taken.numberOfSections == 2 && taken.itemIdentifiers == ["x", "y"] && taken.indexOfSection(1) == nil && right.sectionIdentifiers == ["A", "B"] && right.itemIdentifiers(inSection: "B") == ["x", "y"], "sections of another type")
  check((taken as NSDiffableDataSourceSnapshotReference).sectionIdentifiers as? [String] == ["A", "B"] && (named as? NSDiffableDataSourceSnapshot<Int, Int>) == nil, "and back")
  var s = NSDiffableDataSourceSnapshot<Int, String>(); s.appendSections([0, 1]); s.appendItems(["a", "b", "c"], toSection: 0); s.appendItems(["d"], toSection: 1)
  source.apply(s, animatingDifferences: false); list.layoutIfNeeded()
  check((list.cellForItem(at: IndexPath(item: 0, section: 0)) as? UICollectionViewListCell)?.accessories.count == 6, "accessories")
  let first = IndexPath(item: 0, section: 0), second = IndexPath(item: 1, section: 0)
  check(!source.collectionView(list, canMoveItemAt: first), "moving needs a handler")
  var moved: NSDiffableDataSourceTransaction<Int, String>?, before: [String] = [], after: [String] = []
  source.reorderingHandlers.canReorderItem = { $0 != "a" }
  source.reorderingHandlers.willReorder = { [unowned source] _ in before = source.snapshot().itemIdentifiers }
  source.reorderingHandlers.didReorder = { [unowned source] in moved = $0; after = source.snapshot().itemIdentifiers }
  check(source.collectionView(list, canMoveItemAt: second) && !source.collectionView(list, canMoveItemAt: first), "the handler says which rows move")
  check(list.beginInteractiveMovementForItem(at: second), "a move starts")
  list.updateInteractiveMovementTargetPosition(list.layoutAttributesForItem(at: first)!.center); list.endInteractiveMovement()
  RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))
  check(before == ["a", "b", "c", "d"] && after == ["b", "a", "c", "d"] && source.itemIdentifier(for: first) == "b", "a moved row: \(before) \(after)")
  check(moved?.finalSnapshot.itemIdentifiers(inSection: 0) == ["b", "a", "c"] && moved?.sectionTransactions.map(\.sectionIdentifier) == [0] && moved?.difference.count == 2, "what a move tells the app")
  let menus = UIMainMenuSystem.Configuration(); menus.newScenePreference = .removed; menus.findingConfiguration.style = .search; menus.findingPreference = .included
  UIMainMenuSystem.shared.setBuildConfiguration(menus) { b in _ = b.system == .main }
  check(UIMenuSystem.main === UIMainMenuSystem.shared && (menus.copy() as? UIMainMenuSystem.Configuration)?.findingConfiguration.style == .search, "the main menu's configuration")
  // The bar's accessory tells its views where it is.
  let tabs = UITabBarController(), playing = UILabel()
  tabs.viewControllers = [UIViewController()]; tabs.bottomAccessory = UITabAccessory(contentView: playing)
  check(playing.traitCollection.tabAccessoryEnvironment == .regular && tabs.traitCollection.tabAccessoryEnvironment != .regular && playing.traitCollection[UITraitTabAccessoryEnvironment.self] == .regular, "the place of a tab bar's accessory")
}
print(bad == 0 ? "names: all passed" : "names: \(bad) failed")
exit(bad == 0 ? 0 : 1)
// On iOS an action may take nothing, the sender, or the sender and the event.
final class ActionTarget: NSObject {
  @IBAction func none() {}
  @IBAction func one(_ sender: Any) {}
  @IBAction func two(_ sender: Any, event: UIEvent) {}
}
