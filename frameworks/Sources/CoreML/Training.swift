import Foundation

// Training on the device: an app gives examples, and MLUpdateTask changes the parts of a model that its author allowed to change. Those
// are the samples of a nearest neighbor classifier, or the weights of the last fully connected and convolution layers of a network.

/// Changes one field of a protocol buffer and leaves everything else as it was.
enum Patch {
    static func varint(_ v: Int) -> [UInt8] { var v = UInt64(bitPattern: Int64(v)), out: [UInt8] = []; repeat { out.append(UInt8(v & 127) | (v > 127 ? 128 : 0)); v >>= 7 } while v > 0; return out }
    static func run(_ field: Int, _ data: [UInt8]) -> [UInt8] { varint(field << 3 | 2) + varint(data.count) + data }
    static func floats(_ field: Int, _ all: UnsafeBufferPointer<Float>) -> [UInt8] { run(field, [UInt8](UnsafeRawBufferPointer(all))) }
    /// `make` gets the field of that number, the one at `index` if there are several, and gives the new one. A field that isn't there is added.
    static func change(_ data: ArraySlice<UInt8>, _ field: Int, _ index: Int = 0, _ make: (ArraySlice<UInt8>) throws -> [UInt8]) throws -> [UInt8] {
        var rest = data, seen = 0
        while !rest.isEmpty {
            let start = rest.startIndex, tag = try Message.varint(&rest)
            switch tag & 7 {
            case 0: _ = try Message.varint(&rest)
            case 1: _ = try Message.fixed(&rest, 8)
            case 5: _ = try Message.fixed(&rest, 4)
            case 2:
                let count = Int(truncatingIfNeeded: try Message.varint(&rest)); guard count >= 0, count <= rest.count else { throw MLModelError(.io, "The model file is broken") }
                if Int(tag >> 3) == field { if seen == index { return try Array(data[data.startIndex..<start]) + run(field, make(rest.prefix(count))) + Array(rest.dropFirst(count)) }; seen += 1 }
                rest = rest.dropFirst(count)
            default: throw MLModelError(.io, "The model file is broken")
            }
        }
        return try Array(data) + run(field, make([]))
    }
    static func change(_ data: ArraySlice<UInt8>, path: ArraySlice<(Int, Int)>, _ make: (ArraySlice<UInt8>) throws -> [UInt8]) throws -> [UInt8] {
        guard let (field, index) = path.first else { return try make(data) }
        return try change(data, field, index) { try change($0, path: path.dropFirst(), make) }
    }
}

private func refused(_ text: String) -> MLModelError { MLModelError(.update, text) }

/// What the app or the file says about the training
struct TrainingRules {
    var all: [MLParameterKey: Any]
    func value(_ key: MLParameterKey) -> Any? { all[key] ?? all.first { $0.key.name == key.name }?.value }
    func double(_ key: MLParameterKey, _ other: Double) -> Double { (value(key) as? NSNumber)?.doubleValue ?? (value(key) as? any BinaryFloatingPoint).map { Double("\($0)") ?? other } ?? (value(key) as? Int).map(Double.init) ?? other }
    func int(_ key: MLParameterKey, _ other: Int) -> Int { let v = double(key, Double(other)); return v.isFinite ? Int(v) : other }
    func flag(_ key: MLParameterKey, _ other: Bool) -> Bool { value(key) as? Bool ?? (value(key) as? NSNumber)?.boolValue ?? other }
}

/// What can be set for a model, with the values that the file has
func parameterDescriptions(_ model: Message) throws -> [MLParameterDescription] {
    func whole(_ key: MLParameterKey, _ m: Message) throws -> MLParameterDescription {
        let out = MLParameterDescription(); out.key = key; out.defaultValue = m.int(1); let rule = MLNumericConstraint()
        if m.has(10) { let r = try m.message(10); rule.minNumber = NSNumber(value: r.int(1)); rule.maxNumber = NSNumber(value: r.int(2)) }
        if m.has(11) { let set = try m.message(11).ints(1); rule.enumeratedNumbers = Set(set.map { NSNumber(value: $0) }); rule.minNumber = NSNumber(value: set.min() ?? 0); rule.maxNumber = NSNumber(value: set.max() ?? 0) }
        if m.has(10) || m.has(11) { out.numericConstraint = rule }; return out
    }
    func real(_ key: MLParameterKey, _ m: Message) throws -> MLParameterDescription {
        let out = MLParameterDescription(); out.key = key; out.defaultValue = m.double(1)
        if m.has(10) { let r = try m.message(10), rule = MLNumericConstraint(); rule.minNumber = NSNumber(value: r.double(1)); rule.maxNumber = NSNumber(value: r.double(2)); out.numericConstraint = rule }; return out
    }
    let m = try last(of: model).0
    if m.has(404) { return [try whole(.numberOfNeighbors, m.message(404).message(3))] }
    guard let field = [303, 403, 500].first(where: m.has), case let u = try m.message(field).message(10), u.has(2) else { return [] }
    var out = [try whole(.epochs, u.message(3))]; let optimizer = try u.message(2), isAdam = optimizer.has(11), o = try optimizer.message(isAdam ? 11 : 10)
    out.append(try real(.learningRate, o.message(1))); out.append(try whole(.miniBatchSize, o.message(2)))
    if isAdam { out += [try real(.beta1, o.message(3)), try real(.beta2, o.message(4)), try real(.eps, o.message(5))] } else { out.append(try real(.momentum, o.message(3))) }
    if u.has(10) { let d = MLParameterDescription(); d.key = .shuffle; d.defaultValue = try u.message(10).int(1) != 0; out.append(d) }
    if u.has(20) { out.append(try whole(.seed, u.message(20))) }
    return out
}
/// The model inside of a pipeline that is trained, which is the last one, and the way to it
private func last(of model: Message) throws -> (Message, [(Int, Int)]) {
    guard let field = [200, 201, 202].first(where: model.has) else { return (model, []) }
    let pipeline = try field == 202 ? model.message(field) : model.message(field).message(1), all = try pipeline.messages(1); guard let end = all.last else { return (model, []) }
    let (found, path) = try last(of: end); return (found, (field == 202 ? [(field, 0)] : [(field, 0), (1, 0)]) + [(1, all.count - 1)] + path)
}

