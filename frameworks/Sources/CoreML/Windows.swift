import Foundation

// What the layers of older networks and the operations of ML Programs have in common: windows that slide over pictures, pictures in other sizes, memory cells.

typealias Function = @Sendable (Tensor) throws -> Tensor

extension Tensor {
    private static func three(_ v: [Int], _ one: Int) -> [Int] { [Int](repeating: one, count: 3 - v.count) + v }
    private static func windows(_ x: [Int], _ k: [Int], _ stride: [Int], _ dilation: [Int], _ before: [Int], _ out: [Int]) -> [Int] { three(x, 1) + three(k, 1) + three(stride, 1) + three(dilation, 1) + three(before, 0) + three(out, 1) }
    /// The room that makes the result as large as the picture divided by the stride. The odd one goes to the end, or to the start.
    static func same(_ x: [Int], _ k: [Int], _ stride: [Int], _ dilation: [Int], startHeavy: Bool = false) -> [(Int, Int)] {
        x.indices.map { let out = (x[$0] + stride[$0] - 1) / stride[$0], all = Swift.max((out - 1) * stride[$0] + (k[$0] - 1) * dilation[$0] + 1 - x[$0], 0), half = all / 2; return startHeavy ? (all - half, half) : (half, all - half) }
    }
    /// This is a batch of pictures with channels before the one to three dimensions that the kernel slides over. The kernels are in `w`, for each result one.
    func convolved(_ w: Tensor, bias: Tensor?, stride: [Int], dilation: [Int], groups: Int, room: [(Int, Int)]) throws -> Tensor {
        let n = w.rank - 2, sizes = Array(shape.suffix(n)), c = shape[rank - n - 1], k = Array(w.shape.suffix(n)), lead = Array(shape.dropLast(n + 1))
        guard c == w.shape[1] * groups, n >= 1, n <= 3, w.shape[0] % groups == 0 else { throw broken("The network slides \(w.shape) over \(shape)") }
        let out = (0..<n).map { d -> Int in let reach = (k[d] - 1) * dilation[d] + 1, all = sizes[d] + room[d].0 + room[d].1; return all < reach ? 0 : (all - reach) / stride[d] + 1 }
        guard out.allSatisfy({ $0 > 0 }) else { throw broken("\(shape) is too small for the network") }
        let y = Tensor(lead + [w.shape[0]] + out)
        Kernels.use.conv(p, lead.reduce(1, *), c, w.p, w.shape[0], groups, Self.windows(sizes, k, stride, dilation, room.map(\.0), out), bias.map { UnsafePointer($0.p) }, y.p)
        return y
    }
    /// The way back from a smaller picture. The kernels in `w` are in the order channels in, channels out.
    func deconvolved(_ w: Tensor, bias: Tensor?, stride: [Int], dilation: [Int], groups: Int, room: [(Int, Int)], out size: [Int]? = nil) throws -> Tensor {
        let n = w.rank - 2, sizes = Array(shape.suffix(n)), c = shape[rank - n - 1], k = Array(w.shape.suffix(n)), lead = Array(shape.dropLast(n + 1)), channels = w.shape[1] * groups
        guard c == w.shape[0], n >= 1, n <= 3 else { throw broken("The network slides \(w.shape) over \(shape)") }
        let out = size ?? (0..<n).map { d -> Int in let reach = (k[d] - 1) * dilation[d] + 1; return (sizes[d] - 1) * stride[d] + reach - room[d].0 - room[d].1 }, y = Tensor(lead + [channels] + out)
        Kernels.use.deconv(p, lead.reduce(1, *), c, w.p, channels, groups, Self.windows(sizes, k, stride, dilation, room.map(\.0), out), bias.map { UnsafePointer($0.p) }, y.p)
        return y
    }
    /// kind: 0 the largest, 1 the average, 2 the length. `limits` is how much of the room counts for averages, if not all of it.
    func pooled(_ kind: Int32, _ k: [Int], stride: [Int], room: [(Int, Int)], out size: [Int]? = nil, limits: [Int]? = nil, onlyInside: Bool) throws -> Tensor {
        let n = k.count, sizes = Array(shape.suffix(n)), lead = Array(shape.dropLast(n)), out = size ?? (0..<n).map { d -> Int in let all = sizes[d] + room[d].0 + room[d].1; return all < k[d] ? 0 : (all - k[d]) / stride[d] + 1 }
        guard out.allSatisfy({ $0 > 0 }) else { throw broken("\(shape) is too small for the network") }
        let y = Tensor(lead + out)
        Kernels.use.pool(kind, p, lead.reduce(1, *), Self.windows(sizes, k, stride, [Int](repeating: 1, count: n), room.map(\.0), out), Self.three(limits ?? room.map(\.1), 0), onlyInside ? 1 : 0, y.p)
        return y
    }

