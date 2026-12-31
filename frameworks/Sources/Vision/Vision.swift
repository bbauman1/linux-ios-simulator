import CoreML
@_exported import CoreMedia
import CoreGraphics
import CoreImage
@_exported import Foundation
import ImageIO

// Vision's types, so that apps compile and open. Only QR codes are recognized: any other request ends without an error and without results,
// as if the picture had no text or face, and a line on standard error says so once for each kind of request.

public let VNErrorDomain = "com.apple.Vision"
public enum VNErrorCode: Int, Error, Sendable { case ok = 0, requestCancelled, invalidFormat, operationFailed, outOfBoundsError, invalidOption, ioError, missingOption, notImplemented, internalError, outOfMemory, unknownError, invalidOperation, invalidImage, invalidArgument, invalidModel, unsupportedRevision, dataUnavailable, timeStampNotFound, unsupportedRequest, timeout }
public typealias VNConfidence = Float
public typealias VNRequestCompletionHandler = (VNRequest, (any Error)?) -> Void
public struct VNImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let properties = Self(rawValue: "VNImageOptionProperties"), cameraIntrinsics = Self(rawValue: "VNImageOptionCameraIntrinsics"), ciContext = Self(rawValue: "VNImageOptionCIContext") }
public let VNNormalizedIdentityRect = CGRect(x: 0, y: 0, width: 1, height: 1)
public func VNImageRectForNormalizedRect(_ rect: CGRect, _ width: Int, _ height: Int) -> CGRect { CGRect(x: rect.origin.x * CGFloat(width), y: rect.origin.y * CGFloat(height), width: rect.width * CGFloat(width), height: rect.height * CGFloat(height)) }
public func VNNormalizedRectForImageRect(_ rect: CGRect, _ width: Int, _ height: Int) -> CGRect { CGRect(x: rect.origin.x / CGFloat(width), y: rect.origin.y / CGFloat(height), width: rect.width / CGFloat(width), height: rect.height / CGFloat(height)) }
public func VNImagePointForNormalizedPoint(_ point: CGPoint, _ width: Int, _ height: Int) -> CGPoint { CGPoint(x: point.x * CGFloat(width), y: point.y * CGFloat(height)) }

