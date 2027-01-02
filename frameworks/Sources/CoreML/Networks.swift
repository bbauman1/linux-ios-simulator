import CoreVideo
import Foundation

// What goes into a network and what comes out: arrays, pictures, classes.

extension MLMultiArray {
    /// All numbers in the order of the shape
    var tensor: Tensor {
        let to = shape.map(\.intValue), own = strides.map(\.intValue), out = Tensor(to, dataType == .int32 || dataType == .int8 ? .int : .float), n = out.count, pointer = dataPointer
        func read<T>(_ type: T.Type, _ float: (T) -> Float) {
            let from = pointer.assumingMemoryBound(to: T.self), row = to.last ?? 1, step = own.last ?? 1, plain = Tensor.steps(to)
            for r in stride(from: 0, to: n, by: max(row, 1)) {
                var at = 0; for d in to.indices.dropLast() { at += r / plain[d] % to[d] * own[d] }
                for i in 0..<row { out.p[r + i] = float(from[at + i * step]) }
            }
        }
        switch dataType {
        case .double: read(Double.self) { Float($0) }
        case .float32: read(Float.self) { $0 }
        case .int32: read(Int32.self) { Float($0) }
        case .int8: read(Int8.self) { Float($0) }
        case .float16: read(UInt16.self) { Float(Float16(bitPattern: $0)) }
        }
        return out
    }
    convenience init(_ t: Tensor, _ type: MLMultiArrayDataType) throws {
        try self.init(shape: t.shape.isEmpty ? [1] : t.shape.map { NSNumber(value: $0) }, dataType: type)
        let n = t.count, from = t.p
        switch type {
        case .double: let to = dataPointer.assumingMemoryBound(to: Double.self); for i in 0..<n { to[i] = Double(from[i]) }
        case .float32: dataPointer.copyMemory(from: from, byteCount: n * 4)
        case .int32: let to = dataPointer.assumingMemoryBound(to: Int32.self); for i in 0..<n { to[i] = Int32(clamping: Tensor.whole(from[i])) }
        case .int8: let to = dataPointer.assumingMemoryBound(to: Int8.self); for i in 0..<n { to[i] = Int8(clamping: Tensor.whole(from[i])) }
        case .float16: let to = dataPointer.assumingMemoryBound(to: UInt16.self); for i in 0..<n { to[i] = Float16(from[i]).bitPattern }
        }
    }
}

/// How a model file describes a picture: how large, and in what order the colors are
struct PictureRule: Sendable {
    let isGray, isBGR, isHalf: Bool, width, height: Int
    init(_ m: Message) { let c = m.int(3); isGray = c == 10 || c == 40; isHalf = c == 40; isBGR = c == 30; width = m.int(1); height = m.int(2) }