/// Sets what an app's MLModelConfiguration says about a model, such as how many neighbors are asked.
func applied(_ parameters: [MLParameterKey: Any], to bytes: [UInt8]) throws -> [UInt8] {
    let rules = TrainingRules(all: parameters); guard rules.value(.numberOfNeighbors) != nil else { return bytes }
    let (m, path) = try last(of: Message(bytes[...])); guard m.has(404) else { return bytes }
    let n = rules.int(.numberOfNeighbors, 1); guard n > 0 else { throw MLModelError(.parameters, "A model can't ask \(n) neighbors") }
    return try Patch.change(bytes[...], path: (path + [(404, 0), (3, 0)])[...]) { old in
        // The number is field 1, which is not a run of bytes: it goes in front of the rules for it.
        let m = try Message(old); return [8] + Patch.varint(n) + (m.bytes[10]?.first.map { Patch.run(10, Array($0)) } ?? []) + (m.bytes[11]?.first.map { Patch.run(11, Array($0)) } ?? [])
    }
}

/// One training of one model. `step` is called after each event.
final class Trainer {
    private(set) var bytes: [UInt8]
    private let path: [(Int, Int)], weights: Weights
    private var examples: [Runner.Values] = []
    private let model: Message, inner: Runner

    init(_ bytes: [UInt8], weights: @escaping Weights, _ data: any MLBatchProvider) throws {
        let whole = try Message(bytes[...]); guard whole.int(10) != 0 else { throw refused("The model is not one that can be updated") }
        self.bytes = bytes; self.weights = weights; (model, path) = try last(of: whole)
        guard data.count > 0 else { throw refused("There is nothing to learn from") }
        inner = try Runner(model, weights: weights, function: nil)
        let runner = try Runner(whole, weights: weights, function: nil), before = path.isEmpty ? [] : try Self.steps(whole).dropLast().map { try Runner($0, weights: weights, function: nil) }
        let names = try whole.message(2).messages(50).map { $0.text(1) }, wanted = Set(names + runner.inputs.map(\.name) + [runner.predicted])
        for i in 0..<data.count {
            let given = data.features(at: i); var all: Runner.Values = [:]
            for name in wanted { all[name] = given.featureValue(for: name) }
            for name in names where all[name] == nil { throw MLModelError(.featureType, "Example \(i) has no \(name)") }
            for step in before { all.merge(try step(all.filter { pair in step.inputs.contains { $0.name == pair.key } })) { $1 } }
            examples.append(all)
        }
    }
    private static func steps(_ m: Message) throws -> [Message] {
        guard let field = [200, 201, 202].first(where: m.has) else { return [m] }; return try (field == 202 ? m.message(field) : m.message(field).message(1)).messages(1).flatMap(steps)
    }

