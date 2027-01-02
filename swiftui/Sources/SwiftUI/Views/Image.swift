import Foundation

public struct Image: Equatable, Sendable {
    public typealias Body = Never
    public enum Scale: Hashable, Sendable { case small, medium, large }
    public enum ResizingMode: Hashable, Sendable { case tile, stretch }
    public enum TemplateRenderingMode: Hashable, Sendable { case template, original }
    public enum Interpolation: Hashable, Sendable { case none, low, medium, high }
    enum Source: Equatable, Sendable { case system(String), named(String), pixels(PixelImage?, scale: CGFloat, label: Text?) }
    let source: Source
    /// What accessibility says instead of the picture's name. Empty for pictures that say nothing.
    var label: Text?
    var isResizable = false
    var capInsets: EdgeInsets?
    var isTiled = false
    var isSharp = false
    var renderingMode: TemplateRenderingMode?
    var symbolMode: SymbolRenderingMode?
    var variableValue: Double?
    nonisolated public init(systemName: String) { source = .system(systemName) }
    /// One of the names that Apple keeps for its own apps. Some apps use them all the same.
    nonisolated public init(_internalSystemName: String) { source = .system(_internalSystemName) }
    /// Turns on only a part of the symbol, such as the bars of `wifi`.
    nonisolated public init(systemName: String, variableValue: Double?) { source = .system(systemName); self.variableValue = variableValue }
    nonisolated init(pixels: PixelImage?, scale: CGFloat, label: Text?) { source = .pixels(pixels, scale: scale, label: label) }
    nonisolated public init(_ name: String, bundle: Bundle? = nil) { source = .named(BundledName.join(name, bundle)) }
    nonisolated public init(_ name: String, bundle: Bundle? = nil, label: Text) { source = .named(BundledName.join(name, bundle)); self.label = label }
    nonisolated public init(decorative name: String, bundle: Bundle? = nil) { source = .named(BundledName.join(name, bundle)); label = Text(verbatim: "") }
    // Symbols of the app are drawn whole, whatever the value.
    nonisolated public init(_ name: String, variableValue: Double?, bundle: Bundle? = nil) { self.init(name, bundle: bundle) }
    nonisolated public init(_ name: String, variableValue: Double?, bundle: Bundle? = nil, label: Text) { self.init(name, bundle: bundle, label: label) }
    nonisolated public init(decorative name: String, variableValue: Double?, bundle: Bundle? = nil) { self.init(decorative: name, bundle: bundle) }
    nonisolated public func resizable(capInsets: EdgeInsets = EdgeInsets(), resizingMode: ResizingMode = .stretch) -> Image { var copy = self; copy.isResizable = true; copy.capInsets = capInsets == EdgeInsets() ? nil : capInsets; copy.isTiled = resizingMode == .tile; return copy }
    nonisolated public func renderingMode(_ mode: TemplateRenderingMode?) -> Image { var copy = self; copy.renderingMode = mode; return copy }
    /// Only `.none` looks different.
    nonisolated public func interpolation(_ interpolation: Interpolation) -> Image { var copy = self; copy.isSharp = interpolation == .none; return copy }
}
private struct ImageScaleKey: EnvironmentKey { static var defaultValue: Image.Scale { .medium } }
extension EnvironmentValues { public var imageScale: Image.Scale { get { self[ImageScaleKey.self] } set { self[ImageScaleKey.self] = newValue } } }
extension View { nonisolated public func imageScale(_ scale: Image.Scale) -> some View { environment(\.imageScale, scale) } }

