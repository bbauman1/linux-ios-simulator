import Foundation

/// Draws texts in its own way, for example letter by letter.
public protocol TextRenderer: Animatable {
    func draw(layout: Text.Layout, in context: inout GraphicsContext)
    func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize
    /// Nothing here cuts drawings off. On iOS 18 it moves the drawing up and to the leading side, as Apple's does.
    var displayPadding: EdgeInsets { get }
}
extension TextRenderer {
    public func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize { text.sizeThatFits(proposal) }
    public var displayPadding: EdgeInsets { EdgeInsets() }
}
public struct TextProxy {
    let item: TextItem
    /// Layout asks on the main thread only.
    public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { nonisolated(unsafe) let item = item; return MainActor.assumeIsolated { item.plainSize(proposal) } }
}
/// Marks parts of a text for a `TextRenderer`.
public protocol TextAttribute: Hashable {}
@_spi(Host) public struct TextAttributes: Hashable, @unchecked Sendable {
    var values: [ObjectIdentifier: AnyHashable] = [:]
    init() {}
    init<T: TextAttribute>(_ value: T) { values[ObjectIdentifier(T.self)] = AnyHashable(value) }
    mutating func merge(_ other: Self) { values.merge(other.values) { $1 } }
    func value<T>(_ type: T.Type) -> T? { values[ObjectIdentifier(type)]?.base as? T }
}

private struct TextRendererKey: EnvironmentKey { static var defaultValue: (any TextRenderer)? { nil } }
extension EnvironmentValues { var textRenderer: (any TextRenderer)? { get { self[TextRendererKey.self] } set { self[TextRendererKey.self] = newValue } } }
private struct TextRendererModifier<T: TextRenderer>: ViewModifier, Animatable {
    var renderer: T
    nonisolated var animatableData: T.AnimatableData { get { renderer.animatableData } set { renderer.animatableData = newValue } }
    func body(content: Content) -> some View { content.environment(\.textRenderer, renderer) }
}
extension View {
    nonisolated public func textRenderer<T: TextRenderer>(_ renderer: T) -> some View { modifier(TextRendererModifier(renderer: renderer)) }
}

extension Text {
    /// The lines of a laid out text. Lines hold runs, and runs hold slices of one character each.
    public struct Layout: RandomAccessCollection, Equatable, Sendable {
        final class Storage: @unchecked Sendable {
            struct Glyph { let range: Range<Int>, rect: CGRect, string: String }
            struct Run { let run: ResolvedText.Run, glyphs: [Glyph] }
            struct Line { let place: TextPlacement.Line, runs: [Run] }
            let text: ResolvedText, lines: [Line], isTruncated: Bool
            init(_ given: TextPlacement) {
                text = given.text
                isTruncated = given.isTruncated
                let characters = Array(given.text.string)
                var rects: [Int: CGRect] = [:], strings: [Int: String] = [:], at = 0
                for (range, rect) in given.characters { rects[range.lowerBound] = rect }
                for c in characters { strings[at] = String(c); at += c.utf16.count }
                var starts: [(ResolvedText.Run, Range<Int>)] = [], place = 0
                for run in given.text.runs { let end = place + run.string.utf16.count; starts.append((run, place..<end)); place = end }
                // At the start or in the middle, the last character that was left out has the place of the dots, and those before it have none.
                if given.isTruncated, given.text.truncation != .tail, let line = given.lines.last {
                    let places = given.characters.filter { line.range.contains($0.range.lowerBound) }.sorted { $0.range.lowerBound < $1.range.lowerBound }
                    let shown = Set(places.filter { $0.rect.width > 0.01 }.map(\.range.lowerBound)), all = strings.keys.filter { line.range.contains($0) && strings[$0] != "\n" }.sorted()
                    if let gap = all.firstIndex(where: { !shown.contains($0) }), let dots = all[gap...].first(where: shown.contains) { strings[dots] = "…"; for index in all[gap...] where index < dots { rects[index] = nil } }
                }
                lines = given.lines.map { line in
                    var runs = starts.compactMap { run, range -> Run? in
                        let part = range.clamped(to: line.range)
                        let glyphs = part.compactMap { index -> Glyph? in
                            guard let string = strings[index], let rect = rects[index], string != "\n" else { return nil }
                            return Glyph(range: index..<index + string.utf16.count, rect: rect, string: string)
                        }
                        return glyphs.isEmpty ? nil : Run(run: run, glyphs: glyphs)
                    }
                    if given.isTruncated, given.text.truncation == .tail, line.range == given.lines.last?.range, let last = runs.last, let end = last.glyphs.last {
                        let dots = Glyph(range: end.range, rect: CGRect(x: end.rect.maxX, y: end.rect.minY, width: Swift.max(line.rect.maxX - end.rect.maxX, 0), height: end.rect.height), string: "…")
                        runs[runs.count - 1] = Run(run: last.run, glyphs: last.glyphs + [dots])
                    }
                    return Line(place: line, runs: runs)
                }
            }
        }
        let storage: Storage
        public var isTruncated: Bool { storage.isTruncated }
        public var startIndex: Int { 0 }
        public var endIndex: Int { storage.lines.count }
        public subscript(index: Int) -> Line { Line(storage: storage, index: index) }
        public static func == (a: Self, b: Self) -> Bool { a.storage === b.storage }

