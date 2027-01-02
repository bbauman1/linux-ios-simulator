// The names of Apple's GroupActivities, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import Spatial
import Combine
@_exported import CoreTransferable

func _missing<T>(_ what: String = #function) -> T { fatalError("GroupActivities: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol GroupActivity: Codable {
  static var activityIdentifier: String { get }
  var metadata: GroupActivityMetadata { get }
  func prepareForActivation() async -> GroupActivityActivationResult
  func activate() async throws -> Bool
}
extension GroupActivity {
  public static var activityIdentifier: String { "" }
  public func prepareForActivation() async -> GroupActivityActivationResult { .activationDisabled }
  public func activate() async throws -> Bool { throw _unavailable() }
}
public enum GroupActivityActivationResult: Sendable {
  case activationPreferred
  case activationDisabled
  case cancelled
}
public struct GroupActivityMetadata: @unchecked Sendable {
  public var title: String? = nil
  public var subtitle: String? = nil
  public var previewImage: CGImage? = nil
  public var fallbackURL: URL? = nil
  private var _type: GroupActivityMetadata.ActivityType?; public var type: GroupActivityMetadata.ActivityType { get { _type ?? GroupActivityMetadata.ActivityType() } set { _type = newValue } }
  private var _sceneAssociationBehavior: SceneAssociationBehavior?; public var sceneAssociationBehavior: SceneAssociationBehavior { get { _sceneAssociationBehavior ?? SceneAssociationBehavior() } set { _sceneAssociationBehavior = newValue } }
  public var supportsContinuationOnTV: Bool = false
  public var preferredBroadcastOptions: BroadcastOptions = []
  public var experience: GroupActivityMetadata.Experience? = nil
  private var _lifetimePolicy: GroupActivityMetadata.LifetimePolicy?; public var lifetimePolicy: GroupActivityMetadata.LifetimePolicy { get { _lifetimePolicy ?? GroupActivityMetadata.LifetimePolicy() } set { _lifetimePolicy = newValue } }
  public var localizedSubtitle: String? = nil
  public var localizedTitle: String? = nil
  public init() {  }
}
extension GroupActivityMetadata { public struct ActivityType: @unchecked Sendable {
  private var _which = ""
  public static var generic: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "generic"; return it }
  public static var listenTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "listenTogether"; return it }
  public static var watchTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "watchTogether"; return it }
  public static var createTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "createTogether"; return it }
  public static var exploreTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "exploreTogether"; return it }
  public static var learnTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "learnTogether"; return it }
  public static var playTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "playTogether"; return it }
  public static var readTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "readTogether"; return it }
  public static var shopTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "shopTogether"; return it }
  public static var workoutTogether: GroupActivityMetadata.ActivityType { var it = ActivityType(); it._which = "workoutTogether"; return it }
  init() {}
} }
public struct SceneAssociationBehavior: @unchecked Sendable {
  private var _which = ""
  public static var `default`: SceneAssociationBehavior { var it = SceneAssociationBehavior(); it._which = "default"; return it }
  public static var none: SceneAssociationBehavior { var it = SceneAssociationBehavior(); it._which = "none"; return it }
  init() {}
  public static func content(_ a: String) -> SceneAssociationBehavior { SceneAssociationBehavior() }
}
public struct BroadcastOptions: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let mirroredVideo = BroadcastOptions(rawValue: 1 << 0)
}
extension GroupActivityMetadata { public struct LifetimePolicy: @unchecked Sendable {
  private var _which = ""
  public static var automatic: GroupActivityMetadata.LifetimePolicy { var it = LifetimePolicy(); it._which = "automatic"; return it }
  public static var endsWhenInitiatorLeaves: GroupActivityMetadata.LifetimePolicy { var it = LifetimePolicy(); it._which = "endsWhenInitiatorLeaves"; return it }
  init() {}
} }
extension GroupActivityMetadata { public enum Experience: Sendable {
  case listenTogether
  case watchTogether
} }
/// Offers nothing, because there is nobody to start an activity with.
public struct GroupActivityTransferRepresentation<Item: Transferable>: TransferRepresentation {
  public init<Activity: GroupActivity>(_ exporting: @escaping @Sendable (Item) async throws -> Activity) {}
  public var body: Never { fatalError("has no body") }
  public var _forms: [_TransferForm<Item>] { [] }
}
/// The sheet that invites others. Nobody can be invited from here, so it says that, and its result is always that it was cancelled.
@preconcurrency @MainActor open class GroupActivitySharingController: UIViewController {
  private var waiting: [CheckedContinuation<GroupActivitySharingResult, Never>] = []
  private var ending: GroupActivitySharingResult?
  /// Known once the sheet is closed.
  public var result: GroupActivitySharingResult {
    get async { if let ending { ending } else { await withCheckedContinuation { waiting.append($0) } } }
  }
  public convenience init<ActivityType: GroupActivity>(_ activity: ActivityType) throws { self.init(nibName: nil, bundle: nil) }
  public convenience init<ActivityType: GroupActivity>(preparationHandler: @escaping () async throws -> ActivityType) { self.init(nibName: nil, bundle: nil) }
  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    let text = UILabel(); text.text = "SharePlay isn’t available here."; text.textAlignment = .center; text.numberOfLines = 0; text.textColor = .secondaryLabel
    text.frame = view.bounds.insetBy(dx: 20, dy: 0); text.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(text)
  }
  open override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    ending = .cancelled; waiting.forEach { $0.resume(returning: .cancelled) }; waiting = []
  }
}
public enum GroupActivitySharingResult: Sendable {
  case cancelled
  case success
}
open class GroupSession<ActivityType: GroupActivity>: NSObject, @unchecked Sendable {
  private var _activity: ActivityType?; open var activity: ActivityType { get { _activity ?? _missing() } set { _activity = newValue } }
  @Published public var state = State.waiting
  open var id: UUID = UUID()
  private var _localParticipant: Participant?; open var localParticipant: Participant { get { if let it = _localParticipant { return it }; let it: Participant = Participant(); _localParticipant = it; return it } set { _localParticipant = newValue } }
  @Published public var activeParticipants: Set<Participant> = []
  open var sceneSessionIdentifier: String? = nil
  open var isLocallyInitiated: Bool = false
  open var systemCoordinator: SystemCoordinator? = nil
  open func join() {  }
  open func leave() {  }
  open func end() {  }
  open func requestForegroundPresentation() {  }
  open func showNotice(_ a: GroupSessionEvent) {  }
  open func postEvent(_ a: GroupSession<ActivityType>.Event) {  }
}
extension GroupActivity {
  /// Nobody can invite this device, so none ever comes.
  public static func sessions() -> GroupSession<Self>.Sessions { .init() }
}
extension GroupSession { public struct Sessions: AsyncSequence, Sendable {
  public struct Iterator: AsyncIteratorProtocol, Sendable {
    public mutating func next() async -> GroupSession<ActivityType>? { await _never() }
  }
  public func makeAsyncIterator() -> Iterator { Iterator() }
} }
/// Waits until the task is cancelled, like a sequence with nothing to report.
func _never<T>() async -> T? { while !Task.isCancelled { try? await Task.sleep(for: .seconds(3600)) }; return nil }
extension GroupSession { public enum State: Sendable, Equatable {
  case waiting
  case joined
  case invalidated(reason: any Error)
  public static func == (a: Self, b: Self) -> Bool {
    switch (a, b) {
    case (.waiting, .waiting), (.joined, .joined): true
    case (.invalidated(let a), .invalidated(let b)): a as NSError == b as NSError
    default: false
    }
  }
} }
public struct GroupSessionEvent: @unchecked Sendable {
  private var _originator: Participant?; public var originator: Participant { get { _originator ?? Participant() } set { _originator = newValue } }
  public var url: URL? = nil
  private var _action: GroupSessionEvent.Action?; public var action: GroupSessionEvent.Action { get { _action ?? GroupSessionEvent.Action() } set { _action = newValue } }
  public init(originator: Participant, action: GroupSessionEvent.Action, url: URL? = nil) { self.originator = originator; self.action = action; self.url = url }
  init() {}
}
extension GroupSessionEvent { public struct Action: @unchecked Sendable {
  private var _which = ""
  public static var play: GroupSessionEvent.Action { var it = Action(); it._which = "play"; return it }
  public static var pause: GroupSessionEvent.Action { var it = Action(); it._which = "pause"; return it }
  public static var seek: GroupSessionEvent.Action { var it = Action(); it._which = "seek"; return it }
  public static var updatedQueue: GroupSessionEvent.Action { var it = Action(); it._which = "updatedQueue"; return it }
  init() {}
  public static func skip(item: String) -> GroupSessionEvent.Action { GroupSessionEvent.Action() }
  public static func updatedQueue(_ a: GroupSessionEvent.Action.QueueChange) -> GroupSessionEvent.Action { GroupSessionEvent.Action() }
} }
extension GroupSessionEvent.Action { public struct QueueChange: @unchecked Sendable {
  init() {}
  public static func added(_ a: GroupSessionEvent.Action.QueueChange.Item) -> GroupSessionEvent.Action.QueueChange { GroupSessionEvent.Action.QueueChange() }
  public static func setUpNext(_ a: GroupSessionEvent.Action.QueueChange.Item) -> GroupSessionEvent.Action.QueueChange { GroupSessionEvent.Action.QueueChange() }
} }
extension GroupSessionEvent.Action.QueueChange { public struct Item: @unchecked Sendable {
  init() {}
  public static func song(_ a: String) -> GroupSessionEvent.Action.QueueChange.Item { GroupSessionEvent.Action.QueueChange.Item() }
  public static func container(_ a: String) -> GroupSessionEvent.Action.QueueChange.Item { GroupSessionEvent.Action.QueueChange.Item() }
} }
extension GroupSession { public struct Event: @unchecked Sendable {
  private var _originator: Participant?; public var originator: Participant { get { _originator ?? Participant() } set { _originator = newValue } }
  public var localizedDescription: String = ""
  public init(originator: Participant, localizedDescription: String) { self.originator = originator; self.localizedDescription = localizedDescription }
  init() {}
} }
public protocol CustomMessageIdentifiable {
  static var messageIdentifier: String { get }
}
extension CustomMessageIdentifiable {
  public static var messageIdentifier: String { "" }
}
public struct Participant: Hashable, @unchecked Sendable {
  public var id: UUID = UUID()
  public var isNearbyWithLocalParticipant: Bool = false
  init() {}
}
open class SystemCoordinator: NSObject, @unchecked Sendable {
  private var _configuration: SystemCoordinator.Configuration?; open var configuration: SystemCoordinator.Configuration { get { if let it = _configuration { return it }; let it: SystemCoordinator.Configuration = SystemCoordinator.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open var remoteParticipantStates: [Participant : SystemCoordinator.ParticipantState] = [:]
  private var _localParticipantState: SystemCoordinator.ParticipantState?; open var localParticipantState: SystemCoordinator.ParticipantState { get { if let it = _localParticipantState { return it }; let it: SystemCoordinator.ParticipantState = SystemCoordinator.ParticipantState(); _localParticipantState = it; return it } set { _localParticipantState = newValue } }
  private var _localParticipantStates: SystemCoordinator.ParticipantStates?; open var localParticipantStates: SystemCoordinator.ParticipantStates { get { if let it = _localParticipantStates { return it }; let it: SystemCoordinator.ParticipantStates = SystemCoordinator.ParticipantStates(); _localParticipantStates = it; return it } set { _localParticipantStates = newValue } }
  private var _groupImmersionStyle: SystemCoordinator.GroupImmersionStyles?; open var groupImmersionStyle: SystemCoordinator.GroupImmersionStyles { get { if let it = _groupImmersionStyle { return it }; let it: SystemCoordinator.GroupImmersionStyles = SystemCoordinator.GroupImmersionStyles(); _groupImmersionStyle = it; return it } set { _groupImmersionStyle = newValue } }
  open func assignRole(_ a: some SpatialTemplateRole) {  }
  open func resignRole() {  }
}
extension SystemCoordinator { public struct Configuration: @unchecked Sendable {
  private var _spatialTemplatePreference: SpatialTemplatePreference?; public var spatialTemplatePreference: SpatialTemplatePreference { get { _spatialTemplatePreference ?? SpatialTemplatePreference() } set { _spatialTemplatePreference = newValue } }
  public var supportsGroupImmersiveSpace: Bool = false
  public init() {  }
} }
public struct SpatialTemplatePreference: @unchecked Sendable {
  private var _which = ""
  public static var none: SpatialTemplatePreference { var it = SpatialTemplatePreference(); it._which = "none"; return it }
  public static var sideBySide: SpatialTemplatePreference { var it = SpatialTemplatePreference(); it._which = "sideBySide"; return it }
  public static var conversational: SpatialTemplatePreference { var it = SpatialTemplatePreference(); it._which = "conversational"; return it }
  public static var surround: SpatialTemplatePreference { var it = SpatialTemplatePreference(); it._which = "surround"; return it }
  init() {}
  public static func custom(_ a: any SpatialTemplate) -> SpatialTemplatePreference { SpatialTemplatePreference() }
  public func contentExtent(_ a: CGFloat) -> SpatialTemplatePreference { SpatialTemplatePreference() }
}
extension SystemCoordinator { public struct ParticipantStates: AsyncSequence, @unchecked Sendable {
  public typealias Element = SystemCoordinator.ParticipantState
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> SystemCoordinator.ParticipantState? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension SystemCoordinator { public struct GroupImmersionStyles: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension SystemCoordinator { public struct ParticipantState: @unchecked Sendable {
  public var isSpatial: Bool = false
  public var pose: Pose3D? = nil
  public var role: (any SpatialTemplateRole)? = nil
  public var seat: SystemCoordinator.ParticipantState.Seat? = nil
  init() {}
} }
extension SystemCoordinator.ParticipantState { public struct Seat: @unchecked Sendable {
  private var _pose: Pose3D?; public var pose: Pose3D { get { _pose ?? _missing() } set { _pose = newValue } }
  public var role: (any SpatialTemplateRole)? = nil
  init() {}
} }
open class GroupActivityAssociationInteraction: NSObject, @unchecked Sendable {
  open var associationKind: GroupActivityAssociationKind? = nil
  public convenience init(associationKind: GroupActivityAssociationKind? = nil) { self.init(); self.associationKind = associationKind }
}
public struct GroupActivityAssociationKind: @unchecked Sendable {
  init() {}
  public static func primary(_ a: String) -> GroupActivityAssociationKind { GroupActivityAssociationKind() }
}
public protocol SpatialTemplate {
  var configuration: SpatialTemplateConfiguration { get }
  var elements: [any SpatialTemplateElement] { get }
}
extension SpatialTemplate {
  public var elements: [any SpatialTemplateElement] { [] }
}
public struct SpatialTemplateConfiguration: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var defaultInitiatorRole: (any SpatialTemplateRole)? = nil
  public init(defaultInitiatorRole: (any SpatialTemplateRole)? = nil) { self.defaultInitiatorRole = defaultInitiatorRole }
  init() {}
}
public struct SpatialTemplateSeatElement: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  private var _position: SpatialTemplateElementPosition?; public var position: SpatialTemplateElementPosition { get { _position ?? SpatialTemplateElementPosition() } set { _position = newValue } }
  private var _direction: SpatialTemplateElementDirection?; public var direction: SpatialTemplateElementDirection { get { _direction ?? SpatialTemplateElementDirection() } set { _direction = newValue } }
  public var role: (any SpatialTemplateRole)? = nil
  public init(position: SpatialTemplateElementPosition, direction: SpatialTemplateElementDirection, role: (any SpatialTemplateRole)? = nil) { self.position = position; self.direction = direction; self.role = role }
  init() {}
}
public protocol SpatialTemplateElement {
  static func seat(position: SpatialTemplateElementPosition, direction: SpatialTemplateElementDirection, role: (any SpatialTemplateRole)?) -> Self
  var position: SpatialTemplateElementPosition { get }
  var direction: SpatialTemplateElementDirection { get }
  var role: (any SpatialTemplateRole)? { get }
}
extension SpatialTemplateElement {
  public var role: (any SpatialTemplateRole)? { nil }
}
public struct SpatialTemplateElementPosition: @unchecked Sendable {
  private var _which = ""
  public static var app: SpatialTemplateElementPosition { var it = SpatialTemplateElementPosition(); it._which = "app"; return it }
  init() {}
  public func offsetBy(x: Double, z: Double) -> SpatialTemplateElementPosition { SpatialTemplateElementPosition() }
}
public struct SpatialTemplateElementDirection: @unchecked Sendable {
  init() {}
  public static func lookingAt(_ a: any SpatialTemplateElement) -> SpatialTemplateElementDirection { SpatialTemplateElementDirection() }
  public static func lookingAt(_ a: SpatialTemplateElementPosition) -> SpatialTemplateElementDirection { SpatialTemplateElementDirection() }
  public static func alignedWith(appAxis: SpatialTemplateElementAxis) -> SpatialTemplateElementDirection { SpatialTemplateElementDirection() }
  public func rotatedBy(_ a: Angle2D) -> SpatialTemplateElementDirection { SpatialTemplateElementDirection() }
}
public struct SpatialTemplateElementAxis: @unchecked Sendable {
  private var _which = ""
  public static var x: SpatialTemplateElementAxis { var it = SpatialTemplateElementAxis(); it._which = "x"; return it }
  public static var z: SpatialTemplateElementAxis { var it = SpatialTemplateElementAxis(); it._which = "z"; return it }
  init() {}
}
public protocol SpatialTemplateRole {
  var roleIdentifier: String { get }
}
extension SpatialTemplateRole {
  public var roleIdentifier: String { "" }
}
open class GroupSessionMessenger: NSObject, @unchecked Sendable {
  open var deliveryMode: GroupSessionMessenger.DeliveryMode = .reliable
  public convenience init<Activity>(session: GroupSession<Activity>) { self.init() }
  public convenience init<Activity>(session: GroupSession<Activity>, deliveryMode: GroupSessionMessenger.DeliveryMode) { self.init(); self.deliveryMode = deliveryMode }
  open func send(_ a: Data, to: Participants = .all) async throws { throw _unavailable() }
  open func send<Message>(_ a: Message, to: Participants = .all) async throws { throw _unavailable() }
  open func send(_ a: Data, to: Participants = .all, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func send<Message>(_ a: Message, to: Participants = .all, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
}
public enum Participants: Sendable {
  case all
  case only(Set<Participant>)
  public static func only(_ a: Participant) -> Participants { .all }
}
extension GroupSessionMessenger {
  public struct Messages<Message>: AsyncSequence, @unchecked Sendable {
    public typealias Element = (Message, MessageContext)
    public struct Iterator: AsyncIteratorProtocol { public mutating func next() async -> Element? { await _never() } }
    public func makeAsyncIterator() -> Iterator { Iterator() }
  }
  /// Nobody else is there to send any.
  public func messages<Message: Decodable>(of type: Message.Type) -> Messages<Message> { .init() }
  public func messages(of type: Data.Type) -> Messages<Data> { .init() }
}
extension GroupSessionMessenger { public struct MessageContext: @unchecked Sendable {
  private var _source: Participant?; public var source: Participant { get { _source ?? Participant() } set { _source = newValue } }
  init() {}
} }
extension GroupSessionMessenger { public enum DeliveryMode: Sendable {
  case reliable
  case unreliable
} }
open class GroupSessionJournal: NSObject, @unchecked Sendable {
  private var _attachments: GroupSessionJournal.Attachments?; open var attachments: GroupSessionJournal.Attachments { get { if let it = _attachments { return it }; let it: GroupSessionJournal.Attachments = GroupSessionJournal.Attachments(); _attachments = it; return it } set { _attachments = newValue } }
  public convenience init<Activity>(session: GroupSession<Activity>) { self.init() }
  open func add<ItemType>(_ a: ItemType) async throws -> GroupSessionJournal.Attachment { throw _unavailable() }
  open func add<ItemType, MetadataType>(_ a: ItemType, metadata: MetadataType) async throws -> GroupSessionJournal.Attachment { throw _unavailable() }
  open func remove(attachment: GroupSessionJournal.Attachment) async throws { throw _unavailable() }
}
extension GroupSessionJournal { public struct Attachments: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public typealias Iterator = AsyncIterator
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
extension GroupSessionJournal { public struct Attachment: Identifiable, @unchecked Sendable {
  public var id: UUID = UUID()
  init() {}
  public func load<AttachmentType>(_ a: AttachmentType.Type) async throws -> AttachmentType { throw _unavailable() }
  public func loadMetadata<MetadataType>(of: MetadataType.Type) async throws -> MetadataType { throw _unavailable() }
} }
/// Nobody is on a call here, so there is never anybody to share with.
public final class GroupStateObserver: ObservableObject, @unchecked Sendable {
  @Published public private(set) var isEligibleForGroupSession = false
  public init() {}
}
