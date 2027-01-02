@_exported import Foundation
import FoundationAdditions
@_exported import _LinkPresentationCore
import UIKit

/// A page's picture above its title and site, in a rounded box. Apple's layouts for videos, music and the like are not here,
/// and the look is from memory, not measured.
@preconcurrency @MainActor open class LPLinkView: UIView, @unchecked Sendable {
  open var metadata: LPLinkMetadata { didSet { show() } }
  private let picture = UIImageView(), title = UILabel(), site = UILabel()
  private var loads = 0

  public init(metadata: LPLinkMetadata) { self.metadata = metadata; super.init(frame: .zero); prepare(); show() }
  public convenience init(url: URL) { let metadata = LPLinkMetadata(); metadata.originalURL = url; metadata.url = url; self.init(metadata: metadata) }
  public required init?(coder: NSCoder) { metadata = LPLinkMetadata(); super.init(coder: coder); prepare() }

  private func prepare() {
    backgroundColor = .secondarySystemBackground; layer.cornerRadius = 12; clipsToBounds = true
    picture.contentMode = .scaleAspectFill; picture.clipsToBounds = true
    title.font = .systemFont(ofSize: 13, weight: .semibold); title.numberOfLines = 2
    site.font = .systemFont(ofSize: 12); site.textColor = .secondaryLabel
    [picture, title, site].forEach { addSubview($0) }
    addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(open)))
  }
  @objc private func open() { if let url = metadata.originalURL ?? metadata.url { UIApplication.shared.open(url) } }
  private func show() {
    let host = (metadata.url ?? metadata.originalURL)?.host ?? "", name = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    title.text = metadata.title ?? name; site.text = metadata.title == nil ? nil : name; picture.image = nil
    loads += 1
    let load = loads
    if let provider = metadata.imageProvider {
      _ = provider.loadDataRepresentation(forTypeIdentifier: provider.registeredTypeIdentifiers.first ?? "public.image") { [weak self] data, _ in
        DispatchQueue.main.async { if let self, self.loads == load, let data { self.picture.image = UIImage(data: data); self.changed() } }
      }
    }
    changed()
  }
  private func changed() { invalidateIntrinsicContentSize(); setNeedsLayout() }
  private func heights(_ width: CGFloat) -> (picture: CGFloat, title: CGFloat, site: CGFloat) {
    let room = CGSize(width: max(width - 24, 0), height: .greatestFiniteMagnitude), size = picture.image?.size ?? .zero
    return (size.width > 0 ? min(width * size.height / size.width, width) : 0, title.sizeThatFits(room).height, site.text == nil ? 0 : site.sizeThatFits(room).height + 2)
  }
  open override func sizeThatFits(_ size: CGSize) -> CGSize {
    let width = size.width > 0 && size.width < 10_000 ? min(size.width, 300) : 300, h = heights(width)
    return CGSize(width: width, height: ceil(h.picture + h.title + h.site + 20))
  }
  open override var intrinsicContentSize: CGSize { sizeThatFits(CGSize(width: bounds.width > 0 ? bounds.width : 300, height: 0)) }
  open override func layoutSubviews() {
    super.layoutSubviews()
    let width = bounds.width, h = heights(width), top = min(h.picture, max(bounds.height - h.title - h.site - 20, 0))
    picture.frame = CGRect(x: 0, y: 0, width: width, height: top)
    title.frame = CGRect(x: 12, y: top + 10, width: max(width - 24, 0), height: h.title)
    site.frame = CGRect(x: 12, y: top + 10 + h.title + 2, width: max(width - 24, 0), height: max(h.site - 2, 0))
  }
}

extension UIActivityItemSource {
  /// On iOS a function of the protocol that may be missing. Here it always is, because the share sheet shows what the placeholder is and doesn't ask.
  public var activityViewControllerLinkMetadata: ((UIActivityViewController) -> LPLinkMetadata?)? { nil }
}
#if SIM_OBJC_RUNTIME
extension UIActivityItemProvider {
  /// For subclasses to override. Nothing asks for it, as above.
  @objc open func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? { nil }
}
#endif
