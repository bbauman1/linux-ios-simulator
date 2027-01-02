import Dispatch
import Foundation

// MLTensor, worked out on the CPU at once. Apple's runs later, on what the compute policy allows, with the same results up to rounding.

public protocol MLTensorScalar: Sendable {
  static var _isFloating: Bool { get }
  static func _from(_ value: Double) -> Self
  static func _from(_ value: Int) -> Self
  var _double: Double { get }
  var _int: Int { get }
}
extension MLTensorScalar where Self: BinaryFloatingPoint {
  public static var _isFloating: Bool { true }
  public static func _from(_ value: Double) -> Self { Self(value) }
  public static func _from(_ value: Int) -> Self { Self(value) }
  public var _double: Double { Double(self) }
  public var _int: Int { isNaN ? 0 : Int(Swift.max(-9e18, Swift.min(9e18, Double(self)))) }
}
extension MLTensorScalar where Self: FixedWidthInteger {
  public static var _isFloating: Bool { false }
  public static func _from(_ value: Double) -> Self { value.isNaN ? 0 : Self(clamping: Int(Swift.max(-9e18, Swift.min(9e18, value)))) }
  public static func _from(_ value: Int) -> Self { Self(truncatingIfNeeded: value) }
  public var _double: Double { Double(self) }
  public var _int: Int { Int(self) }
}
extension Double { fileprivate var _int: Int { isNaN ? 0 : Int(Swift.max(-9e18, Swift.min(9e18, self))) } }
extension Float: MLTensorScalar {}
extension Float16: MLTensorScalar {}
extension Int8: MLTensorScalar {}
extension Int16: MLTensorScalar {}
extension Int32: MLTensorScalar {}
extension UInt8: MLTensorScalar {}
extension UInt16: MLTensorScalar {}
extension UInt32: MLTensorScalar {}
extension Bool: MLTensorScalar {
  public static var _isFloating: Bool { false }
  public static func _from(_ value: Double) -> Bool { value != 0 }
  public static func _from(_ value: Int) -> Bool { value != 0 }
  public var _double: Double { self ? 1 : 0 }
  public var _int: Int { self ? 1 : 0 }
}

/// Numbers in any number of dimensions.
public struct MLTensor: Sendable, CustomStringConvertible, CustomReflectable {
  /// Every kind of floating point number is kept as Float, and every whole number and Bool as Int, in the range of its own type.
  enum Values: Sendable { case floats([Float]), ints([Int]) }
  let values: Values
  public let shape: [Int], scalarType: any MLTensorScalar.Type

  public var rank: Int { shape.count }
  public var isScalar: Bool { shape.isEmpty }
  public var scalarCount: Int { shape.reduce(1, *) }
  public enum ResizeMethod: Sendable { case nearestNeighbor, bilinear(alignCorners: Bool) }
  public enum PaddingMode: Sendable { case constant(Float), reflection, symmetric }

  init(_ shape: [Int], floats: [Float], _ type: any MLTensorScalar.Type = Float.self) {
    precondition(floats.count == shape.reduce(1, *), "\(floats.count) numbers don't fill the shape \(shape)")
    (self.shape, scalarType) = (shape, type)
    if !type._isFloating { values = .ints(floats.map { type._from(Double($0))._int }) } else { values = .floats(type == Float16.self ? floats.map { Float(Float16($0)) } : floats) }
  }
  init(_ shape: [Int], ints: [Int], _ type: any MLTensorScalar.Type) {
    precondition(ints.count == shape.reduce(1, *), "\(ints.count) numbers don't fill the shape \(shape)")
    (self.shape, scalarType) = (shape, type)
    if type._isFloating { values = .floats(ints.map { Float(type._from($0)._double) }) } else { values = .ints(type == Bool.self ? ints.map { $0 == 0 ? 0 : 1 } : ints.map { type._from($0)._int }) }
  }
  private init<Scalar: MLTensorScalar>(_ shape: [Int], _ scalars: some Sequence<Scalar>) {
    if Scalar._isFloating { self.init(shape, floats: scalars.map { ($0 as? Float) ?? Float($0._double) }, Scalar.self) } else { self.init(shape, ints: scalars.map(\._int), Scalar.self) }
  }
  private init(_ shape: [Int], values: Values, _ type: any MLTensorScalar.Type) { (self.shape, self.values, scalarType) = (shape, values, type) }

