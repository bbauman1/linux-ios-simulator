import Foundation
import Metal

public protocol MPSHeapProvider: NSObjectProtocol {
  func newHeap(with descriptor: MTLHeapDescriptor) -> (any MTLHeap)?
  func retireHeap(_ heap: any MTLHeap, cacheDelay seconds: Double)
}
extension MPSHeapProvider { public func retireHeap(_ heap: any MTLHeap, cacheDelay seconds: Double) {} }
/// Work that only runs if a number in a buffer isn't 0
open class MPSPredicate: NSObject {
  public let predicateBuffer: any MTLBuffer, predicateOffset: Int
  public init(buffer: any MTLBuffer, offset: Int) { predicateBuffer = buffer; predicateOffset = offset }
  public convenience init(device: any MTLDevice) { self.init(buffer: device.makeBuffer(length: 4, options: [])!, offset: 0) }
}
/// A command buffer that can be sent off in parts, while the app goes on writing to it
open class MPSCommandBuffer: NSObject, MTLCommandBuffer, _SimWrapper {
  open private(set) var commandBuffer: any MTLCommandBuffer
  open var predicate: MPSPredicate?, heapProvider: (any MPSHeapProvider)?
  public init(commandBuffer: any MTLCommandBuffer) { self.commandBuffer = commandBuffer }
  public convenience init(from queue: any MTLCommandQueue) { self.init(commandBuffer: queue.makeCommandBuffer()!) }
  public convenience init(fromCommandQueue queue: any MTLCommandQueue) { self.init(from: queue) }
  open var rootCommandBuffer: any MTLCommandBuffer { (commandBuffer as? MPSCommandBuffer)?.rootCommandBuffer ?? commandBuffer }
  public var _simInside: any MTLCommandBuffer { commandBuffer }
  open func commitAndContinue() {
    if let b = commandBuffer as? MPSCommandBuffer { b.commitAndContinue(); return }
    let next = commandBuffer.commandQueue.makeCommandBuffer()!; next.label = commandBuffer.label; commandBuffer.commit(); commandBuffer = next
  }
  open func prefetchHeap(forWorkloadSize size: Int) {}

  open var label: String? { get { commandBuffer.label } set { commandBuffer.label = newValue } }
  open var device: any MTLDevice { commandBuffer.device }
  open var commandQueue: any MTLCommandQueue { commandBuffer.commandQueue }
  open var status: MTLCommandBufferStatus { commandBuffer.status }
  open var error: (any Error)? { commandBuffer.error }
  open var errorOptions: MTLCommandBufferErrorOption { commandBuffer.errorOptions }
  open var retainedReferences: Bool { commandBuffer.retainedReferences }
  open var kernelStartTime: Double { commandBuffer.kernelStartTime }
  open var kernelEndTime: Double { commandBuffer.kernelEndTime }
  open var gpuStartTime: Double { commandBuffer.gpuStartTime }
  open var gpuEndTime: Double { commandBuffer.gpuEndTime }
  open func enqueue() { commandBuffer.enqueue() }
  open func commit() { commandBuffer.commit() }
  open func waitUntilScheduled() { commandBuffer.waitUntilScheduled() }
  open func waitUntilCompleted() { commandBuffer.waitUntilCompleted() }
  open func addScheduledHandler(_ block: @escaping MTLCommandBufferHandler) { commandBuffer.addScheduledHandler(block) }
  open func addCompletedHandler(_ block: @escaping MTLCommandBufferHandler) { commandBuffer.addCompletedHandler(block) }
  open func present(_ d: any MTLDrawable) { commandBuffer.present(d) }
  open func present(_ d: any MTLDrawable, atTime t: Double) { commandBuffer.present(d, atTime: t) }
  open func present(_ d: any MTLDrawable, afterMinimumDuration t: Double) { commandBuffer.present(d, afterMinimumDuration: t) }
  open func makeRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLRenderCommandEncoder)? { commandBuffer.makeRenderCommandEncoder(descriptor: descriptor) }
  open func makeParallelRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLParallelRenderCommandEncoder)? { commandBuffer.makeParallelRenderCommandEncoder(descriptor: descriptor) }
  open func makeComputeCommandEncoder() -> (any MTLComputeCommandEncoder)? { commandBuffer.makeComputeCommandEncoder() }
  open func makeComputeCommandEncoder(dispatchType: MTLDispatchType) -> (any MTLComputeCommandEncoder)? { commandBuffer.makeComputeCommandEncoder(dispatchType: dispatchType) }
  open func makeComputeCommandEncoder(descriptor: MTLComputePassDescriptor) -> (any MTLComputeCommandEncoder)? { commandBuffer.makeComputeCommandEncoder(descriptor: descriptor) }
  open func makeBlitCommandEncoder() -> (any MTLBlitCommandEncoder)? { commandBuffer.makeBlitCommandEncoder() }
  open func makeBlitCommandEncoder(descriptor: MTLBlitPassDescriptor) -> (any MTLBlitCommandEncoder)? { commandBuffer.makeBlitCommandEncoder(descriptor: descriptor) }
  open func encodeWaitForEvent(_ e: any MTLEvent, value: UInt64) { commandBuffer.encodeWaitForEvent(e, value: value) }
  open func encodeSignalEvent(_ e: any MTLEvent, value: UInt64) { commandBuffer.encodeSignalEvent(e, value: value) }
  open func useResidencySet(_ s: any MTLResidencySet) { commandBuffer.useResidencySet(s) }
  open func useResidencySets(_ s: [any MTLResidencySet]) { commandBuffer.useResidencySets(s) }
  open func pushDebugGroup(_ s: String) { commandBuffer.pushDebugGroup(s) }
  open func popDebugGroup() { commandBuffer.popDebugGroup() }
}
