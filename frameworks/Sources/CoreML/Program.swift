import Foundation

/// What a name stands for while an ML Program runs
enum Thing: @unchecked Sendable {
    case numbers(Tensor), texts([String]), list(List), state(Memory), probabilities([AnyHashable: NSNumber])
    /// Lists grow as they are written to, and each write gives a new one.
    struct List { var items: [Int: Tensor] = [:]; var count = 0 }
    /// A tensor that the app keeps from one prediction to the next
    final class Memory: @unchecked Sendable { var tensor: Tensor; init(_ t: Tensor) { tensor = t } }

    var tensor: Tensor? { switch self { case .numbers(let t): t; case .state(let m): m.tensor; default: nil } }
}

/// Gives the files of weights that belong to a model, by their paths in it
typealias Weights = (String) throws -> Data
/// The weights in the folder of a model
func weights(in folder: URL) -> Weights {
    { path in
        guard let data = try? Data(contentsOf: folder.appendingPathComponent(path), options: .mappedIfSafe) else { throw MLModelError(.io, "The model's weights, \(path), are missing") }; return data
    }
}

/// The parts of an ML Program, from a model file or from the text in a finished .mlmodelc
struct Code {
    enum Argument { case name(String), value(Thing) }
    struct Operation { var type: String, inputs: [String: [Argument]], outputs: [(name: String, kind: Tensor.Kind?)], blocks: [Block] }
    struct Block { var inputs: [String], outputs: [String], operations: [Operation] }
    var functions: [String: Block] = [:]
    /// The set of operations that each function was written with, such as "CoreML6"
    var sets: [String: String] = [:]

    init() {}
    init(_ m: Message, weights: Weights) throws {
        var files: [String: Data] = [:]
        func value(_ v: Message) throws -> Thing {
            let type = try v.message(2), isList = type.has(2), t = try (isList ? type.message(2).message(1) : type).message(1), code = t.int(1)
            let shape = try t.messages(3).map { try $0.message(1).int(1) }
            if v.has(5) {
                let b = try v.message(5), name = b.text(1)
                if files[name] == nil { files[name] = try weights(name.replacingOccurrences(of: "@model_path/", with: "")) }
                return try Self.stored(files[name]!, b.int(2), code, shape)
            }
            let now = try v.message(3)
            if now.has(3) {
                let all = try now.message(3).messages(1).map(value), whole = all.compactMap(\.tensor); if !whole.isEmpty { return .numbers(try Tensor.concat(whole.map { try $0.reshaped([1] + $0.shape) }, 0)) }
                return .texts(all.flatMap { if case .texts(let s) = $0 { return s }; return [] })
            }
            if now.has(2) { let all = try now.message(2).messages(1).map(value).compactMap(\.tensor); return .numbers(Tensor([all.count], all.map { $0.p[0] }, all.first?.kind ?? .float)) }
            let given = try now.message(1)
            if code == 2 { return .texts(try given.message(4).texts(1)) }
            let out = Tensor(shape, Self.kind(code)), n = out.count
            if given.has(7) { return try Self.unpacked([UInt8](given.message(7).bytes[1]?.last ?? []), code, shape) }
            let all: [Float]
            if given.has(1) { all = try given.message(1).floats(1) } else if given.has(6) { all = try given.message(6).doubles(1).map { Float($0) } } else {
                let field = [2, 3, 5].first(where: given.has) ?? 2; all = try given.message(field).ints(1).map { Float(field == 2 ? Int(Int32(truncatingIfNeeded: $0)) : $0) }
            }
            // One number may stand for all.
            for i in 0..<n { out.p[i] = all.count == n ? all[i] : all.first ?? 0 }
            return .numbers(out)
        }
        func block(_ b: Message) throws -> Block {
            Block(inputs: try b.messages(1).map { $0.text(1) }, outputs: b.texts(2), operations: try b.messages(3).map { o in
                var inputs: [String: [Argument]] = [:]
                for a in try o.messages(5) where a.text(1) != "name" { inputs[a.text(1)] = [.value(try value(a.message(2)))] }
                for i in try o.messages(2) { inputs[i.text(1)] = try i.message(2).messages(1).map { $0.has(1) ? .name($0.text(1)) : .value(try value($0.message(2))) } }
                return Operation(type: o.text(1), inputs: inputs, outputs: try o.messages(3).map { n in let t = try n.message(2); return (n.text(1), t.has(1) ? Self.kind(try t.message(1).int(1)) : nil) }, blocks: try o.messages(4).map(block))
            })
        }
        for entry in try m.messages(2) {
            let f = try entry.message(2), all = try f.messages(3), chosen = all.first { $0.text(1) == f.text(2) } ?? all.first
            guard let chosen else { continue }; var b = try block(chosen.message(2)); b.inputs = try f.messages(1).map { $0.text(1) }; functions[entry.text(1)] = b; sets[entry.text(1)] = chosen.text(1)
        }
    }

    static func kind(_ code: Int) -> Tensor.Kind { code == 1 ? .bool : code >= 21 && code <= 39 ? .int : .float }
    /// A tensor in a file of weights. At `offset` is a header of 64 bytes, which says where the numbers are.
    static func stored(_ data: Data, _ offset: Int, _ code: Int, _ shape: [Int]) throws -> Thing {
        try data.withUnsafeBytes { raw in
            guard offset >= 0, offset + 24 <= raw.count, raw.loadUnaligned(fromByteOffset: offset, as: UInt32.self) == 0xDEAD_BEEF else { throw broken("The model's weights are broken") }
            let size = Int(raw.loadUnaligned(fromByteOffset: offset + 8, as: UInt64.self)), at = Int(raw.loadUnaligned(fromByteOffset: offset + 16, as: UInt64.self))
            guard size >= 0, at >= 0, at <= raw.count, size <= raw.count - at else { throw broken("The model's weights end too early") }
            return try unpacked(raw[at..<at + size], code, shape)
        }
    }
    /// Numbers as they lie in memory, the lowest bits first
    static func unpacked(_ run: some Collection<UInt8>, _ code: Int, _ shape: [Int]) throws -> Thing {
        let out = Tensor(shape, kind(code)), n = out.count, bits = [1: 8, 10: 16, 11: 32, 12: 64, 13: 16, 21: 8, 22: 16, 23: 32, 24: 64, 25: 4, 31: 8, 32: 16, 33: 32, 34: 64, 35: 4, 36: 2, 37: 1, 38: 6, 39: 3][code] ?? 0
        guard bits > 0, run.count * 8 >= n * bits else { throw broken("The model's weights don't fit \(shape)") }
        let done: Void? = run.withContiguousStorageIfAvailable { b in
            let raw = UnsafeRawBufferPointer(b), p = out.p
            func all<T>(_ type: T.Type, _ f: (T) -> Float) { let size = MemoryLayout<T>.size; for i in 0..<n { p[i] = f(raw.loadUnaligned(fromByteOffset: i * size, as: type)) } }
            switch code {
            case 11: if n > 0 { UnsafeMutableRawPointer(p).copyMemory(from: raw.baseAddress!, byteCount: n * 4) }
            case 10: all(UInt16.self) { Float(Float16(bitPattern: $0)) }
            case 12: all(Double.self) { Float($0) }
            case 13: all(UInt16.self) { Float(bitPattern: UInt32($0) << 16) }
            case 1, 31: all(UInt8.self) { Float($0) }
            case 21: all(Int8.self) { Float($0) }
            case 22: all(Int16.self) { Float($0) }
            case 23: all(Int32.self) { Float($0) }
            case 24: all(Int64.self) { Float($0) }
            case 32: all(UInt16.self) { Float($0) }
            case 33: all(UInt32.self) { Float($0) }
            case 34: all(UInt64.self) { Float($0) }
            default:
                for i in 0..<n {
                    let at = i * bits; var v = Int(raw[at >> 3]) >> (at & 7); if at & 7 + bits > 8 { v |= Int(raw[at >> 3 + 1]) << (8 - at & 7) }
                    v &= 1 << bits - 1; if code == 25, v > 7 { v -= 16 }; p[i] = Float(v)
                }
            }
        }
        if done == nil { return try unpacked(Array(run), code, shape) }
        return .numbers(out)
    }
}

