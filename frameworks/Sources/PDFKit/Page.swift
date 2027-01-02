@_implementationOnly import CPDF
import Foundation
import UIKit

open class PDFPage: NSObject, NSCopying {
  open internal(set) weak var document: PDFDocument?
  private(set) var ref: CGPDFPage
  open var displaysAnnotations = true
  private var content: (units: [UInt16], places: [Int32])?, notes: [PDFAnnotation]?

  /// Letter size, and empty
  public required override init() {
    ref = Self.alone(CGSize(width: 612, height: 792), nil)
    super.init()
  }
  public init?(image: UIImage) {
    guard let picture = image.cgImage, image.size.width > 0, image.size.height > 0 else { return nil }
    ref = Self.alone(image.size, picture)
    super.init()
  }
  public convenience init?(image: UIImage, options: [ImageInitializationOption: Any] = [:]) {
    self.init(image: image)
    if let box = (options[.mediaBox] as? CGRect) ?? (options[.mediaBox] as? NSValue)?.cgRectValue { setBounds(box, for: .mediaBox) }
    if let turn = options[.rotation] as? Int { rotation = turn }
  }
  public struct ImageInitializationOption: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let mediaBox = Self(rawValue: "PDFPageImageInitializationOptionMediaBox"), rotation = Self(rawValue: "PDFPageImageInitializationOptionRotation"), upscaleIfSmaller = Self(rawValue: "PDFPageImageInitializationOptionUpscaleIfSmaller"), compressionQuality = Self(rawValue: "PDFPageImageInitializationOptionCompressionQuality")
  }
  private static func alone(_ size: CGSize, _ image: CGImage?) -> CGPDFPage {
    guard let page = CGPDFDocument(_empty: ())?._addPage(size, image) else { fatalError("PDFKit needs libpdfium.so next to its own library") }
    return page
  }
  /// A page of no document, with the same content and its own annotations.
  open func copy(with zone: NSZone? = nil) -> Any {
    writeAnnotations()
    let new = type(of: self).init()
    if let to = CGPDFDocument(_empty: ()), let from = ref.document?._handle, let handle = to._handle, sim_pdf_import(handle, from, Int32(ref.pageNumber - 1), 0), let page = to.page(at: 1) { new.become(page) }
    new.displaysAnnotations = displaysAnnotations
    new.notes = notes?.map { let note = $0.copy() as! PDFAnnotation; note.page = new; return note }
    return new
  }
  func become(_ ref: CGPDFPage) { self.ref = ref }
  open var pageRef: CGPDFPage? { ref }
  open var label: String? { document.map { "\($0.index(for: self) + 1)" } }

  // MARK: Size and drawing
  open func bounds(for box: PDFDisplayBox) -> CGRect { ref.getBoxRect(CGPDFBox(rawValue: Int32(box.rawValue))!) }
  open func setBounds(_ bounds: CGRect, for box: PDFDisplayBox) { sim_pdf_page_set_box(ref._handle, Int32(box.rawValue), [bounds.minX, bounds.minY, bounds.maxX, bounds.maxY].map(Double.init)) }
  open var rotation: Int { get { Int(ref.rotationAngle) } set { sim_pdf_page_set_rotation(ref._handle, Int32(((newValue / 90) % 4 + 4) % 4)) } }
  /// Turns the page, and puts the box's corner at the origin.
  open func transform(for box: PDFDisplayBox) -> CGAffineTransform {
    let b = bounds(for: box)
    return switch rotation {
    case 90: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: -b.minY, ty: b.maxX)
    case 180: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: b.maxX, ty: b.maxY)
    case 270: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: b.maxY, ty: -b.minX)
    default: CGAffineTransform(translationX: -b.minX, y: -b.minY)
    }
  }
  open func transform(_ context: CGContext, for box: PDFDisplayBox) { context.concatenate(transform(for: box)) }
  /// How large the page looks, with its turn
  func size(_ box: PDFDisplayBox) -> CGSize { let s = bounds(for: box).size; return rotation % 180 == 0 ? s : CGSize(width: s.height, height: s.width) }
  /// The context's y goes up, as in the page.
  open func draw(with box: PDFDisplayBox, to context: CGContext) {
    context.saveGState()
    transform(context, for: box)
    context.clip(to: bounds(for: box))
    if displaysAnnotations { writeAnnotations() }
    context._drawPDFPage(ref, annotations: displaysAnnotations)
    if displaysAnnotations { for note in annotations where note.shouldDisplay && !note.isDrawnByPDFium { context.saveGState(); note.draw(with: box, in: context); context.restoreGState() } }
    context.restoreGState()
  }
  /// The largest picture of the page that fits
  open func thumbnail(of size: CGSize, for box: PDFDisplayBox) -> UIImage {
    let whole = self.size(box)
    guard whole.width > 0, whole.height > 0, size.width > 0, size.height > 0 else { return UIImage() }
    let scale = min(size.width / whole.width, size.height / whole.height), fitted = CGSize(width: whole.width * scale, height: whole.height * scale)
    return UIGraphicsImageRenderer(size: fitted).image { context in
      let c = context.cgContext
      c.setFillColor(red: 1, green: 1, blue: 1, alpha: 1); c.fill(CGRect(origin: .zero, size: fitted))
      c.translateBy(x: 0, y: fitted.height); c.scaleBy(x: scale, y: -scale)
      draw(with: box, to: c)
    }
  }
  open var dataRepresentation: Data? { let one = PDFDocument(), owner = document; one.insert(self, at: 0); defer { document = owner }; return one.dataRepresentation() }

  // MARK: Text. PDFium ends a line with two characters and Apple with one, so places are translated.
  private var read: (units: [UInt16], places: [Int32]) {
    if let content { return content }
    let count = Int(sim_pdf_text_count(ref._handle))
    var all = [UInt16](repeating: 0, count: count), new: (units: [UInt16], places: [Int32]) = ([], [])
    _ = sim_pdf_text(ref._handle, &all, count)
    for (i, unit) in all.enumerated() where unit != 13 { new.units.append(unit); new.places.append(Int32(i)) }
    content = new
    return new
  }
  open var numberOfCharacters: Int { read.units.count }
  open var string: String? { String(decoding: read.units, as: UTF16.self) }
  open var attributedString: NSAttributedString? { NSAttributedString(string: string ?? "") }
  open func characterBounds(at index: Int) -> CGRect {
    var r = [0.0, 0, 0, 0]
    guard read.places.indices.contains(index), sim_pdf_text_box(ref._handle, read.places[index], &r) else { return .zero }
    return CGRect(x: r[0], y: r[1], width: r[2] - r[0], height: r[3] - r[1])
  }
  open func characterIndex(at point: CGPoint) -> Int {
    let found = sim_pdf_text_at(ref._handle, Double(point.x), Double(point.y), 10)
    return found < 0 ? -1 : read.places.firstIndex { $0 >= found } ?? -1
  }
  open func selection(for range: NSRange) -> PDFSelection? {
    guard range.length > 0, range.location >= 0, range.upperBound <= numberOfCharacters else { return nil }
    let one = PDFSelection(document: document)
    one.parts = [(self, range)]
    return one
  }
  open func selection(for rect: CGRect) -> PDFSelection? {
    let one = PDFSelection(document: document)
    for i in read.units.indices where rect.contains(characterBounds(at: i).center) && characterBounds(at: i).width > 0 {
      if let last = one.parts.last, last.range.upperBound == i { one.parts[one.parts.count - 1].range.length += 1 } else { one.parts.append((self, NSRange(location: i, length: 1))) }
    }
    return one.parts.isEmpty ? nil : one
  }
  open func selection(from start: CGPoint, to end: CGPoint) -> PDFSelection? {
    let a = characterIndex(at: start), b = characterIndex(at: end)
    return a < 0 || b < 0 ? nil : selection(for: NSRange(location: min(a, b), length: abs(a - b) + 1))
  }
  private func around(_ point: CGPoint, _ belongs: (UInt16) -> Bool) -> PDFSelection? {
    let at = characterIndex(at: point), units = read.units
    guard at >= 0, belongs(units[at]) else { return nil }
    let first = units[..<at].lastIndex { !belongs($0) }.map { $0 + 1 } ?? 0, last = units[at...].firstIndex { !belongs($0) } ?? units.count
    return selection(for: NSRange(location: first, length: last - first))
  }
  open func selectionForWord(at point: CGPoint) -> PDFSelection? { around(point) { Unicode.Scalar($0).map { CharacterSet.alphanumerics.contains($0) || $0 == "'" || $0 == "\u{2019}" } ?? true } }
  open func selectionForLine(at point: CGPoint) -> PDFSelection? { around(point) { $0 != 10 } }

  // MARK: Annotations
  open var annotations: [PDFAnnotation] {
    if let notes { return notes }
    let all = (0..<sim_pdf_annot_count(ref._handle)).compactMap { i -> PDFAnnotation? in
      guard let handle = sim_pdf_annot_get(ref._handle, i) else { return nil }
      defer { sim_pdf_annot_close(handle) }
      return PDFAnnotation(handle, self, i)
    }
    notes = all
    return all
  }
  open func addAnnotation(_ annotation: PDFAnnotation) { annotation.page?.removeAnnotation(annotation); _ = annotations; notes!.append(annotation); annotation.page = self; annotation.needsWriting = true; changed() }
  open func removeAnnotation(_ annotation: PDFAnnotation) {
    guard let at = annotations.firstIndex(where: { $0 === annotation }) else { return }
    notes!.remove(at: at); annotation.page = nil
    if let i = annotation.place { sim_pdf_annot_remove(ref._handle, i); forget(i) }
    annotation.place = nil; changed()
  }
  private func forget(_ i: Int32) { for note in notes ?? [] { if let p = note.place, p > i { note.place = p - 1 } } }
  func changed() { if let document { NotificationCenter.default.post(name: .pageLooksDifferent, object: document, userInfo: ["page": self]) } }
  /// PDFium keeps the look of an annotation once it has made it, so a changed one is written anew.
  func writeAnnotations() {
    for note in notes ?? [] where note.needsWriting {
      note.needsWriting = false
      if note.staysInFile, let handle = sim_pdf_annot_get(ref._handle, note.place!) { note.write(to: handle); sim_pdf_annot_close(handle); continue }
      guard let kind = note.kind, let handle = sim_pdf_annot_add(ref._handle, kind) else { continue }
      if let old = note.place { sim_pdf_annot_remove(ref._handle, old); forget(old) }
      note.write(to: handle); sim_pdf_annot_close(handle)
      note.place = sim_pdf_annot_count(ref._handle) - 1
    }
  }
  open func annotation(at point: CGPoint) -> PDFAnnotation? { annotations.last { $0.shouldDisplay && $0.bounds.contains(point) } }
}
extension Notification.Name { static let pageLooksDifferent = Self("TapsimPDFPageLooksDifferent") }
extension CGRect { var center: CGPoint { CGPoint(x: midX, y: midY) } }

