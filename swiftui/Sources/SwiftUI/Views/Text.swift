import Foundation

public struct Text: Equatable, Sendable {
    public typealias Body = Never
    public enum TruncationMode: Hashable, Sendable { case head, tail, middle }
    public enum Case: Hashable, Sendable { case uppercase, lowercase }
    public struct LineStyle: Hashable, Sendable {
        public enum Pattern: Hashable, Sendable { case solid, dot, dash, dashDot, dashDotDot }
        var pattern: Pattern, color: Color?
        public var _pattern: Pattern { pattern }  // for NSUnderlineStyle
        public static let single = LineStyle()
        public init(pattern: Pattern = .solid, color: Color? = nil) { (self.pattern, self.color) = (pattern, color) }
    }
    enum Modifier: Equatable, Sendable {
        case font(Font?), weight(Font.Weight?), italic(Bool), color(AnyTextStyle), underline(LineStyle?), strikethrough(LineStyle?)
        case kerning(CGFloat), baselineOffset(CGFloat), monospacedDigit, design(Font.Design), width(Font.Width), spoken(Text), link(URL), background(Color), attribute(TextAttributes), scale(Text.Scale)
    }
    struct AnyTextStyle: Equatable, Sendable {
        let style: AnyShapeStyle?
        static func == (a: Self, b: Self) -> Bool { valuesMatch(a.style, b.style) }
    }
    indirect enum Storage: Equatable, Sendable {
        case verbatim(String), localized(LocalizedStringKey, table: String?, bundle: Bundle?), concat(Text, Text)
        case attributed(AttributedString), image(Image)
        case date(Date, DateStyle), timer(TimerInterval), live(LiveValue)
    }
    public enum DateStyle: Hashable, Sendable { case time, date, relative, offset, timer }
    var storage: Storage
    var modifiers: [Modifier] = []

    nonisolated init(storage: Storage) { self.storage = storage }
    nonisolated public init(_ image: Image) { storage = .image(image) }
    nonisolated public init(verbatim content: String) { storage = .verbatim(content) }
    @_disfavoredOverload
    nonisolated public init<S: StringProtocol>(_ content: S) { storage = .verbatim(String(content)) }
    nonisolated public init(_ key: LocalizedStringKey, tableName: String? = nil, bundle: Bundle? = nil, comment: StaticString? = nil) { storage = .localized(key, table: tableName, bundle: bundle) }
    nonisolated public init<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatOutput == String { storage = .verbatim(format.format(input)) }
    /// Apple has one for value types and one for objects.
    nonisolated public init<Subject>(_ subject: Subject, formatter: Formatter) { storage = .verbatim(formatter.string(for: subject) ?? "") }
    nonisolated public init(_ date: Date, style: DateStyle) { storage = .date(date, style) }
    /// Counts through the range, once a second, and stands still at its end or at `pauseTime`.
    nonisolated public init(timerInterval: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true) {
        storage = .timer(TimerInterval(range: timerInterval, pause: pauseTime, countsDown: countsDown, showsHours: showsHours))
    }
    nonisolated public init(_ interval: DateInterval) { self.init(interval.start...interval.end) }
    nonisolated public init(_ dates: ClosedRange<Date>) { storage = .verbatim(dates.lowerBound.formatted(date: .omitted, time: .shortened) + " – " + dates.upperBound.formatted(date: .omitted, time: .shortened)) }
    // Attributed strings can be literals too, but a literal is a key to look up.
    @_disfavoredOverload nonisolated public init(_ attributed: AttributedString) { storage = .attributed(attributed) }

