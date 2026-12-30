// The names of Apple's GameKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("GameKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class GKLocalPlayer: GKPlayer, @unchecked Sendable {
  public static let local: GKLocalPlayer = GKLocalPlayer()
  open var authenticateHandler: ((UIViewController?, (any Error)?) -> Void)? = nil
  open var isAuthenticated: Bool = false
  open var isUnderage: Bool = false
  open var isMultiplayerGamingRestricted: Bool = false
  open var isPersonalizedCommunicationRestricted: Bool = false
  open var isPresentingFriendRequestViewController: Bool = false
  open var friends: [String]? = nil
  open func fetchItems(forIdentityVerificationSignature: ((URL?, Data?, Data?, UInt64, (any Error)?) -> Void)? = nil) {  }
  open func loadFriendsAuthorizationStatus(_ a: @escaping (GKFriendsAuthorizationStatus, (any Error)?) -> Void) { a(.notDetermined, _unavailable()) }
  open func loadFriends(_ a: @escaping ([GKPlayer]?, (any Error)?) -> Void) { a(nil, _unavailable()) }
  open func loadFriends(identifiedBy: [String], completionHandler: @escaping ([GKPlayer]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func loadChallengableFriends(completionHandler: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func loadRecentPlayers(completionHandler: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func presentFriendRequestCreator(from: UIViewController) throws { throw _unavailable() }
  open func loadDefaultLeaderboardIdentifier(completionHandler: ((String?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func setDefaultLeaderboardIdentifier(_ a: String, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func register(_ a: any GKLocalPlayerListener) {  }
  open func unregisterAllListeners() {  }
  open func unregisterListener(_ a: any GKLocalPlayerListener) {  }
  open func saveGameData(_ a: Data, withName: String, completionHandler: ((GKSavedGame?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func fetchSavedGames(completionHandler: (([GKSavedGame]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func resolveConflictingSavedGames(_ a: [GKSavedGame], with: Data, completionHandler: (([GKSavedGame]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func deleteSavedGames(withName: String, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func authenticate(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func generateIdentityVerificationSignature(completionHandler: ((URL?, Data?, Data?, UInt64, (any Error)?) -> Void)? = nil) { completionHandler?(nil, nil, nil, 0, _unavailable()) }
  open func loadDefaultLeaderboardCategoryID(completionHandler: ((String?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func loadFriendPlayers(completionHandler: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func loadFriendsObsoleted(completionHandler: (([String]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func setDefaultLeaderboardCategoryID(_ a: String?, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
}
public enum GKFriendsAuthorizationStatus: Int, Sendable {
  case authorized
  case denied
  case notDetermined
  case restricted
}
open class GKSavedGame: NSObject, @unchecked Sendable {
  open var name: String? = nil
  open var modificationDate: Date? = nil
  open var deviceName: String? = nil
  open func loadData(completionHandler: ((Data?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
}
public protocol GKSavedGameListener: NSObjectProtocol {
  func player(_ a: GKPlayer, hasConflictingSavedGames: [GKSavedGame])
  func player(_ a: GKPlayer, didModifySavedGame: GKSavedGame)
}
extension GKSavedGameListener {
  public func player(_ a: GKPlayer, hasConflictingSavedGames: [GKSavedGame]) {  }
  public func player(_ a: GKPlayer, didModifySavedGame: GKSavedGame) {  }
}
open class GKPlayer: GKBasePlayer, @unchecked Sendable {
  open var gamePlayerID: String = ""
  open var teamPlayerID: String = ""
  open var alias: String = ""
  open var isInvitable: Bool = false
  open var isFriend: Bool = false
  open var guestIdentifier: String? = nil
  open func scopedIDsArePersistent() -> Bool { false }
  open func loadPhoto(for a: GKPlayer.PhotoSize, withCompletionHandler: ((UIImage?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
  public static func anonymousGuestPlayer(withIdentifier: String) -> Self { _missing("anonymousGuestPlayer") }
  public static func loadPlayers(forIdentifiers: [String], withCompletionHandler: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
}
extension GKPlayer { public enum PhotoSize: Int, Sendable {
  case small
  case normal
} }
open class GKBasePlayer: NSObject, @unchecked Sendable {
  open var displayName: String? = nil
  open var playerID: String? = nil
}
public protocol GKLocalPlayerListener: GKChallengeListener, GKInviteEventListener, GKTurnBasedEventListener, GKSavedGameListener, GKGameActivityListener {
}
open class GKAccessPoint: NSObject, @unchecked Sendable {
  public static let shared: GKAccessPoint = GKAccessPoint()
  open var location: GKAccessPoint.Location = .bottomLeading
  open var frameInScreenCoordinates: CGRect = .zero
  open var parentWindow: UIWindow? = nil
  open var isActive: Bool = false
  open var isPresentingGameCenter: Bool = false
  open var isVisible: Bool = false
  open var showHighlights: Bool = false
  open var isFocused: Bool = false
  open func trigger(handler: @escaping () -> Void) { handler() }
  open func trigger(state: GKGameCenterViewControllerState, handler: @escaping () -> Void) { handler() }
  open func trigger(player: GKPlayer, handler: (() -> Void)? = nil) { handler?() }
  open func trigger(achievementID: String, handler: (() -> Void)? = nil) { handler?() }
  open func trigger(leaderboardID: String, playerScope: GKLeaderboard.PlayerScope, timeScope: GKLeaderboard.TimeScope, handler: (() -> Void)? = nil) { handler?() }
  open func trigger(leaderboardSetID: String, handler: (() -> Void)? = nil) { handler?() }
  open func trigger(challengeDefinitionID: String, handler: (() -> Void)? = nil) { handler?() }
  open func trigger(gameActivity: GKGameActivity, handler: (() -> Void)? = nil) { handler?() }
  open func trigger(gameActivityDefinitionID: String, handler: (() -> Void)? = nil) { handler?() }
  open func triggerForArcade(handler: (() -> Void)? = nil) { handler?() }
  open func triggerForChallenges(handler: (() -> Void)? = nil) { handler?() }
  open func triggerForFriending(handler: (() -> Void)? = nil) { handler?() }
  open func triggerForPlayTogether(handler: (() -> Void)? = nil) { handler?() }
}
extension GKAccessPoint { public enum Location: Int, Sendable {
  case bottomLeading
  case bottomTrailing
  case topLeading
  case topTrailing
} }
open class GKDialogController: NSObject, @unchecked Sendable {
  private static let _shared = GKDialogController()
  public static func shared() -> GKDialogController { _shared }
  open func dismiss(_ a: Any) {  }
}
public protocol GKViewController: NSObjectProtocol {
}
open class GKLeaderboard: NSObject, @unchecked Sendable {
  open var baseLeaderboardID: String = ""
  open var title: String? = nil
  open var type: GKLeaderboard.LeaderboardType = .classic
  open var groupIdentifier: String? = nil
  open var startDate: Date? = nil
  open var nextStartDate: Date? = nil
  open var duration: TimeInterval = 0
  open var category: String? = nil
  open var identifier: String? = nil
  open var isLoading: Bool = false
  open var localPlayerScore: GKScore? = nil
  open var maxRange: Int = 0
  open var playerScope: GKLeaderboard.PlayerScope = .global
  open var range: NSRange = NSRange()
  open var scores: [GKScore]? = nil
  open var timeScope: GKLeaderboard.TimeScope = .today
  open var activityIdentifier: String = ""
  open var activityProperties: [String : String] = [:]
  open var isHidden: Bool = false
  open var leaderboardDescription: String = ""
  open var releaseState: GKReleaseState = []
  public convenience init?(playerIDs: [String]? = nil) { self.init() }
  public convenience init(players: [GKPlayer]) { self.init() }
  public static func loadLeaderboards(IDs: [String]? = nil, completionHandler: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func loadPreviousOccurrence(completionHandler: @escaping (GKLeaderboard?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func loadImage(completionHandler: ((UIImage?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func submitScore(_ a: Int, context: Int, player: GKPlayer, leaderboardIDs: [String], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func submitScore(_ a: Int, context: Int, player: GKPlayer, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func loadEntries(for a: GKLeaderboard.PlayerScope, timeScope: GKLeaderboard.TimeScope, range: NSRange, completionHandler: @escaping (GKLeaderboard.Entry?, [GKLeaderboard.Entry]?, Int, (any Error)?) -> Void) { completionHandler(nil, nil, 0, _unavailable()) }
  open func loadEntries(for a: [GKPlayer], timeScope: GKLeaderboard.TimeScope, completionHandler: @escaping (GKLeaderboard.Entry?, [GKLeaderboard.Entry]?, (any Error)?) -> Void) { completionHandler(nil, nil, _unavailable()) }
  public static func setDefault(_ a: String?, withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  public static func loadCategories(completionHandler: (([String]?, [String]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, nil, _unavailable()) }
  public static func loadLeaderboards(completionHandler: (([GKLeaderboard]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func loadScores(completionHandler: (([GKScore]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
}
extension GKLeaderboard { public enum LeaderboardType: Int, Sendable {
  case classic
  case recurring
} }
extension GKLeaderboard { public enum PlayerScope: Int, Sendable {
  case global
  case friendsOnly
} }
extension GKLeaderboard { public enum TimeScope: Int, Sendable {
  case today
  case week
  case allTime
} }
extension GKLeaderboard { open class Entry: NSObject, @unchecked Sendable {
  open var context: Int = 0
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var formattedScore: String = ""
  private var _player: GKPlayer?; open var player: GKPlayer { get { if let it = _player { return it }; let it: GKPlayer = GKPlayer(); _player = it; return it } set { _player = newValue } }
  open var rank: Int = 0
  open var score: Int = 0
  open func challengeComposeController(withMessage: String? = nil, players: [GKPlayer]? = nil, completion: GKChallengeComposeHandler? = nil) -> UIViewController { _missing("challengeComposeController") }
  open func challengeComposeController(withMessage: String? = nil, players: [GKPlayer]? = nil, completionHandler: GKChallengeComposeCompletionBlock? = nil) -> UIViewController { _missing("challengeComposeController") }
} }
public typealias GKChallengeComposeHandler = (UIViewController, Bool, [String]?) -> Void
open class GKLeaderboardSet: NSObject, @unchecked Sendable {
  open var title: String = ""
  open var identifier: String? = nil
  open var groupIdentifier: String? = nil
  open func loadImage(completionHandler: ((UIImage?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func loadLeaderboardSets(completionHandler: (([GKLeaderboardSet]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func loadLeaderboards(handler: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { handler(nil, _unavailable()) }
  open func loadLeaderboards(completionHandler: (([GKLeaderboard]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
}
open class GKLeaderboardScore: NSObject, @unchecked Sendable {
  open var context: Int = 0
  open var leaderboardID: String = ""
  private var _player: GKPlayer?; open var player: GKPlayer { get { if let it = _player { return it }; let it: GKPlayer = GKPlayer(); _player = it; return it } set { _player = newValue } }
  open var value: Int = 0
}
open class GKAchievement: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  private var _player: GKPlayer?; open var player: GKPlayer { get { if let it = _player { return it }; let it: GKPlayer = GKPlayer(); _player = it; return it } set { _player = newValue } }
  open var percentComplete: Double = 0
  open var isCompleted: Bool = false
  open var lastReportedDate: Date = Date(timeIntervalSince1970: 0)
  open var showsCompletionBanner: Bool = false
  open var isHidden: Bool = false
  open var playerID: String? = nil
  public convenience init(identifier: String) { self.init(); self.identifier = identifier }
  public convenience init(identifier: String, player: GKPlayer) { self.init(); self.identifier = identifier; self.player = player }
  public convenience init?(identifier: String? = nil, forPlayer: String) { self.init() }
  public static func loadAchievements(completionHandler: (([GKAchievement]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func report(_ a: [GKAchievement], withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  public static func report(_ a: [GKAchievement], withEligibleChallenges: [GKChallenge], withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  public static func resetAchievements(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func selectChallengeablePlayers(_ a: [GKPlayer], withCompletionHandler: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
  open func challengeComposeController(withMessage: String? = nil, players: [GKPlayer], completion: GKChallengeComposeHandler? = nil) -> UIViewController { _missing("challengeComposeController") }
  open func challengeComposeController(withMessage: String? = nil, players: [GKPlayer], completionHandler: GKChallengeComposeCompletionBlock? = nil) -> UIViewController { _missing("challengeComposeController") }
  open func challengeComposeController(withPlayers: [String]? = nil, message: String? = nil, completionHandler: GKChallengeComposeCompletionBlock? = nil) -> UIViewController? { nil }
  open func issueChallenge(toPlayers: [String]? = nil, message: String? = nil) {  }
  open func report(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func selectChallengeablePlayerIDs(_ a: [String]?, withCompletionHandler: (([String]?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
}
open class GKAchievementDescription: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var title: String = ""
  open var unachievedDescription: String = ""
  open var achievedDescription: String = ""
  open var maximumPoints: Int = 0
  open var isHidden: Bool = false
  open var isReplayable: Bool = false
  open var rarityPercent: Double? = nil
  open var groupIdentifier: String? = nil
  open var activityIdentifier: String = ""
  open var activityProperties: [String : String] = [:]
  open var releaseState: GKReleaseState = []
  public static func loadAchievementDescriptions(completionHandler: (([GKAchievementDescription]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func incompleteAchievementImage() -> UIImage { UIImage() }
  public static func placeholderCompletedAchievementImage() -> UIImage { UIImage() }
  open func loadImage(completionHandler: ((UIImage?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
}
open class GKChallengeDefinition: NSObject, @unchecked Sendable {
  open var title: String = ""
  open var details: String? = nil
  open var durationOptions: [DateComponents] = []
  open var isRepeatable: Bool = false
  open var leaderboard: GKLeaderboard? = nil
  open var releaseState: GKReleaseState = []
  open var groupIdentifier: String? = nil
  open var identifier: String = ""
  open func loadImage(completionHandler: @escaping (UIImage?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func loadChallengeDefinitions(completionHandler: @escaping ([GKChallengeDefinition]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func hasActiveChallenges(completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
}
public struct GKReleaseState: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let prereleased = GKReleaseState(rawValue: 1 << 0)
  public static let released = GKReleaseState(rawValue: 1 << 1)
}
open class GKGameActivity: NSObject, @unchecked Sendable {
  private var _activityDefinition: GKGameActivityDefinition?; open var activityDefinition: GKGameActivityDefinition { get { if let it = _activityDefinition { return it }; let it: GKGameActivityDefinition = GKGameActivityDefinition(); _activityDefinition = it; return it } set { _activityDefinition = newValue } }
  open var state: GKGameActivity.State = .active
  open var achievements: Set<GKAchievement> = []
  open var leaderboardScores: Set<GKLeaderboardScore> = []
  open var partyCode: String? = nil
  open var partyURL: URL? = nil
  public static var validPartyCodeAlphabet: [String] { [] }
  open var duration: TimeInterval = 0
  open var startDate: Date? = nil
  open var endDate: Date? = nil
  open var creationDate: Date = Date(timeIntervalSince1970: 0)
  open var lastResumeDate: Date? = nil
  open var properties: [String : String] = [:]
  open var identifier: String = ""
  public convenience init(definition: GKGameActivityDefinition) { self.init() }
  public static func start(definition: GKGameActivityDefinition) throws -> GKGameActivity { throw _unavailable() }
  public static func start(definition: GKGameActivityDefinition, partyCode: String) throws -> GKGameActivity { throw _unavailable() }
  open func start() {  }
  open func pause() {  }
  open func resume() {  }
  open func end() {  }
  open func removeAchievements(_ a: [GKAchievement]) {  }
  open func progress(on: GKAchievement) -> Double { 0 }
  open func setProgress(on: GKAchievement, to: Double) {  }
  open func setAchievementCompleted(_ a: GKAchievement) {  }
  open func score(on: GKLeaderboard) -> GKLeaderboardScore? { nil }
  open func setScore(on: GKLeaderboard, to: Int) {  }
  open func setScore(on: GKLeaderboard, to: Int, context: Int) {  }
  open func removeScores(from: [GKLeaderboard]) {  }
  public static func isValidPartyCode(_ a: String) -> Bool { false }
  public static func checkPendingGameActivityExistence(completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  open func makeMatchRequest() -> GKMatchRequest? { nil }
  open func findMatch(completionHandler: @escaping (GKMatch?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func findPlayersForHostedMatch(completionHandler: @escaping ([GKPlayer]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
}
extension GKGameActivity { public enum State: UInt, Sendable {
  case active
  case ended
  case initialized
  case paused
} }
open class GKGameActivityDefinition: NSObject, @unchecked Sendable {
  open var title: String = ""
  open var details: String? = nil
  open var defaultProperties: [String : String] = [:]
  open var supportsPartyCode: Bool = false
  open var supportsUnlimitedPlayers: Bool = false
  open var playerRange: (any RangeExpression)? = nil
  open var playStyle: GKGameActivityPlayStyle = .asynchronous
  open var fallbackURL: URL? = nil
  open var releaseState: GKReleaseState = []
  open var identifier: String = ""
  open var groupIdentifier: String? = nil
  open func loadImage(completionHandler: @escaping (UIImage?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func loadGameActivityDefinitions(completionHandler: @escaping ([GKGameActivityDefinition]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func loadGameActivityDefinitions(IDs: [String]? = nil, completionHandler: @escaping ([GKGameActivityDefinition]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func loadAchievementDescriptions(completionHandler: @escaping ([GKAchievementDescription]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func loadLeaderboards(completionHandler: @escaping ([GKLeaderboard]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
}
public enum GKGameActivityPlayStyle: Int, Sendable {
  case asynchronous
  case synchronous
  case unspecified
}
public protocol GKGameActivityListener: NSObjectProtocol {
  func player(_ a: GKPlayer, wantsToPlay: GKGameActivity, completionHandler: @escaping (Bool) -> Void)
}
extension GKGameActivityListener {
  public func player(_ a: GKPlayer, wantsToPlay: GKGameActivity, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
}
open class GKMatchRequest: NSObject, @unchecked Sendable {
  open var minPlayers: Int = 0
  open var maxPlayers: Int = 0
  open var defaultNumberOfPlayers: Int = 0
  open var inviteMessage: String? = nil
  open var recipients: [GKPlayer]? = nil
  open var recipientResponseHandler: ((GKPlayer, GKInviteRecipientResponse) -> Void)? = nil
  open var queueName: String? = nil
  open var properties: [String : Any]? = nil
  open var recipientProperties: [GKPlayer : [String : Any]]? = nil
  open var playerGroup: Int = 0
  open var playerAttributes: UInt32 = 0
  open var inviteeResponseHandler: ((String, GKInviteeResponse) -> Void)? = nil
  open var playersToInvite: [String]? = nil
  open var restrictToAutomatch: Bool = false
  public static func maxPlayersAllowedForMatch(of: GKMatchType) -> Int { 0 }
}
public enum GKMatchType: UInt, Sendable {
  case peerToPeer
  case hosted
  case turnBased
}
public enum GKInviteRecipientResponse: Int, Sendable {
  case accepted
  case declined
  case failed
  case incompatible
  case unableToConnect
  case noAnswer
  public static var inviteeResponseAccepted: GKInviteRecipientResponse { .accepted }
  public static var inviteeResponseDeclined: GKInviteRecipientResponse { .accepted }
  public static var inviteeResponseFailed: GKInviteRecipientResponse { .accepted }
  public static var inviteeResponseIncompatible: GKInviteRecipientResponse { .accepted }
  public static var inviteeResponseNoAnswer: GKInviteRecipientResponse { .accepted }
  public static var inviteeResponseUnableToConnect: GKInviteRecipientResponse { .accepted }
}
public typealias GKInviteeResponse = GKInviteRecipientResponse
open class GKMatchmaker: NSObject, @unchecked Sendable {
  open var inviteHandler: ((GKInvite, [Any]?) -> Void)? = nil
  private static let _shared = GKMatchmaker()
  public static func shared() -> GKMatchmaker { _shared }
  open func match(for a: GKInvite, completionHandler: ((GKMatch?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func findMatch(for a: GKMatchRequest, withCompletionHandler: ((GKMatch?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
  open func findPlayers(forHostedRequest: GKMatchRequest, withCompletionHandler: (([GKPlayer]?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
  open func findMatchedPlayers(_ a: GKMatchRequest, withCompletionHandler: @escaping (GKMatchedPlayers?, (any Error)?) -> Void) { withCompletionHandler(nil, _unavailable()) }
  open func addPlayers(to: GKMatch, matchRequest: GKMatchRequest, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func finishMatchmaking(for a: GKMatch) {  }
  open func cancel() {  }
  open func cancelPendingInvite(to: GKPlayer) {  }
  open func queryActivity(completionHandler: ((Int, (any Error)?) -> Void)? = nil) { completionHandler?(0, _unavailable()) }
  open func queryPlayerGroupActivity(_ a: Int, withCompletionHandler: ((Int, (any Error)?) -> Void)? = nil) { withCompletionHandler?(0, _unavailable()) }
  open func queryQueueActivity(_ a: String, withCompletionHandler: ((Int, (any Error)?) -> Void)? = nil) { withCompletionHandler?(0, _unavailable()) }
  open func startBrowsingForNearbyPlayers(handler: ((GKPlayer, Bool) -> Void)? = nil) {  }
  open func stopBrowsingForNearbyPlayers() {  }
  open func startGroupActivity(playerHandler: @escaping (GKPlayer) -> Void) {  }
  open func stopGroupActivity() {  }
  open func cancelInvite(toPlayer: String) {  }
  open func findPlayers(forHostedMatchRequest: GKMatchRequest, withCompletionHandler: (([String]?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
  open func startBrowsingForNearbyPlayers(reachableHandler: ((String, Bool) -> Void)? = nil) { reachableHandler?("", false) }
}
open class GKMatchedPlayers: NSObject, @unchecked Sendable {
  open var players: [GKPlayer] = []
  open var properties: [String : Any]? = nil
  open var playerProperties: [GKPlayer : [String : Any]]? = nil
}
open class GKMatchmakerViewController: UINavigationController {
  private var _matchRequest: GKMatchRequest?; open var matchRequest: GKMatchRequest { get { if let it = _matchRequest { return it }; let it: GKMatchRequest = GKMatchRequest(); _matchRequest = it; return it } set { _matchRequest = newValue } }
  open var canStartWithMinimumPlayers: Bool = false
  open var matchmakingMode: GKMatchmakingMode = .`default`
  open var matchmakerDelegate: (any GKMatchmakerViewControllerDelegate)? = nil
  open var isHosted: Bool = false
  open var defaultInvitationMessage: String? = nil
  public convenience init?(matchRequest: GKMatchRequest) { self.init(); self.matchRequest = matchRequest }
  public convenience init?(invite: GKInvite) { self.init() }
  open func addPlayers(to: GKMatch) {  }
  open func setHostedPlayer(_ a: GKPlayer, didConnect: Bool) {  }
  open func setHostedPlayer(_ a: String, connected: Bool) {  }
  open func setHostedPlayerReady(_ a: String) {  }
}
public enum GKMatchmakingMode: Int, Sendable {
  case `default`
  case nearbyOnly
  case automatchOnly
  case inviteOnly
}
public protocol GKMatchmakerViewControllerDelegate: NSObjectProtocol {
  func matchmakerViewController(_ a: GKMatchmakerViewController, didFind: GKMatch)
  func matchmakerViewController(_ a: GKMatchmakerViewController, didFindHostedPlayers: [GKPlayer])
  func matchmakerViewController(_ a: GKMatchmakerViewController, getMatchPropertiesForRecipient: GKPlayer, withCompletionHandler: @escaping ([String : Any]) -> Void)
  func matchmakerViewControllerWasCancelled(_ a: GKMatchmakerViewController)
  func matchmakerViewController(_ a: GKMatchmakerViewController, didFailWithError: any Error)
  func matchmakerViewController(_ a: GKMatchmakerViewController, hostedPlayerDidAccept: GKPlayer)
  func matchmakerViewController(_ a: GKMatchmakerViewController, didFindPlayers: [String])
  func matchmakerViewController(_ a: GKMatchmakerViewController, didReceiveAcceptFromHostedPlayer: String)
}
extension GKMatchmakerViewControllerDelegate {
  public func matchmakerViewController(_ a: GKMatchmakerViewController, didFind: GKMatch) {  }
  public func matchmakerViewController(_ a: GKMatchmakerViewController, didFindHostedPlayers: [GKPlayer]) {  }
  public func matchmakerViewController(_ a: GKMatchmakerViewController, getMatchPropertiesForRecipient: GKPlayer, withCompletionHandler: @escaping ([String : Any]) -> Void) { withCompletionHandler([:]) }
  public func matchmakerViewControllerWasCancelled(_ a: GKMatchmakerViewController) {  }
  public func matchmakerViewController(_ a: GKMatchmakerViewController, didFailWithError: any Error) {  }
  public func matchmakerViewController(_ a: GKMatchmakerViewController, hostedPlayerDidAccept: GKPlayer) {  }
  public func matchmakerViewController(_ a: GKMatchmakerViewController, didFindPlayers: [String]) {  }
  public func matchmakerViewController(_ a: GKMatchmakerViewController, didReceiveAcceptFromHostedPlayer: String) {  }
}
public protocol GKInviteEventListener: NSObjectProtocol {
  func player(_ a: GKPlayer, didAccept: GKInvite)
  func player(_ a: GKPlayer, didRequestMatchWithRecipients: [GKPlayer])
  func player(_ a: GKPlayer, didRequestMatchWithPlayers: [String])
}
extension GKInviteEventListener {
  public func player(_ a: GKPlayer, didAccept: GKInvite) {  }
  public func player(_ a: GKPlayer, didRequestMatchWithRecipients: [GKPlayer]) {  }
  public func player(_ a: GKPlayer, didRequestMatchWithPlayers: [String]) {  }
}
open class GKInvite: NSObject, @unchecked Sendable {
  private var _sender: GKPlayer?; open var sender: GKPlayer { get { if let it = _sender { return it }; let it: GKPlayer = GKPlayer(); _sender = it; return it } set { _sender = newValue } }
  open var playerAttributes: UInt32 = 0
  open var playerGroup: Int = 0
  open var isHosted: Bool = false
  open var inviter: String = ""
}
open class GKMatch: NSObject, @unchecked Sendable {
  open weak var delegate: (any GKMatchDelegate)? = nil
  open var expectedPlayerCount: Int = 0
  open var players: [GKPlayer] = []
  open var properties: [String : Any]? = nil
  open var playerProperties: [GKPlayer : [String : Any]]? = nil
  open var playerIDs: [String]? = nil
  open func chooseBestHostingPlayer(completionHandler: @escaping (GKPlayer?) -> Void) { completionHandler(nil) }
  open func send(_ a: Data, to: [GKPlayer], dataMode: GKMatch.SendDataMode) throws { throw _unavailable() }
  open func sendData(toAllPlayers: Data, with: GKMatch.SendDataMode) throws { throw _unavailable() }
  open func voiceChat(withName: String) -> GKVoiceChat? { nil }
  open func disconnect() {  }
  open func rematch(completionHandler: ((GKMatch?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func chooseBestHostPlayer(completionHandler: @escaping (String?) -> Void) { completionHandler(nil) }
  open func send(_ a: Data, toPlayers: [String], with: GKMatch.SendDataMode) throws { throw _unavailable() }
}
public protocol GKMatchDelegate: NSObjectProtocol {
  func match(_ a: GKMatch, didReceive: Data, forRecipient: GKPlayer, fromRemotePlayer: GKPlayer)
  func match(_ a: GKMatch, didReceive: Data, fromRemotePlayer: GKPlayer)
  func match(_ a: GKMatch, player: GKPlayer, didChange: GKPlayerConnectionState)
  func match(_ a: GKMatch, didFailWithError: (any Error)?)
  func match(_ a: GKMatch, shouldReinviteDisconnectedPlayer: GKPlayer) -> Bool
  func match(_ a: GKMatch, player: String, didChange: GKPlayerConnectionState)
  func match(_ a: GKMatch, didReceive: Data, fromPlayer: String)
  func match(_ a: GKMatch, shouldReinvitePlayer: String) -> Bool
}
extension GKMatchDelegate {
  public func match(_ a: GKMatch, didReceive: Data, forRecipient: GKPlayer, fromRemotePlayer: GKPlayer) {  }
  public func match(_ a: GKMatch, didReceive: Data, fromRemotePlayer: GKPlayer) {  }
  public func match(_ a: GKMatch, player: GKPlayer, didChange: GKPlayerConnectionState) {  }
  public func match(_ a: GKMatch, didFailWithError: (any Error)?) {  }
  public func match(_ a: GKMatch, shouldReinviteDisconnectedPlayer: GKPlayer) -> Bool { false }
  public func match(_ a: GKMatch, player: String, didChange: GKPlayerConnectionState) {  }
  public func match(_ a: GKMatch, didReceive: Data, fromPlayer: String) {  }
  public func match(_ a: GKMatch, shouldReinvitePlayer: String) -> Bool { false }
}
public enum GKPlayerConnectionState: Int, Sendable {
  case unknown
  case connected
  case disconnected
}
extension GKMatch { public enum SendDataMode: Int, Sendable {
  case reliable
  case unreliable
} }
open class GKTurnBasedMatchmakerViewController: UINavigationController {
  open var showExistingMatches: Bool = false
  open var matchmakingMode: GKMatchmakingMode = .`default`
  open var turnBasedMatchmakerDelegate: (any GKTurnBasedMatchmakerViewControllerDelegate)? = nil
  public convenience init(matchRequest: GKMatchRequest) { self.init() }
}
public protocol GKTurnBasedMatchmakerViewControllerDelegate: NSObjectProtocol {
  func turnBasedMatchmakerViewControllerWasCancelled(_ a: GKTurnBasedMatchmakerViewController)
  func turnBasedMatchmakerViewController(_ a: GKTurnBasedMatchmakerViewController, didFailWithError: any Error)
  func turnBasedMatchmakerViewController(_ a: GKTurnBasedMatchmakerViewController, didFind: GKTurnBasedMatch)
  func turnBasedMatchmakerViewController(_ a: GKTurnBasedMatchmakerViewController, playerQuitFor: GKTurnBasedMatch)
}
extension GKTurnBasedMatchmakerViewControllerDelegate {
  public func turnBasedMatchmakerViewControllerWasCancelled(_ a: GKTurnBasedMatchmakerViewController) {  }
  public func turnBasedMatchmakerViewController(_ a: GKTurnBasedMatchmakerViewController, didFailWithError: any Error) {  }
  public func turnBasedMatchmakerViewController(_ a: GKTurnBasedMatchmakerViewController, didFind: GKTurnBasedMatch) {  }
  public func turnBasedMatchmakerViewController(_ a: GKTurnBasedMatchmakerViewController, playerQuitFor: GKTurnBasedMatch) {  }
}
open class GKTurnBasedMatch: NSObject, @unchecked Sendable {
  open var matchID: String = ""
  open var creationDate: Date = Date(timeIntervalSince1970: 0)
  open var participants: [GKTurnBasedParticipant] = []
  open var currentParticipant: GKTurnBasedParticipant? = nil
  open var status: GKTurnBasedMatch.Status = .unknown
  open var matchData: Data? = nil
  open var matchDataMaximumSize: Int = 0
  open var message: String? = nil
  open var exchangeDataMaximumSize: Int = 0
  open var exchangeMaxInitiatedExchangesPerPlayer: Int = 0
  open var activeExchanges: [GKTurnBasedExchange]? = nil
  open var completedExchanges: [GKTurnBasedExchange]? = nil
  open var exchanges: [GKTurnBasedExchange]? = nil
  public static func find(for a: GKMatchRequest, withCompletionHandler: @escaping (GKTurnBasedMatch?, (any Error)?) -> Void) { withCompletionHandler(nil, _unavailable()) }
  open func acceptInvite(completionHandler: ((GKTurnBasedMatch?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func declineInvite(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func rematch(completionHandler: ((GKTurnBasedMatch?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func loadMatchData(completionHandler: ((Data?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func endTurn(withNextParticipants: [GKTurnBasedParticipant], turnTimeout: TimeInterval, match: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func saveCurrentTurn(withMatch: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func participantQuitInTurn(with: GKTurnBasedMatch.Outcome, nextParticipants: [GKTurnBasedParticipant], turnTimeout: TimeInterval, match: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func participantQuitOutOfTurn(with: GKTurnBasedMatch.Outcome, withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  open func endMatchInTurn(withMatch: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func endMatchInTurn(withMatch: Data, leaderboardScores: [GKLeaderboardScore], achievements: [Any], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func setLocalizableMessageWithKey(_ a: String, arguments: [String]? = nil) {  }
  open func sendReminder(to: [GKTurnBasedParticipant], localizableMessageKey: String, arguments: [String], completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func sendExchange(to: [GKTurnBasedParticipant], data: Data, localizableMessageKey: String, arguments: [String], timeout: TimeInterval, completionHandler: ((GKTurnBasedExchange?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func saveMergedMatch(_ a: Data, withResolvedExchanges: [GKTurnBasedExchange], completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func load(withID: String, withCompletionHandler: ((GKTurnBasedMatch?, (any Error)?) -> Void)? = nil) { withCompletionHandler?(nil, _unavailable()) }
  public static func loadMatches(completionHandler: (([GKTurnBasedMatch]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func remove(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func participantQuitInTurn(with: GKTurnBasedMatch.Outcome, nextParticipant: GKTurnBasedParticipant, match: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func endMatchInTurn(withMatch: Data, scores: [GKScore]? = nil, achievements: [GKAchievement]? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func endTurn(withNextParticipant: GKTurnBasedParticipant, match: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
}
extension GKTurnBasedMatch { public enum Status: Int, Sendable {
  case unknown
  case open
  case ended
  case matching
} }
extension GKTurnBasedMatch { public enum Outcome: Int, Sendable {
  case none
  case quit
  case won
  case lost
  case tied
  case timeExpired
  case first
  case second
  case third
  case fourth
  case customRange
} }
open class GKTurnBasedParticipant: NSObject, @unchecked Sendable {
  open var lastTurnDate: Date? = nil
  open var timeoutDate: Date? = nil
  open var player: GKPlayer? = nil
  open var status: GKTurnBasedParticipant.Status = .unknown
  open var playerID: String? = nil
  open var matchOutcome: GKTurnBasedMatch.Outcome = .none
}
extension GKTurnBasedParticipant { public enum Status: Int, Sendable {
  case unknown
  case invited
  case declined
  case matching
  case active
  case done
} }
public protocol GKTurnBasedEventListener: NSObjectProtocol {
  func player(_ a: GKPlayer, receivedTurnEventFor: GKTurnBasedMatch, didBecomeActive: Bool)
  func player(_ a: GKPlayer, didRequestMatchWithOtherPlayers: [GKPlayer])
  func player(_ a: GKPlayer, matchEnded: GKTurnBasedMatch)
  func player(_ a: GKPlayer, wantsToQuitMatch: GKTurnBasedMatch)
  func player(_ a: GKPlayer, didRequestMatchWithPlayers: [String])
  func player(_ a: GKPlayer, receivedExchangeRequest: GKTurnBasedExchange, for c: GKTurnBasedMatch)
  func player(_ a: GKPlayer, receivedExchangeReplies: [GKTurnBasedExchangeReply], forCompletedExchange: GKTurnBasedExchange, for d: GKTurnBasedMatch)
  func player(_ a: GKPlayer, receivedExchangeCancellation: GKTurnBasedExchange, for c: GKTurnBasedMatch)
}
extension GKTurnBasedEventListener {
  public func player(_ a: GKPlayer, receivedTurnEventFor: GKTurnBasedMatch, didBecomeActive: Bool) {  }
  public func player(_ a: GKPlayer, didRequestMatchWithOtherPlayers: [GKPlayer]) {  }
  public func player(_ a: GKPlayer, matchEnded: GKTurnBasedMatch) {  }
  public func player(_ a: GKPlayer, wantsToQuitMatch: GKTurnBasedMatch) {  }
  public func player(_ a: GKPlayer, didRequestMatchWithPlayers: [String]) {  }
  public func player(_ a: GKPlayer, receivedExchangeRequest: GKTurnBasedExchange, for c: GKTurnBasedMatch) {  }
  public func player(_ a: GKPlayer, receivedExchangeReplies: [GKTurnBasedExchangeReply], forCompletedExchange: GKTurnBasedExchange, for d: GKTurnBasedMatch) {  }
  public func player(_ a: GKPlayer, receivedExchangeCancellation: GKTurnBasedExchange, for c: GKTurnBasedMatch) {  }
}
open class GKTurnBasedExchange: NSObject, @unchecked Sendable {
  open var exchangeID: String = ""
  private var _sender: GKTurnBasedParticipant?; open var sender: GKTurnBasedParticipant { get { if let it = _sender { return it }; let it: GKTurnBasedParticipant = GKTurnBasedParticipant(); _sender = it; return it } set { _sender = newValue } }
  open var recipients: [GKTurnBasedParticipant] = []
  open var data: Data? = nil
  open var message: String? = nil
  open var sendDate: Date = Date(timeIntervalSince1970: 0)
  open var timeoutDate: Date? = nil
  open var replies: [GKTurnBasedExchangeReply]? = nil
  open var status: GKTurnBasedExchangeStatus = .unknown
  open var completionDate: Date? = nil
  open func reply(withLocalizableMessageKey: String, arguments: [String], data: Data, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func cancel(withLocalizableMessageKey: String, arguments: [String], completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
}
public enum GKTurnBasedExchangeStatus: Int8, Sendable {
  case unknown
  case active
  case complete
  case resolved
  case canceled
}
open class GKTurnBasedExchangeReply: NSObject, @unchecked Sendable {
  open var data: Data? = nil
  open var message: String? = nil
  private var _recipient: GKTurnBasedParticipant?; open var recipient: GKTurnBasedParticipant { get { if let it = _recipient { return it }; let it: GKTurnBasedParticipant = GKTurnBasedParticipant(); _recipient = it; return it } set { _recipient = newValue } }
  open var replyDate: Date = Date(timeIntervalSince1970: 0)
}
public struct GKError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "GKErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var authenticationInProgress: GKError.Code { .authenticationInProgress }
  public static var cancelled: GKError.Code { .cancelled }
  public static var challengeInvalid: GKError.Code { .challengeInvalid }
  public static var communicationsFailure: GKError.Code { .communicationsFailure }
  public static var gameSessionRequestInvalid: GKError.Code { .gameSessionRequestInvalid }
  public static var gameUnrecognized: GKError.Code { .gameUnrecognized }
  public static var invalidCredentials: GKError.Code { .invalidCredentials }
  public static var invalidParameter: GKError.Code { .invalidParameter }
  public static var invalidPlayer: GKError.Code { .invalidPlayer }
  public static var invitationsDisabled: GKError.Code { .invitationsDisabled }
  public static var matchNotConnected: GKError.Code { .matchNotConnected }
  public static var matchRequestInvalid: GKError.Code { .matchRequestInvalid }
  public static var notAuthenticated: GKError.Code { .notAuthenticated }
  public static var notSupported: GKError.Code { .notSupported }
  public static var parentalControlsBlocked: GKError.Code { .parentalControlsBlocked }
  public static var playerPhotoFailure: GKError.Code { .playerPhotoFailure }
  public static var playerStatusExceedsMaximumLength: GKError.Code { .playerStatusExceedsMaximumLength }
  public static var playerStatusInvalid: GKError.Code { .playerStatusInvalid }
  public static var scoreNotSet: GKError.Code { .scoreNotSet }
  public static var turnBasedInvalidParticipant: GKError.Code { .turnBasedInvalidParticipant }
  public static var turnBasedInvalidState: GKError.Code { .turnBasedInvalidState }
  public static var turnBasedInvalidTurn: GKError.Code { .turnBasedInvalidTurn }
  public static var turnBasedMatchDataTooLarge: GKError.Code { .turnBasedMatchDataTooLarge }
  public static var turnBasedTooManySessions: GKError.Code { .turnBasedTooManySessions }
  public static var ubiquityContainerUnavailable: GKError.Code { .ubiquityContainerUnavailable }
  public static var underage: GKError.Code { .underage }
  public static var unexpectedConnection: GKError.Code { .unexpectedConnection }
  public static var unknown: GKError.Code { .unknown }
  public static var userDenied: GKError.Code { .userDenied }
  public static var restrictedToAutomatch: GKError.Code { .restrictedToAutomatch }
  public static var apiNotAvailable: GKError.Code { .apiNotAvailable }
  public static var notAuthorized: GKError.Code { .notAuthorized }
  public static var connectionTimeout: GKError.Code { .connectionTimeout }
  public static var apiObsolete: GKError.Code { .apiObsolete }
  public static var iCloudUnavailable: GKError.Code { .iCloudUnavailable }
  public static var lockdownMode: GKError.Code { .lockdownMode }
  public static var appUnlisted: GKError.Code { .appUnlisted }
  public static var friendListDescriptionMissing: GKError.Code { .friendListDescriptionMissing }
  public static var friendListRestricted: GKError.Code { .friendListRestricted }
  public static var friendListDenied: GKError.Code { .friendListDenied }
  public static var friendRequestNotAvailable: GKError.Code { .friendRequestNotAvailable }
  public static var debugMode: GKError.Code { .debugMode }
}
extension GKError { public enum Code: Int, Sendable {
  case gameUnrecognized
  case notSupported
  case appUnlisted
  case unknown
  case cancelled
  case communicationsFailure
  case invalidPlayer
  case invalidParameter
  case gameSessionRequestInvalid
  case apiNotAvailable
  case connectionTimeout
  case apiObsolete
  case userDenied
  case invalidCredentials
  case notAuthenticated
  case authenticationInProgress
  case parentalControlsBlocked
  case playerStatusExceedsMaximumLength
  case playerStatusInvalid
  case underage
  case playerPhotoFailure
  case ubiquityContainerUnavailable
  case notAuthorized
  case iCloudUnavailable
  case lockdownMode
  case friendListDescriptionMissing
  case friendListRestricted
  case friendListDenied
  case friendRequestNotAvailable
  case matchRequestInvalid
  case unexpectedConnection
  case invitationsDisabled
  case matchNotConnected
  case restrictedToAutomatch
  case turnBasedMatchDataTooLarge
  case turnBasedTooManySessions
  case turnBasedInvalidParticipant
  case turnBasedInvalidTurn
  case turnBasedInvalidState
  case scoreNotSet
  case challengeInvalid
  case debugMode
} }
open class GKAchievementViewController: GKGameCenterViewController, @unchecked Sendable {
  open var achievementDelegate: (any GKAchievementViewControllerDelegate)! = nil
}
open class GKChallengeEventHandler: NSObject, @unchecked Sendable {
  open var delegate: (any GKChallengeEventHandlerDelegate)! = nil
}
open class GKChallengesViewController: UIViewController {
  open var challengeDelegate: (any GKChallengesViewControllerDelegate)! = nil
}
open class GKChallenge: NSObject, @unchecked Sendable {
  open var issuingPlayer: GKPlayer? = nil
  open var receivingPlayer: GKPlayer? = nil
  open var message: String? = nil
  open var state: GKChallengeState = .invalid
  open var issueDate: Date = Date(timeIntervalSince1970: 0)
  open var completionDate: Date? = nil
  open var issuingPlayerID: String? = nil
  open var receivingPlayerID: String? = nil
  public static func loadReceivedChallenges(completionHandler: (([GKChallenge]?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  open func decline() {  }
}
public enum GKChallengeState: Int, Sendable {
  case invalid
  case pending
  case completed
  case declined
}
public typealias GKChallengeComposeCompletionBlock = (UIViewController, Bool, [GKPlayer]?) -> Void
open class GKScoreChallenge: GKChallenge, @unchecked Sendable {
  open var leaderboardEntry: GKLeaderboard.Entry? = nil
  open var score: GKScore? = nil
}
open class GKAchievementChallenge: GKChallenge, @unchecked Sendable {
  open var achievement: GKAchievement? = nil
}
open class GKCloudPlayer: GKBasePlayer, @unchecked Sendable {
  public static func getCurrentSignedInPlayer(forContainer: String? = nil, completionHandler: @escaping (GKCloudPlayer?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
}
open class GKGameCenterViewController: UINavigationController {
  open var gameCenterDelegate: (any GKGameCenterControllerDelegate)? = nil
  open var viewState: GKGameCenterViewControllerState = .`default`
  open var leaderboardIdentifier: String? = nil
  open var leaderboardCategory: String? = nil
  open var leaderboardTimeScope: GKLeaderboard.TimeScope = .today
  public convenience init(state: GKGameCenterViewControllerState) { self.init() }
  public convenience init(leaderboard: GKLeaderboard, playerScope: GKLeaderboard.PlayerScope) { self.init() }
  public convenience init(leaderboardID: String, playerScope: GKLeaderboard.PlayerScope, timeScope: GKLeaderboard.TimeScope) { self.init() }
  public convenience init(leaderboardSetID: String) { self.init() }
  public convenience init(achievementID: String) { self.init() }
  public convenience init(player: GKPlayer) { self.init() }
}
public enum GKGameCenterViewControllerState: Int, Sendable {
  case `default`
  case leaderboards
  case achievements
  case challenges
  case localPlayerProfile
  case dashboard
  case localPlayerFriendsList
}
public protocol GKGameCenterControllerDelegate: NSObjectProtocol {
  func gameCenterViewControllerDidFinish(_ a: GKGameCenterViewController)
}
extension GKGameCenterControllerDelegate {
  public func gameCenterViewControllerDidFinish(_ a: GKGameCenterViewController) {  }
}
open class GKGameSession: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var lastModifiedDate: Date = Date(timeIntervalSince1970: 0)
  private var _lastModifiedPlayer: GKCloudPlayer?; open var lastModifiedPlayer: GKCloudPlayer { get { if let it = _lastModifiedPlayer { return it }; let it: GKCloudPlayer = GKCloudPlayer(); _lastModifiedPlayer = it; return it } set { _lastModifiedPlayer = newValue } }
  open var maxNumberOfConnectedPlayers: Int = 0
  private var _owner: GKCloudPlayer?; open var owner: GKCloudPlayer { get { if let it = _owner { return it }; let it: GKCloudPlayer = GKCloudPlayer(); _owner = it; return it } set { _owner = newValue } }
  open var players: [GKCloudPlayer] = []
  open var title: String = ""
  open var badgedPlayers: [GKCloudPlayer] = []
  public static func createSession(inContainer: String? = nil, withTitle: String, maxConnectedPlayers: Int, completionHandler: @escaping (GKGameSession?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func load(withIdentifier: String, completionHandler: @escaping (GKGameSession?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func loadSessions(inContainer: String? = nil, completionHandler: @escaping ([GKGameSession]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func remove(withIdentifier: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func getShareURL(completionHandler: @escaping (URL?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func loadData(completionHandler: @escaping (Data?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func save(_ a: Data, completionHandler: @escaping (Data?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func add(listener: any GKGameSessionEventListener) {  }
  public static func remove(listener: any GKGameSessionEventListener) {  }
  open func setConnectionState(_ a: GKConnectionState, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func players(with: GKConnectionState) -> [GKCloudPlayer] { [] }
  open func send(_ a: Data, with: GKTransportType, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func clearBadge(for a: [GKCloudPlayer], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func sendMessage(withLocalizedFormatKey: String, arguments: [String], data: Data? = nil, to: [GKCloudPlayer], badgePlayers: Bool, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
}
public enum GKTransportType: Int, Sendable {
  case reliable
  case unreliable
}
open class GKGameSessionSharingViewController: UIViewController {
  open weak var delegate: (any GKGameSessionSharingViewControllerDelegate)? = nil
  private var _session: GKGameSession?; open var session: GKGameSession { get { if let it = _session { return it }; let it: GKGameSession = GKGameSession(); _session = it; return it } set { _session = newValue } }
  public convenience init(session: GKGameSession) { self.init(); self.session = session }
}
public protocol GKGameSessionSharingViewControllerDelegate: NSObjectProtocol {
  func sharingViewController(_ a: GKGameSessionSharingViewController, didFinishWithError: (any Error)?)
}
extension GKGameSessionSharingViewControllerDelegate {
  public func sharingViewController(_ a: GKGameSessionSharingViewController, didFinishWithError: (any Error)?) {  }
}
open class GKFriendRequestComposeViewController: UINavigationController {
  open var composeViewDelegate: (any GKFriendRequestComposeViewControllerDelegate)? = nil
  public static func maxNumberOfRecipients() -> Int { 0 }
  open func addRecipients(withEmailAddresses: [String]) {  }
  open func addRecipientPlayers(_ a: [GKPlayer]) {  }
  open func addRecipients(withPlayerIDs: [String]) {  }
  open func setMessage(_ a: String?) {  }
}
open class GKLeaderboardViewController: GKGameCenterViewController, @unchecked Sendable {
  open var category: String! = nil
  open var leaderboardDelegate: (any GKLeaderboardViewControllerDelegate)! = nil
  open var timeScope: GKLeaderboard.TimeScope = .today
}
open class GKPeerPickerController: NSObject, @unchecked Sendable {
  open weak var delegate: (any GKPeerPickerControllerDelegate)? = nil
  open var isVisible: Bool = false
  open var connectionTypesMask: GKPeerPickerConnectionType = .nearby
  open func dismiss() {  }
  open func show() {  }
}
public enum GKPeerPickerConnectionType: UInt, Sendable {
  case nearby
  case online
}
open class GKScore: NSObject, @unchecked Sendable {
  open var category: String? = nil
  open var context: UInt64 = 0
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var formattedValue: String? = nil
  open var leaderboardIdentifier: String = ""
  private var _player: GKPlayer?; open var player: GKPlayer { get { if let it = _player { return it }; let it: GKPlayer = GKPlayer(); _player = it; return it } set { _player = newValue } }
  open var rank: Int = 0
  open var value: Int64 = 0
  open var shouldSetDefaultLeaderboard: Bool = false
  open var playerID: String? = nil
  public convenience init(leaderboardIdentifier: String) { self.init(); self.leaderboardIdentifier = leaderboardIdentifier }
  public convenience init(leaderboardIdentifier: String, player: GKPlayer) { self.init(); self.leaderboardIdentifier = leaderboardIdentifier; self.player = player }
  public convenience init(category: String? = nil) { self.init(); self.category = category }
  public convenience init?(leaderboardIdentifier: String, forPlayer: String) { self.init(); self.leaderboardIdentifier = leaderboardIdentifier }
  public static func report(_ a: [GKLeaderboardScore], withEligibleChallenges: [GKChallenge], withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  public static func report(_ a: [GKScore], withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  public static func report(_ a: [GKScore], withEligibleChallenges: [GKChallenge], withCompletionHandler: (((any Error)?) -> Void)? = nil) { withCompletionHandler?(_unavailable()) }
  open func challengeComposeController(withMessage: String? = nil, players: [GKPlayer]? = nil, completion: GKChallengeComposeHandler? = nil) -> UIViewController { _missing("challengeComposeController") }
  open func challengeComposeController(withMessage: String? = nil, players: [GKPlayer]? = nil, completionHandler: GKChallengeComposeCompletionBlock? = nil) -> UIViewController { _missing("challengeComposeController") }
  open func challengeComposeController(withPlayers: [String]? = nil, message: String? = nil, completionHandler: GKChallengeComposeCompletionBlock? = nil) -> UIViewController? { nil }
  open func issueChallenge(toPlayers: [String]? = nil, message: String? = nil) {  }
  open func report(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
}
open class GKSession: NSObject, @unchecked Sendable {
  open var delegate: (any GKSessionDelegate)! = nil
  open var isAvailable: Bool = false
  open var disconnectTimeout: TimeInterval = 0
  open var displayName: String! = nil
  open var peerID: String! = nil
  open var sessionID: String! = nil
  open var sessionMode: GKSessionMode = .server
  public convenience init!(sessionID: String!, displayName: String!, sessionMode: GKSessionMode) { self.init(); self.sessionID = sessionID; self.displayName = displayName; self.sessionMode = sessionMode }
  open func peers(with: GKPeerConnectionState) -> [Any]! { nil }
  open func displayName(forPeer: String!) -> String! { nil }
  open func connect(toPeer: String!, withTimeout: TimeInterval) {  }
  open func cancelConnect(toPeer: String!) {  }
  open func acceptConnection(fromPeer: String!) throws { throw _unavailable() }
  open func denyConnection(fromPeer: String!) {  }
  open func setDataReceiveHandler(_ a: Any!, withContext: UnsafeMutableRawPointer!) {  }
  open func send(_ a: Data!, toPeers: [Any]!, with: GKSendDataMode) throws { throw _unavailable() }
  open func sendData(toAllPeers: Data!, with: GKSendDataMode) throws { throw _unavailable() }
  open func disconnectFromAllPeers() {  }
  open func disconnectPeer(fromAllPeers: String!) {  }
}
public enum GKSendDataMode: Int32, Sendable {
  case reliable
  case unreliable
}
public enum GKSessionMode: Int32, Sendable {
  case server
  case client
  case peer
}
public enum GKPeerConnectionState: Int32, Sendable {
  case stateAvailable
  case stateUnavailable
  case stateConnected
  case stateDisconnected
  case stateConnecting
  case stateConnectedRelay
}
extension GKSessionError { public enum Code: Int32, Sendable {
  case invalidParameterError
  case peerNotFoundError
  case declinedError
  case timedOutError
  case cancelledError
  case connectionFailedError
  case connectionClosedError
  case dataTooBigError
  case notConnectedError
  case cannotEnableError
  case inProgressError
  case connectivityError
  case transportError
  case internalError
  case unknownError
  case systemError
} }
public struct GKSessionError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "GKSessionErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var cancelledError: GKSessionError.Code { .cancelledError }
  public static var cannotEnableError: GKSessionError.Code { .cannotEnableError }
  public static var connectionClosedError: GKSessionError.Code { .connectionClosedError }
  public static var connectionFailedError: GKSessionError.Code { .connectionFailedError }
  public static var connectivityError: GKSessionError.Code { .connectivityError }
  public static var dataTooBigError: GKSessionError.Code { .dataTooBigError }
  public static var declinedError: GKSessionError.Code { .declinedError }
  public static var inProgressError: GKSessionError.Code { .inProgressError }
  public static var internalError: GKSessionError.Code { .internalError }
  public static var invalidParameterError: GKSessionError.Code { .invalidParameterError }
  public static var notConnectedError: GKSessionError.Code { .notConnectedError }
  public static var peerNotFoundError: GKSessionError.Code { .peerNotFoundError }
  public static var systemError: GKSessionError.Code { .systemError }
  public static var timedOutError: GKSessionError.Code { .timedOutError }
  public static var transportError: GKSessionError.Code { .transportError }
  public static var unknownError: GKSessionError.Code { .unknownError }
}
open class GKTurnBasedEventHandler: NSObject, @unchecked Sendable {
  open weak var delegate: (any GKTurnBasedEventHandlerDelegate & NSObjectProtocol)? = nil
  private static let _shared = GKTurnBasedEventHandler()
  public static func shared() -> GKTurnBasedEventHandler { _shared }
}
open class GKVoiceChat: NSObject, @unchecked Sendable {
  open var isActive: Bool = false
  private var _playerVoiceChatStateDidChangeHandler: ((GKPlayer, GKVoiceChat.PlayerState) -> Void)?; open var playerVoiceChatStateDidChangeHandler: (GKPlayer, GKVoiceChat.PlayerState) -> Void { get { _playerVoiceChatStateDidChangeHandler ?? _missing() } set { _playerVoiceChatStateDidChangeHandler = newValue } }
  open var volume: Float = 0
  open var name: String = ""
  open var players: [GKPlayer] = []
  open var playerIDs: [String]? = nil
  private var _playerStateUpdateHandler: ((String, GKVoiceChat.PlayerState) -> Void)?; open var playerStateUpdateHandler: (String, GKVoiceChat.PlayerState) -> Void { get { _playerStateUpdateHandler ?? _missing() } set { _playerStateUpdateHandler = newValue } }
  public static func isVoIPAllowed() -> Bool { false }
  open func start() {  }
  open func stop() {  }
  open func setPlayer(_ a: GKPlayer, muted: Bool) {  }
  open func setMute(_ a: Bool, forPlayer: String) {  }
}
extension GKVoiceChat { public enum PlayerState: Int, Sendable {
  case connected
  case disconnected
  case speaking
  case silent
  case connecting
} }
open class GKVoiceChatService: NSObject, @unchecked Sendable {
  open var client: (any GKVoiceChatClient)! = nil
  open var isMicrophoneMuted: Bool = false
  open var remoteParticipantVolume: Float = 0
  open var isInputMeteringEnabled: Bool = false
  open var inputMeterLevel: Float = 0
  open var isOutputMeteringEnabled: Bool = false
  open var outputMeterLevel: Float = 0
  public static func isVoIPAllowed() -> Bool { false }
  public static func `default`() -> GKVoiceChatService! { nil }
  open func startVoiceChat(withParticipantID: String!) throws { throw _unavailable() }
  open func stopVoiceChat(withParticipantID: String!) {  }
  open func acceptCallID(_ a: Int) throws { throw _unavailable() }
  open func denyCallID(_ a: Int) {  }
  open func receivedData(_ a: Data!, fromParticipantID: String!) {  }
  open func receivedRealTime(_ a: Data!, fromParticipantID: String!) {  }
}
extension GKVoiceChatServiceError { public enum Code: Int32, Sendable {
  case internalError
  case noRemotePacketsError
  case unableToConnectError
  case remoteParticipantHangupError
  case invalidCallIDError
  case audioUnavailableError
  case uninitializedClientError
  case clientMissingRequiredMethodsError
  case remoteParticipantBusyError
  case remoteParticipantCancelledError
  case remoteParticipantResponseInvalidError
  case remoteParticipantDeclinedInviteError
  case methodCurrentlyInvalidError
  case networkConfigurationError
  case unsupportedRemoteVersionError
  case outOfMemoryError
  case invalidParameterError
} }
public struct GKVoiceChatServiceError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "GKVoiceChatServiceErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var audioUnavailableError: GKVoiceChatServiceError.Code { .audioUnavailableError }
  public static var clientMissingRequiredMethodsError: GKVoiceChatServiceError.Code { .clientMissingRequiredMethodsError }
  public static var internalError: GKVoiceChatServiceError.Code { .internalError }
  public static var invalidCallIDError: GKVoiceChatServiceError.Code { .invalidCallIDError }
  public static var invalidParameterError: GKVoiceChatServiceError.Code { .invalidParameterError }
  public static var methodCurrentlyInvalidError: GKVoiceChatServiceError.Code { .methodCurrentlyInvalidError }
  public static var networkConfigurationError: GKVoiceChatServiceError.Code { .networkConfigurationError }
  public static var noRemotePacketsError: GKVoiceChatServiceError.Code { .noRemotePacketsError }
  public static var outOfMemoryError: GKVoiceChatServiceError.Code { .outOfMemoryError }
  public static var remoteParticipantBusyError: GKVoiceChatServiceError.Code { .remoteParticipantBusyError }
  public static var remoteParticipantCancelledError: GKVoiceChatServiceError.Code { .remoteParticipantCancelledError }
  public static var remoteParticipantDeclinedInviteError: GKVoiceChatServiceError.Code { .remoteParticipantDeclinedInviteError }
  public static var remoteParticipantHangupError: GKVoiceChatServiceError.Code { .remoteParticipantHangupError }
  public static var remoteParticipantResponseInvalidError: GKVoiceChatServiceError.Code { .remoteParticipantResponseInvalidError }
  public static var unableToConnectError: GKVoiceChatServiceError.Code { .unableToConnectError }
  public static var uninitializedClientError: GKVoiceChatServiceError.Code { .uninitializedClientError }
  public static var unsupportedRemoteVersionError: GKVoiceChatServiceError.Code { .unsupportedRemoteVersionError }
}
open class GKNotificationBanner: NSObject, @unchecked Sendable {
  public static func show(withTitle: String? = nil, message: String? = nil, completionHandler: (() -> Void)? = nil) { completionHandler?() }
  public static func show(withTitle: String? = nil, message: String? = nil, duration: TimeInterval, completionHandler: (() -> Void)? = nil) { completionHandler?() }
}
public protocol GKAchievementViewControllerDelegate: NSObjectProtocol {
  func achievementViewControllerDidFinish(_ a: GKAchievementViewController!)
}
extension GKAchievementViewControllerDelegate {
  public func achievementViewControllerDidFinish(_ a: GKAchievementViewController!) {  }
}
public protocol GKChallengeEventHandlerDelegate: NSObjectProtocol {
  func localPlayerDidSelect(_ a: GKChallenge!)
  func localPlayerDidReceive(_ a: GKChallenge!)
  func shouldShowBanner(forLocallyReceivedChallenge: GKChallenge!) -> Bool
  func localPlayerDidComplete(_ a: GKChallenge!)
  func shouldShowBanner(forLocallyCompletedChallenge: GKChallenge!) -> Bool
  func remotePlayerDidComplete(_ a: GKChallenge!)
  func shouldShowBanner(forRemotelyCompletedChallenge: GKChallenge!) -> Bool
}
extension GKChallengeEventHandlerDelegate {
  public func localPlayerDidSelect(_ a: GKChallenge!) {  }
  public func localPlayerDidReceive(_ a: GKChallenge!) {  }
  public func shouldShowBanner(forLocallyReceivedChallenge: GKChallenge!) -> Bool { false }
  public func localPlayerDidComplete(_ a: GKChallenge!) {  }
  public func shouldShowBanner(forLocallyCompletedChallenge: GKChallenge!) -> Bool { false }
  public func remotePlayerDidComplete(_ a: GKChallenge!) {  }
  public func shouldShowBanner(forRemotelyCompletedChallenge: GKChallenge!) -> Bool { false }
}
public protocol GKChallengesViewControllerDelegate: NSObjectProtocol {
  func challengesViewControllerDidFinish(_ a: GKChallengesViewController!)
}
extension GKChallengesViewControllerDelegate {
  public func challengesViewControllerDidFinish(_ a: GKChallengesViewController!) {  }
}
public protocol GKChallengeListener: NSObjectProtocol {
  func player(_ a: GKPlayer, didReceive: GKChallenge)
  func player(_ a: GKPlayer, wantsToPlay: GKChallenge)
  func player(_ a: GKPlayer, didComplete: GKChallenge, issuedByFriend: GKPlayer)
  func player(_ a: GKPlayer, issuedChallengeWasCompleted: GKChallenge, byFriend: GKPlayer)
}
extension GKChallengeListener {
  public func player(_ a: GKPlayer, didReceive: GKChallenge) {  }
  public func player(_ a: GKPlayer, wantsToPlay: GKChallenge) {  }
  public func player(_ a: GKPlayer, didComplete: GKChallenge, issuedByFriend: GKPlayer) {  }
  public func player(_ a: GKPlayer, issuedChallengeWasCompleted: GKChallenge, byFriend: GKPlayer) {  }
}
public protocol GKFriendRequestComposeViewControllerDelegate: NSObjectProtocol {
  func friendRequestComposeViewControllerDidFinish(_ a: GKFriendRequestComposeViewController)
}
extension GKFriendRequestComposeViewControllerDelegate {
  public func friendRequestComposeViewControllerDidFinish(_ a: GKFriendRequestComposeViewController) {  }
}
public protocol GKGameSessionEventListener: NSObjectProtocol {
  func session(_ a: GKGameSession, didAdd: GKCloudPlayer)
  func session(_ a: GKGameSession, didRemove: GKCloudPlayer)
  func session(_ a: GKGameSession, player: GKCloudPlayer, didChange: GKConnectionState)
  func session(_ a: GKGameSession, didReceive: Data, from: GKCloudPlayer)
  func session(_ a: GKGameSession, didReceiveMessage: String, with: Data, from: GKCloudPlayer)
  func session(_ a: GKGameSession, player: GKCloudPlayer, didSave: Data)
}
extension GKGameSessionEventListener {
  public func session(_ a: GKGameSession, didAdd: GKCloudPlayer) {  }
  public func session(_ a: GKGameSession, didRemove: GKCloudPlayer) {  }
  public func session(_ a: GKGameSession, player: GKCloudPlayer, didChange: GKConnectionState) {  }
  public func session(_ a: GKGameSession, didReceive: Data, from: GKCloudPlayer) {  }
  public func session(_ a: GKGameSession, didReceiveMessage: String, with: Data, from: GKCloudPlayer) {  }
  public func session(_ a: GKGameSession, player: GKCloudPlayer, didSave: Data) {  }
}
public enum GKConnectionState: Int, Sendable {
  case connected
  case notConnected
}
public protocol GKLeaderboardViewControllerDelegate: NSObjectProtocol {
  func leaderboardViewControllerDidFinish(_ a: GKLeaderboardViewController!)
}
extension GKLeaderboardViewControllerDelegate {
  public func leaderboardViewControllerDidFinish(_ a: GKLeaderboardViewController!) {  }
}
public protocol GKPeerPickerControllerDelegate: NSObjectProtocol {
  func peerPickerController(_ a: GKPeerPickerController, didSelect: GKPeerPickerConnectionType)
  func peerPickerController(_ a: GKPeerPickerController, sessionFor: GKPeerPickerConnectionType) -> GKSession
  func peerPickerController(_ a: GKPeerPickerController, didConnectPeer: String, to: GKSession)
  func peerPickerControllerDidCancel(_ a: GKPeerPickerController)
}
extension GKPeerPickerControllerDelegate {
  public func peerPickerController(_ a: GKPeerPickerController, didSelect: GKPeerPickerConnectionType) {  }
  public func peerPickerController(_ a: GKPeerPickerController, sessionFor: GKPeerPickerConnectionType) -> GKSession { GKSession() }
  public func peerPickerController(_ a: GKPeerPickerController, didConnectPeer: String, to: GKSession) {  }
  public func peerPickerControllerDidCancel(_ a: GKPeerPickerController) {  }
}
public protocol GKSessionDelegate: NSObjectProtocol {
  func session(_ a: GKSession, peer: String, didChange: GKPeerConnectionState)
  func session(_ a: GKSession, didReceiveConnectionRequestFromPeer: String)
  func session(_ a: GKSession, connectionWithPeerFailed: String, withError: any Error)
  func session(_ a: GKSession, didFailWithError: any Error)
}
extension GKSessionDelegate {
  public func session(_ a: GKSession, peer: String, didChange: GKPeerConnectionState) {  }
  public func session(_ a: GKSession, didReceiveConnectionRequestFromPeer: String) {  }
  public func session(_ a: GKSession, connectionWithPeerFailed: String, withError: any Error) {  }
  public func session(_ a: GKSession, didFailWithError: any Error) {  }
}
public protocol GKTurnBasedEventHandlerDelegate: NSObjectProtocol {
  func handleInvite(fromGameCenter: [String])
  func handleTurnEvent(for a: GKTurnBasedMatch)
  func handleTurnEvent(for a: GKTurnBasedMatch, didBecomeActive: Bool)
  func handleMatchEnded(_ a: GKTurnBasedMatch)
}
extension GKTurnBasedEventHandlerDelegate {
  public func handleInvite(fromGameCenter: [String]) {  }
  public func handleTurnEvent(for a: GKTurnBasedMatch) {  }
  public func handleTurnEvent(for a: GKTurnBasedMatch, didBecomeActive: Bool) {  }
  public func handleMatchEnded(_ a: GKTurnBasedMatch) {  }
}
public protocol GKVoiceChatClient: NSObjectProtocol {
  func participantID() -> String
  func voiceChatService(_ a: GKVoiceChatService, send: Data, toParticipantID: String)
  func voiceChatService(_ a: GKVoiceChatService, sendRealTime: Data, toParticipantID: String)
  func voiceChatService(_ a: GKVoiceChatService, didReceiveInvitationFromParticipantID: String, callID: Int)
  func voiceChatService(_ a: GKVoiceChatService, didStartWithParticipantID: String)
  func voiceChatService(_ a: GKVoiceChatService, didNotStartWithParticipantID: String, error: (any Error)?)
  func voiceChatService(_ a: GKVoiceChatService, didStopWithParticipantID: String, error: (any Error)?)
}
extension GKVoiceChatClient {
  public func participantID() -> String { "" }
  public func voiceChatService(_ a: GKVoiceChatService, send: Data, toParticipantID: String) {  }
  public func voiceChatService(_ a: GKVoiceChatService, sendRealTime: Data, toParticipantID: String) {  }
  public func voiceChatService(_ a: GKVoiceChatService, didReceiveInvitationFromParticipantID: String, callID: Int) {  }
  public func voiceChatService(_ a: GKVoiceChatService, didStartWithParticipantID: String) {  }
  public func voiceChatService(_ a: GKVoiceChatService, didNotStartWithParticipantID: String, error: (any Error)?) {  }
  public func voiceChatService(_ a: GKVoiceChatService, didStopWithParticipantID: String, error: (any Error)?) {  }
}
public struct GKGameSessionError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "GKGameSessionErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var badContainer: GKGameSessionError.Code { .badContainer }
  public static var cloudDriveDisabled: GKGameSessionError.Code { .cloudDriveDisabled }
  public static var cloudQuotaExceeded: GKGameSessionError.Code { .cloudQuotaExceeded }
  public static var connectionCancelledByUser: GKGameSessionError.Code { .connectionCancelledByUser }
  public static var connectionFailed: GKGameSessionError.Code { .connectionFailed }
  public static var invalidSession: GKGameSessionError.Code { .invalidSession }
  public static var networkFailure: GKGameSessionError.Code { .networkFailure }
  public static var notAuthenticated: GKGameSessionError.Code { .notAuthenticated }
  public static var sendDataNoRecipients: GKGameSessionError.Code { .sendDataNoRecipients }
  public static var sendDataNotConnected: GKGameSessionError.Code { .sendDataNotConnected }
  public static var sendDataNotReachable: GKGameSessionError.Code { .sendDataNotReachable }
  public static var sendRateLimitReached: GKGameSessionError.Code { .sendRateLimitReached }
  public static var sessionConflict: GKGameSessionError.Code { .sessionConflict }
  public static var sessionHasMaxConnectedPlayers: GKGameSessionError.Code { .sessionHasMaxConnectedPlayers }
  public static var sessionNotShared: GKGameSessionError.Code { .sessionNotShared }
  public static var unknown: GKGameSessionError.Code { .unknown }
}
extension GKGameSessionError { public enum Code: Int, Sendable {
  case unknown
  case notAuthenticated
  case sessionConflict
  case sessionNotShared
  case connectionCancelledByUser
  case connectionFailed
  case sessionHasMaxConnectedPlayers
  case sendDataNotConnected
  case sendDataNoRecipients
  case sendDataNotReachable
  case sendRateLimitReached
  case badContainer
  case cloudQuotaExceeded
  case networkFailure
  case cloudDriveDisabled
  case invalidSession
} }
public let GKPlayerIDNoLongerAvailable: String = "GKPlayerIDNoLongerAvailable"
public let GKTurnTimeoutDefault: TimeInterval = 0
public let GKTurnTimeoutNone: TimeInterval = 0
public let GKExchangeTimeoutDefault: TimeInterval = 0
public let GKExchangeTimeoutNone: TimeInterval = 0
public let GKErrorDomain: String = "GKErrorDomain"
public let GKSessionErrorDomain: String = "GKSessionErrorDomain"
public let GKVoiceChatServiceErrorDomain: String = "GKVoiceChatServiceErrorDomain"
public let GKGameSessionErrorDomain: String = "GKGameSessionErrorDomain"
