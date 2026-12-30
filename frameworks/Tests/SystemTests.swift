import Foundation
import System

@main struct SystemTests {
  static func main() throws {
    let folder = FilePath(NSTemporaryDirectory()), path = folder.appending("system-\(ProcessInfo.processInfo.processIdentifier).txt")
    same(FilePath("/a/./b/../c.tar.gz").lexicallyNormalized().string, "/a/c.tar.gz", "normalized"); same(path.extension, "txt", "extension"); same(FilePath("/a/b").components.map(\.string), ["a", "b"], "parts")
    let file = try FileDescriptor.open(path, .readWrite, options: [.create, .truncate], permissions: .ownerReadWrite)
    try file.closeAfter {
      same(try file.writeAll("hello".utf8), 5, "written"); same(try file.seek(offset: 1, from: .start), 1, "moved")
      var bytes = [UInt8](repeating: 0, count: 8); let count = try bytes.withUnsafeMutableBytes { try file.read(into: $0) }
      same(String(decoding: bytes[..<count], as: UTF8.self), "ello", "read")
    }
    same(try String(contentsOf: URL(filePath: path)!, encoding: .utf8), "hello", "as a URL"); same(FilePath(URL(fileURLWithPath: "/a b/c")), "/a b/c", "from a URL"); unlink(path.string)
    do { _ = try FileDescriptor.open("/nowhere/at/all", .readOnly); check(false, "opened") } catch let error as Errno { same(error, .noSuchFileOrDirectory, "error") }
    finish("System")
  }
}
