import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#else
private func simulatorLanguages(from available: [String], for wanted: [String]?) -> [String] { Bundle.preferredLocalizations(from: available, forPreferences: wanted) }
#endif

/// Text to look up in the app's translations. `"\(count) posts"` has the key "%lld posts".
public struct LocalizedStringKey: Equatable, ExpressibleByStringInterpolation, Sendable {
    enum Argument: Equatable, Sendable {
        case string(String), int(Int64), unsigned(UInt64), double(Double)
        case text(Text)
    }
    enum Segment: Equatable, Sendable { case literal(String), argument(Argument, specifier: String) }
    var segments: [Segment]
    var texts: [Text] { segments.compactMap { if case .argument(.text(let text), _) = $0 { text } else { nil } } }
    public init(_ value: String) { segments = [.literal(value)] }
    public init(stringLiteral value: String) { self.init(value) }
    public init(stringInterpolation: StringInterpolation) { segments = stringInterpolation.segments }

    public struct StringInterpolation: StringInterpolationProtocol {
        var segments: [Segment] = []
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {
            if case .literal(let last)? = segments.last { segments[segments.count - 1] = .literal(last + literal) } else { segments.append(.literal(literal)) }
        }
        private mutating func add(_ argument: Argument, _ specifier: String = "%@") { segments.append(.argument(argument, specifier: specifier)) }
        public mutating func appendInterpolation(_ string: String) { add(.string(string)) }
        public mutating func appendInterpolation(_ text: Text) { add(.text(text)) }
        public mutating func appendInterpolation(_ image: Image) { add(.text(Text(image))) }
        public mutating func appendInterpolation(accessibilityName color: Color) { add(.string(color.spokenName(in: EnvironmentValues()))) }
        public mutating func appendInterpolation(_ text: AttributedString) { add(.text(Text(text))) }
        public mutating func appendInterpolation<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatOutput == String { add(.string(format.format(input))) }
        public mutating func appendInterpolation<T: BinaryInteger>(_ value: T) {
            let name = MemoryLayout<T>.size < 8 ? T.isSigned ? "%d" : "%u" : T.isSigned ? "%lld" : "%llu"
            add(T.isSigned ? .int(Int64(truncatingIfNeeded: value)) : .unsigned(UInt64(truncatingIfNeeded: value)), name)
        }
        public mutating func appendInterpolation(_ value: Double) { add(.double(value), "%lf") }
        public mutating func appendInterpolation(_ value: CGFloat) { add(.double(Double(value)), "%lf") }
        public mutating func appendInterpolation(_ value: Float) { add(.double(Double(value)), "%f") }
        public mutating func appendInterpolation(_ value: Double, specifier: String) { add(.double(value), specifier) }
        public mutating func appendInterpolation(_ value: Float, specifier: String) { add(.double(Double(value)), specifier) }
        public mutating func appendInterpolation(_ value: CGFloat, specifier: String) { add(.double(Double(value)), specifier) }
        public mutating func appendInterpolation<T: BinaryInteger>(_ value: T, specifier: String) { add(T.isSigned ? .int(Int64(truncatingIfNeeded: value)) : .unsigned(UInt64(truncatingIfNeeded: value)), specifier) }
        public mutating func appendInterpolation(_ value: String, specifier: String) { add(.string(value), specifier) }
        public mutating func appendInterpolation<T>(_ value: T, formatter: Formatter) { add(.string(formatter.string(for: value) ?? String(describing: value))) }
        public mutating func appendInterpolation(timerInterval: ClosedRange<Date>, pauseTime: Date? = nil, countsDown: Bool = true, showsHours: Bool = true) { add(.text(Text(timerInterval: timerInterval, pauseTime: pauseTime, countsDown: countsDown, showsHours: showsHours))) }
        public mutating func appendInterpolation(_ date: Date, style: Text.DateStyle) { add(.text(Text(date, style: style))) }
        @_disfavoredOverload
        public mutating func appendInterpolation<T>(_ value: T) { add(.string(String(describing: value))) }
    }

    // MARK: Looking it up

    var arguments: [Argument] { segments.compactMap { if case .argument(let argument, _) = $0 { argument } else { nil } } }
    var key: String {
        let hasArguments = !arguments.isEmpty
        return segments.map {
            switch $0 {
            case .literal(let text): hasArguments ? text.replacingOccurrences(of: "%", with: "%%") : text
            case .argument(_, let specifier): specifier
            }
        }.joined()
    }
    enum Piece { case string(String, [Text.Modifier]), text(Text, [Text.Modifier]) }

