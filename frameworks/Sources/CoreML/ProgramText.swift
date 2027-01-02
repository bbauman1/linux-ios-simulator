import Foundation

// A finished model, as Xcode or Core ML itself leaves it, has its ML Program as text in model.mil. Each line is an operation:
//   tensor<fp16, [1, 4]> sum = add(x = first, y = second)[name = string("sum")];
extension Code {
    init(text: [UInt8], weights: @escaping Weights) throws { self.init(); var reader = Reader(text, weights); functions = try reader.program() }

    private struct Reader {
        struct Kind { var code = 0, shape: [Int] = [], isList = false }
        private let text: [UInt8], weights: Weights
        private var at = 0, files: [String: Data] = [:]
        private static let codes = ["bool": 1, "string": 2, "fp16": 10, "fp32": 11, "fp64": 12, "bf16": 13, "int8": 21, "int16": 22, "int32": 23, "int64": 24, "int4": 25, "uint8": 31, "uint16": 32, "uint32": 33, "uint64": 34, "uint4": 35, "uint2": 36, "uint1": 37, "uint6": 38, "uint3": 39]
        init(_ text: [UInt8], _ weights: @escaping Weights) { self.text = text; self.weights = weights }

        // MARK: Signs and words
        private func wrong(_ what: String) -> MLModelError { broken("The model's program can't be read: \(what) is missing in line \(text[..<Swift.min(at, text.count)].count { $0 == 10 } + 1)") }
        private mutating func next() -> UInt8 { while at < text.count, text[at] <= 32 { at += 1 }; return at < text.count ? text[at] : 0 }
        private mutating func take(_ c: Character) -> Bool { if next() == c.asciiValue { at += 1; return true }; return false }
        private mutating func need(_ c: Character) throws { if !take(c) { throw wrong("\(c)") } }
        private mutating func arrow() throws { try need("-"); try need(">") }
        private static func isWord(_ c: UInt8) -> Bool { c >= 48 && c <= 57 || c >= 65 && c <= 90 || c >= 97 && c <= 122 || c == 95 || c == 46 || c == 43 || c == 45 || c >= 128 }
        /// A name or a number
        private mutating func word() throws -> String {
            _ = next(); let from = at; while at < text.count, Self.isWord(text[at]) { at += 1 }
            if at == from { throw wrong("a name") }; return String(decoding: text[from..<at], as: UTF8.self)
        }
        private mutating func quoted() throws -> String {
            try need("\""); var out: [UInt8] = []
            while at < text.count, text[at] != 34 { if text[at] == 92, at + 1 < text.count { at += 1; out.append([110: 10, 116: 9, 114: 13][text[at]] ?? text[at]) } else { out.append(text[at]) }; at += 1 }
            at += 1; return String(decoding: out, as: UTF8.self)
        }
        /// Steps over something in brackets that doesn't matter.
        private mutating func skip(_ open: Character, _ close: Character) throws {
            try need(open); var depth = 1
            while depth > 0 { let c = next(); if c == 0 { throw wrong("\(close)") }; if c == 34 { _ = try quoted(); continue }; if c == open.asciiValue { depth += 1 } else if c == close.asciiValue { depth -= 1 }; at += 1 }
        }

        // MARK: The program
        mutating func program() throws -> [String: Block] {
            guard try word() == "program" else { throw wrong("program") }; try skip("(", ")"); if next() == 91 { try skip("[", "]") }; try need("{")
            var all: [String: Block] = [:]
            while !take("}") {
                guard try word() == "func" else { throw wrong("func") }
                let name = try word(); if next() == 60 { try skip("<", ">") }; let inputs = try parameters(); if next() == 91 { try skip("[", "]") }; all[name] = try block(inputs); _ = take(";")
            }
            return all
        }
        private mutating func parameters() throws -> [String] {
            try need("("); var all: [String] = []; while !take(")") { _ = try kind(); all.append(try word()); _ = take(",") }; return all
        }
        private mutating func block(_ inputs: [String]) throws -> Block {
            try need("{"); var all: [Operation] = []; while !take("}") { all.append(try operation()) }
            try arrow(); try need("("); var outputs: [String] = []; while !take(")") { outputs.append(try word()); _ = take(",") }
            return Block(inputs: inputs, outputs: outputs, operations: all)
        }
        private mutating func operation() throws -> Operation {
            var outputs: [(name: String, kind: Tensor.Kind?)] = [], type = ""; let from = at
            // An operation without a result begins with its name.
            type = try word()
            if next() != 40 { at = from; repeat { let k = try kind(); outputs.append((try word(), k.isList || k.code == 2 || k.code == 0 ? nil : Code.kind(k.code))) } while take(","); try need("="); type = try word() }
            var inputs: [String: [Argument]] = [:]
            func add(_ name: String, _ value: [Argument]) { if name != "name" { inputs[name] = value } }
            try need("("); while !take(")") { let name = try word(); try need("="); add(name, try argument()); _ = take(",") }
            if take("[") { while !take("]") { let name = try word(); try need("="); add(name, try argument()); _ = take(",") } }
            var blocks: [Block] = []; while next() != 59 { _ = take(","); blocks.append(try block(next() == 40 ? parameters() : [])) }
            try need(";"); return Operation(type: type, inputs: inputs, outputs: outputs, blocks: blocks)
        }

