// Stickers: a picture file with limits, a view that shows and animates it, and the grid of the sticker browser.
import CoreGraphics
import Foundation
import ImageIO
import UIKit

func _problem(_ domain: String, _ code: MSMessageErrorCode, _ text: String) -> NSError { NSError(domain: domain, code: code.rawValue, userInfo: [NSLocalizedDescriptionKey: text]) }

open class MSSticker: NSObject, @unchecked Sendable {
  public let imageFileURL: URL, localizedDescription: String
  /// The file has to be there, a PNG, APNG, GIF or JPEG, and at most 500 KB: the limits that Apple documents.
  public init(contentsOfFileURL url: URL, localizedDescription: String) throws {
    func fail(_ code: MSMessageErrorCode, _ text: String) -> NSError { _problem(MSStickersErrorDomain, code, text) }
    guard url.isFileURL else { throw fail(.improperFileURL, "The sticker's address is not a file.") }
    guard FileManager.default.fileExists(atPath: url.path) else { throw fail(.fileNotFound, "The sticker's file was not found.") }
    guard let data = try? Data(contentsOf: url) else { throw fail(.fileUnreadable, "The sticker's file could not be read.") }
    guard data.count <= 500 * 1024 else { throw fail(.stickerFileImproperFileSize, "The sticker's file is larger than 500 KB.") }
    let start = [UInt8](data.prefix(4))
    guard start.starts(with: [0x89, 0x50, 0x4E, 0x47]) || start.starts(with: [0x47, 0x49, 0x46]) || start.starts(with: [0xFF, 0xD8, 0xFF]) else { throw fail(.stickerFileImproperFileFormat, "A sticker is a PNG, APNG, GIF or JPEG file.") }
    imageFileURL = url; self.localizedDescription = localizedDescription
  }
}

@MainActor private func frames(of sticker: MSSticker) -> (pictures: [UIImage], duration: TimeInterval) {
  guard let source = CGImageSourceCreateWithURL(sticker.imageFileURL as CFURL, nil) else { return ([], 0) }
  var pictures: [UIImage] = [], duration = 0.0
  for index in 0..<CGImageSourceGetCount(source) {
    guard let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
    pictures.append(UIImage(cgImage: image))
    let all = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any]
    var delay = 0.0
    if let gif = all?[kCGImagePropertyGIFDictionary as String] as? [String: Any] { delay = (gif[kCGImagePropertyGIFUnclampedDelayTime as String] as? Double) ?? (gif[kCGImagePropertyGIFDelayTime as String] as? Double) ?? 0 }
    if let png = all?[kCGImagePropertyPNGDictionary as String] as? [String: Any] { delay = (png[kCGImagePropertyAPNGUnclampedDelayTime as String] as? Double) ?? (png[kCGImagePropertyAPNGDelayTime as String] as? Double) ?? 0 }
    duration += delay > 0 ? delay : 0.1
  }
  return (pictures, pictures.count > 1 ? duration : 0)
}

@preconcurrency @MainActor open class MSStickerView: UIView, @unchecked Sendable {
  private let picture = UIImageView()
  open var sticker: MSSticker? { didSet { load() } }
  /// The length of one round of the sticker's animation, 0 for a still one.
  public private(set) var animationDuration: TimeInterval = 0
  public override init(frame: CGRect) { super.init(frame: frame); start() }
  public init(frame: CGRect, sticker: MSSticker?) { self.sticker = sticker; super.init(frame: frame); start() }
  public required init?(coder: NSCoder) { super.init(coder: coder); start() }
  private func start() { picture.contentMode = .scaleAspectFit; addSubview(picture); isAccessibilityElement = true; load() }
  private func load() {
    let (pictures, duration) = sticker.map { frames(of: $0) } ?? ([], 0)
    picture.stopAnimating(); picture.image = pictures.first; animationDuration = duration
    picture.animationImages = pictures.count > 1 ? pictures : nil; picture.animationDuration = duration
    accessibilityLabel = sticker?.localizedDescription; invalidateIntrinsicContentSize()
  }
  open override func layoutSubviews() { super.layoutSubviews(); picture.frame = bounds }
  open override var intrinsicContentSize: CGSize { picture.image?.size ?? CGSize(width: UIView.noIntrinsicMetric, height: UIView.noIntrinsicMetric) }
  open override func sizeThatFits(_ size: CGSize) -> CGSize { picture.image?.size ?? .zero }
  open func startAnimating() { if animationDuration > 0 { picture.startAnimating() } }
  open func stopAnimating() { picture.stopAnimating() }
  open func isAnimating() -> Bool { picture.isAnimating }
}

