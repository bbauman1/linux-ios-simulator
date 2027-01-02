import CoreGraphics
import Foundation
import ImageIO
import PencilKit
import UIKit

public struct ShapeMarkup: Markup, Identifiable, @unchecked Sendable {
  /// A shape in a square with sides of 1, which its frame stretches
  public enum Shape: Hashable, Sendable {
    public struct ArrowShape: Hashable, Sendable { public var cornerPoint: CGPoint; public init(cornerPoint: CGPoint) { self.cornerPoint = cornerPoint }; public var path: CGPath { Shape.arrowShape(self).path } }
    public struct ChatBubble: Hashable, Sendable { public var tailLocation: CGPoint, tailAngle: CGFloat; public init(tailLocation: CGPoint, tailAngle: CGFloat) { self.tailLocation = tailLocation; self.tailAngle = tailAngle }; public var path: CGPath { Shape.chatBubble(self).path } }
    public struct Ellipse: Hashable, Sendable { public init() {}; public var path: CGPath { Shape.ellipse(self).path } }
    public struct Line: Hashable, Sendable { public var start: CGPoint, control: CGPoint?, end: CGPoint; public init(start: CGPoint, control: CGPoint? = nil, end: CGPoint) { self.start = start; self.control = control; self.end = end }; public var path: CGPath { Shape.line(self).path } }
    public struct Rectangle: Hashable, Sendable { public var cornerRadius: CGFloat?; public init(cornerRadius: CGFloat? = nil) { self.cornerRadius = cornerRadius }; public var path: CGPath { Shape.rectangle(self).path } }
    public struct RegularPolygon: Hashable, Sendable { public var sides: Int; public init(sides: Int) { self.sides = sides }; public var path: CGPath { Shape.regularPolygon(self).path } }
    public struct Star: Hashable, Sendable { public var points: Int, innerRadius: CGFloat; public init(points: Int, innerRadius: CGFloat) { self.points = points; self.innerRadius = innerRadius }; public var path: CGPath { Shape.star(self).path } }
    case arrowShape(ArrowShape), chatBubble(ChatBubble), ellipse(Ellipse), line(Line), rectangle(Rectangle), regularPolygon(RegularPolygon), star(Star)
    public init(configurationType: ShapeConfiguration.Shape) {
      switch configurationType {
      case .rectangle: self = .rectangle; case .ellipse: self = .ellipse; case .line: self = .line(start: CGPoint(x: 0, y: 0), end: CGPoint(x: 1, y: 1)); case .chatBubble: self = .chatBubble(tailLocation: CGPoint(x: 0.2, y: 1), tailAngle: .pi / 2)
      case .roundedRectangle: self = .roundedRectangle(cornerRadius: 0.2); case .regularPolygon: self = .regularPolygon(sides: 5); case .star: self = .star; case .arrowShape: self = .arrowShape(cornerPoint: CGPoint(x: 0.6, y: 0.25))
      }
    }
    public var configurationType: ShapeConfiguration.Shape { switch self { case .arrowShape: .arrowShape; case .chatBubble: .chatBubble; case .ellipse: .ellipse; case .line: .line; case .rectangle(let r): (r.cornerRadius ?? 0) > 0 ? .roundedRectangle : .rectangle; case .regularPolygon: .regularPolygon; case .star: .star } }
    public var supportsLineMarkers: Bool { if case .line = self { true } else { false } }
    public var path: CGPath { path(in: CGRect(x: 0, y: 0, width: 1, height: 1)) }
    public static var ellipse: Shape { .ellipse(Ellipse()) }
    public static var rectangle: Shape { .rectangle(Rectangle()) }
    public static var star: Shape { .star(Star(points: 5, innerRadius: 0.4)) }
    public static func arrowShape(cornerPoint: CGPoint) -> Shape { .arrowShape(ArrowShape(cornerPoint: cornerPoint)) }
    public static func chatBubble(tailLocation: CGPoint, tailAngle: CGFloat) -> Shape { .chatBubble(ChatBubble(tailLocation: tailLocation, tailAngle: tailAngle)) }
    public static func line(start: CGPoint, control: CGPoint? = nil, end: CGPoint) -> Shape { .line(Line(start: start, control: control, end: end)) }
    public static func regularPolygon(sides: Int) -> Shape { .regularPolygon(RegularPolygon(sides: sides)) }
    public static func roundedRectangle(cornerRadius: CGFloat) -> Shape { .rectangle(Rectangle(cornerRadius: cornerRadius)) }
    public static func star(points: Int, innerRadius: CGFloat) -> Shape { .star(Star(points: points, innerRadius: innerRadius)) }

