import Foundation

// Sampled instruments: SoundFont 2 (.sf2), Downloadable Sounds (.dls), the sampler's own presets (.aupreset) and plain sound files, all read into the same zones.

/// One recorded sound, one channel. Kept as Float, because zones are played at any pitch.
final class Wave: @unchecked Sendable {
  let samples: UnsafeMutablePointer<Float>, count: Int, rate: Double
  init(count: Int, rate: Double) { self.count = count; self.rate = rate; samples = .allocate(capacity: count + 1); samples.update(repeating: 0, count: count + 1) }
  deinit { samples.deallocate() }
}
/// How loud, or how high, a note is over time. In seconds; `decay` and `release` are for the whole way down, 96 decibels. `sustain` is a part of the whole.
struct Envelope { var delay = 0.0, attack = 0.0, hold = 0.0, decay = 0.0, sustain = 1.0, release = 0.0, keyToHold = 0.0, keyToDecay = 0.0 }
/// The notes that a recording is for, and how it sounds then.
struct Zone {
  enum Loop { case none, always, untilReleased }
  var wave: Wave, keys = 0...127, velocities = 0...127, start = 0, end: Int, loop = Loop.none, loopStart = 0, loopEnd = 0
  /// The note that the recording has by itself, and cents to add. `perKey` is the cents from one key to the next.
  var root = 60.0, cents = 0.0, perKey = 100.0
  /// Loudness of the left and the right side
  var left: Float = 1, right: Float = 1
  var loudness = Envelope(), other = Envelope()
  /// A low-pass filter at so many cents above 8.176 Hz, with its peak in decibels. At 13500 it is open.
  var filter = 13500.0, peak = 0.0, otherToFilter = 0.0, otherToPitch = 0.0
  var vibrato = (delay: 0.0, hertz: 8.176, cents: 0.0), tremolo = (delay: 0.0, hertz: 8.176, cents: 0.0, filter: 0.0, decibels: 0.0)
  var exclusive = 0, fixedKey: Int?, fixedVelocity: Int?
  /// Plain files get as loud as the velocity says, instruments by its square.
  var plain = false
  init(_ wave: Wave) { self.wave = wave; end = wave.count }
}
struct BankError: Error { let status: OSStatus; static let notFound = BankError(status: -43), unreadable = BankError(status: kAudioFileInvalidFileError), noPreset = BankError(status: kAudioUnitErr_InvalidPropertyValue) }

/// A file with many instruments. Recordings are read when an instrument that uses them is asked for.
class SoundBank: @unchecked Sendable {
  struct Preset { let name: String, bank: Int, program: Int }
  var presets: [Preset] { [] }
  func zones(_ index: Int) throws -> [Zone] { [] }
  /// Drums are in bank 128, whatever the file calls it.
  func index(bank: Int, program: Int) -> Int? { presets.firstIndex { $0.bank == bank && $0.program == program } }

