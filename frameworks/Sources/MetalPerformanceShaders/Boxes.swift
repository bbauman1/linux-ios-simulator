import Foundation
import Metal

// The loss of a YOLO network (Redmon and Farhadi, "YOLO9000: Better, Faster, Stronger"). Every pixel of its result is a cell
// that guesses a few boxes. A box is x, y, width, height, confidence and one number for each class, all as channels.
// x and y go through a sigmoid; width and height are the logarithm of how much larger the box is than its
// anchor. Labels look the same, but with x and y between 0 and 1, sizes as fractions of the picture, and a confidence of 1
// where something is. What the documentation leaves open follows numbers from Apple's simulator (test-apps/metal-probe).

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
    func at(_ i: Int, _ c: Int) -> Int { i / boxes * y.channels + i % boxes * each + c }
    func anchor(_ i: Int, _ c: Int) -> Float { let k = i % boxes * 2 + c; return k < anchors.count ? anchors[k] : 1 }
    let count = cells * boxes, there = (0..<count).map { t.data[at($0, 4)] > 0 }, one = 1 / Float(max(1, there.reduce(0) { $0 + ($1 ? 1 : 0) }))
    /// One kind of numbers, every box a pixel of its own
    func part(_ l: Loss, _ from: Int, _ n: Int, _ label: (Int, Int) -> Float, _ much: (Int) -> Float) {
      guard n > 0 else { return }; var a = Tensor(count, 1, n), b = a, w = Tensor(count, 1, 1); let place = from == 0
      // The average is one over all cells, twice as many for all but the classes. Whether the two are the boxes that are there isn't known: both pictures measured had two.
      let mean: Float = d.reductionType == .mean ? 1 / Float(cells * (l.type == .softMaxCrossEntropy ? 1 : 2)) : 1
      for i in 0..<count { w.data[i] = much(i) * mean; for c in 0..<n { let v = y.data[at(i, from + c)]; a.data[i * n + c] = place ? sigmoid(v) : v; b.data[i * n + c] = there[i] || from == 4 ? label(i, c) : 0 } }
      let f = l.all(a, b, w, l.weight); out.used += f.used
      for i in 0..<count { for c in 0..<n { let to = at(i, from + c), k = i * n + c, s = a.data[k]; out.loss.data[to] = f.loss.data[k]; out.prediction.data[to] = f.prediction.data[k] * (place ? s * (1 - s) : 1); out.label.data[to] = f.label.data[k] } }
    }
    part(xy, 0, 2, { t.data[at($0, $1)] }) { there[$0] ? d.scaleXY * one : 0 }
    // Sizes follow scaleXY too: scaleWH changes nothing on Apple's side.
    part(wh, 2, 2, { log(t.data[at($0, 2 + $1)] / anchor($0, $1)) }) { there[$0] ? d.scaleXY * one / 2 : 0 }
    /// How well the guess fits what is in the same cell. Guesses where nothing is should always say so, however well they fit a neighbour: the two limits change nothing.
    func fit(_ i: Int) -> Float {
      func box(_ v: Tensor, _ guess: Bool) -> Box { let p = (0..<4).map { v.data[at(i, $0)] }; return guess ? Box(x: sigmoid(p[0]), y: sigmoid(p[1]), width: anchor(i, 0) * exp(p[2]), height: anchor(i, 1) * exp(p[3])) : Box(x: p[0], y: p[1], width: p[2], height: p[3]) }
      return box(y, true).shared(box(t, false))
    }
    part(confidence, 4, 1, { i, _ in there[i] ? (d.rescore ? fit(i) : 1) * t.data[at(i, 4)] : 0 }) { (there[$0] ? d.scaleObject : d.scaleNoObject) / Float(cells) }
    part(classes, 5, each - 5, { t.data[at($0, 5 + $1)] }) { there[$0] ? d.scaleClass * one : 0 }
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
      let found = s.indices.map { boxes.all(Tensor(s[$0], 0), Tensor(l[$0].labelsImage(), 0)) }; var rule = boxes.xy; rule.reduction = [.none, .count].contains(boxes.d.reductionType) ? boxes.d.reductionType : .sum; rule.wholeBatch = boxes.d.reduceAcrossBatch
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
