// The car's screen, for SIM_CARPLAY=1: 400 by 240 points in the middle of the phone's, which goes dark behind it.
import Foundation
import MediaPlayer
import UIKit

@used @section(".init_array") private let install: @convention(c) () -> Void = {
  guard let on = ProcessInfo.processInfo.environment["SIM_CARPLAY"], !["", "0", "none"].contains(on) else { return }
  NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: nil) { _ in MainActor.assumeIsolated { CarScreen.connect() } }
}

/// A row of a list or a button: calls back when tapped, and goes gray meanwhile.
@MainActor private final class Tappable: UIControl {
  var press: (() -> Void)?
  init(_ press: (() -> Void)?) { self.press = press; super.init(frame: .zero); isAccessibilityElement = true; accessibilityTraits = .button }
  required init?(coder: NSCoder) { fatalError() }
  override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
  override func accessibilityActivate() -> Bool { guard isEnabled, press != nil else { return false }; press?(); return true }
  override func endTracking(_ touch: UITouch?, with event: UIEvent?) { super.endTracking(touch, with: event); if let touch, bounds.insetBy(dx: -10, dy: -10).contains(touch.location(in: self)) { press?() } }
}

@preconcurrency @MainActor public final class CarScreen: UIViewController {
  public private(set) static var shared: CarScreen?
  static let size = CGSize(width: 400, height: 240), dock: CGFloat = 44, bar: CGFloat = 40
  public let car: CPInterfaceController
  private let glass = UIView(), content = UIView()
  private var offsets: [ObjectIdentifier: CGPoint] = [:], timer: Timer?
  private weak var list: UIScrollView?, listOwner: CPTemplate?

