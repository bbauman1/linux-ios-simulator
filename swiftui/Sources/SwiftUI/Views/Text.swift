import Foundation

public struct Text: View, Equatable, Sendable {
    public typealias Body = Never
    public enum TruncationMode: Hashable, Sendable { case head, tail, middle }
    public enum Case: Hashable, Sendable { case uppercase, lowercase }
    public struct LineStyle: Hashable, Sendable {
        public enum Pattern: Hashable, Sendable { case solid, dot, dash }
        public static let single = LineStyle()
        public init(pattern: Pattern = .solid, color: Color? = nil) {}
    }
    enum Modifier: Equatable, Sendable {
        case font(Font?), weight(Font.Weight?), italic(Bool), color(AnyTextStyle), underline(Bool), strikethrough(Bool)
        case kerning(CGFloat), baselineOffset(CGFloat), monospacedDigit, design(Font.Design)
    }
    struct AnyTextStyle: Equatable, Sendable {
        let style: AnyShapeStyle?
        static func == (a: Self, b: Self) -> Bool { valuesMatch(a.style, b.style) }
    }
    indirect enum Storage: Equatable, Sendable {
        case verbatim(String), localized(LocalizedStringKey), concat(Text, Text)
        case date(Date, DateStyle)
    }
    public enum DateStyle: Hashable, Sendable { case time, date, relative, offset, timer }
    var storage: Storage
    var modifiers: [Modifier] = []

    nonisolated init(storage: Storage) { self.storage = storage }
    nonisolated public init(verbatim content: String) { storage = .verbatim(content) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ content: S) { storage = .verbatim(String(content)) }
    nonisolated public init(_ key: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil) { storage = .localized(key) }
    nonisolated public init<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatOutput == String { storage = .verbatim(format.format(input)) }
    nonisolated public init(_ date: Date, style: DateStyle) { storage = .date(date, style) }
    nonisolated public init(_ attributed: AttributedString) { storage = .verbatim(String(attributed.characters)) }

    nonisolated private func with(_ modifier: Modifier) -> Text { var copy = self; copy.modifiers.append(modifier); return copy }
    nonisolated public func font(_ font: Font?) -> Text { with(.font(font)) }
    nonisolated public func fontWeight(_ weight: Font.Weight?) -> Text { with(.weight(weight)) }
    nonisolated public func fontDesign(_ design: Font.Design?) -> Text { with(.design(design ?? .default)) }
    nonisolated public func bold(_ isActive: Bool = true) -> Text { isActive ? with(.weight(.bold)) : self }
    nonisolated public func italic(_ isActive: Bool = true) -> Text { with(.italic(isActive)) }
    nonisolated public func foregroundColor(_ color: Color?) -> Text { with(.color(.init(style: color.map { AnyShapeStyle($0) }))) }
    nonisolated public func foregroundStyle<S: ShapeStyle>(_ style: S) -> Text { with(.color(.init(style: AnyShapeStyle(style)))) }
    nonisolated public func underline(_ isActive: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil) -> Text { with(.underline(isActive)) }
    nonisolated public func strikethrough(_ isActive: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil) -> Text { with(.strikethrough(isActive)) }
    nonisolated public func kerning(_ kerning: CGFloat) -> Text { with(.kerning(kerning)) }
    nonisolated public func tracking(_ tracking: CGFloat) -> Text { with(.kerning(tracking)) }
    nonisolated public func baselineOffset(_ offset: CGFloat) -> Text { with(.baselineOffset(offset)) }
    nonisolated public func monospacedDigit() -> Text { with(.monospacedDigit) }
    nonisolated public static func + (a: Text, b: Text) -> Text { Text(storage: .concat(a, b)) }

