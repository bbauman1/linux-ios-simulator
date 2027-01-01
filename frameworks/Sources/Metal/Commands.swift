import Dispatch
import Foundation
@_implementationOnly import CMetal

// Queues, command buffers and encoders. An encoder notes what the app asks for, and its command buffer does it when the app commits.

final class Queue: NSObject, MTLCommandQueue, @unchecked Sendable {
  var label: String?
  private let lock = NSLock()
  private var order: [CommandBuffer] = [], running = false
  var device: any MTLDevice { Device.shared }
  func makeCommandBuffer() -> (any MTLCommandBuffer)? { CommandBuffer(self) }
  func makeCommandBuffer(descriptor d: MTLCommandBufferDescriptor) -> (any MTLCommandBuffer)? { let b = CommandBuffer(self); b.errorOptions = d.errorOptions; b.retainedReferences = d.retainedReferences; return b }
  func makeCommandBufferWithUnretainedReferences() -> (any MTLCommandBuffer)? { let b = CommandBuffer(self); b.retainedReferences = false; return b }
  func insertDebugCaptureBoundary() {}
  func addResidencySet(_ set: any MTLResidencySet) {}
  func addResidencySets(_ sets: [any MTLResidencySet]) {}
  func removeResidencySet(_ set: any MTLResidencySet) {}
  func removeResidencySets(_ sets: [any MTLResidencySet]) {}

  func add(_ b: CommandBuffer) { lock.withLock { order.append(b) } }
  /// Runs what is committed. Buffers behind one that isn't committed yet, or that waits for an event, wait too.
  /// A thread that commits stops after its own buffer: others may go on committing for as long as the app runs.
  func run(until mine: CommandBuffer? = nil) {
    while true {
      let next = lock.withLock { () -> CommandBuffer? in
        guard !running, let b = order.first, b.status.rawValue >= MTLCommandBufferStatus.committed.rawValue else { return nil }
        running = true
        return b
      }
      guard let next else { return }
      let done = autoreleasepool { next.run() }
      lock.withLock { running = false; if done { order.removeFirst() } }
      if !done, !next.ready() { return }  // its event calls run() again
      if let mine, next === mine {
        if lock.withLock({ order.first.map { $0.status.rawValue >= MTLCommandBufferStatus.committed.rawValue } ?? false }) { DispatchQueue.global(qos: .userInteractive).async { self.run() } }
        return
      }
    }
  }
}
#if canImport(ObjectiveC)
#else
@inline(__always) func autoreleasepool<T>(_ body: () -> T) -> T { body() }
#endif

final class CommandBuffer: NSObject, MTLCommandBuffer, @unchecked Sendable {
  enum Step { case work(() -> Void), wait(Event, UInt64) }
  var label: String?
  var queue: Queue
  var errorOptions: MTLCommandBufferErrorOption = [], retainedReferences = true
  private let lock = NSLock(), group = DispatchGroup()
  private var state = MTLCommandBufferStatus.notEnqueued, steps: [Step] = [], next = 0
  private var onScheduled: [MTLCommandBufferHandler] = [], onCompleted: [MTLCommandBufferHandler] = []
  private var waiting: Event?, signalled = false
  private(set) var gpuStartTime = 0.0, gpuEndTime = 0.0
  init(_ q: Queue) { queue = q }

  var device: any MTLDevice { Device.shared }
  var commandQueue: any MTLCommandQueue { queue }
  var status: MTLCommandBufferStatus { lock.withLock { state } }
  var error: (any Error)? { nil }
  var kernelStartTime: Double { gpuStartTime }
  var kernelEndTime: Double { gpuEndTime }
  func add(_ work: @escaping () -> Void) { steps.append(.work(work)) }

  func enqueue() {
    guard lock.withLock({ if state == .notEnqueued { state = .enqueued; return true }; return false }) else { return }
    queue.add(self)
  }
  func commit() {
    enqueue()
    let first = lock.withLock { () -> [MTLCommandBufferHandler]? in
      guard state == .enqueued else { return nil }
      state = .committed
      defer { onScheduled = [] }
      return onScheduled
    }
    guard let first else { return }
    group.enter()  // until the work is done, which may be on another thread
    for h in first { h(self) }
    queue.run(until: self)
  }
  func ready() -> Bool { lock.withLock { signalled } }
  /// False if an event is still to come.
  func run() -> Bool {
    if next == 0 { gpuStartTime = now(); lock.withLock { state = .scheduled } }
    while next < steps.count {
      switch steps[next] {
      case .work(let work): work(); steps[next] = .work({})
      case .wait(let event, let value):
        lock.withLock { signalled = false }
        let there = event.reached(value) { [self] _ in lock.withLock { signalled = true }; DispatchQueue.global(qos: .userInteractive).async { self.queue.run() } }
        if !there { return false }
      }
      next += 1
    }
    gpuEndTime = now()
    steps = []
    let then = lock.withLock { state = .completed; defer { onCompleted = [] }; return onCompleted }
    if !then.isEmpty {
      // Metal calls handlers on a thread of its own, and waitUntilCompleted() returns after them.
      DispatchQueue.global(qos: .userInteractive).async(group: group) { for h in then { h(self) } }
    }
    group.leave()
    return true
  }
  func waitUntilScheduled() {}
  func waitUntilCompleted() { group.wait() }
  func addScheduledHandler(_ block: @escaping MTLCommandBufferHandler) { if !lock.withLock({ if state.rawValue < MTLCommandBufferStatus.committed.rawValue { onScheduled.append(block); return true }; return false }) { block(self) } }
  func addCompletedHandler(_ block: @escaping MTLCommandBufferHandler) { if !lock.withLock({ if state != .completed { onCompleted.append(block); return true }; return false }) { block(self) } }

