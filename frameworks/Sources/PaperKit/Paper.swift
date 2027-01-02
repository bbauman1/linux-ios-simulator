import CoreGraphics
import Foundation
import ImageIO
import PencilKit
import UIKit

/// A sheet and what is on it
public struct PaperMarkup: Equatable, Identifiable, @unchecked Sendable {
  public var subelements = MarkupOrderedSet(), id = MarkupID<PaperMarkup>(new: ()), bounds: CGRect, backgroundColor: CGColor?
  public init(bounds: CGRect) { self.bounds = bounds }
  public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.sameContents(as: b) }
  func sameContents(as b: Self) -> Bool { bounds == b.bounds && backgroundColor == b.backgroundColor && subelements.count == b.subelements.count && zip(subelements.all, b.subelements.all).allSatisfy(Self.same) }
  private static func same(_ a: any Markup, _ b: any Markup) -> Bool {
    guard a.elementID == b.elementID, a.frame == b.frame, a.rotation == b.rotation, a.allowedInteractions == b.allowedInteractions else { return false }
    switch (a, b) {
    case (let a as ShapeMarkup, let b as ShapeMarkup): return a.shape == b.shape && a.fillColor == b.fillColor && a.strokeColor == b.strokeColor && a.lineWidth == b.lineWidth && a.opacity == b.opacity && a.startLineMarker == b.startLineMarker && a.endLineMarker == b.endLineMarker && a.attributedText == b.attributedText && a.autoresizing == b.autoresizing
    case (let a as ImageMarkup, let b as ImageMarkup): return a.picture === b.picture && a.orientation == b.orientation && a.opacity == b.opacity && a.contentsBounds == b.contentsBounds && a.accessibilityDescription == b.accessibilityDescription
    case (let a as LinkMarkup, let b as LinkMarkup): return a.url == b.url
    case (let a as LoupeMarkup, let b as LoupeMarkup): return a.magnification == b.magnification && a.strokeColor == b.strokeColor && a.lineWidth == b.lineWidth
    case (let a as PKStroke, let b as PKStroke): return PKDrawing(strokes: [a]) == PKDrawing(strokes: [b])
    default: return false
    }
  }
  public var contentsRenderFrame: CGRect { subelements.all.reduce(CGRect.null) { $0.union($1.outline) } }
  public var featureSet: FeatureSet { var all = FeatureSet.empty; for one in subelements.all { all.join(one.featureSet) }; return all }
  /// The words on the paper, for searching
  public var indexableContent: String? { get async { let words = subelements.all.compactMap { one -> String? in switch one { case let one as ShapeMarkup: String(one.attributedText.characters); case let one as ImageMarkup: one.accessibilityDescription; case let one as LinkMarkup: one.url.absoluteString; default: nil } }.filter { !$0.isEmpty }; return words.isEmpty ? nil : words.joined(separator: "\n") } }

  // MARK: Adding

  /// What is there already keeps its place; elements with an id that is taken get a new one.
  public mutating func append(contentsOf other: PaperMarkup) { for one in other.subelements.all { subelements.append(subelements.contains(one) ? one.renewed : one) } }
  public mutating func append(contentsOf drawing: PKDrawing) { for one in drawing.strokes { subelements.append(subelements.contains(one) ? one.renewed : one) } }
  public mutating func transformContent(_ transform: CGAffineTransform) { for i in subelements.all.indices { subelements.all[i].applyTransform(transform) } }
  public mutating func insertNewShape(configuration: ShapeConfiguration, frame: CGRect, rotation: CGFloat = 0) { subelements.append(ShapeMarkup(configuration: configuration, frame: frame, rotation: rotation)) }
  public mutating func insertNewImage(_ image: CGImage, frame: CGRect, rotation: CGFloat = 0) { subelements.append(ImageMarkup(image: image, frame: frame, rotation: rotation)) }
  public mutating func insertNewLine(configuration c: ShapeConfiguration, from start: CGPoint, to end: CGPoint, startMarker lineStartMarker: Bool = false, endMarker lineEndMarker: Bool = false) {
    let box = CGRect(x: min(start.x, end.x), y: min(start.y, end.y), width: abs(end.x - start.x), height: abs(end.y - start.y)); func unit(_ p: CGPoint) -> CGPoint { CGPoint(x: box.width == 0 ? 0 : (p.x - box.minX) / box.width, y: box.height == 0 ? 0 : (p.y - box.minY) / box.height) }
    var new = ShapeMarkup(configuration: ShapeConfiguration(type: .line, fillColor: c.fillColor, strokeColor: c.strokeColor, lineWidth: c.lineWidth), frame: box); new.shape = .line(start: unit(start), end: unit(end)); new.startLineMarker = lineStartMarker ? .arrow : .none; new.endLineMarker = lineEndMarker ? .arrow : .none; subelements.append(new)
  }
  public mutating func insertNewTextbox(attributedText: AttributedString, frame: CGRect, rotation: CGFloat = 0) { subelements.append(ShapeMarkup(shape: .rectangle, frame: frame, rotation: rotation, attributedText: attributedText)) }
  public mutating func insertNewTextbox(attributedText: NSAttributedString, frame: CGRect, rotation: CGFloat = 0) { insertNewTextbox(attributedText: (try? AttributedString(attributedText, including: \.uiKit)) ?? AttributedString(attributedText.string), frame: frame, rotation: rotation) }
  public mutating func removeContentUnsupported(by featureSet: FeatureSet) { subelements.all = subelements.all.compactMap { var one = $0; return one.removeContentUnsupported(by: featureSet) ? one : nil } }

  // MARK: Drawing

  public nonisolated(nonsending) func draw(in context: CGContext, frame: CGRect, options: RenderingOptions = RenderingOptions()) async { paint(context, frame: frame, options: options) }
  func paint(_ context: CGContext, frame: CGRect, options: RenderingOptions) {
    guard bounds.width > 0, bounds.height > 0 else { return }; context.saveGState(); defer { context.restoreGState() }
    context.clip(to: frame); if let backgroundColor { context.setFillColor(backgroundColor); context.fill(frame) }
    context.translateBy(x: frame.minX, y: frame.minY); context.scaleBy(x: frame.width / bounds.width, y: frame.height / bounds.height); context.translateBy(x: -bounds.minX, y: -bounds.minY); paint(context, in: bounds, dark: options.darkUserInterfaceStyle)
  }
  func paint(_ context: CGContext, in area: CGRect, dark: Bool, without hidden: MarkupOrderedSet.ElementID? = nil) {
    UIGraphicsPushContext(context); defer { UIGraphicsPopContext() }
    for (i, one) in subelements.all.enumerated() where one.outline.insetBy(dx: -1, dy: -1).intersects(area) { paint(one, i, context, dark, words: one.elementID != hidden) }
  }
  /// Black turns white on a dark sheet, like ink
  private func ink(_ color: CGColor, _ dark: Bool) -> CGColor { dark ? PKInkingTool.convertColor(UIColor(cgColor: color), from: .light, to: .dark).cgColor : color }
  private func paint(_ one: any Markup, _ place: Int, _ context: CGContext, _ dark: Bool, words: Bool) {
    if let stroke = one as? PKStroke { PKDrawing(strokes: [stroke])._paint(context, in: .infinite, dark: dark); return }
    context.saveGState(); defer { context.restoreGState() }
    if one.rotation != 0 { let c = one.center; context.translateBy(x: c.x, y: c.y); context.rotate(by: one.rotation); context.translateBy(x: -c.x, y: -c.y) }
    switch one {
    case let one as ShapeMarkup:
      let whole = one.opacity < 1; if whole { context.setAlpha(one.opacity); context.beginTransparencyLayer(auxiliaryInfo: nil); context.setAlpha(1) }; defer { if whole { context.endTransparencyLayer() } }
      let path = one.shape.path(in: one.fitted)
      if let fill = one.fillColor, !one.shape.supportsLineMarkers { context.addPath(path); context.setFillColor(ink(fill, dark)); context.fillPath() }
      if let color = one.strokeColor, one.lineWidth > 0 {
        context.setStrokeColor(ink(color, dark)); context.setLineWidth(one.lineWidth); context.setLineJoin(one.shape.configurationType == .rectangle ? .miter : .round); context.setLineCap(.round); context.addPath(path); context.strokePath()
        if case .line(let line) = one.shape {
          func at(_ p: CGPoint) -> CGPoint { CGPoint(x: one.frame.minX + p.x * one.frame.width, y: one.frame.minY + p.y * one.frame.height) }
          func head(_ tip: CGPoint, from: CGPoint) { let way = atan2(tip.y - from.y, tip.x - from.x), long = 6 + one.lineWidth * 2.5; for side in [-0.55, 0.55] as [CGFloat] { context.move(to: CGPoint(x: tip.x - cos(way + side) * long, y: tip.y - sin(way + side) * long)); context.addLine(to: tip) }; context.strokePath() }
          if one.startLineMarker == .arrow { head(at(line.start), from: at(line.control ?? line.end)) }; if one.endLineMarker == .arrow { head(at(line.end), from: at(line.control ?? line.start)) }
        }
      }
      guard words, !one.attributedText.characters.isEmpty else { return }; var box = one.textFrame; let text = one.text(dark: dark); context.clip(to: one.fitted)
      if one.centered { let high = text.boundingRect(with: CGSize(width: box.width, height: 100_000), options: [.usesLineFragmentOrigin], context: nil).height; if high < box.height { box.origin.y += (box.height - high) / 2; box.size.height = high } }
      text.draw(with: box, options: [.usesLineFragmentOrigin], context: nil)
    case let one as ImageMarkup:
      guard let picture = one.picture else { return }; let part = one.contentsBounds, way: UIImage.Orientation = switch one.orientation { case .up: .up; case .down: .down; case .left: .left; case .right: .right; case .upMirrored: .upMirrored; case .downMirrored: .downMirrored; case .leftMirrored: .leftMirrored; case .rightMirrored: .rightMirrored; default: .up }
      guard part.width > 0, part.height > 0 else { return }; context.clip(to: one.frame); let wide = one.frame.width / part.width, high = one.frame.height / part.height
      UIImage(cgImage: picture, scale: 1, orientation: way).draw(in: CGRect(x: one.frame.minX - part.minX * wide, y: one.frame.minY - part.minY * high, width: wide, height: high), blendMode: .normal, alpha: one.opacity)
    case let one as LoupeMarkup:
      // What lies under it, larger
      let c = one.center; context.saveGState(); context.addEllipse(in: one.frame); context.clip(); context.setFillColor(backgroundColor ?? (dark ? UIColor.black : .white).cgColor); context.fill(one.frame)
      context.translateBy(x: c.x, y: c.y); context.scaleBy(x: one.magnification, y: one.magnification); context.rotate(by: -one.rotation); context.translateBy(x: -c.x, y: -c.y)
      let seen = one.outline; for i in 0..<place where !(subelements.all[i] is LoupeMarkup) && subelements.all[i].outline.intersects(seen) { paint(subelements.all[i], i, context, dark, words: true) }; context.restoreGState()
      if one.lineWidth > 0 { context.setStrokeColor(one.strokeColor ?? UIColor.systemGray.cgColor); context.setLineWidth(one.lineWidth); context.strokeEllipse(in: one.frame) }
    default: break // links show nothing of their own
    }
  }
  /// The highest element there. Shapes without a fill count at their line and their text, unless `loose`.
  func element(at p: CGPoint, near: CGFloat, loose: Bool = false) -> (any Markup)? {
    subelements.all.last { one in
      guard one.outline.insetBy(dx: -near, dy: -near).contains(p) else { return false }; if let stroke = one as? PKStroke { return stroke._touches(p, near) }; let q = one.unturned(p)
      guard let shape = one as? ShapeMarkup else { return one.frame.insetBy(dx: -near, dy: -near).contains(q) }
      if !shape.shape.supportsLineMarkers, loose || shape.strokeColor == nil || shape.fillColor != nil || !shape.attributedText.characters.isEmpty { return shape.fitted.insetBy(dx: -near, dy: -near).contains(q) }
      return shape.shape.path(in: shape.fitted).copy(strokingWithWidth: shape.lineWidth + near * 2, lineCap: .round, lineJoin: .round, miterLimit: 10).contains(q)
    }
  }
}
extension Markup {
  /// A copy with an id of its own
  var renewed: any Markup {
    switch self { case var one as ShapeMarkup: one.id = MarkupID(); return one; case var one as ImageMarkup: one.id = MarkupID(); return one; case var one as LinkMarkup: one.id = MarkupID(); return one; case var one as LoupeMarkup: one.id = MarkupID(); return one; case var one as PKStroke: one.id = UUID(); return one; default: return self }
  }
}

