import CoreMedia
import CoreVideo
import Dispatch
import Foundation
import ImageIO
@_exported import simd  // as at Apple, whose camera headers use its matrices

// More of capturing: sound, depth, several outputs in step. Without a camera or microphone none of it delivers anything, but depth maps from files work.

extension AVCaptureOutput { public enum DataDroppedReason: Int, Sendable { case none, lateData, outOfBuffers, discontinuity } }

// MARK: Sound

public protocol AVCaptureAudioDataOutputSampleBufferDelegate: NSObjectProtocol { func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) }
extension AVCaptureAudioDataOutputSampleBufferDelegate { public func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {} }
open class AVCaptureAudioDataOutput: AVCaptureOutput, @unchecked Sendable {
  open private(set) weak var sampleBufferDelegate: (any AVCaptureAudioDataOutputSampleBufferDelegate)?
  open private(set) var sampleBufferCallbackQueue: DispatchQueue?
  open var audioSettings: [String: Any]! = [:]
  let handing = Handing()
  /// When listening began, and how many samples were handed out since
  var heard: (Double, Int)?
  public override init() { super.init() }
  open func setSampleBufferDelegate(_ d: (any AVCaptureAudioDataOutputSampleBufferDelegate)?, queue: DispatchQueue?) { sampleBufferDelegate = d; sampleBufferCallbackQueue = queue }
  open func recommendedAudioSettingsForAssetWriter(writingTo type: AVFileType) -> [String: Any]? { nil }
}

// MARK: Depth

/// How far away each pixel is, in meters, or its reciprocal (disparity)
open class AVDepthData: NSObject, @unchecked Sendable {
  public enum Accuracy: Int, Sendable { case relative, absolute }
  public enum Quality: Int, Sendable { case low, high }
  public let depthDataMap: CVPixelBuffer, isDepthDataFiltered: Bool, depthDataAccuracy: Accuracy, depthDataQuality: Quality
  private static let types = [kCVPixelFormatType_DepthFloat16, kCVPixelFormatType_DepthFloat32, kCVPixelFormatType_DisparityFloat16, kCVPixelFormatType_DisparityFloat32]
  private static func isDepth(_ t: OSType) -> Bool { t == kCVPixelFormatType_DepthFloat16 || t == kCVPixelFormatType_DepthFloat32 }
  private static func isWide(_ t: OSType) -> Bool { t == kCVPixelFormatType_DepthFloat32 || t == kCVPixelFormatType_DisparityFloat32 }
  private init(_ map: CVPixelBuffer, _ like: AVDepthData?) { depthDataMap = map; isDepthDataFiltered = like?.isDepthDataFiltered ?? false; depthDataAccuracy = like?.depthDataAccuracy ?? .relative; depthDataQuality = like?.depthDataQuality ?? .high }
  open var depthDataType: OSType { CVPixelBufferGetPixelFormatType(depthDataMap) }
  open var availableDepthDataTypes: [OSType] { Self.types }
  open var cameraCalibrationData: AVCameraCalibrationData? { nil }