  func present(_ drawable: any MTLDrawable) { add { drawable.present() } }
  func present(_ drawable: any MTLDrawable, atTime t: Double) { add { drawable.present(at: t) } }
  func present(_ drawable: any MTLDrawable, afterMinimumDuration t: Double) { add { drawable.present(afterMinimumDuration: t) } }
  func makeRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLRenderCommandEncoder)? { RenderEncoder(self, Pass(descriptor, self)) }
  func makeParallelRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLParallelRenderCommandEncoder)? { ParallelEncoder(self, Pass(descriptor, self)) }
  func makeComputeCommandEncoder() -> (any MTLComputeCommandEncoder)? { ComputeEncoder(self, .serial) }
  func makeComputeCommandEncoder(dispatchType: MTLDispatchType) -> (any MTLComputeCommandEncoder)? { ComputeEncoder(self, dispatchType) }
  func makeComputeCommandEncoder(descriptor: MTLComputePassDescriptor) -> (any MTLComputeCommandEncoder)? { ComputeEncoder(self, descriptor.dispatchType) }
  func makeBlitCommandEncoder() -> (any MTLBlitCommandEncoder)? { BlitEncoder(self) }
  func makeBlitCommandEncoder(descriptor: MTLBlitPassDescriptor) -> (any MTLBlitCommandEncoder)? { BlitEncoder(self) }
  func encodeWaitForEvent(_ event: any MTLEvent, value: UInt64) { if let e = event as? Event { steps.append(.wait(e, value)) } }
  func encodeSignalEvent(_ event: any MTLEvent, value: UInt64) { if let e = event as? Event { add { e.signaledValue = value } } }
  func useResidencySet(_ set: any MTLResidencySet) {}
  func useResidencySets(_ sets: [any MTLResidencySet]) {}
  func pushDebugGroup(_ string: String) {}
  func popDebugGroup() {}
}
private func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }

/// What a stage's arguments are set to. A draw keeps it, and the next change is made to a copy.
final class Arguments {
  let shared: UnsafeMutablePointer<TMArguments>
  var kept = false, held: [AnyObject]
  // Where buffers begin, for changes of only the offset
  private var starts: [UnsafeMutableRawPointer?]
  init() { shared = .allocate(capacity: 1); memset(shared, 0, MemoryLayout<TMArguments>.size); starts = Array(repeating: nil, count: Int(TMBuffers)); held = [] }
  init(copying a: Arguments) { shared = .allocate(capacity: 1); shared.initialize(to: a.shared.pointee); starts = a.starts; held = [] }
  deinit { shared.deallocate() }
  static func fits(_ i: Int, _ n: Int) -> Bool { i >= 0 && i < Int(n) }
  func buffer(_ p: UnsafeMutableRawPointer?, _ offset: Int, _ i: Int) { starts[i] = p; cm_buffer(shared, UInt32(i), p.map { $0 + offset }) }
  func offset(_ offset: Int, _ i: Int) { cm_buffer(shared, UInt32(i), starts[i].map { $0 + offset }) }
}
/// Setting arguments, for one stage. What is set stays alive until the command buffer is done.
struct Stage {
  private(set) var arguments = Arguments()
  private(set) var strides: [Int: Int] = [:]
  mutating func change() -> Arguments {
    if arguments.kept { arguments = Arguments(copying: arguments) }
    return arguments
  }
  mutating func set(_ b: (any MTLBuffer)?, _ offset: Int, _ i: Int, _ keep: Keeper) {
    guard Arguments.fits(i, TMBuffers) else { return }
    if let b { keep.add(b) }
    change().buffer(b?.contents(), offset, i)
  }
  mutating func set(offset: Int, _ i: Int) { if Arguments.fits(i, TMBuffers) { change().offset(offset, i) } }
  // Copies, as the caller may change the bytes at once
  mutating func set(_ bytes: UnsafeRawPointer, _ length: Int, _ i: Int, _ keep: Keeper) {
    guard Arguments.fits(i, TMBuffers) else { return }
    change().buffer(keep.copy(bytes, length), 0, i)
  }
  mutating func set(_ t: (any MTLTexture)?, _ i: Int, _ keep: Keeper) {
    guard Arguments.fits(i, TMTextures) else { return }
    if let t { keep.add(t) }
    cm_texture(change().shared, UInt32(i), (t as? Texture)?.shared)
  }
  mutating func set(_ s: (any MTLSamplerState)?, _ i: Int, _ keep: Keeper) {
    guard Arguments.fits(i, TMSamplers) else { return }
    if let s { keep.add(s) }
    cm_sampler(change().shared, UInt32(i), (s as? Sampler)?.shared)
  }
  mutating func stride(_ n: Int, _ i: Int) { strides[i] = n }
  func keep() -> Arguments { arguments.kept = true; return arguments }
}
/// Holds what a command buffer uses, and small copies of bytes
final class Keeper {
  private var all: [AnyObject] = [], pages: [UnsafeMutableRawPointer] = [], room = 0, at = 0
  func add(_ o: AnyObject) { if all.last !== o { all.append(o) } }
  func copy(_ p: UnsafeRawPointer, _ n: Int) -> UnsafeMutableRawPointer {
    let need = (n + 64 + 63) & ~63
    if at + need > room {
      room = max(need, 65536); at = 0
      var page: UnsafeMutableRawPointer?
      precondition(posix_memalign(&page, 4096, room) == 0, "out of memory")
      pages.append(page!)
    }
    let to = pages.last! + at
    to.copyMemory(from: p, byteCount: n)
    memset(to + n, 0, 16)  // shaders read whole vectors
    at += need
    return to
  }
  deinit { pages.forEach { free($0) } }
}

/// A render pass: its attachments, and the engine's state while it runs
final class Pass {
  let d: MTLRenderPassDescriptor, keep = Keeper()
  let draw = UnsafeMutablePointer<TMDraw>.allocate(capacity: 1)
  var work: [(Pass) -> Void] = []
  var pipeline: RenderPipeline?  // what `draw` is set to while it runs
  private var stores: [Int: MTLStoreAction] = [:], depthStore: MTLStoreAction?, stencilStore: MTLStoreAction?
  let width: Int, height: Int
  init(_ descriptor: MTLRenderPassDescriptor, _ b: CommandBuffer) {
    d = descriptor.copy() as! MTLRenderPassDescriptor
    memset(draw, 0, MemoryLayout<TMDraw>.size)
    var w = d.renderTargetWidth > 0 ? d.renderTargetWidth : Int.max, h = d.renderTargetHeight > 0 ? d.renderTargetHeight : Int.max, samples = max(1, d.defaultRasterSampleCount), layers = d.renderTargetArrayLength
    let color = d.colorAttachments.all.values.filter { $0.texture != nil } as [MTLRenderPassAttachmentDescriptor]
    for a in color + [d.depthAttachment, d.stencilAttachment].compactMap({ $0 }) {
      guard let t = a.texture as? Texture else { continue }
      let s = t.size(a.level)
      w = min(w, s.width); h = min(h, s.height); samples = t.sampleCount
      layers = min(layers, t.textureType == .type3D ? s.depth : Int(t.shared.pointee.slices) / t.sampleCount)
    }
    width = w == .max ? 0 : w; height = h == .max ? 0 : h
    draw.pointee.samples = UInt32(samples); draw.pointee.width = UInt32(width); draw.pointee.height = UInt32(height); draw.pointee.layers = UInt32(max(0, layers))
  }
  deinit { draw.deallocate() }
  func store(_ a: MTLStoreAction, _ i: Int) { stores[i] = a }
  func storeDepth(_ a: MTLStoreAction) { depthStore = a }
  func storeStencil(_ a: MTLStoreAction) { stencilStore = a }