// MARK: Observations
open class VNObservation: NSObject, @unchecked Sendable { public let uuid = UUID(); open var confidence: VNConfidence { 0 } }
open class VNDetectedObjectObservation: VNObservation, @unchecked Sendable { open private(set) var boundingBox: CGRect; public init(boundingBox: CGRect) { self.boundingBox = boundingBox } }
open class VNRectangleObservation: VNDetectedObjectObservation, @unchecked Sendable {
  open var topLeft: CGPoint { CGPoint(x: boundingBox.minX, y: boundingBox.maxY) }; open var topRight: CGPoint { CGPoint(x: boundingBox.maxX, y: boundingBox.maxY) }
  open var bottomLeft: CGPoint { CGPoint(x: boundingBox.minX, y: boundingBox.minY) }; open var bottomRight: CGPoint { CGPoint(x: boundingBox.maxX, y: boundingBox.minY) }
}
open class VNFaceObservation: VNDetectedObjectObservation, @unchecked Sendable { open var roll: NSNumber? { nil }; open var yaw: NSNumber? { nil }; open var pitch: NSNumber? { nil }; open var faceCaptureQuality: Float? { nil } }
open class VNTextObservation: VNRectangleObservation, @unchecked Sendable { open var characterBoxes: [VNRectangleObservation]? { nil } }
open class VNRecognizedText: NSObject, @unchecked Sendable { open var string: String { "" }; open var confidence: VNConfidence { 0 }; open func boundingBox(for range: Range<String.Index>) throws -> VNRectangleObservation? { nil } }
open class VNRecognizedTextObservation: VNRectangleObservation, @unchecked Sendable { open func topCandidates(_ maxCandidateCount: Int) -> [VNRecognizedText] { [] } }
open class VNClassificationObservation: VNObservation, @unchecked Sendable { open var identifier: String { "" }; open func hasMinimumPrecision(_ precision: Float, forRecall recall: Float) -> Bool { false }; open func hasMinimumRecall(_ recall: Float, forPrecision precision: Float) -> Bool { false } }
open class VNRecognizedObjectObservation: VNDetectedObjectObservation, @unchecked Sendable { open var labels: [VNClassificationObservation] { [] } }
open class VNSaliencyImageObservation: VNObservation, @unchecked Sendable { open var salientObjects: [VNRectangleObservation]? { nil } }
public struct VNBarcodeSymbology: RawRepresentable, Hashable, Sendable {
  public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  private static func named(_ name: String) -> Self { Self(rawValue: "VNBarcodeSymbology" + name) }
  public static let aztec = named("Aztec"), code39 = named("Code39"), code93 = named("Code93"), code128 = named("Code128"), dataMatrix = named("DataMatrix"), ean8 = named("EAN8"), ean13 = named("EAN13"), i2of5 = named("I2of5"), itf14 = named("ITF14"), pdf417 = named("PDF417"), qr = named("QR"), upce = named("UPCE"), codabar = named("Codabar"), microQR = named("MicroQR")
  public static let code39Checksum = named("Code39Checksum"), code39FullASCII = named("Code39FullASCII"), code39FullASCIIChecksum = named("Code39FullASCIIChecksum"), code93i = named("Code93i"), i2of5Checksum = named("I2of5Checksum")
  public static let gs1DataBar = named("GS1DataBar"), gs1DataBarExpanded = named("GS1DataBarExpanded"), gs1DataBarLimited = named("GS1DataBarLimited"), microPDF417 = named("MicroPDF417"), msiPlessey = named("MSIPlessey")
  @available(*, deprecated, renamed: "qr") public static var QR: Self { qr }
}
open class VNBarcodeObservation: VNRectangleObservation, @unchecked Sendable {
  private let code: _QRCode, extent: CGRect
  public init(_ code: _QRCode, in extent: CGRect) {
    self.code = code; self.extent = extent
    super.init(boundingBox: CGRect(x: (code.bounds.minX - extent.minX) / extent.width, y: (code.bounds.minY - extent.minY) / extent.height, width: code.bounds.width / extent.width, height: code.bounds.height / extent.height))
  }
  private func part(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x - extent.minX) / extent.width, y: (p.y - extent.minY) / extent.height) }
  open override var confidence: VNConfidence { 1 }
  open override var topLeft: CGPoint { part(code.topLeft) }
  open override var topRight: CGPoint { part(code.topRight) }
  open override var bottomLeft: CGPoint { part(code.bottomLeft) }
  open override var bottomRight: CGPoint { part(code.bottomRight) }
  open var symbology: VNBarcodeSymbology { VNBarcodeSymbology(rawValue: "VNBarcodeSymbology" + code.kind) }
  open var payloadStringValue: String? { code.text }
  open var payloadData: Data? { Data(code.bytes) }
  /// Only QR codes have one here.
  open var barcodeDescriptor: CIBarcodeDescriptor? { code.descriptor }
}

