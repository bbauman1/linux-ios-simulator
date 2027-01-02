import Foundation

/// The functions of kernels/kernels.cpp, in a library of their own that is opened with the first network
struct Kernels: @unchecked Sendable {
    typealias F = UnsafePointer<Float>
    typealias M = UnsafeMutablePointer<Float>
    typealias L = UnsafePointer<Int>
    let matmul: @convention(c) (F, F, Int, Int, Int, Int32, Int32, M) -> Void
    let conv, deconv: @convention(c) (F, Int, Int, F, Int, Int, L, F?, M) -> Void
    let pool: @convention(c) (Int32, F, Int, L, L, Int32, M) -> Void
    let unary: @convention(c) (Int32, F, Int, Float, Float, M) -> Void
    let binary: @convention(c) (Int32, F, L, F, L, Int, L, M) -> Void
    let strided: @convention(c) (F, Int, L, L, M) -> Void
    let reduce: @convention(c) (Int32, F, Int, Int, M) -> Void
    let softmax: @convention(c) (F, Int, Int, M) -> Void
    let normalize: @convention(c) (F, Int, Int, Float, Int32, M) -> Void
    let resize: @convention(c) (F, Int, Int, Int, F, Int, F, Int, Int32, M) -> Void

    private static let loaded: Kernels? = {
        guard let library = dlopen("libTapsimNeural.so", RTLD_NOW | RTLD_LOCAL) else { return nil }
        func find<T>(_ name: String) -> T { unsafeBitCast(dlsym(library, "sim_nn_" + name)!, to: T.self) }
        return Kernels(matmul: find("matmul"), conv: find("conv"), deconv: find("deconv"), pool: find("pool"), unary: find("unary"), binary: find("binary"), strided: find("strided"),
                       reduce: find("reduce"), softmax: find("softmax"), normalize: find("normalize"), resize: find("resize"))
    }()
    static func open() throws { if loaded == nil { throw MLModelError(.generic, "libTapsimNeural.so, which runs networks, is missing beside Core ML") } }
    static var use: Kernels { loaded! }
}
func broken(_ text: String) -> MLModelError { MLModelError(.generic, text) }

/// The functions of one number, by the number that kernels.cpp has for them
enum Unary: Int32 {
    case relu, leaky, tanh, scaledTanh, sigmoid, linear, hardSigmoid, elu, thresholdedRelu, softsign, softplus, exp, log, sqrt, rsqrt, inverse, abs, threshold, ceil, floor, sign, round, exp2, sin, cos, tan, asin, acos
    case atan, sinh, cosh, asinh, acosh, atanh, erf, gelu, geluTanh, geluSigmoid, clip, not, square, trunc, silu, isTrue, parametricSoftplus, clampedRelu
}
enum Binary: Int32 { case add, sub, mul, div, max, min, pow, floorDiv, mod, equal, notEqual, less, lessEqual, greater, greaterEqual, and, or, xor }
enum Reduction: Int32 { case sum, mean, prod, logSum, sumSquare, l1, l2, max, min, argmax, argmin, logSumExp }

/// Numbers in a shape. All are floats in memory; `kind` says what they stand for. What is in it never changes once it is made.
struct Tensor: @unchecked Sendable {
    enum Kind { case float, int, bool }
    final class Memory { let p: UnsafeMutablePointer<Float>, size: Int; init(_ n: Int) { (p, size) = Kept.take(n) }; deinit { Kept.give(p, size) } }
    /// Large pieces of memory are kept for the next layer. Getting fresh ones from the system for each takes longer than many layers need.
    private enum Kept {
        private static let lock = NSLock(), most = 32 << 20
        nonisolated(unsafe) private static var pieces: [Int: [UnsafeMutablePointer<Float>]] = [:], total = 0
        static func take(_ n: Int) -> (UnsafeMutablePointer<Float>, Int) {
            guard n >= 16384 else { return (.allocate(capacity: Swift.max(n, 1)), 0) }
            let step = 1 << (Int.bitWidth - n.leadingZeroBitCount - 3), size = (n + step - 1) / step * step
            if let p = lock.withLock({ () -> UnsafeMutablePointer<Float>? in guard let p = pieces[size]?.popLast() else { return nil }; total -= size; return p }) { return (p, size) }
            return (.allocate(capacity: size), size)
        }
        static func give(_ p: UnsafeMutablePointer<Float>, _ size: Int) {
            if size > 0, lock.withLock({ guard total + size <= most else { return false }; total += size; pieces[size, default: []].append(p); return true }) { return }
            p.deallocate()
        }
    }
    var shape: [Int], kind: Kind, memory: Memory
    var count: Int { shape.reduce(1, *) }
    var rank: Int { shape.count }
    var p: UnsafeMutablePointer<Float> { memory.p }