    struct Progress { var event: MLUpdateProgressEvent = [], loss: Double?, epoch: Int?, batch: Int? }
    /// `rules` can be changed by the app on the way. `step` says whether to go on.
    func run(_ rules: () -> TrainingRules, _ step: (Progress) -> Bool) throws -> Progress {
        if model.has(404) { guard step(Progress(event: .trainingBegin)) else { return Progress() }; try addSamples(); return Progress() }
        guard let field = [303, 403, 500].first(where: model.has) else { throw refused("Core ML on Linux trains networks and nearest neighbors only") }
        let body = try model.message(field), network = try Learner(body, inner), update = try body.message(10), optimizer = try update.message(2), isAdam = optimizer.has(11)
        guard let lossLayer = try update.messages(1).first else { throw refused("The model doesn't say what a mistake is") }
        let isEntropy = lossLayer.has(10), loss = try lossLayer.message(isEntropy ? 10 : 11), source = loss.text(1), target = loss.text(2)
        let keys = field == 403 ? try Runner.Classes(body).keys : []
        // What the untrained layers make of each example stays the same, so it is worked out once.
        let ready = try examples.map { values -> (Network.Blobs, Tensor) in
            guard let v = values[target] ?? values[inner.predicted] ?? values.first(where: { pair in !inner.inputs.contains { $0.name == pair.key } })?.value else { throw MLModelError(.featureType, "An example has no \(target)") }
            let goal: Tensor
            if isEntropy {
                if let a = v.multiArrayValue { goal = Tensor(ints: a.count == 1 ? [Tensor.whole(a.tensor.p[0])] : [a.tensor.values.indices.max { a.tensor.p[$0] < a.tensor.p[$1] } ?? 0]) } else {
                    let key: AnyHashable = v.type == .string ? v.stringValue : Int64(v.int64Value)
                    guard let i = keys.isEmpty ? Int(v.int64Value) : keys.firstIndex(of: key) else { throw refused("The model has no class \(key.base)") }; goal = Tensor(ints: [i])
                }
            } else { goal = v.multiArrayValue?.tensor ?? Tensor([1], filled: Float(v.type == .int64 ? Double(v.int64Value) : v.doubleValue)) }
            return (try network.prepared(values), goal)
        }
        guard step(Progress(event: .trainingBegin)) else { return Progress() }
        var order = Array(ready.indices), done = Progress(), epoch = 0, chance = Chance(UInt64(bitPattern: Int64(rules().int(.seed, Int.random(in: 0..<Int(Int32.max)))))), turn = 0
        while epoch < max(rules().int(.epochs, 1), 0) {
            if rules().flag(.shuffle, false) { order.shuffle(using: &chance) }
            var at = 0, batch = 0, total = 0.0
            while at < order.count {
                let r = rules(), end = min(order.count, at + max(r.int(.miniBatchSize, order.count), 1)); var sum = 0.0
                for i in order[at..<end] { sum += try network.learn(ready[i].0, source, ready[i].1, isEntropy: isEntropy) }
                turn += 1; total += sum
                network.step(1 / Float(end - at), isAdam ? .adam(rate: r.double(.learningRate, 0.001), r.double(.beta1, 0.9), r.double(.beta2, 0.999), eps: r.double(.eps, 1e-8), turn: turn) : .sgd(rate: r.double(.learningRate, 0.01), momentum: r.double(.momentum, 0)))
                done = Progress(event: .miniBatchEnd, loss: sum / Double(end - at), epoch: epoch, batch: batch); pending = { [self] in try write(network, field) }
                guard step(done) else { return done }; at = end; batch += 1
            }
            done = Progress(event: .epochEnd, loss: total / Double(order.count), epoch: epoch, batch: max(batch - 1, 0)); guard step(done) else { return done }; epoch += 1
        }
        return done
    }
    private var pending: (() throws -> Void)?
    /// The model file with everything learned so far
    func finished() throws -> [UInt8] { if let pending { self.pending = nil; try pending() }; return bytes }

    private func addSamples() throws {
        let m = try model.message(404), isText = m.has(100) || !m.has(101), size = try m.message(1).int(1), from = inner.inputs.first?.name ?? "", to = inner.predicted.isEmpty ? inner.outputs.first?.name ?? "" : inner.predicted
        var samples: [UInt8] = [], labels: [UInt8] = []
        for e in examples {
            guard let x = e[from] else { throw Runner.missing(from) }
            guard let label = e[to] ?? e.first(where: { pair in pair.key != from && (pair.value.type == .string || pair.value.type == .int64) })?.value else { throw Runner.missing(to) }
            let row = try Runner.numbers(x).map(Float.init); guard size == 0 || row.count == size else { throw MLModelError(.featureType, "\(from) has \(row.count) numbers, not \(size)") }
            samples += row.withUnsafeBufferPointer { Patch.run(2, Patch.floats(1, $0)) }
            guard (label.type == .string) == isText else { throw MLModelError(.featureType, "The labels of the model are \(isText ? "texts" : "whole numbers")") }
            labels += isText ? Patch.run(1, Array(label.stringValue.utf8)) : Patch.run(1, Patch.varint(Int(label.int64Value)))
        }
        bytes = try Patch.change(bytes[...], path: (path + [(404, 0)])[...]) { old in
            let more = try Patch.change(old, 1) { Array($0) + samples }; return try Patch.change(more[...], isText ? 100 : 101) { Array($0) + labels }
        }
    }
    private func write(_ network: Learner, _ field: Int) throws {
        for (i, w, b) in network.learned {
            let (kind, at, more) = network.places(i)
            func put(_ field2: Int, _ t: Tensor) throws { bytes = try Patch.change(bytes[...], path: (path + [(field, 0), (1, i), (kind, 0), (field2, 0)])[...]) { old in
                try Patch.floats(1, t.values) + (Message(old).int(50) != 0 ? Patch.varint(50 << 3) + [1] : [])
            } }
            try put(at, w); if let b { try put(more, b) }
        }
    }
}

/// Numbers that come in the same order for the same seed
private struct Chance: RandomNumberGenerator {
    private var state: UInt64; init(_ seed: UInt64) { state = seed }
    mutating func next() -> UInt64 { state &+= 0x9E37_79B9_7F4A_7C15; var z = state; z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9; z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB; return z ^ (z >> 31) }
}