        public struct CharacterIndex: Hashable, Comparable, Strideable, Sendable {
            let offset: Int
            public static func < (a: Self, b: Self) -> Bool { a.offset < b.offset }
            public func distance(to other: Self) -> Int { other.offset - offset }
            public func advanced(by n: Int) -> Self { Self(offset: offset + n) }
        }
        public struct DrawingOptions: OptionSet, Sendable {
            public let rawValue: UInt32
            public init(rawValue: UInt32) { self.rawValue = rawValue }
            public static let disablesSubpixelQuantization = Self(rawValue: 1)
        }
        public struct TypographicBounds: Equatable, Sendable {
            /// The start of the baseline.
            public var origin = CGPoint.zero
            public var width: CGFloat = 0, ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
            public init() {}
            init(x: CGFloat, width: CGFloat, _ line: TextPlacement.Line) {
                origin = CGPoint(x: x, y: line.baseline)
                (self.width, ascent, descent) = (width, line.ascent, line.descent)
            }
            public var rect: CGRect { CGRect(x: origin.x, y: origin.y - ascent, width: width, height: ascent + descent) }
        }
        public struct Line: RandomAccessCollection, Equatable, Sendable {
            let storage: Storage, index: Int
            var line: Storage.Line { storage.lines[index] }
            public var startIndex: Int { 0 }
            public var endIndex: Int { line.runs.count }
            public subscript(position: Int) -> Run { Run(storage: storage, line: index, index: position) }
            public var origin: CGPoint { get { typographicBounds.origin } }
            public var typographicBounds: TypographicBounds { TypographicBounds(x: line.place.rect.minX, width: line.place.rect.width, line.place) }
            public static func == (a: Self, b: Self) -> Bool { a.storage === b.storage && a.index == b.index }
        }
        public struct Run: RandomAccessCollection, Equatable, Sendable {
            let storage: Storage, line: Int, index: Int
            var run: Storage.Run { storage.lines[line].runs[index] }
            public var startIndex: Int { 0 }
            public var endIndex: Int { run.glyphs.count }
            public subscript(position: Int) -> RunSlice { RunSlice(run: self, indices: position..<position + 1) }
            public subscript(bounds: Range<Int>) -> RunSlice { RunSlice(run: self, indices: bounds) }
            public subscript<T: TextAttribute>(key: T.Type) -> T? { run.run.attributes.value(key) }
            public var layoutDirection: LayoutDirection { storage.text.isRightToLeft ? .rightToLeft : .leftToRight }
            public var typographicBounds: TypographicBounds { self[startIndex..<endIndex].typographicBounds }
            public var characterIndices: [CharacterIndex] { self[startIndex..<endIndex].characterIndices }
            public static func == (a: Self, b: Self) -> Bool { a.storage === b.storage && a.line == b.line && a.index == b.index }
        }
        public struct RunSlice: RandomAccessCollection, Equatable, Sendable {
            public var run: Run
            let indices_: Range<Int>
            public init(run: Run, indices: Range<Int>) { (self.run, indices_) = (run, indices) }
            public var startIndex: Int { indices_.lowerBound }
            public var endIndex: Int { indices_.upperBound }
            public subscript(position: Int) -> RunSlice { RunSlice(run: run, indices: position..<position + 1) }
            public subscript(bounds: Range<Int>) -> RunSlice { RunSlice(run: run, indices: bounds) }
            public subscript<T: TextAttribute>(key: T.Type) -> T? { run[key] }
            var glyphs: ArraySlice<Storage.Glyph> { run.run.glyphs[indices_] }
            public var typographicBounds: TypographicBounds {
                let left = glyphs.map(\.rect.minX).min() ?? 0, right = glyphs.map(\.rect.maxX).max() ?? 0
                return TypographicBounds(x: left, width: right - left, run.storage.lines[run.line].place)
            }
            public var characterIndices: [CharacterIndex] { glyphs.map { CharacterIndex(offset: $0.range.lowerBound) } }
        }
    }
}

