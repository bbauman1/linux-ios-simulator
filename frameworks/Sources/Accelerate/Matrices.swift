// Written by scripts/matrices.py: BLAS and the common solvers of LAPACK. Solvers.swift does the work.
import Foundation

// MARK: Float
public func cblas_sdot(_ n: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32, _ y: UnsafePointer<Float>!, _ iy: Int32) -> Float { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); var sum: Float = 0; for i in 0..<Int(max(n, 0)) { sum += x[i * a] * y[i * b] }; return sum }
public func cblas_saxpy(_ n: Int32, _ k: Float, _ x: UnsafePointer<Float>!, _ ix: Int32, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] += k * x[i * a] } }
public func catlas_saxpby(_ n: Int32, _ k: Float, _ x: UnsafePointer<Float>!, _ ix: Int32, _ l: Float, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] = k * x[i * a] + l * y[i * b] } }
public func catlas_sset(_ n: Int32, _ k: Float, _ x: UnsafeMutablePointer<Float>!, _ ix: Int32) { let (x, a) = from(x, n, ix); for i in 0..<Int(max(n, 0)) { x[i * a] = k } }
public func cblas_scopy(_ n: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] = x[i * a] } }
public func cblas_sswap(_ n: Int32, _ x: UnsafeMutablePointer<Float>!, _ ix: Int32, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { let t = x[i * a]; x[i * a] = y[i * b]; y[i * b] = t } }
public func cblas_sscal(_ n: Int32, _ k: Float, _ x: UnsafeMutablePointer<Float>!, _ ix: Int32) { guard ix > 0 else { return }; for i in 0..<Int(max(n, 0)) { x[i * Int(ix)] *= k } }
public func cblas_sasum(_ n: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32) -> Float { guard ix > 0 else { return 0 }; var sum: Float = 0; for i in 0..<Int(max(n, 0)) { sum += abs(x[i * Int(ix)]) }; return sum }
public func cblas_snrm2(_ n: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32) -> Float { guard ix > 0 else { return 0 }; var sum = 0.0; for i in 0..<Int(max(n, 0)) { let one = Double(x[i * Int(ix)]); sum += one * one }; return Float(sum.squareRoot()) }
public func cblas_isamax(_ n: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32) -> Int32 { guard ix > 0 else { return 0 }; var best: Float = -1, at: Int32 = 0; for i in 0..<max(n, 0) where abs(x[Int(i) * Int(ix)]) > best { best = abs(x[Int(i) * Int(ix)]); at = i }; return at }
public func cblas_srot(_ n: Int32, _ x: UnsafeMutablePointer<Float>!, _ ix: Int32, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32, _ c: Float, _ s: Float) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { let p = x[i * a], q = y[i * b]; x[i * a] = c * p + s * q; y[i * b] = c * q - s * p } }
public func cblas_srotg(_ a: UnsafeMutablePointer<Float>!, _ b: UnsafeMutablePointer<Float>!, _ c: UnsafeMutablePointer<Float>!, _ s: UnsafeMutablePointer<Float>!) {
  let p = a.pointee, q = b.pointee; if p == 0, q == 0 { c.pointee = 1; s.pointee = 0; a.pointee = 0; b.pointee = 0; return }
  let size = (p * p + q * q).squareRoot(), r = (abs(p) > abs(q) ? p : q) < 0 ? -size : size; c.pointee = p / r; s.pointee = q / r; a.pointee = r; b.pointee = abs(p) > abs(q) ? s.pointee : c.pointee != 0 ? 1 / c.pointee : 1
}
/// A matrix is read as `at(row, column)`; `flip` exchanges both.
public func cblas_sgemv(_ order: CBLAS_ORDER, _ trans: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32, _ l: Float, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32) {
  let flip = trans != CblasNoTrans, rows = flip ? n : m, columns = flip ? m : n, (x, p) = from(x, columns, ix), (y, q) = from(y, rows, iy), (down, right) = steps(order, lda, flip)
  for i in 0..<Int(rows) { var sum: Float = 0; for j in 0..<Int(columns) { sum += a[i * down + j * right] * x[j * p] }; y[i * q] = k * sum + (l == 0 ? 0 : l * y[i * q]) }
}
public func cblas_sger(_ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ k: Float, _ x: UnsafePointer<Float>!, _ ix: Int32, _ y: UnsafePointer<Float>!, _ iy: Int32, _ a: UnsafeMutablePointer<Float>!, _ lda: Int32) { let (x, p) = from(x, m, ix), (y, q) = from(y, n, iy), (down, right) = steps(order, lda, false); for i in 0..<Int(m) { for j in 0..<Int(n) { a[i * down + j * right] += k * x[i * p] * y[j * q] } } }
public func cblas_sgemm(_ order: CBLAS_ORDER, _ transA: CBLAS_TRANSPOSE, _ transB: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ p: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ b: UnsafePointer<Float>!, _ ldb: Int32, _ l: Float, _ c: UnsafeMutablePointer<Float>!, _ ldc: Int32) {
  let (ad, ar) = steps(order, lda, transA != CblasNoTrans), (bd, br) = steps(order, ldb, transB != CblasNoTrans), (cd, cr) = steps(order, ldc, false), M = Int(m), N = Int(n), P = Int(p)
  // Row by row, with the second matrix copied so that its rows lie together
  var rows = [Float](repeating: 0, count: P * N), line = [Float](repeating: 0, count: N); for i in 0..<P { for j in 0..<N { rows[i * N + j] = b[i * bd + j * br] } }
  rows.withUnsafeBufferPointer { rows in line.withUnsafeMutableBufferPointer { line in
    for i in 0..<M {
      for j in 0..<N { line[j] = 0 }
      for q in 0..<P { let by = k * a[i * ad + q * ar], row = rows.baseAddress! + q * N, line = line.baseAddress!; for j in 0..<N { line[j] += by * row[j] } }
      if l == 0 { for j in 0..<N { c[i * cd + j * cr] = line[j] } } else { for j in 0..<N { c[i * cd + j * cr] = line[j] + l * c[i * cd + j * cr] } }
    }
  } }
}
public func cblas_ssymv(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ x: UnsafePointer<Float>!, _ ix: Int32, _ l: Float, _ y: UnsafeMutablePointer<Float>!, _ iy: Int32) { let full = whole(order, uplo, n, a, lda); cblas_sgemv(CblasRowMajor, CblasNoTrans, n, n, k, full, max(n, 1), x, ix, l, y, iy) }
public func cblas_ssymm(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ m: Int32, _ n: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ b: UnsafePointer<Float>!, _ ldb: Int32, _ l: Float, _ c: UnsafeMutablePointer<Float>!, _ ldc: Int32) {
  let size = side == CblasLeft ? m : n, full = whole(order, uplo, size, a, lda)   // symmetric, so either order reads it
  if side == CblasLeft { cblas_sgemm(order, CblasNoTrans, CblasNoTrans, m, n, m, k, full, size, b, ldb, l, c, ldc) } else { cblas_sgemm(order, CblasNoTrans, CblasNoTrans, m, n, n, k, b, ldb, full, size, l, c, ldc) }
}
public func cblas_ssyr(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: Float, _ x: UnsafePointer<Float>!, _ ix: Int32, _ a: UnsafeMutablePointer<Float>!, _ lda: Int32) { let (x, p) = from(x, n, ix), (down, right) = steps(order, lda, false); for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { a[i * down + j * right] += k * x[i * p] * x[j * p] } } }
public func cblas_ssyr2(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: Float, _ x: UnsafePointer<Float>!, _ ix: Int32, _ y: UnsafePointer<Float>!, _ iy: Int32, _ a: UnsafeMutablePointer<Float>!, _ lda: Int32) { let (x, p) = from(x, n, ix), (y, q) = from(y, n, iy), (down, right) = steps(order, lda, false); for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { let one = x[i * p] * y[j * q] + y[i * q] * x[j * p]; a[i * down + j * right] += k * one } } }
public func cblas_ssyrk(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ n: Int32, _ p: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ l: Float, _ c: UnsafeMutablePointer<Float>!, _ ldc: Int32) {
  let (ad, ar) = steps(order, lda, trans != CblasNoTrans), (cd, cr) = steps(order, ldc, false)
  for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { var sum: Float = 0; for q in 0..<Int(p) { sum += a[i * ad + q * ar] * a[j * ad + q * ar] }; c[i * cd + j * cr] = k * sum + (l == 0 ? 0 : l * c[i * cd + j * cr]) } }
}
public func cblas_ssyr2k(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ n: Int32, _ p: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ b: UnsafePointer<Float>!, _ ldb: Int32, _ l: Float, _ c: UnsafeMutablePointer<Float>!, _ ldc: Int32) {
  let (ad, ar) = steps(order, lda, trans != CblasNoTrans), (bd, br) = steps(order, ldb, trans != CblasNoTrans), (cd, cr) = steps(order, ldc, false)
  for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { var sum: Float = 0; for q in 0..<Int(p) { let one = a[i * ad + q * ar] * b[j * bd + q * br]; sum += one; let two = b[i * bd + q * br] * a[j * ad + q * ar]; sum += two }; c[i * cd + j * cr] = k * sum + (l == 0 ? 0 : l * c[i * cd + j * cr]) } }
}
public func cblas_strmv(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ n: Int32, _ a: UnsafePointer<Float>!, _ lda: Int32, _ x: UnsafeMutablePointer<Float>!, _ ix: Int32) { let (x, p) = from(x, n, ix); triangle(order, uplo, trans, diag, a, lda, Int(n), solve: false) { x + $0 * p } }
public func cblas_strsv(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ n: Int32, _ a: UnsafePointer<Float>!, _ lda: Int32, _ x: UnsafeMutablePointer<Float>!, _ ix: Int32) { let (x, p) = from(x, n, ix); triangle(order, uplo, trans, diag, a, lda, Int(n), solve: true) { x + $0 * p } }
public func cblas_strmm(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ m: Int32, _ n: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ b: UnsafeMutablePointer<Float>!, _ ldb: Int32) { sides(order, side, uplo, trans, diag, m, n, k, a, lda, b, ldb, solve: false) }
public func cblas_strsm(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ m: Int32, _ n: Int32, _ k: Float, _ a: UnsafePointer<Float>!, _ lda: Int32, _ b: UnsafeMutablePointer<Float>!, _ ldb: Int32) { sides(order, side, uplo, trans, diag, m, n, k, a, lda, b, ldb, solve: true) }