// MARK: Requests
open class VNRequest: NSObject, @unchecked Sendable {
  open var preferBackgroundProcessing = false, usesCPUOnly = false, revision: Int
  open var completionHandler: VNRequestCompletionHandler?
  fileprivate(set) var found: [VNObservation]?
  fileprivate var isCancelled = false
  public override convenience init() { self.init(completionHandler: nil) }
  public required init(completionHandler: VNRequestCompletionHandler? = nil) { revision = Self.currentRevision; self.completionHandler = completionHandler }
  open func cancel() { isCancelled = true }
  open class var supportedRevisions: IndexSet { [1] }
  open class var defaultRevision: Int { supportedRevisions.last! }
  open class var currentRevision: Int { supportedRevisions.last! }
}
/// Each kind of request has results of its own type. In a protocol's extension this one is there for the rest, and overrides nothing.
public protocol _Request: VNRequest {}
extension VNRequest: _Request {}
extension _Request { public var results: [VNObservation]? { found } }
open class VNImageBasedRequest: VNRequest, @unchecked Sendable { open var regionOfInterest = VNNormalizedIdentityRect }
public enum VNRequestTextRecognitionLevel: Int, Sendable { case accurate, fast }
public let VNRecognizeTextRequestRevision1 = 1, VNRecognizeTextRequestRevision2 = 2, VNRecognizeTextRequestRevision3 = 3
public let VNDetectFaceRectanglesRequestRevision1 = 1, VNDetectFaceRectanglesRequestRevision2 = 2, VNDetectFaceRectanglesRequestRevision3 = 3
public let VNDetectBarcodesRequestRevision1 = 1, VNDetectBarcodesRequestRevision2 = 2, VNDetectBarcodesRequestRevision3 = 3, VNDetectBarcodesRequestRevision4 = 4
open class VNRecognizeTextRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2, 3] }
  open var recognitionLanguages = ["en-US"], customWords: [String] = [], recognitionLevel = VNRequestTextRecognitionLevel.accurate, usesLanguageCorrection = true, automaticallyDetectsLanguage = false, minimumTextHeight: Float = 0
  open func supportedRecognitionLanguages() throws -> [String] { ["en-US"] }
}
extension VNRecognizeTextRequest { public var results: [VNRecognizedTextObservation]? { found as? [VNRecognizedTextObservation] } }
open class VNHorizonObservation: VNObservation, @unchecked Sendable { open var transform: CGAffineTransform { .identity }; open var angle: CGFloat { 0 } }
open class VNDetectHorizonRequest: VNImageBasedRequest, @unchecked Sendable {}
extension VNDetectHorizonRequest { public var results: [VNHorizonObservation]? { found as? [VNHorizonObservation] } }
open class VNDetectTextRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { open var reportCharacterBoxes = false }
open class VNDetectFaceRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { open override class var supportedRevisions: IndexSet { [2, 3] } }
extension VNDetectFaceRectanglesRequest { public var results: [VNFaceObservation]? { found as? [VNFaceObservation] } }
open class VNDetectFaceLandmarksRequest: VNImageBasedRequest, @unchecked Sendable { open var inputFaceObservations: [VNFaceObservation]? }
open class VNDetectBarcodesRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2, 3, 4] }
  open var symbologies: [VNBarcodeSymbology] = [.aztec, .code39, .code93, .code128, .dataMatrix, .ean8, .ean13, .i2of5, .itf14, .pdf417, .qr, .upce]
  open class var supportedSymbologies: [VNBarcodeSymbology] { [.aztec, .code39, .code93, .code128, .dataMatrix, .ean8, .ean13, .i2of5, .itf14, .pdf417, .qr, .upce] }
  open func supportedSymbologies() throws -> [VNBarcodeSymbology] { Self.supportedSymbologies }
}
extension VNDetectBarcodesRequest { public var results: [VNBarcodeObservation]? { found as? [VNBarcodeObservation] } }
open class VNDetectRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { open var minimumAspectRatio: Float = 0.5, maximumAspectRatio: Float = 1, quadratureTolerance: Float = 30, minimumSize: Float = 0.2, minimumConfidence: Float = 0, maximumObservations = 1 }
extension VNDetectRectanglesRequest { public var results: [VNRectangleObservation]? { found as? [VNRectangleObservation] } }
open class VNDetectDocumentSegmentationRequest: VNImageBasedRequest, @unchecked Sendable {}
open class VNClassifyImageRequest: VNImageBasedRequest, @unchecked Sendable {}
extension VNClassifyImageRequest { public var results: [VNClassificationObservation]? { found as? [VNClassificationObservation] } }
open class VNGenerateAttentionBasedSaliencyImageRequest: VNImageBasedRequest, @unchecked Sendable {}
open class VNGenerateObjectnessBasedSaliencyImageRequest: VNImageBasedRequest, @unchecked Sendable {}