    func path(in r: CGRect) -> CGPath {
      let path = CGMutablePath(); func at(_ p: CGPoint) -> CGPoint { CGPoint(x: r.minX + p.x * r.width, y: r.minY + p.y * r.height) }
      func ring(_ n: Int, _ inner: CGFloat?) {
        let count = inner == nil ? n : 2 * n
        for i in 0..<count { let a = CGFloat(i) / CGFloat(count) * 2 * .pi - .pi / 2, far = i % 2 == 1 ? inner ?? 1 : 1, p = at(CGPoint(x: 0.5 + cos(a) * far / 2, y: 0.5 + sin(a) * far / 2)); if i == 0 { path.move(to: p) } else { path.addLine(to: p) } }; path.closeSubpath()
      }
      switch self {
      case .ellipse: path.addEllipse(in: r)
      case .rectangle(let one):
        let short = min(r.width, r.height), c = min((one.cornerRadius ?? 0) * (one.cornerRadius ?? 0 > 1 ? 1 : short), short / 2); if c > 0 { path.addRoundedRect(in: r, cornerWidth: c, cornerHeight: c) } else { path.addRect(r) }
      case .regularPolygon(let one): ring(max(one.sides, 3), nil)
      case .star(let one): ring(max(one.points, 2), one.innerRadius)
      case .line(let one): path.move(to: at(one.start)); if let c = one.control { path.addQuadCurve(to: at(one.end), control: at(c)) } else { path.addLine(to: at(one.end)) }
      case .arrowShape(let one):
        // From the left to the right. The corner is where the shaft meets the head.
        let c = one.cornerPoint; for (i, p) in [CGPoint(x: 0, y: c.y), c, CGPoint(x: c.x, y: 0), CGPoint(x: 1, y: 0.5), CGPoint(x: c.x, y: 1), CGPoint(x: c.x, y: 1 - c.y), CGPoint(x: 0, y: 1 - c.y)].enumerated() { if i == 0 { path.move(to: at(p)) } else { path.addLine(to: at(p)) } }; path.closeSubpath()
      case .chatBubble(let one):
        let tail = at(one.tailLocation), body = CGRect(x: r.minX, y: r.minY, width: r.width, height: r.height * 0.82), c = min(body.width, body.height) * 0.3, x = min(max(tail.x + cos(one.tailAngle) * c, body.minX + c * 1.6), body.maxX - c * 1.6), half = c * 0.5
        path.move(to: CGPoint(x: body.midX, y: body.minY))
        for (corner, next) in [(CGPoint(x: body.maxX, y: body.minY), CGPoint(x: body.maxX, y: body.midY)), (CGPoint(x: body.maxX, y: body.maxY), CGPoint(x: x + half, y: body.maxY))] { path.addArc(tangent1End: corner, tangent2End: next, radius: c) }
        for p in [CGPoint(x: x + half, y: body.maxY), tail, CGPoint(x: x - half, y: body.maxY)] { path.addLine(to: p) }
        for (corner, next) in [(CGPoint(x: body.minX, y: body.maxY), CGPoint(x: body.minX, y: body.midY)), (CGPoint(x: body.minX, y: body.minY), CGPoint(x: body.midX, y: body.minY))] { path.addArc(tangent1End: corner, tangent2End: next, radius: c) }; path.closeSubpath()
      }
      return path
    }
    func scaled(_ x: CGFloat, _ y: CGFloat) -> Shape {
      func by(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * x, y: p.y * y) }
      switch self {
      case .arrowShape(let s): return .arrowShape(cornerPoint: by(s.cornerPoint)); case .chatBubble(let s): return .chatBubble(tailLocation: by(s.tailLocation), tailAngle: s.tailAngle)
      case .line(let s): return .line(start: by(s.start), control: s.control.map(by), end: by(s.end)); case .rectangle(let s): return .rectangle(Rectangle(cornerRadius: s.cornerRadius.map { $0 * min(x, y) })); default: return self
      }
    }
  }
  public enum LineMarker: Hashable, Sendable { case arrow, none }
  public var shape: Shape, frame: CGRect, rotation: CGFloat, fillColor: CGColor?, strokeColor: CGColor?, lineWidth: CGFloat, opacity: CGFloat, startLineMarker: LineMarker, endLineMarker: LineMarker
  public var attributedText: AttributedString, autoresizing: MarkupAutoresizing, allowedInteractions: PaperKit.MarkupInteractions, id: MarkupID<ShapeMarkup>
  /// Text is in the middle from top to bottom, which is decided when the shape is made
  var centered: Bool
  public init(configuration c: ShapeConfiguration, frame: CGRect, rotation: CGFloat = 0) { self.init(shape: Shape(configurationType: c.type), frame: frame, rotation: rotation, fillColor: c.type == .line ? nil : c.fillColor, strokeColor: c.strokeColor ?? (c.type == .line ? c.fillColor : nil), lineWidth: c.type == .line && c.lineWidth == 0 ? 2 : c.lineWidth) }
  public init(shape: Shape, frame: CGRect, rotation: CGFloat = 0, fillColor: CGColor? = nil, strokeColor: CGColor? = nil, lineWidth: CGFloat = 1, opacity: CGFloat = 1, startLineMarker: LineMarker = .none, endLineMarker: LineMarker = .none, attributedText: AttributedString = AttributedString(), allowedInteractions: PaperKit.MarkupInteractions = .all, autoresizing: MarkupAutoresizing = [], id: MarkupID<ShapeMarkup> = MarkupID()) {
    (self.shape, self.frame, self.rotation, self.fillColor, self.strokeColor, self.lineWidth, self.opacity) = (shape, frame, rotation, fillColor, strokeColor, lineWidth, opacity)
    (self.startLineMarker, self.endLineMarker, self.attributedText, self.autoresizing, self.allowedInteractions, self.id) = (startLineMarker, endLineMarker, attributedText, autoresizing, allowedInteractions, id); centered = autoresizing.contains(.flexibleHeight)
  }
  /// The same with numbers as large as the frame
  public var shapeScaled: Shape { get { shape.scaled(frame.width, frame.height) } set { shape = newValue.scaled(1 / max(frame.width, 1e-6), 1 / max(frame.height, 1e-6)) } }
  var isArrow: Bool { shape.supportsLineMarkers && (startLineMarker == .arrow || endLineMarker == .arrow) }
  public var renderFrame: CGRect { let wide = strokeColor == nil ? 0 : lineWidth; return fitted.insetBy(dx: -wide / 2 - (isArrow ? wide * 2 : 0), dy: -wide / 2 - (isArrow ? wide * 2 : 0)) }
  public var featureSet: FeatureSet {
    var all = FeatureSet.empty; all.shapes = [shape.configurationType]; if fillColor != nil { all.insert(.shapeFills) }; if strokeColor != nil { all.insert(.shapeStrokes) }; if opacity < 1 { all.insert(.shapeOpacity) }; if !attributedText.characters.isEmpty { all.insert(.text) }
    if shape.supportsLineMarkers { let n = (startLineMarker == .arrow ? 1 : 0) + (endLineMarker == .arrow ? 1 : 0); all.lineMarkerPositions = [.plain, .single, .double][n] }; return all
  }
  /// The space for the text
  var textFrame: CGRect { textFrame(fitted) }
  private func textFrame(_ r: CGRect) -> CGRect { switch shape { case .ellipse: r.insetBy(dx: r.width * 0.147, dy: r.height * 0.147); case .regularPolygon, .star: r.insetBy(dx: r.width * 0.25, dy: r.height * 0.3); case .arrowShape: r.insetBy(dx: 4, dy: r.height * 0.25); case .chatBubble: CGRect(x: r.minX + 4, y: r.minY + 4, width: r.width - 8, height: r.height * 0.82 - 8); default: r.insetBy(dx: 4, dy: 4) } }
  /// The text as it is drawn: 17 points and the color of labels where it says nothing else
  func text(dark: Bool) -> NSAttributedString {
    let out = NSMutableAttributedString(attributedString: (try? NSAttributedString(attributedText, including: \.uiKit)) ?? NSAttributedString(attributedText)), whole = NSRange(location: 0, length: out.length)
    out.enumerateAttribute(.font, in: whole) { value, range, _ in if value == nil { out.addAttribute(.font, value: UIFont.systemFont(ofSize: 17), range: range) } }
    out.enumerateAttribute(.foregroundColor, in: whole) { value, range, _ in let c = (value as? UIColor)?.resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)) ?? (dark ? .white : .black); out.addAttribute(.foregroundColor, value: c, range: range) }
    return out
  }
  /// The frame, larger where the text needs it and it may grow
  var fitted: CGRect {
    guard !autoresizing.isEmpty, !attributedText.characters.isEmpty else { return frame }; let inner = textFrame(frame), free = autoresizing.contains(.flexibleWidth); var out = frame
    let size = text(dark: false).boundingRect(with: CGSize(width: free ? 10_000 : max(inner.width, 1), height: 100_000), options: [.usesLineFragmentOrigin], context: nil).size
    if free { out.size.width = max(out.width, ceil(size.width) + frame.width - inner.width) }; if autoresizing.contains(.flexibleHeight) { out.size.height = max(out.height, ceil(size.height) + frame.height - inner.height) }
    return out
  }
  @discardableResult public mutating func removeContentUnsupported(by f: FeatureSet) -> Bool {
    if !f.contains(.text) { attributedText = AttributedString() }; if !f.contains(.shapeOpacity) { opacity = 1 }; guard f.shapes.contains(shape.configurationType) else { return false }
    if !f.contains(.shapeFills) { fillColor = nil }; if !f.contains(.shapeStrokes) { strokeColor = nil }
    if startLineMarker == .arrow, endLineMarker == .arrow, !f.lineMarkerPositions.contains(.double) { startLineMarker = .none }; if (startLineMarker == .arrow) != (endLineMarker == .arrow), !f.lineMarkerPositions.contains(.single) { (startLineMarker, endLineMarker) = (.none, .none) }
    return fillColor != nil || strokeColor != nil || !attributedText.characters.isEmpty
  }
  public var elementID: MarkupOrderedSet.ElementID { .shape(id) }
}