    /// Modifiers closest to the string win, as they were applied first.
    private func runs(_ env: EnvironmentValues, outer: [Modifier]) -> [ResolvedText.Run] {
        let all = outer + modifiers.reversed()
        switch storage {
        case .concat(let a, let b): return a.runs(env, outer: all) + b.runs(env, outer: all)
        case .localized(let key):
            return key.segments.flatMap { segment -> [ResolvedText.Run] in
                switch segment {
                case .literal(let string): return [run(string, env, all)]
                case .text(let text): return text.runs(env, outer: all)
                }
            }
        case .verbatim(let string): return [run(string, env, all)]
        case .date(let date, let style): return [run(Self.format(date, style, env), env, all)]
        }
    }
    private func run(_ string: String, _ env: EnvironmentValues, _ modifiers: [Modifier]) -> ResolvedText.Run {
        var font = env.font ?? .body
        var paint = ForegroundStyle().paint(in: env)
        var weight = env.fontWeight, design = env.fontDesign
        var run = ResolvedText.Run(string: "", font: font.resolve(in: env), paint: paint)
        for modifier in modifiers {
            switch modifier {
            case .font(let value): if let value { font = value }
            case .weight(let value): weight = value
            case .italic(let value): font.isItalic = value
            case .design(let value): design = value
            case .monospacedDigit: font.monospacedDigits = true
            case .color(let value): if let style = value.style { paint = style.paint(in: env) }
            case .underline(let value): run.underline = value
            case .strikethrough(let value): run.strikethrough = value
            case .kerning(let value): run.kerning = value
            case .baselineOffset(let value): run.baselineOffset = value
            }
        }
        if let weight { font.weight = weight }
        if let design { font.design = design }
        switch env.textCase {
        case .uppercase: run.string = string.uppercased(with: env.locale)
        case .lowercase: run.string = string.lowercased(with: env.locale)
        case nil: run.string = string
        }
        run.font = font.resolve(in: env)
        run.paint = paint
        return run
    }
    private static func format(_ date: Date, _ style: DateStyle, _ env: EnvironmentValues) -> String {
        let formatter = DateFormatter()
        (formatter.locale, formatter.timeZone, formatter.calendar) = (env.locale, env.timeZone, env.calendar)
        switch style {
        case .time: formatter.timeStyle = .short
        case .date: formatter.dateStyle = .long
        case .relative, .offset, .timer:
            let seconds = Int(abs(date.timeIntervalSinceNow))
            return String(format: "%d:%02d", seconds / 60, seconds % 60)
        }
        return formatter.string(from: date)
    }
    func resolve(in env: EnvironmentValues) -> ResolvedText {
        let runs = runs(env, outer: env.textModifiers).filter { !$0.string.isEmpty }, emptyFont = (env.font ?? .body).resolve(in: env)
        let largest = runs.map(\.font).max { $0.size < $1.size } ?? emptyFont
        var text = ResolvedText(runs: runs, emptyFont: emptyFont,
                     alignment: env.multilineTextAlignment, truncation: env.truncationMode, lineLimit: env.lineLimit,
                     lineSpacing: env.lineSpacing + largest.leading, minimumScaleFactor: env.minimumScaleFactor, isRightToLeft: env.layoutDirection == .rightToLeft, avoidsOrphans: env.avoidsOrphans)
        text.minimumLines = env.minimumLines
        return text
    }
}
private struct TextModifiersKey: EnvironmentKey { static var defaultValue: [Text.Modifier] { [] } }
extension EnvironmentValues { var textModifiers: [Text.Modifier] { get { self[TextModifiersKey.self] } set { self[TextModifiersKey.self] = newValue } } }
extension View {
    /// For every text inside. What a text says itself wins.
    private func texts(_ modifier: Text.Modifier) -> some View { transformEnvironment(\.textModifiers) { $0.append(modifier) } }
    public func italic(_ isActive: Bool = true) -> some View { texts(.italic(isActive)) }
    public func underline(_ isActive: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil) -> some View { texts(.underline(isActive)) }
    public func strikethrough(_ isActive: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil) -> some View { texts(.strikethrough(isActive)) }
    public func kerning(_ kerning: CGFloat) -> some View { texts(.kerning(kerning)) }
    public func tracking(_ tracking: CGFloat) -> some View { texts(.kerning(tracking)) }
    public func baselineOffset(_ offset: CGFloat) -> some View { texts(.baselineOffset(offset)) }
    public func monospacedDigit() -> some View { texts(.monospacedDigit) }
    public func monospaced(_ isActive: Bool = true) -> some View { texts(.design(isActive ? .monospaced : .default)) }
}
private struct OrphanKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var avoidsOrphans: Bool { get { self[OrphanKey.self] } set { self[OrphanKey.self] = newValue } } }
extension Text: PrimitiveView {
    func makeNode(_ context: NodeContext) -> Node {
        let transition = ContentTransitionState()
        return LeafNode(context) { node, view in
            let item = TextItem(id: node.host.itemID(node.id, 0), text: (view as! Text).resolve(in: node.env), engine: node.host.textEngine)
            item.placeholder = node.env.placeholder
            let kind = node.env.contentTransition.kind
            if kind != .identity {
                transition.update(kind)
                item.split = { [unowned host = node.host] in transition.split($0, kind, in: $1, host) }
            }
            return item
        }
    }
}
final class TextItem: LayoutItem {
    let text: ResolvedText, engine: any TextEngine
    /// Draws the text in parts instead, for content transitions.
    var split: ((TextItem, CGRect) -> RenderNode?)?
    /// Draws a block for each line instead.
    var placeholder: Paint?
    private var metrics: [ProposedViewSize: TextMetrics] = [:]
    init(id: Int, text: ResolvedText, engine: any TextEngine) {
        (self.text, self.engine) = (text, engine)
        super.init(id: id)
        traits.textLeading = (text.runs.map(\.font).max { $0.size < $1.size } ?? text.emptyFont).leading
    }
    private func blocks(_ paint: Paint, in rect: CGRect, _ proposal: ProposedViewSize) -> RenderNode {
        let measured = measure(proposal), size = (text.runs.map(\.font).max { $0.size < $1.size } ?? text.emptyFont).size
        let count = max(1, Int(((measured.lastBaseline - measured.firstBaseline) / (size * 1.2 + text.lineSpacing)).rounded()) + 1)
        let step = count > 1 ? (measured.lastBaseline - measured.firstBaseline) / CGFloat(count - 1) : 0
        var path = Path()
        for line in 0..<count where !text.string.isEmpty {
            // The last line of several is usually shorter.
            let width = rect.width * (count > 1 && line == count - 1 ? 0.6 : 1), top = measured.firstBaseline + CGFloat(line) * step - size * 0.8
            path.addRoundedRect(in: CGRect(x: text.isRightToLeft ? rect.width - width : 0, y: top, width: width, height: size), cornerSize: CGSize(width: size / 5, height: size / 5))
        }
        var node = RenderNode(id: id, frame: rect, content: .shape(path, paint, ShapeDrawing()))
        node.opacity = placeholderOpacity
        return node
    }
    private func measure(_ proposal: ProposedViewSize) -> TextMetrics {
        if let known = metrics[proposal] { return known }
        var result = engine.measure(text, in: proposal)
        if text.minimumLines > 1 {
            var room = text
            room.lineLimit = nil
            var run = text.runs.first ?? .init(string: "", font: text.emptyFont, paint: .color(.init(red: 0, green: 0, blue: 0)))
            run.string = Array(repeating: "x", count: text.minimumLines).joined(separator: "\n")
            room.runs = [run]
            result.size.height = max(result.size.height, engine.measure(room, in: .unspecified).size.height)
        }
        metrics[proposal] = result
        return result
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { measure(proposal).size }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        if key == VerticalAlignment.firstTextBaseline.key { return measure(proposal).firstBaseline }
        if key == VerticalAlignment.lastTextBaseline.key { return measure(proposal).lastBaseline }
        return nil
    }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        [placeholder.map { blocks($0, in: rect, proposal) } ?? split?(self, rect) ?? RenderNode(id: id, frame: rect, content: .text(text))]
    }
}

