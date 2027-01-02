import UIKit

@preconcurrency @MainActor public protocol PKToolPickerObserver: NSObjectProtocol {
  func toolPickerSelectedToolItemDidChange(_ toolPicker: PKToolPicker)
  func toolPickerSelectedToolDidChange(_ toolPicker: PKToolPicker)
  func toolPickerIsRulerActiveDidChange(_ toolPicker: PKToolPicker)
  func toolPickerVisibilityDidChange(_ toolPicker: PKToolPicker)
  func toolPickerFramesObscuredDidChange(_ toolPicker: PKToolPicker)
}
extension PKToolPickerObserver {
  public func toolPickerSelectedToolItemDidChange(_ toolPicker: PKToolPicker) {}
  public func toolPickerSelectedToolDidChange(_ toolPicker: PKToolPicker) {}
  public func toolPickerIsRulerActiveDidChange(_ toolPicker: PKToolPicker) {}
  public func toolPickerVisibilityDidChange(_ toolPicker: PKToolPicker) {}
  public func toolPickerFramesObscuredDidChange(_ toolPicker: PKToolPicker) {}
}
extension PKCanvasView: PKToolPickerObserver {
  public func toolPickerSelectedToolDidChange(_ toolPicker: PKToolPicker) { tool = toolPicker.selectedTool }
  public func toolPickerIsRulerActiveDidChange(_ toolPicker: PKToolPicker) { isRulerActive = toolPicker.isRulerActive }
}

// MARK: Which picker a responder shows

public enum PKToolPickerVisibility: Int, Sendable { case inherited = 0, visible, hidden }
/// The picker that shows while a responder has the keyboard's attention
@preconcurrency @MainActor open class PKResponderState: NSObject, @unchecked Sendable {
  private weak var responder: UIResponder?
  fileprivate static var all: [PKResponderState] = []
  fileprivate static func of(_ responder: UIResponder) -> PKResponderState { all.removeAll { $0.responder == nil }; if let old = all.first(where: { $0.responder === responder }) { return old }; let new = PKResponderState(); new.responder = responder; all.append(new); return new }
  open var activeToolPicker: PKToolPicker? { didSet { if let responder, oldValue !== activeToolPicker { oldValue?.forget(responder) }; apply() } }
  open var toolPickerVisibility: PKToolPickerVisibility = .inherited { didSet { apply() } }
  private func apply() { guard let responder, let activeToolPicker else { return }; if toolPickerVisibility == .inherited { activeToolPicker.forget(responder) } else { activeToolPicker.setVisible(toolPickerVisibility == .visible, forFirstResponder: responder) } }
}
extension UIResponder { public var pencilKitResponderState: PKResponderState { .of(self) } }

// MARK: Items

