// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import AVFoundation
import Metal
@_exported import simd
import CoreImage
import CoreFoundation
import StoreKit
import SpriteKit
import FoundationAdditions

extension SCNScene {
  public var particleSystems: [SCNParticleSystem]? { get { _simKept(self, "particleSystems") ?? nil } set { _simKeep(self, "particleSystems", newValue) } }
  public var screenSpaceReflectionMaximumDistance: CGFloat { get { _simKept(self, "screenSpaceReflectionMaximumDistance") ?? 0 } set { _simKeep(self, "screenSpaceReflectionMaximumDistance", newValue) } }
  public var screenSpaceReflectionSampleCount: Int { get { _simKept(self, "screenSpaceReflectionSampleCount") ?? 0 } set { _simKeep(self, "screenSpaceReflectionSampleCount", newValue) } }
  public var screenSpaceReflectionStride: CGFloat { get { _simKept(self, "screenSpaceReflectionStride") ?? 0 } set { _simKeep(self, "screenSpaceReflectionStride", newValue) } }
}
extension SCNView {
  public var cameraControlConfiguration: any SCNCameraControlConfiguration { get { _simKept(self, "cameraControlConfiguration") ?? _missing() } set { _simKeep(self, "cameraControlConfiguration", newValue) } }
  public var drawableResizesAsynchronously: Bool { get { _simKept(self, "drawableResizesAsynchronously") ?? false } set { _simKeep(self, "drawableResizesAsynchronously", newValue) } }
}
extension SCNCameraController {
  public var delegate: (any SCNCameraControllerDelegate)? { get { _simKept(self, "delegate") ?? nil } set { _simKeep(self, "delegate", newValue, weak: true) } }
  public var isInertiaRunning: Bool { get { _simKept(self, "isInertiaRunning") ?? false } set { _simKeep(self, "isInertiaRunning", newValue) } }
}
extension SCNNode {
  public var morpher: SCNMorpher? { get { _simKept(self, "morpher") ?? nil } set { _simKeep(self, "morpher", newValue) } }
  public var skinner: SCNSkinner? { get { _simKept(self, "skinner") ?? nil } set { _simKeep(self, "skinner", newValue) } }
  public var filters: [CIFilter]? { get { _simKept(self, "filters") ?? nil } set { _simKeep(self, "filters", newValue) } }
  public var rendererDelegate: (any SCNNodeRendererDelegate)? { get { _simKept(self, "rendererDelegate") ?? nil } set { _simKeep(self, "rendererDelegate", newValue) } }
  public var particleSystems: [SCNParticleSystem]? { get { _simKept(self, "particleSystems") ?? nil } set { _simKeep(self, "particleSystems", newValue) } }
}
extension SCNDebugOptions {
  public static let showFeaturePoints = SCNDebugOptions(rawValue: 1 << 11)
  public static let showWorldOrigin = SCNDebugOptions(rawValue: 1 << 12)
}
extension SCNRenderer {
  public var nextFrameTime: CFTimeInterval { get { _simKept(self, "nextFrameTime") ?? 0 } set { _simKeep(self, "nextFrameTime", newValue) } }
}
extension SCNHitTestResult {
  public var boneNode: SCNNode? { get { _simKept(self, "boneNode") ?? nil } set { _simKeep(self, "boneNode", newValue) } }
}
extension SCNLight {
  public var sphericalHarmonicsCoefficients: Data { get { _simKept(self, "sphericalHarmonicsCoefficients") ?? Data() } set { _simKeep(self, "sphericalHarmonicsCoefficients", newValue) } }
  public var areaExtents: simd_float3 { get { _simKept(self, "areaExtents") ?? .zero } set { _simKeep(self, "areaExtents", newValue) } }
  public var areaPolygonVertices: [NSValue]? { get { _simKept(self, "areaPolygonVertices") ?? nil } set { _simKeep(self, "areaPolygonVertices", newValue) } }
  public var areaType: SCNLightAreaType { get { _simKept(self, "areaType") ?? .polygon } set { _simKeep(self, "areaType", newValue) } }
  public var doubleSided: Bool { get { _simKept(self, "doubleSided") ?? false } set { _simKeep(self, "doubleSided", newValue) } }
  public var drawsArea: Bool { get { _simKept(self, "drawsArea") ?? false } set { _simKeep(self, "drawsArea", newValue) } }
  public var parallaxCenterOffset: simd_float3 { get { _simKept(self, "parallaxCenterOffset") ?? .zero } set { _simKeep(self, "parallaxCenterOffset", newValue) } }
  public var parallaxCorrectionEnabled: Bool { get { _simKept(self, "parallaxCorrectionEnabled") ?? false } set { _simKeep(self, "parallaxCorrectionEnabled", newValue) } }
  public var parallaxExtentsFactor: simd_float3 { get { _simKept(self, "parallaxExtentsFactor") ?? .zero } set { _simKeep(self, "parallaxExtentsFactor", newValue) } }
  public var probeEnvironment: SCNMaterialProperty? { get { _simKept(self, "probeEnvironment") ?? nil } set { _simKeep(self, "probeEnvironment", newValue) } }
  public var probeExtents: simd_float3 { get { _simKept(self, "probeExtents") ?? .zero } set { _simKeep(self, "probeExtents", newValue) } }
  public var probeOffset: simd_float3 { get { _simKept(self, "probeOffset") ?? .zero } set { _simKeep(self, "probeOffset", newValue) } }
  public var probeType: SCNLightProbeType { get { _simKept(self, "probeType") ?? .irradiance } set { _simKeep(self, "probeType", newValue) } }
  public var probeUpdateType: SCNLightProbeUpdateType { get { _simKept(self, "probeUpdateType") ?? .never } set { _simKeep(self, "probeUpdateType", newValue) } }
}
extension SCNCamera {
  public var focalBlurSampleCount: Int { get { _simKept(self, "focalBlurSampleCount") ?? 0 } set { _simKeep(self, "focalBlurSampleCount", newValue) } }
  public var exposureAdaptationBrighteningSpeedFactor: CGFloat { get { _simKept(self, "exposureAdaptationBrighteningSpeedFactor") ?? 0 } set { _simKeep(self, "exposureAdaptationBrighteningSpeedFactor", newValue) } }
  public var exposureAdaptationDarkeningSpeedFactor: CGFloat { get { _simKept(self, "exposureAdaptationDarkeningSpeedFactor") ?? 0 } set { _simKeep(self, "exposureAdaptationDarkeningSpeedFactor", newValue) } }
  public var screenSpaceAmbientOcclusionBias: CGFloat { get { _simKept(self, "screenSpaceAmbientOcclusionBias") ?? 0 } set { _simKeep(self, "screenSpaceAmbientOcclusionBias", newValue) } }
  public var screenSpaceAmbientOcclusionDepthThreshold: CGFloat { get { _simKept(self, "screenSpaceAmbientOcclusionDepthThreshold") ?? 0 } set { _simKeep(self, "screenSpaceAmbientOcclusionDepthThreshold", newValue) } }
  public var screenSpaceAmbientOcclusionNormalThreshold: CGFloat { get { _simKept(self, "screenSpaceAmbientOcclusionNormalThreshold") ?? 0 } set { _simKeep(self, "screenSpaceAmbientOcclusionNormalThreshold", newValue) } }
  public var xFov: Double { get { _simKept(self, "xFov") ?? 0 } set { _simKeep(self, "xFov", newValue) } }
  public var focalDistance: CGFloat { get { _simKept(self, "focalDistance") ?? 0 } set { _simKeep(self, "focalDistance", newValue) } }
  public var focalSize: CGFloat { get { _simKept(self, "focalSize") ?? 0 } set { _simKeep(self, "focalSize", newValue) } }
  public var focalBlurRadius: CGFloat { get { _simKept(self, "focalBlurRadius") ?? 0 } set { _simKeep(self, "focalBlurRadius", newValue) } }
  public var aperture: CGFloat { get { _simKept(self, "aperture") ?? 0 } set { _simKeep(self, "aperture", newValue) } }
  public var bloomIterationCount: Int { get { _simKept(self, "bloomIterationCount") ?? 0 } set { _simKeep(self, "bloomIterationCount", newValue) } }
  public var bloomIterationSpread: CGFloat { get { _simKept(self, "bloomIterationSpread") ?? 0 } set { _simKeep(self, "bloomIterationSpread", newValue) } }
  public var grainIntensity: CGFloat { get { _simKept(self, "grainIntensity") ?? 0 } set { _simKeep(self, "grainIntensity", newValue) } }
  public var grainIsColored: Bool { get { _simKept(self, "grainIsColored") ?? false } set { _simKeep(self, "grainIsColored", newValue) } }
  public var grainScale: CGFloat { get { _simKept(self, "grainScale") ?? 0 } set { _simKeep(self, "grainScale", newValue) } }
  public var whiteBalanceTemperature: CGFloat { get { _simKept(self, "whiteBalanceTemperature") ?? 0 } set { _simKeep(self, "whiteBalanceTemperature", newValue) } }
  public var whiteBalanceTint: CGFloat { get { _simKept(self, "whiteBalanceTint") ?? 0 } set { _simKeep(self, "whiteBalanceTint", newValue) } }
}
extension SCNGeometry {
  public var edgeCreasesElement: SCNGeometryElement? { get { _simKept(self, "edgeCreasesElement") ?? nil } set { _simKeep(self, "edgeCreasesElement", newValue) } }
  public var edgeCreasesSource: SCNGeometrySource? { get { _simKept(self, "edgeCreasesSource") ?? nil } set { _simKeep(self, "edgeCreasesSource", newValue) } }
  public var geometrySourceChannels: [NSNumber]? { get { _simKept(self, "geometrySourceChannels") ?? nil } set { _simKeep(self, "geometrySourceChannels", newValue) } }
}
extension SCNGeometrySource.Semantic {
  public static let edgeCrease = SCNGeometrySource.Semantic(rawValue: "edgeCrease")
  public static let vertexCrease = SCNGeometrySource.Semantic(rawValue: "vertexCrease")
}
extension SCNGeometryElement {
  public var hasInterleavedIndicesChannels: Bool { get { _simKept(self, "hasInterleavedIndicesChannels") ?? false } set { _simKeep(self, "hasInterleavedIndicesChannels", newValue) } }
  public var indicesChannelCount: Int { get { _simKept(self, "indicesChannelCount") ?? 0 } set { _simKeep(self, "indicesChannelCount", newValue) } }
}
extension SCNAnimation {
  public var animationEvents: [SCNAnimationEvent]? { get { _simKept(self, "animationEvents") ?? nil } set { _simKeep(self, "animationEvents", newValue) } }
}
extension SCNAnimationPlayer {
  public var animation: SCNAnimation { get { _simKept(self, "animation") ?? _missing() } set { _simKeep(self, "animation", newValue) } }
}
extension SCNSkinner {
  public var boneWeights: SCNGeometrySource { get { _simKept(self, "boneWeights") ?? _missing() } set { _simKeep(self, "boneWeights", newValue) } }
  public var boneIndices: SCNGeometrySource { get { _simKept(self, "boneIndices") ?? _missing() } set { _simKeep(self, "boneIndices", newValue) } }
}
extension SCNAudioPlayer {
  public var audioNode: AVAudioNode? { get { _simKept(self, "audioNode") ?? nil } set { _simKeep(self, "audioNode", newValue) } }
}