/// A network whose last layers learn
private final class Learner {
    enum Way { case sgd(rate: Double, momentum: Double), adam(rate: Double, _ b1: Double, _ b2: Double, eps: Double, turn: Int) }
    private final class Node {
        let name: String, kind: Int, p: Message, inputs: [String], outputs: [String], learns: Bool, run: ([Tensor]) throws -> [Tensor]
        var w: Tensor?, b: Tensor?, slopes: [Tensor] = [], speeds: [Tensor] = [], squares: [Tensor] = []
        init(_ layer: Message, isLegacy: Bool) throws {
            name = layer.text(1); inputs = layer.texts(2); outputs = layer.texts(3)
            guard let kind = layer.bytes.keys.first(where: { $0 >= 100 }), let run = try Network.layer(kind, layer.message(kind), layer.texts(3).count, isLegacy) else { throw refused("Core ML on Linux can't train a network with the layer \(layer.text(1))") }
            self.kind = kind; p = try layer.message(kind); self.run = run; learns = layer.int(10) != 0 && (kind == 140 || kind == 100 && p.int(60) == 0)
            guard learns else { if layer.int(10) != 0 { throw refused("The layer \(name) is of a kind that can't be trained") }; return }
            if kind == 140 { let n = p.int(1), out = p.int(2); w = try Network.weights(p.message(20), [out, n]); if p.int(10) != 0 { b = try Network.weights(p.message(21), [out]) } } else {
                let out = p.int(1), k = try p.ints(20); w = try Network.weights(p.message(90), [out, p.int(2)] + (k.isEmpty ? [3, 3] : k)); if p.int(70) != 0 { b = try Network.weights(p.message(91), [out]) }
            }
            let all = [w!] + (b.map { [$0] } ?? [])
            slopes = all.map { Tensor($0.shape, filled: 0) }; speeds = all.map { Tensor($0.shape, filled: 0) }; squares = all.map { Tensor($0.shape, filled: 0) }
        }
    }
    private let nodes: [Node], first: Int, network: Network, runner: Runner

    init(_ m: Message, _ runner: Runner) throws {
        network = try Network(m, keeping: []); self.runner = runner; let legacy = network.isLegacy; nodes = try m.messages(1).map { try Node($0, isLegacy: legacy) }
        guard let first = nodes.firstIndex(where: \.learns) else { throw refused("No layer of the model can be updated") }; self.first = first
    }
    var learned: [(Int, Tensor, Tensor?)] { nodes.indices.compactMap { i in nodes[i].learns ? (i, nodes[i].w!, nodes[i].b) : nil } }
    /// The field of the layer's kind, and those of its weights and its bias
    func places(_ i: Int) -> (Int, Int, Int) { nodes[i].kind == 140 ? (140, 20, 21) : (100, 90, 91) }

    /// Everything that the layers from the first one that learns need
    func prepared(_ values: Runner.Values) throws -> Network.Blobs {
        var blobs = try Runner.blobs(values, runner.inputs, network)
        for n in nodes[..<first] { for (name, y) in zip(n.outputs, try n.run(given(n, blobs))) { blobs[name] = y } }
        let wanted = Set(nodes[first...].flatMap(\.inputs)); return blobs.filter { wanted.contains($0.key) }
    }
    private func given(_ n: Node, _ blobs: Network.Blobs) throws -> [Tensor] { try n.inputs.map { guard let x = blobs[$0] else { throw broken("Nothing makes \($0), which the layer \(n.name) needs") }; return x } }

    /// Runs one example, says how wrong it is, and notes which way each weight should go.
    func learn(_ ready: Network.Blobs, _ source: String, _ goal: Tensor, isEntropy: Bool) throws -> Double {
        var blobs = ready
        for n in nodes[first...] {
            let x = try given(n, blobs)
            if n.learns { blobs[n.outputs[0]] = try n.kind == 140 ? flat(x[0], n).matmul(n.w!, turnOther: true).plus(n.b) .reshaped(shape(after: x[0], n)) : slid(x[0], n) } else { for (name, y) in zip(n.outputs, try n.run(x)) { blobs[name] = y } }
        }
        guard let y = blobs[source] else { throw refused("Nothing makes \(source), which the mistakes are measured with") }
        var slopes: [String: Tensor] = [:], loss = 0.0, end = nodes.count
        if isEntropy {
            let i = goal.ints[0]; guard i >= 0, i < y.count else { throw refused("The model has no class \(i)") }; loss = -log(max(Double(y.p[i]), 1e-12)); var g = Tensor(y.shape, filled: 0)
            if let s = nodes.lastIndex(where: { $0.outputs.contains(source) }), nodes[s].kind == 175 {
                // Both steps at once, which stays exact when a share is next to nothing
                g = Tensor(y.shape); for j in 0..<y.count { g.p[j] = y.p[j] - (j == i ? 1 : 0) }; slopes[nodes[s].inputs[0]] = g; end = s
            } else { g.p[i] = -1 / max(y.p[i], 1e-12); slopes[source] = g }
        } else {
            guard goal.count == y.count else { throw refused("An example has \(goal.count) numbers for \(y.count) results") }
            let g = Tensor(y.shape), n = Float(y.count); for j in 0..<y.count { let d = y.p[j] - goal.p[j]; loss += Double(d * d / n); g.p[j] = 2 * d / n }; slopes[source] = g
        }
        for i in stride(from: end - 1, through: first, by: -1) {
            let n = nodes[i]; guard let g = slopes.removeValue(forKey: n.outputs[0]) else { continue }
            let x = try given(n, blobs); for (name, d) in zip(n.inputs, try back(n, x, blobs[n.outputs[0]]!, g, isFirst: i == first)) { slopes[name] = try slopes[name].map { try $0.binary(.add, d) } ?? d }
        }
        return loss
    }