public struct SymbolRenderingMode: Hashable, Sendable { let name: String; public static let monochrome = Self(name: "monochrome"), multicolor = Self(name: "multicolor"), hierarchical = Self(name: "hierarchical"), palette = Self(name: "palette") }
public struct SymbolVariants: Hashable, Sendable {
    var suffixes: [String] = []
    public static let none = Self(), fill = Self(suffixes: ["fill"]), circle = Self(suffixes: ["circle"]), square = Self(suffixes: ["square"]), rectangle = Self(suffixes: ["rectangle"]), slash = Self(suffixes: ["slash"])
    private func adding(_ suffix: String) -> Self { suffixes.contains(suffix) ? self : Self(suffixes: suffixes + [suffix]) }
    public func contains(_ other: Self) -> Bool { Set(other.suffixes).isSubset(of: suffixes) }
    public var fill: Self { adding("fill") }
    public var circle: Self { adding("circle") }
    public var square: Self { adding("square") }
    public var rectangle: Self { adding("rectangle") }
    public var slash: Self { adding("slash") }
}
private struct SymbolVariantsKey: EnvironmentKey { static var defaultValue: SymbolVariants { .none } }
private struct SymbolModeKey: EnvironmentKey { static var defaultValue: SymbolRenderingMode? { nil } }
extension EnvironmentValues {
    public var symbolVariants: SymbolVariants { get { self[SymbolVariantsKey.self] } set { self[SymbolVariantsKey.self] = newValue } }
    public var symbolRenderingMode: SymbolRenderingMode? { get { self[SymbolModeKey.self] } set { self[SymbolModeKey.self] = newValue } }
}
extension View {
    /// Symbols in a circle, square or rectangle have two layers. The rest has one. A few symbols have colors of their own for `.multicolor`.
    nonisolated public func symbolRenderingMode(_ mode: SymbolRenderingMode?) -> some View { environment(\.symbolRenderingMode, mode) }
    nonisolated public func symbolVariant(_ variant: SymbolVariants) -> some View { environment(\.symbolVariants, variant) }
}
extension Image {
    nonisolated public func symbolRenderingMode(_ mode: SymbolRenderingMode?) -> Image { var copy = self; copy.symbolMode = mode; return copy }
    nonisolated public func antialiased(_ isAntialiased: Bool) -> Image { self }
}

