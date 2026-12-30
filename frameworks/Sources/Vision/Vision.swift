import CoreML
@_exported import CoreMedia
import CoreGraphics
import CoreImage
@_exported import Foundation
import ImageIO
@_exported import simd

// Vision: requests, what they find, and the handlers that run them on a picture. Pictures.swift finds outlines, rectangles, documents, lines of
// text, the horizon, what stands out, things in front of a plain background, and how pictures moved; Core Image reads QR codes; Core ML runs an
// app's own models. What Apple's own trained models recognize (faces, people, animals, words, kinds of things) isn't recognized: such a request
// ends without an error and without results, as if the picture had none, and a line on standard error says so once for each kind of request.

public let VNErrorDomain = "com.apple.Vision"
public enum VNErrorCode: Int, Error, Sendable { case ok = 0, requestCancelled, invalidFormat, operationFailed, outOfBoundsError, invalidOption, ioError, missingOption, notImplemented, internalError, outOfMemory, unknownError, invalidOperation, invalidImage, invalidArgument, invalidModel, unsupportedRevision, dataUnavailable, timeStampNotFound, unsupportedRequest, timeout }
public typealias VNConfidence = Float
public typealias VNRequestCompletionHandler = (VNRequest, (any Error)?) -> Void
public struct VNImageOption: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let properties = Self(rawValue: "VNImageOptionProperties"), cameraIntrinsics = Self(rawValue: "VNImageOptionCameraIntrinsics"), ciContext = Self(rawValue: "VNImageOptionCIContext") }
public let VNNormalizedIdentityRect = CGRect(x: 0, y: 0, width: 1, height: 1)
public func VNImageRectForNormalizedRect(_ rect: CGRect, _ width: Int, _ height: Int) -> CGRect { CGRect(x: rect.origin.x * CGFloat(width), y: rect.origin.y * CGFloat(height), width: rect.width * CGFloat(width), height: rect.height * CGFloat(height)) }
public func VNNormalizedRectForImageRect(_ rect: CGRect, _ width: Int, _ height: Int) -> CGRect { CGRect(x: rect.origin.x / CGFloat(width), y: rect.origin.y / CGFloat(height), width: rect.width / CGFloat(width), height: rect.height / CGFloat(height)) }
public func VNImagePointForNormalizedPoint(_ point: CGPoint, _ width: Int, _ height: Int) -> CGPoint { CGPoint(x: point.x * CGFloat(width), y: point.y * CGFloat(height)) }

public func VNNormalizedPointForImagePoint(_ point: CGPoint, _ width: Int, _ height: Int) -> CGPoint { CGPoint(x: point.x / CGFloat(width), y: point.y / CGFloat(height)) }
public func VNImagePointForNormalizedPointUsingRegionOfInterest(_ point: CGPoint, _ width: Int, _ height: Int, _ region: CGRect) -> CGPoint {
  VNImagePointForNormalizedPoint(CGPoint(x: region.minX + point.x * region.width, y: region.minY + point.y * region.height), width, height)
}
public func VNNormalizedPointForImagePointUsingRegionOfInterest(_ point: CGPoint, _ width: Int, _ height: Int, _ region: CGRect) -> CGPoint {
  let p = VNNormalizedPointForImagePoint(point, width, height); return CGPoint(x: (p.x - region.minX) / region.width, y: (p.y - region.minY) / region.height)
}
public func VNImageRectForNormalizedRectUsingRegionOfInterest(_ rect: CGRect, _ width: Int, _ height: Int, _ region: CGRect) -> CGRect { VNImageRectForNormalizedRect(_whole(rect, region), width, height) }
public func VNNormalizedRectForImageRectUsingRegionOfInterest(_ rect: CGRect, _ width: Int, _ height: Int, _ region: CGRect) -> CGRect {
  let r = VNNormalizedRectForImageRect(rect, width, height); return CGRect(x: (r.minX - region.minX) / region.width, y: (r.minY - region.minY) / region.height, width: r.width / region.width, height: r.height / region.height)
}
public func VNNormalizedRectIsIdentityRect(_ rect: CGRect) -> Bool { rect == VNNormalizedIdentityRect }
public func VNNormalizedFaceBoundingBoxPointForLandmarkPoint(_ point: SIMD2<Float>, _ box: CGRect, _ width: Int, _ height: Int) -> CGPoint {
  CGPoint(x: box.minX + CGFloat(point.x) * box.width, y: box.minY + CGFloat(point.y) * box.height)
}
public func VNImagePointForFaceLandmarkPoint(_ point: SIMD2<Float>, _ box: CGRect, _ width: Int, _ height: Int) -> CGPoint {
  VNImagePointForNormalizedPoint(VNNormalizedFaceBoundingBoxPointForLandmarkPoint(point, box, width, height), width, height)
}
public func VNElementTypeSize(_ type: VNElementType) -> Int { switch type { case .float: 4; case .double: 8; default: 0 } }
public let VNVisionVersionNumber = 9.0
public typealias VNAspectRatio = Float
public typealias VNDegrees = Float
public typealias VNRequestProgressHandler = (VNRequest, Double, (any Error)?) -> Void
/// A place in a region of the picture as a place in the whole picture
func _whole(_ r: CGRect, _ region: CGRect) -> CGRect { CGRect(x: region.minX + r.minX * region.width, y: region.minY + r.minY * region.height, width: r.width * region.width, height: r.height * region.height) }
/// A place that Pictures.swift found (y downwards) as Vision gives it (y upwards)
func _up(_ p: _Spot, _ region: CGRect) -> CGPoint { CGPoint(x: region.minX + CGFloat(p.x) * region.width, y: region.minY + CGFloat(1 - p.y) * region.height) }
func _error(_ code: VNErrorCode, _ text: String) -> NSError { NSError(domain: VNErrorDomain, code: code.rawValue, userInfo: [NSLocalizedDescriptionKey: text]) }

