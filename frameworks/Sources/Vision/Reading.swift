import CoreGraphics
import Foundation

// Reading text. Apple's request uses a trained model that exists only on its devices; this one uses Tesseract, if it is installed
// (on Ubuntu: apt-get install tesseract-ocr, and tesseract-ocr-deu and so on for more languages). It is good with printed text and screens,
// weak with handwriting and with text in photos. Without it the request ends without results, as before.

/// One line of text, with the place of every character in pixels of the picture that was read
struct _Line {
  var text = "", confidence: Float = 0, box = CGRect.zero
  var places: [CGRect] = []  // one for each Character of `text`, y downwards
}

final class _Reader: @unchecked Sendable {
  private typealias Handle = UnsafeMutableRawPointer
  private typealias Text = UnsafeMutablePointer<CChar>
  private typealias Number = UnsafeMutablePointer<Int32>
  private let create: @convention(c) () -> Handle?, start: @convention(c) (Handle, UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> Int32
  private let setImage: @convention(c) (Handle, UnsafePointer<UInt8>, Int32, Int32, Int32, Int32) -> Void, setResolution: @convention(c) (Handle, Int32) -> Void
  private let setMode: @convention(c) (Handle, Int32) -> Void, setVariable: @convention(c) (Handle, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Int32
  private let recognize: @convention(c) (Handle, Handle?) -> Int32, clear: @convention(c) (Handle) -> Void, delete: @convention(c) (Handle) -> Void
  private let iterator: @convention(c) (Handle) -> Handle?, page: @convention(c) (Handle) -> Handle?, next: @convention(c) (Handle, Int32) -> Int32, deleteIterator: @convention(c) (Handle) -> Void
  private let begins: @convention(c) (Handle, Int32) -> Int32, place: @convention(c) (Handle, Int32, Number, Number, Number, Number) -> Int32
  private let read: @convention(c) (Handle, Int32) -> Text?, sure: @convention(c) (Handle, Int32) -> Float, free: @convention(c) (Text) -> Void
  private let list: @convention(c) (Handle) -> UnsafeMutablePointer<Text?>?, freeList: @convention(c) (UnsafeMutablePointer<Text?>) -> Void

  /// Nil if Tesseract or its English data is not installed
  static let shared = _Reader()
  private static let threads: (get: @convention(c) () -> Int32, set: @convention(c) (Int32) -> Void)? = {
    guard let l = dlopen("libgomp.so.1", RTLD_NOW), let get = dlsym(l, "omp_get_max_threads"), let set = dlsym(l, "omp_set_num_threads") else { return nil }
    return (unsafeBitCast(get, to: (@convention(c) () -> Int32).self), unsafeBitCast(set, to: (@convention(c) (Int32) -> Void).self))
  }()
  private let lock = NSLock()
  private var engine: (language: String, handle: Handle)?
  private(set) var installed: Set<String> = []

  private init?() {
    guard let library = dlopen("libtesseract.so.5", RTLD_NOW | RTLD_LOCAL) ?? dlopen("libtesseract.so.4", RTLD_NOW | RTLD_LOCAL) else { return nil }
    var complete = true
    func f<T>(_ name: String, _ type: T.Type = T.self) -> T? {
      guard let p = dlsym(library, "Tess" + name) else { complete = false; return nil }
      return unsafeBitCast(p, to: type)
    }
    guard let create = f("BaseAPICreate", (@convention(c) () -> Handle?).self), let start = f("BaseAPIInit3", (@convention(c) (Handle, UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> Int32).self),
      let setImage = f("BaseAPISetImage", (@convention(c) (Handle, UnsafePointer<UInt8>, Int32, Int32, Int32, Int32) -> Void).self), let setResolution = f("BaseAPISetSourceResolution", (@convention(c) (Handle, Int32) -> Void).self),
      let setMode = f("BaseAPISetPageSegMode", (@convention(c) (Handle, Int32) -> Void).self), let setVariable = f("BaseAPISetVariable", (@convention(c) (Handle, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Int32).self),
      let recognize = f("BaseAPIRecognize", (@convention(c) (Handle, Handle?) -> Int32).self), let clear = f("BaseAPIClear", (@convention(c) (Handle) -> Void).self), let delete = f("BaseAPIDelete", (@convention(c) (Handle) -> Void).self),
      let iterator = f("BaseAPIGetIterator", (@convention(c) (Handle) -> Handle?).self), let page = f("ResultIteratorGetPageIterator", (@convention(c) (Handle) -> Handle?).self),
      let next = f("ResultIteratorNext", (@convention(c) (Handle, Int32) -> Int32).self), let deleteIterator = f("ResultIteratorDelete", (@convention(c) (Handle) -> Void).self),
      let begins = f("PageIteratorIsAtBeginningOf", (@convention(c) (Handle, Int32) -> Int32).self), let place = f("PageIteratorBoundingBox", (@convention(c) (Handle, Int32, Number, Number, Number, Number) -> Int32).self),
      let read = f("ResultIteratorGetUTF8Text", (@convention(c) (Handle, Int32) -> Text?).self), let sure = f("ResultIteratorConfidence", (@convention(c) (Handle, Int32) -> Float).self), let free = f("DeleteText", (@convention(c) (Text) -> Void).self),
      let list = f("BaseAPIGetAvailableLanguagesAsVector", (@convention(c) (Handle) -> UnsafeMutablePointer<Text?>?).self), let freeList = f("DeleteTextArray", (@convention(c) (UnsafeMutablePointer<Text?>) -> Void).self), complete
    else { return nil }
    (self.create, self.start, self.setImage, self.setResolution, self.setMode, self.setVariable, self.recognize, self.clear, self.delete) = (create, start, setImage, setResolution, setMode, setVariable, recognize, clear, delete)
    (self.iterator, self.page, self.next, self.deleteIterator, self.begins, self.place, self.read, self.sure, self.free, self.list, self.freeList) = (iterator, page, next, deleteIterator, begins, place, read, sure, free, list, freeList)
    guard let handle = open("eng") else { return nil }
    engine = ("eng", handle)
    if let names = list(handle) { var i = 0; while let name = names[i] { installed.insert(String(cString: name)); i += 1 }; freeList(names) }
  }
  private func open(_ language: String) -> Handle? {
    guard let handle = create() else { return nil }
    guard start(handle, nil, language) == 0 else { delete(handle); return nil }
    _ = setVariable(handle, "debug_file", "/dev/null"); return handle
  }

  /// Apple's names of languages, with Tesseract's
  private static let names: [(String, String)] = [
    ("en-US", "eng"), ("fr-FR", "fra"), ("it-IT", "ita"), ("de-DE", "deu"), ("es-ES", "spa"), ("pt-BR", "por"), ("zh-Hans", "chi_sim"), ("zh-Hant", "chi_tra"), ("ko-KR", "kor"), ("ja-JP", "jpn"),
    ("ru-RU", "rus"), ("uk-UA", "ukr"), ("th-TH", "tha"), ("vi-VT", "vie"), ("ar-SA", "ara"), ("tr-TR", "tur"), ("id-ID", "ind"), ("cs-CZ", "ces"), ("da-DK", "dan"), ("nl-NL", "nld"), ("no-NO", "nor"), ("ms-MY", "msa"), ("pl-PL", "pol"), ("ro-RO", "ron"), ("sv-SE", "swe"),
  ]
  var languages: [String] { Self.names.filter { installed.contains($0.1) }.map(\.0) }
  private func data(for language: String) -> String? {
    let l = language.lowercased().replacingOccurrences(of: "_", with: "-")
    if l.hasPrefix("zh") { let old = l.contains("hant") || l.hasSuffix("-tw") || l.hasSuffix("-hk"); return old ? "chi_tra" : "chi_sim" }
    return Self.names.first { $0.0.lowercased().prefix { $0 != "-" } == l.prefix { $0 != "-" } }?.1
  }

  /// Words that stand close together, as one line. Columns next to each other become lines of their own, and what is read into small
  /// pictures at the ends of a line (doubtful words without a neighbor that is sure) is left out.
  private func join(_ words: [_Line]) -> [_Line] {
    var groups: [[_Line]] = []
    for w in words where !w.box.isNull && w.places.count == w.text.count {
      if let last = groups.last?.last, w.box.minX - last.box.maxX < 1.4 * max(w.box.height, last.box.height) { groups[groups.count - 1].append(w) } else { groups.append([w]) }
    }
    return groups.compactMap { group in
      var g = group[...]
      while let w = g.first, w.confidence < 0.5 { g.removeFirst() }
      while let w = g.last, w.confidence < 0.5 { g.removeLast() }
      guard var line = g.first else { return nil }
      for w in g.dropFirst() {
        let before = line.places.last!
        line.text += " "; line.places.append(CGRect(x: before.maxX, y: before.minY, width: max(0, w.box.minX - before.maxX), height: before.height))
        line.text += w.text; line.places += w.places; line.box = line.box.union(w.box)
      }
      line.confidence = g.map(\.confidence).reduce(0, +) / Float(g.count)
      return line.places.count == line.text.count && line.text.contains { $0.isLetter || $0.isNumber } ? line : nil
    }
  }

  func lines(_ p: _Plane, languages wanted: [String]) -> [_Line] {
    // Letters should be about 30 pixels high, so a small picture is read at twice its size
    let twice = max(p.width, p.height) <= 1600, w = twice ? p.width * 2 : p.width, h = twice ? p.height * 2 : p.height, size: CGFloat = twice ? 2 : 1
    var bytes = [UInt8](repeating: 0, count: w * h)
    for y in 0..<h {
      for x in 0..<w {
        var v = p[min(x, p.width - 1), min(y, p.height - 1)]
        if twice {
          let fx = max(0, (Float(x) - 0.5) / 2), fy = max(0, (Float(y) - 0.5) / 2), x0 = Int(fx), y0 = Int(fy), x1 = min(x0 + 1, p.width - 1), y1 = min(y0 + 1, p.height - 1), a = fx - Float(x0), b = fy - Float(y0)
          v = (p[x0, y0] * (1 - a) + p[x1, y0] * a) * (1 - b) + (p[x0, y1] * (1 - a) + p[x1, y1] * a) * b
        }
        bytes[y * w + x] = UInt8(max(0, min(255, v * 255)))
      }
    }
    return lock.withLock {
      var codes: [String] = []; for l in wanted { if let c = data(for: l), installed.contains(c), !codes.contains(c) { codes.append(c) } }
      let language = codes.isEmpty ? "eng" : codes.joined(separator: "+")
      if engine?.language != language { if let old = engine { delete(old.handle) }; engine = open(language).map { (language, $0) } }
      guard let handle = engine?.handle else { return [] }
      func pass(_ mode: Int32) -> [_Line] {
        setMode(handle, mode)
        bytes.withUnsafeBufferPointer { setImage(handle, $0.baseAddress!, Int32(w), Int32(h), 1, Int32(w)) }
        setResolution(handle, 200)
        // Its threads wait for each other in busy loops, which takes many times longer whenever the machine has other work
        let threads = Self.threads, before = threads?.get(); threads?.set(1); defer { if let before { threads?.set(before) } }
        guard recognize(handle, nil) == 0, let it = iterator(handle), let at = page(it) else { return [] }
        defer { deleteIterator(it) }
        var all: [[_Line]] = []  // the words of every line
        func box(_ level: Int32) -> CGRect {
          var l: Int32 = 0, t: Int32 = 0, r: Int32 = 0, b: Int32 = 0
          return place(at, level, &l, &t, &r, &b) != 0 ? CGRect(x: CGFloat(l) / size, y: CGFloat(t) / size, width: CGFloat(r - l) / size, height: CGFloat(b - t) / size) : .null
        }
        repeat {
          guard let raw = read(it, 4) else { continue }
          let symbol = String(cString: raw); free(raw); guard !symbol.isEmpty else { continue }
          if begins(at, 2) != 0 || all.isEmpty { all.append([]) }
          let line = all.count - 1
          if begins(at, 3) != 0 || all[line].isEmpty { all[line].append(_Line(confidence: sure(it, 3) / 100, box: box(3))) }
          let word = all[line].count - 1, count = all[line][word].text.count, here = box(4); all[line][word].text += symbol
          for _ in count..<max(count, all[line][word].text.count) { all[line][word].places.append(here) }  // a ligature is one place for two letters
        } while next(it, 4) != 0
        clear(handle)
        return all.flatMap(join)
      }
      let first = pass(3)  // as a page
      return first.isEmpty ? pass(11) : first  // or as words here and there
    }
  }
}

open class VNRecognizedText: NSObject, NSCopying, VNRequestRevisionProviding, @unchecked Sendable {
  open private(set) var string: String, confidence: VNConfidence
  open var requestRevision: Int { 3 }
  private let places: [CGRect]  // of every character, as Vision gives them (from 0 to 1, y upwards)
  init(_ string: String, _ confidence: VNConfidence, _ places: [CGRect]) { self.string = string; self.confidence = confidence; self.places = places; super.init() }
  open func boundingBox(for range: Range<String.Index>) throws -> VNRectangleObservation? {
    guard range.lowerBound >= string.startIndex, range.upperBound <= string.endIndex else { throw _error(.outOfBoundsError, "The range is outside of the text") }
    let from = string.distance(from: string.startIndex, to: range.lowerBound), to = string.distance(from: string.startIndex, to: range.upperBound)
    guard from < to, to <= places.count else { return nil }
    return VNRectangleObservation(_box: places[from..<to].reduce(CGRect.null) { $0.union($1) }, confidence)
  }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class VNRecognizedTextObservation: VNRectangleObservation, @unchecked Sendable {
  private var texts: [VNRecognizedText] = []
  init(_ text: VNRecognizedText, _ box: CGRect) { texts = [text]; super.init(_box: box, text.confidence) }
  open func topCandidates(_ maxCandidateCount: Int) -> [VNRecognizedText] { Array(texts.prefix(max(0, maxCandidateCount))) }
}

open class VNRecognizeTextRequest: VNImageBasedRequest, VNRequestProgressProviding, @unchecked Sendable {
  open override class var supportedRevisions: IndexSet { [1, 2, 3] }
  open var recognitionLanguages = ["en-US"], customWords: [String] = [], recognitionLevel = VNRequestTextRecognitionLevel.accurate, usesLanguageCorrection = true, automaticallyDetectsLanguage = false, minimumTextHeight: Float = 0
  open var progressHandler: VNRequestProgressHandler = { _, _, _ in }; open var indeterminate: Bool { true }
  static var languages: [String] { _Reader.shared?.languages ?? ["en-US"] }
  open func supportedRecognitionLanguages() throws -> [String] { Self.languages }
  open class func supportedRecognitionLanguages(for level: VNRequestTextRecognitionLevel, revision: Int) throws -> [String] { languages }
  override func work(_ picture: _Picture, _ region: CGRect, _ moment: _Moment) -> [VNObservation]? {
    guard let reader = _Reader.shared else { return nil }
    let p = picture.gray(region, longest: 3200), w = CGFloat(p.width), h = CGFloat(p.height)
    func box(_ b: CGRect) -> CGRect { _whole(CGRect(x: b.minX / w, y: 1 - b.maxY / h, width: b.width / w, height: b.height / h), region) }
    return reader.lines(p, languages: automaticallyDetectsLanguage ? recognitionLanguages + reader.languages : recognitionLanguages)
      .filter { Float($0.box.height / h) >= minimumTextHeight }
      .map { VNRecognizedTextObservation(VNRecognizedText($0.text, $0.confidence, $0.places.map(box)), box($0.box)) }
  }
}
extension VNRecognizeTextRequest { public var results: [VNRecognizedTextObservation]? { found as? [VNRecognizedTextObservation] } }