extension EnvironmentValues {
    /// Forward and backward arrows point along the reading direction.
    func directed(_ symbol: String) -> String {
        guard layoutDirection == .rightToLeft, symbol.hasPrefix("chevron.") || symbol.hasPrefix("arrow") else { return symbol }
        return symbol.split(separator: ".").map { $0 == "forward" ? "left" : $0 == "backward" ? "right" : $0 }.joined(separator: ".")
    }
}
extension Image {
    /// The image as part of a text. Symbols sit on its baseline, others stand on it.
    func inline(_ font: ResolvedFont, _ paint: Paint, _ env: EnvironmentValues) -> ResolvedText.InlineImage? {
        guard let host = env.editing?.host else { return nil }
        let tint = isTemplate ? paint : nil
        switch found {
        case .system(let name):
            let request = SymbolRequest(name: env.directed(name), font: font, scale: env.imageScale == .small ? 1 : env.imageScale == .large ? 3 : 2), side = (font.size * 1.2).rounded()
            let metrics = host.symbolMetrics(request) ?? SymbolMetrics(size: CGSize(width: side, height: side), baseline: side / 5)
            return .init(source: .system(request), drawing: ImageDrawing(tint: renderingMode == .original ? nil : paint, layers: env.symbolLayers(symbolMode, name), hasWhiteSign: env.isMulticolor(symbolMode)), size: metrics.size, baseline: metrics.baseline)
        case .named(let name):
            guard let size = host.imageSize(name) else { return nil }
            return .init(source: .named(name), drawing: ImageDrawing(tint: tint), size: size, baseline: 0)
        case .pixels(let pixels, let scale, let label):
            guard let pixels else { return nil }
            return .init(source: .pixels(pixels.look(env.colorScheme), label: label?.resolve(in: env).string), drawing: ImageDrawing(tint: tint), size: CGSize(width: CGFloat(pixels.width) / scale, height: CGFloat(pixels.height) / scale), baseline: 0)
        }
    }
}
extension Image: View, PrimitiveView {
    /// An app's own symbols are drawn like the system's.
    /// What the app asks for goes before what the asset catalog says.
    fileprivate var isTemplate: Bool {
        if case .named(let name) = source, renderingMode == nil { CustomSymbol.isTemplateImage(name) } else { renderingMode == .template }
    }
    /// Tabs draw every image in their own color that doesn't ask to keep its colors.
    fileprivate func isTemplate(in env: EnvironmentValues) -> Bool {
        guard env.isTabLabel, renderingMode == nil else { return isTemplate }
        if case .named(let name) = source { return !CustomSymbol.isOriginalImage(name) }
        return true
    }
    fileprivate var found: Source { if case .named(let name) = source, CustomSymbol.isOwn(name) { .system(CustomSymbol.prefix + name) } else { source } }
    private var isTinted: Bool { if case .system = found { renderingMode != .original } else { isTemplate } }
    func makeNode(_ context: NodeContext) -> Node {
        LeafNode(context) { node, view in
            let image = view as! Image, env = node.env
            let natural: CGSize, content: RenderContent
            var baseline: CGFloat?, outline: CGRect?, edge: TextEdge?
            // How far a symbol reaches into the margins of its list row at the top and bottom, so that the text sets the row's height.
            var reach: CGFloat = 0
            switch image.found {
            case .system(let plain):
                // The variants that the environment asks for, where the symbol has them.
                let name = env.symbolVariants.suffixes.reduce(plain) { let next = $0 + "." + $1; return !$0.hasSuffix("." + $1) && node.host.hasSymbol(next) ? next : $0 }
                var font = env.isTabLabel ? .system(size: 18, weight: .medium) : env.segmentFont.map { $0 == env.font ? .body : env.font ?? .body } ?? env.font ?? .body
                if let weight = env.fontWeight { font.weight = weight }
                let resolved = font.resolve(in: env)
                // Tab bars prefer the filled form of a symbol.
                let filled = name + ".fill", usesFilled = (env.isTabLabel || env.fillsSymbols) && !name.hasSuffix(".fill") && node.host.hasSymbol(filled)
                let request = SymbolRequest(name: env.directed(usesFilled ? filled : name), font: resolved, scale: env.isTabLabel ? 3 : env.imageScale == .small ? 1 : env.imageScale == .large ? 3 : 2, value: image.variableValue)
                if let metrics = node.host.symbolMetrics(request) {
                    let ink = image.isResizable ? metrics.outline : nil
                    natural = ink.map { CGSize(width: $0.width * metrics.size.width, height: $0.height * metrics.size.height) } ?? metrics.size
                    outline = ink == nil ? metrics.outline : nil
                    if env.isInList, !env.usesGlass, !image.isResizable { reach = min(max((natural.height - 22) / 2, 0), 2) }
                    baseline = metrics.baseline - reach
                    if !image.isResizable { edge = TextEdge(size: resolved.size, isSymbol: true) }
                } else {
                    let side = (resolved.size * 1.2 * [0.8, 1, 1.28][request.scale - 1]).rounded()
                    natural = CGSize(width: side, height: side)
                }
                content = .image(.system(request), ImageDrawing(label: image.label?.resolve(in: env).string, spokenName: SpokenSymbols.label(name, ios: env.usesGlass ? 27 : 18), tint: ForegroundStyle().paint(in: env), outline: outline, fillsFrame: image.isResizable, layers: env.symbolLayers(image.symbolMode, usesFilled ? filled : name), hasWhiteSign: env.isMulticolor(image.symbolMode), effects: env.symbolEffectsRemoved ? [] : env.symbolPlays, swap: env.contentTransition.swap))
            case .pixels(let pixels, let scale, let label):
                natural = pixels.map { CGSize(width: CGFloat($0.width) / scale, height: CGFloat($0.height) / scale) } ?? .zero
                content = pixels.map { .image(.pixels($0.look(env.colorScheme), label: label?.resolve(in: env).string), ImageDrawing(tint: image.isTemplate(in: env) ? ForegroundStyle().paint(in: env) : nil,
                                                                        capInsets: image.capInsets.map { [$0.top, $0.leading, $0.bottom, $0.trailing] }, isTiled: image.isTiled, isSharp: image.isSharp)) } ?? .group
            case .named(let name):
                natural = node.host.imageSize(name) ?? .zero
                content = .image(.named(name), ImageDrawing(label: image.label?.resolve(in: env).string, tint: image.isTemplate(in: env) ? ForegroundStyle().paint(in: env) : nil,
                                                              capInsets: image.capInsets.map { [$0.top, $0.leading, $0.bottom, $0.trailing] }, isTiled: image.isTiled, isSharp: image.isSharp))
            }
            let item = ContentItem(id: node.host.itemID(node.id, 0), size: { image.isResizable ? $0.replacingUnspecifiedDimensions(by: natural) : CGSize(width: natural.width, height: natural.height - 2 * reach) },
                                   content: { [placeholder = env.placeholder] bounds in placeholder.map { .shape(Path(edge == nil ? bounds : bounds.insetBy(dx: bounds.width * 0.075, dy: bounds.height * 0.065)), $0, ShapeDrawing()) } ?? content }, baseline: baseline, reach: reach)
            if env.placeholder != nil { item.opacity = placeholderOpacity }
            item.traits.isImage = true
            (item.traits.top, item.traits.bottom) = (edge, edge)
            return image.isTinted ? ForegroundStyle().effects(in: env).applied(to: item, node) : item
        }
    }
}

