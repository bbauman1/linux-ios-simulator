@_exported import CoreGraphics
@_exported import Foundation
@_exported import simd

// Memory of meshes, and how vertices lie in it.

public enum MDLMeshBufferType: UInt, Sendable { case vertex = 1, index, custom }
public protocol MDLMeshBuffer: NSObjectProtocol {
  func fill(_ data: Data, offset: Int)
  func map() -> MDLMeshBufferMap
  var length: Int { get }
  var allocator: any MDLMeshBufferAllocator { get }
  var zone: any MDLMeshBufferZone { get }
  var type: MDLMeshBufferType { get }
}
public protocol MDLMeshBufferZone: NSObjectProtocol {
  var allocator: any MDLMeshBufferAllocator { get }
  var capacity: Int { get }
}
public protocol MDLMeshBufferAllocator: NSObjectProtocol {
  func newZone(_ capacity: Int) -> any MDLMeshBufferZone
  func newZoneForBuffers(withSize sizes: [NSNumber], andType types: [NSNumber]) -> any MDLMeshBufferZone
  func newBuffer(_ length: Int, type: MDLMeshBufferType) -> any MDLMeshBuffer
  func newBuffer(with data: Data, type: MDLMeshBufferType) -> any MDLMeshBuffer
  func newBuffer(from zone: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)?
  func newBuffer(from zone: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)?
}
open class MDLMeshBufferMap: NSObject, @unchecked Sendable {
  public let bytes: UnsafeMutableRawPointer
  private let done: (() -> Void)?
  public init(bytes: UnsafeMutableRawPointer, deallocator: (() -> Void)? = nil) { self.bytes = bytes; done = deallocator }
  deinit { done?() }
}
open class MDLMeshBufferData: NSObject, MDLMeshBuffer, @unchecked Sendable {
  public let type: MDLMeshBufferType, length: Int
  private let bytes: UnsafeMutableRawPointer
  private var owner: (any MDLMeshBufferAllocator)?
  public init(type: MDLMeshBufferType, length: Int) { self.type = type; self.length = length; bytes = .allocate(byteCount: max(length, 16), alignment: 16); memset(bytes, 0, max(length, 16)) }
  public convenience init(type: MDLMeshBufferType, data: Data?) { self.init(type: type, length: data?.count ?? 0); if let data { fill(data, offset: 0) } }
  convenience init(_ a: any MDLMeshBufferAllocator, _ t: MDLMeshBufferType, _ n: Int) { self.init(type: t, length: n); owner = a }
  deinit { bytes.deallocate() }
  open var data: Data { Data(bytes: bytes, count: length) }
  open func fill(_ data: Data, offset: Int) { let n = min(data.count, length - offset); if offset >= 0, n > 0 { data.withUnsafeBytes { (bytes + offset).copyMemory(from: $0.baseAddress!, byteCount: n) } } }
  open func map() -> MDLMeshBufferMap { MDLMeshBufferMap(bytes: bytes) { _ = self } }
  open var allocator: any MDLMeshBufferAllocator { owner ?? MDLMeshBufferDataAllocator() }
  open var zone: any MDLMeshBufferZone { MDLMeshBufferZoneDefault() }
}
open class MDLMeshBufferZoneDefault: NSObject, MDLMeshBufferZone, @unchecked Sendable {
  open internal(set) var capacity = 0
  open var allocator: any MDLMeshBufferAllocator { MDLMeshBufferDataAllocator() }
}
open class MDLMeshBufferDataAllocator: NSObject, MDLMeshBufferAllocator, @unchecked Sendable {
  open func newZone(_ capacity: Int) -> any MDLMeshBufferZone { let z = MDLMeshBufferZoneDefault(); z.capacity = capacity; return z }
  open func newZoneForBuffers(withSize sizes: [NSNumber], andType types: [NSNumber]) -> any MDLMeshBufferZone { newZone(sizes.reduce(0) { $0 + $1.intValue }) }
  open func newBuffer(_ length: Int, type: MDLMeshBufferType) -> any MDLMeshBuffer { MDLMeshBufferData(self, type, length) }
  open func newBuffer(with data: Data, type: MDLMeshBufferType) -> any MDLMeshBuffer { let b = MDLMeshBufferData(self, type, data.count); b.fill(data, offset: 0); return b }
  open func newBuffer(from zone: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { newBuffer(length, type: type) }
  open func newBuffer(from zone: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { newBuffer(with: data, type: type) }
}

// MARK: Vertices

public enum MDLVertexFormat: UInt, Sendable {
  case invalid = 0, packedBit = 0x1000, uCharBits = 0x10000, charBits = 0x20000, uCharNormalizedBits = 0x30000, charNormalizedBits = 0x40000, uShortBits = 0x50000, shortBits = 0x60000
  case uShortNormalizedBits = 0x70000, shortNormalizedBits = 0x80000, uIntBits = 0x90000, intBits = 0xA0000, halfBits = 0xB0000, floatBits = 0xC0000
  case uChar = 0x10001, uChar2 = 0x10002, uChar3 = 0x10003, uChar4 = 0x10004
  case char = 0x20001, char2 = 0x20002, char3 = 0x20003, char4 = 0x20004
  case uCharNormalized = 0x30001, uChar2Normalized = 0x30002, uChar3Normalized = 0x30003, uChar4Normalized = 0x30004
  case charNormalized = 0x40001, char2Normalized = 0x40002, char3Normalized = 0x40003, char4Normalized = 0x40004
  case uShort = 0x50001, uShort2 = 0x50002, uShort3 = 0x50003, uShort4 = 0x50004
  case short = 0x60001, short2 = 0x60002, short3 = 0x60003, short4 = 0x60004
  case uShortNormalized = 0x70001, uShort2Normalized = 0x70002, uShort3Normalized = 0x70003, uShort4Normalized = 0x70004
  case shortNormalized = 0x80001, short2Normalized = 0x80002, short3Normalized = 0x80003, short4Normalized = 0x80004
  case uInt = 0x90001, uInt2 = 0x90002, uInt3 = 0x90003, uInt4 = 0x90004
  case int = 0xA0001, int2 = 0xA0002, int3 = 0xA0003, int4 = 0xA0004
  case half = 0xB0001, half2 = 0xB0002, half3 = 0xB0003, half4 = 0xB0004
  case float = 0xC0001, float2 = 0xC0002, float3 = 0xC0003, float4 = 0xC0004
  case int1010102Normalized = 0x41004, uInt1010102Normalized = 0x31004
  public static var uchar: Self { .uChar }
  var count: Int { Int(rawValue & 0xf) }
  private var kind: UInt { rawValue >> 16 }
  var size: Int {
    if self == .int1010102Normalized || self == .uInt1010102Normalized { return 4 }
    return count * (kind == 0 ? 0 : kind <= 4 ? 1 : kind <= 8 || kind == 11 ? 2 : 4)
  }
  func read(_ p: UnsafeRawPointer) -> SIMD4<Float> {
    var v = SIMD4<Float>(0, 0, 0, 1)
    if self == .uInt1010102Normalized { let b = p.loadUnaligned(as: UInt32.self); return SIMD4(Float(b & 1023), Float(b >> 10 & 1023), Float(b >> 20 & 1023), Float(b >> 30) * 341) / 1023 }
    if self == .int1010102Normalized { let b = p.loadUnaligned(as: Int32.self); return simd_max(SIMD4(Float((b << 22) >> 22) / 511, Float((b << 12) >> 22) / 511, Float((b << 2) >> 22) / 511, Float(b >> 30)), SIMD4(repeating: -1)) }
    for i in 0..<count {
      switch kind {
      case 1: v[i] = Float(p.load(fromByteOffset: i, as: UInt8.self))
      case 2: v[i] = Float(p.load(fromByteOffset: i, as: Int8.self))
      case 3: v[i] = Float(p.load(fromByteOffset: i, as: UInt8.self)) / 255
      case 4: v[i] = max(Float(p.load(fromByteOffset: i, as: Int8.self)) / 127, -1)
      case 5: v[i] = Float(p.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self))
      case 6: v[i] = Float(p.loadUnaligned(fromByteOffset: i * 2, as: Int16.self))
      case 7: v[i] = Float(p.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self)) / 65535
      case 8: v[i] = max(Float(p.loadUnaligned(fromByteOffset: i * 2, as: Int16.self)) / 32767, -1)
      case 9: v[i] = Float(p.loadUnaligned(fromByteOffset: i * 4, as: UInt32.self))
      case 10: v[i] = Float(p.loadUnaligned(fromByteOffset: i * 4, as: Int32.self))
      case 11: v[i] = expand(p.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self))
      case 12: v[i] = p.loadUnaligned(fromByteOffset: i * 4, as: Float.self)
      default: break
      }
    }
    return v
  }
  func write(_ v: SIMD4<Float>, _ p: UnsafeMutableRawPointer) {
    func whole(_ x: Float, _ low: Float, _ high: Float) -> Float { x.isNaN ? 0 : min(max(x, low), high).rounded() }
    if self == .uInt1010102Normalized { p.storeBytes(of: UInt32(whole(v.x * 1023, 0, 1023)) | UInt32(whole(v.y * 1023, 0, 1023)) << 10 | UInt32(whole(v.z * 1023, 0, 1023)) << 20 | UInt32(whole(v.w * 3, 0, 3)) << 30, as: UInt32.self); return }
    if self == .int1010102Normalized { func b(_ x: Float, _ m: Float, _ mask: UInt32) -> UInt32 { UInt32(bitPattern: Int32(whole(x * m, -m, m))) & mask }; p.storeBytes(of: b(v.x, 511, 1023) | b(v.y, 511, 1023) << 10 | b(v.z, 511, 1023) << 20 | b(v.w, 1, 3) << 30, as: UInt32.self); return }
    for i in 0..<count {
      switch kind {
      case 1: p.storeBytes(of: UInt8(whole(v[i], 0, 255)), toByteOffset: i, as: UInt8.self)
      case 2: p.storeBytes(of: Int8(whole(v[i], -128, 127)), toByteOffset: i, as: Int8.self)
      case 3: p.storeBytes(of: UInt8(whole(v[i] * 255, 0, 255)), toByteOffset: i, as: UInt8.self)
      case 4: p.storeBytes(of: Int8(whole(v[i] * 127, -127, 127)), toByteOffset: i, as: Int8.self)
      case 5: p.storeBytes(of: UInt16(whole(v[i], 0, 65535)), toByteOffset: i * 2, as: UInt16.self)
      case 6: p.storeBytes(of: Int16(whole(v[i], -32768, 32767)), toByteOffset: i * 2, as: Int16.self)
      case 7: p.storeBytes(of: UInt16(whole(v[i] * 65535, 0, 65535)), toByteOffset: i * 2, as: UInt16.self)
      case 8: p.storeBytes(of: Int16(whole(v[i] * 32767, -32767, 32767)), toByteOffset: i * 2, as: Int16.self)
      case 9: p.storeBytes(of: UInt32(whole(v[i], 0, 4294967040)), toByteOffset: i * 4, as: UInt32.self)
      case 10: p.storeBytes(of: Int32(whole(v[i], -2147483648, 2147483520)), toByteOffset: i * 4, as: Int32.self)
      case 11: p.storeBytes(of: shrink(v[i]), toByteOffset: i * 2, as: UInt16.self)
      case 12: p.storeBytes(of: v[i], toByteOffset: i * 4, as: Float.self)
      default: break
      }
    }
  }
}
// Half floats, which Swift lacks on Intel
private func expand(_ h: UInt16) -> Float {
  let e = Int(h >> 10 & 31), m = Float(h & 1023), v: Float = e == 0 ? m / 16777216 : e == 31 ? (m == 0 ? .infinity : .nan) : (1 + m / 1024) * Float(sign: .plus, exponent: e - 15, significand: 1)
  return h & 0x8000 == 0 ? v : -v
}
private func shrink(_ f: Float) -> UInt16 {
  let s: UInt16 = f.sign == .minus ? 0x8000 : 0, a = abs(f)
  if a.isNaN { return s | 0x7e00 }; if a >= 65520 { return s | 0x7c00 }
  if a < 1.0 / 16384 { return s | UInt16((a * 16777216).rounded(.toNearestOrEven)) }
  let bits = ((a.bitPattern >> 12) + 1) >> 1  // ten bits stay
  return s | UInt16(truncatingIfNeeded: bits - (112 << 10))
}

