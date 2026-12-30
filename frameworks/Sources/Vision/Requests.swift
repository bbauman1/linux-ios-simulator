import CoreGraphics
import CoreImage
import CoreMedia
import Foundation
import ImageIO

// Vision's requests for Swift, new in iOS 18. They ask the older ones, so codes are read and nothing else is found.

public struct NormalizedPoint: Hashable, Codable, Sendable {
  public var x: CGFloat, y: CGFloat
  public init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y }
  public init(normalizing point: CGPoint, in size: CGSize) { x = point.x / size.width; y = point.y / size.height }
  public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
  public func toImageCoordinates(_ size: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGPoint { CGPoint(x: x * size.width, y: (origin == .lowerLeft ? y : 1 - y) * size.height) }
  public func verticallyFlipped() -> Self { Self(x: x, y: 1 - y) }
}
public enum CoordinateOrigin: Hashable, Codable, Sendable { case lowerLeft, upperLeft }
public struct NormalizedRect: Hashable, Codable, Sendable {
  public var origin: CGPoint, width: CGFloat, height: CGFloat
  public static let fullImage = Self(x: 0, y: 0, width: 1, height: 1)
  public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { origin = CGPoint(x: x, y: y); self.width = width; self.height = height }
  public init(normalizedRect: CGRect) { self.init(x: normalizedRect.minX, y: normalizedRect.minY, width: normalizedRect.width, height: normalizedRect.height) }
  public init(imageRect: CGRect, in size: CGSize) { self.init(x: imageRect.minX / size.width, y: imageRect.minY / size.height, width: imageRect.width / size.width, height: imageRect.height / size.height) }
  public var cgRect: CGRect { CGRect(x: origin.x, y: origin.y, width: width, height: height) }
  public func toImageCoordinates(_ size: CGSize, origin corner: CoordinateOrigin = .lowerLeft) -> CGRect {
    let y = corner == .lowerLeft ? origin.y : 1 - origin.y - height
    return CGRect(x: origin.x * size.width, y: y * size.height, width: width * size.width, height: height * size.height)
  }
  public func verticallyFlipped() -> Self { Self(x: origin.x, y: 1 - origin.y - height, width: width, height: height) }
}

public protocol VisionObservation: Hashable, Sendable, CustomStringConvertible { var uuid: UUID { get }; var confidence: Float { get } }
public protocol BoundingBoxProviding { var boundingBox: NormalizedRect { get } }
public protocol QuadrilateralProviding: BoundingBoxProviding {
  var topLeft: NormalizedPoint { get }; var topRight: NormalizedPoint { get }; var bottomLeft: NormalizedPoint { get }; var bottomRight: NormalizedPoint { get }
}
public struct RecognizedText: Hashable, Sendable {
  public let string: String, confidence: Float
}
public struct RecognizedTextObservation: VisionObservation, QuadrilateralProviding {
  public let uuid: UUID, confidence: Float, boundingBox: NormalizedRect
  let candidates: [RecognizedText]
  public var transcript: String { candidates.first?.string ?? "" }
  public var topLeft: NormalizedPoint { .init(x: boundingBox.cgRect.minX, y: boundingBox.cgRect.maxY) }
  public var topRight: NormalizedPoint { .init(x: boundingBox.cgRect.maxX, y: boundingBox.cgRect.maxY) }
  public var bottomLeft: NormalizedPoint { .init(x: boundingBox.cgRect.minX, y: boundingBox.cgRect.minY) }
  public var bottomRight: NormalizedPoint { .init(x: boundingBox.cgRect.maxX, y: boundingBox.cgRect.minY) }
  public func topCandidates(_ maxCandidateCount: Int) -> [RecognizedText] { Array(candidates.prefix(maxCandidateCount)) }
  public var description: String { transcript }
}
public enum BarcodeSymbology: String, Hashable, Codable, CaseIterable, Sendable {
  case aztec, codabar, code39, code39Checksum, code39FullASCII, code39FullASCIIChecksum, code93, code93i, code128, dataMatrix, ean8, ean13, gs1DataBar, gs1DataBarExpanded
  case gs1DataBarLimited, i2of5, i2of5Checksum, itf14, microPDF417, microQR, msiPlessey, pdf417, qr, upce
}
public struct BarcodeObservation: VisionObservation, QuadrilateralProviding {
  public let uuid: UUID, confidence: Float, boundingBox: NormalizedRect
  public let topLeft: NormalizedPoint, topRight: NormalizedPoint, bottomLeft: NormalizedPoint, bottomRight: NormalizedPoint
  public let symbology: BarcodeSymbology, payloadString: String?, payloadData: Data?
  public var description: String { payloadString ?? "" }
}
public struct FaceObservation: VisionObservation, BoundingBoxProviding {
  public let uuid: UUID, confidence: Float, boundingBox: NormalizedRect
  public var description: String { "face" }
}

