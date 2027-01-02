import Foundation

/// An app's own symbol: the SVG template that Apple's SF Symbols app exports, made into the file that `symbols/` reads.
/// `contracts/compiled-assets.md` describes the file.
struct SymbolTemplate {
    struct Point { var x, y: Double }
    enum Element { case move(Point), line(Point), quad(Point, Point), cubic(Point, Point, Point), close }
    /// Coordinates are points at a font size of 100, y down from the baseline. Margins are the space beside the drawing.
    struct Variant {
        var elements: [Element]
        var leading = 0.0, trailing = 0.0
        var points: [Point] {
            elements.flatMap { e -> [Point] in
                switch e {
                case .move(let p), .line(let p): [p]
                case .quad(let a, let b): [a, b]
                case .cubic(let a, let b, let c): [a, b, c]
                case .close: []
                }
            }
        }
        func map(_ change: (Point) -> Point) -> Variant {
            var copy = self
            copy.elements = elements.map {
                switch $0 {
                case .move(let p): .move(change(p))
                case .line(let p): .line(change(p))
                case .quad(let a, let b): .quad(change(a), change(b))
                case .cubic(let a, let b, let c): .cubic(change(a), change(b), change(c))
                case .close: .close
                }
            }
            return copy
        }
    }

    static let weights = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"]
    /// How thick lines are, to tell how far a weight is between two others.
    private static let strokes = [5, 8, 12, 16, 18.5, 21.5, 25, 29, 33]
    private static let scales = ["S", "M", "L"], factors = [0.788, 1, 1.299]
    /// Half the height of a capital: symbols grow and shrink around it.
    private static let middle = -35.23

    /// Small, medium and large, each from ultralight to black.
    private(set) var variants: [Variant] = []

    /// Nil if the file has no drawing in it.
    init?(_ path: String) {
        guard let root = XMLTree.read(path) else { return nil }
        var ids: [String: XMLTree] = [:]
        func visit(_ node: XMLTree) {
            if let id = node.attributes["id"], ids[id] == nil { ids[id] = node }
            node.children.forEach(visit)
        }
        visit(root)
        func guide(_ id: String, _ attribute: String) -> Double? { ids[id]?.attributes[attribute].flatMap(Double.init) }

        var drawn: [String: Variant] = [:]
        for (s, scale) in Self.scales.enumerated() {
            // Without guides, all of the group's own coordinates count from the baseline.
            for weight in Self.weights {
                guard let group = ids["\(weight)-\(scale)"] else { continue }
                var elements: [Element] = []
                Self.collect(group, .identity, &elements, named: ids)
                let baseline = guide("Baseline-\(scale)", "y1") ?? Self.transform(group.attributes["transform"]).ty
                var variant = Variant(elements: elements).map { Point(x: $0.x, y: $0.y - baseline) }
                let xs = variant.points.map(\.x)
                guard let left = xs.min(), let right = xs.max() else { continue }
                let own = "\(weight)-\(scale)"
                if let l = guide("left-margin-\(own)", "x1"), let r = guide("right-margin-\(own)", "x1") {
                    (variant.leading, variant.trailing) = (left - l, r - right)
                } else { (variant.leading, variant.trailing) = (.nan, .nan) }
                drawn["\(s)-\(weight)"] = variant
            }
        }
        guard !drawn.isEmpty else { return nil }
        // One pair of guides belongs to one variant. The others get the same space, in proportion.
        var space = (leading: 8.7, trailing: 8.7)
        if let regular = drawn["1-Regular"] ?? drawn["0-Regular"], let l = guide("left-margin", "x1"), let r = guide("right-margin", "x1") {
            let xs = regular.points.map(\.x)
            space = (xs.min()! - l, r - xs.max()!)
        }
        for (key, variant) in drawn where variant.leading.isNaN {
            let factor = Self.factors[Int(key.prefix(1))!]
            drawn[key]!.leading = space.leading * factor
            drawn[key]!.trailing = space.trailing * factor
        }
        for s in 0..<3 {
            // The scale that is drawn, and is nearest.
            let source = [s, 1, 0, 2].first { from in drawn.keys.contains { $0.hasPrefix("\(from)-") } }!
            let factor = Self.factors[s] / Self.factors[source]
            let known = Self.weights.indices.filter { drawn["\(source)-\(Self.weights[$0])"] != nil }
            for w in Self.weights.indices {
                let after = known.first { $0 >= w } ?? known.last!, before = known.last { $0 <= w } ?? known.first!
                let a = drawn["\(source)-\(Self.weights[before])"]!, b = drawn["\(source)-\(Self.weights[after])"]!
                let t = before == after ? 0 : (Self.strokes[w] - Self.strokes[before]) / (Self.strokes[after] - Self.strokes[before])
                var variant = Self.blend(a, b, t) ?? (t < 0.5 ? a : b)
                if factor != 1 {
                    variant = variant.map { Point(x: $0.x * factor, y: Self.middle + ($0.y - Self.middle) * factor) }
                    variant.leading *= factor
                    variant.trailing *= factor
                }
                variants.append(variant)
            }
        }
    }