/// An ML Program: operations with names, in the order in which they run. Constants are worked out once, when the model is loaded.
final class Program: @unchecked Sendable {
    typealias Things = [String: Thing]
    private typealias Run = (Given) throws -> [Thing]
    private struct Step { let type: String, inputs: [String: [Code.Argument]], outputs: [(name: String, kind: Tensor.Kind?)], blocks: [Body]; let run: Run?; var done: [String] = [] }
    private final class Body {
        var inputs: [String] = [], outputs: [String] = [], steps: [Step] = []
        var reads: Set<String> { var all = Set(outputs); for s in steps { all.formUnion(Program.reads(s)) }; return all }
    }
    private static func reads(_ s: Step) -> Set<String> {
        var all = Set<String>(); for list in s.inputs.values { for case .name(let n) in list { all.insert(n) } }; for b in s.blocks { all.formUnion(b.reads) }; return all
    }
    private let body: Body, classes: [AnyHashable]
    private var constants: Things = [:]
    /// The labels, if the program sorts what it gets into classes
    var labels: [Any]? { classes.isEmpty ? nil : classes.map(\.base) }

    init(_ code: Code, function: String?) throws {
        try Kernels.open()
        guard let main = function.map({ code.functions[$0] }) ?? code.functions["main"] ?? code.functions.values.first else { throw MLModelError(.generic, "The model has no function \(function ?? "main")") }
        var constants: Things = [:], classes: [AnyHashable] = []
        func read(_ b: Code.Block) throws -> Body {
            let out = Body(); out.inputs = b.inputs; out.outputs = b.outputs; var made = Set<String>()
            for o in b.operations {
                if o.type == "const" { if case .value(let v)? = o.inputs["val"]?.first, let name = o.outputs.first?.name { constants[name] = v }; continue }
                if o.type.hasPrefix("constexpr_") {
                    let all = try Self.decompressed(o.type, Given(o.inputs, constants)); for (to, v) in zip(o.outputs, all) { constants[to.name] = v }; continue
                }
                // Names of constants are replaced by what they stand for.
                let inputs = o.inputs.mapValues { $0.map { a -> Code.Argument in if case .name(let n) = a, let v = constants[n] { return .value(v) }; return a } }
                if o.type == "classify", case .value(let v)? = inputs["classes"]?.first {
                    if case .texts(let names) = v { classes = names } else if let t = v.tensor { classes = t.ints.map { Int64($0) } }
                }
                let isBranch = o.type == "cond" || o.type == "while_loop", run = isBranch ? nil : try Self.operation(o.type)
                out.steps.append(Step(type: o.type, inputs: inputs, outputs: o.outputs, blocks: try o.blocks.map(read), run: run)); made.formUnion(o.outputs.map(\.name))
            }
            // What was made here and isn't needed any more is let go.
            var seen = Set(b.outputs); for i in out.steps.indices.reversed() {
                let s = out.steps[i], all = Self.reads(s).union(s.outputs.map(\.name)); out.steps[i].done = all.subtracting(seen).filter(made.contains); seen.formUnion(all)
            }
            return out
        }
        body = try read(main); self.constants = constants.filter { main.outputs.contains($0.key) }; self.classes = classes
        func keep(_ b: Body) { for name in b.outputs { if let v = constants[name] { self.constants[name] = v } }; for s in b.steps { s.blocks.forEach(keep) } }
        keep(body)
    }

    func run(_ given: Things) throws -> Things {
        var all = constants.merging(given) { $1 }; try run(body, &all); return Dictionary(body.outputs.compactMap { name in all[name].map { (name, $0) } }) { $1 }
    }
    private func run(_ body: Body, _ all: inout Things) throws {
        for s in body.steps {
            let given = Given(s.inputs, all); var made: [Thing]
            if s.type == "cond" {
                let b = s.blocks[try given.flag("pred") ? 0 : 1]; try run(b, &all); made = try b.outputs.map { try Self.find($0, all) }
            } else if s.type == "while_loop" {
                made = given.all("loop_vars"); let (check, loop) = (s.blocks[0], s.blocks[1])
                while true {
                    for (name, v) in zip(check.inputs, made) { all[name] = v }; try run(check, &all)
                    guard let yes = try Self.find(check.outputs[0], all).tensor, yes.p[0] != 0 else { break }
                    for (name, v) in zip(loop.inputs, made) { all[name] = v }; try run(loop, &all); made = try loop.outputs.map { try Self.find($0, all) }
                }
            } else {
                do { made = try s.run!(given) } catch let error as MLModelError { throw MLModelError(error.code, "\(error.text), in \(s.outputs.first?.name ?? s.type)") }
                // The file says of what kind a result is.
                for (i, out) in s.outputs.enumerated() where i < made.count { if let kind = out.kind, case .numbers(let t) = made[i], t.kind != kind { made[i] = .numbers(t.cast(kind)) } }
            }
            for (to, v) in zip(s.outputs, made) { all[to.name] = v }
            for name in s.done { all[name] = nil }
        }
    }
    private static func find(_ name: String, _ all: Things) throws -> Thing { guard let v = all[name] else { throw broken("Nothing makes \(name)") }; return v }

    // MARK: Arguments
    struct Given {
        private let things: [String: [Thing?]]
        init(_ inputs: [String: [Code.Argument]], _ all: Things) { things = inputs.mapValues { $0.map { a in switch a { case .value(let v): v; case .name(let n): all[n] } } } }
        func has(_ name: String) -> Bool { things[name]?.first.flatMap { $0 } != nil }
        func all(_ name: String) -> [Thing] { (things[name] ?? []).compactMap { $0 } }
        func thing(_ name: String) throws -> Thing { guard let v = things[name]?.first.flatMap({ $0 }) else { throw broken("The network gives no \(name)") }; return v }
        func callAsFunction(_ name: String) throws -> Tensor { guard let t = try thing(name).tensor else { throw broken("\(name) is not made of numbers") }; return t }
        func maybe(_ name: String) throws -> Tensor? { has(name) ? try self(name) : nil }
        func tensors(_ name: String) -> [Tensor] { all(name).compactMap(\.tensor) }
        func number(_ name: String, _ other: Float) -> Float { guard has(name), let t = try? self(name), t.count > 0 else { return other }; return t.p[0] }
        func int(_ name: String, _ other: Int) -> Int { guard has(name), let t = try? self(name), t.count > 0 else { return other }; return Tensor.whole(t.p[0]) }
        func flag(_ name: String) throws -> Bool { number(name, 0) != 0 }
        /// Whole numbers in one tensor, or in several that have one each
        func ints(_ name: String, _ other: [Int] = []) -> [Int] { has(name) ? tensors(name).flatMap(\.ints) : other }
        func flags(_ name: String) -> [Bool] { ints(name).map { $0 != 0 } }
        func text(_ name: String, _ other: String) -> String { if has(name), case .texts(let t)? = try? thing(name), let first = t.first { return first }; return other }
        func list(_ name: String) throws -> Thing.List { guard case .list(let l) = try thing(name) else { throw broken("\(name) is no list") }; return l }
    }