    /// [channels, height, width], from 0 to 255
    func tensor(_ picture: CVPixelBuffer) throws -> Tensor {
        let w = CVPixelBufferGetWidth(picture), h = CVPixelBufferGetHeight(picture), format = CVPixelBufferGetPixelFormatType(picture)
        if isGray, format == kCVPixelFormatType_OneComponent16Half || format == kCVPixelFormatType_OneComponent8 {
            CVPixelBufferLockBaseAddress(picture, .readOnly); defer { CVPixelBufferUnlockBaseAddress(picture, .readOnly) }
            guard let base = CVPixelBufferGetBaseAddress(picture) else { throw broken("The picture has no memory") }
            let out = Tensor([1, h, w]), row = CVPixelBufferGetBytesPerRow(picture)
            for y in 0..<h { for x in 0..<w {
                out.p[y * w + x] = format == kCVPixelFormatType_OneComponent8 ? Float(base.load(fromByteOffset: y * row + x, as: UInt8.self)) : Float(Float16(bitPattern: base.load(fromByteOffset: y * row + x * 2, as: UInt16.self)))
            } }
            return out
        }
        guard let bytes = picture._simRGBA(), bytes.count >= w * h * 4 else { throw MLModelError(.featureType, "The network can't read pictures of this pixel format") }
        let out = Tensor([isGray ? 1 : 3, h, w]), n = w * h
        bytes.withUnsafeBufferPointer { b in
            if isGray { for i in 0..<n { out.p[i] = (0.299 * Float(b[i * 4]) + 0.587 * Float(b[i * 4 + 1]) + 0.114 * Float(b[i * 4 + 2])).rounded() }; return }
            let red = isBGR ? 2 : 0
            for i in 0..<n { out.p[red * n + i] = Float(b[i * 4]); out.p[n + i] = Float(b[i * 4 + 1]); out.p[(2 - red) * n + i] = Float(b[i * 4 + 2]) }
        }
        return out
    }
    /// A picture from [..., channels, height, width]
    func picture(_ t: Tensor) throws -> CVPixelBuffer {
        guard t.rank >= 2 else { throw broken("The network makes \(t.shape), which is no picture") }
        let h = t.shape[t.rank - 2], w = t.shape[t.rank - 1], n = h * w, c = t.count / max(n, 1); var made: CVPixelBuffer?
        let format = isHalf ? kCVPixelFormatType_OneComponent16Half : isGray ? kCVPixelFormatType_OneComponent8 : kCVPixelFormatType_32BGRA
        guard CVPixelBufferCreate(nil, w, h, format, nil, &made) == 0, let made, c >= (isGray ? 1 : 3) else { throw broken("The network makes \(t.shape), which is no picture") }
        CVPixelBufferLockBaseAddress(made, []); defer { CVPixelBufferUnlockBaseAddress(made, []) }
        let base = CVPixelBufferGetBaseAddress(made)!, row = CVPixelBufferGetBytesPerRow(made)
        func byte(_ v: Float) -> UInt8 { v.isNaN ? 0 : UInt8(min(255, max(0, v.rounded()))) }
        for y in 0..<h { for x in 0..<w {
            let i = y * w + x
            if isHalf { base.storeBytes(of: Float16(t.p[i]).bitPattern, toByteOffset: y * row + x * 2, as: UInt16.self) } else if isGray { base.storeBytes(of: byte(t.p[i]), toByteOffset: y * row + x, as: UInt8.self) } else {
                let blue = isBGR ? 0 : 2; for (k, channel) in [blue, 1, 2 - blue].enumerated() { base.storeBytes(of: byte(t.p[channel * n + i]), toByteOffset: y * row + x * 4 + k, as: UInt8.self) }
                base.storeBytes(of: 255, toByteOffset: y * row + x * 4 + 3, as: UInt8.self)
            }
        } }
        return made
    }
}

extension Runner {
    /// The classes of a model: fields 100 and 101 hold their names or numbers.
    struct Classes: @unchecked Sendable {
        let keys: [AnyHashable]
        init(_ m: Message) throws { let texts = try m.message(100).texts(1); keys = texts.isEmpty ? try m.message(101).ints(1).map { Int64($0) } : texts }
        func value(_ i: Int) -> MLFeatureValue { (keys[i] as? String).map(MLFeatureValue.init(string:)) ?? MLFeatureValue(int64: keys[i] as? Int64 ?? 0) }
        func results(_ shares: [Double], named name: String, _ probabilities: String) throws -> Values {
            guard shares.count == keys.count, let best = shares.indices.max(by: { shares[$0] < shares[$1] }) else { throw MLModelError(.io, "The model has \(keys.count) classes and \(shares.count) results") }
            var out = [name: value(best)]
            if !probabilities.isEmpty { out[probabilities] = try MLFeatureValue(dictionary: Dictionary(zip(keys, shares.map { NSNumber(value: $0) })) { $1 }) }
            return out
        }
    }
    /// A value of the kind that the file says
    static func output(_ t: Tensor, _ about: MLFeatureDescription, legacy: Bool = false) throws -> MLFeatureValue {
        switch about.type {
        case .image: return MLFeatureValue(pixelBuffer: try PictureRule(about.rule?.message(4) ?? Message([])).picture(t))
        case .double: return MLFeatureValue(double: t.count > 0 ? Double(t.p[0]) : 0)
        case .int64: return MLFeatureValue(int64: t.count > 0 ? Int64(Tensor.whole(t.p[0])) : 0)
        default:
            let rule = try about.rule?.message(5), type = MLMultiArrayDataType(rawValue: rule?.int(2) ?? 0) ?? (t.kind == .float ? .float32 : .int32), wanted = try rule?.ints(1) ?? []
            var y = t
            if legacy, t.rank == 5 {
                // Older networks leave out the dimensions that weren't asked for.
                if !wanted.isEmpty, wanted.reduce(1, *) == t.count { y = try t.reshaped(wanted) } else if t.shape[0] == 1, t.shape[1] == 1 { y = try t.reshaped(t.shape[3] == 1 && t.shape[4] == 1 ? [t.shape[2]] : Array(t.shape.suffix(3))) }
            }
            return MLFeatureValue(multiArray: try MLMultiArray(y, type))
        }
    }

