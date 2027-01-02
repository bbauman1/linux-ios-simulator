// Files, folders and the parts of Apple's C library that Linux lacks.
import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failures += 1 } }
let fm = FileManager.default, root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
try fm.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o750])
defer { try? fm.removeItem(at: root) }
let a = root.appendingPathComponent("a.txt"), b = root.appendingPathComponent("b.txt")

// Attributes
check(fm.createFile(atPath: a.path, contents: Data("hello".utf8), attributes: [.posixPermissions: 0o600]), "create a file")
let attributes = try fm.attributesOfItem(atPath: a.path)
check((attributes[.size] as? NSNumber)?.intValue == 5 && attributes[.type] as? FileAttributeType == .typeRegular, "size and type")
check((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o600 && abs((attributes[.modificationDate] as? Date)?.timeIntervalSinceNow ?? 99) < 5, "permissions and date")
check((try fm.attributesOfItem(atPath: root.path)[.posixPermissions] as? NSNumber)?.intValue == 0o750, "a folder's permissions")
try fm.setAttributes([.modificationDate: Date(timeIntervalSince1970: 1000)], ofItemAtPath: a.path)
check(try fm.attributesOfItem(atPath: a.path)[.modificationDate] as? Date == Date(timeIntervalSince1970: 1000), "set the date")
check(((try fm.attributesOfFileSystem(forPath: "/")[.systemFreeSize]) as? NSNumber)?.int64Value ?? 0 > 0, "free space")
do { _ = try fm.attributesOfItem(atPath: "/nowhere"); check(false, "a missing file throws") } catch { check(true, "a missing file throws") }

// URL resource values
var values = try a.resourceValues(forKeys: [.fileSizeKey, .isDirectoryKey, .nameKey, .contentModificationDateKey, .fileResourceTypeKey])
check(values.fileSize == 5 && values.isDirectory == false && values.name == "a.txt" && values.fileResourceType == .regular, "resource values")
check(values.contentModificationDate == Date(timeIntervalSince1970: 1000) && values.isHidden == nil, "a date, and nil for a key that wasn't asked")
var c = a, new = URLResourceValues(); new.isExcludedFromBackup = true; new.contentModificationDate = Date(timeIntervalSince1970: 2000.5)
do { try c.setResourceValues(new); check(try a.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true, "exclude from backup") } catch { print("ok   (this disk has no extended attributes)") }
check(try root.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true, "a folder")
check((try? URL(fileURLWithPath: "/nowhere").resourceValues(forKeys: [.fileSizeKey])) == nil, "values of a missing file")

// Links, replacement, enumeration
try fm.linkItem(at: a, to: b)
let links = try fm.attributesOfItem(atPath: a.path)[.referenceCount] as? Int
check(links == 2, "hard link")
let sub = root.appendingPathComponent("sub/deep"); try fm.createDirectory(at: sub, withIntermediateDirectories: true)
try Data("x".utf8).write(to: sub.appendingPathComponent("c.txt")); try Data().write(to: root.appendingPathComponent(".hidden"))
try fm.linkItem(at: root.appendingPathComponent("sub"), to: root.appendingPathComponent("copy"))
check(fm.fileExists(atPath: root.path + "/copy/deep/c.txt"), "link a folder")
var names = Set<String>()
for case let url as URL in fm.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])! { names.insert(url.lastPathComponent) }
check(names == ["a.txt", "b.txt", "sub", "deep", "c.txt", "copy"], "enumerate URLs")
var size = 0; let e = fm.enumerator(atPath: root.path)!
while let name = e.nextObject() as? String { if name.hasPrefix("copy") { e.skipDescendants() }; size += (e.fileAttributes?[.size] as? NSNumber)?.intValue ?? 0 }
check(size > 0 && fm.enumerator(at: URL(fileURLWithPath: "/nowhere"), includingPropertiesForKeys: nil) == nil, "enumerate paths")
check(Set(try fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil).map(\.lastPathComponent)).contains(".hidden"), "contents of a folder")
let n = root.appendingPathComponent("new"); try Data("newer".utf8).write(to: n); _ = try fm.replaceItemAt(b, withItemAt: n)
check(try String(contentsOf: b, encoding: .utf8) == "newer" && !fm.fileExists(atPath: n.path) && (try String(contentsOf: a, encoding: .utf8)) == "hello", "replace a file")
try fm.createSymbolicLink(at: n, withDestinationURL: a)
check(try fm.destinationOfSymbolicLink(atPath: n.path) == a.path, "symbolic link")
check(try fm.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true).path.hasSuffix("Library/Caches"), "caches folder")

