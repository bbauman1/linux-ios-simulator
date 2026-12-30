import Foundation
import Metal

// The loss of a YOLO network (Redmon and Farhadi, "YOLO9000: Better, Faster, Stronger"). Every pixel of its result is a cell
// that guesses a few boxes. A box is x, y, width, height, confidence and one number for each class, all as channels.
// x, y and the confidence go through a sigmoid; width and height are the logarithm of how much larger the box is than its
// anchor. Labels look the same, but with x and y between 0 and 1 and a confidence of 1 where something is. The documentation
// gives none of this, so the form of the labels and the numbers to start with are guesses.

open class MPSCNNYOLOLossDescriptor: NSObject, NSCopying {
  open var xyLossDescriptor: MPSCNNLossDescriptor, whLossDescriptor: MPSCNNLossDescriptor, confidenceLossDescriptor: MPSCNNLossDescriptor, classesLossDescriptor: MPSCNNLossDescriptor
  open var reductionType: MPSCNNReductionType, reduceAcrossBatch = false, rescore = true
  open var scaleXY: Float = 10, scaleWH: Float = 10, scaleNoObject: Float = 5, scaleObject: Float = 100, scaleClass: Float = 2, minIOUForObjectPresence: Float = 0.7, maxIOUForObjectAbsence: Float = 0.3
  /// Width and height of each box, as fractions of the picture
  open var anchorBoxes: Data, numberOfAnchorBoxes: Int
  init(_ xy: MPSCNNLossDescriptor, _ wh: MPSCNNLossDescriptor, _ confidence: MPSCNNLossDescriptor, _ classes: MPSCNNLossDescriptor, _ r: MPSCNNReductionType, _ boxes: Data, _ n: Int) {
    func own(_ d: MPSCNNLossDescriptor) -> MPSCNNLossDescriptor { d.copy() as! MPSCNNLossDescriptor }
    xyLossDescriptor = own(xy); whLossDescriptor = own(wh); confidenceLossDescriptor = own(confidence); classesLossDescriptor = own(classes); reductionType = r; anchorBoxes = boxes; numberOfAnchorBoxes = n
  }
  open class func cnnLossDescriptor(withXYLossType xy: MPSCNNLossType, whLossType wh: MPSCNNLossType, confidenceLossType: MPSCNNLossType, classesLossType: MPSCNNLossType, reductionType r: MPSCNNReductionType, anchorBoxes: Data, numberOfAnchorBoxes: Int) -> MPSCNNYOLOLossDescriptor {
    func one(_ t: MPSCNNLossType) -> MPSCNNLossDescriptor { .init(type: t, reductionType: r) }
    return MPSCNNYOLOLossDescriptor(one(xy), one(wh), one(confidenceLossType), one(classesLossType), r, anchorBoxes, numberOfAnchorBoxes)
  }
  open func copy(with zone: NSZone? = nil) -> Any {
    let d = MPSCNNYOLOLossDescriptor(xyLossDescriptor, whLossDescriptor, confidenceLossDescriptor, classesLossDescriptor, reductionType, anchorBoxes, numberOfAnchorBoxes)
    (d.reduceAcrossBatch, d.rescore, d.scaleXY, d.scaleWH, d.scaleNoObject, d.scaleObject, d.scaleClass, d.minIOUForObjectPresence, d.maxIOUForObjectAbsence) = (reduceAcrossBatch, rescore, scaleXY, scaleWH, scaleNoObject, scaleObject, scaleClass, minIOUForObjectPresence, maxIOUForObjectAbsence); return d
  }
}
private struct Box {
  var x: Float, y: Float, width: Float, height: Float
  func shared(_ o: Box) -> Float {
    let w = min(x + width / 2, o.x + o.width / 2) - max(x - width / 2, o.x - o.width / 2), h = min(y + height / 2, o.y + o.height / 2) - max(y - height / 2, o.y - o.height / 2); guard w > 0, h > 0 else { return 0 }
    let both = w * h; return both / (width * height + o.width * o.height - both)
  }
}
struct Boxes: @unchecked Sendable {
  let d: MPSCNNYOLOLossDescriptor, anchors: [Float], xy: Loss, wh: Loss, confidence: Loss, classes: Loss
  init(_ from: MPSCNNYOLOLossDescriptor) {
    d = from.copy() as! MPSCNNYOLOLossDescriptor; anchors = d.anchorBoxes.withUnsafeBytes { p in (0..<p.count / 4).map { p.loadUnaligned(fromByteOffset: $0 * 4, as: Float.self) } }
    xy = Loss(d.xyLossDescriptor); wh = Loss(d.whLossDescriptor); confidence = Loss(d.confidenceLossDescriptor); classes = Loss(d.classesLossDescriptor)
  }
  /// The losses of all numbers and their gradients
  func all(_ y: Tensor, _ t: Tensor) -> Loss.Found {
    let boxes = max(1, d.numberOfAnchorBoxes), each = y.channels / boxes, cells = y.width * y.height; var out = Loss.Found(loss: .like(y), prediction: .like(y), label: .like(y)); guard each >= 5, t.data.count == y.data.count else { return out }
    func sigmoid(_ v: Float) -> Float { 1 / (1 + exp(-v)) }
    func at(_ cell: Int, _ box: Int, _ c: Int) -> Int { cell * y.channels + box * each + c }
    func box(_ v: Tensor, _ cell: Int, _ b: Int, guess: Bool) -> Box {
      let x = v.data[at(cell, b, 0)], z = v.data[at(cell, b, 1)], w = b * 2 + 1 < anchors.count ? anchors[b * 2] : 1, h = b * 2 + 1 < anchors.count ? anchors[b * 2 + 1] : 1
      return Box(x: (Float(cell % y.width) + (guess ? sigmoid(x) : x)) / Float(y.width), y: (Float(cell / y.width) + (guess ? sigmoid(z) : z)) / Float(y.height), width: guess ? w * exp(v.data[at(cell, b, 2)]) : v.data[at(cell, b, 2)], height: guess ? h * exp(v.data[at(cell, b, 3)]) : v.data[at(cell, b, 3)])
    }
    let count = cells * boxes; var real: [Box] = [], there = [Bool](repeating: false, count: count)
    for i in 0..<count where t.data[at(i / boxes, i % boxes, 4)] > 0 { there[i] = true; real.append(box(t, i / boxes, i % boxes, guess: false)) }
    /// One kind of numbers, every box a pixel of its own
    func part(_ l: Loss, _ from: Int, _ n: Int, _ label: (Int, Int) -> Float, _ much: (Int) -> Float) {
      guard n > 0 else { return }; var a = Tensor(count, 1, n), b = a, w = Tensor(count, 1, 1)
      for i in 0..<count { w.data[i] = much(i); for c in 0..<n { a.data[i * n + c] = y.data[at(i / boxes, i % boxes, from + c)]; b.data[i * n + c] = label(i, c) } }
      let f = l.all(a, b, w, l.weight); out.used += f.used
      for i in 0..<count { for c in 0..<n { let to = at(i / boxes, i % boxes, from + c), k = i * n + c; out.loss.data[to] = f.loss.data[k]; out.prediction.data[to] = f.prediction.data[k]; out.label.data[to] = f.label.data[k] } }
    }
    func label(_ from: Int) -> (Int, Int) -> Float { { t.data[at($0 / boxes, $0 % boxes, from + $1)] } }
    part(xy, 0, 2, label(0)) { there[$0] ? d.scaleXY : 0 }
    part(wh, 2, 2, label(2)) { there[$0] ? d.scaleWH : 0 }
    // How well each guess fits what is there. A guess that fits nothing should say so; one in between isn't judged.
    var fits = [Float](repeating: 0, count: count)
    for i in 0..<count { let g = box(y, i / boxes, i % boxes, guess: true); if there[i] { fits[i] = g.shared(box(t, i / boxes, i % boxes, guess: false)) } else { for r in real { fits[i] = max(fits[i], g.shared(r)) } } }
    part(confidence, 4, 1, { i, _ in there[i] ? (d.rescore ? fits[i] : 1) * t.data[at(i / boxes, i % boxes, 4)] : fits[i] >= d.minIOUForObjectPresence ? 1 : 0 }) { there[$0] || fits[$0] >= d.minIOUForObjectPresence ? d.scaleObject : fits[$0] <= d.maxIOUForObjectAbsence ? d.scaleNoObject : 0 }
    part(classes, 5, each - 5, label(5)) { there[$0] ? d.scaleClass : 0 }
    return out
  }
}
/// Gives the gradient of the loss, and writes the loss itself into the labels.
open class MPSCNNYOLOLoss: MPSCNNKernel {
  let boxes: Boxes
  public let lossXY: MPSCNNLoss, lossWH: MPSCNNLoss, lossConfidence: MPSCNNLoss, lossClasses: MPSCNNLoss
  open var scaleXY: Float { boxes.d.scaleXY }
  open var scaleWH: Float { boxes.d.scaleWH }
  open var scaleNoObject: Float { boxes.d.scaleNoObject }
  open var scaleObject: Float { boxes.d.scaleObject }
  open var scaleClass: Float { boxes.d.scaleClass }
  open var minIOUForObjectPresence: Float { boxes.d.minIOUForObjectPresence }
  open var maxIOUForObjectAbsence: Float { boxes.d.maxIOUForObjectAbsence }
  open var reductionType: MPSCNNReductionType { boxes.d.reductionType }
  open var reduceAcrossBatch: Bool { boxes.d.reduceAcrossBatch }
  open var numberOfAnchorBoxes: Int { boxes.d.numberOfAnchorBoxes }
  open var anchorBoxes: Data { boxes.d.anchorBoxes }
  public init(device: any MTLDevice, lossDescriptor d: MPSCNNYOLOLossDescriptor) {
    boxes = Boxes(d); lossXY = .init(device: device, lossDescriptor: d.xyLossDescriptor); lossWH = .init(device: device, lossDescriptor: d.whLossDescriptor); lossConfidence = .init(device: device, lossDescriptor: d.confidenceLossDescriptor); lossClasses = .init(device: device, lossDescriptor: d.classesLossDescriptor)
    super.init(device: device)
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, labels: MPSCNNLossLabels) -> MPSImage { encode(commandBuffer: b, sourceImages: [s], labels: [labels])[0] }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImage s: MPSImage, labels: MPSCNNLossLabels, destinationImage d: MPSImage) { encode(commandBuffer: b, sourceImages: [s], labels: [labels], destinationImages: [d]) }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], labels: [MPSCNNLossLabels]) -> [MPSImage] {
    let d = s.map { destinationImageAllocator.image(for: b, imageDescriptor: destinationImageDescriptor(sourceImages: [$0], sourceStates: nil), kernel: self) }; encode(commandBuffer: b, sourceImages: s, labels: labels, destinationImages: d); return d
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], labels: [MPSCNNLossLabels], destinationImages d: [MPSImage]) {
    nonisolated(unsafe) let s = s, l = labels, d = d; let boxes = boxes
    _simRun(b) {
      let found = s.indices.map { boxes.all(Tensor(s[$0], 0), Tensor(l[$0].labelsImage(), 0)) }; var rule = boxes.xy; rule.reduction = boxes.d.reductionType; rule.wholeBatch = boxes.d.reduceAcrossBatch
      rule.reduce(found) { i, all, slope, _ in slope.write(d[i], 0, 0, 0, 0); let to = l[i].lossImage(); (all.data.count > 1 && to.width * to.height * to.featureChannels == 1 ? Tensor(1, 1, 1, data: [all.data.reduce(0, +)]) : all).write(to, 0, 0, 0, 0) }
    }
  }
}
public final class MPSCNNYOLOLossNode: MPSNNFilterNode {
  public let inputLabels = MPSNNLabelsNode()
  let descriptor: MPSCNNYOLOLossDescriptor
  public init(source: MPSNNImageNode, lossDescriptor: MPSCNNYOLOLossDescriptor) { descriptor = lossDescriptor.copy() as! MPSCNNYOLOLossDescriptor; super.init(sources: [source]) }
  override var needs: [MPSNNStateNode] { [inputLabels] }
  override func step(_ d: any MTLDevice) -> Step {
    let k = MPSCNNYOLOLoss(device: d, lossDescriptor: descriptor), id = ObjectIdentifier(inputLabels); k.label = label
    return { r, s, a in k.destinationImageAllocator = a; guard let l = r.states[id] as? [MPSCNNLossLabels], l.count == s[0].count else { fatalError("MPSCNNYOLOLossNode: it needs one MPSCNNLossLabels for each picture") }; return k.encode(commandBuffer: r.buffer, sourceImages: s[0], labels: l) }
  }
}