    // MARK: Compressed weights
    private static func decompressed(_ type: String, _ g: Given) throws -> [Thing] {
        func one(_ t: Tensor) -> [Thing] { [.numbers(t)] }
        /// One number of `scale` stands for a block of `to`.
        func blocks(_ t: Tensor, _ to: [Int]) throws -> Tensor {
            if t.count == 1 { return Tensor(to, filled: t.p[0]) }
            guard t.rank == to.count else { throw broken("The network can't spread \(t.shape) over \(to)") }
            var out = t; for a in to.indices where t.shape[a] != to[a] { let size = to[a] / max(t.shape[a], 1); out = out.picked(a, (0..<to[a]).map { min($0 / max(size, 1), t.shape[a] - 1) }) }; return out
        }
        func dense(_ values: Tensor, _ mask: Tensor, _ shape: [Int]) throws -> Tensor {
            let out = Tensor(shape, .float, filled: 0); var k = 0
            for i in 0..<out.count where mask.p[i] != 0 { guard k < values.count else { throw broken("The model has too few weights") }; out.p[i] = values.p[k]; k += 1 }; return out
        }
        func packed(_ t: Tensor, _ mask: Tensor) -> Tensor { let all = (0..<mask.count).filter { mask.p[$0] != 0 }.map { t.p[$0] }; return Tensor([all.count], all) }
        func float(_ t: Tensor) -> Tensor { var t = t; t.kind = .float; return t }
        /// Numbers of a table, whose last two dimensions are the choices and how many belong together
        func looked(_ places: Tensor, _ table: Tensor, _ axis: Int) throws -> Tensor {
            let n = places.rank, k = table.shape[n], size = table.shape[n + 1], own = Tensor.steps(places.shape), steps = Tensor.steps(table.shape), out = Tensor(places.shape + [size])
            for i in 0..<places.count {
                var at = Tensor.whole(places.p[i]) % k * size
                for d in 0..<n where table.shape[d] > 1 { let size = max(places.shape[d] / table.shape[d], 1); at += min(i / own[d] % places.shape[d] / size, table.shape[d] - 1) * steps[d] }
                for j in 0..<size { out.p[i * size + j] = table.p[at + j] }
            }
            if size == 1 { return try out.reshaped(places.shape) }
            // Those that belong together follow each other along `axis`.
            let a = axis < 0 ? axis + n : axis; var order = Array(0..<n); order.insert(n, at: a + 1); var shape = places.shape; shape[a] *= size
            return try out.transposed(order).reshaped(shape)
        }
        switch type {
        case "constexpr_affine_dequantize":
            let x = float(try g("quantized_data")), a = x.axis(g.int("axis", 0)); var shape = [Int](repeating: 1, count: x.rank); if x.rank > 0 { shape[a] = x.shape[a] }
            func spread(_ t: Tensor) throws -> Tensor { t.count == 1 ? Tensor([], filled: t.p[0]) : try float(t).reshaped(shape) }
            return one(try x.binary(.sub, spread(g("zero_point"))).binary(.mul, spread(g("scale"))))
        case "constexpr_lut_to_dense":
            let places = try g("indices"), table = try g("lut")
            if g.has("shape") {
                // In the older form the places are bits in a row, and there is one table.
                let shape = g.ints("shape"), n = shape.reduce(1, *), bits = max(1, table.count.trailingZeroBitCount), out = Tensor(shape)
                for i in 0..<n {
                    let at = i * bits; func byte(_ k: Int) -> Int { k < places.count ? Int(places.p[k]) : 0 }
                    let v = places.count == n && bits == 8 ? byte(i) : (byte(at >> 3) | byte(at >> 3 + 1) << 8) >> (at & 7) & (1 << bits - 1); out.p[i] = table.p[v]
                }
                return one(out)
            }
            return one(try looked(places, table, g.int("vector_axis", 0)))
        case "constexpr_sparse_to_dense":
            let mask = try g("mask"), values = float(try g("nonzero_data")); if !g.has("shape") { return one(try dense(values, mask, mask.shape)) }
            let shape = g.ints("shape"), n = shape.reduce(1, *); return one(try dense(values, Tensor([n], (0..<n).map { Float(Int(mask.p[$0 >> 3]) >> ($0 & 7) & 1) }), shape))
        case "constexpr_cast": return one(float(try g("source_val")))
        case "constexpr_blockwise_shift_scale":
            let x = float(try g("data")); return one(try (g.has("offset") ? x.binary(.sub, blocks(float(g("offset")), x.shape)) : x).binary(.mul, blocks(g("scale"), x.shape)))
        case "constexpr_sparse_blockwise_shift_scale":
            let mask = try g("data_mask"); var x = try dense(g("nonzero_data"), mask, mask.shape); if g.has("offset") { x = try x.binary(.sub, blocks(float(g("offset")), x.shape)) }
            return [.numbers(mask), .numbers(packed(try x.binary(.mul, blocks(g("scale"), x.shape)), mask))]
        case "constexpr_lut_to_sparse":
            let mask = try g("indices_mask"), table = try g("lut"), size = table.shape.last ?? 1, axis = g.int("vector_axis", 0), a = mask.axis(axis)
            let wide = size == 1 ? mask : mask.picked(a, (0..<mask.shape[a] * size).map { $0 / size })
            return [.numbers(wide), .numbers(packed(try looked(dense(g("indices_nonzero_data"), mask, mask.shape), table, axis), wide))]
        default: throw MLModelError(.generic, "Core ML on Linux doesn't know weights of the kind \(type)")
        }
    }

