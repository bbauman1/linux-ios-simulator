import Foundation

// The work behind ComplexMatrices.swift. Every matrix, however it is stored, first becomes a plain grid, so each operation is written once.

/// What a matrix holds: real or complex numbers
protocol Entry { static var none: Self { get }; static var one: Self { get }; var mirrored: Self { get }; var real: Self { get }; static func + (a: Self, b: Self) -> Self; static func - (a: Self, b: Self) -> Self; static func * (a: Self, b: Self) -> Self; static func / (a: Self, b: Self) -> Self }
extension Float: Entry { static var none: Float { 0 }; static var one: Float { 1 }; var mirrored: Float { self }; var real: Float { self } }
extension Double: Entry { static var none: Double { 0 }; static var one: Double { 1 }; var mirrored: Double { self }; var real: Double { self } }
/// A complex number, laid out as in C
struct Pair<T: BinaryFloatingPoint>: Entry {
    var re: T, im: T
    @inline(__always) init(_ re: T, _ im: T) { self.re = re; self.im = im }
    static var none: Pair { Pair(0, 0) }; static var one: Pair { Pair(1, 0) }
    var mirrored: Pair { Pair(re, -im) }; var real: Pair { Pair(re, 0) }; var size: T { abs(re) + abs(im) }
    @inline(__always) static func + (a: Pair, b: Pair) -> Pair { Pair(a.re + b.re, a.im + b.im) }
    @inline(__always) static func - (a: Pair, b: Pair) -> Pair { Pair(a.re - b.re, a.im - b.im) }
    @inline(__always) static func * (a: Pair, b: Pair) -> Pair { Pair(a.re * b.re - a.im * b.im, a.re * b.im + a.im * b.re) }
    static func / (a: Pair, b: Pair) -> Pair {
        if abs(b.re) >= abs(b.im) { let r = b.im / b.re, d = b.re + b.im * r; return Pair((a.re + a.im * r) / d, (a.im - a.re * r) / d) }
        let r = b.re / b.im, d = b.re * r + b.im; return Pair((a.re * r + a.im) / d, (a.im * r - a.re) / d)
    }
}

func flat(_ trans: CBLAS_TRANSPOSE) -> Bool { trans == CblasNoTrans }
/// Where a vector begins, and its step. One with a negative step begins at its end.
func start<P: Strideable>(_ p: P, _ n: Int32, _ step: Int32) -> (P, Int) where P.Stride == Int { (step < 0 ? p.advanced(by: (1 - Int(n)) * Int(step)) : p, Int(step)) }

/// Where the number of a row and a column lies in memory
enum Layout {
    case square(CBLAS_ORDER, Int32), band(CBLAS_ORDER, CBLAS_UPLO, Int32, Int32), packed(CBLAS_ORDER, CBLAS_UPLO, Int32)
    /// Nothing for numbers outside a band, which are zero
    @inline(__always) func spot(_ i: Int, _ j: Int) -> Int? {
        switch self {
        case .square(let order, let lead): return order == CblasColMajor ? i + j * Int(lead) : i * Int(lead) + j
        case .band(let order, let uplo, let wide, let lead):
            let k = Int(wide); guard abs(i - j) <= k else { return nil }
            return order == CblasColMajor ? (uplo == CblasUpper ? k + i - j : i - j) + j * Int(lead) : (uplo == CblasUpper ? j - i : k + j - i) + i * Int(lead)
        case .packed(let order, let uplo, let n):
            let n = Int(n)
            if order == CblasColMajor { return uplo == CblasUpper ? i + j * (j + 1) / 2 : i + j * (2 * n - j - 1) / 2 }
            return uplo == CblasUpper ? j + i * (2 * n - i - 1) / 2 : j + i * (i + 1) / 2
        }
    }
}
/// The rows of a half in one column, with the diagonal
private func half(_ uplo: CBLAS_UPLO, _ n: Int, _ j: Int) -> Range<Int> { uplo == CblasUpper ? 0..<(j + 1) : j..<n }

