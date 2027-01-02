import Foundation

public typealias vDSP_Length = UInt
public typealias vDSP_Stride = Int

public protocol AccelerateBuffer<Element> { associatedtype Element; var count: Int { get }; func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R }
public protocol AccelerateMutableBuffer<Element>: AccelerateBuffer { mutating func withUnsafeMutableBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R }
extension AccelerateBuffer where Self: Collection { public func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R { try withContiguousStorageIfAvailable(body) ?? Array(self).withUnsafeBufferPointer(body) } }
extension AccelerateMutableBuffer where Self: MutableCollection { public mutating func withUnsafeMutableBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R { try withContiguousMutableStorageIfAvailable(body)! } }
extension Array: AccelerateMutableBuffer {}
extension ArraySlice: AccelerateMutableBuffer {}
extension ContiguousArray: AccelerateMutableBuffer {}
extension UnsafeBufferPointer: AccelerateBuffer {}
extension UnsafeMutableBufferPointer: AccelerateMutableBuffer {}
extension Slice: AccelerateBuffer where Base: AccelerateBuffer {}
extension Slice: AccelerateMutableBuffer where Base: AccelerateMutableBuffer & MutableCollection {}
public enum AccelerateMatrixOrder: Int, Sendable { case rowMajor, columnMajor }
public protocol AccelerateMatrixBuffer { associatedtype Element; var rowCount: Int { get }; var columnCount: Int { get }; var leadingDimension: Int { get }; static var accelerateMatrixOrder: AccelerateMatrixOrder { get }; func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Element>) throws -> R) rethrows -> R }
public protocol AccelerateMutableMatrixBuffer: AccelerateMatrixBuffer { mutating func withUnsafeMutableBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Element>) throws -> R) rethrows -> R }

public enum vForce {}
public enum vDSP {
  public enum SortOrder: Int32, Sendable { case ascending = 1, descending = -1 }
  public enum RoundingMode: Sendable { case towardZero, towardNearestInteger }
  public enum IntegrationRule: Sendable { case runningSum, simpson, trapezoidal }
  public enum WindowSequence: Sendable { case hanningNormalized, hanningDenormalized, hamming, blackman }
  public enum ThresholdRule<T: BinaryFloatingPoint> { case clampToThreshold, zeroFill, signedConstant(_: T)
    var constant: T? { if case .signedConstant(let x) = self { x } else { nil } }
    var clamps: Bool { if case .clampToThreshold = self { true } else { false } }
  }
  public enum Radix: Sendable { case radix2, radix3, radix5; public var fftRadix: FFTRadix { switch self { case .radix2: 0; case .radix3: 1; case .radix5: 2 } } }
  public enum FourierTransformDirection: Sendable { case forward, inverse
    public var fftDirection: FFTDirection { self == .forward ? 1 : -1 }
    public var dftDirection: vDSP_DFT_Direction { self == .forward ? .FORWARD : .INVERSE }
  }
  public enum DFTTransformType: Sendable { case complexComplex, complexReal }
  public enum DCTTransformType: CaseIterable, Sendable { case II, III, IV; public var dctType: vDSP_DCT_Type { switch self { case .II: .II; case .III: .III; case .IV: .IV } } }
  public enum DFTError: LocalizedError, Sendable { case invalidInterleavedCount(count: Int), invalidSplitComplexCount(count: Int, transformType: DFTTransformType)
    public var errorDescription: String? { switch self { case .invalidInterleavedCount(let n): "A transform of \(n) elements isn't possible. The count must be f * 2^n, where f is 1, 3, 5 or 15."; case .invalidSplitComplexCount(let n, let kind): "A transform of \(n) elements isn't possible. The count must be f * 2^n, where f is 1, 3, 5 or 15 and n is at least \(kind == .complexComplex ? 3 : 4)." } }
  }

