import SceneKit
import SwiftUI
@_exported import Spatial
import _SwiftUI_UIKit

/// Shows a scene. There is no camera to look through, as in Apple's simulator, so the scene has a camera of its own.
@preconcurrency @MainActor open class ARView: UIView, SCNSceneRendererDelegate {
  public enum CameraMode: Hashable, Sendable { case ar, nonAR }
  public struct DebugOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let none: Self = [], showPhysics = Self(rawValue: 1), showStatistics = Self(rawValue: 2), showAnchorOrigins = Self(rawValue: 4), showAnchorGeometry = Self(rawValue: 8), showWorldOrigin = Self(rawValue: 16), showFeaturePoints = Self(rawValue: 32), showSceneUnderstanding = Self(rawValue: 64) }
  public struct RenderOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let disableAREnvironmentLighting = Self(rawValue: 1), disableHDR = Self(rawValue: 2), disableMotionBlur = Self(rawValue: 4), disableDepthOfField = Self(rawValue: 8), disableCameraGrain = Self(rawValue: 16), disableGroundingShadows = Self(rawValue: 32), disablePersonOcclusion = Self(rawValue: 64), disableFaceMesh = Self(rawValue: 128) }
  public struct Environment {
    public struct Background { let color: UIColor?, sky: EnvironmentResource?; public static func color(_ c: UIColor) -> Self { .init(color: c, sky: nil) }; public static func cameraFeed(exposureCompensation: Float = 0) -> Self { .init(color: nil, sky: nil) }; public static func skybox(_ r: EnvironmentResource) -> Self { .init(color: nil, sky: r) } }
    public struct ImageBasedLight { public var resource: EnvironmentResource?, intensityExponent: Float = 0 }
    public struct SceneUnderstanding { public struct Options: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let occlusion = Self(rawValue: 1), collision = Self(rawValue: 2), physics = Self(rawValue: 4), receivesLighting = Self(rawValue: 8), `default`: Self = [] }; public var options: Options = [] }
    public var background = Background.cameraFeed(), lighting = ImageBasedLight(), sceneUnderstanding = SceneUnderstanding()
  }
  public struct EntityGestures: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let translation = Self(rawValue: 1), rotation = Self(rawValue: 2), scale = Self(rawValue: 4), all: Self = [.translation, .rotation, .scale] }

  public let scene = Scene()
  let canvas = SCNView(frame: .zero)
  /// Where the camera is without one in the scene. Apple doesn't say; this shows things of about a metre whole.
  let eye = SCNNode()
  open var session = ARSession(), automaticallyConfigureSession = true, renderOptions: RenderOptions = [], physicsOrigin: Entity?, audioListener: Entity?
  open private(set) var cameraMode = CameraMode.ar
  open var debugOptions: DebugOptions = [] { didSet { canvas.showsStatistics = debugOptions.contains(.showStatistics) } }
  open var environment = Environment() { didSet { surround() } }

  public required override init(frame: CGRect) { super.init(frame: frame); start() }
  public convenience init() { self.init(frame: .zero) }
  public convenience init(frame: CGRect, cameraMode: CameraMode, automaticallyConfigureSession: Bool = true) { self.init(frame: frame); self.cameraMode = cameraMode; self.automaticallyConfigureSession = automaticallyConfigureSession }
  public required init?(coder: NSCoder) { super.init(coder: coder); start() }
  private func start() {
    eye.camera = SCNCamera(); eye.camera!.fieldOfView = 60; eye.camera!.zNear = 0.01; eye.camera!.zFar = 1000; eye.simdPosition = [0, 0, 2]; scene.stage.rootNode.addChildNode(eye)
    canvas.scene = scene.stage; canvas.delegate = self; canvas.autoenablesDefaultLighting = true; canvas.antialiasingMode = .multisampling4X; canvas.isUserInteractionEnabled = false; canvas.frame = bounds; canvas.autoresizingMask = [.flexibleWidth, .flexibleHeight]; addSubview(canvas)
    scene.changed = { [weak self] in self?.look() }; scene.ear = { [weak self] in self?.cameraTransform.matrix }; surround(); look()
  }
  open override func layoutSubviews() { super.layoutSubviews(); canvas.frame = bounds }
  private func surround() {
    canvas.backgroundColor = environment.background.color ?? .black; scene.stage.background.contents = environment.background.sky?.image
    lit = nil; light()
  }
  private var lit: (EnvironmentResource?, Float)?
  /// The view's own light, or that of an entity
  private func light() {
    let own = scene.imageBasedLight, next = own.map { ($0.source.resource, $0.intensityExponent) } ?? (environment.lighting.resource, environment.lighting.intensityExponent)
    if let lit, lit.0 === next.0, lit.1 == next.1 { return }
    lit = next
    canvas.autoenablesDefaultLighting = own == nil && next.0 == nil  // surroundings are the only light there is
    scene.stage.lightingEnvironment.contents = next.0?.image ?? (own == nil ? UIColor(white: 0.5, alpha: 1) : UIColor.black); scene.stage.lightingEnvironment.intensity = CGFloat(exp2(next.1))
  }
  /// The first camera that is on, and whether frames have to go on
  func look() {
    var found: Entity?; for one in scene.anchors { one.walk { if found == nil, $0.node.camera != nil, $0.isEnabledInHierarchy { found = $0 } } }
    light(); let next = found?.node ?? eye; if canvas.pointOfView !== next { canvas.pointOfView = next }; if canvas.rendersContinuously != scene.busy { canvas.rendersContinuously = scene.busy }; if scene.busy, !canvas.isPlaying { canvas.isPlaying = true } else if !scene.busy, canvas.isPlaying { canvas.isPlaying = false }
  }
  private var last: TimeInterval?
  public func renderer(_ renderer: any SCNSceneRenderer, updateAtTime time: TimeInterval) { let step = last.map { min(max(time - $0, 0), 0.1) } ?? 0; last = time; follow(); scene.update(step); look() }
  public func renderer(_ renderer: any SCNSceneRenderer, didSimulatePhysicsAtTime time: TimeInterval) {}
  /// What is anchored to the camera goes with it.
  private func follow() { for one in scene.anchors { if case .camera = one.anchoring.target { one.transform = cameraTransform } } }

  public var cameraTransform: Transform { get { Transform(matrix: (canvas.pointOfView ?? eye).presentation.simdWorldTransform) } set { eye.simdTransform = newValue.matrix } }
  public func ray(through p: CGPoint) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? {
    guard bounds.width > 0, bounds.height > 0 else { return nil }; layoutIfNeeded(); let a = SIMD3<Float>(canvas.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), 0))), b = SIMD3<Float>(canvas.unprojectPoint(SCNVector3(Float(p.x), Float(p.y), 0.9))); return (a, simd_normalize(b - a))
  }
  public func project(_ p: SIMD3<Float>) -> CGPoint? { layoutIfNeeded(); let q = canvas.projectPoint(SCNVector3(p)); return q.z > 1 || !q.x.isFinite ? nil : CGPoint(x: CGFloat(q.x), y: CGFloat(q.y)) }
  /// Where the ray through a point meets the xz plane of `plane`
  public func unproject(_ p: CGPoint, ontoPlane plane: float4x4, relativeToCamera: Bool = false) -> SIMD3<Float>? {
    guard let r = ray(through: p) else { return nil }; let m = relativeToCamera ? cameraTransform.matrix * plane : plane, n = m.direction([0, 1, 0]), d = simd_dot(n, r.direction); guard abs(d) > 1e-6 else { return nil }; let t = simd_dot(n, m.place - r.origin) / d; return t < 0 ? nil : r.origin + r.direction * t
  }
  public func unproject(_ p: CGPoint, viewport: CGRect) -> SIMD3<Float>? { ray(through: CGPoint(x: p.x - viewport.minX, y: p.y - viewport.minY)).map { $0.origin + $0.direction } }

  public func hitTest(_ p: CGPoint, query: CollisionCastQueryType = .all, mask: CollisionGroup = .all) -> [CollisionCastHit] { ray(through: p).map { scene.raycast(origin: $0.origin, direction: $0.direction, length: 10_000, query: query, mask: mask) } ?? [] }
  public func entities(at p: CGPoint) -> [Entity] { hitTest(p).map(\.entity) }
  public func entity(at p: CGPoint) -> Entity? { hitTest(p, query: .nearest).first?.entity }
  /// Nothing real is seen, so no plane is hit.
  public func raycast(from p: CGPoint, allowing: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment) -> [ARRaycastResult] { [] }
  public func _picture() -> UIImage { look(); return canvas.snapshot() }
  public func snapshot(saveToHDR: Bool = false, completion: @escaping (UIImage?) -> Void) { let image = canvas.snapshot(); DispatchQueue.main.async { completion(image) } }

  @discardableResult public func installGestures(_ which: EntityGestures = .all, for entity: any HasCollision) -> [any EntityGestureRecognizer] {
    var all: [any EntityGestureRecognizer] = []
    if which.contains(.translation) { all.append(EntityTranslationGestureRecognizer(self, entity)) }; if which.contains(.rotation) { all.append(EntityRotationGestureRecognizer(self, entity)) }; if which.contains(.scale) { all.append(EntityScaleGestureRecognizer(self, entity)) }
    for one in all { addGestureRecognizer(one); one.delegate = Together.shared }; return all
  }
}
/// The gestures of one entity work at the same time, and only when they begin on it.
private final class Together: NSObject, UIGestureRecognizerDelegate {
  nonisolated(unsafe) static let shared = Together()
  func gestureRecognizer(_ a: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith b: UIGestureRecognizer) -> Bool { a is any EntityGestureRecognizer && b is any EntityGestureRecognizer }
  func gestureRecognizer(_ a: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { guard let one = a as? any EntityGestureRecognizer, let view = a.view as? ARView else { return true }; return view.entity(at: touch.location(in: view)).map { var up: Entity? = $0; while let e = up { if e === one.entity { return true }; up = e.parent }; return false } ?? false }
}
public protocol EntityGestureRecognizer: UIGestureRecognizer { var entity: (any HasCollision)? { get } }
@preconcurrency @MainActor public final class EntityTranslationGestureRecognizer: UIPanGestureRecognizer, EntityGestureRecognizer {
  public private(set) weak var entity: (any HasCollision)?
  private weak var screen: ARView?; private var from: (SIMD3<Float>, SIMD3<Float>)?
  init(_ view: ARView, _ entity: any HasCollision) { screen = view; self.entity = entity; super.init(target: nil, action: nil); addTarget(self, action: #selector(moved)) }
  @objc private func moved(_ g: UIPanGestureRecognizer) {
    guard let screen, let entity else { return }; let base = Transform(translation: entity.position(relativeTo: nil)).matrix; if state == .began { from = nil }; if from == nil { from = screen.unproject(location(in: screen), ontoPlane: base).map { ($0, entity.position(relativeTo: nil)) }; return }
    if let from, let now = screen.unproject(location(in: screen), ontoPlane: Transform(translation: from.1).matrix) { entity.setPosition(from.1 + now - from.0, relativeTo: nil) }; if state == .ended || state == .cancelled { from = nil }
  }
  public func translation(in other: Entity?) -> SIMD3<Float>? { guard let from, let entity else { return nil }; let d = entity.position(relativeTo: nil) - from.1; return other?.transformMatrix(relativeTo: nil).inverse.direction(d) ?? d }
}
@preconcurrency @MainActor public final class EntityRotationGestureRecognizer: UIRotationGestureRecognizer, EntityGestureRecognizer {
  public private(set) weak var entity: (any HasCollision)?
  init(_ view: ARView, _ entity: any HasCollision) { self.entity = entity; super.init(target: nil, action: nil); addTarget(self, action: #selector(turned)) }
  @objc private func turned(_ g: UIRotationGestureRecognizer) { guard let entity else { return }; entity.orientation = simd_quatf(angle: -Float(rotation), axis: [0, 1, 0]) * entity.orientation; rotation = 0 }
}
@preconcurrency @MainActor public final class EntityScaleGestureRecognizer: UIPinchGestureRecognizer, EntityGestureRecognizer {
  public private(set) weak var entity: (any HasCollision)?
  init(_ view: ARView, _ entity: any HasCollision) { self.entity = entity; super.init(target: nil, action: nil); addTarget(self, action: #selector(pinched)) }
  @objc private func pinched(_ g: UIPinchGestureRecognizer) { guard let entity else { return }; entity.scale *= Float(scale); scale = 1 }
}

/// Light and sky from a picture of everything around
@preconcurrency @MainActor public final class EnvironmentResource: @unchecked Sendable {
  let image: CGImage
  init(_ image: CGImage) { self.image = image }
  public static func load(named name: String, in bundle: Bundle? = nil) throws -> EnvironmentResource { .init(try TextureResource.load(named: name, in: bundle).image) }
  public static func generate(fromEquirectangular image: CGImage, withName name: String? = nil) throws -> EnvironmentResource { .init(image) }
  public convenience init(named name: String, in bundle: Bundle? = nil) async throws { self.init(try TextureResource.load(named: name, in: bundle).image) }
  public convenience init(equirectangular image: CGImage, withName name: String? = nil) async throws { self.init(image) }
}

// MARK: SwiftUI
public struct RealityViewCamera: Hashable, Sendable { let name: String; public static let virtual = Self(name: "virtual"), spatialTracking = Self(name: "spatialTracking"), worldTracking = Self(name: "worldTracking") }
public struct RealityViewEnvironment: @unchecked Sendable { let sky: EnvironmentResource?; public static let `default` = Self(sky: nil); public static func skybox(_ r: EnvironmentResource) -> Self { .init(sky: r) } }
public struct RealityViewEntityCollection: RandomAccessCollection {
  let root: Entity
  public var startIndex: Int { 0 }
  public var endIndex: Int { root.children.count }
  public subscript(i: Int) -> Entity { root.children[i] }
  public func append(_ e: Entity) { root.addChild(e) }
  public func append<S: Sequence>(contentsOf all: S) where S.Element: Entity { all.forEach { root.addChild($0) } }
  public func remove(_ e: Entity) { root.removeChild(e) }
  public func removeAll() { root.children.removeAll() }
}
public protocol RealityViewContentProtocol { var entities: RealityViewEntityCollection { get }; func add(_ entity: Entity); func remove(_ entity: Entity) }
public struct RealityViewCameraContent: RealityViewContentProtocol {
  let view: ARView, root: AnchorEntity
  public var entities: RealityViewEntityCollection { get { .init(root: root) } nonmutating set {} }
  public var camera = RealityViewCamera.virtual
  public var environment = RealityViewEnvironment.default { didSet { if let sky = environment.sky { view.environment.background = .skybox(sky); view.environment.lighting.resource = sky } } }
  public var cameraTarget: Entity?
  public func add(_ entity: Entity) { root.addChild(entity) }
  public func remove(_ entity: Entity) { root.removeChild(entity) }
  public func subscribe<E: Event>(to kind: E.Type, on source: (any EventSource)? = nil, componentType: (any Component.Type)? = nil, _ tell: @escaping (E) -> Void) -> EventSubscription { view.scene.listen(kind, source, componentType, tell) }
  public func project(vector p: SIMD3<Float>, from e: Entity? = nil, to space: some CoordinateSpaceProtocol = .local) -> CGPoint? { view.project(e?.convert(position: p, to: nil) ?? p) }
  @_disfavoredOverload public func ray(through p: CGPoint, in space: some CoordinateSpaceProtocol = .local, to e: Entity? = nil) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? { view.ray(through: p) }
  public func entity(at p: CGPoint, in space: some CoordinateSpaceProtocol = .local, query: CollisionCastQueryType = .nearest, mask: CollisionGroup = .all) -> Entity? { view.hitTest(p, query: query, mask: mask).first?.entity }
  public func hitTest(point p: CGPoint, in space: some CoordinateSpaceProtocol = .local, query: CollisionCastQueryType = .nearest, mask: CollisionGroup = .all) -> [CollisionCastHit] { view.hitTest(p, query: query, mask: mask) }
}
public typealias RealityViewContent = RealityViewCameraContent
extension RealityViewCameraContent: RealityCoordinateSpaceProjecting {
  private func into(_ space: some RealityCoordinateSpace) -> float4x4 { space is CameraRealityCoordinateSpace ? view.cameraTransform.matrix.inverse : matrix_identity_float4x4 }
  public func ray(through p: CGPoint, in space: some CoordinateSpaceProtocol, to target: some RealityCoordinateSpace) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? {
    view.ray(through: p).map { let m = into(target); return (m.point($0.origin), simd_normalize(m.direction($0.direction))) }
  }
  public func unproject(_ p: CGPoint, from space: some CoordinateSpaceProtocol, to target: some RealityCoordinateSpace, ontoPlane plane: float4x4) -> SIMD3<Float>? { view.unproject(p, ontoPlane: plane).map { into(target).point($0) } }
  public func project(point p: SIMD3<Float>, to space: some CoordinateSpaceProtocol) -> CGPoint? { view.project(p) }
  public func entities(at p: CGPoint, in space: some CoordinateSpaceProtocol) -> [Entity] { view.entities(at: p) }
}
@preconcurrency @MainActor public struct RealityViewDefaultPlaceholder: SwiftUI.View { public init() {}; public var body: some SwiftUI.View { Color.clear } }

/// `.realityViewCameraControls`: what a drag does to the camera
public struct CameraControls: Hashable, Sendable { let name: String; public static let none = Self(name: "none"), orbit = Self(name: "orbit"), dolly = Self(name: "dolly"), pan = Self(name: "pan"), tilt = Self(name: "tilt") }
private struct ControlsKey: EnvironmentKey { static let defaultValue = CameraControls.none }
extension EnvironmentValues { public var realityViewCameraControls: CameraControls { get { self[ControlsKey.self] } set { self[ControlsKey.self] = newValue } } }
extension SwiftUI.View { public func realityViewCameraControls(_ c: CameraControls) -> some SwiftUI.View { environment(\.realityViewCameraControls, c) } }

/// The view that was touched last, for the gestures on entities
final class RealityHost: ARView {
  nonisolated(unsafe) static weak var touched: RealityHost?
  let root = AnchorEntity(); var hit: Entity?, place = CGPoint.zero, controls = CameraControls.none, spin = SIMD2<Float>.zero, far: Float = 2, old = CGPoint.zero
  override func hitTest(_ p: CGPoint, with event: UIEvent?) -> UIView? { let found = super.hitTest(p, with: event); if found != nil { Self.touched = self; place = p; hit = hitTest(p, query: .all).first { $0.entity.accepts }?.entity }; return found }
  @objc func dragged(_ g: UIPanGestureRecognizer) {
    let t = g.translation(in: self); if g.state == .began { old = .zero }; let d = SIMD2(Float(t.x - old.x), Float(t.y - old.y)) * 0.01; old = t
    switch controls.name { case "orbit": spin.x -= d.x; spin.y = min(max(spin.y - d.y, -1.5), 1.5); aim(); case "dolly": far = min(max(far + d.y, 0.1), 100); aim(); case "pan": var m = cameraTransform; m.translation -= m.rotation.act([d.x, -d.y, 0]) * 0.3; cameraTransform = m; case "tilt": var m = cameraTransform; m.rotation = m.rotation * simd_quatf(angle: d.y * 0.5, axis: [1, 0, 0]); cameraTransform = m; default: break }
  }
  private func aim() { let q = simd_quatf(angle: spin.x, axis: [0, 1, 0]) * simd_quatf(angle: spin.y, axis: [1, 0, 0]); cameraTransform = Transform(rotation: q, translation: q.act([0, 0, far])) }
}
extension Entity {
  /// Entities take touches with an InputTargetComponent, of their own or of a parent.
  var accepts: Bool { var up: Entity? = self; while let e = up { if let c = e.components[InputTargetComponent.self] { return c.isEnabled }; up = e.parent }; return false }
}
public struct InputTargetComponent: Component { public struct InputType: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let direct = Self(rawValue: 1), indirect = Self(rawValue: 2), all: Self = [.direct, .indirect] }; public var allowedInputTypes: InputType, isEnabled = true; public init(allowedInputTypes: InputType = .all) { self.allowedInputTypes = allowedInputTypes } }

@preconcurrency @MainActor public struct RealityView<Content: SwiftUI.View>: SwiftUI.View {
  public typealias MakeClosure = (inout RealityViewCameraContent) async -> Void
  private let make: MakeClosure, update: ((inout RealityViewCameraContent) -> Void)?, placeholder: Content
  @State private var ready = false
  public init(make: @escaping MakeClosure, update: ((inout RealityViewCameraContent) -> Void)? = nil) where Content == RealityViewDefaultPlaceholder { self.make = make; self.update = update; placeholder = .init() }
  public init(make: @escaping MakeClosure, update: ((inout RealityViewCameraContent) -> Void)? = nil, @ViewBuilder placeholder: () -> Content) { self.make = make; self.update = update; self.placeholder = placeholder() }
  public var body: some SwiftUI.View { RealityPane(make: make, update: update, ready: $ready).overlay { if !ready { placeholder } } }
}
private struct RealityPane: UIViewRepresentable {
  let make: (inout RealityViewCameraContent) async -> Void, update: ((inout RealityViewCameraContent) -> Void)?; @Binding var ready: Bool
  final class Keeper { var content: RealityViewCameraContent? }
  func makeCoordinator() -> Keeper { Keeper() }
  func makeUIView(context: Context) -> RealityHost {
    let v = RealityHost(frame: .zero); v.backgroundColor = .clear; v.environment.background = .color(.clear); v.scene.addAnchor(v.root); v.addGestureRecognizer(UIPanGestureRecognizer(target: v, action: #selector(RealityHost.dragged))); let keeper = context.coordinator
    Task { @MainActor in var c = RealityViewCameraContent(view: v, root: v.root); await make(&c); keeper.content = c; ready = true; update?(&c); keeper.content = c }; return v
  }
  func updateUIView(_ v: RealityHost, context: Context) { v.controls = context.environment.realityViewCameraControls; v.gestureRecognizers?.first?.isEnabled = v.controls != .none; if var c = context.coordinator.content { update?(&c); context.coordinator.content = c } }
}

// MARK: Gestures on entities
/// What a gesture gives, with the entity that it began on
@dynamicMemberLookup public struct EntityTargetValue<Value> {
  public let gestureValue: Value, entity: Entity
  public subscript<T>(dynamicMember path: KeyPath<Value, T>) -> T { gestureValue[keyPath: path] }
  /// A point of the view, on the plane through the entity that faces the camera
  public func convert(_ p: CGPoint, from space: some CoordinateSpaceProtocol, to other: Entity?) -> SIMD3<Float> {
    guard let v = RealityHost.touched, let r = v.ray(through: p) else { return .zero }; let n = v.cameraTransform.rotation.act([0, 0, -1]), t = simd_dot(n, entity.position(relativeTo: nil) - r.origin) / max(simd_dot(n, r.direction), 1e-6), w = r.origin + r.direction * t; return other?.convert(position: w, from: nil) ?? w
  }
}
public struct _TargetedGesture<Base: Gesture> {
  let base: Base, fits: (Entity) -> Bool
  private func aim(_ v: Base.Value) -> EntityTargetValue<Base.Value>? { guard var e = RealityHost.touched?.hit else { return nil }; while !fits(e) { guard let up = e.parent else { return nil }; e = up }; return EntityTargetValue(gestureValue: v, entity: e) }
  public func onEnded(_ action: @escaping (EntityTargetValue<Base.Value>) -> Void) -> some Gesture { base.onEnded { v in if let one = aim(v) { action(one) } } }
}
extension _TargetedGesture where Base.Value: Equatable {
  public func onChanged(_ action: @escaping (EntityTargetValue<Base.Value>) -> Void) -> _TargetedGesture<_GestureStep<Base>> { .init(base: base.onChanged { v in if let one = aim(v) { action(one) } }, fits: fits) }
}
extension Gesture {
  public func targetedToAnyEntity() -> _TargetedGesture<Self> { .init(base: self) { _ in true } }
  public func targetedToEntity(_ entity: Entity) -> _TargetedGesture<Self> { .init(base: self) { $0 === entity } }
  public func targetedToEntity(where query: QueryPredicate<Entity>) -> _TargetedGesture<Self> { .init(base: self) { query.test($0) } }
}