    /// What the app gives as numbers, and how a picture among it is described. Something that may be left out is zero then, or what the file says.
    static func input(_ value: MLFeatureValue?, _ about: MLFeatureDescription) throws -> (Tensor, PictureRule?)? {
        let array = try about.rule?.message(5), shape = try array?.ints(1) ?? []
        guard let value, !value.isUndefined else {
            guard about.type == .multiArray, let array else { return nil }
            return (Tensor(shape, array.int(2) == MLMultiArrayDataType.int32.rawValue ? .int : .float, filled: array.has(41) ? Float(array.int(41)) : array.has(51) ? array.float(51) : Float(array.double(61))), nil)
        }
        if let picture = value.imageBufferValue {
            let m = try about.rule?.message(4) ?? Message([]), rule = PictureRule(m), w = CVPixelBufferGetWidth(picture), h = CVPixelBufferGetHeight(picture)
            if !m.has(21), !m.has(31), rule.width > 0, w != rule.width || h != rule.height { throw MLModelError(.featureType, "\(about.name) is a picture of \(w) x \(h), and the model takes \(rule.width) x \(rule.height)") }
            return (try rule.tensor(picture), rule)
        }
        if let given = value.multiArrayValue {
            if let array, !array.has(21), !array.has(31), !shape.isEmpty, shape.reduce(1, *) != given.count { throw MLModelError(.featureType, "\(about.name) has the shape \(given.shape), and the model takes \(shape)") }
            let t = given.tensor; return (about.type == .multiArray && array != nil ? t.cast(array!.int(2) == MLMultiArrayDataType.int32.rawValue ? .int : .float) : t, nil)
        }
        return (Tensor([1], value.type == .int64 ? .int : .float, filled: value.type == .int64 ? Float(value.int64Value) : Float(value.doubleValue)), nil)
    }

    static func program(_ program: Program, inputs: [MLFeatureDescription], outputs: [MLFeatureDescription]) -> (Values, Memories) throws -> Values {
        { given, memories in
            var all: Program.Things = memories.mapValues { .state($0) }
            for about in inputs { if let (t, picture) = try input(given[about.name], about) { all[about.name] = .numbers(picture == nil ? t : try t.reshaped([1] + t.shape)) } }
            let made = try program.run(all); var out: Values = [:]
            for about in outputs {
                switch made[about.name] {
                case .texts(let t)?: out[about.name] = MLFeatureValue(string: t.first ?? "")
                case .probabilities(let p)?: out[about.name] = try MLFeatureValue(dictionary: p)
                case let thing?: if let t = thing.tensor { out[about.name] = try output(t, about) }
                case nil: throw broken("The model makes no \(about.name)")
                }
            }
            return out
        }
    }

