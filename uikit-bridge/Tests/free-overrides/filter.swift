import CoreImage

// The file doesn't import UIKit, and Core Image still sets the filter's values by their names.
final class FilterMaker: NSObject, CIFilterConstructor { func filter(withName name: String) -> CIFilter? { name == "Halved" ? HalvedFilter() : nil } }
class HalvedFilter: CIFilter {
    @objc var inputImage: CIImage?
    @objc var inputPart: NSNumber = 1
    override var outputImage: CIImage? { inputImage.map { $0.cropped(to: CGRect(x: 0, y: 0, width: $0.extent.width * CGFloat(inputPart.doubleValue), height: 8)) } }
}