// MARK: Observations
public protocol VNRequestRevisionProviding { var requestRevision: Int { get } }
open class VNObservation: NSObject, NSCopying, VNRequestRevisionProviding, @unchecked Sendable {
  public internal(set) var uuid = UUID()
  var sure: VNConfidence = 1, madeBy = 0, during = CMTimeRange(start: .zero, duration: .zero)
  open var confidence: VNConfidence { sure }
  open var timeRange: CMTimeRange { during }
  open var requestRevision: Int { madeBy }
  init(_confidence: VNConfidence) { sure = _confidence; super.init() }
  @available(*, unavailable) public override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { self }  // nothing about it changes
}
open class VNDetectedObjectObservation: VNObservation, @unchecked Sendable {
  open private(set) var boundingBox: CGRect
  /// Which pixels belong to the object, where a request finds that out
  open var globalSegmentationMask: VNPixelBufferObservation? { mask }
  var mask: VNPixelBufferObservation?
  init(_box: CGRect, _ confidence: VNConfidence = 1) { boundingBox = _box; super.init(_confidence: confidence) }
  public convenience init(boundingBox: CGRect) { self.init(_box: boundingBox) }
  public convenience init(requestRevision: Int, boundingBox: CGRect) { self.init(_box: boundingBox); madeBy = requestRevision }
}
open class VNRectangleObservation: VNDetectedObjectObservation, @unchecked Sendable {
  private var corners: [CGPoint]?  // upper left, upper right, lower right, lower left
  open var topLeft: CGPoint { corners?[0] ?? CGPoint(x: boundingBox.minX, y: boundingBox.maxY) }
  open var topRight: CGPoint { corners?[1] ?? CGPoint(x: boundingBox.maxX, y: boundingBox.maxY) }
  open var bottomRight: CGPoint { corners?[2] ?? CGPoint(x: boundingBox.maxX, y: boundingBox.minY) }
  open var bottomLeft: CGPoint { corners?[3] ?? CGPoint(x: boundingBox.minX, y: boundingBox.minY) }
  override init(_box: CGRect, _ confidence: VNConfidence = 1) { super.init(_box: _box, confidence) }
  init(_corners c: [CGPoint], _ confidence: VNConfidence = 1) {
    let x = c.map(\.x), y = c.map(\.y); corners = c
    super.init(_box: CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!), confidence)
  }
  public convenience init(requestRevision: Int, topLeft: CGPoint, topRight: CGPoint, bottomRight: CGPoint, bottomLeft: CGPoint) { self.init(_corners: [topLeft, topRight, bottomRight, bottomLeft]); madeBy = requestRevision }
  public convenience init(requestRevision: Int, topLeft: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint, topRight: CGPoint) { self.init(_corners: [topLeft, topRight, bottomRight, bottomLeft]); madeBy = requestRevision }
}
open class VNFaceObservation: VNDetectedObjectObservation, @unchecked Sendable {
  private var turned: (roll: NSNumber?, yaw: NSNumber?, pitch: NSNumber?) = (nil, nil, nil)
  open var roll: NSNumber? { turned.roll }; open var yaw: NSNumber? { turned.yaw }; open var pitch: NSNumber? { turned.pitch }
  open var faceCaptureQuality: Float? { nil }; open var landmarks: VNFaceLandmarks2D? { nil }
  public convenience init(requestRevision: Int, boundingBox: CGRect, roll: NSNumber?, yaw: NSNumber?, pitch: NSNumber?) { self.init(_box: boundingBox); madeBy = requestRevision; turned = (roll, yaw, pitch) }
  public convenience init(requestRevision: Int, boundingBox: CGRect, roll: NSNumber?, yaw: NSNumber?) { self.init(requestRevision: requestRevision, boundingBox: boundingBox, roll: roll, yaw: yaw, pitch: nil) }
}
open class VNFaceLandmarks: NSObject, VNRequestRevisionProviding, @unchecked Sendable { open var confidence: VNConfidence { 0 }; open var requestRevision: Int { 3 }; override init() { super.init() } }
open class VNFaceLandmarks2D: VNFaceLandmarks, @unchecked Sendable {
  open var allPoints: VNFaceLandmarkRegion2D? { nil }; open var faceContour: VNFaceLandmarkRegion2D? { nil }; open var medianLine: VNFaceLandmarkRegion2D? { nil }
  open var leftEye: VNFaceLandmarkRegion2D? { nil }; open var rightEye: VNFaceLandmarkRegion2D? { nil }; open var leftEyebrow: VNFaceLandmarkRegion2D? { nil }; open var rightEyebrow: VNFaceLandmarkRegion2D? { nil }
  open var nose: VNFaceLandmarkRegion2D? { nil }; open var noseCrest: VNFaceLandmarkRegion2D? { nil }; open var outerLips: VNFaceLandmarkRegion2D? { nil }; open var innerLips: VNFaceLandmarkRegion2D? { nil }
  open var leftPupil: VNFaceLandmarkRegion2D? { nil }; open var rightPupil: VNFaceLandmarkRegion2D? { nil }
}
open class VNFaceLandmarkRegion: NSObject, VNRequestRevisionProviding, @unchecked Sendable { open var pointCount: Int { 0 }; open var requestRevision: Int { 3 }; override init() { super.init() } }
open class VNFaceLandmarkRegion2D: VNFaceLandmarkRegion, @unchecked Sendable {
  open var normalizedPoints: [CGPoint] { [] }; open var precisionEstimatesPerPoint: [NSNumber]? { nil }; open var pointsClassification: VNPointsClassification { .disconnected }
  open func pointsInImage(imageSize: CGSize) -> [CGPoint] { [] }
}
open class VNTextObservation: VNRectangleObservation, @unchecked Sendable { var characters: [VNRectangleObservation]?; open var characterBoxes: [VNRectangleObservation]? { characters } }
open class VNRecognizedText: NSObject, NSCopying, VNRequestRevisionProviding, @unchecked Sendable {
  open var string: String { "" }; open var confidence: VNConfidence { 0 }; open var requestRevision: Int { 3 }
  open func boundingBox(for range: Range<String.Index>) throws -> VNRectangleObservation? { nil }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class VNRecognizedTextObservation: VNRectangleObservation, @unchecked Sendable { open func topCandidates(_ maxCandidateCount: Int) -> [VNRecognizedText] { [] } }
open class VNClassificationObservation: VNObservation, @unchecked Sendable {
  private let name: String
  init(_ name: String, _ confidence: Float) { self.name = name; super.init(_confidence: confidence) }
  open var identifier: String { name }
  open var hasPrecisionRecallCurve: Bool { false }
  open func hasMinimumPrecision(_ minimumPrecision: Float, forRecall recall: Float) -> Bool { false }
  open func hasMinimumRecall(_ minimumRecall: Float, forPrecision precision: Float) -> Bool { false }
}
open class VNRecognizedObjectObservation: VNDetectedObjectObservation, @unchecked Sendable { var kinds: [VNClassificationObservation] = []; open var labels: [VNClassificationObservation] { kinds } }
open class VNHumanObservation: VNDetectedObjectObservation, @unchecked Sendable { open var upperBodyOnly: Bool { true } }
open class VNHorizonObservation: VNObservation, @unchecked Sendable {
  private let turn: Double, size: CGSize
  init(_ angle: Double, _ size: CGSize, _ confidence: Float) { turn = angle; self.size = size; super.init(_confidence: confidence) }
  open var angle: CGFloat { CGFloat(turn) }
  var _size: [Int] { [Int(size.width), Int(size.height)] }
  open var transform: CGAffineTransform { transform(forImageWidth: Int(size.width), height: Int(size.height)) }
  /// Turns the picture around its middle, so that the horizon is level
  open func transform(forImageWidth width: Int, height: Int) -> CGAffineTransform {
    let x = CGFloat(width) / 2, y = CGFloat(height) / 2; return CGAffineTransform(translationX: -x, y: -y).concatenating(CGAffineTransform(rotationAngle: -CGFloat(turn))).concatenating(CGAffineTransform(translationX: x, y: y))
  }
}
open class VNPixelBufferObservation: VNObservation, @unchecked Sendable {
  open var pixelBuffer: CVPixelBuffer { buffer }; open var featureName: String? { feature }
  private let buffer: CVPixelBuffer, feature: String?
  init(_ buffer: CVPixelBuffer, _ feature: String? = nil) { self.buffer = buffer; self.feature = feature; super.init(_confidence: 1) }
}
open class VNSaliencyImageObservation: VNPixelBufferObservation, @unchecked Sendable { var objects: [VNRectangleObservation] = []; open var salientObjects: [VNRectangleObservation]? { objects } }
open class VNCoreMLFeatureValueObservation: VNObservation, @unchecked Sendable {
  private let name: String, value: MLFeatureValue
  init(_ name: String, _ value: MLFeatureValue) { self.name = name; self.value = value; super.init(_confidence: 1) }
  open var featureName: String { name }; open var featureValue: MLFeatureValue { value }
}
open class VNFeaturePrintObservation: VNObservation, @unchecked Sendable {
  let numbers: [Float]
  init(_ numbers: [Float]) { self.numbers = numbers; super.init(_confidence: 1) }
  open var elementType: VNElementType { .float }; open var elementCount: Int { numbers.count }; open var data: Data { numbers.withUnsafeBytes { Data($0) } }
  open func computeDistance(_ distance: UnsafeMutablePointer<Float>, to other: VNFeaturePrintObservation) throws {
    guard other.numbers.count == numbers.count else { throw _error(.invalidArgument, "The feature prints are of different kinds") }
    distance.pointee = zip(numbers, other.numbers).reduce(Float(0)) { $0 + ($1.0 - $1.1) * ($1.0 - $1.1) }.squareRoot()
  }
}
open class VNImageAlignmentObservation: VNObservation, @unchecked Sendable {}
open class VNImageTranslationAlignmentObservation: VNImageAlignmentObservation, @unchecked Sendable {
  /// Moves the second picture over the first, in pixels
  open var alignmentTransform: CGAffineTransform { get { move } set { move = newValue } }
  private var move: CGAffineTransform
  init(_ move: CGAffineTransform, _ confidence: Float) { self.move = move; super.init(_confidence: confidence) }
}
open class VNImageHomographicAlignmentObservation: VNImageAlignmentObservation, @unchecked Sendable {
  open var warpTransform: matrix_float3x3 { get { warp } set { warp = newValue } }
  private var warp: matrix_float3x3
  init(_ warp: matrix_float3x3, _ confidence: Float) { self.warp = warp; super.init(_confidence: confidence) }
}
open class VNInstanceMaskObservation: VNObservation, @unchecked Sendable {
  private let labels: [UInt8], width: Int, height: Int, count: Int, region: CGRect
  init(_ labels: [UInt8], _ width: Int, _ height: Int, count: Int, _ region: CGRect) { self.labels = labels; self.width = width; self.height = height; self.count = count; self.region = region; super.init(_confidence: 1) }
  /// 0 for the background, and the number of the thing that each pixel belongs to
  open private(set) lazy var instanceMask: CVPixelBuffer = _buffer(width, height, kCVPixelFormatType_OneComponent8) { row, y in for x in 0..<width { row.storeBytes(of: labels[y * width + x], toByteOffset: x, as: UInt8.self) } }
  open var allInstances: IndexSet { count > 0 ? IndexSet(1...count) : [] }
  func label(_ p: CGPoint) -> Int {
    let x = Int((p.x - region.minX) / region.width * CGFloat(width)), y = Int((1 - (p.y - region.minY) / region.height) * CGFloat(height)); return x >= 0 && y >= 0 && x < width && y < height ? Int(labels[y * width + x]) : 0
  }
  private func mask(_ instances: IndexSet) throws -> _Plane {
    guard instances.allSatisfy({ allInstances.contains($0) || $0 == 0 }) else { throw _error(.invalidArgument, "There is no such instance") }
    return _Plane(width, height, labels.map { instances.contains(Int($0)) ? 1 : 0 })
  }
  open func generateMask(forInstances instances: IndexSet) throws -> CVPixelBuffer { _floats(try mask(instances)) }
  private func scaled(_ instances: IndexSet, _ handler: VNImageRequestHandler) throws -> _Plane {
    guard let picture = handler.picture else { throw _error(.invalidImage, "The picture can't be read") }
    let m = try mask(instances), size = picture.size(region), x0 = Int(CGFloat(picture.width) * region.minX), y0 = Int(CGFloat(picture.height) * (1 - region.maxY)); var out = _Plane(picture.width, picture.height)
    let sx = Float(width) / Float(size.width), sy = Float(height) / Float(size.height)
    for y in 0..<min(Int(size.height.rounded()), picture.height - y0) { for x in 0..<min(Int(size.width.rounded()), picture.width - x0) { out[x0 + x, y0 + y] = max(0, min(1, m.at((Float(x) + 0.5) * sx - 0.5, (Float(y) + 0.5) * sy - 0.5) * 2 - 0.5)) } }
    return out
  }
  open func generateScaledMaskForImage(forInstances instances: IndexSet, from handler: VNImageRequestHandler) throws -> CVPixelBuffer { _floats(try scaled(instances, handler)) }
  open func generateMaskedImage(ofInstances instances: IndexSet, from handler: VNImageRequestHandler, croppedToInstancesExtent crop: Bool) throws -> CVPixelBuffer {
    let m = try scaled(instances, handler), c = handler.picture!.colors(longest: .max); var x0 = 0, y0 = 0, x1 = m.width - 1, y1 = m.height - 1
    if crop {
      (x0, y0, x1, y1) = (m.width, m.height, -1, -1); for i in m.v.indices where m.v[i] > 0 { let x = i % m.width, y = i / m.width; x0 = min(x0, x); x1 = max(x1, x); y0 = min(y0, y); y1 = max(y1, y) }
      if x1 < 0 { (x0, y0, x1, y1) = (0, 0, 0, 0) }
    }
    return _buffer(x1 - x0 + 1, y1 - y0 + 1, kCVPixelFormatType_32BGRA) { row, y in
      for x in 0...(x1 - x0) { let i = (y + y0) * m.width + x + x0, a = m.v[i], p = c[i] * a * 255; row.storeBytes(of: SIMD4<UInt8>(UInt8(p.z), UInt8(p.y), UInt8(p.x), UInt8(a * 255)), toByteOffset: x * 4, as: SIMD4<UInt8>.self) }
    }
  }
}
func _buffer(_ width: Int, _ height: Int, _ format: OSType, _ row: (UnsafeMutableRawPointer, Int) -> Void) -> CVPixelBuffer {
  var b: CVPixelBuffer?; CVPixelBufferCreate(nil, width, height, format, nil, &b); let made = b!
  CVPixelBufferLockBaseAddress(made, []); let start = CVPixelBufferGetBaseAddress(made)!, step = CVPixelBufferGetBytesPerRow(made); for y in 0..<height { row(start + y * step, y) }; CVPixelBufferUnlockBaseAddress(made, []); return made
}
func _floats(_ p: _Plane) -> CVPixelBuffer { _buffer(p.width, p.height, kCVPixelFormatType_OneComponent32Float) { row, y in for x in 0..<p.width { row.storeBytes(of: p.v[y * p.width + x], toByteOffset: x * 4, as: Float.self) } } }

// MARK: Points, circles and outlines
open class VNPoint: NSObject, NSCopying, @unchecked Sendable {
  open class var zero: VNPoint { VNPoint(x: 0, y: 0) }
  public let location: CGPoint
  open var x: Double { Double(location.x) }; open var y: Double { Double(location.y) }
  public init(location: CGPoint) { self.location = location }
  public convenience init(x: Double, y: Double) { self.init(location: CGPoint(x: x, y: y)) }
  open class func apply(_ vector: VNVector, to point: VNPoint) -> VNPoint { VNPoint(x: point.x + vector.x, y: point.y + vector.y) }
  open func distance(_ point: VNPoint) -> Double { hypot(x - point.x, y - point.y) }
  open class func distance(_ a: VNPoint, _ b: VNPoint) -> Double { a.distance(b) }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? VNPoint)?.location == location }
  open override var hash: Int { var h = Hasher(); h.combine(x); h.combine(y); return h.finalize() }
  open override var description: String { "[\(x); \(y)]" }
}
open class VNDetectedPoint: VNPoint, @unchecked Sendable { let sure: VNConfidence; open var confidence: VNConfidence { sure }; init(_ p: CGPoint, _ c: VNConfidence) { sure = c; super.init(location: p) } }
open class VNRecognizedPoint: VNDetectedPoint, @unchecked Sendable { private let key: VNRecognizedPointKey; open var identifier: VNRecognizedPointKey { key }; init(_ key: VNRecognizedPointKey, _ p: CGPoint, _ c: VNConfidence) { self.key = key; super.init(p, c) } }
open class VNPoint3D: NSObject, NSCopying, @unchecked Sendable { public let position: simd_float4x4; public init(position: simd_float4x4) { self.position = position }; open func copy(with zone: NSZone? = nil) -> Any { self } }
open class VNRecognizedPoint3D: VNPoint3D, @unchecked Sendable { private let key: VNRecognizedPointKey; open var identifier: VNRecognizedPointKey { key }; init(_ key: VNRecognizedPointKey, _ p: simd_float4x4) { self.key = key; super.init(position: p) } }
open class VNHumanBodyRecognizedPoint3D: VNRecognizedPoint3D, @unchecked Sendable {
  open var localPosition: simd_float4x4 { position }; open var parentJoint: VNHumanBodyPose3DObservation.JointName { .root }
}
open class VNVector: NSObject, NSCopying, @unchecked Sendable {
  public let x: Double, y: Double
  open class var zero: VNVector { VNVector(xComponent: 0, yComponent: 0) }
  public init(xComponent x: Double, yComponent y: Double) { self.x = x; self.y = y }
  public convenience init(r: Double, theta: Double) { self.init(xComponent: r * cos(theta), yComponent: r * sin(theta)) }
  public convenience init(vectorHead head: VNPoint, tail: VNPoint) { self.init(xComponent: head.x - tail.x, yComponent: head.y - tail.y) }
  public convenience init(byAdding a: VNVector, to b: VNVector) { self.init(xComponent: a.x + b.x, yComponent: a.y + b.y) }
  public convenience init(bySubtracting a: VNVector, from b: VNVector) { self.init(xComponent: b.x - a.x, yComponent: b.y - a.y) }
  public convenience init(byMultiplying a: VNVector, byScalar k: Double) { self.init(xComponent: a.x * k, yComponent: a.y * k) }
  open var r: Double { length }; open var theta: Double { atan2(y, x) }; open var length: Double { hypot(x, y) }; open var squaredLength: Double { x * x + y * y }
  open class func unitVector(for v: VNVector) -> VNVector { v.length > 0 ? VNVector(byMultiplying: v, byScalar: 1 / v.length) : v }
  open class func dotProduct(of a: VNVector, vector b: VNVector) -> Double { a.x * b.x + a.y * b.y }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? VNVector).map { $0.x == x && $0.y == y } ?? false }
  open override var hash: Int { var h = Hasher(); h.combine(x); h.combine(y); return h.finalize() }
}
open class VNCircle: NSObject, NSCopying, @unchecked Sendable {
  open class var zero: VNCircle { VNCircle(center: .zero, radius: 0) }
  public let center: VNPoint, radius: Double
  open var diameter: Double { radius * 2 }
  public init(center: VNPoint, radius: Double) { self.center = center; self.radius = radius }
  public convenience init(center: VNPoint, diameter: Double) { self.init(center: center, radius: diameter / 2) }
  open func contains(_ point: VNPoint) -> Bool { center.distance(point) <= radius }
  open func contains(_ point: VNPoint, inCircumferentialRingOfWidth width: Double) -> Bool { abs(center.distance(point) - radius) <= width / 2 }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class VNContour: NSObject, NSCopying, VNRequestRevisionProviding, @unchecked Sendable {
  public let normalizedPoints: [SIMD2<Float>], aspectRatio: Float
  public internal(set) var indexPath = IndexPath(), childContours: [VNContour] = []
  init(_ points: [SIMD2<Float>], _ aspect: Float) { normalizedPoints = points; aspectRatio = aspect }
  open var pointCount: Int { normalizedPoints.count }; open var childContourCount: Int { childContours.count }; open var requestRevision: Int { 1 }
  open func childContour(at index: Int) throws -> VNContour { guard childContours.indices.contains(index) else { throw _error(.outOfBoundsError, "There is no contour \(index)") }; return childContours[index] }
  open var normalizedPath: CGPath {
    let path = CGMutablePath(); if let first = normalizedPoints.first { path.move(to: CGPoint(x: CGFloat(first.x), y: CGFloat(first.y))); for p in normalizedPoints.dropFirst() { path.addLine(to: CGPoint(x: CGFloat(p.x), y: CGFloat(p.y))) }; path.closeSubpath() }
    return path
  }
  open func polygonApproximation(epsilon: Float) throws -> VNContour {
    guard epsilon >= 0 else { throw _error(.invalidArgument, "epsilon must not be negative") }
    let out = VNContour(_simplified(normalizedPoints, epsilon), aspectRatio); out.indexPath = indexPath; return out
  }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class VNContoursObservation: VNObservation, @unchecked Sendable {
  public let topLevelContours: [VNContour]
  private let all: [VNContour]
  init(_ top: [VNContour], _ all: [VNContour]) { topLevelContours = top; self.all = all; super.init(_confidence: 1) }
  open var contourCount: Int { all.count }; open var topLevelContourCount: Int { topLevelContours.count }
  open func contour(at index: Int) throws -> VNContour { guard all.indices.contains(index) else { throw _error(.outOfBoundsError, "There is no contour \(index)") }; return all[index] }
  open func contour(at path: IndexPath) throws -> VNContour {
    guard let first = path.first, topLevelContours.indices.contains(first) else { throw _error(.outOfBoundsError, "There is no contour \(path)") }
    return try path.dropFirst().reduce(topLevelContours[first]) { try $0.childContour(at: $1) }
  }
  open var normalizedPath: CGPath { let path = CGMutablePath(); for c in all { path.addPath(c.normalizedPath) }; return path }
}
open class VNGeometryUtils: NSObject, @unchecked Sendable {
  private static func circle(_ p: [SIMD2<Float>]) throws -> VNCircle { guard !p.isEmpty else { throw _error(.invalidArgument, "There are no points") }; let c = _circle(p); return VNCircle(center: VNPoint(x: Double(c.center.x), y: Double(c.center.y)), radius: Double(c.radius)) }
  open class func boundingCircle(for contour: VNContour) throws -> VNCircle { try circle(contour.normalizedPoints) }
  open class func boundingCircle(for points: [VNPoint]) throws -> VNCircle { try circle(points.map { SIMD2(Float($0.x), Float($0.y)) }) }
  open class func boundingCircle(forSIMDPoints points: UnsafePointer<simd_float2>, pointCount: Int) throws -> VNCircle { try circle((0..<pointCount).map { points[$0] }) }
  open class func calculateArea(_ area: UnsafeMutablePointer<Double>, for contour: VNContour, orientedArea: Bool) throws { let a = -Double(_area(contour.normalizedPoints)); area.pointee = orientedArea ? a : abs(a) }
  open class func calculatePerimeter(_ perimeter: UnsafeMutablePointer<Double>, for contour: VNContour) throws {
    let p = contour.normalizedPoints; perimeter.pointee = p.indices.reduce(0) { $0 + Double(_length(p[$1] - p[($1 + 1) % p.count])) }
  }
}
open class VNTrajectoryObservation: VNObservation, @unchecked Sendable {
  public let detectedPoints: [VNPoint], projectedPoints: [VNPoint], equationCoefficients: simd_float3, movingAverageRadius: CGFloat
  init(_ seen: [VNPoint], _ projected: [VNPoint], _ e: simd_float3, _ radius: CGFloat, _ confidence: Float) { detectedPoints = seen; projectedPoints = projected; equationCoefficients = e; movingAverageRadius = radius; super.init(_confidence: confidence) }
}
// What needs a trained model: the types are there, and no request makes one.
open class VNRecognizedPointsObservation: VNObservation, @unchecked Sendable {
  open var availableKeys: [VNRecognizedPointKey] { [] }; open var availableGroupKeys: [VNRecognizedPointGroupKey] { [] }
  open func recognizedPoint(forKey key: VNRecognizedPointKey) throws -> VNRecognizedPoint { throw _error(.invalidArgument, "There is no such point") }
  open func recognizedPoints(forGroupKey key: VNRecognizedPointGroupKey) throws -> [VNRecognizedPointKey: VNRecognizedPoint] { [:] }
  open func keypointsMultiArray() throws -> MLMultiArray { throw _error(.operationFailed, "There are no points") }
}
open class VNRecognizedPoints3DObservation: VNObservation, @unchecked Sendable {
  open var availableKeys: [VNRecognizedPointKey] { [] }; open var availableGroupKeys: [VNRecognizedPointGroupKey] { [] }
  open func recognizedPoint(forKey key: VNRecognizedPointKey) throws -> VNRecognizedPoint3D { throw _error(.invalidArgument, "There is no such point") }
  open func recognizedPoints(forGroupKey key: VNRecognizedPointGroupKey) throws -> [VNRecognizedPointKey: VNRecognizedPoint3D] { [:] }
}
open class VNHumanBodyPoseObservation: VNRecognizedPointsObservation, @unchecked Sendable {
  open var availableJointNames: [JointName] { [] }; open var availableJointsGroupNames: [JointsGroupName] { [] }
  open func recognizedPoint(_ name: JointName) throws -> VNRecognizedPoint { try recognizedPoint(forKey: name.rawValue) }
  open func recognizedPoints(_ group: JointsGroupName) throws -> [JointName: VNRecognizedPoint] { [:] }
}
open class VNHumanHandPoseObservation: VNRecognizedPointsObservation, @unchecked Sendable {
  open var chirality: VNChirality { .unknown }; open var availableJointNames: [JointName] { [] }; open var availableJointsGroupNames: [JointsGroupName] { [] }
  open func recognizedPoint(_ name: JointName) throws -> VNRecognizedPoint { try recognizedPoint(forKey: name.rawValue) }
  open func recognizedPoints(_ group: JointsGroupName) throws -> [JointName: VNRecognizedPoint] { [:] }
}
open class VNAnimalBodyPoseObservation: VNRecognizedPointsObservation, @unchecked Sendable {
  open var availableJointNames: [JointName] { [] }; open var availableJointGroupNames: [JointsGroupName] { [] }
  open func recognizedPoint(_ name: JointName) throws -> VNRecognizedPoint { try recognizedPoint(forKey: name.rawValue) }
  open func recognizedPoints(_ group: JointsGroupName) throws -> [JointName: VNRecognizedPoint] { [:] }
}
open class VNHumanBodyPose3DObservation: VNRecognizedPoints3DObservation, @unchecked Sendable {
  open var heightEstimation: HeightEstimation { .reference }; open var bodyHeight: Float { 1.8 }; open var cameraOriginMatrix: simd_float4x4 { matrix_identity_float4x4 }
  open var availableJointNames: [JointName] { [] }; open var availableJointsGroupNames: [JointsGroupName] { [] }
  open func recognizedPoint(_ name: JointName) throws -> VNHumanBodyRecognizedPoint3D { throw _error(.invalidArgument, "There is no such point") }
  open func recognizedPoints(_ group: JointsGroupName) throws -> [JointName: VNHumanBodyRecognizedPoint3D] { [:] }
  open func pointInImage(_ name: JointName) throws -> VNPoint { throw _error(.invalidArgument, "There is no such point") }
  open func parentJointName(_ name: JointName) -> JointName? { nil }
  open func cameraRelativePosition(_ name: JointName) throws -> simd_float4x4 { throw _error(.invalidArgument, "There is no such point") }
}
open class VNImageAestheticsScoresObservation: VNObservation, @unchecked Sendable { open var overallScore: Float { 0 }; open var isUtility: Bool { false } }

// MARK: Barcodes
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
  init(_ code: _QRCode, in extent: CGRect) {
    self.code = code; self.extent = extent
    super.init(_box: CGRect(x: (code.bounds.minX - extent.minX) / extent.width, y: (code.bounds.minY - extent.minY) / extent.height, width: code.bounds.width / extent.width, height: code.bounds.height / extent.height))
  }
  private func part(_ p: CGPoint) -> CGPoint { CGPoint(x: (p.x - extent.minX) / extent.width, y: (p.y - extent.minY) / extent.height) }
  open override var confidence: VNConfidence { 1 }
  open override var topLeft: CGPoint { part(code.topLeft) }
  open override var topRight: CGPoint { part(code.topRight) }
  open override var bottomLeft: CGPoint { part(code.bottomLeft) }
  open override var bottomRight: CGPoint { part(code.bottomRight) }
  open var symbology: VNBarcodeSymbology { .qr }
  open var payloadStringValue: String? { code.text }
  open var payloadData: Data? { Data(code.bytes) }
}


// MARK: Requests
open class VNRequest: NSObject, NSCopying, @unchecked Sendable {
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
  open func copy(with zone: NSZone? = nil) -> Any { self }
  private var devices: [VNComputeStage: MLComputeDevice] = [:]
  open func setComputeDevice(_ device: MLComputeDevice?, for stage: VNComputeStage) { devices[stage] = device }
  open func computeDevice(for stage: VNComputeStage) -> MLComputeDevice? { devices[stage] }
  open func supportedComputeStageDevices() throws -> [VNComputeStage: [MLComputeDevice]] { [.main: []] }
  /// What it finds. nil if nothing here can tell, because Apple uses a trained model for it.
  func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? { nil }
}
/// When a picture was taken, and what a sequence of pictures remembers
struct _Moment { var time: CMTime?; let sequence: _Sequence? }
final class _Sequence: @unchecked Sendable { var last: _Picture?, followed: [UUID: _Follower] = [:] }
/// Each kind of request has results of its own type. In a protocol's extension this one is there for the rest, and overrides nothing.
public protocol _Request: VNRequest {}
extension VNRequest: _Request {}
extension _Request { public var results: [VNObservation]? { found } }
open class VNImageBasedRequest: VNRequest, @unchecked Sendable { open var regionOfInterest = VNNormalizedIdentityRect }
/// Looks at more than one picture, one after the other
open class VNStatefulRequest: VNImageBasedRequest, @unchecked Sendable {
  public let frameAnalysisSpacing: CMTime
  open var minimumLatencyFrameCount: Int { 1 }
  var state = _Sequence()
  public init(frameAnalysisSpacing: CMTime, completionHandler: VNRequestCompletionHandler? = nil) { self.frameAnalysisSpacing = frameAnalysisSpacing; super.init(completionHandler: completionHandler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { frameAnalysisSpacing = .zero; super.init(completionHandler: completionHandler) }
}
public protocol VNFaceObservationAccepting { var inputFaceObservations: [VNFaceObservation]? { get set } }
public protocol VNRequestProgressProviding { var progressHandler: VNRequestProgressHandler { get set }; var indeterminate: Bool { get } }

public enum VNRequestTextRecognitionLevel: Int, Sendable { case accurate, fast }
open class VNRecognizeTextRequest: VNImageBasedRequest, VNRequestProgressProviding, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2, 3] }
  open var recognitionLanguages = ["en-US"], customWords: [String] = [], recognitionLevel = VNRequestTextRecognitionLevel.accurate, usesLanguageCorrection = true, automaticallyDetectsLanguage = false, minimumTextHeight: Float = 0
  open var progressHandler: VNRequestProgressHandler = { _, _, _ in }; open var indeterminate: Bool { true }
  open func supportedRecognitionLanguages() throws -> [String] { ["en-US"] }
  open class func supportedRecognitionLanguages(for level: VNRequestTextRecognitionLevel, revision: Int) throws -> [String] { ["en-US"] }
}
extension VNRecognizeTextRequest { public var results: [VNRecognizedTextObservation]? { found as? [VNRecognizedTextObservation] } }
open class VNDetectTextRectanglesRequest: VNImageBasedRequest, @unchecked Sendable {
  open var reportCharacterBoxes = false
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    let p = picture.gray(region, longest: 1280), w = CGFloat(p.width), h = CGFloat(p.height)
    func box(_ b: _Piece) -> CGRect { _whole(CGRect(x: CGFloat(b.x0) / w, y: 1 - CGFloat(b.y1 + 1) / h, width: CGFloat(b.width) / w, height: CGFloat(b.height) / h), region) }
    return _textLines(p).map { l in let o = VNTextObservation(_box: box(l.line)); if reportCharacterBoxes { o.characters = l.characters.map { VNRectangleObservation(_box: box($0)) } }; return o }
  }
}
extension VNDetectTextRectanglesRequest { public var results: [VNTextObservation]? { found as? [VNTextObservation] } }
open class VNDetectHorizonRequest: VNImageBasedRequest, @unchecked Sendable {
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    _horizon(picture.gray(region, longest: 320)).map { [VNHorizonObservation($0.angle, CGSize(width: picture.width, height: picture.height), $0.confidence)] } ?? []
  }
}
extension VNDetectHorizonRequest { public var results: [VNHorizonObservation]? { found as? [VNHorizonObservation] } }