  /// What CGImageSourceCopyAuxiliaryDataInfoAtIndex gives for a picture with depth
  public convenience init(fromDictionaryRepresentation d: [AnyHashable: Any]) throws {
    func number(_ v: Any?) -> Int? { (v as? NSNumber)?.intValue ?? v as? Int }
    guard let bytes = d[kCGImageAuxiliaryDataInfoData as String] as? Data, let about = d[kCGImageAuxiliaryDataInfoDataDescription as String] as? [AnyHashable: Any], let w = number(about["Width"]), let h = number(about["Height"]), let row = number(about["BytesPerRow"]),
          let type = number(about["PixelFormat"]).map({ OSType(truncatingIfNeeded: $0) }), Self.types.contains(type), w > 0, h > 0, w <= 1 << 16, h <= 1 << 16, row >= w * (Self.isWide(type) ? 4 : 2), bytes.count >= row * h, let map = Self.map(w, h, type) else { throw AVError(.invalidSourceMedia) }
    let to = CVPixelBufferGetBaseAddress(map)!, step = CVPixelBufferGetBytesPerRow(map)
    bytes.withUnsafeBytes { from in for y in 0..<h { memcpy(to + y * step, from.baseAddress! + y * row, w * (Self.isWide(type) ? 4 : 2)) } }
    self.init(map, nil)
  }
  // Only Objective-C's compiler support turns &x into an AutoreleasingUnsafeMutablePointer.
  @_disfavoredOverload public final func dictionaryRepresentation(forAuxiliaryDataType out: AutoreleasingUnsafeMutablePointer<NSString?>?) -> [AnyHashable: Any]? { var t: NSString?; let d = dictionaryRepresentation(forAuxiliaryDataType: &t); out?.pointee = t; return d }
  open func dictionaryRepresentation(forAuxiliaryDataType out: UnsafeMutablePointer<NSString?>?) -> [AnyHashable: Any]? {
    out?.pointee = (Self.isDepth(depthDataType) ? kCGImageAuxiliaryDataTypeDepth : kCGImageAuxiliaryDataTypeDisparity) as NSString
    CVPixelBufferLockBaseAddress(depthDataMap, .readOnly); defer { CVPixelBufferUnlockBaseAddress(depthDataMap, .readOnly) }
    let row = CVPixelBufferGetBytesPerRow(depthDataMap), h = CVPixelBufferGetHeight(depthDataMap)
    return [kCGImageAuxiliaryDataInfoData as String: Data(bytes: CVPixelBufferGetBaseAddress(depthDataMap)!, count: row * h), kCGImageAuxiliaryDataInfoDataDescription as String: ["Width": CVPixelBufferGetWidth(depthDataMap), "Height": h, "BytesPerRow": row, "PixelFormat": Int(depthDataType)] as [String: Any]]
  }
  private static func map(_ w: Int, _ h: Int, _ type: OSType) -> CVPixelBuffer? { var b: CVPixelBuffer?; CVPixelBufferCreate(nil, w, h, type, nil, &b); return b }
  /// All values, row by row
  private var values: [Float] {
    CVPixelBufferLockBaseAddress(depthDataMap, .readOnly); defer { CVPixelBufferUnlockBaseAddress(depthDataMap, .readOnly) }
    let w = CVPixelBufferGetWidth(depthDataMap), row = CVPixelBufferGetBytesPerRow(depthDataMap), p = CVPixelBufferGetBaseAddress(depthDataMap)!, wide = Self.isWide(depthDataType)
    return (0..<w * CVPixelBufferGetHeight(depthDataMap)).map { let q = p + $0 / w * row; return wide ? q.load(fromByteOffset: $0 % w * 4, as: Float.self) : Float(q.load(fromByteOffset: $0 % w * 2, as: Float16.self)) }
  }
  private func made(_ v: [Float], _ w: Int, _ h: Int, _ type: OSType) -> AVDepthData {
    let map = Self.map(w, h, type)!, row = CVPixelBufferGetBytesPerRow(map), p = CVPixelBufferGetBaseAddress(map)!, wide = Self.isWide(type)
    for i in v.indices { let q = p + i / w * row; if wide { q.storeBytes(of: v[i], toByteOffset: i % w * 4, as: Float.self) } else { q.storeBytes(of: Float16(v[i]), toByteOffset: i % w * 2, as: Float16.self) } }
    return AVDepthData(map, self)
  }
  open func converting(toDepthDataType type: OSType) -> AVDepthData {
    precondition(Self.types.contains(type), "AVDepthData can't be converted to this type"); if type == depthDataType { return self }
    let other = Self.isDepth(type) != Self.isDepth(depthDataType)
    return made(other ? values.map { 1 / $0 } : values, CVPixelBufferGetWidth(depthDataMap), CVPixelBufferGetHeight(depthDataMap), type)
  }
  open func replacingDepthDataMap(with map: CVPixelBuffer) throws -> AVDepthData { guard Self.types.contains(CVPixelBufferGetPixelFormatType(map)) else { throw AVError(.invalidSourceMedia) }; return AVDepthData(map, self) }
  /// Turned and mirrored so that it's upright, for a picture that says it's stored in this way
  open func applyingExifOrientation(_ o: CGImagePropertyOrientation) -> AVDepthData {
    let w = CVPixelBufferGetWidth(depthDataMap), h = CVPixelBufferGetHeight(depthDataMap), v = values, turned = o.rawValue >= 5, (nw, nh) = turned ? (h, w) : (w, h)
    return made((0..<w * h).map { i in
      let x = i % nw, y = i / nw
      let (a, b) = switch o { case .up: (x, y); case .upMirrored: (w - 1 - x, y); case .down: (w - 1 - x, h - 1 - y); case .downMirrored: (x, h - 1 - y); case .leftMirrored: (y, x); case .right: (y, h - 1 - x); case .rightMirrored: (w - 1 - y, h - 1 - x); case .left: (w - 1 - y, x) }
      return v[b * w + a]
    }, nw, nh, depthDataType)
  }
}
/// The lens of a camera; there is none.
/// Which lens took a picture. No camera here gives one out.
open class AVCameraCalibrationData: NSObject, @unchecked Sendable {
  override init() { super.init() }
  open var intrinsicMatrix: matrix_float3x3 { matrix_identity_float3x3 }
  open var intrinsicMatrixReferenceDimensions: CGSize { .zero }
  /// Turned by the first three columns, moved by the last, in millimeters
  open var extrinsicMatrix: matrix_float4x3 { matrix_float4x3(columns: ([1, 0, 0], [0, 1, 0], [0, 0, 1], [0, 0, 0])) }
  /// In millimeters
  open var pixelSize: Float { 0 }
  open var lensDistortionLookupTable: Data? { nil }
  open var inverseLensDistortionLookupTable: Data? { nil }
  open var lensDistortionCenter: CGPoint { .zero }
}
public protocol AVCaptureDepthDataOutputDelegate: NSObjectProtocol {
  func depthDataOutput(_ output: AVCaptureDepthDataOutput, didOutput depthData: AVDepthData, timestamp: CMTime, connection: AVCaptureConnection)
  func depthDataOutput(_ output: AVCaptureDepthDataOutput, didDrop depthData: AVDepthData, timestamp: CMTime, connection: AVCaptureConnection, reason: AVCaptureOutput.DataDroppedReason)
}
extension AVCaptureDepthDataOutputDelegate {
  public func depthDataOutput(_ output: AVCaptureDepthDataOutput, didOutput depthData: AVDepthData, timestamp: CMTime, connection: AVCaptureConnection) {}
  public func depthDataOutput(_ output: AVCaptureDepthDataOutput, didDrop depthData: AVDepthData, timestamp: CMTime, connection: AVCaptureConnection, reason: AVCaptureOutput.DataDroppedReason) {}
}
open class AVCaptureDepthDataOutput: AVCaptureOutput, @unchecked Sendable {
  open private(set) weak var delegate: (any AVCaptureDepthDataOutputDelegate)?
  open private(set) var delegateCallbackQueue: DispatchQueue?
  open var alwaysDiscardsLateDepthData = true, isFilteringEnabled = true
  public override init() { super.init() }
  open func setDelegate(_ d: (any AVCaptureDepthDataOutputDelegate)?, callbackQueue: DispatchQueue?) { delegate = d; delegateCallbackQueue = callbackQueue }
}