// MARK: Handlers
private let noted = NSLock()
nonisolated(unsafe) private var kinds: Set<String> = []
func _noteNothing(_ kind: String) {
  if noted.withLock({ kinds.insert(kind).inserted }) { FileHandle.standardError.write(Data("Vision: \(kind) finds nothing, because recognition is not available on Linux.\n".utf8)) }
}
private func perform(_ requests: [VNRequest], on image: CIImage?) {
  for request in requests {
    let kind = "\(type(of: request))", barcodes = (request as? VNDetectBarcodesRequest).map { Set($0.symbologies.map { String($0.rawValue.dropFirst("VNBarcodeSymbology".count)) }) }
    if barcodes == nil { _noteNothing(kind) }
    guard !request.isCancelled else { request.completionHandler?(request, NSError(domain: VNErrorDomain, code: VNErrorCode.requestCancelled.rawValue)); continue }
    let region = (request as? VNImageBasedRequest)?.regionOfInterest ?? VNNormalizedIdentityRect
    func part(_ image: CIImage) -> CIImage {
      let all = image.extent
      return region == VNNormalizedIdentityRect ? image : image.cropped(to: CGRect(x: all.minX + region.minX * all.width, y: all.minY + region.minY * all.height, width: region.width * all.width, height: region.height * all.height))
    }
    request.found = barcodes.flatMap { kinds in image.map { image in _barcodes(in: part(image), kinds.isEmpty ? nil : kinds).map { VNBarcodeObservation($0, in: image.extent) } } } ?? []
    request.completionHandler?(request, nil)
  }
}
open class VNImageRequestHandler: NSObject, @unchecked Sendable {
  private let image: CIImage?
  private init(_ image: CIImage?, _ orientation: CGImagePropertyOrientation?) { self.image = orientation.flatMap { image?.oriented($0) } ?? image }
  public convenience init(cgImage: CGImage, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cgImage: cgImage), nil) }
  public convenience init(cgImage: CGImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cgImage: cgImage), orientation) }
  public convenience init(cvPixelBuffer: CVPixelBuffer, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cvPixelBuffer: cvPixelBuffer), nil) }
  public convenience init(cvPixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cvPixelBuffer: cvPixelBuffer), orientation) }
  public convenience init(cmSampleBuffer: CMSampleBuffer, options: [VNImageOption: Any] = [:]) { self.init(cmSampleBuffer.imageBuffer.map { CIImage(cvPixelBuffer: $0) }, nil) }
  public convenience init(cmSampleBuffer: CMSampleBuffer, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(cmSampleBuffer.imageBuffer.map { CIImage(cvPixelBuffer: $0) }, orientation) }
  public convenience init(ciImage: CIImage, options: [VNImageOption: Any] = [:]) { self.init(ciImage, nil) }
  public convenience init(ciImage: CIImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(ciImage, orientation) }
  public convenience init(url: URL, options: [VNImageOption: Any] = [:]) { self.init(CIImage(contentsOf: url), nil) }
  public convenience init(url: URL, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(contentsOf: url), orientation) }
  public convenience init(data: Data, options: [VNImageOption: Any] = [:]) { self.init(CIImage(data: data), nil) }
  public convenience init(data: Data, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(data: data), orientation) }
  open func perform(_ requests: [VNRequest]) throws { Vision.perform(requests, on: image) }
}
open class VNSequenceRequestHandler: NSObject, @unchecked Sendable {
  public override init() {}
  open func perform(_ requests: [VNRequest], on image: CGImage) throws { Vision.perform(requests, on: CIImage(cgImage: image)) }
  open func perform(_ requests: [VNRequest], on image: CGImage, orientation: CGImagePropertyOrientation) throws { Vision.perform(requests, on: CIImage(cgImage: image).oriented(orientation)) }
  open func perform(_ requests: [VNRequest], on b: CVPixelBuffer) throws { Vision.perform(requests, on: CIImage(cvPixelBuffer: b)) }
  open func perform(_ requests: [VNRequest], on b: CVPixelBuffer, orientation: CGImagePropertyOrientation) throws { Vision.perform(requests, on: CIImage(cvPixelBuffer: b).oriented(orientation)) }
  open func perform(_ requests: [VNRequest], on b: CMSampleBuffer) throws { Vision.perform(requests, on: b.imageBuffer.map { CIImage(cvPixelBuffer: $0) }) }
  open func perform(_ requests: [VNRequest], on image: CIImage) throws { Vision.perform(requests, on: image) }
  open func perform(_ requests: [VNRequest], onImageData data: Data) throws { Vision.perform(requests, on: CIImage(data: data)) }
}

// MARK: Models
open class VNCoreMLModel: NSObject, @unchecked Sendable {
  open var inputImageFeatureName = "image", featureProvider: (any MLFeatureProvider)?
  public init(for model: MLModel) throws {}
}
public enum VNImageCropAndScaleOption: UInt, Sendable { case centerCrop, scaleFit, scaleFill, scaleFitRotate90CCW = 0x101, scaleFillRotate90CCW }
open class VNCoreMLFeatureValueObservation: VNObservation, @unchecked Sendable { open var featureName: String { "" }; open var featureValue: MLFeatureValue { MLFeatureValue(undefined: .invalid) } }
open class VNPixelBufferObservation: VNObservation, @unchecked Sendable { open var featureName: String? { nil } }
open class VNCoreMLRequest: VNImageBasedRequest, @unchecked Sendable {
  public let model: VNCoreMLModel
  open var imageCropAndScaleOption = VNImageCropAndScaleOption.centerCrop
  public init(model: VNCoreMLModel, completionHandler: VNRequestCompletionHandler? = nil) { self.model = model; super.init(completionHandler: completionHandler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { preconditionFailure("A VNCoreMLRequest needs a model") }
}
