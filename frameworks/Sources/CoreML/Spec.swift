import Foundation

/// Reads a model file, which is a protocol buffer: numbered fields with numbers, or with bytes that can be text or more fields.
struct Message {
    private(set) var numbers: [Int: [UInt64]] = [:], bytes: [Int: [ArraySlice<UInt8>]] = [:]

    init(_ data: ArraySlice<UInt8>) throws {
        var rest = data
        while !rest.isEmpty {
            let tag = try Self.varint(&rest), field = Int(truncatingIfNeeded: tag >> 3)
            switch tag & 7 {
            case 0: numbers[field, default: []].append(try Self.varint(&rest))
            case 1: numbers[field, default: []].append(try Self.fixed(&rest, 8))
            case 5: numbers[field, default: []].append(try Self.fixed(&rest, 4))
            case 2:
                let count = try Self.varint(&rest)
                guard count <= UInt64(rest.count) else { throw MLModelError(.io, "The model file is broken") }
                bytes[field, default: []].append(rest.prefix(Int(count))); rest = rest.dropFirst(Int(count))
            default: throw MLModelError(.io, "The model file is broken")
            }
        }
    }
    static func varint(_ rest: inout ArraySlice<UInt8>) throws -> UInt64 {
        var value: UInt64 = 0, shift: UInt64 = 0
        while let byte = rest.popFirst(), shift < 64 {
            value |= UInt64(byte & 127) << shift; shift += 7
            if byte < 128 { return value }
        }
        throw MLModelError(.io, "The model file is broken")
    }
    static func fixed(_ rest: inout ArraySlice<UInt8>, _ count: Int) throws -> UInt64 {
        guard rest.count >= count else { throw MLModelError(.io, "The model file is broken") }
        defer { rest = rest.dropFirst(count) }
        return rest.prefix(count).reversed().reduce(0) { $0 << 8 | UInt64($1) }
    }

    func has(_ field: Int) -> Bool { numbers[field] != nil || bytes[field] != nil }
    func int(_ field: Int) -> Int { Int(truncatingIfNeeded: numbers[field]?.last ?? 0) }
    func double(_ field: Int) -> Double { Double(bitPattern: numbers[field]?.last ?? 0) }
    func float(_ field: Int) -> Float { Float(bitPattern: UInt32(truncatingIfNeeded: numbers[field]?.last ?? 0)) }
    func floats(_ field: Int) throws -> [Float] {
        var all = (numbers[field] ?? []).map { Float(bitPattern: UInt32(truncatingIfNeeded: $0)) }
        for run in bytes[field] ?? [] { run.withUnsafeBytes { raw in all += (0..<raw.count / 4).map { raw.loadUnaligned(fromByteOffset: $0 * 4, as: Float.self) } } }
        return all
    }
    func text(_ field: Int) -> String { bytes[field]?.last.map { String(decoding: $0, as: UTF8.self) } ?? "" }
    func texts(_ field: Int) -> [String] { (bytes[field] ?? []).map { String(decoding: $0, as: UTF8.self) } }
    func message(_ field: Int) throws -> Message { try Message(bytes[field]?.last ?? []) }
    func messages(_ field: Int) throws -> [Message] { try (bytes[field] ?? []).map(Message.init) }
    /// Lists of numbers are packed into one run of bytes, or written one by one.
    func ints(_ field: Int) throws -> [Int] {
        var all = (numbers[field] ?? []).map { Int(truncatingIfNeeded: $0) }
        for var run in bytes[field] ?? [] { while !run.isEmpty { all.append(Int(truncatingIfNeeded: try Self.varint(&run))) } }
        return all
    }
    func doubles(_ field: Int) throws -> [Double] {
        var all = (numbers[field] ?? []).map { Double(bitPattern: $0) }
        for var run in bytes[field] ?? [] { while !run.isEmpty { all.append(Double(bitPattern: try Self.fixed(&run, 8))) } }
        return all
    }
}

