import CoreGraphics
import CoreImage
import CoreMedia
import Foundation
import ImageIO

// The Swift API of iOS 18. As with the older types, only barcodes are recognized: the rest find nothing, and say so once.

public enum VisionError: Error, Sendable, Equatable { case invalidImage(String), invalidArgument(String), operationFailed(String), requestCancelled(String), unsupportedRequest(String), notImplemented(String) }

/// From 0 to 1, with y going up.
public struct NormalizedPoint: Hashable, Codable, Sendable {
  public var x: CGFloat, y: CGFloat
  public init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y }
  public init(normalizing p: CGPoint, in size: CGSize) { self.init(x: p.x / size.width, y: p.y / size.height) }
  public static let zero = Self(x: 0, y: 0)
  public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
  public func verticallyFlipped() -> Self { .init(x: x, y: 1 - y) }
  public func toImageCoordinates(_ size: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGPoint { CGPoint(x: x * size.width, y: (origin == .lowerLeft ? y : 1 - y) * size.height) }
}
public enum CoordinateOrigin: Hashable, Codable, Sendable { case lowerLeft, upperLeft }
public struct NormalizedRect: Hashable, Codable, Sendable {
  public var origin: NormalizedPoint, width: CGFloat, height: CGFloat
  public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { origin = .init(x: x, y: y); self.width = width; self.height = height }
  public init(normalizedRect r: CGRect) { self.init(x: r.minX, y: r.minY, width: r.width, height: r.height) }
  public init(imageRect r: CGRect, in size: CGSize) { self.init(x: r.minX / size.width, y: r.minY / size.height, width: r.width / size.width, height: r.height / size.height) }
  public static let fullImage = Self(x: 0, y: 0, width: 1, height: 1)
  public var cgRect: CGRect { CGRect(x: origin.x, y: origin.y, width: width, height: height) }
  public func verticallyFlipped() -> Self { .init(x: origin.x, y: 1 - origin.y - height, width: width, height: height) }
  public func toImageCoordinates(_ size: CGSize, origin from: CoordinateOrigin = .lowerLeft) -> CGRect {
    let r = from == .lowerLeft ? self : verticallyFlipped(); return CGRect(x: r.origin.x * size.width, y: r.origin.y * size.height, width: width * size.width, height: height * size.height)
  }
}

// MARK: What requests find

public protocol VisionObservation: Hashable, Sendable, CustomStringConvertible { var uuid: UUID { get }; var confidence: Float { get } }
extension VisionObservation { public var description: String { "\(Self.self) \(uuid)" } }
public protocol BoundingBoxProviding { var boundingBox: NormalizedRect { get } }
public protocol QuadrilateralProviding: BoundingBoxProviding { var topLeft: NormalizedPoint { get }; var topRight: NormalizedPoint { get }; var bottomRight: NormalizedPoint { get }; var bottomLeft: NormalizedPoint { get } }

