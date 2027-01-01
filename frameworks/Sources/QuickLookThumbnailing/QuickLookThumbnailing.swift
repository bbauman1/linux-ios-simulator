@_exported import CoreGraphics
@_exported import Foundation
@_exported import UIKit
import ImageIO
@_exported import UniformTypeIdentifiers

/// Small pictures of files: of images, PDFs and text, and a sheet of paper with the file's extension for all others.

public struct QLThumbnailError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case generationFailed = 0, savingToURLFailed, noCachedThumbnail, noCloudThumbnail, requestInvalid, requestCancelled }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { QLThumbnailErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static var generationFailed: Code { .generationFailed }
  public static var savingToURLFailed: Code { .savingToURLFailed }
  public static var noCachedThumbnail: Code { .noCachedThumbnail }
  public static var noCloudThumbnail: Code { .noCloudThumbnail }
  public static var requestInvalid: Code { .requestInvalid }
  public static var requestCancelled: Code { .requestCancelled }
}
public let QLThumbnailErrorDomain = "QLThumbnailErrorDomain"

open class QLThumbnailRepresentation: NSObject, @unchecked Sendable {
  public enum RepresentationType: Int, Sendable { case icon = 0, lowQualityThumbnail, thumbnail }
  public let type: RepresentationType, cgImage: CGImage, contentRect: CGRect
  private let scale: CGFloat
  init(_ image: CGImage, _ type: RepresentationType, _ scale: CGFloat) { cgImage = image; self.type = type; self.scale = scale; contentRect = CGRect(x: 0, y: 0, width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale) }
  open var uiImage: UIImage { UIImage(cgImage: cgImage, scale: scale, orientation: .up) }
}

