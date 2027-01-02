// The names of Apple's ComputeGraph, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Metal
@_exported import simd

func _missing<T>(_ what: String = #function) -> T { fatalError("ComputeGraph: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ComputeNodeGraph: @unchecked Sendable {
  public var edges: [ComputeNodeGraph.Edge] = []
  public init() {  }
  public init(data: Data) throws {  }
  public func addEdge(_ a: ComputeNodeGraph.Edge) throws { throw _unavailable() }
  public func canAddEdge(_ a: ComputeNodeGraph.Edge) -> Bool { false }
  public func canAddNode(_ a: ComputeNodeGraph.Node) -> Bool { false }
  public func contains(edge: ComputeNodeGraph.Edge) -> Bool { false }
  public func data(using: ComputeNodeGraph.Format) throws -> Data { throw _unavailable() }
  public func removeEdge(_ a: ComputeNodeGraph.Edge) -> Bool { false }
}
extension ComputeNodeGraph { open class Library: NSObject, @unchecked Sendable {
  open var definitions: [ComputeNodeGraph.NodeDefinition] = []
  public static let shared: ComputeNodeGraph.Library = Library()
  public convenience init?(bundle: Bundle) { self.init() }
  public convenience init(from: any MTLLibrary, bundleIdentifier: String? = nil) { self.init() }
  open func definition(named: String, in b: String? = nil) -> ComputeNodeGraph.NodeDefinition? { nil }
  open func definition(stage: ComputeNodeGraph.Stage) -> ComputeNodeGraph.NodeDefinition? { nil }
  open func definitionsMatching(input: ComputeNodeGraph.ValueType) -> [ComputeNodeGraph.NodeDefinition] { [] }
  open func definitionsMatching(inputs: [ComputeNodeGraph.ValueType]) -> [ComputeNodeGraph.NodeDefinition] { [] }
  open func definitionsMatching(output: ComputeNodeGraph.ValueType) -> [ComputeNodeGraph.NodeDefinition] { [] }
  open func merge(contentsOf: ComputeNodeGraph.Library) {  }
} }
extension ComputeNodeGraph { public struct ArrayDefinition: @unchecked Sendable {
  public var count: Int = 0
  init() {}
} }
extension ComputeNodeGraph { public struct Assembly: @unchecked Sendable {
  public var textures: [ComputeNodeGraph.Assembly.TextureBinding] = []
  public var uniformBufferSize: Int = 0
  public var uniforms: [ComputeNodeGraph.Port.Address : ComputeNodeGraph.Assembly.Location] = [:]
  public init(_ a: ComputeNodeGraph) throws {  }
  init() {}
} }
extension ComputeNodeGraph.Assembly { public struct TextureBinding: @unchecked Sendable {
  public var attachment: ComputeNodeGraph.Assembly.Attachment = .graph
  public var type: MTLTextureType? = nil
  public init(attachment: ComputeNodeGraph.Assembly.Attachment, type: MTLTextureType? = nil) { self.attachment = attachment; self.type = type }
  init() {}
} }
extension ComputeNodeGraph.Assembly { public enum Attachment: Sendable {
  case graph
  case input(ComputeNodeGraph.Port.Address)
  case output(ComputeNodeGraph.Port.Address)
} }
extension ComputeNodeGraph.Assembly { public enum Location: Sendable {
  case buffer(index: Int, sizeOffset: Int)
  case constant(value: Int64)
  case constantBuffer(index: Int, offset: Int)
  case context
  case deviceBuffer(index: Int, offset: Int)
  case port(node: Int, index: Int)
  case state(index: Int, offset: Int, length: Int)
  case texture(index: Int)
  case unbound
  case uniform(offset: Int, length: Int)
} }
extension ComputeNodeGraph { public struct DataType: @unchecked Sendable {
  private var _gpuType: MTLDataType?; public var gpuType: MTLDataType { get { _gpuType ?? _missing() } set { _gpuType = newValue } }
  public init(_ a: MTLDataType) {  }
  init() {}
} }
extension ComputeNodeGraph { public struct Edge: @unchecked Sendable {
  private var _source: ComputeNodeGraph.Port.Address?; public var source: ComputeNodeGraph.Port.Address { get { _source ?? ComputeNodeGraph.Port.Address() } set { _source = newValue } }
  private var _target: ComputeNodeGraph.Port.Address?; public var target: ComputeNodeGraph.Port.Address { get { _target ?? ComputeNodeGraph.Port.Address() } set { _target = newValue } }
  public init(source: ComputeNodeGraph.Port.Address, target: ComputeNodeGraph.Port.Address) { self.source = source; self.target = target }
  init() {}
} }
extension ComputeNodeGraph { public struct LibraryReference: @unchecked Sendable {
  public var bundle: String? = nil
  private var _library: (any MTLLibrary)?; public var library: any MTLLibrary { get { _library ?? _missing() } set { _library = newValue } }
  public init(library: any MTLLibrary, bundle: String? = nil) { self.library = library; self.bundle = bundle }
  init() {}
} }
extension ComputeNodeGraph { public struct Metadata: @unchecked Sendable {
  public var values: [String : String] = [:]
  public init(values: [String : String]) { self.values = values }
  init() {}
} }
extension ComputeNodeGraph { public struct Node: @unchecked Sendable {
  private var _definition: ComputeNodeGraph.NodeDefinition?; public var definition: ComputeNodeGraph.NodeDefinition { get { _definition ?? ComputeNodeGraph.NodeDefinition() } set { _definition = newValue } }
  public var kind: ComputeNodeGraph.Node.Kind = .primitive
  public var label: String? = nil
  public var metadata: ComputeNodeGraph.Metadata? = nil
  public var uniforms: [Data?] = []
  public init(definition: ComputeNodeGraph.NodeDefinition, label: String? = nil) { self.definition = definition; self.label = label }
  init() {}
  public func input<V>(at: Int) -> V? { nil }
  public func input<V>(named: String) -> V? { nil }
  public func inputData(named: String) -> Data? { nil }
  public func setInput(_ a: String, _ b: String) -> Bool { false }
  public func setInput(_ a: String, _ b: Data) -> Bool { false }
  public func setInput(_ a: String, _ b: Bool) -> Bool { false }
  public func setInput<V>(_ a: String, _ b: V) -> Bool { false }
  public func setInput<V>(at: Int, _ b: V) {  }
  public func setInput(at: Int, _ b: Data?) {  }
} }
extension ComputeNodeGraph.Node { public enum Kind: Sendable {
  case primitive
} }
extension ComputeNodeGraph { public struct NodeDefinition: @unchecked Sendable {
  public var bundle: String? = nil
  public var inputs: [ComputeNodeGraph.PortDefinition] = []
  public var kind: ComputeNodeGraph.NodeDefinition.Kind = .graphGlobal
  public var name: String = ""
  public var outputs: [ComputeNodeGraph.PortDefinition] = []
  public init(name: String, bundle: String? = nil, inputs: [ComputeNodeGraph.PortDefinition], outputs: [ComputeNodeGraph.PortDefinition], kind: ComputeNodeGraph.NodeDefinition.Kind) { self.name = name; self.bundle = bundle; self.inputs = inputs; self.outputs = outputs; self.kind = kind }
  public init(name: String, inputs: [ComputeNodeGraph.PortDefinition], outputs: [ComputeNodeGraph.PortDefinition], kind: ComputeNodeGraph.NodeDefinition.Kind) { self.name = name; self.inputs = inputs; self.outputs = outputs; self.kind = kind }
  init() {}
  public static func stage(_ a: ComputeNodeGraph.Stage) -> ComputeNodeGraph.NodeDefinition? { nil }
} }
extension ComputeNodeGraph.NodeDefinition { public enum Kind: Sendable {
  case binaryArithmetic(a: ComputeNodeGraph.DataType, b: ComputeNodeGraph.DataType, operation: BinaryOperation)
  case convert(from: ComputeNodeGraph.DataType, to: ComputeNodeGraph.DataType)
  case function(name: String, bundle: String?)
  case graphGlobal
  case graphInput
  case reinterpret(from: ComputeNodeGraph.DataType, to: ComputeNodeGraph.DataType)
  case sampleTexture(sampler: ComputeNodeGraph.SamplerSettings)
  case stage(type: ComputeNodeGraph.Stage)
  case standardLibrary(type: ComputeNodeGraph.DataType, function: StandardLibraryFunction)
  case swizzle(type: ComputeNodeGraph.DataType, channels: ComputeNodeGraph.SwizzleChannels)
  case textureReference(port: PortReference)
  case unaryArithmetic(type: ComputeNodeGraph.DataType, operation: UnaryOperation)
} }
extension ComputeNodeGraph { public struct Pipelines: @unchecked Sendable {
  private var _assembly: ComputeNodeGraph.Assembly?; public var assembly: ComputeNodeGraph.Assembly { get { _assembly ?? ComputeNodeGraph.Assembly() } set { _assembly = newValue } }
  private var _options: ComputeNodeGraph.Pipelines.Options?; public var options: ComputeNodeGraph.Pipelines.Options { get { _options ?? ComputeNodeGraph.Pipelines.Options() } set { _options = newValue } }
  public init(_ a: ComputeNodeGraph) async throws {  }
  public init(descriptor: ComputeNodeGraph.PipelinesDescriptor) throws {  }
  init() {}
} }
extension ComputeNodeGraph.Pipelines { public struct Options: @unchecked Sendable {
  public var debugDraw: Bool = false
  public init() {  }
  public init(debugDraw: Bool) { self.debugDraw = debugDraw }
} }
extension ComputeNodeGraph { public struct PipelinesDescriptor: @unchecked Sendable {
  private var _assembly: ComputeNodeGraph.Assembly?; public var assembly: ComputeNodeGraph.Assembly { get { _assembly ?? ComputeNodeGraph.Assembly() } set { _assembly = newValue } }
  public var libraries: [ComputeNodeGraph.LibraryReference] = []
  private var _options: ComputeNodeGraph.Pipelines.Options?; public var options: ComputeNodeGraph.Pipelines.Options { get { _options ?? ComputeNodeGraph.Pipelines.Options() } set { _options = newValue } }
  public init(assembly: ComputeNodeGraph.Assembly) { self.assembly = assembly }
  init() {}
  public func addLibrary(_ a: any MTLLibrary, bundle: String? = nil) {  }
  public func setLibrary(_ a: ComputeNodeGraph.Library) {  }
} }
extension ComputeNodeGraph { public struct PointerDefinition: @unchecked Sendable {
  init() {}
} }
extension ComputeNodeGraph { public struct PortDefinition: @unchecked Sendable {
  public var kind: ComputeNodeGraph.Port.Kind = .context
  public var name: String = ""
  private var _options: ComputeNodeGraph.Port.Options?; public var options: ComputeNodeGraph.Port.Options { get { _options ?? ComputeNodeGraph.Port.Options() } set { _options = newValue } }
  public var type: ComputeNodeGraph.ValueType = .none
  public init(name: String, kind: ComputeNodeGraph.Port.Kind, type: ComputeNodeGraph.ValueType, options: ComputeNodeGraph.Port.Options) { self.name = name; self.kind = kind; self.type = type; self.options = options }
  init() {}
} }
extension ComputeNodeGraph { public struct SamplerSettings: @unchecked Sendable {
  private var _address: MTLSamplerAddressMode?; public var address: MTLSamplerAddressMode { get { _address ?? _missing() } set { _address = newValue } }
  private var _filter: MTLSamplerMinMagFilter?; public var filter: MTLSamplerMinMagFilter { get { _filter ?? _missing() } set { _filter = newValue } }
  private var _texture: MTLTextureType?; public var texture: MTLTextureType { get { _texture ?? _missing() } set { _texture = newValue } }
  public init(texture: MTLTextureType, address: MTLSamplerAddressMode, filter: MTLSamplerMinMagFilter) { self.texture = texture; self.address = address; self.filter = filter }
  init() {}
} }
extension ComputeNodeGraph { public struct Scope: @unchecked Sendable, Codable {
  public var name: String = ""
  public init(_ a: String) {  }
  init() {}
} }
extension ComputeNodeGraph { public struct Stage: @unchecked Sendable, Codable {
  private var _which = ""
  public var name: String = ""
  public static var compute: ComputeNodeGraph.Stage { var it = Stage(); it._which = "compute"; return it }
  public static var emission: ComputeNodeGraph.Stage { var it = Stage(); it._which = "emission"; return it }
  public static var eventSource: ComputeNodeGraph.Stage { var it = Stage(); it._which = "eventSource"; return it }
  public static var initialize: ComputeNodeGraph.Stage { var it = Stage(); it._which = "initialize"; return it }
  public static var output: ComputeNodeGraph.Stage { var it = Stage(); it._which = "output"; return it }
  public static var simulate: ComputeNodeGraph.Stage { var it = Stage(); it._which = "simulate"; return it }
  public static var texture: ComputeNodeGraph.Stage { var it = Stage(); it._which = "texture"; return it }
  public init(_ a: String) {  }
  init() {}
  public func canAddNode(with: ComputeNodeGraph.NodeDefinition) -> Bool { false }
} }
extension ComputeNodeGraph { public struct StructureDefinition: @unchecked Sendable {
  private var _layout: ComputeNodeGraph.StructureLayout?; public var layout: ComputeNodeGraph.StructureLayout { get { _layout ?? ComputeNodeGraph.StructureLayout() } set { _layout = newValue } }
  public var typeName: String = ""
  public init(typeName: String, layout: ComputeNodeGraph.StructureLayout) { self.typeName = typeName; self.layout = layout }
  init() {}
} }
extension ComputeNodeGraph { public struct StructureLayout: @unchecked Sendable {
  public var size: Int = 0
  public var stride: Int = 0
  public init() {  }
} }
extension ComputeNodeGraph { public struct SwizzleChannels: @unchecked Sendable {
  public var alpha: ComputeNodeGraph.SwizzleChannels.Swizzle = .alpha
  public var blue: ComputeNodeGraph.SwizzleChannels.Swizzle = .alpha
  public var green: ComputeNodeGraph.SwizzleChannels.Swizzle = .alpha
  public var red: ComputeNodeGraph.SwizzleChannels.Swizzle = .alpha
  public init() {  }
  public init(red: ComputeNodeGraph.SwizzleChannels.Swizzle, green: ComputeNodeGraph.SwizzleChannels.Swizzle, blue: ComputeNodeGraph.SwizzleChannels.Swizzle, alpha: ComputeNodeGraph.SwizzleChannels.Swizzle) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha }
} }
extension ComputeNodeGraph.SwizzleChannels { public enum Swizzle: String, Sendable {
  case alpha
  case blue
  case green
  case one
  case red
  case zero
} }
extension ComputeNodeGraph { public enum Format: Sendable, CaseIterable {
  case json
  case propertyList
} }
extension ComputeNodeGraph { public enum Port: Sendable {
} }
extension ComputeNodeGraph.Port { public struct Address: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var index: Int = 0
  init() {}
} }
extension ComputeNodeGraph.Port { public struct Options: OptionSet, Hashable, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let argument = Self(rawValue: 1 << 0)
  public static let compile = Self(rawValue: 1 << 1)
  public static let constant = Self(rawValue: 1 << 2)
  public static let externalReference = Self(rawValue: 1 << 3)
  public static let optional = Self(rawValue: 1 << 4)
} }
extension ComputeNodeGraph.Port { public enum Kind: String, Sendable {
  case context
  case dependency
  case event
  case flow
  case state
  case value
} }
extension ComputeNodeGraph { public enum Topology: String, Sendable, CaseIterable {
  case instances
  case octagon
  case point
  case quad
  case strip
  case triangle
} }
extension ComputeNodeGraph { public enum ValueType: Sendable {
  case data(length: Int)
  case dataType(type: MTLDataType)
  case enumeration(typeName: String)
  case none
  case opaque(typeName: String)
  case pointer(type: ComputeNodeGraph.PointerDefinition)
  case primitive(type: ComputeNodeGraph.DataType)
  case string
  case structure(definition: ComputeNodeGraph.StructureDefinition)
  case texture(typeName: String)
  public static func primitive(_ a: MTLDataType) -> ComputeNodeGraph.ValueType { .none }
  public static func structure(typeName: String, layout: ComputeNodeGraph.StructureLayout) -> ComputeNodeGraph.ValueType { .none }
} }
public struct PortReference: @unchecked Sendable, Codable {
  public var group: Int = 0
  public var port: Int = 0
  public init(group: Int, port: Int) { self.group = group; self.port = port }
  init() {}
}
public enum BinaryOperation: String, Sendable, CaseIterable, Codable {
  case add
  case bitwiseAnd
  case bitwiseOr
  case bitwiseXor
  case div
  case equalTo
  case greaterThan
  case greaterThanOrEqual
  case lessThan
  case lessThanOrEqual
  case logicalAnd
  case logicalOr
  case modulus
  case mul
  case notEqualTo
  case shiftLeft
  case shiftRight
  case sub
}
public enum UnaryOperation: String, Sendable, CaseIterable, Codable {
  case bitwiseNot
  case logicalNot
  case negate
  case oneMinus
}
public enum StandardLibraryFunction: String, Sendable, CaseIterable, Codable {
  case abs
  case acos
  case acosh
  case all
  case `any`
  case asin
  case asinh
  case atan
  case atan2
  case atanh
  case ceil
  case clamp
  case copySign
  case cos
  case cosh
  case cospi
  case cross
  case determinant
  case distance
  case distanceSquared
  case divide
  case dot
  case exp
  case exp10
  case exp2
  case faceForward
  case fdim
  case floor
  case fma
  case fmod
  case fract
  case ilogb
  case isFinite
  case isInfinite
  case isNaN
  case isNormal
  case isOrdered
  case isUnordered
  case ldexp
  case length
  case lengthSquared
  case log
  case log10
  case log2
  case max
  case max3
  case median3
  case min
  case min3
  case mix
  case nextAfter
  case normalize
  case not
  case pow
  case powr
  case reflect
  case refract
  case rint
  case round
  case rsqrt
  case saturate
  case select
  case sign
  case signbit
  case sin
  case sinh
  case sinpi
  case smoothstep
  case sqrt
  case step
  case tan
  case tanh
  case tanpi
  case transpose
  case trunc
}
open class ComputeGraphSimulation: NSObject, @unchecked Sendable {
  private var _commandQueue: (any MTLCommandQueue)?; open var commandQueue: any MTLCommandQueue { get { _commandQueue ?? _missing() } set { _commandQueue = newValue } }
  private var _graphUniforms: (any MTLBuffer)?; open var graphUniforms: any MTLBuffer { get { _graphUniforms ?? _missing() } set { _graphUniforms = newValue } }
  private var _pipelines: ComputeNodeGraph.Pipelines?; open var pipelines: ComputeNodeGraph.Pipelines { get { if let it = _pipelines { return it }; let it: ComputeNodeGraph.Pipelines = ComputeNodeGraph.Pipelines(); _pipelines = it; return it } set { _pipelines = newValue } }
  private var _simulationRate: ComputeGraphSimulation.SimulationRate?; open var simulationRate: ComputeGraphSimulation.SimulationRate { get { if let it = _simulationRate { return it }; let it: ComputeGraphSimulation.SimulationRate = ComputeGraphSimulation.SimulationRate(); _simulationRate = it; return it } set { _simulationRate = newValue } }
  public convenience init(pipelines: ComputeNodeGraph.Pipelines? = nil) { self.init(); if let pipelines { self.pipelines = pipelines } }
  public convenience init(pipelines: ComputeNodeGraph.Pipelines, commandQueue: any MTLCommandQueue) { self.init(); self.pipelines = pipelines; self.commandQueue = commandQueue }
  open func addUserResource(_ a: any MTLResource) {  }
  open func advance(_ a: ComputeGraphSimulation.AdvanceParams) {  }
  open func buffer(at: Int) -> (any MTLBuffer, bufferOffset: Int)? { nil }
  open func fastForward() {  }
  open func fastForward(stepCount: Int, stepDeltaTime: Float) {  }
  open func isOutputEnabled(_ a: Int) -> Bool { false }
  open func modifyUniforms<E, R>(_ a: (UnsafeMutableRawBufferPointer) throws(E) -> R) throws(E) -> R { _missing("modifyUniforms") }
  open func reset(encoder: any MTLComputeCommandEncoder) {  }
  open func resetRandomSeeds(using: @escaping () -> UInt32) {  }
  open func setBuffer(_ a: (any MTLBuffer)?, bufferOffset: Int, at: ComputeNodeGraph.Assembly.Location) {  }
  open func setBuffer(_ a: (any MTLBuffer)?, bufferOffset: Int, at: Int) {  }
  open func setBuffer(_ a: any MTLBuffer, bufferOffset: Int, elementCount: Int, at: ComputeNodeGraph.Assembly.Location) {  }
  open func setBuffers(_ a: [(any MTLBuffer)?], bufferOffsets: [Int]? = nil) {  }
  open func setOutputEnabled(_ a: Int, enabled: Bool) {  }
  open func setTexture(_ a: (any MTLTexture)?, at: Int) {  }
  open func setTextures(_ a: [(any MTLTexture)?]) {  }
  open func setUniform<V>(_ a: V, named: String) -> Bool { false }
  open func setUniformData(_ a: Data, at: ComputeNodeGraph.Assembly.Location) {  }
  open func setUniformValue<V>(_ a: V, at: ComputeNodeGraph.Assembly.Location) {  }
  open func setUserResources(_ a: [any MTLResource]) {  }
  open func spawn(elements: [ElementSpawnParameters], in b: Int? = nil, using: any MTLComputeCommandEncoder) {  }
  open func texture(at: Int) -> (any MTLTexture)? { nil }
}
extension ComputeGraphSimulation { public struct AdvanceParams: @unchecked Sendable {
  private var _commandBuffer: (any MTLCommandBuffer)?; public var commandBuffer: any MTLCommandBuffer { get { _commandBuffer ?? _missing() } set { _commandBuffer = newValue } }
  private var _computeEncoder: (any MTLComputeCommandEncoder)?; public var computeEncoder: any MTLComputeCommandEncoder { get { _computeEncoder ?? _missing() } set { _computeEncoder = newValue } }
  public var deltaTime: Float = 0
  public var localToWorld: simd_float4x4 = matrix_identity_float4x4
  public var maxSteps: Int = 0
  public var viewDirection: SIMD3<Float>? = nil
  public var viewPosition: SIMD3<Float>? = nil
  public var worldToLocal: simd_float4x4 = matrix_identity_float4x4
  public init(deltaTime: Float, commandBuffer: any MTLCommandBuffer, computeEncoder: any MTLComputeCommandEncoder) { self.deltaTime = deltaTime; self.commandBuffer = commandBuffer; self.computeEncoder = computeEncoder }
  public init(deltaTime: Float, commandBuffer: any MTLCommandBuffer, computeEncoder: any MTLComputeCommandEncoder, localToWorld: simd_float4x4, worldToLocal: simd_float4x4, viewPosition: SIMD3<Float>? = nil, viewDirection: SIMD3<Float>? = nil) { self.deltaTime = deltaTime; self.commandBuffer = commandBuffer; self.computeEncoder = computeEncoder; self.localToWorld = localToWorld; self.worldToLocal = worldToLocal; self.viewPosition = viewPosition; self.viewDirection = viewDirection }
  init() {}
} }
extension ComputeGraphSimulation { public struct SimulationRate: @unchecked Sendable {
  private var _which = ""
  public var frequency: Float = 0
  public var mode: ComputeGraphSimulation.SimulationRate.Mode = .fixedFrequency
  public var timeDelta: Float = 0
  public static var `default`: ComputeGraphSimulation.SimulationRate { var it = SimulationRate(); it._which = "default"; return it }
  public init() {  }
} }
extension ComputeGraphSimulation.SimulationRate { public enum Mode: String, Sendable, CaseIterable, Codable {
  case fixedFrequency
  case fixedTime
  case variable
} }
public struct ElementSpawnParameters: @unchecked Sendable {
  public var color: SIMD4<Float> = .zero
  public var lifetime: Float = 0
  public var position: SIMD3<Float> = .zero
  public var size: SIMD2<Float> = .zero
  public var velocity: SIMD3<Float> = .zero
  public init(position: SIMD3<Float>, velocity: SIMD3<Float>, size: SIMD2<Float>, color: SIMD4<Float>, lifetime: Float) { self.position = position; self.velocity = velocity; self.size = size; self.color = color; self.lifetime = lifetime }
  init() {}
}
public enum ElementGrouping: String, Sendable, CaseIterable, Codable {
  case grouped
  case strips
  case ungrouped
}
public enum Sorting: String, Sendable, CaseIterable, Codable {
  case age
  case backToFront
  case frontToBack
  case none
  case timeToLive
}
public enum AddressSpace: Sendable, Codable {
  case constant
  case device
  case thread
  case threadgroup
}
public enum CoordinateSpace: Sendable {
  case local
  case world
}
public enum StripOrientation: String, Sendable, CaseIterable, Codable {
  case auto
  case deriveFromYAxis
  case deriveFromZAxis
  case frenet
  case planar
  case useZAxis
}
public struct Viewpoint: @unchecked Sendable {
  public var direction: simd_float3 = .zero
  public var has_direction: Bool = false
  public var has_position: Bool = false
  public var position: simd_float3 = .zero
  public init() {  }
  public init(position: simd_float3, direction: simd_float3, has_position: Bool, has_direction: Bool) { self.position = position; self.direction = direction; self.has_position = has_position; self.has_direction = has_direction }
}
public struct MouseParams: @unchecked Sendable {
  public var direction: simd_float3 = .zero
  public var has_value: Bool = false
  public var position: simd_float3 = .zero
  public init() {  }
  public init(position: simd_float3, direction: simd_float3, has_value: Bool) { self.position = position; self.direction = direction; self.has_value = has_value }
}