    nonisolated func with(_ modifier: Modifier) -> Text { var copy = self; copy.modifiers.append(modifier); return copy }
    nonisolated public func font(_ font: Font?) -> Text { with(.font(font)) }
    nonisolated public func fontWeight(_ weight: Font.Weight?) -> Text { with(.weight(weight)) }
    nonisolated public func fontDesign(_ design: Font.Design?) -> Text { with(.design(design ?? .default)) }
    nonisolated public func bold(_ isActive: Bool = true) -> Text { isActive ? with(.weight(.bold)) : self }
    nonisolated public func italic(_ isActive: Bool = true) -> Text { with(.italic(isActive)) }
    nonisolated public func foregroundColor(_ color: Color?) -> Text { with(.color(.init(style: color.map { AnyShapeStyle($0) }))) }
    nonisolated public func foregroundStyle<S: ShapeStyle>(_ style: S) -> Text { with(.color(.init(style: AnyShapeStyle(style)))) }
    nonisolated public func underline(_ isActive: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil) -> Text { with(.underline(isActive ? LineStyle(pattern: pattern, color: color) : nil)) }
    nonisolated public func strikethrough(_ isActive: Bool = true, pattern: LineStyle.Pattern = .solid, color: Color? = nil) -> Text { with(.strikethrough(isActive ? LineStyle(pattern: pattern, color: color) : nil)) }
    /// Marks this text for a `TextRenderer`.
    nonisolated public func customAttribute<T: TextAttribute>(_ value: T) -> Text { with(.attribute(TextAttributes(value))) }
    nonisolated public func kerning(_ kerning: CGFloat) -> Text { with(.kerning(kerning)) }
    nonisolated public func tracking(_ tracking: CGFloat) -> Text { with(.kerning(tracking)) }
    nonisolated public func baselineOffset(_ offset: CGFloat) -> Text { with(.baselineOffset(offset)) }
    nonisolated public func monospacedDigit() -> Text { with(.monospacedDigit) }
    nonisolated public func monospaced(_ isActive: Bool = true) -> Text { isActive ? with(.design(.monospaced)) : self }
    /// Read out instead of this text, also where it is part of a longer one.
    nonisolated public func accessibilityLabel(_ label: Text) -> Text { with(.spoken(label)) }
    nonisolated public func accessibilityLabel(_ key: LocalizedStringKey) -> Text { with(.spoken(Text(key))) }
    @_disfavoredOverload nonisolated public func accessibilityLabel<S: StringProtocol>(_ label: S) -> Text { with(.spoken(Text(label))) }
    // Nothing reads texts out here, so how to do that changes nothing.
    nonisolated public func speechAlwaysIncludesPunctuation(_ value: Bool = true) -> Text { self }
    nonisolated public func speechSpellsOutCharacters(_ value: Bool = true) -> Text { self }
    nonisolated public func speechAdjustedPitch(_ value: Double) -> Text { self }
    nonisolated public func speechAnnouncementsQueued(_ value: Bool = true) -> Text { self }
    nonisolated public static func + (a: Text, b: Text) -> Text { Text(storage: .concat(a, b)) }