  // MARK: Making tensors
  public init(_ scalar: Float) { self.init([], floats: [scalar]) }
  @_disfavoredOverload public init<Scalar: MLTensorScalar>(_ scalar: Scalar) { self.init([], CollectionOfOne(scalar)) }
  public init(_ scalars: some Collection<Float>) { self.init([scalars.count], scalars) }
  @_disfavoredOverload public init<Scalar: MLTensorScalar>(_ scalars: some Collection<Scalar>) { self.init([scalars.count], scalars) }
  public init<Scalar: MLTensorScalar>(_ scalars: some Collection<Scalar>, scalarType: Scalar.Type) { self.init([scalars.count], scalars) }
  public init(shape: [Int], scalars: some Collection<Float>) { self.init(shape, scalars) }
  @_disfavoredOverload public init<Scalar: MLTensorScalar>(shape: [Int], scalars: some Collection<Scalar>) { self.init(shape, scalars) }
  public init<Scalar: MLTensorScalar>(shape: [Int], scalars: some Collection<Scalar>, scalarType: Scalar.Type) { self.init(shape, scalars) }
  public init(shape: [Int], data: Data, scalarType: any MLTensorScalar.Type) {
    func read<Scalar: MLTensorScalar>(_ type: Scalar.Type) -> Self {
      let count = shape.reduce(1, *), size = MemoryLayout<Scalar>.stride
      precondition(data.count >= count * size, "\(data.count) bytes don't fill the shape \(shape)")
      return data.withUnsafeBytes { bytes in Self(shape, (0..<count).lazy.map { type == Bool.self ? type._from(Int(bytes[$0])) : bytes.loadUnaligned(fromByteOffset: $0 * size, as: Scalar.self) }) }
    }
    self = read(scalarType)
  }
  public init(bytesNoCopy bytes: UnsafeRawBufferPointer, shape: [Int], scalarType: any MLTensorScalar.Type, deallocator: Data.Deallocator) {
    self.init(shape: shape, data: Data(bytesNoCopy: UnsafeMutableRawPointer(mutating: bytes.baseAddress!), count: bytes.count, deallocator: deallocator), scalarType: scalarType)
  }
  public init(unsafeUninitializedShape shape: [Int], scalarType: any MLTensorScalar.Type, initializingWith body: (UnsafeMutableRawBufferPointer) throws -> Void) rethrows {
    func size<Scalar: MLTensorScalar>(_ type: Scalar.Type) -> Int { MemoryLayout<Scalar>.stride }
    var data = Data(count: shape.reduce(1, *) * size(scalarType))
    try data.withUnsafeMutableBytes { try body($0) }
    self.init(shape: shape, data: data, scalarType: scalarType)
  }
  public init<Scalar: MLShapedArrayScalar & MLTensorScalar>(_ array: MLShapedArray<Scalar>) { self.init(array.shape, array.scalars) }
  public init(repeating value: Float, shape: [Int]) { self.init(shape, floats: [Float](repeating: value, count: shape.reduce(1, *))) }
  @_disfavoredOverload public init<Scalar: MLTensorScalar>(repeating value: Scalar, shape: [Int]) { self.init(shape, repeatElement(value, count: shape.reduce(1, *))) }
  public init<Scalar: MLTensorScalar>(repeating value: Scalar, shape: [Int], scalarType: Scalar.Type) { self.init(shape, repeatElement(value, count: shape.reduce(1, *))) }
  public init(zeros shape: [Int], scalarType: any MLTensorScalar.Type = Float.self) { self.init(shape, ints: [Int](repeating: 0, count: shape.reduce(1, *)), scalarType) }
  public init(ones shape: [Int], scalarType: any MLTensorScalar.Type = Float.self) { self.init(shape, ints: [Int](repeating: 1, count: shape.reduce(1, *)), scalarType) }
  public init(rangeFrom start: Float, to end: Float, by step: Float.Stride) { self.init(Array(stride(from: start, to: end, by: step))) }
  @_disfavoredOverload public init<Scalar: MLTensorScalar & Strideable>(rangeFrom start: Scalar, to end: Scalar, by step: Scalar.Stride) { self.init(Array(stride(from: start, to: end, by: step)), scalarType: Scalar.self) }
  public init<Scalar: MLTensorScalar & Strideable>(rangeFrom start: Scalar, to end: Scalar, by step: Scalar.Stride, scalarType: Scalar.Type) { self.init(Array(stride(from: start, to: end, by: step)), scalarType: scalarType) }
  public init(linearSpaceFrom start: Float, through end: Float, count: Int) { self.init(linearSpaceFrom: start, through: end, count: count, scalarType: Float.self) }
  public init<Scalar: MLTensorScalar>(linearSpaceFrom start: Scalar, through end: Scalar, count: Int, scalarType: Scalar.Type) {
    let step = count > 1 ? (end._double - start._double) / Double(count - 1) : 0
    self.init([count], (0..<count).map { Scalar._from(start._double + Double($0) * step) })
  }
  public init(randomNormal shape: [Int], mean: Float = 0, standardDeviation: Float = 1, seed: UInt64? = nil) { self.init(randomNormal: shape, mean: mean, standardDeviation: standardDeviation, seed: seed, scalarType: Float.self) }
  public init<Scalar: MLTensorScalar>(randomNormal shape: [Int], mean: Scalar, standardDeviation: Scalar, seed: UInt64? = nil, scalarType: Scalar.Type) {
    var dice = Dice(seed)
    self.init(shape, (0..<shape.reduce(1, *)).map { _ in
      Scalar._from(mean._double + standardDeviation._double * (-2 * Foundation.log(1 - dice.unit())).squareRoot() * Foundation.cos(2 * .pi * dice.unit()))
    })
  }
  public init(randomUniform shape: [Int], in range: Range<Float> = 0..<1, seed: UInt64? = nil) { self.init(randomUniform: shape, in: range, seed: seed, scalarType: Float.self) }
  public init<Scalar: MLTensorScalar & Comparable>(randomUniform shape: [Int], in range: Range<Scalar>, seed: UInt64? = nil, scalarType: Scalar.Type) {
    var dice = Dice(seed)
    self.init(shape, (0..<shape.reduce(1, *)).map { _ in Scalar._from(range.lowerBound._double + dice.unit() * (range.upperBound._double - range.lowerBound._double)) })
  }
  private struct Dice {
    var state: UInt64
    init(_ seed: UInt64?) { state = seed ?? .random(in: 0 ... .max) }
    mutating func unit() -> Double {  // SplitMix64
      state &+= 0x9E37_79B9_7F4A_7C15
      var z = state
      z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
      z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
      return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
    }
  }
  public init(concatenating tensors: some Collection<MLTensor>, alongAxis axis: Int = 0) {
    let all = Array(tensors)
    precondition(!all.isEmpty, "There is nothing to concatenate")
    let axis = all[0].axis(axis), type = all[0].scalarType
    precondition(all.allSatisfy { one in one.rank == all[0].rank && one.shape.indices.allSatisfy { $0 == axis || one.shape[$0] == all[0].shape[$0] } }, "The shapes \(all.map(\.shape)) don't fit together")
    var shape = all[0].shape
    shape[axis] = all.reduce(0) { $0 + $1.shape[axis] }
    let rows = shape[..<axis].reduce(1, *), inner = shape[(axis + 1)...].reduce(1, *)
    func join<T>(_ parts: [[T]]) -> [T] {
      var result: [T] = []
      result.reserveCapacity(shape.reduce(1, *))
      for row in 0..<rows { for (part, one) in zip(parts, all) { let n = one.shape[axis] * inner; result += part[row * n..<(row + 1) * n] } }
      return result
    }
    if type._isFloating { self.init(shape, floats: join(all.map(\.floats)), type) } else { self.init(shape, ints: join(all.map(\.ints)), type) }
  }
  public init(stacking tensors: some Collection<MLTensor>, alongAxis axis: Int = 0) {
    let place = axis < 0 ? axis + (tensors.first?.rank ?? 0) + 1 : axis
    self.init(concatenating: tensors.map { $0.expandingShape(at: place) }, alongAxis: place)
  }
  @_disfavoredOverload public init(_ tensors: some Collection<MLTensor>, alongAxis axis: Int = 0) { self.init(stacking: tensors, alongAxis: axis) }

  // MARK: Reading them
  var floats: [Float] { switch values { case .floats(let all): all; case .ints(let all): all.map { Float($0) } } }
  var ints: [Int] { switch values { case .ints(let all): all; case .floats(let all): all.map { $0._int } } }
  func scalars<Scalar: MLTensorScalar>(_ type: Scalar.Type) -> [Scalar] {
    switch values {
    case .floats(let all): (all as? [Scalar]) ?? all.map { type._from(Double($0)) }
    case .ints(let all): all.map { type._from($0) }
    }
  }
  public func shapedArray<Scalar: MLShapedArrayScalar & MLTensorScalar>(of type: Scalar.Type) async -> MLShapedArray<Scalar> { MLShapedArray(scalars: scalars(type), shape: shape) }
  public var description: String {
    func words(_ from: Int, _ axis: Int, _ steps: [Int]) -> String {
      if axis < rank { return "[" + (0..<shape[axis]).map { words(from + $0 * steps[axis], axis + 1, steps) }.joined(separator: ", ") + "]" }
      switch values { case .floats(let all): return "\(all[from])"; case .ints(let all): return scalarType == Bool.self ? "\(all[from] != 0)" : "\(all[from])" }
    }
    return "MLTensor(shape: \(shape), scalarType: \(scalarType), scalars: \(scalarCount > 1000 ? "…" : words(0, 0, denseSteps(shape))))"
  }
  public var customMirror: Mirror { Mirror(self, children: ["shape": shape, "scalarType": scalarType]) }

