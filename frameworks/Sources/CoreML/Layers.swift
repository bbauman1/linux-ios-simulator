import Foundation

/// Reads the layers of older networks (the NeuralNetwork part of a model file) into steps. A network of older files has five dimensions
/// everywhere: steps in time, batch, channels, height and width. Newer ones have any shape.
final class Network: @unchecked Sendable {
    typealias Blobs = [String: Tensor]
    enum Jump: Error { case leave, next }
    private struct Step { let inputs: [String], run: (inout Blobs) throws -> Void; var done: [String] = [] }
    private var steps: [Step] = []
    private(set) var lastOutputs: [String] = []
    let isLegacy: Bool, picturesAreFlat: Bool
    private let scalers: [(name: String, Message)]

    init(_ m: Message, keeping kept: Set<String>) throws {
        try Kernels.open()
        isLegacy = m.int(5) == 0; picturesAreFlat = m.int(6) == 1
        scalers = try m.messages(2).map { ($0.text(1), $0) }
        try read(m)
        // What no later step asks for is let go.
        var seen = kept
        for i in steps.indices.reversed() { let new = Set(steps[i].inputs).subtracting(seen); steps[i].done = Array(new); seen.formUnion(new) }
    }
    /// A network inside of a layer, which shares everything with the one around it
    private init(inside m: Message, of parent: Network) throws { isLegacy = parent.isLegacy; picturesAreFlat = parent.picturesAreFlat; scalers = []; try read(m) }

    func run(_ blobs: inout Blobs) throws { for step in steps { try step.run(&blobs); for name in step.done { blobs[name] = nil } } }

    /// What the file wants done with a picture before the first layer
    func prepare(_ x: Tensor, name: String, isBGR: Bool) throws -> Tensor {
        // Without a name, it is for the only input.
        guard let m = scalers.first(where: { $0.name == name || $0.name.isEmpty })?.1 else { return x }
        let c = x.shape[x.rank - 3], scale: Float, bias: [Float]
        if m.has(11) {
            let mean = try m.message(11).floats(1), around = Array(x.shape.suffix(3)); return try x.binary(.sub, Tensor(around, mean))
        }
        let s = try m.message(10); scale = s.has(10) ? s.float(10) : 1
        bias = c == 1 ? [s.float(30)] : isBGR ? [s.float(20), s.float(21), s.float(22)] : [s.float(22), s.float(21), s.float(20)]
        return try x.unary(.linear, scale, 0).binary(.add, Tensor([c, 1, 1], bias))
    }

    private func read(_ m: Message) throws {
        for layer in try m.messages(1) {
            let inputs = layer.texts(2), outputs = layer.texts(3); lastOutputs = outputs
            guard let kind = layer.bytes.keys.first(where: { $0 >= 100 }) else { throw broken("The layer \(layer.text(1)) is of no kind") }
            let p = try layer.message(kind), name = layer.text(1)
            if kind == 605 {
                let yes = try Network(inside: p.message(1), of: self), no = try Network(inside: p.message(2), of: self)
                steps.append(Step(inputs: inputs + yes.reads + no.reads) { blobs in try (blobs[inputs[0]]?.p[0] ?? 0) != 0 ? yes.run(&blobs) : no.run(&blobs) }); continue
            }
            if kind == 615 {
                let most = p.int(1), flag = p.text(2), check = try Network(inside: p.message(3), of: self), body = try Network(inside: p.message(4), of: self)
                steps.append(Step(inputs: inputs + check.reads + body.reads + (flag.isEmpty ? [] : [flag])) { blobs in
                    let times = inputs.first.flatMap { blobs[$0].map { Tensor.whole($0.p[0]) } } ?? (most > 0 ? most : .max); var i = 0
                    while i < times {
                        do {
                            if !flag.isEmpty { try check.run(&blobs); if (blobs[flag]?.p[0] ?? 0) == 0 { break } }
                            try body.run(&blobs)
                        } catch Jump.leave { break } catch Jump.next {}
                        i += 1
                    }
                }); continue
            }
            if kind == 620 || kind == 625 { steps.append(Step(inputs: []) { _ in throw kind == 620 ? Jump.leave : Jump.next }); continue }
            guard let run = try Self.layer(kind, p, outputs.count, isLegacy) else { throw MLModelError(kind == 500 ? .customLayer : .generic, kind == 500 ? "The layer \(p.text(10)) is the app's own, which Core ML on Linux can't run" : "Core ML on Linux doesn't know layers of the kind \(kind)") }
            steps.append(Step(inputs: inputs) { blobs in
                let given = try inputs.map { one in guard let x = blobs[one] else { throw broken("Nothing makes \(one), which the layer \(name) needs") }; return x }
                do {
                    let made = try run(given); for (one, y) in zip(outputs, made) { blobs[one] = y }
                } catch let error as MLModelError { throw MLModelError(error.code, "\(error.text), in the layer \(name)") }
            })
        }
    }
    private var reads: [String] { steps.flatMap(\.inputs) }

    // MARK: Numbers in the file

