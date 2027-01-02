import Foundation
import UIKit

/// A slider that changes nothing you can hear
@preconcurrency @MainActor open class MPVolumeView: UIView, @unchecked Sendable {
  private let slider = UISlider()
  open var showsVolumeSlider = true { didSet { slider.isHidden = !showsVolumeSlider } }
  open var showsRouteButton = true
  public override init(frame: CGRect) { super.init(frame: frame); slider.value = 0.5; addSubview(slider) }
  public required init?(coder: NSCoder) { super.init(coder: coder); slider.value = 0.5; addSubview(slider) }
  open override func layoutSubviews() { super.layoutSubviews(); slider.frame = volumeSliderRect(forBounds: bounds) }
  open override func sizeThatFits(_ size: CGSize) -> CGSize { CGSize(width: size.width, height: 34) }
  open func maximumVolumeSliderImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  open func minimumVolumeSliderImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  open func setMaximumVolumeSliderImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
  open func setMinimumVolumeSliderImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
  open func setVolumeThumbImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
  /// The slider fills the view.
  open func volumeSliderRect(forBounds bounds: CGRect) -> CGRect { bounds }
  open func volumeThumbImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  open func volumeThumbRect(forBounds: CGRect, volumeSliderRect: CGRect, value: Float) -> CGRect { _idle(); return .zero }
  open func routeButtonImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  open func routeButtonRect(forBounds: CGRect) -> CGRect { _idle(); return .zero }
  open func setRouteButtonImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
}

@MainActor @preconcurrency public protocol MPMediaPickerControllerDelegate: AnyObject {
  func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection)
  func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController)
}
extension MPMediaPickerControllerDelegate {
  public func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection) {}
  public func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController) {}
}
/// The songs of the library, with a Cancel button
@preconcurrency @MainActor open class MPMediaPickerController: UIViewController, UITableViewDataSource, UITableViewDelegate, @unchecked Sendable {
  private lazy var songs = MPMediaQuery.songs().items ?? []
  private var picked: [MPMediaItem] = []
  public let mediaTypes: MPMediaType
  open weak var delegate: (any MPMediaPickerControllerDelegate)?
  open var allowsPickingMultipleItems = false, showsCloudItems = true, showsItemsWithProtectedAssets = true, prompt: String?
  public init(mediaTypes: MPMediaType) { self.mediaTypes = mediaTypes; super.init(nibName: nil, bundle: nil) }
  public convenience init() { self.init(mediaTypes: .any) }
  public required init?(coder: NSCoder) { mediaTypes = .any; super.init(coder: coder) }
  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    let table = UITableView(frame: view.bounds.inset(by: UIEdgeInsets(top: 60, left: 0, bottom: 0, right: 0)))
    table.autoresizingMask = [.flexibleWidth, .flexibleHeight]; table.dataSource = self; table.delegate = self; table.isHidden = songs.isEmpty; view.addSubview(table)
    let text = UILabel(); text.isHidden = !songs.isEmpty; text.text = "No Music"; text.textColor = .secondaryLabel; text.font = .preferredFont(forTextStyle: .title2); text.sizeToFit()
    text.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY); text.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
    let cancel = UIButton(type: .system, primaryAction: UIAction(title: "Cancel") { [weak self] _ in guard let self else { return }; self.delegate?.mediaPickerDidCancel(self) })
    cancel.sizeToFit(); cancel.frame.origin = CGPoint(x: 16, y: 16)
    view.addSubview(text); view.addSubview(cancel)
    guard allowsPickingMultipleItems else { return }
    let done = UIButton(type: .system, primaryAction: UIAction(title: "Done") { [weak self] _ in guard let self else { return }; if self.picked.isEmpty { self.delegate?.mediaPickerDidCancel(self) } else { self.pick() } })
    done.sizeToFit(); done.frame.origin = CGPoint(x: view.bounds.width - done.bounds.width - 16, y: 16); done.autoresizingMask = .flexibleLeftMargin; view.addSubview(done)
  }
  private func pick() { delegate?.mediaPicker(self, didPickMediaItems: MPMediaItemCollection(items: picked)) }
  open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { songs.count }
  open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let song = songs[indexPath.row], cell = tableView.dequeueReusableCell(withIdentifier: "song") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "song")
    cell.textLabel?.text = song.title; cell.detailTextLabel?.text = [song.artist, song.albumTitle].compactMap { $0 }.joined(separator: " — "); cell.accessoryType = picked.contains { $0 === song } ? .checkmark : .none; return cell
  }
  open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    let song = songs[indexPath.row]; tableView.deselectRow(at: indexPath, animated: true)
    if let at = picked.firstIndex(where: { $0 === song }) { picked.remove(at: at) } else { picked.append(song) }
    if allowsPickingMultipleItems { tableView.reloadRows(at: [indexPath], with: .none) } else { pick() }
  }
}
