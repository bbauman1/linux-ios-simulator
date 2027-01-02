import Foundation

/// An app's own symbol, from the SVG template that the SF Symbols app exports, which asset catalogs keep as a `symbolset`.
@_spi(Host) public struct CustomSymbol: Sendable {
    /// The drawn parts, each with the level of its colour: 0 for the primary one. For a font of 100 points, with the origin at the
    /// leading margin on the baseline.
    public struct Part: Sendable { public var path: Path, level: Int }
    public struct Variant: Sendable { public var parts: [Part], width: CGFloat, ink: CGRect }

    /// Marks names that are looked up here and not among the system's symbols.
    static let prefix = "\u{1}"
    static func isOwn(_ name: String) -> Bool { find(prefix + name) != nil }

    private struct Template: Sendable { var variants: [String: Variant] = [:] }
    nonisolated(unsafe) private static var known: [String: Template?] = [:]
    nonisolated(unsafe) private static var folders: [String: Catalog] = [:]
    private static let lock = NSLock()
    private static let weights = ["Ultralight", "Thin", "Light", "Regular", "Medium", "Semibold", "Bold", "Heavy", "Black"]

    private static func find(_ name: String) -> Template? {
        guard name.hasPrefix(prefix) else { return nil }
        return lock.withLock {
            if let found = known[name] { return found }
            let (short, bundle) = BundledName.split(String(name.dropFirst())), folder = bundle ?? Bundle.main.resourcePath ?? Bundle.main.bundlePath
            let template = catalog(bundle).symbols[short].flatMap { try? String(contentsOfFile: folder + "/Assets.simassets/" + $0, encoding: .utf8) }.flatMap(read)
            known[name] = .some(template)
            return template
        }
    }
    /// The file of each symbol, and the images that are templates, see contracts/compiled-assets.md.
    private static func read(folder: String) -> Catalog {
        struct Index: Decodable {
            struct Entry: Decodable { struct Rendition: Decodable { var file: String }; var renditions: [Rendition] }
            struct Picture: Decodable { var rendering: String? }
            var symbols: [String: Entry]?, images: [String: Picture]?
        }
        guard let data = FileManager.default.contents(atPath: folder + "/index.json"), let index = try? JSONDecoder().decode(Index.self, from: data) else { return Catalog() }
        return Catalog(symbols: (index.symbols ?? [:]).compactMapValues { $0.renditions.first?.file }, templates: Set((index.images ?? [:]).filter { $0.value.rendering == "template" }.keys),
                       originals: Set((index.images ?? [:]).filter { $0.value.rendering == "original" }.keys))
    }
    private struct Catalog: Sendable { var symbols: [String: String] = [:], templates: Set<String> = [], originals: Set<String> = [] }
    /// Call with the lock held. The bundle is nil for the app's own.
    private static func catalog(_ bundle: String?) -> Catalog {
        let folder = bundle ?? Bundle.main.resourcePath ?? Bundle.main.bundlePath
        if let known = folders[folder] { return known }
        let made = read(folder: folder + "/Assets.simassets")
        folders[folder] = made
        return made
    }
    /// Whether the asset catalog says that an image is drawn in the color of the text around it.
    static func isTemplateImage(_ name: String) -> Bool {
        let (short, bundle) = BundledName.split(name)
        return lock.withLock { catalog(bundle).templates.contains(short) }
    }
    /// Whether the asset catalog says that an image keeps its own colors everywhere.
    static func isOriginalImage(_ name: String) -> Bool {
        let (short, bundle) = BundledName.split(name)
        return lock.withLock { catalog(bundle).originals.contains(short) }
    }
    /// The drawing nearest to what is asked for, and how much larger it has to be. Weights are like `ResolvedFont`'s, 400 for regular.
    public static func variant(_ request: SymbolRequest) -> (Variant, times: CGFloat)? {
        guard let template = find(request.name) else { return nil }
        let wanted = min(max(Int((request.font.weight / 100).rounded()), 1), 9) - 1, letters = ["S", "M", "L"], scale = min(max(request.scale, 1), 3) - 1
        // Templates may hold only the small ones. How the sizes compare is a rough figure from the system's symbols.
        let sizes: [CGFloat] = [0.79, 1, 1.28]
        for place in [scale, 1, 0, 2] {
            let near = weights.indices.sorted { (abs($0 - wanted), $0) < (abs($1 - wanted), $1) }
            for weight in near { if let found = template.variants["\(weights[weight])-\(letters[place])"] { return (found, request.font.size / 100 * sizes[scale] / sizes[place]) } }
        }
        return nil
    }
    public static func metrics(_ request: SymbolRequest, scale: CGFloat) -> SymbolMetrics? {
        guard let (variant, times) = variant(request) else { return nil }
        func round(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
        // System symbols have about this much room above and below what is drawn.
        let room = request.font.size * roomAround, ink = variant.ink, width = variant.width * times, height = ink.height * times + 2 * room
        var metrics = SymbolMetrics(size: CGSize(width: round(width), height: round(height)), baseline: round(ink.maxY * times + room))
        if width > 0, height > 0 { metrics.outline = CGRect(x: ink.minX * times / width, y: room / height, width: ink.width * times / width, height: ink.height * times / height) }
        return metrics
    }
    public static let roomAround: CGFloat = 0.06

    // MARK: Reading a template

    private static func read(_ svg: String) -> Template? {
        var template = Template(), open: [(id: String, transform: SymbolTransform)] = [], lines: [String: CGPoint] = [:], parts: [String: [Part]] = [:], origins: [String: CGPoint] = [:]
        // Some editors put each attribute on a line of its own.
        let svg = String(svg.map { $0.isNewline || $0 == "\t" ? " " : $0 })
        for piece in placed(Array(svg.split(separator: "<").dropFirst())) {
            guard let end = piece.lastIndex(of: ">") else { continue }
            let tag = piece[..<end]
            if tag.hasPrefix("/g") { _ = open.popLast(); continue }
            func value(_ name: String) -> Substring? {
                for quote in ["\"", "'"] {
                    if let start = tag.range(of: " \(name)=\(quote)"), let stop = tag[start.upperBound...].firstIndex(of: Character(quote)) { return tag[start.upperBound..<stop] }
                }
                return nil
            }
            func number(_ name: String) -> CGFloat { value(name).flatMap { Double($0.replacingOccurrences(of: "px", with: "")) }.map { CGFloat($0) } ?? 0 }
            let around = open.last?.transform ?? .identity, transform = (value("transform").map(matrix) ?? .identity).concatenating(around)
            if tag.hasPrefix("g ") || tag == "g" {
                let id = value("id").map(String.init) ?? "", outer = open.last?.id ?? ""
                let isVariant = isVariantName(id)
                if isVariant { origins[id] = CGPoint(x: transform.tx, y: transform.ty) }
                if !tag.hasSuffix("/") { open.append((isVariant ? id : isVariantName(outer) ? outer : "", transform)) }
                continue
            }
            if tag.hasPrefix("line"), let id = value("id") { lines[String(id)] = CGPoint(x: number("x1"), y: number("y1")) }
            guard let id = open.last?.id, !id.isEmpty else { continue }
            var path: Path?
            if tag.hasPrefix("path"), let d = value("d") { path = outline(d) }
            else if tag.hasPrefix("circle") { let r = number("r"); path = Path(ellipseIn: CGRect(x: number("cx") - r, y: number("cy") - r, width: 2 * r, height: 2 * r)) }
            else if tag.hasPrefix("ellipse") { let x = number("rx"), y = number("ry"); path = Path(ellipseIn: CGRect(x: number("cx") - x, y: number("cy") - y, width: 2 * x, height: 2 * y)) }
            else if tag.hasPrefix("rect") { path = Path(roundedRect: CGRect(x: number("x"), y: number("y"), width: number("width"), height: number("height")), cornerRadius: number("rx"), style: .circular) }
            guard let path, !path.isEmpty else { continue }
            let kind = value("class") ?? ""
            if kind.contains("SFSymbolsPreviewWireframe") && !kind.contains("hierarchical") && !kind.contains("monochrome") { continue }
            let level = kind.contains(":tertiary") ? 2 : kind.contains(":secondary") ? 1 : 0
            parts[id, default: []].append(Part(path: path.moved(by: transform), level: level))
        }
        // The margins are often given for one drawing only. The others keep the same room beside what is drawn.
        var room: (CGFloat, CGFloat) = (0, 0)
        func box(_ parts: [Part]) -> CGRect { parts.reduce(CGRect.null) { $0.union($1.path.boundingRect) } }
        for (id, drawn) in parts where !drawn.isEmpty {
            let left = lines["left-margin-\(id)"] ?? (id == "Regular-M" ? lines["left-margin"] : nil), right = lines["right-margin-\(id)"] ?? (id == "Regular-M" ? lines["right-margin"] : nil)
            if let left, let right { room = (box(drawn).minX - left.x, right.x - box(drawn).maxX); if id == "Regular-M" { break } }
        }
        for (id, drawn) in parts {
            let ink = box(drawn), letter = String(id.suffix(1))
            guard !ink.isNull else { continue }
            let left = lines["left-margin-\(id)"]?.x ?? ink.minX - room.0, right = lines["right-margin-\(id)"]?.x ?? ink.maxX + room.1
            let baseline = lines["Baseline-\(letter)"]?.y ?? origins[id]?.y ?? ink.maxY, move = SymbolTransform(tx: -left, ty: -baseline)
            template.variants[id] = Variant(parts: drawn.map { Part(path: $0.path.moved(by: move), level: $0.level) }, width: right - left, ink: ink.offsetBy(dx: -left, dy: -baseline))
        }
        return template.variants.isEmpty ? nil : template
    }
    /// Some tools write the artwork once and place it in every weight with `<use>`. Here the drawing takes the place of each.
    private static func placed(_ tags: [Substring]) -> [Substring] {
        guard tags.contains(where: { $0.hasPrefix("use ") }) else { return tags }
        func name(_ tag: Substring, _ attribute: String) -> Substring? { tag.firstRange(of: attribute + "=").map { tag[$0.upperBound...].dropFirst().prefix { $0 != "\"" && $0 != "'" } } }
        var elements: [Substring: ArraySlice<Substring>] = [:]
        for (i, tag) in tags.enumerated() {
            guard let id = name(tag, " id"), elements[id] == nil, !isVariantName(String(id)) else { continue }
            var end = i, depth = 0
            if tag.hasPrefix("g ") && !tag.contains("/>") {
                while end < tags.count { if tags[end].hasPrefix("g ") || tags[end].hasPrefix("g>") { depth += 1 } else if tags[end].hasPrefix("/g") { depth -= 1 }; if depth == 0 { break }; end += 1 }
            }
            elements[id] = tags[i...min(end, tags.count - 1)]
        }
        return tags.flatMap { tag -> [Substring] in
            guard tag.hasPrefix("use "), let id = name(tag, "href"), let drawing = elements[id.dropFirst()] else { return [tag] }
            let transform = name(tag, " transform").map { " transform=\"\($0)\"" } ?? "", x = name(tag, " x") ?? "0", y = name(tag, " y") ?? "0"
            return ["g\(transform)>", "g transform=\"translate(\(x) \(y))\">"] + drawing + ["/g>", "/g>"]
        }
    }
    private static func isVariantName(_ id: String) -> Bool {
        let halves = id.split(separator: "-")
        return halves.count == 2 && ["S", "M", "L"].contains(String(halves[1])) && weights.contains(String(halves[0]))
    }
    private static func matrix(_ text: Substring) -> SymbolTransform {
        guard let open = text.firstIndex(of: "(") else { return .identity }
        let n = numbers(text[text.index(after: open)...]), kind = text[..<open].trimmingCharacters(in: .whitespaces)
        switch kind {
        case "matrix" where n.count >= 6: return SymbolTransform(a: n[0], b: n[1], c: n[2], d: n[3], tx: n[4], ty: n[5])
        case "translate" where !n.isEmpty: return SymbolTransform(tx: n[0], ty: n.count > 1 ? n[1] : 0)
        case "scale" where !n.isEmpty: return SymbolTransform(a: n[0], d: n.count > 1 ? n[1] : n[0])
        default: return .identity
        }
    }
    private static func numbers(_ text: Substring) -> [CGFloat] {
        var result: [CGFloat] = [], current = ""
        func isExponent() -> Bool { current.last == "e" || current.last == "E" }
        func flush() { if let number = Double(current) { result.append(CGFloat(number)) }; current = "" }
        for c in text {
            switch c {
            case "0"..."9", "e", "E": current.append(c)
            case ".": if current.contains("."), !isExponent() { flush() }; current.append(c)
            case "-", "+": if !current.isEmpty, !isExponent() { flush() }; current.append(c)
            default: flush()
            }
        }
        flush()
        return result
    }
    /// The commands of an SVG path. Arcs become straight lines: the SF Symbols app writes none.
    static func outline(_ d: Substring) -> Path {
        var path = Path(), at = CGPoint.zero, start = CGPoint.zero, control: CGPoint?, wasCubic = false, index = d.startIndex
        while index < d.endIndex {
            let command = d[index]
            index = d.index(after: index)
            guard command.isLetter else { continue }
            let end = d[index...].firstIndex { $0.isLetter && $0 != "e" && $0 != "E" } ?? d.endIndex, n = numbers(d[index..<end])
            index = end
            let isRelative = command.isLowercase, kind = Character(command.lowercased()), step = ["m": 2, "l": 2, "h": 1, "v": 1, "c": 6, "s": 4, "q": 4, "t": 2, "a": 7][kind] ?? 0
            if kind == "z" { path.closeSubpath(); at = start; control = nil; continue }
            guard step > 0 else { continue }
            for (round, base) in stride(from: 0, through: n.count - step, by: step).enumerated() {
                func point(_ i: Int) -> CGPoint { CGPoint(x: n[base + i] + (isRelative ? at.x : 0), y: n[base + i + 1] + (isRelative ? at.y : 0)) }
                func mirrored(_ usable: Bool) -> CGPoint { control.flatMap { usable ? CGPoint(x: 2 * at.x - $0.x, y: 2 * at.y - $0.y) : nil } ?? at }
                var next = at, handle: CGPoint?, cubic = false
                switch kind {
                case "m": next = point(0); if round == 0 { path.move(to: next); start = next } else { path.addLine(to: next) }
                case "l": next = point(0); path.addLine(to: next)
                case "h": next.x = n[base] + (isRelative ? at.x : 0); path.addLine(to: next)
                case "v": next.y = n[base] + (isRelative ? at.y : 0); path.addLine(to: next)
                case "c": next = point(4); handle = point(2); cubic = true; path.addCurve(to: next, control1: point(0), control2: point(2))
                case "s": next = point(2); handle = point(0); cubic = true; path.addCurve(to: next, control1: mirrored(wasCubic), control2: point(0))
                case "q": next = point(2); handle = point(0); path.addQuadCurve(to: next, control: point(0))
                case "t": next = point(0); handle = mirrored(!wasCubic); path.addQuadCurve(to: next, control: handle!)
                default: next = point(5); path.addLine(to: next)
                }
                (at, control, wasCubic) = (next, handle, cubic)
            }
        }
        return path
    }
}
/// The core also builds without Core Graphics and its transforms.
private struct SymbolTransform {
    var a: CGFloat = 1, b: CGFloat = 0, c: CGFloat = 0, d: CGFloat = 1, tx: CGFloat = 0, ty: CGFloat = 0
    static let identity = SymbolTransform()
    func apply(_ p: CGPoint) -> CGPoint { CGPoint(x: a * p.x + c * p.y + tx, y: b * p.x + d * p.y + ty) }
    /// First this one, then `o`.
    func concatenating(_ o: Self) -> Self {
        let origin = o.apply(CGPoint(x: tx, y: ty))
        return .init(a: a * o.a + b * o.c, b: a * o.b + b * o.d, c: c * o.a + d * o.c, d: c * o.b + d * o.d, tx: origin.x, ty: origin.y)
    }
}
extension Path { fileprivate func moved(by transform: SymbolTransform) -> Path { mapPoints(transform.apply) } }
