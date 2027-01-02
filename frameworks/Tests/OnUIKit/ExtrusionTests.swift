import RealityKit
import SceneKit
import SwiftUI
import UIKit

private var ran = 0, failed = 0
@MainActor private func check(_ ok: Bool, _ what: String) { ran += 1; if !ok { failed += 1; print("line \(what)") } }
private func near(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ room: Float = 1e-3) -> Bool { simd_length(a - b) < room }

@main struct ExtrusionTests {
  @MainActor static func main() throws {
    let square = SwiftUI.Path(CGRect(x: 0, y: 0, width: 1, height: 2)); var o = MeshResource.ShapeExtrusionOptions(); o.extrusionMethod = .linear(depth: 0.5)
    /// How much a closed mesh holds: wrong if a face looks the wrong way or is missing.
    func volume(_ m: MeshResource) -> Float {
      var sum: Float = 0
      for model in m.contents.models { for part in model.parts { let p = part.positions.elements, t = part.triangleIndices!.elements; for i in stride(from: 0, to: t.count, by: 3) { sum += simd_dot(p[Int(t[i])], simd_cross(p[Int(t[i + 1])], p[Int(t[i + 2])])) / 6 } } }
      return sum
    }
    let plain = try MeshResource(extruding: square, extrusionOptions: o)
    check(near(plain.bounds.min, [0, 0, -0.25]) && near(plain.bounds.max, [1, 2, 0.25]), "bounds \(plain.bounds)"); check(abs(volume(plain) - 1) < 1e-3, "volume \(volume(plain))")
    o.chamferRadius = 0.1; let soft = try MeshResource(extruding: square, extrusionOptions: o)
    check(near(soft.bounds.min, [0, 0, -0.25]) && near(soft.bounds.max, [1, 2, 0.25]), "rounded bounds \(soft.bounds)")
    // A quarter circle takes r²(1 − π/4) from each of the 12 metres of edges.
    let v = volume(soft); check(v < 0.98 && v > 0.97, "rounded volume \(v)")
    o.chamferMode = .front; let half = volume(try MeshResource(extruding: square, extrusionOptions: o)); check(abs((1 - half) * 2 - (1 - v)) < 2e-3, "one side \(half)")
    o.chamferMode = .both; o.chamferProfile = SwiftUI.Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: 1, y: 1)) }
    let cut = volume(try MeshResource(extruding: square, extrusionOptions: o)); check(cut < v && cut > 0.93, "straight edge \(cut)")
    o = .init(); o.chamferRadius = 0.02; o.materialAssignment = .init(front: 0, back: 1, extrusion: 2, frontChamfer: 3, backChamfer: 1)
    let many = try MeshResource(extruding: square, extrusionOptions: o); check(many.expectedMaterialCount == 4, "materials \(many.expectedMaterialCount)")
    // A ring: the hole stays one.
    let ring = SwiftUI.Path { p in p.addEllipse(in: CGRect(x: -1, y: -1, width: 2, height: 2)); p.addEllipse(in: CGRect(x: -0.5, y: -0.5, width: 1, height: 1)) }
    o = .init(); o.extrusionMethod = .linear(depth: 1); o.boundaryResolution = .uniformSegmentsPerSpan(segmentCount: 32); let r = volume(try MeshResource(extruding: ring, extrusionOptions: o)); check(abs(r - .pi * 0.75) < 0.01, "ring \(r)")
    o.chamferRadius = 0.1; let rr = volume(try MeshResource(extruding: ring, extrusionOptions: o)); check(rr < r - 0.02 && rr > r - 0.08, "rounded ring \(rr)")
    // Along a line with a corner
    o = .init(); o.extrusionMethod = .tracePositions([[0, 0, 0], [0, 0, 1], [1, 0, 1]]); let bent = try MeshResource(extruding: SwiftUI.Path(CGRect(x: -0.1, y: -0.1, width: 0.2, height: 0.2)), extrusionOptions: o)
    check(near(bent.bounds.min, [-0.1, -0.1, 0], 0.05) && near(bent.bounds.max, [1, 0.1, 1.1], 0.05), "bent \(bent.bounds)"); check(volume(bent) > 0.05, "bent volume \(volume(bent))")
    o.extrusionMethod = .tracePositions([.zero]); check((try? MeshResource(extruding: square, extrusionOptions: o)) == nil, "one place is too few")
    // Letters: a font of size 1 is a metre high.
    var text = AttributedString("HI"); text.uiKit.font = .systemFont(ofSize: 1); o = .init(); o.extrusionMethod = .linear(depth: 0.2)
    let t = try MeshResource(extruding: text, extrusionOptions: o), flat = volume(t); check((0.6...0.8).contains(t.bounds.extents.y), "height \(t.bounds)"); check(abs(t.bounds.extents.z - 0.2) < 1e-4, "depth")
    o.chamferRadius = 0.02; let soft2 = volume(try MeshResource(extruding: text, extrusionOptions: o)); check(soft2 < flat && soft2 > flat * 0.9, "letters \(flat) \(soft2)")
    text.uiKit.font = .systemFont(ofSize: 0.01); let tiny = try MeshResource(extruding: text); check(abs(tiny.bounds.extents.y * 100 - t.bounds.extents.y) < 0.02, "small letters \(tiny.bounds)")
    // SceneKit
    let shape = SCNShape(path: UIBezierPath(rect: CGRect(x: 0, y: 0, width: 10, height: 10)), extrusionDepth: 4); check(shape.elementCount == 3, "parts \(shape.elementCount)")
    shape.chamferRadius = 1; check(shape.elementCount == 5, "parts with edges \(shape.elementCount)"); let b = shape.boundingBox; check(b.min.x == 0 && b.max.x == 10 && b.max.z == 2, "shape's box")
    print("Extrusions: \(ran - failed) of \(ran) checks passed"); if failed > 0 { exit(1) }
  }
}
