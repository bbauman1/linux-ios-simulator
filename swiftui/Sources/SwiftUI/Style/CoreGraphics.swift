import Foundation

/// Pixels made while the app runs, in premultiplied RGBA with 8 bits per component.
@_spi(Host) public final class PixelImage: Hashable, Sendable {
    public let width: Int, height: Int
    private let bytes: Data?, read: (@Sendable () -> Data)?
    /// Gives the engine's image, retained, if there is one already. Then its pixels are only copied for those who read them.
    public let engineImage: (@Sendable () -> UnsafeMutableRawPointer)?
    public var rgba: Data { bytes ?? read?() ?? Data() }
    public init(width: Int, height: Int, rgba: Data) { (self.width, self.height, bytes, read, engineImage) = (width, height, rgba, nil, nil) }
    init(width: Int, height: Int, engineImage: @escaping @Sendable () -> UnsafeMutableRawPointer, read: @escaping @Sendable () -> Data) {
        (self.width, self.height, bytes, self.read, self.engineImage) = (width, height, nil, read, engineImage)
    }
    public static func == (a: PixelImage, b: PixelImage) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }

    /// What a host made of the pixels to draw them. Kept here, as a new copy in every frame takes long, and the engine only
    /// keeps scaled copies of images it knows.
    public final class Made: @unchecked Sendable {
        private let lock = NSLock()
        private var object: AnyObject?
        public func value<T: AnyObject>(_ make: () -> T) -> T {
            lock.lock()
            defer { lock.unlock() }
            if let object = object as? T { return object }
            let new = make()
            object = new
            return new
        }
    }
    public let made = Made()
    /// Set before anyone else sees the image: draws it again for dark mode, where that can look different.
    nonisolated(unsafe) var drawDark: (@MainActor @Sendable () -> PixelImage?)?
    private let dark = Made()
    func look(_ scheme: ColorScheme) -> PixelImage {
        guard scheme == .dark, let drawDark else { return self }
        // Views are laid out on the main actor only.
        return dark.value { MainActor.assumeIsolated { drawDark() } ?? self }
    }
}

// The shared Core Graphics types come from frameworks/. The core also builds without them, because
// they need the rendering engine. Then it has only the few names that its own interface uses.
#if canImport(CoreGraphics)
@_exported import CoreGraphics