public struct RecognizedText: Hashable, Sendable { public let string: String, confidence: Float; public func boundingBox(for range: Range<String.Index>) -> RectangleObservation? { nil } }
public struct RectangleObservation: VisionObservation, QuadrilateralProviding {
  public let uuid = UUID(), confidence: Float, topLeft: NormalizedPoint, topRight: NormalizedPoint, bottomRight: NormalizedPoint, bottomLeft: NormalizedPoint
  public var boundingBox: NormalizedRect { .init(normalizedRect: CGRect(x: min(topLeft.x, bottomLeft.x), y: min(bottomLeft.y, bottomRight.y), width: max(topRight.x, bottomRight.x) - min(topLeft.x, bottomLeft.x), height: max(topLeft.y, topRight.y) - min(bottomLeft.y, bottomRight.y))) }
}
public struct RecognizedTextObservation: VisionObservation, QuadrilateralProviding {
  public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect, transcript: String
  public var topLeft: NormalizedPoint { .init(x: boundingBox.origin.x, y: boundingBox.origin.y + boundingBox.height) }
  public var topRight: NormalizedPoint { .init(x: boundingBox.origin.x + boundingBox.width, y: boundingBox.origin.y + boundingBox.height) }
  public var bottomLeft: NormalizedPoint { boundingBox.origin }
  public var bottomRight: NormalizedPoint { .init(x: boundingBox.origin.x + boundingBox.width, y: boundingBox.origin.y) }
  public func topCandidates(_ maxCandidateCount: Int) -> [RecognizedText] { maxCandidateCount > 0 ? [RecognizedText(string: transcript, confidence: confidence)] : [] }
}
public struct ImageAestheticsScoresObservation: VisionObservation { public let uuid = UUID(), confidence: Float, overallScore: Float, isUtility: Bool }
public struct FaceObservation: VisionObservation, BoundingBoxProviding {
  public let uuid = UUID(), confidence: Float, boundingBox: NormalizedRect
  public var roll: Measurement<UnitAngle> { .init(value: 0, unit: .radians) }
  public var yaw: Measurement<UnitAngle> { .init(value: 0, unit: .radians) }
  public var pitch: Measurement<UnitAngle> { .init(value: 0, unit: .radians) }
}
public struct ClassificationObservation: VisionObservation { public let uuid = UUID(), confidence: Float, identifier: String }
public enum BarcodeSymbology: Hashable, Codable, Sendable, CaseIterable { case aztec, codabar, code39, code39Checksum, code39FullASCII, code39FullASCIIChecksum, code93, code93i, code128, dataMatrix, ean8, ean13, gs1DataBar, gs1DataBarExpanded, gs1DataBarLimited, i2of5, i2of5Checksum, itf14, microPDF417, microQR, msiPlessey, pdf417, qr, upce }
extension BarcodeSymbology {
  /// The older API spells the same names with other capitals.
  var _older: VNBarcodeSymbology {
    let all: [VNBarcodeSymbology] = [.aztec, .code39, .code93, .code128, .dataMatrix, .ean8, .ean13, .i2of5, .itf14, .pdf417, .qr, .upce, .code39Checksum, .code39FullASCII, .code39FullASCIIChecksum, .code93i, .i2of5Checksum,
                                     .gs1DataBar, .gs1DataBarExpanded, .gs1DataBarLimited, .microPDF417, .msiPlessey]
    return all.first { $0.rawValue.lowercased() == "vnbarcodesymbology\(self)".lowercased() } ?? VNBarcodeSymbology(rawValue: "VNBarcodeSymbology\(self)")
  }
}
public struct BarcodeObservation: VisionObservation, QuadrilateralProviding {
  public let uuid = UUID(), confidence: Float = 1, symbology: BarcodeSymbology, payloadString: String?, payloadData: Data?
  public let boundingBox: NormalizedRect, topLeft: NormalizedPoint, topRight: NormalizedPoint, bottomRight: NormalizedPoint, bottomLeft: NormalizedPoint
  init(_ o: VNBarcodeObservation) {
    func point(_ p: CGPoint) -> NormalizedPoint { .init(x: p.x, y: p.y) }
    symbology = BarcodeSymbology.allCases.first { $0._older == o.symbology } ?? .qr; payloadString = o.payloadStringValue; payloadData = o.payloadData; boundingBox = .init(normalizedRect: o.boundingBox)
    topLeft = point(o.topLeft); topRight = point(o.topRight); bottomRight = point(o.bottomRight); bottomLeft = point(o.bottomLeft)
  }
}

// MARK: Requests

