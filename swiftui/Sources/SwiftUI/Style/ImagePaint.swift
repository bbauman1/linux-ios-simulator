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
            let env = env.withoutForeground
            guard let found = Text(image).resolve(in: env).runs.lazy.compactMap(\.image).first else { return .color(Color.clear.resolve(in: env)) }
            return .image(found, part: sourceRect, scale: scale, opacity: 1)
        }
    }
}
extension ShapeStyle where Self == ImagePaint {
    public static func image(_ image: Image, sourceRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), scale: CGFloat = 1) -> ImagePaint {
        ImagePaint(image: image, sourceRect: sourceRect, scale: scale)
    }
}