    /// Room that the caller fills
    init(_ shape: [Int], _ kind: Kind = .float) { self.shape = shape; self.kind = kind; memory = Memory(shape.reduce(1, *)) }
    init(_ shape: [Int], _ kind: Kind = .float, filled v: Float) { self.init(shape, kind); p.initialize(repeating: v, count: count) }
    init(_ shape: [Int], _ values: [Float], _ kind: Kind = .float) { self.init(shape, kind); precondition(values.count == count); for (i, v) in values.enumerated() { p[i] = v } }
    init(ints: [Int], scalar: Bool = false) { self.init(scalar ? [] : [ints.count], ints.map { Float($0) }, .int) }
    var values: UnsafeBufferPointer<Float> { UnsafeBufferPointer(start: p, count: count) }
    /// Whole numbers, such as a shape or places
    var ints: [Int] { values.map { Self.whole($0) } }
    static func whole(_ v: Float) -> Int { v.isNaN ? 0 : v >= 9e18 ? .max : v <= -9e18 ? .min : Int(v) }
    func axis(_ a: Int) -> Int { a < 0 ? a + rank : a }
    static func steps(_ shape: [Int]) -> [Int] { var s = [Int](repeating: 1, count: shape.count); for i in shape.indices.dropLast().reversed() { s[i] = s[i + 1] * shape[i + 1] }; return s }

    func reshaped(_ to: [Int]) throws -> Tensor {
        var new = self; new.shape = to
        guard new.count == count else { throw broken("The network can't put \(shape) into \(to)") }
        return new
    }
    func cast(_ to: Kind) -> Tensor {
        if to == kind { return self }
        var new = to == .bool ? unary(.isTrue) : to == .int && kind == .float ? unary(.trunc) : self; new.kind = to; return new
    }

    // MARK: One number at a time
    func unary(_ f: Unary, _ a: Float = 0, _ b: Float = 0) -> Tensor { let y = Tensor(shape, kind); Kernels.use.unary(f.rawValue, p, count, a, b, y.p); return y }
    static func broadcast(_ a: [Int], _ b: [Int]) throws -> [Int] {
        let n = Swift.max(a.count, b.count), a = [Int](repeating: 1, count: n - a.count) + a, b = [Int](repeating: 1, count: n - b.count) + b
        return try zip(a, b).map { x, y in guard x == y || x == 1 || y == 1 else { throw broken("The network can't bring \(a) and \(b) together") }; return x == 1 ? y : x }
    }
    /// The steps that read this as if it had the larger shape
    func steps(in shape: [Int]) -> [Int] { let own = Self.steps(self.shape), gap = shape.count - rank; return shape.indices.map { $0 < gap || self.shape[$0 - gap] == 1 && shape[$0] != 1 ? 0 : own[$0 - gap] } }
    func binary(_ f: Binary, _ other: Tensor) throws -> Tensor {
        var to = try Self.broadcast(shape, other.shape); let real = to; if to.isEmpty { to = [1] }
        let isWhole = kind != .float && other.kind != .float, out = Tensor(real, f.rawValue >= 9 ? .bool : isWhole ? .int : .float); if out.count == 0 { return out }
        // Dimensions that both sides step through without a gap become one, so that rows are long.
        var sa = steps(in: to), sb = other.steps(in: to), i = to.count - 1
        while i > 0 { if sa[i - 1] == sa[i] * to[i], sb[i - 1] == sb[i] * to[i] { to[i - 1] *= to[i]; sa[i - 1] = sa[i]; sb[i - 1] = sb[i]; to.remove(at: i); sa.remove(at: i); sb.remove(at: i) }; i -= 1 }
        Kernels.use.binary(f.rawValue, p, sa, other.p, sb, to.count, to, out.p)
        return f == .div && isWhole ? out.unary(.trunc) : out
    }
    func binary(_ f: Binary, _ v: Float) throws -> Tensor { try binary(f, Tensor([], kind, filled: v)) }