  func run() {
    for (i, a) in d.colorAttachments.all where i < Int(TMTargets) {
      guard let t = a.texture as? Texture else { continue }
      cm_target(draw, UInt32(i), t.shared, UInt32(a.level), UInt32(t.textureType == .type3D ? a.depthPlane : a.slice))
    }
    tm_rows_begin(draw)
    for (i, a) in d.colorAttachments.all where i < Int(TMTargets) && a.texture is Texture {
      if a.loadAction == .clear { let c = a.clearColor; withUnsafeBytes(of: (c.red, c.green, c.blue, c.alpha)) { cm_clear(draw, UInt32(i), $0.bindMemory(to: Double.self).baseAddress!) } }
    }
    if let a = d.depthAttachment, let t = a.texture as? Texture, t.pixelFormat != .stencil8 {
      cm_depth(draw, t.shared, UInt32(a.level), UInt32(a.slice), UInt8(t.pixel))
      if a.loadAction == .clear { cm_clear_depth(draw, a.clearDepth) }
    }
    if let a = d.stencilAttachment, let t = a.texture as? Texture, t.pixel == 1 || t.pixel == 8 {
      cm_stencil(draw, t.shared, UInt32(a.level), UInt32(a.slice), UInt8(t.pixel))
      if a.loadAction == .clear { cm_clear_stencil(draw, UInt8(truncatingIfNeeded: a.clearStencil)) }
    }
    for w in work { w(self) }
    var stays: UInt32 = 0
    for (i, a) in d.colorAttachments.all {
      let action = stores[i] ?? a.storeAction
      if i < Int(TMTargets), draw.pointee.samples == 1 || (action != .dontCare && action != .multisampleResolve) { stays |= 1 << UInt32(i) }
      guard action == .multisampleResolve || action == .storeAndMultisampleResolve, let t = a.texture as? Texture, let to = a.resolveTexture as? Texture else { continue }
      let slice = UInt32(to.textureType == .type3D ? a.resolveDepthPlane : a.resolveSlice)
      if draw.pointee.rows != nil, i < Int(TMTargets) { cm_average_target(draw, UInt32(i), to.shared, UInt32(a.resolveLevel), slice); continue }
      for l in 0..<max(1, Int(draw.pointee.layers)) { cm_average(t.shared, UInt32(a.level), UInt32(a.slice + l), UInt32(t.sampleCount), to.shared, UInt32(a.resolveLevel), slice + UInt32(l)) }
    }
    // Depth and stencil of several samples are mostly given up here, and then the rows that nothing was drawn in need no clearing.
    let gone = draw.pointee.samples > 1 && (depthStore ?? d.depthAttachment?.storeAction ?? .dontCare) == .dontCare && (stencilStore ?? d.stencilAttachment?.storeAction ?? .dontCare) == .dontCare
    tm_rows_end(draw, stays, gone ? 0 : 1)
    if let a = d.depthAttachment, let t = a.texture as? Texture, let to = a.resolveTexture as? Texture, [.multisampleResolve, .storeAndMultisampleResolve].contains(depthStore ?? a.storeAction), t.pixel == to.pixel {
      // The first sample's depth, as Metal does unless told otherwise
      let n = MTLSize(width: width, height: height, depth: 1)
      to.move(t.at(MTLOrigin(), level: a.level, slice: a.slice * t.sampleCount), stride: cm_stride(t.shared, UInt32(a.level)), image: 0, MTLOrigin(), n, level: a.resolveLevel, slice: a.resolveSlice, in: true)
    }
    work = []
  }
}

class Encoder: NSObject {
  var label: String?
  let buffer: CommandBuffer
  private(set) var ended = false
  init(_ b: CommandBuffer) { buffer = b }
  var device: any MTLDevice { Device.shared }
  func endEncoding() { ended = true }
  func insertDebugSignpost(_ string: String) {}
  func pushDebugGroup(_ string: String) {}
  func popDebugGroup() {}
}
final class ParallelEncoder: Encoder, MTLParallelRenderCommandEncoder {
  let pass: Pass
  private let lock = NSLock()
  private var parts: [RenderEncoder] = []
  init(_ b: CommandBuffer, _ p: Pass) { pass = p; super.init(b) }
  func makeRenderCommandEncoder() -> (any MTLRenderCommandEncoder)? { let e = RenderEncoder(buffer, pass, part: true); lock.withLock { parts.append(e) }; return e }
  func setColorStoreAction(_ a: MTLStoreAction, index: Int) { pass.store(a, index) }
  func setDepthStoreAction(_ a: MTLStoreAction) { pass.storeDepth(a) }
  func setStencilStoreAction(_ a: MTLStoreAction) { pass.storeStencil(a) }
  override func endEncoding() {
    guard !ended else { return }
    super.endEncoding()
    let pass = pass, parts = parts
    for p in parts { pass.work += p.work }
    buffer.add { withExtendedLifetime(parts) { pass.run() } }
  }
}

/// What a draw needs besides its arguments
struct DrawState {
  var pipeline: RenderPipeline?, depth: DepthState?
  var view = MTLViewport(), scissor = MTLScissorRect(), blend: (Float, Float, Float, Float) = (0, 0, 0, 0)
  var cull = MTLCullMode.none, winding = MTLWinding.clockwise, fill = MTLTriangleFillMode.fill, clip = MTLDepthClipMode.clip
  var bias: Float = 0, slope: Float = 0, clamp: Float = 0, front: UInt32 = 0, back: UInt32 = 0
  var visible: UnsafeMutableRawPointer?