// Faces, people and animals
open class VNDetectFaceRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { open override class var supportedRevisions: IndexSet { [2, 3] } }
extension VNDetectFaceRectanglesRequest { public var results: [VNFaceObservation]? { found as? [VNFaceObservation] } }
open class VNDetectFaceLandmarksRequest: VNImageBasedRequest, VNFaceObservationAccepting, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [2, 3] }
  open var inputFaceObservations: [VNFaceObservation]?, constellation = VNRequestFaceLandmarksConstellation.constellationNotDefined
  open class func revision(_ revision: Int, supportsConstellation constellation: VNRequestFaceLandmarksConstellation) -> Bool { revision == 3 || constellation != .constellation76Points }
}
extension VNDetectFaceLandmarksRequest { public var results: [VNFaceObservation]? { found as? [VNFaceObservation] } }
open class VNDetectFaceCaptureQualityRequest: VNImageBasedRequest, VNFaceObservationAccepting, @unchecked Sendable { open override class var supportedRevisions: IndexSet { [2, 3] }; open var inputFaceObservations: [VNFaceObservation]? }
extension VNDetectFaceCaptureQualityRequest { public var results: [VNFaceObservation]? { found as? [VNFaceObservation] } }
open class VNDetectHumanRectanglesRequest: VNImageBasedRequest, @unchecked Sendable { open override class var supportedRevisions: IndexSet { [1, 2] }; open var upperBodyOnly = true }
extension VNDetectHumanRectanglesRequest { public var results: [VNHumanObservation]? { found as? [VNHumanObservation] } }
open class VNDetectHumanBodyPoseRequest: VNImageBasedRequest, @unchecked Sendable {
  open func supportedJointNames() throws -> [VNHumanBodyPoseObservation.JointName] { [.nose, .leftEye, .rightEye, .leftEar, .rightEar, .leftShoulder, .rightShoulder, .neck, .leftElbow, .rightElbow, .leftWrist, .rightWrist, .leftHip, .rightHip, .root, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle] }
  open func supportedJointsGroupNames() throws -> [VNHumanBodyPoseObservation.JointsGroupName] { [.face, .torso, .leftArm, .rightArm, .leftLeg, .rightLeg, .all] }
  open class func supportedJointNames(forRevision revision: Int) throws -> [VNHumanBodyPoseObservation.JointName] { try VNDetectHumanBodyPoseRequest().supportedJointNames() }
  open class func supportedJointsGroupNames(forRevision revision: Int) throws -> [VNHumanBodyPoseObservation.JointsGroupName] { try VNDetectHumanBodyPoseRequest().supportedJointsGroupNames() }
}
extension VNDetectHumanBodyPoseRequest { public var results: [VNHumanBodyPoseObservation]? { found as? [VNHumanBodyPoseObservation] } }
open class VNDetectHumanHandPoseRequest: VNImageBasedRequest, @unchecked Sendable {
  open var maximumHandCount = 2
  open func supportedJointNames() throws -> [VNHumanHandPoseObservation.JointName] {
    [.wrist, .thumbCMC, .thumbMP, .thumbIP, .thumbTip, .indexMCP, .indexPIP, .indexDIP, .indexTip, .middleMCP, .middlePIP, .middleDIP, .middleTip, .ringMCP, .ringPIP, .ringDIP, .ringTip, .littleMCP, .littlePIP, .littleDIP, .littleTip]
  }
  open func supportedJointsGroupNames() throws -> [VNHumanHandPoseObservation.JointsGroupName] { [.thumb, .indexFinger, .middleFinger, .ringFinger, .littleFinger, .all] }
  open class func supportedJointNames(forRevision revision: Int) throws -> [VNHumanHandPoseObservation.JointName] { try VNDetectHumanHandPoseRequest().supportedJointNames() }
  open class func supportedJointsGroupNames(forRevision revision: Int) throws -> [VNHumanHandPoseObservation.JointsGroupName] { try VNDetectHumanHandPoseRequest().supportedJointsGroupNames() }
}
extension VNDetectHumanHandPoseRequest { public var results: [VNHumanHandPoseObservation]? { found as? [VNHumanHandPoseObservation] } }
open class VNDetectHumanBodyPose3DRequest: VNStatefulRequest, @unchecked Sendable {
  open func supportedJointNames() throws -> [VNHumanBodyPose3DObservation.JointName] { [.topHead, .centerHead, .centerShoulder, .leftShoulder, .rightShoulder, .leftElbow, .rightElbow, .leftWrist, .rightWrist, .spine, .root, .leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle] }
  open func supportedJointsGroupNames() throws -> [VNHumanBodyPose3DObservation.JointsGroupName] { [.head, .torso, .leftArm, .rightArm, .leftLeg, .rightLeg, .all] }
}
extension VNDetectHumanBodyPose3DRequest { public var results: [VNHumanBodyPose3DObservation]? { found as? [VNHumanBodyPose3DObservation] } }
open class VNDetectAnimalBodyPoseRequest: VNImageBasedRequest, @unchecked Sendable {
  open func supportedJointNames() throws -> [VNAnimalBodyPoseObservation.JointName] { [.leftEarTop, .leftEarMiddle, .leftEarBottom, .rightEarTop, .rightEarMiddle, .rightEarBottom, .leftEye, .rightEye, .nose, .neck] }
  open func supportedJointsGroupNames() throws -> [VNAnimalBodyPoseObservation.JointsGroupName] { [.head, .trunk, .forelegs, .hindlegs, .tail, .all] }
}
extension VNDetectAnimalBodyPoseRequest { public var results: [VNAnimalBodyPoseObservation]? { found as? [VNAnimalBodyPoseObservation] } }
open class VNRecognizeAnimalsRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  open func supportedIdentifiers() throws -> [VNAnimalIdentifier] { [.cat, .dog] }
  open class func knownAnimalIdentifiers(forRevision revision: Int) throws -> [VNAnimalIdentifier] { [.cat, .dog] }
}
extension VNRecognizeAnimalsRequest { public var results: [VNRecognizedObjectObservation]? { found as? [VNRecognizedObjectObservation] } }
open class VNGeneratePersonSegmentationRequest: VNStatefulRequest, @unchecked Sendable {
  open var qualityLevel = QualityLevel.accurate, outputPixelFormat = kCVPixelFormatType_OneComponent8
  open func supportedOutputPixelFormats() throws -> [NSNumber] { [kCVPixelFormatType_OneComponent8, kCVPixelFormatType_OneComponent16Half, kCVPixelFormatType_OneComponent32Float].map { NSNumber(value: $0) } }
}
extension VNGeneratePersonSegmentationRequest { public var results: [VNPixelBufferObservation]? { found as? [VNPixelBufferObservation] } }
open class VNGeneratePersonInstanceMaskRequest: VNImageBasedRequest, @unchecked Sendable {}
extension VNGeneratePersonInstanceMaskRequest { public var results: [VNInstanceMaskObservation]? { found as? [VNInstanceMaskObservation] } }