    // MARK: Moving numbers
    func strided(_ to: [Int], from: Int = 0, _ steps: [Int]) -> Tensor {
        let out = Tensor(to, kind); if out.count == 0 { return out }
        Kernels.use.strided(p + from, Swift.max(to.count, 1), to.isEmpty ? [1] : to, steps.isEmpty ? [1] : steps, out.p); return out
    }
    func broadcast(to: [Int]) throws -> Tensor {
        guard shape != to else { return self }
        guard try Self.broadcast(shape, to) == to else { throw broken("The network can't spread \(shape) over \(to)") }
        return strided(to, steps(in: to))
    }
    func transposed(_ order: [Int]) throws -> Tensor {
        let order = order.map(axis); guard order.sorted() == Array(shape.indices) else { throw broken("The network can't turn \(shape) by \(order)") }
        if order == Array(shape.indices) { return self }
        let own = Self.steps(shape), to = order.map { shape[$0] }
        // Nothing moves when only dimensions of one change places.
        if order.filter({ shape[$0] != 1 }) == order.filter({ shape[$0] != 1 }).sorted() { return try reshaped(to) }
        return strided(to, order.map { own[$0] })
    }
    /// The dimension goes to the end, and back again with `fromEnd`.
    func toEnd(_ a: Int) throws -> Tensor { try transposed(shape.indices.filter { $0 != a } + [a]) }
    func fromEnd(_ a: Int) throws -> Tensor { var order = Array(0..<rank - 1); order.insert(rank - 1, at: a); return try transposed(order) }
    func sliced(_ a: Int, _ from: Int, _ to: Int, step: Int = 1) -> Tensor {
        var s = shape, k = Self.steps(shape); let gap = k[a]; s[a] = step > 0 ? Swift.max(0, (to - from + step - 1) / step) : Swift.max(0, (from - to - step - 1) / -step); k[a] *= step
        return strided(s, from: from * gap, k)
    }
    func reversed(_ a: Int) -> Tensor { sliced(a, shape[a] - 1, -1, step: -1) }
    static func concat(_ all: [Tensor], _ a: Int) throws -> Tensor {
        guard let first = all.first else { throw broken("There is nothing to put together") }
        if all.count == 1 { return first }
        let a = first.axis(a); var shape = first.shape
        guard all.allSatisfy({ t in t.rank == first.rank && t.shape.indices.allSatisfy { $0 == a || t.shape[$0] == shape[$0] } }) else { throw broken("The network can't put \(all.map(\.shape)) together") }
        shape[a] = all.reduce(0) { $0 + $1.shape[a] }
        let out = Tensor(shape, first.kind), outer = shape[..<a].reduce(1, *), inner = shape[(a + 1)...].reduce(1, *); var at = 0
        for t in all { let n = t.shape[a] * inner; for o in 0..<outer { (out.p + (o * shape[a] * inner + at)).update(from: t.p + o * n, count: n) }; at += n }
        return out
    }
    func split(_ a: Int, _ sizes: [Int]) throws -> [Tensor] {
        let a = axis(a); guard sizes.reduce(0, +) == shape[a] else { throw broken("The network can't cut \(shape) into \(sizes)") }
        var at = 0; return sizes.map { n in defer { at += n }; return sliced(a, at, at + n) }
    }
    func tiled(_ times: [Int]) throws -> Tensor {
        let gap = [Int](repeating: 1, count: Swift.max(0, times.count - rank)); var out = try reshaped(gap + shape)
        for (a, n) in times.enumerated() where n != 1 { out = n == 0 ? Tensor(out.shape.enumerated().map { $0.offset == a ? 0 : $0.element }, kind) : try Self.concat([Tensor](repeating: out, count: n), a) }
        return out
    }
    enum Filling { case constant(Float), reflect, replicate }
    /// Room before and after each dimension, for the last ones if there are fewer pairs than dimensions
    func padded(_ amounts: [(Int, Int)], _ with: Filling) throws -> Tensor {
        var out = self; let gap = rank - amounts.count
        for (i, (before, after)) in amounts.enumerated() where before != 0 || after != 0 {
            let a = i + gap, n = out.shape[a]; var shape = out.shape; shape[a] = n + before + after
            let places = (0..<shape[a]).map { i -> Int in
                let at = i - before; if at >= 0 && at < n { return at }
                switch with { case .constant: return -1; case .replicate: return at < 0 ? 0 : n - 1; case .reflect: let round = Swift.max(1, 2 * n - 2), m = ((at % round) + round) % round; return m < n ? m : round - m }
            }
            var other: Float = 0; if case .constant(let v) = with { other = v }
            out = out.picked(a, places, other: other)
        }
        return out
    }
    /// Takes slices of one dimension by their places; -1 stands for a slice of `other`.
    func picked(_ a: Int, _ places: [Int], other: Float = 0) -> Tensor {
        var to = shape; to[a] = places.count; let out = Tensor(to, kind), outer = shape[..<a].reduce(1, *), inner = shape[(a + 1)...].reduce(1, *)
        for o in 0..<outer { for (i, at) in places.enumerated() {
            let q = out.p + (o * places.count + i) * inner
            if at < 0 { q.update(repeating: other, count: inner) } else { q.update(from: p + (o * shape[a] + at) * inner, count: inner) }
        } }
        return out
    }

