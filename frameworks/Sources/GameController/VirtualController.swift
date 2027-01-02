// A game controller on the screen: sticks, a direction pad and buttons over the app, which report as a connected controller does.
// The arrangement follows Apple's description: directions at the lower left, buttons and the right stick at the lower right,
// shoulders and triggers above them. The look is our own.
import Foundation
import UIKit

open class GCVirtualController: NSObject, @unchecked Sendable {
  open class Configuration: NSObject, @unchecked Sendable {
    /// Names such as `GCInputLeftThumbstick` and `GCInputButtonA`
    open var elements: Set<String> = []
    /// The app draws the controls itself, and tells their values with `setValue` and `setPosition`.
    open var isHidden = false
    public override init() {}
  }
  open class ElementConfiguration: NSObject, @unchecked Sendable {
    open var isHidden = false, path: UIBezierPath?, actsAsTouchpad = false
    public override init() {}
  }
  let configuration: Configuration
  private(set) var details: [String: ElementConfiguration] = [:]
  open private(set) var controller: GCController?
  private var window: UIWindow?
  public init(configuration: Configuration) { self.configuration = configuration }

  open func connect(replyHandler reply: (((any Error)?) -> Void)? = nil) {
    nonisolated(unsafe) let reply = reply
    DispatchQueue.main.async { MainActor.assumeIsolated { self.show(); reply?(nil) } }
  }
  open func connect() async throws { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in connect { _ in done.resume() } } }
  open func disconnect() {
    let work = { @MainActor in
      self.window?.isHidden = true; self.window = nil
      if let controller = self.controller { self.controller = nil; controller.physicalInputProfile.setStateFromPhysicalInput(GCExtendedGamepad()); controller.disconnect() }
    }
    if Thread.isMainThread { MainActor.assumeIsolated { work() } } else { DispatchQueue.main.async { MainActor.assumeIsolated { work() } } }
  }
  open func updateConfiguration(forElement element: String, configuration change: @escaping (ElementConfiguration) -> ElementConfiguration) {
    nonisolated(unsafe) let change = change
    let work = { @MainActor in self.details[element] = change(self.details[element] ?? ElementConfiguration()); (self.window?.rootViewController?.view as? Pad)?.rebuild() }
    if Thread.isMainThread { MainActor.assumeIsolated { work() } } else { DispatchQueue.main.async { MainActor.assumeIsolated { work() } } }
  }
  open func setValue(_ value: CGFloat, forButtonElement element: String) { controller?.extendedGamepad?.buttons[element]?.setValue(Float(value)) }
  open func setPosition(_ position: CGPoint, forDirectionPadElement element: String) { controller?.extendedGamepad?.dpads[element]?.setValueForXAxis(Float(position.x), yAxis: Float(position.y)) }

  @MainActor private func show() {
    guard controller == nil else { return }
    let new = VirtualDevice.withExtendedGamepad(as: VirtualDevice()); controller = new
    if !configuration.isHidden {
      // Apps from before scenes have none.
      let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
      let window = scene.map { Glass(windowScene: $0) } ?? Glass(frame: UIScreen.main.bounds), root = Quiet(); root.view = Pad(self, frame: window.bounds)
      window.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.normal.rawValue + 1); window.backgroundColor = .clear; window.rootViewController = root; window.isHidden = false; self.window = window
    }
    new.connect()
  }
}
final class VirtualDevice: GCController {
  override var vendorName: String? { "Apple" }
  override var productCategory: String { GCProductCategoryHID }
  override var isAttachedToDevice: Bool { true }
}

/// Touches beside the controls go to the app.
private final class Glass: UIWindow {
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? { let hit = super.hitTest(point, with: event); return hit is Control ? hit : nil }
}
private final class Quiet: UIViewController {}

