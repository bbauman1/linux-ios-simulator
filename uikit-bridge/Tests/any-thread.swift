import UIKit
// What apps use on any thread with Apple's UIKit
nonisolated func work(_ data: Data) async {
  let image = UIImage(data: data) ?? UIImage()
  _ = image.size; _ = image.withTintColor(.red); _ = image.pngData(); _ = image.heicData(); _ = image.preparingThumbnail(of: CGSize(width: 2, height: 2)); _ = image.cgImage
  _ = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold); _ = image.withRenderingMode(.alwaysTemplate)
  let color = UIColor(red: 0, green: 0, blue: 1, alpha: 1); _ = color.withAlphaComponent(0.5); _ = color.cgColor; _ = UIColor { $0.userInterfaceStyle == .dark ? .black : .white }
  let font = UIFont.systemFont(ofSize: 12); _ = font.lineHeight; _ = font.fontDescriptor.withSymbolicTraits(.traitBold); _ = UIFont.preferredFont(forTextStyle: .body); _ = UIFontMetrics(forTextStyle: .body).scaledValue(for: 3)
  let path = UIBezierPath(roundedRect: .zero, cornerRadius: 2); path.addLine(to: .zero); _ = path.cgPath
  let format = UIGraphicsImageRendererFormat(); format.scale = 1
  _ = UIGraphicsImageRenderer(size: CGSize(width: 3, height: 3), format: format).image { c in color.setFill(); c.fill(CGRect(x: 0, y: 0, width: 1, height: 1)); image.draw(in: .zero); path.fill() }
  _ = UIGraphicsPDFRenderer(bounds: .zero, format: UIGraphicsPDFRendererFormat()).pdfData { $0.beginPage() }
  let p = NSMutableParagraphStyle(); p.lineSpacing = 2; p.alignment = .center
  let s = NSMutableAttributedString(string: "a", attributes: [.font: font, .paragraphStyle: p, .foregroundColor: color, .shadow: NSShadow()])
  _ = s.size(); _ = s.boundingRect(with: .zero, options: .usesLineFragmentOrigin, context: nil); _ = NSStringDrawingContext()
  let a = NSTextAttachment(); a.image = image; a.bounds = .zero
  let storage = NSTextStorage(attributedString: s), manager = NSLayoutManager(), box = NSTextContainer(size: .zero); manager.addTextContainer(box); storage.addLayoutManager(manager)
  _ = UIPasteboard.general.string; _ = UITraitCollection(userInterfaceStyle: .dark); _ = UITraitCollection.current.displayScale
  let layer = CALayer(); layer.contents = image.cgImage; layer.cornerRadius = 2; _ = CABasicAnimation(keyPath: "opacity"); CATransaction.begin(); CATransaction.commit()
  _ = NSDiffableDataSourceSnapshot<Int, Int>(); _ = UIBackgroundTaskIdentifier.invalid; _ = UIApplication.didBecomeActiveNotification; _ = UIEdgeInsets.zero
  _ = UIBlurEffect(style: .regular)
}
@main struct Main { static func main() async { await work(Data()); print("any thread: passed") } }
