import Foundation
import FoundationAdditions
import UIKit

// Game Center for one player. SIM_GAME_CENTER=<name> is who is signed in; without it, signing in fails as it does when a person says no.
// Scores, achievements and saved games are kept in the app's own folder. Every leaderboard and achievement that the app names exists.

struct Box: Codable {
  struct Score: Codable { var board: String, value: Int, context: Int, date: Date }
  struct Achievement: Codable { var id: String, percent: Double, date: Date }
  struct Game: Codable { var id = UUID().uuidString, name: String, date: Date }
  var scores: [Score] = [], achievements: [Achievement] = [], games: [Game] = [], defaultBoard: String?
  static let lock = NSLock(), folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("GameCenter")
  static func read() -> Box { lock.withLock { load() } }
  private static func load() -> Box { (try? Data(contentsOf: folder.appendingPathComponent("player.json"))).flatMap { try? JSONDecoder().decode(Box.self, from: $0) } ?? Box() }
  static func change<T>(_ work: (inout Box) throws -> T) throws -> T {
    guard GKLocalPlayer.local.isAuthenticated else { throw GKError(.notAuthenticated) }
    return try lock.withLock { var box = load(); let result = try work(&box); try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try JSONEncoder().encode(box).write(to: folder.appendingPathComponent("player.json"), options: .atomic); return result }
  }
  static func signedIn() throws { if !GKLocalPlayer.local.isAuthenticated { throw GKError(.notAuthenticated) } }
}
/// Does some work and tells the app on the main queue
private func answer<T>(_ done: ((T?, (any Error)?) -> Void)?, _ work: () throws -> T) { let result = Result { try work() }; DispatchQueue.main.async { switch result { case .success(let value): done?(value, nil); case .failure(let error): done?(nil, error) } } }
private func answer(_ done: (((any Error)?) -> Void)?, _ work: () throws -> Void) { let result = Result { try work() }; DispatchQueue.main.async { if case .failure(let error) = result { done?(error) } else { done?(nil) } } }

// MARK: Players