private final class Pad: UIView {
  unowned let owner: GCVirtualController
  private var controls: [Control] = []
  init(_ owner: GCVirtualController, frame: CGRect) { self.owner = owner; super.init(frame: frame); backgroundColor = .clear; isMultipleTouchEnabled = true; rebuild() }
  required init?(coder: NSCoder) { nil }
  func rebuild() {
    controls.forEach { $0.removeFromSuperview() }
    guard let pad = owner.controller?.extendedGamepad else { return }
    controls = owner.configuration.elements.sorted().compactMap { name in
      let detail = owner.details[name]; guard detail?.isHidden != true else { return nil }
      if let stick = pad.dpads[name] { return StickControl(name, stick, isCross: name == GCInputDirectionPad) }
      return pad.buttons[name].map { ButtonControl(name, $0, detail?.path) }
    }
    controls.forEach(addSubview); setNeedsLayout()
  }
  override func layoutSubviews() {
    super.layoutSubviews()
    let area = bounds.inset(by: safeAreaInsets).insetBy(dx: 16, dy: 16), side = 132.0, small = 52.0
    let has = Set(controls.map(\.name)), faces = [GCInputButtonA, GCInputButtonB, GCInputButtonX, GCInputButtonY].filter(has.contains)
    // Two of a side share the lower edge: the second one goes above the first.
    var leftTop = area.maxY, rightTop = area.maxY
    func place(_ name: String, left: Bool) {
      guard let control = controls.first(where: { $0.name == name }) else { return }
      let y = (left ? leftTop : rightTop) - side; control.frame = CGRect(x: left ? area.minX : area.maxX - side, y: y, width: side, height: side)
      if left { leftTop = y - 12 } else { rightTop = y - 12 }
    }
    place(GCInputLeftThumbstick, left: true); place(GCInputDirectionPad, left: true); place(GCInputRightThumbstick, left: false)
    if !faces.isEmpty {
      let center = CGPoint(x: area.maxX - side / 2, y: rightTop - side / 2), far = 42.0
      let offsets = [GCInputButtonA: CGPoint(x: 0, y: far), GCInputButtonB: CGPoint(x: far, y: 0), GCInputButtonX: CGPoint(x: -far, y: 0), GCInputButtonY: CGPoint(x: 0, y: -far)]
      for control in controls { if let offset = offsets[control.name] { control.frame = CGRect(x: center.x + offset.x - small / 2, y: center.y + offset.y - small / 2, width: small, height: small) } }
      rightTop -= side + 12
    }
    func row(_ names: [String], left: Bool) {
      var x = left ? area.minX : area.maxX - 72, top = left ? leftTop : rightTop, any = false
      for control in names.compactMap({ name in controls.first { $0.name == name } }) { control.frame = CGRect(x: x, y: top - 40, width: 72, height: 40); x += left ? 80 : -80; any = true }
      if any { top -= 48 }; if left { leftTop = top } else { rightTop = top }
    }
    row([GCInputLeftShoulder, GCInputLeftTrigger], left: true); row([GCInputRightShoulder, GCInputRightTrigger], left: false)
    row([GCInputButtonOptions, GCInputLeftThumbstickButton], left: true); row([GCInputButtonMenu, GCInputRightThumbstickButton], left: false)
  }
}

