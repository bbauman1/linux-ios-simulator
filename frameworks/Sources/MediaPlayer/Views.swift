import Foundation
import UIKit

/// A slider that changes nothing you can hear
open class MPVolumeView: UIView {
  private let slider = UISlider()
  open var showsVolumeSlider = true { didSet { slider.isHidden = !showsVolumeSlider } }
  open var showsRouteButton = true
  public override init(frame: CGRect) { super.init(frame: frame); slider.value = 0.5; addSubview(slider) }
  public required init?(coder: NSCoder) { super.init(coder: coder); slider.value = 0.5; addSubview(slider) }
  open override func layoutSubviews() { super.layoutSubviews(); slider.frame = bounds }
  open override func sizeThatFits(_ size: CGSize) -> CGSize { CGSize(width: size.width, height: 34) }
}

@MainActor @preconcurrency public protocol MPMediaPickerControllerDelegate: AnyObject {
  func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection)
  func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController)
}
extension MPMediaPickerControllerDelegate {
  public func mediaPicker(_ mediaPicker: MPMediaPickerController, didPickMediaItems mediaItemCollection: MPMediaItemCollection) {}
  public func mediaPickerDidCancel(_ mediaPicker: MPMediaPickerController) {}
}
/// An empty library with a Cancel button
open class MPMediaPickerController: UIViewController {
  public let mediaTypes: MPMediaType
  open weak var delegate: (any MPMediaPickerControllerDelegate)?
  open var allowsPickingMultipleItems = false, showsCloudItems = true, showsItemsWithProtectedAssets = true, prompt: String?
  public init(mediaTypes: MPMediaType) { self.mediaTypes = mediaTypes; super.init(nibName: nil, bundle: nil) }
  public convenience init() { self.init(mediaTypes: .any) }
  public required init?(coder: NSCoder) { mediaTypes = .any; super.init(coder: coder) }
  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    let text = UILabel(); text.text = "No Music"; text.textColor = .secondaryLabel; text.font = .preferredFont(forTextStyle: .title2); text.sizeToFit()
    text.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY); text.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
    let cancel = UIButton(type: .system, primaryAction: UIAction(title: "Cancel") { [weak self] _ in guard let self else { return }; self.delegate?.mediaPickerDidCancel(self) })
    cancel.sizeToFit(); cancel.frame.origin = CGPoint(x: 16, y: 16)
    view.addSubview(text); view.addSubview(cancel)
  }
}
