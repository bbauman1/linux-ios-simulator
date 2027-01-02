import CoreGraphics
import Foundation
import SceneKit
import SwiftUI
import UIKit
import simd

extension MeshResource {
  public struct GenerateTextOptions: Sendable {
    /// In the same measure as the font. Nil has room for any text.
    public var containerFrame: CGRect?
    public init() {}
  }
  public struct ShapeExtrusionOptions: @unchecked Sendable {
    public enum ChamferMode: Sendable { case front, back, both }
    public enum CurveStrokeResolution: Sendable { case uniformSegmentsPerSpan(segmentCount: Int)
      var count: Int { switch self { case .uniformSegmentsPerSpan(let n): Swift.max(n, 1) } }
    }
    public enum ExtrusionMethod: Sendable { case linear(depth: Float), tracePositions([SIMD3<Float>]), traceTransforms([simd_float4x4]) }
    public struct MaterialAssignment: Sendable {
      /// In the order of SceneKit's parts: front, back, sides, the front edge, the back edge
      let each: [UInt32]
      public init(assignAll n: UInt32) { each = Array(repeating: n, count: 5) }
      public init(front: UInt32, back: UInt32, extrusion: UInt32, frontChamfer: UInt32, backChamfer: UInt32) { each = [front, back, extrusion, frontChamfer, backChamfer] }
    }
    public var extrusionMethod = ExtrusionMethod.linear(depth: 0.25), boundaryResolution = CurveStrokeResolution.uniformSegmentsPerSpan(segmentCount: 6)
    public var chamferRadius: Float = 0, chamferMode = ChamferMode.both, chamferResolution = CurveStrokeResolution.uniformSegmentsPerSpan(segmentCount: 8)
    /// From (0, 0) to (1, 1). Nil is a quarter of a circle.
    public var chamferProfile: SwiftUI.Path?
    public var materialAssignment = MaterialAssignment(assignAll: 0)
    public init() {}

    var frames: [simd_float4x4] {
      switch extrusionMethod {
      case .linear(let depth): return [-depth / 2, depth / 2].map { z in var m = matrix_identity_float4x4; m.columns.3.z = z; return m }
      case .traceTransforms(let all): return all
      case .tracePositions(let all):
        // The shape looks along the line, halfway between both directions at a corner, and stays upright where that is possible.
        var across = SIMD3<Float>(1, 0, 0)
        return all.indices.map { i in
          func way(_ i: Int) -> SIMD3<Float> { guard i >= 0, i + 1 < all.count, all[i] != all[i + 1] else { return .zero }; return simd_normalize(all[i + 1] - all[i]) }
          let sum = way(i - 1) + way(i), z = simd_length(sum) > 1e-6 ? simd_normalize(sum) : [0, 0, 1], side = simd_cross([0, 1, 0], z)
          if simd_length(side) > 1e-4 { across = simd_normalize(side) } else { across = simd_normalize(across - z * simd_dot(across, z)) }
          let up = simd_cross(z, across); return simd_float4x4(SIMD4(across, 0), SIMD4(up, 0), SIMD4(z, 0), SIMD4(all[i], 1))
        }
      }
    }
  }
  private convenience init(_ path: CGPath, evenOdd: Bool, _ o: ShapeExtrusionOptions) throws {
    let frames = o.frames; guard frames.count > 1 else { throw MeshError("an extrusion needs two places or more") }; guard !path.isEmpty else { throw MeshError("the path to extrude is empty") }
    let most = simd_length(frames[1].columns.3 - frames[0].columns.3) / 2, steps = o.chamferResolution.count, edge = o.chamferProfile.map { _ExtrusionSections._points($0.cgPath, steps: steps) }.flatMap { $0.count > 1 ? $0 : nil }
    let sections = _ExtrusionSections(along: frames, chamfer: Swift.min(o.chamferRadius, most), front: o.chamferMode != .back, back: o.chamferMode != .front, profile: edge, steps: steps)
    let g = _SCNExtrusion(path: path, evenOdd: evenOdd, sections: sections, segments: o.boundaryResolution.count), assign = o.materialAssignment.each
    // Parts with the same material are one.
    var byMaterial: [UInt32: [UInt32]] = [:]; for (i, e) in g.elements.enumerated() where i < assign.count { byMaterial[assign[i], default: []] += numbers(e) }
    let last = Int(byMaterial.keys.max() ?? 0), elements = (0...last).map { SCNGeometryElement(indices: byMaterial[UInt32($0)] ?? [], primitiveType: .triangles) }
    self.init(SCNGeometry(sources: g.sources, elements: elements), materials: last + 1)
  }
  public convenience init(extruding path: SwiftUI.Path, extrusionOptions: ShapeExtrusionOptions = ShapeExtrusionOptions()) throws { try self.init(path.cgPath, evenOdd: true, extrusionOptions) }
  /// A font of size 1 is a metre high, as measured on a picture of a RealityKit app, and as Apple's examples use it. (Its documentation speaks of 72 points to a metre.)
  public convenience init(extruding string: AttributedString, textOptions: GenerateTextOptions = GenerateTextOptions(), extrusionOptions: ShapeExtrusionOptions = ShapeExtrusionOptions()) throws {
    let text = (try? NSAttributedString(string, including: \.uiKit)) ?? NSAttributedString(string), t = SCNText(string: text, extrusionDepth: 0); t.font = .systemFont(ofSize: 12)
    if let frame = textOptions.containerFrame { t.isWrapped = true; t.containerFrame = frame }
    let largest = string.runs.compactMap { $0.uiKit.font?.pointSize }.max() ?? 12, k = 64 / Swift.max(largest, 1e-6), small = CGMutablePath(); small.addPath(t._outline(times: k), transform: CGAffineTransform(scaleX: 1 / k, y: 1 / k))
    try self.init(small, evenOdd: false, extrusionOptions)
  }
}