open class VNDetectBarcodesRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2, 3, 4] }
  open var coalesceCompositeSymbologies = false
  open var symbologies: [VNBarcodeSymbology] = [.aztec, .code39, .code93, .code128, .dataMatrix, .ean8, .ean13, .i2of5, .itf14, .pdf417, .qr, .upce]
  open class var supportedSymbologies: [VNBarcodeSymbology] { [.aztec, .code39, .code93, .code128, .dataMatrix, .ean8, .ean13, .i2of5, .itf14, .pdf417, .qr, .upce] }
  open func supportedSymbologies() throws -> [VNBarcodeSymbology] { Self.supportedSymbologies }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    guard symbologies.isEmpty || symbologies.contains(.qr) else { return nil }
    let image = picture.image, all = image.extent
    let part = region == VNNormalizedIdentityRect ? image : image.cropped(to: CGRect(x: all.minX + region.minX * all.width, y: all.minY + region.minY * all.height, width: region.width * all.width, height: region.height * all.height))
    return _qrCodes(in: part).map { VNBarcodeObservation($0, in: all) }
  }
}
extension VNDetectBarcodesRequest { public var results: [VNBarcodeObservation]? { found as? [VNBarcodeObservation] } }

// Shapes
extension _Quad { func corners(_ region: CGRect) -> [CGPoint] { corners.map { _up($0, region) } } }
open class VNDetectRectanglesRequest: VNImageBasedRequest, @unchecked Sendable {
  open var minimumAspectRatio: VNAspectRatio = 0.5, maximumAspectRatio: VNAspectRatio = 1, quadratureTolerance: VNDegrees = 30, minimumSize: Float = 0.2, minimumConfidence: VNConfidence = 0, maximumObservations = 1
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? {
    guard minimumAspectRatio <= maximumAspectRatio else { throw _error(.invalidArgument, "The smallest aspect ratio is larger than the largest") }
    let all = _quads(picture.colors(region, longest: 400), aspect: minimumAspectRatio...maximumAspectRatio, minimumSize: minimumSize, tolerance: quadratureTolerance, confidence: minimumConfidence)
    return all.prefix(maximumObservations == 0 ? .max : maximumObservations).map { VNRectangleObservation(_corners: $0.corners(region), $0.confidence) }
  }
}
extension VNDetectRectanglesRequest { public var results: [VNRectangleObservation]? { found as? [VNRectangleObservation] } }
open class VNDetectDocumentSegmentationRequest: VNImageBasedRequest, @unchecked Sendable {
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    let all = _quads(picture.colors(region, longest: 400), aspect: 0.1...1, minimumSize: 0.2, tolerance: 45, confidence: 0.6)
    guard let best = all.max(by: { abs(_area($0.corners)) * $0.confidence < abs(_area($1.corners)) * $1.confidence }) else { return [] }
    let out = VNRectangleObservation(_corners: best.corners(region), best.confidence); var mask = _Plane(256, 256)
    let c = out.map; for y in 0..<256 { for x in 0..<256 where _contains(c, _Spot((Float(x) + 0.5) / 256, 1 - (Float(y) + 0.5) / 256)) { mask[x, y] = 1 } }
    out.mask = VNPixelBufferObservation(_floats(mask)); return [out]
  }
}
extension VNRectangleObservation { fileprivate var map: [_Spot] { [topLeft, topRight, bottomRight, bottomLeft].map { _Spot(Float($0.x), Float($0.y)) } } }
extension VNDetectDocumentSegmentationRequest { public var results: [VNRectangleObservation]? { found as? [VNRectangleObservation] } }
open class VNDetectContoursRequest: VNImageBasedRequest, @unchecked Sendable {
  open var contrastAdjustment: Float = 2, contrastPivot: NSNumber? = 0.5, detectsDarkOnLight = true, maximumImageDimension = 512
  @available(*, deprecated, renamed: "detectsDarkOnLight") open var detectDarkOnLight: Bool { get { detectsDarkOnLight } set { detectsDarkOnLight = newValue } }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? {
    guard (0...3).contains(contrastAdjustment), maximumImageDimension >= 64 else { throw _error(.invalidArgument, "contrastAdjustment goes from 0 to 3, and maximumImageDimension starts at 64") }
    // More contrast moves every other value away from the pivot, so the line at the pivot stays where it is
    let plain = picture.gray(region, longest: maximumImageDimension), pivot = contrastPivot.map(\.floatValue) ?? plain.split
    let p = detectsDarkOnLight ? plain.flipped : plain, w = Float(p.width), h = Float(p.height), aspect = Float(picture.width) / Float(picture.height)
    let loops = _loops(p, level: detectsDarkOnLight ? 1 - pivot : pivot).map { (points: $0, area: _area($0)) }.filter { abs($0.area) >= 0.5 }.sorted { abs($0.area) > abs($1.area) }
    let made = loops.map { l in VNContour(l.points.map { q in let u = _up(_Spot(q.x / w, q.y / h), region); return SIMD2(Float(u.x), Float(u.y)) }, aspect) }
    let boxes = loops.map { l in (l.points.reduce(l.points[0], { pointwiseMin($0, $1) }), l.points.reduce(l.points[0], { pointwiseMax($0, $1) })) }; var top: [VNContour] = []
    for i in loops.indices {
      // The smallest one around it, of the other kind: a hole is in a shape, and a shape in a hole
      let q = loops[i].points[0], b = boxes[i]
      let parent = (0..<i).reversed().first { j in (loops[j].area > 0) != (loops[i].area > 0) && boxes[j].0.x <= b.0.x && boxes[j].0.y <= b.0.y && boxes[j].1.x >= b.1.x && boxes[j].1.y >= b.1.y && _contains(loops[j].points, q) }
      if let parent { made[parent].childContours.append(made[i]) } else { top.append(made[i]) }
    }
    var all: [VNContour] = []; func number(_ list: [VNContour], _ path: IndexPath) { for (i, c) in list.enumerated() { c.indexPath = path.appending(i); all.append(c); number(c.childContours, c.indexPath) } }
    number(top, IndexPath()); return [VNContoursObservation(top, all)]
  }
}
extension VNDetectContoursRequest { public var results: [VNContoursObservation]? { found as? [VNContoursObservation] } }