// MARK: Saving

/// Our own format. Paper saved on a phone can't be read, and a phone can't read this.
private struct Saved: Codable {
  struct Words: Codable { var text: String; var font: String?, size: CGFloat?, weight: CGFloat?, italic: Bool?, color: [CGFloat]?, back: [CGFloat]?, under: Int?, strike: Int?, link: URL?, align: Int? }
  struct Item: Codable {
    var kind: String, id: UUID; var frame = CGRect.zero, turn: CGFloat = 0, may = 0
    var shape: String?, numbers: [CGFloat]?, fill: [CGFloat]?, stroke: [CGFloat]?, width: CGFloat?, opacity: CGFloat?, markers: [Bool]?, words: [Words]?, grows: Int?, centered: Bool?
    var picture: Data?, way: UInt32?, part: CGRect?, about: String?, url: URL?, zoom: CGFloat?, drawing: Data?
  }
  var id: UUID, bounds: CGRect, color: [CGFloat]?, items: [Item]
}
extension PaperMarkup {
  private static let mark = Data("tapsim paper ".utf8)
  public init(dataRepresentation data: Data) throws {
    guard data.starts(with: Self.mark), let end = data.dropFirst(Self.mark.count).firstIndex(of: 10) else { throw MarkupError.incorrectFormat }
    guard let version = Int(String(decoding: data[data.startIndex.advanced(by: Self.mark.count)..<end], as: UTF8.self)) else { throw MarkupError.incorrectFormat }; guard version <= 1 else { throw MarkupError.incompatibleFormatTooNew }
    do {
      let saved = try PropertyListDecoder().decode(Saved.self, from: Data(data[(end + 1)...])); self.init(bounds: saved.bounds); id = MarkupID(rawValue: saved.id); backgroundColor = try saved.color.map(Self.color)
      for one in saved.items { subelements.append(try Self.element(one)) }
    } catch { throw MarkupError.malformedData }
  }
  public func dataRepresentation() async throws -> Data { try encoded() }
  func encoded() throws -> Data { let coder = PropertyListEncoder(); coder.outputFormat = .binary; return try Self.mark + Data("1\n".utf8) + coder.encode(Saved(id: id.rawValue, bounds: bounds, color: backgroundColor.map(Self.parts), items: subelements.all.map(Self.item))) }

