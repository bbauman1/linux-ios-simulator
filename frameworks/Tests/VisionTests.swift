import CoreGraphics
import CoreImage
import CoreText
import Foundation
import Vision

/// A picture of 600 by 400 on a plain ground, drawn with y upwards
func picture(_ w: Int = 600, _ h: Int = 400, ground: CGFloat = 0.15, _ draw: (CGContext) -> Void) -> CGImage {
  let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.setFillColor(CGColor(red: ground, green: ground, blue: ground, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: w, height: h)); draw(c); return c.makeImage()!
}
func near(_ a: CGPoint, _ x: Double, _ y: Double, _ by: Double = 0.012) -> Bool { abs(Double(a.x) - x) < by && abs(Double(a.y) - y) < by }
func shape(_ c: CGContext, _ p: [(Double, Double)], _ r: CGFloat, _ g: CGFloat, _ b: CGFloat) {
  c.setFillColor(CGColor(red: r, green: g, blue: b, alpha: 1)); c.move(to: CGPoint(x: p[0].0, y: p[0].1)); for q in p.dropFirst() { c.addLine(to: CGPoint(x: q.0, y: q.1)) }; c.closePath(); c.fillPath()
}
/// Something with detail that has no repeats
func scene(_ c: CGContext, _ t: CGAffineTransform = .identity) {
  c.concatenate(t); var seed: UInt32 = 7; func next(_ n: Double) -> Double { seed = seed &* 1664525 &+ 1013904223; return Double(seed >> 8) / Double(1 << 24) * n }
  for _ in 0..<60 { let g = CGFloat(next(1)); c.setFillColor(CGColor(red: g, green: CGFloat(next(1)), blue: 1 - g, alpha: 1)); c.fillEllipse(in: CGRect(x: next(600) - 30, y: next(400) - 30, width: 20 + next(70), height: 20 + next(70))) }
}

@main struct Main {
  static func main() async throws {
    // Rectangles
    let paper = picture { shape($0, [(150, 320), (460, 350), (480, 90), (130, 60)], 0.95, 0.95, 0.9) }
    let find = VNDetectRectanglesRequest(); var called = 0; find.completionHandler = { r, e in called += r.results!.count + (e == nil ? 10 : 0) }
    try VNImageRequestHandler(cgImage: paper).perform([find])
    let r = find.results!.first; same(find.results!.count, 1, "one rectangle"); same(called, 11, "handler")
    if let r {
      check(near(r.topLeft, 0.25, 0.8), "topLeft \(r.topLeft)"); check(near(r.topRight, 460 / 600, 0.875), "topRight \(r.topRight)"); check(near(r.bottomRight, 0.8, 0.225), "bottomRight \(r.bottomRight)"); check(near(r.bottomLeft, 130 / 600, 0.15), "bottomLeft \(r.bottomLeft)")
      check(r.confidence > 0.9, "confidence \(r.confidence)"); check(abs(r.boundingBox.maxY - 0.875) < 0.012, "box"); same(r.requestRevision, VNDetectRectanglesRequestRevision1, "revision")
    }
    find.minimumAspectRatio = 0.95; try VNImageRequestHandler(cgImage: paper).perform([find]); same(find.results!.count, 0, "aspect ratio")
    let cards = picture(ground: 0.9) { c in
      c.setFillColor(CGColor(red: 0.8, green: 0.1, blue: 0.1, alpha: 1)); c.addPath(CGPath(roundedRect: CGRect(x: 40, y: 200, width: 240, height: 150), cornerWidth: 16, cornerHeight: 16, transform: nil)); c.fillPath()
      c.setFillColor(CGColor(red: 0.1, green: 0.2, blue: 0.7, alpha: 1)); c.addPath(CGPath(roundedRect: CGRect(x: 330, y: 40, width: 230, height: 140), cornerWidth: 16, cornerHeight: 16, transform: nil)); c.fillPath()
      c.fillEllipse(in: CGRect(x: 60, y: 30, width: 130, height: 130))
    }
    let many = VNDetectRectanglesRequest(); many.maximumObservations = 0; try VNImageRequestHandler(cgImage: cards).perform([many])
    same(many.results!.count, 2, "two cards, and no circle"); check(many.results!.contains { near($0.topLeft, 40 / 600, 350 / 400) && near($0.bottomRight, 280 / 600, 0.5) }, "rounded corners count as sharp: \(many.results!.map(\.topLeft))")
    many.regionOfInterest = CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5); try VNImageRequestHandler(cgImage: cards).perform([many])
    same(many.results!.count, 1, "in the region"); check(many.results!.first.map { near($0.bottomLeft, 0.55, 0.1) } ?? false, "in parts of the whole picture \(many.results!.first?.bottomLeft ?? .zero)")
    let turned = VNDetectRectanglesRequest(); try VNImageRequestHandler(cgImage: paper, orientation: .down).perform([turned]); check(turned.results!.first.map { near($0.topLeft, 0.2, 1 - 0.225) } ?? false, "upside down \(turned.results!.first?.topLeft ?? .zero)")
    let page = VNDetectDocumentSegmentationRequest(); try VNImageRequestHandler(cgImage: paper).perform([page]); check(page.results!.first.map { near($0.topLeft, 0.25, 0.8) && $0.globalSegmentationMask != nil } ?? false, "document")
    let nothing = VNDetectRectanglesRequest(); try VNImageRequestHandler(cgImage: picture { _ in }).perform([nothing]); same(nothing.results!.count, 0, "nothing on an empty picture")

