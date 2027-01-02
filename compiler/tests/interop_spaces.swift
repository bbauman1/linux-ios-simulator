// Color spaces with numbers of their own
import CoreGraphics
import Foundation
nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failed += 1 } }
func near(_ a: [CGFloat]?, _ b: [CGFloat], _ by: CGFloat = 0.005) -> Bool { guard let a, a.count == b.count else { return false }; return zip(a, b).allSatisfy { abs($0 - $1) < by } }
func inSRGB(_ color: CGColor) -> CGColor? { color.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil) }
let linear = CGColorSpace(name: CGColorSpace.linearSRGB)
check(linear?.name as String? == "kCGColorSpaceLinearSRGB" && linear?.model == .rgb, "a space with linear light")
check(near(linear.flatMap { CGColor(colorSpace: $0, components: [0.5, 0, 1, 0.5]) }.flatMap(inSRGB)?.components, [0.7354, 0, 1, 0.5]), "its colors get brighter in sRGB")
check(near(linear.flatMap { CGColor(colorSpace: $0, components: [0.5, 0, 1, 0.5]) }?.components, [0.5, 0, 1, 0.5]), "a color keeps its own numbers")
let cmyk = CGColorSpaceCreateDeviceCMYK()
check(cmyk.numberOfComponents == 4 && near(CGColor(colorSpace: cmyk, components: [0, 1, 1, 0.5, 1]).flatMap(inSRGB)?.components, [0.5, 0, 0, 1]), "four inks")
let lab = CGColorSpace(name: CGColorSpace.genericLab)
check(near(lab.flatMap { CGColor(colorSpace: $0, components: [100, 0, 0, 1]) }.flatMap(inSRGB)?.components, [1, 1, 1, 1], 0.01), "white in Lab")
check(CGColorSpace(name: "nothing" as CFString) == nil, "no space of an unknown name")
let p3 = CGColorSpace(name: CGColorSpace.displayP3)!, profile = p3.copyICCData(), again = profile.flatMap { CGColorSpace(iccData: $0) }
check((profile?.length ?? 0) > 200 && again?.model == .rgb && again?.name == nil, "a profile of Display P3, and a space from it")
let a = CGColor(colorSpace: p3, components: [0.2, 0.8, 0.3, 1])!, b = again.flatMap { CGColor(colorSpace: $0, components: [0.2, 0.8, 0.3, 1]) }
check(near(b?.components, a.components!, 0.01), "both show the same color: \(a.components!) \(b?.components ?? [])")
@_silgen_name("CGColorSpaceCreateWithICCData") func spaceForC(_ data: UnsafeRawPointer) -> Unmanaged<CGColorSpace>?
let kept = profile! as NSData, forC = spaceForC(Unmanaged.passUnretained(kept).toOpaque())?.takeRetainedValue()
check(forC?.model == .rgb && near(forC.flatMap { CGColor(colorSpace: $0, components: [0.2, 0.8, 0.3, 1]) }?.components, a.components!, 0.01), "the same space for Objective-C")
@_silgen_name("SIMColorSpaceCopyProfile") func profileForC(_ space: UnsafeRawPointer) -> UnsafeMutableRawPointer?
check(profileForC(Unmanaged.passUnretained(p3).toOpaque()).map { Unmanaged<NSData>.fromOpaque($0).takeRetainedValue() } == kept, "its profile for Objective-C")
check(CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(alpha: .premultipliedFirst, byteOrder: .order32Little)) != nil, "a context from a bitmap info")
// The colors of a space also count when only its numbers are given.
var pixel = [UInt8](repeating: 0, count: 4)
let page = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
page.setFillColorSpace(linear!); page.setFillColor([0.5, 0, 1, 1]); page.fill(CGRect(x: 0, y: 0, width: 1, height: 1)); page.flush()
check(pixel[0] > 185 && pixel[0] < 190 && pixel[2] == 255, "drawn: \(pixel)")
let store = NSMutableData(), consumer = CGDataConsumer(data: store); _ = consumer?._put(Data([1, 2, 3])); check(store.length == 3, "bytes go to a consumer")
print(failed == 0 ? "all good" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
