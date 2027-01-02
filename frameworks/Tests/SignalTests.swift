import Accelerate
import Foundation

private func near<T: BinaryFloatingPoint>(_ a: [T], _ b: [T], _ off: Double = 1e-4, _ what: String, line: Int = #line) { check(a.count == b.count && zip(a, b).allSatisfy { abs(Double($0) - Double($1)) <= off * max(1, abs(Double($1))) }, "\(what): got \(a.prefix(8)), expected \(b.prefix(8))", line: line) }
private func noise(_ n: Int, _ seed: Int = 1) -> [Double] { var x = UInt64(seed) &* 0x9E3779B97F4A7C15; return (0..<n).map { _ in x = x &* 6364136223846793005 &+ 1442695040888963407; return Double(x >> 40) / 16777216 - 0.5 } }
/// The transform by its definition
private func slow(_ re: [Double], _ im: [Double], _ way: Double = -1) -> ([Double], [Double]) {
  let n = re.count; var x = [Double](), y = x
  for k in 0..<n { var a = 0.0, b = 0.0; for j in 0..<n { let t = way * 2 * Double.pi * Double(j * k % n) / Double(n), c = cos(t), s = sin(t); a += re[j] * c - im[j] * s; b += re[j] * s + im[j] * c }; x.append(a); y.append(b) }
  return (x, y)
}
@main struct SignalTests {
  static func main() { vectors(); arrays(); force(); transforms(); cosines(); filters(); finish("Signal") }

  static func vectors() {
    let a: [Float] = [1, -2, 3, -4], b: [Float] = [5, 6, 7, 8]; var r = [Float](repeating: 0, count: 4), x: Float = 0, i: vDSP_Length = 0
    vDSP_vsub(a, 1, b, 1, &r, 1, 4); same(r, [4, 8, 4, 12], "second minus first"); vDSP_vdiv(a, 1, b, 1, &r, 1, 4); near(r, [5, -3, 7 / 3, -2], 1e-6, "second by first")
    vDSP_vma(a, 1, b, 1, a, 1, &r, 1, 4); same(r, [6, -14, 24, -36], "vma"); vDSP_maxvi(a, 2, &x, &i, 2); same([x, Float(i)], [3, 2], "index counts the stride"); vDSP_minmgvi(b, 1, &x, &i, 4); same([x, Float(i)], [5, 0], "smallest")
    r = [0, 0, 0, 0]; vDSP_vadd(a, 2, b, 2, &r, 2, 2); same(r, [6, 0, 10, 0], "strides")
    var s: Float = 1; vDSP_vrsum(b, 1, &s, &r, 1, 4); same(r, [0, 6, 13, 21], "running sum"); vDSP_vtrapz(b, 1, &s, &r, 1, 4); same(r, [0, 5.5, 12, 19.5], "trapezoids"); vDSP_vswsum(b, 1, &r, 1, 3, 2); same(Array(r[..<3]), [11, 13, 15], "sliding sum")
    var at: Float = 1, step: Float = 0.5; vDSP_vrampmul(b, 1, &at, &step, &r, 1, 4); same(r, [5, 9, 14, 20], "ramp"); same(at, 3, "the ramp goes on")
    var order: [vDSP_Length] = [0, 1, 2, 3]; vDSP_vsorti(a, &order, nil, 4, 1); same(order, [3, 1, 0, 2], "sorted indices"); r = a; vDSP_vsort(&r, 4, -1); same(r, [3, 1, -2, -4], "downwards"); vDSP_vrvrs(&r, 1, 4); same(r, [-4, -2, 1, 3], "reversed")
    var m = [Double](repeating: 0, count: 4); vDSP_mmulD([1, 2, 3, 4, 5, 6], 1, [1, 2, 3, 4, 5, 6], 1, &m, 1, 2, 2, 3); same(m, [22, 28, 49, 64], "matrices"); var t = [Double](repeating: 0, count: 6); vDSP_mtransD([1, 2, 3, 4, 5, 6], 1, &t, 1, 3, 2); same(t, [1, 4, 2, 5, 3, 6], "transposed")
    var bytes = [UInt8](repeating: 0, count: 4); vDSP_vfixru8([1.5, 2.5, 300, -5], 1, &bytes, 1, 4); same(bytes, [2, 2, 255, 0], "rounded")
    var c: Float = 0, n: vDSP_Length = 0; vDSP_nzcros(a, 1, 10, &n, &i, 4); same(i, 3, "sign changes"); vDSP_dotpr(a, 1, b, 1, &c, 4); same(c, -18, "dot")
    // Complex
    var re: [Float] = [1, 2], im: [Float] = [3, 4], re2: [Float] = [5, 6], im2: [Float] = [7, 8], or: [Float] = [0, 0], oi = or
    re.withUnsafeMutableBufferPointer { re in im.withUnsafeMutableBufferPointer { im in re2.withUnsafeMutableBufferPointer { re2 in im2.withUnsafeMutableBufferPointer { im2 in or.withUnsafeMutableBufferPointer { or in oi.withUnsafeMutableBufferPointer { oi in
      var a = DSPSplitComplex(realp: re.baseAddress!, imagp: im.baseAddress!), b = DSPSplitComplex(realp: re2.baseAddress!, imagp: im2.baseAddress!), c = DSPSplitComplex(realp: or.baseAddress!, imagp: oi.baseAddress!)
      vDSP_zvmul(&a, 1, &b, 1, &c, 1, 2, 1); same(Array(or) + Array(oi), [-16, -20, 22, 40], "complex product"); vDSP_zvmul(&a, 1, &b, 1, &c, 1, 2, -1); same(Array(or) + Array(oi), [26, 44, -8, -8], "conjugate product")
      vDSP_zvdiv(&b, 1, &a, 1, &c, 1, 2); near(Array(or) + Array(oi), [26.0 / 74, 0.44, 8.0 / 74, 0.08], 1e-6, "complex quotient")
      var pairs = [DSPComplex](repeating: .init(), count: 2); vDSP_ztoc(&a, 1, &pairs, 2, 2); same(pairs.flatMap { [$0.real, $0.imag] }, [1, 3, 2, 4], "interleaved"); vDSP_ctoz(pairs, 2, &c, 1, 2); same(Array(or) + Array(oi), [1, 2, 3, 4], "split"); vDSP_zdotpr(&a, 1, &b, 1, &c, 2); same([or[0], oi[0]], [-36, 62], "complex dot")
    } } } } } }
  }
  static func arrays() {
    let a = [1.0, -2, 3, -4], b = [5.0, 6, 7, 8]
    same(vDSP.add(a, b), [6, 4, 10, 4], "add"); same(vDSP.subtract(a, b), [-4, -8, -4, -12], "subtract"); same(vDSP.divide(b, a), [5, -3, 7.0 / 3, -2], "divide"); same(vDSP.multiply(2, a), [2, -4, 6, -8], "by a number")
    same(vDSP.add(multiplication: (a, b), 1), [6, -11, 22, -31], "product and number"); same(vDSP.multiply(addition: (a, b), a), [6, -8, 30, -16], "sum times"); same(vDSP.add(multiplication: (a, 2), multiplication: (b, 3)), [17, 14, 27, 16], "two products")
    var r = [Double](repeating: 0, count: 4); vDSP.maximum(a, b, result: &r); same(r, b, "maximum"); same(vDSP.sum(a), -2, "sum"); same(vDSP.mean(a), -0.5, "mean"); same(vDSP.indexOfMaximum(a).0, 2, "index"); same(vDSP.countZeroCrossings(a), 3, "crossings")
    same(vDSP.clip(a, to: -1...2), [1, -1, 2, -1], "clip"); same(vDSP.threshold(a, to: 0, with: .zeroFill), [1, 0, 3, 0], "zero fill"); same(vDSP.threshold(a, to: 0, with: .signedConstant(9)), [9, -9, 9, -9], "constant"); same(vDSP.threshold(a, to: -3, with: .clampToThreshold), [1, -2, 3, -3], "clamp"); same(vDSP.limit(a, limit: 0, withOutputConstant: 2), [2, -2, 2, -2], "limit")
    near(vDSP.normalize(b), [-1.3416, -0.4472, 0.4472, 1.3416], 1e-3, "normalize"); near([vDSP.standardDeviation(b)], [1.1180], 1e-3, "deviation"); same(vDSP.ramp(in: 0...3, count: 4) as [Double], [0, 1, 2, 3], "ramp"); same(vDSP.ramp(withInitialValue: Float(1), increment: 2, count: 3), [1, 3, 5], "ramp by steps")
    same(vDSP.convolve([1.0, 2, 3, 4], withKernel: [1.0, 10]), [12, 23, 34], "convolved"); same(vDSP.correlate([1.0, 2, 3, 4], withKernel: [1.0, 10]), [21, 32, 43], "correlated"); same(vDSP.downsample([1.0, 2, 3, 4, 5], decimationFactor: 2, filter: [0.5, 0.5]), [1.5, 3.5], "downsampled"); same(vDSP.slidingWindowSum(b, usingWindowLength: 2), [11, 13, 15], "sliding")
    same(vDSP.evaluatePolynomial(usingCoefficients: [2.0, 3, 4], withVariables: [0.0, 1, 2]), [4, 9, 18], "polynomial"); same(vDSP.linearInterpolate(elementsOf: b, using: [0.5, 2.25]), [5.5, 7.25], "interpolated"); same(vDSP.linearInterpolate(values: [0.0, 10], atIndices: [0.0, 4]), [0, 2.5, 5, 7.5, 10], "generated"); same(vDSP.gather(b, indices: [UInt(4), 1]), [8, 5], "gathered"); same(vDSP.compress(b, gatingVector: [1.0, 0, 0, 1], nonZeroGatingCount: nil), [5, 8], "compressed")
    same(vDSP.floatingPointToInteger([1.7, -1.7], integerType: Int32.self, rounding: .towardZero), [1, -1], "whole"); same(vDSP.integerToFloatingPoint([UInt8(3), 4], floatingPointType: Float.self), [3, 4], "from whole"); same(vDSP.floatToDouble([1, 2]), [1, 2], "to double"); near(vDSP.rectangularToPolar([3.0, 4]), [5, 0.9273], 1e-4, "polar"); near(vDSP.powerToDecibels([100.0, 1], zeroReference: 1), [20, 0], 1e-9, "decibels")
    same(vDSP.convolve([1.0, 2, 3, 4, 5, 6, 7, 8, 9], rowCount: 3, columnCount: 3, with3x3Kernel: [0.0, 0, 0, 0, 2, 0, 0, 0, 1]), [0, 0, 0, 0, 19, 0, 0, 0, 0], "picture filter"); same(vDSP.window(ofType: Double.self, usingSequence: .hanningDenormalized, count: 4, isHalfWindow: false).map { ($0 * 1000).rounded() }, [0, 500, 1000, 500], "Hann window")
    var sorted = a; vDSP.sort(&sorted, sortOrder: .ascending); same(sorted, [-4, -2, 1, 3], "sorted"); vDSP.fill(&sorted, with: 7); same(sorted, [7, 7, 7, 7], "filled"); same(vDSP.sum(a[1...2]), 1, "part of an array"); same(vDSP.taperedMerge([0.0, 0, 0], [10.0, 10, 10]), [0, 5, 10], "merged")
  }
  static func force() {
    let x: [Float] = [0.1, 0.5, 0.9]; near(vForce.sin(x), x.map { Foundation.sin($0) }, 1e-6, "sin"); near(vForce.pow(bases: x, exponents: [2, 2, 2]), [0.01, 0.25, 0.81], 1e-6, "pow"); near(vForce.sinPi([0.5, 1, 1.5] as [Double]), [1, 0, -1], 1e-12, "sin of pi"); near(vForce.atan2(x: [1.0, -1], y: [1.0, 0]), [.pi / 4, .pi], 1e-9, "atan2"); same(vForce.nearestInteger([0.5, 1.5, -2.6] as [Double]), [0, 2, -3], "nearest")
    var n: Int32 = 3, y = [Float](repeating: 0, count: 3); vvexpf(&y, x, &n); near(y, x.map { exp($0) }, 1e-6, "vvexpf"); var two: Float = 2; vvpowsf(&y, &two, x, &n); near(y, [0.01, 0.25, 0.81], 1e-6, "vvpowsf"); vvdivf(&y, [6, 8, 10], [2, 2, 5], &n); same(y, [3, 4, 2], "vvdivf"); vvfmodf(&y, [7, 8, 9], [4, 5, 6], &n); same(y, [3, 3, 3], "vvfmodf")
  }
  static func transforms() {
    // Complex, forward and back
    let setup = vDSP_create_fftsetupD(6, FFTRadix(kFFTRadix2))!; defer { vDSP_destroy_fftsetupD(setup) }
    for bits in 0...6 {
      let n = 1 << bits; var re = noise(n), im = noise(n, 2); let first = re, (x, y) = slow(re, im)
      re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in var z = DSPDoubleSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!); vDSP_fft_zipD(setup, &z, 1, UInt(bits), FFTDirection(FFT_FORWARD)); near(Array(r) + Array(i), x + y, 1e-9, "complex transform of \(n)"); vDSP_fft_zipD(setup, &z, 1, UInt(bits), -1); near(Array(r), first.map { $0 * Double(n) }, 1e-9, "and back, n times as large") } }
    }
    // Real, packed
    for bits in 1...6 {
      let n = 1 << bits, h = n / 2, signal = noise(n, 3), (x, y) = slow(signal, [Double](repeating: 0, count: n)); var re = (0..<h).map { signal[2 * $0] }, im = (0..<h).map { signal[2 * $0 + 1] }; let first = re
      re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in var z = DSPDoubleSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!); vDSP_fft_zripD(setup, &z, 1, UInt(bits), 1); near(Array(r), (0..<h).map { 2 * x[$0] }, 1e-9, "real transform of \(n)"); near(Array(i), [2 * x[h]] + (1..<max(h, 1)).map { 2 * y[$0] }, 1e-9, "imaginary parts, with the last frequency first"); vDSP_fft_zripD(setup, &z, 1, UInt(bits), -1); near(Array(r), first.map { $0 * Double(2 * n) }, 1e-9, "and back, 2n times as large") } }
    }
    // Other lengths
    for n in [8, 24, 40, 64, 120, 240, 256] {
      let re = noise(n, 4), im = noise(n, 5), (x, y) = slow(re, im); guard let one = vDSP_DFT_zop_CreateSetupD(nil, UInt(n), .FORWARD) else { check(false, "setup for \(n)"); continue }
      var r = re, i = im; vDSP_DFT_ExecuteD(one, re, im, &r, &i); near(r + i, x + y, 1e-9, "transform of \(n)"); vDSP_DFT_DestroySetupD(one)
    }
    check(vDSP_DFT_zop_CreateSetup(nil, 7, .FORWARD) == nil && vDSP_DFT_zop_CreateSetup(nil, 4, .FORWARD) == nil && vDSP_DFT_zop_CreateSetup(nil, 28, .FORWARD) == nil, "lengths that aren't possible")
    let signal = noise(48, 6), (x, y) = slow(signal, [Double](repeating: 0, count: 48)), one = try! vDSP.DiscreteFourierTransform(count: 48, direction: .forward, transformType: .complexReal, ofType: Double.self), out = one.transform(real: (0..<24).map { signal[2 * $0] }, imaginary: (0..<24).map { signal[2 * $0 + 1] })
    near(out.real, (0..<24).map { 2 * x[$0] }, 1e-9, "real DFT"); near(out.imaginary, [2 * x[24]] + (1..<24).map { 2 * y[$0] }, 1e-9, "real DFT, imaginary"); do { _ = try vDSP.DiscreteFourierTransform(count: 7, direction: .forward, transformType: .complexComplex, ofType: Float.self); check(false, "7") } catch { check(error is vDSP.DFTError, "error") }
    let pairs = try! vDSP.DiscreteFourierTransform(count: 8, direction: .forward, transformType: .complexComplex, ofType: DSPComplex.self).transform(input: (0..<8).map { DSPComplex(real: Float($0), imag: 0) }); near(pairs.map(\.real), [28, -4, -4, -4, -4, -4, -4, -4], 1e-5, "interleaved")
    // The class
    let n = 1024, wave = (0..<n).map { Float(sin(2 * Double.pi * 50 * Double($0) / 1024)) }; var ir = [Float](repeating: 0, count: 512), ii = ir, or = ir, oi = ir; let fft = vDSP.FFT(log2n: 10, radix: .radix2, ofType: DSPSplitComplex.self)!
    ir.withUnsafeMutableBufferPointer { ir in ii.withUnsafeMutableBufferPointer { ii in or.withUnsafeMutableBufferPointer { or in oi.withUnsafeMutableBufferPointer { oi in
      let a = DSPSplitComplex(realp: ir.baseAddress!, imagp: ii.baseAddress!); var b = DSPSplitComplex(realp: or.baseAddress!, imagp: oi.baseAddress!); for i in 0..<512 { ir[i] = wave[2 * i]; ii[i] = wave[2 * i + 1] }
      fft.forward(input: a, output: &b); let power = (0..<512).map { or[$0] * or[$0] + oi[$0] * oi[$0] }; same(vDSP.indexOfMaximum(power).0, 50, "the tone's frequency"); near([power[50].squareRoot()], [1024], 1e-3, "its strength"); var back = a; fft.inverse(input: b, output: &back); near(Array(ir), (0..<512).map { wave[2 * $0] * 2048 }, 2e-2, "back")
    } } } }
    // Two dimensions: against transforms of rows, then columns
    let w = 8, h = 4, picture = noise(w * h, 7); var full = [[Double]](), fullY = full
    for r in 0..<h { let (x, y) = slow(Array(picture[r * w..<r * w + w]), [Double](repeating: 0, count: w)); full.append(x); fullY.append(y) }
    for c in 0..<w { let (x, y) = slow(full.map { $0[c] }, fullY.map { $0[c] }); for r in 0..<h { full[r][c] = x[r]; fullY[r][c] = y[r] } }
    var re = (0..<16).map { picture[2 * $0] }, im = (0..<16).map { picture[2 * $0 + 1] }; let first = re
    re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in var z = DSPDoubleSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!); vDSP_fft2d_zripD(setup, &z, 1, 0, 3, 2, 1)
      for y in 0..<4 { for x in 1..<4 { near([r[y * 4 + x], i[y * 4 + x]], [2 * full[y][x], 2 * fullY[y][x]], 1e-9, "row \(y), column \(x)") } }
      near([r[0], r[4], r[8], r[12], i[0], i[4], i[8], i[12]], [2 * full[0][0], 2 * full[2][0], 2 * full[1][0], 2 * fullY[1][0], 2 * full[0][4], 2 * full[2][4], 2 * full[1][4], 2 * fullY[1][4]], 1e-9, "the packed column"); vDSP_fft2d_zripD(setup, &z, 1, 0, 3, 2, -1); near(Array(r), first.map { $0 * 64 }, 1e-9, "2D and back")
    } }
  }
  static func cosines() {
    for n in [16, 48, 64] { let a = noise(n, 8).map { Float($0) }; for kind in vDSP.DCTTransformType.allCases {
      let expected = (0..<n).map { k -> Float in Float((0..<n).reduce(0.0) { sum, j in let x = Double(a[j]), k = Double(k), j = Double(j), t = Double.pi / Double(n); switch kind { case .II: return sum + x * cos(k * (j + 0.5) * t); case .III: return sum + (j == 0 ? x / 2 : x * cos((k + 0.5) * j * t)); case .IV: return sum + x * cos((k + 0.5) * (j + 0.5) * t) } }) }
      near(vDSP.DCT(count: n, transformType: kind)!.transform(a), expected, 1e-4, "cosine transform \(kind) of \(n)")
    } }
  }
  static func filters() {
    let c = [0.2, 0.3, 0.1, -0.5, 0.25], x = noise(50, 9); var y = [Double](repeating: 0, count: 50); for i in 0..<50 { func at(_ a: [Double], _ i: Int) -> Double { i < 0 ? 0 : a[i] }; y[i] = c[0] * x[i] + c[1] * at(x, i - 1) + c[2] * at(x, i - 2) - c[3] * at(y, i - 1) - c[4] * at(y, i - 2) }
    let setup = vDSP_biquad_CreateSetupD(c, 1)!; var delay = [0.0, 0, 0, 0], r = [Double](repeating: 0, count: 50); vDSP_biquadD(setup, &delay, x, 1, &r, 1, 20); r.withUnsafeMutableBufferPointer { r in x.withUnsafeBufferPointer { vDSP_biquadD(setup, &delay, $0.baseAddress! + 20, 1, r.baseAddress! + 20, 1, 30) } }; near(r, y, 1e-12, "filtered in two parts"); same(delay, [x[48], x[49], r[48], r[49]], "what it remembers"); vDSP_biquad_DestroySetupD(setup)
    var half = [0.5, 0, 0, 0, 0, 0.5, 0, 0, 0, 0], ones = [Float](repeating: 1, count: 8), other = ones, made = [Float](repeating: 0, count: 8), made2 = made
    let many = vDSP_biquadm_CreateSetup(half, 1, 2)!; half = [1, 0, 0, 0, 0]; vDSP_biquadm_SetTargetsDouble(many, half, 0.5, 0.1, 0, 1, 1, 1)
    func round(_ n: vDSP_Length) { ones.withUnsafeMutableBufferPointer { a in other.withUnsafeMutableBufferPointer { b in made.withUnsafeMutableBufferPointer { c in made2.withUnsafeMutableBufferPointer { d in
      var x = [UnsafePointer(a.baseAddress!), UnsafePointer(b.baseAddress!)], y = [c.baseAddress!, d.baseAddress!]; vDSP_biquadm(many, &x, 1, &y, 1, n) } } } } }
    round(4); near(made.prefix(4).map(Double.init), [0.5, 0.5, 0.5, 0.5], 1e-6, "a channel without new targets stays"); near(made2.prefix(4).map(Double.init), [0.75, 0.875, 0.9375, 1], 1e-6, "a channel glides to its targets")
    vDSP_biquadm_SetActiveFilters(many, [false]); round(2); near(made.prefix(2).map(Double.init), [1, 1], 1e-6, "a section that is off passes the sound on")
    vDSP_biquadm_SetActiveFilters(many, [true]); vDSP_biquadm_SetCoefficientsSingle(many, [0.25, 0, 0, 0, 0], 0, 0, 1, 1); round(1); near([Double(made[0]), Double(made2[0])], [0.25, 1], 1e-6, "new numbers at once"); vDSP_biquadm_DestroySetup(many)
    var two = vDSP.Biquad(coefficients: c + [1, 0, 0, 0, 0], channelCount: 2, sectionCount: 1, ofType: Double.self)!; near(two.apply(input: x + x), y + x, 1e-12, "two channels"); near(vDSP.twoPoleTwoZeroFilter([0, 0] + x, coefficients: (c[0], c[1], c[2], c[3], c[4])), [0, 0] + y, 1e-12, "two poles, two zeros")
  }
}
