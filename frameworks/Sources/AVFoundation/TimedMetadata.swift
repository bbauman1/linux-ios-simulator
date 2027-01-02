import CoreMedia
import Foundation

// Notes with times in a movie, such as the moment of a Live Photo's picture. They are a track of their own ("mebx" in QuickTime's file format).
// ffmpeg can't write one, so the track is added to the file that it made.

/// Boxes of a QuickTime or MPEG-4 file
private enum Box {
  static func number(_ v: UInt32) -> [UInt8] { [UInt8(v >> 24), UInt8(v >> 16 & 255), UInt8(v >> 8 & 255), UInt8(v & 255)] }
  static func make(_ type: String, _ parts: [UInt8]...) -> [UInt8] { let body = parts.flatMap { $0 }; return number(UInt32(body.count + 8)) + Array(type.utf8) + body }
  static func make(_ id: UInt32, _ body: [UInt8]) -> [UInt8] { number(UInt32(body.count + 8)) + number(id) + body }
  static func read(_ b: ArraySlice<UInt8>, _ at: Int) -> UInt32 { b[(b.startIndex + at)..<(b.startIndex + at + 4)].reduce(0) { $0 << 8 | UInt32($1) } }
  /// Type and contents of the boxes that follow each other here
  static func list(_ b: ArraySlice<UInt8>) -> [(type: UInt32, body: ArraySlice<UInt8>)] {
    var all: [(UInt32, ArraySlice<UInt8>)] = [], at = b.startIndex
    while b.endIndex - at >= 8 {
      let size = Int(read(b[at...], 0))
      guard size >= 8, size <= b.endIndex - at else { break }
      all.append((read(b[at...], 4), b[(at + 8)..<(at + size)])); at += size
    }
    return all
  }
  static func code(_ s: String) -> UInt32 { s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
  static func find(_ b: ArraySlice<UInt8>, _ path: String...) -> ArraySlice<UInt8>? { path.reduce(Optional(b)) { b, name in b.flatMap { b in list(b).first { $0.type == code(name) }?.body } } }
}

enum TimedNotes {
  /// The file format's numbers for the usual kinds of values. Others stand there by their names.
  private static let kinds: [(name: String, number: UInt32)] = [("raw-data", 0), ("UTF-8", 1), ("UTF-16", 2), ("float32", 23), ("float64", 24), ("int8", 65), ("int16", 66), ("int32", 67), ("int64", 74), ("uint8", 75), ("uint16", 76), ("uint32", 77), ("uint64", 78)]
  private static let prefix = "com.apple.metadata.datatype."
  private static func whole<T: FixedWidthInteger>(_ v: T) -> [UInt8] { withUnsafeBytes(of: v.bigEndian) { Array($0) } }
  private static func bytes(_ item: AVMetadataItem, _ kind: String) -> [UInt8] {
    if let n = item.numberValue {
      switch kind.dropFirst(prefix.count) {
      case "int8": return whole(n.int8Value); case "int16": return whole(n.int16Value); case "int32": return whole(n.int32Value); case "int64": return whole(n.int64Value)
      case "uint8": return whole(n.uint8Value); case "uint16": return whole(n.uint16Value); case "uint32": return whole(n.uint32Value); case "uint64": return whole(n.uint64Value)
      case "float32": return whole(n.floatValue.bitPattern); case "float64": return whole(n.doubleValue.bitPattern)
      default: return Array(n.stringValue.utf8)
      }
    }
    if let d = item.dataValue { return Array(d) }
    return Array((item.stringValue ?? "").utf8)
  }
  private static func value(_ b: ArraySlice<UInt8>, _ kind: String) -> any NSCopying & NSObjectProtocol {
    func whole<T: FixedWidthInteger>(_: T.Type) -> T { b.prefix(MemoryLayout<T>.size).reduce(0) { $0 << 8 | T(truncatingIfNeeded: $1) } }
    switch kind.dropFirst(prefix.count) {
    case "int8": return NSNumber(value: whole(Int8.self)); case "int16": return NSNumber(value: whole(Int16.self)); case "int32": return NSNumber(value: whole(Int32.self)); case "int64": return NSNumber(value: whole(Int64.self))
    case "uint8": return NSNumber(value: whole(UInt8.self)); case "uint16": return NSNumber(value: whole(UInt16.self)); case "uint32": return NSNumber(value: whole(UInt32.self)); case "uint64": return NSNumber(value: whole(UInt64.self))
    case "float32": return NSNumber(value: Float(bitPattern: whole(UInt32.self))); case "float64": return NSNumber(value: Double(bitPattern: whole(UInt64.self)))
    case "raw-data": return Data(b) as NSData
    default: return (String(bytes: b, encoding: .utf8) ?? "") as NSString
    }
  }

