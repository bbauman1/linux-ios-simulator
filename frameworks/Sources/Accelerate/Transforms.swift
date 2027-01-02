// Written by scripts/vdsp.py: Fourier transforms and biquad filters on pointers. Transform.swift and Biquad.swift do the work.
import Foundation

// MARK: Float
public struct DSPComplex: Sendable { public var real: Float, imag: Float; public init() { real = 0; imag = 0 }; public init(real: Float, imag: Float) { self.real = real; self.imag = imag } }
public struct DSPSplitComplex { public var realp: UnsafeMutablePointer<Float>, imagp: UnsafeMutablePointer<Float>; public init(realp: UnsafeMutablePointer<Float>, imagp: UnsafeMutablePointer<Float>) { self.realp = realp; self.imagp = imagp } }
public func vDSP_create_fftsetup(_ log2n: vDSP_Length, _ radix: FFTRadix) -> FFTSetup? { log2n < 31 ? Setup<Float>(most: Int(log2n)).id : nil }
public func vDSP_destroy_fftsetup(_ setup: FFTSetup?) { Setup<Float>.end(setup) }
public func vDSP_fft_zop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) {
  Setup<Float>.of(s).plan(1 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0)
}
public func vDSP_fft_zip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zop(s, c, ic, c, ic, log2n, way) }
public func vDSP_fft_zopt(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zop(s, a, ia, c, ic, log2n, way) }
public func vDSP_fft_zipt(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zop(s, c, ic, c, ic, log2n, way) }
/// Real numbers, the even ones in `realp` and the odd ones in `imagp`. The result is twice the mathematical one, with the last frequency in the first imaginary part.
public func vDSP_fft_zrop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) {
  guard log2n > 0 else { return }; real(Setup<Float>.of(s).plan(1 << (Int(log2n) - 1)), a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0)
}
public func vDSP_fft_zrip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zrop(s, c, ic, c, ic, log2n, way) }
public func vDSP_fft_zropt(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zrop(s, a, ia, c, ic, log2n, way) }
public func vDSP_fft_zript(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zrop(s, c, ic, c, ic, log2n, way) }
/// Several signals; `ima` and `imc` lead from one to the next.
public func vDSP_fftm_zop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ ima: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) {
  for i in 0..<Int(m) { var x = DSPSplitComplex(realp: a.pointee.realp + i * ima, imagp: a.pointee.imagp + i * ima), y = DSPSplitComplex(realp: c.pointee.realp + i * imc, imagp: c.pointee.imagp + i * imc); vDSP_fft_zop(s, &x, ia, &y, ic, log2n, way) }
}
public func vDSP_fftm_zip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) { vDSP_fftm_zop(s, c, ic, imc, c, ic, imc, log2n, m, way) }
public func vDSP_fftm_zrop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ ima: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) {
  for i in 0..<Int(m) { var x = DSPSplitComplex(realp: a.pointee.realp + i * ima, imagp: a.pointee.imagp + i * ima), y = DSPSplitComplex(realp: c.pointee.realp + i * imc, imagp: c.pointee.imagp + i * imc); vDSP_fft_zrop(s, &x, ia, &y, ic, log2n, way) }
}
public func vDSP_fftm_zrip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) { vDSP_fftm_zrop(s, c, ic, imc, c, ic, imc, log2n, m, way) }
/// Rows of 2 to the power of `log0` columns. A row stride of 0 means that rows follow each other.
public func vDSP_fft2d_zop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia0: vDSP_Stride, _ ia1: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) {
  let across = 1 << Int(log0), down = 1 << Int(log1), rowA = ia1 == 0 ? across * ia0 : ia1, rowC = ic1 == 0 ? across * ic0 : ic1
  vDSP_fftm_zop(s, a, ia0, rowA, c, ic0, rowC, log0, vDSP_Length(down), way); vDSP_fftm_zip(s, c, rowC, ic0, log1, vDSP_Length(across), way)
}
public func vDSP_fft2d_zip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) { vDSP_fft2d_zop(s, c, ic0, ic1, c, ic0, ic1, log0, log1, way) }
/// Real numbers. The first column holds two real columns, each packed as first and last frequency, then pairs of real and imaginary parts.
public func vDSP_fft2d_zrop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia0: vDSP_Stride, _ ia1: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) {
  let across = 1 << (Int(log0) - 1), down = 1 << Int(log1), rowA = ia1 == 0 ? across * ia0 : ia1, rowC = ic1 == 0 ? across * ic0 : ic1
  func columns() {
    var rest = DSPSplitComplex(realp: c.pointee.realp + ic0, imagp: c.pointee.imagp + ic0); vDSP_fftm_zip(s, &rest, rowC, ic0, log1, vDSP_Length(across - 1), way)
    guard log1 > 0 else { return }
    for one in [c.pointee.realp, c.pointee.imagp] {
      var pair = DSPSplitComplex(realp: one, imagp: one + rowC); vDSP_fft_zrip(s, &pair, 2 * rowC, log1, way)
      if way > 0 { for i in 0..<down { one[i * rowC] /= 2 } }
    }
  }
  if way > 0 { vDSP_fftm_zrop(s, a, ia0, rowA, c, ic0, rowC, log0, vDSP_Length(down), way); columns() }
  else { for y in 0..<down { for x in 0..<across { c.pointee.realp[y * rowC + x * ic0] = a.pointee.realp[y * rowA + x * ia0]; c.pointee.imagp[y * rowC + x * ic0] = a.pointee.imagp[y * rowA + x * ia0] } }; columns(); vDSP_fftm_zrip(s, c, ic0, rowC, log0, vDSP_Length(down), way) }
}
public func vDSP_fft2d_zrip(_ s: FFTSetup, _ c: UnsafePointer<DSPSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) { vDSP_fft2d_zrop(s, c, ic0, ic1, c, ic0, ic1, log0, log1, way) }
/// 3 and 5 times a power of two
public func vDSP_fft3_zop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { Setup<Float>.of(s).plan(3 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0) }
public func vDSP_fft5_zop(_ s: FFTSetup, _ a: UnsafePointer<DSPSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { Setup<Float>.of(s).plan(5 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0) }

public func vDSP_DFT_zop_CreateSetup(_ previous: vDSP_DFT_Setup?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction) -> vDSP_DFT_Setup? { dftLength(length, 8) ? Setup<Float>(length: Int(length), .complex, back: way == .INVERSE).id : nil }
/// `length` counts the real numbers; every array has half as many.
public func vDSP_DFT_zrop_CreateSetup(_ previous: vDSP_DFT_Setup?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction) -> vDSP_DFT_Setup? { dftLength(length, 16) ? Setup<Float>(length: Int(length) / 2, .real, back: way == .INVERSE).id : nil }
public func vDSP_DFT_DestroySetup(_ setup: vDSP_DFT_Setup?) { Setup<Float>.end(setup) }
public func vDSP_DFT_Execute(_ s: vDSP_DFT_Setup, _ ir: UnsafePointer<Float>, _ ii: UnsafePointer<Float>, _ or: UnsafeMutablePointer<Float>, _ oi: UnsafeMutablePointer<Float>) {
  let s = Setup<Float>.of(s); if s.kind == .real { real(s.plan(s.length), ir, ii, 1, or, oi, 1, back: s.back) } else { s.plan(s.length).run(ir, ii, 1, or, oi, 1, back: s.back) }
}
public func vDSP_DFT_Interleaved_CreateSetup(_ previous: vDSP_DFT_Interleaved_Setup?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction, _ kind: vDSP_DFT_RealtoComplex) -> vDSP_DFT_Interleaved_Setup? { dftLength(length, 4) ? Setup<Float>(length: Int(length), kind == .interleaved_RealtoComplex ? .real : .complex, back: way == .INVERSE).id : nil }
public func vDSP_DFT_Interleaved_DestroySetup(_ setup: vDSP_DFT_Interleaved_Setup?) { Setup<Float>.end(setup) }
public func vDSP_DFT_Interleaved_Execute(_ s: vDSP_DFT_Interleaved_Setup, _ a: UnsafePointer<DSPComplex>, _ c: UnsafeMutablePointer<DSPComplex>) {
  let s = Setup<Float>.of(s), n = 2 * s.length
  a.withMemoryRebound(to: Float.self, capacity: n) { a in c.withMemoryRebound(to: Float.self, capacity: n) { c in if s.kind == .real { real(s.plan(s.length), a, a + 1, 2, c, c + 1, 2, back: s.back) } else { s.plan(s.length).run(a, a + 1, 2, c, c + 1, 2, back: s.back) } } }
}

// MARK: Double
public struct DSPDoubleComplex: Sendable { public var real: Double, imag: Double; public init() { real = 0; imag = 0 }; public init(real: Double, imag: Double) { self.real = real; self.imag = imag } }
public struct DSPDoubleSplitComplex { public var realp: UnsafeMutablePointer<Double>, imagp: UnsafeMutablePointer<Double>; public init(realp: UnsafeMutablePointer<Double>, imagp: UnsafeMutablePointer<Double>) { self.realp = realp; self.imagp = imagp } }
public func vDSP_create_fftsetupD(_ log2n: vDSP_Length, _ radix: FFTRadix) -> FFTSetupD? { log2n < 31 ? Setup<Double>(most: Int(log2n)).id : nil }
public func vDSP_destroy_fftsetupD(_ setup: FFTSetupD?) { Setup<Double>.end(setup) }
public func vDSP_fft_zopD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) {
  Setup<Double>.of(s).plan(1 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0)
}
public func vDSP_fft_zipD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zopD(s, c, ic, c, ic, log2n, way) }
public func vDSP_fft_zoptD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPDoubleSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zopD(s, a, ia, c, ic, log2n, way) }
public func vDSP_fft_ziptD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPDoubleSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zopD(s, c, ic, c, ic, log2n, way) }
/// Real numbers, the even ones in `realp` and the odd ones in `imagp`. The result is twice the mathematical one, with the last frequency in the first imaginary part.
public func vDSP_fft_zropD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) {
  guard log2n > 0 else { return }; real(Setup<Double>.of(s).plan(1 << (Int(log2n) - 1)), a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0)
}
public func vDSP_fft_zripD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zropD(s, c, ic, c, ic, log2n, way) }
public func vDSP_fft_zroptD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPDoubleSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zropD(s, a, ia, c, ic, log2n, way) }
public func vDSP_fft_zriptD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ temporary: UnsafePointer<DSPDoubleSplitComplex>, _ log2n: vDSP_Length, _ way: FFTDirection) { vDSP_fft_zropD(s, c, ic, c, ic, log2n, way) }
/// Several signals; `ima` and `imc` lead from one to the next.
public func vDSP_fftm_zopD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ ima: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) {
  for i in 0..<Int(m) { var x = DSPDoubleSplitComplex(realp: a.pointee.realp + i * ima, imagp: a.pointee.imagp + i * ima), y = DSPDoubleSplitComplex(realp: c.pointee.realp + i * imc, imagp: c.pointee.imagp + i * imc); vDSP_fft_zopD(s, &x, ia, &y, ic, log2n, way) }
}
public func vDSP_fftm_zipD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) { vDSP_fftm_zopD(s, c, ic, imc, c, ic, imc, log2n, m, way) }
public func vDSP_fftm_zropD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ ima: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) {
  for i in 0..<Int(m) { var x = DSPDoubleSplitComplex(realp: a.pointee.realp + i * ima, imagp: a.pointee.imagp + i * ima), y = DSPDoubleSplitComplex(realp: c.pointee.realp + i * imc, imagp: c.pointee.imagp + i * imc); vDSP_fft_zropD(s, &x, ia, &y, ic, log2n, way) }
}
public func vDSP_fftm_zripD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ imc: vDSP_Stride, _ log2n: vDSP_Length, _ m: vDSP_Length, _ way: FFTDirection) { vDSP_fftm_zropD(s, c, ic, imc, c, ic, imc, log2n, m, way) }
/// Rows of 2 to the power of `log0` columns. A row stride of 0 means that rows follow each other.
public func vDSP_fft2d_zopD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia0: vDSP_Stride, _ ia1: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) {
  let across = 1 << Int(log0), down = 1 << Int(log1), rowA = ia1 == 0 ? across * ia0 : ia1, rowC = ic1 == 0 ? across * ic0 : ic1
  vDSP_fftm_zopD(s, a, ia0, rowA, c, ic0, rowC, log0, vDSP_Length(down), way); vDSP_fftm_zipD(s, c, rowC, ic0, log1, vDSP_Length(across), way)
}
public func vDSP_fft2d_zipD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) { vDSP_fft2d_zopD(s, c, ic0, ic1, c, ic0, ic1, log0, log1, way) }
/// Real numbers. The first column holds two real columns, each packed as first and last frequency, then pairs of real and imaginary parts.
public func vDSP_fft2d_zropD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia0: vDSP_Stride, _ ia1: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) {
  let across = 1 << (Int(log0) - 1), down = 1 << Int(log1), rowA = ia1 == 0 ? across * ia0 : ia1, rowC = ic1 == 0 ? across * ic0 : ic1
  func columns() {
    var rest = DSPDoubleSplitComplex(realp: c.pointee.realp + ic0, imagp: c.pointee.imagp + ic0); vDSP_fftm_zipD(s, &rest, rowC, ic0, log1, vDSP_Length(across - 1), way)
    guard log1 > 0 else { return }
    for one in [c.pointee.realp, c.pointee.imagp] {
      var pair = DSPDoubleSplitComplex(realp: one, imagp: one + rowC); vDSP_fft_zripD(s, &pair, 2 * rowC, log1, way)
      if way > 0 { for i in 0..<down { one[i * rowC] /= 2 } }
    }
  }
  if way > 0 { vDSP_fftm_zropD(s, a, ia0, rowA, c, ic0, rowC, log0, vDSP_Length(down), way); columns() }
  else { for y in 0..<down { for x in 0..<across { c.pointee.realp[y * rowC + x * ic0] = a.pointee.realp[y * rowA + x * ia0]; c.pointee.imagp[y * rowC + x * ic0] = a.pointee.imagp[y * rowA + x * ia0] } }; columns(); vDSP_fftm_zripD(s, c, ic0, rowC, log0, vDSP_Length(down), way) }
}
public func vDSP_fft2d_zripD(_ s: FFTSetupD, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic0: vDSP_Stride, _ ic1: vDSP_Stride, _ log0: vDSP_Length, _ log1: vDSP_Length, _ way: FFTDirection) { vDSP_fft2d_zropD(s, c, ic0, ic1, c, ic0, ic1, log0, log1, way) }
/// 3 and 5 times a power of two
public func vDSP_fft3_zopD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { Setup<Double>.of(s).plan(3 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0) }
public func vDSP_fft5_zopD(_ s: FFTSetupD, _ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: vDSP_Stride, _ c: UnsafePointer<DSPDoubleSplitComplex>, _ ic: vDSP_Stride, _ log2n: vDSP_Length, _ way: FFTDirection) { Setup<Double>.of(s).plan(5 << Int(log2n)).run(a.pointee.realp, a.pointee.imagp, ia, c.pointee.realp, c.pointee.imagp, ic, back: way < 0) }