    // MARK: Operations
    static func function(_ name: String, _ a: Float = 0, _ b: Float = 0) throws -> Function {
        switch name {
        case "sigmoid": return { $0.unary(.sigmoid) }
        case "tanh": return { $0.unary(.tanh) }
        case "relu": return { $0.unary(.relu) }
        case "scaled_tanh": return { $0.unary(.scaledTanh, a, b) }
        case "sigmoid_hard", "hard_sigmoid": return { $0.unary(.hardSigmoid, a == 0 ? 0.2 : a, b == 0 ? 0.5 : b) }
        case "linear", "linear_activation": return { $0 }
        default: throw MLModelError(.generic, "Core ML on Linux doesn't know the activation \(name)")
        }
    }
    private static let unaries: [String: Unary] = ["relu": .relu, "tanh": .tanh, "sigmoid": .sigmoid, "softplus": .softplus, "softsign": .softsign, "silu": .silu, "abs": .abs, "acos": .acos, "asin": .asin, "atan": .atan, "atanh": .atanh, "ceil": .ceil, "cos": .cos, "cosh": .cosh, "erf": .erf, "exp": .exp, "exp2": .exp2, "floor": .floor, "round": .round, "sign": .sign, "sin": .sin, "sinh": .sinh, "sqrt": .sqrt, "square": .square, "tan": .tan]
    private static let binaries: [String: Binary] = ["add": .add, "sub": .sub, "mul": .mul, "real_div": .div, "maximum": .max, "minimum": .min, "pow": .pow, "floor_div": .floorDiv, "mod": .mod, "equal": .equal, "not_equal": .notEqual, "less": .less, "less_equal": .lessEqual, "greater": .greater, "greater_equal": .greaterEqual, "logical_and": .and, "logical_or": .or, "logical_xor": .xor]
    private static let reductions: [String: Reduction] = ["reduce_sum": .sum, "reduce_mean": .mean, "reduce_prod": .prod, "reduce_sum_square": .sumSquare, "reduce_l1_norm": .l1, "reduce_l2_norm": .l2, "reduce_max": .max, "reduce_min": .min, "reduce_log_sum_exp": .logSumExp]
    private static func sampling(_ name: String) -> Tensor.Sampling { ["STRICT_ALIGN_CORNERS": .strict, "ALIGN_CORNERS": .ends, "OFFSET_CORNERS": .offset, "UNALIGN_CORNERS": .unaligned][name] ?? .upsample }
    private static func pairs(_ all: [Int]) -> [(Int, Int)] { (0..<all.count / 2).map { (all[2 * $0], all[2 * $0 + 1]) } }
    /// One number for each channel, over all that follows
    private static func channels(_ t: Tensor, _ rank: Int) throws -> Tensor { t.count == 1 ? Tensor([], filled: t.p[0]) : try t.reshaped([t.count] + [Int](repeating: 1, count: max(rank - 2, 0))) }