public protocol VisionRequest: Hashable, Sendable { associatedtype Result: Sendable }
public protocol ImageProcessingRequest: VisionRequest {
  var regionOfInterest: NormalizedRect { get set }
  /// What the older request found, in this one's form
  func _run(_ handler: VNImageRequestHandler) throws -> Result
}
extension ImageProcessingRequest {
  private func run(_ handler: VNImageRequestHandler) throws -> Result { try Task.checkCancellation(); return try _run(handler) }
  public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try run(orientation.map { VNImageRequestHandler(url: url, orientation: $0) } ?? VNImageRequestHandler(url: url)) }
  public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try run(orientation.map { VNImageRequestHandler(data: data, orientation: $0) } ?? VNImageRequestHandler(data: data)) }
  public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try run(orientation.map { VNImageRequestHandler(cgImage: image, orientation: $0) } ?? VNImageRequestHandler(cgImage: image)) }
  public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try run(orientation.map { VNImageRequestHandler(ciImage: image, orientation: $0) } ?? VNImageRequestHandler(ciImage: image)) }
  public func perform(on buffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try run(orientation.map { VNImageRequestHandler(cvPixelBuffer: buffer, orientation: $0) } ?? VNImageRequestHandler(cvPixelBuffer: buffer)) }
}
public struct RecognizeTextRequest: ImageProcessingRequest {
  public typealias Result = [RecognizedTextObservation]
  public enum Revision: Hashable, Sendable { case revision3 }
  public enum RecognitionLevel: Hashable, Sendable { case accurate, fast }
  public let revision: Revision
  public var regionOfInterest = NormalizedRect.fullImage
  public var recognitionLevel = RecognitionLevel.accurate, automaticallyDetectsLanguage = false, usesLanguageCorrection = true
  public var recognitionLanguages = [Locale.Language(identifier: "en-US")], customWords: [String] = [], minimumTextHeightFraction: Float = 0
  public var supportedRecognitionLanguages: [Locale.Language] { [Locale.Language(identifier: "en-US")] }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision3 }
  public func _run(_ handler: VNImageRequestHandler) throws -> Result {
    let request = VNRecognizeTextRequest(); request.regionOfInterest = regionOfInterest.cgRect
    try handler.perform([request])
    return (request.results ?? []).map { found in
      RecognizedTextObservation(uuid: found.uuid, confidence: found.confidence, boundingBox: .init(normalizedRect: found.boundingBox), candidates: found.topCandidates(10).map { RecognizedText(string: $0.string, confidence: $0.confidence) })
    }
  }
}
public struct DetectBarcodesRequest: ImageProcessingRequest {
  public typealias Result = [BarcodeObservation]
  public enum Revision: Hashable, Sendable { case revision4 }
  public let revision: Revision
  public var regionOfInterest = NormalizedRect.fullImage, symbologies = BarcodeSymbology.allCases, coalescesCompositeSymbologies = false
  public var supportedSymbologies: [BarcodeSymbology] { BarcodeSymbology.allCases }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision4 }
  public func _run(_ handler: VNImageRequestHandler) throws -> Result {
    guard symbologies.contains(.qr) else { return [] }
    let request = VNDetectBarcodesRequest(); request.symbologies = [.qr]; request.regionOfInterest = regionOfInterest.cgRect
    try handler.perform([request])
    func point(_ p: CGPoint) -> NormalizedPoint { .init(x: p.x, y: p.y) }
    return (request.results ?? []).map {
      BarcodeObservation(uuid: $0.uuid, confidence: $0.confidence, boundingBox: .init(normalizedRect: $0.boundingBox), topLeft: point($0.topLeft), topRight: point($0.topRight), bottomLeft: point($0.bottomLeft),
                         bottomRight: point($0.bottomRight), symbology: .qr, payloadString: $0.payloadStringValue, payloadData: $0.payloadData)
    }
  }
}
public struct DetectFaceRectanglesRequest: ImageProcessingRequest {
  public typealias Result = [FaceObservation]
  public enum Revision: Hashable, Sendable { case revision3 }
  public let revision: Revision
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision3 }
  public func _run(_ handler: VNImageRequestHandler) throws -> Result {
    let request = VNDetectFaceRectanglesRequest(); request.regionOfInterest = regionOfInterest.cgRect
    try handler.perform([request])
    return (request.results ?? []).map { FaceObservation(uuid: $0.uuid, confidence: $0.confidence, boundingBox: .init(normalizedRect: $0.boundingBox)) }
  }
}
