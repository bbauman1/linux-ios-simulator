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
open class MDLSkyCubeTexture: MDLTexture, @unchecked Sendable {
  open var turbidity: Float = 0
  open var sunElevation: Float = 0
  open var upperAtmosphereScattering: Float = 0
  open var groundAlbedo: Float = 0
  open var groundColor: CGColor? = nil
  open var horizonElevation: Float = 0
  open var gamma: Float = 0
  open var exposure: Float = 0
  open var brightness: Float = 0
  open var contrast: Float = 0
  open var saturation: Float = 0
  private var _highDynamicRangeCompression: vector_float2?; open var highDynamicRangeCompression: vector_float2 { get { if let it = _highDynamicRangeCompression { return it }; let it: vector_float2 = .init(); _highDynamicRangeCompression = it; return it } set { _highDynamicRangeCompression = newValue } }
  open var sunAzimuth: Float = 0
  public convenience init(name: String? = nil, channelEncoding: MDLTextureChannelEncoding, textureDimensions: vector_int2, turbidity: Float, sunElevation: Float, upperAtmosphereScattering: Float, groundAlbedo: Float) { self.init(); self.turbidity = turbidity; self.sunElevation = sunElevation; self.upperAtmosphereScattering = upperAtmosphereScattering; self.groundAlbedo = groundAlbedo }
  public convenience init(name: String? = nil, channelEncoding: MDLTextureChannelEncoding, textureDimensions: vector_int2, turbidity: Float, sunElevation: Float, sunAzimuth: Float, upperAtmosphereScattering: Float, groundAlbedo: Float) { self.init(); self.turbidity = turbidity; self.sunElevation = sunElevation; self.sunAzimuth = sunAzimuth; self.upperAtmosphereScattering = upperAtmosphereScattering; self.groundAlbedo = groundAlbedo }
  open func update() {  }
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
open class MDLCamera: MDLObject, @unchecked Sendable {
  private var _projectionMatrix: matrix_float4x4?; open var projectionMatrix: matrix_float4x4 { get { if let it = _projectionMatrix { return it }; let it: matrix_float4x4 = matrix_identity_float4x4; _projectionMatrix = it; return it } set { _projectionMatrix = newValue } }
  open var projection: MDLCameraProjection = .orthographic
  open var nearVisibilityDistance: Float = 0
  open var farVisibilityDistance: Float = 0
  open var fieldOfView: Float = 0
  open var worldToMetersConversionScale: Float = 0
  open var barrelDistortion: Float = 0
  open var fisheyeDistortion: Float = 0
  open var opticalVignetting: Float = 0
  open var chromaticAberration: Float = 0
  open var focalLength: Float = 0
  open var fStop: Float = 0
  open var apertureBladeCount: Int = 0
  open var maximumCircleOfConfusion: Float = 0
  open var focusDistance: Float = 0
  open var shutterOpenInterval: TimeInterval = 0
  open var sensorVerticalAperture: Float = 0
  open var sensorAspect: Float = 0
  private var _sensorEnlargement: vector_float2?; open var sensorEnlargement: vector_float2 { get { if let it = _sensorEnlargement { return it }; let it: vector_float2 = .init(); _sensorEnlargement = it; return it } set { _sensorEnlargement = newValue } }
  private var _sensorShift: vector_float2?; open var sensorShift: vector_float2 { get { if let it = _sensorShift { return it }; let it: vector_float2 = .init(); _sensorShift = it; return it } set { _sensorShift = newValue } }
  private var _flash: vector_float3?; open var flash: vector_float3 { get { if let it = _flash { return it }; let it: vector_float3 = .init(); _flash = it; return it } set { _flash = newValue } }
  private var _exposure: vector_float3?; open var exposure: vector_float3 { get { if let it = _exposure { return it }; let it: vector_float3 = .init(); _exposure = it; return it } set { _exposure = newValue } }
  private var _exposureCompression: vector_float2?; open var exposureCompression: vector_float2 { get { if let it = _exposureCompression { return it }; let it: vector_float2 = .init(); _exposureCompression = it; return it } set { _exposureCompression = newValue } }
  open func frameBoundingBox(_ a: MDLAxisAlignedBoundingBox, setNearAndFar: Bool) {  }
  open func look(at: vector_float3) {  }
  open func look(at: vector_float3, from: vector_float3) {  }
  open func ray(to: vector_int2, forViewPort: vector_int2) -> vector_float3 { .init() }
  open func bokehKernel(withSize: vector_int2) -> MDLTexture { MDLTexture() }
}
public enum MDLCameraProjection: UInt, Sendable {
  case orthographic
  case perspective
}
open class MDLStereoscopicCamera: MDLCamera, @unchecked Sendable {
  open var interPupillaryDistance: Float = 0
  open var overlap: Float = 0
  open var leftVergence: Float = 0
  open var rightVergence: Float = 0
  private var _leftViewMatrix: matrix_float4x4?; open var leftViewMatrix: matrix_float4x4 { get { if let it = _leftViewMatrix { return it }; let it: matrix_float4x4 = matrix_identity_float4x4; _leftViewMatrix = it; return it } set { _leftViewMatrix = newValue } }
  private var _leftProjectionMatrix: matrix_float4x4?; open var leftProjectionMatrix: matrix_float4x4 { get { if let it = _leftProjectionMatrix { return it }; let it: matrix_float4x4 = matrix_identity_float4x4; _leftProjectionMatrix = it; return it } set { _leftProjectionMatrix = newValue } }
  private var _rightViewMatrix: matrix_float4x4?; open var rightViewMatrix: matrix_float4x4 { get { if let it = _rightViewMatrix { return it }; let it: matrix_float4x4 = matrix_identity_float4x4; _rightViewMatrix = it; return it } set { _rightViewMatrix = newValue } }
  private var _rightProjectionMatrix: matrix_float4x4?; open var rightProjectionMatrix: matrix_float4x4 { get { if let it = _rightProjectionMatrix { return it }; let it: matrix_float4x4 = matrix_identity_float4x4; _rightProjectionMatrix = it; return it } set { _rightProjectionMatrix = newValue } }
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
open class MDLAnimatedMatrix4x4: MDLAnimatedValue, @unchecked Sendable {
  open var double4x4Array: [double4x4] = []
  open var float4x4Array: [float4x4] = []
  open func double4x4Value(atTime: TimeInterval) -> matrix_double4x4 { matrix_identity_double4x4 }
  open func float4x4Value(atTime: TimeInterval) -> matrix_float4x4 { matrix_identity_float4x4 }
  open func reset(double4Array: [double4x4], atTimes: [TimeInterval]) {  }
  open func reset(float4x4Array: [float4x4], atTimes: [TimeInterval]) {  }
  open func setDouble4x4(_ a: matrix_double4x4, atTime: TimeInterval) {  }
  open func setFloat4x4(_ a: matrix_float4x4, atTime: TimeInterval) {  }
}
open class MDLAnimatedQuaternion: MDLAnimatedValue, @unchecked Sendable {
  open var doubleQuaternionArray: [simd_quatd] = []
  open var floatQuaternionArray: [simd_quatf] = []
  open func doubleQuaternionValue(atTime: TimeInterval) -> simd_quatd { simd_quatd(ix: 0, iy: 0, iz: 0, r: 1) }
  open func floatQuaternionValue(atTime: TimeInterval) -> simd_quatf { simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) }
  open func reset(doubleQuaternionArray: [simd_quatd], atTimes: [TimeInterval]) {  }
  open func reset(floatQuaternionArray: [simd_quatf], atTimes: [TimeInterval]) {  }
  open func setDoubleQuaternion(_ a: simd_quatd, atTime: TimeInterval) {  }
  open func setFloatQuaternion(_ a: simd_quatf, atTime: TimeInterval) {  }
}
open class MDLAnimatedQuaternionArray: MDLAnimatedValue, @unchecked Sendable {
  open var doubleQuaternionArray: [simd_quatd] = []
  open var elementCount: Int = 0
  open var floatQuaternionArray: [simd_quatf] = []
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open func doubleQuaternionArray(atTime: TimeInterval) -> [simd_quatd] { [] }
  open func floatQuaternionArray(atTime: TimeInterval) -> [simd_quatf] { [] }
  open func reset(doubleQuaternionArray: [simd_quatd], atTimes: [TimeInterval]) {  }
  open func reset(floatQuaternionArray: [simd_quatf], atTimes: [TimeInterval]) {  }
  open func set(doubleQuaternionArray: [simd_quatd], atTime: TimeInterval) {  }
  open func set(floatQuaternionArray: [simd_quatf], atTime: TimeInterval) {  }
}
open class MDLAnimatedScalar: MDLAnimatedValue, @unchecked Sendable {
  open var doubleArray: [Double] = []
  open var floatArray: [Float] = []
  open func doubleValue(atTime: TimeInterval) -> Double { 0 }
  open func floatValue(atTime: TimeInterval) -> Float { 0 }
  open func reset(doubleArray: [Double], atTimes: [TimeInterval]) {  }
  open func reset(floatArray: [Float], atTimes: [TimeInterval]) {  }
  open func setDouble(_ a: Double, atTime: TimeInterval) {  }
  open func setFloat(_ a: Float, atTime: TimeInterval) {  }
}
open class MDLAnimatedScalarArray: MDLAnimatedValue, @unchecked Sendable {
  open var doubleArray: [Double] = []
  open var elementCount: Int = 0
  open var floatArray: [Float] = []
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open func doubleArray(atTime: TimeInterval) -> [Double] { [] }
  open func floatArray(atTime: TimeInterval) -> [Float] { [] }
  open func reset(doubleArray: [Double], atTimes: [TimeInterval]) {  }
  open func reset(floatArray: [Float], atTimes: [TimeInterval]) {  }
  open func set(doubleArray: [Double], atTime: TimeInterval) {  }
  open func set(floatArray: [Float], atTime: TimeInterval) {  }
}
open class MDLAnimatedValue: NSObject, @unchecked Sendable {
  open var interpolation: MDLAnimatedValueInterpolation = .constant
  open var keyTimes: [NSNumber] = []
  open var maximumTime: TimeInterval = 0
  open var minimumTime: TimeInterval = 0
  open var precision: MDLDataPrecision = .double
  open var timeSampleCount: Int = 0
  open var times: [TimeInterval] = []
  open func clear() {  }
  open func isAnimated() -> Bool { false }
}
open class MDLAnimatedVector2: MDLAnimatedValue, @unchecked Sendable {
  open var double2Array: [SIMD2<Double>] = []
  open var float2Array: [SIMD2<Float>] = []
  open func double2Value(atTime: TimeInterval) -> vector_double2 { .init() }
  open func float2Value(atTime: TimeInterval) -> vector_float2 { .init() }
  open func reset(double2Array: [SIMD2<Double>], atTimes: [TimeInterval]) {  }
  open func reset(float2Array: [SIMD2<Float>], atTimes: [TimeInterval]) {  }
  open func setDouble2(_ a: vector_double2, atTime: TimeInterval) {  }
  open func setFloat2(_ a: vector_float2, atTime: TimeInterval) {  }
}
open class MDLAnimatedVector3: MDLAnimatedValue, @unchecked Sendable {
  open var double3Array: [SIMD3<Double>] = []
  open var float3Array: [SIMD3<Float>] = []
  open func double3Value(atTime: TimeInterval) -> vector_double3 { .init() }
  open func float3Value(atTime: TimeInterval) -> vector_float3 { .init() }
  open func reset(double3Array: [SIMD3<Double>], atTimes: [TimeInterval]) {  }
  open func reset(float3Array: [SIMD3<Float>], atTimes: [TimeInterval]) {  }
  open func setDouble3(_ a: vector_double3, atTime: TimeInterval) {  }
  open func setFloat3(_ a: vector_float3, atTime: TimeInterval) {  }
}
open class MDLAnimatedVector3Array: MDLAnimatedValue, @unchecked Sendable {
  open var double3Array: [SIMD3<Double>] = []
  open var elementCount: Int = 0
  open var float3Array: [SIMD3<Float>] = []
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open func double3Array(atTime: TimeInterval) -> [SIMD3<Double>] { [] }
  open func float3Array(atTime: TimeInterval) -> [SIMD3<Float>] { [] }
  open func reset(double3Array: [SIMD3<Double>], atTimes: [TimeInterval]) {  }
  open func reset(float3Array: [SIMD3<Float>], atTimes: [TimeInterval]) {  }
  open func set(double3Array: [SIMD3<Double>], atTime: TimeInterval) {  }
  open func set(float3Array: [SIMD3<Float>], atTime: TimeInterval) {  }
}
open class MDLAnimatedVector4: MDLAnimatedValue, @unchecked Sendable {
  open var double4Array: [SIMD4<Double>] = []
  open var float4Array: [SIMD4<Float>] = []
  open func double4Value(atTime: TimeInterval) -> vector_double4 { .init() }
  open func float4Value(atTime: TimeInterval) -> vector_float4 { .init() }
  open func reset(double4Array: [SIMD4<Double>], atTimes: [TimeInterval]) {  }
  open func reset(float4Array: [SIMD4<Float>], atTimes: [TimeInterval]) {  }
  open func setDouble4(_ a: vector_double4, atTime: TimeInterval) {  }
  open func setFloat4(_ a: vector_float4, atTime: TimeInterval) {  }
}
open class MDLAnimationBindComponent: NSObject, @unchecked Sendable {
  private var _geometryBindTransform: matrix_double4x4?; open var geometryBindTransform: matrix_double4x4 { get { if let it = _geometryBindTransform { return it }; let it: matrix_double4x4 = matrix_identity_double4x4; _geometryBindTransform = it; return it } set { _geometryBindTransform = newValue } }
  open var jointAnimation: (any MDLJointAnimation)? = nil
  open var jointPaths: [String]? = nil
  open var skeleton: MDLSkeleton? = nil
}
open class MDLMatrix4x4Array: NSObject, @unchecked Sendable {
  open var double4x4Array: [double4x4] = []
  open var elementCount: Int = 0
  open var float4x4Array: [float4x4] = []
  open var precision: MDLDataPrecision = .double
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open func clear() {  }
}
open class MDLPackedJointAnimation: MDLObject, @unchecked Sendable {
  open var jointPaths: [String] = []
  private var _rotations: MDLAnimatedQuaternionArray?; open var rotations: MDLAnimatedQuaternionArray { get { if let it = _rotations { return it }; let it: MDLAnimatedQuaternionArray = MDLAnimatedQuaternionArray(); _rotations = it; return it } set { _rotations = newValue } }
  private var _scales: MDLAnimatedVector3Array?; open var scales: MDLAnimatedVector3Array { get { if let it = _scales { return it }; let it: MDLAnimatedVector3Array = MDLAnimatedVector3Array(); _scales = it; return it } set { _scales = newValue } }
  private var _translations: MDLAnimatedVector3Array?; open var translations: MDLAnimatedVector3Array { get { if let it = _translations { return it }; let it: MDLAnimatedVector3Array = MDLAnimatedVector3Array(); _translations = it; return it } set { _translations = newValue } }
  public convenience init(name: String, jointPaths: [String]) { self.init(); self.jointPaths = jointPaths }
}
open class MDLSkeleton: MDLObject, @unchecked Sendable {
  private var _jointBindTransforms: MDLMatrix4x4Array?; open var jointBindTransforms: MDLMatrix4x4Array { get { if let it = _jointBindTransforms { return it }; let it: MDLMatrix4x4Array = MDLMatrix4x4Array(); _jointBindTransforms = it; return it } set { _jointBindTransforms = newValue } }
  open var jointPaths: [String] = []
  private var _jointRestTransforms: MDLMatrix4x4Array?; open var jointRestTransforms: MDLMatrix4x4Array { get { if let it = _jointRestTransforms { return it }; let it: MDLMatrix4x4Array = MDLMatrix4x4Array(); _jointRestTransforms = it; return it } set { _jointRestTransforms = newValue } }
  public convenience init(name: String, jointPaths: [String]) { self.init(); self.jointPaths = jointPaths }
}
open class MDLTransformMatrixOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedMatrix4x4?; open var animatedValue: MDLAnimatedMatrix4x4 { get { if let it = _animatedValue { return it }; let it: MDLAnimatedMatrix4x4 = MDLAnimatedMatrix4x4(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformOrientOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedQuaternion?; open var animatedValue: MDLAnimatedQuaternion { get { if let it = _animatedValue { return it }; let it: MDLAnimatedQuaternion = MDLAnimatedQuaternion(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformRotateOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedVector3?; open var animatedValue: MDLAnimatedVector3 { get { if let it = _animatedValue { return it }; let it: MDLAnimatedVector3 = MDLAnimatedVector3(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformRotateXOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedScalar?; open var animatedValue: MDLAnimatedScalar { get { if let it = _animatedValue { return it }; let it: MDLAnimatedScalar = MDLAnimatedScalar(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformRotateYOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedScalar?; open var animatedValue: MDLAnimatedScalar { get { if let it = _animatedValue { return it }; let it: MDLAnimatedScalar = MDLAnimatedScalar(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformRotateZOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedScalar?; open var animatedValue: MDLAnimatedScalar { get { if let it = _animatedValue { return it }; let it: MDLAnimatedScalar = MDLAnimatedScalar(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformScaleOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedVector3?; open var animatedValue: MDLAnimatedVector3 { get { if let it = _animatedValue { return it }; let it: MDLAnimatedVector3 = MDLAnimatedVector3(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLTransformTranslateOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedVector3?; open var animatedValue: MDLAnimatedVector3 { get { if let it = _animatedValue { return it }; let it: MDLAnimatedVector3 = MDLAnimatedVector3(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLUtility: NSObject, @unchecked Sendable {
  public static func convert(toUSDZ: URL, writeTo: URL) {  }
}
public protocol MDLJointAnimation: NSObjectProtocol {
}
public protocol MDLTransformOp: NSObjectProtocol {
  var name: String { get }
  func double4x4(atTime: TimeInterval) -> matrix_double4x4
  func float4x4(atTime: TimeInterval) -> matrix_float4x4
  func isInverseOp() -> Bool
}
extension MDLTransformOp {
  public var name: String { "" }
  public func double4x4(atTime: TimeInterval) -> matrix_double4x4 { matrix_identity_double4x4 }
  public func float4x4(atTime: TimeInterval) -> matrix_float4x4 { matrix_identity_float4x4 }
  public func isInverseOp() -> Bool { false }
}
public let kUTTypeAlembic: String = "kUTTypeAlembic"
public let kUTType3dObject: String = "kUTType3dObject"
public let kUTTypePolygon: String = "kUTTypePolygon"
public let kUTTypeStereolithography: String = "kUTTypeStereolithography"
public let kUTTypeUniversalSceneDescription: String = "kUTTypeUniversalSceneDescription"
public let kUTTypeUniversalSceneDescriptionMobile: String = "kUTTypeUniversalSceneDescriptionMobile"
open class MDLTransformStack: NSObject, @unchecked Sendable {
  open var keyTimes: [NSNumber] = []
  open var transformOps: [any MDLTransformOp] = []
  open func addMatrixOp(_ a: String, inverse: Bool) -> MDLTransformMatrixOp { MDLTransformMatrixOp() }
  open func addOrientOp(_ a: String, inverse: Bool) -> MDLTransformOrientOp { MDLTransformOrientOp() }
  open func addRotateOp(_ a: String, order: MDLTransformOpRotationOrder, inverse: Bool) -> MDLTransformRotateOp { MDLTransformRotateOp() }
  open func addRotateXOp(_ a: String, inverse: Bool) -> MDLTransformRotateXOp { MDLTransformRotateXOp() }
  open func addRotateYOp(_ a: String, inverse: Bool) -> MDLTransformRotateYOp { MDLTransformRotateYOp() }
  open func addRotateZOp(_ a: String, inverse: Bool) -> MDLTransformRotateZOp { MDLTransformRotateZOp() }
  open func addScaleOp(_ a: String, inverse: Bool) -> MDLTransformScaleOp { MDLTransformScaleOp() }
  open func addTranslateOp(_ a: String, inverse: Bool) -> MDLTransformTranslateOp { MDLTransformTranslateOp() }
  open func animatedValue(withName: String) -> MDLAnimatedValue { MDLAnimatedValue() }
  open func count() -> Int { 0 }
  open func double4x4(atTime: TimeInterval) -> matrix_double4x4 { matrix_identity_double4x4 }
  open func float4x4(atTime: TimeInterval) -> matrix_float4x4 { matrix_identity_float4x4 }
}