    // MARK: Pictures in other sizes
    enum Sampling { case strict, ends, upsample, unaligned, offset, corners
        /// Where each of the new pixels is taken from
        func places(_ n: Int, _ out: Int) -> [Float] {
            let a = Float(n), b = Float(out)
            return (0..<out).map { i in
                let i = Float(i), v: Float
                switch self {
                case .strict, .corners: v = out == 1 ? 0 : i * (a - 1) / (b - 1)
                case .ends: v = out == 1 ? (a - 1) / 2 : i * (a - 1) / (b - 1)
                case .upsample: v = out == 1 ? 0 : i * (a - a / b) / (b - 1)
                case .unaligned: v = (i + 0.5) * a / b - 0.5
                case .offset: let delta = Swift.max(1, a - 1) / b; v = 0.5 * delta + i * delta
                }
                return Swift.min(a - 1, Swift.max(0, v))
            }
        }
    }
    func resized(_ ys: [Float], _ xs: [Float], nearest: Bool = false) -> Tensor {
        let h = shape[rank - 2], w = shape[rank - 1], y = Tensor(shape.dropLast(2) + [ys.count, xs.count])
        Kernels.use.resize(p, count / Swift.max(h * w, 1), h, w, ys, ys.count, xs, xs.count, nearest ? 1 : 0, y.p); return y
    }
    func resized(_ h: Int, _ w: Int, _ how: Sampling) -> Tensor { resized(how.places(shape[rank - 2], h), how.places(shape[rank - 1], w)) }
    /// Each new pixel is the one that its place falls on.
    func repeated(_ h: Int, _ w: Int) -> Tensor {
        func places(_ n: Int, _ out: Int) -> [Float] { (0..<out).map { Float(Swift.min(n - 1, $0 * n / out)) } }
        return resized(places(shape[rank - 2], h), places(shape[rank - 1], w), nearest: true)
    }
    /// Cuts boxes out of pictures and brings them to one size. `boxes` are rows of four numbers, with the picture's place first if there are five.
    func cropped(_ boxes: Tensor, _ h: Int, _ w: Int, normalized: Bool, scale: Float, order: String, _ how: Sampling, other: Float = 0) throws -> Tensor {
        let n = boxes.shape.last ?? 4, rows = boxes.count / n, H = Float(shape[2]), W = Float(shape[3]), size = shape[1] * shape[2] * shape[3]
        return try Self.concat((0..<Swift.max(rows, 1)).map { r in
            let b = (0..<n).map { boxes.p[r * n + $0] }, picture = n == 5 ? Self.whole(b[0]) : 0, v = Array(b.suffix(4)).map { $0 * scale }
            guard picture >= 0, picture < shape[0] else { throw broken("The network asks for picture \(picture) of \(shape[0])") }
            var (y1, x1, y2, x2): (Float, Float, Float, Float)
            switch order {
            case "CORNERS_HEIGHT_FIRST": (y1, x1, y2, x2) = (v[0], v[1], v[2], v[3])
            case "CORNERS_WIDTH_FIRST": (y1, x1, y2, x2) = (v[1], v[0], v[3], v[2])
            case "CENTER_SIZE_HEIGHT_FIRST": (y1, x1, y2, x2) = (v[0] - v[2] / 2, v[1] - v[3] / 2, v[0] + v[2] / 2, v[1] + v[3] / 2)
            default: (y1, x1, y2, x2) = (v[1] - v[3] / 2, v[0] - v[2] / 2, v[1] + v[3] / 2, v[0] + v[2] / 2)
            }
            if normalized { y1 *= H - 1; y2 *= H - 1; x1 *= W - 1; x2 *= W - 1 }
            func grid(_ a: Float, _ b: Float, _ n: Int) -> [Float] {
                let k = Float(n), i = (0..<n).map { Float($0) }
                switch how {
                case .strict, .corners: return i.map { n == 1 ? a : a + $0 * (b - a) / (k - 1) }
                case .ends: return i.map { n == 1 ? (a + b) / 2 : a + $0 * (b - a) / (k - 1) }
                case .upsample: return i.map { n == 1 ? a : a + $0 * (b - a) / k }
                case .unaligned: return i.map { a + ($0 + 0.5) * (b - a) / k - 0.5 }
                case .offset: let delta = Swift.max(1, b - a) / k; return i.map { a + 0.5 * delta + $0 * delta }
                }
            }
            let one = Tensor([1, shape[1], shape[2], shape[3]]); one.p.update(from: p + picture * size, count: size)
            return one.resized(grid(y1, y2, h), grid(x1, x2, w))
        }, 0)
    }
    /// The best boxes that don't cover each other. `boxes` are centers and sizes, [pictures, boxes, 4]; the scores have a column for each class.
    static func best(_ boxes: Tensor, _ scores: Tensor, overlap: Float, score least: Float, most: Int, perClass: Bool, corners: Bool = false) -> (boxes: Tensor, scores: Tensor, places: Tensor, counts: Tensor) {
        let b = boxes.shape[0], n = boxes.shape[1], c = scores.shape[2]
        let out = Tensor([b, most, 4], filled: 0), marks = Tensor([b, most, c], filled: 0), places = Tensor([b, most], .int, filled: -1), counts = Tensor([b], .int, filled: 0)
        for picture in 0..<b {
            let box = boxes.p + picture * n * 4, score = scores.p + picture * n * c
            func edges(_ i: Int) -> (Float, Float, Float, Float) {
                let v = box + i * 4; if corners { return (v[0], v[1], v[2], v[3]) }
                return (v[0] - v[2] / 2, v[1] - v[3] / 2, v[0] + v[2] / 2, v[1] + v[3] / 2)
            }
            func cover(_ i: Int, _ j: Int) -> Float {
                let a = edges(i), b = edges(j), w = Swift.max(0, Swift.min(a.2, b.2) - Swift.max(a.0, b.0)), h = Swift.max(0, Swift.min(a.3, b.3) - Swift.max(a.1, b.1)), both = w * h
                let all = (a.2 - a.0) * (a.3 - a.1) + (b.2 - b.0) * (b.3 - b.1) - both; return all > 0 ? both / all : 0
            }
            var all: [(i: Int, kind: Int, score: Float)] = []
            for i in 0..<n { var k = 0; for j in 1..<Swift.max(c, 1) where j < c && score[i * c + j] > score[i * c + k] { k = j }; if score[i * c + k] > least { all.append((i, k, score[i * c + k])) } }
            all.sort { $0.score == $1.score ? $0.i < $1.i : $0.score > $1.score }
            var kept: [(i: Int, kind: Int, score: Float)] = []
            for one in all where kept.count < most { if !kept.contains(where: { (!perClass || $0.kind == one.kind) && cover($0.i, one.i) > overlap }) { kept.append(one) } }
            for (k, one) in kept.enumerated() {
                let at = picture * most + k; places.p[at] = Float(one.i); (out.p + at * 4).update(from: box + one.i * 4, count: 4); (marks.p + at * c).update(from: score + one.i * c, count: c)
            }
            counts.p[picture] = Float(kept.count)
        }
        return (out, marks, places, counts)
    }