    /// The translation with the arguments in it, or the key itself where there is none.
    @MainActor func pieces(_ table: String?, _ bundle: Bundle?, _ env: EnvironmentValues) -> [Piece] {
        let arguments = arguments
        var used: [Argument] = [], text = ""
        // Arguments stay out of the way of Markdown as characters that no text uses.
        func add(_ argument: Argument, _ specifier: String) {
            // A word that changes with its number has to be part of the text.
            if let mark = text.range(of: "^[", options: .backwards), !text[mark.upperBound...].contains("]") {
                let word: String? = switch argument {
                case .string(let string): string
                case .text(let text): text.resolve(in: env).runs.map(\.string).joined()
                default: nil
                }
                if let word, word.contains(where: \.isLetter), !word.contains(where: { "[]()".contains($0) }) { text += word; return }
            }
            text.unicodeScalars.append(Unicode.Scalar(0xF0000 + UInt32(used.count % 60000))!)
            if case .text = argument { used.append(argument) } else { used.append(.string(Self.format(argument, specifier, env.locale))) }
        }
        if let translation = Self.translation(of: key, table, bundle ?? .main, arguments, env.locale) {
            if arguments.isEmpty { text = translation } else {
                Self.scan(translation, literal: { text += $0 }, placeholder: { index, specifier in
                    if arguments.indices.contains(index) { add(arguments[index], specifier) }
                })
            }
        } else {
            for segment in segments {
                switch segment {
                case .literal(let string): text += string
                case .argument(let argument, let specifier): add(argument, specifier)
                }
            }
        }
        #if canImport(FoundationAdditions)
        text = _Inflection.resolve(text, locale: env.locale) { character in
            guard let index = character.unicodeScalars.first.map({ Int($0.value) - 0xF0000 }), used.indices.contains(index), case .string(let string) = used[index] else { return nil }
            return string
        }
        #endif
        var pieces: [Piece] = []
        for (part, marks) in Self.marked(text, env) {
            var plain = ""
            func flush() { if !plain.isEmpty { pieces.append(.string(plain, marks)); plain = "" } }
            for scalar in part.unicodeScalars {
                let index = Int(scalar.value) - 0xF0000
                guard used.indices.contains(index) else { plain.unicodeScalars.append(scalar); continue }
                switch used[index] {
                case .text(let text): flush(); pieces.append(.text(text, marks))
                case .string(let string): plain += string
                default: break
                }
            }
            flush()
        }
        return pieces
    }
    private static func format(_ argument: Argument, _ specifier: String, _ locale: Locale) -> String {
        switch argument {
        case .string(let string): return string
        case .text: return ""
        case .int(let value):
            // Numbers in localized text are formatted for the locale, so 1234 shows as 1,234.
            if ["%lld", "%ld", "%d", "%i"].contains(specifier) { return value.formatted(.number.locale(locale)) }
            return specifier.hasSuffix("@") ? value.formatted(.number.locale(locale)) : specifier.hasSuffix("f") ? String(format: specifier, locale: locale, Double(value)) : String(format: specifier, locale: locale, value)
        case .unsigned(let value):
            if ["%llu", "%lu", "%u"].contains(specifier) || specifier.hasSuffix("@") { return value.formatted(.number.locale(locale)) }
            return String(format: specifier, locale: locale, value)
        case .double(let value): return specifier.hasSuffix("@") ? value.formatted(.number.locale(locale)) : String(format: specifier, locale: locale, value)
        }
    }
    /// Takes a format apart. Placeholders without a position count up from the first argument.
    static func scan(_ format: String, literal: (String) -> Void, placeholder: (Int, String) -> Void) {
        var next = 0, rest = Substring(format)
        while let percent = rest.firstIndex(of: "%") {
            literal(String(rest[..<percent]))
            rest = rest[rest.index(after: percent)...]
            guard let first = rest.first else { return literal("%") }
            if first == "%" { literal("%"); rest.removeFirst(); continue }
            var position: Int?
            let digits = rest.prefix { $0.isASCII && $0.isNumber }
            if !digits.isEmpty, rest[digits.endIndex...].first == "$" { position = Int(digits).map { $0 - 1 }; rest = rest[digits.endIndex...].dropFirst() }
            let flags = rest.prefix { "-+ #0123456789.'hlqLztj".contains($0) }
            guard let type = rest[flags.endIndex...].first, type == "@" || type.isASCII && type.isLetter else { literal("%"); continue }
            placeholder(position ?? next, "%" + flags + String(type))
            if position == nil { next += 1 }
            rest = rest[flags.endIndex...].dropFirst()
        }
        literal(String(rest))
    }

