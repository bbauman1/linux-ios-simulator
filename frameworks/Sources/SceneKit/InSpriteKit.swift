import CoreGraphics
import Metal
import SpriteKit
import simd

/// A 3D scene as a flat picture among SpriteKit's nodes
@preconcurrency @MainActor open class SK3DNode: SKSimPictureNode {
  private let renderer = SCNRenderer(device: MTLCreateSystemDefaultDevice())
  /// Starts at no size; apps give one.
  open var viewportSize = CGSize.zero { didSet { renderer._core.size = viewportSize } }
  open var scnScene: SCNScene? { get { renderer.scene } set { renderer.scene = newValue } }
  open var pointOfView: SCNNode? { get { renderer.pointOfView } set { renderer.pointOfView = newValue } }
  open var autoenablesDefaultLighting: Bool { get { renderer.autoenablesDefaultLighting } set { renderer.autoenablesDefaultLighting = newValue } }
  open var isPlaying: Bool { get { renderer.isPlaying } set { renderer.isPlaying = newValue } }
  open var loops: Bool { get { renderer.loops } set { renderer.loops = newValue } }
  open var sceneTime: TimeInterval { get { renderer.sceneTime } set { renderer.sceneTime = newValue } }
  private var clock = 0.0

  @preconcurrency @MainActor public override init() { super.init(); renderer.loops = true }
  public init(viewportSize: CGSize) { super.init(); renderer.loops = true; self.viewportSize = viewportSize; renderer._core.size = viewportSize }
  public required init?(coder: NSCoder) { super.init(coder: coder); renderer.loops = true }
  open override func copy(with zone: NSZone? = nil) -> Any {
    let copy = super.copy(with: zone)
    if let copy = copy as? SK3DNode { (copy.viewportSize, copy.scnScene, copy.autoenablesDefaultLighting, copy.isPlaying, copy.loops) = (viewportSize, scnScene, autoenablesDefaultLighting, isPlaying, loops); copy.renderer._core.eye = renderer._core.eye }
    return copy
  }
  open override func _simBlank() -> SKNode { SK3DNode() }

  open override var _area: CGSize { viewportSize }
  open override func _pass(_ seconds: Double) { clock += seconds; if scnScene != nil { renderer.update(atTime: clock) } }
  open override func _picture(_ sharpness: CGFloat) -> CGImage? {
    guard scnScene != nil else { return nil }
    renderer._core.size = viewportSize
    return renderer._core.picture(viewportSize, min(max(sharpness, 0.25), 3), 4, .zero)
  }

  open func hitTest(_ point: CGPoint, options: [String: Any]? = nil) -> [SCNHitTestResult] {
    renderer.hitTest(point, options: options.map { Dictionary(uniqueKeysWithValues: $0.map { (SCNHitTestOption(rawValue: $0.key), $0.value) }) })
  }
  open func projectPoint(_ point: vector_float3) -> vector_float3 { vector_float3(renderer.projectPoint(SCNVector3(point))) }
  open func unprojectPoint(_ point: vector_float3) -> vector_float3 { vector_float3(renderer.unprojectPoint(SCNVector3(point))) }
}
