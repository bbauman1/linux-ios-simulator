// The names of Apple's SuggestedActions, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("SuggestedActions: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct SuggestedActionsView: @unchecked Sendable {
  public init(message: SuggestedActionsMessage, previousMessages: [SuggestedActionsMessage]) {  }
  init() {}
  public static func generate(message: SuggestedActionsMessage, previousMessages: [SuggestedActionsMessage]) async {  }
}
public struct SuggestedActionsMessage: @unchecked Sendable {
  public static var previousMessagesLimit: Int { 0 }
  public init(id: some Hashable, date: Date, subject: AttributedString? = nil, body: AttributedString, sender: SuggestedActionsMessage.Participant, recipients: [SuggestedActionsMessage.Participant]) {  }
  init() {}
}
extension SuggestedActionsMessage { public struct Participant: @unchecked Sendable {
  public init(name: String, handle: String, isUser: Bool) {  }
  init() {}
} }