    private func flat(_ x: Tensor, _ n: Node) throws -> Tensor { let size = n.w!.shape[1]; return try x.reshaped([x.count / max(size, 1), size]) }
    private func shape(after x: Tensor, _ n: Node) -> [Int] {
        let out = n.w!.shape[0], isPicture = x.rank >= 3 && x.shape[x.rank - 1] == 1 && x.shape[x.rank - 2] == 1 && x.shape[x.rank - 3] == n.w!.shape[1]; return isPicture ? Array(x.shape.dropLast(3)) + [out, 1, 1] : Array(x.shape.dropLast()) + [out]
    }
    private func window(_ n: Node, _ image: [Int], _ k: [Int], _ strides: Int, _ valid: Int, _ same: Int, dilation: [Int]) throws -> (stride: [Int], room: [(Int, Int)]) {
        let s = try n.p.ints(strides), stride = s.isEmpty ? [1, 1] : s; if n.p.has(same) { return (stride, Tensor.same(image, k, stride, dilation, startHeavy: try n.p.message(same).int(1) == 1)) }
        let room = try n.p.message(valid).message(1).messages(10).map { ($0.int(1), $0.int(2)) }; return (stride, room.count == 2 ? room : [(0, 0), (0, 0)])
    }
    private func sliding(_ x: Tensor, _ n: Node) throws -> (k: [Int], stride: [Int], dilation: [Int], groups: Int, room: [(Int, Int)]) {
        let k = Array(n.w!.shape.suffix(2)), d = try n.p.ints(40), dilation = d.isEmpty ? [1, 1] : d, (stride, room) = try window(n, Array(x.shape.suffix(2)), k, 30, 50, 51, dilation: dilation); return (k, stride, dilation, max(n.p.int(10), 1), room)
    }
    private func slid(_ x: Tensor, _ n: Node) throws -> Tensor { let s = try sliding(x, n); return try x.convolved(n.w!, bias: n.b, stride: s.stride, dilation: s.dilation, groups: s.groups, room: s.room) }

    /// From how the mistake changes with the result of a layer to how it changes with what the layer got
    private func back(_ n: Node, _ x: [Tensor], _ y: Tensor, _ g: Tensor, isFirst: Bool) throws -> [Tensor] {
        let x0 = x[0]
        func each(_ f: (Float, Float) -> Float) -> [Tensor] { let d = Tensor(x0.shape); for i in 0..<x0.count { d.p[i] = g.p[i] * f(x0.p[i], y.p[i]) }; return [d] }
        switch n.kind {
        case 140:
            let out = n.w!.shape[0], rows = try g.reshaped([g.count / out, out]), from = try flat(x0, n)
            if n.learns { add(try rows.matmul(from, turn: true), to: n.slopes[0]); if n.b != nil { for r in 0..<rows.shape[0] { for o in 0..<out { n.slopes[1].p[o] += rows.p[r * out + o] } } } }
            return isFirst ? [] : [try rows.matmul(n.w!).reshaped(x0.shape)]
        case 100 where n.learns:
            let s = try sliding(x0, n), w = n.w!, slope = n.slopes[0], (oc, ic) = (w.shape[0], w.shape[1]), (h, wide) = (x0.shape[x0.rank - 2], x0.shape[x0.rank - 1]), (oh, ow) = (g.shape[g.rank - 2], g.shape[g.rank - 1]), channels = ic * s.groups
            for picture in 0..<x0.count / (channels * h * wide) {
                nonisolated(unsafe) let from = x0.p + picture * channels * h * wide, to = g.p + picture * oc * oh * ow, n = n
                DispatchQueue.concurrentPerform(iterations: oc) { o in
                    let group = o / (oc / s.groups), row = to + o * oh * ow
                    if n.b != nil { var sum: Float = 0; for i in 0..<oh * ow { sum += row[i] }; n.slopes[1].p[o] += sum }
                    for i in 0..<ic { let plane = from + (group * ic + i) * h * wide; for kh in 0..<s.k[0] { for kw in 0..<s.k[1] {
                        var sum: Float = 0; let down = kh * s.dilation[0] - s.room[0].0, across = kw * s.dilation[1] - s.room[1].0
                        for r in 0..<oh { let iy = r * s.stride[0] + down; if iy < 0 || iy >= h { continue }; for c in 0..<ow { let ix = c * s.stride[1] + across; if ix >= 0 && ix < wide { sum += row[r * ow + c] * plane[iy * wide + ix] } } }
                        slope.p[((o * ic + i) * s.k[0] + kh) * s.k[1] + kw] += sum
                    } } }
                }
            }
            return isFirst ? [] : [try g.deconvolved(w, bias: nil, stride: s.stride, dilation: s.dilation, groups: s.groups, room: s.room, out: [h, wide])]
        case 120:
            let (h, w) = (x0.shape[x0.rank - 2], x0.shape[x0.rank - 1]), kind = n.p.int(1); guard kind < 2, !n.p.has(32) else { break }
            let whole = n.p.int(60) != 0, size = try n.p.ints(10), k = whole ? [h, w] : size.isEmpty ? [3, 3] : size, (stride, room) = whole ? ([1, 1], [(0, 0), (0, 0)]) : try window(n, [h, w], k, 20, 30, 31, dilation: [1, 1]), inside = n.p.int(50) != 0
            let d = Tensor(x0.shape, filled: 0), (oh, ow) = (y.shape[y.rank - 2], y.shape[y.rank - 1])
            for c in 0..<x0.count / (h * w) { let from = x0.p + c * h * w, to = d.p + c * h * w; for r in 0..<oh { for q in 0..<ow {
                let v = g.p[(c * oh + r) * ow + q], top = r * stride[0] - room[0].0, left = q * stride[1] - room[1].0, rows = max(top, 0)..<min(top + k[0], h), columns = max(left, 0)..<min(left + k[1], w)
                if kind == 1 { let share = v / Float(inside ? rows.count * columns.count : k[0] * k[1]); for a in rows { for b in columns { to[a * w + b] += share } } } else {
                    var best = rows.lowerBound * w + columns.lowerBound; for a in rows { for b in columns where from[a * w + b] > from[best] { best = a * w + b } }; to[best] += v
                }
            } } }
            return [d]
        case 130:
            let kind = n.p.bytes.keys.first ?? 0, m = try n.p.message(kind), a = m.float(1), b = m.float(2)
            switch kind {
            case 0: return [g]
            case 5: return each { _, _ in a }
            case 10: return each { x, _ in x > 0 ? 1 : 0 }
            case 15: return each { x, _ in x > 0 ? 1 : a }
            case 20: return each { x, _ in x > a ? 1 : 0 }
            case 30: return each { _, y in 1 - y * y }
            case 31: return each { _, y in a == 0 ? 0 : b * (a - y * y / a) }
            case 40: return each { _, y in y * (1 - y) }
            case 41: return each { _, y in y > 0 && y < 1 ? a : 0 }
            case 50: return each { x, y in x >= 0 ? 1 : y + a }
            case 60: return each { x, _ in let s = 1 + abs(x); return 1 / (s * s) }
            case 70: return each { x, _ in 1 / (1 + exp(-x)) }
            default: break
            }
        case 160 where n.p.int(5) == 0:
            let c = n.p.int(1), e = n.p.has(10) ? n.p.float(10) : 1e-5, gamma = try Network.weights(n.p.message(15), [c]), variance = try Network.weights(n.p.message(18), [c]), d = Tensor(x0.shape), size = x0.rank >= 3 ? x0.shape[x0.rank - 1] * x0.shape[x0.rank - 2] : 1
            for i in 0..<x0.count { let channel = i / size % c; d.p[i] = g.p[i] * gamma.p[channel] / (variance.p[channel] + e).squareRoot() }
            return [d]
        case 175:
            let axis = x0.rank >= 3 ? x0.rank - 3 : x0.rank - 1, sums = try g.binary(.mul, y).reduced(.sum, [axis], keep: true); return [try g.binary(.sub, sums).binary(.mul, y)]
        case 230 where x.count > 1 && x.allSatisfy({ $0.shape == y.shape }), 880 where x.allSatisfy({ $0.shape == y.shape }): return x.map { _ in g }
        case 301 where n.p.int(1) == 0, 300 where n.p.int(2) == 0, 1120, 1125, 1140, 1150: return [try g.reshaped(x0.shape)]
        case 310:
            let order = try n.p.ints(1), lead = x0.rank - order.count, all = lead >= 0 ? Array(0..<lead) + order.map { $0 + lead } : order; return [try g.transposed(all.indices.map { all.firstIndex(of: $0) ?? $0 })]
        default: break
        }
        throw refused("Core ML on Linux can't train what comes before the layer \(n.name)")
    }
    private func add(_ x: Tensor, to y: Tensor) { for i in 0..<y.count { y.p[i] += x.p[i] } }