/// Runs a model. Here are those that are arithmetic on a few numbers: linear and logistic regression, trees, and the steps that prepare
/// their input. Create ML makes such models from tables. Networks.swift has the others.
final class Runner: @unchecked Sendable {
    typealias Values = [String: MLFeatureValue]
    let inputs: [MLFeatureDescription], outputs: [MLFeatureDescription], states: [MLFeatureDescription], predicted: String, probabilities: String, metadata: Message
    private(set) var labels: [Any]?, text: TextModel?
    typealias Memories = [String: Thing.Memory]
    private var run: (Values) throws -> Values = { $0 }
    /// A program can read and write what the app keeps from one prediction to the next.
    private var remembering: ((Values, Memories) throws -> Values)?
    let structure: () throws -> MLModelStructure
    /// The functions that the file has, and the one that is run if the app names none
    let functions: [String]

    convenience init(_ model: Message) throws { try self.init(model, weights: { throw MLModelError(.io, "The model's weights, \($0), are missing") }, function: nil) }
    init(_ model: Message, weights: @escaping Weights, function: String?, code: Code? = nil) throws {
        let whole = try model.message(2), all = try whole.messages(20), chosen = function ?? whole.text(21); functions = all.map { $0.text(1) }
        // A file with several functions describes each of them.
        let one = all.first { $0.text(1) == chosen } ?? (whole.has(1) || whole.has(10) ? nil : all.first)
        if let function, one == nil, !(all.isEmpty && function == "main") { throw MLModelError(.generic, "The model has no function \(function)") }
        metadata = try whole.message(100); structure = { try MLModelStructure(model, code, weights) }
        let about = one ?? whole, fields = one == nil ? (1, 10, 13, 11, 12) : (2, 3, 6, 4, 5)
        inputs = try about.messages(fields.0).map(MLFeatureDescription.init); outputs = try about.messages(fields.1).map(MLFeatureDescription.init); states = try about.messages(fields.2).map(MLFeatureDescription.init)
        predicted = about.text(fields.3); probabilities = about.text(fields.4)
        let result = predicted.isEmpty ? outputs.first?.name ?? "" : predicted

        if let field = [200, 201, 202].first(where: model.has) {
            let pipeline = try field == 202 ? model.message(field) : model.message(field).message(1)
            let steps = try pipeline.messages(1).map { try Runner($0, weights: weights, function: nil) }, wanted = outputs.map(\.name)
            labels = steps.compactMap(\.labels).last
            run = { given in
                var all = given
                for step in steps { all.merge(try step(all)) { $1 } }
                return all.filter { wanted.contains($0.key) }
            }
        } else if model.has(300) {
            let glm = try model.message(300), weights = try glm.messages(1).map { try $0.doubles(1) }, offsets = try glm.doubles(2), change = glm.int(3)
            number(result) { x in try Self.linear(x, weights, offsets).map { change == 1 ? Self.sigmoid($0) : change == 2 ? Self.probit($0) : $0 } }
        } else if model.has(400) {
            let glm = try model.message(400), weights = try glm.messages(1).map { try $0.doubles(1) }, offsets = try glm.doubles(2)
            let squash = glm.int(3) == 1 ? Self.probit : Self.sigmoid, each = glm.int(4) == 1
            try classes(glm, result) { x in
                let scores = try Self.linear(x, weights, offsets)
                if each, scores.count > 1 { let all = scores.map(squash), sum = all.reduce(0, +); return sum > 0 ? all.map { $0 / sum } : all }
                return scores.count == 1 ? [1 - squash(scores[0]), squash(scores[0])] : Self.softmax([0] + scores)
            }
        } else if model.has(302) {
            let trees = try Trees(model.message(302).message(1)), change = try model.message(302).int(2)
            number(result) { x in try trees.sum(x).map { change == 2 ? Self.sigmoid($0) : $0 } }
        } else if model.has(402) {
            let field = try model.message(402), trees = try Trees(field.message(1)), change = field.int(2)
            try classes(field, result) { x in
                let sums = try trees.sum(x)
                switch change {
                case 1: return Self.softmax(sums)
                case 2: return sums.count == 1 ? [1 - Self.sigmoid(sums[0]), Self.sigmoid(sums[0])] : sums.map(Self.sigmoid)
                case 3: return Self.softmax([0] + sums)
                default: return sums.count == 1 ? [1 - sums[0], sums[0]] : sums
                }
            }
        } else if model.has(600) {
            let encoder = try model.message(600), texts = try encoder.message(1).texts(1), whole = try encoder.message(2).ints(1), isSparse = encoder.int(10) == 1, ignores = encoder.int(11) == 1
            let name = inputs.first?.name ?? ""
            run = { given in
                guard let value = given[name] else { throw Self.missing(name) }
                let place = value.type == .string ? texts.firstIndex(of: value.stringValue) : whole.firstIndex(of: Int(value.int64Value))
                guard place != nil || ignores else { throw MLModelError(.generic, "The model doesn't know the value of \(name)") }
                if isSparse { return [result: try MLFeatureValue(dictionary: place.map { [AnyHashable(Int64($0)): NSNumber(value: 1.0)] } ?? [:])] }
                var row = [Double](repeating: 0, count: max(texts.count, whole.count))
                if let place { row[place] = 1 }
                return [result: MLFeatureValue(multiArray: try MLMultiArray(row))]
            }
        } else if model.has(602) {
            let columns = try model.message(602).messages(1).map { ($0.text(1), $0.int(2)) }
            run = { given in
                let row = try columns.flatMap { name, size -> [Double] in
                    guard let value = given[name] else { throw Self.missing(name) }
                    let part = try Self.numbers(value)
                    guard part.count == size else { throw MLModelError(.generic, "\(name) has \(part.count) numbers, not \(size)") }
                    return part
                }
                return [result: MLFeatureValue(multiArray: try MLMultiArray(row))]
            }
        } else if model.has(603) {
            let map = try model.message(603), texts = try map.message(1).texts(1), whole = try map.message(2).ints(1), name = inputs.first?.name ?? ""
            run = { given in
                guard let value = given[name]?.dictionaryValue else { throw Self.missing(name) }
                let row = texts.isEmpty ? whole.map { (value[$0] ?? value[Int64($0)])?.doubleValue ?? 0 } : texts.map { value[$0]?.doubleValue ?? 0 }
                return [result: MLFeatureValue(multiArray: try MLMultiArray(row))]
            }
        } else if model.has(604) {
            let scaler = try model.message(604), shift = try scaler.doubles(1), scale = try scaler.doubles(2), isNumber = outputs.first?.type == .double
            vector { x in
                let all = x.enumerated().map { i, v in (v + (shift.count == 1 ? shift[0] : i < shift.count ? shift[i] : 0)) * (scale.count == 1 ? scale[0] : i < scale.count ? scale[i] : 1) }
                return [result: isNumber && all.count == 1 ? MLFeatureValue(double: all[0]) : MLFeatureValue(multiArray: try MLMultiArray(all))]
            }
        } else if model.has(900) {
            let names = zip(inputs.map(\.name), outputs.map(\.name)).map { $0 }
            run = { given in Dictionary(uniqueKeysWithValues: names.compactMap { from, to in given[from].map { (to, $0) } }) }
        } else if let field = [303, 403, 500].first(where: model.has) {
            let network = try model.message(field)
            if field == 403 { labels = try Classes(network).keys.map(\.base) }
            run = try Self.network(network, inputs: inputs, outputs: outputs, predicted: predicted, probabilities: probabilities, isClassifier: field == 403)
        } else if code != nil || model.has(502) {
            let program = try Program(code ?? Code(model.message(502), weights: weights), function: chosen.isEmpty ? nil : chosen); labels = program.labels
            remembering = Self.program(program, inputs: inputs, outputs: outputs)
        } else if model.has(555) {
            run = try Self.own(model.message(555), MLModelDescription(self), outputs: outputs.map(\.name))
        } else if model.has(2000), let words = try TextModel(model.message(2000)) {
            let name = inputs.first?.name ?? "text"; labels = words.labels; text = words
            run = { given in
                guard let value = given[name] else { throw Self.missing(name) }
                let all = words(value.stringValue); return [result: MLFeatureValue(string: words.labels[all.indices.max { all[$0] < all[$1] }!])]
            }
        } else if model.has(2002), metadata.text(3) == Self.maker {
            let name = inputs.first?.name ?? "image"
            run = { given in
                guard let image = given[name]?.imageBufferValue else { throw Self.missing(name) }
                return [result: MLFeatureValue(multiArray: try MLMultiArray(try PicturePrint.numbers(image).map(Double.init)))]
            }
        } else if model.has(2003), metadata.text(3) == Self.maker {
            vector { x in [result: MLFeatureValue(multiArray: try MLMultiArray(SoundPrint.numbers(x.map(Float.init))))] }
        } else if let other = try Self.small(model, inputs: inputs, outputs: outputs, predicted: predicted, probabilities: probabilities) {
            run = other.run; labels = other.labels
        } else {
            let kinds = [2000: "text classifiers of Create ML", 2001: "word taggers of Create ML", 2002: "models on top of Apple's own picture network", 2003: "models that prepare sound", 2004: "gazetteers", 2005: "word embeddings", 2006: "models on top of Apple's own sound network", 555: "an app's own kinds of models"]
            throw MLModelError(.generic, "Core ML on Linux doesn't run \(kinds.first { model.has($0.key) }?.value ?? "this kind of model")")
        }
    }

