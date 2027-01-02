import Foundation

// Arrays with several dimensions whose numbers have a Swift type. The numbers always lie next to each other, the last dimension first.

public protocol MLShapedArrayScalar: Codable, Hashable, Sendable { static var multiArrayDataType: MLMultiArrayDataType { get } }
extension Double: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .double } }
extension Float: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .float32 } }
extension Float16: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .float16 } }
extension Int32: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .int32 } }
extension Int8: MLShapedArrayScalar { public static var multiArrayDataType: MLMultiArrayDataType { .int8 } }

public protocol MLShapedArrayRangeExpression { func relative(toShapedArrayAxis range: Range<Int>) -> Range<Int> }
extension Range: MLShapedArrayRangeExpression where Bound == Int { public func relative(toShapedArrayAxis range: Range<Int>) -> Range<Int> { self } }
extension ClosedRange: MLShapedArrayRangeExpression where Bound == Int { public func relative(toShapedArrayAxis range: Range<Int>) -> Range<Int> { lowerBound..<upperBound + 1 } }
extension PartialRangeFrom: MLShapedArrayRangeExpression where Bound == Int { public func relative(toShapedArrayAxis range: Range<Int>) -> Range<Int> { lowerBound..<range.upperBound } }
extension PartialRangeUpTo: MLShapedArrayRangeExpression where Bound == Int { public func relative(toShapedArrayAxis range: Range<Int>) -> Range<Int> { range.lowerBound..<upperBound } }
extension PartialRangeThrough: MLShapedArrayRangeExpression where Bound == Int { public func relative(toShapedArrayAxis range: Range<Int>) -> Range<Int> { range.lowerBound..<upperBound + 1 } }

/// How far apart two numbers are that follow each other in each dimension.
func denseSteps(_ shape: [Int]) -> [Int] { var step = 1; return shape.reversed().map { size in defer { step *= size }; return step }.reversed() }

public protocol MLShapedArrayProtocol<Scalar>: Equatable, MutableCollection, RandomAccessCollection, CustomStringConvertible where Index == Int, Element == MLShapedArraySlice<Scalar> {
  associatedtype Scalar: MLShapedArrayScalar
  init(scalars: [Scalar], shape: [Int])
  var shape: [Int] { get }
  var scalars: [Scalar] { get set }
}
extension MLShapedArrayProtocol {
  public init(scalars: some Sequence<Scalar>, shape: [Int]) { self.init(scalars: Array(scalars), shape: shape) }
  public init(repeating value: Scalar, shape: [Int]) { self.init(scalars: [Scalar](repeating: value, count: shape.reduce(1, *)), shape: shape) }
  public init(scalar: Scalar) { self.init(scalars: [scalar], shape: []) }
  public init(_ other: some MLShapedArrayProtocol<Scalar>) { self.init(scalars: other.scalars, shape: other.shape) }
  public init(data: Data, shape: [Int]) { self.init(data: data, shape: shape, strides: denseSteps(shape)) }
  public init(data: Data, shape: [Int], strides: [Int]) { self = data.withUnsafeBytes { Self(copying: $0, shape, strides) } }
  public init(bytesNoCopy bytes: UnsafeRawPointer, shape: [Int], deallocator: Data.Deallocator) { self.init(bytesNoCopy: bytes, shape: shape, strides: denseSteps(shape), deallocator: deallocator) }
  /// The numbers are copied, and the memory is given back at once.
  public init(bytesNoCopy bytes: UnsafeRawPointer, shape: [Int], strides: [Int], deallocator: Data.Deallocator) {
    let count = shape.contains(0) ? 0 : zip(shape, strides).reduce(1) { $0 + ($1.0 - 1) * $1.1 }
    self.init(copying: UnsafeRawBufferPointer(start: bytes, count: count * MemoryLayout<Scalar>.stride), shape, strides)
    _ = Data(bytesNoCopy: UnsafeMutableRawPointer(mutating: bytes), count: Swift.max(count * MemoryLayout<Scalar>.stride, 1), deallocator: deallocator)
  }
  public init(unsafeUninitializedShape shape: [Int], initializingWith body: (inout UnsafeMutableBufferPointer<Scalar>, [Int]) throws -> Void) rethrows {
    let count = shape.reduce(1, *)
    self.init(scalars: try [Scalar](unsafeUninitializedCapacity: count) { try body(&$0, denseSteps(shape)); $1 = count }, shape: shape)
  }
  /// Numbers of another kind are converted.
  public init(_ array: MLMultiArray) {
    let shape = array.shape.map(\.intValue), steps = array.strides.map(\.intValue)
    self = array.withUnsafeBytes { bytes in
      func converted<From>(_ type: From.Type, _ convert: (From) -> Scalar) -> Self { Self(scalars: placesInOrder(shape, steps).map { convert(bytes.loadUnaligned(fromByteOffset: $0 * MemoryLayout<From>.stride, as: From.self)) }, shape: shape) }
      switch array.dataType {
      case Scalar.multiArrayDataType: return Self(copying: bytes, shape, steps)
      case .double: return converted(Double.self) { scalarFrom($0) }
      case .float32: return converted(Float.self) { scalarFrom(Double($0)) }
      case .float16: return converted(Float16.self) { scalarFrom(Double($0)) }
      case .int32: return converted(Int32.self) { scalarFrom(Double($0)) }
      case .int8: return converted(Int8.self) { scalarFrom(Double($0)) }
      }
    }
  }
  public init(converting array: MLMultiArray) { self.init(array) }
  public init(concatenating arrays: some Sequence<any MLShapedArrayProtocol<Scalar>>, alongAxis axis: Int) {
    let all = arrays.map { (scalars: $0.scalars, shape: $0.shape) }
    guard var shape = all.first?.shape else { self.init(scalars: [], shape: [0]); return }
    shape[axis] = all.reduce(0) { $0 + $1.shape[axis] }
    var result: [Scalar] = []
    result.reserveCapacity(shape.reduce(1, *))
    let inner = shape[(axis + 1)...].reduce(1, *)
    for row in 0..<shape[..<axis].reduce(1, *) { for one in all { let n = one.shape[axis] * inner; result += one.scalars[row * n..<(row + 1) * n] } }
    self.init(scalars: result, shape: shape)
  }
  init(copying bytes: UnsafeRawBufferPointer, _ shape: [Int], _ steps: [Int]) {
    self.init(scalars: placesInOrder(shape, steps).map { bytes.loadUnaligned(fromByteOffset: $0 * MemoryLayout<Scalar>.stride, as: Scalar.self) }, shape: shape)
  }