// What stands out
open class VNGenerateAttentionBasedSaliencyImageRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? { [_saliency(picture, region, towardsMiddle: true, most: 1)] }
}
extension VNGenerateAttentionBasedSaliencyImageRequest { public var results: [VNSaliencyImageObservation]? { found as? [VNSaliencyImageObservation] } }
open class VNGenerateObjectnessBasedSaliencyImageRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? { [_saliency(picture, region, towardsMiddle: false, most: 3)] }
}
extension VNGenerateObjectnessBasedSaliencyImageRequest { public var results: [VNSaliencyImageObservation]? { found as? [VNSaliencyImageObservation] } }
private func _saliency(_ picture: _Picture, _ region: CGRect, towardsMiddle: Bool, most: Int) -> VNSaliencyImageObservation {
  let map = _standingOut(picture.colors(region, longest: 0, exactly: (min(68, picture.width), min(68, picture.height))), towardsMiddle: towardsMiddle), w = map.width, h = map.height
  let out = VNSaliencyImageObservation(_floats(map)), pieces = _pieces(map.v.map { $0 > 0.5 }, w, h).pieces.filter { $0.count * 100 >= w * h }.sorted { $0.count > $1.count }
  out.objects = pieces.prefix(most).map { b in VNRectangleObservation(_box: _whole(CGRect(x: CGFloat(b.x0) / CGFloat(w), y: 1 - CGFloat(b.y1 + 1) / CGFloat(h), width: CGFloat(b.width) / CGFloat(w), height: CGFloat(b.height) / CGFloat(h)), region), 1) }
  return out
}
open class VNGenerateForegroundInstanceMaskRequest: VNImageBasedRequest, @unchecked Sendable {
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    let c = picture.colors(region, longest: 512), found = _subjects(c); return found.count == 0 ? [] : [VNInstanceMaskObservation(found.labels, c.width, c.height, count: found.count, region)]
  }
}
extension VNGenerateForegroundInstanceMaskRequest { public var results: [VNInstanceMaskObservation]? { found as? [VNInstanceMaskObservation] } }
open class VNClassifyImageRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  open func supportedIdentifiers() throws -> [String] { [] }
  open class func knownClassifications(forRevision revision: Int) throws -> [VNClassificationObservation] { [] }
}
extension VNClassifyImageRequest { public var results: [VNClassificationObservation]? { found as? [VNClassificationObservation] } }
open class VNCalculateImageAestheticsScoresRequest: VNImageBasedRequest, @unchecked Sendable {}
extension VNCalculateImageAestheticsScoresRequest { public var results: [VNImageAestheticsScoresObservation]? { found as? [VNImageAestheticsScoresObservation] } }
public enum VNImageCropAndScaleOption: UInt, Sendable { case centerCrop, scaleFit, scaleFill, scaleFitRotate90CCW = 0x101, scaleFillRotate90CCW }
extension VNImageCropAndScaleOption {
  /// The part of the picture that is used, if it isn't all of it
  func region(_ region: CGRect, _ picture: _Picture, aspect: CGFloat) -> CGRect {
    guard self == .centerCrop else { return region }
    let s = picture.size(region), now = s.width / s.height, w = now > aspect ? region.width * aspect / now : region.width, h = now > aspect ? region.height : region.height * now / aspect
    return CGRect(x: region.midX - w / 2, y: region.midY - h / 2, width: w, height: h)
  }
}
open class VNGenerateImageFeaturePrintRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  open var imageCropAndScaleOption = VNImageCropAndScaleOption.scaleFill
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    [VNFeaturePrintObservation(_print(picture.colors(imageCropAndScaleOption.region(region, picture, aspect: 1), longest: 0, exactly: (96, 96))))]
  }
}
extension VNGenerateImageFeaturePrintRequest { public var results: [VNFeaturePrintObservation]? { found as? [VNFeaturePrintObservation] } }