    // Contours: a ring, and a dot in it
    let ring = picture(400, 400, ground: 1) { c in
      c.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1)); c.fillEllipse(in: CGRect(x: 50, y: 50, width: 300, height: 300)); c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1)); c.fillEllipse(in: CGRect(x: 100, y: 100, width: 200, height: 200))
      c.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1)); c.fillEllipse(in: CGRect(x: 180, y: 180, width: 40, height: 40))
    }
    let lines = VNDetectContoursRequest(); try VNImageRequestHandler(cgImage: ring).perform([lines]); let o = lines.results!.first!
    same(o.contourCount, 3, "contours"); same(o.topLevelContourCount, 1, "top level"); let hole = try o.contour(at: IndexPath(indexes: [0, 0])); same(hole.childContourCount, 1, "nested")
    same(try o.contour(at: 2).indexPath, IndexPath(indexes: [0, 0, 0]), "index path"); check((try? o.contour(at: 3)) == nil, "out of bounds")
    var area = 0.0, around = 0.0; try VNGeometryUtils.calculateArea(&area, for: o.topLevelContours[0], orientedArea: false); try VNGeometryUtils.calculatePerimeter(&around, for: o.topLevelContours[0])
    check(abs(area - .pi * 0.375 * 0.375) < 0.004, "area \(area)"); check(abs(around - 2 * .pi * 0.375) < 0.08, "perimeter \(around)")
    let circle = try VNGeometryUtils.boundingCircle(for: hole); check(abs(circle.radius - 0.25) < 0.004 && abs(circle.center.x - 0.5) < 0.004, "circle \(circle.radius)")
    check(abs(o.normalizedPath.boundingBox.width - 0.75) < 0.006, "path"); let rough = try o.topLevelContours[0].polygonApproximation(epsilon: 0.05); check(rough.pointCount >= 4 && rough.pointCount < 12, "approximation \(rough.pointCount)")
    lines.detectsDarkOnLight = false; try VNImageRequestHandler(cgImage: ring).perform([lines]); same(lines.results!.first!.contourCount, 4, "light on dark: the paper's edge, too")

    // Lines of text
    let text = picture(800, 300, ground: 1) { c in
      for (y, s) in [(220.0, "Invoice for March"), (150, "Total due in thirty days"), (60, "Thank you")] {
        c.textPosition = CGPoint(x: 60, y: y); CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 40, nil)])), c)
      }
    }
    let words = VNDetectTextRectanglesRequest(); words.reportCharacterBoxes = true; try VNImageRequestHandler(cgImage: text).perform([words]); let found = words.results!
    same(found.count, 3, "lines of text"); if found.count == 3 { check(found[0].boundingBox.minY > found[1].boundingBox.minY, "from the top"); check(abs(found[2].boundingBox.minX - 0.077) < 0.02, "left \(found[2].boundingBox)"); same(found[2].characterBoxes!.count, 8, "characters of Thank you") }
    // Faces: a drawn one at (200, 200), as it is, leaning by 15 degrees to the left, and lying on its side for Core Image
    func portrait(_ turn: Double) -> CGImage {
      picture(400, 400, ground: 0.7) { c in
        c.translateBy(x: 200, y: 200); c.rotate(by: turn); c.translateBy(x: -200, y: -200)
        func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ g: CGFloat, _ b: CGFloat) { c.setFillColor(red: r, green: g, blue: b, alpha: 1); c.fillEllipse(in: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h)) }
        oval(200, 40, 300, 160, 0.2, 0.25, 0.4); oval(200, 110, 70, 90, 0.75, 0.55, 0.45); oval(200, 225, 170, 220, 0.25, 0.16, 0.1); oval(200, 200, 140, 190, 0.87, 0.67, 0.55)
        for x: CGFloat in [168, 232] { oval(x, 236, 36, 8, 0.3, 0.2, 0.13); oval(x, 215, 30, 14, 0.97, 0.97, 0.97); oval(x, 215, 13, 13, 0.2, 0.12, 0.08) }
        oval(200, 178, 26, 14, 0.75, 0.52, 0.42); oval(194, 174, 6, 4, 0.4, 0.2, 0.15); oval(206, 174, 6, 4, 0.4, 0.2, 0.15); oval(200, 145, 56, 16, 0.75, 0.3, 0.3); oval(200, 146, 46, 3, 0.4, 0.1, 0.1)
      }
    }
    func close(_ a: CGPoint, _ x: CGFloat, _ y: CGFloat) -> Bool { let dx: CGFloat = a.x - x, dy: CGFloat = a.y - y; return dx * dx + dy * dy < 100 }
    let size = CGSize(width: 400, height: 400), face = VNDetectFaceRectanglesRequest(), marks = VNDetectFaceLandmarksRequest(), good = VNDetectFaceCaptureQualityRequest()
    try VNImageRequestHandler(cgImage: portrait(0)).perform([face, marks, good]); same(face.results!.count, 1, "one face")
    if let f = face.results!.first, let m = marks.results!.first?.landmarks {
      check(f.boundingBox.contains(CGPoint(x: 0.5, y: 0.5)) && f.boundingBox.width < 0.5, "its box \(f.boundingBox)"); check(abs(f.roll!.doubleValue) < 0.1, "upright"); check(f.landmarks == nil, "only a box")
      check(close(m.leftPupil!.pointsInImage(imageSize: size)[0], 168, 215), "left eye"); check(close(m.rightPupil!.pointsInImage(imageSize: size)[0], 232, 215), "right eye"); same(m.allPoints!.pointCount, 76, "points")
      check((good.results!.first?.faceCaptureQuality ?? 0) > 0.4, "quality")
      let known = VNDetectFaceLandmarksRequest(); known.inputFaceObservations = [f, VNFaceObservation(boundingBox: CGRect(x: 0, y: 0, width: 0.1, height: 0.1))]
      try VNImageRequestHandler(cgImage: portrait(0)).perform([known]); same(known.results!.map { $0.landmarks != nil }, [true, false], "faces that the app knows")
    }
    let leaning = try await DetectFaceLandmarksRequest().perform(on: portrait(.pi / 12)); same(leaning.count, 1, "a leaning face")
    if let f = leaning.first { check(abs(f.roll.value - .pi / 12) < 0.08, "leans by \(f.roll)"); same(f.landmarks?.outerLips.points.count, 14, "lips") }
    let detector = CIDetector(ofType: CIDetectorTypeFace, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])!
    let lying = detector.features(in: CIImage(cgImage: portrait(.pi / 2)), options: [CIDetectorImageOrientation: 6]) as! [CIFaceFeature]; same(lying.count, 1, "a face on its side")
    if let f = lying.first { check(close(f.leftEyePosition, 185, 168), "its eye \(f.leftEyePosition)"); check(abs(f.faceAngle - 90) < 6, "its angle \(f.faceAngle)") }
    let nobody = VNDetectFaceRectanglesRequest(); try VNImageRequestHandler(cgImage: text).perform([nobody]); same(nobody.results!.count, 0, "no face in a letter")

    // Reading them, if Tesseract is installed
    let reads = VNRecognizeTextRequest(); try VNImageRequestHandler(cgImage: text).perform([reads]); let readLines = reads.results ?? []
    if !readLines.isEmpty {
      same(readLines.map { $0.topCandidates(1)[0].string }, ["Invoice for March", "Total due in thirty days", "Thank you"], "text that was read")
      let first = readLines[0].topCandidates(3)[0], box = try first.boundingBox(for: first.string.range(of: "March")!)!.boundingBox
      check(box.minX > readLines[0].boundingBox.midX && box.maxX <= readLines[0].boundingBox.maxX + 0.01, "place of a word \(box) in \(readLines[0].boundingBox)")
      check(first.confidence > 0.7, "sure: \(first.confidence)"); check(abs(readLines[2].boundingBox.minX - 0.077) < 0.02, "where the line starts")
      var modern = RecognizeTextRequest(); modern.regionOfInterest = NormalizedRect(x: 0, y: 0, width: 1, height: 0.35)
      let part = try await modern.perform(on: text); same(part.map(\.transcript), ["Thank you"], "only a part of the picture")
      check(abs(part[0].boundingBox.origin.y - readLines[2].boundingBox.minY) < 0.02, "place in the whole picture")
      let dark = picture(800, 200, ground: 0.1) { c in c.setFillColor(red: 1, green: 1, blue: 1, alpha: 1); c.textPosition = CGPoint(x: 60, y: 80); CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: "Good evening", attributes: [NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 40, nil), NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true])), c) }
      let night = VNRecognizeTextRequest(); try VNImageRequestHandler(cgImage: dark).perform([night]); same(night.results!.first?.topCandidates(1).first?.string, "Good evening", "light on dark")
      let empty = VNRecognizeTextRequest(); try VNImageRequestHandler(cgImage: ring).perform([empty]); same(empty.results!.count, 0, "nothing to read on a ring")
    } else { print("Tesseract is not installed: reading text was not tested") }
    let none = VNDetectTextRectanglesRequest(); try VNImageRequestHandler(cgImage: ring).perform([none]); same(none.results!.count, 0, "no text on a ring")

    // The horizon, tilted by 5 degrees
    let tilt = 5 * Double.pi / 180, sea = picture(ground: 0.8) { shape($0, [(0, 200 - 300 * tan(tilt)), (600, 200 + 300 * tan(tilt)), (600, 0), (0, 0)], 0.1, 0.2, 0.5) }
    let level = VNDetectHorizonRequest(); try VNImageRequestHandler(cgImage: sea).perform([level]); check(level.results!.first.map { abs(Double($0.angle) - tilt) < 0.005 } ?? false, "angle \(level.results!.first?.angle ?? -9)")
    if let h = level.results!.first { let a = CGPoint(x: 0, y: 200 - 300 * tan(tilt)).applying(h.transform), b = CGPoint(x: 600, y: 200 + 300 * tan(tilt)).applying(h.transform); check(abs(a.y - b.y) < 3, "level again") }

    // What stands out, and what is in front
    let fruit = picture(ground: 0.85) { c in c.setFillColor(CGColor(red: 0.9, green: 0.2, blue: 0.1, alpha: 1)); c.fillEllipse(in: CGRect(x: 330, y: 220, width: 120, height: 120)); c.setFillColor(CGColor(red: 0.1, green: 0.5, blue: 0.2, alpha: 1)); c.fill(CGRect(x: 90, y: 80, width: 80, height: 60)) }
    let look = VNGenerateAttentionBasedSaliencyImageRequest(), things = VNGenerateObjectnessBasedSaliencyImageRequest(), front = VNGenerateForegroundInstanceMaskRequest(), handler = VNImageRequestHandler(cgImage: fruit); things.revision = VNGenerateObjectnessBasedSaliencyImageRequestRevision1
    try handler.perform([look, things, front]); same(CVPixelBufferGetWidth(look.results!.first!.pixelBuffer), 68, "heat map"); same(look.results!.first!.salientObjects!.count, 1, "one place to look at")
    check(look.results!.first!.salientObjects!.first!.boundingBox.contains(CGPoint(x: 390.0 / 600, y: 0.7)), "the red one"); check(things.results!.first!.salientObjects!.count >= 1, "objects")
    let m = front.results!.first; same(m?.allInstances ?? [], IndexSet(1...2), "two things")
    if let m {
      let mask = try m.generateScaledMaskForImage(forInstances: [1], from: handler); CVPixelBufferLockBaseAddress(mask, .readOnly); let p = CVPixelBufferGetBaseAddress(mask)!, step = CVPixelBufferGetBytesPerRow(mask)
      func at(_ x: Int, _ y: Int) -> Float { p.load(fromByteOffset: (399 - y) * step + x * 4, as: Float.self) }; check(at(390, 280) == 1 && at(130, 110) == 0 && at(300, 300) == 0, "mask"); CVPixelBufferUnlockBaseAddress(mask, .readOnly)
      let cut = try m.generateMaskedImage(ofInstances: [1], from: handler, croppedToInstancesExtent: true); check(abs(CVPixelBufferGetWidth(cut) - 120) <= 4 && abs(CVPixelBufferGetHeight(cut) - 120) <= 4, "cut out \(CVPixelBufferGetWidth(cut))")
      check((try? m.generateMask(forInstances: [9])) == nil, "no such instance")
    }
    let empty = VNGenerateForegroundInstanceMaskRequest(); try VNImageRequestHandler(cgImage: picture { _ in }).perform([empty]); same(empty.results!.count, 0, "nothing in front")

    // Pictures that are alike
    func prints(_ i: CGImage) throws -> VNFeaturePrintObservation { let r = VNGenerateImageFeaturePrintRequest(); try VNImageRequestHandler(cgImage: i).perform([r]); return r.results!.first! }
    let one = picture { scene($0) }, moved = picture { scene($0, CGAffineTransform(translationX: 24, y: -15)) }, a = try prints(one); func distance(_ i: CGImage) throws -> Float { var d: Float = -1; try a.computeDistance(&d, to: prints(i)); return d }
    let (d0, d1, d2) = (try distance(one), try distance(moved), try distance(paper)); same(d0, 0, "the same"); check(d1 > 0 && d1 < d2 * 0.7, "distances \(d1) \(d2)"); same(a.data.count, a.elementCount * VNElementTypeSize(a.elementType), "data")

    // How a picture moved
    let shift = VNTranslationalImageRegistrationRequest(targetedCGImage: moved); try VNImageRequestHandler(cgImage: one).perform([shift]); let t = shift.results!.first!.alignmentTransform
    check(abs(t.tx + 24) < 0.7 && abs(t.ty - 15) < 0.7, "shift \(t.tx) \(t.ty)")
    let bent = CGAffineTransform(a: 1.04, b: 0.05, c: -0.04, d: 0.98, tx: 6, ty: -8), warped = picture { scene($0, bent) }, warp = VNHomographicImageRegistrationRequest(targetedCGImage: warped); try VNImageRequestHandler(cgImage: one).perform([warp])
    let w = warp.results!.first!.warpTransform; for q in [CGPoint(x: 100, y: 100), CGPoint(x: 500, y: 300), CGPoint(x: 300, y: 200)] {
      let u = q.applying(bent), v = w * SIMD3<Float>(Float(u.x), Float(u.y), 1); check(abs(CGFloat(v.x / v.z) - q.x) < 1.5 && abs(CGFloat(v.y / v.z) - q.y) < 1.5, "warp takes \(u) to \(v.x / v.z) \(v.y / v.z), not \(q)")
    }
    let flow = VNGenerateOpticalFlowRequest(targetedCGImage: one); try VNImageRequestHandler(cgImage: moved).perform([flow]); let f = flow.results!.first!.pixelBuffer; CVPixelBufferLockBaseAddress(f, .readOnly)
    let v = CVPixelBufferGetBaseAddress(f)!.load(fromByteOffset: 200 * CVPixelBufferGetBytesPerRow(f) + 300 * 8, as: SIMD2<Float>.self); CVPixelBufferUnlockBaseAddress(f, .readOnly); check(abs(v.x - 24) < 3 && abs(v.y - 15) < 3, "flow \(v)")

    // Following a thing, and its parabola
    func ball(_ i: Int) -> CGPoint { let x = 60 + Double(i) * 35; return CGPoint(x: x, y: 60 + 1.8 * x - 0.0026 * x * x) }
    func frame(_ i: Int) -> CGImage { picture { c in let p = ball(i); c.setFillColor(CGColor(red: 0.95, green: 0.6, blue: 0.1, alpha: 1)); c.fillEllipse(in: CGRect(x: p.x - 15, y: p.y - 15, width: 30, height: 30)) } }
    let sequence = VNSequenceRequestHandler(), start = ball(0); var last = VNDetectedObjectObservation(boundingBox: CGRect(x: (start.x - 20) / 600, y: (start.y - 20) / 400, width: 40.0 / 600, height: 0.1)); let id = last.uuid
    let fly = VNDetectTrajectoriesRequest(frameAnalysisSpacing: .zero, trajectoryLength: 6); var path: VNTrajectoryObservation?
    for i in 0..<14 {
      let follow = VNTrackObjectRequest(detectedObjectObservation: last); try sequence.perform([follow, fly], on: frame(i)); last = follow.results!.first!; path = fly.results!.first ?? path
      let p = ball(i); if i % 4 == 1 || i == 13 { check(near(CGPoint(x: last.boundingBox.midX, y: last.boundingBox.midY), p.x / 600, p.y / 400, 0.02), "followed to \(last.boundingBox), frame \(i)") }
    }
    check(last.confidence > 0.5 && last.uuid == id, "sure of it: \(last.confidence)")
    if let e = path?.equationCoefficients { check(abs(e.x + 0.0026 * 600 * 600 / 400) < 0.15 && abs(e.y - 1.8 * 600 / 400) < 0.15, "parabola \(e)") } else { check(false, "no trajectory") }
    let alone = VNTrackObjectRequest(detectedObjectObservation: last); check((try? VNImageRequestHandler(cgImage: paper).perform([alone])) == nil, "tracking needs a sequence")
    let along = VNSequenceRequestHandler(); var side = VNRectangleObservation(requestRevision: 1, topLeft: CGPoint(x: 0.25, y: 0.8), topRight: CGPoint(x: 460.0 / 600, y: 0.875), bottomRight: CGPoint(x: 0.8, y: 0.225), bottomLeft: CGPoint(x: 130.0 / 600, y: 0.15))
    for i in 0..<4 { let d = Double(i) * 12, f = picture { shape($0, [(150 + d, 320), (460 + d, 350), (480 + d, 90), (130 + d, 60)], 0.95, 0.95, 0.9) }, q = VNTrackRectangleRequest(rectangleObservation: side); try along.perform([q], on: f); side = q.results!.first! }
    check(near(side.topLeft, 186 / 600, 0.8), "rectangle followed \(side.topLeft)")

    // Requests that nothing here can answer, and wrong ones
    let faces = VNDetectFaceRectanglesRequest(), kinds = VNClassifyImageRequest(); try VNImageRequestHandler(cgImage: paper).perform([faces, kinds]); same(faces.results!.count + kinds.results!.count, 0, "no faces, no kinds")
    faces.regionOfInterest = CGRect(x: 0.5, y: 0, width: 1, height: 1); var error: NSError?; do { try VNImageRequestHandler(cgImage: paper).perform([faces]) } catch let e as NSError { error = e }; same(error?.domain, VNErrorDomain, "region outside")
    do { try VNImageRequestHandler(data: Data([1, 2, 3])).perform([VNDetectHorizonRequest()]); check(false, "not a picture") } catch { check(true, "") }
    same(VNImageRectForNormalizedRect(CGRect(x: 0.25, y: 0.5, width: 0.5, height: 0.25), 200, 100), CGRect(x: 50, y: 50, width: 100, height: 25), "image rect"); same(VNHumanBodyPoseObservation.JointName.leftWrist == .rightWrist, false, "joint names differ")

    // The newer Swift interface
    var modern = DetectRectanglesRequest(); modern.maximumObservations = 5; let made = try await modern.perform(on: cards); same(made.count, 2, "modern rectangles"); same(made.first?.originatingRequestDescriptor, .detectRectanglesRequest(.revision1), "descriptor")
    if let q = made.first { let again = try JSONDecoder().decode(RectangleObservation.self, from: JSONEncoder().encode(q)); same(again, q, "stored and read again"); let c = q.topLeft.toImageCoordinates(CGSize(width: 600, height: 400), origin: .upperLeft); check(abs(c.y - (400 - q.topLeft.y * 400)) < 0.01, "from the upper left") }
    let both = ImageRequestHandler(fruit), (contours, masks, people) = try await both.perform(DetectContoursRequest(), GenerateForegroundInstanceMaskRequest(), DetectHumanBodyPoseRequest())
    check(contours.contourCount >= 1 && masks?.allInstances.count == 2 && people.isEmpty, "three at once: \(contours.contourCount)"); same(masks?.instanceAtPoint(NormalizedPoint(x: 390.0 / 600, y: 0.7)), [1], "instance at a point")
    let box = contours.topLevelContours[0].boundingQuad; check(abs(box.boundingBox.width - 80.0 / 600) < 0.02 || abs(box.boundingBox.width - 0.2) < 0.02, "bounding quad \(box.boundingBox)")
    var names: [String] = []; for await r in both.performAll([DetectHorizonRequest(), GenerateImageFeaturePrintRequest(), CalculateImageAestheticsScoresRequest()] as [any VisionRequest]) { switch r { case .detectHorizon(_, let h): names.append(h == nil ? "level" : "tilted"); case .generateImageFeaturePrint(_, let p): names.append("\(p.elementCount)"); case .error: names.append("error"); default: names.append("other") } }
    same(names, ["level", "768", "error"], "all, one after the other"); let map = try await GenerateObjectnessBasedSaliencyImageRequest().perform(on: fruit); same(try map.heatMap.cgImage.width, 68, "heat map as a picture")
    let aligned = try await TargetedImageRequestHandler(source: one, target: moved).perform(TrackTranslationalImageRegistrationRequest()); check(abs(aligned.alignmentTransform.tx + 24) < 0.7, "targeted"); let chosen = GenerateIterativeSegmentationRequest(seedPoint: NormalizedPoint(x: 130.0 / 600, y: 110.0 / 400)); let piece = try await chosen.perform(on: fruit)
    same(piece?.pixel(at: NormalizedPoint(x: 130.0 / 600, y: 110.0 / 400)), 1, "chosen by a point"); same(piece?.pixel(at: NormalizedPoint(x: 390.0 / 600, y: 0.7)), 0, "and only that")
    let codes = try await DetectBarcodesRequest().perform(on: paper); same(codes.count, 0, "no barcodes"); same(NormalizedRect(x: 0.1, y: 0.2, width: 0.3, height: 0.4).verticallyFlipped().origin.y, 1 - 0.2 - 0.4, "flipped")
    finish("Vision")
  }
}