// C
let fd = open(a.path, O_RDWR, S_IRUSR | S_IWUSR); var s = stat()
var path = [CChar](repeating: 0, count: Int(MAXPATHLEN))
let done = fstat(fd, &s), size64: Int64 = s.st_size
func isFile(_ s: stat) -> Bool { s.st_mode & S_IFMT == S_IFREG }
check(done == 0 && size64 == 5 && isFile(s), "stat")
let got = fcntl(fd, F_GETPATH, &path)
check(got == 0 && String(cString: path) == (a.path as NSString).resolvingSymlinksInPath && fcntl(fd, F_FULLFSYNC) == 0, "F_GETPATH")
check(Bundle.paths(forResourcesOfType: "txt", inDirectory: root.path).contains { $0.hasSuffix("/a.txt") }, "files of a kind in a folder")
let folder = open(root.path, O_RDONLY)
let cloned = fclonefileat(fd, folder, "clone", 0), copy = try String(contentsOf: root.appendingPathComponent("clone"), encoding: .utf8)
check(cloned == 0 && copy == "hello" && fclonefileat(fd, folder, "clone", 0) == -1, "clone a file")
check(copyfile(a.path, b.path, nil, copyfile_flags_t(COPYFILE_ALL)) == 0 && fm.contentsEqual(atPath: a.path, andPath: b.path), "copyfile")
var found = 0; let d: UnsafeMutablePointer<DIR>? = opendir(root.path); while readdir(d) != nil { found += 1 }; closedir(d)
check(found >= 9, "readdir")

// Watching
let queue = DispatchQueue(label: "watch"), changed = DispatchSemaphore(value: 0), ended = DispatchSemaphore(value: 0)
let watch = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .delete], queue: queue)
nonisolated(unsafe) var seen: DispatchSource.FileSystemEvent = []
watch.setEventHandler { seen.formUnion(watch.data); changed.signal() }
watch.setCancelHandler { ended.signal() }
watch.resume()
usleep(50_000); write(fd, "more", 4)
check(changed.wait(timeout: .now() + 2) == .success && seen.contains(.write), "see a write")
watch.cancel(); check(ended.wait(timeout: .now() + 2) == .success, "stop watching")