// LAPACK: columns follow each other, and every argument is a pointer.
@discardableResult public func sgetrf_(_ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 { info.pointee = factor(Int(m.pointee), Int(n.pointee), a, Int(lda.pointee), ipiv); return 0 }
@discardableResult public func sgetrs_(_ trans: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Float>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee); info.pointee = 0; let flip = !letter(trans, "N")
  func turn(_ up: Bool) { for i in up ? Array((0..<N).reversed()) : Array(0..<N) { let j = Int(ipiv[i]) - 1; if j != i { for c in 0..<Int(nrhs.pointee) { let at = c * Int(ldb.pointee), t = b[at + i]; b[at + i] = b[at + j]; b[at + j] = t } } } }
  if !flip { turn(false); cblas_strsm(CblasColMajor, CblasLeft, CblasLower, CblasNoTrans, CblasUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); cblas_strsm(CblasColMajor, CblasLeft, CblasUpper, CblasNoTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee) }
  else { cblas_strsm(CblasColMajor, CblasLeft, CblasUpper, CblasTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); cblas_strsm(CblasColMajor, CblasLeft, CblasLower, CblasTrans, CblasUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); turn(true) }
  return 0
}
@discardableResult public func sgesv_(_ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Float>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  info.pointee = factor(Int(n.pointee), Int(n.pointee), a, Int(lda.pointee), ipiv); if info.pointee == 0 { var no = CChar(78); sgetrs_(&no, n, nrhs, a, lda, ipiv, b, ldb, info) }; return 0
}
@discardableResult public func sgetri_(_ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee), L = Int(lda.pointee); info.pointee = 0; work[0] = Float(max(N, 1)); if lwork.pointee == -1 { return 0 }
  for i in 0..<N where a[i * L + i] == 0 { info.pointee = Int32(i + 1); return 0 }
  var one = [Float](repeating: 0, count: N * N); for i in 0..<N { one[i * N + i] = 1 }
  var no = CChar(78), many = n.pointee, size = max(n.pointee, 1); sgetrs_(&no, n, &many, a, lda, ipiv, &one, &size, info); for c in 0..<N { for r in 0..<N { a[c * L + r] = one[c * N + r] } }; return 0
}
@discardableResult public func spotrf_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 { info.pointee = root(Int(n.pointee), a, letter(uplo, "L") ? (1, Int(lda.pointee)) : (Int(lda.pointee), 1)); return 0 }
@discardableResult public func spotrs_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Float>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let low = letter(uplo, "L"), half = low ? CblasLower : CblasUpper; info.pointee = 0
  cblas_strsm(CblasColMajor, CblasLeft, half, low ? CblasNoTrans : CblasTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); cblas_strsm(CblasColMajor, CblasLeft, half, low ? CblasTrans : CblasNoTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); return 0
}
@discardableResult public func sposv_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Float>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 { spotrf_(uplo, n, a, lda, info); if info.pointee == 0 { spotrs_(uplo, n, nrhs, a, lda, b, ldb, info) }; return 0 }
@discardableResult public func spotri_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee), L = Int(lda.pointee), low = letter(uplo, "L"); var one = [Float](repeating: 0, count: N * N), many = n.pointee, size = max(n.pointee, 1); for i in 0..<N { one[i * N + i] = 1 }
  spotrs_(uplo, n, &many, a, lda, &one, &size, info); for c in 0..<N { for r in low ? c..<N : 0..<c + 1 { a[c * L + r] = one[c * N + r] } }; return 0
}
@discardableResult public func strtrs_(_ uplo: UnsafeMutablePointer<CChar>!, _ trans: UnsafeMutablePointer<CChar>!, _ diag: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Float>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let unit = letter(diag, "U"); info.pointee = 0; if !unit { for i in 0..<n.pointee where a[Int(i) * Int(lda.pointee + 1)] == 0 { info.pointee = i + 1; return 0 } }
  cblas_strsm(CblasColMajor, CblasLeft, letter(uplo, "U") ? CblasUpper : CblasLower, letter(trans, "N") ? CblasNoTrans : CblasTrans, unit ? CblasUnit : CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); return 0
}
/// Least squares, or the shortest of many solutions. A matrix whose columns depend on each other gives `info` above 0.
@discardableResult public func sgels_(_ trans: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Float>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  info.pointee = 0; work[0] = Float(max(1, m.pointee + n.pointee + nrhs.pointee)); if lwork.pointee == -1 { return 0 }
  info.pointee = squares(Int(m.pointee), Int(n.pointee), Int(nrhs.pointee), a, Int(lda.pointee), b, Int(ldb.pointee), flip: !letter(trans, "N")); return 0
}
/// Eigenvalues of a symmetric matrix, smallest first, and with `V` its eigenvectors in place of the matrix
@discardableResult public func ssyev_(_ jobz: UnsafeMutablePointer<CChar>!, _ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ w: UnsafeMutablePointer<Float>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee); info.pointee = 0; work[0] = Float(max(1, 3 * N - 1)); if lwork.pointee == -1 { return 0 }
  symmetric(N, a, Int(lda.pointee), upper: letter(uplo, "U"), w, vectors: letter(jobz, "V")); return 0
}
@discardableResult public func ssyevd_(_ jobz: UnsafeMutablePointer<CChar>!, _ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ w: UnsafeMutablePointer<Float>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ iwork: UnsafeMutablePointer<__CLPK_integer>!, _ liwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee); info.pointee = 0; work[0] = Float(1 + 6 * N + 2 * N * N); iwork[0] = Int32(3 + 5 * N); if lwork.pointee == -1 || liwork.pointee == -1 { return 0 }
  symmetric(N, a, Int(lda.pointee), upper: letter(uplo, "U"), w, vectors: letter(jobz, "V")); return 0
}
/// Singular values, largest first. `jobu` and `jobvt`: A for all vectors, S for the first ones, O to put them in place of the matrix, N for none
@discardableResult public func sgesvd_(_ jobu: UnsafeMutablePointer<CChar>!, _ jobvt: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ s: UnsafeMutablePointer<Float>!, _ u: UnsafeMutablePointer<Float>!, _ ldu: UnsafeMutablePointer<__CLPK_integer>!, _ vt: UnsafeMutablePointer<Float>!, _ ldvt: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  info.pointee = 0; work[0] = Float(max(1, 5 * max(m.pointee, n.pointee) + min(m.pointee, n.pointee))); if lwork.pointee == -1 { return 0 }
  singular(UInt8(bitPattern: jobu.pointee) & 0xDF, UInt8(bitPattern: jobvt.pointee) & 0xDF, Int(m.pointee), Int(n.pointee), a, Int(lda.pointee), s, u, Int(ldu.pointee), vt, Int(ldvt.pointee)); return 0
}
@discardableResult public func sgesdd_(_ jobz: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ s: UnsafeMutablePointer<Float>!, _ u: UnsafeMutablePointer<Float>!, _ ldu: UnsafeMutablePointer<__CLPK_integer>!, _ vt: UnsafeMutablePointer<Float>!, _ ldvt: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ iwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let M = Int(m.pointee), N = Int(n.pointee), small = min(M, N), job = UInt8(bitPattern: jobz.pointee) & 0xDF; info.pointee = 0; work[0] = Float(max(1, 4 * small * small + 7 * small + max(M, N))); if lwork.pointee == -1 { return 0 }
  let over = job == 79; singular(over ? (M >= N ? 79 : 65) : job, over ? (M >= N ? 65 : 79) : job, M, N, a, Int(lda.pointee), s, u, Int(ldu.pointee), vt, Int(ldvt.pointee)); return 0
}
/// Eigenvalues of any square matrix. A pair of complex ones shares two columns of vectors: the real and the imaginary part.
@discardableResult public func sgeev_(_ jobvl: UnsafeMutablePointer<CChar>!, _ jobvr: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ wr: UnsafeMutablePointer<Float>!, _ wi: UnsafeMutablePointer<Float>!, _ vl: UnsafeMutablePointer<Float>!, _ ldvl: UnsafeMutablePointer<__CLPK_integer>!, _ vr: UnsafeMutablePointer<Float>!, _ ldvr: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Float>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee), L = Int(lda.pointee); info.pointee = 0; work[0] = Float(max(1, 4 * N)); if lwork.pointee == -1 { return 0 }
  var full = [Double](repeating: 0, count: N * N); for r in 0..<N { for c in 0..<N { full[r * N + c] = Double(a[c * L + r]) } }
  guard let (re, im) = eigenvalues(full, N) else { info.pointee = Int32(N); return 0 }; for i in 0..<N { wr[i] = Float(re[i]); wi[i] = Float(im[i]) }
  func side(_ matrix: [Double], _ to: UnsafeMutablePointer<Float>, _ ld: Int, left: Bool) {
    var i = 0; while i < N { let (x, y) = eigenvector(matrix, N, re[i], im[i], i); for r in 0..<N { to[i * ld + r] = Float(x[r]) }; if im[i] != 0, i + 1 < N { for r in 0..<N { to[(i + 1) * ld + r] = Float(left ? -y[r] : y[r]) }; i += 1 }; i += 1 }
  }
  if letter(jobvr, "V") { side(full, vr, Int(ldvr.pointee), left: false) }
  if letter(jobvl, "V") { var turned = full; for r in 0..<N { for c in 0..<N { turned[r * N + c] = full[c * N + r] } }; side(turned, vl, Int(ldvl.pointee), left: true) }
  return 0
}
/// The size of a matrix: M for the largest element, 1 for the largest column sum, I for the largest row sum, F for the root of all squares
public func slange_(_ norm: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Float>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Float>!) -> Double {
  let M = Int(m.pointee), N = Int(n.pointee), L = Int(lda.pointee); func at(_ r: Int, _ c: Int) -> Double { abs(Double(a[c * L + r])) }
  if letter(norm, "1") || letter(norm, "O") { return (0..<N).map { c in (0..<M).reduce(0.0) { $0 + at($1, c) } }.max() ?? 0 }; if letter(norm, "I") { return (0..<M).map { r in (0..<N).reduce(0.0) { $0 + at(r, $1) } }.max() ?? 0 }
  if letter(norm, "M") { return (0..<N).flatMap { c in (0..<M).map { at($0, c) } }.max() ?? 0 }; return (0..<N).reduce(0.0) { sum, c in (0..<M).reduce(sum) { $0 + at($1, c) * at($1, c) } }.squareRoot()
}