    private static func operation(_ type: String) throws -> Run {
        func one(_ f: @escaping (Given) throws -> Tensor) -> Run { { [.numbers(try f($0))] } }
        if let f = unaries[type] { return one { try $0("x").unary(f) } }
        if let f = binaries[type] { return one { try $0("x").binary(f, $0("y")) } }
        if let f = reductions[type] { return one { g in try g("x").reduced(f, g.ints("axes"), keep: g.flag("keep_dims")) } }
        switch type {
        case "reduce_log_sum": return one { g in try g("x").reduced(.sum, g.ints("axes"), keep: g.flag("keep_dims")).unary(.log) }
        case "identity": return { [try $0.thing("x")] }
        case "relu6": return one { try $0("x").unary(.clip, 0, 6) }
        case "gelu": return one { g in try g("x").unary(["TANH_APPROXIMATION": .geluTanh, "SIGMOID_APPROXIMATION": .geluSigmoid][g.text("mode", "EXACT")] ?? .gelu) }
        case "leaky_relu": return one { try $0("x").unary(.leaky, $0.number("alpha", 0.01)) }
        case "elu": return one { try $0("x").unary(.elu, $0.number("alpha", 1)) }
        case "thresholded_relu": return one { try $0("x").unary(.thresholdedRelu, $0.number("alpha", 1)) }
        case "clamped_relu": return one { try $0("x").unary(.leaky, $0.number("alpha", 1)).binary(.min, $0.number("beta", 1)) }
        case "linear_activation": return one { try $0("x").unary(.linear, $0.number("alpha", 1), $0.number("beta", 0)) }
        case "scaled_tanh": return one { try $0("x").unary(.scaledTanh, $0.number("alpha", 1), $0.number("beta", 1)) }
        case "sigmoid_hard": return one { try $0("x").unary(.hardSigmoid, $0.number("alpha", 0.2), $0.number("beta", 0.5)) }
        case "prelu": return one { g in let x = try g("x"); return try x.unary(.relu).binary(.add, x.binary(.min, 0).binary(.mul, channels(g("alpha"), x.rank))) }
        case "softplus_parametric": return one { g in let x = try g("x"); return try x.binary(.mul, channels(g("beta"), x.rank)).unary(.softplus).binary(.mul, channels(g("alpha"), x.rank)) }
        case "softmax": return one { try $0("x").softmax($0.int("axis", -1)) }
        case "clip": return one { try $0("x").unary(.clip, $0.number("alpha", 0), $0.number("beta", 1)) }
        case "threshold": return one { try $0("x").unary(.threshold, $0.number("alpha", 0)) }
        case "inverse": return one { try $0("x").unary(.inverse, $0.number("epsilon", 1e-4)) }
        case "log": return one { try $0("x").unary(.log, $0.number("epsilon", 1e-45)) }
        case "rsqrt": return one { try $0("x").unary(.rsqrt, $0.number("epsilon", 1e-12)) }
        case "logical_not": return one { try $0("x").cast(.bool).unary(.not) }
        case "cast": return one { g in let to = g.text("dtype", "fp32"); return try g("x").cast(to == "bool" ? .bool : to.hasPrefix("fp") || to.hasPrefix("float") ? .float : .int) }
        case "quantize", "dequantize": return one { g in
            var x = try g("input"); let a = x.axis(g.int("axis", 0)); x.kind = .float
            func spread(_ t: Tensor) throws -> Tensor { t.count == 1 ? Tensor([], filled: t.p[0]) : try channels(t, x.rank - a + 1) }
            let scale = try spread(g("scale")), zero = try g.has("zero_point") ? spread(g("zero_point")) : Tensor([], filled: 0)
            if type == "dequantize" { return try x.binary(.sub, zero).binary(.mul, scale) }
            let isSigned = !g.text("output_dtype", "int8").hasPrefix("u"); var y = try x.binary(.div, scale).unary(.round).binary(.add, zero).unary(.clip, isSigned ? -128 : 0, isSigned ? 127 : 255); y.kind = .int; return y
        }

        case "select": return one { try Tensor.select($0("cond"), $0("a"), $0("b")) }
        case "classify": return { g in
            let p = try g("probabilities").values.map(Double.init), all = try g.thing("classes"); let keys: [AnyHashable]
            if case .texts(let t) = all { keys = t } else { keys = (all.tensor?.ints ?? []).map { Int64($0) } }
            guard p.count == keys.count, let best = p.indices.max(by: { p[$0] < p[$1] }) else { throw MLModelError(.io, "The model has \(keys.count) classes and \(p.count) results") }
            let label: Thing = (keys[best] as? String).map { .texts([$0]) } ?? .numbers(Tensor([], .int, filled: Float(keys[best] as? Int64 ?? 0)))
            return [label, .probabilities(Dictionary(zip(keys, p.map { NSNumber(value: $0) })) { $1 })]
        }
        case "read_state": return { g in guard case .state(let m) = try g.thing("input") else { throw broken("The network has no state to read") }; return [.numbers(m.tensor)] }
        case "write_state", "coreml_update_state": return { g in
            guard case .state(let m) = try g.thing(g.has("state") ? "state" : "input") else { throw broken("The network has no state to write") }; let t = try g(g.has("value") ? "value" : "data"); m.tensor = t; return [.numbers(t)]
        }

        case "make_list": return { _ in [.list(.init())] }
        case "list_length": return one { Tensor([], .int, filled: Float(try $0.list("ls").count)) }
        case "list_read": return one { g in let l = try g.list("ls"), i = g.int("index", 0); guard let t = l.items[i < 0 ? i + l.count : i] else { throw broken("The list has nothing at \(i)") }; return t }
        case "list_write": return { g in var l = try g.list("ls"); let i = g.int("index", 0); l.items[i] = try g("value"); l.count = max(l.count, i + 1); return [.list(l)] }
        case "list_gather": return one { g in let l = try g.list("ls"); return try Tensor.concat(g.ints("indices").map { i in guard let t = l.items[i < 0 ? i + l.count : i] else { throw broken("The list has nothing at \(i)") }; return try t.reshaped([1] + t.shape) }, 0) }
        case "list_scatter": return { g in var l = try g.list("ls"); let v = try g("value"); for (k, i) in g.ints("indices").enumerated() { l.items[i] = try v.sliced(0, k, k + 1).reshaped(Array(v.shape.dropFirst())); l.count = max(l.count, i + 1) }; return [.list(l)] }

        case "conv": return one { g in
            let x = try g("x"), w = try g("weight"), n = x.rank - 2, k = Array(w.shape.suffix(n)), ones = [Int](repeating: 1, count: n), stride = g.ints("strides", ones), dilation = g.ints("dilations", ones), way = g.text("pad_type", "valid")
            let room = way == "custom" ? pairs(g.ints("pad", [Int](repeating: 0, count: 2 * n))) : way.hasPrefix("same") ? Tensor.same(Array(x.shape.suffix(n)), k, stride, dilation, startHeavy: way == "same_lower") : [(Int, Int)](repeating: (0, 0), count: n)
            return try x.convolved(w, bias: g.maybe("bias"), stride: stride, dilation: dilation, groups: g.int("groups", 1), room: room)
        }
        case "conv_transpose": return one { g in
            let x = try g("x"), w = try g("weight"), n = x.rank - 2, k = Array(w.shape.suffix(n)), ones = [Int](repeating: 1, count: n), stride = g.ints("strides", ones), dilation = g.ints("dilations", ones), way = g.text("pad_type", "valid")
            let image = Array(x.shape.suffix(n)), full = (0..<n).map { d -> Int in let reach = (k[d] - 1) * dilation[d]; return (image[d] - 1) * stride[d] + reach + 1 }
            var room = way == "custom" ? pairs(g.ints("pad", [Int](repeating: 0, count: 2 * n))) : [(Int, Int)](repeating: (0, 0), count: n), to = (0..<n).map { full[$0] - room[$0].0 - room[$0].1 }
            if g.has("output_shape") { to = Array(g.ints("output_shape").suffix(n)) } else if way.hasPrefix("same") { to = (0..<n).map { image[$0] * stride[$0] } }
            if way.hasPrefix("same") { room = (0..<n).map { let all = max(full[$0] - to[$0], 0); return (way == "same_lower" ? all - all / 2 : all / 2, 0) } }
            return try x.deconvolved(w, bias: g.maybe("bias"), stride: stride, dilation: dilation, groups: g.int("groups", 1), room: room, out: to)
        }
        case "max_pool", "avg_pool", "l2_pool": return one { g in
            let x = try g("x"), k = g.ints("kernel_sizes"), n = k.count, stride = g.ints("strides", [Int](repeating: 1, count: n)), way = g.text("pad_type", "valid"), image = Array(x.shape.suffix(n)), ones = [Int](repeating: 1, count: n)
            let room = way == "custom" ? pairs(g.ints("pad", [Int](repeating: 0, count: 2 * n))) : way.hasPrefix("same") ? Tensor.same(image, k, stride, ones, startHeavy: way == "same_lower") : [(Int, Int)](repeating: (0, 0), count: n)
            var size: [Int]?
            if try g.flag("ceil_mode") { size = (0..<n).map { d -> Int in let all = image[d] + room[d].0 + room[d].1 - k[d]; var s = (all + stride[d] - 1) / stride[d] + 1; if (s - 1) * stride[d] >= image[d] + room[d].0 { s -= 1 }; return s } }
            return try x.pooled(type == "max_pool" ? 0 : type == "avg_pool" ? 1 : 2, k, stride: stride, room: room, out: size, onlyInside: g.flag("exclude_padding_from_average"))
        }
        case "linear": return one { g in let y = try g("x").matmul(g("weight"), turnOther: true); return try g.has("bias") ? y.binary(.add, g("bias")) : y }
        case "matmul": return one { try $0("x").matmul($0("y"), turn: $0.flag("transpose_x"), turnOther: $0.flag("transpose_y")) }
        case "einsum": return one { g in let v = g.tensors("values"); guard v.count == 2 else { throw broken("einsum needs two tensors") }; return try Tensor.einsum(v[0], v[1], g.text("equation", "")) }
        case "scaled_dot_product_attention": return one { g in
            let q = try g("query"), k = try g("key"); var near = try q.matmul(k, turnOther: true).unary(.linear, 1 / Float(q.shape[q.rank - 1]).squareRoot(), 0)
            if let mask = try g.maybe("attn_mask") { near = try mask.kind == .bool ? Tensor.select(mask, near, Tensor([], filled: -.infinity)) : near.binary(.add, mask) }
            return try near.softmax(-1).matmul(g("value"))
        }

        case "batch_norm": return one { g in try g("x").normalized(mean: g("mean"), variance: g("variance"), gamma: g.maybe("gamma"), beta: g.maybe("beta"), epsilon: g.number("epsilon", 1e-5), channels: 1) }
        case "instance_norm": return one { g in
            var y = try g("x"); y = y.normalizedRows(from: 2, epsilon: g.number("epsilon", 1e-5))
            if let s = try g.maybe("gamma") { y = try y.binary(.mul, channels(s, y.rank)) }; if let s = try g.maybe("beta") { y = try y.binary(.add, channels(s, y.rank)) }; return y
        }
        case "layer_norm": return one { g in
            let x = try g("x"), e = g.number("epsilon", 1e-5), axes = g.ints("axes", Array(0..<x.rank)).map(x.axis).sorted(); var y: Tensor
            func wide(_ t: Tensor) throws -> Tensor { t.rank != axes.count ? t : try t.reshaped(x.shape.indices.map { axes.contains($0) ? x.shape[$0] : 1 }) }
            if axes == Array((x.rank - axes.count)..<x.rank) { y = x.normalizedRows(from: axes[0], epsilon: e) } else {
                let d = try x.binary(.sub, x.reduced(.mean, axes, keep: true)); y = try d.binary(.mul, d.unary(.square).reduced(.mean, axes, keep: true).unary(.linear, 1, e).unary(.rsqrt))
            }
            if let s = try g.maybe("gamma") { y = try y.binary(.mul, wide(s)) }; if let s = try g.maybe("beta") { y = try y.binary(.add, wide(s)) }; return y
        }
        case "l2_norm": return one { g in let x = try g("x"); return try x.binary(.div, x.reduced(.sumSquare, Array(max(0, x.rank - 3)..<x.rank), keep: true).unary(.linear, 1, g.number("epsilon", 1e-6)).unary(.sqrt)) }
        case "local_response_norm": return one { try $0("x").responses(size: $0.int("size", 1), alpha: $0.number("alpha", 1e-4), beta: $0.number("beta", 0.75), k: $0.number("k", 1), 1) }

        case "gru", "rnn": return { g in
            let back = g.text("direction", "forward") == "reverse", h = try g("initial_h"), n = h.shape[1]; var w = try g("weight_ih"), r = try g("weight_hh"), b = try g.maybe("bias"); let x = try g("x"), all: Tensor, last: Tensor
            if type == "rnn" { (all, last) = try Recurrent.plain(x, w: w, r: r, b: b, h: h, function(g.text("activation", "tanh")), reverse: back) } else {
                // The file has the reset gate, the new value and the update gate.
                func turn(_ t: Tensor) -> Tensor { t.picked(0, Array(2 * n..<3 * n) + Array(0..<n) + Array(n..<2 * n)) }
                w = turn(w); r = turn(r); b = b.map(turn)
                (all, last) = try Recurrent.gru(x, w: w, r: r, b: b, h: h, gate: function(g.text("recurrent_activation", "sigmoid")), new: function(g.text("activation", "tanh")), reverse: back, resetAfter: g.flag("reset_after"), more: g.maybe("input_bias").map(turn))
            }
            return [.numbers(try g.flag("output_sequence") ? all : last.reshaped([1] + last.shape)), .numbers(last)]
        }
        case "lstm": return { g in
            let way = g.text("direction", "forward"), both = way == "bidirectional", x = try g("x"), h = try g("initial_h"), c = try g("initial_c"), n = h.shape[1] / (both ? 2 : 1); var ys: [Tensor] = [], hs: [Tensor] = [], cs: [Tensor] = []
            for side in 0..<(both ? 2 : 1) {
                let end = side == 1 ? "_back" : "", peep = try g.maybe("peephole" + end).map { p in (0..<3).map { p.sliced(0, $0 * n, ($0 + 1) * n) } }, back = side == 1 || way == "reverse"
                let y = try Recurrent.lstm(x, w: g("weight_ih" + end), r: g("weight_hh" + end), b: g.maybe("bias" + end), peep: peep, h: h.sliced(1, side * n, (side + 1) * n), c: c.sliced(1, side * n, (side + 1) * n), gate: function(g.text("recurrent_activation", "sigmoid")), new: function(g.text("cell_activation", "tanh")), out: function(g.text("activation", "tanh")), clip: g.number("clip", 0), coupled: false, reverse: back)
                ys.append(try g.flag("output_sequence") ? y.all : y.h.reshaped([1] + y.h.shape)); hs.append(y.h); cs.append(y.c)
            }
            return [.numbers(try Tensor.concat(ys, 2)), .numbers(try Tensor.concat(hs, 1)), .numbers(try Tensor.concat(cs, 1))]
        }

        case "upsample_nearest_neighbor", "upsample_bilinear": return one { g in
            let x = try g("x"), h = Int((Float(x.shape[x.rank - 2]) * g.number("scale_factor_height", 1)).rounded(.down)), w = Int((Float(x.shape[x.rank - 1]) * g.number("scale_factor_width", 1)).rounded(.down))
            if type == "upsample_nearest_neighbor" { return x.repeated(h, w) }
            return x.resized(h, w, g.number("align_corners", 1) != 0 ? .strict : g.number("half_pixel_centers", 1) != 0 ? .unaligned : .upsample)
        }
        case "resize_nearest_neighbor": return one { try $0("x").repeated($0.int("target_size_height", 1), $0.int("target_size_width", 1)) }
        case "resize_bilinear": return one { try $0("x").resized($0.int("target_size_height", 1), $0.int("target_size_width", 1), sampling($0.text("sampling_mode", "DEFAULT"))) }
        case "resize": return one { g in
            let x = try g("x"), n = g.int("resized_dims", 2), to = Array(g.ints("shape").suffix(n)), from = Array(x.shape.suffix(n)), size = zip(to, from).map { $0 == 0 ? $1 : $0 }; guard n <= 2 else { throw broken("The network can't resize \(n) dimensions") }
            let flat = n == 1 ? try x.reshaped(x.shape.dropLast() + [1, from[0]]) : x, h = n == 1 ? 1 : size[0], w = size[n - 1], y = g.text("interpolation_mode", "LINEAR") == "NEAREST_NEIGHBOR" ? flat.repeated(h, w) : flat.resized(h, w, sampling(g.text("sampling_mode", "DEFAULT")))
            return n == 1 ? try y.reshaped(x.shape.dropLast() + [w]) : y
        }
        case "crop": return one { g in let x = try g("x"), h = g.ints("crop_height"), w = g.ints("crop_width"), r = x.rank; return x.sliced(r - 2, h[0], x.shape[r - 2] - h[1]).sliced(r - 1, w[0], x.shape[r - 1] - w[1]) }
        case "crop_resize": return one { g in
            let x = try g("x"), h = g.int("target_height", 1), w = g.int("target_width", 1), part = try g.flag("normalized_coordinates"), scale = g.number("spatial_scale", 1), order = g.text("box_coordinate_mode", "CORNERS_HEIGHT_FIRST"), how = sampling(g.text("sampling_mode", "DEFAULT")), other = g.number("pad_value", 0)
            func cut(_ boxes: Tensor) throws -> Tensor { try x.cropped(boxes, h, w, normalized: part, scale: scale, order: order, how, other: other) }
            if g.has("boxes") { let b = try g("boxes"), n = b.shape[0], i = try g.has("box_indices") ? g("box_indices") : Tensor(ints: Array(0..<n)); return try cut(Tensor.concat([i.reshaped([n, 1]), b.reshaped([n, 4])], 1)) }
            let roi = try g("roi"), n = roi.shape[0], five = roi.shape[2] == 5, b = try roi.reshaped([n, roi.shape[2]]); if five { let y = try cut(b); return try y.reshaped([n, 1] + y.shape.dropFirst()) }
            // Without a place, each box is cut out of every picture.
            let count = x.shape[0], all = try Tensor.concat((0..<n).flatMap { k in try (0..<count).map { try Tensor.concat([Tensor([1, 1], [Float($0)]), b.sliced(0, k, k + 1)], 1) } }, 0), y = try cut(all); return try y.reshaped([n, count] + y.shape.dropFirst())
        }
        case "resample", "affine": return one { g in
            let x = try g("x"), places: Tensor
            if type == "resample" { places = try g("coordinates") } else {
                let m = try g("transform_matrix"), h = g.int("output_height", 1), w = g.int("output_width", 1), b = x.shape[0]; places = Tensor([b, h, w, 2])
                for k in 0..<b { let a = m.p + (m.shape[0] == 1 ? 0 : k) * 6; for i in 0..<h { for j in 0..<w {
                    let v = w == 1 ? 0 : 2 * Float(j) / Float(w - 1) - 1, u = h == 1 ? 0 : 2 * Float(i) / Float(h - 1) - 1, q = places.p + ((k * h + i) * w + j) * 2; q[0] = a[0] * v + a[1] * u + a[2]; q[1] = a[3] * v + a[4] * u + a[5]
                } } }
            }
            return x.sampled(places, nearest: g.text("sampling_mode", "bilinear") == "nearest", edge: g.text("padding_mode", "constant"), other: g.number("padding_value", 0), units: g.text("coordinates_mode", "unnormalized"), corners: g.number("align_corners", 1) != 0)
        }

        case "reduce_argmax", "reduce_argmin": return one { try $0("x").reduced(type == "reduce_argmax" ? .argmax : .argmin, [$0.int("axis", -1)], keep: $0.flag("keep_dims")) }
        case "gather": return one { try $0("x").gathered($0("indices"), $0.int("axis", 0), batch: $0.int("batch_dims", 0)) }
        case "gather_nd": return one { try $0("x").gatheredND($0("indices"), batch: $0.int("batch_dims", 0)) }
        case "gather_along_axis": return one { try $0("x").gatheredAlong($0("indices"), $0.int("axis", 0)) }
        case "scatter": return one { try $0("data").scattered($0("indices"), $0("updates"), $0.int("axis", 0), $0.text("mode", "add")) }
        case "scatter_nd": return one { try $0("data").scatteredND($0("indices"), $0("updates"), $0.text("mode", "add")) }
        case "scatter_along_axis": return one { try $0("data").scatteredAlong($0("indices"), $0("updates"), $0.int("axis", 0), $0.text("mode", "add")) }
        case "band_part": return one { try $0("x").band($0.int("lower", -1), $0.int("upper", -1)) }
        case "cumsum": return one { try $0("x").cumulated($0.int("axis", 0), exclusive: $0.flag("exclusive"), reverse: $0.flag("reverse")) }
        case "fill": return one { g in Tensor(g.ints("shape"), try g.maybe("value")?.kind ?? .float, filled: g.number("value", 0)) }
        case "fill_like": return one { g in Tensor(try g("ref_tensor").shape, try g.maybe("value")?.kind ?? .float, filled: g.number("value", 0)) }
        case "non_zero": return one { try $0("x").nonZero }
        case "one_hot": return one { try $0("indices").oneHot($0.int("one_hot_vector_size", 1), $0.int("axis", -1), $0.number("on_value", 1), $0.number("off_value", 0)) }
        case "pad": return one { g in let way = g.text("mode", "constant"); return try g("x").padded(pairs(g.ints("pad")), way == "reflect" ? .reflect : way == "replicate" ? .replicate : .constant(g.number("constant_val", 0))) }
        case "range_1d": return one { g in let a = g.number("start", 0), b = g.number("end", 0), s = g.number("step", 1), n = max(0, Int(((b - a) / s).rounded(.up))); return Tensor([n], (0..<n).map { a + Float($0) * s }, try g("start").kind) }
        case "tile": return one { try $0("x").tiled($0.ints("reps")) }
        case "argsort": return one { try $0("x").sorted($0.int("axis", -1), down: !$0.flag("ascending")).places }
        case "topk": return { g in let y = try g("x").sorted(g.int("axis", -1), down: !g.flag("ascending"), first: g.int("k", 1)); return [.numbers(y.values), .numbers(y.places)] }
        case "non_maximum_suppression": return { g in
            let y = Tensor.best(try g("boxes"), try g("scores"), overlap: g.number("iou_threshold", 0), score: g.number("score_threshold", -.infinity), most: g.int("max_boxes", 0), perClass: try g.flag("per_class_suppression"))
            return [.numbers(y.boxes), .numbers(y.scores), .numbers(y.places), .numbers(y.counts)]
        }
        case "random_uniform": return one { g in let low = g.number("low", 0), high = g.number("high", 1); return Tensor.random(g.ints("shape"), seed: g.int("seed", -1)) { low + $0() * (high - low) } }
        case "random_normal": return one { g in let mean = g.number("mean", 0), spread = g.number("stddev", 1); return Tensor.random(g.ints("shape"), seed: g.int("seed", -1)) { Tensor.normal($0, mean, spread) } }
        case "random_bernoulli": return one { g in let p = g.number("prob", 0.5); return Tensor.random(g.ints("shape"), seed: g.int("seed", -1)) { $0() < p ? 1 : 0 } }
        case "random_categorical": return one { g in let x = try g("x"); return try (g.text("mode", "logits") == "logits" ? x : x.unary(.log, 1e-10)).drawn(g.int("size", 1), seed: g.int("seed", -1)) }

        case "flatten2d": return one { g in let x = try g("x"), a = x.axis(g.int("axis", 1)); return try x.reshaped([x.shape[..<a].reduce(1, *), x.shape[a...].reduce(1, *)]) }
        case "shape": return one { Tensor(ints: try $0("x").shape) }
        case "concat": return one { g in
            let all = g.tensors("values"), a = g.int("axis", 0), y = try Tensor.concat(all, a); guard try g.flag("interleave"), let first = all.first else { return y }
            let n = first.shape[first.axis(a)]; return y.picked(first.axis(a), (0..<n * all.count).map { $0 % all.count * n + $0 / all.count })
        }
        case "stack": return one { g in let all = g.tensors("values"), a = g.int("axis", 0); return try Tensor.concat(all.map { try $0.expanded([a]) }, a) }
        case "split": return { g in let x = try g("x"), a = g.int("axis", 0), n = g.int("num_splits", 1); return try x.split(a, g.ints("split_sizes", [Int](repeating: x.shape[x.axis(a)] / max(n, 1), count: n))).map { .numbers($0) } }
        case "depth_to_space": return one { try $0("x").depthToSpace($0.int("block_size", 1)) }
        case "pixel_shuffle": return one { try $0("x").depthToSpace($0.int("upscale_factor", 1), pixels: true) }
        case "space_to_depth": return one { try $0("x").spaceToDepth($0.int("block_size", 1)) }
        case "pixel_unshuffle": return one { try $0("x").spaceToDepth($0.int("downscale_factor", 1), pixels: true) }
        case "space_to_batch": return one { g in
            let b = g.ints("block_shape"), x = try g("x").padded(pairs(g.ints("paddings")), .constant(0)), s = x.shape; return try x.reshaped([s[0], s[1], s[2] / b[0], b[0], s[3] / b[1], b[1]]).transposed([3, 5, 0, 1, 2, 4]).reshaped([s[0] * b[0] * b[1], s[1], s[2] / b[0], s[3] / b[1]])
        }
        case "batch_to_space": return one { g in
            let b = g.ints("block_shape"), c = g.ints("crops"), x = try g("x"), s = x.shape, n = s[0] / b[0] / b[1], h = s[2] * b[0], w = s[3] * b[1]
            return try x.reshaped([b[0], b[1], n, s[1], s[2], s[3]]).transposed([2, 3, 4, 0, 5, 1]).reshaped([n, s[1], h, w]).sliced(2, c[0], h - c[1]).sliced(3, c[2], w - c[3])
        }
        case "expand_dims": return one { try $0("x").expanded($0.ints("axes")) }
        case "squeeze": return one { try $0("x").squeezed($0.has("axes") ? $0.ints("axes") : nil) }
        case "reshape": return one { g in let x = try g("x"); return try x.fitted(g.ints("shape").enumerated().map { $0.element == 0 && $0.offset < x.rank && x.count > 0 ? x.shape[$0.offset] : $0.element }) }
        case "reshape_like": return one { g in
            let all = g.tensors("ref_tensors"), from = g.ints("begins"), to = g.ints("ends"), open = g.flags("end_masks"); return try g("x").reshaped(all.indices.flatMap { i in Array(all[i].shape[from[i]..<(open[i] ? all[i].rank : to[i] < 0 ? to[i] + all[i].rank : to[i])]) })
        }
        case "reverse": return one { g in let x = try g("x"); return g.ints("axes", Array(0..<x.rank)).reduce(x) { $0.reversed($0.axis($1)) } }
        case "reverse_sequence": return one { try $0("x").reversed(each: $0("lengths"), $0.int("seq_axis", 0), batch: $0.int("batch_axis", 0)) }
        case "slice_by_index": return one { g in try g("x").cut(begin: g.ints("begin"), end: g.ints("end"), steps: g.ints("stride"), beginFree: g.flags("begin_mask"), endFree: g.flags("end_mask"), squeezed: g.flags("squeeze_mask")) }
        case "slice_by_size": return one { g in
            let begin = g.ints("begin"), size = g.ints("size"); var x = try g("x"); for a in begin.indices { let from = begin[a] < 0 ? begin[a] + x.shape[a] : begin[a]; if from != 0 || size[a] != -1 { x = x.sliced(a, from, size[a] == -1 ? x.shape[a] : from + size[a]) } }; return x
        }
        case "slice_update": return one { g in
            try g("x").replacing(g("update"), begin: g.ints("begin"), end: g.ints("end"), steps: g.ints("stride"), beginFree: g.flags("begin_mask"), endFree: g.flags("end_mask"), squeezed: g.flags("squeeze_mask"))
        }
        case "transpose": return one { try $0("x").transposed($0.ints("perm")) }
        case "sliding_windows": return one { try $0("x").windows($0.int("axis", 0), $0.int("size", 1), $0.int("stride", 1)) }
        default: throw MLModelError(.generic, "Core ML on Linux doesn't know the operation \(type)")
        }
    }
}