public func vDSP_DFT_zop_CreateSetupD(_ previous: vDSP_DFT_SetupD?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction) -> vDSP_DFT_SetupD? { dftLength(length, 8) ? Setup<Double>(length: Int(length), .complex, back: way == .INVERSE).id : nil }
/// `length` counts the real numbers; every array has half as many.
public func vDSP_DFT_zrop_CreateSetupD(_ previous: vDSP_DFT_SetupD?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction) -> vDSP_DFT_SetupD? { dftLength(length, 16) ? Setup<Double>(length: Int(length) / 2, .real, back: way == .INVERSE).id : nil }
public func vDSP_DFT_DestroySetupD(_ setup: vDSP_DFT_SetupD?) { Setup<Double>.end(setup) }
public func vDSP_DFT_ExecuteD(_ s: vDSP_DFT_SetupD, _ ir: UnsafePointer<Double>, _ ii: UnsafePointer<Double>, _ or: UnsafeMutablePointer<Double>, _ oi: UnsafeMutablePointer<Double>) {
  let s = Setup<Double>.of(s); if s.kind == .real { real(s.plan(s.length), ir, ii, 1, or, oi, 1, back: s.back) } else { s.plan(s.length).run(ir, ii, 1, or, oi, 1, back: s.back) }
}
public func vDSP_DFT_Interleaved_CreateSetupD(_ previous: vDSP_DFT_Interleaved_SetupD?, _ length: vDSP_Length, _ way: vDSP_DFT_Direction, _ kind: vDSP_DFT_RealtoComplex) -> vDSP_DFT_Interleaved_SetupD? { dftLength(length, 4) ? Setup<Double>(length: Int(length), kind == .interleaved_RealtoComplex ? .real : .complex, back: way == .INVERSE).id : nil }
public func vDSP_DFT_Interleaved_DestroySetupD(_ setup: vDSP_DFT_Interleaved_SetupD?) { Setup<Double>.end(setup) }
public func vDSP_DFT_Interleaved_ExecuteD(_ s: vDSP_DFT_Interleaved_SetupD, _ a: UnsafePointer<DSPDoubleComplex>, _ c: UnsafeMutablePointer<DSPDoubleComplex>) {
  let s = Setup<Double>.of(s), n = 2 * s.length
  a.withMemoryRebound(to: Double.self, capacity: n) { a in c.withMemoryRebound(to: Double.self, capacity: n) { c in if s.kind == .real { real(s.plan(s.length), a, a + 1, 2, c, c + 1, 2, back: s.back) } else { s.plan(s.length).run(a, a + 1, 2, c, c + 1, 2, back: s.back) } } }
}
public func vDSP_DCT_CreateSetup(_ previous: vDSP_DFT_Setup?, _ length: vDSP_Length, _ type: vDSP_DCT_Type) -> vDSP_DFT_Setup? { dftLength(length, 16) ? Setup<Float>(length: Int(length), type == .II ? .cosine2 : type == .III ? .cosine3 : .cosine4, back: false).id : nil }
public func vDSP_DCT_Execute(_ s: vDSP_DFT_Setup, _ a: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>) { cosine(Setup<Float>.of(s), a, c) }

