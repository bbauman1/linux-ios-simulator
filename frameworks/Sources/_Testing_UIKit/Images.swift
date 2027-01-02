// Like _Testing_CoreGraphics: Swift Testing imports this by itself in every file that imports both Testing and UIKit.
#if canImport(Testing)
public import UIKit
@_exported public import _Testing_CoreGraphics

extension UIImage: AttachableAsImage {
  public func withUnsafeBytes<R>(as imageFormat: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
    // Drawn upright, as a file without a note on its orientation shows it.
    let upright = imageOrientation == .up ? self : UIGraphicsImageRenderer(size: size).image { _ in draw(at: .zero) }
    guard let image = upright.cgImage else { throw ImageAttachmentError(description: "The picture has no pixels") }
    return try image.withUnsafeBytes(as: imageFormat, body)
  }
}
#endif