@preconcurrency @MainActor open class PKToolPickerItem: NSObject, @unchecked Sendable {
  public let identifier: String
  init(_ identifier: String) { self.identifier = identifier }
  open var tool: (any PKTool)? { nil }
  var color: UIColor? { get { nil } set {} }
  var width: CGFloat? { get { nil } set {} }
  var range: ClosedRange<CGFloat>? { nil }
  var label: String { "" }
}
@preconcurrency @MainActor open class PKToolPickerInkingItem: PKToolPickerItem, @unchecked Sendable {
  open var inkingTool: PKInkingTool
  open var allowsColorSelection = true
  public init(type: PKInkingTool.InkType, color: UIColor = .black, width: CGFloat? = nil, azimuth: CGFloat? = nil, identifier: String? = nil) { inkingTool = PKInkingTool(type, color: color, width: width, azimuth: azimuth ?? 0); super.init(identifier ?? type.rawValue) }
  open override var tool: (any PKTool)? { inkingTool }
  override var color: UIColor? { get { allowsColorSelection ? inkingTool.color : nil } set { if let newValue { inkingTool.color = newValue } } }
  override var width: CGFloat? { get { inkingTool.width } set { if let newValue { inkingTool.width = newValue } } }
  override var range: ClosedRange<CGFloat>? { inkingTool.inkType.validWidthRange }
  override var label: String { switch inkingTool.inkType { case .pen: "Pen"; case .pencil: "Pencil"; case .marker: "Marker"; case .monoline: "Monoline"; case .fountainPen: "Fountain Pen"; case .watercolor: "Watercolor Brush"; case .crayon: "Crayon"; case .reed: "Reed Pen" } }
}
@preconcurrency @MainActor open class PKToolPickerEraserItem: PKToolPickerItem, @unchecked Sendable {
  open var eraserTool: PKEraserTool
  public init(type: PKEraserTool.EraserType) { eraserTool = PKEraserTool(type); super.init("com.apple.eraser") }
  public init(type: PKEraserTool.EraserType, width: CGFloat) { eraserTool = PKEraserTool(type, width: width); super.init("com.apple.eraser") }
  open override var tool: (any PKTool)? { eraserTool }
  override var width: CGFloat? { get { eraserTool.eraserType == .vector ? nil : eraserTool.width } set { if let newValue { eraserTool.width = newValue } } }
  override var range: ClosedRange<CGFloat>? { eraserTool.eraserType == .vector ? nil : 5...80 }
  override var label: String { "Eraser" }
}
@preconcurrency @MainActor open class PKToolPickerLassoItem: PKToolPickerItem, @unchecked Sendable { public init() { super.init("com.apple.lasso") }; public let lassoTool = PKLassoTool(); open override var tool: (any PKTool)? { lassoTool }; override var label: String { "Lasso" } }
@preconcurrency @MainActor open class PKToolPickerRulerItem: PKToolPickerItem, @unchecked Sendable { public init() { super.init("com.apple.ruler") }; override var label: String { "Ruler" } }
/// Writes text by hand, with an Apple Pencil
@preconcurrency @MainActor open class PKToolPickerScribbleItem: PKToolPickerItem, @unchecked Sendable { public init() { super.init("com.apple.handwriting") }; override var label: String { "Scribble" } }
@preconcurrency @MainActor open class PKToolPickerCustomItem: PKToolPickerItem, @unchecked Sendable {
  @MainActor public struct Configuration {
    public var identifier: String, name: String, defaultColor = UIColor.black, allowsColorSelection = true, defaultWidth: CGFloat = 1, widthVariants: [CGFloat: UIImage] = [:]
    public var imageProvider: ((PKToolPickerCustomItem) -> UIImage)?, viewControllerProvider: ((PKToolPickerCustomItem) -> UIViewController)?
    public init(identifier: String, name: String) { self.identifier = identifier; self.name = name }
  }
  public let configuration: Configuration
  private var ink: UIColor, wide: CGFloat
  open var allowsColorSelection: Bool
  public init(configuration: Configuration) { self.configuration = configuration; ink = configuration.defaultColor; wide = configuration.defaultWidth; allowsColorSelection = configuration.allowsColorSelection; super.init(configuration.identifier) }
  public override var color: UIColor? { get { ink } set { if let newValue { ink = newValue; reloadImage() } } }
  public override var width: CGFloat? { get { wide } set { if let newValue { wide = newValue; reloadImage() } } }
  override var range: ClosedRange<CGFloat>? { let all = configuration.widthVariants.keys; return all.isEmpty ? nil : all.min()!...all.max()! }
  override var label: String { configuration.name }
  open func reloadImage() { PKToolPicker.refresh() }
}

// MARK: Picker

/// Shows while the responder that it belongs to has the keyboard's attention, at the bottom of that responder's window
@preconcurrency @MainActor open class PKToolPicker: NSObject, @unchecked Sendable {
  private static var all: [Weak] = []
  private struct Weak { weak var picker: PKToolPicker? }
  private struct Wish { weak var responder: UIResponder?; var shows: Bool }
  private static var shared: [(window: () -> UIWindow?, picker: PKToolPicker)] = []
  public static func shared(for window: UIWindow) -> PKToolPicker? { shared.removeAll { $0.window() == nil }; if let old = shared.first(where: { $0.window() === window }) { return old.picker }; let new = PKToolPicker(); shared.append(({ [weak window] in window }, new)); return new }
  public static var defaultToolItems: [PKToolPickerItem] { [PKToolPickerInkingItem(type: .pen), PKToolPickerInkingItem(type: .monoline), PKToolPickerInkingItem(type: .marker, color: .systemYellow.withAlphaComponent(0.8)), PKToolPickerEraserItem(type: .vector), PKToolPickerLassoItem(), PKToolPickerRulerItem(), PKToolPickerInkingItem(type: .pencil, color: .systemBlue.withAlphaComponent(0.5)), PKToolPickerInkingItem(type: .crayon), PKToolPickerInkingItem(type: .fountainPen), PKToolPickerInkingItem(type: .watercolor)] }

