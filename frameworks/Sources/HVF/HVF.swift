// The names of Apple's HVF, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("HVF: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class HVGLPartLoader: NSObject, @unchecked Sendable {
  open var glyphCount: Int = 0
  open var partCount: Int = 0
  private var _tableVersion: (major: Int, minor: Int)?; open var tableVersion: (major: Int, minor: Int) { get { _tableVersion ?? _missing() } set { _tableVersion = newValue } }
  public convenience init?(hvglTable: UnsafeRawBufferPointer, hvpmTable: UnsafeRawBufferPointer? = nil) { self.init() }
}
open class PartRenderer: NSObject, @unchecked Sendable {
  private var _blendedAxisValueBounds: ClosedRange<Double>?; open var blendedAxisValueBounds: ClosedRange<Double> { get { _blendedAxisValueBounds ?? _missing() } set { _blendedAxisValueBounds = newValue } }
  private var _parameters: PartRenderer.PartParameters?; open var parameters: PartRenderer.PartParameters { get { if let it = _parameters { return it }; let it: PartRenderer.PartParameters = PartRenderer.PartParameters(); _parameters = it; return it } set { _parameters = newValue } }
  open var partAxisCount: Int = 0
  open var partIndex: Int = 0
  public convenience init(hvglLoader: HVGLPartLoader, reusable: Bool) { self.init() }
  open func clearPartCache() {  }
  @discardableResult open func render(to: @escaping (PartRenderer.Instruction) -> PartRenderer.Action) -> Bool { false }
}
extension PartRenderer { open class AxisValues: NSObject, @unchecked Sendable {
  open var isNested: Bool = false
  open func blendedValue(axis: Int) -> Double { 0 }
} }
extension PartRenderer { open class PartParameters: NSObject, @unchecked Sendable {
  private var _axisValues: PartRenderer.AxisValues?; open var axisValues: PartRenderer.AxisValues { get { if let it = _axisValues { return it }; let it: PartRenderer.AxisValues = PartRenderer.AxisValues(); _axisValues = it; return it } set { _axisValues = newValue } }
  open var blendedRotation: Double = 0
  private var _blendedTranslation: PartRenderer.Translation?; open var blendedTranslation: PartRenderer.Translation { get { if let it = _blendedTranslation { return it }; let it: PartRenderer.Translation = PartRenderer.Translation(); _blendedTranslation = it; return it } set { _blendedTranslation = newValue } }
  open var partIndex: Int = 0
  open var rotation: Double = 0
  private var _subparts: PartRenderer.Subparts?; open var subparts: PartRenderer.Subparts { get { if let it = _subparts { return it }; let it: PartRenderer.Subparts = PartRenderer.Subparts(); _subparts = it; return it } set { _subparts = newValue } }
  private var _translation: PartRenderer.Translation?; open var translation: PartRenderer.Translation { get { if let it = _translation { return it }; let it: PartRenderer.Translation = PartRenderer.Translation(); _translation = it; return it } set { _translation = newValue } }
} }
extension PartRenderer { public struct Point: @unchecked Sendable {
  public var x: Double = 0
  public var y: Double = 0
  public init(x: Double, y: Double) { self.x = x; self.y = y }
  init() {}
} }
extension PartRenderer { public struct Subparts: @unchecked Sendable {
  init() {}
} }
extension PartRenderer { public struct Translation: @unchecked Sendable {
  public var dx: Double = 0
  public var dy: Double = 0
  public init(dx: Double, dy: Double) { self.dx = dx; self.dy = dy }
  init() {}
} }
extension PartRenderer { public enum Action: Sendable {
  case `continue`
  case skip
  case stop
} }
extension PartRenderer { public enum Instruction: Sendable {
  case addCubic(cp1: PartRenderer.Point, cp2: PartRenderer.Point, on: PartRenderer.Point)
  case addLine(PartRenderer.Point)
  case addPoint(PartRenderer.Point)
  case addQuad(off: PartRenderer.Point, on: PartRenderer.Point)
  case beginPart(id: Int, name: String?)
  case beginPath
  case closePath
  case endPart(id: Int, name: String?)
  case endPath
  case stop
} }
public protocol CompositeWriter {
  var axisCount: Int { get }
  var extremumCSCAxisValues: [Float] { get }
  var extremumCSCColumnStarts: [UInt16] { get }
  var extremumCSCRowIndices: [UInt16] { get }
  var extremumRotationIndices: [CompositeExtremumIndex] { get }
  var extremumRotations: [Float] { get }
  var extremumTranslationIndices: [CompositeExtremumIndex] { get }
  var extremumTranslations: [CompositeSubpartTranslation] { get }
  var masterCSCAxisValues: [Float] { get }
  var masterCSCRowIndices: [UInt16] { get }
  var masterRotationIndices: [UInt16] { get }
  var masterRotations: [Float] { get }
  var masterTranslationIndices: [UInt16] { get }
  var masterTranslations: [CompositeSubpartTranslation] { get }
  var maximumExtremumCount: Int { get }
  var subpartCount: Int { get }
  var subparts: [CompositeSubpart] { get }
  var totalAxisCount: Int { get }
  var totalPartCount: Int { get }
  func column(axis: Int, extremum: AxisExtremum) -> Int
  func finalize() -> Bool
}
extension CompositeWriter {
  public var axisCount: Int { 0 }
  public var extremumCSCAxisValues: [Float] { [] }
  public var extremumCSCColumnStarts: [UInt16] { [] }
  public var extremumCSCRowIndices: [UInt16] { [] }
  public var extremumRotationIndices: [CompositeExtremumIndex] { [] }
  public var extremumRotations: [Float] { [] }
  public var extremumTranslationIndices: [CompositeExtremumIndex] { [] }
  public var extremumTranslations: [CompositeSubpartTranslation] { [] }
  public var masterCSCAxisValues: [Float] { [] }
  public var masterCSCRowIndices: [UInt16] { [] }
  public var masterRotationIndices: [UInt16] { [] }
  public var masterRotations: [Float] { [] }
  public var masterTranslationIndices: [UInt16] { [] }
  public var masterTranslations: [CompositeSubpartTranslation] { [] }
  public var maximumExtremumCount: Int { 0 }
  public var subpartCount: Int { 0 }
  public var subparts: [CompositeSubpart] { [] }
  public var totalAxisCount: Int { 0 }
  public var totalPartCount: Int { 0 }
  public func column(axis: Int, extremum: AxisExtremum) -> Int { 0 }
  public func finalize() -> Bool { false }
}
public protocol PartGenerator {
  func makeComposite(_ a: Int) -> any CompositeWriter
  func makeShape(_ a: Int) -> any ShapeWriter
}
public protocol ShapeWriter {
  var axisCount: Int { get }
  var blendTypes: [SegmentBlendType] { get }
  var denseDeltaMatrix: [Double] { get }
  var masterVector: [Double] { get }
  var pathSizes: [UInt16] { get }
  var totalSegmentCount: Int { get }
  func denseDeltaOffset(axis: Int, extremum: AxisExtremum, segment: Int, point: SegmentPoint, coordinate: PointCoordinate) -> Int
  func finalize() -> Bool
  func masterOffset(segment: Int, point: SegmentPoint, coordinate: PointCoordinate) -> Int
}
extension ShapeWriter {
  public var axisCount: Int { 0 }
  public var blendTypes: [SegmentBlendType] { [] }
  public var denseDeltaMatrix: [Double] { [] }
  public var masterVector: [Double] { [] }
  public var pathSizes: [UInt16] { [] }
  public var totalSegmentCount: Int { 0 }
  public func denseDeltaOffset(axis: Int, extremum: AxisExtremum, segment: Int, point: SegmentPoint, coordinate: PointCoordinate) -> Int { 0 }
  public func finalize() -> Bool { false }
  public func masterOffset(segment: Int, point: SegmentPoint, coordinate: PointCoordinate) -> Int { 0 }
}
public struct CompositeExtremumIndex: @unchecked Sendable {
  public var column: UInt16 = 0
  public var row: UInt16 = 0
  public init(row: UInt16, column: UInt16) { self.row = row; self.column = column }
  init() {}
}
public struct CompositeSubpart: @unchecked Sendable {
  public var partIndex: UInt32 = 0
  public var treeAxisOffset: UInt16 = 0
  public var treePartOffset: UInt16 = 0
  public init(partIndex: UInt32, treePartOffset: UInt16, treeAxisOffset: UInt16) { self.partIndex = partIndex; self.treePartOffset = treePartOffset; self.treeAxisOffset = treeAxisOffset }
  init() {}
}
public struct CompositeSubpartTranslation: @unchecked Sendable {
  public var dx: Float = 0
  public var dy: Float = 0
  public init(dx: Float, dy: Float) { self.dx = dx; self.dy = dy }
  init() {}
}
// typealias CustomPartLoader
public enum AxisExtremum: Int, Sendable {
  case maximum
  case minimum
}
public enum PartResult: Sendable {
  case composite(any CompositeWriter)
  case notFound
  case shape(any ShapeWriter)
}
public enum PointCoordinate: Int, Sendable {
  case xOrParallel
  case yOrZero
}
public enum SegmentBlendType: Int, Sendable {
  case corner
  case curve
  case tangent
  case tangentTangent1
  case tangentTangent2
}
public enum SegmentPoint: Int, Sendable {
  case off
  case on
}
// let hvfLibraryVersion: (major: Int, minor: Int, patch: Int)
