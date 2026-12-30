import Foundation

/// A drawing to use again and again. It is kept as pixels, as many as the context it was made for shows.
public final class CGLayer {
    public let size: CGSize
    public let context: CGContext?

    public init?(_ context: CGContext, size: CGSize, auxiliaryInfo: CFDictionary?) {
        let t = context.ctm, scale = max(hypot(t.a, t.b), hypot(t.c, t.d))
        guard size.width > 0, size.height > 0, scale > 0,
              let own = CGContext(data: nil, width: Int((size.width * scale).rounded(.up)), height: Int((size.height * scale).rounded(.up)), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        own.scaleBy(x: scale, y: scale)
        self.size = size; self.context = own
        area = CGSize(width: CGFloat(own.width) / scale, height: CGFloat(own.height) / scale)
    }
    /// The size with whole pixels
    fileprivate let area: CGSize
}
extension CGContext {
    public func draw(_ layer: CGLayer, at point: CGPoint) { layer.context?.makeImage().map { draw($0, in: CGRect(origin: point, size: layer.area)) } }
    public func draw(_ layer: CGLayer, in rect: CGRect) {
        layer.context?.makeImage().map { draw($0, in: CGRect(x: rect.minX, y: rect.minY, width: rect.width * layer.area.width / layer.size.width, height: rect.height * layer.area.height / layer.size.height)) }
    }
}