public struct ImageMarkup: Markup, Identifiable, @unchecked Sendable {
  var picture: CGImage?
  public var frame: CGRect, rotation: CGFloat, orientation: CGImagePropertyOrientation, opacity: CGFloat, contentsBounds: CGRect, accessibilityDescription: String?, allowedInteractions: PaperKit.MarkupInteractions, id: MarkupID<ImageMarkup>
  public init(image: CGImage, frame: CGRect, rotation: CGFloat = 0, orientation: CGImagePropertyOrientation = .up, opacity: CGFloat = 1, contentsBounds: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), accessibilityDescription: String? = nil, allowedInteractions: PaperKit.MarkupInteractions = .all, id: MarkupID<ImageMarkup> = MarkupID()) {
    (picture, self.frame, self.rotation, self.orientation, self.opacity, self.contentsBounds, self.accessibilityDescription, self.allowedInteractions, self.id) = (image, frame, rotation, orientation, opacity, contentsBounds, accessibilityDescription, allowedInteractions, id)
  }
  public init?(image: UIImage, frame: CGRect, rotation: CGFloat = 0, opacity: CGFloat = 1, contentsBounds: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), accessibilityDescription: String? = nil, allowedInteractions: PaperKit.MarkupInteractions = .all, id: MarkupID<ImageMarkup> = MarkupID()) {
    guard let inner = image.cgImage else { return nil }; let way: CGImagePropertyOrientation = switch image.imageOrientation { case .down: .down; case .left: .left; case .right: .right; case .upMirrored: .upMirrored; case .downMirrored: .downMirrored; case .leftMirrored: .leftMirrored; case .rightMirrored: .rightMirrored; default: .up }
    self.init(image: inner, frame: frame, rotation: rotation, orientation: way, opacity: opacity, contentsBounds: contentsBounds, accessibilityDescription: accessibilityDescription, allowedInteractions: allowedInteractions, id: id)
  }
  public var image: CGImage? { get async { picture } }
  public mutating func replaceImage(with url: URL) throws { guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), let new = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw CocoaError(.fileReadCorruptFile, userInfo: [NSURLErrorKey: url]) }; picture = new }
  public mutating func replaceImage(with image: CGImage) { picture = image }
  public var renderFrame: CGRect { frame }
  public var featureSet: FeatureSet { var all = FeatureSet.empty; all.features = [.images]; return all }
  @discardableResult public mutating func removeContentUnsupported(by featureSet: FeatureSet) -> Bool { featureSet.contains(.images) }
  public var elementID: MarkupOrderedSet.ElementID { .image(id) }
}