  public let toolItems: [PKToolPickerItem]
  private var chosen: PKToolPickerItem, wishes: [Wish] = [], observers: [() -> (any PKToolPickerObserver)?] = [], panel: Panel?
  public override convenience init() { self.init(toolItems: Self.defaultToolItems) }
  public init(toolItems: [PKToolPickerItem]) {
    let items = toolItems.isEmpty ? Self.defaultToolItems : toolItems; self.toolItems = items; chosen = items.first { !($0 is PKToolPickerRulerItem) } ?? items[0]; super.init(); _ = Self.following; Self.all.removeAll { $0.picker == nil }; Self.all.append(Weak(picker: self))
  }
  private func tell(_ what: (any PKToolPickerObserver) -> Void) { for one in observers.compactMap({ $0() }) { what(one) } }
  open func addObserver(_ observer: any PKToolPickerObserver) { observers.removeAll { $0() == nil || $0() === observer }; observers.append { [weak observer] in observer } }
  open func removeObserver(_ observer: any PKToolPickerObserver) { observers.removeAll { $0() == nil || $0() === observer } }

  open var selectedToolItem: PKToolPickerItem { get { chosen } set { guard toolItems.contains(where: { $0 === newValue }) else { return }; let isNew = chosen !== newValue; chosen = newValue; if isNew { tell { $0.toolPickerSelectedToolItemDidChange(self) } }; changed() } }
  open var selectedToolItemIdentifier: String { get { chosen.identifier } set { if let item = toolItems.first(where: { $0.identifier == newValue }) { selectedToolItem = item } } }
  open var selectedTool: any PKTool {
    get { chosen.tool ?? PKInkingTool(.pen) }
    set {
      if let ink = newValue as? PKInkingTool, let item = toolItems.first(where: { ($0 as? PKToolPickerInkingItem)?.inkingTool.inkType == ink.inkType }) as? PKToolPickerInkingItem { item.inkingTool = ink; selectedToolItem = item }
      else if let eraser = newValue as? PKEraserTool, let item = toolItems.first(where: { $0 is PKToolPickerEraserItem }) as? PKToolPickerEraserItem { item.eraserTool = eraser; selectedToolItem = item }
      else if newValue is PKLassoTool, let item = toolItems.first(where: { $0 is PKToolPickerLassoItem }) { selectedToolItem = item }
    }
  }
  open var isRulerActive = false { didSet { if isRulerActive != oldValue { panel?.fill(); tell { $0.toolPickerIsRulerActiveDidChange(self) } } } }
  fileprivate func changed() { save(); panel?.fill(); tell { $0.toolPickerSelectedToolDidChange(self) } }
  open var colorUserInterfaceStyle = UIUserInterfaceStyle.unspecified
  open var overrideUserInterfaceStyle = UIUserInterfaceStyle.unspecified { didSet { panel?.overrideUserInterfaceStyle = overrideUserInterfaceStyle } }
  open var showsDrawingPolicyControls = true
  open var maximumSupportedContentVersion = PKContentVersion.latest
  open var colorMaximumLinearExposure: CGFloat = 1
  /// None shows unless the app asks for it, as on Apple's simulator.
  open var prefersDismissControlVisible = false { didSet { panel?.fill() } }
  open var accessoryItem: UIBarButtonItem? { didSet { panel?.fill() } }

