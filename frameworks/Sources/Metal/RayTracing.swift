import Dispatch
import Foundation

// Ray tracing, as far as a device without it goes: apps can describe their scenes, supportsRaytracing says no, and the device makes nothing. Apple's simulator answers the same.

public struct MTLAccelerationStructureUsage: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let refit = Self(rawValue: 1), preferFastBuild = Self(rawValue: 2), extendedLimits = Self(rawValue: 4), preferFastIntersection = Self(rawValue: 16), minimizeMemory = Self(rawValue: 32)
}
public struct MTLAccelerationStructureRefitOptions: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let vertexData = Self(rawValue: 1), perPrimitiveData = Self(rawValue: 2)
}
public struct MTLAccelerationStructureInstanceOptions: OptionSet, Sendable {
  public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let disableTriangleCulling = Self(rawValue: 1), triangleFrontFacingWindingCounterClockwise = Self(rawValue: 2), opaque = Self(rawValue: 4), nonOpaque = Self(rawValue: 8)
}
public enum MTLAccelerationStructureInstanceDescriptorType: UInt, Sendable { case `default` = 0, userID, motion, indirect, indirectMotion }
public enum MTLMatrixLayout: Int, Sendable { case columnMajor = 0, rowMajor }
public enum MTLTransformType: Int, Sendable { case packedFloat4x3 = 0, component }
public enum MTLMotionBorderMode: UInt32, Sendable { case clamp = 0, vanish }
public enum MTLCurveType: Int, Sendable { case round = 0, flat }
public enum MTLCurveBasis: Int, Sendable { case bSpline = 0, catmullRom, linear, bezier }
public enum MTLCurveEndCaps: Int, Sendable { case none = 0, disk, sphere }
public struct _MTLAxisAlignedBoundingBox: Sendable {
  public var min: MTLPackedFloat3, max: MTLPackedFloat3
  public init(min: MTLPackedFloat3, max: MTLPackedFloat3) { self.min = min; self.max = max }
  public init() { self.init(min: .init(), max: .init()) }
}
public typealias MTLAxisAlignedBoundingBox = _MTLAxisAlignedBoundingBox

public struct MTLAccelerationStructureSizes: Sendable {
  public var accelerationStructureSize: Int, buildScratchBufferSize: Int, refitScratchBufferSize: Int
  public init(accelerationStructureSize: Int, buildScratchBufferSize: Int, refitScratchBufferSize: Int) { self.accelerationStructureSize = accelerationStructureSize; self.buildScratchBufferSize = buildScratchBufferSize; self.refitScratchBufferSize = refitScratchBufferSize }
  public init() { self.init(accelerationStructureSize: 0, buildScratchBufferSize: 0, refitScratchBufferSize: 0) }
}

public struct MTLComponentTransform: Sendable {
  public var scale: MTLPackedFloat3, shear: MTLPackedFloat3, pivot: MTLPackedFloat3, rotation: MTLPackedFloatQuaternion, translation: MTLPackedFloat3
  public init(scale: MTLPackedFloat3, shear: MTLPackedFloat3, pivot: MTLPackedFloat3, rotation: MTLPackedFloatQuaternion, translation: MTLPackedFloat3) { self.scale = scale; self.shear = shear; self.pivot = pivot; self.rotation = rotation; self.translation = translation }
  public init() { self.init(scale: .init(), shear: .init(), pivot: .init(), rotation: .init(), translation: .init()) }
}

public struct MTLAccelerationStructureInstanceDescriptor: Sendable {
  public var transformationMatrix: MTLPackedFloat4x3, options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, accelerationStructureIndex: UInt32
  public init(transformationMatrix: MTLPackedFloat4x3, options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, accelerationStructureIndex: UInt32) { self.transformationMatrix = transformationMatrix; self.options = options; self.mask = mask; self.intersectionFunctionTableOffset = intersectionFunctionTableOffset; self.accelerationStructureIndex = accelerationStructureIndex }
  public init() { self.init(transformationMatrix: .init(), options: [], mask: 0, intersectionFunctionTableOffset: 0, accelerationStructureIndex: 0) }
}

public struct MTLAccelerationStructureUserIDInstanceDescriptor: Sendable {
  public var transformationMatrix: MTLPackedFloat4x3, options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, accelerationStructureIndex: UInt32, userID: UInt32
  public init(transformationMatrix: MTLPackedFloat4x3, options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, accelerationStructureIndex: UInt32, userID: UInt32) { self.transformationMatrix = transformationMatrix; self.options = options; self.mask = mask; self.intersectionFunctionTableOffset = intersectionFunctionTableOffset; self.accelerationStructureIndex = accelerationStructureIndex; self.userID = userID }
  public init() { self.init(transformationMatrix: .init(), options: [], mask: 0, intersectionFunctionTableOffset: 0, accelerationStructureIndex: 0, userID: 0) }
}