struct Grid<E: Entry> {
    var rows: Int, columns: Int, cells: [E]  // row after row
    init(rows: Int, columns: Int) { self.rows = max(rows, 0); self.columns = max(columns, 0); cells = Array(repeating: .none, count: self.rows * self.columns) }
    init(general a: UnsafePointer<E>, _ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ lead: Int32) {
        self.init(rows: Int(m), columns: Int(n)); let l = Int(lead)
        for i in 0..<rows { for j in 0..<columns { cells[i * columns + j] = order == CblasColMajor ? a[i + j * l] : a[i * l + j] } }
    }
    init(band a: UnsafePointer<E>, _ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ below: Int32, _ above: Int32, _ lead: Int32) {
        self.init(rows: Int(m), columns: Int(n)); let l = Int(lead), kl = Int(below), ku = Int(above)
        for i in 0..<rows { for j in max(0, i - kl)..<max(min(columns, i + ku + 1), max(0, i - kl)) { cells[i * columns + j] = order == CblasColMajor ? a[ku + i - j + j * l] : a[kl + j - i + i * l] } }
    }
    /// A symmetric matrix, or one whose halves are conjugates, from one half
    init(mirrored a: UnsafePointer<E>, _ layout: Layout, _ uplo: CBLAS_UPLO, _ n: Int32, conjugate: Bool) {
        self.init(rows: Int(n), columns: Int(n))
        for j in 0..<columns { for i in half(uplo, rows, j) { guard let at = layout.spot(i, j) else { continue }; let v = a[at]; cells[j * columns + i] = conjugate ? v.mirrored : v; cells[i * columns + j] = conjugate && i == j ? v.real : v } }
    }
    /// A triangle
    init(half a: UnsafePointer<E>, _ layout: Layout, _ uplo: CBLAS_UPLO, _ diag: CBLAS_DIAG, _ n: Int32) {
        self.init(rows: Int(n), columns: Int(n))
        for j in 0..<columns { for i in half(uplo, rows, j) { cells[i * columns + j] = i == j && diag == CblasUnit ? .one : layout.spot(i, j).map { a[$0] } ?? .none } }
    }
    func turned(_ trans: CBLAS_TRANSPOSE) -> Grid {
        if trans == CblasNoTrans { return self }
        var out = Grid(rows: columns, columns: rows); let conjugate = trans == CblasConjTrans
        for i in 0..<rows { for j in 0..<columns { let v = cells[i * columns + j]; out.cells[j * rows + i] = conjugate ? v.mirrored : v } }
        return out
    }
    func times(_ other: Grid) -> Grid {
        var out = Grid(rows: rows, columns: other.columns); let n = other.columns, inner = columns
        out.cells.withUnsafeMutableBufferPointer { out in cells.withUnsafeBufferPointer { a in other.cells.withUnsafeBufferPointer { b in
            for i in 0..<rows { for k in 0..<inner { let v = a[i * inner + k]; for j in 0..<n { out[i * n + j] = out[i * n + j] + v * b[k * n + j] } } }
        } } }
        return out
    }
    func plus(_ other: Grid) -> Grid { var out = self; for i in cells.indices { out.cells[i] = cells[i] + other.cells[i] }; return out }
    func scaled(_ k: E) -> Grid { var out = self; for i in cells.indices { out.cells[i] = k * cells[i] }; return out }
}
/// Whether to leave out what was there before: then it may be anything, even not a number.
private func isNone<E: Entry>(_ k: E) -> Bool { if let k = k as? Pair<Float> { return k.re == 0 && k.im == 0 }; if let k = k as? Pair<Double> { return k.re == 0 && k.im == 0 }; if let k = k as? Float { return k == 0 }; return k as? Double == 0 }

