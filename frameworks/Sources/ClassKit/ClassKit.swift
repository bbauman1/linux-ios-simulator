// The names of Apple's ClassKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("ClassKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class CLSDataStore: NSObject, @unchecked Sendable {
  public static let shared: CLSDataStore = CLSDataStore()
  open weak var delegate: (any CLSDataStoreDelegate)? = nil
  private var _mainAppContext: CLSContext?; open var mainAppContext: CLSContext { get { if let it = _mainAppContext { return it }; let it: CLSContext = CLSContext(); _mainAppContext = it; return it } set { _mainAppContext = newValue } }
  open var activeContext: CLSContext? = nil
  open var runningActivity: CLSActivity? = nil
  open func fetchActivity(for a: URL, completion: @escaping (CLSActivity?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func completeAllAssignedActivities(matching: [String]) {  }
  open func contexts(matchingIdentifierPath: [String], completion: @escaping ([CLSContext], (any Error)?) -> Void) { completion([], nil) }
  open func contexts(matching: NSPredicate, completion: @escaping ([CLSContext], (any Error)?) -> Void) { completion([], nil) }
  open func remove(_ a: CLSContext) {  }
  open func save(completion: (((any Error)?) -> Void)? = nil) { completion?(nil) }  // nothing is sent: no school manages this device
  open func checkIsAssignedDocument(_ a: URL, completion: @escaping (Bool, (any Error)?) -> Void) { completion(false, _unavailable()) }
  open func fetchActivity(for a: URL) async throws -> CLSActivity { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CLSActivity, any Error>) in fetchActivity(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func contexts(matchingIdentifierPath: [String]) async throws -> [CLSContext] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLSContext], any Error>) in contexts(matchingIdentifierPath: matchingIdentifierPath, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  open func contexts(matching: NSPredicate) async throws -> [CLSContext] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CLSContext], any Error>) in contexts(matching: matching, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  open func save() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in save(completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  @discardableResult open func checkIsAssignedDocument(_ a: URL) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in checkIsAssignedDocument(a, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public protocol CLSDataStoreDelegate: NSObjectProtocol {
  func createContext(forIdentifier: String, parentContext: CLSContext, parentIdentifierPath: [String]) -> CLSContext?
}
extension CLSDataStoreDelegate {
  public func createContext(forIdentifier: String, parentContext: CLSContext, parentIdentifierPath: [String]) -> CLSContext? { nil }
}
public struct CLSPredicateKeyPath: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let dateCreated = CLSPredicateKeyPath(rawValue: "dateCreated")
  public static let identifier = CLSPredicateKeyPath(rawValue: "identifier")
  public static let parent = CLSPredicateKeyPath(rawValue: "parent")
  public static let title = CLSPredicateKeyPath(rawValue: "title")
  public static let topic = CLSPredicateKeyPath(rawValue: "topic")
  public static let universalLinkURL = CLSPredicateKeyPath(rawValue: "universalLinkURL")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class CLSContext: CLSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var title: String = ""
  open var summary: String? = nil
  open var thumbnail: CGImage? = nil
  open var type: CLSContextType = .none
  open var customTypeName: String? = nil
  open var suggestedAge: NSRange = NSRange()
  open var suggestedCompletionTime: NSRange = NSRange()
  open var isAssignable: Bool = false
  open var displayOrder: Int = 0
  open var topic: CLSContextTopic? = nil
  open var progressReportingCapabilities: Set<CLSProgressReportingCapability> = []
  open var isActive: Bool = false
  open var currentActivity: CLSActivity? = nil
  open var identifierPath: [String] = []
  open var parent: CLSContext? = nil
  open var navigationChildContexts: [CLSContext] = []
  open var universalLinkURL: URL? = nil
  public convenience init(type: CLSContextType, identifier: String, title: String) { self.init(); self.type = type; self.identifier = identifier; self.title = title }
  open func setType(_ a: CLSContextType) { type = a }
  open func addProgressReportingCapabilities(_ a: Set<CLSProgressReportingCapability>) {  }
  open func resetProgressReportingCapabilities() {  }
  open func becomeActive() {  }
  open func resignActive() {  }
  open func createNewActivity() -> CLSActivity { CLSActivity() }
  open func removeFromParent() {  }
  open func addChildContext(_ a: CLSContext) {  }
  open func descendant(matchingIdentifierPath: [String], completion: @escaping (CLSContext?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func addNavigationChildContext(_ a: CLSContext) {  }
  open func removeNavigationChildContext(_ a: CLSContext) {  }
  open func descendant(matchingIdentifierPath: [String]) async throws -> CLSContext { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CLSContext, any Error>) in descendant(matchingIdentifierPath: matchingIdentifierPath, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class CLSObject: NSObject, @unchecked Sendable {
  open var dateCreated: Date = Date(timeIntervalSince1970: 0)
  open var dateLastModified: Date = Date(timeIntervalSince1970: 0)
}
public enum CLSContextType: Int, Sendable {
  case app = 1
  case audio = 14
  case book = 11
  case challenge = 7
  case chapter = 2
  case course = 16
  case custom = 17
  case document = 13
  case exercise = 9
  case game = 12
  case lesson = 10
  case level = 4
  case none = 0
  case page = 5
  case quiz = 8
  case section = 3
  case task = 6
  case video = 15
}
public struct CLSContextTopic: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let artsAndMusic = CLSContextTopic(rawValue: "ArtsAndMusic")
  public static let computerScienceAndEngineering = CLSContextTopic(rawValue: "ComputerScienceAndEngineering")
  public static let healthAndFitness = CLSContextTopic(rawValue: "HealthAndFitness")
  public static let literacyAndWriting = CLSContextTopic(rawValue: "LiteracyAndWriting")
  public static let math = CLSContextTopic(rawValue: "Math")
  public static let science = CLSContextTopic(rawValue: "Science")
  public static let socialScience = CLSContextTopic(rawValue: "SocialScience")
  public static let worldLanguage = CLSContextTopic(rawValue: "WorldLanguage")
}
open class CLSProgressReportingCapability: CLSObject, @unchecked Sendable {
  open var details: String? = nil
  open var kind: CLSProgressReportingCapability.Kind = .duration
  public convenience init(kind: CLSProgressReportingCapability.Kind, details: String? = nil) { self.init(); self.kind = kind; self.details = details }
}
extension CLSProgressReportingCapability { public enum Kind: Int, Sendable {
  case duration
  case percent
  case binary
  case quantity
  case score
} }
public protocol CLSContextProvider: NSObjectProtocol {
  func updateDescendants(of: CLSContext, completion: @escaping ((any Error)?) -> Void)
}
extension CLSContextProvider {
  public func updateDescendants(of: CLSContext, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
}
open class CLSActivity: CLSObject, @unchecked Sendable {
  open var isStarted: Bool = false
  open var duration: TimeInterval = 0
  open var progress: Double = 0
  open var primaryActivityItem: CLSActivityItem? = nil
  open var additionalActivityItems: [CLSActivityItem] = []
  open func start() {  }
  open func stop() {  }
  open func addProgressRange(fromStart: Double, toEnd: Double) {  }
  open func addAdditionalActivityItem(_ a: CLSActivityItem) {  }
  open func removeAllActivityItems() {  }
}
open class CLSScoreItem: CLSActivityItem, @unchecked Sendable {
  open var score: Double = 0
  open var maxScore: Double = 0
  public convenience init(identifier: String, title: String, score: Double, maxScore: Double) { self.init(); self.score = score; self.maxScore = maxScore }
}
open class CLSBinaryItem: CLSActivityItem, @unchecked Sendable {
  open var value: Bool = false
  open var valueType: CLSBinaryValueType = .passFail
  public convenience init(identifier: String, title: String, type: CLSBinaryValueType) { self.init() }
}
public enum CLSBinaryValueType: Int, Sendable {
  case passFail = 1
  case trueFalse = 0
  case yesNo = 2
  case correctIncorrect = 3
}
open class CLSQuantityItem: CLSActivityItem, @unchecked Sendable {
  open var quantity: Double = 0
  public convenience init(identifier: String, title: String) { self.init() }
}
open class CLSActivityItem: CLSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var title: String = ""
}
public struct CLSError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CLSErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var none: CLSError.Code { .none }
  public static var authorizationDenied: CLSError.Code { .authorizationDenied }
  public static var classKitUnavailable: CLSError.Code { .classKitUnavailable }
  public static var databaseInaccessible: CLSError.Code { .databaseInaccessible }
  public static var invalidAccountCredentials: CLSError.Code { .invalidAccountCredentials }
  public static var invalidArgument: CLSError.Code { .invalidArgument }
  public static var invalidCreate: CLSError.Code { .invalidCreate }
  public static var invalidModification: CLSError.Code { .invalidModification }
  public static var invalidUpdate: CLSError.Code { .invalidUpdate }
  public static var limits: CLSError.Code { .limits }
  public static var partialFailure: CLSError.Code { .partialFailure }
}
extension CLSError { public enum Code: Int, Sendable {
  /// `catch CLSError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? CLSError)?.code == code }
  case none
  case authorizationDenied
  case classKitUnavailable
  case databaseInaccessible
  case invalidAccountCredentials
  case invalidArgument
  case invalidCreate
  case invalidModification
  case invalidUpdate
  case limits
  case partialFailure
} }
public struct CLSErrorUserInfoKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let objectKey = CLSErrorUserInfoKey(rawValue: "CLSErrorObjectKey")
  public static let successfulObjectsKey = CLSErrorUserInfoKey(rawValue: "CLSErrorSuccessfulObjectsKey")
  public static let underlyingErrorsKey = CLSErrorUserInfoKey(rawValue: "CLSErrorUnderlyingErrorsKey")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public let CLSErrorCodeDomain: String = "com.apple.ClassKit"
