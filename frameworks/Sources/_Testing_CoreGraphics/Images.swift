// Swift Testing imports this by itself in every file that imports both Testing and CoreGraphics. It lets a test attach pictures, which
// Swift Testing for Linux turns off. The names are Apple's, and here they win over the ones in Testing that are marked as unavailable.
#if canImport(Testing)
public import CoreGraphics
import Foundation
import ImageIO
public import Testing
public import UniformTypeIdentifiers

/// A picture that a test can attach.
public protocol AttachableAsImage {
  borrowing func withUnsafeBytes<R>(as imageFormat: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R
  func _copyAttachableValue() -> Self
  func _deinitializeAttachableValue()
}
extension AttachableAsImage {
  public func _copyAttachableValue() -> Self { self }
  public func _deinitializeAttachableValue() {}
}

public struct AttachableImageFormat: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
  public var contentType: UTType, encodingQuality: Float
  public init(contentType: UTType, encodingQuality: Float = 1) { self.contentType = contentType; self.encodingQuality = encodingQuality }
  public init?(pathExtension: String, encodingQuality: Float = 1) {
    guard let type = UTType(filenameExtension: pathExtension), type.conforms(to: .image) else { return nil }
    self.init(contentType: type, encodingQuality: encodingQuality)
  }
  public static var png: Self { Self(contentType: .png) }
  public static var jpeg: Self { Self(contentType: .jpeg) }
  public static func jpeg(withEncodingQuality encodingQuality: Float) -> Self { Self(contentType: .jpeg, encodingQuality: encodingQuality) }
  public var description: String { contentType.conforms(to: .jpeg) ? "\(contentType.identifier) at \(Int(encodingQuality * 100))% quality" : contentType.identifier }
  public var debugDescription: String { description }
}

public struct ImageAttachmentError: Error, CustomStringConvertible {
  public let description: String
  public init(description: String) { self.description = description }
}

extension CGImage: AttachableAsImage {
  public func withUnsafeBytes<R>(as imageFormat: AttachableImageFormat, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
    let data = NSMutableData()
    guard let file = CGImageDestinationCreateWithData(data as CFMutableData, imageFormat.contentType.identifier as CFString, 1, nil)
    else { throw ImageAttachmentError(description: "Pictures can't be written as \(imageFormat.contentType.identifier)") }
    CGImageDestinationAddImage(file, self, [kCGImageDestinationLossyCompressionQuality: Double(imageFormat.encodingQuality)] as CFDictionary)
    guard CGImageDestinationFinalize(file) else { throw ImageAttachmentError(description: "The picture could not be written") }
    return try body(UnsafeRawBufferPointer(start: data.bytes, count: data.length))
  }
}

/// A picture with the format to write it in.
public final class _AttachableImageWrapper<Image: AttachableAsImage>: AttachableWrapper, @unchecked Sendable {
  public let wrappedValue: Image
  let format: AttachableImageFormat?
  init(_ image: Image, _ format: AttachableImageFormat?) { wrappedValue = image._copyAttachableValue(); self.format = format }
  deinit { wrappedValue._deinitializeAttachableValue() }

  func format(for name: String) -> AttachableImageFormat { format ?? AttachableImageFormat(pathExtension: (name as NSString).pathExtension) ?? .png }
  public func withUnsafeBytes<R>(for attachment: borrowing Attachment<_AttachableImageWrapper>, _ body: (UnsafeRawBufferPointer) throws -> R) throws -> R {
    try wrappedValue.withUnsafeBytes(as: format(for: attachment.preferredName), body)
  }
  public func preferredName(for attachment: borrowing Attachment<_AttachableImageWrapper>, basedOn suggestedName: String) -> String {
    let type = format(for: suggestedName).contentType, old = (suggestedName as NSString).pathExtension
    if !old.isEmpty, UTType(filenameExtension: old)?.conforms(to: type) == true { return suggestedName }
    return suggestedName + "." + (type.preferredFilenameExtension ?? "png")
  }
}

extension Attachment {
  public init<T: AttachableAsImage>(_ image: T, named preferredName: String? = nil, as imageFormat: AttachableImageFormat? = nil, sourceLocation: SourceLocation = #_sourceLocation)
  where AttachableValue == _AttachableImageWrapper<T> {
    self.init(_AttachableImageWrapper(image, imageFormat), named: preferredName, sourceLocation: sourceLocation)
  }
  public static func record<T: AttachableAsImage>(_ image: T, named preferredName: String? = nil, as imageFormat: AttachableImageFormat? = nil, sourceLocation: SourceLocation = #_sourceLocation)
  where AttachableValue == _AttachableImageWrapper<T> {
    record(Attachment(image, named: preferredName, as: imageFormat, sourceLocation: sourceLocation), sourceLocation: sourceLocation)
  }
}
#endif
