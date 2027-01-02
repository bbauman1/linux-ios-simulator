@_exported import CoreGraphics
@_exported import CoreLocation
@_exported import UIKit

public enum CLLocationButtonIcon: Int, Sendable { case none, arrowFilled, arrowOutline }
public enum CLLocationButtonLabel: Int, Sendable { case none, currentLocation, sendCurrentLocation, sendMyCurrentLocation, shareCurrentLocation, shareMyCurrentLocation
  public var _words: String? { [nil, "Current Location", "Send Current Location", "Send My Current Location", "Share Current Location", "Share My Current Location"][rawValue] } }

/// A tap grants access to the location, unless it was refused, and then the app's own actions run.
@preconcurrency @MainActor open class CLLocationButton: UIControl, @unchecked Sendable {
  open var icon: CLLocationButtonIcon = .arrowFilled { didSet { show() } }
  open var label: CLLocationButtonLabel = .currentLocation { didSet { show() } }
  open var cornerRadius: CGFloat = 0 { didSet { layer.cornerRadius = cornerRadius } }
  open var fontSize: CGFloat = 0 { didSet { show() } }
  private let picture = UIImageView(), words = UILabel()

  public override init(frame: CGRect) { super.init(frame: frame); start() }
  public required init?(coder: NSCoder) { super.init(coder: coder); start() }
  private func start() {
    backgroundColor = .systemBlue; tintColor = .white; isAccessibilityElement = true; accessibilityTraits = .button; clipsToBounds = true
    picture.contentMode = .center; addSubview(picture); addSubview(words); show()
  }
  open override var isHighlighted: Bool { didSet { alpha = isHighlighted ? 0.6 : 1 } }
  open override func tintColorDidChange() { super.tintColorDidChange(); picture.tintColor = tintColor; words.textColor = tintColor }
  open override func sendActions(for events: UIControl.Event) {
    if events.contains(.touchUpInside) { ask() }
    super.sendActions(for: events)
  }
  private func ask() { let manager = CLLocationManager(); if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() } }

  private func show() {
    let size = fontSize > 0 ? fontSize : 17
    picture.image = icon == .none ? nil : UIImage(systemName: icon == .arrowFilled ? "location.fill" : "location", withConfiguration: UIImage.SymbolConfiguration(pointSize: size))
    picture.tintColor = tintColor; words.textColor = tintColor; words.font = .systemFont(ofSize: size, weight: .semibold); words.text = label._words
    accessibilityLabel = label._words ?? "Current Location"; invalidateIntrinsicContentSize(); setNeedsLayout()
  }
  private var parts: (CGSize, CGSize, CGFloat) { let a = picture.image?.size ?? .zero, b = label == .none ? CGSize.zero : words.intrinsicContentSize; return (a, b, a.width > 0 && b.width > 0 ? 8 : 0) }
  open override var intrinsicContentSize: CGSize { let (a, b, gap) = parts; return CGSize(width: a.width + gap + b.width + 24, height: max(a.height, b.height) + 16) }
  open override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
  open override func layoutSubviews() {
    super.layoutSubviews(); let (a, b, gap) = parts, x = (bounds.width - a.width - gap - b.width) / 2
    picture.frame = CGRect(x: x, y: (bounds.height - a.height) / 2, width: a.width, height: a.height); words.frame = CGRect(x: x + a.width + gap, y: (bounds.height - b.height) / 2, width: b.width, height: b.height)
  }
}