extension GraphicsContext {
    public func draw(_ line: Text.Layout.Line, options: Text.Layout.DrawingOptions = .init()) { for run in line { draw(run, options: options) } }
    public func draw(_ run: Text.Layout.Run, options: Text.Layout.DrawingOptions = .init()) { draw(run[run.startIndex..<run.endIndex], options: options) }
    public func draw(_ slice: Text.Layout.RunSlice, options: Text.Layout.DrawingOptions = .init()) {
        let place = slice.typographicBounds, string = slice.glyphs.map(\.string).joined()
        guard !string.isEmpty, string != " " else { return }
        var part = slice.run.storage.text
        var run = slice.run.run.run
        run.string = string
        part.runs = [run]
        (part.lineLimit, part.minimumLines, part.minimumScaleFactor, part.alignment, part.avoidsOrphans) = (1, 1, 1, .leading, false)
        let metrics = MainActor.assumeIsolated { host.textEngine.measure(part, in: .unspecified) }
        addMapped([RenderNode(id: 0, frame: CGRect(x: place.origin.x, y: place.origin.y - metrics.firstBaseline, width: metrics.size.width, height: metrics.size.height), content: .text(part))])
    }
}
extension TextItem {
    func drawing(_ renderer: any TextRenderer, _ env: EnvironmentValues, in rect: CGRect, _ context: RenderContext) -> [RenderNode] {
        let recording = GraphicsContext.Recording(), bounds = CGRect(origin: .zero, size: rect.size)
        var graphics = GraphicsContext(bounds: bounds, recording: recording, environment: env, symbols: [:], place: context.moved(by: rect.origin))
        renderer.draw(layout: Text.Layout(storage: .init(engine.placement(text, size: rect.size))), in: &graphics)
        var nodes = recording.nodes, count = 0
        GraphicsContext.number(&nodes) { count += 1; return context.host.itemID(self.id, count) }
        let padding = renderer.displayPadding
        for index in nodes.indices {
            nodes[index].animation = .use(nil)
            if env.systemVersion < 26 { nodes[index].frame.origin.x -= padding.leading; nodes[index].frame.origin.y -= padding.top }
        }
        return nodes
    }
}

extension Text {
    /// The layouts of the texts in a view, for `overlayPreferenceValue` and `backgroundPreferenceValue`.
    public struct LayoutKey: PreferenceKey {
        public struct AnchoredLayout: Equatable, Sendable { public var origin: Anchor<CGPoint>, layout: Text.Layout }
        public static var defaultValue: [AnchoredLayout] { [] }
        public static func reduce(value: inout [AnchoredLayout], nextValue: () -> [AnchoredLayout]) { value += nextValue() }
    }
}
/// Collects the layouts of the texts below a view that asks for them. Working them out takes time, so others go without.
@MainActor final class TextLayouts {
    private struct Entry { let text: ResolvedText, frame: CGRect, layout: Text.Layout }
    private var entries: [Int: Entry] = [:], order: [Int] = [], pass: [Int] = [], isWaiting = false
    var onChange: (() -> Void)?
    nonisolated init() {}
    var value: [Text.LayoutKey.AnchoredLayout] {
        order.compactMap { id in entries[id].map { .init(origin: Anchor(value: $0.frame.origin, tilt: nil, moved: { $0 + $1 }, tilted: { $0.applying($1.values) }), layout: $0.layout) } }
    }
    func add(_ item: TextItem, _ frame: CGRect, _ host: ViewHost) {
        pass.append(item.id)
        var changed = false
        if let old = entries[item.id], old.text == item.text, old.frame.size == frame.size {
            if old.frame != frame { entries[item.id] = Entry(text: old.text, frame: frame, layout: old.layout); changed = true }
        } else {
            entries[item.id] = Entry(text: item.text, frame: frame, layout: Text.Layout(storage: .init(item.engine.placement(item.text, size: frame.size)))); changed = true
        }
        hasNews = hasNews || changed
        collect(host)
    }
    /// Runs with every layout of the view, also when it has no text any more.
    func collect(_ host: ViewHost) {
        if isWaiting { return }
        isWaiting = true
        host.scheduleAfterLayout { [self] in
            let now = pass
            (pass, isWaiting) = ([], false)
            guard hasNews || now != order else { return }
            hasNews = false
            order = now
            entries = entries.filter { now.contains($0.key) }
            onChange?()
        }
    }
    private var hasNews = false
}
private struct TextLayoutsKey: EnvironmentKey { static var defaultValue: [TextLayouts] { [] } }
extension EnvironmentValues { var textLayouts: [TextLayouts] { get { self[TextLayoutsKey.self] } set { self[TextLayoutsKey.self] = newValue } } }
