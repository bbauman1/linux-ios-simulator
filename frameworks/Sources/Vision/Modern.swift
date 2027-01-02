import CoreGraphics
import CoreImage
import CoreML
import CoreMedia
import CoreVideo
import ImageIO
import simd
@_exported import Foundation

// The Swift side of Vision that came with iOS 18: requests are values, `perform` returns what they found. The work is that of the older classes.

// MARK: Places
public struct NormalizedPoint: Codable, Hashable, Sendable {
  public var x: CGFloat, y: CGFloat
  public static let zero = NormalizedPoint(x: 0, y: 0)
  public init(x: CGFloat, y: CGFloat) { self.x = x; self.y = y }
  public init(normalizedPoint p: CGPoint) { self.init(x: p.x, y: p.y) }
  public init(imagePoint p: CGPoint, in size: CGSize) { self.init(x: p.x / size.width, y: p.y / size.height) }
  public init(imagePoint p: CGPoint, in size: CGSize, normalizedTo region: NormalizedRect) { self.init(x: (p.x / size.width - region.origin.x) / region.width, y: (p.y / size.height - region.origin.y) / region.height) }
  public var cgPoint: CGPoint { CGPoint(x: x, y: y) }
  public func toImageCoordinates(_ size: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGPoint { CGPoint(x: x * size.width, y: (origin == .upperLeft ? 1 - y : y) * size.height) }
  public func toImageCoordinates(from region: NormalizedRect, imageSize: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGPoint {
    NormalizedPoint(x: region.origin.x + x * region.width, y: region.origin.y + y * region.height).toImageCoordinates(imageSize, origin: origin)
  }
  public func verticallyFlipped() -> NormalizedPoint { NormalizedPoint(x: x, y: 1 - y) }
}
public struct NormalizedRect: Codable, Hashable, Sendable {
  private var x: CGFloat, y: CGFloat
  public private(set) var width: CGFloat, height: CGFloat
  public static let fullImage = NormalizedRect(x: 0, y: 0, width: 1, height: 1)
  public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) { self.x = x; self.y = y; self.width = width; self.height = height }
  public init(normalizedRect r: CGRect) { self.init(x: r.minX, y: r.minY, width: r.width, height: r.height) }
  public init(imageRect r: CGRect, in size: CGSize) { self.init(x: r.minX / size.width, y: r.minY / size.height, width: r.width / size.width, height: r.height / size.height) }
  public init(imageRect r: CGRect, in size: CGSize, normalizedTo region: NormalizedRect) {
    self.init(x: (r.minX / size.width - region.x) / region.width, y: (r.minY / size.height - region.y) / region.height, width: r.width / size.width / region.width, height: r.height / size.height / region.height)
  }
  public var origin: CGPoint { CGPoint(x: x, y: y) }
  public var cgRect: CGRect { CGRect(x: x, y: y, width: width, height: height) }
  public func toImageCoordinates(_ size: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGRect {
    CGRect(x: x * size.width, y: (origin == .upperLeft ? 1 - y - height : y) * size.height, width: width * size.width, height: height * size.height)
  }
  public func toImageCoordinates(from region: NormalizedRect, imageSize: CGSize, origin: CoordinateOrigin = .lowerLeft) -> CGRect { NormalizedRect(normalizedRect: _whole(cgRect, region.cgRect)).toImageCoordinates(imageSize, origin: origin) }
  public func verticallyFlipped() -> NormalizedRect { NormalizedRect(x: x, y: 1 - y - height, width: width, height: height) }
}
public struct NormalizedCircle: Codable, Hashable, Sendable {
  public let center: NormalizedPoint, radius: CGFloat
  public static let zero = NormalizedCircle(center: .zero, radius: 0)
  public init(center: NormalizedPoint, radius: CGFloat) { self.center = center; self.radius = radius }
  public func contains(_ p: NormalizedPoint) -> Bool { hypot(p.x - center.x, p.y - center.y) <= radius }
  public func contains(_ p: NormalizedPoint, inCircumferentialRingOfWidth width: CGFloat) -> Bool { abs(hypot(p.x - center.x, p.y - center.y) - radius) <= width / 2 }
  public static func boundingCircle(for points: [NormalizedPoint]) -> NormalizedCircle {
    let c = _circle(points.map { SIMD2(Float($0.x), Float($0.y)) }); return NormalizedCircle(center: NormalizedPoint(x: CGFloat(c.center.x), y: CGFloat(c.center.y)), radius: CGFloat(c.radius))
  }
}
public protocol BoundingBoxProviding { var boundingBox: NormalizedRect { get } }
public protocol QuadrilateralProviding: BoundingBoxProviding { var topLeft: NormalizedPoint { get }; var topRight: NormalizedPoint { get }; var bottomRight: NormalizedPoint { get }; var bottomLeft: NormalizedPoint { get } }
public protocol BoundingRegionProviding { var boundingRegion: NormalizedRegion { get } }
public typealias NormalizedRegion = ContoursObservation.Contour

// MARK: What was found
public protocol VisionObservation: Codable, CustomStringConvertible, Hashable, Sendable {
  var uuid: UUID { get }; var confidence: Float { get }; var originatingRequestDescriptor: RequestDescriptor? { get }; var timeRange: CMTimeRange? { get }
}
struct _Basics: Codable, Hashable, Sendable {
  var uuid = UUID(), confidence: Float = 1, descriptor: RequestDescriptor?, start: [Double]?
  init(_ o: VNObservation? = nil) { if let o { uuid = o.uuid; confidence = o.confidence; if o.timeRange.duration != .zero || o.timeRange.start != .zero { start = [o.timeRange.start.seconds, o.timeRange.duration.seconds] } } }
}
protocol _Found: VisionObservation { var _basics: _Basics { get set } }
extension _Found {
  func _from(_ d: RequestDescriptor) -> Self { var c = self; c._basics.descriptor = d; return c }
}
extension VisionObservation {
  private var basics: _Basics? { (self as? any _Found)?._basics }
  public var uuid: UUID { basics?.uuid ?? UUID() }
  public var confidence: Float { basics?.confidence ?? 0 }
  public var originatingRequestDescriptor: RequestDescriptor? { basics?.descriptor }
  public var timeRange: CMTimeRange? { basics?.start.map { CMTimeRange(start: CMTime(seconds: $0[0], preferredTimescale: 600), duration: CMTime(seconds: $0[1], preferredTimescale: 600)) } }
  public var description: String { "\(type(of: self))(uuid: \(uuid), confidence: \(confidence))" }
}
/// Where something with four corners is
struct _Corners: Codable, Hashable, Sendable {
  var box: NormalizedRect, points: [NormalizedPoint]
  init(_ o: VNRectangleObservation) { box = NormalizedRect(normalizedRect: o.boundingBox); points = [o.topLeft, o.topRight, o.bottomRight, o.bottomLeft].map { NormalizedPoint(normalizedPoint: $0) } }
}
protocol _Cornered: QuadrilateralProviding { var _corners: _Corners { get } }
extension QuadrilateralProviding {
  private var c: _Corners? { (self as? any _Cornered)?._corners }
  public var boundingBox: NormalizedRect { c?.box ?? .fullImage }
  public var topLeft: NormalizedPoint { c?.points[0] ?? .zero }; public var topRight: NormalizedPoint { c?.points[1] ?? .zero }
  public var bottomRight: NormalizedPoint { c?.points[2] ?? .zero }; public var bottomLeft: NormalizedPoint { c?.points[3] ?? .zero }
}
public struct RectangleObservation: _Found, _Cornered, Sendable {
  var _basics: _Basics, _corners: _Corners
  public init(_ o: VNRectangleObservation) { _basics = _Basics(o); _corners = _Corners(o) }
  public init(topLeft: NormalizedPoint, topRight: NormalizedPoint, bottomRight: NormalizedPoint, bottomLeft: NormalizedPoint) {
    self.init(VNRectangleObservation(_corners: [topLeft, topRight, bottomRight, bottomLeft].map(\.cgPoint)))
  }
}
public struct TextObservation: _Found, _Cornered, Sendable {
  var _basics: _Basics, _corners: _Corners
  public let characterBoxes: [RectangleObservation]?
  public init(_ o: VNTextObservation) { _basics = _Basics(o); _corners = _Corners(o); characterBoxes = o.characterBoxes?.map { RectangleObservation($0) } }
}
public struct BarcodeObservation: _Found, _Cornered, Sendable {
  var _basics: _Basics, _corners: _Corners
  public let symbology: BarcodeSymbology, payloadString: String?, payloadData: Data?, supplementalPayloadString: String?, supplementalPayloadData: Data?, isGS1DataCarrier: Bool, isColorInverted: Bool, supplementalCompositeType: CompositeType?
  public init(_ o: VNBarcodeObservation) { _basics = _Basics(o); _corners = _Corners(o)
    symbology = BarcodeSymbology(o.symbology) ?? .qr; payloadString = o.payloadStringValue; payloadData = o.payloadData
    supplementalPayloadString = nil; supplementalPayloadData = nil; isGS1DataCarrier = false; isColorInverted = false; supplementalCompositeType = nil }
  public var boundingRegion: NormalizedRegion { NormalizedRegion(_corners.points) }
}
public struct RecognizedTextObservation: _Found, _Cornered, Sendable {
  var _basics: _Basics, _corners: _Corners
  private let candidates: [RecognizedText]
  public let isTitle = false, recognitionLanguages: [Locale.Language] = [], shouldWrapToNextLine: Bool? = nil, textDirection: Direction? = nil
  private enum CodingKeys: CodingKey { case _basics, _corners, candidates }
  public init(_ o: VNRecognizedTextObservation) { _basics = _Basics(o); _corners = _Corners(o); candidates = o.topCandidates(10).map { RecognizedText($0) } }
  public var transcript: String { candidates.first?.string ?? "" }
  public var boundingRegion: NormalizedRegion { NormalizedRegion(_corners.points) }
  public func topCandidates(_ maxCandidateCount: Int) -> [RecognizedText] { Array(candidates.prefix(maxCandidateCount)) }
}
public struct RecognizedText: Codable, Hashable, Sendable {
  public let string: String, confidence: Float
  private let parts: [RectangleObservation?]  // one for each character
  init(_ o: VNRecognizedText) {
    let s = o.string; string = s; confidence = o.confidence
    parts = s.indices.map { i in (try? o.boundingBox(for: i..<s.index(after: i))).flatMap { $0 }.map { RectangleObservation($0) } }
  }
  public func boundingBox(for range: Range<String.Index>) -> RectangleObservation? {
    let from = string.distance(from: string.startIndex, to: range.lowerBound), to = string.distance(from: string.startIndex, to: range.upperBound)
    guard from < to, to <= parts.count, let a = parts[from], let b = parts[to - 1] else { return nil }
    return RectangleObservation(topLeft: a.topLeft, topRight: b.topRight, bottomRight: b.bottomRight, bottomLeft: a.bottomLeft)
  }
}
/// Pixels, one or two numbers for each
struct _Pixels: Codable, Hashable, @unchecked Sendable {
  let buffer: CVPixelBuffer
  init(_ buffer: CVPixelBuffer) { self.buffer = buffer }
  static func == (a: Self, b: Self) -> Bool { a.buffer === b.buffer }
  func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(buffer)) }
  enum Keys: CodingKey { case width, height, format, data }
  func encode(to encoder: any Encoder) throws {
    var c = encoder.container(keyedBy: Keys.self); let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer), size = Self.bytes(format); CVPixelBufferLockBaseAddress(buffer, .readOnly); defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    var data = Data(); if let p = CVPixelBufferGetBaseAddress(buffer) { for y in 0..<h { data.append(Data(bytes: p + y * CVPixelBufferGetBytesPerRow(buffer), count: w * size)) } }
    try c.encode(w, forKey: .width); try c.encode(h, forKey: .height); try c.encode(format, forKey: .format); try c.encode(data, forKey: .data)
  }
  init(from decoder: any Decoder) throws {
    let c = try decoder.container(keyedBy: Keys.self), w = try c.decode(Int.self, forKey: .width), h = try c.decode(Int.self, forKey: .height), f = try c.decode(OSType.self, forKey: .format), data = try c.decode(Data.self, forKey: .data), size = Self.bytes(f)
    guard w > 0, h > 0, w <= 32768, h <= 32768, data.count == w * h * size else { throw DecodingError.dataCorruptedError(forKey: .data, in: c, debugDescription: "The pixels don't fit the size") }
    buffer = _buffer(w, h, f) { row, y in data.withUnsafeBytes { row.copyMemory(from: $0.baseAddress! + y * w * size, byteCount: w * size) } }
  }
  static func bytes(_ f: OSType) -> Int { f == kCVPixelFormatType_OneComponent8 ? 1 : f == kCVPixelFormatType_TwoComponent32Float ? 8 : 4 }
  var format: OSType { CVPixelBufferGetPixelFormatType(buffer) }
  var size: CGSize { CGSize(width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer)) }
  func read<R>(_ body: (UnsafeRawPointer) throws -> R) rethrows -> R { CVPixelBufferLockBaseAddress(buffer, .readOnly); defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }; return try body(UnsafeRawPointer(CVPixelBufferGetBaseAddress(buffer)!)) }
  func at(_ p: NormalizedPoint, _ body: (UnsafeRawPointer) -> Float) -> Float {
    let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer), x = max(0, min(w - 1, Int(p.x * CGFloat(w)))), y = max(0, min(h - 1, Int((1 - p.y) * CGFloat(h))))
    return read { body($0 + y * CVPixelBufferGetBytesPerRow(buffer) + x * Self.bytes(format)) }
  }
}
public struct PixelBufferObservation: _Found, Sendable {
  var _basics: _Basics; let _pixels: _Pixels
  public init?(_ o: VNPixelBufferObservation) { _basics = _Basics(o); _pixels = _Pixels(o.pixelBuffer) }
  init(_ buffer: CVPixelBuffer) { _basics = _Basics(); _pixels = _Pixels(buffer) }
  public var size: CGSize { _pixels.size }; public var pixelFormat: OSType { _pixels.format }
  public var pixelBuffer: CVReadOnlyPixelBuffer { CVReadOnlyPixelBuffer(unsafeBuffer: _pixels.buffer) }
  public var cgImage: CGImage {
    get throws {
      let w = Int(size.width), h = Int(size.height), f = pixelFormat; var gray = [UInt8](repeating: 0, count: w * h)
      if f != kCVPixelFormatType_OneComponent8, f != kCVPixelFormatType_OneComponent32Float { guard let made = CIContext().createCGImage(CIImage(cvPixelBuffer: _pixels.buffer), from: CGRect(x: 0, y: 0, width: w, height: h)) else { throw _error(.operationFailed, "The pixels can't be shown") }; return made }
      let step = CVPixelBufferGetBytesPerRow(_pixels.buffer)
      _pixels.read { p in for y in 0..<h { for x in 0..<w { gray[y * w + x] = f == kCVPixelFormatType_OneComponent8 ? p.load(fromByteOffset: y * step + x, as: UInt8.self) : UInt8(max(0, min(1, p.load(fromByteOffset: y * step + x * 4, as: Float.self))) * 255) } } }
      guard let d = CGDataProvider(data: Data(gray) as CFData), let made = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: [], provider: d, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { throw _error(.operationFailed, "The pixels can't be shown") }
      return made
    }
  }
  public func pixel(at p: NormalizedPoint) -> Float { let f = pixelFormat; return _pixels.at(p) { f == kCVPixelFormatType_OneComponent8 ? Float($0.load(as: UInt8.self)) / 255 : $0.load(as: Float.self) } }
  public func withUnsafePointer<R>(_ body: (UnsafeRawPointer) throws -> R) rethrows -> R { try _pixels.read(body) }
}
public struct OpticalFlowObservation: _Found, Sendable {
  var _basics: _Basics; let _pixels: _Pixels
  public init?(_ o: VNPixelBufferObservation) { _basics = _Basics(o); _pixels = _Pixels(o.pixelBuffer) }
  public var size: CGSize { _pixels.size }; public var pixelFormat: OSType { _pixels.format }
  public var pixelBuffer: CVReadOnlyPixelBuffer { CVReadOnlyPixelBuffer(unsafeBuffer: _pixels.buffer) }
  public func flow(at p: NormalizedPoint) -> (Float, Float) { (_pixels.at(p) { $0.load(as: Float.self) }, _pixels.at(p) { $0.load(fromByteOffset: 4, as: Float.self) }) }
  public func withUnsafePointer<R>(_ body: (UnsafeRawPointer) throws -> R) rethrows -> R { try _pixels.read(body) }
}
public struct SaliencyImageObservation: _Found, Sendable {
  var _basics: _Basics; public let heatMap: PixelBufferObservation, salientObjects: [RectangleObservation]
  public init?(_ o: VNSaliencyImageObservation) { _basics = _Basics(o); heatMap = PixelBufferObservation(o.pixelBuffer); salientObjects = (o.salientObjects ?? []).map { RectangleObservation($0) } }
}
public struct DetectedDocumentObservation: _Found, _Cornered, Sendable {
  var _basics: _Basics, _corners: _Corners
  public let globalSegmentationMask: PixelBufferObservation
  public init?(_ o: VNRectangleObservation) { _basics = _Basics(o); _corners = _Corners(o); guard let m = o.globalSegmentationMask else { return nil }; globalSegmentationMask = PixelBufferObservation(m.pixelBuffer) }
}
public struct InstanceMaskObservation: _Found, Sendable {
  private struct Whole: Codable, Hashable, @unchecked Sendable {  // the older object does the work
    let o: VNInstanceMaskObservation; static func == (a: Self, b: Self) -> Bool { a.o === b.o }; func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(o)) }; init(_ o: VNInstanceMaskObservation) { self.o = o }
    func encode(to encoder: any Encoder) throws { var c = encoder.unkeyedContainer(); try c.encode(o.allInstances); try c.encode(_Pixels(o.instanceMask)) }
    init(from decoder: any Decoder) throws {
      var c = try decoder.unkeyedContainer(); let all = try c.decode(IndexSet.self), p = try c.decode(_Pixels.self), w = Int(p.size.width), h = Int(p.size.height), step = CVPixelBufferGetBytesPerRow(p.buffer)
      guard p.format == kCVPixelFormatType_OneComponent8 else { throw DecodingError.dataCorruptedError(in: c, debugDescription: "Not a mask") }
      o = VNInstanceMaskObservation(p.read { q in (0..<(w * h)).map { q.load(fromByteOffset: $0 / w * step + $0 % w, as: UInt8.self) } }, w, h, count: all.last ?? 0, VNNormalizedIdentityRect)
    }
  }
  var _basics: _Basics; private let whole: Whole
  public init?(_ o: VNInstanceMaskObservation) { _basics = _Basics(o); whole = Whole(o) }
  public var allInstances: IndexSet { whole.o.allInstances }
  public var allInstancesMask: PixelBufferObservation { PixelBufferObservation(whole.o.instanceMask) }
  public func instanceAtPoint(_ p: NormalizedPoint) -> IndexSet { let n = whole.o.label(p.cgPoint); return n > 0 ? [n] : [] }
  public func generateMask(for instances: IndexSet) throws -> CVPixelBuffer { try whole.o.generateMask(forInstances: instances) }
  public func generateScaledMask(for instances: IndexSet, scaledToImageFrom handler: ImageRequestHandler) throws -> CVPixelBuffer { try whole.o.generateScaledMaskForImage(forInstances: instances, from: handler.old) }
  public func generateMaskedImage(for instances: IndexSet, imageFrom handler: ImageRequestHandler, croppedToInstancesExtent crop: Bool = false) throws -> CVPixelBuffer { try whole.o.generateMaskedImage(ofInstances: instances, from: handler.old, croppedToInstancesExtent: crop) }
}
public struct DetectedObjectObservation: _Found, BoundingBoxProviding, Sendable {
  var _basics: _Basics; public let boundingBox: NormalizedRect
  public init(_ o: VNDetectedObjectObservation) { _basics = _Basics(o); boundingBox = NormalizedRect(normalizedRect: o.boundingBox) }
  public init(boundingBox: NormalizedRect) { _basics = _Basics(); self.boundingBox = boundingBox }
}
public struct HumanObservation: _Found, BoundingBoxProviding, Sendable {
  var _basics: _Basics; public let boundingBox: NormalizedRect, isUpperBodyOnly: Bool
  public init(_ o: VNHumanObservation) { _basics = _Basics(o); boundingBox = NormalizedRect(normalizedRect: o.boundingBox); isUpperBodyOnly = o.upperBodyOnly }
  public init(boundingBox: NormalizedRect, revision: DetectHumanRectanglesRequest.Revision? = nil) { _basics = _Basics(); self.boundingBox = boundingBox; isUpperBodyOnly = false }
}
public struct ClassificationObservation: _Found, Sendable {
  var _basics: _Basics; public let identifier: String; public var hasPrecisionRecallCurve: Bool { false }
  public init(_ o: VNClassificationObservation) { _basics = _Basics(o); identifier = o.identifier }
  public func hasMinimumPrecision(_ minimumPrecision: Float, forRecall recall: Float) -> Bool { false }
  public func hasMinimumRecall(_ minimumRecall: Float, forPrecision precision: Float) -> Bool { false }
}
public struct RecognizedObjectObservation: _Found, BoundingBoxProviding, Sendable {
  var _basics: _Basics; public let boundingBox: NormalizedRect, labels: [ClassificationObservation]
  public init(_ o: VNRecognizedObjectObservation) { _basics = _Basics(o); boundingBox = NormalizedRect(normalizedRect: o.boundingBox); labels = o.labels.map { ClassificationObservation($0) } }
}
public struct FaceObservation: _Found, BoundingBoxProviding, Sendable {
  var _basics: _Basics; public let boundingBox: NormalizedRect; private let turn: [Double]; public let landmarks: Landmarks2D?, captureQuality: CaptureQuality?
  public init(_ o: VNFaceObservation) { _basics = _Basics(o); boundingBox = NormalizedRect(normalizedRect: o.boundingBox); turn = [o.roll, o.yaw, o.pitch].map { $0?.doubleValue ?? 0 }; landmarks = o.landmarks.flatMap { Landmarks2D($0) }; captureQuality = o.faceCaptureQuality.map { CaptureQuality(score: $0, originatingRequestDescriptor: nil) } }
  var _old: VNFaceObservation { VNFaceObservation(requestRevision: 3, boundingBox: boundingBox.cgRect, roll: NSNumber(value: turn[0]), yaw: NSNumber(value: turn[1]), pitch: NSNumber(value: turn[2])) }
  public init(boundingBox: NormalizedRect, revision: DetectFaceRectanglesRequest.Revision? = nil) { _basics = _Basics(); self.boundingBox = boundingBox; turn = [0, 0, 0]; landmarks = nil; captureQuality = nil }
  public var roll: Measurement<UnitAngle> { Measurement(value: turn[0], unit: .radians) }; public var yaw: Measurement<UnitAngle> { Measurement(value: turn[1], unit: .radians) }; public var pitch: Measurement<UnitAngle> { Measurement(value: turn[2], unit: .radians) }
  public struct CaptureQuality: Codable, Hashable, Sendable { public let score: Float, originatingRequestDescriptor: RequestDescriptor? }
  public struct Landmarks2D: Codable, Hashable, Sendable {
    public let allPoints: Region, faceContour: Region, medianLine: Region, leftEye: Region, rightEye: Region, leftEyebrow: Region, rightEyebrow: Region, nose: Region, noseCrest: Region, outerLips: Region, innerLips: Region, leftPupil: Region, rightPupil: Region
    public let originatingRequestDescriptor: RequestDescriptor?
    init?(_ o: VNFaceLandmarks2D) {
      func r(_ a: VNFaceLandmarkRegion2D?) -> Region? {
        a.map { Region(points: $0.normalizedPoints.map { NormalizedPoint(x: $0.x, y: $0.y) }, pointsClassification: $0.pointsClassification == .closedPath ? .closedPath : $0.pointsClassification == .openPath ? .openPath : .disconnected, precisionEstimatesPerPoint: nil, originatingRequestDescriptor: nil) }
      }
      guard let all = r(o.allPoints), let contour = r(o.faceContour), let median = r(o.medianLine), let le = r(o.leftEye), let re = r(o.rightEye), let lb = r(o.leftEyebrow), let rb = r(o.rightEyebrow), let nose = r(o.nose),
        let crest = r(o.noseCrest), let outer = r(o.outerLips), let inner = r(o.innerLips), let lp = r(o.leftPupil), let rp = r(o.rightPupil) else { return nil }
      (allPoints, faceContour, medianLine, leftEye, rightEye, leftEyebrow, rightEyebrow) = (all, contour, median, le, re, lb, rb)
      (self.nose, noseCrest, outerLips, innerLips, leftPupil, rightPupil, originatingRequestDescriptor) = (nose, crest, outer, inner, lp, rp, nil)
    }
    public struct Region: Codable, Hashable, Sendable {
      public let points: [NormalizedPoint], pointsClassification: PointsClassification, precisionEstimatesPerPoint: [Float]?, originatingRequestDescriptor: RequestDescriptor?
      public func pointsInImageCoordinates(_ size: CGSize, origin: CoordinateOrigin = .lowerLeft) -> [CGPoint] { points.map { $0.toImageCoordinates(size, origin: origin) } }
    }
  }
}
public struct ContoursObservation: _Found, Sendable {
  var _basics: _Basics; public let topLevelContours: [Contour]
  public init(_ o: VNContoursObservation) { _basics = _Basics(o); topLevelContours = o.topLevelContours.map { Contour($0) } }
  public struct Contour: Codable, CustomStringConvertible, Hashable, Sendable {
    public let normalizedPoints: [SIMD2<Float>], aspectRatio: Float, indexPath: IndexPath, childContours: [Contour]
    init(_ c: VNContour) { normalizedPoints = c.normalizedPoints; aspectRatio = c.aspectRatio; indexPath = c.indexPath; childContours = c.childContours.map { Contour($0) } }
    init(_ points: [NormalizedPoint], aspect: Float = 1) { normalizedPoints = points.map { SIMD2(Float($0.x), Float($0.y)) }; aspectRatio = aspect; indexPath = [0]; childContours = [] }
    private var old: VNContour { VNContour(normalizedPoints, aspectRatio) }
    public var pointCount: Int { normalizedPoints.count }; public var points: [NormalizedPoint] { normalizedPoints.map { NormalizedPoint(x: CGFloat($0.x), y: CGFloat($0.y)) } }; public var normalizedPath: CGPath { old.normalizedPath }
    public var boundingBox: NormalizedRect { NormalizedRect(normalizedRect: normalizedPath.boundingBox) }
    /// The smallest rectangle in any direction that holds the contour
    public var boundingQuad: RectangleObservation {
      let hull = _hull(normalizedPoints.map { SIMD2($0.x * aspectRatio, $0.y) }); var best: (Float, [SIMD2<Float>]) = (.infinity, [])
      for i in hull.indices {
        let d = hull[(i + 1) % hull.count] - hull[i], l = _length(d); guard l > 0 else { continue }; let u = d / l, v = SIMD2(-u.y, u.x), a = hull.map { $0.x * u.x + $0.y * u.y }, b = hull.map { $0.x * v.x + $0.y * v.y }
        let (a0, a1, b0, b1) = (a.min()!, a.max()!, b.min()!, b.max()!); if (a1 - a0) * (b1 - b0) < best.0 { best = ((a1 - a0) * (b1 - b0), [u * a0 + v * b0, u * a1 + v * b0, u * a1 + v * b1, u * a0 + v * b1]) }
      }
      let q = best.1.map { NormalizedPoint(x: CGFloat($0.x / aspectRatio), y: CGFloat($0.y)) }; guard q.count == 4 else { let b = boundingBox.cgRect; return RectangleObservation(VNRectangleObservation(_box: b)) }
      let first = q.indices.max { q[$0].y - q[$0].x < q[$1].y - q[$1].x }!  // the hull goes counterclockwise with y upwards
      return RectangleObservation(topLeft: q[first], topRight: q[(first + 3) % 4], bottomRight: q[(first + 2) % 4], bottomLeft: q[(first + 1) % 4])
    }
    public func boundingCircle() -> NormalizedCircle { .boundingCircle(for: points) }
    public func calculateArea(useOrientedArea: Bool = false) -> Double { var a = 0.0; try? VNGeometryUtils.calculateArea(&a, for: old, orientedArea: useOrientedArea); return a }
    public func calculatePerimeter() -> Double { var p = 0.0; try? VNGeometryUtils.calculatePerimeter(&p, for: old); return p }
    public func polygonApproximation(epsilon: Float) throws -> Contour { let c = try old.polygonApproximation(epsilon: epsilon); c.indexPath = indexPath; return Contour(c) }
    public var description: String { "Contour(\(indexPath), \(pointCount) points)" }
  }
  private var all: [Contour] { func list(_ c: [Contour]) -> [Contour] { c.flatMap { [$0] + list($0.childContours) } }; return list(topLevelContours) }
  public var contourCount: Int { all.count }
  public func contourAtIndex(_ index: Int) -> Contour? { let a = all; return a.indices.contains(index) ? a[index] : nil }
  public func countourAtIndexPath(_ path: IndexPath) -> Contour? { all.first { $0.indexPath == path } }
  public var normalizedPath: CGPath { let path = CGMutablePath(); for c in all { path.addPath(c.normalizedPath) }; return path }
}
public struct HorizonObservation: _Found, Sendable {
  var _basics: _Basics; private let turn: Double, size: [Int]
  public init(_ o: VNHorizonObservation) { _basics = _Basics(o); turn = Double(o.angle); size = o._size }
  public var angle: Measurement<UnitAngle> { Measurement(value: turn, unit: .radians) }
  public var transform: CGAffineTransform { transform(for: CGSize(width: size[0], height: size[1])) }
  public func transform(for size: CGSize) -> CGAffineTransform { VNHorizonObservation(turn, size, 1).transform }
}
public struct FeaturePrintObservation: _Found, Sendable {
  var _basics: _Basics; private let numbers: [Float]
  public init(_ o: VNFeaturePrintObservation) { _basics = _Basics(o); numbers = o.numbers }
  public var data: Data { numbers.withUnsafeBytes { Data($0) } }; public var elementCount: Int { numbers.count }; public var elementType: ElementType { .float }
  public func distance(to other: FeaturePrintObservation) throws -> Double { var d: Float = 0; try VNFeaturePrintObservation(numbers).computeDistance(&d, to: VNFeaturePrintObservation(other.numbers)); return Double(d) }
}
public struct ImageTranslationAlignmentObservation: _Found, Sendable {
  var _basics: _Basics; private let move: [CGFloat]
  public init(_ o: VNImageTranslationAlignmentObservation) { _basics = _Basics(o); move = [o.alignmentTransform.tx, o.alignmentTransform.ty] }
  public var alignmentTransform: CGAffineTransform { CGAffineTransform(translationX: move[0], y: move[1]) }
  public func applyTransform(to image: CIImage) -> CIImage { image.transformed(by: alignmentTransform) }
}
public struct ImageHomographicAlignmentObservation: _Found, Sendable {
  var _basics: _Basics; private let warp: [SIMD3<Float>]
  public init(_ o: VNImageHomographicAlignmentObservation) { _basics = _Basics(o); let c = o.warpTransform.columns; warp = [c.0, c.1, c.2] }
  public var warpTransform: matrix_float3x3 { matrix_float3x3(columns: (warp[0], warp[1], warp[2])) }
  public func applyTransform(to image: CIImage) -> CIImage {
    func moved(_ x: CGFloat, _ y: CGFloat) -> CIVector { let p = warpTransform * SIMD3(Float(x), Float(y), 1); return CIVector(x: CGFloat(p.x / p.z), y: CGFloat(p.y / p.z)) }
    let e = image.extent; return image.applyingFilter("CIPerspectiveTransform", parameters: ["inputTopLeft": moved(e.minX, e.maxY), "inputTopRight": moved(e.maxX, e.maxY), "inputBottomLeft": moved(e.minX, e.minY), "inputBottomRight": moved(e.maxX, e.minY)])
  }
}
public struct TrajectoryObservation: _Found, Sendable {
  var _basics: _Basics; public let detectedPoints: [NormalizedPoint], projectedPoints: [NormalizedPoint], equationCoefficients: simd_float3, movingAverageRadius: CGFloat
  public init(_ o: VNTrajectoryObservation) {
    _basics = _Basics(o); detectedPoints = o.detectedPoints.map { NormalizedPoint(normalizedPoint: $0.location) }; projectedPoints = o.projectedPoints.map { NormalizedPoint(normalizedPoint: $0.location) }
    equationCoefficients = o.equationCoefficients; movingAverageRadius = o.movingAverageRadius
  }
}
public struct ImageAestheticsScoresObservation: _Found, Sendable { var _basics: _Basics; public let overallScore: Float, isUtility: Bool; public init(_ o: VNImageAestheticsScoresObservation) { _basics = _Basics(o); overallScore = o.overallScore; isUtility = o.isUtility } }
public struct SmudgeObservation: _Found, Sendable { var _basics: _Basics }
public struct CoreMLFeatureValueObservation: _Found, Sendable {
  private struct Value: Codable, Hashable, @unchecked Sendable {
    let v: MLFeatureValue; init(_ v: MLFeatureValue) { self.v = v }; static func == (a: Self, b: Self) -> Bool { a.v === b.v }; func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(v)) }
    func encode(to encoder: any Encoder) throws { throw _error(.notImplemented, "Values of models can't be stored") }; init(from decoder: any Decoder) throws { throw _error(.notImplemented, "Values of models can't be stored") }
  }
  var _basics: _Basics; public let featureName: String; private let value: Value
  public init?(_ o: VNCoreMLFeatureValueObservation) { _basics = _Basics(o); featureName = o.featureName; value = Value(o.featureValue) }
  public var featureValue: MLSendableFeatureValue { MLSendableFeatureValue(value.v) ?? MLSendableFeatureValue(undefined: value.v.type) }
}

