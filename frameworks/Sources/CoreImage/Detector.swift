import CoreGraphics
import Foundation

public let CIDetectorTypeFace = "CIDetectorTypeFace", CIDetectorTypeRectangle = "CIDetectorTypeRectangle", CIDetectorTypeQRCode = "CIDetectorTypeQRCode", CIDetectorTypeText = "CIDetectorTypeText"
public let CIDetectorAccuracy = "CIDetectorAccuracy", CIDetectorAccuracyLow = "CIDetectorAccuracyLow", CIDetectorAccuracyHigh = "CIDetectorAccuracyHigh"
public let CIDetectorTracking = "CIDetectorTracking", CIDetectorMinFeatureSize = "CIDetectorMinFeatureSize", CIDetectorMaxFeatureCount = "CIDetectorMaxFeatureCount", CIDetectorNumberOfAngles = "CIDetectorNumberOfAngles"
public let CIDetectorImageOrientation = "CIDetectorImageOrientation", CIDetectorEyeBlink = "CIDetectorEyeBlink", CIDetectorSmile = "CIDetectorSmile", CIDetectorFocalLength = "CIDetectorFocalLength", CIDetectorAspectRatio = "CIDetectorAspectRatio", CIDetectorReturnSubFeatures = "CIDetectorReturnSubFeatures"
public let CIFeatureTypeFace = "Face", CIFeatureTypeRectangle = "Rectangle", CIFeatureTypeQRCode = "QRCode", CIFeatureTypeText = "Text"

open class CIFeature: NSObject, @unchecked Sendable {
  public let type: String, bounds: CGRect
  init(type: String, bounds: CGRect) { self.type = type; self.bounds = bounds }
}
public final class CIQRCodeFeature: CIFeature, @unchecked Sendable {
  public let messageString: String?, symbolDescriptor: CIQRCodeDescriptor?
  public let topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint
  init(_ code: _QRCode) {
    messageString = code.text; symbolDescriptor = code.descriptor; topLeft = code.topLeft; topRight = code.topRight; bottomLeft = code.bottomLeft; bottomRight = code.bottomRight
    super.init(type: CIFeatureTypeQRCode, bounds: code.bounds)
  }
}
public final class CIFaceFeature: CIFeature, @unchecked Sendable {
  public let hasLeftEyePosition: Bool, hasRightEyePosition: Bool, hasMouthPosition: Bool, hasFaceAngle: Bool
  public let leftEyePosition: CGPoint, rightEyePosition: CGPoint, mouthPosition: CGPoint
  /// Degrees, counterclockwise
  public let faceAngle: Float
  /// Smiles and closed eyes are not recognized here.
  public var hasSmile: Bool { false }; public var leftEyeClosed: Bool { false }; public var rightEyeClosed: Bool { false }
  init(_ f: _Face, _ place: CGAffineTransform) {
    hasLeftEyePosition = true; hasRightEyePosition = true; hasMouthPosition = true; hasFaceAngle = true
    leftEyePosition = f.leftEye.applying(place); rightEyePosition = f.rightEye.applying(place)
    mouthPosition = CGPoint(x: (f.leftMouth.x + f.rightMouth.x) / 2, y: (f.leftMouth.y + f.rightMouth.y) / 2).applying(place)
    faceAngle = Float(atan2(Double(rightEyePosition.y - leftEyePosition.y), Double(rightEyePosition.x - leftEyePosition.x)) * 180 / .pi)
    super.init(type: CIFeatureTypeFace, bounds: f.bounds.applying(place))
  }
}
public final class CIRectangleFeature: CIFeature, @unchecked Sendable {
  public var topLeft: CGPoint { CGPoint(x: bounds.minX, y: bounds.maxY) }; public var topRight: CGPoint { CGPoint(x: bounds.maxX, y: bounds.maxY) }
  public var bottomLeft: CGPoint { bounds.origin }; public var bottomRight: CGPoint { CGPoint(x: bounds.maxX, y: bounds.minY) }
}
public final class CITextFeature: CIFeature, @unchecked Sendable { public var subFeatures: [Any]? { nil } }

/// Reads QR codes and finds faces. The other kinds find nothing and say so once.
open class CIDetector: NSObject, @unchecked Sendable {
  private let type: String, most: Int, least: CGFloat
  private static let lock = NSLock()
  nonisolated(unsafe) private static var said: Set<String> = []

  public init?(ofType type: String, context: CIContext?, options: [String: Any]? = nil) {
    guard [CIDetectorTypeFace, CIDetectorTypeRectangle, CIDetectorTypeQRCode, CIDetectorTypeText].contains(type) else { return nil }
    self.type = type; most = (options?[CIDetectorMaxFeatureCount] as? NSNumber)?.intValue ?? options?[CIDetectorMaxFeatureCount] as? Int ?? .max
    least = CGFloat((options?[CIDetectorMinFeatureSize] as? NSNumber)?.doubleValue ?? options?[CIDetectorMinFeatureSize] as? Double ?? 0)
  }
  open func features(in image: CIImage) -> [CIFeature] { features(in: image, options: nil) }
  open func features(in image: CIImage, options: [String: Any]? = nil) -> [CIFeature] {
    if type == CIDetectorTypeFace {
      // An orientation says how the picture has to be turned for the faces to stand upright. The answers are for the picture as it is.
      let way = ((options?[CIDetectorImageOrientation] as? NSNumber)?.uint32Value ?? (options?[CIDetectorImageOrientation] as? Int).map { UInt32($0) }).flatMap { CGImagePropertyOrientation(rawValue: $0) } ?? .up
      let turn = image.orientationTransform(for: way)
      if let found = _faces(in: way == .up ? image : image.transformed(by: turn)) {
        let smallest = image.extent.isInfinite ? 0 : least * min(image.extent.width, image.extent.height)
        return found.filter { $0.bounds.width >= smallest }.prefix(max(0, most)).map { CIFaceFeature($0, way == .up ? .identity : turn.inverted()) }
      }
    }
    guard type == CIDetectorTypeQRCode else {
      if Self.lock.withLock({ Self.said.insert(type).inserted }) { FileHandle.standardError.write(Data("Core Image: \(type) finds nothing, because only QR codes and faces are recognized on Linux.\n".utf8)) }
      return []
    }
    return _qrCodes(in: image).prefix(max(0, most)).map(CIQRCodeFeature.init)
  }
}
