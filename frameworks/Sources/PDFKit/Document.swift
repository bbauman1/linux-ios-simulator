@_implementationOnly import CPDF
import Foundation
import FoundationAdditions
@_exported import UIKit

public enum PDFDisplayBox: Int, Sendable { case mediaBox, cropBox, bleedBox, trimBox, artBox }
public enum PDFDocumentPermissions: Int, Sendable { case none, user, owner }
public struct PDFDocumentAttribute: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let titleAttribute = Self(rawValue: "Title"), authorAttribute = Self(rawValue: "Author"), subjectAttribute = Self(rawValue: "Subject"), creatorAttribute = Self(rawValue: "Creator")
  public static let producerAttribute = Self(rawValue: "Producer"), creationDateAttribute = Self(rawValue: "CreationDate"), modificationDateAttribute = Self(rawValue: "ModDate"), keywordsAttribute = Self(rawValue: "Keywords")
}
public struct PDFDocumentWriteOption: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let ownerPasswordOption = Self(rawValue: "PDFDocumentOwnerPasswordOption"), userPasswordOption = Self(rawValue: "PDFDocumentUserPasswordOption"), burnInAnnotationsOption = Self(rawValue: "PDFDocumentBurnInAnnotationsOption")
  public static let saveTextFromOCROption = Self(rawValue: "PDFDocumentSaveTextFromOCROption"), saveImagesAsJPEGOption = Self(rawValue: "PDFDocumentSaveImagesAsJPEGOption"), optimizeImagesForScreenOption = Self(rawValue: "PDFDocumentOptimizeImagesForScreenOption")
}
extension Notification.Name {
  public static let PDFDocumentDidUnlock = Self("PDFDocumentDidUnlock"), PDFDocumentDidBeginFind = Self("PDFDocumentDidBeginFind"), PDFDocumentDidEndFind = Self("PDFDocumentDidEndFind"), PDFDocumentDidFindMatch = Self("PDFDocumentDidFindMatch")
  public static let PDFDocumentDidBeginPageFind = Self("PDFDocumentDidBeginPageFind"), PDFDocumentDidEndPageFind = Self("PDFDocumentDidEndPageFind")
}
public let PDFDocumentFoundSelectionKey = "PDFDocumentFoundSelection", PDFDocumentPageIndexKey = "PDFDocumentPageIndex"

public protocol PDFDocumentDelegate: AnyObject {
  func documentDidUnlock(_ notification: Notification)
  func documentDidBeginDocumentFind(_ notification: Notification)
  func documentDidEndDocumentFind(_ notification: Notification)
  func documentDidFindMatch(_ notification: Notification)
  func didMatchString(_ instance: PDFSelection)
  func classForPage() -> AnyClass
}
extension PDFDocumentDelegate {
  public func documentDidUnlock(_ notification: Notification) {}
  public func documentDidBeginDocumentFind(_ notification: Notification) {}
  public func documentDidEndDocumentFind(_ notification: Notification) {}
  public func documentDidFindMatch(_ notification: Notification) {}
  public func didMatchString(_ instance: PDFSelection) {}
  public func classForPage() -> AnyClass { PDFPage.self }
}

/// Reads the text that a function of CPDF's gives, which first says how much there is.
func text(_ read: (UnsafeMutablePointer<UInt16>?, Int) -> Int) -> String? {
  let count = read(nil, 0)
  guard count > 0 else { return nil }
  var units = [UInt16](repeating: 0, count: count + 1)
  _ = read(&units, count + 1)
  return String(decoding: units[..<count], as: UTF16.self)
}

/// Pages keep belonging to the file that they came from, and this class only holds their order. Writing collects them.
open class PDFDocument: NSObject, NSCopying, @unchecked Sendable {
  open private(set) var documentURL: URL?
  open private(set) var documentRef: CGPDFDocument?
  open weak var delegate: (any PDFDocumentDelegate)?
  open var documentAttributes: [AnyHashable: Any]?
  private var pages: [PDFPage?] = [], isChanged = false, foundOutline: PDFOutline??, searches = 0