    func callAsFunction(_ given: Values, _ memories: Memories = [:]) throws -> Values { try remembering?(given, memories) ?? run(given) }

    // MARK: Shapes of models
    private func vector(_ body: @escaping ([Double]) throws -> Values) {
        let names = inputs.map(\.name)
        run = { given in try body(names.flatMap { name in guard let v = given[name] else { throw Self.missing(name) }; return try Self.numbers(v) }) }
    }
    private func number(_ name: String, _ body: @escaping ([Double]) throws -> [Double]) {
        let isArray = outputs.first { $0.name == name }?.type == .multiArray
        vector { x in
            let y = try body(x)
            return [name: isArray || y.count != 1 ? MLFeatureValue(multiArray: try MLMultiArray(y)) : MLFeatureValue(double: y[0])]
        }
    }
    private func classes(_ model: Message, _ name: String, _ body: @escaping ([Double]) throws -> [Double]) throws {
        let texts = try model.message(100).texts(1), whole = try model.message(101).ints(1), probabilities = probabilities
        labels = texts.isEmpty ? whole.map { Int64($0) } : texts
        vector { x in
            let y = try body(x), count = max(texts.count, whole.count)
            guard y.count == count, let best = y.indices.max(by: { y[$0] < y[$1] }) else { throw MLModelError(.io, "The model has \(count) classes and \(y.count) results") }
            var out = [name: texts.isEmpty ? MLFeatureValue(int64: Int64(whole[best])) : MLFeatureValue(string: texts[best])]
            if !probabilities.isEmpty {
                let keys: [AnyHashable] = texts.isEmpty ? whole.map { Int64($0) } : texts
                out[probabilities] = try MLFeatureValue(dictionary: Dictionary(zip(keys, y.map { NSNumber(value: $0) })) { $1 })
            }
            return out
        }
    }