// MARK: Double
public func cblas_ddot(_ n: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32, _ y: UnsafePointer<Double>!, _ iy: Int32) -> Double { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); var sum: Double = 0; for i in 0..<Int(max(n, 0)) { sum += x[i * a] * y[i * b] }; return sum }
public func cblas_daxpy(_ n: Int32, _ k: Double, _ x: UnsafePointer<Double>!, _ ix: Int32, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] += k * x[i * a] } }
public func catlas_daxpby(_ n: Int32, _ k: Double, _ x: UnsafePointer<Double>!, _ ix: Int32, _ l: Double, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] = k * x[i * a] + l * y[i * b] } }
public func catlas_dset(_ n: Int32, _ k: Double, _ x: UnsafeMutablePointer<Double>!, _ ix: Int32) { let (x, a) = from(x, n, ix); for i in 0..<Int(max(n, 0)) { x[i * a] = k } }
public func cblas_dcopy(_ n: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] = x[i * a] } }
public func cblas_dswap(_ n: Int32, _ x: UnsafeMutablePointer<Double>!, _ ix: Int32, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { let t = x[i * a]; x[i * a] = y[i * b]; y[i * b] = t } }
public func cblas_dscal(_ n: Int32, _ k: Double, _ x: UnsafeMutablePointer<Double>!, _ ix: Int32) { guard ix > 0 else { return }; for i in 0..<Int(max(n, 0)) { x[i * Int(ix)] *= k } }
public func cblas_dasum(_ n: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32) -> Double { guard ix > 0 else { return 0 }; var sum: Double = 0; for i in 0..<Int(max(n, 0)) { sum += abs(x[i * Int(ix)]) }; return sum }
public func cblas_dnrm2(_ n: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32) -> Double { guard ix > 0 else { return 0 }; var sum = 0.0; for i in 0..<Int(max(n, 0)) { let one = Double(x[i * Int(ix)]); sum += one * one }; return Double(sum.squareRoot()) }
public func cblas_idamax(_ n: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32) -> Int32 { guard ix > 0 else { return 0 }; var best: Double = -1, at: Int32 = 0; for i in 0..<max(n, 0) where abs(x[Int(i) * Int(ix)]) > best { best = abs(x[Int(i) * Int(ix)]); at = i }; return at }
public func cblas_drot(_ n: Int32, _ x: UnsafeMutablePointer<Double>!, _ ix: Int32, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32, _ c: Double, _ s: Double) { let (x, a) = from(x, n, ix), (y, b) = from(y, n, iy); for i in 0..<Int(max(n, 0)) { let p = x[i * a], q = y[i * b]; x[i * a] = c * p + s * q; y[i * b] = c * q - s * p } }
public func cblas_drotg(_ a: UnsafeMutablePointer<Double>!, _ b: UnsafeMutablePointer<Double>!, _ c: UnsafeMutablePointer<Double>!, _ s: UnsafeMutablePointer<Double>!) {
  let p = a.pointee, q = b.pointee; if p == 0, q == 0 { c.pointee = 1; s.pointee = 0; a.pointee = 0; b.pointee = 0; return }
  let size = (p * p + q * q).squareRoot(), r = (abs(p) > abs(q) ? p : q) < 0 ? -size : size; c.pointee = p / r; s.pointee = q / r; a.pointee = r; b.pointee = abs(p) > abs(q) ? s.pointee : c.pointee != 0 ? 1 / c.pointee : 1
}
/// A matrix is read as `at(row, column)`; `flip` exchanges both.
public func cblas_dgemv(_ order: CBLAS_ORDER, _ trans: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32, _ l: Double, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32) {
  let flip = trans != CblasNoTrans, rows = flip ? n : m, columns = flip ? m : n, (x, p) = from(x, columns, ix), (y, q) = from(y, rows, iy), (down, right) = steps(order, lda, flip)
  for i in 0..<Int(rows) { var sum: Double = 0; for j in 0..<Int(columns) { sum += a[i * down + j * right] * x[j * p] }; y[i * q] = k * sum + (l == 0 ? 0 : l * y[i * q]) }
}
public func cblas_dger(_ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ k: Double, _ x: UnsafePointer<Double>!, _ ix: Int32, _ y: UnsafePointer<Double>!, _ iy: Int32, _ a: UnsafeMutablePointer<Double>!, _ lda: Int32) { let (x, p) = from(x, m, ix), (y, q) = from(y, n, iy), (down, right) = steps(order, lda, false); for i in 0..<Int(m) { for j in 0..<Int(n) { a[i * down + j * right] += k * x[i * p] * y[j * q] } } }
public func cblas_dgemm(_ order: CBLAS_ORDER, _ transA: CBLAS_TRANSPOSE, _ transB: CBLAS_TRANSPOSE, _ m: Int32, _ n: Int32, _ p: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ b: UnsafePointer<Double>!, _ ldb: Int32, _ l: Double, _ c: UnsafeMutablePointer<Double>!, _ ldc: Int32) {
  let (ad, ar) = steps(order, lda, transA != CblasNoTrans), (bd, br) = steps(order, ldb, transB != CblasNoTrans), (cd, cr) = steps(order, ldc, false), M = Int(m), N = Int(n), P = Int(p)
  // Row by row, with the second matrix copied so that its rows lie together
  var rows = [Double](repeating: 0, count: P * N), line = [Double](repeating: 0, count: N); for i in 0..<P { for j in 0..<N { rows[i * N + j] = b[i * bd + j * br] } }
  rows.withUnsafeBufferPointer { rows in line.withUnsafeMutableBufferPointer { line in
    for i in 0..<M {
      for j in 0..<N { line[j] = 0 }
      for q in 0..<P { let by = k * a[i * ad + q * ar], row = rows.baseAddress! + q * N, line = line.baseAddress!; for j in 0..<N { line[j] += by * row[j] } }
      if l == 0 { for j in 0..<N { c[i * cd + j * cr] = line[j] } } else { for j in 0..<N { c[i * cd + j * cr] = line[j] + l * c[i * cd + j * cr] } }
    }
  } }
}
public func cblas_dsymv(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ x: UnsafePointer<Double>!, _ ix: Int32, _ l: Double, _ y: UnsafeMutablePointer<Double>!, _ iy: Int32) { let full = whole(order, uplo, n, a, lda); cblas_dgemv(CblasRowMajor, CblasNoTrans, n, n, k, full, max(n, 1), x, ix, l, y, iy) }
public func cblas_dsymm(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ m: Int32, _ n: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ b: UnsafePointer<Double>!, _ ldb: Int32, _ l: Double, _ c: UnsafeMutablePointer<Double>!, _ ldc: Int32) {
  let size = side == CblasLeft ? m : n, full = whole(order, uplo, size, a, lda)   // symmetric, so either order reads it
  if side == CblasLeft { cblas_dgemm(order, CblasNoTrans, CblasNoTrans, m, n, m, k, full, size, b, ldb, l, c, ldc) } else { cblas_dgemm(order, CblasNoTrans, CblasNoTrans, m, n, n, k, b, ldb, full, size, l, c, ldc) }
}
public func cblas_dsyr(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: Double, _ x: UnsafePointer<Double>!, _ ix: Int32, _ a: UnsafeMutablePointer<Double>!, _ lda: Int32) { let (x, p) = from(x, n, ix), (down, right) = steps(order, lda, false); for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { a[i * down + j * right] += k * x[i * p] * x[j * p] } } }
public func cblas_dsyr2(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: Double, _ x: UnsafePointer<Double>!, _ ix: Int32, _ y: UnsafePointer<Double>!, _ iy: Int32, _ a: UnsafeMutablePointer<Double>!, _ lda: Int32) { let (x, p) = from(x, n, ix), (y, q) = from(y, n, iy), (down, right) = steps(order, lda, false); for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { let one = x[i * p] * y[j * q] + y[i * q] * x[j * p]; a[i * down + j * right] += k * one } } }
public func cblas_dsyrk(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ n: Int32, _ p: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ l: Double, _ c: UnsafeMutablePointer<Double>!, _ ldc: Int32) {
  let (ad, ar) = steps(order, lda, trans != CblasNoTrans), (cd, cr) = steps(order, ldc, false)
  for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { var sum: Double = 0; for q in 0..<Int(p) { sum += a[i * ad + q * ar] * a[j * ad + q * ar] }; c[i * cd + j * cr] = k * sum + (l == 0 ? 0 : l * c[i * cd + j * cr]) } }
}
public func cblas_dsyr2k(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ n: Int32, _ p: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ b: UnsafePointer<Double>!, _ ldb: Int32, _ l: Double, _ c: UnsafeMutablePointer<Double>!, _ ldc: Int32) {
  let (ad, ar) = steps(order, lda, trans != CblasNoTrans), (bd, br) = steps(order, ldb, trans != CblasNoTrans), (cd, cr) = steps(order, ldc, false)
  for i in 0..<Int(n) { for j in uplo == CblasUpper ? i..<Int(n) : 0..<i + 1 { var sum: Double = 0; for q in 0..<Int(p) { let one = a[i * ad + q * ar] * b[j * bd + q * br]; sum += one; let two = b[i * bd + q * br] * a[j * ad + q * ar]; sum += two }; c[i * cd + j * cr] = k * sum + (l == 0 ? 0 : l * c[i * cd + j * cr]) } }
}
public func cblas_dtrmv(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ n: Int32, _ a: UnsafePointer<Double>!, _ lda: Int32, _ x: UnsafeMutablePointer<Double>!, _ ix: Int32) { let (x, p) = from(x, n, ix); triangle(order, uplo, trans, diag, a, lda, Int(n), solve: false) { x + $0 * p } }
public func cblas_dtrsv(_ order: CBLAS_ORDER, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ n: Int32, _ a: UnsafePointer<Double>!, _ lda: Int32, _ x: UnsafeMutablePointer<Double>!, _ ix: Int32) { let (x, p) = from(x, n, ix); triangle(order, uplo, trans, diag, a, lda, Int(n), solve: true) { x + $0 * p } }
public func cblas_dtrmm(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ m: Int32, _ n: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ b: UnsafeMutablePointer<Double>!, _ ldb: Int32) { sides(order, side, uplo, trans, diag, m, n, k, a, lda, b, ldb, solve: false) }
public func cblas_dtrsm(_ order: CBLAS_ORDER, _ side: CBLAS_SIDE, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ diag: CBLAS_DIAG, _ m: Int32, _ n: Int32, _ k: Double, _ a: UnsafePointer<Double>!, _ lda: Int32, _ b: UnsafeMutablePointer<Double>!, _ ldb: Int32) { sides(order, side, uplo, trans, diag, m, n, k, a, lda, b, ldb, solve: true) }

