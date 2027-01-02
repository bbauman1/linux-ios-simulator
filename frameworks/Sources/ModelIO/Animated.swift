import Foundation
import simd

// Values that change with time, the steps of a transform, and bones.

/// Every kind of value is kept as rows of four numbers: a matrix has four of them, a point one.
open class MDLAnimatedValue: NSObject, NSCopying, @unchecked Sendable {
  typealias Rows = [SIMD4<Double>]
  var keys: [(time: TimeInterval, rows: Rows)] = []
  var isTurn: Bool { false }
  open var interpolation = MDLAnimatedValueInterpolation.linear
  open internal(set) var precision = MDLDataPrecision.undefined
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = type(of: self).init(); c.keys = keys; c.interpolation = interpolation; c.precision = precision; return c }
  open var times: [TimeInterval] { keys.map(\.time) }
  open var keyTimes: [NSNumber] { times.map { NSNumber(value: $0) } }
  open var timeSampleCount: Int { keys.count }
  open var minimumTime: TimeInterval { keys.first?.time ?? 0 }
  open var maximumTime: TimeInterval { keys.last?.time ?? 0 }
  open func isAnimated() -> Bool { keys.count > 1 }
  open func clear() { keys = [] }
  func set(_ rows: Rows, _ time: TimeInterval, _ p: MDLDataPrecision) {
    precision = p
    if let last = keys.last, last.time < time || keys.isEmpty { keys.append((time, rows)); return }
    if let i = keys.firstIndex(where: { $0.time >= time }) { if keys[i].time == time { keys[i].rows = rows } else { keys.insert((time, rows), at: i) } } else { keys.append((time, rows)) }
  }
  /// As many rows for each time as there are for one value
  func reset(_ rows: Rows, _ times: [TimeInterval], _ p: MDLDataPrecision) { keys = []; guard !times.isEmpty else { return }; let n = rows.count / times.count; for (i, t) in times.enumerated() { set(Array(rows[i * n..<(i + 1) * n]), t, p) } }
  func rows(_ time: TimeInterval, _ none: Rows) -> Rows {
    guard let last = keys.last else { return none }; guard let i = keys.firstIndex(where: { $0.time >= time }) else { return last.rows }; if i == 0 || keys[i].time == time { return keys[i].rows }
    let a = keys[i - 1], b = keys[i]; if interpolation == .constant || a.rows.count != b.rows.count { return a.rows }; let t = (time - a.time) / (b.time - a.time)
    return zip(a.rows, b.rows).map { isTurn ? simd_slerp(simd_quatd(vector: $0), simd_quatd(vector: $1), t).vector : $0 + ($1 - $0) * t }
  }
  var all: Rows { keys.flatMap(\.rows) }
}
open class MDLAnimatedScalar: MDLAnimatedValue, @unchecked Sendable {
  open func setFloat(_ value: Float, atTime time: TimeInterval) { set([SIMD4(Double(value), 0, 0, 0)], time, .float) }
  open func floatValue(atTime time: TimeInterval) -> Float { let r = rows(time, [.zero]); return Float(r[0].x) }
  open func reset(floatArray array: [Float], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4(Double($0), 0, 0, 0)] }, times, .float) }
  open var floatArray: [Float] { all.map { let r = [$0]; return Float(r[0].x) } }
  open func setDouble(_ value: Double, atTime time: TimeInterval) { set([SIMD4(Double(value), 0, 0, 0)], time, .double) }
  open func doubleValue(atTime time: TimeInterval) -> Double { let r = rows(time, [.zero]); return Double(r[0].x) }
  open func reset(doubleArray array: [Double], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4(Double($0), 0, 0, 0)] }, times, .double) }
  open var doubleArray: [Double] { all.map { let r = [$0]; return Double(r[0].x) } }
}
open class MDLAnimatedVector2: MDLAnimatedValue, @unchecked Sendable {
  open func setFloat2(_ value: SIMD2<Float>, atTime time: TimeInterval) { set([SIMD4(Double(value.x), Double(value.y), 0, 0)], time, .float) }
  open func float2Value(atTime time: TimeInterval) -> SIMD2<Float> { let r = rows(time, [.zero]); return SIMD2(Float(r[0].x), Float(r[0].y)) }
  open func reset(float2Array array: [SIMD2<Float>], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4(Double($0.x), Double($0.y), 0, 0)] }, times, .float) }
  open var float2Array: [SIMD2<Float>] { all.map { let r = [$0]; return SIMD2(Float(r[0].x), Float(r[0].y)) } }
  open func setDouble2(_ value: SIMD2<Double>, atTime time: TimeInterval) { set([SIMD4(Double(value.x), Double(value.y), 0, 0)], time, .double) }
  open func double2Value(atTime time: TimeInterval) -> SIMD2<Double> { let r = rows(time, [.zero]); return SIMD2(Double(r[0].x), Double(r[0].y)) }
  open func reset(double2Array array: [SIMD2<Double>], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4(Double($0.x), Double($0.y), 0, 0)] }, times, .double) }
  open var double2Array: [SIMD2<Double>] { all.map { let r = [$0]; return SIMD2(Double(r[0].x), Double(r[0].y)) } }
}
open class MDLAnimatedVector3: MDLAnimatedValue, @unchecked Sendable {
  open func setFloat3(_ value: SIMD3<Float>, atTime time: TimeInterval) { set([SIMD4(Double(value.x), Double(value.y), Double(value.z), 0)], time, .float) }
  open func float3Value(atTime time: TimeInterval) -> SIMD3<Float> { let r = rows(time, [.zero]); return SIMD3(Float(r[0].x), Float(r[0].y), Float(r[0].z)) }
  open func reset(float3Array array: [SIMD3<Float>], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4(Double($0.x), Double($0.y), Double($0.z), 0)] }, times, .float) }
  open var float3Array: [SIMD3<Float>] { all.map { let r = [$0]; return SIMD3(Float(r[0].x), Float(r[0].y), Float(r[0].z)) } }
  open func setDouble3(_ value: SIMD3<Double>, atTime time: TimeInterval) { set([SIMD4(Double(value.x), Double(value.y), Double(value.z), 0)], time, .double) }
  open func double3Value(atTime time: TimeInterval) -> SIMD3<Double> { let r = rows(time, [.zero]); return SIMD3(Double(r[0].x), Double(r[0].y), Double(r[0].z)) }
  open func reset(double3Array array: [SIMD3<Double>], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4(Double($0.x), Double($0.y), Double($0.z), 0)] }, times, .double) }
  open var double3Array: [SIMD3<Double>] { all.map { let r = [$0]; return SIMD3(Double(r[0].x), Double(r[0].y), Double(r[0].z)) } }
}
open class MDLAnimatedVector4: MDLAnimatedValue, @unchecked Sendable {
  open func setFloat4(_ value: SIMD4<Float>, atTime time: TimeInterval) { set([SIMD4<Double>(value)], time, .float) }
  open func float4Value(atTime time: TimeInterval) -> SIMD4<Float> { let r = rows(time, [.zero]); return SIMD4<Float>(r[0]) }
  open func reset(float4Array array: [SIMD4<Float>], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4<Double>($0)] }, times, .float) }
  open var float4Array: [SIMD4<Float>] { all.map { let r = [$0]; return SIMD4<Float>(r[0]) } }
  open func setDouble4(_ value: SIMD4<Double>, atTime time: TimeInterval) { set([SIMD4<Double>(value)], time, .double) }
  open func double4Value(atTime time: TimeInterval) -> SIMD4<Double> { let r = rows(time, [.zero]); return SIMD4<Double>(r[0]) }
  open func reset(double4Array array: [SIMD4<Double>], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4<Double>($0)] }, times, .double) }
  open var double4Array: [SIMD4<Double>] { all.map { let r = [$0]; return SIMD4<Double>(r[0]) } }
}
open class MDLAnimatedQuaternion: MDLAnimatedValue, @unchecked Sendable {
  override var isTurn: Bool { true }
  open func setFloatQuaternion(_ value: simd_quatf, atTime time: TimeInterval) { set([SIMD4<Double>(value.vector)], time, .float) }
  open func floatQuaternionValue(atTime time: TimeInterval) -> simd_quatf { let r = rows(time, [SIMD4(0, 0, 0, 1)]); return simd_quatf(vector: SIMD4<Float>(r[0])) }
  open func reset(floatQuaternionArray array: [simd_quatf], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4<Double>($0.vector)] }, times, .float) }
  open var floatQuaternionArray: [simd_quatf] { all.map { let r = [$0]; return simd_quatf(vector: SIMD4<Float>(r[0])) } }
  open func setDoubleQuaternion(_ value: simd_quatd, atTime time: TimeInterval) { set([SIMD4<Double>(value.vector)], time, .double) }
  open func doubleQuaternionValue(atTime time: TimeInterval) -> simd_quatd { let r = rows(time, [SIMD4(0, 0, 0, 1)]); return simd_quatd(vector: SIMD4<Double>(r[0])) }
  open func reset(doubleQuaternionArray array: [simd_quatd], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4<Double>($0.vector)] }, times, .double) }
  open var doubleQuaternionArray: [simd_quatd] { all.map { let r = [$0]; return simd_quatd(vector: SIMD4<Double>(r[0])) } }
  open func setFloat4(_ value: vector_float4, atTime time: TimeInterval) { set([SIMD4<Double>(value)], time, .float) }
  open func setDouble4(_ value: vector_double4, atTime time: TimeInterval) { set([value], time, .double) }
  open func float4Value(atTime time: TimeInterval) -> vector_float4 { floatQuaternionValue(atTime: time).vector }
  open func double4Value(atTime time: TimeInterval) -> vector_double4 { doubleQuaternionValue(atTime: time).vector }
  open func reset(float4Array array: [SIMD4<Float>], atTimes times: [TimeInterval]) { reset(array.map { SIMD4<Double>($0) }, times, .float) }
  open func reset(double4Array array: [SIMD4<Double>], atTimes times: [TimeInterval]) { reset(array, times, .double) }
}
open class MDLAnimatedMatrix4x4: MDLAnimatedValue, @unchecked Sendable {
  open func setFloat4x4(_ value: simd_float4x4, atTime time: TimeInterval) { set([SIMD4<Double>(value.columns.0), SIMD4<Double>(value.columns.1), SIMD4<Double>(value.columns.2), SIMD4<Double>(value.columns.3)], time, .float) }
  open func float4x4Value(atTime time: TimeInterval) -> simd_float4x4 { let r = rows(time, [SIMD4(1, 0, 0, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, 1, 0), SIMD4(0, 0, 0, 1)]); return simd_float4x4(SIMD4<Float>(r[0]), SIMD4<Float>(r[1]), SIMD4<Float>(r[2]), SIMD4<Float>(r[3])) }
  open func reset(float4x4Array array: [simd_float4x4], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4<Double>($0.columns.0), SIMD4<Double>($0.columns.1), SIMD4<Double>($0.columns.2), SIMD4<Double>($0.columns.3)] }, times, .float) }
  open var float4x4Array: [simd_float4x4] { keys.map { let r = $0.rows; return simd_float4x4(SIMD4<Float>(r[0]), SIMD4<Float>(r[1]), SIMD4<Float>(r[2]), SIMD4<Float>(r[3])) } }
  open func setDouble4x4(_ value: simd_double4x4, atTime time: TimeInterval) { set([SIMD4<Double>(value.columns.0), SIMD4<Double>(value.columns.1), SIMD4<Double>(value.columns.2), SIMD4<Double>(value.columns.3)], time, .double) }
  open func double4x4Value(atTime time: TimeInterval) -> simd_double4x4 { let r = rows(time, [SIMD4(1, 0, 0, 0), SIMD4(0, 1, 0, 0), SIMD4(0, 0, 1, 0), SIMD4(0, 0, 0, 1)]); return simd_double4x4(SIMD4<Double>(r[0]), SIMD4<Double>(r[1]), SIMD4<Double>(r[2]), SIMD4<Double>(r[3])) }
  open func reset(double4x4Array array: [simd_double4x4], atTimes times: [TimeInterval]) { reset(array.flatMap { [SIMD4<Double>($0.columns.0), SIMD4<Double>($0.columns.1), SIMD4<Double>($0.columns.2), SIMD4<Double>($0.columns.3)] }, times, .double) }
  open var double4x4Array: [simd_double4x4] { keys.map { let r = $0.rows; return simd_double4x4(SIMD4<Double>(r[0]), SIMD4<Double>(r[1]), SIMD4<Double>(r[2]), SIMD4<Double>(r[3])) } }
}
open class MDLAnimatedScalarArray: MDLAnimatedValue, @unchecked Sendable {
  open private(set) var elementCount = 0
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open override func copy(with zone: NSZone? = nil) -> Any { let c = super.copy(with: zone) as! Self; c.elementCount = elementCount; return c }
  open func set(floatArray array: [Float], atTime time: TimeInterval) { if elementCount == 0 { elementCount = array.count }; set(array.flatMap { [SIMD4(Double($0), 0, 0, 0)] }, time, .float) }
  open func floatArray(atTime time: TimeInterval) -> [Float] { rows(time, Array(repeating: .zero, count: elementCount)).map { let r = [$0]; return Float(r[0].x) } }
  open func reset(floatArray array: [Float], atTimes times: [TimeInterval]) { if elementCount == 0, !times.isEmpty { elementCount = array.count / times.count }; reset(array.flatMap { [SIMD4(Double($0), 0, 0, 0)] }, times, .float) }
  open var floatArray: [Float] { all.map { let r = [$0]; return Float(r[0].x) } }
  open func set(doubleArray array: [Double], atTime time: TimeInterval) { if elementCount == 0 { elementCount = array.count }; set(array.flatMap { [SIMD4(Double($0), 0, 0, 0)] }, time, .double) }
  open func doubleArray(atTime time: TimeInterval) -> [Double] { rows(time, Array(repeating: .zero, count: elementCount)).map { let r = [$0]; return Double(r[0].x) } }
  open func reset(doubleArray array: [Double], atTimes times: [TimeInterval]) { if elementCount == 0, !times.isEmpty { elementCount = array.count / times.count }; reset(array.flatMap { [SIMD4(Double($0), 0, 0, 0)] }, times, .double) }
  open var doubleArray: [Double] { all.map { let r = [$0]; return Double(r[0].x) } }
}
open class MDLAnimatedVector3Array: MDLAnimatedValue, @unchecked Sendable {
  open private(set) var elementCount = 0
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open override func copy(with zone: NSZone? = nil) -> Any { let c = super.copy(with: zone) as! Self; c.elementCount = elementCount; return c }
  open func set(float3Array array: [SIMD3<Float>], atTime time: TimeInterval) { if elementCount == 0 { elementCount = array.count }; set(array.flatMap { [SIMD4(Double($0.x), Double($0.y), Double($0.z), 0)] }, time, .float) }
  open func float3Array(atTime time: TimeInterval) -> [SIMD3<Float>] { rows(time, Array(repeating: .zero, count: elementCount)).map { let r = [$0]; return SIMD3(Float(r[0].x), Float(r[0].y), Float(r[0].z)) } }
  open func reset(float3Array array: [SIMD3<Float>], atTimes times: [TimeInterval]) { if elementCount == 0, !times.isEmpty { elementCount = array.count / times.count }; reset(array.flatMap { [SIMD4(Double($0.x), Double($0.y), Double($0.z), 0)] }, times, .float) }
  open var float3Array: [SIMD3<Float>] { all.map { let r = [$0]; return SIMD3(Float(r[0].x), Float(r[0].y), Float(r[0].z)) } }
  open func set(double3Array array: [SIMD3<Double>], atTime time: TimeInterval) { if elementCount == 0 { elementCount = array.count }; set(array.flatMap { [SIMD4(Double($0.x), Double($0.y), Double($0.z), 0)] }, time, .double) }
  open func double3Array(atTime time: TimeInterval) -> [SIMD3<Double>] { rows(time, Array(repeating: .zero, count: elementCount)).map { let r = [$0]; return SIMD3(Double(r[0].x), Double(r[0].y), Double(r[0].z)) } }
  open func reset(double3Array array: [SIMD3<Double>], atTimes times: [TimeInterval]) { if elementCount == 0, !times.isEmpty { elementCount = array.count / times.count }; reset(array.flatMap { [SIMD4(Double($0.x), Double($0.y), Double($0.z), 0)] }, times, .double) }
  open var double3Array: [SIMD3<Double>] { all.map { let r = [$0]; return SIMD3(Double(r[0].x), Double(r[0].y), Double(r[0].z)) } }
}
open class MDLAnimatedQuaternionArray: MDLAnimatedValue, @unchecked Sendable {
  override var isTurn: Bool { true }
  open private(set) var elementCount = 0
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open override func copy(with zone: NSZone? = nil) -> Any { let c = super.copy(with: zone) as! Self; c.elementCount = elementCount; return c }
  open func set(floatQuaternionArray array: [simd_quatf], atTime time: TimeInterval) { if elementCount == 0 { elementCount = array.count }; set(array.flatMap { [SIMD4<Double>($0.vector)] }, time, .float) }
  open func floatQuaternionArray(atTime time: TimeInterval) -> [simd_quatf] { rows(time, Array(repeating: SIMD4(0, 0, 0, 1), count: elementCount)).map { let r = [$0]; return simd_quatf(vector: SIMD4<Float>(r[0])) } }
  open func reset(floatQuaternionArray array: [simd_quatf], atTimes times: [TimeInterval]) { if elementCount == 0, !times.isEmpty { elementCount = array.count / times.count }; reset(array.flatMap { [SIMD4<Double>($0.vector)] }, times, .float) }
  open var floatQuaternionArray: [simd_quatf] { all.map { let r = [$0]; return simd_quatf(vector: SIMD4<Float>(r[0])) } }
  open func set(doubleQuaternionArray array: [simd_quatd], atTime time: TimeInterval) { if elementCount == 0 { elementCount = array.count }; set(array.flatMap { [SIMD4<Double>($0.vector)] }, time, .double) }
  open func doubleQuaternionArray(atTime time: TimeInterval) -> [simd_quatd] { rows(time, Array(repeating: SIMD4(0, 0, 0, 1), count: elementCount)).map { let r = [$0]; return simd_quatd(vector: SIMD4<Double>(r[0])) } }
  open func reset(doubleQuaternionArray array: [simd_quatd], atTimes times: [TimeInterval]) { if elementCount == 0, !times.isEmpty { elementCount = array.count / times.count }; reset(array.flatMap { [SIMD4<Double>($0.vector)] }, times, .double) }
  open var doubleQuaternionArray: [simd_quatd] { all.map { let r = [$0]; return simd_quatd(vector: SIMD4<Double>(r[0])) } }
}
open class MDLMatrix4x4Array: NSObject, NSCopying, @unchecked Sendable {
  private var all: [simd_double4x4] = []
  open private(set) var elementCount = 0, precision = MDLDataPrecision.undefined
  public convenience init(elementCount: Int) { self.init(); self.elementCount = elementCount }
  open func copy(with zone: NSZone? = nil) -> Any { let c = MDLMatrix4x4Array(elementCount: elementCount); c.all = all; c.precision = precision; return c }
  open func clear() { all = [] }
  open var double4x4Array: [simd_double4x4] { get { all } set { all = newValue; elementCount = max(elementCount, newValue.count); precision = .double } }
  open var float4x4Array: [simd_float4x4] {
    get { all.map { simd_float4x4(SIMD4<Float>($0.columns.0), SIMD4<Float>($0.columns.1), SIMD4<Float>($0.columns.2), SIMD4<Float>($0.columns.3)) } }
    set { double4x4Array = newValue.map { simd_double4x4(SIMD4<Double>($0.columns.0), SIMD4<Double>($0.columns.1), SIMD4<Double>($0.columns.2), SIMD4<Double>($0.columns.3)) }; precision = .float }
  }
}