  public func cast<Scalar: MLTensorScalar>(to type: Scalar.Type) -> MLTensor { converted(type) }
  public func cast(like other: MLTensor) -> MLTensor { converted(other.scalarType) }
  private func converted(_ type: any MLTensorScalar.Type) -> MLTensor {
    if type == scalarType { return self }
    if type == Bool.self { return MLTensor(shape, ints: floats.map { $0 == 0 ? 0 : 1 }, type) }
    switch values { case .floats(let all): return MLTensor(shape, floats: all, type); case .ints(let all): return MLTensor(shape, ints: all, type) }
  }

  // MARK: Shapes
  func axis(_ axis: Int) -> Int {
    let place = axis < 0 ? axis + rank : axis
    precondition(shape.indices.contains(place), "There is no axis \(axis) in the shape \(shape)")
    return place
  }
  public func reshaped(to new: [Int]) -> MLTensor {
    var new = new
    if let open = new.firstIndex(of: -1) { new[open] = 1; new[open] = scalarCount / Swift.max(new.reduce(1, *), 1) }
    precondition(new.reduce(1, *) == scalarCount, "The shape \(shape) can't become \(new)")
    return MLTensor(new, values: values, scalarType)
  }
  public func flattened() -> MLTensor { reshaped(to: [scalarCount]) }
  public func expandingShape(at axes: Int...) -> MLTensor { expandingShape(at: axes) }
  public func expandingShape(at axes: [Int]) -> MLTensor {
    var new = shape
    for axis in axes { new.insert(1, at: axis < 0 ? axis + new.count + 1 : axis) }
    return reshaped(to: new)
  }
  public func squeezingShape() -> MLTensor { reshaped(to: shape.filter { $0 != 1 }) }
  public func squeezingShape(at axes: Int...) -> MLTensor { squeezingShape(at: axes) }
  public func squeezingShape(at axes: [Int]) -> MLTensor {
    let gone = Set(axes.map(axis))
    precondition(gone.allSatisfy { shape[$0] == 1 }, "Only axes of size 1 can go from the shape \(shape)")
    return reshaped(to: shape.indices.filter { !gone.contains($0) }.map { shape[$0] })
  }
  /// The numbers at these places.
  private func picked(_ places: [Int], _ shape: [Int]) -> MLTensor {
    switch values { case .floats(let all): MLTensor(shape, values: .floats(places.map { all[$0] }), scalarType); case .ints(let all): MLTensor(shape, values: .ints(places.map { all[$0] }), scalarType) }
  }
  public func transposed() -> MLTensor { transposed(permutation: Array(shape.indices.reversed())) }
  public func transposed(permutation: Int...) -> MLTensor { transposed(permutation: permutation) }
  public func transposed(permutation: [Int]) -> MLTensor {
    let order = permutation.map(axis), steps = denseSteps(shape)
    precondition(order.sorted() == Array(shape.indices), "\(permutation) doesn't name every axis of \(shape) once")
    let size = order.map { shape[$0] }
    return picked(placesInOrder(size, order.map { steps[$0] }), size)
  }
  public func tiled(multiples: [Int]) -> MLTensor {
    precondition(multiples.count == rank, "There are \(multiples.count) multiples for \(rank) axes")
    return multiples.indices.reduce(self) { multiples[$1] == 1 ? $0 : MLTensor(concatenating: Array(repeating: $0, count: multiples[$1]), alongAxis: $1) }
  }
  public func concatenated(with other: MLTensor, alongAxis axis: Int = 0) -> MLTensor { MLTensor(concatenating: [self, other], alongAxis: axis) }
  public func split(count: Int, alongAxis axis: Int = 0) -> [MLTensor] {
    let size = shape[self.axis(axis)]
    precondition(size % count == 0, "\(size) can't be split into \(count) equal parts")
    return split(sizes: Array(repeating: size / count, count: count), alongAxis: axis)
  }
  public func split(sizes: [Int], alongAxis axis: Int = 0) -> [MLTensor] {
    let axis = self.axis(axis)
    precondition(sizes.reduce(0, +) == shape[axis], "The sizes \(sizes) don't add up to \(shape[axis])")
    var start = 0
    return sizes.map { size in defer { start += size }; return part(axis, start..<start + size) }
  }
  public func unstacked(alongAxis axis: Int = 0) -> [MLTensor] { let axis = self.axis(axis); return (0..<shape[axis]).map { part(axis, $0..<$0 + 1).squeezingShape(at: axis) } }
  private func part(_ axis: Int, _ range: Range<Int>) -> MLTensor {
    var size = shape
    size[axis] = range.count
    let steps = denseSteps(shape), start = range.lowerBound * steps[axis]
    return picked(placesInOrder(size, steps).map { $0 + start }, size)
  }
  public func reversed(alongAxes axes: Int...) -> MLTensor {
    var steps = denseSteps(shape), start = 0
    for axis in axes.map(axis) { start += (shape[axis] - 1) * steps[axis]; steps[axis] *= -1 }
    return picked(placesInOrder(shape, steps).map { $0 + start }, shape)
  }

  /// `tensor[..., 0]`: all axes that the other ranges leave, then these.
  public subscript(rest: UnboundedRange, ranges: any MLTensorRangeExpression...) -> MLTensor {
    let (places, size) = selection([_MLTensorRangeValue(_range: .rest)] + ranges); return picked(places, size)
  }
  public subscript(ranges: (any MLTensorRangeExpression)?...) -> MLTensor {
    get { let (places, size) = selection(ranges); return picked(places, size) }
    set {
      let (places, size) = selection(ranges), new = newValue.converted(scalarType).broadcast(to: size)
      switch (values, new.values) {
      case (.floats(var all), .floats(let new)): for (from, to) in places.enumerated() { all[to] = new[from] }; self = MLTensor(shape, values: .floats(all), scalarType)
      case (.ints(var all), .ints(let new)): for (from, to) in places.enumerated() { all[to] = new[from] }; self = MLTensor(shape, values: .ints(all), scalarType)
      default: break
      }
    }
  }
  private func selection(_ ranges: [(any MLTensorRangeExpression)?]) -> ([Int], [Int]) {
    var axis = 0, start = 0, size: [Int] = [], steps: [Int] = [], result: [Int] = []
    let own = denseSteps(shape)
    func take(_ from: Int, _ count: Int, _ step: Int) { start += from * own[axis]; size.append(count); steps.append(step * own[axis]); result.append(count); axis += 1 }
    for (place, range) in ranges.enumerated() {
      switch range?._range ?? .all {
      case .newAxis: result.append(1)
      case .rest:
        let left = ranges[(place + 1)...].filter { if case .newAxis = $0?._range ?? .all { false } else { true } }.count
        while axis < rank - left { take(0, shape[axis], 1) }
      case .all: take(0, shape[axis], 1)
      case .index(let i):
        let from = i < 0 ? i + shape[axis] : i
        precondition((0..<shape[axis]).contains(from), "\(i) is outside of axis \(axis) of \(shape)")
        take(from, 1, 1)
        result.removeLast()
      case .range(let from, let to, let step):
        let from = from.map { $0 < 0 ? $0 + shape[axis] : $0 } ?? 0, to = Swift.min(to.map { $0 < 0 ? $0 + shape[axis] : $0 } ?? shape[axis], shape[axis])
        take(from, Swift.max(0, (to - from + step - 1) / step), step)
      }
    }
    while axis < rank { take(0, shape[axis], 1) }
    return (placesInOrder(size, steps).map { $0 + start }, result)
  }