open class PDFSelection: NSObject, NSCopying {
  weak var document: PDFDocument?
  var parts: [(page: PDFPage, range: NSRange)] = []
  open var color: UIColor?
  public init(document: PDFDocument?) { self.document = document; super.init() }
  public func copy(with zone: NSZone? = nil) -> Any { let new = PDFSelection(document: document); new.parts = parts; new.color = color; return new }

  open var pages: [PDFPage] { var all: [PDFPage] = []; for part in parts where !all.contains(where: { $0 === part.page }) { all.append(part.page) }; return all }
  open var string: String? { parts.isEmpty ? nil : parts.map { ($0.page.string! as NSString).substring(with: $0.range) }.joined(separator: "\n") }
  open var attributedString: NSAttributedString? { string.map { NSAttributedString(string: $0) } }
  private func boxes(_ part: (page: PDFPage, range: NSRange)) -> CGRect {
    (part.range.location..<part.range.upperBound).reduce(CGRect.null) { let b = part.page.characterBounds(at: $1); return b.width > 0 && b.height > 0 ? $0.union(b) : $0 }
  }
  open func bounds(for page: PDFPage) -> CGRect { let all = parts.filter { $0.page === page }.reduce(CGRect.null) { $0.union(boxes($1)) }; return all.isNull ? .zero : all }
  open func numberOfTextRanges(on page: PDFPage) -> Int { parts.filter { $0.page === page }.count }
  open func range(at index: Int, on page: PDFPage) -> NSRange { let all = parts.filter { $0.page === page }; return all.indices.contains(index) ? all[index].range : NSRange(location: NSNotFound, length: 0) }
  open func selectionsByLine() -> [PDFSelection] {
    parts.flatMap { page, range -> [PDFSelection] in
      let units = Array(page.string!.utf16)
      return units[range.location..<range.upperBound].split(separator: 10).map { let one = PDFSelection(document: document); one.parts = [(page, NSRange(location: $0.startIndex, length: $0.count))]; one.color = color; return one }
    }
  }
  open func add(_ selection: PDFSelection) { parts += selection.parts }
  open func add(_ selections: [PDFSelection]) { selections.forEach { add($0) } }
  open func extend(atEnd count: Int) { guard let last = parts.last else { return }; parts[parts.count - 1].range.length = max(0, min(last.range.length + count, last.page.numberOfCharacters - last.range.location)) }
  open func extend(atStart count: Int) { guard let first = parts.first else { return }; let at = max(0, first.range.location - count); parts[0].range = NSRange(location: at, length: max(0, first.range.upperBound - at)) }
  open func extendForLineBoundaries() {
    for (i, part) in parts.enumerated() { let r = (part.page.string! as NSString).lineRange(for: part.range); parts[i].range = r }
  }
  open func draw(for page: PDFPage, active: Bool) { draw(for: page, with: .cropBox, active: active) }
  open func draw(for page: PDFPage, with box: PDFDisplayBox, active: Bool) {
    guard let c = UIGraphicsGetCurrentContext() else { return }
    c.saveGState()
    c.setFillColor((color ?? (active ? UIColor.systemBlue.withAlphaComponent(0.25) : UIColor.gray.withAlphaComponent(0.25))).cgColor)
    for line in selectionsByLine() where line.parts[0].page === page { c.fill(line.bounds(for: page).insetBy(dx: -1, dy: -2)) }
    c.restoreGState()
  }
}