  /// Finds the app's scene for cars in its Info.plist and connects it, as plugging in a phone does.
  static func connect() {
    guard shared == nil else { return }
    let manifest = Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest") as? [String: Any], all = manifest?["UISceneConfigurations"] as? [String: Any]
    let entry = (all?["CPTemplateApplicationSceneSessionRoleApplication"] as? [[String: Any]])?.first
    guard let name = entry?["UISceneDelegateClassName"] as? String, let type = NSClassFromString(name), let delegate = _new(type) as? any CPTemplateApplicationSceneDelegate else {
      shared = CarScreen(CPInterfaceController()); FileHandle.standardError.write(Data("CarPlay: Info.plist names no scene for CPTemplateApplicationSceneSessionRoleApplication\n".utf8)); return
    }
    connect(delegate)
  }
  private static var kept: [AnyObject] = []
  public static func connect(_ delegate: any CPTemplateApplicationSceneDelegate) {
    let scene = CPTemplateApplicationScene(), screen = CarScreen(scene.interfaceController), window = scene.carWindow
    shared = screen; kept = [scene, delegate, window]
    window.frame = UIScreen.main.bounds; window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue + 1); window.overrideUserInterfaceStyle = .dark
    window.rootViewController = screen; window.isHidden = false; window.layoutIfNeeded()
    CarChange.listener = { [weak screen] in screen?.draw() }
    delegate.templateApplicationScene(scene, didConnect: scene.interfaceController)
    delegate.templateApplicationScene(scene, didConnect: scene.interfaceController, to: window)
    delegate.sceneWillEnterForeground?(scene); delegate.sceneDidBecomeActive?(scene)
    screen.draw()
  }
  public static func disconnect() { CarChange.listener = nil; shared?.timer?.invalidate(); shared?.view.window?.isHidden = true; shared = nil; kept = [] }

  init(_ car: CPInterfaceController) { self.car = car; super.init(nibName: nil, bundle: nil) }
  required init?(coder: NSCoder) { fatalError() }
  public override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black; glass.backgroundColor = UIColor(white: 0.07, alpha: 1); glass.layer.cornerRadius = 10; glass.clipsToBounds = true
    view.addSubview(glass); glass.addSubview(content)
    let side = UIView(frame: CGRect(x: 0, y: 0, width: Self.dock, height: Self.size.height)); side.backgroundColor = .black; glass.addSubview(side)
    let clock = label("", 12, .semibold), form = DateFormatter(); form.dateFormat = "h:mm"; clock.textAlignment = .center; clock.frame = CGRect(x: 0, y: 10, width: Self.dock, height: 16); side.addSubview(clock)
    let icon = UIImageView(image: UIImage(systemName: "square.grid.2x2.fill")); icon.tintColor = .white; icon.contentMode = .center; icon.frame = CGRect(x: 0, y: Self.size.height - 44, width: Self.dock, height: 36); side.addSubview(icon)
    clock.text = form.string(from: Date())
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { clock.text = form.string(from: Date()); if self?.top is CPNowPlayingTemplate { self?.draw() } } }
  }
  public override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    let scale = min(1, view.bounds.width / Self.size.width)
    glass.bounds = CGRect(origin: .zero, size: Self.size); glass.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY); glass.transform = CGAffineTransform(scaleX: scale, y: scale)
    content.frame = CGRect(x: Self.dock, y: 0, width: Self.size.width - Self.dock, height: Self.size.height); draw()
  }

  // MARK: Drawing

  private var width: CGFloat { content.bounds.width }
  private func label(_ text: String?, _ size: CGFloat, _ weight: UIFont.Weight = .regular, _ color: UIColor = .white, lines: Int = 1) -> UILabel {
    let l = UILabel(); l.text = text; l.font = .systemFont(ofSize: size, weight: weight); l.textColor = color; l.numberOfLines = lines; return l
  }
  private func picture(_ image: UIImage?, _ frame: CGRect, _ radius: CGFloat = 4, _ mode: UIView.ContentMode = .scaleAspectFit) -> UIImageView {
    let v = UIImageView(image: image); v.frame = frame; v.contentMode = mode; v.clipsToBounds = true; v.layer.cornerRadius = radius; v.tintColor = .white; return v
  }
  private func symbol(_ name: String, _ size: CGFloat) -> UIImage? { UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: size, weight: .semibold)) }
  private var top: CPTemplate? { let t = car.topTemplate; return (t as? CPTabBarTemplate)?.selectedTemplate ?? t }
  private static let gray = UIColor(white: 0.62, alpha: 1), plate = UIColor(white: 0.17, alpha: 1)

  func draw() {
    guard isViewLoaded, content.bounds.width > 0 else { return }
    if let list, let listOwner { offsets[ObjectIdentifier(listOwner)] = list.contentOffset }
    content.subviews.forEach { $0.removeFromSuperview() }
    guard let open = car.topTemplate, let shown = top else { return }
    var y: CGFloat = 0
    if let tabs = open as? CPTabBarTemplate { tabBar(tabs); y = Self.bar + 4 }
    else { y = navigationBar(shown, y) }
    let area = CGRect(x: 0, y: y, width: width, height: content.bounds.height - y)
    switch shown {
    case let t as CPListTemplate: drawList(t, area)
    case let t as CPGridTemplate: drawGrid(t, area)
    case let t as CPInformationTemplate: drawInformation(t, area)
    case let t as CPNowPlayingTemplate: drawPlaying(t, area)
    default:
      let l = label("\(type(of: shown)) is not drawn yet", 12, .regular, Self.gray); l.textAlignment = .center; l.frame = area; content.addSubview(l)
    }
    if let alert = car.presentedTemplate { drawAlert(alert) }
  }
  private func title(_ t: CPTemplate) -> String? { (t as? CPListTemplate)?.title ?? (t as? CPGridTemplate)?.title ?? (t as? CPInformationTemplate)?.title }
  private func navigationBar(_ t: CPTemplate, _ y: CGFloat) -> CGFloat {
    let provider = t as? any CPBarButtonProviding; var left: CGFloat = 12, right = width - 12
    if car.templates.count > 1 {
      let own = provider?.backButton, back = Tappable { [self] in if let press = own?.press { press(own!) } else { car.popTemplate(animated: true) } }
      back.frame = CGRect(x: 0, y: y, width: 34, height: Self.bar); back.accessibilityLabel = "Back"; back.addSubview(picture(symbol("chevron.left", 15), CGRect(x: 8, y: 8, width: 18, height: 24), 0, .center)); content.addSubview(back); left = 36
    }
    func add(_ b: CPBarButton, _ toRight: Bool) {
      let view = Tappable { b.press?(b) }, l = label(b.title, 14, .medium); view.isEnabled = b.isEnabled; view.accessibilityLabel = b.title
      let w = b.image != nil ? 30 : ceil(l.intrinsicContentSize.width) + 16
      if let image = b.image { view.addSubview(picture(image, CGRect(x: 5, y: 5, width: 20, height: 20))) } else { l.frame = CGRect(x: 8, y: 0, width: w - 16, height: 30); view.addSubview(l) }
      view.backgroundColor = Self.plate; view.layer.cornerRadius = 8; view.alpha = b.isEnabled ? 1 : 0.4
      if toRight { right -= w; view.frame = CGRect(x: right, y: y + 5, width: w, height: 30); right -= 6 } else { view.frame = CGRect(x: left, y: y + 5, width: w, height: 30); left += w + 6 }
      content.addSubview(view)
    }
    provider?.leadingNavigationBarButtons.forEach { add($0, false) }; provider?.trailingNavigationBarButtons.forEach { add($0, true) }
    let l = label(title(t), 17, .semibold); l.frame = CGRect(x: left, y: y, width: max(right - left, 0), height: Self.bar); content.addSubview(l)
    return y + Self.bar
  }
  private func tabBar(_ tabs: CPTabBarTemplate) {
    let w = min(width / CGFloat(max(tabs.templates.count, 1)), 90), left = (width - w * CGFloat(tabs.templates.count)) / 2
    for (i, t) in tabs.templates.enumerated() {
      let isOn = t === tabs.selectedTemplate, v = Tappable { tabs.tap(t) }, name = t.tabTitle ?? title(t), l = label(name, 10, .medium, isOn ? .white : Self.gray); l.textAlignment = .center
      v.accessibilityLabel = name; v.frame = CGRect(x: left + w * CGFloat(i) + 2, y: 3, width: w - 4, height: Self.bar - 3); if isOn { v.backgroundColor = Self.plate; v.layer.cornerRadius = 8 }
      let icon = picture(t.tabImage?.withRenderingMode(.alwaysTemplate), CGRect(x: 0, y: 4, width: w - 4, height: 17), 0); icon.tintColor = isOn ? .white : Self.gray; l.frame = CGRect(x: 2, y: 22, width: w - 8, height: 13)
      v.addSubview(icon); v.addSubview(l); content.addSubview(v)
      if t.showsTabBadge { let dot = UIView(frame: CGRect(x: w / 2 + 6, y: 3, width: 7, height: 7)); dot.backgroundColor = .systemRed; dot.layer.cornerRadius = 3.5; v.addSubview(dot) }
    }
  }
  private func message(_ title: String?, _ detail: String?, _ area: CGRect) {
    let a = label(title, 17, .semibold), b = label(detail, 13, .regular, Self.gray, lines: 2); a.textAlignment = .center; b.textAlignment = .center
    a.frame = CGRect(x: 10, y: area.midY - 24, width: width - 20, height: 22); b.frame = CGRect(x: 10, y: area.midY, width: width - 20, height: 34); content.addSubview(a); content.addSubview(b)
  }
  private func drawList(_ t: CPListTemplate, _ area: CGRect) {
    if t.itemCount == 0, t.headerGridButtons?.isEmpty != false {
      if t.showsSpinnerWhileEmpty { let s = UIActivityIndicatorView(style: .medium); s.color = .white; s.center = CGPoint(x: area.midX, y: area.midY); s.startAnimating(); content.addSubview(s) }
      else { message(t.emptyViewTitleVariants.first, t.emptyViewSubtitleVariants.first, area) }
      return
    }
    let scroll = UIScrollView(frame: area); content.addSubview(scroll); list = scroll; listOwner = t; var y: CGFloat = 0
    if let buttons = t.headerGridButtons, !buttons.isEmpty {
      let w = width / CGFloat(max(buttons.count, 4)); for (i, b) in buttons.prefix(4).enumerated() { scroll.addSubview(gridButton(b, CGRect(x: w * CGFloat(i), y: y, width: w, height: 66))) }; y += 70
    }
    for section in t.sections {
      if let header = section.header {
        let l = label(header, 13, .semibold, Self.gray); l.frame = CGRect(x: 12, y: y + 4, width: width - 60, height: 20); scroll.addSubview(l)
        if let b = section.headerButton { let v = Tappable { b.press?(b) }; v.frame = CGRect(x: width - 40, y: y, width: 32, height: 26); v.accessibilityLabel = b.title; v.addSubview(picture(b.image, CGRect(x: 7, y: 4, width: 18, height: 18))); scroll.addSubview(v) }
        y += 26
        if let sub = section.headerSubtitle { let l = label(sub, 11, .regular, Self.gray); l.frame = CGRect(x: 12, y: y - 4, width: width - 24, height: 14); scroll.addSubview(l); y += 12 }
      }
      for item in section.items {
        let view = row(item, t); let h: CGFloat = item is CPListImageRowItem ? 88 : 44; view.frame = CGRect(x: 0, y: y, width: width, height: h); scroll.addSubview(view); y += h
        let line = UIView(frame: CGRect(x: 12, y: y - 0.5, width: width - 12, height: 0.5)); line.backgroundColor = UIColor(white: 0.25, alpha: 1); scroll.addSubview(line)
      }
    }
    scroll.contentSize = CGSize(width: width, height: y + 6); scroll.contentOffset.y = min(max(offsets[ObjectIdentifier(t)]?.y ?? 0, 0), max(y + 6 - area.height, 0))
  }
  private func row(_ item: any CPListTemplateItem, _ t: CPListTemplate) -> UIView {
    if let item = item as? CPListImageRowItem { return imageRow(item) }
    let cell = Tappable { if let own = (item as? any CPSelectableListItem)?.handler { own(item as! any CPSelectableListItem) {} } else if let item = item as? CPListItem { t.delegate?.listTemplate(t, didSelect: item) {} } }
    cell.isEnabled = item.isEnabled; cell.alpha = item.isEnabled ? 1 : 0.4; cell.accessibilityLabel = item.text
    let one = item as? CPListItem, detail = one?.detailText ?? (item as? CPMessageListItem)?.detailText; var left: CGFloat = 12, right = width - 12
    if one?.isPlaying == true, one?.playingIndicatorLocation == .leading { cell.addSubview(picture(symbol("waveform", 13), CGRect(x: 6, y: 13, width: 18, height: 18), 0, .center)); left = 30 }
    if let image = one?.image { cell.addSubview(picture(image, CGRect(x: left, y: 5, width: 34, height: 34))); left += 42 }
    let accessory = one?.accessoryImage ?? (one?.accessoryType == .disclosureIndicator ? symbol("chevron.right", 11) : one?.accessoryType == .cloud ? symbol("icloud.and.arrow.down", 12) : nil)
    if let accessory { let v = picture(accessory, CGRect(x: right - 18, y: 13, width: 18, height: 18), 0); v.tintColor = Self.gray; cell.addSubview(v); right -= 24 }
    if one?.isPlaying == true, one?.playingIndicatorLocation == .trailing { cell.addSubview(picture(symbol("waveform", 13), CGRect(x: right - 18, y: 13, width: 18, height: 18), 0, .center)); right -= 24 }
    let a = label(item.text, 15, .medium), hasTwo = detail?.isEmpty == false; a.frame = CGRect(x: left, y: hasTwo ? 5 : 0, width: right - left, height: hasTwo ? 19 : 44)
    if one?.isExplicitContent == true { let e = picture(symbol("e.square.fill", 11), CGRect(x: min(left + a.intrinsicContentSize.width + 4, right - 14), y: a.frame.midY - 7, width: 14, height: 14), 0); e.tintColor = Self.gray; cell.addSubview(e); a.frame.size.width -= 18 }
    cell.addSubview(a)
    if hasTwo { let b = label(detail, 12, .regular, Self.gray); b.frame = CGRect(x: left, y: 23, width: right - left, height: 16); cell.addSubview(b) }
    if let done = one?.playbackProgress, done > 0 {
      let track = UIView(frame: CGRect(x: left, y: 40, width: right - left, height: 2)), fill = UIView(frame: CGRect(x: 0, y: 0, width: (right - left) * done, height: 2)); track.backgroundColor = UIColor(white: 0.3, alpha: 1); fill.backgroundColor = .white; track.addSubview(fill); cell.addSubview(track)
    }
    return cell
  }
  private func imageRow(_ item: CPListImageRowItem) -> UIView {
    let cell = UIView(), head = Tappable { item.handler?(item) {} }, l = label(item.text, 14, .semibold); head.accessibilityLabel = item.text; head.frame = CGRect(x: 0, y: 0, width: width, height: 24); l.frame = CGRect(x: 12, y: 3, width: width - 40, height: 20); head.addSubview(l)
    if item.handler != nil { let v = picture(symbol("chevron.right", 11), CGRect(x: width - 28, y: 4, width: 16, height: 16), 0); v.tintColor = Self.gray; head.addSubview(v) }
    cell.addSubview(head)
    func words(_ e: CPListImageRowItemElement) -> String? { (e as? CPListImageRowItemRowElement)?.title ?? (e as? CPListImageRowItemCardElement)?.title ?? (e as? CPListImageRowItemCondensedElement)?.title ?? (e as? CPListImageRowItemImageGridElement)?.title }
    let all: [(UIImage, String?)] = item.elements.isEmpty ? item.gridImages.enumerated().map { ($1, item.imageTitles.indices.contains($0) ? item.imageTitles[$0] : nil) } : item.elements.map { ($0.image, words($0)) }
    for (i, one) in all.prefix(Int((width - 12) / 56)).enumerated() {
      let v = Tappable { item.listImageRowHandler?(item, i) {} }; v.frame = CGRect(x: 12 + CGFloat(i) * 56, y: 25, width: 48, height: 60); v.accessibilityLabel = one.1
      v.addSubview(picture(one.0, CGRect(x: 2, y: 0, width: 44, height: 44))); if let words = one.1 { let l = label(words, 9, .regular, Self.gray); l.textAlignment = .center; l.frame = CGRect(x: -3, y: 46, width: 54, height: 12); v.addSubview(l) }
      cell.addSubview(v)
    }
    return cell
  }
  private func gridButton(_ b: CPGridButton, _ frame: CGRect) -> UIView {
    let v = Tappable { b.press?(b) }, l = label(b.titleVariants.first, 11, .medium); v.frame = frame; v.isEnabled = b.isEnabled; v.alpha = b.isEnabled ? 1 : 0.4; v.accessibilityLabel = b.titleVariants.first; l.textAlignment = .center
    v.addSubview(picture(b.image, CGRect(x: frame.width / 2 - 20, y: 6, width: 40, height: 40), 8)); l.frame = CGRect(x: 2, y: 49, width: frame.width - 4, height: 15); v.addSubview(l); return v
  }
  private func drawGrid(_ t: CPGridTemplate, _ area: CGRect) {
    // Eight buttons at most, in up to two rows.
    let all = t.gridButtons.prefix(8), rows = all.count > 4 ? 2 : 1, columns = rows == 2 ? (all.count + 1) / 2 : max(all.count, 1), w = width / CGFloat(columns), h: CGFloat = 80, y = area.midY - h * CGFloat(rows) / 2
    for (i, b) in all.enumerated() { content.addSubview(gridButton(b, CGRect(x: w * CGFloat(i % columns), y: y + h * CGFloat(i / columns), width: w, height: 68))) }
  }
  private func plate(_ title: String, _ frame: CGRect, _ color: UIColor, _ press: @escaping () -> Void) -> UIView {
    let v = Tappable(press), l = label(title, 14, .semibold); v.frame = frame; v.backgroundColor = color; v.layer.cornerRadius = 8; v.accessibilityLabel = title; l.textAlignment = .center; l.frame = v.bounds.insetBy(dx: 6, dy: 0); v.addSubview(l); return v
  }
  private func drawInformation(_ t: CPInformationTemplate, _ area: CGRect) {
    let actions = Array(t.actions.prefix(3)), bottom = area.maxY - (actions.isEmpty ? 6 : 46), scroll = UIScrollView(frame: CGRect(x: 0, y: area.minY, width: width, height: bottom - area.minY)); content.addSubview(scroll); var x: CGFloat = 12, y: CGFloat = 2
    let isTwo = t.layout == .twoColumn, w = isTwo ? (width - 36) / 2 : width - 24
    for (i, item) in t.items.prefix(10).enumerated() {
      let a = label(item.title, 12, .regular, Self.gray), b = label(item.detail, 15, .medium, lines: 2), h = item.detail == nil ? 0 : ceil(b.sizeThatFits(CGSize(width: w, height: 60)).height); a.frame = CGRect(x: x, y: y, width: w, height: 16); b.frame = CGRect(x: x, y: y + 16, width: w, height: h); scroll.addSubview(a); scroll.addSubview(b)
      if isTwo, i % 2 == 0 { x += w + 12 } else { x = 12; y += h + 24 }
    }
    scroll.contentSize = CGSize(width: width, height: y + 20)
    let each = (width - 24 - 8 * CGFloat(actions.count - 1)) / CGFloat(max(actions.count, 1))
    for (i, b) in actions.enumerated() { content.addSubview(plate(b.title, CGRect(x: 12 + (each + 8) * CGFloat(i), y: area.maxY - 42, width: each, height: 34), b.textStyle == .confirm ? .systemGreen : b.textStyle == .cancel ? .systemRed : Self.plate) { b.press?(b) }) }
  }
  private func drawPlaying(_ t: CPNowPlayingTemplate, _ area: CGRect) {
    let info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:], commands = MPRemoteCommandCenter.shared(), art = (info[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork)?.image(at: CGSize(width: 110, height: 110))
    func number(_ key: String) -> Double { (info[key] as? NSNumber)?.doubleValue ?? info[key] as? Double ?? 0 }
    let left: CGFloat = art == nil ? 16 : 134, w = width - left - 16, y = area.minY
    if let art { content.addSubview(picture(art, CGRect(x: 12, y: y + 4, width: 110, height: 110), 8, .scaleAspectFill)) }
    let title = label(info[MPMediaItemPropertyTitle] as? String ?? "Not Playing", 17, .semibold); title.frame = CGRect(x: left, y: y + 8, width: w, height: 22); content.addSubview(title)
    let by = [info[MPMediaItemPropertyArtist] as? String, info[MPMediaItemPropertyAlbumTitle] as? String].compactMap { $0 }.joined(separator: " — "), artist = Tappable { if t.isAlbumArtistButtonEnabled { t.observers.forEach { $0.nowPlayingTemplateAlbumArtistButtonTapped(t) } } }
    let words = label(by, 13, .regular, Self.gray); artist.frame = CGRect(x: left, y: y + 32, width: w, height: 18); artist.accessibilityLabel = by; words.frame = artist.bounds; artist.addSubview(words); content.addSubview(artist)
    let length = number(MPMediaItemPropertyPlaybackDuration), at = number(MPNowPlayingInfoPropertyElapsedPlaybackTime), track = UIView(frame: CGRect(x: left, y: y + 60, width: w, height: 3)); track.backgroundColor = UIColor(white: 0.3, alpha: 1); track.layer.cornerRadius = 1.5
    if length > 0 {
      let fill = UIView(frame: CGRect(x: 0, y: 0, width: w * min(max(at / length, 0), 1), height: 3)); fill.backgroundColor = .white; fill.layer.cornerRadius = 1.5; track.addSubview(fill); content.addSubview(track)
      func clock(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
      let a = label(clock(at), 10, .regular, Self.gray), b = label("-" + clock(max(length - at, 0)), 10, .regular, Self.gray); b.textAlignment = .right; a.frame = CGRect(x: left, y: y + 65, width: 60, height: 14); b.frame = CGRect(x: left + w - 60, y: y + 65, width: 60, height: 14); content.addSubview(a); content.addSubview(b)
    }
    let isPlaying = number(MPNowPlayingInfoPropertyPlaybackRate) > 0, skips = commands.skipForwardCommand.isEnabled && !commands.skipForwardCommand.preferredIntervals.isEmpty
    let keys: [(String, String, MPRemoteCommand)] = [skips ? ("gobackward", "Skip Back", commands.skipBackwardCommand) : ("backward.fill", "Previous", commands.previousTrackCommand), isPlaying ? ("pause.fill", "Pause", commands.pauseCommand) : ("play.fill", "Play", commands.playCommand), skips ? ("goforward", "Skip Forward", commands.skipForwardCommand) : ("forward.fill", "Next", commands.nextTrackCommand)]
    for (i, key) in keys.enumerated() {
      let v = Tappable { key.2._simPress() }; v.accessibilityLabel = key.1; v.frame = CGRect(x: left + w / 2 - 75 + CGFloat(i) * 50, y: y + 78, width: 50, height: 36); v.addSubview(picture(symbol(key.0, i == 1 ? 24 : 18), v.bounds, 0, .center)); content.addSubview(v)
    }
    let buttons = t.nowPlayingButtons, step = (width - 24) / CGFloat(max(buttons.count, 1))
    for (i, b) in buttons.enumerated() {
      let name = b is CPNowPlayingShuffleButton ? "shuffle" : b is CPNowPlayingRepeatButton ? "repeat" : b is CPNowPlayingAddToLibraryButton ? "plus" : b is CPNowPlayingMoreButton ? "ellipsis" : "gauge.with.needle", v = Tappable { b.press?(b) }
      v.frame = CGRect(x: 12 + step * CGFloat(i), y: area.maxY - 72, width: step, height: 32); v.isEnabled = b.isEnabled; v.alpha = b.isEnabled ? 1 : 0.4
      if b is CPNowPlayingPlaybackRateButton { let rate = number(MPNowPlayingInfoPropertyDefaultPlaybackRate), l = label("\((rate == 0 ? 1 : rate).formatted())×", 14, .semibold); l.textAlignment = .center; l.frame = v.bounds; v.addSubview(l) }
      else { let p = picture((b as? CPNowPlayingImageButton)?.image?.withRenderingMode(.alwaysTemplate) ?? symbol(name, 15), v.bounds.insetBy(dx: 0, dy: 6), 0); p.tintColor = b.isSelected ? .systemBlue : .white; v.addSubview(p) }
      content.addSubview(v)
    }
    if t.isUpNextButtonEnabled { content.addSubview(plate(t.upNextTitle, CGRect(x: 12, y: area.maxY - 36, width: width - 24, height: 28), Self.plate) { t.observers.forEach { $0.nowPlayingTemplateUpNextButtonTapped(t) } }) }
  }
  private func drawAlert(_ t: CPTemplate) {
    let shade = UIView(frame: content.bounds); shade.backgroundColor = UIColor(white: 0, alpha: 0.75); content.addSubview(shade)
    let sheet = t as? CPActionSheetTemplate, title = (t as? CPAlertTemplate)?.titleVariants.first ?? sheet?.title, actions = (t as? CPAlertTemplate)?.actions ?? sheet?.actions ?? []
    let h = 36 * CGFloat(actions.count) + 8; var y = (content.bounds.height - h - 62) / 2
    let a = label(title, 17, .semibold, lines: 2), b = label(sheet?.message, 12, .regular, Self.gray, lines: 2); a.textAlignment = .center; b.textAlignment = .center; a.frame = CGRect(x: 20, y: y, width: width - 40, height: 40); y += 40; content.addSubview(a)
    if sheet?.message != nil { b.frame = CGRect(x: 20, y: y - 6, width: width - 40, height: 30); y += 24; content.addSubview(b) }
    for action in actions {
      content.addSubview(plate(action.title, CGRect(x: 50, y: y + 6, width: width - 100, height: 30), action.color ?? (action.style == .destructive ? .systemRed : action.style == .cancel ? Self.plate : UIColor(white: 0.28, alpha: 1))) { [self] in if sheet != nil { car.dismissTemplate(animated: true) }; action.handler(action) }); y += 36
    }
  }
}
#if SIM_OBJC_RUNTIME
private func _new(_ type: AnyClass) -> AnyObject? { (type as? NSObject.Type)?.init() }
#endif

extension UISceneSession.Role {
  /// The role of the scene that an app shows in a car
  public static let carTemplateApplication = UISceneSession.Role(rawValue: "CPTemplateApplicationSceneSessionRoleApplication")
}