func each<E: Entry>(_ n: Int32, _ x: UnsafePointer<E>, _ ix: Int32, _ y: UnsafeMutablePointer<E>, _ iy: Int32, _ make: (E, E) -> E) { let (x, a) = start(x, n, ix), (y, b) = start(y, n, iy); for i in 0..<Int(max(n, 0)) { y[i * b] = make(y[i * b], x[i * a]) } }
func both<E: Entry>(_ n: Int32, _ x: UnsafeMutablePointer<E>, _ ix: Int32, _ y: UnsafeMutablePointer<E>, _ iy: Int32, _ make: (E, E) -> (E, E)) { let (x, a) = start(x, n, ix), (y, b) = start(y, n, iy); for i in 0..<Int(max(n, 0)) { (x[i * a], y[i * b]) = make(x[i * a], y[i * b]) } }
func alone<E: Entry>(_ n: Int32, _ x: UnsafeMutablePointer<E>, _ ix: Int32, _ make: (E) -> E) { guard ix > 0 else { return }; for i in 0..<Int(max(n, 0)) { x[i * Int(ix)] = make(x[i * Int(ix)]) } }
func dot<E: Entry>(_ n: Int32, _ x: UnsafePointer<E>, _ ix: Int32, _ y: UnsafePointer<E>, _ iy: Int32, conjugate: Bool = false) -> E {
    let (x, a) = start(x, n, ix), (y, b) = start(y, n, iy); var sum = E.none
    for i in 0..<Int(max(n, 0)) { sum = sum + (conjugate ? x[i * a].mirrored : x[i * a]) * y[i * b] }; return sum
}
func largest<T>(_ n: Int32, _ x: UnsafePointer<Pair<T>>, _ ix: Int32) -> Int32 { var best: T = -1, at: Int32 = 0; if ix > 0 { for i in 0..<max(n, 0) where x[Int(i) * Int(ix)].size > best { best = x[Int(i) * Int(ix)].size; at = i } }; return at }

/// y = k A x + l y
func apply<E: Entry>(_ a: Grid<E>, _ k: E, _ x: UnsafePointer<E>, _ ix: Int32, _ l: E, _ y: UnsafeMutablePointer<E>, _ iy: Int32) {
    let (x, p) = start(x, Int32(a.columns), ix), (y, q) = start(y, Int32(a.rows), iy), fresh = isNone(l)
    for i in 0..<a.rows { var sum = E.none; for j in 0..<a.columns { sum = sum + a.cells[i * a.columns + j] * x[j * p] }; y[i * q] = fresh ? k * sum : k * sum + l * y[i * q] }
}
/// C = k (made) + l C, all of it or one half
func store<E: Entry>(_ made: Grid<E>, _ order: CBLAS_ORDER, _ k: E, _ l: E, _ c: UnsafeMutablePointer<E>, _ lead: Int32, half uplo: CBLAS_UPLO? = nil, real: Bool = false) {
    let fresh = isNone(l), layout = Layout.square(order, lead)
    for j in 0..<made.columns { for i in uplo.map({ half($0, made.rows, j) }) ?? 0..<made.rows {
        let at = layout.spot(i, j)!, v = k * made.cells[i * made.columns + j], sum = fresh ? v : v + l * c[at]; c[at] = real && i == j ? sum.real : sum
    } }
}
func outer<E: Entry>(_ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ k: E, _ x: UnsafePointer<E>, _ ix: Int32, _ y: UnsafePointer<E>, _ iy: Int32, _ a: UnsafeMutablePointer<E>, _ lead: Int32, conjugate: Bool) {
    let (x, p) = start(x, m, ix), (y, q) = start(y, n, iy), layout = Layout.square(order, lead)
    for i in 0..<Int(max(m, 0)) { for j in 0..<Int(max(n, 0)) { let at = layout.spot(i, j)!; a[at] = a[at] + k * x[i * p] * (conjugate ? y[j * q].mirrored : y[j * q]) } }
}
/// Adds k x xᵀ, or k x xᴴ, to one half
func square<E: Entry>(_ layout: Layout, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: E, _ x: UnsafePointer<E>, _ ix: Int32, _ a: UnsafeMutablePointer<E>, conjugate: Bool) {
    let (x, p) = start(x, n, ix), n = Int(max(n, 0))
    for j in 0..<n { for i in half(uplo, n, j) { let at = layout.spot(i, j)!, v = a[at] + k * x[i * p] * (conjugate ? x[j * p].mirrored : x[j * p]); a[at] = conjugate && i == j ? v.real : v } }
}
/// Adds k x yᵀ + k y xᵀ, or k x yᴴ + k̅ y xᴴ, to one half
func square<E: Entry>(_ layout: Layout, _ uplo: CBLAS_UPLO, _ n: Int32, _ k: E, _ x: UnsafePointer<E>, _ ix: Int32, _ y: UnsafePointer<E>, _ iy: Int32, _ a: UnsafeMutablePointer<E>, conjugate: Bool) {
    let (x, p) = start(x, n, ix), (y, q) = start(y, n, iy), n = Int(max(n, 0)); func other(_ v: E) -> E { conjugate ? v.mirrored : v }
    for j in 0..<n { for i in half(uplo, n, j) { let at = layout.spot(i, j)!, v = a[at] + k * x[i * p] * other(y[j * q]) + other(k) * y[i * q] * other(x[j * p]); a[at] = conjugate && i == j ? v.real : v } }
}

