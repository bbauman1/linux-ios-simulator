import Accelerate
import Foundation

// Checks BLAS for complex, packed and banded matrices against sums written out from the definitions.
struct C: Equatable { var re = 0.0, im = 0.0; init(_ r: Double = 0, _ i: Double = 0) { re = r; im = i }
    static func + (a: C, b: C) -> C { C(a.re + b.re, a.im + b.im) }; static func * (a: C, b: C) -> C { C(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re) }; var bar: C { C(re, -im) } }
typealias M = [[C]]
nonisolated(unsafe) var seed: UInt64 = 42
func next() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 40) / Double(1 << 23) - 1 }
func random(_ m: Int, _ n: Int, real: Bool) -> M { (0..<m).map { _ in (0..<n).map { _ in C(next(), real ? 0 : next()) } } }
func turned(_ a: M, _ t: CBLAS_TRANSPOSE) -> M { t == CblasNoTrans ? a : a[0].indices.map { j in a.indices.map { t == CblasConjTrans ? a[$0][j].bar : a[$0][j] } } }
func times(_ a: M, _ b: M) -> M { a.map { r in b[0].indices.map { j in r.indices.reduce(C()) { $0 + r[$1] * b[$1][j] } } } }
func mix(_ k: C, _ a: M, _ l: C, _ b: M) -> M { a.indices.map { i in a[i].indices.map { k * a[i][$0] + l * b[i][$0] } } }
func far(_ a: M, _ b: M, where take: (Int, Int) -> Bool = { _, _ in true }) -> Double { var d = 0.0; for i in a.indices { for j in a[i].indices where take(i, j) { d = max(d, abs(a[i][j].re - b[i][j].re), abs(a[i][j].im - b[i][j].im)) } }; return d }
/// Numbers in memory, of one of the four kinds
struct Store { var kind: Character, d: [Double] = [], f: [Float] = []; var cx: Bool { kind == "c" || kind == "z" }
    init(_ kind: Character, _ v: [C]) { self.kind = kind; for x in v { add(x) } }
    mutating func add(_ x: C) { switch kind { case "s": f.append(Float(x.re)); case "d": d.append(x.re); case "c": f += [Float(x.re), Float(x.im)]; default: d += [x.re, x.im] } }
    subscript(i: Int) -> C { switch kind { case "s": C(Double(f[i])); case "d": C(d[i]); case "c": C(Double(f[2 * i]), Double(f[2 * i + 1])); default: C(d[2 * i], d[2 * i + 1]) } } }
func dense(_ kind: Character, _ a: M, _ order: CBLAS_ORDER, _ lead: Int) -> Store {
    var all = [C](repeating: C(77, 0), count: lead * (order == CblasColMajor ? a[0].count : a.count)); for i in a.indices { for j in a[i].indices { all[order == CblasColMajor ? i + j * lead : i * lead + j] = a[i][j] } }; return Store(kind, all) }
func grid(_ s: Store, _ m: Int, _ n: Int, _ order: CBLAS_ORDER, _ lead: Int) -> M { (0..<m).map { i in (0..<n).map { s[order == CblasColMajor ? i + $0 * lead : i * lead + $0] } } }
/// One half after the other, column by column or row by row
func order(_ n: Int, _ order: CBLAS_ORDER, _ up: Bool) -> [(Int, Int)] { var out: [(Int, Int)] = []; for a in 0..<n { for b in 0..<n { let (i, j) = order == CblasColMajor ? (b, a) : (a, b); if up ? i <= j : i >= j { out.append((i, j)) } } }; return out }
func column(_ v: [C]) -> M { v.map { [$0] } }
func spaced(_ v: [C], _ step: Int) -> [C] { var out = [C](repeating: C(9, 0), count: 1 + (v.count - 1) * abs(step)); for (i, x) in v.enumerated() { out[step > 0 ? i * step : (v.count - 1 - i) * -step] = x }; return out }
func unspaced(_ s: Store, _ n: Int, _ step: Int) -> [C] { (0..<n).map { s[step > 0 ? $0 * step : (n - 1 - $0) * -step] } }