// MARK: People, hands and animals. Nothing finds them here.
public struct Joint: Codable, Hashable, Sendable {
  public let location: NormalizedPoint, jointName: String, confidence: Float
  public func distance(to other: Joint) -> CGFloat { hypot(location.x - other.location.x, location.y - other.location.y) }
}
public struct Joint3D: @unchecked Sendable {
  public let position: simd_float4x4, localPosition: simd_float4x4, identifier: String, parentJoint: String
  public init(position: simd_float4x4, localPosition: simd_float4x4, identifer: String, parentJoint: String) { self.position = position; self.localPosition = localPosition; identifier = identifer; self.parentJoint = parentJoint }
}
public protocol PoseProviding {
  associatedtype PoseJointName: Hashable; associatedtype PoseJointsGroupName: Hashable
  var availableJointNames: [PoseJointName] { get }; var availableJointsGroupNames: [PoseJointsGroupName] { get }
  func joint(for name: PoseJointName) -> Joint?; func allJoints(in group: PoseJointsGroupName?) -> [PoseJointName: Joint]
}
extension PoseProviding {
  public var availableJointNames: [PoseJointName] { [] }; public var availableJointsGroupNames: [PoseJointsGroupName] { [] }
  public func joint(for name: PoseJointName) -> Joint? { nil }; public func allJoints(in group: PoseJointsGroupName? = nil) -> [PoseJointName: Joint] { [:] }
}
public struct HumanHandPoseObservation: _Found, PoseProviding, Sendable {
  public typealias PoseJointName = JointName; public typealias PoseJointsGroupName = JointsGroupName
  var _basics: _Basics; public init(_ o: VNHumanHandPoseObservation) { _basics = _Basics(o) }
  public var chirality: Chirality? { nil }; public var keypoints: MLMultiArray { get throws { throw _error(.operationFailed, "There are no points") } }
}
public struct HumanBodyPoseObservation: _Found, PoseProviding, Sendable {
  public typealias PoseJointName = JointName; public typealias PoseJointsGroupName = JointsGroupName
  var _basics: _Basics; public init(_ o: VNHumanBodyPoseObservation) { _basics = _Basics(o) }
  public var leftHand: HumanHandPoseObservation? { nil }; public var rightHand: HumanHandPoseObservation? { nil }; public var keypoints: MLMultiArray { get throws { throw _error(.operationFailed, "There are no points") } }
}
public struct AnimalBodyPoseObservation: _Found, PoseProviding, Sendable {
  public typealias PoseJointName = JointName; public typealias PoseJointsGroupName = JointsGroupName
  var _basics: _Basics; public init(_ o: VNAnimalBodyPoseObservation) { _basics = _Basics(o) }
}
public struct HumanBodyPose3DObservation: _Found, Sendable {
  var _basics: _Basics; public init(_ o: VNHumanBodyPose3DObservation) { _basics = _Basics(o) }
  public var bodyHeight: Measurement<UnitLength> { Measurement(value: 1.8, unit: .meters) }; public var cameraOriginMatrix: simd_float4x4 { matrix_identity_float4x4 }; public var heightEstimationTechnique: EstimationTechnique { .reference }
  public var availableJointNames: [JointName] { [] }; public var availableJointsGroupNames: [JointsGroupName] { [] }
  public func allJoints(in group: JointsGroupName? = nil) -> [JointName: Joint3D] { [:] }; public func joint(for name: JointName) -> Joint3D? { nil }
  public func parentJointName(for name: JointName) -> JointName { .root }; public func cameraRelativePosition(for name: JointName) -> simd_float4x4 { matrix_identity_float4x4 }; public func pointInImage(for name: JointName) -> NormalizedPoint { .zero }
}