  public var strides: [Int] { denseSteps(shape) }
  public var isScalar: Bool { shape.isEmpty }
  public var scalarCount: Int { scalars.count }
  public var scalar: Scalar? { get { isScalar ? scalars.first : nil } set { if isScalar, let newValue { scalars[0] = newValue } } }
  public var startIndex: Int { 0 }
  public var endIndex: Int { shape.first ?? 0 }
  public var count: Int { endIndex }
  public subscript(index: Int) -> MLShapedArraySlice<Scalar> {
    get { let n = shape[1...].reduce(1, *); return .init(scalars: Array(scalars[index * n..<(index + 1) * n]), shape: Array(shape[1...])) }
    set { let n = shape[1...].reduce(1, *); precondition(newValue.scalars.count == n, "The shapes differ"); scalars.replaceSubrange(index * n..<(index + 1) * n, with: newValue.scalars) }
  }
  public subscript(scalarAt indices: Int...) -> Scalar { get { self[scalarAt: indices] } set { self[scalarAt: indices] = newValue } }
  public subscript(scalarAt indices: some Collection<Int>) -> Scalar { get { scalars[place(Array(indices))] } set { scalars[place(Array(indices))] = newValue } }
  private func place(_ key: [Int]) -> Int {
    precondition(key.count == shape.count && zip(key, shape).allSatisfy { (0..<$1).contains($0) }, "\(key) is outside the array of \(shape)")
    return zip(key, strides).reduce(0) { $0 + $1.0 * $1.1 }
  }
  public subscript(ranges: any MLShapedArrayRangeExpression...) -> MLShapedArraySlice<Scalar> {
    get { let (places, shape) = part(ranges); return .init(scalars: places.map { scalars[$0] }, shape: shape) }
    set { let (places, shape) = part(ranges); precondition(newValue.shape == shape, "The shapes differ"); for (from, to) in places.enumerated() { scalars[to] = newValue.scalars[from] } }
  }
  private func part(_ ranges: [any MLShapedArrayRangeExpression]) -> ([Int], [Int]) {
    let all = shape.indices.map { $0 < ranges.count ? ranges[$0].relative(toShapedArrayAxis: 0..<shape[$0]) : 0..<shape[$0] }, size = all.map(\.count)
    precondition(ranges.count <= shape.count && zip(all, shape).allSatisfy { $0.lowerBound >= 0 && $0.upperBound <= $1 }, "\(all) is outside the array of \(shape)")
    let start = zip(all, strides).reduce(0) { $0 + $1.0.lowerBound * $1.1 }
    return (placesInOrder(size, strides).map { $0 + start }, size)
  }
  public func reshaped(to shape: [Int]) -> Self { precondition(shape.reduce(1, *) == scalars.count, "The shapes differ"); return Self(scalars: scalars, shape: shape) }
  public func withUnsafeShapedBufferPointer<R>(_ body: (UnsafeBufferPointer<Scalar>, [Int], [Int]) throws -> R) rethrows -> R { try scalars.withUnsafeBufferPointer { try body($0, shape, strides) } }
  public mutating func withUnsafeMutableShapedBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Scalar>, [Int], [Int]) throws -> R) rethrows -> R {
    let (shape, strides) = (shape, strides)
    return try scalars.withUnsafeMutableBufferPointer { try body(&$0, shape, strides) }
  }
  public var description: String {
    func words(_ from: Int, _ axis: Int, _ steps: [Int]) -> String { axis == shape.count ? "\(scalars[from])" : "[" + (0..<shape[axis]).map { words(from + $0 * steps[axis], axis + 1, steps) }.joined(separator: ", ") + "]" }
    return words(0, 0, strides)
  }
}
private func scalarFrom<To: MLShapedArrayScalar>(_ value: Double) -> To {
  switch To.self {
  case is Double.Type: value as! To
  case is Float.Type: Float(value) as! To
  case is Float16.Type: Float16(value) as! To
  case is Int32.Type: Int32(value) as! To
  default: Int8(value) as! To
  }
}
/// Where the numbers of an array are, in reading order.
func placesInOrder(_ shape: [Int], _ steps: [Int]) -> [Int] {
  var places = [0]
  for (size, step) in zip(shape, steps) { places = places.flatMap { from in (0..<size).map { from + $0 * step } } }
  return places
}