public let MDLVertexAttributeAnisotropy = "anisotropy", MDLVertexAttributeBinormal = "binormal", MDLVertexAttributeBitangent = "bitangent", MDLVertexAttributeColor = "color"
public let MDLVertexAttributeEdgeCrease = "edgeCrease", MDLVertexAttributeJointIndices = "jointIndices", MDLVertexAttributeJointWeights = "jointWeights", MDLVertexAttributeNormal = "normal"
public let MDLVertexAttributeOcclusionValue = "occlusionValue", MDLVertexAttributePosition = "position", MDLVertexAttributeShadingBasisU = "shadingBasisU", MDLVertexAttributeShadingBasisV = "shadingBasisV"
public let MDLVertexAttributeSubdivisionStencil = "subdivisionStencil", MDLVertexAttributeTangent = "tangent", MDLVertexAttributeTextureCoordinate = "textureCoordinate"

open class MDLVertexAttribute: NSObject, NSCopying, @unchecked Sendable {
  open var name = "", format = MDLVertexFormat.invalid, offset = 0, bufferIndex = 0, initializationValue = SIMD4<Float>(0, 0, 0, 1), time = 0.0
  public override init() {}
  public init(name: String, format: MDLVertexFormat, offset: Int, bufferIndex: Int) { self.name = name; self.format = format; self.offset = offset; self.bufferIndex = bufferIndex }
  open func copy(with zone: NSZone? = nil) -> Any { let a = MDLVertexAttribute(name: name, format: format, offset: offset, bufferIndex: bufferIndex); a.initializationValue = initializationValue; a.time = time; return a }
  open override func isEqual(_ o: Any?) -> Bool { (o as? MDLVertexAttribute).map { $0.name == name && $0.format == format && $0.offset == offset && $0.bufferIndex == bufferIndex } ?? false }
  open override var hash: Int { name.hashValue }
}
open class MDLVertexBufferLayout: NSObject, NSCopying, @unchecked Sendable {
  open var stride = 0
  public override init() {}
  public init(stride: Int) { self.stride = stride }
  open func copy(with zone: NSZone? = nil) -> Any { MDLVertexBufferLayout(stride: stride) }
  open override func isEqual(_ o: Any?) -> Bool { (o as? MDLVertexBufferLayout)?.stride == stride }
  open override var hash: Int { stride }
}
open class MDLVertexDescriptor: NSObject, NSCopying, @unchecked Sendable {
  open var attributes = NSMutableArray(), layouts = NSMutableArray()
  public override init() { super.init(); reset() }
  public init(vertexDescriptor d: MDLVertexDescriptor) { super.init(); attributes = NSMutableArray(array: d.attributes.map { ($0 as! MDLVertexAttribute).copy() }); layouts = NSMutableArray(array: d.layouts.map { ($0 as! MDLVertexBufferLayout).copy() }) }
  open func copy(with zone: NSZone? = nil) -> Any { MDLVertexDescriptor(vertexDescriptor: self) }
  open override func isEqual(_ o: Any?) -> Bool { (o as? MDLVertexDescriptor).map { $0.used == used && $0.strides == strides } ?? false }
  open override var hash: Int { used.count }
  open func reset() { attributes = NSMutableArray(array: (0..<31).map { _ in MDLVertexAttribute() }); layouts = NSMutableArray(array: (0..<31).map { _ in MDLVertexBufferLayout() }) }
  var used: [MDLVertexAttribute] { attributes.compactMap { $0 as? MDLVertexAttribute }.filter { $0.format != .invalid } }
  var strides: [Int] { layouts.map { ($0 as? MDLVertexBufferLayout)?.stride ?? 0 } }
  open func attributeNamed(_ name: String) -> MDLVertexAttribute? { used.first { $0.name == name } }
  open func addOrReplaceAttribute(_ a: MDLVertexAttribute) {
    let all = attributes.map { $0 as! MDLVertexAttribute }
    if let i = all.firstIndex(where: { $0.format != .invalid && $0.name == a.name }) ?? all.firstIndex(where: { $0.format == .invalid }) { attributes[i] = a } else { attributes.add(a) }
  }
  open func removeAttributeNamed(_ name: String) { for i in 0..<attributes.count where (attributes[i] as! MDLVertexAttribute).name == name { attributes[i] = MDLVertexAttribute() } }
  open func setPackedOffsets() { var at: [Int: Int] = [:]; for a in used { a.offset = at[a.bufferIndex] ?? 0; at[a.bufferIndex] = a.offset + a.format.size } }
  open func setPackedStrides() { for i in 0..<layouts.count { let ends = used.filter { $0.bufferIndex == i }.map { $0.offset + $0.format.size }; if let end = ends.max() { (layouts[i] as! MDLVertexBufferLayout).stride = end } } }
}
open class MDLVertexAttributeData: NSObject, @unchecked Sendable {
  open var map: MDLMeshBufferMap, dataStart: UnsafeMutableRawPointer, stride = 0, format = MDLVertexFormat.invalid, bufferSize = 0
  init(_ m: MDLMeshBufferMap, _ start: Int, _ stride: Int, _ f: MDLVertexFormat, _ size: Int) { map = m; dataStart = m.bytes + start; self.stride = stride; format = f; bufferSize = size }
}