    // MARK: Turning and regrouping
    /// Squares of pixels become channels, and back. `order` says how the new dimensions [pictures, channels, ...] are put together.
    func spaceToDepth(_ n: Int, pixels: Bool = false) throws -> Tensor {
        let (b, c, h, w) = (shape[rank - 4], shape[rank - 3], shape[rank - 2], shape[rank - 1]); guard h % n == 0, w % n == 0 else { throw broken("The network can't cut \(shape) into squares of \(n)") }
        return try reshaped([b, c, h / n, n, w / n, n]).transposed(pixels ? [0, 1, 3, 5, 2, 4] : [0, 3, 5, 1, 2, 4]).reshaped(shape.dropLast(4) + [b, c * n * n, h / n, w / n])
    }
    func depthToSpace(_ n: Int, pixels: Bool = false) throws -> Tensor {
        let (b, c, h, w) = (shape[rank - 4], shape[rank - 3], shape[rank - 2], shape[rank - 1]), k = c / (n * n); guard c == k * n * n else { throw broken("The network can't make squares of \(n) from \(shape)") }
        return try (pixels ? reshaped([b, k, n, n, h, w]).transposed([0, 1, 4, 2, 5, 3]) : reshaped([b, n, n, k, h, w]).transposed([0, 3, 4, 1, 5, 2])).reshaped(shape.dropLast(4) + [b, k, h * n, w * n])
    }