extension Path {
    /// Rounds the corner at `tangent1End`, on the way from the current point to `tangent2End`.
    public mutating func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat, transform: CGAffineTransform = .identity) {
        var path = cgPath.mutableCopy() ?? CGMutablePath()
        if path.isEmpty { path = CGMutablePath(); path.move(to: tangent1End) }
        path.addArc(tangent1End: tangent1End, tangent2End: tangent2End, radius: radius, transform: transform)
        self = Path(path)
    }
    public init(_ path: CGPath) {
        self.init()
        path.applyWithBlock {
            let p = $0.pointee.points
            switch $0.pointee.type {
            case .moveToPoint: move(to: p[0])
            case .addLineToPoint: addLine(to: p[0])
            case .addQuadCurveToPoint: addQuadCurve(to: p[1], control: p[0])
            case .addCurveToPoint: addCurve(to: p[2], control1: p[0], control2: p[1])
            case .closeSubpath: closeSubpath()
            }
        }
    }
    public init(_ path: CGMutablePath) { self.init(path as CGPath) }
    public var cgPath: CGPath {
        let path = CGMutablePath()
        for element in elements {
            switch element {
            case .move(let p): path.move(to: p)
            case .line(let p): path.addLine(to: p)
            case .quadCurve(let p, let c): path.addQuadCurve(to: p, control: c)
            case .curve(let p, let a, let b): path.addCurve(to: p, control1: a, control2: b)
            case .closeSubpath: path.closeSubpath()
            }
        }
        return path
    }
    public func applying(_ transform: CGAffineTransform) -> Path { mapPoints { $0.applying(transform) } }
    public mutating func addPath(_ path: Path, transform: CGAffineTransform) { addPath(path.applying(transform)) }
    private mutating func add(_ transform: CGAffineTransform, _ part: (inout Path) -> Void) {
        var path = Path()
        part(&path)
        addPath(path.applying(transform))
    }
    public mutating func addRect(_ rect: CGRect, transform: CGAffineTransform) { add(transform) { $0.addRect(rect) } }
    public mutating func addRects(_ rects: [CGRect], transform: CGAffineTransform = .identity) { add(transform) { path in rects.forEach { path.addRect($0) } } }
    public mutating func addLines(_ points: [CGPoint], transform: CGAffineTransform) { add(transform) { $0.addLines(points) } }
    public mutating func addEllipse(in rect: CGRect, transform: CGAffineTransform) { add(transform) { $0.addEllipse(in: rect) } }
    public mutating func addRoundedRect(in rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous, transform: CGAffineTransform) { add(transform) { $0.addRoundedRect(in: rect, cornerSize: cornerSize, style: style) } }
    public mutating func addArc(center: CGPoint, radius: CGFloat, startAngle: Angle, endAngle: Angle, clockwise: Bool, transform: CGAffineTransform) { add(transform) { $0.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: clockwise) } }
    public mutating func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: Angle, delta: Angle, transform: CGAffineTransform) { add(transform) { $0.addRelativeArc(center: center, radius: radius, startAngle: startAngle, delta: delta) } }
    public mutating func addRoundedRect(in rect: CGRect, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous, transform: CGAffineTransform = .identity) { add(transform) { $0.addPath(UnevenRoundedRectangle(cornerRadii: cornerRadii, style: style).path(in: rect)) } }
    /// One outline without overlaps.
    public func normalized(eoFill: Bool = true) -> Path { Path(cgPath.normalized(using: eoFill ? .evenOdd : .winding)) }
    public func strokedPath(_ style: StrokeStyle) -> Path {
        let path = style.dash.isEmpty ? cgPath : cgPath.copy(dashingWithPhase: style.dashPhase, lengths: style.dash)
        return Path(path.copy(strokingWithWidth: style.lineWidth, lineCap: style.lineCap, lineJoin: style.lineJoin, miterLimit: style.miterLimit))
    }
    public func union(_ other: Path, eoFill: Bool = false) -> Path { Path(cgPath.union(other.cgPath, using: eoFill ? .evenOdd : .winding)) }
    public func intersection(_ other: Path, eoFill: Bool = false) -> Path { Path(cgPath.intersection(other.cgPath, using: eoFill ? .evenOdd : .winding)) }
    public func subtracting(_ other: Path, eoFill: Bool = false) -> Path { Path(cgPath.subtracting(other.cgPath, using: eoFill ? .evenOdd : .winding)) }
    public func symmetricDifference(_ other: Path, eoFill: Bool = false) -> Path { Path(cgPath.symmetricDifference(other.cgPath, using: eoFill ? .evenOdd : .winding)) }
}