// LAPACK: columns follow each other, and every argument is a pointer.
@discardableResult public func dgetrf_(_ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 { info.pointee = factor(Int(m.pointee), Int(n.pointee), a, Int(lda.pointee), ipiv); return 0 }
@discardableResult public func dgetrs_(_ trans: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Double>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee); info.pointee = 0; let flip = !letter(trans, "N")
  func turn(_ up: Bool) { for i in up ? Array((0..<N).reversed()) : Array(0..<N) { let j = Int(ipiv[i]) - 1; if j != i { for c in 0..<Int(nrhs.pointee) { let at = c * Int(ldb.pointee), t = b[at + i]; b[at + i] = b[at + j]; b[at + j] = t } } } }
  if !flip { turn(false); cblas_dtrsm(CblasColMajor, CblasLeft, CblasLower, CblasNoTrans, CblasUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); cblas_dtrsm(CblasColMajor, CblasLeft, CblasUpper, CblasNoTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee) }
  else { cblas_dtrsm(CblasColMajor, CblasLeft, CblasUpper, CblasTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); cblas_dtrsm(CblasColMajor, CblasLeft, CblasLower, CblasTrans, CblasUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); turn(true) }
  return 0
}
@discardableResult public func dgesv_(_ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Double>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  info.pointee = factor(Int(n.pointee), Int(n.pointee), a, Int(lda.pointee), ipiv); if info.pointee == 0 { var no = CChar(78); dgetrs_(&no, n, nrhs, a, lda, ipiv, b, ldb, info) }; return 0
}
@discardableResult public func dgetri_(_ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ ipiv: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee), L = Int(lda.pointee); info.pointee = 0; work[0] = Double(max(N, 1)); if lwork.pointee == -1 { return 0 }
  for i in 0..<N where a[i * L + i] == 0 { info.pointee = Int32(i + 1); return 0 }
  var one = [Double](repeating: 0, count: N * N); for i in 0..<N { one[i * N + i] = 1 }
  var no = CChar(78), many = n.pointee, size = max(n.pointee, 1); dgetrs_(&no, n, &many, a, lda, ipiv, &one, &size, info); for c in 0..<N { for r in 0..<N { a[c * L + r] = one[c * N + r] } }; return 0
}
@discardableResult public func dpotrf_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 { info.pointee = root(Int(n.pointee), a, letter(uplo, "L") ? (1, Int(lda.pointee)) : (Int(lda.pointee), 1)); return 0 }
@discardableResult public func dpotrs_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Double>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let low = letter(uplo, "L"), half = low ? CblasLower : CblasUpper; info.pointee = 0
  cblas_dtrsm(CblasColMajor, CblasLeft, half, low ? CblasNoTrans : CblasTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); cblas_dtrsm(CblasColMajor, CblasLeft, half, low ? CblasTrans : CblasNoTrans, CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); return 0
}
@discardableResult public func dposv_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Double>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 { dpotrf_(uplo, n, a, lda, info); if info.pointee == 0 { dpotrs_(uplo, n, nrhs, a, lda, b, ldb, info) }; return 0 }
@discardableResult public func dpotri_(_ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee), L = Int(lda.pointee), low = letter(uplo, "L"); var one = [Double](repeating: 0, count: N * N), many = n.pointee, size = max(n.pointee, 1); for i in 0..<N { one[i * N + i] = 1 }
  dpotrs_(uplo, n, &many, a, lda, &one, &size, info); for c in 0..<N { for r in low ? c..<N : 0..<c + 1 { a[c * L + r] = one[c * N + r] } }; return 0
}
@discardableResult public func dtrtrs_(_ uplo: UnsafeMutablePointer<CChar>!, _ trans: UnsafeMutablePointer<CChar>!, _ diag: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Double>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let unit = letter(diag, "U"); info.pointee = 0; if !unit { for i in 0..<n.pointee where a[Int(i) * Int(lda.pointee + 1)] == 0 { info.pointee = i + 1; return 0 } }
  cblas_dtrsm(CblasColMajor, CblasLeft, letter(uplo, "U") ? CblasUpper : CblasLower, letter(trans, "N") ? CblasNoTrans : CblasTrans, unit ? CblasUnit : CblasNonUnit, n.pointee, nrhs.pointee, 1, a, lda.pointee, b, ldb.pointee); return 0
}
/// Least squares, or the shortest of many solutions. A matrix whose columns depend on each other gives `info` above 0.
@discardableResult public func dgels_(_ trans: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ nrhs: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ b: UnsafeMutablePointer<Double>!, _ ldb: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  info.pointee = 0; work[0] = Double(max(1, m.pointee + n.pointee + nrhs.pointee)); if lwork.pointee == -1 { return 0 }
  info.pointee = squares(Int(m.pointee), Int(n.pointee), Int(nrhs.pointee), a, Int(lda.pointee), b, Int(ldb.pointee), flip: !letter(trans, "N")); return 0
}
/// Eigenvalues of a symmetric matrix, smallest first, and with `V` its eigenvectors in place of the matrix
@discardableResult public func dsyev_(_ jobz: UnsafeMutablePointer<CChar>!, _ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ w: UnsafeMutablePointer<Double>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee); info.pointee = 0; work[0] = Double(max(1, 3 * N - 1)); if lwork.pointee == -1 { return 0 }
  symmetric(N, a, Int(lda.pointee), upper: letter(uplo, "U"), w, vectors: letter(jobz, "V")); return 0
}
@discardableResult public func dsyevd_(_ jobz: UnsafeMutablePointer<CChar>!, _ uplo: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ w: UnsafeMutablePointer<Double>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ iwork: UnsafeMutablePointer<__CLPK_integer>!, _ liwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee); info.pointee = 0; work[0] = Double(1 + 6 * N + 2 * N * N); iwork[0] = Int32(3 + 5 * N); if lwork.pointee == -1 || liwork.pointee == -1 { return 0 }
  symmetric(N, a, Int(lda.pointee), upper: letter(uplo, "U"), w, vectors: letter(jobz, "V")); return 0
}
/// Singular values, largest first. `jobu` and `jobvt`: A for all vectors, S for the first ones, O to put them in place of the matrix, N for none
@discardableResult public func dgesvd_(_ jobu: UnsafeMutablePointer<CChar>!, _ jobvt: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ s: UnsafeMutablePointer<Double>!, _ u: UnsafeMutablePointer<Double>!, _ ldu: UnsafeMutablePointer<__CLPK_integer>!, _ vt: UnsafeMutablePointer<Double>!, _ ldvt: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  info.pointee = 0; work[0] = Double(max(1, 5 * max(m.pointee, n.pointee) + min(m.pointee, n.pointee))); if lwork.pointee == -1 { return 0 }
  singular(UInt8(bitPattern: jobu.pointee) & 0xDF, UInt8(bitPattern: jobvt.pointee) & 0xDF, Int(m.pointee), Int(n.pointee), a, Int(lda.pointee), s, u, Int(ldu.pointee), vt, Int(ldvt.pointee)); return 0
}
@discardableResult public func dgesdd_(_ jobz: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ s: UnsafeMutablePointer<Double>!, _ u: UnsafeMutablePointer<Double>!, _ ldu: UnsafeMutablePointer<__CLPK_integer>!, _ vt: UnsafeMutablePointer<Double>!, _ ldvt: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ iwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let M = Int(m.pointee), N = Int(n.pointee), small = min(M, N), job = UInt8(bitPattern: jobz.pointee) & 0xDF; info.pointee = 0; work[0] = Double(max(1, 4 * small * small + 7 * small + max(M, N))); if lwork.pointee == -1 { return 0 }
  let over = job == 79; singular(over ? (M >= N ? 79 : 65) : job, over ? (M >= N ? 65 : 79) : job, M, N, a, Int(lda.pointee), s, u, Int(ldu.pointee), vt, Int(ldvt.pointee)); return 0
}
/// Eigenvalues of any square matrix. A pair of complex ones shares two columns of vectors: the real and the imaginary part.
@discardableResult public func dgeev_(_ jobvl: UnsafeMutablePointer<CChar>!, _ jobvr: UnsafeMutablePointer<CChar>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ wr: UnsafeMutablePointer<Double>!, _ wi: UnsafeMutablePointer<Double>!, _ vl: UnsafeMutablePointer<Double>!, _ ldvl: UnsafeMutablePointer<__CLPK_integer>!, _ vr: UnsafeMutablePointer<Double>!, _ ldvr: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Double>!, _ lwork: UnsafeMutablePointer<__CLPK_integer>!, _ info: UnsafeMutablePointer<__CLPK_integer>!) -> Int32 {
  let N = Int(n.pointee), L = Int(lda.pointee); info.pointee = 0; work[0] = Double(max(1, 4 * N)); if lwork.pointee == -1 { return 0 }
  var full = [Double](repeating: 0, count: N * N); for r in 0..<N { for c in 0..<N { full[r * N + c] = Double(a[c * L + r]) } }
  guard let (re, im) = eigenvalues(full, N) else { info.pointee = Int32(N); return 0 }; for i in 0..<N { wr[i] = Double(re[i]); wi[i] = Double(im[i]) }
  func side(_ matrix: [Double], _ to: UnsafeMutablePointer<Double>, _ ld: Int, left: Bool) {
    var i = 0; while i < N { let (x, y) = eigenvector(matrix, N, re[i], im[i], i); for r in 0..<N { to[i * ld + r] = Double(x[r]) }; if im[i] != 0, i + 1 < N { for r in 0..<N { to[(i + 1) * ld + r] = Double(left ? -y[r] : y[r]) }; i += 1 }; i += 1 }
  }
  if letter(jobvr, "V") { side(full, vr, Int(ldvr.pointee), left: false) }
  if letter(jobvl, "V") { var turned = full; for r in 0..<N { for c in 0..<N { turned[r * N + c] = full[c * N + r] } }; side(turned, vl, Int(ldvl.pointee), left: true) }
  return 0
}
/// The size of a matrix: M for the largest element, 1 for the largest column sum, I for the largest row sum, F for the root of all squares
public func dlange_(_ norm: UnsafeMutablePointer<CChar>!, _ m: UnsafeMutablePointer<__CLPK_integer>!, _ n: UnsafeMutablePointer<__CLPK_integer>!, _ a: UnsafeMutablePointer<Double>!, _ lda: UnsafeMutablePointer<__CLPK_integer>!, _ work: UnsafeMutablePointer<Double>!) -> Double {
  let M = Int(m.pointee), N = Int(n.pointee), L = Int(lda.pointee); func at(_ r: Int, _ c: Int) -> Double { abs(Double(a[c * L + r])) }
  if letter(norm, "1") || letter(norm, "O") { return (0..<N).map { c in (0..<M).reduce(0.0) { $0 + at($1, c) } }.max() ?? 0 }; if letter(norm, "I") { return (0..<M).map { r in (0..<N).reduce(0.0) { $0 + at(r, $1) } }.max() ?? 0 }
  if letter(norm, "M") { return (0..<N).flatMap { c in (0..<M).map { at($0, c) } }.max() ?? 0 }; return (0..<N).reduce(0.0) { sum, c in (0..<M).reduce(sum) { $0 + at($1, c) * at($1, c) } }.squareRoot()
}