// MARK: Float
/// Five numbers for each section: b0, b1, b2, a1 and a2.
public func vDSP_biquad_CreateSetup(_ coefficients: UnsafePointer<Double>, _ sections: vDSP_Length) -> vDSP_biquad_Setup? { sections == 0 ? nil : Biquad<Float>(coefficients, sections: Int(sections), channels: 1).id }
public func vDSP_biquad_DestroySetup(_ setup: vDSP_biquad_Setup?) { Biquad<Float>.end(setup) }
/// `delay` holds the last two inputs, then the last two outputs of each section.
public func vDSP_biquad(_ s: vDSP_biquad_Setup, _ delay: UnsafeMutablePointer<Float>, _ x: UnsafePointer<Float>, _ ix: vDSP_Stride, _ y: UnsafeMutablePointer<Float>, _ iy: vDSP_Stride, _ n: vDSP_Length) { Biquad<Float>.of(s).run(0, delay, x, ix, y, iy, Int(n)) }
/// Several channels, each with coefficients of its own: section by section, and channel by channel in each. The setup keeps the state.
public func vDSP_biquadm_CreateSetup(_ coefficients: UnsafePointer<Double>, _ sections: vDSP_Length, _ channels: vDSP_Length) -> vDSP_biquadm_Setup? { sections == 0 || channels == 0 ? nil : Biquad<Float>(coefficients, sections: Int(sections), channels: Int(channels)).id }
public func vDSP_biquadm_DestroySetup(_ setup: vDSP_biquadm_Setup?) { Biquad<Float>.end(setup) }
public func vDSP_biquadm_ResetState(_ s: vDSP_biquadm_Setup) { let s = Biquad<Float>.of(s); for i in s.state.indices { s.state[i] = 0 } }
public func vDSP_biquadm_CopyState(_ to: vDSP_biquadm_Setup, _ from: UnsafePointer<OpaquePointer>) { Biquad<Float>.of(to).state = Biquad<Float>.of(from.pointee).state }
public func vDSP_biquadm(_ s: vDSP_biquadm_Setup, _ x: UnsafeMutablePointer<UnsafePointer<Float>>, _ ix: vDSP_Stride, _ y: UnsafeMutablePointer<UnsafeMutablePointer<Float>>, _ iy: vDSP_Stride, _ n: vDSP_Length) {
  Biquad<Float>.of(s).run(x, ix, y, iy, Int(n))
}
public func vDSP_biquadm_SetCoefficientsDouble(_ s: vDSP_biquadm_Setup, _ new: UnsafePointer<Double>, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Float>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels)) }
public func vDSP_biquadm_SetTargetsDouble(_ s: vDSP_biquadm_Setup, _ new: UnsafePointer<Double>, _ rate: Float, _ limit: Float, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Float>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels), rate: rate, limit: limit) }
public func vDSP_biquadm_SetCoefficientsSingle(_ s: vDSP_biquadm_Setup, _ new: UnsafePointer<Float>, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Float>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels)) }
public func vDSP_biquadm_SetTargetsSingle(_ s: vDSP_biquadm_Setup, _ new: UnsafePointer<Float>, _ rate: Float, _ limit: Float, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Float>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels), rate: rate, limit: limit) }
public func vDSP_biquadm_SetActiveFilters(_ s: vDSP_biquadm_Setup, _ on: UnsafePointer<Bool>) { let s = Biquad<Float>.of(s); for i in 0..<s.sections { s.active[i] = on[i] } }

