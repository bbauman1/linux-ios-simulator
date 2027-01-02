import QuartzCore
import UIKit
import simd

/// Moves a camera: from code, or as fingers do it in a view. Angles are in degrees. The rules were measured with iOS 18.0 and 27.2, except the two arcball modes, which are close only.
open class SCNCameraController: NSObject {
  private weak var own: SCNNode?
  /// The camera that a view's controller moves as long as the app names none
  var usual: (() -> SCNNode?)?
  open weak var pointOfView: SCNNode? { get { own ?? usual?() } set { own = newValue } }
  open weak var delegate: (any SCNCameraControllerDelegate)?
  open var interactionMode = SCNInteractionMode.orbitTurntable
  open var target = SCNVector3Zero { didSet { aimed = true } }
  private(set) var aimed = false
  open var automaticTarget = false, worldUp = SCNNode.localUp
  open var inertiaEnabled = false, inertiaFriction: Float = 0.05
  /// Limits count only where the two differ.
  open var minimumVerticalAngle: Float = 0, maximumVerticalAngle: Float = 0, minimumHorizontalAngle: Float = 0, maximumHorizontalAngle: Float = 0

  // MARK: From code

  open func translateInCameraSpaceBy(x: Float, y: Float, z: Float) {
    guard let n = pointOfView else { return }; n.simdWorldPosition += n.simdWorldRight * x + n.simdWorldUp * y - n.simdWorldFront * z
  }
  open func rotateBy(x: Float, y: Float) {
    guard let n = pointOfView, [.fly, .orbitTurntable, .orbitAngleMapping].contains(interactionMode) else { return }; turn(n, SIMD2(x, y), around: SIMD3(target))
  }
  open func rollAroundTarget(_ degrees: Float) {
    guard let n = pointOfView else { return }; let way = SIMD3<Float>(target) - n.simdWorldPosition, far = simd_length(way); if far > 0 { n.simdWorldOrientation = q(degrees, way / far) * n.simdWorldOrientation }
  }
  /// Away from the target, or closer with a number below 0
  open func dolly(toTarget distance: Float) {
    guard let n = pointOfView else { return }; let way = n.simdWorldPosition - SIMD3<Float>(target), far = simd_length(way); if far > 0 { n.simdWorldPosition += way / far * distance }
  }
  open func clearRoll() {
    guard let n = pointOfView else { return }; let back = -n.simdWorldFront, right = simd_cross(SIMD3<Float>(worldUp), back); guard simd_length(right) > 1e-6 else { return }
    let x = simd_normalize(right); n.simdWorldOrientation = simd_quatf(simd_float3x3(columns: (x, simd_cross(back, x), back)))
  }
  // Apple's did nothing either in the measurement, where the controller had no view.
  open func dolly(by delta: Float, onScreenPoint point: CGPoint, viewport: CGSize) { lacks("dolly(by:onScreenPoint:viewport:)") }
  open func roll(by delta: Float, aroundScreenPoint point: CGPoint, viewport: CGSize) { lacks("roll(by:aroundScreenPoint:viewport:)") }
  open func frameNodes(_ nodes: [SCNNode]) { lacks("frameNodes(_:)") }
  private func lacks(_ what: String) { Missing.tell("a camera controller's \(what) does nothing yet.") }

  // MARK: As fingers do it

  private var last: CGPoint?
  open func beginInteraction(_ point: CGPoint, withViewport viewport: CGSize) { stopInertia(); last = point }
  open func continueInteraction(_ point: CGPoint, withViewport viewport: CGSize, sensitivity: CGFloat) {
    guard let n = pointOfView, let from = last else { return }; last = point
    drag(n, SIMD2(Float(point.x - from.x), Float(point.y - from.y)), viewport, Float(sensitivity), around: SIMD3(target))
  }
  open func endInteraction(_ point: CGPoint, withViewport viewport: CGSize, velocity: CGPoint) {
    last = nil; if let n = pointOfView { glide(n, SIMD2(Float(velocity.x), Float(velocity.y)), viewport, around: SIMD3(target)) }
  }

  private func q(_ degrees: Float, _ axis: SIMD3<Float>) -> simd_quatf { simd_quatf(angle: degrees * .pi / 180, axis: axis) }
  private func turn(_ n: SCNNode, _ by: SIMD2<Float>, around center: SIMD3<Float>) {
    let up = simd_normalize(SIMD3<Float>(worldUp)), flies = interactionMode == .fly; var by = by
    // The height of the camera over the target, and its way around it
    if minimumVerticalAngle != maximumVerticalAngle, by.y != 0 {
      let now = asin(max(-1, min(1, -simd_dot(n.simdWorldFront, up)))) * 180 / .pi; by.y = now - max(minimumVerticalAngle, min(maximumVerticalAngle, now - by.y))
    }
    if minimumHorizontalAngle != maximumHorizontalAngle, by.x != 0, interactionMode != .orbitAngleMapping {
      let back = -n.simdWorldFront, now = atan2(back.x, back.z) * 180 / .pi; by.x = max(minimumHorizontalAngle, min(maximumHorizontalAngle, now + by.x)) - now
    }
    let around = interactionMode == .orbitTurntable || flies ? up : n.simdWorldUp, r = q(by.x, around) * q(by.y, n.simdWorldRight)
    if !flies { n.simdWorldPosition = center + r.act(n.simdWorldPosition - center) }
    n.simdWorldOrientation = simd_normalize(r * n.simdWorldOrientation)
  }
  /// The shorter side of the view is half a turn.
  func drag(_ n: SCNNode, _ d: SIMD2<Float>, _ viewport: CGSize, _ sensitivity: Float, around center: SIMD3<Float>) {
    if d == .zero { return }; let side = Float(max(min(viewport.width, viewport.height), 1)), m = d * sensitivity
    switch interactionMode {
    case .fly, .orbitTurntable, .orbitAngleMapping: turn(n, -m / side * 180, around: center)
    case .orbitArcball, .orbitCenteredArcball: turn(n, SIMD2(-d.x, d.y) / side * SIMD2(134, 99), around: center)
    case .pan: n.simdWorldPosition += n.simdWorldUp * m.y - n.simdWorldRight * m.x
    case .truck: n.simdWorldPosition += n.simdWorldRight * m.x + n.simdWorldFront * m.y
    }
  }

  // MARK: Going on after the finger has left

  private var link: CADisplayLink?, speed = SIMD2<Float>.zero, still = 0.0, step: ((SIMD2<Float>) -> Void)?
  open var isInertiaRunning: Bool { link != nil }
  func glide(_ n: SCNNode, _ velocity: SIMD2<Float>, _ viewport: CGSize, around center: SIMD3<Float>) {
    guard inertiaEnabled, simd_length(velocity) > 1, link == nil else { return }
    speed = velocity; still = 0; step = { [weak self, weak n] d in if let self, let n { drag(n, d, viewport, 1, around: center) } }
    delegate?.cameraInertiaWillStart(for: self)
    let l = CADisplayLink(target: self, selector: #selector(slide(_:))); l.add(to: .main, forMode: .common); link = l
  }
  @objc private func slide(_ l: CADisplayLink) {
    let seconds = Float(still == 0 ? 1.0 / 60 : min(l.timestamp - still, 0.1)); still = l.timestamp
    step?(speed * seconds); speed *= pow(1 - max(0, min(1, inertiaFriction)), seconds * 60); if simd_length(speed) < 2 { stopInertia() }
  }
  open func stopInertia() { guard let l = link else { return }; l.invalidate(); link = nil; step = nil; delegate?.cameraInertiaDidEnd(for: self) }
}