  /// The tool, its color and width are kept under this name
  open var stateAutosaveName: String? { didSet {
    guard let stateAutosaveName, let old = UserDefaults.standard.dictionary(forKey: "PKToolPicker." + stateAutosaveName) else { return }
    for item in toolItems { if let state = old[item.identifier] as? [Double], state.count == 5 { item.color = UIColor(red: state[0], green: state[1], blue: state[2], alpha: state[3]); if state[4] > 0 { item.width = state[4] } } }; if let name = old["selected"] as? String { selectedToolItemIdentifier = name }
  } }
  private func save() {
    guard let stateAutosaveName else { return }; var state: [String: Any] = ["selected": chosen.identifier]
    for item in toolItems { guard let color = item.color else { continue }; var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; color.getRed(&r, green: &g, blue: &b, alpha: &a); state[item.identifier] = [r, g, b, a, item.width ?? 0].map { Double($0) } }; UserDefaults.standard.set(state, forKey: "PKToolPicker." + stateAutosaveName)
  }

  // MARK: Showing

  open func setVisible(_ visible: Bool, forFirstResponder responder: UIResponder) { wishes.removeAll { $0.responder == nil || $0.responder === responder }; wishes.append(Wish(responder: responder, shows: visible)); update() }
  fileprivate func forget(_ responder: UIResponder) { wishes.removeAll { $0.responder == nil || $0.responder === responder }; update() }
  open private(set) var isVisible = false
  /// Any view or page may have a picker, not only a canvas
  private static let following: Void = { NotificationCenter.default.addObserver(forName: Notification.Name("SIMFirstResponderDidChange"), object: nil, queue: nil) { _ in DispatchQueue.main.async { refresh() } } }()
  public static func _refresh() { refresh() }
  static func refresh() { for one in all { one.picker?.update(); one.picker?.panel?.fill() } }
  private func update() {
    let owner = wishes.first { $0.shows && $0.responder?.isFirstResponder == true }?.responder, window = (owner as? UIView)?.window ?? (owner as? UIViewController)?.view.window, shows = window != nil
    if let window, panel?.superview !== window { panel?.removeFromSuperview(); let new = Panel(self); new.overrideUserInterfaceStyle = overrideUserInterfaceStyle; panel = new; window.addSubview(new); new.place() } else if !shows { panel?.removeFromSuperview(); panel = nil }
    panel?.owner = owner; guard shows != isVisible else { return }; isVisible = shows; tell { $0.toolPickerVisibilityDidChange(self) }; tell { $0.toolPickerFramesObscuredDidChange(self) }
  }
  fileprivate func close() { for i in wishes.indices where wishes[i].responder === panel?.owner { wishes[i].shows = false }; update() }
  /// Nothing in a wide window, where the tools float above the page
  open func frameObscured(in view: UIView) -> CGRect { guard let panel, !panel.floats, let window = panel.window, window === view.window || window === view else { return .null }; return view.convert(panel.frame, from: window).intersection(view.bounds) }
}

