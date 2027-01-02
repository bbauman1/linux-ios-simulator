import Foundation
@_implementationOnly import SimRender
// For uikit-bridge/, not for apps: hands the renderer's objects to and from the CoreGraphics objects of our Objective-C UIKit.
/// Draws in the background of a thread that draws frames: the frames get most cores.
public func _simYielding<T>(_ draw: () -> T) -> T {
    sr_thread_yields(true); defer { sr_thread_yields(false) }
    return draw()
}
extension CGPath {
    /// Takes over a path of the renderer.
    public static func _sim(taking ref: UnsafeMutableRawPointer) -> CGPath { CGPath(taking: OpaquePointer(ref)) }
    public var _simRef: UnsafeMutableRawPointer { UnsafeMutableRawPointer(ref) }
    public static func _sim(copying ref: UnsafeMutableRawPointer) -> CGPath { CGPath(taking: sr_path_copy(OpaquePointer(ref))) }
    public var _simCopy: UnsafeMutableRawPointer { UnsafeMutableRawPointer(sr_path_copy(ref)) }
}
extension CGImage {
    /// 8 bits, red first, alpha multiplied in. Copies the pixels.
    public static func _sim(rgba: UnsafeRawPointer, width: Int, height: Int, bytesPerRow: Int, opaque: Bool) -> CGImage? {
        guard let ref = sr_image_create_rgba(rgba, Int32(width), Int32(height), Int64(bytesPerRow), true, 1) else { return nil }
        let space = CGColorSpace(name: CGColorSpace.sRGB)!, alpha: CGImageAlphaInfo = opaque ? .noneSkipLast : .premultipliedLast
        return CGImage(taking: ref, format: PixelFormat(space: space, info: CGBitmapInfo(rawValue: alpha.rawValue), bitsPerPixel: nil)!, space: space)
    }
    /// Frames of a video: 8 bits, blue first, without alpha. Copies the pixels.
    public static func _sim(bgrx: UnsafeRawPointer, width: Int, height: Int, bytesPerRow: Int) -> CGImage? {
        let space = CGColorSpaceCreateDeviceRGB(), info = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        guard width > 0, height > 0, let format = PixelFormat(space: space, info: info, bitsPerPixel: 32),
              let ref = makeImage(format.toRGBA(bgrx, width: width, height: height, bytesPerRow: bytesPerRow), width, height) else { return nil }
        return CGImage(taking: ref, format: format, space: space, bytesPerRow: bytesPerRow)
    }
    /// The pixels in that form
    public func _simRead(into bytes: UnsafeMutableRawPointer, bytesPerRow: Int) -> Bool { sr_image_read_rgba(ref, bytes, Int64(bytesPerRow), true) }
    public var _simRetained: UnsafeMutableRawPointer { sr_retain(UnsafeMutableRawPointer(ref)); return UnsafeMutableRawPointer(ref) }
    public static func _sim(retaining ref: UnsafeMutableRawPointer, alpha: CGImageAlphaInfo = .premultipliedLast) -> CGImage { _sim(retaining: ref, alpha: alpha, gray: false) }
    public static func _sim(retaining ref: UnsafeMutableRawPointer, info: CGBitmapInfo) -> CGImage {
        sr_retain(ref); let space = CGColorSpace(name: CGColorSpace.sRGB)!
        return CGImage(taking: OpaquePointer(ref), format: PixelFormat(space: space, info: info, bitsPerPixel: 32)!, space: space)
    }
    public static func _sim(retaining ref: UnsafeMutableRawPointer, alpha: CGImageAlphaInfo, gray: Bool) -> CGImage {
        sr_retain(ref)
        let space = gray ? CGColorSpaceCreateDeviceGray() : CGColorSpace(name: CGColorSpace.sRGB)!
        return CGImage(taking: OpaquePointer(ref), format: PixelFormat(space: space, info: CGBitmapInfo(rawValue: alpha.rawValue), bitsPerPixel: nil)!, space: space)
    }
}
extension CGColor {
    public var _simComponents: [Double] { srgb }
}
extension CGContext {
    /// The context that UIKit is drawing in, with UIKit's origin at the top left. `owner` is the Objective-C context.
    public static func _sim(live ref: UnsafeMutableRawPointer, owner: UnsafeMutableRawPointer) -> CGContext { CGContext(live: OpaquePointer(ref), owner: owner) }
    /// The renderer's context, for code that draws with it directly.
    public var _simLive: UnsafeMutableRawPointer { UnsafeMutableRawPointer(ref) }
}
