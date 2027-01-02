@_spi(MapKit) import CoreLocation
import Foundation
import UIKit
import _MapData

// Cards that say more about a place, for one item or for what is selected on a map.

/// What a card says. SwiftUI's maps draw their own from it.
@_spi(SwiftUI) public struct CardFacts {
  public let title: String, line: String, rows: [(name: String, text: String, link: URL?)]
  public init(_ item: MKMapItem) {
    let place = item.placemark.place
    title = item.name ?? "Unknown Place"
    // "Food Market", from MKPOICategoryFoodMarket
    let kind = (item.pointOfInterestCategory?.rawValue.dropFirst(13)).map { word in
      word.indices.map { i in i > word.startIndex && word[i].isUppercase && word[word.index(before: i)].isLowercase ? " \(word[i])" : "\(word[i])" }.joined()
    }
    line = [kind ?? "", place.city.isEmpty ? place.countryName : place.city].filter { !$0.isEmpty && $0 != item.name }.joined(separator: " · ")
    var rows: [(name: String, text: String, link: URL?)] = []
    if let phone = item.phoneNumber { rows.append(("Phone", phone, URL(string: "tel:" + phone.filter { $0.isNumber || $0 == "+" }))) }
    if let url = item.url { rows.append(("Website", url.host.map { $0.hasPrefix("www.") ? String($0.dropFirst(4)) : $0 } ?? url.absoluteString, url)) }
    if let address = item.address?.fullAddress, !address.isEmpty { rows.append(("Address", address, nil)) }
    let c = item.placemark.coordinate
    rows.append(("Coordinates", String(format: "%.5f° %@, %.5f° %@", abs(c.latitude), c.latitude < 0 ? "S" : "N", abs(c.longitude), c.longitude < 0 ? "W" : "E"), nil))
    self.rows = rows
  }
}

/// The rows of a card, one below the other.
final class CardRows: UIView {
  private var pairs: [(UILabel, UIView)] = []
  init(_ facts: CardFacts, width: CGFloat) {
    super.init(frame: .zero)
    var y: CGFloat = 0
    for row in facts.rows {
      let name = UILabel(); name.text = row.name; name.font = .systemFont(ofSize: 12); name.textColor = .secondaryLabel; name.sizeToFit()
      name.frame.origin = CGPoint(x: 0, y: y); y += name.bounds.height + 1
      let text = UILabel(); text.text = row.text; text.font = .systemFont(ofSize: 15); text.numberOfLines = 0; text.frame.size = text.sizeThatFits(CGSize(width: width, height: 200))
      if let link = row.link {
        let button = UIControl(frame: CGRect(x: 0, y: y, width: width, height: text.bounds.height)); text.textColor = .systemBlue; text.isUserInteractionEnabled = false; button.addSubview(text)
        button.accessibilityLabel = row.text; button.isAccessibilityElement = true; button.accessibilityTraits = .link
        button.addAction(UIAction { _ in UIApplication.shared.open(link) }, for: .touchUpInside); addSubview(button)
      } else { text.frame.origin = CGPoint(x: 0, y: y); addSubview(text) }
      addSubview(name); y += text.bounds.height + 12
    }
    frame.size = CGSize(width: width, height: max(y - 12, 0))
  }
  required init?(coder: NSCoder) { nil }
}

@preconcurrency @MainActor public protocol MKMapItemDetailViewControllerDelegate: AnyObject {
  func mapItemDetailViewControllerDidFinish(_ detailViewController: MKMapItemDetailViewController)
}
/// Shows a place. Without one, it waits.
/*@objc(MKMapItemDetailViewController)*/ /*@objcMembers*/ @preconcurrency @MainActor public final class MKMapItemDetailViewController: UIViewController {
  public weak var delegate: (any MKMapItemDetailViewControllerDelegate)?
  public var mapItem: MKMapItem? { didSet { if isViewLoaded { fill() } } }
  private let displaysMap: Bool, scroll = UIScrollView(), close = UIButton(type: .system), wait = UIActivityIndicatorView(style: .medium)
  private var filled: CGFloat = 0
  var finished: (() -> Void)?
  public init(mapItem: MKMapItem?, displaysMap: Bool) { self.mapItem = mapItem; self.displaysMap = displaysMap; super.init(nibName: nil, bundle: nil) }
  public convenience init(mapItem: MKMapItem?) { self.init(mapItem: mapItem, displaysMap: true) }
  public required init?(coder: NSCoder) { nil }

  public override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    close.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal); close.tintColor = .tertiaryLabel; close.accessibilityLabel = "Close"
    close.addAction(UIAction { [weak self] _ in self?.dismiss(animated: true) }, for: .touchUpInside)
    for part in [scroll, wait, close] as [UIView] { view.addSubview(part) }
  }
  public override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    scroll.frame = view.bounds; wait.center = CGPoint(x: view.bounds.midX, y: 90)
    close.frame = CGRect(x: view.bounds.width - 48, y: 14, width: 34, height: 34); close.isHidden = presentingViewController == nil
    if filled != view.bounds.width { fill() }
  }
  public override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    if isBeingDismissed || presentingViewController == nil { delegate?.mapItemDetailViewControllerDidFinish(self); finished?(); finished = nil }
  }
  private func fill() {
    filled = view.bounds.width
    scroll.subviews.forEach { $0.removeFromSuperview() }
    guard let mapItem else { wait.startAnimating(); return }
    wait.stopAnimating()
    let facts = CardFacts(mapItem), width = filled - 40
    var y: CGFloat = 20
    func add(_ text: String, _ font: UIFont, _ color: UIColor, _ width: CGFloat) {
      guard !text.isEmpty else { return }
      let label = UILabel(); label.text = text; label.font = font; label.textColor = color; label.numberOfLines = 2
      label.frame = CGRect(origin: CGPoint(x: 20, y: y), size: label.sizeThatFits(CGSize(width: width, height: 100))); scroll.addSubview(label); y += label.bounds.height + 3
    }
    add(facts.title, .systemFont(ofSize: 22, weight: .bold), .label, width - 34); add(facts.line, .systemFont(ofSize: 14), .secondaryLabel, width)
    y += 14
    if displaysMap {
      let map = MKMapView(frame: CGRect(x: 20, y: y, width: width, height: 150)); map.layer.cornerRadius = 12; map.clipsToBounds = true; map.isUserInteractionEnabled = false
      map.setRegion(MKCoordinateRegion(center: mapItem.placemark.coordinate, latitudinalMeters: 500, longitudinalMeters: 500), animated: false); map.addAnnotation(mapItem.placemark)
      scroll.addSubview(map); y += 166
    }
    let rows = CardRows(facts, width: width); rows.frame.origin = CGPoint(x: 20, y: y); scroll.addSubview(rows)
    scroll.contentSize = CGSize(width: filled, height: rows.frame.maxY + 24)
  }
}