private class Control: UIView {
  let name: String
  init(_ name: String) { self.name = name; super.init(frame: .zero); backgroundColor = UIColor(white: 0.5, alpha: 0.35); isAccessibilityElement = true; accessibilityLabel = name; accessibilityIdentifier = name }
  required init?(coder: NSCoder) { nil }
}
private final class ButtonControl: Control {
  let button: GCControllerButtonInput, text = UILabel()
  init(_ name: String, _ button: GCControllerButtonInput, _ path: UIBezierPath?) {
    self.button = button; super.init(name)
    let short = [GCInputLeftShoulder: "L1", GCInputRightShoulder: "R1", GCInputLeftTrigger: "L2", GCInputRightTrigger: "R2", GCInputButtonMenu: "☰", GCInputButtonOptions: "•••", GCInputLeftThumbstickButton: "L3", GCInputRightThumbstickButton: "R3"]
    if let path { let shape = CAShapeLayer(); shape.path = path.cgPath; shape.fillColor = UIColor.white.cgColor; layer.addSublayer(shape) }
    else { text.text = short[name] ?? String(name.suffix(1)); text.textColor = .white; text.textAlignment = .center; text.font = .boldSystemFont(ofSize: 20); addSubview(text) }
  }
  required init?(coder: NSCoder) { nil }
  override func layoutSubviews() { super.layoutSubviews(); text.frame = bounds; layer.cornerRadius = min(bounds.width, bounds.height) / 2 }
  private func set(_ down: Bool) { button.setValue(down ? 1 : 0); alpha = down ? 0.6 : 1 }
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { set(true) }
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { set(false) }
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { set(false) }
}
private final class StickControl: Control {
  let stick: GCControllerDirectionPad, isCross: Bool, knob = UIView()
  init(_ name: String, _ stick: GCControllerDirectionPad, isCross: Bool) {
    self.stick = stick; self.isCross = isCross; super.init(name); knob.isUserInteractionEnabled = false
    if isCross {
      for (index, arrow) in ["▲", "▶", "▼", "◀"].enumerated() { let label = UILabel(); label.text = arrow; label.textColor = .white; label.textAlignment = .center; label.tag = index; label.font = .systemFont(ofSize: 22); addSubview(label) }
    } else { knob.backgroundColor = UIColor(white: 1, alpha: 0.7); addSubview(knob) }
  }
  required init?(coder: NSCoder) { nil }
  override func layoutSubviews() {
    super.layoutSubviews(); layer.cornerRadius = bounds.width / 2; let half = bounds.width / 2
    if isCross { for label in subviews { let away = [CGPoint(x: 0, y: -1), CGPoint(x: 1, y: 0), CGPoint(x: 0, y: 1), CGPoint(x: -1, y: 0)][label.tag]; label.frame = CGRect(x: half + away.x * half * 0.65 - 15, y: half + away.y * half * 0.65 - 15, width: 30, height: 30) } }
    else { knob.bounds = CGRect(x: 0, y: 0, width: 56, height: 56); knob.layer.cornerRadius = 28; center(0, 0) }
  }
  private func center(_ x: Double, _ y: Double) { let half = bounds.width / 2; knob.center = CGPoint(x: half + x * half * 0.6, y: half - y * half * 0.6) }
  private func follow(_ touches: Set<UITouch>) {
    guard let at = touches.first?.location(in: self), bounds.width > 0 else { return }
    let half = bounds.width / 2; var x = (at.x - half) / (half * 0.6), y = (half - at.y) / (half * 0.6); let far = (x * x + y * y).squareRoot()
    if far > 1 { x /= far; y /= far }
    if isCross { x = abs(x) > 0.38 ? (x > 0 ? 1 : -1) : 0; y = abs(y) > 0.38 ? (y > 0 ? 1 : -1) : 0 } else { center(x, y) }
    stick.setValueForXAxis(Float(x), yAxis: Float(y))
  }
  private func end() { center(0, 0); stick.setValueForXAxis(0, yAxis: 0) }
  override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { follow(touches) }
  override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { follow(touches) }
  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { end() }
  override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { end() }
}

// MARK: For TouchController

private final class TouchDevice: GCController {
  var category = ""
  override var vendorName: String? { "Apple" }
  override var productCategory: String { category }
  override var isAttachedToDevice: Bool { true }
}
extension GCController {
  /// A controller whose buttons an app draws itself.
  public static func _touchController(_ category: String) -> GCController { let new = TouchDevice(); new.category = category; return withExtendedGamepad(as: new) }
  public func _setConnected(_ on: Bool) {
    guard on != Self.connected.contains(self) else { return }
    if on { connect() } else { physicalInputProfile.setStateFromPhysicalInput(GCExtendedGamepad()); disconnect() }
  }
  /// The button or pad of a name. One that no usual controller has is added.
  public func _button(_ name: String) -> GCControllerButtonInput {
    if let known = physicalInputProfile.buttons[name] { return known }; let new = GCControllerButtonInput(); physicalInputProfile.add(new, name, "circle"); return new
  }
  public func _pad(_ name: String) -> GCControllerDirectionPad {
    if let known = physicalInputProfile.dpads[name] { return known }; let new = GCControllerDirectionPad(); physicalInputProfile.add(new, name, "dpad"); return new
  }
}
