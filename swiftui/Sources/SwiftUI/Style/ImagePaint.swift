import Foundation

/// Fills shapes and texts with copies of an image, side by side.
public struct ImagePaint: ShapeStyle, PaintableStyle {
    public var image: Image
    /// The part of the image to use, in unit points.
    public var sourceRect: CGRect
    public var scale: CGFloat
    public init(image: Image, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) {
        (self.image, self.sourceRect, self.scale) = (image, sourceRect, scale)
    }
    func paint(in env: EnvironmentValues) -> Paint {
        MainActor.assumeIsolated {
            // The image has the color around it, unless that is made of an image itself.
            var env = env.isPaintingImage ? env.withoutForeground : env
            env.isPaintingImage = true
            guard let found = Text(image).resolve(in: env).runs.lazy.compactMap(\.image).first else { return .color(Color.clear.resolve(in: env)) }
            var part = sourceRect
            if case .system(let request) = found.source, let ink = env.editing?.host.symbolMetrics(request)?.outline {
                // Symbols are tiled without the room that they otherwise have around them. Measured on iOS 18.0 and 27.2.
                part = CGRect(x: ink.minX + part.minX * ink.width, y: ink.minY + part.minY * ink.height, width: part.width * ink.width, height: part.height * ink.height)
            }
            return .image(found, part: part, scale: scale, opacity: 1)
        }
    }
}
extension ShapeStyle where Self == ImagePaint {
    public static func image(_ image: Image, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) -> ImagePaint {
        ImagePaint(image: image, sourceRect: sourceRect, scale: scale)
    }
}
private struct PaintsImageKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { fileprivate var isPaintingImage: Bool { get { self[PaintsImageKey.self] } set { self[PaintsImageKey.self] = newValue } } }
