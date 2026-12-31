import CoreGraphics
import CoreImage
import Foundation

// Faces, found with libfacedetection. It gives a box and five points: eyes, nose, corners of the mouth. The outlines of eyes, brows,
// lips and jaw are an average face laid over those points, so they follow the head and not the expression.

open class VNFaceObservation: VNDetectedObjectObservation, @unchecked Sendable {
  private var turned: (roll: NSNumber?, yaw: NSNumber?, pitch: NSNumber?) = (nil, nil, nil), shape: VNFaceLandmarks2D?, quality: Float?
  open var roll: NSNumber? { turned.roll }; open var yaw: NSNumber? { turned.yaw }; open var pitch: NSNumber? { turned.pitch }
  open var faceCaptureQuality: Float? { quality }; open var landmarks: VNFaceLandmarks2D? { shape }
  public convenience init(requestRevision: Int, boundingBox: CGRect, roll: NSNumber?, yaw: NSNumber?, pitch: NSNumber?) { self.init(_box: boundingBox); madeBy = requestRevision; turned = (roll, yaw, pitch) }
  public convenience init(requestRevision: Int, boundingBox: CGRect, roll: NSNumber?, yaw: NSNumber?) { self.init(requestRevision: requestRevision, boundingBox: boundingBox, roll: roll, yaw: yaw, pitch: nil) }
  /// `box` replaces the face's own when an app gave it
  convenience init(_ f: _Face, in all: CGRect, box: CGRect? = nil, landmarks: Bool = false, quality: Float? = nil) {
    self.init(_box: box ?? CGRect(x: (f.bounds.minX - all.minX) / all.width, y: (f.bounds.minY - all.minY) / all.height, width: f.bounds.width / all.width, height: f.bounds.height / all.height), f.confidence)
    turned = (NSNumber(value: f.roll), NSNumber(value: f.yaw), NSNumber(value: f.pitch)); self.quality = quality
    if landmarks {
      let b = boundingBox
      shape = VNFaceLandmarks2D(f, CGRect(x: all.minX + b.minX * all.width, y: all.minY + b.minY * all.height, width: b.width * all.width, height: b.height * all.height), b)
    }
  }
}
open class VNFaceLandmarks: NSObject, VNRequestRevisionProviding, @unchecked Sendable {
  private let sure: VNConfidence
  open var confidence: VNConfidence { sure }; open var requestRevision: Int { 3 }
  init(_ sure: VNConfidence) { self.sure = sure; super.init() }
}
open class VNFaceLandmarks2D: VNFaceLandmarks, @unchecked Sendable {
  open private(set) var allPoints: VNFaceLandmarkRegion2D?, faceContour: VNFaceLandmarkRegion2D?, medianLine: VNFaceLandmarkRegion2D?
  open private(set) var leftEye: VNFaceLandmarkRegion2D?, rightEye: VNFaceLandmarkRegion2D?, leftEyebrow: VNFaceLandmarkRegion2D?, rightEyebrow: VNFaceLandmarkRegion2D?
  open private(set) var nose: VNFaceLandmarkRegion2D?, noseCrest: VNFaceLandmarkRegion2D?, outerLips: VNFaceLandmarkRegion2D?, innerLips: VNFaceLandmarkRegion2D?
  open private(set) var leftPupil: VNFaceLandmarkRegion2D?, rightPupil: VNFaceLandmarkRegion2D?
  /// `frame` is the box in the picture's points, `box` the same from 0 to 1
  init(_ f: _Face, _ frame: CGRect, _ box: CGRect) {
    super.init(f.confidence)
    func between(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
    let eyes = between(f.leftEye, f.rightEye, 0.5), mouth = between(f.leftMouth, f.rightMouth, 0.5)
    let right = CGVector(dx: f.rightEye.x - f.leftEye.x, dy: f.rightEye.y - f.leftEye.y), up = CGVector(dx: eyes.x - mouth.x, dy: eyes.y - mouth.y)  // the measures of this head
    func at(_ p: CGPoint, _ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: p.x + right.dx * x + up.dx * y, y: p.y + right.dy * x + up.dy * y) }
    func ring(_ p: CGPoint, _ x: CGFloat, _ y: CGFloat, _ n: Int) -> [CGPoint] { (0..<n).map { i in let a = Double.pi - 2 * Double.pi * Double(i) / Double(n); return at(p, x * CGFloat(cos(a)), y * CGFloat(sin(a))) } }
    func region(_ p: [CGPoint], _ kind: VNPointsClassification) -> VNFaceLandmarkRegion2D {
      VNFaceLandmarkRegion2D(p.map { CGPoint(x: ($0.x - frame.minX) / frame.width, y: ($0.y - frame.minY) / frame.height) }, kind, box)
    }
    func brow(_ eye: CGPoint) -> [CGPoint] { (0..<6).map { i in let t = CGFloat(i) / 5; return at(eye, -0.3 + 0.6 * t, 0.2 + 0.32 * t * (1 - t)) } }
    let wide = hypot(f.rightMouth.x - f.leftMouth.x, f.rightMouth.y - f.leftMouth.y) / max(0.001, hypot(right.dx, right.dy)) / 2
    let left = [ring(f.leftEye, 0.2, 0.08, 6), brow(f.leftEye), [f.leftEye]], other = [ring(f.rightEye, 0.2, 0.08, 6), brow(f.rightEye), [f.rightEye]]
    let crest = (0..<6).map { between(eyes, f.nose, CGFloat($0) / 5) }
    let nostrils = [at(eyes, -0.1, -0.05), at(f.nose, -0.17, 0.12), at(f.nose, -0.24, -0.03), at(f.nose, -0.1, -0.12), at(f.nose, 0.1, -0.12), at(f.nose, 0.24, -0.03), at(f.nose, 0.17, 0.12), at(eyes, 0.1, -0.05)]
    let outer = ring(mouth, wide, 0.17, 14), inner = ring(mouth, wide * 0.8, 0.05, 6), chin = at(mouth, 0, -0.7)
    let jaw = (0..<17).map { i -> CGPoint in let a = Double.pi * Double(i) / 16; return at(eyes, -1.05 * CGFloat(cos(a)), -1.7 * CGFloat(sin(a))) }
    let middle = (0..<10).map { i -> CGPoint in let t = CGFloat(i) / 9; return t < 0.5 ? between(at(eyes, 0, 0.25), f.nose, t * 2) : between(f.nose, chin, t * 2 - 1) }
    leftEye = region(left[0], .closedPath); leftEyebrow = region(left[1], .openPath); leftPupil = region(left[2], .disconnected)
    rightEye = region(other[0], .closedPath); rightEyebrow = region(other[1], .openPath); rightPupil = region(other[2], .disconnected)
    noseCrest = region(crest, .openPath); nose = region(nostrils, .openPath); outerLips = region(outer, .closedPath); innerLips = region(inner, .closedPath)
    faceContour = region(jaw, .openPath); medianLine = region(middle, .openPath)
    allPoints = region(left[1] + other[1] + left[0] + other[0] + outer + inner + crest.dropLast() + nostrils + jaw + left[2] + other[2], .disconnected)  // 76 of them
  }
}
open class VNFaceLandmarkRegion: NSObject, VNRequestRevisionProviding, @unchecked Sendable { open var pointCount: Int { 0 }; open var requestRevision: Int { 3 }; override init() { super.init() } }
open class VNFaceLandmarkRegion2D: VNFaceLandmarkRegion, @unchecked Sendable {
  private let points: [CGPoint], kind: VNPointsClassification, face: CGRect
  init(_ points: [CGPoint], _ kind: VNPointsClassification, _ face: CGRect) { self.points = points; self.kind = kind; self.face = face; super.init() }
  open override var pointCount: Int { points.count }
  /// From 0 to 1 in the box of the face
  open var normalizedPoints: [CGPoint] { points }; open var precisionEstimatesPerPoint: [NSNumber]? { nil }; open var pointsClassification: VNPointsClassification { kind }
  open func pointsInImage(imageSize: CGSize) -> [CGPoint] { points.map { CGPoint(x: (face.minX + $0.x * face.width) * imageSize.width, y: (face.minY + $0.y * face.height) * imageSize.height) } }
}