    // MARK: Normalizing
    /// x less the average, over the spread, times gamma and plus beta, which are one number for each channel
    func normalized(mean: Tensor, variance: Tensor, gamma: Tensor?, beta: Tensor?, epsilon: Float, channels a: Int) throws -> Tensor {
        var to = [Int](repeating: 1, count: rank); to[a] = shape[a]
        let n = shape[a], scale = Tensor(to), shift = Tensor(to)
        guard mean.count == n, variance.count == n else { throw broken("The network normalizes \(n) channels with \(mean.count) numbers") }
        for i in 0..<n { let s = (gamma?.p[i] ?? 1) / (variance.p[i] + epsilon).squareRoot(); scale.p[i] = s; shift.p[i] = (beta?.p[i] ?? 0) - mean.p[i] * s }
        return try binary(.mul, scale).binary(.add, shift)
    }
    /// Over the dimensions from `a` on, which all lie side by side
    func normalizedRows(from a: Int, epsilon: Float, spread: Bool = true) -> Tensor {
        let n = shape[a...].reduce(1, *), y = Tensor(shape); if count > 0 { Kernels.use.normalize(p, count / n, n, epsilon, spread ? 1 : 0, y.p) }; return y
    }
    /// Divided by what the channels beside have
    func responses(size: Int, alpha: Float, beta: Float, k: Float, _ a: Int) throws -> Tensor {
        let squares = unary(.square), n = shape[a], half = size / 2
        let sums = try Self.concat((0..<n).map { try squares.sliced(a, Swift.max(0, $0 - half), Swift.min(n, $0 - half + size)).reduced(.sum, [a], keep: true) }, a)
        return try binary(.div, sums.unary(.linear, alpha / Float(size), k).binary(.pow, beta))
    }
}