  /// As the sampler counts: 121 is the most significant byte for melodies and 120 the one for drums. Banks with numbers of their own are looked for by either byte.
  func index(msb: Int, lsb: Int, program: Int) -> Int? {
    if msb == 120 { return index(bank: 128, program: program) ?? index(bank: 128, program: 0) }
    if msb == 121 { return index(bank: lsb, program: program) }
    return index(bank: msb << 7 | lsb, program: program) ?? index(bank: msb, program: program) ?? index(bank: lsb, program: program)
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [(path: String, date: Date?, bank: SoundBank)] = []
  /// Apps load several instruments of one file one after the other, so the last ones are kept.
  static func open(_ url: URL) throws -> SoundBank {
    let date = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    if let found = lock.withLock({ known.first { $0.path == url.path && $0.date == date }?.bank }) { return found }
    guard FileManager.default.fileExists(atPath: url.path) else { throw BankError.notFound }
    guard let data = try? Data(contentsOf: url, options: .alwaysMapped), data.count > 12 else { throw BankError.unreadable }
    let bank: SoundBank = switch (data.prefix(4).elementsEqual(Array("RIFF".utf8)), String(decoding: data[8..<12], as: UTF8.self)) {
    case (true, "sfbk"): try SoundFont(data)
    case (true, "DLS "): try DownloadableSounds(data)
    default: throw BankError.unreadable
    }
    lock.withLock { known.insert((url.path, date, bank), at: 0); if known.count > 2 { known.removeLast() } }; return bank
  }
}

/// Reads numbers out of a file. Beyond its end everything is zero, so a broken file gives silence.
struct Bytes {
  let data: Data
  func byte(_ at: Int) -> Int { at >= 0 && at < data.count ? Int(data[data.startIndex + at]) : 0 }
  func word(_ at: Int) -> Int { byte(at) | byte(at + 1) << 8 }
  func signed(_ at: Int) -> Int { Int(Int16(truncatingIfNeeded: word(at))) }
  func long(_ at: Int) -> Int { word(at) | word(at + 2) << 16 }
  func signedLong(_ at: Int) -> Int { Int(Int32(truncatingIfNeeded: long(at))) }
  func text(_ at: Int, _ count: Int) -> String { guard at >= 0, at < data.count else { return "" }; return String(decoding: data[(data.startIndex + at)..<(data.startIndex + min(at + count, data.count))].prefix { $0 != 0 }, as: UTF8.self).trimmingCharacters(in: .whitespaces) }
  /// The parts of a RIFF file between two places: a name, and where the contents are. A LIST goes by its kind.
  func parts(_ from: Int, _ to: Int) -> [(name: String, at: Int, count: Int)] {
    var found: [(name: String, at: Int, count: Int)] = [], at = from
    while at + 8 <= min(to, data.count) {
      var name = String(decoding: data[(data.startIndex + at)..<(data.startIndex + at + 4)], as: UTF8.self); let count = min(long(at + 4), data.count - at - 8)
      if name == "LIST", count >= 4 { name = String(decoding: data[(data.startIndex + at + 8)..<(data.startIndex + at + 12)], as: UTF8.self); found.append((name, at + 12, count - 4)) } else { found.append((name, at + 8, count)) }
      at += 8 + count + count % 2
    }
    return found
  }
}
func seconds(_ timecents: Int) -> Double { timecents <= -32768 ? 0 : pow(2, Double(min(timecents, 8000)) / 1200) }
func hertz(cents: Double) -> Double { 8.175798915643707 * pow(2, cents / 1200) }

// MARK: SoundFont 2

final class SoundFont: SoundBank, @unchecked Sendable {
  private let bytes: Bytes, samples: (at: Int, count: Int), tables: [String: (at: Int, count: Int)], list: [(preset: Preset, bag: Int, end: Int)], lock = NSLock()
  private final class Kept { weak var wave: Wave? }
  private var waves = [Int: Kept]()
  override var presets: [Preset] { list.map(\.preset) }
  init(_ data: Data) throws {
    bytes = Bytes(data: data); let all = bytes.parts(12, data.count)
    guard let sound = all.first(where: { $0.name == "sdta" }), let about = all.first(where: { $0.name == "pdta" }), let smpl = bytes.parts(sound.at, sound.at + sound.count).first(where: { $0.name == "smpl" }) else { throw BankError.unreadable }
    samples = (smpl.at, smpl.count / 2)
    var tables = [String: (at: Int, count: Int)](); for one in bytes.parts(about.at, about.at + about.count) where tables[one.name] == nil { tables[one.name] = (one.at, one.count) }; self.tables = tables
    guard let heads = tables["phdr"], ["pbag", "pgen", "inst", "ibag", "igen", "shdr"].allSatisfy({ tables[$0] != nil }), heads.count >= 76 else { throw BankError.unreadable }
    // The last entry only says where the one before ends.
    var found = [(preset: Preset, bag: Int, end: Int)]()
    for i in 0..<(heads.count / 38 - 1) { let at = heads.at + i * 38, preset = Preset(name: bytes.text(at, 20), bank: bytes.word(at + 22), program: bytes.word(at + 20)); found.append((preset, bytes.word(at + 24), bytes.word(at + 62))) }
    list = found.sorted { ($0.preset.bank, $0.preset.program) < ($1.preset.bank, $1.preset.program) }
  }
  /// What a zone sets: numbers by the kind of setting.
  private typealias Settings = [Int: Int]
  private static let ranges: Set = [43, 44], unscaled: Set = [0, 1, 2, 3, 4, 12, 45, 46, 47, 50, 54, 57, 58]
  /// All zones of a preset or an instrument. The first one may have no target: then it is for all others.
  private func settings(_ bags: String, _ generators: String, _ from: Int, _ to: Int, target: Int) -> [Settings] {
    let bags = tables[bags]!, generators = tables[generators]!; var common = Settings(), found = [Settings]()
    for (n, bag) in (from..<max(from, min(to, bags.count / 4 - 1))).enumerated() {
      var mine = Settings(); let first = bytes.word(bags.at + bag * 4), last = min(bytes.word(bags.at + bag * 4 + 4), generators.count / 4)
      for g in first..<max(first, last) { let kind = bytes.word(generators.at + g * 4); mine[kind] = Self.ranges.contains(kind) || kind == target ? bytes.word(generators.at + g * 4 + 2) : bytes.signed(generators.at + g * 4 + 2) }
      if mine[target] != nil { found.append(common.merging(mine) { $1 }) } else if n == 0 { common = mine }
    }
    return found
  }
  private static func overlap(_ a: Int?, _ b: Int?) -> ClosedRange<Int>? {
    let low = max((a ?? 0x7F00) & 255, (b ?? 0x7F00) & 255), high = min((a ?? 0x7F00) >> 8, (b ?? 0x7F00) >> 8); return low <= high ? low...high : nil
  }
  override func zones(_ index: Int) throws -> [Zone] {
    let (_, from, to) = list[index], instruments = tables["inst"]!; var made = [Zone]()
    for outer in settings("pbag", "pgen", from, to, target: 41) {
      let at = instruments.at + outer[41]! * 22; guard outer[41]! < instruments.count / 22 - 1 else { continue }
      for inner in settings("ibag", "igen", bytes.word(at + 20), bytes.word(at + 42), target: 53) {
        guard let keys = Self.overlap(outer[43], inner[43]), let velocities = Self.overlap(outer[44], inner[44]), var zone = zone(inner, outer) else { continue }
        zone.keys = keys; zone.velocities = velocities; made.append(zone)
      }
    }
    return made
  }
  private func zone(_ inner: Settings, _ outer: Settings) -> Zone? {
    /// An instrument's own number, and what the preset adds to it
    func get(_ kind: Int, _ normal: Int = 0) -> Int { (inner[kind] ?? normal) + (Self.unscaled.contains(kind) ? 0 : outer[kind] ?? 0) }
    let heads = tables["shdr"]!, number = inner[53]!; guard number < heads.count / 46 - 1 else { return nil }
    let head = heads.at + number * 46, start = bytes.long(head + 20), end = min(bytes.long(head + 24), samples.count), rate = bytes.long(head + 36), kind = bytes.word(head + 44)
    // Recordings in the computer's own memory, or packed with Vorbis, aren't part of the format that iOS reads.
    guard kind & 0x8010 == 0, end > start, start >= 0 else { return nil }
    let wave = lock.withLock { () -> Wave in
      if let known = waves[number]?.wave { return known }
      let new = Wave(count: end - start, rate: Double(rate > 0 ? rate : 44100)); let kept = Kept(); kept.wave = new; waves[number] = kept
      bytes.data.withUnsafeBytes { raw in let from = raw.baseAddress! + samples.at + start * 2; for i in 0..<new.count { new.samples[i] = Float(Int16(littleEndian: from.loadUnaligned(fromByteOffset: i * 2, as: Int16.self))) / 32768 } }
      return new
    }
    var zone = Zone(wave)
    zone.start = max(0, min(wave.count, get(0) + get(4) * 32768)); zone.end = max(zone.start, min(wave.count, wave.count + get(1) + get(12) * 32768))
    zone.loopStart = max(0, bytes.long(head + 28) - start + get(2) + get(45) * 32768); zone.loopEnd = min(wave.count, bytes.long(head + 32) - start + get(3) + get(50) * 32768)
    if zone.loopEnd > zone.loopStart + 1 { zone.loop = switch get(54) & 3 { case 1: .always; case 3: .untilReleased; default: .none } }
    let key = bytes.byte(head + 40), own = get(58, -1)
    zone.root = Double(own >= 0 && own < 128 ? own : key < 128 ? key : 60); zone.cents = Double(get(51) * 100 + get(52)) + Double(Int8(truncatingIfNeeded: bytes.byte(head + 41))); zone.perKey = Double(get(56, 100))
    // Real files are made for hardware that took this number as four tenths of a decibel's.
    let loud = pow(10, -Double(max(0, min(1440, get(48)))) * 0.4 / 200), side = (Double(max(-500, min(500, get(17)))) / 1000 + 0.5) * .pi / 2
    zone.left = Float(loud * cos(side)); zone.right = Float(loud * sin(side))
    zone.loudness = Envelope(delay: seconds(get(33, -12000)), attack: seconds(get(34, -12000)), hold: seconds(get(35, -12000)), decay: seconds(get(36, -12000)), sustain: pow(10, -Double(max(0, min(1440, get(37)))) / 200), release: seconds(get(38, -12000)), keyToHold: Double(get(39)), keyToDecay: Double(get(40)))
    zone.other = Envelope(delay: seconds(get(25, -12000)), attack: seconds(get(26, -12000)), hold: seconds(get(27, -12000)), decay: seconds(get(28, -12000)), sustain: 1 - Double(max(0, min(1000, get(29)))) / 1000, release: seconds(get(30, -12000)), keyToHold: Double(get(31)), keyToDecay: Double(get(32)))
    zone.filter = Double(max(1500, min(13500, get(8, 13500)))); zone.peak = Double(max(0, min(960, get(9)))) / 10; zone.otherToFilter = Double(get(11)); zone.otherToPitch = Double(get(7))
    zone.tremolo = (seconds(get(21, -12000)), hertz(cents: Double(get(22))), Double(get(5)), Double(get(10)), Double(get(13)) / 10); zone.vibrato = (seconds(get(23, -12000)), hertz(cents: Double(get(24))), Double(get(6)))
    zone.exclusive = get(57); let fixed = get(46, -1), hard = get(47, -1); if fixed >= 0, fixed < 128 { zone.fixedKey = fixed }; if hard > 0, hard < 128 { zone.fixedVelocity = hard }
    return zone
  }
}

// MARK: Downloadable Sounds

final class DownloadableSounds: SoundBank, @unchecked Sendable {
  private let bytes: Bytes, list: [(preset: Preset, at: Int, count: Int)], pool: [Int]
  override var presets: [Preset] { list.map(\.preset) }
  init(_ data: Data) throws {
    let bytes = Bytes(data: data), all = bytes.parts(12, data.count); self.bytes = bytes
    guard let instruments = all.first(where: { $0.name == "lins" }), let waves = all.first(where: { $0.name == "wvpl" }), let table = all.first(where: { $0.name == "ptbl" }) else { throw BankError.unreadable }
    let first = table.at + bytes.long(table.at); pool = (0..<max(0, min(bytes.long(table.at + 4), (table.count - 8) / 4))).map { waves.at + bytes.long(first + $0 * 4) }
    list = bytes.parts(instruments.at, instruments.at + instruments.count).filter { $0.name == "ins " }.compactMap { one in
      let inside = bytes.parts(one.at, one.at + one.count); guard let head = inside.first(where: { $0.name == "insh" }) else { return nil }
      let bank = bytes.long(head.at + 4), name = inside.first { $0.name == "INFO" }.flatMap { info in bytes.parts(info.at, info.at + info.count).first { $0.name == "INAM" } }
      return (Preset(name: name.map { bytes.text($0.at, $0.count) } ?? "", bank: bank >> 31 == 1 ? 128 : (bank >> 8 & 127 == 121 ? 0 : bank >> 8 & 127) << 7 | bank & 127, program: bytes.long(head.at + 8) & 127), one.at, one.count)
    }
  }
  private func wave(_ index: Int) -> (Wave, tuning: Int?)? {
    guard index < pool.count else { return nil }; let at = pool[index], inside = bytes.parts(at + 12, at + 8 + bytes.long(at + 4))
    guard let format = inside.first(where: { $0.name == "fmt " }), let data = inside.first(where: { $0.name == "data" }), bytes.word(format.at) == 1, case let bits = bytes.word(format.at + 14), bits == 8 || bits == 16 else { return nil }
    let step = max(1, bytes.word(format.at + 2)) * bits / 8, new = Wave(count: data.count / step, rate: Double(max(1, bytes.long(format.at + 4))))
    for i in 0..<new.count { new.samples[i] = bits == 16 ? Float(bytes.signed(data.at + i * step)) / 32768 : Float(bytes.byte(data.at + i * step) - 128) / 128 }
    return (new, inside.first { $0.name == "wsmp" }?.at)
  }
  override func zones(_ index: Int) throws -> [Zone] {
    let inside = bytes.parts(list[index].at, list[index].at + list[index].count); guard let regions = inside.first(where: { $0.name == "lrgn" }) else { return [] }
    var waves = [Int: (Wave, tuning: Int?)]()
    return bytes.parts(regions.at, regions.at + regions.count).compactMap { region in
      let parts = bytes.parts(region.at, region.at + region.count); guard region.name.hasPrefix("rgn"), let head = parts.first(where: { $0.name == "rgnh" }), let link = parts.first(where: { $0.name == "wlnk" }) else { return nil }
      let number = bytes.long(link.at + 8); guard let (wave, tuning) = waves[number] ?? wave(number) else { return nil }; waves[number] = (wave, tuning)
      var zone = Zone(wave); let low = bytes.word(head.at), high = bytes.word(head.at + 2), soft = bytes.word(head.at + 4), hard = bytes.word(head.at + 6)
      guard low <= high else { return nil }; zone.keys = low...high; if soft <= hard, hard > 0 { zone.velocities = soft...hard }; zone.exclusive = bytes.word(head.at + 10)
      var loud = 1.0, side = 0.0
      if let at = parts.first(where: { $0.name == "wsmp" })?.at ?? tuning {
        zone.root = Double(bytes.word(at + 4)); zone.cents = Double(bytes.signed(at + 6)); loud = pow(10, Double(bytes.signedLong(at + 8)) / 655360 / 20)
        if bytes.long(at + 16) > 0 { let loop = at + bytes.long(at); zone.loopStart = bytes.long(loop + 8); zone.loopEnd = min(wave.count, zone.loopStart + bytes.long(loop + 12)); if zone.loopEnd > zone.loopStart + 1 { zone.loop = bytes.long(loop + 4) == 1 ? .untilReleased : .always } }
      }
      zone.loudness = Envelope(sustain: 1, release: 0.01)
      // What a region doesn't say, the whole instrument may.
      for art in (inside + parts) where art.name == "lart" || art.name == "lar2" {
        for one in bytes.parts(art.at, art.at + art.count) where one.name == "art1" || one.name == "art2" {
          let first = one.at + bytes.long(one.at)
          for i in 0..<min(bytes.long(one.at + 4), one.count / 12) {
            let at = first + i * 12, source = bytes.word(at), control = bytes.word(at + 2), value = bytes.signedLong(at + 8); guard control == 0 else { continue }
            let time = value == Int(Int32.min) ? 0 : pow(2, Double(value) / 65536 / 1200)
            switch (source, bytes.word(at + 4)) {
            case (0, 0x206): zone.loudness.attack = time; case (0, 0x207): zone.loudness.decay = time; case (0, 0x209): zone.loudness.release = time; case (0, 0x20A): zone.loudness.sustain = pow(10, (max(0, min(1, Double(value) / 65536 / 1000)) - 1) * 96 / 20)
            case (0, 0x20B): zone.loudness.delay = time; case (0, 0x20C): zone.loudness.hold = time
            case (0, 4): side = max(-500, min(500, Double(value) / 65536)); case (0, 1): loud *= pow(10, Double(value) / 655360 / 20); case (0, 3): zone.cents += Double(value) / 65536
            default: break
            }
          }
        }
      }
      let angle = (side / 1000 + 0.5) * .pi / 2; zone.left = Float(loud * cos(angle)); zone.right = Float(loud * sin(angle)); return zone
    }
  }
}

// MARK: The sampler's own presets, and plain files

enum Instruments {
  /// Reads a sound file, one wave for each side.
  static func waves(_ url: URL) throws -> [Wave] {
    guard FileManager.default.fileExists(atPath: url.path) else { throw BankError.notFound }
    var file: ExtAudioFileRef?; let status = ExtAudioFileOpenURL(url as NSURL, &file); guard status == noErr, let file else { throw BankError(status: status) }; defer { ExtAudioFileDispose(file) }
    var about = AudioStreamBasicDescription(), size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size), length: Int64 = 0, eight: UInt32 = 8
    _ = ExtAudioFileGetProperty(file, kExtAudioFileProperty_FileDataFormat, &size, &about); let many = Int(max(1, min(2, about.mChannelsPerFrame)))
    var wanted = AudioStreamBasicDescription(mSampleRate: about.mSampleRate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: UInt32(4 * many), mFramesPerPacket: 1, mBytesPerFrame: UInt32(4 * many), mChannelsPerFrame: UInt32(many), mBitsPerChannel: 32, mReserved: 0)
    let set = ExtAudioFileSetProperty(file, kExtAudioFileProperty_ClientDataFormat, size, &wanted); guard set == noErr else { throw BankError(status: set) }
    _ = ExtAudioFileGetProperty(file, kExtAudioFileProperty_FileLengthFrames, &eight, &length); var all = [Float](); all.reserveCapacity(Int(max(0, length)) * many); var part = [Float](repeating: 0, count: 8192 * many)
    while true {
      var frames: UInt32 = 8192; let read = part.withUnsafeMutableBytes { raw in var list = AudioBufferList(mNumberBuffers: 1, mBuffers: AudioBuffer(mNumberChannels: UInt32(many), mDataByteSize: UInt32(raw.count), mData: raw.baseAddress)); return ExtAudioFileRead(file, &frames, &list) }
      guard read == noErr else { throw BankError(status: read) }; if frames == 0 { break }; all += part[0..<(Int(frames) * many)]
    }
    return (0..<many).map { side in let new = Wave(count: all.count / many, rate: about.mSampleRate); for i in 0..<new.count { new.samples[i] = all[i * many + side] }; return new }
  }
  /// One sound on both sides, or each side of a file on its own.
  static func zones(_ waves: [Wave]) -> [Zone] { waves.enumerated().map { side, wave in var zone = Zone(wave); zone.loudness.release = 0.44; zone.plain = true; if waves.count > 1 { zone.left = side == 0 ? 1 : 0; zone.right = side == 1 ? 1 : 0 }; return zone } }
  /// A file whose name ends with a note, such as "piano-C4", is that note. Others are middle C.
  static func root(_ url: URL) -> Int {
    let name = url.deletingPathExtension().lastPathComponent; guard let found = name.range(of: "[A-Ga-g][#b]?-?[0-9]$", options: .regularExpression) else { return 60 }
    let note = name[found].uppercased(), number = Int(note.drop { !$0.isNumber && $0 != "-" }) ?? 4
    return 12 * (number + 1) + ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][String(note.first!)]! + (note.contains("#") ? 1 : note.dropFirst().first == "B" ? -1 : 0)
  }
  /// Each file plays the notes next to its own.
  static func files(_ urls: [URL]) throws -> [Zone] {
    let all = try urls.map { (root: root($0), waves: try waves($0)) }, roots = Set(all.map(\.root)).sorted()
    return all.flatMap { one in
      let i = roots.firstIndex(of: one.root)!, low = i == 0 ? 0 : (roots[i - 1] + one.root) / 2 + 1, high = i == roots.count - 1 ? 127 : (one.root + roots[i + 1]) / 2
      return zones(one.waves).map { var zone = $0; zone.root = Double(one.root); zone.keys = min(low, 127)...max(min(low, 127), high); return zone }
    }
  }
  /// A preset names its recordings by paths on the machine where it was made. They are looked for beside the preset and in the app.
  private static func find(_ path: String, _ preset: URL?) -> URL? {
    let given = path.hasPrefix("file:") ? URL(string: path) ?? URL(fileURLWithPath: path) : URL(fileURLWithPath: path); if FileManager.default.fileExists(atPath: given.path) { return given }
    let name = given.lastPathComponent, places = [preset?.deletingLastPathComponent(), preset?.deletingLastPathComponent().deletingLastPathComponent(), Bundle.main.resourceURL].compactMap { $0 }, ends = given.pathComponents.suffix(3)
    for place in places { for count in stride(from: ends.count, to: 0, by: -1) { let url = ends.suffix(count).reduce(place) { $0.appendingPathComponent($1) }; if FileManager.default.fileExists(atPath: url.path) { return url } } }
    for place in places.reversed() { if let all = FileManager.default.enumerator(at: place, includingPropertiesForKeys: nil) { for case let url as URL in all where url.lastPathComponent == name { return url } } }
    return nil
  }
  static func preset(_ url: URL) throws -> [Zone] {
    guard let data = try? Data(contentsOf: url) else { throw BankError.notFound }; guard let all = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { throw BankError.unreadable }; return try preset(all, url)
  }
  static func preset(_ all: [String: Any], _ place: URL?) throws -> [Zone] {
    guard let instrument = all["Instrument"] as? [String: Any], let layers = instrument["Layers"] as? [[String: Any]] else { throw BankError.unreadable }
    let paths = all["file-references"] as? [String: String] ?? [:]; var read = [Int: [Wave]](), made = [Zone]()
    func number(_ from: [String: Any], _ name: String) -> Double? { (from[name] as? NSNumber)?.doubleValue }
    for layer in layers {
      var loudness = Envelope(release: 0.02)
      if let stages = (layer["Envelopes"] as? [[String: Any]])?.first?["Stages"] as? [[String: Any]] {
        for one in stages { let time = max(0, number(one, "time") ?? 0); switch Int(number(one, "stage") ?? -1) { case 0: loudness.delay = time; case 1: loudness.attack = time; case 2: loudness.hold = time; case 3: loudness.decay = time; case 4: loudness.sustain = max(0, min(1, number(one, "level") ?? 1)); case 5: loudness.release = time; default: break } }
        if loudness.sustain < 1 { loudness.decay *= 96 / min(96, -20 * log10(max(loudness.sustain, 1.6e-5))) }
      }
      let gain = number(layer, "gain") ?? 0, filter = layer["Filters"] as? [String: Any], low = Int(number(layer, "min key") ?? 0), high = Int(number(layer, "max key") ?? 127), soft = Int(number(layer, "min velocity") ?? 0), hard = Int(number(layer, "max velocity") ?? 127)
      for one in layer["Zones"] as? [[String: Any]] ?? [] where (one["enabled"] as? Bool) ?? true {
        guard let id = number(one, "waveform").map({ Int($0) }) else { continue }
        if read[id] == nil { guard let path = paths["Sample:\(id)"] else { continue }; guard let file = find(path, place) else { throw BankError.notFound }; read[id] = try waves(file) }
        let from = max(low, Int(number(one, "min key") ?? 0)), to = min(high, Int(number(one, "max key") ?? 127)), least = max(soft, Int(number(one, "min velocity") ?? 0)), most = min(hard, Int(number(one, "max velocity") ?? 127)); guard from <= to, least <= most else { continue }
        for var zone in zones(read[id]!) {
          zone.keys = from...to; zone.velocities = least...most; zone.root = number(one, "root key") ?? 60; zone.cents = number(one, "fine tuning") ?? 0; zone.loudness = loudness; zone.plain = false
          if one["pitch tracking"] as? Bool == false { zone.perKey = 0 }
          zone.start = max(0, min(zone.wave.count, Int(number(one, "waveform start") ?? 0)))
          if one["loop enabled"] as? Bool == true { zone.loopStart = Int(number(one, "loop start") ?? 0); zone.loopEnd = min(zone.wave.count, Int(number(one, "loop end") ?? Double(zone.wave.count))); if zone.loopEnd > zone.loopStart + 1 { zone.loop = .always } }
          let loud = Float(pow(10, (gain + (number(one, "gain") ?? 0)) / 20)), pan = Float(max(-100, min(100, number(one, "pan") ?? 0)) / 100); zone.left *= loud * min(1, 1 - pan); zone.right *= loud * min(1, 1 + pan)
          if let filter, filter["enabled"] as? Bool == true, let cut = number(filter, "cutoff") { zone.filter = max(1500, min(13500, 1200 * log2(max(cut, 20) / 8.1758))); zone.peak = max(0, number(filter, "resonance") ?? 0) }
          made.append(zone)
        }
      }
    }
    return made
  }
  /// Any file that loadInstrument takes. Of a bank, that is the first melodic instrument.
  static func any(_ url: URL) throws -> [Zone] {
    switch url.pathExtension.lowercased() {
    case "aupreset": return try preset(url)
    case "sf2", "dls": let bank = try SoundBank.open(url); guard !bank.presets.isEmpty else { throw BankError.noPreset }; return try bank.zones(bank.index(bank: 0, program: 0) ?? 0)
    default: return try files([url])
    }
  }
}