public protocol VisionRequest: Hashable, Sendable, CustomStringConvertible { associatedtype Result: Sendable }
extension VisionRequest { public var description: String { "\(Self.self)" } }
public protocol ImageProcessingRequest: VisionRequest {
  var regionOfInterest: NormalizedRect { get set }
  func _find(in image: CIImage?) throws -> Result
}
extension ImageProcessingRequest {
  private func find(_ image: CIImage?, _ orientation: CGImagePropertyOrientation?) throws -> Result {
    guard let image else { throw VisionError.invalidImage("The picture can't be read") }
    return try _find(in: orientation.map { image.oriented($0) } ?? image)
  }
  public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try find(CIImage(cgImage: image), orientation) }
  public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try find(image, orientation) }
  public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try find(CIImage(contentsOf: url), orientation) }
  public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try find(CIImage(data: data), orientation) }
  public func perform(on pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try find(CIImage(cvPixelBuffer: pixelBuffer), orientation) }
  public func perform(on sampleBuffer: CMSampleBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try find(sampleBuffer.imageBuffer.map { CIImage(cvPixelBuffer: $0) }, orientation) }
}
public struct RecognizeTextRequest: ImageProcessingRequest {
  public enum Revision: Hashable, Codable, Sendable { case revision3 }
  public enum RecognitionLevel: Hashable, Codable, Sendable { case accurate, fast }
  public let revision = Revision.revision3
  public var regionOfInterest = NormalizedRect.fullImage, recognitionLevel = RecognitionLevel.accurate, recognitionLanguages = [Locale.Language(identifier: "en-US")], customWords: [String] = []
  public var usesLanguageCorrection = true, automaticallyDetectsLanguage = false, minimumTextHeightFraction: Float = 0
  public var supportedRecognitionLanguages: [Locale.Language] { [Locale.Language(identifier: "en-US")] }
  public init(_ revision: Revision? = nil) {}
  public typealias Result = [RecognizedTextObservation]
  public func _find(in image: CIImage?) throws -> Result { _noteNothing("\(Self.self)"); return [] }
}
/// Apple's simulator can't judge pictures either.
public struct CalculateImageAestheticsScoresRequest: ImageProcessingRequest {
  public enum Revision: Hashable, Codable, Sendable { case revision1 }
  public let revision = Revision.revision1
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) {}
  public typealias Result = ImageAestheticsScoresObservation
  public func _find(in image: CIImage?) throws -> Result { throw VisionError.unsupportedRequest("Pictures can't be judged in the simulator") }
}
public struct DetectFaceRectanglesRequest: ImageProcessingRequest {
  public enum Revision: Hashable, Codable, Sendable { case revision3 }
  public let revision = Revision.revision3
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) {}
  public typealias Result = [FaceObservation]
  public func _find(in image: CIImage?) throws -> Result { _noteNothing("\(Self.self)"); return [] }
}
public struct ClassifyImageRequest: ImageProcessingRequest {
  public enum Revision: Hashable, Codable, Sendable { case revision2 }
  public let revision = Revision.revision2
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) {}
  public typealias Result = [ClassificationObservation]
  public func _find(in image: CIImage?) throws -> Result { _noteNothing("\(Self.self)"); return [] }
}
public struct DetectBarcodesRequest: ImageProcessingRequest {
  public enum Revision: Hashable, Codable, Sendable { case revision4 }
  public let revision = Revision.revision4
  public var regionOfInterest = NormalizedRect.fullImage, symbologies = BarcodeSymbology.allCases, coalescesCompositeSymbologies = false
  public var supportedSymbologies: [BarcodeSymbology] { BarcodeSymbology.allCases }
  public init(_ revision: Revision? = nil) {}
  public typealias Result = [BarcodeObservation]
  public func _find(in image: CIImage?) throws -> Result {
    guard let image else { return [] }
    let request = VNDetectBarcodesRequest(); request.symbologies = symbologies.map(\._older); request.regionOfInterest = regionOfInterest.cgRect
    try VNImageRequestHandler(ciImage: image).perform([request])
    return (request.results ?? []).map(BarcodeObservation.init)
  }
}

/// Several requests on one picture.
public final class ImageRequestHandler: Sendable {
  nonisolated(unsafe) private let image: CIImage?
  private let orientation: CGImagePropertyOrientation?
  private init(_ image: CIImage?, _ orientation: CGImagePropertyOrientation?) { self.image = image; self.orientation = orientation }
  public convenience init(_ image: CGImage, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(cgImage: image), orientation) }
  public convenience init(_ image: CIImage, orientation: CGImagePropertyOrientation? = nil) { self.init(Optional(image), orientation) }
  public convenience init(_ url: URL, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(contentsOf: url), orientation) }
  public convenience init(_ data: Data, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(data: data), orientation) }
  public convenience init(_ pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(cvPixelBuffer: pixelBuffer), orientation) }
  public func perform<T: ImageProcessingRequest>(_ request: T) async throws -> T.Result {
    guard let image else { throw VisionError.invalidImage("The picture can't be read") }
    return try await request.perform(on: image, orientation: orientation)
  }
  public func perform<each T: ImageProcessingRequest>(_ request: repeat each T) async throws -> (repeat (each T).Result) { (repeat try await perform(each request)) }
}