  func apply(_ p: Pass, _ strides: [Int: Int]) -> Bool {
    guard let pipeline else { return false }
    let d = p.draw
    if p.pipeline !== pipeline || !strides.isEmpty { cm_pipeline(d, pipeline.shared); p.pipeline = strides.isEmpty ? pipeline : nil }
    for (i, n) in strides { cm_attribute_stride(d, UInt32(i), UInt32(n)) }
    withUnsafeBytes(of: (view.originX, view.originY, view.width, view.height, view.znear, view.zfar)) { v in
      withUnsafeBytes(of: (UInt32(scissor.x), UInt32(scissor.y), UInt32(scissor.width), UInt32(scissor.height))) { s in
        withUnsafeBytes(of: blend) { b in cm_view(d, v.bindMemory(to: Double.self).baseAddress!, s.bindMemory(to: UInt32.self).baseAddress!, b.bindMemory(to: Float.self).baseAddress!) }
      }
    }
    d.pointee.depthCompare = depth?.compare ?? 7; d.pointee.depthWrites = depth?.writes == true ? 1 : 0; d.pointee.tests = depth == nil ? 0 : 1
    if let depth { d.pointee.front = depth.front; d.pointee.back = depth.back }
    d.pointee.reference = front; d.pointee.backReference = back
    d.pointee.cull = UInt8(cull.rawValue); d.pointee.winding = UInt8(winding.rawValue); d.pointee.lines = UInt8(fill.rawValue); d.pointee.clamps = UInt8(clip.rawValue)
    d.pointee.bias = bias; d.pointee.slopeScale = slope; d.pointee.biasClamp = clamp
    d.pointee.visible = visible?.assumingMemoryBound(to: UInt64.self)
    return true
  }
}
/// A draw's numbers, which may come from a buffer when it runs
struct Draw {
  var type: MTLPrimitiveType, start = 0, count = 0, instances = 1, baseVertex = 0, baseInstance = 0
  var indices: UnsafeRawPointer?, small = false, available = 0
  var indirect: UnsafeRawPointer?

  func run(_ p: Pass, _ state: DrawState, _ strides: [Int: Int], _ v: Arguments, _ f: Arguments) {
    guard state.apply(p, strides), let pipeline = state.pipeline else { return }
    var a = self
    if let at = indirect {
      if indices != nil {
        let n = at.loadUnaligned(as: MTLDrawIndexedPrimitivesIndirectArguments.self)
        (a.count, a.instances, a.start, a.baseVertex, a.baseInstance) = (Int(n.indexCount), Int(n.instanceCount), Int(n.indexStart), Int(n.baseVertex), Int(n.baseInstance))
        a.indices = indices! + a.start * (small ? 2 : 4); a.available -= a.start
      } else {
        let n = at.loadUnaligned(as: MTLDrawPrimitivesIndirectArguments.self)
        (a.count, a.instances, a.start, a.baseInstance) = (Int(n.vertexCount), Int(n.instanceCount), Int(n.vertexStart), Int(n.baseInstance))
      }
    }
    guard a.count > 0, a.instances > 0 else { return }
    cm_constants(v.shared, pipeline.vertex.constants); cm_constants(f.shared, pipeline.fragment?.constants)
    let d = p.draw
    d.pointee.vertexArguments = UnsafePointer(v.shared); d.pointee.fragmentArguments = UnsafePointer(f.shared)
    d.pointee.primitive = UInt8(type.rawValue); d.pointee.instanceStart = UInt32(a.baseInstance)
    if let from = a.indices {
      guard a.count <= a.available else { return NSLog("tapsim: a draw asks for %ld indices, but its buffer ends after %ld", a.count, max(0, a.available)) }
      d.pointee.vertexStart = UInt32(bitPattern: Int32(a.baseVertex))
      if !small && a.baseVertex == 0 { return tm_draw(d, from.assumingMemoryBound(to: UInt32.self), 0, UInt32(a.count), UInt32(a.instances)) }
      guard let wide = cm_indices(from, a.count, small ? 1 : 0, Int32(a.baseVertex)) else { return }
      tm_draw(d, wide, 0, UInt32(a.count), UInt32(a.instances)); free(wide)
    } else {
      d.pointee.vertexStart = UInt32(a.start)
      tm_draw(d, nil, UInt32(a.start), UInt32(a.count), UInt32(a.instances))
    }
  }
}