    // MARK: Many numbers together
    func reduced(_ f: Reduction, _ axes: [Int], keep: Bool) throws -> Tensor {
        let gone = axes.isEmpty ? Set(shape.indices) : Set(axes.map(axis)), stays = shape.indices.filter { !gone.contains($0) }, n = gone.reduce(1) { $0 * shape[$1] }
        let x = try transposed(stays + gone.sorted()), out = Tensor(shape.indices.compactMap { gone.contains($0) ? keep ? 1 : nil : shape[$0] }, f == .argmax || f == .argmin ? .int : kind)
        Kernels.use.reduce(f.rawValue, x.p, out.count, n, out.p); return out
    }
    func softmax(_ a: Int) throws -> Tensor {
        let a = axis(a), x = try toEnd(a), y = Tensor(x.shape); let n = shape[a]; if count == 0 { return self }
        Kernels.use.softmax(x.p, count / n, n, y.p); return try y.fromEnd(a)
    }
    func cumulated(_ a: Int, exclusive: Bool, reverse: Bool) throws -> Tensor {
        let a = axis(a), n = shape[a]; var x = try toEnd(a); if reverse { x = x.reversed(rank - 1) }
        let y = Tensor(x.shape, kind)
        for r in 0..<(n == 0 ? 0 : count / n) { var sum: Float = 0; for i in r * n..<(r + 1) * n { if exclusive { y.p[i] = sum; sum += x.p[i] } else { sum += x.p[i]; y.p[i] = sum } } }
        return try (reverse ? y.reversed(rank - 1) : y).fromEnd(a)
    }
    /// The places of the numbers from the smallest on, or from the largest
    func sorted(_ a: Int, down: Bool, first k: Int? = nil) throws -> (values: Tensor, places: Tensor) {
        let a = axis(a), x = try toEnd(a), n = shape[a], k = Swift.min(k ?? n, n), to = x.shape.dropLast() + [k], values = Tensor(Array(to), kind), places = Tensor(Array(to), .int)
        for r in 0..<(n == 0 ? 0 : count / n) {
            let row = x.p + r * n, all = (0..<n).sorted { row[$0] == row[$1] ? $0 < $1 : down ? row[$0] > row[$1] : row[$0] < row[$1] }
            for i in 0..<k { values.p[r * k + i] = row[all[i]]; places.p[r * k + i] = Float(all[i]) }
        }
        return (try values.fromEnd(a), try places.fromEnd(a))
    }
    func matmul(_ other: Tensor, turn: Bool = false, turnOther: Bool = false) throws -> Tensor {
        let a = rank == 1 ? try reshaped([1, shape[0]]) : self, b = other.rank == 1 ? try other.reshaped([other.shape[0], 1]) : other
        let (ar, ac) = (a.shape[a.rank - 2], a.shape[a.rank - 1]), (br, bc) = (b.shape[b.rank - 2], b.shape[b.rank - 1]), m = turn ? ac : ar, k = turn ? ar : ac, n = turnOther ? br : bc
        guard k == (turnOther ? bc : br) else { throw broken("The network can't multiply \(shape) and \(other.shape)") }
        let outer = try Self.broadcast(Array(a.shape.dropLast(2)), Array(b.shape.dropLast(2))), out = Tensor(outer + [m, n]), rounds = outer.reduce(1, *)
        // One matrix on the right: all rows of the left side at once
        if b.count == br * bc, !turn { Kernels.use.matmul(a.p, b.p, rounds * m, n, k, 0, turnOther ? 1 : 0, out.p) } else {
            let sa = Tensor(pretending: Array(a.shape.dropLast(2))).steps(in: outer), sb = Tensor(pretending: Array(b.shape.dropLast(2))).steps(in: outer), all = Self.steps(outer)
            for r in 0..<rounds {
                var ia = 0, ib = 0; for d in outer.indices { let i = r / all[d] % outer[d]; ia += i * sa[d]; ib += i * sb[d] }
                Kernels.use.matmul(a.p + ia * ar * ac, b.p + ib * br * bc, m, n, k, turn ? 1 : 0, turnOther ? 1 : 0, out.p + r * m * n)
            }
        }
        var shape = out.shape; if self.rank == 1 { shape.remove(at: shape.count - 2) }; if other.rank == 1 { shape.removeLast() }
        return try out.reshaped(shape)
    }
    /// Only a shape, to ask for its steps
    private init(pretending shape: [Int]) { self.shape = shape; kind = .float; memory = Memory(1) }