// MARK: What a bank holds

public func CopyNameFromSoundBank(_ url: CFURL, _ out: UnsafeMutablePointer<Unmanaged<CFString>?>) -> OSStatus {
  do { _ = try SoundBank.open(url as URL); out.pointee = .passRetained((url as URL).deletingPathExtension().lastPathComponent as NSString); return noErr } catch { return (error as? BankError)?.status ?? kAudio_ParamError }
}
public func CopyInstrumentInfoFromSoundBank(_ url: CFURL, _ out: UnsafeMutablePointer<Unmanaged<CFArray>?>) -> OSStatus {
  do {
    let all: [[String: Any]] = try SoundBank.open(url as URL).presets.map { [kInstrumentInfoKey_Name: $0.name, kInstrumentInfoKey_MSB: $0.bank == 128 ? 120 : 121, kInstrumentInfoKey_LSB: $0.bank == 128 ? 0 : $0.bank & 127, kInstrumentInfoKey_Program: $0.program] }
    out.pointee = .passRetained(all as NSArray); return noErr
  } catch { return (error as? BankError)?.status ?? kAudio_ParamError }
}

public let kMusicDeviceProperty_InstrumentCount: AudioUnitPropertyID = 1000, kMusicDeviceProperty_SoundBankData: AudioUnitPropertyID = 1008, kMusicDeviceProperty_SoundBankURL: AudioUnitPropertyID = 1100, kAUMIDISynthProperty_EnablePreload: AudioUnitPropertyID = 4119
public let kAUSamplerProperty_LoadPresetFromBank: AudioUnitPropertyID = 4100, kAUSamplerProperty_BankAndPreset: AudioUnitPropertyID = 4100, kAUSamplerProperty_LoadAudioFiles: AudioUnitPropertyID = 4101, kAUSamplerProperty_LoadInstrument: AudioUnitPropertyID = 4102
/// The fields are in C's order.
public struct AUSamplerBankPresetData: @unchecked Sendable {
  public var bankURL: Unmanaged<CFURL>, bankMSB: UInt8, bankLSB: UInt8, presetID: UInt8, reserved: UInt8
  public init(bankURL: Unmanaged<CFURL>, bankMSB: UInt8, bankLSB: UInt8, presetID: UInt8, reserved: UInt8) { self.bankURL = bankURL; self.bankMSB = bankMSB; self.bankLSB = bankLSB; self.presetID = presetID; self.reserved = reserved }
}
public struct AUSamplerInstrumentData: @unchecked Sendable {
  public var fileURL: Unmanaged<CFURL>, instrumentType: UInt8, bankMSB: UInt8, bankLSB: UInt8, presetID: UInt8
  public init(fileURL: Unmanaged<CFURL>, instrumentType: UInt8, bankMSB: UInt8, bankLSB: UInt8, presetID: UInt8) { self.fileURL = fileURL; self.instrumentType = instrumentType; self.bankMSB = bankMSB; self.bankLSB = bankLSB; self.presetID = presetID }
}