    /// Goes one step against the slopes, and forgets them.
    func step(_ share: Float, _ way: Way) {
        for n in nodes where n.learns {
            for (i, t) in ([n.w!] + (n.b.map { [$0] } ?? [])).enumerated() {
                let g = n.slopes[i].p, v = n.speeds[i].p, q = n.squares[i].p
                switch way {
                case .sgd(let rate, let momentum): let (rate, momentum) = (Float(rate), Float(momentum)); for j in 0..<t.count { v[j] = momentum * v[j] - rate * g[j] * share; t.p[j] += v[j]; g[j] = 0 }
                case .adam(let rate, let b1, let b2, let eps, let turn):
                    let now = Float(rate * (1 - pow(b2, Double(turn))).squareRoot() / (1 - pow(b1, Double(turn)))), (b1, b2, eps) = (Float(b1), Float(b2), Float(eps))
                    for j in 0..<t.count { let s = g[j] * share; v[j] = b1 * v[j] + (1 - b1) * s; q[j] = b2 * q[j] + (1 - b2) * s * s; t.p[j] -= now * v[j] / (q[j].squareRoot() + eps); g[j] = 0 }
                }
            }
        }
    }
}
private extension Tensor { func plus(_ b: Tensor?) throws -> Tensor { try b.map { try binary(.add, $0) } ?? self } }

// MARK: Apple's names