/// Solves T X = B for many columns, in place. B is row after row.
private func solve<E: Entry>(_ t: Grid<E>, upper: Bool, _ b: inout Grid<E>) {
    let n = t.rows, w = b.columns
    for step in 0..<n {
        let i = upper ? n - 1 - step : step, d = t.cells[i * n + i]
        for k in upper ? (i + 1)..<n : 0..<i { let v = t.cells[i * n + k]; for j in 0..<w { b.cells[i * w + j] = b.cells[i * w + j] - v * b.cells[k * w + j] } }
        for j in 0..<w { b.cells[i * w + j] = b.cells[i * w + j] / d }
    }
}
private func column<E: Entry>(_ n: Int, _ x: UnsafeMutablePointer<E>, _ ix: Int32, _ make: (inout Grid<E>) -> Void) {
    let (x, p) = start(x, Int32(n), ix); var all = Grid<E>(rows: n, columns: 1); for i in 0..<n { all.cells[i] = x[i * p] }; make(&all); for i in 0..<n { x[i * p] = all.cells[i] }
}
func multiply<E: Entry>(_ t: Grid<E>, _ trans: CBLAS_TRANSPOSE, _ x: UnsafeMutablePointer<E>, _ ix: Int32) { column(t.rows, x, ix) { $0 = t.turned(trans).times($0) } }
func solve<E: Entry>(_ t: Grid<E>, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ x: UnsafeMutablePointer<E>, _ ix: Int32) { column(t.rows, x, ix) { solve(t.turned(trans), upper: (uplo == CblasUpper) == flat(trans), &$0) } }
func multiply<E: Entry>(_ t: Grid<E>, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ side: CBLAS_SIDE, _ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ k: E, _ b: UnsafeMutablePointer<E>, _ lead: Int32) {
    let old = Grid(general: UnsafePointer(b), order, m, n, lead), t = t.turned(trans); store(side == CblasLeft ? t.times(old) : old.times(t), order, k, .none, b, lead)
}
func solve<E: Entry>(_ t: Grid<E>, _ uplo: CBLAS_UPLO, _ trans: CBLAS_TRANSPOSE, _ side: CBLAS_SIDE, _ order: CBLAS_ORDER, _ m: Int32, _ n: Int32, _ k: E, _ b: UnsafeMutablePointer<E>, _ lead: Int32) {
    var all = Grid(general: UnsafePointer(b), order, m, n, lead).scaled(k); let upper = (uplo == CblasUpper) == flat(trans), t = t.turned(trans)
    // X T = B is Tᵀ Xᵀ = Bᵀ.
    if side == CblasLeft { solve(t, upper: upper, &all) } else { all = all.turned(CblasTrans); solve(t.turned(CblasTrans), upper: !upper, &all); all = all.turned(CblasTrans) }
    store(all, order, .one, .none, b, lead)
}