@main struct BlasTests {
    static func main() {
        let orders = [CblasColMajor, CblasRowMajor], halves = [CblasUpper, CblasLower], turns = [CblasNoTrans, CblasTrans, CblasConjTrans], small = 1e-4
        var worst: [String: Double] = [:]; func note(_ name: String, _ d: Double) { worst[name] = max(worst[name] ?? 0, d.isNaN ? .infinity : d) }
        for o in orders { for ix in [1, -2] { for iy in [2, -1] {
            let k = C(0.5, -1.5), l = C(2, 0.25), i1 = Int32(ix), i2 = Int32(iy)
            // General
            for t in turns {
                let a = random(4, 3, real: false), x = random((t == CblasNoTrans) ? 3 : 4, 1, real: false).map { $0[0] }, y = random((t == CblasNoTrans) ? 4 : 3, 1, real: false).map { $0[0] }
                let want = mix(k, times(turned(a, t), column(x)), l, column(y))
                var z = Store("z", spaced(y, iy)); var al = k, be = l; let za = dense("z", a, o, 5); cblas_zgemv(o, t, 4, 3, &al, za.d, 5, Store("z", spaced(x, ix)).d, i1, &be, &z.d, i2); note("zgemv", far(column(unspaced(z, y.count, iy)), want))
                var c = Store("c", spaced(y, iy)); let fk: [Float] = [0.5, -1.5], fl: [Float] = [2, 0.25]; cblas_cgemv(o, t, 4, 3, fk, dense("c", a, o, 5).f, 5, Store("c", spaced(x, ix)).f, i1, fl, &c.f, i2); note("cgemv", far(column(unspaced(c, y.count, iy)), want))
                // Banded: 1 below, 2 above, in a 5 by 4 matrix
                for kind in "sdcz" {
                    let real = kind == "s" || kind == "d", b = random(5, 4, real: real).enumerated().map { i, r in r.enumerated().map { j, v in i - j <= 1 && j - i <= 2 ? v : C() } }
                    var band = [C](repeating: C(5, 0), count: 4 * 5); for i in 0..<5 { for j in 0..<4 where i - j <= 1 && j - i <= 2 { band[o == CblasColMajor ? (2 + i - j) + j * 4 : (1 + j - i) + i * 4] = b[i][j] } }
                    let x = random((t == CblasNoTrans) ? 4 : 5, 1, real: real).map { $0[0] }, y = random((t == CblasNoTrans) ? 5 : 4, 1, real: real).map { $0[0] }, k = real ? C(0.5) : k, l = real ? C(2) : l, want = mix(k, times(turned(b, t), column(x)), l, column(y)), s = Store(kind, band), sx = Store(kind, spaced(x, ix)); var r = Store(kind, spaced(y, iy)); var al = k, be = l
                    switch kind { case "s": cblas_sgbmv(o, t, 5, 4, 1, 2, 0.5, s.f, 4, sx.f, i1, 2, &r.f, i2); case "d": cblas_dgbmv(o, t, 5, 4, 1, 2, 0.5, s.d, 4, sx.d, i1, 2, &r.d, i2); case "c": cblas_cgbmv(o, t, 5, 4, 1, 2, fk, s.f, 4, sx.f, i1, fl, &r.f, i2); default: cblas_zgbmv(o, t, 5, 4, 1, 2, &al, s.d, 4, sx.d, i1, &be, &r.d, i2) }
                    note("\(kind)gbmv", far(column(unspaced(r, y.count, iy)), want))
                }
                for u in turns {
                    let a = random((t == CblasNoTrans) ? 4 : 2, (t == CblasNoTrans) ? 2 : 4, real: false), b = random((u == CblasNoTrans) ? 2 : 3, (u == CblasNoTrans) ? 3 : 2, real: false), c0 = random(4, 3, real: false); var c = dense("z", c0, o, 6)
                    cblas_zgemm(o, t, u, 4, 3, 2, &al, dense("z", a, o, 5).d, 5, dense("z", b, o, 5).d, 5, &be, &c.d, 6); note("zgemm", far(grid(c, 4, 3, o, 6), mix(k, times(turned(a, t), turned(b, u)), l, c0)))
                }
            }
            do { let x = random(4, 1, real: false).map { $0[0] }, y = random(3, 1, real: false).map { $0[0] }, a = random(4, 3, real: false); var al = k
                for (name, conj) in [("zgeru", false), ("zgerc", true)] { var s = dense("z", a, o, 5); let sx = Store("z", spaced(x, ix)).d, sy = Store("z", spaced(y, iy)).d; if conj { cblas_zgerc(o, 4, 3, &al, sx, i1, sy, i2, &s.d, 5) } else { cblas_zgeru(o, 4, 3, &al, sx, i1, sy, i2, &s.d, 5) }
                    note(name, far(grid(s, 4, 3, o, 5), mix(k, times(column(x), turned(column(y), conj ? CblasConjTrans : CblasTrans)), C(1), a))) } }
            for h in halves {
                let up = h == CblasUpper, n = 4, inHalf: (Int, Int) -> Bool = { up ? $0 <= $1 : $0 >= $1 }
                for kind in "sdcz" {
                    let real = kind == "s" || kind == "d", k = real ? C(0.5) : k, l = real ? C(2) : l; var al = k, be = l; let fk: [Float] = [0.5, -1.5], fl: [Float] = [2, 0.25]
                    let r = random(n, n, real: real), full: M = (0..<n).map { i in (0..<n).map { j in i == j ? C(r[i][i].re) : inHalf(i, j) ? r[i][j] : r[j][i].bar } }
                    let x = random(n, 1, real: real).map { $0[0] }, y = random(n, 1, real: real).map { $0[0] }, sx = Store(kind, spaced(x, ix)), sy = Store(kind, spaced(y, iy)), cells = order(n, o, up)
                    // Packed, and a band of 1
                    let pack = Store(kind, cells.map { full[$0.0][$0.1] }), want = mix(k, times(full, column(x)), l, column(y)); var out = sy
                    switch kind { case "s": cblas_sspmv(o, h, 4, 0.5, pack.f, sx.f, i1, 2, &out.f, i2); case "d": cblas_dspmv(o, h, 4, 0.5, pack.d, sx.d, i1, 2, &out.d, i2); case "c": cblas_chpmv(o, h, 4, fk, pack.f, sx.f, i1, fl, &out.f, i2); default: cblas_zhpmv(o, h, 4, &al, pack.d, sx.d, i1, &be, &out.d, i2) }
                    note("\(kind) packed", far(column(unspaced(out, n, iy)), want))
                    let thin: M = (0..<n).map { i in (0..<n).map { abs(i - $0) <= 1 ? full[i][$0] : C() } }; var band = [C](repeating: C(5, 0), count: 3 * n)
                    for (i, j) in cells where abs(i - j) <= 1 { band[o == CblasColMajor ? (up ? 1 + i - j : i - j) + j * 3 : (up ? j - i : 1 + j - i) + i * 3] = full[i][j] }
                    let sb = Store(kind, band); out = sy
                    switch kind { case "s": cblas_ssbmv(o, h, 4, 1, 0.5, sb.f, 3, sx.f, i1, 2, &out.f, i2); case "d": cblas_dsbmv(o, h, 4, 1, 0.5, sb.d, 3, sx.d, i1, 2, &out.d, i2); case "c": cblas_chbmv(o, h, 4, 1, fk, sb.f, 3, sx.f, i1, fl, &out.f, i2); default: cblas_zhbmv(o, h, 4, 1, &al, sb.d, 3, sx.d, i1, &be, &out.d, i2) }
                    note("\(kind) band", far(column(unspaced(out, n, iy)), mix(k, times(thin, column(x)), l, column(y))))
                    // One and two vectors added
                    var one = pack, two = pack; let xx = times(column(x), turned(column(x), CblasConjTrans)), xy = times(column(x), turned(column(y), CblasConjTrans)), yx = times(column(y), turned(column(x), CblasConjTrans))
                    switch kind { case "s": cblas_sspr(o, h, 4, 0.5, sx.f, i1, &one.f); cblas_sspr2(o, h, 4, 0.5, sx.f, i1, sy.f, i2, &two.f); case "d": cblas_dspr(o, h, 4, 0.5, sx.d, i1, &one.d); cblas_dspr2(o, h, 4, 0.5, sx.d, i1, sy.d, i2, &two.d)
                    case "c": cblas_chpr(o, h, 4, 0.5, sx.f, i1, &one.f); cblas_chpr2(o, h, 4, fk, sx.f, i1, sy.f, i2, &two.f); default: cblas_zhpr(o, h, 4, 0.5, sx.d, i1, &one.d); cblas_zhpr2(o, h, 4, &al, sx.d, i1, sy.d, i2, &two.d) }
                    let w1 = mix(C(0.5), xx, C(1), full), w2 = mix(C(1), mix(k, xy, k.bar, yx), C(1), full)
                    for (at, (i, j)) in cells.enumerated() { note("\(kind)spr", far([[one[at]]], [[w1[i][j]]])); note("\(kind)spr2", far([[two[at]]], [[w2[i][j]]])) }
                    // Triangles
                    for t in turns { for unit in [CblasUnit, CblasNonUnit] {
                        var tri: M = (0..<n).map { i in (0..<n).map { j in i == j ? (unit == CblasUnit ? C(1) : C(2 + abs(r[i][i].re), r[i][i].im)) : inHalf(i, j) ? r[i][j] : C() } }
                        let pack = Store(kind, cells.map { $0.0 == $0.1 && unit == CblasUnit ? C(33) : tri[$0.0][$0.1] }), want = times(turned(tri, t), column(x)); var out = sx
                        switch kind { case "s": cblas_stpmv(o, h, t, unit, 4, pack.f, &out.f, i1); case "d": cblas_dtpmv(o, h, t, unit, 4, pack.d, &out.d, i1); case "c": cblas_ctpmv(o, h, t, unit, 4, pack.f, &out.f, i1); default: cblas_ztpmv(o, h, t, unit, 4, pack.d, &out.d, i1) }
                        note("\(kind)tpmv", far(column(unspaced(out, n, ix)), want))
                        switch kind { case "s": cblas_stpsv(o, h, t, unit, 4, pack.f, &out.f, i1); case "d": cblas_dtpsv(o, h, t, unit, 4, pack.d, &out.d, i1); case "c": cblas_ctpsv(o, h, t, unit, 4, pack.f, &out.f, i1); default: cblas_ztpsv(o, h, t, unit, 4, pack.d, &out.d, i1) }
                        note("\(kind)tpsv", far(column(unspaced(out, n, ix)), column(x)))
                        for i in 0..<n { for j in 0..<n where abs(i - j) > 1 { tri[i][j] = C() } }; for (i, j) in cells where abs(i - j) <= 1 { band[o == CblasColMajor ? (up ? 1 + i - j : i - j) + j * 3 : (up ? j - i : 1 + j - i) + i * 3] = tri[i][j] }
                        let sb = Store(kind, band); out = sx
                        switch kind { case "s": cblas_stbmv(o, h, t, unit, 4, 1, sb.f, 3, &out.f, i1); case "d": cblas_dtbmv(o, h, t, unit, 4, 1, sb.d, 3, &out.d, i1); case "c": cblas_ctbmv(o, h, t, unit, 4, 1, sb.f, 3, &out.f, i1); default: cblas_ztbmv(o, h, t, unit, 4, 1, sb.d, 3, &out.d, i1) }
                        note("\(kind)tbmv", far(column(unspaced(out, n, ix)), times(turned(tri, t), column(x))))
                        switch kind { case "s": cblas_stbsv(o, h, t, unit, 4, 1, sb.f, 3, &out.f, i1); case "d": cblas_dtbsv(o, h, t, unit, 4, 1, sb.d, 3, &out.d, i1); case "c": cblas_ctbsv(o, h, t, unit, 4, 1, sb.f, 3, &out.f, i1); default: cblas_ztbsv(o, h, t, unit, 4, 1, sb.d, 3, &out.d, i1) }
                        note("\(kind)tbsv", far(column(unspaced(out, n, ix)), column(x)))
                        if kind == "z" {
                            let sa = dense("z", tri, o, 5); out = sx; cblas_ztrmv(o, h, t, unit, 4, sa.d, 5, &out.d, i1); note("ztrmv", far(column(unspaced(out, n, ix)), times(turned(tri, t), column(x)))); cblas_ztrsv(o, h, t, unit, 4, sa.d, 5, &out.d, i1); note("ztrsv", far(column(unspaced(out, n, ix)), column(x)))
                            for side in [CblasLeft, CblasRight] { let left = side == CblasLeft, b = random(left ? 4 : 3, left ? 3 : 4, real: false), m = Int32(b.count), w = Int32(b[0].count); var sb = dense("z", b, o, 6)
                                cblas_ztrmm(o, side, h, t, unit, m, w, &al, sa.d, 5, &sb.d, 6); let made = left ? times(turned(tri, t), b) : times(b, turned(tri, t)); note("ztrmm", far(grid(sb, b.count, b[0].count, o, 6), mix(k, made, C(), made)))
                                var solved = dense("z", made, o, 6); var single = C(1); cblas_ztrsm(o, side, h, t, unit, m, w, &single, sa.d, 5, &solved.d, 6); note("ztrsm", far(grid(solved, b.count, b[0].count, o, 6), b)) }
                        }
                    } }
                    if kind == "z" {
                        let sa = dense("z", full, o, 5); var out = sy; cblas_zhemv(o, h, 4, &al, sa.d, 5, sx.d, i1, &be, &out.d, i2); note("zhemv", far(column(unspaced(out, n, iy)), want))
                        var a1 = sa, a2 = sa; cblas_zher(o, h, 4, 0.5, sx.d, i1, &a1.d, 5); cblas_zher2(o, h, 4, &al, sx.d, i1, sy.d, i2, &a2.d, 5); note("zher", far(grid(a1, n, n, o, 5), w1, where: inHalf)); note("zher2", far(grid(a2, n, n, o, 5), w2, where: inHalf)); note("other half stays", far(grid(a2, n, n, o, 5), full) { !inHalf($0, $1) })
                        let sym: M = (0..<n).map { i in (0..<n).map { j in inHalf(i, j) ? r[i][j] : r[j][i] } }
                        for side in [CblasLeft, CblasRight] { let left = side == CblasLeft, b = random(left ? 4 : 3, left ? 3 : 4, real: false), c0 = random(b.count, b[0].count, real: false), m = Int32(b.count), w = Int32(b[0].count)
                            for (name, a) in [("zhemm", full), ("zsymm", sym)] { var c = dense("z", c0, o, 6); let sa = dense("z", a, o, 5), sb = dense("z", b, o, 7); if name == "zhemm" { cblas_zhemm(o, side, h, m, w, &al, sa.d, 5, sb.d, 7, &be, &c.d, 6) } else { cblas_zsymm(o, side, h, m, w, &al, sa.d, 5, sb.d, 7, &be, &c.d, 6) }
                                note(name, far(grid(c, b.count, b[0].count, o, 6), mix(k, left ? times(a, b) : times(b, a), l, c0))) } }
                        for t in turns { let a = random((t == CblasNoTrans) ? 4 : 2, (t == CblasNoTrans) ? 2 : 4, real: false), b = random(a.count, a[0].count, real: false), sa = dense("z", a, o, 5), sb = dense("z", b, o, 5), at = turned(a, t), bt = turned(b, t)
                            if t != CblasConjTrans { var c = dense("z", sym, o, 5), d = c; cblas_zsyrk(o, h, t, 4, 2, &al, sa.d, 5, &be, &c.d, 5); note("zsyrk", far(grid(c, 4, 4, o, 5), mix(k, times(at, turned(at, CblasTrans)), l, sym), where: inHalf)); cblas_zsyr2k(o, h, t, 4, 2, &al, sa.d, 5, sb.d, 5, &be, &d.d, 5); note("zsyr2k", far(grid(d, 4, 4, o, 5), mix(C(1), mix(k, times(at, turned(bt, CblasTrans)), k, times(bt, turned(at, CblasTrans))), l, sym), where: inHalf)) }
                            if t != CblasTrans { var c = sa; c = dense("z", full, o, 5); var d = c; cblas_zherk(o, h, t, 4, 2, 0.5, sa.d, 5, 2, &c.d, 5); note("zherk", far(grid(c, 4, 4, o, 5), mix(C(0.5), times(at, turned(at, CblasConjTrans)), C(2), full), where: inHalf)); cblas_zher2k(o, h, t, 4, 2, &al, sa.d, 5, sb.d, 5, 2, &d.d, 5); note("zher2k", far(grid(d, 4, 4, o, 5), mix(C(1), mix(k, times(at, turned(bt, CblasConjTrans)), k.bar, times(bt, turned(at, CblasConjTrans))), C(2), full), where: inHalf)) } }
                    }
                }
            }
        } } }
        for (name, d) in worst.sorted(by: { $0.key < $1.key }) { check(d < small, "\(name) is off by \(d)") }
        // Vectors
        let x = [1.0, 2, -3, 4], y = [5.0, -1, 2, 2]; var out = [0.0, 0], z = y, k = [0.0, 1]
        cblas_zdotu_sub(2, x, 1, y, 1, &out); same(out, [-7, 11], "zdotu"); cblas_zdotc_sub(2, x, 1, y, 1, &out); same(out, [5, -25], "zdotc")
        cblas_zaxpy(2, &k, x, 1, &z, 1); same(z, [3, 0, -2, -1], "zaxpy"); cblas_zscal(2, &k, &z, 1); same(z, [0, 3, 1, -2], "zscal"); cblas_zdscal(2, 2, &z, 1); same(z, [0, 6, 2, -4], "zdscal"); cblas_zcopy(2, x, 1, &z, -1); same(z, [-3, 4, 1, 2], "zcopy backwards")
        var w = y; cblas_zswap(2, &z, 1, &w, 1); same(z, y, "zswap"); same(cblas_dznrm2(2, x, 1), 30.0.squareRoot(), "dznrm2"); same(cblas_dzasum(2, x, 1), 10, "dzasum"); same(cblas_izamax(2, x, 1), 1, "izamax")
        z = x; x.withUnsafeBufferPointer { a in z.withUnsafeMutableBufferPointer { b in cblas_zcopy(1, OpaquePointer(a.baseAddress!), 1, OpaquePointer(b.baseAddress! + 2), 1) } }; same(z, [1, 2, 1, 2], "with opaque pointers")
        same(cblas_dsdot(2, [1, 2], 1, [3, 4], 1), 11, "dsdot"); same(cblas_sdsdot(2, 0.5, [1, 2], 1, [3, 4], 1), 11.5, "sdsdot")
        var a = [3.0, 4], b = [1.0, -2], c = 0.0, s = [0.0, 0]; let a0 = C(3, 4), b0 = C(1, -2); cblas_zrotg(&a, &b, &c, &s); let cs = C(s[0], s[1]), r: C = C(c) * a0 + cs * b0, minus: C = C(-1) * cs.bar * a0, gone: C = C(c) * b0 + minus, long: Double = c * c + s[0] * s[0] + s[1] * s[1]
        check(far([[r]], [[C(a[0], a[1])]]) < 1e-12 && far([[gone]], [[C()]]) < 1e-12 && abs(long - 1) < 1e-12, "zrotg")
        var p = [1.0, 0], q = [0.0, 1]; cblas_zdrot(1, &p, 1, &q, 1, 0.6, 0.8); same(p + q, [0.6, 0.8, -0.8, 0.6], "zdrot")
        for (d1, d2, x1, y1) in [(1.0, 2.0, 3.0, 1.0), (1, 2, 1, 3), (1e9, 1e-9, 1, 2), (1e-9, 3, 1, 1e-6), (2, 3, 1, 0)] {
            var e1 = d1, e2 = d2, x = x1, how = [0.0, 0, 0, 0, 0]; cblas_drotmg(&e1, &e2, &x, y1, &how); var u = [x1], v = [y1]; cblas_drotm(1, &u, 1, &v, 1, how)
            check(abs(u[0] - x) < 1e-9 * max(abs(x), 1) && abs(v[0]) < 1e-9, "drotmg makes zero \(how)"); let was = d1 * x1 * x1 + d2 * y1 * y1; check(abs(e1 * x * x - was) < 1e-9 * was, "drotmg keeps the length")
        }
        finish("BLAS")
    }
}