extension Tensor {
    /// Sums over the letters that only the inputs have, as "nkctv,kvw->nctw" says.
    static func einsum(_ a: Tensor, _ b: Tensor, _ rule: String) throws -> Tensor {
        let parts = rule.filter { $0 != " " }.components(separatedBy: "->"), sides = parts[0].split(separator: ",").map(Array.init)
        guard parts.count == 2, sides.count == 2, sides[0].count == a.rank, sides[1].count == b.rank else { throw broken("The network can't follow \(rule)") }
        let to = Array(parts[1]); var (la, lb) = (sides[0], sides[1]), a = a, b = b
        // Letters of one side only, which the result doesn't have, are summed first.
        func lone(_ t: inout Tensor, _ own: inout [Character], _ other: [Character]) throws { let gone = own.indices.filter { !other.contains(own[$0]) && !to.contains(own[$0]) }; if !gone.isEmpty { t = try t.reduced(.sum, gone, keep: false); own = own.indices.filter { !gone.contains($0) }.map { own[$0] } } }
        try lone(&a, &la, lb); try lone(&b, &lb, la)
        let batch = la.filter { lb.contains($0) && to.contains($0) }, shared = la.filter { lb.contains($0) && !to.contains($0) }, left = la.filter { !lb.contains($0) }, right = lb.filter { !la.contains($0) }
        func size(_ c: Character) -> Int { la.firstIndex(of: c).map { a.shape[$0] } ?? b.shape[lb.firstIndex(of: c)!] }
        func product(_ all: [Character]) -> Int { all.reduce(1) { $0 * size($1) } }
        let x = try a.transposed((batch + left + shared).map { la.firstIndex(of: $0)! }).reshaped(batch.map(size) + [product(left), product(shared)])
        let y = try b.transposed((batch + shared + right).map { lb.firstIndex(of: $0)! }).reshaped(batch.map(size) + [product(shared), product(right)])
        let now = batch + left + right; return try x.matmul(y).reshaped(now.map(size)).transposed(to.map { now.firstIndex(of: $0)! })
    }
    /// A class for each row, drawn by how likely the last dimension says they are (as logarithms)
    func drawn(_ n: Int, heat: Float = 1, seed: Int) throws -> Tensor {
        let c = shape[rank - 1], share = try unary(.linear, 1 / heat, 0).softmax(-1); var row = 0
        return Tensor.random(shape.dropLast() + [n], seed: seed) { one in let r = row / n * c; row += 1; var left = one(), i = 0; while i < c - 1, left >= share.p[r + i] { left -= share.p[r + i]; i += 1 }; return Float(i) }
    }
    /// Turns the first numbers around, as many as `each` says for every place of the batch.
    func reversed(each: Tensor, _ s: Int, batch b: Int) throws -> Tensor {
        let b = axis(b), s = axis(s), all = try split(b, [Int](repeating: 1, count: shape[b]))
        return try Tensor.concat(all.enumerated().map { i, t in let n = Tensor.whole(each.p[i]); return t.picked(s, (0..<t.shape[s]).map { $0 < n ? n - 1 - $0 : $0 }) }, b)
    }
    /// Pixels at any places: `places` is [pictures, height, width, 2] with x before y.
    func sampled(_ places: Tensor, nearest: Bool, edge: String, other: Float, units: String, corners: Bool) -> Tensor {
        let (n, c, h, w) = (shape[0], shape[1], shape[2], shape[3]), H = places.shape[1], W = places.shape[2], out = Tensor([n, c, H, W])
        func pixel(_ v: Float, _ size: Int) -> Float {
            let s = Float(size)
            switch units {
            case "normalized_minus_one_to_one": return corners ? (v + 1) / 2 * (s - 1) : ((v + 1) * s - 1) / 2
            case "normalized_zero_to_one": return corners ? v * (s - 1) : v * s - 0.5
            default: return v
            }
        }
        /// The place that stands for one outside, or nil
        func inside(_ i: Int, _ size: Int) -> Int? {
            if i >= 0, i < size { return i }
            switch edge {
            case "constant": return nil
            case "reflection": let round = Swift.max(1, 2 * size - 2), m = (i % round + round) % round; return m < size ? m : round - m
            case "symmetric": let m = (i % (2 * size) + 2 * size) % (2 * size); return m < size ? m : 2 * size - 1 - m
            default: return i < 0 ? 0 : size - 1
            }
        }
        for k in 0..<n { for i in 0..<H * W {
            let q = places.p + (k * H * W + i) * 2, x = Swift.min(1e6, Swift.max(-1e6, pixel(q[0], w))), y = Swift.min(1e6, Swift.max(-1e6, pixel(q[1], h)))
            func at(_ channel: Int, _ y: Int, _ x: Int) -> Float { guard let y = inside(y, h), let x = inside(x, w) else { return other }; return p[((k * c + channel) * h + y) * w + x] }
            let x0 = Int(x.rounded(.down)), y0 = Int(y.rounded(.down)), fx = x - Float(x0), fy = y - Float(y0)
            for channel in 0..<c {
                let v: Float
                if nearest { v = at(channel, Int(y.rounded(.toNearestOrEven)), Int(x.rounded(.toNearestOrEven))) } else {
                    let top = at(channel, y0, x0) * (1 - fx) + (fx == 0 ? 0 : at(channel, y0, x0 + 1) * fx), low = fy == 0 ? 0 : at(channel, y0 + 1, x0) * (1 - fx) + (fx == 0 ? 0 : at(channel, y0 + 1, x0 + 1) * fx); v = top * (1 - fy) + low * fy
                }
                out.p[((k * c + channel) * H * W) + i] = v
            }
        } }
        return out
    }
}