  /// Adds a track for each list of groups. Times count from `start`.
  static func add(_ tracks: [[AVTimedMetadataGroup]], to url: URL, from start: CMTime) throws {
    let file = try FileHandle(forUpdating: url); defer { try? file.close() }
    // Only the list of boxes and the movie's description are read, not its pictures.
    var at: UInt64 = 0, place: UInt64?, size = 0
    let end = try file.seekToEnd()
    while at + 8 <= end {
      try file.seek(toOffset: at)
      guard let d = try file.read(upToCount: 16), d.count >= 8 else { break }
      let head = Array(d)[...], short = UInt64(Box.read(head, 0)), long = short == 1 && d.count == 16 ? UInt64(Box.read(head, 8)) << 32 | UInt64(Box.read(head, 12)) : short == 0 ? end - at : short
      guard long >= 8 else { break }
      if Box.read(head, 4) == Box.code("moov") { place = at; size = Int(long) }
      at += long
    }
    guard let place, size > 8 else { throw AVError(.fileFormatNotRecognized) }
    try file.seek(toOffset: place)
    guard let old = try file.read(upToCount: size), old.count == size else { throw AVError(.fileFormatNotRecognized) }
    let movie = Array(old)[8...]
    guard let about = Box.find(movie, "mvhd") else { throw AVError(.fileFormatNotRecognized) }
    let scale = about.first == 1 ? Box.read(about, 20) : Box.read(about, 12)
    var next = Box.list(movie).filter { $0.type == Box.code("trak") }.compactMap { Box.find($0.body, "tkhd") }.map { Box.read($0, $0.first == 1 ? 20 : 12) }.max().map { $0 + 1 } ?? 1

    var samples: [UInt8] = [], added: [UInt8] = []
    let isLast = place + UInt64(size) == end, base = (isLast ? place : end) + 8
    for groups in tracks where !groups.isEmpty {
      var keys: [(id: String, kind: String)] = [], sizes: [UInt32] = [], lengths: [UInt32] = [], now = 0
      let first = samples.count, units = 60_000
      func put(_ b: [UInt8], _ length: Int) { samples += b; sizes.append(UInt32(b.count)); lengths.append(UInt32(length)); now += length }
      for g in groups.sorted(by: { $0.timeRange.start < $1.timeRange.start }) where g.timeRange.start.isNumeric {
        let begin = Int(((g.timeRange.start - start).seconds * Double(units)).rounded()), length = g.timeRange.duration.isNumeric ? Int((g.timeRange.duration.seconds * Double(units)).rounded()) : 1
        if begin > now { put([], begin - now) }  // nothing is said until then
        var b: [UInt8] = []
        for item in g.items {
          guard let id = item.identifier?.rawValue else { continue }
          let kind = item.dataType ?? (item.numberValue == nil ? prefix + "UTF-8" : prefix + "float64"), key = keys.firstIndex { $0 == (id, kind) } ?? { keys.append((id, kind)); return keys.count - 1 }()
          b += Box.make(UInt32(key + 1), bytes(item, kind))
        }
        put(b, max(1, begin + length - now))
      }
      let list = keys.enumerated().map { i, k -> [UInt8] in
        let space = k.id.prefix { $0 != "/" }, name = k.id.dropFirst(space.count + 1).removingPercentEncoding ?? String(k.id.dropFirst(space.count + 1))
        let number = kinds.first { prefix + $0.name == k.kind }?.number
        return Box.make(UInt32(i + 1), Box.make("keyd", Array((space + "    ").utf8.prefix(4)), Array(name.utf8)) + Box.make("dtyp", Box.number(number == nil ? 1 : 0), number.map(Box.number) ?? Array(k.kind.utf8)))
      }.flatMap { $0 }
      let total = Box.number(UInt32(now)), zero = [UInt8](repeating: 0, count: 4), same: [UInt8] = [0, 1, 0, 0] + [UInt8](repeating: 0, count: 12) + [0, 1, 0, 0] + [UInt8](repeating: 0, count: 12) + [0x40, 0, 0, 0]
      let runs = zip(lengths, lengths.indices).flatMap { l, _ in Box.number(1) + Box.number(l) }
      let table = Box.make("stbl", Box.make("stsd", zero, Box.number(1), Box.make("mebx", [0, 0, 0, 0, 0, 0, 0, 1], Box.make("keys", list))), Box.make("stts", zero, Box.number(UInt32(lengths.count)), runs),
        Box.make("stsc", zero, Box.number(1), Box.number(1), Box.number(UInt32(sizes.count)), Box.number(1)), Box.make("stsz", zero, zero, Box.number(UInt32(sizes.count)), sizes.flatMap(Box.number)),
        Box.make("co64", zero, Box.number(1), withUnsafeBytes(of: (base + UInt64(first)).bigEndian) { Array($0) }))
      let media = Box.make("mdia", Box.make("mdhd", zero, zero, zero, Box.number(UInt32(units)), total, [0x55, 0xC4, 0, 0]), Box.make("hdlr", zero, zero, Array("meta".utf8), zero, zero, zero, [0]),
        Box.make("minf", Box.make("nmhd", zero), Box.make("dinf", Box.make("dref", zero, Box.number(1), Box.make("url ", [0, 0, 0, 1]))), table))
      added += Box.make("trak", Box.make("tkhd", [0, 0, 0, 1], zero, zero, Box.number(next), zero, Box.number(UInt32(Double(now) / Double(units) * Double(scale))), zero, zero, zero, zero, same, zero, zero), media)
      next += 1
    }
    // The new description goes to the end, where ffmpeg puts it too. One at the front is left there as free room, because everything after it would move.
    if isLast { try file.truncate(atOffset: place) } else { try file.seek(toOffset: place + 4); try file.write(contentsOf: Data("free".utf8)) }
    try file.seekToEnd()
    let kept = Box.list(movie).flatMap { box in Box.make(box.type, box.type == Box.code("mvhd") ? Array(box.body.dropLast(4)) + Box.number(next) : Array(box.body)) }
    try file.write(contentsOf: Data(Box.number(UInt32(samples.count + 8)) + Array("mdat".utf8) + samples + Box.number(UInt32(kept.count + added.count + 8)) + Array("moov".utf8) + kept + added))
  }

