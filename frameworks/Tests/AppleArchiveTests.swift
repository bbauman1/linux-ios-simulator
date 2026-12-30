import AppleArchive
import Foundation
import System

final class Memory: ArchiveByteStreamProtocol {
  var bytes: [UInt8] = [], at = 0
  func write(from b: UnsafeRawBufferPointer) throws -> Int { let n = min(b.count, 777); bytes += b[..<n]; return n }  // never everything at once
  func read(into b: UnsafeMutableRawBufferPointer) throws -> Int { let n = min(b.count, bytes.count - at, 555); b.copyBytes(from: bytes[at..<at + n]); at += n; return n }
}
func shell(_ s: String) -> String { let p = Process(), out = Pipe(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", s]; p.standardOutput = out; try! p.run(); let d = out.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit(); return String(decoding: d, as: UTF8.self) }
func fails(_ work: () throws -> Void) -> Bool { do { try work(); return false } catch { return true } }

@main struct Main {
  static let keys = ArchiveHeader.FieldKeySet("TYP,PAT,LNK,DEV,DAT,UID,GID,MOD,FLG,MTM,BTM,CTM")!
  static func pack(_ folder: String, _ kind: ArchiveCompression, block: Int = 1 << 20, _ keys: ArchiveHeader.FieldKeySet = keys, _ filter: ArchiveHeader.EntryFilter? = nil) throws -> Memory {
    let memory = Memory(), file = ArchiveByteStream.customStream(instance: memory)!, small = ArchiveByteStream.compressionStream(using: kind, writingTo: file, blockSize: block)!, encoder = ArchiveStream.encodeStream(writingTo: small)!
    try encoder.writeDirectoryContents(archiveFrom: FilePath(folder), keySet: keys, selectUsing: filter); try encoder.close(); try small.close(); try file.close(); return memory
  }
  static func unpack(_ memory: Memory, _ folder: String, _ filter: ArchiveHeader.EntryFilter? = nil) throws -> Int {
    memory.at = 0; try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    return try ArchiveByteStream.withDecompressionStream(readingFrom: .customStream(instance: memory)!) { bytes in try ArchiveStream.withDecodeStream(readingFrom: bytes) { decoder in try ArchiveStream.withExtractStream(extractingTo: FilePath(folder), flags: .ignoreOperationNotPermitted) { try ArchiveStream.process(readingFrom: decoder, writingTo: $0, selectUsing: filter) } } }
  }
  static func main() throws {
    let base = NSTemporaryDirectory() + "/aa-\(getpid())", src = base + "/src"; defer { try? FileManager.default.removeItem(atPath: base) }
    _ = shell("mkdir -p \(src)/a/b \(src)/empty; cd \(src); echo hello > a/one.txt; seq 1 60000 > a/b/numbers; : > nothing; ln -s a/one.txt link; chmod 640 a/one.txt; chmod 500 a/b; touch -d '2020-02-03 04:05:06.7' a/one.txt; touch -d '2019-01-01' a; head -c 200000 /dev/urandom > noise; printf x > 'é ü'")
    func list(_ folder: String) -> String { shell("cd \(folder); find . | sort | while read f; do stat -c '%n %F %a %y' \"$f\"; done; find . -type f | sort | xargs -d '\\n' sha256sum; readlink link") }
    let before = list(src); check(before.contains("numbers"), "made")
    for kind in [ArchiveCompression.lzfse, .lz4, .lzma, .zlib, .none] {
      let packed = try pack(src, kind, block: 100_000), to = base + "/\(kind)".filter { $0.isLetter || $0 == "/" || $0 == "-" || $0.isNumber }
      check(try unpack(packed, to) > 500_000, "bytes"); let after = list(to); check(after == before, "\(kind): \(before)\n\(after)"); check(kind == .none || packed.bytes.count < 450_000, "smaller: \(packed.bytes.count)")
    }
    check(ArchiveByteStream.compressionStream(using: .lzbitmap, writingTo: .temporaryFileStream()!) == nil, "LZBITMAP")
    // The bytes themselves
    let header = ArchiveHeader(); header.append(.uint(key: .init("TYP"), value: UInt64(ArchiveHeader.EntryType.regularFile.rawValue))); header.append(.string(key: .init("PAT"), value: "hi")); header.append(.uint(key: .init("MOD"), value: 0o644)); header.append(.timespec(key: .init("MTM"), value: timespec(tv_sec: 1, tv_nsec: 2))); header.append(.blob(key: .init("DAT"), size: 3))
    same(header.withAAEncodedData { Data($0).hex }, "41413031" + "2f00" + "54595031" + "46" + "50415450" + "0200" + "6869" + "4d4f4432" + "a401" + "4d544d54" + "0100000000000000" + "02000000" + "44415441" + "0300", "header")
    let again = header.withAAEncodedData { ArchiveHeader(withAAEncodedData: $0) }; same(again?.description, header.description, "read"); same(again?.entryType, .regularFile, "type"); same(again?.entryPath, "hi", "path")
    check([UInt8](repeating: 65, count: 40).withUnsafeBufferPointer { ArchiveHeader(withAAEncodedData: $0) } == nil, "not a header")
    // One string, as in Apple's article
    let text = "Hello, archive", memory = Memory()
    try ArchiveByteStream.withCompressionStream(using: .lzfse, writingTo: .customStream(instance: memory)!) { bytes in try ArchiveStream.withEncodeStream(writingTo: bytes) { s in
      let h = ArchiveHeader(); h.append(.string(key: .init("PAT"), value: "text")); h.append(.uint(key: .init("TYP"), value: UInt64(ArchiveHeader.EntryType.regularFile.rawValue))); h.append(.blob(key: .init("DAT"), size: UInt64(text.utf8.count))); try s.writeHeader(h)
      check(fails { try s.writeHeader(h) }, "the data has to come first"); var copy = text; try copy.withUTF8 { try s.writeBlob(key: .init("DAT"), from: UnsafeRawBufferPointer($0)) } } }
    same(String(decoding: memory.bytes.prefix(4), as: UTF8.self), "pbze", "magic")
    try ArchiveByteStream.withDecompressionStream(readingFrom: .customStream(instance: memory)!) { bytes in try ArchiveStream.withDecodeStream(readingFrom: bytes) { s in
      let h = try s.readHeader()!; guard case .blob(_, let size, _)? = h.field(forKey: .init("DAT")) else { return check(false, "DAT") }; var room = [UInt8](repeating: 0, count: Int(size)); try room.withUnsafeMutableBytes { try s.readBlob(key: .init("DAT"), into: $0) }; same(String(decoding: room, as: UTF8.self), text, "string"); check(try s.readHeader() == nil, "end") } }
    // Choosing entries
    let some = try pack(src, .lzfse) { message, path, _ in message == .searchExclude && path.string.hasSuffix("numbers") ? .skip : message == .searchPruneDirectory && path.string == "empty" ? .skip : .ok }
    _ = try unpack(some, base + "/some") { message, path, _ in message == .processExclude && path.string == "noise" ? .skip : .ok }
    let names = shell("cd \(base)/some; find . -type f | sort | tr '\\n' ' '"); same(names, "./a/one.txt ./nothing ./é ü ", "chosen")
    check(fails { _ = try pack(src, .lzfse) { _, _, _ in .cancel } }, "cancelled")
    // Digests, against the system's own tools
    let h = ArchiveHeader(keySet: .init("cks,sh1,sh2,siz")!, directory: FilePath(src), path: "a/b/numbers")!
    func hash(_ k: String) -> String { if case .hash(_, _, let v)? = h.field(forKey: .init(k)) { Data(v).hex } else { "" } }
    same(hash("SH1"), String(shell("sha1sum \(src)/a/b/numbers").prefix(40)), "SHA-1"); same(hash("SH2"), String(shell("sha256sum \(src)/a/b/numbers").prefix(64)), "SHA-256")
    let sum = UInt32(shell("cksum \(src)/a/b/numbers").split(separator: " ")[0])!; same(hash("CKS"), withUnsafeBytes(of: sum.littleEndian) { Data($0).hex }, "cksum")
    // Any place, and more at the end
    try ArchiveByteStream.withTemporaryFileStream { file in
      let numbers = [UInt8]((0..<300_000).map { UInt8(truncatingIfNeeded: $0 / 3) }); func write(_ s: ArchiveByteStream, _ b: ArraySlice<UInt8>) throws { try b.withUnsafeBytes { _ = try s.write(from: $0) } }
      try ArchiveByteStream.withCompressionStream(using: .lz4, writingTo: file, blockSize: 7000) { try write($0, numbers[..<100_000]) }
      try ArchiveByteStream.withCompressionStream(appendingTo: file) { try write($0, numbers[100_000...]) }
      try ArchiveByteStream.withRandomAccessDecompressionStream(readingFrom: file) { s in
        var room = [UInt8](repeating: 0, count: 50_000); let n = try room.withUnsafeMutableBytes { try s.read(into: $0, atOffset: 80_001) }; same(n, 50_000, "read"); check(room[...] == numbers[80_001..<130_001], "from the middle")
        same(try s.seek(toOffset: -10, relativeTo: .end), 299_990, "seek"); same(try room.withUnsafeMutableBytes { try s.read(into: $0) }, 10, "the last ones") }
    }
    // Through a pipe, on two threads
    let (output, input) = ArchiveByteStream.sharedBufferPipe(capacity: 1000)!, writer = Thread { try! ArchiveByteStream.withFileStream(path: FilePath(src + "/a/b/numbers"), mode: .readOnly, options: [], permissions: []) { _ = try ArchiveByteStream.process(readingFrom: $0, writingTo: output) }; try! output.close() }; writer.start()
    let got = Memory(); same(try ArchiveByteStream.process(readingFrom: input, writingTo: .customStream(instance: got)!), Int64(got.bytes.count), "count"); check(Data(got.bytes) == FileManager.default.contents(atPath: src + "/a/b/numbers"), "pipe")
    // Nothing gets out of the folder
    for (path, link) in [("../evil", nil), ("/tmp/evil-aa", nil), ("out/evil", base)] as [(String, String?)] {
      let to = base + "/safe-\(path.count)"; try FileManager.default.createDirectory(atPath: to, withIntermediateDirectories: true); let s = ArchiveStream.extractStream(extractingTo: FilePath(to))!
      if let link { let h = ArchiveHeader(); h.entryType = .link; h.entryPath = "out"; h.append(.string(key: .init("LNK"), value: link)); try s.writeHeader(h) }
      let h = ArchiveHeader(); h.entryType = .regularFile; h.entryPath = FilePath(path); check(fails { try s.writeHeader(h) }, "refused \(path)"); s.cancel(); try? s.close()
    }
    check(!FileManager.default.fileExists(atPath: base + "/evil") && !FileManager.default.fileExists(atPath: "/tmp/evil-aa"), "nothing written")
    // Damaged archives are errors and never stop the program
    let good = try pack(src, .lz4, block: 5000).bytes; var random = SystemRandomNumberGenerator()
    for i in 0..<150 { let bad = Memory(); bad.bytes = i % 3 == 0 ? Array(good.prefix(.random(in: 0..<good.count, using: &random))) : good; if i % 3 != 0 { for _ in 0..<(i % 5 + 1) { bad.bytes[.random(in: 0..<(i % 2 == 0 ? 400 : good.count), using: &random)] = .random(in: 0...255, using: &random) } }; _ = fails { _ = try unpack(bad, base + "/bad\(i)") } }
    finish("Apple Archive")
  }
}
