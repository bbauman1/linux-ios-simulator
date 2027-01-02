import Foundation

/// Immediate-mode drawing. The commands become nodes, so any backend can draw them.
public struct GraphicsContext {
    public struct Shading: Sendable {
        enum Kind: Sendable {
            case style(AnyShapeStyle), foreground, backdrop
            // Points are in the context's own coordinates.
            case linear(Gradient, CGPoint, CGPoint, GradientOptions), radial(Gradient, CGPoint, CGFloat, CGFloat, GradientOptions), conic(Gradient, CGPoint, Angle)
            case tiled(Image, CGPoint, part: CGRect, CGFloat)
        }
        let kind: Kind
        /// The color, if it is a plain one.
        func color(in env: EnvironmentValues) -> Color.Resolved? {
            if case .style(let style) = kind, let color = style.style as? Color { return color.resolve(in: env) }
            return nil
        }
        public static func color(_ color: Color) -> Shading { .init(kind: .style(AnyShapeStyle(color))) }
        public static func color(_ space: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) -> Shading { .color(Color(space, red: red, green: green, blue: blue, opacity: opacity)) }
        public static func color(_ space: Color.RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) -> Shading { .color(Color(space, white: white, opacity: opacity)) }
        /// Unit points of a gradient count within the shape that is drawn.
        public static func style<S: ShapeStyle>(_ style: S) -> Shading { .init(kind: .style(AnyShapeStyle(style))) }
        public static func meshGradient(_ mesh: MeshGradient) -> Shading { .style(mesh) }
        public static func linearGradient(_ gradient: Gradient, startPoint: CGPoint, endPoint: CGPoint, options: GradientOptions = .init()) -> Shading { .init(kind: .linear(gradient, startPoint, endPoint, options)) }
        public static func radialGradient(_ gradient: Gradient, center: CGPoint, startRadius: CGFloat, endRadius: CGFloat, options: GradientOptions = .init()) -> Shading { .init(kind: .radial(gradient, center, startRadius, endRadius, options)) }
        public static func linearGradient(_ gradient: AnyGradient, startPoint: CGPoint, endPoint: CGPoint, options: GradientOptions = .init()) -> Shading { .linearGradient(gradient.gradient, startPoint: startPoint, endPoint: endPoint, options: options) }
        public static func radialGradient(_ gradient: AnyGradient, center: CGPoint, startRadius: CGFloat, endRadius: CGFloat, options: GradientOptions = .init()) -> Shading { .radialGradient(gradient.gradient, center: center, startRadius: startRadius, endRadius: endRadius, options: options) }
        public static func conicGradient(_ gradient: AnyGradient, center: CGPoint, angle: Angle = Angle(), options: GradientOptions = .init()) -> Shading { .conicGradient(gradient.gradient, center: center, angle: angle, options: options) }
        /// Both circles have the center of the second one.
        public static func radialGradient(_ gradient: AnyGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: GradientOptions = .init()) -> Shading {
            if startCenter != endCenter { NotYet.note("A radial gradient between two centers is drawn around the second one.") }
            return .radialGradient(gradient.gradient, center: endCenter, startRadius: startRadius, endRadius: endRadius, options: options)
        }
        public static func conicGradient(_ gradient: Gradient, center: CGPoint, angle: Angle = Angle(), options: GradientOptions = .init()) -> Shading { .init(kind: .conic(gradient, center, angle)) }
        /// Tiles start at `origin`. `sourceRect` is the part of the image to use, in unit points.
        public static func tiledImage(_ image: Image, origin: CGPoint = .zero, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) -> Shading { .init(kind: .tiled(image, origin, part: sourceRect, scale)) }
        public static func shader(_ shader: Shader, bounds: CGRect = .zero) -> Shading { .style(shader) }
        /// The first one is used.
        public static func palette(_ shadings: [Shading]) -> Shading { shadings.first ?? .foreground }
        public static var foreground: Shading { .init(kind: .foreground) }
        /// Draws nothing, because what is behind is not known here.
        public static var backdrop: Shading { .init(kind: .backdrop) }
    }
    /// Gradients mix as sRGB, also with `linearColor`.
    public struct GradientOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let `repeat` = Self(rawValue: 1), mirror = Self(rawValue: 2), linearColor = Self(rawValue: 4)
    }
    public struct ClipOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let inverse = Self(rawValue: 1)
    }
    public struct BlendMode: Equatable, Sendable {
        enum Kind: Equatable, Sendable { case usual(SwiftUI.BlendMode), other(Compositing) }
        let kind: Kind
        private init(_ mode: SwiftUI.BlendMode) { kind = .usual(mode) }
        private init(_ mode: Compositing) { kind = .other(mode) }
        public static let normal = Self(.normal), multiply = Self(.multiply), screen = Self(.screen), overlay = Self(.overlay), darken = Self(.darken), lighten = Self(.lighten)
        public static let colorDodge = Self(.colorDodge), colorBurn = Self(.colorBurn), softLight = Self(.softLight), hardLight = Self(.hardLight), difference = Self(.difference), exclusion = Self(.exclusion)
        public static let hue = Self(.hue), saturation = Self(.saturation), color = Self(.color), luminosity = Self(.luminosity)
        public static let sourceAtop = Self(.sourceAtop), destinationOver = Self(.destinationOver), destinationOut = Self(.destinationOut), plusDarker = Self(.plusDarker), plusLighter = Self(.plusLighter)
        public static let clear = Self(Compositing.clear), copy = Self(Compositing.copy), sourceIn = Self(Compositing.sourceIn), sourceOut = Self(Compositing.sourceOut)
        public static let destinationIn = Self(Compositing.destinationIn), destinationAtop = Self(Compositing.destinationAtop), xor = Self(Compositing.xor)
    }
    public struct FilterOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let linearColor = Self(rawValue: 1)
    }
    public struct BlurOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let opaque = Self(rawValue: 1), dithersResult = Self(rawValue: 2)
    }
    public struct ShadowOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let shadowAbove = Self(rawValue: 1), shadowOnly = Self(rawValue: 2), invertsAlpha = Self(rawValue: 4), disablesGroup = Self(rawValue: 8)
    }
    public struct Filter: Sendable {
        /// Set if the filter is only a blur.
        var blur: CGFloat?
        /// Set for shadows that are drawings of their own.
        var drawsTwice = false
        let apply: @Sendable (inout RenderNode, EnvironmentValues) -> Void
        /// In the coordinates that the context has when it gets the filter
        var projection: ProjectionTransform?
        public static func projectionTransform(_ matrix: ProjectionTransform) -> Filter { Filter(apply: { _, _ in }, projection: matrix) }
        public static func colorMatrix(_ matrix: ColorMatrix) -> Filter { colors(matrix) }
        /// The renderer works on plain colors. There, what depends on the opacity is a constant, exact for all that is opaque.
        public static func colorMatrix(_ matrix: ColorMatrix, isPremultiplied: Bool) -> Filter {
            guard isPremultiplied else { return colors(matrix) }
            var plain = matrix
            for row in 0..<3 { (plain.values[row * 5 + 3], plain.values[row * 5 + 4]) = (0, matrix.values[row * 5 + 3] + matrix.values[row * 5 + 4]) }
            return colors(plain)
        }
        private static func colors(_ matrix: ColorMatrix) -> Filter { .init { node, _ in node.colors = matrix } }
        public static func blur(radius: CGFloat, options: BlurOptions = .init()) -> Filter {
            guard options.contains(.opaque), radius > 0 else { return .init(blur: radius) { node, _ in node.blurRadius = radius } }
            // Solid as far as the blur reaches, and black where nothing was drawn. Measured on iOS 18.0 and 27.2.
            var filter = Filter { node, _ in
                let area = node.children.reduce(CGRect.null) { area, child in
                    if case .shape(let path, _, _) = child.content, child.transforms.isEmpty { area.union(path.boundingRect.offsetBy(dx: child.frame.minX, dy: child.frame.minY)) } else { area.union(child.contentFrame) }
                }.insetBy(dx: -3 * radius, dy: -3 * radius)
                guard !area.isNull else { return }
                var soft = node, solid = node
                (soft.frame.origin, solid.frame.origin) = (.zero, .zero)
                soft.blurRadius = radius
                (solid.children, solid.colors) = ([soft], .solid)
                node.children = [RenderNode(id: 0, frame: CGRect(origin: .zero, size: node.frame.size), content: .shape(Path(area), .color(.init(red: 0, green: 0, blue: 0)), .init())), solid]
                node.clip = Path(area)
            }
            filter.drawsTwice = true
            return filter
        }
        public static func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0, blendMode: GraphicsContext.BlendMode = .normal, options: ShadowOptions = .init()) -> Filter {
            // The blend mode makes no difference on iOS 18.0 and 27.2, tried with multiply.
            guard !options.isDisjoint(with: [.shadowAbove, .shadowOnly, .invertsAlpha]) else {
                return .init { $0.shadow = ShadowEffect(color: color.resolve(in: $1), radius: radius, offset: CGSize(width: x, height: y)) }
            }
            var filter = Filter { node, env in
                // The drawing once more, in the shadow's color.
                let drawing = node.children, c = color.resolve(in: env), strength = Double(c.opacity), inverts = options.contains(.invertsAlpha)
                var shadow = node
                shadow.frame.origin.x += x; shadow.frame.origin.y += y
                shadow.blurRadius = radius
                shadow.colors = ColorMatrix([0, 0, 0, 0, Double(c.red), 0, 0, 0, 0, Double(c.green), 0, 0, 0, 0, Double(c.blue), 0, 0, 0, inverts ? -strength : strength, inverts ? strength : 0])
                node.children = options.contains(.shadowOnly) ? [shadow] : options.contains(.shadowAbove) ? drawing + [shadow] : [shadow] + drawing
            }
            filter.drawsTwice = true
            return filter
        }
        public static func colorMultiply(_ color: Color) -> Filter { .init { $0.colors = .multiply(color.resolve(in: $1)) } }
        /// Paints the color wherever the drawing is, as strongly as the drawing is opaque. Apple says no more than that it multiplies the opacity by the color.
        public static func alphaMultiply(_ color: Color) -> Filter {
            .init { node, env in
                let c = color.resolve(in: env)
                node.colors = ColorMatrix([0, 0, 0, 0, Double(c.red), 0, 0, 0, 0, Double(c.green), 0, 0, 0, 0, Double(c.blue), 0, 0, 0, Double(c.opacity), 0])
            }
        }
        public static func hueRotation(_ angle: Angle) -> Filter { colors(.hueRotation(angle.radians)) }
        public static func saturation(_ amount: Double) -> Filter { colors(.saturation(amount)) }
        public static func brightness(_ amount: Double) -> Filter { colors(.brightness(amount)) }
        public static func contrast(_ amount: Double) -> Filter { colors(.contrast(amount)) }
        public static func grayscale(_ amount: Double) -> Filter { colors(.saturation(1 - min(max(amount, 0), 1))) }
        public static func colorInvert(_ amount: Double = 1) -> Filter {
            let k = 1 - 2 * amount
            return colors(ColorMatrix([k, 0, 0, 0, amount, 0, k, 0, 0, amount, 0, 0, k, 0, amount, 0, 0, 0, 1, 0]))
        }
        public static var luminanceToAlpha: Filter { colors(.luminanceToAlpha) }
        /// Shows one color where the drawing is dense enough, and not too dense.
        public static func alphaThreshold(min: Double, max: Double = 1, color: Color = .black) -> Filter {
            .init { node, env in
                // Steep enough to look like an edge, and still smooth over about one pixel of a wide blur.
                let c = color.resolve(in: env), steepness = 40.0
                if max < 1 {
                    var inside = node
                    inside.frame.origin = .zero
                    inside.colors = ColorMatrix([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -steepness, 0.5 + steepness * max])
                    node.mask = [inside]
                }
                node.colors = ColorMatrix([0, 0, 0, 0, Double(c.red), 0, 0, 0, 0, Double(c.green), 0, 0, 0, 0, Double(c.blue), 0, 0, 0, steepness, 0.5 - steepness * min])
            }
        }
        private static func shader(_ shader: Shader, _ kind: ShaderEffect.Kind, _ reach: CGSize) -> Filter {
            .init { node, env in node.shaders = [ShaderEffect(shader: MainActor.assumeIsolated { shader.resolve(in: env) }, kind: kind, reach: reach)] }
        }
        public static func colorShader(_ shader: Shader) -> Filter { self.shader(shader, .color, .zero) }
        public static func distortionShader(_ shader: Shader, maxSampleOffset: CGSize) -> Filter { self.shader(shader, .distortion, maxSampleOffset) }
        public static func layerShader(_ shader: Shader, maxSampleOffset: CGSize) -> Filter { self.shader(shader, .layer, maxSampleOffset) }
    }
    final class Recording { var nodes: [RenderNode] = [], blends = false }
    private enum Clip { case path(Path, evenOdd: Bool), mask([RenderNode]) }

    /// The transform as a, b, c, d, tx, ty, in Core Graphics' order.
    typealias Matrix = (a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat)
    var matrix: Matrix = (1, 0, 0, 1, 0, 0)
    /// Blurs and shadows are as large, and point to where, the transform says that was in effect when they were added.
    private var clips: [Clip] = [], filters: [(filter: Filter, matrix: Matrix)] = []
    /// The box around all clips, in the context's own coordinates. Before any clip it is the canvas.
    public var clipBoundingRect: CGRect { unmap(clipped) }
    private var clipped: CGRect
    let bounds: CGRect, recording: Recording, host: ViewHost, symbols: [AnyHashable: LayoutItem], place: RenderContext
    public let environment: EnvironmentValues
    public var opacity = 1.0, blendMode = BlendMode.normal

    init(bounds: CGRect, recording: Recording, environment: EnvironmentValues, symbols: [AnyHashable: LayoutItem], place: RenderContext) {
        (self.bounds, self.recording, self.environment, self.symbols, self.place, host, clipped) = (bounds, recording, environment, symbols, place, place.host, bounds)
    }
    private func map(_ p: CGPoint) -> CGPoint { CGPoint(x: matrix.a * p.x + matrix.c * p.y + matrix.tx, y: matrix.b * p.x + matrix.d * p.y + matrix.ty) }
    private func mapped(_ path: Path) -> Path { matrix == (1, 0, 0, 1, 0, 0) ? path : path.mapPoints(map) }
    private func unmap(_ rect: CGRect) -> CGRect {
        let m = matrix, size = m.a * m.d - m.b * m.c
        guard size != 0 else { return .zero }
        let points = [CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.maxX, y: rect.maxY)].map { p in
            CGPoint(x: (m.d * (p.x - m.tx) - m.c * (p.y - m.ty)) / size, y: (m.a * (p.y - m.ty) - m.b * (p.x - m.tx)) / size)
        }
        let xs = points.map(\.x), ys = points.map(\.y)
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }
    private var scale: CGFloat { abs(matrix.a * matrix.d - matrix.b * matrix.c).squareRoot() }

    // MARK: Collecting

    private func wrap(_ children: [RenderNode], _ change: (inout RenderNode) -> Void) -> RenderNode {
        var node = RenderNode(id: 0, frame: bounds)
        node.children = children
        change(&node)
        return node
    }
    /// Whether a drawing goes to the canvas as it is.
    private var addsPlainly: Bool { filters.isEmpty && clips.isEmpty && opacity >= 1 && blendMode == .normal }
    func add(_ content: RenderContent, frame: CGRect) {
        var node = RenderNode(id: 0, frame: frame, content: content)
        node.isPlain = true
        if addsPlainly { recording.nodes.append(node) } else { add([node]) }
    }
    /// Adds a finished drawing, in the coordinates of the canvas.
    private func add(_ drawing: [RenderNode]) {
        var nodes = drawing
        // The filter that was added last gets the drawing first.
        // Blurs in a row are one wider blur. Apps that add another one for each shape would otherwise get thousands.
        var blur: CGFloat = 0, place: Matrix = (1, 0, 0, 1, 0, 0)
        func addBlur() { if blur > 0 { nodes = [filtered(nodes, .blur(radius: blur.squareRoot()), place)] }; blur = 0 }
        for (filter, m) in filters.reversed() {
            guard let radius = filter.blur else { addBlur(); nodes = [filtered(nodes, filter, m)]; continue }
            // An even one counts in the canvas's points.
            let even = Self.keepsShape(m, turning: false), scale = even ? abs(m.a * m.d - m.b * m.c).squareRoot() : 1
            let at: Matrix = even ? (1, 0, 0, 1, 0, 0) : m
            if (at.a, at.b, at.c, at.d) != (place.a, place.b, place.c, place.d) { addBlur() }
            blur += radius * scale * radius * scale; place = at
        }
        addBlur()
        if opacity < 1 { nodes = [wrap(nodes) { $0.opacity = max(opacity, 0) }] }
        for case .mask(let mask) in clips { nodes = [wrap(nodes) { $0.mask = mask }] }
        if blendMode != .normal {
            recording.blends = true
            nodes = [wrap(nodes) { switch blendMode.kind { case .usual(let mode): $0.blendMode = mode; case .other(let mode): $0.compositing = mode } }]
        }
        for case .path(let path, let evenOdd) in clips.reversed() { nodes = [wrap(nodes) { $0.clip = path; $0.clipsEvenOdd = evenOdd }] }
        recording.nodes += nodes
    }
    private func filtered(_ nodes: [RenderNode], _ filter: Filter, _ m: Matrix) -> RenderNode {
        var node = wrap(nodes) { filter.apply(&$0, environment) }
        let size = m.a * m.d - m.b * m.c
        guard node.blurRadius > 0 || node.shadow != nil || filter.drawsTwice, (m.a, m.b, m.c, m.d) != (1, 0, 0, 1), size != 0 else { return node }
        if !filter.drawsTwice, Self.keepsShape(m, turning: false) {
            let scale = abs(size).squareRoot()
            node.blurRadius *= scale
            if let shadow = node.shadow {
                let x = shadow.offset.width, y = shadow.offset.height
                node.shadow = ShadowEffect(color: shadow.color, radius: shadow.radius * scale, offset: CGSize(width: m.a * x + m.c * y, height: m.b * x + m.d * y))
            }
            return node
        }
        // Stretched: the filter works in the coordinates of that time, and the drawing is brought there and back.
        node = wrap([wrap(nodes) { $0.transforms = [.matrix([m.d, -m.b, 0, -m.c, m.a, 0, 0, 0, size].map { Double($0 / size) })] }]) { filter.apply(&$0, environment) }
        return wrap([node]) { $0.transforms = [.matrix([m.a, m.b, 0, m.c, m.d, 0, 0, 0, 1].map { Double($0) })] }
    }
    /// Adds a drawing in the context's own coordinates.
    func addMapped(_ nodes: [RenderNode]) {
        let m = matrix
        if (m.a, m.b, m.c, m.d) == (1, 0, 0, 1) { add(nodes.map { var node = $0; node.frame.origin.x += m.tx; node.frame.origin.y += m.ty; return node }); return }
        add([wrap(nodes) { $0.transforms = [.matrix([m.a, m.b, 0, m.c, m.d, 0, m.tx, m.ty, 1].map { Double($0) })] }])
    }

    public mutating func translateBy(x: CGFloat, y: CGFloat) { let p = map(CGPoint(x: x, y: y)); (matrix.tx, matrix.ty) = (p.x, p.y) }
    public mutating func scaleBy(x: CGFloat, y: CGFloat) { matrix.a *= x; matrix.b *= x; matrix.c *= y; matrix.d *= y }
    public mutating func rotate(by angle: Angle) {
        let c = CGFloat(cos(angle.radians)), s = CGFloat(sin(angle.radians)), m = matrix
        matrix = (m.a * c + m.c * s, m.b * c + m.d * s, m.c * c - m.a * s, m.d * c - m.b * s, m.tx, m.ty)
    }
    /// Filters see each drawing, or each layer, on its own.
    public mutating func addFilter(_ filter: Filter, options: FilterOptions = .init()) {
        guard let projection = filter.projection else { filters.append((filter, matrix)); return }
        var place = ProjectionTransform()
        (place.m11, place.m12, place.m21, place.m22, place.m31, place.m32) = matrix
        let values = place.inverted().concatenating(projection).concatenating(place).values
        filters.append((Filter { node, _ in node.transforms.append(.matrix(values)) }, (1, 0, 0, 1, 0, 0)))
    }

    // MARK: Clips and layers

    public mutating func clip(to path: Path, style: FillStyle = FillStyle(), options: ClipOptions = .init()) {
        var path = path.mapPoints(map)
        guard options.contains(.inverse) else { clips.append(.path(path, evenOdd: style.isEOFilled)); clipped = clipped.intersection(path.boundingRect); return }
        // Even-odd shapes turn inside out with one more box around them. Others are cut out of a mask.
        if style.isEOFilled { path.addRect(bounds.insetBy(dx: -1, dy: -1).union(path.boundingRect.insetBy(dx: -1, dy: -1))); clips.append(.path(path, evenOdd: true)); return }
        clips.append(.mask(inverted([RenderNode(id: 0, frame: bounds, content: .shape(path, Self.solid, .init()))])))
    }
    private static let solid = Paint.color(.init(red: 0, green: 0, blue: 0, opacity: 1))
    private func inverted(_ nodes: [RenderNode]) -> [RenderNode] {
        [RenderNode(id: 0, frame: bounds, content: .shape(Path(bounds.insetBy(dx: -1, dy: -1)), Self.solid, .init())), wrap(nodes) { $0.blendMode = .destinationOut }]
    }
    /// Draws on a new layer. Opacity, blend mode and filters start afresh in it.
    private func layer(_ content: (inout GraphicsContext) throws -> Void) rethrows -> Recording {
        let recording = Recording()
        var inner = GraphicsContext(bounds: bounds, recording: recording, environment: environment, symbols: symbols, place: place)
        (inner.matrix, inner.clipped) = (matrix, clipped)
        try content(&inner)
        return recording
    }
    /// Later drawings show only where the content is opaque.
    public mutating func clipToLayer(opacity: Double = 1, options: ClipOptions = .init(), content: (inout GraphicsContext) throws -> Void) rethrows {
        let layer = try layer(content)
        var mask = layer.blends ? [wrap(layer.nodes) { $0.compositing = .group }] : layer.nodes
        if opacity < 1 { mask = [wrap(mask) { $0.opacity = max(opacity, 0) }] }
        clips.append(.mask(options.contains(.inverse) ? inverted(mask) : mask))
    }
    public func drawLayer(content: (inout GraphicsContext) throws -> Void) rethrows {
        let layer = try layer(content)
        add(layer.blends ? [wrap(layer.nodes) { $0.compositing = .group }] : [wrap(layer.nodes) { _ in }])
    }

    // MARK: Shapes

    /// Whether the transform keeps circles round. One that also mirrors turns angles around.
    private func keepsShape(turning: Bool) -> Bool { Self.keepsShape(matrix, turning: turning) }
    private static func keepsShape(_ m: Matrix, turning: Bool) -> Bool {
        let small = 1e-4 * (abs(m.a) + abs(m.b) + abs(m.c) + abs(m.d))
        return abs(m.a - m.d) <= small && abs(m.b + m.c) <= small || !turning && abs(m.a + m.d) <= small && abs(m.b - m.c) <= small
    }
    /// The paint for a gradient that the transform stretches or slants, in the context's own coordinates.
    /// For everything else there is `paint(_:for:)`, whose result needs no transform.
    private func stretched(_ shading: Shading, for shape: CGRect) -> Paint? {
        switch shading.kind {
        case .linear, .radial: if keepsShape(turning: false) { return nil }
        case .conic: if keepsShape(turning: true) { return nil }
        case .foreground, .style:
            if (matrix.a, matrix.b, matrix.c, matrix.d) == (1, 0, 0, 1) { return nil }
            switch paint(shading, for: shape)?.0 { case .linear, .radial, .elliptical, .angular: break; default: return nil }
        case .tiled, .backdrop: return nil
        }
        return paint(shading, within: shape)
    }
    /// The paint, and the box that its unit points count in. Repeated gradients cover `area`.
    private func paint(_ shading: Shading, for shape: CGRect, over area: CGRect? = nil) -> (Paint, CGRect)? {
        let area = area ?? CGRect(origin: .zero, size: bounds.size)
        func unit(_ p: CGPoint) -> UnitPoint { UnitPoint(x: p.x / max(bounds.width, 0.001), y: p.y / max(bounds.height, 0.001)) }
        let corners = [CGPoint(x: area.minX, y: area.minY), CGPoint(x: area.maxX, y: area.minY), CGPoint(x: area.minX, y: area.maxY), CGPoint(x: area.maxX, y: area.maxY)]
        switch shading.kind {
        case .foreground: return (ForegroundStyle().paint(in: environment), shape)
        case .style(let style): return (style.paint(in: environment), shape)
        case .linear(let g, let a, let b, let options):
            let a = map(a), b = map(b), dx = b.x - a.x, dy = b.y - a.y, far = corners.map { (($0.x - a.x) * dx + ($0.y - a.y) * dy) / max(dx * dx + dy * dy, 1e-6) }
            let (stops, from, to) = options.repeated(g.resolve(environment), from: far.min()!, to: far.max()!)
            return (.linear(stops, unit(CGPoint(x: a.x + dx * from, y: a.y + dy * from)), unit(CGPoint(x: a.x + dx * to, y: a.y + dy * to))), bounds)
        case .radial(let g, let c, let a, let b, let options):
            let c = map(c), start = a * scale, width = (b - a) * scale, far = corners.map { hypot($0.x - c.x, $0.y - c.y) }.max()!
            let (stops, from, to) = options.repeated(g.resolve(environment), from: 0, to: width > 0 ? (far - start) / width : 1)
            return (.radial(stops, center: unit(c), startRadius: start + width * from, endRadius: start + width * to), bounds)
        case .conic(let g, let c, let angle):
            let start = angle.radians + atan2(Double(matrix.b), Double(matrix.a))
            return (.angular(g.resolve(environment), center: unit(map(c)), start: start, end: start + 2 * .pi), bounds)
        case .tiled, .backdrop: return nil
        }
    }
    /// The path is in the context's own coordinates, and the pen in those of the canvas.
    private func draw(_ own: Path, _ shading: Shading, _ drawing: ShapeDrawing) {
        let path = mapped(own)
        if let color = shading.color(in: environment) { add(.shape(path, .color(color), drawing), frame: bounds); return }
        var drawing = drawing
        drawing.blendsNumbers = true
        let pen = drawing.stroke.map { $0.lineWidth / max(scale, 1e-6) / 2 } ?? 0, shape = own.boundingRect.insetBy(dx: -pen, dy: -pen)
        if shape.width > 0, shape.height > 0, shape.width.isFinite, shape.height.isFinite, let paint = stretched(shading, for: shape) {
            if drawing.stroke == nil {
                addMapped([RenderNode(id: 0, frame: shape, content: .shape(own.mapPoints { CGPoint(x: $0.x - shape.minX, y: $0.y - shape.minY) }, paint, drawing))])
            } else {
                // The pen keeps its form, so the line is cut out of the stretched colors.
                let room = drawing.stroke!.lineWidth * max(drawing.stroke!.miterLimit, 1.5), reach = unmap(path.boundingRect.insetBy(dx: -room, dy: -room).intersection(bounds.insetBy(dx: -1, dy: -1)))
                var colors = self
                colors.clips.append(.mask([RenderNode(id: 0, frame: bounds, content: .shape(path, Self.solid, drawing))]))
                colors.addMapped([RenderNode(id: 0, frame: reach, content: .shape(Path(CGRect(origin: .zero, size: reach.size)), paint.moved(from: shape, to: reach), ShapeDrawing(blendsNumbers: true)))])
            }
            return
        }
        let box = path.boundingRect.insetBy(dx: -(drawing.stroke?.lineWidth ?? 0) / 2, dy: -(drawing.stroke?.lineWidth ?? 0) / 2)
        if let (paint, frame) = paint(shading, for: box) {
            if case .color = paint { add(.shape(path, paint, drawing), frame: bounds); return }
            guard frame.width > 0, frame.height > 0, frame.width.isFinite, frame.height.isFinite else { return }
            add(.shape(path.mapPoints { CGPoint(x: $0.x - frame.minX, y: $0.y - frame.minY) }, paint, drawing), frame: frame)
        } else if case .tiled(let image, let origin, let part, let scale) = shading.kind, let tile = resolve(image).image, scale > 0, part.width > 0, part.height > 0, tile.size.width > 0, tile.size.height > 0, box.width < 10_000, box.height < 10_000 {
            // Tiles stay upright. They cover the shape from the last whole tile before it.
            var tile = tile
            if tile.drawing.tint != nil { tile.drawing.tint = .color(.init(red: 1, green: 1, blue: 1)) }  // symbols are white, measured on iOS 18.0 and 27.2
            let whole = CGSize(width: tile.size.width * scale, height: tile.size.height * scale), step = CGSize(width: whole.width * part.width, height: whole.height * part.height), start = map(origin)
            let x = start.x + ((box.minX - start.x) / step.width).rounded(.down) * step.width, y = start.y + ((box.minY - start.y) / step.height).rounded(.down) * step.height
            let columns = Int(((box.maxX - x) / step.width).rounded(.up)), rows = Int(((box.maxY - y) / step.height).rounded(.up))
            guard columns > 0, rows > 0, columns * rows <= 10_000 else { return }
            let isCut = part != CGRect(x: 0, y: 0, width: 1, height: 1)
            let tiles = (0..<(columns * rows)).map { index in
                let place = CGRect(x: x + CGFloat(index % columns) * step.width, y: y + CGFloat(index / columns) * step.height, width: step.width, height: step.height)
                guard isCut else { return RenderNode(id: 0, frame: place, content: .image(tile.source, tile.drawing)) }
                var node = RenderNode(id: 0, frame: place)
                node.clip = Path(CGRect(origin: .zero, size: step))
                node.children = [RenderNode(id: 0, frame: CGRect(x: -part.minX * whole.width, y: -part.minY * whole.height, width: whole.width, height: whole.height), content: .image(tile.source, tile.drawing))]
                return node
            }
            let shape = RenderNode(id: 0, frame: bounds, content: .shape(path, Self.solid, drawing))
            add([wrap(tiles) { $0.mask = [shape] }])
        }
    }
    public func fill(_ path: Path, with shading: Shading, style: FillStyle = FillStyle()) { draw(path, shading, .init(evenOdd: style.isEOFilled)) }
    /// A pen is as wide in every direction, also where the scale is not.
    public func stroke(_ path: Path, with shading: Shading, style: StrokeStyle) {
        var style = style
        style.lineWidth *= scale
        style.dash = style.dash.map { $0 * scale }
        style.dashPhase *= scale
        draw(path, shading, .init(stroke: style))
    }
    public func stroke(_ path: Path, with shading: Shading, lineWidth: CGFloat = 1) { stroke(path, with: shading, style: StrokeStyle(lineWidth: lineWidth)) }

    // MARK: Text, images and symbols

    public struct ResolvedText {
        var text: SwiftUI.ResolvedText
        let engine: any TextEngine
        public var shading: Shading = .foreground { didSet { isShaded = true } }
        var isShaded = false
        nonisolated public func measure(in size: CGSize) -> CGSize { MainActor.assumeIsolated { metrics(size).size } }
        nonisolated public func firstBaseline(in size: CGSize) -> CGFloat { MainActor.assumeIsolated { metrics(size).firstBaseline } }
        nonisolated public func lastBaseline(in size: CGSize) -> CGFloat { MainActor.assumeIsolated { metrics(size).lastBaseline } }
        @MainActor func metrics(_ size: CGSize) -> TextMetrics { engine.measure(text, in: ProposedViewSize(size)) }
    }
    public struct ResolvedImage {
        var image: SwiftUI.ResolvedText.InlineImage?
        public var size: CGSize { image?.size ?? .zero }
        /// From the top edge.
        public var baseline: CGFloat { image.map { $0.size.height - $0.baseline } ?? 0 }
        /// For symbols and template images.
        public var shading: Shading?
    }
    public struct ResolvedSymbol {
        let item: LayoutItem
        public var size: CGSize { MainActor.assumeIsolated { item.size(.unspecified) } }
    }
    public func resolve(_ text: Text) -> ResolvedText { ResolvedText(text: text.resolve(in: environment), engine: host.textEngine) }
    public func resolve(_ image: Image) -> ResolvedImage { ResolvedImage(image: Text(image).resolve(in: environment).runs.lazy.compactMap(\.image).first) }
    /// The view with this tag among the canvas' symbols.
    public func resolveSymbol<ID: Hashable>(id: ID) -> ResolvedSymbol? { symbols[AnyHashable(id)].map { ResolvedSymbol(item: $0) } }
    public func resolve(_ shading: Shading) -> Shading { shading }

    /// The paint for text or an image, which counts in its frame. The matrix comes later, with everything else.
    private func paint(_ shading: Shading, within frame: CGRect) -> Paint? {
        var plain = self
        plain.matrix = (1, 0, 0, 1, 0, 0)
        return plain.paint(shading, for: frame, over: unmap(bounds)).map { $0.moved(from: $1, to: frame) }
    }
    private func frame(_ size: CGSize, _ point: CGPoint, _ anchor: UnitPoint) -> CGRect { CGRect(x: point.x - size.width * anchor.x, y: point.y - size.height * anchor.y, width: size.width, height: size.height) }
    public func draw(_ text: ResolvedText, in rect: CGRect) {
        // Text starts at the top and ends with the last line that fits.
        let size = MainActor.assumeIsolated { text.metrics(rect.size).size }
        draw(text, frame: CGRect(x: rect.minX, y: rect.minY, width: max(rect.width, size.width), height: size.height))
    }
    private func draw(_ text: ResolvedText, frame: CGRect) {
        var string = text.text
        if text.isShaded, let paint = paint(text.shading, within: frame) { for index in string.runs.indices { string.runs[index].paint = paint } }
        addMapped([RenderNode(id: 0, frame: frame, content: .text(string))])
    }
    public func draw(_ text: ResolvedText, at point: CGPoint, anchor: UnitPoint = .center) { draw(text, frame: frame(MainActor.assumeIsolated { text.engine.measure(text.text, in: .unspecified).size }, point, anchor)) }
    public func draw(_ text: Text, in rect: CGRect) { draw(resolve(text), in: rect) }
    public func draw(_ text: Text, at point: CGPoint, anchor: UnitPoint = .center) { draw(resolve(text), at: point, anchor: anchor) }
    public func draw(_ image: ResolvedImage, in rect: CGRect, style: FillStyle = FillStyle()) {
        guard let content = image.image else { return }
        var drawing = content.drawing
        if drawing.tint != nil, let shading = image.shading, let paint = paint(shading, within: rect) { drawing.tint = paint }
        addMapped([RenderNode(id: 0, frame: rect, content: .image(content.source, drawing))])
    }
    public func draw(_ image: ResolvedImage, at point: CGPoint, anchor: UnitPoint = .center) { draw(image, in: frame(image.size, point, anchor)) }
    public func draw(_ image: Image, in rect: CGRect, style: FillStyle = FillStyle()) { draw(resolve(image), in: rect) }
    public func draw(_ image: Image, at point: CGPoint, anchor: UnitPoint = .center) { draw(resolve(image), at: point, anchor: anchor) }
    /// The symbol gets the size of the box as a proposal, and stretches to fill it.
    public func draw(_ symbol: ResolvedSymbol, in rect: CGRect) {
        let size = symbol.size
        guard size.width > 0, size.height > 0 else { return }
        var node = RenderNode(id: 0, frame: CGRect(x: rect.minX, y: rect.minY, width: size.width, height: size.height))
        node.children = MainActor.assumeIsolated { symbol.item.render(in: CGRect(origin: .zero, size: size), .unspecified, place) }
        if rect.size != size { node.transforms = [.scale(x: rect.width / size.width, y: rect.height / size.height, anchor: .topLeading)] }
        addMapped([node])
    }
    public func draw(_ symbol: ResolvedSymbol, at point: CGPoint, anchor: UnitPoint = .center) { draw(symbol, in: frame(symbol.size, point, anchor)) }
}