public struct MLShapedArray<Scalar: MLShapedArrayScalar>: MLShapedArrayProtocol, Hashable, Codable, Sendable {
  public private(set) var shape: [Int]
  public var scalars: [Scalar] { didSet { precondition(scalars.count == oldValue.count, "The number of scalars can't change") } }
  public init(scalars: [Scalar], shape: [Int]) {
    precondition(scalars.count == shape.reduce(1, *), "\(scalars.count) numbers don't fill the shape \(shape)")
    (self.scalars, self.shape) = (scalars, shape)
  }
}
public struct MLShapedArraySlice<Scalar: MLShapedArrayScalar>: MLShapedArrayProtocol, Hashable, Codable, Sendable {
  public private(set) var shape: [Int]
  public var scalars: [Scalar] { didSet { precondition(scalars.count == oldValue.count, "The number of scalars can't change") } }
  public init(scalars: [Scalar], shape: [Int]) {
    precondition(scalars.count == shape.reduce(1, *), "\(scalars.count) numbers don't fill the shape \(shape)")
    (self.scalars, self.shape) = (scalars, shape)
  }
}
extension MLMultiArray {
  public convenience init<Array: MLShapedArrayProtocol>(_ array: Array) {
    // An array of Core ML has at least one dimension.
    try! self.init(shape: (array.isScalar ? [1] : array.shape).map { NSNumber(value: $0) }, dataType: Array.Scalar.multiArrayDataType)
    array.scalars.withUnsafeBytes { from in withUnsafeMutableBytes { to, _ in to.copyMemory(from: from) } }
  }
}
extension MLMultiArray {
  public func withUnsafeBufferPointer<S, R>(ofType type: S.Type, _ body: (UnsafeBufferPointer<S>) throws -> R) rethrows -> R { try withUnsafeBytes { try body($0.bindMemory(to: S.self)) } }
  public func withUnsafeMutableBufferPointer<S, R>(ofType type: S.Type, _ body: (UnsafeMutableBufferPointer<S>, [Int]) throws -> R) rethrows -> R { try withUnsafeMutableBytes { try body($0.bindMemory(to: S.self), $1) } }
}
extension MLFeatureValue {
  public convenience init(shapedArray: MLShapedArray<some MLShapedArrayScalar>) { self.init(multiArray: MLMultiArray(shapedArray)) }
  public func shapedArrayValue<Scalar: MLShapedArrayScalar>(of type: Scalar.Type) -> MLShapedArray<Scalar>? { multiArrayValue.map { MLShapedArray($0) } }
}

// MARK: Models with tensors
extension MLModel {
  public func prediction(from inputs: [String: MLTensor]) async throws -> [String: MLTensor] { try await tensors(inputs, [:]) }
  private func tensors(_ inputs: [String: MLTensor], _ memories: Runner.Memories) async throws -> [String: MLTensor] {
    var given: [String: Any] = [:]
    for (name, tensor) in inputs { given[name] = MLFeatureValue(multiArray: await tensor._multiArray()) }
    let out = try run(MLDictionaryFeatureProvider(dictionary: given), memories)
    var result: [String: MLTensor] = [:]
    for name in out.featureNames { if let array = out.featureValue(for: name)?.multiArrayValue { result[name] = array.dataType == .int32 ? MLTensor(MLShapedArray<Int32>(array)) : MLTensor(MLShapedArray<Float>(converting: array)) } }
    return result
  }
  public func prediction(from inputs: [String: MLTensor], using state: MLState) async throws -> [String: MLTensor] { try await tensors(inputs, state.memories) }
}
extension MLTensor {
  func _multiArray() async -> MLMultiArray {
    scalarType == Int32.self ? MLMultiArray(await shapedArray(of: Int32.self)) : MLMultiArray(await shapedArray(of: Float.self))
  }
}
