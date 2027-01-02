// Like _Testing_CoreGraphics: Swift Testing imports this by itself in every file that imports both Testing and CoreImage.
#if canImport(Testing)
public import CoreImage
@_exported public import _Testing_CoreGraphics

extension CIImage: AttachableAsImage {
  public func withUnsafeBytes<R>(as imageFormat: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
    guard let image = CIContext().createCGImage(self, from: extent) else { throw ImageAttachmentError(description: "The picture could not be drawn") }
    return try image.withUnsafeBytes(as: imageFormat, body)
  }
}
#endif