/// A label's icon stays beside the first line of its title. In a list it is in the middle of all lines.
private enum MiddleOfFirstLine: AlignmentID {
    static func defaultValue(in d: ViewDimensions) -> CGFloat { (d.height - (d[.lastTextBaseline] - d[.firstTextBaseline])) / 2 }
}
extension VerticalAlignment { fileprivate static let middleOfFirstLine = VerticalAlignment(MiddleOfFirstLine.self) }

public struct Label<Title: View, Icon: View>: View {
    let title: Title, icon: Icon
    @Environment(\.labelStyle) private var style
    @Environment(\.isInList) private var isInList
    @Environment(\.appForeground) private var own
    @Environment(\.listItemTint) private var itemTint
    @Environment(\.labelIconToTitleSpacing) private var iconSpacing
    @Environment(\.labelReservedIconWidth) private var iconWidth
    @Environment(\.isTabLabel) private var isTabLabel
    @Environment(\.columnKind) private var column
    @Environment(\.hasLowBars) private var isLow
    @Environment(\.isInMenu) private var isInMenu
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.barIconStyle) private var barIconStyle
    public init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon) { (self.title, self.icon) = (title(), icon()) }
    public var body: some View {
        if let make = style.make { make(LabelStyleConfiguration(title: StyleContent(view: AnyView(title)), icon: StyleContent(view: AnyView(icon)))) } else { builtIn }
    }
    @ViewBuilder private var builtIn: some View {
        switch style.kind {
        case .iconOnly: let icon = icon.transformEnvironment(\.foregroundStyle) { [barIconStyle] in if let barIconStyle { $0 = barIconStyle } }
            if let title = title as? Text { icon.accessibilityLabel(title) } else { icon }
        case .titleOnly: title
        case .both where isTabLabel && isLow:
            HStack(spacing: 6) { icon.font(.system(size: 13, weight: .medium)).imageScale(.large).padding(.vertical, -6).accessibilityHidden(true); title }
        case .both where isTabLabel:
            ZStack(alignment: .top) {
                icon.font(.system(size: 18, weight: .medium)).imageScale(.large).frame(height: usesGlass ? 48 : 38).accessibilityHidden(true)
                title.padding(.top, usesGlass ? 39 + 1 / 3 : 36)
            }
        case .both where isInMenu && usesGlass:
            // The menu leaves room before the titles of all its rows.
            title.background(alignment: .leading) { icon.accessibilityHidden(true).frame(width: 40).offset(x: isWide ? -42 : -44) }.trait { $0.menu.hasIcon = true }
        case .both where isInMenu: HStack { title; Spacer(minLength: 0); icon.padding(.vertical, -6).accessibilityHidden(true) }
        case .both:
            HStack(alignment: isInList ? .center : .middleOfFirstLine, spacing: iconSpacing ?? (!isInList ? 8 : column == .sidebar && !usesGlass ? 10.5 : 16)) {
                Group { if isInList, usesGlass {
                    ListIconLayout { icon.imageScale(.large).foregroundStyle(own ?? itemTint ?? AnyShapeStyle(TintShapeStyle())) }
                } else if isInList { icon.imageScale(.large).foregroundStyle(own ?? itemTint ?? AnyShapeStyle(TintShapeStyle())).frame(width: 28, height: 20) } else { icon } }.accessibilityHidden(true).frame(width: iconWidth)
                title
            }
        }
    }
}
/// Icons in the lists of iOS 27.2 are centered in 24 points, and reach a little into the margins of a row instead of making it taller.
private struct ListIconLayout: Layout {
    /// Resizable pictures fit into the icon's column. Symbols keep their own size.
    private let room = ProposedViewSize(width: 24, height: 22)
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let height = subviews.map { $0.sizeThatFits(room).height }.max() ?? 0
        return CGSize(width: 24, height: max(height - 8, min(height, 20)))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for view in subviews { view.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: room) }
    }
}
extension Label where Title == Text, Icon == Image {
    public init(_ title: LocalizedStringKey, systemImage name: String) { self.init(title: { Text(title) }, icon: { Image(systemName: name) }) }
    public init(_ title: LocalizedStringKey, image name: String) { self.init(title: { Text(title) }, icon: { Image(name) }) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image name: String) { self.init(title: { Text(title) }, icon: { Image(name) }) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage name: String) { self.init(title: { Text(title) }, icon: { Image(systemName: name) }) }
}