    // MARK: Arithmetic
    static func missing(_ name: String) -> MLModelError { MLModelError(.featureType, "The input has no \(name)") }
    static func numbers(_ value: MLFeatureValue) throws -> [Double] {
        switch value.type {
        case .double: return [value.doubleValue]
        case .int64: return [Double(value.int64Value)]
        case .multiArray: return value.multiArrayValue.map { a in (0..<a.count).map { a[$0].doubleValue } } ?? []
        default: throw MLModelError(.featureType, "The model wants numbers here")
        }
    }
    private static func linear(_ x: [Double], _ weights: [[Double]], _ offsets: [Double]) throws -> [Double] {
        try weights.enumerated().map { i, w in
            guard w.count == x.count else { throw MLModelError(.generic, "The model wants \(w.count) numbers, not \(x.count)") }
            return zip(w, x).reduce(i < offsets.count ? offsets[i] : 0) { $0 + $1.0 * $1.1 }
        }
    }
    private static func sigmoid(_ x: Double) -> Double { 1 / (1 + exp(-x)) }
    private static func probit(_ x: Double) -> Double { 0.5 * erfc(-x / 2.0.squareRoot()) }
    private static func softmax(_ x: [Double]) -> [Double] {
        let top = x.max() ?? 0, all = x.map { exp($0 - top) }, sum = all.reduce(0, +)
        return all.map { $0 / sum }
    }