  func broadcast(to size: [Int]) -> MLTensor {
    if size == shape { return self }
    let gap = size.count - rank
    precondition(gap >= 0 && shape.indices.allSatisfy { shape[$0] == 1 || shape[$0] == size[$0 + gap] }, "The shape \(shape) can't be stretched to \(size)")
    if scalarCount == 1 { let n = size.reduce(1, *); switch values { case .floats(let all): return MLTensor(size, values: .floats(Array(repeating: all[0], count: n)), scalarType); case .ints(let all): return MLTensor(size, values: .ints(Array(repeating: all[0], count: n)), scalarType) } }
    let own = denseSteps(shape)
    return picked(placesInOrder(size, size.indices.map { $0 < gap || shape[$0 - gap] == 1 ? 0 : own[$0 - gap] }), size)
  }
  static func common(_ a: [Int], _ b: [Int]) -> [Int] {
    let n = Swift.max(a.count, b.count), a = Array(repeating: 1, count: n - a.count) + a, b = Array(repeating: 1, count: n - b.count) + b
    return zip(a, b).map { x, y in precondition(x == y || x == 1 || y == 1, "The shapes \(a) and \(b) don't fit together"); return x == 1 ? y : x }
  }

  // MARK: Arithmetic
  /// The type that holds the numbers of both.
  static func common(_ a: any MLTensorScalar.Type, _ b: any MLTensorScalar.Type) -> any MLTensorScalar.Type {
    if a == b || b == Bool.self { return a }
    if a == Bool.self { return b }
    if a._isFloating != b._isFloating { return a._isFloating ? a : b }
    if a._isFloating { return Float.self }
    let order: [any MLTensorScalar.Type] = [UInt8.self, Int8.self, UInt16.self, Int16.self, UInt32.self, Int32.self]
    return order.last { $0 == a || $0 == b }!
  }
  fileprivate static func pair(_ a: MLTensor, _ b: MLTensor, _ f: (Float, Float) -> Float, _ i: (Int, Int) -> Int) -> MLTensor {
    let type = common(a.scalarType, b.scalarType), size = common(a.shape, b.shape)
    if type._isFloating {
      if b.scalarCount == 1, a.shape == size { let y = b.floats[0]; return MLTensor(size, floats: a.floats.map { f($0, y) }, type) }
      if a.scalarCount == 1, b.shape == size { let x = a.floats[0]; return MLTensor(size, floats: b.floats.map { f(x, $0) }, type) }
      return MLTensor(size, floats: zip(a.broadcast(to: size).floats, b.broadcast(to: size).floats).map { f($0, $1) }, type)
    }
    return MLTensor(size, ints: zip(a.broadcast(to: size).ints, b.broadcast(to: size).ints).map { i($0, $1) }, type)
  }
  fileprivate static func compare(_ a: MLTensor, _ b: MLTensor, _ f: (Float, Float) -> Bool, _ i: (Int, Int) -> Bool) -> MLTensor {
    let size = common(a.shape, b.shape), x = a.broadcast(to: size), y = b.broadcast(to: size)
    if common(a.scalarType, b.scalarType)._isFloating { return MLTensor(size, ints: zip(x.floats, y.floats).map { f($0, $1) ? 1 : 0 }, Bool.self) }
    return MLTensor(size, ints: zip(x.ints, y.ints).map { i($0, $1) ? 1 : 0 }, Bool.self)
  }
  /// A number takes on the type of the tensor beside it, unless it has a fraction and the tensor has whole numbers.
  fileprivate func beside(_ value: Float) -> MLTensor { scalarType._isFloating ? MLTensor([], floats: [value], scalarType) : value == value.rounded() && Swift.abs(value) < 1e9 ? MLTensor([], ints: [Int(value)], scalarType == Bool.self ? Int32.self : scalarType) : MLTensor(value) }