// MARK: Steps of a transform

public protocol MDLTransformOp: NSObjectProtocol {
  var name: String { get }
  func float4x4(atTime time: TimeInterval) -> matrix_float4x4
  func double4x4(atTime time: TimeInterval) -> matrix_double4x4
  func isInverseOp() -> Bool
}
/// What the kinds of steps have in common
open class _MDLStep<Value: MDLAnimatedValue>: NSObject, MDLTransformOp, @unchecked Sendable {
  public let name: String, animatedValue = Value(); let back: Bool, make: (Value, TimeInterval) -> matrix_float4x4
  init(_ name: String, _ back: Bool, _ make: @escaping (Value, TimeInterval) -> matrix_float4x4) { self.name = name; self.back = back; self.make = make }
  open func isInverseOp() -> Bool { back }
  open func float4x4(atTime time: TimeInterval) -> matrix_float4x4 { let m = make(animatedValue, time); return back ? m.inverse : m }
  open func double4x4(atTime time: TimeInterval) -> matrix_double4x4 { let m = float4x4(atTime: time); return simd_double4x4(SIMD4<Double>(m.columns.0), SIMD4<Double>(m.columns.1), SIMD4<Double>(m.columns.2), SIMD4<Double>(m.columns.3)) }
}
private func turn(_ axis: Int, _ degrees: Float) -> simd_float4x4 { var a = SIMD3<Float>.zero; a[axis] = 1; return simd_float4x4(simd_quatf(angle: degrees * .pi / 180, axis: a)) }
open class MDLTransformTranslateOp: _MDLStep<MDLAnimatedVector3>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { var m = matrix_identity_float4x4; m.columns.3 = SIMD4($0.float3Value(atTime: $1), 1); return m } } }
open class MDLTransformScaleOp: _MDLStep<MDLAnimatedVector3>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { simd_float4x4(diagonal: SIMD4($0.keys.isEmpty ? .one : $0.float3Value(atTime: $1), 1)) } } }
open class MDLTransformMatrixOp: _MDLStep<MDLAnimatedMatrix4x4>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { $0.float4x4Value(atTime: $1) } } }
open class MDLTransformOrientOp: _MDLStep<MDLAnimatedQuaternion>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { simd_float4x4($0.floatQuaternionValue(atTime: $1)) } } }
/// Angles in degrees, as in USD
open class MDLTransformRotateXOp: _MDLStep<MDLAnimatedScalar>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { turn(0, $0.floatValue(atTime: $1)) } } }
open class MDLTransformRotateYOp: _MDLStep<MDLAnimatedScalar>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { turn(1, $0.floatValue(atTime: $1)) } } }
open class MDLTransformRotateZOp: _MDLStep<MDLAnimatedScalar>, @unchecked Sendable { init(_ n: String, _ b: Bool) { super.init(n, b) { turn(2, $0.floatValue(atTime: $1)) } } }
open class MDLTransformRotateOp: _MDLStep<MDLAnimatedVector3>, @unchecked Sendable {
  init(_ n: String, _ b: Bool, _ order: MDLTransformOpRotationOrder) {
    let axes = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]][Int(order.rawValue)]
    super.init(n, b) { let v = $0.float3Value(atTime: $1); return axes.reduce(matrix_identity_float4x4) { turn($1, v[$1]) * $0 } }
  }
}
/// Steps one after another. The last one is applied to a point first.
open class MDLTransformStack: NSObject, NSCopying, MDLTransformComponent, @unchecked Sendable {
  open private(set) var transformOps: [any MDLTransformOp] = []
  open var resetsTransform = false
  private var values: [String: MDLAnimatedValue] = [:]
  public override init() {}
  open func copy(with zone: NSZone? = nil) -> Any { let c = MDLTransformStack(); c.transformOps = transformOps; c.values = values; c.resetsTransform = resetsTransform; return c }
  private func add<V, O: _MDLStep<V>>(_ op: O) -> O { transformOps.append(op); values[op.name] = op.animatedValue; return op }
  open func addTranslateOp(_ name: String, inverse: Bool) -> MDLTransformTranslateOp { add(.init(name, inverse)) }
  open func addScaleOp(_ name: String, inverse: Bool) -> MDLTransformScaleOp { add(.init(name, inverse)) }
  open func addMatrixOp(_ name: String, inverse: Bool) -> MDLTransformMatrixOp { add(.init(name, inverse)) }
  open func addOrientOp(_ name: String, inverse: Bool) -> MDLTransformOrientOp { add(.init(name, inverse)) }
  open func addRotateOp(_ name: String, order: MDLTransformOpRotationOrder, inverse: Bool) -> MDLTransformRotateOp { add(.init(name, inverse, order)) }
  open func addRotateXOp(_ name: String, inverse: Bool) -> MDLTransformRotateXOp { add(.init(name, inverse)) }
  open func addRotateYOp(_ name: String, inverse: Bool) -> MDLTransformRotateYOp { add(.init(name, inverse)) }
  open func addRotateZOp(_ name: String, inverse: Bool) -> MDLTransformRotateZOp { add(.init(name, inverse)) }
  open func animatedValue(withName name: String) -> MDLAnimatedValue { values[name] ?? MDLAnimatedValue() }
  open func count() -> Int { transformOps.count }
  private var times: [TimeInterval] { Array(Set(values.values.flatMap(\.times))).sorted() }
  open var keyTimes: [NSNumber] { times.map { NSNumber(value: $0) } }
  open var minimumTime: TimeInterval { times.first ?? 0 }
  open var maximumTime: TimeInterval { times.last ?? 0 }
  open func float4x4(atTime time: TimeInterval) -> matrix_float4x4 { transformOps.reduce(matrix_identity_float4x4) { $0 * $1.float4x4(atTime: time) } }
  open func double4x4(atTime time: TimeInterval) -> matrix_double4x4 { transformOps.reduce(matrix_identity_double4x4) { $0 * $1.double4x4(atTime: time) } }
  open func localTransform(atTime time: TimeInterval) -> matrix_float4x4 { float4x4(atTime: time) }
  /// Setting a matrix takes the place of every step.
  open var matrix: matrix_float4x4 { get { float4x4(atTime: minimumTime) } set { setLocalTransform(newValue) } }
  open func setLocalTransform(_ m: matrix_float4x4) { transformOps = []; values = [:]; addMatrixOp("matrix", inverse: false).animatedValue.setFloat4x4(m, atTime: 0) }
  open func setLocalTransform(_ m: matrix_float4x4, forTime time: TimeInterval) {
    if transformOps.count != 1 || !(transformOps[0] is MDLTransformMatrixOp) { setLocalTransform(m); return }; (transformOps[0] as! MDLTransformMatrixOp).animatedValue.setFloat4x4(m, atTime: time)
  }
}