  public override init() { super.init() }
  public convenience init?(url: URL) {
    guard let data = try? Data(contentsOf: url) else { return nil }
    self.init(data: data)
    documentURL = url
  }
  public init?(data: Data) {
    guard let document = CGPDFDocument(_data: data) else { return nil }
    documentRef = document
    super.init()
    if document.isUnlocked { read() }
  }
  private func read() {
    guard let handle = documentRef?._handle else { return }
    pages = Array(repeating: nil, count: documentRef!.numberOfPages)
    var all: [AnyHashable: Any] = [:]
    for key in ["Title", "Author", "Subject", "Creator", "Producer", "Keywords", "CreationDate", "ModDate"] {
      guard let value = text({ sim_pdf_info(handle, key, $0, $1) }) else { continue }
      all[PDFDocumentAttribute(rawValue: key)] = key.hasSuffix("Date") ? pdfDate(value) as Any? ?? value : key == "Keywords" ? value.components(separatedBy: ", ") as Any : value
    }
    documentAttributes = all
  }

  open func copy(with zone: NSZone? = nil) -> Any {
    guard let data = dataRepresentation(), let new = PDFDocument(data: data) else { return PDFDocument() }
    new.documentURL = documentURL; new.documentAttributes = documentAttributes
    return new
  }

  open var isEncrypted: Bool { documentRef?.isEncrypted ?? false }
  open var isLocked: Bool { documentRef.map { !$0.isUnlocked } ?? false }
  @discardableResult open func unlock(withPassword password: String) -> Bool {
    guard isLocked, let documentRef else { return !isLocked }
    guard documentRef.unlockWithPassword(password) else { return false }
    read(); tell(.PDFDocumentDidUnlock) { $0.documentDidUnlock($1) }
    return true
  }
  open var allowsPrinting: Bool { documentRef?.allowsPrinting ?? true }
  open var allowsCopying: Bool { documentRef?.allowsCopying ?? true }
  open var permissionsStatus: PDFDocumentPermissions { isLocked ? .none : isEncrypted ? .user : .owner }
  private var version: (Int32, Int32) { var v: (Int32, Int32) = (1, 7); documentRef?.getVersion(majorVersion: &v.0, minorVersion: &v.1); return v }
  open var majorVersion: Int { Int(version.0) }
  open var minorVersion: Int { Int(version.1) }

  // MARK: Pages
  open var pageCount: Int { pages.count }
  open func page(at index: Int) -> PDFPage? {
    guard pages.indices.contains(index) else { return nil }
    if let page = pages[index] { return page }
    guard let ref = documentRef?.page(at: index + 1) else { return nil }
    // As long as pages are nil, nothing before them moved: see materialize().
    let page = ((delegate?.classForPage() as? PDFPage.Type) ?? PDFPage.self).init()
    page.become(ref); page.document = self
    pages[index] = page
    return page
  }
  open func index(for page: PDFPage) -> Int { pages.firstIndex { $0 === page } ?? NSNotFound }
  private func materialize() { for i in pages.indices { _ = page(at: i) }; isChanged = true }
  open func insert(_ page: PDFPage, at index: Int) { materialize(); page.document = self; pages.insert(page, at: min(max(index, 0), pages.count)) }
  open func removePage(at index: Int) { guard pages.indices.contains(index) else { return }; materialize(); pages.remove(at: index)?.document = nil }
  open func exchangePage(at a: Int, withPageAt b: Int) { guard pages.indices.contains(a), pages.indices.contains(b) else { return }; materialize(); pages.swapAt(a, b) }