    // MARK: Gathering and scattering
    func gathered(_ places: Tensor, _ a: Int, batch: Int = 0) throws -> Tensor {
        let a = axis(a), n = shape[a]
        let all = try places.ints.map { i -> Int in let i = i < 0 ? i + n : i; guard i >= 0, i < n else { throw broken("The network asks for place \(i) of \(n)") }; return i }
        if batch == 0 { return try picked(a, all).reshaped(Array(shape[..<a]) + places.shape + Array(shape[(a + 1)...])) }
        // The first dimensions belong together on both sides.
        let rounds = shape[..<batch].reduce(1, *), own = count / rounds, each = places.count / rounds, rest = Array(shape[batch...])
        let parts = try (0..<rounds).map { r -> Tensor in
            let one = Tensor(rest, kind); one.p.update(from: p + r * own, count: own)
            return try one.picked(a - batch, Array(all[r * each..<(r + 1) * each])).reshaped([1] + rest[..<(a - batch)] + Array(places.shape[batch...]) + rest[(a - batch + 1)...])
        }
        let whole = try Self.concat(parts, 0); return try whole.reshaped(Array(shape[..<batch]) + whole.shape.dropFirst())
    }
    /// For every number of `places`, which stands for one along the dimension, the offset in this tensor
    private func along(_ places: Tensor, _ a: Int) throws -> [Int] {
        let own = Self.steps(shape), other = Self.steps(places.shape), n = shape[a]
        return try (0..<places.count).map { i in
            var at = Self.whole(places.p[i]); if at < 0 { at += n }; guard at >= 0, at < n else { throw broken("The network asks for place \(at) of \(n)") }
            var sum = at * own[a]; for d in shape.indices where d != a { sum += i / other[d] % places.shape[d] * own[d] }; return sum
        }
    }
    func gatheredAlong(_ places: Tensor, _ a: Int) throws -> Tensor { let out = Tensor(places.shape, kind); for (i, at) in try along(places, axis(a)).enumerated() { out.p[i] = p[at] }; return out }
    func copied() -> Tensor { let new = Tensor(shape, kind); new.p.update(from: p, count: count); return new }
    private static func put(_ mode: String, _ to: UnsafeMutablePointer<Float>, _ v: Float) {
        switch mode { case "add": to.pointee += v; case "sub": to.pointee -= v; case "mul": to.pointee *= v; case "div": to.pointee /= v; case "max": to.pointee = Swift.max(to.pointee, v); case "min": to.pointee = Swift.min(to.pointee, v); default: to.pointee = v }
    }
    func scatteredAlong(_ places: Tensor, _ updates: Tensor, _ a: Int, _ mode: String) throws -> Tensor {
        let out = copied(); for (i, at) in try along(places, axis(a)).enumerated() { Self.put(mode, out.p + at, updates.p[i]) }; return out
    }
    func scattered(_ places: Tensor, _ updates: Tensor, _ a: Int, _ mode: String) throws -> Tensor {
        let a = axis(a), out = copied(), n = shape[a], inner = shape[(a + 1)...].reduce(1, *), outer = shape[..<a].reduce(1, *), all = places.ints
        for o in 0..<outer { for (j, i) in all.enumerated() {
            let i = i < 0 ? i + n : i; guard i >= 0, i < n else { throw broken("The network writes to place \(i) of \(n)") }
            for k in 0..<inner { Self.put(mode, out.p + (o * n + i) * inner + k, updates.p[(o * all.count + j) * inner + k]) }
        } }
        return out
    }
    /// Where the slices begin that rows of places stand for, after dimensions that both have in common
    private func corners(_ places: Tensor, _ batch: Int) throws -> (at: [Int], size: Int) {
        let depth = places.shape.last ?? 1, own = Self.steps(shape), rows = places.count / Swift.max(depth, 1), rounds = shape[..<batch].reduce(1, *), each = rows / Swift.max(rounds, 1), whole = shape[batch...].reduce(1, *)
        return (try (0..<rows).map { r in
            try (0..<depth).reduce(r / Swift.max(each, 1) * whole) { sum, d in
                var i = Self.whole(places.p[r * depth + d]); let n = shape[batch + d]; if i < 0 { i += n }; guard i >= 0, i < n else { throw broken("The network asks for place \(i) of \(n)") }; return sum + i * own[batch + d]
            }
        }, shape[(batch + depth)...].reduce(1, *))
    }
    func gatheredND(_ places: Tensor, batch: Int = 0) throws -> Tensor {
        let (at, size) = try corners(places, batch), out = Tensor(places.shape.dropLast() + shape[(batch + (places.shape.last ?? 0))...], kind)
        for (i, from) in at.enumerated() { (out.p + i * size).update(from: p + from, count: size) }; return out
    }
    func scatteredND(_ places: Tensor, _ updates: Tensor, _ mode: String) throws -> Tensor {
        let (at, size) = try corners(places, 0), out = copied()
        for (i, to) in at.enumerated() { for k in 0..<size { Self.put(mode, out.p + to + k, updates.p[i * size + k]) } }; return out
    }
    static func select(_ c: Tensor, _ a: Tensor, _ b: Tensor) throws -> Tensor {
        let to = try Self.broadcast(Self.broadcast(c.shape, a.shape), b.shape), c = try c.broadcast(to: to), a = try a.broadcast(to: to), b = try b.broadcast(to: to), out = Tensor(to, a.kind)
        for i in 0..<out.count { out.p[i] = c.p[i] != 0 ? a.p[i] : b.p[i] }; return out
    }
    /// The places of what isn't zero, a row for each
    var nonZero: Tensor {
        let own = Self.steps(shape), all = (0..<count).filter { p[$0] != 0 }
        return Tensor([all.count, rank], all.flatMap { i in shape.indices.map { Float(i / own[$0] % shape[$0]) } }, .int)
    }
    /// Keeps a band around the diagonal; a negative width keeps all of that side.
    func band(_ low: Int, _ high: Int) -> Tensor {
        let out = copied(), h = shape[rank - 2], w = shape[rank - 1]
        for i in 0..<count { let y = i / w % h, x = i % w; if low >= 0 && y - x > low || high >= 0 && x - y > high { out.p[i] = 0 } }; return out
    }
    /// SplitMix64, so that a seed gives the same numbers each time
    static func random(_ shape: [Int], seed: Int, _ next: (() -> Float) -> Float) -> Tensor {
        var state = seed < 0 ? UInt64.random(in: 0 ... .max) : UInt64(seed), out = Tensor(shape); out.kind = .float
        func one() -> Float { state &+= 0x9E37_79B9_7F4A_7C15; var z = state; z = (z ^ z >> 30) &* 0xBF58_476D_1CE4_E5B9; z = (z ^ z >> 27) &* 0x94D0_49BB_1331_11EB; return Float((z ^ z >> 31) >> 40) * 0x1p-24 }
        for i in 0..<out.count { out.p[i] = next(one) }; return out
    }
    static func normal(_ one: () -> Float, _ mean: Float, _ spread: Float) -> Float { mean + spread * (-2 * Foundation.log(Swift.max(one(), 1e-12))).squareRoot() * Foundation.cos(2 * .pi * one()) }
}