    /// What the first layers get
    static func blobs(_ given: Values, _ inputs: [MLFeatureDescription], _ network: Network) throws -> Network.Blobs {
        var blobs: Network.Blobs = [:]
        for about in inputs {
            guard let (t, picture) = try input(given[about.name], about) else { continue }
            if let picture { blobs[about.name] = try network.prepare(t.reshaped([1] + (network.picturesAreFlat ? [] : [1]) + t.shape), name: about.name, isBGR: picture.isBGR); continue }
            var x = t; x.kind = .float
            if network.isLegacy { x = try t.rank <= 1 ? t.reshaped([1, 1, t.count, 1, 1]) : t.rank == 3 ? t.reshaped([1, 1] + t.shape) : t.rank == 2 ? t.reshaped([t.shape[0], 1, t.shape[1], 1, 1]) : t }
            blobs[about.name] = try network.prepare(x, name: about.name, isBGR: false)
        }
        return blobs
    }
    /// Networks of layers. `m` is the part of the file with the layers, and with the classes if the model has any.
    static func network(_ m: Message, inputs: [MLFeatureDescription], outputs: [MLFeatureDescription], predicted: String, probabilities: String, isClassifier: Bool) throws -> (Values) throws -> Values {
        let chosen = isClassifier ? m.text(200) : "", network = try Network(m, keeping: Set(outputs.map(\.name) + [chosen])), classes = isClassifier ? try Classes(m) : nil
        let scores = chosen.isEmpty ? network.lastOutputs.first ?? "" : chosen, legacy = network.isLegacy
        return { given in
            var blobs = try blobs(given, inputs, network)
            try network.run(&blobs)
            var out: Values = [:]
            if let classes { guard let t = blobs[scores] else { throw broken("The network makes no \(scores)") }; out = try classes.results(t.values.map(Double.init), named: predicted, probabilities) }
            for about in outputs where out[about.name] == nil { if let t = blobs[about.name] { out[about.name] = try output(t, about, legacy: legacy) } }
            return out
        }
    }