    /// Between two weights. Nil if they aren't drawn alike.
    private static func blend(_ a: Variant, _ b: Variant, _ t: Double) -> Variant? {
        if t == 0 { return a }
        guard a.elements.count == b.elements.count else { return nil }
        func mix(_ p: Point, _ q: Point) -> Point { Point(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t) }
        var result = Variant(elements: [], leading: a.leading + (b.leading - a.leading) * t, trailing: a.trailing + (b.trailing - a.trailing) * t)
        for pair in zip(a.elements, b.elements) {
            switch pair {
            case (.move(let p), .move(let q)): result.elements.append(.move(mix(p, q)))
            case (.line(let p), .line(let q)): result.elements.append(.line(mix(p, q)))
            case (.quad(let p, let r), .quad(let q, let s)): result.elements.append(.quad(mix(p, q), mix(r, s)))
            case (.cubic(let p, let r, let u), .cubic(let q, let s, let v)): result.elements.append(.cubic(mix(p, q), mix(r, s), mix(u, v)))
            case (.close, .close): result.elements.append(.close)
            default: return nil
            }
        }
        return result
    }

    // MARK: Writing

    /// "SYM1", 27 pairs of offset and width, then the outlines. Little-endian, coordinates in 64ths.
    var data: Data {
        var header = Array("SYM1".utf8), body: [UInt8] = []
        func put<T: FixedWidthInteger>(_ v: T, _ to: inout [UInt8]) { withUnsafeBytes(of: v.littleEndian) { to += $0 } }
        func unit(_ v: Double) -> Int16 { Int16(max(-32767, min(32767, (v * 64).rounded()))) }
        let start = 4 + 27 * 8
        var written: [Data: Int] = [:]
        for variant in variants {
            let xs = variant.points.map(\.x), ys = variant.points.map(\.y), shift = variant.leading - xs.min()!
            let moved = variant.map { Point(x: $0.x + shift, y: $0.y) }
            var outline: [UInt8] = [], verbs: [UInt8] = []
            for e in moved.elements {
                switch e { case .move: verbs.append(0); case .line: verbs.append(1); case .quad: verbs.append(2); case .cubic: verbs.append(3); case .close: verbs.append(4) }
            }
            let points = moved.points
            // The counts have 16 bits. No real symbol comes near.
            guard points.count * 2 <= 65535, verbs.count <= 65535 else { return Data() }
            for v in [variant.leading, ys.min()!, xs.max()! + shift, ys.max()!] { put(unit(v), &outline) }
            put(UInt16(verbs.count), &outline)
            put(UInt16(points.count * 2), &outline)
            put(UInt16(0), &outline)  // no badge
            for p in points { put(unit(p.x), &outline); put(unit(p.y), &outline) }
            outline += verbs
            while outline.count % 4 != 0 { outline.append(0) }
            let key = Data(outline), at = written[key] ?? start + body.count
            if written[key] == nil { written[key] = at; body += outline }
            put(UInt32(at), &header)
            put(Int32(((xs.max()! + shift + variant.trailing) * 64).rounded()), &header)
        }
        return Data(header + body)
    }

