import GameKit
import UIKit

@MainActor func run(_ seconds: Double = 0.1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func wait(_ what: String, _ ready: () -> Bool) { for _ in 0..<100 where !ready() { run(0.03) }; check(ready(), what) }
@MainActor func all<T: UIView>(_ type: T.Type, in view: UIView) -> [T] { ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { all(type, in: $0) } }
@MainActor func shoot(_ window: UIWindow, _ name: String) {
  guard let folder = ProcessInfo.processInfo.environment["PICTURES"] else { return }; window.layoutIfNeeded(); run(0.4)
  try? UIGraphicsImageRenderer(bounds: window.bounds).image { window.layer.render(in: $0.cgContext) }.pngData()?.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
}
final class Closer: NSObject, GKGameCenterControllerDelegate { var count = 0; func gameCenterViewControllerDidFinish(_ controller: GKGameCenterViewController) { count += 1; controller.dismiss(animated: false) } }

@main struct GameKitTests {
  @MainActor static func main() {
    let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("GameCenter"); try? FileManager.default.removeItem(at: folder)
    let me = GKLocalPlayer.local, window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), root = UIViewController(); root.view.backgroundColor = .systemTeal; window.rootViewController = root; window.makeKeyAndVisible(); GKAccessPoint.shared.parentWindow = window
    // no name: nobody signs in
    unsetenv("SIM_GAME_CENTER"); var refused: (any Error)?, answers = 0, changes = 0
    let ear = NotificationCenter.default.addObserver(forName: .GKPlayerAuthenticationDidChangeNotificationName, object: nil, queue: nil) { _ in changes += 1 }; defer { NotificationCenter.default.removeObserver(ear) }
    me.authenticateHandler = { page, error in check(page == nil, "no page"); refused = error; answers += 1 }; wait("answered") { answers == 1 }
    same((refused as? GKError)?.code, .cancelled, "refused"); check(!me.isAuthenticated, "signed out")
    var early: (any Error)?; GKLeaderboard.submitScore(1, context: 0, player: me, leaderboardIDs: ["a"]) { early = $0 }; wait("a score needs a player") { early != nil }; same((early as? GKError)?.code, .notAuthenticated, "why")
    // a name signs in
    setenv("SIM_GAME_CENTER", "Robin", 1); answers = 0; me.authenticateHandler = { _, error in refused = error; answers += 1 }; wait("answered again") { answers == 1 }
    check(refused == nil && me.isAuthenticated, "signed in"); same(me.alias, "Robin", "name"); same(changes, 1, "told once"); check(me.gamePlayerID.hasPrefix("A:_") && me.gamePlayerID.count > 5, "id")
    // scores
    var sent = 0; for (value, context) in [(1200, 1), (4500, 2), (300, 3)] { GKLeaderboard.submitScore(value, context: context, player: me, leaderboardIDs: ["game.highscore"]) { if $0 == nil { sent += 1 } } }; wait("sent") { sent == 3 }
    var board: GKLeaderboard?; GKLeaderboard.loadLeaderboards(IDs: ["game.highscore"]) { board = $0?.first; _ = $1 }; wait("a board") { board != nil }; same(board?.title, "highscore", "title")
    var mine: GKLeaderboard.Entry?, others: [GKLeaderboard.Entry]?, total = -1; board?.loadEntries(for: .global, timeScope: .allTime, range: NSRange(location: 1, length: 10)) { mine = $0; others = $1; total = $2; _ = $3 }; wait("entries") { total >= 0 }
    same(mine?.score, 4500, "the best"); same(mine?.context, 2, "its context"); same(mine?.rank, 1, "first"); same(mine?.formattedScore, "4,500", "text"); same(others?.count, 1, "one player"); same(total, 1, "count")
    var wrong: (any Error)?; board?.loadEntries(for: .global, timeScope: .today, range: NSRange(location: 0, length: 5)) { wrong = $3 }; wait("places start at 1") { wrong != nil }
    let old = GKScore(leaderboardIdentifier: "game.coins"); old.value = 7; var reported = false; GKScore.report([old]) { reported = $0 == nil }; wait("old scores") { reported }
    var names: [String]?; GKLeaderboard.loadLeaderboards(IDs: nil) { list, _ in names = list?.map(\.baseLeaderboardID) }; wait("all boards") { names != nil }; same(names, ["game.coins", "game.highscore"], "names")
    // achievements
    let first = GKAchievement(identifier: "game.first_win"), half = GKAchievement(identifier: "game.collector"); first.percentComplete = 100; first.showsCompletionBanner = true; half.percentComplete = 40
    var saved = false; GKAchievement.report([first, half]) { saved = $0 == nil }; wait("achievements") { saved }; run(0.5); shoot(window, "gamekit-banner")
    check(all(UILabel.self, in: window).contains { $0.text?.contains("Achievement Earned") == true || $0.attributedText?.string.contains("Achievement Earned") == true }, "banner")
    half.percentComplete = 20; saved = false; GKAchievement.report([half]) { saved = $0 == nil }; wait("again") { saved }
    var list: [GKAchievement]?; GKAchievement.loadAchievements { list = $0; _ = $1 }; wait("load") { list != nil }; same(list?.map(\.percentComplete), [100, 40], "progress stays"); same(list?.map(\.isCompleted), [true, false], "done")
    // saved games
    var game: GKSavedGame?; me.saveGameData(Data("level 3".utf8), withName: "slot") { game = $0; _ = $1 }; wait("saved game") { game != nil }; var data: Data?; me.saveGameData(Data("level 4".utf8), withName: "slot") { game = $0; _ = $1; game?.loadData { data = $0; _ = $1 } }; wait("its data") { data != nil }; same(data, Data("level 4".utf8), "newest")
    var games: [GKSavedGame]?; me.fetchSavedGames { games = $0; _ = $1 }; wait("games") { games != nil }; same(games?.map(\.name), ["slot"], "one of each name")
    var gone = false; me.deleteSavedGames(withName: "slot") { gone = $0 == nil }; wait("delete") { gone }; games = nil; me.fetchSavedGames { games = $0; _ = $1 }; wait("none") { games != nil }; same(games?.count, 0, "gone")
    var photo: UIImage?; me.loadPhoto(for: .small) { photo = $0; _ = $1 }; wait("photo") { photo != nil }; same(photo?.size, CGSize(width: 40, height: 40), "its size")
    // access point
    let point = GKAccessPoint.shared; point.location = .topTrailing; point.isActive = true; run(0.2); check(point.isVisible && point.frameInScreenCoordinates.minX > 300, "access point at the right"); shoot(window, "gamekit-point")
    UIView.setAnimationsEnabled(false) // nothing draws frames here
    point.trigger {}; wait("opens") { root.presentedViewController != nil }; check(point.isPresentingGameCenter && !point.isVisible, "hides meanwhile"); run(0.6); shoot(window, "gamekit-page")
    root.presentedViewController?.dismiss(animated: false); wait("comes back") { point.isVisible }; point.isActive = false; run(); same(point.frameInScreenCoordinates, .zero, "off")
    // the page
    let closer = Closer(), page = GKGameCenterViewController(state: .leaderboards); page.gameCenterDelegate = closer; root.present(page, animated: false); wait("rows") { !all(UITableViewCell.self, in: page.view).isEmpty }
    let texts = all(UILabel.self, in: page.view).compactMap(\.text); check(texts.contains("highscore") && texts.contains("4,500"), "scores in \(texts)"); check(!texts.contains("Achievements"), "only leaderboards")
    let done = UIButton(type: .system); if let action = page.viewControllers[0].navigationItem.rightBarButtonItem?.primaryAction { done.addAction(action, for: .touchUpInside) }; done.sendActions(for: .touchUpInside); same(closer.count, 1, "done")
    var reset = false; GKAchievement.resetAchievements { reset = $0 == nil }; wait("reset") { reset }; list = nil; GKAchievement.loadAchievements { list = $0; _ = $1 }; wait("empty") { list != nil }; same(list?.count, 0, "none left")
    finish("GameKit")
  }
}