final class RenderEncoder: Encoder, MTLRenderCommandEncoder {
  let pass: Pass, part: Bool, keep: Keeper
  var work: [(Pass) -> Void] = []
  private var state = DrawState()
  var first = Stage(), second = Stage()
  init(_ b: CommandBuffer, _ p: Pass, part: Bool = false) {
    pass = p; self.part = part; keep = part ? Keeper() : p.keep
    super.init(b)
    state.view = MTLViewport(originX: 0, originY: 0, width: Double(p.width), height: Double(p.height), znear: 0, zfar: 1)
    state.scissor = MTLScissorRect(x: 0, y: 0, width: p.width, height: p.height)
  }
  override func endEncoding() {
    guard !ended else { return }
    super.endEncoding()
    if part { return }
    let pass = pass
    pass.work = work; work = []
    buffer.add { pass.run() }
  }
  func setRenderPipelineState(_ p: any MTLRenderPipelineState) { state.pipeline = p as? RenderPipeline }
  func setDepthStencilState(_ s: (any MTLDepthStencilState)?) { state.depth = s as? DepthState }
  func setStencilReferenceValue(_ v: UInt32) { state.front = v; state.back = v }
  func setStencilReferenceValues(front: UInt32, back: UInt32) { state.front = front; state.back = back }
  func setViewport(_ v: MTLViewport) { state.view = v }
  func setViewports(_ v: [MTLViewport]) { if let v = v.first { state.view = v } }
  func setScissorRect(_ r: MTLScissorRect) { state.scissor = MTLScissorRect(x: max(0, r.x), y: max(0, r.y), width: max(0, r.width), height: max(0, r.height)) }
  func setScissorRects(_ r: [MTLScissorRect]) { if let r = r.first { setScissorRect(r) } }
  func setCullMode(_ m: MTLCullMode) { state.cull = m }
  func setFrontFacing(_ w: MTLWinding) { state.winding = w }
  func setTriangleFillMode(_ m: MTLTriangleFillMode) { state.fill = m }
  func setDepthClipMode(_ m: MTLDepthClipMode) { state.clip = m }
  func setDepthBias(_ b: Float, slopeScale: Float, clamp: Float) { state.bias = b; state.slope = slopeScale; state.clamp = clamp }
  func setBlendColor(red: Float, green: Float, blue: Float, alpha: Float) { state.blend = (red, green, blue, alpha) }
  func setVisibilityResultMode(_ m: MTLVisibilityResultMode, offset: Int) {
    guard m != .disabled, let b = pass.d.visibilityResultBuffer, offset >= 0, offset + 8 <= b.length else { state.visible = nil; return }
    let at = b.contents() + offset
    state.visible = at
    work.append { _ in at.storeBytes(of: 0, as: UInt64.self) }
  }
  func setColorStoreAction(_ a: MTLStoreAction, index: Int) { pass.store(a, index) }
  func setDepthStoreAction(_ a: MTLStoreAction) { pass.storeDepth(a) }
  func setStencilStoreAction(_ a: MTLStoreAction) { pass.storeStencil(a) }
  func setVertexBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int) { first.set(b, offset, index, keep) }
  func setVertexBuffers(_ b: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) { for (k, i) in range.enumerated() { first.set(b[k], offsets[k], i, keep) } }
  func setVertexBufferOffset(_ offset: Int, index: Int) { first.set(offset: offset, index) }
  func setVertexBytes(_ p: UnsafeRawPointer, length: Int, index: Int) { first.set(p, length, index, keep) }
  func setVertexTexture(_ t: (any MTLTexture)?, index: Int) { first.set(t, index, keep) }
  func setVertexTextures(_ t: [(any MTLTexture)?], range: Range<Int>) { for (k, i) in range.enumerated() { first.set(t[k], i, keep) } }
  func setVertexSamplerState(_ s: (any MTLSamplerState)?, index: Int) { first.set(s, index, keep) }
  func setVertexSamplerState(_ s: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int) { first.set((s as? Sampler)?.clamped(lodMinClamp, lodMaxClamp), index, keep) }
  func setVertexSamplerStates(_ s: [(any MTLSamplerState)?], range: Range<Int>) { for (k, i) in range.enumerated() { first.set(s[k], i, keep) } }
  func setVertexSamplerStates(_ s: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>) { for (k, i) in range.enumerated() { setVertexSamplerState(s[k], lodMinClamp: lodMinClamps[k], lodMaxClamp: lodMaxClamps[k], index: i) } }
  func setVertexBuffer(_ b: (any MTLBuffer)?, offset: Int, attributeStride: Int, index: Int) { first.set(b, offset, index, keep); first.stride(attributeStride, index) }
  func setVertexBufferOffset(offset: Int, attributeStride: Int, index: Int) { first.set(offset: offset, index); first.stride(attributeStride, index) }
  func setVertexBytes(_ p: UnsafeRawPointer, length: Int, attributeStride: Int, index: Int) { first.set(p, length, index, keep); first.stride(attributeStride, index) }
  func setFragmentBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int) { second.set(b, offset, index, keep) }
  func setFragmentBuffers(_ b: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) { for (k, i) in range.enumerated() { second.set(b[k], offsets[k], i, keep) } }
  func setFragmentBufferOffset(_ offset: Int, index: Int) { second.set(offset: offset, index) }
  func setFragmentBytes(_ p: UnsafeRawPointer, length: Int, index: Int) { second.set(p, length, index, keep) }
  func setFragmentTexture(_ t: (any MTLTexture)?, index: Int) { second.set(t, index, keep) }
  func setFragmentTextures(_ t: [(any MTLTexture)?], range: Range<Int>) { for (k, i) in range.enumerated() { second.set(t[k], i, keep) } }
  func setFragmentSamplerState(_ s: (any MTLSamplerState)?, index: Int) { second.set(s, index, keep) }
  func setFragmentSamplerState(_ s: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int) { second.set((s as? Sampler)?.clamped(lodMinClamp, lodMaxClamp), index, keep) }
  func setFragmentSamplerStates(_ s: [(any MTLSamplerState)?], range: Range<Int>) { for (k, i) in range.enumerated() { second.set(s[k], i, keep) } }
  func setFragmentSamplerStates(_ s: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>) { for (k, i) in range.enumerated() { setFragmentSamplerState(s[k], lodMinClamp: lodMinClamps[k], lodMaxClamp: lodMaxClamps[k], index: i) } }
  func add(_ d: Draw) {
    guard state.pipeline != nil else { return NSLog("tapsim: a draw without a render pipeline state") }
    let v = first.keep(), f = second.keep(), state = state, strides = first.strides
    work.append { d.run($0, state, strides, v, f) }
  }
  func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int) { add(Draw(type: type, start: vertexStart, count: vertexCount)) }
  func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int) { add(Draw(type: type, start: vertexStart, count: vertexCount, instances: instanceCount)) }
  func drawPrimitives(type: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int, baseInstance: Int) { add(Draw(type: type, start: vertexStart, count: vertexCount, instances: instanceCount, baseInstance: baseInstance)) }
  func drawPrimitives(type: MTLPrimitiveType, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int) { keep.add(indirectBuffer); add(Draw(type: type, indirect: UnsafeRawPointer(indirectBuffer.contents() + indirectBufferOffset))) }
  private func indexed(_ type: MTLPrimitiveType, _ count: Int, _ it: MTLIndexType, _ b: any MTLBuffer, _ offset: Int, _ instances: Int, _ vertex: Int, _ instance: Int, _ indirect: UnsafeRawPointer? = nil) {
    keep.add(b)
    add(Draw(type: type, count: count, instances: instances, baseVertex: vertex, baseInstance: instance, indices: UnsafeRawPointer(b.contents() + offset), small: it == .uint16, available: (b.length - offset) / (it == .uint16 ? 2 : 4), indirect: indirect))
  }
  func drawIndexedPrimitives(type: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int) { indexed(type, indexCount, indexType, indexBuffer, indexBufferOffset, 1, 0, 0) }
  func drawIndexedPrimitives(type: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, instanceCount: Int) { indexed(type, indexCount, indexType, indexBuffer, indexBufferOffset, instanceCount, 0, 0) }
  func drawIndexedPrimitives(type: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, instanceCount: Int, baseVertex: Int, baseInstance: Int) { indexed(type, indexCount, indexType, indexBuffer, indexBufferOffset, instanceCount, baseVertex, baseInstance) }
  func drawIndexedPrimitives(type: MTLPrimitiveType, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int) {
    keep.add(indirectBuffer)
    indexed(type, 0, indexType, indexBuffer, indexBufferOffset, 0, 0, 0, UnsafeRawPointer(indirectBuffer.contents() + indirectBufferOffset))
  }
  func useResource(_ r: any MTLResource, usage: MTLResourceUsage, stages: MTLRenderStages) { keep.add(r) }
  func useResources(_ r: [any MTLResource], usage: MTLResourceUsage, stages: MTLRenderStages) { r.forEach { keep.add($0) } }
  func useHeap(_ h: any MTLHeap, stages: MTLRenderStages) { keep.add(h) }
  func useHeaps(_ h: [any MTLHeap], stages: MTLRenderStages) { h.forEach { keep.add($0) } }
  func updateFence(_ fence: any MTLFence, after stages: MTLRenderStages) {}
  func waitForFence(_ fence: any MTLFence, before stages: MTLRenderStages) {}
  func memoryBarrier(scope: MTLBarrierScope, after: MTLRenderStages, before: MTLRenderStages) {}
  func memoryBarrier(resources: [any MTLResource], after: MTLRenderStages, before: MTLRenderStages) {}
  func executeCommandsInBuffer(_ b: any MTLIndirectCommandBuffer, range: Range<Int>) { execute(b) { range } }
  func executeCommandsInBuffer(_ b: any MTLIndirectCommandBuffer, indirectBuffer: any MTLBuffer, offset: Int) { keep.add(indirectBuffer); execute(b) { IndirectBuffer.range(indirectBuffer, offset) } }
  func execute(_ b: any MTLIndirectCommandBuffer, _ range: @escaping () -> Range<Int>) {
    guard let b = b as? IndirectBuffer else { return }
    let v = first.keep(), f = second.keep(), state = state, strides = first.strides
    work.append { p in for c in b.commands[range().clamped(to: 0..<b.size)] { c.draw(p, state, strides, v, f, b.about) } }
  }
}

