@_implementationOnly import CPDF
import Foundation
import UIKit

public struct PDFAnnotationSubtype: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let text = Self(rawValue: "/Text"), link = Self(rawValue: "/Link"), freeText = Self(rawValue: "/FreeText"), line = Self(rawValue: "/Line"), square = Self(rawValue: "/Square"), circle = Self(rawValue: "/Circle")
  public static let highlight = Self(rawValue: "/Highlight"), underline = Self(rawValue: "/Underline"), strikeOut = Self(rawValue: "/StrikeOut"), ink = Self(rawValue: "/Ink"), stamp = Self(rawValue: "/Stamp"), popup = Self(rawValue: "/Popup"), widget = Self(rawValue: "/Widget")
}
public struct PDFAnnotationKey: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let appearanceDictionary = Self(rawValue: "/AP"), border = Self(rawValue: "/Border"), color = Self(rawValue: "/C"), contents = Self(rawValue: "/Contents"), date = Self(rawValue: "/M"), name = Self(rawValue: "/NM"), page = Self(rawValue: "/P"), rect = Self(rawValue: "/Rect")
  public static let subtype = Self(rawValue: "/Subtype"), interiorColor = Self(rawValue: "/IC"), inklist = Self(rawValue: "/InkList"), linePoints = Self(rawValue: "/L"), quadPoints = Self(rawValue: "/QuadPoints"), textLabel = Self(rawValue: "/T"), destination = Self(rawValue: "/Dest"), action = Self(rawValue: "/A"), flags = Self(rawValue: "/F")
}
public enum PDFMarkupType: Int, Sendable { case highlight, strikeOut, underline, redact }
public enum PDFLineStyle: Int, Sendable { case none, square, circle, diamond, openArrow, closedArrow }
public enum PDFBorderStyle: Int, Sendable { case solid, dashed, beveled, inset, underline }
open class PDFBorder: NSObject {
  open var style = PDFBorderStyle.solid, lineWidth: CGFloat = 1, dashPattern: [Any]?
  public override init() { super.init() }
}

/// Text notes, links, highlights, underlines, strike-outs, squares, circles and ink are drawn by PDFium and written to files.
/// Free text and lines are drawn here, and other programs draw them their own way. Form fields are only read.
open class PDFAnnotation: NSObject, NSSecureCoding {
  private static let kinds = [1: "Text", 2: "Link", 3: "FreeText", 4: "Line", 5: "Square", 6: "Circle", 9: "Highlight", 10: "Underline", 11: "Squiggly", 12: "StrikeOut", 13: "Stamp", 15: "Ink", 16: "Popup", 17: "FileAttachment", 20: "Widget"]
  open internal(set) weak var page: PDFPage?
  /// Which one it is in the file, and whether that one is out of date
  var place: Int32?, needsWriting = false
  /// The place in the document that a link of the file leads to. PDFium can read it but not write it.
  private var target: PDFDestination?
  /// Changed where it is in the file, because a new one would lose its target
  var staysInFile: Bool { place != nil && target != nil && destination === target && url == nil }
  private func changed() { needsWriting = page != nil; page?.changed() }

  open var type: String? { didSet { changed() } }
  open var bounds: CGRect { didSet { if bounds != oldValue { changed() } } }
  open var contents: String? { didSet { changed() } }
  open var userName: String? { didSet { changed() } }
  open var modificationDate: Date?
  open var color = UIColor.black { didSet { changed() } }
  open var interiorColor: UIColor? { didSet { changed() } }
  open var border: PDFBorder? { didSet { changed() } }
  open var shouldDisplay = true { didSet { page?.changed() } }
  open var shouldPrint = true, isHighlighted = false
  open var url: URL? { didSet { changed() } }
  open var destination: PDFDestination? { didSet { changed() } }
  open var action: PDFAction? {
    get { url.map { PDFActionURL(url: $0) } ?? destination.map { PDFActionGoTo(destination: $0) } }
    set { url = (newValue as? PDFActionURL)?.url; destination = (newValue as? PDFActionGoTo)?.destination }
  }
  /// Four points for each line of text, counted from the corner of the bounds: top left, top right, bottom left, bottom right
  open var quadrilateralPoints: [NSValue]? { didSet { changed() } }
  open private(set) var paths: [UIBezierPath]?
  open func add(_ path: UIBezierPath) { paths = (paths ?? []) + [path]; changed() }
  open func remove(_ path: UIBezierPath) { paths?.removeAll { $0 === path }; changed() }
  open var startPoint = CGPoint.zero { didSet { changed() } }
  open var endPoint = CGPoint.zero { didSet { changed() } }
  open var startLineStyle = PDFLineStyle.none, endLineStyle = PDFLineStyle.none
  open var font: UIFont? { didSet { changed() } }
  open var fontColor: UIColor? { didSet { changed() } }
  open var alignment = NSTextAlignment.left { didSet { changed() } }
  open var markupType: PDFMarkupType {
    get { ["Highlight": .highlight, "StrikeOut": .strikeOut, "Underline": .underline][type ?? ""] ?? .redact }
    set { type = [.highlight: "Highlight", .strikeOut: "StrikeOut", .underline: "Underline"][newValue] ?? "Redact" }
  }
  open var fieldName: String?, widgetStringValue: String?, widgetFieldType = PDFAnnotationWidgetSubtype(rawValue: ""), caption: String?, isReadOnly = false
  private var values: [PDFAnnotationKey: Any] = [:]