open class QLThumbnailGenerator: NSObject, @unchecked Sendable {
  open class Request: NSObject, NSCopying, @unchecked Sendable {
    public struct RepresentationTypes: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let icon = Self(rawValue: 1), lowQualityThumbnail = Self(rawValue: 2), thumbnail = Self(rawValue: 4), all = Self(rawValue: .max) }
    let file: URL
    public let size: CGSize, scale: CGFloat, representationTypes: RepresentationTypes
    open var contentType: UTType!, minimumDimension: CGFloat = 0, iconMode = false
    fileprivate var cancelled = false
    public init(fileAt url: URL, size: CGSize, scale: CGFloat, representationTypes: RepresentationTypes) { file = url; self.size = size; self.scale = scale; self.representationTypes = representationTypes; super.init(); contentType = UTType(filenameExtension: url.pathExtension) ?? .data }
    public func copy(with zone: NSZone? = nil) -> Any { let new = Request(fileAt: file, size: size, scale: scale, representationTypes: representationTypes); new.contentType = contentType; new.minimumDimension = minimumDimension; new.iconMode = iconMode; return new }
    var pixels: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }
  }
  public static let shared = QLThumbnailGenerator()
  private let queue = DispatchQueue(label: "thumbnails", attributes: .concurrent)

  @preconcurrency open func generateBestRepresentation(for request: Request, completion: @escaping @Sendable (QLThumbnailRepresentation?, (any Error)?) -> Void) {
    queue.async { do { completion(try self.best(request), nil) } catch { completion(nil, error) } }
  }
  open func generateBestRepresentation(for request: Request) async throws -> QLThumbnailRepresentation { try await withCheckedThrowingContinuation { done in queue.async { done.resume(with: Result { try self.best(request) }) } } }
  /// Calls back for each kind that was asked for, the plainest first
  @preconcurrency open func generateRepresentations(for request: Request, update: (@Sendable (QLThumbnailRepresentation?, QLThumbnailRepresentation.RepresentationType, (any Error)?) -> Void)? = nil) {
    queue.async {
      if request.representationTypes.contains(.icon), !request.cancelled { let icon = Self.icon(request); update?(icon, .icon, icon == nil ? QLThumbnailError(.generationFailed) : nil) }
      guard !request.representationTypes.isDisjoint(with: [.lowQualityThumbnail, .thumbnail]) else { return }
      let kind = request.representationTypes.contains(.thumbnail) ? QLThumbnailRepresentation.RepresentationType.thumbnail : .lowQualityThumbnail
      if request.cancelled { update?(nil, kind, QLThumbnailError(.requestCancelled)); return }
      if let image = Self.picture(request) { update?(QLThumbnailRepresentation(image, kind, request.scale), kind, nil) } else { update?(nil, kind, QLThumbnailError(.generationFailed)) }
    }
  }
  @preconcurrency open func saveBestRepresentation(for request: Request, to url: URL, as type: UTType, completion: @escaping @Sendable ((any Error)?) -> Void) {
    queue.async {
      do {
        let best = try self.best(request)
        guard let to = CGImageDestinationCreateWithURL(url as NSURL, type.identifier as NSString, 1, nil) else { throw QLThumbnailError(.savingToURLFailed) }
        CGImageDestinationAddImage(to, best.cgImage, nil); guard CGImageDestinationFinalize(to) else { throw QLThumbnailError(.savingToURLFailed) }; completion(nil)
      } catch { completion(error) }
    }
  }
  @preconcurrency open func saveBestRepresentation(for request: Request, to url: URL, contentType: String, completion: @escaping @Sendable ((any Error)?) -> Void) { saveBestRepresentation(for: request, to: url, as: UTType(contentType) ?? .png, completion: completion) }
  open func saveBestRepresentation(for request: Request, to url: URL, as type: UTType) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in saveBestRepresentation(for: request, to: url, as: type) { error in if let error { done.resume(throwing: error) } else { done.resume() } } } }
  open func cancel(_ request: Request) { request.cancelled = true }

  private func best(_ request: Request) throws -> QLThumbnailRepresentation {
    if request.cancelled { throw QLThumbnailError(.requestCancelled) }
    guard request.size.width > 0, request.size.height > 0, request.scale > 0, FileManager.default.fileExists(atPath: request.file.path) else { throw QLThumbnailError(.requestInvalid) }
    if !request.representationTypes.isDisjoint(with: [.thumbnail, .lowQualityThumbnail]), let image = Self.picture(request) { return QLThumbnailRepresentation(image, .thumbnail, request.scale) }
    if request.representationTypes.contains(.icon), let icon = Self.icon(request) { return icon }
    throw QLThumbnailError(.generationFailed)
  }
  private static func canvas(_ size: CGSize, _ draw: (CGContext) -> Void) -> CGImage? {
    guard let c = CGContext(data: nil, width: max(1, Int(size.width.rounded())), height: max(1, Int(size.height.rounded())), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    draw(c); return c.makeImage()
  }
  /// The largest size with a shape's proportions that goes into the space
  private static func fit(_ size: CGSize, _ space: CGSize) -> CGSize { let k = min(space.width / size.width, space.height / size.height); return CGSize(width: size.width * k, height: size.height * k) }
  private static func picture(_ request: Request) -> CGImage? {
    let type = request.contentType ?? .data, space = request.pixels
    if type.conforms(to: .image), let source = CGImageSourceCreateWithURL(request.file as NSURL, nil) {
      return CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: thumbnailSide(source, space)] as [NSString: Any] as NSDictionary)
    }
    if type.conforms(to: .pdf), let page = CGPDFDocument(request.file as NSURL)?.page(at: 1) {
      let box = page.getBoxRect(.cropBox); guard box.width > 0, box.height > 0 else { return nil }; let size = fit(box.size, space)
      return canvas(size) { c in c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); c.fill(CGRect(origin: .zero, size: size)); c.scaleBy(x: size.width / box.width, y: size.height / box.height); c.translateBy(x: -box.minX, y: -box.minY); c.drawPDFPage(page) }
    }
    if type.conforms(to: .text), let data = try? Data(contentsOf: request.file, options: .mappedIfSafe), !data.isEmpty {
      let text = String(decoding: data.prefix(4000), as: UTF8.self), size = fit(CGSize(width: 612, height: 792), space), k = size.width / 612
      return paper(size) { NSAttributedString(string: text, attributes: [.font: UIFont.monospacedSystemFont(ofSize: 14 * k, weight: .regular), .foregroundColor: UIColor.black]).draw(in: CGRect(x: 40 * k, y: 40 * k, width: size.width - 80 * k, height: size.height - 80 * k)) }
    }
    return nil
  }
  private static func thumbnailSide(_ source: CGImageSource, _ space: CGSize) -> Int {
    guard let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any], let w = (info["PixelWidth"] as? NSNumber)?.doubleValue, let h = (info["PixelHeight"] as? NSNumber)?.doubleValue, w > 0, h > 0 else { return Int(min(space.width, space.height)) }
    let turned = ((info["Orientation"] as? NSNumber)?.intValue ?? 1) >= 5, size = fit(turned ? CGSize(width: h, height: w) : CGSize(width: w, height: h), space); return max(1, Int(max(size.width, size.height).rounded()))
  }
  private static func paper(_ size: CGSize, _ draw: @escaping () -> Void) -> CGImage? {
    let format = UIGraphicsImageRendererFormat(); format.scale = 1
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in UIColor.white.setFill(); UIRectFill(CGRect(origin: .zero, size: size)); draw() }.cgImage
  }
  private static func icon(_ request: Request) -> QLThumbnailRepresentation? {
    let size = fit(CGSize(width: 3, height: 4), request.pixels), name = request.file.pathExtension.uppercased(), fold = size.width * 0.28, line = max(1, size.width / 60), format = UIGraphicsImageRendererFormat(); format.scale = 1
    let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
      let edge = line / 2, sheet = UIBezierPath(); sheet.move(to: CGPoint(x: edge, y: edge)); sheet.addLine(to: CGPoint(x: size.width - fold, y: edge)); sheet.addLine(to: CGPoint(x: size.width - edge, y: fold)); sheet.addLine(to: CGPoint(x: size.width - edge, y: size.height - edge)); sheet.addLine(to: CGPoint(x: edge, y: size.height - edge)); sheet.close()
      UIColor.white.setFill(); sheet.fill(); UIColor(white: 0.75, alpha: 1).setStroke(); sheet.lineWidth = line; sheet.stroke()
      let corner = UIBezierPath(); corner.move(to: CGPoint(x: size.width - fold, y: edge)); corner.addLine(to: CGPoint(x: size.width - fold, y: fold)); corner.addLine(to: CGPoint(x: size.width - edge, y: fold)); corner.close(); UIColor(white: 0.92, alpha: 1).setFill(); corner.fill(); corner.lineWidth = line; corner.stroke()
      if !name.isEmpty { let text = NSAttributedString(string: name, attributes: [.font: UIFont.systemFont(ofSize: min(size.width * 0.24, size.width * 1.2 / CGFloat(name.count)), weight: .semibold), .foregroundColor: UIColor(white: 0.55, alpha: 1)]), box = text.size(); text.draw(at: CGPoint(x: (size.width - box.width) / 2, y: size.height * 0.62 - box.height / 2)) }
    }
    return image.cgImage.map { QLThumbnailRepresentation($0, .icon, request.scale) }
  }
}

