import CoreVideo
import Foundation

/// For Core ML, whose picture classifiers start from these numbers
@_cdecl("tapsim_picture_print") public func _picturePrint(_ buffer: UnsafeRawPointer, _ out: UnsafeMutablePointer<Float>, _ room: Int) -> Int {
  let image = Unmanaged<AnyObject>.fromOpaque(buffer).takeUnretainedValue() as! CVPixelBuffer, request = VNGenerateImageFeaturePrintRequest()
  guard (try? VNImageRequestHandler(cvPixelBuffer: image).perform([request])) != nil, let numbers = request.results?.first?.numbers, numbers.count <= room else { return 0 }
  for (i, number) in numbers.enumerated() { out[i] = number }; return numbers.count
}