  private static func parts(_ color: CGColor) -> [CGFloat] { parts(UIColor(cgColor: color)) }
  private static func parts(_ color: UIColor) -> [CGFloat] { var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; color.getRed(&r, green: &g, blue: &b, alpha: &a); return [r, g, b, a] }
  private static func color(_ p: [CGFloat]) throws -> CGColor { guard p.count == 4 else { throw MarkupError.malformedData }; return CGColor(srgbRed: p[0], green: p[1], blue: p[2], alpha: p[3]) }
  private static func words(_ text: AttributedString) -> [Saved.Words]? {
    guard !text.characters.isEmpty else { return nil }; let all = (try? NSAttributedString(text, including: \.uiKit)) ?? NSAttributedString(text); var out: [Saved.Words] = []
    all.enumerateAttributes(in: NSRange(location: 0, length: all.length)) { a, range, _ in
      var one = Saved.Words(text: (all.string as NSString).substring(with: range))
      if let font = a[.font] as? UIFont { one.size = font.pointSize; let traits = font.fontDescriptor.symbolicTraits; one.italic = traits.contains(.traitItalic); one.weight = ((font.fontDescriptor.object(forKey: .traits) as? [AnyHashable: Any])?.first { ($0.key.base as? String ?? ($0.key.base as? UIFontDescriptor.TraitKey)?.rawValue) == UIFontDescriptor.TraitKey.weight.rawValue }?.value as? NSNumber).map { CGFloat($0.doubleValue) } ?? (traits.contains(.traitBold) ? UIFont.Weight.bold.rawValue : 0); if !font.fontName.hasPrefix("."), font.familyName != UIFont.systemFont(ofSize: 17).familyName { one.font = font.fontName } }
      one.color = (a[.foregroundColor] as? UIColor).map(parts); one.back = (a[.backgroundColor] as? UIColor).map(parts); one.under = (a[.underlineStyle] as? NSNumber)?.intValue; one.strike = (a[.strikethroughStyle] as? NSNumber)?.intValue; one.link = a[.link] as? URL; one.align = (a[.paragraphStyle] as? NSParagraphStyle)?.alignment.rawValue; out.append(one)
    }
    return out
  }
  private static func text(_ words: [Saved.Words]?) throws -> AttributedString {
    let all = NSMutableAttributedString()
    for one in words ?? [] {
      var a: [NSAttributedString.Key: Any] = [:]
      if let size = one.size { var font = one.font.flatMap { UIFont(name: $0, size: size) } ?? .systemFont(ofSize: size, weight: UIFont.Weight(rawValue: one.weight ?? 0)); if one.italic == true, let d = font.fontDescriptor.withSymbolicTraits(font.fontDescriptor.symbolicTraits.union(.traitItalic)) { font = UIFont(descriptor: d, size: size) }; a[.font] = font }
      if let c = one.color { a[.foregroundColor] = UIColor(cgColor: try color(c)) }; if let c = one.back { a[.backgroundColor] = UIColor(cgColor: try color(c)) }; if let n = one.under { a[.underlineStyle] = n }; if let n = one.strike { a[.strikethroughStyle] = n }; if let url = one.link { a[.link] = url }
      if let way = one.align.flatMap(NSTextAlignment.init(rawValue:)) { let style = NSMutableParagraphStyle(); style.alignment = way; a[.paragraphStyle] = style }; all.append(NSAttributedString(string: one.text, attributes: a))
    }
    return try AttributedString(all, including: \.uiKit)
  }
  private static func item(_ one: any Markup) -> Saved.Item {
    var out = Saved.Item(kind: "", id: UUID(), frame: one.frame, turn: one.rotation, may: one.allowedInteractions.rawValue)
    switch one {
    case let one as ShapeMarkup:
      out.kind = "shape"; out.id = one.id.rawValue; out.fill = one.fillColor.map(parts); out.stroke = one.strokeColor.map(parts); out.width = one.lineWidth; out.opacity = one.opacity; out.markers = [one.startLineMarker == .arrow, one.endLineMarker == .arrow]; out.words = words(one.attributedText); out.grows = one.autoresizing.rawValue; out.centered = one.centered
      switch one.shape {
      case .arrowShape(let s): (out.shape, out.numbers) = ("arrow", [s.cornerPoint.x, s.cornerPoint.y]); case .chatBubble(let s): (out.shape, out.numbers) = ("bubble", [s.tailLocation.x, s.tailLocation.y, s.tailAngle]); case .ellipse: out.shape = "ellipse"
      case .line(let s): (out.shape, out.numbers) = ("line", [s.start.x, s.start.y, s.end.x, s.end.y] + (s.control.map { [$0.x, $0.y] } ?? [])); case .rectangle(let s): (out.shape, out.numbers) = ("rectangle", s.cornerRadius.map { [$0] }); case .regularPolygon(let s): (out.shape, out.numbers) = ("polygon", [CGFloat(s.sides)]); case .star(let s): (out.shape, out.numbers) = ("star", [CGFloat(s.points), s.innerRadius])
      }
    case let one as ImageMarkup:
      out.kind = "image"; out.id = one.id.rawValue; out.opacity = one.opacity; out.way = one.orientation.rawValue; out.part = one.contentsBounds; out.about = one.accessibilityDescription
      if let picture = one.picture { let data = NSMutableData(); if let file = CGImageDestinationCreateWithData(data as CFMutableData, "public.png" as CFString, 1, nil) { CGImageDestinationAddImage(file, picture, nil); if CGImageDestinationFinalize(file) { out.picture = data as Data } } }
    case let one as LinkMarkup: out.kind = "link"; out.id = one.id.rawValue; out.url = one.url
    case let one as LoupeMarkup: out.kind = "loupe"; out.id = one.id.rawValue; out.zoom = one.magnification; out.stroke = one.strokeColor.map(parts); out.width = one.lineWidth
    case let one as PKStroke: out.kind = "stroke"; out.id = one.id; out.drawing = PKDrawing(strokes: [one]).dataRepresentation()
    default: break
    }
    return out
  }
  private static func element(_ one: Saved.Item) throws -> any Markup {
    let may = PaperKit.MarkupInteractions(rawValue: one.may)
    switch one.kind {
    case "shape":
      let n = one.numbers ?? []; func need(_ count: Int) throws { guard n.count >= count, n.allSatisfy(\.isFinite) else { throw MarkupError.malformedData } }; let shape: ShapeMarkup.Shape
      switch one.shape {
      case "arrow": try need(2); shape = .arrowShape(cornerPoint: CGPoint(x: n[0], y: n[1])); case "bubble": try need(3); shape = .chatBubble(tailLocation: CGPoint(x: n[0], y: n[1]), tailAngle: n[2]); case "ellipse": shape = .ellipse
      case "line": try need(4); shape = .line(start: CGPoint(x: n[0], y: n[1]), control: n.count >= 6 ? CGPoint(x: n[4], y: n[5]) : nil, end: CGPoint(x: n[2], y: n[3])); case "rectangle": shape = .rectangle(.init(cornerRadius: n.first))
      case "polygon": try need(1); shape = .regularPolygon(sides: Int(min(max(n[0], 3), 1000))); case "star": try need(2); shape = .star(points: Int(min(max(n[0], 2), 1000)), innerRadius: n[1]); default: throw MarkupError.malformedData
      }
      var new = ShapeMarkup(shape: shape, frame: one.frame, rotation: one.turn, fillColor: try one.fill.map(color), strokeColor: try one.stroke.map(color), lineWidth: one.width ?? 1, opacity: one.opacity ?? 1, startLineMarker: one.markers?.first == true ? .arrow : .none, endLineMarker: one.markers?.last == true ? .arrow : .none, attributedText: try text(one.words), allowedInteractions: may, autoresizing: MarkupAutoresizing(rawValue: one.grows ?? 0), id: MarkupID(rawValue: one.id))
      new.centered = one.centered ?? false; return new
    case "image":
      let picture = one.picture.flatMap { CGImageSourceCreateWithData($0 as CFData, nil) }.flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }; guard let picture else { throw MarkupError.malformedData }
      return ImageMarkup(image: picture, frame: one.frame, rotation: one.turn, orientation: one.way.flatMap(CGImagePropertyOrientation.init(rawValue:)) ?? .up, opacity: one.opacity ?? 1, contentsBounds: one.part ?? CGRect(x: 0, y: 0, width: 1, height: 1), accessibilityDescription: one.about, allowedInteractions: may, id: MarkupID(rawValue: one.id))
    case "link": guard let url = one.url else { throw MarkupError.malformedData }; var new = LinkMarkup(url: url, frame: one.frame, allowedInteractions: may, id: MarkupID(rawValue: one.id)); new.rotation = one.turn; return new
    case "loupe": var new = LoupeMarkup(frame: one.frame, magnification: one.zoom ?? 1.5, strokeColor: try one.stroke.map(color), lineWidth: one.width ?? 2, allowedInteractions: may, id: MarkupID(rawValue: one.id)); new.rotation = one.turn; return new
    case "stroke": guard var stroke = try one.drawing.map({ try PKDrawing(data: $0) })?.strokes.first else { throw MarkupError.malformedData }; stroke.id = one.id; return stroke
    default: throw MarkupError.malformedData
    }
  }
}