extension VNImageBasedRequest {
  /// One observation for each face, or for each one that the app already knows
  func faces(_ picture: _Picture, _ region: CGRect, known: [VNFaceObservation]? = nil, landmarks: Bool = false, quality: Bool = false) -> [VNObservation]? {
    let image = picture.image, all = image.extent
    let part = region == VNNormalizedIdentityRect ? image : image.cropped(to: CGRect(x: all.minX + region.minX * all.width, y: all.minY + region.minY * all.height, width: region.width * all.width, height: region.height * all.height))
    guard let found = _faces(in: part) else { return nil }
    func score(_ f: _Face) -> Float? {
      guard quality else { return nil }
      let box = CGRect(x: (f.bounds.minX - all.minX) / all.width, y: (f.bounds.minY - all.minY) / all.height, width: f.bounds.width / all.width, height: f.bounds.height / all.height)
      let p = picture.gray(box, longest: 96); var edges: Float = 0
      if p.width > 2, p.height > 2 {
        for y in 1..<p.height - 1 { for x in 1..<p.width - 1 { let next: Float = p[x - 1, y] + p[x + 1, y] + p[x, y - 1] + p[x, y + 1]; edges += abs(next - 4 * p[x, y]) } }
        edges /= Float((p.width - 2) * (p.height - 2))
      }
      let sharp = min(1, edges / 0.06), large = min(1, Float(f.bounds.width) / 160), straight = Float(max(0, 1 - abs(f.yaw) - abs(f.pitch) / 2 - abs(f.roll) / 3))
      return max(0, min(1, f.confidence * (0.4 * sharp + 0.25 * large + 0.35 * straight)))
    }
    guard let known else { return found.map { VNFaceObservation($0, in: all, landmarks: landmarks, quality: score($0)) } }
    return known.map { old in
      let b = old.boundingBox, there = CGRect(x: all.minX + b.minX * all.width, y: all.minY + b.minY * all.height, width: b.width * all.width, height: b.height * all.height)
      func shared(_ f: _Face) -> CGFloat { let c = f.bounds.intersection(there); return c.isNull ? 0 : c.width * c.height / (f.bounds.width * f.bounds.height + there.width * there.height - c.width * c.height) }
      guard let best = found.max(by: { shared($0) < shared($1) }), shared(best) > 0.2 else { return old }
      return VNFaceObservation(best, in: all, box: b, landmarks: landmarks, quality: score(best))
    }
  }
}
open class VNDetectFaceRectanglesRequest: VNImageBasedRequest, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [2, 3] }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? { faces(picture, region) }
}