open class GKBasePlayer: NSObject, @unchecked Sendable { open var displayName: String? { nil }; open var playerID: String? { nil } }
open class GKPlayer: GKBasePlayer, @unchecked Sendable {
  public enum PhotoSize: Int, Sendable { case small, normal }
  var name = "", number = "", guest: String?
  open var gamePlayerID: String { number.isEmpty ? "" : "A:_" + number }
  open var teamPlayerID: String { number.isEmpty ? "" : "T:_" + number }
  open var alias: String { name }
  open override var displayName: String { name }
  open override var playerID: String { gamePlayerID }
  open var guestIdentifier: String? { guest }
  open var isInvitable: Bool { false }
  open var isFriend: Bool { false }
  open func scopedIDsArePersistent() -> Bool { !number.isEmpty }
  open class func anonymousGuestPlayer(withIdentifier guestIdentifier: String) -> Self { let new = GKPlayer(); new.name = guestIdentifier; new.guest = guestIdentifier; return unsafeDowncast(new, to: Self.self) }
  open class func loadPlayers(forIdentifiers ids: [String], withCompletionHandler done: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); let me = GKLocalPlayer.local; return ids.contains(where: { $0 == me.gamePlayerID || $0 == me.teamPlayerID }) ? [me] : [] } }
  /// A round picture with the first letter
  open func loadPhoto(for size: PhotoSize, withCompletionHandler done: ((UIImage?, (any Error)?) -> Void)? = nil) {
    answer(done) {
      try Box.signedIn(); let side: CGFloat = size == .small ? 40 : 128, text = NSAttributedString(string: String(name.prefix(1)).uppercased(), attributes: [.font: UIFont.systemFont(ofSize: side * 0.45, weight: .semibold), .foregroundColor: UIColor.white]), box = text.size()
      return UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { _ in UIColor.systemGray.setFill(); UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: side, height: side)).fill(); text.draw(at: CGPoint(x: (side - box.width) / 2, y: (side - box.height) / 2)) }
    }
  }
  open func loadPhoto(for size: PhotoSize) async throws -> UIImage { try await withCheckedThrowingContinuation { done in loadPhoto(for: size) { done.resume(with: $0.map(Result.success) ?? .failure($1!)) } } }
}
open class GKLocalPlayer: GKPlayer, @unchecked Sendable {
  public static let local = GKLocalPlayer()
  open class func localPlayer() -> GKLocalPlayer { local }
  private var signedIn = false, listeners: [any GKLocalPlayerListener] = []
  open var isAuthenticated: Bool { signedIn }
  open var isUnderage: Bool { false }
  open var isMultiplayerGamingRestricted: Bool { false }
  open var isPersonalizedCommunicationRestricted: Bool { false }
  open var isPresentingFriendRequestViewController: Bool { false }
  open var friends: [String]? { nil }
  /// Setting it signs in
  open var authenticateHandler: ((UIViewController?, (any Error)?) -> Void)? { didSet { guard authenticateHandler != nil else { return }; signIn { [weak self] in self?.authenticateHandler?(nil, $0) } } }
  open func authenticate(completionHandler: (((any Error)?) -> Void)? = nil) { signIn { completionHandler?($0) } }
  private func signIn(_ done: @escaping ((any Error)?) -> Void) {
    DispatchQueue.main.async { [self] in
      guard let wish = ProcessInfo.processInfo.environment["SIM_GAME_CENTER"], !wish.isEmpty else { simulatorHint("SIM_GAME_CENTER", "Signing in to Game Center was cancelled, because no player is set. Start the app with SIM_GAME_CENTER=<name> to sign in."); done(GKError(.cancelled)); return }
      let isNew = !signedIn; name = wish; number = String(wish.utf8.reduce(5381 as UInt64) { $0 &* 33 &+ UInt64($1) }, radix: 16); signedIn = true
      if isNew { NotificationCenter.default.post(name: .GKPlayerAuthenticationDidChangeNotificationName, object: self) }; done(nil)
    }
  }
  open func loadFriendsAuthorizationStatus() async throws -> GKFriendsAuthorizationStatus {
    try await withCheckedThrowingContinuation { c in loadFriendsAuthorizationStatus { status, error in if let error { c.resume(throwing: error) } else { c.resume(returning: status) } } }
  }
  open func loadFriendsAuthorizationStatus(_ done: @escaping (GKFriendsAuthorizationStatus, (any Error)?) -> Void) { let error: GKError? = signedIn ? nil : GKError(.notAuthenticated); DispatchQueue.main.async { done(.authorized, error) } }
  open func loadFriends(_ done: @escaping ([GKPlayer]?, (any Error)?) -> Void) { answer(done) { try Box.signedIn(); return [] } }
  open func loadFriends(identifiedBy ids: [String], completionHandler done: @escaping ([GKPlayer]?, (any Error)?) -> Void) { answer(done) { try Box.signedIn(); return [] } }
  open func loadFriends() async throws -> [GKPlayer] { try Box.signedIn(); return [] }
  open func loadChallengableFriends(completionHandler done: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return [] } }
  open func loadRecentPlayers(completionHandler done: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return [] } }
  open func loadFriendPlayers(completionHandler done: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return [] } }
  open func presentFriendRequestCreator(from viewController: UIViewController) throws { throw GKError(.friendRequestNotAvailable) }
  open func loadDefaultLeaderboardIdentifier(completionHandler done: ((String?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return Box.read().defaultBoard ?? "" } }
  open func loadDefaultLeaderboardIdentifier() async throws -> String { try Box.signedIn(); return Box.read().defaultBoard ?? "" }
  open func setDefaultLeaderboardIdentifier(_ id: String, completionHandler done: (((any Error)?) -> Void)? = nil) { answer(done) { try Box.change { $0.defaultBoard = id } } }
  open func setDefaultLeaderboardIdentifier(_ id: String) async throws { try Box.change { $0.defaultBoard = id } }
  /// There is no server that could sign who the player is
  open func generateIdentityVerificationSignature(completionHandler done: ((URL?, Data?, Data?, UInt64, (any Error)?) -> Void)? = nil) { fetchItems(forIdentityVerificationSignature: done) }
  open func fetchItems(forIdentityVerificationSignature done: ((URL?, Data?, Data?, UInt64, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { done?(nil, nil, nil, 0, GKError(.communicationsFailure)) } }
  open func fetchItemsForIdentityVerificationSignature() async throws -> (URL, Data, Data, UInt64) { throw GKError(.communicationsFailure) }
  open func register(_ listener: any GKLocalPlayerListener) { if !listeners.contains(where: { $0 === listener }) { listeners.append(listener) } }
  open func unregisterListener(_ listener: any GKLocalPlayerListener) { listeners.removeAll { $0 === listener } }
  open func unregisterAllListeners() { listeners = [] }

  // MARK: Saved games
  open func saveGameData(_ data: Data, withName name: String, completionHandler done: ((GKSavedGame?, (any Error)?) -> Void)? = nil) { answer(done) { try save(data, name) } }
  open func saveGameData(_ data: Data, withName name: String) async throws -> GKSavedGame { try save(data, name) }
  private func save(_ data: Data, _ name: String) throws -> GKSavedGame {
    try Box.change { box in
      let game = Box.Game(id: box.games.first { $0.name == name }?.id ?? UUID().uuidString, name: name, date: Date()); try FileManager.default.createDirectory(at: Box.folder, withIntermediateDirectories: true); try data.write(to: Box.folder.appendingPathComponent(game.id), options: .atomic)
      box.games.removeAll { $0.name == name }; box.games.append(game); return GKSavedGame(game)
    }
  }
  open func fetchSavedGames(completionHandler done: (([GKSavedGame]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return Box.read().games.map(GKSavedGame.init) } }
  open func fetchSavedGames() async throws -> [GKSavedGame] { try Box.signedIn(); return Box.read().games.map(GKSavedGame.init) }
  open func deleteSavedGames(withName name: String, completionHandler done: (((any Error)?) -> Void)? = nil) { answer(done) { try delete(name) } }
  open func deleteSavedGames(withName name: String) async throws { try delete(name) }
  private func delete(_ name: String) throws { try Box.change { box in for game in box.games where game.name == name { try? FileManager.default.removeItem(at: Box.folder.appendingPathComponent(game.id)) }; box.games.removeAll { $0.name == name } } }
  /// One device saves here, so two versions never compete
  open func resolveConflictingSavedGames(_ games: [GKSavedGame], with data: Data, completionHandler done: (([GKSavedGame]?, (any Error)?) -> Void)? = nil) { answer(done) { guard let name = games.first?.name else { throw GKError(.invalidParameter) }; return [try save(data, name)] } }
}
open class GKSavedGame: NSObject, NSCopying, @unchecked Sendable {
  let game: Box.Game
  init(_ game: Box.Game) { self.game = game }
  open var name: String? { game.name }
  open var modificationDate: Date? { game.date }
  open var deviceName: String? { UIDevice.current.name }
  open func loadData(completionHandler done: ((Data?, (any Error)?) -> Void)? = nil) { answer(done) { try Data(contentsOf: Box.folder.appendingPathComponent(game.id)) } }
  open func loadData() async throws -> Data { try Data(contentsOf: Box.folder.appendingPathComponent(game.id)) }
  public func copy(with zone: NSZone? = nil) -> Any { self }
}
extension Notification.Name { public static let GKPlayerAuthenticationDidChangeNotificationName = Notification.Name("GKPlayerAuthenticationDidChangeNotificationName") }

// MARK: Leaderboards

open class GKLeaderboard: NSObject, @unchecked Sendable {
  public enum PlayerScope: Int, Sendable { case global, friendsOnly }
  public enum TimeScope: Int, Sendable { case today, week, allTime }
  public enum LeaderboardType: Int, Sendable { case classic, recurring }
  open class Entry: NSObject, @unchecked Sendable {
    let saved: Box.Score, place: Int
    init(_ saved: Box.Score, _ place: Int) { self.saved = saved; self.place = place }
    open var player: GKPlayer { GKLocalPlayer.local }
    open var rank: Int { place }
    open var score: Int { saved.value }
    open var formattedScore: String { NumberFormatter.localizedString(from: NSNumber(value: saved.value), number: .decimal) }
    open var context: Int { saved.context }
    open var date: Date { saved.date }
  }
  public internal(set) var baseLeaderboardID = ""
  open var identifier: String? { get { baseLeaderboardID.isEmpty ? nil : baseLeaderboardID } set { baseLeaderboardID = newValue ?? "" } }
  open var title: String? { baseLeaderboardID.split(separator: ".").last.map(String.init) }
  open var type: LeaderboardType { .classic }
  open var groupIdentifier: String? { nil }
  open var startDate: Date? { nil }
  open var nextStartDate: Date? { nil }
  open var duration: TimeInterval { 0 }
  open var playerScope = PlayerScope.global, timeScope = TimeScope.allTime, range = NSRange(location: 1, length: 25)
  public private(set) var scores: [GKScore]?, localPlayerScore: GKScore?
  open var maxRange: Int { scores?.count ?? 0 }
  open var isLoading: Bool { false }
  public override init() {}
  public init(players: [GKPlayer]) {}
  init(_ id: String) { baseLeaderboardID = id }
  /// The boards with these names, or all that have a score
  open class func loadLeaderboards(IDs: [String]?, completionHandler done: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { answer(done) { try boards(IDs) } }
  open class func loadLeaderboards(IDs: [String]?) async throws -> [GKLeaderboard] { try boards(IDs) }
  open class func loadLeaderboards(completionHandler done: (([GKLeaderboard]?, (any Error)?) -> Void)? = nil) { answer(done) { try boards(nil) } }
  private class func boards(_ ids: [String]?) throws -> [GKLeaderboard] { try Box.signedIn(); return (ids ?? Set(Box.read().scores.map(\.board)).sorted()).map(GKLeaderboard.init) }
  open func loadPreviousOccurrence(completionHandler done: @escaping (GKLeaderboard?, (any Error)?) -> Void) { DispatchQueue.main.async { done(nil, nil) } }
  open func loadImage(completionHandler done: ((UIImage?, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { done?(nil, GKError(.communicationsFailure)) } }
  open class func submitScore(_ score: Int, context: Int, player: GKPlayer, leaderboardIDs: [String], completionHandler done: @escaping ((any Error)?) -> Void) { answer(done) { try add(score, context, leaderboardIDs) } }
  open class func submitScore(_ score: Int, context: Int, player: GKPlayer, leaderboardIDs: [String]) async throws { try add(score, context, leaderboardIDs) }
  open func submitScore(_ score: Int, context: Int, player: GKPlayer, completionHandler done: @escaping ((any Error)?) -> Void) { answer(done) { try Self.add(score, context, [baseLeaderboardID]) } }
  open func submitScore(_ score: Int, context: Int, player: GKPlayer) async throws { try Self.add(score, context, [baseLeaderboardID]) }
  static func add(_ score: Int, _ context: Int, _ ids: [String]) throws { try Box.change { box in for id in ids { box.scores.append(.init(board: id, value: score, context: context, date: Date())) } } }
  /// The best score in some time, as Game Center keeps one entry for each player
  private func best(_ time: TimeScope) -> Entry? {
    let from: Date = time == .allTime ? .distantPast : time == .week ? Date(timeIntervalSinceNow: -7 * 86400) : Calendar.current.startOfDay(for: Date())
    return Box.read().scores.filter { $0.board == baseLeaderboardID && $0.date >= from }.max { $0.value < $1.value }.map { Entry($0, 1) }
  }
  open func loadEntries(for scope: PlayerScope, timeScope: TimeScope, range: NSRange, completionHandler done: @escaping (Entry?, [Entry]?, Int, (any Error)?) -> Void) {
    let result = Result { try entries(timeScope, range) }; DispatchQueue.main.async { switch result { case .success(let (mine, all, count)): done(mine, all, count, nil); case .failure(let error): done(nil, nil, 0, error) } }
  }
  open func loadEntries(for scope: PlayerScope, timeScope: TimeScope, range: NSRange) async throws -> (Entry?, [Entry], Int) { try entries(timeScope, range) }
  private func entries(_ time: TimeScope, _ range: NSRange) throws -> (Entry?, [Entry], Int) { try Box.signedIn(); guard range.location >= 1 else { throw GKError(.invalidParameter) }; let mine = best(time); return (mine, range.location == 1 && range.length > 0 ? mine.map { [$0] } ?? [] : [], mine == nil ? 0 : 1) }
  open func loadEntries(for players: [GKPlayer], timeScope: TimeScope, completionHandler done: @escaping (Entry?, [Entry]?, (any Error)?) -> Void) {
    let result = Result { try entries(timeScope, NSRange(location: 1, length: 1)) }, me = players.contains { $0 === GKLocalPlayer.local }; DispatchQueue.main.async { switch result { case .success(let (mine, all, _)): done(mine, me ? all : [], nil); case .failure(let error): done(nil, nil, error) } }
  }
  open func loadEntries(for players: [GKPlayer], timeScope: TimeScope) async throws -> (Entry?, [Entry]) { let (mine, all, _) = try entries(timeScope, NSRange(location: 1, length: 1)); return (mine, players.contains { $0 === GKLocalPlayer.local } ? all : []) }
  open func loadScores(completionHandler done: (([GKScore]?, (any Error)?) -> Void)? = nil) {
    answer(done) { let (mine, _, _) = try entries(timeScope, range); let score = mine.map { one in let new = GKScore(leaderboardIdentifier: baseLeaderboardID); new.value = Int64(one.score); new.context = UInt64(one.context); new.stamp = one.date; new.place = 1; return new }; localPlayerScore = score; scores = score.map { [$0] } ?? []; return scores! }
  }
}
open class GKLeaderboardScore: NSObject, @unchecked Sendable { open var player: GKPlayer = GKLocalPlayer.local, value = 0, context = 0, leaderboardID = "" }
open class GKLeaderboardSet: NSObject, @unchecked Sendable {
  open var title: String { "" }
  open var identifier: String?
  open var groupIdentifier: String? { nil }
  open class func loadLeaderboardSets(completionHandler done: (([GKLeaderboardSet]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return [] } }
  open func loadLeaderboards(handler done: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { answer(done) { try Box.signedIn(); return [] } }
  open func loadImage(completionHandler done: ((UIImage?, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { done?(nil, GKError(.communicationsFailure)) } }
}
open class GKScore: NSObject, @unchecked Sendable {
  var stamp = Date(), place = 0
  open var leaderboardIdentifier: String, value: Int64 = 0, context: UInt64 = 0, shouldSetDefaultLeaderboard = false
  public let player: GKPlayer
  open var date: Date { stamp }
  open var rank: Int { place }
  open var formattedValue: String? { NumberFormatter.localizedString(from: NSNumber(value: value), number: .decimal) }
  public init(leaderboardIdentifier: String) { self.leaderboardIdentifier = leaderboardIdentifier; player = GKLocalPlayer.local }
  public init(leaderboardIdentifier: String, player: GKPlayer) { self.leaderboardIdentifier = leaderboardIdentifier; self.player = player }
  open class func report(_ scores: [GKScore], withCompletionHandler done: (((any Error)?) -> Void)? = nil) { answer(done) { for score in scores { try GKLeaderboard.add(Int(score.value), Int(truncatingIfNeeded: score.context), [score.leaderboardIdentifier]) } } }
  open func report(completionHandler done: (((any Error)?) -> Void)? = nil) { Self.report([self], withCompletionHandler: done) }
}

// MARK: Achievements

open class GKAchievement: NSObject, @unchecked Sendable {
  open var identifier = "", percentComplete = 0.0, showsCompletionBanner = false
  public internal(set) var lastReportedDate = Date()
  public let player: GKPlayer
  open var isCompleted: Bool { percentComplete >= 100 }
  public override init() { player = GKLocalPlayer.local }
  public init(identifier: String) { self.identifier = identifier; player = GKLocalPlayer.local }
  public init(identifier: String, player: GKPlayer) { self.identifier = identifier; self.player = player }
  static func all() throws -> [GKAchievement] { try Box.signedIn(); return Box.read().achievements.map { let new = GKAchievement(identifier: $0.id); new.percentComplete = $0.percent; new.lastReportedDate = $0.date; return new } }
  open class func loadAchievements(completionHandler done: (([GKAchievement]?, (any Error)?) -> Void)? = nil) { answer(done, all) }
  open class func loadAchievements() async throws -> [GKAchievement] { try all() }
  open class func report(_ achievements: [GKAchievement], withCompletionHandler done: (((any Error)?) -> Void)? = nil) { answer(done) { try save(achievements) } }
  open class func report(_ achievements: [GKAchievement]) async throws { try save(achievements) }
  open class func resetAchievements(completionHandler done: (((any Error)?) -> Void)? = nil) { answer(done) { try Box.change { $0.achievements = [] } } }
  open class func resetAchievements() async throws { try Box.change { $0.achievements = [] } }
  /// Progress never goes down
  private class func save(_ list: [GKAchievement]) throws {
    let news: [GKAchievement] = try Box.change { box in
      try list.filter { one in
        guard !one.identifier.isEmpty else { throw GKError(.invalidParameter) }; one.lastReportedDate = Date(); let old = box.achievements.firstIndex { $0.id == one.identifier }, before = old.map { box.achievements[$0].percent } ?? 0
        guard one.percentComplete > before else { return false }; let new = Box.Achievement(id: one.identifier, percent: min(100, one.percentComplete), date: Date()); if let old { box.achievements[old] = new } else { box.achievements.append(new) }; return before < 100 && one.isCompleted
      }
    }
    for one in news where one.showsCompletionBanner { DispatchQueue.main.async { GKNotificationBanner.show(withTitle: "Achievement Earned", message: one.identifier.split(separator: ".").last.map(String.init), completionHandler: nil) } }
  }
}
/// Names of achievements come from App Store Connect, so only the ones that have been reported can be listed
open class GKAchievementDescription: NSObject, @unchecked Sendable {
  public let identifier: String
  init(_ id: String) { identifier = id }
  open var title: String { identifier.split(separator: ".").last.map(String.init) ?? identifier }
  open var achievedDescription: String { "" }
  open var unachievedDescription: String { "" }
  open var maximumPoints: Int { 0 }
  open var isHidden: Bool { false }
  open var isReplayable: Bool { false }
  open var rarityPercent: Double? { nil }
  open var groupIdentifier: String? { nil }
  open class func loadAchievementDescriptions(completionHandler done: (([GKAchievementDescription]?, (any Error)?) -> Void)? = nil) { answer(done) { try Box.signedIn(); return Box.read().achievements.map { GKAchievementDescription($0.id) } } }
  open class func loadAchievementDescriptions() async throws -> [GKAchievementDescription] { try Box.signedIn(); return Box.read().achievements.map { GKAchievementDescription($0.id) } }
  open class func placeholderCompletedAchievementImage() -> UIImage { UIImage(systemName: "star.circle.fill") ?? UIImage() }
  open class func incompleteAchievementImage() -> UIImage { UIImage(systemName: "star.circle") ?? UIImage() }
  open func loadImage(completionHandler done: ((UIImage?, (any Error)?) -> Void)? = nil) { DispatchQueue.main.async { done?(Self.placeholderCompletedAchievementImage(), nil) } }
}

// MARK: What the player sees

@MainActor private func frontWindow() -> UIWindow? { GKAccessPoint.shared.parentWindow ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { !$0.isHidden } }

open class GKNotificationBanner: NSObject, @unchecked Sendable {
  open class func show(withTitle title: String?, message: String?, completionHandler: (() -> Void)? = nil) { show(withTitle: title, message: message, duration: 3, completionHandler: completionHandler) }
  open class func show(withTitle title: String?, message: String?, duration: TimeInterval, completionHandler: (() -> Void)? = nil) {
    DispatchQueue.main.async { MainActor.assumeIsolated {
      guard let window = frontWindow() else { completionHandler?(); return }
      let card = UIView(), words = UILabel(), text = NSMutableAttributedString(string: title ?? "", attributes: [.font: UIFont.systemFont(ofSize: 15, weight: .semibold), .foregroundColor: UIColor.label]); if let message { text.append(NSAttributedString(string: (title == nil ? "" : "\n") + message, attributes: [.font: UIFont.systemFont(ofSize: 13), .foregroundColor: UIColor.secondaryLabel])) }
      words.numberOfLines = 0; words.textAlignment = .center; words.attributedText = text; let size = words.sizeThatFits(CGSize(width: window.bounds.width - 100, height: 200)), wide = max(180, size.width + 48)
      card.frame = CGRect(x: (window.bounds.width - wide) / 2, y: window.safeAreaInsets.top + 8, width: wide, height: size.height + 20); words.frame = CGRect(x: 24, y: 10, width: wide - 48, height: size.height); card.backgroundColor = .secondarySystemBackground; card.layer.cornerRadius = card.bounds.height / 2; card.layer.shadowOpacity = 0.15; card.layer.shadowRadius = 10
      card.addSubview(words); window.addSubview(card); card.transform = CGAffineTransform(translationX: 0, y: -card.frame.maxY)
      UIView.animate(withDuration: 0.35) { card.transform = .identity }
      DispatchQueue.main.asyncAfter(deadline: .now() + duration) { UIView.animate(withDuration: 0.35, animations: { card.transform = CGAffineTransform(translationX: 0, y: -card.frame.maxY) }) { _ in card.removeFromSuperview(); completionHandler?() } }
    } }
  }
}
open class GKAccessPoint: NSObject, @unchecked Sendable {
  public enum Location: Int, Sendable { case topLeading, topTrailing, bottomLeading, bottomTrailing }
  public static let shared = GKAccessPoint()
  open var location = Location.topLeading { didSet { place() } }
  open var showHighlights = false
  open var isActive = false { didSet { place() } }
  open weak var parentWindow: UIWindow? { didSet { place() } }
  @MainActor private lazy var button: UIButton = {
    let button = UIButton(type: .custom, primaryAction: UIAction { [weak self] _ in self?.trigger {} }); button.backgroundColor = .secondarySystemBackground; button.layer.cornerRadius = 22; button.layer.shadowOpacity = 0.2; button.layer.shadowRadius = 6; button.accessibilityLabel = "Game Center"
    button.setImage(UIImage(systemName: "gamecontroller.fill"), for: .normal); return button
  }()
  open var isVisible: Bool { isActive && GKLocalPlayer.local.isAuthenticated && !isPresentingGameCenter }
  public internal(set) var isPresentingGameCenter = false { didSet { place() } }
  public private(set) var frameInScreenCoordinates = CGRect.zero
  private func place() {
    DispatchQueue.main.async { [self] in MainActor.assumeIsolated {
      guard isVisible, let window = frontWindow() else { button.removeFromSuperview(); frameInScreenCoordinates = .zero; return }
      let safe = window.safeAreaInsets, right = location == .topTrailing || location == .bottomTrailing, low = location == .bottomLeading || location == .bottomTrailing
      button.frame = CGRect(x: right ? window.bounds.width - 60 : 16, y: low ? window.bounds.height - safe.bottom - 52 : safe.top + 8, width: 44, height: 44); window.addSubview(button); frameInScreenCoordinates = button.frame
    } }
  }
  private func show(_ state: GKGameCenterViewControllerState, _ board: String?, _ done: (() -> Void)?) {
    DispatchQueue.main.async { [self] in MainActor.assumeIsolated {
      guard var top = frontWindow()?.rootViewController else { done?(); return }; while let next = top.presentedViewController { top = next }
      let page = GKGameCenterViewController(state: state); page.leaderboardIdentifier = board; page.closed = { [weak self] in self?.isPresentingGameCenter = false }; isPresentingGameCenter = true; top.present(page, animated: UIView.areAnimationsEnabled) { done?() }
    } }
  }
  open func trigger(handler: @escaping () -> Void) { show(.default, nil, handler) }
  open func trigger(state: GKGameCenterViewControllerState, handler: @escaping () -> Void) { show(state, nil, handler) }
  open func trigger(achievementID: String, handler: (() -> Void)? = nil) { show(.achievements, nil, handler) }
  open func trigger(leaderboardID: String, playerScope: GKLeaderboard.PlayerScope, timeScope: GKLeaderboard.TimeScope, handler: (() -> Void)? = nil) { show(.leaderboards, leaderboardID, handler) }
  open func trigger(leaderboardSetID: String, handler: (() -> Void)? = nil) { show(.leaderboards, nil, handler) }
  open func trigger(player: GKPlayer, handler: (() -> Void)? = nil) { show(.localPlayerProfile, nil, handler) }
}
/// The player, their best scores and their achievements
@preconcurrency @MainActor open class GKGameCenterViewController: UINavigationController, @unchecked Sendable {
  open weak var gameCenterDelegate: (any GKGameCenterControllerDelegate)?
  open var viewState = GKGameCenterViewControllerState.default, leaderboardIdentifier: String?, leaderboardTimeScope = GKLeaderboard.TimeScope.allTime
  var closed: (() -> Void)?
  private var ready = false
  public convenience init(state: GKGameCenterViewControllerState) { self.init(nibName: nil, bundle: nil); viewState = state }
  public convenience init(leaderboard: GKLeaderboard, playerScope: GKLeaderboard.PlayerScope) { self.init(state: .leaderboards); leaderboardIdentifier = leaderboard.baseLeaderboardID }
  public convenience init(leaderboardID: String, playerScope: GKLeaderboard.PlayerScope, timeScope: GKLeaderboard.TimeScope) { self.init(state: .leaderboards); leaderboardIdentifier = leaderboardID; leaderboardTimeScope = timeScope }
  public convenience init(leaderboardSetID: String) { self.init(state: .leaderboards) }
  public convenience init(achievementID: String) { self.init(state: .achievements) }
  public convenience init(player: GKPlayer) { self.init(state: .localPlayerProfile) }
  open override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated); guard !ready else { return }; ready = true
    let page = Page(viewState, leaderboardIdentifier); page.navigationItem.rightBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.finish() }); setViewControllers([page], animated: false)
  }
  open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); if isBeingDismissed || presentingViewController == nil { closed?(); closed = nil } }
  private func finish() { if let gameCenterDelegate { gameCenterDelegate.gameCenterViewControllerDidFinish(self) } else { dismiss(animated: true) } }
}
@MainActor private final class Page: UITableViewController {
  private var groups: [(String, [(String, String)])] = []
  init(_ state: GKGameCenterViewControllerState, _ board: String?) {
    super.init(style: .insetGrouped); title = state == .achievements ? "Achievements" : state == .leaderboards ? "Leaderboards" : "Game Center"
    let box = Box.read(), boards = Set(box.scores.map(\.board)).filter { board == nil || $0 == board }.sorted(), short = { (id: String) in id.split(separator: ".").last.map(String.init) ?? id }, all = state != .achievements && state != .leaderboards
    if all { groups.append(("", [(GKLocalPlayer.local.isAuthenticated ? GKLocalPlayer.local.alias : "Not signed in", "")])) }
    if all || state == .leaderboards { groups.append(("Leaderboards", boards.map { id in (short(id), NumberFormatter.localizedString(from: NSNumber(value: box.scores.filter { $0.board == id }.map(\.value).max() ?? 0), number: .decimal)) })) }
    if all || state == .achievements { groups.append(("Achievements", box.achievements.map { (short($0.id), "\(Int($0.percent))%") })) }
  }
  required init?(coder: NSCoder) { nil }
  override func numberOfSections(in tableView: UITableView) -> Int { groups.count }
  override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { max(1, groups[section].1.count) }
  override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { groups[section].0.isEmpty ? nil : groups[section].0 }
  override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .value1, reuseIdentifier: nil), rows = groups[indexPath.section].1; cell.selectionStyle = .none
    if rows.isEmpty { cell.textLabel?.text = "None yet"; cell.textLabel?.textColor = .secondaryLabel } else { cell.textLabel?.text = rows[indexPath.row].0; cell.detailTextLabel?.text = rows[indexPath.row].1 }; return cell
  }
}
