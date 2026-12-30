// Names of SceneKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UIKit
import CoreGraphics
import AVFoundation
import Metal
import simd
import CoreImage
import CoreFoundation
import SpriteKit

func _missing<T>(_ what: String = #function) -> T { fatalError("SceneKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("SceneKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension SCNScene {
  public convenience init(URL: URL, options: [SCNSceneSource.LoadingOption : Any]? = nil) throws { self.init(); try SceneFile(URL).fill(self) }
  public func addParticleSystem(_ a: SCNParticleSystem, transform: SCNMatrix4) { _idle() }
  public func removeParticleSystem(_ a: SCNParticleSystem) { _idle() }
  public func removeAllParticleSystems() { _idle() }
}
public protocol SCNSceneExportDelegate: NSObjectProtocol {
  func write(_ a: UIImage, withSceneDocumentURL: URL, originalImageURL: URL?) -> URL?
}
extension SCNSceneExportDelegate {
  public func write(_ a: UIImage, withSceneDocumentURL: URL, originalImageURL: URL?) -> URL? { nil }
}
public protocol SCNCameraControlConfiguration {
  var allowsTranslation: Bool { get }
  var autoSwitchToFreeCamera: Bool { get }
  var flyModeVelocity: CGFloat { get }
  var panSensitivity: CGFloat { get }
  var rotationSensitivity: CGFloat { get }
  var truckSensitivity: CGFloat { get }
}
extension SCNCameraControlConfiguration {
  public var allowsTranslation: Bool { false }
  public var autoSwitchToFreeCamera: Bool { false }
  public var flyModeVelocity: CGFloat { 0 }
  public var panSensitivity: CGFloat { 0 }
  public var rotationSensitivity: CGFloat { 0 }
  public var truckSensitivity: CGFloat { 0 }
}
extension SCNCameraController {
  public func beginInteraction(_ a: CGPoint, withViewport: CGSize) { _idle() }
  public func clearRoll() { _idle() }
  public func continueInteraction(_ a: CGPoint, withViewport: CGSize, sensitivity: CGFloat) { _idle() }
  public func dolly(by: Float, onScreenPoint: CGPoint, viewport: CGSize) { _idle() }
  public func dolly(toTarget: Float) { _idle() }
  public func endInteraction(_ a: CGPoint, withViewport: CGSize, velocity: CGPoint) { _idle() }
  public func frameNodes(_ a: [SCNNode]) { _idle() }
  public func roll(by: Float, aroundScreenPoint: CGPoint, viewport: CGSize) { _idle() }
  public func rollAroundTarget(_ a: Float) { _idle() }
  public func rotateBy(x: Float, y: Float) { _idle() }
  public func stopInertia() { _idle() }
  public func translateInCameraSpaceBy(x: Float, y: Float, z: Float) { _idle() }
}
public protocol SCNCameraControllerDelegate: NSObjectProtocol {
  func cameraInertiaDidEnd(for a: SCNCameraController)
  func cameraInertiaWillStart(for a: SCNCameraController)
}
extension SCNCameraControllerDelegate {
  public func cameraInertiaDidEnd(for a: SCNCameraController) {  }
  public func cameraInertiaWillStart(for a: SCNCameraController) {  }
}
extension SCNNode {
  public func addParticleSystem(_ a: SCNParticleSystem) { _idle() }
  public func removeParticleSystem(_ a: SCNParticleSystem) { _idle() }
  public func removeAllParticleSystems() { _idle() }
}
public protocol SCNBoundingVolume {
  var boundingBox: (min: SCNVector3, max: SCNVector3) { get }
  var boundingSphere: (center: SCNVector3, radius: Float) { get }
}
public enum SCNNodeFocusBehavior: Int, Sendable {
  case none
  case occluding
  case focusable
}
extension SCNSceneRenderer {
  public func present(_ a: SCNScene, with: SKTransition, incomingPointOfView: SCNNode?, completionHandler: (() -> Void)?) { completionHandler?() }
  public var currentRenderCommandEncoder: (any MTLRenderCommandEncoder)? { nil }
  public var device: (any MTLDevice)? { nil }
  public var commandQueue: (any MTLCommandQueue)? { nil }
  public var context: UnsafeMutableRawPointer? { nil }
  public var overlaySKScene: SKScene? { nil }
  public var audioListener: SCNNode? { nil }
  public var currentTime: TimeInterval { 0 }
  public var isTemporalAntialiasingEnabled: Bool { false }
  public var usesReverseZ: Bool { false }
}
open class SCNLayer: NSObject, @unchecked Sendable {
  open var scene: SCNScene? = nil
}
extension SCNRenderer {
  public func render(atTime: CFTimeInterval, viewport: CGRect, commandBuffer: any MTLCommandBuffer, passDescriptor: MTLRenderPassDescriptor) { _idle() }
  public func render() { _idle() }
  public func render(atTime: CFTimeInterval) { _idle() }
  public func render(withViewport: CGRect, commandBuffer: any MTLCommandBuffer, passDescriptor: MTLRenderPassDescriptor) { _idle() }
  public func updateProbes(_ a: [SCNNode], atTime: CFTimeInterval) { _idle() }
}
extension SCNLight {
  public func attribute(forKey: String) -> Any? { _idle(); return nil }
  public func setAttribute(_ a: Any?, forKey: String) { _idle() }
}
extension SCNMaterialProperty {
  public static func precomputedLightingEnvironmentContents(with: Data) throws -> Any { throw _unavailable() }
  public static func precomputedLightingEnvironmentContents(with: URL) throws -> Any { throw _unavailable() }
  public static func precomputedLightingEnvironmentData(forContents: Any, device: (any MTLDevice)? = nil) throws -> Data { throw _unavailable() }
}
open class SCNGeometryTessellator: NSObject, @unchecked Sendable {
  open var smoothingMode: SCNTessellationSmoothingMode = .none
  open var edgeTessellationFactor: CGFloat = 0
  open var insideTessellationFactor: CGFloat = 0
  open var isAdaptive: Bool = false
  open var isScreenSpace: Bool = false
  open var maximumEdgeLength: CGFloat = 0
  open var tessellationFactorScale: CGFloat = 0
  private var _tessellationPartitionMode: MTLTessellationPartitionMode?; open var tessellationPartitionMode: MTLTessellationPartitionMode { get { _tessellationPartitionMode ?? _missing() } set { _tessellationPartitionMode = newValue } }
}
public enum SCNTessellationSmoothingMode: Int, Sendable {
  case none
  case phong
  case pnTriangles
}
extension SCNGeometrySource.Semantic {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public protocol SCNActionable {
  func runAction(_ a: SCNAction)
  func runAction(_ a: SCNAction, completionHandler: (() -> Void)?)
  func runAction(_ a: SCNAction, forKey: String?)
  func runAction(_ a: SCNAction, forKey: String?, completionHandler: (() -> Void)?)
  func action(forKey: String) -> SCNAction?
  var hasActions: Bool { get }
  var actionKeys: [String] { get }
  func removeAction(forKey: String)
  func removeAllActions()
}
extension SCNActionable {
  public func runAction(_ a: SCNAction) {  }
  public func runAction(_ a: SCNAction, completionHandler: (() -> Void)?) { completionHandler?() }
  public func runAction(_ a: SCNAction, forKey: String?) {  }
  public func runAction(_ a: SCNAction, forKey: String?, completionHandler: (() -> Void)?) { completionHandler?() }
  public func action(forKey: String) -> SCNAction? { nil }
  public var hasActions: Bool { false }
  public var actionKeys: [String] { [] }
  public func removeAction(forKey: String) {  }
  public func removeAllActions() {  }
}
extension SCNAnimatable {
  public func animation(forKey: String) -> CAAnimation? { nil }
  public func removeAnimation(forKey: String, fadeOutDuration: CGFloat) {  }
  public func pauseAnimation(forKey: String) {  }
  public func resumeAnimation(forKey: String) {  }
  public func isAnimationPaused(forKey: String) -> Bool { false }
  public func removeAllAnimations(withBlendOutDuration: CGFloat) {  }
  public func removeAnimation(forKey: String, blendOutDuration: CGFloat) {  }
  public func setAnimationSpeed(_ a: CGFloat, forKey: String) {  }
}
open class SCNAnimationEvent: NSObject, @unchecked Sendable {
}
open class SCNTimingFunction: NSObject, @unchecked Sendable {
  public convenience init(CAMediaTimingFunction: CAMediaTimingFunction) { self.init() }
  public convenience init(caMediaTimingFunction: CAMediaTimingFunction) { self.init() }
  public convenience init(timingMode: SCNActionTimingMode) { self.init() }
}
open class SCNAvoidOccluderConstraint: NSObject, @unchecked Sendable {
  open var bias: CGFloat = 0
  open var occluderCategoryBitMask: Int = 0
  open var target: SCNNode? = nil
  private var _delegate: (any SCNAvoidOccluderConstraintDelegate)?; open var delegate: any SCNAvoidOccluderConstraintDelegate { get { _delegate ?? _missing() } set { _delegate = newValue } }
  public convenience init(target: SCNNode? = nil) { self.init(); self.target = target }
}
public protocol SCNAvoidOccluderConstraintDelegate: NSObjectProtocol {
  func avoidOccluderConstraint(_ a: SCNAvoidOccluderConstraint, didAvoidOccluder: SCNNode, for c: SCNNode)
  func avoidOccluderConstraint(_ a: SCNAvoidOccluderConstraint, shouldAvoidOccluder: SCNNode, for c: SCNNode) -> Bool
}
extension SCNAvoidOccluderConstraintDelegate {
  public func avoidOccluderConstraint(_ a: SCNAvoidOccluderConstraint, didAvoidOccluder: SCNNode, for c: SCNNode) {  }
  public func avoidOccluderConstraint(_ a: SCNAvoidOccluderConstraint, shouldAvoidOccluder: SCNNode, for c: SCNNode) -> Bool { false }
}
open class SCNAccelerationConstraint: NSObject, @unchecked Sendable {
  open var damping: CGFloat = 0
  open var decelerationDistance: CGFloat = 0
  open var maximumLinearAcceleration: CGFloat = 0
  open var maximumLinearVelocity: CGFloat = 0
}
open class SCNSliderConstraint: NSObject, @unchecked Sendable {
  open var collisionCategoryBitMask: Int = 0
  private var _offset: SCNVector3?; open var offset: SCNVector3 { get { if let it = _offset { return it }; let it: SCNVector3 = SCNVector3(); _offset = it; return it } set { _offset = newValue } }
  open var radius: CGFloat = 0
}
open class SCNIKConstraint: NSObject, @unchecked Sendable {
  private var _chainRootNode: SCNNode?; open var chainRootNode: SCNNode { get { if let it = _chainRootNode { return it }; let it: SCNNode = SCNNode(); _chainRootNode = it; return it } set { _chainRootNode = newValue } }
  private var _targetPosition: SCNVector3?; open var targetPosition: SCNVector3 { get { if let it = _targetPosition { return it }; let it: SCNVector3 = SCNVector3(); _targetPosition = it; return it } set { _targetPosition = newValue } }
  public convenience init(chainRootNode: SCNNode) { self.init(); self.chainRootNode = chainRootNode }
  public static func inverseKinematicsConstraint(chainRootNode: SCNNode) -> Self { _missing("inverseKinematicsConstraint") }
  open func maxAllowedRotationAngle(forJoint: SCNNode) -> CGFloat { _idle(); return 0 }
  open func setMaxAllowedRotationAngle(_ a: CGFloat, forJoint: SCNNode) { _idle() }
}
open class SCNParticleSystem: NSObject, @unchecked Sendable {
  open var emissionDuration: CGFloat = 0
  open var emissionDurationVariation: CGFloat = 0
  open var idleDuration: CGFloat = 0
  open var idleDurationVariation: CGFloat = 0
  open var loops: Bool = false
  open var warmupDuration: CGFloat = 0
  open var birthRate: CGFloat = 0
  open var birthRateVariation: CGFloat = 0
  open var emitterShape: SCNGeometry? = nil
  open var birthLocation: SCNParticleBirthLocation = .surface
  open var birthDirection: SCNParticleBirthDirection = .constant
  private var _emittingDirection: SCNVector3?; open var emittingDirection: SCNVector3 { get { if let it = _emittingDirection { return it }; let it: SCNVector3 = SCNVector3(); _emittingDirection = it; return it } set { _emittingDirection = newValue } }
  open var spreadingAngle: CGFloat = 0
  open var particleAngle: CGFloat = 0
  open var particleAngleVariation: CGFloat = 0
  open var particleVelocity: CGFloat = 0
  open var particleVelocityVariation: CGFloat = 0
  open var particleAngularVelocity: CGFloat = 0
  open var particleAngularVelocityVariation: CGFloat = 0
  open var particleLifeSpan: CGFloat = 0
  open var particleLifeSpanVariation: CGFloat = 0
  open var particleSize: CGFloat = 0
  open var particleSizeVariation: CGFloat = 0
  open var particleColor: UIColor = .clear
  private var _particleColorVariation: SCNVector4?; open var particleColorVariation: SCNVector4 { get { if let it = _particleColorVariation { return it }; let it: SCNVector4 = SCNVector4(); _particleColorVariation = it; return it } set { _particleColorVariation = newValue } }
  open var particleImage: Any? = nil
  open var fresnelExponent: CGFloat = 0
  open var stretchFactor: CGFloat = 0
  open var imageSequenceRowCount: Int = 0
  open var imageSequenceColumnCount: Int = 0
  open var imageSequenceInitialFrame: CGFloat = 0
  open var imageSequenceInitialFrameVariation: CGFloat = 0
  open var imageSequenceFrameRate: CGFloat = 0
  open var imageSequenceFrameRateVariation: CGFloat = 0
  open var imageSequenceAnimationMode: SCNParticleImageSequenceAnimationMode = .`repeat`
  open var isAffectedByGravity: Bool = false
  open var isAffectedByPhysicsFields: Bool = false
  open var colliderNodes: [SCNNode]? = nil
  open var particleDiesOnCollision: Bool = false
  private var _acceleration: SCNVector3?; open var acceleration: SCNVector3 { get { if let it = _acceleration { return it }; let it: SCNVector3 = SCNVector3(); _acceleration = it; return it } set { _acceleration = newValue } }
  open var dampingFactor: CGFloat = 0
  open var particleMass: CGFloat = 0
  open var particleMassVariation: CGFloat = 0
  open var particleCharge: CGFloat = 0
  open var particleChargeVariation: CGFloat = 0
  open var particleBounce: CGFloat = 0
  open var particleBounceVariation: CGFloat = 0
  open var particleFriction: CGFloat = 0
  open var particleFrictionVariation: CGFloat = 0
  open var systemSpawnedOnCollision: SCNParticleSystem? = nil
  open var systemSpawnedOnDying: SCNParticleSystem? = nil
  open var systemSpawnedOnLiving: SCNParticleSystem? = nil
  open var blendMode: SCNParticleBlendMode = .additive
  open var orientationMode: SCNParticleOrientationMode = .billboardScreenAligned
  open var sortingMode: SCNParticleSortingMode = .none
  open var isLightingEnabled: Bool = false
  open var isBlackPassEnabled: Bool = false
  open var isLocal: Bool = false
  open var speedFactor: CGFloat = 0
  open var propertyControllers: [SCNParticleSystem.ParticleProperty : SCNParticlePropertyController]? = nil
  private var _orientationDirection: SCNVector3?; open var orientationDirection: SCNVector3 { get { if let it = _orientationDirection { return it }; let it: SCNVector3 = SCNVector3(); _orientationDirection = it; return it } set { _orientationDirection = newValue } }
  open var particleIntensity: CGFloat = 0
  open var particleIntensityVariation: CGFloat = 0
  open var writesToDepthBuffer: Bool = false
  public convenience init?(named: String, inDirectory: String? = nil) { self.init() }
  open func reset() { _idle() }
  open func removeModifiers(at: SCNParticleModifierStage) { _idle() }
  open func removeAllModifiers() { _idle() }
}
public enum SCNParticleBirthLocation: Int, Sendable {
  case surface
  case volume
  case vertex
}
public enum SCNParticleBirthDirection: Int, Sendable {
  case constant
  case surfaceNormal
  case random
}
public enum SCNParticleImageSequenceAnimationMode: Int, Sendable {
  case `repeat`
  case clamp
  case autoReverse
}
public enum SCNParticleBlendMode: Int, Sendable {
  case additive
  case subtract
  case multiply
  case screen
  case alpha
  case replace
}
public enum SCNParticleOrientationMode: Int, Sendable {
  case billboardScreenAligned
  case billboardViewAligned
  case free
  case billboardYAligned
}
public enum SCNParticleSortingMode: Int, Sendable {
  case none
  case projectedDepth
  case distance
  case oldestFirst
  case youngestFirst
}
public enum SCNParticleEvent: Int, Sendable {
  case birth
  case death
  case collision
}
extension SCNParticleSystem { public struct ParticleProperty: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let angle = ParticleProperty(rawValue: "angle")
  public static let angularVelocity = ParticleProperty(rawValue: "angularVelocity")
  public static let bounce = ParticleProperty(rawValue: "bounce")
  public static let charge = ParticleProperty(rawValue: "charge")
  public static let color = ParticleProperty(rawValue: "color")
  public static let contactNormal = ParticleProperty(rawValue: "contactNormal")
  public static let contactPoint = ParticleProperty(rawValue: "contactPoint")
  public static let frame = ParticleProperty(rawValue: "frame")
  public static let frameRate = ParticleProperty(rawValue: "frameRate")
  public static let friction = ParticleProperty(rawValue: "friction")
  public static let life = ParticleProperty(rawValue: "life")
  public static let opacity = ParticleProperty(rawValue: "opacity")
  public static let position = ParticleProperty(rawValue: "position")
  public static let rotationAxis = ParticleProperty(rawValue: "rotationAxis")
  public static let size = ParticleProperty(rawValue: "size")
  public static let velocity = ParticleProperty(rawValue: "velocity")
} }
public enum SCNParticleModifierStage: Int, Sendable {
  case preDynamics
  case postDynamics
  case preCollision
  case postCollision
}
open class SCNParticlePropertyController: NSObject, @unchecked Sendable {
  private var _animation: CAAnimation?; open var animation: CAAnimation { get { _animation ?? _missing() } set { _animation = newValue } }
  open var inputMode: SCNParticleInputMode = .overLife
  open var inputBias: CGFloat = 0
  open var inputScale: CGFloat = 0
  open var inputOrigin: SCNNode? = nil
  open var inputProperty: SCNParticleSystem.ParticleProperty? = nil
  public convenience init(animation: CAAnimation) { self.init(); self.animation = animation }
}
public enum SCNParticleInputMode: Int, Sendable {
  case overLife
  case overDistance
  case overOtherProperty
}
public protocol SCNShadable {
  var program: SCNProgram? { get }
  var shaderModifiers: [SCNShaderModifierEntryPoint : String]? { get }
  var minimumLanguageVersion: NSNumber? { get }
}
extension SCNShadable {
  public var program: SCNProgram? { nil }
  public var shaderModifiers: [SCNShaderModifierEntryPoint : String]? { nil }
  public var minimumLanguageVersion: NSNumber? { nil }
}
open class SCNProgram: NSObject, @unchecked Sendable {
  open var vertexShader: String? = nil
  open var fragmentShader: String? = nil
  open var geometryShader: String? = nil
  open var tessellationControlShader: String? = nil
  open var tessellationEvaluationShader: String? = nil
  open weak var delegate: (any SCNProgramDelegate)? = nil
  open var isOpaque: Bool = false
  open var vertexFunctionName: String? = nil
  open var fragmentFunctionName: String? = nil
  open var library: (any MTLLibrary)? = nil
  open func setSemantic(_ a: String?, forSymbol: String, options: [String : Any]? = nil) { _idle() }
  open func semantic(forSymbol: String) -> String? { _idle(); return nil }
}
public protocol SCNProgramDelegate: NSObjectProtocol {
  func program(_ a: SCNProgram, handleError: any Error)
  func programIsOpaque(_ a: SCNProgram) -> Bool
  func program(_ a: SCNProgram, bindValueForSymbol: String, atLocation: UInt32, programID: UInt32, renderer: SCNRenderer) -> Bool
  func program(_ a: SCNProgram, unbindValueForSymbol: String, atLocation: UInt32, programID: UInt32, renderer: SCNRenderer)
}
extension SCNProgramDelegate {
  public func program(_ a: SCNProgram, handleError: any Error) {  }
  public func programIsOpaque(_ a: SCNProgram) -> Bool { false }
  public func program(_ a: SCNProgram, bindValueForSymbol: String, atLocation: UInt32, programID: UInt32, renderer: SCNRenderer) -> Bool { false }
  public func program(_ a: SCNProgram, unbindValueForSymbol: String, atLocation: UInt32, programID: UInt32, renderer: SCNRenderer) {  }
}
public enum SCNBufferFrequency: Int, Sendable {
  case perFrame
  case perNode
  case perShadable
}
public protocol SCNBufferStream {
  func writeBytes(_ a: UnsafeRawPointer, count: Int)
}
extension SCNBufferStream {
  public func writeBytes(_ a: UnsafeRawPointer, count: Int) {  }
}
open class SCNTechnique: NSObject, @unchecked Sendable {
  open var dictionaryRepresentation: [String : Any] = [:]
  open var library: (any MTLLibrary)? = nil
  public convenience init?(dictionary: [String : Any]) { self.init() }
  public convenience init?(bySequencingTechniques: [SCNTechnique]) { self.init() }
  open func setObject(_ a: Any?, forKeyedSubscript: any NSCopying) { _idle() }
}
public protocol SCNTechniqueSupport {
  var technique: SCNTechnique? { get }
}
extension SCNTechniqueSupport {
  public var technique: SCNTechnique? { nil }
}
public protocol SCNNodeRendererDelegate: NSObjectProtocol {
  func renderNode(_ a: SCNNode, renderer: SCNRenderer, arguments: [String : Any])
}
extension SCNNodeRendererDelegate {
  public func renderNode(_ a: SCNNode, renderer: SCNRenderer, arguments: [String : Any]) {  }
}
public enum SCNLightAreaType: Int, Sendable {
  case polygon
  case rectangle
}
public enum SCNLightProbeType: Int, Sendable {
  case irradiance
  case radiance
}
public enum SCNLightProbeUpdateType: Int, Sendable {
  case never
  case realtime
}
public let SCNSceneExportDestinationURL: String = "SCNSceneExportDestinationURL"
public let SCNLightAttenuationStartKey: String = "SCNLightAttenuationStartKey"
public let SCNLightAttenuationEndKey: String = "SCNLightAttenuationEndKey"
public let SCNLightAttenuationFalloffExponentKey: String = "SCNLightAttenuationFalloffExponentKey"
public let SCNLightSpotInnerAngleKey: String = "SCNLightSpotInnerAngleKey"
public let SCNLightSpotOuterAngleKey: String = "SCNLightSpotOuterAngleKey"
public let SCNLightShadowFarClippingKey: String = "SCNLightShadowFarClippingKey"
public let SCNLightShadowNearClippingKey: String = "SCNLightShadowNearClippingKey"
public let SCNProgramMappingChannelKey: String = "SCNProgramMappingChannelKey"
public let SCNModelTransform: String = "SCNModelTransform"
public let SCNModelViewProjectionTransform: String = "SCNModelViewProjectionTransform"
public let SCNModelViewTransform: String = "SCNModelViewTransform"
public let SCNNormalTransform: String = "SCNNormalTransform"
public let SCNProjectionTransform: String = "SCNProjectionTransform"
public let SCNViewTransform: String = "SCNViewTransform"
public let SCNErrorDomain: String = "SCNErrorDomain"
public let SCNProgramCompilationError: Int = 0
public let SCNSceneSourceAssetContributorsKey: String = "SCNSceneSourceAssetContributorsKey"
public let SCNSceneSourceAssetCreatedDateKey: String = "SCNSceneSourceAssetCreatedDateKey"
public let SCNSceneSourceAssetModifiedDateKey: String = "SCNSceneSourceAssetModifiedDateKey"
public let SCNSceneSourceAssetUpAxisKey: String = "SCNSceneSourceAssetUpAxisKey"
public let SCNSceneSourceAssetUnitKey: String = "SCNSceneSourceAssetUnitKey"
public let SCNSceneSourceAssetAuthoringToolKey: String = "SCNSceneSourceAssetAuthoringToolKey"
public let SCNSceneSourceAssetAuthorKey: String = "SCNSceneSourceAssetAuthorKey"
public let SCNSceneSourceAssetUnitNameKey: String = "SCNSceneSourceAssetUnitNameKey"
public let SCNSceneSourceAssetUnitMeterKey: String = "SCNSceneSourceAssetUnitMeterKey"
public let SCNDetailedErrorsKey: String = "SCNDetailedErrorsKey"
public let SCNConsistencyElementIDErrorKey: String = "SCNConsistencyElementIDErrorKey"
public let SCNConsistencyElementTypeErrorKey: String = "SCNConsistencyElementTypeErrorKey"
public let SCNConsistencyLineNumberErrorKey: String = "SCNConsistencyLineNumberErrorKey"
public let SCNConsistencyInvalidURIError: Int = 0
public let SCNConsistencyInvalidCountError: Int = 0
public let SCNConsistencyInvalidArgumentError: Int = 0
public let SCNConsistencyMissingElementError: Int = 0
public let SCNConsistencyMissingAttributeError: Int = 0
public let SCNConsistencyXMLSchemaValidationError: Int = 0
// let SCNVector3Zero: SCNVector3
// let SCNVector4Zero: SCNVector4
// let SCNMatrix4Identity: SCNMatrix4
public let SCN_ENABLE_METAL: Int32 = 0
public let SCN_ENABLE_OPENGL: Int32 = 0
