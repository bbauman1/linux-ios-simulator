// The names of Apple's RoomPlan, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
@_exported import simd
import ARKit
import ARKit

func _missing<T>(_ what: String = #function) -> T { fatalError("RoomPlan: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class RoomCaptureView: UIView {
  open var captureSession: RoomCaptureSession! = nil
  open weak var delegate: (any RoomCaptureViewDelegate)? = nil
  open var isModelEnabled: Bool = false
  public convenience init(frame: CGRect, arSession: ARSession) { self.init() }
}
public protocol RoomCaptureViewDelegate: NSObjectProtocol {
  func captureView(shouldPresent: CapturedRoomData, error: (any Error)?) -> Bool
  func captureView(didPresent: CapturedRoom, error: (any Error)?)
}
extension RoomCaptureViewDelegate {
  public func captureView(shouldPresent: CapturedRoomData, error: (any Error)?) -> Bool { false }
  public func captureView(didPresent: CapturedRoom, error: (any Error)?) {  }
}
open class RoomCaptureSession: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open weak var delegate: (any RoomCaptureSessionDelegate)? = nil
  private var _arSession: ARSession?; open var arSession: ARSession { get { _arSession ?? _missing() } set { _arSession = newValue } }
  public convenience init(arSession: ARSession? = nil) { self.init(); if let arSession { self.arSession = arSession } }
  open func run(configuration: RoomCaptureSession.Configuration) {  }
  open func stop() {  }
  open func stop(pauseARSession: Bool) {  }
}
extension RoomCaptureSession { public struct Configuration: @unchecked Sendable {
  public var isCoachingEnabled: Bool = false
  public init() {  }
} }
extension RoomCaptureSession { public enum CaptureError: Swift.Error, Sendable, LocalizedError {
  case deviceNotSupported
  case deviceTooHot
  case exceedSceneSizeLimit
  case invalidARConfiguration
  case worldTrackingFailure
  case internalError
  public var errorDescription: String? { nil }
} }
extension RoomCaptureSession { public enum Instruction: Sendable {
  case normal
  case moveCloseToWall
  case moveAwayFromWall
  case turnOnLight
  case slowDown
  case lowTexture
} }
public protocol RoomCaptureSessionDelegate: NSObjectProtocol {
  func captureSession(_ a: RoomCaptureSession, didStartWith: RoomCaptureSession.Configuration)
  func captureSession(_ a: RoomCaptureSession, didAdd: CapturedRoom)
  func captureSession(_ a: RoomCaptureSession, didRemove: CapturedRoom)
  func captureSession(_ a: RoomCaptureSession, didChange: CapturedRoom)
  func captureSession(_ a: RoomCaptureSession, didUpdate: CapturedRoom)
  func captureSession(_ a: RoomCaptureSession, didProvide: RoomCaptureSession.Instruction)
  func captureSession(_ a: RoomCaptureSession, didEndWith: CapturedRoomData, error: (any Error)?)
}
extension RoomCaptureSessionDelegate {
  public func captureSession(_ a: RoomCaptureSession, didStartWith: RoomCaptureSession.Configuration) {  }
  public func captureSession(_ a: RoomCaptureSession, didAdd: CapturedRoom) {  }
  public func captureSession(_ a: RoomCaptureSession, didRemove: CapturedRoom) {  }
  public func captureSession(_ a: RoomCaptureSession, didChange: CapturedRoom) {  }
  public func captureSession(_ a: RoomCaptureSession, didUpdate: CapturedRoom) {  }
  public func captureSession(_ a: RoomCaptureSession, didProvide: RoomCaptureSession.Instruction) {  }
  public func captureSession(_ a: RoomCaptureSession, didEndWith: CapturedRoomData, error: (any Error)?) {  }
}
public struct CapturedRoom: Codable, @unchecked Sendable {
  public var identifier: UUID = UUID()
  public var story: Int = 0
  public var floors: [CapturedRoom.Surface] = []
  public var doors: [CapturedRoom.Surface] = []
  public var objects: [CapturedRoom.Object] = []
  public var openings: [CapturedRoom.Surface] = []
  public var walls: [CapturedRoom.Surface] = []
  public var windows: [CapturedRoom.Surface] = []
  public var sections: [CapturedRoom.Section] = []
  public var version: Int = 0
  init() {}
  public func export(to: URL, exportOptions: CapturedRoom.USDExportOptions = []) throws { throw _unavailable() }
  public func export(to: URL, metadataURL: URL? = nil, modelProvider: CapturedRoom.ModelProvider? = nil, exportOptions: CapturedRoom.USDExportOptions = []) throws { throw _unavailable() }
}
extension CapturedRoom { public struct Surface: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var identifier: UUID = UUID()
  public var parentIdentifier: UUID? = nil
  public var category: CapturedRoom.Surface.Category = .floor
  public var confidence: CapturedRoom.Confidence = .high
  public var transform: simd_float4x4 = matrix_identity_float4x4
  public var dimensions: simd_float3 = .zero
  public var story: Int = 0
  public var completedEdges: Set<CapturedRoom.Surface.Edge> = []
  public var curve: CapturedRoom.Surface.Curve? = nil
  public var polygonCorners: [simd_float3] = []
  init() {}
} }
extension CapturedRoom.Surface { public enum Category: Sendable {
  case floor
  case door(isOpen: Bool)
  case opening
  case wall
  case window
} }
extension CapturedRoom.Surface { public enum Edge: Sendable, CaseIterable, Codable {
  case top
  case bottom
  case left
  case right
} }
extension CapturedRoom.Surface { public struct Curve: @unchecked Sendable, Codable {
  private var _startAngle: Measurement<UnitAngle>?; public var startAngle: Measurement<UnitAngle> { get { _startAngle ?? Measurement(value: 0, unit: .baseUnit()) } set { _startAngle = newValue } }
  private var _endAngle: Measurement<UnitAngle>?; public var endAngle: Measurement<UnitAngle> { get { _endAngle ?? Measurement(value: 0, unit: .baseUnit()) } set { _endAngle = newValue } }
  public var radius: Float = 0
  public var center: simd_float2 = .zero
  init() {}
} }
extension CapturedRoom { public struct Object: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var identifier: UUID = UUID()
  public var parentIdentifier: UUID? = nil
  public var category: CapturedRoom.Object.Category = .bathtub
  public var confidence: CapturedRoom.Confidence = .high
  public var transform: simd_float4x4 = matrix_identity_float4x4
  public var dimensions: simd_float3 = .zero
  public var story: Int = 0
  public var attributes: [any CapturedRoomAttribute] = []
  init() {}
  public func attribute<T>(of: T.Type) -> T? { nil }
} }
extension CapturedRoom.Object { public enum Category: Sendable, CaseIterable, Codable {
  case bathtub
  case bed
  case chair
  case dishwasher
  case fireplace
  case oven
  case refrigerator
  case sink
  case sofa
  case stairs
  case storage
  case stove
  case table
  case television
  case toilet
  case washerDryer
  public var supportedAttributeTypes: [any CapturedRoomAttribute.Type] { [] }
  public var supportedCombinations: [[any CapturedRoomAttribute]] { [] }
  public func supportsCombination(_ a: [any CapturedRoomAttribute]) -> Bool { false }
} }
extension CapturedRoom { public struct Section: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var label: CapturedRoom.Section.Label = .livingRoom
  public var story: Int = 0
  public var center: simd_float3 = .zero
  init() {}
} }
extension CapturedRoom.Section { public enum Label: String, Sendable, Codable {
  case livingRoom
  case kitchen
  case diningRoom
  case bedroom
  case bathroom
  case unidentified
} }
extension CapturedRoom { public enum Confidence: Sendable, Codable {
  case high
  case medium
  case low
} }
extension CapturedRoom { public struct AttributesCodableRepresentation: @unchecked Sendable {
  public var attributes: [any CapturedRoomAttribute] = []
  public init(attributes: [any CapturedRoomAttribute]) { self.attributes = attributes }
  init() {}
} }
extension CapturedRoom { public struct USDExportOptions: OptionSet, @unchecked Sendable {
  public let rawValue: Int32
  public init(rawValue: Int32) { self.rawValue = rawValue }
  public static let parametric = USDExportOptions(rawValue: 1 << 0)
  public static let mesh = USDExportOptions(rawValue: 1 << 1)
  public static let model = USDExportOptions(rawValue: 1 << 2)
} }
extension CapturedRoom { public struct ModelProvider: @unchecked Sendable {
  public var modelFileURLs: [URL] = []
  public init() {  }
  public func modelFileURL(for a: CapturedRoom.Object.Category) throws -> URL? { throw _unavailable() }
  public func modelFileURL(for a: CapturedRoom.Object) throws -> URL? { throw _unavailable() }
  public func modelFileURL(for a: [any CapturedRoomAttribute]) throws -> URL? { throw _unavailable() }
  public func setModelFileURL(_ a: URL?, for b: [any CapturedRoomAttribute]) throws { throw _unavailable() }
  public func setModelFileURL(_ a: URL?, for b: CapturedRoom.Object.Category) throws { throw _unavailable() }
} }
extension CapturedRoom.ModelProvider { public enum Error: Swift.Error, Sendable {
  case attributeCombinationNotSupported
  case nonExistingFile(url: URL)
  public var errorDescription: String? { nil }
} }
extension CapturedRoom { public enum Error: Swift.Error, Sendable {
  case deviceNotSupported
  case urlInvalidFileExtension
  case urlInvalidFilePath
  case urlInvalidScheme
  case urlMissingFileExtension
  public var errorDescription: String? { nil }
} }
public struct CapturedStructure: Codable, @unchecked Sendable {
  public typealias Surface = CapturedRoom.Surface
  public typealias Object = CapturedRoom.Object
  public typealias Section = CapturedRoom.Section
  public var identifier: UUID = UUID()
  public var rooms: [CapturedRoom] = []
  public var floors: [CapturedStructure.Surface] = []
  public var doors: [CapturedStructure.Surface] = []
  public var objects: [CapturedStructure.Object] = []
  public var openings: [CapturedStructure.Surface] = []
  public var walls: [CapturedStructure.Surface] = []
  public var windows: [CapturedStructure.Surface] = []
  public var sections: [CapturedStructure.Section] = []
  public var version: Int = 0
  init() {}
}
public struct CapturedRoomData: Codable, @unchecked Sendable {
  init() {}
}
public protocol CapturedRoomAttribute {
  var shortIdentifier: String { get }
  static var parentCategory: CapturedElementCategory? { get }
}
extension CapturedRoomAttribute {
  public var shortIdentifier: String { "" }
  public static var parentCategory: CapturedElementCategory? { nil }
}
public enum CapturedElementCategory: Sendable {
  case object(CapturedRoom.Object.Category)
  case surface(CapturedRoom.Surface.Category)
}
public enum ChairType: String, Sendable, CaseIterable {
  case dining
  case stool
  case swivel
  case unidentified
}
public enum ChairArmType: String, Sendable, CaseIterable {
  case existing
  case missing
}
public enum ChairLegType: String, Sendable, CaseIterable {
  case four
  case star
  case unidentified
}
public enum ChairBackType: String, Sendable, CaseIterable {
  case existing
  case missing
}
public enum SofaType: String, Sendable, CaseIterable {
  case rectangular
  case singleSeat
  case lShaped
  case lShapedExtension
  case unidentified
}
public enum StorageType: String, Sendable, CaseIterable {
  case cabinet
  case shelf
}
public enum TableType: String, Sendable, CaseIterable {
  case dining
  case coffee
  case unidentified
}
public enum TableShapeType: String, Sendable, CaseIterable {
  case rectangular
  case circularElliptic
  case lShaped
  case unidentified
}
open class RoomBuilder: NSObject, @unchecked Sendable {
  public convenience init(options: RoomBuilder.ConfigurationOptions = []) { self.init() }
  open func capturedRoom(from: CapturedRoomData) async throws -> CapturedRoom { throw _unavailable() }
}
extension RoomBuilder { public struct ConfigurationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let beautifyObjects = ConfigurationOptions(rawValue: 1 << 0)
} }
extension RoomBuilder { public enum BuildError: Swift.Error, Sendable {
  case insufficientInput
  case invalidInput
  case exceedSceneSizeLimit
  case internalError
  case deviceNotSupported
  public var errorDescription: String? { nil }
} }
open class StructureBuilder: NSObject, @unchecked Sendable {
  open func capturedStructure(from: [CapturedRoom]) async throws -> CapturedStructure { throw _unavailable() }
}
extension StructureBuilder { public enum BuildError: Swift.Error, Sendable, LocalizedError {
  case deviceNotSupported
  case exceedSceneSizeLimit
  case insufficientInput
  case internalError
  case invalidInput
  case invalidRoomLocation
  public var errorDescription: String? { nil }
} }