// MARK: Double
/// Five numbers for each section: b0, b1, b2, a1 and a2.
public func vDSP_biquad_CreateSetupD(_ coefficients: UnsafePointer<Double>, _ sections: vDSP_Length) -> vDSP_biquad_SetupD? { sections == 0 ? nil : Biquad<Double>(coefficients, sections: Int(sections), channels: 1).id }
public func vDSP_biquad_DestroySetupD(_ setup: vDSP_biquad_SetupD?) { Biquad<Double>.end(setup) }
/// `delay` holds the last two inputs, then the last two outputs of each section.
public func vDSP_biquadD(_ s: vDSP_biquad_SetupD, _ delay: UnsafeMutablePointer<Double>, _ x: UnsafePointer<Double>, _ ix: vDSP_Stride, _ y: UnsafeMutablePointer<Double>, _ iy: vDSP_Stride, _ n: vDSP_Length) { Biquad<Double>.of(s).run(0, delay, x, ix, y, iy, Int(n)) }
/// Several channels, each with coefficients of its own: section by section, and channel by channel in each. The setup keeps the state.
public func vDSP_biquadm_CreateSetupD(_ coefficients: UnsafePointer<Double>, _ sections: vDSP_Length, _ channels: vDSP_Length) -> vDSP_biquadm_SetupD? { sections == 0 || channels == 0 ? nil : Biquad<Double>(coefficients, sections: Int(sections), channels: Int(channels)).id }
public func vDSP_biquadm_DestroySetupD(_ setup: vDSP_biquadm_SetupD?) { Biquad<Double>.end(setup) }
public func vDSP_biquadm_ResetStateD(_ s: vDSP_biquadm_SetupD) { let s = Biquad<Double>.of(s); for i in s.state.indices { s.state[i] = 0 } }
public func vDSP_biquadm_CopyStateD(_ to: vDSP_biquadm_SetupD, _ from: UnsafePointer<OpaquePointer>) { Biquad<Double>.of(to).state = Biquad<Double>.of(from.pointee).state }
public func vDSP_biquadmD(_ s: vDSP_biquadm_SetupD, _ x: UnsafeMutablePointer<UnsafePointer<Double>>, _ ix: vDSP_Stride, _ y: UnsafeMutablePointer<UnsafeMutablePointer<Double>>, _ iy: vDSP_Stride, _ n: vDSP_Length) {
  Biquad<Double>.of(s).run(x, ix, y, iy, Int(n))
}
public func vDSP_biquadm_SetCoefficientsDoubleD(_ s: vDSP_biquadm_SetupD, _ new: UnsafePointer<Double>, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Double>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels)) }
public func vDSP_biquadm_SetTargetsDoubleD(_ s: vDSP_biquadm_SetupD, _ new: UnsafePointer<Double>, _ rate: Float, _ limit: Float, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Double>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels), rate: rate, limit: limit) }
public func vDSP_biquadm_SetCoefficientsSingleD(_ s: vDSP_biquadm_SetupD, _ new: UnsafePointer<Float>, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Double>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels)) }
public func vDSP_biquadm_SetTargetsSingleD(_ s: vDSP_biquadm_SetupD, _ new: UnsafePointer<Float>, _ rate: Float, _ limit: Float, _ section: vDSP_Length, _ channel: vDSP_Length, _ sections: vDSP_Length, _ channels: vDSP_Length) { Biquad<Double>.of(s).set(new, Int(section), Int(channel), Int(sections), Int(channels), rate: rate, limit: limit) }
public func vDSP_biquadm_SetActiveFiltersD(_ s: vDSP_biquadm_SetupD, _ on: UnsafePointer<Bool>) { let s = Biquad<Double>.of(s); for i in 0..<s.sections { s.active[i] = on[i] } }