// Two pictures: the request has the one that moves, and the handler the one that it is laid over
open class VNTargetedImageRequest: VNImageBasedRequest, @unchecked Sendable {
  let target: _Picture?
  init(_target image: CIImage?, _ orientation: CGImagePropertyOrientation? = nil, _ handler: VNRequestCompletionHandler?) { target = _Picture(orientation.flatMap { image?.oriented($0) } ?? image); super.init(completionHandler: handler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { target = nil; super.init(completionHandler: completionHandler) }
  public convenience init(targetedCGImage image: CGImage, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(cgImage: image), nil, completionHandler) }
  public convenience init(targetedCGImage image: CGImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(cgImage: image), orientation, completionHandler) }
  public convenience init(targetedCIImage image: CIImage, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: image, nil, completionHandler) }
  public convenience init(targetedCIImage image: CIImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: image, orientation, completionHandler) }
  public convenience init(targetedCVPixelBuffer b: CVPixelBuffer, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(cvPixelBuffer: b), nil, completionHandler) }
  public convenience init(targetedCVPixelBuffer b: CVPixelBuffer, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(cvPixelBuffer: b), orientation, completionHandler) }
  public convenience init(targetedCMSampleBuffer b: CMSampleBuffer, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: b.imageBuffer.map { CIImage(cvPixelBuffer: $0) }, nil, completionHandler) }
  public convenience init(targetedCMSampleBuffer b: CMSampleBuffer, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: b.imageBuffer.map { CIImage(cvPixelBuffer: $0) }, orientation, completionHandler) }
  public convenience init(targetedImageData data: Data, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(data: data), nil, completionHandler) }
  public convenience init(targetedImageData data: Data, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(data: data), orientation, completionHandler) }
  public convenience init(targetedImageURL url: URL, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(contentsOf: url), nil, completionHandler) }
  public convenience init(targetedImageURL url: URL, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:], completionHandler: VNRequestCompletionHandler? = nil) { self.init(_target: CIImage(contentsOf: url), orientation, completionHandler) }
  func moving() throws -> _Picture { guard let target else { throw _error(.invalidImage, "The targeted image can't be read") }; return target }
}
func _translation(_ still: _Picture, _ moving: _Picture) -> VNImageTranslationAlignmentObservation {
  let s = _shift(still, moving); return VNImageTranslationAlignmentObservation(CGAffineTransform(translationX: CGFloat(s.0.x) * CGFloat(still.width), y: -CGFloat(s.0.y) * CGFloat(still.height)), s.confidence)
}
func _homography(_ still: _Picture, _ moving: _Picture) -> VNImageHomographicAlignmentObservation {
  // From parts of the picture with y downwards to pixels with y upwards, on both sides
  let p = _projection(still, moving), w = Double(still.width), h = Double(still.height), m = p.m
  func times(_ a: [Double], _ b: [Double]) -> [Double] {
    var out = [Double](repeating: 0, count: 9); for r in 0..<3 { for c in 0..<3 { for k in 0..<3 { out[r * 3 + c] += a[r * 3 + k] * b[k * 3 + c] } } }; return out
  }
  var t = times(times([w, 0, 0, 0, -h, h, 0, 0, 1], m), [1 / Double(moving.width), 0, 0, 0, -1 / Double(moving.height), 1, 0, 0, 1]); t = t.map { $0 / t[8] }
  let f = t.map { Float($0) }; return VNImageHomographicAlignmentObservation(matrix_float3x3(columns: (SIMD3(f[0], f[3], f[6]), SIMD3(f[1], f[4], f[7]), SIMD3(f[2], f[5], f[8]))), p.confidence)
}
/// Two channels of 32 bits: how many pixels each pixel of the first picture has moved in the second, with y downwards
func _flowBuffer(_ from: _Picture, _ to: _Picture) -> CVPixelBuffer {
  let f = _flow(from, to), w = from.width, h = from.height, sx = Float(f.x.width) / Float(w), sy = Float(f.x.height) / Float(h)
  return _buffer(w, h, kCVPixelFormatType_TwoComponent32Float) { row, y in for x in 0..<w {
    let u = (Float(x) + 0.5) * sx - 0.5, v = (Float(y) + 0.5) * sy - 0.5; row.storeBytes(of: SIMD2(f.x.at(u, v) * Float(w), f.y.at(u, v) * Float(h)), toByteOffset: x * 8, as: SIMD2<Float>.self)
  } }
}
open class VNImageRegistrationRequest: VNTargetedImageRequest, @unchecked Sendable {}
open class VNTranslationalImageRegistrationRequest: VNImageRegistrationRequest, @unchecked Sendable { override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? { [_translation(picture, try moving())] } }
extension VNTranslationalImageRegistrationRequest { public var results: [VNImageTranslationAlignmentObservation]? { found as? [VNImageTranslationAlignmentObservation] } }
open class VNHomographicImageRegistrationRequest: VNImageRegistrationRequest, @unchecked Sendable { override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? { [_homography(picture, try moving())] } }
extension VNHomographicImageRegistrationRequest { public var results: [VNImageHomographicAlignmentObservation]? { found as? [VNImageHomographicAlignmentObservation] } }
open class VNGenerateOpticalFlowRequest: VNTargetedImageRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  open var computationAccuracy = ComputationAccuracy.medium, outputPixelFormat = kCVPixelFormatType_TwoComponent32Float, keepNetworkOutput = false
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? { [VNPixelBufferObservation(_flowBuffer(try moving(), picture))] }
}
extension VNGenerateOpticalFlowRequest { public var results: [VNPixelBufferObservation]? { found as? [VNPixelBufferObservation] } }
open class VNTrackTranslationalImageRegistrationRequest: VNStatefulRequest, @unchecked Sendable {
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? { defer { state.last = picture }; return [state.last.map { _translation($0, picture) } ?? VNImageTranslationAlignmentObservation(.identity, 1)] }
}
extension VNTrackTranslationalImageRegistrationRequest { public var results: [VNImageTranslationAlignmentObservation]? { found as? [VNImageTranslationAlignmentObservation] } }
open class VNTrackHomographicImageRegistrationRequest: VNStatefulRequest, @unchecked Sendable {
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? { defer { state.last = picture }; return [state.last.map { _homography($0, picture) } ?? VNImageHomographicAlignmentObservation(matrix_identity_float3x3, 1)] }
}
extension VNTrackHomographicImageRegistrationRequest { public var results: [VNImageHomographicAlignmentObservation]? { found as? [VNImageHomographicAlignmentObservation] } }
open class VNTrackOpticalFlowRequest: VNStatefulRequest, @unchecked Sendable {
  open var computationAccuracy = ComputationAccuracy.medium, outputPixelFormat = kCVPixelFormatType_TwoComponent32Float, keepNetworkOutput = false
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? { defer { state.last = picture }; return state.last.map { [VNPixelBufferObservation(_flowBuffer($0, picture))] } ?? [] }
}
extension VNTrackOpticalFlowRequest { public var results: [VNPixelBufferObservation]? { found as? [VNPixelBufferObservation] } }