// MARK: Bones

public protocol MDLJointAnimation: NSObjectProtocol {}
open class MDLPackedJointAnimation: MDLObject, MDLJointAnimation, NSCopying, @unchecked Sendable {
  public let jointPaths: [String], translations: MDLAnimatedVector3Array, rotations: MDLAnimatedQuaternionArray, scales: MDLAnimatedVector3Array
  public init(name: String, jointPaths: [String]) {
    self.jointPaths = jointPaths; let n = jointPaths.count; (translations, rotations, scales) = (.init(elementCount: n), .init(elementCount: n), .init(elementCount: n)); super.init(); self.name = name
  }
  open func copy(with zone: NSZone? = nil) -> Any { let c = MDLPackedJointAnimation(name: name, jointPaths: jointPaths); c.translations.keys = translations.keys; c.rotations.keys = rotations.keys; c.scales.keys = scales.keys; return c }
}
open class MDLSkeleton: MDLObject, NSCopying, @unchecked Sendable {
  public let jointPaths: [String], jointBindTransforms: MDLMatrix4x4Array, jointRestTransforms: MDLMatrix4x4Array
  public init(name: String, jointPaths: [String]) { self.jointPaths = jointPaths; jointBindTransforms = .init(elementCount: jointPaths.count); jointRestTransforms = .init(elementCount: jointPaths.count); super.init(); self.name = name }
  open func copy(with zone: NSZone? = nil) -> Any { let c = MDLSkeleton(name: name, jointPaths: jointPaths); c.jointBindTransforms.double4x4Array = jointBindTransforms.double4x4Array; c.jointRestTransforms.double4x4Array = jointRestTransforms.double4x4Array; return c }
}
/// Ties a mesh to the bones that pull on it
open class MDLAnimationBindComponent: NSObject, MDLComponent, NSCopying, @unchecked Sendable {
  open var skeleton: MDLSkeleton?, jointAnimation: (any MDLJointAnimation)?, jointPaths: [String]?, geometryBindTransform = matrix_identity_double4x4
  public override init() {}
  open func copy(with zone: NSZone? = nil) -> Any { let c = MDLAnimationBindComponent(); (c.skeleton, c.jointAnimation, c.jointPaths, c.geometryBindTransform) = (skeleton, jointAnimation, jointPaths, geometryBindTransform); return c }
}
extension MDLObject {
  /// Apple's takes an Objective-C protocol. `MDLComponent.self` gives what was added to the object, such as its bones.
  public func componentConforming(to p: Any.Type) -> (any MDLComponent)? {
    if p == (any MDLTransformComponent).self { return transform }; if p == (any MDLObjectContainerComponent).self { return children }; return more["\(p)"] ?? (p == (any MDLComponent).self ? more.values.first : nil)
  }
  public func setComponent(_ c: any MDLComponent, for p: Any.Type) {
    if p == (any MDLTransformComponent).self { transform = c as? any MDLTransformComponent } else if p == (any MDLObjectContainerComponent).self, let all = c as? any MDLObjectContainerComponent { children = all } else { more["\(p)"] = c }
  }
  public subscript(p: Any.Type) -> (any MDLComponent)? { get { componentConforming(to: p) } set { if let newValue { setComponent(newValue, for: p) } } }
}