    @MainActor private static func translation(of key: String, _ table: String?, _ bundle: Bundle, _ arguments: [Argument], _ locale: Locale) -> String? {
        guard !key.isEmpty else { return nil }
        let table = table.flatMap { $0.isEmpty ? nil : $0 }, bundle = Translated.bundle(bundle, for: locale)
        guard Translated.has(table ?? "Localizable", in: bundle) else { return nil }
        #if canImport(FoundationAdditions)
        return simulatorTemplate(key, table, bundle, arguments.map {
            switch $0 { case .int(let value): Double(value); case .unsigned(let value): Double(value); case .double(let value): value; default: nil }
        })
        #else
        let missing = "\u{F0000}", text = bundle.localizedString(forKey: key, value: missing, table: table)
        return text == missing ? nil : text
        #endif
    }

    /// Text with its Markdown read: emphasis, code, strikethrough and links.
    @MainActor private static func marked(_ text: String, _ env: EnvironmentValues) -> [(String, [Text.Modifier])] {
        #if canImport(FoundationAdditions)
        if text.contains(where: { "*_`~[<\\".contains($0) }), let read = try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
            return read.runs.flatMap { run -> [(String, [Text.Modifier])] in
                let part = String(read[run.range].characters), marks = Text.modifiers(run.attributes, env)
                let isDone = run.attributes[AttributeScopes.FoundationAttributes.LinkAttribute.self] != nil || run.attributes[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self]?.contains(.code) == true
                return isDone ? [(part, marks)] : linked(part, marks, env)
            }
        }
        #endif
        return linked(text, [], env)
    }
    /// Web addresses in the text become links by themselves, but not in the placeholder of a field. Where one ends follows GitHub's Markdown.
    @MainActor private static func linked(_ text: String, _ marks: [Text.Modifier], _ env: EnvironmentValues) -> [(String, [Text.Modifier])] {
        guard !env.isPlaceholder, text.contains("://") || text.contains("www.") else { return [(text, marks)] }
        var result: [(String, [Text.Modifier])] = [], plain = "", rest = text[...]
        while let first = rest.first {
            let isStart = plain.last.map { $0.isWhitespace || "*_~(".contains($0) } ?? true
            if isStart, let start = ["https://", "http://", "www."].first(where: { rest.lowercased().hasPrefix($0) }) {
                var address = rest.prefix { !$0.isWhitespace && $0 != "<" && !$0.unicodeScalars.contains { 0xF0000...0xFFFFD ~= $0.value } }
                while let last = address.last, "?!.,:*_~'\"".contains(last) || last == ")" && address.count(where: { $0 == ")" }) > address.count(where: { $0 == "(" }) { address.removeLast() }
                if address.count > start.count, let url = URL(string: (start == "www." ? "http://" : "") + address), url.host?.contains(".") == true {
                    if !plain.isEmpty { result.append((plain, marks)); plain = "" }
                    result.append((String(address), marks + [.color(.init(style: AnyShapeStyle(TintShapeStyle()))), .link(url)]))
                    rest = rest[address.endIndex...]
                    continue
                }
            }
            plain.append(first); rest = rest.dropFirst()
        }
        if !plain.isEmpty { result.append((plain, marks)) }
        return result
    }
}

/// Which bundles have which translations, so that apps without any do not look for each text.
@MainActor private enum Translated {
    private static var tables: [String: Bool] = [:], bundles: [String: Bundle] = [:]
    private static let start = Locale.current.identifier
    static func has(_ table: String, in bundle: Bundle) -> Bool {
        let key = bundle.bundlePath + "|" + table
        if let known = tables[key] { return known }
        let found = ["strings", "plurals", "stringsdict"].contains { bundle.url(forResource: table, withExtension: $0) != nil }
        tables[key] = found
        return found
    }
    /// The bundle finds the language that the app runs in. A view can ask for another one with `.environment(\.locale, ...)`.
    static func bundle(_ bundle: Bundle, for locale: Locale) -> Bundle {
        guard locale.identifier != start else { return bundle }
        let key = bundle.bundlePath + "|" + locale.identifier
        if let known = bundles[key] { return known }
        // Apps also write the language in capitals, such as Locale(identifier: "RU").
        var parts = locale.identifier.split(whereSeparator: { "_-".contains($0) }).map(String.init)
        if let language = parts.first { parts[0] = language.lowercased() }
        let asked = parts.joined(separator: "-")
        let name = simulatorLanguages(from: bundle.localizations.filter { $0 != "Base" }, for: [asked]).first
        var found = bundle
        if let name, name.prefix(2) == asked.prefix(2), let path = bundle.path(forResource: name, ofType: "lproj"), let language = Bundle(path: path) { found = language }
        bundles[key] = found
        return found
    }
}