final class ComputeEncoder: Encoder, MTLComputeCommandEncoder {
  let dispatchType: MTLDispatchType
  let keep = Keeper()
  var first = Stage()
  private var pipeline: ComputePipeline?
  init(_ b: CommandBuffer, _ t: MTLDispatchType) { dispatchType = t; super.init(b); let keep = keep; b.add { _ = keep } }
  func setComputePipelineState(_ s: any MTLComputePipelineState) { pipeline = s as? ComputePipeline }
  func setBuffer(_ b: (any MTLBuffer)?, offset: Int, index: Int) { first.set(b, offset, index, keep) }
  func setBuffers(_ b: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) { for (k, i) in range.enumerated() { first.set(b[k], offsets[k], i, keep) } }
  func setBufferOffset(_ offset: Int, index: Int) { first.set(offset: offset, index) }
  func setBytes(_ p: UnsafeRawPointer, length: Int, index: Int) { first.set(p, length, index, keep) }
  func setTexture(_ t: (any MTLTexture)?, index: Int) { first.set(t, index, keep) }
  func setTextures(_ t: [(any MTLTexture)?], range: Range<Int>) { for (k, i) in range.enumerated() { first.set(t[k], i, keep) } }
  func setSamplerState(_ s: (any MTLSamplerState)?, index: Int) { first.set(s, index, keep) }
  func setSamplerState(_ s: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int) { first.set((s as? Sampler)?.clamped(lodMinClamp, lodMaxClamp), index, keep) }
  func setSamplerStates(_ s: [(any MTLSamplerState)?], range: Range<Int>) { for (k, i) in range.enumerated() { first.set(s[k], i, keep) } }
  func setSamplerStates(_ s: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>) { for (k, i) in range.enumerated() { setSamplerState(s[k], lodMinClamp: lodMinClamps[k], lodMaxClamp: lodMaxClamps[k], index: i) } }
  func setThreadgroupMemoryLength(_ n: Int, index i: Int) { if Arguments.fits(i, TMBuffers) { cm_threadgroup(first.change().shared, UInt32(i), n) } }
  func setStageInRegion(_ region: MTLRegion) {}
  static func run(_ p: ComputePipeline, _ a: Arguments, _ groups: MTLSize, _ size: MTLSize, _ threads: MTLSize?) {
    guard size.width > 0, size.height > 0, size.depth > 0 else { return }
    let all = threads ?? MTLSize(width: groups.width * size.width, height: groups.height * size.height, depth: groups.depth * size.depth)
    let g = threads == nil ? groups : MTLSize(width: (all.width + size.width - 1) / size.width, height: (all.height + size.height - 1) / size.height, depth: (all.depth + size.depth - 1) / size.depth)
    guard g.width > 0, g.height > 0, g.depth > 0 else { return }
    cm_constants(a.shared, p.function.constants)
    cm_dispatch(p.function.code, a.shared, UInt32(g.width), UInt32(g.height), UInt32(g.depth), UInt32(size.width), UInt32(size.height), UInt32(size.depth), UInt32(all.width), UInt32(all.height), UInt32(all.depth))
  }
  /// Threads whose number is known only when they run
  func addThreads(_ sizes: @escaping () -> (MTLSize, MTLSize)) {
    guard let pipeline else { return NSLog("tapsim: a dispatch without a compute pipeline state") }
    let a = first.keep(), keep = keep
    buffer.add { withExtendedLifetime(keep) { let (all, size) = sizes(); ComputeEncoder.run(pipeline, a, all, size, all) } }
  }
  func add(_ size: MTLSize, _ groups: @escaping () -> MTLSize, _ threads: MTLSize?) {
    guard let pipeline else { return NSLog("tapsim: a dispatch without a compute pipeline state") }
    let a = first.keep(), keep = keep
    buffer.add { withExtendedLifetime(keep) { ComputeEncoder.run(pipeline, a, groups(), size, threads) } }
  }
  func dispatchThreadgroups(_ g: MTLSize, threadsPerThreadgroup s: MTLSize) { add(s, { g }, nil) }
  func dispatchThreadgroups(indirectBuffer b: any MTLBuffer, indirectBufferOffset o: Int, threadsPerThreadgroup s: MTLSize) {
    keep.add(b)
    add(s, { let n = (b.contents() + o).loadUnaligned(as: MTLDispatchThreadgroupsIndirectArguments.self).threadgroupsPerGrid; return MTLSize(width: Int(n.0), height: Int(n.1), depth: Int(n.2)) }, nil)
  }
  func dispatchThreads(_ t: MTLSize, threadsPerThreadgroup s: MTLSize) { add(s, { t }, t) }
  func updateFence(_ fence: any MTLFence) {}
  func waitForFence(_ fence: any MTLFence) {}
  func useResource(_ r: any MTLResource, usage: MTLResourceUsage) { keep.add(r) }
  func useResources(_ r: [any MTLResource], usage: MTLResourceUsage) { r.forEach { keep.add($0) } }
  func useHeap(_ h: any MTLHeap) { keep.add(h) }
  func useHeaps(_ h: [any MTLHeap]) { h.forEach { keep.add($0) } }
  func memoryBarrier(scope: MTLBarrierScope) {}
  func memoryBarrier(resources: [any MTLResource]) {}
  func executeCommandsInBuffer(_ b: any MTLIndirectCommandBuffer, range: Range<Int>) { execute(b) { range } }
  func executeCommandsInBuffer(_ b: any MTLIndirectCommandBuffer, indirectBuffer: any MTLBuffer, offset: Int) { execute(b) { IndirectBuffer.range(indirectBuffer, offset) } }
  func execute(_ b: any MTLIndirectCommandBuffer, _ range: @escaping () -> Range<Int>) {
    guard let b = b as? IndirectBuffer else { return }
    let a = first.keep(), pipeline = pipeline, keep = keep
    buffer.add { withExtendedLifetime(keep) { for c in b.commands[range().clamped(to: 0..<b.size)] { c.dispatch(pipeline, a, b.about) } } }
  }
}