    /// Weights are floats, half floats, or whole numbers of a few bits with a scale or a table. `groups` is how many scales there can be.
    static func weights(_ m: Message?, _ shape: [Int]) throws -> Tensor {
        let out = Tensor(shape), n = out.count; guard let m else { throw broken("The network has no numbers for \(shape)") }
        if let run = m.bytes[1]?.last, run.count == n * 4 { run.withUnsafeBytes { UnsafeMutableRawPointer(out.p).copyMemory(from: $0.baseAddress!, byteCount: n * 4) }; return out }
        if let all = try? m.floats(1), all.count == n, n > 0 { for i in 0..<n { out.p[i] = all[i] }; return out }
        if let half = m.bytes[2]?.last, half.count == n * 2 { half.withUnsafeBytes { raw in for i in 0..<n { out.p[i] = Float(Float16(bitPattern: raw.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self))) } }; return out }
        let rule = try m.message(40), bits = max(rule.int(1), 1), isSigned = m.bytes[31]?.last?.isEmpty == false
        guard let run = m.bytes[isSigned ? 31 : 30]?.last, run.count * 8 >= n * bits else { throw broken("The network has other numbers than \(shape)") }
        let table = try rule.message(102).floats(1), scale = try rule.message(101).floats(1), offset = try rule.message(101).floats(2), groups = max(scale.count, 1), each = max(n / groups, 1)
        run.withUnsafeBufferPointer { raw in
            for i in 0..<n {
                var q = 0
                if bits == 8 { q = isSigned ? Int(Int8(bitPattern: raw[i])) : Int(raw[i]) } else { for b in i * bits..<(i + 1) * bits { q = q << 1 | Int(raw[b >> 3] >> (7 - UInt8(b & 7)) & 1) } }
                if !table.isEmpty { out.p[i] = q < table.count ? table[q] : 0 } else { let g = min(i / each, groups - 1); out.p[i] = Float(q) * (g < scale.count ? scale[g] : 1) + (g < offset.count ? offset[g] : 0) }
            }
        }
        return out
    }
    private static func weights(_ p: Message, _ field: Int, _ shape: [Int]) throws -> Tensor { try weights(p.has(field) ? p.message(field) : nil, shape) }
    private static func bias(_ p: Message, _ has: Int, _ field: Int, _ n: Int) throws -> Tensor? { p.int(has) != 0 ? try weights(p, field, [n]) : nil }
    private static func pairs(_ m: Message) throws -> [(Int, Int)] { try m.messages(10).map { ($0.int(1), $0.int(2)) } }

    static func activation(_ p: Message) throws -> Function {
        guard let kind = p.bytes.keys.first else { return { $0 } }
        let m = try p.message(kind), a = m.float(1), b = m.float(2)
        func each(_ m: Message) throws -> Tensor { let v = try m.floats(1); let n = v.isEmpty ? (m.bytes[2]?.last?.count ?? 0) / 2 : v.count; return try weights(m, [n, 1, 1]) }
        func simple(_ f: Unary, _ a: Float = 0, _ b: Float = 0) -> Function { { $0.unary(f, a, b) } }
        switch kind {
        case 5: return simple(.linear, a, b)
        case 10: return simple(.relu)
        case 15: return simple(.leaky, a)
        case 20: return simple(.thresholdedRelu, a)
        case 25: let slope = try each(m.message(1)); return { try $0.unary(.relu).binary(.add, $0.binary(.min, 0).binary(.mul, slope.count == 1 ? slope.reshaped([]) : slope)) }
        case 30: return simple(.tanh)
        case 31: return simple(.scaledTanh, a, b)
        case 40: return simple(.sigmoid)
        case 41: return simple(.hardSigmoid, a, b)
        case 50: return simple(.elu, a)
        case 60: return simple(.softsign)
        case 70: return simple(.softplus)
        case 71: let a = try each(m.message(1)), b = try each(m.message(2)); return { try $0.binary(.mul, b).unary(.softplus).binary(.mul, a) }
        default: throw broken("Core ML on Linux doesn't know this activation")
        }
    }

    // MARK: Layers
    private typealias Run = @Sendable ([Tensor]) throws -> [Tensor]

    private static func layer(_ kind: Int, _ p: Message, _ outputs: Int, _ isLegacy: Bool) throws -> Run? {
        func one(_ f: @escaping Function) -> Run { { [try f($0[0])] } }
        func simple(_ f: Unary, _ a: Float = 0, _ b: Float = 0) -> Run { { [$0[0].unary(f, a, b)] } }
        func all(_ f: Binary) -> Run { { x in [try x.dropFirst().reduce(x[0]) { try $0.binary(f, $1) }] } }
        /// A comparison with another input, or with a number in the file
        func compare(_ f: Binary, _ alpha: Float) -> Run { { x in [try x.count > 1 ? x[0].binary(f, x[1]) : x[0].binary(f, alpha)] } }
        func reduce(_ f: Reduction) throws -> Run { let axes = try p.int(3) != 0 ? [] : p.ints(1), keep = p.int(2) != 0; return one { try $0.reduced(f, axes, keep: keep) } }
        func flags(_ field: Int) throws -> [Bool] { try p.ints(field).map { $0 != 0 } }
        let modes = ["update", "add", "sub", "mul", "div", "max", "min"], alpha = p.float(1)
        switch kind {
        case 100: return try convolution(p)
        case 1471: return try convolution3D(p)
        case 120: return try pooling(p)
        case 1465:
            let isMean = p.int(1) == 1, k = [p.int(2), p.int(3), p.int(4)], stride = [p.int(5), p.int(6), p.int(7)].map { max($0, 1) }, way = p.int(15), inside = p.int(14) != 0
            let room = [(p.int(8), p.int(9)), (p.int(10), p.int(11)), (p.int(12), p.int(13))]
            return one { x in try x.pooled(isMean ? 1 : 0, k, stride: stride, room: way == 0 ? room : way == 1 ? [(0, 0), (0, 0), (0, 0)] : Tensor.same(Array(x.shape.suffix(3)), k, stride, [1, 1, 1]), onlyInside: inside) }
        case 1466: let isMean = p.int(1) == 1; return one { try $0.reduced(isMean ? .mean : .max, [-3, -2, -1], keep: true) }
        case 130: return one(try activation(p))
        case 140:
            let n = p.int(1), out = p.int(2), w = try weights(p, 20, [out, n]), b = try bias(p, 10, 21, out)
            return one { x in
                // Channels are the third dimension from the end in older files.
                let isPicture = x.rank >= 3 && x.shape[x.rank - 1] == 1 && x.shape[x.rank - 2] == 1 && x.shape[x.rank - 3] == n
                let flat = isPicture ? try x.reshaped(Array(x.shape.dropLast(2))) : x; var y = try flat.matmul(w, turnOther: true); if let b { y = try y.binary(.add, b) }
                return isPicture ? try y.reshaped(y.shape + [1, 1]) : y
            }
        case 150, 1040:
            let words = p.int(1), n = p.int(2), w = try weights(p, 20, [n, words]).transposed([1, 0]), b = try bias(p, kind == 150 ? 10 : 3, 21, n)
            return one { x in
                let old = kind == 150 && x.rank >= 3, lead = old ? Array(x.shape.dropLast(3)) : Array(x.shape.dropLast()); var y = try w.gathered(x.reshaped([x.count]), 0); if let b { y = try y.binary(.add, b) }
                return try y.reshaped(lead + [n] + (old ? [1, 1] : []))
            }
        case 160:
            let n = p.int(1), e = p.has(10) ? p.float(10) : 1e-5, own = p.int(5) != 0 && p.int(6) != 0, gamma = try weights(p, 15, [n]), beta = try weights(p, 16, [n])
            if own { return one { x in try x.normalizedRows(from: x.rank - 2, epsilon: e).normalized(mean: Tensor([n], filled: 0), variance: Tensor([n], filled: 1), gamma: gamma, beta: beta, epsilon: 0, channels: x.rank - 3) } }
            let mean = try weights(p, 17, [n]), variance = try weights(p, 18, [n])
            return one { x in try x.normalized(mean: mean, variance: variance, gamma: gamma, beta: beta, epsilon: e, channels: x.rank >= 3 ? x.rank - 3 : x.rank - 1) }
        case 165: let across = p.int(1) != 0, spread = p.int(2) != 0, e = p.has(3) ? p.float(3) : 1e-5; return one { $0.normalizedRows(from: $0.rank - (across ? 3 : 2), epsilon: e, spread: spread) }
        case 170: let e = p.has(1) ? p.float(1) : 1e-5; return one { x in try x.binary(.div, x.reduced(.sumSquare, Array(max(0, x.rank - 3)..<x.rank), keep: true).unary(.linear, 1, e).unary(.sqrt)) }
        case 175: return one { try $0.softmax($0.rank >= 3 ? -3 : -1) }
        case 180: let size = p.int(3), a = alpha, b = p.float(2), k = p.has(4) ? p.float(4) : 1; return one { try $0.responses(size: size, alpha: a, beta: b, k: k, $0.rank - 3) }
        case 190:
            let cut = try pairs(p.message(1)), from = try p.ints(5)
            return { x in
                let a = x[0], r = a.rank
                if x.count > 1 { let y = from.first ?? 0, w = from.last ?? 0, h = x[1].shape[x[1].rank - 2], wide = x[1].shape[x[1].rank - 1]; return [a.sliced(r - 2, y, y + h).sliced(r - 1, w, w + wide)] }
                guard cut.count == 2 else { return [a] }; return [a.sliced(r - 2, cut[0].0, a.shape[r - 2] - cut[0].1).sliced(r - 1, cut[1].0, a.shape[r - 1] - cut[1].1)]
            }
        case 200: let room = try pairs(p.message(10)), with: Tensor.Filling = try p.has(2) ? .reflect : p.has(3) ? .replicate : .constant(p.message(1).float(1)); return one { try $0.padded(room, with) }
        case 210:
            let whole = try p.ints(1), parts = try p.floats(7), isSmooth = p.int(5) == 1, how: Tensor.Sampling = [.upsample, .corners, .unaligned][min(p.int(6), 2)]
            return one { x in
                let h = x.shape[x.rank - 2], w = x.shape[x.rank - 1], k = parts.isEmpty ? (whole.isEmpty ? [1, 1] : whole).map { Float($0) } : parts, H = Int(Float(h) * k[0]), W = Int(Float(w) * k[k.count - 1])
                return isSmooth ? x.resized(H, W, how) : x.repeated(H, W)
            }
        case 211: let size = try p.ints(1), how = try sampling(p.message(2)); return one { $0.resized(size.first ?? 1, size.last ?? 1, how) }
        case 212:
            let size = try p.ints(1), isPart = p.int(2) != 0, how = try sampling(p.message(3)), order = ["CORNERS_HEIGHT_FIRST", "CORNERS_WIDTH_FIRST", "CENTER_SIZE_HEIGHT_FIRST", "CENTER_SIZE_WIDTH_FIRST"][min(try p.message(4).int(1), 3)], scale = p.has(5) ? p.float(5) : 1
            return { x in
                let a = x[0], isOld = a.rank == 5, picture = try a.reshaped(Array(a.shape.suffix(4)))
                // Older boxes are [boxes, 1, 4, 1, 1].
                let boxes = isOld ? try x[1].reshaped([x[1].shape[0] * x[1].shape[1], x[1].count / max(1, x[1].shape[0] * x[1].shape[1])]) : x[1]
                let y = try picture.cropped(boxes, size.first ?? 1, size.last ?? 1, normalized: isPart, scale: scale, order: order, how); return [isOld ? try y.reshaped([y.shape[0], 1] + y.shape.dropFirst()) : y]
            }
        case 220:
            let a = p.float(2), e = p.has(3) ? p.float(3) : 1e-6, shift = p.float(4), scale = p.has(5) ? p.float(5) : 1
            let f: Function = switch p.int(1) { case 0: { $0.unary(.sqrt) }; case 1: { $0.unary(.rsqrt, e) }; case 2: { $0.unary(.inverse, e) }; case 3: { try $0.binary(.pow, a) }; case 4: { $0.unary(.exp) }; case 5: { $0.unary(.log, e) }; case 6: { $0.unary(.abs) }; default: { $0.unary(.threshold, a) } }
            return one { try f(scale == 1 && shift == 0 ? $0 : $0.unary(.linear, scale, shift)) }
        case 230: return { x in [try x.count == 1 ? x[0].binary(.add, alpha) : x.dropFirst().reduce(x[0]) { try $0.binary(.add, $1) }] }
        case 231: return { x in [try x.count == 1 ? x[0].binary(.mul, alpha) : x.dropFirst().reduce(x[0]) { try $0.binary(.mul, $1) }] }
        case 240: return { x in [try x.dropFirst().reduce(x[0]) { try $0.binary(.add, $1) }.unary(.linear, 1 / Float(x.count), 0)] }
        case 245:
            let shape = try p.ints(1), s = try weights(p, 2, shape.isEmpty ? [1] : shape), o = try p.ints(4), b = p.int(3) != 0 ? try weights(p, 5, o.isEmpty ? [1] : o) : nil
            return one { var y = try $0.binary(.mul, channels(s)); if let b { y = try y.binary(.add, channels(b)) }; return y }
        case 250: let shape = try p.ints(1), b = try weights(p, 2, shape.isEmpty ? [1] : shape); return one { try $0.binary(.add, channels(b)) }
        case 260: return all(.max)
        case 261: return all(.min)
        case 270:
            let isCosine = p.int(1) != 0
            return { x in
                let a = x[0].rank >= 3 ? -3 : -1; var y = try x[0].binary(.mul, x[1]).reduced(.sum, [a], keep: true)
                if isCosine { y = try y.binary(.div, x[0].reduced(.l2, [a], keep: true).binary(.mul, x[1].reduced(.l2, [a], keep: true)).binary(.max, 1e-8)) }; return [y]
            }
        case 280:
            let f = [Reduction.sum, .mean, .prod, .logSum, .sumSquare, .l1, .l2, .max, .min, .argmax][min(p.int(1), 9)], axes = [[-3, -2, -1], [-2, -1], [-3], [-2], [-1]][min(p.int(3), 4)], e = p.has(2) ? p.float(2) : 1e-6
            return one { try (f == .logSum ? $0.unary(.linear, 1, e) : $0).reduced(f, axes, keep: true) }
        case 290: let shape = try p.ints(1), t = try weights(p, 2, isLegacy ? [1, 1] + shape : shape); return { _ in [t] }
        case 1070: let t = try weights(p, 2, try p.ints(1)); return { _ in [t] }
        case 300:
            let to = try p.ints(1), last = p.int(2) == 1
            return one { x in
                let b = x.rank >= 4 ? x.shape[x.rank - 4] : 1, size = Array(to.suffix(3)), steps = to.count == 4 ? [to[0]] : [], rest = isLegacy || x.rank == 5 ? (to.count == 4 ? [to[0], b] : [x.shape[0], x.shape[1]]) : to.count == 4 ? [to[0]] : Array(x.shape.dropLast(3))
                _ = steps; if !last { return try x.reshaped(rest + size) }
                let n = x.rank, back = Array(0..<rest.count)
                return try x.transposed(Array(0..<n - 3) + [n - 2, n - 1, n - 3]).reshaped(rest + [size[1], size[2], size[0]]).transposed(back + [back.count + 2, back.count, back.count + 1])
            }
        case 301: let last = p.int(1) == 1; return one { x in let n = x.rank; return try (last ? x.transposed(Array(0..<n - 3) + [n - 2, n - 1, n - 3]) : x).reshaped(Array(x.shape.dropLast(3)) + [x.shape.suffix(3).reduce(1, *), 1, 1]) }
        case 310: let order = try p.ints(1); return one { x in x.rank == 5 ? try x.transposed([order[0], -1, order[1], order[2], order[3]].map { $0 < 0 ? 1 : $0 == 0 ? 0 : $0 + 1 }) : try x.transposed(order) }
        case 320: let inTime = p.int(100) != 0; return { [try Tensor.concat($0, inTime ? -5 : -3)] }
        case 330: return { x in let n = outputs; return try x[0].split(-3, [Int](repeating: x[0].shape[x[0].rank - 3] / n, count: n)) }
        case 340: let n = p.int(1); return one { x in try x.tiled([n] + [Int](repeating: 1, count: x.rank - 1)) }
        case 345: let n = p.int(2), way = p.int(1); return one { try way == 0 ? $0.spaceToDepth(n) : $0.depthToSpace(n, pixels: way == 2) }
        case 350:
            let from = p.int(1), to = p.int(2), step = max(p.int(3), 1), axis = p.int(4) - 3
            return one { x in let a = x.axis(axis), n = x.shape[a]; return x.sliced(a, from < 0 ? from + n : from, min(n, to < 0 ? to + n : to == 0 && from >= 0 ? n : to), step: step) }
        case 400, 410, 420, 430: return try recurrent(kind, p)
        case 600: return one { $0 }
        case 635: let end = alpha, start = p.float(2), step = p.has(3) ? p.float(3) : 1; return { _ in [range(start, end, step)] }
        case 640: let start = p.float(2), step = p.has(3) ? p.float(3) : 1; return { x in [x.count == 1 ? range(start, x[0].p[0], step) : x.count == 2 ? range(x[1].p[0], x[0].p[0], step) : range(x[1].p[0], x[0].p[0], x[2].p[0])] }
        case 660: return simple(.clip, alpha, p.float(2))
        case 665: return simple(.ceil)
        case 670: return simple(.floor)
        case 680: return simple(.sign)
        case 685: return simple(.round)
        case 700: return simple(.exp2)
        case 710: return simple(.sin)
        case 715: return simple(.cos)
        case 720: return simple(.tan)
        case 730: return simple(.asin)
        case 735: return simple(.acos)
        case 740: return simple(.atan)
        case 750: return simple(.sinh)
        case 755: return simple(.cosh)
        case 760: return simple(.tanh)
        case 770: return simple(.asinh)
        case 775: return simple(.acosh)
        case 780: return simple(.atanh)
        case 790: return simple(.erf)
        case 795: return simple([.gelu, .geluTanh, .geluSigmoid][min(p.int(1), 2)])
        case 815: return compare(.equal, alpha)
        case 820: return compare(.notEqual, alpha)
        case 825: return compare(.less, p.float(2))
        case 827: return compare(.lessEqual, p.float(2))
        case 830: return compare(.greater, p.float(2))
        case 832: return compare(.greaterEqual, p.float(2))
        case 840: return all(.or)
        case 845: return all(.xor)
        case 850: return simple(.not)
        case 855: return all(.and)
        case 865: return all(.mod)
        case 870: return all(.min)
        case 875: return all(.max)
        case 880: return all(.add)
        case 885: return all(.pow)
        case 890: return all(.div)
        case 895: return all(.floorDiv)
        case 900: return all(.mul)
        case 905: return all(.sub)
        case 920: let times = try p.ints(1); return { x in [try x[0].tiled(x.count > 1 ? x[1].ints : times)] }
        case 925: let a = p.int(1); return { x in let at = a < 0 ? a + x[0].rank + 1 : a; return [try Tensor.concat(x.map { var s = $0.shape; s.insert(1, at: at); return try $0.reshaped(s) }, at)] }
        case 930: let a = p.int(1); return { [try $0[0].gathered($0[1], a)] }
        case 935: let a = p.int(1), mode = modes[min(p.int(2), 6)]; return { [try $0[0].scattered($0[1], $0[2], a, mode)] }
        case 940: return { [try $0[0].gatheredND($0[1])] }
        case 945: let mode = modes[min(p.int(1), 6)]; return { [try $0[0].scatteredND($0[1], $0[2], mode)] }
        case 950: let a = p.int(1); return one { try $0.softmax(a) }
        case 952: let a = p.int(1); return { [try $0[0].gatheredAlong($0[1], a)] }
        case 954: let a = p.int(1), mode = modes[min(p.int(2), 6)]; return { [try $0[0].scatteredAlong($0[1], $0[2], a, mode)] }
        case 960: let which = try flags(1); return one { x in which.enumerated().reduce(x) { $1.element ? $0.reversed($1.offset) : $0 } }
        case 965:
            let b = p.int(1), s = p.int(2)
            return { [try $0[0].reversed(each: $0[1], s, batch: b)] }
        case 975: let a = p.int(1), n = p.int(2), sizes = try p.ints(3); return { x in let size = x[0].shape[x[0].axis(a)]; return try x[0].split(a, sizes.isEmpty ? [Int](repeating: size / max(n, 1), count: n) : sizes) }
        case 980:
            let a = p.int(1), mixes = p.int(2) != 0
            return { x in
                if !mixes { return [try Tensor.concat(x, a)] }
                let a = x[0].axis(a), n = x[0].shape[a], all = try Tensor.concat(x, a); return [all.picked(a, (0..<n * x.count).map { $0 % x.count * n + $0 / x.count })]
            }
        case 985: let order = try p.ints(1); return one { try $0.transposed(order) }
        case 995, 1000:
            let isFixed = kind == 995, begin = isFixed ? try p.ints(1) : [], beginFree = try flags(2), end = try p.ints(3), endFree = try flags(4), steps = try p.ints(5), squeezed = try flags(6)
            return { x in
                func list(_ i: Int, _ other: [Int]) -> [Int] { x.count > i ? x[i].ints : other }
                func marks(_ i: Int, _ other: [Bool]) -> [Bool] { x.count > i ? x[i].values.map { $0 != 0 } : other }
                return [try x[0].cut(begin: isFixed ? begin : x[1].ints, end: isFixed ? end : list(2, end), steps: isFixed ? steps : list(3, steps), beginFree: isFixed ? beginFree : marks(4, beginFree), endFree: isFixed ? endFree : marks(5, endFree), squeezed: isFixed ? squeezed : marks(6, squeezed))]
            }
        case 1005: let a = p.int(1), size = p.int(2), step = p.int(3); return one { try $0.windows(a, size, step) }
        case 1015: let a = p.int(1), k = p.int(2), low = p.int(3) != 0; return { x in let y = try x[0].sorted(a, down: !low, first: x.count > 1 ? Tensor.whole(x[1].p[0]) : k); return [y.values, y.places] }
        case 1020, 1025: let a = p.int(1), gone = p.int(2) != 0; return one { try $0.reduced(kind == 1025 ? .argmax : .argmin, [a], keep: !gone) }
        case 1045:
            let turnA = p.int(1) != 0, turnB = p.int(2) != 0, rows = p.int(5), columns = p.int(6), w = rows > 0 ? try weights(p, 8, [columns, rows]) : nil, b = rows > 0 ? try bias(p, 7, 9, columns) : nil
            return { x in var y = try x[0].matmul(w ?? x[1], turn: turnA, turnOther: w == nil ? turnB : !turnB); if let b { y = try y.binary(.add, b) }; return [y] }
        case 1065: return one { Tensor(ints: $0.shape) }
        case 1080: return one { Tensor($0.shape, filled: alpha) }
        case 1085: let shape = try p.ints(2); return { _ in [Tensor(shape, filled: alpha)] }
        case 1090: return one { Tensor($0.ints, filled: alpha) }
        case 1100: return { [try $0[0].broadcast(to: $0[1].shape)] }
        case 1105: let shape = try p.ints(1); return one { try $0.broadcast(to: shape) }
        case 1110: return { [try $0[0].broadcast(to: $0[1].ints)] }
        case 1120: let axes = try p.ints(1), every = p.int(2) != 0; return one { try $0.squeezed(every ? nil : axes) }
        case 1125: let axes = try p.ints(1); return one { try $0.expanded(axes) }
        case 1130: let a = p.int(1); return one { x in let a = x.axis(a); return try x.reshaped([x.shape[..<a].reduce(1, *), x.shape[a...].reduce(1, *)]) }
        case 1135: return { [try $0[0].reshaped($0[1].shape)] }
        case 1140: let to = try p.ints(1); return one { try $0.fitted(to) }
        case 1145: return { [try $0[0].fitted($0[1].ints)] }
        case 1150: let to = try p.ints(1); return one { x in try x.fitted(to.enumerated().map { $0.element == 0 ? x.shape[$0.offset] : $0.element }) }
        case 1155:
            let amounts = try p.ints(2), toSize = p.int(3) != 0
            return { x in
                let all = x.count > 1 ? x[1].ints : amounts
                return [try x[0].padded((0..<all.count / 2).map { i in toSize ? (all[2 * i] > 0 ? (all[2 * i] - x[0].shape[i], 0) : all[2 * i + 1] > 0 ? (0, all[2 * i + 1] - x[0].shape[i]) : (0, 0)) : (all[2 * i], all[2 * i + 1]) }, .constant(alpha))]
            }
        case 1170...1220:
            let seed = p.int(1), a = p.float(2), b = p.float(3), shape = [1175, 1195].contains(kind) ? try p.ints(4) : kind == 1215 ? try p.ints(3) : [], isLike = [1170, 1190, 1210].contains(kind), given = [1175, 1195, 1215].contains(kind)
            return { x in
                let to = given ? shape : isLike ? x[0].shape : x[0].ints
                return [Tensor.random(to, seed: seed) { one in kind < 1190 ? Tensor.normal(one, a, b) : kind < 1210 ? a + one() * (b - a) : one() < a ? 1 : 0 }]
            }
        case 1230:
            let seed = p.int(1), n = p.int(2), logs = p.int(3) != 0, e = p.float(4), heat = p.has(5) ? p.float(5) : 1
            return one { try (logs ? $0 : $0.unary(.log, max(e, 1e-10))).drawn(n, heat: heat, seed: seed) }
        case 1250: return try reduce(.l1)
        case 1255: return try reduce(.l2)
        case 1260: return try reduce(.max)
        case 1265: return try reduce(.min)
        case 1270: return try reduce(.sum)
        case 1275: return try reduce(.prod)
        case 1280: return try reduce(.mean)
        case 1285: let sum = try reduce(.sum); return { [try sum($0)[0].unary(.log)] }
        case 1290: return try reduce(.sumSquare)
        case 1295: return try reduce(.logSumExp)
        case 1313: return one { $0.nonZero }
        case 1315: let low = p.int(1), high = p.int(2); return one { $0.band(low, high) }
        case 1320: let k = p.int(1); return one { x in x.triangle(k, lower: true) }
        case 1325: let k = p.int(1); return one { x in x.triangle(k, lower: false) }
        case 1330: return { [try Tensor.select($0[0], $0[1], $0[2])] }
        case 1350:
            let shape = try p.ints(1), e = p.has(2) ? p.float(2) : 1e-5, gamma = try weights(p, 3, shape), beta = try weights(p, 4, shape)
            return one { try $0.normalizedRows(from: $0.rank - shape.count, epsilon: e).binary(.mul, gamma).binary(.add, beta) }
        case 1400:
            let overlap = alpha, least = p.float(2), most = p.int(3), perClass = p.int(4) != 0
            return { x in
                func number(_ i: Int, _ v: Float) -> Float { x.count > i ? x[i].p[0] : v }
                let y = Tensor.best(x[0], x[1], overlap: number(2, overlap), score: number(3, least), most: Tensor.whole(number(4, Float(most))), perClass: perClass); return [y.boxes, y.scores, y.places, y.counts]
            }
        case 1450: let n = p.int(1), a = p.int(2), on = p.has(3) ? p.float(3) : 1, off = p.float(4); return { x in [try x[0].oneHot(x.count > 1 ? Tensor.whole(x[1].p[0]) : n, a, on, off)] }
        case 1455: let a = p.int(1), exclusive = p.int(2) != 0, back = p.int(3) != 0; return { x in [try x[0].cumulated(x.count > 1 ? Tensor.whole(x[1].p[0]) : a, exclusive: exclusive, reverse: back)] }
        case 1460: let high = p.float(2); return one { try $0.unary(.leaky, alpha).binary(.min, high) }
        case 1461: let a = p.int(1), down = p.int(2) != 0; return one { try $0.sorted(a, down: down).places }
        case 1470: let size = p.int(2), a = p.int(3); return { x in let a = x[0].axis(a), from = Tensor.whole(x[1].p[0]); return [x[0].sliced(a, from, from + size)] }
        default: return nil
        }
    }
    private static func range(_ from: Float, _ to: Float, _ step: Float) -> Tensor { let n = max(0, Int(((to - from) / step).rounded(.up))); return Tensor([n], (0..<n).map { from + Float($0) * step }) }
    /// One number for each channel stands over the height and the width.
    private static func channels(_ t: Tensor) throws -> Tensor { t.rank == 1 && t.count > 1 ? try t.reshaped([t.count, 1, 1]) : t }
    private static func sampling(_ m: Message) throws -> Tensor.Sampling { [.strict, .ends, .upsample, .unaligned][min(m.int(1), 3)] }

    private static func convolution(_ p: Message) throws -> Run {
        let out = p.int(1), each = p.int(2), groups = max(p.int(10), 1); func two(_ field: Int, _ other: Int) throws -> [Int] { let v = try p.ints(field); return v.isEmpty ? [other, other] : v }
        let k = try two(20, 3), stride = try two(30, 1), dilation = try two(40, 1), back = p.int(60) != 0, hasBias = p.int(70) != 0, size = try p.ints(100)
        let room = try pairs(p.message(50).message(1)), isSame = p.has(51), startHeavy = try p.message(51).int(1) == 1
        let shape = back ? [each, out / groups] + k : [out, each] + k, fixed = p.has(90) ? try weights(p, 90, shape) : nil, b = hasBias && p.has(91) ? try weights(p, 91, [out]) : nil
        let given = room.count == 2 ? room : [(0, 0), (0, 0)]
        return { x in
            let w = try fixed ?? x[1].reshaped(shape), b = fixed == nil && x.count > 2 ? x[2] : b, image = Array(x[0].shape.suffix(2))
            if !back { return [try x[0].convolved(w, bias: b, stride: stride, dilation: dilation, groups: groups, room: isSame ? Tensor.same(image, k, stride, dilation, startHeavy: startHeavy) : given)] }
            let full = (0..<2).map { d -> Int in let reach = (k[d] - 1) * dilation[d]; return (image[d] - 1) * stride[d] + reach + 1 }
            let to = size.count == 2 ? size : isSame ? (0..<2).map { image[$0] * stride[$0] } : (0..<2).map { full[$0] - given[$0].0 - given[$0].1 }
            let before = isSame ? (0..<2).map { let all = max(full[$0] - to[$0], 0); return startHeavy ? (all - all / 2, 0) : (all / 2, 0) } : given
            return [try x[0].deconvolved(w, bias: b, stride: stride, dilation: dilation, groups: groups, room: before, out: to)]
        }
    }
    private static func convolution3D(_ p: Message) throws -> Run {
        let out = p.int(1), channels = p.int(2), groups = max(p.int(10), 1), k = [p.int(20), p.int(21), p.int(22)], stride = [31, 32, 33].map { max(p.int($0), 1) }, dilation = [40, 41, 42].map { max(p.int($0), 1) }
        let back = p.int(86) != 0, size = try p.ints(87), way = p.int(70), room = [(p.int(80), p.int(81)), (p.int(82), p.int(83)), (p.int(84), p.int(85))]
        let w = try weights(p, 60, back ? [channels, out / groups] + k : [out, channels / groups] + k), b = try bias(p, 50, 61, out)
        return { x in
            let image = Array(x[0].shape.suffix(3)), amounts = way == 0 ? room : way == 1 ? [(0, 0), (0, 0), (0, 0)] : Tensor.same(image, k, stride, dilation)
            if !back { return [try x[0].convolved(w, bias: b, stride: stride, dilation: dilation, groups: groups, room: amounts)] }
            return [try x[0].deconvolved(w, bias: b, stride: stride, dilation: dilation, groups: groups, room: way == 2 ? [(0, 0), (0, 0), (0, 0)] : amounts, out: size.count == 3 ? size : way == 2 ? zip(image, stride).map { $0 * $1 } : nil)]
        }
    }
    private static func pooling(_ p: Message) throws -> Run {
        let kind = Int32(p.int(1)); func two(_ field: Int, _ other: Int) throws -> [Int] { let v = try p.ints(field); return v.isEmpty ? [other, other] : v }
        let k = try two(10, 3), stride = try two(20, 1), inside = p.int(50) != 0, everywhere = p.int(60) != 0
        let room = try pairs(p.message(30).message(1)), given = room.count == 2 ? room : [(0, 0), (0, 0)], startHeavy = try p.message(31).int(1) == 1, whole = try p.message(32).ints(10)
        return { x in
            let x = x[0], image = Array(x.shape.suffix(2)); if everywhere { return [try x.reduced([.max, .mean, .l2][Int(kind)], [-2, -1], keep: true)] }
            if p.has(31) { return [try x.pooled(kind, k, stride: stride, room: Tensor.same(image, k, stride, [1, 1], startHeavy: startHeavy), onlyInside: inside)] }
            guard p.has(32) else { return [try x.pooled(kind, k, stride: stride, room: given, onlyInside: inside)] }
            // The last window may stand over the edge, as in Caffe.
            let around = whole.count == 2 ? whole : [0, 0]
            let size = (0..<2).map { d in var n = (image[d] + 2 * around[d] - k[d] + stride[d] - 1) / stride[d] + 1; if around[d] > 0, (n - 1) * stride[d] >= image[d] + around[d] { n -= 1 }; return n }
            return [try x.pooled(kind, k, stride: stride, room: around.map { ($0, $0) }, out: size, limits: around, onlyInside: inside)]
        }
    }
    private static func recurrent(_ kind: Int, _ p: Message) throws -> Run {
        let n = p.int(1), size = p.int(2), back = p.int(100) != 0
        func stack(_ m: Message, _ fields: [Int], _ shape: [Int]) throws -> Tensor { try Tensor.concat(fields.map { try weights(m, $0, shape) }, 0) }
        func functions(_ field: Int, _ others: [Function]) throws -> [Function] { let all = try p.messages(field).map(activation); return all.count >= others.count ? all : all + others.dropFirst(all.count) }
        let sigmoid: Function = { $0.unary(.sigmoid) }, tanh: Function = { $0.unary(.tanh) }
        /// [steps, batch, numbers] from what came, and the shape that results get
        @Sendable func flat(_ x: Tensor) throws -> Tensor { try x.reshaped(x.rank >= 3 ? [x.shape[0], x.shape[1], x.shape[2...].reduce(1, *)] : [1, 1, x.count]) }
        @Sendable func state(_ x: [Tensor], _ i: Int, _ b: Int) throws -> Tensor { x.count > i ? try x[i].reshaped([b, size]) : Tensor([b, size], filled: 0) }
        @Sendable func shaped(_ y: Tensor, _ x: Tensor) throws -> Tensor { let y = y.rank == 2 ? try y.reshaped([1] + y.shape) : y; return x.rank == 5 ? try y.reshaped(y.shape + [1, 1]) : y }
        if kind == 400 || kind == 410 {
            let every = p.int(15) != 0, isPlain = kind == 400, hasBias = p.int(20) != 0, w = try stack(p, isPlain ? [30] : [30, 31, 32], [size, n]), r = try stack(p, isPlain ? [31] : [50, 51, 52], [size, size]), b = hasBias ? try stack(p, isPlain ? [32] : [70, 71, 72], [size]) : nil
            let f = try isPlain ? [activation(p.message(10))] : functions(10, [sigmoid, tanh])
            return { x in
                let a = try flat(x[0]), h = try state(x, 1, a.shape[1])
                let (ys, last) = try isPlain ? Recurrent.plain(a, w: w, r: r, b: b, h: h, f[0], reverse: back) : Recurrent.gru(a, w: w, r: r, b: b, h: h, gate: f[0], new: f[1], reverse: back)
                return [try shaped(every ? ys : last, x[0]), try shaped(last, x[0])]
            }
        }
        let rule = try p.message(15), every = rule.int(10) != 0, hasBias = rule.int(20) != 0, more = rule.int(30) != 0, looks = rule.int(40) != 0, coupled = rule.int(50) != 0, clip = rule.float(60)
        typealias Side = (w: Tensor, r: Tensor, b: Tensor?, peep: [Tensor]?, f: [Function])
        func side(_ m: Message, _ field: Int) throws -> Side {
            var b = hasBias ? try stack(m, [40, 41, 43, 42], [size]) : nil
            if more { let ones = try Tensor.concat([0, 1, 0, 0].map { Tensor([size], filled: $0) }, 0); b = try b?.binary(.add, ones) ?? ones }
            return (try stack(m, [1, 2, 4, 3], [size, n]), try stack(m, [20, 21, 23, 22], [size, size]), b, looks ? try [60, 61, 62].map { try weights(m, $0, [size]) } : nil, try functions(field, [sigmoid, tanh, tanh]))
        }
        let sides = try p.messages(20).enumerated().map { try side($0.element, kind == 430 ? 10 + $0.offset : 10) }
        guard sides.count == (kind == 430 ? 2 : 1) else { throw broken("The network has no numbers for its memory cells") }
        return { x in
            let a = try flat(x[0]), b = a.shape[1]; var ys: [Tensor] = [], last: [Tensor] = []
            for (i, s) in sides.enumerated() {
                let y = try Recurrent.lstm(a, w: s.w, r: s.r, b: s.b, peep: s.peep, h: state(x, 1 + 2 * i, b), c: state(x, 2 + 2 * i, b), gate: s.f[0], new: s.f[1], out: s.f[2], clip: clip, coupled: coupled, reverse: i == 1 || back)
                ys.append(every ? y.all : y.h); last += [y.h, y.c]
            }
            return [try shaped(Tensor.concat(ys, -1), x[0])] + (try last.map { try shaped($0, x[0]) })
        }
    }
}

