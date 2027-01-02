// The word finder that GNUstep lacks, streams to a host, and errors without details.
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

// They share one empty dictionary, which the second error found released
enum Plain: Error { case one }
var kept: [NSDictionary] = []
for _ in 0..<50 { autoreleasepool { kept.append((Plain.one as NSError).userInfo as NSDictionary); _ = Plain.one.localizedDescription } }
check(kept.allSatisfy { $0.count == 0 }, "errors without details")
exit(failed == 0 ? 0 : 1)