/// What a map shows for the selected annotation.
/*@objc(MKSelectionAccessory)*/ /*@objcMembers*/ @preconcurrency @MainActor public final class MKSelectionAccessory: NSObject {
  @MainActor public final class MapItemDetailPresentationStyle: NSObject {
    public enum CalloutStyle: Int, Sendable { case automatic, full, compact }
    enum Kind { case automatic(UIViewController?), callout(CalloutStyle), sheet(UIViewController), openInMaps }
    let kind: Kind
    private init(_ kind: Kind) { self.kind = kind }
    public static func automatic(presentationViewController: UIViewController?) -> MapItemDetailPresentationStyle { .init(.automatic(presentationViewController)) }
    public static var callout: MapItemDetailPresentationStyle { .init(.callout(.automatic)) }
    public static func callout(_ style: CalloutStyle) -> MapItemDetailPresentationStyle { .init(.callout(style)) }
    public static func sheet(presentedFrom viewController: UIViewController) -> MapItemDetailPresentationStyle { .init(.sheet(viewController)) }
    public static var openInMaps: MapItemDetailPresentationStyle { .init(.openInMaps) }
  }
  let style: MapItemDetailPresentationStyle
  private init(_ style: MapItemDetailPresentationStyle) { self.style = style }
  public static func mapItemDetail(_ presentationStyle: MapItemDetailPresentationStyle) -> MKSelectionAccessory { .init(presentationStyle) }
}

/*@objc(MKMapItemAnnotation)*/ /*@objcMembers*/ @preconcurrency @MainActor public final class MKMapItemAnnotation: NSObject, MKAnnotation {
  public let mapItem: MKMapItem
  public nonisolated let coordinate: CLLocationCoordinate2D, title: String?
  public nonisolated var subtitle: String? { nil }
  /// Nil for an item that is nowhere.
  public init?(mapItem: MKMapItem) {
    guard CLLocationCoordinate2DIsValid(mapItem.placemark.coordinate) else { return nil }
    self.mapItem = mapItem; coordinate = mapItem.placemark.coordinate; title = mapItem.name
  }
}

extension MKMapView {
  /// Shows the card that the delegate asked for. The map's own places are looked up first.
  func present(_ accessory: MKSelectionAccessory, for annotation: any MKAnnotation) {
    if let item = (annotation as? MKMapItemAnnotation)?.mapItem { return present(accessory, item, for: annotation) }
    guard let feature = annotation as? MKMapFeatureAnnotation else { return }
    MKMapItemRequest(mapFeatureAnnotation: feature).getMapItem { [weak self] item, _ in
      MainActor.assumeIsolated {
        guard let self, let item, self.selectedAnnotations.contains(where: { $0 === annotation }) else { return }
        self.present(accessory, item, for: annotation)
      }
    }
  }
  private func present(_ accessory: MKSelectionAccessory, _ item: MKMapItem, for annotation: any MKAnnotation) {
    func sheet(_ from: UIViewController) {
      let card = MKMapItemDetailViewController(mapItem: item, displaysMap: false)
      card.sheetPresentationController?.detents = [.medium(), .large()]
      card.finished = { [weak self] in self?.shownCard = nil; self?.deselectAnnotation(annotation, animated: true) }
      shownCard = card
      from.present(card, animated: true)
    }
    func bubble(_ style: MKSelectionAccessory.MapItemDetailPresentationStyle.CalloutStyle) {
      let facts = CardFacts(item), isFull = style == .full || style == .automatic && bounds.height > 500
      showCallout(facts.title, facts.line, isFull ? CardRows(facts, width: min(bounds.width - 80, 230)) : nil)
    }
    switch accessory.style.kind {
    // Small maps have no room for a bubble.
    case .automatic(let from): if let from, bounds.width < 280 || bounds.height < 280 { sheet(from) } else { bubble(.automatic) }
    case .callout(let style): bubble(style)
    case .sheet(let from): sheet(from)
    case .openInMaps:
      let link = UIButton(type: .system, primaryAction: UIAction(title: "Open in Maps") { _ in item.openInMaps() }); link.titleLabel?.font = .systemFont(ofSize: 13); link.sizeToFit()
      showCallout(annotation.heading ?? "", "", link)
    }
  }
}