/// The tools and their colors. In a wide window a bar that floats above the page, with undo and redo; on a phone a shelf along the
/// bottom. iOS 26 folds the shelf into a round button with the tool in use. Places as in test-apps/24-pad-uikit, page `tools`.
@MainActor private final class Panel: UIView {
  unowned let picker: PKToolPicker; weak var owner: UIResponder?
  private var widths = false, filled = CGSize.zero, isFolded = true
  private let row = UIScrollView(), back = UIView()
  var floats: Bool { traitCollection.userInterfaceIdiom == .pad && (superview?.bounds.width ?? 0) >= 600 }
  private var isButton: Bool { (Int(UIDevice.current.systemVersion.prefix { $0 != "." }) ?? 26) >= 26 && isFolded && !floats }
  init(_ picker: PKToolPicker) {
    self.picker = picker; super.init(frame: .zero)
    back.backgroundColor = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.17, alpha: 1) : UIColor(red: 245 / 255, green: 246 / 255, blue: 244 / 255, alpha: 1) }
    layer.shadowRadius = 30; layer.shadowOffset = CGSize(width: 0, height: 4); row.showsHorizontalScrollIndicator = false; accessibilityIdentifier = "PKToolPicker"
  }
  required init?(coder: NSCoder) { nil }
  func place() {
    guard let window = superview else { return }
    let all = window.bounds, safe = window.safeAreaInsets.bottom; filled = all.size
    if floats { let wide = min(700, all.width - 32); frame = CGRect(x: (all.width - wide) / 2, y: all.height - max(safe - 5, 15) - 107.5, width: wide, height: 107.5) }
    else if isButton { frame = CGRect(x: 20, y: all.height - 100, width: 80, height: 80) }
    else { frame = CGRect(x: 0, y: all.height - safe - 75, width: all.width, height: safe + 75) }
    let round: CGFloat = floats ? 53.75 : isButton ? 40 : 0
    back.frame = bounds; back.layer.cornerRadius = round; back.layer.cornerCurve = .continuous; back.clipsToBounds = true; back.layer.borderWidth = isButton ? 1 / window.traitCollection.displayScale : 0; back.layer.borderColor = UIColor.systemGray2.cgColor
    layer.shadowPath = round > 0 ? UIBezierPath(roundedRect: bounds, cornerRadius: round).cgPath : nil; layer.shadowOpacity = floats ? 0.25 : isButton ? 0.1 : 0
    fill()
  }
  override func layoutSubviews() { super.layoutSubviews(); if let superview, filled != superview.bounds.size { place() } }
  private func button(_ symbol: String, _ label: String, _ frame: CGRect, _ work: @escaping () -> Void) -> UIButton {
    let new = UIButton(type: .system, primaryAction: UIAction { _ in work() }); new.setTitle(nil, for: .normal)
    new.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 15, weight: .semibold)), for: .normal)
    new.tintColor = .systemGray; new.backgroundColor = .systemFill.withAlphaComponent(0.1); new.layer.cornerRadius = frame.height / 2; new.accessibilityLabel = label; new.frame = frame; addSubview(new); return new
  }
  func fill() {
    guard superview != nil else { return }
    subviews.forEach { $0.removeFromSuperview() }; row.subviews.forEach { $0.removeFromSuperview() }; addSubview(back)
    let floats = floats, current = picker.selectedToolItem, scale: CGFloat = floats ? 1 : 34 / 40.5
    if isButton {
      let new = UIButton(primaryAction: UIAction { [weak self] _ in self?.isFolded = false; self?.place() }); new.frame = CGRect(x: 21.5, y: 15, width: 37, height: 65); new.accessibilityLabel = current.label; new.clipsToBounds = true
      let art = Art(current); art.frame = CGRect(x: 0, y: 2, width: 37, height: 104.5); new.addSubview(art); addSubview(new); return
    }
    var ends: CGFloat = bounds.width - (floats ? 54.5 : 20)
    if floats {
      let grip = UIView(frame: CGRect(x: bounds.width / 2 - 17.5, y: 6, width: 35, height: 5)); grip.backgroundColor = .systemFill.withAlphaComponent(0.1); grip.layer.cornerRadius = 2.5; addSubview(grip)
      let undo = owner?.undoManager, back = button("arrow.uturn.backward", "Undo", CGRect(x: 22.5, y: 38.5, width: 32, height: 32)) { [weak self] in undo?.undo(); self?.fill() }, again = button("arrow.uturn.forward", "Redo", CGRect(x: 65, y: 38.5, width: 32, height: 32)) { [weak self] in undo?.redo(); self?.fill() }; back.isEnabled = undo?.canUndo == true; again.isEnabled = undo?.canRedo == true; for one in [back, again] where !one.isEnabled { one.imageView?.alpha = 0.35 }
    } else { let line = UIView(frame: CGRect(x: 0, y: 75, width: bounds.width, height: 1)); line.backgroundColor = .systemGray3; addSubview(line) }
    // At the right end, if the app wants them
    if picker.prefersDismissControlVisible { _ = button("checkmark", "Done", CGRect(x: ends, y: floats ? 38.5 : 24, width: 32, height: 32)) { [weak self] in self?.picker.close() }; ends -= 42.5 }
    if let item = picker.accessoryItem {
      let new = button("ellipsis", item.title ?? item.accessibilityLabel ?? "More", CGRect(x: ends, y: floats ? 38.5 : 24, width: 32, height: 32)) { [weak item] in guard let item else { return }; if let action = item.primaryAction { UIButton(primaryAction: action).sendActions(for: .primaryActionTriggered) } else if let action = item.action { UIApplication.shared.sendAction(action, to: item.target, from: item, for: nil) } }
      if let image = item.image { new.setImage(image, for: .normal) }; if let menu = item.menu { new.menu = menu; new.showsMenuAsPrimaryAction = item.primaryAction == nil }; new.isEnabled = item.isEnabled; ends -= 42.5
      new.layer.name = "SIMBarItem .\(item.hash)"  // where a popover from it points to
    }
    else if floats, !picker.prefersDismissControlVisible { _ = button("ellipsis", "More", CGRect(x: ends, y: 38.5, width: 32, height: 32)) {} ; ends -= 42.5 }
    let colors: CGFloat = floats ? ends - 96.5 : ends - 48
    row.frame = CGRect(x: floats ? 113 : 0, y: 0, width: colors - (floats ? 148.5 : 15), height: floats ? 107.5 : 75); addSubview(row); var x: CGFloat = floats ? 11.5 : 40.667
    if widths, let range = current.range {
      for i in 0..<5 { let part = CGFloat(i) / 4, wide = range.lowerBound + (range.upperBound - range.lowerBound) * part * part, dot = 5 + CGFloat(i) * 5, new = UIButton(primaryAction: UIAction { [weak self] _ in current.width = wide; self?.widths = false; self?.picker.changed() }); new.frame = CGRect(x: x, y: row.bounds.height / 2 - 25, width: 50, height: 50); new.accessibilityLabel = "Width \(i + 1)"; let ball = UIView(frame: CGRect(x: 25 - dot / 2, y: 25 - dot / 2, width: dot, height: dot)); ball.layer.cornerRadius = dot / 2; ball.backgroundColor = .label; ball.isUserInteractionEnabled = false; new.addSubview(ball); row.addSubview(new); x += 54 }
    } else {
      for item in picker.toolItems {
        let on = item === current || item is PKToolPickerRulerItem && picker.isRulerActive, new = UIButton(primaryAction: UIAction { [weak self] _ in guard let self else { return }; if item is PKToolPickerRulerItem { picker.isRulerActive.toggle() } else if item === current { widths = item.range != nil; fill() } else { picker.selectedToolItem = item } })
        new.frame = CGRect(x: x, y: floats ? 17.5 : 5, width: 40.5 * scale, height: floats ? 90 : 70); new.accessibilityLabel = item.label; new.isSelected = on; if on { new.accessibilityTraits.insert(.selected) }
        let art = Art(item); art.frame = CGRect(x: 0, y: on ? 0 : floats ? 17.5 : 10, width: 40.5 * scale, height: 114.5 * scale); art.isUserInteractionEnabled = false; new.addSubview(art); new.clipsToBounds = true; row.addSubview(new); x += floats ? 53.5 : 41
      }
    }
    row.contentSize = CGSize(width: x + 8, height: row.bounds.height); guard let color = current.color else { return }
    guard floats else { addWell(CGRect(x: colors, y: 26, width: 28, height: 28), color); return }
    for (i, (name, one)) in [("Black", UIColor.black), ("Blue", Self.color(21, 126, 251)), ("Green", Self.color(83, 215, 105)), ("Yellow", Self.color(254, 208, 48)), ("Red", Self.color(252, 49, 66))].enumerated() {
      let new = UIButton(primaryAction: UIAction { [weak self] _ in current.color = one.withAlphaComponent(color.cgColor.alpha); self?.picker.changed() }), same = one.resolvedColor(with: traitCollection) == color.withAlphaComponent(1).resolvedColor(with: traitCollection)
      new.frame = CGRect(x: colors + CGFloat(i % 3) * 42.5, y: i < 3 ? 17 : 58.5, width: 31, height: 31); new.backgroundColor = PKInkingTool.convertColor(one, from: .light, to: traitCollection.userInterfaceStyle); new.layer.cornerRadius = 15.5; new.accessibilityLabel = name
      if same { let ring = UIView(frame: new.bounds.insetBy(dx: 3, dy: 3)); ring.layer.cornerRadius = 12.5; ring.layer.borderWidth = 2; ring.layer.borderColor = back.backgroundColor?.resolvedColor(with: traitCollection).cgColor; ring.isUserInteractionEnabled = false; new.addSubview(ring) }; addSubview(new)
    }
    let place = CGRect(x: colors + 85, y: 58.5, width: 31, height: 31), wheel = CAGradientLayer(), middle = CAGradientLayer(), cover = UIView(frame: place); addWell(place, color)
    // A wheel of all colors covers the well. From the right: red, magenta, blue, cyan, green, yellow, orange
    wheel.type = .conic; wheel.startPoint = CGPoint(x: 0.5, y: 0.5); wheel.endPoint = CGPoint(x: 1, y: 0.5)
    wheel.colors = [(231, 62, 64), (197, 70, 210), (106, 61, 231), (70, 160, 235), (78, 230, 120), (150, 230, 80), (231, 222, 70), (235, 150, 60), (231, 62, 64)].map { Self.color($0.0, $0.1, $0.2).cgColor }
    middle.type = .radial; middle.startPoint = CGPoint(x: 0.5, y: 0.5); middle.endPoint = CGPoint(x: 1, y: 1); middle.colors = [UIColor(white: 1, alpha: 0.85).cgColor, UIColor(white: 1, alpha: 0).cgColor]
    for one in [wheel, middle] { one.frame = cover.bounds; cover.layer.addSublayer(one) }
    cover.layer.cornerRadius = 15.5; cover.clipsToBounds = true; cover.isUserInteractionEnabled = false; addSubview(cover)
  }
  private static func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
  private func addWell(_ place: CGRect, _ color: UIColor) { let well = UIColorWell(frame: place); well.accessibilityLabel = "Color picker"; well.selectedColor = color; well.addAction(UIAction { [weak self, weak well] _ in if let new = well?.selectedColor { self?.picker.selectedToolItem.color = new; self?.picker.changed() } }, for: .valueChanged); addSubview(well) }
}
/// A simple picture of a tool, tip up, in a space of 40.5 by 114.5
@MainActor private final class Art: UIView {
  let item: PKToolPickerItem
  init(_ item: PKToolPickerItem) { self.item = item; super.init(frame: .zero); isOpaque = false; backgroundColor = .clear; isUserInteractionEnabled = false }
  required init?(coder: NSCoder) { nil }
  override func draw(_ rect: CGRect) {
    if let custom = item as? PKToolPickerCustomItem, let make = custom.configuration.imageProvider { make(custom).draw(in: CGRect(x: 0, y: 0, width: bounds.width, height: bounds.width * 1.8)); return }
    guard let context = UIGraphicsGetCurrentContext() else { return }
    context.scaleBy(x: bounds.width / 40.5, y: bounds.width / 40.5)
    let light = UIColor(white: 0.97, alpha: 1), shade = UIColor(white: 0.84, alpha: 1), gray = UIColor(white: 0.55, alpha: 1)
    // Half the width at each height, from the top down
    func shape(_ half: [(y: CGFloat, w: CGFloat)], _ color: UIColor) { let path = UIBezierPath(); for (i, p) in half.enumerated() { let to = CGPoint(x: 20.25 - p.w, y: p.y); if i == 0 { path.move(to: to) } else { path.addLine(to: to) } }; for p in half.reversed() { path.addLine(to: CGPoint(x: 20.25 + p.w, y: p.y)) }; path.close(); color.setFill(); path.fill() }
    func body(_ half: [(y: CGFloat, w: CGFloat)]) { shape(half + [(115, half.last!.w)], shade); shape((half + [(115, half.last!.w)]).map { ($0.y, max($0.w - 1.6, 0.4)) }, light) }
    func band(_ y: CGFloat, _ high: CGFloat, _ color: UIColor, _ half: CGFloat = 9.75) { color.setFill(); UIBezierPath(rect: CGRect(x: 20.25 - half, y: y, width: half * 2, height: high)).fill() }
    let chosen = item.color ?? .gray, color = PKInkingTool.convertColor(chosen.withAlphaComponent(1), from: .light, to: traitCollection.userInterfaceStyle), alpha = chosen.cgColor.alpha
    switch item {
    case is PKToolPickerEraserItem:
      body([(14, 9.5)]); UIColor(red: 0.95, green: 0.6, blue: 0.6, alpha: 1).setFill(); UIBezierPath(roundedRect: CGRect(x: 10.75, y: 0, width: 19, height: 17.5), cornerRadius: 4).fill(); band(13, 4.5, UIColor(red: 0.95, green: 0.6, blue: 0.6, alpha: 1), 9.5); band(34, 0.5, shade, 9.5)
    case is PKToolPickerLassoItem:
      body([(35, 9.75)]); shape([(0, 0.6), (35, 9.75)], light); context.saveGState(); let cone = UIBezierPath(); cone.move(to: CGPoint(x: 20.25, y: 0)); cone.addLine(to: CGPoint(x: 30, y: 35)); cone.addLine(to: CGPoint(x: 10.5, y: 35)); cone.close(); cone.addClip()
      UIColor(white: 0.74, alpha: 1).setStroke(); for y in stride(from: CGFloat(4), to: 50, by: 7) { let line = UIBezierPath(); line.move(to: CGPoint(x: 8, y: y + 7)); line.addLine(to: CGPoint(x: 32, y: y - 7)); line.lineWidth = 2.6; line.stroke() }; context.restoreGState()
    case is PKToolPickerRulerItem:
      band(0, 115, shade, 16.25); band(0.5, 115, light, 15.75); band(2, 115, UIColor(white: 0.94, alpha: 1), 4)
      for i in 0..<15 { let y = 1.5 + CGFloat(i) * 4.65; gray.setFill(); UIBezierPath(rect: CGRect(x: 5, y: y, width: i % 5 == 0 ? 9 : 3.5, height: 0.8)).fill() }
    default:
      var line: CGFloat = 42, high: CGFloat = 2, number: CGFloat = 0
      switch (item as? PKToolPickerInkingItem)?.inkingTool.inkType {
      case .monoline: body([(35, 9.75)]); body([(17, 8.5), (35, 8.5)]); band(35, 80, light, 9); body([(12, 6), (17, 6)]); band(17, 18, light, 7.5); band(4, 8, gray, 1); band(0, 5, color, 1); line = 49; high = 2.5
      case .marker: body([(11, 5), (22, 5.5), (41, 9.75)]); let tip = UIBezierPath(); tip.move(to: CGPoint(x: 15.25, y: 4)); tip.addLine(to: CGPoint(x: 25.25, y: 0)); tip.addLine(to: CGPoint(x: 25.25, y: 11)); tip.addLine(to: CGPoint(x: 15.25, y: 11)); tip.close(); color.setFill(); tip.fill(); line = 41.5; high = 8.5; number = 59
      case .crayon: body([(12, 6.5), (26, 9.75)]); shape([(0, 3.5), (12, 6.5)], color); high = 5.5
      case .fountainPen, .reed: body([(30, 5), (42, 9.75)]); shape([(0, 0.4), (14, 5), (30, 4)], gray); band(8, 14, light, 0.5); line = 51.5; high = 4
      case .watercolor: body([(34, 6), (46, 9.75)]); shape([(0, 0.5), (10, 4), (24, 5.5), (34, 5)], color); line = 51.5; high = 5.5
      case .pencil: body([(12, 3), (42, 9.75)]); shape([(0, 0.5), (12, 3)], color); number = 59
      default: body([(8.5, 2.6), (40, 9.75)]); shape([(0, 1), (8.5, 2.6)], color); line = 41.5; high = 3.5
      }
      band(line, high, color)
      if alpha < 0.995 { let text = NSAttributedString(string: "\(Int((alpha * 100).rounded()))", attributes: [.font: UIFont.systemFont(ofSize: 7, weight: .semibold), .foregroundColor: gray]), size = text.size(); text.draw(at: CGPoint(x: 20.25 - size.width / 2, y: max(number, 59))) }
    }
  }
}