  // MARK: Writing. Passwords and the attributes of a changed document are not written.
  open func dataRepresentation() -> Data? { dataRepresentation(options: [:]) }
  open func dataRepresentation(options: [AnyHashable: Any] = [:]) -> Data? {
    guard !isLocked else { return nil }
    for page in pages { page?.writeAnnotations() }
    var source = documentRef
    if isChanged || source == nil {
      guard let new = CGPDFDocument(_empty: ()), let handle = new._handle else { return nil }
      for (i, page) in pages.enumerated() {
        guard let ref = page?.ref, let from = ref.document?._handle, sim_pdf_import(handle, from, Int32(ref.pageNumber - 1), Int32(i)) else { return nil }
      }
      source = new
    }
    guard let handle = source?._handle else { return nil }
    var data = Data()
    return withUnsafeMutablePointer(to: &data) { place in
      sim_pdf_save(handle, place) { context, bytes, count in context!.assumingMemoryBound(to: Data.self).pointee.append(bytes!.assumingMemoryBound(to: UInt8.self), count: count) } ? place.pointee : nil
    }
  }
  @discardableResult open func write(to url: URL) -> Bool { write(to: url, withOptions: nil) }
  @discardableResult open func write(to url: URL, withOptions options: [PDFDocumentWriteOption: Any]?) -> Bool {
    guard let data = dataRepresentation() else { return false }
    return (try? data.write(to: url)) != nil
  }
  @discardableResult open func write(toFile path: String) -> Bool { write(to: URL(fileURLWithPath: path)) }
  @discardableResult open func write(toFile path: String, withOptions options: [PDFDocumentWriteOption: Any]?) -> Bool { write(to: URL(fileURLWithPath: path)) }

