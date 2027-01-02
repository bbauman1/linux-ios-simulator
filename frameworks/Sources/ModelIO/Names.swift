// The rest of the names of Apple's ModelIO, as its public documentation lists them. Nothing here does anything by itself.
@_exported import Foundation
@_exported import CoreGraphics
@_exported import simd
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ModelIO: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public enum MDLProbePlacement: Int, Sendable {
  case irradianceDistribution
  case uniformGrid
}
open class MDLSubmeshTopology: NSObject, @unchecked Sendable {
  open var faceTopology: (any MDLMeshBuffer)? = nil
  open var faceCount: Int = 0
  open var edgeCreaseIndices: (any MDLMeshBuffer)? = nil
  open var edgeCreases: (any MDLMeshBuffer)? = nil
  open var edgeCreaseCount: Int = 0
  open var vertexCreaseIndices: (any MDLMeshBuffer)? = nil
  open var vertexCreases: (any MDLMeshBuffer)? = nil
  open var vertexCreaseCount: Int = 0
  open var holes: (any MDLMeshBuffer)? = nil
  open var holeCount: Int = 0
  public convenience init(submesh: MDLSubmesh) { self.init() }
}
public enum MDLMaterialSemantic: UInt, Sendable {
  case baseColor
  case subsurface
  case metallic
  case specular
  case specularExponent
  case specularTint
  case roughness
  case anisotropic
  case anisotropicRotation
  case sheen
  case sheenTint
  case clearcoat
  case clearcoatGloss
  case emission
  case bump
  case opacity
  case interfaceIndexOfRefraction
  case materialIndexOfRefraction
  case objectSpaceNormal
  case tangentSpaceNormal
  case displacement
  case displacementScale
  case ambientOcclusion
  case ambientOcclusionScale
  case none
  case userDefined
}
open class MDLMaterialPropertyConnection: NSObject, @unchecked Sendable {
  open var input: MDLMaterialProperty? = nil
  open var output: MDLMaterialProperty? = nil
  public convenience init(output: MDLMaterialProperty, input: MDLMaterialProperty) { self.init(); self.output = output; self.input = input }
}
open class MDLMaterialPropertyGraph: MDLMaterialPropertyNode, @unchecked Sendable {
  open var connections: [MDLMaterialPropertyConnection] = []
  open var nodes: [MDLMaterialPropertyNode] = []
  public convenience init(nodes: [MDLMaterialPropertyNode], connections: [MDLMaterialPropertyConnection]) { self.init(); self.nodes = nodes; self.connections = connections }
  open func evaluate() {  }
}
open class MDLMaterialPropertyNode: NSObject, @unchecked Sendable {
  private var _evaluationFunction: ((MDLMaterialPropertyNode) -> Void)?; open var evaluationFunction: (MDLMaterialPropertyNode) -> Void { get { _evaluationFunction ?? _missing() } set { _evaluationFunction = newValue } }
  open var inputs: [MDLMaterialProperty] = []
  open var outputs: [MDLMaterialProperty] = []
  public convenience init(inputs: [MDLMaterialProperty], outputs: [MDLMaterialProperty], evaluationFunction: @escaping (MDLMaterialPropertyNode) -> Void) { self.init(); self.inputs = inputs; self.outputs = outputs; self.evaluationFunction = evaluationFunction }
}
public enum MDLMaterialTextureWrapMode: UInt, Sendable {
  case clamp
  case `repeat`
  case mirror
}
public enum MDLMaterialTextureFilterMode: UInt, Sendable {
  case nearest
  case linear
}
public enum MDLMaterialMipMapFilterMode: UInt, Sendable {
  case nearest
  case linear
}
open class MDLLight: MDLObject, @unchecked Sendable {
  open var lightType: MDLLightType = .unknown
  open var colorSpace: String = ""
  open func irradiance(atPoint: vector_float3) -> Unmanaged<CGColor> { .passRetained(CGColor(red: 1, green: 1, blue: 1, alpha: 1)) }
  open func irradiance(atPoint: vector_float3, colorSpace: CGColorSpace) -> Unmanaged<CGColor> { .passRetained(CGColor(red: 1, green: 1, blue: 1, alpha: 1)) }
}
public enum MDLLightType: UInt, Sendable {
  case unknown
  case ambient
  case directional
  case spot
  case point
  case linear
  case discArea
  case rectangularArea
  case superElliptical
  case photometric
  case probe
  case environment
}
open class MDLAreaLight: MDLPhysicallyPlausibleLight, @unchecked Sendable {
  open var areaRadius: Float = 0
  open var aspect: Float = 0
  private var _superEllipticPower: vector_float2?; open var superEllipticPower: vector_float2 { get { if let it = _superEllipticPower { return it }; let it: vector_float2 = .init(); _superEllipticPower = it; return it } set { _superEllipticPower = newValue } }
}
open class MDLLightProbe: MDLLight, @unchecked Sendable {
  open var reflectiveTexture: MDLTexture? = nil
  open var irradianceTexture: MDLTexture? = nil
  open var sphericalHarmonicsCoefficients: Data? = nil
  open var sphericalHarmonicsLevel: Int = 0
  public convenience init(reflectiveTexture: MDLTexture? = nil, irradianceTexture: MDLTexture? = nil) { self.init(); self.reflectiveTexture = reflectiveTexture; self.irradianceTexture = irradianceTexture }
  public convenience init?(textureSize: Int, forLocation: MDLTransform, lightsToConsider: [MDLLight], objectsToConsider: [MDLObject], reflectiveCubemap: MDLTexture? = nil, irradianceCubemap: MDLTexture? = nil) { self.init() }
  open func generateSphericalHarmonics(fromIrradiance: Int) {  }
}
public protocol MDLLightProbeIrradianceDataSource: NSObjectProtocol {
  var boundingBox: MDLAxisAlignedBoundingBox { get }
  var sphericalHarmonicsLevel: Int { get }
  func sphericalHarmonicsCoefficients(atPosition: vector_float3) -> Data
}
extension MDLLightProbeIrradianceDataSource {
  public var sphericalHarmonicsLevel: Int { 0 }
  public func sphericalHarmonicsCoefficients(atPosition: vector_float3) -> Data { Data() }
}
open class MDLPhotometricLight: MDLPhysicallyPlausibleLight, @unchecked Sendable {
  open var lightCubeMap: MDLTexture? = nil
  open var sphericalHarmonicsCoefficients: Data? = nil
  open var sphericalHarmonicsLevel: Int = 0
  public convenience init?(iesProfile: URL) { self.init() }
  public convenience init?(IESProfile: URL) { self.init() }
  open func generateCubemap(fromLight: Int) {  }
  open func generateSphericalHarmonics(fromLight: Int) {  }
  open func generateTexture(_ a: Int) -> MDLTexture { MDLTexture() }
}
open class MDLPhysicallyPlausibleLight: MDLLight, @unchecked Sendable {
  open var color: CGColor? = nil
  open var lumens: Float = 0
  open var innerConeAngle: Float = 0
  open var outerConeAngle: Float = 0
  open var attenuationStartDistance: Float = 0
  open var attenuationEndDistance: Float = 0
  open func setColorByTemperature(_ a: Float) {  }
}
public enum MDLCameraProjection: UInt, Sendable {
  case orthographic
  case perspective
}
open class MDLVoxelArray: MDLObject, @unchecked Sendable {
  open var count: Int = 0
  private var _voxelIndexExtent: MDLVoxelIndexExtent?; open var voxelIndexExtent: MDLVoxelIndexExtent { get { if let it = _voxelIndexExtent { return it }; let it: MDLVoxelIndexExtent = MDLVoxelIndexExtent(); _voxelIndexExtent = it; return it } set { _voxelIndexExtent = newValue } }
  private var _boundingBox: MDLAxisAlignedBoundingBox?; open var boundingBox: MDLAxisAlignedBoundingBox { get { if let it = _boundingBox { return it }; let it: MDLAxisAlignedBoundingBox = MDLAxisAlignedBoundingBox(); _boundingBox = it; return it } set { _boundingBox = newValue } }
  open var isValidSignedShellField: Bool = false
  open var shellFieldExteriorThickness: Float = 0
  open var shellFieldInteriorThickness: Float = 0
  public convenience init(asset: MDLAsset, divisions: Int32, interiorShells: Int32, exteriorShells: Int32, patchRadius: Float) { self.init() }
  public convenience init(asset: MDLAsset, divisions: Int32, interiorNBWidth: Float, exteriorNBWidth: Float, patchRadius: Float) { self.init() }
  public convenience init(data: Data, boundingBox: MDLAxisAlignedBoundingBox, voxelExtent: Float) { self.init(); self.boundingBox = boundingBox }
  public convenience init(asset: MDLAsset, divisions: Int32, patchRadius: Float) { self.init() }
  open func voxelExists(atIndex: MDLVoxelIndex, allowAnyX: Bool, allowAnyY: Bool, allowAnyZ: Bool, allowAnyShell: Bool) -> Bool { false }
  open func voxels(within: MDLVoxelIndexExtent) -> Data? { nil }
  open func voxelIndices() -> Data? { nil }
  open func setVoxelAtIndex(_ a: MDLVoxelIndex) {  }
  open func setVoxelsFor(_ a: MDLMesh, divisions: Int32, interiorNBWidth: Float, exteriorNBWidth: Float, patchRadius: Float) {  }
  open func setVoxelsFor(_ a: MDLMesh, divisions: Int32, interiorShells: Int32, exteriorShells: Int32, patchRadius: Float) {  }
  open func union(with: MDLVoxelArray) {  }
  open func intersect(with: MDLVoxelArray) {  }
  open func difference(with: MDLVoxelArray) {  }
  open func index(ofSpatialLocation: vector_float3) -> MDLVoxelIndex { _missing("index") }
  open func spatialLocation(ofIndex: MDLVoxelIndex) -> vector_float3 { .init() }
  open func voxelBoundingBox(atIndex: MDLVoxelIndex) -> MDLAxisAlignedBoundingBox { MDLAxisAlignedBoundingBox() }
  open func mesh(using: (any MDLMeshBufferAllocator)? = nil) -> MDLMesh? { nil }
  open func coarseMesh() -> MDLMesh? { nil }
  open func coarseMesh(using: (any MDLMeshBufferAllocator)? = nil) -> MDLMesh? { nil }
  open func convertToSignedShellField() {  }
  open func setVoxelsFor(_ a: MDLMesh, divisions: Int32, patchRadius: Float) {  }
}
public typealias MDLVoxelIndex = SIMD4<Int32>
public struct MDLVoxelIndexExtent: @unchecked Sendable {
  private var _maximumExtent: MDLVoxelIndex?; public var maximumExtent: MDLVoxelIndex { get { _maximumExtent ?? _missing() } set { _maximumExtent = newValue } }
  private var _minimumExtent: MDLVoxelIndex?; public var minimumExtent: MDLVoxelIndex { get { _minimumExtent ?? _missing() } set { _minimumExtent = newValue } }
  public init() {  }
  public init(minimumExtent: MDLVoxelIndex, maximumExtent: MDLVoxelIndex) { self.minimumExtent = minimumExtent; self.maximumExtent = maximumExtent }
}
public enum MDLMaterialFace: UInt, Sendable {
  case back
  case doubleSided
  case front
}
public enum MDLAnimatedValueInterpolation: UInt, Sendable {
  case constant
  case linear
}
public enum MDLDataPrecision: UInt, Sendable {
  case double
  case float
  case undefined
}
public enum MDLTransformOpRotationOrder: UInt, Sendable {
  case XYZ
  case XZY
  case YXZ
  case YZX
  case ZXY
  case ZYX
}
open class MDLUtility: NSObject, @unchecked Sendable {
  public static func convert(toUSDZ: URL, writeTo: URL) {  }
}
public let kUTTypeAlembic: String = "kUTTypeAlembic"
public let kUTType3dObject: String = "kUTType3dObject"
public let kUTTypePolygon: String = "kUTTypePolygon"
public let kUTTypeStereolithography: String = "kUTTypeStereolithography"
public let kUTTypeUniversalSceneDescription: String = "kUTTypeUniversalSceneDescription"
public let kUTTypeUniversalSceneDescriptionMobile: String = "kUTTypeUniversalSceneDescriptionMobile"