open class MLKey: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
    public static var supportsSecureCoding: Bool { true }
    public let name: String, scope: String?
    init(_ name: String, _ scope: String? = nil) { self.name = name; self.scope = scope }
    public required init?(coder: NSCoder) { guard let name = coder.decodeObject(forKey: "name") as? String else { return nil }; self.name = name; scope = coder.decodeObject(forKey: "scope") as? String }
    open func encode(with coder: NSCoder) { coder.encode(name, forKey: "name"); coder.encode(scope, forKey: "scope") }
    open func copy(with zone: NSZone? = nil) -> Any { self }
    open override func isEqual(_ other: Any?) -> Bool { guard let o = other as? MLKey else { return false }; return o.name == name && o.scope == scope && type(of: o) == type(of: self) }
    open override var hash: Int { var h = Hasher(); h.combine(name); h.combine(scope); return h.finalize() }
    open override var description: String { scope.map { "\(name) of \($0)" } ?? name }
}
open class MLParameterKey: MLKey, @unchecked Sendable {
    public static let numberOfNeighbors = MLParameterKey("numberOfNeighbors"), linkedModelFileName = MLParameterKey("linkedModelFileName"), linkedModelSearchPath = MLParameterKey("linkedModelSearchPath")
    public static let weights = MLParameterKey("weights"), biases = MLParameterKey("biases"), learningRate = MLParameterKey("learningRate"), momentum = MLParameterKey("momentum"), miniBatchSize = MLParameterKey("miniBatchSize")
    public static let beta1 = MLParameterKey("beta1"), beta2 = MLParameterKey("beta2"), eps = MLParameterKey("eps"), epochs = MLParameterKey("epochs"), shuffle = MLParameterKey("shuffle"), seed = MLParameterKey("seed")
    open func scoped(to scope: String) -> MLParameterKey { MLParameterKey(name, scope) }
}
open class MLMetricKey: MLKey, @unchecked Sendable { public static let lossValue = MLMetricKey("lossValue"), epochIndex = MLMetricKey("epochIndex"), miniBatchIndex = MLMetricKey("miniBatchIndex") }

public protocol MLWritable: NSObjectProtocol { func write(to url: URL) throws }
public struct MLUpdateProgressEvent: OptionSet, Sendable {
    public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
    public static let trainingBegin = Self(rawValue: 1), epochEnd = Self(rawValue: 2), miniBatchEnd = Self(rawValue: 4)
}
public enum MLTaskState: Int, Sendable { case suspended = 1, running, cancelling, completed, failed }

open class MLTask: NSObject, @unchecked Sendable {
    fileprivate let lock = NSRecursiveLock()
    private var _state = MLTaskState.suspended, _error: (any Error)?
    public let taskIdentifier = UUID().uuidString
    open fileprivate(set) var state: MLTaskState { get { lock.withLock { _state } } set { lock.withLock { _state = newValue } } }
    open fileprivate(set) var error: (any Error)? { get { lock.withLock { _error } } set { lock.withLock { _error = newValue } } }
    fileprivate override init() {}
    open func resume() {}
    open func cancel() { lock.withLock { if _state == .suspended || _state == .running { _state = .cancelling } } }
}
open class MLUpdateProgressHandlers: NSObject, @unchecked Sendable {
    let events: MLUpdateProgressEvent, progress: ((MLUpdateContext) -> Void)?, completion: (MLUpdateContext) -> Void
    public init(forEvents events: MLUpdateProgressEvent, progressHandler: ((MLUpdateContext) -> Void)? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) { self.events = events; progress = progressHandler; completion = completionHandler }
}
open class MLUpdateContext: NSObject, @unchecked Sendable {
    public let task: MLUpdateTask, event: MLUpdateProgressEvent, metrics: [MLMetricKey: Any], parameters: [MLParameterKey: Any]
    private let make: () throws -> Updated; private var made: Updated?
    fileprivate init(_ task: MLUpdateTask, _ event: MLUpdateProgressEvent, _ metrics: [MLMetricKey: Any], _ parameters: [MLParameterKey: Any], _ make: @escaping () throws -> Updated) { self.task = task; self.event = event; self.metrics = metrics; self.parameters = parameters; self.make = make }
    /// The model as it is now
    open var model: any MLModel & MLWritable {
        if let made { return made }
        do { let m = try make(); made = m; return m } catch { fatalError("Core ML: the updated model can't be made: \(error.localizedDescription)") }
    }
}
/// A model after training, which can be saved
final class Updated: MLModel, MLWritable, @unchecked Sendable {
    private let bytes: [UInt8], from: URL
    init(_ bytes: [UInt8], from: URL, _ configuration: MLModelConfiguration) throws { self.bytes = bytes; self.from = from; super.init(try Runner(Message(bytes[...]), weights: weights(in: from), function: configuration.functionName), configuration, bytes) }
    /// A compiled model at that place, over one that is there already
    func write(to url: URL) throws {
        let files = FileManager.default, new = url.deletingLastPathComponent().appendingPathComponent(".\(UUID().uuidString)")
        try files.createDirectory(at: new, withIntermediateDirectories: true)
        do {
            try Data(bytes).write(to: new.appendingPathComponent(MLModel.file)); let weights = from.appendingPathComponent("weights")
            if files.fileExists(atPath: weights.path) { try files.copyItem(at: weights, to: new.appendingPathComponent("weights")) }
            if files.fileExists(atPath: url.path) { try files.removeItem(at: url) }
            try files.moveItem(at: new, to: url)
        } catch { try? files.removeItem(at: new); throw error }
    }
}
open class MLUpdateTask: MLTask, @unchecked Sendable {
    private let url: URL, configuration: MLModelConfiguration, handlers: MLUpdateProgressHandlers, trainer: Trainer
    private var parameters: [MLParameterKey: Any]