public struct MTLAccelerationStructureMotionInstanceDescriptor: Sendable {
  public var options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, accelerationStructureIndex: UInt32, userID: UInt32, motionTransformsStartIndex: UInt32, motionTransformsCount: UInt32, motionStartBorderMode: MTLMotionBorderMode, motionEndBorderMode: MTLMotionBorderMode, motionStartTime: Float, motionEndTime: Float
  public init(options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, accelerationStructureIndex: UInt32, userID: UInt32, motionTransformsStartIndex: UInt32, motionTransformsCount: UInt32, motionStartBorderMode: MTLMotionBorderMode, motionEndBorderMode: MTLMotionBorderMode, motionStartTime: Float, motionEndTime: Float) { self.options = options; self.mask = mask; self.intersectionFunctionTableOffset = intersectionFunctionTableOffset; self.accelerationStructureIndex = accelerationStructureIndex; self.userID = userID; self.motionTransformsStartIndex = motionTransformsStartIndex; self.motionTransformsCount = motionTransformsCount; self.motionStartBorderMode = motionStartBorderMode; self.motionEndBorderMode = motionEndBorderMode; self.motionStartTime = motionStartTime; self.motionEndTime = motionEndTime }
  public init() { self.init(options: [], mask: 0, intersectionFunctionTableOffset: 0, accelerationStructureIndex: 0, userID: 0, motionTransformsStartIndex: 0, motionTransformsCount: 0, motionStartBorderMode: .clamp, motionEndBorderMode: .clamp, motionStartTime: 0, motionEndTime: 0) }
}

public struct MTLIndirectAccelerationStructureInstanceDescriptor: Sendable {
  public var transformationMatrix: MTLPackedFloat4x3, options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, userID: UInt32, accelerationStructureID: MTLResourceID
  public init(transformationMatrix: MTLPackedFloat4x3, options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, userID: UInt32, accelerationStructureID: MTLResourceID) { self.transformationMatrix = transformationMatrix; self.options = options; self.mask = mask; self.intersectionFunctionTableOffset = intersectionFunctionTableOffset; self.userID = userID; self.accelerationStructureID = accelerationStructureID }
  public init() { self.init(transformationMatrix: .init(), options: [], mask: 0, intersectionFunctionTableOffset: 0, userID: 0, accelerationStructureID: .init()) }
}

public struct MTLIndirectAccelerationStructureMotionInstanceDescriptor: Sendable {
  public var options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, userID: UInt32, accelerationStructureID: MTLResourceID, motionTransformsStartIndex: UInt32, motionTransformsCount: UInt32, motionStartBorderMode: MTLMotionBorderMode, motionEndBorderMode: MTLMotionBorderMode, motionStartTime: Float, motionEndTime: Float
  public init(options: MTLAccelerationStructureInstanceOptions, mask: UInt32, intersectionFunctionTableOffset: UInt32, userID: UInt32, accelerationStructureID: MTLResourceID, motionTransformsStartIndex: UInt32, motionTransformsCount: UInt32, motionStartBorderMode: MTLMotionBorderMode, motionEndBorderMode: MTLMotionBorderMode, motionStartTime: Float, motionEndTime: Float) { self.options = options; self.mask = mask; self.intersectionFunctionTableOffset = intersectionFunctionTableOffset; self.userID = userID; self.accelerationStructureID = accelerationStructureID; self.motionTransformsStartIndex = motionTransformsStartIndex; self.motionTransformsCount = motionTransformsCount; self.motionStartBorderMode = motionStartBorderMode; self.motionEndBorderMode = motionEndBorderMode; self.motionStartTime = motionStartTime; self.motionEndTime = motionEndTime }
  public init() { self.init(options: [], mask: 0, intersectionFunctionTableOffset: 0, userID: 0, accelerationStructureID: .init(), motionTransformsStartIndex: 0, motionTransformsCount: 0, motionStartBorderMode: .clamp, motionEndBorderMode: .clamp, motionStartTime: 0, motionEndTime: 0) }
}

public struct MTLIntersectionFunctionBufferArguments: Sendable {
  public var intersectionFunctionBuffer: UInt64, intersectionFunctionBufferSize: UInt64, intersectionFunctionStride: UInt64
  public init(intersectionFunctionBuffer: UInt64, intersectionFunctionBufferSize: UInt64, intersectionFunctionStride: UInt64) { self.intersectionFunctionBuffer = intersectionFunctionBuffer; self.intersectionFunctionBufferSize = intersectionFunctionBufferSize; self.intersectionFunctionStride = intersectionFunctionStride }
  public init() { self.init(intersectionFunctionBuffer: 0, intersectionFunctionBufferSize: 0, intersectionFunctionStride: 0) }
}