  static func one<A: AccelerateBuffer, T: BinaryFloatingPoint>(_ a: A, _ call: (UnsafePointer<T>, UnsafeMutablePointer<T>, UInt) -> Void) -> T where A.Element == T { a.withUnsafeBufferPointer { a in var x: T = 0; withUnsafeTemporaryAllocation(of: T.self, capacity: 1) { call(a.baseAddress ?? UnsafePointer($0.baseAddress!), &x, UInt(a.count)) }; return x } }
  static func found<A: AccelerateBuffer, T: BinaryFloatingPoint>(_ a: A, _ call: (UnsafePointer<T>, UnsafeMutablePointer<T>, UnsafeMutablePointer<UInt>, UInt) -> Void) -> (UInt, T) where A.Element == T { a.withUnsafeBufferPointer { a in var x: T = 0, i: UInt = 0; if let from = a.baseAddress { call(from, &x, &i, UInt(a.count)) }; return (i, x) } }
  /// The count is the result's.
  static func into<A: AccelerateBuffer, R: AccelerateMutableBuffer, T>(_ a: A, _ r: inout R, _ call: (UnsafePointer<T>, UnsafeMutablePointer<T>, UInt) -> Void) where A.Element == T, R.Element == T { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { r in if let from = a.baseAddress, let to = r.baseAddress { call(from, to, UInt(r.count)) } } } }

  public static func floatToDouble<A: AccelerateBuffer>(_ a: A) -> [Double] where A.Element == Float { a.withUnsafeBufferPointer { $0.map(Double.init) } }
  public static func doubleToFloat<A: AccelerateBuffer>(_ a: A) -> [Float] where A.Element == Double { a.withUnsafeBufferPointer { $0.map { Float($0) } } }
  public static func convertElements<A: AccelerateBuffer, R: AccelerateMutableBuffer>(of a: A, to r: inout R) where A.Element == Float, R.Element == Double { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { for i in a.indices { $0[i] = Double(a[i]) } } } }
  public static func convertElements<A: AccelerateBuffer, R: AccelerateMutableBuffer>(of a: A, to r: inout R) where A.Element == Double, R.Element == Float { a.withUnsafeBufferPointer { a in r.withUnsafeMutableBufferPointer { for i in a.indices { $0[i] = Float(a[i]) } } } }
  #if !(os(macOS) && arch(x86_64))
  public static func float16ToFloat<A: AccelerateBuffer>(_ a: A) -> [Float] where A.Element == Float16 { a.withUnsafeBufferPointer { $0.map { Float($0) } } }
  public static func floatToFloat16<A: AccelerateBuffer>(_ a: A) -> [Float16] where A.Element == Float { a.withUnsafeBufferPointer { $0.map { Float16($0) } } }
  #endif

  /// Real numbers in split form, as `vDSP_fft_zrop` takes them
  public class FFT<T: vDSP_FourierTransformable> {
    fileprivate let setup: OpaquePointer, log2n: UInt
    public init?(log2n: vDSP_Length, radix: Radix, ofType: T.Type) { guard let one = T._setup(log2n, radix.fftRadix) else { return nil }; setup = one; self.log2n = log2n }
    deinit { T._end(setup) }
    public func forward(input: T, output: inout T) { transform(input: input, output: &output, direction: .forward) }
    public func inverse(input: T, output: inout T) { transform(input: input, output: &output, direction: .inverse) }
    public func transform(input: T, output: inout T, direction: FourierTransformDirection) { T._run(setup, input, &output, log2n, nil, direction.fftDirection) }
  }
  public class FFT2D<T: vDSP_FourierTransformable>: FFT<T> {
    private let across: UInt, down: UInt
    public init?(width: Int, height: Int, ofType: T.Type) { guard width > 1, height > 0 else { return nil }; across = UInt(log2(Double(width))); down = UInt(log2(Double(height))); super.init(log2n: max(across, down), radix: .radix2, ofType: ofType) }
    public override func transform(input: T, output: inout T, direction: FourierTransformDirection) { T._run(setup, input, &output, across, down, direction.fftDirection) }
  }
  public class DiscreteFourierTransform<T: vDSP_DiscreteFourierTransformable> {
    let setup: OpaquePointer
    public init(previous: DiscreteFourierTransform? = nil, count: Int, direction: FourierTransformDirection, transformType: DFTTransformType, ofType: T.Type) throws { setup = try T._setup(UInt(max(count, 0)), direction.dftDirection, transformType) }
    deinit { T._end(setup) }
  }
  public class DFT<T: vDSP_DiscreteFourierTransformable & BinaryFloatingPoint> {
    let inner: DiscreteFourierTransform<T>
    public init?(previous: DFT? = nil, count: Int, direction: FourierTransformDirection, transformType: DFTTransformType, ofType: T.Type) { guard let one = try? DiscreteFourierTransform(count: count, direction: direction, transformType: transformType, ofType: ofType) else { return nil }; inner = one }
  }
  public class DCT {
    private let setup: OpaquePointer, count: Int
    public init?(previous: DCT? = nil, count: Int, transformType: DCTTransformType) { guard let one = vDSP_DCT_CreateSetup(nil, UInt(max(count, 0)), transformType.dctType) else { return nil }; setup = one; self.count = count }
    deinit { vDSP_DFT_DestroySetup(setup) }
    public func transform<A: AccelerateBuffer>(_ a: A) -> [Float] where A.Element == Float { var r = [Float](repeating: 0, count: count); transform(a, result: &r); return r }
    public func transform<A: AccelerateBuffer, R: AccelerateMutableBuffer>(_ a: A, result: inout R) where A.Element == Float, R.Element == Float { a.withUnsafeBufferPointer { a in result.withUnsafeMutableBufferPointer { vDSP_DCT_Execute(setup, a.baseAddress!, $0.baseAddress!) } } }
  }
  /// Channels follow each other in the input and the output.
  public struct Biquad<T: vDSP_FloatingPointBiquadFilterable> {
    let filter: Channels<T>
    public init?(coefficients: [Double], channelCount: vDSP_Length, sectionCount: vDSP_Length, ofType: T.Type) { guard channelCount > 0, sectionCount > 0, coefficients.count == Int(5 * channelCount * sectionCount) else { return nil }; filter = Channels(coefficients, Int(sectionCount), Int(channelCount)) }
  }
}
final class Channels<T: BinaryFloatingPoint> {
  let filter: Biquad<T>
  init(_ numbers: [Double], _ sections: Int, _ channels: Int) { filter = Biquad(numbers, sections: sections, channels: channels) }
  func all(_ a: UnsafePointer<T>, _ r: UnsafeMutablePointer<T>, _ n: Int) { let each = n / filter.channels, room = 2 * filter.sections + 2; filter.state.withUnsafeMutableBufferPointer { for i in 0..<filter.channels { filter.run(i, $0.baseAddress! + i * room, a + i * each, 1, r + i * each, 1, each) } } }
}
public protocol vDSP_FourierTransformable { static func _setup(_ log2n: UInt, _ radix: Int32) -> OpaquePointer?; static func _end(_ setup: OpaquePointer); static func _run(_ setup: OpaquePointer, _ a: Self, _ c: inout Self, _ log0: UInt, _ log1: UInt?, _ way: Int32) }
public protocol vDSP_DiscreteFourierTransformable { static func _setup(_ n: UInt, _ way: vDSP_DFT_Direction, _ kind: vDSP.DFTTransformType) throws -> OpaquePointer; static func _end(_ setup: OpaquePointer) }
public protocol vDSP_FloatingPointBiquadFilterable: BinaryFloatingPoint {}
