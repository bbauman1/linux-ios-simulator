import CoreVideo
import Foundation

// What a model accepts for each of its features, from its file.
extension MLFeatureDescription {
  private func part(_ field: Int, _ kind: MLFeatureType) -> Message? { type == kind ? try? rule?.message(field) : nil }
  /// From one size to another. No upper end is written as a negative number.
  private static func range(_ m: Message?) -> NSRange { guard let m else { return NSRange() }; let low = m.int(1), high = m.int(2); return NSRange(location: low, length: high < 0 ? Int.max - low : max(high - low + 1, 0)) }

  public var multiArrayConstraint: MLMultiArrayConstraint? { part(5, .multiArray).map(Self.array) }
  static func array(_ m: Message) -> MLMultiArrayConstraint {
    let out = MLMultiArrayConstraint(), shapes = MLMultiArrayShapeConstraint(); out.shape = ((try? m.ints(1)) ?? []).map { NSNumber(value: $0) }; out.dataType = MLMultiArrayDataType(rawValue: m.int(2)) ?? .double
    if m.has(21), let all = try? m.message(21).messages(1) { shapes.type = .enumerated; shapes.enumeratedShapes = all.map { ((try? $0.ints(1)) ?? []).map { NSNumber(value: $0) } } }
    else if m.has(31), let all = try? m.message(31).messages(1) { shapes.type = .range; shapes.sizeRangeForDimension = all.map { NSValue(range: range($0)) } }
    else { shapes.type = .unspecified; shapes.enumeratedShapes = out.shape.isEmpty ? [] : [out.shape] }
    out.shapeConstraint = shapes; return out
  }
  public var imageConstraint: MLImageConstraint? {
    guard let m = part(4, .image) else { return nil }
    let out = MLImageConstraint(), sizes = MLImageSizeConstraint(); out.pixelsWide = m.int(1); out.pixelsHigh = m.int(2)
    out.pixelFormatType = switch m.int(3) { case 10: kCVPixelFormatType_OneComponent8; case 40: kCVPixelFormatType_OneComponent16Half; default: kCVPixelFormatType_32BGRA }
    if m.has(21), let all = try? m.message(21).messages(1) { sizes.type = .enumerated; sizes.enumeratedImageSizes = all.map { let size = MLImageSize(); size.pixelsWide = $0.int(1); size.pixelsHigh = $0.int(2); return size } }
    else if m.has(31), let both = try? m.message(31) { sizes.type = .range; sizes.pixelsWideRange = Self.range(try? both.message(1)); sizes.pixelsHighRange = Self.range(try? both.message(2)) }
    else { sizes.type = .unspecified }
    out.sizeConstraint = sizes; return out
  }
  public var dictionaryConstraint: MLDictionaryConstraint? { part(6, .dictionary).map { let out = MLDictionaryConstraint(); out.keyType = $0.has(1) ? .int64 : .string; return out } }
  public var sequenceConstraint: MLSequenceConstraint? { part(7, .sequence).map { let out = MLSequenceConstraint(); out.countRange = Self.range(try? $0.message(101)); return out } }
  public var stateConstraint: MLStateConstraint? {
    guard let m = rule, m.has(8), let inner = try? m.message(8).message(1) else { return nil }
    let array = Self.array(inner), out = MLStateConstraint(); out.bufferShape = array.shape.map(\.intValue); out.dataType = array.dataType; return out
  }
  /// Whether a model would take the value
  public func isAllowedValue(_ value: MLFeatureValue) -> Bool {
    if value.isUndefined { return isOptional }; guard value.type == type else { return false }
    if let rule = multiArrayConstraint, let array = value.multiArrayValue {
      guard array.dataType == rule.dataType else { return false }
      switch rule.shapeConstraint.type {
      case .enumerated: return rule.shapeConstraint.enumeratedShapes.contains(array.shape) || array.shape == rule.shape
      case .range: return array.shape.count == rule.shapeConstraint.sizeRangeForDimension.count && zip(array.shape, rule.shapeConstraint.sizeRangeForDimension).allSatisfy { NSLocationInRange($0.intValue, $1.rangeValue) }
      case .unspecified: return rule.shape.isEmpty || array.shape == rule.shape
      }
    }
    if let rule = imageConstraint, let picture = value.imageBufferValue {
      let wide = CVPixelBufferGetWidth(picture), high = CVPixelBufferGetHeight(picture); guard CVPixelBufferGetPixelFormatType(picture) == rule.pixelFormatType else { return false }
      switch rule.sizeConstraint.type {
      case .enumerated: return rule.sizeConstraint.enumeratedImageSizes.contains { $0.pixelsWide == wide && $0.pixelsHigh == high } || (wide, high) == (rule.pixelsWide, rule.pixelsHigh)
      case .range: return NSLocationInRange(wide, rule.sizeConstraint.pixelsWideRange) && NSLocationInRange(high, rule.sizeConstraint.pixelsHighRange)
      case .unspecified: return (wide, high) == (rule.pixelsWide, rule.pixelsHigh)
      }
    }
    return true
  }
}
extension MLMultiArray {
  /// Shares the memory of a picture of half precision numbers, whose rows are the last dimension.
  public convenience init(pixelBuffer: CVPixelBuffer, shape: [NSNumber]) {
    precondition(CVPixelBufferGetPixelFormatType(pixelBuffer) == kCVPixelFormatType_OneComponent16Half, "MLMultiArray: the pixel buffer must have the format OneComponent16Half")
    let row = shape.last?.intValue ?? 0, rows = shape.dropLast().reduce(1) { $0 * $1.intValue }
    precondition(row == CVPixelBufferGetWidth(pixelBuffer) && rows == CVPixelBufferGetHeight(pixelBuffer), "MLMultiArray: the shape doesn't fit the pixel buffer")
    CVPixelBufferLockBaseAddress(pixelBuffer, []); var step = CVPixelBufferGetBytesPerRow(pixelBuffer) / 2, strides = [1]
    for size in shape.dropFirst().dropLast().reversed() { strides.append(step); step *= size.intValue }
    if shape.count > 1 { strides.append(step) }
    nonisolated(unsafe) let held = pixelBuffer
    try! self.init(dataPointer: CVPixelBufferGetBaseAddress(pixelBuffer)!, shape: shape, dataType: .float16, strides: strides.reversed().map { NSNumber(value: $0) }) { _ in CVPixelBufferUnlockBaseAddress(held, []) }
    picture = held
  }
  public var pixelBuffer: CVPixelBuffer? { picture }
}

