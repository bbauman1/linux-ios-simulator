import Foundation
import simd

/// A point of view, with the measures of a real camera. Lengths are in millimeters, as Apple's documentation gives them.
open class MDLCamera: MDLObject, @unchecked Sendable {
  open var projection = MDLCameraProjection.perspective
  open var nearVisibilityDistance: Float = 0.1, farVisibilityDistance: Float = 1000
  open var worldToMetersConversionScale: Float = 1, barrelDistortion: Float = 0, fisheyeDistortion: Float = 0, opticalVignetting: Float = 0, chromaticAberration: Float = 0
  /// Changing the lens or the sensor changes the field of view, and the other way round.
  open var focalLength: Float = 50, sensorVerticalAperture: Float = 24, sensorAspect: Float = 1.5
  open var fieldOfView: Float {
    get { focalLength > 0 ? 2 * atan(sensorVerticalAperture / (2 * focalLength)) * 180 / .pi : 0 }
    set { if newValue > 0, newValue < 180 { focalLength = sensorVerticalAperture / (2 * tan(newValue * .pi / 360)) } }
  }
  open var fStop: Float = 5.6, apertureBladeCount = 0, maximumCircleOfConfusion: Float = 0.05, focusDistance: Float = 2.5, shutterOpenInterval: TimeInterval = 1.0 / 60
  open var sensorEnlargement = vector_float2(1, 1), sensorShift = vector_float2(), flash = vector_float3(), exposure = vector_float3(1, 1, 1), exposureCompression = vector_float2(1, 0)
  open var projectionMatrix: matrix_float4x4 {
    let n = nearVisibilityDistance, f = farVisibilityDistance, depth = f - n; guard depth > 0 else { return matrix_identity_float4x4 }
    if projection == .orthographic { let h = sensorVerticalAperture / 2; return simd_float4x4([1 / (h * sensorAspect), 0, 0, 0], [0, 1 / h, 0, 0], [0, 0, -2 / depth, 0], [0, 0, -(f + n) / depth, 1]) }
    let y = 1 / tan(fieldOfView * .pi / 360); return simd_float4x4([y / sensorAspect, 0, 0, 0], [0, y, 0, 0], [0, 0, -(f + n) / depth, -1], [0, 0, -2 * f * n / depth, 0])
  }
  private var world: matrix_float4x4 { MDLTransform.globalTransform(with: self, atTime: 0) }
  /// Looks along its own negative z axis
  open func look(at point: vector_float3) { let p = world.columns.3; look(at: point, from: SIMD3(p.x, p.y, p.z)) }
  open func look(at point: vector_float3, from place: vector_float3) {
    let away = place - point; var m = matrix_identity_float4x4
    if simd_length(away) > 0 {
      let z = simd_normalize(away); var x = simd_cross([0, 1, 0], z); x = simd_length(x) < 1e-6 ? [1, 0, 0] : simd_normalize(x); let y = simd_cross(z, x); m = simd_float4x4(SIMD4(x, 0), SIMD4(y, 0), SIMD4(z, 0), SIMD4(place, 1))
    } else { m.columns.3 = SIMD4(place, 1) }
    transform = MDLTransform(matrix: (parent.map { MDLTransform.globalTransform(with: $0, atTime: 0) } ?? matrix_identity_float4x4).inverse * m)
  }
  /// Moves back, without turning, until the box fits
  open func frameBoundingBox(_ box: MDLAxisAlignedBoundingBox, setNearAndFar: Bool) {
    let middle = (box.maxBounds + box.minBounds) / 2, radius = simd_length(box.maxBounds - box.minBounds) / 2; guard radius > 0 else { return }
    let narrow = min(fieldOfView * .pi / 360, atan(tan(fieldOfView * .pi / 360) * sensorAspect)), far = radius / sin(max(narrow, 0.001)), z = world.columns.2, back = simd_normalize(SIMD3(z.x, z.y, z.z))
    look(at: middle, from: middle + back * far); if setNearAndFar { nearVisibilityDistance = max(far - radius, far * 0.001); farVisibilityDistance = far + radius }
  }
  /// The place at distance 1 under a pixel, counted from the top left
  open func ray(to pixel: vector_int2, forViewPort size: vector_int2) -> vector_float3 {
    guard size.x > 0, size.y > 0 else { return .zero }; let half = tan(fieldOfView * .pi / 360), x = (Float(pixel.x) + 0.5) / Float(size.x) * 2 - 1, y = 1 - (Float(pixel.y) + 0.5) / Float(size.y) * 2
    let p = world * SIMD4(x * half * Float(size.x) / Float(size.y), y * half, -1, 1); return SIMD3(p.x, p.y, p.z)
  }
  /// The blur of a point of light: a disc, or a shape with as many sides as the aperture has blades
  open func bokehKernel(withSize size: vector_int2) -> MDLTexture {
    let t = MDLTexture(), blades = apertureBladeCount
    t.fill("bokeh", size) { u, v in
      let x = u * 2 - 1, y = v * 2 - 1, r = hypot(x, y); var edge: Float = 1; if blades > 2 { let step = 2 * Float.pi / Float(blades), a = atan2(y, x); edge = cos(step / 2) / cos(a - step * ((a / step).rounded(.down) + 0.5)) }
      return r <= edge ? .one : SIMD4(0, 0, 0, 1)
    }
    return t
  }
}
/// Two eyes next to each other. Distances are in millimeters, and vergences in degrees.
open class MDLStereoscopicCamera: MDLCamera, @unchecked Sendable {
  open var interPupillaryDistance: Float = 63, leftVergence: Float = 0, rightVergence: Float = 0, overlap: Float = 0
  private func eye(_ side: Float, _ angle: Float) -> matrix_float4x4 {
    var m = simd_float4x4(simd_quatf(angle: -side * angle * .pi / 180, axis: [0, 1, 0])); m.columns.3 = SIMD4(side * interPupillaryDistance / 2000 / max(worldToMetersConversionScale, 1e-9), 0, 0, 1)
    return (MDLTransform.globalTransform(with: self, atTime: 0) * m).inverse
  }
  open var leftViewMatrix: matrix_float4x4 { eye(-1, leftVergence) }
  open var rightViewMatrix: matrix_float4x4 { eye(1, rightVergence) }
  private func lens(_ side: Float) -> matrix_float4x4 { var m = projectionMatrix; m.columns.2.x += side * overlap; return m }
  open var leftProjectionMatrix: matrix_float4x4 { lens(1) }
  open var rightProjectionMatrix: matrix_float4x4 { lens(-1) }
}