  // MARK: Text
  open var string: String? { isLocked ? nil : (0..<pageCount).compactMap { page(at: $0)?.string }.joined(separator: "\n") }
  open var selectionForEntireDocument: PDFSelection? {
    guard pageCount > 0 else { return nil }
    let all = PDFSelection(document: self)
    for i in 0..<pageCount { if let page = page(at: i), page.numberOfCharacters > 0 { all.parts.append((page, NSRange(location: 0, length: page.numberOfCharacters))) } }
    return all
  }
  open func selection(from start: PDFPage, atCharacterIndex first: Int, to end: PDFPage, atCharacterIndex last: Int) -> PDFSelection? {
    let a = index(for: start), b = index(for: end)
    guard a != NSNotFound, b != NSNotFound, a < b || a == b && first <= last else { return nil }
    let all = PDFSelection(document: self)
    for i in a...b {
      guard let page = page(at: i) else { continue }
      let from = i == a ? first : 0, to = i == b ? min(last + 1, page.numberOfCharacters) : page.numberOfCharacters
      if to > from { all.parts.append((page, NSRange(location: from, length: to - from))) }
    }
    return all
  }
  open func selection(from start: PDFPage, at a: CGPoint, to end: PDFPage, at b: CGPoint) -> PDFSelection? {
    let first = start.characterIndex(at: a), last = end.characterIndex(at: b)
    return first < 0 || last < 0 ? nil : selection(from: start, atCharacterIndex: first, to: end, atCharacterIndex: last) ?? selection(from: end, atCharacterIndex: last, to: start, atCharacterIndex: first)
  }
  /// A match inside one page. A line's end counts as a space.
  private func matches(_ string: String, _ options: NSString.CompareOptions, _ page: PDFPage) -> [PDFSelection] {
    let all = (page.string ?? "").replacingOccurrences(of: "\n", with: " ") as NSString
    var found: [PDFSelection] = [], rest = NSRange(location: 0, length: all.length)
    while rest.length > 0, !string.isEmpty {
      let range = all.range(of: string, options: options.subtracting(.backwards), range: rest)
      guard range.location != NSNotFound, range.length > 0 else { break }
      let one = PDFSelection(document: self)
      one.parts = [(page, range)]; found.append(one)
      rest = NSRange(location: range.upperBound, length: all.length - range.upperBound)
    }
    return options.contains(.backwards) ? found.reversed() : found
  }
  open func findString(_ string: String, withOptions options: NSString.CompareOptions = []) -> [PDFSelection] {
    let order = options.contains(.backwards) ? Array((0..<pageCount).reversed()) : Array(0..<pageCount)
    return order.flatMap { page(at: $0).map { matches(string, options, $0) } ?? [] }
  }
  open func findString(_ string: String, fromSelection selection: PDFSelection?, withOptions options: NSString.CompareOptions = []) -> PDFSelection? {
    let all = findString(string, withOptions: options)
    guard let last = options.contains(.backwards) ? selection?.parts.first : selection?.parts.last else { return all.first }
    func place(_ part: (page: PDFPage, range: NSRange)) -> (Int, Int) { (index(for: part.page), part.range.location) }
    return all.first { options.contains(.backwards) ? place($0.parts[0]) < place(last) : place($0.parts[0]) > place(last) }
  }
  open private(set) var isFinding = false
  /// One page in each turn of the main queue, so that the app can show what was found and cancel.
  open func beginFindString(_ string: String, withOptions options: NSString.CompareOptions = []) { beginFindStrings([string], withOptions: options) }
  open func beginFindStrings(_ strings: [String], withOptions options: NSString.CompareOptions = []) {
    cancelFindString()
    isFinding = true; searches += 1
    let search = searches
    tell(.PDFDocumentDidBeginFind) { $0.documentDidBeginDocumentFind($1) }
    @Sendable func step(_ i: Int) {
      DispatchQueue.main.async { [weak self] in
        guard let self, isFinding, searches == search else { return }
        guard let page = page(at: i) else { isFinding = false; return tell(.PDFDocumentDidEndFind) { $0.documentDidEndDocumentFind($1) } }
        tell(.PDFDocumentDidBeginPageFind, [PDFDocumentPageIndexKey: i]) { _, _ in }
        for string in strings { for one in matches(string, options, page) { tell(.PDFDocumentDidFindMatch, [PDFDocumentFoundSelectionKey: one]) { $0.documentDidFindMatch($1); $0.didMatchString(one) } } }
        tell(.PDFDocumentDidEndPageFind, [PDFDocumentPageIndexKey: i]) { _, _ in }
        step(i + 1)
      }
    }
    step(0)
  }
  open func cancelFindString() { guard isFinding else { return }; isFinding = false; tell(.PDFDocumentDidEndFind) { $0.documentDidEndDocumentFind($1) } }
  private func tell(_ name: Notification.Name, _ info: [String: Any]? = nil, _ call: (any PDFDocumentDelegate, Notification) -> Void) {
    let notification = Notification(name: name, object: self, userInfo: info)
    if let delegate { call(delegate, notification) }
    NotificationCenter.default.post(notification)
  }

  // MARK: Table of contents. One that an app sets is not written.
  open var outlineRoot: PDFOutline? {
    get {
      if let foundOutline { return foundOutline }
      guard let handle = documentRef?._handle, sim_pdf_outline_child(handle, nil) != nil else { return nil }
      let root = PDFOutline()
      root.fill(self, handle, nil, 0); foundOutline = root
      return root
    }
    set { foundOutline = newValue; newValue?.document = self }
  }
  open func outlineItem(for selection: PDFSelection) -> PDFOutline? {
    guard let page = selection.pages.first, let root = outlineRoot else { return nil }
    let at = index(for: page), top = selection.bounds(for: page).maxY
    var best: PDFOutline?
    func visit(_ item: PDFOutline) {
      if let d = item.destination, let p = d.page { let i = index(for: p); if i < at || i == at && d.point.y >= top { best = item } }
      for child in item.children { visit(child) }
    }
    visit(root)
    return best
  }
}