/// Cells that remember: x is [steps, batch, numbers], and the state [batch, size].
enum Recurrent {
    private static func inputs(_ x: Tensor, _ w: Tensor, _ b: Tensor?) throws -> [Tensor] {
        var all = try x.reshaped([x.shape[0] * x.shape[1], x.shape[2]]).matmul(w, turnOther: true); if let b { all = try all.binary(.add, b) }
        return try (0..<x.shape[0]).map { try all.sliced(0, $0 * x.shape[1], ($0 + 1) * x.shape[1]).reshaped([x.shape[1], w.shape[0]]) }
    }
    private static func together(_ ys: [Tensor], _ reverse: Bool) throws -> Tensor {
        try Tensor.concat((reverse ? ys.reversed() : ys).map { try $0.reshaped([1] + $0.shape) }, 0)
    }
    static func plain(_ x: Tensor, w: Tensor, r: Tensor, b: Tensor?, h: Tensor, _ f: Function, reverse: Bool) throws -> (Tensor, Tensor) {
        var h = h, ys: [Tensor] = []; let all = try inputs(x, w, b)
        for a in reverse ? all.reversed() : all { h = try f(a.binary(.add, h.matmul(r, turnOther: true))); ys.append(h) }
        return (try together(ys, reverse), h)
    }
    /// The matrices have rows for the update gate, the reset gate and the new value.
    static func gru(_ x: Tensor, w: Tensor, r: Tensor, b: Tensor?, h: Tensor, gate: Function, new: Function, reverse: Bool, resetAfter: Bool = false, more: Tensor? = nil) throws -> (Tensor, Tensor) {
        var h = h, ys: [Tensor] = []; let n = h.shape[1], all = try inputs(x, w, b), rg = r.sliced(0, 0, 2 * n), ro = r.sliced(0, 2 * n, 3 * n)
        for a in reverse ? all.reversed() : all {
            var sum = try a.sliced(1, 0, 2 * n).binary(.add, h.matmul(rg, turnOther: true)); if let more { sum = try sum.binary(.add, more.sliced(0, 0, 2 * n)) }
            let gates = try gate(sum), z = gates.sliced(1, 0, n), reset = gates.sliced(1, n, 2 * n)
            var back = try (resetAfter ? h : h.binary(.mul, reset)).matmul(ro, turnOther: true)
            if let more { back = try back.binary(.add, more.sliced(0, 2 * n, 3 * n)) }; if resetAfter { back = try back.binary(.mul, reset) }
            let o = try new(a.sliced(1, 2 * n, 3 * n).binary(.add, back)); h = try o.binary(.add, h.binary(.sub, o).binary(.mul, z)); ys.append(h)
        }
        return (try together(ys, reverse), h)
    }
    /// The matrices have rows for the input gate, the forget gate, the output gate and the new value. `peep` has three rows that look at the memory.
    static func lstm(_ x: Tensor, w: Tensor, r: Tensor, b: Tensor?, peep: [Tensor]?, h: Tensor, c: Tensor, gate: Function, new: Function, out: Function, clip: Float, coupled: Bool, reverse: Bool) throws -> (all: Tensor, h: Tensor, c: Tensor, memory: Tensor) {
        var h = h, c = c, ys: [Tensor] = [], cs: [Tensor] = []; let n = h.shape[1], all = try inputs(x, w, b)
        for a in reverse ? all.reversed() : all {
            let sum = try a.binary(.add, h.matmul(r, turnOther: true)); func part(_ i: Int) -> Tensor { sum.sliced(1, i * n, (i + 1) * n) }
            func look(_ i: Int, _ at: Int, _ c: Tensor) throws -> Tensor { try peep.map { try part(i).binary(.add, c.binary(.mul, $0[at])) } ?? part(i) }
            let i = try gate(look(0, 0, c)), f = try coupled ? i.unary(.linear, -1, 1) : gate(look(1, 1, c)), z = try new(part(3))
            c = try c.binary(.mul, f).binary(.add, z.binary(.mul, i)); if clip > 0, clip < 1e30 { c = c.unary(.clip, -clip, clip) }
            h = try gate(look(2, 2, c)).binary(.mul, out(c)); ys.append(h); cs.append(c)
        }
        return (try together(ys, reverse), h, c, try together(cs, reverse))
    }
}
