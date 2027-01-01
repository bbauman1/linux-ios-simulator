import Foundation

// The system's own questions, such as "Would Like to Send You Notifications". The screen draws them; see tapsim_on_question.
private final class Questions: @unchecked Sendable {
  typealias Show = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void
  static let shared = Questions()
  private let lock = NSLock()
  private var show: Show?, waiting: [String: [@Sendable (Bool) -> Void]] = [:]

  var ready: Bool { lock.withLock { show != nil } }
  func listen(_ handler: Show?) { lock.withLock { show = handler } }
  func ask(_ identifier: String, _ texts: [String], _ answer: @escaping @Sendable (Bool) -> Void) {
    let (handler, first): (Show?, Bool) = lock.withLock {
      guard let show else { return (nil, false) }
      waiting[identifier, default: []].append(answer)
      return (show, waiting[identifier]!.count == 1)
    }
    guard let handler else { return answer(true) }
    // Asked again before the answer, it stays one question.
    if first { DispatchQueue.main.async { handler(identifier, texts[0], texts[1], texts[2], texts[3]) } }
  }
  func answered(_ identifier: String, _ allowed: Bool) {
    for answer in lock.withLock({ waiting.removeValue(forKey: identifier) }) ?? [] { answer(allowed) }
  }
}

/// Asks the user, as the system does for a permission. `answer` gets true at once in an app that has nothing to show the question with.
/// `allow` can have several lines, each a button that allows it. Asking once and keeping the answer is up to the caller. `answer` may come on any thread.
public func simulatorAsk(identifier: String, title: String, message: String, refuse: String = "Don’t Allow", allow: String = "Allow", answer: @escaping @Sendable (Bool) -> Void) {
  Questions.shared.ask(identifier, [title, message, refuse, allow], answer)
}
/// Whether there is something on screen that can show a question.
public var simulatorCanAsk: Bool { Questions.shared.ready }
/// Asks for access to something private. `purposes` are the Info.plist keys that explain why, the first one found is shown.
/// iOS stops an app without one; here the app goes on, and its output says so.
public func simulatorAsk(forAccessTo thing: String, purposes: [String], title: String, refuse: String = "Don’t Allow", allow: String = "Allow", answer: @escaping @Sendable (Bool) -> Void) {
  let purpose = purposes.lazy.compactMap { Bundle.main.object(forInfoDictionaryKey: $0) as? String }.first { !$0.isEmpty }
  if purpose == nil { FileHandle.standardError.write(Data("tapsim: iOS would stop this app here, because its Info.plist has no \(purposes.first ?? "purpose").\n".utf8)) }
  simulatorAsk(identifier: thing, title: title, message: purpose ?? "", refuse: refuse, allow: allow, answer: answer)
}
/// Tells the developer, once for each setting and in the app's output, why something ended without a result and what would change that.
public func simulatorHint(_ setting: String, _ text: String) {
  guard hinted.lock.withLock({ hinted.names.insert(setting).inserted }) else { return }
  FileHandle.standardError.write(Data("tapsim: \(text)\n".utf8))
}
private final class Hinted: @unchecked Sendable { let lock = NSLock(); var names: Set<String> = [] }
private let hinted = Hinted()
/// The app's name as the system's questions give it.
public var simulatorAppName: String {
  func name(_ key: String) -> String? { Bundle.main.object(forInfoDictionaryKey: key) as? String }
  return name("CFBundleDisplayName") ?? name("CFBundleName") ?? ProcessInfo.processInfo.processName
}
/// Who shows the questions: identifier, title, message, and the names of the refusing and the allowing button. Called on the main thread.
@_cdecl("tapsim_on_question") public func onQuestion(_ handler: (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void)?) { Questions.shared.listen(handler) }
@_cdecl("tapsim_answer_question") public func answerQuestion(_ identifier: UnsafePointer<CChar>, _ allowed: Int32) { Questions.shared.answered(String(cString: identifier), allowed != 0) }