// MARK: Documents
public struct DocumentObservation: _Found, Sendable {
  var _basics: _Basics; public let document: Container
  init(_ lines: [RecognizedTextObservation], _ barcodes: [BarcodeObservation]) { _basics = _Basics(); document = Container(text: .init(lines), title: nil, paragraphs: lines.isEmpty ? [] : [.init(lines)], lists: [], tables: [], barcodes: barcodes) }
  public struct Container: BoundingRegionProviding, Codable, Hashable, Sendable {
    public let text: Text, title: Text?, paragraphs: [Text], lists: [List], tables: [Table], barcodes: [BarcodeObservation]
    public var boundingRegion: NormalizedRegion { text.boundingRegion }
    public struct Text: BoundingRegionProviding, Codable, Hashable, Sendable {
      public let lines: [RecognizedTextObservation]
      init(_ lines: [RecognizedTextObservation]) { self.lines = lines }
      public var transcript: String { lines.map(\.transcript).joined(separator: "\n") }; public var words: [RecognizedTextObservation]? { nil }; public var detectedData: [DataDetectorMatch] { [] }; public var textAlignment: Alignment? { nil }
      public var boundingRegion: NormalizedRegion { let b = lines.map(\.boundingBox.cgRect).reduce(CGRect.null) { $0.union($1) }; return NormalizedRegion(b.isNull ? [] : [NormalizedPoint(x: b.minX, y: b.maxY), NormalizedPoint(x: b.maxX, y: b.maxY), NormalizedPoint(x: b.maxX, y: b.minY), NormalizedPoint(x: b.minX, y: b.minY)]) }
      public func boundingRegion(for range: Range<String.Index>) -> NormalizedRegion? { nil }
    }
    public struct List: BoundingRegionProviding, Codable, Hashable, Sendable {
      public let items: [Item], boundingRegion: NormalizedRegion
      public struct Item: Codable, Hashable, Sendable { public let itemString: String, markerString: String, markerType: Marker?, content: Container }
    }
    public struct Table: BoundingRegionProviding, Codable, Hashable, Sendable {
      public let rows: [[Cell]], columns: [[Cell]], boundingRegion: NormalizedRegion
      public func cell(row: Int, col: Int) -> Cell? { rows.joined().first { $0.rowRange.contains(row) && $0.columnRange.contains(col) } }
      public struct Cell: Codable, Hashable, Sendable { public let rowRange: ClosedRange<Int>, columnRange: ClosedRange<Int>, content: Container }
    }
    public struct DataDetectorMatch: BoundingRegionProviding, Codable, Hashable, Sendable { public let boundingRegion: NormalizedRegion }
  }
}

