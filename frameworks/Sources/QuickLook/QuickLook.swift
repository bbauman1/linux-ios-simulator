@_exported import QuickLookThumbnailing
import Foundation
@_exported import UIKit
// Looking at a file. Images and plain text are shown, other files by their name and size.

public protocol QLPreviewItem {
  var previewItemURL: URL? { get }
  var previewItemTitle: String? { get }
}
extension QLPreviewItem { public var previewItemTitle: String? { nil } }
// Apple gives this to NSURL, which apps make from a URL with `as`
extension URL: QLPreviewItem { public var previewItemURL: URL? { self } }
extension NSURL: QLPreviewItem { public var previewItemURL: URL? { absoluteURL } }

@MainActor @preconcurrency public protocol QLPreviewControllerDataSource: AnyObject {
  func numberOfPreviewItems(in controller: QLPreviewController) -> Int
  func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> any QLPreviewItem
}
public enum QLPreviewItemEditingMode: Int, Sendable { case disabled, updateContents, createCopy }
@MainActor @preconcurrency public protocol QLPreviewControllerDelegate: AnyObject {
  func previewControllerWillDismiss(_ controller: QLPreviewController)
  func previewControllerDidDismiss(_ controller: QLPreviewController)
  func previewController(_ controller: QLPreviewController, shouldOpen url: URL, for item: any QLPreviewItem) -> Bool
  func previewController(_ controller: QLPreviewController, frameFor item: any QLPreviewItem, inSourceView view: UnsafeMutablePointer<UIView?>) -> CGRect
  func previewController(_ controller: QLPreviewController, transitionViewFor item: any QLPreviewItem) -> UIView?
  func previewController(_ controller: QLPreviewController, editingModeFor previewItem: any QLPreviewItem) -> QLPreviewItemEditingMode
  func previewController(_ controller: QLPreviewController, didUpdateContentsOf previewItem: any QLPreviewItem)
  func previewController(_ controller: QLPreviewController, didSaveEditedCopyOf previewItem: any QLPreviewItem, at modifiedContentsURL: URL)
}
extension QLPreviewControllerDelegate {
  public func previewControllerWillDismiss(_ controller: QLPreviewController) {}
  public func previewControllerDidDismiss(_ controller: QLPreviewController) {}
  public func previewController(_ controller: QLPreviewController, shouldOpen url: URL, for item: any QLPreviewItem) -> Bool { true }
  public func previewController(_ controller: QLPreviewController, frameFor item: any QLPreviewItem, inSourceView view: UnsafeMutablePointer<UIView?>) -> CGRect { .zero }
  public func previewController(_ controller: QLPreviewController, transitionViewFor item: any QLPreviewItem) -> UIView? { nil }
  public func previewController(_ controller: QLPreviewController, editingModeFor previewItem: any QLPreviewItem) -> QLPreviewItemEditingMode { .disabled }
  public func previewController(_ controller: QLPreviewController, didUpdateContentsOf previewItem: any QLPreviewItem) {}
  public func previewController(_ controller: QLPreviewController, didSaveEditedCopyOf previewItem: any QLPreviewItem, at modifiedContentsURL: URL) {}
}

@preconcurrency @MainActor open class QLPreviewController: UIViewController, @unchecked Sendable {
  open weak var dataSource: (any QLPreviewControllerDataSource)? { didSet { reloadData() } }
  open weak var delegate: (any QLPreviewControllerDelegate)?
  open var currentPreviewItemIndex = 0 { didSet { if oldValue != currentPreviewItemIndex { refreshCurrentPreviewItem() } } }
  open var currentPreviewItem: (any QLPreviewItem)? {
    guard let dataSource, currentPreviewItemIndex >= 0, currentPreviewItemIndex < dataSource.numberOfPreviewItems(in: self) else { return nil }
    return dataSource.previewController(self, previewItemAt: currentPreviewItemIndex)
  }
  private let bar = UINavigationBar(), item = UINavigationItem()
  private var shown: UIView?
  open class func canPreview(_ item: any QLPreviewItem) -> Bool { item.previewItemURL?.isFileURL ?? false }

  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    for (direction, action) in [(UISwipeGestureRecognizer.Direction.left, #selector(next(_:))), (.right, #selector(previous(_:)))] {
      let swipe = UISwipeGestureRecognizer(target: self, action: action)
      swipe.direction = direction
      view.addGestureRecognizer(swipe)
    }
    refreshCurrentPreviewItem()
  }
  open override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated)
    if navigationController == nil, bar.superview == nil {
      item.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finish))
      bar.items = [item]
      view.addSubview(bar)
      view.setNeedsLayout()
    }
  }
  open override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); if isBeingDismissed { delegate?.previewControllerWillDismiss(self) } }
  open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); if isBeingDismissed || presentingViewController == nil && navigationController == nil { delegate?.previewControllerDidDismiss(self) } }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    var area = view.bounds.inset(by: view.safeAreaInsets)
    if bar.superview != nil {
      let height = bar.sizeThatFits(area.size).height
      bar.frame = CGRect(x: area.minX, y: area.minY, width: area.width, height: height)
      area = area.divided(atDistance: height, from: .minYEdge).remainder
    }
    if shown?.frame != area { shown?.frame = area }
  }
  open func reloadData() { refreshCurrentPreviewItem() }
  open func refreshCurrentPreviewItem() {
    guard isViewLoaded else { return }
    shown?.removeFromSuperview()
    let url = currentPreviewItem?.previewItemURL, title = currentPreviewItem?.previewItemTitle ?? url?.lastPathComponent
    item.title = title; navigationItem.title = title
    let made = url.map(Self.content) ?? Self.message("Nothing to show")
    view.insertSubview(made, at: 0)
    shown = made
    view.setNeedsLayout()
  }
  private static func message(_ text: String) -> UILabel {
    let l = UILabel(); l.text = text; l.numberOfLines = 0; l.textAlignment = .center; l.textColor = .secondaryLabel; return l
  }
  private static func content(_ url: URL) -> UIView {
    guard url.isFileURL, let data = try? Data(contentsOf: url) else { return message("\(url.lastPathComponent)\nThe file can't be read") }
    if let image = UIImage(data: data) { let v = UIImageView(image: image); v.contentMode = .scaleAspectFit; v.clipsToBounds = true; v.isAccessibilityElement = true; v.accessibilityLabel = url.lastPathComponent; return v }
    if data.count < 1 << 20, !data.contains(0), let text = String(data: data, encoding: .utf8) { let v = UITextView(); v.text = text; v.isEditable = false; v.font = .monospacedSystemFont(ofSize: 13, weight: .regular); return v }
    return message("\(url.lastPathComponent)\n\(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file))")
  }
  private func move(_ by: Int) { let i = currentPreviewItemIndex + by; if let n = dataSource?.numberOfPreviewItems(in: self), (0..<n).contains(i) { currentPreviewItemIndex = i } }
  @objc private func next(_ g: UISwipeGestureRecognizer) { move(1) }
  @objc private func previous(_ g: UISwipeGestureRecognizer) { move(-1) }
  @objc private func finish() { dismiss(animated: true) }
}