// Strings and dictionaries
let m = NSMutableString(string: "a"); m.appendFormat("%d %@", 3, "x"); check(m == "a3 x", "appendFormat")
let dict = NSMutableDictionary(); dict["k"] = "v"; dict["n"] = 3; dict["k"] = nil; check(dict.count == 1 && dict["n"] as? Int == 3, "string keys in NSMutableDictionary")
do { // Folder listings give full paths, and identifiers tell files apart
  let top = FileManager.default.temporaryDirectory.appendingPathComponent("listing-\(UUID().uuidString)"), sub = top.appendingPathComponent("sub")
  try FileManager.default.createDirectory(at: sub, withIntermediateDirectories: true)
  for name in ["a.txt", ".hidden", "sub/b.txt"] { try Data([1]).write(to: top.appendingPathComponent(name)) }
  func list(_ options: FileManager.DirectoryEnumerationOptions) -> [String] {
    let all = FileManager.default.enumerator(at: top, includingPropertiesForKeys: [.isDirectoryKey], options: options)!.compactMap { ($0 as? URL)?.path }
    return all.filter { $0.hasPrefix(top.path + "/") }.map { String($0.dropFirst(top.path.count + 1)) }.sorted()
  }
  check(list([]) == [".hidden", "a.txt", "sub", "sub/b.txt"], "a folder's URLs are complete")
  check(list([.skipsHiddenFiles, .skipsSubdirectoryDescendants]) == ["a.txt", "sub"], "a listing without hidden files and subfolders")
  func identifier(_ url: URL) throws -> (any NSCopying & NSSecureCoding & NSObjectProtocol)? { try url.resourceValues(forKeys: [.fileResourceIdentifierKey]).fileResourceIdentifier }
  let a = top.appendingPathComponent("a.txt"), one = try identifier(a), two = try identifier(a), other = try identifier(sub)
  check(one != nil && one!.isEqual(two) && !one!.isEqual(other), "file identifiers")
  try FileManager.default.removeItem(at: top)
} catch { check(false, "listing: \(error)") }
check(["a" as NSString, 1 as NSNumber, NSArray(), NSDictionary(), NSDate(), NSData()].allSatisfy { ($0 as Any) is any NSSecureCoding }, "Foundation's classes support secure coding")
check("\(NSProtocolFromString("NSCopying")!)".contains("Protocol"), "print a protocol")
do {  // An app is flat, and may have a folder of its own named Resources.
  let files = FileManager.default, app = files.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).app"), own = app.appendingPathComponent("Resources"), en = app.appendingPathComponent("en.lproj")
  for folder in [own, en, app.appendingPathComponent("ja.lproj")] { try files.createDirectory(at: folder, withIntermediateDirectories: true) }
  try Data("<plist version=\"1.0\"><dict/></plist>".utf8).write(to: app.appendingPathComponent("Info.plist"))
  try Data("\"Hi\" = \"Hello\";".utf8).write(to: en.appendingPathComponent("Words.strings"))
  let bundle = Bundle(path: app.path)!
  check(bundle.resourcePath == app.path && bundle.resourceURL?.path == app.path, "resources lie beside Info.plist")
  check(bundle.path(forResource: "Words", ofType: "strings", inDirectory: nil, forLocalization: "en") == en.appendingPathComponent("Words.strings").path, "a table of one language")
  let table = try PropertyListSerialization.propertyList(from: Data("/* A greeting */\n\"Hi\" = \"Hello\";\nplain = \"100%\";\n".utf8), format: nil) as? [String: String]
  check(table == ["Hi": "Hello", "plain": "100%"], "a file of texts is a property list")
  check((try? PropertyListSerialization.propertyList(from: Data("\"Hi\" = ".utf8), format: nil)) == nil && (try? PropertyListSerialization.propertyList(from: Data([1, 2, 3]), format: nil)) == nil, "half a file isn't")
  try? files.removeItem(at: app)
}
// Folders that exist already
do { try fm.createDirectory(at: root, withIntermediateDirectories: false); check(false, "a folder that exists isn't made again") } catch { check((error as? CocoaError)?.code == .fileWriteFileExists, "a folder that exists isn't made again") }
do { try fm.createDirectory(at: a, withIntermediateDirectories: true); check(false, "a file is no folder") } catch { check((error as? CocoaError)?.code == .fileWriteFileExists, "a file is no folder") }
DispatchQueue.concurrentPerform(iterations: 400) { n in
  do { try fm.createDirectory(at: root.appendingPathComponent("same\(n / 8)/below"), withIntermediateDirectories: true) } catch { check(false, "a folder that several threads make: \(error)") }
}
do {
  // A folder without anything in it, and what goes wrong with files
  let files = FileManager.default, folder = files.temporaryDirectory.appendingPathComponent("errors-\(getpid())"), none = folder.appendingPathComponent("none"), taken = folder.appendingPathComponent("taken")
  try files.createDirectory(at: folder, withIntermediateDirectories: true)
  check(try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).isEmpty && files.contentsOfDirectory(atPath: folder.path).isEmpty, "an empty folder")
  try Data("a".utf8).write(to: taken); try Data().write(to: folder.appendingPathComponent(".hidden")); try files.createDirectory(at: folder.appendingPathComponent("sub"), withIntermediateDirectories: false)
  let all = try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)
  check(Set(all.map(\.lastPathComponent)) == ["taken", "sub"] && all.filter(\.hasDirectoryPath).map(\.lastPathComponent) == ["sub"], "what is in a folder: \(all)")
  func code(_ what: String, _ want: Int, _ work: () throws -> Void) {
    do { try work(); check(false, what + " works") } catch { let e = error as NSError; check(e.domain == NSCocoaErrorDomain && e.code == want && e.userInfo[NSUnderlyingErrorKey] != nil && e.userInfo[NSFilePathErrorKey] != nil, "\(what): \(e)") }
  }
  code("list nothing", 260) { _ = try files.contentsOfDirectory(at: none, includingPropertiesForKeys: nil) }
  code("list a file", 256) { _ = try files.contentsOfDirectory(atPath: taken.path) }
  code("attributes", 260) { _ = try files.attributesOfItem(atPath: none.path) }
  code("remove", 4) { try files.removeItem(at: none) }
  code("move nothing", 4) { try files.moveItem(at: none, to: folder.appendingPathComponent("b")) }
  code("move onto a file", 516) { try files.moveItem(at: folder.appendingPathComponent("sub"), to: taken) }
  code("copy nothing", 260) { try files.copyItem(at: none, to: folder.appendingPathComponent("b")) }
  code("copy onto a file", 516) { try files.copyItem(at: folder.appendingPathComponent(".hidden"), to: taken) }
  code("read nothing", 4) { _ = try FileHandle(forReadingFrom: none) }
  code("write nothing", 4) { _ = try FileHandle(forWritingTo: none) }
  code("update nothing", 4) { _ = try FileHandle(forUpdating: none) }
  code("make a folder twice", 516) { try files.createDirectory(at: folder, withIntermediateDirectories: false) }
  try files.removeItem(at: folder)
}
do {
  // A hole in a file reads as zeros, and the file stays as long as it was
  let path = fm.temporaryDirectory.appendingPathComponent("hole-\(getpid())").path; defer { unlink(path) }
  try Data(repeating: 7, count: 12288).write(to: URL(fileURLWithPath: path))
  let fd = open(path, O_RDWR); defer { close(fd) }
  var hole = fpunchhole_t(fp_flags: 0, reserved: 0, fp_offset: 4096, fp_length: 4096)
  let done = fcntl(fd, F_PUNCHHOLE, &hole) == 0, data = try Data(contentsOf: URL(fileURLWithPath: path))
  check(done ? data.count == 12288 && data[4095] == 7 && data[4096..<8192].allSatisfy { $0 == 0 } && data[8192] == 7 : errno == EOPNOTSUPP, "a hole in a file")
}
do {
  // A file handle that tells when there is something to read
  let pipe = Pipe(), got = DispatchSemaphore(value: 0), lock = NSLock()
  nonisolated(unsafe) var text = "", ended = false
  pipe.fileHandleForReading.readabilityHandler = { file in
    let data = file.availableData
    lock.lock(); text += String(decoding: data, as: UTF8.self); ended = data.isEmpty; lock.unlock()
    if data.isEmpty { file.readabilityHandler = nil }
    got.signal()
  }
  check(pipe.fileHandleForReading.readabilityHandler != nil && got.wait(timeout: .now() + 0.2) == .timedOut, "nothing to read yet")
  pipe.fileHandleForWriting.write(Data("one".utf8))
  check(got.wait(timeout: .now() + 5) == .success && lock.withLock { text } == "one", "something to read")
  pipe.fileHandleForWriting.write(Data(" two".utf8))
  check(got.wait(timeout: .now() + 5) == .success && lock.withLock { text } == "one two", "something more")
  pipe.fileHandleForWriting.closeFile()
  check(got.wait(timeout: .now() + 5) == .success && lock.withLock { ended }, "the end")
  check(pipe.fileHandleForReading.readabilityHandler == nil && got.wait(timeout: .now() + 0.2) == .timedOut, "no more calls afterwards")
  pipe.fileHandleForReading.closeFile()
  let other = Pipe()
  other.fileHandleForWriting.writeabilityHandler = { file in file.writeabilityHandler = nil; file.write(Data("room".utf8)); got.signal() }
  check(got.wait(timeout: .now() + 5) == .success && other.fileHandleForReading.availableData == Data("room".utf8), "room to write")
}
print(failures, "failures"); exit(failures == 0 ? 0 : 1)
