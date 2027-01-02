import CoreGraphics
import Foundation

/// Draws triangles into a picture with a depth for each pixel, so that surfaces and points can cut through each other. The renderer does the work: rendering/src/solids.cpp.
@_spi(Tests) public enum Raster3D {
  /// As the renderer reads it: the color starts at byte 16.
  public struct Vertex {
    public var x: Float, y: Float, depth: Float, color: SIMD4<Float>
    public init(x: Float, y: Float, depth: Float, color: SIMD4<Float>) { (self.x, self.y, self.depth, self.color) = (x, y, depth, color) }
  }

  /// Each pixel is the mean of four, and `corners` counts in those smaller ones: three vertices for each triangle, with a larger depth nearer to the eye. Colors are premultiplied.
  public static func draw(_ corners: [Vertex], width: Int, height: Int) -> CGImage? {
    corners.withUnsafeBytes { CGImage._triangles($0.baseAddress!, count: corners.count, width: width, height: height) }
  }
}