        // MARK: Values
        private mutating func kind() throws -> Kind {
            let name = try word()
            switch name {
            case "tensor":
                try need("<"); var out = Kind(code: Self.codes[try word()] ?? 0); try need(","); try need("[")
                while !take("]") { if take("?") { out.shape.append(0) } else { out.shape.append(Int(try word()) ?? 0) }; _ = take(",") }; try need(">"); return out
            case "state": try need("<"); let out = try kind(); try need(">"); return out
            case "list": try need("<"); var out = try kind(); out.isList = true; try need(","); if !take("?") { _ = try word() }; try need(">"); return out
            case "dict", "tuple": try skip("<", ">"); return Kind()
            default: guard let code = Self.codes[name] else { throw wrong("a type, not \(name),") }; return Kind(code: code)
            }
        }
        /// What an operation gets: a name, a value with its type, or several in parentheses
        private mutating func argument() throws -> [Argument] {
            if take("(") { var all: [Argument] = []; while !take(")") { all += try argument(); _ = take(",") }; return all }
            let from = at, name = try word(), c = next(); if c != 40 && c != 60 { return [.name(name)] }
            at = from; return [.value(try value(kind()))]
        }
        private mutating func value(_ type: Kind) throws -> Thing {
            if type.code == 0 || type.isList { if next() == 40, !type.isList { try skip("(", ")"); return .texts([]) } }
            try need("(")
            if next() == 66 {
                _ = try word(); try need("("); var path = "", offset = 0
                while !take(")") { let name = try word(); try need("="); let v = try value(kind()); if name == "path", case .texts(let t) = v { path = t.first ?? "" } else if name == "offset", let t = v.tensor { offset = Tensor.whole(t.p[0]) }; _ = take(",") }
                try need(")"); path = path.replacingOccurrences(of: "@model_path/", with: ""); if files[path] == nil { files[path] = try weights(path) }
                return try Code.stored(files[path]!, offset, type.code, type.shape)
            }
            if type.code == 2 { var all: [String] = []; while !take(")") { if next() == 34 { all.append(try quoted()) } else { at += 1 } }; return .texts(all) }
            var all: [Float] = []
            while !take(")") {
                switch next() {
                case 91, 93, 44: at += 1
                case 0: throw wrong(")")
                default: let w = try word(); guard let v = w == "true" ? 1 : w == "false" ? 0 : Float(w) else { throw wrong("a number, not \(w),") }; all.append(v)
                }
            }
            let out = Tensor(type.shape, Code.kind(type.code)), n = out.count; guard all.count == n || all.count == 1 else { throw broken("The model's program has \(all.count) numbers for \(type.shape)") }
            for i in 0..<n { out.p[i] = all.count == n ? all[i] : all[0] }; return .numbers(out)
        }
    }
}

/// What coremldata.bin in a finished model holds, after a few words of its own: the description of the model and, if the model sorts
/// things into classes, their names and which result has a number for each of them
struct Finished {
    let about: Message
    private var classes: Thing?, scores = ""

    init?(_ folder: URL) {
        guard let data = try? Data(contentsOf: folder.appendingPathComponent("coremldata.bin")) else { return nil }
        let all = [UInt8](data); var at = 8, found: Message?
        func number(_ at: Int) -> Int? { at >= 0 && at + 8 <= all.count ? (0..<8).reduce(0) { $0 | Int(all[at + $1]) << (8 * $1) } : nil }
        while at < 256, found == nil {
            defer { at += 1 }
            guard let size = number(at), size > 4, size <= all.count - at - 8 else { continue }
            let run = all[(at + 8)..<(at + 8 + size)]
            guard let m = try? Message(run), m.has(1) || m.has(20), (try? m.messages(m.has(1) ? 1 : 20))?.first?.text(1).isEmpty == false else { continue }
            // A model file has the description in its field 2.
            var length: [UInt8] = [], rest = size; repeat { length.append(UInt8(rest & 127) | (rest > 127 ? 128 : 0)); rest >>= 7 } while rest > 0
            found = try? Message(([0x12] + length + run)[...]); at += 7 + size
        }
        guard let found else { return nil }; about = found
        func text() -> String? { guard let n = number(at), n >= 0, n <= all.count - at - 8 else { return nil }; defer { at += 8 + n }; return String(decoding: all[(at + 8)..<(at + 8 + n)], as: UTF8.self) }
        guard number(at) == 403, let kind = number(at + 8), kind == 100 || kind == 101, let count = number(at + 16), count >= 0, count <= all.count else { return }
        at += 24
        if kind == 100 { var names: [String] = []; for _ in 0..<count { guard let t = text() else { return }; names.append(t) }; classes = .texts(names) } else {
            var places: [Int] = []; for _ in 0..<count { guard let n = number(at) else { return }; places.append(n); at += 8 }; classes = .numbers(Tensor(ints: places))
        }
        scores = text() ?? ""
    }
    /// The program in the folder, with its classes
    func code(_ text: Data, _ weights: @escaping Weights) throws -> Code {
        var code = try Code(text: [UInt8](text), weights: weights); guard let classes else { return code }
        for (name, var main) in code.functions {
            let about = try about.message(2), names = [about.text(11), about.text(12)]
            main.operations.append(.init(type: "classify", inputs: ["probabilities": [.name(scores)], "classes": [.value(classes)]], outputs: names.map { ($0, nil) }, blocks: [])); main.outputs += names; code.functions[name] = main
        }
        return code
    }
}