open class MTLMotionKeyframeData: NSObject, NSCopying {
  open var buffer: (any MTLBuffer)?
  open var offset: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLMotionKeyframeData) { let c = o; c.buffer = buffer; c.offset = offset }
}
open class MTLAccelerationStructureDescriptor: NSObject, NSCopying {
  open var usage: MTLAccelerationStructureUsage = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLAccelerationStructureDescriptor) { let c = o; c.usage = usage }
}
open class MTLAccelerationStructureGeometryDescriptor: NSObject, NSCopying {
  open var allowDuplicateIntersectionFunctionInvocation: Bool = false
  open var intersectionFunctionTableOffset: Int = 0
  open var label: String?
  open var opaque: Bool = true
  open var primitiveDataBuffer: (any MTLBuffer)?
  open var primitiveDataBufferOffset: Int = 0
  open var primitiveDataElementSize: Int = 0
  open var primitiveDataStride: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { let c = o; c.allowDuplicateIntersectionFunctionInvocation = allowDuplicateIntersectionFunctionInvocation; c.intersectionFunctionTableOffset = intersectionFunctionTableOffset; c.label = label; c.opaque = opaque; c.primitiveDataBuffer = primitiveDataBuffer; c.primitiveDataBufferOffset = primitiveDataBufferOffset; c.primitiveDataElementSize = primitiveDataElementSize; c.primitiveDataStride = primitiveDataStride }
}
open class MTLAccelerationStructureTriangleGeometryDescriptor: MTLAccelerationStructureGeometryDescriptor {
  open var indexBuffer: (any MTLBuffer)?
  open var indexBufferOffset: Int = 0
  open var indexType: MTLIndexType = .uint32
  open var transformationMatrixBuffer: (any MTLBuffer)?
  open var transformationMatrixBufferOffset: Int = 0
  open var transformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var triangleCount: Int = 0
  open var vertexBuffer: (any MTLBuffer)?
  open var vertexBufferOffset: Int = 0
  open var vertexFormat: MTLAttributeFormat = .float3
  open var vertexStride: Int = 0
  override func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTLAccelerationStructureTriangleGeometryDescriptor else { return }; c.indexBuffer = indexBuffer; c.indexBufferOffset = indexBufferOffset; c.indexType = indexType; c.transformationMatrixBuffer = transformationMatrixBuffer; c.transformationMatrixBufferOffset = transformationMatrixBufferOffset; c.transformationMatrixLayout = transformationMatrixLayout; c.triangleCount = triangleCount; c.vertexBuffer = vertexBuffer; c.vertexBufferOffset = vertexBufferOffset; c.vertexFormat = vertexFormat; c.vertexStride = vertexStride }
}
open class MTLAccelerationStructureBoundingBoxGeometryDescriptor: MTLAccelerationStructureGeometryDescriptor {
  open var boundingBoxBuffer: (any MTLBuffer)?
  open var boundingBoxBufferOffset: Int = 0
  open var boundingBoxCount: Int = 0
  open var boundingBoxStride: Int = 24
  override func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTLAccelerationStructureBoundingBoxGeometryDescriptor else { return }; c.boundingBoxBuffer = boundingBoxBuffer; c.boundingBoxBufferOffset = boundingBoxBufferOffset; c.boundingBoxCount = boundingBoxCount; c.boundingBoxStride = boundingBoxStride }
}
open class MTLAccelerationStructureCurveGeometryDescriptor: MTLAccelerationStructureGeometryDescriptor {
  open var controlPointBuffer: (any MTLBuffer)?
  open var controlPointBufferOffset: Int = 0
  open var controlPointCount: Int = 0
  open var controlPointFormat: MTLAttributeFormat = .float3
  open var controlPointStride: Int = 0
  open var curveBasis: MTLCurveBasis = .bSpline
  open var curveEndCaps: MTLCurveEndCaps = .none
  open var curveType: MTLCurveType = .round
  open var indexBuffer: (any MTLBuffer)?
  open var indexBufferOffset: Int = 0
  open var indexType: MTLIndexType = .uint32
  open var radiusBuffer: (any MTLBuffer)?
  open var radiusBufferOffset: Int = 0
  open var radiusFormat: MTLAttributeFormat = .float
  open var radiusStride: Int = 0
  open var segmentControlPointCount: Int = 0
  open var segmentCount: Int = 0
  override func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTLAccelerationStructureCurveGeometryDescriptor else { return }; c.controlPointBuffer = controlPointBuffer; c.controlPointBufferOffset = controlPointBufferOffset; c.controlPointCount = controlPointCount; c.controlPointFormat = controlPointFormat; c.controlPointStride = controlPointStride; c.curveBasis = curveBasis; c.curveEndCaps = curveEndCaps; c.curveType = curveType; c.indexBuffer = indexBuffer; c.indexBufferOffset = indexBufferOffset; c.indexType = indexType; c.radiusBuffer = radiusBuffer; c.radiusBufferOffset = radiusBufferOffset; c.radiusFormat = radiusFormat; c.radiusStride = radiusStride; c.segmentControlPointCount = segmentControlPointCount; c.segmentCount = segmentCount }
}
open class MTLAccelerationStructureMotionTriangleGeometryDescriptor: MTLAccelerationStructureGeometryDescriptor {
  open var indexBuffer: (any MTLBuffer)?
  open var indexBufferOffset: Int = 0
  open var indexType: MTLIndexType = .uint32
  open var transformationMatrixBuffer: (any MTLBuffer)?
  open var transformationMatrixBufferOffset: Int = 0
  open var transformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var triangleCount: Int = 0
  open var vertexBuffers: [MTLMotionKeyframeData] = []
  open var vertexFormat: MTLAttributeFormat = .float3
  open var vertexStride: Int = 0
  override func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTLAccelerationStructureMotionTriangleGeometryDescriptor else { return }; c.indexBuffer = indexBuffer; c.indexBufferOffset = indexBufferOffset; c.indexType = indexType; c.transformationMatrixBuffer = transformationMatrixBuffer; c.transformationMatrixBufferOffset = transformationMatrixBufferOffset; c.transformationMatrixLayout = transformationMatrixLayout; c.triangleCount = triangleCount; c.vertexBuffers = vertexBuffers; c.vertexFormat = vertexFormat; c.vertexStride = vertexStride }
}
open class MTLAccelerationStructureMotionBoundingBoxGeometryDescriptor: MTLAccelerationStructureGeometryDescriptor {
  open var boundingBoxBuffers: [MTLMotionKeyframeData] = []
  open var boundingBoxCount: Int = 0
  open var boundingBoxStride: Int = 24
  override func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTLAccelerationStructureMotionBoundingBoxGeometryDescriptor else { return }; c.boundingBoxBuffers = boundingBoxBuffers; c.boundingBoxCount = boundingBoxCount; c.boundingBoxStride = boundingBoxStride }
}
open class MTLAccelerationStructureMotionCurveGeometryDescriptor: MTLAccelerationStructureGeometryDescriptor {
  open var controlPointBuffers: [MTLMotionKeyframeData] = []
  open var controlPointCount: Int = 0
  open var controlPointFormat: MTLAttributeFormat = .float3
  open var controlPointStride: Int = 0
  open var curveBasis: MTLCurveBasis = .bSpline
  open var curveEndCaps: MTLCurveEndCaps = .none
  open var curveType: MTLCurveType = .round
  open var indexBuffer: (any MTLBuffer)?
  open var indexBufferOffset: Int = 0
  open var indexType: MTLIndexType = .uint32
  open var radiusBuffers: [MTLMotionKeyframeData] = []
  open var radiusFormat: MTLAttributeFormat = .float
  open var radiusStride: Int = 0
  open var segmentControlPointCount: Int = 0
  open var segmentCount: Int = 0
  override func fill(_ o: MTLAccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTLAccelerationStructureMotionCurveGeometryDescriptor else { return }; c.controlPointBuffers = controlPointBuffers; c.controlPointCount = controlPointCount; c.controlPointFormat = controlPointFormat; c.controlPointStride = controlPointStride; c.curveBasis = curveBasis; c.curveEndCaps = curveEndCaps; c.curveType = curveType; c.indexBuffer = indexBuffer; c.indexBufferOffset = indexBufferOffset; c.indexType = indexType; c.radiusBuffers = radiusBuffers; c.radiusFormat = radiusFormat; c.radiusStride = radiusStride; c.segmentControlPointCount = segmentControlPointCount; c.segmentCount = segmentCount }
}
open class MTLPrimitiveAccelerationStructureDescriptor: MTLAccelerationStructureDescriptor {
  open var geometryDescriptors: [MTLAccelerationStructureGeometryDescriptor]?
  open var motionEndBorderMode: MTLMotionBorderMode = .clamp
  open var motionEndTime: Float = 1
  open var motionKeyframeCount: Int = 1
  open var motionStartBorderMode: MTLMotionBorderMode = .clamp
  open var motionStartTime: Float = 0
  override func fill(_ o: MTLAccelerationStructureDescriptor) { super.fill(o); guard let c = o as? MTLPrimitiveAccelerationStructureDescriptor else { return }; c.geometryDescriptors = geometryDescriptors; c.motionEndBorderMode = motionEndBorderMode; c.motionEndTime = motionEndTime; c.motionKeyframeCount = motionKeyframeCount; c.motionStartBorderMode = motionStartBorderMode; c.motionStartTime = motionStartTime }
}
open class MTLInstanceAccelerationStructureDescriptor: MTLAccelerationStructureDescriptor {
  open var instanceCount: Int = 0
  open var instancedAccelerationStructures: [any MTLAccelerationStructure]?
  open var instanceDescriptorBuffer: (any MTLBuffer)?
  open var instanceDescriptorBufferOffset: Int = 0
  open var instanceDescriptorStride: Int = 0
  open var instanceDescriptorType: MTLAccelerationStructureInstanceDescriptorType = .default
  open var instanceTransformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var motionTransformBuffer: (any MTLBuffer)?
  open var motionTransformBufferOffset: Int = 0
  open var motionTransformCount: Int = 0
  open var motionTransformStride: Int = 0
  open var motionTransformType: MTLTransformType = .packedFloat4x3
  override func fill(_ o: MTLAccelerationStructureDescriptor) { super.fill(o); guard let c = o as? MTLInstanceAccelerationStructureDescriptor else { return }; c.instanceCount = instanceCount; c.instancedAccelerationStructures = instancedAccelerationStructures; c.instanceDescriptorBuffer = instanceDescriptorBuffer; c.instanceDescriptorBufferOffset = instanceDescriptorBufferOffset; c.instanceDescriptorStride = instanceDescriptorStride; c.instanceDescriptorType = instanceDescriptorType; c.instanceTransformationMatrixLayout = instanceTransformationMatrixLayout; c.motionTransformBuffer = motionTransformBuffer; c.motionTransformBufferOffset = motionTransformBufferOffset; c.motionTransformCount = motionTransformCount; c.motionTransformStride = motionTransformStride; c.motionTransformType = motionTransformType }
}
open class MTLIndirectInstanceAccelerationStructureDescriptor: MTLAccelerationStructureDescriptor {
  open var instanceCountBuffer: (any MTLBuffer)?
  open var instanceCountBufferOffset: Int = 0
  open var instanceDescriptorBuffer: (any MTLBuffer)?
  open var instanceDescriptorBufferOffset: Int = 0
  open var instanceDescriptorStride: Int = 0
  open var instanceDescriptorType: MTLAccelerationStructureInstanceDescriptorType = .default
  open var instanceTransformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var maxInstanceCount: Int = 0
  open var maxMotionTransformCount: Int = 0
  open var motionTransformBuffer: (any MTLBuffer)?
  open var motionTransformBufferOffset: Int = 0
  open var motionTransformCountBuffer: (any MTLBuffer)?
  open var motionTransformCountBufferOffset: Int = 0
  open var motionTransformStride: Int = 0
  open var motionTransformType: MTLTransformType = .packedFloat4x3
  override func fill(_ o: MTLAccelerationStructureDescriptor) { super.fill(o); guard let c = o as? MTLIndirectInstanceAccelerationStructureDescriptor else { return }; c.instanceCountBuffer = instanceCountBuffer; c.instanceCountBufferOffset = instanceCountBufferOffset; c.instanceDescriptorBuffer = instanceDescriptorBuffer; c.instanceDescriptorBufferOffset = instanceDescriptorBufferOffset; c.instanceDescriptorStride = instanceDescriptorStride; c.instanceDescriptorType = instanceDescriptorType; c.instanceTransformationMatrixLayout = instanceTransformationMatrixLayout; c.maxInstanceCount = maxInstanceCount; c.maxMotionTransformCount = maxMotionTransformCount; c.motionTransformBuffer = motionTransformBuffer; c.motionTransformBufferOffset = motionTransformBufferOffset; c.motionTransformCountBuffer = motionTransformCountBuffer; c.motionTransformCountBufferOffset = motionTransformCountBufferOffset; c.motionTransformStride = motionTransformStride; c.motionTransformType = motionTransformType }
}
open class MTLAccelerationStructurePassSampleBufferAttachmentDescriptor: NSObject, NSCopying {
  open var endOfEncoderSampleIndex: Int = 0
  open var sampleBuffer: (any MTLCounterSampleBuffer)?
  open var startOfEncoderSampleIndex: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLAccelerationStructurePassSampleBufferAttachmentDescriptor) { let c = o; c.endOfEncoderSampleIndex = endOfEncoderSampleIndex; c.sampleBuffer = sampleBuffer; c.startOfEncoderSampleIndex = startOfEncoderSampleIndex }
}
open class MTLAccelerationStructurePassSampleBufferAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLAccelerationStructurePassSampleBufferAttachmentDescriptor] = [:]
  open subscript(attachmentIndex: Int) -> MTLAccelerationStructurePassSampleBufferAttachmentDescriptor! {
    get { if let d = all[attachmentIndex] { return d }; precondition((0..<4).contains(attachmentIndex), "MTLAccelerationStructurePassSampleBufferAttachmentDescriptorArray has 4 places"); let d = MTLAccelerationStructurePassSampleBufferAttachmentDescriptor(); all[attachmentIndex] = d; return d }
    set { all[attachmentIndex] = newValue?.copy() as? MTLAccelerationStructurePassSampleBufferAttachmentDescriptor }
  }
}
open class MTLAccelerationStructurePassDescriptor: NSObject, NSCopying {
  public let sampleBufferAttachments = MTLAccelerationStructurePassSampleBufferAttachmentDescriptorArray()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.sampleBufferAttachments.all = sampleBufferAttachments.all.mapValues { $0.copy() as! MTLAccelerationStructurePassSampleBufferAttachmentDescriptor }; return c }
}
public protocol MTLAccelerationStructure: MTLResource { var size: Int { get }; var gpuResourceID: MTLResourceID { get } }
public protocol MTLAccelerationStructureCommandEncoder: MTLCommandEncoder {
  func build(accelerationStructure: any MTLAccelerationStructure, descriptor: MTLAccelerationStructureDescriptor, scratchBuffer: any MTLBuffer, scratchBufferOffset: Int)
  func copy(sourceAccelerationStructure: any MTLAccelerationStructure, destinationAccelerationStructure: any MTLAccelerationStructure)
  func copyAndCompact(sourceAccelerationStructure: any MTLAccelerationStructure, destinationAccelerationStructure: any MTLAccelerationStructure)
  func refit(sourceAccelerationStructure: any MTLAccelerationStructure, descriptor: MTLAccelerationStructureDescriptor, destinationAccelerationStructure: (any MTLAccelerationStructure)?, scratchBuffer: (any MTLBuffer)?, scratchBufferOffset: Int)
  func refit(sourceAccelerationStructure: any MTLAccelerationStructure, descriptor: MTLAccelerationStructureDescriptor, destinationAccelerationStructure: (any MTLAccelerationStructure)?, scratchBuffer: (any MTLBuffer)?, scratchBufferOffset: Int, options: MTLAccelerationStructureRefitOptions)
  func sampleCounters(sampleBuffer: any MTLCounterSampleBuffer, sampleIndex: Int, barrier: Bool)
  func updateFence(_ fence: any MTLFence)
  func useHeap(_ heap: any MTLHeap)
  func useHeaps(_ heaps: [any MTLHeap])
  func useResource(_ resource: any MTLResource, usage: MTLResourceUsage)
  func useResources(_ resources: [any MTLResource], usage: MTLResourceUsage)
  func waitForFence(_ fence: any MTLFence)
  func writeCompactedSize(accelerationStructure: any MTLAccelerationStructure, buffer: any MTLBuffer, offset: Int)
  func writeCompactedSize(accelerationStructure: any MTLAccelerationStructure, buffer: any MTLBuffer, offset: Int, sizeDataType: MTLDataType)
}