// What both kinds of networks do with shapes
extension Tensor {
    /// -1 stands for whatever is left.
    func fitted(_ to: [Int]) throws -> Tensor {
        guard let free = to.firstIndex(of: -1) else { return try reshaped(to) }
        var to = to; let rest = to.enumerated().reduce(1) { $1.offset == free ? $0 : $0 * $1.element }; to[free] = rest == 0 ? 0 : count / rest; return try reshaped(to)
    }
    func squeezed(_ axes: [Int]?) throws -> Tensor {
        let gone = Set(axes?.map(axis) ?? shape.indices.filter { shape[$0] == 1 }), to = shape.indices.filter { !gone.contains($0) }.map { shape[$0] }
        return try reshaped(to)
    }
    func expanded(_ axes: [Int]) throws -> Tensor {
        let n = rank + axes.count, new = Set(axes.map { $0 < 0 ? $0 + n : $0 }); var rest = shape[...]; return try reshaped((0..<n).map { new.contains($0) ? 1 : rest.popFirst() ?? 1 })
    }
    /// Where a part lies that is told by its ends: the first number, the steps, its shape and the dimensions that go away
    private func part(_ begin: [Int], _ end: [Int], _ steps: [Int], _ beginFree: [Bool], _ endFree: [Bool], _ squeezed: [Bool]) throws -> (from: Int, steps: [Int], shape: [Int], gone: [Int]) {
        func flag(_ all: [Bool], _ i: Int) -> Bool { i < all.count && all[i] }
        var from = 0, k = Self.steps(shape), to = shape, gone: [Int] = []
        for a in begin.indices where a < rank {
            let n = shape[a], step = a < steps.count && steps[a] != 0 ? steps[a] : 1
            func place(_ v: Int) -> Int { let v = v < 0 ? v + n : v; return step > 0 ? Swift.min(n, Swift.max(0, v)) : Swift.min(n - 1, Swift.max(-1, v)) }
            if flag(squeezed, a) { let at = begin[a] < 0 ? begin[a] + n : begin[a]; guard at >= 0, at < n else { throw broken("The network asks for place \(at) of \(n)") }; from += at * k[a]; to[a] = 1; gone.append(a); continue }
            let first = flag(beginFree, a) ? (step > 0 ? 0 : n - 1) : place(begin[a]), last = flag(endFree, a) || a >= end.count ? (step > 0 ? n : -1) : place(end[a])
            to[a] = step > 0 ? Swift.max(0, (last - first + step - 1) / step) : Swift.max(0, (first - last - step - 1) / -step); from += Swift.max(0, first) * k[a]; k[a] *= step
        }
        return (from, k, to, gone)
    }
    func cut(begin: [Int], end: [Int], steps: [Int], beginFree: [Bool], endFree: [Bool], squeezed: [Bool]) throws -> Tensor {
        let at = try part(begin, end, steps, beginFree, endFree, squeezed), out = at.shape != shape || at.steps != Self.steps(shape) ? strided(at.shape, from: at.from, at.steps) : self
        return at.gone.isEmpty ? out : try out.squeezed(at.gone)
    }
    func replacing(_ new: Tensor, begin: [Int], end: [Int], steps: [Int], beginFree: [Bool], endFree: [Bool], squeezed: [Bool]) throws -> Tensor {
        let at = try part(begin, end, steps, beginFree, endFree, squeezed), out = copied(), own = Self.steps(at.shape); guard new.count == at.shape.reduce(1, *) else { throw broken("The network can't write \(new.shape) into \(at.shape)") }
        for i in 0..<new.count { var to = at.from; for d in at.shape.indices { to += i / own[d] % at.shape[d] * at.steps[d] }; out.p[to] = new.p[i] }; return out
    }
    func windows(_ a: Int, _ size: Int, _ step: Int) throws -> Tensor {
        let a = axis(a), n = (shape[a] - size) / Swift.max(step, 1) + 1; guard size <= shape[a] else { throw broken("\(shape) is too small for windows of \(size)") }
        return try picked(a, (0..<n).flatMap { i in (0..<size).map { i * step + $0 } }).reshaped(Array(shape[..<a]) + [n, size] + shape[(a + 1)...])
    }
    func triangle(_ k: Int, lower: Bool) -> Tensor {
        let out = copied(), h = shape[rank - 2], w = shape[rank - 1]; for i in 0..<count { let d = i % w - i / w % h; if lower ? d > k : d < k { out.p[i] = 0 } }; return out
    }
    func oneHot(_ n: Int, _ a: Int, _ on: Float, _ off: Float) throws -> Tensor {
        let out = Tensor(shape + [n], filled: off); for i in 0..<count { let v = Self.whole(p[i]); if v >= 0, v < n { out.p[i * n + v] = on } }; return try out.fromEnd(a < 0 ? a + rank + 1 : a)
    }
}