private struct FontWeightKey: EnvironmentKey { static var defaultValue: Font.Weight? { nil } }
private struct FontDesignKey: EnvironmentKey { static var defaultValue: Font.Design? { nil } }
private struct TextCaseKey: EnvironmentKey { static var defaultValue: Text.Case? { nil } }
extension EnvironmentValues {
    var fontWeight: Font.Weight? { get { self[FontWeightKey.self] } set { self[FontWeightKey.self] = newValue } }
    var fontDesign: Font.Design? { get { self[FontDesignKey.self] } set { self[FontDesignKey.self] = newValue } }
    public var textCase: Text.Case? { get { self[TextCaseKey.self] } set { self[TextCaseKey.self] = newValue } }
}
extension View {
    public func fontWeight(_ weight: Font.Weight?) -> some View { environment(\.fontWeight, weight) }
    public func bold(_ isActive: Bool = true) -> some View { environment(\.fontWeight, isActive ? .bold : nil) }
    public func fontDesign(_ design: Font.Design?) -> some View { environment(\.fontDesign, design) }
    public func textCase(_ textCase: Text.Case?) -> some View { environment(\.textCase, textCase) }
}

public struct LocalizedStringKey: Equatable, ExpressibleByStringInterpolation, Sendable {
    enum Segment: Equatable, Sendable { case literal(String), text(Text) }
    var segments: [Segment]
    public init(_ value: String) { segments = [.literal(value)] }
    public init(stringLiteral value: String) { self.init(value) }
    public init(stringInterpolation: StringInterpolation) { segments = stringInterpolation.segments }

