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
@preconcurrency @MainActor open class PKResponderState: NSObject {
  private weak var responder: UIResponder?
  fileprivate static var all: [PKResponderState] = []
  fileprivate static func of(_ responder: UIResponder) -> PKResponderState { all.removeAll { $0.responder == nil }; if let old = all.first(where: { $0.responder === responder }) { return old }; let new = PKResponderState(); new.responder = responder; all.append(new); return new }
  open var activeToolPicker: PKToolPicker? { didSet { if let responder, oldValue !== activeToolPicker { oldValue?.forget(responder) }; apply() } }
  open var toolPickerVisibility: PKToolPickerVisibility = .inherited { didSet { apply() } }
  private func apply() { guard let responder, let activeToolPicker else { return }; if toolPickerVisibility == .inherited { activeToolPicker.forget(responder) } else { activeToolPicker.setVisible(toolPickerVisibility == .visible, forFirstResponder: responder) } }
}
extension UIResponder { public var pencilKitResponderState: PKResponderState { .of(self) } }

// MARK: Items

@preconcurrency @MainActor open class PKToolPickerItem: NSObject {
  public let identifier: String
  init(_ identifier: String) { self.identifier = identifier }
  open var tool: (any PKTool)? { nil }
  var color: UIColor? { get { nil } set {} }
  var width: CGFloat? { get { nil } set {} }
  var range: ClosedRange<CGFloat>? { nil }
  var label: String { "" }
}
@preconcurrency @MainActor open class PKToolPickerInkingItem: PKToolPickerItem {
  open var inkingTool: PKInkingTool
  open var allowsColorSelection = true
  public init(type: PKInkingTool.InkType, color: UIColor = .black, width: CGFloat? = nil, azimuth: CGFloat? = nil, identifier: String? = nil) { inkingTool = PKInkingTool(type, color: color, width: width, azimuth: azimuth ?? 0); super.init(identifier ?? type.rawValue) }
  open override var tool: (any PKTool)? { inkingTool }
  override var color: UIColor? { get { allowsColorSelection ? inkingTool.color : nil } set { if let newValue { inkingTool.color = newValue } } }
  override var width: CGFloat? { get { inkingTool.width } set { if let newValue { inkingTool.width = newValue } } }
  override var range: ClosedRange<CGFloat>? { inkingTool.inkType.validWidthRange }
  override var label: String { switch inkingTool.inkType { case .pen: "Pen"; case .pencil: "Pencil"; case .marker: "Marker"; case .monoline: "Monoline"; case .fountainPen: "Fountain Pen"; case .watercolor: "Watercolor Brush"; case .crayon: "Crayon"; case .reed: "Reed Pen" } }
}
@preconcurrency @MainActor open class PKToolPickerEraserItem: PKToolPickerItem {
  open var eraserTool: PKEraserTool
  public init(type: PKEraserTool.EraserType) { eraserTool = PKEraserTool(type); super.init("com.apple.eraser") }
  public init(type: PKEraserTool.EraserType, width: CGFloat) { eraserTool = PKEraserTool(type, width: width); super.init("com.apple.eraser") }
  open override var tool: (any PKTool)? { eraserTool }
  override var width: CGFloat? { get { eraserTool.eraserType == .vector ? nil : eraserTool.width } set { if let newValue { eraserTool.width = newValue } } }
  override var range: ClosedRange<CGFloat>? { eraserTool.eraserType == .vector ? nil : 5...80 }
  override var label: String { "Eraser" }
}
@preconcurrency @MainActor open class PKToolPickerLassoItem: PKToolPickerItem { public init() { super.init("com.apple.lasso") }; public let lassoTool = PKLassoTool(); open override var tool: (any PKTool)? { lassoTool }; override var label: String { "Lasso" } }
@preconcurrency @MainActor open class PKToolPickerRulerItem: PKToolPickerItem { public init() { super.init("com.apple.ruler") }; override var label: String { "Ruler" } }
/// Writes text by hand, with an Apple Pencil
@preconcurrency @MainActor open class PKToolPickerScribbleItem: PKToolPickerItem { public init() { super.init("com.apple.handwriting") }; override var label: String { "Scribble" } }
@preconcurrency @MainActor open class PKToolPickerCustomItem: PKToolPickerItem {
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
@preconcurrency @MainActor open class PKToolPicker: NSObject {
  private static var all: [Weak] = []
  private struct Weak { weak var picker: PKToolPicker? }
  private struct Wish { weak var responder: UIResponder?; var shows: Bool }
  private static var shared: [(window: () -> UIWindow?, picker: PKToolPicker)] = []
  public static func shared(for window: UIWindow) -> PKToolPicker? { shared.removeAll { $0.window() == nil }; if let old = shared.first(where: { $0.window() === window }) { return old.picker }; let new = PKToolPicker(); shared.append(({ [weak window] in window }, new)); return new }
  public static var defaultToolItems: [PKToolPickerItem] { [PKToolPickerInkingItem(type: .pen), PKToolPickerInkingItem(type: .monoline), PKToolPickerInkingItem(type: .marker, color: .systemYellow), PKToolPickerInkingItem(type: .pencil), PKToolPickerInkingItem(type: .crayon), PKToolPickerInkingItem(type: .fountainPen), PKToolPickerInkingItem(type: .watercolor), PKToolPickerEraserItem(type: .vector), PKToolPickerLassoItem(), PKToolPickerRulerItem()] }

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
  open var prefersDismissControlVisible = true { didSet { panel?.fill() } }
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
  open func frameObscured(in view: UIView) -> CGRect { guard let panel, let window = panel.window, window === view.window || window === view else { return .null }; return view.convert(panel.frame, from: window).intersection(view.bounds) }
}

/// Undo, redo and done over the tools, their widths and colors
@MainActor private final class Panel: UIView {
  unowned let picker: PKToolPicker; weak var owner: UIResponder?
  private var widths = false
  private let row = UIScrollView()
  init(_ picker: PKToolPicker) { self.picker = picker; super.init(frame: .zero); backgroundColor = .secondarySystemBackground; layer.shadowOpacity = 0.12; layer.shadowRadius = 8; row.showsHorizontalScrollIndicator = false; accessibilityIdentifier = "PKToolPicker" }
  required init?(coder: NSCoder) { nil }
  func place() { guard let window = superview else { return }; let high = 138 + window.safeAreaInsets.bottom; frame = CGRect(x: 0, y: window.bounds.height - high, width: window.bounds.width, height: high); autoresizingMask = [.flexibleWidth, .flexibleTopMargin]; fill() }
  override func layoutSubviews() { super.layoutSubviews(); if row.frame.width != bounds.width { fill() } }
  private func button(_ symbol: String, _ label: String, _ frame: CGRect, _ work: @escaping () -> Void) -> UIButton { let new = UIButton(type: .system, primaryAction: UIAction { _ in work() }); new.setTitle(nil, for: .normal); new.setImage(UIImage(systemName: symbol), for: .normal); new.accessibilityLabel = label; new.frame = frame; addSubview(new); return new }
  func fill() {
    guard bounds.width > 0 else { return }; subviews.forEach { $0.removeFromSuperview() }; row.subviews.forEach { $0.removeFromSuperview() }
    let undo = owner?.undoManager, back = button("arrow.uturn.backward", "Undo", CGRect(x: 8, y: 2, width: 44, height: 40)) { [weak self] in undo?.undo(); self?.fill() }, again = button("arrow.uturn.forward", "Redo", CGRect(x: 52, y: 2, width: 44, height: 40)) { [weak self] in undo?.redo(); self?.fill() }; back.isEnabled = undo?.canUndo == true; again.isEnabled = undo?.canRedo == true
    if picker.prefersDismissControlVisible { _ = button("checkmark", "Done", CGRect(x: bounds.width - 52, y: 2, width: 44, height: 40)) { [weak self] in self?.picker.close() } }
    if let item = picker.accessoryItem {
      let new = button("ellipsis.circle", item.title ?? item.accessibilityLabel ?? "More", CGRect(x: bounds.width - 98, y: 2, width: 44, height: 40)) { [weak item] in guard let item else { return }; if let action = item.primaryAction { UIButton(primaryAction: action).sendActions(for: .primaryActionTriggered) } else if let action = item.action { UIApplication.shared.sendAction(action, to: item.target, from: item, for: nil) } }
      if let image = item.image { new.setImage(image, for: .normal) }; if let menu = item.menu { new.menu = menu; new.showsMenuAsPrimaryAction = item.primaryAction == nil }; new.isEnabled = item.isEnabled
      new.layer.name = "SIMBarItem .\(item.hash)"  // where a popover from it points to
    }
    let current = picker.selectedToolItem; row.frame = CGRect(x: 0, y: 42, width: bounds.width, height: 54); addSubview(row); var x: CGFloat = 12
    if widths, let range = current.range {
      for i in 0..<5 { let part = CGFloat(i) / 4, wide = range.lowerBound + (range.upperBound - range.lowerBound) * part * part, dot = 5 + CGFloat(i) * 5, new = UIButton(primaryAction: UIAction { [weak self] _ in current.width = wide; self?.widths = false; self?.picker.changed() }); new.frame = CGRect(x: x, y: 2, width: 50, height: 50); new.accessibilityLabel = "Width \(i + 1)"; let ball = UIView(frame: CGRect(x: 25 - dot / 2, y: 25 - dot / 2, width: dot, height: dot)); ball.layer.cornerRadius = dot / 2; ball.backgroundColor = .label; ball.isUserInteractionEnabled = false; new.addSubview(ball); row.addSubview(new); x += 54 }
    } else {
      for item in picker.toolItems {
        let on = item === current || item is PKToolPickerRulerItem && picker.isRulerActive, new = UIButton(primaryAction: UIAction { [weak self] _ in guard let self else { return }; if item is PKToolPickerRulerItem { picker.isRulerActive.toggle() } else if item === current { widths = item.range != nil; fill() } else { picker.selectedToolItem = item } })
        new.frame = CGRect(x: x, y: 0, width: 36, height: 54); new.accessibilityLabel = item.label; new.isSelected = on; if on { new.accessibilityTraits.insert(.selected) }; let art = Art(item); art.frame = CGRect(x: 3, y: on ? 2 : 14, width: 30, height: 52); art.isUserInteractionEnabled = false; new.addSubview(art); new.clipsToBounds = true; row.addSubview(new); x += 40
      }
    }
    row.contentSize = CGSize(width: x + 8, height: 54); guard let color = current.color else { return }; x = 16
    for (name, one) in [("Black", UIColor.black), ("Blue", .systemBlue), ("Green", .systemGreen), ("Yellow", .systemYellow), ("Red", .systemRed)] {
      let new = UIButton(primaryAction: UIAction { [weak self] _ in current.color = one; self?.picker.changed() }), same = one.resolvedColor(with: traitCollection) == color.resolvedColor(with: traitCollection); new.frame = CGRect(x: x, y: 102, width: 28, height: 28); new.backgroundColor = PKInkingTool.convertColor(one, from: .light, to: traitCollection.userInterfaceStyle); new.layer.cornerRadius = 14; new.accessibilityLabel = name
      if same { new.layer.borderWidth = 3; new.layer.borderColor = UIColor.tertiarySystemBackground.cgColor; let ring = UIView(frame: new.frame.insetBy(dx: -3, dy: -3)); ring.layer.cornerRadius = 17; ring.layer.borderWidth = 2; ring.layer.borderColor = new.backgroundColor?.cgColor; ring.isUserInteractionEnabled = false; addSubview(ring) }; addSubview(new); x += 42
    }
    let well = UIColorWell(frame: CGRect(x: x, y: 102, width: 28, height: 28)); well.selectedColor = color; well.addAction(UIAction { [weak self, weak well] _ in if let new = well?.selectedColor { current.color = new; self?.picker.changed() } }, for: .valueChanged); addSubview(well)
  }
}
/// A simple picture of a tool, tip up
@MainActor private final class Art: UIView {
  let item: PKToolPickerItem
  init(_ item: PKToolPickerItem) { self.item = item; super.init(frame: .zero); isOpaque = false; backgroundColor = .clear }
  required init?(coder: NSCoder) { nil }
  override func draw(_ rect: CGRect) {
    let body = UIColor.systemBackground, edge = UIColor.systemGray3, w = bounds.width, h = bounds.height
    func shape(_ points: [(CGFloat, CGFloat)], _ color: UIColor, _ line: Bool = true) { let path = UIBezierPath(); path.move(to: CGPoint(x: points[0].0 * w, y: points[0].1 * h)); points.dropFirst().forEach { path.addLine(to: CGPoint(x: $0.0 * w, y: $0.1 * h)) }; path.close(); color.setFill(); path.fill(); if line { edge.setStroke(); path.lineWidth = 1; path.stroke() } }
    if let custom = item as? PKToolPickerCustomItem, let make = custom.configuration.imageProvider { make(custom).draw(in: bounds); return }
    switch item {
    case is PKToolPickerEraserItem: shape([(0.2, 0.3), (0.8, 0.3), (0.8, 1.1), (0.2, 1.1)], body); UIColor.systemPink.withAlphaComponent(0.6).setFill(); UIBezierPath(roundedRect: CGRect(x: 0.2 * w, y: 0.06 * h, width: 0.6 * w, height: 0.28 * h), cornerRadius: 5).fill()
    case is PKToolPickerLassoItem: shape([(0.2, 0.4), (0.8, 0.4), (0.8, 1.1), (0.2, 1.1)], body); let loop = UIBezierPath(ovalIn: CGRect(x: 0.2 * w, y: 0.06 * h, width: 0.6 * w, height: 0.3 * h)); loop.setLineDash([3, 2], count: 2, phase: 0); loop.lineWidth = 1.5; UIColor.systemGray.setStroke(); loop.stroke()
    case is PKToolPickerRulerItem: shape([(0.2, 0.06), (0.8, 0.06), (0.8, 1.1), (0.2, 1.1)], body); for i in 1..<9 { let y = 0.06 * h + CGFloat(i) * 5, mark = UIBezierPath(); mark.move(to: CGPoint(x: 0.2 * w, y: y)); mark.addLine(to: CGPoint(x: (i % 2 == 0 ? 0.5 : 0.35) * w, y: y)); UIColor.systemGray.setStroke(); mark.lineWidth = 1; mark.stroke() }
    default:
      let color = PKInkingTool.convertColor(item.color ?? .gray, from: .light, to: traitCollection.userInterfaceStyle), type = (item as? PKToolPickerInkingItem)?.inkingTool.inkType, wide: CGFloat = type == .marker || type == .watercolor || type == .crayon ? 0.16 : 0.05
      shape([(0.2, 0.42), (0.8, 0.42), (0.8, 1.1), (0.2, 1.1)], body); shape([(0.2, 0.42), (0.5 - wide * 1.6, 0.18), (0.5 + wide * 1.6, 0.18), (0.8, 0.42)], type == .pencil ? UIColor(red: 0.93, green: 0.8, blue: 0.62, alpha: 1) : body); shape([(0.5 - wide * 1.6, 0.18), (0.5 - wide, 0.04), (0.5 + wide, 0.04), (0.5 + wide * 1.6, 0.18)], color, false); shape([(0.2, 0.62), (0.8, 0.62), (0.8, 0.72), (0.2, 0.72)], color, false)
    }
  }
}