/// What a thumbnail extension provides. Extensions don't run here; an app can still make and call its own.
open class QLThumbnailProvider: NSObject, @unchecked Sendable { open func provideThumbnail(for request: QLFileThumbnailRequest, _ handler: @escaping (QLThumbnailReply?, (any Error)?) -> Void) { handler(nil, QLThumbnailError(.generationFailed)) } }
open class QLFileThumbnailRequest: NSObject, @unchecked Sendable {
  public let maximumSize: CGSize, minimumSize: CGSize, scale: CGFloat, fileURL: URL
  init(_ url: URL, _ size: CGSize, _ scale: CGFloat) { fileURL = url; maximumSize = size; minimumSize = .zero; self.scale = scale }
}
open class QLThumbnailReply: NSObject, @unchecked Sendable {
  open var extensionBadge = ""
  let size: CGSize?, draw: ((CGContext) -> Bool)?, file: URL?
  public init(contextSize: CGSize, drawing: @escaping (CGContext) -> Bool) { size = contextSize; draw = drawing; file = nil }
  public init(contextSize: CGSize, currentContextDrawing: @escaping () -> Bool) { size = contextSize; draw = { _ in currentContextDrawing() }; file = nil }
  public init(imageFileURL: URL) { size = nil; draw = nil; file = imageFileURL }
}
