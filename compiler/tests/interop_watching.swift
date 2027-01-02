// Watching structures: frames, points and ranges keep their values. Files are searched, and undo groups tell when they close.
import Foundation

nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok \(what)" : "FAIL \(what)"); if !ok { failed += 1 } }

final class Shape: NSObject {
  @objc dynamic var rect = CGRect.zero, point = CGPoint.zero, size = CGSize.zero, range = NSRange(), plain = 0.0
}
final class Watcher: NSObject {
  var seen: [String] = []
  override func observeValue(forKeyPath path: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) { seen.append(path!) }
}
let shape = Shape(), watcher = Watcher(), paths = ["rect", "point", "size", "range", "plain"]
for path in paths { shape.addObserver(watcher, forKeyPath: path, options: [.new, .old], context: nil) }
shape.rect = CGRect(x: 1, y: 2, width: 3, height: 4); shape.point = CGPoint(x: 5, y: 6); shape.size = CGSize(width: 7, height: 8); shape.range = NSRange(location: 9, length: 10); shape.plain = 11
check(shape.rect == CGRect(x: 1, y: 2, width: 3, height: 4), "a watched rectangle")
check(shape.point == CGPoint(x: 5, y: 6) && shape.size == CGSize(width: 7, height: 8), "a watched point and size")
check(shape.range == NSRange(location: 9, length: 10) && shape.plain == 11, "a watched range and number")
check(watcher.seen == paths, "told of each")
for path in paths { shape.removeObserver(watcher, forKeyPath: path) }

final class Target: NSObject { var n = 0 }
let undo = UndoManager(), target = Target(); nonisolated(unsafe) var closed = 0
let token = NotificationCenter.default.addObserver(forName: .NSUndoManagerDidCloseUndoGroup, object: undo, queue: nil) { _ in closed += 1 }
undo.groupsByEvent = false; undo.beginUndoGrouping(); undo.registerUndo(withTarget: target) { $0.n = 5 }; undo.endUndoGrouping()
check(closed == 1, "an undo group closed"); undo.undo(); check(target.n == 5 && closed == 1, "undone")

let folder = FileManager.default.temporaryDirectory.appendingPathComponent("search-\(getpid())"); try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
try! Data("a".utf8).write(to: folder.appendingPathComponent("a.txt"))
let query = NSMetadataQuery(); check(!query.start(), "a search needs a predicate")
query.predicate = NSPredicate(value: true); query.searchScopes = [folder]
nonisolated(unsafe) var found = -1
let end = NotificationCenter.default.addObserver(forName: .NSMetadataQueryDidFinishGathering, object: query, queue: .main) { _ in found = query.resultCount }
check(query.start(), "a search starts"); let limit = Date() + 5; while found < 0 && Date() < limit { RunLoop.main.run(mode: .default, before: Date() + 0.05) }
check(found == 1, "a search finds a file")

let words = DateFormatter(); words.locale = Locale(identifier: "en_US"); words.timeZone = TimeZone(identifier: "UTC")
check(words.veryShortWeekdaySymbols[1] == "M" && words.shortWeekdaySymbols[1] == "Mon", "letters of the days")
words.pmSymbol = "p"; words.dateFormat = "h a EEEE"; let time = Date(timeIntervalSince1970: 50000)
words.weekdaySymbols = ["0", "1", "2", "3", "four", "5", "6"]; check(words.string(from: time) == "1 p four", "own words in a date")
let other = words.copy() as! DateFormatter; other.pmSymbol = nil; check(other.string(from: time) == "1 PM four" && words.pmSymbol == "p", "a copy has words of its own")
words.monthSymbols = ["first"]; check(words.monthSymbols == ["first"], "fewer words than months")
words.monthSymbols = nil; check(words.monthSymbols[0] == "January", "nil gives back the language's")
check(NSURL.fileURL(withPath: folder.appendingPathComponent("a.txt").path, isDirectory: true).hasDirectoryPath, "a path said to be a folder")

// What the Composable Architecture's macro writes for an optional field, and an async function with a typed error
struct Kept {
  var word: Target? = nil { @storageRestrictions(initializes: _word) init(first) { _word = first } get { _word } set { _word = newValue } }
  private var _word: Target?
  init(word: Target? = nil) { self.word = word }
}
check(Kept().word == nil && Kept(word: target).word === target, "a field that starts twice")
struct Refused: Error { let code: Int }
func answer(_ n: Int) async -> Result<String, Refused> { n == 0 ? .success("fine") : .failure(Refused(code: n)) }
struct Reply { let text: String; init(_ text: String) { self.text = text } }
func reply(_ n: Int) async throws -> Reply { do { return try await Reply(answer(n).get()) } catch where error.code == 404 { throw CancellationError() } }
var replies = [String](); for n in [0, 404, 5] { do { replies.append(try await reply(n).text) } catch { replies.append("\(type(of: error))") } }
check(replies == ["fine", "CancellationError", "Refused"], "typed errors of async functions")
exit(failed == 0 ? 0 : 1)