// MARK: Several outputs in step

open class AVCaptureSynchronizedData: NSObject, @unchecked Sendable { public let timestamp: CMTime; init(_ t: CMTime) { timestamp = t } }
open class AVCaptureSynchronizedSampleBufferData: AVCaptureSynchronizedData, @unchecked Sendable {
  public let sampleBuffer: CMSampleBuffer, sampleBufferWasDropped: Bool, droppedReason: AVCaptureOutput.DataDroppedReason
  init(_ b: CMSampleBuffer, _ t: CMTime) { sampleBuffer = b; sampleBufferWasDropped = false; droppedReason = .none; super.init(t) }
}
open class AVCaptureSynchronizedDepthData: AVCaptureSynchronizedData, @unchecked Sendable {
  public let depthData: AVDepthData, depthDataWasDropped: Bool, droppedReason: AVCaptureOutput.DataDroppedReason
  init(_ d: AVDepthData, _ t: CMTime) { depthData = d; depthDataWasDropped = false; droppedReason = .none; super.init(t) }
}
open class AVCaptureSynchronizedMetadataObjectData: AVCaptureSynchronizedData, @unchecked Sendable { public let metadataObjects: [AVMetadataObject]; init(_ o: [AVMetadataObject], _ t: CMTime) { metadataObjects = o; super.init(t) } }
open class AVCaptureSynchronizedDataCollection: NSObject, Sequence, @unchecked Sendable {
  private let all: [(AVCaptureOutput, AVCaptureSynchronizedData)]
  init(_ all: [(AVCaptureOutput, AVCaptureSynchronizedData)]) { self.all = all }
  open var count: Int { all.count }
  open func synchronizedData(for output: AVCaptureOutput) -> AVCaptureSynchronizedData? { all.first { $0.0 === output }?.1 }
  open subscript(output: AVCaptureOutput) -> AVCaptureSynchronizedData? { synchronizedData(for: output) }
  public func makeIterator() -> IndexingIterator<[AVCaptureSynchronizedData]> { all.map(\.1).makeIterator() }
}
public protocol AVCaptureDataOutputSynchronizerDelegate: NSObjectProtocol { func dataOutputSynchronizer(_ synchronizer: AVCaptureDataOutputSynchronizer, didOutput synchronizedDataCollection: AVCaptureSynchronizedDataCollection) }
open class AVCaptureDataOutputSynchronizer: NSObject, @unchecked Sendable {
  public let dataOutputs: [AVCaptureOutput]
  open private(set) weak var delegate: (any AVCaptureDataOutputSynchronizerDelegate)?
  open private(set) var delegateCallbackQueue: DispatchQueue?
  public init(dataOutputs: [AVCaptureOutput]) { self.dataOutputs = dataOutputs }
  open func setDelegate(_ d: (any AVCaptureDataOutputSynchronizerDelegate)?, queue: DispatchQueue?) { delegate = d; delegateCallbackQueue = queue }
}
open class AVCaptureMultiCamSession: AVCaptureSession, @unchecked Sendable {
  open class var isMultiCamSupported: Bool { false }
  open override var hardwareCost: Float { 0 }
  open var systemPressureCost: Float { 0 }
}

// MARK: Several pictures with different exposure

open class AVCaptureBracketedStillImageSettings: NSObject, @unchecked Sendable { override init() { super.init() } }
open class AVCaptureAutoExposureBracketedStillImageSettings: AVCaptureBracketedStillImageSettings, @unchecked Sendable {
  public let exposureTargetBias: Float
  init(_ b: Float) { exposureTargetBias = b; super.init() }
  open class func autoExposureSettings(exposureTargetBias b: Float) -> AVCaptureAutoExposureBracketedStillImageSettings { .init(b) }
}
open class AVCaptureManualExposureBracketedStillImageSettings: AVCaptureBracketedStillImageSettings, @unchecked Sendable {
  public let exposureDuration: CMTime, iso: Float
  init(_ d: CMTime, _ i: Float) { exposureDuration = d; iso = i; super.init() }
  open class func manualExposureSettings(exposureDuration d: CMTime, iso: Float) -> AVCaptureManualExposureBracketedStillImageSettings { .init(d, iso) }
}