    /// Writes the symbols of a catalog, names the new files in the catalog, and removes those of symbols that are gone.
    static func write(_ symbols: inout [String: CompiledAssets.Image], from sources: [String: String], into output: String) throws -> [Diagnostic] {
        var warnings: [Diagnostic] = [], made: Set<String> = []
        let folder = output.appending(path: "symbols")
        for (name, symbol) in symbols.sorted(by: { $0.key < $1.key }) {
            guard var rendition = symbol.renditions.first, let source = sources[rendition.file] else { symbols[name] = nil; continue }
            guard let data = SymbolTemplate(source)?.data, !data.isEmpty else {
                warnings.append(Diagnostic(severity: .warning, message: "cannot find a symbol's drawing in this file", path: source, line: nil))
                symbols[name] = nil
                continue
            }
            // A name can be that of a folder, too.
            let file = name.replacingOccurrences(of: "/", with: ":")
            try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
            try Files.writeIfChanged(data, to: folder.appending(path: file))
            made.insert(file)
            rendition.outline = "symbols/" + file
            symbols[name]!.renditions = [rendition]
        }
        for old in (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [] where !made.contains(old) {
            try FileManager.default.removeItem(atPath: folder.appending(path: old))
        }
        return warnings
    }

    /// Some tools draw a shape once and only point to it from each weight, `<use xlink:href="#shape"/>`. Everything that reads a
    /// symbol, here and in the frameworks, expects the shapes themselves, so they are put in place of the pointers.
    static func writeWithoutUses(_ files: inout [String: String], of symbols: [String: CompiledAssets.Image], into output: String) throws {
        for rendition in symbols.values.flatMap(\.renditions) {
            guard let source = files[rendition.file], let text = readText(source), let plain = withoutUses(text) else { continue }
            let made = output.appending(path: rendition.file)
            try FileManager.default.createDirectory(atPath: made.deletingLastPathComponent, withIntermediateDirectories: true)
            try Files.writeIfChanged(plain, to: made)
            files[rendition.file] = made
        }
    }

    static func withoutUses(_ text: String) -> String? {
        guard text.contains("<use") else { return nil }
        func value(_ name: String, _ tag: Substring) -> String? {
            for quote in ["\"", "'"] {
                if let start = tag.range(of: " \(name)=\(quote)"), let end = tag.range(of: quote, range: start.upperBound..<tag.endIndex) { return String(tag[start.upperBound..<end.lowerBound]) }
            }
            return nil
        }
        /// The whole element with an id, its end included.
        func element(_ id: String, in text: String) -> Substring? {
            guard let place = text.range(of: " id=\"\(id)\"") ?? text.range(of: " id='\(id)'"), let start = text.range(of: "<", options: .backwards, range: text.startIndex..<place.lowerBound),
                  var end = text.range(of: ">", range: place.upperBound..<text.endIndex) else { return nil }
            let name = text[start.upperBound...].prefix { !$0.isWhitespace && $0 != ">" && $0 != "/" }
            var depth = text[..<end.lowerBound].hasSuffix("/") ? 0 : 1
            while depth > 0 {
                guard let next = text.range(of: "<", range: end.upperBound..<text.endIndex), let close = text.range(of: ">", range: next.upperBound..<text.endIndex) else { return nil }
                let tag = text[next.upperBound..<close.lowerBound]
                if tag.hasPrefix("/" + name) { depth -= 1 } else if tag.prefix(while: { !$0.isWhitespace && $0 != "/" }) == name, !tag.hasSuffix("/") { depth += 1 }
                end = close
            }
            return text[start.lowerBound..<end.upperBound]
        }
        var result = text
        // A shape can hold pointers itself. One that points to itself doesn't go on forever.
        for _ in 0..<4 where result.contains("<use") {
            let before = result
            result = before.replacing(#/<use\b([^>]*?)(?:/>|>\s*</use>)/#) { match in
                let tag = match.1
                guard let link = value("xlink:href", tag) ?? value("href", tag), link.hasPrefix("#"), let shape = element(String(link.dropFirst()), in: before) else { return "" }
                let moved = "translate(\(value("x", tag) ?? "0") \(value("y", tag) ?? "0"))"
                return "<g transform=\"\(value("transform", tag) ?? "translate(0 0)")\"><g transform=\"\(moved)\">\(shape)</g></g>"
            }
        }
        return result
    }

    // MARK: Reading SVG

    struct Transform {
        var a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = 0.0, ty = 0.0
        static let identity = Transform()
        func apply(_ p: Point) -> Point { Point(x: a * p.x + c * p.y + tx, y: b * p.x + d * p.y + ty) }
        /// `inner` first.
        func of(_ inner: Transform) -> Transform {
            let t = apply(Point(x: inner.tx, y: inner.ty))
            return Transform(a: a * inner.a + c * inner.b, b: b * inner.a + d * inner.b, c: a * inner.c + c * inner.d, d: b * inner.c + d * inner.d, tx: t.x, ty: t.y)
        }
    }

    static func transform(_ text: String?) -> Transform {
        var result = Transform.identity
        for part in (text ?? "").split(separator: ")") {
            let halves = part.split(separator: "(")
            guard halves.count == 2 else { continue }
            var numbers = Scanner(String(halves[1]))
            var v: [Double] = []
            while let n = numbers.number() { v.append(n) }
            var t = Transform.identity
            switch (halves[0].trimmingCharacters(in: CharacterSet(charactersIn: ", \n\t")), v.count) {
            case ("matrix", 6): t = Transform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5])
            case ("translate", 1...): (t.tx, t.ty) = (v[0], v.count > 1 ? v[1] : 0)
            case ("scale", 1...): (t.a, t.d) = (v[0], v.count > 1 ? v[1] : v[0])
            case ("rotate", 1...):
                let r = v[0] * .pi / 180, x = v.count > 2 ? v[1] : 0, y = v.count > 2 ? v[2] : 0
                t = Transform(tx: x, ty: y).of(Transform(a: cos(r), b: sin(r), c: -sin(r), d: cos(r))).of(Transform(tx: -x, ty: -y))
            default: break
            }
            result = result.of(t)
        }
        return result
    }

    /// `named` has what a `<use>` can draw: some tools write the artwork once, and place it for every weight.
    private static func collect(_ node: XMLTree, _ outer: Transform, _ elements: inout [Element], named: [String: XMLTree], depth: Int = 0) {
        let t = outer.of(transform(node.attributes["transform"])), a = node.attributes
        func n(_ name: String) -> Double { a[name].flatMap { Double($0) } ?? 0 }
        var own: [Element] = []
        switch node.name {
        case "path": own = path(a["d"] ?? "")
        case "rect":
            let (x, y, w, h) = (n("x"), n("y"), n("width"), n("height"))
            let rx = min(a["rx"] == nil ? n("ry") : n("rx"), w / 2), ry = min(a["ry"] == nil ? n("rx") : n("ry"), h / 2)
            own = rx > 0 && ry > 0
                ? path("M\(x + rx) \(y)H\(x + w - rx)A\(rx) \(ry) 0 0 1 \(x + w) \(y + ry)V\(y + h - ry)A\(rx) \(ry) 0 0 1 \(x + w - rx) \(y + h)H\(x + rx)A\(rx) \(ry) 0 0 1 \(x) \(y + h - ry)V\(y + ry)A\(rx) \(ry) 0 0 1 \(x + rx) \(y)Z")
                : path("M\(x) \(y)h\(w)v\(h)h\(-w)Z")
        case "circle", "ellipse":
            let rx = node.name == "circle" ? n("r") : n("rx"), ry = node.name == "circle" ? rx : n("ry"), x = n("cx"), y = n("cy")
            own = path("M\(x - rx) \(y)A\(rx) \(ry) 0 0 1 \(x + rx) \(y)A\(rx) \(ry) 0 0 1 \(x - rx) \(y)Z")
        case "polygon": own = path("M\(a["points"] ?? "")Z")
        case "use":
            if depth < 8, let name = a["xlink:href"] ?? a["href"], let drawing = named[String(name.dropFirst())] {
                collect(drawing, t.of(Transform(tx: n("x"), ty: n("y"))), &elements, named: named, depth: depth + 1)
            }
        default: break
        }
        elements += Variant(elements: own).map(t.apply).elements
        for child in node.children { collect(child, t, &elements, named: named, depth: depth) }
    }

    private struct Scanner {
        private let bytes: [UInt8]
        private var i = 0
        init(_ text: String) { bytes = Array(text.utf8) }
        private mutating func skip() { while i < bytes.count, bytes[i] == 44 || bytes[i] <= 32 { i += 1 } }
        /// A letter, if that is what comes next.
        mutating func command() -> Character? {
            skip()
            guard i < bytes.count, (bytes[i] | 32) >= 97, (bytes[i] | 32) <= 122 else { return nil }
            i += 1
            return Character(UnicodeScalar(bytes[i - 1]))
        }
        /// The flags of an arc may stand together without spaces.
        mutating func flag() -> Double? {
            skip()
            guard i < bytes.count, bytes[i] == 48 || bytes[i] == 49 else { return nil }
            i += 1
            return Double(bytes[i - 1] - 48)
        }
        mutating func number() -> Double? {
            skip()
            let start = i
            var hasDot = false
            while i < bytes.count {
                let c = bytes[i]
                if c >= 48 && c <= 57 {} else if c == 43 || c == 45 { if i != start, bytes[i - 1] | 32 != 101 { break } }
                else if c == 46 { if hasDot { break }; hasDot = true }
                else if c | 32 == 101, i > start { hasDot = true } else { break }
                i += 1
            }
            let value = Double(String(decoding: bytes[start..<i], as: UTF8.self))
            if value == nil { i = start }
            return value
        }
    }

    static func path(_ text: String) -> [Element] {
        var scanner = Scanner(text), result: [Element] = [], command: Character = "M"
        var at = Point(x: 0, y: 0), start = at, control: Point?, isCubic = false
        while true {
            if let next = scanner.command() { command = next } else if command.lowercased() == "z" { return result }
            let relative = command.isLowercase, origin = at
            func values(_ count: Int) -> [Double]? {
                var v: [Double] = []
                for _ in 0..<count { guard let n = scanner.number() else { return nil }; v.append(n) }
                return v
            }
            func points(_ count: Int) -> [Point]? {
                values(count * 2).map { v in (0..<count).map { Point(x: v[2 * $0] + (relative ? origin.x : 0), y: v[2 * $0 + 1] + (relative ? origin.y : 0)) } }
            }
            // The control point before, mirrored, where the last command was of the same kind.
            func mirrored(_ cubic: Bool) -> Point { control.flatMap { cubic == isCubic ? Point(x: 2 * at.x - $0.x, y: 2 * at.y - $0.y) : nil } ?? at }
            var nextControl: Point?
            switch command.uppercased() {
            case "M":
                guard let p = points(1) else { return result }
                (at, start) = (p[0], p[0])
                result.append(.move(at))
                command = relative ? "l" : "L"
            case "L":
                guard let p = points(1) else { return result }
                at = p[0]
                result.append(.line(at))
            case "H":
                guard let v = values(1) else { return result }
                at.x = v[0] + (relative ? origin.x : 0)
                result.append(.line(at))
            case "V":
                guard let v = values(1) else { return result }
                at.y = v[0] + (relative ? origin.y : 0)
                result.append(.line(at))
            case "C", "S":
                let smooth = command.uppercased() == "S"
                guard var p = points(smooth ? 2 : 3) else { return result }
                if smooth { p.insert(mirrored(true), at: 0) }
                result.append(.cubic(p[0], p[1], p[2]))
                (nextControl, at, isCubic) = (p[1], p[2], true)
            case "Q", "T":
                let smooth = command.uppercased() == "T"
                guard var p = points(smooth ? 1 : 2) else { return result }
                if smooth { p.insert(mirrored(false), at: 0) }
                result.append(.quad(p[0], p[1]))
                (nextControl, at, isCubic) = (p[0], p[1], false)
            case "A":
                guard let r = values(3), let large = scanner.flag(), let sweep = scanner.flag(), let p = points(1) else { return result }
                result += arc(from: at, to: p[0], rx: abs(r[0]), ry: abs(r[1]), angle: r[2] * .pi / 180, large: large == 1, sweep: sweep == 1)
                at = p[0]
            case "Z":
                result.append(.close)
                at = start
            default: return result
            }
            control = nextControl
        }
    }

    /// The conversion that the SVG specification describes, in quarter turns.
    private static func arc(from: Point, to: Point, rx: Double, ry: Double, angle: Double, large: Bool, sweep: Bool) -> [Element] {
        guard rx > 0, ry > 0, from.x != to.x || from.y != to.y else { return [.line(to)] }
        let c = cos(angle), s = sin(angle), dx = (from.x - to.x) / 2, dy = (from.y - to.y) / 2
        let x = c * dx + s * dy, y = c * dy - s * dx, grow = max(1, (x * x / (rx * rx) + y * y / (ry * ry)).squareRoot())
        let a = rx * grow, b = ry * grow
        let below = a * a * y * y + b * b * x * x
        let k = (large == sweep ? -1 : 1) * (max(0, a * a * b * b - below) / below).squareRoot()
        let cx = k * a * y / b, cy = -k * b * x / a
        let middle = Point(x: c * cx - s * cy + (from.x + to.x) / 2, y: s * cx + c * cy + (from.y + to.y) / 2)
        let first = atan2((y - cy) / b, (x - cx) / a)
        var turn = atan2((-y - cy) / b, (-x - cx) / a) - first
        if sweep, turn < 0 { turn += 2 * .pi } else if !sweep, turn > 0 { turn -= 2 * .pi }
        let count = max(1, Int((abs(turn) / (.pi / 2) - 1e-9).rounded(.up))), step = turn / Double(count), h = 4 / 3 * tan(step / 4)
        func at(_ t: Double, _ along: Double) -> Point {
            let u = a * (cos(t) - along * sin(t)), v = b * (sin(t) + along * cos(t))
            return Point(x: c * u - s * v + middle.x, y: s * u + c * v + middle.y)
        }
        return (0..<count).map { i in
            let t = first + Double(i) * step, end = t + step
            return .cubic(at(t, h), at(end, -h), i == count - 1 ? to : at(end, 0))
        }
    }
}
