import Accelerate
import Foundation

private func noise(_ n: Int, _ seed: Int = 1) -> [Double] { var x = UInt64(seed) &* 0x9E3779B97F4A7C15; return (0..<n).map { _ in x = x &* 6364136223846793005 &+ 1442695040888963407; return Double(x >> 40) / 16777216 - 0.5 } }
/// Columns follow each other. a is m x p.
private func product(_ a: [Double], _ b: [Double], _ m: Int, _ p: Int, _ n: Int) -> [Double] { var out = [Double](repeating: 0, count: m * n); for r in 0..<m { for c in 0..<n { for k in 0..<p { out[c * m + r] += a[k * m + r] * b[c * p + k] } } }; return out }
private func turned(_ a: [Double], _ m: Int, _ n: Int) -> [Double] { var out = a; for r in 0..<m { for c in 0..<n { out[r * n + c] = a[c * m + r] } }; return out }
private func near(_ a: [Double], _ b: [Double], _ what: String, _ off: Double = 1e-9, line: Int = #line) { check(a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= off }, "\(what): got \(a.prefix(6)), expected \(b.prefix(6))", line: line) }
/// Numbers that are passed several times can't all be passed with &.
private func at<T>(_ x: T) -> UnsafeMutablePointer<T> { let one = UnsafeMutablePointer<T>.allocate(capacity: 1); one.initialize(to: x); return one }
private func unit(_ n: Int) -> [Double] { (0..<n * n).map { $0 % (n + 1) == 0 ? 1 : 0 } }

@main struct MatrixTests {
  static func main() { vectors(); products(); triangles(); solving(); eigen(); singular(); speed(); finish("Matrix") }
  static func vectors() {
    same(cblas_sdot(3, [1, 2, 3], 1, [4, 5, 6], 1), 32, "dot"); same(cblas_ddot(2, [1, 2, 3], 2, [4, 5], -1), 17, "strides, one backwards"); same(cblas_dnrm2(2, [3, 4], 1), 5, "length"); same(cblas_dasum(3, [1, -2, 3], 1), 6, "sum"); same(cblas_idamax(4, [1, -9, 3, 9], 1), 1, "largest")
    var y = [1.0, 1, 1]; cblas_daxpy(3, 2, [1, 2, 3], 1, &y, 1); same(y, [3, 5, 7], "axpy"); cblas_dscal(3, 2, &y, 1); same(y, [6, 10, 14], "scaled")
  }
  static func products() {
    // 2 x 3 times 3 x 2, by rows and by columns
    let a = [1.0, 2, 3, 4, 5, 6], b = [7.0, 8, 9, 10, 11, 12]; var c = [1.0, 1, 1, 1]
    cblas_dgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, 2, 2, 3, 1, a, 3, b, 2, 0, &c, 2); same(c, [58, 64, 139, 154], "by rows"); cblas_dgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, 2, 2, 3, 2, a, 3, b, 2, 1, &c, 2); same(c, [174, 192, 417, 462], "added")
    cblas_dgemm(CblasColMajor, CblasNoTrans, CblasNoTrans, 2, 2, 3, 1, a, 2, b, 3, 0, &c, 2); same(c, [76, 100, 103, 136], "by columns"); cblas_dgemm(CblasRowMajor, CblasTrans, CblasTrans, 2, 2, 3, 1, a, 2, b, 3, 0, &c, 2); same(c, [76, 103, 100, 136], "both turned")
    var y = [0.0, 0, 0]; cblas_dgemv(CblasRowMajor, CblasTrans, 2, 3, 1, a, 3, [1, 2], 1, 0, &y, 1); same(y, [9, 12, 15], "turned matrix times vector"); var z = [0.0, 0]; cblas_dgemv(CblasRowMajor, CblasNoTrans, 2, 3, 1, a, 3, [1, 1, 1], 1, 0, &z, 1); same(z, [6, 15], "matrix times vector")
    var g = [Double](repeating: 0, count: 4); cblas_dger(CblasRowMajor, 2, 2, 1, [1, 2], 1, [3, 4], 1, &g, 2); same(g, [3, 4, 6, 8], "outer product"); var s = [0.0, 0, 0, 0]; cblas_dsyrk(CblasRowMajor, CblasUpper, CblasNoTrans, 2, 3, 1, a, 3, 0, &s, 2); same(s, [14, 32, 0, 77], "half of a symmetric product"); cblas_dsymv(CblasRowMajor, CblasUpper, 2, 1, s, 2, [1, 1], 1, 0, &z, 1); same(z, [46, 109], "symmetric")
  }
  static func triangles() {
    let n = 5, a = (0..<n * n).map { i in noise(25, 3)[i] + (i % 6 == 0 ? 3 : 0) }, b = noise(15, 4)
    for order in [CblasRowMajor, CblasColMajor] { for half in [CblasUpper, CblasLower] { for trans in [CblasNoTrans, CblasTrans] { for diag in [CblasUnit, CblasNonUnit] { for side in [CblasLeft, CblasRight] {
      let (m, k): (Int32, Int32) = side == CblasLeft ? (5, 3) : (3, 5), ld = order == CblasRowMajor ? k : m; var x = b; cblas_dtrmm(order, side, half, trans, diag, m, k, 2, a, 5, &x, ld)
      check(zip(x, b).contains { abs($0 - $1) > 1e-3 }, "changed"); cblas_dtrsm(order, side, half, trans, diag, m, k, 0.5, a, 5, &x, ld); near(x, b, "times a triangle and back", 1e-10)
    } } } } }
    var x = [1.0, 2]; cblas_dtrsv(CblasRowMajor, CblasLower, CblasNoTrans, CblasNonUnit, 2, [2, 99, 1, 4], 2, &x, 1); same(x, [0.5, 0.375], "one triangle solved")
  }
  static func solving() {
    var n: Int32 = 6, many: Int32 = 2, info: Int32 = -1, pivots = [Int32](repeating: 0, count: 6); let a = noise(36, 5), x = noise(12, 6), b = product(a, x, 6, 6, 2)
    var f = a, y = b; dgesv_(at(n), at(many), &f, at(n), &pivots, &y, at(n), &info); same(info, 0, "gesv"); near(y, x, "solved"); var t = CChar(UInt8(ascii: "T")); y = product(turned(a, 6, 6), x, 6, 6, 2); dgetrs_(at(t), at(n), at(many), &f, at(n), &pivots, &y, at(n), &info); near(y, x, "solved for the turned matrix")
    var size: Int32 = -1, work = [0.0]; dgetri_(at(n), &f, at(n), &pivots, &work, at(size), &info); size = Int32(work[0]); work = [Double](repeating: 0, count: Int(size)); dgetri_(at(n), &f, at(n), &pivots, &work, at(size), &info); near(product(a, f, 6, 6, 6), unit(6), "inverse")
    var zero = [Double](repeating: 0, count: 36); dgetrf_(at(n), at(n), &zero, at(n), &pivots, &info); same(info, 1, "singular")
    // Symmetric and positive
    var p = product(turned(a, 6, 6), a, 6, 6, 6); for i in 0..<6 { p[i * 7] += 1 }; let q = p
    for half in ["U", "L"] { var u = CChar(half.utf8.first!); p = q; y = product(q, x, 6, 6, 2); dposv_(at(u), at(n), at(many), &p, at(n), &y, at(n), &info); near(y, x, "Cholesky \(half)"); dpotri_(at(u), at(n), &p, at(n), &info); for c in 0..<6 { for r in half == "U" ? 0..<c : c..<6 { p[r * 6 + c] = p[c * 6 + r] } }; near(product(q, p, 6, 6, 6), unit(6), "its inverse \(half)") }
    var u = CChar(76); p = q; p[0] = -1; dpotrf_(at(u), at(n), &p, at(n), &info); same(info, 1, "not positive")
    // Least squares: what is left is perpendicular to the columns.
    var m: Int32 = 6, k: Int32 = 3, one: Int32 = 1, no = CChar(78); let tall = noise(18, 7), goal = noise(6, 8); f = tall; y = goal; size = 100; work = [Double](repeating: 0, count: 100)
    dgels_(at(no), at(m), at(k), at(one), &f, at(m), &y, at(m), &work, at(size), &info); same(info, 0, "gels"); let rest = zip(goal, product(tall, Array(y[..<3]), 6, 3, 1)).map { $0 - $1 }; near(product(turned(tall, 6, 3), rest, 3, 6, 1), [0, 0, 0], "least squares")
    f = turned(tall, 6, 3); y = Array(goal[..<3]) + [0, 0, 0]; dgels_(at(no), at(k), at(m), at(one), &f, at(k), &y, at(m), &work, at(size), &info); near(product(turned(tall, 6, 3), y, 3, 6, 1), Array(goal[..<3]), "wide: solves exactly")
    var fn: Int32 = 2, fp: [Int32] = [0, 0], fa: [Float] = [2, 1, 1, 3], fb: [Float] = [3, 5]; sgesv_(at(fn), at(one), &fa, at(fn), &fp, &fb, at(fn), &info); check(abs(fb[0] - 0.8) < 1e-6 && abs(fb[1] - 1.4) < 1e-6, "single precision: \(fb)")
  }
  static func eigen() {
    var n: Int32 = 7, info: Int32 = 0, size: Int32 = 200, work = [Double](repeating: 0, count: 200), w = [Double](repeating: 0, count: 7), v = CChar(86), u = CChar(85), no = CChar(78); let r = noise(49, 9); var s = r; for i in 0..<7 { for j in 0..<7 { s[i * 7 + j] = r[i * 7 + j] + r[j * 7 + i] } }
    var a = s; dsyev_(at(v), at(u), at(n), &a, at(n), &w, &work, at(size), &info); same(w, w.sorted(), "smallest first"); near(product(s, a, 7, 7, 7), (0..<49).map { a[$0] * w[$0 / 7] }, "symmetric: A v = w v"); near(product(turned(a, 7, 7), a, 7, 7, 7), unit(7), "perpendicular vectors")
    for seed in 10..<30 {
      var a = noise(49, seed); let first = a; var wr = w, wi = w, vl = a, vr = a; dgeev_(at(v), at(v), at(n), &a, at(n), &wr, &wi, &vl, at(n), &vr, at(n), &work, at(size), &info); same(info, 0, "geev")
      near([wr.reduce(0, +)], [(0..<7).reduce(0.0) { $0 + first[$1 * 8] }], "the values add up to the trace")
      let av = product(first, vr, 7, 7, 7), lv = product(turned(first, 7, 7), vl, 7, 7, 7); var c = 0
      while c < 7 { let re = Array(vr[c * 7..<c * 7 + 7]), l = Array(vl[c * 7..<c * 7 + 7]); if wi[c] == 0 { near(Array(av[c * 7..<c * 7 + 7]), re.map { $0 * wr[c] }, "A v = w v", 1e-8); near(Array(lv[c * 7..<c * 7 + 7]), l.map { $0 * wr[c] }, "from the left", 1e-8) } else {
        check(wi[c] > 0 && wi[c + 1] == -wi[c], "pairs, the positive one first"); let im = Array(vr[c * 7 + 7..<c * 7 + 14]), m = Array(vl[c * 7 + 7..<c * 7 + 14]); near(Array(av[c * 7..<c * 7 + 7]), (0..<7).map { re[$0] * wr[c] - im[$0] * wi[c] }, "complex, real part", 1e-8); near(Array(av[c * 7 + 7..<c * 7 + 14]), (0..<7).map { re[$0] * wi[c] + im[$0] * wr[c] }, "imaginary part", 1e-8)
        near(Array(lv[c * 7..<c * 7 + 7]), (0..<7).map { l[$0] * wr[c] + m[$0] * wi[c] }, "left, real part", 1e-8); c += 1 }; c += 1 }
    }
    var two: Int32 = 2, turn = [0.0, 1, -1, 0], wr = w, wi = w, none = [0.0], other = [0.0]; dgeev_(at(no), at(no), at(two), &turn, at(two), &wr, &wi, &none, at(two), &other, at(two), &work, at(size), &info); near([wr[0], wi[0], wr[1], wi[1]], [0, 1, 0, -1], "a quarter turn")
  }
  static func singular() {
    for (m, n) in [(6, 4), (4, 6), (5, 5)] { for job in ["A", "S"] {
      var M = Int32(m), N = Int32(n), j = CChar(job.utf8.first!), size: Int32 = 500, info: Int32 = 0, work = [Double](repeating: 0, count: 500), iwork = [Int32](repeating: 0, count: 100); let q = min(m, n), a = noise(m * n, m); var f = a, s = [Double](repeating: 0, count: q), cu = Int32(job == "A" ? m : q), cv = Int32(job == "A" ? n : q); cu = max(cu, 1)
      var u = [Double](repeating: 0, count: m * Int(cu)), vt = [Double](repeating: 0, count: Int(cv) * n); dgesvd_(at(j), at(j), at(M), at(N), &f, at(M), &s, &u, at(M), &vt, at(cv), &work, at(size), &info)
      same(s, s.sorted(by: >), "largest first"); var back = [Double](repeating: 0, count: m * n); for r in 0..<m { for c in 0..<n { for k in 0..<q { back[c * m + r] += u[k * m + r] * s[k] * vt[c * Int(cv) + k] } } }; near(back, a, "\(m) x \(n), \(job): U S V is the matrix")
      near(product(turned(u, m, Int(cu)), u, Int(cu), m, Int(cu)), unit(Int(cu)), "U is perpendicular"); near(product(vt, turned(vt, Int(cv), n), Int(cv), n, Int(cv)), unit(Int(cv)), "V is perpendicular"); f = a; var s2 = s; dgesdd_(at(j), at(M), at(N), &f, at(M), &s2, &u, at(M), &vt, at(cv), &work, at(size), &iwork, &info); near(s2, s, "gesdd")
    } }
    var one = CChar(65), n: Int32 = 3, size: Int32 = 500, info: Int32 = 0, work = [Double](repeating: 0, count: 500), flat = [1.0, 2, 3, 2, 4, 6, 3, 6, 9], s = [0.0, 0, 0], u = flat, v = flat; dgesvd_(at(one), at(one), at(n), at(n), &flat, at(n), &s, &u, at(n), &v, at(n), &work, at(size), &info); near(s, [14, 0, 0], "of one direction only"); near(product(turned(u, 3, 3), u, 3, 3, 3), unit(3), "and still three vectors")
  }
  static func speed() {
    let n = 256, a = noise(n * n).map { Float($0) }; var c = a; let start = Date(); cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, 256, 256, 256, 1, a, 256, a, 256, 0, &c, 256); let took = Date().timeIntervalSince(start); check(took < 0.2, "256 x 256 took \(took) s")
    let setup = vDSP_create_fftsetup(16, 0)!; var re = [Float](repeating: 1, count: 65536), im = re; let again = Date(); re.withUnsafeMutableBufferPointer { r in im.withUnsafeMutableBufferPointer { i in var z = DSPSplitComplex(realp: r.baseAddress!, imagp: i.baseAddress!); for _ in 0..<10 { vDSP_fft_zip(setup, &z, 1, 16, 1) } } }; let each = Date().timeIntervalSince(again) / 10; check(each < 0.02, "65536 numbers took \(each) s"); print("product \(Int(took * 1e6)) µs, transform \(Int(each * 1e6)) µs")
  }
}
