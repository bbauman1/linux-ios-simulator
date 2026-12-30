// The names of Apple's ModelIO, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
@_exported import simd
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ModelIO: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MDLAsset: NSObject, @unchecked Sendable {
  open var count: Int = 0
  private var _boundingBox: MDLAxisAlignedBoundingBox?; open var boundingBox: MDLAxisAlignedBoundingBox { get { if let it = _boundingBox { return it }; let it: MDLAxisAlignedBoundingBox = MDLAxisAlignedBoundingBox(); _boundingBox = it; return it } set { _boundingBox = newValue } }
  open var url: URL? = nil
  private var _bufferAllocator: (any MDLMeshBufferAllocator)?; open var bufferAllocator: any MDLMeshBufferAllocator { get { _bufferAllocator ?? _missing() } set { _bufferAllocator = newValue } }
  open var vertexDescriptor: MDLVertexDescriptor? = nil
  private var _masters: (any MDLObjectContainerComponent)?; open var masters: any MDLObjectContainerComponent { get { _masters ?? _missing() } set { _masters = newValue } }
  open var frameInterval: TimeInterval = 0
  open var startTime: TimeInterval = 0
  open var endTime: TimeInterval = 0
  private var _animations: (any MDLObjectContainerComponent)?; open var animations: any MDLObjectContainerComponent { get { _animations ?? _missing() } set { _animations = newValue } }
  private var _originals: (any MDLObjectContainerComponent)?; open var originals: any MDLObjectContainerComponent { get { _originals ?? _missing() } set { _originals = newValue } }
  open var resolver: (any MDLAssetResolver)? = nil
  private var _upAxis: vector_float3?; open var upAxis: vector_float3 { get { if let it = _upAxis { return it }; let it: vector_float3 = .init(); _upAxis = it; return it } set { _upAxis = newValue } }
  public convenience init(url: URL) { self.init(); self.url = url }
  public convenience init(bufferAllocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(url: URL? = nil, vertexDescriptor: MDLVertexDescriptor? = nil, bufferAllocator: (any MDLMeshBufferAllocator)? = nil) { self.init(); self.url = url; self.vertexDescriptor = vertexDescriptor }
  public convenience init(url: URL, vertexDescriptor: MDLVertexDescriptor? = nil, bufferAllocator: (any MDLMeshBufferAllocator)? = nil, preserveTopology: Bool, error: UnsafeMutablePointer<NSError?>? = nil) { self.init(); self.url = url; self.vertexDescriptor = vertexDescriptor }
  public convenience init(URL: URL) { self.init() }
  public convenience init(URL: URL? = nil, vertexDescriptor: MDLVertexDescriptor? = nil, bufferAllocator: (any MDLMeshBufferAllocator)? = nil) { self.init(); self.vertexDescriptor = vertexDescriptor }
  public convenience init(URL: URL, vertexDescriptor: MDLVertexDescriptor? = nil, bufferAllocator: (any MDLMeshBufferAllocator)? = nil, preserveTopology: Bool, error: UnsafeMutablePointer<NSError?>? = nil) { self.init(); self.vertexDescriptor = vertexDescriptor }
  public static func canImportFileExtension(_ a: String) -> Bool { false }
  public static func canExportFileExtension(_ a: String) -> Bool { false }
  open func export(to: URL) throws { throw _unavailable() }
  open func object(at: Int) -> MDLObject { MDLObject() }
  open func childObjects(of: AnyClass) -> [MDLObject] { [] }
  open func add(_ a: MDLObject) {  }
  open func remove(_ a: MDLObject) {  }
  open func boundingBox(atTime: TimeInterval) -> MDLAxisAlignedBoundingBox { MDLAxisAlignedBoundingBox() }
  public static func placeLightProbes(withDensity: Float, heuristic: MDLProbePlacement, using: any MDLLightProbeIrradianceDataSource) -> [MDLLightProbe] { [] }
  open func loadTextures() {  }
  open func object(atPath: String) -> MDLObject { MDLObject() }
}
public enum MDLProbePlacement: Int, Sendable {
  case irradianceDistribution
  case uniformGrid
}
open class MDLObject: NSObject, @unchecked Sendable {
  open var parent: MDLObject? = nil
  private var _children: (any MDLObjectContainerComponent)?; open var children: any MDLObjectContainerComponent { get { _children ?? _missing() } set { _children = newValue } }
  open var path: String = ""
  open var transform: (any MDLTransformComponent)? = nil
  open var hidden: Bool = false
  open var instance: MDLObject? = nil
  open var components: [any MDLComponent] = []
  open func addChild(_ a: MDLObject) {  }
  open func enumerateChildObjects(of: AnyClass, root: MDLObject, using: @escaping (MDLObject, UnsafeMutablePointer<ObjCBool>) -> Void, stopPointer: UnsafeMutablePointer<ObjCBool>) {  }
  open func atPath(_ a: String) -> MDLObject { MDLObject() }
  open func boundingBox(atTime: TimeInterval) -> MDLAxisAlignedBoundingBox { MDLAxisAlignedBoundingBox() }
}
public struct MDLAxisAlignedBoundingBox: @unchecked Sendable {
  private var _maxBounds: vector_float3?; public var maxBounds: vector_float3 { get { _maxBounds ?? .init() } set { _maxBounds = newValue } }
  private var _minBounds: vector_float3?; public var minBounds: vector_float3 { get { _minBounds ?? .init() } set { _minBounds = newValue } }
  public init() {  }
  public init(maxBounds: vector_float3, minBounds: vector_float3) { self.maxBounds = maxBounds; self.minBounds = minBounds }
}
open class MDLTransform: NSObject, @unchecked Sendable {
  private var _translation: vector_float3?; open var translation: vector_float3 { get { if let it = _translation { return it }; let it: vector_float3 = .init(); _translation = it; return it } set { _translation = newValue } }
  private var _rotation: vector_float3?; open var rotation: vector_float3 { get { if let it = _rotation { return it }; let it: vector_float3 = .init(); _rotation = it; return it } set { _rotation = newValue } }
  private var _scale: vector_float3?; open var scale: vector_float3 { get { if let it = _scale { return it }; let it: vector_float3 = .init(); _scale = it; return it } set { _scale = newValue } }
  private var _shear: vector_float3?; open var shear: vector_float3 { get { if let it = _shear { return it }; let it: vector_float3 = .init(); _shear = it; return it } set { _shear = newValue } }
  public convenience init(identity: ()) { self.init() }
  public convenience init(matrix: matrix_float4x4) { self.init() }
  public convenience init(transformComponent: any MDLTransformComponent) { self.init() }
  public convenience init(matrix: matrix_float4x4, resetsTransform: Bool) { self.init() }
  public convenience init(transformComponent: any MDLTransformComponent, resetsTransform: Bool) { self.init() }
  open func setIdentity() {  }
  open func translation(atTime: TimeInterval) -> vector_float3 { .init() }
  open func setTranslation(_ a: vector_float3, forTime: TimeInterval) {  }
  open func rotation(atTime: TimeInterval) -> vector_float3 { .init() }
  open func rotationMatrix(atTime: TimeInterval) -> matrix_float4x4 { matrix_identity_float4x4 }
  open func setRotation(_ a: vector_float3, forTime: TimeInterval) {  }
  open func scale(atTime: TimeInterval) -> vector_float3 { .init() }
  open func setScale(_ a: vector_float3, forTime: TimeInterval) {  }
  open func shear(atTime: TimeInterval) -> vector_float3 { .init() }
  open func setShear(_ a: vector_float3, forTime: TimeInterval) {  }
  open func setMatrix(_ a: matrix_float4x4, forTime: TimeInterval) {  }
}
open class MDLMesh: MDLObject, @unchecked Sendable {
  private var _boundingBox: MDLAxisAlignedBoundingBox?; open var boundingBox: MDLAxisAlignedBoundingBox { get { if let it = _boundingBox { return it }; let it: MDLAxisAlignedBoundingBox = MDLAxisAlignedBoundingBox(); _boundingBox = it; return it } set { _boundingBox = newValue } }
  open var submeshes: NSMutableArray? = nil
  open var vertexBuffers: [any MDLMeshBuffer] = []
  open var vertexCount: Int = 0
  private var _vertexDescriptor: MDLVertexDescriptor?; open var vertexDescriptor: MDLVertexDescriptor { get { if let it = _vertexDescriptor { return it }; let it: MDLVertexDescriptor = MDLVertexDescriptor(); _vertexDescriptor = it; return it } set { _vertexDescriptor = newValue } }
  private var _allocator: (any MDLMeshBufferAllocator)?; open var allocator: any MDLMeshBufferAllocator { get { _allocator ?? _missing() } set { _allocator = newValue } }
  public convenience init(vertexBuffer: any MDLMeshBuffer, vertexCount: Int, descriptor: MDLVertexDescriptor, submeshes: [MDLSubmesh]) { self.init(); self.vertexCount = vertexCount }
  public convenience init(vertexBuffers: [any MDLMeshBuffer], vertexCount: Int, descriptor: MDLVertexDescriptor, submeshes: [MDLSubmesh]) { self.init(); self.vertexBuffers = vertexBuffers; self.vertexCount = vertexCount }
  public convenience init(bufferAllocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(meshBySubdividingMesh: MDLMesh, submeshIndex: Int32, subdivisionLevels: UInt32, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(boxWithExtent: vector_float3, segments: vector_uint3, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(sphereWithExtent: vector_float3, segments: vector_uint2, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(cylinderWithExtent: vector_float3, segments: vector_uint2, inwardNormals: Bool, topCap: Bool, bottomCap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(coneWithExtent: vector_float3, segments: vector_uint2, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(planeWithExtent: vector_float3, segments: vector_uint2, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(icosahedronWithExtent: vector_float3, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(capsuleWithExtent: vector_float3, cylinderSegments: vector_uint2, hemisphereSegments: Int32, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public convenience init(hemisphereWithExtent: vector_float3, segments: vector_uint2, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) { self.init() }
  public static func newSubdividedMesh(_ a: MDLMesh, submeshIndex: Int, subdivisionLevels: Int) -> Self? { nil }
  open func addAttribute(withName: String, format: MDLVertexFormat) {  }
  open func addAttribute(withName: String, format: MDLVertexFormat, type: String, data: Data, stride: Int) {  }
  open func addAttribute(withName: String, format: MDLVertexFormat, type: String, data: Data, stride: Int, time: TimeInterval) {  }
  open func removeAttributeNamed(_ a: String) {  }
  open func replaceAttributeNamed(_ a: String, with: MDLVertexAttributeData) {  }
  open func updateAttributeNamed(_ a: String, with: MDLVertexAttributeData) {  }
  open func addUnwrappedTextureCoordinates(forAttributeNamed: String) {  }
  open func vertexAttributeData(forAttributeNamed: String) -> MDLVertexAttributeData? { nil }
  open func vertexAttributeData(forAttributeNamed: String, as b: MDLVertexFormat) -> MDLVertexAttributeData? { nil }
  open func addNormals(withAttributeNamed: String? = nil, creaseThreshold: Float) {  }
  open func addTangentBasis(forTextureCoordinateAttributeNamed: String, tangentAttributeNamed: String, bitangentAttributeNamed: String? = nil) {  }
  open func addTangentBasis(forTextureCoordinateAttributeNamed: String, normalAttributeNamed: String, tangentAttributeNamed: String) {  }
  open func makeVerticesUnique() {  }
  open func generateAmbientOcclusionTexture(withQuality: Float, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateAmbientOcclusionTexture(withSize: vector_int2, raysPerSample: Int, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateAmbientOcclusionVertexColors(withQuality: Float, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { false }
  open func generateAmbientOcclusionVertexColors(withRaysPerSample: Int, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { false }
  open func generateLightMapTexture(withQuality: Float, lightsToConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateLightMapTexture(withTextureSize: vector_int2, lightsToConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateLightMapVertexColorsWithLights(toConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { false }
  public static func newBox(withDimensions: vector_float3, segments: vector_uint3, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newBox") }
  public static func newEllipsoid(withRadii: vector_float3, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, hemisphere: Bool, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newEllipsoid") }
  public static func newCylinder(withHeight: Float, radii: vector_float2, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newCylinder") }
  public static func newEllipticalCone(withHeight: Float, radii: vector_float2, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newEllipticalCone") }
  public static func newPlane(withDimensions: vector_float2, segments: vector_uint2, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newPlane") }
  public static func newCapsule(withHeight: Float, radii: vector_float2, radialSegments: Int, verticalSegments: Int, hemisphereSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newCapsule") }
  public static func newIcosahedron(withRadius: Float, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newIcosahedron") }
  public static func newIcosahedron(withRadius: Float, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)? = nil) -> Self { _missing("newIcosahedron") }
  open func addOrthTanBasis(forTextureCoordinateAttributeNamed: String, normalAttributeNamed: String, tangentAttributeNamed: String) {  }
  open func flipTextureCoordinates(inAttributeNamed: String) {  }
  open func makeVerticesUniqueAndReturnError() throws { throw _unavailable() }
}
open class MDLSubmesh: NSObject, @unchecked Sendable {
  private var _indexBuffer: (any MDLMeshBuffer)?; open var indexBuffer: any MDLMeshBuffer { get { _indexBuffer ?? _missing() } set { _indexBuffer = newValue } }
  open var indexCount: Int = 0
  open var indexType: MDLIndexBitDepth = .invalid
  open var geometryType: MDLGeometryType = .points
  open var topology: MDLSubmeshTopology? = nil
  open var material: MDLMaterial? = nil
  open var name: String = ""
  public convenience init(indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial? = nil) { self.init(); self.indexBuffer = indexBuffer; self.indexCount = indexCount; self.indexType = indexType; self.geometryType = geometryType; self.material = material }
  public convenience init(name: String, indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial? = nil) { self.init(); self.name = name; self.indexBuffer = indexBuffer; self.indexCount = indexCount; self.indexType = indexType; self.geometryType = geometryType; self.material = material }
  public convenience init(name: String, indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial? = nil, topology: MDLSubmeshTopology? = nil) { self.init(); self.name = name; self.indexBuffer = indexBuffer; self.indexCount = indexCount; self.indexType = indexType; self.geometryType = geometryType; self.material = material; self.topology = topology }
  public convenience init?(mdlSubmesh: MDLSubmesh, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType) { self.init(); self.indexType = indexType; self.geometryType = geometryType }
  public convenience init?(MDLSubmesh: MDLSubmesh, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType) { self.init(); self.indexType = indexType; self.geometryType = geometryType }
  open func indexBuffer(asIndexType: MDLIndexBitDepth) -> any MDLMeshBuffer { _missing("indexBuffer") }
}
public enum MDLIndexBitDepth: UInt, Sendable {
  case invalid
  case uInt8
  case uInt16
  case uInt32
  public static var uint16: MDLIndexBitDepth { .invalid }
  public static var uint32: MDLIndexBitDepth { .invalid }
  public static var uint8: MDLIndexBitDepth { .invalid }
}
public enum MDLGeometryType: Int, Sendable {
  case points
  case lines
  case triangles
  case triangleStrips
  case quads
  case variableTopology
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
public protocol MDLNamed: NSObjectProtocol {
  var name: String { get }
}
extension MDLNamed {
  public var name: String { "" }
}
public protocol MDLMeshBuffer: NSObjectProtocol {
  func fill(_ a: Data, offset: Int)
  func map() -> MDLMeshBufferMap
  var length: Int { get }
  var allocator: any MDLMeshBufferAllocator { get }
  var zone: any MDLMeshBufferZone { get }
  var type: MDLMeshBufferType { get }
}
extension MDLMeshBuffer {
  public func fill(_ a: Data, offset: Int) {  }
  public func map() -> MDLMeshBufferMap { MDLMeshBufferMap() }
  public var length: Int { 0 }
  public var type: MDLMeshBufferType { .vertex }
}
public enum MDLMeshBufferType: UInt, Sendable {
  case vertex
  case index
  case custom
}
public protocol MDLMeshBufferAllocator: NSObjectProtocol {
  func newZone(_ a: Int) -> any MDLMeshBufferZone
  func newZoneForBuffers(withSize: [NSNumber], andType: [NSNumber]) -> any MDLMeshBufferZone
  func newBuffer(_ a: Int, type: MDLMeshBufferType) -> any MDLMeshBuffer
  func newBuffer(from: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)?
  func newBuffer(with: Data, type: MDLMeshBufferType) -> any MDLMeshBuffer
  func newBuffer(from: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)?
}
extension MDLMeshBufferAllocator {
  public func newBuffer(from: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { nil }
  public func newBuffer(from: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { nil }
}
open class MDLMeshBufferData: NSObject, @unchecked Sendable {
  open var data: Data = Data()
  public convenience init(type: MDLMeshBufferType, data: Data? = nil) { self.init() }
  public convenience init(type: MDLMeshBufferType, length: Int) { self.init() }
}
open class MDLMeshBufferDataAllocator: NSObject, @unchecked Sendable {
}
open class MDLMeshBufferMap: NSObject, @unchecked Sendable {
  private var _bytes: UnsafeMutableRawPointer?; open var bytes: UnsafeMutableRawPointer { get { _bytes ?? _missing() } set { _bytes = newValue } }
  public convenience init(bytes: UnsafeMutableRawPointer, deallocator: (() -> Void)? = nil) { self.init(); self.bytes = bytes }
}
public protocol MDLMeshBufferZone: NSObjectProtocol {
  var allocator: any MDLMeshBufferAllocator { get }
  var capacity: Int { get }
}
extension MDLMeshBufferZone {
  public var capacity: Int { 0 }
}
open class MDLMeshBufferZoneDefault: NSObject, @unchecked Sendable {
  private var _allocator: (any MDLMeshBufferAllocator)?; open var allocator: any MDLMeshBufferAllocator { get { _allocator ?? _missing() } set { _allocator = newValue } }
  open var capacity: Int = 0
}
open class MDLVertexAttribute: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var format: MDLVertexFormat = .invalid
  open var offset: Int = 0
  open var bufferIndex: Int = 0
  private var _initializationValue: vector_float4?; open var initializationValue: vector_float4 { get { if let it = _initializationValue { return it }; let it: vector_float4 = .init(); _initializationValue = it; return it } set { _initializationValue = newValue } }
  open var time: TimeInterval = 0
  public convenience init(name: String, format: MDLVertexFormat, offset: Int, bufferIndex: Int) { self.init(); self.name = name; self.format = format; self.offset = offset; self.bufferIndex = bufferIndex }
}
public enum MDLVertexFormat: UInt, Sendable {
  case invalid
  case packedBit
  case uCharBits
  case charBits
  case uCharNormalizedBits
  case charNormalizedBits
  case uShortBits
  case shortBits
  case uShortNormalizedBits
  case shortNormalizedBits
  case uIntBits
  case intBits
  case halfBits
  case floatBits
  case uChar
  case uChar2
  case uChar3
  case uChar4
  case char
  case char2
  case char3
  case char4
  case uCharNormalized
  case uChar2Normalized
  case uChar3Normalized
  case uChar4Normalized
  case charNormalized
  case char2Normalized
  case char3Normalized
  case char4Normalized
  case uShort
  case uShort2
  case uShort3
  case uShort4
  case short
  case short2
  case short3
  case short4
  case uShortNormalized
  case uShort2Normalized
  case uShort3Normalized
  case uShort4Normalized
  case shortNormalized
  case short2Normalized
  case short3Normalized
  case short4Normalized
  case uInt
  case uInt2
  case uInt3
  case uInt4
  case int
  case int2
  case int3
  case int4
  case half
  case half2
  case half3
  case half4
  case float
  case float2
  case float3
  case float4
  case int1010102Normalized
  case uInt1010102Normalized
}
open class MDLVertexAttributeData: NSObject, @unchecked Sendable {
  private var _dataStart: UnsafeMutableRawPointer?; open var dataStart: UnsafeMutableRawPointer { get { _dataStart ?? _missing() } set { _dataStart = newValue } }
  open var stride: Int = 0
  open var format: MDLVertexFormat = .invalid
  open var bufferSize: Int = 0
  private var _map: MDLMeshBufferMap?; open var map: MDLMeshBufferMap { get { if let it = _map { return it }; let it: MDLMeshBufferMap = MDLMeshBufferMap(); _map = it; return it } set { _map = newValue } }
}
open class MDLVertexBufferLayout: NSObject, @unchecked Sendable {
  open var stride: Int = 0
  public convenience init(stride: Int) { self.init(); self.stride = stride }
}
open class MDLVertexDescriptor: NSObject, @unchecked Sendable {
  private var _attributes: NSMutableArray?; open var attributes: NSMutableArray { get { _attributes ?? _missing() } set { _attributes = newValue } }
  private var _layouts: NSMutableArray?; open var layouts: NSMutableArray { get { _layouts ?? _missing() } set { _layouts = newValue } }
  public convenience init(vertexDescriptor: MDLVertexDescriptor) { self.init() }
  open func attributeNamed(_ a: String) -> MDLVertexAttribute? { nil }
  open func addOrReplaceAttribute(_ a: MDLVertexAttribute) {  }
  open func setPackedOffsets() {  }
  open func setPackedStrides() {  }
  open func reset() {  }
  open func removeAttributeNamed(_ a: String) {  }
}
open class MDLMaterial: NSObject, @unchecked Sendable {
  open var materialFace: MDLMaterialFace = .back
  open var name: String = ""
  private var _scatteringFunction: MDLScatteringFunction?; open var scatteringFunction: MDLScatteringFunction { get { if let it = _scatteringFunction { return it }; let it: MDLScatteringFunction = MDLScatteringFunction(); _scatteringFunction = it; return it } set { _scatteringFunction = newValue } }
  open var base: MDLMaterial? = nil
  open var count: Int = 0
  public convenience init(name: String, scatteringFunction: MDLScatteringFunction) { self.init(); self.name = name; self.scatteringFunction = scatteringFunction }
  open func propertyNamed(_ a: String) -> MDLMaterialProperty? { nil }
  open func property(with: MDLMaterialSemantic) -> MDLMaterialProperty? { nil }
  open func properties(with: MDLMaterialSemantic) -> [MDLMaterialProperty] { [] }
  open func setProperty(_ a: MDLMaterialProperty) {  }
  open func remove(_ a: MDLMaterialProperty) {  }
  open func removeAllProperties() {  }
  open func loadTextures(using: any MDLAssetResolver) {  }
  open func resolveTextures(with: any MDLAssetResolver) {  }
}
open class MDLMaterialProperty: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var semantic: MDLMaterialSemantic = .none
  open var type: MDLMaterialPropertyType = .none
  open var stringValue: String? = nil
  open var urlValue: URL? = nil
  open var textureSamplerValue: MDLTextureSampler? = nil
  open var color: CGColor? = nil
  open var floatValue: Float = 0
  private var _float2Value: vector_float2?; open var float2Value: vector_float2 { get { if let it = _float2Value { return it }; let it: vector_float2 = .init(); _float2Value = it; return it } set { _float2Value = newValue } }
  private var _float3Value: vector_float3?; open var float3Value: vector_float3 { get { if let it = _float3Value { return it }; let it: vector_float3 = .init(); _float3Value = it; return it } set { _float3Value = newValue } }
  private var _float4Value: vector_float4?; open var float4Value: vector_float4 { get { if let it = _float4Value { return it }; let it: vector_float4 = .init(); _float4Value = it; return it } set { _float4Value = newValue } }
  private var _matrix4x4: matrix_float4x4?; open var matrix4x4: matrix_float4x4 { get { if let it = _matrix4x4 { return it }; let it: matrix_float4x4 = matrix_identity_float4x4; _matrix4x4 = it; return it } set { _matrix4x4 = newValue } }
  open var luminance: Float = 0
  public convenience init(name: String, semantic: MDLMaterialSemantic) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, string: String? = nil) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, url: URL? = nil) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, textureSampler: MDLTextureSampler? = nil) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, color: CGColor) { self.init(); self.name = name; self.semantic = semantic; self.color = color }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float: Float) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float2: vector_float2) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float3: vector_float3) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, float4: vector_float4) { self.init(); self.name = name; self.semantic = semantic }
  public convenience init(name: String, semantic: MDLMaterialSemantic, matrix4x4: matrix_float4x4) { self.init(); self.name = name; self.semantic = semantic; self.matrix4x4 = matrix4x4 }
  public convenience init(name: String, semantic: MDLMaterialSemantic, URL: URL? = nil) { self.init(); self.name = name; self.semantic = semantic }
  open func setProperties(_ a: MDLMaterialProperty) {  }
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
public enum MDLMaterialPropertyType: UInt, Sendable {
  case none
  case string
  case URL
  case texture
  case color
  case float
  case float2
  case float3
  case float4
  case matrix44
  case buffer
}
open class MDLMaterialPropertyConnection: NSObject, @unchecked Sendable {
  open var input: MDLMaterialProperty? = nil
  open var output: MDLMaterialProperty? = nil
  public convenience init(output: MDLMaterialProperty, input: MDLMaterialProperty) { self.init(); self.output = output; self.input = input }
}
open class MDLMaterialPropertyGraph: NSObject, @unchecked Sendable {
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
open class MDLScatteringFunction: NSObject, @unchecked Sendable {
  open var name: String = ""
  private var _baseColor: MDLMaterialProperty?; open var baseColor: MDLMaterialProperty { get { if let it = _baseColor { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _baseColor = it; return it } set { _baseColor = newValue } }
  private var _emission: MDLMaterialProperty?; open var emission: MDLMaterialProperty { get { if let it = _emission { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _emission = it; return it } set { _emission = newValue } }
  private var _specular: MDLMaterialProperty?; open var specular: MDLMaterialProperty { get { if let it = _specular { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _specular = it; return it } set { _specular = newValue } }
  private var _materialIndexOfRefraction: MDLMaterialProperty?; open var materialIndexOfRefraction: MDLMaterialProperty { get { if let it = _materialIndexOfRefraction { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _materialIndexOfRefraction = it; return it } set { _materialIndexOfRefraction = newValue } }
  private var _interfaceIndexOfRefraction: MDLMaterialProperty?; open var interfaceIndexOfRefraction: MDLMaterialProperty { get { if let it = _interfaceIndexOfRefraction { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _interfaceIndexOfRefraction = it; return it } set { _interfaceIndexOfRefraction = newValue } }
  private var _normal: MDLMaterialProperty?; open var normal: MDLMaterialProperty { get { if let it = _normal { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _normal = it; return it } set { _normal = newValue } }
  private var _ambientOcclusion: MDLMaterialProperty?; open var ambientOcclusion: MDLMaterialProperty { get { if let it = _ambientOcclusion { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _ambientOcclusion = it; return it } set { _ambientOcclusion = newValue } }
  private var _ambientOcclusionScale: MDLMaterialProperty?; open var ambientOcclusionScale: MDLMaterialProperty { get { if let it = _ambientOcclusionScale { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _ambientOcclusionScale = it; return it } set { _ambientOcclusionScale = newValue } }
}
open class MDLPhysicallyPlausibleScatteringFunction: MDLScatteringFunction, @unchecked Sendable {
  private var _subsurface: MDLMaterialProperty?; open var subsurface: MDLMaterialProperty { get { if let it = _subsurface { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _subsurface = it; return it } set { _subsurface = newValue } }
  private var _metallic: MDLMaterialProperty?; open var metallic: MDLMaterialProperty { get { if let it = _metallic { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _metallic = it; return it } set { _metallic = newValue } }
  private var _specularAmount: MDLMaterialProperty?; open var specularAmount: MDLMaterialProperty { get { if let it = _specularAmount { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _specularAmount = it; return it } set { _specularAmount = newValue } }
  private var _specularTint: MDLMaterialProperty?; open var specularTint: MDLMaterialProperty { get { if let it = _specularTint { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _specularTint = it; return it } set { _specularTint = newValue } }
  private var _roughness: MDLMaterialProperty?; open var roughness: MDLMaterialProperty { get { if let it = _roughness { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _roughness = it; return it } set { _roughness = newValue } }
  private var _anisotropic: MDLMaterialProperty?; open var anisotropic: MDLMaterialProperty { get { if let it = _anisotropic { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _anisotropic = it; return it } set { _anisotropic = newValue } }
  private var _anisotropicRotation: MDLMaterialProperty?; open var anisotropicRotation: MDLMaterialProperty { get { if let it = _anisotropicRotation { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _anisotropicRotation = it; return it } set { _anisotropicRotation = newValue } }
  private var _sheen: MDLMaterialProperty?; open var sheen: MDLMaterialProperty { get { if let it = _sheen { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _sheen = it; return it } set { _sheen = newValue } }
  private var _sheenTint: MDLMaterialProperty?; open var sheenTint: MDLMaterialProperty { get { if let it = _sheenTint { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _sheenTint = it; return it } set { _sheenTint = newValue } }
  private var _clearcoat: MDLMaterialProperty?; open var clearcoat: MDLMaterialProperty { get { if let it = _clearcoat { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _clearcoat = it; return it } set { _clearcoat = newValue } }
  private var _clearcoatGloss: MDLMaterialProperty?; open var clearcoatGloss: MDLMaterialProperty { get { if let it = _clearcoatGloss { return it }; let it: MDLMaterialProperty = MDLMaterialProperty(); _clearcoatGloss = it; return it } set { _clearcoatGloss = newValue } }
  open var version: Int = 0
}
open class MDLTexture: NSObject, @unchecked Sendable {
  private var _dimensions: vector_int2?; open var dimensions: vector_int2 { get { _dimensions ?? _missing() } set { _dimensions = newValue } }
  open var rowStride: Int = 0
  open var channelCount: Int = 0
  open var channelEncoding: MDLTextureChannelEncoding = .uInt8
  open var isCube: Bool = false
  open var mipLevelCount: Int = 0
  open var hasAlphaValues: Bool = false
  public convenience init?(named: String) { self.init() }
  public convenience init?(named: String, bundle: Bundle? = nil) { self.init() }
  public convenience init?(cubeWithImagesNamed: [String]) { self.init() }
  public convenience init?(cubeWithImagesNamed: [String], bundle: Bundle? = nil) { self.init() }
  public convenience init(data: Data? = nil, topLeftOrigin: Bool, name: String? = nil, dimensions: vector_int2, rowStride: Int, channelCount: Int, channelEncoding: MDLTextureChannelEncoding, isCube: Bool) { self.init(); self.dimensions = dimensions; self.rowStride = rowStride; self.channelCount = channelCount; self.channelEncoding = channelEncoding; self.isCube = isCube }
  public convenience init?(named: String, assetResolver: any MDLAssetResolver) { self.init() }
  open func write(to: URL) -> Bool { false }
  open func write(to: URL, type: CFString) -> Bool { false }
  open func imageFromTexture() -> Unmanaged<CGImage>? { nil }
  open func texelDataWithTopLeftOrigin() -> Data? { nil }
  open func texelDataWithBottomLeftOrigin() -> Data? { nil }
  open func texelDataWithTopLeftOrigin(atMipLevel: Int, create: Bool) -> Data? { nil }
  open func texelDataWithBottomLeftOrigin(atMipLevel: Int, create: Bool) -> Data? { nil }
  public static func irradianceTextureCube(with: MDLTexture, name: String? = nil, dimensions: vector_int2) -> Self { _missing("irradianceTextureCube") }
  public static func irradianceTextureCube(with: MDLTexture, name: String? = nil, dimensions: vector_int2, roughness: Float) -> Self { _missing("irradianceTextureCube") }
  open func imageFromTexture(atLevel: Int) -> Unmanaged<CGImage>? { nil }
  open func write(to: URL, level: Int) -> Bool { false }
  open func write(to: URL, type: CFString, level: Int) -> Bool { false }
}
public enum MDLTextureChannelEncoding: Int, Sendable {
  case uInt8
  case uInt16
  case uInt24
  case uInt32
  case float16
  case float32
  case float16SR
  public static var uint16: MDLTextureChannelEncoding { .uInt8 }
  public static var uint24: MDLTextureChannelEncoding { .uInt8 }
  public static var uint32: MDLTextureChannelEncoding { .uInt8 }
  public static var uint8: MDLTextureChannelEncoding { .uInt8 }
}
open class MDLCheckerboardTexture: MDLTexture, @unchecked Sendable {
  open var color1: CGColor? = nil
  open var color2: CGColor? = nil
  open var divisions: Float = 0
  public convenience init(divisions: Float, name: String? = nil, dimensions: vector_int2, channelCount: Int32, channelEncoding: MDLTextureChannelEncoding, color1: CGColor, color2: CGColor) { self.init(); self.divisions = divisions; self.color1 = color1; self.color2 = color2 }
}
open class MDLColorSwatchTexture: MDLTexture, @unchecked Sendable {
  public convenience init(colorGradientFrom: CGColor, to: CGColor, name: String? = nil, textureDimensions: vector_int2) { self.init() }
  public convenience init(colorTemperatureGradientFrom: Float, toColorTemperature: Float, name: String? = nil, textureDimensions: vector_int2) { self.init() }
  public convenience init(colorGradientFrom: CGColor, toColor: CGColor, name: String? = nil, textureDimensions: vector_int2) { self.init() }
}
open class MDLNoiseTexture: MDLTexture, @unchecked Sendable {
  public convenience init(scalarNoiseWithSmoothness: Float, name: String? = nil, textureDimensions: vector_int2, channelCount: Int32, channelEncoding: MDLTextureChannelEncoding, grayscale: Bool) { self.init() }
  public convenience init(vectorNoiseWithSmoothness: Float, name: String? = nil, textureDimensions: vector_int2, channelEncoding: MDLTextureChannelEncoding) { self.init() }
  public convenience init(cellularNoiseWithFrequency: Float, name: String? = nil, textureDimensions: vector_int2, channelEncoding: MDLTextureChannelEncoding) { self.init() }
}
open class MDLNormalMapTexture: MDLTexture, @unchecked Sendable {
  public convenience init(byGeneratingNormalMapWith: MDLTexture, name: String? = nil, smoothness: Float, contrast: Float) { self.init() }
  public convenience init(byGeneratingNormalMapWithTexture: MDLTexture, name: String? = nil, smoothness: Float, contrast: Float) { self.init() }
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
open class MDLURLTexture: MDLTexture, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
  public convenience init(url: URL, name: String? = nil) { self.init(); self.url = url }
  public convenience init(URL: URL, name: String? = nil) { self.init() }
}
open class MDLTextureFilter: NSObject, @unchecked Sendable {
  open var sWrapMode: MDLMaterialTextureWrapMode = .clamp
  open var tWrapMode: MDLMaterialTextureWrapMode = .clamp
  open var rWrapMode: MDLMaterialTextureWrapMode = .clamp
  open var minFilter: MDLMaterialTextureFilterMode = .nearest
  open var magFilter: MDLMaterialTextureFilterMode = .nearest
  open var mipFilter: MDLMaterialMipMapFilterMode = .nearest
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
open class MDLTextureSampler: NSObject, @unchecked Sendable {
  open var texture: MDLTexture? = nil
  open var hardwareFilter: MDLTextureFilter? = nil
  open var transform: MDLTransform? = nil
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
public protocol MDLComponent: NSObjectProtocol {
}
open class MDLObjectContainer: NSObject, @unchecked Sendable {
}
public protocol MDLObjectContainerComponent: MDLComponent {
  var objects: [MDLObject] { get }
  func add(_ a: MDLObject)
  func remove(_ a: MDLObject)
  var count: Int { get }
}
extension MDLObjectContainerComponent {
  public var objects: [MDLObject] { [] }
  public func add(_ a: MDLObject) {  }
  public func remove(_ a: MDLObject) {  }
  public var count: Int { 0 }
}
public protocol MDLTransformComponent: MDLComponent {
  var matrix: matrix_float4x4 { get }
  func setLocalTransform(_ a: matrix_float4x4)
  var minimumTime: TimeInterval { get }
  var maximumTime: TimeInterval { get }
  func localTransform(atTime: TimeInterval) -> matrix_float4x4
  func setLocalTransform(_ a: matrix_float4x4, forTime: TimeInterval)
  static func globalTransform(with: MDLObject, atTime: TimeInterval) -> matrix_float4x4
  var keyTimes: [NSNumber] { get }
  var resetsTransform: Bool { get }
}
extension MDLTransformComponent {
  public func setLocalTransform(_ a: matrix_float4x4) {  }
  public var minimumTime: TimeInterval { 0 }
  public var maximumTime: TimeInterval { 0 }
  public func localTransform(atTime: TimeInterval) -> matrix_float4x4 { matrix_identity_float4x4 }
  public func setLocalTransform(_ a: matrix_float4x4, forTime: TimeInterval) {  }
  public static func globalTransform(with: MDLObject, atTime: TimeInterval) -> matrix_float4x4 { matrix_identity_float4x4 }
  public var keyTimes: [NSNumber] { [] }
  public var resetsTransform: Bool { false }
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
open class MDLAnimatedScalarArray: NSObject, @unchecked Sendable {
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
open class MDLBundleAssetResolver: NSObject, @unchecked Sendable {
  open var path: String = ""
  public convenience init(bundle: String) { self.init() }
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
open class MDLPathAssetResolver: NSObject, @unchecked Sendable {
  open var path: String = ""
  public convenience init(path: String) { self.init(); self.path = path }
}
open class MDLRelativeAssetResolver: NSObject, @unchecked Sendable {
  open var asset: MDLAsset? = nil
  public convenience init(asset: MDLAsset) { self.init(); self.asset = asset }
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
open class MDLTransformTranslateOp: NSObject, @unchecked Sendable {
  private var _animatedValue: MDLAnimatedVector3?; open var animatedValue: MDLAnimatedVector3 { get { if let it = _animatedValue { return it }; let it: MDLAnimatedVector3 = MDLAnimatedVector3(); _animatedValue = it; return it } set { _animatedValue = newValue } }
  open var name: String = ""
}
open class MDLUtility: NSObject, @unchecked Sendable {
  public static func convert(toUSDZ: URL, writeTo: URL) {  }
}
public protocol MDLAssetResolver: NSObjectProtocol {
  func canResolveAssetNamed(_ a: String) -> Bool
  func resolveAssetNamed(_ a: String) -> URL
}
extension MDLAssetResolver {
  public func canResolveAssetNamed(_ a: String) -> Bool { false }
  public func resolveAssetNamed(_ a: String) -> URL { URL(fileURLWithPath: "/") }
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
public let MDLVertexAttributeAnisotropy: String = "MDLVertexAttributeAnisotropy"
public let MDLVertexAttributeBinormal: String = "MDLVertexAttributeBinormal"
public let MDLVertexAttributeBitangent: String = "MDLVertexAttributeBitangent"
public let MDLVertexAttributeColor: String = "MDLVertexAttributeColor"
public let MDLVertexAttributeEdgeCrease: String = "MDLVertexAttributeEdgeCrease"
public let MDLVertexAttributeJointIndices: String = "MDLVertexAttributeJointIndices"
public let MDLVertexAttributeJointWeights: String = "MDLVertexAttributeJointWeights"
public let MDLVertexAttributeNormal: String = "MDLVertexAttributeNormal"
public let MDLVertexAttributeOcclusionValue: String = "MDLVertexAttributeOcclusionValue"
public let MDLVertexAttributePosition: String = "MDLVertexAttributePosition"
public let MDLVertexAttributeShadingBasisU: String = "MDLVertexAttributeShadingBasisU"
public let MDLVertexAttributeShadingBasisV: String = "MDLVertexAttributeShadingBasisV"
public let MDLVertexAttributeSubdivisionStencil: String = "MDLVertexAttributeSubdivisionStencil"
public let MDLVertexAttributeTangent: String = "MDLVertexAttributeTangent"
public let MDLVertexAttributeTextureCoordinate: String = "MDLVertexAttributeTextureCoordinate"
public let kUTTypeUniversalSceneDescriptionMobile: String = "kUTTypeUniversalSceneDescriptionMobile"
