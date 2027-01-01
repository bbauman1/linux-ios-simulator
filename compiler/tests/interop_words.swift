// The word finder that GNUstep lacks, and streams to a host.
import Foundation

nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok \(what)" : "FAIL \(what)"); if !ok { failed += 1 } }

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
exit(failed == 0 ? 0 : 1)