    public init(forModelAt url: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, progressHandlers: MLUpdateProgressHandlers) throws {
        guard let data = MLModel.specification(in: url) else { throw FileManager.default.fileExists(atPath: url.path) ? refused("\(url.lastPathComponent) was compiled on a Mac. On Linux, models that learn have to be compiled by Core ML here") : MLModelError(.io, "There is no model at \(url.path)") }
        self.url = url; self.configuration = configuration ?? MLModelConfiguration(); handlers = progressHandlers
        let bytes = [UInt8](data); trainer = try Trainer(bytes, weights: weights(in: url), trainingData)
        parameters = Dictionary(try parameterDescriptions(Message(bytes[...])).map { ($0.key, $0.defaultValue) }) { $1 }
        super.init(); try set(self.configuration.parameters ?? [:])
    }
    public convenience init(forModelAt url: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) throws {
        try self.init(forModelAt: url, trainingData: trainingData, configuration: configuration, progressHandlers: MLUpdateProgressHandlers(forEvents: [], completionHandler: completionHandler))
    }
    public convenience init(forModelAtURL url: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, progressHandlers: MLUpdateProgressHandlers) throws { try self.init(forModelAt: url, trainingData: trainingData, configuration: configuration, progressHandlers: progressHandlers) }
    public convenience init(forModelAtURL url: URL, trainingData: any MLBatchProvider, configuration: MLModelConfiguration? = nil, completionHandler: @escaping (MLUpdateContext) -> Void) throws { try self.init(forModelAt: url, trainingData: trainingData, configuration: configuration, completionHandler: completionHandler) }

    private func set(_ new: [MLParameterKey: Any]) throws { lock.withLock { for (key, v) in new { parameters[parameters.keys.first { $0.name == key.name } ?? key] = v } } }
    private func context(_ p: Trainer.Progress) -> MLUpdateContext {
        var metrics: [MLMetricKey: Any] = [:]; if let v = p.loss { metrics[.lossValue] = v }; if let v = p.epoch { metrics[.epochIndex] = v }; if let v = p.batch { metrics[.miniBatchIndex] = v }
        return MLUpdateContext(self, p.event, metrics, lock.withLock { parameters }) { [trainer, url, configuration] in try Updated(applied(configuration.parameters ?? [:], to: trainer.finished()), from: url, configuration) }
    }
    /// Starts the training, away from the thread that asks. In a progress handler, the training goes on by itself.
    open override func resume() {
        guard lock.withLock({ guard state == .suspended else { return false }; state = .running; return true }) else { return }
        nonisolated(unsafe) let me = self
        DispatchQueue.global(qos: .userInitiated).async { me.train() }
    }
    private func train() {
        var last = Trainer.Progress()
        do {
            last = try trainer.run({ TrainingRules(all: self.lock.withLock { self.parameters }) }) { p in
                if self.state == .cancelling { return false }
                if !self.handlers.events.isDisjoint(with: p.event) { self.handlers.progress?(self.context(p)) }
                return self.state != .cancelling
            }
            if state == .cancelling { error = refused("The update was cancelled"); state = .failed } else { state = .completed }
        } catch { self.error = error; state = .failed }
        last.event = []; handlers.completion(context(last))
    }
    /// For a progress handler: goes on with other values, such as a smaller learning rate
    open func resume(withParameters new: [MLParameterKey: Any]) { try? set(new); resume() }
}
extension MLModel {
    /// What a parameter of the model is: how it is set, or the weights of a layer with `MLParameterKey.weights.scoped(to:)`
    public func parameterValue(for key: MLParameterKey) throws -> Any {
        guard let source, case let m = try last(of: Message(source[...])).0 else { throw MLModelError(.parameters, "The model has no \(key)") }
        if key.name == MLParameterKey.weights.name || key.name == MLParameterKey.biases.name, let field = [303, 403, 500].first(where: m.has), let layer = try m.message(field).messages(1).first(where: { $0.text(1) == key.scope }) {
            let isWeights = key.name == MLParameterKey.weights.name, isFlat = layer.has(140); guard isFlat || layer.has(100) else { throw MLModelError(.parameters, "The model has no \(key)") }
            let p = try layer.message(isFlat ? 140 : 100), out = p.int(isFlat ? 2 : 1), k = isFlat ? [] : try p.ints(20), shape = !isWeights ? [out] : isFlat ? [out, p.int(1)] : [out, p.int(2)] + (k.isEmpty ? [3, 3] : k)
            return try MLMultiArray(Network.weights(p.message(isFlat ? (isWeights ? 20 : 21) : isWeights ? 90 : 91), shape), .float32)
        }
        guard let d = try parameterDescriptions(m).first(where: { $0.key.name == key.name }) else { throw MLModelError(.parameters, "The model has no \(key)") }
        return TrainingRules(all: configuration.parameters ?? [:]).value(key) ?? d.defaultValue
    }
}
extension MLModelDescription {
    private var model: Message? { source.flatMap { try? Message($0[...]) } }
    public var isUpdatable: Bool { (model?.int(10) ?? 0) != 0 }
    public var trainingInputDescriptionsByName: [String: MLFeatureDescription] { Dictionary(((try? model?.message(2).messages(50).map(MLFeatureDescription.init)) ?? []).map { ($0.name, $0) }) { $1 } }
    public var parameterDescriptionsByKey: [MLParameterKey: MLParameterDescription] { Dictionary(((try? model.map(parameterDescriptions)) ?? []).map { ($0.key, $0) }) { $1 } }
}