/// What a model remembers between two answers, such as what a language model has read so far
public final class MLState: NSObject, @unchecked Sendable {
  let memories: Runner.Memories; private let types: [String: MLMultiArrayDataType]
  init(_ memories: Runner.Memories, _ types: [String: MLMultiArrayDataType]) { self.memories = memories; self.types = types }
  @discardableResult public func withMultiArray<R>(for stateName: String, _ body: (MLMultiArray) throws -> R) rethrows -> R {
    guard let memory = memories[stateName], let array = try? MLMultiArray(memory.tensor, types[stateName] ?? .float16) else { fatalError("The model has no state named \(stateName)") }
    defer { memory.tensor = array.tensor }
    return try body(array)
  }
}
extension MLModel {
  public func makeState() -> MLState {
    var memories: Runner.Memories = [:], types: [String: MLMultiArrayDataType] = [:]
    for about in runner.states { guard let c = about.stateConstraint else { continue }; memories[about.name] = .init(Tensor(c.bufferShape, filled: 0)); types[about.name] = c.dataType }
    return MLState(memories, types)
  }
  public func prediction(from input: any MLFeatureProvider, using state: MLState) throws -> any MLFeatureProvider { try run(input, state.memories) }
  public func prediction(from input: any MLFeatureProvider, using state: MLState, options: MLPredictionOptions) throws -> any MLFeatureProvider { try run(input, state.memories) }
  public func prediction(from input: any MLFeatureProvider, using state: MLState, options: MLPredictionOptions = MLPredictionOptions()) async throws -> any MLFeatureProvider { try run(input, state.memories) }
}

extension UnsafeMutableBufferPointer {
  /// The numbers of an array in memory, as long as it lives.
  public init(_ multiArray: MLMultiArray) throws {
    let fits: Bool = switch multiArray.dataType { case .double: Element.self == Double.self; case .float32: Element.self == Float.self; case .int32: Element.self == Int32.self; default: MemoryLayout<Element>.size == multiArray.dataType.size }
    guard fits else { throw MLModelError(.generic, "The array holds \(multiArray.dataType), not \(Element.self)") }
    self.init(start: multiArray.dataPointer.assumingMemoryBound(to: Element.self), count: multiArray.count)
  }
}
extension UnsafeBufferPointer { public init(_ multiArray: MLMultiArray) throws { self.init(try UnsafeMutableBufferPointer<Element>(multiArray)) } }