extension GraphicsContext.GradientOptions {
    /// The colors again and again, to reach from one place to another. They run from 0 to 1 at first.
    func repeated(_ stops: [Paint.Stop], from: CGFloat, to: CGFloat) -> ([Paint.Stop], CGFloat, CGFloat) {
        guard contains(.repeat) || contains(.mirror), from.isFinite, to.isFinite else { return (stops, 0, 1) }
        let first = max(Int(from.rounded(.down)), -100), last = min(max(Int(to.rounded(.up)), first + 1), 100), count = CGFloat(last - first)
        let all = (first..<last).flatMap { turn -> [Paint.Stop] in
            let isBack = contains(.mirror) && turn % 2 != 0
            return (isBack ? stops.reversed() : stops).map { .init(color: $0.color, location: (CGFloat(turn - first) + (isBack ? 1 - $0.location : $0.location)) / count) }
        }
        return (all, CGFloat(first), CGFloat(last))
    }
}
public struct Canvas<Symbols: View>: View, PrimitiveView {
    public typealias Body = Never
    public var symbols: Symbols
    public var renderer: (inout GraphicsContext, CGSize) -> Void
    public var isOpaque: Bool, colorMode: ColorRenderingMode, rendersAsynchronously: Bool
    func makeNode(_ context: NodeContext) -> Node { CanvasNode<Symbols>(context) }
    /// Tag the symbols to find them with `resolveSymbol(id:)`. Colors mix as sRGB in every mode.
    public init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void, @ViewBuilder symbols: () -> Symbols) {
        (isOpaque, self.colorMode, self.rendersAsynchronously, self.renderer, self.symbols) = (opaque, colorMode, rendersAsynchronously, renderer, symbols())
    }
}
extension Canvas where Symbols == EmptyView {
    public init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {
        self.init(opaque: opaque, colorMode: colorMode, rendersAsynchronously: rendersAsynchronously, renderer: renderer) { EmptyView() }
    }
}
/// What the drawing code reads belongs to this node: a change draws again, without looking at the view around the canvas.
private final class CanvasNode<Symbols: View>: EvaluatingNode {
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: Canvas<Symbols>.self) { $0.pointee.symbols as any View } }, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let canvas = view as! Canvas<Symbols>
        var symbols: [AnyHashable: LayoutItem] = [:]
        for item in super.makeItems() { if let tag = item.traits.tag, symbols[tag] == nil { symbols[tag] = item } }
        return [CanvasItem(id: host.itemID(id, 0), env: env, renderer: canvas.renderer, symbols: symbols, isOpaque: canvas.isOpaque, node: self)]
    }
    // The new item draws.
    override func reevaluate() {}
}
final class CanvasItem: LayoutItem {
    let env: EnvironmentValues, renderer: (inout GraphicsContext, CGSize) -> Void, symbols: [AnyHashable: LayoutItem], isOpaque: Bool
    private weak var node: EvaluatingNode?
    init(id: Int, env: EnvironmentValues, renderer: @escaping (inout GraphicsContext, CGSize) -> Void, symbols: [AnyHashable: LayoutItem], isOpaque: Bool, node: EvaluatingNode? = nil) {
        (self.env, self.renderer, self.symbols, self.isOpaque) = (env, renderer, symbols, isOpaque)
        self.node = node
        super.init(id: id)
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let recording = GraphicsContext.Recording()
        var graphics = GraphicsContext(bounds: node.bounds, recording: recording, environment: env, symbols: symbols, place: context.moved(by: rect.origin))
        if let owner = self.node {
            owner.evaluate { renderer(&graphics, rect.size) }
            owner.leaveForNextFrame()
        } else { renderer(&graphics, rect.size) }
        node.children = recording.nodes
        // Drawings end at the canvas's edges.
        node.clip = Path(node.bounds)
        if isOpaque { node.children.insert(RenderNode(id: 0, frame: node.bounds, content: .shape(Path(node.bounds), .color(.init(red: 0, green: 0, blue: 0, opacity: 1)), .init())), at: 0) }
        // Drawings change at once. Symbols can have animations of their own, for which each needs its own place among the others.
        if symbols.isEmpty { node.isDrawing = true } else {
            var count = 0
            GraphicsContext.number(&node.children) { count += 1; return context.host.itemID(id, count) }
        }
        node.contentShape = Path(node.bounds)  // takes touches where nothing is drawn too
        node.animation = .use(nil)
        // Blend modes see only what the canvas has drawn itself.
        if recording.blends { node.compositing = .group }
        node.accessibility = AccessibilityProperties(isHidden: true)
        return [node]
    }
}
extension GraphicsContext {
    static func number(_ nodes: inout [RenderNode], _ next: () -> Int) {
        for index in nodes.indices {
            nodes[index].id = next()
            number(&nodes[index].children, next)
            if nodes[index].mask != nil { number(&nodes[index].mask!, next) }
        }
    }
}