final class BlitEncoder: Encoder, MTLBlitCommandEncoder {
  func fill(buffer b: any MTLBuffer, range: Range<Int>, value: UInt8) {
    guard range.lowerBound >= 0, range.upperBound <= b.length else { return }
    buffer.add { memset(b.contents() + range.lowerBound, Int32(value), range.count) }
  }
  func generateMipmaps(for texture: any MTLTexture) {
    guard let t = texture as? Texture else { return }
    buffer.add { for s in 0..<t.shared.pointee.slices { for l in 0..<UInt32(max(0, t.mipmapLevelCount - 1)) { cm_halve(t.shared, s, l) } } }
  }
  func copy(from a: any MTLBuffer, sourceOffset ao: Int, to b: any MTLBuffer, destinationOffset bo: Int, size: Int) {
    guard ao >= 0, bo >= 0, size >= 0, ao + size <= a.length, bo + size <= b.length else { return NSLog("tapsim: Metal copy outside a buffer") }
    buffer.add { memmove(b.contents() + bo, a.contents() + ao, size) }
  }
  func copy(from a: any MTLTexture, to b: any MTLTexture) { copy(from: a, sourceSlice: 0, sourceLevel: 0, to: b, destinationSlice: 0, destinationLevel: 0, sliceCount: min(a.slices, b.slices), levelCount: min(a.mipmapLevelCount, b.mipmapLevelCount)) }
  func copy(from a: any MTLTexture, sourceSlice: Int, sourceLevel: Int, to b: any MTLTexture, destinationSlice: Int, destinationLevel: Int, sliceCount: Int, levelCount: Int) {
    guard let t = a as? Texture else { return }
    for s in 0..<sliceCount { for l in 0..<levelCount { copy(from: a, sourceSlice: sourceSlice + s, sourceLevel: sourceLevel + l, sourceOrigin: MTLOrigin(), sourceSize: t.size(sourceLevel + l), to: b, destinationSlice: destinationSlice + s, destinationLevel: destinationLevel + l, destinationOrigin: MTLOrigin()) } }
  }
  func copy(from a: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize n: MTLSize, to b: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin) {
    guard let a = a as? Texture, let b = b as? Texture, a.pixel == b.pixel, (a.blocks == nil) == (b.blocks == nil) else { return NSLog("tapsim: Metal copy between formats that don't match") }
    buffer.add {
      guard a.holds(sourceOrigin, n, level: sourceLevel, slice: sourceSlice * a.sampleCount) else { return NSLog("tapsim: Metal copy outside a texture") }
      let l = UInt32(sourceLevel), stride = cm_stride(a.shared, l)
      for s in 0..<min(a.sampleCount, b.sampleCount) { b.move(a.at(sourceOrigin, level: sourceLevel, slice: sourceSlice * a.sampleCount + s), stride: stride, image: stride * Int(cm_height(a.shared, l)), destinationOrigin, n, level: destinationLevel, slice: destinationSlice * b.sampleCount + s, in: true) }
    }
  }
  private func holds(_ b: any MTLBuffer, _ o: Int, _ stride: Int, _ image: Int, _ n: MTLSize, _ pixel: Int) -> Bool {
    let ok = o >= 0 && n.width > 0 && n.height > 0 && n.depth > 0 && o + (n.depth - 1) * image + (n.height - 1) * stride + n.width * pixel <= b.length
    if !ok { NSLog("tapsim: Metal copy outside a buffer") }
    return ok
  }
  func copy(from a: any MTLBuffer, sourceOffset: Int, sourceBytesPerRow: Int, sourceBytesPerImage: Int, sourceSize n: MTLSize, to b: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin, options: MTLBlitOption) {
    guard let t = b as? Texture, holds(a, sourceOffset, sourceBytesPerRow, sourceBytesPerImage, t.blocks.map { MTLSize(width: $0.rowBytes(n.width), height: $0.rows(n.height), depth: n.depth) } ?? n, t.blocks == nil ? t.pixel : 1) else { return }
    buffer.add { t.fill(a.contents() + sourceOffset, stride: sourceBytesPerRow, image: sourceBytesPerImage, destinationOrigin, n, level: destinationLevel, slice: destinationSlice) }
  }
  func copy(from a: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize n: MTLSize, to b: any MTLBuffer, destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int, options: MTLBlitOption) {
    guard let t = a as? Texture, !t.packed(), holds(b, destinationOffset, destinationBytesPerRow, destinationBytesPerImage, n, t.pixel) else { return }
    buffer.add { t.move(b.contents() + destinationOffset, stride: destinationBytesPerRow, image: destinationBytesPerImage, sourceOrigin, n, level: sourceLevel, slice: sourceSlice, in: false) }
  }
  func synchronize(resource: any MTLResource) {}
  func synchronize(texture: any MTLTexture, slice: Int, level: Int) {}
  func optimizeContentsForGPUAccess(texture: any MTLTexture) {}
  func optimizeContentsForGPUAccess(texture: any MTLTexture, slice: Int, level: Int) {}
  func optimizeContentsForCPUAccess(texture: any MTLTexture) {}
  func optimizeContentsForCPUAccess(texture: any MTLTexture, slice: Int, level: Int) {}
  func updateFence(_ fence: any MTLFence) {}
  func waitForFence(_ fence: any MTLFence) {}
  func resetCommandsInBuffer(_ b: any MTLIndirectCommandBuffer, range: Range<Int>) { buffer.add { b.reset(range) } }
  func copyIndirectCommandBuffer(_ a: any MTLIndirectCommandBuffer, sourceRange: Range<Int>, destination b: any MTLIndirectCommandBuffer, destinationIndex: Int) {
    guard let a = a as? IndirectBuffer, let b = b as? IndirectBuffer else { return }
    buffer.add { for (k, i) in sourceRange.enumerated() { b.commands[destinationIndex + k].take(a.commands[i]) } }
  }
  func optimizeIndirectCommandBuffer(_ b: any MTLIndirectCommandBuffer, range: Range<Int>) {}
}
private extension MTLTexture { var slices: Int { (self as? Texture).map { Int($0.shared.pointee.slices) / $0.sampleCount } ?? 1 } }

