// A cache for objects of any class, asked for textures, and a path that hands its pieces to a block.
import Metal
import UIKit

final class Cache {
    private var kept: [String: AnyObject] = [:]
    var made = 0
    func texture(_ name: String, _ make: () -> MTLTexture) -> MTLTexture { object(name, size: { $0.width }, make) }
    func text(_ name: String) -> NSString { object(name, size: { $0.length }) { "text" } }
    private func object<Value: AnyObject>(_ name: String, size: (Value) -> Int, _ make: () -> Value) -> Value {
        if let old = kept[name] as? Value { return old }
        let new = make()
        made += size(new)
        kept[name] = new
        return new
    }
}
extension CGPath {
    func each(_ body: @escaping @convention(block) (CGPathElement) -> Void) {
        typealias Body = @convention(block) (CGPathElement) -> Void
        let call: @convention(c) (UnsafeMutableRawPointer, UnsafePointer<CGPathElement>) -> Void = { unsafeBitCast($0, to: Body.self)($1.pointee) }
        apply(info: unsafeBitCast(body, to: UnsafeMutableRawPointer.self), function: unsafeBitCast(call, to: CGPathApplierFunction.self))
    }
}
/// Takes the compiler too long if simd has an operator for each of its types.
func weights(_ r: Int, _ s: Float) -> [Float] { let wide = r > 1; let all = wide ? (-r...r).map { $0 == 0 ? 1 : exp(-Float($0 * $0) / (2 * s * s)) } : [1]; return all }

@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        let device = MTLCreateSystemDefaultDevice()!, cache = Cache()
        let make = { device.makeTexture(descriptor: .texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 8, height: 4, mipmapped: false))! }
        let a = cache.texture("a", make), b = cache.texture("a", make)
        check("a kept texture", a === b && cache.made == 8)
        check("another class", cache.text("b") == "text" && cache.made == 12)
        let path = CGMutablePath(); path.move(to: .zero); path.addLine(to: CGPoint(x: 3, y: 4)); path.addQuadCurve(to: CGPoint(x: 9, y: 9), control: CGPoint(x: 5, y: 6)); path.closeSubpath()
        var kinds: [CGPathElementType] = [], last = CGPoint.zero
        path.each { kinds.append($0.type); if $0.type == .addQuadCurveToPoint { last = $0.points[1] } }
        check("pieces of a path", kinds == [.moveToPoint, .addLineToPoint, .addQuadCurveToPoint, .closeSubpath] && last == CGPoint(x: 9, y: 9))
        check("weights", weights(2, 1).count == 5 && abs(weights(2, 1)[1] - 0.6065) < 0.001)
        check("headroom", UIScreen.main.potentialEDRHeadroom == 1)
        print(failed == 0 ? "metal-caches: all passed" : "metal-caches: \(failed) failed")
    }
}
