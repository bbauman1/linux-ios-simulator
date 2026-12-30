// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Metal
import ImageIO
import CoreVideo
import CoreText
import CoreGraphics
import Foundation
import CoreFoundation
import FoundationAdditions

extension CIContext {
  public func estimateRender(_ a: CIImage, from: CGRect, to: CIRenderDestination, at: CGPoint) throws -> CIRenderTask { throw _unavailable() }
}
extension CIImageRepresentationOption {
  public static let avDepthData = CIImageRepresentationOption(rawValue: "kCIImageRepresentationAVDepthData")
  public static let avPortraitEffectsMatte = CIImageRepresentationOption(rawValue: "kCIImageRepresentationAVPortraitEffectsMatte")
  public static let avSemanticSegmentationMattes = CIImageRepresentationOption(rawValue: "kCIImageRepresentationAVSemanticSegmentationMattes")
  public static let depthImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationDepthImage")
  public static let disparityImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationDisparityImage")
  public static let portraitEffectsMatteImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationPortraitEffectsMatteImage")
  public static let semanticSegmentationGlassesMatteImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationSemanticSegmentationGlassesMatteImage")
  public static let semanticSegmentationHairMatteImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationSemanticSegmentationHairMatteImage")
  public static let semanticSegmentationSkinMatteImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationSemanticSegmentationSkinMatteImage")
  public static let semanticSegmentationSkyMatteImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationSemanticSegmentationSkyMatteImage")
  public static let semanticSegmentationTeethMatteImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationSemanticSegmentationTeethMatteImage")
  public static let hdrImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationHDRImage")
  public static let hdrGainMapAsRGB = CIImageRepresentationOption(rawValue: "kCIImageRepresentationHDRGainMapAsRGB")
  public static let hdrGainMapImage = CIImageRepresentationOption(rawValue: "kCIImageRepresentationHDRGainMapImage")
}
extension CIContextOption {
  public static let memoryTarget = CIContextOption(rawValue: "kCIContextMemoryLimit")
  public static let cvMetalTextureCache = CIContextOption(rawValue: "kCIContextCVMetalTextureCache")
}
extension CIImage {
  public var definition: CIFilterShape { get { _simKept(self, "definition") ?? _missing() } set { _simKeep(self, "definition", newValue) } }
  public var contentHeadroom: Float { get { _simKept(self, "contentHeadroom") ?? 0 } set { _simKeep(self, "contentHeadroom", newValue) } }
  public var isOpaque: Bool { get { _simKept(self, "isOpaque") ?? false } set { _simKeep(self, "isOpaque", newValue) } }
  public var contentAverageLightLevel: Float { get { _simKept(self, "contentAverageLightLevel") ?? 0 } set { _simKeep(self, "contentAverageLightLevel", newValue) } }
}
extension CIImageOption {
  public static let auxiliaryDepth = CIImageOption(rawValue: "kCIImageAuxiliaryDepth")
  public static let auxiliaryDisparity = CIImageOption(rawValue: "kCIImageAuxiliaryDisparity")
  public static let auxiliaryHDRGainMap = CIImageOption(rawValue: "kCIImageAuxiliaryHDRGainMap")
  public static let auxiliaryPortraitEffectsMatte = CIImageOption(rawValue: "kCIImageAuxiliaryPortraitEffectsMatte")
  public static let auxiliarySemanticSegmentationGlassesMatte = CIImageOption(rawValue: "kCIImageAuxiliarySemanticSegmentationGlassesMatte")
  public static let auxiliarySemanticSegmentationHairMatte = CIImageOption(rawValue: "kCIImageAuxiliarySemanticSegmentationHairMatte")
  public static let auxiliarySemanticSegmentationSkinMatte = CIImageOption(rawValue: "kCIImageAuxiliarySemanticSegmentationSkinMatte")
  public static let auxiliarySemanticSegmentationSkyMatte = CIImageOption(rawValue: "kCIImageAuxiliarySemanticSegmentationSkyMatte")
  public static let auxiliarySemanticSegmentationTeethMatte = CIImageOption(rawValue: "kCIImageAuxiliarySemanticSegmentationTeethMatte")
  public static let nearestSampling = CIImageOption(rawValue: "CIImageNearestSampling")
  public static let providerTileSize = CIImageOption(rawValue: "tile_size")
  public static let providerUserInfo = CIImageOption(rawValue: "user_info")
  public static let textureFormat = CIImageOption(rawValue: "textureFormat")
  public static let textureTarget = CIImageOption(rawValue: "textureTarget")
  public static let contentHeadroom = CIImageOption(rawValue: "kCIImageContentHeadroom")
  public static let applyCleanAperture = CIImageOption(rawValue: "kCIImageApplyCleanAperture")
  public static let contentAverageLightLevel = CIImageOption(rawValue: "kCIImageContentAverageLightLevel")
  public static let subsampleFactor = CIImageOption(rawValue: "kCIImageSubsampleFactor")
  public static let typeIdentifierHint = CIImageOption(rawValue: "kCIImageTypeIdentifierHint")
  public static let useHardwareAcceleration = CIImageOption(rawValue: "kCIImageUseHardwareAcceleration")
}
extension CIFilter {
  public var isEnabled: Bool { get { _simKept(self, "isEnabled") ?? false } set { _simKeep(self, "isEnabled", newValue) } }
  public static func localizedDescription(forFilterName: String) -> String? { nil }
}
extension CIRAWFilter {
  @discardableResult public func downloadResources(timeout: TimeInterval, completionHandler: @escaping ((any Error)?) -> Void) -> Progress { completionHandler(_unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult public static func downloadAllResources(timeout: TimeInterval, completionHandler: @escaping ((any Error)?) -> Void) -> Progress { completionHandler(_unavailable()); return Progress(totalUnitCount: 0) }
}
extension CIColor {
  public var stringRepresentation: String { get { _simKept(self, "stringRepresentation") ?? "" } set { _simKeep(self, "stringRepresentation", newValue) } }
}
extension CIVector {
  public var stringRepresentation: String { get { _simKept(self, "stringRepresentation") ?? "" } set { _simKeep(self, "stringRepresentation", newValue) } }
  public var cgAffineTransformValue: CGAffineTransform { get { _simKept(self, "cgAffineTransformValue") ?? .identity } set { _simKeep(self, "cgAffineTransformValue", newValue) } }
}
extension CIKernel {
}
extension CIWarpKernel {
}
extension CIFormat {
  public static let RGB10 = CIFormat(rawValue: 1 << 11)
  public static let RGBX16 = CIFormat(rawValue: 1 << 13)
  public static let rgbXf = CIFormat(rawValue: 1 << 16)
  public static let rgbXh = CIFormat(rawValue: 1 << 18)
  public static let RGBX8 = CIFormat(rawValue: 1 << 31)
}
extension CIRenderTask {
  public var plannedPassCount: Int { get { _simKept(self, "plannedPassCount") ?? 0 } set { _simKeep(self, "plannedPassCount", newValue) } }
  public var plannedPeakMemory: Int { get { _simKept(self, "plannedPeakMemory") ?? 0 } set { _simKeep(self, "plannedPeakMemory", newValue) } }
  public var plannedPixelsOverdrawn: Int { get { _simKept(self, "plannedPixelsOverdrawn") ?? 0 } set { _simKeep(self, "plannedPixelsOverdrawn", newValue) } }
  public var plannedPixelsProcessed: Int { get { _simKept(self, "plannedPixelsProcessed") ?? 0 } set { _simKeep(self, "plannedPixelsProcessed", newValue) } }
}
extension CIImageAccumulator {
}
extension CIFaceFeature {
  public var hasTrackingID: Bool { get { _simKept(self, "hasTrackingID") ?? false } set { _simKeep(self, "hasTrackingID", newValue) } }
  public var trackingID: Int32 { get { _simKept(self, "trackingID") ?? 0 } set { _simKeep(self, "trackingID", newValue) } }
  public var hasTrackingFrameCount: Bool { get { _simKept(self, "hasTrackingFrameCount") ?? false } set { _simKeep(self, "hasTrackingFrameCount", newValue) } }
  public var trackingFrameCount: Int32 { get { _simKept(self, "trackingFrameCount") ?? 0 } set { _simKeep(self, "trackingFrameCount", newValue) } }
}
extension CITextFeature {
  public var bottomLeft: CGPoint { get { _simKept(self, "bottomLeft") ?? .zero } set { _simKeep(self, "bottomLeft", newValue) } }
  public var bottomRight: CGPoint { get { _simKept(self, "bottomRight") ?? .zero } set { _simKeep(self, "bottomRight", newValue) } }
  public var topLeft: CGPoint { get { _simKept(self, "topLeft") ?? .zero } set { _simKeep(self, "topLeft", newValue) } }
  public var topRight: CGPoint { get { _simKept(self, "topRight") ?? .zero } set { _simKeep(self, "topRight", newValue) } }
}
extension CIQRCodeFeature {
  public var symbolDescriptor: CIQRCodeDescriptor? { get { _simKept(self, "symbolDescriptor") ?? nil } set { _simKeep(self, "symbolDescriptor", newValue) } }
}
extension CIFilterGenerator {
}
