// The names of Apple's ARKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import CoreVideo
import CoreMedia
import AVFoundation
import CoreLocation
import Metal
@_exported import simd
import StoreKit
@_exported import SceneKit
import ImageIO
import Spatial
@_exported import SpriteKit
import GameController

func _missing<T>(_ what: String = #function) -> T { fatalError("ARKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ARKitSession: NSObject, @unchecked Sendable {
  private var _events: ARKitSession.Events?; open var events: ARKitSession.Events { get { if let it = _events { return it }; let it: ARKitSession.Events = ARKitSession.Events(); _events = it; return it } set { _events = newValue } }
  open var dataProviders: [any DataProvider] = []
  open func run(_ a: [any DataProvider]) async throws { throw _unavailable() }
  open func stop() {  }
  open func requestAuthorization(for a: [ARKitSession.AuthorizationType]) async -> [ARKitSession.AuthorizationType : ARKitSession.AuthorizationStatus] { [:] }
  open func queryAuthorization(for a: [ARKitSession.AuthorizationType]) async -> [ARKitSession.AuthorizationType : ARKitSession.AuthorizationStatus] { [:] }
}
extension ARKitSession { public struct Error: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ARKitSession.ErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
} }
extension ARKitSession.Error { public enum Code: Sendable {
  case dataProviderFailedToRun
  case dataProviderNotAuthorized
} }
extension ARKitSession { public enum AuthorizationType: Sendable {
  case handTracking
  case worldSensing
  case cameraAccess
  case accessoryTracking
} }
extension ARKitSession { public enum AuthorizationStatus: Sendable {
  case notDetermined
  case allowed
  case denied
} }
extension ARKitSession { public struct Events: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension ARKitSession { public enum Event: Sendable {
  case authorizationChanged(type: ARKitSession.AuthorizationType, status: ARKitSession.AuthorizationStatus)
  case dataProviderStateChanged(dataProviders: [any DataProvider], newState: DataProviderState, error: ARKitSession.Error?)
} }
public protocol DataProvider {
  var state: DataProviderState { get }
  static var requiredAuthorizations: [ARKitSession.AuthorizationType] { get }
  static var isSupported: Bool { get }
}
extension DataProvider {
  public var state: DataProviderState { .initialized }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public static var isSupported: Bool { false }
}
public protocol Anchor {
  var id: UUID { get }
  var timestamp: TimeInterval { get }
  var originFromAnchorTransform: simd_float4x4 { get }
}
extension Anchor {
  public var id: UUID { UUID() }
  public var timestamp: TimeInterval { 0 }
  public var originFromAnchorTransform: simd_float4x4 { matrix_identity_float4x4 }
}
public struct AnchorUpdate: @unchecked Sendable {
  public var timestamp: TimeInterval = 0
  init() {}
}
extension AnchorUpdate { public enum Event: Sendable {
  case added
  case updated
  case removed
} }
public struct AnchorUpdateSequence: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
}
public enum DataProviderState: Sendable {
  case initialized
  case running
  case stopped
  case paused
}
public protocol TrackableAnchor: Anchor {
  var isTracked: Bool { get }
}
extension TrackableAnchor {
  public var isTracked: Bool { false }
}
public protocol ARKitCoordinateSpaceProviding {
  func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace
}
extension ARKitCoordinateSpaceProviding {
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
public struct ARKitCoordinateSpace: @unchecked Sendable {
  init() {}
  public func ancestorFromSpaceTransformFloat() -> ProjectiveTransform3DFloat { _missing("ancestorFromSpaceTransformFloat") }
}
extension ARKitCoordinateSpace { public enum Correction: Sendable {
  case none
  case rendered
} }
open class BarcodeDetectionProvider: NSObject, @unchecked Sendable {
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public convenience init(symbologies: [BarcodeAnchor.Symbology]) { self.init() }
}
public struct BarcodeAnchor: Identifiable, @unchecked Sendable {
  public var extent: SIMD3<Float> = .zero
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var payloadData: Data = Data()
  public var payloadString: String? = nil
  public var symbology: BarcodeAnchor.Symbology = .aztec
  public var id: UUID = UUID()
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension BarcodeAnchor { public enum Symbology: Sendable {
  case aztec
  case codabar
  case code128
  case code39
  case code39Checksum
  case code39FullAscii
  case code39FullAsciiChecksum
  case code93
  case code93i
  case dataMatrix
  case ean13
  case ean8
  case gs1DataBar
  case gs1DataBarExpanded
  case gs1DataBarLimited
  case itf
  case itf14
  case itfChecksum
  case microPDF417
  case microQR
  case msiPlessey
  case pdf417
  case qr
  case upce
} }
open class CameraFrameProvider: NSObject, @unchecked Sendable {
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  open func cameraFrameUpdates(for a: CameraVideoFormat) -> CameraFrameProvider.CameraFrameUpdates? { nil }
}
extension CameraFrameProvider { public struct CameraFrameUpdates: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension CameraFrameProvider { public enum CameraPosition: Sendable {
  case left
  case right
} }
extension CameraFrameProvider { public enum CameraRectification: Sendable {
  case mono
  case stereoCorrected
} }
extension CameraFrameProvider { public enum CameraType: Sendable {
  case main
} }
public struct CameraFrame: Equatable, @unchecked Sendable {
  private var _primarySample: CameraFrame.Sample?; public var primarySample: CameraFrame.Sample { get { _primarySample ?? CameraFrame.Sample() } set { _primarySample = newValue } }
  public var samples: [CameraFrame.Sample] = []
  init() {}
  public func sample(for a: CameraFrameProvider.CameraPosition) -> CameraFrame.Sample? { nil }
}
extension CameraFrame { public struct Sample: Equatable, @unchecked Sendable {
  private var _parameters: CameraFrame.Sample.Parameters?; public var parameters: CameraFrame.Sample.Parameters { get { _parameters ?? CameraFrame.Sample.Parameters() } set { _parameters = newValue } }
  private var _pixelBuffer: CVPixelBuffer?; public var pixelBuffer: CVPixelBuffer { get { _pixelBuffer ?? _missing() } set { _pixelBuffer = newValue } }
  init() {}
} }
extension CameraFrame.Sample { public struct Parameters: Equatable, @unchecked Sendable {
  public var cameraPosition: CameraFrameProvider.CameraPosition = .left
  public var cameraType: CameraFrameProvider.CameraType = .main
  public var captureTimestamp: TimeInterval = 0
  public var colorTemperature: Int = 0
  public var exposureDuration: TimeInterval = 0
  public var extrinsics: simd_float4x4 = matrix_identity_float4x4
  public var intrinsics: simd_float3x3 = matrix_identity_float3x3
  public var midExposureTimestamp: TimeInterval = 0
  init() {}
} }
public struct CameraVideoFormat: Hashable, @unchecked Sendable {
  public var cameraPositions: [CameraFrameProvider.CameraPosition] = []
  public var cameraType: CameraFrameProvider.CameraType = .main
  public var cameraRectification: CameraFrameProvider.CameraRectification = .mono
  public var frameSize: CGSize = .zero
  private var _pixelFormat: OSType?; public var pixelFormat: OSType { get { _pixelFormat ?? 0 } set { _pixelFormat = newValue } }
  public var maxFrameDuration: Float = 0
  public var minFrameDuration: Float = 0
  init() {}
  public static func supportedVideoFormats(for a: CameraFrameProvider.CameraType, cameraPositions: [CameraFrameProvider.CameraPosition]) -> [CameraVideoFormat] { [] }
}
open class StereoPropertiesProvider: NSObject, @unchecked Sendable {
  open var latestViewpointProperties: ViewpointProperties? = nil
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
}
public struct ViewpointProperties: @unchecked Sendable {
  public var deviceFromLeftViewpointTransform: simd_float4x4 = matrix_identity_float4x4
  public var deviceFromRightViewpointTransform: simd_float4x4 = matrix_identity_float4x4
  init() {}
}
open class CameraRegionProvider: NSObject, @unchecked Sendable {
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  open func addAnchor(_ a: CameraRegionAnchor) async throws { throw _unavailable() }
  open func removeAnchor(_ a: CameraRegionAnchor) async throws { throw _unavailable() }
  open func removeAnchor(forID: UUID) async throws { throw _unavailable() }
}
extension CameraRegionProvider { public struct Error: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CameraRegionProvider.ErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
} }
extension CameraRegionProvider.Error { public enum Code: Sendable {
  case addAnchorFailed
  case anchorLimitReached
  case removeAnchorFailed
} }
public struct CameraRegionAnchor: Equatable, Identifiable, @unchecked Sendable {
  public var cameraEnhancement: CameraRegionAnchor.CameraEnhancement = .contrastAndVibrancy
  public var height: Float = 0
  public var id: UUID = UUID()
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var width: Float = 0
  public init(originFromAnchorTransform: simd_float4x4, width: Float, height: Float, cameraEnhancement: CameraRegionAnchor.CameraEnhancement) { self.originFromAnchorTransform = originFromAnchorTransform; self.width = width; self.height = height; self.cameraEnhancement = cameraEnhancement }
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension CameraRegionAnchor { public enum CameraEnhancement: Sendable {
  case contrastAndVibrancy
  case stabilization
} }
open class PlaneDetectionProvider: NSObject, @unchecked Sendable {
  open var allAnchors: [PlaneAnchor] = []
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public static var isSupported: Bool { false }
  open var alignments: [PlaneAnchor.Alignment] = []
  open var state: DataProviderState = .initialized
  public convenience init(alignments: [PlaneAnchor.Alignment]) { self.init(); self.alignments = alignments }
}
public struct PlaneAnchor: Equatable, Identifiable, @unchecked Sendable {
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var alignment: PlaneAnchor.Alignment = .horizontal
  public var surfaceClassification: SurfaceClassification = .none
  private var _geometry: PlaneAnchor.Geometry?; public var geometry: PlaneAnchor.Geometry { get { _geometry ?? PlaneAnchor.Geometry() } set { _geometry = newValue } }
  public var id: UUID = UUID()
  public var classification: PlaneAnchor.Classification = .unknown
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension PlaneAnchor { public enum Alignment: Sendable {
  case horizontal
  case vertical
  case slanted
} }
extension PlaneAnchor { public struct Geometry: Equatable, @unchecked Sendable {
  private var _meshFaces: GeometryElement?; public var meshFaces: GeometryElement { get { _meshFaces ?? GeometryElement() } set { _meshFaces = newValue } }
  private var _meshVertices: GeometrySource?; public var meshVertices: GeometrySource { get { _meshVertices ?? GeometrySource() } set { _meshVertices = newValue } }
  private var _extent: PlaneAnchor.Geometry.Extent?; public var extent: PlaneAnchor.Geometry.Extent { get { _extent ?? PlaneAnchor.Geometry.Extent() } set { _extent = newValue } }
  init() {}
} }
extension PlaneAnchor.Geometry { public struct Extent: Equatable, @unchecked Sendable {
  public var width: Float = 0
  public var height: Float = 0
  public var anchorFromExtentTransform: simd_float4x4 = matrix_identity_float4x4
  init() {}
} }
extension PlaneAnchor { public enum Classification: Sendable {
  case ceiling
  case door
  case floor
  case seat
  case table
  case wall
  case window
  case notAvailable
  case undetermined
  case unknown
} }
open class WorldTrackingProvider: NSObject, @unchecked Sendable {
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public static var isSupported: Bool { false }
  open var allAnchors: [WorldAnchor]? = nil
  open var state: DataProviderState = .initialized
  public var worldAnchorSharingAvailability: some AsyncSequence<WorldTrackingProvider.WorldAnchorSharingAvailability, Never> { AsyncStream<WorldTrackingProvider.WorldAnchorSharingAvailability> { $0.finish() } }
  open func addAnchor(_ a: WorldAnchor) async throws { throw _unavailable() }
  open func removeAnchor(_ a: WorldAnchor) async throws { throw _unavailable() }
  open func removeAnchor(forID: UUID) async throws { throw _unavailable() }
  open func queryDeviceAnchor(atTimestamp: TimeInterval) -> DeviceAnchor? { nil }
  open func removeAllAnchors() async throws { throw _unavailable() }
}
extension WorldTrackingProvider { public struct Error: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "WorldTrackingProvider.ErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
} }
extension WorldTrackingProvider.Error { public enum Code: Sendable {
  case addWorldAnchorFailed
  case removeWorldAnchorFailed
  case worldAnchorLimitReached
} }
extension WorldTrackingProvider { public enum WorldAnchorSharingAvailability: Sendable {
  case available
  case unavailable
} }
public struct WorldAnchor: Equatable, Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var isTracked: Bool = false
  public var isSharedWithNearbyParticipants: Bool = false
  public init(originFromAnchorTransform: simd_float4x4) { self.originFromAnchorTransform = originFromAnchorTransform }
  public init(originFromAnchorTransform: simd_float4x4, sharedWithNearbyParticipants: Bool) { self.originFromAnchorTransform = originFromAnchorTransform }
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
public struct DeviceAnchor: Identifiable, @unchecked Sendable {
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var trackingState: DeviceAnchor.TrackingState = .orientationTracked
  public var isTracked: Bool = false
  public var id: UUID = UUID()
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension DeviceAnchor { public enum TrackingState: Sendable {
  case orientationTracked
  case tracked
  case untracked
} }
open class HandTrackingProvider: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  private var _latestAnchors: (leftHand: HandAnchor?, rightHand: HandAnchor?)?; open var latestAnchors: (leftHand: HandAnchor?, rightHand: HandAnchor?) { get { _latestAnchors ?? _missing() } set { _latestAnchors = newValue } }
  open var state: DataProviderState = .initialized
  open func handAnchors(at: TimeInterval) -> (leftHand: HandAnchor?, rightHand: HandAnchor?) { _missing("handAnchors") }
}
public struct HandAnchor: Equatable, Identifiable, @unchecked Sendable {
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var handSkeleton: HandSkeleton? = nil
  public var chirality: HandAnchor.Chirality = .left
  public var isTracked: Bool = false
  public var id: UUID = UUID()
  public var fidelity: HandAnchor.Fidelity = .high
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension HandAnchor { public enum Chirality: Sendable {
  case left
  case right
} }
extension HandAnchor { public enum Fidelity: Sendable {
  case high
  case nominal
} }
public struct HandSkeleton: Equatable, @unchecked Sendable {
  private var _which = ""
  public var allJoints: [HandSkeleton.Joint] = []
  public static var neutralPose: HandSkeleton { var it = HandSkeleton(); it._which = "neutralPose"; return it }
  init() {}
  public func joint(_ a: HandSkeleton.JointName) -> HandSkeleton.Joint { HandSkeleton.Joint() }
}
extension HandSkeleton { public struct Joint: Equatable, @unchecked Sendable {
  public var name: HandSkeleton.JointName = .forearmArm
  public var anchorFromJointTransform: simd_float4x4 = matrix_identity_float4x4
  public var parentFromJointTransform: simd_float4x4 = matrix_identity_float4x4
  public var isTracked: Bool = false
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
} }
extension HandSkeleton { public enum JointName: Sendable {
  case forearmArm
  case forearmWrist
  case wrist
  case thumbIntermediateBase
  case thumbIntermediateTip
  case thumbKnuckle
  case thumbTip
  case indexFingerIntermediateBase
  case indexFingerIntermediateTip
  case indexFingerKnuckle
  case indexFingerMetacarpal
  case indexFingerTip
  case middleFingerIntermediateBase
  case middleFingerIntermediateTip
  case middleFingerKnuckle
  case middleFingerMetacarpal
  case middleFingerTip
  case ringFingerIntermediateBase
  case ringFingerIntermediateTip
  case ringFingerKnuckle
  case ringFingerMetacarpal
  case ringFingerTip
  case littleFingerIntermediateBase
  case littleFingerIntermediateTip
  case littleFingerKnuckle
  case littleFingerMetacarpal
  case littleFingerTip
} }
open class SceneReconstructionProvider: NSObject, @unchecked Sendable {
  open var modes: [SceneReconstructionProvider.Mode] = []
  public static var isSupported: Bool { false }
  open var state: DataProviderState = .initialized
  open var allAnchors: [MeshAnchor] = []
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public convenience init(modes: [SceneReconstructionProvider.Mode]) { self.init(); self.modes = modes }
}
extension SceneReconstructionProvider { public enum Mode: Sendable {
  case classification
} }
public struct MeshAnchor: Equatable, Identifiable, @unchecked Sendable {
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  private var _geometry: MeshAnchor.Geometry?; public var geometry: MeshAnchor.Geometry { get { _geometry ?? MeshAnchor.Geometry() } set { _geometry = newValue } }
  public var id: UUID = UUID()
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension MeshAnchor { public struct Geometry: Equatable, @unchecked Sendable {
  private var _faces: GeometryElement?; public var faces: GeometryElement { get { _faces ?? GeometryElement() } set { _faces = newValue } }
  private var _vertices: GeometrySource?; public var vertices: GeometrySource { get { _vertices ?? GeometrySource() } set { _vertices = newValue } }
  private var _normals: GeometrySource?; public var normals: GeometrySource { get { _normals ?? GeometrySource() } set { _normals = newValue } }
  public var classifications: GeometrySource? = nil
  init() {}
} }
extension MeshAnchor { public enum MeshClassification: Sendable {
  case ceiling
  case door
  case floor
  case stairs
  case wall
  case window
  case bed
  case cabinet
  case homeAppliance
  case seat
  case table
  case plant
  case tv
  case none
} }
open class ImageTrackingProvider: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  open var state: DataProviderState = .initialized
  open var allAnchors: [ImageAnchor] = []
  public convenience init(referenceImages: [ReferenceImage]) { self.init() }
}
public struct ImageAnchor: Equatable, Identifiable, @unchecked Sendable {
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  private var _referenceImage: ReferenceImage?; public var referenceImage: ReferenceImage { get { _referenceImage ?? ReferenceImage() } set { _referenceImage = newValue } }
  public var estimatedScaleFactor: Float = 0
  public var isTracked: Bool = false
  public var id: UUID = UUID()
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
public struct ReferenceImage: Equatable, @unchecked Sendable {
  public var physicalSize: CGSize = .zero
  public var name: String? = nil
  public var resourceGroupName: String? = nil
  public init(cgimage: CGImage, physicalSize: CGSize, orientation: CGImagePropertyOrientation) { self.physicalSize = physicalSize }
  public init(pixelBuffer: CVPixelBuffer, physicalSize: CGSize, orientation: CGImagePropertyOrientation) { self.physicalSize = physicalSize }
  init() {}
  public static func loadReferenceImages(inGroupNamed: String, bundle: Bundle? = nil) -> [ReferenceImage] { [] }
}
public struct GeometryElement: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  private var _buffer: (any MTLBuffer)?; public var buffer: any MTLBuffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  public var primitive: GeometryElement.Primitive = .line
  public var count: Int = 0
  public var bytesPerIndex: Int = 0
  init() {}
}
extension GeometryElement { public enum Primitive: Sendable {
  case line
  case triangle
  public var indexCount: Int { 0 }
} }
public struct GeometrySource: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  private var _buffer: (any MTLBuffer)?; public var buffer: any MTLBuffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  public var count: Int = 0
  public var componentsPerVector: Int = 0
  public var offset: Int = 0
  public var stride: Int = 0
  init() {}
}
open class EnvironmentLightEstimationProvider: NSObject, @unchecked Sendable {
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
}
public struct EnvironmentProbeAnchor: Equatable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public var environmentTexture: (any MTLTexture)? = nil
  public var cameraScaleReference: Float = 0
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var id: UUID = UUID()
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
open class ObjectTrackingProvider: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  private var _trackingConfiguration: ObjectTrackingProvider.TrackingConfiguration?; open var trackingConfiguration: ObjectTrackingProvider.TrackingConfiguration { get { if let it = _trackingConfiguration { return it }; let it: ObjectTrackingProvider.TrackingConfiguration = ObjectTrackingProvider.TrackingConfiguration(); _trackingConfiguration = it; return it } set { _trackingConfiguration = newValue } }
  open var state: DataProviderState = .initialized
  open var allAnchors: [ObjectAnchor] = []
  public convenience init(referenceObjects: [ReferenceObject], trackingConfiguration: ObjectTrackingProvider.TrackingConfiguration? = nil) { self.init(); if let trackingConfiguration { self.trackingConfiguration = trackingConfiguration } }
}
extension ObjectTrackingProvider { public struct TrackingConfiguration: @unchecked Sendable {
  public var detectionRate: Float = 0
  public var maximumInstancesPerReferenceObject: Int = 0
  public var maximumTrackableInstances: Int = 0
  public var movingObjectTrackingRate: Float = 0
  public var stationaryObjectTrackingRate: Float = 0
  public init() {  }
} }
extension ObjectTrackingProvider { public struct Error: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ObjectTrackingProvider.ErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
} }
extension ObjectTrackingProvider.Error { public enum Code: Sendable {
  case referenceObjectLoadingFailed
} }
public struct ObjectAnchor: Equatable, Identifiable, @unchecked Sendable {
  private var _boundingBox: ObjectAnchor.AxisAlignedBoundingBox?; public var boundingBox: ObjectAnchor.AxisAlignedBoundingBox { get { _boundingBox ?? ObjectAnchor.AxisAlignedBoundingBox() } set { _boundingBox = newValue } }
  public var isTracked: Bool = false
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  private var _referenceObject: ReferenceObject?; public var referenceObject: ReferenceObject { get { _referenceObject ?? ReferenceObject() } set { _referenceObject = newValue } }
  public var id: UUID = UUID()
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension ObjectAnchor { public struct AxisAlignedBoundingBox: Equatable, @unchecked Sendable {
  public var center: SIMD3<Float> = .zero
  public var extent: SIMD3<Float> = .zero
  public var max: SIMD3<Float> = .zero
  public var min: SIMD3<Float> = .zero
  init() {}
} }
public struct ReferenceObject: Equatable, Identifiable, @unchecked Sendable {
  public var inputFile: URL? = nil
  public var usdzFile: URL? = nil
  public var id: UUID = UUID()
  public var name: String = ""
  public init(from: URL) async throws {  }
  public init(named: String, from: Bundle? = nil) async throws {  }
  public init(from: URL, configuration: ReferenceObject.Configuration) async throws {  }
  public init(named: String, from: Bundle? = nil, configuration: ReferenceObject.Configuration) async throws {  }
  init() {}
}
extension ReferenceObject { public struct Configuration: Equatable, @unchecked Sendable {
  public var highFrameRateTrackingEnabled: Bool = false
  public init() {  }
} }
open class AccessoryTrackingProvider: NSObject, @unchecked Sendable {
  open var latestAnchors: [AccessoryAnchor] = []
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public convenience init(accessories: [Accessory]) { self.init() }
  open func predictAnchor(for a: AccessoryAnchor, at: TimeInterval) -> AccessoryAnchor? { nil }
  open func updateAccessories(_ a: [Accessory]) async throws { throw _unavailable() }
}
extension AccessoryTrackingProvider { public struct Error: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "AccessoryTrackingProvider.ErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
} }
extension AccessoryTrackingProvider.Error { public enum Code: Sendable {
  case accessoryLoadingFailed
  case updateAccessoriesFailed
} }
public struct Accessory: Equatable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }
  public var id: UUID = UUID()
  public var inherentChirality: Accessory.Chirality = .left
  public var locations: [Accessory.LocationName] = []
  public var name: String = ""
  private var _source: Accessory.Source?; public var source: Accessory.Source { get { _source ?? _missing() } set { _source = newValue } }
  public var usdzFile: URL? = nil
  public init(device: any GCDevice) async throws {  }
  init() {}
}
extension Accessory { public struct LocationName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let aim = LocationName(rawValue: "aim")
  public static let grip = LocationName(rawValue: "grip")
  public static let gripSurface = LocationName(rawValue: "gripSurface")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
extension Accessory { public enum Chirality: Sendable {
  case left
  case right
  case unspecified
} }
extension Accessory { public enum Source: Sendable {
  case device(any GCDevice)
} }
public struct AccessoryAnchor: Equatable, Identifiable, @unchecked Sendable {
  private var _accessory: Accessory?; public var accessory: Accessory { get { _accessory ?? Accessory() } set { _accessory = newValue } }
  public var angularVelocity: SIMD3<Float> = .zero
  public var heldChirality: Accessory.Chirality? = nil
  public var id: UUID = UUID()
  public var isTracked: Bool = false
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var trackingState: AccessoryAnchor.TrackingState = .orientationTracked
  public var velocity: SIMD3<Float> = .zero
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
  public func coordinateSpace(for a: Accessory.LocationName, correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
extension AccessoryAnchor { public enum TrackingState: Sendable {
  case orientationTracked
  case positionOrientationTracked
  case positionOrientationTrackedLowAccuracy
  case untracked
} }
open class RoomTrackingProvider: NSObject, @unchecked Sendable {
  open var allAnchors: [RoomAnchor] = []
  open var currentRoomAnchor: RoomAnchor? = nil
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
}
public struct RoomAnchor: Equatable, Identifiable, @unchecked Sendable {
  private var _geometry: MeshAnchor.Geometry?; public var geometry: MeshAnchor.Geometry { get { _geometry ?? MeshAnchor.Geometry() } set { _geometry = newValue } }
  public var id: UUID = UUID()
  public var isCurrentRoom: Bool = false
  public var meshAnchorIDs: [UUID] = []
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var planeAnchorIDs: [UUID] = []
  init() {}
  public func contains(_ a: SIMD3<Float>) -> Bool { false }
  public func geometries(classifiedAs: SurfaceClassification) -> [MeshAnchor.Geometry] { [] }
  public func geometries(of: MeshAnchor.MeshClassification) -> [MeshAnchor.Geometry] { [] }
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
public enum SurfaceClassification: Sendable {
  case bed
  case cabinet
  case ceiling
  case door
  case floor
  case homeAppliance
  case none
  case plant
  case seat
  case stairs
  case table
  case tv
  case wall
  case window
}
open class SharedCoordinateSpaceProvider: NSObject, @unchecked Sendable {
  public var eventUpdates: some AsyncSequence<SharedCoordinateSpaceProvider.Event, Never> { AsyncStream<SharedCoordinateSpaceProvider.Event> { $0.finish() } }
  open var isSharingEnabled: Bool = false
  open var nextCoordinateSpaceData: SharedCoordinateSpaceProvider.CoordinateSpaceData? = nil
  open var participantIdentifier: UUID = UUID()
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  open func push(data: SharedCoordinateSpaceProvider.CoordinateSpaceData) {  }
}
extension SharedCoordinateSpaceProvider { public struct CoordinateSpaceData: @unchecked Sendable {
  public var data: Data = Data()
  public var recipientIdentifiers: [UUID] = []
  public init?(data: Data) { self.data = data }
  init() {}
} }
extension SharedCoordinateSpaceProvider { public enum Event: Sendable {
  case connectedParticipantIdentifiers(participants: [UUID])
  case sharingDisabled
  case sharingEnabled
} }
open class VisualFidelityProvider: NSObject, @unchecked Sendable {
  public var fidelityDataUpdates: some AsyncSequence<VisualFidelityData, Never> { AsyncStream<VisualFidelityData> { $0.finish() } }
  open var state: DataProviderState = .initialized
  public static var isSupported: Bool { false }
  public static var requiredAuthorizations: [ARKitSession.AuthorizationType] { [] }
  public convenience init(fieldOfView: VisualFidelityProvider.FieldOfView? = nil, requestDeviceFitUpdates: Bool, presentCoachingAlerts: Bool) { self.init() }
}
extension VisualFidelityProvider { public struct FieldOfView: @unchecked Sendable {
  private var _which = ""
  public var isValid: Bool = false
  public static var presetA: VisualFidelityProvider.FieldOfView { var it = FieldOfView(); it._which = "presetA"; return it }
  public static var presetB: VisualFidelityProvider.FieldOfView { var it = FieldOfView(); it._which = "presetB"; return it }
  public static var presetC: VisualFidelityProvider.FieldOfView { var it = FieldOfView(); it._which = "presetC"; return it }
  public static var presetD: VisualFidelityProvider.FieldOfView { var it = FieldOfView(); it._which = "presetD"; return it }
  init() {}
  public static func polygon(points: [simd_float2]) -> VisualFidelityProvider.FieldOfView { VisualFidelityProvider.FieldOfView() }
} }
public struct VisualFidelityData: Equatable, @unchecked Sendable {
  public var deviceFitStatus: DeviceFitStatus = .unknown
  public var isFieldOfViewValid: Bool = false
  public var timestamp: TimeInterval = 0
  init() {}
}
public struct FieldOfViewAnchor: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var leftPolygonPoints: [simd_float4] = []
  public var originFromAnchorTransform: simd_float4x4 = matrix_identity_float4x4
  public var rightPolygonPoints: [simd_float4] = []
  public var timestamp: TimeInterval = 0
  init() {}
  public func coordinateSpace(correction: ARKitCoordinateSpace.Correction) -> ARKitCoordinateSpace { ARKitCoordinateSpace() }
}
public enum DeviceFitStatus: Sendable {
  case eyesAbove
  case eyesBackward
  case eyesBelow
  case eyesForward
  case eyesLeft
  case eyesRight
  case unknown
  case valid
}
open class ARSession: NSObject, @unchecked Sendable {
  open var identifier: UUID = UUID()
  open var configuration: ARConfiguration? = nil
  open weak var delegate: (any ARSessionDelegate)? = nil
  open var delegateQueue: DispatchQueue? = nil
  open var currentFrame: ARFrame? = nil
  open var viewLayer: CALayer? = nil
  open var viewRotationAngle: CGFloat? = nil
  open func run(_ a: ARConfiguration, options: ARSession.RunOptions = []) {
    configuration = a  // no camera and no motion: what a session says in Apple's simulator too
    (delegateQueue ?? .main).async { [weak self] in if let self { delegate?.session(self, didFailWithError: ARError(.unsupportedConfiguration)) } }
  }
  open func pause() {  }
  open func add(anchor: ARAnchor) {  }
  open func remove(anchor: ARAnchor) {  }
  open func getCurrentWorldMap(completionHandler: @escaping (ARWorldMap?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func createReferenceObject(transform: simd_float4x4, center: simd_float3, extent: simd_float3, completionHandler: @escaping (ARReferenceObject?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func setWorldOrigin(relativeTransform: simd_float4x4) {  }
  open func raycast(_ a: ARRaycastQuery) -> [ARRaycastResult] { [] }
  @discardableResult open func trackedRaycast(_ a: ARRaycastQuery, updateHandler: @escaping ([ARRaycastResult]) -> Void) -> ARTrackedRaycast? { nil }
  open func getGeoLocation(forPoint: simd_float3, completionHandler: @escaping (CLLocationCoordinate2D, CLLocationDistance, (any Error)?) -> Void) {  }
  open func captureHighResolutionFrame(completion: @escaping (ARFrame?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func update(with: ARSession.CollaborationData) {  }
  open func captureHighResolutionFrame(using: AVCapturePhotoSettings? = nil, completion: @escaping (ARFrame?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func getCurrentWorldMap() async throws -> ARWorldMap { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ARWorldMap, any Error>) in getCurrentWorldMap(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func createReferenceObject(transform: simd_float4x4, center: simd_float3, extent: simd_float3) async throws -> ARReferenceObject { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ARReferenceObject, any Error>) in createReferenceObject(transform: transform, center: center, extent: extent, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func getGeoLocation(forPoint: simd_float3) async throws -> (CLLocationCoordinate2D, CLLocationDistance) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(CLLocationCoordinate2D, CLLocationDistance), any Error>) in getGeoLocation(forPoint: forPoint, completionHandler: { x, y, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (x, y)) } }) } }
  open func captureHighResolutionFrame() async throws -> ARFrame { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ARFrame, any Error>) in captureHighResolutionFrame(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func captureHighResolutionFrame(using: AVCapturePhotoSettings? = nil) async throws -> ARFrame { try await withCheckedThrowingContinuation { (done: CheckedContinuation<ARFrame, any Error>) in captureHighResolutionFrame(using: using, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
extension ARSession { public struct RunOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let resetTracking = RunOptions(rawValue: 1 << 0)
  public static let removeExistingAnchors = RunOptions(rawValue: 1 << 1)
  public static let stopTrackedRaycasts = RunOptions(rawValue: 1 << 2)
  public static let resetSceneReconstruction = RunOptions(rawValue: 1 << 3)
} }
public protocol ARSessionDelegate: ARSessionObserver {
  func session(_ a: ARSession, didUpdate: ARFrame)
  func session(_ a: ARSession, didAdd: [ARAnchor])
  func session(_ a: ARSession, didUpdate: [ARAnchor])
  func session(_ a: ARSession, didRemove: [ARAnchor])
}
extension ARSessionDelegate {
  public func session(_ a: ARSession, didUpdate: ARFrame) {  }
  public func session(_ a: ARSession, didAdd: [ARAnchor]) {  }
  public func session(_ a: ARSession, didUpdate: [ARAnchor]) {  }
  public func session(_ a: ARSession, didRemove: [ARAnchor]) {  }
}
public protocol ARSessionObserver: NSObjectProtocol {
  func session(_ a: ARSession, cameraDidChangeTrackingState: ARCamera)
  func session(_ a: ARSession, didChange: ARGeoTrackingStatus)
  func sessionWasInterrupted(_ a: ARSession)
  func sessionInterruptionEnded(_ a: ARSession)
  func sessionShouldAttemptRelocalization(_ a: ARSession) -> Bool
  func session(_ a: ARSession, didOutputAudioSampleBuffer: CMSampleBuffer)
  func session(_ a: ARSession, didFailWithError: any Error)
  func session(_ a: ARSession, didOutputCollaborationData: ARSession.CollaborationData)
  func session(_ a: ARSession, didChangeViewRotationAngle: CGFloat)
}
extension ARSessionObserver {
  public func session(_ a: ARSession, cameraDidChangeTrackingState: ARCamera) {  }
  public func session(_ a: ARSession, didChange: ARGeoTrackingStatus) {  }
  public func sessionWasInterrupted(_ a: ARSession) {  }
  public func sessionInterruptionEnded(_ a: ARSession) {  }
  public func sessionShouldAttemptRelocalization(_ a: ARSession) -> Bool { false }
  public func session(_ a: ARSession, didOutputAudioSampleBuffer: CMSampleBuffer) {  }
  public func session(_ a: ARSession, didFailWithError: any Error) {  }
  public func session(_ a: ARSession, didOutputCollaborationData: ARSession.CollaborationData) {  }
  public func session(_ a: ARSession, didChangeViewRotationAngle: CGFloat) {  }
}
open class ARFrame: NSObject, @unchecked Sendable {
  private var _camera: ARCamera?; open var camera: ARCamera { get { if let it = _camera { return it }; let it: ARCamera = ARCamera(); _camera = it; return it } set { _camera = newValue } }
  private var _capturedImage: CVPixelBuffer?; open var capturedImage: CVPixelBuffer { get { _capturedImage ?? _missing() } set { _capturedImage = newValue } }
  open var timestamp: TimeInterval = 0
  open var cameraGrainIntensity: Float = 0
  open var cameraGrainTexture: (any MTLTexture)? = nil
  open var exifData: [String : Any] = [:]
  open var lightEstimate: ARLightEstimate? = nil
  open var rawFeaturePoints: ARPointCloud? = nil
  open var capturedDepthData: AVDepthData? = nil
  open var capturedDepthDataTimestamp: TimeInterval = 0
  open var sceneDepth: ARDepthData? = nil
  open var smoothedSceneDepth: ARDepthData? = nil
  open var anchors: [ARAnchor] = []
  open var worldMappingStatus: ARFrame.WorldMappingStatus = .extending
  open var detectedBody: ARBody2D? = nil
  open var segmentationBuffer: CVPixelBuffer? = nil
  open var estimatedDepthData: CVPixelBuffer? = nil
  open var geoTrackingStatus: ARGeoTrackingStatus? = nil
  open var metadataObjects: [AVMetadataObject] = []
  open func raycastQuery(from: CGPoint, allowing: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment) -> ARRaycastQuery { ARRaycastQuery() }
  open func hitTest(_ a: CGPoint, types: ARHitTestResult.ResultType) -> [ARHitTestResult] { [] }
  open func displayTransform(viewRotationAngle: CGFloat, viewportSize: CGSize) -> CGAffineTransform { .identity }
  open func displayTransform(for orientation: UIInterfaceOrientation, viewportSize: CGSize) -> CGAffineTransform { .identity }
}
extension ARFrame { public enum WorldMappingStatus: Int, Sendable {
  case extending
  case limited
  case mapped
  case notAvailable
} }
open class ARBody2D: NSObject, @unchecked Sendable {
  private var _skeleton: ARSkeleton2D?; open var skeleton: ARSkeleton2D { get { if let it = _skeleton { return it }; let it: ARSkeleton2D = ARSkeleton2D(); _skeleton = it; return it } set { _skeleton = newValue } }
}
extension ARFrame { public enum SegmentationClass: UInt8, Sendable {
  case person
  case none
} }
open class ARGeoTrackingStatus: NSObject, @unchecked Sendable {
  open var state: ARGeoTrackingStatus.State = .initializing
  open var stateReason: ARGeoTrackingStatus.StateReason = .none
  open var accuracy: ARGeoTrackingStatus.Accuracy = .high
}
extension ARGeoTrackingStatus { public enum State: Int, Sendable {
  case initializing
  case localized
  case localizing
  case notAvailable
} }
extension ARGeoTrackingStatus { public enum StateReason: Int, Sendable {
  case none
  case notAvailableAtLocation
  case needLocationPermissions
  case devicePointedTooLow
  case worldTrackingUnstable
  case waitingForLocation
  case waitingForAvailabilityCheck
  case geoDataNotLoaded
  case visualLocalizationFailed
} }
extension ARGeoTrackingStatus { public enum Accuracy: Int, Sendable {
  case high
  case undetermined
  case low
  case medium
} }
extension ARSession { open class CollaborationData: NSObject, @unchecked Sendable {
  open var priority: ARSession.CollaborationData.Priority = .critical
} }
extension ARSession.CollaborationData { public enum Priority: Int, Sendable {
  case critical
  case optional
} }
public protocol ARSessionProviding: NSObjectProtocol {
  var session: ARSession { get }
}
open class ARAnchor: NSObject, @unchecked Sendable {
  open var name: String? = nil
  open var identifier: UUID = UUID()
  open var sessionIdentifier: UUID? = nil
  open var transform: simd_float4x4 = matrix_identity_float4x4
  public convenience init(transform: simd_float4x4) { self.init(); self.transform = transform }
  public convenience init(name: String, transform: simd_float4x4) { self.init(); self.name = name; self.transform = transform }
  public convenience init(anchor: ARAnchor) { self.init() }
}
open class ARConfiguration: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open var frameSemantics: ARConfiguration.FrameSemantics = []
  open var isLightEstimationEnabled: Bool = false
  open var worldAlignment: ARConfiguration.WorldAlignment = .gravity
  private var _videoFormat: ARConfiguration.VideoFormat?; open var videoFormat: ARConfiguration.VideoFormat { get { if let it = _videoFormat { return it }; let it: ARConfiguration.VideoFormat = ARConfiguration.VideoFormat(); _videoFormat = it; return it } set { _videoFormat = newValue } }
  public static var supportedVideoFormats: [ARConfiguration.VideoFormat] { [] }
  open var videoHDRAllowed: Bool = false
  public static var configurableCaptureDeviceForPrimaryCamera: AVCaptureDevice? { nil }
  public static var recommendedVideoFormatFor4KResolution: ARConfiguration.VideoFormat? { nil }
  public static var recommendedVideoFormatForHighResolutionFrameCapturing: ARConfiguration.VideoFormat? { nil }
  open var providesAudioData: Bool = false
  public static func supportsFrameSemantics(_ a: ARConfiguration.FrameSemantics) -> Bool { false }
}
extension ARConfiguration { public struct FrameSemantics: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let bodyDetection = FrameSemantics(rawValue: 1 << 0)
  public static let personSegmentation = FrameSemantics(rawValue: 1 << 1)
  public static let personSegmentationWithDepth = FrameSemantics(rawValue: 1 << 2)
  public static let sceneDepth = FrameSemantics(rawValue: 1 << 3)
  public static let smoothedSceneDepth = FrameSemantics(rawValue: 1 << 4)
} }
extension ARConfiguration { public enum WorldAlignment: Int, Sendable {
  case gravity
  case gravityAndHeading
  case camera
} }
extension ARConfiguration { open class VideoFormat: NSObject, @unchecked Sendable {
  open var framesPerSecond: Int = 0
  open var imageResolution: CGSize = .zero
  open var isRecommendedForHighResolutionFrameCapturing: Bool = false
  open var isVideoHDRSupported: Bool = false
  private var _captureDevicePosition: AVCaptureDevice.Position?; open var captureDevicePosition: AVCaptureDevice.Position { get { _captureDevicePosition ?? _missing() } set { _captureDevicePosition = newValue } }
  private var _captureDeviceType: AVCaptureDevice.DeviceType?; open var captureDeviceType: AVCaptureDevice.DeviceType { get { _captureDeviceType ?? _missing() } set { _captureDeviceType = newValue } }
  private var _defaultPhotoSettings: AVCapturePhotoSettings?; open var defaultPhotoSettings: AVCapturePhotoSettings { get { _defaultPhotoSettings ?? _missing() } set { _defaultPhotoSettings = newValue } }
} }
extension ARConfiguration { public struct SceneReconstruction: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let mesh = SceneReconstruction(rawValue: 1 << 0)
  public static let meshWithClassification = SceneReconstruction(rawValue: 1 << 1)
} }
open class ARWorldTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  open var initialWorldMap: ARWorldMap? = nil
  open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = []
  open var sceneReconstruction: ARConfiguration.SceneReconstruction = []
  open var detectionImages: Set<ARReferenceImage>! = nil
  open var maximumNumberOfTrackedImages: Int = 0
  open var automaticImageScaleEstimationEnabled: Bool = false
  open var detectionObjects: Set<ARReferenceObject> = []
  open var trackingObjects: Set<ARReferenceObject> = []
  open var userFaceTrackingEnabled: Bool = false
  public static var supportsUserFaceTracking: Bool { false }
  open var environmentTexturing: ARWorldTrackingConfiguration.EnvironmentTexturing = .none
  open var wantsHDREnvironmentTextures: Bool = false
  open var isAutoFocusEnabled: Bool = false
  open var isCollaborationEnabled: Bool = false
  public static var supportsAppClipCodeTracking: Bool { false }
  open var appClipCodeTrackingEnabled: Bool = false
  public static func supportsSceneReconstruction(_ a: ARConfiguration.SceneReconstruction) -> Bool { false }
}
extension ARWorldTrackingConfiguration { public struct PlaneDetection: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let horizontal = PlaneDetection(rawValue: 1 << 0)
  public static let vertical = PlaneDetection(rawValue: 1 << 1)
} }
extension ARWorldTrackingConfiguration { public enum EnvironmentTexturing: Int, Sendable {
  case automatic
  case manual
  case none
} }
open class AREnvironmentProbeAnchor: ARAnchor, @unchecked Sendable {
  open var environmentTexture: (any MTLTexture)? = nil
  open var extent: simd_float3 = .zero
  public convenience init(transform: simd_float4x4, extent: simd_float3) { self.init(); self.extent = extent }
  public convenience init(name: String, transform: simd_float4x4, extent: simd_float3) { self.init(); self.extent = extent }
}
open class ARAppClipCodeAnchor: ARAnchor, @unchecked Sendable {
  open var url: URL? = nil
  open var urlDecodingState: ARAppClipCodeAnchor.URLDecodingState = .decoded
  open var radius: Float = 0
}
extension ARAppClipCodeAnchor { public enum URLDecodingState: Int, Sendable {
  case decoded
  case decoding
  case failed
} }
open class ARGeoTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = []
  open var detectionImages: Set<ARReferenceImage>! = nil
  open var maximumNumberOfTrackedImages: Int = 0
  open var automaticImageScaleEstimationEnabled: Bool = false
  open var detectionObjects: Set<ARReferenceObject> = []
  open var trackingObjects: Set<ARReferenceObject> = []
  open var environmentTexturing: ARWorldTrackingConfiguration.EnvironmentTexturing = .none
  open var wantsHDREnvironmentTextures: Bool = false
  public static var supportsAppClipCodeTracking: Bool { false }
  open var appClipCodeTrackingEnabled: Bool = false
  public static func checkAvailability(completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  public static func checkAvailability(at: CLLocationCoordinate2D, completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  @discardableResult public static func checkAvailability() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in checkAvailability(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  @discardableResult public static func checkAvailability(at: CLLocationCoordinate2D) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in checkAvailability(at: at, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
open class AROrientationTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  open var isAutoFocusEnabled: Bool = false
}
open class ARPositionalTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  open var initialWorldMap: ARWorldMap? = nil
  open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = []
}
open class ARBodyTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  open var initialWorldMap: ARWorldMap? = nil
  open var automaticSkeletonScaleEstimationEnabled: Bool = false
  open var isAutoFocusEnabled: Bool = false
  open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = []
  open var automaticImageScaleEstimationEnabled: Bool = false
  open var detectionImages: Set<ARReferenceImage> = []
  open var maximumNumberOfTrackedImages: Int = 0
  open var wantsHDREnvironmentTextures: Bool = false
  open var environmentTexturing: ARWorldTrackingConfiguration.EnvironmentTexturing = .none
  public static var supportsAppClipCodeTracking: Bool { false }
  open var appClipCodeTrackingEnabled: Bool = false
}
open class ARFaceTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  public static var supportsWorldTracking: Bool { false }
  open var isWorldTrackingEnabled: Bool = false
  open var maximumNumberOfTrackedFaces: Int = 0
  public static var supportedNumberOfTrackedFaces: Int { 0 }
  open var isEnvironmentTexturingEnabled: Bool = false
}
open class ARImageTrackingConfiguration: ARConfiguration, @unchecked Sendable {
  open var trackingImages: Set<ARReferenceImage> = []
  open var maximumNumberOfTrackedImages: Int = 0
  open var isAutoFocusEnabled: Bool = false
}
open class ARObjectScanningConfiguration: ARConfiguration, @unchecked Sendable {
  open var planeDetection: ARWorldTrackingConfiguration.PlaneDetection = []
  open var isAutoFocusEnabled: Bool = false
}
@preconcurrency @MainActor open class ARSCNView: SCNView, @unchecked Sendable {
  #if !SIM_OBJC_RUNTIME  // There SCNView has it itself.
  open var device: (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
  #endif
  public override init(frame: CGRect, options: [String: Any]? = nil) { super.init(frame: frame, options: options); scene = SCNScene() }
  public override init(frame: CGRect) { super.init(frame: frame); scene = SCNScene() }
  public required init?(coder: NSCoder) { super.init(coder: coder); if scene == nil { scene = SCNScene() } }
  private var _session: ARSession?; open var session: ARSession { get { if let it = _session { return it }; let it: ARSession = ARSession(); _session = it; return it } set { _session = newValue } }
  open var automaticallyUpdatesLighting: Bool = false
  open var rendersMotionBlur: Bool = false
  open var rendersCameraGrain: Bool = false
  open func hitTest(_ a: CGPoint, types: ARHitTestResult.ResultType) -> [ARHitTestResult] { [] }
  open func raycastQuery(from: CGPoint, allowing: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment) -> ARRaycastQuery? { nil }
  open func anchor(for a: SCNNode) -> ARAnchor? { nil }
  open func node(for a: ARAnchor) -> SCNNode? { nil }
  open func unprojectPoint(_ a: CGPoint, ontoPlane: simd_float4x4) -> simd_float3? { nil }
}
public protocol ARSCNViewDelegate: SCNSceneRendererDelegate, ARSessionObserver {
  func renderer(_ a: any SCNSceneRenderer, nodeFor: ARAnchor) -> SCNNode?
  func renderer(_ a: any SCNSceneRenderer, didAdd: SCNNode, for c: ARAnchor)
  func renderer(_ a: any SCNSceneRenderer, willUpdate: SCNNode, for c: ARAnchor)
  func renderer(_ a: any SCNSceneRenderer, didUpdate: SCNNode, for c: ARAnchor)
  func renderer(_ a: any SCNSceneRenderer, didRemove: SCNNode, for c: ARAnchor)
}
extension ARSCNViewDelegate {
  public func renderer(_ a: any SCNSceneRenderer, nodeFor: ARAnchor) -> SCNNode? { nil }
  public func renderer(_ a: any SCNSceneRenderer, didAdd: SCNNode, for c: ARAnchor) {  }
  public func renderer(_ a: any SCNSceneRenderer, willUpdate: SCNNode, for c: ARAnchor) {  }
  public func renderer(_ a: any SCNSceneRenderer, didUpdate: SCNNode, for c: ARAnchor) {  }
  public func renderer(_ a: any SCNSceneRenderer, didRemove: SCNNode, for c: ARAnchor) {  }
}
public typealias ARSCNDebugOptions = SCNDebugOptions
extension SCNDebugOptions { public static let showWorldOrigin = Self(rawValue: 1 << 32), showFeaturePoints = Self(rawValue: 1 << 30) }
@preconcurrency @MainActor open class ARSKView: SKView, @unchecked Sendable {
  private var _session: ARSession?; open var session: ARSession { get { if let it = _session { return it }; let it: ARSession = ARSession(); _session = it; return it } set { _session = newValue } }
  open func hitTest(_ a: CGPoint, types: ARHitTestResult.ResultType) -> [ARHitTestResult] { [] }
  open func anchor(for a: SKNode) -> ARAnchor? { nil }
  open func node(for a: ARAnchor) -> SKNode? { nil }
}
public protocol ARSKViewDelegate: SKViewDelegate, ARSessionObserver {
  func view(_ a: ARSKView, nodeFor: ARAnchor) -> SKNode?
  func view(_ a: ARSKView, didAdd: SKNode, for c: ARAnchor)
  func view(_ a: ARSKView, willUpdate: SKNode, for c: ARAnchor)
  func view(_ a: ARSKView, didUpdate: SKNode, for c: ARAnchor)
  func view(_ a: ARSKView, didRemove: SKNode, for c: ARAnchor)
}
extension ARSKViewDelegate {
  public func view(_ a: ARSKView, nodeFor: ARAnchor) -> SKNode? { nil }
  public func view(_ a: ARSKView, didAdd: SKNode, for c: ARAnchor) {  }
  public func view(_ a: ARSKView, willUpdate: SKNode, for c: ARAnchor) {  }
  public func view(_ a: ARSKView, didUpdate: SKNode, for c: ARAnchor) {  }
  public func view(_ a: ARSKView, didRemove: SKNode, for c: ARAnchor) {  }
}
@preconcurrency @MainActor open class ARCoachingOverlayView: UIView, @unchecked Sendable {
  open weak var delegate: (any ARCoachingOverlayViewDelegate)? = nil
  open var goal: ARCoachingOverlayView.Goal = .anyPlane
  open var activatesAutomatically: Bool = false
  open var isActive: Bool = false
  open var session: ARSession? = nil
  open var sessionProvider: (any ARSessionProviding)? = nil
  open func setActive(_ a: Bool, animated: Bool) {  }
}
public protocol ARCoachingOverlayViewDelegate: NSObjectProtocol {
  func coachingOverlayViewWillActivate(_ a: ARCoachingOverlayView)
  func coachingOverlayViewDidDeactivate(_ a: ARCoachingOverlayView)
  func coachingOverlayViewDidRequestSessionReset(_ a: ARCoachingOverlayView)
}
extension ARCoachingOverlayViewDelegate {
  public func coachingOverlayViewWillActivate(_ a: ARCoachingOverlayView) {  }
  public func coachingOverlayViewDidDeactivate(_ a: ARCoachingOverlayView) {  }
  public func coachingOverlayViewDidRequestSessionReset(_ a: ARCoachingOverlayView) {  }
}
extension ARCoachingOverlayView { public enum Goal: Int, Sendable {
  case anyPlane
  case horizontalPlane
  case tracking
  case verticalPlane
  case geoTracking
} }
open class ARPlaneAnchor: ARAnchor, @unchecked Sendable {
  open var alignment: ARPlaneAnchor.Alignment = .horizontal
  private var _geometry: ARPlaneGeometry?; open var geometry: ARPlaneGeometry { get { if let it = _geometry { return it }; let it: ARPlaneGeometry = ARPlaneGeometry(); _geometry = it; return it } set { _geometry = newValue } }
  open var center: simd_float3 = .zero
  private var _planeExtent: ARPlaneExtent?; open var planeExtent: ARPlaneExtent { get { if let it = _planeExtent { return it }; let it: ARPlaneExtent = ARPlaneExtent(); _planeExtent = it; return it } set { _planeExtent = newValue } }
  open var extent: simd_float3 = .zero
  public static var isClassificationSupported: Bool { false }
  open var classification: ARPlaneAnchor.Classification = .wall
}
extension ARPlaneAnchor { public enum Alignment: Int, Sendable {
  case horizontal
  case vertical
} }
open class ARPlaneGeometry: NSObject, @unchecked Sendable {
  open var vertices: [simd_float3] = []
  open var textureCoordinates: [vector_float2] = []
  open var triangleCount: Int = 0
  open var triangleIndices: [Int16] = []
  open var boundaryVertices: [simd_float3] = []
}
open class ARSCNPlaneGeometry: SCNGeometry {
  public convenience init?(device: any MTLDevice) { self.init() }
  open func update(from: ARPlaneGeometry) {  }
}
open class ARPlaneExtent: NSObject, @unchecked Sendable {
  open var width: Float = 0
  open var height: Float = 0
  open var rotationOnYAxis: Float = 0
}
extension ARPlaneAnchor { public enum Classification: Sendable {
  case wall
  case floor
  case ceiling
  case table
  case seat
  case door
  case window
  case none(ARPlaneAnchor.Classification.Status)
} }
extension ARPlaneAnchor.Classification { public enum Status: Sendable {
  case notAvailable
  case undetermined
  case unknown
} }
open class ARMeshAnchor: ARAnchor, @unchecked Sendable {
  private var _geometry: ARMeshGeometry?; open var geometry: ARMeshGeometry { get { if let it = _geometry { return it }; let it: ARMeshGeometry = ARMeshGeometry(); _geometry = it; return it } set { _geometry = newValue } }
}
open class ARMeshGeometry: NSObject, @unchecked Sendable {
  private var _vertices: ARGeometrySource?; open var vertices: ARGeometrySource { get { if let it = _vertices { return it }; let it: ARGeometrySource = ARGeometrySource(); _vertices = it; return it } set { _vertices = newValue } }
  open var classification: ARGeometrySource? = nil
  private var _faces: ARGeometryElement?; open var faces: ARGeometryElement { get { if let it = _faces { return it }; let it: ARGeometryElement = ARGeometryElement(); _faces = it; return it } set { _faces = newValue } }
  private var _normals: ARGeometrySource?; open var normals: ARGeometrySource { get { if let it = _normals { return it }; let it: ARGeometrySource = ARGeometrySource(); _normals = it; return it } set { _normals = newValue } }
}
open class ARGeometrySource: NSObject, @unchecked Sendable {
  private var _buffer: (any MTLBuffer)?; open var buffer: any MTLBuffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  open var componentsPerVector: Int = 0
  open var count: Int = 0
  open var offset: Int = 0
  open var stride: Int = 0
}
public enum ARMeshClassification: Int, Sendable {
  case ceiling = 3
  case door = 7
  case floor = 2
  case none = 0
  case seat = 5
  case table = 4
  case wall = 1
  case window = 6
}
open class ARGeometryElement: NSObject, @unchecked Sendable {
  private var _buffer: (any MTLBuffer)?; open var buffer: any MTLBuffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  open var bytesPerIndex: Int = 0
  open var count: Int = 0
  open var indexCountPerPrimitive: Int = 0
  open var primitiveType: ARGeometryPrimitiveType = .line
}
public enum ARGeometryPrimitiveType: Int, Sendable {
  case line
  case triangle
}
open class ARImageAnchor: ARAnchor, @unchecked Sendable {
  private var _referenceImage: ARReferenceImage?; open var referenceImage: ARReferenceImage { get { if let it = _referenceImage { return it }; let it: ARReferenceImage = ARReferenceImage(); _referenceImage = it; return it } set { _referenceImage = newValue } }
  open var estimatedScaleFactor: CGFloat = 0
}
open class ARReferenceImage: NSObject, @unchecked Sendable {
  open var name: String? = nil
  open var physicalSize: CGSize = .zero
  open var resourceGroupName: String? = nil
  public convenience init(_ a: CGImage, orientation: CGImagePropertyOrientation, physicalWidth: CGFloat) { self.init() }
  public convenience init(_ a: CVPixelBuffer, orientation: CGImagePropertyOrientation, physicalWidth: CGFloat) { self.init() }
  public convenience init(CGImage: CGImage, orientation: CGImagePropertyOrientation, physicalWidth: CGFloat) { self.init() }
  public convenience init(pixelBuffer: CVPixelBuffer, orientation: CGImagePropertyOrientation, physicalWidth: CGFloat) { self.init() }
  public static func referenceImages(inGroupNamed: String, bundle: Bundle? = nil) -> Set<ARReferenceImage>? { nil }
  open func validate(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func validate() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in validate(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class ARObjectAnchor: ARAnchor, @unchecked Sendable {
  open var isTracked: Bool = false
  private var _referenceObject: ARReferenceObject?; open var referenceObject: ARReferenceObject { get { if let it = _referenceObject { return it }; let it: ARReferenceObject = ARReferenceObject(); _referenceObject = it; return it } set { _referenceObject = newValue } }
}
open class ARReferenceObject: NSObject, @unchecked Sendable {
  open var center: simd_float3 = .zero
  open var extent: simd_float3 = .zero
  open var name: String? = nil
  private var _rawFeaturePoints: ARPointCloud?; open var rawFeaturePoints: ARPointCloud { get { if let it = _rawFeaturePoints { return it }; let it: ARPointCloud = ARPointCloud(); _rawFeaturePoints = it; return it } set { _rawFeaturePoints = newValue } }
  open var resourceGroupName: String? = nil
  open var scale: simd_float3 = .zero
  open var usdzFile: URL? = nil
  public static var archiveExtension: String { "" }
  public convenience init(archiveURL: URL) throws { self.init() }
  open func applyingTransform(_ a: simd_float4x4) -> ARReferenceObject { ARReferenceObject() }
  open func export(to: URL, previewImage: UIImage? = nil) throws { throw _unavailable() }
  open func merging(_ a: ARReferenceObject) throws -> ARReferenceObject { throw _unavailable() }
  public static func referenceObjects(inGroupNamed: String, bundle: Bundle? = nil) -> Set<ARReferenceObject>? { nil }
}
open class ARBodyAnchor: ARAnchor, @unchecked Sendable {
  private var _skeleton: ARSkeleton3D?; open var skeleton: ARSkeleton3D { get { if let it = _skeleton { return it }; let it: ARSkeleton3D = ARSkeleton3D(); _skeleton = it; return it } set { _skeleton = newValue } }
  open var estimatedScaleFactor: CGFloat = 0
}
open class ARFaceAnchor: ARAnchor, @unchecked Sendable {
  private var _geometry: ARFaceGeometry?; open var geometry: ARFaceGeometry { get { if let it = _geometry { return it }; let it: ARFaceGeometry = ARFaceGeometry(); _geometry = it; return it } set { _geometry = newValue } }
  open var blendShapes: [ARFaceAnchor.BlendShapeLocation : NSNumber] = [:]
  open var leftEyeTransform: simd_float4x4 = matrix_identity_float4x4
  open var rightEyeTransform: simd_float4x4 = matrix_identity_float4x4
  open var lookAtPoint: simd_float3 = .zero
}
extension ARFaceAnchor { public struct BlendShapeLocation: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let eyeBlinkLeft = BlendShapeLocation(rawValue: "eyeBlinkLeft")
  public static let eyeLookDownLeft = BlendShapeLocation(rawValue: "eyeLookDownLeft")
  public static let eyeLookInLeft = BlendShapeLocation(rawValue: "eyeLookInLeft")
  public static let eyeLookOutLeft = BlendShapeLocation(rawValue: "eyeLookOutLeft")
  public static let eyeLookUpLeft = BlendShapeLocation(rawValue: "eyeLookUpLeft")
  public static let eyeSquintLeft = BlendShapeLocation(rawValue: "eyeSquintLeft")
  public static let eyeWideLeft = BlendShapeLocation(rawValue: "eyeWideLeft")
  public static let eyeBlinkRight = BlendShapeLocation(rawValue: "eyeBlinkRight")
  public static let eyeLookDownRight = BlendShapeLocation(rawValue: "eyeLookDownRight")
  public static let eyeLookInRight = BlendShapeLocation(rawValue: "eyeLookInRight")
  public static let eyeLookOutRight = BlendShapeLocation(rawValue: "eyeLookOutRight")
  public static let eyeLookUpRight = BlendShapeLocation(rawValue: "eyeLookUpRight")
  public static let eyeSquintRight = BlendShapeLocation(rawValue: "eyeSquintRight")
  public static let eyeWideRight = BlendShapeLocation(rawValue: "eyeWideRight")
  public static let jawForward = BlendShapeLocation(rawValue: "jawForward")
  public static let jawLeft = BlendShapeLocation(rawValue: "jawLeft")
  public static let jawRight = BlendShapeLocation(rawValue: "jawRight")
  public static let jawOpen = BlendShapeLocation(rawValue: "jawOpen")
  public static let mouthClose = BlendShapeLocation(rawValue: "mouthClose")
  public static let mouthFunnel = BlendShapeLocation(rawValue: "mouthFunnel")
  public static let mouthPucker = BlendShapeLocation(rawValue: "mouthPucker")
  public static let mouthLeft = BlendShapeLocation(rawValue: "mouthLeft")
  public static let mouthRight = BlendShapeLocation(rawValue: "mouthRight")
  public static let mouthSmileLeft = BlendShapeLocation(rawValue: "mouthSmileLeft")
  public static let mouthSmileRight = BlendShapeLocation(rawValue: "mouthSmileRight")
  public static let mouthFrownLeft = BlendShapeLocation(rawValue: "mouthFrownLeft")
  public static let mouthFrownRight = BlendShapeLocation(rawValue: "mouthFrownRight")
  public static let mouthDimpleLeft = BlendShapeLocation(rawValue: "mouthDimpleLeft")
  public static let mouthDimpleRight = BlendShapeLocation(rawValue: "mouthDimpleRight")
  public static let mouthStretchLeft = BlendShapeLocation(rawValue: "mouthStretchLeft")
  public static let mouthStretchRight = BlendShapeLocation(rawValue: "mouthStretchRight")
  public static let mouthRollLower = BlendShapeLocation(rawValue: "mouthRollLower")
  public static let mouthRollUpper = BlendShapeLocation(rawValue: "mouthRollUpper")
  public static let mouthShrugLower = BlendShapeLocation(rawValue: "mouthShrugLower")
  public static let mouthShrugUpper = BlendShapeLocation(rawValue: "mouthShrugUpper")
  public static let mouthPressLeft = BlendShapeLocation(rawValue: "mouthPressLeft")
  public static let mouthPressRight = BlendShapeLocation(rawValue: "mouthPressRight")
  public static let mouthLowerDownLeft = BlendShapeLocation(rawValue: "mouthLowerDownLeft")
  public static let mouthLowerDownRight = BlendShapeLocation(rawValue: "mouthLowerDownRight")
  public static let mouthUpperUpLeft = BlendShapeLocation(rawValue: "mouthUpperUpLeft")
  public static let mouthUpperUpRight = BlendShapeLocation(rawValue: "mouthUpperUpRight")
  public static let browDownLeft = BlendShapeLocation(rawValue: "browDownLeft")
  public static let browDownRight = BlendShapeLocation(rawValue: "browDownRight")
  public static let browInnerUp = BlendShapeLocation(rawValue: "browInnerUp")
  public static let browOuterUpLeft = BlendShapeLocation(rawValue: "browOuterUpLeft")
  public static let browOuterUpRight = BlendShapeLocation(rawValue: "browOuterUpRight")
  public static let cheekPuff = BlendShapeLocation(rawValue: "cheekPuff")
  public static let cheekSquintLeft = BlendShapeLocation(rawValue: "cheekSquintLeft")
  public static let cheekSquintRight = BlendShapeLocation(rawValue: "cheekSquintRight")
  public static let noseSneerLeft = BlendShapeLocation(rawValue: "noseSneerLeft")
  public static let noseSneerRight = BlendShapeLocation(rawValue: "noseSneerRight")
  public static let tongueOut = BlendShapeLocation(rawValue: "tongueOut")
} }
open class ARGeoAnchor: ARAnchor, @unchecked Sendable {
  private var _coordinate: CLLocationCoordinate2D?; open var coordinate: CLLocationCoordinate2D { get { _coordinate ?? _missing() } set { _coordinate = newValue } }
  open var altitude: CLLocationDistance? = nil
  open var altitudeSource: ARGeoAnchor.AltitudeSource = .unknown
  public convenience init(coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance? = nil) { self.init(); self.coordinate = coordinate; self.altitude = altitude }
  public convenience init(name: String, coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance) { self.init(); self.coordinate = coordinate; self.altitude = altitude }
  public convenience init(name: String, coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance? = nil) { self.init(); self.coordinate = coordinate; self.altitude = altitude }
}
extension ARGeoAnchor { public enum AltitudeSource: Int, Sendable {
  case precise
  case coarse
  case userDefined
  case unknown
} }
open class ARParticipantAnchor: ARAnchor, @unchecked Sendable {
}
public protocol ARAnchorCopying: NSObjectProtocol, NSCopying {
}
public protocol ARTrackable: NSObjectProtocol {
  var isTracked: Bool { get }
}
extension ARTrackable {
  public var isTracked: Bool { false }
}
open class ARPointCloud: NSObject, @unchecked Sendable {
  open var points: [simd_float3] = []
  open var identifiers: [UInt64] = []
}
open class ARDepthData: NSObject, @unchecked Sendable {
  private var _depthMap: CVPixelBuffer?; open var depthMap: CVPixelBuffer { get { _depthMap ?? _missing() } set { _depthMap = newValue } }
  open var confidenceMap: CVPixelBuffer? = nil
}
public enum ARConfidenceLevel: Int, Sendable {
  case low
  case medium
  case high
}
open class ARRaycastQuery: NSObject, @unchecked Sendable {
  open var target: ARRaycastQuery.Target = .estimatedPlane
  open var targetAlignment: ARRaycastQuery.TargetAlignment = .`any`
  open var direction: simd_float3 = .zero
  open var origin: simd_float3 = .zero
  public convenience init(origin: simd_float3, direction: simd_float3, allowing: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment) { self.init(); self.origin = origin; self.direction = direction }
  public convenience init(origin: simd_float3, direction: simd_float3, allowingTarget: ARRaycastQuery.Target, alignment: ARRaycastQuery.TargetAlignment) { self.init(); self.origin = origin; self.direction = direction }
}
extension ARRaycastQuery { public enum Target: Int, Sendable {
  case estimatedPlane
  case existingPlaneGeometry
  case existingPlaneInfinite
} }
extension ARRaycastQuery { public enum TargetAlignment: Int, Sendable {
  case `any`
  case horizontal
  case vertical
} }
open class ARTrackedRaycast: NSObject, @unchecked Sendable {
  open func stopTracking() {  }
}
open class ARRaycastResult: NSObject, @unchecked Sendable {
  open var worldTransform: simd_float4x4 = matrix_identity_float4x4
  open var anchor: ARAnchor? = nil
  open var target: ARRaycastQuery.Target = .estimatedPlane
  open var targetAlignment: ARRaycastQuery.TargetAlignment = .`any`
}
open class ARHitTestResult: NSObject, @unchecked Sendable {
  private var _type: ARHitTestResult.ResultType?; open var type: ARHitTestResult.ResultType { get { _type ?? _missing() } set { _type = newValue } }
  open var anchor: ARAnchor? = nil
  open var distance: CGFloat = 0
  open var worldTransform: simd_float4x4 = matrix_identity_float4x4
  open var localTransform: simd_float4x4 = matrix_identity_float4x4
}
extension ARHitTestResult { public struct ResultType: OptionSet, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let featurePoint = ResultType(rawValue: 1)
  public static let estimatedHorizontalPlane = ResultType(rawValue: 2)
  public static let estimatedVerticalPlane = ResultType(rawValue: 4)
  public static let existingPlane = ResultType(rawValue: 8)
  public static let existingPlaneUsingExtent = ResultType(rawValue: 16)
  public static let existingPlaneUsingGeometry = ResultType(rawValue: 32)
} }
open class ARCamera: NSObject, @unchecked Sendable {
  open var trackingState: ARCamera.TrackingState = .notAvailable
  open var transform: simd_float4x4 = matrix_identity_float4x4
  open var eulerAngles: simd_float3 = .zero
  open var imageResolution: CGSize = .zero
  open var intrinsics: simd_float3x3 = matrix_identity_float3x3
  open var projectionMatrix: simd_float4x4 = matrix_identity_float4x4
  open var exposureDuration: TimeInterval = 0
  open var exposureOffset: Float = 0
  open func unprojectPoint(_ a: CGPoint, ontoPlane: simd_float4x4, orientation: UIInterfaceOrientation, viewportSize: CGSize) -> simd_float3? { nil }
  open func projectPoint(_ a: simd_float3, viewRotationAngle: CGFloat, viewportSize: CGSize) -> CGPoint { .zero }
  open func projectionMatrix(viewRotationAngle: CGFloat, viewportSize: CGSize, zNear: CGFloat, zFar: CGFloat) -> simd_float4x4 { matrix_identity_float4x4 }
  open func unprojectPoint(_ a: CGPoint, ontoPlane: simd_float4x4, viewRotationAngle: CGFloat, viewportSize: CGSize) -> simd_float3? { nil }
  open func viewMatrix(viewRotationAngle: CGFloat) -> simd_float4x4 { matrix_identity_float4x4 }
  open func viewMatrix(for orientation: UIInterfaceOrientation) -> simd_float4x4 { matrix_identity_float4x4 }
  open func projectPoint(_ a: simd_float3, orientation: UIInterfaceOrientation, viewportSize: CGSize) -> CGPoint { .zero }
  open func projectionMatrix(for orientation: UIInterfaceOrientation, viewportSize: CGSize, zNear: CGFloat, zFar: CGFloat) -> simd_float4x4 { matrix_identity_float4x4 }
}
extension ARCamera { public enum TrackingState: Sendable {
  case notAvailable
  case limited(ARCamera.TrackingState.Reason)
  case normal
} }
extension ARCamera.TrackingState { public enum Reason: Sendable {
  case initializing
  case relocalizing
  case excessiveMotion
  case insufficientFeatures
} }
open class ARLightEstimate: NSObject, @unchecked Sendable {
  open var ambientIntensity: CGFloat = 0
  open var ambientColorTemperature: CGFloat = 0
}
open class ARDirectionalLightEstimate: ARLightEstimate, @unchecked Sendable {
  open var sphericalHarmonicsCoefficients: Data = Data()
  open var primaryLightDirection: simd_float3 = .zero
  open var primaryLightIntensity: CGFloat = 0
}
open class ARMatteGenerator: NSObject, @unchecked Sendable {
  public convenience init(device: any MTLDevice, matteResolution: ARMatteGenerator.Resolution) { self.init() }
  open func generateMatte(from: ARFrame, commandBuffer: any MTLCommandBuffer) -> any MTLTexture { _missing("generateMatte") }
  open func generateDilatedDepth(from: ARFrame, commandBuffer: any MTLCommandBuffer) -> any MTLTexture { _missing("generateDilatedDepth") }
}
extension ARMatteGenerator { public enum Resolution: Int, Sendable {
  case full
  case half
} }
open class ARSkeleton3D: ARSkeleton, @unchecked Sendable {
  open var jointLocalTransforms: [simd_float4x4] = []
  open var jointModelTransforms: [simd_float4x4] = []
  open func localTransform(for a: ARSkeleton.JointName) -> simd_float4x4? { nil }
  open func modelTransform(for a: ARSkeleton.JointName) -> simd_float4x4? { nil }
}
open class ARSkeleton2D: ARSkeleton, @unchecked Sendable {
  open var jointLandmarks: [simd_float2] = []
  open func landmark(for a: ARSkeleton.JointName) -> simd_float2? { nil }
}
open class ARSkeleton: NSObject, @unchecked Sendable {
  private var _definition: ARSkeletonDefinition?; open var definition: ARSkeletonDefinition { get { if let it = _definition { return it }; let it: ARSkeletonDefinition = ARSkeletonDefinition(); _definition = it; return it } set { _definition = newValue } }
  open func isJointTracked(_ a: Int) -> Bool { false }
}
extension ARSkeleton { public struct JointName: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let root = JointName(rawValue: "root")
  public static let head = JointName(rawValue: "head")
  public static let leftFoot = JointName(rawValue: "leftFoot")
  public static let leftHand = JointName(rawValue: "leftHand")
  public static let leftShoulder = JointName(rawValue: "leftShoulder")
  public static let rightFoot = JointName(rawValue: "rightFoot")
  public static let rightHand = JointName(rawValue: "rightHand")
  public static let rightShoulder = JointName(rawValue: "rightShoulder")
} }
open class ARSkeletonDefinition: NSObject, @unchecked Sendable {
  open var neutralBodySkeleton3D: ARSkeleton3D? = nil
  public static let defaultBody3D: ARSkeletonDefinition = ARSkeletonDefinition()
  public static let defaultBody2D: ARSkeletonDefinition = ARSkeletonDefinition()
  open var jointNames: [String] = []
  open var jointCount: Int = 0
  open var parentIndices: [Int] = []
  open func index(for a: ARSkeleton.JointName) -> Int { 0 }
}
open class ARFaceGeometry: NSObject, @unchecked Sendable {
  open var vertices: [simd_float3] = []
  open var textureCoordinates: [vector_float2] = []
  open var triangleCount: Int = 0
  open var triangleIndices: [Int16] = []
  public convenience init?(blendShapes: [ARFaceAnchor.BlendShapeLocation : NSNumber]) { self.init() }
}
open class ARSCNFaceGeometry: SCNGeometry {
  public convenience init?(device: any MTLDevice) { self.init() }
  public convenience init?(device: any MTLDevice, fillMesh: Bool) { self.init() }
  open func update(from: ARFaceGeometry) {  }
}
open class ARWorldMap: NSObject, @unchecked Sendable {
  open var anchors: [ARAnchor] = []
  open var center: simd_float3 = .zero
  open var extent: simd_float3 = .zero
  private var _rawFeaturePoints: ARPointCloud?; open var rawFeaturePoints: ARPointCloud { get { if let it = _rawFeaturePoints { return it }; let it: ARPointCloud = ARPointCloud(); _rawFeaturePoints = it; return it } set { _rawFeaturePoints = newValue } }
}
public struct ARError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.arkit.error" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var requestFailed: ARError.Code { .requestFailed }
  public static var cameraUnauthorized: ARError.Code { .cameraUnauthorized }
  public static var fileIOFailed: ARError.Code { .fileIOFailed }
  public static var insufficientFeatures: ARError.Code { .insufficientFeatures }
  public static var invalidCollaborationData: ARError.Code { .invalidCollaborationData }
  public static var invalidConfiguration: ARError.Code { .invalidConfiguration }
  public static var invalidReferenceImage: ARError.Code { .invalidReferenceImage }
  public static var invalidReferenceObject: ARError.Code { .invalidReferenceObject }
  public static var invalidWorldMap: ARError.Code { .invalidWorldMap }
  public static var microphoneUnauthorized: ARError.Code { .microphoneUnauthorized }
  public static var objectMergeFailed: ARError.Code { .objectMergeFailed }
  public static var sensorFailed: ARError.Code { .sensorFailed }
  public static var sensorUnavailable: ARError.Code { .sensorUnavailable }
  public static var unsupportedConfiguration: ARError.Code { .unsupportedConfiguration }
  public static var worldTrackingFailed: ARError.Code { .worldTrackingFailed }
  public static var geoTrackingFailed: ARError.Code { .geoTrackingFailed }
  public static var geoTrackingNotAvailableAtLocation: ARError.Code { .geoTrackingNotAvailableAtLocation }
  public static var locationUnauthorized: ARError.Code { .locationUnauthorized }
  public static var highResolutionFrameCaptureFailed: ARError.Code { .highResolutionFrameCaptureFailed }
  public static var highResolutionFrameCaptureInProgress: ARError.Code { .highResolutionFrameCaptureInProgress }
}
extension ARError { public enum Code: Int, Sendable {
  /// `catch ARError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ARError)?.code == code }
  case requestFailed
  case cameraUnauthorized
  case fileIOFailed
  case insufficientFeatures
  case invalidCollaborationData
  case invalidConfiguration
  case invalidReferenceImage
  case invalidReferenceObject
  case invalidWorldMap
  case microphoneUnauthorized
  case objectMergeFailed
  case sensorFailed
  case sensorUnavailable
  case unsupportedConfiguration
  case worldTrackingFailed
  case geoTrackingFailed
  case geoTrackingNotAvailableAtLocation
  case locationUnauthorized
  case highResolutionFrameCaptureFailed
  case highResolutionFrameCaptureInProgress
} }
public let ARErrorDomain: String = "com.apple.arkit.error"