    public struct StringInterpolation: StringInterpolationProtocol {
        var segments: [Segment] = []
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {
            if case .literal(let last)? = segments.last { segments[segments.count - 1] = .literal(last + literal) } else { segments.append(.literal(literal)) }
        }
        public mutating func appendInterpolation(_ string: String) { appendLiteral(string) }
        public mutating func appendInterpolation(_ text: Text) { segments.append(.text(text)) }
        public mutating func appendInterpolation<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatOutput == String { appendLiteral(format.format(input)) }
        /// Numbers in localized text are formatted for the locale, so 1234 shows as 1,234.
        public mutating func appendInterpolation<T: BinaryInteger>(_ value: T) { appendLiteral(Int(value).formatted(.number.locale(Locale(identifier: "en_US")))) }
        public mutating func appendInterpolation(_ value: Double) { appendLiteral(String(format: "%f", value)) }
        public mutating func appendInterpolation(_ value: Float) { appendLiteral(String(format: "%f", value)) }
        public mutating func appendInterpolation(_ value: Double, specifier: String) { appendLiteral(String(format: specifier, value)) }
        public mutating func appendInterpolation(_ value: CGFloat, specifier: String) { appendLiteral(String(format: specifier, Double(value))) }
        public mutating func appendInterpolation(_ value: Int, specifier: String) { appendLiteral(String(format: specifier, value)) }
        public mutating func appendInterpolation(_ date: Date, style: Text.DateStyle) { segments.append(.text(Text(date, style: style))) }
        @_disfavoredOverload
        public mutating func appendInterpolation<T>(_ value: T) { appendLiteral(String(describing: value)) }
    }
}

// MARK: - Text engine boundary

/// Text ready to measure and draw.
@_spi(Host) public struct ResolvedText: Hashable, Sendable {
    public struct Run: Hashable, Sendable {
        public var string: String, font: ResolvedFont, paint: Paint
        public var underline = false, strikethrough = false
        public var kerning: CGFloat = 0, baselineOffset: CGFloat = 0
        public init(string: String, font: ResolvedFont, paint: Paint) { (self.string, self.font, self.paint) = (string, font, paint) }
    }
    public var runs: [Run]
    /// Sets the line height when there are no runs.
    public var emptyFont: ResolvedFont
    public var alignment: TextAlignment
    public var truncation: Text.TruncationMode
    public var lineLimit: Int?
    /// Keeps room for this many lines.
    public var minimumLines = 1
    public var lineSpacing: CGFloat
    public var minimumScaleFactor: CGFloat
    public var isRightToLeft: Bool
    /// Keeps a single word from ending up alone on the last line, as alerts do.
    public var avoidsOrphans = false
    public var string: String { runs.map(\.string).joined() }
}
@_spi(Host) public struct TextMetrics: Hashable, Sendable {
    public var size: CGSize, firstBaseline: CGFloat, lastBaseline: CGFloat
    public init(size: CGSize, firstBaseline: CGFloat, lastBaseline: CGFloat) { (self.size, self.firstBaseline, self.lastBaseline) = (size, firstBaseline, lastBaseline) }
}
/// Measures text. The renderer provides the real one, `EstimatedTextEngine` stands in for tests.
@_spi(Host) public protocol TextEngine {
    @MainActor func measure(_ text: ResolvedText, in proposal: ProposedViewSize) -> TextMetrics
    // For editing. Indices count UTF-16 units.
    @MainActor func caret(_ text: ResolvedText, width: CGFloat, _ index: Int) -> CGRect
    @MainActor func selectionRects(_ text: ResolvedText, width: CGFloat, _ range: Range<Int>) -> [CGRect]
    @MainActor func index(_ text: ResolvedText, width: CGFloat, at point: CGPoint) -> Int
}

