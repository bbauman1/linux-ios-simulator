// Notifications as types of their own (iOS 26).
import Foundation
final class Shop: Sendable {}
struct Sold: NotificationCenter.MainActorMessage { typealias Subject = Shop; var n: Int
  static func makeMessage(_ note: Notification) -> Self? { (note.userInfo?["n"] as? Int).map { Sold(n: $0) } }
  static func makeNotification(_ m: Self) -> Notification { Notification(name: name, userInfo: ["n": m.n]) } }
struct Rang: NotificationCenter.AsyncMessage { typealias Subject = Shop; var n: Int }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Sold> { static var sold: Self { .init() } }
extension NotificationCenter.MessageIdentifier where Self == NotificationCenter.BaseMessageIdentifier<Rang> { static var rang: Self { .init() } }
@MainActor final class Log { var got: [Int] = [] }
@main struct Main { @MainActor static func main() async {
  let c = NotificationCenter.default, a = Shop(), b = Shop(), log = Log()
  var token: NotificationCenter.ObservationToken? = c.addObserver(of: a, for: .sold) { log.got.append($0.n) }
  let any = c.addObserver(of: Shop.self, for: .sold) { log.got.append($0.n * 10) }
  c.post(Sold(n: 1), subject: a); c.post(Sold(n: 2), subject: b)
  precondition(log.got.sorted() == [1, 10, 20], "\(log.got)")
  log.got = []; c.post(name: Sold.name, object: a, userInfo: ["n": 3]); precondition(log.got.sorted() == [3, 30])
  _ = token; token = nil; log.got = []; c.post(Sold(n: 4), subject: a); precondition(log.got == [40], "token gone \(log.got)")
  c.removeObserver(any); c.post(Sold(n: 5), subject: a); precondition(log.got == [40])
  var old = 0; let classic = c.addObserver(forName: Sold.name, object: nil, queue: nil) { old = $0.userInfo?["n"] as! Int }
  c.post(Sold(n: 6), subject: a); precondition(old == 6); c.removeObserver(classic)
  let t2 = c.addObserver(of: a, for: .rang) { m in await MainActor.run { log.got.append(m.n) } }
  log.got = []; for i in 1...5 { c.post(Rang(n: i), subject: a) }
  for _ in 0..<200 where log.got.count < 5 { try? await Task.sleep(for: .milliseconds(5)) }
  precondition(log.got == [1, 2, 3, 4, 5], "\(log.got)"); _ = t2
  let all = c.messages(of: a, for: .rang); c.post(Rang(n: 9), subject: a)
  for await m in all { precondition(m.n == 9); break }
  print("ok typed notifications")
} }
