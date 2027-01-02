import Foundation
import Glibc

// The C functions of CGGeometry.h, which Swift code can still call.
// CoreGraphics has them too, and wins where both are imported.
@inlinable @_disfavoredOverload public func CGPointMake(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
@inlinable @_disfavoredOverload public func CGSizeMake(_ width: CGFloat, _ height: CGFloat) -> CGSize { CGSize(width: width, height: height) }
@inlinable @_disfavoredOverload public func CGRectMake(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect { CGRect(x: x, y: y, width: width, height: height) }
@inlinable @_disfavoredOverload public func CGRectGetMinX(_ rect: CGRect) -> CGFloat { rect.minX }
@inlinable @_disfavoredOverload public func CGRectGetMidX(_ rect: CGRect) -> CGFloat { rect.midX }
@inlinable @_disfavoredOverload public func CGRectGetMaxX(_ rect: CGRect) -> CGFloat { rect.maxX }
@inlinable @_disfavoredOverload public func CGRectGetMinY(_ rect: CGRect) -> CGFloat { rect.minY }
@inlinable @_disfavoredOverload public func CGRectGetMidY(_ rect: CGRect) -> CGFloat { rect.midY }
@inlinable @_disfavoredOverload public func CGRectGetMaxY(_ rect: CGRect) -> CGFloat { rect.maxY }
@inlinable @_disfavoredOverload public func CGRectGetWidth(_ rect: CGRect) -> CGFloat { rect.width }
@inlinable @_disfavoredOverload public func CGRectGetHeight(_ rect: CGRect) -> CGFloat { rect.height }
@inlinable @_disfavoredOverload public func CGRectContainsPoint(_ rect: CGRect, _ point: CGPoint) -> Bool { rect.contains(point) }
@inlinable @_disfavoredOverload public func CGRectIntersectsRect(_ a: CGRect, _ b: CGRect) -> Bool { a.intersects(b) }
@inlinable @_disfavoredOverload public func CGRectInset(_ rect: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect { rect.insetBy(dx: dx, dy: dy) }
@inlinable @_disfavoredOverload public func CGRectOffset(_ rect: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect { rect.offsetBy(dx: dx, dy: dy) }

// More limits are in Limits.swift.
public let NSIntegerMax = Int.max, NSIntegerMin = Int.min, NSUIntegerMax = UInt.max
public let INT_MIN = Int32.min, UINT_MAX = UInt32.max, LONG_MIN = Int.min, ULONG_MAX = UInt.max, LLONG_MIN = Int64.min, ULLONG_MAX = UInt64.max

// Flags of a network interface, whose type is Int32 on Apple's systems and Int in Glibc. Glibc's stay the first choice, so `Int32(IFF_UP)` works too.
@_disfavoredOverload public var IFF_UP: Int32 { 0x1 }
@_disfavoredOverload public var IFF_BROADCAST: Int32 { 0x2 }
@_disfavoredOverload public var IFF_LOOPBACK: Int32 { 0x8 }
@_disfavoredOverload public var IFF_POINTOPOINT: Int32 { 0x10 }
@_disfavoredOverload public var IFF_RUNNING: Int32 { 0x40 }
@_disfavoredOverload public var IFF_MULTICAST: Int32 { 0x1000 }

// Apple's take a handle that may be nil, as dlopen gives one.
@_disfavoredOverload @discardableResult public func dlclose(_ handle: UnsafeMutableRawPointer?) -> Int32 { if let handle { Glibc.dlclose(handle) } else { -1 } }

/// C's streams for FoundationShadow.swift: 0 is the input, 1 the output, 2 the errors. Swift 6 refuses Glibc's variables, and Apple's module gives them out through functions.
public func simulatorStream(_ number: Int32) -> UnsafeMutablePointer<FILE> {
  dlsym(nil, number == 0 ? "stdin" : number == 1 ? "stdout" : "stderr")!.load(as: UnsafeMutablePointer<FILE>.self)
}

// Errors that only Apple's systems have a number for, as the nearest of Linux
extension POSIXErrorCode {
  public static var EAUTH: Self { .EKEYREJECTED }
  public static var ENEEDAUTH: Self { .ENOKEY }
  public static var EFTYPE: Self { .EMEDIUMTYPE }
  public static var ENOATTR: Self { .ENODATA }
  public static var EDEVERR: Self { .EREMOTEIO }
}
@_transparent public func _OSSwapInt16(_ value: UInt16) -> UInt16 { value.byteSwapped }
@_transparent public func _OSSwapInt32(_ value: UInt32) -> UInt32 { value.byteSwapped }
@_transparent public func _OSSwapInt64(_ value: UInt64) -> UInt64 { value.byteSwapped }

// Swift has getVaList only where Objective-C is. C's functions read such a list as if every argument had come on the stack.
#if !SIM_OBJC_RUNTIME
private final class VaLists: @unchecked Sendable {
  static let all = VaLists()
  let lock = NSLock()
  var known: [UnsafeMutablePointer<Int>: [any CVarArg]] = [:]
}
/// On iOS the list lasts until the autorelease pool ends. Here it lasts ten seconds.
public func getVaList(_ args: [any CVarArg]) -> CVaListPointer {
  let words = args.flatMap(\._cVarArgEncoding), list = UnsafeMutablePointer<Int>.allocate(capacity: words.count + 3)
  for (index, word) in words.enumerated() { list[3 + index] = word }
  VaLists.all.lock.withLock { VaLists.all.known[list] = args }
  nonisolated(unsafe) let old = list
  DispatchQueue.global().asyncAfter(deadline: .now() + 10) { VaLists.all.lock.withLock { VaLists.all.known[old] = nil }; old.deallocate() }
  #if arch(arm64)
  return CVaListPointer(__stack: list + 3, __gr_top: nil, __vr_top: nil, __gr_off: 0, __vr_off: 0)
  #else
  // How far the registers are used up, and where the stack and the registers are
  list[0] = 176 << 32 | 48; list[1] = Int(bitPattern: list + 3); list[2] = 0
  return CVaListPointer(_fromUnsafeMutablePointer: list)
  #endif
}
/// What a list was made from, for functions of Foundation that take objects out of it
func listedArguments(_ list: CVaListPointer) -> [any CVarArg] {
  #if arch(arm64)
  guard let first = withUnsafeBytes(of: list, { $0.load(as: UnsafeMutablePointer<Int>?.self) }) else { return [] }
  let key = first - 3
  #else
  let key = unsafeBitCast(list, to: UnsafeMutablePointer<Int>.self)
  #endif
  return VaLists.all.lock.withLock { VaLists.all.known[key] ?? [] }
}
extension NSPredicate { public convenience init(format: String, arguments list: CVaListPointer) { self.init(format: format, argumentArray: listedArguments(list)) } }
extension NSExpression { public convenience init(format: String, arguments list: CVaListPointer) { self.init(format: format, argumentArray: listedArguments(list)) } }
#endif