/// Deterministic text metrics without any font files. Line heights follow the system font's
/// published ratio. Widths come from a coarse table of character classes.
@_spi(Host) public struct EstimatedTextEngine: TextEngine {
    let pixelScale: CGFloat
    public init(pixelScale: CGFloat = 3) { self.pixelScale = pixelScale }

    private func advance(_ c: Character, _ font: ResolvedFont) -> CGFloat {
        if font.design == .monospaced { return font.size * 0.6 }
        let em: CGFloat
        switch c {
        case " ": em = 0.27
        case "i", "l", "j", "I", ".", ",", "'", ":", ";", "!", "|": em = 0.27
        case "f", "t", "r", "(", ")", "-", "/": em = 0.36
        case "m", "w", "M", "W", "@", "%": em = 0.85
        case "0"..."9": em = 0.62
        case "A"..."Z": em = 0.67
        default: em = c.unicodeScalars.first!.value > 0x2E80 ? 1 : 0.54
        }
        return font.size * em * (1 + (CGFloat(font.weight) - 400) / 6000)
    }
    public func measure(_ text: ResolvedText, in proposal: ProposedViewSize) -> TextMetrics {
        func up(_ v: CGFloat) -> CGFloat { (v * pixelScale - 0.001).rounded(.up) / pixelScale }
        let font = text.runs.max { $0.font.size < $1.font.size }?.font ?? text.emptyFont
        let lineHeight = font.size * 1.193359375, ascent = font.size * 0.9521484375
        let limit = max(proposal.width ?? .infinity, 0)
        var widths: [CGFloat] = [], line: CGFloat = 0, word: CGFloat = 0, pendingSpace: CGFloat = 0
        func endWord() {
            guard word > 0 else { return }
            if line > 0, line + pendingSpace + word > limit + 0.01 {
                widths.append(line)
                line = 0
                pendingSpace = 0
            }
            line += pendingSpace + word
            (word, pendingSpace) = (0, 0)
        }
        for run in text.runs {
            for c in run.string {
                let width = advance(c, run.font) + run.kerning
                if c == "\n" {
                    endWord()
                    widths.append(line)
                    (line, pendingSpace) = (0, 0)
                } else if c == " " {
                    endWord()
                    pendingSpace += width
                } else {
                    // A word longer than the line breaks between characters.
                    if word + width > limit + 0.01, word > 0 { endWord(); widths.append(line); line = 0 }
                    word += width
                }
            }
        }
        endWord()
        widths.append(line)
        var lines = widths.count
        if let max = text.lineLimit { lines = min(lines, Swift.max(max, 1)) }
        if let height = proposal.height, height.isFinite { lines = min(lines, max(1, Int(min((height + text.lineSpacing + 0.5) / max(lineHeight + text.lineSpacing, 0.01), 1e6)))) }
        // A truncated last line fills the width it was given.
        let width = lines < widths.count ? limit : widths.prefix(lines).max() ?? 0
        let last = CGFloat(lines - 1) * (lineHeight + text.lineSpacing)
        return TextMetrics(size: CGSize(width: min(up(width), limit), height: up(last + lineHeight)), firstBaseline: ascent, lastBaseline: last + ascent)
    }
}