    /// Modifiers closest to the string win, as they were applied first.
    @MainActor @preconcurrency private func runs(_ env: EnvironmentValues, outer: [Modifier]) -> [ResolvedText.Run] {
        var runs = shownRuns(env, outer: outer)
        for case .spoken(let label) in modifiers { for index in runs.indices { runs[index].spoken = index == 0 ? label.runs(env, outer: []).map(\.string).joined() : "" } }
        return runs
    }
    @MainActor @preconcurrency private func shownRuns(_ env: EnvironmentValues, outer: [Modifier]) -> [ResolvedText.Run] {
        let all = outer + modifiers.reversed()
        switch storage {
        case .concat(let a, let b): return a.runs(env, outer: all) + b.runs(env, outer: all)
        case .localized(let key, let table, let bundle):
            return key.pieces(table, bundle, env).flatMap { piece -> [ResolvedText.Run] in
                switch piece {
                case .string(let string, let marks): return run(string, env, all + marks)
                case .text(let text, let marks): return text.runs(env, outer: all + marks)
                }
            }
        case .attributed(let written):
            let string = env.textRules?.constrain(written) ?? written
            return string.runs.flatMap { run(String(string[$0.range].characters), env, all + Self.modifiers($0.attributes, env)) }
        case .verbatim(let string): return run(string, env, all)
        case .image(let image):
            var run = run("\u{FFFC}", env, all)[0]
            run.image = image.inline(run.font, run.paint, env)
            return [run]
        case .timer(let timer): return run(timer.text(at: Date()), env, all)
        case .live(let value):
            let string = value.text(at: Date())
            return string.runs.flatMap { run(String(string[$0.range].characters), env, all + Self.modifiers($0.attributes, env)) }
        case .date(let date, let style): return run(Self.format(date, style, env), env, all)
        }
    }
    private func run(_ string: String, _ env: EnvironmentValues, _ modifiers: [Modifier]) -> [ResolvedText.Run] {
        var font = env.font ?? .body
        var paint = ForegroundStyle().paint(in: env)
        var weight = env.fontWeight, design = env.fontDesign, width = env.fontWidth, isSmall = false
        var run = ResolvedText.Run(string: "", font: font.resolve(in: env), paint: paint)
        for modifier in modifiers {
            switch modifier {
            case .font(let value): if let value { font = value.over(env.font) }
            case .weight(let value): weight = value
            case .italic(let value): font.isItalic = value
            case .design(let value): design = value
            case .width(let value): width = value
            case .monospacedDigit: font.monospacedDigits = true
            case .color(let value):
                guard let style = value.style else { break }
                // A text's own `.secondary` is half of the first style, also where there is a second one. Measured on iOS 27.2.
                if style.style is HierarchicalShapeStyle, let leveled = env.foregroundStyle?.style as? LeveledStyles {
                    var env = env
                    env.foregroundStyle = leveled.styles[0]
                    paint = style.paint(in: env)
                } else { paint = style.paint(in: env) }
            case .underline(let value): run.underline = value.map { .init(pattern: $0.pattern, color: $0.color?.resolve(in: env)) }
            case .strikethrough(let value): run.strikethrough = value.map { .init(pattern: $0.pattern, color: $0.color?.resolve(in: env)) }
            case .kerning(let value): run.kerning = value
            case .baselineOffset(let value): run.baselineOffset = value
            case .spoken: break
            case .scale(let value): isSmall = value == .secondary
            case .link(let url): run.link = url
            case .attribute(let value): run.attributes.merge(value)
            case .background(let color): run.background = AnyShapeStyle(color).paint(in: env)
            }
        }
        if let weight { font.weight = weight }
        if let design { font.design = design }
        if let width { font.width = width }
        switch env.textCase {
        case .uppercase: run.string = string.uppercased(with: env.locale)
        case .lowercase: run.string = string.lowercased(with: env.locale)
        case nil: run.string = string
        }
        run.font = font.resolve(in: env)
        if isSmall { run.unscaled = run.font; run.font = run.font.secondary }
        run.paint = paint
        return font.capitals.map { Self.smallCaps(run, $0) } ?? [run]
    }
    /// Our fonts have no small capitals, so these are capitals at about the height that iOS gives them.
    private static func smallCaps(_ run: ResolvedText.Run, _ kind: Font.SmallCaps) -> [ResolvedText.Run] {
        var result: [ResolvedText.Run] = [], wasSmall: Bool?
        for character in run.string {
            let isSmall = character.isLowercase ? kind != .uppercase : character.isUppercase && kind == .uppercase
            if isSmall != wasSmall {
                var part = run
                part.string = ""
                if isSmall { part.font.size *= 0.8 }
                result.append(part)
                wasSmall = isSmall
            }
            result[result.count - 1].string += isSmall ? character.uppercased() : String(character)
            // It is read as it was written.
            if isSmall { result[result.count - 1].spoken = (result[result.count - 1].spoken ?? "") + String(character) }
        }
        return result.isEmpty ? [run] : result
    }
    private static func format(_ date: Date, _ style: DateStyle, _ env: EnvironmentValues) -> String {
        let formats = DateFormats(calendar: env.calendar, locale: env.locale, timeZone: env.timeZone)
        return switch style {
        case .time: formats.string(date, time: .short)
        case .date: formats.string(date, date: .long)
        case .relative, .offset, .timer: LiveDate.text(date, style, env, now: Date())
        }
    }
    /// Shadows and blend modes work for a text as a whole, not for parts of it.
    fileprivate func effects(_ env: EnvironmentValues) -> StyleEffects {
        for case .color(let value) in modifiers { if let style = value.style { return style.effects(in: env) } }
        return ForegroundStyle().effects(in: env)
    }
    @MainActor @preconcurrency func resolve(in env: EnvironmentValues) -> ResolvedText {
        var runs = runs(env, outer: env.textModifiers).filter { !$0.string.isEmpty && ($0.string != "\u{FFFC}" || $0.image != nil) }, emptyFont = (env.font ?? .body).resolve(in: env)
        if let full = runs.compactMap(\.unscaled).max(by: { $0.size < $1.size }) {
            // Takes no width and holds the line open.
            var strut = ResolvedText.Run(string: "\u{200B}", font: full, paint: runs[0].paint)
            strut.spoken = ""
            runs.insert(strut, at: 0)
        }
        let largest = runs.map(\.font).max { $0.size < $1.size } ?? emptyFont
        var text = ResolvedText(runs: runs, emptyFont: emptyFont,
                     alignment: env.alignmentStrategy.alignment(env, runs), truncation: env.truncationMode, lineLimit: env.lineLimit,
                     lineSpacing: env.lineHeight?.spacing(for: largest.size) ?? max(env.lineSpacing, largest.leading) + max(0, env._lineHeightMultiple - 1) * largest.size * 1.2, minimumScaleFactor: env.minimumScaleFactor, isRightToLeft: env.layoutDirection == .rightToLeft, avoidsOrphans: env.avoidsOrphans)
        text.minimumLines = env.minimumLines
        return text
    }
    /// The words alone. Libraries that turn a Text back into a string call it, although Apple doesn't document it.
    public func _resolveText(in environment: EnvironmentValues) -> String { resolve(in: environment).runs.filter { $0.string != "\u{200B}" }.map(\.string).joined() }
}
private struct TextModifiersKey: EnvironmentKey { static var defaultValue: [Text.Modifier] { [] } }
extension EnvironmentValues { var textModifiers: [Text.Modifier] { get { self[TextModifiersKey.self] } set { self[TextModifiersKey.self] = newValue } } }
extension View {
    /// For every text inside. What a text says itself wins.
    private func texts(_ modifier: Text.Modifier) -> some View { changeEnvironment(\.textModifiers, by: modifier) { $0.append(modifier) } }
    nonisolated public func italic(_ isActive: Bool = true) -> some View { texts(.italic(isActive)) }
    nonisolated public func underline(_ isActive: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil) -> some View { texts(.underline(isActive ? .init(pattern: pattern, color: color) : nil)) }
    nonisolated public func strikethrough(_ isActive: Bool = true, pattern: Text.LineStyle.Pattern = .solid, color: Color? = nil) -> some View { texts(.strikethrough(isActive ? .init(pattern: pattern, color: color) : nil)) }
    nonisolated public func kerning(_ kerning: CGFloat) -> some View { texts(.kerning(kerning)) }
    nonisolated public func tracking(_ tracking: CGFloat) -> some View { texts(.kerning(tracking)) }
    nonisolated public func textScale(_ scale: Text.Scale, isEnabled: Bool = true) -> some View { texts(.scale(isEnabled ? scale : .default)) }
    nonisolated public func baselineOffset(_ offset: CGFloat) -> some View { texts(.baselineOffset(offset)) }
    nonisolated public func monospacedDigit() -> some View { texts(.monospacedDigit) }
    nonisolated public func monospaced(_ isActive: Bool = true) -> some View { texts(.design(isActive ? .monospaced : .default)) }
}
/// Whether a word is kept from standing alone on the last line.
private struct OrphanKey: EnvironmentKey { static var defaultValue: Bool { true } }
extension EnvironmentValues { var avoidsOrphans: Bool { get { self[OrphanKey.self] } set { self[OrphanKey.self] = newValue } } }
// In an extension, as Apple does it: extensions of Text in apps then don't belong to the main actor.
extension Text: View, PrimitiveView {
    func makeNode(_ context: NodeContext) -> Node {
        let transition = ContentTransitionState()
        var links: [Interaction] = [], selection: Interaction?
        let live = LiveTextClock()
        return LeafNode(context) { node, view in
            var text = (view as! Text).resolve(in: node.env)
            if node.env.hidesContent { text.redact(node.host.textEngine) }
            let item = TextItem(id: node.host.itemID(node.id, 0), text: text, engine: node.host.textEngine)
            item.placeholder = node.env.placeholder
            live.follow((view as! Text).nextChange(after: Date()), node)
            let env = node.env, urls = item.text.links.map(\.url)
            // Touches in progress hold on to these, so they stay the same.
            while links.count < urls.count { links.append(Interaction()) }
            links.removeLast(links.count - urls.count)
            for (link, url) in zip(links, urls) {
                link.isEnabled = env.isEnabled
                link.onTap = { env.openURL(url) }
            }
            item.links = links
            if env.isTextSelectable, let host = env.editing?.host {
                let interaction = selection ?? Interaction(), string = item.text.string
                selection = interaction
                interaction.onLongPress = { [unowned host, unowned interaction] in
                    guard let (node, origin) = host.place(where: { $0.interaction === interaction }) else { return }
                    host.editing.offerCopy(string, CGRect(origin: origin, size: node.frame.size))
                }
                item.selection = interaction
            }
            if let renderer = env.textRenderer {
                item.drawn = { [unowned item] in item.drawing(renderer, env, in: $0, $1) }
                item.sized = { [unowned item] in renderer.sizeThatFits(proposal: $0, text: TextProxy(item: item)) }
            }
            item.reports = env.textLayouts
            let kind = node.env.contentTransition.kind
            if kind != .identity {
                transition.update(kind)
                item.split = { [unowned host = node.host] in transition.split($0, kind, in: $1, host) }
            }
            return (view as! Text).effects(env).applied(to: item, node)
        }
    }
}
extension ResolvedText {
    /// How wide each hidden character is, for a font of one point. Measured with the page `redacted` of test-apps/29-used-swiftui: what the
    /// characters are makes no difference.
    static let hiddenAdvance: CGFloat = 0.4645
    @MainActor fileprivate mutating func redact(_ engine: any TextEngine) {
        for index in runs.indices where runs[index].image == nil && runs[index].string != "\u{200B}" {
            var run = runs[index]
            run.kerning = 0
            run.string = "xxxxxxxxxx"
            var sample = self
            (sample.runs, sample.lineLimit) = ([run], nil)
            let width = engine.measure(sample, in: .unspecified).size.width / 10
            run.kerning = run.font.size * Self.hiddenAdvance - width
            run.string = String(runs[index].string.map { $0.isNewline ? $0 : "x" })
            runs[index] = run
        }
    }
}
final class TextItem: LayoutItem {
    let text: ResolvedText, engine: any TextEngine
    /// Draws the text in parts instead, for content transitions.
    var split: ((TextItem, CGRect) -> RenderNode?)?
    /// Draws the text with a `TextRenderer`.
    var drawn: ((CGRect, RenderContext) -> [RenderNode])?
    var sized: ((ProposedViewSize) -> CGSize)?
    /// Wants to know where the words are.
    var reports: [TextLayouts] = []
    /// Draws a block for each line instead.
    var placeholder: Paint?
    /// Offers to copy the text.
    var selection: Interaction?
    /// What the links in the text do, in their order.
    var links: [Interaction] = []
    private var metrics: [ProposedViewSize: TextMetrics] = [:]
    init(id: Int, text: ResolvedText, engine: any TextEngine) {
        (self.text, self.engine) = (text, engine)
        super.init(id: id)
        let font = text.runs.map(\.font).max { $0.size < $1.size } ?? text.emptyFont
        traits.textLeading = font.leading
        let edge = TextEdge(size: font.size, leading: font.leading)
        (traits.top, traits.bottom) = (edge, edge)
    }
    private func blocks(_ paint: Paint, in rect: CGRect, _ proposal: ProposedViewSize) -> RenderNode {
        let measured = measure(proposal), size = (text.runs.map(\.font).max { $0.size < $1.size } ?? text.emptyFont).size
        let count = max(1, Int(((measured.lastBaseline - measured.firstBaseline) / (size * 1.2 + text.lineSpacing)).rounded()) + 1)
        let step = count > 1 ? (measured.lastBaseline - measured.firstBaseline) / CGFloat(count - 1) : 0
        var path = Path()
        for line in 0..<count where !text.string.isEmpty {
            // What doesn't fit in the lines before is in the last one.
            let advance = size * ResolvedText.hiddenAdvance, full = max((rect.width / advance).rounded(.down), 1)
            let rest = CGFloat(text.string.count) - full * CGFloat(count - 1)
            let width = min(count == 1 ? CGFloat(text.string.count) * advance : line < count - 1 ? full * advance : max(rest, 1) * advance, rect.width)
            // As high as a capital letter.
            let high = size * 0.705, top = measured.firstBaseline + CGFloat(line) * step - high
            path.addRoundedRect(in: CGRect(x: text.isRightToLeft ? rect.width - width : 0, y: top, width: width, height: high), cornerSize: CGSize(width: 2, height: 2))
        }
        var node = RenderNode(id: id, frame: rect, content: .shape(path, text.runs.last?.paint ?? paint, ShapeDrawing()))
        node.opacity = placeholderOpacity
        return node
    }
    private func measure(_ proposal: ProposedViewSize) -> TextMetrics {
        if let known = metrics[proposal] { return known }
        var result = engine.measure(text, in: proposal)
        // A text without a character has no width, but on iOS it is 14 points high, whatever its font.
        if text.runs.isEmpty { result = TextMetrics(size: CGSize(width: 0, height: 14), firstBaseline: 11, lastBaseline: 11) }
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
    func plainSize(_ proposal: ProposedViewSize) -> CGSize { measure(proposal).size }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { sized?(proposal) ?? plainSize(proposal) }
    override func explicitGuide(_ key: AlignmentKey, _ proposal: ProposedViewSize) -> CGFloat? {
        if key == VerticalAlignment.firstTextBaseline.key { return measure(proposal).firstBaseline }
        if key == VerticalAlignment.lastTextBaseline.key { return measure(proposal).lastBaseline }
        return nil
    }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        if let placeholder { return [blocks(placeholder, in: rect, proposal)] }
        for r in reports { r.add(self, rect.offsetBy(dx: context.origin.x, dy: context.origin.y), context.host) }
        var node = split?(self, rect) ?? RenderNode(id: id, frame: rect, content: .text(text)), number = 20
        if let drawn {
            node = RenderNode(id: id, frame: rect)
            node.children = drawn(rect, context)
            node.accessibility = AccessibilityProperties(element: .ignoreChildren, role: "staticText", label: text.spoken, fieldMargins: EdgeInsets())
        }
        func extra(_ frame: CGRect, _ content: RenderContent = .group) -> RenderNode { number += 1; return RenderNode(id: -id - (number << 41), frame: frame, content: content) }
        if let selection {
            node.interaction = selection
            node.contentShape = Path(CGRect(origin: .zero, size: rect.size))
        }
        for (link, interaction) in zip(text.links, links) {
            let boxes = engine.selectionRects(text, width: rect.width, link.range)
            guard let box = boxes.dropFirst().reduce(boxes.first, { $0?.union($1) }) else { continue }
            // A link over several lines has a box in each.
            for part in boxes.count > 1 ? boxes : [box] {
                var area = extra(part)
                area.interaction = interaction
                area.contentShape = Path(CGRect(origin: .zero, size: part.size))
                node.children.append(area)
            }
        }
        let backs = text.backgrounds.flatMap { back in engine.selectionRects(text, width: rect.width, back.range).map { extra($0, .shape(Path(CGRect(origin: .zero, size: $0.size)), back.paint, ShapeDrawing())) } }
        guard !backs.isEmpty else { return [node] }
        var whole = extra(rect)
        node.frame.origin = .zero
        whole.children = backs + [node]
        return [whole]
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
    nonisolated public func fontWeight(_ weight: Font.Weight?) -> some View { environment(\.fontWeight, weight) }
    nonisolated public func bold(_ isActive: Bool = true) -> some View { environment(\.fontWeight, isActive ? .bold : nil) }
    nonisolated public func fontDesign(_ design: Font.Design?) -> some View { environment(\.fontDesign, design) }
    nonisolated public func textCase(_ textCase: Text.Case?) -> some View { environment(\.textCase, textCase) }
}

// MARK: - Text engine boundary

/// Text ready to measure and draw.
@_spi(Host) public struct ResolvedText: Hashable, Sendable {
    public struct Run: Hashable, Sendable {
        public var string: String, font: ResolvedFont, paint: Paint
        public struct Line: Hashable, Sendable { public var pattern: Text.LineStyle.Pattern, color: Color.Resolved? }
        /// Without a color, the lines have that of the text.
        public var underline: Line?, strikethrough: Line?
        public var kerning: CGFloat = 0, baselineOffset: CGFloat = 0
        /// Drawn instead of the string, which is then one character that stands for it.
        public var image: InlineImage?
        /// The font before `textScale` made it smaller. The line stays as high as with this one.
        var unscaled: ResolvedFont?
        /// Read out instead of the string.
        var spoken: String?
        /// Opens on a tap.
        var link: URL?
        /// Drawn behind the run, as high as its line.
        var background: Paint?
        var attributes = TextAttributes()
        public init(string: String, font: ResolvedFont, paint: Paint) { (self.string, self.font, self.paint) = (string, font, paint) }
    }
    public struct InlineImage: Hashable, Sendable {
        public var source: ImageSource, drawing: ImageDrawing
        /// Baseline is measured up from the bottom edge.
        public var size: CGSize, baseline: CGFloat
        /// Keeps its place in the text without being drawn.
        public var isInvisible = false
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
    /// The places of what runs side by side share, counted in UTF-16 units.
    private func stretches<T: Equatable>(_ key: (Run) -> T?) -> [(T, Range<Int>)] {
        var result: [(T, Range<Int>)] = [], at = 0
        for run in runs {
            let end = at + run.string.utf16.count
            if let value = key(run) {
                if let last = result.last, last.0 == value, last.1.upperBound == at { result[result.count - 1].1 = last.1.lowerBound..<end } else { result.append((value, at..<end)) }
            }
            at = end
        }
        return result
    }
    var links: [(url: URL, range: Range<Int>)] { stretches(\.link).map { (url: $0.0, range: $0.1) } }
    var backgrounds: [(paint: Paint, range: Range<Int>)] { stretches(\.background).map { (paint: $0.0, range: $0.1) } }
    /// Without the characters that stand for images.
    public var spoken: String {
        if runs.contains(where: { $0.spoken != nil }) { return runs.map { $0.spoken ?? ($0.image == nil ? $0.string : "") }.joined() }
        return runs.contains { $0.image != nil } ? runs.filter { $0.image == nil }.map(\.string).joined().trimmingCharacters(in: .whitespaces) : string
    }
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
    /// Where the lines and characters are.
    @MainActor func placement(_ text: ResolvedText, size: CGSize) -> TextPlacement
}
@_spi(Host) public struct TextPlacement {
    public struct Line { public var range: Range<Int>, rect: CGRect, baseline: CGFloat, ascent: CGFloat, descent: CGFloat
        public init(range: Range<Int>, rect: CGRect, baseline: CGFloat, ascent: CGFloat, descent: CGFloat) { (self.range, self.rect, self.baseline, self.ascent, self.descent) = (range, rect, baseline, ascent, descent) }
    }
    /// The text at the size it is drawn in.
    public var text: ResolvedText, lines: [Line], isTruncated: Bool
    /// The box of each character, with its place in UTF-16 units.
    public var characters: [(range: Range<Int>, rect: CGRect)]
    public init(text: ResolvedText, lines: [Line], isTruncated: Bool, characters: [(range: Range<Int>, rect: CGRect)]) { (self.text, self.lines, self.isTruncated, self.characters) = (text, lines, isTruncated, characters) }
    /// The UTF-16 units of each character.
    public static func ranges(_ string: String) -> [Range<Int>] {
        var at = 0
        return string.map { c in defer { at += c.utf16.count }; return at..<at + c.utf16.count }
    }
}
extension TextEngine {
    @MainActor public func placement(_ text: ResolvedText, size: CGSize) -> TextPlacement {
        let metrics = measure(text, in: ProposedViewSize(size)), ascent = metrics.firstBaseline
        var lines: [TextPlacement.Line] = []
        let characters = TextPlacement.ranges(text.string).map { range in (range: range, rect: selectionRects(text, width: size.width, range).first ?? .zero) }
        for (range, rect) in characters {
            if let last = lines.last, abs(last.rect.minY - rect.minY) < 1 {
                lines[lines.count - 1].range = last.range.lowerBound..<range.upperBound
                lines[lines.count - 1].rect = last.rect.union(rect)
            } else { lines.append(.init(range: range, rect: rect, baseline: rect.minY + ascent, ascent: ascent, descent: max(rect.height - ascent, 0))) }
        }
        return TextPlacement(text: text, lines: lines, isTruncated: false, characters: characters)
    }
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
        case "\u{200B}": em = 0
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
