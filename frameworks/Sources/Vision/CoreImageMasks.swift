import CoreGraphics
import CoreVideo

/// For Core Image's filters: 0 for a mask of people, 1 for what catches the eye. The buffer is the caller's.
@_cdecl("tapsim_vision_mask") public func _visionMask(_ kind: Int32, _ picture: UnsafeRawPointer, _ quality: Int32) -> UnsafeMutableRawPointer? {
  let image = Unmanaged<CGImage>.fromOpaque(picture).takeUnretainedValue(), handler = VNImageRequestHandler(cgImage: image)
  func run(_ request: VNImageBasedRequest) -> CVPixelBuffer? { try? handler.perform([request]); return (request.results?.first as? VNPixelBufferObservation)?.pixelBuffer }
  let found: CVPixelBuffer?
  if kind == 0 { let people = VNGeneratePersonSegmentationRequest(); people.qualityLevel = .init(rawValue: UInt(quality)) ?? .accurate; found = run(people) } else { found = run(VNGenerateAttentionBasedSaliencyImageRequest()) }
  return found.map { Unmanaged.passRetained($0).toOpaque() }
}