extension MTLDevice {
  public func accelerationStructureSizes(descriptor: MTLAccelerationStructureDescriptor) -> MTLAccelerationStructureSizes { .init() }
  public func heapAccelerationStructureSizeAndAlign(size: Int) -> MTLSizeAndAlign { MTLSizeAndAlign(size: 0, align: 0) }
  public func heapAccelerationStructureSizeAndAlign(descriptor: MTLAccelerationStructureDescriptor) -> MTLSizeAndAlign { MTLSizeAndAlign(size: 0, align: 0) }
  public func makeAccelerationStructure(size: Int) -> (any MTLAccelerationStructure)? { nil }
  public func makeAccelerationStructure(descriptor: MTLAccelerationStructureDescriptor) -> (any MTLAccelerationStructure)? { nil }
}
extension MTLHeap {
  public func makeAccelerationStructure(size: Int) -> (any MTLAccelerationStructure)? { nil }
  public func makeAccelerationStructure(size: Int, offset: Int) -> (any MTLAccelerationStructure)? { nil }
  public func makeAccelerationStructure(descriptor: MTLAccelerationStructureDescriptor) -> (any MTLAccelerationStructure)? { nil }
  public func makeAccelerationStructure(descriptor: MTLAccelerationStructureDescriptor, offset: Int) -> (any MTLAccelerationStructure)? { nil }
}
extension MTLCommandBuffer {
  public func makeAccelerationStructureCommandEncoder() -> (any MTLAccelerationStructureCommandEncoder)? { nil }
  public func makeAccelerationStructureCommandEncoder(descriptor: MTLAccelerationStructurePassDescriptor) -> any MTLAccelerationStructureCommandEncoder { fatalError("This device has no ray tracing: supportsRaytracing is false.") }
}

