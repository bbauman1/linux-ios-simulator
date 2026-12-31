import Foundation
import Metal

// Vectors of bools in buffers take a byte for each bool, and one that a shader reads from them counts as 1.
@main struct MetalStoredBoolsTests {
  static func main() throws {
    let source = """
    #include <metal_stdlib>
    using namespace metal;
    struct Flags { bool2 pair; bool3 three; packed_bool3 tight; bool last; };
    kernel void go(constant bool2 *pairs [[buffer(0)]], constant Flags &flags [[buffer(1)]], device int *out [[buffer(2)]], device bool4 *made [[buffer(3)]], uint i [[thread_position_in_grid]]) {
      bool2 b = pairs[i];
      out[i] = b[1] * 2 + b[0] + pairs[i].x * 10 + (any(pairs[i]) ? 100 : 0) + (all(b) ? 1000 : 0);
      made[i] = bool4(b, !b.x, i > 2);
      if (i == 0) {
        out[4] = sizeof(Flags); out[5] = flags.pair.y * 10 + flags.three.z; out[6] = flags.tight[1] * 10 + flags.last;
        float2 f = select(float2(1), float2(2), pairs[1]); out[7] = f.x * 10 + f.y;
      }
    }
    """
    let device = MTLCreateSystemDefaultDevice()!, library = try device.makeLibrary(source: source, options: nil), queue = device.makeCommandQueue()!
    let pairs: [Bool] = [false, false, true, false, false, true, true, true]
    var flags = [UInt8](repeating: 0, count: 12); flags[1] = 1; flags[6] = 1; flags[9] = 1; flags[11] = 1
    let out = device.makeBuffer(length: 32)!, made = device.makeBuffer(length: 16)!, buffer = queue.makeCommandBuffer()!, e = buffer.makeComputeCommandEncoder()!
    e.setComputePipelineState(try device.makeComputePipelineState(function: library.makeFunction(name: "go")!))
    e.setBytes(pairs, length: 8, index: 0); e.setBytes(&flags, length: 12, index: 1); e.setBuffer(out, offset: 0, index: 2); e.setBuffer(made, offset: 0, index: 3)
    e.dispatchThreads(MTLSize(width: 4, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 4, height: 1, depth: 1)); e.endEncoding()
    buffer.commit(); buffer.waitUntilCompleted()
    let n = (0..<8).map { out.contents().load(fromByteOffset: $0 * 4, as: Int32.self) }, m = (0..<16).map { made.contents().load(fromByteOffset: $0, as: UInt8.self) }
    check(Array(n[0..<4]) == [0, 111, 102, 1113], "pairs are read: \(n)")
    check(Array(n[4...]) == [12, 11, 11, 21], "bools in a struct: \(n)")
    check(m == [0, 0, 1, 0, 1, 0, 0, 0, 0, 1, 1, 0, 1, 1, 0, 1], "and written: \(m)")
    finish("stored bools")
  }
}
