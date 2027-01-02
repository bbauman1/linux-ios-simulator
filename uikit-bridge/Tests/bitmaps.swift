// UIKit drawing in bitmap contexts that the app makes itself.
import Foundation
import UIKit

@main struct BitmapTests {
    @MainActor static func main() {
        var failed = 0
        func check(_ ok: Bool, _ what: String) { if !ok { failed += 1; print("FAILED:", what) } }
        func context(_ info: CGImageAlphaInfo, _ data: UnsafeMutableRawPointer? = nil) -> CGContext {
            CGContext(data: data, width: 40, height: 20, bitsPerComponent: 8, bytesPerRow: 160, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: info.rawValue)!
        }
        func pixel(_ c: CGContext, _ x: Int, _ y: Int) -> [UInt8] { let p = c.data!.assumingMemoryBound(to: UInt8.self) + y * 160 + x * 4; return (0..<4).map { p[$0] } }

        let view = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 20)), top = UIView(frame: CGRect(x: 0, y: 0, width: 40, height: 10))
        view.backgroundColor = .blue; top.backgroundColor = .red; view.addSubview(top)
        let own = context(.premultipliedLast)
        check(pixel(own, 5, 5) == [0, 0, 0, 0], "empty at first")
        own.translateBy(x: 0, y: 20); own.scaleBy(x: 1, y: -1)
        view.layer.render(in: own)
        check(pixel(own, 5, 5) == [255, 0, 0, 255] && pixel(own, 5, 15) == [0, 0, 255, 255], "a layer, the right way up: \(pixel(own, 5, 5)) \(pixel(own, 5, 15))")
        view.backgroundColor = .green
        view.layer.render(in: own)
        check(pixel(own, 5, 15) == [0, 255, 0, 255], "drawn again after the app has looked")

        UIGraphicsPushContext(own)
        check(UIGraphicsGetCurrentContext() === own, "the current context is the app's own object")
        UIColor.white.setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 10, height: 5))
        UIGraphicsGetCurrentContext()!.fill(CGRect(x: 20, y: 0, width: 10, height: 5))
        UIGraphicsPopContext()
        check(pixel(own, 5, 2) == [255, 255, 255, 255] && pixel(own, 25, 2) == [255, 255, 255, 255] && pixel(own, 15, 2) == [255, 0, 0, 255], "UIKit's functions draw in it")
        check(UIGraphicsGetCurrentContext() == nil, "nothing is left over")

        // The app's own memory, without a call that would bring it up to date
        let memory = UnsafeMutableRawPointer.allocate(byteCount: 3200, alignment: 16)
        memory.initializeMemory(as: UInt8.self, repeating: 0, count: 3200)
        do {
            let theirs = context(.premultipliedLast, memory)
            view.layer.render(in: theirs)
            check(memory.load(fromByteOffset: 5 * 160 + 21, as: UInt8.self) == 255, "memory of the app")
        }
        memory.deallocate()

        // A format that the renderer can't draw on itself: alpha comes first in memory
        let odd = context(.premultipliedFirst)
        check(pixel(odd, 5, 5) == [0, 0, 0, 0], "empty at first")
        view.layer.render(in: odd)
        check(pixel(odd, 5, 5) == [255, 0, 255, 0], "alpha first: \(pixel(odd, 5, 5))")

        // A gray picture is still gray after UIKit had it
        let gray = CGContext(data: nil, width: 13, height: 7, bitsPerComponent: 8, bytesPerRow: 13, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)!.makeImage()!, kept = UIImage(cgImage: gray).cgImage!
        check(kept.colorSpace?.model == .monochrome && kept.bitsPerPixel == 8 && kept.bytesPerRow == gray.bytesPerRow, "gray: \(kept.bitsPerPixel) bits")
        // What UIGraphics draws has blue first, then green, red and alpha
        for opaque in [false, true] {
            let how = UIGraphicsImageRendererFormat(); how.opaque = opaque; how.scale = 1
            let drawn = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4), format: how).image { _ in UIColor(red: 1, green: 0.4, blue: 0.2, alpha: 1).setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 4, height: 4)) }.cgImage!
            check(drawn.bitmapInfo.rawValue == (opaque ? 8198 : 8194), "blue first: \(drawn.bitmapInfo.rawValue)"); check(Array((drawn.dataProvider!.data! as Data).prefix(4)) == [51, 102, 255, 255], "its bytes")
        }
        weak var freed: CGImage?
        autoreleasepool { let c = context(.premultipliedLast).makeImage()!; freed = c; _ = UIImage(cgImage: c).cgImage }
        check(freed == nil, "a picture is released")

        // The context goes away with its last user
        weak var gone: CGContext?
        autoreleasepool { let c = context(.premultipliedLast); gone = c; view.layer.render(in: c) }
        check(gone == nil, "released")
        print(failed == 0 ? "bitmaps: all passed" : "bitmaps: \(failed) FAILED")
        exit(failed == 0 ? 0 : 1)
    }
}
