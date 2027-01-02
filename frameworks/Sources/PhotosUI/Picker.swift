#if canImport(UIKit)
@_exported import Photos
@_exported import UIKit
// The picker for UIKit. Apple's runs outside the app, so it needs no permission, and an app sees only what was chosen.

public struct PHPickerConfiguration: Hashable, Sendable {
  public enum AssetRepresentationMode: Int, Sendable { case automatic, current, compatible }
  public enum Selection: Int, Sendable { case `default`, ordered, continuous, continuousAndOrdered }
  public enum Mode: Int, Sendable { case `default`, compact }
  public struct Update: Hashable, Sendable { public var selectionLimit: Int?, edgesWithoutContentMargins: NSDirectionalRectEdge?; public init() {} ; public func hash(into h: inout Hasher) { h.combine(selectionLimit) }; public static func == (a: Self, b: Self) -> Bool { a.selectionLimit == b.selectionLimit } }
  public var preferredAssetRepresentationMode = AssetRepresentationMode.automatic, selection = Selection.default, mode = Mode.default
  /// 0 means as many as the person likes
  public var selectionLimit = 1
  public var filter: PHPickerFilter?, preselectedAssetIdentifiers: [String] = [], disabledCapabilities: PHPickerCapabilities = []
  let knowsLibrary: Bool
  public init() { knowsLibrary = false }
  public init(photoLibrary: PHPhotoLibrary) { knowsLibrary = true }
}
public struct PHPickerResult: Hashable, @unchecked Sendable {
  public let itemProvider: NSItemProvider, assetIdentifier: String?
  let id: String
  public static func == (a: Self, b: Self) -> Bool { a.id == b.id }
  public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
@MainActor @preconcurrency public protocol PHPickerViewControllerDelegate: AnyObject { func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) }

private final class PhotoCell: UICollectionViewCell {
  let picture = UIImageView(), badge = UILabel(), film = UIImageView(image: UIImage(systemName: "video.fill"))
  var asset: _PhotoAsset?
  override init(frame: CGRect) {
    super.init(frame: frame)
    contentView.backgroundColor = .secondarySystemFill; contentView.clipsToBounds = true
    picture.contentMode = .scaleAspectFill; picture.clipsToBounds = true; film.tintColor = .white
    badge.textColor = .white; badge.font = .systemFont(ofSize: 13, weight: .bold); badge.textAlignment = .center
    badge.backgroundColor = .systemBlue; badge.layer.cornerRadius = 12; badge.layer.borderWidth = 1.5; badge.layer.borderColor = UIColor.white.cgColor; badge.clipsToBounds = true
    for v in [picture, film, badge] { contentView.addSubview(v) }
    isAccessibilityElement = true
  }
  required init?(coder: NSCoder) { fatalError() }
  override func layoutSubviews() {
    super.layoutSubviews()
    let b = contentView.bounds
    picture.frame = b; badge.frame = CGRect(x: b.maxX - 29, y: b.maxY - 29, width: 24, height: 24); film.frame = CGRect(x: 6, y: b.maxY - 20, width: 20, height: 14)
  }
}

