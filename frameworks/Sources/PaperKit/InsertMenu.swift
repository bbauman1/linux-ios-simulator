import PencilKit
import UIKit

extension ShapeConfiguration.Shape {
  var title: String { switch self { case .rectangle: "Rectangle"; case .ellipse: "Ellipse"; case .line: "Line"; case .chatBubble: "Chat Bubble"; case .roundedRectangle: "Rounded Rectangle"; case .regularPolygon: "Polygon"; case .star: "Star"; case .arrowShape: "Arrow Shape" } }
}
/// The menu behind a plus button: a text box, shapes, lines, a magnifier and the app's own entries
@preconcurrency @MainActor open class MarkupEditViewController: UIViewController, @unchecked Sendable {
  @preconcurrency @MainActor public protocol Delegate: AnyObject {
    func markupEditViewController(_ markupEditViewController: MarkupEditViewController, insertNewShape type: ShapeConfiguration.Shape)
    func markupEditViewControllerInsertNewTextbox(_ markupEditViewController: MarkupEditViewController)
    func markupEditViewController(_ markupEditViewController: MarkupEditViewController, insertNewLineWithStartMarker lineStartMarker: Bool, endMarker lineEndMarker: Bool)
    func markupEditViewController(_ markupEditViewController: MarkupEditViewController, insertNewContents toInsert: PaperMarkup)
  }
  public weak var delegate: (any Delegate)?
  public let supportedFeatureSet: FeatureSet
  private let extra: [UIMenuElement]
  public init(supportedFeatureSet: FeatureSet, additionalActions: [UIMenuElement] = []) { self.supportedFeatureSet = supportedFeatureSet; extra = additionalActions; super.init(nibName: nil, bundle: nil); preferredContentSize = CGSize(width: 264, height: height) }
  public required init?(coder: NSCoder) { supportedFeatureSet = .latest; extra = []; super.init(coder: coder) }

  /// Stays a small popover on an iPhone too, unless the app says otherwise
  open override var modalPresentationStyle: UIModalPresentationStyle { didSet { if modalPresentationStyle == .popover, popoverPresentationController?.delegate == nil { popoverPresentationController?.delegate = self } } }

  private enum Tile { case shape(ShapeConfiguration.Shape), line(Bool, Bool) }
  private var tiles: [Tile] {
    let shapes = ShapeConfiguration.Shape.allCases.filter { $0 != .line && supportedFeatureSet.shapes.contains($0) }.map(Tile.shape), marks = supportedFeatureSet.lineMarkerPositions; guard supportedFeatureSet.shapes.contains(.line) else { return shapes }
    return [(FeatureSet.LineMarkerPositions.plain, false, false), (.single, false, true), (.double, true, true)].filter { marks.contains($0.0) }.map { .line($0.1, $0.2) } + shapes
  }
  private var rows: [(title: String, symbol: UIImage?, on: Bool, work: () -> Void)] {
    var all: [(title: String, symbol: UIImage?, on: Bool, work: () -> Void)] = []
    if supportedFeatureSet.contains(.text) { all.append(("Text Box", UIImage(systemName: "textbox") ?? UIImage(systemName: "textformat"), true, { [unowned self] in delegate?.markupEditViewControllerInsertNewTextbox(self) })) }
    if supportedFeatureSet.contains(.loupes) { all.append(("Magnifier", UIImage(systemName: "magnifyingglass"), true, { [unowned self] in var new = PaperMarkup(bounds: CGRect(x: 0, y: 0, width: 120, height: 120)); new.subelements.append(LoupeMarkup(frame: new.bounds)); delegate?.markupEditViewController(self, insertNewContents: new) })) }
    func add(_ list: [UIMenuElement]) { for one in list { if let menu = one as? UIMenu { add(menu.children) } else if let action = one as? UIAction, !action.attributes.contains(.hidden) { all.append((action.title, action.image, !action.attributes.contains(.disabled), { UIButton(primaryAction: action).sendActions(for: .primaryActionTriggered) })) } } }; add(extra); return all
  }
  private var height: CGFloat { CGFloat((tiles.count + 3) / 4) * 60 + CGFloat(rows.count) * 48 + 24 }
  open override func viewDidLoad() {
    super.viewDidLoad(); if !(presentingViewController != nil && modalPresentationStyle == .popover) { view.backgroundColor = .systemBackground }
    let column = UIStackView(); column.axis = .vertical; column.translatesAutoresizingMaskIntoConstraints = false; let scroll = UIScrollView(); scroll.frame = view.bounds; scroll.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(scroll); scroll.addSubview(column)
    NSLayoutConstraint.activate([column.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 12), column.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -12), column.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 12), column.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -12), column.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -24)])
    let tiles = tiles; for start in stride(from: 0, to: tiles.count, by: 4) {
      let line = UIStackView(); line.distribution = .fillEqually; line.heightAnchor.constraint(equalToConstant: 60).isActive = true
      for i in start..<start + 4 { line.addArrangedSubview(i < tiles.count ? button(tiles[i]) : UIView()) }; column.addArrangedSubview(line)
    }
    for row in rows {
      var look = UIButton.Configuration.plain(); look.title = row.title; look.image = row.symbol; look.imagePadding = 12; look.baseForegroundColor = .label; look.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8)
      let new = UIButton(configuration: look, primaryAction: UIAction { [weak self] _ in self?.choose(row.work) }); new.contentHorizontalAlignment = .leading; new.isEnabled = row.on; new.heightAnchor.constraint(equalToConstant: 48).isActive = true; column.addArrangedSubview(new)
    }
  }
  private func button(_ tile: Tile) -> UIButton {
    let shape: ShapeMarkup, name: String, box = CGRect(x: 4, y: 4, width: 28, height: 28), ink = UIColor.black.cgColor
    switch tile { case .shape(let type): var one = ShapeMarkup(configuration: ShapeConfiguration(type: type, fillColor: nil, strokeColor: ink, lineWidth: 2), frame: box); if type == .arrowShape || type == .chatBubble { one.frame = box.insetBy(dx: 0, dy: 3) }; shape = one; name = type.title
    case .line(let a, let b): var one = ShapeMarkup(shape: .line(start: CGPoint(x: 0, y: 1), end: CGPoint(x: 1, y: 0)), frame: box, strokeColor: ink, lineWidth: 2); one.startLineMarker = a ? .arrow : .none; one.endLineMarker = b ? .arrow : .none; shape = one; name = a ? "Double Arrow" : b ? "Arrow" : "Line" }
    var paper = PaperMarkup(bounds: CGRect(x: 0, y: 0, width: 36, height: 36)); paper.subelements.append(shape); let picture = UIGraphicsImageRenderer(size: paper.bounds.size).image { paper.paint($0.cgContext, frame: paper.bounds, options: RenderingOptions()) }.withRenderingMode(.alwaysTemplate)
    let new = UIButton(type: .system, primaryAction: UIAction { [weak self] _ in self?.choose { [weak self] in guard let self else { return }; switch tile { case .shape(let type): delegate?.markupEditViewController(self, insertNewShape: type); case .line(let a, let b): delegate?.markupEditViewController(self, insertNewLineWithStartMarker: a, endMarker: b) } } }); new.setImage(picture, for: .normal); new.tintColor = .label; new.accessibilityLabel = name; return new
  }
  private func choose(_ work: @escaping () -> Void) { work(); if presentingViewController != nil { dismiss(animated: true) } }
}
extension MarkupEditViewController: UIPopoverPresentationControllerDelegate { public func adaptivePresentationStyle(for controller: UIPresentationController, traitCollection: UITraitCollection) -> UIModalPresentationStyle { .none } }