    private struct Trees {
        struct Node { var kind = 0, feature = 0, value = 0.0, yes = 0, no = 0, missingIsYes = false; var results: [(Int, Double)] = [] }
        var trees: [(root: Int, nodes: [Int: Node])] = [], base: [Double], size: Int
        init(_ m: Message) throws {
            size = max(m.int(2), 1); base = try m.doubles(3)
            var all: [Int: [Int: Node]] = [:]
            for n in try m.messages(1) {
                all[n.int(1), default: [:]][n.int(2)] = Node(kind: n.int(3), feature: n.int(10), value: n.double(11), yes: n.int(12), no: n.int(13), missingIsYes: n.int(14) != 0,
                                                             results: try n.messages(20).map { ($0.int(1), $0.double(2)) })
            }
            // The root is the node that no other one leads to.
            trees = all.sorted { $0.key < $1.key }.map { _, nodes in
                let reached = Set(nodes.values.filter { $0.kind != 6 }.flatMap { [$0.yes, $0.no] })
                return (nodes.keys.filter { !reached.contains($0) }.min() ?? 0, nodes)
            }
        }
        func sum(_ x: [Double]) throws -> [Double] {
            var out = (0..<size).map { $0 < base.count ? base[$0] : 0 }
            for tree in trees {
                // A path is never longer than the tree, unless the file is broken.
                var at = tree.root, left = tree.nodes.count
                while let node = tree.nodes[at], left > 0 {
                    left -= 1
                    if node.kind == 6 { for (i, v) in node.results where i < size { out[i] += v }; break }
                    guard node.feature < x.count else { throw MLModelError(.generic, "The model wants more than \(x.count) numbers") }
                    let v = x[node.feature], yes: Bool
                    switch node.kind {
                    case 0: yes = v <= node.value
                    case 1: yes = v < node.value
                    case 2: yes = v >= node.value
                    case 3: yes = v > node.value
                    case 4: yes = v == node.value
                    default: yes = v != node.value
                    }
                    at = (v.isNaN ? node.missingIsYes : yes) ? node.yes : node.no
                }
            }
            return out
        }
    }
}

extension MLFeatureDescription {
    convenience init(_ m: Message) throws {
        let type = try m.message(3), kinds: [(Int, MLFeatureType)] = [(1, .int64), (2, .double), (3, .string), (4, .image), (5, .multiArray), (6, .dictionary), (7, .sequence), (8, .state)]
        self.init(name: m.text(1), type: kinds.first { type.has($0.0) }?.1 ?? .invalid, isOptional: type.int(1000) != 0)
        rule = type
    }
}