/// "D:20260102030405+01'00'"
func pdfDate(_ string: String) -> Date? {
  let digits = string.drop { !$0.isNumber }.prefix { $0.isNumber }, rest = string.drop { !$0.isNumber }.dropFirst(digits.count)
  guard digits.count >= 4 else { return nil }
  let all = Array(digits.compactMap(\.wholeNumberValue))
  func part(_ at: Int, _ otherwise: Int) -> Int { all.count >= at + 2 ? all[at] * 10 + all[at + 1] : otherwise }
  var c = DateComponents(year: part(0, 0) * 100 + part(2, 0), month: part(4, 1), day: part(6, 1), hour: part(8, 0), minute: part(10, 0), second: part(12, 0)), zone = 0
  let z = rest.dropFirst().split(separator: "'").compactMap { Int($0) }
  if let sign = rest.first, "+-".contains(sign), let hours = z.first { zone = (sign == "-" ? -1 : 1) * (hours * 3600 + (z.count > 1 ? z[1] * 60 : 0)) }
  c.timeZone = TimeZone(secondsFromGMT: zone)
  return Calendar(identifier: .gregorian).date(from: c)
}

// MARK: Places
public let kPDFDestinationUnspecifiedValue = CGFloat(Float.greatestFiniteMagnitude)
open class PDFDestination: NSObject {
  open private(set) weak var page: PDFPage?
  open private(set) var point: CGPoint
  open var zoom = kPDFDestinationUnspecifiedValue
  public init(page: PDFPage, at point: CGPoint) { self.page = page; self.point = point; super.init() }
  open func compare(_ other: PDFDestination) -> ComparisonResult {
    guard let a = page, let b = other.page, let document = a.document else { return .orderedSame }
    let i = document.index(for: a), j = document.index(for: b)
    return i != j ? (i < j ? .orderedAscending : .orderedDescending) : point.y > other.point.y ? .orderedAscending : point.y < other.point.y ? .orderedDescending : .orderedSame
  }
}
open class PDFAction: NSObject { open var type: String { "" } }
open class PDFActionURL: PDFAction { open var url: URL?; public init(url: URL) { self.url = url; super.init() }; open override var type: String { "URI" } }
open class PDFActionGoTo: PDFAction { open var destination: PDFDestination; public init(destination: PDFDestination) { self.destination = destination; super.init() }; open override var type: String { "GoTo" } }

open class PDFOutline: NSObject {
  open fileprivate(set) weak var document: PDFDocument?
  open private(set) weak var parent: PDFOutline?
  open var label: String?, isOpen = true, destination: PDFDestination?, action: PDFAction?
  fileprivate var children: [PDFOutline] = []
  public override init() { super.init() }
  open var numberOfChildren: Int { children.count }
  open var index: Int { parent?.children.firstIndex { $0 === self } ?? 0 }
  open func child(at index: Int) -> PDFOutline? { children.indices.contains(index) ? children[index] : nil }
  open func insertChild(_ child: PDFOutline, at index: Int) { child.removeFromParent(); children.insert(child, at: min(max(index, 0), children.count)); child.parent = self; child.document = document }
  open func removeFromParent() { parent?.children.removeAll { $0 === self }; parent = nil }
  /// A broken file can have an outline that goes around in circles.
  fileprivate func fill(_ document: PDFDocument, _ handle: OpaquePointer, _ item: UnsafeRawPointer?, _ depth: Int) {
    self.document = document
    var next = depth < 20 ? sim_pdf_outline_child(handle, item) : nil
    while let now = next, children.count < 5000 {
      let child = PDFOutline()
      child.label = text { sim_pdf_outline_title(handle, now, $0, $1) } ?? ""
      var point = [0.0, 0]
      if let page = document.page(at: Int(sim_pdf_outline_page(handle, now, &point))) {
        let place = PDFDestination(page: page, at: CGPoint(x: point[0].isNaN ? kPDFDestinationUnspecifiedValue : point[0], y: point[1].isNaN ? kPDFDestinationUnspecifiedValue : point[1]))
        child.destination = place; child.action = PDFActionGoTo(destination: place)
      }
      child.parent = self; children.append(child)
      child.fill(document, handle, now, depth + 1)
      next = sim_pdf_outline_next(handle, now)
    }
  }
}
