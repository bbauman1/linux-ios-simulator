@_exported import Foundation
import CoreGraphics
import CoreLocation
import FoundationAdditions

// The records of Siri's conversations with apps, from the names in Apple's documentation. Which number stands behind each case of an enumeration is not verified.

public enum INAccountType: Int, Hashable, Sendable, CaseIterable { case unknown, checking, credit, debit, investment, mortgage, prepaid, saving }
open class INAccountTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INAccountType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INAccountType) -> Self { make(.confirmationRequired, value) }
}
open class INActivateCarSignalIntent: INIntent, @unchecked Sendable {
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  open var signals: INCarSignalOptions { get { value("signals") ?? [] } set { set(newValue, "signals") } }
  public convenience init(carName: INSpeakableString?, signals: INCarSignalOptions) { self.init(); with(["carName": carName, "signals": signals]) }
}
public protocol INActivateCarSignalIntentHandling: NSObjectProtocol { func resolveCarName(for intent: INActivateCarSignalIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INActivateCarSignalIntent) async -> INSpeakableStringResolutionResult; func resolveSignals(for intent: INActivateCarSignalIntent, with completion: @escaping (INCarSignalOptionsResolutionResult) -> Void); func resolveSignals(for intent: INActivateCarSignalIntent) async -> INCarSignalOptionsResolutionResult; func confirm(intent: INActivateCarSignalIntent, completion: @escaping (INActivateCarSignalIntentResponse) -> Void); func confirm(intent: INActivateCarSignalIntent) async -> INActivateCarSignalIntentResponse; func handle(intent: INActivateCarSignalIntent, completion: @escaping (INActivateCarSignalIntentResponse) -> Void); func handle(intent: INActivateCarSignalIntent) async -> INActivateCarSignalIntentResponse }
extension INActivateCarSignalIntentHandling {
  public func resolveCarName(for intent: INActivateCarSignalIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INActivateCarSignalIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveSignals(for intent: INActivateCarSignalIntent, with completion: @escaping (INCarSignalOptionsResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCarSignalOptionsResolutionResult = await all.value.0.resolveSignals(for: all.value.1); done.value(answer) } }
  public func resolveSignals(for intent: INActivateCarSignalIntent) async -> INCarSignalOptionsResolutionResult { INCarSignalOptionsResolutionResult.notRequired() }
  public func confirm(intent: INActivateCarSignalIntent, completion: @escaping (INActivateCarSignalIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INActivateCarSignalIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INActivateCarSignalIntent) async -> INActivateCarSignalIntentResponse { INActivateCarSignalIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INActivateCarSignalIntent, completion: @escaping (INActivateCarSignalIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INActivateCarSignalIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INActivateCarSignalIntent) async -> INActivateCarSignalIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INActivateCarSignalIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INActivateCarSignalIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var signals: INCarSignalOptions { get { value("signals") ?? [] } set { set(newValue, "signals") } }
  public convenience init(code: INActivateCarSignalIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INActivateCarSignalIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureRequiringAppLaunch, inProgress, ready, success }
open class INAddMediaIntent: INIntent, @unchecked Sendable {
  open var mediaItems: [INMediaItem]? { get { value("mediaItems") } set { set(newValue, "mediaItems") } }
  open var mediaSearch: INMediaSearch? { get { value("mediaSearch") } set { set(newValue, "mediaSearch") } }
  open var mediaDestination: INMediaDestination? { get { value("mediaDestination") } set { set(newValue, "mediaDestination") } }
  public convenience init(mediaItems: [INMediaItem]? = nil, mediaSearch: INMediaSearch? = nil, mediaDestination: INMediaDestination? = nil) { self.init(); with(["mediaItems": mediaItems, "mediaSearch": mediaSearch, "mediaDestination": mediaDestination]) }
}
public protocol INAddMediaIntentHandling: NSObjectProtocol { func resolveMediaDestination(for intent: INAddMediaIntent, with completion: @escaping (INAddMediaMediaDestinationResolutionResult) -> Void); func resolveMediaDestination(for intent: INAddMediaIntent) async -> INAddMediaMediaDestinationResolutionResult; func resolveMediaItems(for intent: INAddMediaIntent, with completion: @escaping ([INAddMediaMediaItemResolutionResult]) -> Void); func resolveMediaItems(for intent: INAddMediaIntent) async -> [INAddMediaMediaItemResolutionResult]; func confirm(intent: INAddMediaIntent, completion: @escaping (INAddMediaIntentResponse) -> Void); func confirm(intent: INAddMediaIntent) async -> INAddMediaIntentResponse; func handle(intent: INAddMediaIntent, completion: @escaping (INAddMediaIntentResponse) -> Void); func handle(intent: INAddMediaIntent) async -> INAddMediaIntentResponse }
extension INAddMediaIntentHandling {
  public func resolveMediaDestination(for intent: INAddMediaIntent, with completion: @escaping (INAddMediaMediaDestinationResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddMediaMediaDestinationResolutionResult = await all.value.0.resolveMediaDestination(for: all.value.1); done.value(answer) } }
  public func resolveMediaDestination(for intent: INAddMediaIntent) async -> INAddMediaMediaDestinationResolutionResult { INAddMediaMediaDestinationResolutionResult.notRequired() }
  public func resolveMediaItems(for intent: INAddMediaIntent, with completion: @escaping ([INAddMediaMediaItemResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INAddMediaMediaItemResolutionResult] = await all.value.0.resolveMediaItems(for: all.value.1); done.value(answer) } }
  public func resolveMediaItems(for intent: INAddMediaIntent) async -> [INAddMediaMediaItemResolutionResult] { ([INAddMediaMediaItemResolutionResult.notRequired()]) }
  public func confirm(intent: INAddMediaIntent, completion: @escaping (INAddMediaIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddMediaIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INAddMediaIntent) async -> INAddMediaIntentResponse { INAddMediaIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INAddMediaIntent, completion: @escaping (INAddMediaIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddMediaIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INAddMediaIntent) async -> INAddMediaIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INAddMediaIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INAddMediaIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INAddMediaIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INAddMediaIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, handleInApp, failure, failureRequiringAppLaunch }
open class INAddMediaMediaDestinationResolutionResult: INMediaDestinationResolutionResult, @unchecked Sendable {
  public convenience init(mediaDestinationResolutionResult result: INMediaDestinationResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INAddMediaMediaDestinationUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INAddMediaMediaDestinationUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case playlistNameNotFound, playlistNotEditable }
open class INAddMediaMediaItemResolutionResult: INMediaItemResolutionResult, @unchecked Sendable {
  /*@nonobjc*/ open class func successes(with value: [INMediaItem]) -> [INAddMediaMediaItemResolutionResult] { value.map { INAddMediaMediaItemResolutionResult.make(.success, $0) } }
  public convenience init(mediaItemResolutionResult result: INMediaItemResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INAddMediaMediaItemUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INAddMediaMediaItemUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case loginRequired, subscriptionRequired, unsupportedMediaType, explicitContentSettings, cellularDataSettings, restrictedContent, regionRestriction, serviceUnavailable }
open class INAddTasksIntent: INIntent, @unchecked Sendable {
  open var targetTaskList: INTaskList? { get { value("targetTaskList") } set { set(newValue, "targetTaskList") } }
  open var taskTitles: [INSpeakableString]? { get { value("taskTitles") } set { set(newValue, "taskTitles") } }
  open var priority: INTaskPriority { get { value("priority") ?? .unknown } set { set(newValue, "priority") } }
  open var spatialEventTrigger: INSpatialEventTrigger? { get { value("spatialEventTrigger") } set { set(newValue, "spatialEventTrigger") } }
  open var temporalEventTrigger: INTemporalEventTrigger? { get { value("temporalEventTrigger") } set { set(newValue, "temporalEventTrigger") } }
  public convenience init(targetTaskList: INTaskList?, taskTitles: [INSpeakableString]?, spatialEventTrigger: INSpatialEventTrigger?, temporalEventTrigger: INTemporalEventTrigger?, priority: INTaskPriority) { self.init(); with(["targetTaskList": targetTaskList, "taskTitles": taskTitles, "spatialEventTrigger": spatialEventTrigger, "temporalEventTrigger": temporalEventTrigger, "priority": priority]) }
  public convenience init(targetTaskList: INTaskList?, taskTitles: [INSpeakableString]?, spatialEventTrigger: INSpatialEventTrigger?, temporalEventTrigger: INTemporalEventTrigger?) { self.init(); with(["targetTaskList": targetTaskList, "taskTitles": taskTitles, "spatialEventTrigger": spatialEventTrigger, "temporalEventTrigger": temporalEventTrigger]) }
}
public protocol INAddTasksIntentHandling: NSObjectProtocol { func resolveTargetTaskList(for intent: INAddTasksIntent, with completion: @escaping (INAddTasksTargetTaskListResolutionResult) -> Void); func resolveTargetTaskList(for intent: INAddTasksIntent) async -> INAddTasksTargetTaskListResolutionResult; func resolveTaskTitles(for intent: INAddTasksIntent, with completion: @escaping ([INSpeakableStringResolutionResult]) -> Void); func resolveTaskTitles(for intent: INAddTasksIntent) async -> [INSpeakableStringResolutionResult]; func resolveSpatialEventTrigger(for intent: INAddTasksIntent, with completion: @escaping (INSpatialEventTriggerResolutionResult) -> Void); func resolveSpatialEventTrigger(for intent: INAddTasksIntent) async -> INSpatialEventTriggerResolutionResult; func resolveTemporalEventTrigger(for intent: INAddTasksIntent, with completion: @escaping (INAddTasksTemporalEventTriggerResolutionResult) -> Void); func resolveTemporalEventTrigger(for intent: INAddTasksIntent) async -> INAddTasksTemporalEventTriggerResolutionResult; func resolvePriority(for intent: INAddTasksIntent, with completion: @escaping (INTaskPriorityResolutionResult) -> Void); func resolvePriority(for intent: INAddTasksIntent) async -> INTaskPriorityResolutionResult; func resolveTargetTaskList(for intent: INAddTasksIntent, with completion: @escaping (INTaskListResolutionResult) -> Void); func resolveTemporalEventTrigger(for intent: INAddTasksIntent, with completion: @escaping (INTemporalEventTriggerResolutionResult) -> Void); func confirm(intent: INAddTasksIntent, completion: @escaping (INAddTasksIntentResponse) -> Void); func confirm(intent: INAddTasksIntent) async -> INAddTasksIntentResponse; func handle(intent: INAddTasksIntent, completion: @escaping (INAddTasksIntentResponse) -> Void); func handle(intent: INAddTasksIntent) async -> INAddTasksIntentResponse }
extension INAddTasksIntentHandling {
  public func resolveTargetTaskList(for intent: INAddTasksIntent, with completion: @escaping (INAddTasksTargetTaskListResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddTasksTargetTaskListResolutionResult = await all.value.0.resolveTargetTaskList(for: all.value.1); done.value(answer) } }
  public func resolveTargetTaskList(for intent: INAddTasksIntent) async -> INAddTasksTargetTaskListResolutionResult { INAddTasksTargetTaskListResolutionResult.notRequired() }
  public func resolveTaskTitles(for intent: INAddTasksIntent, with completion: @escaping ([INSpeakableStringResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INSpeakableStringResolutionResult] = await all.value.0.resolveTaskTitles(for: all.value.1); done.value(answer) } }
  public func resolveTaskTitles(for intent: INAddTasksIntent) async -> [INSpeakableStringResolutionResult] { ([INSpeakableStringResolutionResult.notRequired()]) }
  public func resolveSpatialEventTrigger(for intent: INAddTasksIntent, with completion: @escaping (INSpatialEventTriggerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpatialEventTriggerResolutionResult = await all.value.0.resolveSpatialEventTrigger(for: all.value.1); done.value(answer) } }
  public func resolveSpatialEventTrigger(for intent: INAddTasksIntent) async -> INSpatialEventTriggerResolutionResult { INSpatialEventTriggerResolutionResult.notRequired() }
  public func resolveTemporalEventTrigger(for intent: INAddTasksIntent, with completion: @escaping (INAddTasksTemporalEventTriggerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddTasksTemporalEventTriggerResolutionResult = await all.value.0.resolveTemporalEventTrigger(for: all.value.1); done.value(answer) } }
  public func resolveTemporalEventTrigger(for intent: INAddTasksIntent) async -> INAddTasksTemporalEventTriggerResolutionResult { INAddTasksTemporalEventTriggerResolutionResult.notRequired() }
  public func resolvePriority(for intent: INAddTasksIntent, with completion: @escaping (INTaskPriorityResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTaskPriorityResolutionResult = await all.value.0.resolvePriority(for: all.value.1); done.value(answer) } }
  public func resolvePriority(for intent: INAddTasksIntent) async -> INTaskPriorityResolutionResult { INTaskPriorityResolutionResult.notRequired() }
  public func resolveTargetTaskList(for intent: INAddTasksIntent, with completion: @escaping (INTaskListResolutionResult) -> Void) { completion(INTaskListResolutionResult.notRequired()) }
  public func resolveTemporalEventTrigger(for intent: INAddTasksIntent, with completion: @escaping (INTemporalEventTriggerResolutionResult) -> Void) { completion(INTemporalEventTriggerResolutionResult.notRequired()) }
  public func confirm(intent: INAddTasksIntent, completion: @escaping (INAddTasksIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddTasksIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INAddTasksIntent) async -> INAddTasksIntentResponse { INAddTasksIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INAddTasksIntent, completion: @escaping (INAddTasksIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAddTasksIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INAddTasksIntent) async -> INAddTasksIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INAddTasksIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INAddTasksIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var addedTasks: [INTask]? { get { value("addedTasks") } set { set(newValue, "addedTasks") } }
  open var modifiedTaskList: INTaskList? { get { value("modifiedTaskList") } set { set(newValue, "modifiedTaskList") } }
  public convenience init(code: INAddTasksIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INAddTasksIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
public enum INAddTasksTargetTaskListConfirmationReason: Int, Hashable, Sendable, CaseIterable { case listShouldBeCreated }
open class INAddTasksTargetTaskListResolutionResult: INTaskListResolutionResult, @unchecked Sendable {
  public convenience init(taskListResolutionResult result: INTaskListResolutionResult) { self.init(result) }
  open class func confirmationRequired(with value: INTaskList?, forReason reason: INAddTasksTargetTaskListConfirmationReason) -> Self { make(.confirmationRequired, value, reason: reason) }
}
open class INAddTasksTemporalEventTriggerResolutionResult: INTemporalEventTriggerResolutionResult, @unchecked Sendable {
  public convenience init(temporalEventTriggerResolutionResult result: INTemporalEventTriggerResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INAddTasksTemporalEventTriggerUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INAddTasksTemporalEventTriggerUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case invalidRecurrence, timeInPast }
open class INAirline: _INRecord, @unchecked Sendable {
  open var name: String? { get { value("name") } set { set(newValue, "name") } }
  open var iataCode: String? { get { value("iataCode") } set { set(newValue, "iataCode") } }
  open var icaoCode: String? { get { value("icaoCode") } set { set(newValue, "icaoCode") } }
  public convenience init(name: String?, iataCode: String?, icaoCode: String?) { self.init(); with(["name": name, "iataCode": iataCode, "icaoCode": icaoCode]) }
}
open class INAirport: _INRecord, @unchecked Sendable {
  open var name: String? { get { value("name") } set { set(newValue, "name") } }
  open var iataCode: String? { get { value("iataCode") } set { set(newValue, "iataCode") } }
  open var icaoCode: String? { get { value("icaoCode") } set { set(newValue, "icaoCode") } }
  public convenience init(name: String?, iataCode: String?, icaoCode: String?) { self.init(); with(["name": name, "iataCode": iataCode, "icaoCode": icaoCode]) }
}
open class INAirportGate: _INRecord, @unchecked Sendable {
  open var airport: INAirport { get { value("airport") ?? INAirport() } set { set(newValue, "airport") } }
  open var terminal: String? { get { value("terminal") } set { set(newValue, "terminal") } }
  open var gate: String? { get { value("gate") } set { set(newValue, "gate") } }
  public convenience init(airport: INAirport, terminal: String?, gate: String?) { self.init(); with(["airport": airport, "terminal": terminal, "gate": gate]) }
}
public enum INAmountType: Int, Hashable, Sendable, CaseIterable { case unknown, minimumDue, amountDue, currentBalance, maximumTransferAmount, minimumTransferAmount, statementBalance }
open class INAnswerCallIntent: INIntent, @unchecked Sendable {
  open var audioRoute: INCallAudioRoute { get { value("audioRoute") ?? .unknown } set { set(newValue, "audioRoute") } }
  open var callIdentifier: String? { get { value("callIdentifier") } set { set(newValue, "callIdentifier") } }
  public convenience init(audioRoute: INCallAudioRoute, callIdentifier: String?) { self.init(); with(["audioRoute": audioRoute, "callIdentifier": callIdentifier]) }
}
public protocol INAnswerCallIntentHandling: NSObjectProtocol { func confirm(intent: INAnswerCallIntent, completion: @escaping (INAnswerCallIntentResponse) -> Void); func confirm(intent: INAnswerCallIntent) async -> INAnswerCallIntentResponse; func handle(intent: INAnswerCallIntent, completion: @escaping (INAnswerCallIntentResponse) -> Void); func handle(intent: INAnswerCallIntent) async -> INAnswerCallIntentResponse }
extension INAnswerCallIntentHandling {
  public func confirm(intent: INAnswerCallIntent, completion: @escaping (INAnswerCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAnswerCallIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INAnswerCallIntent) async -> INAnswerCallIntentResponse { INAnswerCallIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INAnswerCallIntent, completion: @escaping (INAnswerCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAnswerCallIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INAnswerCallIntent) async -> INAnswerCallIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INAnswerCallIntentResponse: INIntentResponse, @unchecked Sendable {
  open var callRecords: [INCallRecord]? { get { value("callRecords") } set { set(newValue, "callRecords") } }
  open var code: INAnswerCallIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INAnswerCallIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INAnswerCallIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, continueInApp, failure, failureRequiringAppLaunch, inProgress, ready, success }
open class INAppendToNoteIntent: INIntent, @unchecked Sendable {
  open var content: INNoteContent? { get { value("content") } set { set(newValue, "content") } }
  open var targetNote: INNote? { get { value("targetNote") } set { set(newValue, "targetNote") } }
  public convenience init(targetNote: INNote?, content: INNoteContent?) { self.init(); with(["targetNote": targetNote, "content": content]) }
}
public protocol INAppendToNoteIntentHandling: NSObjectProtocol { func resolveContent(for intent: INAppendToNoteIntent, with completion: @escaping (INNoteContentResolutionResult) -> Void); func resolveContent(for intent: INAppendToNoteIntent) async -> INNoteContentResolutionResult; func resolveTargetNote(for intent: INAppendToNoteIntent, with completion: @escaping (INNoteResolutionResult) -> Void); func resolveTargetNote(for intent: INAppendToNoteIntent) async -> INNoteResolutionResult; func confirm(intent: INAppendToNoteIntent, completion: @escaping (INAppendToNoteIntentResponse) -> Void); func confirm(intent: INAppendToNoteIntent) async -> INAppendToNoteIntentResponse; func handle(intent: INAppendToNoteIntent, completion: @escaping (INAppendToNoteIntentResponse) -> Void); func handle(intent: INAppendToNoteIntent) async -> INAppendToNoteIntentResponse }
extension INAppendToNoteIntentHandling {
  public func resolveContent(for intent: INAppendToNoteIntent, with completion: @escaping (INNoteContentResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INNoteContentResolutionResult = await all.value.0.resolveContent(for: all.value.1); done.value(answer) } }
  public func resolveContent(for intent: INAppendToNoteIntent) async -> INNoteContentResolutionResult { INNoteContentResolutionResult.notRequired() }
  public func resolveTargetNote(for intent: INAppendToNoteIntent, with completion: @escaping (INNoteResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INNoteResolutionResult = await all.value.0.resolveTargetNote(for: all.value.1); done.value(answer) } }
  public func resolveTargetNote(for intent: INAppendToNoteIntent) async -> INNoteResolutionResult { INNoteResolutionResult.notRequired() }
  public func confirm(intent: INAppendToNoteIntent, completion: @escaping (INAppendToNoteIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAppendToNoteIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INAppendToNoteIntent) async -> INAppendToNoteIntentResponse { INAppendToNoteIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INAppendToNoteIntent, completion: @escaping (INAppendToNoteIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAppendToNoteIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INAppendToNoteIntent) async -> INAppendToNoteIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INAppendToNoteIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INAppendToNoteIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var note: INNote? { get { value("note") } set { set(newValue, "note") } }
  public convenience init(code: INAppendToNoteIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INAppendToNoteIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureCannotUpdatePasswordProtectedNote }
open class INBalanceAmount: _INRecord, @unchecked Sendable {
  open var amount: NSDecimalNumber? { get { value("amount") } set { set(newValue, "amount") } }
  open var currencyCode: String? { get { value("currencyCode") } set { set(newValue, "currencyCode") } }
  open var balanceType: INBalanceType { get { value("balanceType") ?? .unknown } set { set(newValue, "balanceType") } }
  public convenience init(amount: NSDecimalNumber, currencyCode: String) { self.init(); with(["amount": amount, "currencyCode": currencyCode]) }
  public convenience init(amount: NSDecimalNumber, balanceType: INBalanceType) { self.init(); with(["amount": amount, "balanceType": balanceType]) }
}
public enum INBalanceType: Int, Hashable, Sendable, CaseIterable { case unknown, money, points, miles }
open class INBalanceTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INBalanceType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INBalanceType) -> Self { make(.confirmationRequired, value) }
}
open class INBillDetails: _INRecord, @unchecked Sendable {
  open var billPayee: INBillPayee? { get { value("billPayee") } set { set(newValue, "billPayee") } }
  open var paymentDate: DateComponents? { get { value("paymentDate") } set { set(newValue, "paymentDate") } }
  open var paymentStatus: INPaymentStatus { get { value("paymentStatus") ?? .unknown } set { set(newValue, "paymentStatus") } }
  open var billType: INBillType { get { value("billType") ?? .unknown } set { set(newValue, "billType") } }
  open var minimumDue: INCurrencyAmount? { get { value("minimumDue") } set { set(newValue, "minimumDue") } }
  open var amountDue: INCurrencyAmount? { get { value("amountDue") } set { set(newValue, "amountDue") } }
  open var dueDate: DateComponents? { get { value("dueDate") } set { set(newValue, "dueDate") } }
  open var lateFee: INCurrencyAmount? { get { value("lateFee") } set { set(newValue, "lateFee") } }
  public convenience init(billType: INBillType, paymentStatus: INPaymentStatus, billPayee: INBillPayee?, amountDue: INCurrencyAmount?, minimumDue: INCurrencyAmount?, lateFee: INCurrencyAmount?, dueDate: DateComponents?, paymentDate: DateComponents?) { self.init(); with(["billType": billType, "paymentStatus": paymentStatus, "billPayee": billPayee, "amountDue": amountDue, "minimumDue": minimumDue, "lateFee": lateFee, "dueDate": dueDate, "paymentDate": paymentDate]) }
}
open class INBillPayee: _INRecord, @unchecked Sendable {
  open var nickname: INSpeakableString? { get { value("nickname") } set { set(newValue, "nickname") } }
  open var organizationName: INSpeakableString? { get { value("organizationName") } set { set(newValue, "organizationName") } }
  open var accountNumber: String? { get { value("accountNumber") } set { set(newValue, "accountNumber") } }
  public convenience init(nickname: INSpeakableString, number: String?, organizationName: INSpeakableString?) { self.init(); with(["nickname": nickname, "accountNumber": number, "organizationName": organizationName]) }
}
open class INBillPayeeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INBillPayee) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INBillPayee?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INBillPayee]) -> Self { make(.disambiguation, value) }
}
public enum INBillType: Int, Hashable, Sendable, CaseIterable { case unknown, autoInsurance, cable, carLease, carLoan, creditCard, electricity, garbageAndRecycling, gas, healthInsurance, homeInsurance, internet, lifeInsurance, mortgage, musicStreaming, phone, rent, sewer, studentLoan, trafficTicket, tuition, utilities, water }
open class INBillTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INBillType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INBillType) -> Self { make(.confirmationRequired, value) }
}
open class INBoatReservation: INReservation, @unchecked Sendable {
  open var boatTrip: INBoatTrip? { get { value("boatTrip") } set { set(newValue, "boatTrip") } }
  open var reservedSeat: INSeat? { get { value("reservedSeat") } set { set(newValue, "reservedSeat") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, reservedSeat: INSeat?, boatTrip: INBoatTrip?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "reservedSeat": reservedSeat, "boatTrip": boatTrip]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, URL: URL?, reservedSeat: INSeat?, boatTrip: INBoatTrip?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": URL, "reservedSeat": reservedSeat, "boatTrip": boatTrip]) }
}
open class INBoatTrip: _INRecord, @unchecked Sendable {
  open var provider: String? { get { value("provider") } set { set(newValue, "provider") } }
  open var boatName: String? { get { value("boatName") } set { set(newValue, "boatName") } }
  open var boatNumber: String? { get { value("boatNumber") } set { set(newValue, "boatNumber") } }
  open var tripDuration: INDateComponentsRange { get { value("tripDuration") ?? INDateComponentsRange() } set { set(newValue, "tripDuration") } }
  open var departureBoatTerminalLocation: CLPlacemark { get { value("departureBoatTerminalLocation")! } set { set(newValue, "departureBoatTerminalLocation") } }
  open var arrivalBoatTerminalLocation: CLPlacemark { get { value("arrivalBoatTerminalLocation")! } set { set(newValue, "arrivalBoatTerminalLocation") } }
  public convenience init(provider: String?, boatName: String?, boatNumber: String?, tripDuration: INDateComponentsRange, departureBoatTerminalLocation: CLPlacemark, arrivalBoatTerminalLocation: CLPlacemark) { self.init(); with(["provider": provider, "boatName": boatName, "boatNumber": boatNumber, "tripDuration": tripDuration, "departureBoatTerminalLocation": departureBoatTerminalLocation, "arrivalBoatTerminalLocation": arrivalBoatTerminalLocation]) }
}
open class INBookRestaurantReservationIntent: INIntent, @unchecked Sendable {
  open var restaurant: INRestaurant { get { value("restaurant") ?? INRestaurant() } set { set(newValue, "restaurant") } }
  open var bookingDateComponents: DateComponents { get { value("bookingDateComponents") ?? DateComponents() } set { set(newValue, "bookingDateComponents") } }
  open var bookingIdentifier: String? { get { value("bookingIdentifier") } set { set(newValue, "bookingIdentifier") } }
  open var partySize: Int { get { value("partySize") ?? 0 } set { set(newValue, "partySize") } }
  open var guest: INRestaurantGuest? { get { value("guest") } set { set(newValue, "guest") } }
  open var guestProvidedSpecialRequestText: String? { get { value("guestProvidedSpecialRequestText") } set { set(newValue, "guestProvidedSpecialRequestText") } }
  open var selectedOffer: INRestaurantOffer? { get { value("selectedOffer") } set { set(newValue, "selectedOffer") } }
  public convenience init(restaurant: INRestaurant, booking: DateComponents, partySize: Int, bookingIdentifier: String?, guest: INRestaurantGuest?, selectedOffer: INRestaurantOffer?, guestProvidedSpecialRequestText: String?) { self.init(); with(["restaurant": restaurant, "bookingDateComponents": booking, "partySize": partySize, "bookingIdentifier": bookingIdentifier, "guest": guest, "selectedOffer": selectedOffer, "guestProvidedSpecialRequestText": guestProvidedSpecialRequestText]) }
  public convenience init(restaurant: INRestaurant, bookingDateComponents: DateComponents, partySize: Int, bookingIdentifier: String?, guest: INRestaurantGuest?, selectedOffer: INRestaurantOffer?, guestProvidedSpecialRequestText: String?) { self.init(); with(["restaurant": restaurant, "bookingDateComponents": bookingDateComponents, "partySize": partySize, "bookingIdentifier": bookingIdentifier, "guest": guest, "selectedOffer": selectedOffer, "guestProvidedSpecialRequestText": guestProvidedSpecialRequestText]) }
}
public enum INBookRestaurantReservationIntentCode: Int, Hashable, Sendable, CaseIterable { case success, denied, failure, failureRequiringAppLaunch, failureRequiringAppLaunchMustVerifyCredentials, failureRequiringAppLaunchServiceTemporarilyUnavailable }
public protocol INBookRestaurantReservationIntentHandling: NSObjectProtocol { func resolveRestaurant(for intent: INBookRestaurantReservationIntent, completion: @escaping (INRestaurantResolutionResult) -> Void); func resolveRestaurant(for intent: INBookRestaurantReservationIntent) async -> INRestaurantResolutionResult; func resolveBookingDateComponents(for intent: INBookRestaurantReservationIntent, completion: @escaping (INDateComponentsResolutionResult) -> Void); func resolveBookingDateComponents(for intent: INBookRestaurantReservationIntent) async -> INDateComponentsResolutionResult; func resolvePartySize(for intent: INBookRestaurantReservationIntent, completion: @escaping (INIntegerResolutionResult) -> Void); func resolvePartySize(for intent: INBookRestaurantReservationIntent) async -> INIntegerResolutionResult; func resolveGuest(for intent: INBookRestaurantReservationIntent, completion: @escaping (INRestaurantGuestResolutionResult) -> Void); func resolveGuest(for intent: INBookRestaurantReservationIntent) async -> INRestaurantGuestResolutionResult; func resolveGuestProvidedSpecialRequestText(for intent: INBookRestaurantReservationIntent, completion: @escaping (INStringResolutionResult) -> Void); func resolveGuestProvidedSpecialRequestText(for intent: INBookRestaurantReservationIntent) async -> INStringResolutionResult; func confirm(bookRestaurantReservation: INBookRestaurantReservationIntent, completion: @escaping (INBookRestaurantReservationIntentResponse) -> Void); func confirm(bookRestaurantReservation: INBookRestaurantReservationIntent) async -> INBookRestaurantReservationIntentResponse; func handle(bookRestaurantReservation: INBookRestaurantReservationIntent, completion: @escaping (INBookRestaurantReservationIntentResponse) -> Void); func handle(bookRestaurantReservation: INBookRestaurantReservationIntent) async -> INBookRestaurantReservationIntentResponse }
extension INBookRestaurantReservationIntentHandling {
  public func resolveRestaurant(for intent: INBookRestaurantReservationIntent, completion: @escaping (INRestaurantResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRestaurantResolutionResult = await all.value.0.resolveRestaurant(for: all.value.1); done.value(answer) } }
  public func resolveRestaurant(for intent: INBookRestaurantReservationIntent) async -> INRestaurantResolutionResult { INRestaurantResolutionResult.notRequired() }
  public func resolveBookingDateComponents(for intent: INBookRestaurantReservationIntent, completion: @escaping (INDateComponentsResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsResolutionResult = await all.value.0.resolveBookingDateComponents(for: all.value.1); done.value(answer) } }
  public func resolveBookingDateComponents(for intent: INBookRestaurantReservationIntent) async -> INDateComponentsResolutionResult { INDateComponentsResolutionResult.notRequired() }
  public func resolvePartySize(for intent: INBookRestaurantReservationIntent, completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolvePartySize(for: all.value.1); done.value(answer) } }
  public func resolvePartySize(for intent: INBookRestaurantReservationIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func resolveGuest(for intent: INBookRestaurantReservationIntent, completion: @escaping (INRestaurantGuestResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRestaurantGuestResolutionResult = await all.value.0.resolveGuest(for: all.value.1); done.value(answer) } }
  public func resolveGuest(for intent: INBookRestaurantReservationIntent) async -> INRestaurantGuestResolutionResult { INRestaurantGuestResolutionResult.notRequired() }
  public func resolveGuestProvidedSpecialRequestText(for intent: INBookRestaurantReservationIntent, completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveGuestProvidedSpecialRequestText(for: all.value.1); done.value(answer) } }
  public func resolveGuestProvidedSpecialRequestText(for intent: INBookRestaurantReservationIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func confirm(bookRestaurantReservation: INBookRestaurantReservationIntent, completion: @escaping (INBookRestaurantReservationIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, bookRestaurantReservation)); Task { let answer: INBookRestaurantReservationIntentResponse = await all.value.0.confirm(bookRestaurantReservation: all.value.1); done.value(answer) } }
  public func confirm(bookRestaurantReservation: INBookRestaurantReservationIntent) async -> INBookRestaurantReservationIntentResponse { INBookRestaurantReservationIntentResponse(code: .success, userActivity: nil) }
  public func handle(bookRestaurantReservation: INBookRestaurantReservationIntent, completion: @escaping (INBookRestaurantReservationIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, bookRestaurantReservation)); Task { let answer: INBookRestaurantReservationIntentResponse = await all.value.0.handle(bookRestaurantReservation: all.value.1); done.value(answer) } }
  public func handle(bookRestaurantReservation: INBookRestaurantReservationIntent) async -> INBookRestaurantReservationIntentResponse { await withCheckedContinuation { done in handle(bookRestaurantReservation: bookRestaurantReservation, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INBookRestaurantReservationIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INBookRestaurantReservationIntentCode { get { value("code") ?? .success } set { set(newValue, "code") } }
  open var userBooking: INRestaurantReservationUserBooking? { get { value("userBooking") } set { set(newValue, "userBooking") } }
  public convenience init(code: INBookRestaurantReservationIntentCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
open class INBooleanResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Bool) -> Self { make(.success, value) }
}
open class INBusReservation: INReservation, @unchecked Sendable {
  open var busTrip: INBusTrip { get { value("busTrip") ?? INBusTrip() } set { set(newValue, "busTrip") } }
  open var reservedSeat: INSeat? { get { value("reservedSeat") } set { set(newValue, "reservedSeat") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, reservedSeat: INSeat?, busTrip: INBusTrip?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "reservedSeat": reservedSeat, "busTrip": busTrip]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, URL: URL?, reservedSeat: INSeat?, busTrip: INBusTrip?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": URL, "reservedSeat": reservedSeat, "busTrip": busTrip]) }
}
open class INBusTrip: _INRecord, @unchecked Sendable {
  open var arrivalBusStopLocation: CLPlacemark { get { value("arrivalBusStopLocation")! } set { set(newValue, "arrivalBusStopLocation") } }
  open var arrivalPlatform: String? { get { value("arrivalPlatform") } set { set(newValue, "arrivalPlatform") } }
  open var busName: String? { get { value("busName") } set { set(newValue, "busName") } }
  open var busNumber: String? { get { value("busNumber") } set { set(newValue, "busNumber") } }
  open var departureBusStopLocation: CLPlacemark { get { value("departureBusStopLocation")! } set { set(newValue, "departureBusStopLocation") } }
  open var departurePlatform: String? { get { value("departurePlatform") } set { set(newValue, "departurePlatform") } }
  open var provider: String? { get { value("provider") } set { set(newValue, "provider") } }
  open var tripDuration: INDateComponentsRange { get { value("tripDuration") ?? INDateComponentsRange() } set { set(newValue, "tripDuration") } }
  public convenience init(provider: String?, busName: String?, busNumber: String?, tripDuration: INDateComponentsRange, departureBusStopLocation: CLPlacemark, departurePlatform: String?, arrivalBusStopLocation: CLPlacemark, arrivalPlatform: String?) { self.init(); with(["provider": provider, "busName": busName, "busNumber": busNumber, "tripDuration": tripDuration, "departureBusStopLocation": departureBusStopLocation, "departurePlatform": departurePlatform, "arrivalBusStopLocation": arrivalBusStopLocation, "arrivalPlatform": arrivalPlatform]) }
}
public enum INCallAudioRoute: Int, Hashable, Sendable, CaseIterable { case unknown, speakerphoneAudioRoute, bluetoothAudioRoute }
public enum INCallCapability: Int, Hashable, Sendable, CaseIterable { case unknown, audioCall, videoCall }
public struct INCallCapabilityOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let audioCall = Self(rawValue: 1 << 0); public static let videoCall = Self(rawValue: 1 << 1) }
open class INCallCapabilityResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCallCapability) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCallCapability) -> Self { make(.confirmationRequired, value) }
}
public enum INCallDestinationType: Int, Hashable, Sendable, CaseIterable { case unknown, normal, emergency, voicemail, redial, callBack }
open class INCallDestinationTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCallDestinationType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCallDestinationType) -> Self { make(.confirmationRequired, value) }
}
open class INCallGroup: _INRecord, @unchecked Sendable {
  open var groupId: String? { get { value("groupId") } set { set(newValue, "groupId") } }
  open var groupName: String? { get { value("groupName") } set { set(newValue, "groupName") } }
  public convenience init(groupName: String?, groupId: String?) { self.init(); with(["groupName": groupName, "groupId": groupId]) }
}
open class INCallRecord: _INRecord, @unchecked Sendable {
  open var identifier: String { get { value("identifier") ?? "" } set { set(newValue, "identifier") } }
  open var caller: INPerson? { get { value("caller") } set { set(newValue, "caller") } }
  open var callRecordType: INCallRecordType { get { value("callRecordType") ?? .unknown } set { set(newValue, "callRecordType") } }
  open var callCapability: INCallCapability { get { value("callCapability") ?? .unknown } set { set(newValue, "callCapability") } }
  open var dateCreated: Date? { get { value("dateCreated") } set { set(newValue, "dateCreated") } }
  open var callDuration: Double? { get { value("callDuration") } set { set(newValue, "callDuration") } }
  open var unseen: Bool? { get { value("unseen") } set { set(newValue, "unseen") } }
  open var numberOfCalls: Int? { get { value("numberOfCalls") } set { set(newValue, "numberOfCalls") } }
  open var participants: [INPerson]? { get { value("participants") } set { set(newValue, "participants") } }
  public convenience init(identifier: String, dateCreated: Date?, caller: INPerson?, callRecordType: INCallRecordType, callCapability: INCallCapability, callDuration: Double?, unseen: Bool?, numberOfCalls: Int?) { self.init(); with(["identifier": identifier, "dateCreated": dateCreated, "caller": caller, "callRecordType": callRecordType, "callCapability": callCapability, "callDuration": callDuration, "unseen": unseen, "numberOfCalls": numberOfCalls]) }
}
open class INCallRecordFilter: _INRecord, @unchecked Sendable {
  open var callCapability: INCallCapability { get { value("callCapability") ?? .unknown } set { set(newValue, "callCapability") } }
  open var callTypes: INCallRecordTypeOptions { get { value("callTypes") ?? [] } set { set(newValue, "callTypes") } }
  open var participants: [INPerson]? { get { value("participants") } set { set(newValue, "participants") } }
  public convenience init(participants: [INPerson]?, callTypes: INCallRecordTypeOptions, callCapability: INCallCapability) { self.init(); with(["participants": participants, "callTypes": callTypes, "callCapability": callCapability]) }
}
open class INCallRecordResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func confirmationRequired(with value: INCallRecord?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INCallRecord]) -> Self { make(.disambiguation, value) }
  open class func success(with value: INCallRecord) -> Self { make(.success, value) }
}
public enum INCallRecordType: Int, Hashable, Sendable, CaseIterable { case unknown, outgoing, missed, received, latest, voicemail, inProgress, onHold, ringing }
public struct INCallRecordTypeOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let outgoing = Self(rawValue: 1 << 0); public static let missed = Self(rawValue: 1 << 1); public static let received = Self(rawValue: 1 << 2); public static let latest = Self(rawValue: 1 << 3); public static let voicemail = Self(rawValue: 1 << 4); public static let ringing = Self(rawValue: 1 << 5); public static let inProgress = Self(rawValue: 1 << 6); public static let onHold = Self(rawValue: 1 << 7) }
open class INCallRecordTypeOptionsResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCallRecordTypeOptions) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCallRecordTypeOptions) -> Self { make(.confirmationRequired, value) }
}
open class INCallRecordTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCallRecordType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCallRecordType) -> Self { make(.confirmationRequired, value) }
}
public typealias INCallsDomainHandling = INStartAudioCallIntentHandling & INStartVideoCallIntentHandling & INSearchCallHistoryIntentHandling
open class INCancelRideIntent: INIntent, @unchecked Sendable {
  open var rideIdentifier: String { get { value("rideIdentifier") ?? "" } set { set(newValue, "rideIdentifier") } }
  public convenience init(rideIdentifier: String) { self.init(); with(["rideIdentifier": rideIdentifier]) }
}
public protocol INCancelRideIntentHandling: NSObjectProtocol { func confirm(cancelRide: INCancelRideIntent, completion: @escaping (INCancelRideIntentResponse) -> Void); func confirm(cancelRide: INCancelRideIntent) async -> INCancelRideIntentResponse; func handle(cancelRide: INCancelRideIntent, completion: @escaping (INCancelRideIntentResponse) -> Void); func handle(cancelRide: INCancelRideIntent) async -> INCancelRideIntentResponse }
extension INCancelRideIntentHandling {
  public func confirm(cancelRide: INCancelRideIntent, completion: @escaping (INCancelRideIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, cancelRide)); Task { let answer: INCancelRideIntentResponse = await all.value.0.confirm(cancelRide: all.value.1); done.value(answer) } }
  public func confirm(cancelRide: INCancelRideIntent) async -> INCancelRideIntentResponse { INCancelRideIntentResponse(code: .ready, userActivity: nil) }
  public func handle(cancelRide: INCancelRideIntent, completion: @escaping (INCancelRideIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, cancelRide)); Task { let answer: INCancelRideIntentResponse = await all.value.0.handle(cancelRide: all.value.1); done.value(answer) } }
  public func handle(cancelRide: INCancelRideIntent) async -> INCancelRideIntentResponse { await withCheckedContinuation { done in handle(cancelRide: cancelRide, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INCancelRideIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INCancelRideIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var cancellationFee: INCurrencyAmount? { get { value("cancellationFee") } set { set(newValue, "cancellationFee") } }
  open var cancellationFeeThreshold: DateComponents? { get { value("cancellationFeeThreshold") } set { set(newValue, "cancellationFeeThreshold") } }
  public convenience init(code: INCancelRideIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INCancelRideIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, success, failure }
open class INCancelWorkoutIntent: INIntent, @unchecked Sendable {
  open var workoutName: INSpeakableString? { get { value("workoutName") } set { set(newValue, "workoutName") } }
  public convenience init(workoutName: INSpeakableString?) { self.init(); with(["workoutName": workoutName]) }
}
public protocol INCancelWorkoutIntentHandling: NSObjectProtocol { func resolveWorkoutName(for intent: INCancelWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveWorkoutName(for intent: INCancelWorkoutIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INCancelWorkoutIntent, completion: @escaping (INCancelWorkoutIntentResponse) -> Void); func confirm(intent: INCancelWorkoutIntent) async -> INCancelWorkoutIntentResponse; func handle(intent: INCancelWorkoutIntent, completion: @escaping (INCancelWorkoutIntentResponse) -> Void); func handle(intent: INCancelWorkoutIntent) async -> INCancelWorkoutIntentResponse }
extension INCancelWorkoutIntentHandling {
  public func resolveWorkoutName(for intent: INCancelWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveWorkoutName(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutName(for intent: INCancelWorkoutIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INCancelWorkoutIntent, completion: @escaping (INCancelWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCancelWorkoutIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INCancelWorkoutIntent) async -> INCancelWorkoutIntentResponse { INCancelWorkoutIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INCancelWorkoutIntent, completion: @escaping (INCancelWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCancelWorkoutIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INCancelWorkoutIntent) async -> INCancelWorkoutIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INCancelWorkoutIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INCancelWorkoutIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INCancelWorkoutIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INCancelWorkoutIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, success, handleInApp, failure, failureRequiringAppLaunch, failureNoMatchingWorkout }
public enum INCarAirCirculationMode: Int, Hashable, Sendable, CaseIterable { case unknown, freshAir, recirculateAir }
open class INCarAirCirculationModeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCarAirCirculationMode) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCarAirCirculationMode) -> Self { make(.confirmationRequired, value) }
}
public enum INCarAudioSource: Int, Hashable, Sendable, CaseIterable { case sourceUnknown, sourceCarPlay, sourceiPod, sourceRadio, sourceBluetooth, sourceAUX, sourceUSB, sourceMemoryCard, sourceOpticalDrive, sourceHardDrive }
open class INCarAudioSourceResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCarAudioSource) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCarAudioSource) -> Self { make(.confirmationRequired, value) }
}
public typealias INCarCommandsDomainHandling = INActivateCarSignalIntentHandling & INSetCarLockStatusIntentHandling & INGetCarLockStatusIntentHandling & INGetCarPowerLevelStatusIntentHandling
public enum INCarDefroster: Int, Hashable, Sendable, CaseIterable { case unknown, front, rear, all }
open class INCarDefrosterResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCarDefroster) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCarDefroster) -> Self { make(.confirmationRequired, value) }
}
public typealias INCarPlayDomainHandling = INSetAudioSourceInCarIntentHandling & INSetClimateSettingsInCarIntentHandling & INSetDefrosterSettingsInCarIntentHandling & INSetSeatSettingsInCarIntentHandling & INSetProfileInCarIntentHandling & INSaveProfileInCarIntentHandling
public enum INCarSeat: Int, Hashable, Sendable, CaseIterable { case unknown, driver, passenger, frontLeft, frontRight, front, rearLeft, rearRight, rear, thirdRowLeft, thirdRowRight, thirdRow, all }
open class INCarSeatResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCarSeat) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCarSeat) -> Self { make(.confirmationRequired, value) }
}
public struct INCarSignalOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let audible = Self(rawValue: 1 << 0); public static let visible = Self(rawValue: 1 << 1) }
open class INCarSignalOptionsResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCarSignalOptions) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCarSignalOptions) -> Self { make(.confirmationRequired, value) }
}
public enum INConditionalOperator: Int, Hashable, Sendable, CaseIterable { case all, any, none }
open class INCreateNoteIntent: INIntent, @unchecked Sendable {
  open var title: INSpeakableString? { get { value("title") } set { set(newValue, "title") } }
  open var content: INNoteContent? { get { value("content") } set { set(newValue, "content") } }
  open var groupName: INSpeakableString? { get { value("groupName") } set { set(newValue, "groupName") } }
  public convenience init(title: INSpeakableString?, content: INNoteContent?, groupName: INSpeakableString?) { self.init(); with(["title": title, "content": content, "groupName": groupName]) }
}
public protocol INCreateNoteIntentHandling: NSObjectProtocol { func resolveTitle(for intent: INCreateNoteIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveTitle(for intent: INCreateNoteIntent) async -> INSpeakableStringResolutionResult; func resolveContent(for intent: INCreateNoteIntent, with completion: @escaping (INNoteContentResolutionResult) -> Void); func resolveContent(for intent: INCreateNoteIntent) async -> INNoteContentResolutionResult; func resolveGroupName(for intent: INCreateNoteIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveGroupName(for intent: INCreateNoteIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INCreateNoteIntent, completion: @escaping (INCreateNoteIntentResponse) -> Void); func confirm(intent: INCreateNoteIntent) async -> INCreateNoteIntentResponse; func handle(intent: INCreateNoteIntent, completion: @escaping (INCreateNoteIntentResponse) -> Void); func handle(intent: INCreateNoteIntent) async -> INCreateNoteIntentResponse }
extension INCreateNoteIntentHandling {
  public func resolveTitle(for intent: INCreateNoteIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveTitle(for: all.value.1); done.value(answer) } }
  public func resolveTitle(for intent: INCreateNoteIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveContent(for intent: INCreateNoteIntent, with completion: @escaping (INNoteContentResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INNoteContentResolutionResult = await all.value.0.resolveContent(for: all.value.1); done.value(answer) } }
  public func resolveContent(for intent: INCreateNoteIntent) async -> INNoteContentResolutionResult { INNoteContentResolutionResult.notRequired() }
  public func resolveGroupName(for intent: INCreateNoteIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveGroupName(for: all.value.1); done.value(answer) } }
  public func resolveGroupName(for intent: INCreateNoteIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INCreateNoteIntent, completion: @escaping (INCreateNoteIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCreateNoteIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INCreateNoteIntent) async -> INCreateNoteIntentResponse { INCreateNoteIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INCreateNoteIntent, completion: @escaping (INCreateNoteIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCreateNoteIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INCreateNoteIntent) async -> INCreateNoteIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INCreateNoteIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INCreateNoteIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var createdNote: INNote? { get { value("createdNote") } set { set(newValue, "createdNote") } }
  public convenience init(code: INCreateNoteIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INCreateNoteIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INCreateTaskListIntent: INIntent, @unchecked Sendable {
  open var title: INSpeakableString? { get { value("title") } set { set(newValue, "title") } }
  open var taskTitles: [INSpeakableString]? { get { value("taskTitles") } set { set(newValue, "taskTitles") } }
  open var groupName: INSpeakableString? { get { value("groupName") } set { set(newValue, "groupName") } }
  public convenience init(title: INSpeakableString?, taskTitles: [INSpeakableString]?, groupName: INSpeakableString?) { self.init(); with(["title": title, "taskTitles": taskTitles, "groupName": groupName]) }
}
public protocol INCreateTaskListIntentHandling: NSObjectProtocol { func resolveTitle(for intent: INCreateTaskListIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveTitle(for intent: INCreateTaskListIntent) async -> INSpeakableStringResolutionResult; func resolveTaskTitles(for intent: INCreateTaskListIntent, with completion: @escaping ([INSpeakableStringResolutionResult]) -> Void); func resolveTaskTitles(for intent: INCreateTaskListIntent) async -> [INSpeakableStringResolutionResult]; func resolveGroupName(for intent: INCreateTaskListIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveGroupName(for intent: INCreateTaskListIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INCreateTaskListIntent, completion: @escaping (INCreateTaskListIntentResponse) -> Void); func confirm(intent: INCreateTaskListIntent) async -> INCreateTaskListIntentResponse; func handle(intent: INCreateTaskListIntent, completion: @escaping (INCreateTaskListIntentResponse) -> Void); func handle(intent: INCreateTaskListIntent) async -> INCreateTaskListIntentResponse }
extension INCreateTaskListIntentHandling {
  public func resolveTitle(for intent: INCreateTaskListIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveTitle(for: all.value.1); done.value(answer) } }
  public func resolveTitle(for intent: INCreateTaskListIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveTaskTitles(for intent: INCreateTaskListIntent, with completion: @escaping ([INSpeakableStringResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INSpeakableStringResolutionResult] = await all.value.0.resolveTaskTitles(for: all.value.1); done.value(answer) } }
  public func resolveTaskTitles(for intent: INCreateTaskListIntent) async -> [INSpeakableStringResolutionResult] { ([INSpeakableStringResolutionResult.notRequired()]) }
  public func resolveGroupName(for intent: INCreateTaskListIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveGroupName(for: all.value.1); done.value(answer) } }
  public func resolveGroupName(for intent: INCreateTaskListIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INCreateTaskListIntent, completion: @escaping (INCreateTaskListIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCreateTaskListIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INCreateTaskListIntent) async -> INCreateTaskListIntentResponse { INCreateTaskListIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INCreateTaskListIntent, completion: @escaping (INCreateTaskListIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCreateTaskListIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INCreateTaskListIntent) async -> INCreateTaskListIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INCreateTaskListIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INCreateTaskListIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var createdTaskList: INTaskList? { get { value("createdTaskList") } set { set(newValue, "createdTaskList") } }
  public convenience init(code: INCreateTaskListIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INCreateTaskListIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INCurrencyAmount: _INRecord, @unchecked Sendable {
  open var amount: NSDecimalNumber? { get { value("amount") } set { set(newValue, "amount") } }
  open var currencyCode: String? { get { value("currencyCode") } set { set(newValue, "currencyCode") } }
  public convenience init(amount: NSDecimalNumber, currencyCode: String) { self.init(); with(["amount": amount, "currencyCode": currencyCode]) }
}
open class INCurrencyAmountResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INCurrencyAmount) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INCurrencyAmount?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INCurrencyAmount]) -> Self { make(.disambiguation, value) }
}
open class INDailyRoutineRelevanceProvider: INRelevanceProvider, @unchecked Sendable {
  open var situation: INDailyRoutineRelevanceProvider.Situation { get { value("situation") ?? .morning } set { set(newValue, "situation") } }
  public convenience init(situation: INDailyRoutineRelevanceProvider.Situation) { self.init(); with(["situation": situation]) }
}
extension INDailyRoutineRelevanceProvider { public enum Situation: Int, Hashable, Sendable, CaseIterable { case morning, evening, home, work, school, gym, commute, headphonesConnected, activeWorkout, physicalActivityIncomplete } }
open class INDateComponentsRange: _INRecord, @unchecked Sendable {
  open var startDateComponents: DateComponents? { get { value("startDateComponents") } set { set(newValue, "startDateComponents") } }
  open var endDateComponents: DateComponents? { get { value("endDateComponents") } set { set(newValue, "endDateComponents") } }
  open var recurrenceRule: INRecurrenceRule? { get { value("recurrenceRule") } set { set(newValue, "recurrenceRule") } }
  public convenience init(start: DateComponents?, end: DateComponents?) { self.init(); with(["startDateComponents": start, "endDateComponents": end]) }
  public convenience init(start: DateComponents?, end: DateComponents?, recurrenceRule: INRecurrenceRule?) { self.init(); with(["startDateComponents": start, "endDateComponents": end, "recurrenceRule": recurrenceRule]) }
  public convenience init(startDateComponents: DateComponents?, endDateComponents: DateComponents?) { self.init(); with(["startDateComponents": startDateComponents, "endDateComponents": endDateComponents]) }
  public convenience init(startDateComponents: DateComponents?, endDateComponents: DateComponents?, recurrenceRule: INRecurrenceRule?) { self.init(); with(["startDateComponents": startDateComponents, "endDateComponents": endDateComponents, "recurrenceRule": recurrenceRule]) }
}
open class INDateComponentsRangeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INDateComponentsRange) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INDateComponentsRange?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INDateComponentsRange]) -> Self { make(.disambiguation, value) }
}
open class INDateComponentsResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: DateComponents) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: DateComponents?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [DateComponents]) -> Self { make(.disambiguation, value) }
}
open class INDateRelevanceProvider: INRelevanceProvider, @unchecked Sendable {
  open var startDate: Date { get { value("startDate") ?? Date(timeIntervalSinceReferenceDate: 0) } set { set(newValue, "startDate") } }
  open var endDate: Date? { get { value("endDate") } set { set(newValue, "endDate") } }
  public convenience init(start: Date, end: Date?) { self.init(); with(["startDate": start, "endDate": end]) }
  public convenience init(startDate: Date, endDate: Date?) { self.init(); with(["startDate": startDate, "endDate": endDate]) }
}
public enum INDateSearchType: Int, Hashable, Sendable, CaseIterable { case unknown, byDueDate, byModifiedDate, byCreatedDate }
open class INDateSearchTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INDateSearchType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INDateSearchType) -> Self { make(.confirmationRequired, value) }
}
public struct INDayOfWeekOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let monday = Self(rawValue: 1 << 0); public static let tuesday = Self(rawValue: 1 << 1); public static let wednesday = Self(rawValue: 1 << 2); public static let thursday = Self(rawValue: 1 << 3); public static let friday = Self(rawValue: 1 << 4); public static let saturday = Self(rawValue: 1 << 5); public static let sunday = Self(rawValue: 1 << 6) }
open class INDefaultCardTemplate: _INRecord, @unchecked Sendable {
  open var title: String { get { value("title") ?? "" } set { set(newValue, "title") } }
  open var subtitle: String? { get { value("subtitle") } set { set(newValue, "subtitle") } }
  open var image: INImage? { get { value("image") } set { set(newValue, "image") } }
  public convenience init(title: String) { self.init(); with(["title": title]) }
}
open class INDeleteTasksIntent: INIntent, @unchecked Sendable {
  open var taskList: INTaskList? { get { value("taskList") } set { set(newValue, "taskList") } }
  open var tasks: [INTask]? { get { value("tasks") } set { set(newValue, "tasks") } }
  open var all: Bool? { get { value("all") } set { set(newValue, "all") } }
  public convenience init(taskList: INTaskList?, tasks: [INTask]?, all: Bool?) { self.init(); with(["taskList": taskList, "tasks": tasks, "all": all]) }
}
public protocol INDeleteTasksIntentHandling: NSObjectProtocol { func resolveTaskList(for intent: INDeleteTasksIntent, with completion: @escaping (INDeleteTasksTaskListResolutionResult) -> Void); func resolveTaskList(for intent: INDeleteTasksIntent) async -> INDeleteTasksTaskListResolutionResult; func resolveTasks(for intent: INDeleteTasksIntent, with completion: @escaping ([INDeleteTasksTaskResolutionResult]) -> Void); func resolveTasks(for intent: INDeleteTasksIntent) async -> [INDeleteTasksTaskResolutionResult]; func confirm(intent: INDeleteTasksIntent, completion: @escaping (INDeleteTasksIntentResponse) -> Void); func confirm(intent: INDeleteTasksIntent) async -> INDeleteTasksIntentResponse; func handle(intent: INDeleteTasksIntent, completion: @escaping (INDeleteTasksIntentResponse) -> Void); func handle(intent: INDeleteTasksIntent) async -> INDeleteTasksIntentResponse }
extension INDeleteTasksIntentHandling {
  public func resolveTaskList(for intent: INDeleteTasksIntent, with completion: @escaping (INDeleteTasksTaskListResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDeleteTasksTaskListResolutionResult = await all.value.0.resolveTaskList(for: all.value.1); done.value(answer) } }
  public func resolveTaskList(for intent: INDeleteTasksIntent) async -> INDeleteTasksTaskListResolutionResult { INDeleteTasksTaskListResolutionResult.notRequired() }
  public func resolveTasks(for intent: INDeleteTasksIntent, with completion: @escaping ([INDeleteTasksTaskResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INDeleteTasksTaskResolutionResult] = await all.value.0.resolveTasks(for: all.value.1); done.value(answer) } }
  public func resolveTasks(for intent: INDeleteTasksIntent) async -> [INDeleteTasksTaskResolutionResult] { ([INDeleteTasksTaskResolutionResult.notRequired()]) }
  public func confirm(intent: INDeleteTasksIntent, completion: @escaping (INDeleteTasksIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDeleteTasksIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INDeleteTasksIntent) async -> INDeleteTasksIntentResponse { INDeleteTasksIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INDeleteTasksIntent, completion: @escaping (INDeleteTasksIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDeleteTasksIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INDeleteTasksIntent) async -> INDeleteTasksIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INDeleteTasksIntentResponse: INIntentResponse, @unchecked Sendable {
  open var deletedTasks: [INTask]? { get { value("deletedTasks") } set { set(newValue, "deletedTasks") } }
  open var code: INDeleteTasksIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INDeleteTasksIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INDeleteTasksIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INDeleteTasksTaskListResolutionResult: INTaskListResolutionResult, @unchecked Sendable {
  public convenience init(taskListResolutionResult result: INTaskListResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INDeleteTasksTaskListUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INDeleteTasksTaskListUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case noTaskListFound }
open class INDeleteTasksTaskResolutionResult: INTaskResolutionResult, @unchecked Sendable {
  public convenience init(taskResolutionResult result: INTaskResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INDeleteTasksTaskUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INDeleteTasksTaskUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case noTasksFound, noTasksInApp }
open class INDoubleResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Double) -> Self { make(.success, value) }
}
open class INEditMessageIntent: INIntent, @unchecked Sendable {
  open var editedContent: String? { get { value("editedContent") } set { set(newValue, "editedContent") } }
  open var messageIdentifier: String? { get { value("messageIdentifier") } set { set(newValue, "messageIdentifier") } }
  public convenience init(messageIdentifier: String?, editedContent: String?) { self.init(); with(["messageIdentifier": messageIdentifier, "editedContent": editedContent]) }
}
public protocol INEditMessageIntentHandling: NSObjectProtocol { func confirm(intent: INEditMessageIntent, completion: @escaping (INEditMessageIntentResponse) -> Void); func confirm(intent: INEditMessageIntent) async -> INEditMessageIntentResponse; func handle(intent: INEditMessageIntent, completion: @escaping (INEditMessageIntentResponse) -> Void); func handle(intent: INEditMessageIntent) async -> INEditMessageIntentResponse; func resolveEditedContent(for intent: INEditMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveEditedContent(for intent: INEditMessageIntent) async -> INStringResolutionResult }
extension INEditMessageIntentHandling {
  public func confirm(intent: INEditMessageIntent, completion: @escaping (INEditMessageIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INEditMessageIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INEditMessageIntent) async -> INEditMessageIntentResponse { INEditMessageIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INEditMessageIntent, completion: @escaping (INEditMessageIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INEditMessageIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INEditMessageIntent) async -> INEditMessageIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
  public func resolveEditedContent(for intent: INEditMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveEditedContent(for: all.value.1); done.value(answer) } }
  public func resolveEditedContent(for intent: INEditMessageIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
}
open class INEditMessageIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INEditMessageIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INEditMessageIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INEditMessageIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureMessageNotFound, failureMessageServiceNotAvailable, failureMessageTypeUnsupported, failurePastEditTimeLimit, failureRequiringAppLaunch, failureRequiringInAppAuthentication, failureUnsupportedOnService, inProgress, ready, success }
open class INEndWorkoutIntent: INIntent, @unchecked Sendable {
  open var workoutName: INSpeakableString? { get { value("workoutName") } set { set(newValue, "workoutName") } }
  public convenience init(workoutName: INSpeakableString?) { self.init(); with(["workoutName": workoutName]) }
}
public protocol INEndWorkoutIntentHandling: NSObjectProtocol { func resolveWorkoutName(for intent: INEndWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveWorkoutName(for intent: INEndWorkoutIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INEndWorkoutIntent, completion: @escaping (INEndWorkoutIntentResponse) -> Void); func confirm(intent: INEndWorkoutIntent) async -> INEndWorkoutIntentResponse; func handle(intent: INEndWorkoutIntent, completion: @escaping (INEndWorkoutIntentResponse) -> Void); func handle(intent: INEndWorkoutIntent) async -> INEndWorkoutIntentResponse }
extension INEndWorkoutIntentHandling {
  public func resolveWorkoutName(for intent: INEndWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveWorkoutName(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutName(for intent: INEndWorkoutIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INEndWorkoutIntent, completion: @escaping (INEndWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INEndWorkoutIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INEndWorkoutIntent) async -> INEndWorkoutIntentResponse { INEndWorkoutIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INEndWorkoutIntent, completion: @escaping (INEndWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INEndWorkoutIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INEndWorkoutIntent) async -> INEndWorkoutIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INEndWorkoutIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INEndWorkoutIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INEndWorkoutIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INEndWorkoutIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, success, handleInApp, failure, failureRequiringAppLaunch, failureNoMatchingWorkout }
open class INEnergyResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Measurement<UnitEnergy>) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Measurement<UnitEnergy>?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [Measurement<UnitEnergy>]) -> Self { make(.disambiguation, value) }
}
open class INFileResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INFile) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INFile?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INFile]) -> Self { make(.disambiguation, value) }
}
open class INFlight: _INRecord, @unchecked Sendable {
  open var airline: INAirline { get { value("airline") ?? INAirline() } set { set(newValue, "airline") } }
  open var flightNumber: String { get { value("flightNumber") ?? "" } set { set(newValue, "flightNumber") } }
  open var boardingTime: INDateComponentsRange? { get { value("boardingTime") } set { set(newValue, "boardingTime") } }
  open var flightDuration: INDateComponentsRange { get { value("flightDuration") ?? INDateComponentsRange() } set { set(newValue, "flightDuration") } }
  open var departureAirportGate: INAirportGate { get { value("departureAirportGate") ?? INAirportGate() } set { set(newValue, "departureAirportGate") } }
  open var arrivalAirportGate: INAirportGate { get { value("arrivalAirportGate") ?? INAirportGate() } set { set(newValue, "arrivalAirportGate") } }
  public convenience init(airline: INAirline, flightNumber: String, boardingTime: INDateComponentsRange?, flightDuration: INDateComponentsRange, departureAirportGate: INAirportGate, arrivalAirportGate: INAirportGate) { self.init(); with(["airline": airline, "flightNumber": flightNumber, "boardingTime": boardingTime, "flightDuration": flightDuration, "departureAirportGate": departureAirportGate, "arrivalAirportGate": arrivalAirportGate]) }
}
open class INFlightReservation: INReservation, @unchecked Sendable {
  open var flight: INFlight { get { value("flight") ?? INFlight() } set { set(newValue, "flight") } }
  open var reservedSeat: INSeat? { get { value("reservedSeat") } set { set(newValue, "reservedSeat") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, reservedSeat: INSeat?, flight: INFlight) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "reservedSeat": reservedSeat, "flight": flight]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, reservedSeat: INSeat?, flight: INFlight) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "reservedSeat": reservedSeat, "flight": flight]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, URL: URL?, reservedSeat: INSeat?, flight: INFlight) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": URL, "reservedSeat": reservedSeat, "flight": flight]) }
}
open class INFocusStatus: _INRecord, @unchecked Sendable {
  open var isFocused: Bool? { get { value("isFocused") } set { set(newValue, "isFocused") } }
  public convenience init(isFocused: Bool?) { self.init(); with(["isFocused": isFocused]) }
}
public enum INFocusStatusAuthorizationStatus: Int, Hashable, Sendable, CaseIterable { case notDetermined, restricted, denied, authorized }
open class INGetAvailableRestaurantReservationBookingDefaultsIntent: INIntent, @unchecked Sendable {
  open var restaurant: INRestaurant? { get { value("restaurant") } set { set(newValue, "restaurant") } }
  public convenience init(restaurant: INRestaurant?) { self.init(); with(["restaurant": restaurant]) }
}
public protocol INGetAvailableRestaurantReservationBookingDefaultsIntentHandling: NSObjectProtocol { func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingDefaultsIntent, completion: @escaping (INRestaurantResolutionResult) -> Void); func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingDefaultsIntent) async -> INRestaurantResolutionResult; func confirm(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingDefaultsIntentResponse) -> Void); func confirm(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent) async -> INGetAvailableRestaurantReservationBookingDefaultsIntentResponse; func handle(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingDefaultsIntentResponse) -> Void); func handle(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent) async -> INGetAvailableRestaurantReservationBookingDefaultsIntentResponse }
extension INGetAvailableRestaurantReservationBookingDefaultsIntentHandling {
  public func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingDefaultsIntent, completion: @escaping (INRestaurantResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRestaurantResolutionResult = await all.value.0.resolveRestaurant(for: all.value.1); done.value(answer) } }
  public func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingDefaultsIntent) async -> INRestaurantResolutionResult { INRestaurantResolutionResult.notRequired() }
  public func confirm(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingDefaultsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getAvailableRestaurantReservationBookingDefaults)); Task { let answer: INGetAvailableRestaurantReservationBookingDefaultsIntentResponse = await all.value.0.confirm(getAvailableRestaurantReservationBookingDefaults: all.value.1); done.value(answer) } }
  public func confirm(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent) async -> INGetAvailableRestaurantReservationBookingDefaultsIntentResponse { INGetAvailableRestaurantReservationBookingDefaultsIntentResponse() }
  public func handle(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingDefaultsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getAvailableRestaurantReservationBookingDefaults)); Task { let answer: INGetAvailableRestaurantReservationBookingDefaultsIntentResponse = await all.value.0.handle(getAvailableRestaurantReservationBookingDefaults: all.value.1); done.value(answer) } }
  public func handle(getAvailableRestaurantReservationBookingDefaults: INGetAvailableRestaurantReservationBookingDefaultsIntent) async -> INGetAvailableRestaurantReservationBookingDefaultsIntentResponse { await withCheckedContinuation { done in handle(getAvailableRestaurantReservationBookingDefaults: getAvailableRestaurantReservationBookingDefaults, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetAvailableRestaurantReservationBookingDefaultsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetAvailableRestaurantReservationBookingDefaultsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var defaultBookingDate: Date { get { value("defaultBookingDate") ?? Date(timeIntervalSinceReferenceDate: 0) } set { set(newValue, "defaultBookingDate") } }
  open var defaultPartySize: Int { get { value("defaultPartySize") ?? 0 } set { set(newValue, "defaultPartySize") } }
  open var maximumPartySize: NSNumber? { get { value("maximumPartySize") } set { set(newValue, "maximumPartySize") } }
  open var minimumPartySize: NSNumber? { get { value("minimumPartySize") } set { set(newValue, "minimumPartySize") } }
  open var providerImage: INImage { get { value("providerImage") ?? INImage() } set { set(newValue, "providerImage") } }
  public convenience init(defaultPartySize: Int, defaultBooking: Date, code: INGetAvailableRestaurantReservationBookingDefaultsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["defaultPartySize": defaultPartySize, "defaultBookingDate": defaultBooking, "code": code]); self.userActivity = userActivity }
  public convenience init(defaultPartySize: Int, defaultBookingDate: Date, code: INGetAvailableRestaurantReservationBookingDefaultsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["defaultPartySize": defaultPartySize, "defaultBookingDate": defaultBookingDate, "code": code]); self.userActivity = userActivity }
}
public enum INGetAvailableRestaurantReservationBookingDefaultsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, success, failure }
open class INGetAvailableRestaurantReservationBookingsIntent: INIntent, @unchecked Sendable {
  open var restaurant: INRestaurant { get { value("restaurant") ?? INRestaurant() } set { set(newValue, "restaurant") } }
  open var partySize: Int { get { value("partySize") ?? 0 } set { set(newValue, "partySize") } }
  open var preferredBookingDateComponents: DateComponents? { get { value("preferredBookingDateComponents") } set { set(newValue, "preferredBookingDateComponents") } }
  open var earliestBookingDateForResults: Date? { get { value("earliestBookingDateForResults") } set { set(newValue, "earliestBookingDateForResults") } }
  open var latestBookingDateForResults: Date? { get { value("latestBookingDateForResults") } set { set(newValue, "latestBookingDateForResults") } }
  open var maximumNumberOfResults: NSNumber? { get { value("maximumNumberOfResults") } set { set(newValue, "maximumNumberOfResults") } }
  public convenience init(restaurant: INRestaurant, partySize: Int, preferredBooking: DateComponents?, maximumNumberOfResults: NSNumber?, earliestBookingDateForResults: Date?, latestBookingDateForResults: Date?) { self.init(); with(["restaurant": restaurant, "partySize": partySize, "preferredBookingDateComponents": preferredBooking, "maximumNumberOfResults": maximumNumberOfResults, "earliestBookingDateForResults": earliestBookingDateForResults, "latestBookingDateForResults": latestBookingDateForResults]) }
  public convenience init(restaurant: INRestaurant, partySize: Int, preferredBookingDateComponents: DateComponents?, maximumNumberOfResults: NSNumber?, earliestBookingDateForResults: Date?, latestBookingDateForResults: Date?) { self.init(); with(["restaurant": restaurant, "partySize": partySize, "preferredBookingDateComponents": preferredBookingDateComponents, "maximumNumberOfResults": maximumNumberOfResults, "earliestBookingDateForResults": earliestBookingDateForResults, "latestBookingDateForResults": latestBookingDateForResults]) }
}
public enum INGetAvailableRestaurantReservationBookingsIntentCode: Int, Hashable, Sendable, CaseIterable { case success, failure, failureRequestUnsatisfiable, failureRequestUnspecified }
public protocol INGetAvailableRestaurantReservationBookingsIntentHandling: NSObjectProtocol { func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INRestaurantResolutionResult) -> Void); func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingsIntent) async -> INRestaurantResolutionResult; func resolvePartySize(for intent: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INIntegerResolutionResult) -> Void); func resolvePartySize(for intent: INGetAvailableRestaurantReservationBookingsIntent) async -> INIntegerResolutionResult; func resolvePreferredBookingDateComponents(for intent: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INDateComponentsResolutionResult) -> Void); func resolvePreferredBookingDateComponents(for intent: INGetAvailableRestaurantReservationBookingsIntent) async -> INDateComponentsResolutionResult; func confirm(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingsIntentResponse) -> Void); func confirm(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent) async -> INGetAvailableRestaurantReservationBookingsIntentResponse; func handle(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingsIntentResponse) -> Void); func handle(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent) async -> INGetAvailableRestaurantReservationBookingsIntentResponse }
extension INGetAvailableRestaurantReservationBookingsIntentHandling {
  public func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INRestaurantResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRestaurantResolutionResult = await all.value.0.resolveRestaurant(for: all.value.1); done.value(answer) } }
  public func resolveRestaurant(for intent: INGetAvailableRestaurantReservationBookingsIntent) async -> INRestaurantResolutionResult { INRestaurantResolutionResult.notRequired() }
  public func resolvePartySize(for intent: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolvePartySize(for: all.value.1); done.value(answer) } }
  public func resolvePartySize(for intent: INGetAvailableRestaurantReservationBookingsIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func resolvePreferredBookingDateComponents(for intent: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INDateComponentsResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsResolutionResult = await all.value.0.resolvePreferredBookingDateComponents(for: all.value.1); done.value(answer) } }
  public func resolvePreferredBookingDateComponents(for intent: INGetAvailableRestaurantReservationBookingsIntent) async -> INDateComponentsResolutionResult { INDateComponentsResolutionResult.notRequired() }
  public func confirm(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getAvailableRestaurantReservationBookings)); Task { let answer: INGetAvailableRestaurantReservationBookingsIntentResponse = await all.value.0.confirm(getAvailableRestaurantReservationBookings: all.value.1); done.value(answer) } }
  public func confirm(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent) async -> INGetAvailableRestaurantReservationBookingsIntentResponse { INGetAvailableRestaurantReservationBookingsIntentResponse() }
  public func handle(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent, completion: @escaping (INGetAvailableRestaurantReservationBookingsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getAvailableRestaurantReservationBookings)); Task { let answer: INGetAvailableRestaurantReservationBookingsIntentResponse = await all.value.0.handle(getAvailableRestaurantReservationBookings: all.value.1); done.value(answer) } }
  public func handle(getAvailableRestaurantReservationBookings: INGetAvailableRestaurantReservationBookingsIntent) async -> INGetAvailableRestaurantReservationBookingsIntentResponse { await withCheckedContinuation { done in handle(getAvailableRestaurantReservationBookings: getAvailableRestaurantReservationBookings, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetAvailableRestaurantReservationBookingsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var availableBookings: [INRestaurantReservationBooking] { get { value("availableBookings") ?? [] } set { set(newValue, "availableBookings") } }
  open var localizedRestaurantDescriptionText: String? { get { value("localizedRestaurantDescriptionText") } set { set(newValue, "localizedRestaurantDescriptionText") } }
  open var localizedBookingAdvisementText: String? { get { value("localizedBookingAdvisementText") } set { set(newValue, "localizedBookingAdvisementText") } }
  open var termsAndConditions: INTermsAndConditions? { get { value("termsAndConditions") } set { set(newValue, "termsAndConditions") } }
  open var code: INGetAvailableRestaurantReservationBookingsIntentCode { get { value("code") ?? .success } set { set(newValue, "code") } }
  public convenience init(availableBookings: [INRestaurantReservationBooking], code: INGetAvailableRestaurantReservationBookingsIntentCode, userActivity: NSUserActivity?) { self.init(); with(["availableBookings": availableBookings, "code": code]); self.userActivity = userActivity }
}
open class INGetCarLockStatusIntent: INIntent, @unchecked Sendable {
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  public convenience init(carName: INSpeakableString?) { self.init(); with(["carName": carName]) }
}
public protocol INGetCarLockStatusIntentHandling: NSObjectProtocol { func resolveCarName(for intent: INGetCarLockStatusIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INGetCarLockStatusIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INGetCarLockStatusIntent, completion: @escaping (INGetCarLockStatusIntentResponse) -> Void); func confirm(intent: INGetCarLockStatusIntent) async -> INGetCarLockStatusIntentResponse; func handle(intent: INGetCarLockStatusIntent, completion: @escaping (INGetCarLockStatusIntentResponse) -> Void); func handle(intent: INGetCarLockStatusIntent) async -> INGetCarLockStatusIntentResponse }
extension INGetCarLockStatusIntentHandling {
  public func resolveCarName(for intent: INGetCarLockStatusIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INGetCarLockStatusIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INGetCarLockStatusIntent, completion: @escaping (INGetCarLockStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetCarLockStatusIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INGetCarLockStatusIntent) async -> INGetCarLockStatusIntentResponse { INGetCarLockStatusIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INGetCarLockStatusIntent, completion: @escaping (INGetCarLockStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetCarLockStatusIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INGetCarLockStatusIntent) async -> INGetCarLockStatusIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetCarLockStatusIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetCarLockStatusIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var locked: Bool? { get { value("locked") } set { set(newValue, "locked") } }
  public convenience init(code: INGetCarLockStatusIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INGetCarLockStatusIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureRequiringAppLaunch, inProgress, ready, success }
open class INGetCarPowerLevelStatusIntent: INIntent, @unchecked Sendable {
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  public convenience init(carName: INSpeakableString?) { self.init(); with(["carName": carName]) }
}
public protocol INGetCarPowerLevelStatusIntentHandling: NSObjectProtocol { func resolveCarName(for intent: INGetCarPowerLevelStatusIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INGetCarPowerLevelStatusIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INGetCarPowerLevelStatusIntent, completion: @escaping (INGetCarPowerLevelStatusIntentResponse) -> Void); func confirm(intent: INGetCarPowerLevelStatusIntent) async -> INGetCarPowerLevelStatusIntentResponse; func handle(intent: INGetCarPowerLevelStatusIntent, completion: @escaping (INGetCarPowerLevelStatusIntentResponse) -> Void); func handle(intent: INGetCarPowerLevelStatusIntent) async -> INGetCarPowerLevelStatusIntentResponse }
extension INGetCarPowerLevelStatusIntentHandling {
  public func resolveCarName(for intent: INGetCarPowerLevelStatusIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INGetCarPowerLevelStatusIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INGetCarPowerLevelStatusIntent, completion: @escaping (INGetCarPowerLevelStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetCarPowerLevelStatusIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INGetCarPowerLevelStatusIntent) async -> INGetCarPowerLevelStatusIntentResponse { INGetCarPowerLevelStatusIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INGetCarPowerLevelStatusIntent, completion: @escaping (INGetCarPowerLevelStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetCarPowerLevelStatusIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INGetCarPowerLevelStatusIntent) async -> INGetCarPowerLevelStatusIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetCarPowerLevelStatusIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetCarPowerLevelStatusIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var carIdentifier: String? { get { value("carIdentifier") } set { set(newValue, "carIdentifier") } }
  open var chargePercentRemaining: Float? { get { value("chargePercentRemaining") } set { set(newValue, "chargePercentRemaining") } }
  open var fuelPercentRemaining: Float? { get { value("fuelPercentRemaining") } set { set(newValue, "fuelPercentRemaining") } }
  open var maximumDistance: Measurement<UnitLength>? { get { value("maximumDistance") } set { set(newValue, "maximumDistance") } }
  open var distanceRemaining: Measurement<UnitLength>? { get { value("distanceRemaining") } set { set(newValue, "distanceRemaining") } }
  open var maximumDistanceElectric: Measurement<UnitLength>? { get { value("maximumDistanceElectric") } set { set(newValue, "maximumDistanceElectric") } }
  open var distanceRemainingElectric: Measurement<UnitLength>? { get { value("distanceRemainingElectric") } set { set(newValue, "distanceRemainingElectric") } }
  open var maximumDistanceFuel: Measurement<UnitLength>? { get { value("maximumDistanceFuel") } set { set(newValue, "maximumDistanceFuel") } }
  open var distanceRemainingFuel: Measurement<UnitLength>? { get { value("distanceRemainingFuel") } set { set(newValue, "distanceRemainingFuel") } }
  open var activeConnector: INCar.ChargingConnectorType? { get { value("activeConnector") } set { set(newValue, "activeConnector") } }
  open var charging: Bool? { get { value("charging") } set { set(newValue, "charging") } }
  open var minutesToFull: Int? { get { value("minutesToFull") } set { set(newValue, "minutesToFull") } }
  open var dateOfLastStateUpdate: DateComponents? { get { value("dateOfLastStateUpdate") } set { set(newValue, "dateOfLastStateUpdate") } }
  open var minimumBatteryCapacity: Measurement<UnitEnergy>? { get { value("minimumBatteryCapacity") } set { set(newValue, "minimumBatteryCapacity") } }
  open var maximumBatteryCapacity: Measurement<UnitEnergy>? { get { value("maximumBatteryCapacity") } set { set(newValue, "maximumBatteryCapacity") } }
  open var currentBatteryCapacity: Measurement<UnitEnergy>? { get { value("currentBatteryCapacity") } set { set(newValue, "currentBatteryCapacity") } }
  open var chargingFormulaArguments: [String : Any]? { get { value("chargingFormulaArguments") } set { set(newValue, "chargingFormulaArguments") } }
  open var consumptionFormulaArguments: [String : Any]? { get { value("consumptionFormulaArguments") } set { set(newValue, "consumptionFormulaArguments") } }
  public convenience init(code: INGetCarPowerLevelStatusIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INGetCarPowerLevelStatusIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureRequiringAppLaunch, inProgress, ready, success }
open class INGetReservationDetailsIntent: INIntent, @unchecked Sendable {
  open var reservationContainerReference: INSpeakableString? { get { value("reservationContainerReference") } set { set(newValue, "reservationContainerReference") } }
  open var reservationItemReferences: [INSpeakableString]? { get { value("reservationItemReferences") } set { set(newValue, "reservationItemReferences") } }
  public convenience init(reservationContainerReference: INSpeakableString?, reservationItemReferences: [INSpeakableString]?) { self.init(); with(["reservationContainerReference": reservationContainerReference, "reservationItemReferences": reservationItemReferences]) }
}
open class INGetReservationDetailsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var reservations: [INReservation]? { get { value("reservations") } set { set(newValue, "reservations") } }
  open var code: INGetReservationDetailsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INGetReservationDetailsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INGetReservationDetailsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INGetRestaurantGuestIntent: INIntent, @unchecked Sendable {}
public protocol INGetRestaurantGuestIntentHandling: NSObjectProtocol { func confirm(getRestaurantGuest: INGetRestaurantGuestIntent, completion: @escaping (INGetRestaurantGuestIntentResponse) -> Void); func confirm(getRestaurantGuest: INGetRestaurantGuestIntent) async -> INGetRestaurantGuestIntentResponse; func handle(getRestaurantGuest: INGetRestaurantGuestIntent, completion: @escaping (INGetRestaurantGuestIntentResponse) -> Void); func handle(getRestaurantGuest: INGetRestaurantGuestIntent) async -> INGetRestaurantGuestIntentResponse }
extension INGetRestaurantGuestIntentHandling {
  public func confirm(getRestaurantGuest: INGetRestaurantGuestIntent, completion: @escaping (INGetRestaurantGuestIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getRestaurantGuest)); Task { let answer: INGetRestaurantGuestIntentResponse = await all.value.0.confirm(getRestaurantGuest: all.value.1); done.value(answer) } }
  public func confirm(getRestaurantGuest: INGetRestaurantGuestIntent) async -> INGetRestaurantGuestIntentResponse { INGetRestaurantGuestIntentResponse(code: .success, userActivity: nil) }
  public func handle(getRestaurantGuest: INGetRestaurantGuestIntent, completion: @escaping (INGetRestaurantGuestIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getRestaurantGuest)); Task { let answer: INGetRestaurantGuestIntentResponse = await all.value.0.handle(getRestaurantGuest: all.value.1); done.value(answer) } }
  public func handle(getRestaurantGuest: INGetRestaurantGuestIntent) async -> INGetRestaurantGuestIntentResponse { await withCheckedContinuation { done in handle(getRestaurantGuest: getRestaurantGuest, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetRestaurantGuestIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetRestaurantGuestIntentResponseCode { get { value("code") ?? .success } set { set(newValue, "code") } }
  open var guest: INRestaurantGuest? { get { value("guest") } set { set(newValue, "guest") } }
  open var guestDisplayPreferences: INRestaurantGuestDisplayPreferences? { get { value("guestDisplayPreferences") } set { set(newValue, "guestDisplayPreferences") } }
  public convenience init(code: INGetRestaurantGuestIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INGetRestaurantGuestIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case success, failure }
open class INGetRideStatusIntent: INIntent, @unchecked Sendable {}
public protocol INGetRideStatusIntentHandling: NSObjectProtocol { func confirm(intent: INGetRideStatusIntent, completion: @escaping (INGetRideStatusIntentResponse) -> Void); func confirm(intent: INGetRideStatusIntent) async -> INGetRideStatusIntentResponse; func handle(intent: INGetRideStatusIntent, completion: @escaping (INGetRideStatusIntentResponse) -> Void); func handle(intent: INGetRideStatusIntent) async -> INGetRideStatusIntentResponse }
extension INGetRideStatusIntentHandling {
  public func confirm(intent: INGetRideStatusIntent, completion: @escaping (INGetRideStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetRideStatusIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INGetRideStatusIntent) async -> INGetRideStatusIntentResponse { INGetRideStatusIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INGetRideStatusIntent, completion: @escaping (INGetRideStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetRideStatusIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INGetRideStatusIntent) async -> INGetRideStatusIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetRideStatusIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetRideStatusIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var rideStatus: INRideStatus? { get { value("rideStatus") } set { set(newValue, "rideStatus") } }
  public convenience init(code: INGetRideStatusIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INGetRideStatusIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureRequiringAppLaunchMustVerifyCredentials, failureRequiringAppLaunchServiceTemporarilyUnavailable }
open class INGetUserCurrentRestaurantReservationBookingsIntent: INIntent, @unchecked Sendable {
  open var restaurant: INRestaurant? { get { value("restaurant") } set { set(newValue, "restaurant") } }
  open var reservationIdentifier: String? { get { value("reservationIdentifier") } set { set(newValue, "reservationIdentifier") } }
  open var maximumNumberOfResults: NSNumber? { get { value("maximumNumberOfResults") } set { set(newValue, "maximumNumberOfResults") } }
  open var earliestBookingDateForResults: Date? { get { value("earliestBookingDateForResults") } set { set(newValue, "earliestBookingDateForResults") } }
  public convenience init(restaurant: INRestaurant?, reservationIdentifier: String?, maximumNumberOfResults: NSNumber?, earliestBookingDateForResults: Date?) { self.init(); with(["restaurant": restaurant, "reservationIdentifier": reservationIdentifier, "maximumNumberOfResults": maximumNumberOfResults, "earliestBookingDateForResults": earliestBookingDateForResults]) }
}
public protocol INGetUserCurrentRestaurantReservationBookingsIntentHandling: NSObjectProtocol { func resolveRestaurant(for intent: INGetUserCurrentRestaurantReservationBookingsIntent, completion: @escaping (INRestaurantResolutionResult) -> Void); func resolveRestaurant(for intent: INGetUserCurrentRestaurantReservationBookingsIntent) async -> INRestaurantResolutionResult; func confirm(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent, completion: @escaping (INGetUserCurrentRestaurantReservationBookingsIntentResponse) -> Void); func confirm(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent) async -> INGetUserCurrentRestaurantReservationBookingsIntentResponse; func handle(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent, completion: @escaping (INGetUserCurrentRestaurantReservationBookingsIntentResponse) -> Void); func handle(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent) async -> INGetUserCurrentRestaurantReservationBookingsIntentResponse }
extension INGetUserCurrentRestaurantReservationBookingsIntentHandling {
  public func resolveRestaurant(for intent: INGetUserCurrentRestaurantReservationBookingsIntent, completion: @escaping (INRestaurantResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRestaurantResolutionResult = await all.value.0.resolveRestaurant(for: all.value.1); done.value(answer) } }
  public func resolveRestaurant(for intent: INGetUserCurrentRestaurantReservationBookingsIntent) async -> INRestaurantResolutionResult { INRestaurantResolutionResult.notRequired() }
  public func confirm(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent, completion: @escaping (INGetUserCurrentRestaurantReservationBookingsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getUserCurrentRestaurantReservationBookings)); Task { let answer: INGetUserCurrentRestaurantReservationBookingsIntentResponse = await all.value.0.confirm(getUserCurrentRestaurantReservationBookings: all.value.1); done.value(answer) } }
  public func confirm(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent) async -> INGetUserCurrentRestaurantReservationBookingsIntentResponse { INGetUserCurrentRestaurantReservationBookingsIntentResponse() }
  public func handle(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent, completion: @escaping (INGetUserCurrentRestaurantReservationBookingsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, getUserCurrentRestaurantReservationBookings)); Task { let answer: INGetUserCurrentRestaurantReservationBookingsIntentResponse = await all.value.0.handle(getUserCurrentRestaurantReservationBookings: all.value.1); done.value(answer) } }
  public func handle(getUserCurrentRestaurantReservationBookings: INGetUserCurrentRestaurantReservationBookingsIntent) async -> INGetUserCurrentRestaurantReservationBookingsIntentResponse { await withCheckedContinuation { done in handle(getUserCurrentRestaurantReservationBookings: getUserCurrentRestaurantReservationBookings, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetUserCurrentRestaurantReservationBookingsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetUserCurrentRestaurantReservationBookingsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var userCurrentBookings: [INRestaurantReservationUserBooking] { get { value("userCurrentBookings") ?? [] } set { set(newValue, "userCurrentBookings") } }
  public convenience init(userCurrentBookings: [INRestaurantReservationUserBooking], code: INGetUserCurrentRestaurantReservationBookingsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["userCurrentBookings": userCurrentBookings, "code": code]); self.userActivity = userActivity }
}
public enum INGetUserCurrentRestaurantReservationBookingsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, success, failure, failureRequestUnsatisfiable }
open class INGetVisualCodeIntent: INIntent, @unchecked Sendable {
  open var visualCodeType: INVisualCodeType { get { value("visualCodeType") ?? .unknown } set { set(newValue, "visualCodeType") } }
  public convenience init(visualCodeType: INVisualCodeType) { self.init(); with(["visualCodeType": visualCodeType]) }
}
public protocol INGetVisualCodeIntentHandling: NSObjectProtocol { func resolveVisualCodeType(for intent: INGetVisualCodeIntent, with completion: @escaping (INVisualCodeTypeResolutionResult) -> Void); func resolveVisualCodeType(for intent: INGetVisualCodeIntent) async -> INVisualCodeTypeResolutionResult; func confirm(intent: INGetVisualCodeIntent, completion: @escaping (INGetVisualCodeIntentResponse) -> Void); func confirm(intent: INGetVisualCodeIntent) async -> INGetVisualCodeIntentResponse; func handle(intent: INGetVisualCodeIntent, completion: @escaping (INGetVisualCodeIntentResponse) -> Void); func handle(intent: INGetVisualCodeIntent) async -> INGetVisualCodeIntentResponse }
extension INGetVisualCodeIntentHandling {
  public func resolveVisualCodeType(for intent: INGetVisualCodeIntent, with completion: @escaping (INVisualCodeTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INVisualCodeTypeResolutionResult = await all.value.0.resolveVisualCodeType(for: all.value.1); done.value(answer) } }
  public func resolveVisualCodeType(for intent: INGetVisualCodeIntent) async -> INVisualCodeTypeResolutionResult { INVisualCodeTypeResolutionResult.notRequired() }
  public func confirm(intent: INGetVisualCodeIntent, completion: @escaping (INGetVisualCodeIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetVisualCodeIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INGetVisualCodeIntent) async -> INGetVisualCodeIntentResponse { INGetVisualCodeIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INGetVisualCodeIntent, completion: @escaping (INGetVisualCodeIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INGetVisualCodeIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INGetVisualCodeIntent) async -> INGetVisualCodeIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INGetVisualCodeIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INGetVisualCodeIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var visualCodeImage: INImage? { get { value("visualCodeImage") } set { set(newValue, "visualCodeImage") } }
  public convenience init(code: INGetVisualCodeIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INGetVisualCodeIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, inProgress, success, failure, failureRequiringAppLaunch, failureAppConfigurationRequired }
open class INHangUpCallIntent: INIntent, @unchecked Sendable {
  open var callIdentifier: String? { get { value("callIdentifier") } set { set(newValue, "callIdentifier") } }
  public convenience init(callIdentifier: String?) { self.init(); with(["callIdentifier": callIdentifier]) }
}
public protocol INHangUpCallIntentHandling: NSObjectProtocol { func confirm(intent: INHangUpCallIntent, completion: @escaping (INHangUpCallIntentResponse) -> Void); func confirm(intent: INHangUpCallIntent) async -> INHangUpCallIntentResponse; func handle(intent: INHangUpCallIntent, completion: @escaping (INHangUpCallIntentResponse) -> Void); func handle(intent: INHangUpCallIntent) async -> INHangUpCallIntentResponse }
extension INHangUpCallIntentHandling {
  public func confirm(intent: INHangUpCallIntent, completion: @escaping (INHangUpCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INHangUpCallIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INHangUpCallIntent) async -> INHangUpCallIntentResponse { INHangUpCallIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INHangUpCallIntent, completion: @escaping (INHangUpCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INHangUpCallIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INHangUpCallIntent) async -> INHangUpCallIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INHangUpCallIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INHangUpCallIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INHangUpCallIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INHangUpCallIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureNoCallToHangUp, failureRequiringAppLaunch, inProgress, ready, success }
open class INImageNoteContent: INNoteContent, @unchecked Sendable {
  open var image: INImage? { get { value("image") } set { set(newValue, "image") } }
  public convenience init(image: INImage) { self.init(); with(["image": image]) }
}
open class INIntegerResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Int) -> Self { make(.success, value) }
}
open class INIntentDonationMetadata: _INRecord, @unchecked Sendable {}
public enum INIntentHandlingStatus: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, deferredToApplication, userConfirmationRequired }
public enum INInteractionDirection: Int, Hashable, Sendable, CaseIterable { case unspecified, outgoing, incoming }
open class INLengthResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Measurement<UnitLength>) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Measurement<UnitLength>?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [Measurement<UnitLength>]) -> Self { make(.disambiguation, value) }
}
open class INListCarsIntent: INIntent, @unchecked Sendable {}
public protocol INListCarsIntentHandling: NSObjectProtocol { func confirm(intent: INListCarsIntent, completion: @escaping (INListCarsIntentResponse) -> Void); func confirm(intent: INListCarsIntent) async -> INListCarsIntentResponse; func handle(intent: INListCarsIntent, completion: @escaping (INListCarsIntentResponse) -> Void); func handle(intent: INListCarsIntent) async -> INListCarsIntentResponse }
extension INListCarsIntentHandling {
  public func confirm(intent: INListCarsIntent, completion: @escaping (INListCarsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INListCarsIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INListCarsIntent) async -> INListCarsIntentResponse { INListCarsIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INListCarsIntent, completion: @escaping (INListCarsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INListCarsIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INListCarsIntent) async -> INListCarsIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INListCarsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INListCarsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var cars: [INCar]? { get { value("cars") } set { set(newValue, "cars") } }
  public convenience init(code: INListCarsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INListCarsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureRequiringAppLaunch, inProgress, ready, success }
open class INListRideOptionsIntent: INIntent, @unchecked Sendable {
  open var pickupLocation: CLPlacemark? { get { value("pickupLocation") } set { set(newValue, "pickupLocation") } }
  open var dropOffLocation: CLPlacemark? { get { value("dropOffLocation") } set { set(newValue, "dropOffLocation") } }
  public convenience init(pickupLocation: CLPlacemark?, dropOffLocation: CLPlacemark?) { self.init(); with(["pickupLocation": pickupLocation, "dropOffLocation": dropOffLocation]) }
}
public protocol INListRideOptionsIntentHandling: NSObjectProtocol { func resolvePickupLocation(for intent: INListRideOptionsIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolvePickupLocation(for intent: INListRideOptionsIntent) async -> INPlacemarkResolutionResult; func resolveDropOffLocation(for intent: INListRideOptionsIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolveDropOffLocation(for intent: INListRideOptionsIntent) async -> INPlacemarkResolutionResult; func confirm(intent: INListRideOptionsIntent, completion: @escaping (INListRideOptionsIntentResponse) -> Void); func confirm(intent: INListRideOptionsIntent) async -> INListRideOptionsIntentResponse; func handle(intent: INListRideOptionsIntent, completion: @escaping (INListRideOptionsIntentResponse) -> Void); func handle(intent: INListRideOptionsIntent) async -> INListRideOptionsIntentResponse }
extension INListRideOptionsIntentHandling {
  public func resolvePickupLocation(for intent: INListRideOptionsIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolvePickupLocation(for: all.value.1); done.value(answer) } }
  public func resolvePickupLocation(for intent: INListRideOptionsIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func resolveDropOffLocation(for intent: INListRideOptionsIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolveDropOffLocation(for: all.value.1); done.value(answer) } }
  public func resolveDropOffLocation(for intent: INListRideOptionsIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func confirm(intent: INListRideOptionsIntent, completion: @escaping (INListRideOptionsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INListRideOptionsIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INListRideOptionsIntent) async -> INListRideOptionsIntentResponse { INListRideOptionsIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INListRideOptionsIntent, completion: @escaping (INListRideOptionsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INListRideOptionsIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INListRideOptionsIntent) async -> INListRideOptionsIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INListRideOptionsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INListRideOptionsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var rideOptions: [INRideOption]? { get { value("rideOptions") } set { set(newValue, "rideOptions") } }
  open var expirationDate: Date? { get { value("expirationDate") } set { set(newValue, "expirationDate") } }
  open var paymentMethods: [INPaymentMethod]? { get { value("paymentMethods") } set { set(newValue, "paymentMethods") } }
  public convenience init(code: INListRideOptionsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INListRideOptionsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureRequiringAppLaunchMustVerifyCredentials, failureRequiringAppLaunchNoServiceInArea, failureRequiringAppLaunchServiceTemporarilyUnavailable, failureRequiringAppLaunchPreviousRideNeedsCompletion, failurePreviousRideNeedsFeedback }
open class INLocationRelevanceProvider: INRelevanceProvider, @unchecked Sendable {
  open var region: CLRegion { get { value("region")! } set { set(newValue, "region") } }
  public convenience init(region: CLRegion) { self.init(); with(["region": region]) }
}
public enum INLocationSearchType: Int, Hashable, Sendable, CaseIterable { case unknown, byLocationTrigger }
open class INLocationSearchTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INLocationSearchType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INLocationSearchType) -> Self { make(.confirmationRequired, value) }
}
open class INLodgingReservation: INReservation, @unchecked Sendable {
  open var lodgingBusinessLocation: CLPlacemark { get { value("lodgingBusinessLocation")! } set { set(newValue, "lodgingBusinessLocation") } }
  open var reservationDuration: INDateComponentsRange { get { value("reservationDuration") ?? INDateComponentsRange() } set { set(newValue, "reservationDuration") } }
  open var numberOfAdults: Int? { get { value("numberOfAdults") } set { set(newValue, "numberOfAdults") } }
  open var numberOfChildren: Int? { get { value("numberOfChildren") } set { set(newValue, "numberOfChildren") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, lodgingBusinessLocation: CLPlacemark, reservationDuration: INDateComponentsRange, numberOfAdults: Int?, numberOfChildren: Int?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "lodgingBusinessLocation": lodgingBusinessLocation, "reservationDuration": reservationDuration, "numberOfAdults": numberOfAdults, "numberOfChildren": numberOfChildren]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, lodgingBusinessLocation: CLPlacemark, reservationDuration: INDateComponentsRange, numberOfAdults: Int?, numberOfChildren: Int?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "lodgingBusinessLocation": lodgingBusinessLocation, "reservationDuration": reservationDuration, "numberOfAdults": numberOfAdults, "numberOfChildren": numberOfChildren]) }
}
open class INMassResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Measurement<UnitMass>) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Measurement<UnitMass>?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [Measurement<UnitMass>]) -> Self { make(.disambiguation, value) }
}
public enum INMediaAffinityType: Int, Hashable, Sendable, CaseIterable { case unknown, like, dislike }
open class INMediaAffinityTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INMediaAffinityType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INMediaAffinityType) -> Self { make(.confirmationRequired, value) }
}
open class INMediaDestinationReference: _INRecord, @unchecked Sendable {
  open var playlistName: String? { get { value("playlistName") } set { set(newValue, "playlistName") } }
  open var mediaDestinationType: INMediaDestinationType { get { value("mediaDestinationType") ?? .unknown } set { set(newValue, "mediaDestinationType") } }
}
open class INMediaDestinationResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INMediaDestination) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INMediaDestination?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INMediaDestination]) -> Self { make(.disambiguation, value) }
}
public enum INMediaDestinationType: Int, Hashable, Sendable, CaseIterable { case unknown, library, playlist }
open class INMediaItem: _INRecord, @unchecked Sendable {
  open var artwork: INImage? { get { value("artwork") } set { set(newValue, "artwork") } }
  open var identifier: String? { get { value("identifier") } set { set(newValue, "identifier") } }
  open var title: String? { get { value("title") } set { set(newValue, "title") } }
  open var artist: String? { get { value("artist") } set { set(newValue, "artist") } }
  open var type: INMediaItemType { get { value("type") ?? .unknown } set { set(newValue, "type") } }
  public convenience init(identifier: String?, title: String?, type: INMediaItemType, artwork: INImage?) { self.init(); with(["identifier": identifier, "title": title, "type": type, "artwork": artwork]) }
  public convenience init(identifier: String?, title: String?, type: INMediaItemType, artwork: INImage?, artist: String?) { self.init(); with(["identifier": identifier, "title": title, "type": type, "artwork": artwork, "artist": artist]) }
}
open class INMediaItemResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INMediaItem) -> Self { make(.success, value) }
  open class func successes(with value: [INMediaItem]) -> [INMediaItemResolutionResult] { value.map { make(.success, $0) } }
  open class func confirmationRequired(with value: INMediaItem?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INMediaItem]) -> Self { make(.disambiguation, value) }
}
public enum INMediaItemType: Int, Hashable, Sendable, CaseIterable { case unknown, station, radioStation, algorithmicRadioStation, album, artist, musicStation, musicVideo, playlist, song, music, movie, tvShow, tvShowEpisode, podcastEpisode, podcastPlaylist, podcastShow, podcastStation, audioBook, news, genre }
public enum INMediaReference: Int, Hashable, Sendable, CaseIterable { case unknown, currentlyPlaying, my }
open class INMediaSearch: _INRecord, @unchecked Sendable {
  open var genreNames: [String]? { get { value("genreNames") } set { set(newValue, "genreNames") } }
  open var mediaIdentifier: String? { get { value("mediaIdentifier") } set { set(newValue, "mediaIdentifier") } }
  open var mediaName: String? { get { value("mediaName") } set { set(newValue, "mediaName") } }
  open var mediaType: INMediaItemType { get { value("mediaType") ?? .unknown } set { set(newValue, "mediaType") } }
  open var moodNames: [String]? { get { value("moodNames") } set { set(newValue, "moodNames") } }
  open var reference: INMediaReference { get { value("reference") ?? .unknown } set { set(newValue, "reference") } }
  open var releaseDate: INDateComponentsRange? { get { value("releaseDate") } set { set(newValue, "releaseDate") } }
  open var sortOrder: INMediaSortOrder { get { value("sortOrder") ?? .unknown } set { set(newValue, "sortOrder") } }
  open var activityNames: [String]? { get { value("activityNames") } set { set(newValue, "activityNames") } }
  open var albumName: String? { get { value("albumName") } set { set(newValue, "albumName") } }
  open var artistName: String? { get { value("artistName") } set { set(newValue, "artistName") } }
  public convenience init(mediaType: INMediaItemType, sortOrder: INMediaSortOrder, mediaName: String?, artistName: String?, albumName: String?, genreNames: [String]?, moodNames: [String]?, releaseDate: INDateComponentsRange?, reference: INMediaReference, mediaIdentifier: String?) { self.init(); with(["mediaType": mediaType, "sortOrder": sortOrder, "mediaName": mediaName, "artistName": artistName, "albumName": albumName, "genreNames": genreNames, "moodNames": moodNames, "releaseDate": releaseDate, "reference": reference, "mediaIdentifier": mediaIdentifier]) }
}
public enum INMediaSortOrder: Int, Hashable, Sendable, CaseIterable { case unknown, newest, oldest, best, worst, popular, unpopular, trending, recommended }
open class INMessage: _INRecord, @unchecked Sendable {
  open var identifier: String { get { value("identifier") ?? "" } set { set(newValue, "identifier") } }
  open var conversationIdentifier: String? { get { value("conversationIdentifier") } set { set(newValue, "conversationIdentifier") } }
  open var sender: INPerson? { get { value("sender") } set { set(newValue, "sender") } }
  open var recipients: [INPerson]? { get { value("recipients") } set { set(newValue, "recipients") } }
  open var content: String? { get { value("content") } set { set(newValue, "content") } }
  open var audioMessageFile: INFile? { get { value("audioMessageFile") } set { set(newValue, "audioMessageFile") } }
  open var dateSent: Date? { get { value("dateSent") } set { set(newValue, "dateSent") } }
  open var groupName: INSpeakableString? { get { value("groupName") } set { set(newValue, "groupName") } }
  open var messageType: INMessageType { get { value("messageType") ?? .unspecified } set { set(newValue, "messageType") } }
  open var serviceName: String? { get { value("serviceName") } set { set(newValue, "serviceName") } }
  open var attachmentFiles: [INFile]? { get { value("attachmentFiles") } set { set(newValue, "attachmentFiles") } }
  open var linkMetadata: INMessageLinkMetadata? { get { value("linkMetadata") } set { set(newValue, "linkMetadata") } }
  open var numberOfAttachments: NSNumber? { get { value("numberOfAttachments") } set { set(newValue, "numberOfAttachments") } }
  open var reaction: INMessageReaction? { get { value("reaction") } set { set(newValue, "reaction") } }
  open var sticker: INSticker? { get { value("sticker") } set { set(newValue, "sticker") } }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, messageType: INMessageType, serviceName: String?, audioMessageFile: INFile?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "messageType": messageType, "serviceName": serviceName, "audioMessageFile": audioMessageFile]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, messageType: INMessageType, serviceName: String?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "messageType": messageType, "serviceName": serviceName]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, messageType: INMessageType) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "messageType": messageType]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, messageType: INMessageType) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "messageType": messageType]) }
  public convenience init(identifier: String, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?) { self.init(); with(["identifier": identifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, messageType: INMessageType, serviceName: String?, attachmentFiles: [INFile]?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "messageType": messageType, "serviceName": serviceName, "attachmentFiles": attachmentFiles]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, serviceName: String?, linkMetadata: INMessageLinkMetadata?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "serviceName": serviceName, "linkMetadata": linkMetadata]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, serviceName: String?, messageType: INMessageType, numberOfAttachments: NSNumber?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "serviceName": serviceName, "messageType": messageType, "numberOfAttachments": numberOfAttachments]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, serviceName: String?, messageType: INMessageType, referencedMessage: INMessage?, reaction: INMessageReaction?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "serviceName": serviceName, "messageType": messageType, "referencedMessages": referencedMessage, "reaction": reaction]) }
  public convenience init(identifier: String, conversationIdentifier: String?, content: String?, dateSent: Date?, sender: INPerson?, recipients: [INPerson]?, groupName: INSpeakableString?, serviceName: String?, messageType: INMessageType, referencedMessage: INMessage?, sticker: INSticker?, reaction: INMessageReaction?) { self.init(); with(["identifier": identifier, "conversationIdentifier": conversationIdentifier, "content": content, "dateSent": dateSent, "sender": sender, "recipients": recipients, "groupName": groupName, "serviceName": serviceName, "messageType": messageType, "referencedMessages": referencedMessage, "sticker": sticker, "reaction": reaction]) }
}
public enum INMessageAttribute: Int, Hashable, Sendable, CaseIterable { case unknown, read, unread, flagged, unflagged, played }
public struct INMessageAttributeOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let read = Self(rawValue: 1 << 0); public static let unread = Self(rawValue: 1 << 1); public static let flagged = Self(rawValue: 1 << 2); public static let unflagged = Self(rawValue: 1 << 3); public static let played = Self(rawValue: 1 << 4) }
open class INMessageAttributeOptionsResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INMessageAttributeOptions) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INMessageAttributeOptions) -> Self { make(.confirmationRequired, value) }
}
open class INMessageAttributeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INMessageAttribute) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INMessageAttribute) -> Self { make(.confirmationRequired, value) }
}
open class INMessageLinkMetadata: _INRecord, @unchecked Sendable {
  open var linkURL: URL? { get { value("linkURL") } set { set(newValue, "linkURL") } }
  open var openGraphType: String? { get { value("openGraphType") } set { set(newValue, "openGraphType") } }
  open var siteName: String? { get { value("siteName") } set { set(newValue, "siteName") } }
  open var summary: String? { get { value("summary") } set { set(newValue, "summary") } }
  open var title: String? { get { value("title") } set { set(newValue, "title") } }
  public convenience init(siteName: String?, summary: String?, title: String?, openGraphType: String?, linkURL: URL?) { self.init(); with(["siteName": siteName, "summary": summary, "title": title, "openGraphType": openGraphType, "linkURL": linkURL]) }
}
open class INMessageReaction: _INRecord, @unchecked Sendable {
  open var emoji: String? { get { value("emoji") } set { set(newValue, "emoji") } }
  open var reactionDescription: String? { get { value("reactionDescription") } set { set(newValue, "reactionDescription") } }
  open var reactionType: INMessageReactionType { get { value("reactionType") ?? .unknown } set { set(newValue, "reactionType") } }
  public convenience init(reactionType: INMessageReactionType, reactionDescription: String?, emoji: String?) { self.init(); with(["reactionType": reactionType, "reactionDescription": reactionDescription, "emoji": emoji]) }
}
public enum INMessageReactionType: Int, Hashable, Sendable, CaseIterable { case unknown, emoji, generic }
public enum INMessageType: Int, Hashable, Sendable, CaseIterable { case unspecified, text, animoji, audio, digitalTouch, handwriting, sticker, link, file, activitySnippet, mediaCalendar, mediaLocation, mediaAddressCard, mediaImage, mediaVideo, mediaPass, mediaAudio, paymentNote, paymentRequest, paymentSent, tapbackLiked, tapbackDisliked, tapbackEmphasized, tapbackLoved, tapbackQuestioned, tapbackLaughed, mediaAnimatedImage, reaction, thirdPartyAttachment }
public typealias INMessagesDomainHandling = INSendMessageIntentHandling & INSearchForMessagesIntentHandling & INSetMessageAttributeIntentHandling
open class INNote: _INRecord, @unchecked Sendable {
  open var title: INSpeakableString { get { value("title") ?? INSpeakableString() } set { set(newValue, "title") } }
  open var contents: [INNoteContent] { get { value("contents") ?? [] } set { set(newValue, "contents") } }
  open var groupName: INSpeakableString? { get { value("groupName") } set { set(newValue, "groupName") } }
  open var createdDateComponents: DateComponents? { get { value("createdDateComponents") } set { set(newValue, "createdDateComponents") } }
  open var modifiedDateComponents: DateComponents? { get { value("modifiedDateComponents") } set { set(newValue, "modifiedDateComponents") } }
  open var identifier: String? { get { value("identifier") } set { set(newValue, "identifier") } }
  public convenience init(title: INSpeakableString, contents: [INNoteContent], groupName: INSpeakableString?, createdDateComponents: DateComponents?, modifiedDateComponents: DateComponents?, identifier: String?) { self.init(); with(["title": title, "contents": contents, "groupName": groupName, "createdDateComponents": createdDateComponents, "modifiedDateComponents": modifiedDateComponents, "identifier": identifier]) }
}
open class INNoteContent: _INRecord, @unchecked Sendable {}
open class INNoteContentResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INNoteContent) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INNoteContent?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INNoteContent]) -> Self { make(.disambiguation, value) }
}
public enum INNoteContentType: Int, Hashable, Sendable, CaseIterable { case unknown, text, image }
open class INNoteContentTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INNoteContentType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INNoteContentType) -> Self { make(.confirmationRequired, value) }
}
open class INNoteResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INNote) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INNote?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INNote]) -> Self { make(.disambiguation, value) }
}
public typealias INNotebookDomainHandling = INCreateNoteIntentHandling & INAppendToNoteIntentHandling & INAddTasksIntentHandling & INCreateTaskListIntentHandling & INSetTaskAttributeIntentHandling & INSearchForNotebookItemsIntentHandling
public enum INNotebookItemType: Int, Hashable, Sendable, CaseIterable { case unknown, note, taskList, task }
open class INNotebookItemTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INNotebookItemType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INNotebookItemType) -> Self { make(.confirmationRequired, value) }
}
open class INObjectResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INObject) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INObject?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INObject]) -> Self { make(.disambiguation, value) }
}
public enum INOutgoingMessageType: Int, Hashable, Sendable, CaseIterable { case unknown, outgoingMessageText, outgoingMessageAudio }
open class INOutgoingMessageTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INOutgoingMessageType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INOutgoingMessageType) -> Self { make(.confirmationRequired, value) }
}
open class INPauseWorkoutIntent: INIntent, @unchecked Sendable {
  open var workoutName: INSpeakableString? { get { value("workoutName") } set { set(newValue, "workoutName") } }
  public convenience init(workoutName: INSpeakableString?) { self.init(); with(["workoutName": workoutName]) }
}
public protocol INPauseWorkoutIntentHandling: NSObjectProtocol { func resolveWorkoutName(for intent: INPauseWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveWorkoutName(for intent: INPauseWorkoutIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INPauseWorkoutIntent, completion: @escaping (INPauseWorkoutIntentResponse) -> Void); func confirm(intent: INPauseWorkoutIntent) async -> INPauseWorkoutIntentResponse; func handle(intent: INPauseWorkoutIntent, completion: @escaping (INPauseWorkoutIntentResponse) -> Void); func handle(intent: INPauseWorkoutIntent) async -> INPauseWorkoutIntentResponse }
extension INPauseWorkoutIntentHandling {
  public func resolveWorkoutName(for intent: INPauseWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveWorkoutName(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutName(for intent: INPauseWorkoutIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INPauseWorkoutIntent, completion: @escaping (INPauseWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPauseWorkoutIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INPauseWorkoutIntent) async -> INPauseWorkoutIntentResponse { INPauseWorkoutIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INPauseWorkoutIntent, completion: @escaping (INPauseWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPauseWorkoutIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INPauseWorkoutIntent) async -> INPauseWorkoutIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INPauseWorkoutIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INPauseWorkoutIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INPauseWorkoutIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INPauseWorkoutIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, success, handleInApp, failure, failureRequiringAppLaunch, failureNoMatchingWorkout }
open class INPayBillIntent: INIntent, @unchecked Sendable {
  open var billPayee: INBillPayee? { get { value("billPayee") } set { set(newValue, "billPayee") } }
  open var billType: INBillType { get { value("billType") ?? .unknown } set { set(newValue, "billType") } }
  open var dueDate: INDateComponentsRange? { get { value("dueDate") } set { set(newValue, "dueDate") } }
  open var fromAccount: INPaymentAccount? { get { value("fromAccount") } set { set(newValue, "fromAccount") } }
  open var transactionAmount: INPaymentAmount? { get { value("transactionAmount") } set { set(newValue, "transactionAmount") } }
  open var transactionNote: String? { get { value("transactionNote") } set { set(newValue, "transactionNote") } }
  open var transactionScheduledDate: INDateComponentsRange? { get { value("transactionScheduledDate") } set { set(newValue, "transactionScheduledDate") } }
  public convenience init(billPayee: INBillPayee?, from: INPaymentAccount?, transactionAmount: INPaymentAmount?, transactionScheduledDate: INDateComponentsRange?, transactionNote: String?, billType: INBillType, dueDate: INDateComponentsRange?) { self.init(); with(["billPayee": billPayee, "fromAccount": from, "transactionAmount": transactionAmount, "transactionScheduledDate": transactionScheduledDate, "transactionNote": transactionNote, "billType": billType, "dueDate": dueDate]) }
  public convenience init(billPayee: INBillPayee?, fromAccount: INPaymentAccount?, transactionAmount: INPaymentAmount?, transactionScheduledDate: INDateComponentsRange?, transactionNote: String?, billType: INBillType, dueDate: INDateComponentsRange?) { self.init(); with(["billPayee": billPayee, "fromAccount": fromAccount, "transactionAmount": transactionAmount, "transactionScheduledDate": transactionScheduledDate, "transactionNote": transactionNote, "billType": billType, "dueDate": dueDate]) }
}
public protocol INPayBillIntentHandling: NSObjectProtocol { func resolveBillPayee(for intent: INPayBillIntent, with completion: @escaping (INBillPayeeResolutionResult) -> Void); func resolveBillPayee(for intent: INPayBillIntent) async -> INBillPayeeResolutionResult; func resolveBillType(for intent: INPayBillIntent, with completion: @escaping (INBillTypeResolutionResult) -> Void); func resolveBillType(for intent: INPayBillIntent) async -> INBillTypeResolutionResult; func resolveFromAccount(for intent: INPayBillIntent, with completion: @escaping (INPaymentAccountResolutionResult) -> Void); func resolveFromAccount(for intent: INPayBillIntent) async -> INPaymentAccountResolutionResult; func resolveTransactionAmount(for intent: INPayBillIntent, with completion: @escaping (INPaymentAmountResolutionResult) -> Void); func resolveTransactionAmount(for intent: INPayBillIntent) async -> INPaymentAmountResolutionResult; func resolveDueDate(for intent: INPayBillIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDueDate(for intent: INPayBillIntent) async -> INDateComponentsRangeResolutionResult; func resolveTransactionScheduledDate(for intent: INPayBillIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveTransactionScheduledDate(for intent: INPayBillIntent) async -> INDateComponentsRangeResolutionResult; func resolveTransactionNote(for intent: INPayBillIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveTransactionNote(for intent: INPayBillIntent) async -> INStringResolutionResult; func confirm(intent: INPayBillIntent, completion: @escaping (INPayBillIntentResponse) -> Void); func confirm(intent: INPayBillIntent) async -> INPayBillIntentResponse; func handle(intent: INPayBillIntent, completion: @escaping (INPayBillIntentResponse) -> Void); func handle(intent: INPayBillIntent) async -> INPayBillIntentResponse }
extension INPayBillIntentHandling {
  public func resolveBillPayee(for intent: INPayBillIntent, with completion: @escaping (INBillPayeeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBillPayeeResolutionResult = await all.value.0.resolveBillPayee(for: all.value.1); done.value(answer) } }
  public func resolveBillPayee(for intent: INPayBillIntent) async -> INBillPayeeResolutionResult { INBillPayeeResolutionResult.notRequired() }
  public func resolveBillType(for intent: INPayBillIntent, with completion: @escaping (INBillTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBillTypeResolutionResult = await all.value.0.resolveBillType(for: all.value.1); done.value(answer) } }
  public func resolveBillType(for intent: INPayBillIntent) async -> INBillTypeResolutionResult { INBillTypeResolutionResult.notRequired() }
  public func resolveFromAccount(for intent: INPayBillIntent, with completion: @escaping (INPaymentAccountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPaymentAccountResolutionResult = await all.value.0.resolveFromAccount(for: all.value.1); done.value(answer) } }
  public func resolveFromAccount(for intent: INPayBillIntent) async -> INPaymentAccountResolutionResult { INPaymentAccountResolutionResult.notRequired() }
  public func resolveTransactionAmount(for intent: INPayBillIntent, with completion: @escaping (INPaymentAmountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPaymentAmountResolutionResult = await all.value.0.resolveTransactionAmount(for: all.value.1); done.value(answer) } }
  public func resolveTransactionAmount(for intent: INPayBillIntent) async -> INPaymentAmountResolutionResult { INPaymentAmountResolutionResult.notRequired() }
  public func resolveDueDate(for intent: INPayBillIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDueDate(for: all.value.1); done.value(answer) } }
  public func resolveDueDate(for intent: INPayBillIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveTransactionScheduledDate(for intent: INPayBillIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveTransactionScheduledDate(for: all.value.1); done.value(answer) } }
  public func resolveTransactionScheduledDate(for intent: INPayBillIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveTransactionNote(for intent: INPayBillIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveTransactionNote(for: all.value.1); done.value(answer) } }
  public func resolveTransactionNote(for intent: INPayBillIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func confirm(intent: INPayBillIntent, completion: @escaping (INPayBillIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPayBillIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INPayBillIntent) async -> INPayBillIntentResponse { INPayBillIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INPayBillIntent, completion: @escaping (INPayBillIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPayBillIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INPayBillIntent) async -> INPayBillIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INPayBillIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INPayBillIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var fromAccount: INPaymentAccount? { get { value("fromAccount") } set { set(newValue, "fromAccount") } }
  open var billDetails: INBillDetails? { get { value("billDetails") } set { set(newValue, "billDetails") } }
  open var transactionAmount: INPaymentAmount? { get { value("transactionAmount") } set { set(newValue, "transactionAmount") } }
  open var transactionScheduledDate: INDateComponentsRange? { get { value("transactionScheduledDate") } set { set(newValue, "transactionScheduledDate") } }
  open var transactionNote: String? { get { value("transactionNote") } set { set(newValue, "transactionNote") } }
  public convenience init(code: INPayBillIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INPayBillIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureCredentialsUnverified, failureInsufficientFunds }
open class INPaymentAccount: _INRecord, @unchecked Sendable {
  open var nickname: INSpeakableString? { get { value("nickname") } set { set(newValue, "nickname") } }
  open var organizationName: INSpeakableString? { get { value("organizationName") } set { set(newValue, "organizationName") } }
  open var accountType: INAccountType { get { value("accountType") ?? .unknown } set { set(newValue, "accountType") } }
  open var accountNumber: String? { get { value("accountNumber") } set { set(newValue, "accountNumber") } }
  open var balance: INBalanceAmount? { get { value("balance") } set { set(newValue, "balance") } }
  open var secondaryBalance: INBalanceAmount? { get { value("secondaryBalance") } set { set(newValue, "secondaryBalance") } }
  public convenience init(nickname: INSpeakableString, number: String?, accountType: INAccountType, organizationName: INSpeakableString?, balance: INBalanceAmount?, secondaryBalance: INBalanceAmount?) { self.init(); with(["nickname": nickname, "accountNumber": number, "accountType": accountType, "organizationName": organizationName, "balance": balance, "secondaryBalance": secondaryBalance]) }
  public convenience init(nickname: INSpeakableString, number: String?, accountType: INAccountType, organizationName: INSpeakableString?) { self.init(); with(["nickname": nickname, "accountNumber": number, "accountType": accountType, "organizationName": organizationName]) }
}
open class INPaymentAccountResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INPaymentAccount) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INPaymentAccount?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INPaymentAccount]) -> Self { make(.disambiguation, value) }
}
open class INPaymentAmount: _INRecord, @unchecked Sendable {
  open var amount: INCurrencyAmount? { get { value("amount") } set { set(newValue, "amount") } }
  open var amountType: INAmountType { get { value("amountType") ?? .unknown } set { set(newValue, "amountType") } }
  public convenience init(amountType: INAmountType, amount: INCurrencyAmount) { self.init(); with(["amountType": amountType, "amount": amount]) }
}
open class INPaymentAmountResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INPaymentAmount) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INPaymentAmount?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INPaymentAmount]) -> Self { make(.disambiguation, value) }
}
open class INPaymentMethod: _INRecord, @unchecked Sendable {
  open var type: INPaymentMethodType { get { value("type") ?? .unknown } set { set(newValue, "type") } }
  open var name: String? { get { value("name") } set { set(newValue, "name") } }
  open var identificationHint: String? { get { value("identificationHint") } set { set(newValue, "identificationHint") } }
  open var icon: INImage? { get { value("icon") } set { set(newValue, "icon") } }
  public convenience init(type: INPaymentMethodType, name: String?, identificationHint: String?, icon: INImage?) { self.init(); with(["type": type, "name": name, "identificationHint": identificationHint, "icon": icon]) }
}
open class INPaymentMethodResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func confirmationRequired(with value: INPaymentMethod?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INPaymentMethod]) -> Self { make(.disambiguation, value) }
  open class func success(with value: INPaymentMethod) -> Self { make(.success, value) }
}
public enum INPaymentMethodType: Int, Hashable, Sendable, CaseIterable { case unknown, checking, savings, brokerage, debit, credit, prepaid, store, applePay }
open class INPaymentRecord: _INRecord, @unchecked Sendable {
  open var status: INPaymentStatus { get { value("status") ?? .unknown } set { set(newValue, "status") } }
  open var payee: INPerson? { get { value("payee") } set { set(newValue, "payee") } }
  open var payer: INPerson? { get { value("payer") } set { set(newValue, "payer") } }
  open var currencyAmount: INCurrencyAmount? { get { value("currencyAmount") } set { set(newValue, "currencyAmount") } }
  open var feeAmount: INCurrencyAmount? { get { value("feeAmount") } set { set(newValue, "feeAmount") } }
  open var paymentMethod: INPaymentMethod? { get { value("paymentMethod") } set { set(newValue, "paymentMethod") } }
  open var note: String? { get { value("note") } set { set(newValue, "note") } }
  public convenience init(payee: INPerson?, payer: INPerson?, currencyAmount: INCurrencyAmount?, paymentMethod: INPaymentMethod?, note: String?, status: INPaymentStatus, feeAmount: INCurrencyAmount?) { self.init(); with(["payee": payee, "payer": payer, "currencyAmount": currencyAmount, "paymentMethod": paymentMethod, "note": note, "status": status, "feeAmount": feeAmount]) }
  public convenience init(payee: INPerson?, payer: INPerson?, currencyAmount: INCurrencyAmount?, paymentMethod: INPaymentMethod?, note: String?, status: INPaymentStatus) { self.init(); with(["payee": payee, "payer": payer, "currencyAmount": currencyAmount, "paymentMethod": paymentMethod, "note": note, "status": status]) }
}
public enum INPaymentStatus: Int, Hashable, Sendable, CaseIterable { case unknown, pending, completed, canceled, failed, unpaid }
open class INPaymentStatusResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INPaymentStatus) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INPaymentStatus) -> Self { make(.confirmationRequired, value) }
}
public typealias INPaymentsDomainHandling = INSendPaymentIntentHandling & INRequestPaymentIntentHandling & INPayBillIntentHandling & INSearchForBillsIntentHandling & INSearchForAccountsIntentHandling & INTransferMoneyIntentHandling
public enum INPersonHandleType: Int, Hashable, Sendable, CaseIterable { case unknown, emailAddress, phoneNumber }
open class INPersonResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INPerson) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INPerson?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INPerson]) -> Self { make(.disambiguation, value) }
}
public enum INPersonSuggestionType: Int, Hashable, Sendable, CaseIterable { case none, socialProfile, instantMessageAddress }
public struct INPhotoAttributeOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let photo = Self(rawValue: 1 << 0); public static let bouncePhoto = Self(rawValue: 1 << 1); public static let burstPhoto = Self(rawValue: 1 << 2); public static let hdrPhoto = Self(rawValue: 1 << 3); public static let livePhoto = Self(rawValue: 1 << 4); public static let longExposurePhoto = Self(rawValue: 1 << 5); public static let loopPhoto = Self(rawValue: 1 << 6); public static let squarePhoto = Self(rawValue: 1 << 7); public static let panoramaPhoto = Self(rawValue: 1 << 8); public static let portraitPhoto = Self(rawValue: 1 << 9); public static let GIF = Self(rawValue: 1 << 10); public static let flash = Self(rawValue: 1 << 11); public static let selfie = Self(rawValue: 1 << 12); public static let video = Self(rawValue: 1 << 13); public static let timeLapseVideo = Self(rawValue: 1 << 14); public static let slowMotionVideo = Self(rawValue: 1 << 15); public static let noirFilter = Self(rawValue: 1 << 16); public static let chromeFilter = Self(rawValue: 1 << 17); public static let instantFilter = Self(rawValue: 1 << 18); public static let tonalFilter = Self(rawValue: 1 << 19); public static let transferFilter = Self(rawValue: 1 << 20); public static let monoFilter = Self(rawValue: 1 << 21); public static let fadeFilter = Self(rawValue: 1 << 22); public static let processFilter = Self(rawValue: 1 << 23); public static let landscapeOrientation = Self(rawValue: 1 << 24); public static let portraitOrientation = Self(rawValue: 1 << 25); public static let favorite = Self(rawValue: 1 << 26); public static let frontFacingCamera = Self(rawValue: 1 << 27); public static let screenshot = Self(rawValue: 1 << 28) }
public typealias INPhotosDomainHandling = INSearchForPhotosIntentHandling & INStartPhotoPlaybackIntentHandling
open class INPlacemarkResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: CLPlacemark) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: CLPlacemark?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [CLPlacemark]) -> Self { make(.disambiguation, value) }
}
open class INPlayMediaIntent: INIntent, @unchecked Sendable {
  open var mediaContainer: INMediaItem? { get { value("mediaContainer") } set { set(newValue, "mediaContainer") } }
  open var mediaItems: [INMediaItem]? { get { value("mediaItems") } set { set(newValue, "mediaItems") } }
  open var playShuffled: Bool? { get { value("playShuffled") } set { set(newValue, "playShuffled") } }
  open var resumePlayback: Bool? { get { value("resumePlayback") } set { set(newValue, "resumePlayback") } }
  open var playbackRepeatMode: INPlaybackRepeatMode { get { value("playbackRepeatMode") ?? .unknown } set { set(newValue, "playbackRepeatMode") } }
  open var playbackSpeed: Double? { get { value("playbackSpeed") } set { set(newValue, "playbackSpeed") } }
  open var playbackQueueLocation: INPlaybackQueueLocation { get { value("playbackQueueLocation") ?? .unknown } set { set(newValue, "playbackQueueLocation") } }
  open var mediaSearch: INMediaSearch? { get { value("mediaSearch") } set { set(newValue, "mediaSearch") } }
  public convenience init(mediaItems: [INMediaItem]? = nil, mediaContainer: INMediaItem? = nil, playShuffled: Bool? = nil, playbackRepeatMode: INPlaybackRepeatMode = .unknown, resumePlayback: Bool? = nil, playbackQueueLocation: INPlaybackQueueLocation = .unknown, playbackSpeed: Double? = nil, mediaSearch: INMediaSearch? = nil) { self.init(); with(["mediaItems": mediaItems, "mediaContainer": mediaContainer, "playShuffled": playShuffled, "playbackRepeatMode": playbackRepeatMode, "resumePlayback": resumePlayback, "playbackQueueLocation": playbackQueueLocation, "playbackSpeed": playbackSpeed, "mediaSearch": mediaSearch]) }
}
public protocol INPlayMediaIntentHandling: NSObjectProtocol { func resolveMediaItems(for intent: INPlayMediaIntent, with completion: @escaping ([INPlayMediaMediaItemResolutionResult]) -> Void); func resolveMediaItems(for intent: INPlayMediaIntent) async -> [INPlayMediaMediaItemResolutionResult]; func resolvePlayShuffled(for intent: INPlayMediaIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolvePlayShuffled(for intent: INPlayMediaIntent) async -> INBooleanResolutionResult; func resolvePlaybackQueueLocation(for intent: INPlayMediaIntent, with completion: @escaping (INPlaybackQueueLocationResolutionResult) -> Void); func resolvePlaybackQueueLocation(for intent: INPlayMediaIntent) async -> INPlaybackQueueLocationResolutionResult; func resolvePlaybackRepeatMode(for intent: INPlayMediaIntent, with completion: @escaping (INPlaybackRepeatModeResolutionResult) -> Void); func resolvePlaybackRepeatMode(for intent: INPlayMediaIntent) async -> INPlaybackRepeatModeResolutionResult; func resolvePlaybackSpeed(for intent: INPlayMediaIntent, with completion: @escaping (INPlayMediaPlaybackSpeedResolutionResult) -> Void); func resolvePlaybackSpeed(for intent: INPlayMediaIntent) async -> INPlayMediaPlaybackSpeedResolutionResult; func resolveResumePlayback(for intent: INPlayMediaIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveResumePlayback(for intent: INPlayMediaIntent) async -> INBooleanResolutionResult; func confirm(intent: INPlayMediaIntent, completion: @escaping (INPlayMediaIntentResponse) -> Void); func confirm(intent: INPlayMediaIntent) async -> INPlayMediaIntentResponse; func handle(intent: INPlayMediaIntent, completion: @escaping (INPlayMediaIntentResponse) -> Void); func handle(intent: INPlayMediaIntent) async -> INPlayMediaIntentResponse }
extension INPlayMediaIntentHandling {
  public func resolveMediaItems(for intent: INPlayMediaIntent, with completion: @escaping ([INPlayMediaMediaItemResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPlayMediaMediaItemResolutionResult] = await all.value.0.resolveMediaItems(for: all.value.1); done.value(answer) } }
  public func resolveMediaItems(for intent: INPlayMediaIntent) async -> [INPlayMediaMediaItemResolutionResult] { ([INPlayMediaMediaItemResolutionResult.notRequired()]) }
  public func resolvePlayShuffled(for intent: INPlayMediaIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolvePlayShuffled(for: all.value.1); done.value(answer) } }
  public func resolvePlayShuffled(for intent: INPlayMediaIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolvePlaybackQueueLocation(for intent: INPlayMediaIntent, with completion: @escaping (INPlaybackQueueLocationResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlaybackQueueLocationResolutionResult = await all.value.0.resolvePlaybackQueueLocation(for: all.value.1); done.value(answer) } }
  public func resolvePlaybackQueueLocation(for intent: INPlayMediaIntent) async -> INPlaybackQueueLocationResolutionResult { INPlaybackQueueLocationResolutionResult.notRequired() }
  public func resolvePlaybackRepeatMode(for intent: INPlayMediaIntent, with completion: @escaping (INPlaybackRepeatModeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlaybackRepeatModeResolutionResult = await all.value.0.resolvePlaybackRepeatMode(for: all.value.1); done.value(answer) } }
  public func resolvePlaybackRepeatMode(for intent: INPlayMediaIntent) async -> INPlaybackRepeatModeResolutionResult { INPlaybackRepeatModeResolutionResult.notRequired() }
  public func resolvePlaybackSpeed(for intent: INPlayMediaIntent, with completion: @escaping (INPlayMediaPlaybackSpeedResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlayMediaPlaybackSpeedResolutionResult = await all.value.0.resolvePlaybackSpeed(for: all.value.1); done.value(answer) } }
  public func resolvePlaybackSpeed(for intent: INPlayMediaIntent) async -> INPlayMediaPlaybackSpeedResolutionResult { INPlayMediaPlaybackSpeedResolutionResult.notRequired() }
  public func resolveResumePlayback(for intent: INPlayMediaIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveResumePlayback(for: all.value.1); done.value(answer) } }
  public func resolveResumePlayback(for intent: INPlayMediaIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func confirm(intent: INPlayMediaIntent, completion: @escaping (INPlayMediaIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlayMediaIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INPlayMediaIntent) async -> INPlayMediaIntentResponse { INPlayMediaIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INPlayMediaIntent, completion: @escaping (INPlayMediaIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlayMediaIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INPlayMediaIntent) async -> INPlayMediaIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INPlayMediaIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INPlayMediaIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var nowPlayingInfo: [String : Any]? { get { value("nowPlayingInfo") } set { set(newValue, "nowPlayingInfo") } }
  public convenience init(code: INPlayMediaIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INPlayMediaIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, handleInApp, inProgress, success, failure, failureNoUnplayedContent, failureRequiringAppLaunch, failureRestrictedContent, failureUnknownMediaType, failureMaxStreamLimitReached }
open class INPlayMediaMediaItemResolutionResult: INMediaItemResolutionResult, @unchecked Sendable {
  public convenience init(mediaItemResolutionResult result: INMediaItemResolutionResult) { self.init(result) }
  /*@nonobjc*/ open class func successes(with value: [INMediaItem]) -> [INPlayMediaMediaItemResolutionResult] { value.map { INPlayMediaMediaItemResolutionResult.make(.success, $0) } }
  open class func unsupported(forReason reason: INPlayMediaMediaItemUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INPlayMediaMediaItemUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case loginRequired, subscriptionRequired, unsupportedMediaType, explicitContentSettings, cellularDataSettings, restrictedContent, regionRestriction, serviceUnavailable }
open class INPlayMediaPlaybackSpeedResolutionResult: INDoubleResolutionResult, @unchecked Sendable {
  public convenience init(doubleResolutionResult result: INDoubleResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INPlayMediaPlaybackSpeedUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INPlayMediaPlaybackSpeedUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case belowMinimum, aboveMaximum }
public enum INPlaybackQueueLocation: Int, Hashable, Sendable, CaseIterable { case unknown, now, next, later }
open class INPlaybackQueueLocationResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INPlaybackQueueLocation) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INPlaybackQueueLocation) -> Self { make(.confirmationRequired, value) }
}
public enum INPlaybackRepeatMode: Int, Hashable, Sendable, CaseIterable { case unknown, none, all, one }
open class INPlaybackRepeatModeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INPlaybackRepeatMode) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INPlaybackRepeatMode) -> Self { make(.confirmationRequired, value) }
}
open class INPriceRange: _INRecord, @unchecked Sendable {
  open var minimumPrice: NSDecimalNumber? { get { value("minimumPrice") } set { set(newValue, "minimumPrice") } }
  open var maximumPrice: NSDecimalNumber? { get { value("maximumPrice") } set { set(newValue, "maximumPrice") } }
  open var currencyCode: String { get { value("currencyCode") ?? "" } set { set(newValue, "currencyCode") } }
  public convenience init(maximumPrice: NSDecimalNumber, currencyCode: String) { self.init(); with(["maximumPrice": maximumPrice, "currencyCode": currencyCode]) }
  public convenience init(minimumPrice: NSDecimalNumber, currencyCode: String) { self.init(); with(["minimumPrice": minimumPrice, "currencyCode": currencyCode]) }
}
public typealias INRadioDomainHandling = INSetRadioStationIntentHandling
public enum INRadioType: Int, Hashable, Sendable, CaseIterable { case unknown, AM, FM, HD, satellite, DAB }
open class INRadioTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INRadioType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INRadioType) -> Self { make(.confirmationRequired, value) }
}
public enum INRecurrenceFrequency: Int, Hashable, Sendable, CaseIterable { case unknown, minute, hourly, daily, weekly, monthly, yearly }
open class INRecurrenceRule: _INRecord, @unchecked Sendable {
  open var frequency: INRecurrenceFrequency { get { value("frequency") ?? .unknown } set { set(newValue, "frequency") } }
  open var interval: Int { get { value("interval") ?? 0 } set { set(newValue, "interval") } }
  open var weeklyRecurrenceDays: INDayOfWeekOptions { get { value("weeklyRecurrenceDays") ?? [] } set { set(newValue, "weeklyRecurrenceDays") } }
  public convenience init(interval: Int, frequency: INRecurrenceFrequency) { self.init(); with(["interval": interval, "frequency": frequency]) }
  public convenience init(interval: Int, frequency: INRecurrenceFrequency, weeklyRecurrenceDays: INDayOfWeekOptions) { self.init(); with(["interval": interval, "frequency": frequency, "weeklyRecurrenceDays": weeklyRecurrenceDays]) }
}
public enum INRelativeReference: Int, Hashable, Sendable, CaseIterable { case unknown, next, previous }
open class INRelativeReferenceResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INRelativeReference) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INRelativeReference) -> Self { make(.confirmationRequired, value) }
}
public enum INRelativeSetting: Int, Hashable, Sendable, CaseIterable { case unknown, lowest, lower, higher, highest }
open class INRelativeSettingResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INRelativeSetting) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INRelativeSetting) -> Self { make(.confirmationRequired, value) }
}
public enum INRelevantShortcutRole: Int, Hashable, Sendable, CaseIterable { case action, information }
open class INRentalCar: _INRecord, @unchecked Sendable {
  open var rentalCompanyName: String { get { value("rentalCompanyName") ?? "" } set { set(newValue, "rentalCompanyName") } }
  open var type: String? { get { value("type") } set { set(newValue, "type") } }
  open var make: String? { get { value("make") } set { set(newValue, "make") } }
  open var model: String? { get { value("model") } set { set(newValue, "model") } }
  open var rentalCarDescription: String? { get { value("rentalCarDescription") } set { set(newValue, "rentalCarDescription") } }
  public convenience init(rentalCompanyName: String, type: String?, make: String?, model: String?, rentalCarDescription: String?) { self.init(); with(["rentalCompanyName": rentalCompanyName, "type": type, "make": make, "model": model, "rentalCarDescription": rentalCarDescription]) }
}
open class INRentalCarReservation: INReservation, @unchecked Sendable {
  open var rentalCar: INRentalCar { get { value("rentalCar") ?? INRentalCar() } set { set(newValue, "rentalCar") } }
  open var rentalDuration: INDateComponentsRange { get { value("rentalDuration") ?? INDateComponentsRange() } set { set(newValue, "rentalDuration") } }
  open var pickupLocation: CLPlacemark? { get { value("pickupLocation") } set { set(newValue, "pickupLocation") } }
  open var dropOffLocation: CLPlacemark? { get { value("dropOffLocation") } set { set(newValue, "dropOffLocation") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, rentalCar: INRentalCar, rentalDuration: INDateComponentsRange, pickupLocation: CLPlacemark?, dropOffLocation: CLPlacemark?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "rentalCar": rentalCar, "rentalDuration": rentalDuration, "pickupLocation": pickupLocation, "dropOffLocation": dropOffLocation]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, rentalCar: INRentalCar, rentalDuration: INDateComponentsRange, pickupLocation: CLPlacemark?, dropOffLocation: CLPlacemark?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "rentalCar": rentalCar, "rentalDuration": rentalDuration, "pickupLocation": pickupLocation, "dropOffLocation": dropOffLocation]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, URL: URL?, rentalCar: INRentalCar, rentalDuration: INDateComponentsRange, pickupLocation: CLPlacemark?, dropOffLocation: CLPlacemark?) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": URL, "rentalCar": rentalCar, "rentalDuration": rentalDuration, "pickupLocation": pickupLocation, "dropOffLocation": dropOffLocation]) }
}
open class INRequestPaymentCurrencyAmountResolutionResult: INCurrencyAmountResolutionResult, @unchecked Sendable {
  open class func unsupported(forReason reason: INRequestPaymentCurrencyAmountUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
  public convenience init(currencyAmountResolutionResult result: INCurrencyAmountResolutionResult) { self.init(result) }
}
public enum INRequestPaymentCurrencyAmountUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case paymentsAmountBelowMinimum, paymentsAmountAboveMaximum, paymentsCurrencyUnsupported }
open class INRequestPaymentIntent: INIntent, @unchecked Sendable {
  open var payer: INPerson? { get { value("payer") } set { set(newValue, "payer") } }
  open var currencyAmount: INCurrencyAmount? { get { value("currencyAmount") } set { set(newValue, "currencyAmount") } }
  open var note: String? { get { value("note") } set { set(newValue, "note") } }
  public convenience init(payer: INPerson?, currencyAmount: INCurrencyAmount?, note: String?) { self.init(); with(["payer": payer, "currencyAmount": currencyAmount, "note": note]) }
}
public protocol INRequestPaymentIntentHandling: NSObjectProtocol { func resolvePayer(for intent: INRequestPaymentIntent, with completion: @escaping (INRequestPaymentPayerResolutionResult) -> Void); func resolvePayer(for intent: INRequestPaymentIntent) async -> INRequestPaymentPayerResolutionResult; func resolveCurrencyAmount(for intent: INRequestPaymentIntent, with completion: @escaping (INRequestPaymentCurrencyAmountResolutionResult) -> Void); func resolveCurrencyAmount(for intent: INRequestPaymentIntent) async -> INRequestPaymentCurrencyAmountResolutionResult; func resolveNote(for intent: INRequestPaymentIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveNote(for intent: INRequestPaymentIntent) async -> INStringResolutionResult; func resolvePayer(for intent: INRequestPaymentIntent, with completion: @escaping (INPersonResolutionResult) -> Void); func resolveCurrencyAmount(for intent: INRequestPaymentIntent, with completion: @escaping (INCurrencyAmountResolutionResult) -> Void); func confirm(intent: INRequestPaymentIntent, completion: @escaping (INRequestPaymentIntentResponse) -> Void); func confirm(intent: INRequestPaymentIntent) async -> INRequestPaymentIntentResponse; func handle(intent: INRequestPaymentIntent, completion: @escaping (INRequestPaymentIntentResponse) -> Void); func handle(intent: INRequestPaymentIntent) async -> INRequestPaymentIntentResponse }
extension INRequestPaymentIntentHandling {
  public func resolvePayer(for intent: INRequestPaymentIntent, with completion: @escaping (INRequestPaymentPayerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRequestPaymentPayerResolutionResult = await all.value.0.resolvePayer(for: all.value.1); done.value(answer) } }
  public func resolvePayer(for intent: INRequestPaymentIntent) async -> INRequestPaymentPayerResolutionResult { INRequestPaymentPayerResolutionResult.notRequired() }
  public func resolveCurrencyAmount(for intent: INRequestPaymentIntent, with completion: @escaping (INRequestPaymentCurrencyAmountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRequestPaymentCurrencyAmountResolutionResult = await all.value.0.resolveCurrencyAmount(for: all.value.1); done.value(answer) } }
  public func resolveCurrencyAmount(for intent: INRequestPaymentIntent) async -> INRequestPaymentCurrencyAmountResolutionResult { INRequestPaymentCurrencyAmountResolutionResult.notRequired() }
  public func resolveNote(for intent: INRequestPaymentIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveNote(for: all.value.1); done.value(answer) } }
  public func resolveNote(for intent: INRequestPaymentIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolvePayer(for intent: INRequestPaymentIntent, with completion: @escaping (INPersonResolutionResult) -> Void) { completion(INPersonResolutionResult.notRequired()) }
  public func resolveCurrencyAmount(for intent: INRequestPaymentIntent, with completion: @escaping (INCurrencyAmountResolutionResult) -> Void) { completion(INCurrencyAmountResolutionResult.notRequired()) }
  public func confirm(intent: INRequestPaymentIntent, completion: @escaping (INRequestPaymentIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRequestPaymentIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INRequestPaymentIntent) async -> INRequestPaymentIntentResponse { INRequestPaymentIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INRequestPaymentIntent, completion: @escaping (INRequestPaymentIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRequestPaymentIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INRequestPaymentIntent) async -> INRequestPaymentIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INRequestPaymentIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INRequestPaymentIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var paymentRecord: INPaymentRecord? { get { value("paymentRecord") } set { set(newValue, "paymentRecord") } }
  public convenience init(code: INRequestPaymentIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INRequestPaymentIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureCredentialsUnverified, failurePaymentsAmountBelowMinimum, failurePaymentsAmountAboveMaximum, failurePaymentsCurrencyUnsupported, failureNoBankAccount, failureNotEligible, failureTermsAndConditionsAcceptanceRequired }
open class INRequestPaymentPayerResolutionResult: INPersonResolutionResult, @unchecked Sendable {
  open class func unsupported(forReason reason: INRequestPaymentPayerUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
  public convenience init(personResolutionResult result: INPersonResolutionResult) { self.init(result) }
}
public enum INRequestPaymentPayerUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case credentialsUnverified, noAccount, noValidHandle }
open class INRequestRideIntent: INIntent, @unchecked Sendable {
  open var rideOptionName: INSpeakableString? { get { value("rideOptionName") } set { set(newValue, "rideOptionName") } }
  open var partySize: Int? { get { value("partySize") } set { set(newValue, "partySize") } }
  open var pickupLocation: CLPlacemark? { get { value("pickupLocation") } set { set(newValue, "pickupLocation") } }
  open var scheduledPickupTime: INDateComponentsRange? { get { value("scheduledPickupTime") } set { set(newValue, "scheduledPickupTime") } }
  open var dropOffLocation: CLPlacemark? { get { value("dropOffLocation") } set { set(newValue, "dropOffLocation") } }
  open var paymentMethod: INPaymentMethod? { get { value("paymentMethod") } set { set(newValue, "paymentMethod") } }
  public convenience init(pickupLocation: CLPlacemark?, dropOffLocation: CLPlacemark?, rideOptionName: INSpeakableString?, partySize: Int?, paymentMethod: INPaymentMethod?, scheduledPickupTime: INDateComponentsRange?) { self.init(); with(["pickupLocation": pickupLocation, "dropOffLocation": dropOffLocation, "rideOptionName": rideOptionName, "partySize": partySize, "paymentMethod": paymentMethod, "scheduledPickupTime": scheduledPickupTime]) }
}
public protocol INRequestRideIntentHandling: NSObjectProtocol { func resolvePickupLocation(for intent: INRequestRideIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolvePickupLocation(for intent: INRequestRideIntent) async -> INPlacemarkResolutionResult; func resolveScheduledPickupTime(for intent: INRequestRideIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveScheduledPickupTime(for intent: INRequestRideIntent) async -> INDateComponentsRangeResolutionResult; func resolveDropOffLocation(for intent: INRequestRideIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolveDropOffLocation(for intent: INRequestRideIntent) async -> INPlacemarkResolutionResult; func resolveRideOptionName(for intent: INRequestRideIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveRideOptionName(for intent: INRequestRideIntent) async -> INSpeakableStringResolutionResult; func resolvePartySize(for intent: INRequestRideIntent, with completion: @escaping (INIntegerResolutionResult) -> Void); func resolvePartySize(for intent: INRequestRideIntent) async -> INIntegerResolutionResult; func confirm(intent: INRequestRideIntent, completion: @escaping (INRequestRideIntentResponse) -> Void); func confirm(intent: INRequestRideIntent) async -> INRequestRideIntentResponse; func handle(intent: INRequestRideIntent, completion: @escaping (INRequestRideIntentResponse) -> Void); func handle(intent: INRequestRideIntent) async -> INRequestRideIntentResponse }
extension INRequestRideIntentHandling {
  public func resolvePickupLocation(for intent: INRequestRideIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolvePickupLocation(for: all.value.1); done.value(answer) } }
  public func resolvePickupLocation(for intent: INRequestRideIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func resolveScheduledPickupTime(for intent: INRequestRideIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveScheduledPickupTime(for: all.value.1); done.value(answer) } }
  public func resolveScheduledPickupTime(for intent: INRequestRideIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveDropOffLocation(for intent: INRequestRideIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolveDropOffLocation(for: all.value.1); done.value(answer) } }
  public func resolveDropOffLocation(for intent: INRequestRideIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func resolveRideOptionName(for intent: INRequestRideIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveRideOptionName(for: all.value.1); done.value(answer) } }
  public func resolveRideOptionName(for intent: INRequestRideIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolvePartySize(for intent: INRequestRideIntent, with completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolvePartySize(for: all.value.1); done.value(answer) } }
  public func resolvePartySize(for intent: INRequestRideIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func confirm(intent: INRequestRideIntent, completion: @escaping (INRequestRideIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRequestRideIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INRequestRideIntent) async -> INRequestRideIntentResponse { INRequestRideIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INRequestRideIntent, completion: @escaping (INRequestRideIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRequestRideIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INRequestRideIntent) async -> INRequestRideIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INRequestRideIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INRequestRideIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var rideStatus: INRideStatus? { get { value("rideStatus") } set { set(newValue, "rideStatus") } }
  public convenience init(code: INRequestRideIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INRequestRideIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureRequiringAppLaunchMustVerifyCredentials, failureRequiringAppLaunchNoServiceInArea, failureRequiringAppLaunchServiceTemporarilyUnavailable, failureRequiringAppLaunchPreviousRideNeedsCompletion, failureRequiringAppLaunchRideScheduledTooFar }
open class INReservation: _INRecord, @unchecked Sendable {
  open var reservationHolderName: String? { get { value("reservationHolderName") } set { set(newValue, "reservationHolderName") } }
  open var reservationNumber: String? { get { value("reservationNumber") } set { set(newValue, "reservationNumber") } }
  open var reservationStatus: INReservationStatus { get { value("reservationStatus") ?? .unknown } set { set(newValue, "reservationStatus") } }
  open var bookingTime: Date? { get { value("bookingTime") } set { set(newValue, "bookingTime") } }
  open var itemReference: INSpeakableString { get { value("itemReference") ?? INSpeakableString() } set { set(newValue, "itemReference") } }
  open var actions: [INReservationAction]? { get { value("actions") } set { set(newValue, "actions") } }
  open var url: URL? { get { value("url") } set { set(newValue, "url") } }
}
open class INReservationAction: _INRecord, @unchecked Sendable {
  open var type: INReservationActionType { get { value("type") ?? .unknown } set { set(newValue, "type") } }
  open var userActivity: NSUserActivity { get { value("userActivity")! } set { set(newValue, "userActivity") } }
  open var validDuration: INDateComponentsRange { get { value("validDuration") ?? INDateComponentsRange() } set { set(newValue, "validDuration") } }
  public convenience init(type: INReservationActionType, validDuration: INDateComponentsRange, userActivity: NSUserActivity) { self.init(); with(["type": type, "validDuration": validDuration, "userActivity": userActivity]) }
}
public enum INReservationActionType: Int, Hashable, Sendable, CaseIterable { case unknown, checkIn }
public enum INReservationStatus: Int, Hashable, Sendable, CaseIterable { case unknown, canceled, pending, hold, confirmed }
open class INRestaurant: _INRecord, @unchecked Sendable {
  open var name: String { get { value("name") ?? "" } set { set(newValue, "name") } }
  open var location: CLLocation { get { value("location")! } set { set(newValue, "location") } }
  open var restaurantIdentifier: String { get { value("restaurantIdentifier") ?? "" } set { set(newValue, "restaurantIdentifier") } }
  open var vendorIdentifier: String { get { value("vendorIdentifier") ?? "" } set { set(newValue, "vendorIdentifier") } }
  public convenience init(location: CLLocation, name: String, vendorIdentifier: String, restaurantIdentifier: String) { self.init(); with(["location": location, "name": name, "vendorIdentifier": vendorIdentifier, "restaurantIdentifier": restaurantIdentifier]) }
}
open class INRestaurantGuest: INPerson, @unchecked Sendable {
  open var phoneNumber: String? { get { value("phoneNumber") } set { set(newValue, "phoneNumber") } }
  open var emailAddress: String? { get { value("emailAddress") } set { set(newValue, "emailAddress") } }
  public convenience init(nameComponents: PersonNameComponents?, phoneNumber: String?, emailAddress: String?) { self.init(); with(["nameComponents": nameComponents, "phoneNumber": phoneNumber, "emailAddress": emailAddress]) }
}
open class INRestaurantGuestDisplayPreferences: _INRecord, @unchecked Sendable {
  open var nameFieldShouldBeDisplayed: Bool { get { value("nameFieldShouldBeDisplayed") ?? false } set { set(newValue, "nameFieldShouldBeDisplayed") } }
  open var phoneNumberFieldShouldBeDisplayed: Bool { get { value("phoneNumberFieldShouldBeDisplayed") ?? false } set { set(newValue, "phoneNumberFieldShouldBeDisplayed") } }
  open var emailAddressFieldShouldBeDisplayed: Bool { get { value("emailAddressFieldShouldBeDisplayed") ?? false } set { set(newValue, "emailAddressFieldShouldBeDisplayed") } }
  open var nameFieldFirstNameOptional: Bool { get { value("nameFieldFirstNameOptional") ?? false } set { set(newValue, "nameFieldFirstNameOptional") } }
  open var nameFieldLastNameOptional: Bool { get { value("nameFieldLastNameOptional") ?? false } set { set(newValue, "nameFieldLastNameOptional") } }
  open var nameEditable: Bool { get { value("nameEditable") ?? false } set { set(newValue, "nameEditable") } }
  open var emailAddressEditable: Bool { get { value("emailAddressEditable") ?? false } set { set(newValue, "emailAddressEditable") } }
  open var phoneNumberEditable: Bool { get { value("phoneNumberEditable") ?? false } set { set(newValue, "phoneNumberEditable") } }
}
open class INRestaurantGuestResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INRestaurantGuest) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INRestaurantGuest?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INRestaurantGuest]) -> Self { make(.disambiguation, value) }
}
open class INRestaurantOffer: _INRecord, @unchecked Sendable {
  open var offerTitleText: String { get { value("offerTitleText") ?? "" } set { set(newValue, "offerTitleText") } }
  open var offerDetailText: String { get { value("offerDetailText") ?? "" } set { set(newValue, "offerDetailText") } }
  open var offerIdentifier: String { get { value("offerIdentifier") ?? "" } set { set(newValue, "offerIdentifier") } }
}
open class INRestaurantReservation: INReservation, @unchecked Sendable {
  open var reservationDuration: INDateComponentsRange { get { value("reservationDuration") ?? INDateComponentsRange() } set { set(newValue, "reservationDuration") } }
  open var restaurantLocation: CLPlacemark { get { value("restaurantLocation")! } set { set(newValue, "restaurantLocation") } }
  open var partySize: Int? { get { value("partySize") } set { set(newValue, "partySize") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, reservationDuration: INDateComponentsRange, partySize: Int?, restaurantLocation: CLPlacemark) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "reservationDuration": reservationDuration, "partySize": partySize, "restaurantLocation": restaurantLocation]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, reservationDuration: INDateComponentsRange, partySize: Int?, restaurantLocation: CLPlacemark) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "reservationDuration": reservationDuration, "partySize": partySize, "restaurantLocation": restaurantLocation]) }
}
open class INRestaurantReservationBooking: _INRecord, @unchecked Sendable {
  open var restaurant: INRestaurant { get { value("restaurant") ?? INRestaurant() } set { set(newValue, "restaurant") } }
  open var partySize: Int { get { value("partySize") ?? 0 } set { set(newValue, "partySize") } }
  open var offers: [INRestaurantOffer]? { get { value("offers") } set { set(newValue, "offers") } }
  open var bookingIdentifier: String { get { value("bookingIdentifier") ?? "" } set { set(newValue, "bookingIdentifier") } }
  open var isBookingAvailable: Bool { get { value("isBookingAvailable") ?? false } set { set(newValue, "isBookingAvailable") } }
  open var bookingDate: Date { get { value("bookingDate") ?? Date(timeIntervalSinceReferenceDate: 0) } set { set(newValue, "bookingDate") } }
  open var bookingDescription: String? { get { value("bookingDescription") } set { set(newValue, "bookingDescription") } }
  open var requiresName: Bool { get { value("requiresName") ?? false } set { set(newValue, "requiresName") } }
  open var requiresEmailAddress: Bool { get { value("requiresEmailAddress") ?? false } set { set(newValue, "requiresEmailAddress") } }
  open var requiresPhoneNumber: Bool { get { value("requiresPhoneNumber") ?? false } set { set(newValue, "requiresPhoneNumber") } }
  open var requiresManualRequest: Bool { get { value("requiresManualRequest") ?? false } set { set(newValue, "requiresManualRequest") } }
  public convenience init(restaurant: INRestaurant, booking: Date, partySize: Int, bookingIdentifier: String) { self.init(); with(["restaurant": restaurant, "bookingDate": booking, "partySize": partySize, "bookingIdentifier": bookingIdentifier]) }
  public convenience init(restaurant: INRestaurant, bookingDate: Date, partySize: Int, bookingIdentifier: String) { self.init(); with(["restaurant": restaurant, "bookingDate": bookingDate, "partySize": partySize, "bookingIdentifier": bookingIdentifier]) }
}
open class INRestaurantReservationUserBooking: INRestaurantReservationBooking, @unchecked Sendable {
  open var guest: INRestaurantGuest { get { value("guest") ?? INRestaurantGuest() } set { set(newValue, "guest") } }
  open var status: INRestaurantReservationUserBookingStatus { get { value("status") ?? .pending } set { set(newValue, "status") } }
  open var dateStatusModified: Date { get { value("dateStatusModified") ?? Date(timeIntervalSinceReferenceDate: 0) } set { set(newValue, "dateStatusModified") } }
  open var guestProvidedSpecialRequestText: String? { get { value("guestProvidedSpecialRequestText") } set { set(newValue, "guestProvidedSpecialRequestText") } }
  open var selectedOffer: INRestaurantOffer? { get { value("selectedOffer") } set { set(newValue, "selectedOffer") } }
  open var advisementText: String? { get { value("advisementText") } set { set(newValue, "advisementText") } }
  public convenience init(restaurant: INRestaurant, booking: Date, partySize: Int, bookingIdentifier: String, guest: INRestaurantGuest, status: INRestaurantReservationUserBookingStatus, dateStatusModified: Date) { self.init(); with(["restaurant": restaurant, "bookingDate": booking, "partySize": partySize, "bookingIdentifier": bookingIdentifier, "guest": guest, "status": status, "dateStatusModified": dateStatusModified]) }
  public convenience init(restaurant: INRestaurant, bookingDate: Date, partySize: Int, bookingIdentifier: String, guest: INRestaurantGuest, status: INRestaurantReservationUserBookingStatus, dateStatusModified: Date) { self.init(); with(["restaurant": restaurant, "bookingDate": bookingDate, "partySize": partySize, "bookingIdentifier": bookingIdentifier, "guest": guest, "status": status, "dateStatusModified": dateStatusModified]) }
}
public enum INRestaurantReservationUserBookingStatus: Int, Hashable, Sendable, CaseIterable { case pending, confirmed, denied }
open class INRestaurantResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INRestaurant) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INRestaurant?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INRestaurant]) -> Self { make(.disambiguation, value) }
}
open class INResumeWorkoutIntent: INIntent, @unchecked Sendable {
  open var workoutName: INSpeakableString? { get { value("workoutName") } set { set(newValue, "workoutName") } }
  public convenience init(workoutName: INSpeakableString?) { self.init(); with(["workoutName": workoutName]) }
}
public protocol INResumeWorkoutIntentHandling: NSObjectProtocol { func resolveWorkoutName(for intent: INResumeWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveWorkoutName(for intent: INResumeWorkoutIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INResumeWorkoutIntent, completion: @escaping (INResumeWorkoutIntentResponse) -> Void); func confirm(intent: INResumeWorkoutIntent) async -> INResumeWorkoutIntentResponse; func handle(intent: INResumeWorkoutIntent, completion: @escaping (INResumeWorkoutIntentResponse) -> Void); func handle(intent: INResumeWorkoutIntent) async -> INResumeWorkoutIntentResponse }
extension INResumeWorkoutIntentHandling {
  public func resolveWorkoutName(for intent: INResumeWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveWorkoutName(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutName(for intent: INResumeWorkoutIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INResumeWorkoutIntent, completion: @escaping (INResumeWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INResumeWorkoutIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INResumeWorkoutIntent) async -> INResumeWorkoutIntentResponse { INResumeWorkoutIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INResumeWorkoutIntent, completion: @escaping (INResumeWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INResumeWorkoutIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INResumeWorkoutIntent) async -> INResumeWorkoutIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INResumeWorkoutIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INResumeWorkoutIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INResumeWorkoutIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INResumeWorkoutIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, success, handleInApp, failure, failureRequiringAppLaunch, failureNoMatchingWorkout }
open class INRideCompletionStatus: _INRecord, @unchecked Sendable {
  open var completionUserActivity: NSUserActivity? { get { value("completionUserActivity") } set { set(newValue, "completionUserActivity") } }
  open var isCompleted: Bool { get { value("isCompleted") ?? false } set { set(newValue, "isCompleted") } }
  open var isCanceled: Bool { get { value("isCanceled") ?? false } set { set(newValue, "isCanceled") } }
  open var isMissedPickup: Bool { get { value("isMissedPickup") ?? false } set { set(newValue, "isMissedPickup") } }
  open var isOutstanding: Bool { get { value("isOutstanding") ?? false } set { set(newValue, "isOutstanding") } }
  open var paymentAmount: INCurrencyAmount? { get { value("paymentAmount") } set { set(newValue, "paymentAmount") } }
  open var feedbackType: INRideFeedbackTypeOptions { get { value("feedbackType") ?? [] } set { set(newValue, "feedbackType") } }
  open var defaultTippingOptions: Set<INCurrencyAmount>? { get { value("defaultTippingOptions") } set { set(newValue, "defaultTippingOptions") } }
}
open class INRideDriver: INPerson, @unchecked Sendable {
  open var rating: String? { get { value("rating") } set { set(newValue, "rating") } }
  open var phoneNumber: String? { get { value("phoneNumber") } set { set(newValue, "phoneNumber") } }
  public convenience init(phoneNumber: String, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, rating: String?) { self.init(); with(["phoneNumber": phoneNumber, "nameComponents": nameComponents, "displayName": displayName, "image": image, "rating": rating]) }
  public convenience init(handle: String, displayName: String?, image: INImage?, rating: String?, phoneNumber: String?) { self.init(); with(["personHandle": handle, "displayName": displayName, "image": image, "rating": rating, "phoneNumber": phoneNumber]) }
  public convenience init(handle: String, nameComponents: PersonNameComponents, image: INImage?, rating: String?, phoneNumber: String?) { self.init(); with(["personHandle": handle, "nameComponents": nameComponents, "image": image, "rating": rating, "phoneNumber": phoneNumber]) }
  public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, rating: String?, phoneNumber: String?) { self.init(); with(["personHandle": personHandle, "nameComponents": nameComponents, "displayName": displayName, "image": image, "rating": rating, "phoneNumber": phoneNumber]) }
}
open class INRideFareLineItem: _INRecord, @unchecked Sendable {
  open var title: String! { get { value("title")! } set { set(newValue, "title") } }
  open var price: NSDecimalNumber! { get { value("price")! } set { set(newValue, "price") } }
  open var currencyCode: String! { get { value("currencyCode")! } set { set(newValue, "currencyCode") } }
}
public struct INRideFeedbackTypeOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let rate = Self(rawValue: 1 << 0); public static let tip = Self(rawValue: 1 << 1) }
open class INRideOption: _INRecord, @unchecked Sendable {
  open var name: String { get { value("name") ?? "" } set { set(newValue, "name") } }
  open var estimatedPickupDate: Date { get { value("estimatedPickupDate") ?? Date(timeIntervalSinceReferenceDate: 0) } set { set(newValue, "estimatedPickupDate") } }
  open var disclaimerMessage: String? { get { value("disclaimerMessage") } set { set(newValue, "disclaimerMessage") } }
  open var availablePartySizeOptions: [INRidePartySizeOption]? { get { value("availablePartySizeOptions") } set { set(newValue, "availablePartySizeOptions") } }
  open var availablePartySizeOptionsSelectionPrompt: String? { get { value("availablePartySizeOptionsSelectionPrompt") } set { set(newValue, "availablePartySizeOptionsSelectionPrompt") } }
  open var priceRange: INPriceRange? { get { value("priceRange") } set { set(newValue, "priceRange") } }
  open var specialPricing: String? { get { value("specialPricing") } set { set(newValue, "specialPricing") } }
  open var specialPricingBadgeImage: INImage? { get { value("specialPricingBadgeImage") } set { set(newValue, "specialPricingBadgeImage") } }
  open var usesMeteredFare: Bool? { get { value("usesMeteredFare") } set { set(newValue, "usesMeteredFare") } }
  open var fareLineItems: [INRideFareLineItem]? { get { value("fareLineItems") } set { set(newValue, "fareLineItems") } }
  open var identifier: String? { get { value("identifier") } set { set(newValue, "identifier") } }
  open var userActivityForBookingInApplication: NSUserActivity? { get { value("userActivityForBookingInApplication") } set { set(newValue, "userActivityForBookingInApplication") } }
  public convenience init(name: String, estimatedPickupDate: Date) { self.init(); with(["name": name, "estimatedPickupDate": estimatedPickupDate]) }
}
open class INRidePartySizeOption: _INRecord, @unchecked Sendable {
  open var partySizeRange: NSRange { get { value("partySizeRange")! } set { set(newValue, "partySizeRange") } }
  open var sizeDescription: String { get { value("sizeDescription") ?? "" } set { set(newValue, "sizeDescription") } }
  open var priceRange: INPriceRange? { get { value("priceRange") } set { set(newValue, "priceRange") } }
  public convenience init(partySizeRange: NSRange, sizeDescription: String, priceRange: INPriceRange?) { self.init(); with(["partySizeRange": partySizeRange, "sizeDescription": sizeDescription, "priceRange": priceRange]) }
}
public enum INRidePhase: Int, Hashable, Sendable, CaseIterable { case unknown, received, confirmed, ongoing, completed, approachingPickup, pickup }
open class INRideStatus: _INRecord, @unchecked Sendable {
  open var rideIdentifier: String? { get { value("rideIdentifier") } set { set(newValue, "rideIdentifier") } }
  open var phase: INRidePhase { get { value("phase") ?? .unknown } set { set(newValue, "phase") } }
  open var completionStatus: INRideCompletionStatus? { get { value("completionStatus") } set { set(newValue, "completionStatus") } }
  open var vehicle: INRideVehicle? { get { value("vehicle") } set { set(newValue, "vehicle") } }
  open var driver: INRideDriver? { get { value("driver") } set { set(newValue, "driver") } }
  open var rideOption: INRideOption? { get { value("rideOption") } set { set(newValue, "rideOption") } }
  open var scheduledPickupTime: INDateComponentsRange? { get { value("scheduledPickupTime") } set { set(newValue, "scheduledPickupTime") } }
  open var estimatedPickupDate: Date? { get { value("estimatedPickupDate") } set { set(newValue, "estimatedPickupDate") } }
  open var estimatedPickupEndDate: Date? { get { value("estimatedPickupEndDate") } set { set(newValue, "estimatedPickupEndDate") } }
  open var estimatedDropOffDate: Date? { get { value("estimatedDropOffDate") } set { set(newValue, "estimatedDropOffDate") } }
  open var pickupLocation: CLPlacemark? { get { value("pickupLocation") } set { set(newValue, "pickupLocation") } }
  open var waypoints: [CLPlacemark]? { get { value("waypoints") } set { set(newValue, "waypoints") } }
  open var dropOffLocation: CLPlacemark? { get { value("dropOffLocation") } set { set(newValue, "dropOffLocation") } }
  open var userActivityForCancelingInApplication: NSUserActivity? { get { value("userActivityForCancelingInApplication") } set { set(newValue, "userActivityForCancelingInApplication") } }
  open var additionalActionActivities: [NSUserActivity]? { get { value("additionalActionActivities") } set { set(newValue, "additionalActionActivities") } }
}
open class INRideVehicle: _INRecord, @unchecked Sendable {
  open var location: CLLocation? { get { value("location") } set { set(newValue, "location") } }
  open var mapAnnotationImage: INImage? { get { value("mapAnnotationImage") } set { set(newValue, "mapAnnotationImage") } }
  open var registrationPlate: String? { get { value("registrationPlate") } set { set(newValue, "registrationPlate") } }
  open var manufacturer: String? { get { value("manufacturer") } set { set(newValue, "manufacturer") } }
  open var model: String? { get { value("model") } set { set(newValue, "model") } }
}
public typealias INRidesharingDomainHandling = INListRideOptionsIntentHandling & INRequestRideIntentHandling & INGetRideStatusIntentHandling & INCancelRideIntentHandling & INSendRideFeedbackIntentHandling
open class INSaveProfileInCarIntent: INIntent, @unchecked Sendable {
  open var profileNumber: Int? { get { value("profileNumber") } set { set(newValue, "profileNumber") } }
  open var profileName: String? { get { value("profileName") } set { set(newValue, "profileName") } }
  open var profileLabel: String? { get { value("profileLabel") } set { set(newValue, "profileLabel") } }
  public convenience init(profileNumber: Int?, profileLabel: String?) { self.init(); with(["profileNumber": profileNumber, "profileLabel": profileLabel]) }
}
public protocol INSaveProfileInCarIntentHandling: NSObjectProtocol { func resolveProfileNumber(for intent: INSaveProfileInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void); func resolveProfileNumber(for intent: INSaveProfileInCarIntent) async -> INIntegerResolutionResult; func resolveProfileName(for intent: INSaveProfileInCarIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveProfileName(for intent: INSaveProfileInCarIntent) async -> INStringResolutionResult; func confirm(intent: INSaveProfileInCarIntent, completion: @escaping (INSaveProfileInCarIntentResponse) -> Void); func confirm(intent: INSaveProfileInCarIntent) async -> INSaveProfileInCarIntentResponse; func handle(intent: INSaveProfileInCarIntent, completion: @escaping (INSaveProfileInCarIntentResponse) -> Void); func handle(intent: INSaveProfileInCarIntent) async -> INSaveProfileInCarIntentResponse }
extension INSaveProfileInCarIntentHandling {
  public func resolveProfileNumber(for intent: INSaveProfileInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolveProfileNumber(for: all.value.1); done.value(answer) } }
  public func resolveProfileNumber(for intent: INSaveProfileInCarIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func resolveProfileName(for intent: INSaveProfileInCarIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveProfileName(for: all.value.1); done.value(answer) } }
  public func resolveProfileName(for intent: INSaveProfileInCarIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func confirm(intent: INSaveProfileInCarIntent, completion: @escaping (INSaveProfileInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSaveProfileInCarIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSaveProfileInCarIntent) async -> INSaveProfileInCarIntentResponse { INSaveProfileInCarIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSaveProfileInCarIntent, completion: @escaping (INSaveProfileInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSaveProfileInCarIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSaveProfileInCarIntent) async -> INSaveProfileInCarIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSaveProfileInCarIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSaveProfileInCarIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSaveProfileInCarIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSaveProfileInCarIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSearchCallHistoryIntent: INIntent, @unchecked Sendable {
  open var recipient: INPerson? { get { value("recipient") } set { set(newValue, "recipient") } }
  open var dateCreated: INDateComponentsRange? { get { value("dateCreated") } set { set(newValue, "dateCreated") } }
  open var callTypes: INCallRecordTypeOptions { get { value("callTypes") ?? [] } set { set(newValue, "callTypes") } }
  open var callType: INCallRecordType { get { value("callType") ?? .unknown } set { set(newValue, "callType") } }
  open var callCapabilities: INCallCapabilityOptions { get { value("callCapabilities") ?? [] } set { set(newValue, "callCapabilities") } }
  open var unseen: Bool? { get { value("unseen") } set { set(newValue, "unseen") } }
  public convenience init(dateCreated: INDateComponentsRange?, recipient: INPerson?, callCapabilities: INCallCapabilityOptions, callTypes: INCallRecordTypeOptions, unseen: Bool?) { self.init(); with(["dateCreated": dateCreated, "recipient": recipient, "callCapabilities": callCapabilities, "callTypes": callTypes, "unseen": unseen]) }
  public convenience init(callType: INCallRecordType, dateCreated: INDateComponentsRange?, recipient: INPerson?, callCapabilities: INCallCapabilityOptions) { self.init(); with(["callType": callType, "dateCreated": dateCreated, "recipient": recipient, "callCapabilities": callCapabilities]) }
  public convenience init(call: INCallRecordType, dateCreated: INDateComponentsRange?, recipient: INPerson?, callCapabilities: INCallCapabilityOptions) { self.init(); with(["callCapabilities": call, "dateCreated": dateCreated, "recipient": recipient, "callCapabilities": callCapabilities]) }
}
public protocol INSearchCallHistoryIntentHandling: NSObjectProtocol { func resolveCallTypes(for intent: INSearchCallHistoryIntent, with completion: @escaping (INCallRecordTypeOptionsResolutionResult) -> Void); func resolveCallTypes(for intent: INSearchCallHistoryIntent) async -> INCallRecordTypeOptionsResolutionResult; func resolveCallType(for intent: INSearchCallHistoryIntent, with completion: @escaping (INCallRecordTypeResolutionResult) -> Void); func resolveCallType(for intent: INSearchCallHistoryIntent) async -> INCallRecordTypeResolutionResult; func resolveRecipient(for intent: INSearchCallHistoryIntent, with completion: @escaping (INPersonResolutionResult) -> Void); func resolveRecipient(for intent: INSearchCallHistoryIntent) async -> INPersonResolutionResult; func resolveDateCreated(for intent: INSearchCallHistoryIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDateCreated(for intent: INSearchCallHistoryIntent) async -> INDateComponentsRangeResolutionResult; func resolveUnseen(for intent: INSearchCallHistoryIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveUnseen(for intent: INSearchCallHistoryIntent) async -> INBooleanResolutionResult; func confirm(intent: INSearchCallHistoryIntent, completion: @escaping (INSearchCallHistoryIntentResponse) -> Void); func confirm(intent: INSearchCallHistoryIntent) async -> INSearchCallHistoryIntentResponse; func handle(intent: INSearchCallHistoryIntent, completion: @escaping (INSearchCallHistoryIntentResponse) -> Void); func handle(intent: INSearchCallHistoryIntent) async -> INSearchCallHistoryIntentResponse }
extension INSearchCallHistoryIntentHandling {
  public func resolveCallTypes(for intent: INSearchCallHistoryIntent, with completion: @escaping (INCallRecordTypeOptionsResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCallRecordTypeOptionsResolutionResult = await all.value.0.resolveCallTypes(for: all.value.1); done.value(answer) } }
  public func resolveCallTypes(for intent: INSearchCallHistoryIntent) async -> INCallRecordTypeOptionsResolutionResult { INCallRecordTypeOptionsResolutionResult.notRequired() }
  public func resolveCallType(for intent: INSearchCallHistoryIntent, with completion: @escaping (INCallRecordTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCallRecordTypeResolutionResult = await all.value.0.resolveCallType(for: all.value.1); done.value(answer) } }
  public func resolveCallType(for intent: INSearchCallHistoryIntent) async -> INCallRecordTypeResolutionResult { INCallRecordTypeResolutionResult.notRequired() }
  public func resolveRecipient(for intent: INSearchCallHistoryIntent, with completion: @escaping (INPersonResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPersonResolutionResult = await all.value.0.resolveRecipient(for: all.value.1); done.value(answer) } }
  public func resolveRecipient(for intent: INSearchCallHistoryIntent) async -> INPersonResolutionResult { INPersonResolutionResult.notRequired() }
  public func resolveDateCreated(for intent: INSearchCallHistoryIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDateCreated(for: all.value.1); done.value(answer) } }
  public func resolveDateCreated(for intent: INSearchCallHistoryIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveUnseen(for intent: INSearchCallHistoryIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveUnseen(for: all.value.1); done.value(answer) } }
  public func resolveUnseen(for intent: INSearchCallHistoryIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func confirm(intent: INSearchCallHistoryIntent, completion: @escaping (INSearchCallHistoryIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchCallHistoryIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchCallHistoryIntent) async -> INSearchCallHistoryIntentResponse { INSearchCallHistoryIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchCallHistoryIntent, completion: @escaping (INSearchCallHistoryIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchCallHistoryIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchCallHistoryIntent) async -> INSearchCallHistoryIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchCallHistoryIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchCallHistoryIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var callRecords: [INCallRecord]? { get { value("callRecords") } set { set(newValue, "callRecords") } }
  public convenience init(code: INSearchCallHistoryIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchCallHistoryIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, failure, failureRequiringAppLaunch, failureAppConfigurationRequired, inProgress, success }
open class INSearchForAccountsIntent: INIntent, @unchecked Sendable {
  open var accountNickname: INSpeakableString? { get { value("accountNickname") } set { set(newValue, "accountNickname") } }
  open var accountType: INAccountType { get { value("accountType") ?? .unknown } set { set(newValue, "accountType") } }
  open var organizationName: INSpeakableString? { get { value("organizationName") } set { set(newValue, "organizationName") } }
  open var requestedBalanceType: INBalanceType { get { value("requestedBalanceType") ?? .unknown } set { set(newValue, "requestedBalanceType") } }
  public convenience init(accountNickname: INSpeakableString?, accountType: INAccountType, organizationName: INSpeakableString?, requestedBalanceType: INBalanceType) { self.init(); with(["accountNickname": accountNickname, "accountType": accountType, "organizationName": organizationName, "requestedBalanceType": requestedBalanceType]) }
}
public protocol INSearchForAccountsIntentHandling: NSObjectProtocol { func resolveAccountNickname(for intent: INSearchForAccountsIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveAccountNickname(for intent: INSearchForAccountsIntent) async -> INSpeakableStringResolutionResult; func resolveAccountType(for intent: INSearchForAccountsIntent, with completion: @escaping (INAccountTypeResolutionResult) -> Void); func resolveAccountType(for intent: INSearchForAccountsIntent) async -> INAccountTypeResolutionResult; func resolveOrganizationName(for intent: INSearchForAccountsIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveOrganizationName(for intent: INSearchForAccountsIntent) async -> INSpeakableStringResolutionResult; func resolveRequestedBalanceType(for intent: INSearchForAccountsIntent, with completion: @escaping (INBalanceTypeResolutionResult) -> Void); func resolveRequestedBalanceType(for intent: INSearchForAccountsIntent) async -> INBalanceTypeResolutionResult; func confirm(intent: INSearchForAccountsIntent, completion: @escaping (INSearchForAccountsIntentResponse) -> Void); func confirm(intent: INSearchForAccountsIntent) async -> INSearchForAccountsIntentResponse; func handle(intent: INSearchForAccountsIntent, completion: @escaping (INSearchForAccountsIntentResponse) -> Void); func handle(intent: INSearchForAccountsIntent) async -> INSearchForAccountsIntentResponse }
extension INSearchForAccountsIntentHandling {
  public func resolveAccountNickname(for intent: INSearchForAccountsIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveAccountNickname(for: all.value.1); done.value(answer) } }
  public func resolveAccountNickname(for intent: INSearchForAccountsIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveAccountType(for intent: INSearchForAccountsIntent, with completion: @escaping (INAccountTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INAccountTypeResolutionResult = await all.value.0.resolveAccountType(for: all.value.1); done.value(answer) } }
  public func resolveAccountType(for intent: INSearchForAccountsIntent) async -> INAccountTypeResolutionResult { INAccountTypeResolutionResult.notRequired() }
  public func resolveOrganizationName(for intent: INSearchForAccountsIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveOrganizationName(for: all.value.1); done.value(answer) } }
  public func resolveOrganizationName(for intent: INSearchForAccountsIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveRequestedBalanceType(for intent: INSearchForAccountsIntent, with completion: @escaping (INBalanceTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBalanceTypeResolutionResult = await all.value.0.resolveRequestedBalanceType(for: all.value.1); done.value(answer) } }
  public func resolveRequestedBalanceType(for intent: INSearchForAccountsIntent) async -> INBalanceTypeResolutionResult { INBalanceTypeResolutionResult.notRequired() }
  public func confirm(intent: INSearchForAccountsIntent, completion: @escaping (INSearchForAccountsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForAccountsIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchForAccountsIntent) async -> INSearchForAccountsIntentResponse { INSearchForAccountsIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchForAccountsIntent, completion: @escaping (INSearchForAccountsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForAccountsIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchForAccountsIntent) async -> INSearchForAccountsIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchForAccountsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchForAccountsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var accounts: [INPaymentAccount]? { get { value("accounts") } set { set(newValue, "accounts") } }
  public convenience init(code: INSearchForAccountsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchForAccountsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureNotEligible, failureRequiringAppLaunch, failureCredentialsUnverified, failureAccountNotFound, failureTermsAndConditionsAcceptanceRequired }
open class INSearchForBillsIntent: INIntent, @unchecked Sendable {
  open var billPayee: INBillPayee? { get { value("billPayee") } set { set(newValue, "billPayee") } }
  open var billType: INBillType { get { value("billType") ?? .unknown } set { set(newValue, "billType") } }
  open var dueDateRange: INDateComponentsRange? { get { value("dueDateRange") } set { set(newValue, "dueDateRange") } }
  open var paymentDateRange: INDateComponentsRange? { get { value("paymentDateRange") } set { set(newValue, "paymentDateRange") } }
  open var status: INPaymentStatus { get { value("status") ?? .unknown } set { set(newValue, "status") } }
  public convenience init(billPayee: INBillPayee?, paymentDateRange: INDateComponentsRange?, billType: INBillType, status: INPaymentStatus, dueDateRange: INDateComponentsRange?) { self.init(); with(["billPayee": billPayee, "paymentDateRange": paymentDateRange, "billType": billType, "status": status, "dueDateRange": dueDateRange]) }
}
public protocol INSearchForBillsIntentHandling: NSObjectProtocol { func resolveBillPayee(for intent: INSearchForBillsIntent, with completion: @escaping (INBillPayeeResolutionResult) -> Void); func resolveBillPayee(for intent: INSearchForBillsIntent) async -> INBillPayeeResolutionResult; func resolveBillType(for intent: INSearchForBillsIntent, with completion: @escaping (INBillTypeResolutionResult) -> Void); func resolveBillType(for intent: INSearchForBillsIntent) async -> INBillTypeResolutionResult; func resolveDueDateRange(for intent: INSearchForBillsIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDueDateRange(for intent: INSearchForBillsIntent) async -> INDateComponentsRangeResolutionResult; func resolvePaymentDateRange(for intent: INSearchForBillsIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolvePaymentDateRange(for intent: INSearchForBillsIntent) async -> INDateComponentsRangeResolutionResult; func resolveStatus(for intent: INSearchForBillsIntent, with completion: @escaping (INPaymentStatusResolutionResult) -> Void); func resolveStatus(for intent: INSearchForBillsIntent) async -> INPaymentStatusResolutionResult; func confirm(intent: INSearchForBillsIntent, completion: @escaping (INSearchForBillsIntentResponse) -> Void); func confirm(intent: INSearchForBillsIntent) async -> INSearchForBillsIntentResponse; func handle(intent: INSearchForBillsIntent, completion: @escaping (INSearchForBillsIntentResponse) -> Void); func handle(intent: INSearchForBillsIntent) async -> INSearchForBillsIntentResponse }
extension INSearchForBillsIntentHandling {
  public func resolveBillPayee(for intent: INSearchForBillsIntent, with completion: @escaping (INBillPayeeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBillPayeeResolutionResult = await all.value.0.resolveBillPayee(for: all.value.1); done.value(answer) } }
  public func resolveBillPayee(for intent: INSearchForBillsIntent) async -> INBillPayeeResolutionResult { INBillPayeeResolutionResult.notRequired() }
  public func resolveBillType(for intent: INSearchForBillsIntent, with completion: @escaping (INBillTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBillTypeResolutionResult = await all.value.0.resolveBillType(for: all.value.1); done.value(answer) } }
  public func resolveBillType(for intent: INSearchForBillsIntent) async -> INBillTypeResolutionResult { INBillTypeResolutionResult.notRequired() }
  public func resolveDueDateRange(for intent: INSearchForBillsIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDueDateRange(for: all.value.1); done.value(answer) } }
  public func resolveDueDateRange(for intent: INSearchForBillsIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolvePaymentDateRange(for intent: INSearchForBillsIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolvePaymentDateRange(for: all.value.1); done.value(answer) } }
  public func resolvePaymentDateRange(for intent: INSearchForBillsIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveStatus(for intent: INSearchForBillsIntent, with completion: @escaping (INPaymentStatusResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPaymentStatusResolutionResult = await all.value.0.resolveStatus(for: all.value.1); done.value(answer) } }
  public func resolveStatus(for intent: INSearchForBillsIntent) async -> INPaymentStatusResolutionResult { INPaymentStatusResolutionResult.notRequired() }
  public func confirm(intent: INSearchForBillsIntent, completion: @escaping (INSearchForBillsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForBillsIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchForBillsIntent) async -> INSearchForBillsIntentResponse { INSearchForBillsIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchForBillsIntent, completion: @escaping (INSearchForBillsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForBillsIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchForBillsIntent) async -> INSearchForBillsIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchForBillsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchForBillsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var bills: [INBillDetails]? { get { value("bills") } set { set(newValue, "bills") } }
  public convenience init(code: INSearchForBillsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchForBillsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureCredentialsUnverified, failureBillNotFound }
open class INSearchForMediaIntent: INIntent, @unchecked Sendable {
  open var mediaItems: [INMediaItem]? { get { value("mediaItems") } set { set(newValue, "mediaItems") } }
  open var mediaSearch: INMediaSearch? { get { value("mediaSearch") } set { set(newValue, "mediaSearch") } }
  public convenience init(mediaItems: [INMediaItem]? = nil, mediaSearch: INMediaSearch? = nil) { self.init(); with(["mediaItems": mediaItems, "mediaSearch": mediaSearch]) }
}
public protocol INSearchForMediaIntentHandling: NSObjectProtocol { func resolveMediaItems(for intent: INSearchForMediaIntent, with completion: @escaping ([INSearchForMediaMediaItemResolutionResult]) -> Void); func resolveMediaItems(for intent: INSearchForMediaIntent) async -> [INSearchForMediaMediaItemResolutionResult]; func confirm(intent: INSearchForMediaIntent, completion: @escaping (INSearchForMediaIntentResponse) -> Void); func confirm(intent: INSearchForMediaIntent) async -> INSearchForMediaIntentResponse; func handle(intent: INSearchForMediaIntent, completion: @escaping (INSearchForMediaIntentResponse) -> Void); func handle(intent: INSearchForMediaIntent) async -> INSearchForMediaIntentResponse }
extension INSearchForMediaIntentHandling {
  public func resolveMediaItems(for intent: INSearchForMediaIntent, with completion: @escaping ([INSearchForMediaMediaItemResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INSearchForMediaMediaItemResolutionResult] = await all.value.0.resolveMediaItems(for: all.value.1); done.value(answer) } }
  public func resolveMediaItems(for intent: INSearchForMediaIntent) async -> [INSearchForMediaMediaItemResolutionResult] { ([INSearchForMediaMediaItemResolutionResult.notRequired()]) }
  public func confirm(intent: INSearchForMediaIntent, completion: @escaping (INSearchForMediaIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForMediaIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchForMediaIntent) async -> INSearchForMediaIntentResponse { INSearchForMediaIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchForMediaIntent, completion: @escaping (INSearchForMediaIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForMediaIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchForMediaIntent) async -> INSearchForMediaIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchForMediaIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchForMediaIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var mediaItems: [INMediaItem]? { get { value("mediaItems") } set { set(newValue, "mediaItems") } }
  public convenience init(code: INSearchForMediaIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchForMediaIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, inProgress, success, failure, failureRequiringAppLaunch }
open class INSearchForMediaMediaItemResolutionResult: INMediaItemResolutionResult, @unchecked Sendable {
  public convenience init(mediaItemResolutionResult result: INMediaItemResolutionResult) { self.init(result) }
  /*@nonobjc*/ open class func successes(with value: [INMediaItem]) -> [INSearchForMediaMediaItemResolutionResult] { value.map { INSearchForMediaMediaItemResolutionResult.make(.success, $0) } }
  open class func unsupported(forReason reason: INSearchForMediaMediaItemUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INSearchForMediaMediaItemUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case loginRequired, subscriptionRequired, unsupportedMediaType, explicitContentSettings, cellularDataSettings, restrictedContent, regionRestriction, serviceUnavailable }
open class INSearchForMessagesIntent: INIntent, @unchecked Sendable {
  open var recipients: [INPerson]? { get { value("recipients") } set { set(newValue, "recipients") } }
  open var recipientsOperator: INConditionalOperator { get { value("recipientsOperator") ?? .all } set { set(newValue, "recipientsOperator") } }
  open var senders: [INPerson]? { get { value("senders") } set { set(newValue, "senders") } }
  open var sendersOperator: INConditionalOperator { get { value("sendersOperator") ?? .all } set { set(newValue, "sendersOperator") } }
  open var speakableGroupNames: [INSpeakableString]? { get { value("speakableGroupNames") } set { set(newValue, "speakableGroupNames") } }
  open var speakableGroupNamesOperator: INConditionalOperator { get { value("speakableGroupNamesOperator") ?? .all } set { set(newValue, "speakableGroupNamesOperator") } }
  open var searchTerms: [String]? { get { value("searchTerms") } set { set(newValue, "searchTerms") } }
  open var searchTermsOperator: INConditionalOperator { get { value("searchTermsOperator") ?? .all } set { set(newValue, "searchTermsOperator") } }
  open var dateTimeRange: INDateComponentsRange? { get { value("dateTimeRange") } set { set(newValue, "dateTimeRange") } }
  open var attributes: INMessageAttributeOptions { get { value("attributes") ?? [] } set { set(newValue, "attributes") } }
  open var identifiers: [String]? { get { value("identifiers") } set { set(newValue, "identifiers") } }
  open var identifiersOperator: INConditionalOperator { get { value("identifiersOperator") ?? .all } set { set(newValue, "identifiersOperator") } }
  open var conversationIdentifiers: [String]? { get { value("conversationIdentifiers") } set { set(newValue, "conversationIdentifiers") } }
  open var conversationIdentifiersOperator: INConditionalOperator { get { value("conversationIdentifiersOperator") ?? .all } set { set(newValue, "conversationIdentifiersOperator") } }
  open var notificationIdentifiers: [String]? { get { value("notificationIdentifiers") } set { set(newValue, "notificationIdentifiers") } }
  open var notificationIdentifiersOperator: INConditionalOperator { get { value("notificationIdentifiersOperator") ?? .all } set { set(newValue, "notificationIdentifiersOperator") } }
  open var groupNames: [String]? { get { value("groupNames") } set { set(newValue, "groupNames") } }
  open var groupNamesOperator: INConditionalOperator { get { value("groupNamesOperator") ?? .all } set { set(newValue, "groupNamesOperator") } }
  public convenience init(recipients: [INPerson]?, senders: [INPerson]?, searchTerms: [String]?, attributes: INMessageAttributeOptions, dateTime: INDateComponentsRange?, identifiers: [String]?, notificationIdentifiers: [String]?, speakableGroupNames: [INSpeakableString]?, conversationIdentifiers: [String]?) { self.init(); with(["recipients": recipients, "senders": senders, "searchTerms": searchTerms, "attributes": attributes, "dateTimeRange": dateTime, "identifiers": identifiers, "notificationIdentifiers": notificationIdentifiers, "speakableGroupNames": speakableGroupNames, "conversationIdentifiers": conversationIdentifiers]) }
  public convenience init(recipients: [INPerson]?, senders: [INPerson]?, searchTerms: [String]?, attributes: INMessageAttributeOptions, dateTimeRange: INDateComponentsRange?, identifiers: [String]?, notificationIdentifiers: [String]?, speakableGroupNames: [INSpeakableString]?) { self.init(); with(["recipients": recipients, "senders": senders, "searchTerms": searchTerms, "attributes": attributes, "dateTimeRange": dateTimeRange, "identifiers": identifiers, "notificationIdentifiers": notificationIdentifiers, "speakableGroupNames": speakableGroupNames]) }
  public convenience init(recipients: [INPerson]?, senders: [INPerson]?, searchTerms: [String]?, attributes: INMessageAttributeOptions, dateTimeRange: INDateComponentsRange?, identifiers: [String]?, notificationIdentifiers: [String]?, groupNames: [String]?) { self.init(); with(["recipients": recipients, "senders": senders, "searchTerms": searchTerms, "attributes": attributes, "dateTimeRange": dateTimeRange, "identifiers": identifiers, "notificationIdentifiers": notificationIdentifiers, "groupNames": groupNames]) }
  public convenience init(recipients: [INPerson]?, senders: [INPerson]?, searchTerms: [String]?, attributes: INMessageAttributeOptions, dateTime: INDateComponentsRange?, identifiers: [String]?, notificationIdentifiers: [String]?, groupNames: [String]?) { self.init(); with(["recipients": recipients, "senders": senders, "searchTerms": searchTerms, "attributes": attributes, "dateTimeRange": dateTime, "identifiers": identifiers, "notificationIdentifiers": notificationIdentifiers, "groupNames": groupNames]) }
  public convenience init(recipients: [INPerson]?, senders: [INPerson]?, searchTerms: [String]?, attributes: INMessageAttributeOptions, dateTime: INDateComponentsRange?, identifiers: [String]?, notificationIdentifiers: [String]?, speakableGroupNames: [INSpeakableString]?) { self.init(); with(["recipients": recipients, "senders": senders, "searchTerms": searchTerms, "attributes": attributes, "dateTimeRange": dateTime, "identifiers": identifiers, "notificationIdentifiers": notificationIdentifiers, "speakableGroupNames": speakableGroupNames]) }
  public convenience init(recipients: [INPerson]?, senders: [INPerson]?, searchTerms: [String]?, attributes: INMessageAttributeOptions, dateTimeRange: INDateComponentsRange?, identifiers: [String]?, notificationIdentifiers: [String]?, speakableGroupNames: [INSpeakableString]?, conversationIdentifiers: [String]?) { self.init(); with(["recipients": recipients, "senders": senders, "searchTerms": searchTerms, "attributes": attributes, "dateTimeRange": dateTimeRange, "identifiers": identifiers, "notificationIdentifiers": notificationIdentifiers, "speakableGroupNames": speakableGroupNames, "conversationIdentifiers": conversationIdentifiers]) }
}
public protocol INSearchForMessagesIntentHandling: NSObjectProtocol { func resolveRecipients(for intent: INSearchForMessagesIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolveRecipients(for intent: INSearchForMessagesIntent) async -> [INPersonResolutionResult]; func resolveSenders(for intent: INSearchForMessagesIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolveSenders(for intent: INSearchForMessagesIntent) async -> [INPersonResolutionResult]; func resolveAttributes(for intent: INSearchForMessagesIntent, with completion: @escaping (INMessageAttributeOptionsResolutionResult) -> Void); func resolveAttributes(for intent: INSearchForMessagesIntent) async -> INMessageAttributeOptionsResolutionResult; func resolveDateTimeRange(for intent: INSearchForMessagesIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDateTimeRange(for intent: INSearchForMessagesIntent) async -> INDateComponentsRangeResolutionResult; func resolveSpeakableGroupNames(for intent: INSearchForMessagesIntent, with completion: @escaping ([INSpeakableStringResolutionResult]) -> Void); func resolveSpeakableGroupNames(for intent: INSearchForMessagesIntent) async -> [INSpeakableStringResolutionResult]; func resolveGroupNames(for intent: INSearchForMessagesIntent, with completion: @escaping ([INStringResolutionResult]) -> Void); func resolveGroupNames(for intent: INSearchForMessagesIntent) async -> [INStringResolutionResult]; func confirm(intent: INSearchForMessagesIntent, completion: @escaping (INSearchForMessagesIntentResponse) -> Void); func confirm(intent: INSearchForMessagesIntent) async -> INSearchForMessagesIntentResponse; func handle(intent: INSearchForMessagesIntent, completion: @escaping (INSearchForMessagesIntentResponse) -> Void); func handle(intent: INSearchForMessagesIntent) async -> INSearchForMessagesIntentResponse }
extension INSearchForMessagesIntentHandling {
  public func resolveRecipients(for intent: INSearchForMessagesIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolveRecipients(for: all.value.1); done.value(answer) } }
  public func resolveRecipients(for intent: INSearchForMessagesIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func resolveSenders(for intent: INSearchForMessagesIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolveSenders(for: all.value.1); done.value(answer) } }
  public func resolveSenders(for intent: INSearchForMessagesIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func resolveAttributes(for intent: INSearchForMessagesIntent, with completion: @escaping (INMessageAttributeOptionsResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INMessageAttributeOptionsResolutionResult = await all.value.0.resolveAttributes(for: all.value.1); done.value(answer) } }
  public func resolveAttributes(for intent: INSearchForMessagesIntent) async -> INMessageAttributeOptionsResolutionResult { INMessageAttributeOptionsResolutionResult.notRequired() }
  public func resolveDateTimeRange(for intent: INSearchForMessagesIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDateTimeRange(for: all.value.1); done.value(answer) } }
  public func resolveDateTimeRange(for intent: INSearchForMessagesIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveSpeakableGroupNames(for intent: INSearchForMessagesIntent, with completion: @escaping ([INSpeakableStringResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INSpeakableStringResolutionResult] = await all.value.0.resolveSpeakableGroupNames(for: all.value.1); done.value(answer) } }
  public func resolveSpeakableGroupNames(for intent: INSearchForMessagesIntent) async -> [INSpeakableStringResolutionResult] { ([INSpeakableStringResolutionResult.notRequired()]) }
  public func resolveGroupNames(for intent: INSearchForMessagesIntent, with completion: @escaping ([INStringResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INStringResolutionResult] = await all.value.0.resolveGroupNames(for: all.value.1); done.value(answer) } }
  public func resolveGroupNames(for intent: INSearchForMessagesIntent) async -> [INStringResolutionResult] { ([INStringResolutionResult.notRequired()]) }
  public func confirm(intent: INSearchForMessagesIntent, completion: @escaping (INSearchForMessagesIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForMessagesIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchForMessagesIntent) async -> INSearchForMessagesIntentResponse { INSearchForMessagesIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchForMessagesIntent, completion: @escaping (INSearchForMessagesIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForMessagesIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchForMessagesIntent) async -> INSearchForMessagesIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchForMessagesIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchForMessagesIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var messages: [INMessage]? { get { value("messages") } set { set(newValue, "messages") } }
  public convenience init(code: INSearchForMessagesIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchForMessagesIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureMessageServiceNotAvailable, failureMessageTooManyResults, failureRequiringInAppAuthentication }
open class INSearchForNotebookItemsIntent: INIntent, @unchecked Sendable {
  open var itemType: INNotebookItemType { get { value("itemType") ?? .unknown } set { set(newValue, "itemType") } }
  open var title: INSpeakableString? { get { value("title") } set { set(newValue, "title") } }
  open var content: String? { get { value("content") } set { set(newValue, "content") } }
  open var status: INTaskStatus { get { value("status") ?? .unknown } set { set(newValue, "status") } }
  open var location: CLPlacemark? { get { value("location") } set { set(newValue, "location") } }
  open var locationSearchType: INLocationSearchType { get { value("locationSearchType") ?? .unknown } set { set(newValue, "locationSearchType") } }
  open var dateTime: INDateComponentsRange? { get { value("dateTime") } set { set(newValue, "dateTime") } }
  open var dateSearchType: INDateSearchType { get { value("dateSearchType") ?? .unknown } set { set(newValue, "dateSearchType") } }
  open var notebookItemIdentifier: String? { get { value("notebookItemIdentifier") } set { set(newValue, "notebookItemIdentifier") } }
  open var taskPriority: INTaskPriority { get { value("taskPriority") ?? .unknown } set { set(newValue, "taskPriority") } }
  open var temporalEventTriggerTypes: INTemporalEventTriggerTypeOptions { get { value("temporalEventTriggerTypes") ?? [] } set { set(newValue, "temporalEventTriggerTypes") } }
  public convenience init(title: INSpeakableString?, content: String?, itemType: INNotebookItemType, status: INTaskStatus, location: CLPlacemark?, locationSearchType: INLocationSearchType, dateTime: INDateComponentsRange?, dateSearchType: INDateSearchType, temporalEventTriggerTypes: INTemporalEventTriggerTypeOptions, taskPriority: INTaskPriority, notebookItemIdentifier: String?) { self.init(); with(["title": title, "content": content, "itemType": itemType, "status": status, "location": location, "locationSearchType": locationSearchType, "dateTime": dateTime, "dateSearchType": dateSearchType, "temporalEventTriggerTypes": temporalEventTriggerTypes, "taskPriority": taskPriority, "notebookItemIdentifier": notebookItemIdentifier]) }
  public convenience init(title: INSpeakableString?, content: String?, itemType: INNotebookItemType, status: INTaskStatus, location: CLPlacemark?, locationSearchType: INLocationSearchType, dateTime: INDateComponentsRange?, dateSearchType: INDateSearchType, notebookItemIdentifier: String?) { self.init(); with(["title": title, "content": content, "itemType": itemType, "status": status, "location": location, "locationSearchType": locationSearchType, "dateTime": dateTime, "dateSearchType": dateSearchType, "notebookItemIdentifier": notebookItemIdentifier]) }
  public convenience init(title: INSpeakableString?, content: String?, itemType: INNotebookItemType, status: INTaskStatus, location: CLPlacemark?, locationSearchType: INLocationSearchType, dateTime: INDateComponentsRange?, dateSearchType: INDateSearchType) { self.init(); with(["title": title, "content": content, "itemType": itemType, "status": status, "location": location, "locationSearchType": locationSearchType, "dateTime": dateTime, "dateSearchType": dateSearchType]) }
}
public protocol INSearchForNotebookItemsIntentHandling: NSObjectProtocol { func resolveItemType(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INNotebookItemTypeResolutionResult) -> Void); func resolveItemType(for intent: INSearchForNotebookItemsIntent) async -> INNotebookItemTypeResolutionResult; func resolveTitle(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveTitle(for intent: INSearchForNotebookItemsIntent) async -> INSpeakableStringResolutionResult; func resolveContent(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveContent(for intent: INSearchForNotebookItemsIntent) async -> INStringResolutionResult; func resolveStatus(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INTaskStatusResolutionResult) -> Void); func resolveStatus(for intent: INSearchForNotebookItemsIntent) async -> INTaskStatusResolutionResult; func resolveDateSearchType(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INDateSearchTypeResolutionResult) -> Void); func resolveDateSearchType(for intent: INSearchForNotebookItemsIntent) async -> INDateSearchTypeResolutionResult; func resolveDateTime(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDateTime(for intent: INSearchForNotebookItemsIntent) async -> INDateComponentsRangeResolutionResult; func resolveLocation(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolveLocation(for intent: INSearchForNotebookItemsIntent) async -> INPlacemarkResolutionResult; func resolveLocationSearchType(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INLocationSearchTypeResolutionResult) -> Void); func resolveLocationSearchType(for intent: INSearchForNotebookItemsIntent) async -> INLocationSearchTypeResolutionResult; func resolveTaskPriority(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INTaskPriorityResolutionResult) -> Void); func resolveTaskPriority(for intent: INSearchForNotebookItemsIntent) async -> INTaskPriorityResolutionResult; func resolveTemporalEventTriggerTypes(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INTemporalEventTriggerTypeOptionsResolutionResult) -> Void); func resolveTemporalEventTriggerTypes(for intent: INSearchForNotebookItemsIntent) async -> INTemporalEventTriggerTypeOptionsResolutionResult; func confirm(intent: INSearchForNotebookItemsIntent, completion: @escaping (INSearchForNotebookItemsIntentResponse) -> Void); func confirm(intent: INSearchForNotebookItemsIntent) async -> INSearchForNotebookItemsIntentResponse; func handle(intent: INSearchForNotebookItemsIntent, completion: @escaping (INSearchForNotebookItemsIntentResponse) -> Void); func handle(intent: INSearchForNotebookItemsIntent) async -> INSearchForNotebookItemsIntentResponse }
extension INSearchForNotebookItemsIntentHandling {
  public func resolveItemType(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INNotebookItemTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INNotebookItemTypeResolutionResult = await all.value.0.resolveItemType(for: all.value.1); done.value(answer) } }
  public func resolveItemType(for intent: INSearchForNotebookItemsIntent) async -> INNotebookItemTypeResolutionResult { INNotebookItemTypeResolutionResult.notRequired() }
  public func resolveTitle(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveTitle(for: all.value.1); done.value(answer) } }
  public func resolveTitle(for intent: INSearchForNotebookItemsIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveContent(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveContent(for: all.value.1); done.value(answer) } }
  public func resolveContent(for intent: INSearchForNotebookItemsIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolveStatus(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INTaskStatusResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTaskStatusResolutionResult = await all.value.0.resolveStatus(for: all.value.1); done.value(answer) } }
  public func resolveStatus(for intent: INSearchForNotebookItemsIntent) async -> INTaskStatusResolutionResult { INTaskStatusResolutionResult.notRequired() }
  public func resolveDateSearchType(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INDateSearchTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateSearchTypeResolutionResult = await all.value.0.resolveDateSearchType(for: all.value.1); done.value(answer) } }
  public func resolveDateSearchType(for intent: INSearchForNotebookItemsIntent) async -> INDateSearchTypeResolutionResult { INDateSearchTypeResolutionResult.notRequired() }
  public func resolveDateTime(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDateTime(for: all.value.1); done.value(answer) } }
  public func resolveDateTime(for intent: INSearchForNotebookItemsIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveLocation(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolveLocation(for: all.value.1); done.value(answer) } }
  public func resolveLocation(for intent: INSearchForNotebookItemsIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func resolveLocationSearchType(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INLocationSearchTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INLocationSearchTypeResolutionResult = await all.value.0.resolveLocationSearchType(for: all.value.1); done.value(answer) } }
  public func resolveLocationSearchType(for intent: INSearchForNotebookItemsIntent) async -> INLocationSearchTypeResolutionResult { INLocationSearchTypeResolutionResult.notRequired() }
  public func resolveTaskPriority(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INTaskPriorityResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTaskPriorityResolutionResult = await all.value.0.resolveTaskPriority(for: all.value.1); done.value(answer) } }
  public func resolveTaskPriority(for intent: INSearchForNotebookItemsIntent) async -> INTaskPriorityResolutionResult { INTaskPriorityResolutionResult.notRequired() }
  public func resolveTemporalEventTriggerTypes(for intent: INSearchForNotebookItemsIntent, with completion: @escaping (INTemporalEventTriggerTypeOptionsResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTemporalEventTriggerTypeOptionsResolutionResult = await all.value.0.resolveTemporalEventTriggerTypes(for: all.value.1); done.value(answer) } }
  public func resolveTemporalEventTriggerTypes(for intent: INSearchForNotebookItemsIntent) async -> INTemporalEventTriggerTypeOptionsResolutionResult { INTemporalEventTriggerTypeOptionsResolutionResult.notRequired() }
  public func confirm(intent: INSearchForNotebookItemsIntent, completion: @escaping (INSearchForNotebookItemsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForNotebookItemsIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchForNotebookItemsIntent) async -> INSearchForNotebookItemsIntentResponse { INSearchForNotebookItemsIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchForNotebookItemsIntent, completion: @escaping (INSearchForNotebookItemsIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForNotebookItemsIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchForNotebookItemsIntent) async -> INSearchForNotebookItemsIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchForNotebookItemsIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchForNotebookItemsIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var notes: [INNote]? { get { value("notes") } set { set(newValue, "notes") } }
  open var taskLists: [INTaskList]? { get { value("taskLists") } set { set(newValue, "taskLists") } }
  open var tasks: [INTask]? { get { value("tasks") } set { set(newValue, "tasks") } }
  open var sortType: INSortType { get { value("sortType") ?? .unknown } set { set(newValue, "sortType") } }
  public convenience init(code: INSearchForNotebookItemsIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchForNotebookItemsIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSearchForPhotosIntent: INIntent, @unchecked Sendable {
  open var peopleInPhoto: [INPerson]? { get { value("peopleInPhoto") } set { set(newValue, "peopleInPhoto") } }
  open var peopleInPhotoOperator: INConditionalOperator { get { value("peopleInPhotoOperator") ?? .all } set { set(newValue, "peopleInPhotoOperator") } }
  open var searchTerms: [String]? { get { value("searchTerms") } set { set(newValue, "searchTerms") } }
  open var searchTermsOperator: INConditionalOperator { get { value("searchTermsOperator") ?? .all } set { set(newValue, "searchTermsOperator") } }
  open var dateCreated: INDateComponentsRange? { get { value("dateCreated") } set { set(newValue, "dateCreated") } }
  open var locationCreated: CLPlacemark? { get { value("locationCreated") } set { set(newValue, "locationCreated") } }
  open var albumName: String? { get { value("albumName") } set { set(newValue, "albumName") } }
  open var includedAttributes: INPhotoAttributeOptions { get { value("includedAttributes") ?? [] } set { set(newValue, "includedAttributes") } }
  open var excludedAttributes: INPhotoAttributeOptions { get { value("excludedAttributes") ?? [] } set { set(newValue, "excludedAttributes") } }
  public convenience init(dateCreated: INDateComponentsRange?, locationCreated: CLPlacemark?, albumName: String?, searchTerms: [String]?, includedAttributes: INPhotoAttributeOptions, excludedAttributes: INPhotoAttributeOptions, peopleInPhoto: [INPerson]?) { self.init(); with(["dateCreated": dateCreated, "locationCreated": locationCreated, "albumName": albumName, "searchTerms": searchTerms, "includedAttributes": includedAttributes, "excludedAttributes": excludedAttributes, "peopleInPhoto": peopleInPhoto]) }
}
public protocol INSearchForPhotosIntentHandling: NSObjectProtocol { func resolveDateCreated(for intent: INSearchForPhotosIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDateCreated(for intent: INSearchForPhotosIntent) async -> INDateComponentsRangeResolutionResult; func resolveLocationCreated(for intent: INSearchForPhotosIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolveLocationCreated(for intent: INSearchForPhotosIntent) async -> INPlacemarkResolutionResult; func resolvePeopleInPhoto(for intent: INSearchForPhotosIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolvePeopleInPhoto(for intent: INSearchForPhotosIntent) async -> [INPersonResolutionResult]; func resolveAlbumName(for intent: INSearchForPhotosIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveAlbumName(for intent: INSearchForPhotosIntent) async -> INStringResolutionResult; func resolveSearchTerms(for intent: INSearchForPhotosIntent, with completion: @escaping ([INStringResolutionResult]) -> Void); func resolveSearchTerms(for intent: INSearchForPhotosIntent) async -> [INStringResolutionResult]; func confirm(intent: INSearchForPhotosIntent, completion: @escaping (INSearchForPhotosIntentResponse) -> Void); func confirm(intent: INSearchForPhotosIntent) async -> INSearchForPhotosIntentResponse; func handle(intent: INSearchForPhotosIntent, completion: @escaping (INSearchForPhotosIntentResponse) -> Void); func handle(intent: INSearchForPhotosIntent) async -> INSearchForPhotosIntentResponse }
extension INSearchForPhotosIntentHandling {
  public func resolveDateCreated(for intent: INSearchForPhotosIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDateCreated(for: all.value.1); done.value(answer) } }
  public func resolveDateCreated(for intent: INSearchForPhotosIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveLocationCreated(for intent: INSearchForPhotosIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolveLocationCreated(for: all.value.1); done.value(answer) } }
  public func resolveLocationCreated(for intent: INSearchForPhotosIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func resolvePeopleInPhoto(for intent: INSearchForPhotosIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolvePeopleInPhoto(for: all.value.1); done.value(answer) } }
  public func resolvePeopleInPhoto(for intent: INSearchForPhotosIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func resolveAlbumName(for intent: INSearchForPhotosIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveAlbumName(for: all.value.1); done.value(answer) } }
  public func resolveAlbumName(for intent: INSearchForPhotosIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolveSearchTerms(for intent: INSearchForPhotosIntent, with completion: @escaping ([INStringResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INStringResolutionResult] = await all.value.0.resolveSearchTerms(for: all.value.1); done.value(answer) } }
  public func resolveSearchTerms(for intent: INSearchForPhotosIntent) async -> [INStringResolutionResult] { ([INStringResolutionResult.notRequired()]) }
  public func confirm(intent: INSearchForPhotosIntent, completion: @escaping (INSearchForPhotosIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForPhotosIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSearchForPhotosIntent) async -> INSearchForPhotosIntentResponse { INSearchForPhotosIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSearchForPhotosIntent, completion: @escaping (INSearchForPhotosIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSearchForPhotosIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSearchForPhotosIntent) async -> INSearchForPhotosIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSearchForPhotosIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSearchForPhotosIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var searchResultsCount: Int? { get { value("searchResultsCount") } set { set(newValue, "searchResultsCount") } }
  public convenience init(code: INSearchForPhotosIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSearchForPhotosIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, failure, failureRequiringAppLaunch, failureAppConfigurationRequired }
open class INSeat: _INRecord, @unchecked Sendable {
  open var seatSection: String? { get { value("seatSection") } set { set(newValue, "seatSection") } }
  open var seatRow: String? { get { value("seatRow") } set { set(newValue, "seatRow") } }
  open var seatNumber: String? { get { value("seatNumber") } set { set(newValue, "seatNumber") } }
  open var seatingType: String? { get { value("seatingType") } set { set(newValue, "seatingType") } }
  public convenience init(seatSection: String?, seatRow: String?, seatNumber: String?, seatingType: String?) { self.init(); with(["seatSection": seatSection, "seatRow": seatRow, "seatNumber": seatNumber, "seatingType": seatingType]) }
}
open class INSendMessageAttachment: _INRecord, @unchecked Sendable {
  open var audioMessageFile: INFile? { get { value("audioMessageFile") } set { set(newValue, "audioMessageFile") } }
  public convenience init(audioMessageFile: INFile) { self.init(); with(["audioMessageFile": audioMessageFile]) }
}
open class INSendMessageIntent: INIntent, @unchecked Sendable {
  open var recipients: [INPerson]? { get { value("recipients") } set { set(newValue, "recipients") } }
  open var outgoingMessageType: INOutgoingMessageType { get { value("outgoingMessageType") ?? .unknown } set { set(newValue, "outgoingMessageType") } }
  open var conversationIdentifier: String? { get { value("conversationIdentifier") } set { set(newValue, "conversationIdentifier") } }
  open var speakableGroupName: INSpeakableString? { get { value("speakableGroupName") } set { set(newValue, "speakableGroupName") } }
  open var content: String? { get { value("content") } set { set(newValue, "content") } }
  open var serviceName: String? { get { value("serviceName") } set { set(newValue, "serviceName") } }
  open var sender: INPerson? { get { value("sender") } set { set(newValue, "sender") } }
  open var attachments: [INSendMessageAttachment]? { get { value("attachments") } set { set(newValue, "attachments") } }
  open var groupName: String? { get { value("groupName") } set { set(newValue, "groupName") } }
  public convenience init(recipients: [INPerson]?, outgoingMessageType: INOutgoingMessageType, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?, attachments: [INSendMessageAttachment]?) { self.init(); with(["recipients": recipients, "outgoingMessageType": outgoingMessageType, "content": content, "speakableGroupName": speakableGroupName, "conversationIdentifier": conversationIdentifier, "serviceName": serviceName, "sender": sender, "attachments": attachments]) }
  public convenience init(recipients: [INPerson]?, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?) { self.init(); with(["recipients": recipients, "content": content, "speakableGroupName": speakableGroupName, "conversationIdentifier": conversationIdentifier, "serviceName": serviceName, "sender": sender]) }
  public convenience init(recipients: [INPerson]?, content: String?, groupName: String?, serviceName: String?, sender: INPerson?) { self.init(); with(["recipients": recipients, "content": content, "groupName": groupName, "serviceName": serviceName, "sender": sender]) }
  public convenience init(recipients: [INPerson]?, outgoingMessageType: INOutgoingMessageType, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?) { self.init(); with(["recipients": recipients, "outgoingMessageType": outgoingMessageType, "content": content, "speakableGroupName": speakableGroupName, "conversationIdentifier": conversationIdentifier, "serviceName": serviceName, "sender": sender]) }
}
open class INSendMessageIntentDonationMetadata: INIntentDonationMetadata, @unchecked Sendable {
  open var isReplyToCurrentUser: Bool { get { value("isReplyToCurrentUser") ?? false } set { set(newValue, "isReplyToCurrentUser") } }
  open var mentionsCurrentUser: Bool { get { value("mentionsCurrentUser") ?? false } set { set(newValue, "mentionsCurrentUser") } }
  open var notifyRecipientAnyway: Bool { get { value("notifyRecipientAnyway") ?? false } set { set(newValue, "notifyRecipientAnyway") } }
  open var recipientCount: Int { get { value("recipientCount") ?? 0 } set { set(newValue, "recipientCount") } }
}
public protocol INSendMessageIntentHandling: NSObjectProtocol { func resolveRecipients(for intent: INSendMessageIntent, with completion: @escaping ([INSendMessageRecipientResolutionResult]) -> Void); func resolveRecipients(for intent: INSendMessageIntent) async -> [INSendMessageRecipientResolutionResult]; func resolveOutgoingMessageType(for intent: INSendMessageIntent, with completion: @escaping (INOutgoingMessageTypeResolutionResult) -> Void); func resolveOutgoingMessageType(for intent: INSendMessageIntent) async -> INOutgoingMessageTypeResolutionResult; func resolveContent(for intent: INSendMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveContent(for intent: INSendMessageIntent) async -> INStringResolutionResult; func resolveSpeakableGroupName(for intent: INSendMessageIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveSpeakableGroupName(for intent: INSendMessageIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void); func confirm(intent: INSendMessageIntent) async -> INSendMessageIntentResponse; func handle(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void); func handle(intent: INSendMessageIntent) async -> INSendMessageIntentResponse; func resolveRecipients(for intent: INSendMessageIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolveRecipients(for intent: INSendMessageIntent) async -> [INPersonResolutionResult]; func resolveGroupName(for intent: INSendMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveGroupName(for intent: INSendMessageIntent) async -> INStringResolutionResult }
extension INSendMessageIntentHandling {
  public func resolveRecipients(for intent: INSendMessageIntent, with completion: @escaping ([INSendMessageRecipientResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INSendMessageRecipientResolutionResult] = await all.value.0.resolveRecipients(for: all.value.1); done.value(answer) } }
  public func resolveRecipients(for intent: INSendMessageIntent) async -> [INSendMessageRecipientResolutionResult] { ([INSendMessageRecipientResolutionResult.notRequired()]) }
  public func resolveOutgoingMessageType(for intent: INSendMessageIntent, with completion: @escaping (INOutgoingMessageTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INOutgoingMessageTypeResolutionResult = await all.value.0.resolveOutgoingMessageType(for: all.value.1); done.value(answer) } }
  public func resolveOutgoingMessageType(for intent: INSendMessageIntent) async -> INOutgoingMessageTypeResolutionResult { INOutgoingMessageTypeResolutionResult.notRequired() }
  public func resolveContent(for intent: INSendMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveContent(for: all.value.1); done.value(answer) } }
  public func resolveContent(for intent: INSendMessageIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolveSpeakableGroupName(for intent: INSendMessageIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveSpeakableGroupName(for: all.value.1); done.value(answer) } }
  public func resolveSpeakableGroupName(for intent: INSendMessageIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSendMessageIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSendMessageIntent) async -> INSendMessageIntentResponse { INSendMessageIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSendMessageIntent, completion: @escaping (INSendMessageIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSendMessageIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSendMessageIntent) async -> INSendMessageIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
  public func resolveRecipients(for intent: INSendMessageIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolveRecipients(for: all.value.1); done.value(answer) } }
  public func resolveRecipients(for intent: INSendMessageIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func resolveGroupName(for intent: INSendMessageIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveGroupName(for: all.value.1); done.value(answer) } }
  public func resolveGroupName(for intent: INSendMessageIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
}
open class INSendMessageIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSendMessageIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var sentMessage: INMessage? { get { value("sentMessage") } set { set(newValue, "sentMessage") } }
  open var sentMessages: [INMessage]? { get { value("sentMessages") } set { set(newValue, "sentMessages") } }
  public convenience init(code: INSendMessageIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSendMessageIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureMessageServiceNotAvailable, failureRequiringInAppAuthentication }
open class INSendMessageRecipientResolutionResult: INPersonResolutionResult, @unchecked Sendable {
  open class func unsupported(forReason reason: INSendMessageRecipientUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
  public convenience init(personResolutionResult result: INPersonResolutionResult) { self.init(result) }
}
public enum INSendMessageRecipientUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case noAccount, offline, messagingServiceNotEnabledForRecipient, noHandleForLabel, noValidHandle, requestedHandleInvalid, requiringInAppAuthentication }
open class INSendPaymentCurrencyAmountResolutionResult: INCurrencyAmountResolutionResult, @unchecked Sendable {
  open class func unsupported(forReason reason: INSendPaymentCurrencyAmountUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
  public convenience init(currencyAmountResolutionResult result: INCurrencyAmountResolutionResult) { self.init(result) }
}
public enum INSendPaymentCurrencyAmountUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case paymentsAmountBelowMinimum, paymentsAmountAboveMaximum, paymentsCurrencyUnsupported }
open class INSendPaymentIntent: INIntent, @unchecked Sendable {
  open var payee: INPerson? { get { value("payee") } set { set(newValue, "payee") } }
  open var currencyAmount: INCurrencyAmount? { get { value("currencyAmount") } set { set(newValue, "currencyAmount") } }
  open var note: String? { get { value("note") } set { set(newValue, "note") } }
  public convenience init(payee: INPerson?, currencyAmount: INCurrencyAmount?, note: String?) { self.init(); with(["payee": payee, "currencyAmount": currencyAmount, "note": note]) }
}
public protocol INSendPaymentIntentHandling: NSObjectProtocol { func resolvePayee(for intent: INSendPaymentIntent, with completion: @escaping (INSendPaymentPayeeResolutionResult) -> Void); func resolvePayee(for intent: INSendPaymentIntent) async -> INSendPaymentPayeeResolutionResult; func resolveCurrencyAmount(for intent: INSendPaymentIntent, with completion: @escaping (INSendPaymentCurrencyAmountResolutionResult) -> Void); func resolveCurrencyAmount(for intent: INSendPaymentIntent) async -> INSendPaymentCurrencyAmountResolutionResult; func resolveNote(for intent: INSendPaymentIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveNote(for intent: INSendPaymentIntent) async -> INStringResolutionResult; func resolvePayee(for intent: INSendPaymentIntent, with completion: @escaping (INPersonResolutionResult) -> Void); func resolveCurrencyAmount(for intent: INSendPaymentIntent, with completion: @escaping (INCurrencyAmountResolutionResult) -> Void); func confirm(intent: INSendPaymentIntent, completion: @escaping (INSendPaymentIntentResponse) -> Void); func confirm(intent: INSendPaymentIntent) async -> INSendPaymentIntentResponse; func handle(intent: INSendPaymentIntent, completion: @escaping (INSendPaymentIntentResponse) -> Void); func handle(intent: INSendPaymentIntent) async -> INSendPaymentIntentResponse }
extension INSendPaymentIntentHandling {
  public func resolvePayee(for intent: INSendPaymentIntent, with completion: @escaping (INSendPaymentPayeeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSendPaymentPayeeResolutionResult = await all.value.0.resolvePayee(for: all.value.1); done.value(answer) } }
  public func resolvePayee(for intent: INSendPaymentIntent) async -> INSendPaymentPayeeResolutionResult { INSendPaymentPayeeResolutionResult.notRequired() }
  public func resolveCurrencyAmount(for intent: INSendPaymentIntent, with completion: @escaping (INSendPaymentCurrencyAmountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSendPaymentCurrencyAmountResolutionResult = await all.value.0.resolveCurrencyAmount(for: all.value.1); done.value(answer) } }
  public func resolveCurrencyAmount(for intent: INSendPaymentIntent) async -> INSendPaymentCurrencyAmountResolutionResult { INSendPaymentCurrencyAmountResolutionResult.notRequired() }
  public func resolveNote(for intent: INSendPaymentIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveNote(for: all.value.1); done.value(answer) } }
  public func resolveNote(for intent: INSendPaymentIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolvePayee(for intent: INSendPaymentIntent, with completion: @escaping (INPersonResolutionResult) -> Void) { completion(INPersonResolutionResult.notRequired()) }
  public func resolveCurrencyAmount(for intent: INSendPaymentIntent, with completion: @escaping (INCurrencyAmountResolutionResult) -> Void) { completion(INCurrencyAmountResolutionResult.notRequired()) }
  public func confirm(intent: INSendPaymentIntent, completion: @escaping (INSendPaymentIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSendPaymentIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSendPaymentIntent) async -> INSendPaymentIntentResponse { INSendPaymentIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSendPaymentIntent, completion: @escaping (INSendPaymentIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSendPaymentIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSendPaymentIntent) async -> INSendPaymentIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSendPaymentIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSendPaymentIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var paymentRecord: INPaymentRecord? { get { value("paymentRecord") } set { set(newValue, "paymentRecord") } }
  public convenience init(code: INSendPaymentIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSendPaymentIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureCredentialsUnverified, failurePaymentsAmountBelowMinimum, failurePaymentsAmountAboveMaximum, failurePaymentsCurrencyUnsupported, failureInsufficientFunds, failureNoBankAccount, failureNotEligible, failureTermsAndConditionsAcceptanceRequired }
open class INSendPaymentPayeeResolutionResult: INPersonResolutionResult, @unchecked Sendable {
  open class func unsupported(forReason reason: INSendPaymentPayeeUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
  public convenience init(personResolutionResult result: INPersonResolutionResult) { self.init(result) }
}
public enum INSendPaymentPayeeUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case credentialsUnverified, insufficientFunds, noAccount, noValidHandle }
open class INSendRideFeedbackIntent: INIntent, @unchecked Sendable {
  open var rideIdentifier: String { get { value("rideIdentifier") ?? "" } set { set(newValue, "rideIdentifier") } }
  open var rating: NSNumber? { get { value("rating") } set { set(newValue, "rating") } }
  open var tip: INCurrencyAmount? { get { value("tip") } set { set(newValue, "tip") } }
  public convenience init(rideIdentifier: String) { self.init(); with(["rideIdentifier": rideIdentifier]) }
}
public protocol INSendRideFeedbackIntentHandling: NSObjectProtocol { func confirm(sendRideFeedback: INSendRideFeedbackIntent, completion: @escaping (INSendRideFeedbackIntentResponse) -> Void); func confirm(sendRideFeedback: INSendRideFeedbackIntent) async -> INSendRideFeedbackIntentResponse; func handle(sendRideFeedback: INSendRideFeedbackIntent, completion: @escaping (INSendRideFeedbackIntentResponse) -> Void); func handle(sendRideFeedback: INSendRideFeedbackIntent) async -> INSendRideFeedbackIntentResponse }
extension INSendRideFeedbackIntentHandling {
  public func confirm(sendRideFeedback: INSendRideFeedbackIntent, completion: @escaping (INSendRideFeedbackIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, sendRideFeedback)); Task { let answer: INSendRideFeedbackIntentResponse = await all.value.0.confirm(sendRideFeedback: all.value.1); done.value(answer) } }
  public func confirm(sendRideFeedback: INSendRideFeedbackIntent) async -> INSendRideFeedbackIntentResponse { INSendRideFeedbackIntentResponse(code: .ready, userActivity: nil) }
  public func handle(sendRideFeedback: INSendRideFeedbackIntent, completion: @escaping (INSendRideFeedbackIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, sendRideFeedback)); Task { let answer: INSendRideFeedbackIntentResponse = await all.value.0.handle(sendRideFeedback: all.value.1); done.value(answer) } }
  public func handle(sendRideFeedback: INSendRideFeedbackIntent) async -> INSendRideFeedbackIntentResponse { await withCheckedContinuation { done in handle(sendRideFeedback: sendRideFeedback, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSendRideFeedbackIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSendRideFeedbackIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSendRideFeedbackIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSendRideFeedbackIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, success, failure }
open class INSetAudioSourceInCarIntent: INIntent, @unchecked Sendable {
  open var audioSource: INCarAudioSource { get { value("audioSource") ?? .sourceUnknown } set { set(newValue, "audioSource") } }
  open var relativeAudioSourceReference: INRelativeReference { get { value("relativeAudioSourceReference") ?? .unknown } set { set(newValue, "relativeAudioSourceReference") } }
  public convenience init(audioSource: INCarAudioSource, relativeAudioSourceReference: INRelativeReference) { self.init(); with(["audioSource": audioSource, "relativeAudioSourceReference": relativeAudioSourceReference]) }
}
public protocol INSetAudioSourceInCarIntentHandling: NSObjectProtocol { func resolveAudioSource(for intent: INSetAudioSourceInCarIntent, with completion: @escaping (INCarAudioSourceResolutionResult) -> Void); func resolveAudioSource(for intent: INSetAudioSourceInCarIntent) async -> INCarAudioSourceResolutionResult; func resolveRelativeAudioSourceReference(for intent: INSetAudioSourceInCarIntent, with completion: @escaping (INRelativeReferenceResolutionResult) -> Void); func resolveRelativeAudioSourceReference(for intent: INSetAudioSourceInCarIntent) async -> INRelativeReferenceResolutionResult; func confirm(intent: INSetAudioSourceInCarIntent, completion: @escaping (INSetAudioSourceInCarIntentResponse) -> Void); func confirm(intent: INSetAudioSourceInCarIntent) async -> INSetAudioSourceInCarIntentResponse; func handle(intent: INSetAudioSourceInCarIntent, completion: @escaping (INSetAudioSourceInCarIntentResponse) -> Void); func handle(intent: INSetAudioSourceInCarIntent) async -> INSetAudioSourceInCarIntentResponse }
extension INSetAudioSourceInCarIntentHandling {
  public func resolveAudioSource(for intent: INSetAudioSourceInCarIntent, with completion: @escaping (INCarAudioSourceResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCarAudioSourceResolutionResult = await all.value.0.resolveAudioSource(for: all.value.1); done.value(answer) } }
  public func resolveAudioSource(for intent: INSetAudioSourceInCarIntent) async -> INCarAudioSourceResolutionResult { INCarAudioSourceResolutionResult.notRequired() }
  public func resolveRelativeAudioSourceReference(for intent: INSetAudioSourceInCarIntent, with completion: @escaping (INRelativeReferenceResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRelativeReferenceResolutionResult = await all.value.0.resolveRelativeAudioSourceReference(for: all.value.1); done.value(answer) } }
  public func resolveRelativeAudioSourceReference(for intent: INSetAudioSourceInCarIntent) async -> INRelativeReferenceResolutionResult { INRelativeReferenceResolutionResult.notRequired() }
  public func confirm(intent: INSetAudioSourceInCarIntent, completion: @escaping (INSetAudioSourceInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetAudioSourceInCarIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetAudioSourceInCarIntent) async -> INSetAudioSourceInCarIntentResponse { INSetAudioSourceInCarIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetAudioSourceInCarIntent, completion: @escaping (INSetAudioSourceInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetAudioSourceInCarIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetAudioSourceInCarIntent) async -> INSetAudioSourceInCarIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetAudioSourceInCarIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetAudioSourceInCarIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetAudioSourceInCarIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetAudioSourceInCarIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSetCarLockStatusIntent: INIntent, @unchecked Sendable {
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  open var locked: Bool? { get { value("locked") } set { set(newValue, "locked") } }
  public convenience init(locked: Bool?, carName: INSpeakableString?) { self.init(); with(["locked": locked, "carName": carName]) }
}
public protocol INSetCarLockStatusIntentHandling: NSObjectProtocol { func resolveCarName(for intent: INSetCarLockStatusIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INSetCarLockStatusIntent) async -> INSpeakableStringResolutionResult; func resolveLocked(for intent: INSetCarLockStatusIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveLocked(for intent: INSetCarLockStatusIntent) async -> INBooleanResolutionResult; func confirm(intent: INSetCarLockStatusIntent, completion: @escaping (INSetCarLockStatusIntentResponse) -> Void); func confirm(intent: INSetCarLockStatusIntent) async -> INSetCarLockStatusIntentResponse; func handle(intent: INSetCarLockStatusIntent, completion: @escaping (INSetCarLockStatusIntentResponse) -> Void); func handle(intent: INSetCarLockStatusIntent) async -> INSetCarLockStatusIntentResponse }
extension INSetCarLockStatusIntentHandling {
  public func resolveCarName(for intent: INSetCarLockStatusIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INSetCarLockStatusIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveLocked(for intent: INSetCarLockStatusIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveLocked(for: all.value.1); done.value(answer) } }
  public func resolveLocked(for intent: INSetCarLockStatusIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func confirm(intent: INSetCarLockStatusIntent, completion: @escaping (INSetCarLockStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetCarLockStatusIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetCarLockStatusIntent) async -> INSetCarLockStatusIntentResponse { INSetCarLockStatusIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetCarLockStatusIntent, completion: @escaping (INSetCarLockStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetCarLockStatusIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetCarLockStatusIntent) async -> INSetCarLockStatusIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetCarLockStatusIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetCarLockStatusIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetCarLockStatusIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetCarLockStatusIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureRequiringAppLaunch, inProgress, ready, success }
open class INSetClimateSettingsInCarIntent: INIntent, @unchecked Sendable {
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  open var enableClimateControl: Bool? { get { value("enableClimateControl") } set { set(newValue, "enableClimateControl") } }
  open var enableAutoMode: Bool? { get { value("enableAutoMode") } set { set(newValue, "enableAutoMode") } }
  open var airCirculationMode: INCarAirCirculationMode { get { value("airCirculationMode") ?? .unknown } set { set(newValue, "airCirculationMode") } }
  open var temperature: Measurement<UnitTemperature>? { get { value("temperature") } set { set(newValue, "temperature") } }
  open var relativeTemperatureSetting: INRelativeSetting { get { value("relativeTemperatureSetting") ?? .unknown } set { set(newValue, "relativeTemperatureSetting") } }
  open var climateZone: INCarSeat { get { value("climateZone") ?? .unknown } set { set(newValue, "climateZone") } }
  open var enableFan: Bool? { get { value("enableFan") } set { set(newValue, "enableFan") } }
  open var fanSpeedIndex: Int? { get { value("fanSpeedIndex") } set { set(newValue, "fanSpeedIndex") } }
  open var fanSpeedPercentage: Double? { get { value("fanSpeedPercentage") } set { set(newValue, "fanSpeedPercentage") } }
  open var relativeFanSpeedSetting: INRelativeSetting { get { value("relativeFanSpeedSetting") ?? .unknown } set { set(newValue, "relativeFanSpeedSetting") } }
  open var enableAirConditioner: Bool? { get { value("enableAirConditioner") } set { set(newValue, "enableAirConditioner") } }
  public convenience init(enableFan: Bool?, enableAirConditioner: Bool?, enableClimateControl: Bool?, enableAutoMode: Bool?, airCirculationMode: INCarAirCirculationMode, fanSpeedIndex: Int?, fanSpeedPercentage: Double?, relativeFanSpeedSetting: INRelativeSetting, temperature: Measurement<UnitTemperature>?, relativeTemperatureSetting: INRelativeSetting, climateZone: INCarSeat, carName: INSpeakableString?) { self.init(); with(["enableFan": enableFan, "enableAirConditioner": enableAirConditioner, "enableClimateControl": enableClimateControl, "enableAutoMode": enableAutoMode, "airCirculationMode": airCirculationMode, "fanSpeedIndex": fanSpeedIndex, "fanSpeedPercentage": fanSpeedPercentage, "relativeFanSpeedSetting": relativeFanSpeedSetting, "temperature": temperature, "relativeTemperatureSetting": relativeTemperatureSetting, "climateZone": climateZone, "carName": carName]) }
}
public protocol INSetClimateSettingsInCarIntentHandling: NSObjectProtocol { func resolveEnableFan(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableFan(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveEnableAirConditioner(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableAirConditioner(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveEnableClimateControl(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableClimateControl(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveEnableAutoMode(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableAutoMode(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveAirCirculationMode(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INCarAirCirculationModeResolutionResult) -> Void); func resolveAirCirculationMode(for intent: INSetClimateSettingsInCarIntent) async -> INCarAirCirculationModeResolutionResult; func resolveFanSpeedIndex(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void); func resolveFanSpeedIndex(for intent: INSetClimateSettingsInCarIntent) async -> INIntegerResolutionResult; func resolveFanSpeedPercentage(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INDoubleResolutionResult) -> Void); func resolveFanSpeedPercentage(for intent: INSetClimateSettingsInCarIntent) async -> INDoubleResolutionResult; func resolveRelativeFanSpeedSetting(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INRelativeSettingResolutionResult) -> Void); func resolveRelativeFanSpeedSetting(for intent: INSetClimateSettingsInCarIntent) async -> INRelativeSettingResolutionResult; func resolveTemperature(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INTemperatureResolutionResult) -> Void); func resolveTemperature(for intent: INSetClimateSettingsInCarIntent) async -> INTemperatureResolutionResult; func resolveRelativeTemperatureSetting(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INRelativeSettingResolutionResult) -> Void); func resolveRelativeTemperatureSetting(for intent: INSetClimateSettingsInCarIntent) async -> INRelativeSettingResolutionResult; func resolveClimateZone(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INCarSeatResolutionResult) -> Void); func resolveClimateZone(for intent: INSetClimateSettingsInCarIntent) async -> INCarSeatResolutionResult; func resolveCarName(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INSetClimateSettingsInCarIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INSetClimateSettingsInCarIntent, completion: @escaping (INSetClimateSettingsInCarIntentResponse) -> Void); func confirm(intent: INSetClimateSettingsInCarIntent) async -> INSetClimateSettingsInCarIntentResponse; func handle(intent: INSetClimateSettingsInCarIntent, completion: @escaping (INSetClimateSettingsInCarIntentResponse) -> Void); func handle(intent: INSetClimateSettingsInCarIntent) async -> INSetClimateSettingsInCarIntentResponse }
extension INSetClimateSettingsInCarIntentHandling {
  public func resolveEnableFan(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableFan(for: all.value.1); done.value(answer) } }
  public func resolveEnableFan(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveEnableAirConditioner(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableAirConditioner(for: all.value.1); done.value(answer) } }
  public func resolveEnableAirConditioner(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveEnableClimateControl(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableClimateControl(for: all.value.1); done.value(answer) } }
  public func resolveEnableClimateControl(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveEnableAutoMode(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableAutoMode(for: all.value.1); done.value(answer) } }
  public func resolveEnableAutoMode(for intent: INSetClimateSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveAirCirculationMode(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INCarAirCirculationModeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCarAirCirculationModeResolutionResult = await all.value.0.resolveAirCirculationMode(for: all.value.1); done.value(answer) } }
  public func resolveAirCirculationMode(for intent: INSetClimateSettingsInCarIntent) async -> INCarAirCirculationModeResolutionResult { INCarAirCirculationModeResolutionResult.notRequired() }
  public func resolveFanSpeedIndex(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolveFanSpeedIndex(for: all.value.1); done.value(answer) } }
  public func resolveFanSpeedIndex(for intent: INSetClimateSettingsInCarIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func resolveFanSpeedPercentage(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INDoubleResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDoubleResolutionResult = await all.value.0.resolveFanSpeedPercentage(for: all.value.1); done.value(answer) } }
  public func resolveFanSpeedPercentage(for intent: INSetClimateSettingsInCarIntent) async -> INDoubleResolutionResult { INDoubleResolutionResult.notRequired() }
  public func resolveRelativeFanSpeedSetting(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INRelativeSettingResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRelativeSettingResolutionResult = await all.value.0.resolveRelativeFanSpeedSetting(for: all.value.1); done.value(answer) } }
  public func resolveRelativeFanSpeedSetting(for intent: INSetClimateSettingsInCarIntent) async -> INRelativeSettingResolutionResult { INRelativeSettingResolutionResult.notRequired() }
  public func resolveTemperature(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INTemperatureResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTemperatureResolutionResult = await all.value.0.resolveTemperature(for: all.value.1); done.value(answer) } }
  public func resolveTemperature(for intent: INSetClimateSettingsInCarIntent) async -> INTemperatureResolutionResult { INTemperatureResolutionResult.notRequired() }
  public func resolveRelativeTemperatureSetting(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INRelativeSettingResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRelativeSettingResolutionResult = await all.value.0.resolveRelativeTemperatureSetting(for: all.value.1); done.value(answer) } }
  public func resolveRelativeTemperatureSetting(for intent: INSetClimateSettingsInCarIntent) async -> INRelativeSettingResolutionResult { INRelativeSettingResolutionResult.notRequired() }
  public func resolveClimateZone(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INCarSeatResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCarSeatResolutionResult = await all.value.0.resolveClimateZone(for: all.value.1); done.value(answer) } }
  public func resolveClimateZone(for intent: INSetClimateSettingsInCarIntent) async -> INCarSeatResolutionResult { INCarSeatResolutionResult.notRequired() }
  public func resolveCarName(for intent: INSetClimateSettingsInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INSetClimateSettingsInCarIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INSetClimateSettingsInCarIntent, completion: @escaping (INSetClimateSettingsInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetClimateSettingsInCarIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetClimateSettingsInCarIntent) async -> INSetClimateSettingsInCarIntentResponse { INSetClimateSettingsInCarIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetClimateSettingsInCarIntent, completion: @escaping (INSetClimateSettingsInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetClimateSettingsInCarIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetClimateSettingsInCarIntent) async -> INSetClimateSettingsInCarIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetClimateSettingsInCarIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetClimateSettingsInCarIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetClimateSettingsInCarIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetClimateSettingsInCarIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSetDefrosterSettingsInCarIntent: INIntent, @unchecked Sendable {
  open var enable: Bool? { get { value("enable") } set { set(newValue, "enable") } }
  open var defroster: INCarDefroster { get { value("defroster") ?? .unknown } set { set(newValue, "defroster") } }
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  public convenience init(enable: Bool?, defroster: INCarDefroster, carName: INSpeakableString?) { self.init(); with(["enable": enable, "defroster": defroster, "carName": carName]) }
}
public protocol INSetDefrosterSettingsInCarIntentHandling: NSObjectProtocol { func resolveEnable(for intent: INSetDefrosterSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnable(for intent: INSetDefrosterSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveDefroster(for intent: INSetDefrosterSettingsInCarIntent, with completion: @escaping (INCarDefrosterResolutionResult) -> Void); func resolveDefroster(for intent: INSetDefrosterSettingsInCarIntent) async -> INCarDefrosterResolutionResult; func resolveCarName(for intent: INSetDefrosterSettingsInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INSetDefrosterSettingsInCarIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INSetDefrosterSettingsInCarIntent, completion: @escaping (INSetDefrosterSettingsInCarIntentResponse) -> Void); func confirm(intent: INSetDefrosterSettingsInCarIntent) async -> INSetDefrosterSettingsInCarIntentResponse; func handle(intent: INSetDefrosterSettingsInCarIntent, completion: @escaping (INSetDefrosterSettingsInCarIntentResponse) -> Void); func handle(intent: INSetDefrosterSettingsInCarIntent) async -> INSetDefrosterSettingsInCarIntentResponse }
extension INSetDefrosterSettingsInCarIntentHandling {
  public func resolveEnable(for intent: INSetDefrosterSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnable(for: all.value.1); done.value(answer) } }
  public func resolveEnable(for intent: INSetDefrosterSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveDefroster(for intent: INSetDefrosterSettingsInCarIntent, with completion: @escaping (INCarDefrosterResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCarDefrosterResolutionResult = await all.value.0.resolveDefroster(for: all.value.1); done.value(answer) } }
  public func resolveDefroster(for intent: INSetDefrosterSettingsInCarIntent) async -> INCarDefrosterResolutionResult { INCarDefrosterResolutionResult.notRequired() }
  public func resolveCarName(for intent: INSetDefrosterSettingsInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INSetDefrosterSettingsInCarIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INSetDefrosterSettingsInCarIntent, completion: @escaping (INSetDefrosterSettingsInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetDefrosterSettingsInCarIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetDefrosterSettingsInCarIntent) async -> INSetDefrosterSettingsInCarIntentResponse { INSetDefrosterSettingsInCarIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetDefrosterSettingsInCarIntent, completion: @escaping (INSetDefrosterSettingsInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetDefrosterSettingsInCarIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetDefrosterSettingsInCarIntent) async -> INSetDefrosterSettingsInCarIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetDefrosterSettingsInCarIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetDefrosterSettingsInCarIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetDefrosterSettingsInCarIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetDefrosterSettingsInCarIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSetMessageAttributeIntent: INIntent, @unchecked Sendable {
  open var attribute: INMessageAttribute { get { value("attribute") ?? .unknown } set { set(newValue, "attribute") } }
  open var identifiers: [String]? { get { value("identifiers") } set { set(newValue, "identifiers") } }
  public convenience init(identifiers: [String]?, attribute: INMessageAttribute) { self.init(); with(["identifiers": identifiers, "attribute": attribute]) }
}
public protocol INSetMessageAttributeIntentHandling: NSObjectProtocol { func resolveAttribute(for intent: INSetMessageAttributeIntent, with completion: @escaping (INMessageAttributeResolutionResult) -> Void); func resolveAttribute(for intent: INSetMessageAttributeIntent) async -> INMessageAttributeResolutionResult; func confirm(intent: INSetMessageAttributeIntent, completion: @escaping (INSetMessageAttributeIntentResponse) -> Void); func confirm(intent: INSetMessageAttributeIntent) async -> INSetMessageAttributeIntentResponse; func handle(intent: INSetMessageAttributeIntent, completion: @escaping (INSetMessageAttributeIntentResponse) -> Void); func handle(intent: INSetMessageAttributeIntent) async -> INSetMessageAttributeIntentResponse }
extension INSetMessageAttributeIntentHandling {
  public func resolveAttribute(for intent: INSetMessageAttributeIntent, with completion: @escaping (INMessageAttributeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INMessageAttributeResolutionResult = await all.value.0.resolveAttribute(for: all.value.1); done.value(answer) } }
  public func resolveAttribute(for intent: INSetMessageAttributeIntent) async -> INMessageAttributeResolutionResult { INMessageAttributeResolutionResult.notRequired() }
  public func confirm(intent: INSetMessageAttributeIntent, completion: @escaping (INSetMessageAttributeIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetMessageAttributeIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetMessageAttributeIntent) async -> INSetMessageAttributeIntentResponse { INSetMessageAttributeIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetMessageAttributeIntent, completion: @escaping (INSetMessageAttributeIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetMessageAttributeIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetMessageAttributeIntent) async -> INSetMessageAttributeIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetMessageAttributeIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetMessageAttributeIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetMessageAttributeIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetMessageAttributeIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureMessageNotFound, failureMessageAttributeNotSet }
open class INSetProfileInCarIntent: INIntent, @unchecked Sendable {
  open var isDefaultProfile: Bool? { get { value("isDefaultProfile") } set { set(newValue, "isDefaultProfile") } }
  open var profileName: String? { get { value("profileName") } set { set(newValue, "profileName") } }
  open var profileNumber: Int? { get { value("profileNumber") } set { set(newValue, "profileNumber") } }
  open var profileLabel: String? { get { value("profileLabel") } set { set(newValue, "profileLabel") } }
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  open var defaultProfile: Int? { get { value("defaultProfile") } set { set(newValue, "defaultProfile") } }
  public convenience init(profileNumber: Int?, profileName: String?, isDefaultProfile: Bool?, carName: INSpeakableString?) { self.init(); with(["profileNumber": profileNumber, "profileName": profileName, "isDefaultProfile": isDefaultProfile, "carName": carName]) }
  public convenience init(profileNumber: Int?, profileLabel: String?, defaultProfile: Int?) { self.init(); with(["profileNumber": profileNumber, "profileLabel": profileLabel, "defaultProfile": defaultProfile]) }
  public convenience init(defaultProfile: Int?) { self.init(); with(["defaultProfile": defaultProfile]) }
  public convenience init(profileLabel: String?) { self.init(); with(["profileLabel": profileLabel]) }
  public convenience init(profileLabel: String?, defaultProfile: Int?) { self.init(); with(["profileLabel": profileLabel, "defaultProfile": defaultProfile]) }
  public convenience init(profileLabel: String?, isDefaultProfile: Bool?) { self.init(); with(["profileLabel": profileLabel, "isDefaultProfile": isDefaultProfile]) }
  public convenience init(profileName: String?, defaultProfile: Int?) { self.init(); with(["profileName": profileName, "defaultProfile": defaultProfile]) }
  public convenience init(profileNumber: Int?, defaultProfile: Int?) { self.init(); with(["profileNumber": profileNumber, "defaultProfile": defaultProfile]) }
  public convenience init(profileNumber: Int?, profileLabel: String?) { self.init(); with(["profileNumber": profileNumber, "profileLabel": profileLabel]) }
  public convenience init(profileNumber: Int?, profileLabel: String?, isDefaultProfile: Bool?) { self.init(); with(["profileNumber": profileNumber, "profileLabel": profileLabel, "isDefaultProfile": isDefaultProfile]) }
  public convenience init(profileNumber: Int?, profileName: String?, defaultProfile: Int?) { self.init(); with(["profileNumber": profileNumber, "profileName": profileName, "defaultProfile": defaultProfile]) }
}
public protocol INSetProfileInCarIntentHandling: NSObjectProtocol { func resolveProfileNumber(for intent: INSetProfileInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void); func resolveProfileNumber(for intent: INSetProfileInCarIntent) async -> INIntegerResolutionResult; func resolveProfileName(for intent: INSetProfileInCarIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveProfileName(for intent: INSetProfileInCarIntent) async -> INStringResolutionResult; func resolveCarName(for intent: INSetProfileInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INSetProfileInCarIntent) async -> INSpeakableStringResolutionResult; func resolveDefaultProfile(forSetProfileInCar: INSetProfileInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveDefaultProfile(forSetProfileInCar: INSetProfileInCarIntent) async -> INBooleanResolutionResult; func confirm(intent: INSetProfileInCarIntent, completion: @escaping (INSetProfileInCarIntentResponse) -> Void); func confirm(intent: INSetProfileInCarIntent) async -> INSetProfileInCarIntentResponse; func handle(intent: INSetProfileInCarIntent, completion: @escaping (INSetProfileInCarIntentResponse) -> Void); func handle(intent: INSetProfileInCarIntent) async -> INSetProfileInCarIntentResponse }
extension INSetProfileInCarIntentHandling {
  public func resolveProfileNumber(for intent: INSetProfileInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolveProfileNumber(for: all.value.1); done.value(answer) } }
  public func resolveProfileNumber(for intent: INSetProfileInCarIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func resolveProfileName(for intent: INSetProfileInCarIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveProfileName(for: all.value.1); done.value(answer) } }
  public func resolveProfileName(for intent: INSetProfileInCarIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolveCarName(for intent: INSetProfileInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INSetProfileInCarIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveDefaultProfile(forSetProfileInCar: INSetProfileInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, forSetProfileInCar)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveDefaultProfile(forSetProfileInCar: all.value.1); done.value(answer) } }
  public func resolveDefaultProfile(forSetProfileInCar: INSetProfileInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func confirm(intent: INSetProfileInCarIntent, completion: @escaping (INSetProfileInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetProfileInCarIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetProfileInCarIntent) async -> INSetProfileInCarIntentResponse { INSetProfileInCarIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetProfileInCarIntent, completion: @escaping (INSetProfileInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetProfileInCarIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetProfileInCarIntent) async -> INSetProfileInCarIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetProfileInCarIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetProfileInCarIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetProfileInCarIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetProfileInCarIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSetRadioStationIntent: INIntent, @unchecked Sendable {
  open var radioType: INRadioType { get { value("radioType") ?? .unknown } set { set(newValue, "radioType") } }
  open var frequency: Double? { get { value("frequency") } set { set(newValue, "frequency") } }
  open var stationName: String? { get { value("stationName") } set { set(newValue, "stationName") } }
  open var channel: String? { get { value("channel") } set { set(newValue, "channel") } }
  open var presetNumber: Int? { get { value("presetNumber") } set { set(newValue, "presetNumber") } }
  public convenience init(radioType: INRadioType, frequency: Double?, stationName: String?, channel: String?, presetNumber: Int?) { self.init(); with(["radioType": radioType, "frequency": frequency, "stationName": stationName, "channel": channel, "presetNumber": presetNumber]) }
}
public protocol INSetRadioStationIntentHandling: NSObjectProtocol { func resolveRadioType(for intent: INSetRadioStationIntent, with completion: @escaping (INRadioTypeResolutionResult) -> Void); func resolveRadioType(for intent: INSetRadioStationIntent) async -> INRadioTypeResolutionResult; func resolveFrequency(for intent: INSetRadioStationIntent, with completion: @escaping (INDoubleResolutionResult) -> Void); func resolveFrequency(for intent: INSetRadioStationIntent) async -> INDoubleResolutionResult; func resolveStationName(for intent: INSetRadioStationIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveStationName(for intent: INSetRadioStationIntent) async -> INStringResolutionResult; func resolveChannel(for intent: INSetRadioStationIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveChannel(for intent: INSetRadioStationIntent) async -> INStringResolutionResult; func resolvePresetNumber(for intent: INSetRadioStationIntent, with completion: @escaping (INIntegerResolutionResult) -> Void); func resolvePresetNumber(for intent: INSetRadioStationIntent) async -> INIntegerResolutionResult; func confirm(intent: INSetRadioStationIntent, completion: @escaping (INSetRadioStationIntentResponse) -> Void); func confirm(intent: INSetRadioStationIntent) async -> INSetRadioStationIntentResponse; func handle(intent: INSetRadioStationIntent, completion: @escaping (INSetRadioStationIntentResponse) -> Void); func handle(intent: INSetRadioStationIntent) async -> INSetRadioStationIntentResponse }
extension INSetRadioStationIntentHandling {
  public func resolveRadioType(for intent: INSetRadioStationIntent, with completion: @escaping (INRadioTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRadioTypeResolutionResult = await all.value.0.resolveRadioType(for: all.value.1); done.value(answer) } }
  public func resolveRadioType(for intent: INSetRadioStationIntent) async -> INRadioTypeResolutionResult { INRadioTypeResolutionResult.notRequired() }
  public func resolveFrequency(for intent: INSetRadioStationIntent, with completion: @escaping (INDoubleResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDoubleResolutionResult = await all.value.0.resolveFrequency(for: all.value.1); done.value(answer) } }
  public func resolveFrequency(for intent: INSetRadioStationIntent) async -> INDoubleResolutionResult { INDoubleResolutionResult.notRequired() }
  public func resolveStationName(for intent: INSetRadioStationIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveStationName(for: all.value.1); done.value(answer) } }
  public func resolveStationName(for intent: INSetRadioStationIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolveChannel(for intent: INSetRadioStationIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveChannel(for: all.value.1); done.value(answer) } }
  public func resolveChannel(for intent: INSetRadioStationIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func resolvePresetNumber(for intent: INSetRadioStationIntent, with completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolvePresetNumber(for: all.value.1); done.value(answer) } }
  public func resolvePresetNumber(for intent: INSetRadioStationIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func confirm(intent: INSetRadioStationIntent, completion: @escaping (INSetRadioStationIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetRadioStationIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetRadioStationIntent) async -> INSetRadioStationIntentResponse { INSetRadioStationIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetRadioStationIntent, completion: @escaping (INSetRadioStationIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetRadioStationIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetRadioStationIntent) async -> INSetRadioStationIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetRadioStationIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetRadioStationIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetRadioStationIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetRadioStationIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureNotSubscribed }
open class INSetSeatSettingsInCarIntent: INIntent, @unchecked Sendable {
  open var seat: INCarSeat { get { value("seat") ?? .unknown } set { set(newValue, "seat") } }
  open var enableCooling: Bool? { get { value("enableCooling") } set { set(newValue, "enableCooling") } }
  open var enableHeating: Bool? { get { value("enableHeating") } set { set(newValue, "enableHeating") } }
  open var enableMassage: Bool? { get { value("enableMassage") } set { set(newValue, "enableMassage") } }
  open var level: Int? { get { value("level") } set { set(newValue, "level") } }
  open var relativeLevelSetting: INRelativeSetting { get { value("relativeLevelSetting") ?? .unknown } set { set(newValue, "relativeLevelSetting") } }
  open var carName: INSpeakableString? { get { value("carName") } set { set(newValue, "carName") } }
  public convenience init(enableHeating: Bool?, enableCooling: Bool?, enableMassage: Bool?, seat: INCarSeat, level: Int?, relativeLevel: INRelativeSetting, carName: INSpeakableString?) { self.init(); with(["enableHeating": enableHeating, "enableCooling": enableCooling, "enableMassage": enableMassage, "seat": seat, "level": level, "relativeLevelSetting": relativeLevel, "carName": carName]) }
}
public protocol INSetSeatSettingsInCarIntentHandling: NSObjectProtocol { func resolveEnableCooling(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableCooling(for intent: INSetSeatSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveEnableHeating(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableHeating(for intent: INSetSeatSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveEnableMassage(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveEnableMassage(for intent: INSetSeatSettingsInCarIntent) async -> INBooleanResolutionResult; func resolveSeat(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INCarSeatResolutionResult) -> Void); func resolveSeat(for intent: INSetSeatSettingsInCarIntent) async -> INCarSeatResolutionResult; func resolveLevel(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void); func resolveLevel(for intent: INSetSeatSettingsInCarIntent) async -> INIntegerResolutionResult; func resolveRelativeLevelSetting(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INRelativeSettingResolutionResult) -> Void); func resolveRelativeLevelSetting(for intent: INSetSeatSettingsInCarIntent) async -> INRelativeSettingResolutionResult; func resolveCarName(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveCarName(for intent: INSetSeatSettingsInCarIntent) async -> INSpeakableStringResolutionResult; func confirm(intent: INSetSeatSettingsInCarIntent, completion: @escaping (INSetSeatSettingsInCarIntentResponse) -> Void); func confirm(intent: INSetSeatSettingsInCarIntent) async -> INSetSeatSettingsInCarIntentResponse; func handle(intent: INSetSeatSettingsInCarIntent, completion: @escaping (INSetSeatSettingsInCarIntentResponse) -> Void); func handle(intent: INSetSeatSettingsInCarIntent) async -> INSetSeatSettingsInCarIntentResponse }
extension INSetSeatSettingsInCarIntentHandling {
  public func resolveEnableCooling(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableCooling(for: all.value.1); done.value(answer) } }
  public func resolveEnableCooling(for intent: INSetSeatSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveEnableHeating(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableHeating(for: all.value.1); done.value(answer) } }
  public func resolveEnableHeating(for intent: INSetSeatSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveEnableMassage(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveEnableMassage(for: all.value.1); done.value(answer) } }
  public func resolveEnableMassage(for intent: INSetSeatSettingsInCarIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func resolveSeat(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INCarSeatResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCarSeatResolutionResult = await all.value.0.resolveSeat(for: all.value.1); done.value(answer) } }
  public func resolveSeat(for intent: INSetSeatSettingsInCarIntent) async -> INCarSeatResolutionResult { INCarSeatResolutionResult.notRequired() }
  public func resolveLevel(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INIntegerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INIntegerResolutionResult = await all.value.0.resolveLevel(for: all.value.1); done.value(answer) } }
  public func resolveLevel(for intent: INSetSeatSettingsInCarIntent) async -> INIntegerResolutionResult { INIntegerResolutionResult.notRequired() }
  public func resolveRelativeLevelSetting(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INRelativeSettingResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INRelativeSettingResolutionResult = await all.value.0.resolveRelativeLevelSetting(for: all.value.1); done.value(answer) } }
  public func resolveRelativeLevelSetting(for intent: INSetSeatSettingsInCarIntent) async -> INRelativeSettingResolutionResult { INRelativeSettingResolutionResult.notRequired() }
  public func resolveCarName(for intent: INSetSeatSettingsInCarIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveCarName(for: all.value.1); done.value(answer) } }
  public func resolveCarName(for intent: INSetSeatSettingsInCarIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func confirm(intent: INSetSeatSettingsInCarIntent, completion: @escaping (INSetSeatSettingsInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetSeatSettingsInCarIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetSeatSettingsInCarIntent) async -> INSetSeatSettingsInCarIntentResponse { INSetSeatSettingsInCarIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetSeatSettingsInCarIntent, completion: @escaping (INSetSeatSettingsInCarIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetSeatSettingsInCarIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetSeatSettingsInCarIntent) async -> INSetSeatSettingsInCarIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetSeatSettingsInCarIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetSeatSettingsInCarIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INSetSeatSettingsInCarIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetSeatSettingsInCarIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSetTaskAttributeIntent: INIntent, @unchecked Sendable {
  open var priority: INTaskPriority { get { value("priority") ?? .unknown } set { set(newValue, "priority") } }
  open var taskTitle: INSpeakableString? { get { value("taskTitle") } set { set(newValue, "taskTitle") } }
  open var targetTask: INTask? { get { value("targetTask") } set { set(newValue, "targetTask") } }
  open var status: INTaskStatus { get { value("status") ?? .unknown } set { set(newValue, "status") } }
  open var temporalEventTrigger: INTemporalEventTrigger? { get { value("temporalEventTrigger") } set { set(newValue, "temporalEventTrigger") } }
  open var spatialEventTrigger: INSpatialEventTrigger? { get { value("spatialEventTrigger") } set { set(newValue, "spatialEventTrigger") } }
  public convenience init(targetTask: INTask?, taskTitle: INSpeakableString?, status: INTaskStatus, priority: INTaskPriority, spatialEventTrigger: INSpatialEventTrigger?, temporalEventTrigger: INTemporalEventTrigger?) { self.init(); with(["targetTask": targetTask, "taskTitle": taskTitle, "status": status, "priority": priority, "spatialEventTrigger": spatialEventTrigger, "temporalEventTrigger": temporalEventTrigger]) }
  public convenience init(targetTask: INTask?, status: INTaskStatus, spatialEventTrigger: INSpatialEventTrigger?, temporalEventTrigger: INTemporalEventTrigger?) { self.init(); with(["targetTask": targetTask, "status": status, "spatialEventTrigger": spatialEventTrigger, "temporalEventTrigger": temporalEventTrigger]) }
}
public protocol INSetTaskAttributeIntentHandling: NSObjectProtocol { func resolveTargetTask(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTaskResolutionResult) -> Void); func resolveTargetTask(for intent: INSetTaskAttributeIntent) async -> INTaskResolutionResult; func resolveStatus(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTaskStatusResolutionResult) -> Void); func resolveStatus(for intent: INSetTaskAttributeIntent) async -> INTaskStatusResolutionResult; func resolveSpatialEventTrigger(for intent: INSetTaskAttributeIntent, with completion: @escaping (INSpatialEventTriggerResolutionResult) -> Void); func resolveSpatialEventTrigger(for intent: INSetTaskAttributeIntent) async -> INSpatialEventTriggerResolutionResult; func resolveTemporalEventTrigger(for intent: INSetTaskAttributeIntent, with completion: @escaping (INSetTaskAttributeTemporalEventTriggerResolutionResult) -> Void); func resolveTemporalEventTrigger(for intent: INSetTaskAttributeIntent) async -> INSetTaskAttributeTemporalEventTriggerResolutionResult; func resolvePriority(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTaskPriorityResolutionResult) -> Void); func resolvePriority(for intent: INSetTaskAttributeIntent) async -> INTaskPriorityResolutionResult; func resolveTaskTitle(for intent: INSetTaskAttributeIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveTaskTitle(for intent: INSetTaskAttributeIntent) async -> INSpeakableStringResolutionResult; func resolveTemporalEventTrigger(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTemporalEventTriggerResolutionResult) -> Void); func confirm(intent: INSetTaskAttributeIntent, completion: @escaping (INSetTaskAttributeIntentResponse) -> Void); func confirm(intent: INSetTaskAttributeIntent) async -> INSetTaskAttributeIntentResponse; func handle(intent: INSetTaskAttributeIntent, completion: @escaping (INSetTaskAttributeIntentResponse) -> Void); func handle(intent: INSetTaskAttributeIntent) async -> INSetTaskAttributeIntentResponse }
extension INSetTaskAttributeIntentHandling {
  public func resolveTargetTask(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTaskResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTaskResolutionResult = await all.value.0.resolveTargetTask(for: all.value.1); done.value(answer) } }
  public func resolveTargetTask(for intent: INSetTaskAttributeIntent) async -> INTaskResolutionResult { INTaskResolutionResult.notRequired() }
  public func resolveStatus(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTaskStatusResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTaskStatusResolutionResult = await all.value.0.resolveStatus(for: all.value.1); done.value(answer) } }
  public func resolveStatus(for intent: INSetTaskAttributeIntent) async -> INTaskStatusResolutionResult { INTaskStatusResolutionResult.notRequired() }
  public func resolveSpatialEventTrigger(for intent: INSetTaskAttributeIntent, with completion: @escaping (INSpatialEventTriggerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpatialEventTriggerResolutionResult = await all.value.0.resolveSpatialEventTrigger(for: all.value.1); done.value(answer) } }
  public func resolveSpatialEventTrigger(for intent: INSetTaskAttributeIntent) async -> INSpatialEventTriggerResolutionResult { INSpatialEventTriggerResolutionResult.notRequired() }
  public func resolveTemporalEventTrigger(for intent: INSetTaskAttributeIntent, with completion: @escaping (INSetTaskAttributeTemporalEventTriggerResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetTaskAttributeTemporalEventTriggerResolutionResult = await all.value.0.resolveTemporalEventTrigger(for: all.value.1); done.value(answer) } }
  public func resolveTemporalEventTrigger(for intent: INSetTaskAttributeIntent) async -> INSetTaskAttributeTemporalEventTriggerResolutionResult { INSetTaskAttributeTemporalEventTriggerResolutionResult.notRequired() }
  public func resolvePriority(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTaskPriorityResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTaskPriorityResolutionResult = await all.value.0.resolvePriority(for: all.value.1); done.value(answer) } }
  public func resolvePriority(for intent: INSetTaskAttributeIntent) async -> INTaskPriorityResolutionResult { INTaskPriorityResolutionResult.notRequired() }
  public func resolveTaskTitle(for intent: INSetTaskAttributeIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveTaskTitle(for: all.value.1); done.value(answer) } }
  public func resolveTaskTitle(for intent: INSetTaskAttributeIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveTemporalEventTrigger(for intent: INSetTaskAttributeIntent, with completion: @escaping (INTemporalEventTriggerResolutionResult) -> Void) { completion(INTemporalEventTriggerResolutionResult.notRequired()) }
  public func confirm(intent: INSetTaskAttributeIntent, completion: @escaping (INSetTaskAttributeIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetTaskAttributeIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSetTaskAttributeIntent) async -> INSetTaskAttributeIntentResponse { INSetTaskAttributeIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSetTaskAttributeIntent, completion: @escaping (INSetTaskAttributeIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSetTaskAttributeIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSetTaskAttributeIntent) async -> INSetTaskAttributeIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSetTaskAttributeIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSetTaskAttributeIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var modifiedTask: INTask? { get { value("modifiedTask") } set { set(newValue, "modifiedTask") } }
  public convenience init(code: INSetTaskAttributeIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSetTaskAttributeIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSetTaskAttributeTemporalEventTriggerResolutionResult: INTemporalEventTriggerResolutionResult, @unchecked Sendable {
  public convenience init(temporalEventTriggerResolutionResult result: INTemporalEventTriggerResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INSetTaskAttributeTemporalEventTriggerUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INSetTaskAttributeTemporalEventTriggerUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case invalidRecurrence, timeInPast }
open class INShareFocusStatusIntent: INIntent, @unchecked Sendable {
  open var focusStatus: INFocusStatus? { get { value("focusStatus") } set { set(newValue, "focusStatus") } }
  public convenience init(focusStatus: INFocusStatus?) { self.init(); with(["focusStatus": focusStatus]) }
}
public protocol INShareFocusStatusIntentHandling: NSObjectProtocol { func confirm(intent: INShareFocusStatusIntent, completion: @escaping (INShareFocusStatusIntentResponse) -> Void); func confirm(intent: INShareFocusStatusIntent) async -> INShareFocusStatusIntentResponse; func handle(intent: INShareFocusStatusIntent, completion: @escaping (INShareFocusStatusIntentResponse) -> Void); func handle(intent: INShareFocusStatusIntent) async -> INShareFocusStatusIntentResponse }
extension INShareFocusStatusIntentHandling {
  public func confirm(intent: INShareFocusStatusIntent, completion: @escaping (INShareFocusStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INShareFocusStatusIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INShareFocusStatusIntent) async -> INShareFocusStatusIntentResponse { INShareFocusStatusIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INShareFocusStatusIntent, completion: @escaping (INShareFocusStatusIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INShareFocusStatusIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INShareFocusStatusIntent) async -> INShareFocusStatusIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INShareFocusStatusIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INShareFocusStatusIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INShareFocusStatusIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INShareFocusStatusIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, success, inProgress, failure, failureRequiringAppLaunch }
public enum INSiriAuthorizationStatus: Int, Hashable, Sendable, CaseIterable { case notDetermined, restricted, denied, authorized }
open class INSnoozeTasksIntent: INIntent, @unchecked Sendable {
  open var nextTriggerTime: INDateComponentsRange? { get { value("nextTriggerTime") } set { set(newValue, "nextTriggerTime") } }
  open var tasks: [INTask]? { get { value("tasks") } set { set(newValue, "tasks") } }
  open var all: Bool? { get { value("all") } set { set(newValue, "all") } }
  public convenience init(tasks: [INTask]?, nextTriggerTime: INDateComponentsRange?, all: Bool?) { self.init(); with(["tasks": tasks, "nextTriggerTime": nextTriggerTime, "all": all]) }
}
public protocol INSnoozeTasksIntentHandling: NSObjectProtocol { func resolveNextTriggerTime(for intent: INSnoozeTasksIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveNextTriggerTime(for intent: INSnoozeTasksIntent) async -> INDateComponentsRangeResolutionResult; func resolveTasks(for intent: INSnoozeTasksIntent, with completion: @escaping ([INSnoozeTasksTaskResolutionResult]) -> Void); func resolveTasks(for intent: INSnoozeTasksIntent) async -> [INSnoozeTasksTaskResolutionResult]; func confirm(intent: INSnoozeTasksIntent, completion: @escaping (INSnoozeTasksIntentResponse) -> Void); func confirm(intent: INSnoozeTasksIntent) async -> INSnoozeTasksIntentResponse; func handle(intent: INSnoozeTasksIntent, completion: @escaping (INSnoozeTasksIntentResponse) -> Void); func handle(intent: INSnoozeTasksIntent) async -> INSnoozeTasksIntentResponse }
extension INSnoozeTasksIntentHandling {
  public func resolveNextTriggerTime(for intent: INSnoozeTasksIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveNextTriggerTime(for: all.value.1); done.value(answer) } }
  public func resolveNextTriggerTime(for intent: INSnoozeTasksIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveTasks(for intent: INSnoozeTasksIntent, with completion: @escaping ([INSnoozeTasksTaskResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INSnoozeTasksTaskResolutionResult] = await all.value.0.resolveTasks(for: all.value.1); done.value(answer) } }
  public func resolveTasks(for intent: INSnoozeTasksIntent) async -> [INSnoozeTasksTaskResolutionResult] { ([INSnoozeTasksTaskResolutionResult.notRequired()]) }
  public func confirm(intent: INSnoozeTasksIntent, completion: @escaping (INSnoozeTasksIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSnoozeTasksIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INSnoozeTasksIntent) async -> INSnoozeTasksIntentResponse { INSnoozeTasksIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INSnoozeTasksIntent, completion: @escaping (INSnoozeTasksIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSnoozeTasksIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INSnoozeTasksIntent) async -> INSnoozeTasksIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INSnoozeTasksIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INSnoozeTasksIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var snoozedTasks: [INTask]? { get { value("snoozedTasks") } set { set(newValue, "snoozedTasks") } }
  public convenience init(code: INSnoozeTasksIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INSnoozeTasksIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INSnoozeTasksTaskResolutionResult: INTaskResolutionResult, @unchecked Sendable {
  public convenience init(taskResolutionResult result: INTaskResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INSnoozeTasksTaskUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INSnoozeTasksTaskUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case noTasksFound }
public enum INSortType: Int, Hashable, Sendable, CaseIterable { case unknown, asIs, byDate }
public enum INSpatialEvent: Int, Hashable, Sendable, CaseIterable { case unknown, arrive, depart }
open class INSpatialEventTrigger: _INRecord, @unchecked Sendable {
  open var placemark: CLPlacemark { get { value("placemark")! } set { set(newValue, "placemark") } }
  open var event: INSpatialEvent { get { value("event") ?? .unknown } set { set(newValue, "event") } }
  public convenience init(placemark: CLPlacemark, event: INSpatialEvent) { self.init(); with(["placemark": placemark, "event": event]) }
}
open class INSpatialEventTriggerResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INSpatialEventTrigger) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INSpatialEventTrigger?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INSpatialEventTrigger]) -> Self { make(.disambiguation, value) }
}
open class INSpeakableStringResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INSpeakableString) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INSpeakableString?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INSpeakableString]) -> Self { make(.disambiguation, value) }
}
open class INSpeedResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Measurement<UnitSpeed>) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Measurement<UnitSpeed>?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [Measurement<UnitSpeed>]) -> Self { make(.disambiguation, value) }
}
open class INStartAudioCallIntent: INIntent, @unchecked Sendable {
  open var contacts: [INPerson]? { get { value("contacts") } set { set(newValue, "contacts") } }
  open var destinationType: INCallDestinationType { get { value("destinationType") ?? .unknown } set { set(newValue, "destinationType") } }
  public convenience init(destinationType: INCallDestinationType, contacts: [INPerson]?) { self.init(); with(["destinationType": destinationType, "contacts": contacts]) }
  public convenience init(contacts: [INPerson]?) { self.init(); with(["contacts": contacts]) }
}
public protocol INStartAudioCallIntentHandling: NSObjectProtocol { func resolveContacts(for intent: INStartAudioCallIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolveContacts(for intent: INStartAudioCallIntent) async -> [INPersonResolutionResult]; func resolveDestinationType(for intent: INStartAudioCallIntent, with completion: @escaping (INCallDestinationTypeResolutionResult) -> Void); func resolveDestinationType(for intent: INStartAudioCallIntent) async -> INCallDestinationTypeResolutionResult; func confirm(intent: INStartAudioCallIntent, completion: @escaping (INStartAudioCallIntentResponse) -> Void); func confirm(intent: INStartAudioCallIntent) async -> INStartAudioCallIntentResponse; func handle(intent: INStartAudioCallIntent, completion: @escaping (INStartAudioCallIntentResponse) -> Void); func handle(intent: INStartAudioCallIntent) async -> INStartAudioCallIntentResponse }
extension INStartAudioCallIntentHandling {
  public func resolveContacts(for intent: INStartAudioCallIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolveContacts(for: all.value.1); done.value(answer) } }
  public func resolveContacts(for intent: INStartAudioCallIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func resolveDestinationType(for intent: INStartAudioCallIntent, with completion: @escaping (INCallDestinationTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCallDestinationTypeResolutionResult = await all.value.0.resolveDestinationType(for: all.value.1); done.value(answer) } }
  public func resolveDestinationType(for intent: INStartAudioCallIntent) async -> INCallDestinationTypeResolutionResult { INCallDestinationTypeResolutionResult.notRequired() }
  public func confirm(intent: INStartAudioCallIntent, completion: @escaping (INStartAudioCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartAudioCallIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INStartAudioCallIntent) async -> INStartAudioCallIntentResponse { INStartAudioCallIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INStartAudioCallIntent, completion: @escaping (INStartAudioCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartAudioCallIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INStartAudioCallIntent) async -> INStartAudioCallIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INStartAudioCallIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INStartAudioCallIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INStartAudioCallIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INStartAudioCallIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, failure, failureRequiringAppLaunch, failureAppConfigurationRequired, failureCallingServiceNotAvailable, failureContactNotSupportedByApp, failureNoValidNumber }
open class INStartCallCallCapabilityResolutionResult: INCallCapabilityResolutionResult, @unchecked Sendable {
  public convenience init(callCapabilityResolutionResult result: INCallCapabilityResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INStartCallCallCapabilityUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INStartCallCallCapabilityUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case videoCallUnsupported, microphoneNotAccessible, cameraNotAccessible }
open class INStartCallCallRecordToCallBackResolutionResult: INCallRecordResolutionResult, @unchecked Sendable {
  public convenience init(callRecordResolutionResult result: INCallRecordResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INStartCallCallRecordToCallBackUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INStartCallCallRecordToCallBackUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case noMatchingCall }
open class INStartCallContactResolutionResult: INPersonResolutionResult, @unchecked Sendable {
  public convenience init(personResolutionResult result: INPersonResolutionResult) { self.init(result) }
  open class func unsupported(forReason reason: INStartCallContactUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INStartCallContactUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case noContactFound, multipleContactsUnsupported, noHandleForLabel, invalidHandle, unsupportedMmiUssd, noCallHistoryForRedial, noUsableHandleForRedial, requiringInAppAuthentication }
open class INStartCallIntent: INIntent, @unchecked Sendable {
  open var callCapability: INCallCapability { get { value("callCapability") ?? .unknown } set { set(newValue, "callCapability") } }
  open var contacts: [INPerson]? { get { value("contacts") } set { set(newValue, "contacts") } }
  open var destinationType: INCallDestinationType { get { value("destinationType") ?? .unknown } set { set(newValue, "destinationType") } }
  open var audioRoute: INCallAudioRoute { get { value("audioRoute") ?? .unknown } set { set(newValue, "audioRoute") } }
  open var recordTypeForRedialing: INCallRecordType { get { value("recordTypeForRedialing") ?? .unknown } set { set(newValue, "recordTypeForRedialing") } }
  open var callRecordFilter: INCallRecordFilter? { get { value("callRecordFilter") } set { set(newValue, "callRecordFilter") } }
  open var callRecordToCallBack: INCallRecord? { get { value("callRecordToCallBack") } set { set(newValue, "callRecordToCallBack") } }
  public convenience init(audioRoute: INCallAudioRoute, destinationType: INCallDestinationType, contacts: [INPerson]?, recordTypeForRedialing: INCallRecordType, callCapability: INCallCapability) { self.init(); with(["audioRoute": audioRoute, "destinationType": destinationType, "contacts": contacts, "recordTypeForRedialing": recordTypeForRedialing, "callCapability": callCapability]) }
  public convenience init(callRecordFilter: INCallRecordFilter?, callRecordToCallBack: INCallRecord?, audioRoute: INCallAudioRoute, destinationType: INCallDestinationType, contacts: [INPerson]?, callCapability: INCallCapability) { self.init(); with(["callRecordFilter": callRecordFilter, "callRecordToCallBack": callRecordToCallBack, "audioRoute": audioRoute, "destinationType": destinationType, "contacts": contacts, "callCapability": callCapability]) }
}
public protocol INStartCallIntentHandling: NSObjectProtocol { func resolveCallCapability(for intent: INStartCallIntent, with completion: @escaping (INStartCallCallCapabilityResolutionResult) -> Void); func resolveCallCapability(for intent: INStartCallIntent) async -> INStartCallCallCapabilityResolutionResult; func resolveContacts(for intent: INStartCallIntent, with completion: @escaping ([INStartCallContactResolutionResult]) -> Void); func resolveContacts(for intent: INStartCallIntent) async -> [INStartCallContactResolutionResult]; func resolveDestinationType(for intent: INStartCallIntent, with completion: @escaping (INCallDestinationTypeResolutionResult) -> Void); func resolveDestinationType(for intent: INStartCallIntent) async -> INCallDestinationTypeResolutionResult; func resolveCallRecordToCallBack(for intent: INStartCallIntent, with completion: @escaping (INCallRecordResolutionResult) -> Void); func resolveCallRecordToCallBack(for intent: INStartCallIntent) async -> INCallRecordResolutionResult; func confirm(intent: INStartCallIntent, completion: @escaping (INStartCallIntentResponse) -> Void); func confirm(intent: INStartCallIntent) async -> INStartCallIntentResponse; func handle(intent: INStartCallIntent, completion: @escaping (INStartCallIntentResponse) -> Void); func handle(intent: INStartCallIntent) async -> INStartCallIntentResponse }
extension INStartCallIntentHandling {
  public func resolveCallCapability(for intent: INStartCallIntent, with completion: @escaping (INStartCallCallCapabilityResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartCallCallCapabilityResolutionResult = await all.value.0.resolveCallCapability(for: all.value.1); done.value(answer) } }
  public func resolveCallCapability(for intent: INStartCallIntent) async -> INStartCallCallCapabilityResolutionResult { INStartCallCallCapabilityResolutionResult.notRequired() }
  public func resolveContacts(for intent: INStartCallIntent, with completion: @escaping ([INStartCallContactResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INStartCallContactResolutionResult] = await all.value.0.resolveContacts(for: all.value.1); done.value(answer) } }
  public func resolveContacts(for intent: INStartCallIntent) async -> [INStartCallContactResolutionResult] { ([INStartCallContactResolutionResult.notRequired()]) }
  public func resolveDestinationType(for intent: INStartCallIntent, with completion: @escaping (INCallDestinationTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCallDestinationTypeResolutionResult = await all.value.0.resolveDestinationType(for: all.value.1); done.value(answer) } }
  public func resolveDestinationType(for intent: INStartCallIntent) async -> INCallDestinationTypeResolutionResult { INCallDestinationTypeResolutionResult.notRequired() }
  public func resolveCallRecordToCallBack(for intent: INStartCallIntent, with completion: @escaping (INCallRecordResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INCallRecordResolutionResult = await all.value.0.resolveCallRecordToCallBack(for: all.value.1); done.value(answer) } }
  public func resolveCallRecordToCallBack(for intent: INStartCallIntent) async -> INCallRecordResolutionResult { INCallRecordResolutionResult.notRequired() }
  public func confirm(intent: INStartCallIntent, completion: @escaping (INStartCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartCallIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INStartCallIntent) async -> INStartCallIntentResponse { INStartCallIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INStartCallIntent, completion: @escaping (INStartCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartCallIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INStartCallIntent) async -> INStartCallIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INStartCallIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INStartCallIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INStartCallIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INStartCallIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, userConfirmationRequired, failure, failureRequiringAppLaunch, failureCallingServiceNotAvailable, failureContactNotSupportedByApp, failureAirplaneModeEnabled, failureUnableToHandOff, failureAppConfigurationRequired, failureCallInProgress, failureRequiringInAppAuthentication }
open class INStartPhotoPlaybackIntent: INIntent, @unchecked Sendable {
  open var peopleInPhoto: [INPerson]? { get { value("peopleInPhoto") } set { set(newValue, "peopleInPhoto") } }
  open var peopleInPhotoOperator: INConditionalOperator { get { value("peopleInPhotoOperator") ?? .all } set { set(newValue, "peopleInPhotoOperator") } }
  open var searchTerms: [String]? { get { value("searchTerms") } set { set(newValue, "searchTerms") } }
  open var searchTermsOperator: INConditionalOperator { get { value("searchTermsOperator") ?? .all } set { set(newValue, "searchTermsOperator") } }
  open var dateCreated: INDateComponentsRange? { get { value("dateCreated") } set { set(newValue, "dateCreated") } }
  open var locationCreated: CLPlacemark? { get { value("locationCreated") } set { set(newValue, "locationCreated") } }
  open var albumName: String? { get { value("albumName") } set { set(newValue, "albumName") } }
  open var includedAttributes: INPhotoAttributeOptions { get { value("includedAttributes") ?? [] } set { set(newValue, "includedAttributes") } }
  open var excludedAttributes: INPhotoAttributeOptions { get { value("excludedAttributes") ?? [] } set { set(newValue, "excludedAttributes") } }
  public convenience init(dateCreated: INDateComponentsRange?, locationCreated: CLPlacemark?, albumName: String?, searchTerms: [String]?, includedAttributes: INPhotoAttributeOptions, excludedAttributes: INPhotoAttributeOptions, peopleInPhoto: [INPerson]?) { self.init(); with(["dateCreated": dateCreated, "locationCreated": locationCreated, "albumName": albumName, "searchTerms": searchTerms, "includedAttributes": includedAttributes, "excludedAttributes": excludedAttributes, "peopleInPhoto": peopleInPhoto]) }
}
public protocol INStartPhotoPlaybackIntentHandling: NSObjectProtocol { func resolveDateCreated(for intent: INStartPhotoPlaybackIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveDateCreated(for intent: INStartPhotoPlaybackIntent) async -> INDateComponentsRangeResolutionResult; func resolveLocationCreated(for intent: INStartPhotoPlaybackIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void); func resolveLocationCreated(for intent: INStartPhotoPlaybackIntent) async -> INPlacemarkResolutionResult; func resolvePeopleInPhoto(for intent: INStartPhotoPlaybackIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolvePeopleInPhoto(for intent: INStartPhotoPlaybackIntent) async -> [INPersonResolutionResult]; func resolveAlbumName(for intent: INStartPhotoPlaybackIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveAlbumName(for intent: INStartPhotoPlaybackIntent) async -> INStringResolutionResult; func confirm(intent: INStartPhotoPlaybackIntent, completion: @escaping (INStartPhotoPlaybackIntentResponse) -> Void); func confirm(intent: INStartPhotoPlaybackIntent) async -> INStartPhotoPlaybackIntentResponse; func handle(intent: INStartPhotoPlaybackIntent, completion: @escaping (INStartPhotoPlaybackIntentResponse) -> Void); func handle(intent: INStartPhotoPlaybackIntent) async -> INStartPhotoPlaybackIntentResponse }
extension INStartPhotoPlaybackIntentHandling {
  public func resolveDateCreated(for intent: INStartPhotoPlaybackIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveDateCreated(for: all.value.1); done.value(answer) } }
  public func resolveDateCreated(for intent: INStartPhotoPlaybackIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveLocationCreated(for intent: INStartPhotoPlaybackIntent, with completion: @escaping (INPlacemarkResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPlacemarkResolutionResult = await all.value.0.resolveLocationCreated(for: all.value.1); done.value(answer) } }
  public func resolveLocationCreated(for intent: INStartPhotoPlaybackIntent) async -> INPlacemarkResolutionResult { INPlacemarkResolutionResult.notRequired() }
  public func resolvePeopleInPhoto(for intent: INStartPhotoPlaybackIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolvePeopleInPhoto(for: all.value.1); done.value(answer) } }
  public func resolvePeopleInPhoto(for intent: INStartPhotoPlaybackIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func resolveAlbumName(for intent: INStartPhotoPlaybackIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveAlbumName(for: all.value.1); done.value(answer) } }
  public func resolveAlbumName(for intent: INStartPhotoPlaybackIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func confirm(intent: INStartPhotoPlaybackIntent, completion: @escaping (INStartPhotoPlaybackIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartPhotoPlaybackIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INStartPhotoPlaybackIntent) async -> INStartPhotoPlaybackIntentResponse { INStartPhotoPlaybackIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INStartPhotoPlaybackIntent, completion: @escaping (INStartPhotoPlaybackIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartPhotoPlaybackIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INStartPhotoPlaybackIntent) async -> INStartPhotoPlaybackIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INStartPhotoPlaybackIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INStartPhotoPlaybackIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var searchResultsCount: Int? { get { value("searchResultsCount") } set { set(newValue, "searchResultsCount") } }
  public convenience init(code: INStartPhotoPlaybackIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INStartPhotoPlaybackIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, failure, failureRequiringAppLaunch, failureAppConfigurationRequired }
open class INStartVideoCallIntent: INIntent, @unchecked Sendable {
  open var contacts: [INPerson]? { get { value("contacts") } set { set(newValue, "contacts") } }
  public convenience init(contacts: [INPerson]?) { self.init(); with(["contacts": contacts]) }
}
public protocol INStartVideoCallIntentHandling: NSObjectProtocol { func resolveContacts(for intent: INStartVideoCallIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void); func resolveContacts(for intent: INStartVideoCallIntent) async -> [INPersonResolutionResult]; func confirm(intent: INStartVideoCallIntent, completion: @escaping (INStartVideoCallIntentResponse) -> Void); func confirm(intent: INStartVideoCallIntent) async -> INStartVideoCallIntentResponse; func handle(intent: INStartVideoCallIntent, completion: @escaping (INStartVideoCallIntentResponse) -> Void); func handle(intent: INStartVideoCallIntent) async -> INStartVideoCallIntentResponse }
extension INStartVideoCallIntentHandling {
  public func resolveContacts(for intent: INStartVideoCallIntent, with completion: @escaping ([INPersonResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INPersonResolutionResult] = await all.value.0.resolveContacts(for: all.value.1); done.value(answer) } }
  public func resolveContacts(for intent: INStartVideoCallIntent) async -> [INPersonResolutionResult] { ([INPersonResolutionResult.notRequired()]) }
  public func confirm(intent: INStartVideoCallIntent, completion: @escaping (INStartVideoCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartVideoCallIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INStartVideoCallIntent) async -> INStartVideoCallIntentResponse { INStartVideoCallIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INStartVideoCallIntent, completion: @escaping (INStartVideoCallIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartVideoCallIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INStartVideoCallIntent) async -> INStartVideoCallIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INStartVideoCallIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INStartVideoCallIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INStartVideoCallIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INStartVideoCallIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, failure, failureRequiringAppLaunch, failureAppConfigurationRequired, failureCallingServiceNotAvailable, failureContactNotSupportedByApp, failureInvalidNumber }
open class INStartWorkoutIntent: INIntent, @unchecked Sendable {
  open var workoutName: INSpeakableString? { get { value("workoutName") } set { set(newValue, "workoutName") } }
  open var goalValue: Double? { get { value("goalValue") } set { set(newValue, "goalValue") } }
  open var workoutGoalUnitType: INWorkoutGoalUnitType { get { value("workoutGoalUnitType") ?? .unknown } set { set(newValue, "workoutGoalUnitType") } }
  open var workoutLocationType: INWorkoutLocationType { get { value("workoutLocationType") ?? .unknown } set { set(newValue, "workoutLocationType") } }
  open var isOpenEnded: Bool? { get { value("isOpenEnded") } set { set(newValue, "isOpenEnded") } }
  public convenience init(workoutName: INSpeakableString?, goalValue: Double?, workoutGoalUnitType: INWorkoutGoalUnitType, workoutLocationType: INWorkoutLocationType, isOpenEnded: Bool?) { self.init(); with(["workoutName": workoutName, "goalValue": goalValue, "workoutGoalUnitType": workoutGoalUnitType, "workoutLocationType": workoutLocationType, "isOpenEnded": isOpenEnded]) }
}
public protocol INStartWorkoutIntentHandling: NSObjectProtocol { func resolveWorkoutName(for intent: INStartWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void); func resolveWorkoutName(for intent: INStartWorkoutIntent) async -> INSpeakableStringResolutionResult; func resolveGoalValue(for intent: INStartWorkoutIntent, with completion: @escaping (INDoubleResolutionResult) -> Void); func resolveGoalValue(for intent: INStartWorkoutIntent) async -> INDoubleResolutionResult; func resolveWorkoutGoalUnitType(for intent: INStartWorkoutIntent, with completion: @escaping (INWorkoutGoalUnitTypeResolutionResult) -> Void); func resolveWorkoutGoalUnitType(for intent: INStartWorkoutIntent) async -> INWorkoutGoalUnitTypeResolutionResult; func resolveWorkoutLocationType(for intent: INStartWorkoutIntent, with completion: @escaping (INWorkoutLocationTypeResolutionResult) -> Void); func resolveWorkoutLocationType(for intent: INStartWorkoutIntent) async -> INWorkoutLocationTypeResolutionResult; func resolveIsOpenEnded(for intent: INStartWorkoutIntent, with completion: @escaping (INBooleanResolutionResult) -> Void); func resolveIsOpenEnded(for intent: INStartWorkoutIntent) async -> INBooleanResolutionResult; func confirm(intent: INStartWorkoutIntent, completion: @escaping (INStartWorkoutIntentResponse) -> Void); func confirm(intent: INStartWorkoutIntent) async -> INStartWorkoutIntentResponse; func handle(intent: INStartWorkoutIntent, completion: @escaping (INStartWorkoutIntentResponse) -> Void); func handle(intent: INStartWorkoutIntent) async -> INStartWorkoutIntentResponse }
extension INStartWorkoutIntentHandling {
  public func resolveWorkoutName(for intent: INStartWorkoutIntent, with completion: @escaping (INSpeakableStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INSpeakableStringResolutionResult = await all.value.0.resolveWorkoutName(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutName(for intent: INStartWorkoutIntent) async -> INSpeakableStringResolutionResult { INSpeakableStringResolutionResult.notRequired() }
  public func resolveGoalValue(for intent: INStartWorkoutIntent, with completion: @escaping (INDoubleResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDoubleResolutionResult = await all.value.0.resolveGoalValue(for: all.value.1); done.value(answer) } }
  public func resolveGoalValue(for intent: INStartWorkoutIntent) async -> INDoubleResolutionResult { INDoubleResolutionResult.notRequired() }
  public func resolveWorkoutGoalUnitType(for intent: INStartWorkoutIntent, with completion: @escaping (INWorkoutGoalUnitTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INWorkoutGoalUnitTypeResolutionResult = await all.value.0.resolveWorkoutGoalUnitType(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutGoalUnitType(for intent: INStartWorkoutIntent) async -> INWorkoutGoalUnitTypeResolutionResult { INWorkoutGoalUnitTypeResolutionResult.notRequired() }
  public func resolveWorkoutLocationType(for intent: INStartWorkoutIntent, with completion: @escaping (INWorkoutLocationTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INWorkoutLocationTypeResolutionResult = await all.value.0.resolveWorkoutLocationType(for: all.value.1); done.value(answer) } }
  public func resolveWorkoutLocationType(for intent: INStartWorkoutIntent) async -> INWorkoutLocationTypeResolutionResult { INWorkoutLocationTypeResolutionResult.notRequired() }
  public func resolveIsOpenEnded(for intent: INStartWorkoutIntent, with completion: @escaping (INBooleanResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INBooleanResolutionResult = await all.value.0.resolveIsOpenEnded(for: all.value.1); done.value(answer) } }
  public func resolveIsOpenEnded(for intent: INStartWorkoutIntent) async -> INBooleanResolutionResult { INBooleanResolutionResult.notRequired() }
  public func confirm(intent: INStartWorkoutIntent, completion: @escaping (INStartWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartWorkoutIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INStartWorkoutIntent) async -> INStartWorkoutIntentResponse { INStartWorkoutIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INStartWorkoutIntent, completion: @escaping (INStartWorkoutIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStartWorkoutIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INStartWorkoutIntent) async -> INStartWorkoutIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INStartWorkoutIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INStartWorkoutIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INStartWorkoutIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INStartWorkoutIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, continueInApp, success, handleInApp, failure, failureRequiringAppLaunch, failureOngoingWorkout, failureNoMatchingWorkout }
open class INSticker: _INRecord, @unchecked Sendable {
  open var emoji: String? { get { value("emoji") } set { set(newValue, "emoji") } }
  open var type: INSticker.StickerType { get { value("type") ?? .unknown } set { set(newValue, "type") } }
  public convenience init(type: INSticker.StickerType, emoji: String?) { self.init(); with(["type": type, "emoji": emoji]) }
}
extension INSticker { public enum StickerType: Int, Hashable, Sendable, CaseIterable { case unknown, emoji, generic } }
open class INStringResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: String) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: String?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [String]) -> Self { make(.disambiguation, value) }
}
open class INTask: _INRecord, @unchecked Sendable {
  open var title: INSpeakableString { get { value("title") ?? INSpeakableString() } set { set(newValue, "title") } }
  open var status: INTaskStatus { get { value("status") ?? .unknown } set { set(newValue, "status") } }
  open var temporalEventTrigger: INTemporalEventTrigger? { get { value("temporalEventTrigger") } set { set(newValue, "temporalEventTrigger") } }
  open var spatialEventTrigger: INSpatialEventTrigger? { get { value("spatialEventTrigger") } set { set(newValue, "spatialEventTrigger") } }
  open var createdDateComponents: DateComponents? { get { value("createdDateComponents") } set { set(newValue, "createdDateComponents") } }
  open var modifiedDateComponents: DateComponents? { get { value("modifiedDateComponents") } set { set(newValue, "modifiedDateComponents") } }
  open var taskType: INTaskType { get { value("taskType") ?? .unknown } set { set(newValue, "taskType") } }
  open var identifier: String? { get { value("identifier") } set { set(newValue, "identifier") } }
  open var priority: INTaskPriority { get { value("priority") ?? .unknown } set { set(newValue, "priority") } }
  public convenience init(title: INSpeakableString, status: INTaskStatus, taskType: INTaskType, spatialEventTrigger: INSpatialEventTrigger?, temporalEventTrigger: INTemporalEventTrigger?, createdDateComponents: DateComponents?, modifiedDateComponents: DateComponents?, identifier: String?, priority: INTaskPriority) { self.init(); with(["title": title, "status": status, "taskType": taskType, "spatialEventTrigger": spatialEventTrigger, "temporalEventTrigger": temporalEventTrigger, "createdDateComponents": createdDateComponents, "modifiedDateComponents": modifiedDateComponents, "identifier": identifier, "priority": priority]) }
  public convenience init(title: INSpeakableString, status: INTaskStatus, taskType: INTaskType, spatialEventTrigger: INSpatialEventTrigger?, temporalEventTrigger: INTemporalEventTrigger?, createdDateComponents: DateComponents?, modifiedDateComponents: DateComponents?, identifier: String?) { self.init(); with(["title": title, "status": status, "taskType": taskType, "spatialEventTrigger": spatialEventTrigger, "temporalEventTrigger": temporalEventTrigger, "createdDateComponents": createdDateComponents, "modifiedDateComponents": modifiedDateComponents, "identifier": identifier]) }
}
open class INTaskList: _INRecord, @unchecked Sendable {
  open var title: INSpeakableString { get { value("title") ?? INSpeakableString() } set { set(newValue, "title") } }
  open var tasks: [INTask] { get { value("tasks") ?? [] } set { set(newValue, "tasks") } }
  open var groupName: INSpeakableString? { get { value("groupName") } set { set(newValue, "groupName") } }
  open var createdDateComponents: DateComponents? { get { value("createdDateComponents") } set { set(newValue, "createdDateComponents") } }
  open var modifiedDateComponents: DateComponents? { get { value("modifiedDateComponents") } set { set(newValue, "modifiedDateComponents") } }
  open var identifier: String? { get { value("identifier") } set { set(newValue, "identifier") } }
  public convenience init(title: INSpeakableString, tasks: [INTask], groupName: INSpeakableString?, createdDateComponents: DateComponents?, modifiedDateComponents: DateComponents?, identifier: String?) { self.init(); with(["title": title, "tasks": tasks, "groupName": groupName, "createdDateComponents": createdDateComponents, "modifiedDateComponents": modifiedDateComponents, "identifier": identifier]) }
}
open class INTaskListResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INTaskList) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INTaskList?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INTaskList]) -> Self { make(.disambiguation, value) }
}
public enum INTaskPriority: Int, Hashable, Sendable, CaseIterable { case unknown, flagged, notFlagged }
open class INTaskPriorityResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INTaskPriority) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INTaskPriority) -> Self { make(.confirmationRequired, value) }
}
open class INTaskResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INTask) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INTask?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INTask]) -> Self { make(.disambiguation, value) }
}
public enum INTaskStatus: Int, Hashable, Sendable, CaseIterable { case unknown, notCompleted, completed }
open class INTaskStatusResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INTaskStatus) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INTaskStatus) -> Self { make(.confirmationRequired, value) }
}
public enum INTaskType: Int, Hashable, Sendable, CaseIterable { case unknown, notCompletable, completable }
open class INTemperatureResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Measurement<UnitTemperature>) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Measurement<UnitTemperature>?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [Measurement<UnitTemperature>]) -> Self { make(.disambiguation, value) }
}
open class INTemporalEventTrigger: _INRecord, @unchecked Sendable {
  open var dateComponentsRange: INDateComponentsRange { get { value("dateComponentsRange") ?? INDateComponentsRange() } set { set(newValue, "dateComponentsRange") } }
  public convenience init(dateComponentsRange: INDateComponentsRange) { self.init(); with(["dateComponentsRange": dateComponentsRange]) }
}
open class INTemporalEventTriggerResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INTemporalEventTrigger) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INTemporalEventTrigger?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [INTemporalEventTrigger]) -> Self { make(.disambiguation, value) }
}
public struct INTemporalEventTriggerTypeOptions: OptionSet, Hashable, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let notScheduled = Self(rawValue: 1 << 0); public static let scheduledNonRecurring = Self(rawValue: 1 << 1); public static let scheduledRecurring = Self(rawValue: 1 << 2) }
open class INTemporalEventTriggerTypeOptionsResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INTemporalEventTriggerTypeOptions) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INTemporalEventTriggerTypeOptions) -> Self { make(.confirmationRequired, value) }
}
open class INTermsAndConditions: _INRecord, @unchecked Sendable {
  open var localizedTermsAndConditionsText: String { get { value("localizedTermsAndConditionsText") ?? "" } set { set(newValue, "localizedTermsAndConditionsText") } }
  open var privacyPolicyURL: URL? { get { value("privacyPolicyURL") } set { set(newValue, "privacyPolicyURL") } }
  open var termsAndConditionsURL: URL? { get { value("termsAndConditionsURL") } set { set(newValue, "termsAndConditionsURL") } }
  public convenience init(localizedTermsAndConditionsText: String, privacyPolicyURL: URL?, termsAndConditionsURL: URL?) { self.init(); with(["localizedTermsAndConditionsText": localizedTermsAndConditionsText, "privacyPolicyURL": privacyPolicyURL, "termsAndConditionsURL": termsAndConditionsURL]) }
}
open class INTextNoteContent: INNoteContent, @unchecked Sendable {
  open var text: String? { get { value("text") } set { set(newValue, "text") } }
  public convenience init(text: String) { self.init(); with(["text": text]) }
}
open class INTicketedEvent: _INRecord, @unchecked Sendable {
  open var category: INTicketedEventCategory { get { value("category") ?? .unknown } set { set(newValue, "category") } }
  open var eventDuration: INDateComponentsRange { get { value("eventDuration") ?? INDateComponentsRange() } set { set(newValue, "eventDuration") } }
  open var location: CLPlacemark? { get { value("location") } set { set(newValue, "location") } }
  open var name: String { get { value("name") ?? "" } set { set(newValue, "name") } }
  public convenience init(category: INTicketedEventCategory, name: String, eventDuration: INDateComponentsRange, location: CLPlacemark?) { self.init(); with(["category": category, "name": name, "eventDuration": eventDuration, "location": location]) }
}
public enum INTicketedEventCategory: Int, Hashable, Sendable, CaseIterable { case unknown, movie }
open class INTicketedEventReservation: INReservation, @unchecked Sendable {
  open var event: INTicketedEvent { get { value("event") ?? INTicketedEvent() } set { set(newValue, "event") } }
  open var reservedSeat: INSeat? { get { value("reservedSeat") } set { set(newValue, "reservedSeat") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, reservedSeat: INSeat?, event: INTicketedEvent) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "reservedSeat": reservedSeat, "event": event]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, reservedSeat: INSeat?, event: INTicketedEvent) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "reservedSeat": reservedSeat, "event": event]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, URL: URL?, reservedSeat: INSeat?, event: INTicketedEvent) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": URL, "reservedSeat": reservedSeat, "event": event]) }
}
open class INTimeIntervalResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: TimeInterval) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: TimeInterval) -> Self { make(.confirmationRequired, value) }
}
open class INTrainReservation: INReservation, @unchecked Sendable {
  open var reservedSeat: INSeat? { get { value("reservedSeat") } set { set(newValue, "reservedSeat") } }
  open var trainTrip: INTrainTrip { get { value("trainTrip") ?? INTrainTrip() } set { set(newValue, "trainTrip") } }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, url: URL?, reservedSeat: INSeat?, trainTrip: INTrainTrip) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": url, "reservedSeat": reservedSeat, "trainTrip": trainTrip]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, reservedSeat: INSeat?, trainTrip: INTrainTrip) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "reservedSeat": reservedSeat, "trainTrip": trainTrip]) }
  public convenience init(itemReference: INSpeakableString, reservationNumber: String?, bookingTime: Date?, reservationStatus: INReservationStatus, reservationHolderName: String?, actions: [INReservationAction]?, URL: URL?, reservedSeat: INSeat?, trainTrip: INTrainTrip) { self.init(); with(["itemReference": itemReference, "reservationNumber": reservationNumber, "bookingTime": bookingTime, "reservationStatus": reservationStatus, "reservationHolderName": reservationHolderName, "actions": actions, "url": URL, "reservedSeat": reservedSeat, "trainTrip": trainTrip]) }
}
open class INTrainTrip: _INRecord, @unchecked Sendable {
  open var provider: String? { get { value("provider") } set { set(newValue, "provider") } }
  open var trainName: String? { get { value("trainName") } set { set(newValue, "trainName") } }
  open var trainNumber: String? { get { value("trainNumber") } set { set(newValue, "trainNumber") } }
  open var tripDuration: INDateComponentsRange { get { value("tripDuration") ?? INDateComponentsRange() } set { set(newValue, "tripDuration") } }
  open var departureStationLocation: CLPlacemark { get { value("departureStationLocation")! } set { set(newValue, "departureStationLocation") } }
  open var departurePlatform: String? { get { value("departurePlatform") } set { set(newValue, "departurePlatform") } }
  open var arrivalStationLocation: CLPlacemark { get { value("arrivalStationLocation")! } set { set(newValue, "arrivalStationLocation") } }
  open var arrivalPlatform: String? { get { value("arrivalPlatform") } set { set(newValue, "arrivalPlatform") } }
  public convenience init(provider: String?, trainName: String?, trainNumber: String?, tripDuration: INDateComponentsRange, departureStationLocation: CLPlacemark, departurePlatform: String?, arrivalStationLocation: CLPlacemark, arrivalPlatform: String?) { self.init(); with(["provider": provider, "trainName": trainName, "trainNumber": trainNumber, "tripDuration": tripDuration, "departureStationLocation": departureStationLocation, "departurePlatform": departurePlatform, "arrivalStationLocation": arrivalStationLocation, "arrivalPlatform": arrivalPlatform]) }
}
open class INTransferMoneyIntent: INIntent, @unchecked Sendable {
  open var fromAccount: INPaymentAccount? { get { value("fromAccount") } set { set(newValue, "fromAccount") } }
  open var toAccount: INPaymentAccount? { get { value("toAccount") } set { set(newValue, "toAccount") } }
  open var transactionAmount: INPaymentAmount? { get { value("transactionAmount") } set { set(newValue, "transactionAmount") } }
  open var transactionScheduledDate: INDateComponentsRange? { get { value("transactionScheduledDate") } set { set(newValue, "transactionScheduledDate") } }
  open var transactionNote: String? { get { value("transactionNote") } set { set(newValue, "transactionNote") } }
  public convenience init(from: INPaymentAccount?, to: INPaymentAccount?, transactionAmount: INPaymentAmount?, transactionScheduledDate: INDateComponentsRange?, transactionNote: String?) { self.init(); with(["fromAccount": from, "toAccount": to, "transactionAmount": transactionAmount, "transactionScheduledDate": transactionScheduledDate, "transactionNote": transactionNote]) }
  public convenience init(fromAccount: INPaymentAccount?, toAccount: INPaymentAccount?, transactionAmount: INPaymentAmount?, transactionScheduledDate: INDateComponentsRange?, transactionNote: String?) { self.init(); with(["fromAccount": fromAccount, "toAccount": toAccount, "transactionAmount": transactionAmount, "transactionScheduledDate": transactionScheduledDate, "transactionNote": transactionNote]) }
}
public protocol INTransferMoneyIntentHandling: NSObjectProtocol { func resolveFromAccount(for intent: INTransferMoneyIntent, with completion: @escaping (INPaymentAccountResolutionResult) -> Void); func resolveFromAccount(for intent: INTransferMoneyIntent) async -> INPaymentAccountResolutionResult; func resolveToAccount(for intent: INTransferMoneyIntent, with completion: @escaping (INPaymentAccountResolutionResult) -> Void); func resolveToAccount(for intent: INTransferMoneyIntent) async -> INPaymentAccountResolutionResult; func resolveTransactionAmount(for intent: INTransferMoneyIntent, with completion: @escaping (INPaymentAmountResolutionResult) -> Void); func resolveTransactionAmount(for intent: INTransferMoneyIntent) async -> INPaymentAmountResolutionResult; func resolveTransactionScheduledDate(for intent: INTransferMoneyIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void); func resolveTransactionScheduledDate(for intent: INTransferMoneyIntent) async -> INDateComponentsRangeResolutionResult; func resolveTransactionNote(for intent: INTransferMoneyIntent, with completion: @escaping (INStringResolutionResult) -> Void); func resolveTransactionNote(for intent: INTransferMoneyIntent) async -> INStringResolutionResult; func confirm(intent: INTransferMoneyIntent, completion: @escaping (INTransferMoneyIntentResponse) -> Void); func confirm(intent: INTransferMoneyIntent) async -> INTransferMoneyIntentResponse; func handle(intent: INTransferMoneyIntent, completion: @escaping (INTransferMoneyIntentResponse) -> Void); func handle(intent: INTransferMoneyIntent) async -> INTransferMoneyIntentResponse }
extension INTransferMoneyIntentHandling {
  public func resolveFromAccount(for intent: INTransferMoneyIntent, with completion: @escaping (INPaymentAccountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPaymentAccountResolutionResult = await all.value.0.resolveFromAccount(for: all.value.1); done.value(answer) } }
  public func resolveFromAccount(for intent: INTransferMoneyIntent) async -> INPaymentAccountResolutionResult { INPaymentAccountResolutionResult.notRequired() }
  public func resolveToAccount(for intent: INTransferMoneyIntent, with completion: @escaping (INPaymentAccountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPaymentAccountResolutionResult = await all.value.0.resolveToAccount(for: all.value.1); done.value(answer) } }
  public func resolveToAccount(for intent: INTransferMoneyIntent) async -> INPaymentAccountResolutionResult { INPaymentAccountResolutionResult.notRequired() }
  public func resolveTransactionAmount(for intent: INTransferMoneyIntent, with completion: @escaping (INPaymentAmountResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INPaymentAmountResolutionResult = await all.value.0.resolveTransactionAmount(for: all.value.1); done.value(answer) } }
  public func resolveTransactionAmount(for intent: INTransferMoneyIntent) async -> INPaymentAmountResolutionResult { INPaymentAmountResolutionResult.notRequired() }
  public func resolveTransactionScheduledDate(for intent: INTransferMoneyIntent, with completion: @escaping (INDateComponentsRangeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INDateComponentsRangeResolutionResult = await all.value.0.resolveTransactionScheduledDate(for: all.value.1); done.value(answer) } }
  public func resolveTransactionScheduledDate(for intent: INTransferMoneyIntent) async -> INDateComponentsRangeResolutionResult { INDateComponentsRangeResolutionResult.notRequired() }
  public func resolveTransactionNote(for intent: INTransferMoneyIntent, with completion: @escaping (INStringResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INStringResolutionResult = await all.value.0.resolveTransactionNote(for: all.value.1); done.value(answer) } }
  public func resolveTransactionNote(for intent: INTransferMoneyIntent) async -> INStringResolutionResult { INStringResolutionResult.notRequired() }
  public func confirm(intent: INTransferMoneyIntent, completion: @escaping (INTransferMoneyIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTransferMoneyIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INTransferMoneyIntent) async -> INTransferMoneyIntentResponse { INTransferMoneyIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INTransferMoneyIntent, completion: @escaping (INTransferMoneyIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INTransferMoneyIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INTransferMoneyIntent) async -> INTransferMoneyIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INTransferMoneyIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INTransferMoneyIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  open var fromAccount: INPaymentAccount? { get { value("fromAccount") } set { set(newValue, "fromAccount") } }
  open var toAccount: INPaymentAccount? { get { value("toAccount") } set { set(newValue, "toAccount") } }
  open var transactionAmount: INPaymentAmount? { get { value("transactionAmount") } set { set(newValue, "transactionAmount") } }
  open var transactionScheduledDate: INDateComponentsRange? { get { value("transactionScheduledDate") } set { set(newValue, "transactionScheduledDate") } }
  open var transactionNote: String? { get { value("transactionNote") } set { set(newValue, "transactionNote") } }
  open var transferFee: INCurrencyAmount? { get { value("transferFee") } set { set(newValue, "transferFee") } }
  public convenience init(code: INTransferMoneyIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INTransferMoneyIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureCredentialsUnverified, failureInsufficientFunds }
open class INURLResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: URL) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: URL?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [URL]) -> Self { make(.disambiguation, value) }
}
open class INUnsendMessagesIntent: INIntent, @unchecked Sendable {
  open var messageIdentifiers: [String]? { get { value("messageIdentifiers") } set { set(newValue, "messageIdentifiers") } }
  public convenience init(messageIdentifiers: [String]?) { self.init(); with(["messageIdentifiers": messageIdentifiers]) }
}
public protocol INUnsendMessagesIntentHandling: NSObjectProtocol { func confirm(intent: INUnsendMessagesIntent, completion: @escaping (INUnsendMessagesIntentResponse) -> Void); func confirm(intent: INUnsendMessagesIntent) async -> INUnsendMessagesIntentResponse; func handle(intent: INUnsendMessagesIntent, completion: @escaping (INUnsendMessagesIntentResponse) -> Void); func handle(intent: INUnsendMessagesIntent) async -> INUnsendMessagesIntentResponse }
extension INUnsendMessagesIntentHandling {
  public func confirm(intent: INUnsendMessagesIntent, completion: @escaping (INUnsendMessagesIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INUnsendMessagesIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INUnsendMessagesIntent) async -> INUnsendMessagesIntentResponse { INUnsendMessagesIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INUnsendMessagesIntent, completion: @escaping (INUnsendMessagesIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INUnsendMessagesIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INUnsendMessagesIntent) async -> INUnsendMessagesIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INUnsendMessagesIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INUnsendMessagesIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INUnsendMessagesIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INUnsendMessagesIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, failure, failureMessageNotFound, failureMessageServiceNotAvailable, failureMessageTypeUnsupported, failurePastUnsendTimeLimit, failureRequiringAppLaunch, failureRequiringInAppAuthentication, failureUnsupportedOnService, inProgress, ready, success }
public enum INUpcomingMediaPredictionMode: Int, Hashable, Sendable, CaseIterable { case `default`, onlyPredictSuggestedIntents }
open class INUpdateMediaAffinityIntent: INIntent, @unchecked Sendable {
  open var affinityType: INMediaAffinityType { get { value("affinityType") ?? .unknown } set { set(newValue, "affinityType") } }
  open var mediaItems: [INMediaItem]? { get { value("mediaItems") } set { set(newValue, "mediaItems") } }
  open var mediaSearch: INMediaSearch? { get { value("mediaSearch") } set { set(newValue, "mediaSearch") } }
  public convenience init(mediaItems: [INMediaItem]? = nil, mediaSearch: INMediaSearch? = nil, affinityType: INMediaAffinityType = .unknown) { self.init(); with(["mediaItems": mediaItems, "mediaSearch": mediaSearch, "affinityType": affinityType]) }
}
public protocol INUpdateMediaAffinityIntentHandling: NSObjectProtocol { func resolveAffinityType(for intent: INUpdateMediaAffinityIntent, with completion: @escaping (INMediaAffinityTypeResolutionResult) -> Void); func resolveAffinityType(for intent: INUpdateMediaAffinityIntent) async -> INMediaAffinityTypeResolutionResult; func resolveMediaItems(for intent: INUpdateMediaAffinityIntent, with completion: @escaping ([INUpdateMediaAffinityMediaItemResolutionResult]) -> Void); func resolveMediaItems(for intent: INUpdateMediaAffinityIntent) async -> [INUpdateMediaAffinityMediaItemResolutionResult]; func confirm(intent: INUpdateMediaAffinityIntent, completion: @escaping (INUpdateMediaAffinityIntentResponse) -> Void); func confirm(intent: INUpdateMediaAffinityIntent) async -> INUpdateMediaAffinityIntentResponse; func handle(intent: INUpdateMediaAffinityIntent, completion: @escaping (INUpdateMediaAffinityIntentResponse) -> Void); func handle(intent: INUpdateMediaAffinityIntent) async -> INUpdateMediaAffinityIntentResponse }
extension INUpdateMediaAffinityIntentHandling {
  public func resolveAffinityType(for intent: INUpdateMediaAffinityIntent, with completion: @escaping (INMediaAffinityTypeResolutionResult) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INMediaAffinityTypeResolutionResult = await all.value.0.resolveAffinityType(for: all.value.1); done.value(answer) } }
  public func resolveAffinityType(for intent: INUpdateMediaAffinityIntent) async -> INMediaAffinityTypeResolutionResult { INMediaAffinityTypeResolutionResult.notRequired() }
  public func resolveMediaItems(for intent: INUpdateMediaAffinityIntent, with completion: @escaping ([INUpdateMediaAffinityMediaItemResolutionResult]) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: [INUpdateMediaAffinityMediaItemResolutionResult] = await all.value.0.resolveMediaItems(for: all.value.1); done.value(answer) } }
  public func resolveMediaItems(for intent: INUpdateMediaAffinityIntent) async -> [INUpdateMediaAffinityMediaItemResolutionResult] { ([INUpdateMediaAffinityMediaItemResolutionResult.notRequired()]) }
  public func confirm(intent: INUpdateMediaAffinityIntent, completion: @escaping (INUpdateMediaAffinityIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INUpdateMediaAffinityIntentResponse = await all.value.0.confirm(intent: all.value.1); done.value(answer) } }
  public func confirm(intent: INUpdateMediaAffinityIntent) async -> INUpdateMediaAffinityIntentResponse { INUpdateMediaAffinityIntentResponse(code: .ready, userActivity: nil) }
  public func handle(intent: INUpdateMediaAffinityIntent, completion: @escaping (INUpdateMediaAffinityIntentResponse) -> Void) { let done = _INBox(completion), all = _INBox((self, intent)); Task { let answer: INUpdateMediaAffinityIntentResponse = await all.value.0.handle(intent: all.value.1); done.value(answer) } }
  public func handle(intent: INUpdateMediaAffinityIntent) async -> INUpdateMediaAffinityIntentResponse { await withCheckedContinuation { done in handle(intent: intent, completion: { done.resume(returning: _INBox($0).value) }) } }
}
open class INUpdateMediaAffinityIntentResponse: INIntentResponse, @unchecked Sendable {
  open var code: INUpdateMediaAffinityIntentResponseCode { get { value("code") ?? .unspecified } set { set(newValue, "code") } }
  public convenience init(code: INUpdateMediaAffinityIntentResponseCode, userActivity: NSUserActivity?) { self.init(); with(["code": code]); self.userActivity = userActivity }
}
public enum INUpdateMediaAffinityIntentResponseCode: Int, Hashable, Sendable, CaseIterable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch }
open class INUpdateMediaAffinityMediaItemResolutionResult: INMediaItemResolutionResult, @unchecked Sendable {
  public convenience init(mediaItemResolutionResult result: INMediaItemResolutionResult) { self.init(result) }
  /*@nonobjc*/ open class func successes(with value: [INMediaItem]) -> [INUpdateMediaAffinityMediaItemResolutionResult] { value.map { INUpdateMediaAffinityMediaItemResolutionResult.make(.success, $0) } }
  open class func unsupported(forReason reason: INUpdateMediaAffinityMediaItemUnsupportedReason) -> Self { make(.unsupported, reason: reason) }
}
public enum INUpdateMediaAffinityMediaItemUnsupportedReason: Int, Hashable, Sendable, CaseIterable { case loginRequired, subscriptionRequired, unsupportedMediaType, explicitContentSettings, cellularDataSettings, restrictedContent, regionRestriction, serviceUnavailable }
public typealias INVisualCodeDomainHandling = INGetVisualCodeIntentHandling
public enum INVisualCodeType: Int, Hashable, Sendable, CaseIterable { case unknown, contact, requestPayment, sendPayment, bus, subway, transit }
open class INVisualCodeTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INVisualCodeType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INVisualCodeType) -> Self { make(.confirmationRequired, value) }
}
public enum INVocabularyStringType: Int, Hashable, Sendable, CaseIterable { case contactName, contactGroupName, photoTag, photoAlbumName, workoutActivityName, carProfileName, carName, paymentsOrganizationName, paymentsAccountNickname, notebookItemTitle, notebookItemGroupName, mediaPlaylistTitle, mediaMusicArtistName, mediaAudiobookTitle, mediaAudiobookAuthorName, mediaShowTitle }
open class INVolumeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Measurement<UnitVolume>) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Measurement<UnitVolume>?) -> Self { make(.confirmationRequired, value) }
  open class func disambiguation(with value: [Measurement<UnitVolume>]) -> Self { make(.disambiguation, value) }
}
public enum INWorkoutGoalUnitType: Int, Hashable, Sendable, CaseIterable { case unknown, inch, meter, foot, mile, yard, second, minute, hour, joule, kiloCalorie }
open class INWorkoutGoalUnitTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INWorkoutGoalUnitType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INWorkoutGoalUnitType) -> Self { make(.confirmationRequired, value) }
}
public enum INWorkoutLocationType: Int, Hashable, Sendable, CaseIterable { case unknown, outdoor, indoor }
open class INWorkoutLocationTypeResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: INWorkoutLocationType) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: INWorkoutLocationType) -> Self { make(.confirmationRequired, value) }
}
public typealias INWorkoutsDomainHandling = INStartWorkoutIntentHandling & INPauseWorkoutIntentHandling & INEndWorkoutIntentHandling & INCancelWorkoutIntentHandling & INResumeWorkoutIntentHandling
