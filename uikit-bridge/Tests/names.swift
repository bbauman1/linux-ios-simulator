// Names of constants and of the layout manager's methods, as Apple's SDK has them.
import UIKit
final class Delegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool { launchOptions?[.url] == nil }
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
// Pictures belong to no actor
actor Shrinker {
  func size(_ data: Data) -> CGSize? {
    guard let image = UIImage(data: data), image.jpegData(compressionQuality: 0.5) != nil else { return nil }
    return image.size
  }
}
nonisolated func pixels(_ image: UIImage) -> CGFloat { image.size.width * image.scale }
@main struct Main {
  @MainActor static func main() {
    var bad = 0
    func check(_ ok: Bool, _ line: Int = #line) { if !ok { bad += 1; print("names: line \(line) failed") } }
    check(UIApplication.LaunchOptionsKey.shortcutItem.rawValue == "UIApplicationLaunchOptionsShortcutItemKey")
    let launched: (UIApplication, [UIApplication.LaunchOptionsKey: Any]?) -> Bool = Delegate().application(_:didFinishLaunchingWithOptions:)
    _ = launched
    let all: [Notification.Name] = [UIScene.willDeactivateNotification, UIScene.didActivateNotification, UIScene.willConnectNotification, UIScene.didDisconnectNotification,
      UIScene.willEnterForegroundNotification, UIScene.didEnterBackgroundNotification, UITextInputMode.currentInputModeDidChangeNotification, UIPasteboard.changedNotification,
      UIContentSizeCategory.didChangeNotification, UIMenuController.willShowMenuNotification]
    check(Set(all).count == all.count)
    check(NSCoder.cgRect(for: NSCoder.string(for: CGRect(x: 1, y: 2.5, width: 3, height: 4))) == CGRect(x: 1, y: 2.5, width: 3, height: 4))
    check(NSCoder.string(for: CGPoint(x: 1, y: 2)) == "{1, 2}" && NSCoder.cgSize(for: "none") == .zero)
    var white: CGFloat = 0
    UIConfigurationColorTransformer.grayscale(.red).getWhite(&white, alpha: nil)
    check(abs(white - 0.2126) < 0.01)
    check(NSAttributedString.Key.accessibilitySpeechPitch.rawValue == "UIAccessibilitySpeechAttributePitch")
    check(UIApplication.openNotificationSettingsURLString == "app-settings:notifications")
    let imageFormat: UIGraphicsImageRendererFormat = .default(), pdfFormat: UIGraphicsPDFRendererFormat = .preferred()
    imageFormat.opaque = true
    check(imageFormat.opaque && pdfFormat.documentInfo.isEmpty)
    let view = UIView(frame: CGRect(x: 10, y: 20, width: 5, height: 5))
    check(UIAccessibility.convertToScreenCoordinates(view.bounds, in: view).width == 5)
    check(UIAccessibility.convertToScreenCoordinates(UIBezierPath(rect: view.bounds), in: view).bounds.height == 5)

    let storage = NSTextStorage(string: "one two three four five six", attributes: [.font: UIFont.systemFont(ofSize: 20)])
    let manager = NSLayoutManager(), container = NSTextContainer(size: CGSize(width: 90, height: 1000))
    storage.addLayoutManager(manager)
    manager.addTextContainer(container)
    manager.ensureLayout(for: container)
    let all2 = manager.glyphRange(for: container)
    var line = NSRange()
    let first = manager.lineFragmentRect(forGlyphAt: 0, effectiveRange: &line)
    check(first.height > 20 && line.location == 0 && line.length < all2.length)
    check(manager.lineFragmentUsedRect(forGlyphAt: 0, effectiveRange: nil).width <= first.width)
    check(manager.location(forGlyphAt: 1).x > 0)
    check(manager.textContainer(forGlyphAt: 0, effectiveRange: nil) === container)
    check(manager.usedRect(for: container).height > first.height)
    check(manager.boundingRect(forGlyphRange: line, in: container).height > 0)
    check(manager.glyphIndex(for: CGPoint(x: 1, y: 1), in: container) == 0)
    check(manager.characterIndex(for: CGPoint(x: 1, y: 1), in: container, fractionOfDistanceBetweenInsertionPoints: nil) == 0)
    check(manager.characterIndexForGlyph(at: 2) == 2 && manager.glyphIndexForCharacter(at: 2) == 2)
    check(manager.characterRange(forGlyphRange: line, actualGlyphRange: nil) == manager.glyphRange(forCharacterRange: line, actualCharacterRange: nil))
    storage.append(NSAttributedString(string: " seven"))
    storage.replaceCharacters(in: NSRange(location: 0, length: 3), with: "ONE")
    storage.addAttribute(.foregroundColor, value: UIColor.red, range: NSRange(location: 0, length: 3))
    var run = NSRange()
    check(storage.string == "ONE two three four five six seven" && storage.length == 33)
    check(storage.attribute(.foregroundColor, at: 1, effectiveRange: &run) as? UIColor == .red && run == NSRange(location: 0, length: 3))
    check(storage.attribute(.foregroundColor, at: 5, effectiveRange: nil) == nil)
    check(UIBarButtonItem(systemItem: .flexibleSpace).customView == nil && UIBarButtonItem(systemItem: .add, primaryAction: UIAction { _ in }).primaryAction != nil)
    var lines = 0
    manager.enumerateLineFragments(forGlyphRange: all2) { _, _, _, _, _ in lines += 1 }
    check(lines > 1)
    let from = UIViewController(), to = UIViewController(), segue = UIStoryboardSegue(identifier: "a", source: from, destination: to)
    check(segue.source == from && segue.destination == to)
    let path = IndexPath(row: 3, section: 2) as NSIndexPath
    check(path.row == 3 && path.item == 3 && path.section == 2 && NSIndexPath(row: 3, section: 2) == path)
    let row = StateCell(style: .default, reuseIdentifier: nil)
    row.frame = CGRect(x: 0, y: 0, width: 300, height: 44)
    row.layoutIfNeeded(); row.isSelected = true; row.layoutIfNeeded()
    check(row.seen == [false, true])
    check((row.contentConfiguration as? UIListContentConfiguration)?.text == "on" && row.backgroundConfiguration?.cornerRadius == 8)
    check(row.backgroundConfiguration?.backgroundColor == .systemGray4)
    let plain = UITableViewCell(style: .default, reuseIdentifier: nil)
    plain.contentConfiguration = Following(); plain.isSelected = true; plain.layoutIfNeeded()
    check((plain.contentConfiguration as? Following)?.on == true)
    var calls = 0
    let head = UITableViewHeaderFooterView(reuseIdentifier: nil)
    head.configurationUpdateHandler = { view, state in calls += state.isPinned ? 0 : 1 }
    head.layoutIfNeeded(); check(calls == 1)
    var tinted = UIBackgroundConfiguration.clear(); tinted.backgroundColorTransformer = .init { _ in .green }
    check(tinted.resolvedBackgroundColor(for: .red) == .green)
    check(paint(UIGraphicsImageRenderer(bounds: CGRect(x: 0, y: 0, width: 4, height: 4))) >= 0 && UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).allowsImageOutput)
    let marks: [NSAttributedString.Key: Any] = [.textHighlightStyle: NSAttributedString.TextHighlightStyle.default, .textHighlightColorScheme: NSAttributedString.TextHighlightColorScheme.pink]
    let page = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 20)).image { c in
      c.fill(CGRect(x: 0, y: 0, width: 1, height: 1), blendMode: .normal); NSAttributedString(string: "     x", attributes: marks).draw(at: .zero)
    }
    check(page.size.width == 40 && UITraitCollection.current.activeAppearance == .active)
    let grows = UIImageView(); grows.adjustsImageSizeForAccessibilityContentSizeCategory = true
    check(grows.adjustsImageSizeForAccessibilityContentSizeCategory)
    check(UITraitCollection.current[UITraitActiveAppearance.self] == .active)
    let bill = UIMarkupTextPrintFormatter(markupText: "<h1>Bill</h1>" + String(repeating: "<p>Line</p>", count: 120))
    let pages = UIPrintPageRenderer()
    pages.addPrintFormatter(bill, startingAtPageAt: 0)
    pages.setValue(NSValue(cgRect: CGRect(x: 0, y: 0, width: 595, height: 842)), forKey: "paperRect")
    pages.setValue(NSValue(cgRect: CGRect(x: 20, y: 20, width: 555, height: 802)), forKey: "printableRect")
    check(pages.numberOfPages > 2 && pages.numberOfPages < 7)
    let file = UIGraphicsPDFRenderer(bounds: pages.paperRect).pdfData { c in
      for i in 0..<pages.numberOfPages { c.beginPage(); pages.drawPage(at: i, in: pages.printableRect) }
    }
    check(file.count > 1000 && UIView().viewPrintFormatter().pageCount == 0)
    var ran = false
    let runs: any UIMenuLeaf = UIAction(title: "Run") { _ in ran = true }
    runs.performWithSender(nil, target: nil)
    check(ran)
    let shortcut = UIMutableApplicationShortcutItem(type: "a", localizedTitle: "A"); shortcut.localizedTitle = "B"
    check(shortcut.localizedTitle == "B" && UIPrintInfo(dictionary: ["jobName": "J"]).jobName == "J")
    let weeks = UICalendarSelectionWeekOfYear(delegate: nil), days = UICalendarView()
    days.selectionBehavior = weeks
    weeks.setSelected(DateComponents(weekOfYear: 3, yearForWeekOfYear: 2026), animated: false)
    check(weeks.selectedWeekOfYear?.weekOfYear == 3)
    let wide = LineWide(), page2 = UITextView(frame: CGRect(x: 0, y: 0, width: 210, height: 300))
    wide.image = page
    page2.attributedText = NSAttributedString(attachment: wide); page2.layoutIfNeeded()
    check(wide.seen == 210)
    final class Gauge: UIView {
      @Invalidating(.layout, .display) var level = 0
      var laid = 0
      override func layoutSubviews() { super.layoutSubviews(); laid += 1 }
    }
    let gauge = Gauge(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
    gauge.layoutIfNeeded()
    let laid = gauge.laid
    gauge.level = 0; gauge.layoutIfNeeded()
    check(gauge.laid == laid)
    gauge.level = 4; gauge.layoutIfNeeded()
    check(gauge.laid == laid + 1 && gauge.level == 4)
    let rail = UIAttachmentBehavior.slidingAttachment(with: gauge, attachmentAnchor: gauge.center, axisOfTranslation: CGVector(dx: 1, dy: 0))
    rail.attachmentRange = UIFloatRange(minimum: -5, maximum: 5)
    check(rail.attachmentRange.maximum == 5 && UIFloatRange.infinite.isInfinite)
    let region = gauge.layoutGuide(for: .margins(cornerAdaptation: .horizontal))
    check(region === gauge.layoutMarginsGuide && gauge.edgeInsets(for: .safeArea()).top == 0)
    let help = UIButton(); help.toolTip = "Help"
    let pointer = UIPointerStyle.system(); pointer.accessories = [.arrow(.top)]
    check(help.toolTipInteraction?.defaultToolTip == "Help" && pointer.accessories[0].position == .top)
    let shape = UIGraphicsImageRendererFormat.default(); shape.scale = 1; shape.opaque = true
    let small = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4), format: shape)
    UIGraphicsImageRendererFormat.preferred().scale = 2
    UIGraphicsPDFRendererFormat.default().documentInfo = [:]
    check(small.image { _ in }.scale == 1 && small.jpegData(withCompressionQuality: 0.8) { _ in }.count > 100)
    let shrunk = Task.detached { await Shrinker().size(small.pngData { _ in }) }
    Task { @MainActor in
      check(await shrunk.value == CGSize(width: 4, height: 4) && pixels(small.image { _ in }) == 4 && (small.image { _ in } as Any) is UIAccessibilityIdentification)
      print(bad == 0 ? "names: all passed" : "names: \(bad) failed")
      exit(bad == 0 ? 0 : 1)
    }
    RunLoop.main.run()
  }
}
