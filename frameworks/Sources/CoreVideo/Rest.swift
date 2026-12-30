// Names of CoreVideo that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreGraphics
import Metal
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreVideo: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreVideo: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol CVBufferRepresentable {
  associatedtype Buffer
  @discardableResult func withUnsafeBuffer<R>(_ a: @escaping (Self.Buffer) throws -> R) rethrows -> R
}
public protocol CVAttachmentKeyDefinitions {
}
public protocol CVAttachmentModePreference {
  static var preferredMode: CVAttachmentMode { get }
}
extension CVAttachmentModePreference {
  public static var preferredMode: CVAttachmentMode { .shouldNotPropagate }
}
public protocol CVAttachmentValueRepresentable {
  var rawAttachmentValueRepresentation: CVAttachmentRawValue { get }
  static func makeFromRawAttachmentValue(_ a: CVAttachmentRawValue) -> Self?
}
extension CVAttachmentValueRepresentable {
  public static func makeFromRawAttachmentValue(_ a: CVAttachmentRawValue) -> Self? { nil }
}
public struct CVAttachmentAccess: @unchecked Sendable {
  init() {}
  public func attachedMode(of: String) -> CVAttachmentMode? { _idle(); return nil }
  public func removeAll() { _idle() }
}
public struct CVAttachmentContainer: @unchecked Sendable {
  public init(propagated: [String : any CVAttachmentValueRepresentable], nonPropagated: [String : any CVAttachmentValueRepresentable]) {  }
  init() {}
  public func attachedMode(of: String) -> CVAttachmentMode? { _idle(); return nil }
  public func removeAll() { _idle() }
}
public struct CVAttachmentRawValue: @unchecked Sendable {
  public init() {  }
  public init(dictionaryLiteral: (String, (any CVAttachmentValueRepresentable)?)...) {  }
}
public struct CVAttachmentKeyDefinition: @unchecked Sendable {
  public var rawValue: String = ""
  public init(_ a: String) {  }
  init() {}
}
public struct CVAttachmentKeyDefinitionWithDefault: @unchecked Sendable {
  public var rawValue: String = ""
  init() {}
}
public struct CVAttachmentCompositeKeyDefinition: @unchecked Sendable {
  public var rawValues: [String] = []
  public init(_ a: String...) {  }
  init() {}
}
public enum CVAttachmentModePreferenceShouldPropagate: Sendable {
}
public enum CVAttachmentModePreferenceShouldNotPropagate: Sendable {
}
extension CVBuffer { public struct Attributes: @unchecked Sendable {
  public var pixelFormatTypes: [CVPixelFormatType]? = nil
  public var rawAttributes: [String : any Sendable] = [:]
  public init(_ a: CVBuffer.CreationAttributes) {  }
  public init?(merging: [CVBuffer.Attributes]) {  }
  public init(pixelFormatTypes: [CVPixelFormatType]? = nil, size: CVImageSize? = nil, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) { self.pixelFormatTypes = pixelFormatTypes }
  public init(rawAttributes: [String : any Sendable]) { self.rawAttributes = rawAttributes }
  init() {}
} }
extension CVBuffer { public struct CreationAttributes: @unchecked Sendable {
  public var backing: CVBuffer.CreationAttributes.Backing = .ioSurface
  public var bytesPerRowAlignment: Int? = nil
  private var _compatibility: CVPixelFormatDescription.Compatibility?; public var compatibility: CVPixelFormatDescription.Compatibility { get { _compatibility ?? CVPixelFormatDescription.Compatibility() } set { _compatibility = newValue } }
  public var extendedPixels: CVPixelBufferPadding? = nil
  private var _pixelFormatType: CVPixelFormatType?; public var pixelFormatType: CVPixelFormatType { get { _pixelFormatType ?? CVPixelFormatType() } set { _pixelFormatType = newValue } }
  public var planeAlignment: Int? = nil
  private var _size: CVImageSize?; public var size: CVImageSize { get { _size ?? CVImageSize() } set { _size = newValue } }
  public init?(_ a: CVBuffer.Attributes) {  }
  public init(pixelFormatType: CVPixelFormatType, size: CVImageSize, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) { self.pixelFormatType = pixelFormatType; self.size = size; self.compatibility = compatibility; self.bytesPerRowAlignment = bytesPerRowAlignment; self.planeAlignment = planeAlignment; self.extendedPixels = extendedPixels }
  init() {}
} }
extension CVBuffer.CreationAttributes { public enum Backing: Sendable {
  case ioSurface
  case ioSurfaceWithProperties([String : any Sendable])
  case memory
} }
public protocol CVImageBufferRepresentable {
  var cleanRect: CGRect { get }
  var colorSpace: CGColorSpace? { get }
  var displaySize: CGSize { get }
  var encodedSize: CGSize { get }
  var originPosition: CVImageBufferOriginPosition { get }
}
extension CVImageBufferRepresentable {
  public var cleanRect: CGRect { .zero }
  public var colorSpace: CGColorSpace? { nil }
  public var displaySize: CGSize { .zero }
  public var encodedSize: CGSize { .zero }
  public var originPosition: CVImageBufferOriginPosition { .bottomLeft }
}
public protocol CVImageBufferAttachmentKeyDefinitions {
}
public struct CVImageSize: @unchecked Sendable {
  private var _which = ""
  public var height: Int = 0
  public var width: Int = 0
  public static var zero: CVImageSize { var it = CVImageSize(); it._which = "zero"; return it }
  public init(_ a: CGSize, rounded: FloatingPointRoundingRule) {  }
  public init(width: Int, height: Int) { self.width = width; self.height = height }
  init() {}
}
public enum CVImageBufferOriginPosition: Sendable {
  case bottomLeft
  case topLeft
}
public struct CVImageCleanAperture: @unchecked Sendable {
  public var height: Float = 0
  public var horizontalOffset: Float = 0
  public var verticalOffset: Float = 0
  public var width: Float = 0
  public init(width: Float, height: Float, horizontalOffset: Float, verticalOffset: Float) { self.width = width; self.height = height; self.horizontalOffset = horizontalOffset; self.verticalOffset = verticalOffset }
  init() {}
}
public struct CVImagePixelAspectRatio: @unchecked Sendable {
  public var horizontalSpacing: Float = 0
  public var verticalSpacing: Float = 0
  public init(horizontalSpacing: Float, verticalSpacing: Float) { self.horizontalSpacing = horizontalSpacing; self.verticalSpacing = verticalSpacing }
  init() {}
}
public struct CVImageDisplayMaskRectangle: @unchecked Sendable {
  public var height: UInt16 = 0
  public var left: UInt16 = 0
  public var referenceRasterHeight: UInt16 = 0
  public var referenceRasterWidth: UInt16 = 0
  public var top: UInt16 = 0
  public var width: UInt16 = 0
  public init(left: UInt16, top: UInt16, width: UInt16, height: UInt16, referenceRasterWidth: UInt16, referenceRasterHeight: UInt16) { self.left = left; self.top = top; self.width = width; self.height = height; self.referenceRasterWidth = referenceRasterWidth; self.referenceRasterHeight = referenceRasterHeight }
  init() {}
}
public struct CVImageStereoDisplayMaskRectangle: @unchecked Sendable {
  public var leftEdgePoints: [CVImageStereoDisplayMaskRectangle.EdgePoint] = []
  private var _maskRectangle: CVImageDisplayMaskRectangle?; public var maskRectangle: CVImageDisplayMaskRectangle { get { _maskRectangle ?? CVImageDisplayMaskRectangle() } set { _maskRectangle = newValue } }
  public var rightEdgePoints: [CVImageStereoDisplayMaskRectangle.EdgePoint] = []
  public init(maskRectangle: CVImageDisplayMaskRectangle, leftEdgePoints: [CVImageStereoDisplayMaskRectangle.EdgePoint], rightEdgePoints: [CVImageStereoDisplayMaskRectangle.EdgePoint]) { self.maskRectangle = maskRectangle; self.leftEdgePoints = leftEdgePoints; self.rightEdgePoints = rightEdgePoints }
  init() {}
}
extension CVImageStereoDisplayMaskRectangle { public struct EdgePoint: @unchecked Sendable {
  public var x: UInt16 = 0
  public var y: UInt16 = 0
  public init(x: UInt16, y: UInt16) { self.x = x; self.y = y }
  init() {}
} }
public struct CVImageChromaField: @unchecked Sendable {
  private var _fieldLocation: CVImageChromaField.FieldLocation?; public var fieldLocation: CVImageChromaField.FieldLocation { get { _fieldLocation ?? _missing() } set { _fieldLocation = newValue } }
  init() {}
}
extension CVImageChromaField { public enum ChromaSubsampling: Sendable {
} }
extension CVImageChromaField { public enum FieldLocation: Sendable {
  case interlaced(top: CVImageChromaField.SampleLocation, bottom: CVImageChromaField.SampleLocation)
  case progressive(CVImageChromaField.SampleLocation)
} }
extension CVImageChromaField { public enum SampleLocation: Sendable {
  case bottom
  case bottomLeft
  case center
  case dv420
  case left
  case top
  case topLeft
} }
public enum CVImageColorPrimaries: Sendable {
  case dci_P3
  case ebu_3213
  case itu_R_2020
  case itu_R_709_2
  case p22
  case p3_D65
  case smpte_C
}
public enum CVImageTransferFunction: Sendable {
  case itu_R_2020
  case itu_R_2100_HLG
  case itu_R_709_2
  case linear
  case sRGB
  case smpte_240M_1995
  case smpte_ST_2084_PQ
  case smpte_ST_428_1
  case useGamma
}
public enum CVImageLogTransferFunction: Sendable {
  case appleLog
  case appleLog2
}
public enum CVImageYCbCrMatrix: Sendable {
  case itu_R_2020
  case itu_R_601_4
  case itu_R_709_2
  case smpte_240M_1995
}
public enum CVImageAlphaChannelMode: Sendable {
  case premultipliedAlpha
  case straightAlpha
}
public enum CVImageFieldDetail: Sendable {
  case spatialFirstLineEarly
  case spatialFirstLineLate
  case temporalBottomFirst
  case temporalTopFirst
}
public protocol CVPixelBufferRepresentable {
  var creationAttributes: CVPixelBufferCreationAttributes { get }
  var extendedPixels: CVPixelBufferPadding { get }
  var isPlanar: Bool { get }
  var pixelFormatType: CVPixelFormatType { get }
  var planeCount: Int { get }
  var planeProperties: [CVPixelBufferPlaneProperties] { get }
  var size: CVImageSize { get }
  @discardableResult func accessUnsafeRawPlaneBytes<R>(_ a: @escaping ([(properties: CVPixelBufferPlaneProperties, bytes: UnsafeRawBufferPointer)]) throws -> R) rethrows -> R
  func isCompatibleWith(_ a: CVPixelBufferAttributes) -> Bool
  func isCompatibleWith(_ a: CVPixelBufferCreationAttributes) -> Bool
}
extension CVPixelBufferRepresentable {
  public var isPlanar: Bool { false }
  public var planeCount: Int { 0 }
  public var planeProperties: [CVPixelBufferPlaneProperties] { [] }
  public func isCompatibleWith(_ a: CVPixelBufferAttributes) -> Bool { false }
  public func isCompatibleWith(_ a: CVPixelBufferCreationAttributes) -> Bool { false }
}
public enum CVPixelBufferAttachmentKeyDefinitions: Sendable {
}
open class CVReadOnlyPixelBuffer: NSObject, @unchecked Sendable {
  public convenience init(_ a: CVMutablePixelBuffer) { self.init() }
}
public struct CVMutablePixelBuffer: @unchecked Sendable {
  public init(_ a: CVPixelBufferCreationAttributes) throws {  }
  init() {}
  @discardableResult public func accessUnsafeMutableRawPlaneBytes<R>(_ a: @escaping ([(properties: CVPixelBufferPlaneProperties, bytes: UnsafeMutableRawBufferPointer)]) throws -> R) rethrows -> R { _missing("accessUnsafeMutableRawPlaneBytes") }
  public func fillExtendedPixels() -> Bool { _idle(); return false }
}
extension CVMutablePixelBuffer { open class Pool: NSObject, @unchecked Sendable {
  private var _pixelBufferAttributes: CVPixelBufferCreationAttributes?; open var pixelBufferAttributes: CVPixelBufferCreationAttributes { get { if let it = _pixelBufferAttributes { return it }; let it: CVPixelBufferCreationAttributes = CVPixelBufferCreationAttributes(); _pixelBufferAttributes = it; return it } set { _pixelBufferAttributes = newValue } }
  public convenience init(pixelBufferAttributes: CVPixelBufferCreationAttributes, configuration: CVMutablePixelBuffer.Pool.Configuration) throws { self.init(); self.pixelBufferAttributes = pixelBufferAttributes }
  public convenience init(unsafePool: CVPixelBufferPool) { self.init() }
  open func flush(agedOutOnly: Bool) { _idle() }
  open func makeMutablePixelBuffer(_ a: CVMutablePixelBuffer.Pool.AllocationAttributes) throws -> CVMutablePixelBuffer { throw _unavailable() }
} }
extension CVMutablePixelBuffer.Pool { public struct AllocationAttributes: @unchecked Sendable {
  public var allocationThreshold: Int? = nil
  public init(allocationThreshold: Int? = nil) { self.allocationThreshold = allocationThreshold }
  init() {}
} }
extension CVMutablePixelBuffer.Pool { public struct Configuration: @unchecked Sendable {
  public var ageOutDuration: TimeInterval = 0
  public var minimumBufferCount: Int = 0
  public init(ageOutDuration: TimeInterval, minimumBufferCount: Int) { self.ageOutDuration = ageOutDuration; self.minimumBufferCount = minimumBufferCount }
  init() {}
} }
public struct CVPixelBufferAttributes: @unchecked Sendable {
  public var pixelFormatTypes: [CVPixelFormatType]? = nil
  public var rawAttributes: [String : any Sendable] = [:]
  public init(_ a: CVPixelBufferCreationAttributes) {  }
  public init?(merging: [CVPixelBufferAttributes]) {  }
  public init(pixelFormatTypes: [CVPixelFormatType]? = nil, size: CVImageSize? = nil, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) { self.pixelFormatTypes = pixelFormatTypes }
  public init(rawAttributes: [String : any Sendable]) { self.rawAttributes = rawAttributes }
  init() {}
}
public struct CVPixelBufferCreationAttributes: @unchecked Sendable {
  public var backing: CVPixelBufferCreationAttributes.Backing = .ioSurface
  public var bytesPerRowAlignment: Int? = nil
  private var _compatibility: CVPixelFormatDescription.Compatibility?; public var compatibility: CVPixelFormatDescription.Compatibility { get { _compatibility ?? CVPixelFormatDescription.Compatibility() } set { _compatibility = newValue } }
  public var extendedPixels: CVPixelBufferPadding? = nil
  private var _pixelFormatType: CVPixelFormatType?; public var pixelFormatType: CVPixelFormatType { get { _pixelFormatType ?? CVPixelFormatType() } set { _pixelFormatType = newValue } }
  public var planeAlignment: Int? = nil
  private var _size: CVImageSize?; public var size: CVImageSize { get { _size ?? CVImageSize() } set { _size = newValue } }
  public init?(_ a: CVPixelBufferAttributes) {  }
  public init(pixelFormatType: CVPixelFormatType, size: CVImageSize, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) { self.pixelFormatType = pixelFormatType; self.size = size; self.compatibility = compatibility; self.bytesPerRowAlignment = bytesPerRowAlignment; self.planeAlignment = planeAlignment; self.extendedPixels = extendedPixels }
  init() {}
}
extension CVPixelBufferCreationAttributes { public enum Backing: Sendable {
  case ioSurface
  case ioSurfaceWithProperties([String : any Sendable])
  case memory
} }
public struct CVPixelBufferPadding: @unchecked Sendable {
  private var _which = ""
  public var bottom: Int = 0
  public var left: Int = 0
  public var right: Int = 0
  public var top: Int = 0
  public static var zero: CVPixelBufferPadding { var it = CVPixelBufferPadding(); it._which = "zero"; return it }
  public init(left: Int, right: Int, top: Int, bottom: Int) { self.left = left; self.right = right; self.top = top; self.bottom = bottom }
  init() {}
}
public struct CVPixelBufferPlaneProperties: @unchecked Sendable {
  public var bytesPerRow: Int = 0
  private var _size: CVImageSize?; public var size: CVImageSize { get { _size ?? CVImageSize() } set { _size = newValue } }
  public init(size: CVImageSize, bytesPerRow: Int) { self.size = size; self.bytesPerRow = bytesPerRow }
  init() {}
}
public struct CVProResRawMetadata: @unchecked Sendable {
  public var blackLevel: Int32 = 0
  private var _colorMatrix: InlineArray<9, Float32>?; public var colorMatrix: InlineArray<9, Float32> { get { _colorMatrix ?? _missing() } set { _colorMatrix = newValue } }
  public var extensions: Data? = nil
  private var _gainFactor: Float32?; public var gainFactor: Float32 { get { _gainFactor ?? _missing() } set { _gainFactor = newValue } }
  private var _recommendedCrop: CVProResRawMetadata.RecommendedCrop?; public var recommendedCrop: CVProResRawMetadata.RecommendedCrop { get { _recommendedCrop ?? CVProResRawMetadata.RecommendedCrop() } set { _recommendedCrop = newValue } }
  private var _senselSitingOffsets: CVSenselSitingOffsets?; public var senselSitingOffsets: CVSenselSitingOffsets { get { _senselSitingOffsets ?? CVSenselSitingOffsets() } set { _senselSitingOffsets = newValue } }
  private var _whiteBalanceBlueFactor: Float32?; public var whiteBalanceBlueFactor: Float32 { get { _whiteBalanceBlueFactor ?? _missing() } set { _whiteBalanceBlueFactor = newValue } }
  public var whiteBalanceCCT: Float32? = nil
  private var _whiteBalanceRedFactor: Float32?; public var whiteBalanceRedFactor: Float32 { get { _whiteBalanceRedFactor ?? _missing() } set { _whiteBalanceRedFactor = newValue } }
  public var whiteLevel: Int32 = 0
  public init(senselSitingOffsets: CVSenselSitingOffsets, blackLevel: Int32, whiteLevel: Int32, whiteBalanceCCT: Float32? = nil, whiteBalanceRedFactor: Float32, whiteBalanceBlueFactor: Float32, colorMatrix: InlineArray<9, Float32>, gainFactor: Float32, recommendedCrop: CVProResRawMetadata.RecommendedCrop, extensions: Data? = nil) { self.senselSitingOffsets = senselSitingOffsets; self.blackLevel = blackLevel; self.whiteLevel = whiteLevel; self.whiteBalanceCCT = whiteBalanceCCT; self.whiteBalanceRedFactor = whiteBalanceRedFactor; self.whiteBalanceBlueFactor = whiteBalanceBlueFactor; self.colorMatrix = colorMatrix; self.gainFactor = gainFactor; self.recommendedCrop = recommendedCrop; self.extensions = extensions }
  init() {}
}
extension CVProResRawMetadata { public struct RecommendedCrop: @unchecked Sendable {
  private var _which = ""
  private var _pixelsToDiscardAtEndOfEachRow: Float32?; public var pixelsToDiscardAtEndOfEachRow: Float32 { get { _pixelsToDiscardAtEndOfEachRow ?? _missing() } set { _pixelsToDiscardAtEndOfEachRow = newValue } }
  private var _pixelsToDiscardAtStartOfEachRow: Float32?; public var pixelsToDiscardAtStartOfEachRow: Float32 { get { _pixelsToDiscardAtStartOfEachRow ?? _missing() } set { _pixelsToDiscardAtStartOfEachRow = newValue } }
  private var _rowsOfPixelsToDiscardAtBottom: Float32?; public var rowsOfPixelsToDiscardAtBottom: Float32 { get { _rowsOfPixelsToDiscardAtBottom ?? _missing() } set { _rowsOfPixelsToDiscardAtBottom = newValue } }
  private var _rowsOfPixelsToDiscardAtTop: Float32?; public var rowsOfPixelsToDiscardAtTop: Float32 { get { _rowsOfPixelsToDiscardAtTop ?? _missing() } set { _rowsOfPixelsToDiscardAtTop = newValue } }
  public static var zero: CVProResRawMetadata.RecommendedCrop { var it = RecommendedCrop(); it._which = "zero"; return it }
  public init(pixelsToDiscardAtStartOfEachRow: Float32, pixelsToDiscardAtEndOfEachRow: Float32, rowsOfPixelsToDiscardAtTop: Float32, rowsOfPixelsToDiscardAtBottom: Float32) { self.pixelsToDiscardAtStartOfEachRow = pixelsToDiscardAtStartOfEachRow; self.pixelsToDiscardAtEndOfEachRow = pixelsToDiscardAtEndOfEachRow; self.rowsOfPixelsToDiscardAtTop = rowsOfPixelsToDiscardAtTop; self.rowsOfPixelsToDiscardAtBottom = rowsOfPixelsToDiscardAtBottom }
  init() {}
} }
public struct CVPlanarComponentInfo: @unchecked Sendable {
  public var offset: Int32 = 0
  public var rowBytes: UInt32 = 0
  public init() {  }
  public init(offset: Int32, rowBytes: UInt32) { self.offset = offset; self.rowBytes = rowBytes }
}
public struct CVPlanarPixelBufferInfo: @unchecked Sendable {
  private var _componentInfo: CVPlanarComponentInfo?; public var componentInfo: CVPlanarComponentInfo { get { _componentInfo ?? CVPlanarComponentInfo() } set { _componentInfo = newValue } }
  public init() {  }
  public init(componentInfo: CVPlanarComponentInfo) { self.componentInfo = componentInfo }
}
public struct CVPlanarPixelBufferInfo_YCbCrPlanar: @unchecked Sendable {
  private var _componentInfoCb: CVPlanarComponentInfo?; public var componentInfoCb: CVPlanarComponentInfo { get { _componentInfoCb ?? CVPlanarComponentInfo() } set { _componentInfoCb = newValue } }
  private var _componentInfoCr: CVPlanarComponentInfo?; public var componentInfoCr: CVPlanarComponentInfo { get { _componentInfoCr ?? CVPlanarComponentInfo() } set { _componentInfoCr = newValue } }
  private var _componentInfoY: CVPlanarComponentInfo?; public var componentInfoY: CVPlanarComponentInfo { get { _componentInfoY ?? CVPlanarComponentInfo() } set { _componentInfoY = newValue } }
  public init() {  }
  public init(componentInfoY: CVPlanarComponentInfo, componentInfoCb: CVPlanarComponentInfo, componentInfoCr: CVPlanarComponentInfo) { self.componentInfoY = componentInfoY; self.componentInfoCb = componentInfoCb; self.componentInfoCr = componentInfoCr }
}
public struct CVPlanarPixelBufferInfo_YCbCrBiPlanar: @unchecked Sendable {
  private var _componentInfoCbCr: CVPlanarComponentInfo?; public var componentInfoCbCr: CVPlanarComponentInfo { get { _componentInfoCbCr ?? CVPlanarComponentInfo() } set { _componentInfoCbCr = newValue } }
  private var _componentInfoY: CVPlanarComponentInfo?; public var componentInfoY: CVPlanarComponentInfo { get { _componentInfoY ?? CVPlanarComponentInfo() } set { _componentInfoY = newValue } }
  public init() {  }
  public init(componentInfoY: CVPlanarComponentInfo, componentInfoCbCr: CVPlanarComponentInfo) { self.componentInfoY = componentInfoY; self.componentInfoCbCr = componentInfoCbCr }
}
public struct CVPixelFormatDescription: @unchecked Sendable {
  public var componentRange: CVPixelFormatDescription.ComponentRange? = nil
  private var _components: CVPixelFormatDescription.Components?; public var components: CVPixelFormatDescription.Components { get { _components ?? CVPixelFormatDescription.Components() } set { _components = newValue } }
  public var name: String = ""
  private var _pixelFormatType: CVPixelFormatType?; public var pixelFormatType: CVPixelFormatType { get { _pixelFormatType ?? CVPixelFormatType() } set { _pixelFormatType = newValue } }
  private var _planeConfiguration: CVPixelFormatDescription.PlaneConfiguration?; public var planeConfiguration: CVPixelFormatDescription.PlaneConfiguration { get { _planeConfiguration ?? _missing() } set { _planeConfiguration = newValue } }
  public init(pixelFormatType: CVPixelFormatType, name: String, components: CVPixelFormatDescription.Components, componentRange: CVPixelFormatDescription.ComponentRange? = nil, planeConfiguration: CVPixelFormatDescription.PlaneConfiguration) { self.pixelFormatType = pixelFormatType; self.name = name; self.components = components; self.componentRange = componentRange; self.planeConfiguration = planeConfiguration }
  init() {}
}
extension CVPixelFormatDescription { open class Registry: NSObject, @unchecked Sendable {
  open var formatDescriptions: [CVPixelFormatDescription] = []
  public static let shared: CVPixelFormatDescription.Registry = Registry()
  open func register(_ a: CVPixelFormatDescription) { _idle() }
} }
extension CVPixelFormatDescription { public struct Compatibility: @unchecked Sendable {
  private var _which = ""
  public static var cgBitmapContext: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "cgBitmapContext"; return it }
  public static var cgImage: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "cgImage"; return it }
  public static var ioSurfaceCoreAnimation: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "ioSurfaceCoreAnimation"; return it }
  public static var metalTexture: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "metalTexture"; return it }
  init() {}
} }
extension CVPixelFormatDescription { public struct Components: @unchecked Sendable {
  private var _which = ""
  public static var alpha: CVPixelFormatDescription.Components { var it = Components(); it._which = "alpha"; return it }
  public static var grayscale: CVPixelFormatDescription.Components { var it = Components(); it._which = "grayscale"; return it }
  public static var rgb: CVPixelFormatDescription.Components { var it = Components(); it._which = "rgb"; return it }
  public static var senselArray: CVPixelFormatDescription.Components { var it = Components(); it._which = "senselArray"; return it }
  public static var yCbCr: CVPixelFormatDescription.Components { var it = Components(); it._which = "yCbCr"; return it }
  init() {}
} }
extension CVPixelFormatDescription { public struct Dimensions: @unchecked Sendable {
  public var horizontal: Int = 0
  public var vertical: Int = 0
  public init(horizontal: Int, vertical: Int) { self.horizontal = horizontal; self.vertical = vertical }
  init() {}
} }
extension CVPixelFormatDescription { public struct PixelLayout: @unchecked Sendable {
  public var bitsPerBlock: Int = 0
  public var bitsPerComponent: Int? = nil
  public var blackBlock: Data? = nil
  private var _blockAlignment: CVPixelFormatDescription.Dimensions?; public var blockAlignment: CVPixelFormatDescription.Dimensions { get { _blockAlignment ?? CVPixelFormatDescription.Dimensions() } set { _blockAlignment = newValue } }
  private var _blockSize: CVImageSize?; public var blockSize: CVImageSize { get { _blockSize ?? CVImageSize() } set { _blockSize = newValue } }
  public var cgBitmapInfo: CGBitmapInfo? = nil
  public var fillExtendedPixels: ((inout CVMutablePixelBuffer) -> Void)? = nil
  private var _subsampling: CVPixelFormatDescription.Dimensions?; public var subsampling: CVPixelFormatDescription.Dimensions { get { _subsampling ?? CVPixelFormatDescription.Dimensions() } set { _subsampling = newValue } }
  public init(blockSize: CVImageSize, bitsPerBlock: Int, bitsPerComponent: Int? = nil, blockAlignment: CVPixelFormatDescription.Dimensions, subsampling: CVPixelFormatDescription.Dimensions, blackBlock: Data? = nil, fillExtendedPixels: ((inout CVMutablePixelBuffer) -> Void)? = nil, cgBitmapInfo: CGBitmapInfo? = nil) { self.blockSize = blockSize; self.bitsPerBlock = bitsPerBlock; self.bitsPerComponent = bitsPerComponent; self.blockAlignment = blockAlignment; self.subsampling = subsampling; self.blackBlock = blackBlock; self.fillExtendedPixels = fillExtendedPixels; self.cgBitmapInfo = cgBitmapInfo }
  init() {}
} }
extension CVPixelFormatDescription { public enum ComponentRange: Sendable {
  case full
  case video
  case wide
} }
extension CVPixelFormatDescription { public enum PlaneConfiguration: Sendable {
  case nonPlanar(CVPixelFormatDescription.PixelLayout)
  case planar([CVPixelFormatDescription.PixelLayout])
} }
public struct CVFillExtendedPixelsCallBackData: @unchecked Sendable {
  public var refCon: UnsafeMutableRawPointer? = nil
  private var _version: CFIndex?; public var version: CFIndex { get { _version ?? _missing() } set { _version = newValue } }
  public init() {  }
}
public struct CVPixelFormatType: @unchecked Sendable {
  public var isCompressionAvailable: Bool = false
  init() {}
}
public struct CVSenselSitingOffsets: @unchecked Sendable {
  private var _which = ""
  private var _alpha: CVSenselSitingOffsets.Offset?; public var alpha: CVSenselSitingOffsets.Offset { get { _alpha ?? CVSenselSitingOffsets.Offset() } set { _alpha = newValue } }
  private var _blue: CVSenselSitingOffsets.Offset?; public var blue: CVSenselSitingOffsets.Offset { get { _blue ?? CVSenselSitingOffsets.Offset() } set { _blue = newValue } }
  private var _green: CVSenselSitingOffsets.Offset?; public var green: CVSenselSitingOffsets.Offset { get { _green ?? CVSenselSitingOffsets.Offset() } set { _green = newValue } }
  private var _red: CVSenselSitingOffsets.Offset?; public var red: CVSenselSitingOffsets.Offset { get { _red ?? CVSenselSitingOffsets.Offset() } set { _red = newValue } }
  public static var zero: CVSenselSitingOffsets { var it = CVSenselSitingOffsets(); it._which = "zero"; return it }
  public init(red: CVSenselSitingOffsets.Offset, green: CVSenselSitingOffsets.Offset, blue: CVSenselSitingOffsets.Offset, alpha: CVSenselSitingOffsets.Offset) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha }
  init() {}
}
extension CVSenselSitingOffsets { public struct Offset: @unchecked Sendable {
  private var _which = ""
  private var _horizontal: Float32?; public var horizontal: Float32 { get { _horizontal ?? _missing() } set { _horizontal = newValue } }
  private var _vertical: Float32?; public var vertical: Float32 { get { _vertical ?? _missing() } set { _vertical = newValue } }
  public static var zero: CVSenselSitingOffsets.Offset { var it = Offset(); it._which = "zero"; return it }
  public init(horizontal: Float32, vertical: Float32) { self.horizontal = horizontal; self.vertical = vertical }
  init() {}
} }
public enum CVSenselArrayPattern: Sendable {
  case bayerBGGR
  case bayerGBRG
  case bayerGRBG
  case bayerRGGB
}
extension CVTime {
}
public struct CVTimeStamp: @unchecked Sendable {
  public var flags: UInt64 = 0
  public var hostTime: UInt64 = 0
  public var rateScalar: Double = 0
  public var reserved: UInt64 = 0
  private var _smpteTime: CVSMPTETime?; public var smpteTime: CVSMPTETime { get { _smpteTime ?? CVSMPTETime() } set { _smpteTime = newValue } }
  public var version: UInt32 = 0
  public var videoRefreshPeriod: Int64 = 0
  public var videoTime: Int64 = 0
  public var videoTimeScale: Int32 = 0
  public var flagOptions: CVTimeStampFlags = []
  public init() {  }
  public init(version: UInt32, videoTimeScale: Int32, videoTime: Int64, hostTime: UInt64, rateScalar: Double, videoRefreshPeriod: Int64, smpteTime: CVSMPTETime, flags: UInt64, reserved: UInt64) { self.version = version; self.videoTimeScale = videoTimeScale; self.videoTime = videoTime; self.hostTime = hostTime; self.rateScalar = rateScalar; self.videoRefreshPeriod = videoRefreshPeriod; self.smpteTime = smpteTime; self.flags = flags; self.reserved = reserved }
  public init(videoTime: CVTime? = nil, hostTime: UInt64? = nil, rateScaler: Double? = nil, videoRefreshPeriod: Int64? = nil, smpteTime: CVSMPTETime? = nil, topField: Bool, bottomField: Bool) {  }
}
public struct CVSMPTETime: @unchecked Sendable {
  public var counter: UInt32 = 0
  public var flags: UInt32 = 0
  public var frames: Int16 = 0
  public var hours: Int16 = 0
  public var minutes: Int16 = 0
  public var seconds: Int16 = 0
  public var subframeDivisor: Int16 = 0
  public var subframes: Int16 = 0
  public var type: UInt32 = 0
  public var flagOptions: CVSMPTETimeFlags = []
  public var typeOptions: CVSMPTETimeType = .type24
  public init() {  }
  public init(subframes: Int16, subframeDivisor: Int16, counter: UInt32, type: UInt32, flags: UInt32, hours: Int16, minutes: Int16, seconds: Int16, frames: Int16) { self.subframes = subframes; self.subframeDivisor = subframeDivisor; self.counter = counter; self.type = type; self.flags = flags; self.hours = hours; self.minutes = minutes; self.seconds = seconds; self.frames = frames }
  public init(subframes: Int16, subframeDivisor: Int16, counter: UInt32, type: CVSMPTETimeType, flags: CVSMPTETimeFlags, hours: Int16, minutes: Int16, seconds: Int16, frames: Int16) { self.subframes = subframes; self.subframeDivisor = subframeDivisor; self.counter = counter; self.hours = hours; self.minutes = minutes; self.seconds = seconds; self.frames = frames }
}
public enum CVSMPTETimeType: UInt32, Sendable {
  case type24
  case type25
  case type2997
  case type2997Drop
  case type30
  case type30Drop
  case type5994
  case type60
}
public struct CVSMPTETimeFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let running = CVSMPTETimeFlags(rawValue: 1 << 0)
  public static let valid = CVSMPTETimeFlags(rawValue: 1 << 1)
}
extension CVTimeFlags {
}
public struct CVTimeStampFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt64
  public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let bottomField = CVTimeStampFlags(rawValue: 1 << 0)
  public static let hostTimeValid = CVTimeStampFlags(rawValue: 1 << 1)
  public static let isInterlaced = CVTimeStampFlags(rawValue: 1 << 2)
  public static let rateScalarValid = CVTimeStampFlags(rawValue: 1 << 3)
  public static let smpteTimeValid = CVTimeStampFlags(rawValue: 1 << 4)
  public static let topField = CVTimeStampFlags(rawValue: 1 << 5)
  public static let videoHostTimeValid = CVTimeStampFlags(rawValue: 1 << 6)
  public static let videoRefreshPeriodValid = CVTimeStampFlags(rawValue: 1 << 7)
  public static let videoTimeValid = CVTimeStampFlags(rawValue: 1 << 8)
}
open class CVDisplayLink: NSObject, @unchecked Sendable {
}
open class CVMetalBufferCache: NSObject, @unchecked Sendable {
}
open class CVOpenGLTextureCache: NSObject, @unchecked Sendable {
}
open class CVOpenGLBufferPool: NSObject, @unchecked Sendable {
}
open class CVOpenGLESTextureCache: NSObject, @unchecked Sendable {
}
public struct CVError: Hashable, Swift.Error, @unchecked Sendable {
  public var errorDescription: String? { nil }
}
public func CVImageBufferCreateColorSpaceFromAttachments(_ a: CFDictionary) -> Unmanaged<CGColorSpace>? { _idle(); return nil }
public func CVColorPrimariesGetIntegerCodePointForString(_ a: CFString?) -> Int32 { _idle(); return 0 }
public func CVColorPrimariesGetStringForIntegerCodePoint(_ a: Int32) -> Unmanaged<CFString>? { _idle(); return nil }
public func CVTransferFunctionGetIntegerCodePointForString(_ a: CFString?) -> Int32 { _idle(); return 0 }
public func CVTransferFunctionGetStringForIntegerCodePoint(_ a: Int32) -> Unmanaged<CFString>? { _idle(); return nil }
public func CVYCbCrMatrixGetIntegerCodePointForString(_ a: CFString?) -> Int32 { _idle(); return 0 }
public func CVYCbCrMatrixGetStringForIntegerCodePoint(_ a: Int32) -> Unmanaged<CFString>? { _idle(); return nil }
nonisolated(unsafe) public let kCVImageBufferPreferredCleanApertureKey: CFString = "kCVImageBufferPreferredCleanApertureKey"
nonisolated(unsafe) public let kCVImageBufferFieldCountKey: CFString = "kCVImageBufferFieldCountKey"
nonisolated(unsafe) public let kCVImageBufferFieldDetailKey: CFString = "kCVImageBufferFieldDetailKey"
nonisolated(unsafe) public let kCVImageBufferChromaLocationTopFieldKey: CFString = "kCVImageBufferChromaLocationTopFieldKey"
nonisolated(unsafe) public let kCVImageBufferChromaLocationBottomFieldKey: CFString = "kCVImageBufferChromaLocationBottomFieldKey"
nonisolated(unsafe) public let kCVImageBufferChromaSubsamplingKey: CFString = "kCVImageBufferChromaSubsamplingKey"
nonisolated(unsafe) public let kCVImageBufferAlphaChannelIsOpaque: CFString = "kCVImageBufferAlphaChannelIsOpaque"
nonisolated(unsafe) public let kCVImageBufferContentLightLevelInfoKey: CFString = "kCVImageBufferContentLightLevelInfoKey"
nonisolated(unsafe) public let kCVImageBufferMasteringDisplayColorVolumeKey: CFString = "kCVImageBufferMasteringDisplayColorVolumeKey"
nonisolated(unsafe) public let kCVImageBufferPostDecodeProcessingFrameMetadataKey: CFString = "kCVImageBufferPostDecodeProcessingFrameMetadataKey"
nonisolated(unsafe) public let kCVImageBufferPostDecodeProcessingSequenceMetadataKey: CFString = "kCVImageBufferPostDecodeProcessingSequenceMetadataKey"
nonisolated(unsafe) public let kCVImageBufferSceneIlluminationKey: CFString = "kCVImageBufferSceneIlluminationKey"
nonisolated(unsafe) public let kCVImageBufferHorizontalDisparityAdjustmentKey: CFString = "kCVImageBufferHorizontalDisparityAdjustmentKey"
nonisolated(unsafe) public let kCVImageBufferFieldDetailTemporalTopFirst: CFString = "kCVImageBufferFieldDetailTemporalTopFirst"
nonisolated(unsafe) public let kCVImageBufferFieldDetailTemporalBottomFirst: CFString = "kCVImageBufferFieldDetailTemporalBottomFirst"
nonisolated(unsafe) public let kCVImageBufferFieldDetailSpatialFirstLineEarly: CFString = "kCVImageBufferFieldDetailSpatialFirstLineEarly"
nonisolated(unsafe) public let kCVImageBufferFieldDetailSpatialFirstLineLate: CFString = "kCVImageBufferFieldDetailSpatialFirstLineLate"
nonisolated(unsafe) public let kCVImageBufferYCbCrMatrix_P3_D65: CFString = "kCVImageBufferYCbCrMatrix_P3_D65"
nonisolated(unsafe) public let kCVImageBufferYCbCrMatrix_DCI_P3: CFString = "kCVImageBufferYCbCrMatrix_DCI_P3"
nonisolated(unsafe) public let kCVImageBufferLogTransferFunction_AppleLog2: CFString = "kCVImageBufferLogTransferFunction_AppleLog2"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_Left: CFString = "kCVImageBufferChromaLocation_Left"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_Center: CFString = "kCVImageBufferChromaLocation_Center"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_TopLeft: CFString = "kCVImageBufferChromaLocation_TopLeft"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_Top: CFString = "kCVImageBufferChromaLocation_Top"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_BottomLeft: CFString = "kCVImageBufferChromaLocation_BottomLeft"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_Bottom: CFString = "kCVImageBufferChromaLocation_Bottom"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_DV420: CFString = "kCVImageBufferChromaLocation_DV420"
nonisolated(unsafe) public let kCVImageBufferChromaSubsampling_420: CFString = "kCVImageBufferChromaSubsampling_420"
nonisolated(unsafe) public let kCVImageBufferChromaSubsampling_422: CFString = "kCVImageBufferChromaSubsampling_422"
nonisolated(unsafe) public let kCVImageBufferChromaSubsampling_411: CFString = "kCVImageBufferChromaSubsampling_411"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_LeftEdgePointsKey: CFString = "kCVImageBufferDisplayMaskRectangle_LeftEdgePointsKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_RectangleHeightKey: CFString = "kCVImageBufferDisplayMaskRectangle_RectangleHeightKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_RectangleLeftKey: CFString = "kCVImageBufferDisplayMaskRectangle_RectangleLeftKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_RectangleTopKey: CFString = "kCVImageBufferDisplayMaskRectangle_RectangleTopKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_RectangleWidthKey: CFString = "kCVImageBufferDisplayMaskRectangle_RectangleWidthKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_ReferenceRasterHeightKey: CFString = "kCVImageBufferDisplayMaskRectangle_ReferenceRasterHeightKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_ReferenceRasterWidthKey: CFString = "kCVImageBufferDisplayMaskRectangle_ReferenceRasterWidthKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_RightEdgePointsKey: CFString = "kCVImageBufferDisplayMaskRectangle_RightEdgePointsKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangleKey: CFString = "kCVImageBufferDisplayMaskRectangleKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangleStereoLeftKey: CFString = "kCVImageBufferDisplayMaskRectangleStereoLeftKey"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangleStereoRightKey: CFString = "kCVImageBufferDisplayMaskRectangleStereoRightKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceCoreAnimationCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceCoreAnimationCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceOpenGLFBOCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceOpenGLFBOCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceOpenGLESFBOCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceOpenGLESFBOCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceOpenGLTextureCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceOpenGLTextureCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceOpenGLESTextureCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceOpenGLESTextureCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferOpenGLTextureCacheCompatibilityKey: CFString = "kCVPixelBufferOpenGLTextureCacheCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfacePurgeableKey: CFString = "kCVPixelBufferIOSurfacePurgeableKey"
public func CVPixelBufferPoolGetTypeID() -> CFTypeID { _missing("CVPixelBufferPoolGetTypeID") }
nonisolated(unsafe) public let kCVPixelBufferPoolFreeBufferNotification: CFString = "kCVPixelBufferPoolFreeBufferNotification"
public func CVPixelFormatDescriptionArrayCreateWithAllPixelFormatTypes(_ a: CFAllocator?) -> CFArray? { _idle(); return nil }
nonisolated(unsafe) public let kCVPixelFormatComponentRange: CFString = "kCVPixelFormatComponentRange"
nonisolated(unsafe) public let kCVPixelFormatComponentRange_FullRange: CFString = "kCVPixelFormatComponentRange_FullRange"
nonisolated(unsafe) public let kCVPixelFormatComponentRange_VideoRange: CFString = "kCVPixelFormatComponentRange_VideoRange"
nonisolated(unsafe) public let kCVPixelFormatComponentRange_WideRange: CFString = "kCVPixelFormatComponentRange_WideRange"
nonisolated(unsafe) public let kCVPixelFormatContainsRGB: CFString = "kCVPixelFormatContainsRGB"
nonisolated(unsafe) public let kCVPixelFormatContainsYCbCr: CFString = "kCVPixelFormatContainsYCbCr"
nonisolated(unsafe) public let kCVPixelFormatName: CFString = "kCVPixelFormatName"
nonisolated(unsafe) public let kCVPixelFormatConstant: CFString = "kCVPixelFormatConstant"
nonisolated(unsafe) public let kCVPixelFormatCodecType: CFString = "kCVPixelFormatCodecType"
nonisolated(unsafe) public let kCVPixelFormatFourCC: CFString = "kCVPixelFormatFourCC"
nonisolated(unsafe) public let kCVPixelFormatContainsAlpha: CFString = "kCVPixelFormatContainsAlpha"
nonisolated(unsafe) public let kCVPixelFormatPlanes: CFString = "kCVPixelFormatPlanes"
nonisolated(unsafe) public let kCVPixelFormatBlockWidth: CFString = "kCVPixelFormatBlockWidth"
nonisolated(unsafe) public let kCVPixelFormatBlockHeight: CFString = "kCVPixelFormatBlockHeight"
nonisolated(unsafe) public let kCVPixelFormatBitsPerBlock: CFString = "kCVPixelFormatBitsPerBlock"
nonisolated(unsafe) public let kCVPixelFormatBlockHorizontalAlignment: CFString = "kCVPixelFormatBlockHorizontalAlignment"
nonisolated(unsafe) public let kCVPixelFormatBlockVerticalAlignment: CFString = "kCVPixelFormatBlockVerticalAlignment"
nonisolated(unsafe) public let kCVPixelFormatBlackBlock: CFString = "kCVPixelFormatBlackBlock"
nonisolated(unsafe) public let kCVPixelFormatHorizontalSubsampling: CFString = "kCVPixelFormatHorizontalSubsampling"
nonisolated(unsafe) public let kCVPixelFormatVerticalSubsampling: CFString = "kCVPixelFormatVerticalSubsampling"
nonisolated(unsafe) public let kCVPixelFormatOpenGLFormat: CFString = "kCVPixelFormatOpenGLFormat"
nonisolated(unsafe) public let kCVPixelFormatOpenGLType: CFString = "kCVPixelFormatOpenGLType"
nonisolated(unsafe) public let kCVPixelFormatOpenGLInternalFormat: CFString = "kCVPixelFormatOpenGLInternalFormat"
nonisolated(unsafe) public let kCVPixelFormatCGBitmapInfo: CFString = "kCVPixelFormatCGBitmapInfo"
nonisolated(unsafe) public let kCVPixelFormatQDCompatibility: CFString = "kCVPixelFormatQDCompatibility"
nonisolated(unsafe) public let kCVPixelFormatCGBitmapContextCompatibility: CFString = "kCVPixelFormatCGBitmapContextCompatibility"
nonisolated(unsafe) public let kCVPixelFormatCGImageCompatibility: CFString = "kCVPixelFormatCGImageCompatibility"
nonisolated(unsafe) public let kCVPixelFormatOpenGLCompatibility: CFString = "kCVPixelFormatOpenGLCompatibility"
nonisolated(unsafe) public let kCVPixelFormatOpenGLESCompatibility: CFString = "kCVPixelFormatOpenGLESCompatibility"
nonisolated(unsafe) public let kCVPixelFormatFillExtendedPixelsCallback: CFString = "kCVPixelFormatFillExtendedPixelsCallback"
nonisolated(unsafe) public let kCVPixelFormatBitsPerComponent: CFString = "kCVPixelFormatBitsPerComponent"
// let kCVPixelFormatType_1Monochrome: OSType
// let kCVPixelFormatType_2Indexed: OSType
// let kCVPixelFormatType_4Indexed: OSType
// let kCVPixelFormatType_8Indexed: OSType
// let kCVPixelFormatType_1IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_2IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_4IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_8IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_16BE555: OSType
// let kCVPixelFormatType_16LE555: OSType
// let kCVPixelFormatType_16LE5551: OSType
// let kCVPixelFormatType_16BE565: OSType
// let kCVPixelFormatType_16LE565: OSType
// let kCVPixelFormatType_24RGB: OSType
// let kCVPixelFormatType_24BGR: OSType
// let kCVPixelFormatType_32ARGB: OSType
// let kCVPixelFormatType_32BGRA: OSType
// let kCVPixelFormatType_32ABGR: OSType
// let kCVPixelFormatType_32RGBA: OSType
// let kCVPixelFormatType_64ARGB: OSType
// let kCVPixelFormatType_48RGB: OSType
// let kCVPixelFormatType_32AlphaGray: OSType
// let kCVPixelFormatType_16Gray: OSType
// let kCVPixelFormatType_30RGB: OSType
// let kCVPixelFormatType_422YpCbCr8: OSType
// let kCVPixelFormatType_4444YpCbCrA8: OSType
// let kCVPixelFormatType_4444YpCbCrA8R: OSType
// let kCVPixelFormatType_4444AYpCbCr8: OSType
// let kCVPixelFormatType_4444AYpCbCr16: OSType
// let kCVPixelFormatType_444YpCbCr8: OSType
// let kCVPixelFormatType_422YpCbCr16: OSType
// let kCVPixelFormatType_422YpCbCr10: OSType
// let kCVPixelFormatType_444YpCbCr10: OSType
// let kCVPixelFormatType_420YpCbCr8Planar: OSType
// let kCVPixelFormatType_420YpCbCr8PlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr_4A_8BiPlanar: OSType
// let kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr8_yuvs: OSType
// let kCVPixelFormatType_422YpCbCr8FullRange: OSType
// let kCVPixelFormatType_OneComponent8: OSType
// let kCVPixelFormatType_TwoComponent8: OSType
// let kCVPixelFormatType_OneComponent16Half: OSType
// let kCVPixelFormatType_OneComponent32Float: OSType
// let kCVPixelFormatType_TwoComponent16Half: OSType
// let kCVPixelFormatType_TwoComponent32Float: OSType
// let kCVPixelFormatType_64RGBAHalf: OSType
// let kCVPixelFormatType_128RGBAFloat: OSType
// let kCVPixelFormatType_14Bayer_BGGR: OSType
// let kCVPixelFormatType_14Bayer_GBRG: OSType
// let kCVPixelFormatType_14Bayer_GRBG: OSType
// let kCVPixelFormatType_14Bayer_RGGB: OSType
// let kCVPixelFormatType_30RGBLEPackedWideGamut: OSType
// let kCVPixelFormatType_ARGB2101010LEPacked: OSType
// let kCVPixelFormatType_420YpCbCr10BiPlanarFullRange: OSType
// let kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange: OSType
// let kCVPixelFormatType_422YpCbCr10BiPlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange: OSType
// let kCVPixelFormatType_444YpCbCr10BiPlanarFullRange: OSType
// let kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange: OSType
// let kCVPixelFormatType_DepthFloat16: OSType
// let kCVPixelFormatType_DepthFloat32: OSType
// let kCVPixelFormatType_DisparityFloat16: OSType
// let kCVPixelFormatType_DisparityFloat32: OSType
// let kCVPixelFormatType_16VersatileBayer: OSType
// let kCVPixelFormatType_40ARGBLEWideGamut: OSType
// let kCVPixelFormatType_40ARGBLEWideGamutPremultiplied: OSType
// let kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar: OSType
// let kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange: OSType
// let kCVPixelFormatType_422YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_4444AYpCbCrFloat: OSType
// let kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange: OSType
// let kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar: OSType
// let kCVPixelFormatType_444YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_64RGBALE: OSType
// let kCVPixelFormatType_64RGBA_DownscaledProResRAW: OSType
// let kCVPixelFormatType_OneComponent10: OSType
// let kCVPixelFormatType_OneComponent12: OSType
// let kCVPixelFormatType_OneComponent16: OSType
// let kCVPixelFormatType_TwoComponent16: OSType
// let kCVPixelFormatType_30RGBLE_8A_BiPlanar: OSType
// let kCVPixelFormatType_30RGB_r210: OSType
// let kCVPixelFormatType_96VersatileBayerPacked12: OSType
// let kCVPixelFormatType_Lossless_30RGBLEPackedWideGamut: OSType
// let kCVPixelFormatType_Lossless_30RGBLE_8A_BiPlanar: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarFullRange: OSType
// let kCVPixelFormatType_Lossless_64RGBAHalf: OSType
// let kCVZeroTime: CVTime
// let kCVIndefiniteTime: CVTime
public func CVDisplayLinkGetTypeID() -> CFTypeID { _missing("CVDisplayLinkGetTypeID") }
public func CVMetalBufferCacheGetTypeID() -> CFTypeID { _missing("CVMetalBufferCacheGetTypeID") }
public func CVMetalBufferGetTypeID() -> CFTypeID { _missing("CVMetalBufferGetTypeID") }
nonisolated(unsafe) public let kCVMetalBufferCacheMaximumBufferAgeKey: CFString = "kCVMetalBufferCacheMaximumBufferAgeKey"
public func CVOpenGLTextureCacheGetTypeID() -> CFTypeID { _missing("CVOpenGLTextureCacheGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeKey: CFString = "kCVOpenGLTextureCacheChromaSamplingModeKey"
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeAutomatic: CFString = "kCVOpenGLTextureCacheChromaSamplingModeAutomatic"
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeHighestQuality: CFString = "kCVOpenGLTextureCacheChromaSamplingModeHighestQuality"
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeBestPerformance: CFString = "kCVOpenGLTextureCacheChromaSamplingModeBestPerformance"
public func CVOpenGLTextureGetTypeID() -> CFTypeID { _missing("CVOpenGLTextureGetTypeID") }
public func CVOpenGLBufferGetTypeID() -> CFTypeID { _missing("CVOpenGLBufferGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLBufferHeight: CFString = "kCVOpenGLBufferHeight"
nonisolated(unsafe) public let kCVOpenGLBufferInternalFormat: CFString = "kCVOpenGLBufferInternalFormat"
nonisolated(unsafe) public let kCVOpenGLBufferMaximumMipmapLevel: CFString = "kCVOpenGLBufferMaximumMipmapLevel"
nonisolated(unsafe) public let kCVOpenGLBufferTarget: CFString = "kCVOpenGLBufferTarget"
nonisolated(unsafe) public let kCVOpenGLBufferWidth: CFString = "kCVOpenGLBufferWidth"
public func CVOpenGLBufferPoolGetAttributes(_ a: CVOpenGLBufferPool) -> Unmanaged<CFDictionary>? { _idle(); return nil }
public func CVOpenGLBufferPoolGetOpenGLBufferAttributes(_ a: CVOpenGLBufferPool) -> Unmanaged<CFDictionary>? { _idle(); return nil }
public func CVOpenGLBufferPoolGetTypeID() -> CFTypeID { _missing("CVOpenGLBufferPoolGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLBufferPoolMaximumBufferAgeKey: CFString = "kCVOpenGLBufferPoolMaximumBufferAgeKey"
nonisolated(unsafe) public let kCVOpenGLBufferPoolMinimumBufferCountKey: CFString = "kCVOpenGLBufferPoolMinimumBufferCountKey"
public func CVOpenGLESTextureCacheGetTypeID() -> CFTypeID { _missing("CVOpenGLESTextureCacheGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLESTextureCacheMaximumTextureAgeKey: CFString = "kCVOpenGLESTextureCacheMaximumTextureAgeKey"
public func CVOpenGLESTextureGetTypeID() -> CFTypeID { _missing("CVOpenGLESTextureGetTypeID") }
// let kCVReturnAllocationFailed: CVReturn
// let kCVReturnError: CVReturn
// let kCVReturnInvalidArgument: CVReturn
// let kCVReturnSuccess: CVReturn
// let kCVReturnUnsupported: CVReturn
// let kCVReturnLast: CVReturn
// let kCVReturnFirst: CVReturn
// let kCVReturnInvalidPixelBufferAttributes: CVReturn
// let kCVReturnInvalidPixelFormat: CVReturn
// let kCVReturnInvalidSize: CVReturn
// let kCVReturnPixelBufferNotMetalCompatible: CVReturn
// let kCVReturnPixelBufferNotOpenGLCompatible: CVReturn
// let kCVReturnRetry: CVReturn
// let kCVReturnInvalidPoolAttributes: CVReturn
// let kCVReturnPoolAllocationFailed: CVReturn
// let kCVReturnWouldExceedAllocationThreshold: CVReturn
// let kCVReturnInvalidDisplay: CVReturn
// let kCVReturnDisplayLinkAlreadyRunning: CVReturn
// let kCVReturnDisplayLinkNotRunning: CVReturn
// let kCVReturnDisplayLinkCallbacksNotSet: CVReturn
public let kCVVersatileBayer_BayerPattern_BGGR: Int = 0
public let kCVVersatileBayer_BayerPattern_GBRG: Int = 0
public let kCVVersatileBayer_BayerPattern_GRBG: Int = 0
public let kCVVersatileBayer_BayerPattern_RGGB: Int = 0
// let kCVPixelFormatType_Lossless_32BGRA: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossless_422YpCbCr10PackedBiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossy_32BGRA: OSType
// let kCVPixelFormatType_Lossy_420YpCbCr10PackedBiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossy_422YpCbCr10PackedBiPlanarVideoRange: OSType
public let COREVIDEO_DECLARE_NULLABILITY: Bool = false
public let COREVIDEO_FALSE: Bool = false
public let COREVIDEO_SUPPORTS_COLORSPACE: Bool = false
public let COREVIDEO_SUPPORTS_DIRECT3D: Bool = false
public let COREVIDEO_SUPPORTS_DISPLAYLINK: Bool = false
public let COREVIDEO_SUPPORTS_GLES_TEX_IMAGE_IOSURFACE: Bool = false
public let COREVIDEO_SUPPORTS_IOSURFACE: Bool = false
public let COREVIDEO_SUPPORTS_IOSURFACE_PREFETCH: Bool = false
public let COREVIDEO_SUPPORTS_METAL: Bool = false
public let COREVIDEO_SUPPORTS_OPENGL: Bool = false
public let COREVIDEO_SUPPORTS_OPENGLES: Bool = false
public let COREVIDEO_SUPPORTS_PERMANENT_ALLOCATOR: Bool = false
public let COREVIDEO_SUPPORTS_PREFETCH: Bool = false
public let COREVIDEO_TRUE: Bool = false
public let COREVIDEO_USE_DERIVED_ENUMS_FOR_CONSTANTS: Bool = false
public let COREVIDEO_USE_EAGLCONTEXT_CLASS_IN_API: Int32 = 0
nonisolated(unsafe) public let kCVImageBufferAlphaChannelModeKey: CFString = "kCVImageBufferAlphaChannelModeKey"
nonisolated(unsafe) public let kCVImageBufferAlphaChannelMode_PremultipliedAlpha: CFString = "kCVImageBufferAlphaChannelMode_PremultipliedAlpha"
nonisolated(unsafe) public let kCVImageBufferAlphaChannelMode_StraightAlpha: CFString = "kCVImageBufferAlphaChannelMode_StraightAlpha"
nonisolated(unsafe) public let kCVImageBufferAmbientViewingEnvironmentKey: CFString = "kCVImageBufferAmbientViewingEnvironmentKey"
nonisolated(unsafe) public let kCVImageBufferLogTransferFunctionKey: CFString = "kCVImageBufferLogTransferFunctionKey"
nonisolated(unsafe) public let kCVImageBufferLogTransferFunction_AppleLog: CFString = "kCVImageBufferLogTransferFunction_AppleLog"
nonisolated(unsafe) public let kCVImageBufferRegionOfInterestKey: CFString = "kCVImageBufferRegionOfInterestKey"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_BlackLevel: CFString = "kCVPixelBufferProResRAWKey_BlackLevel"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_ColorMatrix: CFString = "kCVPixelBufferProResRAWKey_ColorMatrix"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_GainFactor: CFString = "kCVPixelBufferProResRAWKey_GainFactor"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_MetadataExtension: CFString = "kCVPixelBufferProResRAWKey_MetadataExtension"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_RecommendedCrop: CFString = "kCVPixelBufferProResRAWKey_RecommendedCrop"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_SenselSitingOffsets: CFString = "kCVPixelBufferProResRAWKey_SenselSitingOffsets"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_WhiteBalanceBlueFactor: CFString = "kCVPixelBufferProResRAWKey_WhiteBalanceBlueFactor"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_WhiteBalanceCCT: CFString = "kCVPixelBufferProResRAWKey_WhiteBalanceCCT"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_WhiteBalanceRedFactor: CFString = "kCVPixelBufferProResRAWKey_WhiteBalanceRedFactor"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_WhiteLevel: CFString = "kCVPixelBufferProResRAWKey_WhiteLevel"
nonisolated(unsafe) public let kCVPixelBufferVersatileBayerKey_BayerPattern: CFString = "kCVPixelBufferVersatileBayerKey_BayerPattern"
nonisolated(unsafe) public let kCVPixelFormatContainsGrayscale: CFString = "kCVPixelFormatContainsGrayscale"
nonisolated(unsafe) public let kCVPixelFormatContainsSenselArray: CFString = "kCVPixelFormatContainsSenselArray"
