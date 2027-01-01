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
  public convenience init(URL: URL, options: [SCNSceneSource.LoadingOption : Any]? = nil) throws { try self.init(url: URL, options: options) }
}
public protocol SCNSceneExportDelegate: NSObjectProtocol {
  func write(_ a: UIImage, withSceneDocumentURL: URL, originalImageURL: URL?) -> URL?
}
extension SCNSceneExportDelegate {
  public func write(_ a: UIImage, withSceneDocumentURL: URL, originalImageURL: URL?) -> URL? { nil }
}
public protocol SCNCameraControlConfiguration: NSObjectProtocol {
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
}
public protocol SCNBoundingVolume: NSObjectProtocol {
  var boundingBox: (min: SCNVector3, max: SCNVector3) { get }
  var boundingSphere: (center: SCNVector3, radius: Float) { get }
}
public enum SCNNodeFocusBehavior: Int, Sendable {
  case none = 0
  case occluding = 1
  case focusable = 2
}
extension SCNSceneRenderer {
  public func present(_ a: SCNScene, with: SKTransition, incomingPointOfView eye: SCNNode?, completionHandler: (() -> Void)?) { scene = a; pointOfView = eye; completionHandler?() }
  public var currentRenderCommandEncoder: (any MTLRenderCommandEncoder)? { nil }
  public var device: (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
  public var currentRenderPassDescriptor: MTLRenderPassDescriptor { MTLRenderPassDescriptor() }
  public var colorPixelFormat: MTLPixelFormat { self is UIView ? .bgra8Unorm_srgb : .invalid }
  public var depthPixelFormat: MTLPixelFormat { self is UIView ? .depth32Float : .invalid }
  public var stencilPixelFormat: MTLPixelFormat { .invalid }
  public var workingColorSpace: CGColorSpace { CGColorSpace(name: CGColorSpace.linearSRGB)! }
  public var commandQueue: (any MTLCommandQueue)? { nil }
  public var context: UnsafeMutableRawPointer? { nil }
  public var audioListener: SCNNode? { nil }
  public var currentTime: TimeInterval { 0 }
  public var isTemporalAntialiasingEnabled: Bool { false }
  public var usesReverseZ: Bool { true }
}
open class SCNLayer: NSObject, @unchecked Sendable {
  open var scene: SCNScene? = nil
}
extension SCNRenderer {
  public func render() { _idle() }
  public func render(atTime: CFTimeInterval) { _idle() }
  public func render(withViewport: CGRect, commandBuffer: any MTLCommandBuffer, passDescriptor: MTLRenderPassDescriptor) { render(atTime: _core.time, viewport: withViewport, commandBuffer: commandBuffer, passDescriptor: passDescriptor) }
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
  case none = 0
  case phong = 2
  case pnTriangles = 1
}
extension SCNGeometrySource.Semantic {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public protocol SCNActionable: NSObjectProtocol {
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
public protocol SCNShadable: NSObjectProtocol {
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
  case perFrame = 0
  case perNode = 1
  case perShadable = 2
}
public protocol SCNBufferStream: NSObjectProtocol {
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
public protocol SCNTechniqueSupport: NSObjectProtocol {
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
  case polygon = 4
  case rectangle = 1
}
public enum SCNLightProbeType: Int, Sendable {
  case irradiance = 0
  case radiance = 1
}
public enum SCNLightProbeUpdateType: Int, Sendable {
  case never = 0
  case realtime = 1
}
public let SCNSceneExportDestinationURL: String = "SCNSceneExportDestinationURL"
public let SCNLightAttenuationStartKey: String = "SCNLightAttenuationStartKey"
public let SCNLightAttenuationEndKey: String = "SCNLightAttenuationEndKey"
public let SCNLightAttenuationFalloffExponentKey: String = "SCNLightAttenuationFalloffExponentKey"
public let SCNLightSpotInnerAngleKey: String = "SCNLightSpotInnerAngleKey"
public let SCNLightSpotOuterAngleKey: String = "SCNLightSpotOuterAngleKey"
public let SCNLightShadowFarClippingKey: String = "SCNLightShadowFarClippingKey"
public let SCNLightShadowNearClippingKey: String = "SCNLightShadowNearClippingKey"
public let SCNProgramMappingChannelKey: String = "mappingChannel"
public let SCNModelTransform: String = "kModelTransform"
public let SCNModelViewProjectionTransform: String = "kModelViewProjectionTransform"
public let SCNModelViewTransform: String = "kModelViewTransform"
public let SCNNormalTransform: String = "kNormalTransform"
public let SCNProjectionTransform: String = "kProjectionTransform"
public let SCNViewTransform: String = "kViewTransform"
public let SCNErrorDomain: String = "SCNErrorDomain"
public let SCNProgramCompilationError: Int = 1
public let SCNSceneSourceAssetContributorsKey: String = "contributors"
public let SCNSceneSourceAssetCreatedDateKey: String = "created"
public let SCNSceneSourceAssetModifiedDateKey: String = "modified"
public let SCNSceneSourceAssetUpAxisKey: String = "up_axis"
public let SCNSceneSourceAssetUnitKey: String = "unit"
public let SCNSceneSourceAssetAuthoringToolKey: String = "authoring_tool"
public let SCNSceneSourceAssetAuthorKey: String = "author"
public let SCNSceneSourceAssetUnitNameKey: String = "unitName"
public let SCNSceneSourceAssetUnitMeterKey: String = "unitMeter"
public let SCNDetailedErrorsKey: String = "SCNDetailedErrorsKey"
public let SCNConsistencyElementIDErrorKey: String = "SCNConsistencyElementIDErrorKey"
public let SCNConsistencyElementTypeErrorKey: String = "SCNConsistencyElementTypeErrorKey"
public let SCNConsistencyLineNumberErrorKey: String = "SCNConsistencyLineNumberErrorKey"
public let SCNConsistencyInvalidURIError: Int = 1000
public let SCNConsistencyInvalidCountError: Int = 1001
public let SCNConsistencyInvalidArgumentError: Int = 1002
public let SCNConsistencyMissingElementError: Int = 1003
public let SCNConsistencyMissingAttributeError: Int = 1004
public let SCNConsistencyXMLSchemaValidationError: Int = 1005
// let SCNVector3Zero: SCNVector3
// let SCNVector4Zero: SCNVector4
// let SCNMatrix4Identity: SCNMatrix4
public let SCN_ENABLE_METAL: Int32 = 1
public let SCN_ENABLE_OPENGL: Int32 = 1
/// Apple's usual values
final class CameraControls: NSObject, SCNCameraControlConfiguration {
  let allowsTranslation = true, autoSwitchToFreeCamera = true, flyModeVelocity: CGFloat = 1, panSensitivity: CGFloat = 1, rotationSensitivity: CGFloat = 1, truckSensitivity: CGFloat = 1
}