// Following things from picture to picture
open class VNTrackingRequest: VNImageBasedRequest, @unchecked Sendable {
  open var inputObservation: VNDetectedObjectObservation, trackingLevel = VNRequestTrackingLevel.fast, isLastFrame = false
  init(_ observation: VNDetectedObjectObservation, _ handler: VNRequestCompletionHandler?) { inputObservation = observation; super.init(completionHandler: handler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { inputObservation = VNDetectedObjectObservation(boundingBox: .zero); super.init(completionHandler: completionHandler) }
  open func supportedNumberOfTrackers() throws -> Int { 16 }
  /// The first picture that a sequence sees shows what to look for, at the place of the observation
  func follow(_ picture: _Picture, _ moment: _Moment) throws -> (box: CGRect, confidence: Float)? {
    guard let sequence = moment.sequence else { throw _error(.invalidOperation, "Tracking needs a VNSequenceRequestHandler") }
    let id = inputObservation.uuid, box = inputObservation.boundingBox.intersection(VNNormalizedIdentityRect); guard !box.isEmpty else { throw _error(.invalidArgument, "The object to track is not on the picture") }
    defer { if isLastFrame { sequence.followed[id] = nil } }
    guard let follower = sequence.followed[id] else { sequence.followed[id] = _Follower(picture, box); return nil }
    return follower.next(picture)
  }
}
open class VNTrackObjectRequest: VNTrackingRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2] }
  public init(detectedObjectObservation observation: VNDetectedObjectObservation, completionHandler: VNRequestCompletionHandler? = nil) { super.init(observation, completionHandler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { super.init(completionHandler: completionHandler) }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? {
    let next = try follow(picture, moment), out = VNDetectedObjectObservation(_box: next?.box ?? inputObservation.boundingBox, next?.confidence ?? 1); out.uuid = inputObservation.uuid; return [out]
  }
}
extension VNTrackObjectRequest { public var results: [VNDetectedObjectObservation]? { found as? [VNDetectedObjectObservation] } }
open class VNTrackRectangleRequest: VNTrackingRequest, @unchecked Sendable {
  public init(rectangleObservation observation: VNRectangleObservation, completionHandler: VNRequestCompletionHandler? = nil) { super.init(observation, completionHandler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { super.init(completionHandler: completionHandler) }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? {
    guard let old = inputObservation as? VNRectangleObservation else { throw _error(.invalidArgument, "The observation is not a rectangle") }
    let out: VNRectangleObservation
    if let next = try follow(picture, moment) {
      // Where the rectangle can be seen near that place, its own corners are better than those that only moved along
      let near = _Spot(Float(next.box.midX), Float(1 - next.box.midY)), size = _Spot(Float(next.box.width), Float(next.box.height))
      let seen = _quads(picture.colors(longest: 400), aspect: 0.05...1, minimumSize: 0.03, tolerance: 45, confidence: 0).filter { q in
        let b = q.box, s = b.1 - b.0; return _length((b.0 + b.1) / 2 - near) < _length(size) * 0.3 && abs(s.x / size.x - 1) < 0.35 && abs(s.y / size.y - 1) < 0.35
      }.first
      let a = old.boundingBox, b = next.box
      out = seen.map { VNRectangleObservation(_corners: $0.corners(VNNormalizedIdentityRect), max($0.confidence * 0.9, next.confidence)) } ??
        VNRectangleObservation(_corners: [old.topLeft, old.topRight, old.bottomRight, old.bottomLeft].map { CGPoint(x: b.minX + ($0.x - a.minX) * b.width / a.width, y: b.minY + ($0.y - a.minY) * b.height / a.height) }, next.confidence)
    } else { out = VNRectangleObservation(_corners: [old.topLeft, old.topRight, old.bottomRight, old.bottomLeft], 1) }
    out.uuid = old.uuid; return [out]
  }
}
extension VNTrackRectangleRequest { public var results: [VNRectangleObservation]? { found as? [VNRectangleObservation] } }
/// Something small that flies through the picture of a camera that stands still, on the path of a parabola
open class VNDetectTrajectoriesRequest: VNStatefulRequest, @unchecked Sendable {
  public let trajectoryLength: Int
  open var objectMinimumNormalizedRadius: Float = 0, objectMaximumNormalizedRadius: Float = 1, targetFrameTime = CMTime.indefinite
  open var minimumObjectSize: Float { get { objectMinimumNormalizedRadius } set { objectMinimumNormalizedRadius = newValue } }
  open var maximumObjectSize: Float { get { objectMaximumNormalizedRadius } set { objectMaximumNormalizedRadius = newValue } }
  open override var minimumLatencyFrameCount: Int { trajectoryLength }
  private var frames: [_Plane] = [], path: [(at: _Spot, radius: Float, time: CMTime)] = [], id = UUID()
  public init(frameAnalysisSpacing: CMTime, trajectoryLength: Int, completionHandler: VNRequestCompletionHandler? = nil) { self.trajectoryLength = max(5, trajectoryLength); super.init(frameAnalysisSpacing: frameAnalysisSpacing, completionHandler: completionHandler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { trajectoryLength = 5; super.init(completionHandler: completionHandler) }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    let now = picture.gray(region, longest: 320); if let last = frames.last, last.width != now.width || last.height != now.height { frames = [] }
    frames.append(now); if frames.count > 3 { frames.removeFirst() }; guard frames.count == 3 else { return [] }
    // What differs from the picture before and from the one before that is where the thing is now
    let w = now.width, h = now.height, moved = now.v.indices.map { abs(now.v[$0] - frames[1].v[$0]) > 0.1 && abs(now.v[$0] - frames[0].v[$0]) > 0.1 }, long = Float(max(w, h))
    let things = _pieces(moved, w, h).pieces.filter { p in let r = Float(max(p.width, p.height)) / 2 / long; return p.count > 3 && r >= objectMinimumNormalizedRadius && r <= objectMaximumNormalizedRadius && r < 0.2 }
    let spots = things.map { (at: _Spot(Float($0.x0 + $0.x1 + 1) / 2 / Float(w), Float($0.y0 + $0.y1 + 1) / 2 / Float(h)), radius: Float(max($0.width, $0.height)) / 2 / long, time: moment.time ?? .zero) }
    let guess = path.count > 1 ? path[path.count - 1].at * 2 - path[path.count - 2].at : path.last?.at
    guard let next = guess.map({ g in spots.min { _length($0.at - g) < _length($1.at - g) } }) ?? spots.max(by: { $0.radius < $1.radius }), guess.map({ _length(next.at - $0) < 0.2 }) ?? true else { path = []; id = UUID(); return [] }
    path.append(next); guard path.count >= trajectoryLength else { return [] }
    let p = path.suffix(max(trajectoryLength, 10)).map { _up($0.at, region) }; var m = [Double](repeating: 0, count: 9), g = [Double](repeating: 0, count: 3)
    for q in p { let r = [Double(q.x * q.x), Double(q.x), 1]; for i in 0..<3 { g[i] += r[i] * Double(q.y); for k in 0..<3 { m[i * 3 + k] += r[i] * r[k] } } }
    guard abs(p.last!.x - p.first!.x) > 0.03, let e = _solved(m, g) else { return [] }
    let off = p.map { abs(e[0] * Double($0.x * $0.x) + e[1] * Double($0.x) + e[2] - Double($0.y)) }.max()!; guard off < 0.03 else { path.removeFirst(path.count / 2); return [] }
    let out = VNTrajectoryObservation(p.map { VNPoint(location: $0) }, p.suffix(5).map { VNPoint(x: Double($0.x), y: e[0] * Double($0.x * $0.x) + e[1] * Double($0.x) + e[2]) }, simd_float3(Float(e[0]), Float(e[1]), Float(e[2])),
      CGFloat(path.suffix(5).map(\.radius).reduce(0, +)) / CGFloat(path.suffix(5).count), Float(max(0.1, 1 - off * 20)))
    out.uuid = id; let used = path.suffix(p.count); out.during = CMTimeRange(start: used.first!.time, end: used.last!.time); return [out]
  }
}
extension VNDetectTrajectoriesRequest { public var results: [VNTrajectoryObservation]? { found as? [VNTrajectoryObservation] } }

// MARK: Models
open class VNCoreMLModel: NSObject, @unchecked Sendable {
  open var inputImageFeatureName: String, featureProvider: (any MLFeatureProvider)?
  let model: MLModel
  public init(for model: MLModel) throws { self.model = model; inputImageFeatureName = model.modelDescription.inputDescriptionsByName.filter { $0.value.type == .image }.keys.sorted().first ?? "image" }
}
open class VNCoreMLRequest: VNImageBasedRequest, @unchecked Sendable {
  public let model: VNCoreMLModel
  open var imageCropAndScaleOption = VNImageCropAndScaleOption.centerCrop
  public init(model: VNCoreMLModel, completionHandler: VNRequestCompletionHandler? = nil) { self.model = model; super.init(completionHandler: completionHandler) }
  public required init(completionHandler: VNRequestCompletionHandler?) { preconditionFailure("A VNCoreMLRequest needs a model") }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) throws -> [VNObservation]? {
    let about = model.model.modelDescription; guard let rule = about.inputDescriptionsByName[model.inputImageFeatureName]?.imageConstraint else { throw _error(.invalidModel, "The model has no input for a picture") }
    // The picture in the size and with the colors that the model asks for. One that has to fit gets black borders.
    let w = rule.pixelsWide, h = rule.pixelsHigh, aspect = CGFloat(w) / CGFloat(h), used = imageCropAndScaleOption.region(region, picture, aspect: aspect), s = picture.size(used)
    let fits = imageCropAndScaleOption == .scaleFit, k = min(CGFloat(w) / s.width, CGFloat(h) / s.height), iw = fits ? max(1, Int((s.width * k).rounded())) : w, ih = fits ? max(1, Int((s.height * k).rounded())) : h, x0 = (w - iw) / 2, y0 = (h - ih) / 2
    let c = picture.colors(used, longest: 0, exactly: (iw, ih)), gray = rule.pixelFormatType == kCVPixelFormatType_OneComponent8, format = gray ? kCVPixelFormatType_OneComponent8 : kCVPixelFormatType_32BGRA
    let buffer = _buffer(w, h, format) { row, y in for x in 0..<w {
      let inside = x >= x0 && x < x0 + iw && y >= y0 && y < y0 + ih, p = inside ? c[(y - y0) * iw + x - x0] * 255 : .zero
      if gray { row.storeBytes(of: UInt8((0.299 * p.x + 0.587 * p.y + 0.114 * p.z).rounded()), toByteOffset: x, as: UInt8.self) } else { row.storeBytes(of: SIMD4<UInt8>(UInt8(p.z.rounded()), UInt8(p.y.rounded()), UInt8(p.x.rounded()), 255), toByteOffset: x * 4, as: SIMD4<UInt8>.self) }
    } }
    var given: [String: Any] = [model.inputImageFeatureName: MLFeatureValue(pixelBuffer: buffer)]
    if let more = model.featureProvider { for name in more.featureNames where given[name] == nil { given[name] = more.featureValue(for: name) } }
    let out = try model.model.prediction(from: MLDictionaryFeatureProvider(dictionary: given))
    if let name = about.predictedFeatureName, out.featureValue(for: name) != nil {
      let odds = about.predictedProbabilitiesName.flatMap { out.featureValue(for: $0)?.dictionaryValue } ?? [:]
      if odds.isEmpty, let one = out.featureValue(for: name) { return [VNClassificationObservation(one.type == .string ? one.stringValue : "\(one.int64Value)", 1)] }
      return odds.map { VNClassificationObservation("\($0.key.base)", $0.value.floatValue) }.sorted { ($0.confidence, $1.identifier) > ($1.confidence, $0.identifier) }
    }
    // An object detector gives a table of confidences, one row per object, and one of places: middle, width and height, from the upper left
    if let sure = out.featureValue(for: "confidence")?.multiArrayValue, let places = out.featureValue(for: "coordinates")?.multiArrayValue, sure.shape.count == 2, places.shape.count == 2, places.shape[1].intValue == 4 {
      let kinds = sure.shape[1].intValue, names = (about.classLabels ?? []).map { "\($0)" }
      return (0..<sure.shape[0].intValue).map { i in
        let r = (0..<4).map { CGFloat(places[[NSNumber(value: i), NSNumber(value: $0)]].doubleValue) }
        let labels = (0..<kinds).map { k in VNClassificationObservation(k < names.count ? names[k] : "\(k)", sure[[NSNumber(value: i), NSNumber(value: k)]].floatValue) }.sorted { $0.confidence > $1.confidence }
        let o = VNRecognizedObjectObservation(_box: _whole(CGRect(x: r[0] - r[2] / 2, y: 1 - r[1] - r[3] / 2, width: r[2], height: r[3]), used), labels.first?.confidence ?? 0); o.kinds = labels; return o
      }
    }
    let names = out.featureNames.sorted(), values = names.compactMap { n in out.featureValue(for: n).map { (n, $0) } }
    if !values.isEmpty, values.allSatisfy({ $0.1.imageBufferValue != nil }) { return values.map { VNPixelBufferObservation($0.1.imageBufferValue!, $0.0) } }
    return values.map { VNCoreMLFeatureValueObservation($0.0, $0.1) }
  }
}

// MARK: Handlers
private let noted = NSLock()
nonisolated(unsafe) private var kinds: Set<String> = []
func _perform(_ requests: [VNRequest], on picture: _Picture?, time: CMTime? = nil, sequence: _Sequence? = nil) throws {
  var failed: (any Error)?
  for request in requests {
    func finish(_ found: [VNObservation]?, _ error: (any Error)?) { request.found = found; request.completionHandler?(request, error); if failed == nil { failed = error } }
    guard !request.isCancelled else { request.isCancelled = false; finish(nil, _error(.requestCancelled, "The request was cancelled")); continue }
    guard let picture else { finish(nil, _error(.invalidImage, "The picture can't be read")); continue }
    let region = ((request as? VNImageBasedRequest)?.regionOfInterest ?? VNNormalizedIdentityRect)
    guard region.minX >= 0, region.minY >= 0, region.maxX <= 1.000001, region.maxY <= 1.000001, region.width > 0, region.height > 0 else { finish(nil, _error(.invalidArgument, "The region of interest must be inside of the picture, from 0 to 1")); continue }
    do {
      let found = try request.work(picture, region, _Moment(time: time, sequence: sequence)), kind = "\(type(of: request))"
      if found == nil, noted.withLock({ kinds.insert(kind).inserted }) { FileHandle.standardError.write(Data("Vision: \(kind) finds nothing, because Apple's trained models are not available on Linux.\n".utf8)) }
      for o in found ?? [] { o.madeBy = request.revision; if let time, !(o is VNTrajectoryObservation) { o.during = CMTimeRange(start: time, duration: .zero) } }
      finish(found ?? [], nil)
    } catch { finish(nil, error) }
  }
  if let failed { throw failed }
}
extension CMSampleBuffer { var _picture: CIImage? { imageBuffer.map { CIImage(cvPixelBuffer: $0) } } }
open class VNImageRequestHandler: NSObject, @unchecked Sendable {
  let picture: _Picture?, time: CMTime?
  private init(_ image: CIImage?, _ orientation: CGImagePropertyOrientation?, _ time: CMTime? = nil) { picture = _Picture(orientation.flatMap { image?.oriented($0) } ?? image); self.time = time }
  public convenience init(cgImage: CGImage, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cgImage: cgImage), nil) }
  public convenience init(cgImage: CGImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cgImage: cgImage), orientation) }
  public convenience init(cvPixelBuffer: CVPixelBuffer, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cvPixelBuffer: cvPixelBuffer), nil) }
  public convenience init(cvPixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(cvPixelBuffer: cvPixelBuffer), orientation) }
  public convenience init(cmSampleBuffer: CMSampleBuffer, options: [VNImageOption: Any] = [:]) { self.init(cmSampleBuffer._picture, nil, cmSampleBuffer.presentationTimeStamp) }
  public convenience init(cmSampleBuffer: CMSampleBuffer, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(cmSampleBuffer._picture, orientation, cmSampleBuffer.presentationTimeStamp) }
  public convenience init(ciImage: CIImage, options: [VNImageOption: Any] = [:]) { self.init(ciImage, nil) }
  public convenience init(ciImage: CIImage, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(ciImage, orientation) }
  public convenience init(url: URL, options: [VNImageOption: Any] = [:]) { self.init(CIImage(contentsOf: url), nil) }
  public convenience init(url: URL, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(contentsOf: url), orientation) }
  public convenience init(data: Data, options: [VNImageOption: Any] = [:]) { self.init(CIImage(data: data), nil) }
  public convenience init(data: Data, orientation: CGImagePropertyOrientation, options: [VNImageOption: Any] = [:]) { self.init(CIImage(data: data), orientation) }
  open func perform(_ requests: [VNRequest]) throws { try _perform(requests, on: picture, time: time) }
}
open class VNSequenceRequestHandler: NSObject, @unchecked Sendable {
  private let sequence = _Sequence()
  public override init() {}
  private func run(_ requests: [VNRequest], _ image: CIImage?, _ orientation: CGImagePropertyOrientation? = nil, _ time: CMTime? = nil) throws { try _perform(requests, on: _Picture(orientation.flatMap { image?.oriented($0) } ?? image), time: time, sequence: sequence) }
  open func perform(_ requests: [VNRequest], on image: CGImage) throws { try run(requests, CIImage(cgImage: image)) }
  open func perform(_ requests: [VNRequest], on image: CGImage, orientation: CGImagePropertyOrientation) throws { try run(requests, CIImage(cgImage: image), orientation) }
  open func perform(_ requests: [VNRequest], on image: CIImage) throws { try run(requests, image) }
  open func perform(_ requests: [VNRequest], on image: CIImage, orientation: CGImagePropertyOrientation) throws { try run(requests, image, orientation) }
  open func perform(_ requests: [VNRequest], on b: CVPixelBuffer) throws { try run(requests, CIImage(cvPixelBuffer: b)) }
  open func perform(_ requests: [VNRequest], on b: CVPixelBuffer, orientation: CGImagePropertyOrientation) throws { try run(requests, CIImage(cvPixelBuffer: b), orientation) }
  open func perform(_ requests: [VNRequest], on b: CMSampleBuffer) throws { try run(requests, b._picture, nil, b.presentationTimeStamp) }
  open func perform(_ requests: [VNRequest], on b: CMSampleBuffer, orientation: CGImagePropertyOrientation) throws { try run(requests, b._picture, orientation, b.presentationTimeStamp) }
  open func perform(_ requests: [VNRequest], onImageData data: Data) throws { try run(requests, CIImage(data: data)) }
  open func perform(_ requests: [VNRequest], onImageData data: Data, orientation: CGImagePropertyOrientation) throws { try run(requests, CIImage(data: data), orientation) }
  open func perform(_ requests: [VNRequest], onImageURL url: URL) throws { try run(requests, CIImage(contentsOf: url)) }
  open func perform(_ requests: [VNRequest], onImageURL url: URL, orientation: CGImagePropertyOrientation) throws { try run(requests, CIImage(contentsOf: url), orientation) }
}
/// Videos are not read here: AVAssetImageGenerator and a VNSequenceRequestHandler do that.
open class VNVideoProcessor: NSObject, @unchecked Sendable {
  open class Cadence: NSObject, NSCopying, @unchecked Sendable { open func copy(with zone: NSZone? = nil) -> Any { self } }
  open class FrameRateCadence: Cadence, @unchecked Sendable { public let frameRate: Int; public init(_ frameRate: Int) { self.frameRate = frameRate } }
  open class TimeIntervalCadence: Cadence, @unchecked Sendable { public let timeInterval: CFTimeInterval; public init(_ timeInterval: CFTimeInterval) { self.timeInterval = timeInterval } }
  open class RequestProcessingOptions: NSObject, @unchecked Sendable { open var cadence: Cadence? }
  private var requests: [VNRequest] = []
  public init(url: URL) {}
  open func addRequest(_ request: VNRequest, processingOptions: RequestProcessingOptions) throws { requests.append(request) }
  open func removeRequest(_ request: VNRequest) throws { guard let i = requests.firstIndex(where: { $0 === request }) else { throw _error(.invalidArgument, "The request was not added") }; requests.remove(at: i) }
  open func analyze(_ timeRange: CMTimeRange) throws { throw _error(.notImplemented, "VNVideoProcessor is not available on Linux") }
  open func cancel() {}
}
