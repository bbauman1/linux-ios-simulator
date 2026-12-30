// The rest of RealityKit's names, as Apple's public documentation lists them. Nothing here does anything: sensors, headsets,
// sound in space, skeletons and captures. The other files hold what works.
@_exported import Foundation
@_exported import UIKit
@_exported import SwiftUI
@_exported import CoreGraphics
import CoreVideo
import CoreMedia
import CoreAudioTypes
import AVFoundation
import Metal
import UniformTypeIdentifiers
@_exported import simd
import ImageIO
import Accessibility
import AppIntents
import Spatial
import ARKit
import GameController

func _missing<T>(_ what: String = #function) -> T { fatalError("RealityKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension Entity {
  public static func loadBodyTracked(named: String, in b: Bundle?) throws -> BodyTrackedEntity { throw _unavailable() }
  public static func loadBodyTracked(contentsOf: URL, withName: String?) throws -> BodyTrackedEntity { throw _unavailable() }
  public static func animate(_ a: Animation, body: @escaping () -> Void, completion: (() -> Void)?) { completion?() }
  public func moveCharacter(by: SIMD3<Float>, deltaTime: Float, relativeTo: Entity?, collisionHandler: ((CharacterControllerComponent.Collision) -> Void)?) -> CharacterControllerComponent.CollisionFlags { [] }
  public func teleportCharacter(to: SIMD3<Float>, relativeTo: Entity?) {  }
  public func playAudio(_ a: AudioResource) -> AudioPlaybackController { _missing("playAudio") }
  public func prepareAudio(_ a: AudioResource) -> AudioPlaybackController { _missing("prepareAudio") }
  public func stopAllAudio() {  }
  public func attach(_ a: GeometricPin?, to: GeometricPin) {  }
  public func applyTapForBehaviors() -> Bool { false }
  public func playAudio(_ a: AudioResource, at: AVAudioTime) throws -> AudioPlaybackController { throw _unavailable() }
}
public protocol Resource {
}
public struct ReferenceComponent: @unchecked Sendable {
  public var loadingPolicy: ReferenceComponent.LoadingPolicy = .immediate
  public var reference: Entity? = nil
  public var state: ReferenceComponent.ReferenceState = .loaded
  public init(named: String, at: String, loadingPolicy: ReferenceComponent.LoadingPolicy) { self.loadingPolicy = loadingPolicy }
  public init(named: String, in b: Bundle, loadingPolicy: ReferenceComponent.LoadingPolicy) { self.loadingPolicy = loadingPolicy }
  public init(named: String, loadingPolicy: ReferenceComponent.LoadingPolicy) { self.loadingPolicy = loadingPolicy }
  init() {}
  public static func releaseReference(at: Entity) throws { throw _unavailable() }
}
extension ReferenceComponent { public enum LoadingPolicy: Sendable {
  case immediate
  case onDemand
} }
extension ReferenceComponent { public enum ReferenceState: Sendable {
  case loaded
  case loading
  case notLoaded
} }
extension Entity { public struct ConfigurationCatalog: @unchecked Sendable {
  public var configurationSets: [String : Entity.ConfigurationCatalog.ConfigurationSet] = [:]
  public init(from: URL) async throws {  }
  public init(configurationSets: [Entity.ConfigurationCatalog.ConfigurationSet], combinations: [Entity.ConfigurationCatalog.ConfigurationCombination]) throws {  }
  public init(configurationSets: [String : Entity.ConfigurationCatalog.ConfigurationSet], combinations: [Entity.ConfigurationCatalog.ConfigurationCombination]) throws { self.configurationSets = configurationSets }
  init() {}
  public func write(to: URL) async throws { throw _unavailable() }
  public func write(to: URL, options: Entity.WriteOptions) async throws { throw _unavailable() }
} }
extension Entity.ConfigurationCatalog { public struct Configuration: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public init(id: String) { self.id = id }
  init() {}
} }
extension Entity.ConfigurationCatalog { public struct ConfigurationSet: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public var configurations: [String : Entity.ConfigurationCatalog.Configuration] = [:]
  private var _defaultConfiguration: Entity.ConfigurationCatalog.Configuration?; public var defaultConfiguration: Entity.ConfigurationCatalog.Configuration { get { _defaultConfiguration ?? _missing() } set { _defaultConfiguration = newValue } }
  public init(id: String, configurations: [Entity.ConfigurationCatalog.Configuration], defaultConfigurationId: String?) throws { self.id = id }
  public init(id: String, configurations: [String : Entity.ConfigurationCatalog.Configuration], defaultConfigurationId: String?) throws { self.id = id; self.configurations = configurations }
  init() {}
} }
extension Entity.ConfigurationCatalog { public struct ConfigurationCombination: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var configurationSpecifications: [String : String] = [:]
  public init(entity: Entity, configurationSpecifications: [String : String]) { self.entity = entity; self.configurationSpecifications = configurationSpecifications }
  init() {}
} }
extension HasTransform {
  public func align(_ a: GeometricPin, to: GeometricPin) -> float4x4? { nil }
}
extension Entity { public enum CoordinateSpaceReference: Sendable {
  case immersiveSpace
  case scene
} }
extension Entity.ChildCollection { public struct IndexingIterator: @unchecked Sendable {
  init() {}
} }
public struct SynchronizationComponent: Equatable, @unchecked Sendable {
  public var identifier: UInt64 = 0
  public var isOwner: Bool = false
  public var ownershipTransferMode: SynchronizationComponent.OwnershipTransferMode = .autoAccept
  public init() {  }
}
extension SynchronizationComponent { public enum OwnershipTransferCompletionResult: Sendable {
  case granted
  case timedOut
} }
extension SynchronizationComponent { public enum OwnershipTransferMode: Sendable {
  case autoAccept
  case manual
} }
extension Entity { public struct Observable: @unchecked Sendable {
  private var _children: Entity.ChildCollection?; public var children: Entity.ChildCollection { get { _children ?? _missing() } set { _children = newValue } }
  private var _components: Entity.Observable.Components?; public var components: Entity.Observable.Components { get { _components ?? _missing() } set { _components = newValue } }
  public var isEnabled: Bool = false
  public var name: String = ""
  private var _orientation: simd_quatf?; public var orientation: simd_quatf { get { _orientation ?? _missing() } set { _orientation = newValue } }
  public var position: SIMD3<Float> = .zero
  public var scale: SIMD3<Float> = .zero
  private var _transform: Transform?; public var transform: Transform { get { _transform ?? _missing() } set { _transform = newValue } }
  init() {}
} }
extension Entity.Observable { public struct Components: @unchecked Sendable {
  init() {}
} }
extension Entity { public struct WriteOptions: @unchecked Sendable {
  public static var preferFastExport: Entity.WriteOptions { _missing() }
  init() {}
  public static func preferSmallTextureFiles(quality: Entity.WriteOptions.TextureQuality) -> Entity.WriteOptions { _missing("preferSmallTextureFiles") }
} }
extension Entity.WriteOptions { public struct TextureQuality: @unchecked Sendable {
  public static var standard: Entity.WriteOptions.TextureQuality { _missing() }
  public static var medium: Entity.WriteOptions.TextureQuality { _missing() }
  public static var low: Entity.WriteOptions.TextureQuality { _missing() }
  init() {}
} }
public struct RealityViewLayoutOption: @unchecked Sendable {
  public static var centered: RealityViewLayoutOption { _missing() }
  public static var fixedSize: RealityViewLayoutOption { _missing() }
  public static var flexible: RealityViewLayoutOption { _missing() }
  init() {}
}
public protocol EntityCollection {
  func append(_ a: Entity)
  func append<S>(contentsOf: S)
  func insert(_ a: Entity, beforeIndex: Int)
  func insert<S>(contentsOf: S, beforeIndex: Int)
  func remove(_ a: Entity)
  func remove(at: Int)
  func removeAll()
  func removeAll(where a: @escaping (Entity) throws -> Bool) rethrows
  func replaceAll<S>(_ a: S)
}
public struct Model3D: @unchecked Sendable {
  public init(named: String, bundle: Bundle?) {  }
  public init<Model, Placeholder>(named: String, bundle: Bundle?, content: @escaping (ResolvedModel3D) -> Model, placeholder: @escaping () -> Placeholder) {  }
  public init(url: URL) {  }
  public init<Model, Placeholder>(url: URL, content: @escaping (ResolvedModel3D) -> Model, placeholder: @escaping () -> Placeholder) {  }
  public init(asset: Model3DAsset) {  }
  public init<Model>(asset: Model3DAsset, content: @escaping (ResolvedModel3D) -> Model) {  }
  public init(from: Entity.ConfigurationCatalog, configurations: [String : String]?) {  }
  public init<Model, Placeholder>(from: Entity.ConfigurationCatalog, configurations: [String : String]?, content: @escaping (ResolvedModel3D) -> Model, placeholder: @escaping () -> Placeholder) {  }
  init() {}
}
public enum Model3DPhase: Sendable {
  case empty
  case success(ResolvedModel3D)
  case failure(any Error)
  public var model: ResolvedModel3D? { nil }
  public var error: (any Error)? { nil }
}
public struct ResolvedModel3D: @unchecked Sendable {
  init() {}
  public func resizable(_ a: Bool) -> ResolvedModel3D { _missing("resizable") }
}
public struct Model3DPlaceholderContent: @unchecked Sendable {
  init() {}
}
open class Model3DAsset: NSObject, @unchecked Sendable {
  open var animationPlaybackController: AnimationPlaybackController? = nil
  open var availableAnimations: [Model3DAsset.EntityAnimation] = []
  open var selectedAnimation: Model3DAsset.EntityAnimation? = nil
  public convenience init(named: String, in b: Bundle?) async throws { self.init() }
  public convenience init(url: URL) async throws { self.init() }
}
extension Model3DAsset { public struct EntityAnimation: @unchecked Sendable {
  public var path: String = ""
  init() {}
} }
open class RealityRenderer: NSObject, @unchecked Sendable {
  open var activeCamera: Entity? = nil
  open var audioListener: Entity? = nil
  private var _cameraSettings: RealityRenderer.CameraSettings?; open var cameraSettings: RealityRenderer.CameraSettings { get { _cameraSettings ?? _missing() } set { _cameraSettings = newValue } }
  private var _entities: RealityRenderer.EntityCollection?; open var entities: RealityRenderer.EntityCollection { get { _entities ?? _missing() } set { _entities = newValue } }
  open var extendedDynamicRangeHeadroom: Float = 0
  open var extendedDynamicRangeOutput: Bool = false
  private var _lighting: RealityRenderer.ImageBasedLight?; open var lighting: RealityRenderer.ImageBasedLight { get { _lighting ?? _missing() } set { _lighting = newValue } }
  @discardableResult open func subscribe<E>(to: E.Type, on: (any EventSource)?, componentType: (any Component.Type)?, _ d: @escaping (E) -> Void) -> EventSubscription { _missing("subscribe") }
  open func update(_ a: TimeInterval) throws { throw _unavailable() }
  open func updateAndRender(deltaTime: TimeInterval, cameraOutput: RealityRenderer.CameraOutput, whenScheduled: ((RealityRenderer) -> Void)?, onComplete: ((RealityRenderer) -> Void)?, actionsBeforeRender: [RealityRenderer.MetalEventAction], actionsAfterRender: [RealityRenderer.MetalEventAction]) throws { throw _unavailable() }
}
extension RealityRenderer { public struct CameraOutput: @unchecked Sendable {
  public var colorTextures: [any MTLTexture] = []
  public var viewports: [RealityRenderer.CameraOutput.RelativeViewport] = []
  public init(_ a: RealityRenderer.CameraOutput.Descriptor) throws {  }
  init() {}
} }
extension RealityRenderer.CameraOutput { public struct Descriptor: @unchecked Sendable {
  public var colorTextures: [any MTLTexture] = []
  public var viewports: [RealityRenderer.CameraOutput.RelativeViewport] = []
  init() {}
  public static func singleProjection(colorTexture: any MTLTexture) -> RealityRenderer.CameraOutput.Descriptor { _missing("singleProjection") }
} }
extension RealityRenderer.CameraOutput { public struct RelativeViewport: @unchecked Sendable {
  public var height: Double = 0
  public var originX: Double = 0
  public var originY: Double = 0
  public var width: Double = 0
  public init(originX: Double, originY: Double, width: Double, height: Double) { self.originX = originX; self.originY = originY; self.width = width; self.height = height }
  init() {}
} }
extension RealityRenderer { public struct CameraSettings: @unchecked Sendable {
  public var antialiasing: AntialiasingMode = .none
  private var _colorBackground: RealityRenderer.CameraSettings.ColorBackground?; public var colorBackground: RealityRenderer.CameraSettings.ColorBackground { get { _colorBackground ?? _missing() } set { _colorBackground = newValue } }
  public var isToneMappingEnabled: Bool = false
  init() {}
} }
extension RealityRenderer.CameraSettings { public struct ColorBackground: @unchecked Sendable {
  init() {}
  public static func color(_ a: CGColor) -> RealityRenderer.CameraSettings.ColorBackground { _missing("color") }
  public static func outputTexture() -> RealityRenderer.CameraSettings.ColorBackground { _missing("outputTexture") }
} }
extension RealityRenderer { public struct EntityCollection: @unchecked Sendable {
  init() {}
} }
extension RealityRenderer { public struct ImageBasedLight: @unchecked Sendable {
  public var intensityExponent: Float = 0
  public var resource: EnvironmentResource? = nil
  init() {}
} }
extension RealityRenderer { public struct MetalEventAction: @unchecked Sendable {
  public var value: UInt64 = 0
  init() {}
} }
public struct RealityViewAttachmentBuilderContent: @unchecked Sendable {
  init() {}
}
public struct Attachment: Identifiable, @unchecked Sendable {
  private var _id: AnyHashable?; public var id: AnyHashable { get { _id ?? _missing() } set { _id = newValue } }
  init() {}
}
public struct RealityViewAttachments: @unchecked Sendable {
  init() {}
  public func entity(for a: some Hashable) -> ViewAttachmentEntity? { nil }
}
open class ViewAttachmentEntity: NSObject, @unchecked Sendable {
  private var _attachment: ViewAttachmentComponent?; open var attachment: ViewAttachmentComponent { get { _attachment ?? _missing() } set { _attachment = newValue } }
}
public struct ViewAttachmentComponent: Identifiable, @unchecked Sendable {
  private var _bounds: BoundingBox?; public var bounds: BoundingBox { get { _bounds ?? _missing() } set { _bounds = newValue } }
  private var _id: AnyHashable?; public var id: AnyHashable { get { _id ?? _missing() } set { _id = newValue } }
  public init<Content>(rootView: Content) {  }
  init() {}
}
public struct PresentationComponent: @unchecked Sendable {
  public var isPresented: Bool = false
  public init<Content>(configuration: PresentationComponent.Configuration, content: Content) {  }
  public init<Content>(isPresented: Binding<Bool>, configuration: PresentationComponent.Configuration, content: Content) {  }
  init() {}
}
extension PresentationComponent { public struct Configuration: @unchecked Sendable {
  init() {}
  public static func popover(arrowEdge: Edge?) -> PresentationComponent.Configuration { _missing("popover") }
} }
public struct TextComponent: @unchecked Sendable {
  public var backgroundColor: CGColor? = nil
  public var cornerRadius: Float = 0
  public var size: CGSize = .zero
  public var text: AttributedString? = nil
  public init() {  }
}
public struct RealityViewRenderingEffects: @unchecked Sendable {
  public var antialiasing: AntialiasingMode = .none
  private var _cameraGrain: RealityViewRenderingEffectMode?; public var cameraGrain: RealityViewRenderingEffectMode { get { _cameraGrain ?? _missing() } set { _cameraGrain = newValue } }
  private var _customPostProcessing: RealityViewPostProcessEffect?; public var customPostProcessing: RealityViewPostProcessEffect { get { _customPostProcessing ?? _missing() } set { _customPostProcessing = newValue } }
  private var _depthOfField: RealityViewRenderingEffectMode?; public var depthOfField: RealityViewRenderingEffectMode { get { _depthOfField ?? _missing() } set { _depthOfField = newValue } }
  private var _dynamicRange: RealityViewDynamicRange?; public var dynamicRange: RealityViewDynamicRange { get { _dynamicRange ?? _missing() } set { _dynamicRange = newValue } }
  private var _motionBlur: RealityViewRenderingEffectMode?; public var motionBlur: RealityViewRenderingEffectMode { get { _motionBlur ?? _missing() } set { _motionBlur = newValue } }
  init() {}
}
public struct RealityViewRenderingEffectMode: @unchecked Sendable {
  public static var `default`: RealityViewRenderingEffectMode { _missing() }
  public static var enabled: RealityViewRenderingEffectMode { _missing() }
  public static var disabled: RealityViewRenderingEffectMode { _missing() }
  init() {}
}
public struct RealityViewDynamicRange: @unchecked Sendable {
  public static var `default`: RealityViewDynamicRange { _missing() }
  public static var standard: RealityViewDynamicRange { _missing() }
  init() {}
}
public enum AntialiasingMode: Sendable {
  case multisample4X
  case none
}
public struct RealityViewPostProcessEffect: @unchecked Sendable {
  public static var none: RealityViewPostProcessEffect { _missing() }
  init() {}
  public static func effect(_ a: some PostProcessEffect) -> RealityViewPostProcessEffect { _missing("effect") }
}
public struct PostProcessEffectContext: @unchecked Sendable {
  private var _device: (any MTLDevice)?; public var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  private var _projection: float4x4?; public var projection: float4x4 { get { _projection ?? _missing() } set { _projection = newValue } }
  private var _sourceColorTexture: (any MTLTexture)?; public var sourceColorTexture: any MTLTexture { get { _sourceColorTexture ?? _missing() } set { _sourceColorTexture = newValue } }
  private var _sourceDepthTexture: (any MTLTexture)?; public var sourceDepthTexture: any MTLTexture { get { _sourceDepthTexture ?? _missing() } set { _sourceDepthTexture = newValue } }
  private var _targetColorTexture: (any MTLTexture)?; public var targetColorTexture: any MTLTexture { get { _targetColorTexture ?? _missing() } set { _targetColorTexture = newValue } }
  public var time: TimeInterval = 0
  init() {}
}
extension ARView.Environment { public enum Reverb: Sendable {
  case noReverb
  case preset(ARView.Environment.Reverb.Preset)
  public static var automatic: ARView.Environment.Reverb { .noReverb }
} }
extension ARView.Environment.Reverb { public enum Preset: Sendable {
  case cathedral
  case largeHall
  case largeRoom
  case mediumHall
  case mediumRoom
  case smallRoom
} }
extension ARView.RenderOptions {
  public static var disableFaceOcclusions: ARView.RenderOptions { .init(rawValue: 1 << 20) }
  public static var disableAutomaticLighting: ARView.RenderOptions { .init(rawValue: 1 << 21) }
}
public struct BloomComponent: @unchecked Sendable {
  private var _scope: BloomComponent.BloomScope?; public var scope: BloomComponent.BloomScope { get { _scope ?? _missing() } set { _scope = newValue } }
  public init() {  }
  public init(scope: BloomComponent.BloomScope) { self.scope = scope }
}
extension BloomComponent { public struct BloomScope: @unchecked Sendable {
  public static var hierarchical: BloomComponent.BloomScope { _missing() }
  public static var unbounded: BloomComponent.BloomScope { _missing() }
  init() {}
} }
public struct BloomOptionsComponent: @unchecked Sendable {
  public var strength: Float = 0
  public var threshold: Float = 0
  public var blurRadius: Float = 0
  public init() {  }
}
public struct ToneMappingComponent: @unchecked Sendable {
  public var exposure: Float = 0
  public var toeStrength: Float = 0
  public var toeLength: Float = 0
  public var shoulderStrength: Float = 0
  public var shoulderLength: Float = 0
  public var shoulderAngle: Float = 0
  public init(exposure: Float, toeStrength: Float, toeLength: Float, shoulderStrength: Float, shoulderLength: Float, shoulderAngle: Float) { self.exposure = exposure; self.toeStrength = toeStrength; self.toeLength = toeLength; self.shoulderStrength = shoulderStrength; self.shoulderLength = shoulderLength; self.shoulderAngle = shoulderAngle }
  init() {}
}
extension ARView { public struct PostProcessContext: @unchecked Sendable {
  private var _commandBuffer: (any MTLCommandBuffer)?; public var commandBuffer: any MTLCommandBuffer { get { _commandBuffer ?? _missing() } set { _commandBuffer = newValue } }
  private var _device: (any MTLDevice)?; public var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  private var _projection: float4x4?; public var projection: float4x4 { get { _projection ?? _missing() } set { _projection = newValue } }
  private var _sourceColorTexture: (any MTLTexture)?; public var sourceColorTexture: any MTLTexture { get { _sourceColorTexture ?? _missing() } set { _sourceColorTexture = newValue } }
  private var _sourceDepthTexture: (any MTLTexture)?; public var sourceDepthTexture: any MTLTexture { get { _sourceDepthTexture ?? _missing() } set { _sourceDepthTexture = newValue } }
  private var _targetColorTexture: (any MTLTexture)?; public var targetColorTexture: any MTLTexture { get { _targetColorTexture ?? _missing() } set { _targetColorTexture = newValue } }
  public var time: TimeInterval = 0
  public init(_ a: any MTLDevice, _ b: any MTLCommandBuffer, _ c: any MTLTexture, _ d: any MTLTexture, _ e: any MTLTexture, _ f: float4x4, _ g: TimeInterval) {  }
  init() {}
} }
extension ARView { public struct RenderCallbacks: @unchecked Sendable {
  public var prepareWithDevice: ((any MTLDevice) -> Void)? = nil
  public var postProcess: ((ARView.PostProcessContext) -> Void)? = nil
  public init() {  }
} }
public protocol PostProcessEffect {
  func prepare(for a: any MTLDevice)
}
extension PostProcessEffect {
  public func prepare(for a: any MTLDevice) {  }
}
public protocol RealityCoordinateSpaceConverting {
  func convert(boundingBox: BoundingBox, from: some RealityCoordinateSpace, to: some CoordinateSpaceProtocol) -> Rect3D
  func convert(point: SIMD3<Float>, from: some RealityCoordinateSpace, to: some CoordinateSpaceProtocol) -> Point3D
  func convert(rotation: simd_quatf, from: some RealityCoordinateSpace, to: some CoordinateSpaceProtocol) -> Rotation3D
  func convert(size: SIMD3<Float>, from: some RealityCoordinateSpace, to: some CoordinateSpaceProtocol) -> Size3D
  func convert(transform: Transform, from: some RealityCoordinateSpace, to: some CoordinateSpaceProtocol) -> AffineTransform3D
  func convert(vector: SIMD3<Float>, from: some RealityCoordinateSpace, to: some CoordinateSpaceProtocol) -> Vector3D
}
public struct SceneRealityCoordinateSpace: @unchecked Sendable {
  public init() {  }
}
public struct CameraRealityCoordinateSpace: @unchecked Sendable {
  public init() {  }
}
public protocol RealityCoordinateSpace {
  static var camera: CameraRealityCoordinateSpace { get }
  static var scene: SceneRealityCoordinateSpace { get }
}
public protocol RealityCoordinateSpaceProjecting {
  func entities(at: CGPoint, in b: some CoordinateSpaceProtocol) -> [Entity]
  func entity(at: CGPoint, in b: some CoordinateSpaceProtocol) -> Entity?
  func hitTest(point: CGPoint, in b: some CoordinateSpaceProtocol, query: CollisionCastQueryType, mask: CollisionGroup) -> [CollisionCastHit]
  func project(point: SIMD3<Float>, to: some CoordinateSpaceProtocol) -> CGPoint?
  func ray(through: CGPoint, in b: some CoordinateSpaceProtocol, to: some RealityCoordinateSpace) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)?
  func unproject(_ a: CGPoint, from: some CoordinateSpaceProtocol, to: some RealityCoordinateSpace, ontoPlane: float4x4) -> SIMD3<Float>?
}
extension RealityCoordinateSpaceProjecting {
  public func entities(at: CGPoint, in b: some CoordinateSpaceProtocol) -> [Entity] { [] }
  public func entity(at: CGPoint, in b: some CoordinateSpaceProtocol) -> Entity? { nil }
  public func hitTest(point: CGPoint, in b: some CoordinateSpaceProtocol, query: CollisionCastQueryType, mask: CollisionGroup) -> [CollisionCastHit] { [] }
  public func project(point: SIMD3<Float>, to: some CoordinateSpaceProtocol) -> CGPoint? { nil }
  public func ray(through: CGPoint, in b: some CoordinateSpaceProtocol, to: some RealityCoordinateSpace) -> (origin: SIMD3<Float>, direction: SIMD3<Float>)? { nil }
  public func unproject(_ a: CGPoint, from: some CoordinateSpaceProtocol, to: some RealityCoordinateSpace, ontoPlane: float4x4) -> SIMD3<Float>? { nil }
}
public struct AttachmentContentBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock() -> EmptyAttachmentContent { _missing("buildBlock") }
  public static func buildExpression<Content>(_ a: Content) -> Content { _missing("buildExpression") }
  public static func buildIf<Content>(_ a: Content?) -> Content? { nil }
}
public protocol AttachmentContent {
  associatedtype Body
  var body: Self.Body { get }
}
public struct TuplePackAttachmentContent: @unchecked Sendable {
  init() {}
}
public struct ConditionalAttachmentContent: @unchecked Sendable {
  init() {}
}
public struct EmptyAttachmentContent: @unchecked Sendable {
  public init() {  }
}
public struct TupleAttachmentContent: @unchecked Sendable {
  init() {}
}
public struct AnyAttachmentContent: @unchecked Sendable {
  public init<Content>(_ a: Content) {  }
  init() {}
}
extension ARView {
  public func makeRaycastQuery(from: CGPoint, allowing: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment) -> ARRaycastQuery? { nil }
  @discardableResult public func trackedRaycast(from: CGPoint, allowing: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment, updateHandler: @escaping ([ARRaycastResult]) -> Void) -> ARTrackedRaycast? { nil }
  public func layout() {  }
  public func makeBackingLayer() -> CALayer { _missing("makeBackingLayer") }
  public func viewDidChangeBackingProperties() {  }
  public func viewDidMoveToSuperview() {  }
}
public struct LevelOfDetailComponent: @unchecked Sendable {
  private var _strategy: LevelOfDetailComponent.SelectionStrategy?; public var strategy: LevelOfDetailComponent.SelectionStrategy { get { _strategy ?? _missing() } set { _strategy = newValue } }
  private var _levelSelection: LevelOfDetailComponent.LevelSelection?; public var levelSelection: LevelOfDetailComponent.LevelSelection { get { _levelSelection ?? _missing() } set { _levelSelection = newValue } }
  init() {}
}
extension LevelOfDetailComponent { public struct SelectionStrategy: @unchecked Sendable {
  init() {}
  public static func screenArea(_ a: [Float]) -> LevelOfDetailComponent.SelectionStrategy { _missing("screenArea") }
  public static func cameraDistance(_ a: [Float]) -> LevelOfDetailComponent.SelectionStrategy { _missing("cameraDistance") }
  public static func resolutionMetric(switchingResolutions: [LevelOfDetailComponent.SelectionStrategy.ResolutionMetric.DirectionalSwitchingResolutions], boundingBox: BoundingBox) -> LevelOfDetailComponent.SelectionStrategy { _missing("resolutionMetric") }
} }
extension LevelOfDetailComponent.SelectionStrategy { public struct ResolutionMetric: @unchecked Sendable {
  public var switchingResolutions: [LevelOfDetailComponent.SelectionStrategy.ResolutionMetric.DirectionalSwitchingResolutions] = []
  private var _boundingBox: BoundingBox?; public var boundingBox: BoundingBox { get { _boundingBox ?? _missing() } set { _boundingBox = newValue } }
  public init(switchingResolutions: [LevelOfDetailComponent.SelectionStrategy.ResolutionMetric.DirectionalSwitchingResolutions], boundingBox: BoundingBox) { self.switchingResolutions = switchingResolutions; self.boundingBox = boundingBox }
  init() {}
} }
extension LevelOfDetailComponent.SelectionStrategy.ResolutionMetric { public struct DirectionalSwitchingResolutions: @unchecked Sendable {
  public var positiveX: Float = 0
  public var negativeX: Float = 0
  public var positiveY: Float = 0
  public var negativeY: Float = 0
  public var positiveZ: Float = 0
  public var negativeZ: Float = 0
  public init(positiveX: Float, negativeX: Float, positiveY: Float, negativeY: Float, positiveZ: Float, negativeZ: Float) { self.positiveX = positiveX; self.negativeX = negativeX; self.positiveY = positiveY; self.negativeY = negativeY; self.positiveZ = positiveZ; self.negativeZ = negativeZ }
  public init() {  }
} }
extension LevelOfDetailComponent { public struct LevelSelection: @unchecked Sendable {
  public static var automatic: LevelOfDetailComponent.LevelSelection { _missing() }
  init() {}
  public static func fixed(_ a: Int) -> LevelOfDetailComponent.LevelSelection { _missing("fixed") }
} }
extension EntityTranslationGestureRecognizer {
  public func setTranslation(_ a: SIMD3<Float>, in b: Entity?) {  }
  public func velocity(in a: Entity?) -> SIMD3<Float> { .zero }
}
// typealias ARViewBase
public struct ManipulationComponent: @unchecked Sendable {
  private var _audioConfiguration: ManipulationComponent.AudioConfiguration?; public var audioConfiguration: ManipulationComponent.AudioConfiguration { get { _audioConfiguration ?? _missing() } set { _audioConfiguration = newValue } }
  private var _dynamics: ManipulationComponent.Dynamics?; public var dynamics: ManipulationComponent.Dynamics { get { _dynamics ?? _missing() } set { _dynamics = newValue } }
  private var _releaseBehavior: ManipulationComponent.ReleaseBehavior?; public var releaseBehavior: ManipulationComponent.ReleaseBehavior { get { _releaseBehavior ?? _missing() } set { _releaseBehavior = newValue } }
  public init() {  }
  public static func configureEntity(_ a: Entity, hoverEffect: HoverEffectComponent.HoverEffect?, allowedInputTypes: InputTargetComponent.InputType?, collisionShapes: [ShapeResource]?) {  }
}
extension ManipulationComponent { public struct AudioConfiguration: @unchecked Sendable {
  public static var `default`: ManipulationComponent.AudioConfiguration { _missing() }
  public static var none: ManipulationComponent.AudioConfiguration { _missing() }
  init() {}
} }
extension ManipulationComponent { public struct Dynamics: @unchecked Sendable {
  private var _inertia: ManipulationComponent.Dynamics.Inertia?; public var inertia: ManipulationComponent.Dynamics.Inertia { get { _inertia ?? _missing() } set { _inertia = newValue } }
  private var _primaryRotationBehavior: ManipulationComponent.Dynamics.RotationBehavior?; public var primaryRotationBehavior: ManipulationComponent.Dynamics.RotationBehavior { get { _primaryRotationBehavior ?? _missing() } set { _primaryRotationBehavior = newValue } }
  private var _scalingBehavior: ManipulationComponent.Dynamics.ScalingBehavior?; public var scalingBehavior: ManipulationComponent.Dynamics.ScalingBehavior { get { _scalingBehavior ?? _missing() } set { _scalingBehavior = newValue } }
  private var _secondaryRotationBehavior: ManipulationComponent.Dynamics.RotationBehavior?; public var secondaryRotationBehavior: ManipulationComponent.Dynamics.RotationBehavior { get { _secondaryRotationBehavior ?? _missing() } set { _secondaryRotationBehavior = newValue } }
  private var _translationBehavior: ManipulationComponent.Dynamics.TranslationBehavior?; public var translationBehavior: ManipulationComponent.Dynamics.TranslationBehavior { get { _translationBehavior ?? _missing() } set { _translationBehavior = newValue } }
  public init() {  }
} }
extension ManipulationComponent.Dynamics { public struct Inertia: @unchecked Sendable {
  public static var high: ManipulationComponent.Dynamics.Inertia { _missing() }
  public static var low: ManipulationComponent.Dynamics.Inertia { _missing() }
  public static var medium: ManipulationComponent.Dynamics.Inertia { _missing() }
  public static var zero: ManipulationComponent.Dynamics.Inertia { _missing() }
  init() {}
} }
extension ManipulationComponent.Dynamics { public struct RotationBehavior: @unchecked Sendable {
  public static var none: ManipulationComponent.Dynamics.RotationBehavior { _missing() }
  public static var unconstrained: ManipulationComponent.Dynamics.RotationBehavior { _missing() }
  init() {}
} }
extension ManipulationComponent.Dynamics { public struct ScalingBehavior: @unchecked Sendable {
  public static var none: ManipulationComponent.Dynamics.ScalingBehavior { _missing() }
  public static var unconstrained: ManipulationComponent.Dynamics.ScalingBehavior { _missing() }
  init() {}
} }
extension ManipulationComponent.Dynamics { public struct TranslationBehavior: @unchecked Sendable {
  public static var none: ManipulationComponent.Dynamics.TranslationBehavior { _missing() }
  public static var unconstrained: ManipulationComponent.Dynamics.TranslationBehavior { _missing() }
  init() {}
} }
extension ManipulationComponent { public struct HitTarget: @unchecked Sendable {
  public var redirectedEntity: Entity? = nil
  public init(redirectedEntity: Entity?) { self.redirectedEntity = redirectedEntity }
  init() {}
} }
extension ManipulationComponent { public struct InputDevice: @unchecked Sendable {
  public var chirality: ManipulationComponent.InputDevice.Chirality? = nil
  public var kind: ManipulationComponent.InputDevice.Kind = .directPinch
  public var pose: Pose3DFloat? = nil
  init() {}
} }
extension ManipulationComponent.InputDevice { public enum Chirality: Sendable {
  case left
  case right
} }
extension ManipulationComponent.InputDevice { public enum Kind: Sendable {
  case directPinch
  case indirectPinch
  case pointer
} }
extension ManipulationComponent.InputDevice.Kind { public struct Set: @unchecked Sendable {
  public static var all: ManipulationComponent.InputDevice.Kind.Set { _missing() }
  public static var directPinch: ManipulationComponent.InputDevice.Kind.Set { _missing() }
  public static var indirectPinch: ManipulationComponent.InputDevice.Kind.Set { _missing() }
  public static var pointer: ManipulationComponent.InputDevice.Kind.Set { _missing() }
  public init(_ a: ManipulationComponent.InputDevice.Kind) {  }
  init() {}
} }
extension ManipulationComponent { public struct ReleaseBehavior: @unchecked Sendable {
  public static var reset: ManipulationComponent.ReleaseBehavior { _missing() }
  public static var stay: ManipulationComponent.ReleaseBehavior { _missing() }
  init() {}
} }
public struct GestureComponent: @unchecked Sendable {
  public init(_ a: some Gesture) {  }
  init() {}
}
public struct AccessibilityComponent: @unchecked Sendable {
  public var isAccessibilityElement: Bool = false
  public var label: LocalizedStringResource? = nil
  public var value: LocalizedStringResource? = nil
  private var _traits: UIAccessibilityTraits?; public var traits: UIAccessibilityTraits { get { _traits ?? _missing() } set { _traits = newValue } }
  private var _systemActions: AccessibilityComponent.SupportedActions?; public var systemActions: AccessibilityComponent.SupportedActions { get { _systemActions ?? _missing() } set { _systemActions = newValue } }
  public var customActions: [LocalizedStringResource] = []
  public var customContent: [AccessibilityComponent.CustomContent] = []
  public var customRotors: [AccessibilityComponent.RotorType] = []
  public init() {  }
}
extension AccessibilityComponent { public struct CustomContent: @unchecked Sendable {
  private var _importance: AXCustomContent.Importance?; public var importance: AXCustomContent.Importance { get { _importance ?? _missing() } set { _importance = newValue } }
  private var _label: LocalizedStringResource?; public var label: LocalizedStringResource { get { _label ?? _missing() } set { _label = newValue } }
  private var _value: LocalizedStringResource?; public var value: LocalizedStringResource { get { _value ?? _missing() } set { _value = newValue } }
  public init(label: LocalizedStringResource, value: LocalizedStringResource, importance: AXCustomContent.Importance) { self.label = label; self.value = value; self.importance = importance }
  init() {}
} }
extension AccessibilityComponent { public struct SupportedActions: @unchecked Sendable {
  public static var activate: AccessibilityComponent.SupportedActions { _missing() }
  public static var decrement: AccessibilityComponent.SupportedActions { _missing() }
  public static var increment: AccessibilityComponent.SupportedActions { _missing() }
  init() {}
} }
extension AccessibilityComponent { public enum RotorType: Sendable {
  case custom(LocalizedStringResource)
} }
public enum AccessibilityEvents: Sendable {
}
extension AccessibilityEvents { public struct Activate: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public init(entity: Entity) { self.entity = entity }
  init() {}
} }
extension AccessibilityEvents { public struct CustomAction: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  private var _key: LocalizedStringResource?; public var key: LocalizedStringResource { get { _key ?? _missing() } set { _key = newValue } }
  public init(key: LocalizedStringResource, entity: Entity) { self.key = key; self.entity = entity }
  init() {}
} }
extension AccessibilityEvents { public struct Decrement: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public init(entity: Entity) { self.entity = entity }
  init() {}
} }
extension AccessibilityEvents { public struct Increment: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public init(entity: Entity) { self.entity = entity }
  init() {}
} }
extension AccessibilityEvents { public struct RotorNavigation: @unchecked Sendable {
  public var currentItem: Any? = nil
  private var _hostEntity: Entity?; public var hostEntity: Entity { get { _hostEntity ?? _missing() } set { _hostEntity = newValue } }
  private var _resultHandler: ((Any) -> Void)?; public var resultHandler: (Any) -> Void { get { _resultHandler ?? _missing() } set { _resultHandler = newValue } }
  private var _rotorType: AccessibilityComponent.RotorType?; public var rotorType: AccessibilityComponent.RotorType { get { _rotorType ?? _missing() } set { _rotorType = newValue } }
  init() {}
} }
public struct HoverEffectComponent: @unchecked Sendable {
  private var _hoverEffect: HoverEffectComponent.HoverEffect?; public var hoverEffect: HoverEffectComponent.HoverEffect { get { _hoverEffect ?? _missing() } set { _hoverEffect = newValue } }
  public init() {  }
  public init(_ a: HoverEffectComponent.HoverEffect) {  }
}
extension HoverEffectComponent { public struct GroupID: @unchecked Sendable {
  public init() {  }
} }
extension HoverEffectComponent { public struct HighlightHoverEffectStyle: @unchecked Sendable {
  public var color: UIColor = .clear
  public var opacityFunction: HoverEffectComponent.OpacityFunction = .blend
  public var strength: Float = 0
  public static var `default`: HoverEffectComponent.HighlightHoverEffectStyle { _missing() }
  init() {}
} }
extension HoverEffectComponent { public struct HoverEffect: @unchecked Sendable {
  public var groupID: HoverEffectComponent.GroupID? = nil
  init() {}
  public static func highlight(_ a: HoverEffectComponent.HighlightHoverEffectStyle) -> HoverEffectComponent.HoverEffect { _missing("highlight") }
  public static func highlight(_ a: HoverEffectComponent.HighlightHoverEffectStyle, groupID: HoverEffectComponent.GroupID) -> HoverEffectComponent.HoverEffect { _missing("highlight") }
  public static func shader(_ a: HoverEffectComponent.ShaderHoverEffectInputs) -> HoverEffectComponent.HoverEffect { _missing("shader") }
  public static func shader(_ a: HoverEffectComponent.ShaderHoverEffectInputs, groupID: HoverEffectComponent.GroupID) -> HoverEffectComponent.HoverEffect { _missing("shader") }
  public static func spotlight(_ a: HoverEffectComponent.SpotlightHoverEffectStyle) -> HoverEffectComponent.HoverEffect { _missing("spotlight") }
  public static func spotlight(_ a: HoverEffectComponent.SpotlightHoverEffectStyle, groupID: HoverEffectComponent.GroupID) -> HoverEffectComponent.HoverEffect { _missing("spotlight") }
} }
extension HoverEffectComponent { public struct ShaderHoverEffectInputs: @unchecked Sendable {
  public var fadeInDuration: TimeInterval = 0
  public var fadeOutDuration: TimeInterval = 0
  public static var `default`: HoverEffectComponent.ShaderHoverEffectInputs { _missing() }
  public init(fadeInDuration: TimeInterval, fadeOutDuration: TimeInterval) { self.fadeInDuration = fadeInDuration; self.fadeOutDuration = fadeOutDuration }
  init() {}
} }
extension HoverEffectComponent { public struct SpotlightHoverEffectStyle: @unchecked Sendable {
  public var color: UIColor = .clear
  public var opacityFunction: HoverEffectComponent.OpacityFunction = .blend
  public var strength: Float = 0
  public static var `default`: HoverEffectComponent.SpotlightHoverEffectStyle { _missing() }
  init() {}
} }
extension HoverEffectComponent { public enum OpacityFunction: Sendable {
  case blend
  case full
  case mask
} }
public struct EnvironmentBlendingComponent: @unchecked Sendable {
  private var _preferredBlendingMode: EnvironmentBlendingComponent.BlendingMode?; public var preferredBlendingMode: EnvironmentBlendingComponent.BlendingMode { get { _preferredBlendingMode ?? _missing() } set { _preferredBlendingMode = newValue } }
  public init() {  }
  public init(preferredBlendingMode: EnvironmentBlendingComponent.BlendingMode) { self.preferredBlendingMode = preferredBlendingMode }
}
extension EnvironmentBlendingComponent { public struct BlendingMode: @unchecked Sendable {
  public static var `default`: EnvironmentBlendingComponent.BlendingMode { _missing() }
  init() {}
  public static func occluded(by: EnvironmentBlendingComponent.EnvironmentType) -> EnvironmentBlendingComponent.BlendingMode { _missing("occluded") }
} }
extension EnvironmentBlendingComponent { public enum EnvironmentType: Sendable {
  case surroundings
} }
public struct LensDistortionData: @unchecked Sendable {
  public var center: SIMD2<Float> = .zero
  public var radialLookupTable: [Float] = []
  public init(center: SIMD2<Float>, radialLookupTable: [Float]) { self.center = center; self.radialLookupTable = radialLookupTable }
  init() {}
}
public struct ImagePresentationComponent: @unchecked Sendable {
  private var _viewingMode: ImagePresentationComponent.ViewingMode?; public var viewingMode: ImagePresentationComponent.ViewingMode { get { _viewingMode ?? _missing() } set { _viewingMode = newValue } }
  private var _desiredViewingMode: ImagePresentationComponent.ViewingMode?; public var desiredViewingMode: ImagePresentationComponent.ViewingMode { get { _desiredViewingMode ?? _missing() } set { _desiredViewingMode = newValue } }
  public var availableViewingModes: Set<ImagePresentationComponent.ViewingMode> = []
  public var screenImageDimension: SIMD2<Float> = .zero
  public var screenHeight: Float = 0
  public var presentationScreenSize: SIMD2<Float> = .zero
  public init(contentsOf: URL) async throws {  }
  public init(imageSource: CGImageSource) async throws {  }
  public init(spatial3DImage: ImagePresentationComponent.Spatial3DImage) {  }
  init() {}
  public static func supportedViewingModes(for a: CGImageSource) -> Set<ImagePresentationComponent.ViewingMode> { [] }
  public static func supportedViewingModes(for a: ImagePresentationComponent.Spatial3DImage) -> Set<ImagePresentationComponent.ViewingMode> { [] }
  public func aspectRatio(for a: ImagePresentationComponent.ViewingMode) -> Float? { nil }
}
extension ImagePresentationComponent { open class Spatial3DImage: NSObject, @unchecked Sendable {
  public convenience init(contentsOf: URL) async throws { self.init() }
  public convenience init(imageSource: CGImageSource) async throws { self.init() }
  open func generate() async throws { throw _unavailable() }
} }
extension ImagePresentationComponent { public struct ViewingMode: Hashable, @unchecked Sendable {
  public static var mono: ImagePresentationComponent.ViewingMode { _missing() }
  public static var spatialStereo: ImagePresentationComponent.ViewingMode { _missing() }
  public static var spatialStereoImmersive: ImagePresentationComponent.ViewingMode { _missing() }
  public static var spatial3D: ImagePresentationComponent.ViewingMode { _missing() }
  public static var spatial3DImmersive: ImagePresentationComponent.ViewingMode { _missing() }
  init() {}
} }
extension Scene {
  public func convexCast(convexShape: ShapeResource, fromPosition: SIMD3<Float>, fromOrientation: simd_quatf, toPosition: SIMD3<Float>, toOrientation: simd_quatf, query: CollisionCastQueryType, mask: CollisionGroup, relativeTo: Entity?) -> [CollisionCastHit] { [] }
  public func pixelCast(from: SIMD3<Float>, to: SIMD3<Float>) async throws -> PixelCastHit? { throw _unavailable() }
  public func pixelCast(origin: SIMD3<Float>, direction: SIMD3<Float>, length: Float) async throws -> PixelCastHit? { throw _unavailable() }
}
public struct PixelCastHit: @unchecked Sendable {
  public var barycentric: SIMD3<Float>? = nil
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var instance: UInt32 = 0
  public var meshPart: UInt64 = 0
  public var normal: SIMD3<Float> = .zero
  public var position: SIMD3<Float> = .zero
  public var primitive: UInt32 = 0
  init() {}
}
extension SceneEvents { public struct TrackingStateUpdate: @unchecked Sendable {
  public var current: SceneEvents.TrackingStateUpdate.State = .orientationTracked
  public var previous: SceneEvents.TrackingStateUpdate.State = .orientationTracked
  init() {}
} }
extension SceneEvents.TrackingStateUpdate { public enum State: Sendable {
  case orientationTracked
  case tracked
  case untracked
} }
public struct SceneUnderstandingComponent: @unchecked Sendable {
  public var entityType: SceneUnderstandingComponent.EntityType? = nil
  public var origin: SceneUnderstandingComponent.Origin = .system
  public init() {  }
  public init(entityType: SceneUnderstandingComponent.EntityType?) { self.entityType = entityType }
}
extension SceneUnderstandingComponent { public enum EntityType: Sendable {
  case face
  case meshChunk
} }
extension SceneUnderstandingComponent { public enum Origin: Sendable {
  case system
  case user
} }
public protocol HasSceneUnderstanding {
  var sceneUnderstanding: SceneUnderstandingComponent { get }
}
public enum AnchorStateEvents: Sendable {
}
extension AnchorStateEvents { public struct DidAnchor: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var reason: AnchorStateEvents.DidAnchor.Reason = .newAnchor
  init() {}
} }
extension AnchorStateEvents.DidAnchor { public enum Reason: Sendable {
  case newAnchor
  case reanchor
} }
extension AnchorStateEvents { public struct DidFailToAnchor: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var reason: AnchorStateEvents.DidFailToAnchor.Reason = .addAnchorFailed
  init() {}
} }
extension AnchorStateEvents.DidFailToAnchor { public enum Reason: Sendable {
  case addAnchorFailed
  case anchorNotSupported
  case maximumLimitReached
  case unspecified
} }
extension AnchorStateEvents { public struct WillUnanchor: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var reason: AnchorStateEvents.WillUnanchor.Reason = .anchorDisqualified
  init() {}
} }
extension AnchorStateEvents.WillUnanchor { public enum Reason: Sendable {
  case anchorDisqualified
  case authorizationFailed
} }
extension ComponentEvents { public struct DidActivate: @unchecked Sendable {
  private var _componentType: (any Component.Type)?; public var componentType: any Component.Type { get { _componentType ?? _missing() } set { _componentType = newValue } }
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  init() {}
} }
extension ComponentEvents { public struct WillDeactivate: @unchecked Sendable {
  private var _componentType: (any Component.Type)?; public var componentType: any Component.Type { get { _componentType ?? _missing() } set { _componentType = newValue } }
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  init() {}
} }
public enum ManipulationEvents: Sendable {
}
extension ManipulationEvents { public struct WillBegin: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  private var _pivotPoint: Point3DFloat?; public var pivotPoint: Point3DFloat { get { _pivotPoint ?? _missing() } set { _pivotPoint = newValue } }
  init() {}
} }
extension ManipulationEvents { public struct DidUpdateTransform: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  private var _pivotPoint: Point3DFloat?; public var pivotPoint: Point3DFloat { get { _pivotPoint ?? _missing() } set { _pivotPoint = newValue } }
  init() {}
} }
extension ManipulationEvents { public struct DidHandOff: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  init() {}
} }
extension ManipulationEvents { public struct WillRelease: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var wasCancelled: Bool = false
  init() {}
} }
extension ManipulationEvents { public struct WillEnd: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  init() {}
} }
extension AnimationEvents { public struct SkeletalPoseUpdateComplete: @unchecked Sendable {
  public var deltaTime: Float = 0
  init() {}
} }
extension AnimationEvents { public struct RootMotionDidUpdate: @unchecked Sendable {
  private var _rootMotionTransform: Transform?; public var rootMotionTransform: Transform { get { _rootMotionTransform ?? _missing() } set { _rootMotionTransform = newValue } }
  public var suppressesAutomaticApplication: Bool = false
  public var deltaTime: TimeInterval = 0
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  init() {}
} }
public enum AudioEvents: Sendable {
}
extension AudioEvents { public struct PlaybackCompleted: @unchecked Sendable {
  private var _playbackController: AudioPlaybackController?; public var playbackController: AudioPlaybackController { get { _playbackController ?? _missing() } set { _playbackController = newValue } }
  init() {}
} }
extension AudioEvents { public struct PlaybackGroupCompleted: @unchecked Sendable {
  private var _playbackController: AudioPlaybackGroupController?; public var playbackController: AudioPlaybackGroupController { get { _playbackController ?? _missing() } set { _playbackController = newValue } }
  init() {}
} }
public enum VideoPlayerEvents: Sendable {
}
extension VideoPlayerEvents { public struct ContentTypeDidChange: @unchecked Sendable {
  public var contentType: VideoPlayerEvents.ContentTypeDidChange.ContentType = .equirectangular
  public var previousType: VideoPlayerEvents.ContentTypeDidChange.ContentType = .equirectangular
  init() {}
} }
extension VideoPlayerEvents.ContentTypeDidChange { public enum ContentType: Sendable {
  case equirectangular
  case halfEquirectangular
  case immersive
  case invalid
  case mono
  case parametricImmersive
  case stereo
} }
extension VideoPlayerEvents { public struct ImmersiveViewingModeDidChange: @unchecked Sendable {
  public var currentMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  public var previousMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  init() {}
} }
extension VideoPlayerEvents { public struct ImmersiveViewingModeDidTransition: @unchecked Sendable {
  public var currentMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  public var previousMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  init() {}
} }
extension VideoPlayerEvents { public struct ImmersiveViewingModeWillTransition: @unchecked Sendable {
  public var currentMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  public var previousMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  init() {}
} }
extension VideoPlayerEvents { public struct RenderingStatusDidChange: @unchecked Sendable {
  public var currentStatus: VideoPlayerComponent.RenderingStatus = .loading
  public var previousStatus: VideoPlayerComponent.RenderingStatus = .loading
  init() {}
} }
extension VideoPlayerEvents { public struct SpatialVideoModeDidChange: @unchecked Sendable {
  public var currentMode: VideoPlayerComponent.SpatialVideoMode = .screen
  public var previousMode: VideoPlayerComponent.SpatialVideoMode = .screen
  init() {}
} }
extension VideoPlayerEvents { public struct VideoComfortMitigationDidOccur: @unchecked Sendable {
  public var comfortMitigation: VideoPlayerComponent.VideoComfortMitigation = .pause
  init() {}
} }
extension VideoPlayerEvents { public struct VideoSizeDidChange: @unchecked Sendable {
  public var screenMeshSize: SIMD2<Float> = .zero
  public var videoDimension: SIMD2<Float> = .zero
  init() {}
} }
extension VideoPlayerEvents { public struct ViewingModeDidChange: @unchecked Sendable {
  public var currentViewingMode: VideoPlaybackController.ViewingMode? = nil
  public var previousViewingMode: VideoPlaybackController.ViewingMode? = nil
  init() {}
} }
public enum ImagePresentationEvents: Sendable {
}
extension ImagePresentationEvents { public struct TransitionStarted: @unchecked Sendable {
  private var _currentViewingMode: ImagePresentationComponent.ViewingMode?; public var currentViewingMode: ImagePresentationComponent.ViewingMode { get { _currentViewingMode ?? _missing() } set { _currentViewingMode = newValue } }
  private var _targetViewingMode: ImagePresentationComponent.ViewingMode?; public var targetViewingMode: ImagePresentationComponent.ViewingMode { get { _targetViewingMode ?? _missing() } set { _targetViewingMode = newValue } }
  init() {}
} }
extension ImagePresentationEvents { public struct TransitionCompleted: @unchecked Sendable {
  private var _currentViewingMode: ImagePresentationComponent.ViewingMode?; public var currentViewingMode: ImagePresentationComponent.ViewingMode { get { _currentViewingMode ?? _missing() } set { _currentViewingMode = newValue } }
  private var _previousViewingMode: ImagePresentationComponent.ViewingMode?; public var previousViewingMode: ImagePresentationComponent.ViewingMode { get { _previousViewingMode ?? _missing() } set { _previousViewingMode = newValue } }
  init() {}
} }
public enum GaussianSplatEvents: Sendable {
}
extension GaussianSplatEvents { public struct RenderingChanged: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var isRenderingLimited: Bool = false
  public var renderingStatus: GaussianSplatEvents.RenderingChanged.Status = .low
  init() {}
} }
extension GaussianSplatEvents.RenderingChanged { public enum Status: Sendable {
  case low
  case medium
  case normal
} }
public enum SynchronizationEvents: Sendable {
}
extension SynchronizationEvents { public struct OwnershipChanged: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var newOwner: (any SynchronizationPeerID)? = nil
  init() {}
} }
extension SynchronizationEvents { public struct OwnershipRequest: @unchecked Sendable {
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  private var _requester: (any SynchronizationPeerID)?; public var requester: any SynchronizationPeerID { get { _requester ?? _missing() } set { _requester = newValue } }
  private var _accept: (() -> Void)?; public var accept: () -> Void { get { _accept ?? _missing() } set { _accept = newValue } }
  init() {}
} }
public protocol EntityAction {
  associatedtype EventParameterType
  var animatedValueType: (any AnimatableData.Type)? { get }
  var isAdditive: Bool { get }
  var isReversible: Bool { get }
  static func unsubscribe(from: ActionEventType)
  static func unsubscribeAll()
}
extension EntityAction {
  public var animatedValueType: (any AnimatableData.Type)? { nil }
  public var isAdditive: Bool { false }
  public var isReversible: Bool { false }
  public static func unsubscribe(from: ActionEventType) {  }
  public static func unsubscribeAll() {  }
}
public struct ActionAnimation: @unchecked Sendable {
  public var bindTarget: BindTarget = .jointTransforms
  public var blendLayer: Int32 = 0
  public var delay: TimeInterval = 0
  public var duration: TimeInterval = 0
  private var _fillMode: AnimationFillMode?; public var fillMode: AnimationFillMode { get { _fillMode ?? _missing() } set { _fillMode = newValue } }
  public var name: String = ""
  public var offset: TimeInterval = 0
  public var repeatMode: AnimationRepeatMode = .none
  public var speed: Float = 0
  public var trimDuration: TimeInterval? = nil
  public var trimEnd: TimeInterval? = nil
  public var trimStart: TimeInterval? = nil
  init() {}
}
public enum ActionEntityResolution: Sendable, Equatable, Codable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  case entityNamed(String)
  case entityPath(BindTarget.EntityPath)
  public static var sourceEntity: ActionEntityResolution { _missing() }
}
public protocol ActionHandlerProtocol {
  associatedtype ActionType
}
public struct ActionEvent: @unchecked Sendable {
  public var animationState: (any AnimationStateProtocol)? = nil
  public var duration: TimeInterval = 0
  public var entity: Entity? = nil
  private var _playbackController: AnimationPlaybackController?; public var playbackController: AnimationPlaybackController { get { _playbackController ?? _missing() } set { _playbackController = newValue } }
  public var reversed: Bool = false
  public var startTime: TimeInterval = 0
  public var targetEntity: Entity? = nil
  init() {}
}
public struct AnimationState: @unchecked Sendable {
  public var defaultTarget: JointTransforms? = nil
  public var deltaTime: TimeInterval = 0
  public var evaluationTime: TimeInterval = 0
  public var normalizedTime: TimeInterval = 0
  init() {}
  public func defaultSourceJoints(index: Int, count: Int, transforms: inout [Transform]) -> Bool { false }
  public func defaultTargetJoints(index: Int, count: Int, transforms: inout [Transform]) -> Bool { false }
  public func storeAnimatedJoints(transforms: [Transform], jointIndex: Int) -> Bool { false }
  public func storeAnimatedValue<ValueType>(_ a: ValueType) -> Bool { false }
}
public struct ActionEventType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let started = ActionEventType(rawValue: 0)
  public static let ended = ActionEventType(rawValue: 1)
  public static let paused = ActionEventType(rawValue: 2)
  public static let resumed = ActionEventType(rawValue: 3)
  public static let updated = ActionEventType(rawValue: 4)
  public static let skipped = ActionEventType(rawValue: 5)
  public static let terminated = ActionEventType(rawValue: 6)
}
public struct ActionEventDefinition: @unchecked Sendable {
  public var duration: TimeInterval = 0
  public var startTime: TimeInterval = 0
  init() {}
}
public protocol AnimationStateProtocol {
  associatedtype ValueType
  var defaultSource: Self.ValueType? { get }
  var defaultTarget: Self.ValueType? { get }
  var deltaTime: TimeInterval { get }
  var evaluationTime: TimeInterval { get }
  var normalizedTime: TimeInterval { get }
  func storeAnimatedValue<ValueType>(_ a: ValueType) -> Bool
}
extension AnimationStateProtocol {
  public var defaultSource: Self.ValueType? { nil }
  public var defaultTarget: Self.ValueType? { nil }
  public var deltaTime: TimeInterval { 0 }
  public var evaluationTime: TimeInterval { 0 }
  public var normalizedTime: TimeInterval { 0 }
  public func storeAnimatedValue<ValueType>(_ a: ValueType) -> Bool { false }
}
public struct BillboardAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  private var _transitionIn: BillboardAction.Transition?; public var transitionIn: BillboardAction.Transition { get { _transitionIn ?? _missing() } set { _transitionIn = newValue } }
  private var _transitionOut: BillboardAction.Transition?; public var transitionOut: BillboardAction.Transition { get { _transitionOut ?? _missing() } set { _transitionOut = newValue } }
  public init(transitionIn: BillboardAction.Transition, transitionOut: BillboardAction.Transition) { self.transitionIn = transitionIn; self.transitionOut = transitionOut }
  init() {}
}
extension BillboardAction { public struct Transition: @unchecked Sendable {
  public var duration: TimeInterval = 0
  private var _timingFunction: AnimationTimingFunction?; public var timingFunction: AnimationTimingFunction { get { _timingFunction ?? _missing() } set { _timingFunction = newValue } }
  public init(duration: TimeInterval, timingFunction: AnimationTimingFunction) { self.duration = duration; self.timingFunction = timingFunction }
  init() {}
} }
public struct EmphasizeAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var isAdditive: Bool = false
  public var motionType: EmphasizeAction.EmphasisMotionType = .blink
  public var style: EmphasizeAction.EmphasisAnimationStyle = .basic
  public init(motionType: EmphasizeAction.EmphasisMotionType, style: EmphasizeAction.EmphasisAnimationStyle, isAdditive: Bool) { self.motionType = motionType; self.style = style; self.isAdditive = isAdditive }
  init() {}
}
extension EmphasizeAction { public enum EmphasisAnimationStyle: Sendable {
  case basic
  case playful
  case wild
} }
extension EmphasizeAction { public enum EmphasisMotionType: Sendable {
  case blink
  case bounce
  case flip
  case float
  case jiggle
  case pop
  case pulse
  case spin
} }
public struct FromToByAction: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var isAdditive: Bool = false
  public var isReversible: Bool = false
  private var _timingFunction: AnimationTimingFunction?; public var timingFunction: AnimationTimingFunction { get { _timingFunction ?? _missing() } set { _timingFunction = newValue } }
  init() {}
}
extension FromToByAction { public enum DecodingErrors: Sendable {
  case unsupportedValueType
} }
extension FromToByAction { public enum TransformMode: Sendable {
  case local
  case parent
  case relative(to: ActionEntityResolution)
  case scene
} }
public struct ImpulseAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var linearImpulse: SIMD3<Float> = .zero
  private var _targetEntity: ActionEntityResolution?; public var targetEntity: ActionEntityResolution { get { _targetEntity ?? _missing() } set { _targetEntity = newValue } }
  public init(targetEntity: ActionEntityResolution, linearImpulse: SIMD3<Float>) { self.targetEntity = targetEntity; self.linearImpulse = linearImpulse }
  init() {}
}
public struct OrbitEntityAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var isAdditive: Bool = false
  public var isOrientedToPath: Bool = false
  public var orbitalAxis: SIMD3<Float> = .zero
  private var _pivotEntity: ActionEntityResolution?; public var pivotEntity: ActionEntityResolution { get { _pivotEntity ?? _missing() } set { _pivotEntity = newValue } }
  public var revolutions: Float = 0
  public init(pivotEntity: ActionEntityResolution, revolutions: Float, orbitalAxis: SIMD3<Float>, isOrientedToPath: Bool, isAdditive: Bool) { self.pivotEntity = pivotEntity; self.revolutions = revolutions; self.orbitalAxis = orbitalAxis; self.isOrientedToPath = isOrientedToPath; self.isAdditive = isAdditive }
  init() {}
}
public struct PlayAnimationAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var animationName: String = ""
  public var blendLayer: Int = 0
  private var _handoffType: AnimationHandoffType?; public var handoffType: AnimationHandoffType { get { _handoffType ?? _missing() } set { _handoffType = newValue } }
  public var separateAnimatedValue: Bool = false
  private var _targetEntity: ActionEntityResolution?; public var targetEntity: ActionEntityResolution { get { _targetEntity ?? _missing() } set { _targetEntity = newValue } }
  public var transitionDuration: TimeInterval = 0
  public var useParentedControllers: Bool = false
  public init(animationName: String, targetEntity: ActionEntityResolution, transitionDuration: TimeInterval, blendLayer: Int, separateAnimatedValue: Bool, useParentedControllers: Bool, handoffType: AnimationHandoffType) { self.animationName = animationName; self.targetEntity = targetEntity; self.transitionDuration = transitionDuration; self.blendLayer = blendLayer; self.separateAnimatedValue = separateAnimatedValue; self.useParentedControllers = useParentedControllers; self.handoffType = handoffType }
  init() {}
}
public struct PlayAudioAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var audioResourceName: String = ""
  private var _targetEntity: ActionEntityResolution?; public var targetEntity: ActionEntityResolution { get { _targetEntity ?? _missing() } set { _targetEntity = newValue } }
  public var useControlledPlayback: Bool = false
  init() {}
}
public struct SetEntityEnabledAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var isEnabled: Bool = false
  private var _targetEntity: ActionEntityResolution?; public var targetEntity: ActionEntityResolution { get { _targetEntity ?? _missing() } set { _targetEntity = newValue } }
  public init(targetEntity: ActionEntityResolution, isEnabled: Bool) { self.targetEntity = targetEntity; self.isEnabled = isEnabled }
  init() {}
}
public struct SpinAction: @unchecked Sendable {
  public var animatedValueType: (any AnimatableData.Type)? = nil
  public var isAdditive: Bool = false
  public var localAxis: SIMD3<Float> = .zero
  public var revolutions: Float = 0
  private var _timingFunction: AnimationTimingFunction?; public var timingFunction: AnimationTimingFunction { get { _timingFunction ?? _missing() } set { _timingFunction = newValue } }
  public init(revolutions: Float, localAxis: SIMD3<Float>, timingFunction: AnimationTimingFunction, isAdditive: Bool) { self.revolutions = revolutions; self.localAxis = localAxis; self.timingFunction = timingFunction; self.isAdditive = isAdditive }
  init() {}
}
public struct BehaviorTreeComponent: @unchecked Sendable {
  public var behaviorTree: BehaviorTreeResource? = nil
  public var availableBehaviorTrees: [String : BehaviorTreeResource] = [:]
  public init(behaviorTree: BehaviorTreeResource?, availableBehaviorTrees: [String : BehaviorTreeResource]) { self.behaviorTree = behaviorTree; self.availableBehaviorTrees = availableBehaviorTrees }
  init() {}
}
open class BehaviorTreeResource: NSObject, @unchecked Sendable {
  open var parameterNames: [String] = []
  public convenience init(definition: Data) throws { self.init() }
  public static func validate(definition: Data) -> [String] { [] }
}
public protocol BehaviorTreeAction {
}
public protocol BehaviorTreeActionHandler {
}
public enum ActionResult: Sendable {
  case success
  case running
  case failure
}
open class PhotogrammetrySession: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  private var _configuration: PhotogrammetrySession.Configuration?; open var configuration: PhotogrammetrySession.Configuration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  open var activeRequests: [PhotogrammetrySession.Request] = []
  open var isProcessing: Bool = false
  private var _outputs: PhotogrammetrySession.Outputs?; open var outputs: PhotogrammetrySession.Outputs { get { _outputs ?? _missing() } set { _outputs = newValue } }
  public static var limits: PhotogrammetrySession.Limits { _missing() }
  public convenience init(input: URL, configuration: PhotogrammetrySession.Configuration) throws { self.init(); self.configuration = configuration }
  public convenience init<S>(input: S, configuration: PhotogrammetrySession.Configuration) throws { self.init(); self.configuration = configuration }
  open func process(requests: [PhotogrammetrySession.Request]) throws { throw _unavailable() }
  open func cancel() {  }
}
extension PhotogrammetrySession { public struct Configuration: @unchecked Sendable {
  public var isObjectMaskingEnabled: Bool = false
  public var ignoreBoundingBox: Bool = false
  public var sampleOrdering: PhotogrammetrySession.Configuration.SampleOrdering = .unordered
  public var featureSensitivity: PhotogrammetrySession.Configuration.FeatureSensitivity = .normal
  public var checkpointDirectory: URL? = nil
  private var _customDetailSpecification: PhotogrammetrySession.Configuration.CustomDetailSpecification?; public var customDetailSpecification: PhotogrammetrySession.Configuration.CustomDetailSpecification { get { _customDetailSpecification ?? _missing() } set { _customDetailSpecification = newValue } }
  public var meshPrimitive: PhotogrammetrySession.Configuration.MeshPrimitive = .quad
  public init() {  }
  public init(checkpointDirectory: URL) { self.checkpointDirectory = checkpointDirectory }
} }
extension PhotogrammetrySession.Configuration { public enum SampleOrdering: Sendable {
  case unordered
  case sequential
} }
extension PhotogrammetrySession.Configuration { public enum FeatureSensitivity: Sendable {
  case normal
  case high
} }
extension PhotogrammetrySession.Configuration { public struct CustomDetailSpecification: @unchecked Sendable {
  public var maximumPolygonCount: UInt = 0
  public var maximumTextureDimension: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureDimension = .eightK
  private var _outputTextureMaps: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs?; public var outputTextureMaps: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { get { _outputTextureMaps ?? _missing() } set { _outputTextureMaps = newValue } }
  public var textureFormat: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureFormat = .png
  public init() {  }
} }
extension PhotogrammetrySession.Configuration.CustomDetailSpecification { public struct TextureMapOutputs: @unchecked Sendable {
  public static var all: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { _missing() }
  public static var ambientOcclusion: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { _missing() }
  public static var diffuseColor: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { _missing() }
  public static var displacement: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { _missing() }
  public static var normal: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { _missing() }
  public static var roughness: PhotogrammetrySession.Configuration.CustomDetailSpecification.TextureMapOutputs { _missing() }
  init() {}
} }
extension PhotogrammetrySession.Configuration.CustomDetailSpecification { public enum TextureDimension: Sendable {
  case eightK
  case fourK
  case oneK
  case sixteenK
  case twoK
} }
extension PhotogrammetrySession.Configuration.CustomDetailSpecification { public enum TextureFormat: Sendable {
  case jpeg(compressionQuality: Float)
  case png
} }
extension PhotogrammetrySession.Configuration { public enum MeshPrimitive: Sendable {
  case quad
  case triangle
} }
extension PhotogrammetrySession { public struct Outputs: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension PhotogrammetrySession { public enum Output: Sendable {
  case inputComplete
  case processingComplete
  case processingCancelled
  case stitchingIncomplete
  case requestProgress(PhotogrammetrySession.Request, fractionComplete: Double)
  case requestComplete(PhotogrammetrySession.Request, PhotogrammetrySession.Result)
  case requestProgressInfo(PhotogrammetrySession.Request, PhotogrammetrySession.Output.ProgressInfo)
  case invalidSample(id: Int, reason: String)
  case automaticDownsampling
  case skippedSample(id: Int)
  public var localizedDescription: String { "" }
} }
extension PhotogrammetrySession.Output { public struct ProgressInfo: @unchecked Sendable {
  public var estimatedRemainingTime: TimeInterval? = nil
  public var processingStage: PhotogrammetrySession.Output.ProcessingStage? = nil
  init() {}
} }
extension PhotogrammetrySession.Output { public enum ProcessingStage: Sendable {
  case imageAlignment
  case meshGeneration
  case optimization
  case pointCloudGeneration
  case preProcessing
  case textureMapping
} }
extension PhotogrammetrySession { public enum Request: Sendable {
  case modelFile(url: URL, detail: PhotogrammetrySession.Request.Detail, geometry: PhotogrammetrySession.Request.Geometry?)
  case modelEntity(detail: PhotogrammetrySession.Request.Detail, geometry: PhotogrammetrySession.Request.Geometry?)
  case pointCloud
  case poses
  case bounds
} }
extension PhotogrammetrySession.Request { public enum Detail: Sendable {
  case preview
  case reduced
  case medium
  case full
  case raw
  case custom
} }
extension PhotogrammetrySession.Request { public struct Geometry: @unchecked Sendable {
  private var _bounds: BoundingBox?; public var bounds: BoundingBox { get { _bounds ?? _missing() } set { _bounds = newValue } }
  private var _orientedBounds: OrientedBoundingBox?; public var orientedBounds: OrientedBoundingBox { get { _orientedBounds ?? _missing() } set { _orientedBounds = newValue } }
  private var _transform: Transform?; public var transform: Transform { get { _transform ?? _missing() } set { _transform = newValue } }
  public init(bounds: BoundingBox, transform: Transform) { self.bounds = bounds; self.transform = transform }
  public init(orientedBounds: OrientedBoundingBox, transform: Transform) { self.orientedBounds = orientedBounds; self.transform = transform }
  init() {}
} }
extension PhotogrammetrySession { public enum Result: Sendable {
  case modelFile(URL)
  case modelEntity(ModelEntity)
  case bounds(BoundingBox)
  case pointCloud(PhotogrammetrySession.PointCloud)
  case poses(PhotogrammetrySession.Poses)
} }
extension PhotogrammetrySession { public struct PointCloud: @unchecked Sendable {
  public var points: [PhotogrammetrySession.PointCloud.Point] = []
  init() {}
} }
extension PhotogrammetrySession.PointCloud { public struct Point: @unchecked Sendable {
  private var _color: SIMD4<UInt8>?; public var color: SIMD4<UInt8> { get { _color ?? _missing() } set { _color = newValue } }
  public var position: SIMD3<Float> = .zero
  init() {}
} }
extension PhotogrammetrySession { public enum Error: Swift.Error, Sendable {
  case insufficientStorage(requiredBytes: Int64)
  case invalidImages(URL)
  case invalidOutput(URL)
  public var localizedDescription: String { "" }
} }
extension PhotogrammetrySession { public struct Pose: @unchecked Sendable {
  public var intrinsics: simd_float3x3? = nil
  public var lensDistortionData: LensDistortionData? = nil
  private var _rotation: simd_quatf?; public var rotation: simd_quatf { get { _rotation ?? _missing() } set { _rotation = newValue } }
  private var _transform: Transform?; public var transform: Transform { get { _transform ?? _missing() } set { _transform = newValue } }
  public var translation: SIMD3<Float> = .zero
  init() {}
} }
extension PhotogrammetrySession { public struct Poses: @unchecked Sendable {
  public var posesBySample: [Int : PhotogrammetrySession.Pose] = [:]
  public var urlsBySample: [Int : URL] = [:]
  init() {}
} }
extension PhotogrammetrySession { public struct Limits: @unchecked Sendable {
  public var maximumInputImageDimension: Int = 0
  public var maximumNumberOfInputImages: Int = 0
  init() {}
} }
public struct PhotogrammetrySample: @unchecked Sendable {
  public var id: Int = 0
  public var captureTime: Date? = nil
  public var sessionID: UUID? = nil
  public var scanPassID: Int? = nil
  private var _image: CVPixelBuffer?; public var image: CVPixelBuffer { get { _image ?? _missing() } set { _image = newValue } }
  public var metadata: [String : Any] = [:]
  public var depthDataMap: CVPixelBuffer? = nil
  public var objectMask: CVPixelBuffer? = nil
  public var depthConfidenceMap: CVPixelBuffer? = nil
  private var _orientation: CGImagePropertyOrientation?; public var orientation: CGImagePropertyOrientation { get { _orientation ?? _missing() } set { _orientation = newValue } }
  public var boundingBox: simd_float4x4? = nil
  public var camera: PhotogrammetrySample.Camera? = nil
  public init(id: Int, image: CVPixelBuffer) { self.id = id; self.image = image }
  init() {}
}
extension PhotogrammetrySample { public struct Camera: Identifiable, @unchecked Sendable {
  public var id: UInt32 = 0
  public var intrinsics: simd_float3x3 = matrix_identity_float3x3
  public var transform: simd_float4x4 = matrix_identity_float4x4
  init() {}
} }
public struct ObjectCaptureView: @unchecked Sendable {
  public init(session: ObjectCaptureSession) {  }
  init() {}
}
open class ObjectCaptureSession: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var feedback: Set<ObjectCaptureSession.Feedback> = []
  open var isPaused: Bool = false
  open var state: ObjectCaptureSession.CaptureState = .capturing
  open var cameraTracking: ObjectCaptureSession.Tracking = .normal
  private var _configuration: ObjectCaptureSession.Configuration?; open var configuration: ObjectCaptureSession.Configuration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  open var isAutoCaptureEnabled: Bool = false
  open var shouldPlayHaptics: Bool = false
  open var maximumNumberOfInputImages: Int = 0
  open var canRequestImageCapture: Bool = false
  open var numberOfShotsTaken: Int = 0
  open var userCompletedScanPass: Bool = false
  open func cancel() {  }
  open func finish() {  }
  open func pause() {  }
  open func requestImageCapture() {  }
  open func resume() {  }
  open func startCapturing() {  }
  open func start(imagesDirectory: URL, configuration: ObjectCaptureSession.Configuration) {  }
  open func startDetecting() -> Bool { false }
  open func resetDetection() -> Bool { false }
  open func beginNewScanPass() {  }
  open func beginNewScanPassAfterFlip() {  }
}
extension ObjectCaptureSession { public enum Feedback: Sendable {
  case environmentLowLight
  case environmentTooDark
  case movingTooFast
  case objectNotDetected
  case objectNotFlippable
  case objectTooClose
  case objectTooFar
  case outOfFieldOfView
  case overCapturing
} }
extension ObjectCaptureSession { public enum Tracking: Sendable {
  case limited(reason: ObjectCaptureSession.Tracking.Reason)
  case normal
  case notAvailable
} }
extension ObjectCaptureSession.Tracking { public enum Reason: Sendable {
  case excessiveMotion
  case initializing
  case insufficientFeatures
  case relocalizing
} }
extension ObjectCaptureSession { public struct Configuration: @unchecked Sendable {
  public var checkpointDirectory: URL? = nil
  public var isOverCaptureEnabled: Bool = false
  public init() {  }
} }
extension ObjectCaptureSession { public enum CaptureState: Sendable, Equatable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  case capturing
  case completed
  case detecting
  case finishing
  case initializing
  case ready
} }
extension ObjectCaptureSession { public enum Error: Swift.Error, Sendable {
  case cancelled
  case directoryNotEmpty(URL)
  case insufficientStorage(requiredBytes: Int64)
  case sensorFailed
  case trackingFailed
  public var localizedDescription: String { "" }
} }
extension ObjectCaptureSession { public struct Updates: @unchecked Sendable {
  init() {}
} }
extension ObjectCaptureSession.Updates { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct ObjectCapturePointCloudView: @unchecked Sendable {
  public init(session: ObjectCaptureSession) {  }
  init() {}
  public func showShotLocations(_ a: Bool) -> ObjectCapturePointCloudView { _missing("showShotLocations") }
}
extension MeshResource {
  public func meshPartIndex(modelID: String, partID: String) -> Int? { nil }
}
extension MeshResource { public struct Skeleton: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public var joints: [MeshResource.Skeleton.Joint] = []
  public init?(id: String, jointNames: [String], inverseBindPoseMatrices: [simd_float4x4], restPoseTransforms: [Transform]?, parentIndices: [Int?]?) { self.id = id }
  public init(id: String, joints: [MeshResource.Skeleton.Joint]) { self.id = id; self.joints = joints }
  init() {}
} }
extension MeshResource.Skeleton { public struct Joint: @unchecked Sendable {
  public var inverseBindPoseMatrix: simd_float4x4 = matrix_identity_float4x4
  public var name: String = ""
  public var parentIndex: Int? = nil
  private var _restPoseTransform: Transform?; public var restPoseTransform: Transform { get { _restPoseTransform ?? _missing() } set { _restPoseTransform = newValue } }
  public init(name: String, parentIndex: Int?, inverseBindPoseMatrix: simd_float4x4, restPoseTransform: Transform) { self.name = name; self.parentIndex = parentIndex; self.inverseBindPoseMatrix = inverseBindPoseMatrix; self.restPoseTransform = restPoseTransform }
  init() {}
} }
extension MeshResource { public struct JointInfluences: @unchecked Sendable {
  init() {}
} }
extension MeshResource { public struct GenerateTextOptions: @unchecked Sendable {
  public var containerFrame: CGRect? = nil
  public init() {  }
} }
extension MeshResource { public struct ShapeExtrusionOptions: @unchecked Sendable {
  private var _boundaryResolution: MeshResource.ShapeExtrusionOptions.CurveStrokeResolution?; public var boundaryResolution: MeshResource.ShapeExtrusionOptions.CurveStrokeResolution { get { _boundaryResolution ?? _missing() } set { _boundaryResolution = newValue } }
  public var chamferMode: MeshResource.ShapeExtrusionOptions.ChamferMode = .back
  public var chamferProfile: Path? = nil
  public var chamferRadius: Float = 0
  private var _chamferResolution: MeshResource.ShapeExtrusionOptions.CurveStrokeResolution?; public var chamferResolution: MeshResource.ShapeExtrusionOptions.CurveStrokeResolution { get { _chamferResolution ?? _missing() } set { _chamferResolution = newValue } }
  private var _extrusionMethod: MeshResource.ShapeExtrusionOptions.ExtrusionMethod?; public var extrusionMethod: MeshResource.ShapeExtrusionOptions.ExtrusionMethod { get { _extrusionMethod ?? _missing() } set { _extrusionMethod = newValue } }
  private var _materialAssignment: MeshResource.ShapeExtrusionOptions.MaterialAssignment?; public var materialAssignment: MeshResource.ShapeExtrusionOptions.MaterialAssignment { get { _materialAssignment ?? _missing() } set { _materialAssignment = newValue } }
  public init() {  }
} }
extension MeshResource.ShapeExtrusionOptions { public struct MaterialAssignment: @unchecked Sendable {
  public init(assignAll: UInt32) {  }
  public init(front: UInt32, back: UInt32, extrusion: UInt32, frontChamfer: UInt32, backChamfer: UInt32) {  }
  init() {}
} }
extension MeshResource.ShapeExtrusionOptions { public enum ChamferMode: Sendable {
  case back
  case both
  case front
} }
extension MeshResource.ShapeExtrusionOptions { public enum CurveStrokeResolution: Sendable {
  case uniformSegmentsPerSpan(segmentCount: Int)
} }
extension MeshResource.ShapeExtrusionOptions { public enum ExtrusionMethod: Sendable {
  case linear(depth: Float)
  case tracePositions([SIMD3<Float>])
  case traceTransforms([simd_float4x4])
} }
public struct ModelSortGroupComponent: @unchecked Sendable {
  private var _group: ModelSortGroup?; public var group: ModelSortGroup { get { _group ?? _missing() } set { _group = newValue } }
  public var order: Int32 = 0
  public init(group: ModelSortGroup, order: Int32) { self.group = group; self.order = order }
  init() {}
}
public struct ModelSortGroup: Equatable, @unchecked Sendable {
  public var depthPass: ModelSortGroup.DepthPass? = nil
  public var planarUIPlacement: ModelSortGroup.PlanarUIPlacement? = nil
  public static var planarUIAlwaysBehind: ModelSortGroup { _missing() }
  public static var planarUIAlwaysInFront: ModelSortGroup { _missing() }
  public static var planarUIInline: ModelSortGroup { _missing() }
  public init(depthPass: ModelSortGroup.DepthPass?) { self.depthPass = depthPass }
  init() {}
}
extension ModelSortGroup { public enum DepthPass: Sendable {
  case postPass
  case prePass
} }
extension ModelSortGroup { public enum PlanarUIPlacement: Sendable {
  case alwaysBehind
  case alwaysInFront
  case inlineUI
} }
public struct AdaptiveResolutionComponent: @unchecked Sendable {
  public var pixelsPerMeter: Float = 0
  public init() {  }
}
public struct ModelDebugOptionsComponent: @unchecked Sendable {
  public var visualizationMode: ModelDebugOptionsComponent.VisualizationMode = .none
  public init(visualizationMode: ModelDebugOptionsComponent.VisualizationMode) { self.visualizationMode = visualizationMode }
  init() {}
}
extension ModelDebugOptionsComponent { public enum VisualizationMode: Sendable {
  case none
  case normal
  case tangent
  case bitangent
  case baseColor
  case baseColorTexture
  case textureCoordinates
  case finalColor
  case finalAlpha
  case roughness
  case metallic
  case ambientOcclusion
  case specular
  case emissive
  case clearcoat
  case clearcoatNormal
  case clearcoatRoughness
  case lightingDiffuse
  case lightingSpecular
} }
public struct MeshInstancesComponent: @unchecked Sendable {
  public init() {  }
  public init(mesh: MeshResource, modelID: String?, instances: LowLevelInstanceData, bounds: BoundingBox?) throws {  }
}
extension MeshInstancesComponent { public struct Part: @unchecked Sendable {
  public var bounds: BoundingBox? = nil
  private var _data: LowLevelInstanceData?; public var data: LowLevelInstanceData { get { _data ?? _missing() } set { _data = newValue } }
  public init(data: LowLevelInstanceData, bounds: BoundingBox?) { self.data = data; self.bounds = bounds }
  init() {}
} }
open class LowLevelMesh: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelMesh.Descriptor?; open var descriptor: LowLevelMesh.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  private var _parts: LowLevelMesh.PartsCollection?; open var parts: LowLevelMesh.PartsCollection { get { _parts ?? _missing() } set { _parts = newValue } }
  open var indexCapacity: Int = 0
  open var vertexCapacity: Int = 0
  public convenience init(descriptor: LowLevelMesh.Descriptor) throws { self.init(); self.descriptor = descriptor }
  open func withUnsafeBytes(bufferIndex: Int, _ b: @escaping (UnsafeRawBufferPointer) -> Void) {  }
  open func withUnsafeMutableBytes(bufferIndex: Int, _ b: @escaping (UnsafeMutableRawBufferPointer) -> Void) {  }
  open func withUnsafeIndices(_ a: @escaping (UnsafeRawBufferPointer) -> Void) {  }
  open func withUnsafeMutableIndices(_ a: @escaping (UnsafeMutableRawBufferPointer) -> Void) {  }
  open func replaceUnsafeMutableBytes(bufferIndex: Int, _ b: @escaping (UnsafeMutableRawBufferPointer) -> Void) {  }
  open func replaceUnsafeMutableIndices(_ a: @escaping (UnsafeMutableRawBufferPointer) -> Void) {  }
  open func read(bufferIndex: Int, using: any MTLCommandBuffer) -> any MTLBuffer { _missing("read") }
  open func readIndices(using: any MTLCommandBuffer) -> any MTLBuffer { _missing("readIndices") }
  open func replace(bufferIndex: Int, using: any MTLCommandBuffer) -> any MTLBuffer { _missing("replace") }
  open func replaceIndices(using: any MTLCommandBuffer) -> any MTLBuffer { _missing("replaceIndices") }
}
extension LowLevelMesh { public struct Attribute: @unchecked Sendable {
  public var offset: Int = 0
  public var layoutIndex: Int = 0
  public var semantic: LowLevelMesh.VertexSemantic = .bitangent
  init() {}
} }
extension LowLevelMesh { public struct Descriptor: @unchecked Sendable {
  public var vertexAttributes: [LowLevelMesh.Attribute] = []
  public var vertexLayouts: [LowLevelMesh.Layout] = []
  public var vertexBufferCount: Int = 0
  public var vertexCapacity: Int = 0
  public var indexCapacity: Int = 0
  public static var maxVertexBufferCount: Int { 0 }
  public var instanceCapacity: Int = 0
  public var allowsPrimitiveRestart: Bool = false
  init() {}
} }
extension LowLevelMesh { public struct Layout: @unchecked Sendable {
  public var bufferIndex: Int = 0
  public var bufferOffset: Int = 0
  public var bufferStride: Int = 0
  public var stepRate: Int = 0
  public init(bufferIndex: Int, bufferOffset: Int, bufferStride: Int) { self.bufferIndex = bufferIndex; self.bufferOffset = bufferOffset; self.bufferStride = bufferStride }
  init() {}
} }
extension LowLevelMesh { public struct Part: @unchecked Sendable {
  public var indexOffset: Int = 0
  public var indexCount: Int = 0
  public var materialIndex: Int = 0
  private var _bounds: BoundingBox?; public var bounds: BoundingBox { get { _bounds ?? _missing() } set { _bounds = newValue } }
  init() {}
} }
extension LowLevelMesh { public struct PartsCollection: @unchecked Sendable {
  init() {}
  public func append<S>(contentsOf: S) {  }
  public func replaceAll<S>(_ a: S) {  }
  public func removeAll() {  }
} }
extension LowLevelMesh { public enum VertexSemantic: Sendable {
  case bitangent
  case color
  case normal
  case position
  case tangent
  case unspecified
  case uv0
  case uv1
  case uv2
  case uv3
  case uv4
  case uv5
  case uv6
  case uv7
} }
open class LowLevelBuffer: NSObject, @unchecked Sendable {
  open var bytesUsed: Int = 0
  private var _descriptor: LowLevelBuffer.Descriptor?; open var descriptor: LowLevelBuffer.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  public convenience init(descriptor: LowLevelBuffer.Descriptor) throws { self.init(); self.descriptor = descriptor }
  open func read(using: any MTLCommandBuffer) -> any MTLBuffer { _missing("read") }
  open func replace(using: any MTLCommandBuffer) -> any MTLBuffer { _missing("replace") }
  open func replaceUnsafeMutableBytes(_ a: @escaping (UnsafeMutableRawBufferPointer) -> Void) {  }
  open func withUnsafeBytes(_ a: @escaping (UnsafeRawBufferPointer) -> Void) {  }
  open func withUnsafeMutableBytes(_ a: @escaping (UnsafeMutableRawBufferPointer) -> Void) {  }
}
extension LowLevelBuffer { public struct Descriptor: @unchecked Sendable {
  public var capacity: Int = 0
  public var sizeMultiple: Int = 0
  public init(capacity: Int, sizeMultiple: Int) { self.capacity = capacity; self.sizeMultiple = sizeMultiple }
  init() {}
} }
open class LowLevelInstanceData: NSObject, @unchecked Sendable {
  open var instanceCapacity: Int = 0
  open var instanceCount: Int = 0
  public convenience init(instanceCount: Int) throws { self.init(); self.instanceCount = instanceCount }
  public convenience init(instanceCount: Int, instanceCapacity: Int) throws { self.init(); self.instanceCount = instanceCount; self.instanceCapacity = instanceCapacity }
  open func read(using: any MTLCommandBuffer) -> any MTLBuffer { _missing("read") }
  open func replace(using: any MTLCommandBuffer) -> any MTLBuffer { _missing("replace") }
  open func replaceMutableTransforms(_ a: @escaping (UnsafeMutableBufferPointer<float4x4>) -> Void) {  }
  open func withMutableTransforms(_ a: @escaping (UnsafeMutableBufferPointer<float4x4>) -> Void) {  }
  open func withTransforms(_ a: @escaping (UnsafeBufferPointer<float4x4>) -> Void) {  }
}
extension BoundingBox {
  public func intersects(_ a: BoundingBox) -> Bool { false }
}
public struct OrientedBoundingBox: @unchecked Sendable {
  private var _boundingBox: BoundingBox?; public var boundingBox: BoundingBox { get { _boundingBox ?? _missing() } set { _boundingBox = newValue } }
  private var _orientation: simd_quatf?; public var orientation: simd_quatf { get { _orientation ?? _missing() } set { _orientation = newValue } }
  public init(orientation: simd_quatf, boundingBox: BoundingBox) { self.orientation = orientation; self.boundingBox = boundingBox }
  init() {}
}
extension MeshBufferContainer {
  public var blendShapeNames: [String] { [] }
}
public protocol MeshBufferSemantic {
  associatedtype Element
  var id: MeshBuffers.Identifier { get }
}
extension MeshBuffers { public struct Identifier: Hashable, @unchecked Sendable {
  public var name: String = ""
  public var isBlendShape: Bool = false
  public var isCustom: Bool = false
  public static var positions: MeshBuffers.Identifier { _missing() }
  public static var normals: MeshBuffers.Identifier { _missing() }
  public static var tangents: MeshBuffers.Identifier { _missing() }
  public static var bitangents: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates: MeshBuffers.Identifier { _missing() }
  public static var uv2: MeshBuffers.Identifier { _missing() }
  public static var uv3: MeshBuffers.Identifier { _missing() }
  public static var uv4: MeshBuffers.Identifier { _missing() }
  public static var uv5: MeshBuffers.Identifier { _missing() }
  public static var uv6: MeshBuffers.Identifier { _missing() }
  public static var uv7: MeshBuffers.Identifier { _missing() }
  public static var jointInfluences: MeshBuffers.Identifier { _missing() }
  public static var triangleIndices: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates1: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates2: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates3: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates4: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates5: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates6: MeshBuffers.Identifier { _missing() }
  public static var textureCoordinates7: MeshBuffers.Identifier { _missing() }
  init() {}
} }
extension MeshBuffers { public enum ElementType: Sendable {
  case double
  case float
  case int16
  case int32
  case int8
  case jointInfluence
  case simd2Float
  case simd3Float
  case simd4Float
  case uInt16
  case uInt32
  case uInt8
} }
extension MeshBuffers { public enum Rate: Sendable {
  case face
  case faceVarying
  case vertex
} }
public struct AnyMeshBuffer: Identifiable, @unchecked Sendable {
  public var elementType: MeshBuffers.ElementType = .double
  private var _id: MeshBuffers.Identifier?; public var id: MeshBuffers.Identifier { get { _id ?? _missing() } set { _id = newValue } }
  public var rate: MeshBuffers.Rate = .face
  public var count: Int = 0
  init() {}
}
public struct MeshSkeletonCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  public init() {  }
  public init(_ a: [MeshResource.Skeleton]) {  }
  public func insert(_ a: MeshResource.Skeleton) -> Bool { false }
  public func remove(id: String) -> MeshResource.Skeleton? { nil }
  public func removeAll() {  }
  public func update(_ a: MeshResource.Skeleton) -> MeshResource.Skeleton? { nil }
}
public struct MeshJointInfluence: @unchecked Sendable {
  public var jointIndex: Int = 0
  public var weight: Float = 0
  public init() {  }
  public init(jointIndex: Int, weight: Float) { self.jointIndex = jointIndex; self.weight = weight }
}
public struct BlendShapeWeightsComponent: @unchecked Sendable {
  private var _weightSet: BlendShapeWeightsSet?; public var weightSet: BlendShapeWeightsSet { get { _weightSet ?? _missing() } set { _weightSet = newValue } }
  public init(weightsMapping: BlendShapeWeightsMapping) {  }
  init() {}
}
open class BlendShapeWeightsMapping: NSObject, @unchecked Sendable {
  public convenience init(blendShapeName: String, weightNames: [String]) { self.init() }
  public convenience init(meshResource: MeshResource) { self.init() }
}
public struct BlendShapeWeights: Equatable, @unchecked Sendable {
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  public init() {  }
  public init<S>(_ a: S) {  }
  public init(arrayLiteral: Float...) {  }
}
public struct BlendShapeWeightsData: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var weightNames: [String] = []
  private var _weights: BlendShapeWeights?; public var weights: BlendShapeWeights { get { _weights ?? _missing() } set { _weights = newValue } }
  init() {}
}
public struct BlendShapeWeightsSet: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  public init() {  }
  public func contains(_ a: String) -> Bool { false }
}
extension HasModel {
  public var jointNames: [String] { [] }
  public var blendWeights: [[Float]] { [] }
  public var blendWeightNames: [[String]] { [] }
  public var modelDebugOptions: ModelDebugOptionsComponent? { nil }
}
extension UnlitMaterial { open class Program: NSObject, @unchecked Sendable {
  private var _descriptor: UnlitMaterial.Program.Descriptor?; open var descriptor: UnlitMaterial.Program.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  public convenience init(descriptor: UnlitMaterial.Program.Descriptor) async { self.init(); self.descriptor = descriptor }
} }
extension UnlitMaterial.Program { public struct Descriptor: @unchecked Sendable {
  public var applyPostProcessToneMap: Bool = false
  public var blendMode: MaterialParameterTypes.BlendMode? = nil
  public init() {  }
} }
extension PhysicallyBasedMaterial.Normal {
  public static var textureSemantic: TextureResource.Semantic { .raw }
}
extension PhysicallyBasedMaterial.AmbientOcclusion {
  public static var textureSemantic: TextureResource.Semantic { .raw }
}
extension PhysicallyBasedMaterial { public struct ClearcoatNormal: @unchecked Sendable {
  public static var textureSemantic: TextureResource.Semantic { .raw }
  public init(_ a: CustomMaterial.ClearcoatNormal) {  }
  init() {}
} }
extension PhysicallyBasedMaterial.SheenColor {
  public static var textureSemantic: TextureResource.Semantic { .raw }
}
extension PhysicallyBasedMaterial.EmissiveColor {
  public static var textureSemantic: TextureResource.Semantic { .raw }
}
extension PhysicallyBasedMaterial { open class Program: NSObject, @unchecked Sendable {
  private var _descriptor: PhysicallyBasedMaterial.Program.Descriptor?; open var descriptor: PhysicallyBasedMaterial.Program.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  public convenience init(descriptor: PhysicallyBasedMaterial.Program.Descriptor) async { self.init(); self.descriptor = descriptor }
} }
extension PhysicallyBasedMaterial.Program { public struct Descriptor: @unchecked Sendable {
  public var blendMode: MaterialParameterTypes.BlendMode? = nil
  public init() {  }
} }
extension PhysicallyBasedMaterial { public struct SubsurfaceColor: @unchecked Sendable {
  public static var colorKey: String { "" }
  public static var textureKey: String { "" }
  private var _color: CGColor?; public var color: CGColor { get { _color ?? _missing() } set { _color = newValue } }
  public static var textureSemantic: TextureResource.Semantic { .raw }
  init() {}
} }
extension PhysicallyBasedMaterial { public struct SubsurfaceWeight: @unchecked Sendable {
  public static var textureKey: String { "" }
  public static var scaleKey: String { "" }
  public var scale: Float = 0
  public static var textureSemantic: TextureResource.Semantic { .raw }
  init() {}
} }
extension PhysicallyBasedMaterial { public struct SubsurfaceRadius: @unchecked Sendable {
  public static var textureKey: String { "" }
  public static var scaleKey: String { "" }
  public var scale: Float = 0
  public static var textureSemantic: TextureResource.Semantic { .raw }
  init() {}
} }
extension PhysicallyBasedMaterial { public struct SubsurfaceRadiusScale: @unchecked Sendable {
  public static var colorKey: String { "" }
  public static var textureKey: String { "" }
  private var _color: CGColor?; public var color: CGColor { get { _color ?? _missing() } set { _color = newValue } }
  public static var textureSemantic: TextureResource.Semantic { .raw }
  init() {}
} }
extension PhysicallyBasedMaterial { public struct SubsurfaceScatterAnisotropy: @unchecked Sendable {
  public static var textureKey: String { "" }
  public static var scaleKey: String { "" }
  public var scale: Float = 0
  public static var textureSemantic: TextureResource.Semantic { .raw }
  init() {}
} }
extension PhysicallyBasedMaterial { public struct BentNormal: @unchecked Sendable {
  public static var textureKey: String { "" }
  public static var textureSemantic: TextureResource.Semantic { .raw }
  init() {}
} }
public struct PortalMaterial: @unchecked Sendable {
  private var _program: PortalMaterial.Program?; public var program: PortalMaterial.Program { get { _program ?? _missing() } set { _program = newValue } }
  public init() {  }
  public init(program: PortalMaterial.Program) { self.program = program }
  public func getParameter(name: String) -> MaterialParameters.Value? { nil }
  public func getParameter(handle: MaterialParameters.Handle) -> MaterialParameters.Value? { nil }
  public func setParameter(name: String, value: MaterialParameters.Value) throws { throw _unavailable() }
  public func setParameter(handle: MaterialParameters.Handle, value: MaterialParameters.Value) throws { throw _unavailable() }
  public static func parameterHandle(name: String) -> MaterialParameters.Handle { _missing("parameterHandle") }
}
extension PortalMaterial { public struct Program: @unchecked Sendable {
  private var _descriptor: PortalMaterial.Program.Descriptor?; public var descriptor: PortalMaterial.Program.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  public init(descriptor: PortalMaterial.Program.Descriptor) async throws { self.descriptor = descriptor }
  init() {}
} }
extension PortalMaterial.Program { public struct Descriptor: @unchecked Sendable {
  private var _shaderGraph: ShaderGraph?; public var shaderGraph: ShaderGraph { get { _shaderGraph ?? _missing() } set { _shaderGraph = newValue } }
  public var inputValues: [String : MaterialParameters.Value] = [:]
  init() {}
} }
public struct PortalComponent: @unchecked Sendable {
  public var targetEntity: Entity? = nil
  public var lightingBlendDistance: Float = 0
  public var clippingMode: PortalComponent.ClippingMode = .disabled
  public var crossingMode: PortalComponent.CrossingMode = .disabled
  public var clippingPlane: PortalComponent.ClippingPlane? = nil
  public init(target: Entity, clippingMode: PortalComponent.ClippingMode, crossingMode: PortalComponent.CrossingMode) { self.clippingMode = clippingMode; self.crossingMode = crossingMode }
  public init(target: Entity, clippingPlane: PortalComponent.ClippingPlane?) { self.clippingPlane = clippingPlane }
  public init(target: Entity, plane: PortalComponent.Plane, options: PortalComponent.Options) {  }
  init() {}
  public static func makePortal(surfaceStyle: PortalComponent.SurfaceStyle, boundaryStyle: PortalComponent.BoundaryStyle, boundaryMode: PortalComponent.BoundaryMode) -> PortalComponent.Portal { _missing("makePortal") }
  public static func configure(world: Entity, portalEntity: Entity, surfaceStyle: PortalComponent.SurfaceStyle, boundaryStyle: PortalComponent.BoundaryStyle, boundaryMode: PortalComponent.BoundaryMode) {  }
}
extension PortalComponent { public struct Volume: @unchecked Sendable {
  public var extents: SIMD3<Float> = .zero
  public var position: SIMD3<Float> = .zero
  public init(position: SIMD3<Float>, extents: SIMD3<Float>) { self.position = position; self.extents = extents }
  init() {}
} }
extension PortalComponent { public enum ClippingMode: Sendable {
  case volume(PortalComponent.Volume)
  case disabled
  case plane(PortalComponent.Plane)
} }
extension PortalComponent { public enum CrossingMode: Sendable {
  case volume(PortalComponent.Volume)
  case disabled
  case plane(PortalComponent.Plane)
} }
extension PortalComponent { public enum BoundaryMode: Sendable {
  case clippingAndCrossing
  case clippingOnly
  case crossingOnly
  case none
} }
extension PortalComponent { public struct BoundaryStyle: @unchecked Sendable {
  init() {}
  public static func enclosingBox(depth: Float) -> PortalComponent.BoundaryStyle { _missing("enclosingBox") }
  public static func infinitePlane() -> PortalComponent.BoundaryStyle { _missing("infinitePlane") }
} }
extension PortalComponent { public struct Plane: @unchecked Sendable {
  public var position: SIMD3<Float> = .zero
  public var normal: SIMD3<Float> = .zero
  public static var positiveX: PortalComponent.Plane { _missing() }
  public static var negativeX: PortalComponent.Plane { _missing() }
  public static var positiveY: PortalComponent.Plane { _missing() }
  public static var negativeY: PortalComponent.Plane { _missing() }
  public static var positiveZ: PortalComponent.Plane { _missing() }
  public static var negativeZ: PortalComponent.Plane { _missing() }
  public init(position: SIMD3<Float>, normal: SIMD3<Float>) { self.position = position; self.normal = normal }
  init() {}
} }
extension PortalComponent { public struct ClippingPlane: @unchecked Sendable {
  public var normal: SIMD3<Float> = .zero
  public var position: SIMD3<Float> = .zero
  public init(position: SIMD3<Float>, normal: SIMD3<Float>) { self.position = position; self.normal = normal }
  init() {}
} }
extension PortalComponent { public struct Options: @unchecked Sendable {
  public static var allowCrossing: PortalComponent.Options { _missing() }
  public static var clipContents: PortalComponent.Options { _missing() }
  init() {}
} }
extension PortalComponent { public struct SurfaceStyle: @unchecked Sendable {
  public var height: Float = 0
  public var width: Float = 0
  public init(width: Float, height: Float) { self.width = width; self.height = height }
  init() {}
} }
extension PortalComponent { public struct Portal: @unchecked Sendable {
  private var _portalEntity: Entity?; public var portalEntity: Entity { get { _portalEntity ?? _missing() } set { _portalEntity = newValue } }
  private var _worldEntity: Entity?; public var worldEntity: Entity { get { _worldEntity ?? _missing() } set { _worldEntity = newValue } }
  init() {}
} }
public struct WorldComponent: @unchecked Sendable {
  public init() {  }
}
public struct PortalCrossingComponent: @unchecked Sendable {
  public init() {  }
}
extension TextureResource {
  public func copy(to: any MTLTexture) throws { throw _unavailable() }
  public func copyAsync(to: any MTLTexture, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
}
extension TextureResource { public struct Contents: @unchecked Sendable {
  public init(mipmapLevels: [TextureResource.Contents.MipmapLevel]) {  }
  init() {}
} }
extension TextureResource.Contents { public struct MipmapLevel: @unchecked Sendable {
  init() {}
  public static func mip(data: Data, bytesPerRow: Int) -> TextureResource.Contents.MipmapLevel { _missing("mip") }
  public static func mip(data: Data, bytesPerRow: Int, bytesPerImage: Int) -> TextureResource.Contents.MipmapLevel { _missing("mip") }
  public static func mip(slices: [TextureResource.Contents.Slice]) -> TextureResource.Contents.MipmapLevel { _missing("mip") }
  public static func mip(unsafeBuffer: any MTLBuffer, offset: Int, size: Int, bytesPerRow: Int) -> TextureResource.Contents.MipmapLevel { _missing("mip") }
  public static func mip(unsafeBuffer: any MTLBuffer, offset: Int, size: Int, bytesPerRow: Int, bytesPerImage: Int) -> TextureResource.Contents.MipmapLevel { _missing("mip") }
} }
extension TextureResource.Contents { public struct Slice: @unchecked Sendable {
  init() {}
  public static func slice(data: Data, bytesPerRow: Int) -> TextureResource.Contents.Slice { _missing("slice") }
  public static func slice(unsafeBuffer: any MTLBuffer, offset: Int, size: Int, bytesPerRow: Int) -> TextureResource.Contents.Slice { _missing("slice") }
} }
extension TextureResource { public struct Format: @unchecked Sendable {
  init() {}
  public static func color(_ a: TextureResource.Format.ColorSpace, pixelFormat: MTLPixelFormat) -> TextureResource.Format { _missing("color") }
  public static func normal(_ a: TextureResource.Format.NormalEncoding, pixelFormat: MTLPixelFormat) -> TextureResource.Format { _missing("normal") }
  public static func raw(pixelFormat: MTLPixelFormat) -> TextureResource.Format { _missing("raw") }
} }
extension TextureResource.Format { public enum ColorSpace: Sendable {
  case displayP3
} }
extension TextureResource.Format { public enum NormalEncoding: Sendable {
  case wy
  case xy
} }
extension TextureResource { public struct Compression: @unchecked Sendable {
  public static var `default`: TextureResource.Compression { _missing() }
  public static var none: TextureResource.Compression { _missing() }
  init() {}
  public static func astc(blockSize: TextureResource.Compression.ASTCBlockSize, quality: TextureResource.Compression.ASTCQuality) -> TextureResource.Compression { _missing("astc") }
} }
extension TextureResource.Compression { public enum ASTCBlockSize: Sendable {
  case block4x4
  case block5x4
  case block5x5
  case block6x5
  case block6x6
  case block8x5
  case block8x6
  case block8x8
  case block10x10
  case block10x5
  case block10x6
  case block10x8
  case block12x10
  case block12x12
} }
extension TextureResource.Compression { public enum ASTCQuality: Sendable {
  case exhaustive
  case fast
  case high
  case normal
} }
extension TextureResource { public struct Dimensions2D: @unchecked Sendable {
  init() {}
  public static func dimensions(width: Int, height: Int) -> TextureResource.Dimensions2D { _missing("dimensions") }
} }
extension TextureResource { public struct DimensionsCube: @unchecked Sendable {
  init() {}
  public static func dimensions(faceSize: Int) -> TextureResource.DimensionsCube { _missing("dimensions") }
} }
extension TextureResource { public struct Dimensions2DArray: @unchecked Sendable {
  init() {}
  public static func dimensions(width: Int, height: Int, length: Int) -> TextureResource.Dimensions2DArray { _missing("dimensions") }
} }
extension TextureResource { public struct Dimensions3D: @unchecked Sendable {
  init() {}
  public static func dimensions(width: Int, height: Int, depth: Int) -> TextureResource.Dimensions3D { _missing("dimensions") }
} }
extension TextureResource { open class DrawableQueue: NSObject, @unchecked Sendable {
  open var allowsNextDrawableTimeout: Bool = false
  open var height: Int = 0
  open var mipmapsMode: TextureResource.MipmapsMode = .none
  private var _pixelFormat: MTLPixelFormat?; open var pixelFormat: MTLPixelFormat { get { _pixelFormat ?? _missing() } set { _pixelFormat = newValue } }
  private var _usage: MTLTextureUsage?; open var usage: MTLTextureUsage { get { _usage ?? _missing() } set { _usage = newValue } }
  open var width: Int = 0
  public convenience init(_ a: TextureResource.DrawableQueue.Descriptor) throws { self.init() }
  open func nextDrawable() throws -> TextureResource.Drawable { throw _unavailable() }
} }
extension TextureResource.DrawableQueue { public struct Descriptor: @unchecked Sendable {
  public var height: Int = 0
  public var mipmapsMode: TextureResource.MipmapsMode = .none
  private var _pixelFormat: MTLPixelFormat?; public var pixelFormat: MTLPixelFormat { get { _pixelFormat ?? _missing() } set { _pixelFormat = newValue } }
  private var _timeout: Duration?; public var timeout: Duration { get { _timeout ?? _missing() } set { _timeout = newValue } }
  private var _usage: MTLTextureUsage?; public var usage: MTLTextureUsage { get { _usage ?? _missing() } set { _usage = newValue } }
  public var width: Int = 0
  public init(pixelFormat: MTLPixelFormat, width: Int, height: Int, usage: MTLTextureUsage, mipmapsMode: TextureResource.MipmapsMode) { self.pixelFormat = pixelFormat; self.width = width; self.height = height; self.usage = usage; self.mipmapsMode = mipmapsMode }
  public init(pixelFormat: MTLPixelFormat, width: Int, height: Int, usage: MTLTextureUsage, mipmapsMode: TextureResource.MipmapsMode, timeout: Duration) { self.pixelFormat = pixelFormat; self.width = width; self.height = height; self.usage = usage; self.mipmapsMode = mipmapsMode; self.timeout = timeout }
  init() {}
} }
extension TextureResource { open class Drawable: NSObject, @unchecked Sendable {
  private var _drawableQueue: TextureResource.DrawableQueue?; open var drawableQueue: TextureResource.DrawableQueue { get { _drawableQueue ?? _missing() } set { _drawableQueue = newValue } }
  private var _texture: (any MTLTexture)?; open var texture: any MTLTexture { get { _texture ?? _missing() } set { _texture = newValue } }
  open func present() {  }
  open func presentOnSceneUpdate() {  }
} }
open class LowLevelTexture: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelTexture.Descriptor?; open var descriptor: LowLevelTexture.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  public convenience init(deviceResource: LowLevelDeviceResource, using: (any MTLCommandBuffer)?) throws { self.init() }
  public convenience init(descriptor: LowLevelTexture.Descriptor) throws { self.init(); self.descriptor = descriptor }
  open func read() -> any MTLTexture { _missing("read") }
  open func replace(deviceResource: LowLevelDeviceResource, using: (any MTLCommandBuffer)?) {  }
  open func replace(using: any MTLCommandBuffer) -> any MTLTexture { _missing("replace") }
}
extension LowLevelTexture { public struct Descriptor: @unchecked Sendable {
  public var arrayLength: Int = 0
  public var depth: Int = 0
  public var height: Int = 0
  public var mipmapLevelCount: Int = 0
  private var _pixelFormat: MTLPixelFormat?; public var pixelFormat: MTLPixelFormat { get { _pixelFormat ?? _missing() } set { _pixelFormat = newValue } }
  private var _textureUsage: MTLTextureUsage?; public var textureUsage: MTLTextureUsage { get { _textureUsage ?? _missing() } set { _textureUsage = newValue } }
  public var width: Int = 0
  public init(_ a: MTLTextureDescriptor) {  }
  init() {}
} }
public struct ShaderGraphMaterial: @unchecked Sendable {
  private var _program: ShaderGraphMaterial.Program?; public var program: ShaderGraphMaterial.Program { get { _program ?? _missing() } set { _program = newValue } }
  public var readsDepth: Bool = false
  public var writesDepth: Bool = false
  public var parameterNames: [String] = []
  public init(materialXLabel: String, data: Data) async throws {  }
  public init(named: String, from: URL) async throws {  }
  public init(named: String, from: Data) async throws {  }
  public init(named: String, from: String, in c: Bundle?) async throws {  }
  public init(program: ShaderGraphMaterial.Program) { self.program = program }
  init() {}
  public func getParameter(handle: MaterialParameters.Handle) -> MaterialParameters.Value? { nil }
  public func getParameter(name: String) -> MaterialParameters.Value? { nil }
  public func setParameter(handle: MaterialParameters.Handle, value: MaterialParameters.Value) throws { throw _unavailable() }
  public func setParameter(name: String, value: MaterialParameters.Value) throws { throw _unavailable() }
  public static func parameterHandle(name: String) -> MaterialParameters.Handle { _missing("parameterHandle") }
}
extension MaterialParameterTypes { public enum BlendMode: Sendable {
  case add
  case alpha
} }
extension ShaderGraphMaterial { public struct Program: @unchecked Sendable {
  private var _descriptor: ShaderGraphMaterial.Program.Descriptor?; public var descriptor: ShaderGraphMaterial.Program.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  public init(descriptor: ShaderGraphMaterial.Program.Descriptor) async throws { self.descriptor = descriptor }
  init() {}
} }
extension ShaderGraphMaterial.Program { public struct Descriptor: @unchecked Sendable {
  private var _shaderGraph: ShaderGraph?; public var shaderGraph: ShaderGraph { get { _shaderGraph ?? _missing() } set { _shaderGraph = newValue } }
  public var inputValues: [String : MaterialParameters.Value] = [:]
  private var _lightingModel: LightingModel?; public var lightingModel: LightingModel { get { _lightingModel ?? _missing() } set { _lightingModel = newValue } }
  public var blendMode: MaterialParameterTypes.BlendMode? = nil
  public var isColorDitheringEnabled: Bool = false
  init() {}
} }
extension ShaderGraphMaterial { public enum Error: Swift.Error, Sendable {
  case incorrectTypeForParameterName
  case parameterNameNotFound
} }
extension ShaderGraphMaterial { public enum LoadError: Swift.Error, Sendable {
  case invalidTypeFound
  case invalidURL
  case materialNameNotFound
  case resourceShareFailed
} }
open class ShaderGraph: NSObject, @unchecked Sendable {
  private var _arguments: ShaderGraph.Node?; open var arguments: ShaderGraph.Node { get { _arguments ?? _missing() } set { _arguments = newValue } }
  open var edges: [ShaderGraph.Edge] = []
  open var functionConstantInputs: [String] = []
  open var inputs: [ShaderGraph.NodeDefinition.Input] = []
  open var nodes: [String : ShaderGraph.Node] = [:]
  open var outputs: [ShaderGraph.NodeDefinition.Output] = []
  open var primvarMappings: [String : ShaderGraph.TextureCoordinate] = [:]
  private var _results: ShaderGraph.Node?; open var results: ShaderGraph.Node { get { _results ?? _missing() } set { _results = newValue } }
  public convenience init(from: Data) throws { self.init() }
  public convenience init(named: String, inputs: [ShaderGraph.NodeDefinition.Input], outputs: [ShaderGraph.NodeDefinition.Output]) throws { self.init(); self.inputs = inputs; self.outputs = outputs }
  public convenience init(named: String, inputs: [ShaderGraph.NodeDefinition.Input], outputs: [ShaderGraph.NodeDefinition.Output], nodeLibrary: ShaderGraph.NodeLibrary) throws { self.init(); self.inputs = inputs; self.outputs = outputs }
  open func addConstant(_ a: ShaderGraph.Value) throws -> String { throw _unavailable() }
  open func addConstant(_ a: ShaderGraph.Value, named: String) throws -> String { throw _unavailable() }
  open func addEdge(_ a: ShaderGraph.Edge) throws { throw _unavailable() }
  open func addNode(_ a: ShaderGraph.Node) throws -> String { throw _unavailable() }
  open func canAddEdge(_ a: ShaderGraph.Edge) -> Bool { false }
  open func canAddNode(_ a: ShaderGraph.Node) -> Bool { false }
  open func containsEdge(_ a: ShaderGraph.Edge) -> Bool { false }
  open func encode() throws -> Data { throw _unavailable() }
  open func removeEdge(_ a: ShaderGraph.Edge) throws { throw _unavailable() }
  open func removeNode(_ a: String) throws { throw _unavailable() }
  open func replace(nodes: [String : ShaderGraph.Node], edges: [ShaderGraph.Edge]) throws { throw _unavailable() }
  open func updateNode(_ a: ShaderGraph.Node, forKey: String) throws { throw _unavailable() }
  open func validate() -> Bool { false }
  open func validateAddingEdge(_ a: ShaderGraph.Edge) throws { throw _unavailable() }
  open func validateAddingNode(_ a: ShaderGraph.Node) throws { throw _unavailable() }
}
extension ShaderGraph { open class NodeLibrary: NSObject, @unchecked Sendable {
  private var _version: ShaderGraph.NodeLibrary.Version?; open var version: ShaderGraph.NodeLibrary.Version { get { _version ?? _missing() } set { _version = newValue } }
  public convenience init(version: ShaderGraph.NodeLibrary.Version) { self.init(); self.version = version }
  open func definition(named: String) -> ShaderGraph.NodeDefinition? { nil }
  open func definitions(function: String, input: ShaderGraph.DataType) -> [ShaderGraph.NodeDefinition] { [] }
  open func definitions(function: String, output: ShaderGraph.DataType) -> [ShaderGraph.NodeDefinition] { [] }
  open func makeNode(from: ShaderGraph.NodeDefinition) throws -> ShaderGraph.Node { throw _unavailable() }
} }
extension ShaderGraph.NodeLibrary { public struct Version: @unchecked Sendable {
  public static var `default`: ShaderGraph.NodeLibrary.Version { _missing() }
  public static var materialX138: ShaderGraph.NodeLibrary.Version { _missing() }
  public static var materialX139: ShaderGraph.NodeLibrary.Version { _missing() }
  init() {}
} }
extension ShaderGraph { public struct Edge: @unchecked Sendable {
  public var from: String = ""
  public var inputNode: String = ""
  public var inputPort: String = ""
  public var outputNode: String = ""
  public var outputPort: String? = nil
  public var to: String = ""
  public init(outputNode: String, outputPort: String?, inputNode: String, inputPort: String) { self.outputNode = outputNode; self.outputPort = outputPort; self.inputNode = inputNode; self.inputPort = inputPort }
  init() {}
} }
extension ShaderGraph { public struct Node: @unchecked Sendable {
  private var _data: ShaderGraph.Node.NodeData?; public var data: ShaderGraph.Node.NodeData { get { _data ?? _missing() } set { _data = newValue } }
  public var name: String = ""
  public init(name: String, data: ShaderGraph.Node.NodeData) { self.name = name; self.data = data }
  init() {}
} }
extension ShaderGraph.Node { public enum NodeData: Sendable {
  case constant(ShaderGraph.Value)
  case definition(ShaderGraph.NodeDefinition)
  case graph(ShaderGraph)
} }
extension ShaderGraph { public struct NodeDefinition: @unchecked Sendable {
  public var availability: [ShaderGraph.NodeDefinition.Platform : ShaderGraph.NodeDefinition.Availability] = [:]
  public var functionalName: String = ""
  public var group: String? = nil
  public var inputs: [ShaderGraph.NodeDefinition.Input] = []
  public var name: String = ""
  public var outputs: [ShaderGraph.NodeDefinition.Output] = []
  init() {}
  public func isAvailable(on: ShaderGraph.NodeDefinition.Platform, version: OperatingSystemVersion?) -> Bool { false }
} }
extension ShaderGraph.NodeDefinition { public struct Input: @unchecked Sendable {
  public var defaultValue: ShaderGraph.Value? = nil
  public var isUniform: Bool = false
  public var name: String = ""
  public var semanticType: ShaderGraph.NodeDefinition.SemanticType? = nil
  public var type: ShaderGraph.DataType = .bool
  public init(name: String, type: ShaderGraph.DataType, isUniform: Bool, semanticType: ShaderGraph.NodeDefinition.SemanticType?, defaultValue: ShaderGraph.Value?) { self.name = name; self.type = type; self.isUniform = isUniform; self.semanticType = semanticType; self.defaultValue = defaultValue }
  init() {}
} }
extension ShaderGraph.NodeDefinition { public struct Output: @unchecked Sendable {
  public var defaultValue: ShaderGraph.Value? = nil
  public var name: String = ""
  public var semanticType: ShaderGraph.NodeDefinition.SemanticType? = nil
  public var type: ShaderGraph.DataType = .bool
  public init(name: String, type: ShaderGraph.DataType, semanticType: ShaderGraph.NodeDefinition.SemanticType?, defaultValue: ShaderGraph.Value?) { self.name = name; self.type = type; self.semanticType = semanticType; self.defaultValue = defaultValue }
  init() {}
} }
extension ShaderGraph.NodeDefinition { public struct SemanticType: @unchecked Sendable {
  public var name: String = ""
  public var values: [String]? = nil
  public init(name: String, values: [String]?) { self.name = name; self.values = values }
  init() {}
} }
extension ShaderGraph.NodeDefinition { public enum Availability: Sendable {
  case available(introduced: OperatingSystemVersion?, deprecated: OperatingSystemVersion?, obsoleted: OperatingSystemVersion?)
  case unavailable
} }
extension ShaderGraph.NodeDefinition { public enum Platform: Sendable {
  case iOS
  case macOS
  case tvOS
  case visionOS
  case watchOS
} }
extension ShaderGraph { public enum DataType: Sendable {
  case bool
  case cgColor3
  case cgColor4
  case float
  case float2
  case float2x2
  case float3
  case float3x3
  case float4
  case float4x4
  case geometryModifier
  case half
  case half2
  case half2x2
  case half3
  case half3x3
  case half4
  case half4x4
  case int
  case int2
  case int3
  case int4
  case postLightingShader
  case string
  case surfaceShader
  case texture
  case uchar
  case uint
} }
extension ShaderGraph { public enum TextureCoordinate: Sendable {
  case uv0
  case uv1
  case uv2
  case uv3
  case uv4
  case uv5
  case uv6
  case uv7
} }
extension ShaderGraph { public enum Value: Sendable {
  case bool(Bool)
  case cgColor3(CGColor)
  case cgColor4(CGColor)
  case float(Float)
  case float2(SIMD2<Float>)
  case float2x2(simd_float2x2)
  case float3(SIMD3<Float>)
  case float3x3(simd_float3x3)
  case float4(SIMD4<Float>)
  case float4x4(simd_float4x4)
  case half(Float16)
  case half2(SIMD2<Float16>)
  case half3(SIMD3<Float16>)
  case half4(SIMD4<Float16>)
  case int(Int32)
  case int2(SIMD2<Int32>)
  case int3(SIMD3<Int32>)
  case int4(SIMD4<Int32>)
  case string(String)
  case uchar(UInt8)
  case uint(UInt32)
  public var dataType: ShaderGraph.DataType { .bool }
} }
public struct CustomMaterial: @unchecked Sendable {
  private var _baseColor: CustomMaterial.BaseColor?; public var baseColor: CustomMaterial.BaseColor { get { _baseColor ?? _missing() } set { _baseColor = newValue } }
  private var _roughness: CustomMaterial.Roughness?; public var roughness: CustomMaterial.Roughness { get { _roughness ?? _missing() } set { _roughness = newValue } }
  private var _metallic: CustomMaterial.Metallic?; public var metallic: CustomMaterial.Metallic { get { _metallic ?? _missing() } set { _metallic = newValue } }
  private var _normal: CustomMaterial.Normal?; public var normal: CustomMaterial.Normal { get { _normal ?? _missing() } set { _normal = newValue } }
  private var _emissiveColor: CustomMaterial.EmissiveColor?; public var emissiveColor: CustomMaterial.EmissiveColor { get { _emissiveColor ?? _missing() } set { _emissiveColor = newValue } }
  private var _ambientOcclusion: CustomMaterial.AmbientOcclusion?; public var ambientOcclusion: CustomMaterial.AmbientOcclusion { get { _ambientOcclusion ?? _missing() } set { _ambientOcclusion = newValue } }
  private var _specular: CustomMaterial.Specular?; public var specular: CustomMaterial.Specular { get { _specular ?? _missing() } set { _specular = newValue } }
  private var _clearcoat: CustomMaterial.Clearcoat?; public var clearcoat: CustomMaterial.Clearcoat { get { _clearcoat ?? _missing() } set { _clearcoat = newValue } }
  private var _clearcoatRoughness: CustomMaterial.ClearcoatRoughness?; public var clearcoatRoughness: CustomMaterial.ClearcoatRoughness { get { _clearcoatRoughness ?? _missing() } set { _clearcoatRoughness = newValue } }
  private var _clearcoatNormal: CustomMaterial.ClearcoatNormal?; public var clearcoatNormal: CustomMaterial.ClearcoatNormal { get { _clearcoatNormal ?? _missing() } set { _clearcoatNormal = newValue } }
  public var opacityThreshold: Float? = nil
  public var blending: CustomMaterial.Blending = .opaque
  private var _program: CustomMaterial.Program?; public var program: CustomMaterial.Program { get { _program ?? _missing() } set { _program = newValue } }
  private var _custom: CustomMaterial.Custom?; public var custom: CustomMaterial.Custom { get { _custom ?? _missing() } set { _custom = newValue } }
  public var lightingModel: CustomMaterial.LightingModel = .lit
  public static var supportsMutableUniformsResources: Bool { false }
  public var readsDepth: Bool = false
  public var writesDepth: Bool = false
  public init(from: any Material, geometryModifier: CustomMaterial.GeometryModifier) throws {  }
  public init(from: any Material, surfaceShader: CustomMaterial.SurfaceShader, geometryModifier: CustomMaterial.GeometryModifier?) throws {  }
  public init(surfaceShader: CustomMaterial.SurfaceShader, geometryModifier: CustomMaterial.GeometryModifier?, lightingModel: CustomMaterial.LightingModel) throws { self.lightingModel = lightingModel }
  public init(program: CustomMaterial.Program) { self.program = program }
  init() {}
}
extension CustomMaterial { public struct BaseColor: @unchecked Sendable {
  public var tint: UIColor = .clear
  public init(_ a: PhysicallyBasedMaterial.BaseColor) {  }
  init() {}
} }
extension CustomMaterial { public struct Roughness: @unchecked Sendable {
  public var scale: Float = 0
  public init(floatLiteral: Float) {  }
  public init(_ a: PhysicallyBasedMaterial.Roughness) {  }
  init() {}
} }
extension CustomMaterial { public struct Metallic: @unchecked Sendable {
  public var scale: Float = 0
  public init(floatLiteral: Float) {  }
  public init(_ a: PhysicallyBasedMaterial.Metallic) {  }
  init() {}
} }
extension CustomMaterial { public struct Normal: @unchecked Sendable {
  public init(_ a: PhysicallyBasedMaterial.Normal) {  }
  init() {}
} }
extension CustomMaterial { public struct EmissiveColor: @unchecked Sendable {
  public var color: UIColor = .clear
  public init(_ a: PhysicallyBasedMaterial.EmissiveColor) {  }
  init() {}
} }
extension CustomMaterial { public struct AmbientOcclusion: @unchecked Sendable {
  public init(_ a: PhysicallyBasedMaterial.AmbientOcclusion) {  }
  init() {}
} }
extension CustomMaterial { public struct Specular: @unchecked Sendable {
  public var scale: Float = 0
  public init(floatLiteral: Float) {  }
  public init(_ a: PhysicallyBasedMaterial.Specular) {  }
  init() {}
} }
extension CustomMaterial { public struct Clearcoat: @unchecked Sendable {
  public var scale: Float = 0
  public init(floatLiteral: Float) {  }
  public init(_ a: PhysicallyBasedMaterial.Clearcoat) {  }
  init() {}
} }
extension CustomMaterial { public struct ClearcoatNormal: @unchecked Sendable {
  public init(_ a: PhysicallyBasedMaterial.ClearcoatNormal) {  }
  init() {}
} }
extension CustomMaterial { public struct ClearcoatRoughness: @unchecked Sendable {
  public var scale: Float = 0
  public init(floatLiteral: Float) {  }
  public init(_ a: PhysicallyBasedMaterial.ClearcoatRoughness) {  }
  init() {}
} }
extension CustomMaterial { public struct Custom: @unchecked Sendable {
  public var value: SIMD4<Float> = .zero
  init() {}
} }
extension CustomMaterial { public struct CustomMaterialTexture: @unchecked Sendable {
  private var _resource: TextureResource?; public var resource: TextureResource { get { _resource ?? _missing() } set { _resource = newValue } }
  public init(_ a: TextureResource) {  }
  public init(_ a: MaterialParameters.Texture) {  }
  init() {}
} }
extension CustomMaterial { public enum Blending: Sendable {
  case opaque
  case transparent(opacity: CustomMaterial.Opacity)
} }
extension CustomMaterial { public struct Opacity: @unchecked Sendable {
  public var scale: Float = 0
  public init(floatLiteral: Float) {  }
  public init(_ a: PhysicallyBasedMaterial.Opacity) {  }
  init() {}
} }
extension CustomMaterial { open class Program: NSObject, @unchecked Sendable {
  private var _descriptor: CustomMaterial.Program.Descriptor?; open var descriptor: CustomMaterial.Program.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  open var geometryModifier: CustomMaterial.GeometryModifier? = nil
  private var _surfaceShader: CustomMaterial.SurfaceShader?; open var surfaceShader: CustomMaterial.SurfaceShader { get { _surfaceShader ?? _missing() } set { _surfaceShader = newValue } }
  public convenience init(surfaceShader: CustomMaterial.SurfaceShader, geometryModifier: CustomMaterial.GeometryModifier?, descriptor: CustomMaterial.Program.Descriptor) async throws { self.init(); self.surfaceShader = surfaceShader; self.geometryModifier = geometryModifier; self.descriptor = descriptor }
} }
extension CustomMaterial.Program { public struct Descriptor: @unchecked Sendable {
  public var blendMode: MaterialParameterTypes.BlendMode? = nil
  public var lightingModel: CustomMaterial.LightingModel = .lit
  public init() {  }
} }
extension CustomMaterial { public struct GeometryModifier: @unchecked Sendable {
  public var name: String = ""
  init() {}
} }
extension CustomMaterial { public struct SurfaceShader: @unchecked Sendable {
  public var name: String = ""
  init() {}
} }
extension CustomMaterial { public enum LightingModel: Sendable {
  case lit
  case clearcoat
  case unlit
} }
extension CustomMaterial { public struct ResourceStorage: @unchecked Sendable {
  init() {}
} }
public protocol MaterialFunction {
  var name: String { get }
}
extension MaterialFunction {
  public var name: String { "" }
}
public enum CustomShaderStage: Sendable {
  case geometryModifier
  case surfaceShader
}
public struct VideoMaterial: @unchecked Sendable {
  public var avPlayer: AVPlayer? = nil
  private var _controller: VideoPlaybackController?; public var controller: VideoPlaybackController { get { _controller ?? _missing() } set { _controller = newValue } }
  public var readsDepth: Bool = false
  public var writesDepth: Bool = false
  public init(avPlayer: AVPlayer) { self.avPlayer = avPlayer }
  init() {}
}
public enum CustomMaterialError: Swift.Error, Sendable {
  case defaultSurfaceShaderForMaterialNotFound
  case geometryModifierFunctionNotFound
  case surfaceShaderFunctionNotFound
}
extension MaterialParameters { public struct Handle: @unchecked Sendable {
  init() {}
} }
extension MaterialParameters { public enum Value: Sendable {
  case bool(Bool)
  case color(CGColor)
  case float(Float)
  case float2x2(float2x2)
  case float3x3(float3x3)
  case float4x4(float4x4)
  case int(Int32)
  case simd2Float(SIMD2<Float>)
  case simd3Float(SIMD3<Float>)
  case simd4Float(SIMD4<Float>)
  case texture(MaterialParameters.Texture)
  case textureResource(TextureResource)
  public var colorValue: UIColor? { nil }
} }
public struct RenderLayerComponent: @unchecked Sendable {
  private var _layers: RenderLayer.Set?; public var layers: RenderLayer.Set { get { _layers ?? _missing() } set { _layers = newValue } }
  public static var defaultLayer: RenderLayerComponent { _missing() }
  public init(layer: RenderLayer) {  }
  public init(layers: RenderLayer.Set) { self.layers = layers }
  public init(_ a: RenderLayer...) {  }
  init() {}
}
public struct RenderLayer: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let defaultLayer = RenderLayer(rawValue: "defaultLayer")
}
extension RenderLayer { public struct Set: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  public init() {  }
  public init<S>(_ a: S) {  }
  public func contains(_ a: RenderLayer) -> Bool { false }
  public func insert(_ a: RenderLayer) -> (inserted: Bool, memberAfterInsert: RenderLayer) { _missing("insert") }
  public func remove(_ a: RenderLayer) -> RenderLayer? { nil }
} }
public struct ClippingComponent: @unchecked Sendable {
  public var shouldClipChildren: Bool = false
  public var shouldClipSelf: Bool = false
  private var _bounds: BoundingBox?; public var bounds: BoundingBox { get { _bounds ?? _missing() } set { _bounds = newValue } }
  private var _featheredEdge: ClippingComponent.FeatheredEdge?; public var featheredEdge: ClippingComponent.FeatheredEdge { get { _featheredEdge ?? _missing() } set { _featheredEdge = newValue } }
  public init(bounds: BoundingBox) { self.bounds = bounds }
  init() {}
}
extension ClippingComponent { public struct FeatheredEdge: @unchecked Sendable {
  public static var none: ClippingComponent.FeatheredEdge { _missing() }
  public var positiveEdgeInset: SIMD3<Float> = .zero
  public var negativeEdgeInset: SIMD3<Float> = .zero
  public var falloff: ClippingComponent.FeatheredEdge.Falloff = .linear
  public init(symmetricEdgeInset: SIMD3<Float>, falloff: ClippingComponent.FeatheredEdge.Falloff) { self.falloff = falloff }
  init() {}
} }
extension ClippingComponent.FeatheredEdge { public enum Falloff: Sendable {
  case linear
  case cubic
} }
public struct OcclusionCullingComponent: @unchecked Sendable {
  public var isEnabled: Bool = false
  public init(isEnabled: Bool) { self.isEnabled = isEnabled }
  init() {}
}
public struct PhysicallyBasedDecalComponent: @unchecked Sendable {
  public var opacity: PhysicallyBasedMaterial.Opacity? = nil
  public var baseColor: PhysicallyBasedMaterial.BaseColor? = nil
  public var emissive: PhysicallyBasedMaterial.EmissiveColor? = nil
  public var metallic: PhysicallyBasedMaterial.Metallic? = nil
  public var normal: PhysicallyBasedMaterial.Normal? = nil
  public var roughness: PhysicallyBasedMaterial.Roughness? = nil
  public var specular: PhysicallyBasedMaterial.Specular? = nil
  private var _layers: RenderLayer.Set?; public var layers: RenderLayer.Set { get { _layers ?? _missing() } set { _layers = newValue } }
  public var sortOrder: Int32 = 0
  public var receiverEntities: Set<Entity> = []
  public var bounds: SIMD3<Float> = .zero
  public init(baseColor: PhysicallyBasedMaterial.BaseColor) { self.baseColor = baseColor }
  public init() {  }
}
extension AnchoringComponent.Target.HandLocation {
  public static func joint(for a: AnchoringComponent.Target.HandLocation.HandJoint) -> AnchoringComponent.Target.HandLocation { _missing("joint") }
}
extension AnchoringComponent.Target.HandLocation { public struct HandJoint: @unchecked Sendable {
  public static var forearmArm: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var forearmWrist: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var indexFingerIntermediateBase: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var indexFingerIntermediateTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var indexFingerKnuckle: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var indexFingerMetacarpal: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var indexFingerTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var littleFingerIntermediateBase: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var littleFingerIntermediateTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var littleFingerKnuckle: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var littleFingerMetacarpal: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var littleFingerTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var middleFingerIntermediateBase: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var middleFingerIntermediateTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var middleFingerKnuckle: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var middleFingerMetacarpal: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var middleFingerTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var ringFingerIntermediateBase: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var ringFingerIntermediateTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var ringFingerKnuckle: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var ringFingerMetacarpal: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var ringFingerTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var thumbIntermediateBase: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var thumbIntermediateTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var thumbKnuckle: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var thumbTip: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  public static var wrist: AnchoringComponent.Target.HandLocation.HandJoint { _missing() }
  init() {}
} }
extension AnchoringComponent { public struct AccessoryAnchoringSource: @unchecked Sendable {
  public var underlyingAccessory: Accessory? = nil
  public var accessoryLocations: [AnchoringComponent.AccessoryLocation] = []
  public init(type: AnchoringComponent.AccessoryAnchoringSource.AccessoryType, location: String?) {  }
  public init(accessory: Accessory) throws {  }
  public init(device: any GCDevice) async throws {  }
  init() {}
  public func locationName(named: String) -> AnchoringComponent.AccessoryLocation? { nil }
} }
extension AnchoringComponent.AccessoryAnchoringSource { public struct AccessoryType: @unchecked Sendable {
  public static var eitherController: AnchoringComponent.AccessoryAnchoringSource.AccessoryType { _missing() }
  public static var leftController: AnchoringComponent.AccessoryAnchoringSource.AccessoryType { _missing() }
  public static var rightController: AnchoringComponent.AccessoryAnchoringSource.AccessoryType { _missing() }
  public static var stylus: AnchoringComponent.AccessoryAnchoringSource.AccessoryType { _missing() }
  public var identifier: String = ""
  public var chirality: AnchoringComponent.Target.Chirality = .either
  public init(identifier: String, chirality: AnchoringComponent.Target.Chirality) { self.identifier = identifier; self.chirality = chirality }
  init() {}
} }
extension AnchoringComponent { public struct AccessoryLocation: @unchecked Sendable {
  public var name: String? = nil
  public static var origin: AnchoringComponent.AccessoryLocation { _missing() }
  init() {}
} }
extension AnchoringComponent { public struct ImageAnchoringSource: @unchecked Sendable {
  public init(_ a: URL, physicalSize: SIMD2<Float>) {  }
  public init(group: String, name: String) {  }
  init() {}
} }
extension AnchoringComponent { public struct ObjectAnchoringSource: @unchecked Sendable {
  public init(referenceObject: Data) {  }
  public init(_ a: URL) {  }
  public init(group: String, name: String) {  }
  public init(name: String, in b: Bundle) {  }
  init() {}
} }
public struct ARKitAnchorComponent: @unchecked Sendable {
  private var _arAnchor: ARAnchor?; public var arAnchor: ARAnchor { get { _arAnchor ?? _missing() } set { _arAnchor = newValue } }
  init() {}
}
open class SpatialTrackingSession: NSObject, @unchecked Sendable {
  open func run(_ a: SpatialTrackingSession.Configuration) async -> SpatialTrackingSession.UnavailableCapabilities? { nil }
  open func run(_ a: SpatialTrackingSession.Configuration, session: ARSession, arConfiguration: ARConfiguration) async -> SpatialTrackingSession.UnavailableCapabilities? { nil }
  open func stop() async {  }
}
extension SpatialTrackingSession { public struct Configuration: @unchecked Sendable {
  public init(tracking: Set<SpatialTrackingSession.Configuration.AnchorCapability>) {  }
  public init(tracking: Set<SpatialTrackingSession.Configuration.AnchorCapability>, sceneUnderstanding: Set<SpatialTrackingSession.Configuration.SceneUnderstandingCapability>) {  }
  public init(tracking: Set<SpatialTrackingSession.Configuration.AnchorCapability>, sceneUnderstanding: Set<SpatialTrackingSession.Configuration.SceneUnderstandingCapability>, camera: SpatialTrackingSession.Configuration.Camera) {  }
  init() {}
  public func arConfiguration() -> ARConfiguration? { nil }
  public func supportedConfiguration() -> SpatialTrackingSession.Configuration { _missing("supportedConfiguration") }
} }
extension SpatialTrackingSession.Configuration { public struct AnchorCapability: Hashable, @unchecked Sendable {
  public static var accessory: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var body: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var camera: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var face: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var hand: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var image: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var object: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var plane: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  public static var world: SpatialTrackingSession.Configuration.AnchorCapability { _missing() }
  init() {}
} }
extension SpatialTrackingSession.Configuration { public struct SceneUnderstandingCapability: Hashable, @unchecked Sendable {
  public static var collision: SpatialTrackingSession.Configuration.SceneUnderstandingCapability { _missing() }
  public static var occlusion: SpatialTrackingSession.Configuration.SceneUnderstandingCapability { _missing() }
  public static var physics: SpatialTrackingSession.Configuration.SceneUnderstandingCapability { _missing() }
  public static var shadow: SpatialTrackingSession.Configuration.SceneUnderstandingCapability { _missing() }
  init() {}
} }
extension SpatialTrackingSession.Configuration { public enum Camera: Sendable {
  case back
  case front
} }
extension SpatialTrackingSession { public struct UnavailableCapabilities: @unchecked Sendable {
  public var anchor: Set<SpatialTrackingSession.Configuration.AnchorCapability> = []
  public var missingAuthorizations: Set<ARKitSession.AuthorizationType> = []
  public var missingCameraAuthorization: Bool? = nil
  public var sceneUnderstanding: Set<SpatialTrackingSession.Configuration.SceneUnderstandingCapability> = []
  public init() {  }
} }
public struct BodyTrackingComponent: @unchecked Sendable {
  public var isPaused: Bool = false
  public var target: BodyTrackingComponent.Target = .`any`
  public init() {  }
  public init(_ a: BodyTrackingComponent.Target) {  }
}
extension BodyTrackingComponent { public enum Target: Sendable, Equatable {
  case `any`
  case body(identifier: UUID)
} }
open class BodyTrackedEntity: NSObject, @unchecked Sendable {
}
public protocol HasBodyTracking {
  var bodyTracking: BodyTrackingComponent { get }
}
public struct ProjectiveTransformCameraComponent: @unchecked Sendable {
  private var _transform: float4x4?; public var transform: float4x4 { get { _transform ?? _missing() } set { _transform = newValue } }
  public init(projectionMatrix: float4x4) {  }
  init() {}
}
extension PointLightComponent { public struct SurroundingsLight: @unchecked Sendable {
  public init() {  }
} }
extension DirectionalLightComponent.Shadow { public struct Cascades: @unchecked Sendable {
  public static var automatic: DirectionalLightComponent.Shadow.Cascades { _missing() }
  init() {}
  public static func fixed(_ a: Int, bias: Float) -> DirectionalLightComponent.Shadow.Cascades { _missing("fixed") }
} }
extension DirectionalLightComponent.Shadow { public enum ShadowProjectionType: Sendable {
  case automatic(maximumDistance: Float)
  case fixed(zNear: Float, zFar: Float, orthographicScale: Float)
} }
extension SpotLightComponent { public struct SurroundingsLight: @unchecked Sendable {
  public init() {  }
} }
extension SpotLightComponent { public struct ProjectiveTexture: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  private var _texture: TextureResource?; public var texture: TextureResource { get { _texture ?? _missing() } set { _texture = newValue } }
  public init(texture: TextureResource, scale: SIMD2<Float>) { self.texture = texture }
  public init(texture: TextureResource) { self.texture = texture }
  init() {}
} }
extension SpotLightComponent.Shadow { public struct QualityMode: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let low = QualityMode(rawValue: 1 << 0)
  public static let medium = QualityMode(rawValue: 1 << 1)
  public static let high = QualityMode(rawValue: 1 << 2)
} }
extension SpotLightComponent.Shadow { public enum ShadowClippingPlane: Sendable {
  case automatic
  case fixed(Float)
} }
public struct ImageBasedLightComponent: @unchecked Sendable {
  public var inheritsRotation: Bool = false
  public var intensityExponent: Float = 0
  public var source: ImageBasedLightComponent.Source = .none
  public init(source: ImageBasedLightComponent.Source, intensityExponent: Float) { self.source = source; self.intensityExponent = intensityExponent }
  init() {}
}
extension ImageBasedLightComponent { public enum Source: Sendable {
  case blend(EnvironmentResource, EnvironmentResource, Float)
  case none
  case single(EnvironmentResource)
} }
public struct ImageBasedLightReceiverComponent: @unchecked Sendable {
  private var _imageBasedLight: Entity?; public var imageBasedLight: Entity { get { _imageBasedLight ?? _missing() } set { _imageBasedLight = newValue } }
  public init(imageBasedLight: Entity) { self.imageBasedLight = imageBasedLight }
  init() {}
}
public struct GroundingShadowComponent: @unchecked Sendable {
  public var castsShadow: Bool = false
  public var fadeBehaviorNearPhysicalObjects: GroundingShadowComponent.FadeBehaviorNearPhysicalObjects = .constant
  public var receivesShadow: Bool = false
  public init(castsShadow: Bool) { self.castsShadow = castsShadow }
  public init(castsShadow: Bool, receivesShadow: Bool) { self.castsShadow = castsShadow; self.receivesShadow = receivesShadow }
  public init(castsShadow: Bool, receivesShadow: Bool, fadeBehaviorNearPhysicalObjects: GroundingShadowComponent.FadeBehaviorNearPhysicalObjects) { self.castsShadow = castsShadow; self.receivesShadow = receivesShadow; self.fadeBehaviorNearPhysicalObjects = fadeBehaviorNearPhysicalObjects }
  init() {}
}
extension GroundingShadowComponent { public enum FadeBehaviorNearPhysicalObjects: Sendable {
  case constant
  case `default`
  case fade
} }
public struct DynamicLightShadowComponent: @unchecked Sendable {
  public var castsShadow: Bool = false
  public init(castsShadow: Bool) { self.castsShadow = castsShadow }
  init() {}
}
extension EnvironmentResource { public struct CreateOptions: @unchecked Sendable {
  public var samplingQuality: EnvironmentResource.CreateOptions.SamplingQuality = .fast
  public var specularCubeDimension: Int? = nil
  private var _skyboxMode: EnvironmentResource.SkyboxMode?; public var skyboxMode: EnvironmentResource.SkyboxMode { get { _skyboxMode ?? _missing() } set { _skyboxMode = newValue } }
  init() {}
} }
extension EnvironmentResource.CreateOptions { public enum SamplingQuality: Sendable {
  case fast
  case normal
  case high
  case veryHigh
} }
extension EnvironmentResource { public struct SkyboxMode: @unchecked Sendable {
  public static var preserve: EnvironmentResource.SkyboxMode { _missing() }
  public static var discard: EnvironmentResource.SkyboxMode { _missing() }
  init() {}
} }
public struct EnvironmentLightingConfigurationComponent: Equatable, @unchecked Sendable {
  public var environmentLightingWeight: Float = 0
  public init(environmentLightingWeight: Float) { self.environmentLightingWeight = environmentLightingWeight }
  init() {}
}
public struct VirtualEnvironmentProbeComponent: @unchecked Sendable {
  public var source: VirtualEnvironmentProbeComponent.Source = .none
  private var _influence: VirtualEnvironmentProbeComponent.Influence?; public var influence: VirtualEnvironmentProbeComponent.Influence { get { _influence ?? _missing() } set { _influence = newValue } }
  public init(source: VirtualEnvironmentProbeComponent.Source, influence: VirtualEnvironmentProbeComponent.Influence) { self.source = source; self.influence = influence }
  public init(source: VirtualEnvironmentProbeComponent.Source) { self.source = source }
  init() {}
}
extension VirtualEnvironmentProbeComponent { public struct Influence: @unchecked Sendable {
  public static var global: VirtualEnvironmentProbeComponent.Influence { _missing() }
  init() {}
  public static func local(parallaxBounds: BoundingBox, blendDistance: Float) -> VirtualEnvironmentProbeComponent.Influence { _missing("local") }
  public static func local(parallaxBounds: BoundingBox, influenceBounds: BoundingBox, blendDistance: Float) -> VirtualEnvironmentProbeComponent.Influence { _missing("local") }
} }
extension VirtualEnvironmentProbeComponent { public struct Probe: @unchecked Sendable {
  private var _environment: EnvironmentResource?; public var environment: EnvironmentResource { get { _environment ?? _missing() } set { _environment = newValue } }
  public var intensityExponent: Float = 0
  public init(environment: EnvironmentResource, intensityExponent: Float) { self.environment = environment; self.intensityExponent = intensityExponent }
  init() {}
} }
extension VirtualEnvironmentProbeComponent { public enum Source: Sendable {
  case blend(from: VirtualEnvironmentProbeComponent.Probe, to: VirtualEnvironmentProbeComponent.Probe, t: Float)
  case none
  case single(VirtualEnvironmentProbeComponent.Probe)
} }
public protocol SynchronizationService {
  func owner(of: Entity) -> (any SynchronizationPeerID)?
  func giveOwnership(of: Entity, toPeer: any SynchronizationPeerID) -> Bool
}
extension SynchronizationService {
  public func owner(of: Entity) -> (any SynchronizationPeerID)? { nil }
  public func giveOwnership(of: Entity, toPeer: any SynchronizationPeerID) -> Bool { false }
}
public protocol SynchronizationPeerID {
}
extension HasSynchronization {
  public var synchronization: SynchronizationComponent? { nil }
  public var isOwner: Bool { false }
  public func requestOwnership(timeout: TimeInterval, _ b: @escaping (SynchronizationComponent.OwnershipTransferCompletionResult) -> Void) { b(.granted) }
  public func withUnsynchronized(_ a: @escaping () -> Void) { a() }
}
open class MultipeerConnectivityService: NSObject, @unchecked Sendable {
  open func owner(of: Entity) -> (any SynchronizationPeerID)? { nil }
  open func giveOwnership(of: Entity, toPeer: any SynchronizationPeerID) -> Bool { false }
  open func stopSync() {  }
  open func startSync() {  }
  open func setHandshake(count: UInt32, timeoutMs: UInt32) {  }
}
open class NetworkCompatibilityToken: NSObject, @unchecked Sendable {
  public static let local: NetworkCompatibilityToken = NetworkCompatibilityToken()
  open func compatibilityWith(_ a: NetworkCompatibilityToken) -> NetworkCompatibilityToken.Compatibility { .compatible }
}
extension NetworkCompatibilityToken { public enum Compatibility: Sendable {
  case compatible
  case sessionProtocolVersionMismatch
} }
public protocol TransientComponent {
}
public struct SpatialAudioComponent: @unchecked Sendable {
  private var _directivity: Audio.Directivity?; public var directivity: Audio.Directivity { get { _directivity ?? _missing() } set { _directivity = newValue } }
  private var _distanceAttenuation: Audio.DistanceAttenuation?; public var distanceAttenuation: Audio.DistanceAttenuation { get { _distanceAttenuation ?? _missing() } set { _distanceAttenuation = newValue } }
  init() {}
}
public struct AmbientAudioComponent: @unchecked Sendable {
  init() {}
}
public struct ChannelAudioComponent: @unchecked Sendable {
  init() {}
}
open class AudioPlaybackController: NSObject, @unchecked Sendable {
  private var _resource: AudioResource?; open var resource: AudioResource { get { _resource ?? _missing() } set { _resource = newValue } }
  open var speed: Double = 0
  open var isPlaying: Bool = false
  open var completionHandler: (() -> Void)? = nil
  open var entity: Entity? = nil
  open func play() {  }
  open func pause() {  }
  open func stop() {  }
  open func seek(to: Duration) {  }
  open func play(at: AVAudioTime) throws { throw _unavailable() }
}
open class AudioGeneratorController: NSObject, @unchecked Sendable {
  private var _configuration: AudioGeneratorConfiguration?; open var configuration: AudioGeneratorConfiguration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  open var entity: Entity? = nil
  open var isPlaying: Bool = false
  open func play() {  }
  open func stop() {  }
}
public struct AudioGeneratorConfiguration: @unchecked Sendable {
  private var _layoutTag: AudioChannelLayoutTag?; public var layoutTag: AudioChannelLayoutTag { get { _layoutTag ?? _missing() } set { _layoutTag = newValue } }
  public var mixGroupName: String? = nil
  public init(layoutTag: AudioChannelLayoutTag, mixGroupName: String?) { self.layoutTag = layoutTag; self.mixGroupName = mixGroupName }
  init() {}
}
open class AudioFileResource: NSObject, @unchecked Sendable {
  private var _configuration: AudioFileResource.Configuration?; open var configuration: AudioFileResource.Configuration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  private var _duration: Duration?; open var duration: Duration { get { _duration ?? _missing() } set { _duration = newValue } }
  open var name: String = ""
  open var loadingStrategy: AudioFileResource.LoadingStrategy = .preload
  open var shouldLoop: Bool = false
  public convenience init(named: String, from: String, in c: Bundle?) async throws { self.init() }
  public convenience init(named: String, in b: Bundle?, configuration: AudioFileResource.Configuration) async throws { self.init(); self.configuration = configuration }
  public convenience init(contentsOf: URL, withName: String?, configuration: AudioFileResource.Configuration) async throws { self.init(); self.configuration = configuration }
  public convenience init(from: Data, configuration: AudioFileResource.Configuration) async throws { self.init(); self.configuration = configuration }
  public static func load(named: String, from: String, in c: Bundle?) throws -> AudioFileResource { throw _unavailable() }
  public static func load(named: String, in b: Bundle?, configuration: AudioFileResource.Configuration) throws -> AudioFileResource { throw _unavailable() }
  public static func load(contentsOf: URL, withName: String?, configuration: AudioFileResource.Configuration) throws -> AudioFileResource { throw _unavailable() }
  public static func load(named: String, in b: Bundle?, inputMode: AudioResource.InputMode, loadingStrategy: AudioFileResource.LoadingStrategy, shouldLoop: Bool) throws -> AudioFileResource { throw _unavailable() }
  public static func load(contentsOf: URL, withName: String?, inputMode: AudioResource.InputMode, loadingStrategy: AudioFileResource.LoadingStrategy, shouldLoop: Bool) throws -> AudioFileResource { throw _unavailable() }
}
extension AudioFileResource { public struct Configuration: @unchecked Sendable {
  public var loadingStrategy: AudioFileResource.LoadingStrategy = .preload
  public var normalization: AudioResource.Normalization? = nil
  public var calibration: AudioResource.Calibration? = nil
  public var shouldRandomizeStartTime: Bool = false
  public var shouldLoop: Bool = false
  public var mixGroupName: String? = nil
  public init(loadingStrategy: AudioFileResource.LoadingStrategy, shouldLoop: Bool, shouldRandomizeStartTime: Bool, normalization: AudioResource.Normalization?, calibration: AudioResource.Calibration?, mixGroupName: String?) { self.loadingStrategy = loadingStrategy; self.shouldLoop = shouldLoop; self.shouldRandomizeStartTime = shouldRandomizeStartTime; self.normalization = normalization; self.calibration = calibration; self.mixGroupName = mixGroupName }
  init() {}
} }
extension AudioFileResource { public enum LoadingStrategy: Sendable {
  case preload
  case stream
} }
open class AudioFileGroupResource: NSObject, @unchecked Sendable {
  open var resources: [AudioFileResource] = []
  public convenience init(_ a: [AudioFileResource]) throws { self.init() }
  public convenience init(named: String, from: String, in c: Bundle) async throws { self.init() }
  public static func load(named: String, from: String, in c: Bundle?) throws -> AudioFileGroupResource { throw _unavailable() }
}
open class AudioBufferResource: NSObject, @unchecked Sendable {
  private var _configuration: AudioBufferResource.Configuration?; open var configuration: AudioBufferResource.Configuration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  private var _duration: Duration?; open var duration: Duration { get { _duration ?? _missing() } set { _duration = newValue } }
  open var shouldLoop: Bool = false
  public convenience init(buffer: AVAudioBuffer, configuration: AudioBufferResource.Configuration) throws { self.init(); self.configuration = configuration }
  public convenience init(buffer: AVAudioBuffer, inputMode: AudioResource.InputMode, shouldLoop: Bool) throws { self.init(); self.shouldLoop = shouldLoop }
}
extension AudioBufferResource { public struct Configuration: @unchecked Sendable {
  public var calibration: AudioResource.Calibration? = nil
  public var mixGroupName: String? = nil
  public var normalization: AudioResource.Normalization? = nil
  public var shouldLoop: Bool = false
  public var shouldRandomizeStartTime: Bool = false
  public init(shouldLoop: Bool, shouldRandomizeStartTime: Bool, normalization: AudioResource.Normalization?, calibration: AudioResource.Calibration?, mixGroupName: String?) { self.shouldLoop = shouldLoop; self.shouldRandomizeStartTime = shouldRandomizeStartTime; self.normalization = normalization; self.calibration = calibration; self.mixGroupName = mixGroupName }
  init() {}
} }
public struct AudioLibraryComponent: @unchecked Sendable {
  public var resources: [String : AudioResource] = [:]
  public init(resources: [String : AudioResource]) { self.resources = resources }
  init() {}
}
open class AudioResource: NSObject, @unchecked Sendable {
  open var inputMode: AudioResource.InputMode = .nonSpatial
}
extension AudioResource { public enum InputMode: Sendable {
  case nonSpatial
  case spatial
  case ambient
} }
extension AudioResource { public struct Calibration: @unchecked Sendable {
  init() {}
} }
extension AudioResource { public struct Normalization: @unchecked Sendable {
  public static var dynamic: AudioResource.Normalization { _missing() }
  init() {}
} }
public struct Reverb: @unchecked Sendable {
  public static var anechoic: Reverb { _missing() }
  init() {}
  public static func simulated(mesh: ReverbMeshResource, materials: [Audio.Material]) -> Reverb { _missing("simulated") }
  public static func preset(_ a: Reverb.Preset) -> Reverb { _missing("preset") }
}
extension Reverb { public struct Preset: @unchecked Sendable {
  public static var concertHall: Reverb.Preset { _missing() }
  public static var largeRoom: Reverb.Preset { _missing() }
  public static var largeRoomTreated: Reverb.Preset { _missing() }
  public static var mediumRoomDry: Reverb.Preset { _missing() }
  public static var mediumRoomTreated: Reverb.Preset { _missing() }
  public static var outside: Reverb.Preset { _missing() }
  public static var smallRoom: Reverb.Preset { _missing() }
  public static var smallRoomBright: Reverb.Preset { _missing() }
  public static var veryLargeRoom: Reverb.Preset { _missing() }
  public static var verySmallRoomBright: Reverb.Preset { _missing() }
  init() {}
} }
public struct ReverbComponent: @unchecked Sendable {
  private var _reverb: Reverb?; public var reverb: Reverb { get { _reverb ?? _missing() } set { _reverb = newValue } }
  public init(reverb: Reverb) { self.reverb = reverb }
  init() {}
}
public struct AudioMixGroup: @unchecked Sendable {
  public var isMuted: Bool = false
  public var name: String = ""
  public var speed: Double = 0
  public init(name: String) { self.name = name }
  init() {}
}
public struct AudioMixGroupsComponent: @unchecked Sendable {
  public init(mixGroups: [AudioMixGroup]) {  }
  init() {}
  public func mixGroup(named: String) -> AudioMixGroup? { nil }
  public func remove(named: String) {  }
  public func set(_ a: AudioMixGroup) {  }
}
public enum Audio: Sendable {
  public static func playAudio(_ a: [(AudioResource, Entity)]) throws -> AudioPlaybackGroupController { throw _unavailable() }
  public static func playAudio(_ a: [(AudioResource, Entity)], at: AVAudioTime) throws -> AudioPlaybackGroupController { throw _unavailable() }
  public static func prepareAudio(_ a: [(AudioResource, Entity)]) throws -> AudioPlaybackGroupController { throw _unavailable() }
}
extension Audio { public struct Material: @unchecked Sendable {
  public static var `default`: Audio.Material { _missing() }
  public var name: String? = nil
  public static var concrete: Audio.Material { _missing() }
  public static var brick: Audio.Material { _missing() }
  public static var glass: Audio.Material { _missing() }
  public static var metal: Audio.Material { _missing() }
  public static var tile: Audio.Material { _missing() }
  public static var marble: Audio.Material { _missing() }
  public static var wood: Audio.Material { _missing() }
  public static var parquet: Audio.Material { _missing() }
  public static var dryWall: Audio.Material { _missing() }
  public static var plaster: Audio.Material { _missing() }
  public static var carpet: Audio.Material { _missing() }
  public static var curtain: Audio.Material { _missing() }
  public static var mattress: Audio.Material { _missing() }
  public static var seatingUpholstered: Audio.Material { _missing() }
  public static var seatingHard: Audio.Material { _missing() }
  public static var water: Audio.Material { _missing() }
  public static var ice: Audio.Material { _missing() }
  public static var snow: Audio.Material { _missing() }
  public static var sand: Audio.Material { _missing() }
  public static var soil: Audio.Material { _missing() }
  public static var gravel: Audio.Material { _missing() }
  public static var trees: Audio.Material { _missing() }
  public init(name: String?, absorption: Audio.Absorption, scattering: Audio.Scattering) { self.name = name }
  init() {}
  @discardableResult public func scalingAbsorption(by: @escaping (Float) -> Float) -> Audio.Material { _missing("scalingAbsorption") }
  @discardableResult public func scalingScattering(by: @escaping (Float) -> Float) -> Audio.Material { _missing("scalingScattering") }
  public func absorption(_ a: Audio.Absorption) -> Audio.Material { _missing("absorption") }
  public func scattering(_ a: Audio.Scattering) -> Audio.Material { _missing("scattering") }
} }
extension Audio { public struct Absorption: @unchecked Sendable {
  public static var `default`: Audio.Absorption { _missing() }
  public init(dictionaryLiteral: (Float, Float)...) {  }
  init() {}
  public static func uniform(_ a: Float) -> Audio.Absorption { _missing("uniform") }
  @discardableResult public func scaled(by: @escaping (Float) -> Float) -> Audio.Absorption { _missing("scaled") }
} }
extension Audio { public struct Scattering: @unchecked Sendable {
  public static var `default`: Audio.Scattering { _missing() }
  public init(dictionaryLiteral: (Float, Float)...) {  }
  init() {}
  public static func uniform(_ a: Float) -> Audio.Scattering { _missing("uniform") }
  @discardableResult public func scaled(by: @escaping (Float) -> Float) -> Audio.Scattering { _missing("scaled") }
} }
extension Audio { public enum Directivity: Sendable {
  case beam(focus: Double)
} }
extension Audio { public enum DistanceAttenuation: Sendable {
  case rolloff(factor: Double)
  public static var `default`: Audio.DistanceAttenuation { _missing() }
} }
open class ReverbMeshResource: NSObject, @unchecked Sendable {
  public convenience init(positions: [SIMD3<Float>], triangleIndices: [UInt32], materials: [UInt32]) throws { self.init() }
  public convenience init(from: [MeshDescriptor]) throws { self.init() }
  public convenience init(from: MeshResource) throws { self.init() }
  public static func shoebox(size: SIMD3<Float>) -> Self { _missing("shoebox") }
  public static func box(size: SIMD3<Float>) -> Self { _missing("box") }
  public static func plane(width: Float, depth: Float) -> Self { _missing("plane") }
}
open class AudioPlaybackGroupController: NSObject, @unchecked Sendable {
  open var speed: Double = 0
  open var resourcesAndEntities: [(AudioResource, Entity)] = []
  open var isPlaying: Bool = false
  open func play(at: AVAudioTime) throws { throw _unavailable() }
  open func seek(to: Duration) {  }
  open func play() {  }
  open func pause() {  }
  open func stop() {  }
}
public struct VideoPlayerComponent: @unchecked Sendable {
  public var isPassthroughTintingEnabled: Bool = false
  public var desiredViewingMode: VideoPlaybackController.ViewingMode = .mono
  public var avPlayer: AVPlayer? = nil
  public var playerScreenSize: SIMD2<Float> = .zero
  public var screenVideoDimension: SIMD2<Float> = .zero
  public var viewingMode: VideoPlaybackController.ViewingMode? = nil
  public var desiredImmersiveViewingMode: VideoPlayerComponent.ImmersiveViewingMode = .full
  public var immersiveViewingMode: VideoPlayerComponent.ImmersiveViewingMode? = nil
  public var portalSize: SIMD2<Float> = .zero
  public var desiredSpatialVideoMode: VideoPlayerComponent.SpatialVideoMode = .screen
  public var spatialVideoMode: VideoPlayerComponent.SpatialVideoMode = .screen
  public var currentRenderingStatus: VideoPlayerComponent.RenderingStatus = .loading
  public init(avPlayer: AVPlayer) { self.avPlayer = avPlayer }
  init() {}
}
extension VideoPlayerComponent { public enum SpatialVideoMode: Sendable {
  case screen
  case spatial
} }
extension VideoPlayerComponent { public enum RenderingStatus: Sendable {
  case loading
  case ready
} }
extension VideoPlayerComponent { public enum VideoComfortMitigation: Sendable {
  case pause
  case play
  case reduceImmersion
} }
extension VideoPlayerComponent { public enum ImmersiveViewingMode: Sendable {
  case full
  case portal
  case progressive
} }
open class VideoPlaybackController: NSObject, @unchecked Sendable {
  open var audioInputMode: AudioResource.InputMode = .nonSpatial
  open var currentImageSize: CGSize? = nil
  open var currentViewingMode: VideoPlaybackController.ViewingMode? = nil
  open var preferredViewingMode: VideoPlaybackController.ViewingMode = .mono
}
extension VideoPlaybackController { public enum ViewingMode: Sendable {
  case mono
  case stereo
} }
public struct DockingRegionComponent: @unchecked Sendable {
  public var width: Float = 0
  public init() {  }
}
public struct GaussianSplatComponent: @unchecked Sendable {
  private var _splatResource: GaussianSplatResource?; public var splatResource: GaussianSplatResource { get { _splatResource ?? _missing() } set { _splatResource = newValue } }
  public init(_ a: GaussianSplatResource) {  }
  init() {}
}
open class GaussianSplatResource: NSObject, @unchecked Sendable {
  open var bufferResource: GaussianSplatResource.BufferResource? = nil
  private var _colorSpace: CGColorSpace?; open var colorSpace: CGColorSpace { get { _colorSpace ?? _missing() } set { _colorSpace = newValue } }
  open var opacityActivation: GaussianSplatResource.ActivationFunction = .exponential
  open var projectionMode: GaussianSplatResource.ProjectionMode = .perspective
  open var scaleActivation: GaussianSplatResource.ActivationFunction = .exponential
  open var sortingMode: GaussianSplatResource.SortingMode = .depth
  public convenience init(_ a: GaussianSplatResource.BufferResource) { self.init() }
}
extension GaussianSplatResource { public struct BufferDescriptor: @unchecked Sendable {
  private var _buffer: LowLevelBuffer?; public var buffer: LowLevelBuffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  public var offset: Int = 0
  public var stride: Int = 0
  init() {}
} }
extension GaussianSplatResource { public struct BufferResource: @unchecked Sendable {
  public var count: Int = 0
  public var degree: GaussianSplatResource.SphericalHarmonicDegree = .first
  private var _opacity: GaussianSplatResource.BufferDescriptor?; public var opacity: GaussianSplatResource.BufferDescriptor { get { _opacity ?? _missing() } set { _opacity = newValue } }
  private var _position: GaussianSplatResource.BufferDescriptor?; public var position: GaussianSplatResource.BufferDescriptor { get { _position ?? _missing() } set { _position = newValue } }
  private var _rotation: GaussianSplatResource.BufferDescriptor?; public var rotation: GaussianSplatResource.BufferDescriptor { get { _rotation ?? _missing() } set { _rotation = newValue } }
  private var _scale: GaussianSplatResource.BufferDescriptor?; public var scale: GaussianSplatResource.BufferDescriptor { get { _scale ?? _missing() } set { _scale = newValue } }
  private var _sphericalHarmonics: GaussianSplatResource.BufferDescriptor?; public var sphericalHarmonics: GaussianSplatResource.BufferDescriptor { get { _sphericalHarmonics ?? _missing() } set { _sphericalHarmonics = newValue } }
  public init(count: Int, position: GaussianSplatResource.BufferDescriptor, scale: GaussianSplatResource.BufferDescriptor, rotation: GaussianSplatResource.BufferDescriptor, opacity: GaussianSplatResource.BufferDescriptor, sphericalHarmonics: (GaussianSplatResource.BufferDescriptor, GaussianSplatResource.SphericalHarmonicDegree)) throws { self.count = count; self.position = position; self.scale = scale; self.rotation = rotation; self.opacity = opacity }
  init() {}
} }
extension GaussianSplatResource { public enum ActivationFunction: Sendable {
  case exponential
  case identity
  case sigmoid
} }
extension GaussianSplatResource { public enum ProjectionMode: Sendable {
  case perspective
  case tangential
} }
extension GaussianSplatResource { public enum SortingMode: Sendable {
  case depth
  case distance
} }
extension GaussianSplatResource { public enum SphericalHarmonicDegree: Sendable {
  case first
  case second
  case third
  case zero
} }
public struct MeshDeformerComponent: @unchecked Sendable {
  public var deformations: [MeshDeformationStack] = []
  public init(from: [MeshDeformationStack]) throws {  }
  init() {}
}
public protocol MeshDeformer {
  static var type: String { get }
  var type: String { get }
  var mode: MeshDeformerExecutionMode { get }
  static var mode: MeshDeformerExecutionMode { get }
  var options: MeshDeformerOptions { get }
  func isDeformerEqual(other: any MeshDeformer) -> Bool
}
extension MeshDeformer {
  public static var type: String { "" }
  public var type: String { "" }
  public var mode: MeshDeformerExecutionMode { .gpu }
  public static var mode: MeshDeformerExecutionMode { .gpu }
  public func isDeformerEqual(other: any MeshDeformer) -> Bool { false }
}
public struct SkinningDeformer: @unchecked Sendable {
  public var skinsTangentFrame: Bool = false
  public init(skinsTangentFrame: Bool) { self.skinsTangentFrame = skinsTangentFrame }
  init() {}
}
public struct BlendShapeDeformer: @unchecked Sendable {
  public init() {  }
}
public struct SubdivisionSurfaceDeformer: @unchecked Sendable {
  public init() {  }
}
public struct RenormalizingDeformer: @unchecked Sendable {
  public init() {  }
}
public struct BoundingBoxCalculator: @unchecked Sendable {
  public init() {  }
}
public struct MeshDeformerOptions: @unchecked Sendable {
  private var _inputSpec: MeshDeformerVertexOptions?; public var inputSpec: MeshDeformerVertexOptions { get { _inputSpec ?? _missing() } set { _inputSpec = newValue } }
  private var _outputSpec: MeshDeformerVertexOptions?; public var outputSpec: MeshDeformerVertexOptions { get { _outputSpec ?? _missing() } set { _outputSpec = newValue } }
  public var cadence: MeshDeformerOptions.Cadence = .everyFrame
  public init(cadence: MeshDeformerOptions.Cadence, inputSpec: MeshDeformerVertexOptions, outputSpec: MeshDeformerVertexOptions) { self.cadence = cadence; self.inputSpec = inputSpec; self.outputSpec = outputSpec }
  public init() {  }
}
extension MeshDeformerOptions { public enum Cadence: Sendable {
  case everyFrame
  case onDemand
} }
public struct MeshDeformerVertexOptions: @unchecked Sendable {
  public static var positions: MeshDeformerVertexOptions { _missing() }
  public static var normals: MeshDeformerVertexOptions { _missing() }
  public static var tangents: MeshDeformerVertexOptions { _missing() }
  public static var bitangents: MeshDeformerVertexOptions { _missing() }
  public static var tangentFrame: MeshDeformerVertexOptions { _missing() }
  public static var uvs: MeshDeformerVertexOptions { _missing() }
  public static var uv1s: MeshDeformerVertexOptions { _missing() }
  public static var uv2s: MeshDeformerVertexOptions { _missing() }
  public static var uv3s: MeshDeformerVertexOptions { _missing() }
  public static var uv4s: MeshDeformerVertexOptions { _missing() }
  public static var uv5s: MeshDeformerVertexOptions { _missing() }
  public static var uv6s: MeshDeformerVertexOptions { _missing() }
  public static var uv7s: MeshDeformerVertexOptions { _missing() }
  public static var all: MeshDeformerVertexOptions { _missing() }
  init() {}
}
public enum MeshDeformerExecutionMode: Sendable {
  case gpu
  case cpu
}
public struct MeshDeformParameter: @unchecked Sendable {
  init() {}
}
extension MeshDeformParameter { public struct VertexBuffers: @unchecked Sendable {
  public var count: Int = 0
  init() {}
} }
extension MeshDeformParameter.VertexBuffers { public struct Data: @unchecked Sendable {
  public var stride: Int = 0
  public var offset: Int = 0
  init() {}
} }
public struct MeshDeformationStack: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public var deformers: [any MeshDeformer] = []
  public var targets: [MeshScope] = []
  public init(deformers: [any MeshDeformer], targets: [MeshScope]) { self.deformers = deformers; self.targets = targets }
  public init() {  }
}
public struct MeshScope: @unchecked Sendable {
  public static var all: MeshScope { _missing() }
  public var isAll: Bool = false
  public var isModel: Bool = false
  public var isInstance: Bool = false
  init() {}
  public static func model(name: String, part: String?) -> MeshScope { _missing("model") }
  public static func instance(name: String, part: String?) -> MeshScope { _missing("instance") }
}
// typealias MeshDeformParameterCPU
// typealias MeshDeformParameterGPU
// typealias MeshDeformParametersCPU
// typealias MeshDeformParametersGPU
// typealias MeshDeformCPUBufferInput
// typealias MeshDeformGPUBufferInput
// typealias MeshDeformCPUBufferOutput
// typealias MeshDeformGPUBufferOutput
open class LowLevelDeformation: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelDeformation.Descriptor?; open var descriptor: LowLevelDeformation.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  private var _input: LowLevelDeformation.Mesh?; open var input: LowLevelDeformation.Mesh { get { _input ?? _missing() } set { _input = newValue } }
  private var _output: LowLevelDeformation.Mesh?; open var output: LowLevelDeformation.Mesh { get { _output ?? _missing() } set { _output = newValue } }
  open var vertexCount: Int = 0
  private var _skinning: LowLevelDeformation.Skinning?; open var skinning: LowLevelDeformation.Skinning { get { _skinning ?? _missing() } set { _skinning = newValue } }
  private var _blendShape: LowLevelDeformation.BlendShape?; open var blendShape: LowLevelDeformation.BlendShape { get { _blendShape ?? _missing() } set { _blendShape = newValue } }
  private var _renormalization: LowLevelDeformation.Renormalization?; open var renormalization: LowLevelDeformation.Renormalization { get { _renormalization ?? _missing() } set { _renormalization = newValue } }
}
extension LowLevelDeformation { public struct Descriptor: @unchecked Sendable {
  public var vertexCount: Int = 0
  public var blendShape: LowLevelDeformation.Descriptor.BlendShape? = nil
  public var skinning: LowLevelDeformation.Descriptor.Skinning? = nil
  public var renormalization: LowLevelDeformation.Descriptor.Renormalization? = nil
  public init(vertexCount: Int, blendShape: LowLevelDeformation.Descriptor.BlendShape?, skinning: LowLevelDeformation.Descriptor.Skinning?, renormalization: LowLevelDeformation.Descriptor.Renormalization?) { self.vertexCount = vertexCount; self.blendShape = blendShape; self.skinning = skinning; self.renormalization = renormalization }
  init() {}
} }
extension LowLevelDeformation.Descriptor { public struct BlendShape: @unchecked Sendable {
  public var targetCount: Int = 0
  public init(targetCount: Int) { self.targetCount = targetCount }
  init() {}
} }
extension LowLevelDeformation.Descriptor { public struct Skinning: @unchecked Sendable {
  public var jointTransformCount: Int = 0
  public var influencesPerVertex: Int = 0
  public init(jointTransformCount: Int, influencesPerVertex: Int) { self.jointTransformCount = jointTransformCount; self.influencesPerVertex = influencesPerVertex }
  init() {}
} }
extension LowLevelDeformation.Descriptor { public struct Renormalization: @unchecked Sendable {
  public var adjacenciesCount: Int = 0
  public var indexCount: Int = 0
  public init(adjacenciesCount: Int, indexCount: Int) { self.adjacenciesCount = adjacenciesCount; self.indexCount = indexCount }
  init() {}
} }
extension LowLevelDeformation { public struct Mesh: @unchecked Sendable {
  init() {}
  public func setVertices(_ a: any MTLBuffer, offset: Int, semantic: LowLevelDeformation.VertexSemantic) throws { throw _unavailable() }
} }
extension LowLevelDeformation { public enum VertexSemantic: Sendable {
  case position
  case normal
  case tangent
  case bitangent
  case uv
} }
extension LowLevelDeformation { public struct VertexAttribute: @unchecked Sendable {
  public var semantic: LowLevelDeformation.VertexSemantic = .position
  public var stride: Int = 0
  init() {}
} }
extension LowLevelDeformation { public struct Skinning: @unchecked Sendable {
  public var geometryBindTransform: simd_float4x4 = matrix_identity_float4x4
  init() {}
  public func setJointTransforms(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
  public func setInfluenceWeights(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
  public func setInverseBindPoses(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
  @discardableResult public func replaceInfluenceJointIndices<R>(_ a: @escaping (inout MutableRawSpan) -> R) throws -> R { throw _unavailable() }
} }
extension LowLevelDeformation { public struct BlendShape: @unchecked Sendable {
  init() {}
  public func setPositionOffsets(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
  public func setNormalOffsets(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
  public func setTangentOffsets(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
  public func setWeights(_ a: any MTLBuffer, offset: Int) throws { throw _unavailable() }
} }
extension LowLevelDeformation { public struct Renormalization: @unchecked Sendable {
  init() {}
  @discardableResult public func replaceTriangleIndices<R>(_ a: @escaping (inout MutableRawSpan) -> R) throws -> R { throw _unavailable() }
  @discardableResult public func replaceAdjacencies<R>(_ a: @escaping (inout MutableRawSpan) -> R) throws -> R { throw _unavailable() }
  @discardableResult public func replaceAdjacencyEndIndices<R>(_ a: @escaping (inout MutableRawSpan) -> R) throws -> R { throw _unavailable() }
} }
extension LowLevelDeformation { open class Pipeline: NSObject, @unchecked Sendable {
} }
extension LowLevelDeformation.Pipeline { public struct Descriptor: @unchecked Sendable {
  public var inputAttributes: [LowLevelDeformation.VertexAttribute] = []
  public var outputAttributes: [LowLevelDeformation.VertexAttribute] = []
  public var blendShape: LowLevelDeformation.Pipeline.Descriptor.BlendShape? = nil
  public var skinning: LowLevelDeformation.Pipeline.Descriptor.Skinning? = nil
  public var renormalization: LowLevelDeformation.Pipeline.Descriptor.Renormalization? = nil
  public init(inputAttributes: [LowLevelDeformation.VertexAttribute], outputAttributes: [LowLevelDeformation.VertexAttribute], blendShape: LowLevelDeformation.Pipeline.Descriptor.BlendShape?, skinning: LowLevelDeformation.Pipeline.Descriptor.Skinning?, renormalization: LowLevelDeformation.Pipeline.Descriptor.Renormalization?) { self.inputAttributes = inputAttributes; self.outputAttributes = outputAttributes; self.blendShape = blendShape; self.skinning = skinning; self.renormalization = renormalization }
  init() {}
} }
extension LowLevelDeformation.Pipeline.Descriptor { public struct BlendShape: @unchecked Sendable {
  private var _blendsOutputs: LowLevelDeformation.Pipeline.Descriptor.BlendShape.VertexSemanticOutputs?; public var blendsOutputs: LowLevelDeformation.Pipeline.Descriptor.BlendShape.VertexSemanticOutputs { get { _blendsOutputs ?? _missing() } set { _blendsOutputs = newValue } }
  public var computesBitangent: Bool = false
  public init(blendsOutputs: LowLevelDeformation.Pipeline.Descriptor.BlendShape.VertexSemanticOutputs, computesBitangent: Bool) { self.blendsOutputs = blendsOutputs; self.computesBitangent = computesBitangent }
  init() {}
} }
extension LowLevelDeformation.Pipeline.Descriptor.BlendShape { public struct VertexSemanticOutputs: @unchecked Sendable {
  public static var normal: LowLevelDeformation.Pipeline.Descriptor.BlendShape.VertexSemanticOutputs { _missing() }
  public static var tangent: LowLevelDeformation.Pipeline.Descriptor.BlendShape.VertexSemanticOutputs { _missing() }
  init() {}
} }
extension LowLevelDeformation.Pipeline.Descriptor { public struct Skinning: @unchecked Sendable {
  init() {}
} }
extension LowLevelDeformation.Pipeline.Descriptor { public struct Renormalization: @unchecked Sendable {
  private var _outputs: LowLevelDeformation.Pipeline.Descriptor.Renormalization.VertexSemanticOutputs?; public var outputs: LowLevelDeformation.Pipeline.Descriptor.Renormalization.VertexSemanticOutputs { get { _outputs ?? _missing() } set { _outputs = newValue } }
  init() {}
} }
extension LowLevelDeformation.Pipeline.Descriptor.Renormalization { public struct VertexSemanticOutputs: @unchecked Sendable {
  public static var bitangent: LowLevelDeformation.Pipeline.Descriptor.Renormalization.VertexSemanticOutputs { _missing() }
  public static var normal: LowLevelDeformation.Pipeline.Descriptor.Renormalization.VertexSemanticOutputs { _missing() }
  public static var tangent: LowLevelDeformation.Pipeline.Descriptor.Renormalization.VertexSemanticOutputs { _missing() }
  init() {}
} }
extension LowLevelDeformation { public struct Error: Swift.Error, @unchecked Sendable {
  init() {}
} }
open class LowLevelDeformationContext: NSObject, @unchecked Sendable {
  private var _device: (any MTLDevice)?; open var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  public convenience init(_ a: any MTLDevice) throws { self.init() }
  open func makeDeformation(pipeline: LowLevelDeformation.Pipeline, descriptor: LowLevelDeformation.Descriptor) throws -> LowLevelDeformation { throw _unavailable() }
  open func makePipeline(_ a: LowLevelDeformation.Pipeline.Descriptor) throws -> LowLevelDeformation.Pipeline { throw _unavailable() }
  open func makePipeline(_ a: LowLevelDeformation.Pipeline.Descriptor) async throws -> LowLevelDeformation.Pipeline { throw _unavailable() }
}
public enum LightingModel: Sendable {
  case lit(LitLightingModel)
  case unlit(UnlitLightingModel)
  case hair(HairLightingModel)
  public static func lit(diffuseModel: LitLightingModel.DiffuseModel, specularModel: LitLightingModel.SpecularModel, isSubsurfaceScatteringEnabled: Bool, isMultiscatteringEnabled: Bool, isBentNormalEnabled: Bool, isClearcoatEnabled: Bool) -> LightingModel { _missing("lit") }
  public static func unlit(isTonemappingEnabled: Bool) -> LightingModel { _missing("unlit") }
  public static func hair() -> LightingModel { _missing("hair") }
}
public struct LitLightingModel: @unchecked Sendable {
  public var diffuseModel: LitLightingModel.DiffuseModel = .lambertian
  public var specularModel: LitLightingModel.SpecularModel = .ggx
  public var isSubsurfaceScatteringEnabled: Bool = false
  public var isClearcoatEnabled: Bool = false
  public var isMultiscatteringEnabled: Bool = false
  public var isBentNormalEnabled: Bool = false
  public init() {  }
}
extension LitLightingModel { public enum DiffuseModel: Sendable {
  case lambertian
  case orenNayar
  case hammon
} }
extension LitLightingModel { public enum SpecularModel: Sendable {
  case ggx
  case anisotropicGGX
  case blinnPhong
  case sheen
} }
public struct UnlitLightingModel: @unchecked Sendable {
  public var isTonemappingEnabled: Bool = false
  public init() {  }
}
public struct HairLightingModel: @unchecked Sendable {
  public init() {  }
}
open class LightmapResource: NSObject, @unchecked Sendable {
  open var bakeTypes: [LightmapResource.BakeType] = []
  open var entityCount: Int = 0
  public convenience init(atlasTextures: [TextureResource], perEntityData: [LightmapResource.EntityLightmapDescriptor]) throws { self.init() }
  public convenience init(perEntityData: [LightmapResource.EntityLightmapDescriptor]) throws { self.init() }
}
extension LightmapResource { public struct AmbientOcclusionBakeDescriptor: @unchecked Sendable {
  public init(sourceAtlasReference: LightmapResource.AtlasReference) {  }
  init() {}
} }
extension LightmapResource { public struct AtlasReference: @unchecked Sendable {
  public var atlasTextureIndex: Int = 0
  public var atlasTextureSlice: Int = 0
  public var uvScale: SIMD2<Float> = .zero
  public var uvOffset: SIMD2<Float> = .zero
  public init() {  }
} }
extension LightmapResource { public struct EntityLightmapDescriptor: @unchecked Sendable {
  public init(perPartData: [LightmapResource.MeshPartLightmapDescriptor]) throws {  }
  init() {}
} }
extension LightmapResource { public struct FinalShadedColorBakeDescriptor: @unchecked Sendable {
  public init(sourceAtlasReference: LightmapResource.AtlasReference) {  }
  init() {}
} }
extension LightmapResource { public struct IndirectDiffuseIrradianceBakeDescriptor: @unchecked Sendable {
  public init(sourceAtlasReference: LightmapResource.AtlasReference) {  }
  init() {}
} }
extension LightmapResource { public struct MeshPartLightmapDescriptor: @unchecked Sendable {
  public init(bakeDescriptor: LightmapResource.BakeDescriptor) throws {  }
  init() {}
} }
extension LightmapResource { public enum BakeDescriptor: Sendable {
  case finalShadedColor(LightmapResource.FinalShadedColorBakeDescriptor)
  case indirectDiffuseIrradiance(LightmapResource.IndirectDiffuseIrradianceBakeDescriptor)
  case ambientOcclusion(LightmapResource.AmbientOcclusionBakeDescriptor)
  public var bakeType: LightmapResource.BakeType { .finalShadedColor }
} }
extension LightmapResource { public enum BakeType: Sendable {
  case finalShadedColor
  case indirectDiffuseIrradiance
  case ambientOcclusion
} }
public struct LightmapComponent: @unchecked Sendable {
  public var indirectIrradianceContributionScale: Float = 0
  private var _lightmap: LightmapResource?; public var lightmap: LightmapResource { get { _lightmap ?? _missing() } set { _lightmap = newValue } }
  public init(resource: LightmapResource) {  }
  init() {}
}
extension LightmapComponent { open class SurfaceExtractor: NSObject, @unchecked Sendable {
  public convenience init(lightmapRootEntity: Entity) throws { self.init() }
  open func extractSurfacesForAtlasSlice(mode: LightmapComponent.SurfaceExtractor.ExtractionMode, atlasTextureIndex: Int, textureSliceIndex: Int, cameraOutput: RealityRenderer.CameraOutput, cameraTransform: Transform, cameraFOVDegrees: Float, onComplete: (() -> Void)?) throws { throw _unavailable() }
} }
extension LightmapComponent.SurfaceExtractor { public enum ExtractionMode: Sendable {
  case finalShadedColor
  case baseColor
} }
extension LightmapComponent { public struct FinalShadedColorBakeMaterial: @unchecked Sendable {
  public init() {  }
} }
open class DiffuseProbeResource: NSObject, @unchecked Sendable {
  public convenience init(positions: [SIMD3<Float>], coefficients: [InlineArray<3, SIMD4<Float>>], tetrahedronIndices: [SIMD4<UInt16>]) throws { self.init() }
}
public struct DiffuseLightProbeGroupComponent: @unchecked Sendable {
  private var _resource: DiffuseProbeResource?; public var resource: DiffuseProbeResource { get { _resource ?? _missing() } set { _resource = newValue } }
  public init(resource: DiffuseProbeResource) { self.resource = resource }
  init() {}
}
public struct DiffuseLightProbeReceiverComponent: @unchecked Sendable {
  private var _probeGroup: Entity?; public var probeGroup: Entity { get { _probeGroup ?? _missing() } set { _probeGroup = newValue } }
  public init(probeGroup: Entity) { self.probeGroup = probeGroup }
  init() {}
}
open class ImageBasedLightTextureGenerator: NSObject, @unchecked Sendable {
  public convenience init(device: any MTLDevice) { self.init() }
  open func generateDiffuse(using: any MTLCommandBuffer, fromSkyboxCube: any MTLTexture, quality: TextureSamplingQuality, into: any MTLTexture) throws { throw _unavailable() }
  open func generateSpecular(using: any MTLCommandBuffer, fromSkyboxCube: any MTLTexture, quality: TextureSamplingQuality, into: any MTLTexture) throws { throw _unavailable() }
  open func makeDiffuseDescriptor(fromCube: any MTLTexture) throws -> MTLTextureDescriptor { throw _unavailable() }
  open func makeSpecularDescriptor(fromCube: any MTLTexture) throws -> MTLTextureDescriptor { throw _unavailable() }
}
open class SkyboxGenerator: NSObject, @unchecked Sendable {
  public convenience init(device: any MTLDevice) { self.init() }
  open func generateSkybox(using: any MTLCommandBuffer, fromEquirectangular: any MTLTexture, quality: TextureSamplingQuality, into: any MTLTexture) throws { throw _unavailable() }
  open func makeDescriptor(fromEquirectangular: any MTLTexture) throws -> MTLTextureDescriptor { throw _unavailable() }
}
public enum TextureSamplingQuality: Sendable {
  case low
  case normal
  case high
  case veryHigh
}
extension AnimationResource {
  public static func makeActionAnimation<T>(for a: T, duration: TimeInterval, name: String, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode, trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float) throws -> AnimationResource { throw _unavailable() }
}
extension AnimationLibraryComponent { public struct AnimationCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  public var startIndex: Int = 0
  public var endIndex: Int = 0
  public init(dictionaryLiteral: (String, AnimationResource)...) {  }
  init() {}
  public func index(after: AnimationLibraryComponent.AnimationCollection.Index) -> AnimationLibraryComponent.AnimationCollection.Index { _missing("index") }
  public func formIndex(after: inout AnimationLibraryComponent.AnimationCollection.Index) {  }
  public func makeIterator() -> AnimationLibraryComponent.AnimationCollection.Iterator { _missing("makeIterator") }
} }
extension AnimationLibraryComponent.AnimationCollection { public struct Index: @unchecked Sendable {
  init() {}
} }
extension AnimationLibraryComponent.AnimationCollection { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension SampledAnimation { public struct SkeletalAnimationOperation: @unchecked Sendable {
  init() {}
} }
extension SampledAnimation.SkeletalAnimationOperation { public struct RootMotionOptions: @unchecked Sendable {
  init() {}
} }
public struct AnimationView: @unchecked Sendable {
  public var source: (any AnimationDefinition)? = nil
  public var name: String = ""
  public var bindTarget: BindTarget = .jointTransforms
  public var blendLayer: Int32 = 0
  public var speed: Float = 0
  public var delay: TimeInterval = 0
  public var duration: TimeInterval = 0
  public var offset: TimeInterval = 0
  public var trimDuration: TimeInterval? = nil
  public var trimStart: TimeInterval? = nil
  public var trimEnd: TimeInterval? = nil
  public var repeatMode: AnimationRepeatMode = .none
  private var _fillMode: AnimationFillMode?; public var fillMode: AnimationFillMode { get { _fillMode ?? _missing() } set { _fillMode = newValue } }
  public init(source: any AnimationDefinition, name: String, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode, trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float) { self.name = name; self.blendLayer = blendLayer; self.repeatMode = repeatMode; self.fillMode = fillMode; self.trimStart = trimStart; self.trimEnd = trimEnd; self.trimDuration = trimDuration; self.offset = offset; self.delay = delay; self.speed = speed }
  init() {}
}
public struct BindPath: @unchecked Sendable {
  public var parts: [BindPath.Part] = []
  init() {}
}
extension BindPath { public enum Part: Sendable, Equatable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  case anchorEntity(String)
  case entity(String)
  case jointTransforms
  case parameter(String)
  case scene(String)
  case transform
  case billboardBlendFactor
  case opacity
  case material(Int)
  case materialParameter(String)
  case blendShapeWeights
  case blendShapeWeightsAtIndex(Int)
  case blendShapeWeightsWithID(BlendShapeWeightsData.ID)
  case ikSolver(IKComponent.Solver.ID?)
  case skeletalPose(SkeletalPose.ID)
  case rootMotion
} }
extension BindTarget { public struct ScenePath: @unchecked Sendable {
  public var `self`: BindTarget = .jointTransforms
  init() {}
  public func anchorEntity(_ a: String) -> BindTarget.EntityPath { _missing("anchorEntity") }
} }
extension BindTarget.EntityPath {
  public func blendShapeWeights() -> BindTarget { .jointTransforms }
  public func blendShapeWeightsAtIndex(_ a: Int) -> BindTarget { .jointTransforms }
  public func blendShapeWeightsWithID(_ a: BlendShapeWeightsData.ID) -> BindTarget { .jointTransforms }
  public func ikSolver(_ a: IKComponent.Solver.ID?) -> BindTarget.IkSolverPath { _missing("ikSolver") }
  public func skeletalPose(_ a: SkeletalPose.ID) -> BindTarget { .jointTransforms }
}
extension BindTarget { public struct MaterialPath: @unchecked Sendable {
  public var anisotropyAngleScale: BindTarget = .jointTransforms
  public var anisotropyLevelScale: BindTarget = .jointTransforms
  public var baseColorTint: BindTarget = .jointTransforms
  public var clearcoatRoughnessScale: BindTarget = .jointTransforms
  public var clearcoatScale: BindTarget = .jointTransforms
  public var customValue: BindTarget = .jointTransforms
  public var emissiveColor: BindTarget = .jointTransforms
  public var emissiveIntensity: BindTarget = .jointTransforms
  public var metallicScale: BindTarget = .jointTransforms
  public var opacityThreshold: BindTarget = .jointTransforms
  public var roughnessScale: BindTarget = .jointTransforms
  private var _secondaryTextureCoordinate: BindTarget.TextureCoordinateTransformPath?; public var secondaryTextureCoordinate: BindTarget.TextureCoordinateTransformPath { get { _secondaryTextureCoordinate ?? _missing() } set { _secondaryTextureCoordinate = newValue } }
  public var sheenTint: BindTarget = .jointTransforms
  public var specularScale: BindTarget = .jointTransforms
  private var _textureCoordinate: BindTarget.TextureCoordinateTransformPath?; public var textureCoordinate: BindTarget.TextureCoordinateTransformPath { get { _textureCoordinate ?? _missing() } set { _textureCoordinate = newValue } }
  init() {}
} }
extension BindTarget { public struct TextureCoordinateTransformPath: @unchecked Sendable {
  public var offset: BindTarget = .jointTransforms
  init() {}
} }
extension BindTarget { public struct IkSolverPath: @unchecked Sendable {
  init() {}
  public func constraintLookAtTarget(_ a: String) -> BindTarget { .jointTransforms }
  public func constraintTarget(_ a: String) -> BindTarget { .jointTransforms }
} }
public struct BindableValuesReference: @unchecked Sendable {
  init() {}
}
public struct InternalBindPath: @unchecked Sendable {
  init() {}
}
public struct BlendTreeAnimation: @unchecked Sendable {
  private var _root: (any BlendTreeNode)?; public var root: any BlendTreeNode { get { _root ?? _missing() } set { _root = newValue } }
  public var name: String = ""
  public var bindTarget: BindTarget = .jointTransforms
  public var blendLayer: Int32 = 0
  public var isAdditive: Bool = false
  public var speed: Float = 0
  public var delay: TimeInterval = 0
  public var duration: TimeInterval = 0
  public var offset: TimeInterval = 0
  public var trimDuration: TimeInterval? = nil
  public var trimStart: TimeInterval? = nil
  public var trimEnd: TimeInterval? = nil
  public var repeatMode: AnimationRepeatMode = .none
  private var _fillMode: AnimationFillMode?; public var fillMode: AnimationFillMode { get { _fillMode ?? _missing() } set { _fillMode = newValue } }
  public init(_ a: any BlendTreeNode, name: String, isAdditive: Bool, bindTarget: BindTarget?, blendLayer: Int32, repeatMode: AnimationRepeatMode, fillMode: AnimationFillMode, trimStart: TimeInterval?, trimEnd: TimeInterval?, trimDuration: TimeInterval?, offset: TimeInterval, delay: TimeInterval, speed: Float) { self.name = name; self.isAdditive = isAdditive; self.blendLayer = blendLayer; self.repeatMode = repeatMode; self.fillMode = fillMode; self.trimStart = trimStart; self.trimEnd = trimEnd; self.trimDuration = trimDuration; self.offset = offset; self.delay = delay; self.speed = speed }
  init() {}
}
public protocol BlendTreeNode {
  var name: String { get }
  var weight: BlendWeight { get }
}
extension BlendTreeNode {
  public var name: String { "" }
}
public struct BlendTreeBlendNode: @unchecked Sendable {
  public var name: String = ""
  private var _weight: BlendWeight?; public var weight: BlendWeight { get { _weight ?? _missing() } set { _weight = newValue } }
  public var isAdditive: Bool = false
  public var sources: [any BlendTreeNode] = []
  public init(sources: [any BlendTreeNode], name: String, weight: BlendWeight, isAdditive: Bool) { self.sources = sources; self.name = name; self.weight = weight; self.isAdditive = isAdditive }
  init() {}
}
public struct BlendTreeSourceNode: @unchecked Sendable {
  public var name: String = ""
  public var source: (any AnimationDefinition)? = nil
  private var _weight: BlendWeight?; public var weight: BlendWeight { get { _weight ?? _missing() } set { _weight = newValue } }
  public init(source: any AnimationDefinition, name: String, weight: BlendWeight) { self.name = name; self.weight = weight }
  init() {}
}
public struct BlendTreeInvalidNode: @unchecked Sendable {
  public var name: String = ""
  private var _weight: BlendWeight?; public var weight: BlendWeight { get { _weight ?? _missing() } set { _weight = newValue } }
  init() {}
}
public enum BlendWeight: Sendable, Equatable {
  case bindTarget(BindTarget, defaultWeight: Float)
  case parameter(String, defaultWeight: Float)
  case value(Float)
}
open class AnimationGraphResource: NSObject, @unchecked Sendable {
  open var parameterNames: [String] = []
  public convenience init(definition: Data, nodeResourceMapping: [Int : AnimationResource], skeletonResource: SkeletonResource) throws { self.init() }
  public static func validate(definition: Data, nodeResourceMapping: [Int : AnimationResource], skeletonResource: SkeletonResource) -> [String] { [] }
}
public struct AnimationGraphComponent: @unchecked Sendable {
  private var _graph: AnimationGraphResource?; public var graph: AnimationGraphResource { get { _graph ?? _missing() } set { _graph = newValue } }
  public var activeNodes: [any AnimationGraphComponent.ActiveNode] = []
  public var activeClipNodes: [AnimationGraphComponent.ActiveClipNode] = []
  public var activeStateMachineNodes: [AnimationGraphComponent.ActiveStateMachineNode] = []
  public var activeTags: [AnimationGraphComponent.ActiveTag] = []
  public init(graph: AnimationGraphResource) { self.graph = graph }
  init() {}
}
extension AnimationGraphComponent { public protocol ActiveNode {
  var id: Int { get }
  var name: String { get }
  var wasReset: Bool { get }
} }
extension AnimationGraphComponent.ActiveNode {
  public var id: Int { 0 }
  public var name: String { "" }
  public var wasReset: Bool { false }
}
extension AnimationGraphComponent { public struct ActiveClipNode: @unchecked Sendable {
  public var name: String = ""
  public var id: Int = 0
  public var currentCycle: Float = 0
  public var wasReset: Bool = false
  init() {}
} }
extension AnimationGraphComponent { public struct ActiveStateMachineNode: @unchecked Sendable {
  public var id: Int = 0
  public var name: String = ""
  public var currentState: Int = 0
  public var previousState: Int = 0
  public var lastTransition: Int = 0
  public var wasReset: Bool = false
  init() {}
} }
extension AnimationGraphComponent { public struct ActiveTag: @unchecked Sendable {
  public var id: Int = 0
  public var name: String = ""
  init() {}
} }
public struct CharacterControllerComponent: @unchecked Sendable {
  public var height: Float = 0
  public var radius: Float = 0
  public var skinWidth: Float = 0
  public var slopeLimit: Float = 0
  public var stepLimit: Float = 0
  public var upVector: SIMD3<Float> = .zero
  private var _collisionFilter: CollisionFilter?; public var collisionFilter: CollisionFilter { get { _collisionFilter ?? _missing() } set { _collisionFilter = newValue } }
  public static var defaultHeight: Float { 0 }
  public static var defaultRadius: Float { 0 }
  public static var defaultSkinWidth: Float { 0 }
  public static var defaultSlopeLimit: Float { 0 }
  public static var defaultStepLimit: Float { 0 }
  public static var defaultUpVector: SIMD3<Float> { .zero }
  public init() {  }
  public init(radius: Float, height: Float, skinWidth: Float, slopeLimit: Float, stepLimit: Float, upVector: SIMD3<Float>, collisionFilter: CollisionFilter) { self.radius = radius; self.height = height; self.skinWidth = skinWidth; self.slopeLimit = slopeLimit; self.stepLimit = stepLimit; self.upVector = upVector; self.collisionFilter = collisionFilter }
}
public struct JointTransforms: Equatable, @unchecked Sendable {
  public var startIndex: Int = 0
  public var endIndex: Int = 0
  public init() {  }
  public init<S>(_ a: S) {  }
  public init(arrayLiteral: Transform...) {  }
}
extension CharacterControllerComponent { public struct Collision: @unchecked Sendable {
  private var _characterEntity: Entity?; public var characterEntity: Entity { get { _characterEntity ?? _missing() } set { _characterEntity = newValue } }
  private var _hitEntity: Entity?; public var hitEntity: Entity { get { _hitEntity ?? _missing() } set { _hitEntity = newValue } }
  public var hitNormal: SIMD3<Float> = .zero
  public var hitPosition: SIMD3<Float> = .zero
  public var moveDirection: SIMD3<Float> = .zero
  public var moveDistance: Float = 0
  public init(characterEntity: Entity, hitEntity: Entity, hitPosition: SIMD3<Float>, hitNormal: SIMD3<Float>, moveDirection: SIMD3<Float>, moveDistance: Float) { self.characterEntity = characterEntity; self.hitEntity = hitEntity; self.hitPosition = hitPosition; self.hitNormal = hitNormal; self.moveDirection = moveDirection; self.moveDistance = moveDistance }
  init() {}
} }
extension CharacterControllerComponent { public struct CollisionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public static let bottom = CollisionFlags(rawValue: 1 << 0)
  public static let none = CollisionFlags(rawValue: 1 << 1)
  public static let side = CollisionFlags(rawValue: 1 << 2)
  public static let top = CollisionFlags(rawValue: 1 << 3)
} }
public struct CharacterControllerStateComponent: @unchecked Sendable {
  public var isOnGround: Bool = false
  public var velocity: SIMD3<Float> = .zero
  public init() {  }
}
public struct SkeletalPosesComponent: @unchecked Sendable {
  private var _poses: SkeletalPoseSet?; public var poses: SkeletalPoseSet { get { _poses ?? _missing() } set { _poses = newValue } }
  public init(poses: [SkeletalPose]) {  }
  init() {}
}
public struct SkeletalPose: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var jointNames: [String] = []
  private var _jointTransforms: JointTransforms?; public var jointTransforms: JointTransforms { get { _jointTransforms ?? _missing() } set { _jointTransforms = newValue } }
  public init(id: SkeletalPose.ID, from: MeshResource.Skeleton) {  }
  init() {}
}
public struct SkeletalPoseSet: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  public init() {  }
  public func contains(_ a: SkeletalPose.ID) -> Bool { false }
}
public struct IKComponent: @unchecked Sendable {
  public var resource: IKResource? = nil
  private var _solvers: IKComponent.SolverCollection?; public var solvers: IKComponent.SolverCollection { get { _solvers ?? _missing() } set { _solvers = newValue } }
  public init(resource: IKResource?) { self.resource = resource }
  init() {}
}
extension IKComponent { open class Constraint: NSObject, @unchecked Sendable {
  private var _animationOverrideWeight: (position: Float, rotation: Float)?; open var animationOverrideWeight: (position: Float, rotation: Float) { get { _animationOverrideWeight ?? _missing() } set { _animationOverrideWeight = newValue } }
  private var _demands: IKComponent.Constraint.DemandOptions?; open var demands: IKComponent.Constraint.DemandOptions { get { _demands ?? _missing() } set { _demands = newValue } }
  open var id: UUID = UUID()
  open var lookAtTargetPosition: SIMD3<Float> = .zero
  open var name: String = ""
  private var _offset: Transform?; open var offset: Transform { get { _offset ?? _missing() } set { _offset = newValue } }
  private var _target: Transform?; open var target: Transform { get { _target ?? _missing() } set { _target = newValue } }
} }
extension IKComponent.Constraint { public struct DemandOptions: @unchecked Sendable {
  init() {}
} }
extension IKComponent { open class Joint: NSObject, @unchecked Sendable {
  open var fkWeightPerAxis: SIMD3<Float> = .zero
  open var id: UUID = UUID()
  open var name: String = ""
  open var rotationStiffness: SIMD3<Float> = .zero
} }
extension IKComponent { open class Solver: NSObject, @unchecked Sendable {
  private var _constraints: IKComponent.ConstraintCollection?; open var constraints: IKComponent.ConstraintCollection { get { _constraints ?? _missing() } set { _constraints = newValue } }
  open var globalFkWeight: Float = 0
  open var id: UUID = UUID()
  private var _joints: IKComponent.JointCollection?; open var joints: IKComponent.JointCollection { get { _joints ?? _missing() } set { _joints = newValue } }
  open var maxIterations: Int = 0
  open func reset() {  }
} }
extension IKComponent.Solver { public struct ID: @unchecked Sendable {
  init() {}
} }
extension IKComponent { public struct ConstraintCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  init() {}
} }
extension IKComponent { public struct JointCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  init() {}
} }
extension IKComponent { public struct SolverCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  init() {}
} }
open class IKResource: NSObject, @unchecked Sendable {
  open var solverDefinitions: [IKSolverDefinition] = []
  public convenience init(rig: IKRig) throws { self.init() }
}
public struct IKSolverDefinition: @unchecked Sendable {
  public var id: UUID = UUID()
  private var _rigDefinition: IKRig?; public var rigDefinition: IKRig { get { _rigDefinition ?? _missing() } set { _rigDefinition = newValue } }
  init() {}
}
public struct IKRig: @unchecked Sendable {
  private var _joints: IKRig.JointCollection?; public var joints: IKRig.JointCollection { get { _joints ?? _missing() } set { _joints = newValue } }
  private var _constraints: IKRig.ConstraintsCollection?; public var constraints: IKRig.ConstraintsCollection { get { _constraints ?? _missing() } set { _constraints = newValue } }
  public var globalFkWeight: Float = 0
  public var globalLimitsWeight: Float = 0
  public var maxIterations: Int = 0
  public init(named: String, rootJoint: SkeletonResource.Joint) throws {  }
  public init(for a: MeshResource.Skeleton) throws {  }
  init() {}
}
extension IKRig { public struct Constraint: @unchecked Sendable {
  public var id: UUID = UUID()
  public var jointName: String = ""
  public var name: String = ""
  private var _offset: Transform?; public var offset: Transform { get { _offset ?? _missing() } set { _offset = newValue } }
  public var orientationDemand: IKRig.Constraint.IKOrientationDemand? = nil
  public var positionDemand: IKRig.Constraint.IKPositionDemand? = nil
  init() {}
  public static func lookAtAbsolute(named: String, on: String, lookingAlong: SIMD3<Float>, orientationWeight: SIMD3<Float>) -> IKRig.Constraint { _missing("lookAtAbsolute") }
  public static func lookAtAdditive(named: String, on: String, lookingAlong: SIMD3<Float>, orientationWeight: SIMD3<Float>) -> IKRig.Constraint { _missing("lookAtAdditive") }
  public static func orient(named: String, on: String, orientationWeight: SIMD3<Float>) -> IKRig.Constraint { _missing("orient") }
  public static func parent(named: String, on: String, positionWeight: SIMD3<Float>, orientationWeight: SIMD3<Float>) -> IKRig.Constraint { _missing("parent") }
  public static func point(named: String, on: String, positionWeight: SIMD3<Float>) -> IKRig.Constraint { _missing("point") }
} }
extension IKRig.Constraint { public struct ID: @unchecked Sendable {
  init() {}
} }
extension IKRig.Constraint { public struct IKOrientationDemand: @unchecked Sendable {
  public var influenceDepthMaxJointCount: Int = 0
  public var mode: IKRig.Constraint.IKOrientationDemand.Mode = .orientation
  public var weight: SIMD3<Float> = .zero
  public init() {  }
} }
extension IKRig.Constraint.IKOrientationDemand { public enum Mode: Sendable {
  case absoluteLookAt(targetAxis: SIMD3<Float>)
  case additiveLookAt(targetAxis: SIMD3<Float>)
  case orientation
} }
extension IKRig.Constraint { public struct IKPositionDemand: @unchecked Sendable {
  public var influenceDepthMaxJointCount: Int = 0
  public var mode: IKRig.Constraint.IKPositionDemand.Mode = .poleVector
  public var weight: SIMD3<Float> = .zero
  public init() {  }
} }
extension IKRig.Constraint.IKPositionDemand { public enum Mode: Sendable {
  case poleVector
  case reach
} }
extension IKRig { public struct ConstraintsCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  init() {}
} }
extension IKRig { public struct Joint: @unchecked Sendable {
  public var active: Bool = false
  public var fkWeightPerAxis: SIMD3<Float> = .zero
  public var id: UUID = UUID()
  public var limits: IKRig.Joint.LimitsDefinition? = nil
  public var name: String = ""
  public var parentID: IKRig.Joint.ID? = nil
  private var _restTransform: Transform?; public var restTransform: Transform { get { _restTransform ?? _missing() } set { _restTransform = newValue } }
  public var rotationStiffness: SIMD3<Float> = .zero
  public init(name: String, parentID: IKRig.Joint.ID?, restTransform: Transform) { self.name = name; self.parentID = parentID; self.restTransform = restTransform }
  init() {}
} }
extension IKRig.Joint { public struct ID: @unchecked Sendable {
  init() {}
} }
extension IKRig.Joint { public struct LimitsDefinition: @unchecked Sendable {
  public var boneAxis: IKRig.Joint.LimitsDefinition.Axis = .x
  public var maximumAngles: SIMD3<Float> = .zero
  public var minimumAngles: SIMD3<Float> = .zero
  public var weight: Float = 0
  public init(weight: Float, boneAxis: IKRig.Joint.LimitsDefinition.Axis, minimumAngles: SIMD3<Float>, maximumAngles: SIMD3<Float>) { self.weight = weight; self.boneAxis = boneAxis; self.minimumAngles = minimumAngles; self.maximumAngles = maximumAngles }
  init() {}
} }
extension IKRig.Joint.LimitsDefinition { public enum Axis: Sendable {
  case x
  case y
  case z
} }
extension IKRig { public struct JointCollection: @unchecked Sendable {
  public var count: Int = 0
  public var isEmpty: Bool = true
  init() {}
} }
open class SkeletonResource: NSObject, @unchecked Sendable {
  private var _rootJoint: SkeletonResource.Joint?; open var rootJoint: SkeletonResource.Joint { get { _rootJoint ?? _missing() } set { _rootJoint = newValue } }
  private var _animationEvaluation: SkeletonResource.AnimationEvaluation?; open var animationEvaluation: SkeletonResource.AnimationEvaluation { get { _animationEvaluation ?? _missing() } set { _animationEvaluation = newValue } }
  open var name: String = ""
  public convenience init(named: String, rootJoint: SkeletonResource.Joint, animationEvaluation: SkeletonResource.AnimationEvaluation) throws { self.init(); self.rootJoint = rootJoint; self.animationEvaluation = animationEvaluation }
  public convenience init(from: MeshResource.Skeleton) throws { self.init() }
}
extension SkeletonResource { public struct Joint: Identifiable, @unchecked Sendable {
  public var id: String = ""
  public var name: String = ""
  private var _restPoseTransform: Transform?; public var restPoseTransform: Transform { get { _restPoseTransform ?? _missing() } set { _restPoseTransform = newValue } }
  public var children: [SkeletonResource.Joint] = []
  public init(_ a: String, restPoseTransform: Transform, children: @escaping () throws -> [SkeletonResource.Joint]) throws { self.restPoseTransform = restPoseTransform }
  init() {}
} }
extension SkeletonResource { public struct JointBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: [SkeletonResource.Joint]...) -> [SkeletonResource.Joint] { [] }
  public static func buildExpression(_ a: [SkeletonResource.Joint]) -> [SkeletonResource.Joint] { [] }
  public static func buildExpression(_ a: SkeletonResource.Joint) -> [SkeletonResource.Joint] { [] }
} }
extension SkeletonResource { public struct AnimationEvaluation: @unchecked Sendable {
  public var ikResources: [IKResource] = []
  public var blendMasks: [SkeletonResource.BlendMask] = []
  public init(ikResources: [IKResource], blendMasks: [SkeletonResource.BlendMask]) { self.ikResources = ikResources; self.blendMasks = blendMasks }
  init() {}
} }
extension SkeletonResource { public struct BlendMask: Identifiable, @unchecked Sendable {
  public var jointWeights: [String : Float] = [:]
  public var id: String = ""
  public var name: String = ""
  public init(name: String, jointWeights: [String : Float]) { self.name = name; self.jointWeights = jointWeights }
  init() {}
} }
open class RetargetingConfiguration: NSObject, @unchecked Sendable {
  private var _sourceSkeleton: SkeletonResource?; open var sourceSkeleton: SkeletonResource { get { _sourceSkeleton ?? _missing() } set { _sourceSkeleton = newValue } }
  private var _targetSkeleton: SkeletonResource?; open var targetSkeleton: SkeletonResource { get { _targetSkeleton ?? _missing() } set { _targetSkeleton = newValue } }
  public static func automatchBiped(_ a: SkeletonResource, sourceTransform: Transform, to: SkeletonResource, targetTransform: Transform, jointOffsets: [String : simd_quatf]) throws -> RetargetingConfiguration { throw _unavailable() }
  public static func automatchBiped(_ a: SkeletonResource, to: SkeletonResource, jointOffsets: [String : simd_quatf]) throws -> RetargetingConfiguration { throw _unavailable() }
  public static func automatchQuadruped(_ a: SkeletonResource, sourceTransform: Transform, to: SkeletonResource, targetTransform: Transform, jointOffsets: [String : simd_quatf]) throws -> RetargetingConfiguration { throw _unavailable() }
}
open class NavigationMeshResource: NSObject, @unchecked Sendable {
  open var vertices: [SIMD3<Float>] = []
  open var polygonIndices: [[Int]] = []
  open var areas: [NavigationMeshResource.Area] = []
  open var flags: [[NavigationMeshResource.Flag]] = []
  open var offMeshConnections: [NavigationMeshResource.OffMeshConnection] = []
  private var _heightData: NavigationMeshResource.HeightData?; open var heightData: NavigationMeshResource.HeightData { get { _heightData ?? _missing() } set { _heightData = newValue } }
  open var layer: NavigationMeshResource.Layer? = nil
  private var _configuration: NavigationMeshResource.Configuration?; open var configuration: NavigationMeshResource.Configuration { get { _configuration ?? _missing() } set { _configuration = newValue } }
  public convenience init(mesh: MeshResource, offMeshConnections: [NavigationMeshResource.OffMeshConnection], configuration: NavigationMeshResource.Configuration) throws { self.init(); self.offMeshConnections = offMeshConnections; self.configuration = configuration }
  public convenience init(meshDescriptor: MeshDescriptor, offMeshConnections: [NavigationMeshResource.OffMeshConnection], configuration: NavigationMeshResource.Configuration) throws { self.init(); self.offMeshConnections = offMeshConnections; self.configuration = configuration }
  public convenience init(named: String, in b: Bundle?) throws { self.init() }
  public convenience init(triangleIndices: [UInt32], vertices: [SIMD3<Float>], offMeshConnections: [NavigationMeshResource.OffMeshConnection], configuration: NavigationMeshResource.Configuration) throws { self.init(); self.vertices = vertices; self.offMeshConnections = offMeshConnections; self.configuration = configuration }
  public convenience init(polygonIndices: [[Int]], vertices: [SIMD3<Float>], offMeshConnections: [NavigationMeshResource.OffMeshConnection], configuration: NavigationMeshResource.Configuration, areas: [NavigationMeshResource.Area], flags: [[NavigationMeshResource.Flag]], heightData: NavigationMeshResource.HeightData) throws { self.init(); self.polygonIndices = polygonIndices; self.vertices = vertices; self.offMeshConnections = offMeshConnections; self.configuration = configuration; self.areas = areas; self.flags = flags; self.heightData = heightData }
  open func markAreaInBox(boundingBox: BoundingBox, area: NavigationMeshResource.Area) {  }
  open func markFlagInBox(boundingBox: BoundingBox, flag: NavigationMeshResource.Flag) {  }
  open func markAreaInCylinder(position: SIMD3<Float>, radius: Float, halfHeight: Float, area: NavigationMeshResource.Area) {  }
  open func markFlagInCylinder(position: SIMD3<Float>, radius: Float, halfHeight: Float, flag: NavigationMeshResource.Flag) {  }
  open func markAreaOnPolygons(polygonIndices: [Int], area: NavigationMeshResource.Area) {  }
  open func markFlagOnPolygons(polygonIndices: [Int], flag: NavigationMeshResource.Flag) {  }
  open func markAreaOnOffMeshConnections(offMeshConnectionIndices: [Int], area: NavigationMeshResource.Area) {  }
  open func markFlagOnOffMeshConnections(offMeshConnectionIndices: [Int], flag: NavigationMeshResource.Flag) {  }
  open func removeAreaInBox(boundingBox: BoundingBox, area: NavigationMeshResource.Area) {  }
  open func removeFlagInBox(boundingBox: BoundingBox, flag: NavigationMeshResource.Flag) {  }
  open func removeAreaInCylinder(position: SIMD3<Float>, radius: Float, halfHeight: Float, area: NavigationMeshResource.Area) {  }
  open func removeFlagInCylinder(position: SIMD3<Float>, radius: Float, halfHeight: Float, flag: NavigationMeshResource.Flag) {  }
  open func removeAreaOnPolygons(polygonIndices: [Int], area: NavigationMeshResource.Area) {  }
  open func removeFlagOnPolygons(polygonIndices: [Int], flag: NavigationMeshResource.Flag) {  }
  open func removeAreaOnOffMeshConnections(offMeshConnectionIndices: [Int], area: NavigationMeshResource.Area) {  }
  open func removeFlagOnOffMeshConnections(offMeshConnectionIndices: [Int], flag: NavigationMeshResource.Flag) {  }
}
extension NavigationMeshResource { public struct Configuration: @unchecked Sendable {
  public var characterHeight: Double = 0
  public var characterRadius: Double = 0
  public var walkableSlopeAngle: Double = 0
  public var walkableClimb: Double = 0
  public var cellSize: Double = 0
  public var cellHeight: Double = 0
  public var partitionMethod: NavigationMeshResource.Configuration.PartitionMethod = .watershed
  public var minimumCellsPerRegion: Int = 0
  public var minimumCellsToMergeRegions: Int = 0
  public var maximumEdgeLength: Double = 0
  public var maximumSimplificationError: Double = 0
  public var maximumVerticesPerPolygon: Int = 0
  public var detailSampleDistance: Double = 0
  public var detailSampleMaximumError: Double = 0
  public init(cellSize: Double, cellHeight: Double, walkableSlopeAngle: Double, characterHeight: Double, walkableClimb: Double, characterRadius: Double) { self.cellSize = cellSize; self.cellHeight = cellHeight; self.walkableSlopeAngle = walkableSlopeAngle; self.characterHeight = characterHeight; self.walkableClimb = walkableClimb; self.characterRadius = characterRadius }
  init() {}
} }
extension NavigationMeshResource.Configuration { public enum PartitionMethod: Sendable {
  case watershed
  case monotone
  case layer
} }
extension NavigationMeshResource { public struct Area: Hashable, @unchecked Sendable {
  public init(_ a: UInt8) {  }
  init() {}
} }
extension NavigationMeshResource { public struct Flag: @unchecked Sendable {
  public init(_ a: UInt16) {  }
  init() {}
} }
extension NavigationMeshResource { public struct FlagGroup: @unchecked Sendable {
  public init(_ a: UInt64) {  }
  init() {}
  public func setFlag(_ a: NavigationMeshResource.Flag) {  }
  public func unsetFlag(_ a: NavigationMeshResource.Flag) {  }
} }
extension NavigationMeshResource { public struct OffMeshConnection: @unchecked Sendable {
  public var startPoint: SIMD3<Float> = .zero
  public var endPoint: SIMD3<Float> = .zero
  public var isBidirectional: Bool = false
  public var radius: Float = 0
  public var label: String = ""
  public init(startPoint: SIMD3<Float>, endPoint: SIMD3<Float>, radius: Float, isBidirectional: Bool, label: String) { self.startPoint = startPoint; self.endPoint = endPoint; self.radius = radius; self.isBidirectional = isBidirectional; self.label = label }
  init() {}
} }
extension NavigationMeshResource { public struct HeightData: @unchecked Sendable {
  public var vertices: [SIMD3<Float>] = []
  public var triangleIndices: [[Int]] = []
  public var polygonTriangleIndices: [Int] = []
  public init(vertices: [SIMD3<Float>], triangleIndices: [[Int]], polygonTriangleIndices: [Int]) { self.vertices = vertices; self.triangleIndices = triangleIndices; self.polygonTriangleIndices = polygonTriangleIndices }
  init() {}
} }
extension NavigationMeshResource { public struct Layer: @unchecked Sendable {
  public init(_ a: UInt32) {  }
  init() {}
} }
extension NavigationMeshResource { public struct PathNode: @unchecked Sendable {
  public var category: NavigationMeshResource.PathNode.Category = .meshPoint
  public var position: SIMD3<Float> = .zero
  public var label: String = ""
  public init(position: SIMD3<Float>, category: NavigationMeshResource.PathNode.Category, label: String) { self.position = position; self.category = category; self.label = label }
  init() {}
} }
extension NavigationMeshResource.PathNode { public enum Category: Sendable {
  case meshPoint
  case offMeshConnection
} }
public struct NavigationMeshComponent: @unchecked Sendable {
  public var navigationMeshes: [NavigationMeshResource] = []
  public init(navigationMeshes: [NavigationMeshResource]) { self.navigationMeshes = navigationMeshes }
  init() {}
}
public struct NavigationComponent: @unchecked Sendable {
  public var layer: NavigationMeshResource.Layer? = nil
  public var filter: NavigationComponent.Filter? = nil
  public init(layer: NavigationMeshResource.Layer?, filter: NavigationComponent.Filter?) { self.layer = layer; self.filter = filter }
  init() {}
}
extension NavigationComponent { public struct Filter: @unchecked Sendable {
  private var _includeFlags: NavigationMeshResource.FlagGroup?; public var includeFlags: NavigationMeshResource.FlagGroup { get { _includeFlags ?? _missing() } set { _includeFlags = newValue } }
  private var _ignoreFlags: NavigationMeshResource.FlagGroup?; public var ignoreFlags: NavigationMeshResource.FlagGroup { get { _ignoreFlags ?? _missing() } set { _ignoreFlags = newValue } }
  public var areaCosts: [NavigationMeshResource.Area : Float] = [:]
  public init() {  }
} }
public struct NavigationController: @unchecked Sendable {
  public var pathfindStatus: NavigationController.PathfindStatus = .none
  public var currentPath: [NavigationMeshResource.PathNode] = []
  public init(entity: Entity) throws {  }
  init() {}
  public func requestPath(to: SIMD3<Float>) {  }
  public func requestPath(from: SIMD3<Float>, to: SIMD3<Float>) {  }
  public func stopPathfind() {  }
  public func computePath(to: SIMD3<Float>) async -> [NavigationMeshResource.PathNode]? { nil }
  public func computePath(from: SIMD3<Float>, to: SIMD3<Float>) async -> [NavigationMeshResource.PathNode]? { nil }
}
extension NavigationController { public enum PathfindStatus: Sendable {
  case inProgress
  case succeeded
  case failed
  case none
} }
public enum ShapeResourceError: Swift.Error, Sendable {
  case convexPolyhedronGenerationFailed
  case staticMeshGenerationFailed
}
extension CollisionCastHit { public struct TriangleHit: @unchecked Sendable {
  public var faceIndex: Int = 0
  public var uv: SIMD2<Float> = .zero
  init() {}
} }
public struct PhysicsSimulationComponent: @unchecked Sendable {
  private var _collisionOptions: PhysicsSimulationComponent.CollisionOptions?; public var collisionOptions: PhysicsSimulationComponent.CollisionOptions { get { _collisionOptions ?? _missing() } set { _collisionOptions = newValue } }
  public var gravity: SIMD3<Float> = .zero
  private var _solverIterations: PhysicsSimulationComponent.SolverIterations?; public var solverIterations: PhysicsSimulationComponent.SolverIterations { get { _solverIterations ?? _missing() } set { _solverIterations = newValue } }
  public init() {  }
  public static func nearestSimulationEntity(for a: Entity) -> Entity? { nil }
}
extension PhysicsSimulationComponent { public struct CollisionOptions: @unchecked Sendable {
  public static var all: PhysicsSimulationComponent.CollisionOptions { _missing() }
  public static var none: PhysicsSimulationComponent.CollisionOptions { _missing() }
  public static var reportKinematicVsKinematic: PhysicsSimulationComponent.CollisionOptions { _missing() }
  public static var reportKinematicVsStatic: PhysicsSimulationComponent.CollisionOptions { _missing() }
  init() {}
} }
extension PhysicsSimulationComponent { public struct SolverIterations: @unchecked Sendable {
  public var positionIterations: Int = 0
  public var velocityIterations: Int = 0
  public init(positionIterations: Int, velocityIterations: Int) { self.positionIterations = positionIterations; self.velocityIterations = velocityIterations }
  init() {}
} }
extension PhysicsBodyComponent {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
}
extension PhysicsMassProperties {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
}
public struct ParticleEmitterComponent: @unchecked Sendable {
  public var birthDirection: ParticleEmitterComponent.BirthDirection = .local
  public var birthLocation: ParticleEmitterComponent.BirthLocation = .surface
  public var burstCount: Int = 0
  public var burstCountVariation: Int = 0
  public var emissionDirection: SIMD3<Float> = .zero
  public var emitterShape: ParticleEmitterComponent.EmitterShape = .box
  public var emitterShapeSize: SIMD3<Float> = .zero
  public var fieldSimulationSpace: ParticleEmitterComponent.SimulationSpace = .global
  public var isEmitting: Bool = false
  private var _mainEmitter: ParticleEmitterComponent.ParticleEmitter?; public var mainEmitter: ParticleEmitterComponent.ParticleEmitter { get { _mainEmitter ?? _missing() } set { _mainEmitter = newValue } }
  public var particlesInheritTransform: Bool = false
  public var radialAmount: Float = 0
  public var simulationState: ParticleEmitterComponent.SimulationState = .pause
  public var spawnInheritsParentColor: Bool = false
  public var spawnOccasion: ParticleEmitterComponent.SpawnOccasion = .onBirth
  public var spawnSpreadFactor: Float = 0
  public var spawnSpreadFactorVariation: Float = 0
  public var spawnVelocityFactor: Float = 0
  public var spawnedEmitter: ParticleEmitterComponent.ParticleEmitter? = nil
  public var speed: Float = 0
  public var speedVariation: Float = 0
  private var _timing: ParticleEmitterComponent.Timing?; public var timing: ParticleEmitterComponent.Timing { get { _timing ?? _missing() } set { _timing = newValue } }
  public var torusInnerRadius: Float = 0
  public init() {  }
  public func burst() {  }
  public func restart() {  }
}
extension ParticleEmitterComponent { public struct ParticleEmitter: @unchecked Sendable {
  public var acceleration: SIMD3<Float> = .zero
  public var angle: Float = 0
  public var angleVariation: Float = 0
  public var angularSpeed: Float = 0
  public var angularSpeedVariation: Float = 0
  public var attractionCenter: SIMD3<Float> = .zero
  public var attractionStrength: Float = 0
  public var billboardMode: ParticleEmitterComponent.ParticleEmitter.BillboardMode = .billboard
  public var birthRate: Float = 0
  public var birthRateVariation: Float = 0
  public var blendMode: ParticleEmitterComponent.ParticleEmitter.BlendMode = .additive
  private var _color: ParticleEmitterComponent.ParticleEmitter.ParticleColor?; public var color: ParticleEmitterComponent.ParticleEmitter.ParticleColor { get { _color ?? _missing() } set { _color = newValue } }
  public var colorEvolutionPower: Float = 0
  public var dampingFactor: Float = 0
  public var image: TextureResource? = nil
  public var imageSequence: ParticleEmitterComponent.ParticleEmitter.ImageSequence? = nil
  public var isLightingEnabled: Bool = false
  public var lifeSpan: Double = 0
  public var lifeSpanVariation: Double = 0
  public var mass: Float = 0
  public var massVariation: Float = 0
  public var noiseAnimationSpeed: Float = 0
  public var noiseScale: Float = 0
  public var noiseStrength: Float = 0
  public var opacityCurve: ParticleEmitterComponent.ParticleEmitter.OpacityCurve = .constant
  public var size: Float = 0
  public var sizeMultiplierAtEndOfLifespan: Float = 0
  public var sizeMultiplierAtEndOfLifespanPower: Float = 0
  public var sizeVariation: Float = 0
  public var sortOrder: ParticleEmitterComponent.ParticleEmitter.SortOrder = .decreasingAge
  public var spreadingAngle: Float = 0
  public var stretchFactor: Float = 0
  public var vortexDirection: SIMD3<Float> = .zero
  public var vortexStrength: Float = 0
  public init() {  }
} }
extension ParticleEmitterComponent.ParticleEmitter { public struct ImageSequence: @unchecked Sendable {
  public var animationMode: ParticleEmitterComponent.ParticleEmitter.ImageSequence.AnimationRepeatMode = .autoReverse
  public var columnCount: Int = 0
  public var frameRate: Float = 0
  public var frameRateVariation: Float = 0
  public var initialFrame: Int = 0
  public var initialFrameVariation: Int = 0
  public var rowCount: Int = 0
  public init() {  }
} }
extension ParticleEmitterComponent.ParticleEmitter.ImageSequence { public enum AnimationRepeatMode: Sendable {
  case autoReverse
  case looping
  case playOnce
} }
extension ParticleEmitterComponent.ParticleEmitter { public enum BillboardMode: Sendable {
  case billboard
  case billboardYAligned
  case free(axis: SIMD3<Float>, variation: Float)
} }
extension ParticleEmitterComponent.ParticleEmitter { public enum BlendMode: Sendable {
  case additive
  case alpha
  case opaque
} }
extension ParticleEmitterComponent.ParticleEmitter { public enum OpacityCurve: Sendable {
  case constant
  case easeFadeIn
  case easeFadeOut
  case gradualFadeInOut
  case linearFadeIn
  case linearFadeOut
  case quickFadeInOut
} }
extension ParticleEmitterComponent.ParticleEmitter { public enum ParticleColor: Sendable {
  case constant(ParticleEmitterComponent.ParticleEmitter.ParticleColor.ColorValue)
  case evolving(start: ParticleEmitterComponent.ParticleEmitter.ParticleColor.ColorValue, end: ParticleEmitterComponent.ParticleEmitter.ParticleColor.ColorValue)
} }
extension ParticleEmitterComponent.ParticleEmitter.ParticleColor { public enum ColorValue: Sendable {
} }
extension ParticleEmitterComponent.ParticleEmitter { public enum SortOrder: Sendable {
  case decreasingAge
  case decreasingDepth
  case decreasingID
  case increasingAge
  case increasingDepth
  case increasingID
  case unsorted
} }
extension ParticleEmitterComponent { public struct Presets: @unchecked Sendable {
  public static var fireworks: ParticleEmitterComponent { _missing() }
  public static var impact: ParticleEmitterComponent { _missing() }
  public static var magic: ParticleEmitterComponent { _missing() }
  public static var rain: ParticleEmitterComponent { _missing() }
  public static var snow: ParticleEmitterComponent { _missing() }
  public static var sparks: ParticleEmitterComponent { _missing() }
  init() {}
} }
extension ParticleEmitterComponent { public enum BirthDirection: Sendable {
  case local
  case normal
  case world
} }
extension ParticleEmitterComponent { public enum BirthLocation: Sendable {
  case surface
  case vertices(count: SIMD3<UInt>)
  case volume
} }
extension ParticleEmitterComponent { public enum EmitterShape: Sendable {
  case box
  case cone
  case cylinder
  case plane
  case point
  case sphere
  case torus
} }
extension ParticleEmitterComponent { public enum SimulationSpace: Sendable {
  case global
  case local
} }
extension ParticleEmitterComponent { public enum SimulationState: Sendable {
  case pause
  case play
  case stop
} }
extension ParticleEmitterComponent { public enum SpawnOccasion: Sendable {
  case onBirth
  case onDeath
  case onUpdate
} }
extension ParticleEmitterComponent { public enum Timing: Sendable {
  case once(warmUp: TimeInterval?, emit: ParticleEmitterComponent.Timing.VariableDuration)
  case repeating(warmUp: TimeInterval?, emit: ParticleEmitterComponent.Timing.VariableDuration, idle: ParticleEmitterComponent.Timing.VariableDuration?)
} }
extension ParticleEmitterComponent.Timing { public struct VariableDuration: @unchecked Sendable {
  public var duration: TimeInterval = 0
  public var variation: TimeInterval? = nil
  public init(duration: TimeInterval, variation: TimeInterval?) { self.duration = duration; self.variation = variation }
  init() {}
} }
public struct ComputeGraphComponent: @unchecked Sendable {
  public var randomSeed: UInt32? = nil
  public var resource: ComputeGraphResource? = nil
  public var state: ComputeGraphComponent.SimulationState = .paused
  public init() {  }
  public init(resource: ComputeGraphResource) { self.resource = resource }
  public func fastForward() {  }
  public func fastForward(stepCount: Int, stepDeltaTime: Float) {  }
  public func firstBufferIndex(type: String) -> Int? { nil }
  public func pause() {  }
  public func play() {  }
  public func replaceUniforms(_ a: Data) {  }
  public func setBuffer(_ a: (any MTLBuffer)?, bufferOffset: Int, elementCount: Int?, at: Int) {  }
  public func setTexture(_ a: (any MTLTexture)?, at: Int) {  }
  public func setUniformData(_ a: RawSpan, for b: ComputeGraphComponent.UniformHandle) {  }
  public func setUniformValue<V>(_ a: V, for b: ComputeGraphComponent.UniformHandle) {  }
  public func setUniformValue<V>(_ a: V, named: String) -> Bool { false }
  public func step() {  }
  public func uniformHandle(named: String) -> ComputeGraphComponent.UniformHandle? { nil }
}
extension ComputeGraphComponent { public struct UniformHandle: @unchecked Sendable {
  init() {}
} }
extension ComputeGraphComponent { public enum SimulationState: Sendable {
  case paused
  case playing
  case stepping
} }
open class ComputeGraphResource: NSObject, @unchecked Sendable {
  public convenience init(contentsOf: URL) async throws { self.init() }
  public convenience init(contentsOf: URL, bundle: Bundle?) async throws { self.init() }
}
extension ComputeGraphResource { public struct BufferInfo: @unchecked Sendable {
  public init(buffer: any MTLBuffer, bufferOffset: Int, elementCount: Int) {  }
  init() {}
} }
extension ComputeGraphResource { public struct Dependencies: @unchecked Sendable {
  public init() {  }
} }
public struct ComputeGraphOutputComponent: @unchecked Sendable {
  init() {}
}
public struct ComputeGraphRuntimeComponent: @unchecked Sendable {
  init() {}
}
public struct ComputeGraphViewpointComponent: @unchecked Sendable {
  public var viewDirection: SIMD3<Float>? = nil
  public var viewPosition: SIMD3<Float>? = nil
  public init() {  }
}
open class ComputeGraphSharedUniforms: NSObject, @unchecked Sendable {
  open func setUniform<V>(_ a: V) {  }
  open func setUniformTransform<V>(_ a: @escaping (V, Entity) -> V) {  }
  open func setUniformTransform<V>(type: V.Type, transform: @escaping (inout MutableRawSpan, Entity) -> Void) {  }
  open func uniform<V>(_ a: V.Type) -> V? { nil }
}
public struct ForceEffectComponent: @unchecked Sendable {
  public var effects: [any ForceEffectBase] = []
  public var simulationState: ForceEffectComponent.SimulationState? = nil
  public init(effect: any ForceEffectBase) {  }
  public init(effects: [any ForceEffectBase], simulationState: ForceEffectComponent.SimulationState) { self.effects = effects; self.simulationState = simulationState }
  init() {}
}
extension ForceEffectComponent { public enum SimulationState: Sendable {
  case pause
  case resume
  case start
} }
public struct ForceEffect: @unchecked Sendable {
  public var mask: CollisionGroup = []
  private var _orientation: simd_quatf?; public var orientation: simd_quatf { get { _orientation ?? _missing() } set { _orientation = newValue } }
  public var position: SIMD3<Float> = .zero
  public var spatialFalloff: SpatialForceFalloff? = nil
  public var strengthScale: Float = 0
  public var timedFalloff: TimedForceFalloff? = nil
  init() {}
}
public struct ConstantForceEffect: @unchecked Sendable {
  public var direction: SIMD3<Float> = .zero
  public var forceMode: ForceMode = .acceleration
  public var parameterTypes: PhysicsBodyParameterTypes = []
  public var strength: Float = 0
  public init(strength: Double, direction: SIMD3<Float>) { self.direction = direction }
  init() {}
  public func update(parameters: inout ForceEffectParameters) {  }
}
public struct ConstantRadialForceEffect: @unchecked Sendable {
  public var forceMode: ForceMode = .acceleration
  public var parameterTypes: PhysicsBodyParameterTypes = []
  public var strength: Float = 0
  public init(strength: Double) {  }
  init() {}
  public func update(parameters: inout ForceEffectParameters) {  }
}
public struct DragForceEffect: @unchecked Sendable {
  public var forceMode: ForceMode = .acceleration
  public var parameterTypes: PhysicsBodyParameterTypes = []
  public var strength: Float = 0
  public init(strength: Double) {  }
  init() {}
  public func update(parameters: inout ForceEffectParameters) {  }
}
public struct RadialForceEffect: @unchecked Sendable {
  public var forceMode: ForceMode = .acceleration
  public var parameterTypes: PhysicsBodyParameterTypes = []
  public var restDistance: Float = 0
  public var strength: Float = 0
  public init(strength: Double, restDistance: Double) {  }
  init() {}
  public func update(parameters: inout ForceEffectParameters) {  }
}
public struct TurbulenceForceEffect: @unchecked Sendable {
  public var forceMode: ForceMode = .acceleration
  public var parameterTypes: PhysicsBodyParameterTypes = []
  public var smoothness: Float = 0
  public var speed: Float = 0
  public var strength: Float = 0
  public init(strength: Double, smoothness: Double, speed: Double) {  }
  init() {}
  public func update(parameters: inout ForceEffectParameters) {  }
}
public struct VortexForceEffect: @unchecked Sendable {
  public var axis: SIMD3<Float> = .zero
  public var forceMode: ForceMode = .acceleration
  public var parameterTypes: PhysicsBodyParameterTypes = []
  public var strength: Float = 0
  public init(strength: Double, axis: SIMD3<Float>) { self.axis = axis }
  init() {}
  public func update(parameters: inout ForceEffectParameters) {  }
}
public enum ForceEffectBounds: Sendable {
  case sphere(radius: Double)
}
public struct SpatialForceFalloff: @unchecked Sendable {
  private var _bounds: ForceEffectBounds?; public var bounds: ForceEffectBounds { get { _bounds ?? _missing() } set { _bounds = newValue } }
  public var distanceOffset: Double = 0
  public var rate: Double = 0
  public init(bounds: ForceEffectBounds, rate: Double, distanceOffset: Double) { self.bounds = bounds; self.rate = rate; self.distanceOffset = distanceOffset }
  init() {}
}
public struct TimedForceFalloff: @unchecked Sendable {
  public var duration: TimeInterval = 0
  public var rate: Double = 0
  public init(duration: TimeInterval, rate: Double) { self.duration = duration; self.rate = rate }
  init() {}
}
public protocol ForceEffectProtocol {
  var forceMode: ForceMode { get }
  var parameterTypes: PhysicsBodyParameterTypes { get }
  func update(parameters: inout ForceEffectParameters)
}
extension ForceEffectProtocol {
  public var forceMode: ForceMode { .acceleration }
  public var parameterTypes: PhysicsBodyParameterTypes { [] }
  public func update(parameters: inout ForceEffectParameters) {  }
}
public struct PhysicsBodyParameterTypes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let angularVelocity = PhysicsBodyParameterTypes(rawValue: 1 << 0)
  public static let distance = PhysicsBodyParameterTypes(rawValue: 1 << 1)
  public static let inertiaTensor = PhysicsBodyParameterTypes(rawValue: 1 << 2)
  public static let mass = PhysicsBodyParameterTypes(rawValue: 1 << 3)
  public static let orientation = PhysicsBodyParameterTypes(rawValue: 1 << 4)
  public static let position = PhysicsBodyParameterTypes(rawValue: 1 << 5)
  public static let velocity = PhysicsBodyParameterTypes(rawValue: 1 << 6)
}
public struct ForceEffectParameters: @unchecked Sendable {
  public var elapsedTime: TimeInterval = 0
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var fixedDeltaTime: TimeInterval = 0
  public var physicsBodyCount: Int = 0
  init() {}
  public func setForce(_ a: SIMD3<Float>, index: Int) {  }
  public func setTorque(_ a: SIMD3<Float>, index: Int) {  }
}
public struct ForceEffectEvent: @unchecked Sendable {
  private var _parameters: ForceEffectParameters?; public var parameters: ForceEffectParameters { get { _parameters ?? _missing() } set { _parameters = newValue } }
  init() {}
}
public struct UnsafeForceEffectBuffer: @unchecked Sendable {
  public var count: Int = 0
  init() {}
}
extension UnsafeForceEffectBuffer { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public enum ForceMode: Sendable {
  case acceleration
  case force
  case impulse
  case velocity
}
public protocol ForceEffectBase {
  associatedtype ForceEffectType
  var effect: Self.ForceEffectType { get }
  var mask: CollisionGroup { get }
  var orientation: simd_quatf { get }
  var position: SIMD3<Float> { get }
  var spatialFalloff: SpatialForceFalloff? { get }
  var strengthScale: Float { get }
  var timedFalloff: TimedForceFalloff? { get }
}
extension ForceEffectBase {
  public var mask: CollisionGroup { [] }
  public var position: SIMD3<Float> { .zero }
  public var spatialFalloff: SpatialForceFalloff? { nil }
  public var strengthScale: Float { 0 }
  public var timedFalloff: TimedForceFalloff? { nil }
}
public struct GeometricPin: Hashable, @unchecked Sendable {
  public var entity: Entity? = nil
  public var name: String = ""
  private var _offsetOrientation: simd_quatf?; public var offsetOrientation: simd_quatf { get { _offsetOrientation ?? _missing() } set { _offsetOrientation = newValue } }
  public var offsetPosition: SIMD3<Float> = .zero
  public var orientation: simd_quatf? = nil
  public var position: SIMD3<Float>? = nil
  public init(named: String, offsetPosition: SIMD3<Float>, offsetOrientation: simd_quatf) { self.offsetPosition = offsetPosition; self.offsetOrientation = offsetOrientation }
  public init(named: String, skeletalJointName: String, offsetPosition: SIMD3<Float>, offsetOrientation: simd_quatf) { self.offsetPosition = offsetPosition; self.offsetOrientation = offsetOrientation }
  init() {}
  public func orientation(relativeTo: Entity?) -> simd_quatf? { nil }
  public func position(relativeTo: Entity?) -> SIMD3<Float>? { nil }
}
public struct GeometricPinsComponent: @unchecked Sendable {
  public var pins: Set<GeometricPin> = []
  public init() {  }
  public func removePin(named: String) -> GeometricPin? { nil }
  public func set(pin: GeometricPin) {  }
}
public protocol PhysicsJoint {
  var checksForInternalCollisions: Bool { get }
  var isActive: Bool { get }
  var pin0: GeometricPin { get }
  var pin1: GeometricPin { get }
  func addToSimulation() throws -> Entity
}
extension PhysicsJoint {
  public var checksForInternalCollisions: Bool { false }
  public var isActive: Bool { false }
  public func addToSimulation() throws -> Entity { throw _unavailable() }
}
public struct PhysicsJointsComponent: @unchecked Sendable {
  private var _joints: PhysicsJoints?; public var joints: PhysicsJoints { get { _joints ?? _missing() } set { _joints = newValue } }
  public init() {  }
}
public struct EntityGeometricPins: @unchecked Sendable {
  public var count: Int = 0
  private var _entity: Entity?; public var entity: Entity { get { _entity ?? _missing() } set { _entity = newValue } }
  public var isEmpty: Bool = true
  init() {}
  public func makeIterator() -> EntityGeometricPins.Iterator { _missing("makeIterator") }
  public func remove(named: String) {  }
  public func set(named: String, position: SIMD3<Float>, orientation: simd_quatf) -> GeometricPin { _missing("set") }
  public func set(named: String, position: SIMD3<Float>, orientation: simd_quatf, relativeTo: Entity?) -> GeometricPin { _missing("set") }
  public func set(named: String, skeletalJointName: String, position: SIMD3<Float>, orientation: simd_quatf) -> GeometricPin { _missing("set") }
}
extension EntityGeometricPins { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct AttachedTransformComponent: @unchecked Sendable {
  public var source: GeometricPin? = nil
  private var _target: GeometricPin?; public var target: GeometricPin { get { _target ?? _missing() } set { _target = newValue } }
  public init(source: GeometricPin?, target: GeometricPin) { self.source = source; self.target = target }
  init() {}
}
public struct PhysicsRevoluteJoint: @unchecked Sendable {
  public var angularLimit: ClosedRange<Float>? = nil
  public init(pin0: GeometricPin, pin1: GeometricPin, angularLimit: ClosedRange<Float>?, checksForInternalCollisions: Bool) { self.angularLimit = angularLimit }
  init() {}
}
public struct PhysicsPrismaticJoint: @unchecked Sendable {
  public var linearLimit: ClosedRange<Float>? = nil
  public init(pin0: GeometricPin, pin1: GeometricPin, linearLimit: ClosedRange<Float>?, checksForInternalCollisions: Bool) { self.linearLimit = linearLimit }
  init() {}
}
public struct PhysicsSphericalJoint: @unchecked Sendable {
  public var angularLimitInYZ: (Float, Float)? = nil
  public init(pin0: GeometricPin, pin1: GeometricPin, angularLimitInYZ: (Float, Float)?, checksForInternalCollisions: Bool) { self.angularLimitInYZ = angularLimitInYZ }
  init() {}
}
public struct PhysicsCustomJoint: @unchecked Sendable {
  public var angularMotionAroundX: PhysicsCustomJoint.MotionLimit = .fixed
  public var angularMotionAroundY: PhysicsCustomJoint.MotionLimit = .fixed
  public var angularMotionAroundZ: PhysicsCustomJoint.MotionLimit = .fixed
  public var linearMotionAlongX: PhysicsCustomJoint.MotionLimit = .fixed
  public var linearMotionAlongY: PhysicsCustomJoint.MotionLimit = .fixed
  public var linearMotionAlongZ: PhysicsCustomJoint.MotionLimit = .fixed
  public init(pin0: GeometricPin, pin1: GeometricPin, linearMotionAlongX: PhysicsCustomJoint.MotionLimit, linearMotionAlongY: PhysicsCustomJoint.MotionLimit, linearMotionAlongZ: PhysicsCustomJoint.MotionLimit, angularMotionAroundX: PhysicsCustomJoint.MotionLimit, angularMotionAroundY: PhysicsCustomJoint.MotionLimit, angularMotionAroundZ: PhysicsCustomJoint.MotionLimit, checksForInternalCollisions: Bool) { self.linearMotionAlongX = linearMotionAlongX; self.linearMotionAlongY = linearMotionAlongY; self.linearMotionAlongZ = linearMotionAlongZ; self.angularMotionAroundX = angularMotionAroundX; self.angularMotionAroundY = angularMotionAroundY; self.angularMotionAroundZ = angularMotionAroundZ }
  init() {}
}
extension PhysicsCustomJoint { public enum MotionLimit: Sendable {
  case fixed
  case range(ClosedRange<Float>)
  case unlimited
} }
public struct PhysicsDistanceJoint: @unchecked Sendable {
  private var _distanceLimit: ClosedRange<Float>?; public var distanceLimit: ClosedRange<Float> { get { _distanceLimit ?? _missing() } set { _distanceLimit = newValue } }
  public var tolerance: Float = 0
  public init(pin0: GeometricPin, pin1: GeometricPin, distanceLimit: ClosedRange<Float>, checksForInternalCollisions: Bool) { self.distanceLimit = distanceLimit }
  init() {}
}
public struct PhysicsFixedJoint: @unchecked Sendable {
  public var checksForInternalCollisions: Bool = false
  public init(pin0: GeometricPin, pin1: GeometricPin) {  }
  init() {}
}
public struct PhysicsJoints: @unchecked Sendable {
  public init(_ a: any Sequence<any PhysicsJoint>) {  }
  init() {}
}
public struct ClothSimulationComponent: @unchecked Sendable {
  private var _solver: ClothSimulationComponent.Solver?; public var solver: ClothSimulationComponent.Solver { get { _solver ?? _missing() } set { _solver = newValue } }
  public var gravity: SIMD3<Float> = .zero
  public var wind: SIMD3<Float> = .zero
  public var dampingFactor: Float = 0
  private var _materials: ClothSimulationComponent.MaterialCollection?; public var materials: ClothSimulationComponent.MaterialCollection { get { _materials ?? _missing() } set { _materials = newValue } }
  private var _frictionOverrides: ClothSimulationComponent.FrictionOverridesCollection?; public var frictionOverrides: ClothSimulationComponent.FrictionOverridesCollection { get { _frictionOverrides ?? _missing() } set { _frictionOverrides = newValue } }
  public var timeStep: Float = 0
  private var _maximumStepsPerUpdate: ClothSimulationComponent.MaximumStepsPerUpdate?; public var maximumStepsPerUpdate: ClothSimulationComponent.MaximumStepsPerUpdate { get { _maximumStepsPerUpdate ?? _missing() } set { _maximumStepsPerUpdate = newValue } }
  private var _speedLimit: ClothSimulationComponent.SpeedLimit?; public var speedLimit: ClothSimulationComponent.SpeedLimit { get { _speedLimit ?? _missing() } set { _speedLimit = newValue } }
  public var meshCollidersUpdateInterval: Int = 0
  public init(solver: ClothSimulationComponent.Solver) { self.solver = solver }
  public init() {  }
}
extension ClothSimulationComponent { public struct Solver: @unchecked Sendable {
  init() {}
  public static func gaussSeidel(iterationCount: Int) -> ClothSimulationComponent.Solver { _missing("gaussSeidel") }
  public static func jacobi(iterationCount: Int) -> ClothSimulationComponent.Solver { _missing("jacobi") }
} }
extension ClothSimulationComponent { public struct MaterialCollection: @unchecked Sendable {
  init() {}
  public func remove(name: String) {  }
} }
extension ClothSimulationComponent { public enum Material: Sendable {
  case bodyMaterial(ClothBodyMaterial)
  case colliderMaterial(ClothColliderMaterial)
} }
extension ClothSimulationComponent { public struct FrictionOverridesCollection: @unchecked Sendable {
  init() {}
  public func removeOverride(forKey: ClothSimulationComponent.FrictionOverridesCollection.Key) {  }
} }
extension ClothSimulationComponent.FrictionOverridesCollection { public struct Key: @unchecked Sendable {
  public init(_ a: String, _ b: String) {  }
  init() {}
} }
extension ClothSimulationComponent.FrictionOverridesCollection { public struct Value: @unchecked Sendable {
  public var staticFriction: Float = 0
  public var kineticFriction: Float = 0
  public init(kineticFriction: Float, staticFriction: Float) { self.kineticFriction = kineticFriction; self.staticFriction = staticFriction }
  init() {}
} }
extension ClothSimulationComponent { public struct MaximumStepsPerUpdate: @unchecked Sendable {
  public static var automatic: ClothSimulationComponent.MaximumStepsPerUpdate { _missing() }
  init() {}
  public static func fixed(steps: Int) -> ClothSimulationComponent.MaximumStepsPerUpdate { _missing("fixed") }
} }
extension ClothSimulationComponent { public struct SpeedLimit: @unchecked Sendable {
  public static var unlimited: ClothSimulationComponent.SpeedLimit { _missing() }
  public static var automatic: ClothSimulationComponent.SpeedLimit { _missing() }
  init() {}
} }
public struct ClothBodyComponent: @unchecked Sendable {
  private var _mesh: ClothMeshResource?; public var mesh: ClothMeshResource { get { _mesh ?? _missing() } set { _mesh = newValue } }
  public var initialMeshDraping: ClothPoseResource? = nil
  public var visualMesh: LowLevelMesh? = nil
  public var materialNames: [String] = []
  public var mass: Float = 0
  public var targetShapes: [ClothBodyComponent.TargetShape] = []
  public var inflationConstraint: ClothBodyComponent.InflationConstraint? = nil
  private var _colliderBinding: ClothBodyComponent.ColliderBinding?; public var colliderBinding: ClothBodyComponent.ColliderBinding { get { _colliderBinding ?? _missing() } set { _colliderBinding = newValue } }
  public init(mesh: ClothMeshResource, meshDraping: ClothPoseResource?) { self.mesh = mesh }
  init() {}
  public static func resetDeformation(entity: Entity) {  }
  public func enableCollisions(towards: ClothCollisionGroupSet) {  }
  public func disableCollisions(towards: ClothCollisionGroupSet) {  }
}
extension ClothBodyComponent { public struct ParticleMotionType: @unchecked Sendable {
  public static var dynamic: ClothBodyComponent.ParticleMotionType { _missing() }
  public static var kinematic: ClothBodyComponent.ParticleMotionType { _missing() }
  init() {}
} }
extension ClothBodyComponent { public struct TargetShape: @unchecked Sendable {
  public var weight: Float = 0
  private var _space: ClothCoordinateSpace?; public var space: ClothCoordinateSpace { get { _space ?? _missing() } set { _space = newValue } }
  public init(for a: ClothBodyComponent) {  }
  init() {}
} }
extension ClothBodyComponent.TargetShape { public struct PositionConstraint: @unchecked Sendable {
  public var position: SIMD3<Float> = .zero
  public var stiffness: Float = 0
  public init(position: SIMD3<Float>, stiffness: Float) { self.position = position; self.stiffness = stiffness }
  init() {}
} }
extension ClothBodyComponent { public struct ExternalForce: @unchecked Sendable {
  public var vector: SIMD3<Float> = .zero
  public init() {  }
  public init(_ a: SIMD3<Float>) {  }
} }
extension ClothBodyComponent { public struct InflationConstraint: @unchecked Sendable {
  public var targetVolume: Float? = nil
  public var stiffness: Float = 0
  public init(targetVolume: Float, stiffness: Float) { self.targetVolume = targetVolume; self.stiffness = stiffness }
  public init(stiffness: Float) { self.stiffness = stiffness }
  init() {}
} }
extension ClothBodyComponent { public struct ColliderBinding: @unchecked Sendable {
  public var sourceCollider: Entity? = nil
  public var isEnabled: Bool = false
  public var teleportThresholdSpeed: Float = 0
  init() {}
} }
public struct ClothBodyMaterial: @unchecked Sendable {
  public var springStiffness: Float = 0
  public var bendStiffness: Float = 0
  public var crossTetherStiffness: Float = 0
  public var laplacianDamping: Float = 0
  public var staticFriction: Float = 0
  public var kineticFriction: Float = 0
  public init() {  }
}
public struct ClothGrabComponent: @unchecked Sendable {
  private var _mode: ClothGrabComponent.GrabMode?; public var mode: ClothGrabComponent.GrabMode { get { _mode ?? _missing() } set { _mode = newValue } }
  private var _falloff: ClothGrabComponent.Falloff?; public var falloff: ClothGrabComponent.Falloff { get { _falloff ?? _missing() } set { _falloff = newValue } }
  public var isGrabbing: Bool = false
  public init(mode: ClothGrabComponent.GrabMode) { self.mode = mode }
  init() {}
}
extension ClothGrabComponent { public struct GrabMode: @unchecked Sendable {
  public static var ray: ClothGrabComponent.GrabMode { _missing() }
  init() {}
  public static func volume(shape: ClothVolumeShape) -> ClothGrabComponent.GrabMode { _missing("volume") }
} }
extension ClothGrabComponent { public struct Falloff: @unchecked Sendable {
  public static var disabled: ClothGrabComponent.Falloff { _missing() }
  public static var enabled: ClothGrabComponent.Falloff { _missing() }
  init() {}
} }
public struct ClothForceVolumeComponent: @unchecked Sendable {
  public var windForce: SIMD3<Float> = .zero
  public var constantForce: SIMD3<Float> = .zero
  private var _shape: ClothVolumeShape?; public var shape: ClothVolumeShape { get { _shape ?? _missing() } set { _shape = newValue } }
  public var falloffStart: Float = 0
  public var noiseAmplitude: Float = 0
  public var noiseFrequency: Float = 0
  public init(shape: ClothVolumeShape) { self.shape = shape }
  init() {}
}
public struct ClothQueryVolumeComponent: @unchecked Sendable {
  private var _shape: ClothVolumeShape?; public var shape: ClothVolumeShape { get { _shape ?? _missing() } set { _shape = newValue } }
  public var queryEntities: [Entity] = []
  public init(shape: ClothVolumeShape) { self.shape = shape }
  init() {}
}
public struct ClothCoordinateSpace: @unchecked Sendable {
  public static var simulation: ClothCoordinateSpace { _missing() }
  public static var local: ClothCoordinateSpace { _missing() }
  init() {}
}
public struct PerClothVertexData: @unchecked Sendable {
  public var vertexCount: Int = 0
  init() {}
  public func reset() {  }
}
public struct ClothMeshShape: @unchecked Sendable {
  private var _mesh: ClothMeshResource?; public var mesh: ClothMeshResource { get { _mesh ?? _missing() } set { _mesh = newValue } }
  public var bias: Float = 0
  public init(mesh: ClothMeshResource, bias: Float) { self.mesh = mesh; self.bias = bias }
  init() {}
}
public struct ClothPlaneShape: @unchecked Sendable {
  public var normal: SIMD3<Float> = .zero
  public var bias: Float = 0
  public init(normal: SIMD3<Float>, bias: Float) { self.normal = normal; self.bias = bias }
  init() {}
}
public struct ClothBoxShape: @unchecked Sendable {
  public var size: SIMD3<Float> = .zero
  public init(size: SIMD3<Float>) { self.size = size }
  init() {}
}
public struct ClothRoundedBoxShape: @unchecked Sendable {
  public var size: SIMD3<Float> = .zero
  public var edgeRadius: Float = 0
  public init(size: SIMD3<Float>, edgeRadius: Float) { self.size = size; self.edgeRadius = edgeRadius }
  init() {}
}
public struct ClothSphereShape: @unchecked Sendable {
  public var radius: Float = 0
  public init(radius: Float) { self.radius = radius }
  init() {}
}
public struct ClothCapsuleShape: @unchecked Sendable {
  public var height: Float = 0
  public var radius: Float = 0
  public init(height: Float, radius: Float) { self.height = height; self.radius = radius }
  init() {}
}
public enum ClothVolumeShape: Sendable {
  case box(ClothBoxShape)
  case roundedBox(ClothRoundedBoxShape)
  case sphere(ClothSphereShape)
  case capsule(ClothCapsuleShape)
  case plane(ClothPlaneShape)
}
public struct ClothColliderComponent: @unchecked Sendable {
  private var _shape: ClothColliderShape?; public var shape: ClothColliderShape { get { _shape ?? _missing() } set { _shape = newValue } }
  public var materialNames: [String] = []
  private var _collisionFilter: ClothCollisionFilter?; public var collisionFilter: ClothCollisionFilter { get { _collisionFilter ?? _missing() } set { _collisionFilter = newValue } }
  public var isCollisionResponseEnabled: Bool = false
  public init(shape: ClothColliderShape) { self.shape = shape }
  public init(mesh: ClothMeshResource, bias: Float) {  }
  public init(meshShape: ClothMeshShape) {  }
  init() {}
  public func enableCollisions(towards: ClothCollisionGroupSet) {  }
  public func disableCollisions(towards: ClothCollisionGroupSet) {  }
}
public enum ClothColliderShape: Sendable {
  case box(ClothBoxShape)
  case roundedBox(ClothRoundedBoxShape)
  case sphere(ClothSphereShape)
  case capsule(ClothCapsuleShape)
  case plane(ClothPlaneShape)
  case mesh(ClothMeshShape)
}
public struct ClothColliderMaterial: @unchecked Sendable {
  public var kineticFriction: Float = 0
  public var staticFriction: Float = 0
  public init() {  }
}
public struct ClothCollisionFilter: @unchecked Sendable {
  public var groups: ClothCollisionGroupSet = []
  public var mask: ClothCollisionGroupSet = []
  public init(groups: ClothCollisionGroupSet, mask: ClothCollisionGroupSet) { self.groups = groups; self.mask = mask }
  init() {}
}
public struct ClothCollisionGroupSet: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let all = ClothCollisionGroupSet(rawValue: 1 << 0)
  public static let defaultBodies = ClothCollisionGroupSet(rawValue: 1 << 1)
  public static let defaultColliders = ClothCollisionGroupSet(rawValue: 1 << 2)
}
public enum ClothSimulationEvents: Sendable {
}
extension ClothSimulationEvents { public struct Start: @unchecked Sendable {
  private var _simulationEntity: Entity?; public var simulationEntity: Entity { get { _simulationEntity ?? _missing() } set { _simulationEntity = newValue } }
  init() {}
} }
extension ClothSimulationEvents { public struct BeforeUpdate: @unchecked Sendable {
  private var _simulationEntity: Entity?; public var simulationEntity: Entity { get { _simulationEntity ?? _missing() } set { _simulationEntity = newValue } }
  public var updateCount: UInt64 = 0
  public var deltaTime: TimeInterval = 0
  init() {}
} }
extension ClothSimulationEvents { public struct AfterUpdate: @unchecked Sendable {
  private var _simulationEntity: Entity?; public var simulationEntity: Entity { get { _simulationEntity ?? _missing() } set { _simulationEntity = newValue } }
  public var updateCount: UInt64 = 0
  public var deltaTime: TimeInterval = 0
  init() {}
} }
public enum ClothBodyEvents: Sendable {
}
extension ClothBodyEvents { public struct NewSimulationPositions: @unchecked Sendable {
  private var _bodyEntity: Entity?; public var bodyEntity: Entity { get { _bodyEntity ?? _missing() } set { _bodyEntity = newValue } }
  public var updateCount: UInt64 = 0
  init() {}
  @discardableResult public func withLocalSpacePositions<Result>(_ a: @escaping (Span<SIMD3<Float>>) -> Result) -> Result { _missing("withLocalSpacePositions") }
  @discardableResult public func withSimulationSpacePositions<Result>(_ a: @escaping (Span<SIMD3<Float>>) -> Result) -> Result { _missing("withSimulationSpacePositions") }
} }
public enum ClothColliderEvents: Sendable {
}
extension ClothColliderEvents { public struct NewBodyCollisions: @unchecked Sendable {
  private var _colliderEntity: Entity?; public var colliderEntity: Entity { get { _colliderEntity ?? _missing() } set { _colliderEntity = newValue } }
  public var updateCount: UInt64 = 0
  init() {}
  @discardableResult public func withCollisions<Result>(_ a: @escaping (Span<ClothColliderEvents.NewBodyCollisions.Collision>) -> Result) -> Result { _missing("withCollisions") }
} }
extension ClothColliderEvents.NewBodyCollisions { public struct Collision: @unchecked Sendable {
  private var _bodyEntity: Entity?; public var bodyEntity: Entity { get { _bodyEntity ?? _missing() } set { _bodyEntity = newValue } }
  public var bodyComponent: ClothBodyComponent? = nil
  init() {}
  @discardableResult public func withParticleIndices<Result>(_ a: @escaping (Span<UInt32>) -> Result) -> Result { _missing("withParticleIndices") }
} }
public enum ClothQueryVolumeEvents: Sendable {
}
extension ClothQueryVolumeEvents { public struct NewBodyIntersections: @unchecked Sendable {
  private var _queryVolumeEntity: Entity?; public var queryVolumeEntity: Entity { get { _queryVolumeEntity ?? _missing() } set { _queryVolumeEntity = newValue } }
  public var updateCount: UInt64 = 0
  init() {}
  @discardableResult public func withIntersections<Result>(_ a: @escaping (Span<ClothQueryVolumeEvents.NewBodyIntersections.Intersection>) -> Result) -> Result { _missing("withIntersections") }
} }
extension ClothQueryVolumeEvents.NewBodyIntersections { public struct Intersection: @unchecked Sendable {
  private var _bodyEntity: Entity?; public var bodyEntity: Entity { get { _bodyEntity ?? _missing() } set { _bodyEntity = newValue } }
  public var bodyComponent: ClothBodyComponent? = nil
  init() {}
  @discardableResult public func withParticleIndices<Result>(_ a: @escaping (Span<UInt32>) -> Result) -> Result { _missing("withParticleIndices") }
} }
open class ClothMeshResource: NSObject, @unchecked Sendable {
  public static var defaultTargetEdgeLength: Float { 0 }
  open var vertexCount: Int = 0
  open var indexCount: Int = 0
  open var isWatertight: Bool = false
  open var volume: Float? = nil
  public convenience init(positions: [SIMD3<Float>], triangleIndices: [UInt32]) throws { self.init() }
  public convenience init(from: MeshResource) throws { self.init() }
  public static func patch(size: SIMD2<Float>, targetEdgeLength: Float) throws -> Self { throw _unavailable() }
  public static func box(size: SIMD3<Float>, targetEdgeLength: Float) throws -> Self { throw _unavailable() }
  public static func sphere(radius: Float, targetEdgeLength: Float) throws -> Self { throw _unavailable() }
  public static func capsule(height: Float, radius: Float, targetEdgeLength: Float) throws -> Self { throw _unavailable() }
  public static func cylinder(height: Float, radius: Float, withCaps: Bool, targetEdgeLength: Float) throws -> Self { throw _unavailable() }
  open func position(at: UInt32) -> SIMD3<Float> { .zero }
  @discardableResult open func withPositions<Result>(_ a: @escaping (Span<SIMD3<Float>>) -> Result) -> Result { _missing("withPositions") }
  open func vertexIndex(at: UInt32) -> UInt32 { 0 }
  open func vertexIndex(primitive: UInt32, vertex: UInt32) -> UInt32 { 0 }
  open func vertices(in a: ClothVolumeShape, center: SIMD3<Float>, orientation: simd_quatf) -> [UInt32] { [] }
}
open class ClothPoseResource: NSObject, @unchecked Sendable {
  open var vertexCount: Int = 0
  public convenience init(positions: [SIMD3<Float>]) throws { self.init() }
  @discardableResult open func withPositions<Result>(_ a: @escaping (Span<SIMD3<Float>>) -> Result) -> Result { _missing("withPositions") }
  open func position(at: UInt32) -> SIMD3<Float> { .zero }
}
open class LowLevelRenderer: NSObject, @unchecked Sendable {
  open var time: Float = 0
  open var meshInstancesArrayCount: Int = 0
  private var _cameras: LowLevelRenderer.CameraArray?; open var cameras: LowLevelRenderer.CameraArray { get { _cameras ?? _missing() } set { _cameras = newValue } }
  private var _colorMatch: LowLevelRenderer.ColorMatch?; open var colorMatch: LowLevelRenderer.ColorMatch { get { _colorMatch ?? _missing() } set { _colorMatch = newValue } }
  private var _workingColorSpace: CGColorSpace?; open var workingColorSpace: CGColorSpace { get { _workingColorSpace ?? _missing() } set { _workingColorSpace = newValue } }
  private var _output: LowLevelRenderer.Output?; open var output: LowLevelRenderer.Output { get { _output ?? _missing() } set { _output = newValue } }
  private var _renderTargetDescriptor: LowLevelRenderTarget.Descriptor?; open var renderTargetDescriptor: LowLevelRenderTarget.Descriptor { get { _renderTargetDescriptor ?? _missing() } set { _renderTargetDescriptor = newValue } }
  public convenience init(configuration: LowLevelRenderer.Configuration, renderContext: any LowLevelRenderContext) async throws { self.init() }
  public convenience init(resources: LowLevelRenderer.Resources) throws(LowLevelRendererError) { self.init() }
  open func render(using: any MTLCommandBuffer, _ b: @escaping (inout LowLevelRenderer.RenderState) -> ()) {  }
  open func meshInstances(at: Int) -> LowLevelMeshInstanceArray? { nil }
  open func setMeshInstances(_ a: LowLevelMeshInstanceArray?, at: Int) throws(LowLevelRendererError) {  }
  public static func cullMeshInstances(_ a: LowLevelMeshInstanceArray, indices: Span<Int>, outIndices: inout OutputSpan<Int>, configuration: LowLevelRenderer.CullConfiguration) {  }
  public static func cullMeshInstances(_ a: LowLevelMeshInstanceArray, indices: Span<Int>, configuration: LowLevelRenderer.CullConfiguration) -> [Int] { [] }
  public static func sortMeshInstances(_ a: LowLevelMeshInstanceArray, indices: inout MutableSpan<Int>, configuration: LowLevelRenderer.SortConfiguration) {  }
  open func setColorMatch(targetingColorSpace: CGColorSpace) throws(LowLevelRendererError) {  }
}
extension LowLevelRenderer { public struct Configuration: @unchecked Sendable {
  private var _output: LowLevelRenderer.Configuration.Output?; public var output: LowLevelRenderer.Configuration.Output { get { _output ?? _missing() } set { _output = newValue } }
  private var _renderTargetDescriptor: LowLevelRenderTarget.Descriptor?; public var renderTargetDescriptor: LowLevelRenderTarget.Descriptor { get { _renderTargetDescriptor ?? _missing() } set { _renderTargetDescriptor = newValue } }
  public var colorAttachmentPixelFormats: [MTLPixelFormat] = []
  private var _depthAttachmentPixelFormat: MTLPixelFormat?; public var depthAttachmentPixelFormat: MTLPixelFormat { get { _depthAttachmentPixelFormat ?? _missing() } set { _depthAttachmentPixelFormat = newValue } }
  private var _stencilAttachmentPixelFormat: MTLPixelFormat?; public var stencilAttachmentPixelFormat: MTLPixelFormat { get { _stencilAttachmentPixelFormat ?? _missing() } set { _stencilAttachmentPixelFormat = newValue } }
  public var rasterSampleCount: Int = 0
  public var enableTonemap: Bool = false
  public var enableColorMatch: Bool = false
  public var alphaPremultiply: Bool = false
  public var maxCameraCount: Int = 0
  public init(output: LowLevelRenderer.Configuration.Output, rasterSampleCount: Int, enableTonemap: Bool, enableColorMatch: Bool, alphaPremultiply: Bool, maxCameraCount: Int) { self.output = output; self.rasterSampleCount = rasterSampleCount; self.enableTonemap = enableTonemap; self.enableColorMatch = enableColorMatch; self.alphaPremultiply = alphaPremultiply; self.maxCameraCount = maxCameraCount }
  init() {}
} }
extension LowLevelRenderer.Configuration { public struct Output: @unchecked Sendable {
  public var colorPixelFormat: MTLPixelFormat? = nil
  public var depthPixelFormat: MTLPixelFormat? = nil
  public init(colorPixelFormat: MTLPixelFormat?, depthPixelFormat: MTLPixelFormat?) { self.colorPixelFormat = colorPixelFormat; self.depthPixelFormat = depthPixelFormat }
  init() {}
} }
extension LowLevelRenderer { public struct RenderState: @unchecked Sendable {
  init() {}
  public func render(meshInstancesArrayIndex: Int, meshInstanceIndex: Int) {  }
  public func render(meshInstancesArrayIndex: Int, range: Range<Int>) {  }
  public func reset() {  }
} }
extension LowLevelRenderer { public struct Resources: @unchecked Sendable {
  public init(configuration: LowLevelRenderer.Configuration, renderContext: any LowLevelRenderContext) async throws {  }
  init() {}
} }
extension LowLevelRenderer { public struct CullConfiguration: @unchecked Sendable {
  private var _frustum: LowLevelRenderer.CullConfiguration.Frustum?; public var frustum: LowLevelRenderer.CullConfiguration.Frustum { get { _frustum ?? _missing() } set { _frustum = newValue } }
  public init(frustum: LowLevelRenderer.CullConfiguration.Frustum) { self.frustum = frustum }
  init() {}
} }
extension LowLevelRenderer.CullConfiguration { public struct Frustum: @unchecked Sendable {
  public var cullingPlanes: [LowLevelRenderer.CullConfiguration.Plane] = []
  public init(cullingPlanes: [LowLevelRenderer.CullConfiguration.Plane]) { self.cullingPlanes = cullingPlanes }
  public init(from: LowLevelRenderer.Camera) {  }
  init() {}
} }
extension LowLevelRenderer.CullConfiguration { public struct Plane: @unchecked Sendable {
  public init(position: SIMD3<Float>, direction: SIMD3<Float>) {  }
  public init(position0: SIMD3<Float>, position1: SIMD3<Float>, position2: SIMD3<Float>) {  }
  init() {}
} }
extension LowLevelRenderer { public struct SortConfiguration: @unchecked Sendable {
  public var cameraPosition: SIMD3<Float> = .zero
  public init(cameraPosition: SIMD3<Float>) { self.cameraPosition = cameraPosition }
  init() {}
} }
extension LowLevelRenderer { public struct CameraArray: @unchecked Sendable {
  public var count: Int = 0
  public static var maxCount: Int { 0 }
  public init(cameras: [LowLevelRenderer.Camera]) {  }
  init() {}
} }
extension LowLevelRenderer { public struct Camera: @unchecked Sendable {
  public var position: SIMD3<Float> = .zero
  private var _rotation: simd_quatf?; public var rotation: simd_quatf { get { _rotation ?? _missing() } set { _rotation = newValue } }
  private var _projection: LowLevelRenderer.Camera.Projection?; public var projection: LowLevelRenderer.Camera.Projection { get { _projection ?? _missing() } set { _projection = newValue } }
  public var renderTargetArrayIndex: Int = 0
  public var viewportArrayIndex: Int = 0
  public init(position: SIMD3<Float>, rotation: simd_quatf, projection: LowLevelRenderer.Camera.Projection, viewportArrayIndex: Int, renderTargetArrayIndex: Int) { self.position = position; self.rotation = rotation; self.projection = projection; self.viewportArrayIndex = viewportArrayIndex; self.renderTargetArrayIndex = renderTargetArrayIndex }
  init() {}
  public func computeCullingPlanes() -> [LowLevelRenderer.CullConfiguration.Plane] { [] }
  public func computeCullingPlanes(_ a: inout OutputSpan<LowLevelRenderer.CullConfiguration.Plane>) {  }
} }
extension LowLevelRenderer.Camera { public struct Projection: @unchecked Sendable {
  public var matrix: simd_float4x4 = matrix_identity_float4x4
  init() {}
  public static func perspective(fovYRadians: Float, aspectRatio: Float, nearZ: Float, farZ: Float, reverseZ: Bool) -> LowLevelRenderer.Camera.Projection { _missing("perspective") }
  public static func perspective(leftTangent: Float, rightTangent: Float, topTangent: Float, bottomTangent: Float, nearZ: Float, farZ: Float, reverseZ: Bool) -> LowLevelRenderer.Camera.Projection { _missing("perspective") }
  public static func orthographic(height: Float, aspectRatio: Float, nearZ: Float, farZ: Float, reverseZ: Bool) -> LowLevelRenderer.Camera.Projection { _missing("orthographic") }
  public static func orthographic(left: Float, right: Float, bottom: Float, top: Float, nearZ: Float, farZ: Float, reverseZ: Bool) -> LowLevelRenderer.Camera.Projection { _missing("orthographic") }
  public static func custom(matrix: simd_float4x4) -> LowLevelRenderer.Camera.Projection { _missing("custom") }
} }
extension LowLevelRenderer { public struct ColorMatch: @unchecked Sendable {
  public var enableClampValues: Bool = false
  public init(workingColorSpace: CGColorSpace, targetColorSpace: CGColorSpace) throws(LowLevelRendererError) {  }
  init() {}
} }
extension LowLevelRenderer { public struct Output: @unchecked Sendable {
  public var color: LowLevelRenderer.Output.Texture? = nil
  public var depth: LowLevelRenderer.Output.Texture? = nil
  public var renderTargetWidth: Int = 0
  public var renderTargetHeight: Int = 0
  public var renderTargetArrayLength: Int = 0
  public var threadgroupMemoryLength: Int = 0
  private var _clearColor: MTLClearColor?; public var clearColor: MTLClearColor { get { _clearColor ?? _missing() } set { _clearColor = newValue } }
  public var clearDepth: Double = 0
  public init(color: LowLevelRenderer.Output.Texture?, depth: LowLevelRenderer.Output.Texture?) { self.color = color; self.depth = depth }
  init() {}
} }
extension LowLevelRenderer.Output { public struct Texture: @unchecked Sendable {
  public var level: Int = 0
  public var slice: Int = 0
  public var depthPlane: Int = 0
  private var _texture: (any MTLTexture)?; public var texture: any MTLTexture { get { _texture ?? _missing() } set { _texture = newValue } }
  public init(texture: any MTLTexture, level: Int, slice: Int, depthPlane: Int) { self.texture = texture; self.level = level; self.slice = slice; self.depthPlane = depthPlane }
  init() {}
} }
public protocol LowLevelRenderContext {
  var device: any MTLDevice { get }
  var shaderGraph: any LowLevelRenderContextShaderGraph { get }
  var lighting: any LowLevelRenderContextLighting { get }
  func makeBufferResource(descriptor: LowLevelBufferResource.Descriptor) throws -> LowLevelBufferResource
  func makeTextureResource(descriptor: LowLevelTextureResource.Descriptor) throws -> LowLevelTextureResource
  func makeMaterialResource(descriptor: LowLevelMaterialResource.Descriptor) throws -> LowLevelMaterialResource
  func makeMaterialResource(descriptor: LowLevelMaterialResource.Descriptor) async throws -> LowLevelMaterialResource
  func makeMeshResource(descriptor: LowLevelMeshResource.Descriptor) throws -> LowLevelMeshResource
  func makeMeshInstance(meshPart: LowLevelMeshPart, pipeline: LowLevelRenderPipelineState, geometryArguments: LowLevelArgumentTable?, surfaceArguments: LowLevelArgumentTable?, lightingArguments: LowLevelArgumentTable?, transform: simd_float4x4, sortCategory: LowLevelMeshInstance.SortCategory) throws -> LowLevelMeshInstance
  func makeMeshInstanceArray(renderTargets: LowLevelRenderTarget.DescriptorSet, count: Int) throws -> LowLevelMeshInstanceArray
  func makeInstanceTransformResource(instanceCapacity: Int) throws -> LowLevelInstanceTransformResource
  func makeRenderPipelineState(descriptor: LowLevelRenderPipelineState.Descriptor) throws -> LowLevelRenderPipelineState
  func makeRenderPipelineState(descriptor: LowLevelRenderPipelineState.Descriptor) async throws -> LowLevelRenderPipelineState
  func makeArgumentTable(descriptor: LowLevelArgumentTable.Descriptor, buffers: [LowLevelBufferSlice], textures: [LowLevelTextureResource]) throws -> LowLevelArgumentTable
  func makeSurfaceShader(descriptor: LowLevelMaterialResource.SurfaceShader.Descriptor) throws -> LowLevelMaterialResource.SurfaceShader
  func makeSurfaceShader(descriptor: LowLevelMaterialResource.SurfaceShader.Descriptor) async throws -> LowLevelMaterialResource.SurfaceShader
  func makeSimpleSurfaceShader(descriptor: LowLevelMaterialResource.SimpleSurfaceDescriptor) throws -> LowLevelMaterialResource.SurfaceShader
  func makeSimpleSurfaceShader(descriptor: LowLevelMaterialResource.SimpleSurfaceDescriptor) async throws -> LowLevelMaterialResource.SurfaceShader
  func makeGeometryModifier(descriptor: LowLevelMaterialResource.GeometryModifier.Descriptor) throws -> LowLevelMaterialResource.GeometryModifier
  func makeGeometryModifier(descriptor: LowLevelMaterialResource.GeometryModifier.Descriptor) async throws -> LowLevelMaterialResource.GeometryModifier
  func makeDefaultGeometryModifier() -> LowLevelMaterialResource.GeometryModifier
  func waitForCommandBuffer(_ a: any MTLCommandBuffer)
}
extension LowLevelRenderContext {
  public func makeBufferResource(descriptor: LowLevelBufferResource.Descriptor) throws -> LowLevelBufferResource { throw _unavailable() }
  public func makeTextureResource(descriptor: LowLevelTextureResource.Descriptor) throws -> LowLevelTextureResource { throw _unavailable() }
  public func makeMaterialResource(descriptor: LowLevelMaterialResource.Descriptor) throws -> LowLevelMaterialResource { throw _unavailable() }
  public func makeMaterialResource(descriptor: LowLevelMaterialResource.Descriptor) async throws -> LowLevelMaterialResource { throw _unavailable() }
  public func makeMeshResource(descriptor: LowLevelMeshResource.Descriptor) throws -> LowLevelMeshResource { throw _unavailable() }
  public func makeMeshInstance(meshPart: LowLevelMeshPart, pipeline: LowLevelRenderPipelineState, geometryArguments: LowLevelArgumentTable?, surfaceArguments: LowLevelArgumentTable?, lightingArguments: LowLevelArgumentTable?, transform: simd_float4x4, sortCategory: LowLevelMeshInstance.SortCategory) throws -> LowLevelMeshInstance { throw _unavailable() }
  public func makeMeshInstanceArray(renderTargets: LowLevelRenderTarget.DescriptorSet, count: Int) throws -> LowLevelMeshInstanceArray { throw _unavailable() }
  public func makeInstanceTransformResource(instanceCapacity: Int) throws -> LowLevelInstanceTransformResource { throw _unavailable() }
  public func makeRenderPipelineState(descriptor: LowLevelRenderPipelineState.Descriptor) throws -> LowLevelRenderPipelineState { throw _unavailable() }
  public func makeRenderPipelineState(descriptor: LowLevelRenderPipelineState.Descriptor) async throws -> LowLevelRenderPipelineState { throw _unavailable() }
  public func makeArgumentTable(descriptor: LowLevelArgumentTable.Descriptor, buffers: [LowLevelBufferSlice], textures: [LowLevelTextureResource]) throws -> LowLevelArgumentTable { throw _unavailable() }
  public func makeSurfaceShader(descriptor: LowLevelMaterialResource.SurfaceShader.Descriptor) throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  public func makeSurfaceShader(descriptor: LowLevelMaterialResource.SurfaceShader.Descriptor) async throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  public func makeSimpleSurfaceShader(descriptor: LowLevelMaterialResource.SimpleSurfaceDescriptor) throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  public func makeSimpleSurfaceShader(descriptor: LowLevelMaterialResource.SimpleSurfaceDescriptor) async throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  public func makeGeometryModifier(descriptor: LowLevelMaterialResource.GeometryModifier.Descriptor) throws -> LowLevelMaterialResource.GeometryModifier { throw _unavailable() }
  public func makeGeometryModifier(descriptor: LowLevelMaterialResource.GeometryModifier.Descriptor) async throws -> LowLevelMaterialResource.GeometryModifier { throw _unavailable() }
  public func waitForCommandBuffer(_ a: any MTLCommandBuffer) {  }
}
public protocol LowLevelRenderContextLighting {
  func makeImageBasedLightingFunction() -> LowLevelMaterialResource.LightingFunction
  func makeUnlitLightingFunction() -> LowLevelMaterialResource.LightingFunction
}
public protocol LowLevelRenderContextShaderGraph {
}
open class LowLevelRenderContextStandalone: NSObject, @unchecked Sendable {
  private var _device: (any MTLDevice)?; open var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  public convenience init(configuration: LowLevelRenderContextStandalone.Configuration, resources: LowLevelRenderContextStandalone.Resources) throws { self.init() }
  public convenience init(configuration: LowLevelRenderContextStandalone.Configuration) async throws { self.init() }
  open func makeBufferResource(descriptor: LowLevelBufferResource.Descriptor) throws -> LowLevelBufferResource { throw _unavailable() }
  open func makeTextureResource(descriptor: LowLevelTextureResource.Descriptor) throws -> LowLevelTextureResource { throw _unavailable() }
  open func makeMeshResource(descriptor: LowLevelMeshResource.Descriptor) throws -> LowLevelMeshResource { throw _unavailable() }
  open func makeInstanceTransformResource(instanceCapacity: Int) throws -> LowLevelInstanceTransformResource { throw _unavailable() }
  open func makeArgumentTable(descriptor: LowLevelArgumentTable.Descriptor, buffers: [LowLevelBufferSlice], textures: [LowLevelTextureResource]) throws -> LowLevelArgumentTable { throw _unavailable() }
  open func makeMeshInstance(meshPart: LowLevelMeshPart, pipeline: LowLevelRenderPipelineState, geometryArguments: LowLevelArgumentTable?, surfaceArguments: LowLevelArgumentTable?, lightingArguments: LowLevelArgumentTable?, transform: simd_float4x4, sortCategory: LowLevelMeshInstance.SortCategory) throws -> LowLevelMeshInstance { throw _unavailable() }
  open func makeMeshInstanceArray(renderTargets: LowLevelRenderTarget.DescriptorSet, count: Int) throws -> LowLevelMeshInstanceArray { throw _unavailable() }
  open func makeDefaultGeometryModifier() -> LowLevelMaterialResource.GeometryModifier { _missing("makeDefaultGeometryModifier") }
  open func waitForCommandBuffer(_ a: any MTLCommandBuffer) {  }
  open func makeImageBasedLightingFunction() -> LowLevelMaterialResource.LightingFunction { _missing("makeImageBasedLightingFunction") }
  open func makeUnlitLightingFunction() -> LowLevelMaterialResource.LightingFunction { _missing("makeUnlitLightingFunction") }
  open func makeGeometryModifier(descriptor: LowLevelMaterialResource.GeometryModifier.Descriptor) async throws -> LowLevelMaterialResource.GeometryModifier { throw _unavailable() }
  open func makeGeometryModifier(descriptor: LowLevelMaterialResource.GeometryModifier.Descriptor) throws -> LowLevelMaterialResource.GeometryModifier { throw _unavailable() }
  open func makeMaterialResource(descriptor: LowLevelMaterialResource.Descriptor) throws -> LowLevelMaterialResource { throw _unavailable() }
  open func makeMaterialResource(descriptor: LowLevelMaterialResource.Descriptor) async throws -> LowLevelMaterialResource { throw _unavailable() }
  open func makeRenderPipelineState(descriptor: LowLevelRenderPipelineState.Descriptor) throws -> LowLevelRenderPipelineState { throw _unavailable() }
  open func makeRenderPipelineState(descriptor: LowLevelRenderPipelineState.Descriptor) async throws -> LowLevelRenderPipelineState { throw _unavailable() }
  open func makeSimpleSurfaceShader(descriptor: LowLevelMaterialResource.SimpleSurfaceDescriptor) async throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  open func makeSimpleSurfaceShader(descriptor: LowLevelMaterialResource.SimpleSurfaceDescriptor) throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  open func makeSurfaceShader(descriptor: LowLevelMaterialResource.SurfaceShader.Descriptor) throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
  open func makeSurfaceShader(descriptor: LowLevelMaterialResource.SurfaceShader.Descriptor) async throws -> LowLevelMaterialResource.SurfaceShader { throw _unavailable() }
}
extension LowLevelRenderContextStandalone { public struct Configuration: @unchecked Sendable {
  private var _device: (any MTLDevice)?; public var device: any MTLDevice { get { _device ?? _missing() } set { _device = newValue } }
  public init(device: any MTLDevice) { self.device = device }
  init() {}
} }
extension LowLevelRenderContextStandalone { public struct Resources: @unchecked Sendable {
  public init(device: any MTLDevice) async throws {  }
  init() {}
} }
public struct LowLevelRenderContextError: Swift.Error, @unchecked Sendable {
  public var errorDescription: String? = nil
  public var failureReason: String? = nil
  public var recoverySuggestion: String? = nil
  public var helpAnchor: String? = nil
  init() {}
}
public struct LowLevelRendererError: Swift.Error, @unchecked Sendable {
  public var errorDescription: String? = nil
  public var failureReason: String? = nil
  public var recoverySuggestion: String? = nil
  public var helpAnchor: String? = nil
  init() {}
}
open class LowLevelRenderPipelineState: NSObject, @unchecked Sendable {
}
extension LowLevelRenderPipelineState { public struct Descriptor: @unchecked Sendable {
  public var mesh: LowLevelMeshResource.Descriptor? = nil
  private var _material: LowLevelMaterialResource?; public var material: LowLevelMaterialResource { get { _material ?? _missing() } set { _material = newValue } }
  private var _renderTargets: LowLevelRenderTarget.DescriptorSet?; public var renderTargets: LowLevelRenderTarget.DescriptorSet { get { _renderTargets ?? _missing() } set { _renderTargets = newValue } }
  public var blending: LowLevelRenderPipelineState.Descriptor.Blending? = nil
  public init(mesh: LowLevelMeshResource.Descriptor, material: LowLevelMaterialResource, renderTargets: LowLevelRenderTarget.DescriptorSet, blending: LowLevelRenderPipelineState.Descriptor.Blending?) { self.mesh = mesh; self.material = material; self.renderTargets = renderTargets; self.blending = blending }
  init() {}
} }
extension LowLevelRenderPipelineState.Descriptor { public struct Blending: @unchecked Sendable {
  public static var sourceOver: LowLevelRenderPipelineState.Descriptor.Blending { _missing() }
  public static var add: LowLevelRenderPipelineState.Descriptor.Blending { _missing() }
  init() {}
} }
open class LowLevelRenderTarget: NSObject, @unchecked Sendable {
}
extension LowLevelRenderTarget { public struct Descriptor: @unchecked Sendable {
  init() {}
} }
extension LowLevelRenderTarget { public struct DescriptorSet: @unchecked Sendable {
  public init(arrayLiteral: LowLevelRenderTarget.Descriptor...) {  }
  public init(_ a: [LowLevelRenderTarget.Descriptor]) {  }
  init() {}
} }
open class LowLevelArgumentTable: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelArgumentTable.Descriptor?; open var descriptor: LowLevelArgumentTable.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  open func texture(at: Int) -> LowLevelTextureResource? { nil }
  open func setTexture(_ a: LowLevelTextureResource, at: Int) throws(LowLevelRenderContextError) {  }
  open func bufferSlice(at: Int) -> LowLevelBufferSlice? { nil }
  open func setBufferSlice(_ a: LowLevelBufferSlice, at: Int) throws(LowLevelRenderContextError) {  }
}
extension LowLevelArgumentTable { public struct Descriptor: @unchecked Sendable {
  public var buffers: [LowLevelArgumentTable.Descriptor.Buffer] = []
  public var textures: [LowLevelArgumentTable.Descriptor.Texture] = []
  init() {}
} }
extension LowLevelArgumentTable.Descriptor { public struct Buffer: @unchecked Sendable {
  public var size: Int = 0
  public init(size: Int) { self.size = size }
  init() {}
} }
extension LowLevelArgumentTable.Descriptor { public struct Texture: @unchecked Sendable {
  init() {}
} }
public struct LowLevelMaterialParameterMapping: @unchecked Sendable {
  public var buffers: [LowLevelMaterialParameterMapping.Buffer] = []
  public var textures: [LowLevelMaterialParameterMapping.TextureParameter] = []
  init() {}
  public func bufferLocation(named: String) -> Int? { nil }
  public func textureLocation(named: String) -> Int? { nil }
  public func constantLocation(named: String) -> LowLevelMaterialParameterMapping.ConstantLocation? { nil }
}
extension LowLevelMaterialParameterMapping { public enum Buffer: Sendable {
  case buffer(LowLevelMaterialParameterMapping.BufferParameter)
  case constants([LowLevelMaterialParameterMapping.ConstantParameter])
} }
extension LowLevelMaterialParameterMapping { public struct BufferParameter: @unchecked Sendable {
  public var name: String = ""
  public var size: Int = 0
  init() {}
} }
extension LowLevelMaterialParameterMapping { public struct TextureParameter: @unchecked Sendable {
  public var name: String = ""
  public var textureIndex: Int = 0
  init() {}
} }
extension LowLevelMaterialParameterMapping { public struct ConstantParameter: @unchecked Sendable {
  public var name: String = ""
  public var offset: Int = 0
  init() {}
} }
extension LowLevelMaterialParameterMapping { public struct ConstantLocation: @unchecked Sendable {
  public var constantIndex: Int = 0
  public var bufferIndex: Int = 0
  init() {}
} }
open class LowLevelMeshResource: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelMeshResource.Descriptor?; open var descriptor: LowLevelMeshResource.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  open func readVertices<R, E>(at: Int, _ b: (RawSpan) throws(E) -> R) throws(E) -> R { _missing("readVertices") }
  open func updateVertices<R, E>(at: Int, _ b: (inout MutableRawSpan) throws(E) -> R) throws(E) -> R { _missing("updateVertices") }
  open func replaceVertices<R, E>(at: Int, _ b: (inout MutableRawSpan) throws(E) -> R) throws(E) -> R { _missing("replaceVertices") }
  open func readVertices(at: Int, commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("readVertices") }
  open func replaceVertices(at: Int, commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("replaceVertices") }
  open func readIndices<R, E>(_ a: (RawSpan) throws(E) -> R) throws(E) -> R { _missing("readIndices") }
  open func updateIndices<R, E>(_ a: (inout MutableRawSpan) throws(E) -> R) throws(E) -> R { _missing("updateIndices") }
  open func replaceIndices<R, E>(_ a: (inout MutableRawSpan) throws(E) -> R) throws(E) -> R { _missing("replaceIndices") }
  open func readIndices(commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("readIndices") }
  open func replaceIndices(commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("replaceIndices") }
}
extension LowLevelMeshResource { public struct Descriptor: @unchecked Sendable {
  public var vertexAttributes: [LowLevelMeshResource.Attribute] = []
  public var vertexLayouts: [LowLevelMeshResource.Layout] = []
  public var vertexBufferCount: Int = 0
  public var vertexCapacity: Int = 0
  public var indexCapacity: Int = 0
  public static var maxVertexBufferCount: Int { 0 }
  public var instanceCapacity: Int = 0
  init() {}
} }
extension LowLevelMeshResource { public struct Layout: @unchecked Sendable {
  public var bufferIndex: Int = 0
  public var bufferOffset: Int = 0
  public var bufferStride: Int = 0
  public var stepRate: Int = 0
  public init() {  }
} }
extension LowLevelMeshResource { public struct Attribute: @unchecked Sendable {
  public var layoutIndex: Int = 0
  public var offset: Int = 0
  public var semantic: LowLevelMeshResource.VertexSemantic = .position
  public init() {  }
} }
extension LowLevelMeshResource { public enum VertexSemantic: Sendable {
  case position
  case normal
  case tangent
  case bitangent
  case color
  case uv0
  case uv1
  case uv2
  case uv3
  case uv4
  case uv5
  case uv6
  case uv7
  case unspecified
} }
open class LowLevelMeshPart: NSObject, @unchecked Sendable {
  private var _resource: LowLevelMeshResource?; open var resource: LowLevelMeshResource { get { _resource ?? _missing() } set { _resource = newValue } }
  open var indexOffset: Int = 0
  open var indexCount: Int = 0
  private var _bounds: BoundingSphereBox?; open var bounds: BoundingSphereBox { get { _bounds ?? _missing() } set { _bounds = newValue } }
  open func setIndexRange(indexOffset: Int, indexCount: Int) throws(LowLevelRenderContextError) {  }
}
open class LowLevelMeshInstance: NSObject, @unchecked Sendable {
  private var _meshPart: LowLevelMeshPart?; open var meshPart: LowLevelMeshPart { get { _meshPart ?? _missing() } set { _meshPart = newValue } }
  private var _pipeline: LowLevelRenderPipelineState?; open var pipeline: LowLevelRenderPipelineState { get { _pipeline ?? _missing() } set { _pipeline = newValue } }
  open var instanceTransforms: LowLevelInstanceTransformResource? = nil
  open var transform: simd_float4x4 = matrix_identity_float4x4
  open var bounds: BoundingSphereBox? = nil
  open var surfaceArguments: LowLevelArgumentTable? = nil
  open var geometryArguments: LowLevelArgumentTable? = nil
  open var lightingArguments: LowLevelArgumentTable? = nil
  open var sortCategory: LowLevelMeshInstance.SortCategory = .opaque
  open func setInstanceTransforms(_ a: LowLevelInstanceTransformResource?) throws(LowLevelRenderContextError) {  }
}
extension LowLevelMeshInstance { public enum SortCategory: Sendable {
  case opaque
  case transparent
} }
open class LowLevelMeshInstanceArray: NSObject, @unchecked Sendable {
  open var count: Int = 0
  private var _renderTargets: LowLevelRenderTarget.DescriptorSet?; open var renderTargets: LowLevelRenderTarget.DescriptorSet { get { _renderTargets ?? _missing() } set { _renderTargets = newValue } }
}
extension LowLevelMeshInstanceArray { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class LowLevelInstanceTransformResource: NSObject, @unchecked Sendable {
  open var instanceCount: Int = 0
  open var instanceCapacity: Int = 0
  open func read<R, E>(_ a: (Span<float4x4>) throws(E) -> R) throws(E) -> R { _missing("read") }
  open func read(commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("read") }
  open func replace<R, E>(_ a: (inout MutableSpan<float4x4>) throws(E) -> R) throws(E) -> R { _missing("replace") }
  open func replace(commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("replace") }
  open func update<R, E>(_ a: (inout MutableSpan<float4x4>) throws(E) -> R) throws(E) -> R { _missing("update") }
}
open class LowLevelBufferResource: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelBufferResource.Descriptor?; open var descriptor: LowLevelBufferResource.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  open func read(commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("read") }
  open func read<R, E>(_ a: (RawSpan) throws(E) -> R) throws(E) -> R { _missing("read") }
  open func replace(commandBuffer: (any MTLCommandBuffer)?) -> any MTLBuffer { _missing("replace") }
  open func replace<R, E>(_ a: (inout MutableRawSpan) throws(E) -> R) throws(E) -> R { _missing("replace") }
  open func update<R, E>(_ a: (inout MutableRawSpan) throws(E) -> R) throws(E) -> R { _missing("update") }
}
extension LowLevelBufferResource { public struct Descriptor: @unchecked Sendable {
  public var capacity: Int = 0
  public var sizeMultiple: Int = 0
  public init(capacity: Int, sizeMultiple: Int) { self.capacity = capacity; self.sizeMultiple = sizeMultiple }
  init() {}
} }
public struct LowLevelBufferSlice: @unchecked Sendable {
  private var _buffer: LowLevelBufferResource?; public var buffer: LowLevelBufferResource { get { _buffer ?? _missing() } set { _buffer = newValue } }
  public var offset: Int = 0
  public var size: Int = 0
  public init(buffer: LowLevelBufferResource, offset: Int, size: Int) throws(LowLevelRenderContextError) { self.buffer = buffer; self.offset = offset; self.size = size }
  init() {}
  public func setOffset(_ a: Int) throws(LowLevelRenderContextError) {  }
}
open class LowLevelTextureResource: NSObject, @unchecked Sendable {
  private var _descriptor: LowLevelTextureResource.Descriptor?; open var descriptor: LowLevelTextureResource.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  open func read(commandBuffer: (any MTLCommandBuffer)?) -> any MTLTexture { _missing("read") }
  open func replace(commandBuffer: (any MTLCommandBuffer)?) -> any MTLTexture { _missing("replace") }
}
extension LowLevelTextureResource { public struct Descriptor: @unchecked Sendable {
  private var _pixelFormat: MTLPixelFormat?; public var pixelFormat: MTLPixelFormat { get { _pixelFormat ?? _missing() } set { _pixelFormat = newValue } }
  public var width: Int = 0
  public var height: Int = 0
  public var depth: Int = 0
  public var mipmapLevelCount: Int = 0
  public var arrayLength: Int = 0
  private var _textureUsage: MTLTextureUsage?; public var textureUsage: MTLTextureUsage { get { _textureUsage ?? _missing() } set { _textureUsage = newValue } }
  init() {}
} }
open class LowLevelMaterialResource: NSObject, @unchecked Sendable {
  private var _surface: LowLevelMaterialResource.SurfaceShader?; open var surface: LowLevelMaterialResource.SurfaceShader { get { _surface ?? _missing() } set { _surface = newValue } }
  private var _geometry: LowLevelMaterialResource.GeometryModifier?; open var geometry: LowLevelMaterialResource.GeometryModifier { get { _geometry ?? _missing() } set { _geometry = newValue } }
  private var _lighting: LowLevelMaterialResource.LightingFunction?; open var lighting: LowLevelMaterialResource.LightingFunction { get { _lighting ?? _missing() } set { _lighting = newValue } }
}
extension LowLevelMaterialResource { public struct Descriptor: @unchecked Sendable {
  private var _surface: LowLevelMaterialResource.SurfaceShader?; public var surface: LowLevelMaterialResource.SurfaceShader { get { _surface ?? _missing() } set { _surface = newValue } }
  private var _geometry: LowLevelMaterialResource.GeometryModifier?; public var geometry: LowLevelMaterialResource.GeometryModifier { get { _geometry ?? _missing() } set { _geometry = newValue } }
  private var _lighting: LowLevelMaterialResource.LightingFunction?; public var lighting: LowLevelMaterialResource.LightingFunction { get { _lighting ?? _missing() } set { _lighting = newValue } }
  public init(geometry: LowLevelMaterialResource.GeometryModifier, surface: LowLevelMaterialResource.SurfaceShader, lighting: LowLevelMaterialResource.LightingFunction) { self.geometry = geometry; self.surface = surface; self.lighting = lighting }
  init() {}
} }
extension LowLevelMaterialResource { public struct SimpleSurfaceDescriptor: @unchecked Sendable {
  public var useTintColor: Bool = false
  public var useTexture: Bool = false
  public var outputChannel: LowLevelMaterialResource.SimpleSurfaceDescriptor.OutputChannel = .baseColor
  public var outputOpacity: Bool = false
  public init(useTintColor: Bool, useTexture: Bool, outputChannel: LowLevelMaterialResource.SimpleSurfaceDescriptor.OutputChannel, outputOpacity: Bool) { self.useTintColor = useTintColor; self.useTexture = useTexture; self.outputChannel = outputChannel; self.outputOpacity = outputOpacity }
  init() {}
} }
extension LowLevelMaterialResource.SimpleSurfaceDescriptor { public enum OutputChannel: Sendable {
  case baseColor
  case emissiveColor
} }
extension LowLevelMaterialResource { open class SurfaceShader: NSObject, @unchecked Sendable {
  open var parameterMapping: LowLevelMaterialParameterMapping? = nil
  open var argumentTableDescriptor: LowLevelArgumentTable.Descriptor? = nil
} }
extension LowLevelMaterialResource.SurfaceShader { public struct Descriptor: @unchecked Sendable {
  public var name: String = ""
  init() {}
} }
extension LowLevelMaterialResource { open class GeometryModifier: NSObject, @unchecked Sendable {
  open var argumentTableDescriptor: LowLevelArgumentTable.Descriptor? = nil
  open var parameterMapping: LowLevelMaterialParameterMapping? = nil
} }
extension LowLevelMaterialResource.GeometryModifier { public struct Descriptor: @unchecked Sendable {
  public var name: String = ""
  init() {}
} }
extension LowLevelMaterialResource { open class LightingFunction: NSObject, @unchecked Sendable {
  open var parameterMapping: LowLevelMaterialParameterMapping? = nil
  open var argumentTableDescriptor: LowLevelArgumentTable.Descriptor? = nil
} }
extension LowLevelMaterialResource { public protocol Function {
  var parameterMapping: LowLevelMaterialParameterMapping? { get }
  var argumentTableDescriptor: LowLevelArgumentTable.Descriptor? { get }
} }
extension LowLevelMaterialResource.Function {
  public var parameterMapping: LowLevelMaterialParameterMapping? { nil }
  public var argumentTableDescriptor: LowLevelArgumentTable.Descriptor? { nil }
}
extension LowLevelMaterialResource { public struct ShaderGraphOutput: @unchecked Sendable {
  private var _surfaceShader: LowLevelMaterialResource.SurfaceShader?; public var surfaceShader: LowLevelMaterialResource.SurfaceShader { get { _surfaceShader ?? _missing() } set { _surfaceShader = newValue } }
  public var geometryModifier: LowLevelMaterialResource.GeometryModifier? = nil
  public var blending: LowLevelMaterialResource.ShaderGraphOutput.Blending = .opaque
  init() {}
} }
extension LowLevelMaterialResource.ShaderGraphOutput { public enum Blending: Sendable {
  case opaque
  case transparent
} }
open class LowLevelDeviceResource: NSObject, @unchecked Sendable {
  public convenience init(texture: any MTLTexture) { self.init() }
}
public struct BoundingSphereBox: @unchecked Sendable {
  public var center: SIMD3<Float> = .zero
  public var halfExtents: SIMD3<Float>? = nil
  public var fullExtents: SIMD3<Float>? = nil
  public var radius: Float = 0
  public init(center: SIMD3<Float>, radius: Float) { self.center = center; self.radius = radius }
  public init(center: SIMD3<Float>, halfExtents: SIMD3<Float>) { self.center = center; self.halfExtents = halfExtents }
  public init(center: SIMD3<Float>, fullExtents: SIMD3<Float>) { self.center = center; self.fullExtents = fullExtents }
  public init(boxMin: SIMD3<Float>, boxMax: SIMD3<Float>) {  }
  init() {}
}
public func blend(sources: [any BlendTreeNode], name: String, isAdditive: Bool) -> any BlendTreeNode { _missing("blend") }
public func blend(_ a: any BlendTreeNode, _ b: any BlendTreeNode, name: String, isAdditive: Bool) -> any BlendTreeNode { _missing("blend") }
