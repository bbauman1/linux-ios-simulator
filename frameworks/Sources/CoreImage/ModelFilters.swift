import CoreGraphics
import CoreVideo
import Foundation

// Filters that hand the picture to an app's own Core ML model, or to Vision, which are loaded only for apps that use them.

/// Core ML sets this: model, picture, number of the result, and whether its numbers become shares that add up to 1.
nonisolated(unsafe) public var _modelPicture: ((AnyObject, CIImage, Int, Bool) -> CIImage?)?

private typealias Mask = @convention(c) (Int32, UnsafeRawPointer, Int32) -> UnsafeMutableRawPointer?
private let mask: Mask? = {
  var found = dlsym(nil, "tapsim_vision_mask")
  for name: String in ["libVision.so", "libswiftVision.so"] where found == nil { if let library = dlopen(name, RTLD_NOW) { found = dlsym(library, "tapsim_vision_mask") } }
  return found.map { unsafeBitCast($0, to: Mask.self) }
}()
/// 0 for people, 1 for what catches the eye. The mask is red, for `CIBlendWithRedMask`.
private func masked(_ f: CIFilter, _ kind: Int32, _ quality: Int) -> CIImage? {
  guard let image = f.image(), !image.extent.isInfinite, let picture = CIContext().createCGImage(image, from: image.extent), let found = mask?(kind, Unmanaged.passUnretained(picture).toOpaque(), Int32(quality)) else { return nil }
  let small = CIImage(cvPixelBuffer: Unmanaged<CVPixelBuffer>.fromOpaque(found).takeRetainedValue()).mapped { SIMD4($0.x, 0, 0, 1) }
  return small.transformed(by: CGAffineTransform(translationX: image.extent.minX, y: image.extent.minY))
}
func addModels(_ all: inout [String: Recipe]) {
  all["CIPersonSegmentation"] = Recipe(["inputQualityLevel": 0]) { f in masked(f, 0, Int(f.number("inputQualityLevel"))) }
  all["CISaliencyMapFilter"] = Recipe { f in masked(f, 1, 0) }
  all["CICoreMLModelFilter"] = Recipe(["inputHeadIndex": 0, "inputSoftmaxNormalization": false]) { f in
    guard let image = f.image(), let model = f.value(forKey: "inputModel") else { return nil }
    return _modelPicture?(model as AnyObject, image, Int(f.number("inputHeadIndex")), f.number("inputSoftmaxNormalization") != 0)
  }
}
public protocol CICoreMLModel: CIFilterProtocol { var inputImage: CIImage? { get set }; var headIndex: Float { get set }; var softmaxNormalization: Bool { get set } }
public protocol CIPersonSegmentation: CIFilterProtocol { var inputImage: CIImage? { get set }; var qualityLevel: Int { get set } }
public protocol CISaliencyMap: CIFilterProtocol { var inputImage: CIImage? { get set } }
extension CITypedFilter: CICoreMLModel, CIPersonSegmentation, CISaliencyMap {
  public var headIndex: Float { get { number("inputHeadIndex") } set { setValue(newValue, forKey: "inputHeadIndex") } }
  public var softmaxNormalization: Bool { get { number("inputSoftmaxNormalization") != 0 } set { setValue(newValue, forKey: "inputSoftmaxNormalization") } }
  public var qualityLevel: Int { get { Int(number("inputQualityLevel")) } set { setValue(newValue, forKey: "inputQualityLevel") } }
}
extension CIFilter {
  public static func coreMLModel() -> any CIFilter & CICoreMLModel { typed("CICoreMLModelFilter") }
  public static func personSegmentation() -> any CIFilter & CIPersonSegmentation { typed("CIPersonSegmentation") }
  public static func saliencyMap() -> any CIFilter & CISaliencyMap { typed("CISaliencyMapFilter") }
}