/// Commands that the app encodes once and runs many times. Shaders can't encode them here.
final class IndirectBuffer: NSObject, MTLIndirectCommandBuffer, @unchecked Sendable {
  var label: String?
  let about: MTLIndirectCommandBufferDescriptor, commands: [IndirectCommand], resourceOptions: MTLResourceOptions
  init(_ d: MTLIndirectCommandBufferDescriptor, _ n: Int, _ o: MTLResourceOptions) { about = d.copy() as! MTLIndirectCommandBufferDescriptor; commands = (0..<n).map { _ in IndirectCommand() }; resourceOptions = o }
  var device: any MTLDevice { Device.shared }
  var size: Int { commands.count }
  var allocatedSize: Int { size * 64 }
  var heap: (any MTLHeap)? { nil }
  var heapOffset: Int { 0 }
  func reset(_ range: Range<Int>) { commands[range].forEach { $0.reset() } }
  func indirectRenderCommandAt(_ i: Int) -> any MTLIndirectRenderCommand { commands[i] }
  func indirectComputeCommandAt(_ i: Int) -> any MTLIndirectComputeCommand { commands[i] }
  static func range(_ b: any MTLBuffer, _ offset: Int) -> Range<Int> { range(b.contents() + offset) }
  static func range(_ p: UnsafeRawPointer) -> Range<Int> {
    let r = p.loadUnaligned(as: MTLIndirectCommandBufferExecutionRange.self)
    return Int(r.location)..<Int(r.location) + Int(r.length)
  }
}
final class IndirectCommand: NSObject, MTLIndirectRenderCommand, MTLIndirectComputeCommand {
  private var pipeline: RenderPipeline?, compute: ComputePipeline?, vertex = Stage(), fragment = Stage(), keep = Keeper(), what: Draw?, grid: (MTLSize, MTLSize, MTLSize?)?, own = DrawState()
  func reset() { pipeline = nil; compute = nil; vertex = Stage(); fragment = Stage(); keep = Keeper(); what = nil; grid = nil; own = DrawState() }
  func take(_ c: IndirectCommand) { (pipeline, compute, vertex, fragment, keep, what, grid, own) = (c.pipeline, c.compute, c.vertex, c.fragment, c.keep, c.what, c.grid, c.own); _ = vertex.keep(); _ = fragment.keep() }
  func setDepthStencilState(_ s: (any MTLDepthStencilState)?) { own.depth = s as? DepthState }
  func setDepthBias(_ b: Float, slopeScale: Float, clamp: Float) { own.bias = b; own.slope = slopeScale; own.clamp = clamp }
  func setDepthClipMode(_ m: MTLDepthClipMode) { own.clip = m }
  func setCullMode(_ m: MTLCullMode) { own.cull = m }
  func setFrontFacing(_ w: MTLWinding) { own.winding = w }
  func setTriangleFillMode(_ m: MTLTriangleFillMode) { own.fill = m }
  func setBarrier() {}
  func clearBarrier() {}
  func setRenderPipelineState(_ p: any MTLRenderPipelineState) { pipeline = p as? RenderPipeline }
  func setVertexBuffer(_ b: any MTLBuffer, offset: Int, at i: Int) { vertex.set(b, offset, i, keep) }
  func setFragmentBuffer(_ b: any MTLBuffer, offset: Int, at i: Int) { fragment.set(b, offset, i, keep) }
  func drawPrimitives(_ t: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int, baseInstance: Int) { what = Draw(type: t, start: vertexStart, count: vertexCount, instances: instanceCount, baseInstance: baseInstance) }
  func drawIndexedPrimitives(_ t: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer b: any MTLBuffer, indexBufferOffset o: Int, instanceCount: Int, baseVertex: Int, baseInstance: Int) {
    keep.add(b)
    what = Draw(type: t, count: indexCount, instances: instanceCount, baseVertex: baseVertex, baseInstance: baseInstance, indices: UnsafeRawPointer(b.contents() + o), small: indexType == .uint16, available: (b.length - o) / (indexType == .uint16 ? 2 : 4))
  }
  func setComputePipelineState(_ p: any MTLComputePipelineState) { compute = p as? ComputePipeline }
  func setKernelBuffer(_ b: any MTLBuffer, offset: Int, at i: Int) { vertex.set(b, offset, i, keep) }
  func setThreadgroupMemoryLength(_ n: Int, index i: Int) { if Arguments.fits(i, TMBuffers) { cm_threadgroup(vertex.change().shared, UInt32(i), n) } }
  func concurrentDispatchThreadgroups(_ g: MTLSize, threadsPerThreadgroup s: MTLSize) { grid = (g, s, nil) }
  func concurrentDispatchThreads(_ t: MTLSize, threadsPerThreadgroup s: MTLSize) { grid = (t, s, t) }

  /// Its own buffers, or the encoder's where the descriptor says so
  func draw(_ p: Pass, _ state: DrawState, _ strides: [Int: Int], _ v: Arguments, _ f: Arguments, _ d: MTLIndirectCommandBufferDescriptor) {
    var state = state
    if !d.inheritPipelineState { state.pipeline = pipeline }
    if !d.inheritDepthStencilState { state.depth = own.depth }
    if !d.inheritDepthBias { state.bias = own.bias; state.slope = own.slope; state.clamp = own.clamp }
    if !d.inheritDepthClipMode { state.clip = own.clip }
    if !d.inheritCullMode { state.cull = own.cull }
    if !d.inheritFrontFacingWinding { state.winding = own.winding }
    if !d.inheritTriangleFillMode { state.fill = own.fill }
    what?.run(p, state, strides, d.inheritBuffers ? v : own(vertex, v), d.inheritBuffers ? f : own(fragment, f))
  }
  func dispatch(_ p: ComputePipeline?, _ a: Arguments, _ d: MTLIndirectCommandBufferDescriptor) {
    guard let p = d.inheritPipelineState ? p : compute, let (g, s, t) = grid else { return }
    ComputeEncoder.run(p, d.inheritBuffers ? a : own(vertex, a), g, s, t)
  }
  // Textures and samplers always come from the encoder.
  private func own(_ s: Stage, _ outer: Arguments) -> Arguments {
    s.arguments.shared.pointee.textures = outer.shared.pointee.textures; s.arguments.shared.pointee.samplers = outer.shared.pointee.samplers
    return s.arguments
  }
}