  /// The groups of the track with this number. Times without notes are left out.
  static func read(_ url: URL, track number: Int) -> [AVTimedMetadataGroup] {
    guard let all = try? Data(contentsOf: url, options: .mappedIfSafe) else { return [] }
    var at = 0, movie: [UInt8]?
    while at + 8 <= all.count {
      let head = Array(all[at..<min(at + 16, all.count)])[...], short = Int(Box.read(head, 0)), long = short == 1 && head.count == 16 ? Int(Box.read(head, 8)) << 32 | Int(Box.read(head, 12)) : short == 0 ? all.count - at : short
      guard long >= 8, long <= all.count - at else { break }
      if Box.read(head, 4) == Box.code("moov") { movie = Array(all[(at + 8)..<(at + long)]) }
      at += long
    }
    guard let movie else { return [] }
    let tracks = Box.list(movie[...]).filter { $0.type == Box.code("trak") }
    guard tracks.indices.contains(number), let media = Box.find(tracks[number].body, "mdia"), let about = Box.find(media, "mdhd"), let table = Box.find(media, "minf", "stbl"),
          let kind = Box.find(table, "stsd"), kind.count > 8, let entry = Box.list(kind.dropFirst(8)).first, entry.type == Box.code("mebx"), entry.body.count > 8, let list = Box.find(entry.body.dropFirst(8), "keys"),
          let times = Box.find(table, "stts"), let chunks = Box.find(table, "stsc"), let sizes = Box.find(table, "stsz"), sizes.count >= 12, times.count >= 8, chunks.count >= 8 else { return [] }
    let keys: [UInt32: (id: String, kind: String)] = Dictionary(Box.list(list).compactMap { key in
      guard let name = Box.find(key.body, "keyd"), name.count > 4, let type = Box.find(key.body, "dtyp"), type.count >= 8 else { return nil }
      let kind = Box.read(type, 0) == 0 ? prefix + (kinds.first { $0.number == Box.read(type, 4) }?.name ?? "raw-data") : String(decoding: type.dropFirst(4), as: UTF8.self)
      return (key.type, (String(decoding: name.prefix(4), as: UTF8.self) + "/" + String(decoding: name.dropFirst(4), as: UTF8.self), kind))
    }, uniquingKeysWith: { a, _ in a })
    let scale = CMTimeScale(bitPattern: about.first == 1 ? Box.read(about, 20) : Box.read(about, 12))
    func rows(_ b: ArraySlice<UInt8>, _ width: Int) -> [[Int]] { let n = min(Int(Box.read(b, 4)), (b.count - 8) / (4 * width)); return (0..<n).map { i in (0..<width).map { Int(Box.read(b, 8 + 4 * (i * width + $0))) } } }
    var places: [Int] = []
    if let b = Box.find(table, "stco"), b.count >= 8 { places = rows(b, 1).map { $0[0] } } else if let b = Box.find(table, "co64"), b.count >= 8 { places = rows(b, 2).map { $0[0] << 32 | $0[1] } }
    let count = Int(Box.read(sizes, 8)), one = Int(Box.read(sizes, 4))
    guard scale > 0, count >= 0, one > 0 || count <= (sizes.count - 12) / 4 else { return [] }
    let runs = rows(chunks, 3)
    var groups: [AVTimedMetadataGroup] = [], sample = 0, now = 0, lengths = rows(times, 2).makeIterator(), run = lengths.next()
    for (c, place) in places.enumerated() {
      guard let each = runs.last(where: { $0[0] <= c + 1 })?[1] else { break }
      var at = place
      for _ in 0..<each where sample < count {
        let size = one > 0 ? one : Int(Box.read(sizes, 12 + 4 * sample)), length = run?[1] ?? 0
        if size >= 8, at >= 0, at + size <= all.count {
          let items = Box.list(Array(all[at..<(at + size)])[...]).compactMap { box -> AVMetadataItem? in
            guard let key = keys[box.type] else { return nil }
            let m = AVMutableMetadataItem(); m.identifier = AVMetadataIdentifier(rawValue: key.id); m.dataType = key.kind; m.value = value(box.body, key.kind); return m
          }
          groups.append(AVTimedMetadataGroup(items: items, timeRange: CMTimeRange(start: CMTime(value: Int64(now), timescale: scale), duration: CMTime(value: Int64(length), timescale: scale))))
        }
        at += size; now += length; sample += 1
        if let r = run { run = r[0] > 1 ? [r[0] - 1, r[1]] : lengths.next() }
      }
    }
    return groups
  }
}

open class AVAssetWriterInputMetadataAdaptor: NSObject, @unchecked Sendable {
  public let assetWriterInput: AVAssetWriterInput
  public init(assetWriterInput input: AVAssetWriterInput) { assetWriterInput = input }
  @discardableResult open func append(_ timedMetadataGroup: AVTimedMetadataGroup) -> Bool { assetWriterInput.append(timedMetadataGroup) }
}
open class AVAssetReaderOutputMetadataAdaptor: NSObject, @unchecked Sendable {
  public let assetReaderTrackOutput: AVAssetReaderTrackOutput
  public init(assetReaderTrackOutput output: AVAssetReaderTrackOutput) { assetReaderTrackOutput = output }
  /// One after the other, and nil after the last
  open func nextTimedMetadataGroup() -> AVTimedMetadataGroup? { assetReaderTrackOutput.nextNotes() }
}