    /// Models of other kinds that are small enough to tell in a few lines. Nil if this is none of them.
    static func small(_ model: Message, inputs: [MLFeatureDescription], outputs: [MLFeatureDescription], predicted: String, probabilities: String) throws -> (run: (Values) throws -> Values, labels: [Any]?)? {
        let from = inputs.first?.name ?? "", to = predicted.isEmpty ? outputs.first?.name ?? "" : predicted
        func input(_ given: Values) throws -> MLFeatureValue { guard let v = given[from] else { throw missing(from) }; return v }
        func array(_ numbers: [Double]) throws -> MLFeatureValue {
            guard let about = outputs.first(where: { $0.name == to }), about.type == .multiArray else { return MLFeatureValue(double: numbers.first ?? 0) }; return MLFeatureValue(multiArray: try MLMultiArray(numbers))
        }
        if model.has(610) {
            let m = try model.message(610), classes = try Classes(m), overlap = m.double(110), least = m.double(111), perClass = try m.message(1).int(1) != 0, names = [200, 201, 202, 203, 210, 211].map(m.text)
            return ({ given in
                guard let scores = given[names[0]]?.multiArrayValue?.tensor, let boxes = given[names[1]]?.multiArrayValue?.tensor, scores.rank == 2, boxes.rank == 2 else { throw missing(names[0]) }
                func number(_ name: String, _ other: Double) -> Float { Float(given[name].flatMap { $0.isUndefined ? nil : $0.doubleValue } ?? other) }
                let n = boxes.shape[0], c = scores.shape[1]
                let y = Tensor.best(try boxes.reshaped([1, n, 4]), try scores.reshaped([1, n, c]), overlap: number(names[2], overlap), score: number(names[3], least), most: n, perClass: perClass), count = Tensor.whole(y.counts.p[0])
                // The array of none has one row less than an array can have on Linux, so it says so with an empty one.
                func cut(_ t: Tensor, _ wide: Int) throws -> MLFeatureValue { MLFeatureValue(multiArray: count == 0 ? MLMultiArray() : try MLMultiArray(t.reshaped([n, wide]).sliced(0, 0, count), .double)) }
                return [names[4]: try cut(y.scores, c), names[5]: try cut(y.boxes, 4)]
            }, classes.keys)
        }
        if model.has(501) {
            // Scores are sums over what the person knows: sim(k, i) * (score of i - shift of k).
            let m = try model.message(501), texts = try m.message(2).texts(1), whole = try m.message(3).ints(1), names = [10, 11, 12, 13, 20, 21].map(m.text)
            let rows = try m.messages(1).map { row in (id: row.int(1), near: try row.messages(2).map { ($0.int(1), $0.double(2)) }, shift: row.double(3)) }, shifts = Dictionary(rows.map { ($0.id, $0.shift) }) { $1 }
            let count = max(texts.count, whole.count, (rows.map(\.id).max() ?? -1) + 1), keys: [AnyHashable] = texts.isEmpty ? whole.isEmpty ? (0..<count).map { Int64($0) } : whole.map { Int64($0) } : texts
            let places = Dictionary(keys.enumerated().map { ($1, $0) }) { $1 }
            func items(_ v: MLFeatureValue?) -> [Int: Double]? {
                guard let v, !v.isUndefined else { return nil }; func one(_ key: Any) -> AnyHashable { (key as? NSNumber).map { AnyHashable($0.int64Value) } ?? AnyHashable(key as? String ?? "") }
                if v.type == .dictionary { var out: [Int: Double] = [:]; for (k, x) in v.dictionaryValue { if let i = places[one(k.base)] { out[i] = x.doubleValue } }; return out }
                guard let all = v.sequenceValue else { return nil }
                let keys: [AnyHashable] = all.type == .string ? all.stringValues : all.int64Values.map { $0.int64Value }; var out: [Int: Double] = [:]; for k in keys { if let i = places[k] { out[i] = 1 } }; return out
            }
            return ({ given in
                let known = items(given[names[0]]) ?? [:], only = items(given[names[2]]), without = items(given[names[3]]) ?? known; var scores = [Double](repeating: 0, count: count)
                for row in rows { if let score = known[row.id] { for (k, near) in row.near where k < count { scores[k] += near * (score - (shifts[k] ?? 0)) } } }
                func first(_ a: Int, _ b: Int) -> Bool { scores[a] == scores[b] ? a < b : scores[a] > scores[b] }
                let some: [Int] = (0..<count).filter { i in without[i] == nil && (only == nil || only![i] != nil) }.sorted(by: first)
                let n = given[names[1]].map { Int($0.int64Value) } ?? count, best = Array(some.prefix(max(n, 0)))
                var out: Values = [:]
                if !names[4].isEmpty { out[names[4]] = MLFeatureValue(sequence: texts.isEmpty ? MLSequence(int64s: best.map { NSNumber(value: keys[$0] as? Int64 ?? 0) }) : MLSequence(strings: best.map { texts[$0] })) }
                if !names[5].isEmpty { out[names[5]] = try MLFeatureValue(dictionary: Dictionary(best.map { (keys[$0], NSNumber(value: scores[$0])) }) { $1 }) }
                return out
            }, nil)
        }
        if model.has(601) {
            let m = try model.message(601), list = try m.message(4).doubles(1), whole = try m.message(5).ints(1).map(Double.init), fill = m.double(1), replaced = m.has(11) ? m.double(11) : m.has(12) ? Double(m.int(12)) : .nan
            func isGap(_ v: Double) -> Bool { replaced.isNaN ? v.isNaN : v == replaced }
            return ({ given in
                let v = try input(given)
                switch v.type {
                case .string: return [to: v.stringValue == m.text(13) ? MLFeatureValue(string: m.text(3)) : v]
                case .int64: return [to: isGap(Double(v.int64Value)) ? MLFeatureValue(int64: Int64(m.int(2))) : v]
                case .double: return [to: isGap(v.doubleValue) ? MLFeatureValue(double: fill) : v]
                default: let all = list.isEmpty ? whole : list; return [to: try array(numbers(v).enumerated().map { isGap($0.element) ? all.count == 1 ? all[0] : $0.offset < all.count ? all[$0.offset] : fill : $0.element })]
                }
            }, nil)
        }
        if model.has(607) {
            let kind = try model.message(607).int(1)
            return ({ given in let x = try numbers(input(given)), size = kind == 0 ? x.map(abs).max() ?? 0 : kind == 1 ? x.reduce(0) { $0 + abs($1) } : x.reduce(0) { $0 + $1 * $1 }.squareRoot(); return [to: try array(size == 0 ? x : x.map { $0 / size })] }, nil)
        }
        if model.has(609) {
            let places = try model.message(609).ints(1)
            return ({ given in let x = try numbers(input(given)); return [to: try array(places.map { guard $0 < x.count else { throw broken("The model wants more than \(x.count) numbers") }; return x[$0] })] }, nil)
        }
        if model.has(606) {
            let m = try model.message(606), toWhole = try m.message(1).messages(1).map { ($0.text(1), $0.int(2)) }, toText = try m.message(2).messages(1).map { ($0.int(1), $0.text(2)) }
            return ({ given in
                let v = try input(given)
                if v.type == .string { guard let n = toWhole.first(where: { $0.0 == v.stringValue })?.1 ?? (m.has(102) ? m.int(102) : nil) else { throw broken("The model doesn't know \(v.stringValue)") }; return [to: MLFeatureValue(int64: Int64(n))] }
                guard let s = toText.first(where: { $0.0 == Int(v.int64Value) })?.1 ?? (m.has(101) ? m.text(101) : nil) else { throw broken("The model doesn't know \(v.int64Value)") }; return [to: MLFeatureValue(string: s)]
            }, nil)
        }
        if model.has(301) || model.has(401) { return try supportVectors(model, inputs: inputs, predicted: to, probabilities: probabilities, array) }
        if model.has(404) {
            let m = try model.message(404), classes = try Classes(m), index = try m.message(1), samples = try index.messages(2).map { try $0.floats(1) }, k = try max(1, m.message(3).int(1)), byDistance = m.has(210)
            // The label of each sample; the classes of the model are those that appear.
            let each = classes.keys, all = Array(NSOrderedSet(array: each.map { $0.base })) as [Any]
            return ({ given in
                let x = try numbers(input(given)).map(Float.init)
                guard !samples.isEmpty else { return [to: m.has(110) ? MLFeatureValue(string: m.text(110)) : MLFeatureValue(int64: Int64(m.int(111)))] }
                func far(_ sample: [Float]) -> Float { var sum: Float = 0; for (a, b) in zip(sample, x) { sum += (a - b) * (a - b) }; return sum }
                let all: [(Int, Float)] = samples.indices.map { ($0, far(samples[$0])) }, near = all.sorted { $0.1 == $1.1 ? $0.0 < $1.0 : $0.1 < $1.1 }.prefix(k)
                var votes: [AnyHashable: Double] = [:]; for (i, d) in near { votes[each[i], default: 0] += byDistance ? 1 / (Double(d).squareRoot() + 1e-9) : 1 }
                let sum = votes.values.reduce(0, +), best = near.map { each[$0.0] }.max { votes[$0]! < votes[$1]! }!
                var out = [to: (best as? String).map(MLFeatureValue.init(string:)) ?? MLFeatureValue(int64: best as? Int64 ?? 0)]
                if !probabilities.isEmpty { var shares: [AnyHashable: NSNumber] = [:]; for key in each { shares[key] = NSNumber(value: (votes[key] ?? 0) / sum) }; out[probabilities] = try MLFeatureValue(dictionary: shares) }
                return out
            }, all)
        }
        return nil
    }

