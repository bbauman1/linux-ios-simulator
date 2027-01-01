// C functions that take a missing pointer, as Darwin declares them, and the word finder that GNUstep lacks.
import Darwin
import Foundation

nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok \(what)" : "FAIL \(what)"); if !ok { failed += 1 } }

let folder = NSTemporaryDirectory() + "/interop-c-\(getpid())"
try! FileManager.default.createDirectory(atPath: folder + "/inner", withIntermediateDirectories: true)
let dir = opendir(folder); var names: Set<String> = []
while let entry = readdir(dir) { names.insert(withUnsafePointer(to: &entry.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 256) { String(cString: $0) } }) }
check(names == [".", "..", "inner"], "readdir with what opendir gave")
check(closedir(dir) == 0, "closedir with what opendir gave")

let text: UnsafeMutablePointer<CChar>! = strdup("42 words")
check(strlen(text) == 8 && atoi(text) == 42 && strcmp(text, "42 words") == 0, "strings that may be missing")
free(text)
check(access(folder, F_OK) == 0, "access")

var words: [String] = []
let tagger = NSLinguisticTagger(tagSchemes: [.tokenType], options: 0), line = "Hi, big world. Bye!"
tagger.string = line
tagger.enumerateTags(in: NSRange(location: 0, length: line.utf16.count), unit: .word, scheme: .tokenType, options: [.omitWhitespace, .omitPunctuation]) { tag, part, stop in
  if tag == .word { words.append((line as NSString).substring(with: part)) }
  if words.count == 3 { stop.pointee = true }
}
check(words == ["Hi", "big", "world"], "NSLinguisticTagger finds words")
check(tagger.tokenRange(at: 5, unit: .word) == NSRange(location: 4, length: 3), "NSLinguisticTagger at a place")

var input: InputStream?, output: OutputStream?
Stream.getStreamsToHost(withName: "localhost", port: 9, inputStream: &input, outputStream: &output)
check(input != nil && output != nil, "streams to a host")
try? FileManager.default.removeItem(atPath: folder)
exit(failed == 0 ? 0 : 1)