/// The turn that makes b zero
func turn<T>(_ a: UnsafeMutablePointer<Pair<T>>, _ b: UnsafePointer<Pair<T>>, _ c: UnsafeMutablePointer<T>, _ s: UnsafeMutablePointer<Pair<T>>) { turn(a, b.pointee, c, s) }
func turn<T>(_ a: UnsafeMutablePointer<Pair<T>>, _ b: Pair<T>, _ c: UnsafeMutablePointer<T>, _ s: UnsafeMutablePointer<Pair<T>>) {
    func length(_ v: Pair<T>) -> T { let m = max(abs(v.re), abs(v.im)); if m == 0 { return 0 }; let x = v.re / m, y = v.im / m; return m * (x * x + y * y).squareRoot() }
    let first = a.pointee, l = length(first); guard l != 0 else { c.pointee = 0; s.pointee = .one; a.pointee = b; return }
    let r = length(Pair(l, length(b))), way = Pair(first.re / l, first.im / l), v = way * b.mirrored
    c.pointee = l / r; s.pointee = Pair(v.re / r, v.im / r); a.pointee = Pair(way.re * r, way.im * r)
}
/// The four numbers of a modified turn
func bend<T: BinaryFloatingPoint>(_ how: UnsafePointer<T>) -> (T, T, T, T) {
    switch how[0] { case -2: (1, 0, 0, 1); case -1: (how[1], how[3], how[2], how[4]); case 0: (1, how[3], how[2], 1); default: (how[1], 1, -1, how[4]) }
}
func bend<T: BinaryFloatingPoint>(_ d1: UnsafeMutablePointer<T>, _ d2: UnsafeMutablePointer<T>, _ x1: UnsafeMutablePointer<T>, _ y1: T, _ how: UnsafeMutablePointer<T>) {
    var a = d1.pointee, b = d2.pointee, x = x1.pointee, h: (T, T, T, T) = (1, 0, 0, 1), kind: T
    func nothing() { d1.pointee = 0; d2.pointee = 0; x1.pointee = 0; how[0] = -1; for i in 1...4 { how[i] = 0 } }
    if a < 0 { return nothing() }
    let p2 = b * y1; if p2 == 0 { how[0] = -2; return }
    let p1 = a * x, q2 = p2 * y1, q1 = p1 * x
    if abs(q1) > abs(q2) {
        h = (1, p2 / p1, -y1 / x, 1); let u = 1 - h.1 * h.2; if u <= 0 { return nothing() }; kind = 0; a /= u; b /= u; x *= u
    } else {
        if q2 < 0 { return nothing() }
        h = (p1 / p2, 1, -1, x / y1); let u = 1 + h.0 * h.3; kind = 1; (a, b) = (b / u, a / u); x = y1 * u
    }
    // Keeps the weights within reach.
    let g: T = 4096, high = g * g, low = 1 / high
    while a != 0, abs(a) <= low || abs(a) >= high { kind = -1; if abs(a) <= low { a *= high; x /= g; h.0 /= g; h.1 /= g } else { a /= high; x *= g; h.0 *= g; h.1 *= g } }
    while b != 0, abs(b) <= low || abs(b) >= high { kind = -1; if abs(b) <= low { b *= high; h.2 /= g; h.3 /= g } else { b /= high; h.2 *= g; h.3 *= g } }
    d1.pointee = a; d2.pointee = b; x1.pointee = x; how[0] = kind
    if kind == -1 { (how[1], how[2], how[3], how[4]) = (h.0, h.2, h.1, h.3) } else if kind == 0 { how[2] = h.2; how[3] = h.1 } else { how[1] = h.0; how[4] = h.3 }
}