  public static func + (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, +, &+) }
  public static func - (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, -, &-) }
  public static func * (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, *, &*) }
  public static func / (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, /) { $1 == 0 ? 0 : $0 / $1 } }
  public static func % (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, { $0 - $1 * ($0 / $1).rounded(.down) }) { $1 == 0 ? 0 : (($0 % $1) + $1) % $1 } }
  public static func + (a: MLTensor, b: Float) -> MLTensor { a + a.beside(b) }
  public static func - (a: MLTensor, b: Float) -> MLTensor { a - a.beside(b) }
  public static func * (a: MLTensor, b: Float) -> MLTensor { a * a.beside(b) }
  public static func / (a: MLTensor, b: Float) -> MLTensor { a / a.beside(b) }
  public static func % (a: MLTensor, b: Float) -> MLTensor { a % a.beside(b) }
  public static func + (a: Float, b: MLTensor) -> MLTensor { b.beside(a) + b }
  public static func - (a: Float, b: MLTensor) -> MLTensor { b.beside(a) - b }
  public static func * (a: Float, b: MLTensor) -> MLTensor { b.beside(a) * b }
  public static func / (a: Float, b: MLTensor) -> MLTensor { b.beside(a) / b }
  public static func % (a: Float, b: MLTensor) -> MLTensor { b.beside(a) % b }
  @_disfavoredOverload public static func + (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a + MLTensor(b) }
  @_disfavoredOverload public static func - (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a - MLTensor(b) }
  @_disfavoredOverload public static func * (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a * MLTensor(b) }
  @_disfavoredOverload public static func / (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a / MLTensor(b) }
  @_disfavoredOverload public static func % (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a % MLTensor(b) }
  @_disfavoredOverload public static func + (a: some MLTensorScalar & Numeric, b: MLTensor) -> MLTensor { MLTensor(a) + b }
  @_disfavoredOverload public static func - (a: some MLTensorScalar & Numeric, b: MLTensor) -> MLTensor { MLTensor(a) - b }
  @_disfavoredOverload public static func * (a: some MLTensorScalar & Numeric, b: MLTensor) -> MLTensor { MLTensor(a) * b }
  @_disfavoredOverload public static func / (a: some MLTensorScalar & Numeric, b: MLTensor) -> MLTensor { MLTensor(a) / b }
  @_disfavoredOverload public static func % (a: some MLTensorScalar & Numeric, b: MLTensor) -> MLTensor { MLTensor(a) % b }
  public static func += (a: inout MLTensor, b: MLTensor) { a = a + b }
  public static func -= (a: inout MLTensor, b: MLTensor) { a = a - b }
  public static func *= (a: inout MLTensor, b: MLTensor) { a = a * b }
  public static func /= (a: inout MLTensor, b: MLTensor) { a = a / b }
  public static func += (a: inout MLTensor, b: Float) { a = a + b }
  public static func -= (a: inout MLTensor, b: Float) { a = a - b }
  public static func *= (a: inout MLTensor, b: Float) { a = a * b }
  public static func /= (a: inout MLTensor, b: Float) { a = a / b }
  public static prefix func - (a: MLTensor) -> MLTensor { a.each({ -$0 }) { 0 &- $0 } }

  public static func .== (a: MLTensor, b: MLTensor) -> MLTensor { compare(a, b, ==, ==) }
  public static func .!= (a: MLTensor, b: MLTensor) -> MLTensor { compare(a, b, !=, !=) }
  public static func .< (a: MLTensor, b: MLTensor) -> MLTensor { compare(a, b, <, <) }
  public static func .<= (a: MLTensor, b: MLTensor) -> MLTensor { compare(a, b, <=, <=) }
  public static func .> (a: MLTensor, b: MLTensor) -> MLTensor { compare(a, b, >, >) }
  public static func .>= (a: MLTensor, b: MLTensor) -> MLTensor { compare(a, b, >=, >=) }
  public static func .== (a: MLTensor, b: Float) -> MLTensor { a .== a.beside(b) }
  public static func .!= (a: MLTensor, b: Float) -> MLTensor { a .!= a.beside(b) }
  public static func .< (a: MLTensor, b: Float) -> MLTensor { a .< a.beside(b) }
  public static func .<= (a: MLTensor, b: Float) -> MLTensor { a .<= a.beside(b) }
  public static func .> (a: MLTensor, b: Float) -> MLTensor { a .> a.beside(b) }
  public static func .>= (a: MLTensor, b: Float) -> MLTensor { a .>= a.beside(b) }
  @_disfavoredOverload public static func .== (a: MLTensor, b: some MLTensorScalar) -> MLTensor { a .== MLTensor(b) }
  @_disfavoredOverload public static func .!= (a: MLTensor, b: some MLTensorScalar) -> MLTensor { a .!= MLTensor(b) }
  @_disfavoredOverload public static func .< (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a .< MLTensor(b) }
  @_disfavoredOverload public static func .<= (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a .<= MLTensor(b) }
  @_disfavoredOverload public static func .> (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a .> MLTensor(b) }
  @_disfavoredOverload public static func .>= (a: MLTensor, b: some MLTensorScalar & Numeric) -> MLTensor { a .>= MLTensor(b) }
  public static func .& (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, { $0 != 0 && $1 != 0 ? 1 : 0 }, &) }
  public static func .| (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, { $0 != 0 || $1 != 0 ? 1 : 0 }, |) }
  public static func .^ (a: MLTensor, b: MLTensor) -> MLTensor { pair(a, b, { ($0 != 0) != ($1 != 0) ? 1 : 0 }, ^) }
  public static prefix func .! (a: MLTensor) -> MLTensor { MLTensor(a.shape, ints: a.floats.map { $0 == 0 ? 1 : 0 }, Bool.self) }

  private func each(_ f: (Float) -> Float, _ i: ((Int) -> Int)? = nil) -> MLTensor {
    if case .ints(let all) = values, let i { return MLTensor(shape, ints: all.map(i), scalarType) }
    return MLTensor(shape, floats: floats.map(f), scalarType._isFloating ? scalarType : Float.self)
  }
  public func abs() -> MLTensor { each({ Swift.abs($0) }) { Swift.abs($0) } }
  public func sign() -> MLTensor { each({ $0 > 0 ? 1 : $0 < 0 ? -1 : 0 }) { $0.signum() } }
  public func squared() -> MLTensor { each({ $0 * $0 }) { $0 &* $0 } }
  public func ceil() -> MLTensor { each({ $0.rounded(.up) }) { $0 } }
  public func floor() -> MLTensor { each({ $0.rounded(.down) }) { $0 } }
  public func round() -> MLTensor { each({ $0.rounded(.toNearestOrEven) }) { $0 } }
  public func squareRoot() -> MLTensor { each { $0.squareRoot() } }
  public func rsqrt() -> MLTensor { each { 1 / $0.squareRoot() } }
  public func reciprocal() -> MLTensor { each { 1 / $0 } }
  public func exp() -> MLTensor { each { Foundation.exp($0) } }
  public func exp2() -> MLTensor { each { Foundation.exp2($0) } }
  public func log() -> MLTensor { each { Foundation.log($0) } }
  public func sin() -> MLTensor { each { Foundation.sin($0) } }
  public func cos() -> MLTensor { each { Foundation.cos($0) } }
  public func tan() -> MLTensor { each { Foundation.tan($0) } }
  public func asin() -> MLTensor { each { Foundation.asin($0) } }
  public func acos() -> MLTensor { each { Foundation.acos($0) } }
  public func atan() -> MLTensor { each { Foundation.atan($0) } }
  public func sinh() -> MLTensor { each { Foundation.sinh($0) } }
  public func cosh() -> MLTensor { each { Foundation.cosh($0) } }
  public func tanh() -> MLTensor { each { Foundation.tanh($0) } }
  public func asinh() -> MLTensor { each { Foundation.asinh($0) } }
  public func acosh() -> MLTensor { each { Foundation.acosh($0) } }
  public func atanh() -> MLTensor { each { Foundation.atanh($0) } }
  public func pow(_ exponent: MLTensor) -> MLTensor { Self.pair(self, exponent, { Foundation.pow($0, $1) }) { Foundation.pow(Double($0), Double($1))._int } }
  public func pow(_ exponent: Float) -> MLTensor { pow(beside(exponent)) }
  @_disfavoredOverload public func pow(_ exponent: some MLTensorScalar & Numeric) -> MLTensor { pow(MLTensor(exponent)) }
  public func clamped(to range: ClosedRange<Float>) -> MLTensor { each({ Swift.min(Swift.max($0, range.lowerBound), range.upperBound) }) { Swift.min(Swift.max($0, range.lowerBound._int), range.upperBound._int) } }
  public func clamped(to range: PartialRangeFrom<Float>) -> MLTensor { each({ Swift.max($0, range.lowerBound) }) { Swift.max($0, range.lowerBound._int) } }
  public func clamped(to range: PartialRangeThrough<Float>) -> MLTensor { each({ Swift.min($0, range.upperBound) }) { Swift.min($0, range.upperBound._int) } }

  public func matmul(_ other: MLTensor) -> MLTensor {
    precondition(rank > 0 && other.rank > 0, "Numbers without a dimension can't be multiplied as matrices")
    if rank == 1 { let r = expandingShape(at: 0).matmul(other); return other.rank == 1 ? r.squeezingShape(at: 0) : r.squeezingShape(at: r.rank - 2) }
    if other.rank == 1 { return matmul(other.expandingShape(at: 1)).squeezingShape(at: -1) }
    let n = shape[rank - 2], k = shape[rank - 1], m = other.shape[other.rank - 1]
    precondition(other.shape[other.rank - 2] == k, "The shapes \(shape) and \(other.shape) can't be multiplied")
    let stack = Self.common(Array(shape.dropLast(2)), Array(other.shape.dropLast(2))), count = stack.reduce(1, *)
    let a = broadcast(to: stack + [n, k]).floats, b = other.broadcast(to: stack + [k, m]).floats
    var result = [Float](repeating: 0, count: count * n * m)
    if !result.isEmpty, k > 0 {
      a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in result.withUnsafeMutableBufferPointer { out in
        nonisolated(unsafe) let (a, b, out) = (a.baseAddress!, b.baseAddress!, out.baseAddress!)
        let row: @Sendable (Int) -> Void = { index in
          let to = out + index * m, from = a + index * k, other = b + index / n * k * m
          for j in 0..<k { let x = from[j], line = other + j * m; for c in 0..<m { to[c] += x * line[c] } }
        }
        if count * n * k * m > 200_000 { DispatchQueue.concurrentPerform(iterations: count * n, execute: row) } else { for index in 0..<count * n { row(index) } }
      } } }
    }
    return MLTensor(stack + [n, m], floats: result, Self.common(scalarType, other.scalarType))
  }

  // MARK: Along axes
  /// The numbers of each line along the axes, joined into one.
  private func folded<T, R>(_ all: [T], _ axes: [Int], _ join: ([T]) -> R) -> [R] {
    let gone = Set(axes), steps = denseSteps(shape), kept = shape.indices.filter { !gone.contains($0) }, out = shape.indices.filter { gone.contains($0) }
    let line = placesInOrder(out.map { shape[$0] }, out.map { steps[$0] })
    return placesInOrder(kept.map { shape[$0] }, kept.map { steps[$0] }).map { start in join(line.map { all[start + $0] }) }
  }
  private func reducedShape(_ axes: [Int], _ keepRank: Bool) -> [Int] { shape.indices.compactMap { axes.contains($0) ? keepRank ? 1 : nil : shape[$0] } }
  private func reduced(_ axes: [Int], _ keepRank: Bool, _ f: ([Float]) -> Float, _ i: (([Int]) -> Int)?) -> MLTensor {
    let axes = axes.map(axis), size = reducedShape(axes, keepRank)
    if case .ints(let all) = values, let i { return MLTensor(size, ints: folded(all, axes, i), scalarType == Bool.self ? Int32.self : scalarType) }
    return MLTensor(size, floats: folded(floats, axes, f), scalarType._isFloating ? scalarType : Float.self)
  }
  private func total(_ all: [Float]) -> Float { Float(all.reduce(0.0) { $0 + Double($1) }) }
  private var everyAxis: [Int] { Array(shape.indices) }
  public func sum(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { sum(alongAxes: axes, keepRank: keepRank) }
  public func sum(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { reduced(axes, keepRank, total) { $0.reduce(0, &+) } }
  public func sum(keepRank: Bool = false) -> MLTensor { sum(alongAxes: everyAxis, keepRank: keepRank) }
  public func mean(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { mean(alongAxes: axes, keepRank: keepRank) }
  public func mean(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { reduced(axes, keepRank, { total($0) / Float($0.count) }, nil) }
  public func mean(keepRank: Bool = false) -> MLTensor { mean(alongAxes: everyAxis, keepRank: keepRank) }
  public func product(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { product(alongAxes: axes, keepRank: keepRank) }
  public func product(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { reduced(axes, keepRank, { $0.reduce(1, *) }) { $0.reduce(1, &*) } }
  public func product(keepRank: Bool = false) -> MLTensor { product(alongAxes: everyAxis, keepRank: keepRank) }
  public func min(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { min(alongAxes: axes, keepRank: keepRank) }
  public func min(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { reduced(axes, keepRank, { $0.min() ?? .infinity }) { $0.min() ?? 0 } }
  public func min(keepRank: Bool = false) -> MLTensor { min(alongAxes: everyAxis, keepRank: keepRank) }
  public func max(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { max(alongAxes: axes, keepRank: keepRank) }
  public func max(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { reduced(axes, keepRank, { $0.max() ?? -.infinity }) { $0.max() ?? 0 } }
  public func max(keepRank: Bool = false) -> MLTensor { max(alongAxes: everyAxis, keepRank: keepRank) }
  public func all(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { all(alongAxes: axes, keepRank: keepRank) }
  public func all(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { let axes = axes.map(axis); return MLTensor(reducedShape(axes, keepRank), ints: folded(floats, axes) { $0.allSatisfy { $0 != 0 } ? 1 : 0 }, Bool.self) }
  public func all(keepRank: Bool = false) -> MLTensor { all(alongAxes: everyAxis, keepRank: keepRank) }
  public func any(alongAxes axes: Int..., keepRank: Bool = false) -> MLTensor { any(alongAxes: axes, keepRank: keepRank) }
  public func any(alongAxes axes: [Int], keepRank: Bool = false) -> MLTensor { let axes = axes.map(axis); return MLTensor(reducedShape(axes, keepRank), ints: folded(floats, axes) { $0.contains { $0 != 0 } ? 1 : 0 }, Bool.self) }
  public func any(keepRank: Bool = false) -> MLTensor { any(alongAxes: everyAxis, keepRank: keepRank) }
  private func place(_ axes: [Int], _ keepRank: Bool, _ isBetter: (Float, Float) -> Bool) -> MLTensor {
    MLTensor(reducedShape(axes, keepRank), ints: folded(floats, axes) { all in all.indices.reduce(0) { isBetter(all[$1], all[$0]) ? $1 : $0 } }, Int32.self)
  }
  public func argmax() -> MLTensor { flattened().argmax(alongAxis: 0) }
  public func argmax(alongAxis axis: Int, keepRank: Bool = false) -> MLTensor { place([self.axis(axis)], keepRank, >) }
  public func argmin() -> MLTensor { flattened().argmin(alongAxis: 0) }
  public func argmin(alongAxis axis: Int, keepRank: Bool = false) -> MLTensor { place([self.axis(axis)], keepRank, <) }

  /// Changes each line along an axis into another of any one length.
  private func lines<T, R>(_ all: [T], _ axis: Int, _ change: ([T]) -> [R]) -> (shape: [Int], values: [R]) {
    var size = shape
    size[axis] = 1
    let steps = denseSteps(shape), step = steps[axis], n = shape[axis]
    let changed = placesInOrder(size, steps).map { start in change((0..<n).map { all[start + $0 * step] }) }
    size[axis] = changed.first?.count ?? 0
    let inner = shape[(axis + 1)...].reduce(1, *), rows = shape[..<axis].reduce(1, *)
    var result: [R] = []
    result.reserveCapacity(size.reduce(1, *))
    for row in 0..<rows { for at in 0..<size[axis] { for column in 0..<inner { result.append(changed[row * inner + column][at]) } } }
    return (size, result)
  }
  private func changed(_ axis: Int, _ f: ([Float]) -> [Float], _ i: (([Int]) -> [Int])? = nil) -> MLTensor {
    let axis = self.axis(axis)
    if case .ints(let all) = values, let i { let (size, new) = lines(all, axis, i); return MLTensor(size, ints: new, scalarType) }
    let (size, new) = lines(floats, axis, f)
    return MLTensor(size, floats: new, scalarType._isFloating ? scalarType : Float.self)
  }
  public func softmax(alongAxis axis: Int = -1) -> MLTensor {
    changed(axis, { all in
      let top = all.max() ?? 0, powers = all.map { Foundation.exp($0 - top) }, sum = powers.reduce(0, +)
      return powers.map { $0 / sum }
    })
  }
  public func cumulativeSum(alongAxis axis: Int = 0) -> MLTensor { changed(axis, { var sum: Float = 0; return $0.map { sum += $0; return sum } }) { var sum = 0; return $0.map { sum &+= $0; return sum } } }
  public func cumulativeProduct(alongAxis axis: Int = 0) -> MLTensor { changed(axis, { var all: Float = 1; return $0.map { all *= $0; return all } }) { var all = 1; return $0.map { all &*= $0; return all } } }
  private static func order(_ all: [Float], _ isDescending: Bool) -> [Int] { all.indices.sorted { all[$0] == all[$1] ? $0 < $1 : isDescending ? all[$0] > all[$1] : all[$0] < all[$1] } }
  public func argsort(alongAxis axis: Int = -1, descendingOrder: Bool = false) -> MLTensor {
    let (size, new) = lines(floats, self.axis(axis)) { Self.order($0, descendingOrder) }
    return MLTensor(size, ints: new, Int32.self)
  }
  /// The largest numbers of the last axis, the largest first.
  public func topK(_ k: Int) -> (values: MLTensor, indices: MLTensor) {
    let axis = self.axis(-1), indices = lines(floats, axis) { Array(Self.order($0, true).prefix(k)) }
    return (changed(axis, { all in Self.order(all, true).prefix(k).map { all[$0] } }) { all in Self.order(all.map { Float($0) }, true).prefix(k).map { all[$0] } }, MLTensor(indices.shape, ints: indices.values, Int32.self))
  }

  /// Takes the parts that the numbers in `indices` name.
  public func gathering(atIndices indices: MLTensor, alongAxis axis: Int) -> MLTensor {
    let (places, size) = named(indices, self.axis(axis))
    return picked(places, size)
  }
  private func named(_ indices: MLTensor, _ axis: Int) -> ([Int], [Int]) {
    let n = shape[axis], inner = shape[(axis + 1)...].reduce(1, *), rows = shape[..<axis].reduce(1, *)
    let all = indices.ints.map { i in let i = i < 0 ? i + n : i; precondition((0..<n).contains(i), "\(i) is outside of axis \(axis) of \(shape)"); return i }
    var places: [Int] = []
    places.reserveCapacity(rows * all.count * inner)
    for row in 0..<rows { for i in all { let start = (row * n + i) * inner; places.append(contentsOf: start..<start + inner) } }
    return (places, Array(shape[..<axis]) + indices.shape + Array(shape[(axis + 1)...]))
  }
  /// The last axis of `indices` names a place in the first axes.
  public func gathering(atIndices indices: MLTensor) -> MLTensor {
    let depth = indices.shape.last ?? 1, steps = denseSteps(shape), inner = shape[depth...].reduce(1, *), all = indices.ints
    let places = stride(from: 0, to: all.count, by: depth).flatMap { at -> Range<Int> in
      let start = (0..<depth).reduce(0) { sum, axis in precondition((0..<shape[axis]).contains(all[at + axis]), "\(all[at + axis]) is outside of axis \(axis) of \(shape)"); return sum + all[at + axis] * steps[axis] }
      return start..<start + inner
    }
    return picked(places, Array(indices.shape.dropLast()) + Array(shape[depth...]))
  }
  public func replacing(with new: MLTensor, atIndices indices: MLTensor, alongAxis axis: Int) -> MLTensor {
    let (places, size) = named(indices, self.axis(axis))
    return replaced(places, new.converted(scalarType).broadcast(to: size))
  }
  public func replacing(atIndices indices: MLTensor, with value: some MLTensorScalar, alongAxis axis: Int) -> MLTensor { replacing(with: MLTensor(value), atIndices: indices, alongAxis: axis) }
  private func replaced(_ places: [Int], _ new: MLTensor) -> MLTensor {
    switch (values, new.values) {
    case (.floats(var all), .floats(let new)): for (from, to) in places.enumerated() { all[to] = new[from] }; return MLTensor(shape, values: .floats(all), scalarType)
    case (.ints(var all), .ints(let new)): for (from, to) in places.enumerated() { all[to] = new[from] }; return MLTensor(shape, values: .ints(all), scalarType)
    default: return self
    }
  }
  /// The numbers of `new` where the mask is true.
  public func replacing(with new: MLTensor, where mask: MLTensor) -> MLTensor {
    let new = new.converted(scalarType).broadcast(to: shape), mask = mask.broadcast(to: shape).ints
    return replaced(mask.indices.filter { mask[$0] != 0 }, new, from: { $0 })
  }
  public func replacing(with value: some MLTensorScalar, where mask: MLTensor) -> MLTensor { replacing(with: MLTensor(value), where: mask) }
  // For numbers with a point, which Swift would otherwise take for a Double, and no tensor holds those.
  public func replacing(with value: Float, where mask: MLTensor) -> MLTensor { replacing(with: MLTensor(value), where: mask) }
  public func replacing(atIndices indices: MLTensor, with value: Float, alongAxis axis: Int) -> MLTensor { replacing(with: MLTensor(value), atIndices: indices, alongAxis: axis) }
  private func replaced(_ places: [Int], _ new: MLTensor, from: (Int) -> Int) -> MLTensor { replaced(places, new.picked(places, [places.count])) }

  /// Keeps this many diagonals below and above the main one. A negative count keeps them all.
  public func bandPart(lowerBandCount: Int, upperBandCount: Int) -> MLTensor {
    let (rows, columns) = (shape[axis(-2)], shape[axis(-1)])
    let mask = (0..<rows).flatMap { r in (0..<columns).map { c in (lowerBandCount < 0 || r - c <= lowerBandCount) && (upperBandCount < 0 || c - r <= upperBandCount) ? 1 : 0 } }
    return self * MLTensor([rows, columns], ints: mask, Bool.self)
  }
  public func padded(forSizes sizes: [(before: Int, after: Int)], with value: Float) -> MLTensor { padded(forSizes: sizes, mode: .constant(value)) }
  public func padded(forSizes sizes: [(before: Int, after: Int)], mode: PaddingMode) -> MLTensor {
    precondition(sizes.count == rank, "There are \(sizes.count) sizes for \(rank) axes")
    var result = self
    for (axis, size) in sizes.enumerated() where size != (0, 0) {
      let n = result.shape[axis]
      func source(_ at: Int) -> Int {
        switch mode {
        case .constant: at
        case .reflection: at < 0 ? -at : at >= n ? 2 * n - 2 - at : at
        case .symmetric: at < 0 ? -at - 1 : at >= n ? 2 * n - 1 - at : at
        }
      }
      if case .constant(let value) = mode {
        func edge(_ count: Int) -> MLTensor { var s = result.shape; s[axis] = count; return MLTensor(repeating: value, shape: s).converted(scalarType) }
        result = MLTensor(concatenating: [edge(size.before), result, edge(size.after)], alongAxis: axis)
      } else { result = result.gathering(atIndices: MLTensor((-size.before..<n + size.after).map { Int32(source($0)) }, scalarType: Int32.self), alongAxis: axis) }
    }
    return result
  }
  /// Pictures in the last two axes, height and width.
  public func resized(to size: (newHeight: Int, newWidth: Int), method: ResizeMethod) -> MLTensor {
    func along(_ tensor: MLTensor, _ axis: Int, _ new: Int) -> MLTensor {
      let old = tensor.shape[axis]
      switch method {
      case .nearestNeighbor: return tensor.gathering(atIndices: MLTensor((0..<new).map { Int32(Swift.min($0 * old / new, old - 1)) }, scalarType: Int32.self), alongAxis: axis)
      case .bilinear(let alignCorners):
        let places = (0..<new).map { alignCorners ? new > 1 ? Float($0) * Float(old - 1) / Float(new - 1) : 0 : Swift.min(Swift.max((Float($0) + 0.5) * Float(old) / Float(new) - 0.5, 0), Float(old - 1)) }
        let low = tensor.gathering(atIndices: MLTensor(places.map { Int32($0) }, scalarType: Int32.self), alongAxis: axis), high = tensor.gathering(atIndices: MLTensor(places.map { Int32(Swift.min(Int($0) + 1, old - 1)) }, scalarType: Int32.self), alongAxis: axis)
        var shape = Array(repeating: 1, count: tensor.rank)
        shape[axis] = new
        let part = MLTensor(shape: shape, scalars: places.map { $0 - $0.rounded(.down) })
        return low * (1 - part) + high * part
      }
    }
    return along(along(self, axis(-2), size.newHeight), axis(-1), size.newWidth).converted(scalarType)
  }
}

public func pointwiseMin(_ a: MLTensor, _ b: MLTensor) -> MLTensor { MLTensor.pair(a, b, { Swift.min($0, $1) }) { Swift.min($0, $1) } }
public func pointwiseMax(_ a: MLTensor, _ b: MLTensor) -> MLTensor { MLTensor.pair(a, b, { Swift.max($0, $1) }) { Swift.max($0, $1) } }

/// Everything runs on the CPU, whatever the policy says.
@discardableResult public func withMLTensorComputePolicy<Result>(_ policy: MLComputePolicy, _ body: () throws -> Result) rethrows -> Result { try body() }
@discardableResult public func withMLTensorComputePolicy<Result>(_ policy: MLComputePolicy, isolation: isolated (any Actor)? = #isolation, _ body: () async throws -> Result) async rethrows -> Result { try await body() }

// MARK: Parts of tensors
public enum _MLTensorRange: Sendable { case all, rest, newAxis, index(Int), range(Int?, Int?, Int) }
public protocol MLTensorRangeExpression: Sendable { var _range: _MLTensorRange { get } }
public struct _MLTensorRangeValue: MLTensorRangeExpression { public let _range: _MLTensorRange }
extension MLTensorRangeExpression where Self == _MLTensorRangeValue {
  public static var newAxis: Self { .init(_range: .newAxis) }
  public static var squeezeAxis: Self { .init(_range: .index(0)) }
  /// All axes that the other ranges leave.
  public static var fillAll: Self { .init(_range: .rest) }
  public static func index(_ index: Int) -> Self { .init(_range: .index(index)) }
  public static func range(_ range: Range<Int>, stride: Int) -> Self { .init(_range: .range(range.lowerBound, range.upperBound, stride)) }
  public static func closedRange(_ range: ClosedRange<Int>, stride: Int) -> Self { .init(_range: .range(range.lowerBound, range.upperBound + 1, stride)) }
  public static func partialRangeFrom(_ range: PartialRangeFrom<Int>, stride: Int) -> Self { .init(_range: .range(range.lowerBound, nil, stride)) }
  public static func partialRangeUpTo(_ range: PartialRangeUpTo<Int>, stride: Int) -> Self { .init(_range: .range(nil, range.upperBound, stride)) }
  public static func partialRangeThrough(_ range: PartialRangeThrough<Int>, stride: Int) -> Self { .init(_range: .range(nil, range.upperBound + 1, stride)) }
}
extension Int: MLTensorRangeExpression { public var _range: _MLTensorRange { .index(self) } }
extension Range: MLTensorRangeExpression where Bound == Int { public var _range: _MLTensorRange { .range(lowerBound, upperBound, 1) } }
extension ClosedRange: MLTensorRangeExpression where Bound == Int { public var _range: _MLTensorRange { .range(lowerBound, upperBound + 1, 1) } }
extension PartialRangeFrom: MLTensorRangeExpression where Bound == Int { public var _range: _MLTensorRange { .range(lowerBound, nil, 1) } }
extension PartialRangeUpTo: MLTensorRangeExpression where Bound == Int { public var _range: _MLTensorRange { .range(nil, upperBound, 1) } }
extension PartialRangeThrough: MLTensorRangeExpression where Bound == Int { public var _range: _MLTensorRange { .range(nil, upperBound + 1, 1) } }