public struct LinkMarkup: Markup, Identifiable, Sendable {
  public var url: URL, frame: CGRect, rotation: CGFloat = 0, allowedInteractions: PaperKit.MarkupInteractions, id: MarkupID<LinkMarkup>
  public init(url: URL, frame: CGRect, allowedInteractions: PaperKit.MarkupInteractions = .all, id: MarkupID<LinkMarkup> = MarkupID()) { self.url = url; self.frame = frame; self.allowedInteractions = allowedInteractions; self.id = id }
  public var renderFrame: CGRect { frame }
  public var featureSet: FeatureSet { var all = FeatureSet.empty; all.features = [.links]; return all }
  @discardableResult public mutating func removeContentUnsupported(by featureSet: FeatureSet) -> Bool { featureSet.contains(.links) }
  public var elementID: MarkupOrderedSet.ElementID { .link(id) }
}
public struct LoupeMarkup: Markup, Identifiable, @unchecked Sendable {
  public var frame: CGRect, rotation: CGFloat = 0, magnification: CGFloat, strokeColor: CGColor?, lineWidth: CGFloat, allowedInteractions: PaperKit.MarkupInteractions, id: MarkupID<LoupeMarkup>
  public init(frame: CGRect, magnification: CGFloat = 1.5, strokeColor: CGColor? = nil, lineWidth: CGFloat = 2, allowedInteractions: PaperKit.MarkupInteractions = .all, id: MarkupID<LoupeMarkup> = MarkupID()) { (self.frame, self.magnification, self.strokeColor, self.lineWidth, self.allowedInteractions, self.id) = (frame, magnification, strokeColor, lineWidth, allowedInteractions, id) }
  public var renderFrame: CGRect { frame.insetBy(dx: -lineWidth / 2, dy: -lineWidth / 2) }
  public var featureSet: FeatureSet { var all = FeatureSet.empty; all.features = [.loupes]; return all }
  @discardableResult public mutating func removeContentUnsupported(by featureSet: FeatureSet) -> Bool { featureSet.contains(.loupes) }
  public var elementID: MarkupOrderedSet.ElementID { .loupe(id) }
}
