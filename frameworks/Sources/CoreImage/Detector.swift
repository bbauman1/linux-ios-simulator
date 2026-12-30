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
  public let messageString: String?
  public let topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint
  init(_ code: _QRCode) {
    messageString = code.text; topLeft = code.topLeft; topRight = code.topRight; bottomLeft = code.bottomLeft; bottomRight = code.bottomRight
    super.init(type: CIFeatureTypeQRCode, bounds: code.bounds)
  }
}
/// No detector makes these here, but apps name them.
public final class CIFaceFeature: CIFeature, @unchecked Sendable {
  public var hasLeftEyePosition: Bool { false }; public var hasRightEyePosition: Bool { false }; public var hasMouthPosition: Bool { false }; public var hasFaceAngle: Bool { false }; public var hasSmile: Bool { false }; public var leftEyeClosed: Bool { false }; public var rightEyeClosed: Bool { false }
  public var leftEyePosition: CGPoint { .zero }; public var rightEyePosition: CGPoint { .zero }; public var mouthPosition: CGPoint { .zero }
  public var faceAngle: Float { 0 }
}
public final class CIRectangleFeature: CIFeature, @unchecked Sendable {
  public var topLeft: CGPoint { CGPoint(x: bounds.minX, y: bounds.maxY) }; public var topRight: CGPoint { CGPoint(x: bounds.maxX, y: bounds.maxY) }
  public var bottomLeft: CGPoint { bounds.origin }; public var bottomRight: CGPoint { CGPoint(x: bounds.maxX, y: bounds.minY) }
}
public final class CITextFeature: CIFeature, @unchecked Sendable { public var subFeatures: [Any]? { nil } }

/// Reads QR codes. The other kinds find nothing and say so once.
open class CIDetector: NSObject, @unchecked Sendable {
  private let type: String, most: Int
  private static let lock = NSLock()
  nonisolated(unsafe) private static var said: Set<String> = []

  public init?(ofType type: String, context: CIContext?, options: [String: Any]? = nil) {
    guard [CIDetectorTypeFace, CIDetectorTypeRectangle, CIDetectorTypeQRCode, CIDetectorTypeText].contains(type) else { return nil }
    self.type = type; most = (options?[CIDetectorMaxFeatureCount] as? NSNumber)?.intValue ?? options?[CIDetectorMaxFeatureCount] as? Int ?? .max
  }
  open func features(in image: CIImage) -> [CIFeature] { features(in: image, options: nil) }
  open func features(in image: CIImage, options: [String: Any]? = nil) -> [CIFeature] {
    guard type == CIDetectorTypeQRCode else {
      if Self.lock.withLock({ Self.said.insert(type).inserted }) { FileHandle.standardError.write(Data("Core Image: \(type) finds nothing, because only QR codes are recognized on Linux.\n".utf8)) }
      return []
    }
    return _qrCodes(in: image).prefix(max(0, most)).map(CIQRCodeFeature.init)
  }
}