/// A grid of stickers: four, three or two next to each other on an iPhone, by size.
@preconcurrency @MainActor open class MSStickerBrowserView: UIView, @unchecked Sendable {
  private let scroll = UIScrollView()
  private var cells: [MSStickerView] = []
  open weak var dataSource: (any MSStickerBrowserViewDataSource)? { didSet { reloadData() } }
  public private(set) var stickerSize: MSStickerSize = .regular
  open var contentInset: UIEdgeInsets { get { scroll.contentInset } set { scroll.contentInset = newValue } }
  open var contentOffset: CGPoint { get { scroll.contentOffset } set { scroll.contentOffset = newValue } }
  /// What a tap on a sticker does; in Messages it goes into the text field.
  var chosen: ((MSSticker) -> Void)?
  public override init(frame: CGRect) { super.init(frame: frame); addSubview(scroll) }
  public init(frame: CGRect, stickerSize: MSStickerSize) { self.stickerSize = stickerSize; super.init(frame: frame); addSubview(scroll) }
  public required init?(coder: NSCoder) { super.init(coder: coder); addSubview(scroll) }
  open func setContentOffset(_ offset: CGPoint, animated: Bool) { scroll.setContentOffset(offset, animated: animated) }
  open func reloadData() {
    cells.forEach { $0.removeFromSuperview() }; cells = []
    guard let dataSource else { return }
    for index in 0..<dataSource.numberOfStickers(in: self) {
      let cell = MSStickerView(frame: .zero, sticker: dataSource.stickerBrowserView(self, stickerAt: index)); cell.startAnimating()
      cell.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))); scroll.addSubview(cell); cells.append(cell)
    }
    setNeedsLayout()
  }
  @objc private func tapped(_ tap: UITapGestureRecognizer) { if let sticker = (tap.view as? MSStickerView)?.sticker { chosen?(sticker) } }
  open override func layoutSubviews() {
    super.layoutSubviews(); scroll.frame = bounds
    let columns = switch stickerSize { case .small: 4; case .regular: 3; case .large: 2 }
    let gap = 8.0, side = max(0, (bounds.width - contentInset.left - contentInset.right - gap * Double(columns + 1)) / Double(columns))
    for (index, cell) in cells.enumerated() { cell.frame = CGRect(x: gap + Double(index % columns) * (side + gap), y: gap + Double(index / columns) * (side + gap), width: side, height: side) }
    let rows = (cells.count + columns - 1) / columns
    scroll.contentSize = CGSize(width: bounds.width - contentInset.left - contentInset.right, height: rows == 0 ? 0 : gap + Double(rows) * (side + gap))
  }
}

@preconcurrency @MainActor open class MSStickerBrowserViewController: UIViewController, MSStickerBrowserViewDataSource, @unchecked Sendable {
  public let stickerSize: MSStickerSize
  public private(set) lazy var stickerBrowserView = MSStickerBrowserView(frame: CGRect(x: 0, y: 0, width: 320, height: 320), stickerSize: stickerSize)
  public init(stickerSize: MSStickerSize) { self.stickerSize = stickerSize; super.init(nibName: nil, bundle: nil) }
  public required init?(coder: NSCoder) { stickerSize = .regular; super.init(coder: coder) }
  open override func viewDidLoad() {
    super.viewDidLoad(); stickerBrowserView.frame = view.bounds; stickerBrowserView.autoresizingMask = [.flexibleWidth, .flexibleHeight]; view.addSubview(stickerBrowserView)
    stickerBrowserView.dataSource = self
    stickerBrowserView.chosen = { [weak self] sticker in var parent = self?.parent; while let it = parent { if let app = it as? MSMessagesAppViewController { app.activeConversation?.insert(sticker, completionHandler: nil); return }; parent = it.parent } }
  }
  open func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int { 0 }
  open func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker { fatalError("A sticker browser has to override stickerBrowserView(_:stickerAt:)") }
}