// MARK: Requests
public protocol VisionRequest: CustomStringConvertible, Hashable, Sendable {
  associatedtype Result: Sendable
  var descriptor: RequestDescriptor { get }; var supportedComputeStageDevices: [ComputeStage: [MLComputeDevice]] { get }
  func computeDevice(for stage: ComputeStage) -> MLComputeDevice?; mutating func setComputeDevice(_ device: MLComputeDevice?, for stage: ComputeStage)
}
extension VisionRequest {
  public var supportedComputeStageDevices: [ComputeStage: [MLComputeDevice]] { [.main: []] }
  public func computeDevice(for stage: ComputeStage) -> MLComputeDevice? { nil }
  public mutating func setComputeDevice(_ device: MLComputeDevice?, for stage: ComputeStage) {}  // there is only one to choose from
}
public protocol ImageProcessingRequest: VisionRequest {
  var regionOfInterest: NormalizedRect { get set }
  func perform(on url: URL, orientation: CGImagePropertyOrientation?) async throws -> Result
  func perform(on data: Data, orientation: CGImagePropertyOrientation?) async throws -> Result
  func perform(on image: CGImage, orientation: CGImagePropertyOrientation?) async throws -> Result
  func perform(on buffer: CVPixelBuffer, orientation: CGImagePropertyOrientation?) async throws -> Result
  func perform(on buffer: CMSampleBuffer, orientation: CGImagePropertyOrientation?) async throws -> Result
  func perform(on image: CIImage, orientation: CGImagePropertyOrientation?) async throws -> Result
}
extension ImageProcessingRequest {
  public func perform(on url: URL, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try await ImageRequestHandler(url, orientation: orientation).perform(self) }
  public func perform(on data: Data, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try await ImageRequestHandler(data, orientation: orientation).perform(self) }
  public func perform(on image: CGImage, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try await ImageRequestHandler(image, orientation: orientation).perform(self) }
  public func perform(on buffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try await ImageRequestHandler(buffer, orientation: orientation).perform(self) }
  public func perform(on buffer: CMSampleBuffer, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try await ImageRequestHandler(buffer, orientation: orientation).perform(self) }
  public func perform(on image: CIImage, orientation: CGImagePropertyOrientation? = nil) async throws -> Result { try await ImageRequestHandler(image, orientation: orientation).perform(self) }
}
public protocol StatefulRequest: AnyObject, VisionRequest { var frameAnalysisSpacing: CMTime { get }; var minimumLatencyFrameCount: Int { get } }
extension StatefulRequest { public var minimumLatencyFrameCount: Int { 1 } }
public protocol TargetedRequest: VisionRequest {}
/// Every request here: how the older class does it, and what comes out of that
protocol _Bridge: VisionRequest { func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result; func _made(_ result: Result) -> VisionResult }
func _run<O: VNObservation>(_ request: VNRequest, _ region: NormalizedRect, _ picture: _Picture, _ time: CMTime?, _ sequence: _Sequence? = nil, _ type: O.Type = O.self) throws -> [O] {
  (request as? VNImageBasedRequest)?.regionOfInterest = region.cgRect; try _perform([request], on: picture, time: time, sequence: sequence); return (request.found ?? []) as? [O] ?? []
}
private final class Lock<T>: @unchecked Sendable { private var v: T; private let l = NSLock(); init(_ v: T) { self.v = v }; var value: T { get { l.withLock { v } } set { l.withLock { v = newValue } } } }
private func result<T: VisionRequest>(_ request: T, _ picture: _Picture?, _ time: CMTime?, from still: _Picture? = nil) throws -> T.Result {
  guard let picture else { throw VisionError.invalidImage("The picture can't be read") }
  guard let known = request as? any _Bridge else { throw _error(.unsupportedRequest, "\(T.self) is not one of Vision's requests") }
  func run<B: _Bridge>(_ b: B) throws -> T.Result { try b._work(picture, time, from: still) as! T.Result }
  return try run(known)
}
private func outcome(_ request: any VisionRequest, _ picture: _Picture?, _ time: CMTime?, from still: _Picture? = nil) -> VisionResult {
  func run<B: _Bridge>(_ b: B) -> VisionResult { do { return b._made(try result(b, picture, time, from: still)) } catch { return .error(request, error) } }
  if let known = request as? any _Bridge { return run(known) }
  return .error(request, _error(.unsupportedRequest, "\(type(of: request)) is not one of Vision's requests"))
}
public final class ImageRequestHandler: Sendable {
  let old: VNImageRequestHandler
  public init(_ url: URL, orientation: CGImagePropertyOrientation? = nil) { old = VNImageRequestHandler(url: url, orientation: orientation ?? .up) }
  public init(_ data: Data, orientation: CGImagePropertyOrientation? = nil) { old = VNImageRequestHandler(data: data, orientation: orientation ?? .up) }
  public init(_ image: CGImage, orientation: CGImagePropertyOrientation? = nil) { old = VNImageRequestHandler(cgImage: image, orientation: orientation ?? .up) }
  public init(_ buffer: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) { old = VNImageRequestHandler(cvPixelBuffer: buffer, orientation: orientation ?? .up) }
  public init(_ buffer: CMSampleBuffer, orientation: CGImagePropertyOrientation? = nil) { old = VNImageRequestHandler(cmSampleBuffer: buffer, orientation: orientation ?? .up) }
  public init(_ image: CIImage, orientation: CGImagePropertyOrientation? = nil) { old = VNImageRequestHandler(ciImage: image, orientation: orientation ?? .up) }
  public func perform<T: ImageProcessingRequest>(_ request: T) async throws -> T.Result { try result(request, old.picture, old.time) }
  public func perform<each T: ImageProcessingRequest>(_ request: repeat each T) async throws -> (repeat (each T).Result) { try (repeat result(each request, old.picture, old.time)) }
  public func performAll(_ requests: some Collection<any VisionRequest>) -> some AsyncSequence<VisionResult, Never> {
    let all = Array(requests), old = old; return AsyncStream<VisionResult> { c in Task.detached { for r in all { c.yield(outcome(r, old.picture, old.time)) }; c.finish() } }
  }
}
/// The target is laid over the source.
public final class TargetedImageRequestHandler: Sendable {
  private let source: _Picture?, target: _Picture?
  private init(_ a: CIImage?, _ b: CIImage?, _ o: CGImagePropertyOrientation?) { source = _Picture(o.flatMap { a?.oriented($0) } ?? a); target = _Picture(o.flatMap { b?.oriented($0) } ?? b) }
  public convenience init(sourceURL: URL, targetURL: URL, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(contentsOf: sourceURL), CIImage(contentsOf: targetURL), orientation) }
  public convenience init(source: Data, target: Data, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(data: source), CIImage(data: target), orientation) }
  public convenience init(source: CGImage, target: CGImage, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(cgImage: source), CIImage(cgImage: target), orientation) }
  public convenience init(source: CVPixelBuffer, target: CVPixelBuffer, orientation: CGImagePropertyOrientation? = nil) { self.init(CIImage(cvPixelBuffer: source), CIImage(cvPixelBuffer: target), orientation) }
  public convenience init(source: CMSampleBuffer, target: CMSampleBuffer, orientation: CGImagePropertyOrientation? = nil) { self.init(source._picture, target._picture, orientation) }
  public convenience init(source: CIImage, target: CIImage, orientation: CGImagePropertyOrientation? = nil) { self.init(source as CIImage?, target as CIImage?, orientation) }
  private func one<T: TargetedRequest>(_ request: T) throws -> T.Result { guard let source else { throw VisionError.invalidImage("The source can't be read") }; return try result(request, target, nil, from: source) }
  public func perform<T: TargetedRequest>(_ request: T) async throws -> T.Result { try one(request) }
  public func perform<each T: TargetedRequest>(_ request: repeat each T) async throws -> (repeat (each T).Result) { try (repeat one(each request)) }
  public func performAll(_ requests: some Collection<any TargetedRequest>) -> some AsyncSequence<VisionResult, Never> {
    let all = Array(requests), source = source, target = target; return AsyncStream<VisionResult> { c in Task.detached { for r in all { c.yield(outcome(r, target, nil, from: source)) }; c.finish() } }
  }
}
public actor VideoProcessor {
  public enum Cadence: Sendable { case timeInterval(CMTime), frameInterval(Int) }
  public init(_ url: URL) {}
  public func addRequest<T: VisionRequest>(_ request: T, cadence: Cadence? = nil) async throws -> some AsyncSequence<T.Result, any Error> { AsyncThrowingStream<T.Result, any Error> { $0.finish(throwing: _error(.notImplemented, "VideoProcessor is not available on Linux")) } }
  public func removeRequest(_ request: any VisionRequest) async -> Bool { false }
  public func startAnalysis(of timeRange: CMTimeRange? = nil) {}
  public func cancel() async {}
}
public struct CoreMLModelContainer: Hashable, @unchecked Sendable {
  let model: VNCoreMLModel
  public init(model: MLModel, featureProvider: (any MLFeatureProvider)? = nil) throws { self.model = try VNCoreMLModel(for: model); self.model.featureProvider = featureProvider }
  public var inputImageFeatureName: String { model.inputImageFeatureName }
  public static func == (a: Self, b: Self) -> Bool { a.model === b.model }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(model)) }
}
extension ImageCropAndScaleAction { var old: VNImageCropAndScaleOption { switch self { case .centerCrop: .centerCrop; case .scaleToFit: .scaleFit; default: .scaleFill } } }
public enum DownloadableAssetsRequestStatus: Sendable { case ready, notReady }
public protocol DownloadableAssetsRequest { var assetStatus: DownloadableAssetsRequestStatus { get async }; func downloadAssets() async throws }
extension DownloadableAssetsRequest { public var assetStatus: DownloadableAssetsRequestStatus { get async { .notReady } }; public func downloadAssets() async throws { throw _error(.dataUnavailable, "Apple's models are not available on Linux") } }
extension BarcodeSymbology {
  init?(_ o: VNBarcodeSymbology) { guard let i = Self.names.first(where: { $0.1 == o }) else { return nil }; self = i.0 }
  var old: VNBarcodeSymbology { Self.names.first { $0.0 == self }!.1 }
  private static let names: [(BarcodeSymbology, VNBarcodeSymbology)] = [(.aztec, .aztec), (.codabar, .codabar), (.code128, .code128), (.code39, .code39), (.code39Checksum, .code39Checksum), (.code39FullASCII, .code39FullASCII), (.code39FullASCIIChecksum, .code39FullASCIIChecksum), (.code93, .code93), (.code93i, .code93i), (.dataMatrix, .dataMatrix), (.ean13, .ean13), (.ean8, .ean8), (.gs1DataBar, .gs1DataBar), (.gs1DataBarExpanded, .gs1DataBarExpanded), (.gs1DataBarLimited, .gs1DataBarLimited), (.i2of5, .i2of5), (.i2of5Checksum, .i2of5Checksum), (.itf14, .itf14), (.microPDF417, .microPDF417), (.microQR, .microQR), (.msiPlessey, .msiPlessey), (.pdf417, .pdf417), (.qr, .qr), (.upce, .upce)]
}
public struct DetectRectanglesRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [RectangleObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectRectanglesRequest(revision) }
  public var description: String { "DetectRectanglesRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var minimumAspectRatio: Float = 0.5, maximumAspectRatio: Float = 1, minimumSize: Float = 0.2, minimumConfidence: Float = 0, quadratureToleranceDegrees: Float = 30, maximumObservations = 1
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectRectanglesRequest(); r.minimumAspectRatio = minimumAspectRatio; r.maximumAspectRatio = maximumAspectRatio; r.minimumSize = minimumSize; r.minimumConfidence = minimumConfidence; r.quadratureTolerance = quadratureToleranceDegrees; r.maximumObservations = maximumObservations
    let all: [VNRectangleObservation] = try _run(r, regionOfInterest, picture, time); return all.map { RectangleObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectRectangles(self, result) }
}
public struct DetectDocumentSegmentationRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = DetectedDocumentObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectDocumentSegmentationRequest(revision) }
  public var description: String { "DetectDocumentSegmentationRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectDocumentSegmentationRequest()
    let all: [VNRectangleObservation] = try _run(r, regionOfInterest, picture, time); return all.compactMap { DetectedDocumentObservation($0)?._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .detectDocumentSegmentation(self, result) }
}
public struct DetectContoursRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = ContoursObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectContoursRequest(revision) }
  public var description: String { "DetectContoursRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var contrastAdjustment: Float = 2, contrastPivot: Float? = 0.5, detectsDarkOnLight = true, maximumImageDimension = 512
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectContoursRequest(); r.contrastAdjustment = contrastAdjustment; r.contrastPivot = contrastPivot.map { NSNumber(value: $0) }; r.detectsDarkOnLight = detectsDarkOnLight; r.maximumImageDimension = maximumImageDimension
    let all: [VNContoursObservation] = try _run(r, regionOfInterest, picture, time); guard let found = all.map { ContoursObservation($0)._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .detectContours(self, result) }
}
public struct DetectHorizonRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = HorizonObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectHorizonRequest(revision) }
  public var description: String { "DetectHorizonRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectHorizonRequest()
    let all: [VNHorizonObservation] = try _run(r, regionOfInterest, picture, time); return all.map { HorizonObservation($0)._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .detectHorizon(self, result) }
}
public struct DetectTextRectanglesRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [TextObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectTextRectanglesRequest(revision) }
  public var description: String { "DetectTextRectanglesRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var reportCharacterBoxes = false
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectTextRectanglesRequest(); r.reportCharacterBoxes = reportCharacterBoxes
    let all: [VNTextObservation] = try _run(r, regionOfInterest, picture, time); return all.map { TextObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectTextRectangles(self, result) }
}
public struct RecognizeTextRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [RecognizedTextObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision3] }
  public var descriptor: RequestDescriptor { .recognizeTextRequest(revision) }
  public var description: String { "RecognizeTextRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var recognitionLanguages = [Locale.Language(identifier: "en-US")], customWords: [String] = [], recognitionLevel = RecognitionLevel.accurate, usesLanguageCorrection = true, automaticallyDetectsLanguage = false, minimumTextHeightFraction: Float = 0
  public var supportedRecognitionLanguages: [Locale.Language] { VNRecognizeTextRequest.languages.map { Locale.Language(identifier: $0) } }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision3 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNRecognizeTextRequest(); r.recognitionLanguages = recognitionLanguages.map(\.maximalIdentifier); r.customWords = customWords; r.recognitionLevel = recognitionLevel == .fast ? .fast : .accurate; r.usesLanguageCorrection = usesLanguageCorrection; r.automaticallyDetectsLanguage = automaticallyDetectsLanguage; r.minimumTextHeight = minimumTextHeightFraction
    let all: [VNRecognizedTextObservation] = try _run(r, regionOfInterest, picture, time); return all.map { RecognizedTextObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .recognizeText(self, result) }
}
public struct DetectBarcodesRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [BarcodeObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision4] }
  public var descriptor: RequestDescriptor { .detectBarcodesRequest(revision) }
  public var description: String { "DetectBarcodesRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var symbologies = VNDetectBarcodesRequest.supportedSymbologies.compactMap { BarcodeSymbology($0) }, coalescesCompositeSymbologies = false
  public var supportedSymbologies: [BarcodeSymbology] { VNDetectBarcodesRequest.supportedSymbologies.compactMap { BarcodeSymbology($0) } }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision4 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectBarcodesRequest(); r.symbologies = symbologies.map(\.old)
    let all: [VNBarcodeObservation] = try _run(r, regionOfInterest, picture, time); return all.map { BarcodeObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectBarcodes(self, result) }
}
public struct DetectFaceRectanglesRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [FaceObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision3, .revision4] }
  public var descriptor: RequestDescriptor { .detectFaceRectanglesRequest(revision) }
  public var description: String { "DetectFaceRectanglesRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision4 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectFaceRectanglesRequest()
    let all: [VNFaceObservation] = try _run(r, regionOfInterest, picture, time); return all.map { FaceObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectFaceRectangles(self, result) }
}
public struct DetectFaceLandmarksRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [FaceObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision3, .revision4] }
  public var descriptor: RequestDescriptor { .detectFaceLandmarksRequest(revision) }
  public var description: String { "DetectFaceLandmarksRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var inputFaceObservations: [FaceObservation]?
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision4 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectFaceLandmarksRequest(); r.inputFaceObservations = inputFaceObservations?.map(\._old)
    let all: [VNFaceObservation] = try _run(r, regionOfInterest, picture, time); return all.map { FaceObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectFaceLandmarks(self, result) }
}
public struct DetectFaceCaptureQualityRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [FaceObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision3] }
  public var descriptor: RequestDescriptor { .detectFaceCaptureQualityRequest(revision) }
  public var description: String { "DetectFaceCaptureQualityRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var inputFaceObservations: [FaceObservation]?
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision3 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectFaceCaptureQualityRequest(); r.inputFaceObservations = inputFaceObservations?.map(\._old)
    let all: [VNFaceObservation] = try _run(r, regionOfInterest, picture, time); return all.map { FaceObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectFaceCaptureQuality(self, result) }
}
public struct DetectHumanRectanglesRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [HumanObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2, .revision3] }
  public var descriptor: RequestDescriptor { .detectHumanRectanglesRequest(revision) }
  public var description: String { "DetectHumanRectanglesRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var upperBodyOnly = false
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision3 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectHumanRectanglesRequest(); r.upperBodyOnly = upperBodyOnly
    let all: [VNHumanObservation] = try _run(r, regionOfInterest, picture, time); return all.map { HumanObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectHumanRectangles(self, result) }
}
public struct DetectHumanBodyPoseRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [HumanBodyPoseObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2] }
  public var descriptor: RequestDescriptor { .detectHumanBodyPoseRequest(revision) }
  public var description: String { "DetectHumanBodyPoseRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var detectsHands = false
  public var supportedJointNames: [HumanBodyPoseObservation.JointName] { HumanBodyPoseObservation.JointName.allCases }; public var supportedJointsGroupNames: [HumanBodyPoseObservation.JointsGroupName] { HumanBodyPoseObservation.JointsGroupName.allCases }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision2 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectHumanBodyPoseRequest()
    let all: [VNHumanBodyPoseObservation] = try _run(r, regionOfInterest, picture, time); return all.map { HumanBodyPoseObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectHumanBodyPose(self, result) }
}
public struct DetectHumanHandPoseRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [HumanHandPoseObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectHumanHandPoseRequest(revision) }
  public var description: String { "DetectHumanHandPoseRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var maximumHandCount = 2
  public var supportedJointNames: [HumanHandPoseObservation.JointName] { HumanHandPoseObservation.JointName.allCases }; public var supportedJointsGroupNames: [HumanHandPoseObservation.JointsGroupName] { HumanHandPoseObservation.JointsGroupName.allCases }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectHumanHandPoseRequest(); r.maximumHandCount = maximumHandCount
    let all: [VNHumanHandPoseObservation] = try _run(r, regionOfInterest, picture, time); return all.map { HumanHandPoseObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectHumanHandPose(self, result) }
}
public struct DetectAnimalBodyPoseRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [AnimalBodyPoseObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectAnimalBodyPoseRequest(revision) }
  public var description: String { "DetectAnimalBodyPoseRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var supportedJointNames: [AnimalBodyPoseObservation.JointName] { AnimalBodyPoseObservation.JointName.allCases }; public var supportedJointsGroupNames: [AnimalBodyPoseObservation.JointsGroupName] { AnimalBodyPoseObservation.JointsGroupName.allCases }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectAnimalBodyPoseRequest()
    let all: [VNAnimalBodyPoseObservation] = try _run(r, regionOfInterest, picture, time); return all.map { AnimalBodyPoseObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectAnimalBodyPose(self, result) }
}
public struct RecognizeAnimalsRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [RecognizedObjectObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2, .revision3] }
  public var descriptor: RequestDescriptor { .recognizeAnimalsRequest(revision) }
  public var description: String { "RecognizeAnimalsRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var supportedAnimals: [Animal] { Animal.allCases }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision3 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNRecognizeAnimalsRequest()
    let all: [VNRecognizedObjectObservation] = try _run(r, regionOfInterest, picture, time); return all.map { RecognizedObjectObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .recognizeAnimals(self, result) }
}
public struct ClassifyImageRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [ClassificationObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2] }
  public var descriptor: RequestDescriptor { .classifyImageRequest(revision) }
  public var description: String { "ClassifyImageRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var cropAndScaleAction = ImageCropAndScaleAction.centerCrop; public var supportedIdentifiers: [String] { [] }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision2 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNClassifyImageRequest()
    let all: [VNClassificationObservation] = try _run(r, regionOfInterest, picture, time); return all.map { ClassificationObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .classifyImage(self, result) }
}
public struct GenerateAttentionBasedSaliencyImageRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = SaliencyImageObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2] }
  public var descriptor: RequestDescriptor { .generateAttentionBasedSaliencyImageRequest(revision) }
  public var description: String { "GenerateAttentionBasedSaliencyImageRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision2 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNGenerateAttentionBasedSaliencyImageRequest()
    let all: [VNSaliencyImageObservation] = try _run(r, regionOfInterest, picture, time); guard let found = all.compactMap { SaliencyImageObservation($0)?._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .generateAttentionBasedSaliencyImage(self, result) }
}
public struct GenerateObjectnessBasedSaliencyImageRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = SaliencyImageObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2] }
  public var descriptor: RequestDescriptor { .generateObjectnessBasedSaliencyImageRequest(revision) }
  public var description: String { "GenerateObjectnessBasedSaliencyImageRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision2 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNGenerateObjectnessBasedSaliencyImageRequest()
    let all: [VNSaliencyImageObservation] = try _run(r, regionOfInterest, picture, time); guard let found = all.compactMap { SaliencyImageObservation($0)?._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .generateObjectnessBasedSaliencyImage(self, result) }
}
public struct GenerateImageFeaturePrintRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = FeaturePrintObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2] }
  public var descriptor: RequestDescriptor { .generateImageFeaturePrintRequest(revision) }
  public var description: String { "GenerateImageFeaturePrintRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var cropAndScaleAction = ImageCropAndScaleAction.scaleToFill
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision2 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNGenerateImageFeaturePrintRequest(); r.imageCropAndScaleOption = cropAndScaleAction.old
    let all: [VNFeaturePrintObservation] = try _run(r, regionOfInterest, picture, time); guard let found = all.map { FeaturePrintObservation($0)._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .generateImageFeaturePrint(self, result) }
}
public struct GenerateForegroundInstanceMaskRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = InstanceMaskObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .generateForegroundInstanceMaskRequest(revision) }
  public var description: String { "GenerateForegroundInstanceMaskRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNGenerateForegroundInstanceMaskRequest()
    let all: [VNInstanceMaskObservation] = try _run(r, regionOfInterest, picture, time); return all.compactMap { InstanceMaskObservation($0)?._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .generateForegroundInstanceMask(self, result) }
}
public struct GeneratePersonInstanceMaskRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = InstanceMaskObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .generatePersonInstanceMaskRequest(revision) }
  public var description: String { "GeneratePersonInstanceMaskRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNGeneratePersonInstanceMaskRequest()
    let all: [VNInstanceMaskObservation] = try _run(r, regionOfInterest, picture, time); return all.compactMap { InstanceMaskObservation($0)?._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .generatePersonInstanceMask(self, result) }
}
public struct CalculateImageAestheticsScoresRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = ImageAestheticsScoresObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .calculateImageAestheticsScoresRequest(revision) }
  public var description: String { "CalculateImageAestheticsScoresRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage
  public var cropAndScaleAction = ImageCropAndScaleAction.scaleToFill
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNCalculateImageAestheticsScoresRequest()
    let all: [VNImageAestheticsScoresObservation] = try _run(r, regionOfInterest, picture, time); guard let found = all.map { ImageAestheticsScoresObservation($0)._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .calculateImageAestheticsScores(self, result) }
}
public struct DetectLensSmudgeRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = SmudgeObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectLensSmudgeRequest(revision) }
  public var description: String { "DetectLensSmudgeRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage, cropAndScaleAction = ImageCropAndScaleAction.scaleToFill
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> SmudgeObservation { var b = _Basics(); b.confidence = 0; return SmudgeObservation(_basics: b)._from(descriptor) }
  func _made(_ result: Result) -> VisionResult { .detectLensSmudge(self, result) }
}
public struct RecognizeDocumentsRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [DocumentObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .recognizeDocumentsRequest(revision) }
  public var description: String { "RecognizeDocumentsRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage, textRecognitionOptions = TextRecognitionOptions(), barcodeDetectionOptions = BarcodeDetectionOptions()
  public var supportedRecognitionLanguages: [Locale.Language] { [Locale.Language(identifier: "en-US")] }; public var supportedBarcodeSymbologies: [BarcodeSymbology] { DetectBarcodesRequest().supportedSymbologies }
  public struct TextRecognitionOptions: Hashable, Sendable { public var recognitionLanguages = [Locale.Language(identifier: "en-US")], customWords: [String] = [], automaticallyDetectLanguage = true, useLanguageCorrection = true, maximumCandidateCount = 1, minimumTextHeightFraction: Float = 0 }
  public struct BarcodeDetectionOptions: Hashable, Sendable { public var enabled = false, symbologies: [BarcodeSymbology] = [], coalesceCompositeSymbologies = false }
  public init(_ revision: Revision? = nil) { self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    var text = RecognizeTextRequest(); text.regionOfInterest = regionOfInterest; var codes = DetectBarcodesRequest(); codes.regionOfInterest = regionOfInterest; if !barcodeDetectionOptions.symbologies.isEmpty { codes.symbologies = barcodeDetectionOptions.symbologies }
    let lines = try text._work(picture, time, from: nil), found = barcodeDetectionOptions.enabled ? try codes._work(picture, time, from: nil) : []
    return lines.isEmpty && found.isEmpty ? [] : [DocumentObservation(lines, found)._from(descriptor)]
  }
  func _made(_ result: Result) -> VisionResult { .recognizeDocuments(self, result) }
}
public struct CoreMLRequest: ImageProcessingRequest, _Bridge, Sendable {
  public typealias Result = [any VisionObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .coreMLRequest(revision) }
  public var description: String { "CoreMLRequest(\(revision))" }
  public var regionOfInterest = NormalizedRect.fullImage, cropAndScaleAction = ImageCropAndScaleAction.centerCrop
  public let modelContainer: CoreMLModelContainer; public var supportedIdentifiers: [String]? { modelContainer.model.model.modelDescription.classLabels?.map { "\($0)" } }
  public init(model: CoreMLModelContainer, _ revision: Revision? = nil) { modelContainer = model; self.revision = revision ?? .revision1 }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNCoreMLRequest(model: modelContainer.model); r.imageCropAndScaleOption = cropAndScaleAction.old; let all: [VNObservation] = try _run(r, regionOfInterest, picture, time)
    return all.compactMap { o -> (any VisionObservation)? in switch o {
      case let o as VNClassificationObservation: ClassificationObservation(o)._from(descriptor)
      case let o as VNRecognizedObjectObservation: RecognizedObjectObservation(o)._from(descriptor)
      case let o as VNPixelBufferObservation: PixelBufferObservation(o)?._from(descriptor)
      case let o as VNCoreMLFeatureValueObservation: CoreMLFeatureValueObservation(o)?._from(descriptor)
      default: nil } }
  }
  func _made(_ result: Result) -> VisionResult { .coreML(self, result) }
}
// Requests that remember the pictures before are objects.
public final class TrackObjectRequest: ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = DetectedObjectObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision2] }
  public var descriptor: RequestDescriptor { .trackObjectRequest(revision) }
  public var description: String { "TrackObjectRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let kept = Lock<any BoundingBoxProviding & VisionObservation>(DetectedObjectObservation(boundingBox: .fullImage)); private let sequence = _Sequence()
  public var inputObservation: any BoundingBoxProviding & VisionObservation { get { kept.value } set { kept.value = newValue } }
  public init(detectedObject: any BoundingBoxProviding & VisionObservation, _ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision2; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero; kept.value = detectedObject }
  public static func == (a: TrackObjectRequest, b: TrackObjectRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let o = VNDetectedObjectObservation(boundingBox: inputObservation.boundingBox.cgRect); o.uuid = inputObservation.uuid; let r = VNTrackObjectRequest(detectedObjectObservation: o)
    let all: [VNDetectedObjectObservation] = try _run(r, regionOfInterest, picture, time, sequence); return all.map { DetectedObjectObservation($0)._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .trackObject(self, result) }
}
public final class TrackRectangleRequest: ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = RectangleObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .trackRectangleRequest(revision) }
  public var description: String { "TrackRectangleRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let kept = Lock<any QuadrilateralProviding & VisionObservation>(RectangleObservation(VNRectangleObservation(_box: VNNormalizedIdentityRect))), level = Lock(TrackingLevel.accurate); private let sequence = _Sequence()
  public var inputObservation: any QuadrilateralProviding & VisionObservation { get { kept.value } set { kept.value = newValue } }
  public var trackingLevel: TrackingLevel { get { level.value } set { level.value = newValue } }
  public init(detectedRectangle: any QuadrilateralProviding & VisionObservation, _ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero; kept.value = detectedRectangle }
  public static func == (a: TrackRectangleRequest, b: TrackRectangleRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let i = inputObservation, o = VNRectangleObservation(_corners: [i.topLeft, i.topRight, i.bottomRight, i.bottomLeft].map(\.cgPoint)); o.uuid = i.uuid; let r = VNTrackRectangleRequest(rectangleObservation: o)
    let all: [VNRectangleObservation] = try _run(r, regionOfInterest, picture, time, sequence); return all.map { RectangleObservation($0)._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .trackRectangle(self, result) }
}
public final class TrackOpticalFlowRequest: TargetedRequest, ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = OpticalFlowObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .trackOpticalFlowRequest(revision) }
  public var description: String { "TrackOpticalFlowRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let old = VNTrackOpticalFlowRequest(frameAnalysisSpacing: .zero), accuracy = Lock(ComputationAccuracy.medium)
  public var computationAccuracy: ComputationAccuracy { get { accuracy.value } set { accuracy.value = newValue } }
  public var outputPixelFormatType: OSType { kCVPixelFormatType_TwoComponent32Float }; public var supportedOutputPixelFormatTypes: [OSType] { [kCVPixelFormatType_TwoComponent32Float] }
  public init(_ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero }
  public static func == (a: TrackOpticalFlowRequest, b: TrackOpticalFlowRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    if let still { return OpticalFlowObservation(VNPixelBufferObservation(_flowBuffer(still, picture)))?._from(descriptor) }; let r = old
    let all: [VNPixelBufferObservation] = try _run(r, regionOfInterest, picture, time, nil); return all.compactMap { OpticalFlowObservation($0)?._from(descriptor) }.first
  }
  func _made(_ result: Result) -> VisionResult { .trackOpticalFlow(self, result) }
}
public final class TrackTranslationalImageRegistrationRequest: TargetedRequest, ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = ImageTranslationAlignmentObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .trackTranslationalImageRegistrationRequest(revision) }
  public var description: String { "TrackTranslationalImageRegistrationRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let old = VNTrackTranslationalImageRegistrationRequest(frameAnalysisSpacing: .zero)
  public init(_ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero }
  public static func == (a: TrackTranslationalImageRegistrationRequest, b: TrackTranslationalImageRegistrationRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    if let still { return ImageTranslationAlignmentObservation(_translation(still, picture))._from(descriptor) }; let r = old
    let all: [VNImageTranslationAlignmentObservation] = try _run(r, regionOfInterest, picture, time, nil); guard let found = all.map { ImageTranslationAlignmentObservation($0)._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .trackTranslationalImageRegistration(self, result) }
}
public final class TrackHomographicImageRegistrationRequest: TargetedRequest, ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = ImageHomographicAlignmentObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .trackHomographicImageRegistrationRequest(revision) }
  public var description: String { "TrackHomographicImageRegistrationRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let old = VNTrackHomographicImageRegistrationRequest(frameAnalysisSpacing: .zero)
  public init(_ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero }
  public static func == (a: TrackHomographicImageRegistrationRequest, b: TrackHomographicImageRegistrationRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    if let still { return ImageHomographicAlignmentObservation(_homography(still, picture))._from(descriptor) }; let r = old
    let all: [VNImageHomographicAlignmentObservation] = try _run(r, regionOfInterest, picture, time, nil); guard let found = all.map { ImageHomographicAlignmentObservation($0)._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .trackHomographicImageRegistration(self, result) }
}
public final class DetectTrajectoriesRequest: ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = [TrajectoryObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectTrajectoriesRequest(revision) }
  public var description: String { "DetectTrajectoriesRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let old: VNDetectTrajectoriesRequest; public var minimumLatencyFrameCount: Int { trajectoryLength }; public var trajectoryLength: Int { old.trajectoryLength }
  public var objectMinimumNormalizedRadius: Float { get { old.objectMinimumNormalizedRadius } set { old.objectMinimumNormalizedRadius = newValue } }
  public var objectMaximumNormalizedRadius: Float { get { old.objectMaximumNormalizedRadius } set { old.objectMaximumNormalizedRadius = newValue } }
  public var targetFrameTime: CMTime { get { old.targetFrameTime } set { old.targetFrameTime = newValue } }
  public init(trajectoryLength: Int, _ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero; old = VNDetectTrajectoriesRequest(frameAnalysisSpacing: frameAnalysisSpacing ?? .zero, trajectoryLength: trajectoryLength) }
  public static func == (a: DetectTrajectoriesRequest, b: DetectTrajectoriesRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = old
    let all: [VNTrajectoryObservation] = try _run(r, regionOfInterest, picture, time, nil); return all.map { TrajectoryObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectTrajectories(self, result) }
}
public final class DetectHumanBodyPose3DRequest: ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = [HumanBodyPose3DObservation]
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .detectHumanBodyPose3DRequest(revision) }
  public var description: String { "DetectHumanBodyPose3DRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  public var supportedJointNames: [HumanBodyPose3DObservation.JointName] { HumanBodyPose3DObservation.JointName.allCases }; public var supportedJointsGroupNames: [HumanBodyPose3DObservation.JointsGroupName] { HumanBodyPose3DObservation.JointsGroupName.allCases }
  public init(_ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero }
  public static func == (a: DetectHumanBodyPose3DRequest, b: DetectHumanBodyPose3DRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNDetectHumanBodyPose3DRequest(frameAnalysisSpacing: .zero)
    let all: [VNHumanBodyPose3DObservation] = try _run(r, regionOfInterest, picture, time, nil); return all.map { HumanBodyPose3DObservation($0)._from(descriptor) }
  }
  func _made(_ result: Result) -> VisionResult { .detectHumanBodyPose3D(self, result) }
}
public final class GeneratePersonSegmentationRequest: ImageProcessingRequest, StatefulRequest, _Bridge, @unchecked Sendable {
  public typealias Result = PixelBufferObservation
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .generatePersonSegmentationRequest(revision) }
  public var description: String { "GeneratePersonSegmentationRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  public let frameAnalysisSpacing: CMTime
  private let level = Lock(QualityLevel.accurate), format = Lock(kCVPixelFormatType_OneComponent8)
  public var qualityLevel: QualityLevel { get { level.value } set { level.value = newValue } }; public var outputPixelFormatType: OSType { get { format.value } set { format.value = newValue } }
  public var supportedOutputPixelFormats: [OSType] { [kCVPixelFormatType_OneComponent8, kCVPixelFormatType_OneComponent16Half, kCVPixelFormatType_OneComponent32Float] }
  public init(_ revision: Revision? = nil, frameAnalysisSpacing: CMTime? = nil) { self.revision = revision ?? .revision1; self.frameAnalysisSpacing = frameAnalysisSpacing ?? .zero }
  public static func == (a: GeneratePersonSegmentationRequest, b: GeneratePersonSegmentationRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let r = VNGeneratePersonSegmentationRequest(frameAnalysisSpacing: .zero)
    let all: [VNPixelBufferObservation] = try _run(r, regionOfInterest, picture, time, nil); guard let found = all.compactMap { PixelBufferObservation($0)?._from(descriptor) }.first else { throw _error(.operationFailed, "Apple's trained model for this is not available on Linux") }; return found
  }
  func _made(_ result: Result) -> VisionResult { .generatePersonSegmentation(self, result) }
}
public final class GenerateIterativeSegmentationRequest: ImageProcessingRequest, DownloadableAssetsRequest, _Bridge, @unchecked Sendable {
  /// It works without one of Apple's models here, so there is nothing to wait for.
  public var assetStatus: DownloadableAssetsRequestStatus { get async { .ready } }
  public func downloadAssets() async throws {}
  public typealias Result = PixelBufferObservation?
  public let revision: Revision
  public static var supportedRevisions: [Revision] { [.revision1] }
  public var descriptor: RequestDescriptor { .generateIterativeSegmentationRequest(revision) }
  public var description: String { "GenerateIterativeSegmentationRequest(\(revision))" }
  private let region = Lock(NormalizedRect.fullImage)
  public var regionOfInterest: NormalizedRect { get { region.value } set { region.value = newValue } }
  private let level = Lock(QualityLevel.accurate), points = Lock<[(NormalizedPoint, Bool)]>([]); private let box: NormalizedRect?
  public var qualityLevel: QualityLevel { get { level.value } set { level.value = newValue } }
  public convenience init(seedBox: NormalizedRect, _ revision: Revision? = nil) { self.init(box: seedBox, revision) }
  public convenience init(seedPoint: NormalizedPoint, _ revision: Revision? = nil) { self.init(box: nil, revision); points.value = [(seedPoint, true)] }
  public convenience init(seedScribbleBuffer: CVReadOnlyPixelBuffer, _ revision: Revision? = nil) { self.init(box: nil, revision) }
  public func addIncludedPoint(_ point: NormalizedPoint) throws { points.value.append((point, true)) }
  public func addExcludedPoint(_ point: NormalizedPoint) throws { points.value.append((point, false)) }
  private init(box: NormalizedRect?, _ revision: Revision?) { self.revision = revision ?? .revision1; self.box = box }
  public static func == (a: GenerateIterativeSegmentationRequest, b: GenerateIterativeSegmentationRequest) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  /// The things in front of the background that the points or the box touch
  func _work(_ picture: _Picture, _ time: CMTime?, from still: _Picture?) throws -> Result {
    let c = picture.colors(regionOfInterest.cgRect, longest: 512), found = _subjects(c), all = VNInstanceMaskObservation(found.labels, c.width, c.height, count: found.count, regionOfInterest.cgRect); var chosen = IndexSet()
    if let box { for y in 1..<20 { for x in 1..<20 { let n = all.label(CGPoint(x: box.origin.x + box.width * CGFloat(x) / 20, y: box.origin.y + box.height * CGFloat(y) / 20)); if n > 0 { chosen.insert(n) } } } }
    for (p, wanted) in points.value { let n = all.label(p.cgPoint); if n > 0 { if wanted { chosen.insert(n) } else { chosen.remove(n) } } }
    return chosen.isEmpty ? nil : PixelBufferObservation(try all.generateMask(forInstances: chosen))._from(descriptor)
  }
  func _made(_ result: Result) -> VisionResult { .generateIterativeSegmentation(self, result) }
}
public struct BarcodeReaderTool: Sendable { public let name: String, description: String; public init(name: String? = nil, description: String? = nil) { self.name = name ?? "BarcodeReaderTool"; self.description = description ?? "Reads the barcodes in an image" } }
public struct OCRTool: Sendable { public let name: String, description: String; public init(name: String? = nil, description: String? = nil) { self.name = name ?? "OCRTool"; self.description = description ?? "Reads the text in an image" } }