    private static func supportVectors(_ model: Message, inputs: [MLFeatureDescription], predicted: String, probabilities: String, _ array: @escaping ([Double]) throws -> MLFeatureValue) throws -> (run: (Values) throws -> Values, labels: [Any]?) {
        let sorts = model.has(401), m = try model.message(sorts ? 401 : 301), kernel = try m.message(1), names = inputs.map(\.name)
        let dense = try m.message(sorts ? 4 : 3).messages(1).map { try $0.doubles(1) }, sparse = try m.message(sorts ? 3 : 2).messages(1).map { try $0.messages(1).map { ($0.int(1), $0.double(2)) } }
        let vectors = dense.isEmpty ? sparse.map { v in let n = v.map(\.0).max() ?? 0; var all = [Double](repeating: 0, count: n); for (i, x) in v where i > 0 { all[i - 1] = x }; return all } : dense
        let rho = try sorts ? m.doubles(6) : [m.double(5)], field = [1, 2, 3, 4].first(where: kernel.has) ?? 1, k = try kernel.message(field)
        func like(_ a: [Double], _ x: [Double]) -> Double {
            func dot() -> Double { zip(a, x).reduce(0) { $0 + $1.0 * $1.1 } }
            switch field {
            case 2:
                var far = 0.0
                for i in 0..<max(a.count, x.count) { let d: Double = (i < a.count ? a[i] : 0) - (i < x.count ? x[i] : 0); far += d * d }
                return exp(-k.double(1) * far)
            case 3: return pow(k.double(3) * dot() + k.double(2), Double(k.int(1)))
            case 4: return tanh(k.double(1) * dot() + k.double(2))
            default: return dot()
            }
        }
        func values(_ given: Values) throws -> [Double] { let x = try names.flatMap { name in guard let v = given[name] else { throw missing(name) }; return try numbers(v) }; return vectors.map { like($0, x) } }
        if !sorts { let alpha = try m.message(4).doubles(1); return ({ given in [predicted: try array([zip(alpha, try values(given)).reduce(-rho[0]) { $0 + $1.0 * $1.1 }])] }, nil) }
        let classes = try Classes(m), n = classes.keys.count, counts = try m.ints(2), alphas = try m.messages(5).map { try $0.doubles(1) }, a = try m.doubles(7), b = try m.doubles(8), starts = counts.indices.map { counts[..<$0].reduce(0, +) }
        return ({ given in
            let near = try values(given); var pair = 0, votes = [Double](repeating: 0, count: n), shares = [[Double]](repeating: [Double](repeating: 0, count: n), count: n)
            for i in 0..<n { for j in i + 1..<max(n, i + 1) {
                var sum = -rho[pair]; for v in 0..<counts[i] { sum += alphas[j - 1][starts[i] + v] * near[starts[i] + v] }; for v in 0..<counts[j] { sum += alphas[i][starts[j] + v] * near[starts[j] + v] }
                votes[sum > 0 ? i : j] += 1
                if pair < a.count { let p = min(1 - 1e-7, max(1e-7, 1 / (1 + exp(a[pair] * sum + b[pair])))); shares[i][j] = p; shares[j][i] = 1 - p }
                pair += 1
            } }
            if a.isEmpty { let total = votes.reduce(0, +); return try classes.results(votes.map { $0 / max(total, 1) }, named: predicted, probabilities) }
            // Shares that fit all pairs best (Wu, Lin and Weng)
            var q = [[Double]](repeating: [Double](repeating: 0, count: n), count: n), p = [Double](repeating: 1 / Double(n), count: n)
            for i in 0..<n { for j in 0..<n where j != i { q[i][i] += shares[j][i] * shares[j][i]; q[i][j] = -shares[j][i] * shares[i][j] } }
            for _ in 0..<max(100, n) {
                func times(_ a: [Double], _ b: [Double]) -> Double { var sum = 0.0; for i in 0..<n { sum += a[i] * b[i] }; return sum }
                var qp: [Double] = q.map { times($0, p) }, whole = times(p, qp)
                if qp.allSatisfy({ abs($0 - whole) < 0.005 / Double(n) }) { break }
                for i in 0..<n {
                    let d = (whole - qp[i]) / q[i][i]; p[i] += d; whole = (whole + d * (d * q[i][i] + 2 * qp[i])) / (1 + d) / (1 + d)
                    for j in 0..<n { qp[j] = (qp[j] + d * q[i][j]) / (1 + d); p[j] /= 1 + d }
                }
            }
            return try classes.results(p, named: predicted, probabilities)
        }, classes.keys.map(\.base))
    }
}