  public init(bounds: CGRect, forType type: PDFAnnotationSubtype, withProperties properties: [AnyHashable: Any]?) {
    self.bounds = bounds; self.type = String(type.rawValue.dropFirst())
    super.init()
    for (key, value) in properties ?? [:] { if let key = key as? PDFAnnotationKey ?? (key as? String).map(PDFAnnotationKey.init(rawValue:)) { setValue(value, forAnnotationKey: key) } }
  }
  public override init() { bounds = .zero; super.init() }

  // MARK: Archives, with keys of our own
  private struct Kept: Codable {
    var bounds = CGRect.zero, type: String?, contents: String?, userName: String?, date: Date?, url: URL?
    var color: [CGFloat]?, interior: [CGFloat]?, fontColor: [CGFloat]?, width: CGFloat?, font: String?, size: CGFloat?, alignment = 0
    var start = CGPoint.zero, end = CGPoint.zero, startStyle = 0, endStyle = 0, quads: [CGPoint]?, lines: [[CGPoint]]?
  }
  open class var supportsSecureCoding: Bool { true }
  open func encode(with coder: NSCoder) {
    func parts(_ c: UIColor?) -> [CGFloat]? {
      guard let c else { return nil }
      var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
      c.getRed(&r, green: &g, blue: &b, alpha: &a); return [r, g, b, a]
    }
    let kept = Kept(bounds: bounds, type: type, contents: contents, userName: userName, date: modificationDate, url: url, color: parts(color), interior: parts(interiorColor),
                    fontColor: parts(fontColor), width: border?.lineWidth, font: font?.fontName, size: font?.pointSize, alignment: Int(alignment.rawValue), start: startPoint, end: endPoint,
                    startStyle: startLineStyle.rawValue, endStyle: endLineStyle.rawValue, quads: quadrilateralPoints?.map(\.cgPointValue), lines: paths?.flatMap { strokes($0.cgPath) })
    if let data = try? JSONEncoder().encode(kept) { coder.encode(data as NSData, forKey: "annotation") }
  }
  public required init?(coder: NSCoder) {
    guard let data = coder.decodeObject(of: NSData.self, forKey: "annotation"), let kept = try? JSONDecoder().decode(Kept.self, from: data as Data) else { return nil }
    func color(_ c: [CGFloat]?) -> UIColor? { c.flatMap { $0.count == 4 ? UIColor(red: $0[0], green: $0[1], blue: $0[2], alpha: $0[3]) : nil } }
    bounds = kept.bounds; type = kept.type
    super.init()
    contents = kept.contents; userName = kept.userName; modificationDate = kept.date; url = kept.url
    self.color = color(kept.color) ?? .black; interiorColor = color(kept.interior); fontColor = color(kept.fontColor)
    if let width = kept.width { let line = PDFBorder(); line.lineWidth = width; border = line }
    if let name = kept.font, let size = kept.size { font = UIFont(name: name, size: size) ?? .systemFont(ofSize: size) }
    alignment = NSTextAlignment(rawValue: .init(kept.alignment)) ?? .left
    startPoint = kept.start; endPoint = kept.end
    startLineStyle = PDFLineStyle(rawValue: kept.startStyle) ?? .none; endLineStyle = PDFLineStyle(rawValue: kept.endStyle) ?? .none
    quadrilateralPoints = kept.quads?.map { NSValue(cgPoint: $0) }
    for line in kept.lines ?? [] where !line.isEmpty {
      let path = UIBezierPath(); path.move(to: line[0]); for p in line.dropFirst() { path.addLine(to: p) }
      add(path)
    }
  }