// MARK: - Attributed strings

extension AttributeScopes {
    public var swiftUI: SwiftUIAttributes.Type { SwiftUIAttributes.self }
    public struct SwiftUIAttributes: AttributeScope {
        public let font: FontAttribute
        public let foregroundColor: ForegroundColorAttribute
        public let backgroundColor: BackgroundColorAttribute
        public let strikethroughStyle: StrikethroughStyleAttribute
        public let underlineStyle: UnderlineStyleAttribute
        public let kern: KerningAttribute
        public let tracking: TrackingAttribute
        public let baselineOffset: BaselineOffsetAttribute
        public let lineHeight: LineHeightAttribute
        public let foundation: FoundationAttributes
        /// Kept for whoever asks. Texts take their line height from `View.lineHeight(_:)` alone.
        public enum LineHeightAttribute: AttributedStringKey { public typealias Value = AttributedString.LineHeight; public static let name = "SwiftUI.LineHeight" }
        public enum FontAttribute: AttributedStringKey { public typealias Value = Font; public static let name = "SwiftUI.Font" }
        public enum ForegroundColorAttribute: AttributedStringKey { public typealias Value = Color; public static let name = "SwiftUI.ForegroundColor" }
        public enum BackgroundColorAttribute: AttributedStringKey { public typealias Value = Color; public static let name = "SwiftUI.BackgroundColor" }
        public enum StrikethroughStyleAttribute: AttributedStringKey { public typealias Value = Text.LineStyle; public static let name = "SwiftUI.StrikethroughStyle" }
        public enum UnderlineStyleAttribute: AttributedStringKey { public typealias Value = Text.LineStyle; public static let name = "SwiftUI.UnderlineStyle" }
        public enum KerningAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.Kern" }
        public enum TrackingAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.Tracking" }
        public enum BaselineOffsetAttribute: AttributedStringKey { public typealias Value = CGFloat; public static let name = "SwiftUI.BaselineOffset" }
    }
}
extension AttributeDynamicLookup {
    // UIKit has attributes of the same names. These win where both are visible and the type doesn't tell.
    public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.SwiftUIAttributes, T>) -> T { self[T.self] }
}
extension Text {
    /// Set where UIKit is there too: turns its attributes, such as a `UIColor`, into those of SwiftUI.
    @_spi(Host) nonisolated(unsafe) public static var translateAttributes: ((AttributeContainer) -> AttributeContainer)?
    static func modifiers(_ given: AttributeContainer, _ env: EnvironmentValues) -> [Modifier] {
        typealias Scope = AttributeScopes.SwiftUIAttributes
        let attributes = translateAttributes?(given) ?? given
        var result: [Modifier] = []
        if let font = attributes[Scope.FontAttribute.self] { result.append(.font(font)) }
        #if canImport(FoundationAdditions)
        if let intent = attributes[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] {
            if intent.contains(.stronglyEmphasized) { result.append(.weight(.bold)) }
            if intent.contains(.emphasized) { result.append(.italic(true)) }
            if intent.contains(.code) { result.append(.design(.monospaced)) }
            if intent.contains(.strikethrough) { result.append(.strikethrough(.single)) }
        }
        #endif
        if let url = attributes[AttributeScopes.FoundationAttributes.LinkAttribute.self] { result += [.color(.init(style: AnyShapeStyle(TintShapeStyle()))), .link(url)] }
        if let color = attributes[Scope.ForegroundColorAttribute.self] { result.append(.color(.init(style: AnyShapeStyle(color)))) }
        if let color = attributes[Scope.BackgroundColorAttribute.self] { result.append(.background(color)) }
        if let line = attributes[Scope.UnderlineStyleAttribute.self] { result.append(.underline(line)) }
        if let line = attributes[Scope.StrikethroughStyleAttribute.self] { result.append(.strikethrough(line)) }
        if let kerning = attributes[Scope.KerningAttribute.self] ?? attributes[Scope.TrackingAttribute.self] { result.append(.kerning(kerning)) }
        if let offset = attributes[Scope.BaselineOffsetAttribute.self] { result.append(.baselineOffset(offset)) }
        return result
    }
}
