import Foundation

// What apps describe for ray tracing and mesh shaders with Metal 4. This device has neither, like Apple's simulator, and says so when a pipeline or a structure is made.

open class MTL4AccelerationStructureBoundingBoxGeometryDescriptor: MTL4AccelerationStructureGeometryDescriptor {
  open var boundingBoxBuffer: MTL4BufferRange = MTL4BufferRange()
  open var boundingBoxCount: Int = 0
  open var boundingBoxStride: Int = 24
  override func fill(_ o: MTL4AccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTL4AccelerationStructureBoundingBoxGeometryDescriptor else { return }; c.boundingBoxBuffer = boundingBoxBuffer; c.boundingBoxCount = boundingBoxCount; c.boundingBoxStride = boundingBoxStride }
}
open class MTL4AccelerationStructureCurveGeometryDescriptor: MTL4AccelerationStructureGeometryDescriptor {
  open var controlPointBuffer: MTL4BufferRange = MTL4BufferRange()
  open var controlPointCount: Int = 0
  open var controlPointFormat: MTLAttributeFormat = .float3
  open var controlPointStride: Int = 0
  open var curveBasis: MTLCurveBasis = .bSpline
  open var curveEndCaps: MTLCurveEndCaps = .none
  open var curveType: MTLCurveType = .round
  open var indexBuffer: MTL4BufferRange = MTL4BufferRange()
  open var indexType: MTLIndexType = .uint32
  open var radiusBuffer: MTL4BufferRange = MTL4BufferRange()
  open var radiusFormat: MTLAttributeFormat = .float
  open var radiusStride: Int = 0
  open var segmentControlPointCount: Int = 0
  open var segmentCount: Int = 0
  override func fill(_ o: MTL4AccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTL4AccelerationStructureCurveGeometryDescriptor else { return }; c.controlPointBuffer = controlPointBuffer; c.controlPointCount = controlPointCount; c.controlPointFormat = controlPointFormat; c.controlPointStride = controlPointStride; c.curveBasis = curveBasis; c.curveEndCaps = curveEndCaps; c.curveType = curveType; c.indexBuffer = indexBuffer; c.indexType = indexType; c.radiusBuffer = radiusBuffer; c.radiusFormat = radiusFormat; c.radiusStride = radiusStride; c.segmentControlPointCount = segmentControlPointCount; c.segmentCount = segmentCount }
}
open class MTL4AccelerationStructureDescriptor: MTLAccelerationStructureDescriptor {
}
open class MTL4AccelerationStructureGeometryDescriptor: NSObject, NSCopying {
  open var allowDuplicateIntersectionFunctionInvocation: Bool = false
  open var intersectionFunctionTableOffset: Int = 0
  open var label: String?
  open var opaque: Bool = true
  open var primitiveDataBuffer: MTL4BufferRange = MTL4BufferRange()
  open var primitiveDataElementSize: Int = 0
  open var primitiveDataStride: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTL4AccelerationStructureGeometryDescriptor) { c.allowDuplicateIntersectionFunctionInvocation = allowDuplicateIntersectionFunctionInvocation; c.intersectionFunctionTableOffset = intersectionFunctionTableOffset; c.label = label; c.opaque = opaque; c.primitiveDataBuffer = primitiveDataBuffer; c.primitiveDataElementSize = primitiveDataElementSize; c.primitiveDataStride = primitiveDataStride }
}
open class MTL4AccelerationStructureMotionBoundingBoxGeometryDescriptor: MTL4AccelerationStructureGeometryDescriptor {
  open var boundingBoxBuffers: MTL4BufferRange = MTL4BufferRange()
  open var boundingBoxCount: Int = 0
  open var boundingBoxStride: Int = 24
  override func fill(_ o: MTL4AccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTL4AccelerationStructureMotionBoundingBoxGeometryDescriptor else { return }; c.boundingBoxBuffers = boundingBoxBuffers; c.boundingBoxCount = boundingBoxCount; c.boundingBoxStride = boundingBoxStride }
}
open class MTL4AccelerationStructureMotionCurveGeometryDescriptor: MTL4AccelerationStructureGeometryDescriptor {
  open var controlPointBuffers: MTL4BufferRange = MTL4BufferRange()
  open var controlPointCount: Int = 0
  open var controlPointFormat: MTLAttributeFormat = .float3
  open var controlPointStride: Int = 0
  open var curveBasis: MTLCurveBasis = .bSpline
  open var curveEndCaps: MTLCurveEndCaps = .none
  open var curveType: MTLCurveType = .round
  open var indexBuffer: MTL4BufferRange = MTL4BufferRange()
  open var indexType: MTLIndexType = .uint32
  open var radiusBuffers: MTL4BufferRange = MTL4BufferRange()
  open var radiusFormat: MTLAttributeFormat = .float
  open var radiusStride: Int = 0
  open var segmentControlPointCount: Int = 0
  open var segmentCount: Int = 0
  override func fill(_ o: MTL4AccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTL4AccelerationStructureMotionCurveGeometryDescriptor else { return }; c.controlPointBuffers = controlPointBuffers; c.controlPointCount = controlPointCount; c.controlPointFormat = controlPointFormat; c.controlPointStride = controlPointStride; c.curveBasis = curveBasis; c.curveEndCaps = curveEndCaps; c.curveType = curveType; c.indexBuffer = indexBuffer; c.indexType = indexType; c.radiusBuffers = radiusBuffers; c.radiusFormat = radiusFormat; c.radiusStride = radiusStride; c.segmentControlPointCount = segmentControlPointCount; c.segmentCount = segmentCount }
}
open class MTL4AccelerationStructureMotionTriangleGeometryDescriptor: MTL4AccelerationStructureGeometryDescriptor {
  open var indexBuffer: MTL4BufferRange = MTL4BufferRange()
  open var indexType: MTLIndexType = .uint32
  open var transformationMatrixBuffer: MTL4BufferRange = MTL4BufferRange()
  open var transformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var triangleCount: Int = 0
  open var vertexBuffers: MTL4BufferRange = MTL4BufferRange()
  open var vertexFormat: MTLAttributeFormat = .float3
  open var vertexStride: Int = 0
  override func fill(_ o: MTL4AccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTL4AccelerationStructureMotionTriangleGeometryDescriptor else { return }; c.indexBuffer = indexBuffer; c.indexType = indexType; c.transformationMatrixBuffer = transformationMatrixBuffer; c.transformationMatrixLayout = transformationMatrixLayout; c.triangleCount = triangleCount; c.vertexBuffers = vertexBuffers; c.vertexFormat = vertexFormat; c.vertexStride = vertexStride }
}
open class MTL4AccelerationStructureTriangleGeometryDescriptor: MTL4AccelerationStructureGeometryDescriptor {
  open var indexBuffer: MTL4BufferRange = MTL4BufferRange()
  open var indexType: MTLIndexType = .uint32
  open var transformationMatrixBuffer: MTL4BufferRange = MTL4BufferRange()
  open var transformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var triangleCount: Int = 0
  open var vertexBuffer: MTL4BufferRange = MTL4BufferRange()
  open var vertexFormat: MTLAttributeFormat = .float3
  open var vertexStride: Int = 0
  override func fill(_ o: MTL4AccelerationStructureGeometryDescriptor) { super.fill(o); guard let c = o as? MTL4AccelerationStructureTriangleGeometryDescriptor else { return }; c.indexBuffer = indexBuffer; c.indexType = indexType; c.transformationMatrixBuffer = transformationMatrixBuffer; c.transformationMatrixLayout = transformationMatrixLayout; c.triangleCount = triangleCount; c.vertexBuffer = vertexBuffer; c.vertexFormat = vertexFormat; c.vertexStride = vertexStride }
}
open class MTL4IndirectInstanceAccelerationStructureDescriptor: MTL4AccelerationStructureDescriptor {
  open var instanceCountBuffer: MTL4BufferRange = MTL4BufferRange()
  open var instanceDescriptorBuffer: MTL4BufferRange = MTL4BufferRange()
  open var instanceDescriptorStride: Int = 0
  open var instanceDescriptorType: MTLAccelerationStructureInstanceDescriptorType = .default
  open var instanceTransformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var maxInstanceCount: Int = 0
  open var maxMotionTransformCount: Int = 0
  open var motionTransformBuffer: MTL4BufferRange = MTL4BufferRange()
  open var motionTransformCountBuffer: MTL4BufferRange = MTL4BufferRange()
  open var motionTransformStride: Int = 0
  open var motionTransformType: MTLTransformType = .packedFloat4x3
  override func fill(_ o: MTLAccelerationStructureDescriptor) { super.fill(o); guard let c = o as? MTL4IndirectInstanceAccelerationStructureDescriptor else { return }; c.instanceCountBuffer = instanceCountBuffer; c.instanceDescriptorBuffer = instanceDescriptorBuffer; c.instanceDescriptorStride = instanceDescriptorStride; c.instanceDescriptorType = instanceDescriptorType; c.instanceTransformationMatrixLayout = instanceTransformationMatrixLayout; c.maxInstanceCount = maxInstanceCount; c.maxMotionTransformCount = maxMotionTransformCount; c.motionTransformBuffer = motionTransformBuffer; c.motionTransformCountBuffer = motionTransformCountBuffer; c.motionTransformStride = motionTransformStride; c.motionTransformType = motionTransformType }
}
open class MTL4InstanceAccelerationStructureDescriptor: MTL4AccelerationStructureDescriptor {
  open var instanceCount: Int = 0
  open var instanceDescriptorBuffer: MTL4BufferRange = MTL4BufferRange()
  open var instanceDescriptorStride: Int = 0
  open var instanceDescriptorType: MTLAccelerationStructureInstanceDescriptorType = .default
  open var instanceTransformationMatrixLayout: MTLMatrixLayout = .columnMajor
  open var motionTransformBuffer: MTL4BufferRange = MTL4BufferRange()
  open var motionTransformCount: Int = 0
  open var motionTransformStride: Int = 0
  open var motionTransformType: MTLTransformType = .packedFloat4x3
  override func fill(_ o: MTLAccelerationStructureDescriptor) { super.fill(o); guard let c = o as? MTL4InstanceAccelerationStructureDescriptor else { return }; c.instanceCount = instanceCount; c.instanceDescriptorBuffer = instanceDescriptorBuffer; c.instanceDescriptorStride = instanceDescriptorStride; c.instanceDescriptorType = instanceDescriptorType; c.instanceTransformationMatrixLayout = instanceTransformationMatrixLayout; c.motionTransformBuffer = motionTransformBuffer; c.motionTransformCount = motionTransformCount; c.motionTransformStride = motionTransformStride; c.motionTransformType = motionTransformType }
}
open class MTL4MeshRenderPipelineDescriptor: MTL4PipelineDescriptor {
  open var alphaToCoverageState: MTL4AlphaToCoverageState = .disabled
  open var alphaToOneState: MTL4AlphaToOneState = .disabled
  open var colorAttachmentMappingState: MTL4LogicalToPhysicalColorAttachmentMappingState = .identity
  public let colorAttachments = MTL4RenderPipelineColorAttachmentDescriptorArray()
  open var fragmentFunctionDescriptor: MTL4FunctionDescriptor?
  open var fragmentStaticLinkingDescriptor: MTL4StaticLinkingDescriptor! = MTL4StaticLinkingDescriptor()
  open var isRasterizationEnabled: Bool = true
  open var maxTotalThreadgroupsPerMeshGrid: Int = 0
  open var maxTotalThreadsPerMeshThreadgroup: Int = 0
  open var maxTotalThreadsPerObjectThreadgroup: Int = 0
  open var maxVertexAmplificationCount: Int = 1
  open var meshFunctionDescriptor: MTL4FunctionDescriptor?
  open var meshStaticLinkingDescriptor: MTL4StaticLinkingDescriptor! = MTL4StaticLinkingDescriptor()
  open var meshThreadgroupSizeIsMultipleOfThreadExecutionWidth: Bool = false
  open var objectFunctionDescriptor: MTL4FunctionDescriptor?
  open var objectStaticLinkingDescriptor: MTL4StaticLinkingDescriptor! = MTL4StaticLinkingDescriptor()
  open var objectThreadgroupSizeIsMultipleOfThreadExecutionWidth: Bool = false
  open var payloadMemoryLength: Int = 0
  open var rasterSampleCount: Int = 1
  open var requiredThreadsPerMeshThreadgroup: MTLSize = MTLSize(width: 0, height: 0, depth: 0)
  open var requiredThreadsPerObjectThreadgroup: MTLSize = MTLSize(width: 0, height: 0, depth: 0)
  open var supportFragmentBinaryLinking: Bool = false
  open var supportIndirectCommandBuffers: MTL4IndirectCommandBufferSupportState = .disabled
  open var supportMeshBinaryLinking: Bool = false
  open var supportObjectBinaryLinking: Bool = false
  override func fill(_ o: MTL4PipelineDescriptor) { super.fill(o); guard let c = o as? MTL4MeshRenderPipelineDescriptor else { return }; c.alphaToCoverageState = alphaToCoverageState; c.alphaToOneState = alphaToOneState; c.colorAttachmentMappingState = colorAttachmentMappingState; c.fragmentFunctionDescriptor = fragmentFunctionDescriptor; c.fragmentStaticLinkingDescriptor = fragmentStaticLinkingDescriptor; c.isRasterizationEnabled = isRasterizationEnabled; c.maxTotalThreadgroupsPerMeshGrid = maxTotalThreadgroupsPerMeshGrid; c.maxTotalThreadsPerMeshThreadgroup = maxTotalThreadsPerMeshThreadgroup; c.maxTotalThreadsPerObjectThreadgroup = maxTotalThreadsPerObjectThreadgroup; c.maxVertexAmplificationCount = maxVertexAmplificationCount; c.meshFunctionDescriptor = meshFunctionDescriptor; c.meshStaticLinkingDescriptor = meshStaticLinkingDescriptor; c.meshThreadgroupSizeIsMultipleOfThreadExecutionWidth = meshThreadgroupSizeIsMultipleOfThreadExecutionWidth; c.objectFunctionDescriptor = objectFunctionDescriptor; c.objectStaticLinkingDescriptor = objectStaticLinkingDescriptor; c.objectThreadgroupSizeIsMultipleOfThreadExecutionWidth = objectThreadgroupSizeIsMultipleOfThreadExecutionWidth; c.payloadMemoryLength = payloadMemoryLength; c.rasterSampleCount = rasterSampleCount; c.requiredThreadsPerMeshThreadgroup = requiredThreadsPerMeshThreadgroup; c.requiredThreadsPerObjectThreadgroup = requiredThreadsPerObjectThreadgroup; c.supportFragmentBinaryLinking = supportFragmentBinaryLinking; c.supportIndirectCommandBuffers = supportIndirectCommandBuffers; c.supportMeshBinaryLinking = supportMeshBinaryLinking; c.supportObjectBinaryLinking = supportObjectBinaryLinking; c.colorAttachments.all = colorAttachments.all.mapValues { $0.copy() as! MTL4RenderPipelineColorAttachmentDescriptor } }
  open func reset() { MTL4MeshRenderPipelineDescriptor().fill(self) }
}
open class MTL4PrimitiveAccelerationStructureDescriptor: MTL4AccelerationStructureDescriptor {
  open var geometryDescriptors: [MTL4AccelerationStructureGeometryDescriptor]?
  open var motionEndBorderMode: MTLMotionBorderMode = .clamp
  open var motionEndTime: Float = 1
  open var motionKeyframeCount: Int = 1
  open var motionStartBorderMode: MTLMotionBorderMode = .clamp
  open var motionStartTime: Float = 0
  override func fill(_ o: MTLAccelerationStructureDescriptor) { super.fill(o); guard let c = o as? MTL4PrimitiveAccelerationStructureDescriptor else { return }; c.geometryDescriptors = geometryDescriptors; c.motionEndBorderMode = motionEndBorderMode; c.motionEndTime = motionEndTime; c.motionKeyframeCount = motionKeyframeCount; c.motionStartBorderMode = motionStartBorderMode; c.motionStartTime = motionStartTime }
}