  @discardableResult open func setValue(_ value: Any, forAnnotationKey key: PDFAnnotationKey) -> Bool {
    switch (key, value) {
    case (.color, let v as UIColor): color = v
    case (.interiorColor, let v as UIColor): interiorColor = v
    case (.contents, let v as String): contents = v
    case (.textLabel, let v as String): userName = v
    case (.date, let v as Date): modificationDate = v
    case (.border, let v as PDFBorder): border = v
    case (.rect, let v as CGRect): bounds = v
    case (.rect, let v as NSValue): bounds = v.cgRectValue
    case (.quadPoints, let v as [NSValue]): quadrilateralPoints = v
    case (.action, let v as PDFAction): action = v
    case (.destination, let v as PDFDestination): destination = v
    default: values[key] = value
    }
    return true
  }
  open func value(forAnnotationKey key: PDFAnnotationKey) -> Any? {
    switch key {
    case .color: color
    case .interiorColor: interiorColor
    case .contents: contents
    case .textLabel: userName
    case .date: modificationDate
    case .border: border
    case .rect: NSValue(cgRect: bounds)
    case .quadPoints: quadrilateralPoints
    case .action: action
    case .destination: destination
    case .subtype: type.map { "/" + $0 }
    default: values[key]
    }
  }
  open func removeValue(forAnnotationKey key: PDFAnnotationKey) { values[key] = nil; if key == .contents { contents = nil } else if key == .interiorColor { interiorColor = nil } }
  open var annotationKeyValues: [AnyHashable: Any] {
    [PDFAnnotationKey.color, .contents, .rect, .subtype, .textLabel, .date].reduce(into: [:]) { all, key in all[key.rawValue] = value(forAnnotationKey: key) }.merging(values.map { ($0.key.rawValue, $0.value) }) { $1 }
  }

