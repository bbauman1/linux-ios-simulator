// The names of Apple's MetalFX, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Metal
@_exported import simd

func _missing<T>(_ what: String = #function) -> T { fatalError("MetalFX: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol MTLFXTemporalScaler {
  func encode(commandBuffer: any MTLCommandBuffer)
}
extension MTLFXTemporalScaler {
  public func encode(commandBuffer: any MTLCommandBuffer) {  }
}
open class MTLFXTemporalScalerDescriptor: NSObject, @unchecked Sendable {
  open var inputWidth: Int = 0
  open var inputHeight: Int = 0
  open var isInputContentPropertiesEnabled: Bool = false
  open var inputContentMinScale: Float = 0
  open var inputContentMaxScale: Float = 0
  private var _colorTextureFormat: MTLPixelFormat?; open var colorTextureFormat: MTLPixelFormat { get { _colorTextureFormat ?? _missing() } set { _colorTextureFormat = newValue } }
  private var _motionTextureFormat: MTLPixelFormat?; open var motionTextureFormat: MTLPixelFormat { get { _motionTextureFormat ?? _missing() } set { _motionTextureFormat = newValue } }
  private var _depthTextureFormat: MTLPixelFormat?; open var depthTextureFormat: MTLPixelFormat { get { _depthTextureFormat ?? _missing() } set { _depthTextureFormat = newValue } }
  open var isAutoExposureEnabled: Bool = false
  open var requiresSynchronousInitialization: Bool = false
  open var isReactiveMaskTextureEnabled: Bool = false
  private var _reactiveMaskTextureFormat: MTLPixelFormat?; open var reactiveMaskTextureFormat: MTLPixelFormat { get { _reactiveMaskTextureFormat ?? _missing() } set { _reactiveMaskTextureFormat = newValue } }
  open var outputWidth: Int = 0
  open var outputHeight: Int = 0
  private var _outputTextureFormat: MTLPixelFormat?; open var outputTextureFormat: MTLPixelFormat { get { _outputTextureFormat ?? _missing() } set { _outputTextureFormat = newValue } }
  open var isJitteredMotionVectorsEnabled: Bool = false
  open var isOutputResolutionMotionVectorsEnabled: Bool = false
  public static func supportsDevice(_ a: any MTLDevice) -> Bool { false }
  public static func supportedInputContentMinScale(device: any MTLDevice) -> Float { 0 }
  public static func supportedInputContentMaxScale(device: any MTLDevice) -> Float { 0 }
  open func makeTemporalScaler(device: any MTLDevice) -> (any MTLFXTemporalScaler)? { nil }
  public static func supportsMetal4FX(_ a: any MTLDevice) -> Bool { false }
}
public protocol MTLFXSpatialScaler {
  func encode(commandBuffer: any MTLCommandBuffer)
}
extension MTLFXSpatialScaler {
  public func encode(commandBuffer: any MTLCommandBuffer) {  }
}
open class MTLFXSpatialScalerDescriptor: NSObject, @unchecked Sendable {
  open var inputWidth: Int = 0
  open var inputHeight: Int = 0
  private var _colorTextureFormat: MTLPixelFormat?; open var colorTextureFormat: MTLPixelFormat { get { _colorTextureFormat ?? _missing() } set { _colorTextureFormat = newValue } }
  open var colorProcessingMode: MTLFXSpatialScalerColorProcessingMode = .linear
  open var outputWidth: Int = 0
  open var outputHeight: Int = 0
  private var _outputTextureFormat: MTLPixelFormat?; open var outputTextureFormat: MTLPixelFormat { get { _outputTextureFormat ?? _missing() } set { _outputTextureFormat = newValue } }
  public static func supportsDevice(_ a: any MTLDevice) -> Bool { false }
  open func makeSpatialScaler(device: any MTLDevice) -> (any MTLFXSpatialScaler)? { nil }
  public static func supportsMetal4FX(_ a: any MTLDevice) -> Bool { false }
}
public enum MTLFXSpatialScalerColorProcessingMode: Int, Sendable {
  case linear
  case perceptual
  case hdr
}
open class MTLFXFrameInterpolatorDescriptor: NSObject, @unchecked Sendable {
  private var _colorTextureFormat: MTLPixelFormat?; open var colorTextureFormat: MTLPixelFormat { get { _colorTextureFormat ?? _missing() } set { _colorTextureFormat = newValue } }
  private var _depthTextureFormat: MTLPixelFormat?; open var depthTextureFormat: MTLPixelFormat { get { _depthTextureFormat ?? _missing() } set { _depthTextureFormat = newValue } }
  open var inputHeight: Int = 0
  open var inputWidth: Int = 0
  open var isDistortionTextureEnabled: Bool = false
  private var _motionTextureFormat: MTLPixelFormat?; open var motionTextureFormat: MTLPixelFormat { get { _motionTextureFormat ?? _missing() } set { _motionTextureFormat = newValue } }
  open var outputHeight: Int = 0
  private var _outputTextureFormat: MTLPixelFormat?; open var outputTextureFormat: MTLPixelFormat { get { _outputTextureFormat ?? _missing() } set { _outputTextureFormat = newValue } }
  open var outputWidth: Int = 0
  open var requiresPrevColorTexture: Bool = false
  open var scaler: (any MTLFXFrameInterpolatableScaler)? = nil
  private var _uiTextureFormat: MTLPixelFormat?; open var uiTextureFormat: MTLPixelFormat { get { _uiTextureFormat ?? _missing() } set { _uiTextureFormat = newValue } }
  open func makeFrameInterpolator(device: any MTLDevice) -> (any MTLFXFrameInterpolator)? { nil }
  public static func supportsDevice(_ a: any MTLDevice) -> Bool { false }
  public static func supportsMetal4FX(_ a: any MTLDevice) -> Bool { false }
}
open class MTLFXTemporalDenoisedScalerDescriptor: NSObject, @unchecked Sendable {
  private var _colorTextureFormat: MTLPixelFormat?; open var colorTextureFormat: MTLPixelFormat { get { _colorTextureFormat ?? _missing() } set { _colorTextureFormat = newValue } }
  private var _denoiseStrengthMaskTextureFormat: MTLPixelFormat?; open var denoiseStrengthMaskTextureFormat: MTLPixelFormat { get { _denoiseStrengthMaskTextureFormat ?? _missing() } set { _denoiseStrengthMaskTextureFormat = newValue } }
  private var _depthTextureFormat: MTLPixelFormat?; open var depthTextureFormat: MTLPixelFormat { get { _depthTextureFormat ?? _missing() } set { _depthTextureFormat = newValue } }
  private var _diffuseAlbedoTextureFormat: MTLPixelFormat?; open var diffuseAlbedoTextureFormat: MTLPixelFormat { get { _diffuseAlbedoTextureFormat ?? _missing() } set { _diffuseAlbedoTextureFormat = newValue } }
  open var inputHeight: Int = 0
  open var inputWidth: Int = 0
  open var isAutoExposureEnabled: Bool = false
  open var isDenoiseStrengthMaskTextureEnabled: Bool = false
  open var isReactiveMaskTextureEnabled: Bool = false
  open var isSpecularHitDistanceTextureEnabled: Bool = false
  open var isTransparencyOverlayTextureEnabled: Bool = false
  private var _motionTextureFormat: MTLPixelFormat?; open var motionTextureFormat: MTLPixelFormat { get { _motionTextureFormat ?? _missing() } set { _motionTextureFormat = newValue } }
  private var _normalTextureFormat: MTLPixelFormat?; open var normalTextureFormat: MTLPixelFormat { get { _normalTextureFormat ?? _missing() } set { _normalTextureFormat = newValue } }
  open var outputHeight: Int = 0
  private var _outputTextureFormat: MTLPixelFormat?; open var outputTextureFormat: MTLPixelFormat { get { _outputTextureFormat ?? _missing() } set { _outputTextureFormat = newValue } }
  open var outputWidth: Int = 0
  private var _reactiveMaskTextureFormat: MTLPixelFormat?; open var reactiveMaskTextureFormat: MTLPixelFormat { get { _reactiveMaskTextureFormat ?? _missing() } set { _reactiveMaskTextureFormat = newValue } }
  open var requiresSynchronousInitialization: Bool = false
  private var _roughnessTextureFormat: MTLPixelFormat?; open var roughnessTextureFormat: MTLPixelFormat { get { _roughnessTextureFormat ?? _missing() } set { _roughnessTextureFormat = newValue } }
  private var _specularAlbedoTextureFormat: MTLPixelFormat?; open var specularAlbedoTextureFormat: MTLPixelFormat { get { _specularAlbedoTextureFormat ?? _missing() } set { _specularAlbedoTextureFormat = newValue } }
  private var _specularHitDistanceTextureFormat: MTLPixelFormat?; open var specularHitDistanceTextureFormat: MTLPixelFormat { get { _specularHitDistanceTextureFormat ?? _missing() } set { _specularHitDistanceTextureFormat = newValue } }
  private var _transparencyOverlayTextureFormat: MTLPixelFormat?; open var transparencyOverlayTextureFormat: MTLPixelFormat { get { _transparencyOverlayTextureFormat ?? _missing() } set { _transparencyOverlayTextureFormat = newValue } }
  open func makeTemporalDenoisedScaler(device: any MTLDevice) -> (any MTLFXTemporalDenoisedScaler)? { nil }
  public static func supportedInputContentMaxScale(device: any MTLDevice) -> Float { 0 }
  public static func supportedInputContentMinScale(device: any MTLDevice) -> Float { 0 }
  public static func supportsDevice(_ a: any MTLDevice) -> Bool { false }
  public static func supportsMetal4FX(_ a: any MTLDevice) -> Bool { false }
}
public protocol MTL4FXFrameInterpolator {
}
extension MTL4FXFrameInterpolator {
}
public protocol MTL4FXSpatialScaler {
}
extension MTL4FXSpatialScaler {
}
public protocol MTL4FXTemporalDenoisedScaler {
}
extension MTL4FXTemporalDenoisedScaler {
}
public protocol MTL4FXTemporalScaler {
}
extension MTL4FXTemporalScaler {
}
public protocol MTLFXFrameInterpolatableScaler {
}
public protocol MTLFXFrameInterpolator {
  func encode(commandBuffer: any MTLCommandBuffer)
}
extension MTLFXFrameInterpolator {
  public func encode(commandBuffer: any MTLCommandBuffer) {  }
}
public protocol MTLFXFrameInterpolatorBase {
  var aspectRatio: Float { get }
  var colorTexture: (any MTLTexture)? { get }
  var colorTextureFormat: MTLPixelFormat { get }
  var colorTextureUsage: MTLTextureUsage { get }
  var contentHeight: Int { get }
  var contentWidth: Int { get }
  var deltaTime: Float { get }
  var depthContentOffsetX: Int { get }
  var depthContentOffsetY: Int { get }
  var depthTexture: (any MTLTexture)? { get }
  var depthTextureFormat: MTLPixelFormat { get }
  var depthTextureUsage: MTLTextureUsage { get }
  var distortionHeight: Int { get }
  var distortionOffsetX: Int { get }
  var distortionOffsetY: Int { get }
  var distortionTexture: (any MTLTexture)? { get }
  var distortionWidth: Int { get }
  var farPlane: Float { get }
  var fence: (any MTLFence)? { get }
  var fieldOfView: Float { get }
  var inputHeight: Int { get }
  var inputWidth: Int { get }
  var isDepthReversed: Bool { get }
  var isUITextureComposited: Bool { get }
  var jitterOffsetX: Float { get }
  var jitterOffsetY: Float { get }
  var motionContentOffsetX: Int { get }
  var motionContentOffsetY: Int { get }
  var motionTexture: (any MTLTexture)? { get }
  var motionTextureFormat: MTLPixelFormat { get }
  var motionTextureUsage: MTLTextureUsage { get }
  var motionVectorScaleX: Float { get }
  var motionVectorScaleY: Float { get }
  var nearPlane: Float { get }
  var outputHeight: Int { get }
  var outputOffsetX: Int { get }
  var outputOffsetY: Int { get }
  var outputTexture: (any MTLTexture)? { get }
  var outputTextureFormat: MTLPixelFormat { get }
  var outputTextureUsage: MTLTextureUsage { get }
  var outputWidth: Int { get }
  var prevColorTexture: (any MTLTexture)? { get }
  var shouldResetHistory: Bool { get }
  var uiTexture: (any MTLTexture)? { get }
  var uiTextureFormat: MTLPixelFormat { get }
  var uiTextureUsage: MTLTextureUsage { get }
  var viewToClipMatrix: simd_float4x4 { get }
  var worldToViewMatrix: simd_float4x4 { get }
}
extension MTLFXFrameInterpolatorBase {
  public var aspectRatio: Float { 0 }
  public var colorTexture: (any MTLTexture)? { nil }
  public var contentHeight: Int { 0 }
  public var contentWidth: Int { 0 }
  public var deltaTime: Float { 0 }
  public var depthContentOffsetX: Int { 0 }
  public var depthContentOffsetY: Int { 0 }
  public var depthTexture: (any MTLTexture)? { nil }
  public var distortionHeight: Int { 0 }
  public var distortionOffsetX: Int { 0 }
  public var distortionOffsetY: Int { 0 }
  public var distortionTexture: (any MTLTexture)? { nil }
  public var distortionWidth: Int { 0 }
  public var farPlane: Float { 0 }
  public var fence: (any MTLFence)? { nil }
  public var fieldOfView: Float { 0 }
  public var inputHeight: Int { 0 }
  public var inputWidth: Int { 0 }
  public var isDepthReversed: Bool { false }
  public var isUITextureComposited: Bool { false }
  public var jitterOffsetX: Float { 0 }
  public var jitterOffsetY: Float { 0 }
  public var motionContentOffsetX: Int { 0 }
  public var motionContentOffsetY: Int { 0 }
  public var motionTexture: (any MTLTexture)? { nil }
  public var motionVectorScaleX: Float { 0 }
  public var motionVectorScaleY: Float { 0 }
  public var nearPlane: Float { 0 }
  public var outputHeight: Int { 0 }
  public var outputOffsetX: Int { 0 }
  public var outputOffsetY: Int { 0 }
  public var outputTexture: (any MTLTexture)? { nil }
  public var outputWidth: Int { 0 }
  public var prevColorTexture: (any MTLTexture)? { nil }
  public var shouldResetHistory: Bool { false }
  public var uiTexture: (any MTLTexture)? { nil }
  public var viewToClipMatrix: simd_float4x4 { matrix_identity_float4x4 }
  public var worldToViewMatrix: simd_float4x4 { matrix_identity_float4x4 }
}
public protocol MTLFXSpatialScalerBase {
  var colorTextureUsage: MTLTextureUsage { get }
  var colorTexture: (any MTLTexture)? { get }
  var inputContentWidth: Int { get }
  var inputContentHeight: Int { get }
  var outputTextureUsage: MTLTextureUsage { get }
  var outputTexture: (any MTLTexture)? { get }
  var fence: (any MTLFence)? { get }
  var inputWidth: Int { get }
  var inputHeight: Int { get }
  var colorTextureFormat: MTLPixelFormat { get }
  var colorProcessingMode: MTLFXSpatialScalerColorProcessingMode { get }
  var outputWidth: Int { get }
  var outputHeight: Int { get }
  var outputTextureFormat: MTLPixelFormat { get }
}
extension MTLFXSpatialScalerBase {
  public var colorTexture: (any MTLTexture)? { nil }
  public var inputContentWidth: Int { 0 }
  public var inputContentHeight: Int { 0 }
  public var outputTexture: (any MTLTexture)? { nil }
  public var fence: (any MTLFence)? { nil }
  public var inputWidth: Int { 0 }
  public var inputHeight: Int { 0 }
  public var colorProcessingMode: MTLFXSpatialScalerColorProcessingMode { .linear }
  public var outputWidth: Int { 0 }
  public var outputHeight: Int { 0 }
}
public protocol MTLFXTemporalDenoisedScaler {
  func encode(commandBuffer: any MTLCommandBuffer)
}
extension MTLFXTemporalDenoisedScaler {
  public func encode(commandBuffer: any MTLCommandBuffer) {  }
}
public protocol MTLFXTemporalDenoisedScalerBase {
  var colorTexture: (any MTLTexture)? { get }
  var colorTextureFormat: MTLPixelFormat { get }
  var colorTextureUsage: MTLTextureUsage { get }
  var denoiseStrengthMaskTexture: (any MTLTexture)? { get }
  var denoiseStrengthMaskTextureFormat: MTLPixelFormat { get }
  var denoiseStrengthMaskTextureUsage: MTLTextureUsage { get }
  var depthTexture: (any MTLTexture)? { get }
  var depthTextureFormat: MTLPixelFormat { get }
  var depthTextureUsage: MTLTextureUsage { get }
  var diffuseAlbedoTexture: (any MTLTexture)? { get }
  var diffuseAlbedoTextureFormat: MTLPixelFormat { get }
  var diffuseAlbedoTextureUsage: MTLTextureUsage { get }
  var exposureTexture: (any MTLTexture)? { get }
  var fence: (any MTLFence)? { get }
  var inputContentMaxScale: Float { get }
  var inputContentMinScale: Float { get }
  var inputHeight: Int { get }
  var inputWidth: Int { get }
  var isDepthReversed: Bool { get }
  var jitterOffsetX: Float { get }
  var jitterOffsetY: Float { get }
  var motionTexture: (any MTLTexture)? { get }
  var motionTextureFormat: MTLPixelFormat { get }
  var motionTextureUsage: MTLTextureUsage { get }
  var motionVectorScaleX: Float { get }
  var motionVectorScaleY: Float { get }
  var normalTexture: (any MTLTexture)? { get }
  var normalTextureFormat: MTLPixelFormat { get }
  var normalTextureUsage: MTLTextureUsage { get }
  var outputHeight: Int { get }
  var outputTexture: (any MTLTexture)? { get }
  var outputTextureFormat: MTLPixelFormat { get }
  var outputTextureUsage: MTLTextureUsage { get }
  var outputWidth: Int { get }
  var preExposure: Float { get }
  var reactiveMaskTexture: (any MTLTexture)? { get }
  var reactiveMaskTextureFormat: MTLPixelFormat { get }
  var reactiveMaskTextureUsage: MTLTextureUsage { get }
  var reactiveTextureUsage: MTLTextureUsage { get }
  var roughnessTexture: (any MTLTexture)? { get }
  var roughnessTextureFormat: MTLPixelFormat { get }
  var roughnessTextureUsage: MTLTextureUsage { get }
  var shouldResetHistory: Bool { get }
  var specularAlbedoTexture: (any MTLTexture)? { get }
  var specularAlbedoTextureFormat: MTLPixelFormat { get }
  var specularAlbedoTextureUsage: MTLTextureUsage { get }
  var specularHitDistanceTexture: (any MTLTexture)? { get }
  var specularHitDistanceTextureFormat: MTLPixelFormat { get }
  var specularHitDistanceTextureUsage: MTLTextureUsage { get }
  var transparencyOverlayTexture: (any MTLTexture)? { get }
  var transparencyOverlayTextureFormat: MTLPixelFormat { get }
  var transparencyOverlayTextureUsage: MTLTextureUsage { get }
  var viewToClipMatrix: simd_float4x4 { get }
  var worldToViewMatrix: simd_float4x4 { get }
}
extension MTLFXTemporalDenoisedScalerBase {
  public var colorTexture: (any MTLTexture)? { nil }
  public var denoiseStrengthMaskTexture: (any MTLTexture)? { nil }
  public var depthTexture: (any MTLTexture)? { nil }
  public var diffuseAlbedoTexture: (any MTLTexture)? { nil }
  public var exposureTexture: (any MTLTexture)? { nil }
  public var fence: (any MTLFence)? { nil }
  public var inputContentMaxScale: Float { 0 }
  public var inputContentMinScale: Float { 0 }
  public var inputHeight: Int { 0 }
  public var inputWidth: Int { 0 }
  public var isDepthReversed: Bool { false }
  public var jitterOffsetX: Float { 0 }
  public var jitterOffsetY: Float { 0 }
  public var motionTexture: (any MTLTexture)? { nil }
  public var motionVectorScaleX: Float { 0 }
  public var motionVectorScaleY: Float { 0 }
  public var normalTexture: (any MTLTexture)? { nil }
  public var outputHeight: Int { 0 }
  public var outputTexture: (any MTLTexture)? { nil }
  public var outputWidth: Int { 0 }
  public var preExposure: Float { 0 }
  public var reactiveMaskTexture: (any MTLTexture)? { nil }
  public var roughnessTexture: (any MTLTexture)? { nil }
  public var shouldResetHistory: Bool { false }
  public var specularAlbedoTexture: (any MTLTexture)? { nil }
  public var specularHitDistanceTexture: (any MTLTexture)? { nil }
  public var transparencyOverlayTexture: (any MTLTexture)? { nil }
  public var viewToClipMatrix: simd_float4x4 { matrix_identity_float4x4 }
  public var worldToViewMatrix: simd_float4x4 { matrix_identity_float4x4 }
}
public protocol MTLFXTemporalScalerBase {
  var colorTextureUsage: MTLTextureUsage { get }
  var colorTexture: (any MTLTexture)? { get }
  var inputContentWidth: Int { get }
  var inputContentHeight: Int { get }
  var jitterOffsetX: Float { get }
  var jitterOffsetY: Float { get }
  var exposureTexture: (any MTLTexture)? { get }
  var preExposure: Float { get }
  var depthTextureUsage: MTLTextureUsage { get }
  var depthTexture: (any MTLTexture)? { get }
  var isDepthReversed: Bool { get }
  var motionTextureUsage: MTLTextureUsage { get }
  var motionTexture: (any MTLTexture)? { get }
  var motionVectorScaleX: Float { get }
  var motionVectorScaleY: Float { get }
  var reactiveTextureUsage: MTLTextureUsage { get }
  var reactiveMaskTexture: (any MTLTexture)? { get }
  var outputTextureUsage: MTLTextureUsage { get }
  var outputTexture: (any MTLTexture)? { get }
  var fence: (any MTLFence)? { get }
  var reset: Bool { get }
  var inputWidth: Int { get }
  var inputHeight: Int { get }
  var inputContentMinScale: Float { get }
  var inputContentMaxScale: Float { get }
  var colorTextureFormat: MTLPixelFormat { get }
  var depthTextureFormat: MTLPixelFormat { get }
  var motionTextureFormat: MTLPixelFormat { get }
  var outputWidth: Int { get }
  var outputHeight: Int { get }
  var outputTextureFormat: MTLPixelFormat { get }
  var colorContentOffsetX: Int { get }
  var colorContentOffsetY: Int { get }
  var depthContentOffsetX: Int { get }
  var depthContentOffsetY: Int { get }
  var motionContentOffsetX: Int { get }
  var motionContentOffsetY: Int { get }
  var outputOffsetX: Int { get }
  var outputOffsetY: Int { get }
  var reactiveMaskContentOffsetX: Int { get }
  var reactiveMaskContentOffsetY: Int { get }
  var reactiveMaskTextureFormat: MTLPixelFormat { get }
  var reactiveMaskTextureUsage: MTLTextureUsage { get }
}
extension MTLFXTemporalScalerBase {
  public var colorTexture: (any MTLTexture)? { nil }
  public var inputContentWidth: Int { 0 }
  public var inputContentHeight: Int { 0 }
  public var jitterOffsetX: Float { 0 }
  public var jitterOffsetY: Float { 0 }
  public var exposureTexture: (any MTLTexture)? { nil }
  public var preExposure: Float { 0 }
  public var depthTexture: (any MTLTexture)? { nil }
  public var isDepthReversed: Bool { false }
  public var motionTexture: (any MTLTexture)? { nil }
  public var motionVectorScaleX: Float { 0 }
  public var motionVectorScaleY: Float { 0 }
  public var reactiveMaskTexture: (any MTLTexture)? { nil }
  public var outputTexture: (any MTLTexture)? { nil }
  public var fence: (any MTLFence)? { nil }
  public var reset: Bool { false }
  public var inputWidth: Int { 0 }
  public var inputHeight: Int { 0 }
  public var inputContentMinScale: Float { 0 }
  public var inputContentMaxScale: Float { 0 }
  public var outputWidth: Int { 0 }
  public var outputHeight: Int { 0 }
  public var colorContentOffsetX: Int { 0 }
  public var colorContentOffsetY: Int { 0 }
  public var depthContentOffsetX: Int { 0 }
  public var depthContentOffsetY: Int { 0 }
  public var motionContentOffsetX: Int { 0 }
  public var motionContentOffsetY: Int { 0 }
  public var outputOffsetX: Int { 0 }
  public var outputOffsetY: Int { 0 }
  public var reactiveMaskContentOffsetX: Int { 0 }
  public var reactiveMaskContentOffsetY: Int { 0 }
}