@MainActor @preconcurrency open class PHPickerViewController: UIViewController, @unchecked Sendable {
  public private(set) var configuration: PHPickerConfiguration
  open weak var delegate: (any PHPickerViewControllerDelegate)?
  private var assets: [_PhotoAsset] = [], chosen: [String] = []
  private let bar = UINavigationBar(), item = UINavigationItem(title: "Photos"), layout = UICollectionViewFlowLayout()
  private lazy var grid = UICollectionView(frame: .zero, collectionViewLayout: layout)
  private lazy var add = UIBarButtonItem(title: "Add", style: .done, target: self, action: #selector(finish))
  private static let pictures = NSCache<NSString, UIImage>()

  public init(configuration: PHPickerConfiguration) {
    self.configuration = configuration
    super.init(nibName: nil, bundle: nil)
    modalPresentationStyle = .pageSheet
    chosen = configuration.knowsLibrary ? configuration.preselectedAssetIdentifiers : []
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  private var isMultiple: Bool { configuration.selectionLimit != 1 }
  private var isOrdered: Bool { [.ordered, .continuousAndOrdered].contains(configuration.selection) }
  private var isContinuous: Bool { [.continuous, .continuousAndOrdered].contains(configuration.selection) }

  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    assets = _PhotoLibrary.shared.assets().filter { configuration.filter?._accepts($0) ?? true }
    if !isContinuous { item.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancel)); if isMultiple { item.rightBarButtonItem = add } }
    bar.items = [item]
    layout.minimumLineSpacing = 2; layout.minimumInteritemSpacing = 2
    if configuration.mode == .compact { layout.scrollDirection = .horizontal }
    grid.backgroundColor = .systemBackground; grid.dataSource = self; grid.delegate = self; grid.register(PhotoCell.self, forCellWithReuseIdentifier: "photo")
    if assets.isEmpty { let l = UILabel(); l.text = "No Photos"; l.font = .systemFont(ofSize: 22, weight: .bold); l.textColor = .secondaryLabel; l.textAlignment = .center; grid.backgroundView = l }
    view.addSubview(grid); view.addSubview(bar)
    fill()
  }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    let b = view.bounds, isCompact = configuration.mode == .compact, top = isCompact ? 0 : view.safeAreaInsets.top + (view.safeAreaInsets.top == 0 ? 6 : 0)
    bar.isHidden = isCompact || isContinuous
    bar.frame = CGRect(x: 0, y: top, width: b.width, height: 44)
    grid.frame = bar.isHidden ? b : CGRect(x: 0, y: bar.frame.maxY, width: b.width, height: b.height - bar.frame.maxY)
    let side = isCompact ? b.height : ((b.width - 4) / 3).rounded(.down)
    if side > 0, layout.itemSize.width != side { layout.itemSize = CGSize(width: side, height: side); layout.invalidateLayout() }
  }
  private func fill() {
    add.isEnabled = !chosen.isEmpty || chosen != configuration.preselectedAssetIdentifiers
    item.title = chosen.isEmpty || !isMultiple ? "Photos" : chosen.count == 1 ? "1 Photo Selected" : "\(chosen.count) Photos Selected"
    for case let c as PhotoCell in grid.visibleCells { mark(c) }
  }
  private func mark(_ c: PhotoCell) {
    let i = c.asset.flatMap { chosen.firstIndex(of: $0.id) }
    c.badge.isHidden = i == nil || !isMultiple
    c.badge.text = isOrdered ? i.map { "\($0 + 1)" } : "✓"
    c.picture.alpha = i == nil || !isMultiple ? 1 : 0.75
    c.accessibilityTraits = i == nil ? .button : [.button, .selected]
  }
  private func results() -> [PHPickerResult] {
    chosen.compactMap { id in _PhotoLibrary.shared.asset(id: id).map { PHPickerResult(itemProvider: $0.itemProvider(), assetIdentifier: configuration.knowsLibrary ? id : nil, id: id) } }
  }
  /// The app closes the picker, as with Apple's.
  @objc private func finish() { delegate?.picker(self, didFinishPicking: results()) }
  @objc private func cancel() { chosen = configuration.knowsLibrary ? configuration.preselectedAssetIdentifiers : []; delegate?.picker(self, didFinishPicking: results()) }

  open func updatePicker(using update: PHPickerConfiguration.Update) { if let n = update.selectionLimit { configuration.selectionLimit = n; fill() } }
  open func deselectAssets(withIdentifiers identifiers: [String]) { chosen.removeAll(where: identifiers.contains); fill() }
  open func moveAsset(withIdentifier identifier: String, afterAssetWithIdentifier after: String?) {
    guard let from = chosen.firstIndex(of: identifier) else { return }
    chosen.remove(at: from); chosen.insert(identifier, at: after.flatMap { chosen.firstIndex(of: $0) }.map { $0 + 1 } ?? 0); fill()
  }
  open func scrollToInitialPosition() { grid.setContentOffset(.zero, animated: true) }
  open func zoomIn() {}
  open func zoomOut() {}
}
extension PHPickerViewController: UICollectionViewDataSource, UICollectionViewDelegate {
  public func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { assets.count }
  public func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
    let c = collectionView.dequeueReusableCell(withReuseIdentifier: "photo", for: indexPath) as! PhotoCell, a = assets[indexPath.item]
    c.asset = a; c.film.isHidden = !a.isVideo; c.accessibilityLabel = (a.isVideo ? "Video, " : "Photo, ") + a.id; mark(c)
    let key = "\(a.id) \(a.date.timeIntervalSince1970)" as NSString
    c.picture.image = Self.pictures.object(forKey: key)
    if c.picture.image == nil {
      DispatchQueue.global(qos: .userInitiated).async {
        nonisolated(unsafe) let i = (a.isVideo ? _filmStill(a, 480) : a.image(maxPixelSize: 480)).map { UIImage(cgImage: $0) }
        DispatchQueue.main.async { [weak c] in
          if let i { Self.pictures.setObject(i, forKey: key) }
          if c?.asset == a { c?.picture.image = i }
        }
      }
    }
    return c
  }
  public func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
    collectionView.deselectItem(at: indexPath, animated: false)
    let id = assets[indexPath.item].id
    guard isMultiple else { chosen = [id]; finish(); return }
    if let i = chosen.firstIndex(of: id) { chosen.remove(at: i) } else if configuration.selectionLimit == 0 || chosen.count < configuration.selectionLimit { chosen.append(id) } else { return }
    fill()
    if isContinuous { finish() }
  }
}
#endif

/// The word on the button that takes the pictures (iOS 27.3)
public enum PHPickerPrimaryButtonType: Int, Sendable { case automatic, hidden, add, choose, `continue`, done, edit, next, save
  /// Nil when the picker decides
  public var _title: String? { switch self { case .automatic, .hidden: nil; case .add: "Add"; case .choose: "Choose"; case .continue: "Continue"; case .done: "Done"; case .edit: "Edit"; case .next: "Next"; case .save: "Save" } }
}
/// The word on the button at the other side (iOS 27.3)
public enum PHPickerSecondaryButtonType: Int, Sendable { case automatic, hidden, back, cancel, clear, close
  public var _title: String? { switch self { case .automatic, .hidden: nil; case .back: "Back"; case .cancel: "Cancel"; case .clear: "Clear"; case .close: "Close" } }
}
/// What the picker takes out of the pictures it hands over.
public struct PHPickerMetadataOptions: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let removeLocation = Self(rawValue: 1), removeCaptions = Self(rawValue: 2), removeKeywords = Self(rawValue: 4), removeAppleReferenceImage = Self(rawValue: 8)
}
public enum PHSharedAlbumCreationSharingPolicy: Int, Sendable { case `private`, `public` }
