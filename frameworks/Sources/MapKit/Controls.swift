import CoreGraphics
@_exported import UIKit

extension Notification.Name { static let tapsimMapMoved = Notification.Name("TapsimMapMoved") }

/// The bubble with the title of a selected annotation, and what the app adds to it.
final class Callout: UIView {
  var tapped: ((UIControl) -> Void)?
  private let title = UILabel(), subtitle = UILabel(), bubble = UIView(), arrow = Arrow()
  private var left: UIView?, right: UIView?, detail: UIView?
  private final class Arrow: UIView {
    override func draw(_ rect: CGRect) {
      let path = UIBezierPath()
      path.move(to: .zero); path.addLine(to: CGPoint(x: bounds.maxX, y: 0)); path.addLine(to: CGPoint(x: bounds.midX, y: bounds.maxY)); path.close()
      UIColor.secondarySystemGroupedBackground.setFill(); path.fill()
    }
  }
  override init(frame: CGRect) {
    super.init(frame: frame)
    bubble.backgroundColor = .secondarySystemGroupedBackground; bubble.layer.cornerRadius = 8
    layer.shadowColor = UIColor.black.cgColor; layer.shadowOpacity = 0.2; layer.shadowRadius = 8; layer.shadowOffset = CGSize(width: 0, height: 3)
    title.font = .systemFont(ofSize: 17); subtitle.font = .systemFont(ofSize: 13); subtitle.textColor = .secondaryLabel; subtitle.numberOfLines = 2
    arrow.backgroundColor = .clear; arrow.isOpaque = false; arrow.contentMode = .redraw
    addSubview(arrow); addSubview(bubble); bubble.addSubview(title); bubble.addSubview(subtitle)
  }
  required init?(coder: NSCoder) { nil }
  func fill(_ view: MKAnnotationView, _ annotation: any MKAnnotation) {
    fill(annotation.heading ?? "", view.detailCalloutAccessoryView == nil ? annotation.details ?? "" : "", left: view.leftCalloutAccessoryView, right: view.rightCalloutAccessoryView, detail: view.detailCalloutAccessoryView)
  }
  func fill(_ heading: String, _ details: String, left newLeft: UIView? = nil, right newRight: UIView? = nil, detail newDetail: UIView? = nil) {
    title.text = heading; subtitle.text = details
    for old in [left, right, detail] { old?.removeFromSuperview() }
    left = newLeft; right = newRight; detail = newDetail
    for new in [left, right, detail].compactMap({ $0 }) {
      if new.bounds.isEmpty { new.frame.size = new.sizeThatFits(CGSize(width: 200, height: 200)); if new.bounds.isEmpty { new.frame.size = new.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize) } }
      bubble.addSubview(new)
    }
    for case let control as UIControl in [left, right] { control.removeTarget(self, action: nil, for: .touchUpInside); control.addTarget(self, action: #selector(pressed(_:)), for: .touchUpInside) }
  }
  @objc private func pressed(_ sender: UIControl) { tapped?(sender) }
  /// Above a point, but inside the map.
  func point(at p: CGPoint, in area: CGRect) {
    let most = CGSize(width: 220, height: 60), a = title.sizeThatFits(most), b = (subtitle.text ?? "").isEmpty ? .zero : subtitle.sizeThatFits(most), c = detail?.bounds.size ?? .zero
    let middle = CGSize(width: min(max(a.width, b.width, c.width), 260), height: a.height + (b.height > 0 ? b.height + 2 : 0) + (c.height > 0 ? c.height + 4 : 0))
    let l = left?.bounds.size ?? .zero, r = right?.bounds.size ?? .zero, height = max(middle.height, l.height, r.height) + 16
    let width = middle.width + 28 + (l.width > 0 ? l.width + 8 : 0) + (r.width > 0 ? r.width + 8 : 0)
    let x = min(max(p.x - width / 2, area.minX + 8), max(area.maxX - width - 8, area.minX + 8))
    frame = CGRect(x: x, y: p.y - height - 10, width: width, height: height + 10)
    bubble.frame = CGRect(x: 0, y: 0, width: width, height: height)
    arrow.frame = CGRect(x: min(max(p.x - x - 10, 12), width - 32), y: height - 0.5, width: 20, height: 10)
    left?.frame.origin = CGPoint(x: 14, y: (height - l.height) / 2)
    right?.frame.origin = CGPoint(x: width - 14 - r.width, y: (height - r.height) / 2)
    let start = 14 + (l.width > 0 ? l.width + 8 : 0)
    var y = (height - middle.height) / 2
    title.frame = CGRect(x: start, y: y, width: middle.width, height: a.height); y += a.height + 2
    subtitle.frame = CGRect(x: start, y: y, width: middle.width, height: b.height); if b.height > 0 { y += b.height + 2 }
    detail?.frame.origin = CGPoint(x: start, y: y + 2)
  }
}

/// For views that belong to a map, on it or anywhere else in the app: calls when the map moved, for as long as it is kept.
private final class Watcher {
  private let token: any NSObjectProtocol
  @MainActor init?(_ map: MKMapView?, _ body: @escaping @MainActor () -> Void) {
    guard let map else { return nil }
    token = NotificationCenter.default.addObserver(forName: .tapsimMapMoved, object: map, queue: nil) { _ in MainActor.assumeIsolated { body() } }
  }
  deinit { NotificationCenter.default.removeObserver(token) }
}

/*@objc(MKUserTrackingButton)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKUserTrackingButton: UIButton, @unchecked Sendable {
  open weak var mapView: MKMapView? { didSet { setUp() } }
  private var isReady = false
  public convenience init(mapView: MKMapView?) { self.init(type: .system); frame.size = CGSize(width: 44, height: 44); self.mapView = mapView; setUp() }
  private func setUp() {
    if !isReady { isReady = true; addTarget(self, action: #selector(pressed), for: .touchUpInside); accessibilityLabel = "Tracking"; }
    update()
  }
  @objc private func pressed() { 
    guard let mapView else { return }
    let next: MKUserTrackingMode = switch mapView.userTrackingMode { case .none: .follow; case .follow: CLLocationManager.headingAvailable() ? .followWithHeading : .none; case .followWithHeading: .none }
    mapView.setUserTrackingMode(next, animated: true); update()
  }
  func update() { 
    let mode = mapView?.userTrackingMode ?? MKUserTrackingMode.none
    setImage(UIImage(systemName: mode == MKUserTrackingMode.none ? "location" : mode == .follow ? "location.fill" : "location.north.line.fill"), for: .normal)
  }
  open override var intrinsicContentSize: CGSize { CGSize(width: 44, height: 44) }
}
/*@objc(MKUserTrackingBarButtonItem)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKUserTrackingBarButtonItem: UIBarButtonItem, @unchecked Sendable {
  open weak var mapView: MKMapView?
  public convenience init(mapView: MKMapView?) { self.init(customView: MKUserTrackingButton(mapView: mapView)); self.mapView = mapView }
}

/// Shows where north is once the map is turned, and turns it back.
/*@objc(MKCompassButton)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKCompassButton: UIView, @unchecked Sendable {
  open weak var mapView: MKMapView? { didSet { watcher = Watcher(mapView) { [weak self] in self?.update() }; update() } }
  open var compassVisibility = MKFeatureVisibility.adaptive { didSet { update() } }
  private var watcher: Watcher?
  public convenience init(mapView: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 44, height: 44)); self.mapView = mapView; watcher = Watcher(mapView) { [weak self] in self?.update() }; update() }
  public override init(frame: CGRect) { super.init(frame: frame); setUp() }
  public required init?(coder: NSCoder) { super.init(coder: coder); setUp() }
  private func setUp() {
    backgroundColor = .clear; isOpaque = false
    isAccessibilityElement = true; accessibilityLabel = "Compass"; accessibilityTraits = .button
    addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(pressed)))
  }
  @objc private func pressed() { mapView?.turnNorth() }
  func update() {
    let heading = mapView?.projection.heading ?? 0
    if compassVisibility != .adaptive { isHidden = compassVisibility == .hidden } else if superview !== mapView { isHidden = heading == 0 }
    accessibilityValue = "\(Int(heading.rounded())) degrees"
    setNeedsDisplay()
  }
  open override var intrinsicContentSize: CGSize { CGSize(width: 44, height: 44) }
  open override func draw(_ rect: CGRect) { if let context = UIGraphicsGetCurrentContext() { drawCompass(context, bounds, heading: mapView?.projection.heading ?? 0, dark: traitCollection.userInterfaceStyle == .dark) } }
}
/// The compass inside a map. Apps look for it by this name to move it.
final class MKCompassView: MKCompassButton {}
@_spi(SwiftUI) @MainActor public func drawCompass(_ context: CGContext, _ bounds: CGRect, heading: Double, dark: Bool) {
  let r = min(bounds.width, bounds.height) / 2 - 1
  UIGraphicsPushContext(context); defer { UIGraphicsPopContext() }
  context.saveGState()
  context.translateBy(x: bounds.midX, y: bounds.midY)
  UIColor(white: dark ? 0.2 : 1, alpha: 0.92).setFill(); UIBezierPath(ovalIn: CGRect(x: -r, y: -r, width: 2 * r, height: 2 * r)).fill()
  context.rotate(by: -heading * .pi / 180)
  let ink = UIColor(white: dark ? 1 : 0.2, alpha: 0.35), needle = UIBezierPath()
  for i in 0..<24 where i % 6 != 0 || i != 0 {
    context.saveGState(); context.rotate(by: CGFloat(i) * .pi / 12)
    ink.setFill(); UIBezierPath(rect: CGRect(x: -0.5, y: -r + 2, width: 1, height: 4)).fill()
    context.restoreGState()
  }
  needle.move(to: CGPoint(x: 0, y: -r + 2)); needle.addLine(to: CGPoint(x: 5, y: -r + 10)); needle.addLine(to: CGPoint(x: -5, y: -r + 10)); needle.close()
  UIColor.systemRed.setFill(); needle.fill()
  let text = NSAttributedString(string: "N", attributes: [.font: UIFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: UIColor(white: dark ? 1 : 0.15, alpha: 1)]), size = text.size()
  text.draw(at: CGPoint(x: -size.width / 2, y: -size.height / 2 + 1))
  context.restoreGState()
}

/// A round distance and how long it is on the map.
@_spi(SwiftUI) public func scaleBar(_ projection: Projection, most: CGFloat) -> (width: CGFloat, text: String) {
  let point = projection.scale * MKMetersPerMapPointAtLatitude(min(max(projection.center.coordinate.latitude, -85), 85)), metric = Locale.current.measurementSystem == .metric
  let feet = 0.3048, mile = 1609.344, longest = point * most
  let (unit, name) = metric ? (longest < 1000 ? (1.0, "m") : (1000, "km")) : longest < mile / 8 ? (feet, "ft") : (mile, "mi")
  let value = longest / unit, power = pow(10, log10(max(value, 1e-6)).rounded(.down)), round = name == "mi" && value < 1 ? [0.5, 0.25].first { $0 <= value } ?? 0.125 : [5.0, 2.5, 2, 1].map { $0 * power }.first { $0 <= value } ?? power
  return (round * unit / point, round.formatted(.number.precision(.fractionLength(0...3))) + " " + name)
}
/*@objc(MKScaleView)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKScaleView: UIView, @unchecked Sendable {
  open weak var mapView: MKMapView? { didSet { watcher = Watcher(mapView) { [weak self] in self?.update() }; update() } }
  open var scaleVisibility = MKFeatureVisibility.adaptive { didSet { isHidden = scaleVisibility == .hidden } }
  /*@objc(MKScaleViewAlignment)*/ public enum Alignment: Int, Sendable { case leading, trailing }
  open var legendAlignment = Alignment.leading
  private var watcher: Watcher?, shown = 0.0
  public convenience init(mapView: MKMapView?) { self.init(frame: CGRect(x: 0, y: 0, width: 140, height: 20)); self.mapView = mapView; watcher = Watcher(mapView) { [weak self] in self?.update() } }
  public override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear; isOpaque = false; isUserInteractionEnabled = false }
  public required init?(coder: NSCoder) { super.init(coder: coder); backgroundColor = .clear; isOpaque = false }
  func update() { if let scale = mapView?.projection.scale, scale != shown { shown = scale; setNeedsDisplay() } }
  open override var intrinsicContentSize: CGSize { CGSize(width: 140, height: 20) }
  /// Fades out a moment after the last call, when it is the map's own.
  func show() {
    alpha = 1; hiding?.invalidate()
    let timer = Timer(fire: Date(timeIntervalSinceNow: 1), interval: 1, repeats: false) { [weak self] _ in MainActor.assumeIsolated { UIView.animate(withDuration: 0.3) { self?.alpha = 0 } } }
    RunLoop.main.add(timer, forMode: .common); hiding = timer
  }
  private var hiding: Timer?
  open override func draw(_ rect: CGRect) {
    guard let projection = mapView?.projection, projection.size.height > 0 else { return }
    let bar = scaleBar(projection, most: min(bounds.width - 30, 110)), x = legendAlignment == .leading ? 4 : bounds.width - bar.width - 4
    UIColor.systemBackground.withAlphaComponent(0.7).setFill(); UIBezierPath(roundedRect: CGRect(x: x - 1, y: 13, width: bar.width + 2, height: 6), cornerRadius: 3).fill()
    UIColor.label.withAlphaComponent(0.75).setFill(); UIBezierPath(roundedRect: CGRect(x: x, y: 14, width: bar.width, height: 4), cornerRadius: 2).fill()
    for (text, at) in [("0", x), (bar.text, x + bar.width)] {
      let text = NSAttributedString(string: text, attributes: [.font: UIFont.systemFont(ofSize: 10, weight: .medium), .foregroundColor: UIColor.label]), width = text.size().width
      text.draw(at: CGPoint(x: min(max(at - width / 2, 0), bounds.width - width), y: 0))
    }
  }
}