// MARK: Adornments

/// A picture over the paper that isn't part of it, such as a pin
public struct MarkupAdornment: Identifiable, Hashable, Codable, Sendable {
  public struct Anchor: Hashable, Codable, Sendable, CustomStringConvertible {
    let point: CGPoint
    public static func canvas(location: CGPoint) -> Anchor { Anchor(point: location) }
    public func location(in markup: PaperMarkup) -> CGPoint? { point }
    public var description: String { "canvas(\(point.x), \(point.y))" }
    public static func == (a: Self, b: Self) -> Bool { a.point == b.point }
    public func hash(into hasher: inout Hasher) { hasher.combine(point.x); hasher.combine(point.y) }
  }
  public struct ImageConfiguration: Hashable, Codable, Sendable {
    var symbol: String?, tint: [CGFloat]?, picture: Data?, scale: CGFloat = 1, wide: CGFloat?, high: CGFloat?, x: CGFloat = 0, y: CGFloat = 0
    public static let `default` = ImageConfiguration(symbol: "mappin.circle.fill")
    public static func systemImage(_ name: String, tint: UIColor = .tintColor, size: CGSize? = nil, alignmentAnchor: CGPoint = .zero) -> ImageConfiguration {
      var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; let own = tint != .tintColor && tint.getRed(&r, green: &g, blue: &b, alpha: &a); return ImageConfiguration(symbol: name, tint: own ? [r, g, b, a] : nil, wide: size?.width, high: size?.height, x: alignmentAnchor.x, y: alignmentAnchor.y)
    }
    public static func image(_ image: UIImage, alignmentAnchor: CGPoint = .zero) -> ImageConfiguration { ImageConfiguration(picture: image.pngData(), scale: image.scale, wide: image.size.width, high: image.size.height, x: alignmentAnchor.x, y: alignmentAnchor.y) }
    var size: CGSize { CGSize(width: wide ?? 48, height: high ?? 48) }
    var image: UIImage? { if let symbol { let one = UIImage(systemName: symbol); return tint.map { c in one?.withTintColor(UIColor(red: c[0], green: c[1], blue: c[2], alpha: c[3]), renderingMode: .alwaysOriginal) } ?? one }; return picture.flatMap { UIImage(data: $0, scale: scale) } }
  }
  public struct DragRegion: Hashable, Codable, Sendable { let moves: Bool; public static let fixed = DragRegion(moves: false), canvas = DragRegion(moves: true) }
  public var anchor: Anchor, imageConfiguration: ImageConfiguration, dragRegion: DragRegion, scalesWithZoom: Bool, id: UUID
  public init(id: UUID = UUID(), anchor: Anchor, imageConfiguration: ImageConfiguration = .default, dragRegion: DragRegion = .canvas, scalesWithZoom: Bool = false) { (self.id, self.anchor, self.imageConfiguration, self.dragRegion, self.scalesWithZoom) = (id, anchor, imageConfiguration, dragRegion, scalesWithZoom) }
}