extension Shape {
    nonisolated public func union<T: Shape>(_ other: T, eoFill: Bool = false) -> some Shape { _CombinedShape(a: self, b: other) { $0.union($1, eoFill: eoFill) } }
    nonisolated public func intersection<T: Shape>(_ other: T, eoFill: Bool = false) -> some Shape { _CombinedShape(a: self, b: other) { $0.intersection($1, eoFill: eoFill) } }
    nonisolated public func subtracting<T: Shape>(_ other: T, eoFill: Bool = false) -> some Shape { _CombinedShape(a: self, b: other) { $0.subtracting($1, eoFill: eoFill) } }
    nonisolated public func symmetricDifference<T: Shape>(_ other: T, eoFill: Bool = false) -> some Shape { _CombinedShape(a: self, b: other) { $0.symmetricDifference($1, eoFill: eoFill) } }
}
extension PixelImage {
    convenience init?(_ image: CGImage) {
        if !image.isMask {
            self.init(width: image.width, height: image.height, engineImage: { image._simRetained }) {
                var data = Data(count: image.width * image.height * 4)
                _ = data.withUnsafeMutableBytes { image._simRead(into: $0.baseAddress!, bytesPerRow: image.width * 4) }
                return data
            }
            return
        }
        let format = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: format) else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        self.init(context)
    }
    convenience init?(_ context: CGContext) {
        guard let data = context.data else { return nil }
        self.init(width: context.width, height: context.height, rgba: Data(bytes: data, count: context.width * context.height * 4))
    }
}
extension Image {
    nonisolated public init(decorative image: CGImage, scale: CGFloat, orientation: Orientation = .up) { self.init(pixels: PixelImage(image), scale: scale, label: nil) }
    nonisolated public init(_ image: CGImage, scale: CGFloat, orientation: Orientation = .up, label: Text) { self.init(pixels: PixelImage(image), scale: scale, label: label) }
    /// Only `up` is drawn as asked. The others are shown as stored.
    public enum Orientation: UInt8, CaseIterable, Hashable, Sendable { case up, upMirrored, down, downMirrored, leftMirrored, right, rightMirrored, left }
}
extension Color {
    @available(*, deprecated, message: "Use Color(cgColor:) instead")
    // Generic, so that Color(.clear) can only mean the UIColor, as on Apple. Both have colors of the same names.
    @_disfavoredOverload
    nonisolated public init<C: CGColor>(_ cgColor: C) { self.init(cgColor: cgColor) }
    nonisolated public init(cgColor: CGColor) {
        let c = (cgColor.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil) ?? cgColor).components ?? [0, 0, 0, 1]
        if c.count >= 4 { self.init(red: c[0], green: c[1], blue: c[2], opacity: c[3]) } else { self.init(white: c[0], opacity: c.last ?? 1) }
    }
}
extension Color {
    /// Only colors that are the same everywhere have one.
    nonisolated public var cgColor: CGColor? {
        switch provider {
        case .fixed(let c): c.cgColor
        case .opacity(let c, let opacity): c.cgColor.flatMap { $0.copy(alpha: $0.alpha * opacity) }
        default: nil
        }
    }
}
extension Color.Resolved {
    public var cgColor: CGColor { CGColor(srgbRed: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(opacity)) }
}
extension GraphicsContext {
    public var transform: CGAffineTransform {
        get { CGAffineTransform(a: matrix.a, b: matrix.b, c: matrix.c, d: matrix.d, tx: matrix.tx, ty: matrix.ty) }
        set { matrix = (newValue.a, newValue.b, newValue.c, newValue.d, newValue.tx, newValue.ty) }
    }
    public mutating func concatenate(_ matrix: CGAffineTransform) { transform = matrix.concatenating(transform) }
    /// Draws into a bitmap of the canvas' size, which then becomes one of its images.
    public func withCGContext(content: (CGContext) throws -> Void) rethrows {
        let scale = environment.displayScale, width = Int((bounds.width * scale).rounded(.up)), height = Int((bounds.height * scale).rounded(.up))
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
        // SwiftUI's y axis points down.
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        context.concatenate(transform)
        try content(context)
        guard let pixels = PixelImage(context) else { return }
        var whole = self  // the bitmap has the transform already
        whole.matrix = (1, 0, 0, 1, 0, 0)
        whole.add(.image(.pixels(pixels, label: nil), ImageDrawing()), frame: CGRect(x: 0, y: 0, width: CGFloat(width) / scale, height: CGFloat(height) / scale))
    }
}
public struct TransformedShape<Content: Shape>: Shape {
    public var shape: Content, transform: CGAffineTransform
    nonisolated public init(shape: Content, transform: CGAffineTransform) { (self.shape, self.transform) = (shape, transform) }
    nonisolated public func path(in rect: CGRect) -> Path { shape.path(in: rect).applying(transform) }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { shape.sizeThatFits(proposal) }
    nonisolated public var animatableData: Content.AnimatableData { get { shape.animatableData } set { shape.animatableData = newValue } }
}
extension Shape {
    nonisolated public func transform(_ transform: CGAffineTransform) -> TransformedShape<Self> { .init(shape: self, transform: transform) }
}
extension VisualEffect {
    public func transformEffect(_ transform: CGAffineTransform) -> some VisualEffect { addingInEnvironment { node, _ in node.transforms.append(.matrix(ProjectionTransform(transform).values)) } }
}
#else
public enum CGLineCap: Int32, Sendable { case butt, round, square }
public enum CGLineJoin: Int32, Sendable { case miter, round, bevel }
public typealias CFTimeInterval = Double
public struct CGVector: Hashable, Sendable { public var dx: CGFloat, dy: CGFloat; public init(dx: CGFloat, dy: CGFloat) { (self.dx, self.dy) = (dx, dy) } }
#endif