  // MARK: The file
  init(_ handle: OpaquePointer, _ page: PDFPage, _ index: Int32) {
    var r = [0.0, 0, 0, 0], c: [UInt32] = [0, 0, 0, 0]
    _ = sim_pdf_annot_rect(handle, &r)
    bounds = CGRect(x: min(r[0], r[2]), y: min(r[1], r[3]), width: abs(r[2] - r[0]), height: abs(r[3] - r[1]))
    let kind = Int(sim_pdf_annot_kind(handle))
    type = Self.kinds[kind]
    super.init()
    func ui(_ c: [UInt32]) -> UIColor { UIColor(red: CGFloat(c[0]) / 255, green: CGFloat(c[1]) / 255, blue: CGFloat(c[2]) / 255, alpha: CGFloat(c[3]) / 255) }
    if sim_pdf_annot_color(handle, false, &c) { color = ui(c) }
    if kind == 5 || kind == 6, sim_pdf_annot_color(handle, true, &c) { interiorColor = ui(c) }
    contents = text { sim_pdf_annot_text(handle, "Contents", $0, $1) }
    userName = text { sim_pdf_annot_text(handle, "T", $0, $1) }
    modificationDate = text { sim_pdf_annot_text(handle, "M", $0, $1) }.flatMap(pdfDate)
    if kind == 20 { fieldName = userName; widgetStringValue = text { sim_pdf_annot_text(handle, "V", $0, $1) }; widgetFieldType = .init(rawValue: "/" + (text { sim_pdf_annot_text(handle, "FT", $0, $1) } ?? "Tx")) }
    let line = PDFBorder(); line.lineWidth = CGFloat(sim_pdf_annot_width(handle)); border = line
    let quads = (0..<sim_pdf_annot_quads(handle)).flatMap { i -> [NSValue] in
      var q = [Double](repeating: 0, count: 8)
      guard sim_pdf_annot_quad(handle, i, &q) else { return [] }
      return (0..<4).map { NSValue(cgPoint: CGPoint(x: q[2 * $0] - bounds.minX, y: q[2 * $0 + 1] - bounds.minY)) }
    }
    if !quads.isEmpty { quadrilateralPoints = quads }
    if kind == 2 {
      var target: Int32 = -1, address = [CChar](repeating: 0, count: 4096)
      let count = sim_pdf_annot_link(handle, &target, &address, address.count)
      if count > 0, count < address.count { url = URL(string: String(cString: address)) }
      if target >= 0, let to = page.document?.page(at: Int(target)) { destination = PDFDestination(page: to, at: CGPoint(x: kPDFDestinationUnspecifiedValue, y: kPDFDestinationUnspecifiedValue)) }
    }
    if kind == 15 {
      paths = (0..<sim_pdf_annot_strokes(handle)).compactMap { i in
        let count = sim_pdf_annot_stroke(handle, i, nil, 0); guard count > 0 else { return nil }
        var xy = [Double](repeating: 0, count: Int(count) * 2); _ = sim_pdf_annot_stroke(handle, i, &xy, count)
        let path = UIBezierPath(), points = (0..<Int(count)).map { CGPoint(x: xy[2 * $0] - bounds.minX, y: xy[2 * $0 + 1] - bounds.minY) }
        path.move(to: points[0]); for p in points.dropFirst() { path.addLine(to: p) }
        return path
      }
    }
    self.page = page; place = index; target = destination; needsWriting = false
  }
  /// What PDFium can make: the rest stays as it is in the file.
  var kind: Int32? { let made: Set = [1, 2, 3, 5, 6, 9, 10, 11, 12, 13, 15]; return Self.kinds.first { $0.value == type && made.contains($0.key) }.map { Int32($0.key) } }
  /// Subclasses draw themselves, and so do the kinds that PDFium has no look for.
  var isDrawnByPDFium: Bool { Swift.type(of: self) == PDFAnnotation.self && (place != nil && !["FreeText", "Line"].contains(type ?? "") || ["Text", "Link", "Square", "Circle", "Highlight", "Underline", "Squiggly", "StrikeOut", "Ink"].contains(type ?? "")) }
  func write(to handle: OpaquePointer) {
    func parts(_ color: UIColor) -> [UInt32] { var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0; color.getRed(&r, green: &g, blue: &b, alpha: &a); return [r, g, b, a].map { UInt32((min(max($0, 0), 1) * 255).rounded()) } }
    func write(_ key: String, _ value: String?) { if let value { sim_pdf_annot_set_text(handle, key, Array(value.utf16) + [0]) } }
    sim_pdf_annot_set_rect(handle, [bounds.minX, bounds.minY, bounds.maxX, bounds.maxY].map(Double.init))
    sim_pdf_annot_set_color(handle, false, parts(color))
    if let interiorColor { sim_pdf_annot_set_color(handle, true, parts(interiorColor)) }
    write("Contents", contents); write("T", userName)
    if let border { sim_pdf_annot_set_width(handle, Double(border.lineWidth)) }
    if ["Highlight", "Underline", "Squiggly", "StrikeOut"].contains(type ?? "") {
      let all = quadrilateralPoints?.map(\.cgPointValue) ?? [CGPoint(x: 0, y: bounds.height), CGPoint(x: bounds.width, y: bounds.height), .zero, CGPoint(x: bounds.width, y: 0)]
      for i in stride(from: 0, to: all.count - 3, by: 4) { sim_pdf_annot_add_quad(handle, all[i..<(i + 4)].flatMap { [Double($0.x + bounds.minX), Double($0.y + bounds.minY)] }) }
    }
    if type == "Ink" { for path in paths ?? [] { for line in strokes(path.cgPath) { sim_pdf_annot_add_stroke(handle, line.flatMap { [Double($0.x + bounds.minX), Double($0.y + bounds.minY)] }, Int32(line.count)) } } }
    if let url { sim_pdf_annot_set_link(handle, url.absoluteString) }
  }
  /// A path as straight lines, eight for each curve
  private func strokes(_ path: CGPath) -> [[CGPoint]] {
    var all: [[CGPoint]] = []
    path.applyWithBlock { e in
      let p = e.pointee.points, last = all.last?.last ?? .zero
      func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
      switch e.pointee.type {
      case .moveToPoint: all.append([p[0]])
      case .addLineToPoint: all[all.count - 1].append(p[0])
      case .addQuadCurveToPoint: for i in 1...8 { let t = CGFloat(i) / 8; all[all.count - 1].append(mix(mix(last, p[0], t), mix(p[0], p[1], t), t)) }
      case .addCurveToPoint: for i in 1...8 { let t = CGFloat(i) / 8, m = mix(p[0], p[1], t); all[all.count - 1].append(mix(mix(mix(last, p[0], t), m, t), mix(m, mix(p[1], p[2], t), t), t)) }
      case .closeSubpath: if let first = all.last?.first { all[all.count - 1].append(first) }
      @unknown default: break
      }
    }
    return all
  }

  /// In the page's space. PDFium has drawn its own kinds already.
  open func draw(with box: PDFDisplayBox, in context: CGContext) {
    let width = border?.lineWidth ?? 1
    switch type {
    case "Line":
      context.setStrokeColor(color.cgColor); context.setLineWidth(width)
      context.move(to: CGPoint(x: bounds.minX + startPoint.x, y: bounds.minY + startPoint.y)); context.addLine(to: CGPoint(x: bounds.minX + endPoint.x, y: bounds.minY + endPoint.y)); context.strokePath()
    case "FreeText":
      if color != .black { context.setFillColor(color.cgColor); context.fill(bounds) }
      let style = NSMutableParagraphStyle(); style.alignment = alignment
      let string = NSAttributedString(string: contents ?? "", attributes: [.font: font ?? .systemFont(ofSize: 12), .foregroundColor: fontColor ?? .black, .paragraphStyle: style])
      // Text is drawn with y down.
      context.translateBy(x: bounds.minX, y: bounds.maxY); context.scaleBy(x: 1, y: -1)
      UIGraphicsPushContext(context); string.draw(in: CGRect(origin: .zero, size: bounds.size).insetBy(dx: 2, dy: 2)); UIGraphicsPopContext()
    default: break
    }
  }
}