// MARK: Tables of functions that shaders call through

public struct MTLIntersectionFunctionSignature: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let instancing = Self(rawValue: 1), triangleData = Self(rawValue: 2), worldSpaceData = Self(rawValue: 4), instanceMotion = Self(rawValue: 8), primitiveMotion = Self(rawValue: 16)
  public static let extendedLimits = Self(rawValue: 32), maxLevels = Self(rawValue: 64), curveData = Self(rawValue: 128), intersectionFunctionBuffer = Self(rawValue: 256), userData = Self(rawValue: 512)
}
public protocol MTLFunctionHandle: NSObjectProtocol, Sendable { var device: any MTLDevice { get }; var functionType: MTLFunctionType { get }; var name: String { get }; var gpuResourceID: MTLResourceID { get } }
public protocol MTLVisibleFunctionTable: MTLResource {
  var gpuResourceID: MTLResourceID { get }
  func setFunction(_ function: (any MTLFunctionHandle)?, index: Int)
  func setFunctions(_ functions: [(any MTLFunctionHandle)?], range: Range<Int>)
}
public protocol MTLIntersectionFunctionTable: MTLResource {
  var gpuResourceID: MTLResourceID { get }
  func setBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int)
  func setBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>)
  func setFunction(_ function: (any MTLFunctionHandle)?, index: Int)
  func setFunctions(_ functions: [(any MTLFunctionHandle)?], range: Range<Int>)
  func setOpaqueTriangleIntersectionFunction(signature: MTLIntersectionFunctionSignature, index: Int)
  func setOpaqueTriangleIntersectionFunction(signature: MTLIntersectionFunctionSignature, range: NSRange)
  func setOpaqueCurveIntersectionFunction(signature: MTLIntersectionFunctionSignature, index: Int)
  func setOpaqueCurveIntersectionFunction(signature: MTLIntersectionFunctionSignature, range: NSRange)
  func setVisibleFunctionTable(_ functionTable: (any MTLVisibleFunctionTable)?, bufferIndex: Int)
  func setVisibleFunctionTables(_ functionTables: [(any MTLVisibleFunctionTable)?], bufferRange: Range<Int>)
}
open class MTLVisibleFunctionTableDescriptor: NSObject, NSCopying {
  open var functionCount = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.functionCount = functionCount; return c }
}
open class MTLIntersectionFunctionTableDescriptor: NSObject, NSCopying {
  open var functionCount = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.functionCount = functionCount; return c }
}
public final class MTLIntersectionFunctionDescriptor: MTLFunctionDescriptor, @unchecked Sendable {}
open class MTLRenderPipelineFunctionsDescriptor: NSObject, NSCopying {
  open var vertexAdditionalBinaryFunctions: [any MTLFunction]?, fragmentAdditionalBinaryFunctions: [any MTLFunction]?, tileAdditionalBinaryFunctions: [any MTLFunction]?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.vertexAdditionalBinaryFunctions = vertexAdditionalBinaryFunctions; c.fragmentAdditionalBinaryFunctions = fragmentAdditionalBinaryFunctions; c.tileAdditionalBinaryFunctions = tileAdditionalBinaryFunctions; return c }
}
private let noTables = MTLLibraryError(.unsupported, "This device has no function pointers: supportsFunctionPointers is false.")
extension MTLDevice { public func functionHandle(function: any MTLFunction) -> (any MTLFunctionHandle)? { nil } }
extension MTLComputePipelineState {
  public func functionHandle(function: any MTLFunction) -> (any MTLFunctionHandle)? { nil }
  public func functionHandle(withName name: String) -> (any MTLFunctionHandle)? { nil }
  public func makeVisibleFunctionTable(descriptor: MTLVisibleFunctionTableDescriptor) -> (any MTLVisibleFunctionTable)? { nil }
  public func makeIntersectionFunctionTable(descriptor: MTLIntersectionFunctionTableDescriptor) -> (any MTLIntersectionFunctionTable)? { nil }
  public func makeComputePipelineStateWithAdditionalBinaryFunctions(functions: [any MTLFunction]) throws -> any MTLComputePipelineState { if functions.isEmpty { return self }; throw noTables }
}
extension MTLRenderPipelineState {
  public func functionHandle(function: any MTLFunction, stage: MTLRenderStages) -> (any MTLFunctionHandle)? { nil }
  public func functionHandle(withName name: String, stage: MTLRenderStages) -> (any MTLFunctionHandle)? { nil }
  public func makeVisibleFunctionTable(descriptor: MTLVisibleFunctionTableDescriptor, stage: MTLRenderStages) -> (any MTLVisibleFunctionTable)? { nil }
  public func makeIntersectionFunctionTable(descriptor: MTLIntersectionFunctionTableDescriptor, stage: MTLRenderStages) -> (any MTLIntersectionFunctionTable)? { nil }
  public func makeRenderPipelineState(additionalBinaryFunctions: MTLRenderPipelineFunctionsDescriptor) throws -> any MTLRenderPipelineState { throw noTables }
}
extension MTLLibrary {
  public func makeIntersectionFunction(descriptor: MTLIntersectionFunctionDescriptor) throws -> any MTLFunction { throw noTables }
  @preconcurrency public func makeIntersectionFunction(descriptor: MTLIntersectionFunctionDescriptor, completionHandler: @escaping @Sendable ((any MTLFunction)?, (any Error)?) -> Void) { DispatchQueue.global().async { completionHandler(nil, noTables) } }
}
/// There are no tables and no structures, so these can only be told nil.
extension MTLRenderCommandEncoder {
  public func setFragmentAccelerationStructure(_ accelerationStructure: (any MTLAccelerationStructure)?, bufferIndex: Int) {}
  public func setFragmentIntersectionFunctionTable(_ intersectionFunctionTable: (any MTLIntersectionFunctionTable)?, bufferIndex: Int) {}
  public func setFragmentIntersectionFunctionTables(_ functionTables: [(any MTLIntersectionFunctionTable)?], bufferRange: Range<Int>) {}
  public func setFragmentVisibleFunctionTable(_ functionTable: (any MTLVisibleFunctionTable)?, bufferIndex: Int) {}
  public func setFragmentVisibleFunctionTables(_ functionTables: [(any MTLVisibleFunctionTable)?], bufferRange: Range<Int>) {}
  public func setTileAccelerationStructure(_ accelerationStructure: (any MTLAccelerationStructure)?, bufferIndex: Int) {}
  public func setTileIntersectionFunctionTable(_ intersectionFunctionTable: (any MTLIntersectionFunctionTable)?, bufferIndex: Int) {}
  public func setTileIntersectionFunctionTables(_ functionTables: [(any MTLIntersectionFunctionTable)?], bufferRange: Range<Int>) {}
  public func setTileVisibleFunctionTable(_ functionTable: (any MTLVisibleFunctionTable)?, bufferIndex: Int) {}
  public func setTileVisibleFunctionTables(_ functionTables: [(any MTLVisibleFunctionTable)?], bufferRange: Range<Int>) {}
  public func setVertexAccelerationStructure(_ accelerationStructure: (any MTLAccelerationStructure)?, bufferIndex: Int) {}
  public func setVertexIntersectionFunctionTable(_ intersectionFunctionTable: (any MTLIntersectionFunctionTable)?, bufferIndex: Int) {}
  public func setVertexIntersectionFunctionTables(_ functionTables: [(any MTLIntersectionFunctionTable)?], bufferRange: Range<Int>) {}
  public func setVertexVisibleFunctionTable(_ functionTable: (any MTLVisibleFunctionTable)?, bufferIndex: Int) {}
  public func setVertexVisibleFunctionTables(_ functionTables: [(any MTLVisibleFunctionTable)?], bufferRange: Range<Int>) {}
}
extension MTLComputeCommandEncoder {
  public func setAccelerationStructure(_ accelerationStructure: (any MTLAccelerationStructure)?, bufferIndex: Int) {}
  public func setIntersectionFunctionTable(_ intersectionFunctionTable: (any MTLIntersectionFunctionTable)?, bufferIndex: Int) {}
  public func setIntersectionFunctionTables(_ intersectionFunctionTables: [(any MTLIntersectionFunctionTable)?], bufferRange: Range<Int>) {}
  public func setVisibleFunctionTable(_ visibleFunctionTable: (any MTLVisibleFunctionTable)?, bufferIndex: Int) {}
  public func setVisibleFunctionTables(_ visibleFunctionTables: [(any MTLVisibleFunctionTable)?], bufferRange: Range<Int>) {}
}
extension MTLArgumentEncoder {
  public func setAccelerationStructure(_ accelerationStructure: (any MTLAccelerationStructure)?, index: Int) {}
  public func setIntersectionFunctionTable(_ intersectionFunctionTable: (any MTLIntersectionFunctionTable)?, index: Int) {}
  public func setIntersectionFunctionTables(_ intersectionFunctionTables: [(any MTLIntersectionFunctionTable)?], range: Range<Int>) {}
  public func setVisibleFunctionTable(_ visibleFunctionTable: (any MTLVisibleFunctionTable)?, index: Int) {}
  public func setVisibleFunctionTables(_ visibleFunctionTables: [(any MTLVisibleFunctionTable)?], range: Range<Int>) {}
}
