import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

final class Swap: CIFilter {
  var inputImage: CIImage?, inputAmount: NSNumber = 1
  override var outputImage: CIImage? { inputImage.map { $0.applyingFilter("CIColorInvert") } }
  override var attributes: [String: Any] { [kCIAttributeFilterDisplayName: "Swapped"] }
}
final class Maker: NSObject, CIFilterConstructor { func filter(withName name: String) -> CIFilter? { name == "MySwap" ? Swap() : nil } }

func plain(_ v: Any?) -> [Double]? {
  switch v {
  case let n as NSNumber: [n.doubleValue]
  case let n as CGFloat: [Double(n)]
  case let n as Float: [Double(n)]
  case let n as Double: [n]
  case let n as Int: [Double(n)]
  case let n as Bool: [n ? 1 : 0]
  case let v as CIVector: (0..<v.count).map { Double(v.value(at: $0)) }
  case let c as CIColor: [c.red, c.green, c.blue, c.alpha].map { Double($0) }
  default: nil
  }
}
@main struct Main {
  static func main() {
    let all = CIFilter.filterNames(inCategory: nil); check(all.count > 240, "\(all.count) filters")
    same(CIFilter.filterNames(inCategory: kCICategorySharpen), ["CISharpenLuminance", "CIUnsharpMask"], "a category"); check(CIFilter.filterNames(inCategories: [kCICategoryBlur, kCICategoryVideo]).contains("CIGaussianBlur"), "two categories")
    let blur = CIFilter(name: "CIGaussianBlur")!, radius = blur.attributes[kCIInputRadiusKey] as? [String: Any]
    same(blur.attributes[kCIAttributeFilterDisplayName] as? String, "Gaussian Blur", "its name"); same(blur.inputKeys, ["inputImage", "inputRadius"], "its keys"); same(radius?[kCIAttributeSliderMax] as? Float, 100, "a slider's end"); same(radius?[kCIAttributeClass] as? String, "NSNumber", "a class")
    same(CIFilter.localizedName(forFilterName: "CIAdditionCompositing"), "Addition", "a name"); same(CIFilter.localizedName(forCategory: kCICategoryNonSquarePixels), "Non-Square Pixels", "a category's name")
    var wrong: [String] = []
    for name in all { let f = CIFilter(name: name)!; for key in f.inputKeys {
      guard let fact = (f.attributes[key] as? [String: Any])?[kCIAttributeDefault], let want = plain(fact) else { continue }
      let have = plain(f.value(forKey: key)); if have == nil || have!.count != want.count || zip(have!, want).contains(where: { abs($0 - $1) > 1e-4 * max(1, abs($1)) }) { wrong.append("\(name).\(key) is \(have ?? []), \(want) at Apple") }
    } }
    check(wrong.isEmpty, "defaults:\n  " + wrong.joined(separator: "\n  "))
    CIFilter.registerName("MySwap", constructor: Maker(), classAttributes: [kCIAttributeFilterDisplayName: "Swap", kCIAttributeFilterCategories: ["Mine"]])
    let mine = CIFilter(name: "MySwap"); check(mine != nil, "an app's own filter"); same(CIFilter.filterNames(inCategory: "Mine"), ["MySwap"], "in its own category"); same(CIFilter.localizedName(forFilterName: "MySwap"), "Swap", "its name")
    same(mine?.inputKeys, ["inputImage", "inputAmount"], "what it takes"); same(mine?.attributes[kCIAttributeFilterDisplayName] as? String, "Swapped", "what it says")
    finish("Facts about filters")
  }
}
